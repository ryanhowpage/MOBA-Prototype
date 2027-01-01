"""Claw Machine (Orbit): Compactor.

A fairground cabinet on two striped legs: glass doors full of plush toys, one
bear pressed to the pane, a striped sign with five round bulbs on top, a prize
ball on the roof, a joystick on the hip and three-finger prize claws for hands.
"""

import math

import vm
from skinkit import Skin
from skins import _desert as desert
from skins import _islands as isle
from skins import _prizes as fair
from vm import Vector, lerp, rot, scl, smoothstep, tr
from voyagers import o6kit as k

BAY, LAMP, WARN = "var:_bay_mat", "var:_lamp_mat", "var:_warn_mat"
PINK, PINK_LT, PINK_DK = "D9488F", "F584BC", "8A2A60"
CREAM, YELLOW, ORANGE = "FFF4DE", "FFD23F", "F58A2C"
CHROME, CHROME_DK, DARK, MINT = "E2E6EE", "98A0B0", "3A1C34", "8FE0C4"


def wall(pen, m, wide, high):
    """A pink wall with lighter diamonds set on it, so their edges stay sharp."""
    pen.add(k.block(wide, high, .060, .010), PINK, m, flat=True)
    bits = []
    for i in range(-4, 5):
        for j in range(-3, 4):
            if (i + j) % 2:
                continue
            x, y = i * .105, j * .150
            if abs(x) + .100 > wide / 2 or abs(y) + .145 > high / 2:
                continue
            bits.append(vm.moved(vm.slab([(0, -.140), (.096, 0), (0, .140), (-.096, 0)], .012, .003, 1), tr(x, y, .032)))
    pen.add(vm.merge(*bits), PINK_LT, m, flat=True)


def cabinet(s):
    p = s.on("torso")
    for q in (-1, 1):
        wall(p, tr(.462 * q, .53, 0) @ rot(y=90 * q), .72, .86)
        isle.plain(p, k.block(.010, .84, .62, .002), CREAM, tr(.426 * q, .53, -.02), True, ao=False)
        p.add(k.block(.020, .76, .034, .004), BAY, tr(.414 * q, .53, .265), flat=True)
        for z in (-.345, .315):
            p.add(vm.lathe([(.052, .09), (.052, .98)], 12), YELLOW, tr(.470 * q, 0, z))
    wall(p, tr(0, .53, -.352) @ rot(y=180), .90, .86)
    isle.plain(p, k.block(.84, .84, .010, .002), CREAM, tr(0, .53, -.316), True, ao=False)
    # The foot and the roof plate.
    p.add(vm.loft([(-.010, .500, .395, 6.0), (.012, .520, .415, 6.0), (.075, .520, .415, 6.0), (.092, .505, .400, 6.0)], 36, 0.0, 0.0), PINK_DK)
    p.add(vm.band(.018, .050, .532, .427, 6.0, .016, 40), "team")
    p.add(vm.loft([(.965, .505, .400, 6.0), (.980, .530, .425, 6.0), (1.100, .530, .425, 6.0), (1.125, .500, .395, 5.4), (1.165, .36, .29, 3.6), (1.185, .24, .21, 2.4)], 40, None, 0.0), CREAM)
    # A striped valance round all four sides.
    for m, w, n in ((tr(0, 1.105, .428), .98, 9), (tr(0, 1.105, -.428) @ rot(y=180), .98, 9), (tr(.533, 1.105, 0) @ rot(y=90), .78, 7), (tr(-.533, 1.105, 0) @ rot(y=-90), .78, 7)):
        fair.awning(p, m, w, .118, 0, n, (PINK, CREAM))
    p.add(vm.band(1.100, 1.122, .542, .437, 6.0, .024, 40), YELLOW)
    # Ribs on the roof up to the chrome cup for the ball.
    p.add(vm.lathe([(.150, 1.165), (.172, 1.185), (.178, 1.215), (.150, 1.222), (.120, 1.190)], 20), CHROME + "m")
    p.add(vm.band(1.128, 1.146, .455, .355, 5.0, .012, 40), "team")
    # The back: the ticket door, a coin slot and a strip of light.
    p.add(vm.slab(k.chamfered(.40, .30, .040), .030, .006, 1), CREAM, tr(.08, .36, -.392), flat=True)
    p.add(vm.slab(k.chamfered(.30, .20, .030), .016, .004, 1), DARK, tr(.08, .36, -.408), flat=True)
    p.add(k.block(.30, .070, .020, .006), CHROME + "m", tr(.08, .42, -.418) @ rot(x=12), flat=True)
    p.add(vm.slab(k.chamfered(.16, .20, .030), .030, .006, 1), CHROME + "m", tr(.20, .72, -.392), flat=True)
    p.add(k.bar(.014, .080, .012), DARK, tr(.20, .73, -.409), flat=True)
    p.add(k.block(.30, .042, .020, .006), "team", tr(-.10, .84, -.394), flat=True)
    # The controls, on a ledge at its left hip.
    m = tr(.545, .285, .165)
    p.add(k.block(.17, .070, .25, .018), YELLOW, m @ rot(z=-8), flat=True)
    p.add(k.block(.10, .12, .16, .012), PINK_DK, m @ tr(-.030, -.075, 0), flat=True)
    p.add(vm.lathe([(.046, 0), (.040, .018), (.016, .034)], 12), DARK, m @ tr(.020, .034, .045))
    p.add(vm.tube([(.022, .050, .045), (.040, .155, .060)], .012, 8), CHROME + "m", m)
    p.add(vm.ellipsoid(.042, .042, .042, 12, 8), ORANGE + "b", m @ tr(.044, .180, .063))
    for z, c in ((-.030, MINT), (-.085, PINK_LT)):
        p.add(vm.lathe([(.024, 0), (.024, .014), (.016, .024), (.001, .024)], 10), c + "b", m @ rot(z=-8) @ tr(.020, .036, z))
    # A few prizes along the bay's floor, at the very back.
    fair.duck(p, tr(-.26, .095, -.215), .17)
    fair.bunny(p, tr(.24, .095, -.225), .20, MINT)


def doors(s):
    for name, q in (("_door_l", 1), ("_door_r", -1)):
        p = s.on(name)
        c = -q * .205  # the pane's middle
        w, h, e = .285, .640, .060
        for x in (c - w / 2 - e / 2, c + w / 2 + e / 2):
            p.add(k.block(e, .865, .070, .012), PINK, tr(x, 0, 0), flat=True)
        for y, t in ((h / 2 + .056, .112), (-h / 2 - .056, .112)):
            p.add(k.block(w + .01, t, .070, .012), PINK, tr(c, y, 0), flat=True)
        # A yellow bead round the pane.
        p.add(vm.merge(*[vm.moved(k.bar(w + .03, .018, .020), tr(c, y, .036)) for y in (-h / 2, h / 2)], *[vm.moved(k.bar(.018, h + .03, .020), tr(x, 0, .036)) for x in (c - w / 2, c + w / 2)]), YELLOW, flat=True)
        # A bright board behind the toys, so they read from far away.
        isle.plain(p, k.block(w + .03, h + .03, .010, .002), CREAM + "b", tr(c, 0, -.135), True, ao=False)
        sides = [vm.moved(k.block(.010, h + .03, .115, .002), tr(c + x, 0, -.078)) for x in (-w / 2 - .012, w / 2 + .012)]
        ends = [vm.moved(k.block(w + .03, .010, .115, .002), tr(c, y, -.078)) for y in (-h / 2 - .012, h / 2 + .012)]
        isle.plain(p, vm.merge(*sides, *ends), PINK_LT, None, True, ao=False)
        # The pane itself is only its shine: real glass would gray the toys.
        for x, t in ((-.050, .022), (-.008, .010)):
            isle.plain(p, vm.slab([(x - .06 - t, -.10), (x - .06 + t, -.10), (x + .06 + t, .10), (x + .06 - t, .10)], .003, 0, 1), "FFFFFF", tr(c, .175, .021), True, ao=False)
        # The teeth: a yellow zigzag where the halves meet.
        out, top = [], .425
        n = 6
        x0 = -q * .405
        for i in range(n * 2 + 1):
            y = lerp(-top, top, i / (n * 2))
            tip = (i % 2 == 0) if q > 0 else (i % 2 == 1)
            out.append((x0 - q * (.078 if tip else .016), y))
        pts = [(x0, -top)] + out + [(x0, top)]
        if q < 0:  # keep the outline running the same way round
            pts = pts[::-1]
        p.add(vm.slab(pts, .058, .006, 1), YELLOW, tr(0, 0, .012), flat=True)
        # Hinges, a screw in each corner and a line of light under the glass.
        p.add(vm.merge(*[vm.moved(vm.cylinder(.026, .026, .12, 10, .005), tr(q * .006, y - .06, .034)) for y in (-.30, .30)]), CHROME + "m")
        isle.plain(p, vm.merge(*[vm.moved(vm.ellipsoid(.014, .014, .008, 6, 4), tr(x, y, .036)) for x in (c - w / 2 - e / 2, c + w / 2 + e / 2) for y in (-.375, .375)]), CHROME, metal=True)
        p.add(k.block(w * .8, .020, .014, .004), BAY, tr(c, -h / 2 - .058, .036), flat=True)
        # The toys that ride on this door.
        if q > 0:
            fair.bear(p, tr(c, -.310, -.040) @ rot(z=4), .345, bow="4FC3B4", press=True)
            fair.duck(p, tr(c + .055, .030, -.070) @ rot(y=-24, z=-14), .185)
            fair.ball(p, tr(c - .080, .085, -.050) @ rot(x=20, z=24), .052, ORANGE)
            fair.bunny(p, tr(c - .055, .135, -.065) @ rot(y=20, z=8), .180, "FFB6D6")
        else:
            fair.bunny(p, tr(c - .040, -.310, -.060) @ rot(y=12, z=5), .300, "C9B0F5")
            fair.ball(p, tr(c + .090, -.255, -.042) @ rot(x=30, z=-30), .052, MINT)
            fair.bear(p, tr(c + .030, -.020, -.070) @ rot(z=-9, y=-10), .230, "F2C14E", "FFF0CC", bow=PINK)
            fair.ball(p, tr(c - .085, .050, -.045) @ rot(x=30, z=60), .050, YELLOW)
            fair.duck(p, tr(c - .040, .190, -.070) @ rot(y=30, z=6), .150, MINT)


def sign(s):
    """A half-round board in stripes, bulbs along its rim."""
    p = s.on("head")
    base, w, h = -.050, .47, .290
    arch = lambda g, n=20: [((w + g) * math.cos(a), base + (h + g) * math.sin(a)) for a in [math.pi * i / n for i in range(n + 1)]]
    p.add(vm.slab([(w + .035, base - .035)] + arch(.035) + [(-w - .035, base - .035)], .070, .010, 1), YELLOW, tr(0, 0, .075), flat=True)
    # Rays out of the middle: nine, pink and cream.
    for c in (0, 1):
        rays = []
        for i in range(c, 9, 2):
            a0, a1 = math.pi * i / 9, math.pi * (i + 1) / 9
            edge = [((w - .012) * math.cos(lerp(a0, a1, j / 3)), base + (h - .012) * math.sin(lerp(a0, a1, j / 3))) for j in range(4)]
            rays.append(vm.slab([(0, base)] + edge, .016, 0, 1))
        p.add(vm.merge(*rays), (PINK, CREAM)[c], tr(0, 0, .114), flat=True)
    p.add(vm.slab([(.105 * math.cos(a), base + .105 * math.sin(a)) for a in [math.pi * i / 10 for i in range(11)]], .030, .005, 1), YELLOW, tr(0, 0, .122), flat=True)
    for a in (18, 54, 90, 126, 162):
        x, y = .355 * math.cos(math.radians(a)), base + .205 * math.sin(math.radians(a)) + .010
        p.add(vm.moved(vm.cylinder(.050, .044, .020, 14), rot(x=90)), CHROME + "m", tr(x, y, .120))
        p.add(vm.ellipsoid(.038, .038, .034, 12, 7), LAMP, tr(x, y, .145))
    # Small bulbs along the rim.
    isle.plain(p, vm.merge(*[vm.moved(vm.ellipsoid(.014, .014, .012, 6, 4), tr(x, y, .114)) for x, y in arch(.014, 15)]), "FFFBE0", ao=False)
    # Behind it: the same board, plain, with two struts to the roof.
    p.add(vm.slab(arch(.005), .012, .003, 1), PINK_DK, tr(0, 0, .036), flat=True)
    for q in (-1, 1):
        p.add(vm.tube([(.24 * q, .110, .040), (.22 * q, -.010, -.140)], .014, 6), CHROME + "m")


def crown(s):
    """The scrap cube is a prize ball with a bear in it."""
    p = s.on("_cube")
    r = .205
    m = tr(0, .050, 0)
    half = [(r * math.cos(t), r * math.sin(t)) for t in [math.pi / 2 * i / 7 for i in range(8)]]
    p.add(vm.lathe([(.001, -r)] + [(q, -y) for q, y in reversed(half[:-1])], 24), PINK, m)
    p.add(vm.lathe([(q, y) for q, y in half[:-1]] + [(.001, r)], 24), "E8F6FFc", m)
    p.add(vm.band(-.018, .018, r * 1.035, r * 1.035, 2, .022, 28), CREAM, m)
    fair.bear(p, m @ tr(0, -.060, .0), .225, bow=ORANGE)
    # A shine on the glass.
    isle.plain(p, vm.merge(*k.shell([[Vector((math.sin(a) * math.cos(e), math.sin(e), math.cos(a) * math.cos(e))) * (r * 1.012) for e in (math.radians(34), math.radians(44))] for a in [math.radians(lerp(-62, -22, i / 6)) for i in range(7)]], .002)), "FFFFFF", m, ao=False)


def press(s):
    """The prize wall that pushes a passenger out."""
    p = s.on("_ram")
    p.add(k.block(.78, .74, .040, .010), PINK_LT, flat=True)
    for y in (-.355, -.02, .355):
        p.add(k.block(.80, .030, .060, .006), YELLOW, tr(0, y, .008), flat=True)
    for x, c in ((-.255, 0), (0, 1), (.255, 2)):
        m = tr(x, -.005, .055)
        if c == 0:
            fair.bunny(p, m, .27, "FFB6D6")
        elif c == 1:
            fair.bear(p, m, .27, bow="4FC3B4")
        else:
            fair.duck(p, m, .24)
    for i in range(5):
        fair.ball(p, tr(-.29 + .145 * i, -.270, .065) @ rot(x=20, z=30 * i), .058, (MINT, ORANGE, PINK, YELLOW, "B79CF0")[i])


def trinkets(s):
    # A star that spins on its pin, and lights when the bay is full.
    p = s.on("_warn")
    pts = [((.066 if i % 2 == 0 else .030) * math.sin(math.pi * i / 5), (.066 if i % 2 == 0 else .030) * math.cos(math.pi * i / 5)) for i in range(10)]
    p.add(vm.slab(pts[::-1], .030, .006, 1), WARN, tr(0, .110, 0), flat=True)
    p.add(vm.cylinder(.010, .010, .055, 8), CHROME + "m", tr(0, .020, 0))
    # A string of prize tickets, folded back and forth.
    q = s.on("_can")
    s.on("torso").add(k.block(.13, .050, .100, .010), CHROME + "m", tr(-.40, .672, -.455), flat=True)
    for i in range(5):
        a, x = (9, -11, 8, -9, 14)[i], (0, .014, -.006, .010, -.002)[i]
        m = tr(x, -.050 - .088 * i, 0) @ rot(z=a * .5, x=a)
        q.add(k.block(.115, .080, .010, .003), (YELLOW, CREAM)[i % 2] + "b", m, flat=True)
        for z in (-1, 1):
            isle.plain(q, k.bar(.070, .012, .003), PINK, m @ tr(0, 0, .006 * z), ao=False)


def striped(pen, m, h, r0, r1, n=4, colors=(PINK, CREAM)):
    """A round limb in hoops of two colors."""
    for i in range(n):
        a, b = lerp(r0, r1, i / n), lerp(r0, r1, (i + 1) / n)
        pen.add(vm.lathe([(a * .9, -h * i / n), (a, -h * (i + .10) / n), (b, -h * (i + .90) / n), (b * .9, -h * (i + 1) / n)][::-1], 16), colors[i % 2], m)


def arm(s, name, hand, q):
    upper, fore = s.b.arm(name, -.370)
    u, f = s.on(name, weights=upper), s.on(name, weights=fore)
    # A big round bulb of a shoulder in a yellow collar.
    u.add(vm.ellipsoid(.140, .140, .140, 18, 11), PINK, tr(.005 * q, 0, 0))
    u.add(vm.moved(vm.band(-.020, .020, .148, .148, 2, .020, 24), rot(z=90)), YELLOW, tr(.030 * q, 0, 0))
    u.add(vm.moved(vm.ellipsoid(.052, .030, .052, 12, 6), rot(z=-90 * q)), CREAM + "b", tr(.140 * q, .010, 0))
    striped(u, tr(.045 * q, -.090, 0) @ rot(z=25 * q), .270, .080, .074, 4, (CREAM, PINK))
    e = tr(.180 * q, -.370, 0)
    u.add(vm.ellipsoid(.095, .095, .095, 14, 9), YELLOW, e)
    f.add(vm.loft([(-.415, .080, .080, 2, .184 * q, 0), (-.440, .102, .102, 2, .186 * q, 0), (-.600, .122, .122, 2, .190 * q, 0), (-.650, .118, .118, 2, .190 * q, 0), (-.670, .090, .090, 2, .190 * q, 0)], 20, None, None), PINK)
    f.add(vm.band(-.470, -.445, .112, .112, 2, .014, 22, .187 * q, 0), CREAM)
    f.add(vm.band(-.636, -.606, .130, .130, 2, .014, 24, .190 * q, 0), "team")
    # The claw: a chrome hub, a spring collar and three bent fingers.
    h = s.on(hand)
    h.add(vm.lathe([(.040, -.165), (.082, -.135), (.092, -.080), (.080, -.030), (.050, .010), (.050, .040)], 18), CHROME + "m")
    h.add(vm.merge(*[vm.band(y, y + .012, .066, .066, 2, .012, 16) for y in (.004, .022)]), CHROME_DK + "m")
    h.add(vm.band(-.098, -.076, .100, .100, 2, .014, 22), YELLOW)
    for i in range(3):
        m = tr(0, -.075, 0) @ rot(y=120 * i) @ scl(1.12, 1.12, 1.12)
        h.add(fair.finger(m, .036), CHROME + "m")
        h.add(vm.ellipsoid(.036, .036, .036, 8, 6), PINK, m @ tr(0, -.095, .165))
        h.add(vm.ellipsoid(.030, .022, .030, 8, 5), ORANGE, m @ tr(0, -.318, .055))


def leg(s, name, foot, q):
    thigh, shin = s.b.leg(name, -.200, -.420)
    u, f = s.on(name, weights=thigh), s.on(name, weights=shin)
    u.add(vm.ellipsoid(.125, .115, .125, 16, 9), PINK, tr(0, -.030, 0))
    striped(u, tr(0, -.080, 0), .140, .092, .086, 2, (CREAM, PINK))
    striped(f, tr(0, -.215, 0), .205, .086, .092, 3, (CREAM, PINK, CREAM))
    f.add(vm.band(-.225, -.195, .102, .102, 2, .020, 20), YELLOW)
    f.add(vm.band(-.350, -.322, .108, .108, 2, .018, 20), "team")
    g = s.on(foot)
    # Round-toed shoes on chrome levelling plates.
    g.add(vm.loft([(-.105, .135, .205, 2.6, 0, .030), (-.070, .146, .215, 2.6, 0, .032), (-.010, .128, .170, 2.4, 0, .016), (.040, .100, .110, 2.2, 0, -.010), (.062, .080, .085, 2.2, 0, -.014)], 22, .1, None), PINK)
    g.add(vm.band(-.112, -.080, .150, .220, 2.6, .020, 26, 0, .030), CREAM)
    g.add(vm.lathe([(.120, -.142), (.120, -.124), (.095, -.108)], 18), CHROME + "m", tr(0, 0, .030) @ scl(1, 1, 1.45))
    g.add(vm.ellipsoid(.045, .030, .034, 10, 6), YELLOW, tr(0, .005, .165))


def build(b):
    s = Skin(b, __file__)
    s.body(keep=["none"])
    s.on("hips").add(k.block(.60, .10, .42, .020), DARK, tr(0, -.040, 0), flat=True)
    cabinet(s)
    doors(s)
    sign(s)
    crown(s)
    press(s)
    trinkets(s)
    for q, a, h in ((1, "arm_l", "hand_l"), (-1, "arm_r", "hand_r")):
        arm(s, a, h, q)
    for q, l, f in ((1, "leg_l", "_foot_l"), (-1, "leg_r", "_foot_r")):
        leg(s, l, f, q)
    desert.slim(b, 24600)
