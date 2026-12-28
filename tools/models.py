"""Humanoid skeleton, poses and meshes for every actor, plus Min-Hapi herself."""
import math
import numpy as np
from raster import ramp

SKIN = ramp((190, 138, 104))
HAIR = ramp((48, 34, 30))
STEEL = ramp((142, 148, 164), 1.15)
DARKSTEEL = ramp((86, 88, 104), 1.1)
CHAIN = ramp((108, 112, 122))
LEATHER = ramp((112, 76, 48))
DLEATHER = ramp((70, 50, 40))
CLOTH_W = ramp((204, 196, 172), 0.9)
CLOTH_R = ramp((128, 36, 44))
CLOTH_G = ramp((48, 100, 74))
CLOTH_D = ramp((62, 46, 72))
CLOTH_K = ramp((44, 40, 48))
CLOTH_B = ramp((92, 66, 44))
GOLD = ramp((216, 170, 66), 1.1)
WOOD = ramp((104, 72, 44))
BONE = ramp((196, 186, 154))
GREEN = ramp((46, 138, 96))
LAPIS = ramp((44, 70, 168))
TURQ = ramp((48, 168, 160))
STONE = ramp((112, 108, 122))
ROT = ramp((118, 128, 76))
SCALE = ramp((88, 116, 58))
SHADOW = ramp((46, 30, 70))
EYE = ramp((255, 214, 90), 0.15)
REDEYE = ramp((255, 72, 40), 0.15)
EMBER = ramp((240, 120, 40), 0.3)

ANIMS = [("idle", 4), ("walk", 8), ("attack", 8), ("cast", 6), ("hit", 3), ("death", 8), ("block", 1), ("dodge", 4)]
FRAMES = sum(n for _, n in ANIMS)


def v(*a):
    return np.array(a, float)


def atk(k):
    """Spreads six attack keys over the eight frames; the blow (k[3]) falls on frame 4."""
    return [k[0] * 0.6, k[0], k[1], k[2], k[3], (k[3] + k[4]) / 2, k[4], k[5]]


def cst(k):
    """Spreads four casting keys over six frames; the release (k[2]) falls on frame 3."""
    return [k[0], (k[0] + k[1]) / 2, k[1], k[2], (k[2] + k[3]) / 2, k[3]]


# One row per attack frame: right hand, weapon direction, left hand, lean, twist of the
# shoulders (negative draws the right side back), leading foot, trailing foot, crouch.
# The blow lands on frame 4: gather, draw back, hold, swing, IMPACT, follow, sink, recover.
SWING = [
    ((11, -1, 29), (0.3, -0.1, 0.95), (-9, 3, 24), -0.5, -0.20, 1.0, -1.0, 0.5),
    ((11, -7, 39), (0.3, -0.7, 0.65), (-8, 6, 28), -2.0, -0.55, 0.0, -2.0, 1.0),
    ((9, -9, 46), (0.2, -0.95, 0.25), (-7, 8, 31), -3.0, -0.75, -1.0, -3.0, 0.5),
    ((11, 6, 44), (0.2, 0.5, 0.85), (-9, 5, 29), 0.5, -0.10, 4.0, -4.0, 0.5),
    ((2, 16, 27), (-0.45, 0.88, -0.15), (-12, -3, 27), 6.0, 0.55, 9.0, -5.0, 3.5),
    ((-8, 12, 19), (-0.75, 0.45, -0.5), (-11, -6, 26), 6.5, 0.75, 9.0, -5.0, 4.0),
    ((-9, 7, 17), (-0.5, 0.4, -0.75), (-10, -3, 23), 4.0, 0.50, 7.0, -4.0, 2.5),
    ((4, 5, 20), (0.0, 0.7, 0.5), (-9, 2, 21), 1.5, 0.15, 3.0, -2.0, 1.0),
]
# Claws and fists: both arms go up and back, then rake down together.
CLAW = [
    ((10, 3, 30), (0.0, 0.7, 0.5), (-10, 3, 30), -0.5, 0.00, 1.0, -1.0, 0.5),
    ((13, -2, 40), (0.0, 0.3, 0.9), (-13, -2, 40), -2.5, -0.15, 0.0, -2.0, 1.0),
    ((13, -4, 48), (0.0, 0.0, 1.0), (-13, -4, 48), -4.0, -0.20, -1.0, -3.0, 0.0),
    ((12, 7, 46), (0.0, 0.6, 0.7), (-12, 7, 46), 0.5, 0.00, 4.0, -4.0, 0.0),
    ((5, 16, 29), (0.0, 1.0, -0.2), (-5, 16, 29), 7.0, 0.10, 9.0, -4.0, 4.0),
    ((-2, 14, 18), (0.0, 0.8, -0.6), (2, 14, 18), 8.0, 0.10, 9.0, -4.0, 5.0),
    ((2, 9, 19), (0.0, 0.8, -0.3), (-4, 9, 19), 4.5, 0.05, 6.0, -3.0, 3.0),
    ((8, 4, 21), (0.0, 0.7, 0.5), (-8, 3, 21), 1.5, 0.00, 3.0, -2.0, 1.0),
]
# Right hand, left hand, weapon direction, lean, crouch: gather, draw in, raise, RELEASE, follow, settle.
CAST = [
    ((8, 4, 24), (-8, 4, 24), (0.05, 0.3, 0.95), -0.5, 1.0),
    ((5, 3, 27), (-5, 3, 27), (0.0, 0.1, 1.0), -2.0, 3.0),
    ((9, 3, 36), (-9, 3, 36), (0.0, -0.1, 1.0), -2.5, 1.5),
    ((6, 16, 36), (-6, 16, 36), (0.05, 0.75, 0.65), 5.0, 1.5),
    ((12, 12, 33), (-12, 12, 33), (0.2, 0.6, 0.75), 3.0, 1.0),
    ((9, 5, 26), (-9, 4, 25), (0.1, 0.55, 0.83), 1.0, 0.5),
]


def pose(anim, i, hunch=0.0, style="swing"):
    """Joint positions for one frame."""
    bob = sway = lean = 0.0
    lf = rf = 0.0          # foot forward offsets
    lz = rz = 0.0          # foot lift
    rh = v(9.0, 1.5, 20)   # hands
    lh = v(-9.0, 1.5, 20)
    wdir = v(0.1, 0.55, 0.83)  # weapon direction from right hand
    fall = twist = crouch = 0.0
    if anim == "idle":
        bob = [0, 0.4, 0.7, 0.4][i]
        rh = v(9.0, 2.5, 21 + bob * 0.5)
    elif anim == "walk":
        t = i / 8.0 * 2 * math.pi
        lf, rf = 7 * math.sin(t), -7 * math.sin(t)
        lz, rz = max(0, 3.2 * math.cos(t)), max(0, -3.2 * math.cos(t))
        bob = abs(math.cos(t)) * 1.3
        twist = 0.12 * math.sin(t)
        rh = v(9.0, 2 + 4 * math.sin(t), 21)
        lh = v(-9.0, 1 - 5 * math.sin(t), 21)
    elif anim == "attack":
        r, w, l, lean, twist, lf, rf, crouch = (CLAW if style == "claw" else SWING)[i]
        rh, wdir, lh = v(*r), v(*w), v(*l)
    elif anim == "cast":
        r, l, w, lean, crouch = CAST[i]
        rh, lh, wdir = v(*r), v(*l), v(*w)
        lf, rf = 2.5, -2.5
    elif anim == "hit":
        k = [1.0, 0.65, 0.25][i]
        lean, twist, crouch = -6.0 * k, -0.35 * k, 2.0 * k
        rf = -3.0 * k
        rh = v(9 + 4 * k, 2 - 4 * k, 21 + 7 * k)
        lh = v(-9 - 4 * k, 2 - 3 * k, 21 + 8 * k)
    elif anim == "block":
        lean, twist, crouch = 1.0, -0.25, 3.0
        lf, rf = 5.0, -4.0
        lh = v(-2.5, 11, 32)
        rh = v(9, 4, 30)
        wdir = v(-0.65, 0.3, 0.72)
    elif anim == "dodge":
        # A low dive: drop, stretch out, gather, come up.
        crouch = [5.0, 10.0, 9.0, 4.0][i]
        lean = [6.0, 11.0, 8.0, 3.0][i]
        lf, rf = [6.0, 10.0, 7.0, 3.0][i], [-6.0, -10.0, -5.0, -2.0][i]
        rz = [0.0, 3.0, 2.0, 0.0][i]
        rh = v(8, [6, 9, 8, 4][i], [27, 25, 24, 23][i])
        lh = v(-8, [6, 9, 8, 4][i], [28, 26, 25, 23][i])
        wdir = v(0.2, -0.6, 0.6)
    elif anim == "death":
        # Two frames of the knees giving way, then the fall gathers speed.
        crouch = [3.0, 7.0, 7.0, 5.0, 3.0, 1.0, 0.0, 0.0][i]
        lean = [-3.0, 2.0, 0.0, -1.0, 0.0, 0.0, 0.0, 0.0][i]
        fall = [0.0, 0.04, 0.2, 0.4, 0.66, 0.9, 1.0, 1.0][i]
        rh = v(9 + 3 * min(1, i / 2), 3, [26, 25, 27, 29, 28, 24, 22, 21][i])
        lh = v(-9 - 3 * min(1, i / 2), 1, [27, 24, 26, 28, 27, 23, 22, 21][i])

    lean += hunch * 7
    j = {
        "pelvis": v(sway, 0, 24 + bob - hunch * 2),
        "chest": v(sway, lean * 0.7, 36 + bob - hunch * 3),
        "neck": v(sway, lean, 42.5 + bob - hunch * 4),
        "head": v(sway, lean * 1.15 + 0.3, 48 + bob - hunch * 6),
        "lhip": v(-3.6, 0, 23 + bob), "rhip": v(3.6, 0, 23 + bob),
        "lfoot": v(-4.2, lf, 2 + lz), "rfoot": v(4.2, rf, 2 + rz),
        "lsh": v(-7.4, lean * 0.8, 39 + bob - hunch * 3), "rsh": v(7.4, lean * 0.8, 39 + bob - hunch * 3),
        "lhand": lh + v(0, hunch * 6, -hunch * 3), "rhand": rh + v(0, hunch * 6, -hunch * 3),
    }
    j["lknee"] = (j["lhip"] + j["lfoot"]) / 2 + v(0, 2.2 + lz * 0.8, lz * 0.4)
    j["rknee"] = (j["rhip"] + j["rfoot"]) / 2 + v(0, 2.2 + rz * 0.8, rz * 0.4)
    j["lelb"] = (j["lsh"] + j["lhand"]) / 2 + v(-2.0, -2.6, -0.5)
    j["relb"] = (j["rsh"] + j["rhand"]) / 2 + v(2.0, -2.6, -0.5)
    wdir = wdir / np.linalg.norm(wdir)
    if twist:
        ca, sa = math.cos(twist), math.sin(twist)

        def turn(p):
            return v(p[0] * ca - p[1] * sa, p[0] * sa + p[1] * ca, p[2])
        for k in ("chest", "neck", "head", "lsh", "rsh", "lelb", "relb"):
            j[k] = turn(j[k])
        if anim == "walk":
            wdir = turn(wdir)
    if crouch:
        for k in ("pelvis", "chest", "neck", "head", "lhip", "rhip", "lsh", "rsh", "lelb", "relb", "lhand", "rhand"):
            j[k] = j[k] - v(0, 0, crouch * (0.6 if k in ("lhand", "rhand") else 1.0))
        for k in ("lknee", "rknee"):
            j[k] = j[k] + v(0, crouch * 0.8, -crouch * 0.35)
    if fall > 0:
        ang = min(1.0, fall) * math.pi / 2
        ca, sa = math.cos(ang), math.sin(ang)

        def tip(p):  # topple backwards around the feet
            return v(p[0], p[1] * ca - p[2] * sa + 10 * fall, max(1.5, p[1] * sa + p[2] * ca))
        j = {k: tip(p) for k, p in j.items()}
        wdir = v(wdir[0], wdir[1] * ca - wdir[2] * sa, max(0.0, wdir[1] * sa + wdir[2] * ca))
    j["wdir"] = wdir
    j["anim"], j["frame"] = anim, i
    return j


def limbs(c, j, leg, boot, arm, fore, hand, girth=1.0):
    for s in "lr":
        c.capsule(j[s + "hip"], j[s + "knee"], 3.1 * girth, 2.5 * girth, leg)
        c.capsule(j[s + "knee"], j[s + "foot"], 2.5 * girth, 1.8 * girth, boot)
        c.capsule(j[s + "foot"], j[s + "foot"] + v(0, 3, -0.6), 2.0 * girth, 1.6 * girth, boot)
        c.capsule(j[s + "sh"], j[s + "elb"], 2.6 * girth, 2.1 * girth, arm)
        c.capsule(j[s + "elb"], j[s + "hand"], 2.1 * girth, 1.6 * girth, fore)
        c.sphere(j[s + "hand"], 1.8 * girth, hand)


def torso(c, j, mat, w=1.0):
    c.capsule(j["pelvis"], j["chest"], 4.6 * w, 6.0 * w, mat)
    c.capsule(j["chest"] + v(-3.4 * w, 0, 1.2), j["chest"] + v(3.4 * w, 0, 1.2), 4.4 * w, 4.4 * w, mat)


def skirt(c, j, mat, bottom=4.0, width=7.6, trim=None):
    top = j["pelvis"] + v(0, 0, 1)
    mid = (j["lfoot"] + j["rfoot"]) / 2
    low = v(mid[0], mid[1] * 0.5 + top[1] * 0.5, min(top[2], bottom))
    for k in range(9):
        t = k / 8.0
        p = top * (1 - t) + low * t
        r = 4.8 + (width - 4.8) * t
        c.capsule(p + v(-1.5, 0, 0), p + v(1.5, 0, 0), r * 0.82, r * 0.82, trim if (trim is not None and k == 8) else mat)


def head(c, j, skin, hair=None, eyes=HAIR, r=4.6):
    h = j["head"]
    c.capsule(j["neck"] + v(0, 0, -1), h, 2.0, 2.0, skin)
    c.sphere(h, r, skin)
    if hair is not None:
        c.sphere(h + v(0, -1.1, 1.0), r * 1.02, hair)
    c.sphere(h + v(-1.7, r - 0.45, 0.2), 0.75, eyes)
    c.sphere(h + v(1.7, r - 0.45, 0.2), 0.75, eyes)


def belt(c, j, mat=DLEATHER, buckle=GOLD, w=1.0):
    p = j["pelvis"] + v(0, 0, 1.5)
    c.capsule(p + v(-2.6 * w, 0, 0), p + v(2.6 * w, 0, 0), 3.9 * w, 3.9 * w, mat)
    c.sphere(p + v(0, 4.2 * w, 0), 1.2, buckle)


# ---------------------------------------------------------------- body layers
def body(c, j, kind):
    if kind == "plate":
        limbs(c, j, DARKSTEEL, STEEL, STEEL, DARKSTEEL, DARKSTEEL, 1.1)
        torso(c, j, STEEL, 1.08)
        skirt(c, j, CLOTH_G, 16, 6.4, GOLD)
        for s in "lr":
            c.sphere(j[s + "sh"] + v(0, 0, 0.8), 3.9, STEEL)
            c.sphere(j[s + "knee"], 2.8, STEEL)
        c.capsule(j["chest"] + v(0, 5.6, 3), j["chest"] + v(0, 5.4, -3), 1.0, 1.0, GOLD)
        c.capsule(j["chest"] + v(-2, 5.4, 1), j["chest"] + v(2, 5.4, 1), 1.0, 1.0, GOLD)
        belt(c, j, w=1.1)
    elif kind == "chain":
        limbs(c, j, DLEATHER, DLEATHER, CHAIN, LEATHER, SKIN)
        torso(c, j, CHAIN)
        skirt(c, j, CHAIN, 14, 6.6)
        c.capsule(j["chest"] + v(0, 4.4, 3), j["pelvis"] + v(0, 4.4, -5), 2.6, 3.0, CLOTH_R)
        belt(c, j)
    elif kind == "leather":
        limbs(c, j, CLOTH_G, DLEATHER, CLOTH_G, LEATHER, SKIN, 0.96)
        torso(c, j, LEATHER, 0.96)
        skirt(c, j, LEATHER, 17, 6.0)
        c.capsule(j["lsh"] + v(1, 4, 0), j["pelvis"] + v(4, 4, 2), 0.9, 0.9, DLEATHER)
        belt(c, j)
    elif kind in ("robe_white", "robe_dark", "robe_brown", "robe_grey"):
        mat = {"robe_white": CLOTH_W, "robe_dark": CLOTH_D, "robe_brown": CLOTH_B, "robe_grey": CLOTH_K}[kind]
        trim = GOLD if kind != "robe_brown" else DLEATHER
        limbs(c, j, mat, DLEATHER, mat, mat, SKIN, 1.02)
        torso(c, j, mat)
        skirt(c, j, mat, 3.0, 8.2, trim)
        for s in "lr":
            c.capsule(j[s + "elb"], (j[s + "elb"] + j[s + "hand"] * 2) / 3, 2.6, 3.2, mat)
        c.capsule(j["neck"] + v(-3, 2.5, -2), j["chest"] + v(0, 5, -1), 1.1, 1.1, trim)
        c.capsule(j["neck"] + v(3, 2.5, -2), j["chest"] + v(0, 5, -1), 1.1, 1.1, trim)
        belt(c, j)
    elif kind == "ascetic":
        limbs(c, j, CLOTH_B, SKIN, SKIN, DLEATHER, SKIN)
        torso(c, j, SKIN, 0.95)
        skirt(c, j, CLOTH_B, 15, 6.4)
        c.capsule(j["rsh"] + v(-1, 2, 0), j["pelvis"] + v(-4, 4, 2), 2.6, 2.6, CLOTH_R)
        belt(c, j, CLOTH_R, GOLD)


# ---------------------------------------------------------------- head layers
def headgear(c, j, kind):
    h = j["head"]
    if kind == "bare":
        head(c, j, SKIN, HAIR)
    elif kind == "shaved":
        head(c, j, SKIN)
    elif kind.startswith("hood"):
        mat = {"hood_green": CLOTH_G, "hood_dark": CLOTH_D, "hood_grey": CLOTH_K}[kind]
        head(c, j, SKIN)
        c.sphere(h + v(0, -1.6, 0.9), 5.7, mat)
        c.capsule(h + v(0, -3, 0), j["neck"] + v(0, -3, -3), 4.4, 5.0, mat)
    elif kind == "helm":
        head(c, j, SKIN)
        c.sphere(h + v(0, -0.6, 1.4), 5.2, STEEL)
        c.capsule(h + v(0, 4.6, 2.2), h + v(0, 4.6, -1.4), 0.8, 0.8, DARKSTEEL)
        c.capsule(h + v(0, -3, 6), h + v(0, 2, 6.4), 1.0, 1.0, GOLD)
    elif kind == "greathelm":
        c.capsule(h + v(0, 0, -1.5), h + v(0, 0, 2.0), 5.2, 4.9, STEEL)
        c.capsule(h + v(-3, 4.8, 0.8), h + v(3, 4.8, 0.8), 0.8, 0.8, CLOTH_K)
        c.capsule(h + v(0, 5.2, 3), h + v(0, 5.2, -3), 0.8, 0.8, GOLD)
        c.capsule(h + v(0, -2, 6), h + v(0, -7, 4), 2.0, 0.8, CLOTH_R)


# ---------------------------------------------------------------- weapons
def weapon(c, j, kind):
    h, d = j["rhand"], j["wdir"]
    side = np.cross(d, v(0, 0, 1))
    side = v(1, 0, 0) if np.linalg.norm(side) < 0.1 else side / np.linalg.norm(side)
    edge = np.cross(side, d)
    edge /= np.linalg.norm(edge)
    if kind == "sword":
        c.capsule(h - d * 4, h + d * 2, 0.9, 0.9, DLEATHER)
        c.capsule(h + d * 2.5 - side * 3.4, h + d * 2.5 + side * 3.4, 0.9, 0.9, GOLD)
        c.capsule(h + d * 3, h + d * 22, 1.45, 0.6, STEEL)
    elif kind == "dagger":
        c.capsule(h - d * 3, h + d * 1.5, 0.9, 0.9, DLEATHER)
        c.capsule(h + d * 2, h + d * 11, 1.2, 0.5, STEEL)
    elif kind == "khopesh":
        c.capsule(h - d * 4, h + d * 3, 0.9, 0.9, DLEATHER)
        c.capsule(h + d * 3, h + d * 10, 1.0, 1.0, GOLD)
        pts = [h + d * (10 + 11 * t) + edge * (6.0 * math.sin(t * math.pi)) for t in np.linspace(0, 1, 7)]
        for a, b in zip(pts, pts[1:]):
            c.capsule(a, b, 1.5, 1.3, GOLD)
    elif kind == "mace":
        c.capsule(h - d * 4, h + d * 13, 1.0, 1.0, WOOD)
        c.sphere(h + d * 15, 3.2, DARKSTEEL)
        for o in (side, -side, edge, -edge):
            c.capsule(h + d * 15, h + d * 15 + o * 4.6, 1.1, 0.4, STEEL)
    elif kind == "axe":
        c.capsule(h - d * 4, h + d * 17, 1.0, 1.0, WOOD)
        c.poly([h + d * 11, h + d * 10 + edge * 7, h + d * 19 + edge * 7, h + d * 16], STEEL, bias=0.8)
    elif kind == "staff":
        c.capsule(h - d * 17, h + d * 21, 1.05, 1.05, WOOD)
        top = h + d * 25
        for k in range(10):
            a0, a1 = k / 10 * 2 * math.pi, (k + 1) / 10 * 2 * math.pi
            c.capsule(top + side * math.cos(a0) * 3 + d * math.sin(a0) * 3.6,
                      top + side * math.cos(a1) * 3 + d * math.sin(a1) * 3.6, 0.8, 0.8, GOLD)
        c.sphere(top, 1.7, TURQ)
    elif kind == "bow":
        up, fwd = v(0, 0, 1), v(0, 1, 0)
        drawing = j.get("anim") == "cast"
        # Loosing: held out at the centre, string drawn back, arrow nocked, then gone.
        base = j["rhand"]
        if drawing:
            mid = (j["lhand"] + j["rhand"]) / 2
            base = v(mid[0], mid[1], j["chest"][2] - 3) + fwd * 4
        pts = [base + up * (16 * t) + fwd * (5 * math.cos(t * math.pi / 2) - 2) for t in np.linspace(-1, 1, 11)]
        for a, b in zip(pts, pts[1:]):
            c.capsule(a, b, 1.1, 1.1, WOOD)
        if drawing:
            pull = [3.0, 8.0, 12.0, 0.0, 0.0, 0.0][j["frame"]]
            nock = base - fwd * (2 + pull)
            c.capsule(pts[0], nock, 0.35, 0.35, BONE)
            c.capsule(nock, pts[-1], 0.35, 0.35, BONE)
            if pull > 0:
                c.capsule(nock, nock + fwd * 17, 0.6, 0.6, WOOD)
                c.sphere(nock + fwd * 17, 1.1, STEEL)
        else:
            c.capsule(pts[0], pts[-1], 0.35, 0.35, BONE)


def shield(c, j, kind):
    p = j["lhand"] + v(-1.5, 3.0, 1.0)
    pts = [p + v(-6, 0, 7), p + v(6, 0, 7), p + v(6, 0, -1), p + v(0, 0, -10), p + v(-6, 0, -1)]
    c.poly(pts, GOLD)
    inner = [p + (q - p) * 0.78 + v(0, 0.8, 0) for q in pts]
    c.poly(inner, CLOTH_G, bias=0.6)
    c.capsule(p + v(0, 1.6, 4), p + v(0, 1.6, -5), 0.8, 0.8, GOLD)
    c.capsule(p + v(-3, 1.6, 0.5), p + v(3, 1.6, 0.5), 0.8, 0.8, GOLD)
    c.sphere(p + v(0, 1.5, 5.2), 1.6, GOLD)


# ---------------------------------------------------------------- monsters & npcs
def skeleton(c, j, crowned=False):
    for s in "lr":
        for a, b in (("hip", "knee"), ("knee", "foot"), ("sh", "elb"), ("elb", "hand")):
            c.capsule(j[s + a], j[s + b], 1.25, 1.1, BONE)
            c.sphere(j[s + b], 1.55, BONE)
        c.capsule(j[s + "foot"], j[s + "foot"] + v(0, 3, -0.6), 1.3, 1.0, BONE)
    c.capsule(j["pelvis"], j["neck"], 1.3, 1.2, BONE)
    c.capsule(j["lhip"], j["rhip"], 1.9, 1.9, BONE)
    c.capsule(j["lsh"], j["rsh"], 1.3, 1.3, BONE)
    for k in range(3):
        m = j["chest"] + v(0, 0, 2.5 - k * 3.0)
        w = 5.0 - k * 0.7
        c.capsule(m + v(-w, 0, 0), m + v(0, 3.4, -0.6), 0.9, 0.9, BONE)
        c.capsule(m + v(w, 0, 0), m + v(0, 3.4, -0.6), 0.9, 0.9, BONE)
    h = j["head"]
    c.sphere(h, 4.4, BONE)
    c.capsule(h + v(-1.5, 2, -3.4), h + v(1.5, 2, -3.4), 1.7, 1.7, BONE)
    for s in (-1, 1):
        c.sphere(h + v(1.7 * s, 3.7, 0.3), 1.35, CLOTH_K)
        c.sphere(h + v(1.7 * s, 4.6, 0.3), 0.6, REDEYE)
    c.capsule(j["pelvis"] + v(0, 2, 0), j["pelvis"] + v(0, 2.5, -9), 2.6, 1.5, CLOTH_R)
    weapon(c, j, "sword")


def monk(c, j):
    body(c, j, "robe_grey")
    h = j["head"]
    c.sphere(h + v(0, 0.6, -0.4), 3.6, ROT)
    c.sphere(h + v(0, -1.0, 0.9), 5.6, CLOTH_R)
    c.sphere(h + v(-1.5, 4.0, 0), 0.8, REDEYE)
    c.sphere(h + v(1.5, 4.0, 0), 0.8, REDEYE)
    c.sphere(j["rhand"] + v(0, 1.5, 2), 2.2, EMBER)


def ghoul(c, j):
    limbs(c, j, ROT, ROT, ROT, ROT, ROT, 1.0)
    torso(c, j, ROT, 1.05)
    skirt(c, j, CLOTH_B, 17, 6.0)
    for off, r in (((-4, -3, 3), 3.2), ((3, -4, 0), 2.6), ((2, 3, -4), 1.8)):
        c.sphere(j["chest"] + v(*off), r, ramp((146, 110, 74)))
    head(c, j, ROT, None, REDEYE, 4.4)
    for s in "lr":
        for k in (-1, 0, 1):
            c.capsule(j[s + "hand"], j[s + "hand"] + v(k * 1.6, 4, -2), 0.8, 0.4, BONE)


def gargoyle(c, j):
    for s, sx in (("l", -1), ("r", 1)):
        root = j["chest"] + v(3 * sx, -4, 3)
        elbow = root + v(12 * sx, -6, 12)
        tip = root + v(21 * sx, -7, 0)
        c.poly([root, elbow, tip, root + v(12 * sx, -5, -2), root + v(8 * sx, -4, -10), root + v(0, -1, -7)], ramp((92, 86, 104)), shade=0.15)
        c.capsule(root, elbow, 1.4, 1.2, STONE)
        c.capsule(elbow, tip, 1.2, 0.5, STONE)
    limbs(c, j, STONE, STONE, STONE, STONE, STONE, 1.2)
    torso(c, j, STONE, 1.15)
    head(c, j, STONE, None, EYE, 4.6)
    for sx in (-1, 1):
        c.capsule(j["head"] + v(2.6 * sx, 0, 3), j["head"] + v(5 * sx, -2, 9), 1.5, 0.4, BONE)


def shade(c, j):
    for s in "lr":
        c.capsule(j[s + "sh"], j[s + "elb"], 2.6, 2.0, SHADOW, 0.8)
        c.capsule(j[s + "elb"], j[s + "hand"], 2.0, 0.6, SHADOW, 0.8)
    torso(c, j, SHADOW, 1.0)
    skirt(c, j, SHADOW, 8, 5.0)
    h = j["head"]
    c.sphere(h, 4.8, SHADOW)
    c.sphere(h + v(-1.7, 4.4, 0.3), 1.0, TURQ)
    c.sphere(h + v(1.7, 4.4, 0.3), 1.0, TURQ)


def reptilian(c, j):
    tail = [j["pelvis"] + v(0, -3, -1), j["pelvis"] + v(0, -10, -8), j["pelvis"] + v(3, -16, -17), j["pelvis"] + v(7, -19, -21)]
    for k, (a, b) in enumerate(zip(tail, tail[1:])):
        c.capsule(a, b, 3.2 - k * 0.9, 2.3 - k * 0.8, SCALE)
    limbs(c, j, SCALE, DLEATHER, SCALE, SCALE, SCALE, 1.1)
    torso(c, j, SCALE, 1.08)
    c.capsule(j["chest"] + v(0, 4.6, 3), j["pelvis"] + v(0, 4.0, 2), 3.4, 2.8, ramp((156, 150, 92)))
    for s in "lr":
        c.sphere(j[s + "sh"] + v(0, 0, 1), 3.6, CLOTH_K)
    belt(c, j, CLOTH_K, CLOTH_R)
    h = j["head"]
    c.sphere(h, 4.4, SCALE)
    c.capsule(h + v(0, 2, -0.6), h + v(0, 8.5, -1.8), 3.0, 1.8, SCALE)
    for sx in (-1, 1):
        c.sphere(h + v(2.6 * sx, 3.4, 1.4), 1.0, EYE)
    for k in range(4):
        c.capsule(h + v(0, -1 - k * 1.3, 4 - k * 1.4), h + v(0, -3 - k * 1.3, 7 - k * 1.6), 1.0, 0.3, CLOTH_R)
    weapon(c, j, "axe")


def abbot(c, j):
    robe = ramp((74, 66, 66))
    limbs(c, j, robe, CLOTH_K, robe, robe, BONE, 1.25)
    torso(c, j, robe, 1.25)
    skirt(c, j, robe, 2.0, 11.0, EMBER)
    for dx in (-3.6, 3.6):
        c.capsule(j["neck"] + v(dx, 3.5, -2), j["pelvis"] + v(dx * 1.1, 6.5, -14), 1.7, 1.7, CLOTH_R)
    for s in "lr":
        c.capsule(j[s + "elb"], j[s + "hand"], 3.0, 3.8, robe)
        c.sphere(j[s + "hand"], 2.4, BONE)
    h = j["head"]
    c.sphere(h, 4.8, BONE)
    for sx in (-1, 1):
        c.sphere(h + v(1.8 * sx, 4.1, 0.2), 1.5, CLOTH_K)
        c.sphere(h + v(1.8 * sx, 5.1, 0.2), 0.9, REDEYE)
    c.poly([h + v(-5, 1, 3), h + v(5, 1, 3), h + v(3.5, 0, 12), h + v(0, -0.5, 16), h + v(-3.5, 0, 12)], CLOTH_K)
    c.capsule(h + v(0, 3, 4), h + v(0, 1, 14), 0.8, 0.8, EMBER)
    for k in range(7):
        a = k / 7 * 2 * math.pi
        c.sphere(j["chest"] + v(math.cos(a) * 11, math.sin(a) * 8, 6 + 4 * math.sin(a * 3)), 1.3, EMBER)
    weapon(c, j, "staff")


def prophet(c, j):
    body(c, j, "robe_brown")
    c.capsule(j["lsh"] + v(1, 3, 0), j["pelvis"] + v(4, 5, -6), 2.0, 2.4, CLOTH_W)
    head(c, j, SKIN, ramp((168, 164, 158)))
    h = j["head"]
    c.capsule(h + v(0, 3.4, -3), h + v(0, 4.2, -9), 2.8, 1.0, ramp((182, 178, 170)))
    weapon(c, j, "staff")


def merchant(c, j):
    body(c, j, "robe_dark")
    c.capsule(j["chest"] + v(0, -6, 4), j["pelvis"] + v(0, -7, 2), 5.4, 5.8, LEATHER)
    head(c, j, ramp((154, 104, 76)))
    h = j["head"]
    c.sphere(h + v(0, -0.6, 3.2), 4.6, CLOTH_R)
    c.sphere(h + v(0, 3.8, 3.6), 1.1, GOLD)
    c.capsule(h + v(0, 3.6, -3), h + v(0, 3.6, -5), 2.4, 1.4, HAIR)


# ---------------------------------------------------------------- Min-Hapi
def min_hapi(c, stone=None):
    """Seven-armed Goddess: three symmetrical pairs and one central ceremonial arm.

    With stone set, the whole figure is carved in that material (gold kept).
    """
    skin = stone if stone is not None else GREEN
    linen = stone if stone is not None else CLOTH_W
    hair = stone if stone is not None else ramp((22, 20, 30), 1.4)
    lapis = stone if stone is not None else LAPIS
    turq = stone if stone is not None else TURQ

    # hair falling behind the shoulders
    c.capsule(v(0, -3.0, 50), v(0, -4.5, 30), 7.0, 6.0, hair)
    for sx in (-1, 1):
        c.capsule(v(5.2 * sx, -0.5, 49), v(6.6 * sx, 0.5, 34), 2.2, 1.8, hair)
    # three symmetrical pairs
    pairs = [
        ((6.5, 0, 40.5), (17, -1.5, 45), (22, 0, 57)),    # upper: raised
        ((7.0, 0, 38.5), (18, -0.5, 35), (27, 2, 38)),    # middle: open
        ((6.0, 0, 36.0), (14, 1.0, 26), (21, 4, 22)),     # lower: offering
    ]
    tips = []
    for sh, el, hd in pairs:
        for sx in (-1, 1):
            a, b, d = v(sh[0] * sx, sh[1], sh[2]), v(el[0] * sx, el[1], el[2]), v(hd[0] * sx, hd[1], hd[2])
            c.capsule(a, b, 2.4, 1.9, skin)
            c.capsule(b, d, 1.9, 1.35, skin)
            c.sphere(d, 1.9, skin)
            c.capsule(a + (b - a) * 0.55, a + (b - a) * 0.72, 2.6, 2.5, GOLD)
            c.capsule(b + (d - b) * 0.74, b + (d - b) * 0.86, 2.0, 1.9, GOLD)
            tips.append(d)
    # body and robes
    c.capsule(v(0, 0, 27), v(0, 0, 37), 4.2, 5.4, skin)
    c.capsule(v(-2.6, 0.6, 36.6), v(2.6, 0.6, 36.6), 4.6, 4.6, linen)
    for k in range(14):
        t = k / 13.0
        z = 28 * (1 - t) + 4 * t
        r = 4.8 + 4.0 * t * t
        c.capsule(v(-1.3, 0, z), v(1.3, 0, z), r * 0.85, r * 0.85, GOLD if k == 13 else linen)
    c.capsule(v(-4, 1.5, 28), v(4, 1.5, 28), 3.6, 3.6, GOLD)
    for sx in (-1, 1):
        c.capsule(v(3.6 * sx, 5.4, 25), v(4.8 * sx, 7.6, 8), 0.9, 1.3, lapis)
    # central ceremonial arm: straight down the middle, holding the ankh low
    c.capsule(v(0, 4.5, 36), v(0, 9.5, 27), 2.5, 2.0, skin)
    c.capsule(v(0, 9.5, 27), v(0, 11.5, 17), 2.0, 1.5, skin)
    c.capsule(v(0, 10.3, 23.5), v(0, 10.6, 22), 2.4, 2.3, GOLD)
    c.sphere(v(0, 11.6, 16), 2.4, skin)
    c.capsule(v(0, 12.5, 14.5), v(0, 12.5, 5), 0.9, 0.9, GOLD)
    c.capsule(v(-3.2, 12.5, 13), v(3.2, 12.5, 13), 0.9, 0.9, GOLD)
    for k in range(10):
        a0, a1 = k / 10 * 2 * math.pi, (k + 1) / 10 * 2 * math.pi
        c.capsule(v(math.cos(a0) * 2.0, 12.6, 16.5 + math.sin(a0) * 2.9),
                  v(math.cos(a1) * 2.0, 12.6, 16.5 + math.sin(a1) * 2.9), 0.8, 0.8, GOLD)
    # wesekh collar
    for i, (mat, r) in enumerate(((GOLD, 6.4), (turq, 5.0), (lapis, 3.7))):
        pts = [v(math.sin(a) * r * 1.05, 4.6 + i * 0.35, 42.0 - math.cos(a) * r * 0.85) for a in np.linspace(-1.45, 1.45, 11)]
        for a, b in zip(pts, pts[1:]):
            c.capsule(a, b, 1.0, 1.0, mat)
    # head, kohl and golden eyes
    c.capsule(v(0, 0, 41), v(0, 0.3, 46), 2.0, 2.0, skin)
    c.sphere(v(0, 0.3, 49), 4.9, skin)
    c.sphere(v(0, -1.3, 50.6), 5.1, hair)
    for sx in (-1, 1):
        kohl = stone if stone is not None else ramp((18, 12, 24), 0.3)
        c.capsule(v(0.8 * sx, 5.2, 49.3), v(3.6 * sx, 4.4, 49.7), 0.55, 0.4, kohl)
        c.sphere(v(1.7 * sx, 5.35, 49.3), 0.7, EYE)
        c.sphere(v(5.0 * sx, 1.0, 47.2), 0.9, GOLD)
    c.capsule(v(-0.9, 5.2, 46.4), v(0.9, 5.2, 46.4), 0.45, 0.45, stone if stone is not None else ramp((28, 90, 66)))
    # golden Atef crown: white-gold bulb, two feathers, horns and solar disc
    c.capsule(v(-3.6, 1.5, 53), v(3.6, 1.5, 53), 1.4, 1.4, GOLD)
    c.capsule(v(0, 0, 53.5), v(0, 0, 63), 3.2, 1.5, GOLD)
    c.sphere(v(0, 0, 64), 1.6, GOLD)
    for sx in (-1, 1):
        c.capsule(v(3.6 * sx, -0.5, 54), v(5.0 * sx, -0.5, 63), 1.7, 1.2, turq)
        c.capsule(v(4.2 * sx, -0.3, 54), v(5.6 * sx, -0.3, 62), 0.7, 0.6, GOLD)
        c.capsule(v(2.0 * sx, 0.5, 53.5), v(8.5 * sx, 0.5, 54.5), 0.9, 0.6, GOLD)
        c.capsule(v(8.5 * sx, 0.5, 54.5), v(9.5 * sx, 0.5, 57), 0.6, 0.4, GOLD)
    c.sphere(v(0, 3.4, 56), 2.0, ramp((226, 90, 46), 0.6))
    return tips
