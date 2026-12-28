"""Cover-art Min-Hapi: the game's design (three pairs of arms and one central),
modelled in far more detail than a 48-pixel sprite can hold."""
from painter import *

v = m.v
SKIN = raster.ramp((44, 142, 100), 1.15)
SKIN_D = raster.ramp((30, 100, 76), 1.1)
LIP = raster.ramp((24, 96, 78), 1.0)
GOLD = raster.ramp((214, 164, 62), 1.25)
GOLD_D = raster.ramp((150, 108, 44), 1.2)
LINEN = raster.ramp((196, 188, 166), 1.05)
LINEN_D = raster.ramp((150, 142, 130), 1.05)
HAIR = raster.ramp((26, 22, 38), 1.6)
LAPIS = raster.ramp((38, 62, 170), 1.2)
TURQ = raster.ramp((38, 168, 158), 1.2)
CARN = raster.ramp((188, 62, 40), 1.2)
INK = raster.ramp((16, 10, 22), 0.3)
WHITE = raster.ramp((236, 232, 205), 0.4)
IRIS = raster.ramp((255, 190, 50), 0.35)
for mt, a in ((GOLD, 1.0), (GOLD_D, 0.7), (SKIN, 0.2), (LAPIS, 0.55), (TURQ, 0.7), (CARN, 0.7), (HAIR, 0.3)):
    shiny(mt, a)

PATHS = [(90, 170, 255), (255, 120, 150), (190, 130, 255), (110, 235, 110), (255, 205, 80), (80, 235, 220), (235, 235, 255)]
HANDS = []  # where each hand's light belongs, filled while drawing


def bez(a, b, d, t):
    return a * (1 - t) ** 2 + b * 2 * t * (1 - t) + d * t * t


def tube(c, a, b, d, r0, r1, mat, n=10, swell=0.0):
    n *= 4
    for k in range(n):
        t0, t1 = k / n, (k + 1) / n
        rr = lambda t: r0 + (r1 - r0) * t + swell * math.sin(t * math.pi)
        c.capsule(bez(a, b, d, t0), bez(a, b, d, t1), rr(t0), rr(t1), mat)


def unit(p):
    return p / np.linalg.norm(p)


def ring(c, centre, axis, radius, thick, mat, n=14):
    axis = unit(axis)
    a = unit(np.cross(axis, v(0, 1, 0.01)))
    b = np.cross(axis, a)
    pts = [centre + (a * math.cos(t) + b * math.sin(t)) * radius for t in np.linspace(0, 2 * math.pi, n + 1)]
    for p, q in zip(pts, pts[1:]):
        c.capsule(p, q, thick, thick, mat)


def hand(c, wrist, point, sx):
    """An open palm facing the viewer, fingers gently curved."""
    d = unit(point)
    side = unit(np.cross(d, v(0, 1, 0)))
    palm = wrist + d * 1.7
    c.capsule(wrist, palm, 1.05, 1.45, SKIN)
    for o in (-0.7, 0.7):
        c.capsule(wrist + side * o * 0.4, palm + side * o, 0.9, 0.85, SKIN)
    for i, ln in enumerate((2.3, 2.75, 2.6, 2.0)):
        o = (i - 1.5) * 0.66
        base = palm + side * o + d * 0.3
        mid = base + unit(d + side * o * 0.10) * ln * 0.62 + v(0, 0.35, 0)
        tip = mid + unit(d + side * o * 0.06 + v(0, 0.45, 0)) * ln * 0.55
        c.capsule(base, mid, 0.42, 0.37, SKIN)
        c.capsule(mid, tip, 0.37, 0.27, SKIN)
        c.sphere(tip + v(0, 0.22, 0), 0.17, GOLD)
    thumb = unit(side * (-sx) + d * 0.55)
    tb = wrist + d * 0.8 + thumb * 0.9
    c.capsule(tb, tb + thumb * 1.3 + v(0, 0.3, 0), 0.55, 0.42, SKIN)
    c.capsule(tb + thumb * 1.3, tb + thumb * 1.9 + d * 0.7 + v(0, 0.5, 0), 0.42, 0.28, SKIN)


def bracelet(c, a, b, d, t, radius, gem):
    p = bez(a, b, d, t)
    axis = bez(a, b, d, min(1, t + 0.04)) - p
    for k, (off, mat, th) in enumerate(((-0.55, GOLD, 0.34), (0.0, gem, 0.3), (0.55, GOLD, 0.34))):
        ring(c, p + unit(axis) * off, axis, radius, th, mat)


def arm(c, sh, el, hd, sx, gem, index):
    a, b, d = v(sh[0] * sx, sh[1], sh[2]), v(el[0] * sx, el[1], el[2]), v(hd[0] * sx, hd[1], hd[2])
    ctrl = b * 2 - (a + d) / 2
    ctrl = b + (ctrl - b) * 0.55
    tube(c, a, ctrl, d, 2.15, 0.95, SKIN, 16, 0.25)
    c.sphere(a, 2.3, SKIN)
    bracelet(c, a, ctrl, d, 0.2, 2.25, gem)
    bracelet(c, a, ctrl, d, 0.9, 1.25, gem)
    point = d - bez(a, ctrl, d, 0.88)
    hand(c, d, point, sx)
    HANDS.append((d + unit(point) * 7.2, index))


def draw(c):
    HANDS.clear()
    # hair: a mass, then braids with gold beads
    c.capsule(v(0, -3.4, 50), v(0, -5, 34), 6.6, 5.6, HAIR)
    for sx in (-1, 1):
        for i in range(5):
            x = 3.2 + i * 0.95
            a, b, d = v(x * sx, -1.0 - i * 0.3, 52 - i * 0.5), v((x + 2.2) * sx, -0.5, 45), v((x + 0.9 + i * 0.5) * sx, 1.0 - i * 0.6, 33 + i * 1.3)
            tube(c, a, b, d, 0.85, 0.6, HAIR, 14)
            for t in (0.82, 0.95):
                c.sphere(bez(a, b, d, t) + v(0, 0.3, 0), 0.72, GOLD)
    # three pairs
    arm(c, (5.6, -0.5, 40.8), (15.5, -2.0, 43.5), (20.0, 0.0, 55.5), -1, TURQ, 0)
    arm(c, (5.6, -0.5, 40.8), (15.5, -2.0, 43.5), (20.0, 0.0, 55.5), 1, TURQ, 1)
    arm(c, (6.0, -0.5, 38.0), (16.5, -1.0, 34.0), (24.5, 2.0, 38.5), -1, LAPIS, 2)
    arm(c, (6.0, -0.5, 38.0), (16.5, -1.0, 34.0), (24.5, 2.0, 38.5), 1, LAPIS, 3)
    arm(c, (5.2, -0.5, 35.4), (13.0, 0.5, 25.5), (20.0, 3.5, 21.5), -1, CARN, 4)
    arm(c, (5.2, -0.5, 35.4), (13.0, 0.5, 25.5), (20.0, 3.5, 21.5), 1, CARN, 5)
    # torso: straight and slim, neither one thing nor the other
    tube(c, v(0, 0, 27), v(0, 0.2, 32), v(0, 0, 38), 3.5, 4.3, SKIN, 10)
    c.capsule(v(-3.4, 0, 39), v(3.4, 0, 39), 3.0, 3.0, SKIN)
    # pleated robe
    for i in range(27):
        a = -1.62 + i * 3.24 / 26
        top = v(math.sin(a) * 3.9, math.cos(a) * 3.4, 27.0)
        mid = v(math.sin(a) * 4.9, math.cos(a) * 4.2, 17.0)
        low = v(math.sin(a) * 8.6, math.cos(a) * 6.6, 1.5)
        tube(c, top, mid, low, 0.62, 1.05, LINEN if i % 2 else LINEN_D, 14)
        c.sphere(low + v(0, 0.3, -0.3), 1.05, GOLD)
    c.capsule(v(0, -1.5, 27), v(0, -1.5, 3), 3.6, 7.0, LINEN_D)
    # beaded girdle
    for row, (mat, r, z) in enumerate(((GOLD, 0.85, 28.6), (LAPIS, 0.7, 27.2), (GOLD, 0.8, 25.9))):
        for a in np.linspace(-1.55, 1.55, 25):
            c.sphere(v(math.sin(a) * 4.5, math.cos(a) * 4.1, z - (1 - math.cos(a)) * -0.4), r, mat)
    for sx, mat in ((-1, LAPIS), (1, LAPIS)):
        tube(c, v(2.4 * sx, 4.8, 25.5), v(3.6 * sx, 6.4, 17), v(4.6 * sx, 7.4, 7), 0.75, 1.0, mat, 12)
        for k in range(6):
            t = k / 5
            c.sphere(bez(v(2.4 * sx, 5.3, 25.5), v(3.6 * sx, 7.0, 17), v(4.6 * sx, 8.2, 7), t), 0.55, GOLD)
    # central arm, straight down the middle, bearing the ankh
    a, b, d = v(0, 3.6, 36.0), v(0, 9.0, 28), v(0, 11.0, 19.5)
    tube(c, a, b, d, 2.0, 0.95, SKIN, 18, 0.2)
    bracelet(c, a, b, d, 0.28, 2.1, TURQ)
    bracelet(c, a, b, d, 0.9, 1.25, TURQ)
    hand(c, d, v(0, 0.35, -1), 1)
    HANDS.append((v(0, 13.5, 6.0), 6))
    c.capsule(v(0, 12.8, 16.5), v(0, 12.8, 6.5), 0.62, 0.62, GOLD)
    c.capsule(v(-3.0, 12.8, 14.2), v(3.0, 12.8, 14.2), 0.66, 0.66, GOLD)
    for k in range(20):
        a0, a1 = k / 20 * 2 * math.pi, (k + 1) / 20 * 2 * math.pi
        c.capsule(v(math.cos(a0) * 1.9, 12.8, 17.4 + math.sin(a0) * 2.7), v(math.cos(a1) * 1.9, 12.8, 17.4 + math.sin(a1) * 2.7), 0.55, 0.55, GOLD)
    # broad collar, row on row of beads
    for mat, r, y, br in ((GOLD, 6.6, 4.1, 0.62), (TURQ, 5.8, 4.5, 0.52), (CARN, 5.1, 4.8, 0.45), (LAPIS, 4.3, 5.0, 0.52), (GOLD, 3.4, 5.0, 0.45)):
        for a in np.linspace(-1.5, 1.5, int(r * 5.2)):
            p = v(math.sin(a) * r * 1.05, y - abs(math.sin(a)) * 1.2, 42.2 - math.cos(a) * r * 0.85)
            c.sphere(p, br, mat)
    for a in np.linspace(-1.2, 1.2, 15):
        p = v(math.sin(a) * 7.4, 3.8 - abs(math.sin(a)), 42.2 - math.cos(a) * 6.4)
        c.capsule(p, p + v(math.sin(a) * 0.5, 0.2, -1.1), 0.22, 0.5, GOLD)
    # neck and face
    tube(c, v(0, 0, 41), v(0, 0.2, 43.5), v(0, 0.4, 46), 1.75, 1.6, SKIN, 6)
    c.capsule(v(0, 0.4, 49.8), v(0, 1.0, 47.6), 4.15, 3.0, SKIN)
    c.capsule(v(0, 1.6, 47.2), v(0, 2.6, 45.9), 2.2, 1.15, SKIN)
    for sx in (-1, 1):
        c.capsule(v(2.2 * sx, 2.4, 48.6), v(1.2 * sx, 2.9, 46.9), 1.5, 1.0, SKIN)
    # nose and mouth
    c.capsule(v(0, 4.45, 49.6), v(0, 5.0, 48.0), 0.34, 0.5, SKIN)
    for sx in (-1, 1):
        c.capsule(v(0, 4.65, 46.62), v(1.05 * sx, 4.2, 46.85), 0.36, 0.12, LIP)
        c.capsule(v(0, 4.55, 46.2), v(0.8 * sx, 4.2, 46.5), 0.4, 0.16, LIP)
    # almond eyes lined with kohl
    for sx in (-1, 1):
        e = lambda x, z, y=4.7: v(x * sx, y, z)
        c.capsule(e(1.0, 49.35), e(2.5, 49.5), 0.42, 0.34, WHITE)
        c.sphere(e(1.75, 49.45, 5.0), 0.43, IRIS)
        c.sphere(e(1.75, 49.45, 5.45), 0.19, INK)
        c.sphere(e(1.62, 49.62, 5.6), 0.08, WHITE)
        for p, q in ((e(0.6, 49.2), e(1.6, 49.92, 4.9)), (e(1.6, 49.92, 4.9), e(2.7, 49.72)), (e(2.6, 49.55), e(3.8, 49.95, 3.9)),
                     (e(0.6, 49.2), e(1.7, 48.98, 4.9)), (e(1.7, 48.98, 4.9), e(2.7, 49.5))):
            c.capsule(p, q, 0.17, 0.17, INK)
        tube(c, e(0.7, 50.5), e(2.0, 51.2, 5.0), e(3.7, 50.6, 3.7), 0.24, 0.12, INK, 8)
        c.sphere(v(4.5 * sx, 1.2, 47.6), 0.6, SKIN)
        for k in range(3):
            c.sphere(v((4.7 + k * 0.05) * sx, 1.9, 46.6 - k * 1.05), 0.55 - k * 0.04, GOLD if k != 1 else TURQ)
    c.sphere(v(0, 4.55, 51.6), 0.4, GOLD)
    c.sphere(v(0, 4.8, 51.6), 0.22, CARN)
    # hair over the brow, diadem
    c.capsule(v(-1.6, -1.2, 52.6), v(1.6, -1.2, 52.6), 3.7, 3.7, HAIR)
    for a in np.linspace(-1.4, 1.4, 27):
        c.sphere(v(math.sin(a) * 4.5, math.cos(a) * 4.3, 52.6), 0.62, GOLD)
        c.sphere(v(math.sin(a) * 4.4, math.cos(a) * 4.3, 53.5), 0.34, LAPIS)
    # crown: two ribbed plumes, the white-gold bulb, ram's horns, solar disc, cobra
    for sx in (-1, 1):
        spine = (v(2.6 * sx, -1.4, 54), v(6.4 * sx, -1.6, 61), v(4.6 * sx, -1.2, 70))
        for k in range(22):
            t = k / 21
            p = bez(*spine, t)
            wide = 0.9 + 1.9 * math.sin(min(1, t * 1.15) * math.pi) ** 0.7
            c.capsule(p, p + v(sx * wide, -0.2, 1.3), 0.62, 0.25, TURQ if k % 3 else LAPIS)
        tube(c, *spine, 0.55, 0.3, GOLD, 16)
        tube(c, v(1.8 * sx, 1.0, 54.6), v(8.0 * sx, 1.0, 53.2), v(9.6 * sx, 1.0, 56.6), 1.0, 0.45, GOLD_D, 16)
        tube(c, v(9.6 * sx, 1.0, 56.6), v(9.9 * sx, 1.0, 59.0), v(8.0 * sx, 1.2, 58.2), 0.45, 0.15, GOLD_D, 8)
    tube(c, v(0, 0, 54), v(0, 0, 60), v(0, 0, 67), 3.0, 1.15, GOLD, 16, 0.7)
    for z, r in ((55.2, 3.35), (57.0, 3.3)):
        ring(c, v(0, 0, z), v(0, 0, 1), r, 0.34, LAPIS, 22)
    c.sphere(v(0, 0, 68.2), 1.5, GOLD)
    c.sphere(v(0, 3.6, 58.6), 2.25, CARN)
    ring(c, v(0, 4.4, 58.6), v(0, 1, 0), 2.6, 0.4, GOLD, 26)
    tube(c, v(0, 4.6, 53.2), v(-1.2, 6.0, 54.8), v(0, 5.6, 56.2), 0.55, 0.45, GOLD, 8)
    c.capsule(v(0, 5.7, 56.2), v(0, 6.3, 55.9), 0.75, 0.35, GOLD)
