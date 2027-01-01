"""Paper Plane (Dock): Flyby in lined notebook paper folded sharp, with pencil
doodles on it, the two halves of a paper plane for wings with a paper clip on
one, and her rings bent from a yellow pencil and a ruler.
"""

import math

import vm
from skinkit import Skin
from vm import Vector, lerp, rot, scl, tr
from voyagers import o6kit as k

PAPER, SHADE, DEEP = "FFFAEAb", "F3E7CCb", "DCCB9Eb"
LINE, MARGIN, LEAD = "8F84C4n", "E07A92n", "35303Cn"
YELLOW, WOOD, WOOD_D = "FFC62Eb", "F0D49A", "8A6236"


def leaf(pen, pts, color=PAPER, along=(1, 0, 0), gap=.034, thick=.007, start=None, margin=None):
    """One flat facet of lined paper: corners `pts` (convex, seen from its
    front turning left), ruled along `along` on both sides."""
    pts = [Vector(p) for p in pts]
    n = (pts[1] - pts[0]).cross(pts[2] - pts[0]).normalized()
    import bmesh
    bm = bmesh.new()
    top, low = ([bm.verts.new(p + n * h) for p in pts] for h in (thick / 2, -thick / 2))
    bm.faces.new(top)
    bm.faces.new(low[::-1])
    for i in range(len(pts)):
        j = (i + 1) % len(pts)
        bm.faces.new((top[i], low[i], low[j], top[j]))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    pen.add(bm, color, ao=False)
    d = Vector(along)
    d = (d - n * d.dot(n)).normalized()
    rows = [(d, gap, LINE, start)] + ([(n.cross(d), None, MARGIN, margin)] if margin is not None else [])
    for way, step, ink, at in rows:
        e = n.cross(way)
        vals = [p.dot(e) for p in pts]
        lo, hi = min(vals), max(vals)
        spots = [at] if step is None else [lo + step * (i + (.6 if at is None else at)) for i in range(int((hi - lo) / step) + 1)]
        for v in spots:
            hits = []
            for a, b, p, q in zip(vals, vals[1:] + vals[:1], pts, pts[1:] + pts[:1]):
                if (a - v) * (b - v) < 0:
                    hits.append(p.lerp(q, (v - a) / (b - a)))
            if len(hits) == 2 and (hits[0] - hits[1]).length > .03:
                a, b = hits
                w = e * .0027
                for s in (1, -1):
                    bm, h = bmesh.new(), n * s * (thick / 2 + .0016)
                    f = bm.faces.new([bm.verts.new(x) for x in (a + h - w, b + h - w, b + h + w, a + h + w)])
                    bm.normal_update()
                    if f.normal.dot(n * s) < 0:
                        bmesh.ops.reverse_faces(bm, faces=[f])
                    pen.add(bm, ink)
    return n


def doodle(pen, at, n, size, lines, turn=0.0):
    """Pencil lines on a facet: `lines` of (x, y) round `at`."""
    m = k.place(Vector(at) + Vector(n) * .0065, n) @ rot(z=turn)
    for line in lines:
        pen.add(vm.moved(vm.tube([Vector((x * size, y * size, 0)) for x, y in line], .0050, 4), m), LEAD)


def loop(r, n=12, x=0, y=0, a0=0, a1=360, sy=1.0):
    return [(x + r * math.cos(math.radians(lerp(a0, a1, i / n))), y + r * sy * math.sin(math.radians(lerp(a0, a1, i / n)))) for i in range(n + 1)]


STAR = [[(math.cos(math.radians(90 + 144 * i)), math.sin(math.radians(90 + 144 * i))) for i in range(6)]]
PLANET = [loop(.62, 14), loop(1.1, 16, sy=.34)]
ROCKET = [[(-.28, -.5), (-.30, .25), (0, .95), (.30, .25), (.28, -.5), (-.28, -.5)], loop(.13, 8, 0, .15), [(-.28, -.2), (-.62, -.7), (-.26, -.5)], [(.28, -.2), (.62, -.7), (.26, -.5)], [(-.1, -.6), (-.1, -1.0)], [(.1, -.6), (.1, -.9)]]
SMILE = [loop(.9, 16), loop(.5, 8, 0, 0, 205, 335), [(-.3, .15), (-.3, .4)], [(.3, .15), (.3, .4)]]
SPIRAL = [[(q * .9 * math.cos(q * 17), q * .9 * math.sin(q * 17)) for q in [i / 30 for i in range(2, 31)]]]
CLOUD = [[(-.9, -.3), (.9, -.3)], loop(.32, 6, -.62, -.02, 250, 80), loop(.46, 7, -.05, .16, 170, 20), loop(.34, 6, .60, -.0, 100, -70)]


def wings(s):
    """Half a paper plane on each wing, its nose up."""
    for i, x in ((0, -1), (1, 1)):
        p = s.on("_wings[%d]" % i)
        v = lambda a, b, c, x=x: Vector((a * x, b, c))
        nose, tip, mid, tail = v(.015, .345, .0), v(.690, .060, -.10), v(.270, -.310, -.045), v(.040, -.365, -.085)
        go = lambda *q, x=x: q if x > 0 else q[::-1]
        n = leaf(p, go(nose, mid, tip), PAPER, v(.675, -.285, -.10), .036, margin=None)
        leaf(p, go(nose, tail, mid), SHADE, v(.02, -.71, -.085), .036)
        # The keel, folded away behind, and the flap folded over the front edge.
        leaf(p, go(nose, v(.03, -.33, -.225), tail), DEEP, v(.02, -.71, -.085), .040)
        lift = n * .012
        leaf(p, go(nose + lift, v(.195, .010, -.030) + lift, v(.500, .140, -.072) + lift), SHADE, v(.48, -.205, -.07), .036)
        # The tip bent up.
        leaf(p, go(tip, v(.510, -.095, -.076), v(.735, .010, .045)), DEEP, v(1, 0, .2), .030)
        c = lambda a, b: (nose + (tip - nose) * a + (mid - nose) * b)
        if x > 0:
            doodle(p, c(.40, .56), n, .078, ROCKET, -18)
            doodle(p, c(.66, .26), n, .050, STAR, 12)
        else:
            doodle(p, c(.36, .56), n, .074, PLANET, 24)
            doodle(p, c(.64, .27), n, .052, SPIRAL)
        # Team light along the trailing edge, on both sides.
        a, b = tip.lerp(mid, .08), tip.lerp(mid, .94)
        up = (nose - mid).normalized() * .020
        for q in (.008, -.008):
            p.add(vm.ribbon([a + up + n * q, b + up + n * q], [n, n], .020, .003), "team")
        if x < 0:       # a big paper clip over the front edge
            m = k.place(v(.360, .215, -.045), n) @ rot(z=-150)
            wire = [(.018, -.06), (.018, .07), (.0, .092), (-.018, .07), (-.018, -.085), (.0, -.108), (.030, -.085), (.030, .045)]
            from skinkit import curve
            for z in (.016,):
                p.add(vm.tube(curve([Vector((a * 1.15, b * 1.15, z)) for a, b in wire], 4), .0068, 6), "E4E2ECmn", m)
        p.add(vm.ellipsoid(.034, .045, .034, 8, 6), "C9CBD6m", tr(0, 0, .005))


def rings(s):
    # A yellow pencil bent round her, sharp at one end.
    p, r = s.on("_rings[0]"), .238
    arc = lambda a0, a1, n, r=r, y=0.0: [Vector((r * math.sin(math.radians(lerp(a0, a1, i / n))), y, r * math.cos(math.radians(lerp(a0, a1, i / n))))) for i in range(n + 1)]
    hexa = lambda q: [(q * math.cos(math.pi * j / 3), q * math.sin(math.pi * j / 3)) for j in range(6)]
    p.add(k.sweep(arc(40, 318, 44), (0, 1, 0), hexa(.0175)), YELLOW)
    for j in (0, 2):      # its painted edges
        off = Vector((0, .0175 * math.sin(math.pi / 3) * (1 if j == 0 else -1), 0))
        p.add(k.sweep([q + off for q in arc(42, 316, 44)], (0, 1, 0), k.ring_pts(.0035, .0035, 4)), "C98A1En")
    p.add(vm.tube(arc(318, 330, 3), .019, 8), "C9CBD6m")
    p.add(vm.tube(arc(330, 340, 3), .018, 8, [.018, .019, .018, .010]), "EC8FA0")
    p.add(vm.tube(arc(40, 29, 3), .017, 8, [.0175, .0145, .0105, .0068]), WOOD)
    p.add(vm.tube(arc(29, 25, 2), .006, 6, [.0068, .0036, .0010]), "3A3640")
    # A wooden ruler bent into the other.
    p = s.on("_rings[1]")
    face = [(.026, .0045), (-.026, .0045), (-.026, -.0045), (.026, -.0045)]
    p.add(k.sweep(arc(-170, 170, 60, .243), (0, 1, 0), face), WOOD)
    p.add(k.sweep([q + Vector((0, -.026, 0)) for q in arc(-170, 170, 60, .243)], (0, 1, 0), k.ring_pts(.0045, .0058, 4)), "C9CBD6m")
    for i in range(61):
        a = lerp(-166, 166, i / 60)
        ln = .024 if i % 10 == 0 else .017 if i % 5 == 0 else .011
        for side in (1, -1):
            m = rot(y=a) @ tr(0, .026 - ln / 2, .243 + side * .0052)
            p.add(k.bar(.0030, ln, .0012), WOOD_D + "n", m)
    for a in (-160, 160):
        p.add(vm.moved(vm.torus(.0065, .0022, 10, 4), rot(y=a) @ tr(0, 0, .250) @ rot(x=90)), WOOD_D + "n")


def hat(s):
    """A folded paper hat over the helmet."""
    h = s.on("head")
    peak, ends = Vector((0, .315, -.030)), [Vector((x, .165, -.030)) for x in (-.215, .215)]
    f, b = Vector((0, .105, .150)), Vector((0, .105, -.235))
    n1 = leaf(h, (ends[0], f, peak), PAPER, (1, -.28, .8), .032)
    leaf(h, (f, ends[1], peak), SHADE, (1, .28, -.8), .032)
    leaf(h, (ends[1], b, peak), PAPER, (1, .28, .8), .032)
    leaf(h, (b, ends[0], peak), SHADE, (1, -.28, -.8), .032)
    doodle(h, (ends[0] + f + peak) / 3 + Vector((.0, .0, 0)), n1, .036, SMILE)
    # The turned-up brim, with a yellow line along its fold.
    h.add(vm.tube([q + Vector((q.x, 0, q.z + .03)).normalized() * .022 + Vector((0, -.004, 0)) for q in (ends[0], f, ends[1], b, ends[0])], .009, 5), YELLOW)
    up = lambda q, o: q + Vector((0, .062, 0)) + (Vector((q.x, 0, q.z + .03)).normalized() * o)
    out = lambda q: q + Vector((q.x, 0, q.z + .03)).normalized() * .010 + Vector((0, -.012, 0))
    for a, c, col in ((ends[0], f, SHADE), (f, ends[1], PAPER), (ends[1], b, SHADE), (b, ends[0], PAPER)):
        a0, c0, a1, c1 = out(a), out(c), up(a, .014), up(c, .014)
        leaf(h, (a0, c0, c1), col, c0 - a0, .030)
        leaf(h, (a0, c1, a1), col, c0 - a0, .030, start=.99)


def suit(s):
    t = s.on("torso")
    top, mid, low = Vector((0, .640, .100)), Vector((0, .420, .172)), Vector((0, .215, .138))
    for x in (1, -1):
        v = lambda a, b, c, x=x: Vector((a * x, b, c))
        go = lambda *q, x=x: q if x > 0 else q[::-1]
        a, b, c = v(.135, .655, .045), v(.190, .430, .045), v(.150, .200, .050)
        # The jacket: two folded fronts, the collar turned over.
        leaf(t, go(top, mid, b), PAPER + "n", (1, 0, 0), .034)
        leaf(t, go(top, b, a), SHADE + "n", (1, 0, 0), .034, start=.2)
        leaf(t, go(mid, low, c), SHADE + "n", (1, 0, 0), .034)
        n = leaf(t, go(mid, c, b), PAPER + "n", (1, 0, 0), .034, start=.2)
        leaf(t, go(top + Vector((0, .02, .014)), v(.105, .500, .134), v(.150, .672, .058)), DEEP + "n", v(.14, .03, -.05), .030)
        doodle(t, v(.112, .335, .108), n, .040, STAR if x > 0 else CLOUD, 8 * x)
        # Behind, on both sides of the pack.
        leaf(t, go(v(.150, .650, -.060), v(.190, .430, -.030), v(.100, .430, -.135)), SHADE, (1, 0, 0), .034)
        leaf(t, go(v(.190, .430, -.030), v(.150, .200, -.040), v(.080, .200, -.130), v(.100, .430, -.135)), PAPER, (1, 0, 0), .034)
    # A pencil-yellow belt with a pencil tucked behind it.
    t.add(vm.moved(vm.torus(.158, .014, 24, 6), tr(0, .185, 0) @ scl(1, 1.5, .84)), YELLOW)
    m = tr(-.165, .235, .040) @ rot(z=14) @ rot(x=8)
    t.add(k.sweep([Vector((0, y, 0)) for y in (-.12, .10)], (1, 0, 0), k.ring_pts(.014, .014, 6)), YELLOW, m)
    t.add(vm.lathe([(.014, .10), (.005, .134), (.001, .144)], 6), WOOD, m)
    # A skirt of folded points.
    for i in range(8):
        a0 = 45 * i + 22.5
        at = lambda d, r, y: Vector((math.sin(math.radians(a0 + d)) * r, y, math.cos(math.radians(a0 + d)) * r * .86))
        tip, m = at(0, .250, -.150 if i % 2 else -.190), at(0, .190, .128)
        leaf(t, (at(-24, .152, .128), tip, m), PAPER if i % 2 else SHADE, (0, 1, 0), .030)
        leaf(t, (m, tip, at(24, .152, .128)), SHADE if i % 2 else DEEP, (0, 1, 0), .030)
    for name, x in (("arm_l", 1), ("arm_r", -1)):
        up, fore = s.b.arm(name, -.290)
        p = s.on(name, up)
        v = lambda a, b, c, x=x: Vector((a * x, b, c))
        go = lambda *q, x=x: q if x > 0 else q[::-1]
        a, f, b, d, e = v(-.050, .100, 0), v(.020, -.010, .115), v(.020, -.010, -.115), v(.165, -.015, 0), v(.055, .125, 0)
        leaf(p, go(a, f, e), PAPER, (1, 0, 0), .030)
        leaf(p, go(f, d, e), SHADE, (1, 0, 0), .030)
        leaf(p, go(d, b, e), PAPER, (1, 0, 0), .030)
        leaf(p, go(b, a, e), SHADE, (1, 0, 0), .030)
        s.band(name, (0, -.150, 0), .060, thick=.008)
        # A cuff of five folds, held by a yellow band.
        q = s.on(name, fore)
        q.add(vm.moved(vm.torus(.064, .012, 16, 5), tr(0, -.425, 0)), YELLOW)
        for i in range(5):
            w = lambda d, r, y: Vector((math.sin(math.radians(72 * i + d)) * r, y, math.cos(math.radians(72 * i + d)) * r))
            leaf(q, (w(0, .060, -.430), w(72, .060, -.430), w(72, .098, -.330)), PAPER if i % 2 else SHADE, (0, 1, 0), .028)
            leaf(q, (w(0, .060, -.430), w(72, .098, -.330), w(0, .098, -.330)), SHADE if i % 2 else DEEP, (0, 1, 0), .028)
    for name in ("leg_l", "leg_r"):
        th, sh = s.b.leg(name, -.465, -.860)
        q = s.on(name, sh)
        # Folded gaiters over the boots, and a paper knee.
        for i in range(6):
            w = lambda d, r, y, z=.004: Vector((math.sin(math.radians(60 * i + d)) * r, y, math.cos(math.radians(60 * i + d)) * r * 1.08 + z))
            leaf(q, (w(0, .092, -.745), w(60, .092, -.745), w(60, .100, -.560)), PAPER if i % 2 else SHADE, (0, 1, 0), .030)
            leaf(q, (w(0, .092, -.745), w(60, .100, -.560), w(0, .100, -.560)), SHADE if i % 2 else PAPER, (0, 1, 0), .030)
        q.add(vm.moved(vm.torus(.098, .013, 18, 5), tr(0, -.560, .006) @ scl(1, 1, 1.06)), YELLOW)
        kn = s.on(name, th)
        c, l, r, u, d = Vector((0, -.445, .125)), Vector((-.062, -.445, .070)), Vector((.062, -.445, .070)), Vector((0, -.355, .080)), Vector((0, -.530, .080))
        leaf(kn, (l, c, u), PAPER, (1, 0, 0), .028)
        leaf(kn, (c, r, u), SHADE, (1, 0, 0), .028)
        leaf(kn, (l, d, c), SHADE, (1, 0, 0), .028)
        leaf(kn, (d, r, c), DEEP, (1, 0, 0), .028)


def build(b):
    s = Skin(b, __file__)
    s.body(drop=["wing", "ring", 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 15, 16, 17, 73, 95, 62, 84, 60, 61, 82, 83])
    wings(s)
    rings(s)
    hat(s)
    suit(s)
