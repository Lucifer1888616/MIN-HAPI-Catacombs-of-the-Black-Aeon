import math, random
import numpy as np
from PIL import Image, ImageDraw, ImageFont, ImageFilter, ImageChops
from painter import *
import goddess, models_act4, models_act5, models_act2

from pathlib import Path
F = Path(__file__).resolve().parent / "fonts"
def font(kind, size):
    path = {"deco": "cinzel-decorative-latin-900-normal.woff2",
            "cap": "cinzel-latin-700-normal.woff2",
            "black": "cinzel-latin-900-normal.woff2",
            "body": "eb-garamond-latin-500-normal.woff2",
            "bold": "eb-garamond-latin-800-normal.woff2",
            "ital": "eb-garamond-latin-500-italic.woff2"}[kind]
    return ImageFont.truetype(str(F / path), size)

rng = np.random.default_rng(1995)

def noise(w, h, cell):
    small = Image.fromarray((rng.random((h // cell + 2, w // cell + 2)) * 255).astype(np.uint8))
    return np.asarray(small.resize(((w // cell + 2) * cell, (h // cell + 2) * cell), Image.BICUBIC).crop((0, 0, w, h)), np.float32) / 255 - 0.5

def grain(w, h):
    return noise(w, h, 240) * 0.9 + noise(w, h, 60) * 0.5 + noise(w, h, 14) * 0.3 + noise(w, h, 4) * 0.18

def stone(w, h, base=(34, 24, 48), block=(300, 150), seedoff=0):
    g = grain(w, h)
    a = np.zeros((h, w, 3), np.float32) + base
    a *= (1 + g * 0.75)[..., None]
    img = Image.fromarray(a.clip(0, 255).astype(np.uint8))
    d = ImageDraw.Draw(img, "RGBA")
    bw, bh = block
    for j in range(h // bh + 1):
        y = j * bh
        d.line([(0, y), (w, y)], fill=(0, 0, 0, 120), width=8)
        d.line([(0, y + 7), (w, y + 7)], fill=(150, 130, 180, 34), width=4)
        for x in range(-bw + (j % 2) * bw // 2, w + bw, bw):
            d.line([(x, y), (x, y + bh)], fill=(0, 0, 0, 120), width=8)
            d.line([(x + 7, y), (x + 7, y + bh)], fill=(150, 130, 180, 26), width=4)
    return img.convert("RGBA")

def glow(img, centre, radius, colour, strength=1.0, squash=1.0):
    """Additive soft light."""
    w, h = img.size
    x0, y0 = int(centre[0] - radius), int(centre[1] - radius * squash)
    x1, y1 = int(centre[0] + radius), int(centre[1] + radius * squash)
    box = (max(0, x0), max(0, y0), min(w, x1), min(h, y1))
    if box[2] <= box[0] or box[3] <= box[1]:
        return
    yy, xx = np.mgrid[box[1]:box[3], box[0]:box[2]].astype(np.float32)
    d = np.sqrt(((xx - centre[0]) / radius) ** 2 + ((yy - centre[1]) / (radius * squash)) ** 2)
    f = np.clip(1 - d, 0, 1) ** 2 * strength
    reg = np.asarray(img.crop(box), np.float32).copy()
    reg[..., :3] += f[..., None] * np.array(colour, np.float32)
    img.paste(Image.fromarray(reg.clip(0, 255).astype(np.uint8), "RGBA"), box[:2])

def vignette(img, amount=0.75):
    w, h = img.size
    yy, xx = np.mgrid[0:h, 0:w].astype(np.float32)
    d = np.sqrt(((xx - w / 2) / (w * 0.72)) ** 2 + ((yy - h / 2) / (h * 0.72)) ** 2)
    f = 1 - np.clip(d - 0.35, 0, 1) * amount
    a = np.asarray(img, np.float32).copy()
    a[..., :3] *= f[..., None]
    return Image.fromarray(a.clip(0, 255).astype(np.uint8), "RGBA")

def shadowed(img, layer, at, blur=30, offset=(18, 26), alpha=0.75):
    pad = blur * 3
    sh = Image.new("L", (layer.width + pad * 2, layer.height + pad * 2))
    sh.paste(layer.getchannel("A"), (pad, pad))
    sh = sh.filter(ImageFilter.GaussianBlur(blur)).point(lambda p: int(p * alpha))
    black = Image.new("RGBA", sh.size, (0, 0, 0, 255))
    black.putalpha(sh)
    paste(img, black, (at[0] - pad + offset[0], at[1] - pad + offset[1]))
    paste(img, layer, at)

def paste(img, layer, at):
    full = Image.new("RGBA", img.size)
    full.paste(layer, (int(at[0]), int(at[1])))
    img.alpha_composite(full)

GOLD_STOPS = [(0, (255, 248, 196)), (0.42, (240, 190, 70)), (0.52, (132, 78, 20)), (0.68, (214, 150, 46)), (1, (255, 226, 130))]
SILVER_STOPS = [(0, (255, 255, 255)), (0.45, (196, 206, 224)), (0.55, (92, 96, 130)), (1, (226, 232, 246))]

def metal(text, fnt, stops=GOLD_STOPS, outline=10, bevel=5, tracking=0, edge=(24, 8, 10)):
    """Embossed metal lettering, the way every box of the day wore its name."""
    widths = [fnt.getlength(ch) for ch in text]
    tw = int(sum(widths) + tracking * (len(text) - 1)) + 4
    asc, desc = fnt.getmetrics()
    pad = outline * 3 + 30
    mask = Image.new("L", (tw + pad * 2, asc + desc + pad * 2))
    d = ImageDraw.Draw(mask)
    x = pad
    for ch, wd in zip(text, widths):
        d.text((x, pad), ch, font=fnt, fill=255)
        x += wd + tracking
    mask = mask.crop((0, 0, mask.width, mask.height))
    top, bottom = mask.getbbox()[1], mask.getbbox()[3]
    h, w = mask.height, mask.width
    t = np.clip((np.arange(h) - top) / max(1, bottom - top), 0, 1)
    ramp_ = np.stack([np.interp(t, [s[0] for s in stops], [s[1][i] for s in stops]) for i in range(3)], 1)
    fill = np.repeat(ramp_[:, None, :], w, 1).astype(np.float32)
    fill *= (1 + noise(w, h, 6) * 0.18)[..., None]
    soft = np.asarray(mask.filter(ImageFilter.GaussianBlur(bevel)), np.float32) / 255
    gy, gx = np.gradient(soft)
    light = np.clip((gx + gy * 1.6) * bevel * 1.5, -1, 1)
    fill += (np.clip(light, 0, 1) * 190)[..., None]
    fill *= (1 - np.clip(-light, 0, 1) * 0.6)[..., None]
    face = Image.fromarray(fill.clip(0, 255).astype(np.uint8)).convert("RGBA")
    face.putalpha(mask)
    out = Image.new("RGBA", mask.size)
    fat = mask.filter(ImageFilter.GaussianBlur(outline * 0.75)).point(lambda p: 255 if p > 24 else int(p * 10))
    drop = Image.new("L", mask.size)
    drop.paste(fat, (int(outline * 1.1), int(outline * 1.7)))
    shade = Image.new("RGBA", mask.size, (0, 0, 0, 255))
    shade.putalpha(drop.filter(ImageFilter.GaussianBlur(outline)).point(lambda p: int(p * 0.85)))
    out.alpha_composite(shade)
    rim = Image.new("RGBA", mask.size, edge + (255,))
    rim.putalpha(fat)
    out.alpha_composite(rim)
    out.alpha_composite(face)
    return out.crop(out.getbbox())

def place_text(img, layer, cx, y, maxw=None):
    if maxw and layer.width > maxw:
        layer = layer.resize((maxw, int(layer.height * maxw / layer.width)), Image.LANCZOS)
    paste(img, layer, (cx - layer.width / 2, y))
    return layer.height

def rays(img, centre, n, inner, outer, colour, alpha):
    w, h = img.size
    layer = Image.new("L", (w // 2, h // 2))
    d = ImageDraw.Draw(layer)
    cx, cy = centre[0] / 2, centre[1] / 2
    for i in range(n):
        a = i / n * math.tau + 0.11
        half = math.tau / n * (0.16 + 0.12 * random.random())
        r = outer / 2 * (0.75 + 0.25 * random.random())
        d.polygon([(cx + math.cos(a - half / 3) * inner / 2, cy + math.sin(a - half / 3) * inner / 2),
                   (cx + math.cos(a - half) * r, cy + math.sin(a - half) * r),
                   (cx + math.cos(a + half) * r, cy + math.sin(a + half) * r),
                   (cx + math.cos(a + half / 3) * inner / 2, cy + math.sin(a + half / 3) * inner / 2)], fill=255)
    layer = layer.filter(ImageFilter.GaussianBlur(9)).resize((w, h), Image.BILINEAR)
    f = np.asarray(layer, np.float32) / 255
    yy, xx = np.mgrid[0:h, 0:w].astype(np.float32)
    f *= np.clip(1 - np.hypot(xx - centre[0], yy - centre[1]) / outer, 0, 1) * alpha
    a = np.asarray(img, np.float32).copy()
    a[..., :3] += f[..., None] * np.array(colour, np.float32)
    return Image.fromarray(a.clip(0, 255).astype(np.uint8), "RGBA")

def model(fn, scale, facing, anim="idle", frame=1, rim=(1.0, 1.0), hunch=0.0, dim=1.0, w=None, h=None, joints=True):
    w = w or int(70 * scale)
    h = h or int(90 * scale)
    def draw(c):
        fn(c, m.pose(anim, frame, hunch)) if joints else fn(c, anim, frame)
    im = figure(draw, w, h, scale, w / 2, h - 12 * scale, facing, rim=rim)
    a = np.asarray(im, np.float32).copy()
    # grain, so large surfaces read as cloth, bone and iron rather than plastic
    a[..., :3] *= ((1 + noise(w, h, max(2, int(scale / 3))) * 0.22 + noise(w, h, max(3, int(scale))) * 0.2) * dim)[..., None]
    return Image.fromarray(a.clip(0, 255).astype(np.uint8), "RGBA")

def pilgrim(c, j):
    m.body(c, j, "plate"); m.headgear(c, j, "greathelm"); m.weapon(c, j, "sword"); m.shield(c, j, "kite")
    cloak = raster.ramp((112, 22, 38), 1.2)
    for i in range(15):
        x = -1 + i / 7.0
        top = j["chest"] + m.v(x * 6.6, -5.4, 5.0)
        mid = j["pelvis"] + m.v(x * 9.0, -9.5 - (i % 2) * 1.3, -2)
        low = m.v(x * 12.5 + 2.0, -10.0 - (i % 2) * 2.0, 2.0 + abs(x) * 2.5)
        c.capsule(top, mid, 1.3, 1.9, cloak)
        c.capsule(mid, low, 1.9, 2.1, cloak)
    for sx in (-1, 1):
        c.sphere(j["chest"] + m.v(6.0 * sx, -5.0, 5.4), 1.5, m.GOLD)

def flame(img, at, size):
    glow(img, at, size * 5, (150, 64, 18), 0.9)
    layer = Image.new("RGBA", (int(size * 4), int(size * 6)))
    d = ImageDraw.Draw(layer)
    cx, base = size * 2, size * 5
    for k, col in enumerate(((190, 50, 20, 210), (255, 130, 30, 235), (255, 214, 90, 255), (255, 250, 210, 255))):
        s = 1 - k * 0.22
        pts = [(cx - size * s, base - size * 0.6 * s), (cx - size * 0.45 * s, base - size * 2.0 * s),
               (cx - size * 0.55 * s, base - size * 3.3 * s), (cx + size * 0.05, base - size * 4.8 * s),
               (cx + size * 0.2 * s, base - size * 2.9 * s), (cx + size * 0.75 * s, base - size * 2.4 * s),
               (cx + size * s, base - size * 0.6 * s), (cx, base)]
        d.polygon(pts, fill=col)
    paste(img, layer.filter(ImageFilter.GaussianBlur(size * 0.09)), (at[0] - cx, at[1] - base))

def bowl(img, at, size):
    d = ImageDraw.Draw(img)
    x, y = at
    d.polygon([(x - size, y), (x + size, y), (x + size * 0.55, y + size * 0.7), (x - size * 0.55, y + size * 0.7)], fill=(96, 66, 26, 255))
    d.ellipse((x - size, y - size * 0.22, x + size, y + size * 0.22), fill=(196, 146, 56, 255))
    d.rectangle((x - size * 0.14, y + size * 0.7, x + size * 0.14, y + size * 3.2), fill=(70, 48, 22, 255))
    d.ellipse((x - size * 0.6, y + size * 3.0, x + size * 0.6, y + size * 3.4), fill=(110, 76, 30, 255))
    flame(img, (x, y + size * 0.1), size * 0.62)

def disc_badge(size):
    s = Image.new("RGBA", (size, size))
    d = ImageDraw.Draw(s)
    for r, col in ((0.50, (232, 236, 244)), (0.47, (150, 160, 190)), (0.44, (210, 216, 232))):
        d.ellipse((size * (0.5 - r), size * (0.5 - r), size * (0.5 + r), size * (0.5 + r)), fill=col + (255,))
    for k, col in enumerate(((255, 160, 160), (255, 232, 150), (170, 250, 190), (160, 200, 255), (220, 170, 255))):
        d.pieslice((size * 0.07, size * 0.07, size * 0.93, size * 0.93), 200 + k * 9, 209 + k * 9, fill=col + (150,))
    d.ellipse((size * 0.41, size * 0.41, size * 0.59, size * 0.59), fill=(30, 20, 42, 255), outline=(120, 130, 160, 255), width=4)
    d.text((size / 2, size * 0.27), "CD-ROM", font=font("black", int(size * 0.14)), fill=(30, 22, 60), anchor="mm")
    d.text((size / 2, size * 0.74), "PC \u2022 MAC", font=font("cap", int(size * 0.09)), fill=(30, 22, 60), anchor="mm")
    return s

FW, FH = 2400, 2850

def front():
    random.seed(7)
    img = stone(FW, FH, (26, 18, 40))
    # the arch the light comes through
    arch = Image.new("L", (FW, FH))
    d = ImageDraw.Draw(arch)
    d.ellipse((230, 520, FW - 230, 2460), fill=255)
    d.rectangle((230, 1490, FW - 230, FH), fill=255)
    sky = np.zeros((FH, FW, 3), np.float32)
    t = np.clip((np.arange(FH) - 500) / 2200, 0, 1)
    for i, (a, b) in enumerate(((34, 8), (16, 30), (58, 34))):
        sky[..., i] = (a + (b - a) * t)[:, None]
    sky *= (1 + grain(FW, FH) * 0.55)[..., None]
    sky_img = Image.fromarray(sky.clip(0, 255).astype(np.uint8)).convert("RGBA")
    img.paste(sky_img, (0, 0), arch.filter(ImageFilter.GaussianBlur(2)))
    # voussoirs round the arch
    d = ImageDraw.Draw(img)
    cx, cy, rx, ry = FW / 2, 1490, FW / 2 - 230, 970
    for k in range(17):
        a0, a1 = math.pi + k * math.pi / 17, math.pi + (k + 1) * math.pi / 17
        pts = [(cx + math.cos(a) * rx * s, cy + math.sin(a) * ry * s) for a, s in ((a0, 1.0), (a1, 1.0), (a1, 1.13), (a0, 1.13))]
        v_ = 56 + (k % 2) * 12
        d.polygon(pts, fill=(v_, v_ - 16, v_ + 14, 255), outline=(10, 6, 16, 255), width=8)
    head = (FW / 2, 1310)
    img = rays(img, head, 28, 260, 1550, (110, 96, 40), 1.0)
    glow(img, head, 900, (20, 92, 62), 1.0)
    glow(img, head, 420, (120, 100, 30), 0.9)
    # the black cube's lines, far behind
    d = ImageDraw.Draw(img, "RGBA")
    for k in range(9):
        y = 2280 + k * k * 8
        d.line([(230, y), (FW - 230, y)], fill=(220, 40, 120, 60), width=4)
    for k in range(-8, 9):
        d.line([(FW / 2 + k * 70, 2280), (FW / 2 + k * 330, FH)], fill=(220, 40, 120, 60), width=4)

    scale, ax, ay = 35.0, FW / 2, 2735
    gimg = figure(goddess.draw, FW, FH, scale, ax, ay, rim=(1.0, 1.0))
    probe = raster.Canvas(4, 4, ax, ay, scale, 2)
    hands = [(probe.project(p)[0], probe.project(p)[1], i) for p, i in goddess.HANDS]
    a = np.asarray(gimg, np.float32).copy()
    a[..., :3] *= (1 + noise(FW, FH, 9) * 0.14 + noise(FW, FH, 40) * 0.16)[..., None]
    # light falls from above
    a[..., :3] *= np.interp(np.arange(FH), [0, 1100, 2000, FH], [1.08, 1.0, 0.7, 0.35])[:, None, None]
    shadowed(img, Image.fromarray(a.clip(0, 255).astype(np.uint8), "RGBA"), (0, 0), blur=40, offset=(30, 40))
    # one light to each hand, one for each path
    for x, y, i in hands:
        if i == 6:
            continue
        col = goddess.PATHS[i]
        glow(img, (x, y), 250, [c * 0.55 for c in col], 1.0)
        glow(img, (x, y), 80, col, 1.0)
        glow(img, (x, y), 30, (255, 255, 255), 1.0)
    glow(img, (FW / 2, ay - 14 * scale * 0.866), 220, (110, 96, 46), 0.8)

    # the company at her feet
    bowl(img, (170, 2330), 80)
    bowl(img, (FW - 170, 2330), 80)
    glow(img, (FW / 2, 2880), 900, (70, 34, 20), 1.0, 0.55)
    def stand(fig, x, y, **kw):
        box = fig.getbbox()
        fig = fig.crop(box)
        shadowed(img, fig, (int(x - fig.width / 2), int(y - fig.height)), **kw)
    stand(model(m.gargoyle, 9.0, 1, "attack", 0, rim=(0.2, 1.3), dim=0.42, hunch=0.35), 600, 2640)
    stand(model(m.reptilian, 9.0, 3, "attack", 2, rim=(1.3, 0.2), dim=0.45, hunch=0.3), FW - 620, 2640)
    stand(model(m.skeleton, 11.5, 1, "attack", 1, rim=(0.3, 1.3), dim=0.66), 300, 2760)
    stand(model(m.abbot, 12.0, 3, "cast", 2, rim=(1.3, 0.3), dim=0.62), FW - 290, 2775)
    for k, (fx, fy, r) in enumerate(((300, 2760, 420), (900, 2830, 520), (1550, 2820, 560), (2100, 2770, 420))):
        glow(img, (fx, fy), r, (34, 22, 52), 1.0, 0.35)
    for x, y, i in hands:
        if i != 6:
            glow(img, (x, y), 70, [c * 0.8 for c in goddess.PATHS[i]], 1.0)
            glow(img, (x, y), 26, (255, 255, 255), 1.0)
    stand(model(pilgrim, 14.0, 6, "attack", 3, rim=(1.2, 1.2), dim=0.9), FW / 2 - 30, 2900)
    img = vignette(img, 0.6)

    # titles
    shade = Image.new("RGBA", (FW, 700))
    a = np.zeros((700, FW, 4), np.uint8)
    a[..., 3] = (np.clip(1 - np.arange(700) / 700, 0, 1) ** 1.3 * 235).astype(np.uint8)[:, None]
    paste(img, Image.fromarray(a, "RGBA"), (0, 0))
    place_text(img, metal("MIN-HAPI", font("deco", 470), outline=16, bevel=7), FW / 2, 90, 2200)
    place_text(img, metal("CATACOMBS OF THE BLACK AEON", font("black", 118), SILVER_STOPS, outline=9, bevel=3, tracking=6, edge=(60, 6, 34)), FW / 2, 500, 2180)
    # foot of the box
    a = np.zeros((420, FW, 4), np.uint8)
    a[..., 3] = (np.clip(np.arange(420) / 300, 0, 1) * 225).astype(np.uint8)[:, None]
    paste(img, Image.fromarray(a, "RGBA"), (0, FH - 420))
    place_text(img, metal("SEVEN ARMS  \u2022  SEVEN PATHS  \u2022  ONE BLACK CUBE", font("cap", 72), outline=6, bevel=2), FW / 2, FH - 210, 1700)
    place_text(img, metal("A GOTHIC ACTION ROLE-PLAYING GAME", font("cap", 46), SILVER_STOPS, outline=5, bevel=2, tracking=10), FW / 2, FH - 105)
    disc = disc_badge(300)
    shadowed(img, disc.rotate(8, Image.BICUBIC), (FW - 380, 600), blur=14, offset=(10, 14))
    d = ImageDraw.Draw(img)
    for inset, col, width in ((0, (20, 12, 8), 30), (30, (196, 150, 60), 10), (50, (60, 40, 18), 4)):
        d.rectangle((inset, inset, FW - 1 - inset, FH - 1 - inset), outline=col, width=width)
    return img

if __name__ == "__main__":
    front().convert("RGB").save("front.png", dpi=(300, 300))
