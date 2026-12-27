"""Orrery, The Wound Model (Enchanter, Scions of Time): a school's clockwork
model of the Home system that walks.

Made by Opus 5.6 (Dec 2026): a periwinkle enamel automaton with an ivory
sundial for a face (its gnomon is her nose, two half-moon eyes are lit), a
star globe for a head and a toothed sun wheel turning behind it. A bell of a
chest holds the sun in an armillary cage; below it the waist is bare
clockwork. Enamel petals and brass orbit hoops with little worlds threaded on
them make her skirt, the school's handbell hangs from her belt, and the
winding key that Halcyon turned is still in her back. Her three worlds keep
their own light and sit in desk-globe cradles on brass arms.
"""

import math

import vm
from vm import Vector, lerp, rot, smoothstep, tr
from voyagers import o6kit as k

PAINT = "rgb:FFFFFF+ink"
SOFT = "rgb:FFFFFF"  # small painted pieces, without an outline
BRASS = "rgb:D9A74C+metal"
BRASS_INK = "rgb:D9A74C+metal+ink"
GOLD = "rgb:F3D98A"
SUN = "var:_sun_mat"

ENAMEL, ENAMEL_LOW, DEEP, IVORY, WOOD = "8E72C0", "594288", "35284D", "EFE4CB", "6B4128"

# The bell of the chest (torso space).
CHEST = k.Skin([(.700, .070, .064), (.680, .118, .092), (.640, .160, .116), (.56, .180, .134), (.48, .178, .138), (.40, .156, .124), (.335, .130, .106),
                (.300, .134, .110)], 2.3)
HIP = k.Skin([(.170, .084, .070), (.150, .128, .100), (.115, .158, .120), (.03, .168, .128)], 2.3)


def flat(hexa):
    c = tuple(k.srgb(hexa))
    return lambda co: c


def round_pt(deg, r, z=0.0):
    a = math.radians(deg)
    return Vector((r * math.sin(a), r * math.cos(a), z))


def star(r, pinch=.36, points=4, depth=.006):
    out = []
    for i in range(points * 2):
        a = math.pi * i / points
        q = r if i % 2 == 0 else r * pinch
        out.append((-q * math.sin(a), q * math.cos(a)))
    return vm.slab(out, depth, 0)


def arc(r, a0, a1, n, axis="x"):
    """Points on a circle: degrees from +Z toward +Y (axis x) or round Y."""
    out = []
    for i in range(n):
        a = math.radians(lerp(a0, a1, i / (n - 1)))
        out.append((0, r * math.sin(a), r * math.cos(a)) if axis == "x" else (r * math.sin(a), 0, r * math.cos(a)))
    return out


# ------------------------------------------------------------------ head

DOME = (.140, .148, .142)


def on_dome(yaw, pitch, lift=0.0):
    a, p = math.radians(yaw), math.radians(pitch)
    d = Vector((math.sin(a) * math.cos(p), math.sin(p), math.cos(a) * math.cos(p)))
    q = Vector((d.x * DOME[0], d.y * DOME[1], d.z * DOME[2]))
    n = Vector((d.x / DOME[0], d.y / DOME[1], d.z / DOME[2])).normalized()
    return q + n * lift, n


def head(b):
    h = b.bone("head")

    def add(bm, role, local=None, **kw):
        b.add(bm, role, h, at="head", local=local, **kw)
    # Neck: a spindle with three rings.
    add(vm.cylinder(.036, .036, .13, 10), PAINT, tr(0, -.215, 0), color=flat(DEEP))
    for y, r in ((-.180, .049), (-.152, .051)):
        add(vm.torus(r, .0100, 12, 4), BRASS, tr(0, y, 0))
    # The star globe.
    add(vm.ellipsoid(*DOME, 22, 14), PAINT, color=k.fade(ENAMEL_LOW, ENAMEL, -.13, .09, 1))
    # Its equator, open where the face sits.
    add(k.sweep([(.143 * math.sin(math.radians(a)), -.030, .145 * math.cos(math.radians(a))) for a in range(50, 311, 13)], (0, 1, 0), k.ring_pts(.012, .009, 5)), BRASS)
    for yaw in (90, 180, 270):
        add(vm.tube([on_dome(yaw, p, .002)[0] for p in range(-45, 91, 19)], .0060, 4), BRASS)
    # Constellations in gold: a dipper, a kite and a crown.
    for pts, links in (
            (((108, 46), (124, 36), (138, 24), (158, 22), (152, 4), (132, 4)), ((0, 1), (1, 2), (2, 3), (3, 4), (4, 5), (5, 2))),
            (((-108, 10), (-126, 30), (-146, 14)), ((0, 1), (1, 2))),
            (((-46, 58), (-66, 44), (-72, 22)), ((0, 1), (1, 2))), (((52, 56), (70, 32)), ((0, 1),))):
        for i, (y, p) in enumerate(pts):
            q, n = on_dome(y, p, .003)
            add(star(.017 if i % 3 == 0 else .012, .42), GOLD, k.place(q, n), ao=False, flat=True)
        for i, j in links:
            add(vm.tube([on_dome(lerp(pts[i][0], pts[j][0], t), lerp(pts[i][1], pts[j][1], t), .0015)[0] for t in (0, .5, 1)], .0024, 3), GOLD, ao=False)
    # Ear wheels.
    for s in (-1, 1):
        e = tr(.143 * s, -.030, 0) @ rot(y=90 * s)
        add(vm.cylinder(.044, .034, .020, 12), BRASS, e @ rot(x=90) @ tr(0, -.006, 0), flat=True)
        add(vm.ellipsoid(.020, .020, .012, 8, 6), SOFT, e @ tr(0, 0, .014), color=flat(IVORY))
    # Finial: a spindle with a small brass sun.
    add(vm.lathe([(.034, .138), (.030, .150), (.013, .156), (.010, .176), (.018, .182), (.010, .188), (.007, .206)], 8), BRASS_INK)
    add(vm.ellipsoid(.020, .020, .020, 8, 6), BRASS, tr(0, .216, 0))

    # The sundial face, tipped up a little toward the sky.
    f = tr(0, -.004, .082) @ rot(x=-9)
    q = f @ rot(x=90)
    add(vm.lathe([(.104, -.030), (.130, -.024), (.137, .004), (.131, .022), (.118, .030), (.110, .024)], 26, True, False), BRASS_INK, q)
    add(vm.sphere_patch(.112, -180, 180, 8, 90, 24, 4, ry=.056), SOFT, q @ tr(0, .012, 0), ao=False,
        color=lambda co: tuple(k.srgb("FBEBC8") * (1.0 - .16 * smoothstep(.078, .108, math.hypot(co.x, co.z)))))

    def on_face(x, y, lift=0.0):
        r = min(math.hypot(x, y) / .112, .999)
        return Vector((x, y, .012 + .056 * math.sqrt(1 - r * r) + lift))
    # Hour lines fanned over the rim, long at the quarters, none on the chin.
    for i in range(-4, 5):
        a = i * 30
        big = i % 2 == 0
        p = on_face(*round_pt(a, .090 if big else .094)[:2], .001)
        add(k.bar(.0080 if big else .0050, .026 if big else .016, .006), SOFT, f @ tr(*p) @ rot(z=-a) @ rot(x=-40), color=flat(ENAMEL_LOW), ao=False, flat=True)
    # The gnomon: brows and nose cut from one brass sheet.
    for s in (-1, 1):
        brow = [on_face(x * s, y, .003) for x, y in ((.004, .024), (.020, .041), (.044, .046), (.068, .032))]
        add(vm.tube(brow, .006, 5, [.0070, .0075, .0065, .003]), BRASS, f)
        # Lit half-moon eyes under them.
        lens = [(-.021, .006), (-.018, -.007), (-.010, -.015), (0, -.018), (.010, -.015), (.018, -.007), (.021, .006), (0, .011)]
        p = on_face(.040 * s, .008, .002)
        add(vm.slab([(x * 1.42, y * 1.55 + .001) for x, y in lens], .008, 0), SOFT, f @ tr(p.x, p.y, p.z - .002) @ rot(y=17 * s) @ rot(z=-6 * s), color=flat(DEEP), flat=True, ao=False)
        add(vm.slab(lens, .012, .0015, 1), "core", f @ tr(p.x, p.y, p.z) @ rot(y=17 * s) @ rot(z=-6 * s), ao=False)
    add(vm.tube([on_face(0, .030, .001), on_face(0, .008, .007), on_face(0, -.018, .019), on_face(0, -.028, .012), on_face(0, -.030, -.004)],
                .008, 6, [.0060, .0065, .0095, .0095, .006]), BRASS, f)
    add(vm.tube([on_face(x, y, .001) for x, y in ((-.022, -.056), (-.012, -.062), (0, -.064), (.012, -.062), (.022, -.056))], .003, 4, [.0015, .003, .0034, .003, .0015]),
        SOFT, f, color=flat(ENAMEL_LOW), ao=False)


def halo(b):
    """The sun wheel: a toothed brass rim, a night-sky band with the months on
    it and twelve rays, straight and waved by turns."""
    g = b.bone("_gear")

    def add(bm, role, local=None, **kw):
        b.add(bm, role, g, at="_gear", local=local, **kw)
    add(k.gear(.330, .284, 20, .030, .026, .52), BRASS_INK, flat=True)
    add(k.sweep([round_pt(i * 12, .264) for i in range(30)], (0, 0, 1), [(.009, -.022), (.009, .022), (-.009, .022), (-.009, -.022)], True), SOFT, color=flat(ENAMEL_LOW))
    add(vm.torus(.241, .0085, 28, 4), BRASS, rot(x=90))
    for i in range(12):
        deg = i * 30
        add(star(.021 if i % 3 == 0 else .013, .34 if i % 3 == 0 else .5, 4, .026), GOLD, tr(*round_pt(deg, .264)) @ rot(z=-deg), ao=False, flat=True)
        if i % 2 == 0:
            ray = [(-.020, .06), (.020, .06), (.016, .15), (0, .240), (-.016, .15)]
            add(vm.slab(ray, .014, 0), BRASS, rot(z=-deg), flat=True)
        else:
            pts = [Vector((.011 * math.sin(t * math.pi * 2.6) * (1 - t * .5), lerp(.06, .235, t), 0)) for t in [j / 7 for j in range(8)]]
            add(vm.tube([rot(z=-deg) @ p for p in pts], .008, 4, [lerp(.013, .003, j / 7) for j in range(8)]), BRASS)
    add(vm.lathe([(.075, -.012), (.078, .0), (.060, .012), (.030, .018)], 14), BRASS, rot(x=-90))


# ------------------------------------------------------------------ body

def chest(b, torso, hips):
    waist = vm.split(torso, hips, .17, .16)

    def add(bm, role, local=None, w=torso, **kw):
        b.add(bm, role, w, at="torso", local=local, **kw)
    add(CHEST.mesh(24, cap0=.2, cap1=0), PAINT, color=k.fade(ENAMEL_LOW, ENAMEL, .30, .52, 1))
    # Rolled rim of the bell, and a gold line above it.
    add(k.sweep([CHEST.around(i * 15, .303, .004)[0] for i in range(24)], (0, 1, 0), k.ring_pts(.015, .012, 5), True), BRASS_INK)
    add(vm.tube([CHEST.around(i * 15, .345, .001)[0] for i in range(25)], .0045, 3), GOLD)
    # Brass seams from the collar to the rim, with rivets.
    for deg in (52, 128, -52, -128):
        lean = 10 if abs(deg) < 90 else -10
        s = 1 if deg > 0 else -1
        pts = [CHEST.around(deg + s * lean * math.sin((y - .31) / .36 * math.pi), y, .003)[0] for y in (.665, .61, .54, .46, .38, .315)]
        add(vm.tube(pts, .0070, 4), BRASS)
    # Collar: a turned brass ring with a team light sunk in it.
    add(vm.lathe([(.104, .672), (.110, .684), (.100, .698), (.082, .702)], 18), BRASS_INK)
    add(vm.torus(.080, .0120, 18, 5), "team", tr(0, .708, 0), ao=False)
    add(vm.lathe([(.064, .700), (.064, .718), (.044, .728)], 12), BRASS)

    # The sun in its armillary cage.
    c = tr(0, .48, .125)
    q = c @ rot(x=90)
    add(vm.lathe([(.078, -.03), (.100, -.02), (.106, .006), (.098, .018), (.086, .020), (.080, .008)], 20, False, False), BRASS_INK, q)
    add(vm.cylinder(.084, .084, .010, 16), PAINT, q @ tr(0, -.006, 0), color=flat(DEEP), ao=False)
    b.add(vm.ellipsoid(.066, .066, .066, 14, 9), SUN, torso, at="torso", local=tr(0, .48, .150), ao=False)
    s = tr(0, .48, .146)
    for turn in (38, -38):
        add(vm.tube([rot(z=turn) @ Vector(p) for p in arc(.086, -84, 84, 9)], .0060, 4), BRASS, s)
    add(vm.ellipsoid(.011, .011, .008, 8, 5), BRASS, s @ tr(0, 0, .088))
    # Rays laid on the enamel round it.
    for i in range(12):
        deg, long = i * 30.0, i % 2 == 0
        r0, r1 = .108, (.158 if long else .134)
        a, z = CHEST.on(*(round_pt(deg, r0) + Vector((0, .48, 0)))[:2], .008)
        e, _ = CHEST.on(*(round_pt(deg, r1) + Vector((0, .48, 0)))[:2], .008)
        mid = a.lerp(e, .5)
        mid, _ = CHEST.on(mid.x, mid.y, .009)
        add(vm.ribbon([a, mid, e], [z] * 3, .02, .012, [.022, .013, .002] if long else [.014, .008, .002]), GOLD if long else BRASS)

    # Bare clockwork at the waist: spindle, wheels and the mainspring drum.
    add(vm.cylinder(.046, .046, .19, 14), PAINT, tr(0, .135, 0), w=waist, color=flat(DEEP))
    add(k.gear(.106, .040, 15, .020, .012), BRASS_INK, tr(0, .186, 0) @ rot(x=90), w=waist, flat=True)
    add(vm.lathe([(.060, .202), (.078, .208), (.078, .250), (.060, .256)], 16), PAINT, w=waist, color=flat(IVORY))
    for y in (.220, .240):
        add(vm.torus(.0785, .0055, 14, 4), BRASS, tr(0, y, 0), w=waist)
    add(vm.lathe([(.094, .262), (.098, .270), (.094, .278)], 16), BRASS, w=waist)

    # Back: keyhole plate.
    p, n = CHEST.around(180, .40, .0)
    add(vm.lathe([(.060, -.02), (.062, .006), (.050, .014), (.030, .016)], 14), BRASS_INK, k.place(p, n) @ rot(x=90))


def key(b):
    """The winding key: shaft along -Z, a butterfly bow of two eyes."""
    q = b.bone("_key")

    def add(bm, role, local=None, **kw):
        b.add(bm, role, q, at="_key", local=local, **kw)
    add(vm.cylinder(.017, .015, .15, 10), BRASS_INK, tr(0, 0, .035) @ rot(x=-90))
    add(vm.torus(.021, .007, 12, 5), BRASS, tr(0, 0, -.022) @ rot(x=90))
    for s in (-1, 1):
        # A leaf with a round eye.
        ring = []
        for i in range(14):
            a = 2 * math.pi * i / 14
            r = .062 * (1 + .16 * math.cos(a))
            ring.append((s * (.080 + r * 1.12 * math.cos(a)), r * 1.22 * math.sin(a) * (1 + .22 * math.cos(a)), -.115))
        add(k.sweep(ring, (0, 0, 1), k.ring_pts(.012, .014, 6), True), BRASS_INK)
    add(vm.ellipsoid(.026, .034, .020, 10, 7), BRASS, tr(0, 0, -.115))


def leg_rule(b, thighs, base, hips):
    """Skirt weights: the hoops' own pivot, handing over to the thighs lower down in front."""
    def rule(co):
        front = lerp(.30, 1.0, smoothstep(-.6, .7, co.z / (math.hypot(co.x, co.z) + 1e-6)))
        leg = smoothstep(-.02, -.40, co.y) * .62 * front
        left = smoothstep(-.12, .12, co.x)
        top = smoothstep(-.04, .06, co.y)
        out = {hips: (1 - leg) * top, base: (1 - leg) * (1 - top), thighs[0]: leg * left, thighs[1]: leg * (1 - left)}
        return {i: w for i, w in out.items() if w > 0}
    return rule


def skirt(b, hips, thighs):
    hoops = b.bone("_hoops")
    rule = leg_rule(b, thighs, hoops, hips)

    def add(bm, role, local=None, w=hips, **kw):
        b.add(bm, role, w, at="hips", local=local, **kw)
    add(HIP.mesh(20, cap0=.2, cap1=.5), PAINT, color=k.fade(ENAMEL_LOW, ENAMEL, -.05, .12, 1))
    # Belt: team light all round between brass rails.
    add(vm.band(.066, .104, .176, .136, 2.3, .022, 24), "team", ao=False)
    for y in (.058, .112):
        add(k.sweep([HIP.around(i * 15, y, .008)[0] for i in range(24)], (0, 1, 0), k.ring_pts(.010, .010, 4), True), BRASS)

    def prof(t):
        """Radii and height down the skirt, t 0 at the belt, 1 at the last hoop."""
        return lerp(.176, .312, t ** .92), lerp(.138, .300, t ** .85), lerp(.050, -.400, t)

    def at(deg, t, off=0.0):
        rx, rz, y = prof(t)
        a = math.radians(deg)
        return Vector((math.sin(a) * (rx + off), y, math.cos(a) * (rz + off)))
    # Eight enamel petals, an ivory star at the heart of each.
    for i in range(8):
        c = 22.5 + 45 * i
        g = []
        for u in range(5):
            v = u / 2 - 1
            col = []
            for j in range(6):
                t = (0, .3, .55, .78, .92, 1)[j]
                half = 22.0 * (1 - t ** 2.6) ** .7 + .4
                p = at(c + v * half, .42 * t, .012 + .010 * (1 - v * v) + .012 * t * t)
                col.append(p)
            g.append(col)
        out, lining = k.shell(g, .008)
        add(out, PAINT, w=rule, color=k.fade(ENAMEL_LOW, ENAMEL, .02, -.10, 1))
        add(lining, SOFT, w=rule, color=flat(DEEP))
        edge = [Vector(p) for p in g[0]] + [Vector(p) for p in reversed(g[-1])]
        add(vm.tube(edge, .0070, 3), BRASS, w=rule)
        p = at(c, .20, .025)
        add(star(.022, .30, 4, .008), GOLD, k.place(p, Vector((p.x, .02, p.z))), w=rule, flat=True, ao=False)
    # Ribs and three orbit hoops, the last one a flat rail.
    for i in range(8):
        add(vm.tube([at(45 * i, t) for t in (.30, .50, .75, 1.0)], .0095, 4), BRASS, w=rule)
    for t, r in ((.54, .0100), (.78, .0100)):
        add(k.sweep([at(i * 15, t) for i in range(24)], (0, 1, 0), k.ring_pts(r, r, 4), True), BRASS, w=rule)
    add(k.sweep([at(i * 12, 1.0) for i in range(30)], (0, 1, 0), k.ring_pts(.017, .009, 6), True), BRASS_INK, w=rule)
    # Little painted worlds threaded on the hoops.
    for deg, t, r, col in ((14, .78, .030, "D98A4E"), (74, 1.0, .036, IVORY), (161, 1.0, .030, "B7A2EE"), 
                           (248, 1.0, .028, "D98A4E"), (292, .78, .027, "B7A2EE"), (338, 1.0, .034, "B7A2EE")):
        m = tr(*at(deg, t)) @ rot(y=deg)
        add(vm.ellipsoid(r, r, r, 10, 7), PAINT, m, w=rule, color=flat(col))
        add(vm.torus(r * 1.0, .0050, 10, 3), SOFT, m @ rot(z=16), w=rule, color=flat(DEEP))


def bell(b):
    q = b.bone("_bell")
    m = tr(.022, 0, .028)

    def add(bm, role, local=m, **kw):
        b.add(bm, role, q, at="_bell", local=local, **kw)
    add(vm.torus(.014, .004, 10, 4), BRASS, m @ rot(x=90))
    add(vm.lathe([(.010, -.012), (.016, -.024), (.012, -.050), (.017, -.072), (.012, -.084)], 8), PAINT, color=flat(WOOD))
    add(vm.lathe([(.012, -.082), (.030, -.092), (.036, -.120), (.044, -.146), (.060, -.160), (.058, -.168)], 12), BRASS_INK)
    add(vm.torus(.040, .0045, 12, 3), GOLD, m @ tr(0, -.134, 0))
    add(vm.ellipsoid(.013, .013, .013, 8, 6), PAINT, m @ tr(0, -.176, 0), color=flat(DEEP))


# ------------------------------------------------------------------ limbs

def leg(b, name, s):
    thigh, shin = b.leg(name, -.49, -.88)
    knee = vm.split(thigh, shin, -.49, .10)

    def add(bm, role, w, local=None, **kw):
        b.add(bm, role, w, at=name, local=local, **kw)
    # A turned thigh: dark spindle under an enamel shell.
    add(vm.loft([(-.02, .044, .046, 2), (-.30, .040, .042, 2), (-.49, .036, .038, 2), (-.60, .036, .038, 2)], 8, cap0=0, cap1=0), PAINT, knee, color=flat(DEEP))
    add(vm.loft([(-.09, .058, .062, 2.2), (-.13, .070, .076, 2.2), (-.24, .070, .076, 2.2), (-.36, .056, .060, 2.2), (-.395, .052, .056, 2.2)], 12, cap0=.2, cap1=0),
        PAINT, thigh, color=k.fade(ENAMEL_LOW, ENAMEL, -.40, -.18, 1))
    for y, r in ((-.398, .054),):
        add(vm.torus(r, .0100, 12, 4), BRASS, thigh, tr(0, y, 0))
    # Knee: an axle with a wheel on each end.
    add(vm.ellipsoid(.050, .052, .052, 10, 8), BRASS_INK, knee, tr(0, -.49, .004))
    for e in (-1, 1):
        add(vm.cylinder(.036, .028, .018, 10), BRASS, knee, tr(.042 * e, -.49, .004) @ rot(z=-90 * e), flat=True)
    # Greave, flared at the knee, with a gold star line down the front.
    add(vm.loft([(-.545, .050, .054, 2.2), (-.560, .066, .072, 2.2), (-.66, .064, .068, 2.2), (-.78, .050, .053, 2.2), (-.865, .042, .045, 2.2)], 14, cap0=.1, cap1=0),
        PAINT, shin, color=k.fade(ENAMEL_LOW, ENAMEL, -.86, -.62, 1))
    add(vm.torus(.066, .0085, 14, 4), BRASS, shin, tr(0, -.558, 0) @ vm.scl(1, 1, 1.09))
    add(vm.ribbon([(0, -.60, .074), (0, -.70, .068), (0, -.84, .052)], [(0, .05, 1)] * 3, .012, .008, [.022, .012, .004]), GOLD, shin)
    add(vm.torus(.045, .0105, 12, 4), BRASS, shin, tr(0, -.872, 0))
    # A pointed, heeled shoe.
    add(vm.loft([(-.945, .044, .100, 2.4, 0, .040), (-.925, .050, .106, 2.4, 0, .038), (-.895, .046, .072, 2.2, 0, .014), (-.868, .040, .044, 2.1, 0, .0)],
                14, cap0=0, cap1=0), PAINT, shin, color=flat(DEEP))
    add(vm.loft([(-.970, .046, .108, 2.4, 0, .042), (-.944, .050, .112, 2.4, 0, .042)], 14, cap0=0, cap1=0), BRASS_INK, shin)
    add(vm.sphere_patch(.050, -80, 80, 4, 80, 8, 3, ry=.034, rz=.074, center=(0, -.944, .080)), BRASS, shin)


def arm(b, name, hand, s):
    upper, fore = b.arm(name, -.32)
    elbow = vm.split(upper, fore, -.32, .10)

    def add(bm, role, w, local=None, **kw):
        b.add(bm, role, w, at=name, local=local, **kw)
    # Shoulder: a half globe with its meridians.
    add(vm.ellipsoid(.062, .062, .062, 10, 7), BRASS_INK, upper, tr(0, -.004, 0))
    g = tr(.014 * s, .006, 0) @ rot(z=-24 * s)
    add(vm.lathe([(.088, -.012), (.092, .010), (.084, .044), (.060, .074), (.026, .090)], 16), PAINT, upper, g, color=k.fade(ENAMEL_LOW, ENAMEL, -.02, .06, 1))
    add(vm.torus(.090, .0095, 16, 4), BRASS, upper, g @ tr(0, -.008, 0))
    for y in (0, 90):
        add(vm.tube([(r * math.cos(math.radians(y)), h, r * math.sin(math.radians(y))) for r, h in
                     ((-.093, .012), (-.086, .044), (-.062, .075), (-.026, .092), (.026, .092), (.062, .075), (.086, .044), (.093, .012))], .0055, 3), BRASS, upper, g)
    add(vm.ellipsoid(.014, .014, .014, 6, 5), GOLD, upper, g @ tr(0, .096, 0))
    # Upper arm: a slim spindle with turned rings.
    add(vm.loft([(-.03, .034, .034, 2), (-.32, .030, .030, 2), (-.42, .030, .030, 2)], 8, cap0=0, cap1=0), PAINT, elbow, color=flat(DEEP))
    add(vm.lathe([(.034, -.085), (.049, -.100), (.050, -.165), (.040, -.225), (.034, -.240)], 12), PAINT, upper, color=flat(ENAMEL))
    for y, r in ((-.090, .043), (-.242, .037)):
        add(vm.torus(r, .0085, 12, 4), BRASS, upper, tr(0, y, 0))
    add(vm.ellipsoid(.042, .042, .042, 10, 7), BRASS_INK, elbow, tr(0, -.32, 0))
    add(vm.cylinder(.032, .025, .016, 10), BRASS, elbow, tr(.034 * s, -.32, 0) @ rot(z=-90 * s), flat=True)
    # Gauntlet: wide and scalloped at the elbow, close at the wrist.
    h = b.bone(hand)
    rows = []
    for i in range(15):
        a = 2 * math.pi * i / 14
        peak = max(0.0, math.cos(a) * s) ** 2
        rows.append([(math.cos(a) * r * 1.0, y + peak * up, math.sin(a) * r) for y, r, up in ((.035, .036, 0), (.075, .040, 0), (.140, .052, 0), (.205, .064, .014), (.235, .070, .045))])
    out, lining = k.shell(rows, .007)
    b.add(out, PAINT, h, at=hand, color=k.fade(ENAMEL_LOW, ENAMEL, .06, .18, 1))
    b.add(lining, SOFT, h, at=hand, color=flat(DEEP))
    b.add(vm.tube([r[-1] for r in rows], .0075, 4), BRASS, h, at=hand)
    b.add(vm.torus(.0405, .0095, 12, 4), BRASS, h, at=hand, local=tr(0, .040, 0))
    b.add(vm.torus(.0545, .0055, 14, 3), GOLD, h, at=hand, local=tr(0, .140, 0))
    b.add(k.open_hand(s, .8 if s > 0 else 1.15, 1.08), BRASS_INK, h, at=hand, local=tr(0, .020, 0))
    if s < 0:
        # The spell light: a glass world resting in the curl of the fingers.
        o = tr(.046, -.078, .006)
        b.add(vm.ellipsoid(.046, .046, .046, 12, 8), "var:_hand_mat", h, at=hand, local=o, ao=False)
        b.add(vm.torus(.049, .0055, 14, 3), BRASS, h, at=hand, local=o @ rot(z=28))


# ------------------------------------------------------------------ worlds

def worlds(b):
    """Arms, cradles and surface paint; the lit spheres are the model's own."""
    for i in range(3):
        node = "_planets[%d]" % i
        w = b.bone(node)
        r, size = .6 + i * .17, .1 - i * .015

        def add(bm, role, local=None, **kw):
            b.add(bm, role, w, at=node, local=local, **kw)
        c = tr(0, 0, r)
        ring = size + .026
        # The arm: a turned rod, a wheel part way, a forked cradle.
        add(vm.tube([(0, 0, .05), (0, 0, .30), (0, 0, r - ring)], .0125, 7, [.016, .0135, .0105]), BRASS)
        for z, q in ((r - ring - .016, .020), (.31, .022)):
            add(vm.cylinder(q, q * .8, .014, 8), BRASS, tr(0, 0, z) @ rot(x=90))
        add(vm.lathe([(.010, -.026), (.024, -.016), (.030, 0), (.024, .016), (.010, .026)], 10), SOFT, tr(0, 0, lerp(.30, r - ring, .52)) @ rot(x=90), color=flat(IVORY))
        add(vm.tube(arc(ring, 82, 278, 12), .0095, 5), BRASS_INK, c)
        for e in (-1, 1):
            add(vm.cylinder(.011, .008, .034, 6), BRASS, c @ tr(0, (ring + .008) * e, 0) @ rot(x=0 if e < 0 else 180))

        def belt(lat, wide, color, tilt=0.0):
            la, lb = lat - wide, lat + wide
            pts = [(math.cos(math.radians(a)) * (size + .0025), math.sin(math.radians(a)) * (size + .0025)) for a in (la, (la + lb) / 2, lb)]
            add(vm.lathe(pts, 18, False, False), SOFT, c @ rot(x=tilt), color=flat(color), ao=False)

        def land(yaw, pitch, rx, ry, color):
            d = rot(y=yaw) @ rot(x=-pitch)
            add(vm.moved(vm.ellipsoid(rx, ry, .006, 8, 4), tr(0, 0, size)), SOFT, c @ d, color=flat(color), ao=False)
        if i == 0:
            # A banded giant with a storm.
            for lat, wide, color in ((52, 6, "6E5BB0"), (24, 5, "8E78D2"), (-8, 7, "6E5BB0"), (-38, 5, "8E78D2"), (-62, 6, "5A4A96")):
                belt(lat, wide, color, 12)
            land(40, -10, .030, .017, "F0C9A0")
            land(215, 20, .024, .013, "F0C9A0")
        elif i == 1:
            # The amber world and its two rings.
            for lat, wide, color in ((38, 7, "B5662F"), (-2, 6, "C97E42"), (-42, 8, "B5662F")):
                belt(lat, wide, color, 20)
            for r0, r1, color in ((.108, .128, IVORY), (.133, .148, "C08A4C")):
                add(vm.lathe([(r0, -.003), (r1, -.003), (r1, .003), (r0, .003), (r0, -.003)], 24, False, False), PAINT if r1 > .14 else SOFT, c @ rot(x=20, z=8), color=flat(color))
        else:
            # A cratered violet world with an ice cap and a moon on a wire.
            add(vm.sphere_patch(size + .003, -180, 180, 58, 90, 12, 2), SOFT, c, color=flat(IVORY), ao=False)
            for yaw, pitch, q in ((20, 12, .020), (75, -25, .016), (140, 15, .022), (-60, -12, .024), (-120, 22, .015), (-160, -30, .018)):
                land(yaw, pitch, q, q, "6A4FA8")
            m = Vector((.072, .030, .096))
            add(vm.tube([(0, -size - .02, 0), (.050, -.075, .066), (.074, -.020, .098), tuple(m)], .0032, 4), BRASS, c)
            add(vm.ellipsoid(.022, .022, .022, 8, 6), PAINT, c @ tr(*m), color=flat(IVORY))


def build(b: vm.Build):
    hips, torso = b.bone("hips"), b.bone("torso")
    for p in ("1/1", "2/1", "3/1"):
        b.keep_part(p)
    leg(b, "leg_l", 1)
    leg(b, "leg_r", -1)
    chest(b, torso, hips)
    skirt(b, hips, (b.leg("leg_l", -.49, -.88)[0], b.leg("leg_r", -.49, -.88)[0]))
    bell(b)
    key(b)
    arm(b, "arm_l", "hand_l", 1)
    arm(b, "arm_r", "hand_r", -1)
    head(b)
    halo(b)
    worlds(b)
