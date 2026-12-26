"""Lunar Moth (Deep Space): Wane.

A luna moth in place of the navigator: four pale green wings with a maroon
leading edge and staring moons for eyespots (`_wing_l`, `_hind_l` and the right
ones), long twisted tails in three joints (`_tail_l[0..2]`, `_tail_r[0..2]`),
gold combed feelers (`_feeler_l`, `_feeler_r`), a collar of white fur over long
feathers (`_collar`), and her coat turned into a white gown with green petals.
Her halo (`_halo`, posed by her abilities) is a thin crescent moon.
"""

import math

import vm
from skinkit import Skin
from skins import _night_wings as nw
from vm import Vector, lerp, rot, smoothstep, tr
from voyagers import o6kit as k

WHITE, PEARL, MINT = "FFFFFF", "E9F6F0", "BFEBDD"
AQUA, JADE, DEEP = "8FD6C6", "4FA596", "1E5A58"
GOLD, MAROON, ROSE = "E3C878", "6E2A48", "D98AA6"
FURS = [("D6E6E0", WHITE), ("C2DCD4", "F6FFFB"), ("E2E8EE", WHITE)]


def head(s):
    h = s.on("head")
    # White fur over the top of the helmet and down the nape.
    h.add(vm.moved(vm.ellipsoid(.128, .080, .136, 14, 6), tr(0, .092, -.026)), k.fade("C2DCD4", WHITE, .03, .16, 1))
    nw.ruff(h, [(.150, .060, .066, 8, .085, .042, -30, 0, 360, -.026), (.112, .104, .112, 11, .092, .046, 8, 0, 360, -.026), (.050, .118, .122, 9, .100, .048, 36, 80, 280, -.020), (-.020, .116, .120, 8, .100, .048, 48, 88, 272, -.016)], FURS, 2)
    # A diadem: a small moon and its two crescents on a gold band.
    h.add(vm.moved(vm.band(-.007, .007, .136, .144, 2, .008, 26), tr(0, .078, -.018) @ rot(x=-10)), GOLD + "m")
    m = tr(0, .104, .136) @ rot(x=-10)
    h.add(vm.moved(vm.ellipsoid(.024, .024, .012, 14, 8), m), "var:_eye_mat")
    h.add(vm.torus(.029, .0050, 18, 5), GOLD + "m", m @ rot(x=90))
    for side in (-1, 1):
        h.add(crescent(.021, .0085), GOLD + "m", tr(.050 * side, .098, .124) @ rot(y=22 * side) @ rot(z=0 if side > 0 else 180), flat=True)
        name = "_feeler_l" if side > 0 else "_feeler_r"
        nw.feeler(s.on(name), [(0, 0, 0), (.030, .080, .020), (.080, .165, .016), (.150, .230, -.012), (.215, .262, -.050)], side, .0110, 10, .092, ("D8B458", "FFF6D0"), first=.16)
        h.add(vm.ellipsoid(.019, .016, .019, 8, 6), GOLD + "m", tr(.050 * side, .132, .060))


def crescent(r, thick):
    """A crescent moon in the XY plane, open toward +X."""
    out = [(r * math.cos(a), r * math.sin(a)) for a in (math.radians(48 + 264 * i / 16) for i in range(17))]
    inn = [(r * .34 + r * .80 * math.cos(a), r * .80 * math.sin(a)) for a in (math.radians(294 - 228 * i / 14) for i in range(15))]
    return k.plate(out + inn, thick, thick * .25)


def halo(s):
    """Her halo: a crescent lying flat, its horns to the front, and twelve
    small stars, so that the ring still reads when her spells open it."""
    h = s.on("_halo")
    n = 36
    ring = lambda r: [Vector((r * math.sin(a), 0, r * math.cos(a))) for a in (math.radians(16 + 328 * i / n) for i in range(n + 1))]
    h.add(vm.tube(ring(.224), .012, 6, [.002 + .013 * math.sin(math.pi * i / n) ** .8 for i in range(n + 1)]), "var:_halo_mat", rot(x=10))
    h.add(vm.tube(ring(.190), .003, 4), "var:_halo_mat", rot(x=10))
    for i in range(12):
        l = .040 if i % 3 == 0 else .022
        h.add(vm.moved(vm.ellipsoid(.008, .004, l, 4, 4), tr(0, 0, .252)), "var:_halo_mat", rot(x=10) @ rot(y=30 * i), flat=True)


def collar(s):
    c = s.on("_collar", like="torso")
    # Long feathers, then a plump white collar over their roots.
    for q, (y, rx, rz, n, l, out) in enumerate(((.690, .190, .138, 13, .300, 17), (.725, .170, .125, 12, .215, 27))):
        for i in range(n):
            a = 360 * (i + .5 * q) / n
            g = math.radians(a)
            paint = nw.plume(l, WHITE, (AQUA, MINT)[q], None, .30)
            m = nw.hang((math.sin(g) * rx, y, math.cos(g) * rz), a, out)
            if q:
                nw.soft(c, nw.feather(l, .100, nw.POINT, .012), paint, m)
            else:
                c.add(nw.feather(l, .100, nw.POINT, .012), paint, m)
    c.add(vm.loft([(.690, .150, .112, 2.1), (.725, .205, .160, 2.1), (.765, .190, .158, 2.1), (.795, .125, .118, 2.1)], 20, cap0=.2, cap1=None), k.fade("C6DAD6", WHITE, .69, .78, 1))
    nw.ruff(c, [(.790, .112, .104, 12, .105, .052, -8, 0, 360), (.755, .158, .128, 14, .120, .058, 18, 0, 360), (.715, .168, .130, 14, .120, .056, 44, 0, 360)], FURS, 4)


# ------------------------------------------------------------------ the wings

FORE = [(.02, .06), (.20, .26), (.40, .42), (.57, .50), (.665, .47), (.625, .34), (.555, .18), (.47, .04), (.30, -.05), (.12, -.08), (.0, -.04)]
HIND = [(.03, .02), (.22, .05), (.38, .00), (.430, -.14), (.385, -.30), (.285, -.420), (.215, -.445), (.150, -.400), (.090, -.27), (.03, -.12), (.0, -.03)]
WAVE = [(0, WHITE), (.22, "F2FFFA"), (.50, MINT), (.70, "A4E0D0"), (.76, "6DB9AA"), (.80, "D8F7EC"), (.93, AQUA), (1.0, JADE)]


def silk(edge):
    cols = [(v, k.srgb(c)) for v, c in WAVE]
    dark, rose = k.srgb(MAROON), k.srgb(ROSE)

    def paint(u, v):
        w = v + .022 * math.sin(u * 27)
        c = cols[0][1]
        for (a, p), (b, q) in zip(cols, cols[1:]):
            if w >= a:
                c = p + (q - p) * smoothstep(a, b, w)
        if edge:    # the leading edge of the fore wings
            c = c + (rose - c) * smoothstep(.13, .07, u)
            c = c + (dark - c) * smoothstep(.075, .045, u)
        return Vector(c)
    return paint


def moon(w, u, v, r, turn):
    """An eyespot like a moon: a gold ring, a green sea, a dark crescent."""
    w.disc(u, v, 0, r * 1.16, MAROON + "n", .003, .86, turn=turn, n=18)
    w.disc(u, v, 0, r, "F3DE92" + "n", .005, .86, turn=turn, n=18)
    w.disc(u, v, 0, r * .70, DEEP + "n", .007, .86, turn=turn, n=14)
    w.disc(u, v, 0, r * .50, "D9FFE9g", .009, .86, turn=turn, n=14)
    w.disc(u, v, 0, r * .38, "2C7A74" + "n", .011, .86, turn=turn, n=12, shift=(r * .10, r * .06))


def ribbon(length, wide, twist, first=False, last=False):
    """One joint of a tail along -Y: `wide` its half widths, `twist` in
    degrees at both ends. Its ends lap into the neighbors."""
    rows = []
    n = 5
    for i in range(n + 1):
        t = i / n
        y = -length * (t if first else lerp(-.06, 1, t))
        w = lerp(wide[0], wide[1], smoothstep(0, 1, t))
        if last:
            w = [.034, .040, .052, .060, .048, .010][i]
        g = math.radians(lerp(*twist, t))
        x = .012 * math.sin(math.pi * t)
        rows.append((y, w, g, x))

    def side(z):
        return [[Vector((x + (w * q) * math.cos(g) - z * math.sin(g), y, (w * q) * math.sin(g) + (z + .008 * (1 - q * q) * (1 if z > 0 else 0)) * math.cos(g))) for q in (-1, 0, 1)] for y, w, g, x in rows]
    return nw.closed(side(.0045), side(-.0045))


def wings(s):
    for side in (1, -1):
        f = nw.Wing(FORE, (0, 0), cup=.07, veins=6, pleat=.006, scallop=.03)
        f.build(s.on("_wing_l" if side > 0 else "_wing_r"), side, rot(y=14) @ rot(x=-4), silk(True), [.02, .22, .50, .70, .76, .80, .93, 1.0], 24)
        f.spar(.018, MAROON, .0, tip=.35)
        for u in (.20, .36, .52, .68, .82):
            f.vein(u, .05, .96, .0045, "8CCBBBn")
        moon(f, .40, .60, .058, 25)
        f.strip(.850, .878, .12, .84, "team", 18)
        h = nw.Wing(HIND, (0, 0), cup=.05, veins=5, pleat=.006, scallop=.0)
        h.build(s.on("_hind_l" if side > 0 else "_hind_r"), side, rot(y=18) @ tr(0, 0, -.022), silk(False), [.02, .28, .52, .70, .76, .80, .93, 1.0], 21)
        for u in (.20, .38, .66, .80):
            h.vein(u, .05, .95, .0040, "8CCBBBn")
        moon(h, .36, .56, .046, -35)
        h.strip(.850, .880, .14, .46, "team", 12)
        # The tails.
        row = "_tail_l" if side > 0 else "_tail_r"
        for i, (wide, twist) in enumerate((((.066, .040), (0, 34)), ((.040, .034), (34, 96)), ((.034, .05), (96, 170)))):
            p = s.on("%s[%d]" % (row, i))
            a, b_ = [(MINT, AQUA), (AQUA, "D9A9C0"), ("D9A9C0", "F6E7A6")][i]
            bm = ribbon(.25, wide, twist, i == 0, i == 2)
            if i == 0:  # up into the wing
                vm.moved(bm, tr(0, .035, 0) @ vm.scl(1, 1.14, 1))
            p.add(vm.moved(bm, vm.scl(side, 1, 1)), k.fade(b_, a, -.25, .0, 1))


# ------------------------------------------------------------------ the gown

def gown(s):
    r = s.on("robe")
    # Long petals over the coat, open at the seams in front and behind.
    for i, a in enumerate((36, 64, 92, 120, 148, 212, 240, 268, 296, 324)):
        g = math.radians(a)
        l = (.64, .56)[i % 2]
        p = (math.sin(g) * .182, .030, math.cos(g) * .145)
        low, high = (("CFF3E6", "5DB5A4"), (WHITE, "A9E4D5"))[i % 2]
        out = 15 + 3 * abs(math.cos(g))
        r.add(nw.feather(l, .165, nw.ROUND, .030, cup=.20, ridge=.05), nw.plume(l, low, high, None, .15), nw.hang(p, a, out))
    # Cuffs of white fur.
    for name in ("arm_l", "arm_r"):
        a = s.on(name)
        nw.ruff(a, [(-.395, .052, .056, 8, .076, .040, 40, 0, 360)], FURS, 6)


def build(b):
    s = Skin(b, __file__)
    s.design["hide"] = ["_mantle", "_case", "_sextant"]
    cloth = k.fade(JADE, WHITE, -.80, -.30, 1)
    lining = k.fade(DEEP, "2F7F78", -.80, .0, 1)

    def change(p):
        i = p["i"]
        if i in (83, 105):
            p["color"] = cloth
        elif i in (84, 106):
            p["color"] = lining
        elif i == 1:
            p["color"] = k.fade(JADE, PEARL, -.14, .10, 1)
        elif 90 <= i <= 104 or 112 <= i <= 126:
            p["color"] = lambda co: tuple(k.srgb("FFF2B4"))
        elif i in (45, 143, 156):
            p["color"] = lambda co: tuple(k.srgb(PEARL))
    s.body(drop=["@_halo", *range(27, 45), *range(4, 15), 50, 51, 52, 61, 62, 63, 46, 47, 48, 49, 53, 64, 58, 60, 69, 71, 73, 74, 75], change=change)
    head(s)
    halo(s)
    collar(s)
    wings(s)
    gown(s)
