"""Shared by the Flagships of set 8: paints, a pen that takes metal and light,
and bodies of see-through light (visuals/skins/spirit_light.gdshader)."""

import math

import vm
from skinkit import rgb
from vm import Vector, lerp, smoothstep

INK, METAL = "rgb:FFFFFF+ink", "rgb:FFFFFF+metal+ink"


def flat(h):
    c = rgb(h)
    return lambda co: c


def fade(a, c, y0, y1, axis=1):
    """From color `a` at y0 to `c` at y1, in the piece's own space."""
    a, c = rgb(a), rgb(c)

    def at(co):
        t = min(max((co[axis] - y0) / (y1 - y0), 0), 1)
        t = t * t * (3 - 2 * t)
        return tuple(lerp(p, q, t) for p, q in zip(a, c))
    return at


def ghost(solid=1.0, lit=0.0, y0=None, y1=None, axis=1):
    """Paint for spirit_light: how solid and how bright, fading in from y0 to y1."""
    def at(co):
        t = 1.0 if y0 is None else min(max((co[axis] - y0) / (y1 - y0), 0), 1)
        return (solid * t * t * (3 - 2 * t), lit, 1.0)
    return at


class Put:
    """Adds pieces to one node: put(shape, paint, place). Paint is "RRGGBB"
    with "m" behind it for metal, "g" for light, "team", "var:..." or a function."""

    def __init__(self, s, node, weights=None, like=None):
        self.pen = s.on(node, weights, like)
        self.b = s.b

    def __call__(self, bm, paint, m=None, flat_=False, metal=False, ao=True):
        if callable(paint):
            if self.pen.place is not None:
                m = self.pen.place @ m if m is not None else self.pen.place
            self.b.add(bm, METAL if metal else INK, self.pen.w, at=self.pen.at, local=m, color=paint, flat=flat_, ao=ao)
        else:
            self.pen.add(bm, paint, m, flat=flat_, ao=ao)
        return self

    def spirit(self, bm, paint=None, m=None, mat="var:_spirit_mat"):
        if self.pen.place is not None:
            m = self.pen.place @ m if m is not None else self.pen.place
        self.b.add(bm, mat, self.pen.w, at=self.pen.at, local=m, color=paint or ghost(), ao=False)
        return self


def repaint(rows, metal=(), light=()):
    """A change() for Skin.body: {(first, last) or number: "RRGGBB[m]"}."""
    look = {}
    for key, color in rows.items():
        for i in range(key[0], key[1] + 1) if isinstance(key, tuple) else (key,):
            look[i] = color

    def change(p):
        c = look.get(p["i"])
        if c is None:
            return True
        if callable(c):
            p["role"], p["color"] = INK, c
        elif len(c) > 6 and "g" in c[6:]:
            p["role"], p["color"] = "glow:" + c[:6], None
        elif c == "team":
            p["role"], p["color"] = "team", None
        else:
            p["role"], p["color"] = METAL if "m" in c[6:] else INK, flat(c[:6])
        return True
    return change
