"""Deep Field (Flagship): Hoo-Ahn.

Form 1 is somebody's back garden: a patched mustard tent on four stakes, with a
cardboard telescope and a camping flashlight. Form 2 is an observatory: a drum
of cream stone under a copper dome, a brass telescope and small gears. Form 3 is
a mirror for looking at the beginning: gold six-sided mirrors on violet, which
open like a flower round a barrel of open rings with a small white star at its
back. The pivots and how each form opens are in entities/models/skins.
"""

import math
import random

import vm
from skinkit import Skin
from skins import _desert as desert
from skins import _islands as isle
from skins import _siege as g
from vm import Matrix, Vector, lerp, rot, smoothstep, tr
from voyagers import o6kit as k

F, B = .665, -.625


def rope(p, path, r, color, local=None):
    p(vm.tube(isle.smooth(path, 3), r, 6), color, local, g.INKED, False)


# ---------------------------------------------------------------- form 1: Backyard

CANVAS, CANVAS_DK, SEAM, STITCH = "DDA63C", "9C6A1E", "B07F28", "F3E6C4"
CARD, CARD_DK, TAPE, WOOD, WOOD_DK = "C39A6C", "8F6A44", "C9CED6", "A87A4C", "6B4A2C"
LENS = ("20303A", "BFE0E2")


def canvas(seed=0.0):
    c = isle.patchy(CANVAS_DK, CANVAS, 5.0, seed)
    return lambda co: isle.mix(c(co), CANVAS, .72)


def lens(q, z, r):
    """A round of glass facing +Z, with a glint."""
    q(vm.ellipsoid(r, r, r * .34, 18, 8), lambda co: isle.mix(LENS[0], LENS[1], smoothstep(-r, r * 1.2, co[0] * .5 + co[1])), tr(0, 0, z), g.METAL, False)
    q(vm.moved(vm.ellipsoid(r * .26, r * .15, .006, 8, 5), tr(-r * .35, r * .45, z + r * .29) @ rot(z=35)), "F6FCFC", None, g.PLAIN, False)


def tent(b):
    p = g.Pen(b, "_hull")
    # A groundsheet over a crate, and the low walls that stay put.
    p(k.block(.76, .20, 1.02, .020), WOOD_DK, tr(0, -.03, .0), g.INKED)
    p(k.block(.98, .024, 1.14, .008), "5E6A4A", tr(0, .085, .0))
    lip = lambda x, z: (x, .325, z)
    for s in (-1, 1):
        for pts, name in ((( (.46, -.12, .52), (.46, -.12, -.50), lip(.56, -.56), lip(.56, .60)), "side"),
                          (((.004, -.12, .60), (.46, -.12, .52), (.56, .290, .602), (.004, .290, .690)), "front"),
                          (((.46, -.12, -.50), (.004, -.12, -.57), (.004, .290, -.650), (.56, .290, -.565)), "rear")):
            q = [(x * s, y, z) for x, y, z in pts]
            m, f = g.panel(p, q if s > 0 else q[::-1], canvas(s + len(name)), .035, lining=CANVAS_DK)
            wide = {"side": .46, "front": .20, "rear": .18}[name]
            g.strip(p, m, 0, .01 if name != "side" else .02, wide)
            y0 = min(y for _, y in f)
            p(k.block(max(x for x, _ in f) * 1.62, .024, .014, .004), SEAM, m @ tr(0, y0 + .045, .003))
            p(vm.merge(*[vm.moved(k.bar(.030, .008, .008), tr(x, y0 + .045, .012)) for x in [q * .055 for q in range(-int(wide / .11) - 1, int(wide / .11) + 2)]]), STITCH, m)
        # Guy loops along the hem.
        for z in (-.36, 0, .40):
            p(vm.moved(vm.torus(.026, .008, 10, 5), tr(.475 * s, -.125, z) @ rot(z=90)), TAPE, None, g.METAL, False)
    # A ridge pole that stays when the cloth falls away: two poles and a rope.
    for z, y in ((-.30, 1.03),):
        for s in (-1, 1):
            p(vm.tube([(.30 * s, .08, z), (.028 * s, y, z)], .016, 7), WOOD, None, g.INKED, False)
        p(vm.moved(vm.ellipsoid(.040, .034, .034, 9, 6), tr(0, y - .035, z)), STITCH, None, g.PLAIN, False)
    hole = [(.200, .345), (.200, .44), (.170, .55), (.095, .620), (.006, .640)]
    for n, s in (("l", 1), ("r", -1)):
        for name, at, z0, z1, back in (("_front_" + n, g.FRONT, (.700, .600), .16, False), ("_rear_" + n, g.REAR, (-.660, -.560), -.20, True)):
            p = g.Pen(b, name)
            at = g.side(at, s)
            # One plane through the two low corners and the ridge.
            A, C, D = Vector((0, .33, z0[0])), Vector((.56, .33, z0[1])), Vector((0, 1.0, z1))
            nrm = (C - A).cross(D - A)
            on = lambda x, y: (x, y, A.z - (nrm.x * (x - A.x) + nrm.y * (y - A.y)) / nrm.z)
            pts = [on(*hole[0]), on(.56, .335), on(.020, .99)] + [on(*q) for q in reversed(hole[1:])]
            pts = [(x * s, y, z) for x, y, z in pts]
            m, f = g.panel(p, pts if (s > 0) != back else pts[::-1], canvas(9 + s), .030, at)
            to = lambda x, y: m.inverted() @ (Vector((x * s, *on(x, y)[1:])) - Vector(at))
            p(vm.tube([tuple(Vector((x * s, y, z)) - Vector(at)) for x, y, z in [on(*q) for q in hole]], .016, 6), SEAM, None, g.PLAIN, False)
            # The zip down the middle, and a hem along the slope.
            zipped = [on(.014, y) for y in (.655, .97)]
            p(vm.tube([tuple(Vector((x * s, y, z + (.006 if not back else -.006))) - Vector(at)) for x, y, z in zipped], .013, 6), TAPE, None, g.METAL, False)
            q = to(.20, .705)
            g.strip(p, m, q.x, q.y, .13, .028)
            if (s > 0) != back:
                q = to(.36, .47)
                p(k.block(.15, .13, .010, .004), "B9796A" if not back else "6F86A0", m @ tr(q.x, q.y, .004) @ rot(z=8))
                p(vm.merge(*[vm.moved(k.bar(.026, .008, .006), tr(q.x, q.y, .010) @ rot(z=8) @ tr(x, y, 0)) for x in (-.05, 0, .05) for y in (-.052, .052)]), STITCH, m)
        p = g.Pen(b, "_side_" + n)
        at = g.side(g.SIDE, s)
        m, f = g.panel(p, [(x * s, y, z) for x, y, z in ((.56, .335, .60), (.56, .335, -.56), (.020, 1.0, -.20), (.020, 1.0, .16))][::s], canvas(20 + s), .030, at, CANVAS_DK)
        for z in (-.30, .30):
            p(vm.tube([tuple(Vector((x * s + .006 * s, y, zz)) - Vector(at)) for x, y, zz in ((.555, .345, z * 1.15), (.29, .670, z * .72), (.030, .995, z * .40))], .010, 5), SEAM, None, g.PLAIN, False)
        g.strip(p, m, 0, -.20, .42)
        p(k.block(.165, .150, .010, .004), ("6F86A0", "B9796A")[s > 0], m @ tr(.26 * s, .02, .004) @ rot(z=-10))
        p(vm.merge(*[vm.moved(k.bar(.026, .008, .006), tr(.26 * s, .02, .010) @ rot(z=-10) @ tr(x, y, 0)) for x in (-.055, 0, .055) for y in (-.062, .062)]), STITCH, m)
        if s > 0:
            # A rolled-up window flap with two ties.
            p(k.block(.24, .105, .008, .003), "4A5A64", m @ tr(-.12, .045, .003))
            p(vm.moved(vm.cylinder(.022, .022, .27, 8), m @ tr(-.255, .108, .014) @ rot(z=-90)), CANVAS, None, g.INKED, False)
            for x in (-.20, -.04):
                p(k.bar(.014, .052, .050), STITCH, m @ tr(x, .108, .014))


def cardboard(b):
    """A telescope of three cardboard tubes and a lot of silver tape."""
    paper = isle.patchy(CARD_DK, CARD, 7, 2)
    paper = (lambda f: lambda co: isle.mix(f(co), CARD, .6))(paper)
    p = g.Pen(b, "_cradle")
    p(g.turned([(.100, -.86), (.150, -.86), (.150, .92), (.112, .92)], 18, cap0=False, cap1=False), paper, None, g.INKED, False)
    p(g.turned([(.112, .925), (.100, .86)], 16, cap0=False, cap1=False), WOOD_DK, None, g.PLAIN, False)
    for z in (-.80, -.45, .10, .60, .87):
        p(g.turned([(.1505, z - .045), (.1555, z - .040), (.1555, z + .040), (.1505, z + .045)], 18, cap0=False, cap1=False), TAPE, tr(0, 0, 0) @ rot(z=z * 90), g.METAL_I, False)
    p.lit(g.turned([(.098, -.852), (.002, -.846)], 14, cap0=False, cap1=False), "var:_heat_mat", None, False)
    for s in (-1, 1):
        p.lit(k.block(.012, .022, .34, .003), "team", tr(.152 * s, .035, .35))
    # The tray on top that holds the three stars.
    p(k.block(.40, .030, .34, .006), WOOD, tr(0, .180, -.32), g.INKED)
    for x in (-.0625, .0625):
        p(k.block(.014, .050, .32, .004), WOOD_DK, tr(x, .205, -.32))
    p(vm.tube([(.13, .08, .10), (.24, .13, .10), (.29, .13, .20)], .018, 7), WOOD_DK, None, g.PLAIN, False)
    q = g.Pen(b, "_breech")
    q(g.turned([(.158, .0), (.160, -.05), (.150, -.058), (.004, -.060)], 18), CARD_DK, tr(-.15, 0, 0), g.INKED, False)
    q(vm.merge(k.bar(.27, .050, .010), k.bar(.050, .27, .010)), TAPE, tr(-.15, 0, -.064) @ rot(z=20), g.METAL)
    q = g.Pen(b, "_tube_a")
    q(g.turned([(.108, .30), (.108, 1.045), (.092, 1.05)], 16, cap0=False, cap1=False), paper, None, g.INKED, False)
    for z in (.72, 1.01):
        q(g.turned([(.1085, z - .034), (.113, z - .030), (.113, z + .030), (.1085, z + .034)], 16, cap0=False, cap1=False), TAPE, None, g.METAL_I, False)
    q = g.Pen(b, "_tube_b")
    q(g.turned([(.088, .40), (.086, 1.30)], 16, cap0=False, cap1=False), paper, None, g.INKED, False)
    q(g.turned([(.0865, .80), (.091, .805), (.091, .885), (.0865, .89)], 16, cap0=False, cap1=False), TAPE, tr(0, 0, 0) @ rot(z=12), g.METAL_I, False)
    q(g.turned([(.086, 1.26), (.118, 1.28), (.118, 1.56), (.128, 1.57), (.128, 1.66), (.114, 1.66), (.108, 1.60)], 18, cap0=False, cap1=False), CARD_DK, None, g.INKED, False)
    q(g.turned([(.1185, 1.33), (.123, 1.335), (.123, 1.415), (.1185, 1.42)], 18, cap0=False, cap1=False), TAPE, None, g.METAL_I, False)
    q.lit(g.turned([(.111, 1.632), (.094, 1.636)], 18, cap0=False, cap1=False), "var:_heat_mat", None, False)
    lens(q, 1.605, .096)
    for i in range(3):
        # Paper stars, folded.
        q = g.Pen(b, "_shells[%d]" % i)
        pts = [((.066, .030)[j % 2] * math.cos(math.pi / 2 + j * math.pi / 5), (.066, .030)[j % 2] * math.sin(math.pi / 2 + j * math.pi / 5)) for j in range(10)]
        for z in (-.07, .07):
            q(vm.slab(pts, .030, .006, 1), "FFE9A0", tr(0, .035, z), g.INKED)


def flashlight(b):
    p = g.Pen(b, "_lamp")
    p(g.turned([(.050, -.170), (.066, -.164), (.066, -.040), (.090, -.010), (.128, .020), (.134, .030), (.134, .078), (.120, .084)], 18, cap1=False), "3A3E36", None, g.INKED, False)
    p(vm.merge(*[g.turned([(.0665, z - .007), (.073, z), (.0665, z + .007)], 14, cap0=False, cap1=False) for z in (-.145, -.120, -.095, -.070)]), "22251F", None, g.PLAIN, False)
    p(g.turned([(.135, .040), (.141, .046), (.141, .064), (.135, .070)], 18, cap0=False, cap1=False), TAPE, None, g.METAL, False)
    p(k.block(.030, .022, .050, .005), "C8553A", tr(0, .072, -.100))
    p.lit(vm.ellipsoid(.112, .112, .036, 16, 7), "var:_lamp_mat", tr(0, 0, .072), False)
    p(vm.tube([(0, .074, -.13), (0, .150, -.08), (0, .150, .0), (0, .128, .030)], .012, 6), WOOD_DK, None, g.PLAIN, False)
    p(g.pin(.016, .34, 8, .003), WOOD_DK, None, g.PLAIN, False)


def stakes(b):
    for i, s, hip, thigh, shin, foot in g.leg_pens(b):
        hip(vm.lathe([(.105, -.12), (.130, -.10), (.130, .05), (.105, .075)], 10), WOOD_DK, None, g.INKED)
        thigh(g.rod(.02, .56, .066, .056, 9), isle.grain("7E5632", "B98A58", 24, 2, i * 3.0), None, g.INKED, False)
        shin(g.pin(.076, .150, 14), WOOD_DK, None, g.INKED, False)
        shin(g.pin(.036, .180, 8, .004), TAPE, None, g.METAL_I, False)
        shin(g.rod(.02, .66, .058, .044, 9), isle.grain("7E5632", "B98A58", 24, 2, i * 3.0 + 9), None, g.INKED, False)
        for z in (.10, .125, .150):
            shin(vm.moved(vm.torus(.062, .012, 12, 5), tr(0, 0, z) @ rot(x=90)), STITCH, None, g.PLAIN, False)
        for q in (-1, 1):
            thigh(k.block(.030, .150, .34, .008), WOOD, tr(.058 * q, 0, .26), g.INKED)
        shin(g.turned([(.050, .50), (.056, .505), (.054, .575), (.048, .58)], 12, cap0=False, cap1=False), TAPE, None, g.METAL_I, False)
        shin(k.block(.056, .014, .20, .004), "1C1A20", tr(0, .057, .33) @ rot(x=1.5))
        shin.lit(k.block(.030, .014, .165, .003), "team", tr(0, .063, .33) @ rot(x=1.5))
        # The point, in a rubber boot from the shed.
        foot(vm.lathe([(.010, -.130), (.036, -.090), (.046, -.02), (.050, .030)], 9), WOOD_DK, None, g.INKED, False)
        foot(vm.lathe([(.108, -.130), (.114, -.120), (.106, -.104), (.056, -.080), (.050, -.062)], 14), "5E6A4A", None, g.INKED, False)


# ---------------------------------------------------------------- form 2: Observatory

STONE, STONE_LT, MORTAR = "D9CDB4", "F1E8D6", "9A8C74"
COPPER, COPPER_DK, COPPER_LT = "BE6538", "84401F", "DE8C5A"
BRASS, BRASS_DK, BRASS_LT = "D8AA50", "94702C", "F0CE86"
DN = 2.5


def profile(t):
    """The dome's outline from its rim (0) to the crown (1): (rx, rz, y)."""
    a = t * math.pi / 2
    return .555 * math.cos(a), .640 * math.cos(a), .285 + .700 * math.sin(a) ** .92


def dome_piece(p, a0, a1, t0, t1, s, at, cols, rows, paint, grow=0.0, thick=.028):
    grid = []
    for i in range(cols + 1):
        a = lerp(a0, a1, i / cols)
        row = []
        for j in range(rows + 1):
            rx, rz, y = profile(lerp(t0, t1, j / rows))
            q = isle.oval(max(rx, .012) + grow, max(rz, .012) + grow, a, DN)
            row.append(Vector((q.x * s, y + grow * (y - .285) * 1.4, q.z)) - Vector(at))
        grid.append(row)
    out, back = k.shell(grid if s > 0 else grid[::-1], thick)
    p(vm.merge(out, back), paint, None, g.INKED, False)


def observatory(b):
    p = g.Pen(b, "_hull")
    p(k.block(.72, .18, .98, .020), "6A5A46", tr(0, -.03, 0), g.INKED)
    p(vm.loft([(-.125, .485, .565, DN), (.268, .505, .590, DN)], 36, 0, 0), MORTAR, None, g.PLAIN, False)
    rnd = random.Random(6)
    n = 16
    for j, (y0, y1) in enumerate(((-.128, -.004), (.004, .128), (.136, .260))):
        for i in range(n):
            a0, a1 = 360 / n * (i + .5 * (j % 2)) + 1.0, 360 / n * (i + 1 + .5 * (j % 2)) - 1.0
            g0 = .006 + rnd.uniform(0, .008)
            rows = [(.485 + .020 * (y + .125) / .39 + g0 + .012, .565 + .025 * (y + .125) / .39 + g0 + .012, y) for y in (y0, y1)]
            p(isle.around(rows, a0, a1, DN, 1, .030), lambda co, w=rnd.random(): isle.mix(STONE, STONE_LT, w), None, g.INKED, True)
    # A brass track the dome runs on, and team light set in the stone.
    p(vm.band(.262, .290, .552, .637, DN, .050, 40), BRASS, None, g.METAL_I, False)
    for a, wide in ((90, .46), (270, .46), (34, .20), (326, .20), (146, .18), (214, .18)):
        q, w = isle.oval(.549, .631, a, DN), isle.oval_way(.549, .631, a, DN) * -1
        g.strip(p, isle.facing((q.x, -.062, q.z), w), 0, 0, wide)
    p(vm.band(-.150, -.118, .520, .600, DN, .040, 36), STONE, None, g.INKED, False)
    # Gears in the flanks, that open the dome.
    for i in range(4):
        s, big = 1 if i < 2 else -1, i % 2 == 0
        q = g.Pen(b, "_gears[%d]" % i)
        r = .148 if big else .092
        q(vm.moved(k.gear(r, r * .46, 14 if big else 9, .036, .022), rot(y=90)), BRASS if big else BRASS_LT, tr(.022 * s, 0, 0), g.METAL_I)
        q(vm.merge(*[vm.moved(k.bar(.026, r * 1.05, .030), rot(x=a)) for a in ((0, 60, 120) if big else (0, 90))]), BRASS_DK, tr(.018 * s, 0, 0), g.METAL)
        q(g.pin(r * .26, .090, 10), COPPER, tr(.020 * s, 0, 0), g.METAL_I, False)
    copper = isle.patchy(COPPER_DK, COPPER, 6, 3, top="7FA08C", y0=.62, y1=.0, much=.0)
    copper = (lambda f: lambda co: isle.mix(f(co), COPPER, .65))(copper)
    for n_, s in (("l", 1), ("r", -1)):
        p = g.Pen(b, "_side_" + n_)
        at = g.side(g.SIDE, s)
        dome_piece(p, 27, 153, 0, .97, s, at, 14, 7, copper)
        for a in (28, 59, 90, 121, 152):
            pts = [Vector((q.x * s, y, q.z)) - Vector(at) for q, y in [(isle.oval(max(rx, .02) + .012, max(rz, .02) + .012, a, DN), y + .008) for rx, rz, y in [profile(t / 8) for t in range(9)]]]
            p(vm.tube(pts, .013, 5), COPPER_LT, None, g.METAL, False)
        # Team light over the shoulder.
        rx, rz, y = profile(.36)
        q = isle.oval(rx + .016, rz + .016, 90, DN)
        g.strip(p, tr(*(-Vector(at))) @ tr(q.x * s, y, 0) @ rot(y=90 * s) @ rot(x=-46), 0, 0, .40)
        # Shutters in front and behind, with room for the telescope.
        for name, at, a0, a1, notch in (("_front_" + n_, g.FRONT, 0, 27, True), ("_rear_" + n_, g.REAR, 153, 180, True)):
            p = g.Pen(b, name)
            at = g.side(at, s)
            dome_piece(p, a0, a1, .385, .97, s, at, 4, 5, copper, .006)
            low = (19.5, 27) if a0 == 0 else (153, 160.5)
            dome_piece(p, *low, 0, .385, s, at, 2, 3, copper, .006)
            t = .56
            rx, rz, y = profile(t)
            q = isle.oval(rx + .024, rz + .024, 13 if a0 == 0 else 167, DN)
            m = tr(*(-Vector(at))) @ tr(q.x * s, y, q.z) @ rot(y=(0 if a0 == 0 else 180) + 14 * s * (1 if a0 == 0 else -1)) @ rot(x=-52)
            g.strip(p, m, 0, 0, .12, .028)
        if s > 0:
            q = g.Pen(b, "_side_l")
            q(vm.ellipsoid(.042, .042, .042, 12, 8), BRASS, tr(-.565, .34 + .335, 0), g.METAL_I, False)
            q(vm.lathe([(.090, 0), (.086, .018), (.030, .034)], 14), BRASS_DK, tr(-.565, .34 + .285, 0), g.METAL_I, False)


def brass_scope(b):
    p = g.Pen(b, "_cradle")
    p(g.turned([(.100, -.862), (.140, -.86), (.150, -.84), (.150, -.60), (.132, -.56), (.132, .86), (.148, .88), (.148, .955), (.110, .96)], 20, cap0=False, cap1=False), BRASS, None, g.METAL_I, False)
    p(g.turned([(.110, .955), (.100, .90)], 16, cap0=False, cap1=False), "241A14", None, g.PLAIN, False)
    p(vm.merge(*[g.turned([(r, z - .016), (r + .012, z - .010), (r + .012, z + .010), (r, z + .016)], 20, cap0=False, cap1=False) for r, z in ((.150, -.78), (.150, -.66), (.132, -.20), (.132, .20), (.132, .56))]), BRASS_LT, None, g.METAL_I, False)
    p.lit(g.turned([(.098, -.852), (.002, -.846)], 14, cap0=False, cap1=False), "var:_heat_mat", None, False)
    for s in (-1, 1):
        p.lit(k.block(.012, .022, .30, .003), "team", tr(.134 * s, .035, .38))
    # A finder scope and the tray for the three lamps.
    p(k.block(.40, .030, .34, .006), "6A4A30", tr(0, .172, -.32), g.INKED)
    for z in (-.47, -.17):
        p(k.block(.41, .040, .026, .005), BRASS, tr(0, .190, z), g.METAL_I)
    p(vm.tube([(.13, .08, .10), (.24, .13, .10), (.29, .13, .20)], .022, 8), BRASS_DK, None, g.METAL, False)
    p(g.turned([(.022, .02), (.030, .03), (.030, .36), (.040, .38), (.040, .46), (.030, .465)], 10), BRASS_LT, tr(-.10, .150, 0), g.METAL_I, False)
    q = g.Pen(b, "_tube_a")
    q(g.turned([(.104, .30), (.104, .98), (.116, .99), (.116, 1.04), (.092, 1.045)], 18, cap0=False, cap1=False), BRASS_LT, None, g.METAL_I, False)
    q = g.Pen(b, "_tube_b")
    q(g.turned([(.084, .40), (.082, 1.26), (.110, 1.31), (.128, 1.34), (.128, 1.57), (.140, 1.58), (.140, 1.65), (.126, 1.66), (.112, 1.60)], 20, cap0=False, cap1=False), BRASS, None, g.METAL_I, False)
    q(vm.merge(*[g.turned([(r, z - .013), (r + .010, z - .008), (r + .010, z + .008), (r, z + .013)], 20, cap0=False, cap1=False) for r, z in ((.083, .75), (.083, 1.08), (.128, 1.40), (.128, 1.50))]), COPPER, None, g.METAL_I, False)
    q.lit(g.turned([(.116, 1.630), (.098, 1.634)], 18, cap0=False, cap1=False), "var:_heat_mat", None, False)
    lens(q, 1.605, .100)
    for i in range(3):
        # Glass globes with a star in each, on brass feet.
        q = g.Pen(b, "_shells[%d]" % i)
        q(vm.lathe([(.040, -.055), (.044, -.048), (.026, -.030), (.030, -.012)], 12), BRASS_DK, None, g.METAL_I, False)
        q(vm.ellipsoid(.055, .055, .055, 14, 9), "F0D898", tr(0, .034, 0), g.METAL_I, False)
        sparkle(q, tr(0, .034, 0), .070, "FFFBEA")


def sparkle(p, m, r, color, lit=False):
    """A four-pointed star, thin, seen from every side."""
    pts = [((r, r * .20)[i % 2] * math.cos(i * math.pi / 4), (r, r * .20)[i % 2] * math.sin(i * math.pi / 4)) for i in range(8)]
    for turn in (0, 90):
        bm = vm.slab(pts, r * .16, 0, 1)
        if lit:
            p.lit(bm, "glow:" + color, m @ rot(y=turn))
        else:
            p(bm, color, m @ rot(y=turn))


def columns(b):
    for i, s, hip, thigh, shin, foot in g.leg_pens(b):
        hip(vm.lathe([(.120, -.13), (.150, -.11), (.150, .06), (.125, .085)], 16), STONE, None, g.INKED, False)
        hip(vm.lathe([(.152, -.045), (.162, -.038), (.162, -.002), (.152, .005)], 16, cap0=False, cap1=False), COPPER, None, g.METAL_I, False)
        thigh(g.rod(.04, .54, .096, .080, 14), STONE_LT, None, g.INKED, False)
        for z, r in ((.17, .096), (.44, .087)):
            thigh(g.turned([(r, z - .028), (r + .012, z - .022), (r + .012, z + .022), (r, z + .028)], 16, cap0=False, cap1=False), COPPER, None, g.METAL_I, False)
        shin(g.pin(.112, .210, 16), BRASS, None, g.METAL_I, False)
        shin(vm.moved(k.gear(.085, .040, 10, .250, .016), rot(y=90)), BRASS_DK, None, g.METAL_I)
        # A fluted column for a shin.
        flutes = []
        for z0, z1, r0, r1 in ((.06, .62, .074, .062),):
            rings = []
            bm = g.h.bmesh.new()
            for j in range(5):
                z, r = lerp(z0, z1, j / 4), lerp(r0, r1, j / 4)
                rings.append([bm.verts.new(((r - (.010 if q % 2 else 0)) * math.cos(math.tau * q / 20), (r - (.010 if q % 2 else 0)) * math.sin(math.tau * q / 20), z)) for q in range(20)])
            for a, c in zip(rings, rings[1:]):
                for q in range(20):
                    bm.faces.new((a[q], a[(q + 1) % 20], c[(q + 1) % 20], c[q]))
            flutes.append(bm)
        shin(vm.merge(*flutes), STONE_LT, None, g.INKED)
        for z, r in ((.115, .086), (.590, .072)):
            shin(g.turned([(r - .012, z - .030), (r + .008, z - .022), (r + .008, z + .022), (r - .012, z + .030)], 16, cap0=False, cap1=False), COPPER, None, g.METAL_I, False)
        shin(k.block(.056, .016, .20, .004), "1C1A20", tr(0, .073, .34) @ rot(x=1.2))
        shin.lit(k.block(.030, .016, .165, .003), "team", tr(0, .079, .34) @ rot(x=1.2))
        foot(vm.ellipsoid(.070, .066, .070, 12, 7), BRASS, None, g.METAL_I, False)
        foot(k.block(.300, .044, .300, .010), STONE, tr(0, -.108, 0), g.INKED)
        foot(k.block(.230, .044, .230, .010), STONE_LT, tr(0, -.066, 0), g.INKED)


# ---------------------------------------------------------------- form 3: Deep Field

GOLD, GOLD_LT, GOLD_DK = "F0B63C", "FFDB78", "C98A1E"
VIOLET, VIOLET_DK, VIOLET_LT, SILVER, NIGHT = "5B4590", "33204F", "8A6CC8", "DAD4EE", "150C26"
RIM = [(.545, .640, .300), (.560, .655, .430), (.535, .625, .580), (.465, .545, .730), (.350, .410, .860), (.190, .230, .950), (.020, .030, .985)]


def bud(a, t):
    """A point on the closed bud: `a` degrees round from the front, t 0 to 1."""
    x = t * (len(RIM) - 1)
    i = min(int(x), len(RIM) - 2)
    rx, rz, y = (lerp(c, d, x - i) for c, d in zip(RIM[i], RIM[i + 1]))
    q = isle.oval(rx, rz, a, 2.4)
    return Vector((q.x, y, q.z))


def bud_way(a, t):
    d = bud(a + 2, t) - bud(a - 2, t)
    u = bud(a, min(t + .03, 1)) - bud(a, max(t - .03, 0))
    n = u.cross(d) * -1
    n = n.normalized()
    q = bud(a, t)
    return n if n.dot(Vector((q.x, .25, q.z))) > 0 else -n


def petals(b):
    rnd = random.Random(11)
    # Where a mirror goes: rows up the bud, every other one shifted by half.
    spots = []
    hexr = .0865
    t, row = .045, 0
    while t < .97:
        rx, rz = (abs(bud(90, t).x), abs(bud(0, t).z))
        round_ = math.pi * (3 * (rx + rz) - math.sqrt((3 * rx + rz) * (rx + 3 * rz))) * 1.03
        n = max(int(round(round_ / (hexr * 1.80))) // 2 * 2, 4)
        fine = [bud(i, t) for i in range(361)]
        marks = [0.0]
        for u, v in zip(fine, fine[1:]):
            marks.append(marks[-1] + (v - u).length)
        for i in range(n):
            want = marks[-1] * (i + .5 * (row % 2)) / n
            a = next((j for j in range(360) if marks[j + 1] > want), 0)
            spots.append((a + (want - marks[a]) / max(marks[a + 1] - marks[a], 1e-6), t))
        here = bud(90, t)
        while t < 1 and (bud(90, t) - here).length < hexr * 1.56:
            t += .004
        row += 1
    hexagon = [(hexr * .93 * math.cos(math.radians(30 + 60 * i)), hexr * .93 * math.sin(math.radians(30 + 60 * i))) for i in range(6)]
    for name, at, a0, a1 in (("_front_", g.FRONT, 0, 61), ("_side_", g.SIDE, 61, 119), ("_rear_", g.REAR, 119, 180)):
        for n_, s in (("l", 1), ("r", -1)):
            p = g.Pen(b, name + n_)
            off = -Vector(g.side(at, s))
            mir = lambda v: Vector((v.x * s, v.y, v.z)) + off
            tiles, backs, inner = {}, [], []
            for a, t in spots:
                a = a % 360
                if (a > 180) != (s < 0) and a not in (0, 180):
                    continue
                e = a if a <= 180 else 360 - a
                if not a0 <= e < a1 + (1 if a1 == 180 else 0):
                    continue
                if name != "_side_" and t < .50 and min(e, 180 - e) < 24:
                    continue
                if e < 1e-3 or abs(e - 180) < 1e-3:
                    if s < 0:
                        continue
                n = bud_way(e, t)
                v = bud(e, t) + n * .004
                n, v = Vector((n.x * s, n.y, n.z)), mir(v)
                up = Vector((0, 1, 0)) - n * n.y
                up = up.normalized() if up.length > .05 else Vector((0, 0, 1))
                m = Matrix.Identity(4)
                for c, w in enumerate((up.cross(n), up, n)):
                    for r in range(3):
                        m[r][c] = w[r]
                m = tr(*v) @ m
                backs.append(vm.moved(vm.slab([(x * 1.13, y * 1.13) for x, y in hexagon], .026, 0, 1), m @ tr(0, 0, -.022)))
                inner.append(vm.moved(vm.slab([(x * .74, y * .74) for x, y in hexagon], .010, 0, 1), m @ tr(0, 0, -.036)))
                shade = rnd.choice((GOLD, GOLD, GOLD_LT, GOLD_DK))
                small = 1.0 if t < .82 else .86
                tiles.setdefault(shade, []).append(vm.moved(vm.slab([(x * small, y * small) for x, y in hexagon], .022, .007, 1), m))
            # Violet behind every mirror, silver behind that.
            p(vm.merge(*backs), VIOLET_DK, None, g.INKED)
            p(vm.merge(*inner), SILVER, None, g.METAL)
            for shade, bms in tiles.items():
                p(vm.merge(*bms), shade, None, "rgb:FFFFFF+metal+ink")
            # Team light down the seam of each petal.
            e, t = {"_front_": (36, .58), "_side_": (90, .30), "_rear_": (144, .58)}[name]
            v, n = mir(bud(e, t) + bud_way(e, t) * .020), bud_way(e, t)
            m = isle.facing(tuple(v), (n.x * s, 0, n.z)) @ rot(x=-math.degrees(math.asin(n.y)))
            g.strip(p, m, 0, 0, .34 if name == "_side_" else .15, .028, NIGHT)


def mirror_hull(b):
    p = g.Pen(b, "_hull")
    p(k.block(.76, .20, 1.04, .020), VIOLET_DK, tr(0, -.03, 0), g.INKED)
    p(vm.loft([(-.125, .430, .500, 2.4), (.05, .520, .600, 2.4), (.255, .535, .630, 2.4)], 36, 0, 0), VIOLET, None, g.INKED, False)
    p(vm.band(.246, .290, .560, .655, 2.4, .040, 40), SILVER, None, g.METAL_I, False)
    p(vm.band(-.135, -.105, .455, .525, 2.4, .040, 36), SILVER, None, g.METAL_I, False)
    # Creased foil and a row of small mirrors round the waist.
    hexagon = [(.050 * math.cos(math.radians(30 + 60 * i)), .050 * math.sin(math.radians(30 + 60 * i))) for i in range(6)]
    a, c = [], []
    for i, (q, w) in enumerate(isle.march(.540, .625, 2.4, 34)):
        (a if i % 2 else c).append(vm.moved(vm.slab(hexagon, .016, .005, 1), isle.facing((q.x, .185, q.z), w)))
    p(vm.merge(*a), GOLD, None, g.METAL_I)
    p(vm.merge(*c), GOLD_LT, None, g.METAL_I)
    for ang, wide in ((90, .46), (270, .46), (30, .20), (330, .20), (150, .18), (210, .18)):
        q, w = isle.oval(.522, .603, ang, 2.4), isle.oval_way(.522, .603, ang, 2.4) * -1
        g.strip(p, isle.facing((q.x, .045, q.z), w) @ rot(x=10), 0, 0, wide, .030, NIGHT)


def rings_gun(b):
    """A barrel that is mostly not there: gold rings on silver rods."""
    def ring(p, z, r, color=GOLD, thick=.020):
        p(vm.moved(vm.torus(r, thick, 22, 6), tr(0, 0, z) @ rot(x=90)), color, None, g.METAL_I, False)

    def rods(p, z0, z1, r, turn, wire=.011):
        p(vm.merge(*[vm.moved(vm.cylinder(wire, wire, z1 - z0, 6), rot(z=turn + a) @ tr(0, r, z0) @ rot(x=90)) for a in (0, 120, 240)]), SILVER, None, g.METAL_I, False)
    p = g.Pen(b, "_cradle")
    p(g.turned([(.100, -.862), (.150, -.86), (.162, -.82), (.162, -.40), (.140, -.30), (.140, .22), (.158, .26), (.158, .30), (.110, .30), (.060, .16), (.002, .12)], 22, cap0=False, cap1=False), VIOLET, None, g.INKED, False)
    p(vm.merge(*[g.turned([(r, z - .016), (r + .012, z - .010), (r + .012, z + .010), (r, z + .016)], 20, cap0=False, cap1=False) for r, z in ((.162, -.76), (.162, -.46), (.140, .02), (.158, .28))]), GOLD, None, g.METAL_I, False)
    p.lit(g.turned([(.098, -.852), (.002, -.846)], 14, cap0=False, cap1=False), "var:_heat_mat", None, False)
    for s in (-1, 1):
        p.lit(k.block(.012, .022, .26, .003), "team", tr(.142 * s, .035, -.10))
    rods(p, .28, .95, .150, 0, .013)
    ring(p, .62, .150)
    ring(p, .95, .150)
    p(k.block(.40, .030, .34, .006), VIOLET_DK, tr(0, .180, -.32), g.INKED)
    for z in (-.47, -.17):
        p(k.block(.41, .040, .026, .005), GOLD, tr(0, .198, z), g.METAL_I)
    p(vm.tube([(.13, .08, .10), (.24, .13, .10), (.29, .13, .20)], .022, 8), VIOLET, None, g.INKED, False)
    q = g.Pen(b, "_star")
    sparkle(q, tr(0, 0, 0), .135, "FFF6FF", True)
    sparkle(q, rot(x=90), .135, "FFF6FF", True)
    sparkle(q, rot(z=45), .055, "FFF6FF", True)
    q.lit(vm.ellipsoid(.030, .030, .030, 10, 7), "glow:FFF6FF", None, False)
    q = g.Pen(b, "_tube_a")
    rods(q, .33, 1.04, .124, 60)
    for z in (.68, 1.04):
        ring(q, z, .124)
    q = g.Pen(b, "_tube_b")
    rods(q, .42, 1.62, .098, 0)
    for z in (.78, 1.14, 1.40):
        ring(q, z, .098 if z < 1.3 else .108, GOLD, .017)
    q(g.turned([(.098, 1.56), (.128, 1.565), (.140, 1.59), (.140, 1.645), (.126, 1.66), (.102, 1.655), (.096, 1.60)], 22, cap0=False, cap1=False), GOLD, None, g.METAL_I, False)
    q.lit(g.turned([(.099, 1.648), (.094, 1.600)], 20, cap0=False, cap1=False), "var:_heat_mat", None, False)
    for i in range(3):
        q = g.Pen(b, "_shells[%d]" % i)
        q(vm.ellipsoid(.056, .056, .056, 14, 9), lambda co: isle.mix(NIGHT, VIOLET, smoothstep(.02, .09, co[1])), tr(0, .030, 0), g.METAL_I, False)
        q(vm.moved(vm.torus(.057, .008, 16, 5), tr(0, .030, 0)), GOLD, None, g.METAL, False)
        sparkle(q, tr(0, .030, 0), .080, "FFF6FF", True)


def galaxy_lamp(b):
    p = g.Pen(b, "_lamp")
    p(g.turned([(.050, -.140), (.110, -.120), (.146, -.060), (.146, .040), (.162, .046), (.162, .082), (.142, .088)], 20, cap1=False), GOLD, None, g.METAL_I, False)
    p(g.turned([(.143, .086), (.130, .050), (.002, .040)], 18, cap0=False, cap1=False), NIGHT, None, g.PLAIN, False)
    p.lit(vm.ellipsoid(.030, .030, .020, 10, 6), "var:_lamp_mat", tr(0, 0, .062), False)
    for a in (0, 180):
        pts = [(.024 * math.exp(.42 * t) * math.cos(t), .024 * math.exp(.42 * t) * math.sin(t), .058) for t in [i * .42 for i in range(10)]]
        p.lit(vm.tube(pts, .010, 5, [lerp(.016, .004, i / 9) for i in range(10)]), "var:_lamp_mat", rot(z=a), False)
    p.lit(vm.merge(*[vm.moved(vm.ellipsoid(.006, .006, .004, 5, 3), tr(.10 * math.cos(q), .10 * math.sin(q), .054)) for q in (.3, 1.4, 2.1, 3.6, 4.4, 5.6)]), "var:_lamp_mat", None, False)
    p(g.turned([(.148, -.030), (.156, -.022), (.156, .002), (.148, .010)], 18, cap0=False, cap1=False), VIOLET, None, g.PLAIN, False)
    p(g.pin(.018, .38, 8, .003), SILVER, None, g.METAL, False)


def mirror_legs(b):
    for i, s, hip, thigh, shin, foot in g.leg_pens(b):
        hip(vm.lathe([(.120, -.13), (.150, -.11), (.150, .06), (.125, .085)], 16), VIOLET_DK, None, g.INKED, False)
        hip(vm.lathe([(.152, -.045), (.162, -.038), (.162, -.002), (.152, .005)], 16, cap0=False, cap1=False), GOLD, None, g.METAL_I, False)
        thigh(k.shard([(x * w, y, z) for x in (-1, 1) for w, y, z in ((.070, .085, .03), (.070, -.075, .03), (.096, .100, .20), (.096, -.085, .20), (.062, .060, .53), (.062, -.055, .53))], .014), VIOLET_LT, None, g.INKED)
        thigh(vm.slab([(.045 * math.cos(math.radians(60 * j)), .045 * math.sin(math.radians(60 * j))) for j in range(6)], .014, .005, 1), GOLD, tr(0, .102, .20) @ rot(x=-90) @ rot(x=3), g.METAL_I)
        shin(g.pin(.108, .200, 6, .012), GOLD, None, g.METAL_I)
        shin(g.pin(.052, .224, 12), VIOLET_DK, None, g.INKED, False)
        shin(k.shard([(x * w, y, z) for x in (-1, 1) for w, y, z in ((.056, .070, .05), (.056, -.060, .05), (.078, .090, .19), (.078, -.075, .19), (.044, .044, .62), (.044, -.044, .62))], .012), SILVER, None, g.METAL_I)
        shin(k.block(.120, .110, .034, .006), GOLD, tr(0, .002, .565), g.METAL_I)
        shin(k.block(.056, .014, .20, .004), NIGHT, tr(0, .078, .345) @ rot(x=6))
        shin.lit(k.block(.030, .014, .165, .003), "team", tr(0, .084, .345) @ rot(x=6))
        foot(vm.ellipsoid(.068, .064, .068, 12, 7), VIOLET, None, g.INKED, False)
        foot(vm.moved(vm.lathe([(.186, -.130), (.190, -.118), (.176, -.100), (.090, -.040), (.070, -.020)], 6), rot(y=30)), GOLD, None, g.METAL_I)
        foot(vm.moved(vm.lathe([(.158, -.094), (.150, -.078), (.120, -.062)], 6, cap0=False, cap1=False), rot(y=30)), VIOLET, None, g.PLAIN)


def build(b, form):
    s = Skin(b, __file__, form)
    off = ["chassis", "gun", "shells", "fronts", "sides", "rears", "leg"]
    parts = [n for n in off if n != "gun"] + ["gun@_cradle", "gun@_tube_a", "gun@_tube_b"]
    if form == 1:
        s.body(drop=off + ["lamp"])
        tent(b)
        cardboard(b)
        flashlight(b)
        stakes(b)
    elif form == 2:
        s.body(drop=parts)
        observatory(b)
        brass_scope(b)
        columns(b)
    else:
        s.body(drop=parts + ["lamp@_lamp"])
        mirror_hull(b)
        petals(b)
        rings_gun(b)
        galaxy_lamp(b)
        mirror_legs(b)
    desert.slim(b, 24600)
