"""Paints the ground and wall sheets every map's shaders read
(map/map_paint.gd): art/map/surfaces.png, a stack of seamless 1024 px tiles.

  python3 -I tools/map_look/bake_surfaces.py art/map [layer ...]

Each tile holds, 8 bits per channel:
  R, G  the surface's tilt along x and z (0.5 is flat)
  B     painted light and dark (0.5 is the map's own color)
  A     where the second color shows: rust, dust, stones, growth, bare metal
Layers, in order: see LAYERS. Everything is painted with brush dabs, large
to small, and then worked over with scratches, chips, cracks and stones, so
it reads as painted art and not as noise. Needs numpy, scipy and Pillow.
With layer names only those are painted, as previews in /tmp/surf.
"""
import os
import sys

import numpy as np
from PIL import Image
from scipy import ndimage as nd

N = 1024


def blur(a, s):
    return nd.gaussian_filter(a, s, mode="wrap")


def level(a, lo=1, hi=99):
    p, q = np.percentile(a, [lo, hi])
    return np.clip((a - p) / (q - p), 0, 1)


def smooth(a, b, x):
    t = np.clip((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


def clouds(rng, first, octaves=4, fall=0.5, stretch=1.0):
    """Seamless soft noise, `first` pixels across at its largest."""
    out = np.zeros((N, N))
    for i in range(octaves):
        s = first / 2 ** i / 2.5
        a = nd.gaussian_filter(rng.standard_normal((N, N)), (s, s * stretch), mode="wrap")
        out += a / a.std() * fall ** i
    return level(out)


def warp(a, rng, size, amount):
    dx = (clouds(rng, size, 2) - 0.5) * amount * 2
    dy = (clouds(rng, size, 2) - 0.5) * amount * 2
    y, x = np.mgrid[0:N, 0:N].astype(float)
    return nd.map_coordinates(a, [y + dy, x + dx], order=1, mode="grid-wrap")


class Brush:
    """A flat bristle brush: `long` by `wide` pixels, with a torn far end."""

    def __init__(self, rng, long, wide, kinds=10, turns=24):
        self.turns = turns
        r = int(np.ceil(np.hypot(long, wide) / 2)) + 2
        self.r = r
        y, x = np.mgrid[-r:r + 1, -r:r + 1].astype(float)
        self.masks = []
        for _ in range(kinds):
            hairs = nd.gaussian_filter1d(rng.standard_normal(4 * r + 8), 1.0)
            hairs = hairs / hairs.std()
            ends = nd.gaussian_filter1d(rng.standard_normal(4 * r + 8), 1.4) * long * 0.22
            row = []
            for k in range(turns):
                a = np.pi * 2 * k / turns
                u = x * np.cos(a) + y * np.sin(a)
                v = -x * np.sin(a) + y * np.cos(a)
                vi = np.clip((v + 2 * r).astype(int), 0, 4 * r + 7)
                side = smooth(wide / 2 + 0.7, wide / 2 - 0.7, np.abs(v))
                tail = smooth(long / 2 + ends[vi], long / 2 - long * 0.3 + ends[vi], u)
                head = smooth(-long / 2 - 0.7, -long / 2 + 0.7, u)
                row.append(side * tail * head * np.clip(0.82 + 0.2 * hairs[vi], 0, 1))
            self.masks.append(row)

    def dab(self, img, cy, cx, turn, value, strength, rng):
        m = self.masks[rng.integers(len(self.masks))][int(turn / (2 * np.pi) * self.turns) % self.turns] * strength
        ys = np.arange(cy - self.r, cy + self.r + 1) % N
        xs = np.arange(cx - self.r, cx + self.r + 1) % N
        s = np.ix_(ys, xs)
        img[s] = img[s] * (1 - m) + value * m


def painted(rng, target, sizes, turn, jitter=0.05, spread=0.35, cover=1.6, strength=0.85):
    """`target` redone in brush dabs, one pass per (long, wide) in `sizes`.
    `turn` gives each dab's direction: a number or a picture of angles."""
    img = blur(target, 14)
    for long, wide in sizes:
        b = Brush(rng, long, wide)
        soft = blur(target, max(wide * 0.3, 0.6))
        for _ in range(int(N * N / (long * wide) * cover)):
            cy, cx = rng.integers(N), rng.integers(N)
            t = turn if np.isscalar(turn) else turn[cy, cx]
            b.dab(img, cy, cx, t + rng.normal(0, spread) + (np.pi if rng.random() < 0.5 else 0), soft[cy, cx] + rng.normal(0, jitter), strength, rng)
    return img


def line(shape_pts, width):
    """How much each pixel is on the polyline (1 on it, soft edge), wrapped."""
    out = np.zeros((N, N))
    for (y0, x0, w0), (y1, x1, w1) in zip(shape_pts, shape_pts[1:]):
        r = int(max(w0, w1) * width + 3)
        ya, yb = int(min(y0, y1)) - r, int(max(y0, y1)) + r + 1
        xa, xb = int(min(x0, x1)) - r, int(max(x0, x1)) + r + 1
        y, x = np.mgrid[ya:yb, xa:xb].astype(float)
        d = np.array([y1 - y0, x1 - x0])
        t = np.clip(((y - y0) * d[0] + (x - x0) * d[1]) / max(d @ d, 1e-6), 0, 1)
        dist = np.hypot(y - y0 - t * d[0], x - x0 - t * d[1])
        w = (w0 + (w1 - w0) * t) * width
        m = np.clip(w - dist + 0.7, 0, 1)
        s = np.ix_(np.arange(ya, yb) % N, np.arange(xa, xb) % N)
        out[s] = np.maximum(out[s], m)
    return out


def scratches(rng, count, long, turn=None, spread=0.5, width=1.1):
    out = np.zeros((N, N))
    for _ in range(count):
        a = (rng.random() * 2 * np.pi if turn is None else turn) + rng.normal(0, spread)
        n = 5
        y, x = rng.random(2) * N
        step = long * rng.uniform(0.3, 1.0) / n
        pts = []
        for i in range(n + 1):
            pts.append((y, x, np.sin(np.pi * (i + 0.35) / (n + 0.7)) + 0.12))
            a += rng.normal(0, 0.07)
            y += np.sin(a) * step
            x += np.cos(a) * step
        out = np.maximum(out, line(pts, width * rng.uniform(0.6, 1.2)) * rng.uniform(0.4, 1.0))
    return out


def cracks(rng, count, long, width=2.6, forks=3):
    out = np.zeros((N, N))

    def grow(y, x, a, reach, w, depth):
        nonlocal out
        pts = [(y, x, w)]
        n = max(int(reach / 16), 2)
        way = a
        for i in range(n):
            a = way + (a - way) * 0.45 + rng.normal(0, 0.45)
            y += np.sin(a) * 16
            x += np.cos(a) * 16
            ww = w * (1 - (i + 1) / n) + 0.12
            pts.append((y, x, ww))
            if depth > 0 and rng.random() < 0.09:
                grow(y, x, a + rng.choice([-1, 1]) * rng.uniform(0.5, 1.2), reach * 0.4, ww * 0.75, depth - 1)
        out = np.maximum(out, line(pts, width))

    for _ in range(count):
        y, x = rng.random(2) * N
        a = rng.random() * 2 * np.pi
        for k in range(rng.integers(2, forks + 1)):
            grow(y, x, a + 2 * np.pi * k / forks + rng.normal(0, 0.3), long * rng.uniform(0.5, 1.0), 1.0, 2)
    return out


def cells(rng, count, bend=26):
    """Seamless broken-up cells: distance to the nearest border (pixels),
    each cell's number, and the way from its middle."""
    pts = rng.random((count, 2)) * N
    all_pts = np.concatenate([pts + [oy * N, ox * N] for oy in (-1, 0, 1) for ox in (-1, 0, 1)])
    from scipy.spatial import cKDTree
    y, x = np.mgrid[0:N, 0:N].astype(float)
    y = y + (clouds(rng, 150, 3) - 0.5) * bend
    x = x + (clouds(rng, 150, 3) - 0.5) * bend
    d, i = cKDTree(all_pts).query(np.stack([y, x], -1), k=2)
    a, b = all_pts[i[..., 0]], all_pts[i[..., 1]]
    border = (d[..., 1] ** 2 - d[..., 0] ** 2) / (2 * np.maximum(np.linalg.norm(a - b, axis=-1), 1e-6))
    return border, i[..., 0] % count, y - a[..., 0], x - a[..., 1]


def stones(rng, count, small, large, where=None):
    """Rounded stones: [height 0..1, a number per stone (0 = none)]."""
    h = np.zeros((N, N))
    num = np.zeros((N, N))
    sizes = np.sort(small + (large - small) * rng.random(count) ** 2.6)
    for r in sizes:
        cy, cx = rng.integers(N), rng.integers(N)
        if where is not None and rng.random() > where[cy, cx]:
            continue
        a = rng.random() * np.pi
        sq = rng.uniform(0.6, 0.95)
        R = int(r * 1.4 + 2)
        y, x = np.mgrid[-R:R + 1, -R:R + 1].astype(float)
        u, v = x * np.cos(a) + y * np.sin(a), (-x * np.sin(a) + y * np.cos(a)) / sq
        ang = np.arctan2(v, u)
        lump = 1 + 0.13 * np.sin(ang * 3 + rng.random() * 6) + 0.08 * np.sin(ang * 5 + rng.random() * 6)
        d = np.hypot(u, v) / (r * lump)
        m = d < 1
        s = np.ix_(np.arange(cy - R, cy + R + 1) % N, np.arange(cx - R, cx + R + 1) % N)
        top = np.minimum(np.sqrt(np.clip(1 - d * d, 0, 1)) * 1.35, 0.9 + 0.1 * u / r) * min(r / large + 0.35, 1.0)
        h[s] = np.where(m, top, h[s])
        num[s] = np.where(m, rng.random() * 0.9 + 0.1, num[s])
    return h, num


def pack(tone, accent, height, depth):
    """height: in pixels of relief once multiplied by `depth`."""
    h = height * depth
    gx = (np.roll(h, -1, 1) - np.roll(h, 1, 1)) * 0.5
    gy = (np.roll(h, -1, 0) - np.roll(h, 1, 0)) * 0.5
    tilt = lambda g: np.clip(0.5 - g * 0.5, 0, 1)
    return np.stack([tilt(gx), tilt(gy), np.clip(tone, 0, 1), np.clip(accent, 0, 1)], -1)


def center(tone, spread):
    """Keeps a sheet's average at 0.5, so it never changes a map's color."""
    return 0.5 + (tone - tone.mean()) / max(tone.std(), 1e-6) * spread


def plate(rng):
    """Worn hull plating: brushed strokes, rust blooms, scuffs, dents."""
    turn = (clouds(rng, 420, 2) - 0.5) * 1.2
    broad = clouds(rng, 330, 4)
    tone = painted(rng, broad * 0.75 + clouds(rng, 70, 3) * 0.25, [(150, 34), (80, 18), (38, 9)], turn, 0.07, 0.2)
    rust_at = smooth(0.66, 0.92, warp(clouds(rng, 170, 5, 0.75), rng, 60, 16) * 0.8 + 0.2 * clouds(rng, 14, 2))
    rust = painted(rng, rust_at, [(16, 9), (8, 5)], turn, 0.12, 0.8, 1.8)
    drips = nd.gaussian_filter1d(np.maximum(rust - 0.5, 0), 26, axis=0, mode="wrap") * 1.3
    chips = smooth(0.5, 0.53, warp(clouds(rng, 60, 4, 0.7), rng, 24, 7) - 0.27 - 0.1 * broad)
    chips *= smooth(0.45, 0.75, clouds(rng, 260, 3))
    rim = np.clip(chips - np.roll(chips, (2, 2), (0, 1)), 0, 1)
    sc = scratches(rng, 150, 230, 0.35, 0.5) + scratches(rng, 60, 380, 1.9, 0.3) * 0.8
    dents = np.zeros((N, N))
    for _ in range(26):
        cy, cx, r = rng.integers(N), rng.integers(N), rng.uniform(9, 30)
        y, x = np.mgrid[0:N, 0:N]
        dy, dx = (y - cy + N / 2) % N - N / 2, (x - cx + N / 2) % N - N / 2
        dents += np.exp(-(dy * dy * 1.6 + dx * dx) / (r * r))
    t = center(tone, 0.1) + 0.16 * sc - 0.13 * chips + 0.2 * rim - 0.1 * drips - (0.05 + 0.25 * (clouds(rng, 18, 3) - 0.5)) * rust - 0.05 * dents
    h = tone * 1.2 - chips * 1.6 - sc * 0.9 - dents * 4 + rust * clouds(rng, 9, 2) * 1.5
    return pack(center(t, 0.115), np.clip(rust * 0.95 + drips * 0.6, 0, 1), blur(h, 0.7), 0.42)


def road(rng):
    """The lanes: broad worn paint, scuffs along the way, hairline cracks,
    and dust in the low spots."""
    turn = 0.0
    broad = clouds(rng, 380, 4)
    tone = painted(rng, broad * 0.8 + clouds(rng, 60, 2) * 0.2, [(180, 40), (90, 20), (40, 10)], turn, 0.055, 0.14)
    sc = scratches(rng, 190, 260, 0.0, 0.16) + scratches(rng, 34, 150, None, 1.0) * 0.8
    cr = cracks(rng, 5, 330, 1.6, 2)
    edge = np.clip(np.roll(cr, (2, 2), (0, 1)) - cr, 0, 1)
    worn = smooth(0.53, 0.6, warp(clouds(rng, 90, 5, 0.65, 2.0), rng, 30, 9) - 0.18 + 0.12 * broad)
    worn = painted(rng, worn, [(24, 8), (12, 5)], turn, 0.04, 0.3, 1.8)
    rim = np.clip(worn - np.roll(worn, (2, 1), (0, 1)), 0, 1)
    dust = smooth(0.5, 0.85, clouds(rng, 200, 4)) * (0.6 + 0.4 * clouds(rng, 12, 2))
    grit, _ = stones(rng, 260, 1.5, 4.5, dust)
    t = center(tone, 0.085) + 0.1 * sc - 0.3 * cr + 0.16 * edge - 0.09 * worn + 0.14 * rim + 0.12 * grit
    h = tone + grit * 2.4 - cr * 5 - sc * 0.7 - worn * 1.4
    return pack(center(t, 0.09), dust * 0.8, blur(h, 0.7), 0.4)


def broken(rng):
    """Old plating that has cracked into slabs, some of them sunk, with grit
    and dark gaps between."""
    d, i, vy, vx = cells(rng, 34, 60)
    k = rng.random((3, 400))
    gap = 1 - smooth(2.5, 6.0, d + (clouds(rng, 16, 2) - 0.5) * 5)
    slab = k[0][i] * 0.55 + clouds(rng, 160, 4) * 0.45
    tone = painted(rng, slab, [(90, 24), (44, 13), (22, 8)], clouds(rng, 300, 2) * 6, 0.06, 0.3)
    lit = smooth(6, 9, d) * (1 - smooth(9, 15, d))
    slope = (vx * (k[1][i] - 0.5) + vy * (k[2][i] - 0.5)) / 90
    grit, num = stones(rng, 1300, 2, 9, np.clip(1 - d / 16, 0, 1) ** 1.5)
    cr = cracks(rng, 7, 170, 1.8)
    t = center(tone, 0.1) + 0.12 * lit - 0.42 * gap * (grit < 0.05) - 0.3 * cr + (num - 0.35) * 0.3 * (grit > 0) + slope * 0.12
    h = slope * 9 - gap * 7 + grit * 4.5 - cr * 4 + tone
    return pack(center(t, 0.14), np.clip((grit > 0) * 0.55 + gap * 0.5 + 0.35 * smooth(0.55, 0.85, clouds(rng, 150, 4)), 0, 1), blur(h, 0.8), 0.45)


def rubble(rng):
    """Swept-up grit: dust drifts with stones of every size in them."""
    drift = clouds(rng, 210, 4, 0.55, 1.6)
    tone = painted(rng, drift * 0.8 + clouds(rng, 34, 2) * 0.2, [(60, 20), (30, 11), (14, 6)], clouds(rng, 330, 2) * 3, 0.06, 0.35)
    a, na = stones(rng, 2600, 2.0, 11, 0.25 + 0.75 * drift)
    b, nb = stones(rng, 190, 9, 30, 0.2 + 0.8 * drift)
    h = np.maximum(a * 0.45, b)
    num = np.where(b > a * 0.45, nb, na)
    solid = h > 0.02
    shade = np.clip(blur(solid.astype(float), 5) - solid, 0, 1)
    face = painted(rng, np.where(solid, num, 0.4), [(12, 6)], clouds(rng, 60, 2) * 6, 0.05, 0.5, 1.2, 0.6)
    t = np.where(solid, 0.42 + 0.3 * (face - 0.4) + 0.24 * (h - 0.5), 0.45 + 0.2 * (tone - 0.5)) - 0.4 * shade
    return pack(center(t, 0.14), np.where(solid, 0.85 * num + 0.1, 0.0), blur(h * 12 + tone * 1.5, 0.8), 0.42)


def growth(rng):
    """A living crust: tufts packed into cushions, in patches over bare
    ground, with a few loose ones round them."""
    where = smooth(0.4, 0.62, warp(clouds(rng, 270, 5, 0.62), rng, 90, 26))
    cushion, _, _, _ = cells(rng, 150, 34)
    dome = smooth(0, 22, cushion) * where
    lump = clouds(rng, 44, 2)
    img = 0.4 + 0.14 * (painted(rng, clouds(rng, 200, 4), [(70, 20), (30, 10)], clouds(rng, 300, 2) * 6, 0.05) - 0.5)
    mask = np.zeros((N, N))
    high = np.zeros((N, N))
    brushes = [Brush(rng, long, wide, 6) for long, wide in [(17, 8), (12, 6), (9, 4.5)]]
    slope_y, slope_x = np.gradient(blur(dome * 30, 5))
    for size, count in [(0, 9000), (1, 16000), (2, 15000)]:
        for _ in range(count):
            cy, cx = rng.integers(N), rng.integers(N)
            if rng.random() > where[cy, cx] ** 1.3:
                continue
            d = dome[cy, cx]
            a = np.arctan2(-slope_y[cy, cx], -slope_x[cy, cx]) + rng.normal(0, 0.7)
            v = 0.24 + 0.3 * d + 0.16 * (lump[cy, cx] - 0.5) + 0.05 * size + rng.normal(0, 0.055)
            brushes[size].dab(img, cy, cx, a, v, 0.92, rng)
            brushes[size].dab(mask, cy, cx, a, 1.0, 1.0, rng)
            brushes[size].dab(high, cy, cx, a, d + rng.normal(0, 0.07), 0.9, rng)
    shadow = np.clip(np.roll(blur(mask, 5), (5, 4), (0, 1)) - mask, 0, 1)
    return pack(center(img - 0.35 * shadow, 0.13), mask, blur(high * 11 + img * 2, 1.0), 0.42)


def rock(rng):
    """Bare asteroid: big chiseled faces, each broken into smaller ones."""
    d1, i1, vy, vx = cells(rng, 15, 90)
    d2, i2, wy, wx = cells(rng, 120, 40)
    k = rng.random((6, 400)) - 0.5
    face = k[0][i1] * 0.75 + k[1][i2] * 0.5 + (vx * k[2][i1] + vy * k[3][i1]) / 190
    tone = painted(rng, level(face), [(74, 26), (36, 14), (18, 8)], k[4][i1] * 6.28, 0.055, 0.22)
    ridge = (1 - smooth(0, 5, d1)) * 0.9 + (1 - smooth(0, 3, d2)) * 0.45
    ridge = ridge * (0.45 + 0.55 * clouds(rng, 60, 3))
    cr = cracks(rng, 10, 230, 2.4)
    edge = np.clip(np.roll(cr, (2, 2), (0, 1)) - cr, 0, 1)
    vein = 1 - smooth(1.0, 3.6, np.abs(warp(clouds(rng, 330, 3), rng, 60, 14) - 0.55) * 260)
    vein *= smooth(0.5, 0.75, clouds(rng, 230, 3))
    t = center(tone, 0.12) + 0.17 * ridge - 0.34 * cr + 0.15 * edge + 0.1 * vein
    h = (vx * k[2][i1] + vy * k[3][i1]) / 7 + (wx * k[4][i2] + wy * k[5][i2]) / 5 - cr * 6 + tone * 2
    return pack(center(t, 0.145), np.clip(vein, 0, 1), blur(h, 1.0), 0.42)


LAYERS = [plate, road, broken, rubble, growth, rock]


def preview(px, base, accent):
    """What a sheet looks like lit from the top left, for judging it."""
    n = np.stack([px[..., 0] * 2 - 1, np.full((N, N), 1.0), px[..., 1] * 2 - 1], -1)
    n /= np.linalg.norm(n, axis=-1, keepdims=True)
    light = np.clip(n @ (np.array([-0.5, 0.75, -0.45]) / 1.01), 0, 1) / 0.74
    col = np.array(base) * (px[..., 2:3] * 2) ** 1.15
    col = col * (1 - px[..., 3:4] * 0.75) + np.array(accent) * (px[..., 2:3] * 2) * px[..., 3:4] * 0.75
    return (np.clip(col * light[..., None], 0, 1) ** (1 / 2.2) * 255).astype(np.uint8)


LOOKS = {"plate": ([.13, .14, .2], [.3, .13, .06]), "road": ([.36, .33, .29], [.45, .36, .25]), "broken": ([.13, .14, .2], [.2, .16, .14]),
         "rubble": ([.16, .15, .19], [.3, .28, .34]), "growth": ([.12, .12, .17], [.1, .3, .28]), "rock": ([.12, .1, .19], [.5, .35, .9])}


def main():
    dest, only = sys.argv[1], sys.argv[2:]
    tiles = []
    for i, f in enumerate(LAYERS):
        if only and f.__name__ not in only:
            continue
        px = f(np.random.default_rng(3100 + i))
        tiles.append((px * 255 + 0.5).astype(np.uint8))
        if only:
            os.makedirs("/tmp/surf", exist_ok=True)
            Image.fromarray(preview(px, *LOOKS[f.__name__])).save(f"/tmp/surf/{f.__name__}.png")
            np.save(f"/tmp/surf/{f.__name__}.npy", tiles[-1])
    if not only:
        Image.fromarray(np.concatenate(tiles, 0), "RGBA").save(dest + "/surfaces.png")


if __name__ == "__main__":
    main()
