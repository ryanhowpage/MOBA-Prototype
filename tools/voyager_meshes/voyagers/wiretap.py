"""Wiretap, The Tape Machine (Mage, The Lattice): a recorder in a trench coat.

Made by Opus 5.6 (Dec 2026) from the approved concept: bundles of twisted
telephone cable for legs, neck and wrists, a tan trench coat with a turned-up
collar, wine lapels and storm flaps, one large steel tape reel for a head with
a green lens at its hub, a take-up reel on the back with its tape trailing, a
steel line clamp on a curly cord and the hip recorder it plugs into.
"""

import math
import random

import vm
from vm import Vector, lerp, rot, scl, smoothstep, tr
from voyagers import b11kit as j
from voyagers import o6kit as k

COAT = "hull+ink"
PAINT, PLAIN = j.PAINT_I, j.PAINT      # painted per vertex, with and without an outline
STEEL, STEEL_I = "rgb:C6CBD0+metal", "rgb:C6CBD0+metal+ink"
COPPER = "rgb:C4713A+metal"
SHOE = "rgb:24222A+metal+ink"
LENS, SCREEN, REC = "var:_lens_mat", "var:_screen_mat", "var:_rec_mat"

WINE, WINE_DK = "7C2432", "4C1620"
BELT, TAPE, TAPE_LT = "4A2C1C", "4A2618", "6E4432"
BLACK, BOX, BOX_LT, KEY = "1E2127", "30343B", "4A505A", "EFE7D4"
GREEN, RED, YELLOW, BRASS = "4F9A3A", "C8402F", "D9A62E", "C69340"
WIRES = (BLACK, GREEN, RED, BLACK, YELLOW, BLACK, GREEN)
flat = j.flat

# The coat over the chest, torso space (y from the hip joint).
BODY = k.Skin([(.655, .092, .088), (.625, .150, .112), (.575, .200, .134), (.50, .216, .145), (.42, .204, .142), (.34, .186, .135), (.25, .164, .122),
               (.18, .152, .115), (.10, .160, .121), (.04, .166, .127)], 2.35)


def bundle(b, rule, at, a, e, n, r, spread, twist=2.2, seed=1, steps=8, local=None, sides=5, core=True):
    """Twisted cables from a to e, each its own color, round a dark core."""
    q = random.Random(seed)
    a, e = Vector(a), Vector(e)
    d = (e - a).normalized()
    s = d.cross(Vector((0, 0, 1)) if abs(d.z) < .9 else Vector((1, 0, 0))).normalized()
    u = d.cross(s)
    if core:
        c = min(spread) * .72
        b.add(vm.tube([a.lerp(e, i / 4) for i in range(5)], c, 6), PLAIN, rule, at=at, local=local, color=flat("0F1115"))
    for i in range(n):
        w, pts = q.uniform(.88, 1.10), []
        for m in range(steps + 1):
            t = m / steps
            o = lerp(spread[0], spread[1], t) * w * (1 + .2 * math.sin(math.pi * t))
            g = 2 * math.pi * i / n + twist * t
            pts.append(a.lerp(e, t) + s * (o * math.cos(g)) + u * (o * math.sin(g)))
        b.add(vm.tube(pts, r * q.uniform(.88, 1.1), sides), PAINT, rule, at=at, local=local, color=flat(WIRES[i % len(WIRES)]))


# ------------------------------------------------------------------ legs

def leg(b, name, side):
    thigh, shin = b.leg(name, -.45, -.84)
    knee = vm.split(thigh, shin, -.45, .10)
    bundle(b, knee, name, (0, .03, 0), (0, -.85, .004), 7, .0195, (.048, .027), 5.2 * side, 4 + side, 15)
    b.add(vm.ellipsoid(.050, .056, .052, 10, 6), STEEL_I, knee, at=name, local=tr(0, -.45, .012))
    b.add(vm.moved(vm.cylinder(.021, .021, .122, 10, .004), tr(-.061, 0, 0) @ rot(z=-90)), COPPER, knee, at=name, local=tr(0, -.45, .012))
    b.add(vm.torus(.044, .012, 12, 5), COPPER, shin, at=name, local=tr(0, -.800, .004))
    # A polished black shoe with a sole, a heel and laces.
    f = -.92
    b.add(vm.loft([(f + .022, .050, .118, 2.5, 0, .044), (f + .040, .054, .124, 2.5, 0, .044), (f + .066, .051, .104, 2.3, 0, .030), (f + .092, .044, .064, 2.1, 0, .006),
                   (f + .118, .044, .050, 2, 0, -.002)], 16, cap0=0, cap1=.2), SHOE, shin, at=name)
    b.add(vm.ellipsoid(.048, .034, .056, 12, 7), SHOE, shin, at=name, local=tr(0, f + .046, .112))
    b.add(vm.loft([(f, .052, .124, 2.6, 0, .046), (f + .022, .057, .130, 2.6, 0, .046)], 16, cap0=0, cap1=0), PLAIN, shin, at=name, color=flat("0C0D10"))
    b.add(k.bar(.088, .030, .060), PLAIN, shin, at=name, local=tr(0, f + .015, -.052), color=flat("0C0D10"))
    for i in range(3):
        b.add(k.bar(.046, .006, .008), PLAIN, shin, at=name, local=tr(0, f + .092 - .012 * i, .046 + .018 * i) @ rot(x=30), color=flat("5C6068"))


# ------------------------------------------------------------------ coat

def skirt_pt(deg, t, off=0.0):
    """On the coat skirt, hips space: deg round it (0 front, 90 its left), t waist to hem."""
    a = math.radians(deg)
    fold = (math.cos(a * 6 + .5) + .45 * math.cos(a * 11 + 2)) * .013 * t ** 1.3
    rx, rz = .168 + .150 * t ** .95 + fold + off, .132 + .158 * t ** .95 + fold + off
    return Vector((math.sin(a) * rx, .115 - .60 * t + .010 * math.cos(2 * a) * t, math.cos(a) * rz))


def coat_rule(b, thighs):
    hips, q = b.bone("hips"), {n: b.bone("_coat_" + n) for n in "lrb"}

    def rule(co):
        deg = math.degrees(math.atan2(co[0], co[2]))          # 0 front, 90 left, +-180 back
        down = smoothstep(.09, -.10, co[1])
        back = smoothstep(72, 168, abs(deg))
        low = smoothstep(-.02, -.42, co[1]) * .42 * (1 - back)
        side = "l" if deg > 0 else "r"
        out = {hips: 1 - down, q["b"]: down * back, q[side]: down * (1 - back) * (1 - low), thighs[0 if deg > 0 else 1]: down * (1 - back) * low}
        return {m: w for m, w in out.items() if w > .001}
    return rule


def skirt(b, thighs):
    rule = coat_rule(b, thighs)
    a0, a1, cols, rows = 21.0, 339.0, 49, 9
    fold = lambda i: lerp(a0, a1, i / (cols - 1))
    g = [[skirt_pt(fold(i), m / (rows - 1)) for m in range(rows)] for i in range(cols)]
    out, _ = k.shell(g, .014)
    _, lining = k.shell([[c[m] for m in (0, 2, 4, 6, 8)] for c in g[::2]], .015)
    dark = k.srgb("BFA98A") / k.srgb("FFFFFF")

    def grime(co):
        t = smoothstep(-.28, -.50, co[1])
        return tuple(lerp(1.0, float(c), t) for c in dark)
    b.add(out, COAT, rule, at="hips", color=grime)
    b.add(lining, PLAIN, rule, at="hips", color=k.fade(WINE_DK, WINE, .05, -.4, 1))
    # Hem stitching, front edges turned back in wine, a vent up the back.
    b.add(vm.tube([skirt_pt(fold(i), .945, .001) for i in range(0, cols)], .0038, 3), PLAIN, rule, at="hips", color=flat("8E7550"))
    for deg, s in ((a0, 1), (a1, -1)):
        flap = [[skirt_pt(deg + s * q * (.6 + 1.5 * t), t, .006 + .004 * math.sin(q / 9 * math.pi)) for t in (0, .2, .4, .6, .8, .985)] for q in (0, 4.5, 9)]
        b.add(k.shell(flap, .007)[0], PLAIN, rule, at="hips", color=flat(WINE))
    b.add(vm.tube([skirt_pt(180, t, .002) for t in (.42, .56, .7, .85, .995)], .0050, 4), PLAIN, rule, at="hips", color=flat("6B5638"))
    # Slanted pocket flaps.
    for s in (-1, 1):
        c, r = skirt_pt(66 * s, .30, .010), skirt_pt(66 * s, .30, .2)
        b.add(k.plate(k.chamfered(.105, .036, .008), .012, .004), COAT, rule, at="hips", local=k.place(c, r - c) @ rot(z=-16 * s), flat=True)
    # Loose taps from under the belt to below the hem, copper clips on their ends.
    for i, (deg, col, end) in enumerate(((70, GREEN, 1.02), (106, YELLOW, 1.10), (-74, GREEN, 1.06), (-104, RED, 1.10), (150, RED, 1.04), (-158, YELLOW, 1.12))):
        pts = [skirt_pt(deg + 3 * math.sin(3 * t + i), t, .016 + .010 * t) for t in (.02, .22, .42, .62, .82, end)]
        b.add(vm.tube(pts, .0105, 5), PAINT, rule, at="hips", color=flat(col))
        p, d = pts[-1], (pts[-1] - pts[-2]).normalized()
        b.add(vm.tube([p - d * .012, p + d * .012, p + d * .052, p + d * .082], .012, 6, [.012, .017, .014, .006]), COPPER, rule, at="hips")


def coat(b, hips, torso, uppers):
    waist = vm.split(torso, hips, .10, .12)

    def rule(co):
        arm = smoothstep(.165, .235, abs(co[0])) * smoothstep(.40, .56, co[1]) * .55
        w = {m: v * (1 - arm) for m, v in waist(co).items()}
        w[uppers[0 if co[0] > 0 else 1]] = arm
        return {m: v for m, v in w.items() if v > .001}
    b.add(BODY.mesh(28, cap0=0, cap1=None), COAT, rule, at="torso")
    # The double-breasted front laps over to its left: a panel and its edge.
    ys = [.47, .40, .33, .26, .19, .12]
    b.add(BODY.sheet([-6, -10, -14, -17, -20, -22], [44, 42, 40, 38, 36, 35], ys, .013, .012, 7)[0], COAT, rule, at="torso")
    for y in (.345, .265, .185):
        for deg in (-9, 26):
            p, n = BODY.around(deg, y, .014)
            b.add(vm.ellipsoid(.0170, .0085, .0170, 10, 5), PLAIN, rule, at="torso", local=k.place(p, n) @ rot(x=90), color=flat(BELT))
    # Wine lapels, peaked, and the gun flaps under them.
    for s in (-1, 1):
        lapel = [(.012, .395), (.070, .455), (.150, .520), (.112, .560), (.098, .600), (.055, .640), (.046, .560), (.030, .470)]
        flapp = [(.090, .420), (.196, .448), (.206, .520), (.182, .580), (.110, .570)]
        for pts, lift, role, col in ((lapel, .024, PAINT, WINE), (flapp, .013, COAT, None)):
            o = [(x * s, y) for x, y in pts][::s]

            def lie(co, lift=lift):
                p, n = BODY.on(co.x, co.y, lift)
                return p + n * co.z
            b.add(vm.deform(k.plate(o, .012, .004), lie), role, rule, at="torso", color=flat(col) if col else None)
        # Epaulettes with a brass button and a strip of team light.
        m = tr(.166 * s, .652, 0) @ rot(z=-24 * s)
        b.add(k.block(.112, .016, .060, .005), COAT, rule, at="torso", local=m, flat=True)
        b.add(k.block(.080, .010, .018, .003), "team", rule, at="torso", local=m @ tr(.010 * s, .011, 0), ao=False)
        b.add(vm.ellipsoid(.012, .008, .012, 8, 4), PLAIN, rule, at="torso", local=m @ tr(-.044 * s, .006, 0), color=flat(BRASS))
    # Storm cape across the shoulder blades.
    b.add(BODY.sheet([96, 98, 100, 104, 110], [264, 262, 260, 256, 250], [.618, .56, .49, .42, .375], .017, .012, 15)[0], COAT, rule, at="torso")
    # Belt, buckle and the long loose end.
    b.add(vm.band(.066, .126, .177, .139, 2.35, .022, 28), PAINT, waist, at="torso", color=flat(BELT))
    p, n = BODY.around(-7, .096, .019)
    m = k.place(p, n)
    b.add(vm.merge(*[vm.moved(k.block(x, y, .012, .003), tr(q, w, 0)) for x, y, q, w in ((.090, .014, 0, .034), (.090, .014, 0, -.034), (.014, .080, -.038, 0), (.014, .080, .038, 0), (.060, .010, .006, 0))]),
          PAINT, waist, at="torso", local=m, color=flat(BRASS), flat=True)
    end = [Vector((.045, .098, .150)), Vector((.085, .085, .160)), Vector((.112, .030, .176)), Vector((.108, -.055, .205)), Vector((.118, -.120, .222))]
    pts = j.along(end, 9)
    b.add(vm.ribbon(pts, [(.25, .1, 1)] * 10, .046, .010), PAINT, vm.blend((vm.rigid(hips), lambda co: 1.0)), at="hips", color=flat(BELT))
    # The recorder's strap: over the right shoulder, down the back.
    path = [Vector((.236, .055, .055)), Vector((.150, .190, .145)), Vector((.035, .350, .180)), Vector((-.085, .520, .170)), Vector((-.142, .640, .070)), Vector((-.142, .652, -.030)),
            Vector((-.075, .560, -.165)), Vector((.060, .330, -.160)), Vector((.195, .110, -.100))]
    pts = j.along(path, 30)
    nrm = [Vector((p.x, max(0, p.y - .55) * 4.5, p.z)).normalized() for p in pts]
    b.add(vm.ribbon(pts, nrm, .040, .010), PAINT, waist, at="torso", color=flat(BELT))


def collar(b, torso):
    """Turned up, tallest behind the head, open at the throat."""
    def pt(deg, v, off=0.0):
        a = math.radians(deg)
        c = math.cos(a)
        tall = .175 * (.66 - .34 * c)
        r = .100 + .058 * v ** 1.2 + off
        return Vector((math.sin(a) * (r + .004), .628 + tall * v, c * (r - .004) - .012))
    g = [[pt(lerp(38, 322, i / 26), v) for v in (0, .2, .45, .72, 1)] for i in range(27)]
    out, _ = k.shell(g, .013)
    _, inn = k.shell([[c[m] for m in (0, 2, 4)] for c in g], .014)
    b.add(out, COAT, torso, at="torso")
    b.add(inn, PLAIN, torso, at="torso", color=flat(WINE))


# ------------------------------------------------------------------ head

def washer(r0, r1, z0, z1, segs=40):
    """A flat ring facing +Z, from radius r0 to r1."""
    return vm.moved(vm.lathe([(r0, z0), (r1, z0), (r1, z1), (r0, z1), (r0, z0)], segs, cap0=False, cap1=False), rot(x=90))


def sector(r0, r1, a, w0, w1, z0, z1):
    """A spoke of a reel: an arc piece at angle a (degrees), w0 wide at r0, w1 at r1."""
    pts = []
    for i in range(6):
        g = math.radians(a + lerp(-w1 / 2, w1 / 2, i / 5))
        pts.append((math.sin(g) * r1, math.cos(g) * r1))
    for i in range(6):
        g = math.radians(a + lerp(w0 / 2, -w0 / 2, i / 5))
        pts.append((math.sin(g) * r0, math.cos(g) * r0))
    return vm.moved(vm.slab(pts[::-1], z1 - z0, 0), tr(0, 0, (z0 + z1) / 2))


def head(b, torso):
    h, dial, reel = b.bone("head"), b.bone("_dial"), b.bone("_reel")

    def neck(co):
        t = smoothstep(.02, .24, co[1])
        return {torso: 1 - t, h: t}
    bundle(b, neck, "head", (0, -.10, -.012), (0, .30, .0), 8, .0185, (.054, .040), 2.4, 21, 8)
    # The housing behind the reel, its cooling ribs and a strip of team light.
    b.add(vm.moved(vm.lathe([(.0, -.105), (.098, -.105), (.128, -.088), (.136, -.060), (.136, -.024), (.0, -.024)], 24), rot(x=90)), PAINT, dial, at="_dial", color=flat(BOX))
    b.add(vm.moved(vm.torus(.120, .012, 24, 5), tr(0, 0, -.092) @ rot(x=90)), COPPER, dial, at="_dial")
    b.add(vm.moved(vm.torus(.1385, .0085, 28, 5), tr(0, 0, -.046) @ rot(x=90)), "team", dial, at="_dial", ao=False)
    b.add(vm.merge(*[vm.moved(k.block(.110 - abs(i) * .012, .012, .010, .002), tr(0, .026 * i, -.107)) for i in (-2, -1, 0, 1, 2)]), PLAIN, dial, at="_dial", color=flat(BOX_LT), flat=True)
    # The reel: back flange, tape pack, front flange with three windows.
    R = .255
    b.add(vm.moved(vm.lathe([(.0, -.022), (R - .003, -.022), (R, -.018), (R, -.010), (R - .003, -.006), (.0, -.006)], 44), rot(x=90)), STEEL_I, reel, at="_reel", flat=True)
    b.add(vm.moved(vm.lathe([(.05, -.008), (.196, -.008), (.196, .030), (.05, .030)], 36), rot(x=90)), PLAIN, reel, at="_reel", color=flat(TAPE), flat=True)
    for r in (.132, .164):
        b.add(washer(r, r + .0045, .030, .0312, 24), PLAIN, reel, at="_reel", color=flat(TAPE_LT), flat=True)
    b.add(vm.moved(vm.lathe([(.214, .030), (R - .003, .030), (R, .034), (R, .042), (R - .003, .046), (.214, .046), (.214, .030)], 44, cap0=False, cap1=False), rot(x=90)), STEEL_I, reel, at="_reel", flat=True)
    b.add(washer(.066, .112, .030, .0485, 28), STEEL, reel, at="_reel", flat=True, ao=False)
    for i in range(3):
        a = 120 * i
        b.add(sector(.100, .222, a, 58, 40, .0315, .0475), STEEL, reel, at="_reel", flat=True, ao=False)
        # Printed footage marks, so the turn can be read from the game camera.
        for m in range(5):
            g = a - 13 + 6.5 * m
            b.add(k.bar(.0045, .026 if m == 2 else .016, .003), PLAIN, reel, at="_reel", local=rot(z=-g) @ tr(0, .194, .0485), color=flat("3A3E46"), ao=False)
        b.add(vm.moved(vm.cylinder(.0105, .0085, .006, 8), tr(math.sin(math.radians(a)) * .128, math.cos(math.radians(a)) * .128, .047) @ rot(x=90)), COPPER, reel, at="_reel")
    # One spoke carries a wine label.
    b.add(sector(.146, .176, 0, 26, 26, .046, .0492), PLAIN, reel, at="_reel", color=flat(WINE), flat=True)
    # The eye: a camera barrel at the hub, a lens and two rings of green light.
    b.add(vm.moved(vm.lathe([(.086, .020), (.086, .070), (.082, .082), (.074, .088), (.064, .086), (.060, .066)], 26, cap1=False), rot(x=90)), STEEL_I, dial, at="_dial")
    b.add(vm.moved(vm.torus(.0865, .0045, 26, 4), tr(0, 0, .052) @ rot(x=90)), PLAIN, dial, at="_dial", color=flat(BOX))
    b.add(vm.moved(vm.ellipsoid(.066, .022, .066, 20, 8), tr(0, 0, .062) @ rot(x=90)), PLAIN, dial, at="_dial", color=flat("101A14"))
    b.add(vm.moved(vm.cylinder(.030, .026, .008, 18, .002), tr(0, 0, .081) @ rot(x=90)), LENS, dial, at="_dial", ao=False)
    b.add(vm.moved(vm.torus(.047, .0060, 24, 5), tr(0, 0, .078) @ rot(x=90)), LENS, dial, at="_dial", ao=False)
    # The red light on its stalk.
    b.add(vm.tube([(.075, .110, -.055), (.128, .185, -.050), (.150, .240, -.034), (.150, .258, -.020)], .009, 6), PLAIN, dial, at="_dial", color=flat(BOX_LT))
    b.add(vm.cylinder(.017, .015, .018, 10, .003), COPPER, dial, at="_dial", local=tr(.150, .254, -.018))
    b.add(vm.ellipsoid(.0185, .0215, .0185, 10, 8), REC, dial, at="_dial", local=tr(.150, .277, -.018), ao=False)


# ------------------------------------------------------------------ back

def strip(pts, width, n, twist=0.0, start=0.0):
    """A thin tape along a curve, turning by `twist` radians on the way."""
    p = j.along(pts, n)
    nrm = []
    for i in range(n + 1):
        d = (p[min(i + 1, n)] - p[max(i - 1, 0)]).normalized()
        base = Vector((1, 0, 0)).cross(d).normalized()
        a = start + twist * i / n
        nrm.append(base * math.cos(a) + d.cross(base) * math.sin(a))
    return vm.ribbon(p, nrm, width, .008)


def back(b, torso):
    mount, spool, air = b.bone("_spool_mount"), b.bone("_spool"), b.bone("_aerial")
    b.add(k.block(.250, .330, .090, .012), PAINT, torso, at="torso", local=tr(0, .372, -.186), color=flat(BOX), flat=True)
    b.add(k.block(.120, .018, .012, .003), "team", torso, at="torso", local=tr(0, .548, -.214) @ rot(x=-40), ao=False)
    for s in (-1, 1):
        b.add(k.bar(.030, .012, .060), PLAIN, torso, at="torso", local=tr(.128 * s, .250, -.190), color=flat(BOX_LT))
        b.add(k.block(.046, .012, .012, .002), "team", torso, at="torso", local=tr(.090 * s, .204, -.200), ao=False)
    turn = rot(x=90) @ rot(z=180)
    flange = lambda r, z0, z1: vm.moved(vm.lathe([(0, z0), (r - .003, z0), (r, z0 + .003), (r, z1 - .003), (r - .003, z1), (0, z1)], 36), turn)
    out = rot(y=180)          # faces backward
    b.add(vm.moved(vm.lathe([(0, .0), (.212, .0), (.215, .003), (.215, .009), (.212, .012), (0, .012)], 36), out @ rot(x=90) @ tr(0, -.004, 0)), STEEL_I, spool, at="_spool", flat=True)
    b.add(vm.moved(vm.cylinder(.168, .168, .050, 30), out @ rot(x=90) @ tr(0, .006, 0)), PLAIN, spool, at="_spool", color=flat(TAPE), flat=True)
    b.add(vm.moved(vm.lathe([(0, .0), (.212, .0), (.215, .003), (.215, .009), (.212, .012), (0, .012)], 36), out @ rot(x=90) @ tr(0, .054, 0)), STEEL_I, spool, at="_spool", flat=True)
    b.add(vm.moved(vm.lathe([(0, .066), (.046, .066), (.046, .080), (.038, .088), (0, .088)], 14), out @ rot(x=90)), COPPER, spool, at="_spool")
    for i in range(3):
        g = math.radians(120 * i + 30)
        c = tr(math.sin(g) * .122, math.cos(g) * .122, -.0665)
        b.add(vm.moved(vm.cylinder(.036, .036, .003, 14), c @ out @ rot(x=90)), PLAIN, spool, at="_spool", color=flat(TAPE_LT), flat=True)
        b.add(vm.moved(vm.torus(.036, .005, 12, 3), c @ rot(x=90)), COPPER, spool, at="_spool")
        for m in (-10, 0, 10):
            e = g + math.radians(60 + m)
            b.add(k.bar(.005, .024, .003), PLAIN, spool, at="_spool", local=tr(math.sin(e) * .186, math.cos(e) * .186, -.067) @ rot(z=-math.degrees(e)), color=flat("3A3E46"), ao=False)
    b.add(k.block(.05, .05, .05, .006), PLAIN, mount, at="_spool_mount", local=tr(0, 0, .018), color=flat(BOX), flat=True)
    # The loop from the head reel down to the take-up reel.
    h = b.bone("head")
    b.add(strip([(.205, 2.02, .070), (.285, 2.05, -.010), (.312, 1.93, -.130), (.285, 1.72, -.235), (.215, 1.50, -.290), (.150, 1.36, -.290)], .052, 18, .0, 1.35), PAINT,
          lambda co: {h: smoothstep(1.62, 1.98, co[1]), torso: 1 - smoothstep(1.62, 1.98, co[1])}, color=k.fade(TAPE, TAPE_LT, 1.4, 2.05, 1))
    # The loose ends.
    for i, (pts, tw) in enumerate((([(.02, .06, .03), (-.02, -.10, -.03), (-.05, -.24, -.10), (-.03, -.36, -.12), (-.09, -.52, -.20), (-.06, -.68, -.30)], 2.6),
                                   ([(-.02, .05, .03), (.01, -.10, -.05), (.07, -.22, -.09), (.05, -.36, -.13), (.12, -.50, -.24), (.11, -.60, -.33)], -2.9))):
        a, e = b.bone(f"_tails[{i}]"), b.bone(f"_tips[{i}]")
        b.add(strip(pts, .056, 18, tw, 0), PAINT, lambda co, a=a, e=e: {a: 1 - smoothstep(-.22, -.42, co[1]), e: smoothstep(-.22, -.42, co[1])}, at=f"_tails[{i}]", color=k.fade(TAPE_LT, TAPE, -.6, 0, 1))
    # Telescoping aerial, leaning out to its right.
    p = [Vector((0, 0, 0)), Vector((-.050, .24, -.022)), Vector((-.100, .48, -.044)), Vector((-.142, .68, -.062))]
    b.add(vm.cylinder(.022, .018, .050, 10, .004), COPPER, air, at="_aerial", local=tr(0, -.030, 0))
    for (u, v), r in zip(zip(p, p[1:]), (.0125, .0095, .0065)):
        b.add(vm.tube([u, v], r, 7), STEEL_I, air, at="_aerial")
    b.add(vm.ellipsoid(.0165, .0165, .0165, 10, 7), STEEL_I, air, at="_aerial", local=tr(*p[-1]))


# ------------------------------------------------------------------ arms

def arm(b, name, side):
    n = "l" if side > 0 else "r"
    up, fore, hand = b.bone(name), b.bone("_fore_" + n), b.bone("hand_" + n)
    elbow = vm.split(up, fore, -.30, .15)
    rings = [(.055, .020, .026, 2), (.040, .052, .058, 2.1), (.005, .070, .077, 2.2), (-.06, .071, .076, 2.2), (-.14, .067, .071, 2.1), (-.20, .064, .068, 2.1), (-.235, .067, .071, 2.1), (-.262, .061, .067, 2.1),
             (-.285, .066, .070, 2.1), (-.308, .060, .066, 2.1), (-.332, .065, .068, 2.1), (-.37, .060, .063, 2.1), (-.44, .063, .066, 2.1), (-.505, .068, .071, 2.1), (-.522, .070, .073, 2.1)]
    b.add(vm.loft(rings, 14, cap0=.1, cap1=None), COAT, elbow, at=name)
    F = "_fore_" + n
    b.add(vm.band(-.232, -.158, .079, .082, 2.1, .022, 18), PAINT, fore, at=F, color=flat(WINE))
    b.add(vm.moved(vm.torus(.0725, .0095, 18, 5, 1.5), tr(0, -.110, 0)), PLAIN, fore, at=F, color=flat(BELT))
    b.add(k.block(.022, .032, .012, .003), PLAIN, fore, at=F, local=tr(.074 * side, -.110, .012) @ rot(y=90), color=flat(BRASS), flat=True)
    b.add(vm.band(-.162, -.150, .081, .084, 2.1, .014, 18), "team", fore, at=F, ao=False)

    def wrist(co):
        t = smoothstep(-.225, -.275, co[1])
        return {fore: 1 - t, hand: t}
    bundle(b, wrist, F, (0, -.185, 0), (0, -.285, 0), 6, .0135, (.028, .020), 1.5 * side, 30 + side, 4)
    b.add(vm.torus(.026, .009, 12, 5), COPPER, hand, at="hand_" + n, local=tr(0, .006, 0))
    if side > 0:
        b.add(k.open_hand(1, .75, 1.08), PAINT, hand, at="hand_l", color=flat(BLACK))
    else:
        b.add(k.fist(1, .026), PAINT, hand, at="hand_r", local=tr(0, -.045, 0), color=flat(BLACK))


def clamp(b):
    q = b.bone("_clamp")
    along = rot(x=90)             # +Y to the clamp's +Z
    b.add(vm.moved(vm.lathe([(.0, -.095), (.024, -.095), (.031, -.088), (.031, -.072), (.025, -.066), (.025, .062), (.031, .068), (.031, .084), (.024, .092), (.0, .092)], 14), along), PAINT, q, at="_clamp", color=flat(RED))
    b.add(vm.moved(vm.cylinder(.034, .034, .056, 14, .004), tr(0, .028, .118) @ rot(x=0) @ tr(0, -.056, 0)), STEEL_I, q, at="_clamp")
    b.add(vm.moved(vm.cylinder(.014, .014, .070, 8, .003), tr(0, -.035, .118)), COPPER, q, at="_clamp")
    jaw = [(.0, -.035), (.030, -.026), (.072, .030), (.082, .110), (.050, .196), (.016, .214), (.018, .172), (.037, .112), (.030, .052), (.0, .024)]
    for s, n in ((1, "_jaw_l"), (-1, "_jaw_r")):
        w = b.bone(n)
        o = [(x * s - .012 * s, z) for x, z in jaw][::s]
        b.add(vm.moved(k.plate(o, .042, .006), rot(x=90)), STEEL_I, w, at=n, flat=True)
        for i in range(4):
            z = .070 + .030 * i
            x = float(vm.lerp(.034, .036, i / 3)) - .012
            b.add(vm.tube([(x * s, 0, z), ((x - .030) * s, 0, z)], .010, 5, [.011, .001]), COPPER, w, at=n)
    b.add(vm.ellipsoid(.017, .017, .017, 10, 7), LENS, q, at="_clamp", local=tr(0, 0, .176), ao=False)


def recorder(b):
    q = b.bone("_recorder")
    m = tr(.052, -.080, .055) @ rot(y=44)      # its face looks out and forward
    add = lambda bm, role, local=None, **kw: b.add(bm, role, q, at="_recorder", local=m @ local if local is not None else m, **kw)
    add(k.block(.250, .190, .092, .012), PAINT, color=flat(BOX), flat=True)
    add(k.block(.160, .060, .010, .003), SCREEN, tr(-.026, .038, .046), ao=False, flat=True)
    # A little spectrum on the screen.
    for i, y in enumerate((.018, .034, .026, .044, .020, .036, .014)):
        add(k.bar(.010, y, .003), PLAIN, tr(-.086 + .020 * i, .012 + y / 2, .0525), color=flat("17331C"), ao=False)
    add(k.block(.172, .008, .008, .002), "team", tr(-.026, .082, .046), ao=False)
    for i in range(6):
        hot = i == 1
        add(k.block(.030, .044, .026, .004), PLAIN if not hot else REC, tr(-.098 + .037 * i, -.050, .050 - (.005 if hot else 0)) @ rot(x=-12), color=None if hot else flat(KEY), flat=True, ao=not hot)
    add(vm.moved(vm.cylinder(.021, .018, .018, 12, .003), rot(x=90)), PLAIN, tr(.086, .040, .044), color=flat(BRASS))
    add(k.bar(.004, .018, .003), PLAIN, tr(.086, .046, .063), color=flat(BLACK))
    for s in (-1, 1):
        add(k.block(.016, .050, .034, .004), PLAIN, tr(.130 * s, .062, 0), color=flat(BRASS), flat=True)
    add(vm.moved(vm.cylinder(.017, .014, .030, 10, .003), rot(x=90)), COPPER, tr(-.080, -.052, .050) @ tr(-.030, -.022, -.010))


def cord(b):
    """The curly cord, bent along the same curve the model script lays it on."""
    n = 7
    a, e = Vector((.225, -.13, .20)), Vector((-.36, .22, .34))
    sag = min(max(.34 - .22 * (a - e).length, .05), .3)
    mid = (a + e) * .5 + Vector((0, -sag, 0))
    mid.z = max(mid.z, .24) + .04
    c = mid * 2 - (a + e) * .5
    at = lambda t: a.lerp(c, t).lerp(c.lerp(e, t), t)
    turns, per = 19, 7
    N = turns * per
    pts = []
    for i in range(N + 1):
        t = i / N
        d = (at(min(t + .01, 1)) - at(max(t - .01, 0))).normalized()
        s = d.cross(Vector((0, 0, 1))).normalized()
        u = d.cross(s)
        r = .0225 * min(1, i / 9, (N - i) / 9)
        g = 2 * math.pi * i / per
        pts.append(at(t) + s * (r * math.cos(g)) + u * (r * math.sin(g)))
    bones = [b.bone(f"_cord[{i}]") for i in range(n)]
    fine = [(q / 120, at(q / 120)) for q in range(121)]

    def rule(co):
        t = min(fine, key=lambda f: (f[1] - co).length_squared)[0] * (n - 1)
        i = min(int(t), n - 2)
        f = t - i
        return {m: w for m, w in {bones[i]: 1 - f, bones[i + 1]: f}.items() if w > .001}
    b.add(vm.tube(pts, .0072, 4), PLAIN, rule, at="hips", color=flat("4A5160"))


def build(b):
    hips, torso = b.bone("hips"), b.bone("torso")
    leg(b, "leg_l", 1)
    leg(b, "leg_r", -1)
    thighs = (b.bone("leg_l", "thigh"), b.bone("leg_r", "thigh"))
    uppers = (b.bone("arm_l"), b.bone("arm_r"))
    skirt(b, thighs)
    coat(b, hips, torso, uppers)
    collar(b, torso)
    head(b, torso)
    back(b, torso)
    arm(b, "arm_l", 1)
    arm(b, "arm_r", -1)
    clamp(b)
    recorder(b)
    cord(b)
