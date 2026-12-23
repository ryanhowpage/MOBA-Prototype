"""Mirage, Keeper of the Glare (Enchanter, Drifters): a desert relay keeper.

Made by Opus 5.6 (Dec 2026): a sealed pilot's helm under a tall pointed
hood, its gold sun visor painted with the desert it reflects, the lilac glass
veil hung from a gold chain over the breathing mask. A wrapped keeper's robe
over a quilted green suit, a shoulder shawl that comes to a point behind, a
lilac sash with streaming tails, bell sleeves lined in plum, a canteen at the
right hip and, hanging from the left fist, a six-sided heat lantern. The two
shimmer copies are glass casts of the same robed figure.
"""

import math

import bmesh
import numpy as np
import vm
from vm import Vector, lerp, rot, smoothstep, tr
from voyagers import o6kit as k

CLOTH = "rgb:FFFFFF+ink"    # painted per vertex: every cloth and leather
PLAIN = "rgb:FFFFFF"        # the same without an outline: linings, small marks
SUIT = "hull+ink"
GOLD = "rgb:E0AE55+metal"
GOLD_INK = "rgb:E0AE55+metal+ink"
VEIL = "var:_veil_mat"
LAMP = "var:_lantern_mat"

SAND, SAND_DK, SAND_LT = "94693F", "65442A", "DDB67E"
PLUM, LILAC, LILAC_DK = "4A2F5E", "D3A4EE", "9A68BE"
IVORY, LEATHER = "E4D3B4", "352A30"

BODY = k.Skin([(.755, .080, .075), (.70, .150, .112), (.62, .196, .134), (.50, .200, .138), (.36, .180, .130), (.22, .166, .122), (.10, .172, .128), (.0, .176, .132)], 2.5)


def flat(h):
    c = tuple(k.srgb(h))
    return lambda co: c


def grid_mesh(loops, cap0=False, cap1=False):
    """A closed-round skin through loops of points, normals out."""
    bm = bmesh.new()
    vs = [[bm.verts.new(p) for p in loop] for loop in loops]
    n = len(vs[0])
    for a, b in zip(vs, vs[1:]):
        for i in range(n):
            j = (i + 1) % n
            bm.faces.new((a[i], a[j], b[j], b[i]))
    if cap0:
        bm.faces.new(vs[0])
    if cap1:
        bm.faces.new(vs[-1])
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    bm.normal_update()
    out = 0.0
    for a in range(len(vs) - 1):
        mid = sum((v.co for v in vs[a]), Vector()) / n
        for f in vs[a][0].link_faces:
            out += f.normal.dot(vs[a][0].co - mid)
        for f in vs[a][n // 2].link_faces:
            out += f.normal.dot(vs[a][n // 2].co - mid)
    if out < 0:
        bmesh.ops.reverse_faces(bm, faces=bm.faces)
    return bm


# ------------------------------------------------------------------ head

HC = Vector((0, .115, .026))    # the helm's center in head space
HR = (.134, .154, .144)

# The hood from its opening to its tip: center y, z, lean back, half width, half height.
HOOD = [(.100, .112, 2, .166, .188), (.102, .070, 4, .190, .208), (.112, .000, 12, .198, .214), (.142, -.066, 27, .186, .200), (.202, -.114, 44, .150, .164),
        (.274, -.146, 57, .108, .116), (.340, -.174, 62, .070, .075), (.396, -.208, 57, .040, .043), (.436, -.250, 40, .021, .022), (.454, -.300, 10, .010, .010)]


def on_helm(yaw, pitch, lift=0.0):
    a, p = math.radians(yaw), math.radians(pitch)
    d = Vector((math.sin(a) * math.cos(p), math.sin(p), math.cos(a) * math.cos(p)))
    return HC + Vector((d.x * (HR[0] + lift), d.y * (HR[1] + lift), d.z * (HR[2] + lift)))


def hood_loop(i, n, off=0.0):
    y, z, lean, rx, ry = HOOD[i]
    r, out = math.radians(lean), []
    fold = (0, .002, .005, .007, .007, .005, .003, .001, 0, 0)[i]
    for q in range(n):
        a = 2 * math.pi * q / n - math.pi / 2
        s = 1 + (fold * (math.cos(a * 7 + i * .7) + .6 * math.sin(a * 4 - i))) / rx
        # The crown keeps a soft ridge down its middle.
        u = (math.cos(a) * (rx + off) * s, math.sin(a) * (ry + off) * s * (1 + .05 * max(0, math.sin(a)) ** 8))
        out.append((u[0], y + u[1] * math.cos(r), z + u[1] * math.sin(r)))
    return out


def head(b):
    h, tip = b.bone("head"), b.bone("_hood_tip")

    def lean(co):
        t = smoothstep(.22, .34, co[1])
        return {h: 1 - t, tip: t}
    # The sealed helm: an ivory shell, gold bezel, a sun visor, a breathing mask.
    b.add(vm.sphere_patch(HR[0], -100, 100, -42, 62, 16, 7, ry=HR[1], rz=HR[2], center=HC), PLAIN, h, at="head", color=flat(IVORY))
    y0, y1 = on_helm(0, -13)[1], on_helm(0, 40)[1]
    stops = [0, .16, .30, .385, .42, .47, .62, .82, 1.0]
    cols = [k.srgb(c) for c in ("3B1D4E", "6E3568", "A9527A", "D98A6A", "FFF0C0", "FFCB62", "F0A236", "C96F2C", "7E3F3A")]

    def desert(co):
        v = (co[1] - y0) / (y1 - y0) + .025 * math.sin(co[0] * 60)
        return tuple(float(np.interp(v, stops, [c[i] for c in cols])) for i in range(3))
    b.add(vm.sphere_patch(HR[0] + .010, -60, 60, -13, 40, 16, 16, ry=HR[1] + .010, rz=HR[2] + .012, center=HC), "rgb:FFFFFF+metal", h, at="head", ao=False, color=desert)
    edge = []
    for i in range(32):
        a = 2 * math.pi * i / 32
        c, s = math.cos(a), math.sin(a)
        edge.append(on_helm(61 * math.copysign(abs(c) ** .62, c), 13.5 + 27.5 * math.copysign(abs(s) ** .75, s), .010))
    b.add(k.sweep(edge, (0, 0, 1), k.ring_pts(.010, .010, 6), close=True), GOLD, h, at="head")
    # Mask: a leather chin guard, two filters and their hoses.
    b.add(vm.sphere_patch(HR[0] + .007, -44, 44, -66, -17, 12, 5, ry=HR[1] + .007, rz=HR[2] + .010, center=HC), PLAIN, h, at="head", color=flat(LEATHER))
    for s in (-1, 1):
        p = on_helm(52 * s, -34, .004)
        m = k.place(p, (p - HC)) @ rot(x=90)
        b.add(vm.cylinder(.033, .030, .034, 12, .005), CLOTH, h, at="head", local=m, color=flat(LEATHER))
        b.add(vm.torus(.027, .0055, 12, 4), GOLD, h, at="head", local=m @ tr(0, .034, 0))
        b.add(vm.ellipsoid(.017, .006, .017, 8, 4), PLAIN, h, at="head", local=m @ tr(0, .033, 0), color=flat(LILAC))
        hose = [p + Vector((.004 * s, -.016, .002)), p + Vector((.012 * s, -.055, -.010)), p + Vector((.004 * s, -.090, -.045)), p + Vector((-.02 * s, -.115, -.085))]
        b.add(vm.tube(hose, .0135, 7), PLAIN, h, at="head", color=flat(LEATHER))
    # The veil on its chain: pleated lilac gauze, cut straight, with the heat
    # shimmer woven through it in lines of glass.
    rows, chain = [], []
    ts = (0, .22, .45, .70, 1)
    for i in range(17):
        u = i / 16 * 2 - 1
        yaw = 47 * u
        top = on_helm(yaw, -13 - 4 * (1 - u * u), .024)
        chain.append(top)
        length = .150 - .022 * u * u + .008 * math.cos(u * 9.4)
        out = Vector((math.sin(math.radians(yaw)), 0, math.cos(math.radians(yaw))))
        rows.append([top + Vector((0, -length * t, 0)) + out * (.012 * math.sin(t * 2.2) + .026 * t + .010 * t * math.cos(u * 9.4)) for t in ts])
    sheet, back = k.shell(rows, .006)
    ends = [p[1] for q in rows for p in q]
    gauze = k.fade("7A4DA0", LILAC, min(ends) + .02, max(ends), 1)
    b.add(sheet, CLOTH, h, at="head", color=gauze)
    b.add(back, PLAIN, h, at="head", color=flat(PLUM))

    def on_veil(i, t):
        q = rows[i]
        x = [float(np.interp(t, ts, [p[c] for p in q])) for c in range(3)]
        return Vector(x) + (Vector(x) - Vector((HC.x, x[1], HC.z))).normalized() * .003
    for t, a in ((.30, .045), (.52, .050), (.74, .045)):
        b.add(vm.tube([on_veil(i, t + a * math.sin(i * .85 + t * 9)) for i in range(17)], .0044, 5), VEIL, h, at="head", ao=False)
    b.add(vm.tube(chain, .0068, 5), GOLD, h, at="head")
    b.add(vm.tube([r[-1] for r in rows], .0072, 5), GOLD, h, at="head")
    for i in (0, 4, 8, 12, 16):
        b.add(vm.ellipsoid(.0115, .0115, .009, 8, 5), GOLD, h, at="head", local=tr(*(chain[i] + Vector((0, 0, .003)))))

    # The hood: folded cloth, a rolled pale hem, plum lining, a gold seam.
    n = 28
    lo, hi = k.srgb(SAND), k.srgb("B58A62")

    def bleach(co):
        t = smoothstep(.12, .45, co[1])
        return tuple(lo + (hi - lo) * t)
    loops = [hood_loop(i, n) for i in range(len(HOOD))]
    b.add(grid_mesh(loops, cap1=True), CLOTH, lean, at="head", color=bleach)
    lin = grid_mesh([hood_loop(i, n, -.012) for i in range(3)])
    bmesh.ops.reverse_faces(lin, faces=lin.faces)
    b.add(lin, PLAIN, h, at="head", color=flat(PLUM))
    b.add(k.sweep(loops[0], (0, 0, 1), k.ring_pts(.021, .016, 7), close=True), PLAIN, h, at="head", color=flat(SAND_LT))
    top = n // 2
    seam = [Vector(l[top]) + Vector((0, .003, .002)) for l in loops]
    b.add(vm.tube(seam, .0062, 5), GOLD, lean, at="head")
    # Brow jewel where the seam meets the hem.
    m = tr(*(Vector(loops[0][top]) + Vector((0, .006, .016))))
    b.add(vm.lathe([(0, -.008), (.026, -.008), (.028, .002), (.020, .010), (0, .010)], 8), GOLD, h, at="head", local=m @ rot(x=90) @ rot(y=22.5), flat=True)
    b.add(vm.ellipsoid(.015, .015, .010, 8, 5), VEIL, h, at="head", local=m @ tr(0, 0, .010), ao=False)
    # A bead and tassel on the tip.
    e = Vector((0, HOOD[-1][0], HOOD[-1][1]))
    b.add(vm.ellipsoid(.018, .018, .018, 8, 6), GOLD, tip, at="head", local=tr(*(e + Vector((0, -.004, -.010)))))
    b.add(vm.loft([(0, .006, .006, 2), (-.03, .013, .013, 2), (-.085, .017, .017, 2)], 8, cap0=0, cap1=0), CLOTH, tip, at="head", local=tr(*(e + Vector((0, -.016, -.012)))), color=flat(LILAC))


# ------------------------------------------------------------------ robe

def body(b, hips, torso):
    waist = vm.split(torso, hips, .08, .12)
    b.add(BODY.mesh(16, cap0=.2), SUIT, waist, at="torso")
    # Suit collar under the shawl.
    b.add(vm.loft([(.70, .092, .088, 2), (.76, .078, .076, 2), (.80, .074, .074, 2)], 14, cap0=None, cap1=None), PLAIN, torso, at="torso", color=flat(LEATHER))
    # The robe: back, then the right front, then the left front wrapped over it.
    ys = [.72, .66, .58, .50, .41, .32, .23, .14, .05]
    shade = k.fade(SAND_DK, SAND, .05, .42, 1)
    back, _ = BODY.sheet(88, 272, ys, .012, .012, 11)
    b.add(back, CLOTH, waist, at="torso", color=shade)
    for s, lift, edge in ((-1, .014, [30, 24, 14, 2, -12, -26, -38, -48, -56]), (1, .024, [32, 26, 15, 3, -10, -25, -38, -48, -56])):
        a0 = [s * e for e in edge]
        panel, _ = BODY.sheet(a0, [s * 94] * 9, ys, lift, .012, 9)
        b.add(panel, CLOTH, waist, at="torso", color=shade)
        line = [BODY.around(a, y, lift + .004)[0] for a, y in zip(a0, ys)]
        b.add(k.sweep(line, (s * .5, .2, 0), k.ring_pts(.020, .009, 6)), CLOTH, waist, at="torso", color=flat(SAND_LT))
        if s > 0:
            line = [BODY.around(a + 9, y, lift + .004)[0] for a, y in zip(a0, ys)]
            b.add(vm.tube(line, .0045, 4), PLAIN, waist, at="torso", color=flat(LILAC))
    # Strap from her left shoulder to the canteen, with a buckle.
    pts, nrm = [], []
    for i in range(10):
        t = i / 9
        p, nn = BODY.around(lerp(34, -74, t), lerp(.585, .09, t), .040)
        pts.append(p)
        nrm.append(nn)
    b.add(vm.ribbon(pts, nrm, .046, .014), PLAIN, waist, at="torso", color=flat(LEATHER))
    m = k.place(pts[6] + nrm[6] * .004, nrm[6]) @ rot(z=-42)
    b.add(vm.merge(k.block(.060, .012, .012, .002), vm.moved(k.block(.060, .012, .012, .002), tr(0, .040, 0)), vm.moved(k.block(.012, .050, .012, .002), tr(-.026, .020, 0)),
                   vm.moved(k.block(.012, .050, .012, .002), tr(.026, .020, 0))), GOLD, waist, at="torso", local=m, flat=True)
    # The heliograph: a sun mirror clasp with a lilac stone.
    p, nn = BODY.around(0, .435, .040)
    m = k.place(p, nn)
    b.add(k.gear(.076, .050, 12, .014, .018, .42), GOLD, torso, at="torso", local=m, flat=True)
    b.add(vm.lathe([(.0, -.008), (.056, -.008), (.060, .010), (.050, .018), (.044, .010), (0, .006)], 20), GOLD, torso, at="torso", local=m @ rot(x=90))
    b.add(vm.ellipsoid(.030, .030, .020, 12, 7), VEIL, torso, at="torso", local=m @ tr(0, 0, .010), ao=False)

    # Sash: a pleated lilac wrap, a knot on her left hip.
    ys = [.158, .142, .122, .104, .086, .066, .046]
    puff = [0, .016, .010, .018, .010, .017, 0]
    rows = [[BODY.around(360 * i / 26, y + .010 * math.sin(math.radians(360 * i / 26 - 60)), .034 + d)[0] for y, d in zip(ys, puff)] for i in range(27)]
    wrap, _ = k.shell(rows, .012)
    b.add(wrap, CLOTH, waist, at="torso", color=flat(LILAC))
    p, nn = BODY.around(52, .110, .058)
    m = k.place(p, nn)
    b.add(vm.ellipsoid(.036, .040, .030, 10, 7), PLAIN, hips, at="torso", local=m, color=flat(LILAC))
    for a, l in ((38, .072), (142, .066)):
        loop = [Vector((0, 0, .004)), Vector((l * .6, .024, .016)), Vector((l, .004, .010)), Vector((l * .6, -.020, .002)), Vector((0, 0, 0))]
        b.add(vm.tube(loop, .015, 6, [.012, .018, .020, .017, .011]), PLAIN, hips, at="torso", local=m @ rot(z=a), color=flat(LILAC))


def cloth_strip(length, w0, w1, wave, rows=9, fork=.0, side=0.0, out=0.0):
    """A hanging strip facing +Z from the origin, pleated, with a cut end."""
    g = []
    for i in range(7):
        u = i / 6 * 2 - 1
        col = []
        for j in range(rows):
            t = j / (rows - 1)
            w = lerp(w0, w1, t) * .5
            col.append((u * w + side * t * t, -t * length * (1 - fork * (1 - abs(u))) , math.cos(u * 7.5) * wave * (.35 + .65 * t) + math.sin(t * 5) * wave * .8 + out * t))
        g.append(col)
    return g


def add_strip(b, g, bone, at, local, hem=GOLD):
    a, c = k.shell(g, .008)
    b.add(a, CLOTH, bone, at=at, local=local, color=k.fade(LILAC_DK, LILAC, min(p[1] for q in g for p in q), 0, 1))
    b.add(c, PLAIN, bone, at=at, local=local, color=flat(LILAC_DK))
    b.add(vm.tube([Vector(q[-1]) + Vector((0, .010, 0)) for q in g], .0085, 5), hem, bone, at=at, local=local)


def tails(b):
    q, s = b.bone("_tails"), b.bone("_sash")
    add_strip(b, cloth_strip(.44, .060, .105, .009, 8, .0, .03, .10), q, "_tails", tr(.012, -.01, .006) @ rot(y=40))
    add_strip(b, cloth_strip(.31, .055, .090, .009, 6, .0, -.05, .07), q, "_tails", tr(-.018, -.01, .022) @ rot(y=34))
    # The long streaming sash behind, forked, turned to face the back.
    back = tr(0, .035, -.040) @ rot(y=180)
    add_strip(b, cloth_strip(.64, .120, .215, .013, 10, .16, .0, .055), s, "_sash", back)
    g = cloth_strip(.46, .100, .165, .011, 7, .16, .0, .050)
    add_strip(b, g, s, "_sash", back @ tr(.012, .004, .020))


def skirt_pt(deg, t, off=0.0):
    """A point on the skirt, robe space: deg round her (0 front, 90 her left), t from waist to hem."""
    a = math.radians(deg)
    q = t ** .92
    f = (math.cos(a * 11 + .6) + .45 * math.cos(a * 5 + 1.9)) * .0165 * t ** 1.2
    rx, rz = .188 + .182 * q + f + off, .146 + .186 * q + f + off
    return Vector((math.sin(a) * rx, .10 - .70 * t + .012 * math.cos(a * 3) * t, math.cos(a) * rz))


def skirt(b, thighs):
    robe = b.bone("robe")

    def rule(co):
        low = smoothstep(-.12, -.60, co[1]) * .30
        left = smoothstep(-.10, .10, co[0])
        return {q: w for q, w in {robe: 1 - low, thighs[0]: low * left, thighs[1]: low * (1 - left)}.items() if w > 0}
    # Overlap opening on her front left: right edge under, left edge over.
    e0 = lambda t: lerp(30, 58, t ** .8)
    e1 = lambda t: 360 + lerp(24, 2, t ** .8)
    cols, rows = 49, 9
    shade = k.fade(SAND_DK, SAND, .02, -.38, 1)

    def dust(co):
        c = np.array(shade(co))
        d = k.srgb("B08A64")
        return tuple(c + (d - c) * .7 * smoothstep(-.34, -.58, co[1]))
    g = [[skirt_pt(lerp(e0(j / (rows - 1)), e1(j / (rows - 1)), i / (cols - 1)), j / (rows - 1)) for j in range(rows)] for i in range(cols)]
    out, _ = k.shell(g, .012)
    _, lining = k.shell([[c[j] for j in (0, 3, 6, 8)] for c in g[::2]], .012)
    b.add(out, CLOTH, rule, at="robe", color=dust)
    b.add(lining, PLAIN, rule, at="robe", color=flat(PLUM))
    # Plum underskirt showing in the opening.
    under = [[skirt_pt(lerp(-24, 84, i / 12), t * .97, -.030) for t in (0, .2, .4, .6, .8, 1)] for i in range(13)]
    u, _ = k.shell(under, .008)
    b.add(u, CLOTH, rule, at="robe", color=flat(PLUM))
    b.add(k.sweep([skirt_pt(lerp(-22, 82, i / 14), .925, -.027) for i in range(15)], (0, 1, 0), k.ring_pts(.017, .007, 4)), "team", rule, at="robe", ao=False)
    for amp, t in ((.022, .74), (.022, .66)):
        b.add(vm.tube([skirt_pt(lerp(-14, 74, i / 24), t + amp * math.sin(i * 1.05), -.026) for i in range(25)], .0042, 4), GOLD, rule, at="robe")
    # The team hem, the pale border over it, and the shimmer lines above.
    b.add(k.sweep([skirt_pt(lerp(e0(.955), e1(.955), i / 48), .955, .002) for i in range(49)], (0, 1, 0), k.ring_pts(.024, .011, 5)), "team", rule, at="robe", ao=False)
    b.add(vm.tube([skirt_pt(lerp(e0(.905), e1(.905), i / 48), .905, .003) for i in range(49)], .0070, 3), PLAIN, rule, at="robe", color=flat(SAND_LT))
    for t, amp, n in ((.800, .024, 76),):
        b.add(vm.tube([skirt_pt(lerp(e0(t) + 2, e1(t) - 2, i / n), t + amp * math.sin(i * math.pi / 2), .004) for i in range(n + 1)], .0062, 4), PLAIN, rule, at="robe", color=flat(LILAC))
    for e in (e0, e1):
        b.add(vm.tube([skirt_pt(e(j / 9), j / 9, .002) for j in range(10)], .0095, 5), CLOTH, rule, at="robe", color=flat(SAND_LT))


def shawl(b, torso, uppers):
    def rule(co):
        t = smoothstep(.16, .27, abs(co[0])) * .5
        return {torso: 1 - t, uppers[0 if co[0] > 0 else 1]: t} if t > 0 else {torso: 1.0}

    def pt(deg, t, off=0.0):
        a = math.radians(deg)
        bk = max(0.0, -math.cos(a))
        rx = float(np.interp(t, [0, .25, .5, .75, 1], [.110, .205, .294, .332, .338]))
        rz = float(np.interp(t, [0, .25, .5, .75, 1], [.100, .140, .164, .180, .188]))
        low = .555 - .015 * math.cos(a) + .012 * math.cos(3 * a) - .200 * bk ** 5
        y = lerp(.768 - .036 * math.cos(a), low, t) + .045 * math.sin(math.pi * t) * abs(math.sin(a)) * 1.1
        f = (math.cos(a * 9 + .4) + .5 * math.cos(a * 4)) * .0085 * t + off
        return Vector((math.sin(a) * (rx + f), y, math.cos(a) * (rz + f) - .006))
    n = 42
    ts = [0, .16, .34, .52, .70, .86, 1]
    g = [[pt(360 * i / n - 180, t) for t in ts] for i in range(n + 1)]
    out, _ = k.shell(g, .012)
    _, lin = k.shell([[c[j] for j in (3, 6)] for c in g[::2]], .012)
    b.add(out, CLOTH, rule, at="torso", color=k.fade(SAND_LT, "A67E58", .40, .74, 1))
    b.add(lin, PLAIN, rule, at="torso", color=flat(PLUM))
    b.add(vm.tube([pt(360 * i / n - 180, .985, .003) for i in range(n)] + [pt(180, .985, .003)], .0085, 5), CLOTH, rule, at="torso", color=flat(LILAC))
    b.add(vm.tube([pt(360 * i / 60 - 180, .85 + .035 * (i % 2), .008) for i in range(61)], .0045, 3), PLAIN, rule, at="torso", color=flat(SAND_DK))
    for i in range(8):
        a = 45 * i + 22.5
        b.add(vm.ellipsoid(.011, .015, .011, 6, 4), GOLD, rule, at="torso", local=tr(*(pt(a, 1, .002) + Vector((0, -.016, 0)))))
    # Cowl: two soft rolls of scarf round the neck.
    for y, rx, rz, r, ph, col in ((.705, .158, .136, .036, 0, SAND_LT), (.758, .132, .118, .030, 1.7, "B98A58")):
        loop, secs = [], []
        for i in range(22):
            a = 2 * math.pi * i / 22
            loop.append((math.sin(a) * rx, y - .040 * math.cos(a) + .010 * math.sin(2 * a + ph), math.cos(a) * rz))
            w = r * (1 + .13 * math.sin(5 * a + ph))
            secs.append([(w * (1 + .16 * math.cos(3 * q + 4 * a + ph)) * math.cos(q), w * .82 * math.sin(q)) for q in [2 * math.pi * m / 7 for m in range(7)]])
        b.add(k.sweep(loop, (0, 1, 0), secs, close=True), CLOTH, torso, at="torso", color=flat(col))


# ------------------------------------------------------------------ limbs

def leg(b, name):
    thigh, shin = b.leg(name, -.50, -.945)
    knee = vm.split(thigh, shin, -.50, .13)
    b.add(vm.loft([(.02, .078, .084, 2.2), (-.30, .070, .075, 2.2), (-.44, .062, .067, 2.2), (-.50, .062, .068, 2.2), (-.60, .062, .066, 2.2), (-.72, .056, .060, 2.2)],
                  9, cap0=0, cap1=None), SUIT, knee, at=name)
    boots = flat(SAND_DK)
    b.add(vm.loft([(-.982, .056, .116, 2.7, 0, .036), (-.955, .060, .118, 2.6, 0, .036), (-.920, .057, .098, 2.4, 0, .024), (-.870, .052, .066, 2.2, 0, .004),
                   (-.80, .056, .060, 2.1, 0, -.002), (-.70, .066, .070, 2.1)], 14, cap0=0, cap1=None), CLOTH, shin, at=name, color=boots)
    b.add(vm.loft([(-1.0, .058, .122, 3, 0, .038), (-.972, .063, .124, 3, 0, .038)], 14, cap0=0, cap1=0), CLOTH, shin, at=name, color=flat(LEATHER))
    b.add(vm.sphere_patch(.063, -86, 86, 4, 78, 10, 4, ry=.046, rz=.074, center=(0, -.968, .086)), GOLD, shin, at=name)
    b.add(vm.band(-.712, -.672, .074, .078, 2.1, .014, 14), CLOTH, shin, at=name, color=flat(SAND_LT))
    for i, (y, r) in enumerate(((-.760, .062), (-.806, .058), (-.850, .058))):
        b.add(vm.moved(vm.torus(r, .012, 11, 3, 1.35), vm.scl(1, 1, 1.10)), PLAIN, shin, at=name, local=tr(0, y, 0) @ rot(x=6, z=(-13, 11, -9)[i]), color=flat(SAND_LT))


def arm(b, name, hand, side):
    upper, fore = b.arm(name, -.32)
    elbow = vm.split(upper, fore, -.32, .12)
    # Quilted suit sleeve.
    rings = [(.03, .030, .032, 2), (.008, .052, .056, 2)]
    for i in range(5):
        y = -.005 - .052 * i
        rings += [(y - .008, .054, .057, 2), (y - .032, .061, .064, 2)]
    b.add(grid_mesh([[(p[0], r[0], p[1]) for p in vm.superellipse(r[1], r[2], 2, 14)] for r in rings + [(-.30, .054, .056, 2)]], cap0=True), SUIT, elbow, at=name)
    b.add(vm.loft([(-.28, .052, .053, 2), (-.36, .046, .047, 2), (-.50, .040, .041, 2), (-.60, .036, .037, 2)], 10, cap0=None, cap1=None), PLAIN, elbow, at=name, color=flat(LEATHER))
    b.add(vm.band(-.176, -.150, .069, .072, 2, .012, 14), GOLD, upper, at=name)
    # Bell sleeve: hangs long on the side that falls below a raised arm.

    def bell(deg, t, off=0.0):
        a = math.radians(deg)
        dn = max(0.0, -math.cos(a))
        r = .063 + .078 * t ** 1.25 + (math.cos(a * 6) * .0085 * t) + off
        return Vector((math.sin(a) * r, -.225 - .335 * t - .085 * dn ** 1.5 * t ** 1.6, math.cos(a) * r - .022 * t * t))
    n = 22
    ts = [0, .15, .32, .5, .68, .85, 1]
    g = [[bell(360 * i / n, t) for t in ts] for i in range(n + 1)]
    out, _ = k.shell(g, .010)
    _, lin = k.shell([[c[j] for j in (1, 3, 6)] for c in g[::2]], .010)
    b.add(out, CLOTH, elbow, at=name, color=k.fade(SAND, SAND_DK, -.52, -.24, 1))
    b.add(lin, PLAIN, elbow, at=name, color=flat(PLUM))
    ring = lambda t, off, m=n: [bell(360 * i / m, t, off) for i in range(m)]
    b.add(k.sweep(ring(.955, .002), (0, 1, 0), k.ring_pts(.019, .008, 5), close=True), CLOTH, elbow, at=name, color=flat(SAND_LT))
    b.add(k.sweep(ring(.835, .003), (0, 1, 0), k.ring_pts(.0085, .006, 4), close=True), "team", elbow, at=name, ao=False)
    b.add(k.sweep(ring(.0, .004, 14), (0, 1, 0), k.ring_pts(.018, .010, 5), close=True), CLOTH, elbow, at=name, color=flat(SAND_LT))
    b.add(k.sweep([bell(360 * i / 48, .71 + .035 * math.sin(i * math.pi / 2), .004) for i in range(48)], (0, 1, 0), k.ring_pts(.0045, .0045, 3), close=True), PLAIN, elbow, at=name, color=flat(LILAC))
    h = b.bone(hand)
    if side > 0:
        b.add(k.fist(-side, .013), CLOTH, h, at=hand, local=tr(0, -.030, 0), color=flat(LEATHER))
    else:
        b.add(k.open_hand(side, .8, 1.08), CLOTH, h, at=hand, local=tr(0, .008, 0), color=flat(LEATHER))
    b.add(vm.band(.012, .036, .038, .042, 2, .010, 12), GOLD, h, at=hand)


def lantern(b):
    q = b.bone("_lantern")
    grip = tr(0, -.030, -.040)
    hang = grip @ rot(x=50)     # hangs straight down while the arm is held out in front

    def add(bm, role, local=None, **kw):
        b.add(bm, role, q, at="_lantern", local=hang @ local if local is not None else hang, **kw)
    b.add(vm.moved(vm.cylinder(.012, .012, .128, 8, .003), tr(0, -.064, 0)), GOLD, q, at="_lantern", local=grip @ rot(x=90))
    eye = hang @ Vector((0, -.105, 0))
    for s in (-1, 1):
        e = grip @ Vector((0, 0, .058 * s))
        b.add(vm.tube([e, e.lerp(eye, .5) + (e - grip.translation) * .16, eye], .0062, 5), GOLD, q, at="_lantern")
    add(vm.torus(.017, .0055, 10, 5), GOLD, tr(0, -.118, 0) @ rot(x=90))
    # A six-sided roof with turned-up eaves, the cage, and the base.
    add(vm.lathe([(.013, -.128), (.022, -.140), (.030, -.156), (.058, -.178), (.092, -.190), (.094, -.200), (.060, -.202)], 6), GOLD_INK, flat=True)
    add(vm.lathe([(.060, -.324), (.078, -.330), (.078, -.342), (.050, -.352), (.020, -.360), (.016, -.378), (.004, -.392)], 6), GOLD_INK, flat=True)
    for i in range(6):
        a = math.radians(60 * i + 30)
        s, c = math.sin(a), math.cos(a)
        add(vm.tube([(r * s, y, r * c) for r, y in ((.074, -.198), (.082, -.262), (.070, -.328))], .0062, 5), GOLD)
        add(vm.ellipsoid(.008, .012, .008, 6, 4), PLAIN, tr(.094 * s, -.206, .094 * c), color=flat(LILAC))
    add(vm.ellipsoid(.062, .064, .062, 14, 10), LAMP, tr(0, -.262, 0), ao=False)


def canteen(b):
    q = b.bone("_canteen")
    m = tr(-.030, -.105, 0) @ rot(z=90)
    b.add(vm.lathe([(.0, -.034), (.060, -.032), (.088, -.016), (.092, 0), (.088, .016), (.060, .032), (.0, .034)], 18), CLOTH, q, at="_canteen", local=m, color=flat(SAND_LT))
    b.add(vm.torus(.092, .009, 20, 5), CLOTH, q, at="_canteen", local=m, color=flat(LEATHER))
    b.add(k.gear(.050, .026, 8, .010, .012, .45), GOLD, q, at="_canteen", local=m @ tr(0, .036, 0) @ rot(x=90), flat=True)
    b.add(vm.cylinder(.020, .017, .036, 10, .003), GOLD, q, at="_canteen", local=tr(-.030, -.018, 0))
    b.add(vm.tube([(-.030, -.020, .050), (-.018, .040, .030), (.0, .060, 0), (-.018, .040, -.030), (-.030, -.020, -.050)], .009, 5), PLAIN, q, at="_canteen", color=flat(LEATHER))


# ------------------------------------------------------------------ copies

def copy(b, i):
    """One shimmer copy: a glass cast of the robed figure, floating."""
    name, role = f"_decoys[{i}]", f"var:_decoy_mats[{i}]"
    q = b.bone(name)
    add = lambda bm, local=None: b.add(bm, role, q, at=name, local=local, ao=False)
    n, loops = 18, []
    for y, rx, rz, cz, f in ((.12, .330, .295, 0, .022), (.30, .336, .300, 0, .018), (.62, .270, .235, 0, .010), (.98, .190, .148, 0, 0), (1.12, .184, .142, 0, 0),
                             (1.32, .205, .152, 0, 0), (1.47, .290, .180, 0, .006), (1.57, .286, .172, -.004, .005), (1.67, .200, .150, -.004, 0), (1.73, .160, .152, 0, 0),
                             (1.83, .178, .178, -.004, 0), (1.93, .162, .160, -.030, 0), (2.01, .110, .118, -.082, 0), (2.08, .064, .070, -.135, 0), (2.17, .018, .020, -.215, 0)):
        loops.append([])
        for j in range(n):
            a = 2 * math.pi * j / n
            r = 1 + f * math.cos(6 * a) / .3
            loops[-1].append((math.sin(a) * rx * r, y + (.022 * math.cos(6 * a) if y < .2 else 0), math.cos(a) * rz * r + cz))
    add(grid_mesh(loops, True, True))
    add(vm.ellipsoid(.105, .078, .040, 12, 6), tr(0, 1.80, .150))
    for s in (-1, 1):
        arm_ = [[(math.cos(2 * math.pi * j / 10) * r, y, math.sin(2 * math.pi * j / 10) * r) for j in range(10)] for y, r in ((0, .048), (-.24, .062), (-.42, .092), (-.56, .124))]
        add(grid_mesh(arm_, True, True), tr(.262 * s, 1.52, .01) @ rot(x=-8, z=5 * s))


def build(b: vm.Build):
    hips, torso = b.bone("hips"), b.bone("torso")
    leg(b, "leg_l")
    leg(b, "leg_r")
    body(b, hips, torso)
    skirt(b, [b.leg(n, -.50, -.945)[0] for n in ("leg_l", "leg_r")])
    arm(b, "arm_l", "hand_l", 1)
    arm(b, "arm_r", "hand_r", -1)
    shawl(b, torso, [b.arm(n, -.32)[0] for n in ("arm_l", "arm_r")])
    tails(b)
    canteen(b)
    head(b)
    lantern(b)
    copy(b, 0)
    copy(b, 1)
