import math
import os
import random
import struct
import wave

RATE = 22050
OUT = os.path.join(os.path.dirname(__file__), "..", "assets", "audio")
os.makedirs(OUT, exist_ok=True)

VOWELS = [(730, 1090), (530, 1840), (300, 2300), (610, 1030), (440, 1020), (850, 1220)]


def syllable(seed, duration, pitch, rough=False):
    rng = random.Random(seed)
    n = int(RATE * duration)
    f1, f2 = VOWELS[seed % len(VOWELS)]
    samples = []
    phase = rng.random() * 6.28
    for i in range(n):
        t = i / RATE
        u = i / max(1, n - 1)
        env = math.sin(math.pi * u) ** 0.7
        wobble = 1.0 + 0.012 * math.sin(2 * math.pi * 5.5 * t + seed)
        p = pitch * wobble * (1.0 - 0.18 * u)
        phase += 2 * math.pi * p / RATE
        waveval = 0.0
        for harmonic in range(1, 13):
            hp = phase * harmonic
            a1 = 1 / (1 + ((harmonic * p - f1) / 180) ** 2)
            a2 = 0.6 / (1 + ((harmonic * p - f2) / 260) ** 2)
            waveval += (a1 + a2) * math.sin(hp) / harmonic
        if rough:
            waveval += 0.18 * rng.uniform(-1, 1) * env
        waveval *= env * 0.55
        samples.append(max(-1.0, min(1.0, waveval)))
    return samples


def build(name, count, pitch, duration, seed, rough=False, pause=0.04):
    chunks = []
    for i in range(count):
        chunks.append(syllable(seed + i * 7, duration, pitch * (1 + 0.06 * (i % 3)), rough))
        chunks.append([0.0] * int(RATE * pause))
    data = [s for chunk in chunks for s in chunk]
    peak = max(0.001, max(abs(s) for s in data))
    scale = 0.72 / peak
    frames = b"".join(struct.pack("<h", int(max(-1, min(1, s * scale)) * 32767)) for s in data)
    with wave.open(os.path.join(OUT, name), "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(RATE)
        w.writeframes(frames)


build("voice_jump.wav", 2, 190, 0.16, 11)
build("voice_coin.wav", 2, 240, 0.13, 23)
build("voice_watchout.wav", 3, 165, 0.19, 31, rough=True)
build("voice_rabbi.wav", 4, 105, 0.22, 47, rough=True)
build("voice_record.wav", 3, 215, 0.16, 59)
build("voice_bus.wav", 3, 180, 0.18, 67)
build("voice_zip.wav", 3, 260, 0.15, 73)
build("voice_train.wav", 3, 170, 0.2, 83)
build("voice_finish.wav", 4, 205, 0.18, 97)
print("generated voice cues")
