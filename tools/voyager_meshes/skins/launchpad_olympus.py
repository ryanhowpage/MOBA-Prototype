"""Olympus (Flagship): Launchpad.

A place on a mountain that three ages have built on. First a rough altar on
four squat legs, with olive branches, a clay lamp on a post and two jars. Then
a white temple with bronze doors, a bowl of fire and the sun laid in the floor.
Last the house of the gods: marble and gold, columns that need no ground, a sun
that turns, and twelve small chairs round the ring.
"""

import math
import random

import vm
from skinkit import Skin
from skins import _burning as burn
from skins import _desert as desert
from skins import _islands as isle
from skins import _marble as mar
from skins import _myths as myths
from skins import _treasure as gold
from vm import Vector, lerp, rot, scl, smoothstep, tr
from voyagers import o6kit as k

RING, TRENCH, VENT, BEACON = "var:_ring_mat", "var:_trench_mat", "var:_vent_mat", "var:_beacon_mat"
SPOTS = [(-.62, .52), (.62, .52), (-.62, -.52), (.62, -.52)]
VENTS = [(-.45, .35), (.45, .35), (-.45, -.35), (.45, -.35)]
W, D = 1.53, 1.33
STONE = myths.rock("9C8660", "E3CFA2", "F6EACB", 8.0, 1.0)
DEEP = myths.rock("6E5D42", "A8946C", None, 8.0, 4.0)
WHITE = mar.marble()
BRONZE, BRONZE_DK = "B9793A", "7C4A22"
GOLD, GOLD_DK = "FFC845", "C98A22"
OLIVE = ("5E7236", "A9BC68")
CLAY, CLAY_DK = "C8703F", "8A4526"
WOOD = isle.grain("6E5236", "B8956A", 30, 1)


def rounded(at, turn=0.0):
    return tr(*at) @ rot(y=turn)


def jet_mouths(p, color, metal):
    for x, z in VENTS:
        ring = vm.lathe([(.075, 0), (.115, -.010), (.125, -.050), (.112, -.062), (.085, -.058)], 14, cap0=False, cap1=False)
        p.add(ring, color + ("m" if metal else ""), tr(x, -.058, z))
        p.add(vm.cylinder(.088, .088, .008, 14), VENT, tr(x, -.105, z))


# ------------------------------------------------------------------ the floor and its ring

def altar(s):
    """Form 1: two courses of rough blocks under a floor of flagstones."""
    p, rnd = s.on("_deck"), random.Random(11)
    p.add(mar.rect(W - .30, D - .30, [-.110, -.085, .10], [.03, 0, 0], 8.0, 24), DEEP)
    # Blocks along each side, no two alike.
    for side in range(4):
        long, off = (W, D / 2) if side % 2 == 0 else (D, W / 2)
        turn = rot(y=90 * side)
        for course, (y, h, back, n) in enumerate(((-.022, .110, .035, 5), (.088, .118, .012, 6 if side % 2 == 0 else 5))):
            cuts = [0.0]
            for i in range(n):
                cuts.append(cuts[-1] + rnd.uniform(.7, 1.3))
            cuts = [(c / cuts[-1] - .5) * (long - back * 2) for c in cuts]
            for a, c in zip(cuts, cuts[1:]):
                w = c - a - .010
                m = turn @ tr((a + c) / 2, y + rnd.uniform(-.004, .004), off - back - .085 + rnd.uniform(-.008, .008)) @ rot(rnd.uniform(-2, 2), rnd.uniform(-2, 2), rnd.uniform(-1.5, 1.5))
                p.add(k.block(w, h - .008, .17, .022), STONE, m, flat=True)
    # A line of light in the joint between the courses, all round, for the team.
    p.add(mar.rect(W - .045, D - .045, [.024, .044], None, 14.0, 40), "team")
    # The floor: flat stones that never quite fitted.
    pts = burn.cells(30, 7, W - .12, D - .12, 3)
    for _, poly in pts:
        q = [(x - (W - .12) / 2, y - (D - .12) / 2) for x, y in poly]
        cx, cy = sum(a for a, _ in q) / len(q), sum(a for _, a in q) / len(q)
        if math.hypot(cx, cy + .05) < .30:
            continue
        q = [(cx + (x - cx) * .955, cy + (y - cy) * .955) for x, y in q]
        p.add(vm.slab(q, .05, .008, 1), STONE, tr(0, .137 + rnd.uniform(-.004, .004), 0) @ rot(x=-90), flat=True)
    p.add(mar.rect(W - .13, D - .13, [.10, .150], None, 12.0, 24), "4B4237n")
    c = tr(0, 0, .05)
    p.add(vm.lathe([(.462, .120), (.468, .160), (.455, .172), (.30, .174), (.001, .172)], 36), myths.rock("AF996F", "EEDDB4", None, 7.0, 2.0), c)
    p.add(vm.moved(vm.torus(.372, .017, 40, 6), scl(1, .6, 1)), RING, c @ tr(0, .176, 0))
    for i in range(8):
        # Eight cuts, like the rays a child would scratch.
        p.add(k.shard([(-.016, 0, .10), (.016, 0, .10), (0, 0, .30 if i % 2 else .335), (0, .008, .12)], .001), RING, c @ rot(y=45 * i) @ tr(0, .172, 0), flat=True)
    p.add(vm.moved(vm.torus(.078, .010, 20, 5), scl(1, .6, 1)), RING, c @ tr(0, .174, 0))
    # Tufts of thyme in the joints.
    for x, z in ((-.70, .12), (.71, -.12), (-.30, .60), (.20, -.61), (-.71, -.22), (.33, .61)):
        for j in range(5):
            isle.plain(p, myths.leaf(rnd.uniform(.05, .08), .012, .3), rnd.choice(OLIVE), tr(x, .155, z) @ rot(y=72 * j + rnd.uniform(-20, 20)) @ rot(x=-rnd.uniform(35, 65)))
    jet_mouths(p, "6A5D4C", False)
    for i, x in enumerate((-.52, -.32, .32, .52)):
        # Four little lamps of clay in front.
        m = tr(x, .044, .672)
        p.add(vm.lathe([(.030, -.024), (.050, -.006), (.046, .014), (.020, .020)], 10), CLAY, m @ tr(0, 0, .012))
        p.add(vm.ellipsoid(.018, .018, .028, 8, 5), CLAY_DK, m @ tr(0, .004, .056))
        p.add(vm.ellipsoid(.017, .026, .017, 8, 6), "var:_lamps[%d]" % i, m @ tr(0, .030, .062))
    for x in (-.17, 0, .17):
        p.add(k.bar(.12, .018, .02), TRENCH, tr(x, -.082, .60))


def temple_floor(s, form):
    """Forms 2 and 3: marble steps, a metal rim and the sun laid in stone."""
    p = s.on("_deck")
    metal, dark = (BRONZE, BRONZE_DK) if form == 2 else (GOLD, GOLD_DK)
    p.add(mar.rect(W - .22, D - .22, [-.135, -.120, -.070], [.03, 0, 0]), WHITE)
    p.add(mar.rect(W - .09, D - .09, [-.074, -.066, -.004, .002], [.008, 0, 0, .006]), WHITE)
    p.add(mar.rect(W - .02, D - .02, [-.004, .004, .118, .130], [.010, 0, 0, .012]), WHITE)
    p.add(mar.rect(W + .014, D + .014, [.024, .056]), "team")
    for y0, y1 in ((.012, .024), (.056, .068)):
        p.add(mar.rect(W + .010, D + .010, [y0, y1]), metal + "m")
    p.add(mar.rect(W - .06, D - .06, [.126, .150, .160], [0, 0, .010]), mar.marble("F7F2E8", "D5CEC6", "A8AAB8", 4.0, 3.0))
    # Small blocks under the lip, as every temple has.
    for side in range(4):
        long, off = (W, D / 2) if side % 2 == 0 else (D, W / 2)
        n = 15 if side % 2 == 0 else 13
        p.add(vm.merge(*[vm.moved(k.bar(.048, .034, .022), rot(y=90 * side) @ tr((i / (n - 1) - .5) * (long - .16), -.034, off - .038)) for i in range(n)]), metal + "mn" if form == 3 else "E2DBD0n", flat=True)
    c = tr(0, 0, .05)
    # The sun: rings and rays of cut stone (form 2), or of gold (form 3).
    if form == 2:
        p.add(vm.lathe([(.470, .150), (.470, .170), (.462, .174), (.001, .174)], 40), "2F6E78", c, flat=True)
        p.add(vm.lathe([(.433, .172), (.433, .180), (.463, .180), (.463, .170)], 40, cap0=False, cap1=False), BRONZE + "m", c, flat=True)
        for i in range(16):
            tall = i % 2 == 0
            ray = [(-.042, .150), (.042, .150), (0, .345 if tall else .285)]
            p.add(vm.slab(ray, .010, .002, 1), "E6A93C" if tall else "C9613A", c @ rot(y=22.5 * i) @ tr(0, .175, 0) @ rot(x=90), flat=True)
        p.add(vm.lathe([(.150, .172), (.150, .183), (.001, .183)], 24), "F1C25A", c, flat=True)
        rnd, bits = random.Random(2), {}
        for i in range(54):
            # Loose tiles in the blue between the rays.
            a, r = 360 / 54 * i, .405 + .012 * (i % 2)
            bits.setdefault(("3F8F96", "245A66", "E9DFC8")[i % 3], []).append(vm.moved(k.bar(.030, .008, .026), rot(y=a) @ tr(0, .176, r)))
        for col, b in bits.items():
            isle.plain(p, vm.merge(*b), col, c, ao=False)
    else:
        p.add(vm.lathe([(.462, .150), (.462, .172), (.452, .177), (.001, .177)], 44), mar.marble("FFF9EC", "E9DFCF", "D8B878", 4.0, 9.0), c)
        for i in range(24):
            ln = (.350, .270, .310, .270)[i % 4]
            p.add(vm.slab([(-.024, .118), (.024, .118), (0, ln)], .010, .003, 1), (GOLD if i % 2 == 0 else GOLD_DK) + "mn", c @ rot(y=15 * i) @ tr(0, .178, 0) @ rot(x=90), flat=True)
        p.add(vm.lathe([(.118, .174), (.118, .186), (.100, .192), (.001, .192)], 24), GOLD + "m", c, flat=True)
        p.add(vm.lathe([(.424, .174), (.424, .184), (.446, .184), (.446, .172)], 44, cap0=False, cap1=False), GOLD + "m", c, flat=True)
    p.add(vm.moved(vm.torus(.372, .015, 44, 6), scl(1, .7, 1)), RING, c @ tr(0, .180, 0))
    p.add(vm.moved(vm.torus(.088, .009, 24, 5), scl(1, .7, 1)), RING, c @ tr(0, .184 if form == 2 else .194, 0))
    jet_mouths(p, dark, True)
    for i, x in enumerate((-.52, -.32, .32, .52)):
        m = tr(x, .092, .660) @ rot(x=90)
        p.add(vm.lathe([(.052, 0), (.054, .012), (.040, .018), (.036, .012)], 16), metal + "m", m)
        if form == 3:
            for q in range(8):
                p.add(vm.slab([(-.010, .046), (.010, .046), (0, .072)], .008, .001, 1), GOLD + "mn", m @ rot(y=45 * q) @ tr(0, .006, 0) @ rot(x=90), flat=True)
        p.add(vm.ellipsoid(.034, .016, .034, 12, 6), "var:_lamps[%d]" % i, m @ tr(0, .014, 0))
    for x in (-.24, -.08, .08, .24):
        # Lit slots under the front step.
        p.add(k.bar(.11, .024, .012), TRENCH, tr(x, -.100, D / 2 - .108))
    if form == 3:
        thrones(s)


def thrones(s):
    """Twelve chairs for twelve gods, each a little different at the top."""
    p = s.on("_deck")
    seats = [86 + 22.2 * i for i in range(6)] + [257 + 24.4 * i for i in range(6)]
    for i, a in enumerate(seats):
        m = tr(0, .160, .05) @ rot(y=a) @ tr(0, 0, .528)
        p.add(k.block(.094, .046, .072, .008), WHITE, m @ tr(0, .023, 0), flat=True)
        h = (.135, .115, .125)[i % 3]
        back = [(-.046, 0), (.046, 0), (.046, h * .72), (.030, h * .88), (0, h), (-.030, h * .88), (-.046, h * .72)]
        p.add(vm.slab(back, .018, .004, 1), GOLD + "m", m @ tr(0, .020, .040) @ rot(x=6), flat=True)
        p.add(k.bar(.056, h * .58, .010), RING, m @ tr(0, .020 + h * .46, .028) @ rot(x=6))
        for q in (-1, 1):
            p.add(k.bar(.014, .030, .066), GOLD_DK + "mn", m @ tr(.044 * q, .060, 0), flat=True)
        top = m @ tr(0, .026 + h, .052)
        if i % 3 == 0:
            isle.plain(p, vm.ellipsoid(.014, .014, .014, 7, 5), GOLD, top, metal=True)
        elif i % 3 == 1:
            isle.plain(p, vm.moved(vm.torus(.014, .004, 10, 4), rot(x=90)), GOLD, top, metal=True)
        else:
            isle.plain(p, vm.merge(*[vm.moved(k.bar(.007, .026, .007), tr(q * .012, 0, 0) @ rot(z=-22 * q)) for q in (-1, 0, 1)]), GOLD, top, metal=True)


# ------------------------------------------------------------------ legs

def legs(s, form):
    rnd = random.Random(5)
    metal, dark = (BRONZE, BRONZE_DK) if form == 2 else (GOLD, GOLD_DK)
    for i, (x, z) in enumerate(SPOTS):
        p, q = s.on("_legs[%d]" % i), s.on("_rods[%d]" % i)
        if form == 1:
            t = lambda: rot(rnd.uniform(-3, 3), rnd.uniform(-14, 14), rnd.uniform(-3, 3))
            p.add(k.block(.270, .150, .255, .030), STONE, tr(0, -.095, 0) @ t(), flat=True)
            p.add(k.block(.240, .125, .235, .028), STONE, tr(0, -.232, 0) @ t(), flat=True)
            p.add(vm.band(-.316, -.292, .100, .100, 5.0, .020, 20), "team")
            q.add(k.block(.205, .150, .200, .026), DEEP, tr(0, -.055, 0) @ t(), flat=True)
            q.add(k.block(.225, .080, .220, .024), STONE, tr(0, -.165, 0) @ t(), flat=True)
            q.add(k.block(.310, .075, .310, .024, (.90, .90)), STONE, tr(0, -.242, 0) @ rot(y=rnd.uniform(-5, 5)), flat=True)
            for j in range(4):
                isle.plain(q, myths.leaf(.075, .014, .3), OLIVE[j % 2], tr(.10, -.205, .10) @ rot(y=90 * j + 20) @ rot(x=-62))
            continue
        p.add(k.block(.250, .050, .250, .010), WHITE, tr(0, -.085, 0), flat=True)
        p.add(vm.lathe([(.108, -.150), (.128, -.138), (.128, -.112), (.112, -.106)], 20), metal + "m")
        isle.plain(p, mar.fluted(.108, .104, .160, 12, .14, 1), WHITE, tr(0, -.306, 0), bright=True, ink=True, ao=False)
        p.add(vm.band(-.330, -.300, .114, .114, 2, .024, 22), "team")
        isle.plain(q, mar.fluted(.094, .090, .220, 12, .14, 1), WHITE, tr(0, -.180, 0), bright=True, ink=True, ao=False)
        q.add(vm.lathe([(.118, -.200), (.124, -.186), (.112, -.172), (.096, -.166)], 20), metal + "m")
        q.add(vm.lathe([(.132, -.232), (.138, -.216), (.118, -.200)], 20), WHITE)
        q.add(k.block(.300, .050, .300, .010), WHITE, tr(0, -.255, 0), flat=True)
        if form == 3:
            q.add(mar.rect(.312, .312, [-.262, -.246], None, 14.0, 20), GOLD + "m")
            # Four gold leaves hold each drum.
            for j in range(4):
                p.add(myths.leaf(.115, .034, -.10, .012), GOLD + "m", rot(y=90 * j) @ tr(0, -.290, .104))


# ------------------------------------------------------------------ what stands on it

def columns(s, form):
    for i in range(4):
        p = s.on("_columns[%d]" % i)
        if form == 1:
            # Old standing stones, one of them broken.
            h = (.235, .300, .335, .150)[i]
            lean = ((-3, 10, 4), (4, -20, -3), (3, 30, 5), (-5, 0, -6))[i]
            pts = [(x * w, y, z * w * .8) for y, w in ((-.012, .054), (h * .55, .050), (h * .93, .038), (h, .018)) for x in (-1, 1) for z in (-1, 1)]
            p.add(k.shard(pts, .010), STONE, rot(*lean), flat=True)
            if i in (0, 2):
                stem, lv = mar.laurel([(.030, .0, .035), (.055, h * .35, .020), (.010, h * .70, .050), (-.030, h * .92, .035)], 6, .060, .013, (0, .2, 1), 40, i)
                isle.plain(p, stem, "5B4630")
                isle.plain(p, lv, OLIVE[1])
        elif form == 2:
            mar.column(p, tr(), .036, .470, WHITE, None, BRONZE)
            p.add(vm.lathe([(.052, 0), (.056, .016), (.030, .030), (.036, .040), (.020, .066), (.001, .070)], 12), BRONZE + "m", tr(0, .470, 0))
        else:
            up = tr(0, .08, 0)
            mar.column(p, up, .037, .450, mar.marble("FFFBF0", "E6DCCB", "D8B878", 5.0, i), GOLD, GOLD)
            p.add(vm.moved(vm.torus(.041, .006, 14, 5), tr(0, .255, 0)), GOLD + "mn", up)
            # It hangs over a small lit disc, and carries a gold flame-shaped finial.
            p.add(vm.lathe([(.040, -.008), (.028, -.022), (.001, -.040)], 12), RING, up)
            p.add(vm.lathe([(.050, 0), (.054, .014), (.026, .026), (.036, .050), (.026, .078), (.001, .115)], 10), GOLD + "m", up @ tr(0, .450, 0))
    if form == 3:
        d = s.on("_deck")
        for x, z in ((a * .70, b * .60) for a in (-1, 1) for b in (-1, 1)):
            d.add(vm.lathe([(.058, .155), (.058, .168), (.048, .172), (.001, .172)], 14), GOLD + "m", tr(x, 0, z))
            d.add(vm.lathe([(.038, .170), (.036, .176), (.001, .177)], 12), RING, tr(x, 0, z))


def tower(s, form):
    """The post with its lamp, and the arm with the slab on ropes."""
    p = s.on("_deck")
    o = tr(-.58, .16, -.48)
    bowl = s.on("_bowl")
    if form == 1:
        # An olive trunk, set in a heap of stones.
        rnd = random.Random(3)
        for i in range(6):
            a = 60 * i
            p.add(myths.crag(20 + i, (.050, .045, .050)), STONE, o @ rot(y=a) @ tr(0, .018, .085), flat=True)
        line = isle.smooth([(0, -.01, 0), (.022, .26, .012), (-.018, .52, -.010), (.008, .74, .006), (.004, .905, 0)], 4)
        p.add(vm.tube(line, .05, 9, [lerp(.058, .034, i / (len(line) - 1)) * (1.10 if i % 3 == 0 else .95) for i in range(len(line))]), WOOD, o)
        for y, a, r in ((.90, 0, .030),):
            for q in range(3):
                p.add(vm.tube([(0, y - .07, 0), rot(y=120 * q) @ Vector((0, y - .02, .055)), rot(y=120 * q) @ Vector((0, y + .045, .075))], .014, 6, [.024, .016, .010]), WOOD, o)
        stem, lv = mar.laurel([(.02, .38, .03), (-.08, .50, .07), (-.10, .64, .10)], 6, .085, .017, (0, .4, 1), 40, 2)
        isle.plain(p, stem, "5B4630", o)
        isle.plain(p, lv, OLIVE[1], o)
        # A woven band of light and a rag of cloth, for the team.
        p.add(vm.band(.300, .335, .062, .062, 2, .022, 14, .016, .008), "team", o)
        # The lamp: a clay dish with a spout.
        bowl.add(vm.lathe([(.040, -.030), (.052, -.026), (.050, -.012), (.110, .020), (.128, .052), (.118, .060), (.085, .046), (.001, .044)], 16), CLAY)
        bowl.add(vm.tube([(0, .030, .090), (0, .042, .145), (0, .058, .178)], .034, 8, [.045, .034, .022]), CLAY)
        bowl.add(vm.tube([(0, .030, -.100), (0, .075, -.150), (0, .035, -.155), (0, .000, -.085)], .012, 6), CLAY_DK)
        bowl.add(vm.lathe([(.090, .046), (.001, .052)], 14), "4A2412n")
        bowl.add(vm.ellipsoid(.020, .036, .020, 8, 6), BEACON, tr(0, .082, .172))
        arm_paint, rope = WOOD, "D9C69A"
    else:
        metal, dark = (BRONZE, BRONZE_DK) if form == 2 else (GOLD, GOLD_DK)
        p.add(k.block(.200, .060, .200, .010), WHITE, o @ tr(0, .028, 0), flat=True)
        p.add(vm.lathe([(.092, .055), (.096, .072), (.080, .090), (.068, .096)], 18), metal + "m", o)
        isle.plain(p, mar.fluted(.066, .056, .640, 11, .13, 2), WHITE, o @ tr(0, .095, 0), bright=True, ink=True, ao=False)
        p.add(vm.band(.400, .440, .072, .072, 2, .024, 18), "team", o)
        for y in (.392, .448):
            p.add(vm.moved(vm.torus(.066, .007, 18, 5), tr(0, y, 0)), metal + "m", o)
        p.add(vm.lathe([(.058, .730), (.074, .742), (.062, .758), (.090, .800), (.094, .812)], 18), metal + "m", o)
        # The drum the arm turns on, and the table over it.
        p.add(vm.cylinder(.070, .070, .090, 18, .008), dark + "m", o @ tr(0, .815, 0))
        p.add(k.block(.190, .032, .190, .008), WHITE, o @ tr(0, .915, 0), flat=True)
        cup = [(.034, -.026), (.050, -.022), (.030, -.004), (.060, .012), (.118, .040), (.142, .076), (.136, .084), (.112, .066), (.001, .060)] if form == 2 else [(.040, -.026), (.056, -.022), (.034, -.006), (.074, .006), (.108, .030), (.118, .054), (.110, .058), (.090, .046), (.001, .042)]
        bowl.add(vm.lathe(cup, 20), metal + "m")
        n, r, y = (9, .072, .074) if form == 2 else (7, .055, .054)
        for i in range(n):
            a = 2 * math.pi * i / n
            isle.plain(bowl, myths.crag(40 + i, (.024, .018, .024)), "3A221A", tr(math.sin(a) * r, y - .006, math.cos(a) * r), True)
        bowl.add(vm.lathe([(r * 1.35, y - .010), (r * .9, y + .008), (.001, y + .018)], 14), BEACON)
        if form == 2:
            for q in range(4):
                bowl.add(vm.moved(vm.torus(.024, .006, 12, 5), rot(x=90)), BRONZE_DK + "m", rot(y=90 * q + 45) @ tr(0, .030, .134))
        arm_paint, rope = metal + "m", dark + "m"
    # The arm.
    a = s.on("_tower_arm")
    if form == 1:
        a.add(vm.tube(isle.smooth([(-.060, -.020, -.070), (0, 0, .06), (.014, .022, .30), (0, .004, .620)], 4), .03, 8, [lerp(.036, .020, i / 12) for i in range(13)]), WOOD)
        a.add(vm.tube([(.012, .020, .30), (.060, .060, .37)], .010, 5, [.012, .004]), WOOD)
        for z in (.02, .575):
            for dz in (0, .014, .028):
                a.add(vm.moved(vm.torus(.030, .008, 10, 4), rot(x=90)), rope, tr(0, .004, z + dz))
    else:
        a.add(vm.cylinder(.030, .030, .080, 12, .005), dark + "m", tr(-.020, -.040, -.020))
        a.add(vm.tube([(-.030, 0, -.030), (0, 0, .10), (0, .004, .36), (0, 0, .610)], .02, 8, [.026, .024, .020, .017]), arm_paint)
        # A long leaf scroll braces it from above.
        a.add(vm.tube(isle.smooth([(0, .012, .02), (0, .085, .10), (0, .080, .24), (0, .030, .36), (0, .012, .44)], 4), .012, 6), arm_paint)
        a.add(vm.moved(myths.scroll(.045, 1.3, .34, 16), rot(y=90)), arm_paint, tr(0, .050, .130))
        for z in (.10, .36, .575):
            a.add(vm.moved(vm.torus(.026, .008, 12, 5), rot(x=90)), dark + "m", tr(0, .002, z))
        a.add(vm.ellipsoid(.030, .030, .030, 10, 7), arm_paint, tr(0, 0, .628))
    d = s.on("_pad")
    d.add(vm.tube([(0, .030, 0), (0, -.190, 0)], .006, 5), rope)
    for q in range(4):
        d.add(vm.tube([(0, -.185, 0), rot(y=90 * q + 45) @ Vector((0, -.292, .100))], .005, 4), rope)
    if form == 1:
        d.add(k.block(.215, .042, .200, .012), STONE, tr(0, -.312, 0) @ rot(y=8), flat=True)
        d.add(vm.moved(vm.torus(.066, .009, 20, 5), scl(1, .7, 1)), RING, tr(0, -.291, 0))
        d.add(vm.cylinder(.030, .030, .006, 10), "team", tr(0, -.294, 0))
    else:
        d.add(vm.ellipsoid(.018, .018, .018, 8, 6), arm_paint, tr(0, -.186, 0))
        d.add(vm.lathe([(.001, -.336), (.070, -.330), (.112, -.312), (.126, -.296), (.120, -.290), (.090, -.298), (.001, -.302)], 24), arm_paint)
        d.add(vm.moved(vm.torus(.084, .009, 24, 5), scl(1, .7, 1)), RING, tr(0, -.294, 0))
        d.add(vm.cylinder(.044, .044, .006, 12), "team", tr(0, -.302, 0))
    if form == 3:
        # The sun, over everything.
        u = s.on("_sun")
        face = rot(x=90)
        u.add(vm.moved(vm.lathe([(.001, -.020), (.090, -.016), (.104, 0), (.090, .016), (.001, .020)], 26), face), GOLD + "m")
        for q in (-1, 1):
            u.add(vm.moved(vm.torus(.070, .007, 24, 5), face), RING, tr(0, 0, .018 * q))
            u.add(vm.ellipsoid(.034, .034, .010, 12, 6), RING, tr(0, 0, .019 * q))
        for i in range(16):
            ln = .178 if i % 2 == 0 else .142
            ray = [(-.017, .096), (.017, .096), (.003 if i % 2 == 0 else .010, ln)]
            u.add(vm.slab(ray, .014, .003, 1), (GOLD if i % 2 == 0 else GOLD_DK) + "m", rot(z=22.5 * i), flat=True)
        u.add(vm.cylinder(.010, .010, .070, 8), GOLD_DK + "m", tr(0, -.215, 0))


def shrine(s, form):
    """The cab: a hut of field stones, then a temple with doors that open."""
    h = s.on("head")
    w, d, tall = .216, .205, .205
    metal, dark = (BRONZE, BRONZE_DK) if form == 2 else (GOLD, GOLD_DK)
    wall = STONE if form == 1 else WHITE
    h.add(k.block(w + .040, .030, d + .040, .006), wall, tr(0, .005, 0), flat=True)
    # Walls round a lit room: sides, back, a lintel over the doors.
    for q in (-1, 1):
        h.add(k.block(.034, tall, d, .008), wall, tr(q * (w / 2 - .017), .015 + tall / 2, 0), flat=True)
        h.add(k.block(.042, tall, .034, .008), wall, tr(q * (w / 2 - .024), .015 + tall / 2, d / 2 - .010), flat=True)
    h.add(k.block(w, tall, .034, .008), wall, tr(0, .015 + tall / 2, -d / 2 + .017), flat=True)
    h.add(k.block(w, .044, .036, .008), wall, tr(0, tall - .008, d / 2 - .010), flat=True)
    h.add(k.bar(w - .06, tall - .040, .012), "core", tr(0, .015 + tall / 2, -d / 2 + .042))
    h.add(k.bar(w - .06, .010, d - .05), "3A2A1En", tr(0, .024, 0))
    for q in (-1, 1):
        # A slit window in each side.
        h.add(k.bar(.012, .084, .040), "core", tr(q * (w / 2 + .001), .125, 0))
    h.add(k.block(.110, .032, .012, .003), "team", tr(0, .150, -d / 2 - .004), flat=True)
    for name, q in (("_temple_l", 1), ("_temple_r", -1)):
        t = s.on(name)
        if form == 1:
            for j in range(3):
                t.add(k.block(.019, .148, .014, .003), WOOD, tr(q * (.010 + .0205 * j), .076, 0), flat=True)
            t.add(k.bar(.060, .014, .010), "4A3422n", tr(q * .031, .110, .009))
            t.add(k.bar(.060, .014, .010), "4A3422n", tr(q * .031, .040, .009))
        else:
            t.add(k.block(.060, .152, .014, .004), metal + "m", tr(q * .031, .078, 0), flat=True)
            for y in (.045, .108):
                t.add(k.block(.040, .046, .008, .003), dark + "mn", tr(q * .031, y, .009), flat=True)
            isle.plain(t, vm.ellipsoid(.007, .007, .007, 6, 4), GOLD, tr(q * .053, .078, .013), metal=True)
    top = .015 + tall
    if form == 1:
        # A big flat stone for a roof, turf on it, and a smaller one on top.
        h.add(k.block(w + .085, .046, d + .085, .016), STONE, tr(0, top + .022, 0) @ rot(1, 4, -2), flat=True)
        h.add(k.block(w * .72, .038, d * .74, .016), DEEP, tr(-.010, top + .062, -.006) @ rot(-2, -9, 2), flat=True)
        h.add(myths.crag(77, (.050, .034, .044)), STONE, tr(.012, top + .098, .004), flat=True)
        rnd = random.Random(9)
        for j in range(12):
            a = rnd.uniform(0, 360)
            isle.plain(h, myths.leaf(.052, .010, .4), OLIVE[j % 2], tr(math.sin(math.radians(a)) * .105, top + .042, math.cos(math.radians(a)) * .098) @ rot(y=a) @ rot(x=-50))
    else:
        for x in (-w / 2 - .004, w / 2 + .004):
            mar.column(h, tr(x, .016, d / 2 + .022), .013, tall + .002, WHITE, metal if form == 3 else None, metal, 6)
        h.add(k.block(w + .050, .030, d + .070, .006), WHITE, tr(0, top + .012, .008), flat=True)
        roof, ends = mar.gable(w + .036, d + .070, .082, .014, .020)
        m = tr(0, top + .026, .008)
        h.add(ends, WHITE, m, flat=True)
        h.add(roof, (metal + "m") if form == 3 else "B8573A", m, flat=True)
        if form == 2:
            # Rows of roof tiles.
            a = w / 2 + .032
            ang = math.degrees(math.atan2(.082, a))
            for q in (-1, 1):
                for j in range(5):
                    isle.plain(h, vm.moved(vm.cylinder(.009, .009, math.hypot(a, .082), 6), rot(z=90 - q * 0)), "D9764E", m @ tr(q * a, .012, -.110 + .055 * j) @ rot(z=-q * ang) @ (rot(z=0) if q > 0 else rot(z=180)) , ao=False)
        for q in (-1, 1):
            h.add(vm.moved(vm.cylinder(.030, .030, .008, 14), rot(x=90)), metal + "m", m @ tr(0, .034, q * (d + .070) / 2 - (.008 if q > 0 else -.0)))
        for x, y in ((0, .110), (-w / 2 - .020, .030), (w / 2 + .020, .030)):
            h.add(vm.lathe([(.016, 0), (.020, .008), (.010, .016), (.014, .026), (.001, .048)], 8), metal + "m", m @ tr(x, y - .014, d / 2 + .030))


def jars(s, form):
    p = s.on("_deck")
    for x, z, h, turn, tilt in ((.545, -.440, .400, 20, 0), (.300, -.480, .315, -35, 0)):
        m = tr(x, .158, z) @ rot(y=turn)
        if form == 1:
            clay = lambda co: isle.mix("9A5230", "D98A58", isle.cloud(co, 11, 4))
            p.add(mar.amphora(h), clay, m)
            p.add(mar.handles(h, .032), CLAY_DK, m)
            isle.plain(p, mar.bands(h, ((.60, .64),), .003), "6E3620", m)
            p.add(vm.lathe([(h * .13, h * .985), (h * .10, h * 1.03), (.001, h * 1.04)], 12), "E2D3B0", m)
        elif form == 2:
            p.add(mar.amphora(h), "D9764A", m)
            p.add(mar.handles(h, .030), "241A18", m)
            isle.plain(p, mar.bands(h, ((.055, .20), (.34, .37), (.64, .685), (.72, .855)), .003), "241A18", m)
            isle.plain(p, mar.bands(h, ((.39, .405), (.605, .62)), .003), "F6E7C8", m)
            for j in range(9):
                # A painted wreath round its belly.
                isle.plain(p, myths.leaf(h * .155, h * .042, .06, .004), "241A18", m @ rot(y=40 * j) @ tr(0, h * .43, h * .334) @ rot(z=24, x=0))
        else:
            p.add(mar.amphora(h), mar.marble("FFFBF0", "E6DCCB", "D8B878", 9.0, x), m)
            p.add(mar.handles(h, .034), GOLD + "m", m)
            p.add(mar.bands(h, ((.055, .19), (.70, .855)), .005), GOLD + "m", m)
            p.add(vm.lathe([(h * .175, h * .965), (h * .182, h * .985), (h * .165, h * 1.004), (h * .10, h * 1.03), (h * .03, h * 1.05), (h * .036, h * 1.09), (.001, h * 1.11)], 14), GOLD + "m", m)
            for j in range(10):
                isle.plain(p, myths.leaf(h * .15, h * .044, .06, .005), GOLD, m @ rot(y=36 * j) @ tr(0, h * .46, h * .334) @ rot(z=24), metal=True)


def branches(s, form):
    """Two sprays that meet in front: olive, bronze laurel, gold laurel."""
    p = s.on("_laurel")
    leaf, stem_c = {1: (OLIVE[1], "5B4630"), 2: (BRONZE, BRONZE_DK), 3: (GOLD, GOLD_DK)}[form]
    for q in (-1, 1):
        stem, lv = mar.laurel([(0, -.030, .014), (q * .085, -.052, .026), (q * .170, -.036, .024), (q * .235, .020, .008)], 8, .078, .020, (0, .10, 1), 32, q, .35)
        if form == 1:
            isle.plain(p, stem, stem_c)
            half = lambda co: isle.mix(OLIVE[0], "BFD082", isle.cloud(co, 30, 2))
            isle.plain(p, lv, half)
            for i in range(3):
                isle.plain(p, vm.ellipsoid(.013, .017, .013, 7, 5), "4A3A5C", tr(q * (.05 + .06 * i), -.040 - .012 * (i % 2), .036))
        else:
            p.add(stem, stem_c + "m")
            p.add(lv, leaf + "m")
    if form == 1:
        for dz in (-.012, 0, .012):
            p.add(vm.moved(vm.torus(.020, .006, 10, 4), rot(z=90)), "D9C69A", tr(dz, -.032, .014))
    else:
        p.add(gold.gem(.030, .026, 8), RING, tr(0, -.030, .036) @ rot(x=90), flat=True)
        p.add(vm.moved(vm.torus(.034, .008, 14, 5), rot(x=90)), stem_c + "m", tr(0, -.030, .030))


def build(b, form=1):
    s = Skin(b, __file__, form)
    s.body(keep=["none"])
    if form == 1:
        altar(s)
    else:
        temple_floor(s, form)
    legs(s, form)
    columns(s, form)
    tower(s, form)
    shrine(s, form)
    jars(s, form)
    branches(s, form)
    desert.slim(b, 24600)
