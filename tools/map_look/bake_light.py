"""Works out a map's light from light_dump.gd's recording.

    python3 -I tools/map_look/bake_light.py /tmp/light prime art/map

Writes art/map/light_<map>.png, 1024 px. For every spot, rays in 16
directions climb over the solid shapes round it: what they block makes the
spot darker, and what glows near it tints it. Takes about 10 seconds.
Needs numpy, scipy and Pillow.
"""
import sys
import numpy as np
from PIL import Image
from scipy import ndimage as ndi

HALF = {"prime": 84.0, "delta": 84.0, "spire": 72.0}
N = 1024
WAYS = 16
REACH = 7.0      # meters a wall can darken
DISTS = (0.16, 0.33, 0.5, 0.75, 1.1, 1.5, 2.0, 2.8, 3.8, 5.0, 6.6)
DARKEST = 0.2
GLOW = 1.0
BRIGHTEST = 0.26  # the most a glow can add


def heights(path, half):
    tris = np.fromfile(path, "<f4").reshape(-1, 3, 3)
    tris = tris[tris[:, :, 1].max(1) > 0.03]
    big = 2 * N
    cell = 2 * half / big
    flat = tris[:, :, [0, 2]]
    e1, e2 = flat[:, 1] - flat[:, 0], flat[:, 2] - flat[:, 0]
    longest = np.maximum.reduce([np.linalg.norm(e1, axis=1), np.linalg.norm(e2, axis=1), np.linalg.norm(e1 - e2, axis=1)])
    steps = np.ceil(longest / (cell * 0.7)).astype(int) + 1
    top = np.zeros(big * big, np.float32)
    for s in np.unique(np.clip(2 ** np.ceil(np.log2(steps)).astype(int), 1, 512)):
        pick = tris[np.clip(2 ** np.ceil(np.log2(steps)).astype(int), 1, 512) == s]
        u, v = np.meshgrid(np.arange(s + 1) / s, np.arange(s + 1) / s)
        keep = u + v <= 1.0001
        u, v = u[keep], v[keep]
        for part in np.array_split(pick, max(1, len(pick) * len(u) // 4_000_000 + 1)):
            if len(part) == 0:
                continue
            p = part[:, None, 0] * (1 - u - v)[None, :, None] + part[:, None, 1] * u[None, :, None] + part[:, None, 2] * v[None, :, None]
            x = ((p[..., 0] + half) / cell).astype(int).ravel()
            z = ((p[..., 2] + half) / cell).astype(int).ravel()
            ok = (x >= 0) & (z >= 0) & (x < big) & (z < big)
            np.maximum.at(top, z[ok] * big + x[ok], p[..., 1].ravel()[ok])
    # Small holes between samples close; then two by two down to N.
    top = ndi.grey_closing(top.reshape(big, big), 3)
    return top.reshape(N, 2, N, 2).mean((1, 3))


def picture(path):
    im = Image.open(path).convert("RGB").resize((N, N), Image.BOX)
    return (np.asarray(im, np.float32) / 255.0) ** 2.2


def main():
    folder, name, out = sys.argv[1:4]
    half = HALF[name]
    cell = 2 * half / N
    h = heights(f"{folder}/{name}.tris", half)
    glow = picture(f"{folder}/{name}_glow.png")
    full = picture(f"{folder}/{name}_full.png")
    give = glow + full * 0.05
    open_sky = np.zeros((N, N), np.float32)
    for k in range(WAYS):
        a = 2 * np.pi * (k + 0.5) / WAYS
        horizon = np.zeros((N, N), np.float32)
        for d in DISTS:
            shift = (int(round(np.sin(a) * d / cell)), int(round(np.cos(a) * d / cell)))
            rise = np.maximum(np.roll(h, shift, (0, 1)) - h, 0.0) / d
            horizon = np.maximum(horizon, rise * (1.0 - 0.6 * d / REACH))
        open_sky += 1.0 / (1.0 + horizon * horizon)
    open_sky /= WAYS
    # Glow spreads softly over the ground and hardly climbs onto the blocks.
    got = sum(ndi.gaussian_filter(give, (m / cell, m / cell, 0)) * part for m, part in ((0.7, 0.45), (1.8, 0.55)))
    got *= np.where(h > 0.8, 0.3, 1.0)[..., None]
    # Only what differs from the map's usual light counts, so the average floor
    # keeps its brightness.
    floor = h < 0.3
    usual = np.median(got[floor & (full.sum(2) > 0.05)], axis=0)
    light = DARKEST + (1 - DARKEST) * np.clip(open_sky, 0, 1) ** 1.6
    extra = np.clip(got - usual * 1.3, 0, None) / max(usual.mean(), 1e-4) * 0.2
    extra *= GLOW / (1.0 + extra.max(2, keepdims=True) * GLOW / BRIGHTEST)
    light = light[..., None] + extra
    light *= 1.0 / np.median(light[floor & (full.sum(2) > 0.05)].mean(1))
    light = ndi.gaussian_filter(light, (0.7, 0.7, 0))
    print(name, "average on the floor", light[floor].mean(0).round(3), "darkest", light.min().round(2), "brightest", light.max().round(2))
    rgba = np.dstack([np.clip(light * 0.5, 0, 1), np.ones((N, N))])
    Image.fromarray((rgba * 255 + 0.5).astype(np.uint8), "RGBA").save(f"{out}/light_{name}.png", optimize=True)


main()
