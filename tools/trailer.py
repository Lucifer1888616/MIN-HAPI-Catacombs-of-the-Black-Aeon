#!/usr/bin/env python3
"""Cuts the trailer from a movie-writer capture:
    python3 tools/trailer.py <capture folder> <capture log> <front cover png> <out.mp4>
The capture comes from tests/trailer_capture.tscn (see the top of that script)."""
import subprocess, sys, wave
from pathlib import Path
import numpy as np
from PIL import Image

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT / "tools" / "art"))
from box import metal, font, SILVER_STOPS, stone, glow, vignette, place_text  # noqa: E402

capture, log, cover, out = Path(sys.argv[1]), Path(sys.argv[2]), Path(sys.argv[3]), Path(sys.argv[4])
FPS, W, H = 30, 1920, 1080
clips = {p[1]: (int(p[2]), int(p[3])) for p in (l.split() for l in log.read_text().splitlines() if l.startswith("CLIP "))}
frames = sorted(capture.glob("f0*.png"))

# (kind, what, seconds, music cue)
EDIT = [
    ("card", ["BENEATH THE CATHEDRAL", "OF THE SEVENFOLD LIGHT"], 2.6, "music_sanctuary"),
    ("clip", "sanctuary", 3.8, None), ("clip", "prophet", 2.0, None),
    ("card", ["THE DEAD HAVE BEGUN", "TO KEEP THEIR HOURS AGAIN"], 2.4, "music_dungeon"),
    ("clip", "cemetery", 2.8, None), ("clip", "undercroft", 3.0, None), ("clip", "abbot", 3.8, None),
    ("card", ["FIVE ACTS"], 1.6, "music_blackened"),
    ("clip", "forest", 3.0, None), ("clip", "castle", 2.6, None), ("clip", "inquisitor", 3.0, None),
    ("card", ["SIX CLASSES"], 1.6, "music_frontier"),
    ("clip", "frozen", 3.0, None), ("clip", "serpent", 3.6, None), ("clip", "agartha", 2.8, None), ("clip", "malachar", 4.2, None),
    ("card", ["SEVEN ARMS", "SEVEN PATHS"], 2.0, "music_dominion"),
    ("clip", "goddess", 2.4, None), ("clip", "vaults", 2.6, None), ("clip", "machine", 2.4, None), ("clip", "machine_god", 3.4, None),
    ("card", ["THE HEAVENS HAVE A KEEPER"], 2.2, "music_boss"),
    ("clip", "cube", 3.4, None), ("clip", "regent", 5.0, None),
    ("card", ["IT DOES NOT INTEND", "TO LET YOU OUT"], 2.4, None),
    ("cover", None, 6.5, "music_epilogue"),
]


def card(lines):
    img = stone(W, H, (18, 12, 28), (300, 150))
    glow(img, (W / 2, H / 2), 900, (44, 70, 56), 1.0, 0.6)
    img = vignette(img, 0.9)
    size = 108 if len(lines) > 1 else 128
    y = H / 2 - len(lines) * size * 0.72
    for i, line in enumerate(lines):
        stops = dict(stops=SILVER_STOPS, edge=(60, 6, 34)) if i else {}
        place_text(img, metal(line, font("black", size), outline=9, bevel=3, **stops), W / 2, y, 1780)
        y += size * 1.45
    return img.convert("RGB")


def cover_card():
    art = Image.open(cover).convert("RGB")
    bg = stone(W, H, (18, 12, 28), (300, 150))
    glow(bg, (W * 0.72, H / 2), 800, (44, 70, 56), 1.0, 0.8)
    bg = vignette(bg, 0.8)
    h = H - 40
    front = art.resize((int(art.width * h / art.height), h), Image.LANCZOS)
    bg.paste(front, (110, 20))
    x = 110 + front.width + (W - 110 - front.width) / 2
    wide = int(W - front.width - 220)
    place_text(bg, metal("PLAY IT ON", font("cap", 70), SILVER_STOPS, outline=6, bevel=2), x, 400, wide)
    place_text(bg, metal("LINUX", font("black", 190), outline=11, bevel=5), x, 500, wide)
    return bg.convert("RGB")


def zoom(img, t, amount):
    k = 1.0 + amount * t
    w, h = W / k, H / k
    return img.resize((W, H), Image.BICUBIC, box=((W - w) / 2, (H - h) / 2, (W + w) / 2, (H + h) / 2))


def load(path):
    with wave.open(str(path)) as w:
        rate, ch, width = w.getframerate(), w.getnchannels(), w.getsampwidth()
        raw = w.readframes(w.getnframes())
    dtype = {2: np.int16, 4: np.int32}[width]
    a = np.frombuffer(raw, dtype).reshape(-1, ch).astype(np.float32) / np.iinfo(dtype).max
    if ch == 1:
        a = np.repeat(a, 2, 1)
    if rate != 48000:
        x = np.arange(0, len(a), rate / 48000)
        a = np.stack([np.interp(x, np.arange(len(a)), a[:, i]) for i in range(2)], 1).astype(np.float32)
    return a


RATE = 48000
sfx = load(next(capture.glob("*.wav")))
total = sum(int(round(e[2] * FPS)) for e in EDIT)
audio = np.zeros((total * RATE // FPS, 2), np.float32)

# Music: each cue plays (looping) until the next one, with short cross-fades.
cues, t = [], 0
for kind, what, seconds, music in EDIT:
    if music:
        cues.append((t, music))
    t += int(round(seconds * FPS))
for i, (start, name) in enumerate(cues):
    end = cues[i + 1][0] if i + 1 < len(cues) else total
    a, b = start * RATE // FPS, min(len(audio), end * RATE // FPS + RATE // 2)
    track = load(ROOT / "assets" / "audio" / (name + ".wav"))
    part = np.tile(track, ((b - a) // len(track) + 1, 1))[: b - a].copy()
    fade = min(RATE // 2, len(part) // 2)
    part[:fade] *= np.linspace(0, 1, fade)[:, None]
    part[-fade:] *= np.linspace(1, 0, fade)[:, None]
    audio[a:b] += part * 1.15

video = subprocess.Popen(["ffmpeg", "-y", "-loglevel", "error", "-f", "rawvideo", "-pix_fmt", "rgb24", "-s", f"{W}x{H}", "-r", str(FPS),
                          "-i", "-", "-c:v", "libx264", "-preset", "slow", "-crf", "19", "-pix_fmt", "yuv420p", str(out) + ".video.mp4"],
                         stdin=subprocess.PIPE)
FADE, at = 5, 0
for kind, what, seconds, _ in EDIT:
    n = int(round(seconds * FPS))
    if kind == "clip":
        first, last = clips[what]
        assert last - first >= n, f"{what} is only {last - first} frames, wanted {n}"
        # The first room is cleared quickly, so take its opening.
        begin = first if what == "cemetery" else first + (last - first - n) // 2
        a, b = begin * RATE // FPS, (begin + n) * RATE // FPS
        part = sfx[a:b].copy()
        ramp = min(2400, len(part) // 2)
        part[:ramp] *= np.linspace(0, 1, ramp)[:, None]
        part[-ramp:] *= np.linspace(1, 0, ramp)[:, None]
        dst = at * RATE // FPS
        audio[dst:dst + len(part)] += part * 0.8
    else:
        still = card(what) if kind == "card" else cover_card()
    for i in range(n):
        if kind == "clip":
            f = np.asarray(Image.open(frames[begin + i]).convert("RGB"))
            assert f.shape[:2] == (360, 640), f.shape
            f = f.repeat(3, 0).repeat(3, 1)
        else:
            f = np.asarray(zoom(still, i / n, 0.05 if kind == "card" else 0.02))
        k = min(1.0, (i + 1) / FADE, (n - i) / (FADE if kind != "cover" else 30))
        video.stdin.write((f if k >= 1 else (f * k).astype(np.uint8)).tobytes())
    at += n
video.stdin.close()
assert video.wait() == 0

peak = np.abs(audio).max()
audio *= 0.92 / max(peak, 0.01)
with wave.open(str(out) + ".wav", "wb") as w:
    w.setnchannels(2); w.setsampwidth(2); w.setframerate(RATE)
    w.writeframes((audio * 32767).astype(np.int16).tobytes())
subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", str(out) + ".video.mp4", "-i", str(out) + ".wav", "-c:v", "copy", "-c:a", "aac",
                "-b:a", "192k", "-shortest", "-movflags", "+faststart", str(out)], check=True)
Path(str(out) + ".video.mp4").unlink(); Path(str(out) + ".wav").unlink()
print(f"{out}: {total / FPS:.1f} s, audio peak before levelling {peak:.2f}")
