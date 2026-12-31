"""Paints the Voyagers' surface sheets (visuals/voyager_finish.gd).

  python3 -I tools/voyager_finish/bake.py art/surfaces [preview]

  finish.png  a stack of seamless 512 px tiles for close views (menus). 8 bits
              per channel: R, G the surface's tilt along the tile's x and y
              (0.5 is flat), B painted light and dark (0.5 is the Voyager's own
              color), A wear: bare metal under paint, polish on metal and
              leather, frayed thread on cloth.
  worn.png, soft.png  256 px grayscale tiles for matches, laid over the parts
              that used to be one flat color (worn metal; cloth and paint).

Layers, in order: see LAYERS. Needs numpy, scipy and Pillow.
"""
import os
import sys

import numpy as np
from PIL import Image
from scipy import ndimage as nd

N = 512
Y, X = np.mgrid[0:N, 0:N] / N


def blur(a, s):
    return nd.gaussian_filter(a, s, mode="wrap")


def level(a, lo=1, hi=99):
    p, q = np.percentile(a, [lo, hi])
    return np.clip((a - p) / (q - p), 0, 1)


def smooth(a, b, x):
    t = np.clip((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


def clouds(rng, first, octaves=4, fall=0.55, stretch=(1, 1)):
    out = np.zeros((N, N))
    for i in range(octaves):
        s = first / 2 ** i / 2.5
        a = nd.gaussian_filter(rng.standard_normal((N, N)), (s * stretch[0], s * stretch[1]), mode="wrap")
        out += a / a.std() * fall ** i
    return level(out)


def scratches(rng, count, long, wide, spread=np.pi, around=0.0):
    """Thin lines, brightest in the middle, wrapped around the tile."""
    out = np.zeros((N, N))
    for _ in range(count):
        ln = long * rng.uniform(0.3, 1.0)
        a = around + rng.uniform(-spread, spread) / 2
        x0, y0 = rng.uniform(0, N, 2)
        bend = rng.uniform(-0.12, 0.12)
        t = np.linspace(0, 1, int(ln * 2))
        x = x0 + np.cos(a + bend * t) * t * ln
        y = y0 + np.sin(a + bend * t) * t * ln
        np.maximum.at(out, (y.astype(int) % N, x.astype(int) % N), np.sin(np.pi * t) ** 0.5 * rng.uniform(0.4, 1.0))
    return level(blur(out, wide), 0, 99.7)


def cells(rng, count, jitter=1.0):
    """Distance to the nearest and second nearest point, and which one."""
    side = int(np.sqrt(count))
    gy, gx = np.mgrid[0:side, 0:side]
    p = np.stack([(gy + 0.5 + rng.uniform(-.5, .5, gy.shape) * jitter), (gx + 0.5 + rng.uniform(-.5, .5, gy.shape) * jitter)], -1).reshape(-1, 2) / side
    from scipy.spatial import cKDTree
    tree = cKDTree(p % 1.0, boxsize=1.0)
    d, i = tree.query(np.stack([Y, X], -1).reshape(-1, 2), k=2)
    return (d[:, 0] * side).reshape(N, N), (d[:, 1] * side).reshape(N, N), i[:, 0].reshape(N, N)


def weave(threads, over=1, step=1, round_=0.8):
    """Height of a woven cloth: a thread passes over `over` others, then under
    as many, and each row starts `step` further along (1 plain, 2 twill)."""
    u, v = X * threads, Y * threads
    iu, iv = np.floor(u).astype(int), np.floor(v).astype(int)
    warp_up = (iu * step + iv) % (over * 2) < over
    fu, fv = u - iu - 0.5, v - iv - 0.5
    along_v = np.sqrt(np.clip(1 - (fu * 2 * round_) ** 2, 0, 1)) * (0.75 + 0.25 * np.cos(fv * np.pi))
    along_u = np.sqrt(np.clip(1 - (fv * 2 * round_) ** 2, 0, 1)) * (0.75 + 0.25 * np.cos(fu * np.pi))
    return np.where(warp_up, along_v, along_u), warp_up


def pack(h, depth, tone, wear):
    """`h` 0..1, `depth` how tall 1 is in tile widths."""
    gx = (np.roll(h, -1, 1) - np.roll(h, 1, 1)) * 0.5 * N * depth
    gy = (np.roll(h, -1, 0) - np.roll(h, 1, 0)) * 0.5 * N * depth
    tone = tone - tone.mean() + 0.5
    rgba = np.stack([np.clip(gx, -1, 1) * 0.5 + 0.5, np.clip(gy, -1, 1) * 0.5 + 0.5, np.clip(tone, 0, 1), np.clip(wear, 0, 1)], -1)
    return (rgba * 255 + 0.5).astype(np.uint8)


def cloth(seed, threads, over=1, step=1, tone=0.2, depth=0.008):
    rng = np.random.default_rng(seed)
    h, up = weave(threads, over, step)
    # Each thread has its own thickness and shade.
    slub = np.where(up, rng.normal(0, 1, threads)[np.floor(X * threads).astype(int)], rng.normal(0, 1, threads)[np.floor(Y * threads).astype(int)])
    folds = clouds(rng, 150, 3)
    fuzz = blur(rng.standard_normal((N, N)), 0.7)
    h2 = h * (1 + 0.08 * slub) + 0.05 * fuzz + 2.2 * folds
    worn = smooth(0.62, 0.95, clouds(rng, 90, 4)) * h
    return pack(h2, depth, (h - 0.6) * tone + slub * 0.018 + (folds - 0.5) * 0.12 + worn * 0.08, worn)


def canvas():
    return cloth(1, 28, depth=0.011)


def linen():
    return cloth(2, 40, tone=0.16, depth=0.007)


def twill():
    return cloth(3, 32, over=2, tone=0.2, depth=0.009)


def carbon():
    h, up = weave(16, over=2, step=1, round_=0.55)
    rng = np.random.default_rng(4)
    fib = np.where(up, blur(rng.standard_normal((N, N)), (6, 0.6)), blur(rng.standard_normal((N, N)), (0.6, 6)))
    # Fibers going one way catch the light, the others don't.
    return pack(h + fib * 0.12, 0.004, np.where(up, 0.07, -0.07) + (h - 0.8) * 0.12 + fib * 0.05, np.where(up, 0.8, 0.35))


def leather():
    rng = np.random.default_rng(5)
    d1, d2, i = cells(rng, 1100)
    pebble = smooth(0.0, 0.35, d2 - d1)
    crease = scratches(rng, 60, 160, 1.6)
    folds = clouds(rng, 120, 4)
    rub = smooth(0.55, 0.9, clouds(rng, 110, 3))
    h = pebble * (1 - 0.5 * rub) - crease * 0.9 + folds * 1.2
    return pack(h, 0.008, (pebble - 0.8) * 0.16 - crease * 0.12 + (folds - 0.5) * 0.18 + rub * 0.12, rub)


def rubber():
    rng = np.random.default_rng(6)
    grain = blur(rng.standard_normal((N, N)), 1.3)
    grain /= grain.std()
    dust = smooth(0.5, 0.95, clouds(rng, 100, 5))
    sc = scratches(rng, 40, 110, 0.6)
    return pack(grain * 0.16 + clouds(rng, 140, 3) * 0.7 - sc * 0.3, 0.006, dust * 0.16 + sc * 0.12 + grain * 0.01, dust * 0.4)


def metal():
    rng = np.random.default_rng(7)
    lines = sum(nd.gaussian_filter(rng.standard_normal((N, N)), (s, 60 * s), mode="wrap") * w for s, w in ((0.6, 40), (1.6, 70)))
    lines /= lines.std()
    sc = scratches(rng, 130, 170, 0.6)
    dents = clouds(rng, 90, 3)
    stain = smooth(0.52, 0.85, clouds(rng, 130, 5))
    pits = smooth(2.4, 3.4, blur(rng.standard_normal((N, N)), 1.2) * 4.2) * (0.3 + stain)
    h = lines * 0.05 + dents * 1.0 - sc * 0.45 - pits * 0.7
    # Wear: 1 polished, 0 dull and stained.
    polish = np.clip(0.62 + lines * 0.07 - stain * 0.6 + sc * 0.4, 0, 1)
    return pack(h, 0.006, lines * 0.022 + sc * 0.16 - stain * 0.2 - pits * 0.25 + (dents - 0.5) * 0.06, polish)


def paint():
    rng = np.random.default_rng(8)
    peel = blur(rng.standard_normal((N, N)), 3.0)
    peel /= peel.std()
    n = clouds(rng, 70, 6, 0.7)
    n2 = clouds(rng, 200, 3)
    where = n * 0.65 + n2 * 0.35
    chip = smooth(*np.percentile(where, [96.6, 97.2]), where)
    sc = scratches(rng, 34, 130, 0.55)
    bare = np.maximum(chip, smooth(0.55, 0.9, sc))
    rim = np.clip(blur(chip, 1.6) - chip, 0, 1)
    grime = clouds(rng, 150, 5)
    h = peel * 0.05 + clouds(rng, 150, 2) * 0.6 - chip * 0.6 - sc * 0.3
    return pack(h, 0.005, (grime - 0.5) * 0.18 + sc * 0.1 - rim * 0.25, bare)


def quilt():
    rng = np.random.default_rng(9)
    u, v = (X + Y) * 3, (X - Y) * 3
    puff = (np.abs(np.sin(np.pi * u)) * np.abs(np.sin(np.pi * v))) ** 0.4
    seam = np.minimum(np.abs(np.sin(np.pi * u)), np.abs(np.sin(np.pi * v)))
    pucker = clouds(rng, 26, 3) * (1 - smooth(0.0, 0.6, seam))
    thread, _ = weave(96)
    stitch = (seam < 0.05) & (np.sin((np.where(np.abs(np.sin(np.pi * u)) < np.abs(np.sin(np.pi * v)), v, u)) * np.pi * 24) > -0.2)
    h = puff * 4 + pucker * 1.1 + thread * 0.12 + stitch * 0.5
    return pack(h, 0.006, (puff - 0.8) * 0.3 + (thread - 0.6) * 0.06 + stitch * 0.2, puff * 0.3)


def hexed():
    rng = np.random.default_rng(10)
    k = 6
    best = np.full((N, N), 9.0)
    sec = np.full((N, N), 9.0)
    idx = np.zeros((N, N), int)
    # Offset rows: a hexagon grid squeezed a little so it repeats.
    for r in range(-1, k + 1):
        for c in range(-1, k + 1):
            dy = (Y * k - r - 0.5) * 0.95
            dx = X * k - c - 0.5 - (r % 2) * 0.5
            d = np.maximum(np.abs(dx), np.abs(dx) * 0.5 + np.abs(dy) * 0.866)
            new = d < best
            sec = np.where(new, best, np.minimum(sec, d))
            idx = np.where(new, (r % k) * k + c % k, idx)
            best = np.minimum(best, d)
    edge = smooth(0.0, 0.16, sec - best)
    tint = rng.normal(0, 1, k * k)[idx]
    fine = blur(rng.standard_normal((N, N)), 1.0)
    return pack(edge * 1.0 + fine * 0.05, 0.007, (edge - 0.85) * 0.35 + tint * 0.03, edge * 0.5 + tint * 0.1)


def scale():
    k = 10
    h = np.zeros((N, N))
    tone = np.zeros((N, N))
    left = np.ones((N, N), bool)
    # Rows of round scales, each hanging over the row under it.
    for back in (1, 0):
        r = np.floor(Y * k) - back
        c = X * k - (r % 2) * 0.5
        fx = c - np.floor(c) - 0.5
        fy = Y * k - r
        rad = np.sqrt((fx * 1.5) ** 2 + (fy * 0.72) ** 2)
        inside = left & ((rad < 1.0) if back else True)
        h = np.where(inside, 0.4 * fy + np.sqrt(np.clip(1.02 - rad, 0, 1)) * 0.9, h)
        tone = np.where(inside, smooth(1.0, 0.86, rad) * 0.14 + fy * 0.1, tone)
        left &= ~inside
    rng = np.random.default_rng(11)
    return pack(blur(h, 0.8), 0.014, tone + (clouds(rng, 120, 4) - 0.5) * 0.12, tone * 3)


def frost():
    rng = np.random.default_rng(12)
    d1, d2, i = cells(rng, 49)
    crack = 1 - smooth(0.0, 0.09, d2 - d1)
    tint = rng.normal(0, 1, 49)[i]
    fern = scratches(rng, 420, 60, 0.7)
    bumps = clouds(rng, 40, 4)
    return pack(bumps * 0.8 - crack * 1.0 + fern * 0.3, 0.008, fern * 0.1 - crack * 0.22 + tint * 0.035 + (bumps - 0.5) * 0.1, np.clip(1 - bumps + fern * 0.3 - crack, 0, 1))


LAYERS = [canvas, linen, twill, carbon, leather, rubber, metal, paint, quilt, hexed, scale, frost]


def match_tile(tone, contrast):
    """A 256 px grayscale tile that averages VoyagerFinish.WEAR_MEAN (0.75)
    once the renderer has turned it into light."""
    a = np.asarray(Image.fromarray(np.uint8(level(tone, 0, 100) * 255)).resize((256, 256), Image.BOX)) / 255.0
    a = 0.75 + (a - a.mean()) / a.std() * contrast
    for _ in range(12):
        a = np.clip(a, 0.3, 1.0)
        a = a + 0.75 - (a ** 2.2).mean() ** (1 / 2.2)
    return Image.fromarray(np.uint8(np.clip(a, 0, 1) * 255 + 0.5))


def worn():
    rng = np.random.default_rng(20)
    stain = clouds(rng, 150, 5)
    streak = smooth(0.35, 0.75, clouds(rng, 60, 4, stretch=(0.4, 2.2)))
    sc = scratches(rng, 34, 220, 1.6)
    return match_tile(-1.0 * smooth(0.45, 0.75, stain) + 0.6 * streak + 0.9 * sc, 0.15)


def soft():
    rng = np.random.default_rng(21)
    folds = clouds(rng, 120, 3, stretch=(1.6, 0.6))
    dirt = smooth(0.6, 0.85, clouds(rng, 90, 5))
    return match_tile(smooth(0.25, 0.75, folds) + 0.3 * folds - 0.7 * dirt, 0.125)


if __name__ == "__main__":
    out = sys.argv[1]
    tiles = [f() for f in LAYERS]
    if "preview" in sys.argv:
        for f, t in zip(LAYERS, tiles):
            n = t[..., :2] / 127.5 - 1
            lit = np.clip(0.62 - n[..., 0] * 0.5 - n[..., 1] * 0.5, 0, 1.3) * t[..., 2] / 127.5
            side = np.concatenate([np.uint8(np.clip(lit, 0, 1) * 255), t[..., 2], t[..., 3]], 1)
            Image.fromarray(side).save(os.path.join(out, f.__name__ + ".png"))
    else:
        Image.fromarray(np.concatenate(tiles, 0), "RGBA").save(os.path.join(out, "finish.png"), optimize=True)
    worn().save(os.path.join(out, "worn.png"))
    soft().save(os.path.join(out, "soft.png"))
