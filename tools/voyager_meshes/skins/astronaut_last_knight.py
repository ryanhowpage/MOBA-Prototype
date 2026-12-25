"""The Last Knight From Home (Deep Space): Astronaut.

Full plate over the old suit: a flat-topped helm whose cross slit shows the
gold visor, a horsehair plume, a ridged breastplate, layered shoulders, a star
tabard, a cape cut to hang over the life-support pack, a curved star shield and
a longsword. The sword hand and the shield are pivots of their own
(entities/models/skins/astronaut_last_knight.gd).
"""

import math

import bmesh
import vm
from skinkit import Skin, rgb
from vm import Vector, lerp, rot, smoothstep, tr
from voyagers import astronaut as suit
from voyagers import o6kit as k

STEEL = "C3CCD8m"
DARK = "8D98A8m"
GOLD = "E2B244m"
RED = "9A2434"
DEEP = "6E1826"
LEATHER = "4A2A22"
SLOT = "14161Cn"


def star(points, outer, inner, high, deep=.004):
    """A cut heraldic star facing +Z, each ray with a ridge."""
    bm = bmesh.new()
    rim = []
    for i in range(points * 2):
        r, a = (outer, inner)[i % 2], math.pi / 2 + math.pi * i / points
        rim.append((r * math.cos(a), r * math.sin(a)))
    low = [bm.verts.new((x, y, -deep)) for x, y in rim]
    edge = [bm.verts.new((x, y, 0)) for x, y in rim]
    tip, back = bm.verts.new((0, 0, high)), bm.verts.new((0, 0, -deep))
    for i in range(points * 2):
        j = (i + 1) % (points * 2)
        bm.faces.new((edge[i], edge[j], tip))
        bm.faces.new((low[i], low[j], edge[j], edge[i]))
        bm.faces.new((low[j], low[i], back))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    return bm


def sheet(rows, thick, color, trim=None):
    """A cloth or plate from rows of points, and its paint: `trim(i, j)` says
    which points of the grid are gold."""
    out, back = k.shell(rows, thick)
    if trim is None:
        return vm.merge(out, back), color
    gold = [Vector(p) for i, r in enumerate(rows) for j, p in enumerate(r) if trim(i, j)]
    near = lambda co: any((co - g).length < thick * 1.4 for g in gold)
    c, t = rgb(color), rgb("E2B244")
    return vm.merge(out, back), lambda co: t if near(co) else c


# ------------------------------------------------------------------ helm

HELM = [(-.215, .172, .196), (-.160, .218, .238), (-.100, .240, .256), (-.050, .247, .262), (.004, .250, .264), (.050, .250, .263), (.112, .247, .259), (.165, .232, .243)]


def helm_at(yaw, y, lift=0.0):
    i = max(n for n in range(len(HELM) - 1) if y >= HELM[n][0] - 1e-6)
    a, c = HELM[i], HELM[i + 1]
    t = (y - a[0]) / (c[0] - a[0])
    rx, rz, r = lerp(a[1], c[1], t) + lift, lerp(a[2], c[2], t) + lift, math.radians(yaw)
    keel = .034 * max(0.0, 1 - abs(yaw) / 42) * smoothstep(.165, .02, y) * smoothstep(-.32, -.12, y)
    return Vector((rx * math.sin(r), y, (rz + keel) * math.cos(r)))


def helm(s, b):
    pen = s.on("head")
    half = [5, 14, 24, 34, 43, 62, 84, 108, 132, 156]
    yaws = [-a for a in reversed(half)] + half + [180]
    ys = [r[0] for r in HELM]
    # Steel with a cross cut out of it: level from -43 to 43, upright in the middle.
    def cut(a, c, j):
        mid = abs(a + c) / 2 if c > a else 180
        return (j == 4 and mid < 43) or (1 <= j <= 5 and mid < 4)
    bm = bmesh.new()
    grid = [[[bm.verts.new(helm_at(a, y, -d)) for y in ys] for a in yaws] for d in (0, .020)]
    n = len(yaws)
    solid = lambda i, j: 0 <= j < len(ys) - 1 and not cut(yaws[i % n], yaws[(i + 1) % n], j)
    for i in range(n):
        q = (i + 1) % n
        for j in range(len(ys) - 1):
            if not solid(i, j):
                continue
            for side, g in enumerate(grid):
                f = (g[i][j], g[q][j], g[q][j + 1], g[i][j + 1])
                bm.faces.new(f if side == 0 else f[::-1])
            f, g = grid
            for open_, a, c in ((not solid(i, j - 1), (i, j), (q, j)), (not solid(i, j + 1), (q, j + 1), (i, j + 1)), (not solid(i - 1, j), (i, j + 1), (i, j)), (not solid(q, j), (q, j), (q, j + 1))):
                if open_:
                    bm.faces.new((f[c[0]][c[1]], f[a[0]][a[1]], g[a[0]][a[1]], g[c[0]][c[1]]))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    pen.add(bm, STEEL)
    pen.add(vm.loft([(.160, .236, .247, 2), (.186, .214, .224, 2), (.206, .150, .158, 2)], 24, cap0=None, cap1=.16), STEEL)
    # The visor inside, still the old mirrored gold.
    across = [[helm_at(a, y, -.011) for y in (.0, .054)] for a in (-46, -36, -24, -12, 0, 12, 24, 36, 46)]
    down = [[helm_at(a, y, -.0125) for y in (-.165, -.10, -.03, .06, .118)] for a in (-7, 0, 7)]
    for rows in (across, down):
        pen.add(k.shell(rows, .004)[0], "var:_visor_mat", ao=False)
    # A gold frame round the cross.
    w, arm = 6.6, 45
    line = [(-w, .124), (w, .124), (w, .060), (24, .060), (arm, .060), (arm, -.006), (24, -.006), (w, -.006), (w, -.085), (w, -.172), (-w, -.172), (-w, -.085),
            (-w, -.006), (-24, -.006), (-arm, -.006), (-arm, .060), (-24, .060), (-w, .060)]
    pen.add(k.sweep([helm_at(a, y, .003) for a, y in line], (0, 0, 1), k.ring_pts(.010, .010, 5), close=True), GOLD)
    # Brow and chin bands, rivets, and breathing holes in both cheeks.
    for y0, y1, lift in ((.128, .160, .010), (-.215, -.188, .012)):
        rows = [[helm_at(a, y, lift) for y in (y0, y1)] for a in range(-180, 181, 15)]
        pen.add(vm.merge(*k.shell(rows, .014)), GOLD if y0 > 0 else DARK)
    for a in range(-165, 180, 30):
        p = helm_at(a, .144, .012)
        pen.add(vm.ellipsoid(.010, .010, .006, 6, 4), STEEL, k.place(p, Vector((p.x, 0, p.z))))
    for side in (-1, 1):
        for i, (a, y) in enumerate(((22, -.05), (32, -.05), (42, -.05), (24, -.085), (34, -.085), (27, -.12))):
            p = helm_at(a * side, y, .001)
            pen.add(vm.ellipsoid(.0085, .0085, .003, 6, 4), SLOT, k.place(p, Vector((p.x, 0, p.z))))
    # The plume: strands of horsehair out of a gold socket.
    pen.add(vm.lathe([(.062, .200), (.050, .226), (.030, .250), (.040, .268), (.026, .276)], 14), GOLD, tr(0, 0, -.01))
    for i in range(11):
        t = i / 10 * 2 - 1
        far = 1 - .22 * abs(t) - .10 * (i % 3)
        pts = [(t * .012, .262, -.010), (t * .030, .262 + .150 * far, .012), (t * .058, .262 + .215 * far, -.090), (t * .080, .262 + .130 * far, -.215 * far),
               (t * .085, .262 - .030 * far, -.300 * far), (t * .070, .262 - .210 * far, -.330 * far)]
        smooth = _curve([Vector(p) for p in pts], 3)
        m = len(smooth) - 1
        pen.add(vm.tube(smooth, .02, 6, [.014 + .024 * math.sin(math.pi * min(1, (j / m) ** .8)) * (1 - .4 * j / m) - .010 * (j == m) for j in range(m + 1)]), ("D0303F", "B32433", "E2485A")[i % 3])


def _curve(pts, per):
    from skinkit import curve
    return curve(pts, per)


# ------------------------------------------------------------------ armor

def chest(s, b):
    pen = s.on("torso")

    def ridge(co):
        front = smoothstep(.0, .12, co.z)
        return Vector((co.x, co.y, co.z + front * (.030 * max(0, 1 - abs(co.x) / .13) + .022 * math.exp(-((co.y - .50) / .13) ** 2))))
    out, back = suit.BODY.sheet(-112, 112, [.690, .640, .580, .510, .440, .375, .335], .020, .020, 19)
    for bm in (out, back):
        pen.add(vm.deform(bm, ridge), STEEL)
    for i, y in enumerate((.332, .278, .224)):
        lame = suit.BODY.sheet(-112, 112, [y + .012, y - .020, y - .046], [.026, .024, .022][i], .014, 15)
        for bm in lame:
            pen.add(vm.deform(bm, lambda co: Vector((co.x, co.y, co.z + .024 * max(0, 1 - abs(co.x) / .13) * smoothstep(0, .12, co.z)))), STEEL if i % 2 else DARK)
    for y in (.690, .335):
        pts = [ridge(suit.BODY.around(a, y, .024)[0]) for a in range(-108, 109, 12)]
        pen.add(vm.tube(pts, .009, 5), GOLD)
    # A gorget, and star clasps that hold the cape.
    pen.add(vm.lathe([(.262, .672), (.226, .706), (.196, .728), (.192, .776), (.204, .786), (.178, .790), (.172, .730)], 22), STEEL, vm.scl(1, 1, .92))
    pen.add(vm.torus(.200, .010, 22, 5), GOLD, tr(0, .784, 0) @ vm.scl(1, 1, .92))
    chain = [(lerp(-.19, .19, i / 8), .655 - .040 * (1 - ((i - 4) / 4) ** 2), .165 + .048 * (1 - abs(i - 4) / 4)) for i in range(9)]
    pen.add(vm.tube(chain, .009, 5), GOLD)
    for side in (-1, 1):
        pen.add(star(8, .062, .028, .022, .012), GOLD, tr(.205 * side, .660, .178) @ rot(y=24 * side), flat=True)
    # The pack's front plate reads as armor from the side.
    # Hip plates over the thighs.
    hips = b.bone("hips")
    for side in (-1, 1):
        thigh = b.bone("leg_l" if side > 0 else "leg_r", "thigh")
        mix = lambda co, t=thigh: {hips: 1 - .75 * smoothstep(-.02, -.20, co.y), t: .75 * smoothstep(-.02, -.20, co.y)}
        for i, (y0, y1) in enumerate(((.045, -.080), (-.055, -.180), (-.155, -.285))):
            a0, a1 = 34 + i * 2, 104 - i * 5
            ring = k.Skin([(.06, .244, .186), (-.10, .268, .208), (-.30, .272, .204)], 2.4)
            pl = ring.sheet(a0 * side, a1 * side, [y0, (y0 + y1) / 2, y1 + .012, y1], .006 + .004 * (2 - i), .014, 7)
            s.on("hips", mix).add(vm.merge(*pl), STEEL if i % 2 == 0 else DARK)
        rim = [ring.around(lerp(38, 94, i / 6) * side, -.279, .012)[0] for i in range(7)]
        s.on("hips", mix).add(vm.tube(rim, .008, 5), GOLD)


def tabard(s, b):
    hips, legs = b.bone("hips"), (b.bone("leg_l", "thigh"), b.bone("leg_r", "thigh"))

    def swing(co):
        t = .55 * smoothstep(-.10, -.45, co.y)
        left = smoothstep(-.12, .12, co.x)
        return {hips: 1 - t, legs[0]: t * left, legs[1]: t * (1 - left)}
    pen = s.on("hips", swing)
    us = [-1, -.89, -.6, -.3, 0, .3, .6, .89, 1]
    ys = [.075, -.02, -.12, -.23, -.34, -.45, -.525, -.55]
    rows = [[(u * lerp(.135, .178, j / 7), y - (.13 * (1 - abs(u)) if j > 5 else .06 * (1 - abs(u)) if j == 5 else 0), .212 + .030 * (1 - u * u) + .014 * math.sin(u * 7) * j / 7 + .03 * j / 7) for j, y in enumerate(ys)] for u in us]
    bm, paint = sheet(rows, .012, RED, lambda i, j: i in (0, 8) or j == 7)
    pen.add(bm, paint)
    pen.add(star(8, .118, .050, .026), GOLD, tr(0, -.285, .264) @ rot(x=-4), flat=True)


def cape(s, b):
    """Falls from the shoulders and out over the pack, so nothing pokes through."""
    torso, hips = b.bone("torso"), b.bone("hips")

    def at(u, t, off=0.0):
        w = lerp(.285, .560, math.sqrt(t))
        x = u * w
        pack = smoothstep(.41, .23, abs(x)) * smoothstep(0, .035, t)
        z = .125 + .280 * pack + .10 * smoothstep(.0, .3, t) * (1 - pack) + .17 * t * t + .026 * math.sin(u * 10.5) * smoothstep(.25, 1, t) + off
        return Vector((x, .752 - 1.49 * max(0, t - .033) + .04 * u * u * (1 - t), -z))
    ts = [0, .015, .035, .06, .13, .22, .32, .42, .52, .62, .72, .82, .90, .955, .96, 1]
    us = [-1, -.955, -.95] + [lerp(-.86, .86, i / 14) for i in range(15)] + [.95, .955, 1]
    rows = [[at(u, t) for t in ts] for u in us]
    out, back = k.shell(rows, .014)
    red, gold = rgb("A3263A"), rgb("E2B244")
    # Gold along the hem and the edges: found by where a point sits on the cape.
    def paint(co):
        t = (.752 - co.y) / 1.49 + .033
        side = (.788 - co.y) / 1.526 + .033
        w = lerp(.285, .560, math.sqrt(max(side, 0)))
        return gold if t > .9575 or abs(co.x) > w * .952 else red
    pen = s.on("torso", lambda co: {torso: 1 - .8 * smoothstep(.20, -.45, co.y), hips: .8 * smoothstep(.20, -.45, co.y)})
    pen.add(out, paint)
    pen.add(back, DEEP + "n")
    band = [[at(u, t, .016) for t in (.845, .872)] for u in [lerp(-.737, .737, i / 24) for i in range(25)]]
    pen.add(vm.merge(*k.shell(band, .012)), "team")
    big = star(8, .185, .078, .034, .006)
    pen.add(big, GOLD, tr(0, .22, -.428) @ rot(y=180), flat=True)


def shoulder(s, name, side):
    pen = s.on(name)
    up = rot(z=-24 * side)
    dome = [(.150, .012), (.174, .004), (.180, .020), (.172, .066), (.142, .114), (.088, .150), (.030, .164), (0, .166)]
    from skinkit import turned
    pen.add(turned(dome, 20), STEEL, up)
    pen.add(vm.torus(.177, .010, 20, 5), GOLD, up @ tr(0, .012, 0))
    pen.add(k.sweep([(0, .172 * math.cos(math.radians(a)) + .004, .178 * math.sin(math.radians(a))) for a in range(-80, 81, 20)], (1, 0, 0), k.chamfered(.030, .020, .006)), GOLD, up, flat=True)
    for i, (y, r) in enumerate(((-.022, .170), (-.066, .158), (-.108, .142))):
        lame = [(r - .030, y + .032), (r - .006, y + .026), (r, y - .018), (r - .010, y - .024), (r - .024, y - .016)]
        pen.add(turned(lame, 18), DARK if i == 1 else STEEL, rot(z=(-20 + i * 6) * side))
    # Elbow: a steel cop with a fan on the outside.
    w = pen.w
    pen.add(vm.ellipsoid(.108, .080, .112, 14, 8), STEEL, tr(.004 * side, -.284, -.004))
    fan = [(math.cos(math.radians(a)) * r, math.sin(math.radians(a)) * r) for a, r in ((90, .080), (45, .092), (15, .070), (0, .078), (-15, .070), (-45, .092), (-90, .080), (-150, .060), (150, .060))]
    pen.add(vm.slab(sorted(fan, key=lambda p: math.atan2(p[1], p[0])), .014, .004, 1), STEEL, tr(.108 * side, -.284, 0) @ rot(y=90), flat=True)
    pen.add(vm.ellipsoid(.020, .020, .012, 8, 5), GOLD, tr(.119 * side, -.284, 0) @ rot(y=90))
    # A flared gauntlet cuff.
    pen.add(turned([(.074, -.560), (.082, -.560), (.090, -.520), (.108, -.474), (.100, -.470), (.080, -.520)], 16), STEEL)
    pen.add(vm.torus(.105, .008, 16, 5), GOLD, tr(0, -.473, 0))


def leg(s, b, name, side):
    pen = s.on(name)
    cop = vm.deform(vm.ellipsoid(.092, .096, .060, 12, 8), lambda co: Vector((co.x, co.y, co.z + .022 * max(0, 1 - abs(co.x) / .05) * (co.z > 0))))
    pen.add(cop, STEEL, tr(0, -.47, .078))
    pen.add(vm.slab([(.050, -.070), (.078, 0), (.050, .070), (-.030, .058), (-.044, 0), (-.030, -.058)], .014, .004, 1), STEEL, tr(.112 * side, -.47, .020) @ rot(y=90), flat=True)
    pen.add(vm.ellipsoid(.016, .016, .010, 8, 5), GOLD, tr(.121 * side, -.47, .014) @ rot(y=90))
    shin = k.Skin([(-.565, .100, .104), (-.62, .112, .116), (-.70, .107, .112), (-.80, .102, .116)], 2.3)
    plate = shin.sheet(-74, 74, [-.560, -.60, -.66, -.72, -.755], .014, .018, 9)
    for bm in plate:
        pen.add(vm.deform(bm, lambda co: Vector((co.x, co.y, co.z + .022 * max(0, 1 - abs(co.x) / .05) * (co.z > .04)))), STEEL)


# ------------------------------------------------------------------ sword and shield

def sword(s):
    """In the closed fist: the grip runs through it along Z."""
    pen = s.on("_fist_r")
    pen.add(vm.moved(k.fist(1, .026), vm.scl(1.28, 1.28, 1.28)), DEEP)
    pen.add(k.block(.030, .090, .118, .010), STEEL, tr(-.070, .010, 0), flat=True)
    for i in range(4):
        pen.add(k.block(.026, .030, .024, .006), STEEL, tr(-.046, -.052, .046 - i * .031) @ rot(z=30), flat=True)
    hold = rot(z=38)
    pen.add(vm.cylinder(.024, .021, .240, 10), LEATHER, hold @ tr(0, 0, -.115) @ rot(x=90))
    for i in range(6):
        pen.add(vm.torus(.0235, .0045, 10, 4), "6E4A32", hold @ tr(0, 0, -.095 + i * .034) @ rot(x=90))
    pen.add(vm.cylinder(.046, .046, .036, 14, .008), GOLD, hold @ tr(-.018, 0, -.150) @ rot(z=-90))
    pen.add(vm.ellipsoid(.024, .026, .026, 8, 6), "D0303F", hold @ tr(0, 0, -.150))
    # Guard: flared ends that dip toward the blade.
    bar = [(0, y, .135 + .030 * (abs(y) / .15) ** 2) for y in (-.155, -.140, -.08, 0, .08, .140, .155)]
    pen.add(k.sweep(bar, (1, 0, 0), [k.chamfered(w, h, .006) for w, h in ((.030, .050), (.040, .056), (.030, .034), (.044, .046), (.030, .034), (.040, .056), (.030, .050))]), GOLD, hold, flat=True)
    pen.add(star(8, .036, .016, .012), GOLD, hold @ tr(.022, 0, .135) @ rot(y=90), flat=True)
    pen.add(star(8, .036, .016, .012), GOLD, hold @ tr(-.022, 0, .135) @ rot(y=-90), flat=True)
    blade = [(z, w) for z, w in ((.140, .042), (.45, .038), (.80, .033), (.98, .028), (1.055, .003))]
    sec = lambda w: [(0, -w), (.0095, -w * .30), (.0060, 0), (.0095, w * .30), (0, w), (-.0095, w * .30), (-.0060, 0), (-.0095, -w * .30)]
    pen.add(k.sweep([(0, 0, z) for z, _ in blade], (1, 0, 0), [[(a * (1 if w > .01 else .2), c) for a, c in sec(w)] for _, w in blade]), "E3E9F2m", hold, flat=True)
    # The fuller lights up with the swing.
    for x in (-1, 1):
        pen.add(k.block(.0035, .010, .52, .001), "var:_glove_mat", hold @ tr(.0068 * x, 0, .42), flat=True)


def shield(s):
    pen = s.on("_shield")

    def at(u, v, off=0.0):
        half = .262 * (1 if v < .38 else 1 - ((v - .38) / .62) ** 2.1)
        x = u * half
        return Vector((x, .335 - .80 * v + .030 * (1 - abs(u)) * (1 - v) ** 4, -1.05 * x * x + .012 * math.sin(math.pi * v) + off))
    vs = [0, .10, .22, .34, .46, .58, .68, .78, .86, .93, .985]
    us = [i / 5 - 1 for i in range(11)]
    face, back = k.shell([[at(u, v) for v in vs] for u in us], .030)
    pen.add(face, RED)
    pen.add(back, DARK)
    # Quarters: a paler stripe each way under the star.
    for x0, x1 in ((-.10, .10),):
        pen.add(vm.merge(*k.shell([[at(lerp(x0, x1, i / 2), v, .006) for v in vs[:-1]] for i in range(3)], .010)), "EFE6D2")
    pen.add(vm.merge(*k.shell([[at(lerp(-.96, .96, i / 10), v, .006) for v in (.335, .435)] for i in range(11)], .010)), "EFE6D2")
    edge = [at(u, 0) for u in us] + [at(1, v) for v in vs[1:]] + [at(-1, v) for v in reversed(vs[1:])]
    pen.add(k.sweep(edge, (0, 0, 1), k.ring_pts(.024, .018, 6), close=True), "D7DEE8m")
    c = at(0, .385, .006)
    pen.add(star(8, .175, .074, .050, .010), GOLD, tr(*c), flat=True)
    pen.add(vm.ellipsoid(.030, .030, .020, 10, 6), "D7DEE8m", tr(c.x, c.y, c.z + .046))
    for u, v in ((-.86, .05), (.86, .05), (-.86, .30), (.86, .30), (-.80, .62), (.80, .62), (0, .90)):
        p = at(u, v, .008)
        pen.add(vm.ellipsoid(.013, .013, .008, 7, 4), GOLD, tr(*p))
    # Straps round the forearm behind it.
    for y in (.10, -.06):
        pen.add(k.block(.17, .034, .016, .004), LEATHER, tr(0, y, -.045), flat=True)


def build(b):
    s = Skin(b, __file__)
    # Off: the round helmet, the sample strap, the log, patches, the pack's
    # tanks and dials (under the cape) and the right glove (in the sword hand).
    off = list(range(20, 32)) + list(range(35, 47)) + list(range(48, 52)) + [55, 61, 72] + list(range(73, 80)) + [85, 96] + [102, 103, 104, 105, 117, 118, 119, 120]
    off += list(range(124, 132)) + list(range(152, 162)) + [9, 10, 58, 59, 60, 82, 83, 84, 100, 101, 115, 116] + list(range(67, 72)) + list(range(91, 96))
    ahead = tr(0, 0, .046)

    def change(p):
        if 11 <= p["i"] <= 19:
            p["local"] = ahead @ p["local"]
            p["place"] = b.mat("torso") @ p["local"]
    s.body(drop=off, change=change)
    helm(s, b)
    chest(s, b)
    tabard(s, b)
    cape(s, b)
    for side, x in ((1, "l"), (-1, "r")):
        shoulder(s, "arm_" + x, side)
        leg(s, b, "leg_" + x, side)
    sword(s)
    shield(s)
