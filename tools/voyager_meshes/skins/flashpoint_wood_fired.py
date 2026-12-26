"""Wood-Fired (Deep Space): Flashpoint.

The heat suit became a walking pizza oven: a belly of real brick with an arched
mouth, a brick chimney with two clay pots where the stacks were (their flames
come out of the pots), a chef's white sleeves and tall pleated hat, a mustache
on the sealed mask and a checked apron. The right hand holds a long peel with a
pizza on it (`_peel`), and the heat halo is a pizza of its own that only shows
while a spell spins it.
"""

import math

import bmesh
import vm
from skinkit import Skin
from vm import Vector, lerp, rot, smoothstep, tr
from voyagers import flashpoint as fp
from voyagers import o6kit as k

BRICKS = ("B4563C", "A54A33", "C06A48", "9A4430")
MORTAR = "D8C4A6"
CREAM = "F6EFE0"
CRUST, SAUCE, CHEESE = "D9994A", "C23A22", "F3D27A"
WOOD, DARKWOOD = "C08B52", "8A5A32"
IRON = "3B3634"
# How the peel sits in the fist: out to the side and upright over a level arm.
GRIP = rot(y=-27) @ rot(x=-36)


def hexed(n):
    """An uneven but steady number 0..1 for piece `n`."""
    return (math.sin(n * 12.9898) * 43758.5453) % 1.0


def quad_brick(corner, a0, a1, y0, y1, low, high):
    """A brick lying on a surface: corner(angle, y, lift) -> point."""
    bm = bmesh.new()
    v = [bm.verts.new(corner(a, y, d)) for d in (low, high) for a, y in ((a0, y0), (a1, y0), (a1, y1), (a0, y1))]
    for f in ((0, 1, 2, 3), (4, 5, 6, 7), (0, 1, 5, 4), (1, 2, 6, 5), (2, 3, 7, 6), (3, 0, 4, 7)):
        bm.faces.new([v[i] for i in f])
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    return bm


def oven(s):
    """The belly: courses of brick round a mortar core, an arch and a sill."""
    t = s.on("torso")
    mouth = fp.MOUTH
    core = fp.BODY.mesh(32, cap0=.1)
    for v in core.verts:
        d = v.co - mouth
        if d.length < .236:
            v.co = mouth + d.normalized() * .236
    t.add(core, lambda co: k.srgb("2A1D18") if (Vector(co) - mouth).length < .25 else k.srgb(MORTAR))
    rows, y0, high = 8, .175, .074
    n = 0
    for r in range(rows):
        a, c = y0 + r * high, y0 + (r + 1) * high - .011
        count = 20
        for i in range(count):
            n += 1
            mid = 360.0 * (i + (r % 2) * .5) / count
            if 150 < mid % 360 < 210:  # the chimney stands there
                continue
            half = 180.0 / count - 1.0
            if (fp.BODY.around(mid, (a + c) / 2, 0)[0] - mouth).length < .300:
                continue
            bm = quad_brick(lambda g, y, d: fp.BODY.around(g, y, d)[0], mid - half, mid + half, a, c, -.01, .016 + .006 * hexed(n))
            t.add(bm, BRICKS[int(hexed(n * 3) * 4)], flat=True)
    # The arch: wedge bricks round the mouth, a pale keystone on top.
    at = tr(*mouth)
    wedges = 13
    for i in range(wedges):
        key = i == wedges // 2
        g0, g1 = (math.radians(lerp(-46, 226, (i + e) / wedges)) for e in (.05, .95))
        r0, r1 = .226, .306 if not key else .336
        o = [(r1 * math.cos(g0), r1 * math.sin(g0)), (r1 * math.cos((g0 + g1) / 2) * 1.01, r1 * math.sin((g0 + g1) / 2) * 1.01), (r1 * math.cos(g1), r1 * math.sin(g1)),
             (r0 * math.cos(g1), r0 * math.sin(g1)), (r0 * math.cos(g0), r0 * math.sin(g0))]
        c = MORTAR if key else BRICKS[(i * 3) % 4]
        base = k.srgb(c)
        soot = lambda co, base=base: tuple(base * lerp(.28, 1.0, smoothstep(.226, .275, math.hypot(co[0], co[1]))))
        t.add(k.plate(o, .092 if key else .076, .007), soot, at @ tr(0, 0, -.052), flat=True)
    # The sill the pizzas slide out over.
    t.add(k.block(.430, .050, .150, .010), "CDBBA0", tr(0, .222, .345), flat=True)
    t.add(k.block(.300, .012, .120, .003), IRON + "m", tr(0, .252, .352), flat=True)


def chimney(s):
    """One brick stack with two clay pots: the flames sit in them."""
    t = s.on("torso")
    lean = tr(0, .85, -.300) @ rot(x=-6)
    lo, hi = -.62, .285

    def size(y):
        f = smoothstep(lo, hi, y)
        return lerp(.250, .215, f), lerp(.120, .100, f)
    core = vm.loft([(y, *(q - .012 for q in size(y)), 14) for y in (lo, (lo + hi) / 2, hi)], 24, cap0=0, cap1=0)
    t.add(core, MORTAR, lean)
    rows = 11
    step = (hi - lo) / rows
    n = 100
    for r in range(rows):
        y0, y1 = lo + r * step, lo + (r + 1) * step - .012
        for z, count in ((-1, 3), (1, 3)):
            if z > 0 and y1 < -.02:  # behind the shoulders
                continue
            for i in range(count + r % 2):
                n += 1
                w, d = size((y0 + y1) / 2)
                a, c = (max(-1, min(1, (q - (r % 2) * .5) / count * 2 - 1)) for q in (i, i + 1))
                x0, x1 = a * w + .006, c * w - .006
                bm = k.bar(x1 - x0, y1 - y0, .030)
                t.add(bm, BRICKS[int(hexed(n) * 4)], lean @ tr((x0 + x1) / 2, (y0 + y1) / 2, z * (d - .010 + .004 * hexed(n * 7))), flat=True)
        for x in (-1, 1):
            for i in range(1 + r % 2):
                n += 1
                w, d = size((y0 + y1) / 2)
                ln = 2 * d / (1 + r % 2)
                bm = k.bar(.030, y1 - y0, ln - .012)
                t.add(bm, BRICKS[int(hexed(n) * 4)], lean @ tr(x * (w - .010 + .004 * hexed(n * 5)), (y0 + y1) / 2, -d + ln * (i + .5)), flat=True)
    # Stepped cap, a team light under it, and the pots.
    t.add(vm.band(.150, .182, .236, .122, 14, .030, 28), "team", lean)
    t.add(k.block(.490, .040, .262, .008), "C9A98A", lean @ tr(0, hi + .010, 0), flat=True)
    t.add(k.block(.540, .036, .300, .008), "E0CDB0", lean @ tr(0, hi + .046, 0), flat=True)
    for x in (-.16, .16):
        pot = tr(x, 1.250, -.335) @ rot(x=-8)
        prof = [(.098, -.085), (.088, -.070), (.084, -.020), (.100, .004), (.104, .024), (.094, .034), (.078, .024), (.072, -.020)]
        clay = k.fade("C4683F", "4A2A20", -.050, .040, 1)
        t.add(vm.lathe(prof, 18, cap0=False, cap1=False), clay, pot)
        t.add(vm.lathe([(.0, -.012), (.078, -.012)], 14), "var:_vent_mat", pot)
    # An iron damper with its handle and a tally of burnt crusts.
    door = lean @ tr(0, -.330, -.128)
    t.add(k.block(.190, .230, .030, .010), IRON + "m", door, flat=True)
    t.add(vm.torus(.040, .009, 14, 5), WOOD, door @ tr(0, -.030, -.030) @ rot(x=90))
    for i in range(3):
        t.add(k.bar(.120, .014, .012), "var:_vent_mat", door @ tr(0, .040 + .026 * i, -.014), flat=True)


def toque(s):
    """The hat: a band and a pleated crown that flops to one side."""
    h = s.on("_hat", like="head")
    up = tr(0, .062, 0) @ rot(x=-5)
    band = vm.lathe([(.182, .098), (.190, .102), (.194, .215), (.188, .222)], 30, cap0=False, cap1=True)
    h.add(band, CREAM, up)
    h.add(vm.torus(.191, .0085, 30, 5), "E2D6BE", up @ tr(0, .108, 0))
    rows = [(.186, .212, 0), (.214, .240, .3), (.262, .285, 1), (.286, .340, 1), (.284, .395, 1), (.250, .440, .9), (.180, .468, .6), (.090, .478, .3)]
    n = 56
    bm = bmesh.new()
    loops, shade = [], {}
    for r, y, f in rows:
        loop = []
        for i in range(n):
            g = 2 * math.pi * i / n
            fold = math.cos(g * 14)
            q = r * (1 + .050 * f * fold)
            up_ = smoothstep(.25, .48, y)
            p = (q * math.cos(g) + .055 * up_, y - .030 * up_ * math.cos(g) + .010 * f * math.sin(g * 3 + 1), q * math.sin(g) - .030 * up_)
            v = bm.verts.new(p)
            shade[tuple(round(c, 4) for c in v.co)] = .80 + .20 * (fold * .5 + .5) if f > .2 else 1.0
            loop.append(v)
        loops.append(loop)
    for a, c in zip(loops, loops[1:]):
        for i in range(n):
            j = (i + 1) % n
            bm.faces.new((a[i], a[j], c[j], c[i]))
    top = bm.verts.new((.055, .470, -.030))
    for i in range(n):
        bm.faces.new((loops[-1][i], loops[-1][(i + 1) % n], top))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    white = k.srgb(CREAM)
    h.add(bm, lambda co: tuple(white * shade.get(tuple(round(c, 4) for c in co), .9)), up)


def mustache(s):
    h = s.on("head")
    hair, light = k.srgb("5E3119"), k.srgb("9A5A2E")
    for side in (-1, 1):
        for dy, r, ln, c in ((0, .036, 1.0, hair), (-.026, .024, .86, light)):
            pts = [(.004, -.026 + dy, .268), (.060, -.036 + dy, .278), (.122, -.026 + dy * .8, .262), (.172, .010 + dy * .5, .232), (.200, .056 + dy * .3, .206),
                   (.196, .088, .200), (.174, .092, .206)]
            pts = [Vector(p) for p in pts[:5 if ln < 1 else 7]]
            radii = [r * q for q in (.72, 1.0, .92, .66, .42, .28, .16)][:len(pts)]
            h.add(vm.tube([Vector((p.x * side, p.y, p.z)) for p in pts], r, 8, radii), lambda co, c=c: tuple(c))


def pizza(r, seed=0):
    """A pizza `r` wide lying in XZ, top up: (mesh, color) pieces."""
    rim = vm.torus(r * .90, r * .125, 26, 6, .80)
    vm.deform(rim, lambda v: Vector((v.x, v.y * (1 + .3 * math.sin(math.atan2(v.z, v.x) * 7 + seed)), v.z)))
    base = k.srgb(CRUST)
    char = lambda co: tuple(base * (1.0 - .38 * max(0.0, math.sin(math.atan2(co[2], co[0]) * 5 + seed * 2)) * smoothstep(0, r * .09, co[1])))
    out = [(rim, char, None, False),
           (vm.cylinder(r * .90, r * .90, r * .10, 22), CRUST, tr(0, -r * .07, 0), False),
           (vm.cylinder(r * .83, r * .81, r * .05, 22), SAUCE + "n", tr(0, r * .025, 0), False)]
    melt = [(math.cos(2 * math.pi * i / 22) * r * .74 * (1 + .09 * math.sin(i * 2.3 + seed)), math.sin(2 * math.pi * i / 22) * r * .74 * (1 + .09 * math.sin(i * 2.3 + seed))) for i in range(22)]
    out.append((k.plate(melt, r * .05, r * .015), CHEESE + "n", tr(0, r * .085, 0) @ rot(x=-90), False))
    for i in range(7):
        a, q = i * 2.399 + seed, r * (.18 + .46 * math.sqrt((i + .4) / 7))
        out.append((vm.cylinder(r * .135, r * .125, r * .05, 10), "B5321Fn", tr(q * math.cos(a), r * .10, q * math.sin(a)), False))
    for i in range(4):
        a, q = i * 1.7 + 1.0 + seed, r * .38
        leaf = [(-.10 * r, 0), (0, -.055 * r), (.13 * r, 0), (0, .055 * r)]
        out.append((k.plate(leaf, r * .03, .001), "5C7A2En", tr(q * math.cos(a), r * .135, q * math.sin(a)) @ rot(y=i * 77) @ rot(x=-90), True))
    return out


def peel(s):
    """The long wooden peel, on its own pivot in the right fist."""
    p = s.on("_peel")
    # The arm hangs along -Y, so a level forearm holds a rod along Z upright.
    way = GRIP
    p.add(vm.tube([way @ Vector((0, 0, z)) for z in (-.60, -.30, 0, .30, .60)], .019, 8, [.024, .019, .018, .018, .021]), WOOD)
    p.add(vm.ellipsoid(.032, .032, .032, 10, 6), DARKWOOD, way @ tr(0, 0, -.61))
    for z in (.085, -.085):
        p.add(vm.moved(vm.cylinder(.026, .026, .022, 10, .004), tr(0, -.011, 0)), IRON + "m", way @ tr(0, 0, z) @ rot(x=90))
    # The blade faces up and forward, so the pizza shows from the game camera.
    # In here +Z is up the handle and -Y is ahead of the hand.
    blade = way @ tr(0, 0, .60) @ rot(x=90) @ rot(x=-24)
    o = [(-.045, 0), (.045, 0), (.120, .075), (.185, .135), (.195, .300), (.150, .395), (.070, .430), (-.070, .430), (-.150, .395), (-.195, .300), (-.185, .135), (-.120, .075)]
    grain = lambda co: tuple(k.srgb("D7A768") * (.90 + .10 * math.sin(co[0] * 95) * math.cos(co[1] * 9)))
    p.add(k.plate(o, .024, .007), grain, blade, flat=True)
    for bm, c, local, flat in pizza(.155, 1):
        p.add(bm, c, blade @ tr(0, .255, .028) @ rot(x=90) @ (local or tr()), flat=flat)


def apron(s):
    """A red and white checked apron over the thighs."""
    legs = (s.b.leg("leg_l", -.41, -.755)[0], s.b.leg("leg_r", -.41, -.755)[0])
    hips = s.b.bone("_apron")
    here = s.b.mat("hips").inverted() @ s.b.mat("_apron")

    def moves(co):
        co = here @ co
        t = .62 * smoothstep(-.02, -.34, co[1])
        left = smoothstep(-.11, .11, co[0])
        return {hips: 1 - t, legs[0]: t * left, legs[1]: t * (1 - left)}
    pen = s.on("_apron", moves, like="hips")
    cols, rows = 9, 7

    def at(i, j, lift=0.0):
        u, t = i / cols * 2 - 1, j / rows
        w = lerp(.225, .262, t)
        x = u * w
        z = .292 - .085 * u * u + .030 * t + .012 * math.sin(i * 2.1) * t
        return Vector((x, .085 - .400 * t - .012 * t * math.cos(u * 3), z + lift))
    out, back = k.shell([[at(i, j) for j in range(rows + 1)] for i in range(cols + 1)], .014)
    pen.add(vm.merge(out, back), CREAM)
    for i in range(cols):
        for j in range(rows):
            if (i + j) % 2 == 0:
                bm = quad_brick(lambda a, y, d: at(a, y, d), i + .03, i + .97, j + .97, j + .03, -.002, .005)
                pen.add(bm, "BE3A2Cn", flat=True)
    pen.add(vm.tube([at(i, 0, .004) for i in range(cols + 1)], .013, 6), "8E2B22")


def door(s):
    """The iron door, shut over the mouth. No outline: it is hidden at rest."""
    b, d = s.b, .218
    pen = lambda bm, c, local, role="rgb:FFFFFF": b.add(bm, role, b.bone("_door"), at="_door", local=tr(d, 0, 0) @ local, flat=True, color=(lambda co, c=k.srgb(c): tuple(c)))
    o = [(d * math.cos(2 * math.pi * i / 20), d * math.sin(2 * math.pi * i / 20)) for i in range(20)]
    pen(k.plate(o, .026, .008), IRON, tr())
    pen(vm.torus(d - .018, .012, 20, 5), "6B625C", tr(0, 0, .014) @ rot(x=90))
    for i in range(4):  # the grate the fire shows through
        b.add(k.bar(.200 - .030 * abs(i - 1.5), .020, .012), "var:_vent_mat", b.bone("_door"), at="_door", local=tr(d, .060 - .040 * i, .012), flat=True, ao=False)
    pen(vm.tube([(-.150, -.050, .014), (-.150, -.050, .050), (-.150, .050, .050), (-.150, .050, .014)], .011, 6), WOOD, tr(.310, 0, 0))
    for y in (-.090, .090):
        pen(k.bar(.070, .030, .020), "6B625C", tr(-d + .035, y, .010))


def tools(s):
    """A pizza wheel and a ladle on the hoses' pivot."""
    h = s.on("_hoses")
    out = tr(-.085, -.170, -.100)
    h.add(vm.tube([out @ Vector(p) for p in ((0, .02, .02), (0, -.04, 0), (0, -.15, 0))], .017, 7, [.012, .018, .016]), WOOD)
    h.add(vm.moved(vm.cylinder(.062, .062, .008, 18, .002), tr(0, -.004, 0)), "D5D8DCm", out @ tr(0, -.215, 0) @ rot(x=90))
    h.add(vm.moved(vm.cylinder(.016, .016, .020, 8), tr(0, -.010, 0)), IRON + "m", out @ tr(0, -.215, 0) @ rot(x=90))
    out = tr(.090, -.170, -.100)
    h.add(vm.tube([out @ Vector(p) for p in ((0, .03, .02), (0, -.05, 0), (0, -.20, -.004))], .009, 6), "B9BCC0m")
    h.add(vm.lathe([(.0, -.034), (.030, -.026), (.044, -.004), (.046, .006), (.036, .004)], 12, cap1=False), "B9BCC0m", out @ tr(0, -.215, -.030))


def build(b):
    s = Skin(b, __file__)
    towel, stripe = k.srgb("F0E6D2"), k.srgb("B4382C")

    def change(p):
        fn, role = p["by"], p["role"]
        if "mouth" in fn and (role == fp.TILE or role == fp.BLACK or (role == fp.COPPER and p["i"] < 11)):
            return False
        if "arm" in fn and role == fp.SUIT:
            p["role"] = "rgb:F4ECDC+ink"
        elif "arm" in fn and role == fp.TILE:
            p["role"] = "rgb:C4653F+ink"  # roof tiles
        elif "leg" in fn and role == fp.SUIT:
            p["role"] = "rgb:4B5060+ink"
        elif "flap" in fn and role == fp.TILE:
            p["role"], was = "rgb:FFFFFF+ink", p["color"]
            p["color"] = lambda co: tuple((stripe if -.300 < co[1] < -.215 else towel) * (.55 + .45 * min(1.0, was((co[0], 0.0, co[2]))[0])))
    s.body(drop=["pack", "stack", "hoses", "@_halo", 1], change=change)
    oven(s)
    chimney(s)
    toque(s)
    mustache(s)
    apron(s)
    tools(s)
    # The right glove closes round the peel.
    fore = b.arm("arm_r", -.26)[1]
    s.on("arm_r", fore).add(k.fist(1, .012), "trim+ink", tr(0, -.560, 0) @ GRIP @ vm.scl(1.60, 1.45, 1.45))
    peel(s)
    door(s)
    for bm, c, local, flat in pizza(.185, 3):
        # No outline: one would stay behind as a dot while the pizza is hidden.
        paint = c if callable(c) else (lambda co, c=k.srgb(c[:6]): tuple(c))
        b.add(bm, "rgb:FFFFFF", b.bone("_halo"), at="_halo", local=local, flat=flat, color=paint)
