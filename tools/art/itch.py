"""itch.io images, each under 3 MB and no larger than 3840x2160:  python3 tools/art/itch.py [capture folder] [capture log]
The GIFs need a movie-writer capture (see tests/trailer_capture.gd)."""
import shutil, subprocess, sys, tempfile
from pathlib import Path
from PIL import Image
ROOT = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(Path(__file__).resolve().parent))
from box import metal, font, place_text, SILVER_STOPS, stone, rays, glow, vignette, shadowed, figure  # noqa: E402
import goddess  # noqa: E402

LIMIT = 3_000_000
MAX_SIZE = (3840, 2160)
BOX, OUT = ROOT / "media/box", ROOT / "media/itch"


def save(img, path):
    """The best JPEG that fits, at the largest size that allows good quality."""
    img = img.convert("RGB")
    img.thumbnail(MAX_SIZE, Image.LANCZOS)  # itch also refuses pictures larger than this
    while True:
        for q in (94, 90, 86, 82):
            img.save(path, quality=q, optimize=True)
            if path.stat().st_size < LIMIT:
                return
        img = img.resize((int(img.width * 0.85), int(img.height * 0.85)), Image.LANCZOS)


for name in ("front", "back", "full_wrap", "box_flat", "spine"):
    save(Image.open(BOX / (name + ".png")), OUT / "images" / (name + ".jpg"))


def backdrop(w, h, centre, reach):
    img = stone(w, h, (26, 18, 40), (w // 7, w // 14))
    img = rays(img, centre, 26, reach // 6, reach, (110, 96, 40), 1.0)
    glow(img, centre, reach * 2 // 3, (20, 92, 62), 1.0)
    return vignette(img, 0.75)


def idol(height):
    fig = figure(goddess.draw, 1300, 1560, 21.0, 650, 1490, rim=(1.0, 1.0))
    fig = fig.crop(fig.getbbox())
    return fig.resize((int(fig.width * height / fig.height), height), Image.LANCZOS)


name = metal("MIN-HAPI", font("deco", 190), outline=10, bevel=4)
sub = metal("CATACOMBS OF THE BLACK AEON", font("black", 58), SILVER_STOPS, outline=6, bevel=2, edge=(60, 6, 34))

# cover, at twice the size: title, then the goddess clear of it, then the subtitle
cover = backdrop(1260, 1000, (630, 520), 900)
fig = idol(700)
shadowed(cover, fig, (630 - fig.width // 2, 208), blur=16, offset=(10, 14))
place_text(cover, name, 630, 16, 1180)
place_text(cover, sub, 630, 910, 1180)
save(cover.resize((630, 500), Image.LANCZOS), OUT / "images" / "cover_630x500.jpg")

banner = backdrop(1920, 600, (360, 300), 800)
fig = idol(570)
shadowed(banner, fig, (360 - fig.width // 2, 16), blur=16, offset=(10, 14))
place_text(banner, metal("MIN-HAPI", font("deco", 260), outline=12, bevel=5), 1290, 90, 1120)
place_text(banner, sub, 1290, 410, 1120)
save(banner.resize((960, 300), Image.LANCZOS), OUT / "images" / "banner_960x300.jpg")

for shot in sorted((ROOT / "media/screenshots").glob("*.png")):
    assert shot.stat().st_size < LIMIT, shot
    shutil.copy(shot, OUT / "screenshots" / shot.name)

if len(sys.argv) > 2:
    capture, log = Path(sys.argv[1]), Path(sys.argv[2])
    clips = {p[1]: int(p[2]) for p in (l.split() for l in log.read_text().splitlines() if l.startswith("CLIP "))}
    frames = sorted(capture.glob("f0*.png"))
    for name, label in (("cemetery", "horde"), ("machine", "machine_cathedral"), ("serpent", "serpent_boss")):
        with tempfile.TemporaryDirectory() as tmp:
            # every other frame of three seconds: 15 a second
            for i, f in enumerate(frames[clips[name] + 8:clips[name] + 98:2]):
                Image.open(f).convert("RGB").crop((120, 30, 520, 330)).save(Path(tmp) / f"{i:03d}.png")
            target = OUT / "gifs" / (label + ".gif")
            subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-framerate", "15", "-i", f"{tmp}/%03d.png", "-vf",
                            "split[a][b];[a]palettegen=max_colors=128:stats_mode=diff[p];[b][p]paletteuse=dither=none:diff_mode=rectangle",
                            str(target)], check=True)
            assert target.stat().st_size < LIMIT, target
