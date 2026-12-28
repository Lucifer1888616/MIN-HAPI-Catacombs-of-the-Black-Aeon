#!/usr/bin/env python3
"""Act III images. Also run by gen_art.py."""
import math
import random
import numpy as np
from PIL import Image, ImageDraw

import gen_art as g
import gen_act2 as g2
import models as m
import models_act2 as a2
import models_act3 as a3
from models import v
from raster import Canvas, ramp


def beast_sheet(fn, scale=1.0, fw=g.FW, fh=g.FH, ax=g.AX, ay=g.AY):
    out = Image.new("RGBA", (fw * m.FRAMES, fh * 8))
    for d in range(8):
        for col, anim, i in g.frames():
            c = Canvas(fw, fh, ax, ay, scale, d)
            fn(c, anim, i)
            out.paste(c.image(), (col * fw, d * fh))
    return out


def actors():
    g.save(g.sheet(a3.frost_revenant), "enemies", "frost_revenant.png")
    g.save(g.sheet(a3.sentinel), "enemies", "sentinel.png")
    g.save(g.sheet(a3.mantid, hunch=0.45), "enemies", "mantid.png")
    g.save(beast_sheet(a3.parasite), "enemies", "parasite.png")
    g.save(beast_sheet(a3.cube_guard), "enemies", "cube_guard.png")
    old = a2.FUR
    a2.FUR = ramp((206, 216, 232))
    g.save(beast_sheet(a2.wolf), "enemies", "rime_wolf.png")
    a2.FUR = old
    big = dict(fw=128, fh=128, ax=64, ay=108)
    g.save(g.sheet(a3.malachar, scale=1.55, **big), "enemies", "malachar.png")
    g.save(beast_sheet(a3.serpent, scale=1.5, **big), "enemies", "serpent.png")
    g.save(g.sheet(a3.scholar_king), "characters", "npc_sean.png")
    g.save(g.sheet(a3.architect, scale=1.12), "characters", "npc_architect.png")


def environments():
    for name, base, kind in (("snow", (188, 198, 214), "snow"), ("citadel", (128, 138, 156), "checker"),
                             ("temple", (62, 108, 90), "cobble"), ("observatory", (44, 48, 86), "stars"),
                             ("agartha", (70, 62, 92), "cavern")):
        strip = Image.new("RGBA", (64 * 4, 32))
        for i in range(4):
            seed = 300 + i + len(name) * 7
            if kind in ("checker", "cobble"):
                tile = g2.tinted_floor(base, seed, kind)
            else:
                g.rng = np.random.default_rng(seed)
                random.seed(seed)
                u, w, inside = g.iso_uv()
                tex = g.stone_tex(32, 64, base, 30 if kind != "snow" else 16, 10)
                if kind == "stars":
                    ring = np.hypot(u - 0.5, w - 0.5)
                    tex[(ring > 0.36) & (ring < 0.39)] = (130, 110, 70)
                    for _ in range(5):
                        x, y = random.randint(10, 54), random.randint(5, 26)
                        tex[y, x] = random.choice(((230, 240, 255), (255, 214, 120), (150, 220, 255)))
                elif kind == "cavern":
                    for _ in range(14):
                        x, y = random.randint(6, 58), random.randint(3, 28)
                        tex[y, x:x + 2] = random.choice(((150, 120, 210), (90, 200, 200), (50, 40, 66)))
                else:
                    for _ in range(18):
                        x, y = random.randint(4, 60), random.randint(2, 29)
                        tex[y, x] = random.choice(((236, 244, 255), (150, 168, 196)))
                tile = Image.fromarray(np.dstack([tex, inside * 255]).astype(np.uint8), "RGBA")
            strip.paste(tile, (i * 64, 0))
        g.save(strip, "environments", f"floor_{name}.png")
    for name, base in (("citadel", (146, 156, 176)), ("temple", (70, 124, 104)), ("observatory", (60, 62, 104)), ("agartha", (86, 72, 108))):
        g.rng = np.random.default_rng(len(name) * 47)
        g.save(g.wall_block_for(base), "environments", f"wall_{name}.png")
    g.save(snow_wall(), "environments", "wall_snow.png")


def snow_wall():
    """A snow-laden crag with a pine against it."""
    r = random.Random(9)
    c = Canvas(64, 96, 32, 80, 1.0, 2)
    rock, snow = ramp((110, 122, 150)), ramp((224, 232, 246), 0.8)
    for k in range(14):
        x, y = r.uniform(-14, 14), r.uniform(-9, 9)
        h = r.uniform(12, 38)
        c.capsule(v(x, y, 0), v(x * 0.6, y * 0.6, h), r.uniform(7, 10), r.uniform(2, 5), rock)
        c.sphere(v(x * 0.6, y * 0.6, h + 1), r.uniform(3, 5), snow)
    for k in range(5):
        z = 26 + k * 8
        reach = 17 - k * 3
        for ang in range(0, 360, 60):
            a = math.radians(ang + k * 25)
            end = v(math.cos(a) * reach, math.sin(a) * reach, z - 5)
            c.capsule(v(0, 0, z + 2), end, 3.4, 0.8, ramp((44, 76, 80)))
            c.sphere(end * 0.6 + v(0, 0, z * 0.4 + 2), 1.8, snow)
    return c.image()


def props():
    E = "environments"
    ice = ramp((150, 208, 236), 0.7)

    def crystal(c, mat):
        for x, y, h, rad in ((0, 0, 30, 4.4), (-7, 2, 18, 3.2), (7, -1, 22, 3.4), (3, 6, 11, 2.4), (-4, -5, 14, 2.6)):
            c.capsule(v(x, y, 0), v(x * 1.35, y * 1.35, h), rad, 0.4, mat)
    g.save(g.prop(40, 48, lambda c: crystal(c, ice), ay=40), E, "ice_crystal.png")
    g.save(g.prop(40, 48, lambda c: crystal(c, ramp((176, 120, 232), 0.6)), ay=40), E, "agartha_crystal.png")

    def lens(c, col):
        c.capsule(v(0, 0, 0), v(0, 0, 3), 9, 7, a3.BRONZE)
        c.capsule(v(0, 0, 3), v(0, 0, 20), 1.8, 1.4, a3.BRONZE)
        for k in range(14):
            a0, a1 = k / 14 * 2 * math.pi, (k + 1) / 14 * 2 * math.pi
            c.capsule(v(math.cos(a0) * 8, 0, 29 + math.sin(a0) * 9), v(math.cos(a1) * 8, 0, 29 + math.sin(a1) * 9), 1.1, 1.1, m.GOLD)
        c.sphere(v(0, 0, 29), 5.6, col)
    for name, col in (("emerald", ramp((60, 220, 140), 0.5)), ("gold", ramp((244, 196, 70), 0.5)), ("violet", ramp((176, 110, 240), 0.5))):
        g.save(g.prop(28, 48, lambda c: lens(c, col), ay=42), E, f"lens_{name}.png")

    def stele(c):
        g.box(c, -10, 10, -3, 3, 0, 30, ramp((88, 92, 130)))
        for z, mat in ((23, ramp((60, 220, 140), 0.4)), (15, ramp((244, 196, 70), 0.4)), (7, ramp((176, 110, 240), 0.4))):
            for x in (-4, 0, 4):
                c.sphere(v(x, 3.6, z), 1.0, mat if x == 0 else m.GOLD)
        c.capsule(v(-8, 0, 32), v(8, 0, 32), 2.0, 2.0, m.GOLD)
    g.save(g.prop(32, 48, stele, ay=40), E, "stele.png")

    def sun_stone(c):
        c.sphere(v(0, 0, 7), 5.0, ramp((80, 236, 150), 0.5))
        for k in range(8):
            a = k / 8 * 2 * math.pi
            c.capsule(v(math.cos(a) * 6, 0, 7 + math.sin(a) * 6), v(math.cos(a) * 9, 0, 7 + math.sin(a) * 9), 1.0, 0.3, m.GOLD)
    g.save(g.prop(24, 24, sun_stone, ay=19), "religious", "sun_stone.png")

    frost = Image.new("RGBA", (56, 30))
    d = ImageDraw.Draw(frost)
    d.ellipse((4, 4, 51, 26), fill=(176, 214, 244, 150), outline=(226, 242, 255, 230))
    r = random.Random(3)
    for _ in range(16):
        x, y = r.randint(10, 44), r.randint(7, 22)
        d.line((x - 3, y, x + 3, y), fill=(240, 250, 255, 230))
        d.line((x, y - 2, x, y + 2), fill=(240, 250, 255, 230))
    g.save(frost, E, "frost.png")


if __name__ == "__main__":
    environments()
    props()
    actors()
    print("act III art done")
