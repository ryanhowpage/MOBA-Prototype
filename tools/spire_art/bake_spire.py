#!/usr/bin/env python3
"""Bakes The Spire's two look-up pictures (map/looks/spire.gd) from noise.

    python3 -I tools/spire_art/bake_spire.py art/maps/spire

frost.png   Where frost and snow lie on the deck, 10 pixels a meter over the
            whole deck out to the rim wall's outer face. Red is how much (the
            shader turns it into thin frost and then snow), green and blue its
            slope along x and z (0.5 is flat). Baked so the deck shader reads
            one texture instead of working out six noise layers per pixel.
clouds.png  A tiling bank of cloud for the cloud sea below.

The numbers in LAYOUT copy map/lane_map.gd and map/terrain.gd: bake again when
the deck, the lane, the base plazas or the cover blocks move. Everything is
pure noise from a fixed seed, so the same numbers give the same pictures.

frost_range.png is the Practice Range's own copy, from when it shared The
Spire's deck (35 m wide with a straight lane). Nothing bakes it any more.
"""
import sys
from pathlib import Path

import numpy as np
from PIL import Image

LAYOUT = {
    "deck_half": (65.6, 22.0),   # LaneMap.HALF
    "rim": 1.5,                  # Terrain.RIM_INSET + RIM_THICK
    "inset": 0.5,                # Terrain.RIM_INSET
    "base_x": 50.4,              # LaneMap.CORE_X
    "plaza": 15.2,               # LaneMap.BASE_PLAZA_RADIUS
    "lane_half": 3.5,
    # LaneMap.LANE_HALF from blue's fountain; red's half is it turned round.
    "lane": [(-58.1, 0), (-35.0, 0), (-32.3, 0.7), (-30.4, 2.4), (-24.6, 9.4), (-22.0, 11.0), (-9.5, 11.0), (-7.0, 9.6)],
    # LaneMap.cover_blocks on blue's half; red's are them turned round.
    "cover": [
        [(-24.5, -1.5), (-19.0, 5.0), (-10.5, 5.0), (-6.5, 0.0), (-9.5, -3.2), (-23.0, -3.2)],
        [(-9.0, -16.5), (-5.5, -16.5), (-5.5, -9.0), (-9.0, -9.0)],
        [(-25.0, -18.5), (-21.5, -18.5), (-21.5, -14.6), (-25.0, -14.6)],
        [(-23.0, 17.2), (-18.5, 17.2), (-18.5, 19.6), (-23.0, 19.6)],
        [(-33.0, -7.6), (-27.8, -7.6), (-27.8, -5.6), (-33.0, -5.6)],
    ],
    "wall_half": 0.4,            # half of BaseWalls.THICKNESS, round the blocks
}
WIND = np.array([0.9457, 0.3251])  # SpireShaders.WIND_GLSL
PER_M = 10


def value_noise(x, y, seed, wrap=0):
    """Smooth value noise at (x, y), 0 to 1; tiles every `wrap` cells."""
    table = np.random.default_rng(seed).random((256, 256), dtype=np.float32)
    xi, yi = np.floor(x).astype(int), np.floor(y).astype(int)
    fx, fy = x - xi, y - yi
    fx, fy = fx * fx * (3 - 2 * fx), fy * fy * (3 - 2 * fy)
    n = wrap or 256
    x0, x1, y0, y1 = xi % n, (xi + 1) % n, yi % n, (yi + 1) % n
    return ((table[y0, x0] * (1 - fx) + table[y0, x1] * fx) * (1 - fy)
            + (table[y1, x0] * (1 - fx) + table[y1, x1] * fx) * fy)


def step(a, b, x):
    t = np.clip((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


def turned(pts):
    return [(-x, -z) for x, z in pts]


def edge_distance(px, pz, pts, closed):
    """Distance to the polyline `pts`; inside a closed one it is negative."""
    best = np.full(px.shape, np.inf)
    inside = np.zeros(px.shape, bool)
    for (ax, az), (bx, bz) in zip(pts, pts[1:] + (pts[:1] if closed else [])):
        dx, dz = bx - ax, bz - az
        t = np.clip(((px - ax) * dx + (pz - az) * dz) / (dx * dx + dz * dz), 0, 1)
        best = np.minimum(best, np.hypot(px - ax - t * dx, pz - az - t * dz))
        if closed and az != bz:
            inside ^= ((az > pz) != (bz > pz)) & (px < dx * (pz - az) / dz + ax)
    return np.where(inside, -best, best) if closed else best


def frost():
    hx, hz = LAYOUT["deck_half"]
    ex, ez = hx + LAYOUT["rim"], hz + LAYOUT["rim"]
    w, h = round(ex * 2 * PER_M), round(ez * 2 * PER_M)
    px, pz = np.meshgrid((np.arange(w) + 0.5) / w * ex * 2 - ex, (np.arange(h) + 0.5) / h * ez * 2 - ez)
    gx, gz = px * WIND[0] + pz * WIND[1], -px * WIND[1] + pz * WIND[0]
    # Long streaks down the wind.
    n1 = value_noise(gx * 0.085 + 3, gz * 0.3 + 3, 1)
    n2 = value_noise(gx * 0.42 + n1 * 1.5, gz * 1.15 + n1 * 1.5, 2)
    crumb = value_noise(gx * 1.7, gz * 4.2, 3) - 0.5
    flow = n1 * 0.66 + n2 * 0.34
    # Snow banked along the rim wall and trailing off behind the cover blocks.
    wall = np.minimum(hx + LAYOUT["inset"] - abs(px), hz + LAYOUT["inset"] - abs(pz))
    drift = 1 - step(0, 2.6, wall + (n2 - 0.5) * 2.4)
    for poly in LAYOUT["cover"] + [turned(p) for p in LAYOUT["cover"]]:
        # The block dragged down the wind, thinning out as it goes.
        for tail in np.linspace(0, 4.6, 12):
            d = edge_distance(px - WIND[0] * tail, pz - WIND[1] * tail, poly, True) - LAYOUT["wall_half"] + tail * 0.3
            lee = (1 - step(-0.1, 1.2, d + (n2 - 0.5) * 2.2 + crumb)) * (1 - tail * 0.11)
            drift = np.maximum(drift, lee)
    base = np.minimum(np.hypot(px - LAYOUT["base_x"], pz), np.hypot(px + LAYOUT["base_x"], pz))
    heated = 1 - step(LAYOUT["plaza"] - 4, LAYOUT["plaza"] + 0.5, base)
    path = LAYOUT["lane"] + turned(LAYOUT["lane"])[::-1]
    lane = 1 - step(LAYOUT["lane_half"], LAYOUT["lane_half"] + 3, edge_distance(px, pz, path, False))
    amount = np.clip(flow + crumb * 0.16 + drift * 0.36 - heated * 0.8 - 0.2 * lane, 0, 1)
    sz_, sx_ = np.gradient(flow, 1 / PER_M)
    out = np.stack([amount, 0.5 + np.clip(sx_, -0.5, 0.5), 0.5 + np.clip(sz_, -0.5, 0.5)], axis=-1)
    return Image.fromarray((out * 255 + 0.5).astype(np.uint8))


def clouds(size=512):
    x, y = np.meshgrid(np.arange(size) / size, np.arange(size) / size)

    def fbm(x, y, seed):
        v = 0
        for o in range(5):
            n = 4 * 2 ** o
            v = v + 0.5 ** (o + 1) * value_noise(x * n, y * n, seed + o, n)
        return v / (1 - 0.5 ** 5)

    warp = fbm(x, y, 20)
    bank = fbm(x + warp * 0.32, y + warp * 0.18, 40)
    bank = (bank - bank.min()) / (bank.max() - bank.min())
    return Image.fromarray((bank * 255 + 0.5).astype(np.uint8))


if __name__ == "__main__":
    out = Path(sys.argv[1])
    out.mkdir(parents=True, exist_ok=True)
    frost().save(out / "frost.png")
    clouds().save(out / "clouds.png")
