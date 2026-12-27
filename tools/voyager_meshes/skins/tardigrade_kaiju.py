"""Kaiju (Flagship): Tardigrade.

Form 1, Rubber Suit: he is inside an old movie monster. Baggy gray-brown
rubber, foam plates, a zipper, ping-pong eyes, his own face in its cardboard
jaws, and a cardboard skyline with a water tower strapped on behind.
Form 2, The Real One: living dark scales, bone plates, tusks round the mouth
and a piece of the town's power line over one shoulder.
Form 3, King Of Monsters: nearly black, amber light in every plate and seam, a
crown of horns, and two tiny helicopters that keep their distance.
"""

import math
import random

import bmesh
import numpy as np
import vm
from skinkit import Skin
from skins import _waterbear as wb
from skins import _worlds as w
from skins._sea_life import Paint, blend, rgb, smooth
from vm import Vector, lerp, rot, scl, tr
from voyagers import o6kit as k
from voyagers import tardigrade as t

FELT, CARD, CARD2, TAPE = "C9B184", "C49A64", "A87C48", "E6D9A8"
TONES = {
    1: dict(MOSS="7A6E5C", DEEP="5E5345", PALE="A89878", LIGHT="8E816B", PLUM="5A2030", CLAW="E8D8A8", TOOTH="EFE6CC", STRAP="3E4148", CANVAS="C49A64", IVORY="D9C39A"),
    2: dict(MOSS="4A4A3C", DEEP="33342C", PALE="A8946A", LIGHT="65634C", PLUM="6A2A3E", CLAW="E4D3A4", TOOTH="F2E8CC", STRAP="3A2E26", CANVAS="8D8A78", IVORY="D9D4C4"),
    3: dict(MOSS="25222A", DEEP="17151B", PALE="4A3C34", LIGHT="37323C", PLUM="3A1626", CLAW="F2DCA0", TOOTH="FFF0C8", STRAP="2A2420", CANVAS="8D8A78", IVORY="D9D4C4"),
}
TAIL = [(0, 1.24, .50), (-.03, 1.48, .34), (-.14, 1.66, .22), (-.33, 1.74, .16), (-.62, 1.70, .10)]
PLATES = [((0, -.24, 1.72), .15, .13), ((0, .08, 1.54), .24, .20), ((0, .34, 1.36), .34, .27), ((0, .62, 1.15), .36, .28), ((0, .90, .95), .28, .22), ((0, 1.14, .82), .19, .15)]


class Hide(wb.Hide):
    def __init__(self, b, form):
        super().__init__(b, amp=(.016, .010, .010)[form - 1])
        self.form = form

    def folds(self, p):
        if self.form > 1:
            return super().folds(p)
        # Rubber that is a size too big: slack wrinkles at every joint.
        x, y, z = p.T
        slack = np.sin(z * 46 + 2.2 * np.sin(x * 9) + 1.6 * np.sin(y * 7))
        bend = np.exp(-((z - .30) / .16) ** 2) + np.exp(-((np.abs(x) - .60) / .12) ** 2) * (y < .1)
        return super().folds(p) * .45 + slack * np.clip(bend, 0, 1) * .8


def hide(b, form):
    wb.colors(**TONES[form])
    h = Hide(b, form)
    if form > 1:
        # A heavy brow, a hump of neck, thicker wrists.
        for x in (1, -1):
            h.more("head", lambda p, x=x: k.cap(p, (.07 * x, -.80, 1.735), (.30 * x, -.62, 1.80), .060, .050), "33342C" if form == 2 else "141217", .05)
            h.more("head", lambda p, x=x: k.ell(p, (.20 * x, -.70, 1.47), (.12, .14, .11)), "5A573F" if form == 2 else "2A262E", .07)
        h.more("_chest", lambda p: k.ell(p, (0, .02, 1.40), (.36, .26, .22)), "4A4A3C" if form == 2 else "211E26", .12)
    else:
        # The costume's head: a hood with a snub upper jaw over his face.
        h.more("head", lambda p: k.ell(p, (0, -.70, 1.70), (.24, .24, .13)), "84775F", .06)
    h.add((8600, 5700, 4700)[form - 1])
    return h


def claws(b, big=1.0):
    for row, (a, e, w_, r) in enumerate(t.SH):
        for i, x in enumerate((1, -1)):
            t.claws(b, b.bone("_fores[%d]" % (row * 2 + i)), (w_[0] * x, w_[1], w_[2]), (x * .05, -1, .12), 1.12 * big)
    for row, (a, e, r0, r1) in enumerate(t.LEG):
        for i, x in enumerate((1, -1)):
            t.claws(b, b.bone("_legs[%d]" % (row * 2 + i)), (e[0] * x, e[1], .105), ((.35, .30)[row] * x, -1, 0), big)


# ---------------------------------------------------------------- tail

def tail(b, form, tones):
    fine = smooth([Vector((0, 1.05, .54))] + [Vector(p) for p in TAIL], 4)
    m = len(fine) - 1
    wide = [np.interp(i / m, [0, .2, .5, .8, 1], [.27, .235, .165, .105, .030]) for i in range(m + 1)]
    if form == 1:  # stuffed, a bit lumpy, sewn shut at its blunt end
        wide = [r * (1.0 + .05 * math.sin(i * 1.9)) for i, r in enumerate(wide)]
        wide[-1] = .055
    bones = wb.along(b, ["_tail[%d]" % i for i in range(4)], TAIL)
    dark, mid, low = (rgb(tones[c]) for c in ("DEEP", "MOSS", "PALE"))

    def paint(co):
        i = min(range(m + 1), key=lambda j: (fine[j] - co).length_squared)
        up = (co[2] - fine[i].z) / max(wide[i], .01)
        c = blend(low, mid, min(max(up * 1.6 + .8, 0), 1))
        return blend(c, dark, .35 if i % 2 else 0)
    t.put(b, vm.tube(fine, .1, 12, wide), wb.INKED, bones, color=paint)
    if form == 1:
        for i in (5, 10, 14):
            d = (fine[i + 1] - fine[i - 1]).normalized()
            t.put(b, vm.torus(wide[i] * 1.0, .010, 18, 4), wb.PLAIN, bones, m=t.aim(fine[i], d), color=t.flat("4A4136"))
    else:
        bm, pt = bmesh.new(), Paint()
        rnd = random.Random(6)
        for i in range(2, m, 2):
            d = (fine[i + 1] - fine[i - 1]).normalized()
            side = d.cross(Vector((0, 0, 1))).normalized()
            up = side.cross(d)
            for a in ((20, 65, 115, 160) if (i // 2) % 2 else (0, 42, 138, 180)):
                a = math.radians(a)
                o = side * math.cos(a) + up * math.sin(a)
                r = max(wide[i] * .80, .05)
                c = rnd.uniform(.85, 1.15)
                wb.scale(bm, pt, fine[i] + o * wide[i], o, d, r, r * 1.35, tuple(q * c for q in dark), tuple(min(q * c * 1.1, 1) for q in rgb(tones["LIGHT"])), .34, blunt=True)
        t.put(b, bm, wb.INKED, bones, color=pt)
        # A last row of spikes along the top: bone, or lit from inside.
        for i in (6, 8, 10, 12, 14):
            r = wide[i]
            p = fine[i] + Vector((0, 0, r * .85))
            d = (fine[i + 1] - fine[i - 1]).normalized()
            q = p + Vector((0, 0, r * 1.05 + .02)) + d * r * .7
            sp = vm.tube([p, p.lerp(q, .55) + Vector((0, 0, .012)), q], .02, 5, [r * .42, r * .27, .003])
            if form == 2:
                t.put(b, sp, wb.INKED, bones, color=t.flat("D9C79A"), flat=True)
            else:
                t.put(b, sp, "var:_plate_mats[5]", bones, ao=False, flat=True)
    # A band of the team's light round it for anyone behind.
    i = 5
    d = (fine[i + 1] - fine[i - 1]).normalized()
    t.put(b, vm.torus(wide[i] + .012, .016, 20, 5), "team", bones, m=t.aim(fine[i], d), ao=False)


# ---------------------------------------------------------------- his back

def plate(wide, high, seed, points=3, thick=.05):
    """A ragged plate standing up +Y, its broad side to +-X, leaning back (+Z)."""
    rnd = random.Random(seed)
    out = [(-wide * .5, 0.0)]
    n = points * 2 + 1
    for i in range(n):
        u = i / (n - 1)
        a = math.pi * (1 - u)
        r = 1.0 if i % 2 else .74
        out.append((math.cos(a) * wide * .56 * r + wide * .13 * math.sin(a), max(math.sin(a), .16) * high * r * rnd.uniform(.94, 1.08)))
    out.append((wide * .5, 0.0))
    if sum(p[0] * q[1] - q[0] * p[1] for p, q in zip(out, out[1:] + out[:1])) < 0:
        out.reverse()
    bm = vm.slab(out, thick, thick * .30, 1)
    for v in bm.verts:  # thin at the edge, thick at the root
        v.co.z *= lerp(1.25, .45, min(max(v.co.y / high, 0), 1))
    return vm.moved(bm, rot(y=-90))


def plates(b, form):
    """Built in the design's axes: up is +Z there, so each is turned."""
    lean = [-20, -32, -36, -38, -34, -30]
    for i, (p, wide, high) in enumerate(PLATES):
        bone = b.bone("_plates[%d]" % i)
        x = (.05 if i % 2 else -.05) if form == 1 else 0.0
        m = tr(p[0] + x, p[1], p[2] - .03) @ rot(x=lean[i]) @ rot(x=90)
        high = high * (1.25, 1.12, 1.2)[form - 1]
        if form == 1:  # foam, with a felt edge
            bm = plate(wide * .95, high, i, 2, .085)
            t.put(b, bm, wb.INKED, bone, m=m, color=lambda co, h=high: blend(rgb("A8762E"), rgb("E8C878"), co[1] / h))
        elif form == 2:
            bm = plate(wide, high, i, 4)
            t.put(b, bm, wb.INKED, bone, m=m, flat=True, color=lambda co, h=high: blend(rgb("5A4C3A"), rgb("EBDCB0"), min(max(co[1] / h * 1.15 - .1, 0), 1)))
        else:
            # Black at the root and rim, the light in the middle.
            bm = plate(wide, high, i, 4, .044)
            t.put(b, bm, "var:_plate_mats[%d]" % i, bone, m=m, flat=True, ao=False)
            for q in (-1, 1):
                for j in range(3):
                    u = (j - 1) * .30
                    rib = vm.tube([(q * .020, 0, u * wide), (q * .024, high * .40, u * wide * 1.10 - .06 * high), (q * .010, high * (.86 - .2 * abs(u)), u * wide * 1.25 - .12 * high)], .012, 4, [.026, .015, .003])
                    t.put(b, rib, wb.PLAIN, bone, m=m, color=t.flat("17151B"))
            t.put(b, vm.ellipsoid(.055, high * .16, wide * .50, 10, 5), wb.INKED, bone, m=m, color=t.flat("1E1B22"))


def scutes(b, h, form):
    """Hard scales on his back and arms, broad plates down the belly."""
    tones = TONES[form]
    rnd, bm, paint = random.Random(12), bmesh.new(), Paint()
    dark, light = rgb(tones["DEEP"]), rgb(tones["LIGHT"])
    rows, spots = 15, []
    for i in range(rows):
        s = .06 + .92 * i / (rows - 1)
        reach = np.interp(s, [0, .12, .3, .5, .75, 1], [60, 84, 96, 104, 108, 100])
        n = int(np.interp(s, [0, .15, .35, .6, .85, 1], [4, 6, 8, 9, 8, 6]))
        for j in range(n + (i % 2)):
            deg = -reach + 2 * reach * (j + (0 if i % 2 else .5)) / n
            spots.append((s, deg))
    p, nr, way = h.back([q[0] for q in spots], [q[1] for q in spots])
    for (s, deg), a, n, d in zip(spots, p, nr, way):
        if abs(deg) < 9 or (a[1] < -.10 and a[2] < 1.36):
            continue
        r = np.interp(s, [0, .10, .35, .6, .85, 1], [.085, .110, .165, .190, .180, .150]) * rnd.uniform(.80, 1.12)
        c = rnd.uniform(.86, 1.18)
        wb.scale(bm, paint, a, n, d, r, r * 1.08, tuple(q * c for q in dark), tuple(min(q * c * 1.12, 1) for q in light), .36, blunt=True)
    lim, meta = [], []
    for a, e, w_, r in t.SH:
        for x in (1, -1):
            f = lambda q: Vector((q[0] * x, q[1], q[2]))
            for c0, c1 in ((f(a), f(e)), (f(e), f(w_))):
                d = (c1 - c0).normalized()
                out = Vector((x, .35, .75))
                out = (out - d * out.dot(d)).normalized()
                o2 = d.cross(out)
                for ang in (-52, 0, 52):
                    aa = math.radians(ang)
                    lim.append((c0.lerp(c1, .62), out * math.cos(aa) + o2 * math.sin(aa)))
                    meta.append((d, .125))
    for a, e, r0, r1 in t.LEG:
        for x in (1, -1):
            c0, c1 = Vector((a[0] * x, a[1], a[2])), Vector((e[0] * x, e[1], e[2]))
            for ang in (-50, 0, 50, 100):
                aa = math.radians(ang)
                lim.append((c0.lerp(c1, .5), Vector((x * math.cos(aa), math.sin(aa), .15))))
                meta.append((Vector((0, 0, -1)), .15))
    p, nr = h.land([q[0] for q in lim], [q[1] for q in lim], start=.34)
    for a, n, (d, r) in zip(p, nr, meta):
        c = rnd.uniform(.86, 1.18)
        wb.scale(bm, paint, a, n, d, r, r * 1.1, tuple(q * c for q in dark), tuple(min(q * c * 1.12, 1) for q in light), .36, blunt=True)
    t.put(b, bm, wb.INKED, h.weights, color=paint)
    # The belly: six bands, each over the next. In form 3 light shows between.
    zs = [1.20, 1.08, .96, .84, .72, .60]
    for i, z in enumerate(zs):
        half = (24, 30, 34, 34, 30, 24)[i]
        q = np.zeros((3, 9, 3))
        degs = np.radians(np.linspace(-half, half, 9))
        for j, dz in enumerate((.055, 0, -.062)):
            cen = np.tile([0, .02 + .10 * (1.2 - z), z + dz], (9, 1))
            pp, nn = h.land(cen, np.stack([np.sin(degs), -np.cos(degs), np.zeros(9)], 1), True)
            q[j] = pp + nn * (.010, .030, .040)[j]
        for bm, c in wb.cloth(q, .022, lambda i_, j_: 0):
            hi, lo = rgb(tones["PALE"]), rgb(tones["DEEP"])
            t.put(b, bm, wb.INKED, h.weights, color=lambda co, z=z: blend(lo, hi, min(max((z + .075 - co[2]) / .11, 0), 1)))
        if form == 3 and i < 5:
            mid = [Vector(v) - Vector((0, -.004, .012)) for v in q[2][1:-1]]
            t.put(b, vm.tube(mid, .012, 5), "var:_seam_mat", h.weights, ao=False)


# ---------------------------------------------------------------- faces

def zipper(b, h):
    p, nr, way = h.back(np.linspace(.16, .985, 60), np.zeros(60))
    line = [Vector(a + n * .008) for a, n in zip(p, nr)]
    for q in (-1, 1):
        t.put(b, vm.tube([v + Vector((q * .026, 0, 0)) for v in line[::2]], .012, 4), wb.PLAIN, h.weights, color=t.flat("3A342C"))
    teeth = []
    for i, (v, n, d) in enumerate(zip(line, nr, way)):
        m = vm.Matrix(((1, 0, 0, 0), (0, d[1], n[1], 0), (0, d[2], n[2], 0), (0, 0, 0, 1)))
        teeth.append(vm.moved(k.bar(.026, .013, .012), tr(*(v + Vector((.007 if i % 2 else -.007, 0, 0)))) @ m))
    t.put(b, vm.merge(*teeth), "rgb:D8B860+metal", h.weights, flat=True)
    v, d = line[4], Vector(way[4])
    n = Vector(nr[4])
    t.put(b, k.block(.050, .060, .030, .006), "rgb:D8B860+metal+ink", h.weights, m=tr(*(v + n * .012)) @ vm.Matrix(((1, 0, 0, 0), (0, d.y, n.y, 0), (0, d.z, n.z, 0), (0, 0, 0, 1))))
    t.put(b, vm.tube([v + n * .03, v + n * .036 + d * .07, v + n * .02 + d * .12], .010, 5), "rgb:D8B860+metal", h.weights)


def suit_face(b, h):
    """Ping-pong eyes that look two ways, foam brows and cardboard teeth round
    the hole his own mouth looks out of."""
    t.face(b, h)
    head = b.bone("head")
    # His real eyes stay behind the rubber: the costume's go over them.
    b.pieces = [p for p in b.pieces if not (p["color"] and p["weights"](Vector((0, 0, 0))) == {head: 1.0} and len(p["bm"].verts) < 100 and p["role"] == t.PLAIN and "eye" not in p)]
    for x, look in ((1, (.18, -.95, .20)), (-1, (-.45, -.85, -.25))):
        c = Vector((.155 * x, -.80, 1.815))
        t.put(b, vm.ellipsoid(.088, .088, .088, 14, 9), wb.INKED, head, m=tr(*c), color=t.flat("F8F2E2"))
        d = Vector(look).normalized()
        t.put(b, vm.ellipsoid(.040, .016, .040, 10, 5), wb.PLAIN, head, m=t.aim(c + d * .080, d), color=t.flat("15130F"))
        t.put(b, vm.torus(.090, .012, 16, 5), wb.PLAIN, head, m=t.aim(c + Vector((0, .02, 0)), (0, -1, .1)), color=t.flat("4A4136"))
        brow = vm.tube([(.05 * x, -.86, 1.885), (.16 * x, -.86, 1.925), (.27 * x, -.79, 1.915)], .02, 6, [.020, .028, .012])
        t.put(b, brow, wb.INKED, head, color=t.flat("4A4136"))
    m = t.aim((0, -.950, 1.445), Vector((0, -1, -.19)).normalized())
    for side, node in ((1, "_jaw_l"), (-1, "_jaw_r")):
        bone = b.bone(node)
        arc = [(.178 * math.cos(a) * side, -.012, .178 * math.sin(a)) for a in (math.radians(-86 + 172 * i / 8) for i in range(9))]
        t.put(b, vm.tube(arc, .026, 7), wb.INKED, bone, m=m, color=t.flat("7A6E5C"))
        for i in range(5):
            a = math.radians(-72 + 36 * i)
            c, s_ = math.cos(a) * side, math.sin(a)
            tooth = k.plate([(-.030, 0), (.030, 0), (.002, .078)], .012, .002)
            if side < 0:
                pass
            t.put(b, tooth, wb.INKED, bone, m=m @ tr(.160 * c, .018, .160 * s_) @ rot(x=-90) @ rot(z=math.degrees(math.atan2(-s_, c)) + 90) @ rot(x=16), color=t.flat("F0E2BC" if i != 3 else CARD), flat=True)


def real_face(b, h, form):
    t.face(b, h)
    head = b.bone("head")
    glow = form == 3
    for x, node in ((1, "_jaw_l"), (-1, "_jaw_r")):
        bone = b.bone(node)
        # Two tusks a side, hooked in toward the mouth.
        for pts, r in (([(.15, -.80, 1.55), (.27, -.93, 1.60), (.28, -1.08, 1.60), (.19, -1.19, 1.56)], .050),
                       ([(.14, -.80, 1.39), (.25, -.92, 1.32), (.26, -1.07, 1.28), (.165, -1.17, 1.30)], .046)):
            line = smooth([Vector((p[0] * x, p[1], p[2])) for p in pts], 3)
            n = len(line) - 1
            t.put(b, vm.tube(line, .01, 7, [lerp(r, .004, (i / n) ** 1.3) for i in range(n + 1)]), wb.INKED, bone,
                  color=lambda co: blend(rgb("8A7450" if form == 2 else "2A2020"), rgb("F2E4BC" if form == 2 else "FFC25A"), min(max((-.86 - co[1]) / .26, 0), 1)))
            t.put(b, vm.torus(r * 1.05, .016, 10, 5), wb.PLAIN, bone, m=t.aim(line[1], line[2] - line[0]), color=t.flat(TONES[form]["DEEP"]))
        # A slit of an eye under the brow.
        t.put(b, vm.ellipsoid(.034, .046, .026, 10, 6), "glow:FFC04A", head, m=tr(.250 * x, -.752, 1.690) @ rot(z=20 * x) @ rot(y=16 * x), ao=False)
        t.put(b, vm.ellipsoid(.009, .012, .024, 6, 5), wb.PLAIN, head, m=tr(.262 * x, -.792, 1.692) @ rot(z=20 * x), color=t.flat("14100C"), ao=False)
    if form == 3:
        # The crown: nine horns in an arc over the brow, the middle ones tallest.
        for i in range(9):
            a = math.radians(-100 + 25 * i)
            p, n = h.land([(0, -.46, 1.58)], [(math.sin(a), .10 - .10 * math.cos(a), max(math.cos(a), .12))], start=.6)
            p, n = Vector(p[0]), Vector(n[0])
            ln = (.115, .15, .19, .235, .265)[4 - abs(i - 4)]
            tip = p + n * ln + Vector((0, .10 * ln / .2, .06 * ln / .2))
            bend = p.lerp(tip, .5) + n * ln * .16
            r = .030 + .06 * ln
            line = smooth([p - n * .02, bend, tip], 3)
            m = len(line) - 1
            t.put(b, vm.tube(line, .01, 7, [lerp(r, .004, (j / m) ** 1.1) for j in range(m + 1)]), wb.INKED, head,
                  color=lambda co, p=p, ln=ln: blend(rgb("1E1B22"), rgb("FFC866"), min(max((Vector(co) - p).length / ln * 1.3 - .35, 0), 1)))
    else:
        for x in (1, -1):
            for i, (y, z, ln) in enumerate(((-.62, 1.80, .10), (-.48, 1.84, .13), (-.34, 1.80, .10))):
                p = Vector((.20 * x, y, z))
                tip = p + Vector((.05 * x, .05, ln))
                t.put(b, vm.tube([p - Vector((0, 0, .04)), p.lerp(tip, .5), tip], .01, 6, [.040, .024, .003]), wb.INKED, head, color=t.flat("CDB88A"))


# ---------------------------------------------------------------- what he carries

def pane_grid(b, bone, m, wide, high, cols, rows, seed, lit="FFD27A", flat=True):
    """Windows on both sides of a cardboard front."""
    rng, on, off = random.Random(seed), [], []
    for q in (1, -1):
        for i in range(cols):
            for j in range(rows):
                x, z = (i - (cols - 1) / 2) * wide / cols, (j + .55) * high / rows
                (on if rng.random() < .55 else off).append(vm.moved(k.bar(wide / cols * .50, .006, high / rows * .52), tr(x, q * .015, z)))
    for parts, c in ((on, lit), (off, "5A4630")):
        if parts:
            t.put(b, vm.merge(*parts), wb.PLAIN, bone, m=m, color=t.flat(c), flat=True)


def skyline(b):
    """A cardboard skyline on a strap frame, a cardboard-tube water tower in the
    middle: that is the tank he drinks from."""
    bone, chest = b.bone("_skyline"), b.bone("_chest")
    base = tr(0, .36, 1.30)
    rnd = random.Random(2)
    t.put(b, t.lump(.98, .12, .075, .012), wb.INKED, bone, m=base @ tr(0, 0, .06), color=t.flat(CARD2))
    for row, (y, towers) in enumerate(((.055, ((-.40, .17, .30), (-.225, .15, .46), (.215, .16, .38), (.405, .18, .27))), (-.045, ((-.47, .13, .20), (-.31, .16, .24), (.31, .15, .22), (.475, .13, .17))))):
        for i, (x, wide, high) in enumerate(towers):
            m = base @ tr(x, y, .08) @ rot(y=rnd.uniform(-5, 5)) @ rot(x=rnd.uniform(-4, 4))
            top = [(-wide / 2, 0), (wide / 2, 0), (wide / 2, high)]
            top += [(0, high + .06), (-wide / 2, high)] if (i + row) % 3 == 0 else [(wide * .1, high), (wide * .1, high + .05), (-wide * .2, high + .05), (-wide * .2, high), (-wide / 2, high)] if (i + row) % 3 == 1 else [(-wide / 2, high)]
            tone = (CARD, "D2AB74", "B98C54", "C9A06A")[(i + row * 2) % 4]
            t.put(b, vm.moved(k.plate(top, .024, .003), rot(x=90)), wb.INKED, bone, m=m, color=t.flat(tone), flat=True)
            pane_grid(b, bone, m, wide * .86, high * .92, 2 if wide < .16 else 3, max(2, int(high / .085)), i + row * 7)
            if row == 0:  # The team's light as a sign on the roof, read from above.
                for q in (-1, 1):
                    t.put(b, k.bar(.012, .012, .05), wb.PLAIN, bone, m=m @ tr(q * wide * .36, 0, high + .050), color=t.flat("2A2A30"))
                t.put(b, t.lump(wide * 1.02, .060, .040, .008), "team", bone, m=m @ tr(0, 0, high + .088), ao=False)
    # Strips of tape that hold it all up.
    for x, z, a in ((-.31, .14, 30), (.31, .13, -28), (-.13, .30, 75), (.13, .26, 100)):
        t.put(b, k.bar(.16, .035, .10), wb.PLAIN, bone, m=base @ tr(x, .01, z) @ rot(y=a) @ scl(1, 1.0, .35), color=t.flat(TAPE))
    m = base @ tr(0, .02, .10) @ rot(x=90)
    for a in (45, 135, 225, 315):
        c, s_ = math.cos(math.radians(a)), math.sin(math.radians(a))
        t.put(b, vm.tube([(c * .135, 0, s_ * .135), (c * .105, .14, s_ * .105)], .014, 5), wb.INKED, bone, m=m, color=t.flat(CARD2))
    t.put(b, vm.lathe([(.150, .13), (.152, .15), (.152, .36), (.146, .37)], 18), wb.INKED, bone, m=m, color=lambda co: rgb("E2C795") if .20 < co[1] < .31 else rgb("CFA870"))
    t.put(b, vm.band(.235, .275, .157, .157, 2, .012, 18), "var:_water_mat", bone, m=m, ao=False)
    t.put(b, vm.lathe([(.180, .365), (.176, .378), (.02, .50), (.001, .51)], 14), wb.INKED, bone, m=m, color=t.flat("A5703E"), flat=True)
    # The straw: bendy, striped, over his shoulder to his mouth.
    top = t.G.inverted() @ (t.G @ (m @ Vector((.12, .33, 0))))
    pts = smooth([Vector(top), Vector(top) + Vector((.09, -.02, .12)), Vector((.34, -.02, 1.90)), Vector((.42, -.26, 1.82)), Vector((.42, -.52, 1.62)), Vector((.34, -.72, 1.48)), Vector((.235, -.83, 1.43))], 3)

    def follow(co):
        f = vm.smoothstep(.0, -.55, t.FORWARD - co[2] / t.S)
        return {chest: 1 - f, b.bone("head"): f}
    t.put(b, vm.tube(pts, .024, 7), wb.INKED, follow, color=lambda co: rgb("F2E8D0") if int((co[0] + co[1] - co[2]) * 18) % 2 else rgb("E0902E"))


def gills(b, h, n):
    """The team's light in slits on his flanks and beside his throat."""
    lines = []
    for x in (1, -1):
        for i in range(n):
            y = .50 - .15 * i
            lines.append(([(0, y - .05 * j, .74 + .11 * j) for j in range(4)], [(x, 0, .10)] * 4, .026 - .003 * i))
        for i in range(2):
            lines.append(([(0, -.05, 1.24 - .13 * i - .03 * j) for j in range(4)], [(x * (.30 + .14 * j), -.80, 0) for j in range(4)], .021))
    for a, d, r in lines:
        p, nr = h.land(a, d)
        pts = smooth([Vector(q) + Vector(m) * .040 for q, m in zip(p, nr)], 2)
        m = len(pts) - 1
        thin = [math.sin(math.pi * (.10 + .80 * j / m)) ** .6 for j in range(m + 1)]
        t.put(b, vm.tube([q - Vector(nr[0]) * .018 for q in pts], .01, 4, [r * 1.9 * w for w in thin]), wb.INKED, h.weights, color=t.flat("15131A"))
        t.put(b, vm.tube([q + Vector(nr[0]) * .012 for q in pts], .01, 5, [r * w for w in thin]), "team", h.weights, ao=False)


def straps(b, h, form):
    """Webbing that holds the city on; from form 2 only what is left of it."""
    up = wb.Lifted(h, 0 if form == 1 else .045)
    t.belt(b, up, (0, -.03, 1.13), (0, -.75, .66), h.weights, .105 if form == 1 else .085)
    if form == 1:
        t.belt(b, up, (0, .60, .68), (0, -.90, .42), h.body, .105)
        for x, name in ((1, "_pack_l"), (-1, "_pack_r")):
            p = b.bone(name)
            at = tr(.605 * x, .56, .80) @ rot(y=8 * x)
            t.put(b, t.lump(.155, .31, .27, .006), wb.INKED, p, m=at, color=t.flat(CARD), flat=True)
            t.put(b, t.lump(.165, .055, .285, .004), wb.PLAIN, p, m=at, color=t.flat(TAPE))
            t.put(b, t.lump(.022, .24, .050, .006), "team", p, m=at @ tr(.082 * x, 0, -.045), ao=False)
            for q in (-1, 1):
                t.put(b, t.lump(.10, .13, .012, .002), wb.INKED, p, m=at @ tr(.05 * x, .085 * q, .150) @ rot(x=28 * q), color=t.flat("D2AB74"), flat=True)
    wb.lights(b, up)


def power_line(b, h):
    """The top of a pole over his left shoulder, its wires round him."""
    chest = b.bone("_chest")
    m = tr(.36, -.02, 1.50) @ rot(z=-16) @ rot(y=62) @ rot(x=14)
    wood = "7A5A3C"
    t.put(b, vm.moved(vm.cylinder(.040, .048, .98, 8), rot(x=90) @ tr(0, -.49, 0)), wb.INKED, chest, m=m, color=t.flat(wood))
    ends = []
    for z, half in ((.34, .26), (.16, .20)):
        t.put(b, t.lump(half * 2, .060, .050, .006), wb.INKED, chest, m=m @ tr(0, -.03, z), color=t.flat("8C6A46"), flat=True)
        for q in (-1, 1):
            c = m @ tr(q * half * .82, -.03, z + .03)
            t.put(b, vm.moved(vm.lathe([(.030, 0), (.034, .02), (.020, .035), (.030, .05), (.012, .075)], 8), rot(x=90)), wb.INKED, chest, m=c, color=t.flat("DCE4E0"))
            t.put(b, vm.ellipsoid(.026, .026, .026, 8, 5), "team", chest, m=c @ tr(0, 0, .085), ao=False)
            ends.append(c @ Vector((0, 0, .055)))
    # Splintered foot, and wires hanging down his back and across his front.
    for i in range(5):
        a = math.radians(72 * i)
        t.put(b, vm.tube([(math.cos(a) * .028, math.sin(a) * .028, -.45), (math.cos(a) * .026, math.sin(a) * .026, -.58 - .03 * (i % 3))], .012, 4, [.018, .002]), wb.PLAIN, chest, m=m, color=t.flat("D9B380"))
    for a, mid, e in ((ends[0], (.20, .40, 1.62), (-.30, .46, 1.36)), (ends[1], (.66, .30, 1.10), (.62, .42, .72)), (ends[2], (.10, -.30, 1.70), (-.34, -.06, 1.56)), (ends[3], (.62, .10, .98), (.66, -.06, .66))):
        t.put(b, vm.tube(smooth([Vector(a), Vector(mid), Vector(e)], 5), .010, 5), wb.PLAIN, h.weights, color=t.flat("16161A"))


def copter(b, i):
    """A search helicopter as long as his hand, its beam on him."""
    node, spin = "_copters[%d]" % i, "_rotors[%d]" % i
    body, top = b.bone(node), b.bone(spin)
    tone = ("E8E2D2", "3E4450")[i]
    add = lambda bm, c, m=None, **kw: b.add(bm, wb.INKED, body, at=node, local=m, color=t.flat(c), **kw)
    add(vm.ellipsoid(.040, .042, .070, 10, 7), tone)
    b.add(vm.ellipsoid(.034, .032, .040, 9, 6), wb.PLAIN, body, at=node, local=tr(0, .004, .042), color=t.flat("16202A"))
    add(vm.tube([(0, .010, -.05), (0, .020, -.17)], .012, 6, [.017, .008]), tone)
    add(k.bar(.006, .055, .030), "E0902E", tr(0, .038, -.168))
    for q in (-1, 1):
        b.add(vm.tube([(q * .034, -.058, .055), (q * .034, -.058, -.050)], .005, 4), wb.PLAIN, body, at=node, color=t.flat("2A2A30"))
        b.add(vm.tube([(q * .024, -.03, .01), (q * .034, -.058, .01)], .004, 4), wb.PLAIN, body, at=node, color=t.flat("2A2A30"))
    b.add(vm.ellipsoid(.011, .011, .011, 7, 5), "team", body, at=node, local=tr(0, .024, -.172), ao=False)
    b.add(vm.cylinder(.006, .006, .024, 6), wb.PLAIN, top, at=spin, local=tr(0, -.022, 0), color=t.flat("2A2A30"))
    for a in (0, 90):
        b.add(k.bar(.250, .004, .014), wb.PLAIN, top, at=spin, local=rot(y=a), color=t.flat("50545C"))
    # The lamp under its nose and the first bit of its beam, turned to him.
    side = 1 if i == 0 else -1
    lamp = tr(0, -.045, .030) @ rot(y=90 * side) @ rot(x=30)
    b.add(vm.ellipsoid(.017, .017, .017, 8, 5), "glow:FFF0C0", body, at=node, local=lamp, ao=False)
    cone = vm.lathe([(.014, 0), (.075, .30)], 12, False, False)
    b.add(cone, "ghost:FFF0C0", body, at=node, local=lamp @ rot(x=90), ao=False)


# ---------------------------------------------------------------- shut

def balls(s, form):
    tones = TONES[form]
    dark, light = rgb(tones["DEEP"]), rgb(tones["LIGHT"])
    for node, r in (("_ball", .565), ("_husk", .47)):
        dry = node == "_husk"
        if form == 1:
            # A bundle of rubber with the zipper round it.
            f = lambda p: k.ell(p, (0, 0, 0), (r * .95, r, r)) - .022 * np.sin(np.arctan2(p[:, 2], p[:, 1]) * 7 + 1.4 * np.sin(p[:, 0] * 9)) * np.clip(1.2 - np.abs(p[:, 0]) * 1.4, .1, 1)
            a, c = (rgb("5E5345"), rgb("8E816B")) if not dry else (rgb("6A6254"), rgb("B0A48A"))
            wb.on_ball(s, node, t.skin(f, (-.66,) * 3, (.66,) * 3, .042, 1300 if not dry else 1000), wb.INKED,
                       lambda co, a=a, c=c, r=r: blend(a, c, (Vector(co).length / r - .93) * 9))
            n = 44
            teeth = [vm.moved(k.bar(.026, .020, .014), rot(x=360 * i / n) @ tr(.007 if i % 2 else -.007, 0, r + .026)) for i in range(n)]
            wb.on_ball(s, node, vm.merge(*teeth), "rgb:D8B860+metal", None, flat=True)
            for q in (-1, 1):
                wb.on_ball(s, node, vm.moved(vm.torus(r + .016, .013, 32, 4), rot(z=90)), wb.PLAIN, t.flat("3A342C"), tr(q * .028, 0, 0))
        else:
            if form == 3 and not dry:  # light leaks out between the scales
                wb.on_ball(s, node, vm.ellipsoid(r * .945, r, r, 14, 9), "var:_seam_mat", None, ao=False)
            else:
                wb.on_ball(s, node, vm.ellipsoid(r * .92, r * .98, r * .98, 14, 9), wb.PLAIN, lambda co, d=dark: d)
            lt = blend(light, rgb("B0A48A"), .55) if dry else tuple(min(c * 1.15, 1) for c in light)
            bm, paint = wb.globe(r, .94, 6, 9, dark, lt, 5, lift=.34)
            wb.on_ball(s, node, bm, wb.INKED, paint)
            # The plates lie flat round the middle, a ridge that rolls.
            n = 10
            for i in range(n):
                m = rot(x=360 * i / n) @ tr(0, 0, r - .015) @ rot(x=38) @ rot(x=90)
                bm = plate(.24, .19, i, 3, .04)
                if form == 3 and not dry:
                    wb.on_ball(s, node, bm, "var:_plate_mats[%d]" % (i % 6), None, m, flat=True, ao=False)
                else:
                    wb.on_ball(s, node, bm, wb.INKED, t.flat("D9C79A" if form == 2 else "5A4A3A"), m, flat=True)
        wb.team_hubs(s, node, r * .95 + .030)


def build(b, form=1):
    s = Skin(b, __file__, form)
    h = hide(b, form)
    tail(b, form, TONES[form])
    plates(b, form)
    claws(b, (1.0, 1.15, 1.2)[form - 1])
    straps(b, h, form)
    if form == 1:
        suit_face(b, h)
        zipper(b, h)
        skyline(b)
    else:
        real_face(b, h, form)
        scutes(b, h, form)
    if form > 1:
        gills(b, h, form)
    if form == 2:
        power_line(b, h)
    if form == 3:
        for i in range(2):
            copter(b, i)
    balls(s, form)
