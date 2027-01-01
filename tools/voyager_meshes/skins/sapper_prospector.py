"""Prospector (Orbit): Sapper on the Dust Line.

A floppy wide hat on a sealed brass helmet, a wire-bristle beard on the chin
plate, red-brown dungarees with braces, and a bedroll and a tin pan on the back.
The hammer is a big rock pick and the charges are old powder sticks in paper.
"""

import math
import random

import vm
from skinkit import Skin
from skins import _burning as f
from skins import _fire_rock as r
from skins import _myths as my
from skins import _powder as p
from vm import Vector, lerp, rot, smoothstep, tr
from voyagers import o6kit as k
from voyagers.sapper import BODY, HELM

SLIT, BLINK, FACE = "var:_glow_mat", "var:_blink_mat", "var:_hammer_head_mat"
SHIRT, DENIM, DARK, BRASS, FELT, HIDE = "D9C6A0", "8E4128", "4E2A1C", "C8963E", "8A6A44", "5E3C24"
STICK, WRAP, TIN = "C25A34", "EBDCB4", "B9BDBE"


def build(b):
    s = Skin(b, __file__)
    s.swap = lambda c: c
    table = {"hull": SHIRT, "trim": HIDE, "paint2": DENIM, "A9ACAF": BRASS + "m", "55585C": "6E675E" + "m", "F2C230": BRASS, "17161A": DARK, "6A4024": HIDE, "D9CDA8": WRAP, "C9B489": STICK, "4B2E1C": "8A5E34", "17191A": "2A1A12",
             "C9402C": STICK, "A63A22": WRAP, "4A4335": "A9854E", "2E2A24": "7A5A34", "denim": DENIM, "brass": BRASS + "m", "deep": "8E6428m"}
    swap = {1: "denim", 62: "denim", 76: "denim", 115: "brass", 116: "deep", 117: "deep", 90: "denim", 106: "denim"}
    kept = s.body(drop=[2, 3, *range(5, 8), *range(9, 25), 28, 35, 36, *range(40, 62), *range(63, 66), 68, *range(73, 76), *range(77, 80), 82, 88, 89, 104, 105, *range(96, 102), *range(119, 144), *range(152, 177), *range(190, 203)],
                  change=f.repaint(table, lambda q: swap.get(q["i"])))
    p.thin(kept, .75)
    head(s)
    dungarees(s)
    load(s)
    pick(s)


def head(s):
    pen = s.on("head")
    # The hat: a soft crown with a dent and a wide brim that flops at the sides.
    rings = []
    for q, y, wave in ((.150, .120, 0), (.215, .128, .35), (.285, .112, 1), (.292, .120, 1), (.215, .142, .35), (.158, .150, 0), (.150, .205, 0), (.138, .262, .10), (.100, .285, .14), (.030, .262, .05)):
        row = []
        for i in range(26):
            a = 2 * math.pi * i / 26
            flop = wave * (.030 * math.cos(2 * a) - .012 + .012 * math.sin(3 * a + 1))
            wide = 1 + wave * .06 * math.sin(2 * a + .6)
            row.append((math.sin(a) * q * wide, y + flop - (.018 * math.cos(a) if q < .14 else 0), math.cos(a) * q * wide * (1.04 if y < .2 else 1) - .008))
        rings.append(row)
    m = rot(z=-4, x=-5)
    felt = r.mottled("6E5234", "A07E52", 14.0)
    pen.add(my.skinned(rings), felt, m)
    pen.add(vm.band(.150, .182, .156, .158, 2, .008, 26, cz=-.008), DARK, m)
    pen.add(k.plate([(-.020, -.022), (.020, -.022), (.020, .022), (-.020, .022)], .010, .003), BRASS + "m", m @ tr(0, .168, .160), flat=True)
    # Round brass side plates.
    for q in (-1, 1):
        at, n = HELM.around(76 * q, .035, .004)
        pen.add(vm.moved(vm.lathe([(.050, 0), (.048, .020), (.030, .028), (.0, .030)], 14), rot(x=90)), BRASS + "m", k.place(at, n))
    # A beard of wire bristles screwed to the chin plate.
    rnd = random.Random(4)
    pen.add(k.sweep([HELM.around(a, -.070, .046)[0] for a in (-46, -30, -15, 0, 15, 30, 46)], (0, 1, 0), k.chamfered(.036, .018, .005)), "8E6428m", flat=True)
    wires = ([], [])
    for j, (y, out, long) in enumerate(((-.062, .052, .125), (-.082, .040, .175), (-.096, .026, .150))):
        for i in range(13):
            a = lerp(-50, 50, (i + .5 * (j % 2)) / 12.5)
            at, n = HELM.around(a, y, out)
            ln = long * (1 - .45 * (abs(a) / 52) ** 2) * rnd.uniform(.85, 1.12)
            d = Vector((n.x * .30 + rnd.uniform(-.10, .10), -1, n.z * lerp(.45, .10, j / 2) + rnd.uniform(-.06, .06))).normalized()
            wires[(i + j) % 2].append(vm.tube([at, at + d * ln * .5 + n * .012, at + d * ln], .0085, 4, [.0095, .008, .002]))
    pen.add(vm.merge(*wires[0]), "D8D2C4")
    pen.add(vm.merge(*wires[1]), "A8A296")


def dungarees(s):
    b = s.b
    waist = vm.split(b.bone("torso"), b.bone("hips"), .12, .20)
    pen = s.on("torso", weights=waist)
    out, back = BODY.sheet([-30, -34, -48, -78], [30, 34, 48, 78], [.600, .470, .340, .215], .022, .016, 11)
    pen.add(vm.merge(out, back), DENIM)
    pen.add(vm.tube([BODY.around(a, .600, .034)[0] for a in (-30, -15, 0, 15, 30)], .009, 5), "B25A3A")
    at, n = BODY.around(0, .500, .036)
    pen.add(k.block(.120, .090, .014, .006), "7A3622", k.place(at, n), flat=True)
    pen.add(vm.ellipsoid(.018, .014, .012, 8, 5), "FFC83Ag", k.place(at, n) @ tr(.028, .046, .004))
    # Braces over the shoulders with brass clips.
    for q in (-1, 1):
        pts, nrm = [], []
        for x, y in ((.092, .575), (.108, .660)):
            e, n = BODY.on(q * x, y, .036)
            pts.append(e); nrm.append(n)
        for e, n in (((.118, .738, .070), (0, .9, .5)), ((.122, .765, -.010), (0, 1, 0)), ((.112, .720, -.105), (0, .7, -.7)), ((.070, .560, -.172), (0, 0, -1)), ((.030, .400, -.168), (0, 0, -1)), ((.075, .240, -.152), (0, 0, -1))):
            pts.append(Vector((e[0] * q, e[1], e[2]))); nrm.append(Vector(n))
        pen.add(vm.ribbon(pts, nrm, .044, .012), HIDE)
        e, n = BODY.on(q * .092, .575, .046)
        pen.add(k.block(.050, .042, .014, .004), BRASS + "m", k.place(e, n), flat=True)
    # A neckerchief.
    pen = s.on("torso")
    pen.add(vm.torus(.142, .030, 18, 7), "D8A23A", tr(0, .752, .004))
    pen.add(k.plate([(-.075, .030), (.075, .030), (0, -.090)], .014, .005), "D8A23A", tr(0, .715, .150) @ rot(x=-12), flat=True)
    # Turned-up trouser ends.
    for name in ("leg_l", "leg_r"):
        s.on(name).add(vm.band(-.800, -.735, .096, .102, 2.2, .018, 16), "B25A3A")
        s.on(name).add(p.patch(k.Skin([(.060, .106, .112), (-.300, .104, .110), (-.520, .090, .096), (-.800, .084, .090)], 2.2), 6, -.470, .058, .060, .004, .010, 11, 0, 3, .03), "C49A5E")


def stick(pen, m, rad, long, segs=8):
    """An old powder stick along +Y in a paper wrap, with a stub of fuse."""
    pen.add(vm.cylinder(rad, rad, long, segs), STICK, m @ tr(0, -long / 2, 0))
    pen.add(vm.band(-long * .24, long * .24, rad * 1.02, rad * 1.02, 2, rad * .10, segs), WRAP, m)
    pen.add(vm.tube([(0, long * .5, 0), (rad * .2, long * .5 + rad * .9, 0), (rad * .8, long * .5 + rad * 1.5, 0)], rad * .16, 4), "E8DCC0n", m)


def load(s):
    b = s.b
    waist = vm.split(b.bone("torso"), b.bone("hips"), .12, .20)
    pen = s.on("torso", weights=waist)
    for x, y in ((.112, .632), (.046, .523), (-.022, .420), (-.094, .318)):
        q, m = BODY.on(x, y, .064)
        for d in (-1, 1):
            stick(pen, k.place(q, m) @ rot(z=-33) @ tr(.022 * d, 0, 0), .021, .105)
        pen.add(vm.ellipsoid(.010, .010, .009, 6, 4), BLINK, k.place(q, m) @ rot(z=-33) @ tr(.004, .078, .010))
    pen = s.on("torso")
    # The bedroll, tied with two cords of the team's light.
    blanket = lambda co: r.rgb("C98A3A") if abs(math.fmod(abs(co[1]) + .02, .110) - .055) < .017 else r.rgb("6E4A34")
    m = tr(0, .665, -.262) @ rot(z=90)
    pen.add(vm.lathe([(.078, -.225 + .0205 * i) for i in range(23)], 14), blanket, m)
    for q in (-1, 1):
        pts = [((.012 + .0055 * i) * math.cos(i * .8), .228 * q, (.012 + .0055 * i) * math.sin(i * .8)) for i in range(12)]
        pen.add(vm.tube([Vector(e) for e in pts], .006, 4), "C98A3A", m)
        pen.add(vm.torus(.082, .011, 18, 5), "team", m @ tr(0, .118 * q, 0))
    # The tin pan, hung bottom outward, with a dent and some color left in it.
    m = tr(0, .425, -.268) @ rot(x=-90) @ rot(x=6)
    pen.add(vm.lathe([(.158, -.020), (.164, -.014), (.150, .010), (.112, .040), (.0, .044)], 22, False, True), TIN + "m", m)
    for q in (.075, .130):
        pen.add(vm.torus(q, .005, 22, 4), "8E9496m", m @ tr(0, .042 if q < .1 else .026, 0))
    pen.add(k.block(.230, .026, .020, .004), "team", tr(0, .245, -.205), flat=True)
    for d in (-1, 1):
        stick(s.on("_toss"), tr(.022 * d, 0, 0), .022, .110)
    s.on("_toss").add(vm.torus(.040, .006, 12, 4), "E8DCC0")
    s.on("_toss").add(vm.ellipsoid(.013, .013, .012, 7, 5), BLINK, tr(.004, .082, 0))
    # Controlled Demolition: a fat bundle roped together.
    big = s.on("_big")
    for i in range(7):
        a = i * math.pi / 3
        stick(big, tr(0 if i == 6 else math.cos(a) * .094, .600, 0 if i == 6 else math.sin(a) * .094), .047, .300, 10)
    for y in (-.080, .080):
        big.add(vm.torus(.146, .012, 20, 5), "E8DCC0", tr(0, .600 + y, 0))
        big.add(vm.torus(.147, .010, 20, 5), "C9B78A", tr(0, .622 + y, 0))
    big.add(vm.ellipsoid(.034, .034, .034, 12, 8), BLINK, tr(.02, .800, 0))


def pick(s):
    pen = s.on("_hammer")
    at = tr(0, -.860, 0)
    steel = "7E8488m"
    pen.add(k.block(.096, .150, .120, .014), "565C60m", at, flat=True)
    s8 = lambda w: k.chamfered(w, w, w * .24)
    # The square hammer end.
    pen.add(k.sweep([(0, 0, z) for z in (.050, .085, .150, .200)], (1, 0, 0), [s8(.096), s8(.110), s8(.150), s8(.156)]), steel, at, flat=True)
    pen.add(k.sweep([(0, 0, z) for z in (.198, .214)], (1, 0, 0), [s8(.156), s8(.136)]), "C9CDCEm", at, flat=True)
    pen.add(vm.moved(vm.cylinder(.046, .046, .006, 14), rot(x=90)), FACE, at @ tr(0, 0, .211))
    # The long pick, curved down to a worn point.
    pen.add(r.horn([(0, .010, -.040), (0, .012, -.110), (0, -.004, -.190), (0, -.046, -.262)], .056, .008, 6, 0, 0, 4, 1.1), steel, at, flat=True)
    pen.add(r.horn([(0, -.002, -.178), (0, -.020, -.222), (0, -.050, -.268)], .026, .004, 6), "DDE0E0m", at)
    # Rawhide lashing under the head.
    for i in range(4):
        pen.add(vm.torus(.028, .009, 10, 4), "C9A66E", tr(0, -.770 + .018 * i, 0) @ rot(z=6 * (-1) ** i))
    for q in (-1, 1):
        pen.add(k.block(.014, .160, .030, .004), "565C60m", tr(.026 * q, -.710, 0), flat=True)
