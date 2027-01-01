"""Maser, Marksman (Halcyon): a beam technician and their tuning fork.

Made by Opus 5.6 (Dec 2026) from the approved design sheet: a smooth, sealed
egg of a helmet with one upright slit and a headset arc on either side; a slim
pale suit under white panels, piped in green; a resonator on the chest; a short
cape of copper mesh behind a pack with a listening dish. The weapon is a tuning
fork as long as they are tall: stock, coil, two steel prongs one above the
other with three green collars on each, and the crystal rod between them.
"""

import math

import vm
from vm import Vector, lerp, rot, scl, smoothstep, tr
from voyagers import o6kit as k

SUIT, SUIT_S = "hull+ink", "hull"
PANEL, PANEL_S = "paint2+ink", "paint2"
DARK, DARK_S = "trim+ink", "trim"
PIPE, PIPE_S = "accent+ink", "accent"
STEEL, STEEL_S = "rgb:A6AFB8+metal+ink", "rgb:A6AFB8+metal"
COPPER, COPPER_S = "rgb:B4683A+metal+ink", "rgb:B4683A+metal"
MARK = "rgb:FFFFFF"

BODY = k.Skin([(.690, .066, .062), (.665, .108, .084), (.630, .158, .102), (.560, .172, .114), (.480, .166, .116), (.390, .146, .106),
               (.300, .128, .096), (.220, .130, .098), (.140, .146, .108), (.060, .154, .114), (-.010, .148, .112)], 2.4)
HC, HR = Vector((0, .145, .004)), Vector((.132, .166, .154))


def flat(hexa):
    c = tuple(k.srgb(hexa))
    return lambda co: c


def spread(a, b, n):
    return [lerp(a, b, i / n) for i in range(n + 1)]


def dome(yaw, pitch, lift=0.0):
    """A point on the helmet and its outward direction (head space). The
    lower half draws in toward the chin."""
    a, p = math.radians(yaw), math.radians(pitch)
    d = Vector((math.sin(a) * math.cos(p), math.sin(p), math.cos(a) * math.cos(p)))
    draw = 1 - .16 * smoothstep(.05, -.9, d.y)
    n = Vector((d.x / HR.x, d.y / HR.y, d.z / HR.z)).normalized()
    return HC + Vector((d.x * HR.x * draw, d.y * HR.y, d.z * HR.z * draw)) + n * lift, n


def patch(yaws, pitches, lift, thick, wide=lambda p: 1.0):
    """A plate on the helmet; `wide` narrows it by pitch."""
    c = sum(yaws) / len(yaws)
    return k.shell([[dome(c + (y - c) * wide(p), p, lift)[0] for p in pitches] for y in yaws], thick)[0]


def on(deg, y, lift=0.0, skin=BODY):
    p, n = skin.around(deg, y, lift)
    return k.place(p, n)


# ------------------------------------------------------------------ head

def helmet(b):
    h = b.bone("head")
    add = lambda bm, role, local=None, **kw: b.add(bm, role, h, at="head", local=local, **kw)
    cols, rows = 28, 13
    shell = vm.bmesh.new()
    vs = [[shell.verts.new(dome(360 * i / cols, lerp(-74, 80, j / (rows - 1)))[0]) for j in range(rows)] for i in range(cols)]
    for i in range(cols):
        for j in range(rows - 1):
            shell.faces.new((vs[i][j], vs[(i + 1) % cols][j], vs[(i + 1) % cols][j + 1], vs[i][j + 1]))
    shell.faces.new([vs[i][-1] for i in range(cols)])
    shell.faces.new([vs[i][0] for i in reversed(range(cols))])
    add(shell, PANEL)
    # The slit: a dark lens pointed at both ends, a rim, the light down it.
    lens = lambda p: max(.10, 1 - abs((p - 2) / 40) ** 2.6)
    ps = spread(-37, 41, 10)
    add(patch(spread(-17, 17, 4), ps, .005, .008, lens), "rgb:0D1013")
    rim = [dome(17 * lens(p), p, .004)[0] for p in ps] + [dome(-17 * lens(p), p, .004)[0] for p in reversed(ps)]
    add(k.sweep(rim, (0, 0, 1), k.ring_pts(.0075, .0075, 5), close=True), DARK_S)
    add(patch(spread(-5.0, 5.0, 3), spread(-28, 32, 10), .011, .007, lambda p: max(.25, 1 - abs((p - 2) / 31) ** 4)), "var:_slit_mat", ao=False)
    # A chin vent.
    for i in range(3):
        add(vm.tube([dome(y, -46 - 6 * i, .001)[0] for y in spread(-14 + 3 * i, 14 - 3 * i, 4)], .0034, 3), DARK_S)
    # Headset: ear cups and an arc over the crown on each side.
    for s in (-1, 1):
        e = tr(.130 * s, HC.y - .004, -.012) @ rot(z=-90 * s)
        add(vm.cylinder(.044, .038, .026, 14, .006), PIPE_S, e)
        add(vm.cylinder(.026, .022, .010, 12, .003), PANEL_S, e @ tr(0, .025, 0))
        add(vm.cylinder(.009, .009, .006, 8), DARK_S, e @ tr(0, .034, 0))
        arc = [dome(s * y, p, l)[0] for y, p, l in ((92, 12, .012), (88, 34, .013), (76, 55, .014), (48, 70, .014), (22, 76, .012))]
        add(vm.tube(arc, .0085, 6, [.0085, .0085, .0085, .0080, .0055]), PIPE_S)
    add(vm.tube([Vector((.134, .115, .020)), Vector((.140, .085, .070)), Vector((.112, .062, .112))], .0050, 5), DARK_S)
    add(vm.ellipsoid(.011, .008, .011, 8, 5), PIPE_S, tr(.110, .060, .114))
    # Neck: a dark bellows and the collar ring it locks to.
    add(vm.loft([(-.065, .078, .076, 2), (-.048, .086, .084, 2), (-.034, .076, .074, 2), (-.018, .085, .083, 2), (-.002, .076, .074, 2), (.020, .080, .080, 2)], 18, cap0=None, cap1=None), DARK)
    # Team strip on the back of the shell.
    add(k.sweep([dome(180, p, .004)[0] for p in spread(34, -18, 6)], (1, 0, 0), k.chamfered(.034, .012, .004)), DARK_S, flat=True)
    add(k.sweep([dome(180, p, .009)[0] for p in spread(29, -13, 5)], (1, 0, 0), k.chamfered(.018, .012, .003)), "team", ao=False, flat=True)


# ------------------------------------------------------------------ body

def body(b, hips, torso):
    waist = vm.split(torso, hips, .15, .15)
    add = lambda bm, role, local=None, w=torso, **kw: b.add(bm, role, w, at="torso", local=local, **kw)
    add(BODY.mesh(20, cap0=None), SUIT, w=waist)
    b.add(vm.loft([(-.135, .100, .082, 2.3, 0, .002), (-.085, .138, .106, 2.5), (-.01, .152, .115, 2.4), (.05, .154, .114, 2.4)], 18, cap0=.4, cap1=None), SUIT, hips, at="hips")
    # Bellows at the waist.
    for y in (.340, .312, .284, .256):
        add(k.sweep([BODY.around(360 * i / 18, y, .001)[0] for i in range(18)], (0, 1, 0), k.ring_pts(.0125, .010, 4), close=True), DARK_S, w=waist)
    # Chest plate: one smooth shield with a green edge, engraved below.
    ys = [.640, .605, .550, .490, .430, .392, .372]
    g = []
    for u in spread(-1, 1, 11):
        col = []
        for d, y, l in zip((30, 46, 57, 60, 54, 42, 26), ys, (.011, .018, .022, .023, .022, .020, .016)):
            col.append(BODY.around(d * u, y, l + .006 * (1 - u * u))[0])
        g.append(col)
    add(k.shell(g, .014)[0], PANEL)
    edge = [c[0] for c in g] + g[-1][1:-1] + [c[-1] for c in reversed(g)] + list(reversed(g[0][1:-1]))
    add(k.sweep(edge, (0, 0, 1), k.ring_pts(.0062, .0062, 4), close=True), PIPE_S)
    # The resonator: a bezel, a horn that steps inward, the team light in it.
    q, n = BODY.around(0, .530, .026)
    m = k.place(q, n) @ rot(x=90)
    add(vm.lathe([(.064, -.004), (.064, .010), (.056, .018), (.047, .014)], 16, cap1=False), PIPE_S, m)
    add(vm.lathe([(.049, .006), (.046, .015), (.038, .012), (.036, .008)], 16, cap1=False), DARK_S, m)
    add(vm.lathe([(.038, .006), (.034, .014), (.020, .017), (.001, .018)], 14), "team", m, ao=False)
    add(vm.torus(.025, .0032, 16, 4), PANEL_S, m @ tr(0, .017, 0))
    for i, hw in enumerate((20, 17, 13)):
        y = .452 - .024 * i
        add(k.sweep([BODY.around(a, y, .030)[0] for a in spread(-hw, hw, 4)], (0, 1, 0), k.chamfered(.010, .007, .002)), PIPE_S, flat=True)
    # Two bolts and a small gauge by the collar.
    for s in (-1, 1):
        add(vm.cylinder(.011, .009, .008, 6), STEEL_S, on(34 * s, .598, .024) @ rot(x=90))
    # Side panels under the arms, shoulder blades behind.
    for s in (-1, 1):
        out, _ = k.shell([[BODY.around(s * a, y, .010)[0] for y in (.500, .455, .405, .368)] for a in (70, 82, 94, 106, 118)], .010)
        add(out, PANEL)
        cord = [BODY.around(s * a, y, .010)[0] for a, y in ((58, .625), (66, .560), (66, .490), (62, .420), (56, .365), (58, .300), (66, .235))]
        add(vm.tube(cord, .0068, 5), PIPE_S, w=waist)
    # Collar ring: pale, with a green line.
    add(vm.lathe([(.098, .648), (.112, .656), (.112, .676), (.098, .690), (.084, .690)], 24, False, False), PANEL, tr(0, 0, .002) @ scl(1, 1, .92))
    add(vm.torus(.1125, .0052, 20, 4), PIPE_S, tr(0, .666, .002) @ scl(1, 1, .92))

    # Belt: dark webbing over the team light, a round buckle, two hip plates.
    add(vm.band(.176, .208, .140, .106, 2.4, .020, 18), DARK, w=waist)
    add(vm.band(.146, .175, .146, .110, 2.4, .021, 18), "team", w=waist, ao=False)
    bk = tr(0, .184, .124) @ rot(x=90)
    add(vm.cylinder(.034, .030, .016, 16, .004), PANEL, bk, w=waist)
    add(vm.torus(.021, .0045, 14, 4), PIPE_S, bk @ tr(0, .015, 0), w=waist)
    lip = vm.pinned(waist, .165)
    for s in (-1, 1):
        g = [[BODY.around(s * a, y, l)[0] - Vector((0, dy * (1 - .5 * abs(a - 78) / 34), 0)) for y, l, dy in ((.132, .012, 0), (.090, .026, 0), (.040, .036, .010), (.004, .038, .022))]
             for a in spread(44, 112, 7)]
        add(k.shell(g, .012)[0], PANEL, w=lip)
        add(vm.tube([c[-1] for c in g], .0058, 5), PIPE_S, w=lip)
        # A case of spare crystals on the left, a tone dial on the right.
        f = on(s * 82, .080, .040)
        if s > 0:
            add(k.block(.085, .070, .030, .008), DARK, f, w=lip, flat=True)
            for i in range(3):
                add(vm.cylinder(.0085, .0060, .040, 6), "tint", f @ tr(-.024 + .024 * i, .028, .004), w=lip, ao=False)
        else:
            add(vm.cylinder(.034, .032, .018, 16, .004), DARK, f @ rot(x=90), w=lip)
            add(vm.cylinder(.025, .025, .006, 14), PANEL_S, f @ rot(x=90) @ tr(0, .016, 0), w=lip)
            add(k.bar(.005, .020, .004), PIPE_S, f @ tr(.005, .006, .024) @ rot(z=-35), w=lip)


# ------------------------------------------------------------------ cape, pack, dish

def cape_at(x, y):
    """The cape's sheet, from its top edge: x -1..1 across, y 0..1 down."""
    half = lerp(.150, .232, y ** .85)
    fold = math.cos(x * math.pi * 3.5) * .017 * smoothstep(.02, .6, y)
    wrap = .085 * abs(x) ** 2.0
    return Vector((x * half, .020 - .47 * y - .028 * (1 - x * x) * y ** 3, -.012 + wrap * (1 - .35 * y) - fold - .125 * y))


def cape(b):
    torso, flap = b.bone("torso"), b.bone("_cape")

    def w(co):  # still behind the pack, free below it
        t = smoothstep(.030, -.050, co.y)
        return {torso: 1 - t, flap: t}
    top = (b.mat("_cape").inverted() @ b.mat("torso") @ Vector((0, .62, -.13)))
    add = lambda bm, role, local=None, **kw: b.add(bm, role, w, at="_cape", local=tr(*top) @ (local or tr()), **kw)
    n, rows = 16, (0, .22, .42, .50, .58, .68, .82, 1)
    out, lin = k.shell([[cape_at(x, y) for y in rows] for x in spread(-1, 1, n)], .008)
    add(out, COPPER)
    add(lin, "rgb:7E4527+metal")
    lift = Vector((0, 0, -.0035))
    # The weave: darker wires laid both ways over the sheet, a rolled hem.
    for y in (.17, .34, .51, .68, .85):
        add(k.sweep([cape_at(x, y) + lift for x in spread(-.97, .97, n)], (0, 1, 0), k.ring_pts(.0045, .0045, 3)), "rgb:D98A55+metal")
    for x in spread(-.86, .86, 10):
        add(k.sweep([cape_at(x, y) + lift for y in rows], (1, 0, 0), k.ring_pts(.0042, .0042, 3)), "rgb:8E5030+metal")
    add(k.sweep([cape_at(x, 1.0) for x in spread(-1, 1, n)], (0, 1, 0), k.ring_pts(.0095, .0095, 5)), COPPER_S)
    add(k.sweep([cape_at(x, 0) for x in spread(-1, 1, n)], (0, 1, 0), k.ring_pts(.016, .014, 6)), PIPE)
    for s in (-1, 1):
        add(vm.cylinder(.021, .018, .014, 12, .003), PANEL, tr(*cape_at(s, 0.0)) @ rot(z=-70 * s) @ rot(x=30))


def pack(b, torso):
    add = lambda bm, role, local=None, w=torso, **kw: b.add(bm, role, w, at="torso", local=local, **kw)
    base = tr(0, .505, -.222)
    add(k.block(.205, .265, .105, .022, (.90, .82)), PANEL, base, flat=True)
    add(k.block(.150, .075, .020, .007), DARK, base @ tr(0, .058, -.050), flat=True)
    add(k.block(.118, .034, .016, .005), "team", base @ tr(0, .058, -.058), ao=False, flat=True)
    for i in range(4):
        add(k.bar(.120, .009, .010), DARK_S, base @ tr(0, -.010 - .022 * i, -.052))
    for s in (-1, 1):
        add(vm.cylinder(.020, .020, .190, 10, .006), STEEL, base @ tr(.112 * s, -.105, -.004))
        for y in (-.085, .055):
            add(vm.torus(.0205, .0055, 10, 4), PIPE_S, base @ tr(.112 * s, y, -.004))
        # Straps over the shoulders.
        pts = [(.092 * s, .640, -.165), (.096 * s, .688, -.090), (.100 * s, .696, -.020), (.106 * s, .672, .060), (.112 * s, .625, .108)]
        add(k.sweep(pts, (1, 0, 0), k.chamfered(.036, .012, .004)), DARK_S, flat=True)
    # Mast, elbow and dish.
    dish = b.mat("torso").inverted() @ b.mat("_dish").translation
    foot = Vector((.070, .620, -.235))
    add(vm.cylinder(.026, .022, .030, 12, .004), DARK, tr(*foot))
    way = [foot + Vector((0, .02, 0)), foot.lerp(dish, .55) + Vector((-.012, .012, 0)), dish]
    add(vm.tube(way, .0125, 8, [.0145, .0120, .0100]), STEEL)
    add(vm.ellipsoid(.021, .021, .021, 10, 7), PIPE_S, tr(*dish))
    d = b.bone("_dish")
    put = lambda bm, role, local=None, **kw: b.add(bm, role, d, at="_dish", local=local, **kw)
    bowl = [(.020, .004), (.070, .014), (.115, .036), (.146, .070), (.150, .076), (.142, .077), (.110, .046), (.066, .024), (.001, .016)]
    put(vm.lathe(bowl, 20), PANEL)
    put(vm.torus(.147, .0062, 20, 4), PIPE_S, tr(0, .076, 0))
    for a in (90, 210, 330):
        c, s = math.cos(math.radians(a)), math.sin(math.radians(a))
        put(vm.tube([(.118 * c, .052, .118 * s), (.010 * c, .132, .010 * s)], .0040, 4), STEEL_S)
    for r in (.055, .092):
        put(vm.torus(r, .0026, 20, 3), DARK_S, tr(0, .020 + .30 * (r - .045) ** 1.2, 0))
    put(vm.ellipsoid(.017, .020, .017, 10, 7), "var:_rod_mat", tr(0, .137, 0), ao=False)


# ------------------------------------------------------------------ limbs

def leg(b, name, side):
    thigh, shin = b.leg(name, -.47, -.87)
    add = lambda bm, role, w, local=None, **kw: b.add(bm, role, w, at=name, local=local, **kw)
    suit = [(.050, .070, .080), (-.060, .082, .092), (-.180, .078, .086), (-.300, .068, .074), (-.400, .059, .064), (-.470, .056, .060),
            (-.540, .057, .062), (-.620, .060, .066)]
    add(vm.loft([(y, x, z, 2.2) for y, x, z in suit if y >= -.44] + [(-.448, .050, .054, 2.2)], 14, cap0=.5, cap1=.1), SUIT, thigh)
    add(vm.ellipsoid(.055, .058, .058, 12, 8), DARK_S, shin, tr(0, -.470, 0))
    add(vm.loft([(-.492, .050, .054, 2.2), (-.500, .057, .062, 2.2), (-.620, .060, .066, 2.2)], 14, cap0=.1, cap1=None), SUIT, shin)
    skin = k.Skin(suit, 2.2)
    # Thigh panel outside, a seam of piping down the leg.
    g = [[skin.around(side * a, y, l)[0] for y, l in ((-.100, .008), (-.135, .012), (-.240, .013), (-.335, .009))] for a in spread(38, 138, 8)]
    add(k.shell(g, .010)[0], PANEL, thigh)
    add(vm.tube([skin.around(side * 24, y, .002)[0] for y in (-.06, -.16, -.27, -.36)], .0055, 5), PIPE_S, thigh)
    # Knee: a smooth cup over the joint.
    kb = vm.split(thigh, shin, -.47, .06)
    add(vm.ellipsoid(.052, .068, .030, 12, 7), PANEL, kb, tr(0, -.470, .050))
    add(vm.torus(.030, .0040, 14, 4), PIPE_S, kb, tr(0, -.470, .081) @ rot(x=84) @ scl(1, 1, 1.25))
    # Tall white boot: green cuff, shin ridge, dark sole.
    k.boot(b, name, shin, -.98, PANEL, sole="rgb:15181C+ink", w=.80, length=.90, top=.395, shaft=.93, segs=12)
    add(vm.torus(.0725, .0125, 18, 6), PIPE, shin, tr(0, -.588, 0) @ scl(1, 1, 1.04))
    boot = k.Skin([(-.60, .060, .063), (-.76, .050, .055), (-.86, .049, .066)], 2.2)
    add(k.sweep([boot.around(0, y, .008)[0] for y in (-.625, -.68, -.74, -.80)], (1, 0, 0), k.chamfered(.030, .012, .004)), SUIT_S, shin, flat=True)
    for s in (-1, 1):
        add(vm.cylinder(.011, .009, .008, 8), PIPE_S, shin, tr(.056 * s, -.870, .004) @ rot(z=-90 * s))


def arm(b, side):
    s = "l" if side > 0 else "r"
    name = "_up_" + s
    up, fore, fist = b.bone(name), b.bone("_fore_" + s), b.bone("_fist_" + s)
    add = lambda bm, role, w, local=None, **kw: b.add(bm, role, w, at=name, local=local, **kw)
    # The elbow is a dark ball between two clean sleeves, so it can fold tight.
    for w, rings in ((up, [(.030, .050, .054), (-.030, .058, .060), (-.120, .052, .053), (-.200, .047, .048), (-.262, .046, .047), (-.274, .040, .041)]),
                     (fore, [(-.322, .038, .039), (-.332, .045, .046), (-.440, .041, .041), (-.545, .032, .033)])):
        add(vm.loft([(y, x, z, 2.1) for y, x, z in rings], 14, cap0=.4, cap1=.2), SUIT, w)
    add(vm.ellipsoid(.043, .046, .043, 12, 8), DARK_S, fore, tr(0, -.300, 0))
    # Shoulder ball with a green ring under it.
    add(vm.ellipsoid(.080, .074, .080, 16, 9), PANEL, up, tr(.006 * side, .016, 0))
    add(vm.torus(.0600, .0070, 14, 4), PIPE_S, up, tr(.001 * side, -.054, 0))
    # Team light on the ball, elbow pad.
    p = tr(.084 * side, .010, 0) @ rot(y=90 * side)
    add(k.block(.040, .012, .012, .003), "team", up, p, ao=False, flat=True)
    add(vm.ellipsoid(.030, .036, .018, 10, 7), PANEL, fore, tr(.002 * side, -.306, -.036))
    # Forearm: a white gauntlet that flares to the elbow, cuffed in green.
    rings = [(-.362, .050, .050, 2.2), (-.372, .058, .058, 2.2), (-.440, .054, .054, 2.2), (-.515, .046, .047, 2.2), (-.524, .040, .041, 2.2)]
    add(vm.loft(rings, 12, cap0=.1, cap1=.1), PANEL, fore)
    add(vm.torus(.0560, .0066, 14, 4), PIPE_S, fore, tr(0, -.398, 0))
    f = tr(.052 * side, -.452, 0) @ rot(y=90 * side)
    add(k.block(.034, .066, .014, .004), DARK, fore, f, flat=True)
    for i in range(3):
        add(k.bar(.020, .010, .006), PIPE_S, fore, f @ tr(0, .018 - .018 * i, .008))
    # Glove: the fist round the grip, its own bone, and a cuff over the wrist.
    put = lambda bm, role, local=None, **kw: b.add(bm, role, fist, at="_fist_" + s, local=local, **kw)
    put(k.fist(-side, .020), DARK, scl(.96, .96, .96))
    put(vm.loft([(.088, .035, .037, 2.1), (.060, .037, .041, 2.2), (.034, .032, .042, 2.4)], 12, cap0=.5, cap1=.2), DARK, tr(.010 * side, 0, 0))
    put(k.block(.012, .044, .064, .004), PANEL_S, tr(.053 * side, .016, 0), flat=True)


# ------------------------------------------------------------------ the fork
# Its space: +Z is the way it points, +Y up.

def fork(b, torso):
    w = b.bone("_fork")
    add = lambda bm, role, local=None, bone=w, **kw: b.add(bm, role, bone, at="_fork", local=local, **kw)
    along = lambda z, x=0.0, y=0.0: tr(x, y, z) @ rot(x=90)
    # Butt pad, skeleton stock.
    add(k.block(.044, .150, .030, .010), DARK, tr(0, -.030, -.375), flat=True)
    add(k.sweep([(0, .018, -.365), (0, .014, -.230), (0, .006, -.150)], (1, 0, 0), k.chamfered(.036, .034, .009)), PANEL, flat=True)
    add(k.sweep([(0, -.084, -.365), (0, -.066, -.270), (0, -.030, -.165)], (1, 0, 0), k.chamfered(.030, .026, .008)), PANEL, flat=True)
    add(k.bar(.012, .080, .016), STEEL_S, tr(0, -.030, -.285))
    # Body: a pale chamfered housing, green line, windows onto the coil.
    secs = [(-.185, .050, .062), (-.150, .066, .088), (.070, .070, .092), (.110, .060, .074)]
    add(k.sweep([(0, 0, z) for z, _, _ in secs], (1, 0, 0), [k.chamfered(x, y, .016) for _, x, y in secs]), PANEL, flat=True)
    for s in (-1, 1):
        add(k.bar(.006, .010, .190), PIPE_S, tr(.0345 * s, .020, -.040))
        add(k.block(.010, .024, .090, .003), "team", tr(.0345 * s, -.012, -.030), ao=False, flat=True)
        add(vm.cylinder(.010, .009, .006, 8), STEEL_S, tr(.033 * s, -.010, -.115) @ rot(z=-90 * s))
    # Tuning key on top: a dial, a sight blade.
    add(vm.cylinder(.024, .022, .022, 14, .004), DARK, tr(0, .044, -.060))
    add(k.block(.010, .024, .040, .003), PIPE_S, tr(0, .074, -.060), flat=True)
    add(k.bar(.010, .026, .030), DARK_S, tr(0, .056, .060))
    # The two grips, exactly where the hands close (maser.gd: GRIP, LEAN).
    for at, lean, l in ((Vector((0, -.105, -.10)), .24, .135), (Vector((0, -.10, .30)), -.06, .130)):
        m = tr(*at) @ rot(x=math.degrees(lean))
        add(vm.cylinder(.0195, .0195, l, 10, .005), DARK, m @ tr(0, -l / 2, 0))
        add(vm.cylinder(.0235, .0225, .014, 10, .003), PIPE_S, m @ tr(0, -l / 2 - .004, 0))
    add(vm.tube([(0, -.046, -.020), (0, -.105, -.018), (0, -.128, -.050), (0, -.118, -.090)], .0055, 5), STEEL_S)
    # Neck: steel tube, the copper coil wound on it, the yoke.
    add(vm.cylinder(.030, .030, .300, 14), DARK_S, along(.085))
    for i in range(8):
        add(vm.torus(.0365, .0090, 12, 5), COPPER_S, along(.130 + .0186 * i))
    for z in (.112, .282):
        add(vm.cylinder(.048, .048, .014, 16, .003), STEEL, along(z))
    add(k.block(.046, .030, .060, .007), DARK, tr(0, -.040, .300), flat=True)
    add(vm.lathe([(.040, .296), (.046, .312), (.044, .352), (.030, .392), (.024, .400)], 16), PANEL, along(0))
    # Prongs: out of the yoke, one over the other, ball tips.
    for s in (-1, 1):
        way = [(0, .010 * s, .335), (0, .050 * s, .368), (0, .088 * s, .415), (0, .104 * s, .480), (0, .106 * s, .600), (0, .104 * s, .860), (0, .102 * s, 1.120)]
        add(vm.tube(way, .021, 9, [.026, .0265, .026, .0245, .0225, .0205, .0185]), STEEL)
        add(vm.ellipsoid(.029, .029, .032, 12, 7), PIPE, tr(0, .102 * s, 1.135))
        add(vm.torus(.0225, .0050, 12, 4), DARK_S, along(1.098, 0, .102 * s))
        # A pickup on the inside of each prong, near the rod's end.
        add(k.block(.018, .016, .050, .004), COPPER_S, tr(0, .082 * s, .560), flat=True)
    # Collars, on their own pivots: they run up the prongs for Hold The Note.
    for i in range(3):
        c = b.bone("_collars[%d]" % i)
        for s in (-1, 1):
            b.add(vm.torus(.0290, .0100, 12, 5), PIPE_S, c, at="_collars[%d]" % i, local=tr(0, .1045 * s, 0) @ rot(x=90))
    # The crystal rod: a cut hexagon in a steel claw.
    add(vm.lathe([(.022, .392), (.033, .398), (.033, .424), (.024, .432)], 12), STEEL_S, along(0))
    add(k.bevel(vm.lathe([(.020, .405), (.0255, .425), (.0255, .800), (.0215, .850), (.0100, .880)], 6), .003), "var:_rod_mat", along(0), ao=False, flat=True)
    for i in range(3):
        a = math.radians(30 + 120 * i)
        c, s = math.cos(a), math.sin(a)
        add(vm.tube([(c * .031, s * .031, .412), (c * .032, s * .032, .450), (c * .024, s * .024, .478)], .0050, 4), STEEL_S)

    # The coiled cable, from the pack to the stock: it stretches between them.
    m = b.mat("torso").inverted() @ b.mat("_fork")
    ends = [Vector((-.098, .420, -.250)), Vector((-.200, .300, -.270)), m @ Vector((0, -.040, -.330)), m @ Vector((0, -.020, -.340))]
    turns, n = 13, 78

    def at(t):
        a, c, d, e = ends
        u = 1 - t
        return a * u ** 3 + c * 3 * u * u * t + d * 3 * u * t * t + e * t ** 3
    pts, share = [], []
    for i in range(n + 1):
        t = i / n
        p, d = at(t), (at(min(1, t + .01)) - at(max(0, t - .01))).normalized()
        x = d.cross(Vector((0, 1, 0))).normalized()
        y = d.cross(x)
        r = .017 * smoothstep(0, .08, t) * smoothstep(1, .92, t)
        a = 2 * math.pi * turns * t
        pts.append(p + (x * math.cos(a) + y * math.sin(a)) * r)
        share.append((p, t))

    def pull(co):
        t = min(share, key=lambda q: (q[0] - co).length_squared)[1]
        t = smoothstep(0, 1, t)
        return {torso: 1 - t, w: t}
    b.add(vm.tube(pts, .0066, 3), PIPE_S, pull, at="torso")


def build(b: vm.Build):
    hips, torso = b.bone("hips"), b.bone("torso")
    helmet(b)
    body(b, hips, torso)
    cape(b)
    pack(b, torso)
    for name, side in (("leg_l", 1), ("leg_r", -1)):
        leg(b, name, side)
    for side in (1, -1):
        arm(b, side)
    fork(b, torso)
