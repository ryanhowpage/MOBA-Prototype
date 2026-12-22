"""Torque, Fighter (Kestrel industry): a squat drill-rig mech.

Made by Opus 5.6 (Dec 2026): an engine block of a body in scuffed orange
plate, with a tachometer, a gated clutch lever and a hazard board on his
chest; an excavator cab for a head, with a scowling amber windshield and a
toothed bucket for a jaw; square shoulders lit in the team color, one of them
scratched with eleven tally marks for the eleven days he kept the flywheel
turning by hand; short legs on crawler tracks. The flywheel stands in a slot
down his back, on a fork, and still wears the hand crank he turned it with.
His spanner has a jaw at each end and is as long as he is tall.
"""

import math

import vm
from vm import Vector, lerp, rot, tr
from voyagers import o6kit as k

INKED = "rgb:FFFFFF+ink"
PLAIN = "rgb:FFFFFF"
METAL = "rgb:FFFFFF+metal"
STEELINK = "rgb:FFFFFF+metal+ink"
HULL = "hull+ink"
RIM = "var:_rim_mat"
LAMP = "var:_lamp_mat"

FRAME = "4B4A4C"
BLACK = "1E1D1F"
STEEL = "B9BCC0"
IRON = "77797F"
CREAM = "E9E0C8"
AMBER = "FFC44A"
RED = "D23A22"
BRASS = "C79243"
RUST = "8E4A2A"

TILT = 15.0  # how far the spanner leans off the line of his arm, so it clears it


def tone(h):
    c = tuple(k.srgb(h))
    return lambda co: c


class Pen:
    """Adds painted pieces to one node of the rig."""

    def __init__(self, b, at, rule=None):
        self.b, self.at = b, at
        self.rule = b.bone(at) if rule is None else rule

    def __call__(self, bm, color, local=None, role=PLAIN, flat=True, ao=True):
        self.b.add(bm, role, self.rule, at=self.at, local=local, ao=ao, flat=flat, color=tone(color))

    def hull(self, bm, local=None, flat=True, ink=True):
        self.b.add(bm, HULL if ink else "hull", self.rule, at=self.at, local=local, flat=flat)

    def lit(self, bm, role, local=None, flat=True):
        self.b.add(bm, role, self.rule, at=self.at, local=local, ao=False, flat=flat)

    def bolts(self, spots, face=None, r=.013, color=STEEL):
        """Hex bolt heads on a face whose +Z points out."""
        bm = vm.merge(*[vm.moved(vm.cylinder(r, r * .8, r * .9, 6), tr(*p) @ rot(x=90)) for p in spots])
        self(bm, color, face, METAL)


def stack(rows, c, w=.0):
    """A block built up of chamfered rectangles: (y, width, depth[, z])."""
    bm = k.sweep([(0, r[0], r[3] if len(r) > 3 else 0) for r in rows], (1, 0, 0), [k.chamfered(r[1], r[2], min(c, r[1] * .3, r[2] * .3)) for r in rows])
    return k.bevel(bm, w) if w else bm


def side_on(outline, width, w=.008):
    """A shape drawn from the side, as (z, y) points, `width` across."""
    return vm.moved(vm.slab(outline, width, w, 1), rot(y=-90))


def across(r, h, segs=14, bevel=.0):
    """A round pin along X, centered."""
    return vm.moved(vm.cylinder(r, r, h, segs, bevel), rot(z=90) @ tr(0, -h * .5, 0))


def facing(r0, r1, h, segs=16, bevel=.0):
    """A round boss sticking out along +Z from 0 to h."""
    return vm.moved(vm.cylinder(r0, r1, h, segs, bevel), rot(x=90))


def stripes(w, h, n, lean, depth, duty=.5):
    """Hazard bars, cut off square at the ends of a w by h board (XY plane)."""
    out = []
    pitch = w / n
    for i in range(-3, n + 3):
        x = -w / 2 + pitch * i
        quad = [(x - lean / 2, -h / 2), (x + pitch * duty - lean / 2, -h / 2), (x + pitch * duty + lean / 2, h / 2), (x + lean / 2, h / 2)]
        for sgn in (1, -1):  # clip to the board, left then right
            cut = []
            for a, b in zip(quad, quad[1:] + quad[:1]):
                da, db = w / 2 - a[0] * sgn, w / 2 - b[0] * sgn
                if da >= 0:
                    cut.append(a)
                if da * db < 0:
                    t = da / (da - db)
                    cut.append((lerp(a[0], b[0], t), lerp(a[1], b[1], t)))
            quad = cut
            if len(quad) < 3:
                break
        if len(quad) >= 3 and max(p[0] for p in quad) - min(p[0] for p in quad) > .012:
            out.append(vm.slab(quad, depth, 0))
    return vm.merge(*out)


# ------------------------------------------------------------------ body

def body(b):
    hips, torso = b.bone("hips"), b.bone("torso")
    waist = vm.split(torso, hips, .10, .16)
    p, w = Pen(b, "torso", torso), Pen(b, "torso", waist)
    pel = Pen(b, "torso", hips)

    # Pelvis, a bellows waist, and the team light all the way round it.
    pel(stack([(-.09, .36, .28), (-.04, .48, .36), (.07, .50, .38), (.10, .46, .34)], .07, .008), FRAME, None, INKED)
    pel.hull(side_on([(.17, .085), (.215, .085), (.225, -.03), (.19, -.115), (.15, -.115)], .20))
    pel.bolts([(-.07, .05, .222), (.07, .05, .222)])
    for y in (.115, .155):
        w(stack([(y - .018, .54, .38), (y, .60, .43), (y + .018, .54, .38)], .08), BLACK, None, PLAIN)
    w.lit(stack([(.182, .70, .49), (.236, .70, .49)], .095, .008), "team")
    w(stack([(.166, .68, .47), (.182, .72, .51), (.183, .60, .40)], .095), FRAME, None, INKED)

    # The engine block.
    p(stack([(.236, .64, .44), (.262, .76, .53), (.290, .76, .53)], .09), FRAME, None, INKED)
    p.hull(stack([(.285, .80, .53), (.335, .87, .57), (.605, .89, .57), (.695, .80, .50), (.748, .66, .42)], .095, .012))
    p(stack([(.745, .60, .37), (.775, .58, .35)], .08, .006), FRAME, None, INKED)

    # Hazard board across the front.
    board = tr(0, .390, .287)
    p(k.block(.650, .150, .026, .008), BLACK, board, INKED)
    p(stripes(.610, .112, 8, .085, .010, .52), AMBER, board @ tr(0, 0, .014), ao=False)
    p.bolts([(x, y, .013) for x in (-.315, .315) for y in (-.062, .062)], board, .010)

    # Tachometer, with a red zone it is happy to sit in.
    g = tr(-.205, .578, .283)
    p(facing(.108, .100, .036, 20, .008), IRON, g, STEELINK, False)
    p(facing(.082, .082, .040, 20), CREAM, g)
    ticks, hot = [], []
    for i in range(9):
        a = math.radians(-125 + 250 * i / 8)
        t = vm.moved(k.bar(.008 if i % 2 else .013, .018, .004), tr(math.sin(a) * .066, math.cos(a) * .066, .042) @ rot(z=-math.degrees(a)))
        (hot if i > 5 else ticks).append(t)
    p(vm.merge(*ticks), BLACK, g)
    arc = [(math.sin(math.radians(a)) * .069, math.cos(math.radians(a)) * .069, .041) for a in range(62, 127, 13)]
    p(vm.merge(k.sweep(arc, (0, 0, 1), k.chamfered(.004, .022, .001)), vm.moved(k.block(.012, .078, .006, .002, (.35, 1)), tr(0, 0, .046) @ rot(z=-88) @ tr(0, .026, 0))), RED, g)
    p(facing(.016, .012, .012, 8), BLACK, g @ tr(0, 0, .040))

    # Clutch gate: a slotted steel plate the lever stands in.
    c = tr(.22, .612, .284)
    p(k.block(.130, .215, .022, .008), STEEL, c, STEELINK)
    p(k.block(.046, .165, .028, .006), BLACK, c)
    p.bolts([(x, y, .010) for x in (-.050, .050) for y in (-.090, .090)], c, .009, IRON)
    p(vm.moved(vm.lathe([(.040, 0), (.042, .010), (.030, .022), (.033, .030), (.022, .042)], 10), rot(x=80)), BLACK, tr(.22, .592, .292), PLAIN, False)
    lv = Pen(b, "_lever")
    # Cranked outward, so the knob clears his jaw.
    lv(vm.tube([(0, -.02, .030), (.010, .060, .062), (.052, .105, .074), (.062, .175, .078)], .015, 8), STEEL, None, STEELINK, False)
    lv(vm.cylinder(.026, .022, .026, 8), BRASS, tr(.061, .150, .077), METAL)
    lv.lit(vm.ellipsoid(.044, .048, .044, 12, 8), LAMP, tr(.063, .212, .080), False)
    # Radiator louvers between them.
    for i in range(4):
        p(k.block(.110, .020, .026, .005), BLACK, tr(.006, .515 + i * .038, .287) @ rot(x=-22))

    # Flanks: a vent, bolts and a jerrycan of oil on his right.
    for s in (-1, 1):
        f = tr(.440 * s, .43, -.02) @ rot(y=90 * s)
        for i in range(3):
            p(k.block(.200, .022, .024, .005), BLACK, f @ tr(0, -.055 + i * .046, 0) @ rot(x=-20))
        p.bolts([(x, y, .0) for x in (-.150, .150) for y in (-.075, .070)], f, .012)
        # A lifting eye on each corner of the deck.
        p(vm.moved(vm.torus(.034, .011, 12, 6), rot(z=90)), STEEL, tr(.285 * s, .765, .10), METAL, False)

    # Exhausts with heat shields.
    for s, name in ((1, "_cap_l"), (-1, "_cap_r")):
        e = tr(.36 * s, 0, -.27)
        p(vm.tube([(.30 * s, .44, -.20), (.35 * s, .455, -.255), (.36 * s, .52, -.27), (.36 * s, .60, -.27)], .036, 10), IRON, None, STEELINK, False)
        p(vm.lathe([(.036, .58), (.054, .60), (.054, .86), (.040, .88), (.040, .955), (.047, .960), (.047, .975), (.030, .975), (.030, .93)], 12), IRON, e, STEELINK, False)
        slots = [vm.moved(k.bar(.016, .055, .010), rot(y=a) @ tr(0, y, .052)) for a in (90 * s - 45, 90 * s, 90 * s + 45, 180, 180 + 40 * s) for y in (.66, .74, .82)]
        p(vm.merge(*slots), BLACK, e)
        q = Pen(b, name)
        q(vm.moved(vm.cylinder(.050, .046, .012, 10), tr(0, .010, .046)), RUST, rot(x=-28), INKED)
        q(across(.010, .050, 6), STEEL, None, METAL)

    # The slot the flywheel stands in, down his back and over the deck.
    p(k.block(.170, .500, .030, .004), BLACK, tr(0, .52, -.272))
    p(k.block(.170, .016, .300, .004), BLACK, tr(0, .776, -.04))
    for s in (-1, 1):
        p(k.block(.026, .034, .290, .006), STEEL, tr(.092 * s, .784, -.035), METAL)
    # The fork that carries it, edged with the team light.
    fork = [(-.215, .275), (-.300, .275), (-.355, .345), (-.375, .640), (-.480, .800), (-.485, .905), (-.430, .965), (-.350, .965), (-.215, .745)]
    for s in (-1, 1):
        p.hull(side_on(fork, .046, .010), tr(.128 * s, 0, 0))
        edge = [(.128 * s, y, z) for z, y in ((-.368, .365), (-.388, .640), (-.492, .797), (-.498, .902))]
        p.lit(k.sweep(edge, (1, 0, 0), k.chamfered(.030, .020, .005)), "team")
        p(across(.062, .024, 14, .005), STEEL, tr(.156 * s, .87, -.39), METAL, False)
        p.bolts([(z, y, 0) for z, y in ((.265, .33), (.265, .62), (.335, .50))], tr(.151 * s, 0, 0) @ rot(y=90 * s) @ vm.scl(s, 1, 1), .012)
    # Back plates either side of it.
    for s in (-1, 1):
        f = tr(.262 * s, .47, -.285) @ rot(y=180)
        p(k.block(.150, .240, .020, .008), FRAME, f, INKED)
        for i in range(4):
            p(k.block(.110, .018, .022, .004), BLACK, f @ tr(0, -.075 + i * .048, .010) @ rot(x=-20))

    # Hoist chain off the front of his belt, and a rag at the back.
    pel(k.block(.070, .050, .050, .008), FRAME, tr(.20, .115, .235), INKED)
    ch = Pen(b, "_chain")
    links = []
    for i in range(6):
        link = vm.deform(vm.torus(.019, .0065, 10, 5), lambda co: Vector((co.x, co.y, co.z * 1.45)))
        links.append(vm.moved(link, tr(0, -.022 - i * .042, 0) @ rot(y=90 * (i % 2)) @ rot(x=90)))
    ch(vm.merge(*links), STEEL, None, METAL, False)
    ch(k.block(.040, .034, .034, .006), IRON, tr(0, -.285, 0), INKED)
    hook = [(0, -.29), (0, -.325), (.032, -.345), (.044, -.378), (.024, -.408), (-.014, -.410), (-.038, -.382), (-.036, -.360)]
    ch(vm.tube([(x, y, 0) for x, y in hook], .013, 8, [.012, .012, .014, .015, .015, .013, .010, .005]), AMBER, None, INKED, False)
    rg = Pen(b, "_rag")
    rows = [[(lerp(-.055, .055, u / 6) * (1 + .5 * v / 4), -.045 * v + .012 * math.sin(u * 1.9) * (v > 2), -.012 - .016 * math.sin(u * 2.1 + .6) * (v / 4 + .25) - .012 * v / 4)
             for v in range(5)] for u in range(7)]
    out, back = k.shell(rows, .008)
    spot = k.srgb(CREAM), k.srgb("6A5E4C")
    b.add(vm.merge(out, back), INKED, rg.rule, at="_rag", color=lambda co: tuple(spot[1] if (co.x - .02) ** 2 + (co.y + .12) ** 2 < .0016 or (co.x + .04) ** 2 + (co.y + .09) ** 2 < .0007 else spot[0]))
    pel(k.block(.120, .040, .034, .006), FRAME, tr(-.18, .118, -.204), INKED)


# ------------------------------------------------------------------ cab

def head(b):
    p = Pen(b, "head")
    p(vm.lathe([(.120, -.105), (.140, -.095), (.140, -.080), (.125, -.070)], 18), IRON, tr(0, 0, .170), METAL, False)
    cab = [(.062, -.085), (.300, -.085), (.342, -.052), (.330, .040), (.372, .084), (.350, .118), (.250, .158), (.100, .158), (.062, .120)]
    shell = side_on(cab, .430, .014)
    # Narrower at the front than at the back.
    vm.deform(shell, lambda co: Vector((co.x * lerp(1.0, .88, vm.smoothstep(.10, .36, co.z)), co.y, co.z)))
    p.hull(shell)
    # Windshield: black glass, a steel sill, two scowling eyes.
    glass = tr(0, -.004, .334) @ rot(x=-7)
    p(k.plate(k.chamfered(.352, .086, .016), .020, .004), BLACK, glass)
    for s in (-1, 1):
        eye = [(.026 * s, -.020), (.140 * s, -.006), (.152 * s, .012), (.146 * s, .030), (.030 * s, .006)]
        p.lit(vm.slab(eye if s > 0 else eye[::-1], .010, .002, 1), LAMP, glass @ tr(0, 0, .010))
    p(k.block(.372, .018, .032, .005), STEEL, glass @ tr(0, -.050, .004), METAL)
    # A black peak over it and a stripe back over the roof, seen from above.
    p(k.block(.390, .018, .060, .006), BLACK, tr(0, .112, .352) @ rot(x=20), INKED)
    for x in (-.036, .036):
        p(k.block(.036, .010, .140, .003), CREAM, tr(x, .159, .180))
    # Doors with a team light, and the jaw's hinge pins.
    for s in (-1, 1):
        f = tr(.214 * s, .035, .175) @ rot(y=90 * s)
        p(k.plate(k.chamfered(.170, .120, .020), .018, .005), FRAME, f)
        p.lit(k.block(.120, .026, .020, .004), "team", f @ tr(0, .026, .003))
        for i in range(2):
            p(k.block(.120, .014, .020, .003), BLACK, f @ tr(0, -.012 - i * .026, .002))
        p(across(.040, .030, 12, .005), STEEL, tr(.222 * s, -.050, .160), METAL, False)
    # Roll bar with two work lights.
    pts = [(-.196, .10, .085), (-.196, .205, .100), (-.160, .240, .110), (.160, .240, .110), (.196, .205, .100), (.196, .10, .085)]
    p(vm.tube(pts, .015, 8), FRAME, None, INKED, False)
    for s in (-1, 1):
        lamp = tr(.095 * s, .232, .118) @ rot(x=8)
        p(vm.moved(vm.lathe([(.022, -.030), (.044, -.012), (.050, .030), (.050, .042), (.041, .042)], 12), rot(x=90)), FRAME, lamp, INKED, False)
        p.lit(vm.moved(vm.ellipsoid(.041, .013, .041, 12, 6), rot(x=90)), LAMP, lamp @ tr(0, 0, .036), False)
    # The bucket jaw: a curved scoop with teeth over the sill.
    j = Pen(b, "_jaw")
    o = tr(0, .05, -.16)
    scoop = [(.140, -.075), (.140, -.015), (.200, -.020), (.225, -.066), (.352, -.066), (.392, -.050), (.402, -.080), (.376, -.128), (.320, -.150), (.200, -.128)]
    jaw = side_on(scoop, .400, .009)
    j(jaw, IRON, o, STEELINK)
    j(k.block(.330, .012, .030, .004), BLACK, o @ tr(0, -.108, .392) @ rot(x=-30))
    for x in (-.150, -.050, .050, .150):
        j(k.block(.054, .054, .026, .005, (.45, .6)), STEEL, o @ tr(x, -.042, .398) @ rot(x=-10), STEELINK)
    for s in (-1, 1):
        j.hull(k.plate(k.chamfered(.110, .070, .018), .018, .005), o @ tr(.203 * s, -.090, .290) @ rot(y=90 * s), True, False)


# ------------------------------------------------------------------ flywheel

def flywheel(b):
    p = Pen(b, "_wheel")
    turn = rot(z=90)  # lathe axis (+Y) onto the axle (X)
    p(vm.moved(k.sweep([(0, math.cos(2 * math.pi * i / 36) * .400, math.sin(2 * math.pi * i / 36) * .400) for i in range(36)], (1, 0, 0),
                       k.chamfered(.116, .080, .016), close=True), tr()), IRON, None, STEELINK)
    # The glowing band round the outside.
    p.lit(k.sweep([(0, math.cos(2 * math.pi * i / 40) * .452, math.sin(2 * math.pi * i / 40) * .452) for i in range(40)], (1, 0, 0),
                  k.chamfered(.086, .036, .010), close=True), RIM)
    for i in range(6):
        a = 60 * i + 12
        at = rot(x=a) @ tr(0, .436, 0)
        p(k.block(.124, .092, .052, .008), BLACK, at)
        for s in (-1, 1):
            p(across(.012, .010, 6), STEEL, at @ tr(.064 * s, -.012, 0), METAL)
    # Curved spokes, and heavy bolts round the rim to show it turning.
    for i in range(5):
        pts = []
        for r, d in ((.075, 0), (.160, 16), (.260, 20), (.372, 10)):
            a = math.radians(72 * i + d)
            pts.append((0, math.cos(a) * r, math.sin(a) * r))
        p(k.bevel(k.sweep(pts, (1, 0, 0), [k.chamfered(.070, w, .010) for w in (.085, .062, .054, .080)]), .003), FRAME, None, INKED)
    p(vm.lathe([(.070, -.085), (.096, -.070), (.096, .070), (.070, .085)], 16), IRON, turn, STEELINK, False)
    for s in (-1, 1):
        p.lit(vm.lathe([(.050, 0), (.066, .008), (.066, .024), (.050, .030)], 16), LAMP, turn @ vm.scl(1, s, 1) @ tr(0, .078, 0), False)
    # The hand crank, on his left, worn bright where he held it.
    p(across(.026, .090, 10), STEEL, tr(.165, 0, 0), METAL, False)
    p(k.plate([(-.026, -.035), (.026, -.035), (.020, .170), (-.020, .170)], .022, .005), STEEL, tr(.198, 0, 0) @ rot(x=-35) @ rot(y=90), STEELINK)
    grip = rot(x=-35) @ tr(.208, .148, 0) @ rot(z=-90)
    p(vm.lathe([(.018, 0), (.027, .012), (.024, .045), (.028, .080), (.018, .094)], 10), RED, grip, INKED, False)


# ------------------------------------------------------------------ limbs

def hand(p, side, m, grip):
    """A three-fingered steel fist round a bar along +Y through the origin of
    `m`. `grip` opens the fingers (1 closes them on the spanner)."""
    p(k.block(.135, .165, .062, .012), FRAME, m @ tr(0, 0, -.074), INKED)
    p(k.block(.105, .120, .030, .006), IRON, m @ tr(0, 0, -.108), METAL)
    o = side
    path = [(.078, -.066), (.094, .0), (.070, .062), (.010, .080), (-.040, .058)]
    path = [(x * lerp(1.0, 1.22, grip) + (.02 * grip), z * lerp(1.0, 1.5, grip) + .03 * grip * (i > 2)) for i, (x, z) in enumerate(path)]
    for y in (-.056, 0, .056):
        p(k.sweep([(x * o, y, z) for x, z in path], (0, 1, 0), [k.chamfered(.046, d, .010) for d in (.044, .046, .042, .038, .026)]), IRON, m, STEELINK)
        for i in (1, 2):
            x, z = path[i]
            p(vm.cylinder(.027, .027, .050, 8), BLACK, m @ tr(x * o, y - .025, z))
    th = [(-.066, -.070), (-.092, -.010), (-.076, .046), (-.040, .074 + .05 * grip)]
    p(k.sweep([(x * o * lerp(1, 1.1, grip), .030, z) for x, z in th], (0, 1, 0), [k.chamfered(.056, d, .010) for d in (.040, .044, .038, .024)]), IRON, m, STEELINK)


def arm(b, name, side):
    left = side > 0
    if left:
        upper, fore = b.arm(name, -.30)
        u, f = Pen(b, name, upper), Pen(b, name, fore)
    else:  # the spanner follows the straight arm, so this one has no elbow
        u = f = Pen(b, name, b.bone(name))
    s = side
    # Shoulder block: orange, a black cap, the team light round its hem.
    c = tr(.035 * s, .035, 0)
    u.hull(stack([(-.090, .300, .330), (-.060, .330, .360), (.075, .330, .360), (.120, .270, .300)], .055, .010), c)
    u.lit(stack([(-.114, .302, .332), (-.088, .302, .332)], .055), "team", c)
    u(stack([(-.135, .270, .300), (-.112, .290, .320)], .055), FRAME, c, INKED)
    u(k.block(.180, .018, .215, .006), FRAME, c @ tr(0, .124, 0))
    u(stripes(.170, .150, 3, .070, .008, .5), AMBER, c @ tr(0, .134, 0) @ rot(x=-90), ao=False)
    out = c @ tr(.166 * s, .008, 0) @ rot(y=90 * s)
    if left:  # eleven days: two fives and one more
        marks = []
        for g, x0 in enumerate((-.110, .005)):
            marks += [vm.moved(k.bar(.010, .078, .006), tr(x0 + i * .021, 0, .002) @ rot(z=4 - 3 * ((i + g) % 3))) for i in range(4)]
            marks.append(vm.moved(k.bar(.010, .112, .008), tr(x0 + .031, 0, .003) @ rot(z=-62)))
        marks.append(vm.moved(k.bar(.010, .078, .006), tr(.112, 0, .002)))
        u(vm.merge(*marks), CREAM, out)
    else:
        u(k.plate(k.chamfered(.220, .092, .022), .018, .005), FRAME, out)
        u.bolts([(x, y, .009) for x in (-.080, .080) for y in (-.024, .024)], out, .011)
        # The cradle the spanner lies in.
        for x in (-.062, .062):
            u(k.block(.024, .070, .120, .006), STEEL, tr(x, -.005, .235), STEELINK)
        u(k.block(.130, .070, .040, .006), BLACK, tr(0, -.005, .190), INKED)
    # Upper arm: a ram between two rods.
    u(vm.cylinder(.078, .074, .220, 14), FRAME, tr(0, -.310, 0), INKED, False)
    for x in (-1, 1):
        u(vm.cylinder(.017, .017, .180, 8), STEEL, tr(.078 * x, -.300, .030), METAL, False)
        u(vm.cylinder(.026, .026, .070, 8), BLACK, tr(.078 * x, -.190, .030), PLAIN, False)
    f(across(.082, .215, 16, .008), IRON, tr(0, -.300, -.01), STEELINK, False)
    f(across(.040, .232, 10), AMBER, tr(0, -.300, -.01), PLAIN, False)
    # Gauntlet.
    z = -.030
    f.hull(stack([(-.345, .190, .160, z), (-.375, .250, .205, z), (-.490, .264, .215, z), (-.525, .225, .180, z)], .050, .008))
    f(stack([(-.522, .205, .165, z), (-.545, .205, .165, z)], .045), BLACK, None, INKED)
    for i in range(3):
        f(k.block(.012, .090, .030, .003), BLACK, tr(.130 * s, -.435, z - .055 + i * .050) @ rot(x=25))
    f(vm.cylinder(.060, .060, .070, 12), FRAME, tr(0, -.610, z + .01), PLAIN, False)
    if left:
        hand(f, s, tr(0, -.660, .060) @ rot(x=TILT), 1.0)
    else:
        hand(f, s, tr(0, -.670, .080) @ rot(x=TILT), 0.0)


def leg(b, name, side):
    p = Pen(b, name)  # stiff, like the machine he is: no knee bend
    p(vm.ellipsoid(.120, .105, .125, 14, 8), FRAME, tr(0, -.02, 0), INKED, False)
    p(vm.cylinder(.072, .076, .260, 14), FRAME, tr(0, -.32, 0), INKED, False)
    # Thigh plate, knee pin, shin.
    p.hull(stack([(-.080, .215, .235, .01), (-.110, .255, .275, .01), (-.235, .255, .275, .01), (-.270, .205, .225, .01)], .050, .010))
    p.bolts([(-.080, -.215, .148), (.080, -.215, .148)])
    p(across(.066, .235, 14, .008), STEEL, tr(0, -.312, .012), STEELINK, False)
    p(across(.030, .252, 8), BLACK, tr(0, -.312, .012), PLAIN, False)
    p.hull(stack([(-.345, .190, .200, .015), (-.375, .230, .245, .02), (-.500, .262, .300, .03), (-.535, .240, .270, .03)], .055, .010))
    shin = tr(0, -.445, .168) @ rot(x=-12)
    p(k.block(.170, .070, .016, .005), BLACK, shin)
    p(stripes(.156, .056, 3, .045, .008, .52), AMBER, shin @ tr(0, 0, .009), ao=False)
    for s in (-1, 1):
        p(vm.cylinder(.015, .015, .150, 8), STEEL, tr(.062 * s, -.42, -.115), METAL, False)
    # Crawler track: a belt round two sprockets, with cleats.
    zc, half, r, yc = .055, .160, .086, -.634
    loop = []
    for i in range(7):
        a = math.radians(90 - 180 * i / 6)
        loop.append((0, yc + r * .88 * math.sin(a), zc + half + r * math.cos(a)))
    for i in range(7):
        a = math.radians(-90 - 180 * i / 6)
        loop.append((0, yc + r * .88 * math.sin(a), zc - half + r * math.cos(a)))
    p(k.sweep(loop, (1, 0, 0), k.chamfered(.205, .024, .006), close=True), BLACK, None, INKED)
    n = len(loop)
    total, legs = 0.0, []
    for i in range(n):
        d = (Vector(loop[(i + 1) % n]) - Vector(loop[i])).length
        legs.append((total, d))
        total += d
    cleats = []
    for c in range(18):
        t = total * c / 18
        i = max(j for j in range(n) if legs[j][0] <= t)
        a, z1 = Vector(loop[i]), Vector(loop[(i + 1) % n])
        q = a.lerp(z1, (t - legs[i][0]) / legs[i][1])
        d = (z1 - a).normalized()
        cleats.append(vm.moved(k.bar(.216, .016, .024), tr(*q) @ rot(x=-math.degrees(math.atan2(d.y, d.z))) @ tr(0, .012, 0)))
    p(vm.merge(*cleats), IRON, None, METAL)
    p(k.block(.168, .110, .330, .010), FRAME, tr(0, yc, zc))
    for s in (-1, 1):
        for z in (-half, 0, half):
            big = z != 0
            p(across(.058 if big else .036, .022, 12), IRON, tr(.088 * s, yc if big else yc - .030, zc + z), METAL, False)
            p(across(.024, .012, 8), AMBER if big else BLACK, tr(.102 * s, yc if big else yc - .030, zc + z), PLAIN, False)
    # Toe guard over the front of the track.
    guard = []
    for a in (75, 50, 25, 2):
        a = math.radians(a)
        guard.append((0, yc + (r + .030) * .95 * math.sin(a), zc + half + (r + .030) * math.cos(a)))
    p.hull(k.sweep([(0, yc + .106, zc + .070)] + guard, (1, 0, 0), k.chamfered(.236, .018, .006)))


# ------------------------------------------------------------------ spanner

def jaw(r, mouth):
    """Outline of an open spanner jaw round the origin, its mouth toward +Y."""
    pts = []
    for i in range(15):
        a = math.radians(lerp(24, 336, i / 14))
        q = r * (1 + .10 * max(0, math.cos(a)) ** 2)
        pts.append((math.sin(a) * q, math.cos(a) * q))
    pts += [(-mouth, r * .62), (-mouth, -r * .12), (-mouth * .5, -r * .36), (mouth * .5, -r * .36), (mouth, -r * .12), (mouth, r * .62)]
    return pts[::-1]


def spanner(b):
    p = Pen(b, "_spanner")
    m = rot(x=TILT)
    low, high = -.415, 1.03
    shaft = [(y, w, d) for y, w, d in ((low + .08, .110, .058), (low + .18, .078, .050), (-.13, .070, .048), (.14, .070, .048),
                                       (.40, .082, .052), (high - .20, .082, .052), (high - .09, .105, .058))]
    p(stack(shaft, .014), STEEL, m, STEELINK)
    # A painted channel down both faces.
    for s in (-1, 1):
        p.hull(k.block(.042, .560, .010, .003), m @ tr(0, .555, .025 * s), True, False)
    # Rubber grip where his fist closes.
    wrap = []
    for i in range(6):
        y = -.115 + i * .046
        wrap += [(y - .016, .080, .062), (y, .092, .072), (y + .016, .080, .062)]
    p(stack(wrap, .018), BLACK, m)
    for y in (-.150, .155):
        p(stack([(y - .012, .096, .076), (y + .012, .096, .076)], .018), AMBER, m)
    # A jaw at each end, turned a little like any real spanner's.
    for y, r, mouth, turn in ((low, .150, .066, 180 + 13), (high, .132, .056, 13)):
        e = m @ tr(0, y, 0) @ rot(z=turn)
        p(vm.slab(jaw(r, mouth), .078, .010, 1), STEEL, e, STEELINK)
        p.lit(k.block(mouth * 1.5, .018, .084, .004), RIM, e @ tr(0, -r * .30, 0))
        for s in (-1, 1):
            p(facing(r * .20, r * .18, .006, 10), BLACK, e @ rot(y=0 if s > 0 else 180) @ tr(0, -r * .66, .037))


def build(b: vm.Build):
    body(b)
    head(b)
    flywheel(b)
    arm(b, "arm_l", 1)
    arm(b, "arm_r", -1)
    leg(b, "leg_l", 1)
    leg(b, "leg_r", -1)
    spanner(b)
