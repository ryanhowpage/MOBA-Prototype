"""Lines of an oath in light: plain capitals built from straight strokes, laid
along any curve."""

import math

import bmesh
import vm
from vm import Vector, lerp, rot, tr
from voyagers import o6kit as k

# The oath. Plain English capitals, so that nothing in it can be taken for
# another sign.
OATH = "I WILL STAND HERE UNTIL THE LAST OF THEM IS HOME "
# Each capital: strokes as (x0, y0, x1, y1) in a box one high, x from -.25 to .25.
LETTERS = {
    "A": ((-.2, -.5, 0, .5), (0, .5, .2, -.5), (-.11, -.12, .11, -.12)),
    "D": ((-.18, -.5, -.18, .5), (-.18, .5, .2, .18), (.2, .18, .2, -.18), (.2, -.18, -.18, -.5)),
    "E": ((-.18, -.5, -.18, .5), (-.18, .5, .2, .5), (-.18, 0, .12, 0), (-.18, -.5, .2, -.5)),
    "F": ((-.18, -.5, -.18, .5), (-.18, .5, .2, .5), (-.18, 0, .12, 0)),
    "H": ((-.2, -.5, -.2, .5), (.2, -.5, .2, .5), (-.2, 0, .2, 0)),
    "I": ((0, -.5, 0, .5),),
    "K": ((-.18, -.5, -.18, .5), (-.18, -.05, .2, .5), (-.06, .12, .2, -.5)),
    "L": ((-.18, -.5, -.18, .5), (-.18, -.5, .2, -.5)),
    "M": ((-.23, -.5, -.23, .5), (-.23, .5, 0, 0), (0, 0, .23, .5), (.23, .5, .23, -.5)),
    "N": ((-.2, -.5, -.2, .5), (-.2, .5, .2, -.5), (.2, -.5, .2, .5)),
    "O": ((-.2, -.5, -.2, .5), (-.2, .5, .2, .5), (.2, .5, .2, -.5), (.2, -.5, -.2, -.5)),
    "P": ((-.18, -.5, -.18, .5), (-.18, .5, .2, .5), (.2, .5, .2, .02), (.2, .02, -.18, .02)),
    "R": ((-.18, -.5, -.18, .5), (-.18, .5, .2, .5), (.2, .5, .2, .02), (.2, .02, -.18, .02), (-.04, .02, .2, -.5)),
    "S": ((-.2, -.5, .2, -.5), (.2, -.5, .2, .0), (.2, .0, -.2, .0), (-.2, .0, -.2, .5), (-.2, .5, .2, .5)),
    "T": ((0, -.5, 0, .5), (-.23, .5, .23, .5)),
    "U": ((-.2, .5, -.2, -.5), (-.2, -.5, .2, -.5), (.2, -.5, .2, .5)),
    "V": ((-.22, .5, 0, -.5), (0, -.5, .22, .5)),
    "W": ((-.25, .5, -.13, -.5), (-.13, -.5, 0, .2), (0, .2, .13, -.5), (.13, -.5, .25, .5)),
}


def letter(i, high, thick=0.0, stroke=.13):
    """One letter as flat strokes, its face toward +Z. With a `thick` it is
    written on both sides, for letters that hang in the air."""
    bm, w = bmesh.new(), stroke * high / 2
    for x0, y0, x1, y1 in LETTERS[i]:
        a, c = Vector((x0, y0, 0)) * high, Vector((x1, y1, 0)) * high
        d = (c - a).normalized()
        side, on = Vector((d.y, -d.x, 0)) * w, d * w * .7
        pts = [a - on + side, c + on + side, c + on - side, a - on - side]
        bm.faces.new([bm.verts.new(p + Vector((0, 0, thick / 2))) for p in pts])
        if thick:
            bm.faces.new([bm.verts.new(p - Vector((0, 0, thick / 2))) for p in pts[::-1]])
    return bm


def line(place, n, high, word=0, thick=0.0, stroke=.13):
    """The words of the oath that fit in `n` places, from its word number `word`
    on, as one piece in the middle of the line. place(t) for t 0..1 is where each letter stands (its +X along the line, +Z
    out)."""
    said = (OATH * 3).split()
    text = ""
    for w in said[word % len(OATH.split()):]:  # whole words, as many as fit
        if len(text + w) > n:
            break
        text += w + " "
    text = text[:-1]
    left = (n - len(text)) / 2
    return vm.merge(*[vm.moved(letter(c, high, thick, stroke), place((left + i + .5) / n)) for i, c in enumerate(text) if c != " "])


def round_body(skin, d0, d1, y0, y1, lift):
    """place() for a line that runs round a k.Skin."""
    def at(t):
        p, n = skin.around(lerp(d0, d1, t), lerp(y0, y1, t), lift)
        return k.place(p, n)
    return at


def ring(r, d0=0, d1=360, y=0.0, squash=1.0, inward=False):
    """place() for a line on a hoop round Y, read from outside."""
    def at(t):
        a = math.radians(lerp(d0, d1, t))
        return k.place(Vector((math.sin(a) * r, y, math.cos(a) * r * squash)), Vector((math.sin(a), 0, math.cos(a))))
    return at


def wheel(r, d0=0, d1=360, z=0.0):
    """place() for a line on a flat ring that faces +Z, its letters' feet inward."""
    def at(t):
        a = lerp(d0, d1, t)
        return tr(math.sin(math.radians(a)) * r, math.cos(math.radians(a)) * r, z) @ rot(z=-a)
    return at
