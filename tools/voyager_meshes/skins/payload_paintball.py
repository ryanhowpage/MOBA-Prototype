"""Paintball (Dock): Payload."""

import math
import random

import bmesh
from skinkit import Skin
from vm import Matrix, Vector, tr


PAINT = ("FF3A8Ab", "2AC8FFb", "FFD23Ab", "5AE84Ab", "FF7A1Ab")
# Node, place, the way it faces (degrees round Y, then up), size, color.
HITS = [
    ("torso", (-.10, .60, .175), 0, 0, .135, 0), ("torso", (.12, .42, .18), 8, 0, .155, 1), ("torso", (-.09, .25, .165), -6, 0, .115, 2),
    ("torso", (-.13, .52, -.215), 180, 0, .162, 4), ("torso", (.13, .33, -.215), 180, 0, .149, 3), ("torso", (-.08, .16, -.2), 180, 0, .121, 0),
    ("head", (.07, .13, .15), 12, -20, .095, 3), ("head", (-.11, .10, -.12), 215, -20, .115, 1), ("head", (.05, .19, -.06), 160, -60, .108, 2),
    ("arm_l", (.075, -.12, .01), 90, 0, .115, 4), ("arm_l", (.02, -.42, .07), 10, 0, .081, 0),
    ("arm_r", (-.075, -.14, .01), -90, 0, .115, 0), ("arm_r", (-.02, -.42, .07), -10, 0, .081, 2),
    ("leg_l", (.03, -.30, .105), 10, 0, .121, 4), ("leg_l", (.10, -.50, .0), 90, 0, .108, 1), ("leg_l", (0, -.45, -.10), 180, 0, .115, 2),
    ("leg_r", (-.02, -.24, .11), -10, 0, .115, 1), ("leg_r", (-.01, -.52, .10), 0, 0, .121, 3), ("leg_r", (-.02, -.33, -.11), 180, 0, .121, 0),
]


def build(b):
    s = Skin(b, __file__)
    s.body(change=lambda p: p.update(role=p["role"] + "+bright") if p["role"].startswith("hull") else None)
    s.draft(only=range(40, 46))
    for n, (node, at, turn, up, size, paint) in enumerate(HITS):
        s.on(node).add(splat(size, n), PAINT[paint], tr(*at) @ Matrix.Rotation(math.radians(turn), 4, "Y") @ Matrix.Rotation(math.radians(up), 4, "X"))


def splat(size, seed):
    """A burst of paint facing +Z, bent back at its rim to lie on a round
    body: a blob with runs of uneven length, and two that got away."""
    dice = random.Random(seed)
    bm, n = bmesh.new(), 9
    rim = []
    for i in range(n):
        a, far = 2 * math.pi * (i + dice.uniform(-.2, .2)) / n, size * dice.uniform(.9, 1.3)
        for off, r in ((-.24, .72), (-.09, far / size), (.09, far / size), (.24, .72)):
            q = a + off * 2 * math.pi / n * 1.6
            x, y = r * size * math.cos(q), r * size * math.sin(q)
            rim.append(Vector((x, y, -(x * x) / .22)))
    top = bm.verts.new((0, 0, .028))
    mid = [bm.verts.new((v.x * .6, v.y * .6, v.z * .36 + .022)) for v in rim]
    low = [bm.verts.new((v.x, v.y, v.z + .002)) for v in rim]
    for i in range(len(rim)):
        j = (i + 1) % len(rim)
        bm.faces.new((top, mid[i], mid[j]))
        bm.faces.new((mid[i], low[i], low[j], mid[j]))
    return bm
