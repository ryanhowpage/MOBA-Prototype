"""Bakes the two pictures Relay Prime's shaders read (map/looks/prime.gd).

  python3 -I tools/map_look/bake_prime.py /tmp/prime.json art/map

prime_field.png: distances on the ground plane, 8 bits per channel:
  R  meters outside the nearest block or base wall, 0 to REACH
  G  meters inside a block, 0 to REACH
  B  meters outside the nearest lane's plating, 0 to REACH
  A  meters to the nearest camp's middle, 0 to REACH
grain.png: a tile of four seamless noises:
  R  soft clouds   G  fine grain   B  brushed streaks   A  cracks (dark lines)
prime_field.json keeps the key of the layout the picture was baked from
(tests/prime_look_smoke checks it). Needs numpy and Pillow.
"""
import json
import sys

import numpy as np
from PIL import Image

SIZE = 1024
REACH = 6.0
GRAIN = 256


def seg_dist(px, py, a, b):
    ax, ay = a
    dx, dy = b[0] - ax, b[1] - ay
    l2 = dx * dx + dy * dy
    t = np.clip(((px - ax) * dx + (py - ay) * dy) / l2, 0, 1) if l2 > 1e-9 else 0.0
    return np.hypot(px - ax - t * dx, py - ay - t * dy)


def strip_dist(px, py, a, b, half):
    """Distance to the square-ended strip `half` meters each side of a to b."""
    dx, dy = b[0] - a[0], b[1] - a[1]
    n = np.hypot(dx, dy)
    along = ((px - a[0]) * dx + (py - a[1]) * dy) / n
    over = np.maximum(np.maximum(-along, along - n), 0)
    wide = np.maximum(np.abs((px - a[0]) * dy - (py - a[1]) * dx) / n - half, 0)
    return np.hypot(over, wide)


def near(xs, ys, pts, pad):
    """Slice of the picture within `pad` meters of `pts`, to keep it quick."""
    p = np.asarray(pts, dtype=float)
    x0, y0 = p.min(0) - pad
    x1, y1 = p.max(0) + pad
    return (slice(np.searchsorted(ys, y0), np.searchsorted(ys, y1)),
            slice(np.searchsorted(xs, x0), np.searchsorted(xs, x1)))


def field(d, cx=None, cy=None):
    """Distances at the points cx by cy (the whole square map if not given)."""
    if cx is None:
        half = d["rect"]
        cx = cy = (np.arange(SIZE) + 0.5) / SIZE * 2 * half - half
    gx, gy = np.meshgrid(cx, cy)
    out = np.full(gx.shape, REACH)
    ins = np.zeros(gx.shape)
    lane = np.full(gx.shape, REACH)
    camp = np.full(gx.shape, REACH)
    for poly in d["blocks"]:
        s = near(cx, cy, poly, REACH)
        px, py = gx[s], gy[s]
        dist = np.full(px.shape, 1e9)
        inside = np.zeros(px.shape, bool)
        for a, b in zip(poly, poly[1:] + poly[:1]):
            dist = np.minimum(dist, seg_dist(px, py, a, b))
            if a[1] != b[1]:
                hit = (a[1] > py) != (b[1] > py)
                inside ^= hit & (px < (b[0] - a[0]) * (py - a[1]) / (b[1] - a[1]) + a[0])
        out[s] = np.minimum(out[s], np.where(inside, 0.0, dist))
        ins[s] = np.maximum(ins[s], np.where(inside, dist, 0.0))
    for w in d["walls"]:
        s = near(cx, cy, [w[:2], w[2:]], REACH + 1)
        out[s] = np.minimum(out[s], np.maximum(seg_dist(gx[s], gy[s], w[:2], w[2:]) - d["wall_half"], 0))
    for line in d["lanes"]:
        for a, b in zip(line, line[1:]):
            s = near(cx, cy, [a, b], REACH + d["lane_half"])
            lane[s] = np.minimum(lane[s], strip_dist(gx[s], gy[s], a, b, d["lane_half"]))
    for p in d["camps"]:
        s = near(cx, cy, [p], REACH + 1)
        camp[s] = np.minimum(camp[s], np.hypot(gx[s] - p[0], gy[s] - p[1]))
    px = np.stack([out, ins, lane, camp], -1)
    return (np.clip(px / REACH, 0, 1) * 255 + 0.5).astype(np.uint8)


def value_noise(rng, fx, fy):
    """Seamless value noise with fx by fy cells over the tile."""
    lat = rng.random((fy, fx))
    x = np.arange(GRAIN) / GRAIN * fx
    y = np.arange(GRAIN) / GRAIN * fy
    ix, iy = x.astype(int), y.astype(int)
    tx, ty = x - ix, y - iy
    tx = tx * tx * (3 - 2 * tx)
    ty = (ty * ty * (3 - 2 * ty))[:, None]
    a = lat[iy][:, ix] * (1 - tx) + lat[iy][:, (ix + 1) % fx] * tx
    b = lat[(iy + 1) % fy][:, ix] * (1 - tx) + lat[(iy + 1) % fy][:, (ix + 1) % fx] * tx
    return a * (1 - ty) + b * ty


def level(a):
    lo, hi = np.percentile(a, [1, 99])
    return np.clip((a - lo) / (hi - lo), 0, 1)


def grain():
    rng = np.random.default_rng(1207)
    clouds = sum(value_noise(rng, f, f) * w for f, w in [(4, 1.0), (8, 0.55), (16, 0.3), (32, 0.15)])
    fine = value_noise(rng, 64, 64) * 0.6 + value_noise(rng, 128, 128) * 0.4
    brushed = value_noise(rng, 6, 128) * 0.7 + value_noise(rng, 3, 48) * 0.3
    # Cracks: the borders between seamless Voronoi cells.
    pts = rng.random((26, 2))
    y, x = np.mgrid[0:GRAIN, 0:GRAIN] / GRAIN
    x = x + (level(value_noise(rng, 8, 8)) - 0.5) * 0.06
    y = y + (level(value_noise(rng, 8, 8)) - 0.5) * 0.06
    d = []
    for ox in (-1, 0, 1):
        for oy in (-1, 0, 1):
            for p in pts:
                d.append(np.hypot(x - p[0] - ox, y - p[1] - oy))
    d = np.sort(np.stack(d), 0)
    crack = np.clip((d[1] - d[0]) / 0.05, 0, 1)
    px = np.stack([level(clouds), level(fine), level(brushed), crack], -1)
    return (px * 255 + 0.5).astype(np.uint8)


def main():
    src, dest = sys.argv[1], sys.argv[2]
    with open(src) as f:
        d = json.load(f)
    Image.fromarray(field(d), "RGBA").save(dest + "/prime_field.png")
    Image.fromarray(grain(), "RGBA").save(dest + "/grain.png")
    with open(dest + "/prime_field.json", "w") as f:
        json.dump({"key": d["key"], "half": d["rect"]}, f)
        f.write("\n")


if __name__ == "__main__":
    main()
