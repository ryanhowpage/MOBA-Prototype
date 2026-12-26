"""Cathedral (Flagship): Chorus, built up from one pipe to a whole church.

Form 1, Small Organ: a walnut house organ, with a keyboard, foot pedals, a
leather bellows that breathes under it and brass trumpets round the light.
Form 2, Stained Glass: a stone case under a pointed gable. Two wings of leaded
glass open beside it and panes of glass stand round the light.
Form 3, Cathedral: a floating west front with a rose window for a heart, a pair
of spired towers, a lit door, and the organ's pipes for its arcade.

Its own microphone light stays on top of all three.
"""

import math

import vm
from skinkit import Skin
from skins import _court as court
from skins import _loud as loud
from skins import _silk as silk
from skins._loud import blend, fade, put, ramp, rgb
from vm import Matrix, Vector, lerp, rot, tr
from voyagers import o6kit as k

WALNUT, HONEY, DARK = "6B3A1E", "B87434", "2E170C"
GOLD, PALE = "D9A132", "FFE7A6"
STONE, LIGHT, SHADE, SLATE = "CFC6B4", "F2EAD8", "8D8576", "2F4C8C"
LEATHER = "8A4326"
BLUE, SKY, VIOLET, AMBER, ROSE, TEAL = "2456E0", "5FB4FF", "7A3CE0", "FFB52E", "E8489A", "1FA6B8"
PANES = [BLUE, AMBER, VIOLET, SKY, ROSE, BLUE, TEAL, AMBER, VIOLET]
CAGE = list(range(117, 126))


def build(b, form=1):
    s = Skin(b, __file__, form)
    wood = form == 1
    top = {"4F8272": WALNUT if wood else STONE if form == 2 else SLATE, "E9EBDD": PALE, "303B3A": DARK if wood else SHADE}
    s.body(keep=list(range(114, 131)) + [1, 90], change=loud.Paints(top))
    (small, glass, church)[form - 1](b, s)
    court.slim(b, (.95, .85, .85)[form - 1], 60, ("team",))


def box(pen, w, h, d, color, at, bevel=.008, kind="+ink", turn=None, top=(1, 1)):
    put(pen, k.block(w, h, d, bevel, top), color, tr(*at) @ (turn or Matrix.Identity(4)), kind, True)


def grain(w):
    """Walnut: long streaks, lighter toward the top."""
    return blend(rgb(WALNUT), rgb(HONEY), .35 + .30 * math.sin(w[0] * 70 + math.sin(w[1] * 11) * 2) + .4 * w[1])


def ashlar(co):
    """Pale stone, a little darker low down."""
    return blend(rgb(SHADE), rgb(LIGHT), .55 + .9 * co[1] + .10 * math.sin(co[0] * 60) * math.sin(co[1] * 47))


def pipes(s, rows, base, low="D09A34", high="FFF0B8", glow=None, segs=9):
    """The five groups on their pivots: each a list of (x, z, length, r)."""
    for i, row in enumerate(rows):
        pen = s.on("_pipes[%d]" % i)
        for x, z, ln, r in row:
            loud.pipe(pen, tr(x, base, z), ln, r, low, high, segs, glow=glow)


def bellows(s, top, bottom, w, d, color, trim, folds=4):
    pen = s.on("_bellows")
    prof = []
    for i in range(folds * 2 + 1):
        t = i / (folds * 2)
        prof.append((lerp(1, .70, t) * (1.0 if i % 2 == 0 else .82), lerp(top, bottom, t)))
    n = 16
    g = []
    for j in range(n + 1):
        a = 2 * math.pi * j / n
        c, q = math.cos(a), math.sin(a)
        f = (abs(c) ** 6 + abs(q) ** 6) ** (-1 / 6)
        g.append([Vector((c * f * w * r, y, q * f * d * r)) for r, y in prof])
    skin, lining = k.shell(g, .008)
    put(pen, skin, lambda co: blend(rgb(DARK), rgb(color), min(1, math.hypot(co[0] / w, co[2] / d) * 1.25 - .15)), kind="+ink", flat=True)
    box(pen, w * 1.5, .030, d * 1.5, trim, (0, bottom - .010, 0), .006, "+ink")
    return pen


def pedals(s, y, z, wood, tip):
    for i in range(5):
        pen = s.on("_pedals[%d]" % i)
        box(pen, .046, .018, .150, wood, (0, y, z), .004)
        box(pen, .046, .022, .030, tip, (0, y + .006, z + .070), .004, "+metal")


def keyboard(pen, y, z, w):
    box(pen, w + .05, .030, .100, DARK, (0, y - .020, z), .006)
    n = 14
    for i in range(n):
        x = lerp(-w / 2, w / 2, (i + .5) / n)
        put(pen, k.bar(w / n * .86, .016, .080), "FFF8E8", tr(x, y + .002, z + .008), "", True)
        if i % 7 in (0, 1, 3, 4, 5):
            put(pen, k.bar(w / n * .5, .018, .046), "1A1210", tr(x + w / n * .5, y + .014, z - .008), "", True)


# ------------------------------------------------------------------ Small Organ

def small(b, s):
    pen = s.on("_mast")
    wood = lambda co: grain(co)
    # The case: a plinth, a chest, a crown that the pipes stand on.
    box(pen, .50, .055, .37, WALNUT, (0, .040, 0), .010)
    box(pen, .43, .50, .29, wood, (0, .310, -.015), .010)
    box(pen, .50, .050, .36, HONEY, (0, .575, -.005), .010)
    box(pen, .54, .022, .40, GOLD, (0, .605, -.005), .005, "+metal+ink")
    for q in (-1, 1):
        # Turned corner posts and a carved panel on each side.
        prof = [(.018, .07), (.028, .10), (.018, .13), (.024, .22), (.016, .32), (.026, .40), (.018, .44), (.028, .50), (.020, .55)]
        put(pen, vm.lathe(prof, 8), fade([DARK, HONEY, WALNUT, HONEY], .07, .55), tr(q * .215, 0, .140), "+ink")
        box(pen, .012, .34, .19, DARK, (q * .216, .32, -.02), .004)
        pen.add(vm.moved(k.block(.012, .26, .040, .004), tr(q * .224, .33, -.02)), "team", flat=True)
        box(pen, .010, .10, .10, HONEY, (q * .222, .12, -.02), .004)
    # The front: a pierced panel, stop knobs, keys on a shelf, sheet music.
    put(pen, vm.slab(loud.lancet(.085, .20, .5), .012, 0), "3A1020", tr(0, .085, .134), "+ink", True)
    for x in (-.12, .12):
        put(pen, vm.slab(loud.lancet(.034, .18, .5), .012, 0), "3A1020", tr(x, .085, .134), "+ink", True)
    for q in (-1, 1):
        box(pen, .030, .09, .13, WALNUT, (q * .195, .345, .185), .006)
        for i in range(3):
            put(pen, vm.lathe([(.006, 0), (.006, .020), (.015, .024), (.015, .032), (0, .036)], 8), "FFF8E8", tr(q * (.115 + .035 * (i % 2)), .455 + .034 * i, .130) @ rot(x=90), "")
    keyboard(pen, .372, .185, .34)
    page = [(-.065, 0), (.065, 0), (.065, .105), (-.065, .105)]
    for q in (-1, 1):
        m = tr(q * .041, .415, .150) @ rot(x=-16) @ rot(y=-q * 10) @ vm.scl(.62, 1, 1)
        put(pen, silk.badge(page, .006), "FFF6DE", m, "", True)
        for i in range(4):
            put(pen, k.bar(.10, .004, .002), "4A2A14", m @ tr(0, .022 + .021 * i, .006), "", True)
    pipes(s, [[(0, .02, .66, .046), (-.082, 0, .60, .038), (.082, 0, .60, .038), (-.045, -.085, .54, .036), (.045, -.085, .54, .036)],
              [(.025, .01, .50, .033), (.030, -.085, .42, .030)], [(-.025, .01, .50, .033), (-.030, -.085, .42, .030)],
              [(-.020, .02, .36, .026), (-.010, -.070, .30, .024)], [(.020, .02, .36, .026), (.010, -.070, .30, .024)]], .010)
    # A gold rail across the pipes, and the back of the case with its light.
    box(pen, .44, .026, .012, GOLD, (0, .80, .060), .004, "+metal+ink")
    for x in (-.17, 0, .17):
        put(pen, silk.badge([(0, -.045), (.030, 0), (0, .060), (-.030, 0)], .010), PALE, tr(x, .80, .070), "+metal", True)
    s.light("_mast", (0, .36, -.168), .26, high=.065)
    pen.add(vm.moved(vm.torus(.232, .014, 24, 5), tr(0, 1.005, 0) @ vm.scl(.30, 1, .30)), "team")
    p = bellows(s, .030, -.215, .205, .150, LEATHER, WALNUT)
    s.band("_bellows", (0, -.105, 0), .185, (1, .5, .75), thick=.016)
    pedals(s, -.085, .060, HONEY, GOLD)
    trumpets(s, .118, .34)
    # The wind hose at the side, and a brass candle on each arm.
    hose = s.on("_trunk")
    line = silk.smooth([(0, .10, .03), (-.10, .10, 0), (-.13, -.02, -.02), (-.05, -.07, 0), (.03, -.05, .03)], 5)
    put(hose, vm.tube(line, .030, 8, [.030 if i % 2 else .024 for i in range(len(line))]), LEATHER)
    for q, name in ((1, "_flags_l"), (-1, "_flags_r")):
        arm = s.on(name)
        put(arm, vm.tube(silk.smooth([(-q * .10, -.13, .03), (-q * .02, -.18, .05), (q * .035, -.13, .06), (q * .035, -.09, .06)], 4), .008, 5), GOLD, kind="+metal")
        put(arm, vm.lathe([(.006, -.10), (.030, -.085), (.030, -.078), (.014, -.076), (.014, 0), (0, .002)], 8), "FFF3D8", tr(q * .035, 0, .06), "+ink")
        arm.add(vm.moved(vm.ellipsoid(.011, .026, .011, 7, 5), tr(q * .035, .028, .06)), "glow:FFC04A")


def trumpets(s, bell, reach, low="B9791F", glow=None):
    """The three petals: a brass trumpet of the organ on each."""
    for i in range(3):
        pen = s.on("_petals[%d]" % i)
        loud.horn(pen, [(0, -.075, .085), (0, -.030, .14), (0, .06, .22), (0, .155, reach)], .014, bell, low, segs=14, per=3, flare=.62, glow=glow, inside="7A3A10")
        for a in (-1, 1):
            put(pen, vm.tube([(0, -.055, .115), (a * .045, -.035, .16), (a * .030, .055, .215)], .007, 5), GOLD, kind="+metal")


# ------------------------------------------------------------------ Stained Glass

def gable(pen, w, h, d, at, color, edge, kind="+ink"):
    put(pen, k.plate([(-w, 0), (w, 0), (0, h)], d, .006), color, tr(*at), kind, True)
    for q in (-1, 1):
        put(pen, k.sweep([(q * (w + .012), -.006, d * .3), (0, h + .012, d * .3)], (0, 0, 1), k.chamfered(d * 1.0, .020, .004)), edge, tr(*at), "+metal+ink", True)
        for i in range(1, 4):
            t = i / 4
            put(pen, vm.ellipsoid(.014, .018, .014, 6, 4), edge, tr(at[0] + q * w * (1 - t), at[1] + h * t + .022, at[2] + d * .4), "+metal")


def pinnacle(pen, at, r, h, color, tip, segs=4, spin=45, kind="+ink"):
    m = tr(*at) @ rot(y=spin)
    put(pen, vm.lathe([(r * 1.35, 0), (r * 1.35, .018), (r, .022), (0, h)], segs, True, False), color, m, kind, True)
    put(pen, vm.ellipsoid(.012, .020, .012, 6, 4), tip, m @ tr(0, h + .008, 0), "+metal")


def glass(b, s):
    pen = s.on("_mast")
    box(pen, .54, .060, .40, SHADE, (0, .035, 0), .012)
    box(pen, .40, .52, .28, ashlar, (0, .320, -.02), .010)
    box(pen, .50, .045, .36, LIGHT, (0, .590, -.01), .010)
    box(pen, .52, .018, .38, GOLD, (0, .618, -.01), .004, "+metal+ink")
    # Three lit lancets in front, a buttress at each corner.
    for i, (x, h) in enumerate(((-.115, .30), (0, .36), (.115, .30))):
        m = tr(x, .115, .124)
        put(pen, vm.slab(loud.lancet(.055, h + .02, .6), .024, 0), GOLD, m, "+metal+ink", True)
        loud.glass(pen, m @ tr(0, .008, .012), loud.lancet(.044, h, .6), [(0, .03), (-.02, .11), (.02, .11), (0, .18), (0, h * .85)], PANES[i * 2:] + PANES[:i * 2], both=False, thick=.006, gap=.004)
    for q in (-1, 1):
        for z in (.115, -.145):
            box(pen, .055, .46, .070, LIGHT, (q * .215, .295, z), .008)
            pinnacle(pen, (q * .225, .625, z), .030, .20, STONE, PALE)
        pen.add(vm.moved(k.block(.014, .30, .070, .004), tr(q * .206, .33, -.016)), "team", flat=True)
    keyboard(pen, .150, .185, .30)
    # Pipes behind the gable, a small rose in it.
    pipes(s, [[(0, -.03, .70, .046), (-.078, -.045, .64, .037), (.078, -.045, .64, .037)],
              [(.012, -.05, .54, .031), (.040, -.125, .46, .028)], [(-.012, -.05, .54, .031), (-.040, -.125, .46, .028)],
              [(-.045, -.03, .40, .025)], [(.045, -.03, .40, .025)]], .020, "AEB8CC", "FFFFFF")
    gable(pen, .19, .36, .035, (0, .700, .135), ashlar, GOLD)
    put(pen, k.bar(.34, .09, .03), STONE, tr(0, .665, .135), "+ink", True)
    rose(s, .098, -.085)
    s.light("_mast", (0, .36, -.176), .26, high=.065)
    for q, name in ((1, "_wing_l"), (-1, "_wing_r")):
        glass_wing(s.on(name), q)
    bellows(s, .020, -.215, .210, .155, "27407E", GOLD)
    s.band("_bellows", (0, -.105, 0), .190, (1, .5, .75), thick=.016)
    pedals(s, -.085, .070, SHADE, GOLD)
    # Round the light: three pointed panes that lean out like a flower.
    for i in range(3):
        p = s.on("_petals[%d]" % i)
        m = tr(0, -.070, .125) @ rot(x=42)
        shape = loud.lancet(.105, .36, .45)
        loud.glass(p, m, shape, [(0, .05), (-.06, .13), (.06, .13), (0, .19), (-.04, .27), (.04, .27)], PANES[i:] + PANES[:i], rim=(GOLD, .016, "+metal+ink"))
        put(p, vm.tube([(0, -.09, .09), (0, -.07, .13)], .014, 6), GOLD, kind="+metal")


def rose(s, r, y, petals=8, deep=.03):
    """The round window: a hub, a ring of petals, a ring of lights."""
    pen = s.on("_rose")
    m = tr(0, y, 0)
    seeds = [(0, 0)] + [(r * .42 * math.sin(2 * math.pi * i / petals), r * .42 * math.cos(2 * math.pi * i / petals)) for i in range(petals)]
    seeds += [(r * .80 * math.sin(2 * math.pi * (i + .5) / petals), r * .80 * math.cos(2 * math.pi * (i + .5) / petals)) for i in range(petals)]
    cols = lambda i, x, y_: AMBER if i == 0 else ([BLUE, VIOLET] if i <= petals else [ROSE, SKY])[i % 2]
    loud.glass(pen, m, loud.disc(r, 24), seeds, cols, gap=r * .035, thick=.014)
    put(pen, vm.torus(r + .010, .016, 28, 6), GOLD, m @ rot(x=90), "+metal+ink")
    put(pen, vm.torus(r * .22, .007, 12, 5), PALE, m @ tr(0, 0, .012) @ rot(x=90), "+metal")
    for i in range(petals):
        a = 360 / petals * (i + .5)
        put(pen, k.bar(.009, r * .74, .010), PALE, m @ rot(z=a) @ tr(0, r * .60, .012), "+metal", True)
    pen.add(vm.moved(vm.ellipsoid(r * .15, r * .15, .018, 10, 5), m @ tr(0, 0, .012)), "glow:FFD98A")


def glass_wing(pen, q, k_=1.0):
    """A wing of four lancets, tallest in the middle, on one gold frame."""
    turn = rot(y=q * 24)
    for i, (x, y, w, h, lean) in enumerate(((.065, -.10, .058, .74, -3), (.175, -.02, .058, .82, -10), (.275, .02, .052, .68, -20), (.355, .03, .044, .50, -32))):
        m = turn @ tr(q * x * k_, y * k_, -.012 * i) @ rot(z=q * lean) @ vm.scl(1, 1, 1)
        n = 4 if i < 3 else 3
        seeds = []
        for j in range(n):
            t = (j + .4) / n
            seeds += [(-w * .5, h * t), (w * .5, h * (t + .07))] if j < n - 1 else [(0, h * .86)]
        cols = lambda p, a, c, i=i: PANES[(p * 2 + i * 3) % len(PANES)]
        loud.glass(pen, m, loud.lancet(w, h, .72, 4), seeds, cols, gap=.0045, thick=.010, rim=(GOLD, .014, "+metal+ink"))
    arm = [turn @ Vector((q * x, y, -.02)) for x, y in ((0, 0), (.10, .03), (.22, .07), (.36, .10))]
    put(pen, vm.tube(arm, .016, 6), PALE, kind="+metal+ink")
    pen.add(vm.tube([turn @ Vector((q * x, y, -.050)) for x, y in ((.02, .34), (.12, .42), (.24, .44), (.33, .37))], .014, 5), "team")
    pen.add(vm.tube([turn @ Vector((q * x, y, .034)) for x, y in ((.30, .20), (.36, .28), (.40, .38))], .011, 5), "team")


# ------------------------------------------------------------------ Cathedral

def church(b, s):
    pen = s.on("_mast")
    # The rock of the hill it was lifted from, with a lit crypt.
    under = s.on("_bellows")
    put(under, vm.lathe([(.05, -.26), (.13, -.20), (.21, -.10), (.27, .0), (.30, .035)], 9, True, True), fade(["3A4468", "6E7896", STONE], -.26, .04), kind="+ink", flat=True)
    for a, r, y, ln in ((40, .17, -.10, .16), (150, .19, -.08, .14), (265, .17, -.11, .17), (330, .22, -.05, .10)):
        put(under, vm.lathe([(0, -ln), (.05, -.02), (.055, .02)], 5, False, True), "5A6486", tr(r * math.sin(math.radians(a)), y, r * math.cos(math.radians(a))), "+ink", True)
    for a in range(0, 360, 45):
        q = rot(y=a) @ tr(0, -.055, .245)
        under.add(vm.moved(vm.slab(loud.lancet(.022, .062, .5), .02, 0), q @ rot(x=26)), "glow:FFC04A", flat=True)
    # Steps, the nave, its slate roof.
    box(pen, .84, .034, .46, SHADE, (0, .050, .020), .008)
    box(pen, .78, .034, .40, STONE, (0, .084, .015), .008)
    box(pen, .30, .62, .26, ashlar, (0, .40, -.06), .008)
    put(pen, vm.moved(k.plate([(-.20, 0), (.20, 0), (0, .30)], .30, .006), tr(0, .70, -.06)), fade([SLATE, "5B82D8"], .70, 1.0), kind="+ink", flat=True)
    # West front.
    box(pen, .42, .64, .10, ashlar, (0, .42, .120), .008)
    gable(pen, .215, .24, .070, (0, 1.105, .125), ashlar, GOLD)
    put(pen, vm.moved(vm.torus(.200, .030, 28, 6), tr(0, .92, .125) @ rot(x=90)), ashlar)
    put(pen, k.bar(.40, .38, .05), STONE, tr(0, .92, .095), "+ink", True)
    rose(s, .185, 0, 10)
    portal(s, pen)
    # An arcade over the door: the organ's own pipes, in five bays.
    for q in (-1, 1):
        box(pen, .40, .018, .13, GOLD, (0, .605 if q < 0 else .700, .125), .004, "+metal+ink")
        tower(s, pen, q)
    pipes(s, [[(x, -.03, .72 - abs(x) * 1.2, .030) for x in (-.07, 0, .07)],
              [(0, -.12, .74, .028), (.055, -.12, .64, .026)], [(0, -.12, .74, .028), (-.055, -.12, .64, .026)],
              [(-.02, -.20, .52, .024)], [(.02, -.20, .52, .024)]], .30, "C98F2E", "FFF0B8", glow="FFE9A8")
    for i in range(7):
        x = lerp(-.165, .165, i / 6)
        put(pen, vm.slab(loud.lancet(.019, .072, .5), .02, 0), "FFD98A", tr(x, .617, .172), "+bright", True)
    s.light("_mast", (0, .42, -.196), .22, high=.075)
    for q, name in ((1, "_wing_l"), (-1, "_wing_r")):
        side_window(s.on(name), q)
    # The flying buttresses round the light carry a pinnacle each.
    for i in range(3):
        p = s.on("_petals[%d]" % i)
        pts = [Vector((0, .20 - .30 * t * t - .02, .085 + .21 * t)) for t in [j / 6 for j in range(7)]]
        put(p, k.sweep(pts, (1, 0, 0), k.chamfered(.036, .030, .006)), LIGHT, None, "+ink", True)
        box(p, .050, .20, .050, LIGHT, (0, -.13, .305), .006)
        pinnacle(p, (0, -.03, .305), .030, .22, SLATE, PALE)
        loud.glass(p, tr(0, -.215, .335) @ vm.scl(1, 1, 1), loud.lancet(.018, .15, .6), [(0, .04), (0, .11)], [AMBER, BLUE], both=False, thick=.006, gap=.003)
    crown = s.on("_crown")
    put(crown, vm.lathe([(.150, -.19), (.150, -.165), (.115, -.150), (.105, -.10)], 8, True, False), GOLD, kind="+metal+ink", flat=True)


def portal(s, pen):
    m = tr(0, .100, .170)
    for i, (w, h, z, c) in enumerate(((.155, .46, 0, LIGHT), (.132, .425, .012, GOLD), (.112, .40, .022, STONE))):
        o, n = loud.lancet(w, h, .55, 6), loud.lancet(w - .024, h - .032, .55, 6)
        line = [(x, y, 0) for x, y in o]
        put(pen, k.sweep(line[1:] + line[:1], (0, 0, 1), k.chamfered(.050 - .010 * i, .024, .005)), c, m @ tr(0, 0, z), "+metal+ink" if c == GOLD else "+ink", True)
    pen.add(vm.moved(vm.slab(loud.lancet(.098, .375, .55), .010, 0), m @ tr(0, 0, -.006)), "glow:FFC04A", flat=True)
    for q, name in ((1, "_door_l"), (-1, "_door_r")):
        d = s.on(name)
        half = [(0, -.172), (-q * .090, -.172), (-q * .090, .165), (-q * .060, .13), (-q * .025, .07), (0, .01)]
        if q > 0:
            half = half[::-1]
        # The leaf stands ajar, so the light inside shows down the middle.
        t = rot(y=-q * 26)
        put(d, k.plate(half, .020, .004), fade([WALNUT, HONEY], -.17, .16), t, "+ink", True)
        for y in (-.12, -.02):
            put(d, k.bar(.076, .012, .010), GOLD, t @ tr(-q * .042, y, .014), "+metal", True)


def tower(s, pen, q):
    x = q * .295
    box(pen, .175, .70, .22, ashlar, (x, .45, .060), .010)
    box(pen, .200, .028, .245, GOLD, (x, .815, .060), .006, "+metal+ink")
    box(pen, .150, .34, .19, ashlar, (x, .995, .060), .008)
    box(pen, .180, .028, .215, GOLD, (x, 1.175, .060), .006, "+metal+ink")
    # A tall window low, two belfry openings high, one on the outer side.
    m = tr(x, .20, .172)
    loud.glass(pen, m, loud.lancet(.048, .50, .72), [(0, .05), (-.02, .15), (.02, .22), (-.02, .30), (.02, .37), (0, .45)], PANES if q > 0 else PANES[::-1], both=False, thick=.008, gap=.0045, rim=(GOLD, .012, "+metal+ink"))
    for z, y0 in ((.158, .87),):
        for dx in (-.036, .036):
            pen.add(vm.moved(vm.slab(loud.lancet(.022, .22, .7), .012, 0), tr(x + dx, y0, z)), "glow:FFC04A", flat=True)
    side = tr(x + q * .080, .87, .06) @ rot(y=90 * q)
    pen.add(vm.moved(vm.slab(loud.lancet(.034, .22, .7), .012, 0), side), "glow:FFC04A", flat=True)
    # The team's light: a tall lancet on the outer side and the back.
    pen.add(vm.moved(vm.slab(loud.lancet(.042, .44, .75), .014, 0), tr(x + q * .090, .22, .06) @ rot(y=90 * q)), "team", flat=True)
    pen.add(vm.moved(vm.slab(loud.lancet(.036, .24, .7), .014, 0), tr(x, .87, -.040) @ rot(y=180)), "team", flat=True)
    pen.add(vm.moved(k.block(.150, .022, .012, .004), tr(x, .783, .176)), "team", flat=True)
    # Four pinnacles and an eight-sided spire.
    for u in (-1, 1):
        for w in (-1, 1):
            pinnacle(pen, (x + u * .072, 1.185, .060 + w * .088), .020, .15, LIGHT, PALE)
    put(pen, vm.lathe([(.088, 0), (.088, .020), (.074, .030), (0, .50)], 8, True, False), fade([SLATE, "3F66B8", "7FA6F0"], 0, .5), tr(x, 1.185, .06), "+ink", True)
    for y, r in ((.15, .060), (.29, .037)):
        put(pen, vm.torus(r, .007, 8, 4), GOLD, tr(x, 1.185 + y, .06), "+metal")
    pen.add(vm.moved(vm.ellipsoid(.020, .030, .020, 8, 5), tr(x, 1.71, .06)), "glow:FFD98A")


def side_window(pen, q):
    """What is left of the wings: aisle windows that swing out behind the towers."""
    turn = tr(q * .02, 0, -.10) @ rot(y=q * 40)
    for i, (x, y, w, h, lean) in enumerate(((.10, -.34, .060, .80, -4), (.215, -.30, .054, .64, -12), (.315, -.26, .046, .46, -22))):
        m = turn @ tr(q * x, y, -.012 * i) @ rot(z=q * lean)
        seeds = []
        for j in range(4):
            t = (j + .4) / 4
            seeds += [(-w * .5, h * t), (w * .5, h * (t + .07))] if j < 3 else [(0, h * .86)]
        cols = lambda p, a, c, i=i: PANES[(p * 2 + i * 3) % len(PANES)]
        loud.glass(pen, m, loud.lancet(w, h, .72, 4), seeds, cols, gap=.0045, thick=.010, rim=(PALE, .014, "+metal+ink"))
