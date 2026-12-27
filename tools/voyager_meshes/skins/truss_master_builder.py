"""Master Builder (Flagship): Truss.

An old surveyor of a drone: hard hat, brush of a mustache, a paper plan in his
claw and a pencil where the rivet driver was. At level 6 a scaffold tower with a
half built keep climbs his back; at level 12 the drawing itself has got up, a
castle of blue and white lines whose stones turn solid from the ground.
"""

import math
import random

import vm
from skinkit import Skin
from skins import _worlds as w
from vm import Vector, lerp, rot, scl, smoothstep, tr
from voyagers import o6kit as k

PAPER, INK, LINE = "F4EBD8", "2F62C0", "DDEEFFg"
WOOD, WOOD_DK, ROPE = "C08A4E", "7E5430", "E3CFA0"
HAT = "FFC23A"
STONE = ("9A98A4", "D8D4CC")
SKY = "4C8CF0a"
R = (.412, .385, .412)


def rod(a, c, r=.012, segs=5):
    return vm.tube([Vector(a), Vector(c)], r, segs)


def hull(s, form):
    p = s.on("_hull")
    base = (PAPER, "D9B27A", "1D3F8E")[form - 1]
    p.add(w.ball(R, 30, 18, lambda d: 0), w.rise(w.shade(base, -.28), base, -.3, .15))
    lines = []
    for y in (-.62, -.32, .34, .62):
        e = math.sqrt(1 - y * y)
        lines.append(vm.moved(vm.torus(e * R[0] * 1.004, .0045, 36, 4), tr(0, y * R[1], 0)))
    for i in range(6):
        lines.append(vm.moved(vm.torus(R[0] * 1.004, .0045, 36, 4), rot(y=30 * i) @ scl(1, .934, 1) @ rot(x=90)))
    if form == 2:
        # Planks: dark gaps instead of drawn lines, and nails.
        w.bare(p, vm.merge(*lines), WOOD_DK)
    elif form == 3:
        p.add(vm.merge(*lines), LINE)
    else:
        w.bare(p, vm.merge(*lines), INK)
    # A drawn compass on each cheek.
    for q in (-1, 1):
        m = rot(y=62 * q) @ tr(0, .165, .388) @ rot(x=-24)
        pts = [((.075, .026)[i % 2] * math.sin(math.pi * i / 4), (.075, .026)[i % 2] * math.cos(math.pi * i / 4)) for i in range(8)][::-1]
        w.bare(p, vm.slab(pts, .012, 0, 1), (INK, "FFC23A", "FFE08A")[form - 1], m, flat=True)
        w.bare(p, vm.moved(vm.torus(.056, .005, 18, 4), rot(x=90)), (INK, WOOD_DK, "FFFFFF")[form - 1], m @ tr(0, 0, .002))
    # Rivets of brass round the waist, over his own team lights.
    for y in (-.012, .068):
        p.add(vm.torus(.413, .012, 36, 5), "D9A33Cm", tr(0, y, 0))
    # The mustache: a builder's brush, parted in the middle.
    for q in (-1, 1):
        for j, (x, y, z, ln) in enumerate(((.035, -.155, .425, .150), (.070, -.150, .420, .135), (.105, -.140, .405, .110))):
            w.vine(p, [Vector((q * x * .4, y + .03, z)), Vector((q * (x + .055), y - .012 * j, z + .018)), Vector((q * (x + ln), y - .060 + .045 * j, z - .055))], .034, .008, w.rise("B9C4D6", "FFFFFF", -.22, -.12), segs=6)
    # The hard hat, tipped back, with a lamp; in form 3 a master's gold crown on it.
    m = tr(0, .195, -.035) @ rot(x=-9)
    p.add(vm.lathe([(.395, -.012), (.400, .010), (.330, .026), (.318, .085), (.262, .162), (.155, .214), (.001, .232)], 26), HAT, m)
    w.vine(p, [Vector((0, .110, .300)), Vector((0, .190, .200)), Vector((0, .234, 0)), Vector((0, .190, -.200)), Vector((0, .110, -.300))], .022, .022, w.shade(HAT, -.16), m, segs=6, per=3)
    for q in (-1, 1):
        w.vine(p, [Vector((.105 * q, .185, .155)), Vector((.115 * q, .222, 0)), Vector((.105 * q, .185, -.155))], .014, .014, w.shade(HAT, -.16), m, segs=5, per=3)
    p.add(vm.lathe([(.330, .026), (.338, .048), (.326, .070)], 26, False, False), "team", m)
    p.add(vm.moved(vm.cylinder(.044, .044, .035, 12), rot(x=90)), "4A4E5A", m @ tr(0, .100, .300), flat=True)
    p.add(vm.moved(vm.cylinder(.034, .034, .010, 12), rot(x=90)), "core", m @ tr(0, .100, .335), flat=True)
    if form == 3:
        for i in range(10):
            p.add(k.block(.055, .060, .026, .004), "F2C24Am", m @ rot(y=36 * i) @ tr(0, .100, .322) if i else m @ tr(0, .155, .285), flat=True)


def sheet(p, m, wide, high, form, lines):
    """A drawing: paper that curls at both ends, and what is drawn on it."""
    n = 10
    prof = []
    for i in range(n + 1):
        t = i / n * 2 - 1
        prof.append((t * wide / 2, .030 * abs(t) ** 3))
    bm = vm.bmesh.new()
    rows = [[bm.verts.new((x, y, z + o)) for x, z in prof] for o in (.003, -.003) for y in (high / 2, -high / 2)]
    for i in range(n):
        bm.faces.new((rows[1][i], rows[1][i + 1], rows[0][i + 1], rows[0][i]))
        bm.faces.new((rows[2][i], rows[2][i + 1], rows[3][i + 1], rows[3][i]))
    a, b = (PAPER, "FFFFFF") if form == 1 else ("2A5CC0", "3F78E0")
    p.add(bm, w.rise(a, b, -high / 2, high / 2), m)
    for q in (-1, 1):
        p.add(vm.cylinder(.017, .017, high + .02, 8), "FFFFFF" if form == 1 else "5C92F0", m @ tr(q * wide / 2, -high / 2 - .01, .038))
    marks = [vm.moved(k.bar(math.hypot(c[0] - a_[0], c[1] - a_[1]) + .004, .006, .003), tr((a_[0] + c[0]) / 2, (a_[1] + c[1]) / 2, .0065) @ rot(z=math.degrees(math.atan2(c[1] - a_[1], c[0] - a_[0])))) for a_, c in lines]
    w.bare(p, vm.merge(*marks), INK if form == 1 else "FFFFFF", m, flat=True)


CASTLE = [((-.12, -.075), (.12, -.075)), ((-.12, -.075), (-.12, .055)), ((.12, -.075), (.12, .055)), ((-.06, -.075), (-.06, .03)), ((.06, -.075), (.06, .03)), ((-.06, .03), (.06, .03)), ((-.12, .055), (-.06, .055)), ((.06, .055), (.12, .055)), ((-.12, .055), (-.09, .095)), ((-.09, .095), (-.06, .055)), ((.12, .055), (.09, .095)), ((.09, .095), (.06, .055)), ((-.018, -.075), (-.018, -.03)), ((.018, -.075), (.018, -.03)), ((-.018, -.03), (.018, -.03))]


def tools(s, form):
    c = s.on("_claw")
    sheet(c, tr(-.045, -.115, .405) @ rot(x=-24, y=-14), .335, .225, form, CASTLE)
    c.add(k.block(.09, .035, .10, .008), "4A4E5A", tr(-.055, -.20, .345), flat=True)
    for q in (-1, 1):
        c.add(k.shard([(-.055 + q * .035, -.215, .33), (-.055 + q * .035, -.17, .36), (-.055 + q * .05, -.17, .41), (-.055 + q * .025, -.20, .41), (-.055 + q * .05, -.215, .37)], .003), "D9A33Cm", flat=True)
    # The pencil: a carpenter's, as long as his arm. It points along the shot.
    d = s.on("_driver")
    m = tr(.055, -.18, .235) @ rot(x=90)
    d.add(vm.lathe([(.055, -.03), (.060, .10)], 6), HAT if form < 3 else "3F78E0", m, flat=True)
    d.add(vm.lathe([(.060, .10), (.022, .205)], 6), "EBCB9A", m, flat=True)
    d.add(vm.lathe([(.022, .205), (.004, .255)], 6), "core", m, flat=True)
    for y in (-.035, .000):
        d.add(vm.lathe([(.060, y - .010), (.066, y), (.060, y + .010)], 8), "C9D0D3m", m, flat=True)
    d.add(vm.lathe([(.001, -.105), (.045, -.100), (.054, -.080), (.054, -.040)], 10), "FF8FA8", m)
    # Four plates that lock outward: rules and set squares, then planks, then walls.
    for i in range(4):
        p = s.on("_plates[%d]" % i)
        at = tr(0, -.205, .385) @ rot(x=20)
        if form == 1:
            p.add(k.block(.335, .080, .022, .005), HAT, at, flat=True)
            w.bare(p, vm.merge(*[vm.moved(k.bar(.006, .034 if j % 4 == 0 else .020, .004), tr(-.150 + .025 * j, .026 - (.007 if j % 4 == 0 else 0), .013)) for j in range(13)]), "2B2B36", at, flat=True)
        elif form == 2:
            for j in range(3):
                p.add(k.block(.34 - .02 * (j % 2), .040, .024, .004), (WOOD, w.shade(WOOD, -.14), w.shade(WOOD, .12))[j], at @ tr(.006 * (j - 1), .045 - .045 * j, 0), flat=True)
            for q in (-1, 1):
                p.add(k.block(.030, .150, .014, .003), WOOD_DK, at @ tr(.115 * q, 0, .018), flat=True)
        else:
            wall(p, at @ tr(0, -.075, 0), .335, .110, .032, .55, 4)
        w.bare(p, k.bar(.10, .012, .006), "FFFFFF", at @ tr(0, -.055, .018), flat=True)


def tubes(s, form):
    """Rolled drawings in a quiver at his right side."""
    p = s.on("_tubes")
    p.add(vm.lathe([(.062, -.16), (.074, -.14), (.080, .05), (.072, .06)], 12), "8A4E32")
    p.add(vm.torus(.080, .012, 14, 5), "D9A33Cm", tr(0, .035, 0))
    s.band("_tubes", (0, -.045, 0), .078, thick=.010)
    for i in range(3 + form):
        a = i * 2.4
        m = tr(.034 * math.sin(a), -.10, .034 * math.cos(a)) @ rot(x=6 * math.cos(a), z=-6 * math.sin(a))
        h = .30 + .035 * (i % 3)
        tone = PAPER if i % 2 or form == 1 else "4C82E0"
        p.add(vm.lathe([(.022, 0), (.022, h), (.010, h), (.010, h - .03)], 9), tone, m)
        p.add(vm.torus(.0235, .005, 9, 4), ("C24E36", INK, "3E8A7A")[i % 3], m @ tr(0, h * .72, 0))


def hanging(s, form):
    t = s.on("_tags")
    # A plumb bob and a folding rule.
    t.add(rod((0, .02, 0), (0, -.13, 0), .005), "FFFFFFn")
    t.add(vm.lathe([(.006, -.115), (.026, -.135), (.024, -.165), (.001, -.225)], 10), "D9A33Cm")
    for i in range(3):
        t.add(k.block(.010, .12, .026, .002), HAT if i % 2 else PAPER, tr(.018 + .010 * i, -.075, -.050) @ rot(x=(-14, 12, -4)[i]), flat=True)
    b = s.on("_beacon")
    # A tiny golden level turns where the beacon did.
    b.add(k.block(.115, .034, .034, .006), "D9A33Cm", tr(0, .085, 0), flat=True)
    b.add(vm.ellipsoid(.024, .012, .012, 8, 5), "core", tr(0, .104, 0))
    b.add(vm.cylinder(.010, .010, .075, 6), "4A4E5A")


def easel(s):
    """Form 1: a tripod with the brass instrument, and the ranging poles."""
    f = s.on("_scaffold")
    for x, tone in ((-.115, 0), (.115, 1)):
        for i in range(7):
            f.add(vm.moved(vm.cylinder(.017, .017, .100, 7), tr(x, -.12 + .100 * i, -.035) @ rot(z=-3 * (1 if x > 0 else -1))), ("FF8A2E", "FFFFFF")[(i + tone) % 2], flat=True)
    f.add(k.block(.36, .040, .060, .006), WOOD, tr(0, .02, -.035), flat=True)
    f.add(k.block(.33, .040, .060, .006), WOOD, tr(0, .27, -.035), flat=True)
    # The rolled ground plan across his back, tied with tape.
    f.add(vm.moved(vm.cylinder(.060, .060, .50, 14), tr(-.25, .145, -.090) @ rot(z=-90)), PAPER)
    f.add(vm.moved(vm.cylinder(.046, .046, .52, 14), tr(-.26, .230, -.080) @ rot(z=-90)), "4C82E0")
    for x in (-.15, .15):
        f.add(vm.moved(vm.torus(.060, .010, 14, 5), tr(x, .145, -.090) @ rot(z=90)), "team")
    t = s.on("_scaffold_top")
    # The instrument: a brass eye that looks about.
    t.add(vm.lathe([(.055, -.05), (.060, -.03), (.030, -.02), (.026, .02)], 12), "D9A33Cm")
    for q in (-1, 1):
        t.add(k.block(.016, .110, .040, .004), "D9A33Cm", tr(.052 * q, .065, 0), flat=True)
    t.add(vm.moved(vm.lathe([(.030, -.10), (.034, -.09), (.034, .06), (.044, .07), (.044, .105)], 12), rot(x=90) @ tr(0, 0, -.095)), "3A3F4A", tr(0, 0, 0))
    t.add(vm.moved(vm.cylinder(.036, .036, .006, 12), tr(0, .095, .103) @ rot(x=90)), "8FD4FFg")


def ladder(p, a, c, wide, rungs):
    a, c = Vector(a), Vector(c)
    x = Vector((wide / 2, 0, 0))
    p.add(vm.merge(rod(a - x, c - x, .009, 4), rod(a + x, c + x, .009, 4), *[rod(a.lerp(c, (i + .5) / rungs) - x, a.lerp(c, (i + .5) / rungs) + x, .007, 4) for i in range(rungs)]), HAT)


def scaffold(s):
    """Form 2: three stages of poles and planks round a keep half its height."""
    f, t = s.on("_scaffold"), s.on("_scaffold_top", like="_scaffold")
    X, Z0, Z1 = .235, .085, -.185
    for lo, hi, p in ((-.16, .30, f), (.30, .66, t)):
        poles = [rod((q * X, lo, z), (q * X, hi, z), .014, 6) for q in (-1, 1) for z in (Z0, Z1)]
        poles += [rod((q * X, lo + .02, Z1), (-q * X, hi - .03, Z1), .009, 5) for q in (-1, 1)]
        poles += [rod((q * X, lo + .02, Z1), (q * X, hi - .03, Z0), .009, 5) for q in (-1, 1)]
        p.add(vm.merge(*poles), WOOD)
        p.add(vm.merge(*[vm.moved(vm.torus(.018, .007, 8, 4), tr(q * X, y, z)) for q in (-1, 1) for z in (Z0, Z1) for y in (lo + .03, hi - .03)]), ROPE + "n")
    for y, p in ((.055, f), (.300, f), (.520, t)):
        for j in range(5):
            p.add(k.block(X * 2 + .09, .016, .052, .003), (WOOD, w.shade(WOOD, .14), w.shade(WOOD, -.10))[j % 3], tr(.012 * (j % 2), y, Z0 + .002 - .068 * j), flat=True)
    for y, p in ((.14, f), (.40, t)):
        p.add(vm.merge(rod((-X, y, Z1 - .01), (X, y, Z1 - .01), .008), rod((-X, y, Z0 + .01), (X, y, Z0 + .01), .008)), ROPE)
    # The keep, solid below and still courses of loose stone on top.
    keep(f, tr(0, -.10, -.050), .125, .52, 1.0)
    keep(t, tr(0, .42, -.050), .120, .13, .45)
    ladder(f, (.165, .06, Z0 + .045), (.120, .33, Z0 + .012), .075, 6)
    ladder(t, (-.165, .30, Z0 + .045), (-.120, .56, Z0 + .012), .075, 6)
    # Pots of lime, a barrow of stone, a lamp on each stage in the team's color.
    for x, y, p in ((-.16, .30, f), (.17, .53, t)):
        p.add(vm.cylinder(.028, .034, .050, 9), "8A8E9C", tr(x, y + .01, .055))
        p.add(vm.cylinder(.028, .028, .006, 9), "FFFFFF", tr(x, y + .056, .055))
    for q in (-1, 1):
        f.add(k.block(.030, .050, .030, .005), "team", tr(q * (X + .020), .20, Z0 + .012), flat=True)
        t.add(k.block(.030, .050, .030, .005), "team", tr(q * (X + .020), .46, Z0 + .012), flat=True)
    s.light("_scaffold", (0, .225, Z1 - .022), .24, high=.036)
    # The hoist: a jib with a wheel, and the bucket it lets down.
    t.add(rod((.235, .60, -.05), (.400, .655, -.05), .014, 6), WOOD_DK)
    t.add(rod((.235, .50, -.05), (.340, .630, -.05), .010, 5), WOOD_DK)
    t.add(vm.moved(vm.torus(.030, .010, 12, 5), tr(.395, .640, -.05) @ rot(x=90)), "4A4E5A")
    b = s.on("_bucket")
    b.add(rod((0, 0, 0), (0, -.20, 0), .005), ROPE + "n")
    b.add(vm.lathe([(.030, -.285), (.044, -.215)], 10), WOOD_DK)
    b.add(vm.torus(.043, .006, 10, 4), "4A4E5A", tr(0, -.218, 0))
    for i in range(3):
        w.bare(b, k.bar(.032, .026, .030), STONE[i % 2], tr(.016 * (i - 1), -.212 + .010 * (i % 2), .010 * (i - 1)) @ rot(y=40 * i), flat=True)
    # A pennant on the top.
    t.add(rod((-.235, .64, .085), (-.235, .80, .085), .008), WOOD_DK)
    w.flag(t, tr(-.225, .755, .085), .13, .075, "FF9A2E", 0, 1)


def keep(p, m, r, h, solid, seed=3):
    """A round tower of big stones: rows, some left out near the top."""
    rng, rows = random.Random(seed), max(int(h / .055), 1)
    p.add(vm.cylinder(r * .86, r * .86, h * (1 if solid > .9 else .3), 14), "6E6C78", m)
    by = {}
    for j in range(rows):
        for i in range(9):
            if j / rows > solid and rng.random() < .55:
                continue
            c = (STONE[0], STONE[1], "B9B5B4")[rng.randrange(3)]
            by.setdefault(c, []).append(vm.moved(k.bar(r * .66, .046, .040), rot(y=40 * i + 20 * (j % 2)) @ tr(0, .028 + .055 * j, r * .90)))
    for c, parts in by.items():
        p.add(vm.merge(*parts), c, m, flat=True)


def wall(p, m, wide, high, thick, solid, merlons):
    """Castle wall drawn in lines of light, stone up to `solid` of its height."""
    z = thick / 2
    if solid > 0:
        p.add(k.block(wide, high * solid, thick, .003), w.rise(STONE[0], STONE[1], 0, high), m @ tr(0, high * solid / 2, 0), flat=True)
    if solid < 1:
        p.add(k.bar(wide, high * (1 - solid), thick), SKY, m @ tr(0, high * (1 + solid) / 2, 0), flat=True)
    lines = []
    for q in (-1, 1):
        for x in (-wide / 2, wide / 2):
            lines.append(rod((x, high * solid, q * z), (x, high, q * z), .0045, 4))
        lines.append(rod((-wide / 2, high, q * z), (wide / 2, high, q * z), .0045, 4))
    p.add(vm.merge(*lines), LINE, m)
    if merlons:
        step = wide / merlons
        for i in range(merlons):
            p.add(k.bar(step * .52, high * .22, thick), STONE[1] if solid > .5 else SKY, m @ tr(-wide / 2 + step * (i + .5), high * 1.11, 0), flat=True)


def turret(p, r, h, solid, roof=.16, seed=0):
    """A round tower on the floor of its pivot: stone, then light, then a roof
    that is still only lines."""
    n = 10
    if solid:
        p.add(vm.cylinder(r, r, h * solid, n), w.rise(STONE[0], STONE[1], 0, h), flat=True)
        rng, bits = random.Random(seed), []
        for i in range(9):
            bits.append(vm.moved(k.bar(r * .5, .022, .010), rot(y=36 * rng.randrange(10)) @ tr(0, rng.uniform(.1, .9) * h * solid, r * .955)))
        w.bare(p, vm.merge(*bits), "7E7C8A", flat=True)
    p.add(vm.moved(vm.cylinder(r, r, h * (1 - solid), n), tr(0, h * solid, 0)), SKY, flat=True)
    ring = lambda y, rr: vm.moved(vm.torus(rr, .0045, n * 2, 4), tr(0, y, 0))
    lines = [ring(h * solid, r * 1.01), ring(h, r * 1.01), ring(h, r * 1.28)]
    for i in range(0, n, 2):
        a = math.tau * (i + .0) / n
        o = Vector((math.sin(a), 0, math.cos(a)))
        lines.append(rod(o * r + Vector((0, h * solid, 0)), o * r + Vector((0, h, 0)), .0042, 4))
        lines.append(rod(o * r * 1.28 + Vector((0, h, 0)), (0, h + roof, 0), .0042, 4))
    p.add(vm.merge(*lines), LINE)
    p.add(vm.lathe([(r * 1.24, h), (.002, h + roof * .97)], n), SKY, flat=True)
    p.add(w.panes([(rot(y=a) @ tr(0, h * .58, r * 1.012), r * .42, h * .15) for a in (0, 90, 180, 270)]), w.LAMP, flat=True)


def castle(s):
    """Form 3: the castle in the air over his back, finishing itself."""
    c = s.on("_castle")
    # The ground it stands on: a slab of drawing board with a ruled edge.
    c.add(k.shard([(x * .30, 0, z * .185) for x in (-1, 1) for z in (-1, 1)] + [(x * .17, -.085, z * .09) for x in (-1, 1) for z in (-1, 1)], .008), "2A5CC0", flat=True)
    c.add(vm.merge(*[rod(a, b, .006, 4) for a, b in (((-.305, .002, .19), (.305, .002, .19)), ((-.305, .002, -.19), (.305, .002, -.19)), ((-.305, .002, -.19), (-.305, .002, .19)), ((.305, .002, -.19), (.305, .002, .19)))]), LINE)
    s.band("_castle", (0, -.045, 0), .235, (1, .60), thick=.013)
    for n, off, wide in ((0, .135, .40), (2, .135, .40), (1, .240, .22), (3, .240, .22)):
        wall(c, rot(y=90 * n) @ tr(0, 0, off), wide, .165, .030, .62 if n != 2 else .85, 5 if n % 2 == 0 else 3)
    # Gate with a lit arch.
    c.add(k.block(.125, .190, .060, .004), STONE[1], tr(0, .095, .140), flat=True)
    w.bare(c, vm.moved(vm.slab([(-.032, 0), (.032, 0), (.032, .07), (.018, .098), (0, .108), (-.018, .098), (-.032, .07)], .008, 0, 1), tr(0, .004, .172)), "3A2A1E", flat=True)
    c.add(w.panes([(tr(0, .145, .1712), .030, .030)]), w.LAMP, flat=True)
    # The bridge is still a drawing: it reaches out toward his hat.
    c.add(vm.merge(rod((-.04, .004, .172), (-.04, -.02, .270), .005, 4), rod((.04, .004, .172), (.04, -.02, .270), .005, 4), *[rod((-.04, .004 - .005 * i, .19 + .02 * i), (.04, .004 - .005 * i, .19 + .02 * i), .004, 4) for i in range(5)]), LINE)
    for i in range(4):
        turret(s.on("_towers[%d]" % i), .058, (.255, .215, .235, .275)[i], (.72, .50, .30, .60)[i], .125, i)
    turret(s.on("_castle_top"), .088, .375, .52, .165, 9)
    t = s.on("_castle_top")
    t.add(rod((0, .53, 0), (0, .640, 0), .006), LINE)
    w.flag(t, tr(.006, .605, 0), .115, .060, "FF9A2E", 0, 1)
    # Stones on their way up.
    for i in range(6):
        a = i * 1.05
        w.bare(c, k.bar(.034, .024, .026), STONE[i % 2], tr(.36 * math.sin(a), -.04 + .055 * i, .22 * math.cos(a)) @ rot(y=50 * i, x=20), flat=True)
    # The arms that hold it: two dividers, points down on his back plate.
    f = s.on("_scaffold")
    for q in (-1, 1):
        f.add(k.shard([(q * .03, .16, -.02), (q * .06, .16, -.02), (q * .045, .16, -.055), (q * .20, -.14, -.01), (q * .205, -.14, -.035)], .004), "D9A33Cm", flat=True)
    f.add(vm.moved(vm.cylinder(.040, .040, .050, 12), tr(0, .160, -.060) @ rot(x=90)), "D9A33Cm", flat=True)


def build(b, form):
    s = Skin(b, __file__, form)
    s.body(keep=["eye", "thrusters", "arm", "hanging", 81, 82, 83, 84, 92, 93, 94, 95, 273, 274, 275, 276] if form < 3 else ["eye", "thrusters", "arm", 81, 82, 83, 84, 92, 93, 94, 95])
    hull(s, form)
    tools(s, form)
    tubes(s, form)
    hanging(s, form)
    (easel, scaffold, castle)[form - 1](s)
    w.slim(b, 24500)
