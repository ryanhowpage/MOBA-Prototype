"""Patchwork (Dock): Matriarch as somebody's old stuffed elephant.

Sewn from quilt squares in cream, plum and mustard with big stitches along
every seam, button eyes, felt tusks (one was mended and is still short),
floppy printed ears and a pillow for an ally to sit on."""

import math
import random

import bmesh
import numpy as np
import vm
from skinkit import Skin
from skins import _elephant as e
from skins._elephant import INKED, PLAIN, S, m
from skins._sea_life import blend, rgb
from vm import Vector, lerp, rot, tr
from voyagers import o6kit as k

CLOTHS = ("F3E7CD", "77406C", "DFA63C", "FFF6E4", "93588A", "EDC478")
CREAM, PLUM, MUSTARD, THREAD, FELT = "F3E7CD", "77406C", "DFA63C", "FFFBEF", "F4ECDD"
YS = [-1.36, -1.00, -.62, -.24, .14, .52, .90, 1.22]  # where the seams run, back to front ...
ZS = [.30, .66, 1.02, 1.36, 1.70, 2.04, 2.36]  # ... and up


def cell(p):
    i = sum(p.y > y for y in YS)
    j = sum(p.z > z for z in ZS)
    return i, j, p.x > 0


def cloth_of(i, j, left):
    return (i * 2 + j * 3 + (1 if left else 0) + (i * j) % 3) % 6


def quilt(b, h):
    """The hide cut along a grid of seams. Each square puffs up between them."""
    skin = h.hide(2150)
    for q in skin[1:]:
        q["color"] = m.flat(PLUM)
    e.thinner(skin[1:], .5)
    whole = skin[0]
    bm = whole["bm"].copy()
    h.drop(skin[:1])
    cut = lambda co, no: bmesh.ops.bisect_plane(bm, geom=list(bm.verts) + list(bm.edges) + list(bm.faces), dist=.012, plane_co=co, plane_no=no)
    for y in YS:
        cut(m.at((0, y, 0)), (0, 0, 1))
    for z in ZS:
        cut(m.at((0, 0, z)), (0, 1, 0))
    cut((0, 0, 0), (1, 0, 0))
    bmesh.ops.triangulate(bm, faces=bm.faces)
    bm.normal_update()

    def seam(p):
        return min([abs(p.y - y) for y in YS] + [abs(p.z - z) for z in ZS] + [abs(p.x)])
    moves = {v: v.normal * (-.017 * math.exp(-(seam(e.back(v.co)) / .040) ** 2) + .008) for v in bm.verts}
    edges = [(ed.verts[0].co.copy(), ed.verts[1].co.copy(), (ed.verts[0].normal + ed.verts[1].normal).normalized()) for ed in bm.edges
             if all(seam(e.back(v.co)) < .006 for v in ed.verts) and seam(e.back((ed.verts[0].co + ed.verts[1].co) / 2)) < .006]
    for v, d in moves.items():
        v.co += d
    by = {}
    for f in bm.faces:
        by.setdefault(cloth_of(*cell(e.back(f.calc_center_median()))), []).append(f.index)
    for c, faces in by.items():
        part = bm.copy()
        part.faces.ensure_lookup_table()
        keep = set(faces)
        bmesh.ops.delete(part, geom=[f for f in part.faces if f.index not in keep], context="FACES")
        lt = rgb(CLOTHS[c])
        b.add(part, INKED, h.wear, color=lambda co, lt=lt: tuple(q * lerp(.66, 1.0, min(seam(e.back(co)) / .035, 1)) for q in lt))
    # Big stitches over the seams.
    stitches, left = [], .05
    for a, c, n in edges:
        d = c - a
        ln = d.length
        if ln < 1e-4:
            continue
        across = n.cross(d / ln)
        while left < ln:
            p = a + d * (left / ln) - n * .002
            w = .037
            stitches.append(vm.tube([p - across * w - n * .004, p + n * .009, p + across * w - n * .004], .0080, 3))
            left += .126
        left -= ln
    b.add(vm.merge(*stitches), PLAIN, h.wear, color=m.flat(THREAD))
    return len(stitches)


def patches(b, h):
    """A few things sewn on: hearts, a star, dots on some squares."""
    heart = [(0, -.075), (.045, -.035), (.075, .012), (.066, .050), (.035, .062), (0, .036), (-.035, .062), (-.066, .050), (-.075, .012), (-.045, -.035)]
    star = [((.085 if i % 2 == 0 else .040) * math.sin(math.pi * i / 5), (.085 if i % 2 == 0 else .040) * math.cos(math.pi * i / 5)) for i in range(10)][::-1]
    for y, deg, shape, tone, size in ((.72, 74, heart, "C8687C", 1.3), (-.42, -78, star, "FFF6E4", 1.15), (.98, -64, heart, "FFF6E4", 1.1), (-.44, 66, star, "77406C", 1.0)):
        (p,), (n,) = h.land(*[[q] for q in h.flank(y, deg)])
        out = m.at(Vector(n)) - m.at((0, 0, 0))
        z = out.normalized()
        x = Vector((0, 1, 0)).cross(z).normalized()
        y_ = z.cross(x)
        at = m.at(Vector(p)) + z * .012
        mat = vm.Matrix(((x.x, y_.x, z.x, at.x), (x.y, y_.y, z.y, at.y), (x.z, y_.z, z.z, at.z), (0, 0, 0, 1))) @ rot(z=12)
        b.add(vm.moved(vm.slab([(a * size, c * size) for a, c in shape], .030, .006, 1), mat), INKED, h.fixed(p), color=m.flat(tone))
    rng = random.Random(4)
    dots = {}
    rays = [h.flank(rng.uniform(-.5, 1.1), rng.uniform(-112, 112)) for _ in range(150)]
    pts, nrm = h.land([r[0] for r in rays], [r[1] for r in rays])
    taken = []
    for p, n in zip(pts, nrm):
        c = cloth_of(*cell(Vector(p)))
        near = min([abs(p[1] - y) for y in YS] + [abs(p[2] - z) for z in ZS])
        if c not in (1, 5) or near < .05 or any((Vector(p) - q).length < .10 for q in taken):
            continue
        taken.append(Vector(p))
        h.set(p, n, vm.moved(vm.ellipsoid(.020, .005, .020, 7, 2), tr(0, .008, 0)), "FFF6E4" if c == 1 else "77406C", PLAIN)


def ear_at(side, u, v):
    """The default ear without its tears, a little rounder and softer."""
    j = v * 50
    i = min(int(j), 49)
    ox, oy = (lerp(m.EDGE[i][n], m.EDGE[i + 1][n], j - i) for n in (0, 1))
    f = .955
    qx, qy = lerp(0, ox * f, u), lerp(.32 - .64 * v, oy * f, u)
    w = .055 * math.sin(v * 9 + u * 2) * u ** 2 + .10 * math.sin(u * 2.6) - .05 * math.cos((v - .5) * 5) * u
    droop = .05 * u ** 2
    return Vector((side * (.30 + qx * .93), -.92 + qx * .34 - w, 2.16 + qy * .98 - droop))


def ear(b, side, weights, inner, tip):
    """Printed cotton on the front, plum behind, sewn round the rim."""
    pt = lambda u, v: ear_at(side, u, v)
    b.add(m.sheet(pt, 6, 28, .085), INKED, weights, color=m.flat(PLUM))
    face = lambda u, v: pt(.10 + u * .76, .06 + v * .88) + Vector((0, -.042, 0))
    b.add(m.sheet(face, 5, 22, .024), PLAIN, weights, color=m.flat("F6DDB8"))
    # The print: sprigs of three petals, in rows.
    parts = {"DFA63C": [], "93588A": []}
    for i, u in enumerate((.34, .56, .78)):
        n = (4, 6, 8)[i]
        for j in range(n):
            v = (j + .5) / n
            p = m.at(face(u, v) + Vector((0, -.016, 0)))
            tone = ("DFA63C", "93588A")[(i + j) % 2]
            for q in range(3):
                a = 2 * math.pi * q / 3 + .4 * j
                parts[tone].append(vm.moved(vm.ellipsoid(.020, .013, .008, 6, 2), tr(p.x, p.y, p.z) @ rot(z=math.degrees(a)) @ tr(.021, 0, 0)))
    for tone, bits in parts.items():
        b.add(vm.merge(*bits), PLAIN, weights, color=m.flat(tone))
    stitch = []
    for j in range(19):
        v = .05 + .90 * j / 18
        for off, u in ((-.052, .905),):
            a, c = pt(u - .035, v), pt(u + .045, v)
            stitch.append(vm.tube([m.at(a + Vector((0, off + .008, 0))), m.at((a + c) / 2 + Vector((0, off - .004, 0))), m.at(c + Vector((0, off + .010, 0)))], .0080, 3))
    b.add(vm.merge(*stitch), PLAIN, weights, color=m.flat(THREAD))


def face(b, h):
    """Two buttons that do not match, sewn on with crossed thread."""
    for s, tone, r in ((1, "3A2A3E", .092), (-1, "8A4E2C", .084)):
        (p,), (n,) = h.land([(0, -1.10, 2.10)], [(.95 * s, -.50, .02)], .1)
        disc = vm.lathe([(r * .98, 0), (r * 1.02, .014), (r * .96, .028), (r * .74, .026), (r * .66, .016), (.001, .016)], 14, False, True)
        b.add(disc, INKED, h.head, local=m.aim(p, n) @ tr(0, .004, 0), color=m.flat(tone))
        for a in (45, -45):
            b.add(k.bar(r * .80, .010, .012), PLAIN, h.head, local=m.aim(p, n) @ rot(y=a) @ tr(0, .022, 0), color=m.flat(THREAD))
        # A brow and a smile in thread.
        q = Vector(p) + Vector((0, -.02, .13))
        b.add(m.tube([q + Vector((-.05 * s, -.045, -.01)), q + Vector((.0, -.01, .03)), q + Vector((.02 * s, .07, .01))], (.008, .012, .008), 4, 4), PLAIN, h.head, color=m.flat(PLUM))
    whole = [(.17, -1.30, 1.86), (.24, -1.52, 1.68), (.31, -1.82, 1.60), (.33, -2.12, 1.68), (.27, -2.34, 1.88), (.22, -2.40, 2.00)]
    short = [(-.17, -1.30, 1.86), (-.24, -1.52, 1.68), (-.31, -1.80, 1.60), (-.325, -1.94, 1.62)]
    for pts, radii in ((whole, (.082, .092, .086, .074, .056, .030)), (short, (.082, .092, .090, .066))):
        b.add(m.tube(pts, radii, 11, 9), INKED, h.head, color=m.flat(FELT))
        line = m.spline(pts, 30)
        bits = []
        for i in range(8, 29, 2):  # one seam runs along the outside of each
            r = float(np.interp(i / 30, np.linspace(0, 1, len(radii)), radii))
            d = (line[i] - line[i - 1]).normalized()
            out = Vector((1 if pts is whole else -1, 0, 0))
            out = (out - d * out.dot(d)).normalized()
            c = line[i] + out * r * .97
            up = d.cross(out)
            bits.append(vm.tube([m.at(c - up * .030 - out * .006), m.at(c + out * .010), m.at(c + up * .030 - out * .006)], .006, 3))
        b.add(vm.merge(*bits), PLAIN, h.head, color=m.flat(PLUM))
    # The short one was mended with a patch.
    b.add(vm.moved(vm.torus(.086 * S, .024 * S, 12, 5), m.aim((-.312, -1.80, 1.60), (-.02, -.16, .01))), INKED, h.head, color=m.flat(MUSTARD))


def trunk(b, h):
    """Rings of cloth, each with a stitched edge."""
    first = h.part(m.trunk, h.nose, h.head)
    line = [m.at(p) for p in m.spline(m.TRUNK, 64)]
    e.thinner(first[:1], .75)

    def paint(co):
        i = min(range(65), key=lambda j: (line[j] - co).length_squared)
        c = rgb((CREAM, PLUM, MUSTARD, "FFF6E4")[(i // 9) % 4])
        return tuple(q * (.72 if i % 9 == 0 else 1) for q in c)
    first[0]["color"] = paint
    first[1]["color"] = m.flat(PLUM)
    first[-1]["color"] = m.flat(CREAM)
    r = (.178, .160, .140, .120, .102, .088, .076, .068)
    bits = []
    for i in range(9, 60, 9):
        d = (line[i + 1] - line[i - 1]).normalized()
        x = d.orthogonal().normalized()
        y = d.cross(x)
        rr = float(lerp(r[int(i / 64 * 7)], r[min(int(i / 64 * 7) + 1, 7)], (i / 64 * 7) % 1)) * S
        n = max(6, int(rr * 2 * math.pi / .075))
        for j in range(n):
            a = 2 * math.pi * j / n
            o = x * math.cos(a) + y * math.sin(a)
            c = line[i] + o * rr * 1.0
            bits.append(vm.tube([c - d * .030 - o * .004, c + o * .010, c + d * .030 - o * .004], .006, 3))
    b.add(vm.merge(*bits), PLAIN, first[0]["weights"], color=m.flat(THREAD))


def pillow(b, h):
    """A big buttoned pillow tied on with ribbon; felt stars hold the lamps."""
    on = b.bone("_seat")
    z = e.SEAT.z
    bm = vm.rbox(.98 * S, .24 * S, .98 * S, .10, 2)
    bmesh.ops.subdivide_edges(bm, edges=[ed for ed in bm.edges if ed.calc_length() > .3], cuts=5, use_grid_fill=True)
    for v in bm.verts:
        x, y = v.co.x / (.49 * S), v.co.z / (.49 * S)
        puff = max(0.0, (1 - x * x) * (1 - y * y))
        v.co.y *= .35 + .95 * puff ** .5
        pull = 1 - .10 * (1 - abs(x)) * (abs(y) > .9) - .10 * (1 - abs(y)) * (abs(x) > .9)
        v.co.x *= pull
        v.co.z *= pull
        v.co.y -= .040 * math.exp(-((x * x + y * y) / .03)) * (1 if v.co.y > 0 else 0)
    b.add(bm, INKED, on, local=tr(*m.at((0, .34, z + .06))), color=lambda co: rgb("8A4E80") if abs(co[1]) < .02 else rgb("E9B24C"))
    b.add(vm.moved(vm.lathe([(.052, 0), (.054, .012), (.040, .022), (.001, .016)], 12), tr(*m.at((0, .34, z + .125)))), INKED, on, color=m.flat(PLUM))
    for sx in (1, -1):
        for sy in (1, -1):  # a tassel on each corner
            p = m.at((.47 * sx, .34 + .47 * sy, z + .055))
            out = Vector((sx, 0, -sy)).normalized()
            b.add(vm.moved(vm.ellipsoid(.030, .030, .030, 8, 5), tr(*p)), INKED, on, color=m.flat(PLUM))
            for a in (-26, 0, 26):
                d = vm.rot(y=a) @ out
                b.add(vm.tube([p, p + d * .055 + Vector((0, -.018, 0)), p + d * .085 + Vector((0, -.075, 0))], .01, 4, [.012, .017, .010]), PLAIN, on, color=m.flat(CREAM))
    for s, lamp in ((1, b.bone("_lamp_l")), (-1, b.bone("_lamp_r"))):
        star = [((.115 if i % 2 == 0 else .062) * math.sin(math.pi * i / 5) * S, (.115 if i % 2 == 0 else .062) * math.cos(math.pi * i / 5) * S) for i in range(10)][::-1]
        at = m.at((.47 * s, -.04, z + .13))
        b.add(m.tube([(.36 * s, .0, z + .03), (.43 * s, -.03, z + .05), (.47 * s, -.04, z + .06)], (.016, .016, .016), 3, 5), PLAIN, on, color=m.flat(CREAM))
        b.add(vm.moved(vm.slab(star, .050, .014, 1), tr(*at) @ rot(y=14 * s)), INKED, lamp, color=m.flat("FFE9B0"))
        for q in (1, -1):
            b.add(vm.moved(vm.ellipsoid(.034, .034, .016, 9, 5), tr(*at) @ rot(y=14 * s) @ tr(0, 0, .030 * q)), "team", lamp, ao=False)


def ribbons(b, h):
    for y in (-.03, .70):
        h.girth(y, .095, .026, "8A4E80")
        h.girth(y, .030, .040, "F6E3B8", PLAIN)
    # Team buttons on the ribbons, each with a sewn rim.
    e.studs(b, h, CREAM, degs=(84, 108), r=.044)
    e.anklets(b, h, "8A4E80", z=.50, r=.036)


def tail(b, h):
    h.part(m.tail, b.bone("_tail[0]"), b.bone("_tail[1]"))
    # A bow over the yarn.
    p = m.at((.05, 1.30, 1.06))
    for s in (1, -1):
        b.add(vm.moved(vm.ellipsoid(.050, .026, .018, 9, 5), tr(*(p + Vector((.045 * s, .006, -.012)))) @ rot(z=20 * s)), INKED, b.bone("_tail[1]"), color=m.flat(MUSTARD))
    b.add(vm.moved(vm.ellipsoid(.018, .020, .020, 7, 5), tr(*(p + Vector((0, 0, -.014))))), INKED, b.bone("_tail[1]"), color=m.flat(PLUM))


def bow(b, h):
    """A big ribbon bow between her ears."""
    (p,), (n,) = h.land([(0, -1.02, 2.2)], [(.0, .05, 1)], .1)
    at = m.at(p) + Vector((0, .02, 0))
    for s in (1, -1):
        for size, tilt in ((1.0, 16), (.8, -10)):
            loop = vm.ellipsoid(.115 * size, .062 * size, .034, 12, 7)
            b.add(vm.moved(loop, tr(*(at + Vector((.105 * s * size, .035, .012 if size < 1 else 0)))) @ rot(z=tilt * s)), INKED, h.head, color=m.flat(MUSTARD if size == 1 else "F0C878"))
    b.add(vm.moved(vm.ellipsoid(.036, .040, .042, 9, 6), tr(*(at + Vector((0, .025, .012))))), INKED, h.head, color=m.flat(PLUM))


def build(b):
    Skin(b, __file__)
    e.colors(DARK=PLUM, NAIL=PLUM, STRAP="8A4E80", BRASS=MUSTARD, TUFT=PLUM)
    h = e.Herd(b)
    quilt(b, h)
    patches(b, h)
    face(b, h)
    trunk(b, h)
    h.ears(lambda *a: ear(b, *a))
    bow(b, h)
    ribbons(b, h)
    pillow(b, h)
    e.thinner(h.part(m.collar, h.body, h.neck)[:2], .6)
    tail(b, h)
