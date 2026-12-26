"""Core Breach (Flagship): Flashpoint, whose suit is a reactor.

One Warning Light: a clean white reactor suit with yellow trims, a hatch over
the chest port (_cover) and one amber lamp on the pack (_beacon), taped over.
Cracked Suit: the white shell has split into plates and blue-white light
comes out of every seam, one stack is snapped off. Open Core: between collar
and belt there is only the core (_heart), three ring shields that turn round it
(_ring_a, _ring_b, _ring_c) and pieces of the suit that never landed
(_plates_l, _plates_r).
"""

import math
import random

import vm
from skinkit import Skin
from skins import _burning as f
from skins import _court as court
from vm import Vector, lerp, rot, smoothstep, tr
from voyagers import o6kit as k

WHITE, SHADE, YELLOW, DARK, STEEL = "F4F2EA", "C9CED4", "F6BC1E", "30353F", "A9B2BC"
LIGHT, HOT, DEEP = "A8EEFFg", "E8FBFFg", "5ACBF2g"
AMBER = "FFB62Eg"
TORSO = [(.87, .235, .215), (.78, .335, .285), (.62, .405, .332), (.46, .418, .338), (.30, .398, .324), (.17, .350, .290)]
THIGH = [(.03, .115, .125), (-.08, .146, .155), (-.20, .146, .155), (-.33, .115, .125)]
SHIN = [(-.47, .118, .118), (-.54, .134, .134), (-.60, .122, .122)]
ARM = [(.05, .105, .112), (-.03, .128, .134), (-.12, .126, .132), (-.21, .098, .104)]
PADS = [145, 168, 51, 61, 53, 63]


def build(b, form):
    s = Skin(b, __file__, form)
    s.swap = lambda c: c  # repaint() below does it all
    tables = [
        {"hull": WHITE, "trim": DARK, "accent": YELLOW, "tint": "FFFFFFg", "core": "BDF3FFg", "BC6E3C": YELLOW, "8F8C87": STEEL + "m", "DEC596": "FFFFFF", "1C1917": "1C2026", "4A423C": "59626EM"[:6] + "m",
         "6FA9B0": "BFEFFF", "C8351C": YELLOW, "DDCFB4": WHITE, "C2582A": "3A4452", "6B6B6B": WHITE},
        {"hull": "E2E4E6", "trim": "262A33", "accent": "D9A21C", "tint": "E8FBFFg", "core": HOT, "BC6E3C": "4A515C", "8F8C87": "8A929Cm", "DEC596": "E9EAEA", "1C1917": "14171C", "4A423C": "3A4049m",
         "6FA9B0": "8FE8FF", "C8351C": YELLOW, "DDCFB4": WHITE, "C2582A": "9FEAFFg", "6B6B6B": "E2E4E6", "lit": LIGHT},
        {"hull": "232733", "trim": "1B1E28", "accent": YELLOW, "tint": "FFFFFFg", "core": "FFFFFFg", "BC6E3C": "5A6474", "8F8C87": "8E9AAAm", "DEC596": "343A4A", "1C1917": "0F1117", "4A423C": "2B303Cm",
         "6FA9B0": "8FE8FF", "C8351C": YELLOW, "DDCFB4": "343A4A", "C2582A": LIGHT, "6B6B6B": "232733", "lit": LIGHT}]
    tiles, petals = list(range(15, 31)), list(range(3, 11))
    tears = list(range(35, 42))
    gone = tiles + tears + [90, 91, 92, 93, 94, 95, 97, 98, 99, 44, 45, 46]
    if form == 1:
        gone += petals
    if form == 2:
        gone += [1, 191] + petals + list(range(123, 137))
    if form == 3:
        gone += [1, "mouth", "pack", "stack", "hoses", "flap", 191, 192, 193, 194, 47, 48, 49, 50, 33, 34] + [147, 148, 149, 150, 151, 152, 153, 154, 155, 156, 170, 171, 172, 173, 174, 175, 176, 177, 178, 179]
    only = (lambda p: "lit" if form > 1 and p["i"] in PADS else None)
    s.body(drop=gone, change=f.repaint(tables[form - 1], only))
    (warning, cracked, core)[form - 1](s)


def hazard(pen, m, w, h, n=5):
    """A strip of yellow and black, facing +Z."""
    pen.add(k.block(w, h, .012, .003), YELLOW, m, flat=True)
    for i in range(n):
        x = lerp(-w / 2, w / 2, (i + .5) / n)
        q = w / n * .25
        pen.add(k.plate([(x - q - h * .2, -h / 2), (x + q - h * .2, -h / 2), (x + q + h * .2, h / 2), (x - q + h * .2, h / 2)], .006, .0005), "1C2026n", m @ tr(0, 0, .0055), flat=True)


def tape(pen, m, ln, w=.034):
    """A strip of gray tape with torn ends."""
    pen.add(k.plate([(-ln / 2, -w / 2), (ln / 2 - .008, -w / 2), (ln / 2, -w * .1), (ln / 2 - .006, w / 2), (-ln / 2 + .007, w / 2), (-ln / 2 - .002, w * .1)], .007, .002), "9AA3AD", m, flat=True)


def trefoil(pen, m, r, dark="1C2026n", under=YELLOW):
    pen.add(f.disc(r, .012, 26), under, m)
    for i in range(3):
        a0 = 120 * i - 30
        pts = [(math.cos(math.radians(a0 + 60 * j / 5)) * q, math.sin(math.radians(a0 + 60 * j / 5)) * q) for q, js in ((r * .82, range(6)), (r * .32, range(5, -1, -1))) for j in js]
        pen.add(k.plate(pts, .006, .0005), dark, m @ tr(0, 0, .007) @ rot(z=60), flat=True)
    pen.add(f.disc(r * .18, .008, 12), dark, m @ tr(0, 0, .006))


# ------------------------------------------------------------------ 1

def warning(s):
    t = s.on("torso")
    # The port's yellow collar and four bolts, a gauge, a row of lamps, all calm.
    for i in range(8):
        a = math.radians(45 * i + 22.5)
        t.add(vm.cylinder(.020, .018, .022, 6, .003), STEEL + "m", tr(math.sin(a) * .238, .45 + math.cos(a) * .238, .330) @ rot(x=90))
    hazard(t, tr(0, .205, .322) @ rot(x=16), .30, .040, 7)
    # The hatch: half shut over the port, with a cross of tape on the lamp.
    c = s.on("_cover")
    at = lambda x, y: tr(x, y - .045, .100)
    c.add(k.block(.24, .040, .050, .008), DARK, tr(0, -.004, .080), flat=True)
    c.add(k.plate([(-.150, 0), (.150, 0), (.175, -.055), (.150, -.105), (-.150, -.105), (-.175, -.055)][::-1], .030, .007), "FFFFFF", at(0, 0), flat=True)
    c.add(vm.cylinder(.034, .032, .020, 16, .004), DARK, at(0, -.052) @ tr(0, 0, .020) @ rot(x=90))
    c.add(vm.ellipsoid(.024, .024, .018, 14, 7), AMBER, at(0, -.052) @ tr(0, 0, .032))
    for d in (-1, 1):
        tape(c, at(0, -.052) @ tr(0, 0, .049 + .003 * d) @ rot(z=38 * d), .165)
        c.add(vm.ellipsoid(.010, .010, .008, 6, 4), STEEL + "m", at(.150 * d, -.02) @ tr(0, 0, .016))
    # The pack: a sign, and the lamp under its cage, taped too.
    trefoil(t, tr(0, .565, -.505) @ rot(y=180), .105)
    hazard(t, tr(0, .385, -.458) @ rot(y=180), .22, .040, 5)
    p = s.on("_beacon")
    p.add(vm.cylinder(.075, .070, .040, 18, .006), DARK, tr(0, -.040, 0))
    p.add(vm.lathe([(.052, -.02), (.052, .055), (.036, .085), (.0, .094)], 18), AMBER)
    p.add(k.block(.050, .080, .010, .002), "FFF0C8g", tr(0, .030, .0), flat=True)
    for i in range(4):
        a = math.radians(90 * i + 45)
        p.add(vm.tube([Vector((math.cos(a) * r, y, math.sin(a) * r)) for r, y in ((.066, -.02), (.066, .060), (.040, .104), (.0, .114))], .006, 5), STEEL + "m")
    p.add(vm.ribbon([Vector((x, y, z)) for x, y, z in ((-.072, -.03, .02), (-.066, .058, .02), (-.03, .110, .01), (.03, .110, -.01), (.066, .058, -.02), (.072, -.03, -.02))], [Vector(q).normalized() for q in ((-1, 0, 0), (-1, .4, 0), (-.3, 1, 0), (.3, 1, 0), (1, .4, 0), (1, 0, 0))], .036, .006), "9AA3AD")
    # Number plates on the shoulders, stripes on the arms, a sign on each knee.
    for d in (-1, 1):
        a = s.on("arm_l" if d > 0 else "arm_r")
        hazard(a, tr(.150 * d, -.400, 0) @ rot(y=90 * d), .13, .040, 4)
        g = s.on("leg_l" if d > 0 else "leg_r")
        g.add(k.block(.080, .030, .010, .002), YELLOW, tr(0, -.40, .138), flat=True)
        for i in range(3):
            t.add(k.block(.022, .022, .010, .003), ("9BE8FFg", "FFFFFFg", "9BE8FFg")[i], k.place((.30 * d + (.005 * i) * d, .64 - .034 * i, .215), (.65 * d, .1, .75)), flat=True)
    # A brow lamp and a yellow stripe over the helmet.
    h = s.on("head")
    h.add(k.block(.066, .034, .040, .008), DARK, tr(0, .158, .170) @ rot(x=-30), flat=True)
    h.add(k.block(.046, .018, .012, .003), "FFFFFFg", tr(0, .164, .192) @ rot(x=-30), flat=True)


# ------------------------------------------------------------------ 2

def armor(pen, rings, n, seed, wide, tall, paint, gap=.012, thick=.020, lift=0.0, skip=None, a0=0.0, a1=360.0):
    at = f.tube_of(rings, a0, a1)
    for bm, _ in f.crust(at, n, seed, wide, tall, gap, thick, lift=lift, skip=skip, out=lambda u, v: Vector((at(u, v).x, .35 * (.5 - v), at(u, v).z))):
        pen.add(bm, paint, flat=True)


def limbs(s, paint, gap, lift=0.0):
    for d in (-1, 1):
        a = s.on("arm_l" if d > 0 else "arm_r")
        g = s.on("leg_l" if d > 0 else "leg_r")
        if s.form == 3:
            armor(a, ARM, 11, 31 + d, .78, .25, paint, gap, .016, lift)
        armor(g, THIGH, 16, 41 + d, .92, .34, paint, gap, .017, lift)
        armor(g, SHIN, 7, 51 + d, .78, .14, paint, gap, .015, lift)


def skull(s, n, seed, paint, gap, rings=(-.02, 1), lift=0.0, skip=None):
    """The helmet in pieces over the light inside."""
    h = s.on("head")
    prof = [(math.sin(q) * .186 + .06, math.cos(q) * .186, math.cos(q) * .190) for q in (math.radians(x) for x in (80, 62, 44, 26, 8, -14, -36, -56))]
    h.add(vm.ellipsoid(.180, .180, .184, 20, 12), LIGHT, tr(0, .06, 0))
    at = f.tube_of(prof)
    for bm, _ in f.crust(at, n, seed, 1.0, .40, gap, .016, lift=lift, skip=skip, out=lambda u, v: at(u, v) - Vector((0, .06, 0))):
        h.add(bm, paint, flat=True)


def cracked(s):
    t = s.on("torso", vm.split(s.b.bone("torso"), s.b.bone("hips"), .10, .14))
    t.add(vm.loft([(y, rx - .006, rz - .006, 2) for y, rx, rz in TORSO], 28, cap0=.2, cap1=.2), LIGHT)

    def port(u, v):
        a = (u * 360 + 180) % 360 - 180
        return abs(a) < 36 and .22 < v < .86 or abs(a) > 152 and .3 < v < .9
    soot = lambda co: f.mix("EDEEEE", "9FB0BC", smoothstep(.20, .34, abs(co[0])) * .3 + smoothstep(.35, .1, co[1]) * .5)
    armor(t, TORSO, 32, 7, 2.35, .80, soot, .021, .016, lambda u, v: .006 * math.sin(u * 40) ** 2, port)
    limbs(s, "E6E8EA", .013)
    skull(s, 22, 3, "EDEEEE", .014)
    # The port has burst: bent steel petals and glass teeth round the hole.
    m = tr(0, .45, .30)
    for i in range(9):
        a = 40 * i + 8
        t.add(k.shard([(-.050, .185, .0), (.050, .185, .0), (0, .19, .035), (.018, .285 + .03 * (i % 3), .100), (-.03, .270, .06)], .003), "3E4551" if i % 2 else YELLOW, m @ rot(z=a), flat=True)
        t.add(k.shard([(-.022, .175, .0), (.024, .175, .0), (.004, .105 - .02 * (i % 2), .016), (0, .175, .018)], .001), "D8F8FFa", m @ rot(z=a + 20), flat=True)
    # What is left of the hatch, hanging by one hinge, tape and all.
    c = s.on("_cover")
    q = tr(.115, -.03, .125) @ rot(z=-34) @ rot(x=-28)
    c.add(k.plate([(-.09, 0), (.09, 0), (.105, -.055), (.03, -.075), (.01, -.110), (-.055, -.085), (-.105, -.055)][::-1], .026, .006), "FFFFFF", q, flat=True)
    tape(c, q @ tr(0, -.045, .020) @ rot(z=30), .15)
    # The snapped stack, venting; the lamp now burning bright on a broken cage.
    st = tr(-.16, .62, -.250) @ rot(x=-8)
    t.add(k.shard([(math.cos(math.radians(a)) * .088, .06 + (.13 if i % 2 else .02), math.sin(math.radians(a)) * .088) for i, a in enumerate(range(0, 360, 45))] + [(math.cos(math.radians(a)) * .092, -.10, math.sin(math.radians(a)) * .092) for a in range(0, 360, 45)], .004), "DADDE0", st, flat=True)
    t.add(f.chunk(.075, 9), HOT, st @ tr(0, .115, 0))
    t.add(vm.torus(.105, .013, 22, 6), "team", st @ tr(0, -.02, 0))
    p = s.on("_beacon")
    p.add(vm.cylinder(.075, .070, .040, 18, .006), DARK, tr(0, -.040, 0))
    p.add(vm.lathe([(.052, -.02), (.052, .060), (.036, .095), (.0, .104)], 18), "FFD36Ag")
    for i in (0, 1, 3):
        a = math.radians(90 * i + 45)
        p.add(vm.tube([Vector((math.cos(a) * r, y, math.sin(a) * r)) for r, y in ((.066, -.02), (.070, .060), (.085, .115))], .007, 5), STEEL + "m")
    trefoil(t, tr(0, .565, -.505) @ rot(y=180), .105, "1C2026n", "E8B01E")
    t.add(f.crack([(.10, .72, -.462), (.03, .62, -.520), (-.02, .56, -.522), (.02, .48, -.520), (-.05, .36, -.462)], .024, [(0, 0, -1)] * 5, .016), HOT)


# ------------------------------------------------------------------ 3

def ring(s, name, r, tilt, turn, tall, n=4):
    """A round shield: a clear wall between two lit edges, in dark clamps."""
    p = s.on(name)
    m = rot(z=tilt) @ rot(y=turn)
    p.add(vm.band(-tall / 2, tall / 2, r, r, 2, .004, 48), "7FE0FFa", m)
    for y in (-1, 1):
        p.add(vm.torus(r, .009, 48, 6), "D8F8FFg", m @ tr(0, tall / 2 * y, 0))
    for i in range(n):
        q = m @ rot(y=360 / n * i) @ tr(0, 0, r)
        p.add(k.block(.080, tall + .040, .036, .008), "2A2F3C", q, flat=True)
        p.add(k.block(.050, tall * .55, .012, .003), "team" if i % 2 == 0 else YELLOW, q @ tr(0, 0, .020), flat=True)
        p.add(k.block(.020, tall + .052, .040, .004), STEEL + "m", q @ tr(.036, 0, 0), flat=True)


def core(s):
    t = s.on("torso", vm.split(s.b.bone("torso"), s.b.bone("hips"), .10, .14))
    # The heart itself, faceted light under the glow the game draws round it.
    c = s.on("_heart")
    c.add(vm.ellipsoid(.165, .165, .165, 20, 12), "C8F5FFg")
    c.add(vm.ellipsoid(.215, .215, .215, 20, 12), "8FE8FFa")
    # What still holds her together: a spine and four claws round the core.
    for i in range(6):
        y = .16 + .125 * i
        t.add(k.block(.105 - .006 * abs(i - 2.5), .080, .075, .012), "2A2F3C", tr(0, y, -.262 - .020 * math.sin(math.pi * i / 5)) @ rot(x=(2.5 - i) * 4), flat=True)
        t.add(k.block(.040, .045, .020, .004), "team" if i in (1, 2, 3, 4) else YELLOW, tr(0, y, -.306 - .020 * math.sin(math.pi * i / 5)), flat=True)
    for d in (-1, 1):
        for y0, y1, z in ((.74, .56, .20), (.16, .29, .20)):
            pts = [Vector(q) for q in ((.10 * d, y0, -.20), (.250 * d, lerp(y0, y1, .3), -.10), (.262 * d, lerp(y0, y1, .6), .08), (.170 * d, y1, z))]
            t.add(vm.tube(pts, .030, 7, [.034, .032, .026, .008]), "343A4A")
            t.add(vm.ellipsoid(.026, .026, .026, 8, 6), HOT, tr(*pts[-1]))
        # Struts to the shoulders.
        t.add(vm.tube([(.12 * d, .78, -.06), (.25 * d, .74, -.02), (.36 * d, .68, 0)], .040, 8), "2A2F3C")
    t.add(vm.lathe([(.225, .735), (.250, .755), (.246, .800), (.200, .815), (.165, .790)], 24, False, False), "343A4A")
    t.add(vm.lathe([(.265, .110), (.300, .140), (.292, .185), (.230, .205), (.120, .180), (.0, .175)], 24, False, True), "2A2F3C")
    t.add(vm.torus(.262, .010, 28, 5), YELLOW, tr(0, .192, 0))
    # The rings.
    ring(s, "_ring_a", .300, 78, 0, .050, 4)
    ring(s, "_ring_b", .440, 40, 45, .062, 4)
    ring(s, "_ring_c", .580, 13, 45, .074, 6)
    # The shell, on its way out and never arriving.
    at = f.tube_of([(y, rx + .03, rz + .03) for y, rx, rz in TORSO])
    for bm, (u, v) in f.crust(at, 40, 17, 2.35, .72, .040, .026, out=lambda u, v: Vector((at(u, v).x, .4 * (.4 - v), at(u, v).z))):
        a = (u * 360 + 180) % 360 - 180
        if abs(a) < 50 or .20 < v < .72 or v > .93:
            continue
        s.on("_plates_l" if a > 0 else "_plates_r", like="torso").add(bm, "F0F1F0", flat=True)
    # Pauldrons: two white shells each, hazard edge, light between them.
    for d in (-1, 1):
        a = s.on("arm_l" if d > 0 else "arm_r")
        for i, (y, r, w) in enumerate(((.085, .150, 100), (-.020, .165, 100))):
            grid = [[Vector(((.035 + math.sin(math.radians(q)) * r * c) * d, y + .075 * h, math.cos(math.radians(q)) * r * c)) for h, c in ((1.0, .45), (.6, .85), (0, 1.0), (-.5, 1.03))] for q in range(-15, 196, 21)]
            a.add(court.sheet(grid, .020), "F0F1F0" if i == 0 else "343A4A")
            a.add(vm.tube([row[-1] for row in grid], .011, 5), YELLOW if i == 0 else HOT)
        a.add(vm.torus(.128, .012, 22, 5), "team", tr(0, -.245, 0))
        g = s.on("leg_l" if d > 0 else "leg_r")
        g.add(vm.torus(.135, .012, 22, 5), "team", tr(0, -.625, 0))
    limbs(s, "343A4A", .024, .006)
    skull(s, 18, 5, "343A4A", .020, lift=.004)
    # A crown of three broken helmet plates, standing off the light.
    h = s.on("head")
    for i, a in enumerate((-140, -100, 180, 140, 100)):
        h.add(k.shard([(-.048, 0, 0), (.048, 0, 0), (.030, .10, -.03), (-.018, .15 + .03 * (i == 2), -.05), (0, .05, .022)], .003), "F0F1F0" if i % 2 == 0 else YELLOW, tr(0, .10, 0) @ rot(y=a) @ tr(0, .02, .235) @ rot(x=18), flat=True)
