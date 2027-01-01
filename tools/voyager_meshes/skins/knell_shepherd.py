"""Shepherd (Orbit): Knell, who counts a hundred sheep twice.

A thick wool cloak, a round felt hat over the hood, a crook with a big
hand-beaten cow bell, a small lamb in a sling where the lantern was, and
grass and field flowers at the hem.
"""

import math
import random

import vm
from skinkit import Pen, Skin
from skins import _night as night
from skins import _ringer as ringer
from skins import _sea_life as sea
from skins import _sky as sky
from skins import _wild as wild
from skins._court import slim
from vm import Vector, lerp, rot, smoothstep, tr
from voyagers import knell as own
from voyagers import o6kit as k

WOOL, WOOL_DK, FLEECE, FELT, FELT_DK = "B99A72", "8A6E4E", "FFF6E2", "6E5138", "46321F"
LEATHER, COPPER, WOOD, WOOD_DK = "7A4A28", "C98240", "8E6238", "5A3A20"
PETALS = ("FFFFFF", "F6C63A", "C79AE8", "F58A5A", "FFF3C0")


def fleece(pen, spots, segs=6, rows=4):
    """Curls of wool: soft knobs at (place, size), without an outline."""
    bm = vm.merge(*[vm.moved(vm.ellipsoid(r, r * .92, r, segs, rows), tr(*p)) for p, r in spots])
    wild.bare(pen, bm, lambda co: sea.blend(sea.rgb("E2D2B4"), sea.rgb(FLEECE), .55 + .45 * math.sin(co[0] * 90 + co[1] * 70) * math.sin(co[2] * 80)))


def cloak(s):
    """The wool over the robe: thick, knobbly, open in front."""
    b, rnd = s.b, random.Random(3)
    rule = ringer.robe_rule(b)
    pen = Pen(b, "robe", rule)
    e0, e1, long = lambda t: 22 + 7 * t, lambda t: 338 - 7 * t, 1.20
    n, m = 50, 11

    def at(u, t, lift=0.0):
        knob = .009 * math.sin(u * 95 + 2.2 * math.sin(t * 17)) * math.sin(t * 41 + 1.7 * math.sin(u * 40))
        return own.over_pt(lerp(e0(t), e1(t), u), t * long, .012 + knob + lift)
    out, lin = k.shell([[at(i / n, j / m) for j in range(m + 1)] for i in range(n + 1)], .018)
    lo, hi = sea.rgb(WOOL_DK), sea.rgb(WOOL)
    pen.add(out, lambda co: sea.blend(lo, hi, smoothstep(-.70, -.15, co[1]) * .6 + .4 * (.5 + .5 * math.sin(co[0] * 70 + co[1] * 55) * math.sin(co[2] * 66))))
    pen.add(lin, "5C4632n")
    fleece(pen, [(at(i / 53, .97 + .03 * (i % 2), .004), rnd.uniform(.036, .047)) for i in range(54)])
    for q in (0, 1):
        fleece(pen, [(at(q, j / 17, .000), rnd.uniform(.026, .034)) for j in range(1, 17)])
    pen.add(k.sweep([at(lerp(.02, .98, i / n), .80, .016) for i in range(n + 1)], (0, 1, 0), k.ring_pts(.0110, .0060, 4)), "team", ao=False)
    # A woven stripe under it.
    for t, col in ((.70, FLEECE), (.655, "B4622E")):
        pen.add(k.sweep([at(lerp(.02, .98, i / n), t, .012) for i in range(n + 1)], (0, 1, 0), [(-.009, -.003), (.009, -.003), (.009, .004), (-.009, .004)]), col + "n")
    # The shoulders: the same wool, a deep fleece collar.
    top = Pen(b, "torso", ringer.mantle_rule(b))
    fleece(top, [(ringer.mantle(360 * i / 44, .97 + .05 * (i % 2), .000), rnd.uniform(.030, .040)) for i in range(44)])
    fleece(top, [(ringer.mantle(360 * i / 18 + 10 * j, .08 + .14 * j, .014 - .006 * j), rnd.uniform(.042, .054)) for j in range(2) for i in range(18)])


def meadow(s):
    """Grass and field flowers that grow up from the hem."""
    pen, rnd = Pen(s.b, "robe", ringer.robe_rule(s.b)), random.Random(12)
    n = 46
    for i in range(n):
        deg = 360 * i / n + rnd.uniform(-3, 3)
        p = own.robe_pt(deg, .985, .010)
        out = Vector((math.sin(math.radians(deg)), 0, math.cos(math.radians(deg))))
        for j in range(1 + i % 2):
            ln = rnd.uniform(.090, .165)
            m = tr(*p) @ rot(y=deg + rnd.uniform(-12, 12)) @ rot(x=rnd.uniform(2, 13), z=rnd.uniform(-20, 20))
            pen.add(sky.leaf(ln, .022, .004, .014), rnd.choice(("6E8E3C", "8AA84C", "557232")) + "n", m)
        if i % 4 == 0:
            ln = rnd.uniform(.115, .190)
            tip = p + out * (.022 + rnd.uniform(0, .02)) + Vector((rnd.uniform(-.02, .02), ln, 0))
            pen.add(vm.tube([p, p.lerp(tip, .5) + out * .010, tip], .0032, 4), "6E8E3Cn")
            col, r = PETALS[(i // 4) % 5], rnd.uniform(.026, .034)
            m = k.place(tip, out + Vector((0, .55, 0)))
            for q in range(5):
                pen.add(vm.ellipsoid(r * .58, r * .50, r * .20, 5, 3), col + "n", m @ rot(z=72 * q) @ tr(0, r * .72, 0))
            pen.add(vm.ellipsoid(r * .42, r * .42, r * .34, 7, 5), "F6B62An" if col != "F6C63A" else "9A5A1An", m)


def hat(s):
    h = s.on("head")
    m = tr(0, .286, -.026) @ rot(x=-8)
    prof = [(.0, .118), (.062, .114), (.112, .094), (.140, .056), (.148, .012), (.160, .000), (.220, -.006), (.272, .004), (.290, .018), (.288, .030), (.268, .018), (.150, .012)]
    h.add(vm.lathe(prof[:9], 30, cap1=False), ringer.by_height(FELT_DK, FELT, .26, .40), m)
    h.add(vm.lathe([(.150, -.010), (.220, -.018), (.272, -.008), (.289, .016)], 30, cap0=False, cap1=False), FELT_DK + "n", m)
    h.add(vm.torus(.289, .009, 34, 5), FELT_DK, m @ tr(0, .018, 0))
    h.add(vm.band(.010, .040, .150, .150, 2, .010, 30), "D9B060", m)
    # A sprig in the band: a daisy, a feather of grass.
    f = m @ tr(.118, .040, .100) @ rot(y=48)
    for q in range(8):
        h.add(vm.ellipsoid(.010, .024, .005, 6, 4), "FFFFFFn", f @ rot(z=45 * q) @ tr(0, .026, .006))
    h.add(vm.ellipsoid(.014, .014, .010, 8, 6), "F6B62A", f @ tr(0, 0, .010))
    for a in (-34, -52, -70):
        h.add(sky.leaf(.150, .018, .004, -.02), "8AA84C", f @ rot(z=a))
    for q in (-1, 1):
        h.add(vm.tube([(.152 * q, .275, .030), (.146 * q, .10, .110), (.070 * q, -.085, .150), (0, -.110, .150)], .006, 5), LEATHER + "n")


def crook(s):
    pen = s.on("_staff")
    line = [(-1.16, 0, .018), (-.80, .006, .021), (-.40, -.006, .022), (0, 0, .0215), (.40, .008, .022), (.80, -.004, .021), (1.05, -.014, .021), (1.22, -.014, .021),
            (1.33, .022, .0215), (1.400, .090, .022), (1.420, .175, .022), (1.390, .262, .021), (1.325, .320, .020), (1.262, .342, .018), (1.215, .325, .016), (1.200, .290, .015)]
    pen.add(vm.tube([(0, y, z) for y, z, _ in line], .02, 10, [r for _, _, r in line]), lambda co: sea.blend(sea.rgb(WOOD_DK), sea.rgb(WOOD), .6 + .4 * math.sin(co[1] * 19 + 3 * math.sin(co[1] * 7))))
    pen.add(vm.lathe([(.0, -1.200), (.018, -1.200), (.026, -1.180), (.026, -1.120), (.0, -1.115)], 12), COPPER + "m")
    for i in range(9):          # a grip bound with leather, and wool caught on the bark
        pen.add(vm.torus(.0255, .0062, 12, 4), (LEATHER if i % 2 else "94602F") + "n", tr(0, -.16 + .040 * i, 0))
    fleece(pen, [(Vector((.020 * math.sin(i * 2.1), .84 + .022 * i, .020 * math.cos(i * 2.1))), .020 + .006 * (i % 3)) for i in range(7)])
    pen.add(vm.torus(.0235, .0062, 12, 5), COPPER + "m", tr(0, 1.245, .345) @ rot(z=90))
    # The cow bell: a folded sheet of copper, flat sided, full of hammer marks.
    b, c = s.on("_bell"), s.on("_clapper")
    b.add(vm.tube([(0, .012, 0), (0, -.045, 0)], .010, 6), LEATHER)
    strap = [Vector((x, y, 0)) for x, y in ((-.052, -.092), (-.050, -.040), (0, -.016), (.050, -.040), (.052, -.092))]
    b.add(vm.ribbon(strap, [(-1, .2, 0), (-.8, .6, 0), (0, 1, 0), (.8, .6, 0), (1, .2, 0)], .040, .010), LEATHER)
    rows = [(-.080, .094, .058, 2.8), (-.095, .106, .066, 3.2), (-.200, .134, .090, 3.4), (-.320, .164, .116, 3.4), (-.415, .188, .138, 3.2), (-.435, .196, .144, 3.2)]
    shell = vm.loft(rows, 40, cap0=.3, cap1=None)
    rnd = random.Random(6)
    dents = [(rnd.uniform(0, math.tau), rnd.uniform(-.40, -.11)) for _ in range(38)]

    def beaten(q):
        a, push = math.atan2(q.x, q.z), 0.0
        for d, y in dents:
            x = math.atan2(math.sin(a - d), math.cos(a - d)) * .15
            push += .0085 * math.exp(-((x * x + (q.y - y) ** 2) / .00055))
        r = Vector((q.x, 0, q.z))
        return q - r.normalized() * min(push, .012) if r.length > .02 else q
    vm.bmesh.ops.subdivide_edges(shell, edges=[e for e in shell.edges if abs(e.verts[0].co.y - e.verts[1].co.y) > .06], cuts=3)
    b.add(vm.deform(shell, beaten), lambda co: sea.blend(sea.rgb("8A5426"), sea.rgb("E2A25C"), smoothstep(-.42, -.10, co[1]) * .5 + .5 * (.5 + .5 * math.sin(co[0] * 60) * math.sin(co[1] * 48 + 1))))
    b.add(vm.moved(vm.loft([(-.434, .186, .134, 3.2), (-.30, .148, .100, 3.2), (-.12, .090, .054, 3)], 24, cap0=None, cap1=0), rot()), "4A2C16n")
    for q in (-1, 1):           # the folded seams with their rivets
        b.add(vm.tube([(q * x, y, 0) for y, x, *_ in rows[1:]], .010, 6), COPPER + "m")
        for y, x in ((-.14, .121), (-.24, .147), (-.34, .173)):
            b.add(vm.ellipsoid(.012, .012, .012, 7, 5), "F0C080m", tr(q * x, y, .012))
    b.add(vm.loft([(-.428, .200, .148, 3.2), (-.440, .200, .148, 3.2)], 32, cap0=None, cap1=None), COPPER + "m")
    b.add(k.sweep([Vector((math.sin(a) * .152, -.405, math.cos(a) * .104)) for a in [math.tau * i / 28 for i in range(28)]], (0, 1, 0), k.ring_pts(.0075, .0075, 5), close=True), "var:_ring_mat", ao=False)
    c.add(vm.tube([(0, .02, 0), (0, -.20, 0), (0, -.335, 0)], .010, 6), LEATHER)
    c.add(vm.lathe([(.0, -.405), (.030, -.394), (.040, -.366), (.028, -.335), (.0, -.322)], 12), WOOD_DK)


def lamb(s):
    """Asleep on her shoulder in a sling of checked cloth."""
    q, t, rnd = s.on("_lantern"), s.on("torso"), random.Random(8)
    # The sling round her chest.
    for off, col in ((0, "B4622E"), (.024, "E9D2A2"), (-.024, "E9D2A2")):
        band = [ringer.mantle(d, w, .030) + Vector((0, off * .6, 0)) for d, w in ((96, .34), (62, .46), (28, .66), (0, .84), (-32, .96))]
        t.add(vm.ribbon(sea.smooth(band, 3), [Vector((p.x, .3, p.z)).normalized() for p in sea.smooth(band, 3)], .026, .008), col + "n")
    cup = [[Vector((math.sin(a) * (.085 + .030 * v), .004 + .070 * v ** 1.6 + .018 * math.cos(a * 2) * v, math.cos(a) * (.125 + .035 * v) + .004)) for v in (0, .35, .7, 1)] for a in [math.tau * i / 26 for i in range(27)]]
    o, l = k.shell(cup, .010)
    q.add(o, "B4622E")
    q.add(l, "E9D2A2n")
    q.add(vm.ellipsoid(.086, .018, .126, 16, 6), "B4622E", tr(0, .008, .004))
    q.add(vm.tube([c[-1] for c in cup], .008, 5), "E9D2A2n")
    # A round woolly back, a small dark-nosed head laid on the rim.
    spots = []
    for i in range(40):
        z = 1 - 2 * (i + .5) / 40
        a, r = i * 2.39996, math.sqrt(1 - z * z)
        p = Vector((math.cos(a) * r * .064, .078 + z * .054, math.sin(a) * r * .098 - .018))
        if p.y > .040:
            spots.append((p, rnd.uniform(.028, .036)))
    fleece(q, spots)
    q.add(vm.ellipsoid(.062, .052, .094, 12, 8), FLEECE, tr(0, .078, -.018))
    m = tr(.012, .108, .108) @ rot(x=22, y=10, z=-8)
    q.add(vm.loft([(-.036, .033, .034, 2), (.0, .040, .040, 2.1), (.042, .030, .030, 2.1), (.068, .022, .021, 2.1)], 14, cap0=.6, cap1=.5), "F3DFC4", m @ rot(x=90))
    q.add(vm.ellipsoid(.0125, .009, .008, 8, 5), "8A5A4A", m @ tr(0, -.002, .080))
    for x in (-1, 1):
        # Closed eyes, ears that hang, a tuft between them.
        q.add(vm.tube([m @ Vector((x * .036, .010, .034)), m @ Vector((x * .0405, .003, .024)), m @ Vector((x * .039, .009, .013))], .0030, 4), "3A2A20n")
        q.add(vm.moved(sky.leaf(.062, .034, .008, .012), rot(z=-112 * x)), "F3DFC4", m @ tr(x * .030, .016, -.012))
    fleece(q, [(m @ Vector((x, .036 + .004 * (i % 2), -.012 + .014 * (i // 3))), .019) for i, x in enumerate((-.020, 0, .020, -.012, .012))])
    for x in (-1, 1):
        q.add(vm.tube([(x * .040, .052, .075), (x * .052, .066, .120), (x * .046, .046, .146)], .011, 7), "F3DFC4")
        q.add(vm.ellipsoid(.013, .012, .015, 8, 5), "5A4030", tr(x * .045, .040, .152))


def belt(s):
    """Small cow bells and a wooden cup on the belt."""
    for name, q in (("_cords_l", 1), ("_cords_r", -1)):
        pen, c = s.on(name), Vector((.16 * q, .10, .15))
        for deg, ln, z in ((36, .10, 1.0), (56, .17, 1.25), (82, .12, 1.05)):
            p = own.BODY.around(deg * q, .055, .086)[0] - c
            o = Vector((math.sin(math.radians(deg * q)), 0, math.cos(math.radians(deg)))) * .03
            e = p + o + Vector((0, -ln, 0))
            pen.add(vm.tube([p + Vector((0, .02, 0)), p.lerp(e, .5) + o * .2, e], .0050, 5), LEATHER + "n")
            pen.add(vm.loft([(.0, .014 * z, .010 * z, 2.6), (-.022 * z, .022 * z, .016 * z, 3), (-.058 * z, .034 * z, .025 * z, 3)], 14, cap0=.4, cap1=0), COPPER + "m", tr(*e) @ rot(y=deg * q))


def build(b):
    s = Skin(b, __file__)
    drop = list(range(13, 19)) + list(range(24, 76)) + [95] + list(range(97, 98)) + list(range(116, 127)) + list(range(129, 165))
    change = night.repaint(s, {"B5763A": COPPER + "m", "7C4C26": "6A4020m", "CFA653": "D9B060", "E4DBC2": "F2E4C4", "B9AC8C": "CDB88E", "F1EBDB": FLEECE, "6B4A30": LEATHER, "3E2A1B": WOOD_DK, "4B4A45": LEATHER,
                               "3F4A32": "A8794A", "1C1A16": "2C1F14", "F0E6CC": FLEECE, "36402B": "5C4632"},
                           {"hull": ringer.by_height("8E9A62", "D8CBA2", -.92, -.35), "paint2": lambda co: sea.blend(sea.rgb(WOOL_DK), sea.rgb(WOOL), .55 + .45 * math.sin(co[0] * 70 + co[1] * 55) * math.sin(co[2] * 66))})
    s.body(drop=drop, change=change)
    cloak(s)
    meadow(s)
    hat(s)
    crook(s)
    lamb(s)
    belt(s)
    slim(b, .66, 60, skip=("team", "var"))
