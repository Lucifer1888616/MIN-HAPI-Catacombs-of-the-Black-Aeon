"""High-resolution, smoothly lit version of the game's sprite rasteriser."""
import math, sys
import numpy as np
from PIL import Image
from pathlib import Path
sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
import raster, models as m, models_act4, models_act5

RIM_L = np.array([40, 255, 170], np.float32)
RIM_R = np.array([255, 150, 60], np.float32)
SHINY = {}


def shiny(mat, amount):
    SHINY[mat.tobytes()] = amount


for mt, a in ((m.GOLD, 1.0), (m.STEEL, 0.9), (m.DARKSTEEL, 0.6), (m.GREEN, 0.22), (m.TURQ, 0.8), (m.LAPIS, 0.5)):
    shiny(mt, a)


class Painter(raster.Canvas):
    def __init__(self, *a, rim=(1.0, 1.0), **k):
        super().__init__(*a, **k)
        self.rim = rim

    def _paint(self, win, mask, depth, ndl, mat, nx, nz, alpha):
        z = self.z[win]
        put = mask & (depth > z)
        if not put.any():
            return
        t = np.clip((ndl[put] * 0.66 + 0.40) * 4.0, 0, 3.999)
        i = t.astype(np.int32)
        f = (t - i)[:, None]
        col = mat[i] * (1 - f) + mat[i + 1] * f
        gloss = SHINY.get(mat.tobytes(), 0.06)
        col = col + (np.clip(ndl[put], 0, 1) ** 14 * gloss * 190)[:, None]
        edge = np.clip(1 - nz[put], 0, 1) ** 2.2
        side = nx[put]
        col = col + (edge * np.clip(-side, 0, 1) * 0.55 * self.rim[0])[:, None] * RIM_L
        col = col + (edge * np.clip(side, 0, 1) * 0.55 * self.rim[1])[:, None] * RIM_R
        view = self.rgb[win]
        view[put] = col
        self.rgb[win] = view
        a = self.a[win]
        a[put] = alpha
        self.a[win] = a
        z = z.copy()
        z[put] = depth[put]
        self.z[win] = z

    def capsule(self, p0, p1, r0, r1, mat, alpha=1.0):
        x0, y0, d0 = self.project(p0)
        x1, y1, d1 = self.project(p1)
        r0s, r1s = r0 * self.s, r1 * self.s
        pad = max(r0s, r1s) + 2
        lx, hx = max(0, int(min(x0, x1) - pad)), min(self.w, int(max(x0, x1) + pad) + 1)
        ly, hy = max(0, int(min(y0, y1) - pad)), min(self.h, int(max(y0, y1) + pad) + 1)
        if lx >= hx or ly >= hy:
            return
        win = (slice(ly, hy), slice(lx, hx))
        xx, yy = self.xx[win], self.yy[win]
        dx, dy = x1 - x0, y1 - y0
        L2 = dx * dx + dy * dy
        if L2 < 1e-6:
            t = np.full_like(xx, 1.0 if d1 > d0 else 0.0)
        else:
            t = np.clip(((xx - x0) * dx + (yy - y0) * dy) / L2, 0, 1)
        rr = np.maximum(r0s + (r1s - r0s) * t, 0.55)
        ox, oy = xx - (x0 + dx * t), yy - (y0 + dy * t)
        d2 = ox * ox + oy * oy
        mask = d2 <= rr * rr
        nz = np.sqrt(np.maximum(rr * rr - d2, 0)) / rr
        nx, ny = ox / rr, -oy / rr
        L = raster.LIGHT
        ndl = nx * L[0] + ny * L[2] + nz * L[1]
        self._paint(win, mask, d0 + (d1 - d0) * t + nz * rr / self.s, ndl, mat, nx, nz, alpha)

    def _write(self, mask, depth, ndl, mat, alpha=1.0):  # flat polygons
        win = (slice(None), slice(None))
        flat = np.zeros_like(depth)
        self._paint(win, mask, depth, ndl, mat, flat, flat + 1, alpha)

    def render(self):
        rgb = self.rgb.clip(0, 255)
        return Image.fromarray(np.dstack([rgb, self.a * 255]).astype(np.uint8), "RGBA")


def figure(draw, width, height, scale, ax, ay, facing=2, rim=(1.0, 1.0), ss=2):
    """Draws a model supersampled, then reduces it for clean edges."""
    c = Painter(width * ss, height * ss, ax * ss, ay * ss, scale * ss, facing, rim=rim)
    draw(c)
    return c.render().resize((width, height), Image.LANCZOS)
