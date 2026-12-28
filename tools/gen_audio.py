#!/usr/bin/env python3
"""Synthesises the original soundtrack, ambience and effects. No samples are used."""
import os
import wave
import numpy as np

SR = 22050
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "assets", "audio")
rng = np.random.default_rng(11)


def t(sec):
    return np.arange(int(SR * sec)) / SR


def save(name, x, peak=0.8):
    x = x / (np.abs(x).max() + 1e-9) * peak
    with wave.open(os.path.join(OUT, name + ".wav"), "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(SR)
        w.writeframes((x * 32767).astype(np.int16).tobytes())


def lowpass(x, cutoff):
    f = np.fft.rfft(x)
    fr = np.fft.rfftfreq(len(x), 1 / SR)
    return np.fft.irfft(f / (1 + (fr / cutoff) ** 4), len(x))


def bandpass(x, lo, hi):
    f = np.fft.rfft(x)
    fr = np.fft.rfftfreq(len(x), 1 / SR)
    f *= ((fr / lo) ** 4 / (1 + (fr / lo) ** 4)) / (1 + (fr / hi) ** 4)
    return np.fft.irfft(f, len(x))


def reverb(x, sec=2.2, wet=0.45):
    """Circular convolution, so that loops stay seamless."""
    n = len(x)
    ir = rng.standard_normal(int(SR * sec)) * np.exp(-t(sec) * 3.2)
    ir = lowpass(ir, 2600)
    ir /= np.sqrt((ir ** 2).sum())
    pad = np.zeros(n)
    pad[:len(ir)] = ir
    y = np.fft.irfft(np.fft.rfft(x) * np.fft.rfft(pad), n)
    return x * (1 - wet) + y * wet


def hz(midi):
    return 440 * 2 ** ((midi - 69) / 12)


def add(track, sig, at):
    i = int(at * SR) % len(track)
    idx = (np.arange(len(sig)) + i) % len(track)
    np.add.at(track, idx, sig)


def env(sec, a, r):
    x = np.ones(int(SR * sec))
    na, nr = int(SR * a), int(SR * r)
    x[:na] = np.linspace(0, 1, na)
    x[-nr:] *= np.linspace(1, 0, nr)
    return x


def choir(midi, sec, vowel=(620, 1050, 2400)):
    """Wordless chant: detuned harmonic voices shaped by vowel formants."""
    tt = t(sec)
    out = np.zeros_like(tt)
    for det in (-0.09, 0.0, 0.08):
        f = hz(midi + det)
        vib = np.sin(2 * np.pi * (4.6 + det * 8) * tt) * 0.006
        ph = 2 * np.pi * np.cumsum(f * (1 + vib)) / SR
        for h in range(1, 16):
            fh = f * h
            g = sum(a * np.exp(-((fh - c) / 140) ** 2) for c, a in zip(vowel, (1.0, 0.6, 0.25))) + 0.12 / h
            out += g / h ** 0.5 * np.sin(ph * h)
    return out * env(sec, min(1.6, sec / 3), min(1.8, sec / 3))


def drone(midi, sec):
    tt = t(sec)
    out = sum(np.sin(2 * np.pi * hz(midi + d) * tt * h) / h ** 1.6 for d in (-0.05, 0.05) for h in range(1, 7))
    return out * env(sec, 1.5, 1.5) * (0.85 + 0.15 * np.sin(2 * np.pi * tt / sec * 3))


def pluck(midi, sec=1.6):
    """Karplus-Strong lyre."""
    n = int(SR / hz(midi))
    buf = rng.uniform(-1, 1, n)
    buf = (buf + np.roll(buf, 1)) / 2
    out = np.empty(int(SR * sec))
    for i in range(len(out)):
        out[i] = buf[i % n]
        buf[i % n] = 0.497 * (buf[i % n] + buf[(i + 1) % n])
    return out * env(sec, 0.002, 0.3)


def drum(f=62, sec=0.9):
    tt = t(sec)
    body = np.sin(2 * np.pi * (f * tt + 30 * (1 - np.exp(-tt * 18)) / 18)) * np.exp(-tt * 5)
    skin = lowpass(rng.standard_normal(len(tt)), 900) * np.exp(-tt * 24)
    return body + skin * 0.6


def bell(midi, sec=5.0):
    tt = t(sec)
    f = hz(midi)
    return sum(a * np.sin(2 * np.pi * f * r * tt) * np.exp(-tt * d)
               for r, a, d in ((1, 1, 0.8), (2.0, 0.5, 1.2), (2.76, 0.4, 1.7), (5.4, 0.2, 3.0)))


def music_sanctuary():
    L = 48.0
    tr = np.zeros(int(SR * L))
    # D Phrygian-dominant colour: D Eb F# G A Bb C
    chords = [(50, 57, 62), (51, 58, 63), (48, 55, 63), (50, 57, 66)]
    for i, ch in enumerate(chords):
        at = i * 12.0
        add(tr, drone(ch[0] - 12, 13.5) * 0.30, at)
        for n in ch:
            add(tr, choir(n, 13.0) * 0.13, at + rng.uniform(0, 0.4))
    melody = [62, 63, 66, 67, 69, 67, 66, 63, 62, 69, 70, 69, 66, 67, 63, 62]
    for i, n in enumerate(melody):
        add(tr, pluck(n + 12, 2.6) * 0.45, i * 3.0 + 1.0)
        if i % 3 == 0:
            add(tr, pluck(n, 2.2) * 0.35, i * 3.0 + 1.75)
    add(tr, bell(62) * 0.12, 0.0)
    add(tr, bell(57) * 0.10, 24.0)
    save("music_sanctuary", reverb(tr, 2.8, 0.5), 0.7)


def music_dungeon():
    L = 40.0
    tr = np.zeros(int(SR * L))
    add(tr, drone(26, L) * 0.5, 0)
    for i, n in enumerate((38, 39, 36, 37)):
        add(tr, drone(n, 11.0) * 0.22, i * 10.0)
        add(tr, choir(n + 12, 9.0, (420, 780, 2300)) * 0.09, i * 10.0 + 2)
        add(tr, choir(n + 18, 6.0, (350, 650, 2200)) * 0.05, i * 10.0 + 5)
    for k in range(16):
        add(tr, drum(52) * 0.55, k * 2.5)
        if k % 4 == 3:
            add(tr, drum(70) * 0.3, k * 2.5 + 0.42)
    for at, n in ((4, 74), (13, 73), (23, 68), (33, 75)):
        add(tr, pluck(n, 3.0) * 0.22, at)
    save("music_dungeon", reverb(tr, 3.0, 0.45), 0.65)


def music_boss():
    L = 24.0
    tr = np.zeros(int(SR * L))
    add(tr, drone(26, L) * 0.4, 0)
    for k in range(64):
        add(tr, drum(58, 0.5) * (0.9 if k % 4 == 0 else 0.4), k * 0.375)
    seq = [38, 38, 39, 38, 41, 39, 38, 37]
    for i, n in enumerate(seq):
        add(tr, choir(n + 12, 3.2) * 0.2, i * 3.0)
        add(tr, choir(n + 19, 3.2) * 0.12, i * 3.0)
        for s in range(8):
            add(tr, pluck(n + 24 + (0, 1, 4, 1)[s % 4], 0.5) * 0.25, i * 3.0 + s * 0.375)
    save("music_boss", reverb(tr, 1.6, 0.35), 0.75)


def ambience():
    L = 20.0
    n = int(SR * L)
    wind = bandpass(rng.standard_normal(n), 120, 500)
    wind *= 0.6 + 0.4 * np.sin(2 * np.pi * t(L) / L * 2)
    drips = np.zeros(n)
    for _ in range(16):
        f = rng.uniform(900, 1900)
        tt = t(0.18)
        add(drips, np.sin(2 * np.pi * (f + 900 * tt) * tt) * np.exp(-tt * 30) * rng.uniform(0.3, 1), rng.uniform(0, L))
    save("amb_dungeon", wind / np.abs(wind).max() * 0.35 + reverb(drips, 1.8, 0.6) * 0.7, 0.5)
    fire = np.zeros(n)
    for _ in range(420):
        tt = t(0.02)
        add(fire, bandpass(rng.standard_normal(len(tt)), 1200, 5000) * np.exp(-tt * 260) * rng.uniform(0.1, 1) ** 2, rng.uniform(0, L))
    save("amb_sanctuary", fire / np.abs(fire).max() * 0.6 + wind / np.abs(wind).max() * 0.15, 0.35)


def music_blackened():
    L = 48.0
    tr = np.zeros(int(SR * L))
    add(tr, drone(33, L) * 0.3, 0)
    for i, ch in enumerate(((45, 52, 60), (43, 50, 58), (41, 48, 57), (44, 52, 59))):
        add(tr, drone(ch[0] - 12, 13.0) * 0.22, i * 12.0)
        for n in ch:
            add(tr, choir(n, 11.0, (500, 900, 2300)) * 0.09, i * 12.0 + rng.uniform(0, 0.6))
    for k, n in enumerate((69, 72, 71, 64, 67, 65, 64, 60, 62, 65, 64, 57)):
        add(tr, pluck(n, 3.2) * 0.34, k * 4.0 + 1.5)
    for k in range(12):
        add(tr, drum(48) * 0.45, k * 4.0)
        add(tr, drum(48) * 0.25, k * 4.0 + 0.5)
    add(tr, bell(45, 7.0) * 0.14, 0.0)
    add(tr, bell(45, 7.0) * 0.10, 24.0)
    save("music_blackened", reverb(tr, 3.2, 0.5), 0.65)


def ambience_forest():
    L = 20.0
    n = int(SR * L)
    wind = bandpass(rng.standard_normal(n), 200, 900) * (0.55 + 0.45 * np.sin(2 * np.pi * t(L) / L * 3))
    calls = np.zeros(n)
    for _ in range(5):
        tt = t(0.7)
        hoot = np.sin(2 * np.pi * (430 - 60 * tt) * tt) * np.sin(np.pi * tt / 0.7) ** 2
        add(calls, hoot * rng.uniform(0.3, 0.8), rng.uniform(0, L))
    for _ in range(30):
        tt = t(0.05)
        add(calls, bandpass(rng.standard_normal(len(tt)), 900, 3000) * np.exp(-tt * 90) * 0.4, rng.uniform(0, L))
    save("amb_forest", wind / np.abs(wind).max() * 0.6 + reverb(calls, 2.0, 0.6), 0.4)


def music_frontier():
    L = 48.0
    tr = np.zeros(int(SR * L))
    add(tr, drone(28, L) * 0.3, 0)
    for i, ch in enumerate(((52, 59, 66), (50, 57, 64), (55, 59, 62), (47, 54, 62))):
        add(tr, drone(ch[0] - 12, 13.0) * 0.18, i * 12.0)
        for n in ch:
            add(tr, choir(n + 12, 11.0, (700, 1200, 2700)) * 0.06, i * 12.0 + rng.uniform(0, 1.0))
    for k, n in enumerate((76, 83, 81, 78, 74, 78, 76, 71, 74, 81, 79, 78, 76, 83, 86, 83)):
        add(tr, bell(n, 3.5) * 0.09, k * 3.0 + 0.5)
        if k % 2 == 0:
            add(tr, pluck(n - 24, 3.0) * 0.3, k * 3.0 + 1.6)
    for k in range(8):
        add(tr, drum(44) * 0.4, k * 6.0)
    save("music_frontier", reverb(tr, 3.6, 0.55), 0.65)


def ambience_snow():
    L = 20.0
    n = int(SR * L)
    gust = bandpass(rng.standard_normal(n), 300, 1400) * (0.5 + 0.5 * np.sin(2 * np.pi * t(L) / L * 2)) ** 2
    howl = bandpass(rng.standard_normal(n), 600, 760) * (0.5 + 0.5 * np.sin(2 * np.pi * t(L) / L * 5 + 1)) ** 3
    low = bandpass(rng.standard_normal(n), 80, 260)
    save("amb_snow", gust / np.abs(gust).max() * 0.6 + howl / np.abs(howl).max() * 0.35 + low / np.abs(low).max() * 0.3, 0.4)


def music_dominion():
    L = 48.0
    tr = np.zeros(int(SR * L))
    add(tr, drone(24, L) * 0.4, 0)
    for i, n in enumerate((36, 37, 34, 39)):
        add(tr, drone(n, 13.0) * 0.2, i * 12.0)
        add(tr, choir(n + 12, 11.0, (400, 700, 2100)) * 0.09, i * 12.0 + 0.5)
        add(tr, choir(n + 13, 7.0, (400, 700, 2100)) * 0.05, i * 12.0 + 5.0)
    for k in range(64):  # a machine heartbeat
        add(tr, drum(46, 0.6) * (0.5 if k % 4 == 0 else 0.22), k * 0.75)
        if k % 8 == 6:
            add(tr, noise_burst(0.25, 1800, 5000, 16) * 0.18, k * 0.75 + 0.37)
    for k, n in enumerate((60, 61, 67, 66, 60, 63, 61, 55)):
        add(tr, bell(n, 5.0) * 0.08, k * 6.0 + 2.0)
    save("music_dominion", reverb(tr, 2.8, 0.45), 0.65)


def ambience_machine():
    L = 20.0
    n = int(SR * L)
    tt = t(L)
    hum = sum(np.sin(2 * np.pi * f * tt) / k for k, f in enumerate((55.0, 110.0, 165.0), 1))
    hiss = bandpass(rng.standard_normal(n), 2000, 6000) * (0.5 + 0.5 * np.sin(2 * np.pi * tt / L * 4)) ** 4
    clanks = np.zeros(n)
    for _ in range(14):
        x = t(0.3)
        add(clanks, np.sin(2 * np.pi * rng.uniform(300, 900) * x) * np.exp(-x * 22), rng.uniform(0, L))
    save("amb_machine", hum / np.abs(hum).max() * 0.35 + hiss / np.abs(hiss).max() * 0.25 + reverb(clanks, 1.6, 0.6) * 0.5, 0.4)


def music_aeon():
    L = 48.0
    tr = np.zeros(int(SR * L))
    add(tr, drone(22, L) * 0.45, 0)
    for i, ch in enumerate(((34, 41, 46), (35, 40, 46), (32, 39, 44), (33, 39, 45))):
        for n in ch:
            add(tr, choir(n + 12, 12.0, (360, 640, 2000)) * 0.07, i * 12.0 + rng.uniform(0, 0.8))
            add(tr, choir(n + 24, 9.0, (620, 1050, 2400)) * 0.025, i * 12.0 + 2)
    for k in range(16):
        add(tr, drum(38, 1.4) * 0.55, k * 3.0)
    for k, n in enumerate((70, 71, 65, 64, 70, 76, 71, 65)):
        add(tr, bell(n, 6.0) * 0.07, k * 6.0 + 1.0)
    save("music_aeon", reverb(tr, 4.0, 0.55), 0.65)


def music_epilogue():
    """The sanctuary melody again, opened into a major key."""
    L = 48.0
    tr = np.zeros(int(SR * L))
    for i, ch in enumerate(((50, 57, 66), (55, 59, 62), (52, 59, 67), (50, 57, 66))):
        at = i * 12.0
        add(tr, drone(ch[0] - 12, 13.5) * 0.2, at)
        for n in ch:
            add(tr, choir(n, 13.0) * 0.12, at + rng.uniform(0, 0.4))
    for i, n in enumerate((62, 66, 69, 74, 73, 69, 71, 67, 69, 66, 64, 67, 66, 62, 57, 62)):
        add(tr, pluck(n + 12, 2.8) * 0.45, i * 3.0 + 0.8)
        add(tr, pluck(n, 2.4) * 0.25, i * 3.0 + 2.0)
    add(tr, bell(62) * 0.12, 0.0)
    save("music_epilogue", reverb(tr, 3.0, 0.5), 0.7)


def noise_burst(sec, lo, hi, decay):
    tt = t(sec)
    return bandpass(rng.standard_normal(len(tt)), lo, hi) * np.exp(-tt * decay)


def tone(sec, f0, f1, decay, shape=np.sin):
    tt = t(sec)
    f = np.linspace(f0, f1, len(tt))
    return shape(2 * np.pi * np.cumsum(f) / SR) * np.exp(-tt * decay)


def seq(notes, step, sec=0.5):
    out = np.zeros(int(SR * (step * len(notes) + sec)))
    for i, n in enumerate(notes):
        s = bell(n, sec) * env(sec, 0.005, 0.1)
        a = int(i * step * SR)
        out[a:a + len(s)] += s
    return out


def effects():
    save("step", noise_burst(0.09, 150, 900, 45), 0.35)
    save("swing", noise_burst(0.22, 500, 3000, 12) * np.sin(np.linspace(0, np.pi, int(SR * 0.22))), 0.5)
    save("hit", noise_burst(0.18, 200, 2500, 28) + tone(0.18, 160, 60, 22), 0.75)
    save("block", noise_burst(0.2, 1500, 6000, 30) + 0.6 * tone(0.2, 1250, 1180, 18), 0.7)
    save("hurt", tone(0.3, 230, 110, 9, lambda p: np.sign(np.sin(p)) * 0.3 + np.sin(p)) + noise_burst(0.3, 300, 1500, 18), 0.65)
    save("die", tone(0.7, 180, 40, 4.5) + noise_burst(0.7, 80, 900, 5), 0.7)
    save("coin", seq([95, 100], 0.05, 0.25), 0.4)
    save("pickup", seq([76, 83], 0.06, 0.25), 0.45)
    save("potion", tone(0.3, 300, 700, 7) * (1 + np.sin(2 * np.pi * 22 * t(0.3))), 0.5)
    save("spell", reverb(np.concatenate([tone(0.6, 300, 1300, 3) + noise_burst(0.6, 2000, 7000, 5) * 0.4, np.zeros(SR // 2)]), 1.0, 0.5), 0.55)
    save("arrow", noise_burst(0.14, 1200, 5000, 28), 0.5)
    save("chest", noise_burst(0.4, 100, 700, 7) + seq([64], 0, 0.4)[:int(SR * 0.4)] * 0.4, 0.6)
    save("locked", noise_burst(0.12, 800, 3000, 40) + tone(0.12, 220, 200, 30), 0.5)
    save("bell", reverb(np.concatenate([bell(62, 3.0), np.zeros(SR)]), 2.0, 0.4), 0.6)
    save("levelup", reverb(np.concatenate([seq([62, 66, 69, 74, 78], 0.12, 1.2), np.zeros(SR)]), 1.6, 0.4), 0.65)
    save("portal", reverb(tone(1.4, 90, 520, 1.6) + noise_burst(1.4, 400, 2400, 2.2), 1.2, 0.5), 0.6)
    save("trap", noise_burst(0.3, 1500, 7000, 14) + tone(0.3, 700, 300, 14), 0.65)
    save("roar", reverb(np.concatenate([tone(1.3, 120, 55, 1.8, lambda p: np.sign(np.sin(p)) * 0.4 + np.sin(p * 1.5)) + noise_burst(1.3, 80, 600, 2), np.zeros(SR // 2)]), 1.5, 0.45), 0.8)
    chain = np.zeros(int(SR * 0.5))
    for d in (0, 0.1, 0.17, 0.3):
        add(chain, noise_burst(0.08, 2000, 6000, 40), d)
    save("chain", chain, 0.45)


if __name__ == "__main__":
    os.makedirs(OUT, exist_ok=True)
    music_sanctuary()
    music_dungeon()
    music_boss()
    ambience()
    effects()
    music_blackened()
    ambience_forest()
    music_frontier()
    ambience_snow()
    music_dominion()
    ambience_machine()
    music_aeon()
    music_epilogue()
    print("audio done")
