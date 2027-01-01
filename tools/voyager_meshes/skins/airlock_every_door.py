"""Every Door (Flagship): Airlock as something that is always a door.

Front Door: an ordinary painted house door on its back, with a letter slot
and a brass number; armor of old door panels in many paints, hinges for
joints, iron keys for blades. Open Door: the door stands ajar on a forest at
night; carved wood, ivy, lantern light in the seams. All Of Them: a round
white and gold gate open on deep stars, and six small doors, each of its own
kind, in a ring round it; the blades are two long golden keys.
"""

import math
import random

import vm
from skinkit import Skin
from skins import _burning as bu
from skins import _signals as sig
from skins import _sky as sky
from skins import _wild as wild
from vm import Vector, lerp, rot, smoothstep, tr
from voyagers import airlock as base
from voyagers import o6kit as k

SEAM = "var:_frost_mat"
BACK = rot(y=180)
BRASS, BRASS_D = "DDAF52m", "9A7433m"
PAINTS = ["F8CE48", "9DAE86", "C7714E", "EFE3C6", "B79A78", "8E6E8E"]  # old house paints
OAK, OAK_D, OAK_L = "8C5836", "4A2E20", "B27C4C"
WHITE, IVORY, GOLD, NIGHT = "FBF6EA", "E9DFC8", "E8B84E", "2C2350"


def darker(c, by=.62):
    return "%02X%02X%02X" % tuple(int(x * by * 255) for x in bu.rgb(c))


def oak(co):
    """Dark wood, its grain running up and down."""
    t = .5 + .5 * math.sin(co[0] * 120 + 2.4 * math.sin(co[1] * 11 + co[2] * 17) + co[2] * 70)
    return bu.mix(OAK_D, OAK, .35 + .65 * t)


def pine(co):
    t = .5 + .5 * math.sin(co[0] * 95 + 2.0 * math.sin(co[1] * 9 + co[2] * 13) + co[2] * 60)
    return bu.mix("B98650", "D9AE74", t)


def body(s):
    gone = ["door", "@_blades[0]", "@_blades[1]", 4, 5, 6, 10, 11, 12, 13, 16, 17, 18, 27, 113, 154, 117, 158, *range(118, 122), *range(159, 163), 130, 171,
            134, 175, *range(137, 141), *range(178, 182), *range(198, 201), *range(203, 206), 201, 202, 206, 207, 208]
    looks = {1: {"hull": pine, "trim": "4A3A2E", "paint2": "7A5B3E", "A9ACAF": BRASS, "FFFFFF": "3A2E26"},
             2: {"hull": oak, "trim": "1F1614", "paint2": OAK_D, "A9ACAF": "B98A44m", "FFFFFF": "1F1614"},
             3: {"hull": WHITE, "trim": NIGHT, "paint2": "D9A640m", "A9ACAF": GOLD + "m", "FFFFFF": NIGHT}}
    s.body(drop=gone, change=bu.repaint(looks[s.form]))


# ------------------------------------------------------------------ door panels

def panel(s, pen, m, w, h, paint, glow=True):
    """One panel of an old door, facing +Z of `m`, about .03 deep."""
    if s.form == 1:
        pen.add(k.block(w, h, .018, .004), paint, m, flat=True)
        pen.add(k.bar(w * .74, h * .80, .004), darker(paint) + "n", m @ tr(0, 0, .0095), flat=True)
        pen.add(k.block(w * .62, h * .71, .012, .005), paint + "n", m @ tr(0, 0, .010), flat=True)
    elif s.form == 2:
        if glow:   # lantern light leaks out round it
            pen.add(k.bar(w + .014, h + .014, .008), SEAM, m @ tr(0, 0, -.003), ao=False, flat=True)
        pen.add(k.block(w, h, .018, .004), OAK_L + "n", m, flat=True)
        pen.add(k.bar(w * .80, h * .86, .004), OAK_D + "n", m @ tr(0, 0, .0095), flat=True)
        # A carved fern.
        pen.add(k.bar(.005, h * .74, .006), "E0B47A" + "n", m @ tr(0, 0, .012), flat=True)
        n = max(2, int(h / .055))
        for i in range(n):
            y = lerp(-h * .34, h * .20, i / max(1, n - 1))
            for q in (-1, 1):
                pen.add(vm.moved(sky.leaf(w * .44, w * .17, .005), rot(z=-52 * q)), "E0B47A" + "n", m @ tr(0, y, .012))
    else:
        pen.add(k.block(w, h, .018, .004), GOLD + "m", m, flat=True)
        pen.add(k.block(w * .86, h * .90, .012, .004), WHITE + "n", m @ tr(0, 0, .007), flat=True)
        # A palace gate: bars with spear tips under an arch.
        for i in range(3):
            x, top = (i - 1) * w * .22, h * (.30 if i == 1 else .20)
            pen.add(k.bar(.006, h * .34 + top, .006), GOLD + "mn", m @ tr(x, (top - h * .34) / 2, .015), flat=True)
            pen.add(vm.slab([(-.009, 0), (.009, 0), (0, .026)], .006, 0), GOLD + "mn", m @ tr(x, top, .015), flat=True)
        for y in (-.26, .02):
            pen.add(k.bar(w * .64, .006, .007), GOLD + "mn", m @ tr(0, h * y, .015), flat=True)


def armor(s):
    f = s.form
    pen = s.on("torso")
    for q in (-1, 1):
        p, n = base.CHEST.around(33 * q, .585, .020)
        panel(s, pen, k.place(p, n) @ rot(z=-5 * q), .128, .215, PAINTS[0 if q > 0 else 1])
        p, n = base.PELVIS.around(90 * q, .02, .006)
        panel(s, pen, k.place(p, n), .115, .17, PAINTS[4 if q > 0 else 2])
    panel(s, pen, tr(0, .025, .122), .125, .175, PAINTS[3])
    for side, q in (("l", 1), ("r", -1)):
        arm, leg = s.on("arm_" + side), s.on("leg_" + side)
        panel(s, arm, tr(.092 * q, .025, 0) @ rot(y=90 * q, z=0), .150, .120, PAINTS[2 if q > 0 else 3])
        panel(s, arm, tr(.004 * q, -.515, .058) @ rot(x=3), .086, .200, PAINTS[1 if q > 0 else 0])
        panel(s, leg, tr(0, -.255, .088), .112, .270, PAINTS[3 if q > 0 else 4])
        panel(s, leg, tr(.074 * q, -.270, -.004) @ rot(y=90 * q), .120, .220, PAINTS[1 if q > 0 else 0])
        panel(s, leg, tr(0, -.755, .070) @ rot(x=2), .098, .270, PAINTS[2 if q > 0 else 5])
        # A door hinge on every joint: a round knuckle, and a strap along each half of the limb.
        metal = BRASS if f < 3 else GOLD + "m"
        for lp, x, y in ((arm, .052, -.350), (leg, .060, -.530)):
            lp.add(vm.moved(vm.cylinder(.030, .026, .020, 12, .004), rot(z=-90 * q)), metal, tr(x * q, y, 0))
            lp.add(vm.moved(vm.cylinder(.012, .010, .008, 6), rot(z=-90 * q)), BRASS_D, tr((x + .020) * q, y, 0))
            for up in (1, -1):
                lp.add(vm.slab([(-.017, .018), (.017, .018), (.012, .078), (0, .092), (-.012, .078)] if up > 0 else [(-.012, -.078), (0, -.092), (.012, -.078), (.017, -.018), (-.017, -.018)], .008, 0),
                       metal, tr((x + .006) * q, y, 0) @ rot(y=90), flat=True)


# ------------------------------------------------------------------ the head

def head(s):
    f, pen = s.form, s.on("head")
    metal = {1: BRASS, 2: "B98A44m", 3: GOLD + "m"}[f]
    # Its slit is a letter slot: a plate round it and the flap held open above.
    for ys, lift in (([.112, .086], .019), ([.068, .046], .019)):
        pen.add(base.HEAD.sheet(-66, 66, ys, lift, .010, 13)[0], metal)
    g = []
    for i in range(9):
        a = lerp(-40, 40, i / 8)
        p0, n0 = base.HEAD.around(a, .104, .024)
        g.append([p0, p0 + Vector((0, .008, .014)), p0 + Vector((0, .012, .026))])
    out, inner = k.shell(g, .006)
    pen.add(vm.merge(out, inner), metal)
    # A keyhole under it, lit from inside.
    p, n = base.HEAD.around(0, -.012, .022)
    m = k.place(p, n)
    pen.add(vm.slab([(.024 * math.cos(math.radians(a)), .010 + .034 * math.sin(math.radians(a))) for a in range(0, 360, 36)], .010, .002, 1), metal, m @ tr(0, -.010, 0), flat=True)
    hole = [(-.010, -.034), (.010, -.034), (.005, -.004), (.010, .006), (.007, .018), (0, .022), (-.007, .018), (-.010, .006), (-.005, -.004)]
    pen.add(vm.slab(hole, .006, 0), SEAM, m @ tr(0, 0, .006), ao=False, flat=True)
    # The lintel over the brow.
    if f == 1:
        pen.add(k.block(.150, .026, .215, .005), "EFE3C6", tr(0, .186, .002), flat=True)
        pen.add(k.block(.178, .014, .245, .004), PAINTS[0], tr(0, .205, .002), flat=True)
    elif f == 2:
        pen.add(k.block(.150, .026, .215, .005), OAK_L, tr(0, .186, .002), flat=True)
        pen.add(k.block(.176, .014, .240, .004), OAK_D, tr(0, .205, .002), flat=True)
        for d in (0, 120, 240):
            stem, leaves = wild.leafy([(.080 * math.sin(math.radians(d + a)), .200 + .010 * math.sin(a * .11), .112 * math.cos(math.radians(d + a))) for a in range(0, 121, 30)], .005, .048, 3 + d, .032)
            pen.add(stem, "4A5A2C")
            bu.lit(pen, leaves, lambda co: bu.mix("4C7030", "B2C45C", .5 + .5 * math.sin(co[0] * 90 + co[2] * 130)))
    else:
        pen.add(k.block(.150, .022, .215, .005), WHITE, tr(0, .184, .002), flat=True)
        pen.add(k.block(.172, .012, .236, .004), GOLD + "m", tr(0, .201, .002), flat=True)
        for a in range(-60, 61, 30):
            r = math.radians(a)
            pen.add(vm.slab([(-.009, 0), (.009, 0), (0, .044 if a else .058)], .008, 0), GOLD + "m", tr(.074 * math.sin(r), .196, .108 * math.cos(r) - .010) @ rot(y=a), flat=True)


# ------------------------------------------------------------------ keys for blades

def keys(s, i, q):
    f, pen = s.form, s.on("_blades[%d]" % i)
    m = tr(.080 * q, 0, -.070)
    metal = {1: "5A5650m", 2: "8A6236m", 3: GOLD + "m"}[f]
    trim = {1: BRASS, 2: "C99A4Em", 3: "FFF6DE"}[f]
    pen.add(k.block(.034, .200, .064, .006), {1: "7A5B3E", 2: OAK_D, 3: WHITE}[f], tr(.058 * q, -.045, -.066), flat=True)
    for y in (-.12, .03):
        pen.add(k.block(.040, .018, .074, .004), trim, tr(.060 * q, y, -.066), flat=True)
    # The bow, up by the elbow.
    side = m @ base.SIDE
    if f == 1:
        pen.add(bu.hoop(.042, .018, .014, 16), metal, side @ tr(0, .085, 0))
    elif f == 2:
        for x, y in ((-.030, .075), (.030, .075), (0, .122)):
            pen.add(bu.hoop(.024, .013, .013, 12), metal, side @ tr(x, y, 0))
    else:
        pen.add(bu.hoop(.044, .013, .014, 18), metal, side @ tr(0, .090, 0))
        pen.add(sky.star(.036, .34, 4, .014), trim, side @ tr(0, .090, 0))
        for a in (-50, 0, 50):
            pen.add(vm.slab([(-.010, 0), (.010, 0), (0, .030)], .010, 0), metal, side @ tr(0, .090, 0) @ rot(z=a) @ tr(0, .046, 0), flat=True)
    for y in (.030, .010):
        pen.add(vm.cylinder(.020, .020, .010, 10, .002), trim, m @ tr(0, y, 0))
    # The shank ends in an edge, and the bit is cut like a blade.
    long = .715 if f < 3 else .745
    shank = [(-.011, .03), (-.013, -long + .10), (0, -long), (.013, -long + .10), (.011, .03)]
    pen.add(vm.slab(shank, .016, .003, 1), metal, side, flat=True)
    y0 = -long + .235
    if f == 1:
        bits = [[(-.010, y0), (-.010, y0 - .040), (-.074, y0 - .046), (-.074, y0 - .008)], [(-.010, y0 - .062), (-.010, y0 - .120), (-.082, y0 - .130), (-.070, y0 - .070)]]
    elif f == 2:
        bits = [[(-.010, y0 + .01), (-.010, y0 - .030), (-.060, y0 - .050), (-.080, y0 - .010)], [(-.010, y0 - .046), (-.010, y0 - .072), (-.066, y0 - .090), (-.066, y0 - .062)],
                [(-.010, y0 - .088), (-.010, y0 - .140), (-.090, y0 - .170), (-.066, y0 - .102)]]
    else:
        bits = [[(-.010, y0 + .03), (-.010, y0 - .020), (-.066, y0 - .030), (-.088, y0 + .010)], [(-.010, y0 - .034), (-.010, y0 - .060), (-.056, y0 - .072), (-.056, y0 - .046)],
                [(-.010, y0 - .074), (-.010, y0 - .140), (-.094, y0 - .182), (-.070, y0 - .088)]]
        pen.add(vm.slab([(.010, y0 - .02), (.052, y0 - .05), (.010, y0 - .12)][::-1], .010, .002, 1), metal, side, flat=True)
    for o in bits:
        pen.add(vm.slab(o, .012, .003, 1), metal, side, flat=True)
        a, c = Vector((*o[3], 0)), Vector((*o[2], 0))
        pen.add(vm.tube([a, c], .0055, 4), SEAM, side, ao=False)
    pen.add(vm.tube([(.0135, -.04, 0), (.0145, -long + .10, 0), (.001, -long - .002, 0)], .0045, 4), SEAM, side, ao=False)


# ------------------------------------------------------------------ the big door

def straight_frame(s):
    """The frame of forms 1 and 2: 54 cm wide, 87 cm high, 9 cm deep."""
    f, pen = s.form, s.on("_frame")
    wood, dark, cap = {1: ("EFE3C6", "B9A988", "E3C368"), 2: (OAK, OAK_D, OAK_L)}[f]
    for q in (-1, 1):
        pen.add(k.block(.052, .800, .075, .007), wood, tr(.243 * q, -.010, -.008), flat=True)
        pen.add(k.block(.064, .070, .088, .006), cap, tr(.243 * q, -.385, -.008), flat=True)
        if f == 1:
            pen.add(k.bar(.020, .640, .004), dark + "n", tr(.243 * q, .000, -.047), flat=True)
        else:
            # A twisted column up each side.
            for h in (0, 180):
                pts = [(.243 * q + .013 * math.sin(math.radians(h + 90 * i)), -.34 + .70 * i / 16, -.050 + .010 * math.cos(math.radians(h + 90 * i))) for i in range(17)]
                pen.add(vm.tube(pts, .011, 5), OAK_L + "n")
    pen.add(k.block(.560, .060, .080, .007), wood, tr(0, .392, -.008), flat=True)
    pen.add(k.block(.600, .024, .100, .006), cap, tr(0, .428, -.010), flat=True)
    pen.add(k.block(.540, .034, .115, .007), {1: "7A5B3E", 2: OAK_D}[f], tr(0, -.418, -.018), flat=True)
    # Team light in the window over the door, and along the threshold.
    pen.add(k.bar(.430, .056, .012), "team", tr(0, .334, -.030), ao=False, flat=True)
    for x in (-.143, 0, .143):
        pen.add(k.bar(.010, .060, .012), wood, tr(x, .334, -.036), flat=True)
    pen.add(k.bar(.440, .016, .050), wood, tr(0, .300, -.020), flat=True)
    pen.add(k.bar(.420, .016, .012), "team", tr(0, -.394, -.064), ao=False, flat=True)
    # The boards toward the body.
    pen.add(k.bar(.440, .760, .014), dark, tr(0, -.030, .018), flat=True)
    for y in (-.22, .14):
        pen.add(k.bar(.440, .050, .010), wood, tr(0, y, .030), flat=True)
    s.on("torso").add(k.block(.120, .220, .050, .010), {1: "7A5B3E", 2: OAK_D}[f], tr(0, .520, -.112), flat=True)


def straight_leaf(s):
    f, pen = s.form, s.on("_leaf")
    paint = PAINTS[0] if f == 1 else oak
    mid = tr(-.212, -.047, 0)
    pen.add(k.block(.418, .678, .026, .005), paint, mid, flat=True)
    metal = BRASS if f == 1 else "B98A44m"
    for face, z in ((BACK, -.013), (rot(), .013)):
        if f == 2 and z > 0:
            pen.add(k.bar(.35, .60, .004), OAK_L + "n", mid @ tr(0, 0, z), flat=True)
            continue
        for q in (-1, 1):
            for y, h in ((.112, .140), (-.225, .260)):
                m = tr(-.212 + .096 * q, y, z) @ face
                if f == 1:
                    low = darker(PAINTS[0], .66)
                    pen.add(k.bar(.140, h, .004), low + "n", m, flat=True)
                    pen.add(k.block(.112, h - .030, .012, .005), PAINTS[0] + "n", m @ tr(0, 0, .002), flat=True)
                else:
                    panel(s, pen, m @ tr(0, 0, -.004), .146, h, OAK_L, False)
    # The letter slot, with a flap of its own.
    pen.add(k.block(.158, .052, .008, .003), metal, tr(-.215, -.008, -.016), flat=True)
    pen.add(k.bar(.120, .026, .004), "14100En", tr(-.215, -.008, -.021), flat=True)
    s.on("_flap").add(k.block(.132, .036, .006, .002), metal, tr(0, -.019, -.003), flat=True)
    # The number: a brass nine.
    if f == 1:
        nine = [Vector((.021 * math.sin(a), .021 * math.cos(a), 0)) for a in (math.radians(100 + 32.7 * i) for i in range(12))]
        nine += [Vector((.020, -.020, 0)), Vector((.012, -.046, 0)), Vector((-.012, -.056, 0))]
        pen.add(vm.moved(vm.cylinder(.052, .052, .006, 20), rot(x=90)), "3A2E26n", tr(-.212, .240, -.012))
        bu.lit(pen, vm.tube(nine, .0072, 6), lambda co: bu.rgb("FFD873"), tr(-.212, .252, -.019) @ BACK)
        for x, y in ((-.395, .27), (-.04, -.36), (-.38, -.35), (-.03, .10)):
            pen.add(k.shard([(x + dx, y + dy, -.0145) for dx, dy in ((0, 0), (.016, .008), (.020, .030), (.004, .036))] + [(x + .01, y + .015, -.0105)], .0005), "9A7A52n", flat=True)
    # A round knob on both sides, a keyhole that shines, and three hinges.
    for face, z in ((BACK, -.013), (rot(), .013)):
        m = tr(-.388, -.060, z) @ face
        pen.add(vm.moved(vm.lathe([(.022, 0), (.020, .005), (.008, .008), (.008, .018), (.020, .026), (.021, .036), (.010, .044)], 12), rot(x=90)), metal, m)
    pen.add(vm.slab([(-.006, -.020), (.006, -.020), (.003, 0), (.006, .008), (0, .014), (-.006, .008), (-.003, 0)], .004, 0), SEAM, tr(-.388, -.105, -.015) @ BACK, ao=False, flat=True)
    for y in (-.31, -.05, .22):
        pen.add(vm.cylinder(.010, .010, .060, 8, .002), metal, tr(-.002, y - .03, -.016))
        pen.add(k.bar(.060, .040, .004), metal, tr(-.034, y, -.0145), flat=True)


def forest(s):
    """What form 2's door opens on: a path between night trees."""
    pen = s.on("_frame")

    def sky_paint(co):
        glow = math.exp(-((co[0] + .03) ** 2 / .010 + (co[1] + .12) ** 2 / .016))
        c = bu.mix("6A4A86", "191332", smoothstep(-.20, .26, co[1]))
        return bu.mix(c, "FFC772", min(1, glow * 1.1))
    grid = [[(lerp(-.215, .215, i / 10), lerp(-.392, .300, j / 12), 0) for j in range(13)] for i in range(10, -1, -1)]
    bu.lit(pen, k.shell(grid, .003)[0], sky_paint, tr(0, 0, .004))
    path = [(-.10, -.39), (.13, -.39), (.045, -.25), (.005, -.20), (-.040, -.13), (-.060, -.13), (-.035, -.20), (-.02, -.27)]
    bu.lit(pen, vm.slab(path, .003, 0), lambda co: bu.mix("8A6AA0", "FFD894", smoothstep(-.38, -.15, co[1])), tr(0, 0, -.001))
    rng = random.Random(9)
    for z, shade, spots in ((-.001, "3E2E62", ((-.16, .022), (-.105, .013), (.045, .012), (.105, .020))), (-.005, "17122C", ((-.196, .034), (.165, .038), (.075, .020), (-.128, .018)))):
        for x, w in spots:
            lean = rng.uniform(-.02, .02)
            pen.add(vm.slab([(x - w, -.392), (x + w, -.392), (x + w * .45 + lean, -.1), (x + w * .4 + lean, .300), (x - w * .4 + lean, .300), (x - w * .45 + lean, -.1)], .003, 0), shade + "bn", tr(0, 0, z), flat=True)
            for i in range(3):
                y, q, ln = .02 + .085 * i + rng.uniform(0, .03), rng.choice((-1, 1)), rng.uniform(.06, .11)
                end = max(-.21, min(.21, x + lean + q * ln))
                pen.add(vm.tube([(x + lean, y, 0), ((x + lean + end) / 2, y + .030, 0), (end, y + .038, 0)], .006, 4, [w * .32, w * .22, .002]), shade + "bn", tr(0, 0, z))
    for x, y, r in ((-.17, .235, .085), (.02, .275, .07), (.17, .24, .095), (-.06, .29, .06)):
        pen.add(vm.ellipsoid(r, r * .52, .003, 9, 5), "17122Cbn", tr(x, y, -.006))
    # Ferns at the sill, and the fireflies.
    for i in range(11):
        x = lerp(-.20, .20, i / 10)
        if abs(x - .01) > .06:
            pen.add(vm.moved(sky.leaf(rng.uniform(.06, .11), .022, .003), rot(z=rng.uniform(-35, 35))), "2C3A22bn", tr(x, -.392, -.009))
    for i in range(16):
        x, y = rng.uniform(-.18, .18), rng.uniform(-.30, .20)
        pen.add(sky.star(rng.choice((.009, .013, .016)), .42, 4, .004), "FFF09Ag", tr(x, y, -.010 - .010 * rng.random()) @ BACK, ao=False)


def ivy(s):
    """Over the frame of form 2, and the loose corner of it."""
    pen, loose = s.on("_frame"), s.on("_ivy")
    green = lambda co: bu.mix("4C7030", "B2C45C", .5 + .5 * math.sin(co[0] * 90 + co[1] * 130 + co[2] * 70))
    runs = [([(.262, -.40, -.040), (.236, -.22, -.060), (.262, -.02, -.055), (.234, .16, -.062), (.262, .33, -.055), (.21, .425, -.060), (.10, .405, -.062), (.0, .43, -.062)], 5, .042),
            ([(-.255, -.40, -.045), (-.236, -.27, -.060), (-.262, -.14, -.055), (-.240, -.03, -.055)], 8, .045)]
    for pts, seed, every in runs:
        stem, leaves = wild.leafy(pts, .007, .078, seed, every)
        pen.add(stem, "5A4A2C")
        bu.lit(pen, leaves, green)
    for seed, pts in ((2, [(.04, .035, 0), (-.03, .02, -.012), (-.045, -.08, -.016), (-.030, -.19, -.012)]), (6, [(.02, .035, -.004), (.055, .0, -.016), (.060, -.09, -.014)]), (11, [(.0, .03, 0), (.005, -.03, -.018), (.0, -.13, -.020)])):
        stem, leaves = wild.leafy(pts, .006, .058, seed, .036)
        loose.add(stem, "5A4A2C")
        bu.lit(loose, leaves, green)
    # A small lantern hangs from the other corner.
    m = tr(.205, .300, -.062)
    pen.add(vm.tube([(.225, .405, -.045), (.205, .395, -.066), (.205, .345, -.064)], .005, 5), "B98A44m")
    pen.add(vm.cylinder(.030, .008, .024, 6), "B98A44m", m @ tr(0, .026, -.004), flat=True)
    pen.add(vm.cylinder(.020, .024, .050, 6), SEAM, m @ tr(0, -.024, -.004), ao=False, flat=True)
    pen.add(vm.cylinder(.027, .027, .008, 6), "B98A44m", m @ tr(0, -.032, -.004), flat=True)


def round_gate(s):
    """Form 3: a round white frame, two half leaves of palace gate, deep stars."""
    pen = s.on("_frame")
    gold = GOLD + "m"
    pen.add(bu.hoop(.250, .056, .085, 32), WHITE, tr(0, 0, -.008))
    for z in (-.050, .036):
        pen.add(bu.hoop(.226, .012, .012, 32), gold, tr(0, 0, z))
        pen.add(bu.hoop(.276, .012, .012, 32), gold, tr(0, 0, z))
    for z in (-.053, .038):
        pen.add(vm.moved(vm.torus(.251, .0085, 32, 5), rot(x=90)), "team", tr(0, 0, z), ao=False)

    def stars(co):
        x, y = co[0], co[1]
        band = math.exp(-((y - x * .7 - .02 * math.sin(x * 30)) ** 2) / .004)
        return bu.mix(bu.mix("23184E", "5E3A9E", smoothstep(-.2, .2, y + x * .4)), "FFC4DC", band * .85)
    rings = [[(math.sin(math.tau * i / 28) * r, math.cos(math.tau * i / 28) * r, 0) for r in (.004, .05, .10, .15, .19, .226)] for i in range(28, -1, -1)]
    bu.lit(pen, k.shell(rings, .003)[0], stars, tr(0, 0, .006))
    rng = random.Random(12)
    for i in range(26):
        a, r = rng.uniform(0, math.tau), .20 * math.sqrt(rng.random())
        pen.add(sky.star(rng.choice((.007, .010, .010, .020)), .24, 4, .004), "FFF6DAg", tr(r * math.sin(a), r * math.cos(a), -.002 - .012 * rng.random()) @ BACK, ao=False)
    pen.add(vm.moved(vm.cylinder(.232, .232, .012, 28), rot(x=90)), NIGHT, tr(0, 0, .010))
    s.on("torso").add(k.block(.120, .220, .050, .010), NIGHT, tr(0, .520, -.112), flat=True)
    for name, q in (("_leaf", 1), ("_leaf_r", -1)):
        leaf = s.on(name)
        arc = [(q * (-.213 + .204 * math.sin(math.radians(a))), .204 * math.cos(math.radians(a))) for a in range(0, 181, 15)]
        leaf.add(vm.slab(arc if q < 0 else arc[::-1], .018, .003, 1), WHITE, flat=True)
        rim = [Vector((*p, 0)) for p in arc] + [Vector((q * -.213, y, 0)) for y in (-.10, .10)]
        leaf.add(vm.tube(rim + [rim[0]], .0085, 5), gold)
        for z in (-.011, .011):
            for a in (22, 56, 90, 124, 158):
                r = math.radians(a)
                pts = [Vector((q * (-.213 + d * math.sin(r)), d * math.cos(r), z)) for d in (.050, .172)]
                leaf.add(vm.tube(pts, .006, 5, [.004, .007]), gold + "n")
            leaf.add(bu.hoop(.048, .014, .008, 12, 0 if q > 0 else 180, 180 if q > 0 else 360), gold + "n", tr(-.213 * q, 0, z))
            leaf.add(bu.hoop(.120, .008, .007, 12, 0 if q > 0 else 180, 180 if q > 0 else 360), gold + "n", tr(-.213 * q, 0, z))
        leaf.add(vm.tube([(-.190 * q, .032, -.014), (-.186 * q, 0, -.034), (-.190 * q, -.032, -.014)], .007, 5), gold)
        for y in (-.06, .06):
            leaf.add(vm.cylinder(.011, .011, .040, 8, .002), gold, tr(0, y - .02, 0))
    # A gold garland on the loose corner.
    loose = s.on("_ivy")
    for seed, pts in ((2, [(.09, -.055, 0), (.055, -.09, -.020), (.045, -.18, -.022), (.060, -.27, -.018)]), (6, [(.10, -.05, -.004), (.10, -.12, -.026), (.095, -.19, -.022)])):
        stem, leaves = wild.leafy(pts, .005, .048, seed, .034)
        loose.add(stem, gold + "n")
        bu.lit(loose, leaves, lambda co: bu.mix("C98A2E", "FFE08A", .5 + .5 * math.sin(co[1] * 120 + co[0] * 70)))


def small_doors(s):
    """Six small doors of every kind in a ring round the gate (form 3)."""
    ring = s.on("_ring")
    ring.add(bu.hoop(.322, .016, .040, 36), GOLD + "m")
    kinds = [("E3C368", "EFE3C6", "square"), ("5E6B34", "6B452C", "round"), ("6B452C", OAK_D, "arch"), ("B0603A", "F2EADB", "barn"), ("B7BCC2", "4A4650", "hatch"), ("7A4A78", GOLD, "curtain")]
    w, h = .082, .112
    for i, (paint, frame, kind) in enumerate(kinds):
        a = 60 * i
        m = rot(z=-a) @ tr(0, .372, 0)
        pen = s.on("_small[%d]" % i)
        # Its frame turns with the ring, and there is light behind the leaf.
        if kind in ("round", "hatch"):
            ring.add(bu.hoop(.052, .016, .044, 16), frame, m)
            ring.add(vm.moved(vm.cylinder(.046, .046, .006, 16), rot(x=90)), SEAM, m @ tr(0, 0, -.004), ao=False)
            pen.add(vm.moved(vm.cylinder(.043, .043, .012, 16, .003), rot(x=90)), paint, tr(-.042, 0, -.006))
            if kind == "round":
                for x in (-.022, 0, .022):
                    pen.add(k.bar(.004, .074, .004), darker(paint) + "n", tr(-.042 + x, 0, -.007), flat=True)
                pen.add(vm.ellipsoid(.008, .008, .008, 8, 5), BRASS, tr(-.042, 0, -.012))
            else:
                pen.add(bu.hoop(.022, .007, .008, 12), "E8B84Em", tr(-.042, 0, -.012))
                pen.add(k.bar(.046, .006, .006), "E8B84Em", tr(-.042, 0, -.012), flat=True)
        else:
            top = [(-w / 2 - .010, -h / 2), (w / 2 + .010, -h / 2), (w / 2 + .010, h * .32)] + ([(0, h / 2 + .012)] if kind == "arch" else [(w / 2 + .010, h / 2 + .008), (-w / 2 - .010, h / 2 + .008)]) + [(-w / 2 - .010, h * .32)]
            ring.add(vm.slab(top, .044, .004, 1), frame + ("m" if kind == "curtain" else ""), m, flat=True)
            ring.add(k.bar(w - .004, h - .014, .004), paint if kind == "barn" else SEAM, m @ tr(0, -.002, -.0215), ao=False, flat=True)
            leaf = [(-w + .002, -h / 2 + .004), (-.002, -h / 2 + .004), (-.002, h * .26), (-.042, h * .44 if kind == "arch" else h * .26), (-w + .002, h * .26)] if kind == "arch" else [(-w + .002, -h / 2 + .004), (-.002, -h / 2 + .004), (-.002, h / 2 - .004), (-w + .002, h / 2 - .004)]
            if kind == "barn":
                for x in (-.0675, -.041, -.0145):
                    pen.add(k.block(.025, h - .008, .010, .002), paint, tr(x, 0, -.006), flat=True)
            else:
                pen.add(vm.slab(leaf, .010, .002, 1), paint, tr(0, 0, -.006), flat=True)
            mid = tr(-.041, 0, -.012)
            if kind == "square":
                for x, y, hh in ((-.018, .022, .036), (.018, .022, .036), (-.018, -.028, .040), (.018, -.028, .040)):
                    pen.add(k.bar(.026, hh, .004), darker(paint, .72) + "n", mid @ tr(x, y, 0), flat=True)
            elif kind == "arch":
                for y in (-.030, .018):
                    pen.add(k.bar(.074, .010, .005), "2A2422n", mid @ tr(0, y, 0), flat=True)
            elif kind == "barn":
                for q in (-1, 1):
                    pen.add(k.bar(.009, .112, .004), frame + "n", mid @ rot(z=33 * q), flat=True)
                for y in (-.046, .046):
                    pen.add(k.bar(.074, .009, .005), frame + "n", mid @ tr(0, y, 0), flat=True)
            else:
                for x in (-.026, -.009, .009, .026):
                    pen.add(vm.cylinder(.009, .007, .098, 6), paint + "n", mid @ tr(x, -.049, 0))
                pen.add(k.bar(.078, .010, .010), GOLD + "mn", mid @ tr(0, .046, -.002), flat=True)
            pen.add(vm.ellipsoid(.006, .006, .006, 6, 4), BRASS, mid @ tr(-.032, -.004, -.004))
    # Between the doors, small gold keystones hold them.
    for i in range(6):
        ring.add(k.block(.030, .052, .030, .005, (.6, 1)), GOLD + "m", rot(z=-30 - 60 * i) @ tr(0, .352, 0), flat=True)


def build(b, form=1):
    s = Skin(b, __file__, form)
    body(s)
    armor(s)
    head(s)
    keys(s, 0, 1)
    keys(s, 1, -1)
    if form < 3:
        straight_frame(s)
        straight_leaf(s)
        if form == 2:
            forest(s)
            ivy(s)
    else:
        round_gate(s)
        small_doors(s)
    sig.trim(b, most=26200)
