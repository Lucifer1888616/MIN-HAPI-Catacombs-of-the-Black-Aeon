#!/usr/bin/env python3
"""Act IV images. Also run by gen_art.py."""
import math
import random
import numpy as np
from PIL import Image, ImageDraw

import gen_art as g
import gen_act2 as g2
import gen_act3 as g3
import models as m
import models_act3 as a3
import models_act4 as a4
from models import v
from raster import Canvas, ramp


def actors():
    g.save(g.sheet(a4.hatchling, hunch=0.5, scale=0.85, style="claw"), "enemies", "hatchling.png")
    g.save(g.sheet(a4.brood_guard, hunch=0.2), "enemies", "brood_guard.png")
    g.save(g.sheet(a4.martian_priest), "enemies", "martian_priest.png")
    g.save(g.sheet(a4.automaton), "enemies", "automaton.png")
    g.save(g3.beast_sheet(a4.gear_drone), "enemies", "gear_drone.png")
    big = dict(fw=128, fh=128, ax=64, ay=108)
    g.save(g.sheet(a4.abomination, scale=1.4, hunch=0.2, **big, style="claw"), "enemies", "abomination.png")
    g.save(g.sheet(a4.seth_khar, scale=1.5, hunch=0.15, **big), "enemies", "sethkhar.png")
    g.save(g.sheet(a4.hierophant_mars, scale=1.5, **big), "enemies", "hierophant.png")
    g.save(g3.beast_sheet(a4.machine_god, scale=1.25, **big), "enemies", "machine_god.png")
    g.save(g.sheet(a4.guardian, scale=1.45, hunch=0.2, **big), "enemies", "guardian.png")


def environments():
    looks = (("vault", (74, 92, 66), "cavern"), ("fortress", (100, 72, 62), "checker"), ("reliquary", (150, 80, 56), "cobble"),
             ("machine", (80, 78, 90), "plates"), ("lab", (168, 182, 190), "panel"))
    for name, base, kind in looks:
        strip = Image.new("RGBA", (64 * 4, 32))
        for i in range(4):
            seed = 700 + i + len(name) * 13
            if kind in ("checker", "cobble"):
                tile = g2.tinted_floor(base, seed, kind)
            else:
                g.rng = np.random.default_rng(seed)
                random.seed(seed)
                u, w, inside = g.iso_uv()
                tex = g.stone_tex(32, 64, base, 34 if kind == "cavern" else 10, 8)
                if kind == "cavern":  # wet, veined, organic
                    for _ in range(5):
                        x, y = random.randint(8, 54), random.randint(4, 26)
                        for _ in range(random.randint(6, 16)):
                            tex[y % 32, x % 64] = (120, 66, 74)
                            x += random.choice((-1, 1))
                            y += random.choice((0, 1, -1))
                else:
                    gap = (u < 0.05) | (w < 0.05) | (u > 0.95) | (w > 0.95)
                    tex[gap] *= 0.55
                    if kind == "plates":
                        for cu, cw in ((0.15, 0.15), (0.85, 0.15), (0.15, 0.85), (0.85, 0.85)):
                            tex[np.hypot(u - cu, w - cw) < 0.05] = (188, 146, 74)
                        if i == 0:
                            tex[np.abs(u - 0.5) < 0.04] = (188, 146, 74)
                    elif i % 2 == 0:
                        tex[np.abs(w - 0.5) < 0.025] = (86, 196, 188)
                tile = Image.fromarray(np.dstack([tex, inside * 255]).astype(np.uint8), "RGBA")
            strip.paste(tile, (i * 64, 0))
        g.save(strip, "environments", f"floor_{name}.png")
    for name, base in (("vault", (80, 98, 72)), ("fortress", (112, 80, 70)), ("reliquary", (162, 90, 64)),
                       ("machine", (92, 90, 104)), ("lab", (150, 166, 178))):
        g.rng = np.random.default_rng(len(name) * 71 + 3)
        g.save(g.wall_block_for(base), "environments", f"wall_{name}.png")


def props():
    E = "environments"

    def eggs(c):
        r = random.Random(4)
        shell = ramp((150, 168, 112), 1.1)
        for x, y, s in ((-6, 0, 6), (5, -2, 7), (1, 6, 4.5), (-2, -7, 4)):
            c.capsule(v(x, y, s * 0.8), v(x, y, s * 1.6), s, s * 0.6, shell)
            for _ in range(5):
                c.sphere(v(x + r.uniform(-3, 3), y + s * 0.8, r.uniform(2, s * 1.6)), 0.8, ramp((96, 104, 60)))
    g.save(g.prop(40, 40, eggs, ay=30), E, "eggs.png")

    def vat(c, full):
        c.capsule(v(0, 0, 2), v(0, 0, 6), 11, 10, a4.IRON)
        if full:
            c.capsule(v(0, 0, 10), v(0, 0, 32), 8.6, 8.6, ramp((70, 190, 130), 0.5))
            c.capsule(v(0, 6, 14), v(0, 6, 24), 2.6, 3.2, ramp((200, 255, 220), 0.3))
            c.sphere(v(0, 6, 28), 2.6, ramp((200, 255, 220), 0.3))
        else:
            c.capsule(v(0, 0, 8), v(0, 0, 11), 8.6, 8.0, ramp((40, 60, 52)))
        for x in (-9, 9):
            c.capsule(v(x, 3, 6), v(x, 3, 36), 1.0, 1.0, a4.BRASS)
        c.capsule(v(0, 0, 36), v(0, 0, 40), 10, 7, a4.IRON)
    g.save(g.prop(40, 56, lambda c: vat(c, True), ay=46), E, "vat.png")
    g.save(g.prop(40, 56, lambda c: vat(c, False), ay=46), E, "vat_open.png")

    def obelisk(c):
        g.box(c, -8, 8, -8, 8, 0, 5, ramp((120, 66, 48)))
        c.capsule(v(0, 0, 5), v(0, 0, 44), 6.0, 2.4, ramp((160, 78, 52), 1.2))
        for z in (16, 24, 32):
            c.sphere(v(0, 5, z), 1.4, a4.BRASS)
        c.sphere(v(0, 0, 48), 3.0, a4.BRASS)
    g.save(g.prop(32, 64, obelisk, ay=54), E, "obelisk.png")

    def gearstack(c):
        g.box(c, -9, 9, -9, 9, 0, 4, a4.IRON)
        c.capsule(v(0, 0, 4), v(0, 0, 40), 3.6, 3.6, a4.IRON)
        a4.gear(c, v(0, 4, 18), 8, a4.BRASS, 0.2, 9)
        a4.gear(c, v(2, 3, 33), 5.5, a4.BRASS, 0.5, 8, 1.0)
    g.save(g.prop(32, 56, gearstack, ay=46), E, "gearstack.png")

    def pylon(c, lit):
        g.box(c, -9, 9, -9, 9, 0, 6, a4.IRON)
        c.capsule(v(0, 0, 6), v(0, 0, 26), 4.0, 2.6, a4.IRON)
        for z in (12, 18):
            a4.gear(c, v(0, 2, z), 5, a4.BRASS, z, 8, 0.8)
        c.sphere(v(0, 0, 33), 6.0, a4.CORE if lit else ramp((52, 44, 60)))
    g.save(g.prop(32, 56, lambda c: pylon(c, True), ay=46), E, "pylon_on.png")
    g.save(g.prop(32, 56, lambda c: pylon(c, False), ay=46), E, "pylon_off.png")

    def tank(c):
        g.box(c, -12, 12, -7, 7, 0, 12, ramp((180, 190, 200)))
        c.capsule(v(-8, 0, 17), v(8, 0, 17), 5.5, 5.5, ramp((120, 220, 214), 0.5))
        for x in (-10, 10):
            c.sphere(v(x, 0, 17), 6.0, a4.IRON)
        c.sphere(v(0, 7.4, 7), 1.4, a4.CORE)
    g.save(g.prop(40, 40, tank, ay=30), E, "tank.png")


if __name__ == "__main__":
    environments()
    props()
    actors()
    print("act IV art done")
