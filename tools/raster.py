"""Tiny orthographic pseudo-3D rasteriser used to pre-render sprites.

Local model space: x = character's right, y = forward, z = up.
View space: X = screen right, Y = ground axis toward the viewer, Z = up.
The camera looks down 30 degrees, which matches a 2:1 isometric floor.
"""
import math
import numpy as np
from PIL import Image

COS = math.cos(math.radians(30))
SIN = 0.5
LIGHT = np.array([-0.55, 0.45, 0.70])
LIGHT /= np.linalg.norm(LIGHT)


def ramp(rgb, spread=1.0):
    """Five-step hue-shifted ramp: cool shadows, warm highlights."""
    r, g, b = rgb
    steps = [(0.30, -6, -4, 14), (0.52, -3, -2, 8), (0.78, 0, 0, 2), (1.0, 4, 2, 0), (1.28, 14, 10, 0)]
    out = []
    for mul, dr, dg, db in steps:
        m = 1.0 + (mul - 1.0) * spread
        out.append((min(255, max(0, r * m + dr)), min(255, max(0, g * m + dg)), min(255, max(0, b * m + db))))
    return np.array(out, dtype=np.float32)


class Canvas:
    def __init__(self, w, h, ax, ay, scale=1.0, facing=2):
        self.w, self.h, self.ax, self.ay, self.s = w, h, ax, ay, scale
        self.rgb = np.zeros((h, w, 3), np.float32)
        self.a = np.zeros((h, w), np.float32)
        self.z = np.full((h, w), -1e9, np.float32)
        ang = facing * math.pi / 4.0
        fx, fy = math.cos(ang), math.sin(ang) / SIN
        n = math.hypot(fx, fy)
        self.f = (fx / n, fy / n)
        self.r = (-self.f[1], self.f[0])
        yy, xx = np.mgrid[0:h, 0:w]
        self.xx = xx.astype(np.float32) + 0.5
        self.yy = yy.astype(np.float32) + 0.5

    # ---- transforms
    def view(self, p):
        x, y, z = p
        return (x * self.r[0] + y * self.f[0], x * self.r[1] + y * self.f[1], z)

    def project(self, p):
        X, Y, Z = self.view(p)
        sx = self.ax + X * self.s
        sy = self.ay + (Y * SIN - Z * COS) * self.s
        depth = Y * COS + Z * SIN
        return sx, sy, depth

    # ---- primitives
    def _write(self, mask, depth, ndl, mat, alpha=1.0):
        win = mask & (depth > self.z)
        if not win.any():
            return
        noise = ((self.xx * 7 + self.yy * 13) % 5 - 2) * 0.025
        idx = np.clip(((ndl + noise) * 0.62 + 0.42) * 4.6, 0, 4).astype(np.int32)
        self.rgb[win] = mat[idx[win]]
        self.a[win] = alpha
        self.z[win] = depth[win]

    def capsule(self, p0, p1, r0, r1, mat, alpha=1.0):
        x0, y0, d0 = self.project(p0)
        x1, y1, d1 = self.project(p1)
        r0s, r1s = r0 * self.s, r1 * self.s
        dx, dy = x1 - x0, y1 - y0
        L2 = dx * dx + dy * dy
        if L2 < 1e-6:
            t = np.full_like(self.xx, 1.0 if d1 > d0 else 0.0)
        else:
            t = np.clip(((self.xx - x0) * dx + (self.yy - y0) * dy) / L2, 0, 1)
        cx, cy = x0 + dx * t, y0 + dy * t
        rr = np.maximum(r0s + (r1s - r0s) * t, 0.55)
        ox, oy = self.xx - cx, self.yy - cy
        d2 = ox * ox + oy * oy
        mask = d2 <= rr * rr
        nz = np.sqrt(np.maximum(rr * rr - d2, 0)) / rr
        nx, ny = ox / rr, -oy / rr
        ndl = nx * LIGHT[0] + ny * LIGHT[2] + nz * LIGHT[1]
        depth = d0 + (d1 - d0) * t + nz * rr / self.s
        self._write(mask, depth, ndl, mat, alpha)

    def sphere(self, p, r, mat, alpha=1.0):
        self.capsule(p, p, r, r, mat, alpha)

    def poly(self, pts, mat, bias=0.0, shade=None, alpha=1.0):
        """Convex or concave flat polygon with planar depth."""
        pr = [self.project(p) for p in pts]
        inside = np.zeros((self.h, self.w), bool)
        n = len(pr)
        for i in range(n):
            x0, y0, _ = pr[i]
            x1, y1, _ = pr[(i + 1) % n]
            if y0 == y1:
                continue
            cond = ((y0 > self.yy) != (y1 > self.yy)) & (self.xx < (x1 - x0) * (self.yy - y0) / (y1 - y0) + x0)
            inside ^= cond
        A = np.array([[p[0], p[1], 1] for p in pr])
        d = np.array([p[2] for p in pr])
        coef = np.linalg.lstsq(A, d, rcond=None)[0]
        depth = (coef[0] * self.xx + coef[1] * self.yy + coef[2] + bias).astype(np.float32)
        if shade is None:
            v = [np.array(self.view(p)) for p in pts[:3]]
            nrm = np.cross(v[1] - v[0], v[2] - v[0])
            ln = np.linalg.norm(nrm)
            nrm = nrm / ln if ln > 0 else np.array([0, 1, 0])
            if nrm[1] * COS + nrm[2] * SIN < 0:
                nrm = -nrm
            shade = float(nrm[0] * LIGHT[0] + nrm[1] * LIGHT[1] + nrm[2] * LIGHT[2])
        self._write(inside, depth, np.full_like(depth, shade), mat, alpha)

    # ---- output
    def image(self, outline=True, holdout=None):
        rgb, a = self.rgb.copy(), self.a.copy()
        if holdout is not None:
            a[self.z < holdout - 0.6] = 0
        if outline:
            solid = a > 0
            grow = np.zeros_like(solid)
            grow[1:] |= solid[:-1]
            grow[:-1] |= solid[1:]
            grow[:, 1:] |= solid[:, :-1]
            grow[:, :-1] |= solid[:, 1:]
            edge = grow & ~solid
            if holdout is not None:
                edge &= holdout < -1e8
            rgb[edge] = (14, 9, 16)
            a[edge] = 0.92
        out = np.dstack([rgb, a * 255]).clip(0, 255).astype(np.uint8)
        return Image.fromarray(out, "RGBA")
