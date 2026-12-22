"""Payload, Marksman (Kestrel officers): a compact forward spotter.

Made by Opus 5.6 (Dec 2026): a closed, padded crew helmet with ear cups, the
smoked visor down over her face with the lens's red dot in it, a jaw guard with
a radio grille, and a dark braid over one shoulder; a khaki field suit under a
quilted olive vest, a sand scarf, a map panel and a row of marker canisters; an
uplink on the left wrist. On her back a tall radio pack with a small satellite dish and
the telescoping mast with its pennant. The laser designator is a pale survey
instrument with a wire stock and a fat dark lens drum: one big red eye.
"""

import math

import vm
from vm import Vector, lerp, rot, smoothstep, tr
from voyagers import o6kit as k

SUIT = "hull+ink"
OLIVE = "paint2+ink"
DARK = "trim+ink"
SAND = "accent+ink"
PAINT = "rgb:FFFFFF+ink"  # colored per vertex
MARK = "rgb:FFFFFF"  # the same without an outline, for small marks
SHELL = "rgb:E4DFD0+ink"  # the designator's pale housing
DRUM = "rgb:1D1F1C+ink"
# Thin and small pieces take no outline: it would swallow them.
STEEL = "rgb:9A9C94+metal"
BLACK = "rgb:1D1F1C"
OLIVE_S, DARK_S, SAND_S = "paint2", "trim", "accent"

BODY = k.Skin([(.700, .085, .080), (.665, .140, .105), (.615, .186, .124), (.530, .192, .142), (.430, .176, .140), (.330, .152, .124),
               (.230, .146, .116), (.140, .162, .126), (.050, .182, .138), (-.030, .180, .138)], 2.5)


def flat(hexa):
    c = tuple(k.srgb(hexa))
    return lambda co: c


def _quilt():
    """The vest's rings: the body, thicker, swelling between stitched lines."""
    rings, y0, y1, rows = [], .232, .640, 6
    for i in range(rows):
        for t, d in ((0.0, .006), (.28, .0145), (.72, .0145)):
            y = lerp(y0, y1, (i + t) / rows)
            rx, rz = BODY.section(y)
            rings.append((y, rx + d, rz + d + .004))
    rx, rz = BODY.section(y1)
    return rings + [(y1, rx + .004, rz + .006)]


VEST = k.Skin(_quilt(), 2.7)


# ------------------------------------------------------------------ head

# The closed front, below the dome: (height, half width, depth), round z -.012.
FRONT = k.Skin([(.160, .108, .116), (.115, .124, .142), (.050, .127, .150), (-.015, .124, .148), (-.065, .110, .134), (-.110, .086, .106)], 2.1)


def front(yaw, y, lift=0.0):
    """A point on the visor and jaw surface (head space), and its normal."""
    p, n = FRONT.around(yaw, y, lift)
    return p + Vector((0, 0, -.012)), n


def helm(yaw, pitch, lift=0.0):
    """A point on the helmet dome (head space)."""
    a, b = math.radians(yaw), math.radians(pitch)
    return ((.124 + lift) * math.sin(a) * math.cos(b), .078 + (.136 + lift) * math.sin(b), -.012 + (.142 + lift) * math.cos(a) * math.cos(b))


def _low(yaw):
    """How far down the helmet comes: high over the face, down past the nape."""
    a = abs((yaw + 180) % 360 - 180)
    return lerp(17, -40, smoothstep(44, 84, a))


def head(b):
    h, v = b.bone("head"), b.bone("_visor")
    add = lambda bm, role, bone=h, local=None, **kw: b.add(bm, role, bone, at="head", local=local, **kw)
    add(vm.loft([(-.20, .070, .068, 2), (-.12, .058, .058, 2), (-.03, .056, .058, 2)], 14, cap0=None, cap1=None), DARK_S)

    # Padded crew helmet: a dome, five stuffed rolls over it, a rolled edge.
    cols, rows = 30, 8
    grid = [[helm(360 * i / cols, lerp(_low(360 * i / cols), 88, j / (rows - 1))) for j in range(rows)] for i in range(cols + 1)]
    add(k.shell(grid, .012)[0], OLIVE)
    for x, a0, a1 in ((0, 20, 214), (.046, 22, 212), (-.046, 22, 212), (.088, 34, 200), (-.088, 34, 200)):
        w = math.sqrt(max(0.0, 1 - (x / .126) ** 2))
        pts = [(x, .078 + .138 * w * math.sin(math.radians(a)), -.012 + .144 * w * math.cos(math.radians(a))) for a in [lerp(a0, a1, i / 8) for i in range(9)]]
        add(k.sweep(pts, (1, 0, 0), k.ring_pts(.0205, .015, 6)), OLIVE_S)
    edge = [helm(360 * i / 28, _low(360 * i / 28), .002) for i in range(28)]
    add(k.sweep(edge, (0, 1, 0), k.ring_pts(.0105, .0105, 5), close=True), SAND_S)
    # A dark liner behind the visor closes the front: no face shows.
    add(vm.loft([(y, x - .008, z - .010, 2.1, 0, -.012) for y, x, z in FRONT.rings], 20, cap0=.1, cap1=.2), BLACK)
    # Visor, down: smoked glass in a dark frame, two streaks of sky, the red dot.
    top, low = .120, .014
    ys = [low + (top - low) * j / 4 for j in range(5)]
    g = [[front(lerp(-66, 66, i / 14), y, .008)[0] for y in ys] for i in range(15)]
    add(k.shell(g, .008)[0], MARK, v, color=k.fade("4C5B38", "D3DEA6", .005, .118, 1), ao=False)
    rim = [c[0] for c in g] + g[-1][1:-1] + [c[-1] for c in reversed(g)] + list(reversed(g[0][1:-1]))
    add(k.sweep(rim, (0, 1, 0), k.ring_pts(.0115, .0115, 6), close=True), BLACK, v)
    for yaw, w in ((-42, 8), (-28, 3.5)):
        rows = [[front(yaw + w * i + 13 * j / 3, lerp(.034, .104, j / 3), .0105)[0] for j in range(4)] for i in range(2)]
        add(k.shell(rows, .002)[0], MARK, v, color=flat("F4F7DC"), ao=False)
    p, n = front(24, .070, .010)
    add(vm.ellipsoid(.0145, .0145, .006, 12, 6), "var:_lens_mat", v, k.place(p, n), ao=False)
    # Jaw guard with a radio grille.
    ys = [-.112, -.078, -.034, .002]
    out, _ = k.shell([[front(lerp(-84, 84, i / 14), y, .010 + .004 * math.sin(math.pi * j / 3))[0] for j, y in enumerate(ys)] for i in range(15)], .012)
    add(out, OLIVE)
    p, n = front(0, -.024, .016)
    f = k.place(p, n)
    add(k.plate([(-.026, -.022), (.026, -.022), (.040, .002), (.034, .020), (-.034, .020), (-.040, .002)], .022, .004), STEEL, local=f, flat=True)
    for i in range(3):
        add(k.bar(.040 - .006 * i, .0065, .026), BLACK, local=f @ tr(0, .010 - .011 * i, 0))
    for s in (-1, 1):
        p, n = front(46 * s, -.022, .014)
        add(vm.cylinder(.0165, .0140, .016, 10, .003), STEEL, local=k.place(p, n) @ rot(x=90))
        # Visor hinge arm and ear cup.
        add(k.sweep([(.146 * s, .024, -.010), (.150 * s, .034, .024), front(64 * s, .046, .014)[0]], (0, 1, 0), k.chamfered(.024, .010, .003)), STEEL, v, flat=True)
        cup = tr(.112 * s, .024, -.010) @ rot(z=-90 * s)
        add(vm.cylinder(.056, .056, .018, 14, .005), SAND_S, local=cup)
        add(vm.cylinder(.052, .040, .030, 14, .009), DARK, local=cup @ tr(0, .015, 0))
        add(vm.cylinder(.016, .014, .012, 8, .003), STEEL, local=cup @ tr(0, .042, 0))
    # Strobe on the back of the helmet: team light.
    add(k.block(.060, .034, .022, .006), DARK_S, local=tr(0, .066, -.166), flat=True)
    add(k.block(.044, .020, .014, .004), "team", local=tr(0, .066, -.175), ao=False, flat=True)

    # The braid, over her right shoulder.
    br, torso = b.bone("_braid"), b.bone("torso")

    def rule(co):
        t = .85 * smoothstep(-.03, -.20, co[1])
        return {br: 1 - t, torso: t}
    path = [Vector(p) for p in ((-.085, -.030, -.050), (-.152, -.045, -.008), (-.182, -.088, .052), (-.170, -.140, .116), (-.150, -.190, .160), (-.140, -.240, .180))]
    n = 10
    for i in range(n):
        u = i / (n - 1) * (len(path) - 1)
        j = min(int(u), len(path) - 2)
        p, d = path[j].lerp(path[j + 1], u - j), (path[j + 1] - path[j]).normalized()
        r = lerp(.031, .023, i / (n - 1))
        s = 1 if i % 2 else -1
        q = d.to_track_quat('Y', 'X').to_matrix().to_4x4()
        b.add(vm.ellipsoid(r * .86, .035, r * .80, 8, 6), MARK, rule, at="head", local=tr(*p) @ q @ tr(.0085 * s, 0, 0) @ rot(z=38 * s),
              color=flat("34221B" if i % 2 else "442D22"))
    q = d.to_track_quat('Y', 'X').to_matrix().to_4x4()
    b.add(vm.cylinder(.018, .018, .020, 10, .003), SAND_S, rule, at="head", local=tr(*path[-1]) @ q @ tr(0, .006, 0))
    b.add(vm.ellipsoid(.017, .032, .015, 8, 6), MARK, rule, at="head", local=tr(*path[-1]) @ q @ tr(0, .045, 0), color=flat("3A241D"))


# ------------------------------------------------------------------ body

def body(b, hips, torso):
    waist = vm.split(torso, hips, .12, .16)
    add = lambda bm, role, w=torso, local=None, **kw: b.add(bm, role, w, at="torso", local=local, **kw)
    add(vm.loft([(y, *BODY.section(y), 2.5) for y in (.300, .230, .140, .050)], 24, cap0=None, cap1=None), SUIT, waist)
    add(vm.loft([(.06, .190, .143, 2.5), (-.04, .190, .143, 2.5), (-.095, .150, .120, 2.5)], 24, cap0=None, cap1=.5), SUIT, hips)
    # Quilted vest: stitched rolls, a sand hem, a zip.
    add(VEST.mesh(22, cap0=.12), OLIVE, waist)
    add(k.sweep([VEST.around(a, .236, .002)[0] for a in range(0, 360, 15)], (0, 1, 0), k.ring_pts(.0105, .0085, 5), close=True), SAND_S, waist)
    zipper = [(0, y, VEST.on(0, y, .004)[0].z) for y in (.245, .33, .42, .51, .60)]
    add(k.sweep(zipper, (1, 0, 0), k.chamfered(.022, .010, .003)), BLACK, waist, flat=True)

    # Belt: dark webbing over the team light, a steel buckle, two pouches.
    add(vm.band(.176, .222, .168, .138, 2.6, .022, 20), DARK, waist)
    add(vm.band(.138, .175, .176, .144, 2.6, .024, 20), "team", waist, ao=False)
    add(k.block(.086, .064, .022, .007), STEEL, waist, tr(0, .184, .142), flat=True)
    add(k.block(.044, .030, .012, .004), SAND_S, waist, tr(0, .184, .154), flat=True)
    for a, w in ((62, .085), (-66, .100), (112, .090), (-116, .085)):
        p, n = BODY.around(a, .105, .036)
        f = k.place(p, n)
        add(k.block(w, .105, .054, .009), OLIVE, vm.pinned(waist, .180), f, flat=True)
        add(k.block(w + .007, .042, .061, .007), SAND_S, vm.pinned(waist, .180), f @ tr(0, .034, 0), flat=True)
        add(k.bar(.018, .020, .010), STEEL, vm.pinned(waist, .180), f @ tr(0, .016, .032))

    # Pack straps over the shoulders with steel adjusters.
    for s in (-1, 1):
        pts, nrm = [], []
        for x, y in ((.150, .300), (.142, .40), (.134, .50), (.128, .585), (.124, .640)):
            q, m = VEST.on(s * x, y, .010)
            pts.append(q); nrm.append(m)
        for y, z, m in ((.688, .055, (0, 1, .5)), (.700, -.01, (0, 1, 0)), (.675, -.085, (0, 1, -.6)), (.610, -.150, (0, .3, -1))):
            pts.append(Vector((.122 * s, y, z))); nrm.append(Vector(m))
        add(vm.ribbon(pts, nrm, .044, .014), DARK_S, waist)
        q, m = VEST.on(s * .143, .385, .014)
        add(k.block(.060, .034, .014, .004), STEEL, torso, k.place(q, m), flat=True)

    # Map panel on her right: a sand pocket, the folded map and a grease pencil.
    p, n = VEST.on(-.088, .455, .012)
    f = k.place(p, n) @ rot(z=2)
    add(k.block(.100, .102, .020, .006), SAND_S, torso, f, flat=True)
    add(k.bar(.084, .110, .008), MARK, torso, f @ tr(-.002, .016, -.001), color=flat("F2EBD6"))
    add(k.bar(.103, .018, .024), DARK_S, torso, f @ tr(0, -.032, 0))
    for r, x, y in ((.022, -.010, .010), (.011, -.010, .010)):
        add(vm.torus(r, .0030, 12, 3), MARK, torso, f @ tr(x, y, .011) @ rot(x=90), color=flat("C8402F"))
    add(vm.cylinder(.006, .006, .078, 5), MARK, torso, f @ tr(.040, .010, .012), color=flat("C8402F"))
    # Marker canisters under it: smoke in three colors.
    for i, c in enumerate(("D9C24A", "E07A34", "EDE6D2")):
        p, n = VEST.on(-.112 + i * .042, .325, .018)
        f = k.place(p, n)
        add(vm.cylinder(.0185, .0185, .078, 8), DARK_S, torso, f @ tr(0, -.040, 0))
        add(vm.cylinder(.0195, .0195, .024, 8, .003), MARK, torso, f @ tr(0, .012, 0), color=flat(c))
    pts = [VEST.on(x, .306, .040)[0] for x in (-.138, -.10, -.07, -.03, -.004)]
    add(k.sweep(pts, (0, 1, 0), [(-.009, -.003), (.009, -.003), (.009, .003), (-.009, .003)]), SAND_S, torso)
    # Radio handset clipped to the left strap, its coiled cord to the pack.
    p, n = VEST.on(.100, .425, .030)
    f = k.place(p, n) @ rot(z=-10)
    add(k.block(.034, .125, .022, .008), BLACK, torso, f, flat=True)
    for y in (-.052, .052):
        add(k.block(.044, .036, .036, .009), BLACK, torso, f @ tr(0, y, .004), flat=True)
    add(k.bar(.012, .040, .008), SAND_S, torso, f @ tr(0, 0, .010))
    start = f @ Vector((0, -.070, 0))
    way = [start, Vector((.140, .315, .150)), Vector((.185, .300, .075)), Vector((.195, .310, -.03)), Vector((.165, .340, -.13))]
    coil = []
    for i in range(29):
        u = i / 28 * (len(way) - 1)
        j = min(int(u), len(way) - 2)
        c, d = way[j].lerp(way[j + 1], u - j), (way[j + 1] - way[j]).normalized()
        a, e = d.orthogonal().normalized(), d.cross(d.orthogonal()).normalized()
        t = i * math.pi / 2
        coil.append(c + (a * math.cos(t) + e * math.sin(t)) * .012)
    add(vm.tube(coil, .0050, 3), BLACK, torso)

    # Scarf: two soft wraps round the neck, a knot and a striped tail.
    for y, rx, rz, tilt, ph, fat, role in ((.658, .136, .124, .040, 0, 1.0, SAND), (.688, .120, .114, .056, 1.6, .90, SAND_S)):
        pts, sec = [], []
        for i in range(22):
            a = 2 * math.pi * i / 22
            f, r = math.cos(a), 1 + .04 * math.sin(a * 5 + ph)
            pts.append((rx * r * math.sin(a), y - tilt * f + .006 * math.sin(a * 3 + ph), .008 + rz * r * f))
            w = fat * (1 + .16 * math.sin(a * 4 + ph * 2))
            sec.append(k.ring_pts(.030 * w, .031 * w, 7))
        add(k.sweep(pts, (0, 1, 0), sec, close=True), role)
    sc = b.bone("_scarf")
    add(vm.ellipsoid(.034, .028, .026, 9, 6), SAND_S, sc, tr(-.018, .614, .154))

    def tail(u, t):
        y = .620 - .165 * t
        x = -.016 + u * lerp(.014, .036, t ** .7) + .006 * t
        return (x, y, VEST.on(x, max(min(y, .57), .3), .034)[0].z + .008 * math.cos(u * 5) * t - .012 * (1 - t))
    rows = [[tail(lerp(-1, 1, i / 6), j / 5) for j in range(6)] for i in range(7)]
    out, back = k.shell(rows, .008)
    add(vm.merge(out, back), SAND_S, sc)
    for t in (.70, .82):
        add(k.sweep([Vector(tail(lerp(-1, 1, i / 5), t)) + Vector((0, 0, .006)) for i in range(6)], (0, 1, 0), k.ring_pts(.006, .004, 4)), OLIVE_S, sc)
    for i in range(6):
        p = Vector(tail(lerp(-.92, .92, i / 5), 1.0))
        add(vm.tube([p + Vector((0, .004, -.004)), p + Vector((.002, -.024, -.003))], .0048, 3), SAND_S, sc)


# ------------------------------------------------------------------ radio pack

def pack(b, torso):
    add = lambda bm, role, local=None, bone=torso, **kw: b.add(bm, role, bone, at="torso", local=local, **kw)
    # Set, canvas hood, steel frame.
    add(k.block(.285, .330, .135, .014), DARK, tr(0, .400, -.232), flat=True)
    add(k.block(.300, .100, .152, .022), OLIVE, tr(0, .606, -.232), flat=True)
    for s in (-1, 1):
        add(vm.tube([(.158 * s, .180, -.165), (.158 * s, .660, -.165), (.146 * s, .690, -.180), (.146 * s, .690, -.285), (.158 * s, .650, -.300),
                     (.158 * s, .180, -.300), (.158 * s, .180, -.165)], .0105, 5), STEEL)
        # Hood straps.
        add(k.block(.030, .150, .012, .003), SAND_S, tr(.082 * s, .572, -.311), flat=True)
        add(k.block(.042, .024, .016, .003), STEEL, tr(.082 * s, .520, -.314), flat=True)
    # Back panel: a lit screen, a dial, a grille, knobs.
    add(k.block(.230, .200, .018, .006), OLIVE_S, tr(0, .385, -.303), flat=True)
    add(k.block(.096, .058, .014, .004), BLACK, tr(.050, .430, -.312), flat=True)
    add(k.block(.080, .042, .012, .003), "tint", tr(.050, .430, -.316), ao=False, flat=True)
    add(vm.cylinder(.034, .030, .018, 14, .004), STEEL, tr(-.060, .428, -.309) @ rot(x=-90))
    add(k.bar(.006, .026, .006), MARK, tr(-.060, .436, -.329), color=flat("C8402F"))
    for i in range(4):
        add(k.bar(.088, .008, .010), BLACK, tr(.050, .378 - i * .017, -.312))
    for x in (-.085, -.058, -.031):
        add(vm.cylinder(.0115, .010, .018, 6), SAND_S, tr(x, .345, -.311) @ rot(x=-90))
    # Team light along the top edge and down both sides of the set.
    add(k.block(.236, .016, .020, .004), "team", tr(0, .500, -.304), ao=False, flat=True)
    add(k.block(.175, .014, .060, .004), "team", tr(-.035, .660, -.245), ao=False, flat=True)
    # Batteries on the sides, bedroll underneath.
    for s in (-1, 1):
        for z in (-.205, -.262):
            add(vm.cylinder(.027, .027, .180, 8), OLIVE, tr(.176 * s, .330, z))
            add(vm.cylinder(.0290, .0290, .026, 8), SAND_S, tr(.176 * s, .468, z))
    add(vm.cylinder(.056, .056, .330, 12, .014), SAND, tr(.165, .180, -.236) @ rot(z=90))
    for x in (-.095, .095):
        add(vm.cylinder(.0605, .0605, .026, 12), BLACK, tr(x + .013, .180, -.236) @ rot(z=90))
    for s in (-1, 1):
        add(vm.torus(.026, .006, 10, 3), OLIVE_S, tr(.166 * s, .180, -.236) @ rot(z=90))

    # The satellite dish on its elbow: six pale petals round a feed.
    d = tr(-.082, .735, -.262) @ rot(x=-52, y=18)
    add(vm.tube([(-.082, .650, -.232), (-.082, .700, -.236), (-.082, .728, -.255)], .013, 8), STEEL)
    n = 18
    prof = [(.014, .000), (.045, .009), (.078, .028), (.100, .050)]
    bm = vm.bmesh.new()
    loops = [[bm.verts.new((r * math.sin(2 * math.pi * i / n), y + o, r * math.cos(2 * math.pi * i / n))) for i in range(n)]
             for o, pr in ((0, prof), (-.008, prof[::-1])) for r, y in pr]
    for a, c in zip(loops, loops[1:]):
        for i in range(n):
            j = (i + 1) % n
            bm.faces.new((a[i], a[j], c[j], c[i]))
    bm.faces.new(loops[0]); bm.faces.new(list(reversed(loops[-1])))
    vm.bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    add(bm, SHELL, d)
    for i in range(6):
        a = 2 * math.pi * (i + .5) / 6
        add(vm.tube([(r * math.sin(a), y + .002, r * math.cos(a)) for r, y in prof], .0040, 3), DARK_S, d)
    for i in range(3):
        a = 2 * math.pi * i / 3
        add(vm.tube([(.070 * math.sin(a), .024, .070 * math.cos(a)), (0, .078, 0)], .0036, 4), STEEL, d)
    add(vm.ellipsoid(.014, .014, .014, 10, 6), "var:_mast_tip_mat", d @ tr(0, .080, 0), ao=False)

    # The mast: socket and spring, dark outer tube, and a bright inner tube.
    m, t = b.bone("_mast"), b.bone("_mast_top")
    add(vm.cylinder(.036, .028, .046, 12, .006), STEEL, tr(.090, .640, -.240))
    ma = lambda bm, role, local=None, **kw: b.add(bm, role, m, at="_mast", local=local, **kw)
    coil = [(.021 * math.cos(i * math.pi / 3), .004 + i * .0031, .021 * math.sin(i * math.pi / 3)) for i in range(21)]
    ma(vm.tube(coil, .0060, 4), STEEL)
    ma(vm.cylinder(.0185, .0175, .385, 10, .003), DARK, tr(0, .035, 0))
    for y in (.225,):
        ma(vm.cylinder(.0235, .0235, .020, 10, .004), SAND_S, tr(0, y, 0))
    ma(vm.cylinder(.0275, .0275, .030, 12, .006), STEEL, tr(0, .400, 0))
    ma(vm.cylinder(.0290, .0290, .010, 12, .002), "team", tr(0, .388, 0), ao=False)
    top = lambda bm, role, local=None, bone=t, **kw: b.add(bm, role, bone, at="_mast_top", local=local, **kw)
    # Its foot stays in the outer tube, so it stretches when the mast runs up
    # and never pokes out of the base when the mast folds down in death.
    top(vm.cylinder(.0125, .0105, .660, 8), SHELL, tr(0, -.300, 0), bone=lambda co: {m: 1 - smoothstep(-.30, 0, co[1]), t: smoothstep(-.30, 0, co[1])})
    top(vm.cylinder(.0165, .0165, .016, 8, .003), DARK_S, tr(0, .165, 0))
    for y, w in ((.262, .066), (.318, .048)):
        top(vm.tube([(-w, y, 0), (w, y, 0)], .0072, 6), DARK_S)
        for s in (-1, 1):
            top(vm.ellipsoid(.011, .011, .011, 7, 4), SAND_S, tr(w * s, y, 0))
    top(vm.cylinder(.0165, .0165, .016, 8, .003), DARK_S, tr(0, .342, 0))
    top(vm.ellipsoid(.027, .027, .027, 12, 8), "var:_mast_tip_mat", tr(0, .372, 0), ao=False)
    # Pennant: swallow-tailed cloth flying back from the mast.
    pn = b.bone("_pennant")

    def flag(u, v):
        return (.020 * math.sin(u * 5.2) * u, .234 - v * lerp(.090, .052, u) - .040 * u - .010, -.012 - u * (.175 - .040 * (1 - abs(2 * v - 1))))
    out, back = k.shell([[flag(i / 9, j / 4) for j in range(5)] for i in range(10)], .005)
    col = lambda co: tuple(k.srgb("C8502F" if -.105 < co[2] < -.052 else "E2D3A0"))
    top(vm.merge(out, back), MARK, bone=pn, color=col)


# ------------------------------------------------------------------ limbs

def leg(b, name, side):
    thigh, shin = b.leg(name, -.44, -.81)
    knee = vm.split(thigh, shin, -.44, .13)
    add = lambda bm, role, w, local=None, **kw: b.add(bm, role, w, at=name, local=local, **kw)
    rings = [(.060, .088, .106), (-.070, .094, .110), (-.180, .086, .100), (-.270, .078, .088), (-.340, .077, .087), (-.440, .070, .078),
             (-.515, .072, .079), (-.560, .078, .084), (-.605, .084, .090), (-.640, .070, .076)]
    add(vm.loft([(y, x, z, 2.3) for y, x, z in rings], 11, cap0=.4, cap1=None), SUIT, knee)
    k.boot(b, name, shin, -.88, "rgb:4A3626+ink", toe=BLACK, w=.90, length=.92, top=.285)
    # Laces.
    for i in range(4):
        y = -.800 + i * .042
        add(vm.tube([(-.030, y, .066), (0, y + .006, .076), (.030, y, .066)], .0055, 3), SAND_S, shin)
    # Knee pad: a cup in a padded frame, and its strap.
    pad = tr(0, -.445, .064)
    kb = vm.split(thigh, shin, -.44, .06)
    add(vm.ellipsoid(.070, .088, .034, 10, 7), OLIVE, kb, pad)
    add(k.shard(k.slate([(-.045, -.048), (.045, -.048), (.054, .010), (.036, .056), (-.036, .056), (-.054, .010)], .046, .018, shrink=.70), .005), SAND_S, kb, pad, flat=True)
    add(vm.band(-.505, -.487, .084, .091, 2.3, .012, 12), DARK_S, shin)
    # Cargo pocket outside, thigh strap.
    f = tr(.090 * side, -.205, .004) @ rot(y=90 * side)
    add(k.block(.125, .135, .034, .010), SUIT, thigh, f, flat=True)
    add(k.block(.131, .042, .040, .008), OLIVE_S, thigh, f @ tr(0, .050, 0), flat=True)
    add(vm.band(-.150, -.126, .095, .110, 2.3, .012, 14), DARK_S, thigh)


def arm(b, name, side):
    left = side > 0
    if left:
        upper, fore = b.arm(name, -.28)
        elbow = vm.split(upper, fore, -.28, .12)
    else:  # holds the designator: stiff from the shoulder
        upper = fore = elbow = b.bone(name)
    add = lambda bm, role, w, local=None, **kw: b.add(bm, role, w, at=name, local=local, **kw)
    rings = [(.050, .050), (.026, .070), (-.10, .070), (-.150, .066), (-.185, .070), (-.215, .062), (-.245, .067), (-.280, .060), (-.310, .065), (-.340, .058),
             (-.430, .055)]
    add(vm.loft([(y, r, r, 2.1) for y, r in rings], 12, cap0=.6, cap1=None), SUIT, elbow)
    # Quilted shoulder cap in three stitched rolls with a sand edge.
    g, edge = [], []
    for i in range(12):
        a = math.radians(lerp(-112, 112, i / 11))
        col = []
        for r, y in ((.026, .080), (.060, .066), (.079, .038), (.078, .030), (.089, .008), (.087, -.020), (.082, -.028), (.090, -.050), (.086, -.088)):
            col.append((side * math.cos(a) * r, y, math.sin(a) * r * 1.03))
        g.append(col)
        edge.append(col[-1])
    out, _ = k.shell(g, .012)
    add(out, OLIVE, upper)
    add(vm.tube(edge, .0075, 5), SAND_S, upper)
    # Team band on the upper arm.
    add(vm.band(-.134, -.114, .077, .077, 2.1, .012, 14), "team", upper, ao=False)
    face = tr(.091 * side, -.036, 0) @ rot(y=90 * side)
    if left:
        # Orbit patch: a red world with a ring round it.
        add(vm.cylinder(.038, .038, .010, 14, .002), MARK, upper, face @ rot(x=90) @ tr(0, -.003, 0), color=flat("2A3126"))
        add(vm.ellipsoid(.021, .021, .010, 10, 5), MARK, upper, face @ tr(0, 0, .008), color=flat("E04A36"), ao=False)
        add(vm.torus(.031, .0040, 14, 3, .8), MARK, upper, face @ tr(0, 0, .013) @ rot(z=24) @ vm.scl(1, .42, 1) @ rot(x=90), color=flat("EFE3BE"), ao=False)
    else:
        for i in range(2):
            y = .012 - i * .026
            add(vm.slab([(-.034, y - .010), (0, y + .010), (.034, y - .010), (.034, y + .003), (0, y + .023), (-.034, y + .003)], .014, .002, 1), SAND_S, upper, face @ tr(0, -.010, 0), flat=True)
    # Rolled cuff, glove gauntlet.
    add(vm.torus(.057, .012, 12, 5, 1.2), "hull", fore, tr(0, -.418, 0))
    hy = (b.mat(name).inverted() @ b.mat("hand_l" if left else "hand_r").translation).y
    add(vm.loft([(-.415, .050, .050, 2.1), (-.450, .053, .053, 2.1), (hy + .040, .042, .045, 2.1)], 12, cap0=0, cap1=None), DARK, fore)
    if left:
        add(k.open_hand(side, 1.25, 1.12), DARK, fore, tr(0, hy + .035, 0))
        # Wrist uplink: a cradle, the lit screen, two keys and a stub aerial.
        f = tr(.030, -.372, .062) @ rot(y=24)
        add(vm.band(-.405, -.338, .072, .072, 2.2, .018, 14), BLACK, fore)
        add(k.block(.108, .136, .034, .010), DRUM, fore, f, flat=True)
        add(k.block(.090, .088, .018, .005), "var:_uplink_mat", fore, f @ tr(0, .016, .013), ao=False, flat=True)
        for x in (-.028, 0, .028):
            add(k.bar(.018, .014, .012), SAND_S, fore, f @ tr(x, -.050, .016))
        add(vm.tube([(.050, .055, 0), (.052, .125, .004)], .007, 5), SAND_S, fore, f)
    else:
        add(k.fist(-side, .021), DARK, fore, tr(0, hy - .018, -.008) @ rot(x=-29) @ tr(0, 0, -.018) @ vm.scl(1.02, 1.02, 1.02))


# ------------------------------------------------------------------ the designator
# Its space: -Y is forward, +Z is up, the right hand holds the origin.

def designator(b):
    r = b.bone("_rifle")
    add = lambda bm, role, local=None, bone=r, **kw: b.add(bm, role, bone, at="_rifle", local=local, **kw)
    # Grip and trigger guard.
    add(vm.cylinder(.021, .019, .125, 8), BLACK, tr(0, .012, -.092) @ rot(x=83))
    add(vm.tube([(0, -.012, .036), (0, -.075, -.006), (0, -.085, .036)], .006, 5), STEEL)
    # Housing: a pale chamfered instrument body, stepped at the front.
    c = lambda w, d: k.chamfered(w, d, min(w, d) * .24)
    ys = [.068, .052, -.105, -.125, -.262, -.285]
    ws = [(.062, .080), (.084, .102), (.084, .102), (.100, .122), (.100, .122), (.084, .100)]
    add(k.sweep([(0, y, .080) for y in ys], (1, 0, 0), [c(*w) for w in ws]), SHELL, flat=True)
    # Side windows: dark recess, coolant lines; a red warning stripe.
    for s in (-1, 1):
        add(k.bar(.010, .086, .044), BLACK, tr(.047 * s, -.190, .082))
        for z in (.070, .082, .094):
            add(k.bar(.012, .074, .0055), STEEL, tr(.048 * s, -.190, z))
        add(k.bar(.008, .064, .026), OLIVE_S, tr(.041 * s, -.030, .086))
    add(k.sweep([(0, -.105, .080), (0, -.121, .080)], (1, 0, 0), c(.094, .114)), MARK, color=flat("D2452F"), flat=True)
    # Wire stock: two rails that pass either side of the forearm, and a pad.
    for s in (-1, 1):
        add(vm.tube([(.034 * s, .045, .070), (.055 * s, .080, .074), (.055 * s, .170, .082)], .0095, 6), STEEL)
    add(k.block(.140, .030, .056, .010), DRUM, tr(0, .182, .088), flat=True)
    # Top: rail, sight with a lit lens, battery window.
    add(k.bar(.030, .255, .016), BLACK, tr(0, -.110, .139))
    add(k.block(.052, .110, .046, .010), DARK, tr(0, -.040, .166), flat=True)
    add(vm.cylinder(.022, .026, .030, 12), DARK_S, tr(0, -.090, .168) @ rot(x=180))
    add(vm.ellipsoid(.019, .007, .019, 10, 4), "tint", tr(0, -.120, .168), ao=False)
    add(vm.cylinder(.018, .018, .018, 10), BLACK, tr(0, .028, .168) @ rot(x=180))
    add(vm.cylinder(.013, .011, .018, 8, .003), SAND_S, tr(-.024, -.040, .168) @ rot(z=90))
    # Foregrip under the front.
    add(k.block(.050, .075, .022, .006), BLACK, tr(0, -.215, .014), flat=True)
    # Lens drum: dark, finned, a bright steel ring, a hood with the red eye.
    z = .062
    drum = [(.060, -.275), (.082, -.290), (.082, -.345), (.092, -.352), (.092, -.440), (.086, -.452), (.072, -.452), (.070, -.425)]
    add(vm.lathe([(q, y) for q, y in drum], 20, True, False), DRUM, tr(0, 0, z), flat=True)
    for y in (-.318,):
        add(vm.torus(.0830, .0060, 20, 4), STEEL, tr(0, y, z))
    add(vm.band(-.385, -.364, .0955, .0955, 2, .010, 20), SAND_S, tr(0, 0, z))
    add(vm.torus(.079, .0085, 20, 5), STEEL, tr(0, -.452, z))
    add(vm.ellipsoid(.071, .022, .071, 18, 6), "var:_lens_mat", tr(0, -.424, z), ao=False)
    add(vm.ellipsoid(.011, .004, .017, 8, 5), MARK, tr(.028, -.443, z + .026) @ rot(y=-35), color=flat("FFE9DC"), ao=False)
    for a in (45, 135, 225, 315):
        q = math.radians(a)
        add(vm.cylinder(.010, .010, .085, 6), STEEL, tr(.092 * math.cos(q), -.440, z + .092 * math.sin(q)))
    # Power cable from the housing to the drum.
    add(vm.tube([(-.044, .020, .070), (-.075, -.030, .060), (-.080, -.140, .052), (-.074, -.240, .056), (-.066, -.300, .060)], .0085, 6), BLACK)
    # Sling, hanging in a slack loop on its own pivot.
    sl = b.bone("_sling")
    pts = []
    for i in range(12):
        t = i / 11
        s = math.sin(math.pi * t)
        pts.append((-.052 - .040 * s ** .7, lerp(.205, -.245, t), lerp(.095, .035, t) - .205 * s ** 1.15))
    add(k.sweep(pts, (1, 0, 0), [(-.015, -.004), (.015, -.004), (.015, .004), (-.015, .004)]), SAND_S, bone=sl)
    for i in (1, 10):
        add(k.block(.040, .022, .014, .003), STEEL, tr(*pts[i]), bone=sl, flat=True)


def build(b: vm.Build):
    hips, torso = b.bone("hips"), b.bone("torso")
    b.keep_part("_beam")
    body(b, hips, torso)
    pack(b, torso)
    leg(b, "leg_l", 1)
    leg(b, "leg_r", -1)
    arm(b, "arm_l", 1)
    arm(b, "arm_r", -1)
    head(b)
    designator(b)
