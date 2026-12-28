"""Actors of the Dominion Beneath."""
import math
import models as m
import models_act3 as a3
from models import v
from raster import ramp

HIDE = ramp((96, 126, 62), 1.2)
HIDE_D = ramp((66, 84, 60), 1.2)
BELLY = ramp((158, 152, 94))
MARS = ramp((164, 62, 40), 1.1)
IRON = ramp((98, 96, 108), 1.35)
BRASS = ramp((188, 140, 66), 1.25)
FLESH = ramp((166, 146, 150), 1.1)
BRUISE = ramp((120, 92, 122), 1.1)
CORE = ramp((255, 84, 120), 0.3)
TEAL = ramp((110, 230, 214), 0.4)


def reptile_head(c, j, r=4.4, mat=HIDE, crest=m.CLOTH_R, size=1.0):
    h = j["head"]
    c.sphere(h, r * size, mat)
    c.capsule(h + v(0, 2 * size, -0.6), h + v(0, 8.5 * size, -1.8), 3.0 * size, 1.8 * size, mat)
    for sx in (-1, 1):
        c.sphere(h + v(2.6 * sx * size, 3.4 * size, 1.4), 1.0 * size, m.EYE)
    for k in range(4):
        c.capsule(h + v(0, -1 - k * 1.3, (4 - k * 1.4) * size), h + v(0, -3 - k * 1.3, (7 - k * 1.6) * size), 1.0 * size, 0.3, crest)


def tail(c, j, mat, w=1.0):
    pts = [j["pelvis"] + v(0, -3, -1), j["pelvis"] + v(0, -10, -8), j["pelvis"] + v(3, -16, -17), j["pelvis"] + v(7, -19, -21)]
    for k, (a, b) in enumerate(zip(pts, pts[1:])):
        c.capsule(a, b, (3.2 - k * 0.9) * w, (2.3 - k * 0.8) * w, mat)


def hatchling(c, j):
    tail(c, j, HIDE, 0.8)
    m.limbs(c, j, HIDE, HIDE, HIDE, HIDE, HIDE, 0.78)
    m.torso(c, j, HIDE, 0.75)
    c.capsule(j["chest"] + v(0, 3, 2), j["pelvis"] + v(0, 3, 1), 2.4, 2.0, BELLY)
    reptile_head(c, j, 4.8, HIDE, BELLY)


def brood_guard(c, j):
    tail(c, j, HIDE_D, 1.3)
    m.limbs(c, j, HIDE_D, IRON, HIDE_D, IRON, HIDE_D, 1.35)
    m.torso(c, j, IRON, 1.32)
    for s in "lr":
        c.sphere(j[s + "sh"] + v(0, 0, 1.5), 5.2, IRON)
        c.capsule(j[s + "sh"] + v(0, 0, 5), j[s + "sh"] + v(4 if s == "r" else -4, 0, 9), 1.4, 0.3, m.BONE)
    reptile_head(c, j, 4.6, HIDE_D, IRON)
    m.weapon(c, j, "mace")


def martian_priest(c, j):
    tail(c, j, HIDE, 0.9)
    m.limbs(c, j, MARS, m.CLOTH_K, MARS, MARS, HIDE, 1.0)
    m.torso(c, j, MARS)
    m.skirt(c, j, MARS, 3.0, 8.4, BRASS)
    c.capsule(j["neck"] + v(0, 4, -2), j["pelvis"] + v(0, 6, -14), 2.0, 2.0, BRASS)
    reptile_head(c, j, 4.3, HIDE, BRASS)
    m.weapon(c, j, "staff")


def automaton(c, j):
    """A servant of the machine: brass ribs, iron limbs, one lamp for a face."""
    for s in "lr":
        for a, b in (("hip", "knee"), ("knee", "foot"), ("sh", "elb"), ("elb", "hand")):
            c.capsule(j[s + a], j[s + b], 1.8, 1.6, IRON)
            c.sphere(j[s + b], 2.3, BRASS)
    c.capsule(j["pelvis"], j["neck"], 2.0, 2.0, IRON)
    for k in range(3):
        mid = j["chest"] + v(0, 0, 3 - k * 3.4)
        c.capsule(mid + v(-5 + k, 0, 0), mid + v(5 - k, 0, 0), 1.7, 1.7, BRASS)
    c.sphere(j["chest"] + v(0, 3, 0), 2.4, CORE)
    h = j["head"]
    c.capsule(h + v(0, 0, -2), h + v(0, 0, 3), 4.2, 3.6, BRASS)
    c.sphere(h + v(0, 3.8, 0.4), 1.8, CORE)
    for s in "lr":
        hand = j[s + "hand"]
        c.capsule(hand, hand + v(0, 6, 4), 1.6, 0.3, m.STEEL)


def gear(c, centre, radius, mat, phase=0.0, teeth=10, thick=1.2):
    pts = [centre + v(math.cos(a) * radius, 0, math.sin(a) * radius) for a in [phase + k / 24 * 2 * math.pi for k in range(25)]]
    for p, q in zip(pts, pts[1:]):
        c.capsule(p, q, thick, thick, mat)
    for k in range(teeth):
        a = phase + k / teeth * 2 * math.pi
        d = v(math.cos(a), 0, math.sin(a))
        c.capsule(centre + d * radius, centre + d * (radius + 2.6), thick, thick * 0.7, mat)


def gear_drone(c, anim, i):
    t = i / 8.0 * 2 * math.pi
    z, lunge, spin = 24 + math.sin(t if anim == "walk" else i * 1.5) * 1.5, 0.0, i * 0.35
    if anim in ("block", "dodge"):
        lunge = -4 if anim == "block" else [4, 9, 7, 2][i]
    elif anim == "attack":
        lunge = m.atk([-3, -5, 4, 11, 5, 1])[i]
    elif anim == "hit":
        lunge = [-5, -3, -1][i]
    elif anim == "death":
        z = max(6, 24 * (1 - (i + 1) / 8.0))
    centre = v(0, lunge, z)
    gear(c, centre, 9, BRASS, spin)
    c.sphere(centre, 5.0, IRON)
    c.sphere(centre + v(0, 5, 0), 2.2, CORE)
    for sx in (-1, 1):
        c.capsule(centre + v(4 * sx, 0, -3), centre + v(9 * sx, 4, -10), 1.1, 0.3, m.STEEL)


# ---------------------------------------------------------------- bosses
def abomination(c, j):
    """A crude imitation grown in the vats: seven limbs, none of them matching."""
    for s in "lr":
        c.capsule(j[s + "hip"], j[s + "knee"], 4.6, 3.6, BRUISE)
        c.capsule(j[s + "knee"], j[s + "foot"], 3.6, 2.8, FLESH)
    c.capsule(j["pelvis"], j["chest"], 6.5, 9.0, FLESH)
    c.sphere(j["chest"] + v(3, -2, 2), 7.0, BRUISE)
    swing = (j["rhand"] - v(9, 1.5, 20))
    limbs = [((-7, 0, 38), (-17, 2, 46), (-20, 8, 58)), ((-8, 0, 34), (-19, 3, 30), (-23, 10, 20)),
             ((-6, -2, 30), (-14, 4, 20), (-12, 12, 8)), ((7, 0, 38), (18, -2, 40), (26, 4, 48)),
             ((8, 0, 34), (17, 4, 26), (20, 12, 22)), ((5, -4, 40), (10, -12, 50), (6, -8, 62)),
             ((2, 5, 32), (6, 14, 28), (3, 19, 36))]
    for k, (a, b, d) in enumerate(limbs):
        move = swing * (0.7 if k % 2 == 0 else 0.35)
        a, b, d = v(*a), v(*b) + move * 0.5, v(*d) + move
        mat = (FLESH, BRUISE, HIDE)[k % 3]
        c.capsule(a, b, 3.2, 2.4, mat)
        c.capsule(b, d, 2.4, 1.7, mat)
        for f in (-1, 0, 1):
            c.capsule(d, d + v(f * 2, 4, -2), 1.0, 0.3, m.BONE)
    h = j["head"] + v(-1, 2, -1)
    c.sphere(h, 5.0, FLESH)
    for off in ((-2.4, 4, 1), (2.2, 4.4, -1), (0.4, 4.6, 2.6)):
        c.sphere(h + v(*off), 1.1, CORE)
    c.capsule(h + v(-2, 4, -2.6), h + v(2, 4, -3.4), 1.0, 1.0, m.CLOTH_K)


def seth_khar(c, j):
    tail(c, j, HIDE, 1.5)
    m.limbs(c, j, HIDE, m.CLOTH_K, HIDE, IRON, HIDE, 1.35)
    m.torso(c, j, IRON, 1.3)
    m.skirt(c, j, MARS, 15, 8.0, BRASS)
    c.poly([j["lsh"] + v(0, -5, 2), j["rsh"] + v(0, -5, 2), j["pelvis"] + v(11, -11, -18), j["pelvis"] + v(-11, -11, -18)], ramp((92, 30, 28)), shade=0.2)
    for s in "lr":
        c.sphere(j[s + "sh"] + v(0, 0, 1.5), 5.4, BRASS)
    reptile_head(c, j, 4.8, HIDE, MARS, 1.12)
    d, h = j["wdir"], j["rhand"]
    c.capsule(h - d * 16, h + d * 22, 1.3, 1.3, m.DARKSTEEL)
    c.poly([h + d * 20, h + d * 22 + v(0, 7, 0), h + d * 36, h + d * 30 + v(0, -2, 0)], m.STEEL, bias=1.0)
    c.sphere(h + d * 21, 2.2, BRASS)


def hierophant_mars(c, j):
    tail(c, j, HIDE_D, 1.2)
    m.limbs(c, j, MARS, m.CLOTH_K, MARS, MARS, HIDE_D, 1.2)
    m.torso(c, j, MARS, 1.2)
    m.skirt(c, j, MARS, 2.0, 11.5, BRASS)
    for dx in (-3.6, 3.6):
        c.capsule(j["neck"] + v(dx, 4, -2), j["pelvis"] + v(dx, 6.4, -16), 1.8, 1.8, BRASS)
    reptile_head(c, j, 4.4, HIDE_D, BRASS)
    h = j["head"]
    c.poly([h + v(-6, -1, 3), h + v(6, -1, 3), h + v(7, -2, 15), h + v(0, -2, 11), h + v(-7, -2, 15)], BRASS)
    c.sphere(h + v(0, -1, 10), 2.0, CORE)
    d, hand = j["wdir"], j["rhand"]
    c.capsule(hand - d * 16, hand + d * 24, 1.2, 1.2, BRASS)
    top = hand + d * 27
    gear(c, top, 4.5, BRASS, 0, 7, 0.9)
    c.sphere(top, 2.4, MARS)


def machine_god(c, anim, i):
    """A cathedral organ of iron around one black core. It does not walk; it arrives."""
    t = i / 8.0 * 2 * math.pi
    lift, lunge, spread, fall = math.sin(t if anim in ("walk", "idle") else i) * 1.2, 0.0, 0.0, 0.0
    if anim in ("block", "dodge"):
        lunge = -4 if anim == "block" else [4, 9, 7, 2][i]
    elif anim == "attack":
        lunge, spread = m.atk([-3, -4, 3, 9, 5, 1])[i], m.atk([2, 6, 11, 12, 6, 2])[i]
    elif anim == "cast":
        spread = m.cst([3, 9, 13, 5])[i]
    elif anim == "hit":
        lunge = [-4, -2.5, -1][i]
    elif anim == "death":
        fall = (i + 1) / 8.0
        lift -= 22 * fall
    z = 30 + lift
    for x, h in ((-20, 22), (-13, 34), (13, 34), (20, 22)):  # organ pipes
        c.capsule(v(x, -8, 4), v(x, -8, z + h - 18), 3.0, 3.0, IRON)
        c.sphere(v(x, -8, z + h - 18), 3.2, BRASS)
    gear(c, v(0, -6, z + 6), 19, BRASS, i * 0.2, 14, 1.6)
    gear(c, v(0, -3, z + 6), 12, IRON, -i * 0.3, 10, 1.4)
    s = 7.5
    for face, sh in (([(-s, s, -s), (s, s, -s), (s, s, s), (-s, s, s)], 0.45), ([(s, -s, -s), (s, s, -s), (s, s, s), (s, -s, s)], -0.1),
                     ([(-s, -s, s), (s, -s, s), (s, s, s), (-s, s, s)], 0.8)):
        c.poly([v(p[0], p[1] + lunge, p[2] + z + 4) for p in face], ramp((30, 20, 42), 1.5), shade=sh)
    c.sphere(v(0, s + 2 + lunge, z + 4), 3.4, CORE)
    for sx in (-1, 1):
        for k, (reach, height) in enumerate(((15, 14), (19, -4))):
            a = v(8 * sx, -2, z + height * 0.4)
            b = v((reach + spread) * sx, 4 + lunge * 0.5, z + height)
            d = v((reach + 4 + spread) * sx, 12 + lunge, z + height - 14 + k * 6)
            c.capsule(a, b, 2.6, 2.0, IRON)
            c.capsule(b, d, 2.0, 1.4, BRASS)
            c.sphere(b, 3.0, BRASS)
            c.capsule(d, d + v(2 * sx, 5, -3), 1.2, 0.2, m.STEEL)
    c.capsule(v(0, 0, 2), v(0, -2, z - 12), 9.0, 4.0, IRON)
    gear(c, v(0, 7, 8), 7, IRON, i * 0.4, 8, 1.3)


def guardian(c, j):
    plate = ramp((214, 220, 232), 1.2)
    joint = ramp((70, 82, 104), 1.2)
    for s in "lr":
        c.capsule(j[s + "hip"], j[s + "knee"], 3.6, 2.6, plate)
        c.capsule(j[s + "knee"], j[s + "foot"], 2.6, 1.6, joint)
        c.capsule(j[s + "sh"], j[s + "elb"], 3.2, 2.4, plate)
        c.capsule(j[s + "elb"], j[s + "hand"], 2.4, 2.0, joint)
        sx = 1 if s == "r" else -1
        hand = j[s + "hand"]
        c.poly([hand + v(0, 0, 2), hand + v(5 * sx, 9, 14), hand + v(2 * sx, 14, 8), hand + v(0, 5, -2)], TEAL, bias=1.0)
        root = j["chest"] + v(3 * sx, -5, 4)
        c.capsule(root, root + v(14 * sx, -8, 16), 1.8, 0.4, TEAL)
        c.capsule(root, root + v(17 * sx, -8, 4), 1.6, 0.4, TEAL)
    c.capsule(j["pelvis"] + v(0, -10, -6), j["pelvis"], 5.6, 4.0, plate)
    c.capsule(j["pelvis"], j["chest"], 3.6, 6.4, plate)
    c.sphere(j["chest"] + v(0, 6, 0), 2.8, TEAL)
    h = j["head"] + v(0, 1, 2)
    c.capsule(j["neck"], h, 2.0, 2.0, joint)
    c.capsule(h + v(-5, 0, 2), h + v(5, 0, 2), 2.6, 2.6, plate)
    c.capsule(h + v(0, 0, 2), h + v(0, 5, -4), 3.2, 1.0, plate)
    for sx in (-1, 1):
        c.sphere(h + v(5.4 * sx, 1.4, 2.4), 2.8, TEAL)
        c.capsule(h + v(2 * sx, 0, 3), h + v(8 * sx, -2, 14), 0.8, 0.4, joint)
