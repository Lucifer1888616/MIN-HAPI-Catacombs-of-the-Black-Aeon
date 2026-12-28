"""Actors of the Blackened Kingdom."""
import math
import models as m
from models import v
from raster import ramp

BLACKSTEEL = ramp((62, 58, 74), 1.35)
RUST = ramp((110, 62, 44))
CRIMSON = ramp((150, 28, 40), 1.1)
FUR = ramp((74, 66, 82))
WAXED = ramp((52, 48, 46), 1.2)
SICK = ramp((150, 190, 60), 0.4)
ROYAL = ramp((44, 62, 130))


def black_knight(c, j):
    m.limbs(c, j, BLACKSTEEL, BLACKSTEEL, BLACKSTEEL, BLACKSTEEL, BLACKSTEEL, 1.15)
    m.torso(c, j, BLACKSTEEL, 1.12)
    m.skirt(c, j, m.CLOTH_K, 14, 6.6, RUST)
    for s in "lr":
        c.sphere(j[s + "sh"] + v(0, 0, 1), 4.2, BLACKSTEEL)
        c.capsule(j[s + "sh"] + v(0, 0, 4), j[s + "sh"] + v(3 if s == "r" else -3, 0, 8), 1.2, 0.3, RUST)
    h = j["head"]
    c.capsule(h + v(0, 0, -1.5), h + v(0, 0, 2), 5.0, 4.6, BLACKSTEEL)
    c.capsule(h + v(-2.6, 4.7, 0.6), h + v(2.6, 4.7, 0.6), 0.8, 0.8, m.REDEYE)
    m.weapon(c, j, "axe")


def zealot(c, j):
    m.limbs(c, j, CRIMSON, m.DLEATHER, m.SKIN, m.SKIN, m.SKIN, 0.95)
    m.torso(c, j, CRIMSON, 0.95)
    m.skirt(c, j, CRIMSON, 10, 6.4, m.CLOTH_K)
    h = j["head"]
    c.sphere(h, 4.6, CRIMSON)
    c.capsule(h + v(0, 0, 2), h + v(0, -2, 12), 3.4, 0.4, CRIMSON)  # pointed hood
    c.sphere(h + v(-1.6, 4.2, 0), 0.8, m.CLOTH_K)
    c.sphere(h + v(1.6, 4.2, 0), 0.8, m.CLOTH_K)
    m.weapon(c, j, "mace")


def plague_friar(c, j):
    m.body(c, j, "robe_grey")
    h = j["head"]
    c.sphere(h, 4.4, WAXED)
    c.capsule(h + v(0, 3, -0.6), h + v(0, 10, -3.4), 2.2, 0.5, m.BONE)  # beak
    for sx in (-1, 1):
        c.sphere(h + v(1.8 * sx, 3.8, 0.8), 1.2, SICK)
    c.capsule(h + v(0, 0, 3), h + v(0, 0, 4), 7.0, 6.6, WAXED)  # brim
    c.capsule(h + v(0, 0, 4), h + v(0, 0, 8), 3.6, 3.2, WAXED)
    c.sphere(j["rhand"] + v(0, 1.5, 1), 2.6, SICK)


def wolf(c, anim, i):
    """A quadruped, so it ignores the humanoid skeleton."""
    t = i / 8.0 * 2 * math.pi
    stride = leap = fall = bob = jaw = 0.0
    if anim == "walk":
        stride, bob = 6 * math.sin(t), abs(math.cos(t)) * 1.2
    elif anim == "idle":
        bob = [0, 0.3, 0.5, 0.3][i]
    elif anim == "attack":
        leap = m.atk([-3, -6, 3, 12, 8, 2])[i]
        jaw = m.atk([0, 1, 4, 4, 0, 0])[i]
    elif anim == "cast":  # head up, howling
        leap, jaw = m.cst([-1, -3, -4, -1])[i], m.cst([1, 3, 5, 2])[i]
    elif anim == "block":
        leap = -3
    elif anim == "dodge":
        leap = [3, 9, 7, 2][i]
    elif anim == "hit":
        leap = [-6, -4, -1.5][i]
    elif anim == "death":
        fall = (i + 1) / 8.0

    def p(x, y, z):
        return v(x + fall * z * 0.5, y + leap, max(1.5, z * (1 - fall * 0.75) + bob))

    body = FUR
    for sx, sy, phase in ((-3.6, 9, 1), (3.6, 9, -1), (-3.6, -9, -1), (3.6, -9, 1)):
        foot = p(sx, sy + stride * phase, 1.5 + max(0, stride * phase) * 0.35)
        knee = p(sx, sy + stride * phase * 0.5 - (2 if sy < 0 else -1), 8)
        c.capsule(p(sx, sy, 15), knee, 2.6, 1.7, body)
        c.capsule(knee, foot, 1.7, 1.2, body)
        c.sphere(foot, 1.6, m.CLOTH_K)
    c.capsule(p(0, -9, 16), p(0, 7, 17), 4.8, 6.4, body)
    for k in range(5):
        c.capsule(p(0, -6 + k * 3.4, 21), p(0, -9 + k * 3.4, 26), 1.3, 0.2, m.CLOTH_K)
    head = p(0, 14, 21)
    c.capsule(p(0, 8, 18), head, 4.6, 3.8, body)
    c.sphere(head, 3.9, body)
    c.capsule(head + v(0, 2, 0), head + v(0, 8, -1), 2.4, 1.1, body)
    c.capsule(head + v(0, 2, -2), head + v(0, 7, -2.5 - jaw), 1.5, 0.7, body)
    for sx in (-1, 1):
        c.capsule(head + v(2.2 * sx, -1, 2), head + v(3.2 * sx, -2, 7), 1.5, 0.3, body)
        c.sphere(head + v(1.6 * sx, 3.2, 1.3), 0.9, m.REDEYE)
    c.capsule(p(0, -10, 17), p(0, -18, 12 + math.sin(t) * 2), 2.2, 0.6, body)


def paladin(c, j):
    """A great knight, emerald tabard, with green fire where the head should be."""
    plate = ramp((120, 128, 138), 1.2)
    m.limbs(c, j, plate, plate, plate, plate, plate, 1.3)
    m.torso(c, j, plate, 1.3)
    m.skirt(c, j, m.CLOTH_G, 12, 8.4, m.GOLD)
    cloak = [j["lsh"] + v(0, -4, 2), j["rsh"] + v(0, -4, 2), j["pelvis"] + v(10, -10, -18), j["pelvis"] + v(-10, -10, -18)]
    c.poly(cloak, ramp((34, 74, 54)), shade=0.1)
    for s in "lr":
        c.sphere(j[s + "sh"] + v(0, 0, 1), 5.0, m.GOLD)
    c.capsule(j["chest"] + v(0, 7, 4), j["chest"] + v(0, 6.6, -4), 1.2, 1.2, m.GOLD)
    c.capsule(j["chest"] + v(-3, 6.6, 1), j["chest"] + v(3, 6.6, 1), 1.2, 1.2, m.GOLD)
    n = j["neck"]
    c.capsule(n, n + v(0, 0, 2.5), 3.4, 3.0, m.CLOTH_K)
    for k, (dx, dz, r) in enumerate(((0, 5, 3.0), (-1.2, 7.6, 2.2), (1.4, 9.4, 1.7), (0, 12, 1.1))):
        c.sphere(n + v(dx, -k * 0.7, dz), r, ramp((90, 240, 160), 0.35))
    h, d = j["rhand"], j["wdir"]
    c.capsule(h - d * 5, h + d * 3, 1.3, 1.3, m.DLEATHER)
    c.capsule(h + d * 3 - v(5, 0, 0), h + d * 3 + v(5, 0, 0), 1.2, 1.2, m.GOLD)
    c.capsule(h + d * 4, h + d * 30, 2.3, 0.8, m.STEEL)


def inquisitor(c, j):
    m.limbs(c, j, CRIMSON, m.CLOTH_K, CRIMSON, CRIMSON, m.BONE, 1.2)
    m.torso(c, j, CRIMSON, 1.2)
    m.skirt(c, j, CRIMSON, 2.0, 10.5, m.GOLD)
    for dx in (-3.4, 3.4):
        c.capsule(j["neck"] + v(dx, 3.4, -2), j["pelvis"] + v(dx, 6.2, -16), 1.6, 1.6, m.CLOTH_K)
    for s in "lr":
        c.capsule(j[s + "elb"], j[s + "hand"], 3.0, 4.0, CRIMSON)
        c.sphere(j[s + "hand"], 2.2, m.BONE)
    h = j["head"]
    c.sphere(h, 4.7, m.BONE)
    c.capsule(h + v(-4, 3.8, 1), h + v(4, 3.8, 1), 1.3, 1.3, m.CLOTH_K)  # blindfold
    c.capsule(h + v(0, 0, 3), h + v(0, 0, 6), 6.6, 6.0, m.CLOTH_K)
    c.capsule(h + v(0, 0, 6), h + v(0, -1, 15), 4.2, 2.6, CRIMSON)
    c.sphere(h + v(0, 4.2, 9), 1.5, m.GOLD)
    top = j["rhand"] + j["wdir"] * 22
    m.weapon(c, j, "staff")
    c.sphere(top + v(0, 0, 3), 3.2, ramp((250, 130, 40), 0.3))


def king(c, j):
    m.body(c, j, "plate")
    cloak = [j["lsh"] + v(0, -3, 2), j["rsh"] + v(0, -3, 2), j["pelvis"] + v(9, -8, -20), j["pelvis"] + v(-9, -8, -20)]
    c.poly(cloak, ROYAL, shade=0.35)
    c.capsule(j["lsh"] + v(0, -1, 2), j["rsh"] + v(0, -1, 2), 2.6, 2.6, ramp((220, 214, 200)))
    m.head(c, j, m.SKIN, ramp((120, 92, 60)))
    h = j["head"]
    c.capsule(h + v(0, 3, -3), h + v(0, 3.4, -5.5), 2.8, 1.6, ramp((120, 92, 60)))
    c.capsule(h + v(0, 0, 3.6), h + v(0, 0, 4.6), 4.6, 4.6, m.GOLD)
    for a in range(0, 360, 60):
        x, y = math.cos(math.radians(a)) * 3.8, math.sin(math.radians(a)) * 3.8
        c.capsule(h + v(x, y, 4.6), h + v(x, y, 8), 0.9, 0.3, m.GOLD)
    m.weapon(c, j, "sword")
