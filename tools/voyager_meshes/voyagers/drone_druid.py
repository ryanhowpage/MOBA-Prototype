"""Thrum, Keeper of the Swarm (Enchanter, Drifter grove-barges): a tall
gardener-monk who keeps drones the way others keep bees.

Made by Opus 5.6 (Dec 2026): a deep moss hood with a long tail over a sealed
beekeeper's helmet, whose visor is a honeycomb of dark glass with two cells
lit honey-amber; a leaf-cut mantle edged in team light, a robe in heavy folds
under a skirt of broad cloth leaves, a linen scapular down the front and back
with a brass honeycomb on it, bell sleeves, a rope belt with honeycomb charms,
a seed pouch and a trowel. On his back a coiled straw hive. The staff is a
pale trellis with a vine climbing it and the hive lantern under its crook. The
drones are little machines now: thorny bees, long wasps and armored beetles.
"""

import math

import numpy as np
import vm
from vm import Vector, lerp, rot, smoothstep, tr
from voyagers import o6kit as k

ROBE = "hull+ink"
PAINT = "rgb:FFFFFF+ink"  # colored per vertex
MARK = "rgb:FFFFFF"  # the same without an outline: small, thin or hidden parts
BRASS = "rgb:C79A48+metal"
BRASS_INK = "rgb:C79A48+metal+ink"
HONEY = "var:_eye_mat"
LAMP = "var:_lantern_mat"

MOSS, MOSS_L, MOSS_D = "6F8A48", "9DB463", "465C30"
ROBE_L, ROBE_D = "3F6A38", "28472A"
LINEN, LINEN_D = "EBD494", "B99C5C"
STRAW, STRAW_D = "F0BE55", "9A6A28"
WOOD, WOOD_D = "CFA36A", "8E6436"
LEATHER, DARK = "6B4527", "231D17"
LEAF, LEAF_D = "A5CF5A", "5F8F34"

BODY = k.Skin([(.735, .090, .080), (.70, .160, .115), (.64, .208, .136), (.52, .212, .142), (.38, .196, .136), (.24, .184, .132),
               (.12, .190, .140), (.02, .204, .152), (-.07, .212, .162)], 2.3)


def flat(hexa):
    c = tuple(k.srgb(hexa))
    return lambda co: c


def blend(a, b, w):
    a, b = k.srgb(a), k.srgb(b)
    return tuple(a + (b - a) * min(max(w, 0.0), 1.0))


def hexagon(r, turn=0.0):
    return [(r * math.sin(math.radians(60 * i + turn)), r * math.cos(math.radians(60 * i + turn))) for i in range(6)][::-1]


def cell(r, depth, edge=.003, turn=0.0):
    """A comb cell facing +Z with a cut edge and no back (use flat)."""
    bm = vm.bmesh.new()
    o = hexagon(1.0, turn)
    loops = [[bm.verts.new((x * q, y * q, z)) for x, y in o] for q, z in ((r, -depth / 2), (r, depth / 2 - edge), (r - edge, depth / 2))]
    bm.faces.new(loops[2])
    for a, b in zip(loops, loops[1:]):
        for i in range(6):
            j = (i + 1) % 6
            bm.faces.new((a[i], a[j], b[j], b[i]))
    bm.normal_update()
    if [f for f in bm.faces if len(f.verts) == 6][0].normal.z < 0:
        vm.bmesh.ops.reverse_faces(bm, faces=bm.faces)
    return bm


# ------------------------------------------------------------------ hood and helmet

EYE_Y = .080


def visor(x, y, lift=0.0):
    """A point on the visor's dome (head space) and its normal."""
    rx, ry, rz = .122, .118, .092
    q = max(0.0, 1.0 - (x / rx) ** 2 - ((y - EYE_Y) / ry) ** 2)
    z = rz * math.sqrt(q)
    n = Vector((x / rx ** 2, (y - EYE_Y) / ry ** 2, max(z, .012) / rz ** 2)).normalized()
    return Vector((x, y, .084 + z)) + n * lift, n


def head(b):
    h = b.bone("head")
    add = lambda bm, role, local=None, w=h, **kw: b.add(bm, role, w, at="head", local=local, **kw)
    # Neck bellows and the helmet's shell.
    add(vm.lathe([(.078, -.16), (.090, -.135), (.076, -.115), (.090, -.095), (.080, -.07)], 10, False, False), MARK, color=flat(DARK))
    add(vm.loft([(-.075, .092, .098, 2.2, 0, .004), (-.045, .118, .122, 2.2, 0, .004), (.02, .136, .136, 2.2), (.09, .138, .138, 2.2), (.16, .118, .120, 2.1), (.205, .07, .072, 2)], 14, cap0=0, cap1=0),
        PAINT, color=flat("4B5140"))
    # The visor: a brass dome whose gaps show as the comb, dark glass cells on
    # it, and the two lit cells of his eyes.
    rows = []
    for j in range(6):
        r = math.sin(math.pi / 2 * j / 5) * .985
        rows.append([visor(.122 * r * math.sin(a), EYE_Y + .118 * r * math.cos(a))[0] for a in [2 * math.pi * i / 24 for i in range(25)]])
    dome = vm.bmesh.new()
    vs = [[dome.verts.new(p) for p in row[:-1]] for row in rows[1:]]
    tip = dome.verts.new(rows[0][0])
    for i in range(24):
        m = (i + 1) % 24
        dome.faces.new((tip, vs[0][m], vs[0][i]))
        for a, c in zip(vs, vs[1:]):
            dome.faces.new((a[i], a[m], c[m], c[i]))
    dome.normal_update()
    if next(iter(dome.faces)).normal.z < 0:
        vm.bmesh.ops.reverse_faces(dome, faces=dome.faces)
    add(dome, BRASS, ao=False)
    pitch = .0475
    for row in range(-2, 3):
        for col in range(-3, 4):
            x, y = (col + (.5 if row % 2 else 0)) * pitch, EYE_Y + .004 + row * pitch * .866
            if (x / .122) ** 2 + ((y - EYE_Y) / .118) ** 2 > .80:
                continue
            p, n = visor(x, y, .002)
            eye = row == 0 and abs(col) == 1
            m = k.place(p, n)
            if eye:
                add(cell(.0268, .016, .003), HONEY, m, ao=False, flat=True)
            else:
                shine = smoothstep(-.02, .10, y - EYE_Y + .35 * (-x))
                c = blend("1D2C24", "86AD86", shine)
                add(cell(.0240, .010, .0035), MARK, m, ao=False, flat=True, color=lambda co, c=c: c)
    bezel = [(.129 * math.sin(a), EYE_Y + .125 * math.cos(a), .084) for a in [2 * math.pi * i / 24 for i in range(24)]]
    add(k.sweep(bezel, (0, 0, 1), k.ring_pts(.017, .011, 5), close=True), BRASS_INK)
    for i in range(6):
        a = math.radians(60 * i + 30)
        add(vm.ellipsoid(.0085, .0085, .006, 5, 3), MARK, tr(.129 * math.sin(a), EYE_Y + .125 * math.cos(a), .101), color=flat("7C5A24"))
    # Breather: a hexagon grille between two filter cans.
    g = tr(0, -.056, .140) @ rot(x=14)
    add(cell(.036, .030, .005, 30), BRASS_INK, g, flat=True)
    for i in range(3):
        add(k.bar(.034, .0062, .034), MARK, g @ tr(0, .013 - .013 * i, 0), color=flat(DARK))
    for s in (-1, 1):
        c = tr(.062 * s, -.052, .112) @ rot(y=38 * s) @ rot(x=98)
        add(vm.cylinder(.027, .030, .046, 12, .005), PAINT, c, color=flat("59604A"))
        add(vm.torus(.0285, .0045, 12, 4), BRASS, c @ tr(0, .032, 0))
        add(vm.cylinder(.020, .020, .004, 10), MARK, c @ tr(0, .045, 0), color=flat(DARK))
    hood(b, h)


# (y, z, lean, half width, half height, how far round): the hood as arches
# from the rim over the crown and out into its tail.
HOOD = [(.080, .120, -10, .176, .190, 126), (.083, .084, -8, .182, .198, 135), (.086, .040, -5, .184, .203, 142), (.088, -.020, 3, .183, .200, 152),
        (.090, -.080, 14, .173, .186, 166), (.094, -.135, 28, .149, .156, 178), (.098, -.185, 46, .114, .118, 179), (.082, -.228, 68, .080, .084, 179),
        (.045, -.262, 92, .056, .058, 179), (-.005, -.284, 104, .040, .042, 179), (-.062, -.294, 100, .029, .030, 179), (-.118, -.300, 88, .020, .021, 179), (-.165, -.296, 70, .010, .010, 179)]


def hood(b, h):
    tail = b.bone("_hood_tail")

    def rule(co):
        t = smoothstep(-.17, -.26, co[2]) * smoothstep(-.10, -.2, co[2])
        return {h: 1 - t, tail: t}
    nu = 27
    g = []
    for i in range(nu):
        u = lerp(-1, 1, i / (nu - 1))
        row = []
        for j, (y, z, lean, rx, ry, far) in enumerate(HOOD):
            a = math.radians(u * far)
            # Folds that gather toward the nape, and a crease along the crown.
            f = 1 + (.022 * math.sin(a * 5 + j * .55) * smoothstep(.5, 3, j) + .018 * math.cos(a * 9) * smoothstep(3, 6, j)) * (1 - smoothstep(8, 11, j))
            peak = .020 * max(0, math.cos(a)) ** 8 * smoothstep(9, 4, j)
            l = math.radians(lean)
            v = (ry * f + peak) * math.cos(a)
            row.append((rx * f * math.sin(a), y + v * math.cos(l), z - v * math.sin(l) + (.030 * math.cos(a) if j == 0 else 0)))
        g.append(row)
    out, _ = k.shell(g, .013)
    shade = lambda co: blend(MOSS_D, MOSS_L, .30 + .45 * smoothstep(-.10, .28, co[1]) - .25 * smoothstep(-.12, -.28, co[2]))
    b.add(out, PAINT, rule, at="head", color=shade)
    b.add(k.shell([r[:9:2] for r in g[::2]], .016)[1], MARK, rule, at="head", color=flat("38472A"))
    # A rolled linen edge with a brass thread, and a brass bead on the tail.
    rim = [r[0] for r in g]
    b.add(k.sweep(rim, (0, 0, 1), k.ring_pts(.019, .0125, 5)), PAINT, h, at="head", color=flat(LINEN))
    b.add(vm.tube([(p[0] * .975, .08 + (p[1] - .08) * .975, p[2] + .015) for p in rim], .0045, 3), BRASS, h, at="head")
    b.add(vm.ellipsoid(.019, .026, .019, 8, 6), BRASS_INK, tail, at="head", local=tr(0, -.182, -.293))
    # A seam over the crown.
    b.add(vm.tube([Vector(g[nu // 2][j]) + Vector((0, .002, 0)) for j in range(1, 9)], .0045, 4), MARK, rule, at="head", color=flat(MOSS_D))


# ------------------------------------------------------------------ robe

def skirt(phi, t, off=0.0, folds=True):
    """The robe (robe space): phi from the front over his left, t down."""
    q = t ** .92
    flat_ = smoothstep(.30, .62, abs(math.atan2(math.sin(phi), math.cos(phi)))) * smoothstep(.30, .62, abs(math.atan2(math.sin(phi - math.pi), math.cos(phi - math.pi))))
    f = (math.sin(phi * 9 + .5) + .45 * math.sin(phi * 14 + 1.7)) * .028 * t ** 1.05 * (.2 + .8 * flat_) if folds else .004 * t
    rx, rz = .206 + .182 * q, .157 + .170 * q
    return Vector((math.sin(phi) * (rx + f + off), lerp(.0, -.952, t), math.cos(phi) * (rz + f + off)))


def robe(b):
    r = b.bone("robe")
    add = lambda bm, role, w=r, local=None, **kw: b.add(bm, role, w, at="robe", local=local, **kw)
    cols, nv = 49, 8
    g = [[skirt(2 * math.pi * i / (cols - 1) + math.pi / 2, j / (nv - 1)) for j in range(nv)] for i in range(cols)]
    out, _ = k.shell(g, .012)
    _, lining = k.shell([[c[j] for j in (0, 4, 7)] for c in g[::2]], .030)
    add(out, PAINT, color=lambda co: blend(ROBE_L, ROBE_D, smoothstep(-.45, -.95, co[1])))
    add(lining, MARK, color=flat("26301C"))
    # Hem: a linen band between two brass cords.
    hem = [[skirt(2 * math.pi * i / (cols - 1) + math.pi / 2, t, .006) for t in (.925, .985)] for i in range(cols)]
    add(k.shell(hem, .004)[0], MARK, color=flat(LINEN))
    for t in (.922, .990):
        ring = [skirt(2 * math.pi * i / 48 + math.pi / 2, t, .007) for i in range(48)]
        add(k.sweep(ring, (0, 1, 0), k.ring_pts(.008, .008, 3), close=True), BRASS)
    # Broad cloth leaves over the hips, each with a vein.
    for n, (deg, ln, wd) in enumerate(((38, .50, .115), (-38, .50, .115), (78, .58, .125), (-78, .58, .125), (122, .52, .120), (-122, .52, .120))):
        a0 = math.radians(deg)
        under = n >= 2 and n < 4
        rows = []
        for i in range(7):
            u = lerp(-1, 1, i / 6)
            row = []
            for j in range(8):
                v = j / 7
                w = wd * (math.sin(math.pi * min(1.0, .22 + .80 * v)) ** .75 * (1 - .15 * v) if v < 1 else .02)
                t = lerp(.01, ln, v)
                rad = .25 + .15 * t
                lift = (.012 if under else .024) + .020 * v + .012 * (1 - u * u) * math.sin(math.pi * v) + .018 * v ** 3
                row.append(skirt(a0 + u * w / rad, t, lift, False))
            rows.append(row)
        out, _ = k.shell(rows, .009)
        back = k.shell([[c[j] for j in (0, 2, 4, 6, 7)] for c in rows[::3]], .012)[1]
        tip = skirt(a0, ln)[1]
        paint = lambda co, tip=tip, d=.12 if under else 0: blend(MOSS_D, MOSS_L, .30 - d + .65 * smoothstep(-.12, tip, co[1]))
        add(out, PAINT, color=paint)
        add(back, MARK, color=flat(MOSS_D))
        add(vm.tube([p + Vector((p.x, 0, p.z)).normalized() * .003 for p in rows[3][1:]], .005, 3, [.0065, .0065, .006, .005, .004, .003, .002]), MARK, color=flat(MOSS_D))
    # Boots and trouser legs under the hem.
    for name in ("leg_l", "leg_r"):
        thigh, shin = b.leg(name, -.50, -.93)
        b.add(vm.loft([(-.30, .072, .078, 2.2), (-.50, .062, .066, 2.2), (-.74, .056, .060, 2.2)], 7, cap0=None, cap1=None), "trim", vm.split(thigh, shin, -.50, .13), at=name)
        k.boot(b, name, shin, -1.0, PAINT, sole=MARK, w=.86, length=.86, top=.24, segs=10)
        for p in b.pieces[-2:]:
            p["color"] = flat(LEATHER if p["role"] == PAINT else DARK)
        b.add(vm.band(-.865, -.840, .064, .074, 2.1, .010, 10), BRASS, shin, at=name)


def panel(phi0, top, end, half, lift, tip):
    """A strip of the scapular over the robe, cut to a point."""
    rows = []
    for i in range(9):
        u = lerp(-1, 1, i / 8)
        row = []
        for j in range(9):
            t = lerp(top, end + tip * (1 - abs(u)), j / 8)
            q = t ** .92
            row.append(skirt(phi0 + u * (half + .020 * t) / (.206 + .182 * q), t, lift + .012 * t + .006 * math.sin(u * 5 + 1) * t, False))
        rows.append(row)
    return rows


def scapular(b, torso, waist):
    for name, phi, end in (("_panel_f", 0.0, .76), ("_panel_b", math.pi, .72)):
        bone = b.bone(name)
        rows = panel(phi, .0, end, .100, .020, .09)
        out, _ = k.shell(rows, .010)
        back = k.shell([c[::4] for c in rows[::4]], .012)[1]
        low = skirt(phi, end)[1]
        b.add(out, PAINT, bone, at="robe", color=lambda co, low=low: blend(LINEN, LINEN_D, .75 * smoothstep(-.25, low - .05, co[1])))
        b.add(back, MARK, bone, at="robe", color=flat(LINEN_D))
        edge = rows[0][::2] + [r[-1] for r in rows[1:-1]] + rows[-1][::-2]
        b.add(k.sweep(edge, (0, 0, 1), k.ring_pts(.009, .009, 4)), BRASS, bone, at="robe")
        # A honeycomb of brass cells, three filled with honey.
        for n, (x, y) in enumerate(((0, 0), (1, 0), (-1, 0), (.5, .866), (-.5, .866), (.5, -.866), (-.5, -.866))):
            t = lerp(0, end, .80) + (-y * .044) / .95
            q = t ** .92
            a = phi + x * .0460 / (.206 + .182 * q)
            p = skirt(a, t, .020 + .012 * t + .008, False)
            m = k.place(p, Vector((math.sin(a), .16, math.cos(a))))
            b.add(cell(.0245, .012, .003), BRASS, bone, at="robe", local=m, flat=True)
            b.add(cell(.0165, .012, .002), MARK, bone, at="robe", local=m @ tr(0, 0, .004), flat=True, color=flat("6A4A1C" if n % 2 else "E9A92F"))
    # Its upper half over the chest.
    ys = [.60, .52, .44, .36, .28, .20, .13]
    half = [math.degrees(.096 / BODY.section(y)[0]) for y in ys]
    out, _ = BODY.sheet([-a for a in half], half, ys, .026, .012, 9)
    b.add(out, PAINT, waist, at="torso", color=flat(LINEN))
    for s in (-1, 1):
        b.add(vm.tube([BODY.around(s * a, y, .027)[0] for a, y in zip(half, ys)], .0085, 5), BRASS, waist, at="torso")


# ------------------------------------------------------------------ body

def mantle(phi, v, off=0.0):
    ys = (.716, .708, .690, .655, .600, .515)
    rx = (.108, .160, .222, .272, .298, .312)
    rz = (.106, .126, .152, .176, .192, .206)
    at = [i / 5 for i in range(6)]
    y, x, z = (float(np.interp(v, at, c)) for c in (ys, rx, rz))
    s, c = math.sin(phi), math.cos(phi)
    n = 2.3
    r = (abs(s) ** n + abs(c) ** n) ** (-1 / n)
    f = .010 * math.cos(phi * 8) * v + off
    cut = .050 * (1 - abs(math.sin(phi * 4)) ** .8) * smoothstep(.6, 1.0, v)
    return Vector((s * r * (x + f), y - (.058 * c + .022 * max(0, c) ** 2) * (1 - v * .7) - cut + .016, c * r * (z + f)))


def body(b, hips, torso):
    waist = vm.split(torso, hips, .10, .14)
    b.add(BODY.mesh(18, cap0=.2, cap1=.2), ROBE, waist, at="torso")
    # Brass plates over the ribs, either side of the scapular.
    for s in (-1, 1):
        for j, (y0, y1) in enumerate(((.53, .435), (.425, .335), (.325, .245))):
            a0, a1 = 24, 78 - 7 * j
            out, _ = BODY.sheet([s * a0] * 3, [s * a1, s * (a1 + 2), s * (a1 - 5)], [y0, (y0 + y1) / 2, y1], .013, .012, 5)
            b.add(out, BRASS_INK, waist, at="torso")
            p, n = BODY.around(s * (a1 - 9), (y0 + y1) / 2, .015)
            b.add(vm.ellipsoid(.008, .008, .006, 6, 4), MARK, waist, at="torso", local=k.place(p, n), color=flat("7C5A24"))
    scapular(b, torso, waist)

    # Mantle, open at the front under a comb clasp, its leaf-cut hem lit.
    cols = 41
    phis = [lerp(.07, 2 * math.pi - .07, i / (cols - 1)) for i in range(cols)]
    g = [[mantle(p, j / 6) for j in range(7)] for p in phis]
    out, _ = k.shell(g, .012)
    _, lining = k.shell([[c[j] for j in (0, 3, 6)] for c in g[::4]], .022)
    b.add(out, PAINT, torso, at="torso", color=lambda co: blend(MOSS_L, MOSS, smoothstep(.70, .48, co[1]) * 1.1))
    b.add(lining, MARK, torso, at="torso", color=flat("26301C"))
    b.add(k.sweep([mantle(p, 1.0, .005) for p in phis], (0, 1, 0), k.ring_pts(.0125, .0095, 4)), "team", torso, at="torso", ao=False)
    b.add(k.sweep([mantle(p, .90, .004) for p in phis], (0, 1, 0), k.ring_pts(.006, .005, 3)), BRASS, torso, at="torso")
    for i in range(8):
        a = math.pi / 4 * i + math.pi / 8
        b.add(vm.tube([mantle(a, v, .003) for v in (.42, .6, .78, .92)], .0045, 3, [.002, .0045, .0045, .003]), MARK, torso, at="torso", color=flat(MOSS_D))
    # A soft roll of cloth round the neck.
    roll = []
    for i in range(20):
        a = 2 * math.pi * i / 20
        p = mantle(a, .06)
        roll.append(p + Vector((0, .012 + .005 * math.sin(a * 5), 0)))
    b.add(k.sweep(roll, (0, 1, 0), [k.ring_pts(.030 + .004 * math.sin(i * 1.9), .030, 6) for i in range(20)], close=True), PAINT, torso, at="torso", color=flat(MOSS_D))
    c = tr(0, .575, .188) @ rot(x=-10)
    b.add(cell(.050, .024, .005), BRASS_INK, torso, at="torso", local=c, flat=True)
    b.add(cell(.030, .012, .003), HONEY, torso, at="torso", local=c @ tr(0, 0, .012), ao=False, flat=True)

    belt(b, hips, torso, waist)
    hive(b, torso)


def belt(b, hips, torso, waist):
    # The team sash, all the way round, and the rope belt under it.
    b.add(vm.band(.098, .150, .224, .176, 2.3, .022, 20), "team", waist, at="torso", ao=False)
    for y in (.092, .156):
        b.add(vm.band(y - .007, y + .007, .227, .179, 2.3, .026, 20), BRASS, waist, at="torso")
    n = 36
    ring, secs = [], []
    for i in range(n):
        x, z = vm.superellipse(.232, .184, 2.3, n)[i]
        ring.append((x, .062, z))
        a = i * .70
        secs.append([(.0175 * math.cos(a + q) * (1.25 if e % 2 else .72), .0175 * math.sin(a + q) * (1.25 if e % 2 else .72)) for e, q in enumerate([math.pi / 2 * m for m in range(4)])])
    b.add(k.sweep(ring, (0, 1, 0), secs, close=True), MARK, waist, at="torso", color=flat("C9AE74"))
    # Charms on their cords: a comb either side, and the rope's two ends.
    ch = b.bone("_charms")
    add = lambda bm, role, local=None, **kw: b.add(bm, role, ch, at="_charms", local=local, **kw)
    for s, ln in ((-1, .070), (1, .095)):
        x, z = .136 * s, .008
        add(vm.tube([(x, .008, z), (x, -ln * .6, z + .020), (x, -ln, z + .026)], .0055, 4), MARK, color=flat("C9AE74"))
        m = tr(x, -ln - .040, z + .034) @ rot(y=16 * s, x=-6)
        add(cell(.044, .020, .004), BRASS_INK, m, flat=True)
        add(cell(.030, .028, .004), HONEY, m, ao=False, flat=True)
    knot = tr(-.075, .010, .034)
    add(vm.ellipsoid(.030, .024, .022, 8, 6), MARK, knot, color=flat("C9AE74"))
    for dx, ln in ((-.012, .20), (.014, .25)):
        add(vm.tube([(-.075 + dx, 0, .040), (-.075 + dx * 1.8, -ln * .5, .058), (-.075 + dx * 2.2, -ln, .070)], .0095, 5), MARK, color=flat("C9AE74"))
        add(vm.cylinder(.020, .010, .045, 7), MARK, tr(-.075 + dx * 2.2, -ln - .040, .072), color=flat(LINEN))
    # Seed pouch on his left hip, trowel on his right.
    p, nr = BODY.around(98, .0, .060)
    m = k.place(p, nr)
    b.add(vm.rbox(.105, .105, .060, .30, 1), PAINT, hips, at="hips", local=m @ tr(0, -.01, 0), color=flat(LEATHER))
    b.add(k.block(.112, .050, .070, .008), PAINT, hips, at="hips", local=m @ tr(0, .034, .002), flat=True, color=flat("8A5C34"))
    b.add(vm.ellipsoid(.010, .010, .008, 6, 4), BRASS, hips, at="hips", local=m @ tr(0, .016, .038))
    for dx, a in ((-.022, 24), (.018, -18)):  # seedlings peeking out
        leaf = [(0, 0), (.016, .022), (.010, .046), (0, .058), (-.010, .046), (-.016, .022)]
        b.add(k.plate(leaf, .006, .0015), MARK, hips, at="hips", local=m @ tr(dx, .052, 0) @ rot(z=a), color=flat(LEAF), flat=True)
    p, nr = BODY.around(-100, .02, .050)
    m = k.place(p, nr) @ rot(z=8)
    b.add(vm.cylinder(.014, .017, .085, 8, .004), MARK, hips, at="hips", local=m @ tr(0, .0, .008), color=flat(WOOD))
    b.add(vm.torus(.016, .004, 8, 4), BRASS, hips, at="hips", local=m @ tr(0, .0, .008))
    blade = [(-.012, 0), (-.030, -.022), (-.028, -.075), (0, -.118), (.028, -.075), (.030, -.022), (.012, 0)]
    b.add(k.plate(blade, .010, .003), PAINT, hips, at="hips", local=m @ tr(0, -.008, .008), flat=True, color=flat("B9C2BE"))


def hive(b, torso):
    """A coiled straw hive on his back: where the swarm sleeps."""
    m = tr(0, .165, -.215)
    rings, coils = [], 6
    for i in range(coils):
        t = (i + .5) / coils
        r = math.sqrt(max(.03, 1 - max(0, t - .28) ** 2 / .56)) * (.90 + .10 * smoothstep(0, .28, t))
        for f, e in ((.02, .90), (.30, 1.0), (.70, 1.0)):
            y = .345 * (i + f) / coils
            rings.append((y, .150 * r * e, .122 * r * e, 2.1))
    groove = .345 / coils
    b.add(vm.loft(rings, 14, cap0=0, cap1=.35), PAINT, torso, at="torso", local=m,
          color=lambda co: blend(STRAW_D, STRAW, .15 + .85 * math.sin(math.pi * min(1, max(0, (co[1] % groove) / groove))) ** .7))
    # Door, sill, and two bands with a team light between them.
    d = m @ tr(0, .100, -.120)
    b.add(vm.cylinder(.034, .034, .014, 14, .003), BRASS_INK, torso, at="torso", local=d @ rot(x=-90) @ tr(0, -.004, 0))
    b.add(vm.cylinder(.023, .023, .005, 12), HONEY, torso, at="torso", local=d @ rot(x=-90) @ tr(0, .009, 0), ao=False)
    b.add(k.block(.080, .012, .040, .003), MARK, torso, at="torso", local=d @ tr(0, -.044, -.014), flat=True, color=flat(WOOD_D))
    b.add(vm.band(.178, .204, .160, .132, 2.1, .016, 18), "team", torso, at="torso", local=m, ao=False)
    for y in (.172, .210):
        b.add(vm.band(y - .006, y + .006, .161, .133, 2.1, .016, 18), BRASS, torso, at="torso", local=m)
    for s in (-1, 1):  # straps to the shoulders and the sash
        pts = [BODY.around(s * a, y, .010) for a, y in ((150, .22), (118, .30), (100, .42), (104, .56), (120, .66))]
        b.add(vm.ribbon([p for p, _ in pts], [n for _, n in pts], .036, .012), MARK, torso, at="torso", color=flat(LEATHER))


# ------------------------------------------------------------------ arms

def arm(b, name, hand, side):
    upper, fore = b.arm(name, -.32)
    hem = b.bone("_sleeve_l" if side > 0 else "_sleeve_r")
    elbow = vm.split(upper, fore, -.32, .12)
    b.add(vm.loft([(.05, .050, .055, 2), (.0, .072, .078, 2), (-.12, .072, .076, 2), (-.24, .066, .070, 2), (-.33, .064, .068, 2), (-.40, .070, .074, 2)], 9, cap0=.4, cap1=None), ROBE, elbow, at=name)

    def rule(co):
        t = smoothstep(-.42, -.58, co[1])
        up = 1 - smoothstep(-.26, -.38, co[1])
        return {q: w for q, w in ((upper, up), (fore, (1 - up) * (1 - t)), (hem, t)) if w > 0}
    # Bell sleeve: folds, and a hem that hangs longest at the back.
    cols = 22
    g = []
    for i in range(cols):
        a = 2 * math.pi * i / (cols - 1)
        col = []
        for j in range(6):
            t = j / 5
            drop = .5 - .5 * math.cos(a)  # 0 in front, 1 behind
            r = lerp(.072, .112, t ** 1.4) + .008 * math.cos(a * 6) * t
            col.append((math.sin(a) * r, lerp(-.30, -.545, t) - .085 * drop ** 1.5 * t ** 2, math.cos(a) * r - .034 * drop * t ** 1.5))
        g.append(col)
    out, _ = k.shell(g, .009)
    lining = k.shell([[c[j] for j in (0, 3, 5)] for c in g[::3]], .012)[1]
    b.add(out, PAINT, rule, at=name, color=flat(ROBE_L))
    b.add(lining, MARK, rule, at=name, color=flat("26301C"))
    cuff = [[Vector(c[j]) + Vector((c[j][0], 0, c[j][2])).normalized() * .004 for j in (4, 5)] for c in g]
    b.add(k.shell(cuff, .004)[0], MARK, rule, at=name, color=flat(LINEN))
    b.add(k.sweep([c[5] for c in g[:-1]], (0, 1, 0), k.ring_pts(.009, .009, 4), close=True), BRASS, rule, at=name)
    # Shoulder: three brass plates, like a beetle's back.
    for j, (r, y, tilt) in enumerate(((.118, -.022, 0), (.108, -.052, 7), (.098, -.082, 14))):
        m = tr(.006 * side, y, 0) @ rot(z=-tilt * side)
        b.add(vm.sphere_patch(r, -180, 180, 4, 88, 14, 3, ry=.085), BRASS_INK if j < 2 else PAINT, upper, at=name, local=m, **({"color": flat("7C5A24")} if j == 2 else {}))
    # Forearm wrap and glove.
    b.add(vm.loft([(-.38, .044, .046, 2), (-.50, .039, .041, 2), (-.60, .034, .036, 2)], 7, cap0=None, cap1=None), MARK, fore, at=name, color=flat(DARK))
    h = b.bone(hand)
    glove = "9C6A3C"
    if side > 0:
        b.add(vm.loft([(.062, .044, .046, 2), (.030, .036, .040, 2), (.0, .030, .036, 2)], 12, cap0=None, cap1=None), PAINT, h, at=hand, color=flat(LEATHER))
        b.add(k.open_hand(side, .8, 1.20), PAINT, h, at=hand, local=tr(0, .022, 0), color=flat(glove))
        b.add(cell(.020, .010, .003), BRASS, h, at=hand, local=tr(.030, -.040, 0) @ rot(y=90), flat=True)
    else:
        st = b.bone("_staff")
        b.add(vm.ellipsoid(.040, .044, .044, 10, 8), PAINT, h, at=hand, local=tr(0, .004, 0), color=flat(LEATHER))
        b.add(vm.moved(k.fist(side, .027), vm.scl(1.08, 1.08, 1.08)), PAINT, st, at="_staff", local=rot(x=-90), color=flat(glove))


# ------------------------------------------------------------------ staff and lantern

def leaf_at(p, d, n, s):
    """A small folded leaf from point p along d."""
    d, n = Vector(d).normalized(), Vector(n).normalized()
    w = d.cross(n).normalized()
    n = w.cross(d)
    bm = vm.bmesh.new()
    P = lambda x, y, z: Vector(p) + (w * x + d * y + n * z) * s
    pts = [P(0, 0, 0), P(.36, .35, .12), P(.28, .72, .10), P(0, 1.1, -.05), P(-.28, .72, .10), P(-.36, .35, .12), P(0, .5, 0)]
    top = [bm.verts.new(q) for q in pts]
    low = bm.verts.new(P(0, .5, -.10))
    for i in range(6):
        j = (i + 1) % 6
        bm.faces.new((top[i], top[j], top[6]))
        bm.faces.new((top[j], top[i], low))
    vm.bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    return bm


def staff(b):
    st = b.bone("_staff")
    add = lambda bm, role, local=None, **kw: b.add(bm, role, st, at="_staff", local=local, **kw)
    # One pale pole that bends into its own crook, with knots.
    ys = [-.56, -.42, -.36, -.30, -.12, .12, .28, .34, .40, .56, .70, .86, 1.02, 1.18, 1.27]
    pts = [(.004 * math.sin(y * 7), y, .004 * math.cos(y * 5)) for y in ys]
    rad = [.022, .023, .031, .023, .023, .023, .024, .032, .024, .024, .025, .025, .025, .024, .023]
    for i in range(1, 13):
        a = math.radians(lerp(180, -52, i / 12))
        pts.append((.072 + .078 * math.cos(a), 1.335 + .078 * math.sin(a), 0))
        rad.append(lerp(.023, .013, i / 12))
    add(vm.tube(pts, .024, 7, rad), PAINT, color=lambda co: blend(WOOD_D, WOOD, .75 + .25 * math.sin(co[1] * 70 + co[0] * 160)))
    add(vm.lathe([(.012, -.625), (.024, -.600), (.029, -.55), (.027, -.52)], 10, True, False), BRASS_INK)
    for y, r in ((-.115, .031), (.115, .031), (.655, .034), (1.245, .032)):
        add(vm.band(y - .012, y + .012, r, r, 2, .012, 10), BRASS_INK)
    for y in (-.075, .075):  # leather grip
        add(vm.torus(.0255, .006, 8, 3), MARK, tr(0, y, 0), color=flat(LEATHER))
    # The trellis: two rails bowing out, and a lattice between them.
    rails = {}
    for s in (-1, 1):
        rails[s] = lambda y, s=s: (s * .092 * math.sin(math.pi * (y - .62) / .66) ** .7 if .62 < y < 1.28 else 0, y, .0)
        add(vm.tube([rails[s](y) for y in (.64, .68, .74, .84, .95, 1.06, 1.16, 1.22, 1.26)], .0105, 5), PAINT, color=flat(WOOD))
    for i in range(4):
        y = .71 + .125 * i
        for s in (-1, 1):
            a, c = rails[-s](y), rails[s](y + .105)
            z = .017 * s
            add(vm.tube([(a[0], a[1], 0), ((a[0] + c[0]) / 2, (a[1] + c[1]) / 2, z * 1.6), (c[0], c[1], 0)], .0072, 4), MARK, color=flat(WOOD_D))
    # A vine that climbs it.
    vine = []
    for i in range(27):
        t = i / 26
        y = lerp(.20, 1.30, t)
        r = .034 + (.050 * math.sin(math.pi * min(1, max(0, (y - .62) / .66))))
        a = t * math.pi * 2 * 4.2 + .6
        vine.append((r * math.cos(a), y, r * .75 * math.sin(a)))
    add(vm.tube(vine, .0065, 4, [lerp(.0085, .004, i / 26) for i in range(27)]), MARK, color=flat(LEAF_D))
    for n, i in enumerate(range(1, 27, 2)):
        p = Vector(vine[i])
        o = Vector((p.x, 0, p.z)).normalized()
        d = o + Vector((0, .55 if n % 2 else -.35, 0))
        add(leaf_at(p, d, Vector((0, 1, 0)) - o * .2, .058 if n % 3 else .072), MARK, color=k.fade(LEAF_D, LEAF, p.y - .03, p.y + .03, 1))
    add(vm.torus(.011, .004, 8, 4), BRASS, tr(.140, 1.268, 0) @ rot(x=90))

    # The hive lantern: glowing coils in a brass cage.
    la = b.bone("_lantern")
    lamp = lambda bm, role, local=None, **kw: b.add(bm, role, la, at="_lantern", local=local, **kw)
    for i in range(3):
        lamp(vm.torus(.0105, .004, 6, 3), BRASS, tr(0, -.008 - .019 * i, 0) @ rot(y=90 * (i % 2)) @ rot(x=90) @ vm.scl(.75, 1, 1.15))
    lamp(vm.lathe([(.004, -.050), (.016, -.056), (.030, -.074), (.062, -.086), (.066, -.096), (.058, -.104)], 14, True, True), BRASS_INK)
    prof = []
    for i, r in enumerate((.052, .066, .069, .060, .042)):
        y = -.104 - .030 * i
        prof += [(r * .86, y), (r, y - .009), (r, y - .021)]
    lamp(vm.lathe(prof + [(.030, -.254)], 12), LAMP, ao=False)
    for i, r in enumerate((.061, .070, .066, .052)):
        lamp(vm.torus(r - .002, .005, 12, 3), BRASS, tr(0, -.134 - .030 * i, 0))
    for i in range(4):
        a = math.radians(90 * i + 45)
        lamp(vm.tube([(math.cos(a) * r, y, math.sin(a) * r) for r, y in ((.060, -.096), (.073, -.130), (.077, -.168), (.066, -.212), (.034, -.254))], .0055, 4), BRASS)
    lamp(vm.lathe([(.036, -.248), (.034, -.262), (.016, -.272), (.014, -.284), (.003, -.300)], 10, True, True), BRASS_INK)


# ------------------------------------------------------------------ the swarm

def wing(s, ln, w, sweep):
    o = [(0, -.008), (ln * .55, -w * .55), (ln, -w * .1), (ln * .82, w * .55), (ln * .3, w * .45), (0, .008)]
    bm = vm.bmesh.new()
    m = rot(y=-sweep * s) @ rot(x=-90)
    for z in (.0015, -.0015):
        f = bm.faces.new([bm.verts.new(m @ Vector((x * s, y, z))) for x, y in o])
        f.normal_update()
        if (m.to_3x3().inverted() @ f.normal).z * z < 0:
            f.normal_flip()
    return bm


def hoop(r, w, segs=8):
    """A dark band round a glowing body: a short open sleeve along +Z."""
    return vm.moved(vm.lathe([(r * .97, -w), (r * 1.03, 0), (r * .97, w)], segs, False, False), rot(x=90))


def drones(b):
    """Three shapes for each of the four drones; the script shows one. They
    get no outline (a hidden part's outline would leave a dot)."""
    shape = {}
    for i in range(4):
        glow = "var:_drone_mats[%d]" % i
        for f in range(3):
            path = "1/%d/%d" % (i, f)
            q = b.bone(path)
            add = lambda bm, role, local=None, c=None, **kw: b.add(bm, role, q, at=path, local=local, color=flat(c) if c else None, ao=False, **kw)
            Z = rot(x=90)  # lathes run along the flight line
            if f == 0:  # Bramble: a round bee, bristling
                add(vm.moved(vm.lathe([(.016, -.074), (.044, -.052), (.058, -.022), (.050, .012)], 8), Z), glow)
                for z, r in ((-.044, .053), (-.012, .0605)):
                    add(hoop(r + .003, .009), MARK, tr(0, 0, z), c="22301A")
                add(vm.ellipsoid(.042, .040, .034, 7, 4), MARK, tr(0, .004, .034), c="3E5A2C")
                add(vm.ellipsoid(.028, .026, .024, 6, 4), MARK, tr(0, -.002, .070), c="22301A")
                for a in range(4):
                    t = math.radians(90 * a + 45)
                    d = Vector((math.cos(t), math.sin(t), -.25)).normalized()
                    add(vm.tube([d * .040 + Vector((0, 0, -.022)), d * .092 + Vector((0, 0, -.034))], .01, 3, [.011, .001]), MARK, c="C9E07A")
                for s in (-1, 1):
                    add(wing(s, .115, .060, 14), MARK, tr(.018 * s, .040, .030) @ rot(z=24 * s), c="E4EFE0")
                    add(vm.ellipsoid(.009, .010, .009, 4, 3), glow, tr(.017 * s, .008, .086))
            elif f == 1:  # Hornet: long and thin, stinger first to be feared
                add(vm.moved(vm.lathe([(.004, -.150), (.020, -.122), (.034, -.090), (.036, -.060), (.022, -.030), (.010, -.014)], 7), Z), glow)
                for z, r in ((-.112, .0265), (-.082, .0365), (-.052, .035)):
                    add(hoop(r + .003, .0075, 7), MARK, tr(0, 0, z), c="2A2016")
                add(vm.tube([(0, 0, -.140), (0, -.010, -.185)], .008, 4, [.009, .001]), MARK, c="2A2016")
                add(vm.ellipsoid(.030, .032, .038, 6, 4), MARK, tr(0, .004, .014), c="8A5A1E")
                add(vm.ellipsoid(.027, .023, .022, 6, 4), MARK, tr(0, -.002, .064), c="2A2016")
                for s in (-1, 1):
                    add(wing(s, .140, .038, 34), MARK, tr(.014 * s, .032, .010) @ rot(z=18 * s), c="F2E9D2")
                    add(vm.ellipsoid(.0095, .011, .010, 4, 3), glow, tr(.018 * s, .005, .074))
                    add(vm.tube([(.008 * s, .014, .078), (.020 * s, .034, .104), (.030 * s, .032, .124)], .003, 3), MARK, c="2A2016")
            else:  # Carapace: a copper-backed beetle
                add(vm.moved(vm.ellipsoid(.068, .030, .078, 8, 4), tr(0, -.006, 0)), MARK, c="3A2A22")
                for s in (-1, 1):
                    shell = vm.sphere_patch(.072, 6 if s > 0 else 186, 174 if s > 0 else 354, 6, 86, 6, 3, ry=.056, rz=.084)
                    add(shell, MARK, tr(.002 * s, .002, -.012), c="B5643A")
                    add(vm.tube([(.026 * s, .052, .030), (.036 * s, .050, -.012), (.030 * s, .042, -.058)], .008, 4, [.004, .009, .004]), glow)
                    add(vm.ellipsoid(.010, .009, .009, 4, 3), glow, tr(.022 * s, .006, .088))
                    for z in (-.034, .036):
                        add(vm.tube([(.056 * s, -.010, z), (.100 * s, -.032, z * 1.35)], .005, 3), MARK, c="3A2A22")
                add(vm.ellipsoid(.036, .024, .024, 6, 4), MARK, tr(0, .000, .074), c="3A2A22")
                add(vm.tube([(0, .010, .088), (0, .030, .112), (0, .060, .118)], .008, 4, [.011, .008, .002]), MARK, c="E2A06A")
                add(vm.tube([(0, .055, .036), (0, .060, -.012), (0, .044, -.066)], .007, 4), glow)


def build(b: vm.Build):
    hips, torso = b.bone("hips"), b.bone("torso")
    robe(b)
    body(b, hips, torso)
    arm(b, "arm_l", "hand_l", 1)
    arm(b, "arm_r", "hand_r", -1)
    head(b)
    staff(b)
    drones(b)
