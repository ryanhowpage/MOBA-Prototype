"""Shared by the pieces Drydock, Meridian and Lodestar place in the world
(visuals/wall_marker_models.gd). Made by Opus 5.6 (Dec 2026).

These are small on screen and repeat along a wall, so shapes stay cheap:
flat decals for stripes and bolts, open bands for poles, bevels only where an
edge catches light.
"""

import math

import bmesh
import vm
from vm import Vector, lerp, rot, tr
from voyagers import o6kit as k

INK = "rgb:FFFFFF"        # painted, with the ink outline
PLAIN = "part:Plain"      # painted, no outline: details lying on something
METAL = "part:Metal"
TEAM = "part:TeamLight"


class Pen:
    """Adds painted pieces to one node of the model."""

    def __init__(self, b, at=""):
        self.b, self.at, self.bone = b, at, b.bone(at)

    def __call__(self, bm, color, local=None, role=INK, flat=True, ao=True):
        c = tuple(k.srgb(color)) if isinstance(color, str) else None
        self.b.add(bm, role, self.bone, at=self.at, local=local, ao=ao, flat=flat, color=(lambda co: c) if c else color)

    def lit(self, bm, role, local=None, flat=True):
        self.b.add(bm, role, self.bone, at=self.at, local=local, ao=False, flat=flat)


def rod(y0, y1, r, segs=6, r1=None, ends=True):
    """A straight pole along Y; `ends` closes it."""
    bm = bmesh.new()
    lo, hi = [[bm.verts.new((q * math.cos(2 * math.pi * (i + .5) / segs), y, q * math.sin(2 * math.pi * (i + .5) / segs))) for i in range(segs)]
              for y, q in ((y0, r), (y1, r if r1 is None else r1))]
    for i in range(segs):
        j = (i + 1) % segs
        bm.faces.new((lo[i], hi[i], hi[j], lo[j]))
    if ends:
        bm.faces.new(lo)
        bm.faces.new(list(reversed(hi)))
    return bm


def bands(pen, spans, r, segs=6, role=INK):
    """A pole painted in bands: (y0, y1, color) each."""
    for i, (y0, y1, c) in enumerate(spans):
        pen(rod(y0, y1, r, segs, ends=i in (0, len(spans) - 1)), c, role=role, flat=False)


def decals(outlines):
    """Flat painted shapes facing +Z, one-sided: outlines counter-clockwise."""
    bm = bmesh.new()
    for o in outlines:
        f = bm.faces.new([bm.verts.new((p[0], p[1], 0.0)) for p in o])
        f.normal_update()
        if f.normal.z < 0:
            f.normal_flip()
    return bm


def dots(spots, r, n=6):
    """Bolt heads as flat decals."""
    return decals([[(x + r * math.cos(2 * math.pi * i / n), y + r * math.sin(2 * math.pi * i / n)) for i in range(n)] for x, y in spots])


def clip(poly, x0, x1, y0, y1):
    """A convex outline cut to a rectangle."""
    for axis, lim, sign in ((0, x0, 1), (0, x1, -1), (1, y0, 1), (1, y1, -1)):
        out = []
        for i, p in enumerate(poly):
            q = poly[(i + 1) % len(poly)]
            a, c = (p[axis] - lim) * sign, (q[axis] - lim) * sign
            if a >= 0:
                out.append(p)
            if a * c < 0:
                t = a / (a - c)
                out.append((lerp(p[0], q[0], t), lerp(p[1], q[1], t)))
        poly = out
        if len(poly) < 3:
            return []
    return poly


def hazard(w, h, pitch, lean=1.0):
    """Hazard stripes for a w x h plate, centered, facing +Z."""
    out, n = [], int((w + h * lean) / pitch) + 2
    for i in range(-n, n):
        x = i * pitch
        o = clip([(x, -h / 2), (x + pitch * .5, -h / 2), (x + pitch * .5 + h * lean, h / 2), (x + h * lean, h / 2)], -w / 2, w / 2, -h / 2, h / 2)
        if o:
            out.append(o)
    return decals(out)


def both(pen, make, color, y, z, x=0.0, role=PLAIN):
    """A decal on the front and on the back of something 2z thick."""
    for turn, s in ((0, 1), (180, -1)):
        pen(make(), color, tr(x, y, z * s) @ rot(y=turn), role, ao=False)
