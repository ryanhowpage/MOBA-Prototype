"""Shared by Wingman's higher tier skins: a rider's legs, a closed sheet body
between two surfaces, and places on the standing model.
"""

import math

import bmesh
import vm
from vm import Vector, lerp, tr
from voyagers import o6kit as k

from skins._sea_life import Paint, smooth

# The pieces of his default body that belong to the ship, by the function
# that makes them (Skin.body's `drop`).
SHIP = ["hull", "cockpit", "tail", "wings", "engines"]


def no_hose(p):
    """For Skin.body's `change`: leaves out the hose to the helmet he no longer wears."""
    lowest = [p["color"](v.co) for v in list(p["bm"].verts)[:1]] if p["color"] is not None else []
    return False if p["by"] == ["pilot"] + p["by"][1:] and lowest and sum(lowest[0]) < .62 and max((p["local"] @ v.co).y for v in p["bm"].verts) > .37 else None


def loaf(cols, paint, close=True):
    """A closed skin over `cols`: each is a list of (point, color) running
    round a section, so the body is a tube of any cross section."""
    bm, tone = bmesh.new(), Paint()
    vs = [[tone.vert(bm, p, c) for p, c in ((q, paint(q)) for q in col)] for col in cols]
    n = len(vs[0])
    for a, b in zip(vs, vs[1:]):
        for i in range(n):
            j = (i + 1) % n
            bm.faces.new((a[i], a[j], b[j], b[i]))
    if close:
        bm.faces.new(vs[0])
        bm.faces.new(vs[-1])
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    return bm, tone


def leg(pen, hip, knee, ankle, toe, suit, boot, sole, r=.062):
    """A bent leg: cloth to the shin, then a boot that points at `toe`."""
    hip, knee, ankle, toe = (Vector(p) for p in (hip, knee, ankle, toe))
    line = smooth([hip, hip.lerp(knee, .55) + Vector((0, .008, 0)), knee], 3)
    n = len(line) - 1
    pen.add(vm.tube(line, r, 9, [lerp(r * 1.18, r * .92, i / n) for i in range(n + 1)]), suit)
    pen.add(vm.ellipsoid(r * .98, r * .98, r * .98, 10, 7), suit, tr(*knee))
    mid = knee.lerp(ankle, .42)
    pen.add(vm.tube([knee, mid, ankle], r * .8, 9, [r * .90, r * .84, r * .66]), suit)
    pen.add(vm.tube([mid, knee.lerp(ankle, .7), ankle], r, 9, [r * .98, r * .88, r * .80]), boot)
    pen.add(vm.tube([ankle.lerp(toe, -.32), ankle.lerp(toe, .1), ankle.lerp(toe, .65), toe], r, 9, [r * .55, r * .84, r * .78, r * .46]), boot)
    if sole:
        d = (toe - ankle).normalized()
        shin = (knee - ankle).normalized()
        down = -(shin - d * shin.dot(d)).normalized()
        pen.add(vm.moved(k.block(r * 1.25, r * .28, (toe - ankle).length * 1.35, .006), k.place(ankle.lerp(toe, .42) + down * r * .74, d) @ tr(0, 0, 0)), sole, flat=True)
