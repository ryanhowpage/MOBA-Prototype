"""Midnight Masquerade (Deep Space): Glass.

The guest nobody invited: a black and gold harlequin doublet, a pleated ruff, a
three-cornered hat with plumes, a gold half mask over the sealed visor and a
crimson cape. The glass knives are playing cards with a razor for a far edge,
and two more turn around the body. The hat, the mask and the cape hang on
`_hat`, `_mask` and `_cape`.
"""

import math

import bmesh
import vm
from skinkit import Skin
from vm import Vector, lerp, rot, smoothstep, tr
from voyagers import glass as gl
from voyagers import o6kit as k

BLACK, NIGHT = "1C1822", "2B2433"
GOLD, OLD, PALE = "E3B04B", "A8782C", "FFE3A0"
IVORY = "F2E9DA"
CRIMSON, WINE = "9C1F38", "5E1024"


def diamonds(s, node, weights, skin, a0, a1, y0, y1, cols, rows, colors, lift=.010, peak=.006, gap=.05):
    """A harlequin suit: diamonds over a body between two angles, `colors`
    taking turns row by row, each raised to a low point in the middle."""
    pen = s.on(node, weights)
    da, dy = (a1 - a0) / cols, (y1 - y0) / rows
    sheets = [bmesh.new() for _ in colors]
    for j in range(rows + 1):
        for i in range(cols + 1):
            if (i + j) % 2:
                continue
            a, y = a0 + i * da, y0 + j * dy
            corner = []
            for u, v in ((1, 0), (0, 1), (-1, 0), (0, -1)):
                b, w = a + u * da * (1 - gap), y + v * dy * (1 - gap)
                corner.append((min(max(b, a0), a1), min(max(w, y0), y1)))
            bm = sheets[(j // 2 + i // 2 if len(colors) > 2 else j) % len(colors)]
            rim = [bm.verts.new(skin.around(b, w, lift)[0]) for b, w in corner]
            foot = [bm.verts.new(skin.around(b, w, lift - .012)[0]) for b, w in corner]
            top = bm.verts.new(skin.around(min(max(a, a0), a1), min(max(y, y0), y1), lift + peak)[0])
            for m in range(4):
                n = (m + 1) % 4
                for f in ((rim[m], rim[n], top), (foot[m], foot[n], rim[n], rim[m])):
                    if len({tuple(round(c, 5) for c in v.co) for v in f}) >= 3:
                        bm.faces.new(f)
    mid = Vector((0, 0, 0))
    for bm, color in zip(sheets, colors):
        bm.normal_update()
        for f in bm.faces:
            c = f.calc_center_median()
            if f.normal.dot(Vector((c.x, 0, c.z)) - mid) < 0:
                f.normal_flip()
        pen.add(bm, color, flat=True)


def ruff(pen, at, r0, r1, amp, waves, color=IVORY, squash=1.0, thick=.006, turn=0.0):
    """A pleated collar lying in XZ around `at`: a figure eight run round it."""
    n, rows = waves * 5, 2
    grid = []
    for i in range(n + 1):
        a = 2 * math.pi * i / n
        col = []
        for j in range(rows + 1):
            t = j / rows
            r = lerp(r0, r1, t) * (1 + .03 * math.sin(a * waves * 2 + turn) * t)
            y = amp * math.sin(a * waves + turn) * (.25 + .75 * t)
            col.append((math.sin(a) * r, y, math.cos(a) * r * squash))
        grid.append(col)
    bm = bmesh.new()
    top = [[bm.verts.new(p) for p in c] for c in grid[:-1]]
    low = [[bm.verts.new((p[0], p[1] - thick, p[2])) for p in c] for c in grid[:-1]]
    for i in range(n):
        m = (i + 1) % n
        for j in range(rows):
            bm.faces.new((top[i][j], top[m][j], top[m][j + 1], top[i][j + 1]))
            bm.faces.new((low[i][j + 1], low[m][j + 1], low[m][j], low[i][j]))
        bm.faces.new((top[i][rows], top[m][rows], low[m][rows], low[i][rows]))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    hi, dark = k.srgb(color), k.srgb(color) * .66
    pen.add(bm, lambda co: tuple(dark + (hi - dark) * smoothstep(-amp, amp * .6, co[1])), at)


def clothes(s):
    torso, hips = s.b.bone("torso"), s.b.bone("hips")
    waist = vm.split(torso, hips, .16, .14)
    s.on("torso", waist).add(gl.BODY.mesh(16, cap0=.2), "hull")
    diamonds(s, "torso", waist, gl.BODY, -180, 180, .205, .650, 16, 8, [GOLD + "mn", "121018n"], .012)
    # Gold frogging down the middle and a crimson stone at the throat.
    t = s.on("torso", waist)
    for y in (.30, .37, .44, .51):
        p, n = gl.BODY.around(0, y, .020)
        t.add(vm.moved(vm.ellipsoid(.013, .013, .009, 8, 6), k.place(p, n)), PALE + "mn")
    t = s.on("torso")
    p, n = gl.BODY.around(0, .592, .026)
    f = k.place(p, n)
    t.add(k.shard(k.slate([(0, .044), (-.030, 0), (0, -.044), (.030, 0)], .012, -.010, (0, 0, .022), .7), .002), "C22A48", f, flat=True)
    t.add(vm.tube([(0, .056, 0), (-.041, 0, 0), (0, -.056, 0), (.041, 0, 0), (0, .056, 0)], .007, 5), GOLD + "mn", f)
    ruff(t, tr(0, .672, .002) @ rot(x=5), .078, .190, .026, 13, squash=.88)
    ruff(t, tr(0, .640, .002) @ rot(x=5), .078, .212, .022, 13, "E6DCCB", .86, turn=1.6)
    # Shoulders: slashed puffs, black over crimson, on gold rolls.
    for side, name in ((1, "arm_l"), (-1, "arm_r")):
        upper, _ = s.b.arm(name, -.29)
        a = s.on(name, upper)
        a.add(vm.moved(vm.ellipsoid(.092, .080, .098, 14, 8), tr(.006 * side, -.022, 0)), CRIMSON)
        for i in range(8):
            g = 2 * math.pi * i / 8
            pts, nn = [], []
            for j in range(5):
                q = math.radians(lerp(74, -62, j / 4))
                d = Vector((math.sin(g) * math.cos(q), math.sin(q), math.cos(g) * math.cos(q)))
                pts.append(Vector((d.x * .099 + .006 * side, d.y * .087 - .022, d.z * .105)))
                nn.append(d)
            a.add(vm.ribbon(pts, nn, .040, .008, [.018, .039, .048, .039, .020]), "121018n")
        a.add(vm.moved(vm.torus(.066, .013, 14, 5), tr(.002 * side, -.094, 0)), GOLD + "mn")
        us = k.Skin([(-.09, .055, .058), (-.20, .045, .048), (-.26, .043, .046)], 2.1)
        diamonds(s, name, upper, us, -180, 180, -.196, -.106, 8, 2, [GOLD + "mn", "121018n"], .008, .004)
    # Diamond tabs round the waist, a bell on every other one.
    h = s.on("hips")
    for i in range(11):
        a = 360 * i / 11 + 180 / 11
        p, n = gl.HIP.around(a, .085, .020)
        f = k.place(p, n) @ rot(x=-10)
        long = -.150 if i % 2 else -.118
        tab = [(-.050, .050), (-.052, -.030), (0, long), (.052, -.030), (.050, .050)]
        h.add(k.plate(tab, .010, .003), (GOLD + "m", "121018", CRIMSON)[i % 3], f, flat=True)
        if i % 2:
            h.add(vm.ellipsoid(.013, .014, .013, 8, 6), PALE + "mn", f @ tr(0, long - .008, 0))


def limbs(s):
    b = s.b
    for name, side, colors in (("leg_l", 1, [GOLD + "mn", "121018n"]), ("leg_r", -1, [IVORY + "n", CRIMSON + "n"])):
        thigh, shin = b.leg(name, -.47, -.90)
        diamonds(s, name, thigh, gl.THIGH, -180, 180, -.390, -.110, 10, 6, colors, .009, .004)
        # A garter under the knee, tied outside.
        g = s.on(name, shin)
        g.add(vm.band(-.560, -.538, .060, .066, 2.2, .010, 14), CRIMSON + "n")
        for q in (-1, 1):
            g.add(k.plate([(0, .006), (.034, .024 * q + .012), (.036, .024 * q - .014), (0, -.006)], .010, .003), CRIMSON + "n", tr(.066 * side, -.549, 0) @ rot(y=90 * side), flat=True)
    for name, side in (("arm_l", 1), ("arm_r", -1)):
        _, fore = b.arm(name, -.29)
        lean = .030 if side > 0 else 0
        fs = gl.vm_shift(k.Skin([(-.33, .046, .048), (-.36, .047, .049), (-.45, .042, .044), (-.54, .034, .036), (-.60, .032, .034)], 2.1), lean * .5)
        diamonds(s, name, fore, fs, -180, 180, -.535, -.345, 8, 4, ["121018n", GOLD + "mn"], .009, .004)
        ruff(s.on(name, fore), tr(0, -.560, lean) @ rot(x=180), .030, .080, .015, 7)


def hat(s):
    """Three brims turned up around a round crown, laced in gold."""
    h = s.on("_hat")
    set_ = tr(0, .008, -.004) @ rot(x=-5, z=-7)
    n, rows = 54, 5

    def at(i, t, lift=0.0):
        a = 2 * math.pi * i / n
        up = (.5 + .5 * math.cos(3 * a)) ** .8
        r = .148 + lerp(.190 * t, .070 * t + .014 * math.sin(math.pi * t), up)
        y = lerp(.012 * t * t, .165 * t ** 1.15, up)
        r += lift
        return Vector((math.sin(a) * r, y, math.cos(a) * r * 1.02))
    bm = bmesh.new()
    sheets = []
    for off in (0, .012):
        sheets.append([[bm.verts.new(at(i, j / rows, off if j else 0) - Vector((0, off * .6, 0))) for j in range(rows + 1)] for i in range(n)])
    for i in range(n):
        m = (i + 1) % n
        for j in range(rows):
            bm.faces.new((sheets[0][i][j], sheets[0][m][j], sheets[0][m][j + 1], sheets[0][i][j + 1]))
            bm.faces.new((sheets[1][i][j + 1], sheets[1][m][j + 1], sheets[1][m][j], sheets[1][i][j]))
        bm.faces.new((sheets[0][i][rows], sheets[0][m][rows], sheets[1][m][rows], sheets[1][i][rows]))
        bm.faces.new((sheets[1][i][0], sheets[1][m][0], sheets[0][m][0], sheets[0][i][0]))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    h.add(bm, k.fade("141018", "3A3046", 0, .17, 1), set_)
    h.add(vm.tube([at(i % n, 1.0, .006) for i in range(0, n + 1)], .0125, 5), GOLD + "m", set_)
    h.add(vm.tube([at(i % n, .74, .015) + Vector((0, -.004, 0)) for i in range(0, n + 1, 2)], .0048, 4), GOLD + "mn", set_)
    crown = [(.150, -.012), (.149, .040), (.142, .080), (.120, .112), (.080, .130), (.030, .137), (.002, .138)]
    h.add(vm.lathe(crown, 18, cap0=False), "221C2A", set_)
    h.add(vm.band(.004, .030, .150, .150, 2, .008, 24), CRIMSON + "n", set_)
    # A cockade on the front brim: gold rays round a crimson stone.
    p = at(0, .62, .016)
    face = set_ @ tr(*p) @ rot(x=-28)
    for i in range(8):
        h.add(k.shard([(-.010, .018, 0), (.010, .018, 0), (0, .050, 0), (0, .026, .010), (0, .026, -.006)], .001), GOLD + "mn", face @ rot(z=45 * i), flat=True)
    h.add(vm.moved(vm.ellipsoid(.021, .021, .014, 10, 6), tr(0, 0, .006)), "D02E50n", face)
    # Plumes from behind it, swept over the crown and back.
    for x, tall, back, w, lean, color, tip in ((.100, .230, -.330, .058, .10, IVORY, "FFFFFF"), (.078, .270, -.230, .050, .02, "B3243C", "E0566C"), (.122, .165, -.330, .040, .17, GOLD, PALE)):
        spine = [Vector((x, .055, .060)), Vector((x + lean * .3, tall * .85, .000)), Vector((x + lean * .8, tall * 1.05, back * .45)), Vector((x + lean * 1.2, tall * .80, back * .85)), Vector((x + lean * 1.5, tall * .40, back))]
        plume(h, set_, spine, w, color, tip)


def plume(pen, m, spine, width, color, tip):
    """An ostrich feather along a curve: a soft vane, notched along its edge."""
    from skinkit import curve
    pts = [Vector(p) for p in curve(spine, 4)]
    n = len(pts)
    top, low = [], []
    for i, p in enumerate(pts):
        t = i / (n - 1)
        d = (pts[min(i + 1, n - 1)] - pts[max(i - 1, 0)]).normalized()
        side = d.cross(Vector((0, 1, 0)) if abs(d.y) < .9 else Vector((0, 0, 1))).normalized()
        if side.x < 0:
            side = -side
        up = side.cross(d)
        up = up if up.y > 0 or up.z < 0 else -up
        w = width * math.sin(math.pi * min(1, .10 + .92 * t)) ** .55 * (1.0 if i % 2 else .74)
        top.append([p - side * w - up * w * .55, p - side * w * .55 + up * .004, p + up * .012, p + side * w * .55 + up * .004, p + side * w - up * w * .55])
        low.append([q - up * .010 for q in top[-1]])
    bm = bmesh.new()
    a = [[bm.verts.new(q) for q in row] for row in top]
    c = [[bm.verts.new(q) for q in row] for row in low]
    for i in range(n - 1):
        for j in range(4):
            bm.faces.new((a[i][j], a[i][j + 1], a[i + 1][j + 1], a[i + 1][j]))
            bm.faces.new((c[i + 1][j], c[i + 1][j + 1], c[i][j + 1], c[i][j]))
        for q in (0, 4):
            bm.faces.new((a[i][q], a[i + 1][q], c[i + 1][q], c[i][q]))
    for e in (0, n - 1):
        for j in range(4):
            bm.faces.new((a[e][j], a[e][j + 1], c[e][j + 1], c[e][j]))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    lo, hi, first, last = k.srgb(color) * .72, k.srgb(tip), pts[0], pts[-1]
    pen.add(bm, lambda co: tuple(lo + (hi - lo) * smoothstep(0, 1, (Vector(co) - first).length / (last - first).length)), m)
    pen.add(vm.tube([q + Vector((0, .010, 0)) for q in pts], .005, 4, [.007 * (1 - .8 * i / (n - 1)) for i in range(n)]), OLD + "mn", m)


def mask(s):
    """A gold half mask, a brow like two wings, one eye in a crimson diamond."""
    m = s.on("_mask", like="head")

    def front(x, y, lift=0.0):
        nose = .024 * math.exp(-(x / .020) ** 2) * smoothstep(.115, .030, y)
        return Vector((x, y, .180 - 6.6 * x * x - .55 * max(0, y - .06) + nose + lift))
    top = lambda x: .100 + .010 * math.cos(x * 60) * (abs(x) < .05) + .055 * smoothstep(.045, .125, abs(x)) - .010 * (abs(x) < .012)
    low = lambda x: -.030 * math.exp(-(x / .024) ** 2) - .004 + .030 * smoothstep(.05, .125, abs(x)) - .016 * math.exp(-((abs(x) - .072) / .026) ** 2)
    xs = [lerp(-.128, .128, i / 24) for i in range(25)]
    grid = [[front(x, lerp(low(x), top(x), j / 7)) for j in range(8)] for x in xs]
    out, lin = k.shell(grid, .012)
    m.add(out, GOLD + "m")
    m.add(lin, BLACK + "n")
    edge = [front(x, top(x), .002) for x in xs] + [front(x, low(x), .002) for x in reversed(xs)]
    m.add(vm.tube(edge + edge[:1], .0058, 5), PALE + "mn")
    for side in (-1, 1):
        eye = [(.024, .046), (.048, .064), (.078, .070), (.100, .076), (.084, .050), (.052, .038)]
        hole = [front(x * side, y, .004) for x, y in eye]
        bm = bmesh.new()
        mid = bm.verts.new(sum(hole, Vector()) / len(hole) + Vector((0, 0, .001)))
        rim = [bm.verts.new(q) for q in hole]
        for i in range(len(rim)):
            j = (i + 1) % len(rim)
            bm.faces.new((mid, rim[j], rim[i]) if side > 0 else (mid, rim[i], rim[j]))
        m.add(bm, "0C0A10n", flat=True)
        slit = [front(x * side, y, .007) for x, y in ((.034, .050), (.052, .055), (.072, .060), (.088, .066))]
        m.add(vm.tube(slit, .0065, 6, [.002, .0070, .0070, .002]), "FFD27Ag")
        m.add(vm.tube(hole + hole[:1], .0040, 4), OLD + "mn")
        # Scrolls over the brow and cheek.
        for path in (((.016, .078), (.040, .092), (.072, .098), (.100, .112), (.116, .136)), ((.030, .018), (.056, .010), (.084, .018), (.104, .036))):
            m.add(vm.tube([front(x * side, y, .003) for x, y in path], .0042, 4, [.002] + [.0045] * (len(path) - 2) + [.001]), PALE + "mn")
    # A stone between the brows and a crimson diamond over the left eye.
    f = tr(*front(0, .090, .003))
    m.add(k.shard(k.slate([(0, .020), (-.014, 0), (0, -.020), (.014, 0)], .006, -.004, (0, 0, .012), .7), .001), "D02E50n", f, flat=True)
    for y0, y1 in ((.082, .134), (.034, -.012)):
        a, tip = front(.064, y0, .0035), front(.064, y1, .0035)
        c, d = front(.050, y0, .0035), front(.078, y0, .0035)
        bm = bmesh.new()
        v = [bm.verts.new(q) for q in (c, a, d, tip)]
        for tri in ((v[0], v[1], v[3]), (v[1], v[2], v[3])):
            bm.faces.new(tri if y1 > y0 else tri[::-1])
        m.add(bm, CRIMSON + "n", flat=True)


def moves(b):
    torso, swing = b.bone("torso"), b.bone("_cape")
    here = b.mat("torso").inverted() @ b.mat("_cape")
    legs = (b.leg("leg_l", -.47, -.90)[0], b.leg("leg_r", -.47, -.90)[0])

    def rule(co):
        co = here @ co
        up = smoothstep(.30, .56, co[1])
        leg = (1 - up) * smoothstep(-.05, -.60, co[1]) * .40
        left = smoothstep(-.16, .16, co[0])
        return {torso: up, swing: 1 - up - leg, legs[0]: leg * left, legs[1]: leg * (1 - left)}
    return rule


def cape(s):
    c = s.on("_cape", moves(s.b), like="torso")
    cols, rows = 30, 9

    def at(u, t, off=0.0):
        x = u * lerp(.215, .500, t ** .8)
        fold = math.cos((u + 1) * .5 * math.pi * 9) * .030 * smoothstep(.05, .55, t)
        z = -.150 - .200 * t - .075 * t * t + (.120 - .02 * t) * u * u - fold
        return Vector((x, .648 - (1.330 - .10 * u * u) * t, z - off))
    grid = [[at(i / cols * 2 - 1, j / rows) for j in range(rows + 1)] for i in range(cols + 1)]
    out, lining = k.shell(grid, .012)
    a, d = k.srgb("B0243F"), k.srgb("5E1024")

    def cloth(co):
        u = math.cos(co[0] * 26)
        return tuple(a + (d - a) * min(1, max(0, .30 - .30 * u + .45 * smoothstep(.1, -.7, co[1]))))
    c.add(out, cloth)
    c.add(lining, k.fade("4A3518", "D6A548", -.70, .30, 1))
    for t, r in ((1.0, .011), (.955, .0045)):
        c.add(vm.tube([at(i / cols * 2 - 1, t, .004 if t < 1 else 0) for i in range(cols + 1)], r, 5), GOLD + "mn")
    for u in (-1, 1):
        c.add(vm.tube([at(u, j / rows) for j in range(rows + 1)], .008, 5), GOLD + "mn")
    # The team light, a band above the hem.
    bm, row = bmesh.new(), []
    for i in range(31):
        u = (i / 30 * 2 - 1) * .88
        p, q = at(u, .80, .005), at(u, .830, .005)
        back = Vector((0, 0, -.014))
        row.append([bm.verts.new(v) for v in (p, p + back, q + back, q)])
    for p, q in zip(row, row[1:]):
        for i in range(4):
            j = (i + 1) % 4
            bm.faces.new((p[i], p[j], q[j], q[i]))
    bm.faces.new(row[0])
    bm.faces.new(row[-1])
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    c.add(bm, "team")
    # A gold cord from clasp to clasp.
    t = s.on("torso")
    for side in (-1, 1):
        t.add(vm.moved(vm.ellipsoid(.030, .030, .018, 12, 6), tr(.158 * side, .640, .070) @ rot(y=38 * side, x=-20)), GOLD + "m")
    t.add(vm.tube([(.158 * u, .640 - .060 * (1 - u * u), .070 + .095 * (1 - u * u)) for u in (-1, -.7, -.35, 0, .35, .7, 1)], .007, 5), GOLD + "mn")


# ------------------------------------------------------------------ the cards

def suit_of(kind):
    """Its outline, about one unit tall."""
    if kind == "diamond":
        return [(0, .5), (-.36, 0), (0, -.5), (.36, 0)]
    if kind == "heart":
        half = [(0, -.5), (.24, -.22), (.44, .06), (.46, .28), (.34, .44), (.16, .44), (0, .26)]
    elif kind == "spade":
        half = [(0, -.22), (.10, -.5), (.12, -.5), (.06, -.18), (.20, -.26), (.40, -.18), (.44, .02), (.24, .24), (0, .5)]
        half = [(.13, -.5), (.05, -.20), (.22, -.27), (.42, -.18), (.43, .02), (.24, .24), (0, .5)]
    else:
        half = [(.13, -.5), (.05, -.16), (.20, -.26), (.40, -.18), (.43, .02), (.30, .15), (.17, .13), (.22, .30), (.14, .46), (0, .5)]
    other = [(-x, y) for x, y in reversed(half) if x > 0]
    return half + other


def card(pen, m, w, l, kind, edge="FFE7B0g"):
    """A card along -Y from the origin, its far end a razor."""
    r = .012
    out = [(-w / 2, 0), (w / 2, 0), (w / 2, -l + r * 1.5), (w / 2 - r, -l), (-w / 2 + r, -l), (-w / 2, -l + r * 1.5)][::-1]
    pen.add(k.plate(out, .0062, .0012), IVORY, m, flat=True)
    red = kind in ("heart", "diamond")
    paint = ("B3243C" if red else "1A1620") + "n"
    for z, big in ((1, True), (-1, False)):
        f = m @ tr(0, -l * .5, .0036 * z) @ rot(y=0 if z > 0 else 180)
        if big:
            pen.add(vm.moved(k.plate([(x * w * .56, y * w * .62) for x, y in suit_of(kind)], .0022, 0), f), paint, flat=True)
            for q in (0, 180):
                pen.add(vm.moved(k.plate([(x * w * .17, y * w * .19) for x, y in suit_of(kind)], .0022, 0), f @ rot(z=q) @ tr(-w * .35, l * .37, 0)), paint, flat=True)
        else:
            # The back: a gold diamond on black.
            pen.add(vm.moved(k.plate([(-w * .41, -l * .43), (w * .41, -l * .43), (w * .41, l * .43), (-w * .41, l * .43)], .0020, 0), f), "1A1620n", flat=True)
            pen.add(vm.moved(k.plate([(0, -l * .36), (w * .34, 0), (0, l * .36), (-w * .34, 0)], .0040, 0), f), GOLD + "mn", flat=True)
    blade = [(-w * .52, -l + .016, 0), (w * .52, -l + .016, 0), (w * .46, -l - .012, 0), (-w * .46, -l - .012, 0)]
    pen.add(k.shard([(x, y, z * t) for (x, y, _), t in zip(blade, (1, 1, .1, .1)) for z in (-.0052, .0052)], 0), edge, m, flat=True)


def cards(s):
    for i, kind in enumerate(("spade", "heart", "club", "diamond")):
        card(s.on("_blades[%d]" % i), tr(.002, -.078, -.0025 - .0070 * i), .124, .262, kind)
    for i, kind in enumerate(("heart", "spade")):
        card(s.on("_hover[%d]" % i), tr(.55, 0, 0) @ rot(x=90) @ tr(0, .130, 0), .158, .262, kind)


def tassel(s):
    """A gold cord and tassel at the hip."""
    t = s.on("_tether")
    t.add(vm.tube([(0, .012, 0), (.018, -.020, .006), (.020, -.060, .008)], .006, 5), GOLD + "mn")
    t.add(vm.lathe([(.004, -.048), (.018, -.058), (.020, -.074), (.014, -.084), (.021, -.100), (.030, -.180), (.026, -.186)], 12), CRIMSON, tr(.020, 0, .008))
    t.add(vm.torus(.017, .006, 12, 5), GOLD + "mn", tr(.020, -.085, .008))


def build(b):
    s = Skin(b, __file__)
    ink, gold, ivory = (tuple(k.srgb(c)) for c in (BLACK, GOLD, IVORY))

    def change(p):
        # What was lit from inside or grown is gone; the visor is masked.
        if p["role"] in ("tint", "core"):
            return False
    s.body(drop=["panes", "grow", "shoulders", "tether", "drape", "pack", "hovering", "add_knife", "@_blades[0]", "@_blades[1]", "@_blades[2]", "@_blades[3]", "@_hover[0]", "@_hover[1]",
                 1, 31, 32, 33, 34, 35, 40, 41, 42, 43, 44, 45, 51, 52, 53, 54, 55, 56, 105, 110, 111, 116, 125, 130, 131, 136, 160, 181], change=change)
    clothes(s)
    limbs(s)
    hat(s)
    mask(s)
    cape(s)
    cards(s)
    tassel(s)
