"""Topiary (Orbit): Matriarch as a hedge that is trimmed every Tuesday.

Clipped leaves in muted sage from ears to ankles, each foot in a terracotta
pot, white roses along the ears and a garland on her brow. Her tusks are pale
birch, and an ally sits on a garden bench between two watering cans."""

import math
import random

import bmesh
import numpy as np
import vm
from skinkit import Skin
from skins import _elephant as e
from skins._elephant import INKED, PLAIN, S, m
from skins._sea_life import Paint, blend, rgb
from vm import Vector, lerp, rot, tr
from voyagers import o6kit as k

DARK, SAGE, LIGHT, POT, BIRCH, BENCH = "3E4E34", "6F8658", "A9BD8A", "B9714A", "EFE8DA", "F4EFE2"
ROSE = ("FFFFFF", "F6E9D6", "E9CFC0")


def bush(p, tone):
    """The dark inside of the hedge, seen between the leaves."""
    c = blend(rgb(DARK), rgb(SAGE), .40 + 1.0 * e.fan_noise(p, 3))
    return tuple(min(max(x * tone, 0), 1) for x in c)


def leaves(spots, size, seed=1):
    """Leaf cards: spots are (game point, game normal). Each is a bent diamond
    lying nearly flat, its tip lifted."""
    rng = random.Random(seed)
    bm, paint = bmesh.new(), Paint()
    for p, n in spots:
        n = Vector(n).normalized()
        a = n.orthogonal().normalized()
        d = (vm.Matrix.Rotation(rng.uniform(0, 2 * math.pi), 3, n) @ a + Vector((0, -.35, 0))).normalized()
        d = (d - n * d.dot(n)).normalized()
        side = n.cross(d)
        ln, w = size * rng.uniform(.8, 1.25), size * rng.uniform(.38, .50)
        base = Vector(p) + n * .001
        t = rng.random()
        c = blend(blend(rgb(SAGE), rgb(LIGHT), t), rgb("7F8F4E"), .5 * (rng.random() < .16))
        root = paint.vert(bm, base - d * ln * .4, tuple(x * .70 for x in c))
        l = paint.vert(bm, base + side * w + n * size * .20, tuple(x * .92 for x in c))
        r = paint.vert(bm, base - side * w + n * size * .20, c)
        tip = paint.vert(bm, base + d * ln * .6 + n * size * rng.uniform(.30, .55), blend(c, rgb("DCE4B4"), .35))
        for f in ((root, l, tip), (root, tip, r)):
            q = bm.faces.new(f)
            q.normal_update()
            if q.normal.dot(n) < 0:
                q.normal_flip()
    return bm, paint


def scatter(bm, count, seed=1, skip=None):
    """Even random points on a mesh: [(point, normal)]."""
    rng = random.Random(seed)
    faces = [f for f in bm.faces]
    area = np.cumsum([f.calc_area() for f in faces])
    out = []
    for i in range(count):
        f = faces[min(int(np.searchsorted(area, (i + rng.random()) / count * area[-1])), len(faces) - 1)]
        v = [q.co for q in f.verts][:3]
        a, c = rng.random(), rng.random()
        if a + c > 1:
            a, c = 1 - a, 1 - c
        p = v[0] + (v[1] - v[0]) * a + (v[2] - v[0]) * c
        n = f.normal if f.normal.length > .5 else Vector((0, 1, 0))
        if skip is None or not skip(p):
            out.append((p.copy(), n.copy()))
    return out


def rose(b, bone, p, n, r, tone=0, bud=False):
    """A rose: a tight heart and two rounds of petals, p and n in game space."""
    n = Vector(n).normalized()
    place = tr(*p) @ n.to_track_quat("Y", "X").to_matrix().to_4x4()
    tones = (ROSE, ("F8D9C8", "EDB8A4", "DB9A8A"), ("F6E3A8", "ECCB74", "D9AE58"))[tone]
    bm, paint = bmesh.new(), Paint()
    for ring, (count, far, high, size, c) in enumerate(((5, .62, .10, .62, 2), (4, .34, .30, .52, 1), (1, .0, .42, .34, 0))):
        if bud and ring == 0:
            continue
        for i in range(count):
            a = 2 * math.pi * (i + .5 * ring) / count
            o = Vector((math.cos(a), 0, math.sin(a)))
            t_ = Vector((-math.sin(a), 0, math.cos(a)))
            up = Vector((0, 1, 0))
            c0 = o * far * r + up * high * r
            if count == 1:
                pts = [c0 + (Vector((math.cos(q), 0, math.sin(q))) * size * r) for q in (2 * math.pi * j / 5 for j in range(5))]
                vs = [paint.vert(bm, q - up * .2 * r, rgb(tones[1])) for q in pts]
                top = paint.vert(bm, c0 + up * .32 * r, rgb(tones[0]))
                for j in range(5):
                    bm.faces.new((vs[j], top, vs[(j + 1) % 5]))
                continue
            lift = .30 if ring == 0 else .55
            root = paint.vert(bm, c0 - o * size * r * .55 - up * .08 * r, rgb(tones[2]))
            l = paint.vert(bm, c0 + t_ * size * r * .72 + up * lift * r * .5, rgb(tones[1]))
            q = paint.vert(bm, c0 - t_ * size * r * .72 + up * lift * r * .5, rgb(tones[1]))
            tip = paint.vert(bm, c0 + o * size * r * .62 + up * lift * r, rgb(tones[0]))
            low = paint.vert(bm, c0 + o * size * r * .30 - up * .10 * r, rgb(tones[2]))
            for f in ((root, tip, l), (root, q, tip), (low, l, tip), (low, tip, q)):
                g = bm.faces.new(f)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    b.add(vm.moved(bm, place), PLAIN, bone, color=lambda co, inv=place.inverted(): paint(inv @ Vector(co)))


# ---------------------------------------------------------------- her body

def hedge(b, h):
    skin = h.hide(2600, bush)
    h.drop(skin[1:])  # pots, not toes
    bm = skin[0]["bm"]
    bm.normal_update()
    pots = lambda p: p.y < .20 or (abs(p.x) < .47 * S and abs(p.z - m.at((0, .34, 0)).z) < .42 * S and p.y > 1.55)
    lf, paint = leaves(scatter(bm, 3240, 3, pots), .052, 5)
    b.add(lf, PLAIN, h.wear, color=paint)


def trunk(b, h):
    pieces = h.part(m.trunk, h.nose, h.head)
    e.thinner(pieces[:1], .55)
    h.repaint(pieces[:1], lambda p, tone: bush(p, 1))
    bm = pieces[0]["bm"]
    bm.normal_update()
    lf, paint = leaves(scatter(bm, 620, 8), .042, 9)
    b.add(lf, PLAIN, pieces[0]["weights"], color=paint)
    pieces[1]["color"] = m.flat("5E7348")
    pieces[-1]["color"] = m.flat(LIGHT)


def pots(b, h):
    """Each foot stands in its own terracotta pot."""
    for i, (x, y) in enumerate(((.32, -.445), (-.32, -.445), (.32, .795), (-.32, .795))):
        prof = [(.150, .0), (.166, .012), (.186, .128), (.202, .130), (.206, .196), (.190, .200), (.184, .176)]
        tone = lambda co: blend(rgb("8E5236"), rgb(POT), .35 + co[1] * 4 + .3 * math.sin(co[0] * 31 + co[2] * 17))
        b.add(vm.moved(vm.lathe([(r * S * 1.06, z * S) for r, z in prof], 16, True, False), tr(*m.at((x, y, .0)))), INKED, h.bones["foot%d" % i], color=lambda co, c=m.at((x, y, 0)): tone(Vector(co) - c))


def ear(b, side, weights, inner, tip):
    """A clipped screen of leaves with white roses along its edge."""
    pt = lambda u, v: m.ear_point(side, u * (.95 if round(v * 50) % 3 else 1.0), v)
    bm = m.sheet(pt, 6, 26, .060)
    b.add(bm, INKED, weights, color=lambda co: bush(e.back(co), .95))
    bm = bm.copy()
    bmesh.ops.triangulate(bm, faces=bm.faces)
    bm.normal_update()
    lf, paint = leaves(scatter(bm, 760, 11 + side), .054, 12 + side)
    b.add(lf, PLAIN, weights, color=paint)
    n = 10
    for i in range(n):
        v = .09 + .82 * i / (n - 1)
        for q in (-1,) if i % 2 else (-1, 1):  # some face forward, some back
            p = m.at(pt(.90 if i % 2 else .95, v) + Vector((0, .032 * q, 0)))
            r = .060 if i % 2 else .072
            # Rigid on the half of the ear it grows on.
            rose(b, tip if abs(p.x) > m.at((.74, 0, 0)).x else inner, p, (0, .12, -q), r, 0)


def garland(b, h):
    """Flowers and ivy over her brow, in three colors."""
    rng = random.Random(2)
    for row, (tilt, half, n) in enumerate(((.52, .98, 7), (.30, .80, 6))):
        for i in range(n):
            a = -half + 2 * half * i / (n - 1)
            (p,), (nn,) = h.land([(0, -1.02, 2.12)], [(math.sin(a), -math.cos(a) * .75, tilt + .26)], .1)
            out = m.at(Vector(nn)) - m.at((0, 0, 0))
            rose(b, h.head, m.at(p), out, .066 if (i + row) % 3 == 0 else .050, (i + row * 2) % 3)
            for _ in range(2):
                q = m.at(p) + Vector((rng.uniform(-.04, .04), rng.uniform(-.05, .02), 0))
                lf, paint = leaves([(q, out)], .085, rng.randint(1, 999))
                b.add(lf, PLAIN, h.head, color=paint)


def tusks(b, head):
    whole = [(.17, -1.30, 1.86), (.24, -1.52, 1.68), (.31, -1.82, 1.60), (.33, -2.12, 1.68), (.27, -2.36, 1.90), (.20, -2.44, 2.08)]
    short = [(-.17, -1.30, 1.86), (-.24, -1.52, 1.68), (-.31, -1.80, 1.60), (-.325, -1.96, 1.62)]
    rng = random.Random(6)
    for pts, radii in ((whole, (.078, .082, .072, .058, .040, .014)), (short, (.078, .082, .074, .062))):
        b.add(m.tube(pts, radii, 12, 8), INKED, head, color=lambda co: blend(rgb(BIRCH), rgb("CFC3AE"), .5 + 2 * e.fan_noise(co, 14)))
        line = m.spline(pts, 40)
        marks = []
        for i in range(5, 38, 2):  # the dark dashes of birch bark
            r = float(np.interp(i / 40, np.linspace(0, 1, len(radii)), radii))
            d = (line[i + 1] - line[i - 1]).normalized()
            x = d.orthogonal().normalized()
            y = d.cross(x)
            a0, wide = rng.uniform(0, 6.3), rng.uniform(.5, 1.0)
            marks.append(vm.tube([m.at(line[i] + (x * math.cos(a0 + wide * j / 3) + y * math.sin(a0 + wide * j / 3)) * r * .985) for j in range(4)], .006, 3, [.003, .008, .008, .003]))
        b.add(vm.merge(*marks), PLAIN, head, color=m.flat("4E443C"))
    d = Vector(short[-1]) - Vector(short[-2])
    cut = vm.lathe([(.062 * S, -.01), (.060 * S, .006), (.040 * S, .009), (.001, .010)], 12)
    b.add(vm.moved(cut, m.aim(short[-1], d)), INKED, head, color=lambda co: rgb("E7CE9C"))
    b.add(vm.moved(vm.torus(.030 * S, .004, 12, 4), m.aim(Vector(short[-1]) + d.normalized() * .012, d)), PLAIN, head, color=m.flat("B08A58"))
    # A new shoot grows from the short one.
    q = m.at(short[-1])
    b.add(vm.tube([q + Vector((0, .02, 0)), q + Vector((-.01, .065, .03)), q + Vector((.0, .10, .035))], .007, 5), PLAIN, head, color=m.flat("7E9455"))
    lf, paint = leaves([(q + Vector((-.01, .070, .03)), (-.6, .5, .6)), (q + Vector((0, .10, .035)), (.4, .7, .6)), (q + Vector((.01, .09, .04)), (.7, .4, .2))], .070, 4)
    b.add(lf, INKED, head, color=paint)


# ---------------------------------------------------------------- the bench

def bench(b, h):
    on, z = b.bone("_seat"), e.SEAT.z
    white, iron = m.flat(BENCH), m.flat("55604E")
    for i in range(6):  # the slats of the seat
        y = .04 + .118 * i
        b.add(m.block((.84, .096, .036), (0, y, z + .055 + .006 * abs(i - 2.5))), INKED, on, color=white)
    for i in range(4):  # and of the back
        b.add(m.block((.84, .030, .070), (0, .745 + .022 * i, z + .16 + .098 * i)), INKED, on, color=white)
    for s in (1, -1):
        x = .42 * s
        frame = [(x, -.04, z - .02), (x, -.05, z + .06), (x, .34, z + .035), (x, .70, z + .05), (x, .765, z + .28), (x, .84, z + .52)]
        b.add(m.tube(frame, (.024, .024, .024), 14, 6), INKED, on, color=iron)
        arm = [(x, .78, z + .30), (x, .50, z + .31), (x, .16, z + .30), (x, -.04, z + .29), (x, -.12, z + .22), (x, -.06, z + .165), (x, .0, z + .21)]
        b.add(m.tube(arm, (.020, .024, .018), 16, 6), INKED, on, color=iron)
        b.add(m.tube([(x, .05, z + .05), (x, .10, z + .18), (x, .02, z + .30)], (.016, .016, .016), 5, 5), INKED, on, color=iron)
        for y in (.02, .66):  # its feet stand in the hedge
            b.add(m.tube([(x * .95, y, z + .03), (x * .95, y, z - .13)], (.024, .028), 2, 6), INKED, on, color=iron)
        # A watering can for a lamp: the team's light fills it.
        lamp = b.bone("_lamp_l" if s > 0 else "_lamp_r")
        c = m.at((.50 * s, -.02, z + .10))
        put = lambda bm, role, color=None, **kw: b.add(vm.moved(bm, tr(*c)), role, lamp, color=color, **kw)
        zinc = m.flat("AEB8B0")
        put(vm.lathe([(.001, -.012), (.050, -.010), (.054, .006), (.054, .022)], 12, True, False), INKED, zinc)
        put(vm.band(.020, .062, .0525, .0525, 1, .008, 12), "team", ao=False)
        put(vm.lathe([(.054, .060), (.055, .078), (.044, .092), (.030, .094)], 12, False, False), INKED, zinc)
        put(vm.tube([Vector((.045 * s, .008, 0)), Vector((.085 * s, .045, .0)), Vector((.115 * s, .088, .0))], .01, 6, [.015, .011, .009]), INKED, zinc)
        put(vm.moved(vm.lathe([(.008, 0), (.022, .016), (.020, .021), (.001, .022)], 9), tr(.112 * s, .084, 0) @ rot(z=-38 * s)), INKED, zinc)
        put(vm.tube([Vector((-.048 * s, .072, 0)), Vector((-.090 * s, .066, 0)), Vector((-.088 * s, .020, 0)), Vector((-.050 * s, .004, 0))], .007, 5), INKED, zinc)
        b.add(m.tube([(x, -.02, z + .055), (.50 * s, -.02, z + .068)], (.016, .016), 2, 5), INKED, on, color=iron)
    # A cushion with a rose print.
    bm = vm.rbox(.60 * S, .085 * S, .56 * S, .35, 2)
    b.add(vm.moved(bm, tr(*m.at((0, .32, z + .105)))), INKED, on, color=m.flat("E8C4B0"))


def vines(b, h):
    """Two ropes of ivy hold the bench on. Terracotta lanterns carry the
    team's light on them."""
    for y in (-.03, .70):
        h.girth(y, .050, .040, "7A5C3A")
        rays = [h.flank(y + .030 * math.sin(i * 2.2), -128 + 256 * i / 33) for i in range(34)]
        p, n = h.land([r[0] for r in rays], [r[1] for r in rays])
        o = m.at((0, 0, 0))
        lf, paint = leaves([(m.at(Vector(q) + Vector(nn) * .035), m.at(Vector(nn)) - o) for q, nn in zip(p, n)], .098, int(y * 10) + 7)
        b.add(lf, INKED, h.body, color=paint)
    e.studs(b, h, POT, degs=(82, 106), r=.044)
    e.anklets(b, h, "7A5C3A", z=.50, r=.030)
    for y, deg in ((.34, 74), (.34, -74), (.30, 102), (.36, -102), (1.0, 40), (1.02, -36)):  # a few roses on her sides
        (p,), (n,) = h.land(*[[q] for q in h.flank(y, deg)])
        w = max(h.wear(m.at(p)).items(), key=lambda q: q[1])[0]
        rose(b, w, m.at(Vector(p) + Vector(n) * .015), m.at(Vector(n)) - m.at((0, 0, 0)), .072)


def tail(b, h):
    pieces = h.part(m.tail, b.bone("_tail[0]"), b.bone("_tail[1]"))
    pieces[0]["color"] = m.flat("7A5C3A")
    h.drop(pieces[1:])
    rng = random.Random(3)
    c = m.at((.06, 1.31, .90))
    ball = vm.ellipsoid(.062, .105, .062, 10, 7)
    b.add(vm.moved(ball, tr(*c)), INKED, b.bone("_tail[1]"), color=m.flat("4E6040"))
    spots = []
    for _ in range(80):
        d = Vector((rng.gauss(0, 1), rng.gauss(0, 1), rng.gauss(0, 1))).normalized()
        spots.append((c + Vector((d.x * .064, d.y * .107, d.z * .064)), d))
    lf, paint = leaves(spots, .046, 6)
    b.add(lf, PLAIN, b.bone("_tail[1]"), color=paint)


def build(b):
    Skin(b, __file__)
    e.colors(DARK="55683F", NAIL=POT, STRAP="7A5C3A", BRASS=POT, TUFT="4E6040")
    h = e.Herd(b)
    hedge(b, h)
    pots(b, h)
    eyes = h.part(m.face, h.head)
    h.drop(eyes[6:])
    tusks(b, h.head)
    trunk(b, h)
    h.ears(lambda *a: ear(b, *a))
    garland(b, h)
    vines(b, h)
    bench(b, h)
    e.thinner(h.part(m.collar, h.body, h.neck)[:2], .6)
    tail(b, h)
