"""Actors of the Hyperborean Frontier."""
import math
import models as m
import models_act2 as a2
from models import v
from raster import ramp

ICE = ramp((150, 196, 224), 1.0)
FROSTBONE = ramp((170, 204, 214))
BRONZE = ramp((170, 122, 70), 1.2)
CRYSTAL = ramp((110, 226, 220), 0.5)
CHITIN = ramp((112, 136, 92), 1.2)
CHITIN_D = ramp((64, 78, 66), 1.2)
VOID = ramp((34, 24, 46), 1.5)
PINK = ramp((226, 56, 108), 0.3)
PARASITE = ramp((126, 72, 140), 1.1)


def frost_revenant(c, j):
    for s in "lr":
        for a, b in (("hip", "knee"), ("knee", "foot"), ("sh", "elb"), ("elb", "hand")):
            c.capsule(j[s + a], j[s + b], 1.5, 1.3, FROSTBONE)
            c.sphere(j[s + b], 1.8, ICE)
    c.capsule(j["pelvis"], j["neck"], 1.8, 1.6, FROSTBONE)
    m.torso(c, j, ramp((86, 112, 140)), 0.8)
    m.skirt(c, j, ramp((70, 90, 118)), 12, 6.0)
    for s in "lr":
        sh = j[s + "sh"]
        c.capsule(sh, sh + v(3 if s == "r" else -3, -1, 7), 2.0, 0.3, ICE)
    h = j["head"]
    c.sphere(h, 4.4, FROSTBONE)
    for sx in (-1, 1):
        c.sphere(h + v(1.7 * sx, 3.8, 0.3), 1.2, ramp((40, 60, 90)))
        c.sphere(h + v(1.7 * sx, 4.6, 0.3), 0.7, ramp((150, 240, 255), 0.1))
        c.capsule(h + v(2 * sx, 0, 3), h + v(3.5 * sx, -1, 9), 1.1, 0.2, ICE)
    m.weapon(c, j, "sword")


def sentinel(c, j):
    """A Pleiadian automaton: bronze plates around a lit core."""
    m.limbs(c, j, m.DARKSTEEL, BRONZE, m.DARKSTEEL, BRONZE, BRONZE, 1.15)
    m.torso(c, j, BRONZE, 1.15)
    c.sphere(j["chest"] + v(0, 6, 0), 2.8, CRYSTAL)
    for s in "lr":
        c.sphere(j[s + "sh"] + v(0, 0, 1), 4.4, BRONZE)
        c.sphere(j[s + "knee"], 3.0, m.GOLD)
    h = j["head"]
    c.capsule(h + v(0, 0, -1), h + v(0, 0, 4), 4.6, 2.2, BRONZE)
    c.capsule(h + v(-2.6, 4.2, 0.6), h + v(2.6, 4.2, 0.6), 1.0, 1.0, CRYSTAL)
    c.capsule(h + v(0, -1, 4), h + v(0, -2, 10), 0.8, 0.3, m.GOLD)
    d, hand = j["wdir"], j["rhand"]
    c.capsule(hand - d * 12, hand + d * 18, 1.0, 1.0, m.DARKSTEEL)
    c.capsule(hand + d * 18, hand + d * 28, 2.4, 0.3, CRYSTAL)


def mantid(c, j, robed=False):
    body = CHITIN
    m.limbs(c, j, CHITIN_D, CHITIN_D, body, body, body, 0.8)
    c.capsule(j["pelvis"] + v(0, -8, -4), j["pelvis"], 4.4, 3.2, body)  # abdomen
    m.torso(c, j, body, 0.82)
    if robed:
        m.skirt(c, j, ramp((60, 52, 92)), 3, 7.4, m.GOLD)
        c.capsule(j["lsh"], j["rsh"], 3.0, 3.0, ramp((60, 52, 92)))
    h = j["head"] + v(0, 1, 1)
    c.capsule(j["neck"], h, 1.6, 1.6, body)
    c.capsule(h + v(-4, 0, 2), h + v(4, 0, 2), 2.0, 2.0, body)
    c.capsule(h + v(0, 0, 2), h + v(0, 4, -3), 2.6, 1.0, body)
    for sx in (-1, 1):
        c.sphere(h + v(4.4 * sx, 1.4, 2.2), 2.4, ramp((240, 190, 60), 0.4) if robed else m.REDEYE)
        c.capsule(h + v(1.5 * sx, 0, 3), h + v(6 * sx, -2, 11), 0.6, 0.4, CHITIN_D)
    for s in "lr":
        hand = j[s + "hand"]
        if not robed:
            c.capsule(hand, hand + v(0, 7, 6), 1.4, 0.3, m.STEEL)


def architect(c, j):
    mantid(c, j, True)


def parasite(c, anim, i):
    """Low, many-legged, from between the worlds."""
    t = i / 8.0 * 2 * math.pi
    step = lunge = fall = pulse = 0.0
    if anim == "idle":
        step, pulse = [0, 0.3, 0.5, 0.3][i], [0, 0.4, 0.8, 0.4][i]
    elif anim == "cast":
        pulse, lunge = m.cst([1.0, 2.5, 4.0, 1.5])[i], m.cst([-1, -3, -2, 0])[i]
    elif anim == "block":
        lunge = -3
    elif anim == "dodge":
        lunge = [3, 8, 6, 2][i]
    elif anim == "walk":
        step = math.sin(t * 2)
    elif anim == "attack":
        lunge = m.atk([-3, -5, 4, 11, 6, 1])[i]
    elif anim == "hit":
        lunge = [-5, -3, -1][i]
    elif anim == "death":
        fall = (i + 1) / 8.0
    up = 9 * (1 - fall * 0.7) + pulse * 0.8
    for k, (ang, ph) in enumerate(((0.6, 1), (1.35, -1), (2.1, 1), (-0.6, -1), (-1.35, 1), (-2.1, -1))):
        d = v(math.sin(ang), math.cos(ang), 0)
        knee = d * 10 + v(0, lunge * 0.5, up + 6 + step * ph * 2)
        foot = d * 15 + v(0, lunge * 0.3 + step * ph * 2, 1)
        c.capsule(v(0, lunge, up), knee, 1.5, 1.1, PARASITE)
        c.capsule(knee, foot, 1.1, 0.4, PARASITE)
    c.sphere(v(0, -5 + lunge, up + 1), 6.0 + pulse * 0.7, PARASITE)
    c.sphere(v(0, 3 + lunge, up), 4.0, PARASITE)
    for x, z in ((-2, 2), (2, 2), (0, 3.6)):
        c.sphere(v(x, 6.4 + lunge, up + z), 1.0, CRYSTAL)
    for sx in (-1, 1):
        c.capsule(v(2 * sx, 6 + lunge, up - 1), v(1 * sx, 11 + lunge, up - 4), 0.9, 0.2, m.BONE)


def cube_guard(c, anim, i):
    """A floating block of the black stone."""
    t = i / 8.0 * 2 * math.pi
    bob = math.sin(t if anim == "walk" else i / 4 * 2 * math.pi) * 1.6
    z, size, spread, lunge = 26 + bob, 8.5, 0.0, 0.0
    if anim in ("block", "dodge"):
        lunge, spread = (-4, 0) if anim == "block" else ([4, 9, 7, 2][i], 3)
    elif anim == "attack":
        lunge, spread = m.atk([-3, -5, 3, 11, 6, 1])[i], m.atk([2, 4, 5, 1, 1, 0])[i]
    elif anim == "cast":
        spread = m.cst([2, 5, 9, 3])[i]
    elif anim == "hit":
        lunge, spread = [-5, -3, -1][i], [4, 2, 1][i]
    elif anim == "death":
        fall = (i + 1) / 8.0
        z, spread = max(5, 26 * (1 - fall)), fall * 10

    def cube(cx, cy, cz, s):
        def p(x, y, zz):
            a = 0.62
            return v(cx + x * math.cos(a) - y * math.sin(a), cy + x * math.sin(a) + y * math.cos(a), cz + zz)
        for face, sh in (([(-s, s, -s), (s, s, -s), (s, s, s), (-s, s, s)], 0.45),
                         ([(s, -s, -s), (s, s, -s), (s, s, s), (s, -s, s)], -0.1),
                         ([(-s, -s, -s), (-s, s, -s), (-s, s, s), (-s, -s, s)], 0.15),
                         ([(-s, -s, -s), (s, -s, -s), (s, -s, s), (-s, -s, s)], 0.1),
                         ([(-s, -s, s), (s, -s, s), (s, s, s), (-s, s, s)], 0.8)):
            c.poly([p(*q) for q in face], VOID, shade=sh)
        for a1, a2_ in (((-s, s, -s), (s, s, -s)), ((s, s, -s), (s, s, s)), ((s, s, s), (-s, s, s)), ((-s, s, s), (-s, s, -s)), ((s, s, s), (s, -s, s))):
            c.capsule(p(*a1), p(*a2_), 0.6, 0.6, PINK)
    cube(0, lunge, z, size)
    c.sphere(v(0, lunge + size + 2.5, z), 2.2, PINK)
    for k in range(4):
        ang = k * math.pi / 2 + (t if anim == "walk" else 0.5)
        r = 14 + spread
        cube(math.cos(ang) * r, math.sin(ang) * r, z - 4 + (k % 2) * 8, 2.0)


def malachar(c, j):
    robe = ramp((28, 22, 38), 1.6)
    m.limbs(c, j, robe, robe, robe, robe, m.BONE, 1.15)
    m.torso(c, j, robe, 1.15)
    m.skirt(c, j, robe, 3.0, 11.0, PINK)
    for dx in (-3.2, 3.2):
        c.capsule(j["neck"] + v(dx, 3.4, -2), j["pelvis"] + v(dx, 6.0, -17), 1.2, 1.2, PINK)
    for s in "lr":
        c.capsule(j[s + "elb"], j[s + "hand"], 2.8, 4.2, robe)
        c.sphere(j[s + "hand"], 2.0, m.BONE)
    h = j["head"]
    c.sphere(h, 4.4, ramp((188, 168, 166)))
    c.sphere(h + v(-1.6, 3.9, 0.2), 0.8, PINK)
    c.sphere(h + v(1.6, 3.9, 0.2), 0.8, PINK)
    c.capsule(h + v(0, -1.5, 1), j["neck"] + v(0, -4, -2), 5.6, 6.4, robe)
    for sx in (-1, 1):
        c.capsule(h + v(4.5 * sx, -1, 2), h + v(8 * sx, -2, 13), 1.6, 0.3, robe)
    top = h + v(0, 0, 13)
    for a, b in ((v(-3, 0, -3), v(3, 0, -3)), (v(3, 0, -3), v(3, 0, 3)), (v(3, 0, 3), v(-3, 0, 3)), (v(-3, 0, 3), v(-3, 0, -3))):
        c.capsule(top + a, top + b, 0.9, 0.9, PINK)
    c.sphere(top, 2.4, VOID)
    for k in range(5):
        a = k / 5 * 2 * math.pi
        c.sphere(j["chest"] + v(math.cos(a) * 13, math.sin(a) * 9, 4 + 5 * math.sin(a * 2)), 1.8, VOID)


def serpent(c, anim, i):
    """A great coiled serpent with a black shard lodged behind its crest."""
    scale_, belly = ramp((64, 140, 150), 1.1), ramp((190, 214, 200))
    t = i / 8.0 * 2 * math.pi
    sway = rear = lunge = fall = 0.0
    if anim == "idle":
        sway = math.sin(i / 4 * 2 * math.pi) * 2.0
    elif anim == "walk":
        sway = math.sin(t) * 4.0
    elif anim == "attack":
        lunge, rear = m.atk([-4, -8, 3, 18, 12, 3])[i], m.atk([3, 9, 4, -10, -7, 0])[i]
    elif anim == "cast":
        rear = m.cst([4, 10, 13, 6])[i]
    elif anim == "block":
        rear, lunge = -6, -4
    elif anim == "dodge":
        sway = [4, 9, 7, 2][i]
    elif anim == "hit":
        lunge = [-8, -5, -2][i]
    elif anim == "death":
        fall = (i + 1) / 8.0
    for k in range(22):  # coils
        a = k * 0.55
        r = 17 - k * 0.45
        p0 = v(math.cos(a) * r, math.sin(a) * r, 4 + k * 0.35)
        p1 = v(math.cos(a + 0.55) * (r - 0.45), math.sin(a + 0.55) * (r - 0.45), 4 + (k + 1) * 0.35)
        c.capsule(p0, p1, 4.6, 4.6, scale_)
    neck = []
    for k in range(9):
        f = k / 8.0
        z = (10 + 34 * f + rear * f) * (1 - fall * 0.85) + 3
        y = -5 + 12 * f * f + lunge * f + fall * 22 * f
        x = math.sin(f * 4.5) * (4 + sway) * (1 - f * 0.5)
        neck.append(v(x, y, z))
    for k, (p, q) in enumerate(zip(neck, neck[1:])):
        c.capsule(p, q, 6.0 - k * 0.22, 5.8 - k * 0.22, scale_)
        c.capsule(p + v(0, 2.6, 0), q + v(0, 2.6, 0), 3.4, 3.2, belly)
        if k % 2 == 0:
            c.capsule(p + v(0, -4, 1), p + v(0, -10, 4), 1.6, 0.2, ramp((160, 220, 236)))
    h = neck[-1]
    c.sphere(h, 6.0, scale_)
    c.capsule(h, h + v(0, 11, -2), 4.8, 2.4, scale_)
    c.capsule(h + v(0, 2, -4), h + v(0, 10, -5.5 - (3 if anim == "attack" and i in (3, 4, 5) else 0)), 2.8, 1.4, belly)
    for sx in (-1, 1):
        c.sphere(h + v(3.6 * sx, 3.4, 2.2), 1.6, m.EYE)
        c.capsule(h + v(3 * sx, -2, 3), h + v(9 * sx, -8, 10), 2.0, 0.3, ramp((160, 220, 236)))
        c.capsule(h + v(1.6 * sx, 9, -3), h + v(1.6 * sx, 10, -8), 0.8, 0.2, m.BONE)
    c.capsule(h + v(0, -3, 4), h + v(0, -5, 13), 2.4, 0.4, VOID)
    c.sphere(h + v(0, -3, 6), 1.4, PINK)


def scholar_king(c, j):
    m.body(c, j, "robe_brown")
    c.capsule(j["lsh"] + v(0, -1, 2), j["rsh"] + v(0, -1, 2), 3.2, 3.2, ramp((86, 40, 96)))
    c.poly([j["lsh"] + v(0, -3, 2), j["rsh"] + v(0, -3, 2), j["pelvis"] + v(9, -8, -20), j["pelvis"] + v(-9, -8, -20)], ramp((86, 40, 96)), shade=0.35)
    m.head(c, j, m.SKIN, ramp((70, 48, 36)))
    h = j["head"]
    c.capsule(h + v(0, 3.2, -3), h + v(0, 3.4, -4.6), 2.4, 1.6, ramp((70, 48, 36)))
    c.capsule(h + v(0, 0, 3.8), h + v(0, 0, 4.4), 4.6, 4.6, m.GOLD)
    for sx in (-1, 1):
        c.sphere(h + v(1.8 * sx, 4.6, 0.3), 1.1, ramp((200, 230, 240), 0.2))
    p = j["lhand"]
    c.capsule(p + v(-2, 3, -1), p + v(2, 3, -1), 2.6, 2.6, ramp((126, 40, 40)))
    c.capsule(p + v(-2, 3.6, 0.6), p + v(2, 3.6, 0.6), 1.2, 1.2, ramp((214, 196, 150)))
