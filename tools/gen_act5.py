#!/usr/bin/env python3
"""Act V images. Also run by gen_art.py."""
import math
import random
import numpy as np
from PIL import Image

import gen_art as g
import gen_act3 as g3
import models as m
import models_act5 as a5
from models import v
from raster import Canvas, ramp


def actors():
    g.save(g.sheet(a5.hollow), "enemies", "hollow.png")
    g.save(g.sheet(a5.archon, scale=1.1), "enemies", "archon.png")
    g.save(g3.beast_sheet(a5.watcher), "enemies", "watcher.png")
    g.save(g3.beast_sheet(a5.regent, scale=1.25, fw=128, fh=128, ax=64, ay=110), "enemies", "regent.png")


def environments():
    looks = (("prison", (150, 148, 160), "warp"), ("labyrinth", (74, 52, 104), "warp"), ("thrones", (60, 48, 40), "inlay"),
             ("cube", (32, 26, 42), "lines"), ("heart", (24, 18, 32), "rings"))
    for name, base, kind in looks:
        strip = Image.new("RGBA", (64 * 4, 32))
        for i in range(4):
            g.rng = np.random.default_rng(900 + i + len(name) * 17)
            u, w, inside = g.iso_uv()
            tex = g.stone_tex(32, 64, base, 12, 8)
            if kind == "warp":
                band = (np.floor((u + 0.18 * np.sin(w * 6.3 + i)) * 3) + np.floor((w + 0.18 * np.sin(u * 6.3)) * 3)) % 2
                tex[band == 0] *= 0.55
            elif kind == "inlay":
                d = np.abs(u - 0.5) + np.abs(w - 0.5)
                tex[(d > 0.40) & (d < 0.45)] = (196, 154, 70)
                tex[(u < 0.04) | (w < 0.04)] *= 0.5
            elif kind == "lines":
                tex[(u < 0.05) | (w < 0.05)] = (130, 34, 78)
                if i == 0:
                    tex[np.abs(u - w) < 0.03] = (100, 30, 66)
            else:
                d = np.hypot(u - 0.5, w - 0.5)
                tex[(d > 0.30) & (d < 0.33)] = (150, 40, 92)
                tex[(d > 0.14) & (d < 0.16)] = (206, 168, 90) if i % 2 == 0 else (150, 40, 92)
            strip.paste(Image.fromarray(np.dstack([tex, inside * 255]).astype(np.uint8), "RGBA"), (i * 64, 0))
        g.save(strip, "environments", f"floor_{name}.png")
    for name, base in (("prison", (132, 128, 142)), ("labyrinth", (90, 66, 122)), ("thrones", (92, 74, 52)),
                       ("cube", (48, 38, 62)), ("heart", (38, 28, 48))):
        g.rng = np.random.default_rng(len(name) * 91 + 5)
        g.save(g.wall_block_for(base), "environments", f"wall_{name}.png")


def props():
    E = "environments"

    def throne(c, speaking):
        dark = ramp((46, 36, 60), 1.4)
        g.box(c, -13, 13, -10, 10, 0, 6, dark)
        g.box(c, -9, 9, -6, 7, 6, 16, dark)
        g.box(c, -10, 10, -9, -5, 6, 44, dark)
        for x in (-11, 11):
            c.capsule(v(x, -4, 16), v(x, 6, 16), 1.8, 1.8, m.GOLD)
            c.capsule(v(x, -7, 6), v(x, -7, 48), 1.2, 0.6, m.GOLD)
        eye = ramp((232, 52, 112), 0.3) if speaking else ramp((60, 52, 70))
        c.sphere(v(0, -4, 34), 3.6, eye)
        for k in range(7):
            a = (k - 3) * 0.4
            c.capsule(v(math.sin(a) * 5, -5, 34 + math.cos(a) * 5), v(math.sin(a) * 11, -5, 34 + math.cos(a) * 11), 0.8, 0.3, m.GOLD)
    g.save(g.prop(40, 64, lambda c: throne(c, True), ay=52, facing=2), E, "throne_speaking.png")
    g.save(g.prop(40, 64, lambda c: throne(c, False), ay=52, facing=2), E, "throne_silent.png")

    strip = Image.new("RGBA", (48 * 6, 72))
    for i in range(6):
        c = Canvas(48, 72, 24, 60, 1.0, 2)
        r = random.Random(3)
        for k in range(20):
            a = k / 20 * 2 * math.pi
            jit = 1 + 0.22 * math.sin(k * 3.1 + i)
            c.capsule(v(math.cos(a) * 14 * jit, 0, 26 + math.sin(a) * 23 * jit),
                      v(math.cos(a + 0.33) * 14, 0, 26 + math.sin(a + 0.33) * 23), 1.5, 1.0, ramp((200, 150, 255), 0.4))
        for k in range(30):
            x, z = r.uniform(-10, 10), r.uniform(8, 44)
            c.sphere(v(x, -1, z + math.sin(i + k) * 2), r.uniform(1, 3), ramp(((40, 20, 70), (90, 50, 140), (230, 220, 255))[k % 3 if k % 7 else 2], 0.3))
        strip.paste(c.image(), (i * 48, 0))
    g.save(strip, E, "rift.png")

    def thread(c):
        for k in range(14):
            a = k * 0.9
            c.capsule(v(math.cos(a) * 4, math.sin(a) * 4, 2 + k * 0.9), v(math.cos(a + 0.9) * 4, math.sin(a + 0.9) * 4, 3 + k * 0.9), 1.1, 1.1, ramp((255, 220, 120), 0.3))
    g.save(g.prop(24, 32, thread, ay=24), "religious", "thread.png")

    def mirror(c):
        c.capsule(v(0, 0, 0), v(0, 0, 4), 7, 5, m.DARKSTEEL)
        c.poly([v(-9, 0, 6), v(9, 0, 6), v(8, 0, 34), v(0, 0, 42), v(-8, 0, 34)], ramp((150, 170, 196), 1.2), shade=0.5)
        pts = [v(-9, 0, 6), v(9, 0, 6), v(8, 0, 34), v(0, 0, 42), v(-8, 0, 34)]
        for a, b in zip(pts, pts[1:] + pts[:1]):
            c.capsule(a, b, 1.3, 1.3, m.DARKSTEEL)
        c.capsule(v(-5, 1, 14), v(3, 1, 30), 0.5, 0.5, ramp((236, 244, 255), 0.2))
    g.save(g.prop(32, 56, mirror, ay=46), E, "mirror.png")

    def chains(c):
        g.box(c, -6, 6, -6, 6, 0, 8, m.DARKSTEEL)
        for k in range(9):
            z = 10 + k * 4
            c.capsule(v(-2 if k % 2 else 0, 0, z), v(2 if k % 2 else 0, 0, z + 3), 1.4, 1.4, m.STEEL)
    g.save(g.prop(24, 56, chains, ay=46), E, "chains.png")


if __name__ == "__main__":
    environments()
    props()
    actors()
    print("act V art done")
