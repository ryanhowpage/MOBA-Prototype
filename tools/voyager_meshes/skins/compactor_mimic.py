"""Mimic (Deep Space): Compactor.

A huge old treasure chest with someone in it: dark oak and iron bands, a barrel
lid that stands ajar over two rows of teeth, two yellow eyes in the dark and a
long violet tongue over the lip. Its front is still the pair of doors that
opens for a passenger, onto a bay lined with gold.
"""

import math
import random

import vm
from skinkit import Skin
from skins import _bones as bones
from skins import _desert as desert
from skins import _fire_rock as fire
from skins import _islands as isle
from skins import _treasure as gold
from vm import Vector, lerp, rot, scl, smoothstep, tr
from voyagers import o6kit as k

OAK_DK, OAK_LT = "5C2E16", "C47C44"
IRON, IRON_LT, IRON_DK = "4C5058", "8A9099", "24262C"
GOLD, GOLD_DK = "FFC93C", "B8741C"
VIOLET, VIOLET_DK, VIOLET_LT = "A04FD0", "5E2390", "D88CF0"
BAY, EYE, WARN = "var:_bay_mat", "var:_lamp_mat", "var:_warn_mat"


def oak(axis, seed=0.0, dirt=True):
    lo, hi = isle.rgb(OAK_DK), isle.rgb(OAK_LT)
    from mathutils import noise

    def fn(co):
        q = Vector([c * (2.6 if i == axis else 27.0) + seed for i, c in enumerate(co)])
        t = .46 + .55 * noise.noise(q) + .25 * noise.noise(q * 2.3)
        c = isle.mix(lo, hi, t)
        return c
    return fn


def boards(pen, spots, axis, seed=0):
    """Oak boards: (middle, size, turn), each with its own grain."""
    for i, (at, size, turn) in enumerate(spots):
        pen.add(k.block(*size, .011), oak(axis, seed + i * 3.7), tr(*at) @ rot(*turn), flat=True)


def studs(pen, spots, r=.017, color=IRON_LT):
    isle.plain(pen, vm.merge(*[vm.moved(vm.moved(vm.ellipsoid(r, r, r * .7, 6, 4), rot(y=a)), tr(*p)) for p, a in spots]), color, metal=True, ao=False)


def chest(s):
    p = s.on("torso")
    # Boards on the sides and the back, a floor and a sill, so the mouth stays open.
    n, h = 5, .172
    for q in (-1, 1):
        boards(p, [((.452 * q, .175 + h * i, -.005), (.075, h - .008, .73), (0, 0, 0)) for i in range(n)], 2, 11 * q)
    boards(p, [((0, .175 + h * i, -.372), (.96, h - .008, .075), (0, 0, 0)) for i in range(n)], 0, 5)
    p.add(k.block(1.03, .11, .82, .018), oak(0, 2.0), tr(0, .035, -.005), flat=True)
    # An iron frame: corners, a rim on top and a foot below.
    for x in (-.482, .482):
        for z in (-.372, .345):
            p.add(k.block(.085, .90, .085, .012), IRON + "m", tr(x, .535, z), flat=True)
            for y in (.135, .945):
                p.add(k.block(.104, .115, .104, .016), GOLD_DK + "m", tr(x, y, z), flat=True)
    for z in (-.385, .368):
        p.add(k.block(1.05, .060, .060, .012), IRON + "m", tr(0, .985, z), flat=True)
    for x in (-.492, .492):
        p.add(k.block(.060, .060, .78, .012), IRON + "m", tr(x, .985, -.005), flat=True)
    # Two straps round the sides, and one down the back under each hinge.
    for q in (-1, 1):
        for z in (-.13, .13):
            p.add(k.block(.020, .86, .075, .006), IRON + "m", tr(.497 * q, .53, z), flat=True)
        p.add(k.block(.085, .86, .020, .006), IRON + "m", tr(.27 * q, .53, -.417), flat=True)
    studs(p, [((.512 * q, y, z), 90) for q in (-1, 1) for y in (.20, .52, .84) for z in (-.13, .13)]
          + [((x, y, -.432), 0) for x in (-.27, .27) for y in (.20, .52, .84)]
          + [((x, y, z + (.050 if z > 0 else -.050)), 0) for x in (-.482, .482) for y in (.40, .66) for z in (-.372, .345)], .019)
    # Team light: a line let into the foot all round, and one down the back.
    p.add(vm.band(.014, .056, .535, .430, 9.0, .020, 40, 0, -.005), "team")
    p.add(k.block(.34, .045, .020, .006), "team", tr(0, .93, -.418), flat=True)
    # A lock plate on the back with a keyhole nobody has the key for... they are beside it.
    p.add(vm.slab(k.chamfered(.20, .24, .05), .022, .006, 1), GOLD_DK + "m", tr(0, .62, -.420), flat=True)
    isle.plain(p, vm.merge(vm.moved(vm.cylinder(.026, .026, .006, 10), tr(0, .65, -.430) @ rot(x=-90)), vm.moved(k.bar(.026, .085, .006), tr(0, .605, -.434))), "120A08", ao=False)
    # The bay: dark boards, a glow down each side and up from the floor.
    isle.plain(p, k.block(.82, .84, .012, .003), "35190D", tr(0, .53, -.328), True)
    for q in (-1, 1):
        isle.plain(p, k.block(.012, .84, .60, .003), "4A2412", tr(.411 * q, .53, -.02), True)
        p.add(k.block(.020, .76, .034, .004), BAY, tr(.402 * q, .53, .245), flat=True)
    p.add(k.block(.74, .012, .030, .003), BAY, tr(0, .096, .30), flat=True)
    for bm, c in gold.heap(.36, .24, .050, 34, 4, .045, .092):
        isle.plain(p, bm, c, tr(0, 0, .02), metal=True, ao=False)
    # Coins that never made it back under the lid.
    rnd = random.Random(8)
    for i in range(12):
        q = (-1, 1)[i % 2]
        isle.plain(p, isle.coin(.048, .012, 9), gold.GOLDS[i % 4], tr(.485 * q + rnd.uniform(-.02, .02), 1.018, lerp(-.24, .30, i / 11)) @ rot(rnd.uniform(-14, 14), rnd.uniform(0, 90), rnd.uniform(-14, 14)), metal=True, ink=True, ao=False)


def doors(s):
    """Two halves of the front: upright boards, two straps, a ring to pull."""
    for name, q in (("_door_l", 1), ("_door_r", -1)):
        p = s.on(name)
        for i in range(3):
            p.add(k.block(.143, .865, .070, .012), oak(1, 21 + i * 5 + q), tr(-q * (.090 + .150 * i), 0, 0), flat=True)
        isle.plain(p, k.block(.44, .84, .012, .003), "35190D", tr(-q * .240, 0, -.040), True)
        for y in (-.27, .25):
            p.add(k.block(.455, .085, .022, .006), IRON + "m", tr(-q * .236, y, .042), flat=True)
            # Straps end in a spear point near the middle.
        studs(p, [((-q * x, y, .056), 0) for x in (.05, .20, .35) for y in (-.27, .25)], .018)
        # Knuckles of the hinge.
        p.add(vm.merge(*[vm.moved(vm.cylinder(.030, .030, .13, 10, .005), tr(q * .006, y - .065, .034)) for y in (-.27, .25)]), IRON_LT + "m")
        # A lion ring to pull it by.
        p.add(vm.moved(vm.ellipsoid(.042, .042, .026, 10, 6), tr(-q * .385, -.02, .042)), GOLD_DK + "m")
        p.add(vm.moved(vm.torus(.048, .010, 16, 6), tr(-q * .385, -.070, .062) @ rot(x=82)), GOLD + "m")
        # Teeth down the edge where the halves meet.
        spots = [((-q * .448, y + (.045 if q > 0 else -.045), .030), (-q, 0, .10), .075, .040) for y in (-.33, -.15, .03, .21, .38)]
        bm, paint = bones.teeth(spots, .6, 5)
        p.add(bm, paint, flat=True)


def lid(s):
    """A barrel of boards from the hinge to the front lip, lifted 17 degrees."""
    p = s.on("_lid")
    tip = rot(x=-17)
    r, c = .418, .405  # half the depth, where its middle is
    high = .335
    n = 8

    def rim(a, grow=0.0):
        return (c - (r + grow) * math.cos(a), (high + grow) * math.sin(a) + .025)
    # Boards along the barrel, side by side.
    for i in range(n):
        a0, a1 = math.pi * (i + .04) / n, math.pi * (i + .96) / n
        z0, y0 = rim(a0)
        z1, y1 = rim(a1)
        mid = Vector((0, (y0 + y1) / 2, (z0 + z1) / 2))
        long = math.hypot(y1 - y0, z1 - z0)
        turn = math.degrees(math.atan2(-(y1 - y0), z1 - z0))
        p.add(k.block(.98, .062, long, .012), oak(0, 40 + i * 4.1), tip @ tr(*mid) @ rot(x=turn), flat=True)
    # Its two ends, half round.
    pts = [rim(math.pi * i / 10, -.02) for i in range(11)]
    for q in (-1, 1):
        poly = [(z, y) for z, y in pts]
        bm = vm.slab([(z, y) for z, y in reversed(poly)], .050, .006, 1)
        p.add(bm, oak(0, 60 + q), tip @ tr(.462 * q, 0, 0) @ rot(y=-90) @ scl(1, 1, 1), flat=True)
    # The dark inside, so the eyes have somewhere to look out from.
    under = [[(x, rim(math.pi * i / 8, -.045)[1], rim(math.pi * i / 8, -.045)[0]) for x in (.43, -.43)] for i in range(9)]
    out, back = k.shell(under, .006)
    isle.plain(p, vm.merge(out, back), "1A0B12", tip, ao=False)
    # Iron: a band near each end, two between, a frame along the lip.
    for x, w in ((-.462, .085), (.462, .085), (-.20, .070), (.20, .070)):
        gold.strap(p, [(x, rim(math.pi * i / 12, .040)[1], rim(math.pi * i / 12, .040)[0]) for i in range(13)], w, .026, IRON if w > .08 else GOLD_DK, True, tip)
        studs(p, [((tip @ Vector((x, rim(math.pi * t, .050)[1], rim(math.pi * t, .050)[0]))), 0) for t in (.16, .33, .50, .67, .84)], .021)
    p.add(k.block(1.02, .062, .050, .010), IRON + "m", tip @ tr(0, .022, .822), flat=True)
    # Corner caps, and the plate the lock used to hold shut.
    for x in (-.485, .485):
        p.add(k.block(.090, .105, .110, .016), GOLD_DK + "m", tip @ tr(x, .030, .800), flat=True)
    p.add(vm.slab([(-.13, -.045), (.13, -.045), (.13, .06), (.075, .135), (-.075, .135), (-.13, .06)], .024, .006, 1), GOLD + "m", tip @ tr(0, .030, .853) @ rot(x=-9), flat=True)
    p.add(gold.gem(.034, .05), "3CD6A0bm", tip @ tr(0, .070, .868) @ rot(x=81), flat=True)
    for q in (-1, 1):
        p.add(k.block(.045, .055, .80, .010), IRON + "m", tip @ tr(.492 * q, .022, .412), flat=True)
    # Team light along the top of the barrel, from front to back.
    gold.strap(p, [(0, rim(math.pi * i / 12, .034)[1], rim(math.pi * i / 12, .034)[0]) for i in range(2, 11)], .050, .012, IRON_DK, True, tip)
    rows = [[(x, rim(math.pi * i / 12, .044)[1], rim(math.pi * i / 12, .044)[0]) for i in range(2, 11)] for x in (-.016, .016)]
    a, bk = k.shell(rows, .012)
    p.add(vm.merge(a, bk), "team", tip)
    # Hinges at the back.
    for x in (-.27, .27):
        p.add(vm.moved(vm.cylinder(.034, .034, .16, 10, .006), tr(x - .08, 0, -.022) @ rot(z=-90)), IRON_LT + "m")
    # Upper teeth: long at the corners, smaller toward the middle, and along the sides.
    spots, rnd = [], random.Random(3)
    for i in range(9):
        x = -.42 + .105 * i
        ln = (.165, .105, .120, .085, .095, .085, .120, .105, .165)[i]
        spots.append(((x, .002, .800), (0, -1, .10 + rnd.uniform(-.05, .05)), ln, .034 if ln < .15 else .044))
    for q in (-1, 1):
        for i in range(4):
            spots.append(((.470 * q, .002, .68 - .125 * i), (0, -1, 0), .085 - .012 * i, .030))
    bm, paint = bones.teeth(spots, .75, 6)
    p.add(bm, paint, tip, flat=True)


def padlock(s):
    """Broken open long ago, hanging from its hasp."""
    p = s.on("_lock")
    # The hasp is bent up with the lid; the lock hangs straight down from it, off to one side of the tongue.
    at = rot(x=-17) @ Vector((0, .03, .84)) - Vector((0, .03, .84))
    x = .345
    m = tr(x, at.y, at.z)
    p.add(k.block(.085, .10, .030, .008), GOLD_DK + "m", m @ tr(0, .02, .022) @ rot(x=-17), flat=True)
    p.add(vm.moved(vm.torus(.052, .013, 14, 6), m @ tr(0, -.055, .048) @ rot(x=90) @ scl(1, 1, 1.15)), IRON_LT + "m")
    body = m @ tr(.010, -.140, .052) @ rot(z=-9) @ scl(.86, .86, .86)
    p.add(vm.slab(k.chamfered(.150, .135, .034), .070, .012, 1), GOLD + "m", body, flat=True)
    isle.plain(p, vm.merge(vm.moved(vm.cylinder(.017, .017, .006, 8), tr(0, .010, .036) @ rot(x=90)), vm.moved(k.bar(.016, .050, .006), tr(0, -.018, .038))), "2A1206", body, ao=False)


def mouth(s):
    """The lower lip with its teeth, and the tongue."""
    p = s.on("_jaw")
    p.add(vm.tube([(lerp(-.44, .44, i / 10), .030 + .010 * math.sin(i * 2.1), .020) for i in range(11)], .034, 8), lambda co: isle.mix("4C1030", "8E2A5C", isle.cloud(co, 14)))
    spots = []
    for i in range(8):
        x = -.385 + .110 * i
        if abs(x) < .11:
            continue  # room for the tongue
        spots.append(((x, .045, .024), (0, 1, .16), (.115, .080, .092, .07, .07, .092, .080, .115)[i], .034))
    bm, paint = bones.teeth(spots, .75, 6)
    p.add(bm, paint, flat=True)

    line = isle.smooth([(0, 1.05, -.02), (0, 1.06, .10), (0, 1.10, .27), (0, 1.12, .40), (0, 1.09, .52), (0, 1.03, .592), (0, .94, .635), (0, .85, .645), (0, .765, .665), (0, .72, .715), (0, .725, .765)], 3)
    q = fire.chain(s, ["_tongue[0]", "_tongue[1]", "_tongue[2]", "_tongue[3]"], "torso", line)
    n = len(line) - 1
    rows = []
    for j in range(11):
        u = j / 10 * 2 - 1
        row = []
        for i, c in enumerate(line):
            t = i / n
            w = lerp(.135, .115, t) if t < .72 else .115 * math.sqrt(max(1 - ((t - .72) / .30) ** 2, .16))
            w *= 1 + .10 * math.sin(t * 9) * (1 - t)
            d = (line[min(i + 1, n)] - line[max(i - 1, 0)]).normalized()
            up = Vector((1, 0, 0)).cross(d) * -1  # out of its upper side
            lift = .030 * (1 - abs(u) ** 2.4) - .026 * math.exp(-(u / .16) ** 2) - .018 * abs(u) ** 3
            row.append(c + Vector((u * w, 0, 0)) + up * lift)
        rows.append(row)
    a, b2 = k.shell(rows, .042)

    def skin(co):
        mid = math.exp(-(co[0] / .026) ** 2)
        c = isle.mix(VIOLET_DK, VIOLET, .35 + .65 * isle.cloud(co, 16, 3))
        c = isle.mix(c, VIOLET_LT, .75 * smoothstep(.95, .74, co[1]))
        return isle.mix(c, "4A1670", .8 * mid)
    q.add(vm.merge(a, b2), skin)
    s.b.pieces[-1]["keep"] = True
    # Bumps, wet.
    rnd, bits = random.Random(5), []
    for i in range(26):
        j = rnd.randrange(8, n - 2)
        u = rnd.choice((-1, 1)) * rnd.uniform(.30, .80)
        c = line[j]
        d = (line[j + 1] - line[j - 1]).normalized()
        up = Vector((1, 0, 0)).cross(d) * -1
        bits.append(vm.moved(vm.ellipsoid(.010, .010, .010, 5, 3), tr(*(c + Vector((u * .11, 0, 0)) + up * (.030 * (1 - abs(u) ** 2.4) + .001)))))
    isle.plain(q, vm.merge(*bits), "EDB6FF", ao=False)


def eyes(s):
    """Two yellow eyes that float in the dark, slit like a cat's."""
    p = s.on("_eyes")
    for q in (-1, 1):
        m = tr(.190 * q, .035, .085) @ rot(x=-6, y=10 * q)
        p.add(vm.ellipsoid(.092, .070, .040, 14, 8), EYE, m @ rot(z=14 * q))
        isle.plain(p, vm.ellipsoid(.016, .056, .012, 8, 6), "1A0B04", m @ tr(-.012 * q, .0, .036), ao=False)
        # A heavy brow makes them a little hungry.
        isle.plain(p, vm.merge(*k.shell([[(.110 * math.cos(a) * g, .072 * math.sin(a) * g, z) for g, z in ((1.0, .05), (1.25, .0))] for a in [math.radians(lerp(15, 165, i / 7)) for i in range(8)]], .016)), "38152C", m @ rot(z=-14 * q) @ tr(0, -.010, 0), ao=False)


def hoard(s):
    """The heap of coins under the lid, on what used to be the cube."""
    p = s.on("_cube")
    base = tr(0, -.40, .02)
    isle.plain(p, gold.mound(.39, .29, .20), GOLD_DK, base, metal=True)
    for bm, c in gold.heap(.37, .27, .205, 64, 12, .047, .004):
        isle.plain(p, bm, c, base, metal=True, ao=False)
    isle.plain(p, vm.merge(*k.shell([[(x, -.41, z) for z in (-.32, .33)] for x in (-.415, .415)], .012)), "3A1D10")
    for x, y, z, r, c in ((-.21, .155, .16, .050, "3CD6A0"), (.24, .135, .14, .044, "E84FA8"), (.05, .215, .10, .038, "7FE3FF"), (-.10, .20, -.10, .046, "FF8A3C")):
        p.add(gold.gem(r, r * 1.5), c + "bm", base @ tr(x, y, z) @ rot(24, 30, 18), flat=True)
    p.add(gold.crown(.085, .115), GOLD + "m", base @ tr(.20, .13, .02) @ rot(x=8, z=-24))
    # A string of pearls over the lip.
    isle.plain(p, vm.merge(*[vm.moved(vm.ellipsoid(.017, .017, .017, 7, 5), tr(-.34 + .025 * i, -.245 - .040 * math.sin(i * .42) + (.02 if i > 7 else 0), .245 + .06 * math.sin(i * .35))) for i in range(13)]), "FFF3E2", ao=False)


def press(s):
    p = s.on("_ram")
    p.add(k.block(.78, .74, .050, .010), oak(0, 77), flat=True)
    for x in (-.37, .37):
        p.add(k.block(.060, .74, .065, .008), IRON + "m", tr(x, 0, 0), flat=True)
    for y in (-.35, .35):
        p.add(k.block(.78, .055, .065, .008), IRON + "m", tr(0, y, 0), flat=True)
    for i in range(5):
        for j in range(5):
            isle.plain(p, isle.coin(.058, .018, 10), gold.GOLDS[(i * 2 + j) % 4], tr(-.27 + .135 * i, -.26 + .13 * j, .024) @ rot(x=90), metal=True, ao=False)
    for x, y in ((-.202, -.065), (.202, .065), (0, .195)):
        p.add(gold.gem(.030, .05), "3CD6A0bmn", tr(x, y, .040) @ rot(x=90), flat=True)
    # The rods it slides on.
    for x in (-.30, .30):
        isle.plain(p, vm.moved(vm.cylinder(.022, .022, .07, 8), tr(x, -.30, -.03) @ rot(x=-90)), IRON_LT, metal=True)


def trinkets(s):
    # One coin that never stops spinning, balanced on the corner.
    p = s.on("_warn")
    p.add(vm.moved(vm.torus(.040, .008, 14, 6), tr(0, -.022, 0) @ rot(x=90)), GOLD + "m")
    p.add(vm.cylinder(.036, .036, .010, 12), WARN, tr(0, -.022, -.005) @ rot(x=90))
    # The ring of keys at its back.
    q = s.on("_can")
    s.on("torso").add(vm.tube([(-.40, .67, -.40), (-.40, .665, -.48), (-.40, .690, -.505)], .012, 6), IRON_LT + "m")
    q.add(vm.moved(vm.torus(.066, .010, 18, 6), tr(0, -.052, 0) @ rot(z=90)), IRON_LT + "m")
    for i, (a, c) in enumerate(((-16, GOLD), (4, IRON_LT), (24, GOLD_DK))):
        m = tr(.012 * (i - 1), -.105, .022 * (i - 1)) @ rot(x=a)
        q.add(vm.merge(vm.moved(vm.torus(.028, .008, 10, 5), tr(0, -.020, 0) @ rot(z=90)), vm.moved(vm.cylinder(.009, .009, .125, 6), tr(0, -.170, 0)), vm.moved(k.bar(.012, .022, .045), tr(0, -.155, .024)), vm.moved(k.bar(.012, .018, .035), tr(0, -.120, .019))), c + "m", m)


def arm(s, name, hand, q):
    """Iron rings for shoulders, oak beams strapped with iron, planks for hands."""
    b = s.b
    upper, fore = b.arm(name, -.370)
    u, f = s.on(name, weights=upper), s.on(name, weights=fore)
    # The shoulder: a chest handle's boss, and the handle itself bowed over it.
    u.add(vm.moved(vm.cylinder(.135, .120, .13, 14, .014), tr(-.085 * q, 0, 0) @ rot(z=-90 * q)), IRON + "m")
    u.add(vm.moved(vm.ellipsoid(.085, .040, .085, 12, 6), tr(.046 * q, 0, 0) @ rot(z=-90 * q)), GOLD_DK + "m")
    bow = [(.02 * q, .00, -.165), (.07 * q, .105, -.155), (.115 * q, .165, -.08), (.125 * q, .175, 0), (.115 * q, .165, .08), (.07 * q, .105, .155), (.02 * q, .00, .165)]
    u.add(vm.tube(isle.smooth(bow, 3), .028, 8), IRON_LT + "m")
    for z in (-.165, .165):
        u.add(vm.ellipsoid(.045, .045, .036, 10, 6), IRON + "m", tr(.015 * q, 0, z))
    # Upper beam, leaning out to the elbow.
    m = tr(.095 * q, -.205, 0) @ rot(z=25 * q)
    u.add(k.block(.150, .33, .175, .020), oak(1, 81 + q), m, flat=True)
    for y in (-.09, .08):
        u.add(k.block(.168, .042, .194, .008), IRON + "m", m @ tr(0, y, 0), flat=True)
    # Elbow: a fat peg.
    e = tr(.182 * q, -.375, 0)
    u.add(vm.moved(vm.cylinder(.092, .092, .21, 14, .012), e @ tr(-.105, 0, 0) @ rot(z=-90)), IRON + "m")
    u.add(vm.moved(vm.cylinder(.050, .050, .25, 8, .010), e @ tr(-.125, 0, 0) @ rot(z=-90)), GOLD_DK + "m")
    # Forearm: a heavier beam, with a lit strap at the wrist.
    f.add(k.block(.215, .255, .215, .026, (.80, .80)), oak(1, 91 + q), tr(.188 * q, -.535, 0), flat=True)
    f.add(k.block(.232, .040, .232, .008), IRON + "m", tr(.188 * q, -.470, 0), flat=True)
    f.add(k.block(.246, .052, .246, .008), IRON + "m", tr(.188 * q, -.622, 0), flat=True)
    f.add(vm.band(-.634, -.610, .130, .130, 9.0, .012, 20, .188 * q, 0), "team")
    # The hand: three planks held by iron, claws for fingers.
    h = s.on(hand)
    for i in (-1, 0, 1):
        h.add(k.block(.122, .320, .075, .012), oak(1, 101 + i * 7 + q), tr(.127 * i, -.175, .010), flat=True)
    for y in (-.075, -.285):
        h.add(k.block(.400, .060, .100, .010), IRON + "m", tr(0, y, .010), flat=True)
    studs(h, [((x, y, .062), 0) for x in (-.15, 0, .15) for y in (-.075, -.285)] + [((x, y, -.042), 0) for x in (-.15, .15) for y in (-.075, -.285)], .019)
    isle.plain(h, isle.coin(.062, .016, 12), GOLD, tr(0, -.180, .046) @ rot(x=90), metal=True, ao=False)
    for i in (-1, 0, 1):
        h.add(k.block(.088, .075, .090, .014), IRON + "m", tr(.127 * i, -.350, .010) @ rot(x=-10), flat=True)
        h.add(vm.tube([(.127 * i, -.370, .012), (.127 * i, -.430, .024), (.127 * i, -.475, .062), (.127 * i, -.490, .105)], .036, 7, [.038, .036, .024, .003]), lambda co: isle.mix("2A2018", "D8C49A", smoothstep(.03, .10, co[2])))


def leg(s, name, foot, q):
    """Short carved legs with a lion's paw under each, as old chests have them."""
    thigh, shin = s.b.leg(name, -.200, -.420)
    u, f = s.on(name, weights=thigh), s.on(name, weights=shin)
    wood = oak(1, 131 + q)
    u.add(vm.loft([(.03, .115, .125, 3.0), (-.06, .150, .165, 3.0), (-.15, .148, .160, 3.0), (-.235, .105, .115, 2.6)], 18), wood)
    u.add(vm.band(-.075, -.035, .160, .175, 3.0, .024, 20), IRON + "m")
    f.add(vm.loft([(-.200, .105, .110, 2.6), (-.300, .080, .085, 2.2), (-.420, .092, .100, 2.2)], 16), wood)
    f.add(vm.band(-.330, -.292, .094, .099, 2.2, .020, 18), "team")
    g = s.on(foot)
    paw = lambda co: isle.mix(OAK_DK, OAK_LT, smoothstep(-.14, .02, co[1]) * (.45 + .55 * isle.cloud(co, 13, 2)))
    g.add(vm.loft([(-.138, .125, .165, 2.4, 0, .015), (-.100, .140, .185, 2.4, 0, .018), (-.040, .120, .150, 2.2, 0, .000), (.035, .092, .100, 2.2)], 18), paw)
    for i in (-1, 0, 1):
        x = .092 * i
        g.add(vm.ellipsoid(.054, .056, .085, 10, 7), paw, tr(x, -.084, .175 + (.018 if i == 0 else 0)))
        g.add(vm.tube([(x, -.075, .225 + (.018 if i == 0 else 0)), (x, -.088, .275 + (.012 if i == 0 else 0)), (x, -.130, .300 + (.010 if i == 0 else 0))], .024, 6, [.024, .020, .002]), IRON_LT + "m")


def build(b):
    s = Skin(b, __file__)
    s.body(keep=["none"])
    s.on("hips").add(k.block(.66, .11, .46, .016), IRON_DK, tr(0, -.035, 0), flat=True)
    chest(s)
    doors(s)
    lid(s)
    padlock(s)
    mouth(s)
    eyes(s)
    hoard(s)
    press(s)
    trinkets(s)
    for q, a, h in ((1, "arm_l", "hand_l"), (-1, "arm_r", "hand_r")):
        arm(s, a, h, q)
    for q, l, f in ((1, "leg_l", "_foot_l"), (-1, "leg_r", "_foot_r")):
        leg(s, l, f, q)
    desert.slim(b, 24600)
