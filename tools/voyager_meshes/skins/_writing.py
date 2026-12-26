"""Lines of an invented script in light: letters built from a stem and a few
strokes, laid along any curve. No real alphabet."""

import math
import random

import bmesh
import vm
from vm import Vector, lerp, rot, tr
from voyagers import o6kit as k

# Each letter: strokes as (x0, y0, x1, y1) in a box one high, x from -.3 to .3.
LETTERS = (
    ((0, -.5, 0, .5), (0, .1, .28, .34)),
    ((-.16, -.5, -.16, .5), (-.16, .5, .22, .22), (-.16, -.1, .22, .22)),
    ((0, -.5, 0, .5), (-.24, -.14, .24, .16)),
    ((.14, -.5, .14, .5), (.14, .36, -.26, .08), (.14, -.02, -.26, -.30)),
    ((-.14, -.5, -.14, .5), (-.14, -.5, .24, -.22), (-.14, .1, .20, .34)),
    ((0, -.5, 0, .26), (-.24, .5, 0, .22), (.24, .5, 0, .22)),
    ((-.18, -.5, -.18, .5), (.18, -.5, .18, .5), (-.18, .16, .18, -.12)),
    ((0, -.3, 0, .5), (0, -.3, .24, -.5), (0, -.3, -.24, -.5)),
)


def letter(i, high, thick=0.0, stroke=.13):
    """One letter as flat strokes, its face toward +Z. With a `thick` it is
    written on both sides, for letters that hang in the air."""
    bm, w = bmesh.new(), stroke * high / 2
    for x0, y0, x1, y1 in LETTERS[i % len(LETTERS)]:
        a, c = Vector((x0, y0, 0)) * high, Vector((x1, y1, 0)) * high
        d = (c - a).normalized()
        side, on = Vector((d.y, -d.x, 0)) * w, d * w * .7
        pts = [a - on + side, c + on + side, c + on - side, a - on - side]
        bm.faces.new([bm.verts.new(p + Vector((0, 0, thick / 2))) for p in pts])
        if thick:
            bm.faces.new([bm.verts.new(p - Vector((0, 0, thick / 2))) for p in pts[::-1]])
    return bm


def line(place, n, high, seed=1, thick=0.0, words=(3, 6), stroke=.13):
    """`n` letters as one piece. place(t) for t 0..1 is where each stands (its
    +X along the line, +Z out). Gaps part them into words."""
    rng = random.Random(seed)
    bits, left = [], rng.randint(*words)
    for i in range(n):
        if left == 0:
            left = rng.randint(*words)
            continue
        left -= 1
        bits.append(vm.moved(letter(rng.randrange(len(LETTERS)), high * rng.uniform(.92, 1.06), thick, stroke), place((i + .5) / n)))
    return vm.merge(*bits)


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
