#!/usr/bin/env python3
"""Cuts the 1995-style TV commercial from a movie-writer capture:
    python3 tools/trailer.py <capture folder> <capture log> <voice .onnx> <out.mp4>
The capture comes from tests/trailer_capture.tscn (see the top of that script).
The announcer is Piper (`pip install piper-tts`) with the en-us-libritts-high
voice (https://github.com/rhasspy/piper/releases/tag/v0.0.2, data CC BY 4.0)."""
import subprocess, sys, wave
from pathlib import Path
import numpy as np
from PIL import Image
from piper import PiperVoice, SynthesisConfig

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT / "tools" / "art"))
from box import metal, font, glow, SILVER_STOPS, figure  # noqa: E402
import goddess, prophet as prophet_art  # noqa: E402

capture, log, voice_file, out = Path(sys.argv[1]), Path(sys.argv[2]), sys.argv[3], Path(sys.argv[4])
FPS, W, H, RATE = 30, 1440, 1080, 48000
SPEAKER = 186  # the deepest of the clear voices tried
clips = {p[1]: (int(p[2]), int(p[3])) for p in (l.split() for l in log.read_text().splitlines() if l.startswith("CLIP "))}
frames = sorted(capture.glob("f0*.png"))
rng = np.random.default_rng(1995)


# ------------------------------------------------------------------ sound
def load(path):
    with wave.open(str(path)) as w:
        rate, ch, width = w.getframerate(), w.getnchannels(), w.getsampwidth()
        raw = w.readframes(w.getnframes())
    dtype = {2: np.int16, 4: np.int32}[width]
    a = np.frombuffer(raw, dtype).reshape(-1, ch).astype(np.float32) / np.iinfo(dtype).max
    if ch == 1:
        a = np.repeat(a, 2, 1)
    if rate != RATE:
        x = np.arange(0, len(a), rate / RATE)
        a = np.stack([np.interp(x, np.arange(len(a)), a[:, i]) for i in range(2)], 1).astype(np.float32)
    return a


voice = PiperVoice.load(voice_file)


def say(text, speed=0.86, pitch=0.88):
    """One announcer line: lowered, squashed hard and given a hall's echo."""
    a = np.concatenate([c.audio_float_array for c in voice.synthesize(text, SynthesisConfig(speaker_id=SPEAKER, length_scale=speed))])
    live = np.flatnonzero(np.abs(a) > 0.02)
    a = a[live[0]:live[-1] + 400]
    x = np.arange(0, len(a), 22050 / RATE * pitch)
    a = np.interp(x, np.arange(len(a)), a)
    a = np.tanh(a / np.abs(a).max() * 2.6)
    wet = np.concatenate([a, np.zeros(RATE // 3)])
    for delay, gain in ((0.047, 0.28), (0.093, 0.18), (0.19, 0.11)):
        d = int(delay * RATE)
        wet[d:d + len(a)] += a * gain
    return np.repeat((wet / np.abs(wet).max())[:, None], 2, 1).astype(np.float32), len(a) / RATE


def boom(size=1.0):
    t = np.arange(int(RATE * 0.9 * size)) / RATE
    tone = np.sin(2 * np.pi * np.cumsum(38 + 90 * np.exp(-t * 14)) / RATE) * np.exp(-t * 4.5 / size)
    crack = rng.standard_normal(len(t)) * np.exp(-t * 38)
    return np.repeat(np.tanh(tone * 1.8 + crack * 0.6)[:, None], 2, 1).astype(np.float32) * 0.8


# ------------------------------------------------------------------ pictures
def title(text, size, silver=False):
    look = dict(stops=SILVER_STOPS, edge=(90, 6, 30)) if silver else dict(edge=(70, 4, 4))
    img = metal(text, font("black", size), outline=max(6, size // 12), bevel=max(2, size // 40), **look)
    if img.width > W - 80:
        img = img.resize((W - 80, int(img.height * (W - 80) / img.width)), Image.LANCZOS)
    return img


def slam(frame, layer, age, centre_y):
    """Lettering that arrives too big and lands."""
    k = 1.0 + max(0.0, 1.0 - age / 0.17) * 1.3
    if k > 1.01:
        layer = layer.resize((int(layer.width * k), int(layer.height * k)), Image.BILINEAR)
    frame.paste(layer, (int((W - layer.width) / 2), int(centre_y - layer.height / 2)), layer)


def clip_frame(name, offset):
    first, last = clips[name]
    i = min(last - 1, first + offset)
    f = Image.open(frames[i]).convert("RGB")
    # the middle of the screen, where the fighting is
    return f.crop((120, 30, 520, 330)).resize((W, H), Image.NEAREST), i


YY, XX = np.mgrid[0:H, 0:W].astype(np.float32)
ANGLE = np.arctan2(YY - H * 0.46, XX - W / 2)
FALL = np.clip(1.0 - np.hypot(XX - W / 2, YY - H * 0.46) / 1000.0, 0, 1)


def rays(t, colour):
    beam = np.clip(np.sin(ANGLE * 18 + t * 4.0) * 1.6, 0, 1) * FALL
    a = np.array((14, 4, 26), np.float32) + beam[..., None] * np.array(colour, np.float32) + (FALL ** 3)[..., None] * np.array((90, 80, 40), np.float32)
    return Image.fromarray(a.clip(0, 255).astype(np.uint8))


idol = figure(goddess.draw, 1300, 1560, 21.0, 650, 1490, rim=(1.0, 1.0))
idol = idol.crop(idol.getbbox())
idol = idol.resize((int(idol.width * 1000 / idol.height), 1000), Image.LANCZOS)
prophet = figure(prophet_art.draw, 1100, 1300, 17.0, 550, 1240, rim=(0.8, 1.0))
prophet = prophet.crop(prophet.getbbox())
prophet = prophet.resize((int(prophet.width * 800 / prophet.height), 800), Image.LANCZOS)
cover = Image.open(ROOT / "media" / "box" / "front.png").convert("RGB")
cover = cover.resize((int(cover.width * 1000 / cover.height), 1000), Image.LANCZOS)


def vhs(f, shake, flash):
    a = np.asarray(f, np.int16)
    a = np.stack([np.roll(a[..., 0], 4, 1), a[..., 1], np.roll(a[..., 2], -4, 1)], 2)
    a = (a + np.roll(a, 2, 1)) // 2
    a[2::4] = a[2::4] * 3 // 4
    a[3::4] = a[3::4] * 7 // 8
    grain = rng.integers(-11, 12, (H // 3, W // 3), np.int16).repeat(3, 0).repeat(3, 1)
    a = a + grain[..., None]
    if shake > 0.5:
        a = np.roll(a, (int(rng.uniform(-shake, shake)), int(rng.uniform(-shake, shake))), (0, 1))
    # a tracking band that crawls up the tape
    band = int((1.0 - (frame_no * 0.013) % 1.0) * (H - 24))
    a[band:band + 14] = np.roll(a[band:band + 14], 12, 1) + 18
    if flash > 0:
        a = a + int(230 * flash)
    return a.clip(0, 255).astype(np.uint8)


# ------------------------------------------------------------------ the script
# Each part: length in seconds, its pictures, its lettering, and what is heard.
parts = []      # (seconds, draw(t, seconds) -> (image, capture frame or None))
sounds = []     # (time, samples, gain)
hits = []       # times of a flash and a shake
speech = []     # (start, end) for ducking the music
clock = 0.0


def add(seconds, draw, hit=True):
    global clock
    parts.append((clock, seconds, draw))
    if hit:
        hits.append(clock)
        sounds.append((clock, boom(0.7), 0.55))
    clock += seconds


def speak(text, at, **kw):
    a, length = say(text, **kw)
    sounds.append((at, a, 1.0))
    speech.append((at, at + length))
    return length


def montage(names, texts=(), text_y=880, size=124, silver=False, offsets=None):
    """Gameplay, one cut per name; the lettering changes with its own timing."""
    layers = [(at, title(s, size, silver)) for at, s in texts]

    def draw(t, seconds):
        each = seconds / len(names)
        k = min(len(names) - 1, int(t / each))
        first, last = clips[names[k]]
        start = offsets[k] if offsets else max(0, (last - first) // 3)
        img, index = clip_frame(names[k], start + int((t - k * each) * FPS))
        zoom = 1.0 + 0.10 * (t - k * each) / each
        img = img.resize((W, H), Image.BILINEAR, box=(W / 2 - W / 2 / zoom, H / 2 - H / 2 / zoom, W / 2 + W / 2 / zoom, H / 2 + H / 2 / zoom))
        shown = [(at, layer) for at, layer in layers if t >= at]
        if shown:
            slam(img, shown[-1][1], t - shown[-1][0], text_y)
        return img, index
    return draw


def static(t, seconds):
    a = rng.integers(0, 200, (H // 6, W // 6), np.uint8).repeat(6, 0).repeat(6, 1)
    return Image.fromarray(a).convert("RGB"), None


add(0.35, static, hit=False)
hiss = np.repeat(rng.standard_normal(int(RATE * 0.35))[:, None], 2, 1).astype(np.float32)
sounds.append((0.0, hiss, 0.18))

length = say("The catacombs are open!")[1] + 0.35
speak("The catacombs are open!", clock + 0.1)
add(length, montage(["cemetery", "undercroft"], [(0.1, "THE CATACOMBS"), (length * 0.55, "ARE OPEN!")]))

length = say("Descend, if you dare!")[1] + 0.35
speak("Descend, if you dare!", clock + 0.08)
add(length, montage(["abbot"], [(0.08, "DESCEND"), (length * 0.45, "IF YOU DARE!")], offsets=[20]))

beats, start = [], clock
for line, word in (("Six classes!", "6 CLASSES!"), ("Five acts!", "5 ACTS!"), ("No mercy!", "NO MERCY!")):
    span = say(line)[1] + 0.28
    speak(line, clock + 0.05)
    names = {"6 CLASSES!": ["forest", "castle", "frozen"], "5 ACTS!": ["vaults", "machine", "cube"], "NO MERCY!": ["cemetery", "frozen", "vaults"]}[word]
    add(span, montage(names, [(0.05, word)], size=150, offsets=[30, 30, 30] if word != "NO MERCY!" else [62, 62, 62]))

add(3.2, montage(["serpent", "malachar", "machine_god", "regent"], offsets=[30, 40, 40, 60]))
for k in range(4):
    sounds.append((clock - 3.2 + k * 0.8, boom(1.0), 0.6))
    hits.append(clock - 3.2 + k * 0.8)

# seven arms, seven paths, one goddess
cues, t = [], 0.06
for line in ("Seven arms!", "Seven paths!", "One goddess!"):
    cues.append(t)
    t += speak(line, clock + t, speed=0.92) + 0.22
words = [title("SEVEN ARMS!", 140), title("SEVEN PATHS!", 140), title("ONE GODDESS!", 150)]


def goddess_scene(t_, seconds):
    img = rays(t_, (30, 120, 80))
    zoom = 0.86 + 0.14 * t_ / seconds
    fig = idol.resize((int(idol.width * zoom), int(idol.height * zoom)), Image.BILINEAR)
    img.paste(fig, ((W - fig.width) // 2, 500 - fig.height // 2), fig)
    k = sum(1 for c in cues if t_ >= c) - 1
    if k >= 0:
        slam(img, words[k], t_ - cues[k], 950)
    return img, None


for c in cues[1:]:
    hits.append(clock + c)
    sounds.append((clock + c, boom(0.8), 0.55))
add(t + 0.1, goddess_scene)

praise = [title("ALL PRAISE", 150), title("GODDESS MIN-HAPI!", 150)]
length = speak("All praise, Goddess Min Hahpee!", clock + 0.15, speed=1.0, pitch=0.85) + 0.8


def praise_scene(t_, seconds):
    img = rays(t_ * 2.5, (150, 110, 30))
    zoom = 1.25 + 0.3 * t_ / seconds
    fig = idol.resize((int(idol.width * zoom), int(idol.height * zoom)), Image.BILINEAR)
    img.paste(fig, ((W - fig.width) // 2, int(720 - fig.height * 0.5)), fig)
    slam(img, praise[0], t_, 120)
    if t_ >= 0.6:
        slam(img, praise[1], t_ - 0.6, 930)
    return img, None


add(length, praise_scene)
sounds.append((clock - length, boom(1.6), 0.8))

thanks = [title("THANK YOU,", 130, True), title("PROPHET MOSHE REED!", 130)]
length = speak("And thank you, Prophet Moh-sheh Reed!", clock + 0.2, speed=0.98) + 0.9


def thanks_scene(t_, seconds):
    img = rays(t_ * 0.6, (70, 60, 130)).convert("RGBA")
    glow(img, (W / 2, 500), 520, (130, 100, 40), 1.0)
    img = img.convert("RGB")
    img.paste(prophet, ((W - prophet.width) // 2, 165), prophet)
    slam(img, thanks[0], t_, 110)
    if t_ >= 0.45:
        slam(img, thanks[1], t_ - 0.45, 950)
    return img, None


add(length, thanks_scene)

linux = title("FOR LINUX!", 140)
tail = 0.3 + speak("Min Hahpee!", clock + 0.15) + 0.2
tail += speak("Catacombs of the Black Aeon!", clock + tail) + 0.25
for_linux = tail
tail += speak("For Linux!", clock + tail, speed=0.92) + 1.3


def end_scene(t_, seconds):
    img = rays(t_ * 0.4, (60, 30, 90))
    zoom = 0.9 + 0.05 * min(1.0, t_ / 1.5)
    box = cover.resize((int(cover.width * zoom), int(cover.height * zoom)), Image.BILINEAR)
    img.paste(box, ((W - box.width) // 2, 500 - box.height // 2), box.convert("RGBA"))
    if t_ >= for_linux:
        slam(img, linux, t_ - for_linux, 980)
    return img, None


add(tail, end_scene)
hits.append(clock - tail + for_linux)
sounds.append((clock - tail + for_linux, boom(1.8), 0.9))

# ------------------------------------------------------------------ render
total = int(round(clock * FPS))
audio = np.zeros((total * RATE // FPS, 2), np.float32)


def mix(at, a, gain):
    i = int(at * RATE)
    n = min(len(a), len(audio) - i)
    if n > 0:
        audio[i:i + n] += a[:n] * gain


track = load(ROOT / "assets" / "audio" / "music_boss.wav")
music = np.tile(track, (len(audio) // len(track) + 1, 1))[:len(audio)].copy()
duck = np.ones(len(audio), np.float32)
for a, b in speech:
    duck[int(max(0, a - 0.08) * RATE):int(b * RATE)] = 0.42
duck = np.convolve(duck, np.ones(2400) / 2400, "same")
music[-RATE:] *= np.linspace(1, 0, RATE)[:, None]
audio += music * duck[:, None] * 1.5
for at, a, gain in sounds:
    mix(at, a, gain)

video = subprocess.Popen(["ffmpeg", "-y", "-loglevel", "error", "-f", "rawvideo", "-pix_fmt", "rgb24", "-s", f"{W}x{H}", "-r", str(FPS),
                          "-i", "-", "-c:v", "libx264", "-preset", "slow", "-crf", "28", "-pix_fmt", "yuv420p", str(out) + ".video.mp4"],
                         stdin=subprocess.PIPE)
game_sound = load(next(capture.glob("*.wav")))
for frame_no in range(total):
    now = frame_no / FPS
    start, seconds, draw = [p for p in parts if p[0] <= now + 1e-6][-1]
    img, index = draw(now - start, seconds)
    if index is not None:  # the game's own blows, under the music
        a = index * RATE // FPS
        mix(now, game_sound[a:a + RATE // FPS], 0.55)
    since = min((now - h for h in hits if now >= h - 1e-6), default=9.0)
    f = vhs(img, max(0.0, 26.0 * (1.0 - since / 0.25)), max(0.0, 0.8 - since * 9.0))
    fade = min(1.0, (total - frame_no) / 20.0)
    video.stdin.write((f if fade >= 1 else (f * fade).astype(np.uint8)).tobytes())
video.stdin.close()
assert video.wait() == 0

audio = np.tanh(audio * 1.1)
audio *= 0.95 / np.abs(audio).max()
with wave.open(str(out) + ".wav", "wb") as w:
    w.setnchannels(2); w.setsampwidth(2); w.setframerate(RATE)
    w.writeframes((audio * 32767).astype(np.int16).tobytes())
subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", str(out) + ".video.mp4", "-i", str(out) + ".wav", "-c:v", "copy", "-c:a", "aac",
                "-b:a", "192k", "-shortest", "-movflags", "+faststart", str(out)], check=True)
Path(str(out) + ".video.mp4").unlink(); Path(str(out) + ".wav").unlink()
print(f"{out}: {total / FPS:.1f} s")
