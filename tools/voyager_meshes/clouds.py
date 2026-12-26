"""Bakes the cloud pictures that weather skins draw with a shader (no cloud is
ever sculpted into a mesh): balls melted together, pushed about by noise and
looked at from the front.

    python tools/voyager_meshes/clouds.py visuals/skins/clouds [name ...]

Each PNG holds shape, not color, so visuals/skins/cloud.gdshader can light it:
red and green the way the surface faces (left to right, down to up), blue how
open to the sky it is, alpha how thick the cloud is there.
"""

import math
import os
import sys

import numpy as np
from PIL import Image


def noise3(p, seed=0):
    """Smooth value noise, 0..1."""
    i = np.floor(p).astype(np.int64)
    f = p - i
    f = f * f * (3 - 2 * f)

    def at(dx, dy, dz):
        n = (i[..., 0] + dx) * 374761393 + (i[..., 1] + dy) * 668265263 + (i[..., 2] + dz) * 2147483647 + seed * 1274126177
        n = (n ^ (n >> 13)) * 1274126177
        return ((n ^ (n >> 16)) & 0xFFFF) / 65535.0
    x = lambda dy, dz: at(0, dy, dz) * (1 - f[..., 0]) + at(1, dy, dz) * f[..., 0]
    y = lambda dz: x(0, dz) * (1 - f[..., 1]) + x(1, dz) * f[..., 1]
    return y(0) * (1 - f[..., 2]) + y(1) * f[..., 2]


def billow(p, seed, sizes):
    """Round lumps with creases between them, in up to three sizes."""
    out = 0.0
    for size, much in ((1.0, .55), (2.1, .3), (4.3, .15))[:sizes]:
        out = out + much * np.abs(noise3(p * size, seed) * 2 - 1)
    return out


def field(balls, cuts, lumps, seed, sizes=3):
    b = np.array([q[:4] for q in balls], np.float32)
    c = np.array([q[:4] for q in cuts], np.float32).reshape(-1, 4)

    def f(p):
        k = 55.0
        s = np.zeros(p.shape[:-1])
        for x, y, z, r in b:
            s += np.exp(-k * (np.sqrt((p[..., 0] - x) ** 2 + (p[..., 1] - y) ** 2 + (p[..., 2] - z) ** 2) - r))
        d = -np.log(np.maximum(s, 1e-30)) / k
        d = d - lumps * (billow(p * 6.0 + 40.0, seed, sizes) - .30)
        for x, y, z, r in c:
            q = r - np.sqrt((p[..., 0] - x) ** 2 + (p[..., 1] - y) ** 2 + (p[..., 2] - z) ** 2)
            h = np.clip(.5 + .5 * (d - q) / .05, 0, 1)
            d = q * (1 - h) + d * h + .05 * h * (1 - h)
            d = np.maximum(d, q)
        return d
    return f


def bake(balls, cuts=(), lumps=.09, seed=1, size=(256, 256), span=(1.0, 1.0), sizes=3):
    """Looks along -Z at a window `span` wide and high round the origin."""
    w, h = size
    x, y = np.meshgrid((np.arange(w) + .5) / w * 2 - 1, 1 - (np.arange(h) + .5) / h * 2)
    p = np.stack([x * span[0], y * span[1], np.full_like(x, 1.0)], -1)
    f = field(balls, cuts, lumps, seed, sizes)
    near = np.full(x.shape, 9.0)
    for _ in range(46):
        d = f(p)
        near = np.minimum(near, d)
        p[..., 2] -= np.clip(d, -.02, .3) * .75
        p[..., 2] = np.maximum(p[..., 2], -1.2)
    hit = p[..., 2] > -1.1
    e = .012
    n = np.stack([f(p + np.eye(3)[i] * e) - f(p - np.eye(3)[i] * e) for i in range(3)], -1)
    n /= np.linalg.norm(n, axis=-1, keepdims=True) + 1e-9
    sky = np.ones(x.shape)
    for dist, much in ((.05, 1.6), (.12, .8), (.25, .4)):
        sky -= much * np.clip(dist - f(p + (n * .6 + np.array([0, .5, .5])) * dist), 0, None)
    # Thin and ragged at the rim, solid within.
    edge = np.where(hit, np.clip((n[..., 2] - .02) / .42, 0, 1) ** .8, 0) + np.where(hit, 0, np.clip(1 - near / .045, 0, 1) ** 2 * .35)
    n = np.where(hit[..., None], n, np.stack([x * .5, y * .5, np.ones_like(x) * .5], -1))
    out = np.stack([n[..., 0] * .5 + .5, n[..., 1] * .5 + .5, np.clip(sky, 0, 1) * hit + .6 * ~hit, np.clip(edge, 0, 1)], -1)
    return Image.fromarray((np.clip(out, 0, 1) * 255).astype(np.uint8), "RGBA")


def small():
    """Four little fair-weather clouds side by side, flat underneath: few, round
    heaps, because they are only ever drawn small."""
    rnd = np.random.default_rng(5)
    sheet = Image.new("RGBA", (1024, 256))
    for i in range(4):
        q = (1, -1)[i // 2]
        balls = [(-.50, -.17, .02, .17), (-.27, -.02, .06, .25), (.06, .14 + .05 * (i % 2), .0, .31), (.34, -.02, .08, .23), (.54, -.18, .03, .15), (-.08, -.14, .20, .21), (.20, -.17, .20, .18), (-.32, -.20, .14, .15)]
        balls = [(x * q + rnd.uniform(-.05, .05), y + rnd.uniform(-.04, .06), z, r * rnd.uniform(.9, 1.1)) for x, y, z, r in balls]
        sheet.paste(bake(balls, [(0, -2.42, 0, 2.05)], .085, 3 + i, span=(.80, .80), sizes=1), (256 * i, 0))
    return sheet


def giant_face():
    """An old storm: heavy brows, a broad nose, full cheeks, hair and beard blown out sideways."""
    b = [(0, .22, -.12, .44), (0, -.05, -.05, .36)]
    for s in (-1, 1):
        b += [(.17 * s, .235, .30, .115), (.31 * s, .285, .23, .110), (.42 * s, .36, .12, .09),  # brows
              (.25 * s, -.05, .24, .150), (.33 * s, .04, .14, .12),  # cheeks
              (.10 * s, -.145, .37, .075), (.21 * s, -.20, .33, .070), (.31 * s, -.17, .25, .055), (.39 * s, -.11, .2, .04),  # mustache
              (.46 * s, .22, -.08, .20), (.62 * s, .36, -.12, .15), (.76 * s, .47, -.12, .10), (.86 * s, .56, -.12, .06),  # hair
              (.60 * s, .08, -.1, .14), (.74 * s, .14, -.1, .09), (.84 * s, .21, -.1, .055),
              (.26 * s, .62, -.12, .22), (.44 * s, .60, -.14, .17), (.58 * s, .69, -.14, .09),
              (.27 * s, -.36, .06, .19), (.41 * s, -.50, .02, .12), (.50 * s, -.63, .0, .07), (.14 * s, -.58, .06, .16), (.22 * s, -.76, .04, .09)]
    b += [(0, .12, .33, .070), (0, .03, .38, .090), (.07, -.0, .35, .060), (-.07, -.0, .35, .060), (0, .72, -.12, .19), (0, -.42, .13, .20), (0, -.74, .06, .11), (.02, -.88, .04, .055)]
    cut = [(.175, .115, .36, .088), (-.175, .115, .36, .088), (0, -.262, .44, .085)]
    return bake(b, cut, .085, 11, (512, 512), (1.0, 1.0), 2)


def giant_hand():
    """A right hand, palm up toward us, fingers spread, its wrist trailing off."""
    b = [(0, -.05, 0, .27), (.10, -.14, .02, .19), (-.12, -.14, .02, .18), (0, -.34, -.02, .20), (.04, -.54, -.04, .17), (-.02, -.72, -.05, .12), (.03, -.87, -.05, .07)]
    for a, ln, r in ((-40, .46, .125), (-13, .58, .135), (13, .56, .132), (40, .44, .118)):
        for t in (0, .25, .5, .75, 1):
            g = math.radians(a * (1 - .25 * t))
            q = .20 + ln * t
            b.append((q * math.sin(g), -.02 + q * math.cos(g), .02 + .16 * t * t, r * (1 - .28 * t)))
    for t in (0, .33, .66, 1):
        b.append((-.24 - .36 * t, -.16 + .22 * t, .04 + .10 * t, .15 - .025 * t))
    return bake(b, [(0, -.02, .42, .17)], .070, 23, (256, 256), (1.05, 1.05), 2)


def eye_lids():
    """The two lids of a great eye: banks of cloud that meet and stream away at the corners."""
    rnd = np.random.default_rng(9)
    b = []
    for side, fat in ((1, 1.0), (-1, .72)):
        for i in range(27):
            t = i / 26 * 2 - 1
            x = t * 1.22
            y = side * .52 * (1 - t * t) ** .9
            r = fat * (.195 * (1 - .66 * abs(t) ** 1.5)) * rnd.uniform(.8, 1.2)
            b.append((x, y + side * r * .75, rnd.uniform(-.05, .05), r))
            if i % 2 and abs(t) < .8:  # heaped higher on top of the lid
                b.append((x + rnd.uniform(-.03, .03), y + side * r * 1.6, -.05, r * rnd.uniform(.6, .95)))
    for q in (-1, 1):
        for i in range(7):
            b.append((q * (1.18 + .055 * i), -.02 * i + .008 * i * i * q, 0, .085 - .0085 * i))
    return bake(b, (), .10, 31, (640, 480), (1.6, 1.2), sizes=2)


PICTURES = {"small": small, "eye_lids": eye_lids, "giant_face": giant_face, "giant_hand": giant_hand}

if __name__ == "__main__":
    for name in sys.argv[2:] or PICTURES:
        PICTURES[name]().save(os.path.join(sys.argv[1], name + ".png"))
        print("cloud", name)
