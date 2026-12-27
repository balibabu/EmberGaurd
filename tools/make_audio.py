import math
import os
import random
import struct
import wave

SR = 22050
ROOT = os.path.normpath(os.path.join(os.path.dirname(os.path.abspath(__file__)), ".."))
OUT = os.path.join(ROOT, "assets", "audio")


def silence(duration):
    return [0.0] * int(SR * duration)


def sweep(freq_start, freq_end, duration, decay, gain=1.0):
    n = int(SR * duration)
    phase = 0.0
    out = []
    for i in range(n):
        t = i / n
        freq = freq_start + (freq_end - freq_start) * t
        phase += 2.0 * math.pi * freq / SR
        out.append(math.sin(phase) * math.exp(-decay * i / SR) * gain)
    return out


def noise(duration, gain=1.0, seed=1):
    rng = random.Random(seed)
    n = int(SR * duration)
    return [rng.uniform(-1.0, 1.0) * gain for _ in range(n)]


def lowpass(samples, cutoff_start, cutoff_end=None):
    cutoff_end = cutoff_start if cutoff_end is None else cutoff_end
    out = []
    y = 0.0
    n = len(samples)
    for i, x in enumerate(samples):
        cutoff = cutoff_start + (cutoff_end - cutoff_start) * i / max(n - 1, 1)
        alpha = 1.0 - math.exp(-2.0 * math.pi * cutoff / SR)
        y += alpha * (x - y)
        out.append(y)
    return out


def envelope(samples, attack=0.002, release=0.02):
    n = len(samples)
    a = max(int(SR * attack), 1)
    r = max(int(SR * release), 1)
    return [s * min(1.0, i / a, (n - i) / r) for i, s in enumerate(samples)]


def mix(*layers):
    n = max(len(layer) for layer in layers)
    out = [0.0] * n
    for layer in layers:
        for i, s in enumerate(layer):
            out[i] += s
    peak = max(1e-6, max(abs(s) for s in out))
    if peak > 0.95:
        out = [s * 0.95 / peak for s in out]
    return out


def bell(freq, duration, decays=(6.0, 10.0, 16.0), ratios=(1.0, 2.76, 5.4), gains=(1.0, 0.5, 0.25)):
    n = int(SR * duration)
    out = [0.0] * n
    for ratio, decay, gain in zip(ratios, decays, gains):
        for i in range(n):
            out[i] += math.sin(2.0 * math.pi * freq * ratio * i / SR) * math.exp(-decay * i / SR) * gain
    return out


def write(name, samples):
    path = os.path.join(OUT, name)
    with wave.open(path, "wb") as handle:
        handle.setnchannels(1)
        handle.setsampwidth(2)
        handle.setframerate(SR)
        frames = b"".join(struct.pack("<h", int(max(-1.0, min(1.0, s)) * 32767)) for s in samples)
        handle.writeframes(frames)
    print("wrote", name, "%.2fs" % (len(samples) / SR))


def make_ambience():
    duration = 4.0
    n = int(SR * duration)
    rng = random.Random(7)
    brown = []
    b = 0.0
    for _ in range(n):
        b = 0.985 * b + 0.03 * rng.uniform(-1.0, 1.0)
        brown.append(b * 2.2)
    rumble = lowpass(noise(duration, 0.5, seed=3), 120)
    crackle = [0.0] * n
    for _ in range(48):
        start = rng.randrange(0, n - 400)
        length = rng.randrange(60, 260)
        gain = rng.uniform(0.25, 0.9)
        for i in range(length):
            crackle[start + i] += rng.uniform(-1.0, 1.0) * gain * math.exp(-40.0 * i / SR)
    crackle = lowpass(crackle, 2600)
    slow = [1.0 + 0.25 * math.sin(2.0 * math.pi * 0.7 * i / SR) for i in range(n)]
    samples = [(brown[i] + rumble[i] * 0.6) * slow[i] + crackle[i] for i in range(n)]
    fade = int(SR * 0.25)
    for i in range(fade):
        t = i / fade
        samples[i] = samples[i] * t + samples[n - fade + i] * (1.0 - t)
    samples = samples[: n - fade]
    write("ambience.wav", envelope(samples, 0.01, 0.01))


def main():
    os.makedirs(OUT, exist_ok=True)
    write("block_rain.wav", mix(sweep(1500, 950, 0.09, 40.0), lowpass(noise(0.03, 0.6, seed=11), 5000)))
    write("block_heavy.wav", mix(sweep(280, 130, 0.16, 18.0), lowpass(noise(0.08, 0.8, seed=12), 1200)))
    write("chime.wav", bell(880, 0.5))
    write("button.wav", mix(sweep(660, 520, 0.07, 55.0), lowpass(noise(0.015, 0.4, seed=13), 4000)))
    fizzle = lowpass(noise(0.24, 1.0, seed=14), 3200, 500)
    fizzle = [s * math.exp(-13.0 * i / SR) for i, s in enumerate(fizzle)]
    write("fizzle.wav", mix(fizzle, sweep(140, 90, 0.2, 24.0, 0.7)))
    whoosh = lowpass(noise(0.9, 1.0, seed=15), 1900, 180)
    whoosh = [s * min(1.0, i / (SR * 0.03)) * math.exp(-4.5 * i / SR) for i, s in enumerate(whoosh)]
    write("extinguish.wav", mix(whoosh, sweep(75, 45, 0.5, 9.0, 0.8)))
    make_ambience()


if __name__ == "__main__":
    main()
