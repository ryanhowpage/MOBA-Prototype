"""Jackal Of The Dead (Deep Space): Sable.

The one who weighs the heart: a black jackal mask with gold-lined ears, worn
over the sealed helmet, a striped headcloth, a broad collar of gold, turquoise
and lapis beads, a winged scarab on the chest and a pleated linen panel down
the front. The mask with its headcloth hangs on `_mask`, the panel on `_apron`.
"""

import math

import bmesh
import numpy as np
import vm
from skinkit import Skin
from vm import Vector, lerp, rot, smoothstep, tr
from voyagers import o6kit as k
from voyagers import sable as sb

JET, SOOT, SHEEN = "15161D", "0B0C11", "343A52"
GOLD, OLD, PALE = "D8A63A", "9A6E22", "FFDf8C".upper()
TEAL, LAPIS, RUST = "24ADA6", "2F66B4", "C46A32"
LINEN, FLAX = "F2E9DA", "C9BB9E"


# ------------------------------------------------------------------ the mask

CENTER = Vector((0, .040, -.010))


def jackal(p):
    """A long-muzzled head with a flat brow and cheeks, over a helmet."""
    q = k.mirror(p)
    d = k.ell(q, (0, .050, -.020), (.128, .130, .142))
    d = k.su(d, k.ell(q, (.062, .000, .040), (.066, .072, .080)), .050)  # cheeks
    d = k.su(d, k.cap(q, (.034, .098, .070), (.082, .092, .030), .030, .026), .030)  # brow
    d = k.su(d, k.cap(q, (0, .030, .090), (0, -.022, .300), .066, .034), .055)  # muzzle
    d = k.su(d, k.cap(q, (.012, -.026, .100), (.006, -.052, .262), .040, .021), .022)  # jaw
    d = k.su(d, k.cap(q, (.016, -.012, .292), (0, -.010, .318), .021, .019), .016)  # nose pad
    d = k.ss(d, k.ell(q, (.086, .052, .118), (.026, .017, .030)), .018)  # eye sockets
    return k.ss(d, k.cap(q, (.036, -.034, .150), (.024, -.036, .330), .0045, .0045), .008)  # the line of the mouth


def on(yaw, pitch, lift=0.0):
    p, d = k.on_field(jackal, CENTER, yaw, pitch, lift, .5)
    return p


def near(x, y, z, lift=0.0):
    """The mask's surface in the direction of a point."""
    d = Vector((x, y, z)) - CENTER
    yaw, pitch = math.degrees(math.atan2(d.x, d.z)), math.degrees(math.asin(d.y / d.length))
    return on(yaw, pitch, lift)


def mask(s):
    m = s.on("_mask", like="head")
    yaws = [-66, -54, -43, -34, -27, -21, -16, -12, -8.5, -5.5, -2.8, 0, 2.8, 5.5, 8.5, 12, 16, 21, 27, 34, 43, 54, 66, 84, 106, 132, 160, 200, 228, 254, 276]
    pitch = [-74, -56, -42, -33, -27, -22.5, -19, -16, -13, -10, -7, -3.5, 0, 4, 9, 15, 23, 33, 46, 62, 80]
    head = k.sculpt(jackal, CENTER, yaws, pitch, .5)
    jet, soot, sheen = k.srgb(JET), k.srgb(SOOT), k.srgb(SHEEN)

    def fur(co):
        c = soot + (jet - soot) * smoothstep(-.10, .08, co[1])
        return tuple(c + (sheen - c) * .85 * smoothstep(.055, .150, co[1] + .22 * max(0, co[2])) * smoothstep(.09, .0, abs(co[0])))
    m.add(head, fur)
    # A gold pad for a nose, and gold laid along the muzzle's ridge.
    m.add(vm.moved(vm.ellipsoid(.024, .018, .017, 12, 8), tr(0, .001, .334)), GOLD + "m")
    ridge = [near(0, y, z, .003) for y, z in ((.022, .315), (.036, .260), (.056, .200), (.080, .150))]
    m.add(vm.tube(ridge, .008, 6, [.004, .007, .009, .003]), GOLD + "mn")
    for side in (-1, 1):
        # The eye: a lit almond, lined in gold and drawn out as in the paintings.
        c = Vector((.080 * side, .060, .110))
        eye = [(.048, .046, .142), (.064, .068, .136), (.088, .074, .114), (.112, .060, .086), (.092, .044, .110), (.068, .038, .132)]
        rim = [near(x * side, y, z, .006) for x, y, z in eye]
        bm = bmesh.new()
        mid = bm.verts.new(sum(rim, Vector()) / 6 + (c - CENTER).normalized() * .004)
        v = [bm.verts.new(q) for q in rim]
        for i in range(6):
            j = (i + 1) % 6
            bm.faces.new((mid, v[j], v[i]) if side > 0 else (mid, v[i], v[j]))
        m.add(bm, "var:_eye")
        m.add(vm.tube(rim + rim[:1], .0055, 5), GOLD + "mn")
        for path in (((.106, .056, .088), (.128, .054, .040), (.134, .044, .000)), ((.080, .044, .118), (.090, .012, .108), (.104, -.016, .076), (.118, -.012, .050)), ((.046, .086, .128), (.074, .100, .104), (.112, .090, .060), (.132, .074, .010))):
            m.add(vm.tube([near(x * side, y, z, .003) for x, y, z in path], .006, 5, [.006] * (len(path) - 1) + [.0015]), GOLD + "mn")
        # Two fangs over the lip.
        f = near(.026 * side, -.030, .285, .000)
        m.add(vm.tube([f, f + Vector((.002 * side, -.022, .004)), f + Vector((-.001 * side, -.036, 0))], .006, 5, [.0065, .0045, .0008]), LINEN + "n")
        ear(m, side)


def ear(m, side):
    """Tall and cupped, gold inside, a ring through the edge."""
    place = tr(.066 * side, .128, -.030) @ rot(z=-10 * side) @ rot(y=16 * side) @ rot(x=-3)
    rows, cols = 9, 8
    wide = lambda t: .062 * (1 - t) ** .62 * (1 + 1.15 * t * (1 - t))
    grid = []
    for i in range(cols + 1):
        u = i / cols * 2 - 1
        col = []
        for j in range(rows + 1):
            t = j / rows
            w = max(wide(t), .0015)
            col.append(Vector((u * w + .012 * side * math.sin(math.pi * t), .345 * t - .012 * (1 - u * u), -.040 * (1 - u * u) * (1 - t) ** .5 - .020 * t * t)))
        grid.append(col)
    out, lin = k.shell(grid, .010)
    ink = lambda co: tuple(k.srgb(JET) + (k.srgb(SHEEN) - k.srgb(JET)) * smoothstep(.10, .36, co[1]))
    both = vm.merge(out, lin)
    bmesh.ops.remove_doubles(both, verts=both.verts, dist=1e-5)
    bmesh.ops.recalc_face_normals(both, faces=both.faces)
    m.add(both, ink, place)
    # The gold lining stands just off the cup, toward the face.
    inner = []
    for i in range(5):
        u = (i / 4 * 2 - 1) * .70
        inner.append([Vector((u * max(wide(t), .0015) + .012 * side * math.sin(math.pi * t), .345 * t, -.040 * (1 - u * u) * (1 - t) ** .5 - .020 * t * t + .017)) for t in (.06, .2, .38, .56, .72, .86)])
    a, b = k.shell(inner, .003)
    leaf = vm.merge(a, b)
    bmesh.ops.remove_doubles(leaf, verts=leaf.verts, dist=1e-5)
    bmesh.ops.recalc_face_normals(leaf, faces=leaf.faces)
    m.add(leaf, GOLD + "mn", place)
    m.add(vm.torus(.015, .0042, 12, 5), PALE + "mn", place @ tr(.058 * side, .100, -.004) @ rot(x=90))


def nemes(s):
    """The striped headcloth: a gold brow band, the cloth down behind and two
    lappets in front of the shoulders."""
    m = s.on("_mask", like="head")
    band = []
    for i in range(27):
        a = math.radians(lerp(-150, 150, i / 26))
        q = near(math.sin(a) * .13, .118 + .020 * math.cos(a), math.cos(a) * .13 - .015, .008)
        band.append(q)
    m.add(vm.tube(band, .012, 6), GOLD + "m")
    # The cobra at the brow.
    top = near(0, .138, .115, .012)
    rise = [top + Vector(v) for v in ((0, -.010, 0), (0, .020, .018), (0, .048, .020), (0, .062, .034))]
    m.add(vm.tube(rise, .010, 7, [.010, .016, .013, .003]), GOLD + "m")
    m.add(vm.moved(vm.ellipsoid(.006, .010, .005, 6, 5), tr(*(rise[1] + Vector((0, .004, .016))))), TEAL + "n")
    # Cloth: rows round the back of the head, flaring to the shoulders.
    cols, rows = 22, 12

    def at(u, t):
        a = math.radians(180 + 98 * u)
        back = (1 - u * u)
        r = lerp(.150, .190 + .035 * abs(u) ** 2, smoothstep(.10, .85, t)) + .004 * math.cos(u * 40)
        y = lerp(.150 + .030 * back, -.185 - .010 * back, t)
        pinch = 1 - .10 * smoothstep(.5, 1, t)
        return Vector((math.sin(a) * r * (.95 + .05 * t), y, -.012 + math.cos(a) * r * pinch * .92))
    grid = [[at(i / cols * 2 - 1, j / rows) for j in range(rows + 1)] for i in range(cols + 1)]
    out, lin = k.shell(grid, .012)
    striped(m, out, grid)
    m.add(lin, LAPIS + "n")
    for side in (-1, 1):
        lap = []
        for i in range(6):
            u = i / 5 * 2 - 1
            col = []
            for j in range(10):
                t = j / 9
                w = lerp(.034, .048, t) * (1 - .35 * smoothstep(.85, 1, t))
                # From beside the jaw down onto the collar.
                col.append(Vector(((.142 + .012 * math.sin(math.pi * t)) * side + u * w * .80 * side, lerp(.075, -.262, t), .008 + .105 * smoothstep(.0, .75, t) - .030 * smoothstep(.75, 1, t) - u * .036 + .008 * (1 - u * u))))
            lap.append(col)
        a, b = k.shell(lap, .012)
        both = vm.merge(a, b)
        bmesh.ops.remove_doubles(both, verts=both.verts, dist=1e-5)
        bmesh.ops.recalc_face_normals(both, faces=both.faces)
        striped(m, both, lap)
        end = [lap[i][9] for i in range(6)]
        m.add(vm.tube(end, .009, 6), GOLD + "mn")


def striped(pen, bm, grid):
    """Adds a sheet with every other row of its grid in gold, cut clean."""
    from mathutils.kdtree import KDTree
    rows = len(grid[0]) - 1
    tree = KDTree(len(grid) * rows)
    for i, col in enumerate(grid):
        for j in range(rows):
            tree.insert((Vector(col[j]) + Vector(col[j + 1])) / 2, i * rows + j)
    tree.balance()
    bm.faces.index_update()
    gold = {f.index for f in bm.faces if tree.find(f.calc_center_median())[1] % rows % 2 == 0}
    for color, mine in ((GOLD, True), (TEAL, False)):
        part = bm.copy()
        bmesh.ops.delete(part, geom=[f for f in part.faces if (f.index in gold) != mine], context="FACES")
        pen.add(part, color)


# ------------------------------------------------------------------ the collar

def collar_pt(deg, t, lift=0.0):
    """The broad collar: close at the neck, lying out over the shoulders."""
    a = math.radians(deg)
    side = abs(math.sin(a))
    rx = float(np.interp(t, [0, .35, .7, 1], [.100, .170, .238, .292]))
    rz = float(np.interp(t, [0, .35, .7, 1], [.094, .128, .158, .176]))
    y = .712 - .020 * t - (.150 - .078 * side) * t ** 1.45 - .008 * math.cos(a)
    return Vector((math.sin(a) * (rx + lift * .8), y + lift, math.cos(a) * (rz + lift * .8)))


def collar(s):
    arms = {1: s.b.arm("arm_l", -.29)[0], -1: s.b.arm("arm_r", -.29)[0]}
    torso = s.b.bone("torso")

    def rule(co):
        w = smoothstep(.17, .26, abs(co[0])) * .35
        return {torso: 1 - w, arms[1 if co[0] > 0 else -1]: w} if w > 0 else {torso: 1.0}
    t = s.on("torso", rule)
    n = 32
    edges = [0, .13, .17, .34, .38, .56, .60, .78, .84, .93, 1.0]
    paints = [GOLD, OLD, TEAL, GOLD, RUST, GOLD, LAPIS, GOLD, "team", GOLD]
    lifts = [.010, .004, .007, .010, .007, .010, .007, .010, .009, .012]
    for j, (paint, up) in enumerate(zip(paints, lifts)):
        t0, t1 = edges[j], edges[j + 1]
        bm = bmesh.new()
        rows = []
        for i in range(n):
            a = 360 * i / n
            rows.append([bm.verts.new(q) for q in (collar_pt(a, t0, -.006), collar_pt(a, t0, up), collar_pt(a, t1, up), collar_pt(a, t1, -.006))])
        for i in range(n):
            m = (i + 1) % n
            for q in range(3):
                bm.faces.new((rows[i][q], rows[m][q], rows[m][q + 1], rows[i][q + 1]))
        bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
        up_ = sum(f.normal.y for f in bm.faces)
        if up_ < 0:
            bmesh.ops.reverse_faces(bm, faces=bm.faces)
        t.add(bm, paint if paint == "team" else paint + "n", flat=paint != "team")
    under = [[collar_pt(360 * i / n, q, -.006) for q in (1.0, .5, 0)] for i in range(0, n + 1, 2)]
    a, _ = k.shell(under, .006)
    t.add(a, GOLD)
    # A row of drops along the edge.
    drops = {TEAL: [], RUST: []}
    for i in range(26):
        a = 360 * (i + .5) / 26
        p, q = collar_pt(a, 1.0, .004), collar_pt(a, 1.16, .004)
        d = (q - p).normalized()
        m = k.place(p + d * .016, Vector((math.sin(math.radians(a)), .7, math.cos(math.radians(a)))))
        drops[TEAL if i % 2 else RUST].append(vm.moved(vm.ellipsoid(.0145, .024, .010, 5, 4), m))
    for color, parts in drops.items():
        t.add(vm.merge(*parts), color + "n")


def scarab(s):
    """A winged scarab holding up the sun."""
    t = s.on("torso")
    p, n = sb.BODY.around(0, .415, .026)
    f = k.place(p, n)
    t.add(vm.moved(vm.ellipsoid(.030, .040, .020, 12, 8), f), TEAL + "m")
    t.add(vm.moved(vm.ellipsoid(.021, .015, .014, 10, 6), f @ tr(0, .042, .002)), LAPIS)
    for path in (((0, .032, .020), (0, 0, .025), (0, -.036, .017)), ((-.026, .024, .014), (0, .028, .022), (.026, .024, .014))):
        t.add(vm.tube([f @ Vector(q) for q in path], .0035, 4), GOLD + "mn")
    t.add(vm.moved(vm.cylinder(.027, .027, .014, 18, .003), f @ tr(0, .086, -.004) @ rot(x=90)), "FFE9A8g")
    t.add(vm.torus(.029, .006, 18, 5), GOLD + "mn", f @ tr(0, .086, .002) @ rot(x=90))
    for side in (-1, 1):
        # Three tiers of feathers, following the ribs.
        for j, (color, r0, r1) in enumerate(((GOLD + "m", .000, .030), (TEAL, .026, .060), (LAPIS, .056, .092))):
            for i in range(5):
                u0, u1 = i / 5, (i + .86) / 5
                q = []
                for u, r in ((u0, r0), (u1, r0), (u1, r1 * (1 - .25 * u1)), (u0, r1 * (1 - .25 * u0))):
                    ang = (12 + 52 * u) * side
                    y = .440 + .038 * u - r
                    q.append(sb.BODY.around(ang, y, .024 + .004 * (2 - j))[0])
                bm = bmesh.new()
                v = [bm.verts.new(c) for c in q]
                w = [bm.verts.new(c - Vector((0, 0, .012))) for c in q]
                bm.faces.new(v)
                for a in range(4):
                    b = (a + 1) % 4
                    bm.faces.new((v[a], v[b], w[b], w[a]))
                bm.faces.new(w[::-1])
                bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
                t.add(bm, color + "n", flat=True)


def apron(s):
    """Pleated linen down the front under a gold tongue with signs on it."""
    a = s.on("_apron", like="hips")
    cols, rows = 18, 6

    def at(u, t, off=0.0):
        w = lerp(.112, .170, t)
        point = (1 - abs(u)) * .070
        pleat = (.5 - abs((u * 9) % 1 - .5)) * .020
        return Vector((u * w, .062 - (.500 + point) * t, .146 + .030 * t - .040 * u * u + pleat + off))
    grid = [[at(i / cols * 2 - 1, j / rows) for j in range(rows + 1)] for i in range(cols + 1)]
    out, lin = k.shell(grid, .010)
    hi, lo = k.srgb(LINEN), k.srgb(FLAX)
    a.add(out, lambda co: tuple(lo + (hi - lo) * smoothstep(-.55, -.10, co[1])))
    a.add(lin, FLAX + "n")
    a.add(vm.tube([at(i / cols * 2 - 1, 1.0) for i in range(cols + 1)], .008, 5), GOLD + "mn")
    tongue = [(-.044, .060), (.044, .060), (.054, -.400), (0, -.455), (-.054, -.400)][::-1]
    m = tr(0, 0, .172) @ rot(x=-3.4)
    a.add(k.plate(tongue, .012, .003), GOLD + "m", m, flat=True)
    for i, (sign, color) in enumerate((("eye", LAPIS), ("bird", RUST), ("ankh", TEAL), ("water", LAPIS), ("scale", TEAL))):
        a.add(glyph(sign, .030), color + "n", m @ tr(0, .012 - .088 * i, .008), flat=True)
    # Two long tabs beside it, turquoise edged in gold.
    for side in (-1, 1):
        tab = [(-.022, .056), (.022, .056), (.026, -.330), (0, -.360), (-.026, -.330)][::-1]
        f = tr(.120 * side, 0, .138) @ rot(y=26 * side) @ rot(x=-4, z=3 * side)
        a.add(k.plate(tab, .010, .003), GOLD + "m", f, flat=True)
        a.add(k.plate([(x * .62, y * .94 - .006) for x, y in tab], .014, .002), TEAL + "n", f, flat=True)


def glyph(name, r):
    """A small sign, about 2r tall, made of flat strokes."""
    parts = []
    bar = lambda x0, y0, x1, y1, w=.20: parts.append(vm.tube([(x0 * r, y0 * r, 0), (x1 * r, y1 * r, 0)], w * r, 4))
    if name == "ankh":
        parts.append(vm.moved(vm.torus(.34 * r, .13 * r, 10, 4), tr(0, .52 * r, 0) @ rot(x=90)))
        bar(0, .2, 0, -1)
        bar(-.6, .08, .6, .08)
    elif name == "eye":
        for sgn in (1, -1):
            parts.append(vm.tube([(-1 * r, 0, 0), (0, .42 * r * sgn, 0), (1 * r, 0, 0)], .13 * r, 4))
        parts.append(vm.ellipsoid(.22 * r, .22 * r, .14 * r, 8, 4))
        bar(.1, -.4, -.1, -.95, .13)
    elif name == "bird":
        parts.append(vm.moved(vm.ellipsoid(.62 * r, .32 * r, .16 * r, 8, 4), rot(z=-24)))
        parts.append(vm.moved(vm.ellipsoid(.24 * r, .24 * r, .15 * r, 8, 4), tr(-.55 * r, .50 * r, 0)))
        bar(0, -.3, 0, -.95, .11)
        bar(-.3, -.95, .25, -.95, .11)
    elif name == "water":
        for y in (.45, 0, -.45):
            parts.append(vm.tube([((i / 6 * 2 - 1) * r, (y + (.16 if i % 2 else -.16)) * r, 0) for i in range(7)], .11 * r, 4))
    else:
        bar(0, .8, 0, -.9, .13)
        bar(-.8, .55, .8, .55, .13)
        for x in (-.75, .75):
            bar(x, .5, x, -.1, .06)
            parts.append(vm.moved(vm.ellipsoid(.30 * r, .11 * r, .14 * r, 8, 4), tr(x * r, -.15 * r, 0)))
    return vm.merge(*parts)


def lights(s):
    """Her team's light: round the belt and across the cloak."""
    h = s.on("torso", s.b.bone("hips"))
    h.add(vm.band(.046, .076, .189, .143, 2.4, .026, 22), "team")
    for y in (.038, .084):
        h.add(vm.band(y - .007, y + .007, .192, .146, 2.4, .012, 22), GOLD + "n")
    t = s.on("_cloak", like="torso")
    bm, row = bmesh.new(), []
    for i in range(21):
        u = lerp(.04, .96, i / 20)
        p, q = sb.cloak_pt(u, .235, .010), sb.cloak_pt(u, .185, .010)
        back = Vector((0, 0, .012))
        row.append([bm.verts.new(v) for v in (p, p + back, q + back, q)])
    for p, q in zip(row, row[1:]):
        for i in range(4):
            j = (i + 1) % 4
            bm.faces.new((p[i], p[j], q[j], q[i]))
    bm.faces.new(row[0])
    bm.faces.new(row[-1])
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    t.add(bm, "team")


def trinkets(s):
    """Three ankhs, lit like the charms they replace, and a jar for a lantern."""
    c = s.on("_charms")
    for i in range(3):
        x = (i - 1) * .046
        c.add(glyph("ankh", .021), "var:_charm_mat", tr(x, .052, .078), flat=True)
    j = s.on("_lantern")
    m = tr(-.030, -.100, -.030)
    j.add(vm.tube([(0, .010, 0), (-.020, -.020, -.020), (-.030, -.040, -.030)], .006, 5), GOLD + "mn")
    j.add(vm.lathe([(.022, -.062), (.028, -.060), (.044, .000), (.040, .024), (.030, .032)], 12), LINEN, m)
    j.add(vm.band(-.010, .004, .046, .046, 2, .006, 12), TEAL + "n", m)
    j.add(vm.moved(vm.ellipsoid(.024, .022, .025, 10, 6), m @ tr(0, .044, 0)), JET)
    for side in (-1, 1):
        j.add(k.shard([(.004 * side, .058, 0), (.022 * side, .058, 0), (.014 * side, .094, 0), (.013 * side, .060, -.008)], 0), JET, m, flat=True)


def limbs(s):
    b = s.b
    for name, side in (("arm_l", 1), ("arm_r", -1)):
        upper, _ = b.arm(name, -.29)
        a = s.on(name, upper)
        # Bare black shoulder under a gold armlet with a turquoise inlay.
        a.add(vm.moved(vm.ellipsoid(.074, .072, .080, 14, 9), tr(0, -.016, 0)), JET)
        a.add(vm.band(-.150, -.076, .068, .072, 2.1, .014, 18), GOLD + "m")
        a.add(vm.band(-.126, -.100, .073, .077, 2.1, .012, 18), TEAL + "n")
        for i in range(6):
            p, n = k.Skin([(-.10, .076, .080), (-.13, .076, .080)], 2.1).around(60 * i + 30, -.113, .002)
            a.add(vm.moved(vm.ellipsoid(.010, .010, .005, 6, 4), k.place(p, n)), RUST + "n")


def build(b):
    s = Skin(b, __file__)
    black, gold, linen, teal = (tuple(k.srgb(c)) for c in ("23242E", GOLD, LINEN, TEAL))
    shade = lambda c, lo, hi: (lambda co: tuple(np.array(c) * lerp(.62, 1.0, smoothstep(lo, hi, co[1]))))

    def change(p):
        i = p["i"]
        fn = p["by"]
        if "body" in fn or "leg" in fn or "arm" in fn:
            if i in (4, 5, 6):  # the jerkin
                p["color"] = shade(black, .05, .5)
            elif i == 19:  # the wrap
                p["color"] = shade(linen, .08, .22)
            elif i in (33, 52):  # around the thighs
                p["color"] = shade(linen, -.42, -.24)
            elif i in (36, 63, 82, 91, 42, 69, 40, 67):
                p["color"] = shade(black, -.9, -.3)
            elif i in (37, 64, 83, 92):
                p["color"] = lambda co: gold
                p["role"] = "rgb:FFFFFF+metal+ink"
            elif i in (47, 74):  # the coat's skirts: turquoise pleats
                p["color"] = lambda co: tuple(np.array(teal) * (.70 + .30 * math.cos(math.atan2(co[0], co[2]) * 22)))
            elif i in (7, 16, 17, 18, 50, 77, 45, 46, 72, 73, 79, 80, 81, 88, 89, 90):
                p["color"] = lambda co: gold
    s.body(drop=["head", "mantle", "wing", "hangings", 1, 2, 3, 20, 21, 23, 24, 25, 26, 55, 56, 57, 58, 59, 60, 61, 62, 8, 9, 10, 11, 12, 13, 14, 15, 28, 29, 34, 35, 45, 46, 53, 54, 72, 73, 84, 85, 102] + list(range(93, 102)), change=change)
    mask(s)
    nemes(s)
    collar(s)
    scarab(s)
    apron(s)
    lights(s)
    trinkets(s)
    limbs(s)
