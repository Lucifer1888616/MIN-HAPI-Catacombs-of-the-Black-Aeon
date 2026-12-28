"""A close-up figure of the game's Prophet Moshe Reed (a character drawing, not a
likeness of anyone), built with the same parts as the cover goddess."""
import math
from painter import *
from goddess import tube, hand, ring, GOLD

v = m.v
ROBE = raster.ramp((112, 78, 50), 1.15)
ROBE_D = raster.ramp((82, 56, 40), 1.1)
CLOTH = raster.ramp((214, 204, 178), 1.0)
FACE = raster.ramp((178, 128, 96), 1.05)
WHITE_HAIR = raster.ramp((205, 202, 196), 1.0)
WHITE_SHADE = raster.ramp((165, 162, 160), 1.0)
WOOD = raster.ramp((104, 70, 42), 1.2)
INK = raster.ramp((30, 20, 18), 0.4)
TURQ = raster.ramp((40, 170, 160), 1.2)


def draw(c):
    # robe in folds, and the pale mantle over one shoulder
    for i in range(29):
        a = -1.7 + i * 3.4 / 28
        tube(c, v(math.sin(a) * 6.2, math.cos(a) * 4.0, 39), v(math.sin(a) * 6.0, math.cos(a) * 4.6, 24),
             v(math.sin(a) * 9.6, math.cos(a) * 6.6, 1.5), 1.0, 1.5, ROBE if i % 2 else ROBE_D, 14)
    c.capsule(v(0, -1.5, 38), v(0, -1.5, 4), 5.6, 8.0, ROBE_D)
    for k in range(6):
        tube(c, v(-6.8 + k * 0.5, 2.0, 40.5 - k * 0.2), v(-0.5 + k * 0.4, 7.4, 31), v(5.4 + k * 0.55, 5.2, 14 + k * 0.6), 0.75, 0.95, CLOTH, 20)
    for a in [x / 12 - 1.2 for x in range(30)]:
        c.sphere(v(math.sin(a) * 6.3, math.cos(a) * 5.3, 25.5), 0.75, GOLD)
    # left arm raised in blessing, right hand on the staff
    for sx, elbow, wrist in ((-1, v(-13.5, 2, 32), v(-13.0, 8, 43)), (1, v(13.0, 2, 29), v(12.2, 7, 31))):
        tube(c, v(6.6 * sx, 0, 39.5), elbow, wrist, 2.9, 2.2, ROBE, 24)
        ring(c, wrist, wrist - elbow, 2.0, 0.5, GOLD, 18)
    old = __import__("goddess")
    skin, old.SKIN = old.SKIN, FACE
    hand(c, v(-13.0, 8, 43), v(0.12, 0.1, 1), -1)
    hand(c, v(12.2, 7, 31), v(0.3, 0.3, -0.1), 1)
    old.SKIN = skin
    c.capsule(v(13.8, 8, 2), v(13.8, 8, 56), 0.85, 0.85, WOOD)
    ring(c, v(13.8, 8, 59.5), v(0, 1, 0), 3.4, 0.7, GOLD, 30)
    c.sphere(v(13.8, 8, 59.5), 1.7, TURQ)
    # head
    c.capsule(v(0, 0.3, 46.5), v(0, 0.6, 49.5), 3.9, 4.1, FACE)
    c.capsule(v(0, 4.3, 48.6), v(0, 5.0, 46.8), 0.45, 0.75, FACE)
    for sx in (-1, 1):
        c.sphere(v(1.55 * sx, 4.25, 48.7), 0.5, INK)
        c.sphere(v(1.45 * sx, 4.75, 48.9), 0.13, CLOTH)
        tube(c, v(0.6 * sx, 4.5, 50.4), v(1.8 * sx, 4.8, 50.7), v(3.1 * sx, 3.7, 49.8), 0.42, 0.25, WHITE_HAIR, 8)
    # hair to the shoulders, and a long beard strand by strand
    c.capsule(v(0, -1.4, 50.6), v(0, -2.0, 47), 4.5, 4.4, WHITE_SHADE)
    for sx in (-1, 1):
        for i in range(6):
            tube(c, v((2.4 + i * 0.35) * sx, -0.5 - i * 0.3, 52), v((5.3 + i * 0.2) * sx, -0.3, 47), v((4.2 + i * 0.6) * sx, 1.5 - i * 0.6, 40 + i), 0.75, 0.4,
                 WHITE_HAIR if i % 2 else WHITE_SHADE, 14)
    for i in range(25):
        x = -3.0 + i * 0.25
        depth = math.cos(x * 0.45)
        tube(c, v(x, 3.6 * depth + 0.3, 46.0 - (1 - depth) * -1.0), v(x * 1.15, 6.2 * depth, 41), v(x * 0.45, 6.0 * depth, 33.5 + abs(x) * 1.7), 0.62, 0.2,
             WHITE_HAIR if i % 3 else WHITE_SHADE, 14)
    for sx in (-1, 1):
        tube(c, v(0.2 * sx, 4.9, 46.0), v(2.0 * sx, 5.4, 46.0), v(3.3 * sx, 4.2, 43.6), 0.62, 0.2, WHITE_HAIR, 10)
