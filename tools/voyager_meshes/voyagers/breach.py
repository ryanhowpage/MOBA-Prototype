"""Breach, Engage (Kestrel boarding crew): first through the hole, eighty-one
boardings running.

Made by Opus 5.6 (Dec 2026): a hunched juggernaut in faceted boarding plate,
the sealed helmet sunk into a tall blast collar with only the lit T of its
visor showing. Chevron vents glow in the breastplate. The plating is rebuilt
so often that nothing matches: a hazard-striped left shoulder, a right one
patched in red primer with fat weld seams, repair tags on the belt. Only the
ram is original: a scarred steel breaching ram on the left forearm, tallied
with every boarding, ringed with charge coils, its head set with teeth.
"""

import math

import vm
from vm import Vector, lerp, rot, smoothstep, tr
from voyagers import o6kit as k

PLATE = "hull+ink"                    # charcoal
YELLOW = "paint2+ink"
SUIT = "rgb:6B6156+ink"               # ballistic cloth under the plate
STEEL = "rgb:8B8D8E+metal+ink"
WORN = "rgb:B4B2AB+metal+ink"         # the old ram, rubbed bright
BLACK = "rgb:1C1B1C"
GLOVE = "rgb:5A4434+ink"
PAINT = "rgb:FFFFFF+ink"              # painted per vertex: tags, line
PATCH = "rgb:FFFFFF"                  # the same without an outline: mends lie flat on their plate
VENT, RING = "var:_vent_mat", "var:_ring_mat"

PRIMER, WELD, LINE, CREAM = "9A4A33", "8F8A80", "D9682B", "E9E0C8"

BODY = k.Skin([(.755, .200, .150), (.700, .310, .205), (.600, .372, .243), (.460, .372, .252), (.320, .335, .235), (.180, .295, .212),
               (.050, .290, .205), (-.060, .262, .188)], 2.9)


def flat_color(hexa):
    c = tuple(k.srgb(hexa))
    return lambda co: c


def octo(w, d=None):
    d = w if d is None else d
    return k.chamfered(w, d, min(w, d) * .29)


def drum(rows, axis="y"):
    """An eight-sided body through (position, width) rows along Y or Z."""
    pts = [(0, p, 0) if axis == "y" else (0, 0, p) for p, _ in rows]
    return k.sweep(pts, (1, 0, 0), [octo(*w) if isinstance(w, tuple) else octo(w) for _, w in rows])


def both(points):
    return [(x * s, y, z) for x, y, z in points for s in (-1, 1)]


def rivets(b, spots, role, bone, at, r=.013, local=None):
    """Domed rivets as one piece from [(point, normal)]."""
    b.add(vm.merge(*[vm.moved(vm.ellipsoid(r, r, r * .7, 6, 4), k.place(p, n)) for p, n in spots]), role, bone, at=at, local=local)


def weld(points, r=.011):
    """A fat hand-laid weld bead."""
    pts = [Vector(p) for p in points]
    out = []
    for a, c in zip(pts, pts[1:]):
        n = max(1, round((c - a).length / .020))
        out += [a.lerp(c, i / n) for i in range(n)]
    out.append(pts[-1])
    return vm.tube(out, r, 5, [r * (1.15 if i % 2 else .75) for i in range(len(out))])


# ------------------------------------------------------------------ helmet

HELM = k.Skin([(.140, .070, .085), (.112, .116, .130), (.055, .148, .162), (-.030, .156, .170), (-.100, .146, .163), (-.165, .112, .130)], 2.7)


def helmet(b):
    h = b.bone("head")
    add = lambda bm, role, local=None, **kw: b.add(bm, role, h, at="head", local=local, **kw)
    add(HELM.mesh(26, cap0=.15, cap1=0), PLATE)
    # The lit T, deep between brow and cheek plates.
    slit, _ = HELM.sheet(-66, 66, [.040, -.010], .010, .008, 13)
    stem, _ = HELM.sheet(-15, 15, [-.004, -.065, -.128], .010, .008, 4)
    add(vm.merge(slit, stem), "core", ao=False)
    # Brow: a hooded yellow plate that marks where he looks from above.
    add(k.shard(both([(.158, .046, .085), (.108, .044, .190), (.040, .044, .216), (.142, .096, .070), (.092, .108, .150), (.034, .112, .172),
                      (.152, .050, .030), (.120, .100, .020)]), .007), YELLOW, flat=True)
    # Cheek plates, meeting the stem of the T.
    for s in (-1, 1):
        pts = [(.042, -.016, .204), (.100, -.016, .186), (.164, -.016, .090), (.040, -.150, .184), (.082, -.158, .165), (.146, -.140, .070),
               (.042, -.016, .140), (.150, -.016, .030), (.040, -.150, .110), (.130, -.140, .020)]
        add(k.shard([(x * s, y, z) for x, y, z in pts], .007), STEEL, flat=True)
        # Breather can on each jaw.
        can = tr(.104 * s, -.092, .152) @ rot(y=36 * s) @ rot(x=90)
        add(vm.cylinder(.041, .041, .034, 12, .006), BLACK, can)
        add(vm.cylinder(.031, .027, .016, 8, .004), YELLOW, can @ tr(0, .032, 0))
        # Hinge bolt at the temple.
        add(vm.cylinder(.034, .030, .022, 8, .004), STEEL, tr(.156 * s, .020, .000) @ rot(z=-90 * s))
    # A ridge over the crown and a dent mended with a weld.
    crown = [(0, .104, .168), (0, .134, .112), (0, .158, .050), (0, .162, -.020), (0, .138, -.095), (0, .080, -.150)]
    add(k.sweep(crown, (1, 0, 0), k.chamfered(.050, .030, .008)), STEEL, flat=True)
    add(weld([HELM.around(a, y, .004)[0] for a, y in ((-118, .085), (-128, .050), (-120, .015), (-132, -.025))], .008), PATCH, color=flat_color(WELD))


# ------------------------------------------------------------------ torso

def body(b, hips, torso, legs):
    waist = vm.split(torso, hips, .12, .20)
    b.add(BODY.mesh(26, cap0=.2), SUIT, waist, at="torso")
    b.add(vm.loft([(.02, .272, .196, 2.8), (-.06, .262, .190, 2.8), (-.13, .205, .160, 2.6)], 18, cap0=None, cap1=.45), SUIT, hips, at="torso")
    breastplate(b, torso)
    collar(b, torso)
    seat(b, hips)
    # Belly lames, each tucked under the one above.
    for y0, y1, lift in ((.350, .262, .020), (.278, .190, .012)):
        out, _ = BODY.sheet([-70, -64], [70, 64], [y0, y1], lift, .016, 13)
        b.add(out, PLATE, waist, at="torso")
        b.add(vm.tube([BODY.around(a, y1, lift + .002)[0] for a in range(-64, 65, 16)], .009, 5), STEEL, waist, at="torso")
    # Back plate under the pack.
    out, _ = BODY.sheet(112, 248, [.69, .56, .40, .24], .016, .018, 9)
    b.add(out, PLATE, torso, at="torso")
    # Belt, with the team light all the way round, and a hull-plate buckle.
    b.add(vm.band(.150, .190, .318, .236, 2.9, .030, 28), BLACK, waist, at="torso")
    b.add(vm.band(.104, .150, .324, .242, 2.9, .034, 28), "team", waist, at="torso", ao=False)
    hexa = [(-.070, -.036), (0, -.074), (.070, -.036), (.070, .036), (0, .074), (-.070, .036)]
    b.add(k.plate(hexa, .034, .008), YELLOW, waist, at="torso", local=tr(0, .140, .250), flat=True)
    b.add(k.plate([(x * .55, y * .55) for x, y in hexa], .020, .004), BLACK, waist, at="torso", local=tr(0, .140, .266), flat=True)
    # Hip plates.
    for s in (-1, 1):
        p, n = BODY.around(62 * s, .000, .034)
        out = [(-.085, .080), (-.098, -.050), (-.050, -.150), (.050, -.150), (.098, -.050), (.085, .080)]
        at = k.place(p, n) @ rot(x=-10)
        b.add(k.shard(k.slate(out, .030, -.018, shrink=.78), .006), PLATE, hips, at="torso", local=at, flat=True)
        b.add(k.block(.130, .026, .012, .003), YELLOW, hips, at="torso", local=at @ tr(0, -.088, .030), flat=True)


def seat(b, hips):
    p, n = BODY.around(180, -.005, .026)
    out = [(-.130, .085), (-.150, -.030), (-.075, -.140), (.075, -.140), (.150, -.030), (.130, .085)]
    at = k.place(p, n) @ rot(x=-8)
    b.add(k.shard(k.slate(out, .034, -.020, shrink=.80), .007), PLATE, hips, at="torso", local=at, flat=True)
    b.add(k.block(.160, .026, .012, .003), YELLOW, hips, at="torso", local=at @ tr(0, -.076, .034), flat=True)


def breastplate(b, torso):
    add = lambda bm, role, local=None, **kw: b.add(bm, role, torso, at="torso", local=local, **kw)
    pts = both([(.310, .690, .110), (.385, .560, .110), (.318, .345, .110), (.110, .300, .150),
                (.215, .640, .262), (.275, .540, .308), (.235, .400, .304), (.085, .348, .306), (.180, .560, .322)])
    add(k.shard(pts, .010), PLATE, flat=True)
    # Yellow wings either side of the vent, one cut from a different sheet.
    for s in (-1, 1):
        wing = [(.186 * s, .568), (.258 * s, .530), (.228 * s, .408), (.176 * s, .394)]
        add(k.shard([(x, y, z) for x, y in wing for z in (.290, .326)], .005), YELLOW if s > 0 else STEEL, flat=True)
        rivets(b, [((x * s, y, .327), (0, 0, 1)) for x, y in ((.232, .520), (.212, .418))], BLACK, torso, "torso", .011)
    # The vent: a sunk hexagonal frame with three glowing chevrons.
    at = tr(0, .462, .318)
    w, h = .160, .112
    o = [(-w, -h * .45), (-w * .45, -h), (w * .45, -h), (w, -h * .45), (w, h * .72), (w * .72, h), (-w * .72, h), (-w, h * .72)]
    i = [(x * .82, y * .80) for x, y in o]
    loops = [[Vector((x, y, z)) for x, y in q] for q, z in ((o, -.030), (o, .012), ([(x * .96, y * .95) for x, y in o], .022), ([(x * 1.05, y * 1.06) for x, y in i], .022), (i, .012), (i, -.020))]
    bm = k.bmesh.new()
    vs = [[bm.verts.new(v) for v in lp] for lp in loops]
    for a, c in zip(vs, vs[1:]):
        for j in range(len(a)):
            m = (j + 1) % len(a)
            bm.faces.new((a[j], a[m], c[m], c[j]))
    k.bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    add(bm, STEEL, at, flat=True)
    add(vm.slab(i, .010, 0), BLACK, at @ tr(0, 0, .002), ao=False)
    for n in range(3):
        y, t = .052 - n * .046, .012
        half = .108 - n * .016
        v = [(-half, y + .012 + t), (-half, y + .012 - t), (0, y - .030 - t), (half, y + .012 - t), (half, y + .012 + t), (0, y - .030 + t)]
        add(vm.slab(v, .018, .003, 1), VENT, at @ tr(0, 0, .010), ao=False)
    rivets(b, [((x, y, .340), (0, 0, 1)) for x, y in ((-.146, .530), (.146, .530), (-.146, .424), (.146, .424))], BLACK, torso, "torso", .010)


def collar(b, torso):
    """The blast collar: open in front, tall behind the helmet."""
    def at(a, t, off=0.0):
        r, up = math.radians(a), (1 - math.cos(math.radians(a))) * .5
        rx, rz = lerp(.300, .282, t) + off, lerp(.205, .222, t) + off
        y = lerp(.640, lerp(.700, .885, smoothstep(.12, .85, up)), t)
        n = 2.0 / 2.6
        s, c = math.sin(r), math.cos(r)
        return Vector((math.copysign(abs(s) ** n, s) * rx, y, math.copysign(abs(c) ** n, c) * rz + .062 * t))
    # Padded neck behind the helmet, filling the collar.
    b.add(vm.loft([(.690, .250, .175, 2.5, 0, .010), (.722, .262, .186, 2.5, 0, .022), (.752, .236, .168, 2.5, 0, .030), (.784, .222, .160, 2.4, 0, .046),
                   (.812, .184, .138, 2.4, 0, .058), (.836, .150, .116, 2.3, 0, .076)], 20, cap0=None, cap1=.3), SUIT, torso, at="torso")
    a0, n = 52, 20
    angs = [lerp(a0, 360 - a0, i / n) for i in range(n + 1)]
    out, back = k.shell([[at(a, t) for t in (0, .35, .7, 1)] for a in angs], .034)
    b.add(out, PLATE, torso, at="torso")
    b.add(back, BLACK, torso, at="torso")
    rim = [at(a0, .02, -.014)] + [at(a, 1, -.016) for a in angs] + [at(360 - a0, .02, -.014)]
    b.add(vm.tube(rim, .019, 6), YELLOW, torso, at="torso")
    # Ribs down the back, and a mend on its right side.
    for a in (150, 180, 210):
        pts = [at(a, t, .004) for t in (.10, .45, .86)]
        b.add(k.sweep(pts, (math.cos(math.radians(a)), 0, -math.sin(math.radians(a))), k.chamfered(.036, .026, .007)), STEEL, torso, at="torso", flat=True)
    b.add(weld([at(a, t, .002) for a, t in ((262, .15), (266, .4), (258, .62), (262, .92))], .010), PATCH, torso, at="torso", color=flat_color(WELD))


def pack(b, torso):
    """Boarding pack: a tow winch between two charge bottles for the ram."""
    add = lambda bm, role, local=None, **kw: b.add(bm, role, torso, at="torso", local=local, **kw)
    add(k.shard(both([(.215, .640, -.200), (.235, .600, -.200), (.235, .230, -.200), (.190, .190, -.200), (.200, .620, -.330), (.215, .580, -.340),
                      (.215, .270, -.340), (.170, .225, -.320)]), .010), PLATE, flat=True)
    # Winch drum in a yellow cradle, wound with orange line.
    y, z = .345, -.365
    side = [(math.cos(math.radians(q)) * .084, math.sin(math.radians(q)) * .084) for q in range(22, 382, 45)]
    for s in (-1, 1):
        add(k.plate(side, .026, .006), YELLOW, tr(.108 * s, y, z) @ rot(y=90), flat=True)
        add(vm.cylinder(.028, .024, .018, 8, .004), STEEL, tr(.120 * s, y, z) @ rot(z=-90 * s))
    rope = []
    for i in range(15):
        rope.append((-.091 + i * .013, .066 if i % 2 else .057, .066 if i % 2 else .057, 2))
    add(vm.loft(rope, 14, cap0=0, cap1=0), PAINT, tr(0, y, z) @ rot(z=-90), color=flat_color(LINE))
    # Team light across the top of the pack, over a grab handle for the crew.
    add(k.block(.300, .036, .026, .006), "team", tr(0, .478, -.345), ao=False, flat=True)
    add(vm.tube([(-.105, .540, -.325), (-.105, .562, -.385), (-.080, .575, -.402), (.080, .575, -.402), (.105, .562, -.385), (.105, .540, -.325)], .016, 6), BLACK)
    for s in (-1, 1):
        f = tr(.250 * s, .235, -.268) @ rot(z=-5 * s)
        add(vm.lathe([(.034, 0), (.058, .022), (.058, .270), (.044, .310), (.024, .325), (.024, .350)], 12), WORN, f)
        for h in (.050, .215):
            add(vm.band(h, h + .034, .064, .064, 2, .012, 12), YELLOW, f)
        add(vm.torus(.030, .009, 10, 5), RING, f @ tr(0, .335, 0), ao=False)
    add(vm.tube([(.262, .585, -.268), (.300, .640, -.285), (.370, .655, -.255), (.430, .640, -.200)], .017, 6), BLACK)


# ------------------------------------------------------------------ shoulders

CAP = k.Skin([(.205, .075, .115), (.180, .125, .178), (.130, .168, .228), (.060, .188, .252), (.000, .192, .256)], 2.8)


def cap_at(x, z, lift=0.0):
    """The point of the shoulder cap above (x, z), and its normal."""
    def height(x, z):
        lo, hi = 0.0, .230
        for _ in range(24):
            m = (lo + hi) * .5
            rx, rz = CAP.section(m)
            f = max(0.0, 1 - max(0.0, m - .205) / .02)
            inside = (abs(x) / rx) ** 2.8 + (abs(z) / rz) ** 2.8 < f
            lo, hi = (m, hi) if inside else (lo, m)
        return lo
    y, e = height(x, z), .012
    n = Vector((height(x - e, z) - height(x + e, z), 2 * e, height(x, z - e) - height(x, z + e))).normalized()
    return Vector((x, y, z)) + n * lift, n


def shoulder(b, torso, s):
    """A slab of a pauldron that rides on the body, over the arm's own rings."""
    at = tr(.468 * s, .690, -.005) @ rot(z=-13 * s)
    add = lambda bm, role, local=None, **kw: b.add(bm, role, torso, at="torso", local=at @ (local or tr()), **kw)
    add(CAP.mesh(24, cap0=0, cap1=0), YELLOW if s > 0 else PLATE)
    add(vm.band(-.034, .004, .198, .262, 2.8, .040, 26), "team", ao=False)
    add(vm.band(-.066, -.032, .206, .270, 2.8, .050, 26), STEEL)
    if s > 0:
        # Hazard stripes, painted by hand.
        for z0 in (-.170, -.065, .040, .145):
            pts, nrm = [], []
            for i in range(13):
                x = lerp(-.150, .172, i / 12)
                p, n = cap_at(x, max(-.222, min(.222, z0 + (x - .01) * .32)), .013)
                pts.append(p)
                nrm.append(n)
            add(vm.ribbon(pts, nrm, .044, .018), BLACK)
    else:
        # A replacement panel still in red primer, welded on crooked.
        c = [(-.125, -.150), (-.150, .070), (.020, .150), (.120, .095), (.100, -.120)]
        grid = []
        for i in range(7):
            u = i / 6
            row = []
            for j in range(6):
                v = j / 5
                a = Vector(c[0]).lerp(Vector(c[1]), v)
                e = Vector(c[4]).lerp(Vector(c[3]), v)
                q = a.lerp(e, u) + Vector((0, .055 * v * math.sin(math.pi * u)))
                row.append(cap_at(q.x, q.y, .018)[0])
            grid.append(row)
        out, _ = k.shell(grid, .016)
        add(out, PATCH, color=flat_color(PRIMER))
        edge = [grid[i][0] for i in range(7)] + [grid[6][j] for j in range(1, 6)] + [grid[i][5] for i in reversed(range(6))] + [grid[0][j] for j in reversed(range(5))]
        add(weld(edge, .010), PATCH, color=flat_color(WELD))
    # Lifting eye on top.
    p, n = cap_at(-.020, -.195 if s < 0 else 0, -.004)
    add(vm.moved(vm.torus(.030, .010, 10, 5), rot(x=90)), STEEL, tr(p.x, p.y + .026, p.z))
    rivets(b, [CAP.around(a, .030, .002) for a in (28, 152, 208, 332, 90 * s)], STEEL, torso, "torso", .014, at)


# ------------------------------------------------------------------ limbs

def leg(b, name, side):
    thigh, shin = b.leg(name, -.44, -.82)
    knee = vm.split(thigh, shin, -.44, .13)
    rings = [(.04, .122, .132, 2.4), (-.10, .130, .138, 2.4), (-.24, .122, .128, 2.4), (-.36, .108, .114, 2.4), (-.44, .100, .106, 2.4), (-.54, .108, .114, 2.4), (-.70, .102, .108, 2.4)]
    b.add(vm.loft(rings, 14, cap0=.4, cap1=None), SUIT, knee, at=name)
    k.boot(b, name, shin, -.90, BLACK + "+ink", sole=STEEL, w=1.46, length=1.26, top=.26, shaft=1.12)
    b.add(k.shard(both([(.124, -.872, .050), (.118, -.872, .160), (.068, -.872, .256), (.112, -.800, .050), (.098, -.788, .130), (.054, -.806, .206)]), .008),
          YELLOW, shin, at=name, flat=True)
    # Magnet clamps on the boots.
    for s in (-1, 1):
        b.add(k.block(.034, .060, .120, .008), STEEL, shin, at=name, local=tr(.112 * s, -.850, .020), flat=True)
        b.add(k.bar(.010, .020, .076), "tint", shin, at=name, local=tr(.130 * s, -.848, .020), ao=False)
    # Thigh: a yellow front plate and a dark one outside it.
    front = [(-.078, -.030), (-.104, -.110), (-.080, -.335), (.080, -.335), (.104, -.110), (.078, -.030)]
    b.add(k.shard(k.slate(front, .172, .060, shrink=.74), .007), YELLOW, thigh, at=name, local=rot(y=10 * side), flat=True)
    out = [(-.080, -.060), (-.090, -.260), (0, -.320), (.090, -.260), (.080, -.060)]
    b.add(k.shard(k.slate(out, .164, .060, shrink=.76), .007), PLATE, thigh, at=name, local=rot(y=92 * side), flat=True)
    b.add(k.block(.150, .026, .014, .003), BLACK, thigh, at=name, local=rot(y=10 * side) @ tr(0, -.205, .172), flat=True)
    # Straps holding the thigh plates on.
    for y, w in ((-.135, .137), (-.275, .124)):
        b.add(vm.band(y - .018, y + .018, w, w + .008, 2.4, .012, 16), BLACK, thigh, at=name)
        b.add(k.block(.050, .050, .016, .004), STEEL, thigh, at=name, local=rot(y=180) @ tr(0, y, w + .006), flat=True)
    # Knee cop: a blunt steel wedge.
    cop = vm.split(thigh, shin, -.44, .05)
    b.add(k.shard(k.slate([(-.066, -.375), (-.088, -.440), (-.050, -.515), (.050, -.515), (.088, -.440), (.066, -.375)], .160, .050, (0, -.435, .188), .70), .007),
          STEEL, cop, at=name, flat=True)
    # Greave with a raised keel, and a calf plate.
    gr = [(-.090, -.530), (-.108, -.620), (-.090, -.775), (.090, -.775), (.108, -.620), (.090, -.530)]
    b.add(k.shard(k.slate(gr, .160, .030, shrink=.74), .007), PLATE, shin, at=name, flat=True)
    b.add(k.shard([(x, y, z) for x, y, z in ((-.026, -.545, .15), (.026, -.545, .15), (-.026, -.755, .15), (.026, -.755, .15),
                                             (-.012, -.570, .184), (.012, -.570, .184), (-.012, -.740, .180), (.012, -.740, .180))], .004), YELLOW, shin, at=name, flat=True)
    b.add(k.shard(k.slate([(-.080, -.540), (-.092, -.640), (-.060, -.750), (.060, -.750), (.092, -.640), (.080, -.540)], .150, .040, shrink=.72), .006),
          PLATE, shin, at=name, local=rot(y=180), flat=True)


def arm(b, name, side):
    left = side > 0
    up, fore = b.arm(name, -.28)
    elbow = vm.split(up, fore, -.28, .11)
    b.add(vm.loft([(.06, .090, .090, 2.2), (-.06, .108, .108, 2.2), (-.20, .096, .096, 2.2), (-.28, .084, .084, 2.2), (-.38, .088, .088, 2.2)], 14, cap0=.6, cap1=None), SUIT, elbow, at=name)
    # Two rings of plate round the upper arm: whole rings, so any swing works.
    b.add(drum([(-.020, .236), (-.045, .268), (-.110, .262), (-.128, .238)]), PLATE, up, at=name, flat=True)
    b.add(drum([(-.128, .216), (-.142, .240), (-.196, .232), (-.212, .206)]), YELLOW, up, at=name, flat=True)
    b.add(vm.ellipsoid(.066, .066, .040, 10, 6), STEEL, vm.split(up, fore, -.28, .05), at=name, local=tr(.014 * side, -.282, -.078))
    # Gauntlet.
    b.add(drum([(-.315, .196), (-.335, .232), (-.370, .262), (-.470, .250), (-.525, .200), (-.540, .176)]), PLATE, fore, at=name, flat=True)
    b.add(drum([(-.343, .262), (-.352, .276), (-.386, .276), (-.395, .262)]), STEEL, fore, at=name, flat=True)
    if left:
        # The socket the ram seats on, and the fist that holds it.
        b.add(drum([(-.470, .200), (-.560, .188)]), BLACK, fore, at=name, flat=True)
        b.add(vm.loft([(-.540, .054, .058, 2.2, .020, 0), (-.612, .046, .056, 2.2, .040, 0)], 10, cap0=None, cap1=0), GLOVE, fore, at=name)
        b.add(k.fist(-side, .03), GLOVE, fore, at=name, local=tr(.006, -.640, 0) @ vm.scl(1.35, 1.35, 1.35))
        return
    # Right: a slab of spare hull plate strapped on as a shield, and a big fist.
    p = tr(-.132, -.425, 0) @ rot(y=-90)
    slab = [(-.100, -.120), (-.120, .060), (-.070, .125), (.080, .115), (.118, .040), (.095, -.130)]
    b.add(k.shard(k.slate(slab, .034, -.006, shrink=.84), .006), PAINT, fore, at=name, local=p, flat=True, color=flat_color("C79A32"))
    b.add(weld([(-.086, -.020, .034), (-.030, -.030, .035), (.030, -.042, .035), (.090, -.050, .034)], .008), PATCH, fore, at=name, local=p, color=flat_color(WELD))
    b.add(k.block(.110, .018, .010, .002), BLACK, fore, at=name, local=p @ tr(0, .078, .034) @ rot(z=-3), flat=True)
    b.add(k.fist(-side, .032), GLOVE, fore, at=name, local=tr(.008, -.635, 0) @ vm.scl(1.75, 1.6, 1.70))
    b.add(k.shard([(x, y, z) for x in (-.026, .020) for y, z in ((.070, -.088), (.070, .088), (-.040, -.078), (-.040, .078))], .007),
          STEEL, fore, at=name, local=tr(-.078, -.615, 0), flat=True)


# ------------------------------------------------------------------ hanging gear

def apron(b, hips, torso, legs):
    """A ballistic apron with three plates sewn on."""
    own = b.bone("_apron")

    def rule(co):
        up = smoothstep(.06, .16, co[1])
        lg = smoothstep(.02, -.40, co[1]) * .5
        left = smoothstep(-.13, .13, co[0])
        rest = 1 - up
        hang = smoothstep(.12, -.06, co[1]) * rest * (1 - lg)
        return {torso: up, hips: rest * (1 - lg) - hang, own: hang, legs[0]: rest * lg * left, legs[1]: rest * lg * (1 - left)}

    def sheet(u, t, off=0.0):
        a = math.radians(u * (34 - 5 * t))
        r = 1.0 + .14 * t
        return Vector((math.sin(a) * (.318 * r + off), lerp(.135, -.400, t) + .050 * u * u * t, math.cos(a) * (.232 * r + .030 * t + off)))
    rows = [[sheet(lerp(-1, 1, i / 10), j / 7) for j in range(8)] for i in range(11)]
    out, back = k.shell(rows, .016)
    b.add(vm.merge(out, back), SUIT, rule, at="torso")
    edge = [sheet(-1, j / 6, .003) for j in range(7)] + [sheet(lerp(-1, 1, i / 10), 1, .003) for i in range(1, 10)] + [sheet(1, j / 6, .003) for j in reversed(range(7))]
    b.add(vm.tube(edge, .010, 5), BLACK, rule, at="torso")
    for n, (t0, t1) in enumerate(((.16, .40), (.44, .67), (.71, .94))):
        w = .80 - .05 * n
        g = [[sheet(lerp(-w, w, i / 6), lerp(t0, t1, j / 2), .016) for j in range(3)] for i in range(7)]
        o, _ = k.shell(g, .016)
        b.add(o, YELLOW if n == 2 else PLATE, rule, at="torso")
        rivets(b, [(sheet(s * w * .84, lerp(t0, t1, .5), .018), (s * .4, 0, 1)) for s in (-1, 1)], STEEL, rule, "torso", .012)


def tags(b):
    """Repair tags wired to the belt: his pattern file is mostly these."""
    t = b.bone("_tags")
    add = lambda bm, role, local=None, **kw: b.add(bm, role, t, at="_tags", local=tr(-.034, 0, .040) @ rot(y=-42) @ (local or tr()), **kw)
    add(vm.moved(vm.torus(.034, .008, 12, 5), rot(x=90)), STEEL, tr(0, -.016, 0))
    for x, z, a, ln, hexa in ((-.036, .000, -15, .150, CREAM), (.034, .004, 13, .170, PRIMER), (.000, .020, -2, .130, "E0B030")):
        at = tr(x * .5, -.044, z) @ rot(z=a) @ tr(0, -ln * .5, 0)
        w = .068
        o = [(-w * .5, -ln * .5), (w * .5, -ln * .5), (w * .5, ln * .5 - .022), (w * .22, ln * .5), (-w * .22, ln * .5), (-w * .5, ln * .5 - .022)]
        add(vm.slab(o, .010, .002, 1), PAINT, at, color=flat_color(hexa))
        for i in range(3):
            add(k.bar(.044 - .010 * (i == 2), .008, .004), BLACK, at @ tr(-.005 * (i == 2), .012 - i * .024, .006), ao=False)


def tow(b):
    """A coil of tow line with a steel hook, hung from the left hip."""
    t = b.bone("_tow")
    add = lambda bm, role, local=None, **kw: b.add(bm, role, t, at="_tow", local=tr(.052, 0, 0) @ rot(y=90) @ (local or tr()), **kw)
    orange = flat_color(LINE)
    for i, (rx, ry, z, a) in enumerate(((.070, .105, -.014, 5), (.078, .118, .010, -4), (.064, .098, .032, 9))):
        pts = [(rx * math.sin(q), -.118 + ry * math.cos(q), z) for q in [2 * math.pi * j / 14 for j in range(15)]]
        add(vm.tube(pts, .014, 6), PAINT, rot(z=a), color=orange)
    add(k.block(.044, .058, .078, .008), BLACK, tr(0, -.012, .008), flat=True)
    hook = [(.012, -.205, .030), (.010, -.262, .034), (.038, -.300, .034), (.030, -.345, .034), (-.010, -.356, .034), (-.036, -.330, .034), (-.034, -.300, .034)]
    add(vm.tube(hook, .013, 6, [.011, .013, .015, .016, .015, .013, .007]), STEEL)


# ------------------------------------------------------------------ the ram

def ram(b):
    r = b.bone("_ram")
    add = lambda bm, role, local=None, **kw: b.add(bm, role, r, at="_ram", local=local, **kw)
    ax = rot(x=90)
    # Barrel, collars, recoil rod.
    add(drum([(-.250, .270), (-.225, .325), (.360, .325), (.385, .285)], "z"), WORN, flat=True, ao=False)
    for z0, z1, w in ((-.215, -.165, .372), (.292, .352, .378)):
        add(drum([(z0 - .008, w - .024), (z0, w), (z1, w), (z1 + .008, w - .024)], "z"), PLATE, flat=True)
    add(vm.cylinder(.050, .050, .150, 12, .008), WORN, tr(0, 0, -.385) @ ax)
    add(drum([(-.420, .100), (-.410, .132), (-.375, .132), (-.365, .100)], "z"), YELLOW, flat=True)
    # Charge coils, each seated between two dark cheeks.
    for i in range(3):
        z = -.100 + i * .160
        add(vm.torus(.186, .023, 26, 7), RING, tr(0, 0, z) @ ax, ao=False)
        add(drum([(z - .034, .336), (z - .030, .350), (z + .030, .350), (z + .034, .336)], "z"), BLACK, flat=True)
    # Boarding tally, cut in fives on the three faces turned to the enemy;
    # the three that went wrong are red.
    for i in range(2):
        for a in (-45, 0, 45):
            f = rot(z=a) @ tr(0, -.164, -.020 + i * .160)
            for j in range(4):
                bad = a == 0 and i == 0 and j < 3
                add(k.bar(.014, .006, .072), PAINT if bad else BLACK, f @ tr(-.042 + j * .028, 0, 0), ao=False, color=flat_color("B5301F") if bad else None)
            if not (a == 0 and i == 0):
                add(k.bar(.128, .007, .014), BLACK, f @ rot(y=24), ao=False)
    # Crew handles down both sides.
    for s in (-1, 1):
        add(vm.tube([(.165 * s, 0, -.190), (.225 * s, 0, -.175), (.245 * s, 0, -.140), (.245 * s, 0, .270), (.225 * s, 0, .305), (.165 * s, 0, .320)], .017, 7), BLACK + "+ink")
    # Saddle over the forearm socket.
    add(k.block(.215, .060, .230, .012), PLATE, tr(0, .165, 0), flat=True)
    # The head: neck, hazard-painted block, a toothed face.
    add(drum([(.375, .270), (.420, .270)], "z"), BLACK, flat=True)
    add(drum([(.405, .340), (.430, .430), (.520, .446), (.545, .410)], "z"), STEEL, flat=True)
    for i in range(8):
        a = 45 * i
        add(k.shard([(x, y, z) for x, z in ((-.066, .440), (-.010, .440), (.066, .512), (.010, .512)) for y in (.205, .232)], .003), YELLOW if i % 2 == 0 else BLACK, rot(z=a), flat=True)
    teeth = []
    for i in range(8):
        w, y0, y1 = .046, .128, .204
        t = k.shard([(-w, y0, .540), (w, y0, .540), (-w * 1.35, y1, .535), (w * 1.35, y1, .535), (-w * .5, .158, .590), (w * .5, .158, .590)], .004)
        teeth.append(vm.moved(t, rot(z=45 * i)))
    add(vm.merge(*teeth), "rgb:B4B2AB+metal", flat=True)
    add(k.shard([(math.cos(math.radians(q)) * .098, math.sin(math.radians(q)) * .098, .535) for q in range(0, 360, 60)] +
                [(math.cos(math.radians(q)) * .046, math.sin(math.radians(q)) * .046, .600) for q in range(0, 360, 60)], .006), YELLOW, flat=True)


def build(b: vm.Build):
    hips, torso = b.bone("hips"), b.bone("torso")
    legs = (b.leg("leg_l", -.44, -.82)[0], b.leg("leg_r", -.44, -.82)[0])
    body(b, hips, torso, legs)
    pack(b, torso)
    for s in (-1, 1):
        shoulder(b, torso, s)
    leg(b, "leg_l", 1)
    leg(b, "leg_r", -1)
    arm(b, "arm_l", 1)
    arm(b, "arm_r", -1)
    helmet(b)
    apron(b, hips, torso, legs)
    tags(b)
    tow(b)
    ram(b)
