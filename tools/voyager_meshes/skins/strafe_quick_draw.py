"""Quick Draw (Deep Space): Strafe.

A gunslinger off the Dust Line. A wide leather hat over the sealed racing
helmet, a red bandana across its jaw, a striped poncho whose sides ride up with
her arms, fringed chaps, spurs, and two long silver revolvers: walnut grips on
the Right gun, ivory on the Left. The cylinders are what drops out and slams
home on Hot Mags, and their flutes glow while the shots run hot.
"""

import math

import bmesh
import vm
from skinkit import Skin, curve, rgb, turned
from vm import Vector, lerp, rot, smoothstep, tr
from voyagers import o6kit as k
from voyagers import strafe as pilot

HIDE = "6B4128"
HIDE_D = "472A1B"
HIDE_L = "8E5A36"
RUST = "B4522A"
CREAM = "EAD9B4"
TEAL = "2F7F83"
DUSK = "3B2320"
RED = "B92A34"
RED_D = "8C1D29"
SILVER = "DCE1E8m"
STEEL = "8D96A3m"
BRASS = "D9A441m"


def oval(a, rx, rz):
    a = math.radians(a)
    return rx * math.sin(a), rz * math.cos(a)


def star(points, big, small, depth, bevel=.002):
    pts = []
    for i in range(points * 2):
        a, r = math.pi * i / points + math.pi / 2, small if i % 2 else big
        pts.append((r * math.cos(a), r * math.sin(a)))
    return vm.slab(pts, depth, bevel, 1)


def closed(rows):
    """A skin over rings of points, each closed on itself."""
    bm = bmesh.new()
    loops = [[bm.verts.new(p) for p in row] for row in rows]
    n = len(loops[0])
    for a, b in zip(loops, loops[1:]):
        for i in range(n):
            bm.faces.new((a[i], a[(i + 1) % n], b[(i + 1) % n], b[i]))
    return bm


# ------------------------------------------------------------------ the head

def hat(s):
    pen = s.on("_hat", like="head")
    up = tr(0, .016, 0)
    n = 32
    step = 360 / n

    def brim(a, t, y=0.0):
        """t 0 at the crown, 1 at the edge: rolled up at the sides, dipped at the front."""
        x, z = oval(a, lerp(.150, .335, t), lerp(.170, .345, t))
        side = abs(math.sin(math.radians(a))) ** 2.4
        front = max(0, math.cos(math.radians(a))) ** 3
        return Vector((x * (1 - .13 * side * t * t), .118 + y + (.150 * side - .012 * front + .004) * t ** 2.0, z - .012))
    rings = [[brim(i * step, t, .010) for i in range(n)] for t in (0, .25, .5, .75, .94)]
    rings += [[brim(i * step, 1.0) for i in range(n)]]
    rings += [[brim(i * step, t, -.010) for i in range(n)] for t in (.94, .75, .5, .25, 0)]
    bm = closed(rings)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    pen.add(bm, HIDE, up)
    edge = [brim(i * step, 1.0) for i in range(n + 1)]
    pen.add(vm.tube(edge, .0085, 5), HIDE_L, up)

    def crown(a, t):
        """Up the side and over the top, creased front to back and pinched."""
        r = lerp(1.0, .80, smoothstep(0, .62, t)) if t <= .62 else lerp(.80, 0, (t - .62) / .38)
        x, z = oval(a, .158 * r, .180 * r)
        pinch = 1 - .22 * smoothstep(.25, .62, t) * smoothstep(.02, .14, z)
        x *= pinch
        top = .236 * smoothstep(0, .66, t) if t < .66 else .236
        crease = .070 * math.exp(-(x / .040) ** 2) * smoothstep(.55, .85, t)
        return Vector((x, .118 + top - crease + .018 * smoothstep(-.05, -.16, z) * t, z - .012))
    rows = [[crown(i * step, t) for i in range(n)] for t in (0, .14, .30, .46, .58, .66, .76, .87, .97)]
    bm = closed(rows)
    ring = [v for v in bm.verts if v.is_boundary and v.co.y > .2]
    bmesh.ops.contextual_create(bm, geom=ring)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    pen.add(bm, HIDE, up)
    # The band: team light between two rows of silver, a feather, and a star.
    band = lambda y0, y1, out: closed([[Vector((x * o, y, z * o - .012)) for x, z in (oval(i * step, .160, .182) for i in range(n))] for y, o in ((y0, out - .05), (y0, out), (y1, out - .012), (y1, out - .06))])
    for y0, y1, out, col in ((.124, .172, 1.030, DUSK), (.140, .156, 1.050, "team")):
        bm = band(y0, y1, out)
        bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
        pen.add(bm, col, up)
    for i in range(12):
        a = i * 30
        if i:
            x, z = oval(a, .165, .188)
            for y in (.128, .168):
                pen.add(vm.ellipsoid(.0075, .0075, .005, 5, 3), SILVER, up @ k.place(Vector((x, y, z - .012)), Vector((x, 0, z))))
    pen.add(star(5, .040, .017, .014), SILVER, up @ tr(0, .148, .184), flat=True)
    quill = [(-.004, 0), (.010, 0), (.026, .070), (.024, .150), (.006, .215), (-.014, .150), (-.018, .070)]
    for turn, long, col in ((-34, 1.0, CREAM), (-52, .78, RUST)):
        pen.add(vm.slab([(x, y * long) for x, y in quill], .008, .002, 1), col, up @ tr(.166, .130, -.030) @ rot(y=78) @ rot(z=-turn), flat=True)


def bandana(s):
    pen = s.on("head")
    wrap = k.Skin([(-.035, .143, .152), (-.075, .143, .166), (-.115, .134, .172), (-.165, .122, .160), (-.215, .116, .158), (-.330, .100, .170)], 2.2)
    rows = []
    for i in range(23):
        a = lerp(-128, 128, i / 22)
        c = max(0, 1 - abs(a) / 62)
        low = lerp(-.150, -.315, c ** .9)
        ys = [-.052 - .012 * math.cos(math.radians(a)), -.080, lerp(-.080, low, .45), lerp(-.080, low, .75), low]
        rows.append([wrap.around(a, y, .006 + .010 * math.sin(i * 1.9 + j * 1.3) * (j / 4))[0] for j, y in enumerate(ys)])
    out, back = k.shell(rows, .010)
    pen.add(vm.merge(out, back), RED)
    for a, y in ((-34, -.105), (-12, -.105), (12, -.105), (34, -.105), (-22, -.155), (0, -.155), (22, -.155), (-10, -.205), (10, -.205), (0, -.250)):
        p, d = wrap.around(a, y, .019)
        pen.add(k.plate([(-.0085, 0), (0, -.011), (.0085, 0), (0, .011)], .008, 0), CREAM + "n", k.place(p, d), flat=True)
    band = [wrap.around(a, -.075, .008)[0] for a in range(110, 251, 14)]
    pen.add(k.sweep(band, (0, 1, 0), k.chamfered(.050, .016, .004)), RED_D, flat=True)
    tails = s.on("_tails", like="head")
    tails.add(vm.ellipsoid(.030, .026, .022, 8, 6), RED, tr(.010, -.072, -.176))
    for x, turn, long in ((-.035, -16, .260), (.040, 13, .215)):
        strip = [[Vector((u * lerp(.018, .042, t), -long * t, -.030 * t - .022 * math.sin(t * 5 + x * 40))) for t in (0, .2, .45, .7, .88, 1.0 - .10 * (1 - abs(u)))] for u in (-1, 0, 1)]
        tails.add(vm.merge(*k.shell(strip, .008)), RED, tr(.010 + x * .3, -.078, -.182) @ rot(z=turn))


# ------------------------------------------------------------------ the poncho

STRIPES = ((0, .30, RUST), (.30, .34, DUSK), (.34, .40, CREAM), (.40, .44, DUSK), (.44, .60, RUST), (.60, .64, CREAM), (.64, .74, TEAL), (.74, .78, CREAM), (.78, .92, RUST), (.92, 1.0, DUSK))


def poncho(s, b):
    hung, arms = b.bone("_poncho"), (b.bone("arm_l"), b.bone("arm_r"))

    def ride(co):
        """The sides lie on her shoulders and go where the arms go."""
        t = .82 * smoothstep(.135, .235, abs(co.x))
        return {hung: 1 - t, arms[0 if co.x > 0 else 1]: t}
    pen = s.on("_poncho", ride, like="torso")
    n = 44

    def at(i, t, off=0.0):
        a = math.tau * i / n
        sx, cz = math.sin(a), math.cos(a)
        # From the neck out over the shoulder, then down; a corner front and back.
        over = math.sin(min(1, t / .55) * math.pi / 2)
        x = sx * lerp(.098, .310, over) * lerp(1.0, 1.02, t)
        front = abs(cz) ** 1.25
        z = cz * (lerp(.098, .186, over) + .045 * t)
        fall = lerp(.120, .560, front)
        y = .728 - .020 * over - (fall * max(0, t - .22 * (1 - front)) ** lerp(1.25, 1.0, front)) - .018 * abs(sx) * over
        fold = .013 * math.sin(a * 11) * smoothstep(.35, 1, t)
        d = 1 + (fold + off) / .2
        return Vector((x * d, y, z * d))
    ts, cols = [], []
    for t0, t1, col in STRIPES:
        parts = max(1, round((t1 - t0) / .11))
        for j in range(parts):
            ts.append((lerp(t0, t1, j / parts), lerp(t0, t1, (j + 1) / parts)))
            cols.append(col)
    for col in (RUST, DUSK, CREAM, TEAL):
        bm = bmesh.new()
        for (t0, t1), c in zip(ts, cols):
            if c != col:
                continue
            up, low = ([bm.verts.new(at(i, t)) for i in range(n)] for t in (t0, t1))
            for i in range(n):
                bm.faces.new((up[i], low[i], low[(i + 1) % n], up[(i + 1) % n]))
        bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=1e-5)
        bm.normal_update()
        pen.add(bm, col)
    # Lining.
    bm = bmesh.new()
    grid = [[bm.verts.new(at(i, t, -.010)) for i in range(n)] for t in (0, .2, .4, .6, .8, 1)]
    for up, low in zip(grid, grid[1:]):
        for i in range(n):
            bm.faces.new((up[i], up[(i + 1) % n], low[(i + 1) % n], low[i]))
    bm.normal_update()
    pen.add(bm, "7A3A22n")
    # Little steps of a second color along the wide stripe.
    for i in range(0, n, 2):
        q = [at(i + u, t, .004) for u, t in ((0, .46), (1, .52), (0, .58), (-1, .52))]
        bm = bmesh.new()
        bm.faces.new([bm.verts.new(p) for p in q][::-1])
        pen.add(bm, CREAM + "n", flat=True)
    # The team's thread along the hem, and the fringe under it.
    pen.add(vm.tube([at(i, .955, .008) for i in range(n + 1)], .0085, 5), "team")
    for i in range(n * 2):
        p, q = at(i / 2, .99), at(i / 2 + .28, .99)
        d = Vector((p.x, 0, p.z)).normalized()
        pen.add(k.shard([p + d * .004, p - d * .006, q + d * .004, q - d * .006, (p + q) / 2 + d * .010 + Vector((0, -.052, 0))], 0), (CREAM, RUST)[i % 2] + "n", flat=True)


# ------------------------------------------------------------------ belts and legs

def belts(s):
    pen = s.on("torso")
    pen.add(vm.slab([(-.050, -.036), (.050, -.036), (.058, 0), (.050, .036), (-.050, .036), (-.058, 0)], .020, .006, 1), SILVER, tr(0, .198, .134), flat=True)
    pen.add(star(5, .030, .012, .014), BRASS, tr(0, .198, .146), flat=True)
    # A cartridge belt slung over one hip.
    pts = []
    for i in range(25):
        a = i * 15
        p, d = pilot.BODY.around(a, .110 - .045 * math.sin(math.radians(a)), .022)
        pts.append(p)
        if 0 < i < 24:
            pen.add(vm.cylinder(.0085, .0065, .046, 6), BRASS, k.place(p + d * .012, d) @ tr(0, -.022, 0))
    pen.add(k.sweep(pts, (0, 1, 0), k.chamfered(.038, .014, .004)), HIDE_D, flat=True)


def legs(s):
    chap = k.Skin([(-.04, .080, .092), (-.22, .076, .084), (-.40, .068, .076), (-.60, .068, .078), (-.72, .076, .090)], 2.2)
    for name, side in (("leg_l", 1), ("leg_r", -1)):
        pen = s.on(name)
        ys = [-.050, -.16, -.28, -.40, -.52, -.655]
        fro, aft = [18, 14, 20, 26, 20, 8], [168, 172, 166, 160, 168, 178]
        lo = fro if side > 0 else [-a for a in aft]
        hi = aft if side > 0 else [-a for a in fro]
        out, back = chap.sheet(lo, hi, ys, .014, .012, 9)
        pen.add(vm.merge(out, back), HIDE)
        # Fringe down the seam, and silver conchos beside it.
        for i in range(17):
            y = -.075 - i * .034
            p, d = chap.around(100 * side, y, .012)
            pen.add(k.shard([p + Vector((0, .013, .006)), p + Vector((0, -.013, .006)), p + Vector((0, 0, -.007)), p + d * .062 + Vector((0, -.040, -.012))], 0), (HIDE_L, CREAM)[i % 2] + "n", flat=True)
        for y in (-.12, -.30, -.52):
            p, d = chap.around(64 * side, y, .014)
            pen.add(turned([(0, .010), (.012, .006), (.017, 0), (0, 0)], 7), SILVER, k.place(p, d) @ rot(x=90))
        # The holster on the thigh.
        hold = tr(.108 * side, -.150, .006) @ rot(x=-6)
        pen.add(k.sweep([(0, y, 0) for y in (.070, .050, -.060, -.150, -.165)], (1, 0, 0), [k.chamfered(w, d, .012) for w, d in ((.052, .100), (.050, .094), (.046, .074), (.038, .048), (.028, .036))]), HIDE_D, hold, flat=True)
        pen.add(k.sweep([(0, y, 0) for y in (.040, .014)], (1, 0, 0), k.chamfered(.060, .104, .014)), HIDE_L, hold, flat=True)
        pen.add(star(5, .024, .010, .010), SILVER, hold @ tr(.028 * side, -.030, 0) @ rot(y=90), flat=True)
        # Boot shaft trim, and the spur.
        pen.add(vm.band(-.708, -.690, .069, .083, 2.2, .010, 16), HIDE_L)
        pen.add(vm.tube([(.056, -.812, .020), (.052, -.810, -.050), (0, -.806, -.092), (-.052, -.810, -.050), (-.056, -.812, .020)], .0085, 5), SILVER)
        pen.add(vm.tube([(0, -.806, -.088), (0, -.798, -.130)], .008, 5), SILVER)
        pen.add(star(8, .046, .020, .010), BRASS, tr(0, -.796, -.150) @ rot(y=90), flat=True)


# ------------------------------------------------------------------ the revolvers

def revolver(s, b, side):
    """Built like the default guns: Y up, Z toward the muzzle, grip at the origin."""
    c = "l" if side > 0 else "r"
    m = rot(x=90)
    prof = m @ rot(y=-90)
    pen = s.on("_gun_" + c)
    add = lambda bm, col, local=tr(), **kw: pen.add(bm, col, m @ local, **kw)
    out = lambda pts, depth, col, x=0.0, w=.004: pen.add(k.plate(pts, depth, w), col, prof @ tr(0, 0, x), flat=True)
    wood = "EFE6D0" if side > 0 else "7B4124"
    # The plow-handle grip with its butt cap.
    out([(.014, .046), (-.018, .050), (-.030, .026), (-.030, -.006), (-.046, -.052), (-.064, -.086), (-.040, -.102), (-.006, -.096), (.004, -.056), (.014, -.010), (.030, .010)], .040, wood, 0, .009)
    out([(-.066, -.082), (-.042, -.112), (-.002, -.104), (-.004, -.090), (-.040, -.098), (-.058, -.076)], .044, SILVER)
    # The frame: a window round the cylinder.
    out([(-.022, .044), (.018, .006), (.046, .008), (.046, .030), (.040, .096), (.018, .108), (-.010, .092)], .046, SILVER)
    out([(.036, .092), (.184, .092), (.184, .112), (.030, .112)], .034, SILVER, 0, .004)
    out([(.036, .004), (.190, .010), (.190, .030), (.036, .026)], .038, SILVER, 0, .004)
    out([(.162, .014), (.196, .016), (.196, .104), (.162, .108)], .044, SILVER)
    # Hammer, trigger and guard.
    out([(-.006, .088), (-.022, .124), (-.044, .136), (-.040, .122), (-.026, .108), (-.022, .084)], .016, STEEL, 0, .003)
    add(k.sweep(curve([Vector(p) for p in ((0, .008, .010), (0, -.028, .018), (0, -.040, .046), (0, -.024, .074), (0, .010, .078))], 2), (1, 0, 0), k.chamfered(.014, .008, .002)), SILVER, flat=True)
    add(k.sweep([(0, .008, .040), (0, -.012, .044), (0, -.022, .054)], (1, 0, 0), k.chamfered(.008, .009, .002)), BRASS, flat=True)
    # The long barrel, its rib, front sight and ejector rod.
    z = tr(0, .076, .188) @ rot(x=90)
    add(vm.lathe([(.026, 0), (.026, .020), (.0215, .026), (.0195, .200), (.0235, .206), (.0235, .232), (.013, .234), (.012, .200)], 12, True, False), SILVER, z)
    add(vm.cylinder(.0125, .0125, .004, 8), "14110F", z @ tr(0, .222, 0), ao=False)
    add(k.block(.010, .010, .200, .002), STEEL, tr(0, .098, .296), flat=True)
    out([(.386, .096), (.414, .096), (.408, .124), (.398, .124)], .008, BRASS, 0, .002)
    add(vm.cylinder(.0095, .0095, .130, 7, .003), STEEL, tr(0, .044, .190) @ rot(x=90))
    add(vm.ellipsoid(.013, .013, .008, 7, 4), BRASS, tr(0, .044, .324))
    for e in (-1, 1):
        # A lit inlay along the barrel; an engraved scroll and screws on the frame.
        add(k.block(.006, .007, .150, .002), "var:_stripe_mat", tr(.0205 * e, .076, .300), flat=True, ao=False)
        add(vm.ellipsoid(.008, .008, .004, 6, 3), BRASS, tr(.024 * e, .030, .020) @ rot(y=90))
        add(vm.ellipsoid(.013, .013, .005, 7, 3), BRASS, tr(.021 * e, -.020, -.026) @ rot(y=90))
    # The cylinder is what falls out and slams home.
    mag = s.on("_mag_" + c, like="_gun_" + c)
    drum = m @ tr(0, .060, .048) @ rot(x=90)
    mag.add(turned([(.012, -.004), (.036, -.004), (.043, .004), (.043, .100), (.037, .112), (.012, .112)], 18), STEEL, drum)
    for i in range(6):
        spin = drum @ rot(y=i * 60 + 30)
        mag.add(k.block(.017, .074, .010, .003), "var:_heat_mat", spin @ tr(0, .066, .040), flat=True, ao=False)
        mag.add(vm.cylinder(.0095, .0095, .006, 6), BRASS, drum @ rot(y=i * 60) @ tr(0, -.007, .026))


def build(b):
    s = Skin(b, __file__)
    # Off: the bomber jacket's trimmings and mags, pouches, straps and rigs, the
    # orange bandana and the helmet's fin, and both submachine guns.
    off = list(range(2, 10)) + list(range(11, 39)) + list(range(41, 53)) + [68, 69, 70, 74, 75, 76, 77, 78, 79, 80, 81, 82] + list(range(83, 93))
    off += [96, 98, 99, 100, 102, 105] + list(range(106, 158)) + [160, 161, 162] + list(range(166, 184)) + [187, 189, 190, 191, 193, 196]
    off += list(range(197, 239)) + [244, 246, 247, 248] + list(range(249, 274)) + list(range(279, 284))
    shirt, hide, dark = rgb("CDB98F"), rgb(HIDE), rgb(HIDE_D)

    def change(p):
        i = p["i"]
        if i in (10, 94, 185):
            p["color"] = lambda co: shirt
        elif i in (72, 164):
            p["color"] = lambda co: dark
        elif i in (73, 165):
            p["color"] = lambda co: hide
    s.body(drop=off, change=change)
    hat(s)
    bandana(s)
    poncho(s, b)
    belts(s)
    legs(s)
    for side in (-1, 1):
        revolver(s, b, side)
