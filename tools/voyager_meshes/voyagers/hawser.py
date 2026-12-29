"""Hawser, Fighter (Halcyon): the rigger who moored ships at Berth Nine for
twenty years and never lost a crewmate off the end of her line.

Made by Opus 5.6 (Dec 2026): a sealed cream helmet with one lit slit, under a
sea-green sou'wester with a white center stripe and a lit hatband; a rope-tan
canvas jacket with a storm collar, sea-green bib trousers and turned-down sea
boots. A fat bundle of spare cable rides from her left shoulder to her right
hip with one lit tracer strand in it, and a cable winch sits on her back under
a hood painted with her berth number. The working line is laid from three dock
cables, steel, tan and green, and ends in a caged grapnel with three flukes.
"""

import math

import bmesh
import vm
from vm import Vector, lerp, rot, smoothstep, tr
from voyagers import o6kit as k

CANVAS = "hull+ink"                   # rope tan
GREEN = "paint2+ink"                  # sea green
PAINT = "rgb:FFFFFF+ink"              # painted per vertex
FLAT = "rgb:FFFFFF"                   # the same without an outline: marks, rope, linings
METAL = "rgb:FFFFFF+metal+ink"
GLOW, VISOR = "var:_glow_mat", "var:_visor_mat"

CREAM, WHITE, BLACK, DARK = "DDD8CA", "E6E8E8", "1B1C1E", "2C2A28"
LEATHER, HIDE, STITCH = "5B3D29", "8A5B36", "C89A5C"
STEEL, IRON, WORN = "9A9FA3", "565B60", "C3C7C8"
SEA = "2F6B66"
LINE = (WORN, "C9A766", "3F8F88")      # three dock cables: steel, tan, green

BODY = k.Skin([(.735, .120, .105), (.690, .205, .138), (.600, .246, .163), (.480, .240, .168), (.340, .212, .154), (.180, .200, .148),
               (.060, .206, .156), (-.040, .200, .152)], 2.5)


def hue(hexa):
    c = tuple(k.srgb(hexa))
    return lambda co: c


class Pen:
    """Adds pieces to one bone, painted by a hex color."""

    def __init__(self, b, weights, at):
        self.b, self.w, self.at = b, weights, at

    def __call__(self, bm, paint, local=None, role=None, w=None, **kw):
        if len(paint) == 6 and all(c in "0123456789ABCDEF" for c in paint):
            role = role or PAINT
            kw.setdefault("color", hue(paint))
        else:
            role = role or paint
        if role in (GLOW, VISOR, "team"):
            kw["ao"] = False
        self.b.add(bm, role, self.w if w is None else w, at=self.at, local=local, **kw)


# ------------------------------------------------------------------ rope

LAY = {}


def rope(points, r, colors, side=None, close=False, lay=.62, deep=.68):
    """Three-strand laid rope: a three-lobed section that turns as it runs.
    `colors` gives each strand's hex. Its paint is in LAY, per vertex."""
    pts = [Vector(p) for p in points]
    n = len(pts)
    bm = bmesh.new()
    if close:
        lay = round(n * lay / (2 * math.pi / 3)) * (2 * math.pi / 3) / n
    loops, s = [], Vector(side) if side else None
    for i, p in enumerate(pts):
        a, c = (pts[i - 1], pts[(i + 1) % n]) if close else (pts[max(i - 1, 0)], pts[min(i + 1, n - 1)])
        d = (c - a).normalized()
        s = d.orthogonal() if s is None else s
        s = (s - d * s.dot(d)).normalized()
        u = d.cross(s)
        ring = []
        for j in range(6):
            t = math.pi * j / 3 + i * lay
            q = r if j % 2 == 0 else r * deep
            v = bm.verts.new(p + (s * math.cos(t) + u * math.sin(t)) * q)
            c0 = k.srgb(colors[(j // 2) % len(colors)])
            LAY[tuple(v.co)] = tuple(c0 if j % 2 == 0 else c0 * .42)
            ring.append(v)
        loops.append(ring)
    for a, c in list(zip(loops, loops[1:])) + ([(loops[-1], loops[0])] if close else []):
        for j in range(6):
            m = (j + 1) % 6
            bm.faces.new((a[j], a[m], c[m], c[j]))
    if not close:
        bm.faces.new(list(reversed(loops[0])))
        bm.faces.new(loops[-1])
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    return bm


def laid(co):
    return LAY.get(tuple(co), (.6, .6, .6))


def smooth(points, n):
    """A Catmull-Rom curve through points, n steps a span."""
    p = [Vector(q) for q in points]
    p = [p[0] * 2 - p[1]] + p + [p[-1] * 2 - p[-2]]
    out = []
    for i in range(1, len(p) - 2):
        for s in range(n):
            t = s / n
            out.append(.5 * (2 * p[i] + (p[i + 1] - p[i - 1]) * t + (2 * p[i - 1] - 5 * p[i] + 4 * p[i + 1] - p[i + 2]) * t * t +
                             (3 * p[i] - p[i - 1] - 3 * p[i + 1] + p[i + 2]) * t ** 3))
    return out + [p[-2]]


def nine(s):
    """The berth number, stencil-cut, s high, in the XY plane."""
    ring = [(s * .20 * math.cos(a), s * .24 + s * .22 * math.sin(a), 0) for a in [2 * math.pi * i / 14 for i in range(14)]]
    tail = [(s * .20, s * .20, 0), (s * .20, -s * .02, 0), (s * .14, -s * .24, 0), (-s * .04, -s * .42, 0)]
    sec = [(-.004, -s * .06), (.004, -s * .06), (.004, s * .06), (-.004, s * .06)]
    return vm.merge(k.sweep(ring, (0, 0, 1), sec, close=True), k.sweep(tail, (0, 0, 1), sec))


# ------------------------------------------------------------------ head

HELM = k.Skin([(.120, .120, .130), (.060, .154, .165), (-.020, .162, .174), (-.090, .150, .164), (-.145, .122, .138), (-.175, .108, .118)], 2.3)


def helmet(b):
    add = Pen(b, b.bone("head"), "head")
    add(HELM.mesh(24, cap0=.3, cap1=0), CREAM)
    # The visor: smoked glass with a lit slit, in a steel frame.
    ys, half = (.050, .022, -.018, -.044), (56, 60, 58, 47)
    glass, _ = HELM.sheet([-a for a in half], list(half), list(ys), .006, .010, 17)
    add(glass, "101820", role=FLAT)
    slit, _ = HELM.sheet([-45, -48, -41], [45, 48, 41], [.013, .002, -.009], .011, .006, 15)
    add(slit, VISOR)
    edge = [HELM.around(-a, y, .008)[0] for a, y in zip(half, ys)] + [HELM.around(lerp(-31, 31, t / 4), -.048, .008)[0] for t in range(5)]
    edge += [HELM.around(a, y, .008)[0] for a, y in reversed(list(zip(half, ys)))]
    add(vm.tube(edge, .0105, 6), STEEL, role=METAL)
    # Chin breather: a green guard with three slots, a hose to each side.
    add(k.shard([(x * s, y, z) for s in (-1, 1) for x, y, z in ((.052, -.068, .160), (.070, -.100, .150), (.046, -.158, .128), (.036, -.078, .196),
                                                               (.046, -.104, .194), (.030, -.146, .172))], .006), GREEN, flat=True)
    for i in range(3):
        add(k.bar(.050 - .006 * i, .009, .010), BLACK, tr(0, -.092 - .018 * i, .1905 - .0065 * i) @ rot(x=14), role=FLAT)
    for s in (-1, 1):
        add(vm.tube(smooth([(.052 * s, -.120, .158), (.112 * s, -.135, .128), (.140 * s, -.120, .060), (.148 * s, -.070, .012)], 2), .016, 6), BLACK, role=FLAT)
        # Ear cup with a lit call light.
        cup = tr(.152 * s, -.022, -.004) @ rot(z=-90 * s)
        add(vm.cylinder(.056, .050, .030, 14, .007), IRON, cup, role=METAL)
        add(vm.cylinder(.036, .032, .016, 12, .004), GREEN, cup @ tr(0, .026, 0))
        add(vm.ellipsoid(.017, .007, .017, 10, 4), GLOW, cup @ tr(0, .043, 0))
    # Neck lock.
    add(vm.band(-.196, -.160, .134, .144, 2.2, .030, 24), STEEL, role=METAL)
    hat(add)


def hat(add):
    """The sou'wester: a hard paneled crown, a brim short in front and long
    behind to shed water off the collar."""
    at = tr(0, .064, -.004) @ rot(x=-7)
    crown = k.Skin([(.152, .040, .045), (.139, .088, .096), (.111, .134, .144), (.068, .160, .170), (.0, .172, .183)], 2.15)
    add(crown.mesh(28, cap0=.25, cap1=None), GREEN, at)

    def brim(a, t):
        s, c = math.sin(a), math.cos(a)
        back, front = max(0.0, -c) ** 1.5, max(0.0, c) ** 2
        w = .038 + .104 * back + .006 * front
        x, z = s * (.168 + w * t), c * (.179 + w * t)
        return (x, .012 - (.020 + .072 * back - .018 * front) * t ** 1.4 - .004 * math.cos(a * 6) * t, z)
    rows = [[brim(2 * math.pi * i / 32, j / 4) for j in range(5)] for i in range(33)]
    top, under = k.shell(rows, .012)
    # The brim's shade and rolled hem.
    add(top, GREEN, at)
    add(under, DARK, at, role=FLAT)
    add(vm.tube([Vector(rows[i][4]) + Vector((0, -.004, 0)) for i in range(33)], .0095, 4), STITCH, at)
    # Hatband: her team light, seen from every side.
    add(vm.band(.018, .042, .179, .190, 2.15, .014, 26), "team", at)
    add(vm.band(.002, .018, .182, .193, 2.15, .014, 26), LEATHER, at, role=FLAT)
    # The white dock stripe over the crown, and the panel seams.
    line = [(0, .046, .183), (0, .084, .168), (0, .124, .131), (0, .153, .060), (0, .161, 0), (0, .153, -.060), (0, .124, -.131), (0, .084, -.168), (0, .046, -.183)]
    add(k.sweep(line, (1, 0, 0), k.chamfered(.062, .014, .004)), WHITE, at, role=FLAT, flat=True)
    for a in (52, 128, -52, -128):
        add(vm.tube([crown.around(a, y, .001)[0] for y in (.046, .085, .118, .140, .152)], .006, 5), DARK, at, role=FLAT)
    # Two white hash marks on the long back brim.
    for s in (-1, 1):
        q = [Vector(brim(math.pi + s * .34, t)) + Vector((0, .006, 0)) for t in (.25, .55, .85)]
        add(vm.ribbon(q, [(0, 1, -.5)] * 3, .030, .008), WHITE, at, role=FLAT)


# ------------------------------------------------------------------ body

def body(b, hips, torso, legs):
    waist = vm.split(torso, hips, .12, .18)
    add = Pen(b, waist, "torso")
    add(BODY.mesh(26, cap0=.1), CANVAS)
    # Seat of the trousers.
    add(vm.loft([(.03, .192, .142, 2.6), (-.06, .190, .142, 2.5), (-.13, .150, .120, 2.4)], 18, cap0=None, cap1=.5), GREEN, w=hips)

    # Jacket skirt: open at the front, folded, moving with the thighs.
    def rule(co):
        leg = smoothstep(.04, -.18, co[1]) * .62
        left = smoothstep(-.09, .09, co[0])
        return {hips: 1 - leg, legs[0]: leg * left, legs[1]: leg * (1 - left)}

    def skirt(u, t, off=0.0):
        a = math.radians(180 + u * (166 - 14 * t))
        r = 1.0 + .20 * t + .034 * t * math.cos(u * 17)
        return (math.sin(a) * (.206 * r + off), lerp(.150, -.170, t) - .016 * t * math.cos(u * 3), math.cos(a) * (.158 * r + off))
    rows = [[skirt(lerp(-1, 1, i / 26), j / 4) for j in range(5)] for i in range(27)]
    out, back = k.shell(rows, .013)
    add(out, CANVAS, w=rule)
    add(back, DARK, w=rule, role=FLAT)
    add(vm.ribbon([skirt(lerp(-1, 1, i / 26), .74, .005) for i in range(27)], [Vector(skirt(lerp(-1, 1, i / 26), .74)) for i in range(27)],
                  .034, .008), WHITE, w=rule, role=FLAT)

    # Front: a storm flap with leather-looped toggles.
    q = [BODY.on(0, y, .004) for y in (.665, .56, .44, .32, .215)]
    add(vm.ribbon([p for p, _ in q], [n for _, n in q], .074, .014), CANVAS)
    for y in (.60, .335, .250):
        p, n = BODY.on(0, y, .016)
        add(k.bar(.092, .012, .008), LEATHER, k.place(p, n), role=FLAT)
        add(vm.moved(vm.cylinder(.011, .011, .052, 7, .003), rot(z=90) @ tr(0, -.026, 0)), CREAM, k.place(p + n * .010, n))
    # Dock chevrons on the free side of the chest.
    for y in (.590, .520):
        q = [BODY.on(x, y + d, .005) for x, d in ((-.164, .046), (-.134, .022), (-.106, .0), (-.078, .022), (-.050, .046))]
        add(vm.ribbon([p for p, _ in q], [n for _, n in q], .036, .010), WHITE, role=FLAT, w=torso)
    # Pocket low on her left with a depth gauge clipped over it.
    p, n = BODY.around(38, .285, .010)
    f = k.place(p, n)
    add(k.block(.118, .098, .032, .009), CANVAS, f, flat=True)
    add(k.block(.126, .036, .040, .008), LEATHER, f @ tr(0, .038, .002), flat=True)
    add(vm.ellipsoid(.010, .010, .007, 7, 4), STITCH, f @ tr(0, .032, .024), role=FLAT)
    p, n = BODY.around(33, .425, .006)
    f = k.place(p, n) @ rot(x=90)
    add(vm.cylinder(.040, .038, .026, 14, .005), STEEL, f, role=METAL)
    add(vm.ellipsoid(.029, .006, .029, 12, 4), GLOW, f @ tr(0, .025, 0))
    add(k.bar(.005, .006, .026), BLACK, f @ tr(.004, .031, -.006) @ rot(y=30), role=FLAT)

    # Storm collar: stands round the neck, open at the throat.
    g = []
    for i in range(23):
        a = lerp(46, 314, i / 22)
        c, s = math.cos(math.radians(a)), math.sin(math.radians(a))
        g.append([(s * (.150 + o), y - .020 * c, c * (.140 + o) - .004) for y, o in ((.672, .036), (.715, .030), (.752, .034), (.782, .052))])
    out, back = k.shell(g, .015)
    add(out, CANVAS, w=torso)
    add(back, SEA, w=torso, role=FLAT)
    add(vm.tube([c[-1] for c in g], .009, 5), STITCH, w=torso)

    # Belt: leather with the team light round it, a steel mooring buckle.
    add(vm.band(.160, .200, .222, .172, 2.5, .022, 24), LEATHER)
    add(vm.band(.124, .160, .225, .175, 2.5, .024, 24), "team")
    add(k.block(.096, .092, .026, .008), STEEL, tr(0, .162, .176), role=METAL, flat=True)
    add(vm.torus(.026, .008, 12, 5), GLOW, tr(0, .162, .192) @ rot(x=90))
    p, n = BODY.around(140, .100, .046)
    add(k.block(.100, .110, .054, .010), LEATHER, k.place(p, n), w=hips, flat=True)
    add(k.block(.106, .040, .060, .008), HIDE, k.place(p, n) @ tr(0, .038, .001), w=hips, flat=True)

    # Harness: two straps over the shoulders to the winch, a chest bar.
    for s in (-1, 1):
        pts, nrm = [], []
        for x, y in ((.140, .215), (.166, .34), (.196, .47), (.196, .58), (.168, .678)):
            p, n = BODY.on(s * x, y, .010)
            pts.append(p)
            nrm.append(n)
        pts += [Vector((.150 * s, .732, .045)), Vector((.140 * s, .736, -.045))]
        nrm += [Vector((0, 1, .4)), Vector((0, 1, -.4))]
        for y in (.68, .60):
            p, n = BODY.on(s * .130, y, .010, True)
            pts.append(p)
            nrm.append(n)
        add(vm.ribbon(pts, nrm, .040, .012), LEATHER, w=torso)
    p, n = BODY.on(.172, .385, .016)
    add(vm.torus(.024, .007, 12, 5), STEEL, k.place(p, n) @ rot(x=90), role=METAL)


def bundle(b, torso):
    """The spare cable: six turns from her left shoulder to her right hip."""
    add = Pen(b, torso, "torso")
    u, v, c = Vector((.545, .838, 0)), Vector((-.838, .545, 0)), Vector((-.030, .438, 0))

    def point(t, across, out):
        co, si = math.cos(t), math.sin(t)
        x = math.copysign(abs(co) ** (2 / 2.5), co) * ((.372 if co > 0 else .354) + out)
        z = math.copysign(abs(si) ** (2 / 2.5), si) * (.196 + out)
        return c + u * x + v * (across + .006 * math.sin(3 * t + across * 90)) + Vector((0, 0, z))
    # Three plain steel turns underneath, two of the spliced line on top.
    for j, (a, o) in enumerate(((-.050, .0), (0, .004), (.050, .0))):
        add(vm.tube([point(2 * math.pi * (i + .3 * j) / 28, a, o) for i in range(29)], .026, 5), IRON if j == 1 else STEEL, role=FLAT)
    n = 76
    add(vm.merge(*[rope([point(2 * math.pi * i / n, a, .035) for i in range(n)], .0285, LINE, v, True, .95, .66) for a in (-.027, .028)]), FLAT, color=laid)
    # The tracer strand lies in the groove on top.
    add(vm.tube([point(2 * math.pi * i / 30, .0005, .053) for i in range(31)], .0072, 4), GLOW)
    # Leather lashings with a buckle.
    for t in (48, 118, 232, 305):
        a = math.radians(t)
        w = [point(a, x, o) for x, o in ((-.086, .0), (-.066, .046), (-.026, .070), (.026, .070), (.066, .046), (.086, .0))]
        d = (point(a + .05, 0, 0) - point(a - .05, 0, 0)).normalized()
        add(k.sweep(w, d, k.chamfered(.046, .012, .003)), LEATHER, role=PAINT, flat=True)
        p = point(a, 0, .080)
        q = (p - point(a, 0, 0)).normalized()
        if t in (48, 118):
            add(k.block(.044, .056, .014, .004), STEEL, k.place(p, q) @ rot(z=-33), role=METAL, flat=True)


def winch(b, torso):
    add = Pen(b, torso, "torso")
    add(k.block(.300, .360, .046, .012), DARK, tr(0, .470, -.180), flat=True)
    # Two cheek plates carry the drum.
    o = [(.085, -.140), (.130, -.095), (.130, .070), (.075, .145), (-.050, .145), (-.075, .110), (-.075, -.110), (-.050, -.140)]
    for s in (-1, 1):
        # Built facing +Z, turned so the plate's +X runs to the back.
        f = tr(.140 * s, .470, -.255) @ rot(y=90)
        add(k.plate(o, .030, .007), GREEN, f, flat=True)
        hub = tr(.152 * s, .470, -.290) @ rot(z=-90 * s)
        add(vm.cylinder(.060, .054, .022, 12), STEEL, hub, role=METAL)
        add(vm.cylinder(.028, .024, .040, 7), IRON, hub, role=METAL)
    # Crank gear on her left.
    add(k.gear(.078, .050, 12, .014), STEEL, tr(.176, .470, -.290) @ rot(y=90), role=METAL, flat=True)
    # The drum, wound with line.
    r = []
    for i in range(8):
        y = -.120 + .030 * i
        r += [(y, .078, .078, 2), (y + .015, .094, .094, 2)]
    drum = tr(0, .470, -.290) @ rot(z=90)
    add(vm.loft(r, 13, cap0=None, cap1=None), WORN, drum, role=FLAT,
        color=lambda co: tuple(k.srgb(WORN if math.hypot(co[0], co[2]) > .086 else "50555A")))
    add(vm.torus(.0925, .0085, 18, 5), GLOW, drum @ tr(0, .030, 0))
    # Hood over the drum with the berth number, a lit bar under it.
    hood = k.shard([(x * s, y, z) for s in (-1, 1) for x, y, z in ((.150, .650, -.170), (.140, .672, -.200), (.140, .600, -.372), (.150, .572, -.382), (.150, .600, -.200))], .007)
    add(hood, GREEN, flat=True)
    top = k.place(Vector((0, .640, -.292)), Vector((0, .92, -.39)))
    add(k.plate([(-.062, -.066), (.062, -.066), (.062, .066), (-.062, .066)], .012, .003), CREAM, top, role=FLAT, flat=True)
    add(nine(.112), SEA, top @ tr(0, 0, .007), role=FLAT, flat=True)
    for s in (-1, 1):
        add(k.bar(.020, .120, .012), WHITE, top @ tr(.105 * s, 0, -.002) @ rot(z=24 * s), role=FLAT)
    add(k.block(.250, .036, .030, .006), "team", tr(0, .345, -.366), flat=True)
    add(k.block(.270, .052, .022, .006), IRON, tr(0, .345, -.350), role=METAL, flat=True)
    # Line from the drum over her right shoulder to the arm's guide.
    run = smooth([(-.085, .545, -.355), (-.125, .640, -.345), (-.180, .728, -.225), (-.205, .752, -.100), (-.205, .738, -.010)], 5)
    add(rope(run, .0165, LINE), FLAT, color=laid)
    add(vm.torus(.030, .010, 12, 6), STEEL, tr(-.182, .728, -.215) @ rot(x=60), role=METAL)


# ------------------------------------------------------------------ limbs

def leg(b, name, side):
    thigh, shin = b.leg(name, -.50, -.925)
    knee = vm.split(thigh, shin, -.50, .14)
    add = Pen(b, knee, name)
    rings = [(y, r, r * d, 2.3, cx * side) for y, r, d, cx in ((.03, .092, 1.18, .010), (-.10, .099, 1.16, .008), (-.22, .094, 1.14, .004), (-.33, .086, 1.10, 0), (-.40, .090, 1.10, 0),
                                                             (-.45, .082, 1.08, 0), (-.50, .087, 1.08, 0), (-.55, .080, 1.06, 0), (-.63, .080, 1.06, 0))]
    add(vm.loft(rings, 14, cap0=.4, cap1=None), GREEN)
    # White stripe down the outside, stitched pocket.
    pts = [(side * x, y, .004) for x, y in ((.110, -.07), (.108, -.17), (.098, -.29), (.093, -.41))]
    add(vm.ribbon(pts, [(side, 0, 0)] * 4, .046, .008), WHITE, role=FLAT, w=thigh)
    # Knee pad: leather with a steel cap.
    pad = k.Skin([(-.40, .094, .106), (-.50, .096, .112), (-.60, .090, .102)], 2.3)
    out, _ = pad.sheet([-42, -56, -56, -40], [42, 56, 56, 40], [-.415, -.46, -.54, -.590], .010, .016, 9)
    add(out, HIDE)
    add(vm.ellipsoid(.046, .052, .022, 10, 6), STEEL, tr(0, -.500, .122), role=METAL)
    # Sea boot: dark rubber, the top turned down over cream lining.
    k.boot(b, name, shin, -1.0, "rgb:FFFFFF+ink", sole="rgb:17191A+ink", w=1.12, length=1.04, top=.345, shaft=1.10)
    b.pieces[-2]["color"] = hue("4A3526")
    w = Pen(b, shin, name)
    cuff = [(-.612, .094, .102, 2.2), (-.624, .108, .116, 2.2), (-.690, .112, .120, 2.2), (-.752, .106, .114, 2.2), (-.756, .094, .100, 2.2)]
    w(vm.loft(cuff, 15, cap0=None, cap1=None), CREAM)
    w(vm.sphere_patch(.088, -88, 88, 3, 78, 10, 5, ry=.062, rz=.094, center=(0, -.976, .098)), STEEL, role=METAL)
    w(vm.band(-.900, -.872, .080, .098, 2.3, .012, 16, cz=.008), HIDE, role=FLAT)
    w(k.block(.030, .044, .022, .004), STEEL, tr(.080 * side, -.886, .020) @ rot(y=90 * side), role=METAL, flat=True)


def arm(b, name, side):
    right = side < 0
    upper, fore = b.arm(name, -.31)
    elbow = vm.split(upper, fore, -.31, .13)
    add = Pen(b, elbow, name)
    rings = [(y, r, r * 1.04, 2.2, .008 * side) for y, r in ((.075, .056), (.045, .086), (-.02, .097), (-.09, .090), (-.15, .083), (-.20, .088), (-.25, .078),
                                                            (-.31, .083), (-.36, .074), (-.41, .080), (-.46, .070))]
    add(vm.loft(rings, 14, cap0=.4, cap1=None), CANVAS)
    # Reflective band and team light round the upper arm.
    if not right:
        add(vm.band(-.182, -.150, .098, .102, 2.2, .014, 16, cx=.008 * side), WHITE, role=FLAT, w=upper)
    add(vm.band(-.150, -.126, .099, .103, 2.2, .014, 16, cx=.008 * side), "team", w=upper)
    # Leather gauntlet with a flared, stitched cuff.
    g = [(-.390, .092, .096, 2.3), (-.402, .102, .106, 2.3), (-.470, .088, .092, 2.3), (-.545, .068, .074, 2.3), (-.585, .058, .066, 2.4)]
    add(vm.loft(g, 14, cap0=None, cap1=.2), HIDE, w=fore)
    add(vm.band(-.418, -.396, .106, .110, 2.3, .014, 16), LEATHER, role=FLAT, w=fore)
    add(vm.band(-.556, -.530, .074, .080, 2.3, .012, 14), LEATHER, role=FLAT, w=fore)
    if right:
        line_arm(add, upper, fore)
    else:
        # Left: a leather cap under the cable, a relaxed work glove.
        add(k.open_hand(side, .9, 1.22), LEATHER, tr(0, -.575, .004), w=fore)
        add(k.block(.020, .052, .100, .005), HIDE, tr(.030, -.640, .002), w=fore, flat=True)
        p = tr(.090, -.475, 0) @ rot(y=90) @ rot(x=-8)
        add(k.plate([(-.044, -.060), (.044, -.060), (.052, .052), (-.052, .052)], .022, .006), GREEN, p, w=fore, flat=True)
        add(k.bar(.060, .014, .026), WHITE, p @ tr(0, .016, 0), role=FLAT, w=fore)


def line_arm(add, upper, fore):
    """Her throwing arm: a hard shoulder cap, a rope guard with rollers, and
    the toggle the line runs from."""
    for j, (y, r, q) in enumerate(((.030, .132, (84, 58, 30, 2, -14)), (-.045, .128, (16, -6, -26)))):
        g = []
        for i in range(13):
            a = math.radians(lerp(-104, 104, i / 12))
            g.append([(.010 - math.cos(a) * r * math.cos(math.radians(e)), y + r * .82 * math.sin(math.radians(e)), math.sin(a) * r * 1.04 * math.cos(math.radians(e))) for e in q])
        out, back = k.shell(g, .014)
        add(out, GREEN if j == 0 else CREAM, role=GREEN if j == 0 else PAINT, w=upper)
        add(back, DARK, role=FLAT, w=upper)
        if j == 0:
            add(vm.tube([c[-1] for c in g], .010, 5), STEEL, role=METAL, w=upper)
            for z in (-.030, .030):
                add(k.sweep([(.010 - (r + .003) * math.cos(math.radians(e)), y + (r + .003) * .82 * math.sin(math.radians(e)), z) for e in (66, 44, 22, 0)],
                            (0, 0, 1), k.chamfered(.026, .008, .002)), WHITE, role=FLAT, w=upper, flat=True)
    # Guard on the outside of the forearm with two rollers the line runs through.
    p = tr(-.092, -.475, 0) @ rot(y=-90) @ rot(x=-8)
    add(k.plate([(-.050, -.066), (.050, -.066), (.060, .060), (-.060, .060)], .026, .007), STEEL, p, role=METAL, w=fore, flat=True)
    for y in (-.036, .036):
        add(k.block(.100, .018, .034, .004), IRON, p @ tr(0, y, .020), role=METAL, w=fore, flat=True)
        add(vm.cylinder(.012, .012, .070, 8), WORN, p @ tr(-.035, y, .044) @ rot(z=-90), role=METAL, w=fore)
    add(rope([p @ Vector(q) for q in smooth([(0, .088, .010), (0, .036, .062), (0, -.036, .062), (.004, -.090, .030), (.012, -.150, -.018)], 4)], .0165, LINE),
        FLAT, color=laid, w=fore)
    # Fist round a toggle, a turn of line over the knuckles.
    hand = tr(0, -.640, 0)
    add(vm.moved(k.fist(1, .026), vm.scl(1.28, 1.28, 1.28)), LEATHER, hand, w=fore)
    add(k.block(.022, .070, .112, .006), HIDE, hand @ tr(-.066, .016, 0), w=fore, flat=True)
    add(vm.moved(vm.cylinder(.027, .027, .190, 10, .005), rot(x=90) @ tr(0, -.095, 0)), IRON, hand, role=METAL, w=fore)
    for s in (-1, 1):
        add(vm.moved(vm.cylinder(.034, .030, .022, 10, .005), rot(x=90 * s) @ tr(0, .084, 0)), GREEN, hand, w=fore)
    for z in (-.002,):
        loop = [hand @ Vector((.012 + .070 * math.cos(a), -.004 + .062 * math.sin(a), z + .010 * math.cos(a))) for a in [2 * math.pi * i / 14 for i in range(14)]]
        add(rope(loop, .0135, LINE, (0, 0, 1), True), FLAT, color=laid, w=fore)


# ------------------------------------------------------------------ the line

def line(b):
    # One meter of cable, centered; the script stretches it, so the lay is tight at rest.
    add = Pen(b, b.bone("_cable"), "_cable")
    n = 40
    add(rope([(0, .5 - i / n, 0) for i in range(n + 1)], .0225, LINE, (1, 0, 0), lay=.80, deep=.70), FLAT, color=laid, ao=False)
    add = Pen(b, b.bone("_grapnel"), "_grapnel")
    # Splice, shackle and swivel.
    add(vm.lathe([(.024, .150), (.034, .140), (.034, .092), (.026, .082)], 10), HIDE)
    add(vm.torus(.030, .010, 14, 6), WORN, tr(0, .062, 0) @ rot(x=90), role=METAL)
    add(vm.lathe([(.030, .046), (.058, .034), (.066, .014), (.058, -.002)], 12), STEEL, role=METAL)
    # The weight: a lit core in a steel cage.
    add(vm.ellipsoid(.060, .064, .060, 14, 10), GLOW, tr(0, -.040, 0))
    for i in range(6):
        cage = [(.0, -.040 + .072 * math.sin(math.radians(e)), .076 * math.cos(math.radians(e)) ** .8) for e in (58, 0, -58)]
        add(k.sweep(cage, (1, 0, 0), k.chamfered(.018, .014, .003)), STEEL, rot(y=60 * i), role=METAL, flat=True)
    add(vm.lathe([(.050, -.088), (.064, -.100), (.060, -.128), (.030, -.150), (.012, -.156)], 12), IRON, role=METAL)
    # Three curved flukes with spade points.
    for i in range(3):
        f = rot(y=120 * i + 30)
        arc = [(0, -.112, .030), (0, -.146, .070), (0, -.150, .112), (0, -.122, .146), (0, -.078, .160)]
        add(k.sweep(arc, (1, 0, 0), [k.chamfered(w, d, .005) for w, d in ((.036, .034), (.034, .032), (.030, .028), (.026, .024), (.022, .018))]),
            WORN, f, role=METAL, flat=True)
        add(k.shard([(.030, -.100, .152), (-.030, -.100, .152), (.018, -.060, .150), (-.018, -.060, .150), (0, -.016, .152), (0, -.080, .176), (0, -.086, .144)], .003),
            WHITE, f, flat=True)


def anchor(b):
    """The Belay spike. The script hides it, so nothing here has an outline."""
    add = Pen(b, b.bone("_anchor"), "_anchor")
    sec = lambda w: k.chamfered(w, w, w * .28)
    add(k.sweep([(0, y, 0) for y in (-.12, .0, .06, .34, .37)], (1, 0, 0), [sec(.012), sec(.066), sec(.074), sec(.054), sec(.046)]), STEEL, role=FLAT, flat=True)
    for y, c in ((.120, WHITE), (.158, SEA), (.196, WHITE)):
        add(k.sweep([(0, y - .017, 0), (0, y + .017, 0)], (1, 0, 0), sec(.076)), c, role=FLAT, flat=True)
    # Four clamps bite the deck.
    for i in range(4):
        f = rot(y=90 * i + 45)
        add(k.sweep([(0, .075, .030), (0, .070, .090), (0, .030, .140), (0, -.030, .158)], (1, 0, 0), [k.chamfered(w, .026, .005) for w in (.040, .046, .040, .012)]),
            IRON, f, role=FLAT, flat=True)
    add(vm.torus(.058, .016, 14, 6), GLOW, tr(0, .425, 0) @ rot(x=90))


# ------------------------------------------------------------------ what swings

def loose(b):
    add = Pen(b, b.bone("_tail"), "_tail")
    # The spare cable's end: a hanging bight, seized, with an eye and hook.
    pts = smooth([(.02, .110, .0), (-.005, .030, -.035), (0, -.080, -.022), (.004, -.200, -.012), (0, -.300, -.006)], 6)
    add(rope(pts, .0225, LINE), FLAT, color=laid)
    add(vm.cylinder(.029, .029, .050, 9, .004), HIDE, tr(0, -.305, -.006))
    eye = [(.036 * math.sin(a), -.352 - .050 * math.cos(a) + .010, -.006) for a in [2 * math.pi * i / 14 for i in range(14)]]
    add(rope(eye, .017, LINE, (0, 0, 1), True), FLAT, color=laid)
    add(vm.tube([(0, -.375, -.006), (0, -.420, -.006), (.030, -.455, -.006), (.024, -.495, -.006), (-.012, -.500, -.006), (-.030, -.470, -.006)], .012, 7,
                [.012, .013, .014, .014, .012, .005]), STEEL, role=METAL)

    add = Pen(b, b.bone("_hooks"), "_hooks")
    add(vm.torus(.030, .009, 14, 5), STEEL, tr(.010, -.020, 0) @ rot(z=90), role=METAL)
    for z, ln, c, tilt in ((-.034, .120, "D9772E", 7), (.030, .135, STEEL, -5)):
        # Snap hooks: long links with a gate bar.
        pts = [(.0, -.045 - ln * .5 + ln * .5 * math.cos(a), .030 * math.sin(a)) for a in [2 * math.pi * i / 12 for i in range(13)]]
        add(vm.tube(pts, .0095, 6), c, tr(.018, 0, z) @ rot(x=tilt), role=METAL)
        add(k.bar(.012, ln * .42, .010), IRON, tr(.018, -.045 - ln * .5, z + .028) @ rot(x=tilt), role=FLAT)
    # A marlinspike for splicing.
    add(vm.lathe([(.018, -.040), (.021, -.060), (.018, -.110), (.013, -.116), (.012, -.190), (.003, -.265)], 8), HIDE, tr(.034, 0, -.002) @ rot(x=2),
        color=lambda co: tuple(k.srgb(HIDE if co[1] > -.112 else WORN)))

    # The berth flag: green and white quarters, tucked in her belt.
    add = Pen(b, b.bone("_flag"), "_flag")

    def cloth(u, t):
        w = lerp(.070, .105, min(1.0, t * 1.6))
        return (u * w, .010 - .330 * t - .020 * abs(u) * t, -.020 - .030 * t + .014 * math.sin(u * 5 + 1.2 * t) * (.3 + t))
    nu, nv = 7, 9
    rows = [[cloth(lerp(-1, 1, i / (nu - 1)), j / (nv - 1)) for j in range(nv)] for i in range(nu)]
    out, back = k.shell(rows, .009)

    def quarter(co):
        c = (co[0] > .0) != (co[1] < -.170)
        return tuple(k.srgb(WHITE if c else "2C7A73"))
    # Split at the quarter lines so the colors keep a hard edge.
    for bm, role in ((out, PAINT), (back, FLAT)):
        for co, no in (((.0008, 0, 0), (1, 0, 0)), ((0, -.1705, 0), (0, 1, 0))):
            r = bmesh.ops.bisect_plane(bm, geom=list(bm.verts) + list(bm.edges) + list(bm.faces), dist=1e-5, plane_co=co, plane_no=no)
            bmesh.ops.split_edges(bm, edges=[e for e in r["geom_cut"] if isinstance(e, bmesh.types.BMEdge)])
        paint = {}
        bm.verts.index_update()
        for f in bm.faces:
            for v in f.verts:
                paint[v] = quarter(f.calc_center_median())
        table = {}
        for v, c in paint.items():
            # Nudge each side of a split apart so its paint can be told by place.
            v.co = v.co + Vector((.00002 if c[0] > .5 else -.00002, 0, 0))
            table[tuple(v.co)] = c
        add(bm, PAINT, role=role, color=lambda co, t=table: t.get(tuple(co), (.9, .9, .9)))
    add(k.block(.150, .026, .030, .006), LEATHER, tr(0, .010, -.018), flat=True)


def build(b: vm.Build):
    hips, torso = b.bone("hips"), b.bone("torso")
    legs = (b.leg("leg_l", -.50, -.925)[0], b.leg("leg_r", -.50, -.925)[0])
    body(b, hips, torso, legs)
    bundle(b, torso)
    winch(b, torso)
    leg(b, "leg_l", 1)
    leg(b, "leg_r", -1)
    arm(b, "arm_l", 1)
    arm(b, "arm_r", -1)
    helmet(b)
    line(b)
    anchor(b)
    loose(b)
