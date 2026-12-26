"""Dragonfly, a skin for Beepis: four veined glass wings, a jewel green
lacquered shell, goggles cut like compound eyes and a long jointed tail."""

import math

import vm
from skinkit import Skin
from vm import Vector, lerp, rot, tr
from voyagers import o6kit as k

from skins import _wild as w

JADE, DEEP, TEAL, LIME, NIGHT, BLUE = "28C492", "128066", "4AECC4", "B8F87A", "12302E", "2A7EC0"


def lacquer(low=DEEP, mid=JADE, high="5AF0C0", y0=-.1, y1=.1, axis=1):
    """A beetle's shine: dark below, green, then a blue edge that turns with the shape."""
    lo, hi = y0, y1

    def color(co):
        t = (co[axis] - lo) / (hi - lo)
        c = w.ramp((low, mid, high), t)
        return w.blend(c, w.rgb(BLUE), .35 * max(0, math.sin(co[0] * 38 + co[2] * 27)))
    return color


def wings(s):
    """Upper left, upper right, lower left, lower right, each at its root."""
    for i, (q, length, chord, up) in enumerate(((1, 1.02, .27, 24), (-1, 1.02, .27, 24), (1, .92, .30, -7), (-1, .92, .30, -7))):
        p = s.on("_wings[%d]" % i)
        m = rot(y=14 * q) @ rot(z=up * q)
        glass, veins, mark, tip = w.wing(length, chord, q, .02 if up > 0 else -.03)
        p.add(glass, "BFFFF0c", m)
        w.bare(p, veins, lambda co: w.ramp(("5AF0C0", JADE, "0E6A5A"), abs(co[0]) / length), m)
        p.add(tip, "0E6A5A", m)
        p.add(mark, "team", m, flat=True)
        # The root: a lacquered knuckle and the muscle that beats it.
        p.add(vm.ellipsoid(.052, .040, .036, 7, 4), lacquer(y0=-.04, y1=.04), m @ tr(.035 * q, 0, 0))
        p.add(vm.torus(.030, .009, 10, 3), LIME, m @ tr(.075 * q, .0, .004) @ rot(z=90))


def eye(p, q):
    """A compound eye: hundreds of flat facets, a false pupil that glows."""
    m = tr(.098 * q, .058, .018) @ rot(z=-20 * q) @ rot(y=16 * q)

    def color(co):
        t = (co[1] + .13) / .26
        c = w.ramp(("3A1A6A", "B02A7A", "F25A8A", "FFC08A"), t)
        n = math.sin(co[0] * 160) * math.sin(co[1] * 150) * math.sin(co[2] * 160)
        return w.blend(c, w.rgb("FFE8F0"), .30 * max(0, n * 2))
    p.add(vm.ellipsoid(.108, .132, .122, 11, 7), color, m, flat=True)
    p.add(vm.moved(vm.torus(.112, .013, 18, 4), vm.scl(1, 1, 1.18)), lacquer(y0=-.02, y1=.02), m @ rot(z=90) @ tr(0, -.030 * q, -.018))
    # Bright hexagons where the light catches it.
    for a, b, r in ((22, 18, .018), (4, 30, .013), (38, 34, .012), (14, 2, .009)):
        d = Vector((math.sin(math.radians(a * q)) * math.cos(math.radians(b)), math.sin(math.radians(b)), math.cos(math.radians(a * q)) * math.cos(math.radians(b))))
        at = Vector((d.x * .108, d.y * .132, d.z * .122))
        p.add(vm.cylinder(r, r * .9, .006, 6), "FFE2ECg", m @ k.place(at, d) @ rot(x=90), flat=True, ao=False)


def head(s):
    g = s.on("_goggles")
    for q in (-1, 1):
        eye(g, q)
        # Short feelers over the brow.
        g.add(w.rope([(.026 * q, .125, .098), (.050 * q, .175, .150), (.085 * q, .200, .215)], .0085, .003, 3), NIGHT)
        g.add(vm.ellipsoid(.0085, .0085, .0085, 5, 3), "B8FFE8g", tr(.085 * q, .200, .215))
    # The bridge between the eyes, with three small eyes of its own.
    g.add(k.shard([(x * q, y, z) for q in (-1, 1) for x, y, z in ((.034, .150, .02), (.026, .125, .122), (.018, .035, .150), (.020, .020, .120), (.030, .165, -.06))], .006), lacquer(y0=.02, y1=.16), flat=True)
    for x, y, z in ((0, .118, .134), (-.017, .143, .096), (.017, .143, .096)):
        g.add(vm.ellipsoid(.0115, .0115, .009, 6, 3), "FFF0C0g", tr(x, y, z))
    g.add(vm.band(-.012, .024, .168, .200, 2.1, .014, 20, 0, -.060), NIGHT, rot(x=-6))
    # Mandible plates either side of the breather.
    t = s.on("_torso")
    for q in (-1, 1):
        t.add(k.shard([(x * q, y, z) for x, y, z in ((.030, .765, .175), (.085, .775, .150), (.110, .745, .110), (.040, .715, .170), (.030, .755, .205), (.075, .755, .180), (.036, .722, .195))], .006), lacquer(y0=.71, y1=.78), flat=True)


def dome(rx, ry, rz, edge=0.0, n=9):
    """A smooth plate: the top of an ellipsoid with a rolled rim."""
    g = [[(rx * math.cos(a) * math.sin(b), ry * math.sin(a), rz * math.cos(a) * math.cos(b)) for a in (math.radians(lerp(edge, 88, j / 3)) for j in range(4))] for b in (2 * math.pi * i / n for i in range(n + 1))]
    out, back = w.sheet(g, (0, 1, 0), .010)
    return vm.merge(out, back), vm.tube([r[0] for r in g], .009, 4)


def shell(s):
    t = s.on("_torso")
    # Shoulders: three lapped plates that end in a point.
    for q in (-1, 1):
        for i in range(3):
            m = tr((.205 + .040 * i) * q, .640 - .045 * i, -.004) @ rot(z=-(22 + 19 * i) * q)
            plate, rim = dome(.105 - .008 * i, .070 - .006 * i, .135 - .012 * i, -8)
            t.add(plate, lacquer(y0=0, y1=.07), m)
            t.add(rim, LIME if i == 2 else DEEP, m)
        # The wing case: two long plates down his back, the wings between them.
        g = [[Vector(((.030 + .115 * u * math.sin(math.pi * (.25 + .62 * v))) * q, .70 - .47 * v, -.205 - .055 * math.sin(math.pi * u) * math.sin(math.pi * v) - .02 * v)) for v in [j / 7 for j in range(8)]] for u in [i / 5 for i in range(6)]]
        out, back = w.sheet(g, (0, 0, -1), .016)
        t.add(out, lacquer(y0=.22, y1=.70))
        t.add(back, DEEP)
        t.add(vm.tube([r + Vector((0, 0, -.004)) for r in g[-1]], .008, 4), LIME)
    # The team's light runs down between them.
    t.add(k.block(.050, .40, .022, .006), NIGHT, tr(0, .470, -.268), flat=True)
    t.add(k.block(.028, .37, .022, .005), "team", tr(0, .470, -.276), flat=True)
    # The breast: a keel of three plates, a jewel in the top one.
    for i, (y, wd, h) in enumerate(((.590, .245, .15), (.465, .205, .13), (.360, .160, .11))):
        pts = [(x * q, yy, z) for q in (-1, 1) for x, yy, z in ((wd * .5, y + h * .42, .128), (wd * .42, y - h * .30, .128), (.0, y - h * .62, .135), (wd * .30, y + h * .40, .176), (.0, y - h * .36, .192), (.0, y + h * .30, .200))]
        t.add(k.shard(pts, .008), lacquer(y0=y - h * .6, y1=y + h * .5), flat=True)
    t.add(k.shard([(0, .034, 0), (0, -.034, 0), (.026, 0, 0), (-.026, 0, 0), (0, 0, .020), (0, 0, -.02)], .003), "B8FFE8g", tr(0, .600, .200), flat=True)
    # Hooks along the shins and forearms.
    for node, q in (("_leg_l", 1), ("_leg_r", -1)):
        p = s.on(node)
        for i in range(3):
            p.add(vm.moved(vm.tube([(0, 0, 0), (.030, .012, 0), (.050, .040, 0)], .012, 4, [.013, .010, .002]), vm.scl(q, 1, 1)), DEEP, tr(.060 * q, -.56 - .068 * i, -.01))
        plate, rim = dome(.074, .045, .085, -5)
        p.add(plate, lacquer(y0=0, y1=.045), tr(0, -.455, .045) @ rot(x=72))
        p.add(rim, LIME, tr(0, -.455, .045) @ rot(x=72))
    for node, q in (("_fore_l", 1), ("_fore_r", -1)):
        p = s.on(node)
        for i in range(3):
            p.add(vm.moved(vm.tube(w.smooth([(0, 0, 0), (.024, .010, 0), (.040, .034, 0)], 2), .010, 4, [.011, .010, .008, .005, .002]), vm.scl(q, 1, 1)), DEEP, tr(.045 * q, -.07 - .055 * i, -.01))


TAIL = [(0, .20, -.17), (0, .150, -.33), (0, .070, -.48), (0, -.020, -.62), (0, -.095, -.77)]
END = (0, -.140, -.95)


def tail(s):
    """The abdomen: five joints, each the pivot of all that follow."""
    stops = TAIL + [END]
    for i in range(5):
        p = s.on("_tail[%d]" % i)
        a, b = Vector(stops[i]), Vector(stops[i + 1])
        d = b - a
        l, r = d.length, lerp(.082, .043, i / 4)
        r1 = lerp(.082, .040, (i + 1) / 5)
        m = Vector((0, 0, 0)), d
        f = w.aim(*m) @ rot(x=90)
        p.add(vm.lathe([(r * .72, -.015), (r, .02), (r * 1.04, l * .35), (r1 * .92, l * .80), (r1 * .74, l + .01)], 12), lacquer(DEEP if i % 2 else "0E5A8A", JADE if i % 2 else TEAL, LIME, .0, l, 1), f)
        p.add(vm.torus(r * 1.0, .011, 12, 3), NIGHT, f @ tr(0, .022, 0))
        if i in (1, 3):
            p.add(vm.torus(r * 1.06, .010, 14, 3), "team", f @ tr(0, l * .36, 0))
        # A pair of bright marks on the back of every joint.
        for q in (-1, 1):
            p.add(vm.ellipsoid(.013, .026, .010, 5, 3), "8AFFD8g", f @ rot(y=180 + 38 * q) @ tr(0, l * .62, lerp(r, r1, .62) * .98))
    p = s.on("_tail[4]")
    d = Vector(END) - Vector(TAIL[4])
    for q in (-1, 1):
        f = tr(*d)
        p.add(w.rope([(0, 0, .02), (.028 * q, .005, -.03), (.034 * q, .012, -.085), (.012 * q, .020, -.125)], .017, .005, 4), NIGHT, f)


def build(b):
    s = Skin(b, __file__)
    s.body(drop=[65, 66, 90, 91, "@_antenna", 7, 36, 5, 34, 270, 271, 272, 273, 274, 275, 280, 281, 292, 293, 294, 295, 9, 26, 28, 38, 46, 48, 53, 55, 57, 62, 64, 69] + list(range(75, 89)))
    wings(s)
    head(s)
    shell(s)
    tail(s)
