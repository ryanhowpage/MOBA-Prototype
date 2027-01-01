"""Pangolin (Deep Space): Tardigrade.

Every scale is a door. Overlapping bronze and copper scales from the long
snout to the tip of a tail that bends on four joints; a cream belly, big
digging claws, small bells on the harness and a woven desert blanket under it.
Three bands of scales across his back lift. Curled up he is a ball of shut
scales, dusty and pale when he is dry.
"""

import math
import random

import bmesh
import numpy as np
import vm
from skinkit import Skin
from skins import _waterbear as wb
from skins._sea_life import Paint, rgb, smooth
from vm import Vector, lerp, rot, tr
from voyagers import o6kit as k
from voyagers import tardigrade as t

DARK = rgb("5A2E18")
LIGHTS = [rgb(h) for h in ("DE9448", "D07C34", "F0B45E", "C06A2C", "E8A04E")]
BRONZE = "rgb:FFFFFF+metal+ink"
CREAM, SKIN, NOSE, HORN = "F5DCA6", "C79A6E", "4A2A20", "F3E6C4"
WEAVE = ["F0E2C0", "1F6E78", "F0E2C0", "E0A23A", "6A2E5A", "E0A23A", "F0E2C0", "1F6E78", "F0E2C0"]


class Hide(wb.Hide):
    """Plain leather: the scales do the rest. Only his belly keeps soft rolls."""

    def folds(self, p):
        x, y, z = p.T
        belly = np.clip((-.10 - y) / .15, 0, 1) * (z < 1.35)
        return super().folds(p) * (.25 + .75 * belly)


def hide(b):
    wb.colors(MOSS="8A5A38", DEEP="6E4228", PALE=CREAM, LIGHT="A8734A", PLUM=NOSE, CLAW=HORN, TOOTH="F6EBD0", STRAP="7A4424", CANVAS="D8B98A", IVORY="E9D6AC", NAVY="1F6E78")
    h = Hide(b, amp=.008, throat=False)
    # The mask: brow and cheeks run out into one long snout that dips.
    h.parts = [q for q in h.parts if q[3] != .06]
    h.more("_muzzle", lambda p: k.cap(p, (0, -.70, 1.555), (0, -.93, 1.475), .165, .098), SKIN, .10)
    h.more("_muzzle", lambda p: k.cap(p, (0, -.92, 1.475), (0, -1.10, 1.395), .094, .062), "D9B083", .05)
    h.more("_muzzle", lambda p: k.ell(p, (0, -1.135, 1.40), (.056, .042, .046)), NOSE, .02)
    for x in (1, -1):
        h.more("head", lambda p, x=x: k.cap(p, (.262 * x, -.40, 1.66), (.300 * x, -.36, 1.70), .050, .036), "E2B48C", .02)
    h.add(5600)
    return h


def paint_row(rnd, tone=1.0):
    v = rnd.uniform(.84, 1.10) * tone
    lt = rnd.choice(LIGHTS)
    return tuple(min(c * v, 1) for c in DARK), tuple(min(c * v, 1) for c in lt)


def scales(b, h):
    rnd = random.Random(8)
    groups = {}  # pivot -> (bmesh, paint)

    def pen(key):
        if key not in groups:
            groups[key] = (bmesh.new(), Paint())
        return groups[key]
    # Down his back in staggered rows, wide apart where he is wide.
    rows, spots = 19, []
    bands = {8: "_rows[0]", 12: "_rows[1]", 15: "_rows[2]"}
    for i in range(rows):
        s = .015 + .965 * i / (rows - 1)
        reach = np.interp(s, [0, .12, .3, .5, .75, 1], [62, 92, 104, 112, 118, 112])
        n = int(np.interp(s, [0, .15, .35, .6, .85, 1], [5, 8, 10, 12, 11, 8]))
        for j in range(n + (i % 2)):
            u = (j + (0 if i % 2 else .5)) / n
            spots.append((i, s, -reach + 2 * reach * u, reach * 2 / n))
    p, nr, way = h.back([q[1] for q in spots], [q[2] for q in spots])
    for (i, s, deg, gap), a, n, w in zip(spots, p, nr, way):
        # Under the blanket there is no room for any.
        if .30 < s < .57 and abs(deg) < 84:
            continue
        if a[1] < -.10 and a[2] < 1.34:
            continue
        r = np.interp(s, [0, .10, .35, .6, .85, 1], [.105, .135, .172, .190, .182, .160])
        dk, lt = paint_row(rnd)
        key = bands.get(i) if abs(deg) < 74 else None
        bm, paint = pen(key)
        wb.scale(bm, paint, a, n, w, r, r * 1.22, dk, lt, .30)
    # Smaller ones run down his brow, and a last few close the gap over the tail.
    ends = []
    for el, n, half, r in ((92, 5, 58, .120), (72, 4, 44, .108), (54, 3, 30, .094), (40, 2, 12, .078)):
        for j in range(n):
            a = math.radians(-half + 2 * half * j / (n - 1))
            e = math.radians(el)
            ends.append(((0, -.60, 1.56), (math.sin(a), -math.cos(e) * math.cos(a), math.sin(e) * math.cos(a)), (0, 1, .2), r))
    for el, n, half, r in ((44, 6, 66, .165), (24, 6, 72, .165), (4, 6, 70, .165)):
        for j in range(n):
            a, e = math.radians(-half + 2 * half * j / (n - 1)), math.radians(el)
            ends.append(((0, 1.05, .52), (math.sin(a) * math.cos(e), math.cos(a) * math.cos(e), math.sin(e)), (0, .5, -1), r))
    p, nr = h.land([q[0] for q in ends], [q[1] for q in ends], True, .60)
    bm, paint = pen(None)
    for a, n, (_, _, d, r) in zip(p, nr, ends):
        dk, lt = paint_row(rnd)
        wb.scale(bm, paint, a, n, d, r, r * 1.22, dk, lt, .26)
    # His arms and legs: four rows round the outer side of each.
    lim, meta = [], []
    for row, (a, e, w, r) in enumerate(t.SH):
        for x in (1, -1):
            f = lambda q: Vector((q[0] * x, q[1], q[2]))
            for m, (c0, c1, rr) in enumerate(((f(a), f(e), r), (f(e), f(w), r * .9))):
                d = (c1 - c0).normalized()
                out = Vector((x, .35, .75))
                out = (out - d * out.dot(d)).normalized()
                o2 = d.cross(out)
                for c in ((.45, .95) if m == 0 else (.38, .88)):
                    for ang in (-78, -26, 26, 78):
                        aa = math.radians(ang + (0 if c < .6 else 26))
                        if c > .6 and ang == 78:
                            continue
                        lim.append((c0.lerp(c1, c), out * math.cos(aa) + o2 * math.sin(aa)))
                        meta.append((d, .122))
    for row, (a, e, r0, r1) in enumerate(t.LEG):
        for x in (1, -1):
            c0, c1 = Vector((a[0] * x, a[1], a[2])), Vector((e[0] * x, e[1], e[2]))
            for c in (.30, .72):
                for ang in (-70, -25, 20, 65, 110):
                    aa = math.radians(ang + (0 if c < .5 else 22))
                    lim.append((c0.lerp(c1, c), Vector((x * math.cos(aa), math.sin(aa), .15))))
                    meta.append((Vector((0, 0, -1)), .135))
    p, nr = h.land([q[0] for q in lim], [q[1] for q in lim], start=.34)
    bm, paint = pen(None)
    for a, n, (d, r) in zip(p, nr, meta):
        dk, lt = paint_row(rnd)
        wb.scale(bm, paint, a, n, d, r, r * 1.2, dk, lt, .28)
    for key, (bm, paint) in groups.items():
        t.put(b, bm, BRONZE, h.weights if key is None else b.bone(key), color=paint)


TAIL = [(0, 1.24, .50), (.03, 1.48, .34), (.14, 1.66, .21), (.33, 1.74, .15), (.60, 1.70, .10)]


def tail(b, h):
    """Broad and flat, laid round to his left, scaled above and below."""
    fine = smooth([Vector((0, 1.05, .56))] + [Vector(p) for p in TAIL], 4)
    m = len(fine) - 1
    wide = [np.interp(i / m, [0, .2, .5, .8, 1], [.30, .275, .20, .125, .035]) for i in range(m + 1)]
    bones = wb.along(b, ["_tail[%d]" % i for i in range(4)], TAIL)
    bm = bmesh.new()
    rings, frames = [], []
    for i, p in enumerate(fine):
        d = (fine[min(i + 1, m)] - fine[max(i - 1, 0)]).normalized()
        side = d.cross(Vector((0, 0, 1))).normalized()
        up = side.cross(d)
        frames.append((d, side, up))
        rings.append([bm.verts.new(p + side * math.cos(a) * wide[i] + up * math.sin(a) * wide[i] * .56) for a in (2 * math.pi * q / 12 for q in range(12))])
    for a, c in zip(rings, rings[1:]):
        for q in range(12):
            bm.faces.new((a[q], a[(q + 1) % 12], c[(q + 1) % 12], c[q]))
    bm.faces.new(rings[-1])
    bm.faces.new(rings[0])
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    low = rgb(CREAM)
    t.put(b, bm, wb.INKED, bones, color=lambda co: low if co[2] < .06 else rgb("7A4A2C"))
    bm, paint, rnd = bmesh.new(), Paint(), random.Random(4)
    for i in range(1, m, 2):
        d, side, up = frames[i]
        n = max(2, int(round(wide[i] / .055)))
        for j in range(n + 1 - (i // 2) % 2):
            a = math.radians(lerp(-8, 188, (j + ((i // 2) % 2) * .5) / n))
            o = (side * math.cos(a) / 1.0 + up * math.sin(a) / .56).normalized()
            p = fine[i] + side * math.cos(a) * wide[i] + up * math.sin(a) * wide[i] * .56
            dk, lt = paint_row(rnd)
            r = max(wide[i] * .74, .055)
            wb.scale(bm, paint, p, o, d + up * .05, r, r * 1.45, dk, lt, .26)
    # The last one closes the tip.
    d, side, up = frames[-1]
    dk, lt = paint_row(rnd)
    wb.scale(bm, paint, fine[-1] + up * .02, up, d, .10, .17, dk, lt, .30)
    t.put(b, bm, BRONZE, bones, color=paint)
    # The team's lights ride on it, above and beside.
    d, side, up = frames[7]
    m0 = vm.Matrix(((side.x, d.x, up.x, 0), (side.y, d.y, up.y, 0), (side.z, d.z, up.z, 0), (0, 0, 0, 1)))
    t.put(b, k.block(.24, .050, .030, .008), "team", bones, m=tr(*(fine[7] + up * (wide[7] * .56 + .045))) @ m0, ao=False)


def face(b, h):
    head, muz = b.bone("head"), b.bone("_muzzle")
    for x in (1, -1):
        p, n = h.land([(0, -.62, 1.58)], [(.80 * x, -.42, .42)], start=.6)
        at = tr(*p[0]) @ rot(z=22 * x)
        t.put(b, vm.ellipsoid(.058, .056, .046, 12, 8), wb.PLAIN, head, m=at, color=t.flat("6A3C24"))
        t.put(b, vm.ellipsoid(.042, .050, .036, 12, 8), wb.PLAIN, head, m=at @ tr(.018 * x, -.010, -.002), color=t.flat("0E0A0A"))
        t.put(b, vm.ellipsoid(.013, .013, .010, 6, 5), wb.PLAIN, head, m=at @ tr(.052 * x, -.036, .020), color=t.flat("FFF6E0"), ao=False)
        t.put(b, vm.ellipsoid(.014, .010, .014, 7, 5), wb.PLAIN, muz, m=tr(.030 * x, -1.166, 1.412), color=t.flat("1A0E0C"))
    # A fine mouth line and the tongue, never quite put away.
    t.put(b, vm.tube([(-.052, -1.06, 1.372), (-.030, -1.125, 1.362), (0, -1.150, 1.360), (.030, -1.125, 1.362), (.052, -1.06, 1.372)], .007, 5), wb.PLAIN, muz, color=t.flat("3A1E18"))
    b.add(vm.tube([Vector(q) * t.S for q in ((0, 0, -.02), (0, -.012, .06), (.004, -.035, .115), (.010, -.040, .150))], .01, 7, [.017 * t.S, .016 * t.S, .013 * t.S, .004]), wb.INKED, b.bone("_tongue"), at="_tongue", color=t.flat("D88AA0"))


def brow_band(b, h):
    """A leather band over his brow with the team's light set in it, for anyone
    he faces: he carries his head low, in front of the lights on his chest."""
    head = b.bone("head")
    p, n = h.land([(0, -.60, 1.57)] * 9, [(x, -.50, .86) for x in (-1.0, -.75, -.5, -.25, 0, .25, .5, .75, 1.0)], start=.6)
    pts = smooth([Vector(q) + Vector(m) * .030 for q, m in zip(p, n)], 2)
    t.put(b, vm.tube(pts, .034, 7), wb.INKED, head, color=t.flat("7A4424"))
    out = [Vector(q) + Vector(m) * .058 for q, m in zip(p, n)]
    for part in (out[1:4], out[3:6], out[5:8]):
        part = smooth(part, 2)[1:-1]
        t.put(b, vm.tube(part, .024, 6), "team", head, ao=False)


def blanket(b, h):
    q = h.sheet(.285, .575, -96, 96, 10, 17, .038)

    def tone(i, j):
        c = WEAVE[i]
        # A row of stepped diamonds in the middle, small ones in the blue.
        if i == 4:
            return ("E0A23A", "6A2E5A")[j % 2]
        if i in (3, 5):
            return ("6A2E5A", "E0A23A")[j % 2]
        return c
    for bm, c in wb.cloth(q, .024, tone):
        t.put(b, bm, wb.INKED if c == "F0E2C0" else wb.PLAIN, h.weights, color=t.flat(c))
    # Knotted fringe along both hems.
    parts = []
    for j in (0, -1):
        for i in range(10):
            p = Vector(q[i, j])
            o = Vector((p.x, 0, 0)).normalized()
            parts.append(vm.tube([p, p + o * .012 + Vector((0, 0, -.05)), p + o * .02 + Vector((0, 0, -.105))], .01, 5, [.012, .017, .005]))
    t.put(b, vm.merge(*parts), wb.PLAIN, h.weights, color=t.flat("E0A23A"))


def bell(b, node, p, r=.052):
    """A small bronze bell hanging from design point p."""
    m = tr(*p) @ rot(x=90)
    bone = b.bone(node)
    t.put(b, vm.torus(r * .30, r * .10, 8, 5), "rgb:E8B45A+metal+ink", bone, m=m @ rot(x=90))
    t.put(b, vm.lathe([(r * 1.02, -r * 2.05), (r * 1.0, -r * 1.86), (r * .74, -r * 1.35), (r * .62, -r * .75), (r * .30, -r * .34), (.001, -r * .28)], 12, True, False), "rgb:E8B45A+metal+ink", bone, m=m)
    t.put(b, vm.ellipsoid(r * .26, r * .30, r * .26, 7, 5), wb.PLAIN, bone, m=m @ tr(0, -r * 2.12, 0), color=t.flat("5A2E18"))


def gear(b, h):
    up = wb.Lifted(h, .062)
    t.harness(b, up)
    for i, x in ((0, 1), (1, -1)):
        bell(b, "_bells[%d]" % i, h.on((0, -.05, 1.14), (.42 * x, -.80, .06), .055), .050)
        bell(b, "_bells[%d]" % (i + 2), h.on((0, .16, 1.0), (.95 * x, 0, .0), .075), .060)


def balls(s):
    for node, r, sq, dark, lights in (("_ball", .565, .93, DARK, LIGHTS), ("_husk", .485, .96, rgb("6A5644"), [rgb(c) for c in ("C2A988", "B39670", "D2BC9A")])):
        wb.on_ball(s, node, vm.ellipsoid(r * sq * .98, r * .98, r * .98, 16, 10), wb.PLAIN, lambda co, d=dark: d)
        bm, paint = wb.globe(r, sq, 7, 11, dark, lights, 3)
        wb.on_ball(s, node, bm, BRONZE if node == "_ball" else wb.INKED, paint)
        wb.team_hubs(s, node, r * sq + .035)


def build(b):
    s = Skin(b, __file__)
    h = hide(b)
    for row, (a, e, w, r) in enumerate(t.SH):
        for i, x in enumerate((1, -1)):
            t.claws(b, b.bone("_fores[%d]" % (row * 2 + i)), (w[0] * x, w[1], w[2]), (x * .05, -1, .10), 1.42 if row == 0 else 1.25)
    for row, (a, e, r0, r1) in enumerate(t.LEG):
        for i, x in enumerate((1, -1)):
            t.claws(b, b.bone("_legs[%d]" % (row * 2 + i)), (e[0] * x, e[1], .105), ((.35, .30)[row] * x, -1, 0), 1.05)
    face(b, h)
    brow_band(b, h)
    scales(b, h)
    tail(b, h)
    blanket(b, h)
    gear(b, h)
    balls(s)
