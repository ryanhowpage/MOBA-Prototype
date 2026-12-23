"""Stoker, Fighter (The Solar Tribe): the man who feeds the small suns.

Made by Opus 5.6 (Dec 2026): a sealed welder's helmet, a bolted mask over a
round shell with one narrow glowing slot; a soot-black heat suit with bellows
at the elbows, copper pauldrons and shin plates; a stitched leather apron on
braces and a coal scuttle on his hip. On his back a round iron furnace with a
barred door, two chimneys and a steam whistle on a chain. The coal shovel is
as long as he is tall, its steel worn bright and glowing along the edge.
"""

import math

import vm
from vm import Vector, lerp, rot, smoothstep, tr
from voyagers import o6kit as k

SUIT = "hull+ink"
SUIT_IN = "rgb:25211E"
COPPER = "rgb:B4602F+metal+ink"
DEEP = "rgb:7E4224+metal+ink"
IRON = "rgb:5E6266+metal+ink"
DARK = "rgb:2B2C2F+metal"
HELM = "rgb:565049+metal+ink"
APRON = "rgb:7A4E2D+ink"
STRAP = "rgb:43291A"
GLOVE = "rgb:8A5730+ink"
WOOD = "rgb:A06C3C+ink"
STEEL = "rgb:B4BABF+metal+ink"
BRASS = "rgb:C99A4A+metal"
COAL = "rgb:17171A"
SOLE = "rgb:121110"
SLOT, FIRE, HOT, TEAM = "var:_slot_mat", "var:_fire_mat", "var:_hot_mat", "team"

LIMB, GRIP_R, GRIP_L = .33, -.40, .14
OUT = rot(x=-90)  # what a lathe spins round +Y points out of his back

BODY = k.Skin([(.755, .130, .115), (.715, .225, .160), (.655, .292, .188), (.56, .318, .208), (.44, .310, .214), (.30, .285, .206),
               (.17, .262, .196), (.05, .262, .198), (-.05, .258, .192)], 2.5)
SHELL = k.Skin([(.170, .040, .042), (.158, .082, .088), (.128, .122, .134), (.080, .150, .164), (.020, .160, .175), (-.050, .158, .172),
                (-.110, .146, .158), (-.160, .124, .134)], 2.1)


def bolt(b, bone, at, p, n, r=.012, role=BRASS, h=.7):
    b.add(vm.ellipsoid(r, r, r * h, 5, 3), role, bone, at=at, local=k.place(p, n))


def lump(seed, r):
    """A lump of coal: a few flat faces."""
    f = k.cut_stone(seed, 9, (r, r * .82, r * .95), .28, .004)
    return k.sculpt(f, (0, 0, 0), *k.turn(6, 3, 52), reach=r * 2)


# ------------------------------------------------------------------ head

def head(b):
    h = b.bone("head")
    add = lambda bm, role, local=None, **kw: b.add(bm, role, h, at="head", local=local, **kw)
    add(SHELL.mesh(22, cap0=0, cap1=0), HELM)
    # A ridge over the crown and the seam round the back.
    ridge = [(0, .172 * math.cos(math.radians(a)) + .004, .178 * math.sin(math.radians(a))) for a in range(-78, 40, 13)]
    add(k.sweep(ridge, (1, 0, 0), k.chamfered(.034, .020, .006)), IRON, flat=True)
    # The mask: a bent plate, proud of the shell, with a rolled edge.
    ys = [.142, .118, .075, .030, -.030, -.085, -.135, -.182, -.205]
    half = [30, 42, 50, 53, 53, 51, 45, 36, 26]
    lift = [.010, .022, .030, .034, .036, .038, .042, .046, .046]
    rows = []
    for i in range(13):
        u = lerp(-1, 1, i / 12)
        col = []
        for y, a, q in zip(ys, half, lift):
            p, n = SHELL.around(u * a, max(y, -.155), q)
            # Flatten the middle into a facet, so it reads as a plate and not a face.
            flat = max(p.z, .150 + q) if abs(u) < .55 else p.z
            col.append((p.x, y, lerp(p.z, flat, .75)))
        rows.append(col)
    out, back = k.shell(rows, .020)
    add(vm.merge(out, back), IRON)
    edge = [r[0] for r in (rows[0],)] + rows[0][1:] + [c[-1] for c in rows[1:-1]] + list(reversed(rows[-1])) + [c[0] for c in reversed(rows[1:-1])]
    add(vm.tube(edge + [edge[0]], .0085, 5), DARK)
    front = lambda x, y: max(r[0] for r in [(lerp(a[j][2], c[j][2], (x - a[j][0]) / (c[j][0] - a[j][0] + 1e-9)),)
                                            for a, c in zip(rows, rows[1:]) for j in [min(range(len(ys)), key=lambda q: abs(ys[q] - y))] if a[j][0] <= x <= c[j][0]] or [(.19,)])
    # The slot: a copper frame round one narrow light.
    z = front(0, .035)
    frame = [(-.112, .010), (-.100, -.004), (.100, -.004), (.112, .010), (.112, .060), (.096, .074), (-.096, .074), (-.112, .060)]
    add(k.plate(frame, .034, .007), COPPER, tr(0, 0, z + .004) @ rot(x=-3), flat=True)
    add(k.block(.176, .030, .030, .005), SLOT, tr(0, .034, z + .013) @ rot(x=-3), ao=False, flat=True)
    add(k.block(.210, .016, .044, .005), DARK, tr(0, .082, z + .012) @ rot(x=14), flat=True)
    # Breather louvers and the bolts that hold the mask on.
    z = front(0, -.12)
    add(k.block(.104, .086, .020, .008), DARK, tr(0, -.112, z + .002) @ rot(x=-4), flat=True)
    for i in range(4):
        add(k.block(.086, .010, .022, .003), COPPER, tr(0, -.082 - i * .020, z + .010) @ rot(x=24), flat=True)
    for x, y in ((-.108, -.055), (.108, -.055), (-.080, -.160), (.080, -.160), (-.090, .108), (.090, .108)):
        bolt(b, h, "head", (x, y, front(x, y) + .003), (x * 2, 0, 1), .011)
    # Pivots each side, and the neck ring.
    for s in (-1, 1):
        p = tr(.158 * s, .010, -.006) @ rot(z=-90 * s)
        add(vm.cylinder(.050, .046, .026, 12, .006), COPPER, p)
        add(vm.cylinder(.026, .022, .040, 8, .005), BRASS, p)
        add(k.sweep([(.176 * s, .012, .0), (.176 * s, .030, .070), (.150 * s, .044, .125)], (0, 1, 0), k.chamfered(.030, .012, .004)), IRON, flat=True)
    add(vm.band(-.196, -.140, .142, .150, 2.1, .022, 22), DEEP)
    add(vm.lathe([(.112, -.20), (.124, -.185), (.112, -.17)], 18, False, False), SUIT_IN)


# ------------------------------------------------------------------ body

def body(b, hips, torso):
    waist = vm.split(torso, hips, .13, .20)
    b.add(BODY.mesh(26, cap0=.15), SUIT, waist, at="torso")
    b.add(vm.loft([(.02, .256, .190, 2.5), (-.07, .252, .188, 2.5), (-.13, .20, .165, 2.4)], 20, cap0=None, cap1=.5), SUIT, hips, at="torso")
    # Collar: two padded rings the helmet sits in.
    for y, r in ((.735, .176), (.772, .158)):
        b.add(vm.torus(r, .024, 18, 6), STRAP if y < .75 else SUIT_IN, torso, at="torso", local=tr(0, y, .022) @ rot(x=6))
    # Bib of the apron: a leather plate with a stitched edge and a pocket.
    ys, ang = [.565, .48, .38, .28, .19], [24, 30, 38, 47, 54]
    bib, lining = BODY.sheet([-a for a in ang], ang, ys, .016, .016, 9)
    b.add(bib, APRON, waist, at="torso")
    hem = [BODY.around(-a, y, .019)[0] for a, y in zip(reversed(ang), reversed(ys))] + [BODY.around(a, .565, .019)[0] for a in (-12, 0, 12)] + [BODY.around(a, y, .019)[0] for a, y in zip(ang, ys)]
    b.add(vm.tube(hem, .0085, 5), STRAP, waist, at="torso")
    p, n = BODY.on(-.075, .39, .024)
    b.add(k.block(.130, .110, .022, .008), APRON, waist, at="torso", local=k.place(p, n), flat=True)
    b.add(k.block(.138, .030, .030, .006), STRAP, waist, at="torso", local=k.place(p + Vector((0, .046, 0)), n), flat=True)
    for x, s in ((-.105, .13), (-.070, .16)):  # a poker and chalk in the pocket
        q, m = BODY.on(x, .39 + s * .5, .034)
        b.add(vm.cylinder(.008, .008, s * .7, 6), BRASS if x < -.1 else STEEL, waist, at="torso", local=k.place(q, m))
    # Team light on the chest, in a copper frame.
    p, n = BODY.on(.085, .44, .022)
    b.add(k.block(.110, .064, .020, .008), DEEP, torso, at="torso", local=k.place(p, n), flat=True)
    b.add(k.block(.080, .034, .028, .006), TEAM, torso, at="torso", local=k.place(p, n), ao=False, flat=True)
    # Braces over the shoulders to the furnace, with buckles.
    for s in (-1, 1):
        pts, nrm = [], []
        for x, y in ((.112, .50), (.128, .58), (.148, .66)):
            q, m = BODY.on(s * x, y, .022)
            pts.append(q); nrm.append(m)
        for q, m in (((.160, .728, .070), (0, .9, .5)), ((.164, .748, -.02), (0, 1, 0)), ((.160, .715, -.125), (0, .8, -.6)), ((.150, .62, -.195), (0, .2, -1)), ((.14, .52, -.215), (0, 0, -1))):
            pts.append(Vector((q[0] * s, q[1], q[2]))); nrm.append(Vector(m))
        b.add(vm.ribbon(pts, nrm, .056, .016), STRAP + "+ink", torso, at="torso")
        q, m = BODY.on(s * .118, .525, .034)
        b.add(k.block(.076, .050, .014, .005), BRASS, torso, at="torso", local=k.place(q, m), flat=True)
        b.add(k.block(.044, .022, .020, .003), STRAP, torso, at="torso", local=k.place(q, m), flat=True)
    # Belt, buckle and a ring of keys-sized damper wrenches at the back.
    b.add(vm.band(.115, .185, .284, .216, 2.5, .024, 26), STRAP + "+ink", waist, at="torso")
    b.add(k.block(.112, .092, .026, .010), BRASS, waist, at="torso", local=tr(0, .150, .224), flat=True)
    b.add(k.block(.066, .050, .034, .006), STRAP, waist, at="torso", local=tr(0, .150, .226), flat=True)
    # Quilted ribs down the flanks.
    for s in (-1, 1):
        for y in (.27, .355, .44):
            b.add(vm.tube([BODY.around(s * a, y, .002)[0] for a in (66, 84, 102, 120)], .014, 4, [.006, .013, .013, .006]), SUIT_IN, waist, at="torso")


def apron(b, hips, legs):
    """The skirt: one heavy panel to the shins, split by its own folds."""
    ap = b.bone("_apron")

    def at(u, t, off=0.0):
        a = math.radians(u * (62 - 6 * t))
        fold = .016 * t * math.cos(u * 8.6) + .010 * t * math.sin(u * 15 + 1)
        r = 1.0 + .10 * t + fold * 3
        x = math.sin(a) * (.282 * r + off)
        y = lerp(.06, -.60, t) - .025 * abs(u) * t + .012 * t * math.sin(u * 7)
        z = math.cos(a) * (.222 * r + .030 * t + off) - .19
        return (x, y, z)

    def rule(co):
        c = smoothstep(.06, -.10, co[1])
        return {hips: 1 - c, ap: c}
    rows = [[at(lerp(-1, 1, i / 16), j / 8) for j in range(9)] for i in range(17)]
    out, back = k.shell(rows, .016)
    b.add(out, APRON, rule, at="_apron")
    b.add(back, STRAP, rule, at="_apron")
    hem = [at(-1, j / 8, .003) for j in range(9)] + [at(lerp(-1, 1, i / 16), .985, .003) for i in range(1, 16)] + [at(1, j / 8, .003) for j in reversed(range(9))]
    b.add(vm.tube(hem, .010, 5), STRAP, rule, at="_apron")
    # A copper splash plate stitched on at the thighs, scorched leather patches, rivets.
    for u, t, w, h, r in ((-.44, .40, .13, .17, APRON), (.36, .66, .12, .11, APRON)):
        p = Vector(at(u, t, .006))
        b.add(k.block(w, h, .014, .005), r, ap, at="_apron", local=k.place(p, (p.x, .10, p.z + .19)), flat=True)
        for sx in (-1, 1):
            for sy in (-1, 1):
                q = k.place(p, (p.x, .10, p.z + .19)) @ tr(sx * (w * .5 - .016), sy * (h * .5 - .016), .009)
                b.add(vm.ellipsoid(.007, .007, .005, 5, 4), BRASS, ap, at="_apron", local=q)
    for u in (-.93, .93):
        for t in (.22, .46, .70, .92):
            p = Vector(at(u, t, .006))
            bolt(b, ap, "_apron", p, (p.x, 0, p.z + .19), .012)


# ------------------------------------------------------------------ limbs

def leg(b, name, side):
    thigh, shin = b.leg(name, -.43, -.80)
    knee = vm.split(thigh, shin, -.43, .13)
    rings = [(y, r, r * 1.04, 2.2) for y, r in ((.05, .124), (-.08, .126), (-.22, .116), (-.34, .104), (-.40, .098), (-.46, .098), (-.54, .102), (-.62, .096))]
    b.add(vm.loft(rings, 14, cap0=.4, cap1=None), SUIT, knee, at=name)
    k.boot(b, name, shin, -.88, SUIT, sole=SOLE + "+ink", toe=DEEP, w=1.24, length=1.16, top=.26, shaft=1.14)
    b.add(vm.band(-.660, -.618, .108, .112, 2.2, .018, 16), COPPER, shin, at=name)
    b.add(vm.band(-.800, -.772, .090, .098, 2.2, .014, 16), STRAP, shin, at=name)
    # Shin plate: two lapped copper sheets with rivets, and a knee cup.
    for ys, lift, a in (([-.770, -.70, -.63], .010, 60), ([-.655, -.58, -.505], .022, 64)):
        g = k.Skin([(-.80, .092, .098), (-.62, .104, .110), (-.50, .110, .116)], 2.2)
        out, inn = g.sheet(-a, a, ys, lift, .016, 9)
        b.add(out, COPPER, shin, at=name)
        for d in (-44, 44):
            p, n = g.around(d, ys[1], lift + .002)
            bolt(b, shin, name, p, n, .011)
    b.add(vm.ellipsoid(.080, .076, .050, 10, 6), DEEP, vm.split(thigh, shin, -.43, .05), at=name, local=tr(0, -.435, .088))
    b.add(vm.band(-.352, -.318, .112, .116, 2.2, .012, 16), STRAP, vm.pinned(knee, -.335), at=name)
    # Team light on the outside of the shin.
    b.add(k.block(.014, .100, .040, .004), DARK, shin, at=name, local=tr(.121 * side, -.575, -.008), flat=True)
    b.add(k.block(.018, .076, .020, .003), TEAM, shin, at=name, local=tr(.124 * side, -.575, -.008), ao=False, flat=True)


def arm(b, s, side):
    """side 1 is his left. The sleeve hangs from _reach_, the forearm from _fore_."""
    up, fore, grip, sh = b.bone("_reach_" + s), b.bone("_fore_" + s), b.bone("_grip_" + s), b.bone("arm_" + s)
    U, F = "_reach_" + s, "_fore_" + s
    b.add(vm.ellipsoid(.112, .112, .112, 10, 6), SUIT, sh, at="arm_" + s)
    b.add(vm.loft([(.02, .100, .100, 2), (-.08, .100, .102, 2), (-.18, .092, .094, 2), (-.27, .084, .086, 2), (-LIMB, .078, .080, 2)], 12, cap0=None, cap1=None), SUIT, up, at=U)
    # Bellows at the elbow.
    for y in (-.235, -.268):
        b.add(vm.torus(.086, .012, 12, 5), SUIT_IN, up, at=U, local=tr(0, y, 0))
    b.add(vm.ellipsoid(.086, .092, .086, 10, 6), SUIT, fore, at=F)
    b.add(vm.ellipsoid(.052, .062, .026, 10, 6), DEEP, fore, at=F, local=tr(0, .004, .078))
    b.add(vm.loft([(-.03, .080, .082, 2), (-.12, .080, .082, 2), (-.20, .068, .070, 2), (-.255, .058, .060, 2)], 12, cap0=None, cap1=None), SUIT, fore, at=F)
    # The gauntlet: a flared leather cuff, a copper band, a strap.
    cuff = vm.loft([(-.085, .108, .110, 2), (-.105, .108, .110, 2), (-.19, .086, .088, 2), (-.262, .070, .072, 2)], 14, cap0=None, cap1=.3)
    b.add(cuff, GLOVE, fore, at=F)
    b.add(vm.lathe([(.074, -.088), (.106, -.084)], 14, False, False), STRAP, fore, at=F)
    b.add(vm.torus(.108, .011, 14, 5), COPPER, fore, at=F, local=tr(0, -.090, 0))
    b.add(vm.band(-.215, -.185, .092, .094, 2, .016, 14), STRAP, fore, at=F)
    b.add(k.block(.034, .036, .014, .004), BRASS, fore, at=F, local=tr(0, -.20, .094), flat=True)
    # The fist round the shaft: the wrist is at the grip's +Z.
    hand = rot(z=180) @ rot(x=90) @ vm.scl(1.28, 1.28, 1.28)
    b.add(k.fist(side * -1, .019), GLOVE, grip, at="_grip_" + s, local=hand)
    b.add(vm.ellipsoid(.052, .050, .056, 8, 5), GLOVE, grip, at="_grip_" + s, local=tr(.020 * -side, 0, .062))
    # Pauldron: three lapped copper plates, a rolled rim of team light.
    for j, (r, lo, hi, y, role) in enumerate(((.158, -4, 84, .012, COPPER), (.150, -26, 14, -.022, DEEP), (.140, -50, -14, -.050, COPPER))):
        g = []
        for i in range(12):
            a = math.radians(lerp(-112, 112, i / 11))
            g.append([(side * (math.cos(a) * r * math.cos(math.radians(q)) - .006), y + r * .92 * math.sin(math.radians(q)), math.sin(a) * r * 1.06 * math.cos(math.radians(q)))
                      for q in [lerp(hi, lo, v / (3 - (j > 0))) for v in range(4 - (j > 0))]])
        out, inn = k.shell(g, .015)
        b.add(vm.merge(out, inn) if j == 2 else out, role, sh, at="arm_" + s)
        rim = [c[-1] for c in g]
        b.add(vm.tube(rim, .0095, 5), TEAM if j == 0 else DARK, sh, at="arm_" + s, ao=j != 0)
        for i in (3, 8) if j else (2, 9):
            q = Vector(g[i][2 - (j > 0)])
            bolt(b, sh, "arm_" + s, q, q - Vector((0, y, 0)), .012)


# ------------------------------------------------------------------ the furnace

def furnace(b, torso):
    f, d = b.bone("_pack"), b.bone("_door")
    add = lambda bm, role, local=None, **kw: b.add(bm, role, f, at="_pack", local=local, **kw)
    # Back pad and frame.
    add(k.block(.300, .400, .070, .018), STRAP + "+ink", tr(0, -.01, .150), flat=True)
    for s in (-1, 1):
        add(k.block(.040, .520, .036, .008), IRON, tr(.120 * s, .0, .130), flat=True)
    # The drum, open at the back round the fire.
    drum = [(.205, -.125), (.262, -.112), (.288, -.080), (.292, .10), (.284, .150), (.262, .178), (.212, .186), (.196, .176), (.190, .120)]
    add(vm.lathe(drum, 26, True, False), IRON, OUT)
    for y, r in ((-.070, .293), (.030, .296), (.130, .292)):
        add(vm.torus(r, .015, 24, 5), COPPER, OUT @ tr(0, y, 0))
    for i in range(9):
        a = math.radians(i * 40 - 30)
        add(vm.ellipsoid(.015, .015, .015, 5, 3), BRASS, tr(math.cos(a) * .296, math.sin(a) * .296, .020))
    b.add(vm.cylinder(.198, .198, .020, 22), FIRE, b.bone("_fire"), at="_fire", local=OUT, ao=False)
    add(vm.torus(.206, .022, 22, 6), DEEP, OUT @ tr(0, .180, 0))
    # Barred door on its hinge.
    dd = lambda bm, role, local=None, **kw: b.add(bm, role, d, at="_door", local=local, **kw)
    c = tr(-.18, 0, 0)
    dd(vm.torus(.166, .019, 20, 5), DARK + "+ink", c @ OUT)
    for x in (-.105, -.0525, 0, .0525, .105):
        h = 2 * math.sqrt(.162 ** 2 - x * x)
        dd(vm.tube([(0, 0, 0), (0, h, 0)], .0125, 6), DARK, c @ tr(x, -h / 2, 0))
    dd(k.block(.330, .034, .022, .006), DARK, c @ tr(0, 0, -.006), flat=True)
    dd(k.block(.052, .080, .040, .008), COPPER, c @ tr(-.172, 0, -.010), flat=True)
    dd(vm.tube([(-.180, .030, -.030), (-.180, .026, -.062), (-.180, -.060, -.066)], .011, 6), BRASS, c)
    for y in (-.060, .060):
        add(vm.cylinder(.018, .018, .050, 8, .004), COPPER, tr(.188, y - .025, -.200))
    # Ash drawer under the door, team light across it.
    add(k.block(.270, .070, .060, .010), DEEP, tr(0, -.245, -.165), flat=True)
    add(k.block(.215, .034, .070, .006), TEAM, tr(0, -.245, -.167), ao=False, flat=True)
    # Chimneys: bent up out of the drum, ringed, flared at the mouth.
    for s in (-1, 1):
        x = .16 * s
        add(vm.tube([(x * .72, .185, .010), (x * .92, .250, .016), (x, .325, .02)], .058, 10, [.064, .062, .058]), IRON)
        add(vm.lathe([(.056, .31), (.054, .56), (.058, .60), (.068, .655), (.070, .682), (.054, .682), (.046, .640), (.044, .575)], 12, False, True), IRON, tr(x, 0, .02))
        add(vm.cylinder(.044, .044, .012, 10), FIRE, tr(x, .590, .02), ao=False)
        for y, r, w in ((.330, .062, .012), (.480, .058, .010), (.672, .072, .011)):
            add(vm.torus(r, w, 12, 5), COPPER, tr(x, y, .02))
        add(k.block(.022, .060, .030, .005), DARK, tr(x, .405, -.040), flat=True)
    add(k.block(.250, .026, .022, .006), DARK, tr(0, .455, .02), flat=True)
    # Pressure dome with a gauge between them.
    add(vm.lathe([(.070, .255), (.066, .325), (.044, .365), (.014, .380)], 12, False, True), COPPER, tr(0, 0, .0))
    add(vm.cylinder(.040, .040, .022, 12, .004), BRASS, tr(0, .318, -.050) @ OUT)
    add(vm.cylinder(.030, .030, .026, 10), TEAM, tr(0, .318, -.050) @ OUT, ao=False)
    # Steam pipes down the sides into the belt.
    for s in (-1, 1):
        add(vm.tube([(.250 * s, -.140, .040), (.310 * s, -.190, .080), (.300 * s, -.260, .160), (.250 * s, -.300, .260)], .020, 6), COPPER)
    # The whistle on its own bracket, with a chain down to his left hand.
    w = b.bone("_whistle")
    add(k.block(.030, .030, .080, .006), DARK, tr(.262, .20, .035), flat=True)
    ww = lambda bm, role, local=None: b.add(bm, role, w, at="_whistle", local=local)
    ww(vm.lathe([(.016, -.09), (.030, -.07), (.030, -.02), (.020, -.010), (.020, .005), (.031, .012), (.031, .070), (.012, .090)], 12), BRASS)
    ww(vm.tube([(0, .02, .01), (.012, -.04, .050), (.016, -.15, .070)], .006, 5), DARK)
    ww(vm.torus(.022, .006, 10, 5), COPPER, tr(.016, -.172, .070) @ rot(x=90))


# ------------------------------------------------------------------ scuttle and shovel

def scuttle(b):
    s = b.bone("_scuttle")
    add = lambda bm, role, local=None, **kw: b.add(bm, role, s, at="_scuttle", local=local, **kw)
    add(vm.lathe([(.072, -.225), (.080, -.215), (.104, -.03), (.116, -.020), (.108, -.012), (.092, -.05), (.090, -.07)], 16, True, True), DEEP)
    for y, r in ((-.185, .086), (-.085, .099)):
        add(vm.torus(r, .008, 16, 5), COPPER, tr(0, y, 0))
    for i in range(7):
        a = i * 2.4
        r = 0 if i == 6 else .052
        add(lump(i, .040), COAL, tr(r * math.cos(a), -.028 + (.030 if i == 6 else .006 * (i % 3)), r * math.sin(a)) @ rot(y=i * 50), flat=True)
    add(vm.tube([(0, -.02, -.108), (.0, .055, -.080), (0, .085, 0), (0, .055, .080), (0, -.02, .108)], .0085, 6), BRASS)
    b.add(k.block(.040, .070, .050, .008), STRAP, b.bone("hips"), at="_scuttle", local=tr(-.050, .085, 0), flat=True)


def blade(u, v, off=0.0):
    """The scoop, u -1..1 across and v 0..1 from the shoulder to the lip."""
    w = .158 * (1.0 - .05 * v) * (1.0 if v < .80 else 1.0 - .16 * ((v - .80) / .20) ** 2)
    y = .64 + .47 * v + (.030 * (1 - u * u) if v > .99 else .030 * (1 - u * u) * v ** 6)
    dish = .062 * abs(u) ** 2.6 * (1.0 - .55 * v)
    return (u * w, y, -.030 + dish + .030 * v * v + off)


def shovel(b):
    s = b.bone("_shovel")
    add = lambda bm, role, local=None, **kw: b.add(bm, role, s, at="_shovel", local=local, **kw)
    # Ash shaft with worn leather at both holds.
    add(vm.tube([(0, y, 0) for y in (-.60, -.42, -.2, 0, .2, .40, .56)], .0215, 8), WOOD)
    for y, h in ((GRIP_R - .10, .20), (GRIP_L - .12, .27)):
        n = int(h / .045)
        wrap = []
        for i in range(n):
            wrap += [(y + i * .045, .0238, .0238, 2), (y + i * .045 + .0225, .0265, .0265, 2)]
        add(vm.loft(wrap, 8, cap0=0, cap1=0), STRAP)
    # D handle in copper.
    add(vm.cylinder(.030, .026, .060, 10, .004), DEEP, tr(0, -.625, 0))
    add(vm.tube([(0, -.605, 0), (.030, -.640, 0), (.066, -.680, 0), (.070, -.735, 0)], .0145, 7), DEEP)
    add(vm.tube([(0, -.605, 0), (-.030, -.640, 0), (-.066, -.680, 0), (-.070, -.735, 0)], .0145, 7), DEEP)
    add(vm.cylinder(.019, .019, .172, 8, .004), WOOD, tr(.086, -.735, 0) @ rot(z=90))
    # Socket, two straps down the back of the blade.
    add(vm.lathe([(.028, .42), (.034, .44), (.036, .56), (.030, .66), (.014, .74)], 10), DEEP)
    for y in (.455, .545):
        add(vm.torus(.035, .007, 12, 5), COPPER, tr(0, y, 0))
    # The blade: dished, its shoulders turned up.
    rows = [[blade(lerp(-1, 1, i / 10), j / 9) for j in range(10)] for i in range(11)]
    front, back = k.shell(rows, .016)
    add(front, IRON)
    add(back, STEEL)
    add(k.sweep([blade(lerp(-1, 1, i / 6), 0, .0) for i in range(7)], (0, 1, 0), k.chamfered(.034, .030, .008)), IRON, flat=True)
    lip = [blade(-1, .50), blade(-1, .72), blade(-1, .90)] + [blade(lerp(-1, 1, i / 8), 1.0) for i in range(9)] + [blade(1, .90), blade(1, .72), blade(1, .50)]
    b.add(vm.tube(lip, .014, 6, [.004, .012] + [.014] * (len(lip) - 4) + [.012, .004]), HOT, b.bone("_shovel_edge"), at="_shovel", ao=False)
    # The load: coal, some of it alight.
    ld = b.bone("_load")
    spots = [(-.070, -.10), (.004, -.12), (.074, -.09), (-.082, -.015), (-.010, -.030), (.070, .0), (-.050, .070), (.030, .066), (.0, .0)]
    for i, (x, y) in enumerate(spots):
        top = i == 8
        b.add(lump(20 + i, .050 - .004 * (i % 3)), COAL, ld, at="_load", local=tr(x, y, -.022 + (.045 if top else .0)) @ rot(y=i * 40), flat=True)
    for i, (x, y) in enumerate(((-.036, -.060), (.040, -.050), (.046, .040), (-.034, .030), (.004, .105), (-.092, .05))):
        b.add(lump(40 + i, .028), HOT, ld, at="_load", local=tr(x, y, .006), ao=False, flat=True)


def build(b):
    hips, torso = b.bone("hips"), b.bone("torso")
    head(b)
    body(b, hips, torso)
    apron(b, hips, None)
    for s, side in (("l", 1), ("r", -1)):
        leg(b, "leg_" + s, side)
        arm(b, s, side)
    furnace(b, torso)
    scuttle(b)
    shovel(b)
