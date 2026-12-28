#!/usr/bin/env python3
"""Regenerates every image asset. Run from the project root: python3 tools/gen_art.py"""
import math
import os
import random
import numpy as np
from PIL import Image, ImageDraw, ImageFilter

import models as m
from raster import Canvas, ramp

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "assets")
FW, FH, AX, AY = 80, 80, 40, 66
rng = np.random.default_rng(7)
random.seed(7)


def save(img, *path):
    p = os.path.join(ROOT, *path)
    os.makedirs(os.path.dirname(p), exist_ok=True)
    img.save(p)


# ------------------------------------------------------------------ actors
def frames():
    col = 0
    for anim, n in m.ANIMS:
        for i in range(n):
            yield col, anim, i
            col += 1


def sheet(draw, hunch=0.0, holdout_fn=None, scale=1.0, fw=FW, fh=FH, ax=AX, ay=AY, style="swing"):
    out = Image.new("RGBA", (fw * m.FRAMES, fh * 8))
    for d in range(8):
        for col, anim, i in frames():
            j = m.pose(anim, i, hunch, style)
            c = Canvas(fw, fh, ax, ay, scale, d)
            draw(c, j)
            hold = None
            if holdout_fn is not None:
                h = Canvas(fw, fh, ax, ay, scale, d)
                holdout_fn(h, j)
                hold = h.z
            out.paste(c.image(holdout=hold), (col * fw, d * fh))
    return out


def actors():
    def base(c, j):
        m.body(c, j, "leather")
        c.sphere(j["head"], 4.6, m.SKIN)

    for kind in ("plate", "chain", "leather", "robe_white", "robe_dark", "robe_grey", "ascetic"):
        save(sheet(lambda c, j: m.body(c, j, kind)), "characters", f"body_{kind}.png")
    for kind in ("bare", "shaved", "hood_green", "hood_dark", "hood_grey", "helm", "greathelm"):
        save(sheet(lambda c, j: m.headgear(c, j, kind), holdout_fn=base), "characters", f"head_{kind}.png")
    for kind in ("sword", "dagger", "khopesh", "mace", "axe", "staff", "bow"):
        save(sheet(lambda c, j: m.weapon(c, j, kind), holdout_fn=base), "equipment", f"weapon_{kind}.png")
    save(sheet(lambda c, j: m.shield(c, j, "kite"), holdout_fn=base), "equipment", "shield_kite.png")
    print("player layers done")

    save(sheet(m.skeleton), "enemies", "skeleton.png")
    save(sheet(m.monk), "enemies", "monk.png")
    save(sheet(m.ghoul, hunch=0.8, style="claw"), "enemies", "ghoul.png")
    save(sheet(m.gargoyle, hunch=0.35, style="claw"), "enemies", "gargoyle.png")
    save(sheet(m.shade, style="claw"), "enemies", "shade.png")
    save(sheet(m.reptilian, hunch=0.3), "enemies", "amphibinoid.png")
    save(sheet(m.abbot, scale=1.6, fw=128, fh=128, ax=64, ay=108), "enemies", "abbot.png")
    save(sheet(m.prophet), "characters", "npc_prophet.png")
    save(sheet(m.merchant), "characters", "npc_merchant.png")
    print("monsters done")


# ------------------------------------------------------------------ textures
def noise(h, w, cell):
    g = rng.random((h // cell + 2, w // cell + 2)).astype(np.float32)
    ys, xs = np.mgrid[0:h, 0:w] / cell
    y0, x0 = ys.astype(int), xs.astype(int)
    fy, fx = ys - y0, xs - x0
    a = g[y0, x0] * (1 - fx) + g[y0, x0 + 1] * fx
    b = g[y0 + 1, x0] * (1 - fx) + g[y0 + 1, x0 + 1] * fx
    return a * (1 - fy) + b * fy


def stone_tex(h, w, base, var=26, grain=14):
    n = (noise(h, w, 9) - 0.5) * var + (noise(h, w, 3) - 0.5) * var * 0.6 + (rng.random((h, w)) - 0.5) * grain
    return np.clip(np.array(base, np.float32)[None, None, :] + n[..., None], 0, 255)


def iso_uv():
    """Tile-space (u, v) for every pixel of a 64x32 diamond."""
    ys, xs = np.mgrid[0:32, 0:64] + 0.5
    a = (xs - 32) / 32.0
    b = ys / 16.0
    u, w = (a + b) / 2.0, (b - a) / 2.0
    inside = (u >= 0) & (u <= 1.0) & (w >= 0) & (w <= 1.0)
    return u, w, inside


def floor_tile(style):
    u, w, inside = iso_uv()
    bases = {"crypt": (74, 68, 80), "cathedral": (84, 70, 72), "ash": (70, 62, 60), "marble": (112, 108, 100), "grass": (44, 58, 40)}
    tex = stone_tex(32, 64, bases[style])
    if style == "grass":
        tex = stone_tex(32, 64, bases[style], 40, 34)
    else:
        n = 2 if style in ("crypt", "cathedral") else 1
        uu, ww = u * n, w * n
        cell = (np.floor(uu) * 3 + np.floor(ww) * 7).astype(int)
        tex += ((cell % 4) - 1.5)[..., None] * 4
        fu, fw = uu % 1.0, ww % 1.0
        gap = 0.055 * n
        tex[(fu < gap) | (fw < gap)] *= 0.55
        tex[((fu >= gap) & (fu < gap * 2)) | ((fw >= gap) & (fw < gap * 2))] *= 1.14
        if style == "marble":
            d = np.abs(u - 0.5) + np.abs(w - 0.5)
            tex[(d > 0.30) & (d < 0.36)] = (156, 124, 56)
            tex[d < 0.09] = (44, 106, 84)
        if style == "cathedral" and random.random() < 0.5:
            d = np.hypot(u - 0.5, w - 0.5)
            tex[(d > 0.22) & (d < 0.27)] *= 0.7
    if style != "marble":
        for _ in range(random.randint(0, 2)):
            x, y = random.randint(14, 50), random.randint(6, 26)
            for _ in range(random.randint(4, 12)):
                tex[y % 32, x % 64] *= 0.55
                x += random.choice((-1, 1))
                y += random.choice((0, 0, 1))
    img = np.dstack([tex, inside * 255]).astype(np.uint8)
    return Image.fromarray(img, "RGBA")


def wall_block(style, height=48):
    """Isometric block: top diamond plus left and right brick faces."""
    bases = {"crypt": (92, 84, 100), "cathedral": (104, 90, 92), "ash": (86, 76, 74), "marble": (128, 118, 104)}
    return wall_block_for(bases[style], height)


def wall_block_for(base, height=48):
    H = 32 + height
    img = np.zeros((H, 64, 4), np.float32)
    top = stone_tex(32, 64, base, 18, 10) * 0.62
    u, w, inside = iso_uv()
    edge = inside & ((u < 0.08) | (w < 0.08) | (u > 0.92) | (w > 0.92))
    top[edge] *= 1.5
    face = stone_tex(height, 32, base)
    for side, mul, x0 in ((0, 0.92, 0), (1, 0.56, 32)):
        f = face.copy() * mul
        for row in range(height // 8 + 1):
            y = row * 8
            if y < height:
                f[y] *= 0.5
                if y + 1 < height:
                    f[y + 1] *= 1.18
            off = 0 if row % 2 == 0 else 8
            for x in range(off, 32, 16):
                f[y:y + 8, x] *= 0.55
        f *= np.linspace(1.08, 0.7, height)[:, None, None]
        for x in range(32):
            ytop = 16 + (x // 2 if side == 0 else 15 - x // 2)
            img[ytop:ytop + height, x0 + x, :3] = f[:, x]
            img[ytop:ytop + height, x0 + x, 3] = 255
    mask = inside
    img[0:32][mask, :3] = top[mask]
    img[0:32][mask, 3] = 255
    return Image.fromarray(np.clip(img, 0, 255).astype(np.uint8), "RGBA")


def environments():
    for style in ("crypt", "cathedral", "ash", "marble", "grass"):
        strip = Image.new("RGBA", (64 * 4, 32))
        for i in range(4):
            strip.paste(floor_tile(style), (i * 64, 0))
        save(strip, "environments", f"floor_{style}.png")
    for style in ("crypt", "cathedral", "ash", "marble"):
        save(wall_block(style), "environments", f"wall_{style}.png")


# ------------------------------------------------------------------ props
def prop(w, h, draw, ax=None, ay=None, scale=1.0, facing=2):
    c = Canvas(w, h, w // 2 if ax is None else ax, h - 8 if ay is None else ay, scale, facing)
    draw(c)
    return c.image()


def box(c, x0, x1, y0, y1, z0, z1, mat):
    v = m.v
    c.poly([v(x0, y1, z0), v(x1, y1, z0), v(x1, y1, z1), v(x0, y1, z1)], mat, shade=0.45)
    c.poly([v(x1, y0, z0), v(x1, y1, z0), v(x1, y1, z1), v(x1, y0, z1)], mat, shade=-0.05)
    c.poly([v(x0, y0, z0), v(x0, y1, z0), v(x0, y1, z1), v(x0, y0, z1)], mat, shade=0.2)
    c.poly([v(x0, y0, z1), v(x1, y0, z1), v(x1, y1, z1), v(x0, y1, z1)], mat, shade=0.8)


def chest(c, opened, gold=False):
    trim = m.GOLD
    wood = m.WOOD
    box(c, -10, 10, -6, 6, 0, 10, wood)
    for x in (-10, -3, 3, 10):
        c.capsule(m.v(x, 6.4, 0), m.v(x, 6.4, 10), 0.8, 0.8, trim)
    if opened:
        box(c, -10, 10, -10, -7, 10, 20, wood)
        c.capsule(m.v(-6, 0, 10.5), m.v(6, 0, 10.5), 2.5, 2.5, m.CLOTH_K)
    else:
        c.capsule(m.v(-9, 0, 11), m.v(9, 0, 11), 6.0, 6.0, wood)
        for x in (-8, 0, 8):
            c.capsule(m.v(x, -2, 14.4), m.v(x, 5.4, 12), 1.0, 1.0, trim)
        c.sphere(m.v(0, 7.0, 10), 1.6, trim)


def props():
    v = m.v

    def record(c):
        c.capsule(v(0, 0, 0), v(0, 0, 4), 7.0, 5.0, m.DARKSTEEL)
        for z, r in ((8, 3.2), (13, 4.4), (18, 3.0), (22, 1.4)):
            c.sphere(v(0, 0, z), r, ramp((150, 214, 255), 0.45))
        for k in range(12):
            t0, t1 = k / 12 * 2 * math.pi, (k + 1) / 12 * 2 * math.pi
            c.capsule(v(math.cos(t0) * 7, math.sin(t0) * 7, 13), v(math.cos(t1) * 7, math.sin(t1) * 7, 13), 0.7, 0.7, m.GOLD)
    save(prop(32, 40, record, ay=30), "environments", "record.png")


    def waymark(c):
        c.capsule(v(0, 0, 0), v(0, 0, 30), 2.0, 1.7, m.WOOD)
        for z, sx in ((28, 1), (21, -1)):
            c.poly([v(0, 0, z + 3), v(13 * sx, 0, z + 3), v(17 * sx, 0, z), v(13 * sx, 0, z - 3), v(0, 0, z - 3)], ramp((150, 112, 68)), bias=1.0)
        c.sphere(v(0, 0, 33), 2.6, m.GOLD)
        for x, y in ((-5, 3), (5, 2), (1, -5)):
            c.sphere(v(x, y, 1), 2.4, m.STONE)
    save(prop(40, 48, waymark, ay=40), "environments", "waymark.png")

    R = "religious"
    E = "environments"
    save(prop(40, 36, lambda c: chest(c, False)), E, "chest_closed.png")
    save(prop(40, 36, lambda c: chest(c, True)), E, "chest_open.png")

    def pillar(c):
        box(c, -8, 8, -8, 8, 0, 6, m.STONE)
        c.capsule(v(0, 0, 8), v(0, 0, 52), 5.4, 4.8, m.STONE)
        for a in range(0, 360, 45):
            x, y = math.cos(math.radians(a)) * 5, math.sin(math.radians(a)) * 5
            c.capsule(v(x, y, 8), v(x * 0.9, y * 0.9, 52), 0.9, 0.9, m.STONE)
        c.capsule(v(0, 0, 52), v(0, 0, 58), 5, 8.5, m.GOLD)
        box(c, -9, 9, -9, 9, 58, 63, m.STONE)
    save(prop(48, 80, pillar), E, "pillar.png")

    def tomb(c):
        box(c, -9, 9, -15, 15, 0, 9, m.STONE)
        box(c, -10, 10, -16, 16, 9, 12, ramp((134, 128, 138)))
        c.capsule(v(0, -8, 13), v(0, 5, 13), 4.0, 3.2, m.STONE)
        c.sphere(v(0, 9, 14), 3.0, m.STONE)
        c.capsule(v(0, -6, 17), v(0, 4, 17), 0.8, 0.8, m.GOLD)
        c.capsule(v(-3, 1, 17), v(3, 1, 17), 0.8, 0.8, m.GOLD)
    save(prop(56, 48, tomb, ay=34, facing=1), E, "tomb.png")

    def bones(c):
        for _ in range(9):
            a = v(random.uniform(-11, 11), random.uniform(-9, 9), 1)
            b = a + v(random.uniform(-6, 6), random.uniform(-6, 6), 0)
            c.capsule(a, b, 1.0, 0.8, m.BONE)
            c.sphere(b, 1.3, m.BONE)
        c.sphere(v(3, 2, 3), 3.0, m.BONE)
        c.sphere(v(2, 4.6, 3.4), 0.9, m.CLOTH_K)
        c.sphere(v(4.4, 4.4, 3.4), 0.9, m.CLOTH_K)
    save(prop(40, 28, bones, ay=18), E, "bones.png")

    def grave(c):
        box(c, -7, 7, -2, 2, 0, 16, m.STONE)
        c.capsule(v(-4, 0, 16), v(4, 0, 16), 3.2, 3.2, m.STONE)
        c.capsule(v(0, 2.6, 5), v(0, 2.6, 15), 0.8, 0.8, m.CLOTH_K)
        c.capsule(v(-3, 2.6, 12), v(3, 2.6, 12), 0.8, 0.8, m.CLOTH_K)
    save(prop(32, 36, grave, facing=2), E, "grave.png")

    def brazier(c, phase):
        c.capsule(v(0, 0, 1), v(0, 0, 3), 5.0, 3.0, m.DARKSTEEL)
        c.capsule(v(0, 0, 3), v(0, 0, 18), 1.6, 1.6, m.DARKSTEEL)
        c.capsule(v(0, 0, 18), v(0, 0, 23), 2.5, 7.0, m.GOLD)
        r = random.Random(phase)
        for k in range(14):
            h = r.uniform(0, 13)
            x = r.uniform(-4, 4) * (1 - h / 16)
            col = ramp((255, 224, 120) if h < 4 else ((244, 134, 40) if h < 9 else (176, 54, 30)), 0.25)
            c.sphere(v(x, r.uniform(-2, 2), 24 + h), max(0.8, 3.6 - h * 0.22), col)
    strip = Image.new("RGBA", (32 * 6, 56))
    for i in range(6):
        strip.paste(prop(32, 56, lambda c: brazier(c, i), ay=48), (i * 32, 0))
    save(strip, E, "brazier.png")

    def candles(c, phase):
        r = random.Random(phase)
        for x, y, h in ((-5, 1, 9), (0, -2, 13), (5, 2, 7), (2, 4, 5), (-2, 4, 4)):
            c.capsule(v(x, y, 0), v(x, y, h), 1.4, 1.4, m.CLOTH_W)
            c.capsule(v(x, y, h + 2), v(x + r.uniform(-0.6, 0.6), y, h + 4.5), 1.3, 0.5, ramp((255, 200, 90), 0.2))
    strip = Image.new("RGBA", (24 * 4, 32))
    for i in range(4):
        strip.paste(prop(24, 32, lambda c: candles(c, i), ay=25), (i * 24, 0))
    save(strip, E, "candles.png")

    def altar(c, lit):
        box(c, -15, 15, -8, 8, 0, 3, m.STONE)
        box(c, -12, 12, -6, 6, 3, 14, m.STONE)
        box(c, -14, 14, -8, 8, 14, 17, m.GOLD)
        c.capsule(v(0, 8.4, 13), v(0, 8.4, 5), 3.0, 1.2, m.CLOTH_G if lit else m.CLOTH_R)
        c.capsule(v(0, 0, 18), v(0, 0, 27), 1.0, 1.0, m.GOLD)
        c.capsule(v(-4, 0, 26), v(4, 0, 26), 1.0, 1.0, m.GOLD)
        c.sphere(v(0, 0, 31), 3.4, ramp((70, 220, 150), 0.4) if lit else ramp((70, 24, 40)))
        for x in (-10, 10):
            c.capsule(v(x, 0, 17), v(x, 0, 24), 1.3, 1.3, m.CLOTH_W)
            if lit:
                c.sphere(v(x, 0, 26.5), 1.4, ramp((255, 200, 90), 0.2))
    save(prop(48, 52, lambda c: altar(c, True)), R, "shrine.png")
    save(prop(48, 52, lambda c: altar(c, False)), R, "shrine_corrupt.png")

    def statue(c):
        box(c, -17, 17, -10, 10, -12, 0, m.STONE)
        box(c, -15, 15, -9, 9, 0, 4, m.GOLD)
        m.min_hapi(c, stone=ramp((74, 122, 106)))
    save(prop(128, 160, statue, ay=136, scale=1.75), R, "statue.png")

    def monolith(c):
        box(c, -13, 13, -13, 13, 0, 58, ramp((34, 26, 46), 1.4))
        for z in (14, 30, 46):
            c.capsule(v(-9, 13.4, z), v(9, 13.4, z + 3), 0.6, 0.6, ramp((190, 44, 90), 0.3))
    save(prop(72, 108, monolith, ay=88, facing=1), E, "monolith.png")

    def manuscript(c):
        c.capsule(v(-5, 0, 3), v(5, 0, 3), 2.8, 2.8, ramp((214, 188, 132)))
        for x in (-6, 6):
            c.sphere(v(x, 0, 3), 2.0, m.GOLD)
        c.sphere(v(0, 2.6, 3), 1.2, m.CLOTH_R)
    save(prop(24, 20, manuscript, ay=13), R, "manuscript.png")

    def stairs(c):
        for k in range(5):
            box(c, -13, 13, 10 - k * 5, 14 - k * 5, -1, 1, ramp((112 - k * 20, 102 - k * 19, 118 - k * 21)))
        for x in (-15, 15):
            box(c, x - 2, x + 2, -12, 14, 0, 7, m.STONE)
            c.sphere(v(x, 14, 10), 2.6, m.GOLD)
    save(prop(64, 48, stairs, ay=30, facing=2), E, "stairs.png")

    def spikes(c, up):
        box(c, -13, 13, -13, 13, -1, 0, m.DARKSTEEL)
        for x in (-8, 0, 8):
            for y in (-8, 0, 8):
                if up:
                    c.capsule(v(x, y, 0), v(x, y, 11), 1.8, 0.3, m.STEEL)
                else:
                    c.sphere(v(x, y, 0), 1.2, m.CLOTH_K)
    save(prop(56, 44, lambda c: spikes(c, False), ay=24, facing=1), E, "trap_idle.png")
    save(prop(56, 44, lambda c: spikes(c, True), ay=24, facing=1), E, "trap_up.png")

    strip = Image.new("RGBA", (48 * 8, 72))
    for i in range(8):
        c = Canvas(48, 72, 24, 60, 1.0, 2)
        for k in range(26):
            a = k / 26 * math.pi * 2 + i * 0.12
            r = 1.0 + 0.05 * math.sin(a * 5 + i)
            c.sphere(v(math.cos(a) * 16 * r, 0, 27 + math.sin(a) * 26 * r), 2.3, m.GOLD if k % 3 else m.TURQ)
        for k in range(60):
            a = k * 0.55 + i * math.pi / 4
            d = (k / 60) ** 0.8
            c.sphere(v(math.cos(a) * 13 * d, -1, 27 + math.sin(a) * 22 * d), 2.4, ramp((40 + 90 * (1 - d), 160 + 80 * (1 - d), 130), 0.3))
        strip.paste(c.image(), (i * 48, 0))
    save(strip, E, "portal.png")


# ------------------------------------------------------------------ sacred art
def portrait():
    c = Canvas(200, 232, 100, 214, 3.1, 2)
    m.min_hapi(c)
    fig = c.image()
    save(fig, "religious", "min_hapi.png")
    icon = Image.new("RGBA", (256, 256), (0, 0, 0, 0))
    d = ImageDraw.Draw(icon)
    d.ellipse((2, 2, 253, 253), fill=(30, 20, 42, 255), outline=(206, 160, 62, 255), width=8)
    icon.alpha_composite(fig.crop((0, 0, 200, 200)).resize((220, 220), Image.NEAREST), (18, 22))
    save(icon, "religious", "icon.png")
    return fig


def stained_glass(fig):
    W, H = 64, 112
    pane = Image.new("RGBA", (W, H))
    d = ImageDraw.Draw(pane)
    palette = [(46, 30, 96), (96, 26, 70), (24, 70, 110), (60, 24, 88), (120, 40, 50)]
    shape = Image.new("L", (W, H), 0)
    sd = ImageDraw.Draw(shape)
    sd.pieslice((2, 2, W - 3, 62), 180, 360, fill=255)
    sd.rectangle((2, 32, W - 3, H - 3), fill=255)
    for y in range(0, H, 11):
        for x in range(0, W, 10):
            d.polygon([(x, y), (x + 10, y + 3), (x + 8, y + 13), (x - 2, y + 9)], fill=random.choice(palette) + (255,), outline=(12, 8, 14, 255))
    for k in range(16):
        a = k / 16 * 2 * math.pi
        d.polygon([(32, 40), (32 + 60 * math.cos(a), 40 + 60 * math.sin(a)), (32 + 60 * math.cos(a + 0.16), 40 + 60 * math.sin(a + 0.16))], fill=(188, 140, 50, 255))
    d.ellipse((12, 20, 52, 60), fill=(214, 170, 66, 255), outline=(20, 12, 10, 255), width=2)
    small = fig.crop((10, 0, 190, 232)).resize((62, 80), Image.NEAREST)
    pane.alpha_composite(small, (1, 24))
    d = ImageDraw.Draw(pane)
    d.line((2, 104, 62, 104), fill=(214, 170, 66, 255), width=3)
    out = Image.new("RGBA", (W, H))
    out.paste(pane, (0, 0), shape)
    edge = shape.filter(ImageFilter.MaxFilter(5))
    frame = Image.new("RGBA", (W, H), (150, 120, 70, 255))
    frame.paste((0, 0, 0, 0), (0, 0), shape)
    mask = Image.fromarray((np.array(edge) > 0).astype(np.uint8) * 255).point(lambda p: p)
    out.paste(frame, (0, 0), Image.fromarray(np.minimum(np.array(mask), 255 - np.array(shape))))
    save(out, "religious", "stained_glass.png")

    banner = Image.new("RGBA", (32, 64))
    b = ImageDraw.Draw(banner)
    b.polygon([(2, 2), (29, 2), (29, 54), (16, 62), (2, 54)], fill=(30, 74, 54, 255), outline=(206, 160, 62, 255))
    b.rectangle((0, 0, 31, 3), fill=(206, 160, 62, 255))
    for k in range(7):  # the seven arms as a sigil
        a = math.radians(-90 + [-135, -90, -45, 45, 90, 135, 180][k])
        b.line((16, 28, 16 + 11 * math.cos(a), 28 + 11 * math.sin(a)), fill=(226, 184, 84, 255), width=1)
        b.point((16 + 12 * math.cos(a), 28 + 12 * math.sin(a)), fill=(255, 226, 140, 255))
    b.ellipse((12, 24, 20, 32), fill=(60, 176, 120, 255), outline=(255, 214, 110, 255))
    save(banner, "religious", "banner.png")


# ------------------------------------------------------------------ interface
def panel_tex():
    s = 48
    tex = stone_tex(s, s, (34, 28, 36), 14, 10)
    img = Image.fromarray(np.dstack([tex, np.full((s, s), 248)]).astype(np.uint8), "RGBA")
    d = ImageDraw.Draw(img)
    d.rectangle((0, 0, s - 1, s - 1), outline=(10, 6, 10, 255))
    d.rectangle((1, 1, s - 2, s - 2), outline=(196, 152, 62, 255))
    d.rectangle((2, 2, s - 3, s - 3), outline=(108, 78, 34, 255))
    d.rectangle((4, 4, s - 5, s - 5), outline=(70, 52, 30, 255))
    for x, y in ((0, 0), (s - 8, 0), (0, s - 8), (s - 8, s - 8)):
        d.rectangle((x, y, x + 7, y + 7), fill=(120, 88, 36, 255), outline=(12, 8, 8, 255))
        d.polygon([(x + 4, y + 1), (x + 6, y + 4), (x + 4, y + 6), (x + 2, y + 4)], fill=(52, 190, 128, 255))
    save(img, "interface", "panel.png")
    for name, fill, border in (("button", (52, 40, 44), (150, 114, 50)), ("button_hover", (68, 56, 48), (236, 196, 96)), ("button_press", (30, 66, 52), (236, 196, 96)), ("slot", (18, 14, 22), (96, 74, 40))):
        t = stone_tex(16, 16, fill, 8, 6)
        im = Image.fromarray(np.dstack([t, np.full((16, 16), 255)]).astype(np.uint8), "RGBA")
        d = ImageDraw.Draw(im)
        d.rectangle((0, 0, 15, 15), outline=border + (255,))
        d.rectangle((1, 1, 14, 14), outline=(14, 10, 12, 255))
        save(im, "interface", f"{name}.png")


def globes():
    S = 72
    ys, xs = np.mgrid[0:S, 0:S] + 0.5
    dx, dy = (xs - S / 2) / 29.0, (ys - S / 2) / 29.0
    r = np.hypot(dx, dy)
    nz = np.sqrt(np.clip(1 - r * r, 0, 1))
    for name, col in (("globe_health", (172, 24, 36)), ("globe_spirit", (26, 148, 110)), ("globe_empty", (38, 30, 44))):
        shade = 0.35 + 0.85 * nz + (noise(S, S, 6) - 0.5) * 0.5
        rgb = np.array(col, float)[None, None] * shade[..., None]
        hl = np.clip(1 - np.hypot(dx + 0.38, dy + 0.42) * 2.6, 0, 1)
        rgb += hl[..., None] * 170
        a = (r <= 1.0) * 255
        save(Image.fromarray(np.dstack([rgb, a]).clip(0, 255).astype(np.uint8), "RGBA"), "interface", f"{name}.png")
    ring = Image.new("RGBA", (S, S))
    d = ImageDraw.Draw(ring)
    d.ellipse((4, 4, 67, 67), outline=(20, 12, 10, 255), width=1)
    d.ellipse((5, 5, 66, 66), outline=(206, 162, 66, 255), width=2)
    d.ellipse((7, 7, 64, 64), outline=(96, 70, 30, 255), width=1)
    for k in range(7):
        a = math.radians(-90 + k * 360 / 7)
        x, y = 36 + 31.5 * math.cos(a), 36 + 31.5 * math.sin(a)
        d.ellipse((x - 3, y - 3, x + 3, y + 3), fill=(206, 162, 66, 255), outline=(20, 12, 10, 255))
        d.point((x, y), fill=(70, 220, 150, 255))
    save(ring, "interface", "globe_ring.png")


def icons():
    """24x24 item icons, drawn at 3x and reduced."""
    OUT = (16, 10, 14, 255)
    gold, steel, wood = (214, 170, 66, 255), (176, 182, 198, 255), (122, 84, 50, 255)

    def make(name, fn):
        im = Image.new("RGBA", (72, 72))
        d = ImageDraw.Draw(im)
        fn(d)
        a = np.array(im)
        solid = a[..., 3] > 0
        grow = solid.copy()
        for ax in (0, 1):
            for s in (-3, 3):
                grow |= np.roll(solid, s, ax)
        a[grow & ~solid] = OUT
        save(Image.fromarray(a).resize((24, 24), Image.NEAREST), "interface", f"icon_{name}.png")

    make("sword", lambda d: (d.line((18, 54, 60, 12), fill=steel, width=9), d.line((12, 42, 30, 60), fill=gold, width=7), d.line((9, 63, 20, 52), fill=wood, width=9)))
    make("dagger", lambda d: (d.line((26, 46, 54, 18), fill=steel, width=9), d.line((20, 36, 36, 52), fill=gold, width=6), d.line((14, 58, 26, 46), fill=wood, width=9)))
    make("khopesh", lambda d: (d.line((10, 62, 28, 44), fill=wood, width=9), d.line((28, 44, 36, 36), fill=gold, width=8), d.arc((22, 6, 68, 50), 150, 350, fill=gold, width=9)))
    make("mace", lambda d: (d.line((12, 60, 44, 28), fill=wood, width=8), d.ellipse((34, 8, 64, 38), fill=steel), d.line((49, 2, 49, 44), fill=steel, width=4), d.line((28, 23, 70, 23), fill=steel, width=4)))
    make("axe", lambda d: (d.line((14, 62, 48, 18), fill=wood, width=8), d.pieslice((30, 4, 70, 44), 300, 110, fill=steel)))
    make("staff", lambda d: (d.line((14, 64, 46, 24), fill=wood, width=7), d.ellipse((38, 6, 62, 30), outline=gold, width=6), d.ellipse((45, 13, 55, 23), fill=(60, 200, 170, 255))))
    make("bow", lambda d: (d.arc((-8, 8, 56, 72), 270, 360, fill=wood, width=8), d.line((24, 9, 56, 40), fill=(220, 214, 190, 255), width=3), d.line((14, 58, 54, 18), fill=steel, width=4)))
    make("shield", lambda d: (d.polygon([(12, 10), (60, 10), (60, 40), (36, 66), (12, 40)], fill=gold), d.polygon([(19, 17), (53, 17), (53, 37), (36, 56), (19, 37)], fill=(40, 100, 74, 255)), d.line((36, 20, 36, 50), fill=gold, width=5), d.line((24, 32, 48, 32), fill=gold, width=5)))
    make("helm", lambda d: (d.pieslice((12, 10, 60, 62), 180, 360, fill=steel), d.rectangle((12, 36, 60, 56), fill=steel), d.line((18, 38, 54, 38), fill=OUT, width=6), d.line((36, 12, 36, 58), fill=gold, width=5)))
    make("hood", lambda d: (d.pieslice((12, 8, 60, 70), 180, 360, fill=(64, 108, 84, 255)), d.polygon([(12, 38), (60, 38), (66, 64), (6, 64)], fill=(64, 108, 84, 255)), d.ellipse((24, 22, 48, 52), fill=(20, 16, 22, 255))))
    for name, col in (("plate", (168, 174, 192)), ("chain", (112, 118, 130)), ("leather", (128, 88, 54)), ("robe", (212, 204, 180))):
        make(name, lambda d: (d.polygon([(22, 10), (50, 10), (66, 24), (57, 34), (52, 30), (54, 62), (18, 62), (20, 30), (15, 34), (6, 24)], fill=col + (255,)), d.line((28, 12, 36, 26, 44, 12), fill=gold, width=4), d.line((20, 44, 52, 44), fill=(90, 62, 40, 255), width=5)))
    make("amulet", lambda d: (d.arc((14, 0, 58, 52), 20, 160, fill=gold, width=4), d.line((36, 40, 36, 68), fill=gold, width=7), d.line((24, 50, 48, 50), fill=gold, width=7), d.ellipse((28, 24, 44, 44), outline=gold, width=6)))
    make("ring", lambda d: (d.ellipse((16, 24, 56, 64), outline=gold, width=9), d.polygon([(36, 8), (48, 22), (36, 34), (24, 22)], fill=(60, 210, 140, 255))))
    make("relic", lambda d: (d.polygon([(36, 6), (56, 28), (44, 64), (28, 64), (16, 28)], fill=(50, 190, 128, 255)), d.line((36, 8, 36, 62), fill=(180, 255, 220, 255), width=4), d.line((18, 28, 54, 28), fill=(180, 255, 220, 255), width=3)))
    for name, col in (("potion_health", (196, 36, 48)), ("potion_spirit", (36, 168, 124)), ("potion_purify", (226, 210, 140))):
        make(name, lambda d: (d.ellipse((16, 26, 56, 66), fill=col + (255,)), d.rectangle((29, 10, 43, 32), fill=(150, 170, 190, 255)), d.rectangle((27, 6, 45, 14), fill=wood), d.ellipse((24, 34, 34, 44), fill=(255, 236, 236, 255))))
    make("scroll", lambda d: (d.rectangle((18, 14, 54, 58), fill=(216, 192, 138, 255)), d.ellipse((10, 6, 62, 20), fill=(186, 156, 104, 255)), d.ellipse((10, 52, 62, 66), fill=(186, 156, 104, 255)), [d.line((24, y, 48, y), fill=(84, 56, 40, 255), width=3) for y in (28, 36, 44)]))
    make("key", lambda d: (d.ellipse((10, 10, 36, 36), outline=gold, width=8), d.line((30, 30, 62, 62), fill=gold, width=8), d.line((50, 50, 60, 40), fill=gold, width=7), d.line((58, 58, 66, 50), fill=gold, width=7)))
    make("gold", lambda d: [d.ellipse((x, y, x + 24, y + 16), fill=gold, outline=(120, 86, 30, 255), width=3) for x, y in ((10, 44), (36, 46), (22, 34), (30, 22))])


def effects():
    ys, xs = np.mgrid[0:256, 0:256] + 0.5
    r = np.hypot(xs - 128, ys - 128) / 128.0
    a = np.clip(1 - r, 0, 1) ** 1.6
    save(Image.fromarray(np.dstack([np.full((256, 256, 3), 255), a * 255]).astype(np.uint8), "RGBA"), "environments", "light.png")
    n = noise(256, 256, 48) * 0.65 + noise(256, 256, 17) * 0.35
    fade = np.linspace(0, 1, 40)
    for axis in (0, 1):  # make it tile
        n = np.moveaxis(n, axis, 0)
        n[-40:] = n[-40:] * (1 - fade[:, None]) + n[:40] * fade[:, None]
        n = np.moveaxis(n, 0, axis)
    a = np.clip((n - 0.42) * 2.2, 0, 1) * 255
    save(Image.fromarray(np.dstack([np.full((256, 256, 3), 200), a]).astype(np.uint8), "RGBA"), "environments", "fog.png")
    sh = np.clip(1 - np.hypot((xs - 128) / 128.0, (ys - 128) / 128.0), 0, 1)
    sh = Image.fromarray(np.dstack([np.zeros((256, 256, 3)), np.clip(sh * 2.2, 0, 1) * 140]).astype(np.uint8), "RGBA").resize((28, 14))
    save(sh, "environments", "shadow.png")


def title_background():
    W, H = 640, 360
    tex = stone_tex(H, W, (30, 24, 40), 20, 12)
    tex *= np.linspace(1.15, 0.45, H)[:, None, None]
    img = Image.fromarray(np.dstack([tex, np.full((H, W), 255)]).astype(np.uint8), "RGBA")
    d = ImageDraw.Draw(img)
    for x in (40, 130, 450, 540):
        d.rectangle((x, 90, x + 60, 300), fill=(12, 8, 18, 255))
        d.pieslice((x, 60, x + 60, 120), 180, 360, fill=(12, 8, 18, 255))
        glass = Image.open(os.path.join(ROOT, "religious", "stained_glass.png")).resize((48, 168), Image.NEAREST)
        img.alpha_composite(glass, (x + 6, 80))
    for x in (110, 205, 425, 520):
        d.rectangle((x, 30, x + 14, 330), fill=(48, 40, 56, 255))
        d.line((x + 2, 30, x + 2, 330), fill=(86, 74, 96, 255), width=2)
        d.rectangle((x - 4, 30, x + 18, 40), fill=(150, 116, 54, 255))
    d.polygon([(0, 360), (210, 296), (430, 296), (640, 360)], fill=(36, 28, 42, 255))
    for k in range(6):
        d.line((210 + k * 44, 296, k * 128, 360), fill=(64, 50, 68, 255))
    save(img, "interface", "title_bg.png")


if __name__ == "__main__":
    environments()
    props()
    stained_glass(portrait())
    panel_tex()
    globes()
    icons()
    effects()
    title_background()
    actors()
    import sys
    sys.modules.setdefault("gen_art", sys.modules[__name__])
    import gen_act2
    gen_act2.environments()
    gen_act2.props()
    gen_act2.actors()
    import gen_act3
    gen_act3.environments()
    gen_act3.props()
    gen_act3.actors()
    import gen_act4
    gen_act4.environments()
    gen_act4.props()
    gen_act4.actors()
    import gen_act5
    gen_act5.environments()
    gen_act5.props()
    gen_act5.actors()
    print("done")
