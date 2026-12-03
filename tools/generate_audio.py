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

INSTRUMENTS = {
    "clarinet": {
        "partials": ((1.0, 1.0, 0.35), (3.0, 0.62, 0.9), (5.0, 0.26, 1.6),
                     (7.0, 0.12, 2.4), (9.0, 0.05, 3.2)),
        "attack": 0.035, "decay": 0.7, "sustain": 0.78, "release": 0.12,
        "vibrato": (5.1, 0.006), "noise": 0.018,
    },
    "violin": {
        "partials": ((1.0, 1.0, 0.22), (2.0, 0.52, 0.8), (3.0, 0.38, 1.3),
                     (4.0, 0.22, 1.9), (5.0, 0.13, 2.6), (6.0, 0.07, 3.4)),
        "attack": 0.075, "decay": 0.5, "sustain": 0.85, "release": 0.16,
        "vibrato": (6.0, 0.008), "noise": 0.01,
    },
    "lead": {
        "partials": ((1.0, 1.0, 0.7), (2.0, 0.38, 1.4), (3.0, 0.44, 2.4),
                     (4.0, 0.2, 3.4), (5.0, 0.13, 4.6)),
        "attack": 0.005, "decay": 1.2, "sustain": 0.62, "release": 0.045,
        "vibrato": (5.6, 0.004), "noise": 0.012,
    },
    "fanfare": {
        "partials": ((1.0, 1.0, 0.45), (2.0, 0.5, 1.0), (3.0, 0.4, 1.7),
                     (4.0, 0.24, 2.6), (5.0, 0.14, 3.6), (6.0, 0.08, 4.8)),
        "attack": 0.012, "decay": 0.9, "sustain": 0.72, "release": 0.09,
        "vibrato": (5.4, 0.003), "noise": 0.01,
    },
    "pluck": {
        "partials": ((1.0, 1.0, 3.2), (2.0, 0.5, 5.4), (3.0, 0.28, 7.2),
                     (4.0, 0.13, 9.0), (5.0, 0.06, 11.0)),
        "attack": 0.003, "decay": 4.5, "sustain": 0.01, "release": 0.05,
        "noise": 0.02,
    },
    "cimbalom": {
        "partials": ((1.0, 1.0, 2.4), (2.01, 0.72, 3.6), (3.03, 0.4, 5.0),
                     (4.11, 0.2, 6.6), (5.43, 0.1, 8.4)),
        "attack": 0.002, "decay": 3.6, "sustain": 0.02, "release": 0.06,
        "noise": 0.014,
    },
    "bell": {
        "partials": ((1.0, 1.0, 2.6), (2.76, 0.42, 3.8), (5.4, 0.18, 5.6),
                     (8.9, 0.08, 7.4)),
        "attack": 0.002, "decay": 3.4, "sustain": 0.01, "release": 0.16,
        "noise": 0.008,
    },
    "pad": {
        "partials": ((1.0, 1.0, 0.0), (2.0, 0.28, 0.0), (3.0, 0.12, 0.3)),
        "attack": 0.28, "decay": 0.0, "sustain": 1.0, "release": 0.55,
        "noise": 0.006,
    },
    "bass": {
        "partials": ((1.0, 1.0, 0.5), (2.0, 0.3, 1.6), (3.0, 0.12, 2.8),
                     (4.0, 0.05, 4.0)),
        "attack": 0.005, "decay": 1.6, "sustain": 0.4, "release": 0.04,
        "noise": 0.006,
    },
    "sine": {
        "partials": ((1.0, 1.0, 0.0),),
        "attack": 0.004, "decay": 0.0, "sustain": 1.0, "release": 0.05,
    },
    "tri": {
        "partials": ((1.0, 1.0, 0.0), (3.0, 0.11, 0.0), (5.0, 0.04, 0.0)),
        "attack": 0.006, "decay": 0.0, "sustain": 1.0, "release": 0.08,
    },
    "square": {
        "partials": ((1.0, 1.0, 0.2), (3.0, 0.32, 1.2), (5.0, 0.18, 2.2),
                     (7.0, 0.1, 3.2)),
        "attack": 0.003, "decay": 0.8, "sustain": 0.7, "release": 0.05,
    },
}


def midi(n):
    return 440.0 * 2.0 ** ((n - 69) / 12.0)


def degree(root, scale, d):
    octv, i = divmod(d, len(scale))
    return root + 12 * octv + scale[i]


def silent(seconds):
    return [0.0] * int(seconds * SR)


def make_env(n, a, d, s, r):
    env = [0.0] * n
    inv_a = 1.0 / a if a > 0 else 0.0
    inv_r = 1.0 / r if r > 0 else 0.0
    for i in range(n):
        if i < a:
            env[i] = i * inv_a
        else:
            body = s + (1.0 - s) * math.exp(-d * (i - a) / SR)
            left = n - i
            if left < r:
                body *= left * inv_r
            env[i] = body
    return env


def add_voice(buf, start, dur, freq, amp, inst, rng=None, loop=True):
    n = int(dur * SR)
    if n < 2 or amp == 0.0:
        return
    spec = INSTRUMENTS[inst]
    a = min(n, max(1, int(spec["attack"] * SR)))
    r = min(n, max(1, int(spec["release"] * SR)))
    env = make_env(n, a, spec["decay"], spec["sustain"], r)
    parts = spec["partials"]
    inc = [TAU * freq * p[0] / SR for p in parts]
    val = [p[1] for p in parts]
    dec = [math.exp(-p[2] / SR) for p in parts]
    vib = spec.get("vibrato")
    vib_inc = TAU * vib[0] / SR if vib else 0.0
    vib_depth = vib[1] if vib else 0.0
    breath = spec.get("noise", 0.0) if rng is not None else 0.0
    base = int(start * SR)
    size = len(buf)
    phase = [0.0] * len(parts)
    for i in range(n):
        e = env[i]
        if e <= 0.0:
            continue
        mod = 1.0 + vib_depth * math.sin(vib_inc * i) if vib else 1.0
        s = 0.0
        for k in range(len(parts)):
            s += val[k] * math.sin(phase[k])
            phase[k] += inc[k] * mod
            val[k] *= dec[k]
        if breath:
            s += breath * rng.uniform(-1.0, 1.0)
        idx = (base + i) % size if loop else base + i
        if 0 <= idx < size:
            buf[idx] += amp * e * s


def add_detuned(buf, start, dur, freq, amp, inst, rng=None, cents=7.0, loop=True):
    add_voice(buf, start, dur, freq, amp * 0.55, inst, rng, loop)
    add_voice(buf, start, dur, freq * 2.0 ** (cents / 1200.0), amp * 0.45,
              inst, rng, loop)


def play_midi(buf, beat, seq, amp, inst, rng, detune=0.0, loop=True):
    for st, ln, note, a in seq:
        f = midi(note)
        if detune:
            add_detuned(buf, st * beat, ln * beat, f, amp * a, inst, rng,
                        detune, loop)
        else:
            add_voice(buf, st * beat, ln * beat, f, amp * a, inst, rng, loop)


def play_deg(buf, beat, seq, root, scale, amp, inst, rng, detune=0.0, loop=True):
    play_midi(buf, beat, [(st, ln, degree(root, scale, d), a)
                          for st, ln, d, a in seq], amp, inst, rng, detune, loop)


def add_noise(buf, start, dur, amp, rng, decay=20.0, hp=0.0, lp=0.0, loop=True):
    n = int(dur * SR)
    if n < 1:
        return
    base = int(start * SR)
    step = math.exp(-decay / SR)
    alpha = 1.0 - math.exp(-TAU * lp / SR) if lp else 0.0
    e = 1.0
    prev = 0.0
    low = 0.0
    size = len(buf)
    for i in range(n):
        x = rng.uniform(-1.0, 1.0)
        if hp:
            y = x - hp * prev
            prev = x
        else:
            y = x
        if lp:
            low += alpha * (y - low)
            y = low
        idx = (base + i) % size if loop else base + i
        if 0 <= idx < size:
            buf[idx] += amp * e * y
        e *= step


def add_dum(buf, start, amp, rng, f0=125.0, f1=48.0, dur=0.24, loop=True):
    n = int(dur * SR)
    if n < 2:
        return
    base = int(start * SR)
    ratio = f1 / f0
    freq = f0
    phase = 0.0
    size = len(buf)
    for i in range(n):
        t = i / n
        phase += TAU * freq / SR
        e = math.exp(-5.0 * t)
        s = math.sin(phase) + 0.22 * math.sin(2.0 * phase) * math.exp(-9.0 * t)
        idx = (base + i) % size if loop else base + i
        if 0 <= idx < size:
            buf[idx] += amp * e * s
        freq = f0 * (ratio ** t)
    add_noise(buf, start, 0.018, amp * 0.22, rng, 120.0, lp=1400.0, loop=loop)


def add_tek(buf, start, amp, rng, dur=0.075, loop=True):
    add_noise(buf, start, dur, amp, rng, 48.0, hp=0.85, loop=loop)
    add_voice(buf, start, dur * 0.7, 780.0, amp * 0.2, "sine", rng, loop)


def add_shaker(buf, start, amp, rng, dur=0.05, loop=True):
    add_noise(buf, start, dur, amp, rng, 72.0, hp=0.9, loop=loop)


def add_clap(buf, start, amp, rng, loop=True):
    for k, off in enumerate((0.0, 0.012, 0.026)):
        add_noise(buf, start + off, 0.05 - k * 0.008, amp * (1.0 - k * 0.22),
                  rng, 42.0, hp=0.62, loop=loop)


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


def apply_delay(buf, delay_s, gain, feedback, loop=True):
    n = len(buf)
    d = int(delay_s * SR)
    if d < 1:
        return list(buf)
    out = list(buf)
    if loop:
        line = [buf[(n - d + j) % n] for j in range(d)]
    else:
        line = [0.0] * d
    ptr = 0
    for i in range(n):
        delayed = line[ptr]
        line[ptr] = buf[i] + feedback * delayed
        out[i] += gain * delayed
        ptr += 1
        if ptr == d:
            ptr = 0
    return out


def apply_reverb(buf, taps, wet=0.5, loop=True):
    n = len(buf)
    out = list(buf)
    for delay_s, gain, fb in taps:
        d = int(delay_s * SR)
        if d < 1:
            continue
        if loop:
            line = [buf[(n - d + j) % n] for j in range(d)]
        else:
            line = [0.0] * d
        ptr = 0
        for i in range(n):
            delayed = line[ptr]
            line[ptr] = buf[i] + fb * delayed
            out[i] += wet * gain * delayed
            ptr += 1
            if ptr == d:
                ptr = 0
    return out


def finalize(buf, name, peak=0.82, fade=0.0):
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


MENU_MELODY = [
    (0, 0.5, 7, 1.0), (0.5, 0.5, 8, 0.82), (1, 0.5, 9, 0.88),
    (1.5, 0.5, 10, 0.9), (2, 1, 11, 1.0), (3, 1, 10, 0.92),
    (4, 1, 10, 0.98), (5, 0.5, 9, 0.8), (5.5, 0.5, 8, 0.78),
    (6, 2, 7, 1.0),
    (8, 1, 11, 0.98), (9, 0.5, 12, 0.8), (9.5, 0.5, 13, 0.82),
    (10, 1, 12, 0.94), (11, 1, 11, 0.9),
    (12, 1, 10, 0.94), (13, 0.5, 9, 0.78), (13.5, 0.5, 10, 0.8),
    (14, 2, 11, 0.96),
    (16, 1, 7, 1.0), (17, 0.5, 9, 0.82), (17.5, 0.5, 11, 0.84),
    (18, 1, 14, 1.0), (19, 1, 13, 0.92),
    (20, 1, 12, 0.96), (21, 0.5, 11, 0.8), (21.5, 0.5, 10, 0.8),
    (22, 2, 9, 0.94),
    (24, 1, 10, 0.94), (25, 0.5, 11, 0.8), (25.5, 0.5, 12, 0.82),
    (26, 1, 13, 0.94), (27, 1, 11, 0.9),
    (28, 1, 10, 0.94), (29, 0.5, 9, 0.8), (29.5, 0.5, 8, 0.78),
    (30, 2, 7, 1.0),
]

MENU_COUNTER = [
    (0, 2, 7, 1.0), (2, 2, 10, 0.85), (4, 2, 9, 0.9), (6, 2, 11, 0.85),
    (8, 2, 10, 0.9), (10, 2, 12, 0.85), (12, 2, 11, 0.9), (14, 2, 9, 0.8),
    (16, 2, 7, 1.0), (18, 2, 10, 0.9), (20, 2, 8, 0.85), (22, 2, 11, 0.9),
    (24, 2, 9, 0.85), (26, 2, 12, 0.9), (28, 2, 11, 0.9), (30, 2, 7, 1.0),
]

MENU_CHORDS = [
    (57, 61, 64), (53, 57, 60), (55, 59, 62), (52, 56, 59),
    (57, 61, 64), (50, 53, 57), (52, 56, 59), (57, 61, 64),
]

MENU_BASS = (33, 29, 31, 28, 33, 26, 28, 33)


def make_menu(rng):
    beat = 0.75
    buf = silent(32 * beat)
    play_deg(buf, beat, MENU_MELODY, 57, FREYGISH, 0.3, "clarinet", rng,
             detune=8.0)
    play_deg(buf, beat, MENU_MELODY, 57, FREYGISH, 0.065, "violin", rng,
             detune=5.0)
    play_deg(buf, beat, MENU_COUNTER, 45, HARMONIC_MINOR, 0.16, "violin", rng,
             detune=6.0)
    for bar, chord in enumerate(MENU_CHORDS):
        for k, note in enumerate(chord):
            add_detuned(buf, bar * 4 * beat, 3.9 * beat, midi(note),
                        0.062 if k == 0 else 0.05, "pad", rng, 5.0)
        arp = chord + (chord[0] + 12,)
        for k in range(8):
            note = arp[(0, 1, 2, 1, 3, 2, 1, 2)[k]]
            add_voice(buf, (bar * 4 + k * 0.5) * beat, 0.46 * beat,
                      midi(note + 12), 0.075 * (1.0 if k % 2 == 0 else 0.72),
                      "cimbalom", rng)
        root = MENU_BASS[bar]
        add_voice(buf, bar * 4 * beat, 1.6 * beat, midi(root), 0.34,
                  "bass", rng)
        add_voice(buf, (bar * 4 + 2) * beat, 0.9 * beat, midi(root + 7),
                  0.2, "bass", rng)
        add_voice(buf, (bar * 4 + 3) * beat, 0.9 * beat, midi(root + 12),
                  0.16, "bass", rng)
    for b in range(32):
        pos = b % 4
        if pos in (0, 2):
            add_dum(buf, b * beat, 0.2 if pos == 0 else 0.15, rng, loop=True)
        else:
            add_tek(buf, b * beat, 0.085, rng, loop=True)
        add_shaker(buf, (b + 0.5) * beat, 0.042, rng, loop=True)
        if b % 8 == 4:
            add_clap(buf, b * beat, 0.07, rng, loop=True)
    for b in (0, 16):
        n = int(4 * beat * SR)
        base = int(b * beat * SR)
        phase = 0.0
        for i in range(n):
            t = i / n
            e = math.sin(math.pi * t) ** 2
            phase += TAU * 55.0 / SR
            idx = (base + i) % len(buf)
            buf[idx] += 0.07 * e * math.sin(phase)
    buf = apply_delay(buf, 0.375, 0.11, 0.18)
    buf = apply_delay(buf, 0.1875, 0.06, 0.14)
    buf = apply_reverb(buf, ((0.11, 0.14, 0.22), (0.19, 0.1, 0.2),
                             (0.27, 0.06, 0.18)), 0.5)
    finalize(buf, "music_menu.wav", 0.82)


RUN_LEAD_A = [
    (7, 9, 10, 11, 10, 9, 7, 9),
    (9, 10, 11, 12, 11, 10, 9, 8),
    (10, 11, 12, 14, 13, 12, 11, 10),
    (11, 10, 9, 8, 7, 9, 10, 7),
]
RUN_LEAD_B = [
    (7, 9, 10, 11, 12, 11, 10, 9),
    (9, 10, 11, 13, 12, 11, 10, 8),
    (10, 11, 13, 14, 13, 11, 10, 9),
    (11, 12, 13, 14, 12, 10, 9, 7),
]
RUN_ROOTS = (33, 33, 29, 31, 33, 26, 28, 33)


def make_run(rng):
    beat = 0.375
    buf = silent(64 * beat)
    seq = []
    for bar in range(16):
        pat = (RUN_LEAD_A if bar < 8 else RUN_LEAD_B)[bar % 4]
        for k, d in enumerate(pat):
            seq.append((bar * 4 + k * 0.5, 0.46, d,
                        1.0 if k % 4 == 0 else 0.86))
    play_deg(buf, beat, seq, 57, FREYGISH, 0.16, "lead", rng, detune=9.0)
    play_deg(buf, beat, seq, 45, HARMONIC_MINOR, 0.06, "square", rng)
    for bar in range(16):
        root = RUN_ROOTS[bar % 8]
        for k, d in enumerate((0, 0, 7, 0, 4, 0, 7, 0)):
            add_voice(buf, (bar * 4 + k * 0.5) * beat, 0.4 * beat,
                      midi(degree(root, FREYGISH, d)),
                      0.26 if k in (0, 4) else 0.19, "bass", rng)
        for k in (1.5, 3.5):
            for nd in (degree(root, FREYGISH, 0) + 24,
                       degree(root, FREYGISH, 3) + 24,
                       degree(root, FREYGISH, 4) + 24):
                add_voice(buf, (bar * 4 + k) * beat, 0.3 * beat,
                          midi(nd), 0.05, "pluck", rng)
    for b in range(64):
        pos = b % 8
        if pos in (0, 3, 6):
            add_dum(buf, b * beat, 0.3 if pos == 0 else 0.21, rng, loop=True)
        else:
            add_tek(buf, b * beat, 0.12, rng, loop=True)
        add_shaker(buf, b * beat, 0.05, rng, loop=True)
        if b % 4 in (1, 3):
            add_clap(buf, b * beat, 0.13, rng, loop=True)
        if b % 8 == 7:
            add_tek(buf, (b + 0.5) * beat, 0.09, rng, loop=True)
    buf = apply_delay(buf, 0.1875, 0.1, 0.16)
    buf = apply_reverb(buf, ((0.09, 0.13, 0.22), (0.17, 0.09, 0.2)), 0.38)
    finalize(buf, "music_run.wav", 0.82)


def make_shop(rng):
    beat = 0.5625
    buf = silent(32 * beat)
    seq = []
    patterns = [
        (7, 9, 11, 9, 8, 10, 12, 10),
        (9, 11, 12, 11, 10, 8, 9, 7),
        (11, 10, 8, 10, 11, 13, 11, 9),
        (7, 8, 10, 8, 9, 11, 9, 7),
    ]
    roots = (48, 48, 53, 51, 48, 48, 51, 53)
    for bar in range(8):
        for k, d in enumerate(patterns[bar % 4]):
            seq.append((bar * 4 + k * 0.5, 0.44, d,
                        1.0 if k % 2 == 0 else 0.7))
        root = roots[bar]
        add_voice(buf, bar * 4 * beat, 1.7 * beat, midi(root), 0.24,
                  "bass", rng)
        add_voice(buf, (bar * 4 + 2) * beat, 1.5 * beat, midi(root + 7),
                  0.15, "bass", rng)
        for k in (0, 2):
            add_voice(buf, (bar * 4 + k) * beat, 1.0 * beat,
                      midi(degree(root, HARMONIC_MINOR, 12 + (bar % 3))),
                      0.09, "bell", rng)
    play_deg(buf, beat, seq, 60, HARMONIC_MINOR, 0.17, "pluck", rng,
             detune=6.0)
    for b in range(32):
        pos = b % 4
        if pos == 0:
            add_dum(buf, b * beat, 0.2, rng, f0=140.0, loop=True)
        if pos in (1, 3):
            add_tek(buf, b * beat, 0.095, rng, loop=True)
        add_shaker(buf, (b + 0.5) * beat, 0.04, rng, loop=True)
    buf = apply_delay(buf, 0.28125, 0.09, 0.14)
    buf = apply_reverb(buf, ((0.13, 0.13, 0.2), (0.21, 0.08, 0.18)), 0.42)
    finalize(buf, "music_shop.wav", 0.82)


EVENT_MELODY = [
    (0, 0.5, 7, 1.0), (0.5, 0.5, 9, 0.82), (1, 0.5, 10, 0.86),
    (1.5, 0.5, 11, 0.88), (2, 1, 12, 0.96), (3, 1, 11, 0.9),
    (4, 0.5, 10, 0.92), (4.5, 0.5, 11, 0.8), (5, 0.5, 12, 0.84),
    (5.5, 0.5, 13, 0.86), (6, 1, 14, 1.0), (7, 1, 13, 0.92),
    (8, 0.5, 12, 0.94), (8.5, 0.5, 11, 0.8), (9, 0.5, 10, 0.82),
    (9.5, 0.5, 11, 0.84), (10, 1, 12, 0.94), (11, 1, 10, 0.9),
    (12, 0.5, 9, 0.9), (12.5, 0.5, 10, 0.82), (13, 0.5, 11, 0.84),
    (13.5, 0.5, 12, 0.86), (14, 1, 14, 1.0), (15, 1, 12, 0.92),
    (16, 0.5, 14, 1.0), (16.5, 0.5, 13, 0.86), (17, 0.5, 12, 0.88),
    (17.5, 0.5, 11, 0.84), (18, 1, 12, 0.94), (19, 1, 10, 0.9),
    (20, 0.5, 11, 0.92), (20.5, 0.5, 12, 0.84), (21, 0.5, 13, 0.86),
    (21.5, 0.5, 14, 0.9), (22, 1, 13, 0.94), (23, 1, 11, 0.9),
    (24, 0.5, 12, 0.92), (24.5, 0.5, 11, 0.82), (25, 0.5, 10, 0.84),
    (25.5, 0.5, 11, 0.84), (26, 1, 9, 0.92), (27, 1, 10, 0.9),
    (28, 0.5, 11, 0.92), (28.5, 0.5, 10, 0.82), (29, 0.5, 9, 0.8),
    (29.5, 0.5, 8, 0.78), (30, 1, 7, 1.0), (31, 1, 7, 0.92),
]
EVENT_CHORDS = [
    (57, 61, 64), (52, 56, 59), (55, 59, 62), (57, 61, 64),
    (57, 61, 64), (50, 53, 57), (52, 56, 59), (57, 61, 64),
]
EVENT_ROOTS = (33, 28, 31, 33, 33, 26, 28, 33)


def make_event(rng):
    beat = 0.5625
    buf = silent(32 * beat)
    play_deg(buf, beat, EVENT_MELODY, 57, FREYGISH, 0.22, "fanfare", rng,
             detune=7.0)
    harmony = [(st, ln, max(2, d - 2), a * 0.75)
               for st, ln, d, a in EVENT_MELODY]
    play_deg(buf, beat, harmony, 57, HARMONIC_MINOR, 0.16, "clarinet", rng,
             detune=6.0)
    for bar, chord in enumerate(EVENT_CHORDS):
        for k, note in enumerate(chord):
            add_detuned(buf, bar * 4 * beat, 3.8 * beat, midi(note),
                        0.045, "pad", rng, 5.0)
        for k in range(8):
            add_voice(buf, (bar * 4 + k * 0.5) * beat, 0.4 * beat,
                      midi(chord[k % 3] + 24),
                      0.075 if k % 2 == 0 else 0.05, "cimbalom", rng)
        root = EVENT_ROOTS[bar]
        add_voice(buf, bar * 4 * beat, 1.7 * beat, midi(root), 0.28,
                  "bass", rng)
        add_voice(buf, (bar * 4 + 2) * beat, 1.5 * beat, midi(root + 7),
                  0.17, "bass", rng)
        for k in (0, 2):
            for note in chord:
                add_voice(buf, (bar * 4 + k) * beat, 0.35 * beat,
                          midi(note + 12), 0.045, "pluck", rng)
    for b in range(32):
        pos = b % 4
        if pos in (0, 2):
            add_dum(buf, b * beat, 0.28 if pos == 0 else 0.2, rng, loop=True)
        else:
            add_tek(buf, b * beat, 0.13, rng, loop=True)
            add_clap(buf, b * beat, 0.12, rng, loop=True)
        add_shaker(buf, (b + 0.5) * beat, 0.055, rng, loop=True)
    buf = apply_delay(buf, 0.28125, 0.1, 0.16)
    buf = apply_reverb(buf, ((0.12, 0.14, 0.22), (0.2, 0.09, 0.2)), 0.45)
    finalize(buf, "music_event.wav", 0.82)


def sfx_coin(rng):
    buf = silent(0.26)
    add_voice(buf, 0.0, 0.14, midi(88), 0.7, "bell", rng)
    add_voice(buf, 0.045, 0.13, midi(92), 0.65, "bell", rng)
    add_voice(buf, 0.09, 0.16, midi(95), 0.6, "bell", rng)
    add_shaker(buf, 0.02, 0.12, rng, 0.05)
    finalize(buf, "sfx_coin.wav", 0.84, 0.006)


def sfx_jump(rng):
    buf = silent(0.3)
    add_whoosh(buf, 0.0, 0.28, 0.5, rng, 300.0, 2400.0, 0.42)
    add_voice(buf, 0.0, 0.24, 230.0, 0.28, "tri", rng)
    add_voice(buf, 0.16, 0.12, midi(86), 0.25, "bell", rng)
    finalize(buf, "sfx_jump.wav", 0.84, 0.008)


def sfx_slide(rng):
    buf = silent(0.32)
    add_whoosh(buf, 0.0, 0.3, 0.55, rng, 2600.0, 280.0, 0.34)
    add_noise(buf, 0.0, 0.28, 0.16, rng, 12.0, hp=0.6)
    add_voice(buf, 0.0, 0.26, 120.0, 0.2, "sine", rng)
    finalize(buf, "sfx_slide.wav", 0.84, 0.01)


def sfx_hit(rng):
    buf = silent(0.34)
    add_dum(buf, 0.0, 0.9, rng, f0=180.0, f1=38.0, dur=0.3)
    add_noise(buf, 0.0, 0.22, 0.42, rng, 18.0, hp=0.32)
    add_detuned(buf, 0.0, 0.26, 92.0, 0.35, "square", rng, 14.0)
    finalize(buf, "sfx_hit.wav", 0.84, 0.012)


def sfx_powerup(rng):
    buf = silent(0.62)
    for k, d in enumerate((7, 9, 11, 12, 14, 16)):
        add_voice(buf, k * 0.07, 0.36 - k * 0.02,
                  midi(degree(60, HARMONIC_MINOR, d)), 0.6 - k * 0.05,
                  "bell", rng)
        add_shaker(buf, k * 0.07, 0.08, rng, 0.035)
    add_whoosh(buf, 0.0, 0.34, 0.2, rng, 400.0, 3000.0, 0.2)
    buf = apply_reverb(buf, ((0.07, 0.28, 0.3), (0.13, 0.16, 0.28)), 0.5,
                       False)
    finalize(buf, "sfx_powerup.wav", 0.84, 0.016)


def sfx_unlock(rng):
    buf = silent(0.72)
    for k, d in enumerate((7, 10, 12, 14)):
        add_detuned(buf, k * 0.085, 0.56 - k * 0.04,
                    midi(degree(60, HARMONIC_MINOR, d)), 0.55, "bell", rng, 7.0)
    for d in (7, 11, 14):
        add_voice(buf, 0.3, 0.4, midi(degree(60, HARMONIC_MINOR, d)),
                  0.18, "tri", rng)
    add_shaker(buf, 0.0, 0.1, rng, 0.06)
    buf = apply_reverb(buf, ((0.09, 0.3, 0.32), (0.17, 0.18, 0.3)), 0.5,
                       False)
    finalize(buf, "sfx_unlock.wav", 0.84, 0.02)


def sfx_click(rng):
    buf = silent(0.085)
    add_voice(buf, 0.0, 0.05, 1500.0, 0.7, "sine", rng)
    add_voice(buf, 0.008, 0.04, 2300.0, 0.35, "sine", rng)
    add_noise(buf, 0.0, 0.014, 0.18, rng, 190.0, hp=0.7)
    finalize(buf, "sfx_click.wav", 0.84, 0.004)


def sfx_chaser(rng):
    buf = silent(0.3)
    for k, f in enumerate((112.0, 118.0)):
        st = k * 0.115
        add_detuned(buf, st, 0.105, f, 0.7, "square", rng, 12.0)
        add_noise(buf, st, 0.02, 0.1, rng, 110.0, hp=0.5)
    finalize(buf, "sfx_chaser.wav", 0.84, 0.006)


def sfx_finish(rng):
    buf = silent(0.78)
    for k, d in enumerate((7, 9, 11, 14)):
        add_detuned(buf, k * 0.11, 0.45 - k * 0.03,
                    midi(degree(60, HARMONIC_MINOR, d)), 0.5, "fanfare", rng, 8.0)
    for d in (7, 11, 14):
        add_voice(buf, 0.45, 0.3, midi(degree(60, HARMONIC_MINOR, d)),
                  0.24, "tri", rng)
    add_dum(buf, 0.0, 0.35, rng, f0=140.0)
    buf = apply_reverb(buf, ((0.1, 0.26, 0.3), (0.18, 0.16, 0.28)), 0.5,
                       False)
    finalize(buf, "sfx_finish.wav", 0.84, 0.02)


def sfx_daily(rng):
    buf = silent(0.62)
    for k, d in enumerate((14, 16, 13, 17, 12, 15, 19)):
        add_voice(buf, k * 0.065, 0.32, midi(degree(60, HARMONIC_MINOR, d)),
                  0.48 - k * 0.03, "bell", rng)
        add_noise(buf, k * 0.065, 0.035, 0.1, rng, 85.0, hp=0.85)
    buf = apply_reverb(buf, ((0.06, 0.3, 0.32), (0.12, 0.18, 0.3)), 0.5,
                       False)
    finalize(buf, "sfx_daily.wav", 0.84, 0.015)


def verify():
    music = {
        "music_menu.wav": (18.0, 28.0),
        "music_run.wav": (18.0, 28.0),
        "music_shop.wav": (14.0, 22.0),
        "music_event.wav": (14.0, 22.0),
    }
    sfx = ("sfx_coin.wav", "sfx_jump.wav", "sfx_slide.wav", "sfx_hit.wav",
           "sfx_powerup.wav", "sfx_unlock.wav", "sfx_click.wav",
           "sfx_chaser.wav", "sfx_finish.wav", "sfx_daily.wav")
    total = 0
    ok = True
    print("verification:")
    for name in list(music) + list(sfx):
        path = os.path.join(AUDIO, name)
        if not os.path.isfile(path):
            print("  %s MISSING" % name)
            ok = False
            continue
        size = os.path.getsize(path)
        total += size
        with wave.open(path, "rb") as w:
            ch, sw, fr, frames = (w.getnchannels(), w.getsampwidth(),
                                  w.getframerate(), w.getnframes())
            data = w.readframes(frames)
        vals = struct.unpack("<%dh" % frames, data)
        peak = max((abs(v) for v in vals), default=0) / 32767.0
        dur = frames / float(fr)
        if name in music:
            lo, hi = music[name]
        else:
            lo, hi = 0.05, 0.8
        good = ch == 1 and sw == 2 and fr == SR and lo <= dur <= hi and peak <= 0.85
        ok = ok and good
        print("  %-20s %6.3fs  %dch/%dbit/%dHz  peak=%.3f  %s"
              % (name, dur, ch, sw * 8, fr, peak, "OK" if good else "FAIL"))
    print("total size: %.2f MB" % (total / (1024.0 * 1024.0)))
    print("all checks passed: %s" % ok)


def main():
    os.makedirs(AUDIO, exist_ok=True)
    seeds = {"menu": 1101, "run": 2203, "shop": 3307,
             "event": 4409, "sfx": 5501}
    make_menu(random.Random(seeds["menu"]))
    make_run(random.Random(seeds["run"]))
    make_shop(random.Random(seeds["shop"]))
    make_event(random.Random(seeds["event"]))
    for k, fn in enumerate((sfx_coin, sfx_jump, sfx_slide, sfx_hit,
                            sfx_powerup, sfx_unlock, sfx_click, sfx_chaser,
                            sfx_finish, sfx_daily)):
        fn(random.Random(seeds["sfx"] + k * 97))
    verify()


if __name__ == "__main__":
    main()
