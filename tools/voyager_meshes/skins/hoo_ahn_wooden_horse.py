"""The Wooden Horse (Deep Space): Hoo-Ahn.

A horse of sun-bleached planks, lashed with rope and studded with bronze, left
outside the gate with a ribbon on. Its square head hangs asleep over a short
barrel. When it wakes, the neck slides back along the spine, the chest swings
open like two small city gates and a long bronze barrel rolls out. Sealed clay
jars stand in a slot along its back, a bronze bowl lamp hangs beside the neck,
and there is a hatch in its belly that it would rather not talk about.
"""

import math
import random

import vm
from skinkit import Skin
from skins import _desert as desert
from skins import _islands as isle
from skins import _siege as g
from vm import Vector, lerp, rot, tr
from voyagers import o6kit as k

BRONZE, BRONZE_DK, BRONZE_LT = "BE8238", "7E5222", "E2B060"
ROPE, ROPE_DK, DARK, PIT = "E8DAB4", "A89468", "3A2817", "20140B"
CLAY, CLAY_DK, WAX = "B4613A", "8A4226", "F0E4C4"
F, B = .665, -.625
# The body's outline, half of it, from the belly to the spine.
HOOP = [(.38, -.125), (.50, .02), (.548, .20), (.545, .40), (.475, .585), (.335, .715), (.205, .775)]


def wood(axis, seed=0.0, dark=0.0):
    lo, hi = isle.mix("B08848", "6E4A24", dark), isle.mix("EBCF94", "B48648", dark)
    h = lambda c: "".join("%02X" % int(x * 255) for x in c)
    return isle.grain(h(lo), h(hi), 27, axis, seed)


def rope(p, path, r=.020, local=None, color=ROPE):
    p(vm.tube(isle.smooth(path, 3), r, 7), lambda co: isle.mix(ROPE_DK, color, .5 + .5 * math.sin((co[0] + co[1] * 1.3 + co[2]) * 130)), local, g.INKED, False)


def studs(p, spots, local=None, r=.017):
    p(vm.merge(*[vm.moved(vm.ellipsoid(r, r, r * .8, 6, 3), tr(*q)) for q in spots]), BRONZE_LT, local, g.METAL, False)


class Grown(g.Pen):
    """A pen that draws everything a bit larger, from its node outward."""

    def __init__(self, b, at, m):
        super().__init__(b, at)
        self.m = m

    def __call__(self, bm, color, local=None, role=g.PLAIN, flat=True, ao=True):
        super().__call__(bm, color, self.m @ local if local is not None else self.m, role, flat, ao)

    def lit(self, bm, role, local=None, flat=True):
        super().lit(bm, role, self.m @ local if local is not None else self.m, flat)


def ship(b):
    """The body: planks from belly to spine, as a shipwright would lay them."""
    p = g.Pen(b, "_hull")
    p(k.block(.72, .16, 1.10, .020), DARK, tr(0, -.045, .02), g.INKED)
    p(k.block(.90, .024, 1.20, .008), PIT, tr(0, .045, .02))
    rnd = random.Random(4)
    for s in (-1, 1):
        for i, (a, c) in enumerate(zip(HOOP, HOOP[1:])):
            d = Vector((c[0] - a[0], c[1] - a[1]))
            turn = math.degrees(math.atan2(d.y, d.x)) - 90
            mid = tr((a[0] + c[0]) / 2 * s, (a[1] + c[1]) / 2, 0) @ rot(z=turn * s) @ rot(y=90 * s)
            marks = []
            for _ in range(6):
                z, y, n = rnd.uniform(-.50, .50), rnd.uniform(-.38, .38) * d.length, rnd.uniform(.05, .13)
                if i == 3 and abs(z) < .28:
                    continue
                marks.append(vm.moved(k.bar(n, .007, .004), tr(z, y, .0235)))
            if marks:
                p(vm.merge(*marks), "8E6A3A", mid)
            gap = i == 3  # the row with the little door in it
            for z0, z1 in ((B, F),) if not gap else ((B, -.150), (.150, F)):
                z0, z1 = z0 + rnd.uniform(-.012, .008), z1 + rnd.uniform(-.008, .012)
                p(k.block(.046, d.length - .008, z1 - z0, .008), wood(2, i * 3.3 + s, .25 * (i % 2)), tr((a[0] + c[0]) / 2 * s, (a[1] + c[1]) / 2, (z0 + z1) / 2) @ rot(z=turn * s), g.INKED)
        # Ribs inside, seen when the chest stands open.
        for z in (-.30, .10, .45):
            p(vm.tube([(x * s * .93, y, z) for x, y in HOOP[1:]], .020, 5), DARK, None, g.PLAIN, False)
        # Two hoops of rope round everything, with a knot on each flank.
        for z in (-.505, .305):
            out = [(x * s * 1.045, y + (.022 if j > 3 else 0), z) for j, (x, y) in enumerate(HOOP)]
            rope(p, [(.20 * s, -.150, z)] + out, .022)
            rope(p, [(x, y, zz + .040) for x, y, zz in [(.20 * s, -.150, z)] + out], .022)
            p(vm.ellipsoid(.046, .056, .052, 9, 6), ROPE, tr(.585 * s, .16, z + .02), g.INKED, False)
        # Bronze along the foot.
        p(k.block(.024, .052, 1.27, .006), BRONZE, tr(.462 * s, -.055, .02) @ rot(z=-40 * s), g.METAL_I)
        studs(p, [(0, 0, z) for z in ()] or [(-.56 + .16 * i, 0, 0) for i in range(8)], tr(.488 * s, -.052, .02) @ rot(y=90 * s) @ rot(x=-0))
        # Team light: a long ribbon along each flank.
        m = tr(.552 * s, .10, .02) @ rot(y=90 * s) @ rot(x=-10)
        p(k.block(.60, .072, .022, .006), "2A2018", m @ tr(0, 0, .006))
        p.lit(k.block(.55, .040, .022, .004), "team", m @ tr(0, 0, .014))
        # The chest below the gates, and the same behind.
        for z, back in ((F, False), (B, True)):
            pts = [(.004, -.125, z), (.385, -.125, z), (.505, .02, z), (.540, .215, z), (.004, .215, z)]
            pts = [(x * s, y, q) for x, y, q in pts]
            m, _ = g.panel(p, pts if (s > 0) != back else pts[::-1], wood(0, 20 + s, .15), .05)
            studs(p, [((.06 + .10 * i) * s, .185, z + math.copysign(.004, z)) for i in range(5)])
            if back:
                g.strip(p, m, -.03 * s, .03, .20)
    # The spine: a cap at the rear, the slot for the jars, a cap, and an open
    # notch where the neck stands and the barrel comes through.
    for z0, z1, seed in ((B, -.475, 1), (-.170, .195, 2)):
        p(k.block(.44, .046, z1 - z0, .008), wood(2, 40 + seed), tr(0, .772, (z0 + z1) / 2), g.INKED)
    for z in (-.475, -.170):
        p(k.block(.42, .060, .036, .006), BRONZE, tr(0, .778, z), g.METAL_I)
    # The ribbon: one long bow of team light across its chest, tied in front.
    for s in (-1, 1):
        path = isle.smooth([(.030 * s, .075, F + .030), (.18 * s, .030, F + .034), (.36 * s, .055, F + .030), (.500 * s, .120, F + .014), (.560 * s, .135, F - .06), (.572 * s, .128, F - .20)], 3)
        p.lit(vm.ribbon(path, [Vector((.0, 0, 1)) if q.z > F else Vector((s, 0, .2)) for q in path], .062, .016), "team", None, False)
        loop = isle.smooth([(0, .075, F + .040), (.075 * s, .135, F + .058), (.140 * s, .110, F + .062), (.120 * s, .055, F + .060), (0, .070, F + .046)], 4)
        p.lit(vm.ribbon(loop, [Vector((0, .3, 1))] * len(loop), .046, .012), "team", None, False)
        p.lit(vm.ribbon([Vector((.012 * s, .06, F + .045)), Vector((.055 * s, -.02, F + .055)), Vector((.075 * s, -.105, F + .048))], [Vector((0, 0, 1))] * 3, .046, .012), "team", None, False)
    p(vm.ellipsoid(.034, .034, .024, 9, 6), BRONZE_LT, tr(0, .075, F + .062), g.METAL_I, False)


def gates(b):
    hole = g.round_hole(.215)
    for n, s in (("l", 1), ("r", -1)):
        # The chest: upright planks, two bronze straps and a ring to pull.
        p = g.Pen(b, "_front_" + n)
        at = g.side(g.FRONT, s)
        off = tr(*(-Vector(at)))
        edge = lambda x: .720 if x < .33 else lerp(.720, .440, (x - .33) / .17)
        for i in range(4):
            x0, x1 = .008 + .124 * i, .124 + .124 * i
            low = .225 if x0 > .215 else .44 + math.sqrt(max(.215 ** 2 - x0 ** 2, 0))
            low1 = .225 if x1 > .215 else .44 + math.sqrt(max(.215 ** 2 - x1 ** 2, 0))
            if i == 1:
                # This one has the hole's edge in it: split over and under.
                pts = [(x1, .225), (x1, edge(x1)), (x0, edge(x0)), (x0, low), (.155, .592), (.200, .520), (.2155, .44), (.200, .360), (.165, .302), (x0, .264), (x0, .225)]
            else:
                pts = [(x1, low1), (x1, edge(x1)), (x0, edge(x0)), (x0, low)]
            pts = [(x * s, y) for x, y in pts]
            p(vm.slab(pts if s > 0 else pts[::-1], .050, .007, 1), wood(1, 60 + i * 2 + s, .2 * (i % 2)), off @ tr(0, 0, F - .025), g.INKED)
        if s:
            pts = [(.008 * s, .225), (.119 * s, .225), (.119 * s, .258), (.008 * s, .228)]
            p(vm.slab(pts if s > 0 else pts[::-1], .050, .004, 1), wood(1, 70 + s), off @ tr(0, 0, F - .025), g.INKED)
        for x, w, y in ((.360, .27, .285), (.360, .24, .545)):
            p(k.block(w, .046, .016, .005), BRONZE, off @ tr(x * s, y, F + .004), g.METAL_I)
            studs(p, [((x + d) * s, y, F + .014) for d in (-.09, 0, .09)], off)
        p(vm.tube([tuple(Vector((x * s, y, F + .006)) - Vector(at)) for x, y in hole], .019, 7), BRONZE, None, g.METAL_I, False)
        p(vm.moved(vm.torus(.034, .008, 14, 5), off @ tr(.305 * s, .400, F + .016) @ rot(x=78)), BRONZE_LT, None, g.METAL, False)
        p(vm.ellipsoid(.018, .018, .014, 7, 5), BRONZE_DK, off @ tr(.305 * s, .435, F + .010), g.METAL, False)
        m = off @ tr(.180 * s, .688, F)
        g.strip(p, m, 0, 0, .15, .026)
        for y in (.285, .545):
            p(vm.cylinder(.026, .026, .09, 9), BRONZE_DK, off @ tr(.500 * s, y - .045, F - .010), g.METAL_I, False)
        # Behind: two shorter doors round the breech.
        p = g.Pen(b, "_rear_" + n)
        at = g.side(g.REAR, s)
        off = tr(*(-Vector(at)))
        pts = [(.545, .225, B), (.540, .42, B), (.475, .585, B), (.335, .715, B), (.200, .770, B), (.004, .770, B)] + [(x, y, B) for x, y in hole]
        pts = [(x * s, y, z) for x, y, z in pts]
        m, _ = g.panel(p, pts[::-1] if s > 0 else pts, wood(1, 80 + s, .1), .050, at)
        for x in (.12, .24, .36, .47):
            y0 = .235 if x > .215 else .44 + math.sqrt(.215 ** 2 - x ** 2) + .02
            p(k.bar(.008, max(edge(x) - y0, .02) + .02, .006), "6B4E2E", off @ tr(x * s, (y0 + edge(x) + .02) / 2, B - .001))
        p(k.block(.26, .046, .016, .005), BRONZE, off @ tr(.370 * s, .30, B - .004), g.METAL_I)
        studs(p, [((.37 + d) * s, .30, B - .014) for d in (-.09, 0, .09)], off)
        p(vm.tube([tuple(Vector((x * s, y, B - .006)) - Vector(at)) for x, y in hole], .019, 7), BRONZE, None, g.METAL_I, False)
        g.strip(p, off @ tr(.300 * s, .60, B) @ rot(y=180), 0, 0, .15, .026)
        # The little door in its flank.
        p = g.Pen(b, "_side_" + n)
        off = tr(*(-Vector(g.side(g.SIDE, s))))
        m = off @ tr(.510 * s, .4925, 0) @ rot(z=20.7 * s) @ rot(y=90 * s)
        p(k.block(.284, .180, .046, .008), wood(1, 90 + s, .45), m @ tr(0, 0, -.022), g.INKED)
        for y in (-.055, .055):
            p(k.block(.26, .026, .014, .004), BRONZE, m @ tr(0, y, .004), g.METAL_I)
        p(vm.ellipsoid(.020, .020, .016, 8, 5), BRONZE_LT, m @ tr(-.095 * s, 0, .012), g.METAL, False)


def beast(b):
    """The neck, the head and the tail."""
    p = g.Pen(b, "_neck")
    side = [(-.17, -.02), (.17, -.02), (.215, .10), (.215, .235), (.08, .295), (-.02, .27), (-.115, .14)]  # (z, y)
    for i, x in enumerate((-.072, 0, .072)):
        p(vm.slab([(-z, y) for z, y in side][::-1], .070 if i != 1 else .078, .008, 1), wood(1, 100 + i * 3, .15 * (i % 2)), tr(x, 0, 0) @ rot(y=90), g.INKED)
    p(k.block(.36, .050, .40, .010), wood(2, 110, .2), tr(0, .035, 0), g.INKED)
    p(k.block(.255, .034, .044, .006), BRONZE, tr(0, .135, .188), g.METAL_I)
    for s in (-1, 1):
        # Bronze pegs, and a rein.
        studs(p, [(-.06, .19, .112), (.10, .12, .112)] if s > 0 else [(.06, .19, .112), (-.10, .12, .112)], rot(y=90 * s), .020)
    # A mane of rope ends, thrown over to both sides.
    spine = isle.smooth([(0, .02, -.165), (0, .15, -.115), (0, .275, -.03), (0, .305, .075)], 4)
    rope(p, [tuple(q) for q in spine], .032)
    for i in range(8):
        q = spine[1 + i * (len(spine) - 2) // 8]
        s = 1 if i % 2 else -1
        rope(p, [(0, q.y + .020, q.z), (.085 * s, q.y + .020, q.z - .030), (.130 * s, q.y - .060, q.z - .050), (.128 * s, q.y - .150 - .02 * (i % 3), q.z - .040)], .021)

    big = vm.scl(1.24, 1.24, 1.24)
    p = Grown(b, "_head", big)
    # A square skull from three planks, a blunt nose, a carved mouth.
    prof = [(-.105, -.085), (.10, -.105), (.36, -.115), (.415, -.095), (.425, -.015), (.36, .020), (.13, .088), (-.03, .110), (-.105, .06)]
    for i, (x, t) in enumerate(((-.066, .058), (0, .076), (.066, .058))):
        q = [(-z, y * (1 if i == 1 else .93)) for z, y in prof][::-1]
        p(vm.slab(q, t, .009, 1), wood(2, 120 + i * 3, .18 * (i % 2)), tr(x, 0, 0) @ rot(y=90), g.INKED)
    for s in (-1, 1):
        m = tr(.0955 * s, 0, 0) @ rot(y=90 * s)
        to = lambda z, y: (-z * s, y, .002)
        # Mouth, nostril and the line of an eye asleep.
        p(vm.tube([to(.425, -.060), to(.34, -.066), to(.27, -.050)], .0065, 5), PIT, m, g.PLAIN, False)
        p(vm.ellipsoid(.018, .014, .008, 8, 4), PIT, m @ tr(*to(.375, -.015)), g.PLAIN, False)
        p(vm.tube([to(.045, .042), to(.070, .026), to(.105, .020), to(.140, .026), to(.160, .040)], .0085, 5), PIT, m, g.PLAIN, False)
        for z, d in ((.070, -.018), (.105, -.022), (.140, -.018)):
            p(vm.tube([to(z, .024), to(z + .008, .024 + d)], .0055, 4), PIT, m, g.PLAIN, False)
        # Bronze rings where the bridle ropes meet.
        for z, y in ((.225, -.030), (-.035, -.030)):
            p(vm.moved(vm.torus(.028, .008, 12, 5), m @ tr(*to(z, y)) @ rot(x=90)), BRONZE, None, g.METAL_I, False)
        rope(p, [(.102 * s, -.030, .225), (.103 * s, -.034, .10), (.102 * s, -.030, -.035)], .012)
        rope(p, [(.102 * s, -.030, -.035), (.100 * s, .060, -.060), (.040 * s, .122, -.045), (0, .124, -.045)], .012)
        rope(p, [(.102 * s, -.030, .225), (.096 * s, .040, .220), (.040 * s, .066, .215), (0, .068, .215)], .012)
        rope(p, [(.102 * s, -.030, .225), (.090 * s, -.115, .230), (0, -.124, .230)], .012)
        # Ears.
        q = Grown(b, "_ears", big)
        q(k.shard([(.058 * s + d * .030, y, z) for d in (-1, 1) for y, z in ((-.01, -.015), (-.01, .030))] + [(.070 * s, .105, -.055), (.066 * s, .040, -.030)], .005), wood(1, 130 + s, .3), None, g.INKED)
        e = Grown(b, "_eyes", big)
        e.lit(vm.ellipsoid(.018, .034, .046, 10, 7), "var:_lamp_mat", tr(.090 * s, 0, 0), False)
        e(vm.ellipsoid(.008, .022, .014, 7, 5), PIT, tr(.105 * s, 0, .010), g.PLAIN, False)
    p(k.block(.205, .030, .034, .006), BRONZE, tr(0, .090, .105) @ rot(x=14), g.METAL_I)

    p = g.Pen(b, "_tail")
    path = [(0, 0, .02), (0, .015, -.12), (0, -.04, -.30), (0, -.22, -.42), (0, -.44, -.44)]
    for i in range(3):
        a = math.radians(120 * i)
        rope(p, [(x + .026 * math.cos(a + j * 1.1), y + .010 * math.sin(a), z + .022 * math.sin(a + j * 1.1)) for j, (x, y, z) in enumerate(path)], .027)
    p(vm.moved(vm.cylinder(.052, .052, .060, 10, .006), tr(0, -.335, -.435) @ rot(x=4)), BRONZE, None, g.METAL_I, False)
    p(vm.moved(vm.cylinder(.060, .050, .050, 10, .006), tr(0, -.03, .0)), BRONZE, None, g.METAL_I, False)


def bronze_gun(b):
    q = g.Pen(b, "_tube_a")
    q(g.turned([(.104, .30), (.104, .97), (.116, .98), (.122, 1.01), (.116, 1.04), (.092, 1.045)], 18, cap0=False, cap1=False), BRONZE, None, g.METAL_I, False)
    q = g.Pen(b, "_tube_b")
    q(g.turned([(.084, .40), (.082, 1.27), (.098, 1.29), (.104, 1.33), (.104, 1.48), (.120, 1.55), (.142, 1.60), (.148, 1.63), (.142, 1.66), (.112, 1.66), (.078, 1.58)], 20, cap0=False, cap1=False), BRONZE, None, g.METAL_I, False)
    q(vm.merge(*[g.turned([(r, z - .020), (r + .013, z - .012), (r + .013, z + .012), (r, z + .020)], 18, cap0=False, cap1=False) for r, z in ((.083, .62), (.083, .88), (.083, 1.14), (.104, 1.36), (.104, 1.46))]), BRONZE_LT, None, g.METAL_I, False)
    q.lit(g.turned([(.099, 1.650), (.076, 1.59)], 14, cap0=False, cap1=False), "var:_heat_mat", None, False)
    q(g.turned([(.082, 1.575), (.002, 1.54)], 14, cap0=False, cap1=False), PIT, None, g.PLAIN, False)
    for i in range(3):
        # Sealed clay jars, waxed shut and tied.
        p = g.Pen(b, "_shells[%d]" % i)
        p(vm.lathe([(.026, .000), (.050, .030), (.056, .075), (.048, .115), (.026, .140), (.026, .160), (.036, .168)], 12), lambda co: isle.mix(CLAY_DK, CLAY, isle.cloud(co, 22, 1)), None, g.INKED, False)
        p(vm.lathe([(.038, .162), (.040, .172), (.030, .190), (.010, .196)], 10), WAX, None, g.PLAIN, False)
        p(vm.moved(vm.torus(.030, .008, 10, 5), tr(0, .150, 0)), ROPE, None, g.PLAIN, False)
        p(vm.lathe([(.0555, .062), (.0575, .070), (.0570, .084), (.0550, .088)], 12, cap0=False, cap1=False), WAX, None, g.PLAIN, False)


def bowl(b):
    """A bronze bowl lamp with a flame's light in it, hung in a hoop."""
    p = g.Pen(b, "_lamp")
    p(g.turned([(.020, -.145), (.050, -.135), (.105, -.085), (.140, -.010), (.152, .055), (.160, .066), (.160, .086), (.146, .090)], 18, cap1=False), BRONZE, None, g.METAL_I, False)
    p(g.turned([(.147, .088), (.128, .040), (.080, .000)], 18, cap0=False, cap1=False), BRONZE_DK, None, g.METAL, False)
    p.lit(vm.ellipsoid(.112, .112, .062, 16, 8), "var:_lamp_mat", tr(0, 0, .046), False)
    for a in range(0, 360, 90):
        p(vm.tube([(.150, 0, .078), (.090, 0, .118), (.0, 0, .128)], .008, 5), BRONZE_DK, rot(z=a + 45), g.METAL, False)
    p(vm.merge(*[g.turned([(r, z - .006), (r + .008, z), (r, z + .006)], 18, cap0=False, cap1=False) for r, z in ((.118, -.060), (.139, -.010))]), BRONZE_LT, None, g.METAL, False)
    p(g.pin(.020, .40, 8, .003), BRONZE_DK, None, g.METAL, False)


def under(b):
    p = g.Pen(b, "_hatch")
    for i in range(3):
        p(k.block(.118, .034, .44, .007), wood(2, 140 + i * 3, .3), tr(-.122 + .122 * i, 0, .22), g.INKED)
    for z in (.07, .37):
        p(k.block(.36, .020, .046, .005), BRONZE, tr(0, -.018, z), g.METAL_I)
    p = g.Pen(b, "_rope")
    path = [(.018 * math.sin(i * 1.7), -.92 * i / 8, .018 * math.cos(i * 1.7)) for i in range(9)]
    rope(p, path, .024)
    p(vm.merge(*[vm.moved(vm.ellipsoid(.042, .038, .042, 8, 5), tr(0, y, 0)) for y in (-.24, -.48, -.72, -.92)]), ROPE, None, g.INKED, False)


def legs(b):
    for i, s, hip, thigh, shin, foot in g.leg_pens(b):
        hip(vm.lathe([(.120, -.13), (.150, -.11), (.150, .06), (.125, .085)], 10), wood(1, i * 2.0, .3), None, g.INKED)
        hip(vm.lathe([(.153, -.045), (.162, -.038), (.162, -.002), (.153, .005)], 14, cap0=False, cap1=False), BRONZE, None, g.METAL_I, False)
        # Timber beams, pegged with bronze and lashed at the knee.
        thigh(k.shard([(x * w, y, z) for x in (-1, 1) for w, y, z in ((.080, .085, .02), (.080, -.090, .02), (.098, .098, .22), (.098, -.095, .22), (.078, .070, .54), (.078, -.070, .54))], .014), wood(2, 10 + i * 2.7), None, g.INKED)
        for z in (.16, .20, .24):
            thigh(vm.moved(vm.torus(.118, .017, 14, 5), tr(0, .002, z) @ rot(x=90) @ vm.scl(.98, 1, 1.0)), ROPE, None, g.PLAIN, False)
        thigh(g.pin(.052, .236, 10), BRONZE_DK, None, g.METAL_I, False)
        shin(g.pin(.112, .212, 14), wood(1, 30 + i * 2.7, .2), None, g.INKED, False)
        shin(g.pin(.052, .244, 12), BRONZE, None, g.METAL_I, False)
        shin(k.shard([(x * w, y, z) for x in (-1, 1) for w, y, z in ((.076, .078, .03), (.076, -.076, .03), (.084, .080, .20), (.084, -.080, .20), (.056, .054, .62), (.056, -.054, .62))], .012), wood(2, 50 + i * 2.7), None, g.INKED)
        shin(k.block(.190, .184, .050, .008), BRONZE, tr(0, 0, .155), g.METAL_I)
        for z in (.485, .520, .555):
            shin(vm.moved(vm.torus(.076, .014, 12, 5), tr(0, 0, z) @ rot(x=90)), ROPE, None, g.PLAIN, False)
        shin(k.block(.056, .014, .20, .004), "2A2018", tr(0, .080, .315) @ rot(x=3.5))
        shin.lit(k.block(.030, .014, .165, .003), "team", tr(0, .086, .315) @ rot(x=3.5))
        # A bronze hoof, cloven by a groove in front.
        foot(vm.loft([(-.130, .118, .140, 3.0, 0, .018), (-.095, .112, .132, 3.0, 0, .014), (.000, .080, .088, 2.6, 0, .004), (.040, .084, .090, 2.6)], 16, 0, .2), BRONZE, None, g.METAL_I, False)
        foot(vm.lathe([(.086, .012), (.096, .020), (.096, .044), (.086, .052)], 14, cap0=False, cap1=False), BRONZE_LT, None, g.METAL_I, False)
        foot(k.bar(.012, .11, .024), DARK, tr(0, -.072, .138) @ rot(x=-22))


def build(b):
    s = Skin(b, __file__)
    s.body(drop=["chassis", "gun@_tube_a", "gun@_tube_b", "shells", "lamp@_lamp", "fronts", "sides", "rears", "leg"])
    ship(b)
    gates(b)
    beast(b)
    bronze_gun(b)
    bowl(b)
    under(b)
    legs(b)
    desert.slim(b, 24800)
