"""Sand Castle (Dock): Stoker's day at the beach.

A striped bathing suit over the heat suit in cream and teal, a bucket hat on
the sealed helmet, a wide yellow beach shovel, a bucket on the hip, and a sand
castle for a furnace, its two towers the chimneys.
"""

import math

import vm
from skinkit import Skin
from skins import _burning as f
from skins import _fire_rock as r
from vm import Vector, lerp, rot, tr
from voyagers import o6kit as k
from voyagers.stoker import BODY

CREAM, TEAL, SUIT, YELLOW, ORANGE = "FFF1D2", "2FA79C", "7E7264", "FFC928", "F28A35"
SAND = r.mottled("D9B06E", "F3D79C", 26.0)
WET = r.mottled("B98C50", "D2A868", 26.0)
THIGH = k.Skin([(.05, .124, .129), (-.08, .126, .131), (-.22, .116, .121), (-.34, .104, .108)], 2.2)


def build(b):
    s = Skin(b, __file__)
    s.swap = lambda c: c
    table = {"hull": SUIT, "trim": "D9B06E", "accent": CREAM, "B4602F": TEAL, "7E4224": "1F7F78", "5E6266": CREAM, "2B2C2F": "8A6A44", "565049": CREAM, "7A4E2D": CREAM, "43291A": TEAL, "8A5730": ORANGE,
             "A06C3C": YELLOW, "B4BABF": "FFDC6A", "C99A4A": "FFF6E0", "17171A": "E0B878", "25211E": "5A5148", "121110": "4A423A", "cream": CREAM, "yellow": YELLOW, "deep": "E0A21A", "orange": ORANGE}
    swap = {**{i: "cream" for i in (26, 27)}, **{i: "yellow" for i in (235, 237)}, **{i: "deep" for i in (228, 229, 230, 232, 233, 234)}, 213: "orange", 214: "yellow", 215: "yellow"}
    s.body(drop=[1, *range(30, 36), *range(45, 74), *range(158, 174), 175, *range(189, 210), *range(210, 213)], change=f.repaint(table, lambda q: swap.get(q["i"])))
    hat(s)
    suit(s)
    castle(s)


def hat(s):
    pen = s.on("head")
    m = tr(0, .020, -.004) @ rot(x=-6, z=3)
    # A soft crown, a stitched band and a brim that slopes down all round.
    pen.add(vm.lathe([(.166, .085), (.262, .036), (.268, .044), (.262, .050), (.176, .104), (.170, .150), (.158, .192), (.120, .206), (.0, .208)], 26, False, True), TEAL, m)
    pen.add(vm.band(.104, .140, .176, .176, 2, .008, 26), CREAM, m)
    for q in (.200, .234):
        pen.add(vm.torus(q, .0045, 28, 4), "8FD8CF", m @ tr(0, lerp(.096, .058, (q - .19) / .06), 0))
    # A little shell pinned on the band.
    for i in range(5):
        a = math.radians(-50 + 25 * i)
        pen.add(vm.ellipsoid(.009, .026, .008, 6, 4), "FFD9B0", m @ tr(.075, .122, .172) @ rot(y=24) @ rot(z=-math.degrees(a)) @ tr(0, .016, 0))


def suit(s):
    b = s.b
    waist = vm.split(b.bone("torso"), b.bone("hips"), .13, .20)
    pen = s.on("torso", weights=waist)
    for y in (.585, .485, .385, .285, .070, -.030):
        rx, rz = BODY.section(y)
        a = BODY.section(y + .025), BODY.section(y - .025)
        pen.add(vm.loft([(y - .025, a[1][0] + .007, a[1][1] + .007, 2.5), (y, rx + .008, rz + .008, 2.5), (y + .025, a[0][0] + .007, a[0][1] + .007, 2.5)], 26, cap0=None, cap1=None), TEAL)
    # Short striped legs with a rolled hem.
    for name in ("leg_l", "leg_r"):
        leg = s.on(name)
        for y0, y1, c, up in ((.04, -.075, CREAM, .006), (-.075, -.125, TEAL, .008), (-.125, -.175, CREAM, .006), (-.175, -.225, TEAL, .008), (-.225, -.260, CREAM, .006)):
            u, v = THIGH.section(y0), THIGH.section(y1)
            leg.add(vm.loft([(y1, v[0] + up, v[1] + up, 2.2), (y0, u[0] + up, u[1] + up, 2.2)], 14, cap0=None, cap1=None), c)
        u = THIGH.section(-.262)
        leg.add(vm.moved(vm.torus(u[0] + .008, .012, 16, 5), tr(0, -.262, 0)), CREAM)
    # A drawstring where the buckle was.
    pen.add(vm.ellipsoid(.020, .018, .014, 8, 5), CREAM, tr(0, .150, .238))
    for q in (-1, 1):
        pen.add(vm.tube([(0, .150, .238), (.040 * q, .165, .246), (.052 * q, .140, .246), (.006 * q, .146, .246)], .007, 5), CREAM)
        pen.add(vm.tube([(0, .145, .240), (.020 * q, .090, .246), (.030 * q, .050, .236)], .006, 5), CREAM)


def merlons(pen, n, rad, y, w, h, d, m, color):
    for i in range(n):
        pen.add(k.block(w, h, d, .006), color, m @ rot(y=360 * i / n) @ tr(0, y + h / 2, rad), flat=True)


def castle(s):
    pen = s.on("_pack")
    # The keep: a bucket turned out on a mound, open behind where the fire is.
    pen.add(vm.moved(vm.lathe([(.205, -.125), (.262, -.112), (.280, -.080), (.280, .10), (.268, .150), (.232, .178), (.200, .180), (.190, .120)], 24, True, False), rot(x=-90)), SAND)
    pen.add(vm.moved(vm.torus(.212, .026, 22, 6), rot(x=90)), WET, tr(0, 0, -.176))
    for i in range(10):
        a = 2 * math.pi * i / 10 + .3
        if math.sin(a) > -.8:
            pen.add(k.block(.060, .046, .070, .010), SAND, rot(z=math.degrees(a) - 90) @ tr(0, .292, -.060), flat=True)
    pen.add(vm.loft([(-.340, .330, .200, 2.6), (-.250, .300, .180, 2.6), (-.190, .240, .140, 2.6)], 20, cap0=.1, cap1=None), WET, tr(0, 0, -.010))
    # Two towers, each a stack of two buckets with battlements round the fire.
    for q in (-1, 1):
        m = tr(.16 * q, 0, .02)
        pen.add(vm.lathe([(.092, .120), (.078, .400), (.088, .404), (.088, .424), (.074, .430)], 14, True, False), SAND, m)
        pen.add(vm.lathe([(.074, .425), (.064, .600), (.076, .608), (.076, .640), (.052, .644), (.048, .590)], 14, False, True), SAND, m)
        merlons(pen, 6, .066, .636, .032, .040, .024, m, SAND)
        merlons(pen, 7, .080, .420, .030, .026, .018, m, SAND)
        pen.add(vm.cylinder(.046, .046, .010, 12), "var:_fire_mat", m @ tr(0, .600, 0))
        for y, a in ((.500, 200), (.500, 330), (.280, 180)):
            e = math.radians(a)
            pen.add(k.block(.020, .042, .012, .004), "8A6234", m @ tr(math.sin(e) * (.066 if y > .4 else .082), y, math.cos(e) * (.066 if y > .4 else .082)) @ rot(y=a), flat=True)
    # A curtain wall between them, and a paper flag lit in the team's color.
    pen.add(k.block(.210, .190, .090, .012), SAND, tr(0, .340, .020), flat=True)
    for x in (-.066, 0, .066):
        pen.add(k.block(.038, .036, .090, .006), SAND, tr(x, .450, .020), flat=True)
    pen.add(vm.cylinder(.008, .006, .230, 6), "E8D8B0", tr(0, .450, .020))
    flag = [(0, .660, .020), (.120, .628, .034), (0, .590, .020)]
    pen.add(vm.moved(vm.slab([(0, -.040), (.130, 0), (0, .040)], .012, .002, 1), tr(0, .630, .020)), "team", flat=True)
    # Shells pressed into the wall.
    for i, (x, y) in enumerate(((-.150, .170), (.0, .245), (.155, .165))):
        for j in range(5):
            pen.add(vm.ellipsoid(.008, .024, .008, 6, 4), ("FFE6CC", "F7B38A")[i % 2], tr(x, y, -.150) @ rot(z=-50 + 25 * j) @ tr(0, .014, 0))
