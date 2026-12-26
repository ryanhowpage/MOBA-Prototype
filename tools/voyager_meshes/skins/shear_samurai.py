"""Samurai (Deep Space): Shear.

Red and black laced armor over the welder's suit. A ribbed war helmet with a
flared neck guard and turned-back wings, a gold crescent on its brow (_crest),
a snarling half mask below the lit eyes; shoulder guards on the arms (_sode_l,
_sode_r), a plated skirt that follows the legs, a war cloak with a gold maple
leaf (_cape) and two sheathed swords at the hip (_swords). The saw is one long
curved blade out of the right gauntlet, and its edge is what glows.
"""

import math

import vm
from skinkit import Skin, curve, turned
from skins import _court as c
from skins._court import blend
from vm import Vector, lerp, rot, smoothstep, tr
from voyagers import o6kit as k

RED, RED_D, WINE = "B3202C", "7A1420", "3A0C14"
INK, IRON, STEEL = "1C1A22", "34343F", "C9D0DA"
GOLD, GOLD_D, BRIGHT = "E8B23E", "A87420", "FFD86A"
SILK, IVORY = "F0C25A", "F6EEDC"


def plates(s):
    """The laced cuirass, in five hoops, and its shoulder straps."""
    t = s.on("torso")
    rows = [(.645, .238, .182), (.565, .262, .205), (.480, .264, .212), (.395, .256, .208), (.310, .246, .200), (.225, .240, .194)]
    for i, (a, d) in enumerate(zip(rows, rows[1:])):
        top, low = (a[1], a[2], a[0]), (d[1] + .012, d[2] + .012, d[0] - .010)
        full = (-180, 180) if i else (-62, 62)
        t.add(c.lame(*full, top, low, .018, 24 if i else 10), INK if i == 2 else RED)
        t.add(vm.tube([c.around(lerp(*full, j / (24 if i else 10)), low[0] + .002, low[1] + .002, low[2]) for j in range(25 if i else 11)], .0075, 4), GOLD + "mn" if i in (0, 4) else WINE)
        t.add(c.cords(-58, 58, top, low, 4, .012, .007), IVORY if i == 2 else SILK)
    t.add(c.lame(118, 242, (.238, .182, .645), (.274, .217, .555), .018, 12), RED)
    for q in (-1, 1):
        strap = curve([Vector((q * .130, .600, .190)), Vector((q * .150, .725, .125)), Vector((q * .152, .765, -.010)), Vector((q * .140, .690, -.160))], 3)
        up = [Vector((q * .1, .25, 1)), Vector((q * .2, 1, .6)), Vector((q * .25, 1, 0)), Vector((q * .2, .6, -1))]
        t.add(vm.ribbon(strap, [up[min(3, round(i / 3))] for i in range(len(strap))], .075, .020), INK)
        t.add(vm.torus(.022, .008, 10, 5), GOLD + "m", tr(q * .130, .600, .206) @ rot(x=80))
    # A knotted cord on the breastplate.
    for q in (-1, 1):
        loop = [Vector((q * (.004 + .055 * math.sin(a) ** 2 * (1 if a < 3 else .8)), .585 - .012 * a + .030 * math.sin(2 * a), .232)) for a in [i * .4 for i in range(9)]]
        t.add(vm.tube(loop, .0095, 5), BRIGHT)
        t.add(vm.tube([(q * .006, .575, .234), (q * .022, .520, .244), (q * .016, .470, .240)], .010, 5, [.008, .010, .016]), BRIGHT)


def skirt(s):
    t = s.on("torso", c.legs(s.b))
    for mid in (0, 58, -58, 116, -116, 180):
        half = 25
        for j in range(4):
            y0, y1 = .105 - .098 * j, .105 - .098 * (j + 1) - .012
            r0, r1 = .228 + .028 * j, .228 + .028 * (j + 1) + .010
            top, low = (r0, r0 - .035, y0), (r1, r1 - .035, y1)
            t.add(c.lame(mid - half, mid + half, top, low, .016, 5), INK if j == 1 else RED)
            t.add(vm.tube([c.around(lerp(mid - half, mid + half, i / 5), low[0] + .002, low[1] + .002, low[2]) for i in range(6)], .0070, 4), GOLD + "mn" if j == 3 else WINE)
            if mid != 180:
                t.add(c.cords(mid - half + 4, mid + half - 4, top, low, 2, .011, .006), IVORY if j == 1 else SILK)


def shoulder(s, q):
    """Five plates down the outside of the upper arm, on a cord."""
    pen = s.on("_sode_l" if q > 0 else "_sode_r")

    def at(a, j, out=0.0):
        z = math.sin(math.radians(a)) * (.172 + .008 * j + out)
        x = math.cos(math.radians(a)) * (.090 + .010 * j + out) - .045 + .016 * j
        return Vector((q * x, .030 - .078 * j, z))
    for j in range(5):
        grid = [[at(lerp(-68, 68, i / 7), j), at(lerp(-68, 68, i / 7), j + 1, .010) + Vector((0, -.008, 0))] for i in range(8)]
        pen.add(c.sheet(grid, .016), INK if j == 2 else RED)
        pen.add(vm.tube([g[1] for g in grid], .0075, 4), GOLD + "mn" if j == 4 else WINE)
        bits = []
        for i in (1.4, 3.5, 5.6):
            a0, a1 = (at(lerp(-68, 68, i / 7), j + f, .006 + .010 * f) for f in (0, 1))
            n = Vector((q * math.cos(math.radians(lerp(-68, 68, i / 7))), 0, math.sin(math.radians(lerp(-68, 68, i / 7)))))
            bits.append(vm.ribbon([a0, a1], [n, n], .014, .008))
        pen.add(vm.merge(*bits), IVORY if j == 2 else SILK)
    cap = [[at(a, 0) + Vector((q * -.050 * v, .046 * math.sin(v * 1.6), 0)) for v in (0, .5, 1)] for a in range(-68, 69, 17)]
    pen.add(c.sheet(cap, .016), GOLD + "m")
    pen.add(vm.moved(vm.slab([(x * .034, y * .034) for x, y in c.maple()], .008, 0), tr(q * .083, .004, 0) @ rot(y=90 * q)), BRIGHT + "m")


def helmet(s):
    h = s.on("head")
    # The bowl: sixteen ribbed plates to a gold top.
    n = 32
    rings = []
    for j in range(7):
        a = math.radians(j * 14.2)
        rings.append([Vector((math.sin(2 * math.pi * i / n) * .196 * math.cos(a) * (1.030 if i % 2 == 0 else .985), .110 + .180 * math.sin(a), -.022 + math.cos(2 * math.pi * i / n) * .216 * math.cos(a) * (1.030 if i % 2 == 0 else .985))) for i in range(n)])
    h.add(c._skin(rings), lambda co: blend(INK, "4A4A58", smoothstep(.06, .28, co.y)))
    h.add(turned([(.050, .262), (.052, .276), (.030, .288), (.022, .304), (0, .306)], 12), GOLD + "m", tr(0, .0, -.022))
    h.add(vm.tube([c.around(360 * i / 28, .204, .224, .112, -.022) for i in range(29)], .012, 5), GOLD + "m")
    # The brim over the eyes.
    brim = [[c.around(a, .200, .218, .118, -.022), c.around(a, .216, .244, .112, -.022), c.around(a, .222, .264, .098, -.022)] for a in range(-66, 67, 12)]
    h.add(c.sheet(brim, .014), INK)
    h.add(vm.tube([r[2] for r in brim], .008, 5), GOLD + "m")
    # The neck guard: four flared hoops round the back.
    for j in range(4):
        top = (.200 + .026 * j, .215 + .026 * j, .112 - .052 * j)
        low = (.232 + .028 * j, .247 + .028 * j, .052 - .052 * j)
        d = 112 - 6 * j
        h.add(c.lame(180 - d, 180 + d, top, low, .015, 14, -.022), INK if j == 1 else RED)
        h.add(vm.tube([c.around(180 - d + 2 * d * i / 14, low[0], low[1], low[2], -.022) for i in range(15)], .007, 4), GOLD + "mn" if j == 3 else WINE)
        h.add(c.cords(180 - d + 6, 180 + d - 6, top, low, 5, .012, .006, -.022), IVORY if j == 1 else SILK)
    for q in (-1, 1):
        # The wings turned back beside the face, with a gold leaf on each.
        wing = [(.0, -.060), (.075, -.045), (.108, .020), (.092, .085), (.030, .098), (.0, .070)]
        m = tr(q * .196, .050, .096) @ rot(y=48 * q, z=-6 * q)
        h.add(k.plate([(x * q, y) for x, y in wing[::q]], .016, .005), RED, m, flat=True)
        h.add(vm.tube([Vector((x * q, y, .004)) for x, y in wing[1:5]], .008, 5), GOLD + "m", m)
        h.add(vm.moved(vm.slab([(x * .034, y * .034) for x, y in c.maple()], .008, 0), tr(q * .050, .008, .011)), BRIGHT + "m", m)


def mask(s):
    """The half mask: cheekbones, a hooked nose, a snarl, and white whiskers."""
    h = s.on("head")

    def at(a, v):
        r = math.radians(a)
        y = lerp(.028, -.165, v)
        out = .012 * math.exp(-((abs(a) - 34) / 15) ** 2 - ((v - .28) / .2) ** 2) + .050 * math.exp(-(a / 9) ** 2) * smoothstep(-.1, .30, v) * smoothstep(.50, .34, v)
        out -= .016 * math.exp(-(a / 34) ** 2 - ((v - .62) / .09) ** 2)
        out += .016 * math.exp(-(a / 22) ** 2 - ((v - .90) / .13) ** 2)
        shrink = 1 - .20 * v * v
        return Vector((math.sin(r) * (.166 + out) * shrink, y - .014 * math.cos(r) * v, -.010 + math.cos(r) * (.204 + out) * shrink))
    grid = [[at(a, v / 9) for v in range(10)] for a in range(-81, 82, 9)]
    out, back = k.shell(grid, .012)
    h.add(out, lambda co: blend("3A0A10", "3A0A10", 0) if abs(co.x) < .075 and -.116 < co.y < -.076 else blend("F2503A", RED, smoothstep(-.02, -.16, co.y)))
    h.add(back, INK)
    for q in (-1, 1):
        # Lit eyes under the brim, and a brow line cut in gold.
        eye = [(.018, -.014), (.056, -.018), (.108, .010), (.114, .030), (.062, .020), (.022, .010)]
        h.add(k.plate([(x * q, y) for x, y in eye[::q]], .014, .003), "core", tr(0, .040, .182) @ rot(y=22 * q), flat=True)
        roll = curve([Vector((q * .012, -.062, .222)), Vector((q * .062, -.066, .216)), Vector((q * .122, -.092, .182)), Vector((q * .150, -.150, .138))], 3)
        m = len(roll) - 1
        h.add(vm.tube(roll, .02, 6, [lerp(.025, .004, (i / m) ** 1.3) for i in range(m + 1)]), IVORY)
        for x in (.018, .046):
            h.add(vm.tube([(q * x, -.090 + (.0 if x < .03 else .004), .204 - x * .25), (q * x, -.112 - (.016 if x > .03 else 0), .210 - x * .25)], .008, 5, [.0085, .002]), BRIGHT + "m")
    # The beard under the chin.
    for x, ln in ((-.034, .070), (0, .100), (.034, .070)):
        h.add(vm.tube([(x, -.165, .166), (x * .9, -.165 - ln * .55, .180), (x * .5, -.165 - ln, .166)], .02, 6, [.018, .015, .002]), IVORY)


def crest(s):
    """The crescent, ridged down its middle, on a gold rising sun."""
    pen = s.on("_crest")
    n, rows = 24, []
    for i in range(n + 1):
        a = math.radians(lerp(-232, 52, i / n))
        t = abs(2 * i / n - 1)
        w = lerp(.078, .004, t ** 2.2)
        mid = Vector((math.cos(a) * .315 * (1 + .10 * t ** 3), .300 + math.sin(a) * (.300 if math.sin(a) < 0 else .40), .030 + .030 * t * t))
        d = Vector((math.cos(a), math.sin(a), 0))
        rows.append([mid + d * w * .5, mid + Vector((0, 0, .017 * (1 - t * .7))), mid - d * w * .5, mid - Vector((0, 0, .012 * (1 - t * .7)))])
    pen.add(c._skin(rows), BRIGHT + "m", flat=True)
    pen.add(turned([(0, -.012), (.052, -.010), (.050, .008), (.030, .020), (0, .024)], 14), GOLD + "m", tr(0, .010, .052) @ rot(x=90))
    rays = vm.merge(*[vm.moved(vm.slab([(-.012, .05), (.012, .05), (0, .100)], .010, 0), rot(z=a)) for a in (-60, -30, 0, 30, 60)])
    pen.add(rays, GOLD + "m", tr(0, .010, .046))


def cape(s):
    pen = s.on("_cape", c.cloak_rule(s.b, "_cape"), like="torso")
    cl = c.Cloak(top=.690, length=1.36, w0=.235, w1=.490, back=.215, sweep=.20, wrap=.135, folds=4, deep=.020, hem=lambda u: 1 - .05 * abs(math.sin(u * 5.5)))
    out, lining = cl.cloth()
    pen.add(out, lambda co: blend("C0242E", "5E0E18", smoothstep(.45, -.72, (s.b.mat("torso").inverted() @ s.b.mat("_cape") @ Vector(co)).y)))
    pen.add(lining, INK)
    pen.add(vm.tube(cl.edge(.985), .008, 5), GOLD + "mn")
    pen.add(cl.strip(.80, .826), "team")
    pen.add(cl.badge(c.maple(), .165, .40), BRIGHT)
    pen.add(vm.tube([cl.at(math.sin(a) * .215 / .49 * 1.25, .385 - math.cos(a) * .215 / 1.36, .014) for a in [2 * math.pi * i / 28 for i in range(29)]], .0085, 5), BRIGHT + "n")


def swords(s):
    pen = s.on("_swords")
    for y, ln, r, tilt in ((.012, .60, .022, 0), (-.045, .44, .019, 8)):
        m = tr(.030 + (.014 if tilt else 0), y, .06) @ rot(x=-142 + tilt) @ rot(z=4)
        line = [Vector((0, ln * i / 8, -.07 * (i / 8) ** 2)) for i in range(9)]
        pen.add(vm.tube(line, r, 8, [r * 1.05] * 8 + [r * .85]), RED_D if tilt else INK, m)
        for t in (1, 5, 7):
            pen.add(vm.torus(r * 1.08, .007, 9, 4), GOLD + "m", m @ tr(*line[t]))
        grip = m @ rot(x=180)
        pen.add(vm.lathe([(.048, 0), (.054, .006), (.048, .014)], 14), GOLD + "m", grip)
        c.hilt(pen, grip @ tr(0, .014, 0), .17 if not tilt else .13, .0185, RED if tilt else IVORY, INK, GOLD + "m", 4)
    pen.add(vm.tube(curve([Vector((-.030, .010, -.06)), Vector((.045, -.060, -.05)), Vector((.030, -.160, -.035)), Vector((.040, -.230, -.04))], 2), .010, 5), SILK)


def saw(s):
    """The long blade: a gold guard on the gauntlet, dark steel, a lit edge."""
    pen = s.on("arm_r")
    m = tr(-.010, -.560, -.010) @ rot(y=45) @ rot(z=180)
    pen.add(vm.lathe([(.090, -.05), (.112, -.03), (.112, .02), (.070, .055), (.062, .10)], 14), RED, m)
    pen.add(vm.lathe([(.120, .090), (.130, .100), (.130, .112), (.118, .122)], 18), GOLD + "m", m)
    pen.add(vm.lathe([(.040, .12), (.044, .125), (.040, .19), (.036, .195)], 10), BRIGHT + "m", m)
    steel, lit = c.blade(.88, .105, .026, .10)
    at = m @ tr(0, .115, 0)
    pen.add(steel, STEEL + "m", at)
    pen.add(lit, "var:_blade_mat", at)
    # The temper line, and a groove down the steel.
    for q in (-1, 1):
        wave = [Vector((q * .0125, .10 + .055 * i, -.10 * ((.10 + .055 * i) / .88) ** 2 + .015 + .007 * (-1) ** i)) for i in range(13)]
        pen.add(vm.tube(wave, .0035, 3), IVORY + "n", at)


def build(b):
    s = Skin(b, __file__)
    s.body(drop=list(range(10, 32)) + list(range(36, 60)) + list(range(64, 83)) + list(range(122, 143)) + [148, 149, 150, 151, 152] + list(range(153, 163)) + list(range(163, 196)) + [201, 202, 206, 210, 237, 238])
    plates(s)
    skirt(s)
    shoulder(s, 1)
    shoulder(s, -1)
    helmet(s)
    mask(s)
    crest(s)
    cape(s)
    swords(s)
    saw(s)
    s.light("arm_l", (.075, -.40, .0), .07, (0, -90, 0), .03)
