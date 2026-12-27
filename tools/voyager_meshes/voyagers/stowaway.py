"""Stowaway, Assassin (Drifters): a small scavenger who travels as freight.

Made by Opus 5.6 (Dec 2026): a sealed helmet put together from salvage, two
mismatched round lenses lit magenta on a black faceplate over a rebreather,
deep in a slouching patchwork hood. A wrapped jacket and a ragged mantle of
tarp scraps sewn with glowing thread, an amber cargo strap with its ratchet
across the chest, mag-grip gloves with lit pads, wrapped shins and soft boots.
On her back a stolen parcel crate, worn upside down, over two crossed knife
sheaths; a torn tarp tail, and the shipping tag she never filled in. In each
fist, blade down, a silver knife that ends in a cargo hook with a lit edge.

She always stands in a crouch, so the legs are built bent (see fold()).
"""

import math

import bmesh
import numpy as np
import vm
from vm import Vector, lerp, rot, smoothstep, tr
from voyagers import o6kit as k

SUIT = "hull+ink"
CLOTH = "rgb:FFFFFF+ink"        # painted per vertex: cloth, leather, paint
PLAIN = "rgb:FFFFFF"            # the same without an outline: linings, marks
STEEL = "rgb:FFFFFF+metal+ink"
THREAD, PAD, EYE = "var:_thread_mat", "var:_pad_mat", "var:_eye_mat"

PURPLE, PLUM, GREY = "85609C", "553A6A", "918D9C"
SACK = "B3946C"
DARK, AMBER, BONE, SILVER, IRON = "2B2433", "C08A3C", "DDD5C3", "D6D2DE", "6E6A78"

BODY = k.Skin([(.62, .085, .075), (.58, .125, .092), (.52, .150, .104), (.44, .158, .108), (.34, .146, .102), (.24, .134, .096), (.16, .136, .098), (.06, .146, .104),
               (0, .148, .104), (-.10, .150, .106)], 2.4)
THIGH = k.Skin([(.05, .072, .080), (-.06, .078, .086), (-.17, .071, .079), (-.28, .060, .067), (-.36, .054, .060)], 2.2)
# A leg is drawn straight (knee and ankle down -Y), then bent at the knee.
KNEE, ANKLE = -.36, -.69
UP = rot(x=-22)                                             # the thigh, tipped forward
DOWN = tr(*(UP @ Vector((0, KNEE, 0)))) @ rot(x=24.2) @ tr(0, -KNEE, 0)    # the shin, back under her


def fold(bm):
    """Bends a straight piece that spans the knee."""
    def fn(co):
        t = smoothstep(KNEE + .05, KNEE - .05, co.y)
        return (UP @ co) * (1 - t) + (DOWN @ co) * t
    return vm.deform(bm, fn)


def flat(h):
    c = tuple(k.srgb(h))
    return lambda co: c


def worn(h, f=34.0, deep=.16):
    """A paint with soft wear in it."""
    c = k.srgb(h)

    def fn(co):
        x, y, z = co
        n = .5 + .25 * (math.sin(x * f + 1.3 * math.sin(y * f * .7)) + math.sin(y * f * 1.2 + 1.7 * math.sin(z * f * .9 + x * 9)))
        return tuple(c * (1 - deep * n))
    return fn


# ------------------------------------------------------------------ sewing
# A surface is a function (u, v, lift) -> point.

def torso_at(a, y, off=0.0):
    return BODY.around(a, y, off)[0]


def patch(fn, u0, u1, v0, v1, lift, thick=.007, nu=6, nv=5, skew=0.0, edge=.004):
    """A piece of cloth on a surface, its border let down."""
    g = []
    for i in range(nu + 1):
        s = i / nu
        col = []
        for j in range(nv + 1):
            t = j / nv
            rim = i in (0, nu) or j in (0, nv)
            col.append(fn(lerp(u0, u1, s), lerp(v0, v1, t) + skew * (s - .5), lift - (edge if rim else 0)))
        g.append(col)
    return sheet(g, fn(lerp(u0, u1, .5), lerp(v0, v1, .5), lift + .02), thick)


def sheet(g, above, thick):
    """The top and the edges of a grid of points; `above` is over its middle."""
    bm = bmesh.new()
    vs = [[bm.verts.new(p) for p in col] for col in g]
    nu, nv = len(g), len(g[0])
    for i in range(nu - 1):
        for j in range(nv - 1):
            bm.faces.new((vs[i][j], vs[i + 1][j], vs[i + 1][j + 1], vs[i][j + 1]))
    bm.normal_update()
    mid = vs[nu // 2][nv // 2]
    if mid.normal.dot(Vector(above) - mid.co) < 0:
        bmesh.ops.reverse_faces(bm, faces=bm.faces)
        bm.normal_update()
    low = {v: v.co - v.normal * thick for v in bm.verts}
    for e in [e for e in bm.edges if e.is_boundary]:
        f = e.link_faces[0]
        a, c = next((l.vert, l.link_loop_next.vert) for l in f.loops if l.edge == e)
        q = [bm.verts.new(x) for x in (a.co, low[a], low[c], c.co)]
        bm.faces.new(q)
    return bm


def dash(p, along, n, size):
    z = Vector(n).normalized()
    x = Vector(along)
    x = (x - z * x.dot(z)).normalized()
    y = z.cross(x)
    m = tr(*p) @ vm.Matrix(((x.x, y.x, z.x, 0), (x.y, y.y, z.y, 0), (x.z, y.z, z.z, 0), (0, 0, 0, 1)))
    return vm.moved(k.bar(*size), m)


def sew(fn, path, n, lift, across=True, size=(.021, .0065, .007)):
    """`n` stitches along a path of (u, v): across the seam, or along it."""
    path = [Vector((*q, 0)) for q in path]
    at = [0.0]
    pts = [Vector(fn(q[0], q[1], lift)) for q in path]
    for a, b in zip(pts, pts[1:]):
        at.append(at[-1] + (b - a).length)
    out = []
    for i in range(n):
        s = at[-1] * (i + .5) / n
        uv = [float(np.interp(s, at, [q[c] for q in path])) for c in (0, 1)]
        e = [float(np.interp(s + at[-1] * .01, at, [q[c] for q in path])) for c in (0, 1)]
        p = Vector(fn(*uv, lift))
        nrm = Vector(fn(*uv, lift + .01)) - p
        t = Vector(fn(*e, lift)) - p
        if t.length < 1e-6:
            continue
        if across:
            t = t.cross(nrm) + t.normalized() * t.length * nrm.length * .15
        out.append(dash(p, t, nrm, size))
    return vm.merge(*out)


def box_path(u0, u1, v0, v1, skew=0.0, inset=0.0):
    a, b = skew * -.5, skew * .5
    return [(u0, v0 + a), (u1, v0 + b), (u1, v1 + b), (u0, v1 + a), (u0, v0 + a)]


# ------------------------------------------------------------------ head

HC, HR = Vector((0, .012, .018)), (.124, .134, .130)
# The hood from its opening to its tip: center y, z, lean, half width, half height.
HOOD = [(.014, .072, 21, .160, .180), (.016, .040, 19, .176, .194), (.024, -.012, 18, .183, .199), (.044, -.064, 23, .172, .188), (.078, -.114, 33, .146, .158),
        (.116, -.160, 40, .110, .118), (.146, -.206, 34, .078, .082), (.154, -.256, 12, .052, .053), (.136, -.304, -26, .034, .034), (.088, -.338, -60, .015, .015)]


def helm(yaw, pitch, lift=0.0):
    a, p = math.radians(yaw), math.radians(pitch)
    d = Vector((math.sin(a) * math.cos(p), math.sin(p), math.cos(a) * math.cos(p)))
    return HC + Vector((d.x * (HR[0] + lift), d.y * (HR[1] + lift), d.z * (HR[2] + lift)))


def hood_at(deg, v, off=0.0):
    """deg round the opening: 0 her left, 90 the crown, 180 her right."""
    i = np.arange(len(HOOD))
    y, z, lean, rx, ry = (float(np.interp(v, i, [h[c] for h in HOOD])) for c in range(5))
    a, r = math.radians(deg), math.radians(lean)
    f = .0055 * math.sin(math.pi * min(1, v / 8)) * (math.cos(a * 7 + v * .8) + .6 * math.sin(a * 4 - v))
    x, h = math.cos(a) * (rx + off + f), math.sin(a) * (ry + off + f) * (1 + .05 * max(0, math.sin(a)) ** 8)
    return Vector((x, y + h * math.cos(r), z + h * math.sin(r)))


def head(b):
    h, tip = b.bone("head"), b.bone("_hood_tip")

    def lean(co):
        t = smoothstep(-.13, -.21, co[2])
        return {h: 1 - t, tip: t}
    # The helmet: a grey shell, a black faceplate, its bolted frame.
    b.add(vm.sphere_patch(HR[0], -110, 110, -60, 60, 16, 9, ry=HR[1], rz=HR[2], center=HC), PLAIN, h, at="head", color=flat(IRON))
    y0, y1 = helm(0, -18)[1], helm(0, 48)[1]
    lo, hi = k.srgb("0E0A15"), k.srgb("35254A")
    b.add(vm.sphere_patch(HR[0] + .007, -68, 68, -20, 46, 18, 9, ry=HR[1] + .007, rz=HR[2] + .010, center=HC), "rgb:FFFFFF+metal", h, at="head", ao=False,
          color=lambda co: tuple(lo + (hi - lo) * smoothstep(y0, y1, co[1]) ** 2))
    rim = []
    for i in range(30):
        c, s = math.cos(2 * math.pi * i / 30), math.sin(2 * math.pi * i / 30)
        rim.append(helm(69 * math.copysign(abs(c) ** .65, c), 13 + 34 * math.copysign(abs(s) ** .75, s), .007))
    b.add(k.sweep(rim, (0, 0, 1), k.ring_pts(.0095, .0095, 6), close=True), STEEL, h, at="head", color=flat(GREY))
    # Two lenses that never came from the same machine.
    for yaw, pitch, r in ((23, 10, .043), (-22, 9, .034)):
        p = helm(yaw, pitch, .004)
        m = k.place(p, (p - HC) + Vector((0, 0, .10))) @ rot(x=90)
        b.add(vm.lathe([(r * .9, -.012), (r + .006, -.006), (r + .006, .016), (r, .022), (r - .008, .016), (r - .009, .008)], 18, cap1=False), STEEL, h, at="head", local=m,
              color=flat(SILVER if r > .04 else AMBER))
        b.add(vm.ellipsoid(r - .009, .012, r - .009, 14, 8), EYE, h, at="head", local=m @ tr(0, .013, 0), ao=False)
        if r > .04:     # three clamps hold the big one on
            for a in (90, 210, 330):
                b.add(k.block(.012, .018, .016, .003), STEEL, h, at="head", local=m @ rot(y=a) @ tr(r + .006, .006, 0), color=flat(IRON), flat=True)
    # Rebreather: a blunt muzzle, slots, a canister on her left, a hose on her right.
    sec = lambda w, hh, c: k.chamfered(w, hh, c)
    b.add(k.sweep([(0, -.066, .095), (0, -.068, .150), (0, -.070, .176), (0, -.070, .186)], (1, 0, 0), [sec(.136, .100, .030), sec(.120, .090, .028), sec(.094, .070, .022), sec(.074, .052, .016)]),
          CLOTH, h, at="head", color=worn(GREY), flat=True)
    for i in range(3):
        b.add(k.bar(.048, .0065, .008), PLAIN, h, at="head", local=tr(0, -.054 - .016 * i, .186), color=flat("17121E"))
    p = Vector((.074, -.084, .120))
    m = k.place(p, (.80, -.25, .55)) @ rot(x=90)
    b.add(vm.lathe([(.024, -.02), (.030, .0), (.036, .006), (.036, .044), (.030, .050), (0, .048)], 14), CLOTH, h, at="head", local=m, color=flat(PLUM))
    b.add(vm.torus(.036, .005, 14, 4), STEEL, h, at="head", local=m @ tr(0, .026, 0), color=flat(AMBER))
    b.add(vm.cylinder(.017, .014, .008, 10), STEEL, h, at="head", local=m @ tr(0, .047, 0), color=flat(SILVER))
    hose = [Vector(q) for q in ((-.050, -.078, .130), (-.092, -.092, .128), (-.120, -.118, .088), (-.116, -.146, .030), (-.080, -.160, -.030))]
    fine = [Vector([float(np.interp(i / 4, range(5), [q[c] for q in hose])) for c in range(3)]) for i in range(17)]
    b.add(vm.tube(fine, .015, 7, [.0165 if i % 2 else .0130 for i in range(17)]), CLOTH, h, at="head", color=flat(DARK))

    # The hood.
    n = 28
    rows = len(HOOD)
    bm = bmesh.new()
    loops = [[bm.verts.new(hood_at(360 * i / n - 90, v)) for i in range(n)] for v in range(rows)]
    for a, c in zip(loops, loops[1:]):
        for i in range(n):
            bm.faces.new((a[i], a[(i + 1) % n], c[(i + 1) % n], c[i]))
    bm.faces.new(loops[-1])
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    f = max(bm.faces, key=lambda q: q.calc_center_median().y)
    if f.normal.y < 0:
        bmesh.ops.reverse_faces(bm, faces=bm.faces)
    b.add(bm, CLOTH, lean, at="head", color=worn(PURPLE, 26))
    lin = bmesh.new()
    loops = [[lin.verts.new(hood_at(360 * i / n - 90, v, -.012)) for i in range(n)] for v in (0, 1, 2)]
    for a, c in zip(loops, loops[1:]):
        for i in range(n):
            lin.faces.new((a[i], c[i], c[(i + 1) % n], a[(i + 1) % n]))
    lin.normal_update()
    f = max(lin.faces, key=lambda q: q.calc_center_median().y)
    if f.normal.y > 0:
        bmesh.ops.reverse_faces(lin, faces=lin.faces)
    b.add(lin, PLAIN, h, at="head", color=flat(DARK))
    b.add(k.sweep([hood_at(360 * i / n - 90, 0) for i in range(n)], (0, 0, 1), k.ring_pts(.018, .015, 7), close=True), CLOTH, h, at="head", color=flat(PLUM))
    b.add(sew(hood_at, [(a, .42) for a in range(-20, 201, 10)], 19, .006, False, (.022, .0065, .007)), THREAD, h, at="head", ao=False)
    # Scraps sewn over the holes.
    for u0, u1, v0, v1, sk, c, q in ((14, 62, 1.1, 3.0, .5, PLUM, 15), (118, 158, 1.9, 3.9, -.4, GREY, 14), (112, 140, .75, 1.7, .2, BONE, 0), (28, 70, 4.0, 5.3, -.3, PLUM, 0)):
        b.add(patch(hood_at, u0, u1, v0, v1, .016, .018, 6, 6, sk, .007), CLOTH, lean, at="head", color=worn(c))
        if q:
            b.add(sew(hood_at, box_path(u0, u1, v0, v1, sk), q, .014), THREAD, lean, at="head", ao=False)
    # Team light down the crown seam: the match camera looks right at it.
    pts = [hood_at(90, v, .003) for v in np.linspace(.35, 7.4, 16)]
    b.add(vm.tube(pts, .0095, 5, [.010] * 10 + [.009, .008, .007, .006, .005, .004]), "team", lean, at="head", ao=False)
    # A cargo seal bitten onto the tip.
    e = hood_at(0, 9) + Vector((0, -.012, -.006))
    b.add(vm.lathe([(.008, .012), (.019, .008), (.021, -.018), (.010, -.026)], 8), STEEL, tip, at="head", local=tr(0, e.y, e.z), color=flat(AMBER), flat=True)


# ------------------------------------------------------------------ jacket

def jacket_at(a, y, off=0.0):
    return BODY.around(a, y, .014 + .034 * smoothstep(.13, -.09, y) + .004 * math.cos(math.radians(a) * 9) * smoothstep(.12, -.05, y) + off)[0]


def body(b, hips, torso):
    waist = vm.split(torso, hips, .10, .12)
    b.add(BODY.mesh(18, cap0=.2, cap1=.3), SUIT, waist, at="torso")
    b.add(vm.loft([(.58, .078, .074, 2), (.66, .066, .066, 2), (.72, .064, .064, 2)], 12, cap0=None, cap1=None), PLAIN, torso, at="torso", color=flat(DARK))
    # One wrapped sheet, its left edge over its right.
    ys = [.585, .54, .47, .40, .32, .24, .17, .10, .03, -.03, -.085]
    e0 = [36, 32, 22, 11, -1, -11, -17, -20, -23, -26, -29]
    n = 30
    g = [[jacket_at(lerp(a - 10, a + 362, i / n), y, .010 * smoothstep(.80, 1.0, i / n)) for a, y in zip(e0, ys)] for i in range(n + 1)]
    out, lining = k.shell(g, .010)
    b.add(out, CLOTH, waist, at="torso", color=worn(PURPLE, 26))
    b.add(lining, PLAIN, waist, at="torso", color=flat(DARK))
    edge = [jacket_at(a + 2, y, .013) for a, y in zip(e0, ys)]
    b.add(k.sweep(edge, (.6, .2, .3), k.ring_pts(.014, .007, 6)), CLOTH, waist, at="torso", color=flat(PLUM))
    b.add(sew(jacket_at, [(a + 13, y) for a, y in zip(e0, ys)][1:], 13, .012, False, (.022, .0065, .007)), THREAD, waist, at="torso", ao=False)
    b.add(k.sweep([jacket_at(lerp(-39, 333, i / 36), -.082, .002) for i in range(37)], (0, 1, 0), k.ring_pts(.011, .007, 5)), CLOTH, waist, at="torso", color=flat(PLUM))
    for a0, a1, y0, y1, sk, c, q in ((-60, -18, .345, .470, .02, GREY, 13), (42, 78, .235, .365, -.03, GREY, 12), (-86, -50, .215, .310, .03, PLUM, 0), (82, 112, .37, .46, 0, PLUM, 0)):
        b.add(patch(jacket_at, a0, a1, y0, y1, .014, .008, 5, 3, sk), CLOTH, waist, at="torso", color=worn(c))
        if q:
            b.add(sew(jacket_at, box_path(a0, a1, y0, y1, sk), q, .016), THREAD, waist, at="torso", ao=False)
    # The cargo strap over her left shoulder and its ratchet.
    pts, nrm = [], []
    for i in range(13):
        t = i / 12
        a, y = lerp(42, -82, t), lerp(.575, .225, t)
        p, nn = BODY.around(a, y, .040)
        pts.append(p)
        nrm.append(nn)
    b.add(vm.ribbon(pts, nrm, .046, .010), CLOTH, waist, at="torso", color=flat(AMBER))
    for s in (-1, 1):
        side = [(q + (pts[min(i + 1, 12)] - pts[max(i - 1, 0)]).normalized().cross(nrm[i]) * .012 * s + nrm[i] * .001) for i, q in enumerate(pts)]
        b.add(vm.tube(side, .0028, 3), PLAIN, waist, at="torso", color=flat("6E4A1C"))
    m = k.place(pts[6] + nrm[6] * .006, nrm[6]) @ rot(z=33)
    for x in (-.031, .031):
        b.add(k.plate([(-.040, -.012), (.034, -.012), (.042, .004), (.030, .022), (-.030, .022), (-.042, .006)], .008, .002), STEEL, torso, at="torso", local=m @ rot(z=90) @ tr(0, x, .004) @ rot(x=90) @ rot(y=0),
              color=flat(SILVER), flat=True)
    b.add(vm.cylinder(.013, .013, .066, 10, .002), STEEL, torso, at="torso", local=m @ tr(-.033, .014, .016) @ rot(z=-90), color=flat(IRON))
    b.add(k.block(.056, .050, .010, .003), STEEL, torso, at="torso", local=m @ tr(0, -.018, .022) @ rot(x=10), color=flat(SILVER), flat=True)
    b.add(k.block(.060, .014, .016, .004), CLOTH, torso, at="torso", local=m @ tr(0, -.042, .022), color=flat("B8402F"), flat=True)

    # Belt: team light between two webbing edges, a cam buckle, pouches.
    b.add(vm.band(.146, .184, .172, .134, 2.4, .020, 26), "team", waist, at="torso", ao=False)
    for y0, y1 in ((.132, .149), (.181, .197)):
        b.add(vm.band(y0, y1, .176, .138, 2.4, .026, 26), CLOTH, waist, at="torso", color=flat(DARK))
    p, nn = BODY.around(4, .165, .046)
    b.add(k.plate([(-.030, -.034), (.030, -.034), (.038, .010), (.024, .036), (-.024, .036), (-.038, .010)], .018, .005), STEEL, waist, at="torso", local=k.place(p, nn), color=flat(SILVER), flat=True)
    b.add(k.bar(.034, .010, .010), PLAIN, waist, at="torso", local=k.place(p, nn) @ tr(0, .004, .008), color=flat(DARK))
    for a, w, c in ((-52, .058, PLUM), (-86, .070, IRON)):
        p, nn = BODY.around(a, .118, .066)
        m = k.place(p, nn)
        b.add(k.block(w, .078, .042, .009), CLOTH, waist, at="torso", local=m, color=worn(c), flat=True)
        b.add(k.block(w + .008, .034, .050, .007), CLOTH, waist, at="torso", local=m @ tr(0, .028, .002), color=flat(DARK), flat=True)
        b.add(k.bar(.014, .012, .008), PLAIN, waist, at="torso", local=m @ tr(0, .012, .028), color=flat(AMBER))


def mantle(b, torso, uppers):
    def rule(co):
        t = smoothstep(.13, .24, abs(co[0])) * .55
        return {torso: 1 - t, uppers[0 if co[0] > 0 else 1]: t} if t > 0 else {torso: 1.0}

    def at(deg, t, off=0.0):
        a = math.radians(deg)
        rx = float(np.interp(t, [0, .25, .5, .75, 1], [.104, .176, .236, .268, .276]))
        rz = float(np.interp(t, [0, .25, .5, .75, 1], [.096, .126, .146, .160, .168]))
        torn = .5 * (abs((deg / 24.0) % 1 - .5) * 2) + .5 * (abs((deg / 41.0 + .3) % 1 - .5) * 2)
        low = .462 - .030 * abs(math.sin(a)) - .050 * torn * smoothstep(.5, 1, t)
        y = lerp(.640 - .022 * math.cos(a), low, t) + .040 * math.sin(math.pi * t) * abs(math.sin(a))
        f = (math.cos(a * 8 + .6) + .5 * math.cos(a * 5)) * .0075 * t + off
        return Vector((math.sin(a) * (rx + f), y, math.cos(a) * (rz + f) - .004))
    n, ts = 48, [0, .18, .38, .58, .78, 1]
    g = [[at(360 * i / n - 180, t) for t in ts] for i in range(n + 1)]
    out, _ = k.shell(g, .010)
    _, lin = k.shell([[c[j] for j in (2, 5)] for c in g[::2]], .010)
    b.add(out, CLOTH, rule, at="torso", color=worn(PURPLE, 26))
    b.add(lin, PLAIN, rule, at="torso", color=flat(DARK))
    b.add(vm.tube([at(360 * i / n - 180, .985, .004) for i in range(n + 1)], .0080, 5), "team", rule, at="torso", ao=False)
    for a0, a1, t0, t1, sk, c, q in ((58, 104, .30, .78, .1, SACK, 14), (-52, -20, .28, .74, -.1, PLUM, 11), (-122, -84, .34, .80, .1, GREY, 12), (150, 196, .30, .74, 0, GREY, 14)):
        b.add(patch(at, a0, a1, t0, t1, .014, .016, 7, 5, sk, .006), CLOTH, rule, at="torso", color=worn(c))
        b.add(sew(at, box_path(a0, a1, t0, t1, sk), q, .013), THREAD, rule, at="torso", ao=False)
    # The cowl: the hood's loose neck.
    loop, secs = [], []
    for i in range(22):
        a = 2 * math.pi * i / 22
        loop.append((math.sin(a) * .134, .612 - .034 * math.cos(a) + .008 * math.sin(3 * a), math.cos(a) * .122))
        w = .034 * (1 + .15 * math.sin(5 * a + 1))
        secs.append([(w * (1 + .14 * math.cos(3 * q + 4 * a)) * math.cos(q), w * .8 * math.sin(q)) for q in [2 * math.pi * m / 7 for m in range(7)]])
    b.add(k.sweep(loop, (0, 1, 0), secs, close=True), CLOTH, torso, at="torso", color=worn(PLUM))


def pack(b, torso):
    # Empty sheaths crossed under the crate.
    for s in (-1, 1):
        m = tr(0, .345, -.150 - .012 * s) @ rot(z=42 * s)
        b.add(k.plate([(-.030, -.235), (.012, -.262), (.034, -.225), (.034, .200), (-.034, .200), (-.034, -.150)], .026, .006), CLOTH, torso, at="torso", local=m, color=flat(DARK), flat=True)
        for y in (.186, -.195):
            b.add(k.block(.080, .030, .036, .005), STEEL, torso, at="torso", local=m @ tr(0, y, 0), color=flat(SILVER), flat=True)
    # The crate, upside down like its arrows say.
    m = tr(0, .335, -.232) @ rot(x=-3, z=4)
    w, h, d = .236, .214, .120
    b.add(k.block(w, h, d, .008), CLOTH, torso, at="torso", local=m, color=worn("C79F6B", 30, .20), flat=True)
    for x in (-1, 1):
        for y in (-1, 1):
            b.add(k.block(.046, .046, d + .014, .005), STEEL, torso, at="torso", local=m @ tr(x * (w / 2 - .018), y * (h / 2 - .018), 0), color=flat(IRON), flat=True)
    # Strapped both ways.
    b.add(k.block(.034, h + .012, d + .012, .004), CLOTH, torso, at="torso", local=m @ tr(-.052, 0, 0), color=flat(AMBER), flat=True)
    back = m @ tr(0, 0, -d / 2 - .001) @ rot(y=180)
    # Label with its bars, and two arrows that should point up.
    b.add(k.block(.084, .064, .006, .002), PLAIN, torso, at="torso", local=back @ tr(-.034, .038, .0) , color=flat(BONE), flat=True)
    for i, q in enumerate((.006, .003, .008, .003, .005, .009, .003, .006)):
        b.add(k.bar(q, .030, .004), PLAIN, torso, at="torso", local=back @ tr(-.066 + i * .0092, .046, .003), color=flat("1B1622"))
    b.add(k.bar(.058, .006, .004), PLAIN, torso, at="torso", local=back @ tr(-.036, .019, .003), color=flat("B8402F"))
    for x in (-.058, -.014):
        b.add(k.plate([(-.006, .030), (-.006, -.004), (-.018, -.004), (0, -.030), (.018, -.004), (.006, -.004), (.006, .030)], .005, .0), PLAIN, torso, at="torso", local=back @ tr(x, -.044, .001),
              color=flat("B8402F"))
    # Team light along the crate's top edge.
    b.add(k.block(w - .070, .016, .030, .004), "team", torso, at="torso", local=m @ tr(0, h / 2 + .004, -.030), ao=False)


def tarp(b, thighs):
    q = b.bone("_tarp")

    def at(u, t, off=0.0):
        """u -1..1 from her right to her left, t from the belt down."""
        w = lerp(.128, .172, t ** .8)
        end = .40 - .060 * abs((u * 2.4 + .2) % 1 - .5) * 2 - .05 * abs(u)
        fold = math.cos(u * 8.5) * .013 * (.3 + .7 * t)
        out = .100 * min(1, t * end / .17) ** .8 + .035 * t     # over the jacket's flare
        return Vector((u * w, -t * end, .050 * u * u - out - .014 - fold - off))

    def swing(co):
        w = .45 * smoothstep(-.08, -.36, co[1])
        left = smoothstep(-.06, .06, co[0])
        return {i: x for i, x in {q: 1 - w, thighs[0]: w * left, thighs[1]: w * (1 - left)}.items() if x > 0}
    ts = [0, .15, .32, .5, .68, .85, 1]
    g = [[at(i / 10 - 1, t) for t in ts] for i in range(21)]
    out, lin = k.shell(g, .009)
    b.add(out, CLOTH, swing, at="_tarp", color=worn(GREY, 22, .24))
    b.add(lin, PLAIN, swing, at="_tarp", color=flat(DARK))
    b.add(vm.tube([at(i / 10 - 1, .975, .002) for i in range(21)], .0065, 4), CLOTH, swing, at="_tarp", color=flat(PLUM))
    for u0, u1, t0, t1, sk, c, n in ((-.72, -.02, .42, .80, .06, PURPLE, 18), (.30, .82, .16, .46, -.05, PLUM, 14)):
        b.add(patch(at, u0, u1, t0, t1, .008, .008, 7, 3, sk), CLOTH, swing, at="_tarp", color=worn(c))
        b.add(sew(at, box_path(u0, u1, t0, t1, sk), n, .010), THREAD, swing, at="_tarp", ao=False)
    # The strap's loose end and its hook.
    pts = [Vector((-.120, .005, .010)), Vector((-.142, -.10, -.062)), Vector((-.150, -.20, -.088)), Vector((-.148, -.27, -.090))]
    b.add(vm.ribbon(pts, [Vector((-.5, 0, -1))] * 4, .036, .008), CLOTH, q, at="_tarp", color=flat(AMBER))
    b.add(vm.tube([(-.148, -.265, -.090), (-.148, -.295, -.088), (-.148, -.318, -.072), (-.148, -.308, -.050), (-.148, -.288, -.048)], .0070, 6, [.008, .008, .0075, .006, .003]), STEEL, q, at="_tarp",
          color=flat(SILVER))


def tag(b):
    q = b.bone("_tag")
    b.add(vm.tube([(0, 0, 0), (.012, -.030, .008), (.014, -.062, .010)], .0040, 5), PLAIN, q, at="_tag", color=flat(DARK))
    m = tr(.016, -.112, .010) @ rot(y=62, z=0) @ rot(z=-5)
    b.add(k.plate([(-.036, -.062), (.036, -.062), (.036, .036), (.018, .058), (-.018, .058), (-.036, .036)], .007, .002), CLOTH, q, at="_tag", local=m, color=flat("D9BE8C"), flat=True)
    b.add(vm.torus(.0095, .004, 10, 4), PLAIN, q, at="_tag", local=m @ tr(0, .040, .0035) @ rot(x=90), color=flat("B8402F"))
    for i in range(3):
        b.add(k.bar(.048 - .012 * (i % 2), .0055, .004), PLAIN, q, at="_tag", local=m @ tr(-.006 * (i % 2), .010 - .018 * i, .003), color=flat(DARK))


# ------------------------------------------------------------------ limbs

def leg_bones(b, name):
    m = b.mat(name)
    at, foot = (m @ (DOWN @ Vector((0, y, 0))) for y in (KNEE, ANKLE))
    return b.bone(name, "thigh"), b.bone(name, "shin", at=at, foot=foot)


def leg(b, name, side):
    thigh, shin = leg_bones(b, name)
    knee_y = (DOWN @ Vector((0, KNEE, 0))).y
    knee = vm.split(thigh, shin, knee_y, .11)
    b.add(fold(vm.loft([(r[0], r[1], r[2], 2.2) for r in THIGH.rings] + [(-.43, .054, .061, 2.2, 0, -.005), (-.52, .050, .057, 2.2, 0, -.006), (-.66, .042, .046, 2.2)], 14, cap0=.3, cap1=None)),
          SUIT, knee, at=name)
    on = lambda a, y, o=0.0: THIGH.around(a, y, o)[0]
    a0, a1, c = (15, 80, GREY) if side > 0 else (-70, -5, PURPLE)
    b.add(patch(on, a0, a1, -.235, -.110, .010, .010, 5, 3, .02), CLOTH, thigh, at=name, local=UP, color=worn(c))
    b.add(sew(on, box_path(a0, a1, -.235, -.110, .02), 12, .012), THREAD, thigh, at=name, local=UP, ao=False)
    if side < 0:    # a thigh strap with her picks
        b.add(vm.band(-.272, -.248, .074, .081, 2.2, .012, 14), CLOTH, thigh, at=name, local=UP, color=flat(DARK))
        for i, a in enumerate((-104, -88, -72)):
            p, nn = THIGH.around(a, -.236, .020)
            b.add(vm.cylinder(.0065, .0065, .070 - .012 * i, 6), STEEL, thigh, at=name, local=UP @ tr(*(p + Vector((0, -.030, 0)))), color=flat(SILVER))
    # Knee pad, buckled on, with a lit grip.
    kp = tr(*(UP @ Vector((0, KNEE, 0)))) @ tr(0, .004, .046)
    soft = vm.split(thigh, shin, knee_y, .05)
    b.add(vm.sphere_patch(.060, -78, 78, -62, 62, 10, 7, ry=.074, rz=.036), CLOTH, soft, at=name, local=kp, color=worn(GREY))
    b.add(vm.torus(.059, .008, 14, 5), CLOTH, soft, at=name, local=kp @ tr(0, 0, .006) @ rot(x=90) @ vm.scl(1, 1, 1.18), color=flat(DARK))
    b.add(k.plate(k.chamfered(.034, .026, .008), .010, .003), PAD, soft, at=name, local=kp @ tr(0, .002, .034), ao=False)
    # Wrapped shins.
    for i, y in enumerate((-.465, -.502, -.539, -.576, -.613)):
        r = lerp(.058, .050, i / 4)
        b.add(vm.moved(vm.torus(r, .0135, 13, 4, 1.45), vm.scl(1, 1, 1.12)), CLOTH, shin, at=name, local=DOWN @ tr(0, y, -.004) @ rot(x=5, z=(12, -10, 9, -12, 8)[i]),
              color=flat((GREY, "A9A5B2")[i % 2]))
    # Soft boot, flat on the floor.
    m = tr(*(DOWN @ Vector((0, ANKLE, 0))))
    b.add(vm.loft([(-.068, .050, .102, 2.8, 0, .046), (-.046, .055, .105, 2.7, 0, .046), (-.018, .051, .082, 2.4, 0, .028), (.016, .046, .058, 2.2, 0, .010), (.056, .050, .058, 2.1, 0, .022)], 16, cap0=0, cap1=None),
          CLOTH, shin, at=name, local=m, color=worn(PLUM))
    b.add(vm.loft([(-.082, .053, .106, 3, 0, .046), (-.060, .058, .110, 3, 0, .046)], 16, cap0=0, cap1=0), CLOTH, shin, at=name, local=m, color=flat(DARK))
    b.add(vm.sphere_patch(.058, -88, 88, 3, 80, 10, 5, ry=.044, rz=.062, center=(0, -.060, .094)), CLOTH, shin, at=name, local=m, color=worn(GREY))
    b.add(vm.band(.036, .060, .058, .066, 2.1, .014, 14, 0, .020), CLOTH, shin, at=name, local=m, color=flat(PURPLE))


def hook(b, name, side):
    """The knife along its pivot's -Y, its edge and hook toward +Z."""
    q = b.bone(name)
    b.add(vm.cylinder(.0135, .0145, .165, 10, .003), CLOTH, q, at=name, local=tr(0, -.112, 0), color=flat(DARK))
    b.add(vm.torus(.016, .0050, 12, 5), STEEL, q, at=name, local=tr(0, .066, 0) @ rot(z=90), color=flat(AMBER))
    b.add(k.block(.036, .026, .070, .006), STEEL, q, at=name, local=tr(0, -.118, .004), color=flat(IRON), flat=True)
    # The blade: spine to edge, curling forward into the hook.
    path = [(-.118, -.004), (-.190, -.012), (-.270, -.018), (-.340, -.014), (-.395, .006), (-.428, .044), (-.428, .088), (-.402, .116), (-.372, .124)]
    wide = [.046, .060, .064, .060, .052, .044, .034, .020, .003]
    P = np.array(path)
    T = np.gradient(P, axis=0)
    T /= np.linalg.norm(T, axis=1)[:, None]
    bm = bmesh.new()
    loops, lit = [], []
    for (y, z), t, w in zip(path, T, wide):
        n = np.array([t[1], -t[0]])
        d = .0085 * min(1, w / .04)
        at = lambda a, x: (x, y + n[0] * a, z + n[1] * a)
        loops.append([bm.verts.new(at(*c)) for c in ((-w * .5, d * .55), (-w * .16, d), (w * .5, .0012), (w * .5, -.0012), (-w * .16, -d), (-w * .5, -d * .55))])
        lit.append(Vector(at(w * .5, 0)))
    for a, c in zip(loops, loops[1:]):
        for i in range(6):
            bm.faces.new((a[i], a[(i + 1) % 6], c[(i + 1) % 6], c[i]))
    bm.faces.new(loops[0])
    bm.faces.new(loops[-1])
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    b.add(bm, STEEL, q, at=name, color=flat("E6E3EC"), flat=True)
    b.add(vm.tube(lit, .006, 5, [.0045, .0062, .0066, .0066, .0066, .0066, .0060, .0045, .002]), PAD, q, at=name, ao=False)
    for y in (-.180, -.225):    # lightening holes
        for x in (-1, 1):
            b.add(vm.cylinder(.009, .009, .002, 8), PLAIN, q, at=name, local=tr(.0070 * x, y, -.018) @ rot(z=-90 * x), color=flat(DARK))


def arm(b, name, hand, knife, side):
    upper, fore = b.arm(name, -.25)
    elbow = vm.split(upper, fore, -.25, .11)
    b.add(vm.loft([(.045, .034, .036, 2.1), (.020, .052, .055, 2.1), (-.05, .053, .056, 2.1), (-.15, .046, .049, 2.1), (-.25, .042, .045, 2.1), (-.32, .045, .047, 2.1), (-.42, .036, .038, 2.1), (-.48, .031, .034, 2.1)],
                  12, cap0=.5, cap1=None), SUIT, elbow, at=name)
    if side > 0:    # her left sleeve is a quilted grey one from some other suit
        rows, r = [], .061
        for i in range(4):
            y = -.055 - .046 * i
            rows += [(y, r - .006, r - .004, 2), (y - .023, r + .004, r + .006, 2)]
            r -= .0035
        b.add(vm.loft(rows + [(-.240, .048, .050, 2)], 14, cap0=None, cap1=None), CLOTH, elbow, at=name, color=worn(GREY))
        b.add(vm.band(-.150, -.128, .066, .068, 2, .010, 14), CLOTH, upper, at=name, color=flat(AMBER))
    else:
        for i in range(3):
            b.add(vm.torus(.054 - .002 * i, .0110, 13, 4, 1.4), CLOTH, upper, at=name, local=tr(0, -.112 - .030 * i, 0) @ rot(x=6, z=(12, -10, 9)[i]), color=flat((PURPLE, PLUM)[i % 2]))
        b.add(vm.sphere_patch(.052, -60, 60, -55, 55, 8, 6, ry=.046, rz=.026), CLOTH, vm.split(upper, fore, -.25, .05), at=name, local=tr(-.012, -.250, -.030) @ rot(y=200), color=worn(PLUM))
    # Mag-grip gauntlet: a flared cuff, two power cells, a lead to the hand.
    b.add(vm.loft([(-.320, .060, .062, 2.4), (-.345, .061, .063, 2.4), (-.420, .050, .052, 2.4), (-.470, .044, .047, 2.4)], 14, cap0=.05, cap1=None), CLOTH, fore, at=name, color=worn(IRON))
    b.add(vm.band(-.334, -.312, .066, .068, 2.4, .014, 14), CLOTH, fore, at=name, color=flat(PLUM))
    b.add(vm.band(-.470, -.450, .050, .053, 2.4, .012, 14), STEEL, fore, at=name, color=flat(SILVER))
    b.add(k.block(.022, .078, .050, .006), CLOTH, fore, at=name, local=tr(.060 * side, -.385, 0) @ rot(z=-6 * side), color=flat(DARK), flat=True)
    for z in (-.012, .012):
        b.add(k.block(.010, .052, .011, .003), PAD, fore, at=name, local=tr(.071 * side, -.386, z) @ rot(z=-6 * side), ao=False)
    h = b.bone(hand)
    g = tr(0, -.042, -.003) @ rot(x=-20)
    b.add(vm.moved(k.fist(-side, .015), vm.scl(.92, .92, .92)), CLOTH, h, at=hand, local=g, color=flat(DARK))
    b.add(k.block(.014, .056, .062, .005), PAD, h, at=hand, local=g @ tr(.052 * side, .012, 0), ao=False)
    b.add(k.block(.016, .050, .070, .006), CLOTH, h, at=hand, local=g @ tr(-.030 * side, .040, 0) @ rot(z=-20 * side), color=flat(GREY), flat=True)
    hook(b, knife, side)


def build(b: vm.Build):
    hips, torso = b.bone("hips"), b.bone("torso")
    leg(b, "leg_l", 1)
    leg(b, "leg_r", -1)
    thighs = [leg_bones(b, n)[0] for n in ("leg_l", "leg_r")]
    body(b, hips, torso)
    arm(b, "arm_l", "hand_l", "_knife_l", 1)
    arm(b, "arm_r", "hand_r", "_knife_r", -1)
    mantle(b, torso, [b.arm(n, -.25)[0] for n in ("arm_l", "arm_r")])
    pack(b, torso)
    tarp(b, thighs)
    tag(b)
    head(b)
