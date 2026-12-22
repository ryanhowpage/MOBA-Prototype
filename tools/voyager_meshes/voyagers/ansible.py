"""Ansible, The Paired Signal (Enchanter, Drifter): a comms rig that learned
to talk back.

Made by Opus 5.6 (Dec 2026): two quantum relays out of a dead buoy, wired
into a portable rig. Everything about her comes in pairs joined by a line:
the two lights in her visor, the signal line on her chest, the two relays
that circle her, one half cream and one half violet. Violet plate over a dark
frame, cream casings from the buoy, copper connectors. Her crew's leftovers
are still on her: a radio front with a dial and a speaker, a patch bay and a
cable drum on the pack, a rotary dial on the left arm, the old call handset
on its curly cord, and an ochre Drifter cloth stitched with code. The right
hand points with two glowing fingers; the dish stands open behind her head.
"""

import math

import vm
from vm import Vector, lerp, rot, scl, smoothstep, tr
from voyagers import o6kit as k

PAINT = "rgb:FFFFFF+ink"
MATTE = "rgb:FFFFFF"
COPPER = "rgb:E39A5C+metal"
COPPER_INK = "rgb:E39A5C+metal+ink"
GLOW = "tint"
VISOR = "var:_visor_mat"
HAND = "var:_hand_mat"
DISH = "var:_dish_mat"


def flat(h):
    c = tuple(k.srgb(h))
    return lambda co: c


VIOLET, PLUM, CREAM = flat("9A62B8"), flat("4B2D5C"), flat("EDE3CF")
FRAME, GLASS, STEEL = flat("2B2638"), flat("120E1C"), flat("6B6580")
CLOTH, ROLL, LINING = flat("D9A041"), flat("B27C2C"), flat("6E4A22")

HEAD = k.Skin([(.172, .030, .034), (.156, .078, .084), (.120, .122, .130), (.070, .146, .156), (.010, .147, .158), (-.050, .130, .144), (-.100, .100, .114), (-.138, .064, .076)], 2.25)
CHEST = k.Skin([(.705, .118, .098), (.685, .160, .120), (.635, .194, .138), (.56, .202, .147), (.48, .187, .141), (.40, .160, .126), (.345, .143, .114)], 2.45)
PELVIS = k.Skin([(.145, .134, .108), (.08, .155, .122), (.0, .165, .126), (-.07, .140, .112), (-.125, .098, .088)], 2.4)


def panel(skin, a0, a1, lo, hi, lift, thick, cols=11, rows=4, n=0):
    """A plate lying on a skin from angle a0 to a1, its bottom and top edges
    functions of the angle's share u (-1..1). Returns (plate, its edge)."""
    g = []
    for i in range(cols):
        u = -1 + 2 * i / (cols - 1)
        a = lerp(a0, a1, i / (cols - 1))
        g.append([skin.around(a, lerp(hi(u), lo(u), j / (rows - 1)), lift)[0] for j in range(rows)])
    out, _ = k.shell(g, thick)
    edge = [c[0] for c in g] + g[-1][1:] + [c[-1] for c in reversed(g[:-1])] + list(reversed(g[0][:-1]))
    return out, edge


def ring(skin, y, lift, step=15):
    return [skin.around(a, y, lift)[0] for a in range(0, 360, step)]


def drum(r0, r1, h, segs=16):
    """A plain short cylinder along +Y (cheap)."""
    return vm.lathe([(r0, 0), (r1, h)], segs)


def side(s):
    """Turns a piece built along +Y to point out sideways (s = 1 left)."""
    return rot(z=-90 * s)


def helix(path, r, turns, per=7):
    """A curly cord round a path (list of points)."""
    pts = [Vector(p) for p in path]
    n = turns * per
    out = []
    for i in range(n + 1):
        t = i / n * (len(pts) - 1)
        j = min(int(t), len(pts) - 2)
        f = t - j
        p = [pts[max(j - 1, 0)], pts[j], pts[j + 1], pts[min(j + 2, len(pts) - 1)]]
        c = .5 * (2 * p[1] + (p[2] - p[0]) * f + (2 * p[0] - 5 * p[1] + 4 * p[2] - p[3]) * f * f + (3 * p[1] - p[0] - 3 * p[2] + p[3]) * f ** 3)
        d = (p[2] - p[1]).normalized()
        x = d.cross(Vector((0, 0, 1))).normalized()
        y = d.cross(x)
        a = 2 * math.pi * i / per
        q = r * min(1.0, i / 4, (n - i) / 4)
        out.append(c + (x * math.cos(a) + y * math.sin(a)) * q)
    return out


# ------------------------------------------------------------------ head

def head(b, torso):
    h = b.bone("head")
    b.add(HEAD.mesh(24, cap0=.2, cap1=None), PAINT, h, at="head", color=VIOLET)
    # The visor: smoked glass that narrows toward the ears, a cream rim.
    lo, hi = lambda u: -.018 + .022 * u * u, lambda u: .086 - .020 * u * u
    glass, edge = panel(HEAD, -74, 74, lo, hi, .007, .012, 13, 4)
    b.add(glass, MATTE, h, at="head", color=GLASS, ao=False)
    b.add(vm.tube(edge + edge[:1], .0095, 5), MATTE, h, at="head", color=CREAM)
    # Two lights joined by a line: the pair.
    for s in (-1, 1):
        p, n = HEAD.around(27 * s, .036, .010)
        b.add(vm.ellipsoid(.027, .027, .010, 14, 6), VISOR, h, at="head", local=k.place(p, n), ao=False)
        b.add(vm.moved(vm.torus(.0385, .0040, 16, 4), rot(x=90)), VISOR, h, at="head", local=k.place(p, n), ao=False)
        b.add(vm.tube([HEAD.around(a * s, .036, .011)[0] for a in (43, 52, 62)], .0042, 4), VISOR, h, at="head", ao=False)
    b.add(vm.tube([HEAD.around(a, .036, .012)[0] for a in range(-24, 25, 8)], .0065, 6), VISOR, h, at="head", ao=False)
    # A cream mouthpiece with speaker slots.
    mouth, edge = panel(HEAD, -40, 40, lambda u: -.108 + .030 * u * u, lambda u: -.036, .012, .016, 11, 4)
    b.add(mouth, PAINT, h, at="head", color=CREAM)
    for i in range(5):
        p, n = HEAD.around(-20 + 10 * i, -.067, .013)
        b.add(k.bar(.0085, .044 - .007 * abs(i - 2), .006), MATTE, h, at="head", local=k.place(p, n), color=GLASS, flat=True)
    for s in (-1, 1):
        p, n = HEAD.around(33 * s, -.056, .012)
        b.add(vm.ellipsoid(.0065, .0065, .005, 8, 4), COPPER, h, at="head", local=k.place(p, n))
    # A cream cable duct over the crown, clamped in copper.
    crest = [(0, .098, .146), (0, .138, .112), (0, .168, .052), (0, .176, -.015), (0, .158, -.082), (0, .110, -.136), (0, .045, -.162), (0, -.020, -.160)]
    w = [.6, .85, 1, 1, 1, 1, .9, .7]
    b.add(k.sweep(crest, (1, 0, 0), [k.chamfered(.056 * f, .030, .010) for f in w]), PAINT, h, at="head", color=CREAM, flat=True)
    for i in (2, 4, 6):
        p, q = Vector(crest[i]), Vector(crest[i + 1]) - Vector(crest[i - 1])
        b.add(k.sweep([p - q.normalized() * .007, p + q.normalized() * .007], (1, 0, 0), k.chamfered(.064, .042, .010)), COPPER, h, at="head", flat=True)
    # Seams from the crown to the ears.
    for s in (-1, 1):
        b.add(vm.tube([HEAD.around(s * a, y, .001)[0] for a, y in ((158, .115), (140, .098), (118, .080), (104, .060))], .0038, 4), MATTE, h, at="head", color=PLUM)
        b.add(vm.tube([HEAD.around(s * a, y, .001)[0] for a, y in ((104, -.015), (125, -.050), (150, -.070), (172, -.074))], .0038, 4), MATTE, h, at="head", color=PLUM)
        # Ear drums, like a pair of headphones.
        m = tr(.132 * s, .022, -.006) @ side(s)
        b.add(vm.lathe([(.066, 0), (.070, .010), (.070, .032), (.060, .042)], 14), PAINT, h, at="head", local=m, color=PLUM)
        b.add(vm.lathe([(.060, .040), (.058, .052), (.044, .052), (.040, .043)], 14, False, False), MATTE, h, at="head", local=m, color=CREAM)
        b.add(vm.moved(vm.torus(.034, .0060, 14, 4), tr(0, .044, 0)), GLOW, h, at="head", local=m, ao=False)
        b.add(vm.lathe([(.024, .040), (.022, .054), (.012, .060)], 10), COPPER, h, at="head", local=m)
    # The whip antenna on a spring, its tip in the team color.
    b.add(k.block(.030, .040, .034, .005), COPPER_INK, h, at="head", local=tr(.160, .098, -.008) @ rot(z=-8), flat=True)
    b.add(vm.tube(helix([(.163, .115, -.008), (.169, .150, -.010), (.175, .180, -.012)], .0125, 4, 6), .0040, 4), COPPER, h, at="head")
    b.add(vm.tube([(.162, .112, -.008), (.176, .185, -.012), (.194, .29, -.020), (.206, .385, -.034)], .006, 5, [.0085, .0075, .0065, .0055]), MATTE, h, at="head", color=CREAM)
    b.add(vm.ellipsoid(.025, .029, .025, 12, 8), "team", h, at="head", local=tr(.208, .402, -.037), ao=False)
    b.add(vm.moved(vm.torus(.0225, .0045, 12, 4), tr(.206, .381, -.034) @ rot(z=-7)), COPPER, h, at="head")
    # A cable from the right ear down to the pack.

    def loose(co):
        t = smoothstep(-.06, -.17, co[1])
        return {h: 1 - t, torso: t}
    b.add(vm.tube([(-.170, -.020, -.030), (-.200, -.058, -.075), (-.192, -.115, -.130), (-.150, -.160, -.180), (-.110, -.185, -.215)], .0085, 6), PAINT, loose, at="head", color=flat("D9A041"))
    b.add(vm.lathe([(.013, -.012), (.013, .016)], 8), COPPER, h, at="head", local=tr(-.166, -.016, -.027) @ rot(x=-40, z=50))


# ------------------------------------------------------------------ body

def body(b, hips, torso):
    # A dark column with rubber ribs between chest and hips. Swap turns her
    # chest right round, so each piece follows one bone, like a turntable: a
    # blend would wring the waist to nothing.
    b.add(vm.loft([(.11, .124, .098, 2.2), (.24, .108, .088, 2.2), (.37, .122, .098, 2.2)], 16, cap0=None, cap1=None), PAINT, hips, at="torso", color=FRAME)
    for i, y in enumerate((.178, .211, .244, .277, .310)):
        r = (.128, .120, .116, .119, .126)[i]
        b.add(vm.moved(vm.torus(r, .0140, 14, 3), scl(1, 1, .82)), MATTE, hips if i < 3 else torso, at="torso", local=tr(0, y, 0), color=STEEL if i % 2 else PLUM)

    b.add(CHEST.mesh(24, cap0=None, cap1=.05), PAINT, torso, at="torso", color=VIOLET)
    # Team light round the hem of the chest, between copper rails.
    b.add(k.sweep(ring(CHEST, .372, .006), (0, 1, 0), [(.020, -.009), (.020, .009), (-.020, .009), (-.020, -.009)], True), "team", torso, at="torso", ao=False)
    b.add(k.sweep(ring(CHEST, .344, .003), (0, 1, 0), k.ring_pts(.010, .011, 4), True), COPPER_INK, torso, at="torso")
    b.add(k.sweep(ring(CHEST, .399, .004), (0, 1, 0), k.ring_pts(.0065, .009, 3), True), COPPER, torso, at="torso")

    # The radio front: a cream casing with a dark channel down the middle.
    front, edge = panel(CHEST, -54, 54, lambda u: .418 + .050 * u * u, lambda u: .672 - .048 * abs(u) ** 2.2, .013, .020, 13, 5)
    b.add(front, PAINT, torso, at="torso", color=CREAM)
    chan, edge = panel(CHEST, -9.5, 9.5, lambda u: .432, lambda u: .654, .017, .012, 5, 6)
    b.add(chan, MATTE, torso, at="torso", color=GLASS, ao=False)
    b.add(vm.tube(edge + edge[:1], .0050, 4), COPPER, torso, at="torso")
    b.add(vm.tube([CHEST.around(0, lerp(.468, .618, i / 5), .021)[0] for i in range(6)], .0055, 5), GLOW, torso, at="torso", ao=False)
    for y in (.462, .624):
        p, n = CHEST.around(0, y, .019)
        b.add(vm.ellipsoid(.0145, .0145, .009, 12, 6), GLOW, torso, at="torso", local=k.place(p, n), ao=False)
    # Tuning dial on her left.
    p, n = CHEST.on(.098, .575, .013)
    m = k.place(p, n)
    q = m @ rot(x=90)
    b.add(vm.lathe([(.040, -.006), (.042, .008), (.034, .012), (.031, .004)], 20, False, False), COPPER_INK, torso, at="torso", local=q)
    b.add(vm.lathe([(.033, .004), (.0, .0045)], 20, False, False), MATTE, torso, at="torso", local=q, color=GLASS, ao=False)
    for i in range(7):
        a = math.radians(-105 + 35 * i)
        b.add(k.bar(.0032, .007, .003), MATTE, torso, at="torso", local=m @ tr(.025 * math.sin(a), .025 * math.cos(a), .005) @ rot(z=-math.degrees(a)), color=CREAM, flat=True, ao=False)
    b.add(k.bar(.0050, .030, .004), GLOW, torso, at="torso", local=m @ rot(z=-38) @ tr(0, .009, .007), flat=True, ao=False)
    b.add(vm.ellipsoid(.0065, .0065, .005, 8, 4), COPPER, torso, at="torso", local=m @ tr(0, 0, .007))
    # Two switches under it, two marks for the pair under the speaker.
    for i in range(2):
        p, n = CHEST.on(.076 + .034 * i, .500, .014)
        m = k.place(p, n)
        b.add(k.block(.020, .028, .010, .003), MATTE, torso, at="torso", local=m, color=PLUM, flat=True)
        b.add(k.bar(.007, .013, .013), COPPER, torso, at="torso", local=m @ tr(0, .005 - .010 * i, .008), flat=True)
        p, n = CHEST.on(-.076 - .034 * i, .500, .014)
        b.add(vm.ellipsoid(.0105, .0105, .004, 12, 4), MATTE, torso, at="torso", local=k.place(p, n), color=(VIOLET, PLUM)[i])
    # Speaker slots on her right.
    for i in range(4):
        p, n = CHEST.on(-.097, .606 - .0205 * i, .0135)
        b.add(k.bar(.066 - (.012 if i in (0, 3) else 0), .0095, .006), MATTE, torso, at="torso", local=k.place(p, n), color=GLASS, flat=True)
    # Flank vents and seams.
    for s in (-1, 1):
        for i in range(3):
            p, n = CHEST.around(88 * s, .505 - .030 * i, .001)
            b.add(k.bar(.060 - .008 * i, .011, .010), MATTE, torso, at="torso", local=k.place(p, n), color=PLUM, flat=True)
        # Pack straps over the shoulders.
        st = [(.150, .590, None), (.143, .640, None), (.134, .680, .098), (.130, .706, .045), (.130, .712, -.020), (.130, .695, -.085), (.130, .650, -.130)]
        pts, nrm = [], []
        for x, y, z in st:
            if z is None:
                p, n = CHEST.on(x, y, .024)
            else:
                p, n = Vector((x, y, z)), Vector((0, max(.15, 1 - abs(z) * 6), z * 8)).normalized()
            pts.append(Vector((p.x * s, p.y, p.z)))
            nrm.append(Vector((n.x * s, n.y, n.z)))
        b.add(vm.ribbon(pts, nrm, .040, .012), PAINT, torso, at="torso", color=PLUM)
        b.add(k.block(.050, .026, .014, .004), COPPER, torso, at="torso", local=k.place(pts[0], nrm[0]), flat=True)
    # The ribbed collar: three rings, wider than her jaw.
    b.add(vm.lathe([(.150, .672), (.140, .700), (.110, .706), (.098, .690)], 16, False, True), PAINT, torso, at="torso", color=FRAME)
    for r, y, c in ((.156, .686, CREAM), (.150, .711, VIOLET), (.142, .734, CREAM)):
        b.add(vm.moved(vm.torus(r, .0145, 22, 5), scl(1, .95, .90)), PAINT if c is VIOLET else MATTE, torso, at="torso", local=tr(0, y, .002), color=c)
    b.add(vm.lathe([(.082, .690), (.074, .740)], 16, False, False), MATTE, torso, at="torso", color=FRAME)


def pack(b, torso):
    c = tr(0, .515, -.205)
    b.add(k.block(.270, .275, .125, .020), PAINT, torso, at="torso", local=c, color=CREAM, flat=True)
    for s in (-1, 1):
        b.add(k.block(.036, .310, .146, .010), PAINT, torso, at="torso", local=c @ tr(.142 * s, 0, 0), color=VIOLET, flat=True)
        for y in (-.115, .115):
            b.add(vm.ellipsoid(.009, .009, .006, 8, 4), COPPER, torso, at="torso", local=c @ tr(.142 * s, y, -.074))
    # Team light across the top of the back.
    b.add(k.block(.190, .034, .016, .005), "team", torso, at="torso", local=c @ tr(0, .098, -.066), flat=True, ao=False)
    # Patch bay: six sockets and two loops of cable between them.
    b.add(k.block(.212, .150, .014, .005), MATTE, torso, at="torso", local=c @ tr(0, -.020, -.064), color=PLUM, flat=True)
    at = lambda i, j: Vector((-.070 + .070 * i, .018 - .068 * j, -.072))
    for i in range(3):
        for j in range(2):
            b.add(vm.moved(vm.torus(.0165, .0050, 10, 3), rot(x=90)), COPPER, torso, at="torso", local=c @ tr(*at(i, j)))
            b.add(k.bar(.013, .013, .004), MATTE, torso, at="torso", local=c @ tr(*at(i, j)), color=GLASS, flat=True)
    for a, e, col, sag in (((0, 0), (2, 1), flat("D9A041"), .030), ((1, 0), (2, 0), VIOLET, .055)):
        p, q = at(*a), at(*e)
        out = Vector((0, 0, -.034))
        mid = (p + q) / 2 + out * 1.3 + Vector((0, -sag, 0))
        b.add(vm.tube([p, p + out * .8, p.lerp(mid, .55) + out * .5, mid, q.lerp(mid, .55) + out * .5, q + out * .8, q], .0070, 5), PAINT, torso, at="torso", local=c, color=col)
        for z in (p, q):
            b.add(vm.moved(drum(.011, .010, .024, 6), rot(x=-90)), MATTE, torso, at="torso", local=c @ tr(*z), color=CREAM)
    # Her right: a drum of copper line. Her left: spare antenna rods.
    m = tr(-.162, .470, -.205) @ side(-1)
    for y in (0, .044):
        b.add(vm.lathe([(.066, 0), (.068, .004), (.066, .010)], 14), PAINT, torso, at="torso", local=m @ tr(0, y, 0), color=PLUM)
    b.add(vm.lathe([(.049, .008), (.054, .018), (.048, .027), (.054, .036), (.049, .046)], 14, False, False), COPPER, torso, at="torso", local=m)
    b.add(vm.lathe([(.020, .052), (.016, .062)], 10), COPPER, torso, at="torso", local=m)
    for i, (z, top) in enumerate(((-.170, .235), (-.205, .275), (-.240, .205))):
        b.add(vm.tube([(.176, .385, z), (.176, .52, z), (.176, .46 + top, z)], .0085, 6, [.0105, .0085, .0060]), PAINT, torso, at="torso", color=(CREAM, STEEL, CREAM)[i])
        b.add(vm.ellipsoid(.0105, .0105, .0105, 8, 5), COPPER, torso, at="torso", local=tr(.176, .465 + top, z))
    for y in (.430, .560):
        b.add(k.block(.026, .020, .112, .004), COPPER_INK, torso, at="torso", local=tr(.174, y, -.205), flat=True)


def bowl_paint(co):
    """Cream, going violet toward the middle."""
    t = smoothstep(.17, .05, math.hypot(co.x, co.z))
    return tuple(k.srgb("EDE3CF") * (1 - t) + k.srgb("B48ACB") * t)


def dish(b, torso):
    d = b.bone("_dish")
    # The hinge on the pack, then a bent arm to the back of the bowl.
    for s in (-1, 1):
        b.add(k.block(.018, .070, .050, .005), PAINT, torso, at="_dish", local=tr(.034 * s, -.032, 0), color=PLUM, flat=True)
    b.add(vm.moved(drum(.022, .022, .092, 14), tr(-.046, 0, 0) @ rot(z=-90)), COPPER_INK, d, at="_dish")
    b.add(vm.tube([(0, 0, 0), (-.004, .070, -.085), (-.018, .150, -.165), (-.030, .200, -.190)], .015, 8, [.018, .016, .015, .018]), PAINT, d, at="_dish", color=STEEL)
    m = tr(-.035, .245, -.160) @ rot(z=7) @ rot(x=52)
    prof = [(.030, 0), (.075, .0055), (.120, .0145), (.165, .0275), (.210, .0445), (.255, .066)]
    b.add(vm.lathe([(r + .003, y - .012) for r, y in prof], 24, True, False), PAINT, d, at="_dish", local=m, color=VIOLET)
    bowl = vm.lathe(prof, 24, True, False)
    if sum(f.normal.y for f in bowl.faces) < 0:
        vm.bmesh.ops.reverse_faces(bowl, faces=bowl.faces)
    b.add(bowl, MATTE, d, at="_dish", local=m, color=bowl_paint)
    b.add(vm.torus(.258, .0125, 36, 5), DISH, d, at="_dish", local=m @ tr(0, .067, 0), ao=False)
    b.add(vm.torus(.132, .0050, 20, 4), DISH, d, at="_dish", local=m @ tr(0, .021, 0), ao=False)
    # Umbrella ribs, front and back.
    for i in range(8):
        r = rot(y=45 * i + 22.5)
        b.add(vm.tube([(0, y + .001, x) for x, y in prof[1::2]], .0045, 3), MATTE, d, at="_dish", local=m @ r, color=PLUM)
        b.add(vm.tube([(0, y - .015, x) for x, y in prof[::2]] + [(0, .060, .264)], .0070, 4, [.010, .008, .007, .006]), MATTE, d, at="_dish", local=m @ r, color=CREAM)
        b.add(k.bar(.022, .034, .020), COPPER, d, at="_dish", local=m @ r @ tr(0, .062, .266), flat=True)
    b.add(vm.lathe([(.046, -.034), (.052, -.014), (.040, .002)], 14), COPPER_INK, d, at="_dish", local=m)
    # The feed: three struts to a horn with a light in it.
    for i in range(3):
        a = 2 * math.pi * (i + .5) / 3
        b.add(vm.tube([(.165 * math.sin(a), .028, .165 * math.cos(a)), (.020 * math.sin(a), .148, .020 * math.cos(a))], .0055, 4), MATTE, d, at="_dish", local=m, color=PLUM)
    b.add(vm.lathe([(.034, .118), (.026, .140), (.024, .170), (.012, .178)], 10), COPPER, d, at="_dish", local=m)
    b.add(vm.ellipsoid(.025, .020, .025, 12, 6), GLOW, d, at="_dish", local=m @ tr(0, .114, 0), ao=False)


def relay(b, name, s):
    """One of the pair: her glowing particle in a gimbal, half a casing on
    the outside and an emitter that faces its twin. s = 1 for the left."""
    b.keep_part(name)
    o = b.bone(name)
    shell = CREAM if s > 0 else VIOLET
    b.add(vm.torus(.116, .0095, 22, 4), COPPER, o, at=name, local=rot(x=90))
    # The casing: a cap with three claws round the light.
    m = side(s)
    b.add(vm.lathe([(.060, .082), (.071, .092), (.058, .120), (.030, .134)], 16, False, True), PAINT, o, at=name, local=m, color=shell)
    b.add(vm.lathe([(.060, .083), (.0, .090)], 16, False, False), MATTE, o, at=name, local=m, color=PLUM)
    b.add(vm.moved(vm.torus(.069, .0055, 16, 4), tr(0, .096, 0)), COPPER, o, at=name, local=m)
    for i in range(3):
        a = rot(y=30 + 120 * i)
        b.add(vm.tube([(.068, .092, 0), (.095, .050, 0), (.104, .0, 0), (.096, -.040, 0)], .007, 5, [.011, .010, .008, .004]), MATTE, o, at=name, local=m @ a, color=shell)
    b.add(vm.tube([(0, .130, 0), (0, .152, 0), (0, .205, 0)], .0045, 5, [.012, .006, .004]), COPPER, o, at=name, local=m)
    # The emitter toward the other half.
    b.add(vm.lathe([(.034, -.106), (.026, -.122), (.012, -.146)], 12), COPPER, o, at=name, local=m)


# ------------------------------------------------------------------ hips

def hip_gear(b, hips, thigh_l):
    b.add(PELVIS.mesh(16, cap0=.15, cap1=.12), PAINT, hips, at="hips", color=PLUM)
    b.add(k.sweep(ring(PELVIS, .118, .010), (0, 1, 0), k.chamfered(.040, .022, .006), True), PAINT, hips, at="hips", color=FRAME, flat=True)
    p, n = PELVIS.around(-6, .118, .020)
    b.add(k.block(.056, .050, .014, .005), COPPER_INK, hips, at="hips", local=k.place(p, n), flat=True)
    b.add(k.bar(.030, .024, .006), MATTE, hips, at="hips", local=k.place(p, n) @ tr(0, 0, .007), color=PLUM, flat=True)
    # Plates on the hips and a cream one low in front.
    for a0, a1, lo, hi, c in ((-128, -56, lambda u: -.055 + .055 * u * u, lambda u: .088, VIOLET), (-20, 20, lambda u: -.105 + .090 * abs(u), lambda u: .086, CREAM), (152, 208, lambda u: -.070 + .070 * u * u, lambda u: .086, VIOLET)):
        out, _ = panel(PELVIS, a0, a1, lo, hi, .010, .014, 9, 4)
        b.add(out, PAINT, hips, at="hips", color=c)
    # Two pouches on the belt behind.
    for a in (-112, -146):
        p, n = PELVIS.around(a, .085, .030)
        m = k.place(p, n)
        b.add(k.block(.066, .078, .046, .008), PAINT, hips, at="hips", local=m, color=flat("5B4326"), flat=True)
        b.add(k.block(.072, .032, .052, .006), MATTE, hips, at="hips", local=m @ tr(0, .026, .002), color=LINING, flat=True)
        b.add(vm.ellipsoid(.008, .008, .006, 8, 4), COPPER, hips, at="hips", local=m @ tr(0, .012, .028))

    # The Drifter cloth: tied in front, long over the left leg.
    pv = b.bone("_wrap")

    def rule(co):
        w = smoothstep(.02, -.30, co[1]) * .68 * smoothstep(-.02, .10, co[0])
        return {pv: 1 - w, thigh_l: w}

    def surf(u, t, off=0.0):
        """u 0..1 from the knot in front round the left to the back, t down."""
        a = lerp(-24, 188, u)
        long = .15 + .30 * math.sin(math.pi * min(1, max(0, u * .92 + .02))) ** 1.25
        y = .108 - long * t
        p, n = PELVIS.around(a, max(y, .0), .020 + off)
        fold = math.sin(u * 38) * .016 * t ** 1.2 + .070 * t ** .9
        return Vector((p.x + n.x * fold, y, p.z + n.z * fold))
    nu = 23
    us, ts = [i / (nu - 1) for i in range(nu)], [0, .22, .48, .74, 1]
    out, back = k.shell([[surf(u, t) for t in ts] for u in us], .009)
    b.add(out, PAINT, rule, at="hips", color=CLOTH)
    b.add(back, MATTE, rule, at="hips", color=LINING)
    hem, _ = k.shell([[surf(u, t, .004) for t in (.72, .86, .985)] for u in us], .005)
    b.add(hem, MATTE, rule, at="hips", color=PLUM)
    # Code stitched along the hem: dots and dashes.
    code, u = ".- -. ... .. -", .10
    for c in code:
        w = {".": .020, "-": .056, " ": .024}[c]
        if c != " ":
            pts = [surf(u + w * f, .855, .008) for f in ((0, 1) if c == "." else (0, .5, 1))]
            nr = [(surf(u + w * f, .855, .03) - surf(u + w * f, .855, .0)).normalized() for f in ((0, 1) if c == "." else (0, .5, 1))]
            b.add(vm.ribbon(pts, nr, .022, .005), MATTE, rule, at="hips", color=CREAM, ao=False)
        u += w + .018
    # Its rolled top and the knot.
    b.add(vm.tube([PELVIS.around(lerp(-26, 192, i / 16), .112 + .012 * math.sin(i * 2.1), .024)[0] for i in range(17)], .019, 6, [.012] + [.019, .022, .018] * 5 + [.012]), PAINT, pv, at="hips", color=ROLL)
    p, n = PELVIS.around(-27, .108, .034)
    b.add(vm.ellipsoid(.030, .026, .022, 10, 7), PAINT, pv, at="hips", local=k.place(p, n), color=CLOTH)
    for dx, ln in ((-.020, .155), (.016, .120)):
        g = [[Vector((p.x + dx * (1 + 1.6 * t) + e * (.012 + .016 * t), p.y - .010 - ln * t - (.018 if e == 0 else 0) * (t == 1), p.z + .012 + .018 * math.sin(t * 3) - .008 * abs(e))) for t in (0, .33, .66, 1)] for e in (-1, 0, 1)]
        out, back = k.shell(g, .007)
        b.add(out, MATTE, pv, at="hips", color=CLOTH)
        b.add(back, MATTE, pv, at="hips", color=LINING)


def handset(b, hips, thigh_r):
    """The call handset her first crew sold minutes on, over the right thigh."""
    hs = b.bone("_handset")
    m = tr(-.004, -.125, .022) @ rot(z=6) @ scl(1.28, 1.28, 1.28)
    grip = [(-.030, .092, 0), (.010, .080, 0), (.024, .040, 0), (.028, 0, 0), (.024, -.040, 0), (.010, -.080, 0), (-.030, -.092, 0)]
    b.add(k.sweep(grip, (0, 0, 1), [k.chamfered(w, .026, .007) for w in (.040, .040, .032, .030, .032, .040, .040)]), PAINT, hs, at="_handset", local=m, color=CREAM, flat=True)
    for y in (.088, -.088):
        q = m @ tr(-.016, y, 0) @ rot(z=90)
        b.add(vm.lathe([(.026, -.010), (.037, .010), (.039, .026)], 14, True, False), PAINT, hs, at="_handset", local=q, color=CREAM)
        b.add(vm.lathe([(.039, .026), (.028, .031)], 14, False, True), MATTE, hs, at="_handset", local=q, color=PLUM)
        b.add(vm.moved(vm.torus(.0380, .0050, 14, 4), tr(0, .016, 0)), COPPER, hs, at="_handset", local=q)
    b.add(vm.ellipsoid(.008, .008, .008, 8, 5), GLOW, hs, at="_handset", local=m @ tr(.041, .0, 0), ao=False)
    # The hook it hangs from, on the thigh.
    b.add(k.block(.046, .030, .040, .005), COPPER_INK, thigh_r, at="_handset", local=tr(.006, .020, -.012), flat=True)
    b.add(vm.tube([(.012, .015, .010), (.014, .010, .040), (.012, .030, .048)], .006, 5), COPPER, thigh_r, at="_handset")
    # The curly cord, from a socket on the belt down to its lower end.
    b.add(vm.moved(vm.lathe([(.020, 0), (.020, .016), (.012, .022)], 10), side(-1)), COPPER, hips, at="hips", local=tr(-.170, .112, .040))

    def rule(co):
        t = smoothstep(.08, -.16, co[1])
        return {hips: 1 - t, hs: t}
    path = [(-.186, .110, .040), (-.204, .040, .050), (-.204, -.080, .062), (-.198, -.200, .068), (-.186, -.300, .078), (-.172, -.345, .110), (-.168, -.318, .137)]
    b.add(vm.tube(helix(path, .0135, 11, 6), .0056, 3), MATTE, rule, at="hips", color=flat("F2EBDD"))


# ------------------------------------------------------------------ limbs

def signal(b, bone, name, pts, r=.0052):
    """A line of light with a dot at each end."""
    b.add(vm.tube(pts, r, 5), GLOW, bone, at=name, ao=False)
    for p in (pts[0], pts[-1]):
        b.add(vm.ellipsoid(r * 2.2, r * 2.2, r * 1.6, 6, 4), GLOW, bone, at=name, local=tr(*p), ao=False)


def leg(b, name, s):
    thigh, shin = b.leg(name, -.485, -.90)
    knee = vm.split(thigh, shin, -.485, .10)
    b.add(vm.loft([(.02, .062, .064, 2), (-.10, .058, .060, 2), (-.30, .046, .048, 2), (-.43, .042, .044, 2), (-.485, .043, .046, 2), (-.60, .040, .044, 2)], 8, cap0=.3, cap1=None), PAINT, knee, at=name, color=FRAME)
    b.add(vm.loft([(-.055, .070, .076, 2.3), (-.085, .076, .083, 2.3), (-.19, .073, .081, 2.3), (-.30, .064, .070, 2.3), (-.385, .057, .062, 2.3)], 14, cap0=None, cap1=None), PAINT, thigh, at=name, color=VIOLET)
    b.add(vm.band(-.398, -.374, .061, .066, 2.3, .012, 12), COPPER, thigh, at=name)
    if s > 0:
        signal(b, thigh, name, [(0, -.12, .083), (0, -.20, .082), (0, -.28, .073), (0, -.345, .067)])
    b.add(vm.tube([(s * .076, -.09, 0), (s * .073, -.19, 0), (s * .064, -.30, 0), (s * .059, -.365, 0)], .0040, 4), MATTE, thigh, at=name, color=PLUM)
    # Knee: copper drums and a cream cap with a round boss.
    for e in (-1, 1):
        b.add(vm.moved(vm.lathe([(.034, 0), (.034, .012), (.026, .020)], 10), side(e)), COPPER_INK, shin, at=name, local=tr(.038 * e, -.485, 0))
    cap = k.chamfered(.078, .108, .024)
    b.add(k.shard(k.slate(cap, .026, -.012, None, .66), .004), PAINT, shin, at=name, local=tr(0, -.485, .054) @ rot(x=-3), color=CREAM, flat=True)
    b.add(vm.ellipsoid(.016, .016, .009, 12, 6), COPPER, shin, at=name, local=tr(0, -.485, .080))
    # Greave: cream buoy plate in front, violet calf behind.
    g = [(-.552, .058, .064, 2.3), (-.60, .066, .076, 2.3, 0, -.004), (-.67, .068, .079, 2.3, 0, -.006), (-.76, .058, .065, 2.3, 0, -.004), (-.835, .050, .054, 2.3)]
    b.add(vm.loft(g, 14, cap0=None, cap1=None), PAINT, shin, at=name, color=VIOLET)
    sk = k.Skin([(y, rx, rz) for y, rx, rz, *_ in g], 2.3)
    plate, _ = panel(sk, -62, 62, lambda u: -.828 + .030 * u * u, lambda u: -.556 - .030 * u * u, .007, .010, 7, 5)
    b.add(plate, PAINT, shin, at=name, color=CREAM)
    signal(b, shin, name, [sk.around(0, y, .009)[0] for y in (-.60, -.67, -.74, -.795)])
    # Boot: tall ankle, copper toe, magnet sole.
    b.add(vm.band(-.858, -.828, .066, .070, 2.2, .022, 12), COPPER_INK, shin, at=name)
    k.boot(b, name, shin, -.98, "rgb:4B2D5C+ink", sole="rgb:4B2D5C+ink", w=.80, length=.86, top=.135, shaft=.92, segs=12)
    ys = (-.962, -.945, -.925, -.905)
    toe = k.Skin([(-.962, .0528, .110), (-.945, .0592, .118), (-.905, .0584, .105)], 2.7)
    shift = lambda p, y: Vector((p.x, y, p.z + lerp(.040, .030, smoothstep(-.945, -.905, y))))
    cap, _ = k.shell([[shift(toe.around(a, y, .006)[0], y) for y in ys] for a in range(-48, 49, 16)], .010)
    b.add(cap, COPPER, shin, at=name)


def two_fingers(s):
    """A right hand that points: palm, folded fingers, and apart from them
    the two straight ones. Wrist at the origin, hanging down (-Y)."""
    palm = [vm.loft([(.015, .021, .026, 2.2), (-.02, .023, .035, 2.4, 0, .002), (-.055, .021, .042, 2.6, 0, .002), (-.078, .016, .040, 2.6, 0, .002)], 10, cap0=.3, cap1=.4)]
    for z in (-.012, -.032):
        palm.append(vm.tube([(0, -.074, z), (-s * .010, -.098, z), (-s * .034, -.098, z), (-s * .042, -.074, z)], .0110, 6, [.0118, .0115, .011, .0085]))
    palm.append(vm.tube([(-.006 * s, -.020, .026), (-.022 * s, -.050, .044), (-.036 * s, -.080, .020), (-.040 * s, -.086, -.006)], .0115, 6, [.013, .012, .011, .008]))
    tips = [vm.tube([(0, -.074, z), (0, -.110, z * 1.05), (0, -.142, z * 1.02), (0, -.170, z * .95)], .014, 7, [.0150, .0145, .0135, .0085]) for z in (.034, .011)]
    return vm.merge(*palm), vm.merge(*tips)


def arm(b, name, hand, s):
    upper, fore = b.arm(name, -.31)
    elbow = vm.split(upper, fore, -.31, .08)
    b.add(vm.ellipsoid(.060, .060, .060, 8, 5), PAINT, upper, at=name, color=FRAME)
    b.add(vm.loft([(-.03, .040, .040, 2), (-.20, .034, .034, 2), (-.31, .032, .034, 2), (-.43, .032, .032, 2), (-.59, .027, .028, 2)], 8, cap0=None, cap1=None), PAINT, elbow, at=name, color=FRAME)
    # Shoulder: a round cap like a buoy's lid, half cream and half violet.
    m = tr(.012 * s, .002, 0) @ rot(z=-22 * s)
    b.add(vm.sphere_patch(.084, -180, 180, 0, 88, 16, 4, ry=.074), PAINT, upper, at=name, local=m, color=CREAM if s > 0 else VIOLET)
    b.add(vm.torus(.085, .0085, 16, 4), COPPER, upper, at=name, local=m)
    b.add(vm.lathe([(.030, .066), (.028, .078), (.018, .080)], 12), MATTE, upper, at=name, local=m, color=PLUM)
    b.add(vm.ellipsoid(.015, .009, .015, 10, 5), GLOW, upper, at=name, local=m @ tr(0, .080, 0), ao=False)
    b.add(vm.loft([(-.070, .046, .048, 2.2), (-.11, .051, .054, 2.2), (-.18, .048, .051, 2.2), (-.250, .042, .044, 2.2)], 12, cap0=None, cap1=None), PAINT, upper, at=name, color=VIOLET)
    # Team band round the upper arm.
    b.add(vm.band(-.178, -.146, .058, .061, 2.2, .010, 14), "team", upper, at=name, ao=False)
    b.add(vm.band(-.262, -.240, .046, .048, 2.2, .010, 12), COPPER, upper, at=name)
    for e in (-1, 1):
        b.add(vm.moved(vm.lathe([(.028, 0), (.028, .010), (.020, .017)], 8), side(e)), COPPER_INK, fore, at=name, local=tr(.028 * e, -.31, 0))
    # Gauntlet, flared at the elbow.
    g = [(-.355, .058, .062, 2.2), (-.385, .057, .061, 2.2), (-.45, .051, .054, 2.2), (-.525, .042, .044, 2.2), (-.560, .041, .043, 2.2)]
    b.add(vm.loft(g, 12, cap0=None, cap1=None), PAINT, fore, at=name, color=CREAM)
    b.add(vm.lathe([(.055, -.357), (.034, -.385)], 14, False, False), MATTE, fore, at=name, color=PLUM)
    b.add(vm.torus(.0595, .0070, 16, 4), COPPER, fore, at=name, local=tr(0, -.356, 0) @ scl(1, 1, 1.05))
    b.add(vm.band(-.580, -.550, .046, .048, 2.2, .014, 12), COPPER_INK, fore, at=name)
    h = b.bone(hand)
    if s > 0:
        # A rotary dial on the outside of the arm.
        m = tr(.047, -.445, 0) @ rot(z=-5) @ side(1)
        b.add(vm.lathe([(.047, 0), (.049, .012), (.043, .018)], 14), PAINT, fore, at=name, local=m, color=PLUM)
        b.add(vm.moved(vm.torus(.0455, .0045, 16, 4), tr(0, .016, 0)), COPPER, fore, at=name, local=m)
        for i in range(8):
            a = math.radians(38 * i)
            b.add(vm.ellipsoid(.0085, .003, .0085, 6, 4), MATTE, fore, at=name, local=m @ tr(.031 * math.cos(a), .0185, .031 * math.sin(a)), color=CREAM, ao=False)
        b.add(vm.lathe([(.015, .016), (.012, .024)], 10), COPPER, fore, at=name, local=m)
        b.add(k.open_hand(1, .9, .95), PAINT, h, at=hand, color=FRAME)
        b.add(k.block(.012, .052, .060, .004), MATTE, h, at=hand, local=tr(.020, -.045, .002), color=VIOLET, flat=True)
    else:
        # A transmitter coil round the arm that charges with the hand.
        for i, y in enumerate((-.415, -.440, -.465, -.490)):
            r = lerp(.056, .050, i / 3)
            b.add(vm.torus(r, .0080, 14, 4), COPPER if i % 3 else COPPER_INK, fore, at=name, local=tr(0, y, 0) @ scl(1, 1, 1.05))
        b.add(vm.torus(.0450, .0095, 16, 5), HAND, fore, at=name, local=tr(0, -.530, 0) @ scl(1, 1, 1.05), ao=False)
        palm, tips = two_fingers(-1)
        b.add(palm, PAINT, h, at=hand, color=FRAME)
        b.add(tips, HAND, h, at=hand, ao=False)
        b.add(k.block(.012, .052, .060, .004), MATTE, h, at=hand, local=tr(-.020, -.045, .002), color=VIOLET, flat=True)
        b.add(vm.ellipsoid(.008, .020, .020, 10, 6), HAND, h, at=hand, local=tr(-.027, -.045, .002), ao=False)
        for z in (.034, .011):
            b.add(vm.torus(.0155, .0040, 10, 3), COPPER, h, at=hand, local=tr(0, -.108, z * 1.05))


def build(b: vm.Build):
    hips, torso = b.bone("hips"), b.bone("torso")
    thighs = (b.leg("leg_l", -.485, -.90)[0], b.leg("leg_r", -.485, -.90)[0])
    body(b, hips, torso)
    pack(b, torso)
    dish(b, torso)
    hip_gear(b, hips, thighs[0])
    handset(b, hips, thighs[1])
    leg(b, "leg_l", 1)
    leg(b, "leg_r", -1)
    arm(b, "arm_l", "hand_l", 1)
    arm(b, "arm_r", "hand_r", -1)
    head(b, torso)
    relay(b, "_orb_l", 1)
    relay(b, "_orb_r", -1)
    b.keep_part("_orb_line")
