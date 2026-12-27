"""Nutcracker (Deep Space): Broadside.

A painted wooden nutcracker as tall as an admiral: a square mask with a jaw
that really cracks over the sealed helmet, white wool hair, a tall gold crown,
a lacquered plum tailcoat with gold frogging, jointed wooden gloves and a key
in the small of the back. Her cannon is a toy on a painted stock with two
wheels, and her five shells are gold walnuts.
"""

import math

import vm
from skinkit import Skin
from skins._court import blend, sheet
from skins._gunnery import SIDES, Put, around, each_shell, epaulette, facing, hoop, others, pane, pelvis, shell_x, tail, wheel
from skins._spirit import repaint
from vm import Vector, lerp, rot, scl, smoothstep, tr
from voyagers import broadside as bs, o6kit as k

PLUM, DEEP, GOLD, CREAM = "8A2F6C", "4C1840", "EDB53Fm", "F7ECD2"
SKIN, ROSE, INK, WOOD, WOOL = "F3C79C", "E0785F", "2A1A26", "D69A5C", "FFFAEE"

FACE = around(.152, .170, 3.2)


def mask(s):
    put = Put(s, "head")
    # The face: a square block of painted wood, rosy at the cheeks.
    skin = lambda co: blend(SKIN, ROSE, .85 * smoothstep(.046, .020, math.hypot(abs(co[0]) - .098, co[1] + .004)))
    put(pane(FACE, lambda t: (lerp(-88, 88, t), -.052), lambda t: (lerp(-88, 88, t), .118), .004, 18, 5, .020), skin)
    for e in (-1, 1):
        # Round eyes, wide open, with a light in each.
        m = facing(FACE, 24 * e, .052, .003)
        put(vm.moved(vm.cylinder(.0345, .0345, .008, 14, .002), rot(x=90)), INK, m)
        put(vm.moved(vm.cylinder(.0285, .0285, .012, 14, .002), rot(x=90)), "FFF6DEb", m)
        put(vm.moved(vm.cylinder(.0150, .0150, .016, 10, .002), rot(x=90)), INK, m @ tr(-.004 * e, -.002, 0))
        brow = [FACE(e * y, h, .010) for y, h in ((7, .092), (18, .106), (32, .108), (46, .094))]
        put(vm.tube(brow, .0105, 6, [.007, .012, .012, .004]), INK)
        # The moustache: two great curls.
        curl = [FACE(e * y, h, d) for y, h, d in ((2, -.020, .020), (14, -.034, .030), (30, -.034, .034), (44, -.016, .030), (50, .008, .024), (42, .016, .020))]
        put(vm.tube(bs.smooth(curl, 9), .017, 7, [.015, .020, .021, .020, .018, .015, .012, .009, .006, .003]), INK)
    # A long square nose.
    put(k.shard([(x, y, z) for x, y, z in ((-.013, .060, .172), (.013, .060, .172), (-.021, -.006, .176), (.021, -.006, .176), (-.018, -.004, .222), (.018, -.004, .222), (-.009, .050, .184), (.009, .050, .184))], .004), SKIN, flat_=True)
    put(vm.ellipsoid(.018, .012, .016, 9, 6), ROSE, tr(0, -.002, .214))
    teeth(put, -.064, -.040)
    # The jaw with its own row of teeth, a red lip line and a beard.
    jaw = Put(s, "_jaw", like="head")
    jaw(pane(FACE, lambda t: (lerp(-74, 74, t), -.152), lambda t: (lerp(-74, 74, t), -.092), .012, 14, 2, .030), lambda co: blend(SKIN, ROSE, .25 * smoothstep(-.12, -.16, co[1])))
    jaw(pane(FACE, lambda t: (lerp(-46, 46, t), -.098), lambda t: (lerp(-46, 46, t), -.084), .018, 10, 1, .040), "B8443F")
    teeth(jaw, -.088, -.066)
    for e in (-1, 1):
        jaw(vm.moved(vm.cylinder(.020, .020, .014, 10, .003), rot(z=90)), GOLD, tr(e * .158, -.050, .020))
        jaw(pane(FACE, lambda t, e=e: (e * lerp(66, 84, t), -.150 + .05 * t), lambda t, e=e: (e * lerp(66, 90, t), -.050), .012, 3, 2, .018), SKIN)
    wool = []
    for x, y, r in ((0, -.170, .042), (-.050, -.160, .036), (.050, -.160, .036), (-.024, -.205, .036), (.024, -.205, .036), (0, -.245, .028)):
        wool.append(vm.moved(vm.ellipsoid(r, r * 1.15, r * .72, 8, 6), tr(x, y, .178 - .10 * abs(x))))
    jaw(vm.merge(*wool), WOOL)


def teeth(put, y0, y1):
    """A row of big square teeth."""
    for i in range(6):
        a = (i - 2.5) * 12.5
        g = [[FACE(a + d, y, .016) for y in (y0, y1)] for d in (-5.6, 5.6)]
        put(sheet(g, .020), "FFFDF2")


def hair(s):
    put = Put(s, "head")
    # Wool in thick rolls round the back and the sides, down to the collar.
    for a, r in ((96, .036), (118, .040), (140, .042), (160, .042), (180, .044), (200, .042), (220, .042), (242, .040), (264, .036)):
        pts = [FACE(a, y, d) for y, d in ((.105, .006), (.050, .016), (-.010, .014), (-.075, .018), (-.120, .006))]
        put(vm.tube(pts, r, 7, [r * .8, r, r * .9, r * 1.02, r * .55]), WOOL)


def crown(s):
    put = Put(s, "_hat", like="head")
    r = lambda y: lerp(.162, .176, smoothstep(.10, .36, y))
    wall = around(r, lambda y: r(y) * 1.04, 2.2)
    put(vm.loft([(.100, .172, .180, 2.2), (.112, .176, .184, 2.2), (.140, .172, .180, 2.2)], 22, cap0=None, cap1=None), GOLD)
    put(vm.loft([(.135, .160, .168, 2.2), (.240, .160, .168, 2.2), (.330, .166, .174, 2.2)], 22, cap0=None, cap1=.0), PLUM)
    put(hoop(wall, .150, .006, .0095, 5, 22), "team")
    # Seven gold points round it, each with a painted stone and a bead on top.
    n = 8
    for i in range(n):
        a = 360 / n * i
        w = 360 / n * .46
        low = lambda t, a=a: (a + lerp(-w, w, t), .165)
        top = lambda t, a=a: (a + lerp(-w, w, t), .268 + .118 * (1 - abs(2 * t - 1)) ** 1.0)
        put(pane(wall, low, top, .010, 4, 2, .012), GOLD)
        tip = wall(a, .392, .006)
        put(vm.ellipsoid(.017, .017, .017, 8, 6), CREAM, tr(*tip))
        m = facing(wall, a, .235, .012) @ rot(z=45)
        put(k.block(.034, .034, .012, .003), "team" if i % 2 == 0 else "C9457A", m, flat_=True)
    put(vm.torus(.166, .012, 22, 5), GOLD, tr(0, .176, 0) @ scl(1.02, 1, 1.05))
    # A plume of white wool at the front.
    put(vm.ellipsoid(.030, .042, .024, 9, 7), WOOL, tr(0, .352, .185))


def coat(s):
    put, hips = Put(s, "torso"), Put(s, "hips")
    on = lambda x, y, lift, back=False: k.place(*bs.COAT.on(x, y, lift, back))
    # Gold frogging between two rows of round painted buttons.
    for y, w in ((.545, .098), (.455, .104), (.365, .094), (.275, .080), (.185, .068)):
        bar = [bs.COAT.on(w * t, y + .010 * (1 - t * t), .018)[0] for t in (-1, -.5, 0, .5, 1)]
        put(vm.tube(bar, .0088, 5), GOLD)
        for e in (-1, 1):
            put(vm.moved(vm.lathe([(.027, 0), (.027, .008), (.018, .018), (0, .020)], 12, False, True), rot(x=90)), GOLD, on(e * w, y, .012))
            put(vm.ellipsoid(.012, .012, .008, 8, 4), "C9457A", on(e * w, y, .032))
    # The team's light down both edges of the front and across the back.
    for e in (-1, 1):
        put(vm.tube([bs.COAT.on(e * w, y, .010)[0] for y, w in ((.60, .120), (.50, .144), (.38, .134), (.26, .112), (.14, .096))], .0085, 5), "team")
    # The key's plate.
    put(vm.moved(vm.cylinder(.052, .046, .018, 14, .004), rot(x=-90)), GOLD, tr(0, .205, -.120))
    pelvis(s, CREAM)
    for x in (-1, 1):  # short points of the coat in front, over the trousers
        g = [[Vector((x * lerp(.018, .168, u), .030 - t * (.155 - .100 * u), (.150 * math.sqrt(max(0, 1 - (lerp(.018, .168, u) / .200) ** 2)) + .008 + .030 * t))) for t in (0, .5, 1)] for u in (0, .33, .66, 1)]
        hips(sheet(g, .014), PLUM)
        hips(vm.tube([c[-1] for c in g], .0085, 4), GOLD)
    for side, q in SIDES:
        put2, at = tail(s, side, .70, .200, .150, PLUM, CREAM, GOLD, (.60, .66), tip=.05)
        for t in (.12, .26, .40):
            p = at(.5, t, .012)
            put2(vm.moved(vm.lathe([(.022, 0), (.022, .007), (0, .016)], 10, False, True), rot(x=90)), GOLD, k.place(p, (0, 0, -1)))
        epaulette(s, side, GOLD, "F5C75Em")


def key(s):
    put = Put(s, "_key", like="torso")
    c = (0, .205, -.15)
    put(vm.moved(vm.cylinder(.014, .014, .105, 9, .003), tr(*c) @ tr(0, 0, .010) @ rot(x=-90)), GOLD)
    z = -.262
    for e in (-1, 1):
        put(vm.moved(vm.torus(.044, .014, 14, 6), tr(e * .058, .205, z) @ rot(x=90) @ scl(1.15, 1, 1)), GOLD)
    put(k.block(.050, .040, .026, .006), GOLD, tr(0, .205, z), flat_=True)


def limbs(s):
    for side, q in SIDES:
        fore = Put(s, "_fore_" + q)
        # Turned joints: a ball at the elbow and rings at the wrist.
        fore(vm.ellipsoid(.080, .080, .080, 12, 8), WOOD)
        fore(vm.torus(.080, .009, 14, 4), GOLD, rot(z=90))
        fore(vm.lathe([(.052, -.285), (.060, -.297), (.050, -.309), (.056, -.319), (.046, -.331)], 12, False, False), WOOD)
        leg = Put(s, "leg_" + q)
        # A stripe down the outside of the trousers.
        leg(vm.tube([Vector((side * .083, y, .004)) for y in (-.06, -.20, -.36)], .010, 4), PLUM)


def gun(s):
    put = Put(s, "_gun")
    fwd = rot(x=90)
    # A fat little barrel in plum lacquer, gold at every ring.
    prof = [(.0, -.372), (.026, -.366), (.036, -.345), (.026, -.324), (.060, -.312), (.108, -.290), (.118, -.255), (.118, -.040), (.104, -.020), (.100, .200), (.092, .560), (.090, .680), (.104, .715), (.128, .765), (.134, .815), (.122, .852), (.080, .852)]
    put(vm.lathe(prof, 18, True, False), PLUM, fwd)
    for z, r in ((-.255, .120), (-.045, .117), (.180, .103), (.430, .097), (.660, .092), (.815, .132)):
        put(vm.moved(vm.torus(r, .013, 18, 5), fwd), GOLD, tr(0, 0, z))
    # White stars painted between the rings.
    for z, a in ((.300, 35), (.300, 145), (.300, -90), (.550, 0), (.550, 90), (.550, 180), (.060, 20), (.060, 160)):
        d = Vector((math.cos(math.radians(a)), math.sin(math.radians(a)), 0))
        pts = [((.034 if i % 2 == 0 else .015) * math.sin(math.pi * i / 4), (.034 if i % 2 == 0 else .015) * math.cos(math.pi * i / 4)) for i in range(8)]
        put(vm.slab(pts, .010, 0), CREAM, k.place(d * lerp(.106, .092, z / .6), d), flat_=True)
    # The painted stock under it, with a scroll at the front.
    stock = [(-.330, -.040), (-.330, -.120), (-.180, -.150), (.050, -.128), (.300, -.120), (.500, -.140), (.545, -.110), (.520, -.070), (.300, -.050)]
    put(vm.moved(vm.slab(stock, .090, .012, 1), rot(y=-90)), CREAM, flat_=True)
    for i in range(4):
        for e in (-1, 1):
            put(vm.slab([(0, -.026), (.030, 0), (0, .026), (-.030, 0)], .006, 0), "C9457A" if i % 2 else PLUM, tr(e * .047, -.098, -.160 + .150 * i) @ rot(y=90 * e), flat_=True)
    # Two toy wheels.
    for e in (-1, 1):
        rim, inside = wheel(.108, .034)
        m = tr(e * .136, -.060, .235) @ rot(y=90)
        put(rim, GOLD, m)
        put(inside, "C9457A", m)
        put(vm.ellipsoid(.018, .018, .018, 8, 5), GOLD, tr(e * .168, -.060, .235))


def walnut(put, m):
    """A gold walnut: two wrinkled halves and the seam between them."""
    nut = vm.ellipsoid(.055, .068, .053, 14, 10)

    def wrinkle(v):
        a = math.atan2(v.z, v.x)
        d = 1 + .055 * math.sin(v.y * 110 + 3 * math.sin(a * 3)) * math.cos(v.y / .068 * 1.5)
        tip = 1 + .10 * smoothstep(.045, .068, v.y)
        return Vector((v.x * d, v.y * tip, v.z * d))
    put(vm.deform(nut, wrinkle), "F0B840m", m)
    ring = [Vector((math.cos(a) * .058, math.sin(a) * .073, 0)) for a in (2 * math.pi * i / 16 for i in range(17))]
    put(vm.tube(ring, .0075, 4), "B97A22m", m)


def rack(s):
    put = Put(s, "_rack")
    # A painted shelf with a cup for each nut and a scalloped back.
    put(k.block(.660, .036, .090, .008), PLUM, tr(0, -.095, -.010), flat_=True)
    put(k.block(.680, .016, .100, .004), GOLD, tr(0, -.118, -.010), flat_=True)
    back = [(-.330, -.110)] + [(lerp(-.330, .330, i / 20), .070 + .050 * abs(math.sin(math.pi * i / 4))) for i in range(21)] + [(.330, -.110)]
    put(vm.slab(back[::-1], .020, .004, 1), CREAM, tr(0, 0, .040), flat_=True)
    put(k.block(.640, .024, .016, .003), "team", tr(0, -.092, -.054), flat_=True)
    for i in range(5):
        put(vm.lathe([(.030, -.080), (.036, -.070), (.050, -.046), (.056, -.030)], 12, False, False), GOLD, tr(shell_x(i), 0, 0))
    each_shell(s, walnut)


def build(b):
    s = Skin(b, __file__)
    keep = {0, 1, 2, 3, 6, 7, 8, 9, 36, 37, 46, 47, 48, 49, 52, 53, 54, 55, 56, 57, 93, 94, 95, 96, 101, 102, 103, 104, 105, 106, 107, 108, 109,
            114, 115, 116, 117, 118, 120, 121, 138, 139, 140, 141, 142, 143, 144, 147, 148, 150, 151, 152, 153, 154, 155, 156, 157, 158, 192, 193, 207}
    gold = {i: GOLD for i in (3, 9, 49, 57, 95, 96, 108, 109, 138, 139, 141, 142, 143, 147, 150, 153, 154, 155, 158)}
    s.body(drop=others(keep, 233), change=repaint({
        **gold, 0: CREAM, 6: CREAM, 1: "2A1A26", 7: "2A1A26", 2: "17101A", 8: "17101A", 36: PLUM, 37: CREAM, 47: GOLD, 48: DEEP, 52: CREAM, 93: PLUM, 106: PLUM,
        94: CREAM, 107: CREAM, 101: WOOD, 102: WOOD, 114: WOOD, 115: WOOD, (103, 105): "8A5A30", (116, 118): "8A5A30", 140: WOOD, 144: WOOD,
        152: INK, 156: CREAM, 157: CREAM, 192: DEEP}))
    mask(s)
    hair(s)
    crown(s)
    coat(s)
    key(s)
    limbs(s)
    gun(s)
    rack(s)
