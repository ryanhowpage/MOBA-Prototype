"""Grave Digger (Orbit): Stoker of the Monster Matinee.

A crooked top hat with a dark band over a sealed skull-white mask, a long
patched black coat, two lanterns where the chimneys were, a small crypt with an
iron gate for a furnace, and a rusty square spade.
"""

import math

import vm
from skinkit import Skin
from skins import _burning as f
from skins import _court as c
from skins import _fire_rock as r
from skins import _powder as p
from vm import Vector, lerp, rot, scl, smoothstep, tr
from voyagers import o6kit as k
from voyagers.stoker import BODY

SLOT, FIRE, HOT = "var:_slot_mat", "var:_fire_mat", "var:_hot_mat"
COAT, LINING, BONE, IRON, STONE = "26232C", "4A2C5E", "ECE6D6", "3E3C44", r.mottled("6E6C78", "9A98A4", 16.0)


def build(b):
    s = Skin(b, __file__)
    s.swap = lambda q: q
    table = {"hull": COAT, "trim": IRON, "accent": COAT, "B4602F": "34303C", "7E4224": "1E1B24", "5E6266": IRON + "m", "2B2C2F": "2A2830m", "565049": "1C1A20", "7A4E2D": COAT, "43291A": LINING, "8A5730": "4A4652",
             "A06C3C": "5E4632", "B4BABF": "8A5236m", "C99A4A": "B9A98A", "17171A": BONE, "25211E": "17151B", "121110": "100E13", "patch": "5A4A78", "patch2": "6E6456", "rust": "8E4E30m"}
    swap = {56: "patch", 61: "patch2", 32: "patch2"}
    s.body(drop=[*range(1, 24), 34, 35, *range(39, 41), *range(42, 44), *range(158, 174), 175, *range(187, 210), 210, 211, 212, *range(232, 239)], change=f.repaint(table, lambda q: swap.get(q["i"])))
    head(s)
    coat(s)
    crypt(s)
    spade(s)


def skull(q):
    e = k.mirror(q)
    d = k.ell(q, (0, .050, .000), (.172, .150, .190))
    d = k.su(d, k.ell(e, (.092, -.030, .100), (.062, .050, .070)), .03)       # cheekbones
    d = k.su(d, k.ell(q, (0, -.105, .085), (.092, .075, .100)), .035)         # the jaw
    d = k.su(d, k.ell(e, (.066, .078, .140), (.062, .022, .052)), .018)       # brow
    d = k.ss(d, k.ell(e, (.068, .026, .190), (.046, .040, .055)), .012)       # sockets
    d = k.ss(d, k.cap(e, (.006, -.018, .215), (.018, -.046, .215), .011), .006)
    return d


def head(s):
    pen = s.on("head")
    view = (0, .010, .020)
    yaws = [-80 + 160 * i / 28 for i in range(28)] + [80 + 200 * i / 10 for i in range(10)]
    pen.add(k.sculpt(skull, view, yaws, [-80, -60, -48, -38, -30, -23, -17, -11, -5, 1, 7, 13, 20, 28, 38, 52, 72], .45), r.mottled("D8D0BC", "F6F1E4", 18.0))
    for q in (-1, 1):
        # The mask's two lamps, deep in the sockets.
        at = r.surface(skull, view, .068 * q, .024)
        pen.add(vm.ellipsoid(.046, .040, .010, 14, 5), "17131C", tr(at.x, at.y, at.z - .002) @ rot(y=12 * q))
        pen.add(vm.ellipsoid(.023, .023, .016, 12, 6), SLOT, tr(at.x, at.y, at.z + .012) @ rot(y=12 * q))
        at = r.surface(skull, view, .012 * q, -.034)
        pen.add(vm.ellipsoid(.009, .019, .008, 8, 4), "17131C", tr(at.x, at.y, at.z) @ rot(z=16 * q))
    # Stitched teeth: one long line and short cuts across it.
    line = [r.surface(skull, view, x, -.094 + 3.0 * x * x) for x in [(i - 5) * .014 for i in range(11)]]
    pen.add(vm.tube([q + Vector((0, 0, .001)) for q in line], .0042, 4), "17131Cn")
    for q in line[1:-1]:
        pen.add(vm.tube([q + Vector((0, .018, .000)), q + Vector((0, -.018, .000))], .0034, 4), "17131Cn")
    # The hat, a size too big and never straight.
    m = tr(.012, .148, -.018) @ rot(z=-11, x=-6)
    felt = r.mottled("1E1B24", "3A3544", 20.0)
    pen.add(vm.lathe([(.120, .010), (.222, -.004), (.236, .010), (.226, .016), (.136, .022), (.126, .100), (.134, .190), (.146, .226), (.138, .236), (.0, .226)], 24, False, True), felt, m)
    pen.add(vm.band(.026, .072, .137, .137, 2, .008, 24), LINING, m)
    pen.add(vm.band(.200, .206, .143, .143, 2, .004, 24), "17131C", m)
    pen.add(k.block(.036, .058, .012, .004), "B9A98Am", m @ tr(.0, .048, .144), flat=True)
    pen.add(p.patch(k.Skin([(.22, .142, .142), (.02, .130, .130)], 2), 40, .150, .040, .034, .002, .007, 9, 10, 2, .06), "5A4A78", m)


def coat(s):
    b = s.b
    torso, hips = b.bone("torso"), b.bone("hips")
    waist = vm.split(torso, hips, .13, .20)
    pen = s.on("torso", weights=waist)
    # Wide lapels, bone toggles, and a high collar behind the mask.
    for q in (-1, 1):
        g = [[BODY.around(q * a, y, up)[0] for a, up in ((4 + 10 * (1 - t), .024), (12 + 14 * math.sin(t * 2.6), .034), (16 + 20 * math.sin(t * 2.6), .026))] for y, t in ((.330, 0), (.430, .3), (.530, .6), (.620, .85), (.690, 1))]
        pen.add(vm.merge(*k.shell(g, .014)), LINING)
    for i in range(3):
        at, n = BODY.around(10, .225 + .055 * i, .030)
        pen.add(vm.cylinder(.010, .010, .052, 7, .003), BONE, k.place(at, n) @ rot(z=80) @ tr(0, -.026, 0))
    g = []
    for i in range(17):
        a = math.radians(lerp(62, 298, i / 16))
        up = .905 - .050 * (abs(i - 8) / 8) ** 2
        g.append([(math.sin(a) * e, y, .010 + math.cos(a) * e) for y, e in ((.690, .182), (.790, .205), (up, .232))])
    out, back = k.shell(g, .016)
    s.on("torso").add(out, COAT)
    s.on("torso").add(back, LINING)
    # The tails: the back of the coat, split up the middle and torn at the hem.
    legs = (b.leg("leg_l", -.43, -.80)[0], b.leg("leg_r", -.43, -.80)[0])

    def rule(co):
        low = smoothstep(.02, -.40, co[1]) * .62
        left = smoothstep(-.05, .05, co[0])
        return {q: v for q, v in {hips: 1 - low, legs[0]: low * left, legs[1]: low * (1 - left)}.items() if v > 0}
    tails = s.on("hips", weights=rule)
    for q in (-1, 1):
        g = []
        for i in range(11):
            u = i / 10
            a = math.radians(lerp(178, 82, u)) * q
            col = []
            for j in range(8):
                t = j / 7
                fold = .014 * t * math.cos(u * 14)
                hem = -.560 - .040 * math.sin(u * 17) - .03 * (i % 2)
                e = 1.0 + .24 * t
                col.append((math.sin(a) * (.276 * e + fold), lerp(.090, hem, t), math.cos(a) * (.212 * e + fold) - .020 * t))
            g.append(col)
        out, back = k.shell(g if q < 0 else g[::-1], .012)
        tails.add(vm.merge(out, back), COAT)
        e = math.radians(140) * q
        tails.add(k.block(.120, .110, .010, .004), "5A4A78" if q > 0 else "6E6456", k.place((math.sin(e) * .318, -.300 - .06 * q, math.cos(e) * .248 - .012), (math.sin(e), .22, math.cos(e))) @ rot(z=12 * q), flat=True)


def lantern(pen, m):
    """A square iron lantern, its light in the middle; `m` is the middle."""
    pen.add(vm.cylinder(.026, .026, .090, 8), FIRE, m @ tr(0, -.045, 0))
    for y, a, h in ((-.078, .118, .022), (.072, .112, .018)):
        pen.add(k.block(a, h, a, .005), IRON + "m", m @ tr(0, y, 0), flat=True)
    for x in (-1, 1):
        for z in (-1, 1):
            pen.add(k.bar(.012, .140, .012), IRON + "m", m @ tr(.046 * x, -.003, .046 * z), flat=True)
    pen.add(vm.lathe([(.082, .080), (.030, .122), (.018, .134), (.0, .136)], 4, True, True), IRON + "m", m @ rot(y=45), flat=True)
    pen.add(vm.moved(vm.torus(.020, .005, 10, 4), rot(x=90)), IRON + "m", m @ tr(0, .152, 0))


def crypt(s):
    pen = s.on("_pack")
    # A small stone house with a gabled roof; the furnace's gate is its door.
    pen.add(k.block(.500, .060, .330, .008), STONE, tr(0, -.255, -.010), flat=True)
    pen.add(k.block(.440, .440, .240, .008), STONE, tr(0, -.010, .010), flat=True)
    for x in (-.205, .205):
        pen.add(k.block(.058, .420, .058, .008), r.mottled("8A8894", "B4B2BC", 16.0), tr(x, -.015, -.138), flat=True)
        pen.add(k.block(.076, .030, .076, .006), STONE, tr(x, .190, -.138), flat=True)
    pen.add(vm.moved(vm.slab([(-.265, .200), (.265, .200), (0, .375)], .300, .008, 1), tr(0, 0, -.015)), STONE, flat=True)
    for q in (-1, 1):
        pen.add(k.block(.330, .026, .350, .006), IRON, tr(.140 * q, .300, -.015) @ rot(z=-33.5 * q), flat=True)
    pen.add(vm.moved(vm.torus(.200, .020, 22, 6), rot(x=90)), r.mottled("8A8894", "B4B2BC", 16.0), tr(0, 0, -.150))
    pen.add(k.block(.300, .036, .020, .004), "team", tr(0, -.255, -.178), flat=True)
    pen.add(vm.moved(vm.cylinder(.036, .036, .012, 14), rot(x=90)), "team", tr(0, .275, -.178))
    # Two crooked posts, each with a lantern hung off its arm.
    for q in (-1, 1):
        x = .165 * q
        pen.add(vm.tube([(x * .9, .120, .080), (x * 1.0, .40, .086), (x * .96, .700, .078), (x * .98, .735, .050), (x, .730, .010)], .015, 6), IRON + "m")
        lantern(pen, tr(x, .560, .010))
    # Dead ivy up one side.
    pts = [(-.232, -.220, -.060), (-.236, -.080, -.090), (-.230, .050, -.050), (-.236, .160, -.100)]
    pen.add(vm.tube([Vector(e) for e in r.spline(pts, 3)], .007, 4), "4E4A30n")
    for i, e in enumerate(r.spline(pts, 3)[1:]):
        pen.add(vm.ellipsoid(.006, .022, .018, 6, 4), "6E6A3E", tr(e.x - .010, e.y, e.z + (.014 if i % 2 else -.014)) @ rot(x=40 * (-1) ** i))


def spade(s):
    pen = s.on("_shovel")
    rust = r.mottled("6E3C26", "B0714A", 22.0)
    # A square blade, bent at the tread, with a nick out of one corner.
    out = [(-.150, .640), (-.154, 1.070), (-.060, 1.082), (.020, 1.078), (.098, 1.084), (.122, 1.050), (.154, 1.040), (.150, .640)]
    r.metal(pen, vm.slab([(x, y) for x, y in out], .020, .004, 1), rust, flat=True)
    for q in (-1, 1):
        r.metal(pen, k.block(.130, .024, .058, .005), rust, tr(.088 * q, .636, .006), flat=True)
        r.metal(pen, k.block(.012, .330, .018, .003), rust, tr(.072 * q, .830, .014), flat=True)
    pen.add(vm.lathe([(.028, .42), (.034, .44), (.036, .60), (.028, .76), (.010, .86)], 10), IRON + "m", scl(1, 1, 1))
    for y in (.470, .560):
        pen.add(vm.torus(.036, .007, 12, 5), "8E4E30m", tr(0, y, 0))
    lip = [(-.154, .90, 0), (-.155, 1.0, 0), (-.154, 1.072, 0), (-.060, 1.084, 0), (.020, 1.080, 0), (.098, 1.086, 0), (.122, 1.052, 0), (.154, 1.042, 0), (.154, .90, 0)]
    s.on("_shovel_edge", like="_shovel").add(vm.tube([Vector(e) for e in lip], .012, 6, [.004] + [.012] * 7 + [.004]), HOT)
