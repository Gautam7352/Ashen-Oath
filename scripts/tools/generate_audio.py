"""Synthesize crisp dark-fantasy ARPG sound effects and ambient music loops into assets/audio/.
Uses Python standard library only (zero external dependencies).
"""

import math
import os
import random
import struct
import wave

SAMPLE_RATE = 22050
OUT_DIR = os.path.join(os.path.dirname(os.path.dirname(os.path.dirname(__file__))), "assets", "audio")
os.makedirs(OUT_DIR, exist_ok=True)


def clamp(v, lo=-1.0, hi=1.0):
    return lo if v < lo else (hi if v > hi else v)


def save_wav(name: str, samples: list[float]):
    path = os.path.join(OUT_DIR, name)
    with wave.open(path, "w") as wf:
        wf.setnchannels(1)
        wf.setsampwidth(2)
        wf.setframerate(SAMPLE_RATE)
        frames = bytearray()
        for s in samples:
            val = int(clamp(s) * 32767.0)
            frames += struct.pack("<h", val)
        wf.writeframes(frames)


def lp_filter(samples: list[float], cutoff_hz: float) -> list[float]:
    rc = 1.0 / (2.0 * math.pi * cutoff_hz)
    dt = 1.0 / SAMPLE_RATE
    alpha = dt / (rc + dt)
    out = []
    y = 0.0
    for x in samples:
        y += alpha * (x - y)
        out.append(y)
    return out


def env_ad(t: float, dur: float, att: float = 0.005, power: float = 2.0) -> float:
    if t < att:
        return t / max(att, 1e-6)
    rem = max(0.0, 1.0 - (t - att) / max(dur - att, 1e-6))
    return rem ** power


def gen_swing(freq_hi: float, freq_lo: float, dur: float) -> list[float]:
    n = int(dur * SAMPLE_RATE)
    rng = random.Random(int(freq_hi))
    raw = []
    phase = 0.0
    for i in range(n):
        t = i / SAMPLE_RATE
        p = t / dur
        noise = rng.uniform(-1.0, 1.0)
        freq = freq_hi * (1.0 - p) + freq_lo * p
        phase += 2.0 * math.pi * freq / SAMPLE_RATE
        env = math.sin(math.pi * p) ** 1.3
        raw.append((noise * 0.65 + math.sin(phase) * 0.25) * env * 0.6)
    return lp_filter(raw, 1800.0)


def gen_hit(heavy: bool = False) -> list[float]:
    dur = 0.22 if heavy else 0.14
    n = int(dur * SAMPLE_RATE)
    rng = random.Random(101 if heavy else 42)
    out = []
    phase = 0.0
    for i in range(n):
        t = i / SAMPLE_RATE
        f = (130.0 if heavy else 175.0) * math.exp(-t * 14.0) + 42.0
        phase += 2.0 * math.pi * f / SAMPLE_RATE
        body = math.sin(phase) * env_ad(t, dur, 0.002, 2.2)
        crunch = rng.uniform(-1.0, 1.0) * env_ad(t, dur * 0.55, 0.001, 3.0) * 0.45
        out.append((body * 0.85 + crunch) * (0.95 if heavy else 0.78))
    return lp_filter(out, 2200.0)


def gen_crit() -> list[float]:
    dur = 0.34
    n = int(dur * SAMPLE_RATE)
    out = []
    rng = random.Random(77)
    p1 = p2 = 0.0
    for i in range(n):
        t = i / SAMPLE_RATE
        p1 += 2.0 * math.pi * (140.0 * math.exp(-t * 10.0) + 48.0) / SAMPLE_RATE
        p2 += 2.0 * math.pi * (880.0 + 220.0 * math.exp(-t * 16.0)) / SAMPLE_RATE
        thud = math.sin(p1) * env_ad(t, 0.24, 0.002, 2.0) * 0.75
        ring = (math.sin(p2) + 0.5 * math.sin(p2 * 1.5)) * env_ad(t, dur, 0.004, 2.6) * 0.32
        hit = rng.uniform(-1.0, 1.0) * env_ad(t, 0.08, 0.001, 3.0) * 0.35
        out.append(thud + ring + hit)
    return out


def gen_resisted() -> list[float]:
    dur = 0.16
    n = int(dur * SAMPLE_RATE)
    out = []
    for i in range(n):
        t = i / SAMPLE_RATE
        s = (math.sin(2 * math.pi * 620 * t) + 0.7 * math.sin(2 * math.pi * 915 * t)) * 0.35
        out.append(s * env_ad(t, dur, 0.001, 3.2))
    return out


def gen_ethereal_slash() -> list[float]:
    dur = 0.28
    n = int(dur * SAMPLE_RATE)
    rng = random.Random(303)
    out = []
    for i in range(n):
        t = i / SAMPLE_RATE
        p = t / dur
        shimmer = math.sin(2 * math.pi * (520 + 680 * p) * t) * 0.28
        shimmer += math.sin(2 * math.pi * (780 + 420 * (1 - p)) * t) * 0.2
        air = rng.uniform(-1.0, 1.0) * 0.22
        out.append((shimmer + air) * math.sin(math.pi * p))
    return lp_filter(out, 3200.0)


def gen_dodge() -> list[float]:
    return gen_swing(420.0, 130.0, 0.20)


def gen_takedown() -> list[float]:
    dur = 0.55
    n = int(dur * SAMPLE_RATE)
    rng = random.Random(909)
    out = []
    p1 = 0.0
    for i in range(n):
        t = i / SAMPLE_RATE
        f = 160.0 * math.exp(-t * 6.0) + 34.0
        p1 += 2.0 * math.pi * f / SAMPLE_RATE
        boom = math.sin(p1) * env_ad(t, dur, 0.003, 1.9) * 0.85
        gong = (math.sin(2 * math.pi * 220 * t) + 0.5 * math.sin(2 * math.pi * 330 * t)) * env_ad(t, dur, 0.01, 2.2) * 0.28
        crack = rng.uniform(-1.0, 1.0) * env_ad(t, 0.14, 0.001, 2.8) * 0.45
        out.append(boom + gong + crack)
    return lp_filter(out, 2400.0)


def gen_chime(notes: list[float], step: float = 0.08, tail: float = 0.45) -> list[float]:
    total = step * len(notes) + tail
    n = int(total * SAMPLE_RATE)
    out = [0.0] * n
    for idx, freq in enumerate(notes):
        start = int(idx * step * SAMPLE_RATE)
        dur = tail + 0.1
        for i in range(int(dur * SAMPLE_RATE)):
            pos = start + i
            if pos >= n:
                break
            t = i / SAMPLE_RATE
            e = env_ad(t, dur, 0.006, 2.4)
            out[pos] += (math.sin(2 * math.pi * freq * t) + 0.35 * math.sin(4 * math.pi * freq * t)) * e * 0.32
    return out


def gen_crate_smash() -> list[float]:
    dur = 0.24
    n = int(dur * SAMPLE_RATE)
    rng = random.Random(515)
    out = []
    for i in range(n):
        t = i / SAMPLE_RATE
        burst = rng.uniform(-1.0, 1.0) * env_ad(t, dur, 0.002, 2.5) * 0.7
        thud = math.sin(2 * math.pi * (110.0 * math.exp(-t * 14.0) + 45.0) * t) * env_ad(t, 0.16, 0.001, 2.2) * 0.5
        out.append(burst + thud)
    return lp_filter(out, 1900.0)


def gen_ambient_loop(boss: bool = False) -> list[float]:
    bpm = 112.0 if boss else 72.0
    beat = 60.0 / bpm
    bars = 4
    dur = beat * 4 * bars
    n = int(dur * SAMPLE_RATE)
    out = [0.0] * n

    # D minor dark-whimsical chord progression: Dm -> Bb -> Gm -> A7
    roots = [73.42, 58.27, 49.00, 55.00]
    arps = [
        [293.66, 349.23, 440.00, 587.33],
        [233.08, 293.66, 349.23, 466.16],
        [196.00, 233.08, 293.66, 392.00],
        [220.00, 277.18, 329.63, 440.00],
    ]

    for i in range(n):
        t = i / SAMPLE_RATE
        bar_idx = int(t / (beat * 4)) % bars
        bar_t = t % (beat * 4)
        # Warm dark pad
        r = roots[bar_idx]
        pad = (
            math.sin(2 * math.pi * r * t)
            + 0.45 * math.sin(2 * math.pi * r * 1.5 * t)
            + 0.25 * math.sin(2 * math.pi * r * 2.0 * t + math.sin(t * 0.6))
        ) * (0.14 if boss else 0.11)

        # Plucked harp / dark celesta arpeggio
        sub_step = beat * (0.5 if boss else 1.0)
        step_idx = int(bar_t / sub_step)
        st = bar_t % sub_step
        nf = arps[bar_idx][step_idx % 4]
        pluck = math.sin(2 * math.pi * nf * t) * math.exp(-st * (6.0 if boss else 3.8)) * (0.11 if boss else 0.08)

        drum = 0.0
        if boss:
            bt = t % beat
            drum = math.sin(2 * math.pi * (85.0 * math.exp(-bt * 18.0) + 38.0) * bt) * math.exp(-bt * 9.0) * 0.22

        out[i] = pad + pluck + drum

    # Seamless crossfade edge softening
    fade = int(0.08 * SAMPLE_RATE)
    for i in range(fade):
        w = i / fade
        out[i] *= w
        out[n - 1 - i] *= w
    return lp_filter(out, 1600.0 if boss else 1350.0)


def main():
    save_wav("swing_1.wav", gen_swing(680, 170, 0.16))
    save_wav("swing_2.wav", gen_swing(820, 210, 0.15))
    save_wav("swing_heavy.wav", gen_swing(420, 95, 0.28))
    save_wav("hit_light.wav", gen_hit(False))
    save_wav("hit_heavy.wav", gen_hit(True))
    save_wav("hit_crit.wav", gen_crit())
    save_wav("hit_resisted.wav", gen_resisted())
    save_wav("ethereal_slash.wav", gen_ethereal_slash())
    save_wav("dodge.wav", gen_dodge())
    save_wav("takedown.wav", gen_takedown())
    save_wav("potion.wav", gen_chime([440, 587.33, 880], 0.05, 0.28))
    save_wav("coin.wav", gen_chime([987.77, 1318.5], 0.05, 0.22))
    save_wav("secret.wav", gen_chime([293.66, 349.23, 440, 587.33, 698.46], 0.09, 0.65))
    save_wav("levelup.wav", gen_chime([293.66, 440, 587.33, 880], 0.08, 0.70))
    save_wav("crate.wav", gen_crate_smash())
    save_wav("music_explore.wav", gen_ambient_loop(False))
    save_wav("music_boss.wav", gen_ambient_loop(True))
    save_wav("amb_village.wav", gen_ambience(110.0, 220.0, 0.14, 11))
    save_wav("amb_graveyard.wav", gen_ambience(180.0, 420.0, 0.22, 23))
    save_wav("amb_crypt.wav", gen_ambience(68.0, 145.0, 0.18, 37))
    save_wav("amb_swamp.wav", gen_ambience(92.0, 260.0, 0.20, 53))
    print(f"Generated 21 audio assets in {OUT_DIR}")


def gen_ambience(low_hz: float, high_hz: float, amp: float, seed_val: int) -> list[float]:
    dur = 6.0
    n = int(dur * SAMPLE_RATE)
    rng = random.Random(seed_val)
    raw = []
    for i in range(n):
        t = i / SAMPLE_RATE
        drone = math.sin(2 * math.pi * low_hz * t) * 0.38
        swirl = math.sin(2 * math.pi * (high_hz * (0.85 + 0.15 * math.sin(t * 0.9))) * t) * 0.14
        wind = rng.uniform(-1.0, 1.0) * (0.42 + 0.25 * math.sin(t * 0.7))
        raw.append((drone + swirl + wind) * amp)
    fade = int(0.25 * SAMPLE_RATE)
    for i in range(fade):
        w = i / fade
        raw[i] *= w
        raw[n - 1 - i] *= w
    return lp_filter(raw, high_hz * 1.8)


if __name__ == "__main__":
    main()
