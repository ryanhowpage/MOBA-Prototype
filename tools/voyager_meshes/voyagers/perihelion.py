"""Perihelion, Fighter (Kestrel): a sun-grazer pilot who boxes.

Made by Opus 5.6 (Dec 2026): everything that faces forward has been bleached
white by forty close passes, and everything behind it is still copper and
char. A flight helmet with a white crest over a glowing visor; one lens is
broken and an amber eye looks out through the hole, above a bare, freckled
jaw. Shoulders of real heat-shield tiles, white in front and black behind; a
harness round the glowing diamond core; gold foil heat blanket at the hips;
boxing gauntlets with white-hot studs, forty tally marks scratched into the
left one. Three louvered back plates vent heat over a radiator, and the
broken halo is an iron arc that carries nine flares.
"""

import math
import random

import bmesh
import numpy as np
import vm
from vm import Vector, lerp, rot, smoothstep, tr
from voyagers import o6kit as k

SUIT = "hull+ink"
IRON = "trim+ink"
PAINT = "rgb:FFFFFF+ink"  # colored per vertex
TILE = "rgb:FFFFFF"  # the same without the outline: heat-shield tiles
CHAR = "rgb:221C1A"
CHAR_INK = "rgb:221C1A+ink"
ASH = "rgb:EADFCB+ink"
GOLD = "rgb:D9982F+metal"
FOIL = "rgb:FBD070+metal+ink"
STEEL = "rgb:8F8A86+metal"
GUN = "rgb:5A5049+metal+ink"
HOT = "var:_hot"
VENT = "var:_vent"

HEAT = [k.srgb(h) for h in ("2A2422", "4A2F22", "9A6238", "D9BE96", "F2E9DA")]

BODY = k.Skin([(.735, .100, .085), (.70, .165, .115), (.655, .240, .145), (.58, .262, .162), (.49, .250, .172), (.40, .226, .160),
               (.30, .200, .146), (.21, .194, .142), (.11, .214, .152), (.02, .226, .158)], 2.5)


def heat(t):
    """Char (0) through copper to bleached ash (1)."""
    t = min(max(t, 0.0), 1.0) * (len(HEAT) - 1)
    i = min(int(t), len(HEAT) - 2)
    return tuple(HEAT[i] + (HEAT[i + 1] - HEAT[i]) * (t - i))


def tile(corners, n, lift, inset):
    """One heat-shield tile on a surface: a low block with sloped sides."""
    bm = bmesh.new()
    mid = sum(corners, Vector()) / 4
    low = [bm.verts.new(c) for c in corners]
    top = [bm.verts.new(c + (mid - c).normalized() * inset + n * lift) for c in corners]
    bm.faces.new(top)
    for i in range(4):
        j = (i + 1) % 4
        bm.faces.new((low[i], low[j], top[j], top[i]))
    bm.normal_update()
    if bm.faces[:][0].normal.dot(n) < 0:
        bmesh.ops.reverse_faces(bm, faces=bm.faces)
    return bm


# ------------------------------------------------------------------ head

SIZE = 1.2


def _hair(q):
    """Cropped sideburns, burnt pale."""
    return k.step(.052, .062, q[:, 0]) * k.step(-.035, -.022, q[:, 1]) * k.step(-.062, -.045, q[:, 2]) * k.step(.03, .01, q[:, 1])


def _lip(d, q):
    """A short nose: the hollow under it is filled toward the lip."""
    d = k.su(d, k.cap(q, (0, -.103, -.043), (0, -.0925, -.066), .0095, .0085), .016)
    return k.su(d, k.ell(q, (.016, -.092, -.052), (.012, .012, .014)), .016)


def _skin(c, q, p):
    x, y, z = q.T
    # Freckles over nose and cheeks, and a pale burn along one side of the jaw.
    f = np.sin(p[:, 0] * 610 + 3 * np.sin(z * 330)) * np.sin(z * 560 + 2 * np.sin(p[:, 0] * 290))
    c = k.mix(c, k.srgb("7A4527"), .55 * k.step(.45, .8, f) * k.step(.052, .02, np.abs(z + .022)) * (y < -.045))
    burn = np.exp(-((p[:, 0] + .046) ** 2 / .0004 + (z + .062) ** 2 / .0009)) * (y < .0)
    return k.mix(c, k.srgb("EBC7A6"), .8 * k.step(.35, .6, burn + .12 * np.sin(z * 300 + x * 200)))


def visor(deg, v, lift=0.0):
    """A point on the visor: angle from the front, v from -1 (low) to 1."""
    a = math.radians(deg)
    side = abs(deg) / 72
    return Vector(((.129 + lift) * math.sin(a), .014 + v * (.036 - .010 * side) + .012 * side ** 2, (.145 + lift - .010 * abs(v)) * math.cos(a) + .008))


def helmet_point(yaw, h, lift=0.0):
    """The flight helmet's shell; h goes from its lower edge (0) to the crown (1)."""
    a = abs((yaw + 180) % 360 - 180)
    # High over the visor, down over the cheeks, level round the nape.
    low = float(np.interp(a, [0, 52, 66, 78, 96, 120, 180], [21, 20, 10, -26, -44, -38, -36]))
    p = math.radians(lerp(low, 87, h))
    y = math.radians(yaw)
    rx, ry, rz = .146 + lift, .164 + lift, .160 + lift
    return Vector((rx * math.sin(y) * math.cos(p), ry * math.sin(p) + .004, rz * math.cos(y) * math.cos(p) - .006))


def head(b):
    h = b.bone("head")
    face = k.Face(size=SIZE, skin="C0835A", warm="CF7450", lip="A4513F", dark="6B3F2B", hair_dark="CDB98F", hair_light="F4E8CC", iris="F0A020",
                  jaw=.90, nose=.86, brow=.75, hair=_hair, extra=_lip, tint=_skin)
    face.add(b, h, front=28, back=8, ears=False, pitches=[-72, -58, -49, -44, -40, -36.5, -33, -30, -27, -24, -21, -18, -15, -12, -9, -6, -2, 3, 9, 20])
    skin = k.srgb("A9704B")
    b.add(vm.loft([(-.21, .072, .070, 2), (-.13, .060, .062, 2), (-.06, .060, .062, 2)], 14, cap0=None, cap1=None), PAINT, h, at="head", color=lambda co: tuple(skin))

    # The shell, its rolled edge and a bolted seam.
    yaws = [360 * i / 36 for i in range(37)]
    out, _ = k.shell([[helmet_point(y, j / 6) for j in range(7)] for y in yaws], .010)
    b.add(out, SUIT, h, at="head")
    b.add(k.sweep([helmet_point(y, 0, -.002) for y in yaws[:-1]], (0, 1, 0), k.ring_pts(.0085, .0085, 5), close=True), CHAR, h, at="head")
    # White crest from brow to nape, and a bleached brow plate each side of it.
    crest, widths = [], []
    for i in range(12):
        t = i / 11
        a = math.radians(lerp(26, 196, t))
        crest.append((0, .166 * math.sin(a) + .006, .164 * math.cos(a) - .006))
        widths.append(k.chamfered(lerp(.066, .030, t), .030 + .030 * math.sin(math.pi * min(1, t * 1.15)) ** 1.5, .009))
    b.add(k.sweep(crest, (1, 0, 0), widths), PAINT, h, at="head", flat=True, color=lambda co: heat(lerp(1.0, .15, smoothstep(.03, -.14, co.z))))
    for s in (-1, 1):
        plate, _ = k.shell([[helmet_point(s * lerp(15, 60, i / 6), lerp(.03, .40 - .22 * i / 6, j / 3), .009) for j in range(4)] for i in range(7)], .012)
        b.add(plate, PAINT, h, at="head", color=lambda co: heat(lerp(.62, 1.05, smoothstep(.05, .13, co.z))))
        # Ear pods: iron cup, gold ring, a stub of steel pipe swept back.
        pod = tr(.143 * s, -.018, -.010) @ rot(z=-90 * s)
        b.add(vm.cylinder(.047, .041, .028, 16, .006), IRON, h, at="head", local=pod)
        b.add(vm.torus(.030, .006, 14, 5), GOLD, h, at="head", local=pod @ tr(0, .029, 0))
        b.add(vm.ellipsoid(.018, .007, .018, 10, 5), HOT, h, at="head", local=pod @ tr(0, .029, 0), ao=False)
        b.add(vm.tube([(.158 * s, -.018, -.030), (.156 * s, .010, -.080), (.140 * s, .050, -.125)], .012, 6, [.013, .012, .010]), STEEL, h, at="head")
        # Chin strap.
        strap = [face.on(s * y, p, .004) for y, p in ((74, -34), (58, -45), (34, -54), (0, -60))]
        b.add(vm.ribbon([q for q, _ in strap], [n for _, n in strap], .020, .006), CHAR, h, at="head")
        q, n = face.on(s * 62, -42, .008)
        b.add(k.block(.022, .026, .008, .002), GOLD, h, at="head", local=k.place(q, n), flat=True)

    # Visor: a dark frame, glowing glass, a hole over her left eye.
    ring = [visor(d, 1.12, .004) for d in range(-72, 73, 9)] + [visor(d, -1.12, .004) for d in range(72, -73, -9)]
    b.add(k.sweep(ring, (0, 0, 1), k.ring_pts(.010, .0075, 5), close=True), IRON, h, at="head")
    rng = random.Random(7)
    hole = (17.5, -.22)  # degrees, height
    edge = [rng.uniform(.80, 1.28) for _ in range(11)]
    bm = bmesh.new()
    cols, rows = 40, 7
    grid = [[(lerp(-70, 70, i / cols), lerp(-1, 1, j / rows)) for j in range(rows + 1)] for i in range(cols + 1)]
    vs = [[bm.verts.new(visor(d, v)) for d, v in col] for col in grid]

    def spread(d, v):
        """How far out from the hole's middle a point is; 1 is the broken edge."""
        x, y = (d - hole[0]) / 11.0, (v - hole[1]) / .66
        t = (math.atan2(y, x) / (2 * math.pi) % 1.0) * 11
        return math.hypot(x, y) / lerp(edge[int(t) % 11], edge[(int(t) + 1) % 11], t % 1.0)
    for i in range(cols):
        for j in range(rows):
            q = [(i, j), (i + 1, j), (i + 1, j + 1), (i, j + 1)]
            for t in ((q[0], q[1], q[2]), (q[0], q[2], q[3])) if (i + j) % 2 else ((q[0], q[1], q[3]), (q[1], q[2], q[3])):
                if spread(sum(grid[a][c][0] for a, c in t) / 3, sum(grid[a][c][1] for a, c in t) / 3) > 1.0:
                    bm.faces.new([vs[a][c] for a, c in t])
    bmesh.ops.delete(bm, geom=[v for v in bm.verts if not v.link_faces], context='VERTS')
    # Snap the glass round the hole to one jagged edge.
    for i, col in enumerate(vs):
        for j, vert in enumerate(col):
            if 0 < i < cols and 0 < j < rows and vert.is_valid and vert.is_boundary:
                d, v = grid[i][j]
                f = max(.75, min(1.3, 1 / max(spread(d, v), .01)))
                vert.co = visor(hole[0] + (d - hole[0]) * f, hole[1] + (v - hole[1]) * f)
    b.add(bm, "core", h, at="head", ao=False)
    # The iris behind it burns, so the eye still reads in the visor's glare.
    b.add(vm.ellipsoid(.0095, .0095, .005, 10, 4), HOT, h, at="head", local=tr(*face.at(.0335, -.0845, .0005)) @ rot(y=5), ao=False)
    b.add(vm.ellipsoid(.0038, .0046, .003, 6, 4), CHAR, h, at="head", local=tr(*face.at(.0338, -.0878, .0005)), ao=False)
    for line in (((7.5, .05), (0, .1), (-7, .45), (-13, .3), (-19, .95)), ((8, -.5), (2, -.55), (-3, -.98)), ((27, .15), (35, .1), (42, .5), (50, .4)),
                 ((28, -.5), (35, -.6), (39, -1.0)), ((35, .1), (45, -.25), (54, -.2))):
        pts = [visor(d, v, .0008) for d, v in line]
        b.add(vm.tube(pts, .0022, 4, [.0030 - .0018 * i / (len(pts) - 1) for i in range(len(pts))]), CHAR, h, at="head", ao=False)


# ------------------------------------------------------------------ body

def body(b, hips, torso, thighs):
    waist = vm.split(torso, hips, .13, .16)
    b.add(BODY.mesh(24, cap0=.3), SUIT, waist, at="torso")
    b.add(vm.loft([(-.115, .120, .098, 2.4), (-.04, .190, .140, 2.5), (.05, .222, .156, 2.5), (.10, .215, .152, 2.5)], 22, cap0=.4, cap1=None), SUIT, hips, at="hips")
    # Padded ribs down the flanks, where the suit has to bend.
    for s in (-1, 1):
        side, _ = BODY.sheet(58 * s, 122 * s, [.488, .42, .35, .28, .212], .007, .012, 7)
        b.add(side, CHAR_INK, waist, at="torso")
        for i in range(4):
            y = .252 + i * .062
            pts = [BODY.around(s * a, y, .006)[0] for a in (62, 76, 90, 104, 118)]
            b.add(vm.tube(pts, .018, 5, [.008, .018, .020, .018, .008]), CHAR_INK, waist, at="torso")
        # A gold seam from collarbone to hip.
        b.add(vm.tube([BODY.around(s * a, y, .003)[0] for a, y in ((40, .69), (52, .60), (47, .49), (43, .38), (44, .28), (48, .20))], .0055, 4), GOLD, waist, at="torso")

    # Breastplate of bleached tiles over the ribs, cut away round the core.
    rng = random.Random(3)
    for s in (-1, 1):
        for r, (y0, y1, a0, a1, n) in enumerate(((.655, .598, 12, 50, 2), (.592, .528, 17, 57, 2), (.522, .458, 30, 58, 1), (.452, .392, 24, 52, 1))):
            for i in range(n):
                p0, p1 = lerp(a0, a1, i / n) + 1.0, lerp(a0, a1, (i + 1) / n) - 1.0
                c = [BODY.around(s * a, y, .004)[0] for a, y in ((p0, y0), (p1, y0), (p1, y1), (p0, y1))]
                m = BODY.around(s * (p0 + p1) / 2, (y0 + y1) / 2)[1]
                col = heat(lerp(1.0, .62, (p0 + p1 - 24) / 90) - .07 * r + rng.uniform(-.06, .06))
                b.add(tile(c, m, .016, .006), TILE, torso, at="torso", flat=True, color=lambda co, col=col: col)

    # The core: a cut diamond in a stepped iron and gold mount.
    f = tr(0, .46, .172) @ rot(x=-3)
    dia = lambda r, w=1.0: [(0, -r), (r * w, 0), (0, r), (-r * w, 0)]
    b.add(k.plate(dia(.182, .94), .040, .010), IRON, torso, at="torso", local=f, flat=True)
    b.add(k.plate(dia(.146, .94), .030, .006), FOIL, torso, at="torso", local=f @ tr(0, 0, .016), flat=True)
    b.add(k.plate(dia(.122, .94), .030, .004), CHAR, torso, at="torso", local=f @ tr(0, 0, .022), flat=True)
    gem = k.shard([(x, y, 0) for x, y in dia(.108, .94)] + [(x, y, .030) for x, y in dia(.052, .94)] + [(0, 0, .036)], 0)
    b.add(gem, HOT, torso, at="torso", local=f @ tr(0, 0, .032), ao=False, flat=True)
    for i in range(4):  # a claw on every edge
        c = f @ rot(z=45 + 90 * i) @ tr(0, .083, .040)
        b.add(k.block(.030, .022, .020, .004), STEEL, torso, at="torso", local=c, flat=True)
    # Harness: straps from the mount over the shoulders and down to the belt.
    for s in (-1, 1):
        pts, nrm = [], []
        for x, y in ((.062, .555), (.088, .62), (.112, .675)):
            q, m = BODY.on(s * x, y, .026)
            pts.append(q); nrm.append(m)
        pts += [Vector((.125 * s, .742, .050)), Vector((.128 * s, .748, -.040))]
        nrm += [Vector((0, 1, .3)), Vector((0, 1, -.3))]
        for x, y in ((.120, .67), (.112, .60)):
            q, m = BODY.on(s * x, y, .016, True)
            pts.append(q); nrm.append(m)
        b.add(vm.ribbon(pts, nrm, .046, .014), CHAR, torso, at="torso")
        q, m = BODY.on(s * .100, .650, .034)
        b.add(k.block(.060, .034, .014, .004), GOLD, torso, at="torso", local=k.place(q, m) @ rot(z=-22 * s), flat=True)
        pts, nrm = [], []
        for x, y in ((.055, .375), (.082, .32), (.105, .26), (.120, .19)):
            q, m = BODY.on(s * x, y, .016)
            pts.append(q); nrm.append(m)
        b.add(vm.ribbon(pts, nrm, .040, .012), CHAR, waist, at="torso")
        q, m = BODY.on(s * .092, .293, .022)
        b.add(k.block(.050, .026, .012, .003), GOLD, waist, at="torso", local=k.place(q, m) @ rot(z=22 * s), flat=True)

    # Belt over a team light, a rising-sun buckle.
    b.add(vm.band(.100, .134, .234, .170, 2.5, .024, 24), "team", waist, at="torso", ao=False)
    b.add(vm.band(.130, .184, .226, .166, 2.5, .030, 24), CHAR_INK, waist, at="torso")
    b.add(k.block(.104, .074, .026, .008), IRON, waist, at="torso", local=tr(0, .152, .174), flat=True)
    sun = []
    for i in range(24):
        r, a = (.030, .021)[i % 2], 2 * math.pi * i / 24
        sun.append((r * math.sin(a), r * math.cos(a)))
    b.add(vm.slab(sun[::-1], .014, .001, 1), GOLD, waist, at="torso", local=tr(0, .152, .188), flat=True)

    # Collar: padded char ring, gold lip, a team light at the nape.
    b.add(k.sweep([(.108 * math.sin(a), .735 + .022 * (1 - math.cos(a)) / 2, .098 * math.cos(a) - .006) for a in [2 * math.pi * i / 20 for i in range(20)]],
                  (0, 1, 0), k.ring_pts(.030, .020, 7), close=True), CHAR_INK, torso, at="torso")
    b.add(k.sweep([(.106 * math.sin(a), .766 + .022 * (1 - math.cos(a)) / 2, .096 * math.cos(a) - .006) for a in [2 * math.pi * i / 20 for i in range(20)]],
                  (0, 1, 0), k.ring_pts(.007, .007, 5), close=True), GOLD, torso, at="torso")

    # Radiator under the back plates: glowing slots in an iron block.
    out, _ = BODY.sheet(180 - 52, 180 + 52, [.665, .56, .46, .36, .27], .006, .012, 11)
    b.add(out, IRON, waist, at="torso")
    for i in range(6):
        y = .30 + i * .055
        b.add(k.sweep([BODY.around(a, y, .009)[0] for a in range(150, 211, 15)], (0, 1, 0), k.ring_pts(.009, .008, 4)), VENT, waist, at="torso", ao=False)


def crinkle(co):
    """Creased foil: bright and dull facets side by side."""
    v = math.sin(co.x * 97 + 5 * math.sin(co.y * 41)) * math.sin(co.y * 83 + 4 * math.sin(co.z * 60 + co.x * 35))
    t = .5 + .5 * v
    return (lerp(.76, 1.0, t), lerp(.62, 1.0, t), lerp(.38, 1.0, t))


def foil(b, hips, thighs):
    """Gold foil heat blanket: two torn panels in front, a longer one behind."""
    rng = np.random.default_rng(11)

    def panel(name, a0, a1, length, cols, legs):
        pv = b.bone(name)

        def rule(co):
            low = smoothstep(.06, -.32, co[1])
            top = smoothstep(.02, .10, co[1])
            leg = low * .50
            left = smoothstep(-.09, .09, co[0]) if legs == 2 else float(legs == 0)
            out = {hips: top, pv: (1 - top) * (1 - leg), thighs[0]: (1 - top) * leg * left, thighs[1]: (1 - top) * leg * (1 - left)}
            return {q: w for q, w in out.items() if w > 0}
        rows_n = 7
        tear = rng.uniform(-.045, .045, cols)
        tear[0] = tear[-1] = .035
        g = []
        for i in range(cols):
            u = i / (cols - 1)
            a = math.radians(lerp(a0, a1, u))
            col = []
            for j in range(rows_n):
                t = j / (rows_n - 1)
                wrinkle = (rng.uniform(-.011, .011) if 0 < j else 0) + .012 * t * math.cos(u * 15 + 2.2 * math.sin(t * 5))
                r = 1.0 + .20 * t
                y = .118 - (length - tear[i] * (1 if j == rows_n - 1 else .5 * t)) * t
                sn, cs = math.sin(a), math.cos(a)
                e = (abs(sn / .238) ** 2.5 + abs(cs / .172) ** 2.5) ** -.4
                col.append((sn * (e * r + wrinkle), y, cs * (e * r + wrinkle) + math.copysign(.018 * t, cs)))
            g.append(col)
        out, back = k.shell(g, .010)
        b.add(out, FOIL, rule, at="hips", flat=True, color=crinkle)
        b.add(back, CHAR, rule, at="hips")
        # Quilted seams and a charred, torn hem.
        for j in (3,):
            b.add(vm.tube([Vector(c[j]) + Vector((c[j][0], 0, c[j][2])).normalized() * .002 for c in g], .0038, 4), CHAR, rule, at="hips")
        hem = [Vector(c[-1]) for c in g]
        b.add(vm.tube(hem, .0095, 4), ASH, rule, at="hips")
        for i in (0, cols - 1):
            b.add(vm.tube([Vector(p) for p in g[i]], .0060, 4), CHAR, rule, at="hips")
    panel("_foil_l", 11, 62, .43, 8, 0)
    panel("_foil_r", -62, -11, .37, 8, 1)
    panel("_foil_b", 180 - 50, 180 + 50, .52, 13, 2)


def pauldrons(b, torso):
    """Heat-shield domes tiled row by row, bleached where they met the sun."""
    rng = random.Random(5)
    rx, ry, rz = .200, .150, .212
    for s in (-1, 1):
        m = tr(.362 * s, .672, 0) @ rot(z=-11 * s)

        def on(az, el, lift=0.0):
            a, e = math.radians(az), math.radians(el)
            p = Vector((s * rx * math.sin(a) * math.cos(e), ry * math.sin(e), rz * math.cos(a) * math.cos(e)))
            n = Vector((p.x / rx ** 2, p.y / ry ** 2, p.z / rz ** 2)).normalized()
            return p + n * lift, n
        rings = [(ry * math.sin(e), rx * math.cos(e), rz * math.cos(e), 2) for e in [math.radians(x) for x in (0, 24, 48, 70)]]
        b.add(vm.loft(rings, 18, cap0=0, cap1=.1), IRON, torso, at="torso", local=m)
        for r, (e0, e1, n) in enumerate(((5, 24, 14), (26, 44, 12), (46, 63, 9), (65, 81, 5))):
            for i in range(n):
                a0, a1 = 360 * (i + .5 * (r % 2)) / n + 1.6 + r * .8, 360 * (i + 1 + .5 * (r % 2)) / n - 1.6 - r * .8
                mid = (a0 + a1) / 2
                c = [on(a, e, -.002)[0] for a, e in ((a0, e0), (a1, e0), (a1, e1), (a0, e1))]
                front = math.cos(math.radians(mid)) * math.cos(math.radians(e0)) * .9 + .32 * math.sin(math.radians(e1))
                col = heat(smoothstep(-.10, .92, front) + rng.uniform(-.07, .07))
                b.add(tile(c, on(mid, (e0 + e1) / 2)[1], .022, .008), TILE, torso, at="torso", local=m, flat=True, color=lambda co, col=col: col)
        b.add(vm.ellipsoid(.030, .012, .032, 12, 5), GOLD, torso, at="torso", local=m @ tr(0, ry + .006, 0))
        # Gold rim over a team light, all the way round.
        rim = lambda grow, y: [((rx + grow) * math.sin(a), y, (rz + grow) * math.cos(a)) for a in [2 * math.pi * i / 28 for i in range(24)]]
        b.add(k.sweep(rim(.006, .004), (0, 1, 0), k.ring_pts(.011, .009, 5), close=True), FOIL, torso, at="torso", local=m)
        b.add(k.sweep(rim(.002, -.020), (0, 1, 0), k.ring_pts(.014, .014, 5), close=True), "team", torso, at="torso", local=m, ao=False)


def plates(b, torso):
    """Three louvered back plates on their hinges."""
    outline = [(-.060, .018), (-.074, -.075), (-.068, -.300), (-.030, -.415), (0, -.440), (.030, -.415), (.068, -.300), (.074, -.075), (.060, .018)]
    inner = [(-.048, -.050), (-.045, -.292), (-.018, -.372), (.018, -.372), (.045, -.292), (.048, -.050)]
    for i in range(3):
        name = "_plates[%d]" % i
        p = b.bone(name)
        o = tr(0, 0, -.034)
        b.add(k.plate(outline, .026, .007), PAINT, p, at=name, local=o, flat=True, color=lambda co: heat(lerp(.42, .98, smoothstep(-.27, -.43, co.y))))
        b.add(k.plate(inner, .010, .002), VENT, p, at=name, local=o @ tr(0, 0, -.011), ao=False, flat=True)
        b.add(k.plate(inner, .010, .002), VENT, p, at=name, local=o @ tr(0, 0, .011) @ vm.scl(.45, 1, 1), ao=False, flat=True)
        # Louvers over the glow, tilted like shutters.
        for j in range(6):
            y = -.082 - j * .046
            w = .104 if y > -.29 else .076
            b.add(k.bar(w, .029, .010), IRON, p, at=name, local=o @ tr(0, y, -.024) @ rot(x=-24), flat=True)
        for s in (-1, 1):  # side rails
            b.add(k.sweep([(.057 * s, -.040, 0), (.060 * s, -.080, 0), (.055 * s, -.300, 0), (.022 * s, -.392, 0)], (1, 0, 0), k.chamfered(.014, .024, .004)),
                  FOIL, p, at=name, local=o @ tr(0, 0, -.016), flat=True)
        b.add(vm.lathe([(.021, 0), (.021, .128)], 8), STEEL, p, at=name, local=tr(-.064, .004, -.030) @ rot(z=-90))
        for x in (-.040, .040):
            b.add(vm.lathe([(.027, 0), (.027, .022)], 8), IRON, p, at=name, local=tr(x - .011, .004, -.030) @ rot(z=-90))


# ------------------------------------------------------------------ limbs

def leg(b, name, side):
    thigh, shin = b.leg(name, -.47, -.845)
    knee = vm.split(thigh, shin, -.47, .13)
    b.add(vm.loft([(.05, .090, .098, 2.3), (-.06, .104, .112, 2.3), (-.18, .101, .108, 2.3), (-.30, .090, .094, 2.3), (-.40, .077, .082, 2.2), (-.47, .072, .078, 2.2),
                   (-.55, .075, .083, 2.2), (-.64, .076, .086, 2.2), (-.72, .068, .074, 2.2)], 14, cap0=.4, cap1=None), SUIT, knee, at=name)
    # Outer thigh: a char panel with quilted ribs and a gold edge.
    sk = k.Skin([(-.05, .104, .112), (-.18, .101, .108), (-.30, .090, .094), (-.40, .077, .082)], 2.3)
    side_panel, _ = sk.sheet(48 * side, 132 * side, [-.115, -.18, -.26, -.335], .006, .010, 6)
    b.add(side_panel, CHAR_INK, thigh, at=name)
    for i in range(3):
        y = -.160 - i * .062
        pts = [sk.around(side * a, y, .004)[0] for a in (54, 72, 90, 108, 126)]
        b.add(vm.tube(pts, .014, 5, [.007, .015, .017, .015, .007]), CHAR_INK, thigh, at=name)
    b.add(vm.band(-.378, -.352, .090, .095, 2.3, .012, 16), GOLD, thigh, at=name)
    # Knee: a bleached cup on an iron ring.
    kb = vm.split(thigh, shin, -.47, .05)
    b.add(vm.ellipsoid(.072, .080, .036, 12, 8), IRON, kb, at=name, local=tr(0, -.468, .068))
    b.add(k.shard(k.slate([(0, -.070), (.046, -.036), (.050, .030), (.024, .060), (-.024, .060), (-.050, .030), (-.046, -.036)], .030, .0, (0, .0, .036), .62), .004),
          ASH, kb, at=name, local=tr(0, -.466, .088), flat=True)
    # Boot, shin tiles, a white-hot cuff.
    k.boot(b, name, shin, -.96, "rgb:3A2A22+ink", sole=CHAR_INK, w=1.16, length=1.10, top=.270, shaft=1.10)
    b.add(vm.sphere_patch(.090, -88, 88, 3, 80, 10, 5, ry=.062, rz=.100, center=(0, -.938, .100)), PAINT, shin, at=name,
          color=lambda co: heat(lerp(.55, 1.0, smoothstep(.10, .18, co.z))))
    b.add(vm.band(-.724, -.696, .103, .107, 2.2, .018, 14), HOT, shin, at=name, ao=False)
    for y in (-.690, -.732):
        b.add(vm.band(y - .009, y + .009, .107, .111, 2.2, .022, 14), CHAR_INK, shin, at=name)
    guard = k.Skin([(-.90, .092, .110), (-.80, .086, .098), (-.745, .096, .102), (-.68, .098, .102), (-.60, .090, .100), (-.52, .086, .096)], 2.2)
    for r, (y0, y1, a) in enumerate(((-.535, -.606, 44), (-.612, -.680, 48), (-.748, -.812, 44))):
        for u0, u1 in ((-a, -1.5), (1.5, a)):
            c = [guard.around(d, y, .002)[0] for d, y in ((u0, y0), (u1, y0), (u1, y1), (u0, y1))]
            mid = (u0 + u1) / 2
            b.add(tile(c, guard.around(mid, (y0 + y1) / 2)[1], .018, .006), TILE, shin, at=name, flat=True,
                  color=lambda co, r=r, u=u0: heat(.93 - .10 * r - (.09 if u > 0 else 0)))
    b.add(vm.band(-.862, -.842, .078, .096, 2.3, .012, 16, cz=.010), CHAR, shin, at=name)


def arm(b, name, side):
    upper, fore = b.arm(name, -.30)
    elbow = vm.split(upper, fore, -.30, .12)
    b.add(vm.loft([(.075, .050, .050, 2), (.045, .080, .084, 2), (-.02, .088, .092, 2), (-.09, .080, .084, 2), (-.17, .072, .075, 2), (-.225, .066, .068, 2)],
                  14, cap0=.5, cap1=None), SUIT, elbow, at=name)
    rings = []
    for i in range(5):
        y = -.215 - i * .034
        rings += [(y, .060, .062, 2), (y - .017, .073, .075, 2)]
    b.add(vm.loft(rings, 14, cap0=None, cap1=None), CHAR, elbow, at=name)
    b.add(vm.band(-.222, -.200, .075, .078, 2, .012, 14), GOLD, upper, at=name)
    # A lower shoulder plate that turns with the arm, under the dome.
    g = []
    for i in range(11):
        a = math.radians(lerp(-96, 96, i / 10))
        g.append([(side * math.cos(a) * r, y, math.sin(a) * r * 1.06) for r, y in ((.106, -.010), (.120, -.055), (.122, -.105))])
    out, _ = k.shell(g, .012)
    b.add(out, IRON, upper, at=name)
    b.add(vm.tube([c[-1] for c in g], .0085, 5), GOLD, upper, at=name)
    gauntlet(b, name, side, fore)


def gauntlet(b, name, side, f):
    """A boxing gauntlet the size of her head. Knuckles down, thumb in front."""
    add = lambda bm, role, local=None, **kw: b.add(bm, role, f, at=name, local=local, **kw)
    s = side
    sec = lambda w, d: k.chamfered(w, d, min(w, d) * .25)
    # Forearm bell with a gold mouth.
    bell = [(-.345, .160, .164), (-.375, .206, .212), (-.440, .212, .220), (-.520, .190, .198), (-.545, .168, .176)]
    add(k.sweep([(0, y, 0) for y, _, _ in bell], (1, 0, 0), [sec(w, d) for _, w, d in bell]), GUN, flat=True)
    add(k.sweep([(0, -.352, 0), (0, -.374, 0)], (1, 0, 0), sec(.222, .228)), FOIL, flat=True)
    add(vm.loft([(-.535, .072, .076, 2), (-.560, .082, .086, 2), (-.590, .074, .080, 2)], 14, cap0=None, cap1=None), CHAR)
    add(k.sweep([(0, -.548, 0), (0, -.566, 0)], (1, 0, 0), sec(.180, .188)), HOT, ao=False, flat=True)
    # Outer forearm plate: tally marks on the left, exhaust slots on the right.
    pl = tr(.108 * s, -.448, 0) @ rot(y=90 * s, z=0)
    add(k.plate([(-.050, -.070), (.050, -.070), (.076, -.030), (.076, .050), (.056, .066), (-.056, .066), (-.076, .050), (-.076, -.030)], .026, .006), PAINT, pl, flat=True,
        color=lambda co: heat(lerp(.70, 1.0, smoothstep(-.08, .07, co.x * s * -1))))
    if s > 0:
        for i in range(8):
            cx, cy = -.048 + (i % 4) * .032, .026 - (i // 4) * .046
            for j in range(4):
                add(k.bar(.0028, .028, .006), CHAR, pl @ tr(cx - .009 + j * .006, cy, .014), flat=True)
            add(k.bar(.0028, .036, .006), CHAR, pl @ tr(cx, cy, .0155) @ rot(z=48), flat=True)
    else:
        for i in range(3):
            add(k.block(.094, .015, .012, .002), CHAR, pl @ tr(0, .036 - i * .034, .012), flat=True)
            add(k.bar(.080, .007, .014), HOT, pl @ tr(0, .036 - i * .034, .014), ao=False, flat=True)
    # Two exhaust stubs behind the elbow side.
    for x in (-.042, .042):
        add(vm.lathe([(.020, 0), (.020, .075), (.027, .095), (.019, .095), (.016, .070)], 8, True, False), STEEL, tr(x, -.440, -.106) @ rot(x=-38))
    # Fist: iron block, bleached back plate, four fingers with hot seams between.
    fist = [(-.578, .150, .166), (-.608, .190, .214), (-.680, .204, .232), (-.728, .192, .224)]
    add(k.sweep([(0, y, 0) for y, _, _ in fist], (1, 0, 0), [sec(w, d) for _, w, d in fist]), GUN, flat=True)
    bk = tr(.102 * s, -.660, 0) @ rot(y=90 * s)
    add(k.shard(k.slate([(-.078, -.058), (.078, -.058), (.092, .010), (.060, .054), (-.060, .054), (-.092, .010)], .024, -.004, None, .80), .004), PAINT, bk, flat=True,
        color=lambda co: heat(lerp(.72, 1.0, smoothstep(-.09, .08, co.x * s * -1))))
    dia = [(0, -.030), (.024, 0), (0, .030), (-.024, 0)]
    add(k.plate(dia, .012, .002), HOT, bk @ tr(0, -.004, .026), ao=False, flat=True)
    add(k.block(.170, .046, .214, .006), HOT, tr(0, -.732, 0), ao=False, flat=True)
    for i in range(4):
        z = (-.081, -.027, .027, .081)[i]
        dy = (.006, 0, 0, .008)[i]
        add(k.block(.186, .052, .045, .008), GUN, tr(.004 * s, -.750 + dy, z), flat=True)
        add(k.block(.044, .100, .045, .009), GUN, tr(-.104 * s, -.708 + dy, z), flat=True)
        stud = k.shard([(x, y, 0) for x, y in ((-.026, -.017), (.026, -.017), (.026, .017), (-.026, .017))] + [(-.012, 0, .020), (.012, 0, .020)], 0)
        add(stud, HOT, tr(.042 * s, -.775 + dy, z) @ rot(x=90) @ rot(z=0), ao=False, flat=True)
        add(k.bar(.060, .008, .041), PAINT, tr(.042 * s, -.776 + dy, z), flat=True, color=lambda co: heat(.95))
    # Thumb folded across the front.
    add(k.block(.060, .100, .050, .012), GUN, tr(.030 * s, -.650, .126) @ rot(z=16 * s), flat=True)
    add(k.block(.096, .046, .046, .011), PAINT, tr(-.022 * s, -.706, .130) @ rot(z=10 * s), flat=True, color=lambda co: heat(.88))


# ------------------------------------------------------------------ halo

def flare(outline):
    """A flame blade with a ridge down both faces: a flat rim, thick in the middle."""
    bm = bmesh.new()
    n = len(outline)  # base right to tip to base left
    half = n // 2
    rim = [bm.verts.new((x, y, 0)) for x, y in outline]
    for z in (.017, -.017):
        mid = [bm.verts.new(((outline[i][0] + outline[n - 1 - i][0]) / 2, outline[i][1], z)) for i in range(half)]
        for side in (rim[:half + 1], [rim[n - 1 - i] for i in range(half + 1)]):
            for i in range(half - 1):
                bm.faces.new((side[i], side[i + 1], mid[i + 1], mid[i]))
            bm.faces.new((side[half - 1], side[half], mid[half - 1]))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    return bm


def halo(b):
    """A broken iron arc with nine flares, long and short by turns."""
    h = b.bone("_halo")
    add = lambda bm, role, local=None, **kw: b.add(bm, role, h, at="_halo", local=local, **kw)
    arc = []
    for i in range(29):
        a = math.radians(lerp(-150, 146, i / 28))
        arc.append((.205 * math.sin(a), .205 * math.cos(a), 0))
    secs = [k.chamfered(.022 * w, .030 * w, .006 * w) for w in [min(1.0, .35 + .25 * min(i, 28 - i)) for i in range(29)]]
    add(k.sweep(arc, (0, 0, 1), [[(q[1], q[0]) for q in sc] for sc in secs]), IRON, flat=True)
    for i in range(9):
        deg = -135 + i * 33.75
        long = i % 2
        m = rot(z=-deg) @ tr(0, .205, 0)
        ln = .235 if long else .150
        # A gold socket, then a flame-shaped blade that bends with the spin.
        add(k.block(.060 if long else .050, .046, .042, .008, (.72, .72)), FOIL, m @ tr(0, .012, 0), flat=True)
        w, bend = (.034, .030) if long else (.027, .040)
        left, right = [], []
        for t in (0, .25, .55, .82):
            half = w * (1 - t) ** .75 * (1 + .55 * math.sin(math.pi * min(1, t * 1.6)))
            x = bend * t ** 2
            left.append((x - half, .028 + ln * t))
            right.append((x + half, .028 + ln * t))
        outline = right + [(bend, .028 + ln)] + left[::-1]
        add(flare(outline), HOT, m, ao=False, flat=True)


def build(b: vm.Build):
    hips, torso = b.bone("hips"), b.bone("torso")
    thighs = (b.leg("leg_l", -.47, -.845)[0], b.leg("leg_r", -.47, -.845)[0])
    body(b, hips, torso, thighs)
    foil(b, hips, thighs)
    pauldrons(b, torso)
    plates(b, torso)
    leg(b, "leg_l", 1)
    leg(b, "leg_r", -1)
    arm(b, "arm_l", 1)
    arm(b, "arm_r", -1)
    head(b)
    halo(b)
