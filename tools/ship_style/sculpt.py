"""Small metal sculptor for The Relay's UI. Shapes are signed distances (positive
inside, in 1x px); the tallest solid at a pixel wins, the height map gives the
normals, and one fixed light from the top left shades it. Renders at SS per px and
gives the picture at 2 px per design px. Nothing but numpy and Pillow.

    c = Canvas(120, 80)
    c.solid(c.cbox(2, 2, 118, 78, 14), STEEL, base=0, rise=4, bevel=5)
    c.glow(c.cbox(30, 10, 60, 13, 1), CYAN, 1.0, spread=6)
    rgb, alpha = c.pixels()
"""
import numpy as np
SS = 4
def hexc(h):
    h = h.lstrip('#'); return np.array([int(h[i:i+2], 16) for i in (0, 2, 4)], float) / 255
STEEL = hexc('5D6C92'); STEEL_HI = hexc('8392BC'); STEEL_DK = hexc('333F5E'); GUN = hexc('232D45')
GLASS = hexc('0E1526'); WELL = hexc('0A101D'); CYAN = hexc('4FC3F7'); ICE = hexc('BFEBFF')
VIOLET = hexc('8F72E0'); GOLD = hexc('FFD54F'); BAD = hexc('FF5A52'); GOOD = hexc('6BF08A'); LINE = hexc('05080F')

def blur(a, r):
    """Gaussian blur, separable, radius in 1x px."""
    s = max(r * SS, .01); n = int(s * 3) + 1
    k = np.exp(-.5 * (np.arange(-n, n + 1) / s) ** 2); k /= k.sum()
    for ax in (0, 1):
        p = np.pad(a, [(n, n) if i == ax else (0, 0) for i in range(a.ndim)], mode='edge')
        a = np.apply_along_axis(lambda v: np.convolve(v, k, 'valid'), ax, p)
    return a

class Canvas:
    def __init__(self, w, h):
        self.w, self.h = w, h
        self.y, self.x = np.mgrid[0:h*SS, 0:w*SS].astype(float)
        self.x = (self.x + .5) / SS; self.y = (self.y + .5) / SS
        z = np.zeros_like(self.x)
        self.hgt = z - 1e3; self.alb = np.zeros(z.shape + (3,)); self.a = z.copy()
        self.metal = z.copy(); self.emit = np.zeros(z.shape + (3,)); self.halo = np.zeros(z.shape + (3,))
    # ---- shapes: positive inside
    def cbox(self, x0, y0, x1, y1, c=0):
        """Box with cut corners. c = one size, or (tl, tr, br, bl)."""
        if np.isscalar(c): c = (c,) * 4
        x, y = self.x, self.y; r = np.sqrt(.5)
        d = np.minimum.reduce([x - x0, x1 - x, y - y0, y1 - y])
        for s, v in ((c[0], x - x0 + y - y0), (c[1], x1 - x + y - y0), (c[2], x1 - x + y1 - y), (c[3], x - x0 + y1 - y)):
            if s: d = np.minimum(d, (v - s) * r)
        return d
    def poly(self, pts):
        """Convex polygon, clockwise on screen."""
        d = np.full_like(self.x, 1e9)
        for (ax, ay), (bx, by) in zip(pts, pts[1:] + pts[:1]):
            L = np.hypot(bx - ax, by - ay)
            d = np.minimum(d, ((bx - ax) * (self.y - ay) - (by - ay) * (self.x - ax)) / L)
        return d
    def circle(self, cx, cy, r): return r - np.hypot(self.x - cx, self.y - cy)
    # ---- layers
    def solid(self, d, color, base=0., rise=3., bevel=3., metal=1., outline=0., alpha=1.):
        """A raised block: top at base+rise, sides sloping over `bevel` px."""
        if outline: self.solid(d + outline, LINE, base - 2, .1, .1, 0)
        t = np.clip(d / max(bevel, .01), 0, 1)
        self._put(d, base + rise * t, color, metal, alpha)
    def cut(self, d, color, depth=2., bevel=1.5, metal=0., alpha=1.):
        """Sinks a groove or well into what is already there."""
        m = d > 0; t = np.clip(d / max(bevel, .01), 0, 1)
        cov = m.astype(float)
        self.hgt = np.where(m, self.hgt - depth * t, self.hgt)
        self.alb = np.where(m[..., None], color, self.alb)
        self.metal = np.where(m, metal, self.metal); self.a = np.where(m, alpha, self.a)
    def _put(self, d, h, color, metal, alpha):
        m = (d > 0) & (h >= self.hgt)
        self.hgt = np.where(m, h, self.hgt); self.alb = np.where(m[..., None], color, self.alb)
        self.metal = np.where(m, metal, self.metal); self.a = np.where(m, alpha, self.a)
    def tint(self, d, color, k):
        m = np.clip(d * SS, 0, 1)[..., None] * k
        self.alb = self.alb * (1 - m) + np.asarray(color) * m
    def shade_y(self, d, top, bottom, y0, y1):
        """Vertical color gradient inside d."""
        t = np.clip((self.y - y0) / (y1 - y0), 0, 1)[..., None]
        self.alb = np.where((d > 0)[..., None], np.asarray(top) * (1 - t) + np.asarray(bottom) * t, self.alb)
    def light(self, d, color, k=1., spread=0., halo=.5):
        """A lamp: lit shape with a halo over what is around it."""
        m = np.clip(d * SS + .5, 0, 1)
        core = np.asarray(color) * .75 + .25 * np.minimum(1, np.asarray(color) * 1.6)
        self.emit = np.maximum(self.emit, m[..., None] * core * k)
        if spread: self.halo += blur(m, spread)[..., None] * np.asarray(color) * k * halo
    def image(self, outer=None):
        H = self.hgt.copy(); H[H < -900] = H[H > -900].min() - 2
        H = blur(H, .22)                       # softens facet edges a touch
        gy, gx = np.gradient(H, 1 / SS)
        n = np.stack([-gx, -gy, np.ones_like(H) * 1.15], -1); n /= np.linalg.norm(n, axis=-1, keepdims=True)
        L = np.array([-.35, -.72, .60]); L /= np.linalg.norm(L)
        dif = np.clip(n @ L, 0, 1)
        half = L + np.array([0, 0, 1.]); half /= np.linalg.norm(half)
        spec = np.clip(n @ half, 0, 1) ** 26
        sky = .5 - .5 * n[..., 1]              # cool light from above, dark below
        ao = np.clip(1 - (blur(H, 2.2) - H) * .13, .45, 1.12)
        m = self.metal[..., None]
        lit = self.alb * (.30 + .95 * dif + .30 * sky)[..., None] * ao[..., None]
        flat = self.alb * ao[..., None]
        rgb = lit * m + flat * (1 - m) + (spec * .30)[..., None] * m * np.array([.82, .9, 1.])
        a = self.a
        rgb = 1 - (1 - np.clip(rgb, 0, 1)) * (1 - np.clip(self.halo, 0, 1))
        e = self.emit; em = e.max(-1, keepdims=True)
        rgb = rgb * (1 - np.clip(em, 0, 1)) + e
        ha = np.clip(self.halo.max(-1), 0, 1); a = np.maximum(a, np.where(a > 0, a, ha))
        return np.clip(rgb, 0, 1), np.clip(a, 0, 1)
    def pixels(self):
        """The finished picture at 2 px per design px: (rgb, alpha), 0 to 1."""
        rgb, a = self.image(); f = SS // 2; h, w = a.shape
        A = a.reshape(h//f, f, w//f, f).mean((1, 3))
        C = (rgb * a[..., None]).reshape(h//f, f, w//f, f, 3).mean((1, 3)) / np.maximum(A, 1e-4)[..., None]
        return C, A
    def lamps(self):
        """Only the lamps and their halo, as white with alpha, so the game can
        give them any color."""
        v = np.clip(np.maximum(self.emit.max(-1), self.halo.max(-1)), 0, 1); f = SS // 2; h, w = v.shape
        A = v.reshape(h//f, f, w//f, f).mean((1, 3)); return np.ones(A.shape + (3,)), A
