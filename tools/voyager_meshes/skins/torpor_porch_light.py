"""Porch Light (Orbit): Torpor, who found the lamp. A big pleated shade worn as a
collar with a warm bulb glowing under her chin, wings printed like lamp cloth and
hung with fringe, and a brass pull chain where the vault key was.
"""

import math

import vm
from skinkit import Skin
from skins import _night_wings as nw, _sails as sl, _silk as sk
from vm import Vector, lerp, rot, scl, smoothstep, tr
from voyagers import o6kit as k

CLOTH, CLOTH_D, AMBER = "FFEBC2", "E8B56C", "D98E3A"
PRINT, PRINT_HI, BROWN = "9A5A2C", "C98544", "4E2E1C"
BRASS, GLOWING = "D9AE58m", "FFD98Ag"


def shade(s):
    t = s.on("torso")
    rows = [(.660, .150, .150), (.600, .222, .218), (.500, .300, .292), (.400, .376, .364)]
    n = 26

    def at(a, q, lift=0.0):
        x = q * 3
        i = min(int(x), 2)
        y, rx, rz = (lerp(b, c, x - i) for b, c in zip(rows[i], rows[i + 1]))
        f = 1 + (.075 - .020 * q) * (1 if a % 2 == 0 else -1)          # knife pleats
        g = 2 * math.pi * a / (2 * n)
        return Vector((math.sin(g) * (rx * f + lift), y, math.cos(g) * (rz * f + lift)))
    g = [[at(a, j / 6) for j in range(7)] for a in range(2 * n + 1)]
    hot, warm, edge = nw.hexes("FFF6D6"), nw.hexes("FFD48A"), nw.hexes("D98E3A")

    def paint(co):       # lit from inside, warmest where the bulb sits
        q = smoothstep(.66, .40, co[1])
        near = smoothstep(.10, .34, co[2]) * .5
        c = nw.mix(nw.mix(hot, warm, smoothstep(0, .55, q)), edge, smoothstep(.45, 1.0, q) * (1 - near))
        return tuple(c)
    for bm in k.shell(g, .008):
        t.add(bm, paint)
    # Brass wire at the top, a sewn border and bead fringe below.
    t.add(vm.tube([at(a, 0) * 1.0 + Vector((0, .004, 0)) for a in range(0, 2 * n + 1)], .010, 5), BRASS)
    t.add(vm.tube([at(a, 1.0, .002) for a in range(0, 2 * n + 1)], .0125, 5), BROWN)
    t.add(k.shell([[at(a, q, .008) for q in (.845, .905)] for a in range(2 * n + 1)], .006)[0], "team")
    for a in range(1, 2 * n, 2):
        p = at(a, 1.0) + Vector((0, -.012, 0))
        ln = .062 if a % 2 else .050
        t.add(vm.tube([p, p + Vector((0, -ln, 0))], .0062, 4), CLOTH_D + "n")
        if a % 2:
            t.add(vm.ellipsoid(.0125, .016, .0125, 6, 5), AMBER + "n", tr(*(p + Vector((0, -ln - .012, 0)))))
    # The bulb under her chin, its brass socket and the wire that holds it.
    c = Vector((0, .590, .285))
    bulb = [(.001, .076), (.030, .071), (.052, .052), (.060, .024), (.055, -.004), (.040, -.030), (.028, -.050), (.026, -.062)]
    m = tr(*c) @ rot(x=30)
    t.add(vm.lathe(bulb[::-1], 18), "FFF0C4g", m)
    t.add(vm.lathe([(.030, -.100), (.034, -.090), (.034, -.062), (.030, -.056)], 14), BRASS, m)
    for y in (-.070, -.082):
        t.add(vm.torus(.0345, .0045, 14, 4), BRASS + "n", m @ tr(0, y, 0))
    t.add(vm.tube([m @ Vector((0, -.095, 0)), Vector((0, .470, .250)), Vector((0, .470, .06))], .012, 6), BRASS)
    for x in (1, -1):
        t.add(vm.tube(sk.smooth([m @ Vector((x * .030, -.075, 0)), Vector((x * .100, .590, .235)), Vector((x * .115, .655, .120))], 3), .0065, 5), BRASS)


def damask(w, x, y, size, turn=0.0):
    """One printed flower of the lamp cloth."""
    c, n = math.cos(math.radians(turn)), math.sin(math.radians(turn))
    go = lambda pts: [(x + size * (a * c - b * n), y + size * (a * n + b * c)) for a, b in pts]
    petal = [(0, 0), (.20, .22), (.22, .52), (0, .92), (-.22, .52), (-.20, .22)]
    for g, f in ((0, 1.0), (62, .78), (-62, .78), (124, .55), (-124, .55)):
        cc, nn = math.cos(math.radians(g)), math.sin(math.radians(g))
        w.cut(go([(f * (a * cc - b * nn), f * (a * nn + b * cc)) for a, b in petal]), PRINT + "n" if g % 124 else PRINT_HI + "n", .005)
    w.dot(*go([(0, .02)])[0], size * .16, CLOTH + "n", .008, 8)
    for e in (1, -1):     # curled stems
        w.cut(go([(e * .10, -.20), (e * .42, -.42), (e * .70, -.34), (e * .80, -.10), (e * .66, -.24), (e * .42, -.30)]), PRINT + "n", .005)


def wings(s):
    for i, side, kind, pen in sl.each(s):
        w = sl.Sail(sl.FORE if kind == 0 else sl.HIND, cup=.08, veins=9 if kind == 0 else 7, pleat=.007, scallop=.05, thick=.012)
        a = [nw.hexes(c) for c in ("FFD890", "FFEFCB", "F3CB88", "C97E36")]

        def tint(u, v, a=a):
            c = nw.mix(nw.mix(a[0], a[1], smoothstep(.05, .45, v)), a[2], smoothstep(.55, .85, v))
            return nw.mix(c, a[3], smoothstep(.86, 1.0, v))
        w.build(pen, side, tr(), tint, [.03, .25, .48, .68, .84, .93, 1.0], 37 if kind == 0 else 29)
        if kind == 0:
            for x, y, q, g in ((.64, .66, .175, -40), (.36, .36, .120, -40), (.84, .40, .105, -66), (.56, .92, .090, -20)):
                damask(w, x, y, q, g)
        else:
            for x, y, q, g in ((.50, -.42, .150, 215), (.26, -.18, .085, 230), (.70, -.20, .080, 250)):
                damask(w, x, y, q, g)
        w.strip(.878, .900, .06, .94, PRINT + "n", 30, lift=.012)
        w.strip(.915, .945, .16, .80, "team", 22, lift=.013)
        w.rimmed(.0135, BROWN, 40, 5)
        # Fringe along the outer and lower margin.
        us = [lerp(.44, .93, j / 19) for j in range(20)] if kind == 0 else [lerp(.28, .86, j / 17) for j in range(18)]
        for j, u in enumerate(us):
            p = w.at(u, 1.0)
            ln = .070 + .014 * (j % 2)
            pen.add(vm.moved(vm.tube([p, p + Vector((0, -ln, .004))], .0078, 4, [.007, .0095]), w.place), CLOTH_D + "n" if j % 2 else CLOTH + "n")
        # A brass clip where the cloth is hung.
        for z in (1, -1):
            pen.add(vm.ellipsoid(.080, .080, .018, 12, 5), BRASS, tr(.08 * side, .05 if kind == 0 else -.05, .012 * z))
            pen.add(vm.ellipsoid(.030, .030, .014, 8, 4), GLOWING, tr(.08 * side, .05 if kind == 0 else -.05, .030 * z))


def chain(s):
    """The pull chain in her hands: brass beads and an acorn."""
    p = s.on("_key")
    pts = sk.smooth([Vector((0, .02, -.02)), Vector((0, -.06, .012)), Vector((0, -.16, .015)), Vector((0, -.26, .010))], 6)
    for j, q in enumerate(pts):
        p.add(vm.ellipsoid(.0125, .0125, .0125, 6, 4), BRASS, tr(*q))
    e = pts[-1]
    p.add(vm.lathe([(.008, .004), (.022, -.010), (.034, -.022), (.034, -.032), (.028, -.036)], 12), BRASS, tr(*e))
    p.add(vm.lathe([(.029, -.034), (.030, -.056), (.022, -.078), (.008, -.090), (.001, -.094)], 12), PRINT, tr(*e))
    p.add(vm.moved(vm.torus(.030, .008, 16, 5), tr(0, .040, -.02) @ rot(x=90)), BRASS)


def trims(s):
    # Warm light caught on brass at the joints, and a small finial on her head.
    h = s.on("head")
    h.add(vm.lathe([(.036, .200), (.040, .212), (.018, .222), (.012, .238), (.024, .254), (.024, .268), (.010, .284), (.001, .296)], 12), BRASS, tr(0, 0, -.030))
    s.light("torso", (0, .300, -.330), .13, high=.05)
    for name in ("leg_l", "leg_r"):
        x = 1 if name == "leg_l" else -1
        q = s.on(name)
        for y, z in ((-.60, .010), (-.93, .050)):
            q.add(vm.moved(vm.torus(.036, .011, 14, 5), tr(.045 * x, y, z)), BRASS)


def build(b):
    s = Skin(b, __file__)
    s.body(drop=["wing", "key", 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13])
    shade(s)
    wings(s)
    chain(s)
    trims(s)
