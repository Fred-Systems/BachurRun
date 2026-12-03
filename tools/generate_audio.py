import math
import os
import random
import struct
import wave

SR = 22050
TAU = 2.0 * math.pi
ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
AUDIO = os.path.join(ROOT, "assets", "audio")

FREYGISH = (0, 1, 4, 5, 7, 8, 10)
HARMONIC_MINOR = (0, 2, 3, 5, 7, 8, 11)

PARTIALS = {
    "sine": ((1.0, 1.0, 0.0),),
    "tri": ((1.0, 1.0, 0.0), (3.0, 0.11, 0.0), (5.0, 0.04, 0.0)),
    "square": ((1.0, 1.0, 0.0), (3.0, 0.33, 0.0), (5.0, 0.2, 0.0), (7.0, 0.12, 0.0)),
    "pluck": ((1.0, 1.0, 3.0), (2.0, 0.42, 5.5), (3.0, 0.24, 7.5), (4.0, 0.12, 9.0)),
    "bass": ((1.0, 1.0, 0.0), (2.0, 0.25, 0.0), (3.0, 0.1, 0.0)),
    "bell": ((1.0, 1.0, 2.2), (2.76, 0.35, 3.0), (5.4, 0.14, 4.5)),
}


def midi(n):
    return 440.0 * 2.0 ** ((n - 69) / 12.0)


def degree(root, scale, d):
    octv, i = divmod(d, len(scale))
    return root + 12 * octv + scale[i]


def silent(seconds):
    return [0.0] * int(seconds * SR)


def envelope(i, n, a, r):
    if i < a:
        return i / a
    left = n - i
    if left <= r:
        return left / r if left > 0 else 0.0
    return 1.0


def add_voice(buf, start, dur, freq, amp, kind, loop=False, attack=0.008, release=0.07):
    n = int(dur * SR)
    if n < 2 or amp == 0.0:
        return
    base = int(start * SR)
    a = min(n, max(1, int(attack * SR)))
    r = min(n, max(1, int(release * SR)))
    parts = PARTIALS[kind]
    inc = [TAU * freq * p[0] / SR for p in parts]
    val = [p[1] for p in parts]
    dec = [math.exp(-p[2] / SR) for p in parts]
    plen = len(parts)
    size = len(buf)
    for i in range(n):
        e = envelope(i, n, a, r)
        if e <= 0.0:
            continue
        s = 0.0
        for k in range(plen):
            s += val[k] * math.sin(inc[k] * i)
            val[k] *= dec[k]
        idx = base + i
        if loop:
            idx %= size
        if 0 <= idx < size:
            buf[idx] += amp * e * s


def play_seq(buf, beat, seq, root, scale, kind, amp, loop=False, attack=0.008, release=0.07):
    for st, ln, d, a in seq:
        add_voice(buf, st * beat, ln * beat, midi(degree(root, scale, d)), amp * a,
                  kind, loop, attack, release)


def add_noise_burst(buf, start, dur, amp, rng, decay=20.0, hp=0.0, loop=False):
    n = int(dur * SR)
    if n < 1:
        return
    base = int(start * SR)
    step = math.exp(-decay / SR)
    e = 1.0
    prev = 0.0
    size = len(buf)
    for i in range(n):
        x = rng.uniform(-1.0, 1.0)
        if hp:
            y = x - hp * prev
            prev = x
        else:
            y = x
        idx = base + i
        if loop:
            idx %= size
        if 0 <= idx < size:
            buf[idx] += amp * e * y
        e *= step


def add_kick(buf, start, amp, rng, loop=False, f0=155.0, f1=52.0, dur=0.19):
    n = int(dur * SR)
    if n < 2:
        return
    base = int(start * SR)
    phase = 0.0
    ratio = f1 / f0
    freq = f0
    size = len(buf)
    for i in range(n):
        t = i / n
        phase += TAU * freq / SR
        e = math.exp(-4.0 * t)
        val = amp * e * math.sin(phase)
        idx = base + i
        if loop:
            idx %= size
        if 0 <= idx < size:
            buf[idx] += val
        freq = f0 * (ratio ** t)
    add_noise_burst(buf, start, 0.014, amp * 0.28, rng, 110.0, loop=loop)


def add_snare(buf, start, amp, rng, loop=False, dur=0.14):
    add_noise_burst(buf, start, dur, amp, rng, 26.0, hp=0.72, loop=loop)
    add_voice(buf, start, dur * 0.7, 185.0, amp * 0.28, "sine", loop, 0.002, dur * 0.7)


def add_tek(buf, start, amp, rng, loop=False, dur=0.07):
    add_noise_burst(buf, start, dur, amp, rng, 42.0, hp=0.88, loop=loop)
    add_voice(buf, start, dur * 0.8, 420.0, amp * 0.18, "sine", loop, 0.001, dur * 0.8)


def add_shaker(buf, start, amp, rng, loop=False, dur=0.05):
    add_noise_burst(buf, start, dur, amp, rng, 55.0, hp=0.9, loop=loop)


def add_whoosh(buf, start, dur, amp, rng, f0, f1, tone=0.0):
    n = int(dur * SR)
    base = int(start * SR)
    if n < 2:
        return
    lp = 0.0
    phase = 0.0
    ratio = (f1 / f0) ** (1.0 / n)
    freq = f0
    for i in range(n):
        alpha = 1.0 - math.exp(-TAU * min(freq, 9000.0) / SR)
        x = rng.uniform(-1.0, 1.0)
        lp += alpha * (x - lp)
        e = math.sin(math.pi * i / n) ** 1.4
        phase += TAU * freq * 2.0 / SR
        val = amp * e * (lp * 1.6 + tone * math.sin(phase))
        idx = base + i
        if 0 <= idx < len(buf):
            buf[idx] += val
        freq *= ratio


def apply_reverb(buf, taps, wet=1.0, passes=3):
    n = len(buf)
    out = list(buf)
    for delay_s, gain, fb in taps:
        d = int(delay_s * SR)
        if d < 1:
            continue
        line = [0.0] * d
        ptr = 0
        for p in range(passes):
            for i in range(n):
                delayed = line[ptr]
                line[ptr] = buf[i] + fb * delayed if p == 0 else fb * delayed
                ptr += 1
                if ptr == d:
                    ptr = 0
                out[i] += wet * gain * delayed
    return out


def finalize(buf, name, peak=0.8, fade=0.0):
    if fade > 0.0:
        n = min(len(buf), int(fade * SR))
        for i in range(n):
            buf[len(buf) - n + i] *= 0.5 + 0.5 * math.cos(math.pi * (i + 1) / n)
    top = max((abs(x) for x in buf), default=0.0)
    scale = peak / top if top > 0.0 else 1.0
    path = os.path.join(AUDIO, name)
    with wave.open(path, "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(SR)
        w.writeframes(b"".join(struct.pack("<h", int(max(-1.0, min(1.0, x * scale)) * 32767))
                               for x in buf))


def make_menu(rng):
    beat = 0.5
    n = int(24 * beat * SR)
    buf = [0.0] * n
    root = 57
    melody = [
        (0, 1, 7, 1.0), (1, 0.5, 9, 0.82), (1.5, 0.5, 10, 0.82), (2, 1, 11, 0.95),
        (3, 1, 9, 0.8), (4, 1, 8, 0.9), (5, 0.5, 9, 0.76), (5.5, 0.5, 11, 0.76),
        (6, 1.6, 10, 0.92), (8, 1, 9, 0.8), (9, 1, 8, 0.82), (10, 1.8, 7, 1.0),
        (12, 1, 7, 1.0), (13, 0.5, 9, 0.82), (13.5, 0.5, 10, 0.82), (14, 1, 12, 0.95),
        (15, 1, 11, 0.85), (16, 1, 10, 0.9), (17, 0.5, 9, 0.76), (17.5, 0.5, 10, 0.76),
        (18, 1.6, 9, 0.92), (20, 1, 8, 0.82), (21, 1, 9, 0.85), (22, 1.8, 7, 1.0),
    ]
    play_seq(buf, beat, melody, root, FREYGISH, "pluck", 0.5, True)
    pad = [(0, 6, 3, 1.0), (6, 6, 4, 1.0), (12, 6, 3, 1.0), (18, 6, 7, 1.0)]
    play_seq(buf, beat, pad, root, FREYGISH, "tri", 0.2, True, 0.16, 0.5)
    bass_degrees = (0, 3, 4, 3, 0, 4)
    for bar in range(6):
        d = bass_degrees[bar]
        add_voice(buf, bar * 4 * beat, 1.8 * beat, midi(degree(45, FREYGISH, d)),
                  0.42, "bass", True, 0.006, 0.06)
        add_voice(buf, (bar * 4 + 2) * beat, 1.7 * beat, midi(degree(45, FREYGISH, d + 7)),
                  0.24, "bass", True, 0.006, 0.06)
    for b in range(24):
        add_kick(buf, b * beat, 0.26 if b % 2 == 0 else 0.12, rng, True, f0=130.0)
        if b % 2 == 1:
            add_tek(buf, b * beat, 0.12, rng, True)
        add_shaker(buf, b * beat + 0.5 * beat, 0.05, rng, True, 0.04)
    buf = apply_reverb(buf, ((0.13, 0.32, 0.3), (0.21, 0.2, 0.28)), 0.5, 3)
    finalize(buf, "music_menu.wav")


def make_run(rng):
    beat = 0.4
    n = int(32 * beat * SR)
    buf = [0.0] * n
    root = 52
    patterns = [
        [(0, 0.5, 7), (0.5, 0.5, 9), (1, 0.5, 10), (1.5, 0.5, 11),
         (2, 0.5, 10), (2.5, 0.5, 9), (3, 0.5, 7), (3.5, 0.5, 9)],
        [(0, 0.5, 9), (0.5, 0.5, 10), (1, 0.5, 11), (1.5, 0.5, 12),
         (2, 0.5, 11), (2.5, 0.5, 10), (3, 0.5, 9), (3.5, 0.5, 8)],
        [(0, 0.5, 7), (0.5, 0.5, 9), (1, 0.5, 10), (1.5, 0.5, 12),
         (2, 0.5, 14), (2.5, 0.5, 12), (3, 0.5, 11), (3.5, 0.5, 10)],
        [(0, 0.5, 11), (0.5, 0.5, 10), (1, 0.5, 9), (1.5, 0.5, 8),
         (2, 0.5, 7), (2.5, 0.5, 9), (3, 1, 7)],
    ]
    for bar in range(8):
        seq = [(bar * 4 + st, ln, d, 1.0) for st, ln, d in patterns[bar % 4]]
        play_seq(buf, beat, seq, root, FREYGISH, "square", 0.28, True, 0.004, 0.04)
    bass_line = (0, 0, 3, 0, 4, 0, 3, 0)
    for bar in range(8):
        for k in range(8):
            d = bass_line[k] + (4 if bar % 4 == 3 and k >= 4 else 0)
            add_voice(buf, (bar * 4 + k * 0.5) * beat, 0.42 * beat,
                      midi(degree(40, FREYGISH, d)), 0.34, "bass", True, 0.003, 0.03)
    for b in range(32):
        add_kick(buf, b * beat, 0.4 if b % 4 == 0 else 0.28, rng, True)
        if b % 2 == 1:
            add_snare(buf, b * beat, 0.24, rng, True, 0.11)
        add_shaker(buf, b * beat + 0.5 * beat, 0.08, rng, True, 0.04)
        if b % 4 == 3:
            add_tek(buf, (b + 0.75) * beat, 0.1, rng, True, 0.05)
    buf = apply_reverb(buf, ((0.09, 0.24, 0.26), (0.16, 0.14, 0.24)), 0.45, 3)
    finalize(buf, "music_run.wav")


def make_shop(rng):
    beat = 0.46875
    n = int(32 * beat * SR)
    buf = [0.0] * n
    root = 60
    arps = [
        [(0, 0.5, 7), (0.5, 0.5, 9), (1, 0.5, 11), (1.5, 0.5, 9),
         (2, 0.5, 8), (2.5, 0.5, 10), (3, 0.5, 12), (3.5, 0.5, 10)],
        [(0, 0.5, 9), (0.5, 0.5, 11), (1, 0.5, 12), (1.5, 0.5, 11),
         (2, 0.5, 10), (2.5, 0.5, 8), (3, 0.5, 9), (3.5, 0.5, 7)],
        [(0, 0.5, 11), (0.5, 0.5, 10), (1, 0.5, 8), (1.5, 0.5, 10),
         (2, 0.5, 11), (2.5, 0.5, 13), (3, 0.5, 11), (3.5, 0.5, 9)],
        [(0, 0.5, 7), (0.5, 0.5, 8), (1, 0.5, 10), (1.5, 0.5, 8),
         (2, 0.5, 9), (2.5, 0.5, 11), (3, 0.5, 9), (3.5, 0.5, 7)],
    ]
    for bar in range(8):
        seq = [(bar * 4 + st, ln, d, 0.9 if k % 2 == 0 else 0.72)
               for k, (st, ln, d) in enumerate(arps[bar % 4])]
        play_seq(buf, beat, seq, root, HARMONIC_MINOR, "pluck", 0.4, True, 0.004, 0.06)
    bass_roots = (0, 0, 4, 3, 0, 0, 3, 4)
    for bar in range(8):
        d = bass_roots[bar]
        add_voice(buf, bar * 4 * beat, 1.7 * beat, midi(degree(48, HARMONIC_MINOR, d)),
                  0.34, "bass", True, 0.005, 0.05)
        add_voice(buf, (bar * 4 + 2) * beat, 1.6 * beat, midi(degree(48, HARMONIC_MINOR, d + 7)),
                  0.18, "bass", True, 0.005, 0.05)
    for b in range(32):
        if b % 2 == 1:
            add_tek(buf, b * beat, 0.1, rng, True, 0.05)
        add_shaker(buf, b * beat + 0.5 * beat, 0.055, rng, True, 0.04)
        if b % 4 == 0:
            add_kick(buf, b * beat, 0.2, rng, True, f0=120.0)
    buf = apply_reverb(buf, ((0.11, 0.28, 0.28), (0.19, 0.18, 0.26)), 0.5, 3)
    finalize(buf, "music_shop.wav")


def make_event(rng):
    beat = 3.0 / 7.0
    n = int(32 * beat * SR)
    buf = [0.0] * n
    root = 50
    melody = [
        (0, 0.5, 11), (0.5, 0.5, 12), (1, 0.5, 13), (1.5, 0.5, 14),
        (2, 1, 13), (3, 0.5, 11), (3.5, 0.5, 12),
        (4, 0.5, 12), (4.5, 0.5, 13), (5, 0.5, 14), (5.5, 0.5, 16),
        (6, 1, 15), (7, 0.5, 14), (7.5, 0.5, 13),
        (8, 0.5, 11), (8.5, 0.5, 12), (9, 0.5, 13), (9.5, 0.5, 14),
        (10, 1, 17), (11, 0.5, 16), (11.5, 0.5, 14),
        (12, 0.5, 15), (12.5, 0.5, 14), (13, 0.5, 13), (13.5, 0.5, 12),
        (14, 1, 11), (15, 0.5, 12), (15.5, 0.5, 13),
        (16, 0.5, 14), (16.5, 0.5, 16), (17, 0.5, 17), (17.5, 0.5, 16),
        (18, 1, 15), (19, 0.5, 14), (19.5, 0.5, 13),
        (20, 0.5, 13), (20.5, 0.5, 14), (21, 0.5, 15), (21.5, 0.5, 16),
        (22, 1, 17), (23, 0.5, 16), (23.5, 0.5, 15),
        (24, 0.5, 14), (24.5, 0.5, 13), (25, 0.5, 12), (25.5, 0.5, 13),
        (26, 1, 14), (27, 0.5, 15), (27.5, 0.5, 14),
        (28, 0.5, 13), (28.5, 0.5, 12), (29, 0.5, 11), (29.5, 0.5, 12),
        (30, 1, 11), (31, 1, 11),
    ]
    play_seq(buf, beat, [(s, l, d, 1.0) for s, l, d in melody], root,
             HARMONIC_MINOR, "pluck", 0.4, True, 0.004, 0.06)
    bells = [(0, 4, 7, 1.0), (4, 4, 4, 0.85), (8, 4, 7, 1.0), (12, 4, 5, 0.85),
             (16, 4, 7, 1.0), (20, 4, 4, 0.85), (24, 4, 5, 0.9), (28, 4, 7, 1.0)]
    play_seq(buf, beat, bells, root, HARMONIC_MINOR, "bell", 0.13, True, 0.01, 0.4)
    bass_roots = (0, 4, 5, 0, 0, 3, 4, 0)
    for bar in range(8):
        for k in (0, 2):
            add_voice(buf, (bar * 4 + k) * beat, 1.8 * beat,
                      midi(degree(38, HARMONIC_MINOR, bass_roots[bar] + (7 if k else 0))),
                      0.36 if k == 0 else 0.2, "bass", True, 0.005, 0.05)
    for b in range(32):
        pos = b % 4
        if pos in (0, 2):
            add_kick(buf, b * beat, 0.36, rng, True, f0=140.0)
        if pos in (1, 3):
            add_tek(buf, b * beat, 0.16, rng, True, 0.06)
        if pos == 2:
            add_tek(buf, (b + 0.5) * beat, 0.12, rng, True, 0.05)
        if pos == 3:
            add_tek(buf, (b + 0.5) * beat, 0.1, rng, True, 0.05)
        add_shaker(buf, b * beat + 0.5 * beat, 0.055, rng, True, 0.04)
    buf = apply_reverb(buf, ((0.12, 0.3, 0.3), (0.2, 0.18, 0.28)), 0.5, 3)
    finalize(buf, "music_event.wav")


def sfx_coin(rng):
    buf = silent(0.22)
    add_voice(buf, 0.0, 0.1, midi(88), 0.95, "bell", attack=0.002, release=0.06)
    add_voice(buf, 0.055, 0.11, midi(92), 0.85, "bell", attack=0.002, release=0.06)
    add_voice(buf, 0.11, 0.13, midi(95), 0.7, "bell", attack=0.002, release=0.08)
    finalize(buf, "sfx_coin.wav", fade=0.006)


def sfx_jump(rng):
    buf = silent(0.3)
    add_whoosh(buf, 0.0, 0.28, 0.5, rng, 320.0, 2600.0, 0.35)
    add_voice(buf, 0.0, 0.22, 240.0, 0.3, "tri", attack=0.006, release=0.16)
    finalize(buf, "sfx_jump.wav", fade=0.008)


def sfx_slide(rng):
    buf = silent(0.3)
    add_whoosh(buf, 0.0, 0.28, 0.5, rng, 2400.0, 260.0, 0.3)
    add_noise_burst(buf, 0.0, 0.26, 0.12, rng, 9.0, hp=0.6)
    finalize(buf, "sfx_slide.wav", fade=0.008)


def sfx_hit(rng):
    buf = silent(0.36)
    add_kick(buf, 0.0, 1.0, rng, f0=180.0, f1=38.0, dur=0.3)
    add_noise_burst(buf, 0.0, 0.22, 0.45, rng, 16.0, hp=0.35)
    add_voice(buf, 0.0, 0.26, 92.0, 0.45, "sine", attack=0.002, release=0.24)
    finalize(buf, "sfx_hit.wav", fade=0.01)


def sfx_powerup(rng):
    buf = silent(0.52)
    notes = (7, 9, 11, 12, 14, 16)
    for k, d in enumerate(notes):
        add_voice(buf, k * 0.07, 0.34 - k * 0.02, midi(degree(60, HARMONIC_MINOR, d)),
                  0.62 - k * 0.05, "bell", attack=0.002, release=0.2)
    buf = apply_reverb(buf, ((0.07, 0.28, 0.3), (0.13, 0.16, 0.28)), 0.6, 1)
    finalize(buf, "sfx_powerup.wav", fade=0.015)


def sfx_unlock(rng):
    buf = silent(0.65)
    for k, d in enumerate((7, 10, 12, 14)):
        add_voice(buf, k * 0.085, 0.55 - k * 0.04, midi(degree(60, HARMONIC_MINOR, d)),
                  0.6, "bell", attack=0.003, release=0.4)
    add_voice(buf, 0.28, 0.36, midi(degree(60, HARMONIC_MINOR, 7)), 0.28, "tri",
              attack=0.01, release=0.32)
    add_voice(buf, 0.28, 0.36, midi(degree(60, HARMONIC_MINOR, 12)), 0.24, "tri",
              attack=0.01, release=0.32)
    buf = apply_reverb(buf, ((0.09, 0.3, 0.32), (0.17, 0.18, 0.3)), 0.6, 1)
    finalize(buf, "sfx_unlock.wav", fade=0.02)


def sfx_click(rng):
    buf = silent(0.09)
    add_voice(buf, 0.0, 0.045, 1500.0, 0.7, "sine", attack=0.001, release=0.04)
    add_noise_burst(buf, 0.0, 0.012, 0.16, rng, 180.0, hp=0.7)
    finalize(buf, "sfx_click.wav", fade=0.004)


def sfx_chaser(rng):
    buf = silent(0.24)
    for k, f in enumerate((112.0, 118.0)):
        add_voice(buf, k * 0.115, 0.1, f, 0.75, "square", attack=0.002, release=0.075)
        add_voice(buf, k * 0.115, 0.1, f * 1.06, 0.35, "square", attack=0.002, release=0.075)
    finalize(buf, "sfx_chaser.wav", fade=0.006)


def sfx_finish(rng):
    buf = silent(0.72)
    for k, d in enumerate((7, 9, 11, 14)):
        add_voice(buf, k * 0.115, 0.42 - k * 0.03, midi(degree(60, HARMONIC_MINOR, d)),
                  0.55, "square", attack=0.003, release=0.2)
    for d in (7, 11, 14):
        add_voice(buf, 0.46, 0.25, midi(degree(60, HARMONIC_MINOR, d)),
                  0.34, "tri", attack=0.008, release=0.23)
    add_kick(buf, 0.0, 0.3, rng, f0=130.0)
    buf = apply_reverb(buf, ((0.1, 0.26, 0.3), (0.18, 0.16, 0.28)), 0.55, 1)
    finalize(buf, "sfx_finish.wav", fade=0.02)


def sfx_daily(rng):
    buf = silent(0.58)
    for k, d in enumerate((14, 16, 13, 17, 12, 15, 19)):
        add_voice(buf, k * 0.065, 0.3, midi(degree(60, HARMONIC_MINOR, d)),
                  0.5 - k * 0.03, "bell", attack=0.002, release=0.2)
        add_noise_burst(buf, k * 0.065, 0.035, 0.1, rng, 80.0, hp=0.85)
    buf = apply_reverb(buf, ((0.06, 0.3, 0.32), (0.12, 0.18, 0.3)), 0.6, 1)
    finalize(buf, "sfx_daily.wav", fade=0.015)


def verify():
    music = ("music_menu.wav", "music_run.wav", "music_shop.wav", "music_event.wav")
    sfx = ("sfx_coin.wav", "sfx_jump.wav", "sfx_slide.wav", "sfx_hit.wav",
           "sfx_powerup.wav", "sfx_unlock.wav", "sfx_click.wav", "sfx_chaser.wav",
           "sfx_finish.wav", "sfx_daily.wav")
    total = 0
    print("verification:")
    ok = True
    for name in music + sfx:
        path = os.path.join(AUDIO, name)
        if not os.path.isfile(path):
            print("  %s MISSING" % name)
            ok = False
            continue
        size = os.path.getsize(path)
        total += size
        with wave.open(path, "rb") as w:
            ch, sw, fr, frames = w.getnchannels(), w.getsampwidth(), w.getframerate(), w.getnframes()
            data = w.readframes(frames)
        vals = struct.unpack("<%dh" % frames, data)
        peak = max((abs(v) for v in vals), default=0) / 32767.0
        dur = frames / float(fr)
        lo, hi = (8.0, 16.0) if name in music else (0.08, 0.72)
        good = ch == 1 and sw == 2 and fr == 22050 and lo <= dur <= hi and peak < 0.85
        ok = ok and good
        print("  %-20s %6.3fs  %5dch/%dbit/%dHz  peak=%.3f  %s"
              % (name, dur, ch, sw * 8, fr, peak, "OK" if good else "FAIL"))
    print("total size: %.2f MB" % (total / (1024.0 * 1024.0)))
    print("all checks passed: %s" % ok)


def main():
    os.makedirs(AUDIO, exist_ok=True)
    seeds = {"menu": 1101, "run": 2203, "shop": 3307, "event": 4409, "sfx": 5501}
    make_menu(random.Random(seeds["menu"]))
    make_run(random.Random(seeds["run"]))
    make_shop(random.Random(seeds["shop"]))
    make_event(random.Random(seeds["event"]))
    for k, fn in enumerate((sfx_coin, sfx_jump, sfx_slide, sfx_hit, sfx_powerup,
                            sfx_unlock, sfx_click, sfx_chaser, sfx_finish, sfx_daily)):
        fn(random.Random(seeds["sfx"] + k * 97))
    verify()


if __name__ == "__main__":
    main()
