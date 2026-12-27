"""Marching Band (Dock): Broadside.

A drum major: a white coat with plum facings and gold frogging, a tall white
shako with a plume on the sealed helmet, a cannon with a sousaphone's great
bell, and five cymbals on the rack across her back.
"""

import math

import vm
from skinkit import Skin
from skins import _loud as loud
from skins._court import blend, sheet
from skins._gunnery import SIDES, Put, each_shell, others, shell_x
from skins._spirit import repaint
from vm import Vector, lerp, rot, scl, smoothstep, tr
from voyagers import broadside as bs, o6kit as k

WHITE, PLUM, DEEP, GOLD, BRASS = "FBF6EA", "8C2F6E", "52194A", "EDB53Fm", "DDA035m"
FWD = rot(x=90)


def shako(s):
    put = Put(s, "head")
    tall = [(.092, .150, .158, 2.1), (.120, .152, .160, 2.1), (.330, .172, .178, 2.1), (.352, .176, .182, 2.1)]
    put(vm.loft(tall, 22, cap0=None, cap1=0), WHITE)
    put(vm.loft([(.350, .180, .186, 2.1), (.372, .180, .186, 2.1), (.380, .165, .170, 2.1)], 22, cap0=0, cap1=.2), GOLD)
    put(vm.loft([(.088, .156, .164, 2.1), (.128, .158, .166, 2.1)], 22, cap0=0, cap1=0), PLUM)
    put(vm.loft([(.130, .1575, .1655, 2.1), (.148, .1590, .1670, 2.1)], 22, cap0=0, cap1=0), "team")
    # A black peak over the visor, a gold cord across, and a sunburst badge.
    g = [[Vector((math.sin(a) * r, .096 - .034 * v ** 1.4 - .010 * abs(math.sin(a)), math.cos(a) * r * 1.05)) for v, r in ((0, .150), (.5, .188), (1, .218 - .055 * abs(math.sin(a)) ** 3))] for a in [math.radians(lerp(-72, 72, i / 12)) for i in range(13)]]
    put(sheet(g, .010), "2A1B30")
    for sag, r in ((.052, .0095), (.080, .0075)):
        cord = [Vector((math.sin(a) * .170, .285 - sag * math.cos(a * .5 * math.pi / 1.35) ** 2, math.cos(a) * .182)) for a in [lerp(-1.35, 1.35, i / 10) for i in range(11)]]
        put(vm.tube(cord, r, 5), GOLD)
    m = tr(0, .235, .172)
    for i in range(10):
        put(vm.slab([(-.010, .02), (.010, .02), (0, .066 if i % 2 == 0 else .050)], .010, .002, 1), GOLD, m @ rot(z=36 * i), flat_=True)
    put(vm.ellipsoid(.024, .024, .016, 10, 6), PLUM, m @ tr(0, 0, .008))
    # The plume, standing up and spilling over the front.
    for i in range(9):
        a = math.radians(40 * i)
        r = .022 if i < 8 else 0
        lean = Vector((math.sin(a) * .075, 0, math.cos(a) * .075))
        put(vm.tube(bs.smooth([Vector((math.sin(a) * r, .372, .10 + math.cos(a) * r)), Vector((math.sin(a) * r * 1.4, .405, .10 + math.cos(a) * r)) + lean * .25, Vector((0, .415, .105)) + lean * .9, Vector((0, .385, .110)) + lean * 1.5], 5), .020, 6, [.012, .021, .025, .023, .016, .005]), PLUM if i % 3 else "B8509A")


def coat(s):
    put, hips = Put(s, "torso"), Put(s, "hips")
    # A plum plastron with six bars of gold cord, a button at each end.
    ys = [.085, .20, .32, .44, .54, .60]
    half = [.052, .066, .088, .108, .118, .108]
    g = [[bs.COAT.on(lerp(-1, 1, i / 6) * w, y, .014)[0] for y, w in zip(ys, half)] for i in range(7)]
    put(sheet(g, .012), PLUM)
    for i in range(6):
        y = .555 - .088 * i
        w = .112 - .010 * i
        bar = [bs.COAT.on(w * u, y - .010 * (1 - u * u), .022)[0] for u in (-1, -.5, 0, .5, 1)]
        put(vm.tube(bar, .0088, 5), GOLD)
        for e in (-1, 1):
            put(vm.ellipsoid(.018, .018, .013, 8, 5), GOLD, k.place(*bs.COAT.on(e * w, y, .018)))
    for e in (-1, 1):
        put(vm.tube([bs.COAT.on(e * (w + .014), y, .010)[0] for y, w in zip(ys, half)], .0085, 5), "team")
    # Winged epaulettes and an aiguillette from her left shoulder.
    for side, _ in SIDES:
        base = tr(.235 * side, .640, 0) @ rot(z=-14 * side)
        put(vm.lathe([(.108, -.018), (.112, .004), (.072, .028), (0, .034)], 14, False, True), PLUM, base)
        put(vm.torus(.109, .011, 16, 5), GOLD, base @ tr(0, -.012, 0))
        for i in range(11):
            a = math.radians(lerp(-100, 100, i / 10))
            p = Vector((side * math.cos(a) * .106, -.018, math.sin(a) * .106))
            put(vm.tube([p, p + Vector((side * math.cos(a) * .014, -.070, math.sin(a) * .014))], .0125, 5), GOLD, base)
        put(vm.torus(.052, .012, 14, 5), "team", base @ tr(0, .026, 0))
    for d in (0, .045):
        loop = [Vector((.190, .610, .085)), Vector((.170 + d, .500 - d, .135 + d * .4)), Vector((.110 + d * .5, .430 - d * 1.6, .150 + d * .3)), Vector((.060, .520, .150))]
        put(vm.tube(bs.smooth(loop, 8), .0085, 5), GOLD)
    hips(k.plate([(-.050, -.036), (.050, -.036), (.050, .036), (-.050, .036)], .022, .005), GOLD, tr(0, .036, .150), flat_=True)
    for side, q in SIDES:  # stripes down the trousers
        leg = Put(s, "leg_" + q)
        leg(vm.tube([Vector((side * .084, y, .004)) for y in (-.06, -.22, -.40)], .011, 4), PLUM)


def sousaphone(s):
    pen, put = s.on("_gun"), Put(s, "_gun")
    # The bell: a wide throat over the last third of the barrel.
    loud.horn(pen, [(0, 0, .02), (0, 0, .30), (0, 0, .60), (0, 0, .852)], .066, .165, "B9791F", "FFDF86", 20, 3, .42, "4A2D10", "FFF0B8", "+metal+ink")
    prof = [(0, -.350), (.040, -.340), (.070, -.318), (.094, -.290), (.098, -.060), (.082, -.030), (.072, .040), (.070, .080)]
    put(vm.lathe(prof, 18, True, False), BRASS, FWD)
    for z, r in ((-.250, .099), (-.075, .101), (.060, .076), (.330, .092)):
        put(vm.moved(vm.torus(r, .012, 18, 4), FWD), "FFE6A0m", tr(0, 0, z))
    # Two rounds of pipe on the far side, and three valves.
    for r, x, c in ((.125, -.112, BRASS), (.092, -.128, "E9B44Cm")):
        put(vm.tube([Vector((x, -.020 + math.sin(a) * r, -.080 + math.cos(a) * r * 1.25)) for a in [2 * math.pi * i / 16 for i in range(17)]], .017, 6), c)
    for z in (-.120, -.070, -.020):
        put(vm.cylinder(.017, .017, .090, 9, .003), "F1D07Am", tr(-.052, .070, z) @ rot(z=24))
        put(vm.ellipsoid(.015, .008, .015, 8, 4), "FFF6E0", tr(-.093, .158, z))


def cymbals(s):
    put = Put(s, "_rack")
    put(k.block(.660, .044, .060, .010), PLUM, tr(0, -.105, .010), flat_=True)
    put(k.block(.670, .012, .068, .003), GOLD, tr(0, -.080, .010), flat_=True)
    put(k.block(.560, .016, .012, .003), "team", tr(0, -.108, -.026), flat_=True)
    put(k.block(.640, .030, .030, .006), DEEP, tr(0, .090, .034), flat_=True)
    for x in (-.300, .300):
        put(k.block(.034, .220, .034, .006), DEEP, tr(x, 0, .034), flat_=True)
    for i in range(5):
        put(k.block(.016, .050, .040, .004), GOLD, tr(shell_x(i), -.064, .012), flat_=True)

    def draw(p, m):
        # A pair of cymbals face to face, turned a little so both show.
        m = m @ tr(0, .015, 0) @ rot(y=24)
        for e in (-1, 1):
            plate = vm.lathe([(.090, 0), (.090, .004), (.052, .013), (.030, .016), (.024, .030), (.010, .038), (0, .039)], 18, False, True)
            p(plate, "F2C24Em", m @ tr(0, 0, e * .008) @ rot(x=90 * e))
            p(vm.torus(.066, .0035, 18, 3), "FFF0B8m", m @ tr(0, 0, e * .020) @ rot(x=90))
            p(vm.ellipsoid(.012, .012, .014, 7, 4), PLUM, m @ tr(0, 0, e * .050))
    each_shell(s, draw, .9)


def build(b):
    s = Skin(b, __file__)
    keep = (set(range(0, 4)) | set(range(6, 10)) | set(range(12, 37)) | {46, 47, 48, 49, 50, 51, 52, 53, 54, 55, 56, 93, 94, 95, 96, 100, 101, 102, 106, 107, 108, 109, 113, 114, 115,
            120, 121, 138, 139, 140, 141, 142, 143, 144, 147, 148, 150, 151, 152, 153, 154, 155, 156, 157, 158, 159, 160, 192, 193, 194, 195, 196, 197, 202, 203, 204, 205, 207})
    gold = {i: GOLD for i in (3, 9, 14, 16, 17, 18, 19, 20, 22, 25, 27, 28, 29, 30, 31, 33, 34, 35, 49, 50, 51, 95, 96, 108, 109, 138, 139, 141, 142, 143, 147, 150, 153, 154, 155, 158, 159, 160, 194, 202, 204)}
    s.body(drop=others(keep, 233), change=repaint({
        **gold, 0: WHITE, 6: WHITE, 1: "2A1B30", 7: "2A1B30", 2: "17101A", 8: "17101A", 12: WHITE, 23: WHITE, 13: PLUM, 24: PLUM, 15: PLUM, 26: PLUM, 21: WHITE, 32: WHITE,
        36: WHITE, 47: PLUM, 48: DEEP, 52: PLUM, 93: WHITE, 106: WHITE, 94: PLUM, 107: PLUM, (100, 102): WHITE, (113, 115): WHITE, 140: PLUM, 144: PLUM, 152: "2A1B30",
        156: PLUM, 157: PLUM, 192: WHITE, 197: "2A1B30", 203: PLUM, 205: PLUM, 207: "2A1B30"}))
    shako(s)
    coat(s)
    sousaphone(s)
    cymbals(s)
