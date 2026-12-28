"""Actors of the Black Aeon."""
import math
import models as m
import models_act4 as a4
from models import v
from raster import ramp

VOID = ramp((30, 22, 44), 1.6)
PALE = ramp((214, 208, 222), 1.0)
CHROME = ramp((150, 140, 172), 1.4)
PINK = ramp((232, 52, 112), 0.3)
GOLD = m.GOLD


def hollow(c, j):
    """A Pilgrim who accepted the certainty: your own shape, emptied."""
    grey = ramp((70, 66, 92), 1.3)
    m.limbs(c, j, grey, VOID, grey, grey, PALE, 1.02)
    m.torso(c, j, grey)
    m.skirt(c, j, VOID, 12, 6.6, PINK)
    h = j["head"]
    c.sphere(h, 4.7, PALE)
    c.sphere(h + v(0, -1.2, 1.2), 5.4, grey)
    c.capsule(h + v(-2.4, 4.6, 0.4), h + v(2.4, 4.6, 0.4), 0.7, 0.7, VOID)
    m.weapon(c, j, "sword")


def archon(c, j):
    """An apparition of rule: a mask, a ring and no feet."""
    for s in "lr":
        c.capsule(j[s + "sh"], j[s + "elb"], 2.2, 1.6, CHROME, 0.9)
        c.capsule(j[s + "elb"], j[s + "hand"], 1.6, 0.4, CHROME, 0.9)
    m.torso(c, j, CHROME, 0.95)
    for k in range(9):
        t = k / 8.0
        z = j["pelvis"][2] * (1 - t) + 6 * t
        c.capsule(v(-1, 0, z), v(1, 0, z), 4.6 * (1 - t) + 0.6, 4.6 * (1 - t) + 0.6, VOID, 0.92 - t * 0.4)
    h = j["head"]
    c.sphere(h, 4.6, PALE)
    for sx in (-1, 1):
        c.capsule(h + v(2.6 * sx, 4.2, 1.2), h + v(0.8 * sx, 4.6, 0.4), 0.6, 0.6, VOID)
    for k in range(20):
        a = k / 20 * 2 * math.pi
        c.sphere(h + v(math.cos(a) * 9, -3, 2 + math.sin(a) * 9), 1.1, GOLD)


def watcher(c, anim, i):
    t = i / 8.0 * 2 * math.pi
    z, lunge, lid = 27 + math.sin(t if anim == "walk" else i * 1.4) * 2, 0.0, 0.0
    if anim in ("block", "dodge"):
        lunge = -4 if anim == "block" else [4, 9, 7, 2][i]
    elif anim == "attack":
        lunge = m.atk([-3, -5, 4, 10, 5, 1])[i]
    elif anim == "cast":
        lid = m.cst([1, 2.5, 4, 1])[i]
    elif anim == "hit":
        lunge = [-5, -3, -1][i]
    elif anim == "death":
        z = max(7, 27 * (1 - (i + 1) / 8.0))
    at = v(0, lunge, z)
    c.sphere(at, 9, PALE)
    c.sphere(at + v(0, 7, 0), 4.2 + lid * 0.4, PINK)
    c.sphere(at + v(0, 10.4, 0), 2.0, VOID)
    for k in range(6):
        a = k / 6 * 2 * math.pi + (t * 0.3)
        d = v(math.cos(a), -0.3, math.sin(a))
        c.capsule(at + d * 8, at + d * (16 + lid * 2), 1.8, 0.3, VOID)


def regent(c, anim, i):
    """The Regent of the Black Cube: a throne that wears the one seated in it."""
    t = i / 8.0 * 2 * math.pi
    lift, lunge, spread, fall = math.sin(t if anim in ("walk", "idle") else i) * 1.5, 0.0, 0.0, 0.0
    if anim in ("block", "dodge"):
        lunge = -4 if anim == "block" else [4, 9, 7, 2][i]
    elif anim == "attack":
        lunge, spread = m.atk([-3, -4, 3, 10, 5, 1])[i], m.atk([2, 6, 10, 13, 6, 2])[i]
    elif anim == "cast":
        spread = m.cst([4, 11, 15, 6])[i]
    elif anim == "hit":
        lunge = [-5, -3, -1][i]
    elif anim == "death":
        fall = (i + 1) / 8.0
        lift -= 26 * fall
    z = 34 + lift

    def cube(cx, cy, cz, s, mat=VOID, edge=PINK):
        def p(x, y, zz):
            a = 0.7
            return v(cx + x * math.cos(a) - y * math.sin(a), cy + x * math.sin(a) + y * math.cos(a), cz + zz)
        for face, sh in (([(-s, s, -s), (s, s, -s), (s, s, s), (-s, s, s)], 0.45), ([(s, -s, -s), (s, s, -s), (s, s, s), (s, -s, s)], -0.1),
                         ([(-s, -s, -s), (-s, s, -s), (-s, s, s), (-s, -s, s)], 0.15), ([(-s, -s, s), (s, -s, s), (s, s, s), (-s, s, s)], 0.8)):
            c.poly([p(*q) for q in face], mat, shade=sh)
        for a1, a2 in (((-s, s, s), (s, s, s)), ((s, s, s), (s, -s, s)), ((s, s, -s), (s, s, s)), ((-s, s, -s), (-s, s, s))):
            c.capsule(p(*a1), p(*a2), 0.7, 0.7, edge)

    cube(0, -21, z + 10, 11)
    robe = ramp((44, 30, 66), 1.5)
    for k in range(10):
        q = k / 9.0
        cz = (z - 4) * (1 - q) + 3 * q
        r = 5 + 9 * q
        c.capsule(v(-3, 0, cz), v(3, 0, cz), r, r, robe)
    c.capsule(v(0, 0, z - 8), v(0, 1, z + 4), 6.0, 7.0, robe)
    head = v(0, 4 + lunge * 0.5, z + 14)
    c.sphere(head, 4.8, PALE)
    for sx in (-1, 1):
        c.sphere(head + v(1.8 * sx, 4.2, 0.4), 1.0, PINK)
    for k in range(7):
        a = (k - 3) * 0.42
        c.capsule(head + v(math.sin(a) * 6, -1, math.cos(a) * 6), head + v(math.sin(a) * 14, -2, math.cos(a) * 14), 1.4, 0.3, GOLD)
    for sx in (-1, 1):
        for k, (reach, height) in enumerate(((16, 8), (13, -8))):
            a = v(7 * sx, 0, z + 2)
            b = v((reach + spread) * sx, 5 + lunge * 0.6, z + height)
            d = v((reach + 2 + spread) * sx, 13 + lunge, z + height - 6 + k * 4)
            c.capsule(a, b, 2.4, 1.8, robe)
            c.capsule(b, d, 1.8, 1.2, PALE)
    for k in range(3):
        a = k * 2.09 + t * 0.5
        cube(math.cos(a) * (24 + spread), math.sin(a) * (14 + spread * 0.5), z - 6 + k * 9, 2.6)
