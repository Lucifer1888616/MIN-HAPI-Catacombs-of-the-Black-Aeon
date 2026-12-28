#!/usr/bin/env python3
"""Act II images and audio. Also run by gen_art.py."""
import math
import random
import numpy as np
from PIL import Image, ImageDraw

import gen_art as g
import models as m
import models_act2 as a2
from models import v
from raster import Canvas, ramp


def actors():
    g.save(g.sheet(a2.black_knight), "enemies", "black_knight.png")
    g.save(g.sheet(a2.zealot), "enemies", "zealot.png")
    g.save(g.sheet(a2.plague_friar), "enemies", "plague_friar.png")
    out = Image.new("RGBA", (g.FW * m.FRAMES, g.FH * 8))
    for d in range(8):
        for col, anim, i in g.frames():
            c = Canvas(g.FW, g.FH, g.AX, g.AY, 1.0, d)
            a2.wolf(c, anim, i)
            out.paste(c.image(), (col * g.FW, d * g.FH))
    g.save(out, "enemies", "wolf.png")
    big = dict(fw=128, fh=128, ax=64, ay=108)
    g.save(g.sheet(a2.paladin, scale=1.55, **big), "enemies", "paladin.png")
    g.save(g.sheet(a2.inquisitor, scale=1.5, **big), "enemies", "inquisitor.png")
    g.save(g.sheet(a2.king), "characters", "npc_king.png")


# ------------------------------------------------------------------ tiles
def tinted_floor(base, seed, kind):
    g.rng = np.random.default_rng(seed)
    random.seed(seed)
    u, w, inside = g.iso_uv()
    tex = g.stone_tex(32, 64, base, 22, 14)
    if kind == "leaves":
        tex = g.stone_tex(32, 64, base, 30, 26)
        for _ in range(26):
            x, y = random.randint(2, 61), random.randint(1, 30)
            col = random.choice(((96, 58, 30), (78, 66, 34), (60, 44, 34), (40, 56, 34)))
            tex[y, x:x + random.randint(1, 3)] = col
    elif kind == "checker":
        dark = (np.floor(u * 2) + np.floor(w * 2)) % 2 == 0
        tex[dark] *= 0.72
        gap = (np.abs((u * 2) % 1 - 0.5) > 0.46) | (np.abs((w * 2) % 1 - 0.5) > 0.46)
        tex[gap] *= 0.6
    elif kind == "boards":
        row = np.floor(u * 4).astype(int)
        tex += ((row % 2) * 10 - 5)[..., None]
        tex[(u * 4) % 1 < 0.1] *= 0.55
        tex[((w + row * 0.37) % 0.6) < 0.03] *= 0.6
    else:  # cobble
        for n in (3,):
            fu, fw = (u * n) % 1, (w * n) % 1
            d = np.maximum(np.abs(fu - 0.5), np.abs(fw - 0.5))
            tex[d > 0.40] *= 0.55
            tex[(d < 0.2)] *= 1.08
    return Image.fromarray(np.dstack([tex, inside * 255]).astype(np.uint8), "RGBA")


def tree_wall(seed):
    """A dense dead-pine clump drawn on the same footprint as a wall block."""
    r = random.Random(seed)
    c = Canvas(64, 96, 32, 80, 1.0, 2)
    bark = ramp((60, 46, 40))
    needles = [ramp((30, 58, 46)), ramp((40, 52, 40)), ramp((52, 44, 54))]
    c.capsule(v(0, 0, 0), v(0, 0, 46), 5.5, 2.0, bark)
    for k in range(34):
        z = r.uniform(12, 60)
        reach = max(3.0, (64 - z) * 0.45)
        ang = r.uniform(0, 2 * math.pi)
        end = v(math.cos(ang) * reach, math.sin(ang) * reach, z - r.uniform(2, 8))
        c.capsule(v(0, 0, z), end, r.uniform(3.0, 5.0), 1.0, r.choice(needles))
    for k in range(5):
        ang = r.uniform(0, 2 * math.pi)
        z = r.uniform(30, 56)
        c.capsule(v(0, 0, z), v(math.cos(ang) * 18, math.sin(ang) * 18, z + 9), 1.3, 0.4, bark)
    c.capsule(v(-12, 4, 1), v(12, -3, 1), 4.0, 3.0, ramp((34, 44, 34)))
    return c.image()


def environments():
    for name, base, kind in (("forest", (52, 54, 40), "leaves"), ("castle", (92, 82, 88), "checker"),
                             ("monastery", (92, 70, 52), "boards"), ("inquisition", (86, 54, 52), "cobble"),
                             ("necro", (58, 66, 70), "cobble")):
        strip = Image.new("RGBA", (64 * 4, 32))
        for i in range(4):
            strip.paste(tinted_floor(base, 100 + i + len(name), kind), (i * 64, 0))
        g.save(strip, "environments", f"floor_{name}.png")
    for name, base in (("castle", (112, 104, 116)), ("monastery", (108, 90, 66)),
                       ("inquisition", (104, 62, 62)), ("necro", (70, 84, 90))):
        g.rng = np.random.default_rng(len(name) * 31)
        g.save(g.wall_block_for(base), "environments", f"wall_{name}.png")
    g.save(tree_wall(3), "environments", "wall_forest.png")


# ------------------------------------------------------------------ props
def props():
    E = "environments"
    bark = ramp((70, 54, 44))

    def dead_tree(c):
        c.capsule(v(0, 0, 0), v(1, 0, 34), 4.0, 2.0, bark)
        for a, b in ((v(1, 0, 20), v(13, 2, 36)), (v(0, 0, 27), v(-14, -1, 42)), (v(1, 0, 34), v(5, 0, 52)),
                     (v(13, 2, 36), v(17, 2, 48)), (v(-14, -1, 42), v(-13, 0, 52))):
            c.capsule(a, b, 1.6, 0.4, bark)
    g.save(g.prop(48, 72, dead_tree, ay=62), E, "dead_tree.png")

    def stump(c):
        c.capsule(v(0, 0, 1), v(0, 0, 8), 7.0, 5.5, bark)
        c.sphere(v(0, 0, 9), 4.4, ramp((140, 108, 70)))
        for x, y in ((-9, 3), (8, 5), (3, -8)):
            c.capsule(v(x * 0.5, y * 0.5, 2), v(x, y, 0.5), 2.2, 0.8, bark)
        for x, z in ((6, 3), (9, 1)):
            c.capsule(v(x, 6, 0), v(x, 6, z), 0.6, 0.6, m.BONE)
            c.sphere(v(x, 6, z + 1), 1.8, ramp((150, 60, 120), 0.6))
    g.save(g.prop(32, 28, stump, ay=20), E, "stump.png")

    def armor_stand(c):
        c.capsule(v(0, 0, 0), v(0, 0, 18), 1.4, 1.4, m.WOOD)
        c.capsule(v(0, 0, 18), v(0, 0, 28), 5.4, 6.0, a2.BLACKSTEEL)
        for sx in (-1, 1):
            c.sphere(v(7 * sx, 0, 28), 3.2, a2.BLACKSTEEL)
        c.capsule(v(0, 0, 34), v(0, 0, 37), 4.0, 3.6, a2.BLACKSTEEL)
        c.capsule(v(-2, 4, 35), v(2, 4, 35), 0.6, 0.6, m.CLOTH_K)
        c.capsule(v(-6, 0, 1), v(6, 0, 1), 1.4, 1.4, m.WOOD)
    g.save(g.prop(40, 52, armor_stand, ay=44), E, "armor_stand.png")

    def urn(c):
        c.capsule(v(0, 0, 4), v(0, 0, 11), 5.5, 6.5, ramp((96, 116, 112)))
        c.capsule(v(0, 0, 13), v(0, 0, 17), 3.2, 4.0, ramp((96, 116, 112)))
        c.capsule(v(-4, 0, 17.5), v(4, 0, 17.5), 1.2, 1.2, m.GOLD)
    g.save(g.prop(24, 32, urn, ay=25), E, "urn.png")

    def cage(c, full):
        g.box(c, -12, 12, -9, 9, 0, 3, m.DARKSTEEL)
        if full:
            c.capsule(v(0, 0, 5), v(0, 0, 16), 4.6, 3.8, m.CLOTH_B)
            c.sphere(v(0, 0.5, 21), 3.6, m.SKIN)
            c.sphere(v(0, -0.6, 22), 3.7, m.HAIR)
        for x in (-11, -5.5, 0, 5.5, 11):
            c.capsule(v(x, 8, 3), v(x, 8, 32), 0.8, 0.8, m.STEEL if full else m.DARKSTEEL)
        for y in (-8, 0):
            for x in (-11, 11):
                c.capsule(v(x, y, 3), v(x, y, 32), 0.8, 0.8, m.DARKSTEEL)
        g.box(c, -12, 12, -9, 9, 32, 35, m.DARKSTEEL)
    g.save(g.prop(48, 60, lambda c: cage(c, True), ay=46, facing=2), E, "cage.png")
    g.save(g.prop(48, 60, lambda c: cage(c, False), ay=46, facing=2), E, "cage_open.png")

    def relic_head(c):
        c.sphere(v(0, 0, 7), 6.0, m.STEEL)
        c.capsule(v(-3.6, 5.4, 7.6), v(3.6, 5.4, 7.6), 0.8, 0.8, m.CLOTH_K)
        c.capsule(v(0, 6, 11), v(0, 6, 3), 0.9, 0.9, m.GOLD)
        c.capsule(v(0, -2, 13), v(0, -7, 10), 2.2, 0.8, m.CLOTH_G)
    g.save(g.prop(24, 24, relic_head, ay=19), "religious", "paladin_head.png")

    def seal(c):
        g.box(c, -18, 18, -12, 12, 0, 5, ramp((60, 66, 80)))
        g.box(c, -12, 12, -5, 5, 5, 46, ramp((30, 24, 42), 1.5))
        pink = ramp((214, 52, 100), 0.3)
        for k in range(12):
            a0, a1 = k / 12 * 2 * math.pi, (k + 1) / 12 * 2 * math.pi
            c.capsule(v(math.cos(a0) * 7, 6, 27 + math.sin(a0) * 11), v(math.cos(a1) * 7, 6, 27 + math.sin(a1) * 11), 0.8, 0.8, pink)
        c.sphere(v(0, 6, 27), 2.6, pink)
        for x in (-15, 15):
            c.capsule(v(x, 6, 5), v(x * 0.7, 6, 30), 1.0, 1.0, m.DARKSTEEL)
    g.save(g.prop(64, 80, seal, ay=64), E, "seal.png")

    def pool(phase):
        im = Image.new("RGBA", (56, 30))
        d = ImageDraw.Draw(im)
        d.ellipse((3, 3, 52, 27), fill=(52, 74, 24, 235), outline=(24, 34, 12, 255))
        d.ellipse((10, 7, 44, 23), fill=(86, 120, 34, 235))
        r = random.Random(phase)
        for _ in range(7):
            x, y = r.randint(12, 42), r.randint(8, 20)
            d.ellipse((x, y, x + r.randint(2, 4), y + 2), fill=(172, 210, 70, 255))
        return im
    strip = Image.new("RGBA", (56 * 4, 30))
    for i in range(4):
        strip.paste(pool(i), (i * 56, 0))
    g.save(strip, E, "pool.png")

    def grate(c, lit):
        g.box(c, -13, 13, -13, 13, -1, 0, m.DARKSTEEL)
        for x in (-9, -3, 3, 9):
            c.capsule(v(x, -11, 0.5), v(x, 11, 0.5), 1.1, 1.1, ramp((230, 90, 30), 0.3) if lit else m.CLOTH_K)
        if lit:
            r = random.Random(5)
            for _ in range(46):
                h = r.uniform(0, 20)
                col = ramp((255, 220, 120) if h < 6 else ((244, 130, 40) if h < 13 else (170, 50, 30)), 0.25)
                c.sphere(v(r.uniform(-9, 9), r.uniform(-9, 9), 2 + h), max(0.8, 3.4 - h * 0.14), col)
    g.save(g.prop(56, 56, lambda c: grate(c, False), ay=36, facing=1), E, "grate_idle.png")
    g.save(g.prop(56, 56, lambda c: grate(c, True), ay=36, facing=1), E, "grate_up.png")


if __name__ == "__main__":
    environments()
    props()
    actors()
    print("act II art done")
