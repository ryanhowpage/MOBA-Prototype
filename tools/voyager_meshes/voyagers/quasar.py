"""Quasar, The Hungry Core (Mage, Drifters): a beam artillerist wired to a
salvaged galactic core.

Made by Opus 5.6 (Dec 2026): a sealed gunner's helmet deep under a hood, its
black visor lit like a black hole seen edge on (one hard line of light, and
the arcs it bends into above and below). The core is a small spiral galaxy
turning in an open jar on her chest, clamped into a rig: two fat conduits run
over her shoulders to the injector barrel on her back, which throws the jet
lance up and down through the accretion rings. Slate robes over a star-field
underskirt, platinum crescents on the shoulders, and long emitter gauntlets
whose fingers close round a ball of light.
"""

import math

import bmesh
import numpy as np
import vm
from vm import Vector, lerp, rot, smoothstep, tr
from voyagers import o6kit as k

CLOTH = "rgb:FFFFFF+ink"          # painted per vertex
PLAIN = "rgb:FFFFFF"              # the same without an outline
METAL = "rgb:FFFFFF+metal"
METAL_INK = "rgb:FFFFFF+metal+ink"
CORE = "var:_core_mat"
JET = "var:_jet_mat"

ROBE, ROBE_DK, ROBE_LT = "806C9A", "53446E", "A090BC"
NIGHT, NIGHT_LT = "1D1730", "7A3F9C"
ORCHID, ORCHID_DK = "8C4BA6", "542A6B"
BLACK, GRAPHITE, GLOVE = "201F2A", "3E3D4B", "4C4A5C"
PLAT, PLAT_DK = "F3F4FA", "A3A7BA"
LILAC = "CDB2F2"

BODY = k.Skin([(.755, .085, .080), (.70, .150, .110), (.62, .200, .136), (.50, .202, .142), (.36, .180, .132), (.22, .166, .124), (.10, .172, .130), (.0, .178, .134)], 2.5)


def flat(h):
    c = tuple(k.srgb(h))
    return lambda co: c


def tube_skin(loops, cap0=False, cap1=False):
    """A skin through closed loops of points, its faces turned outward."""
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
        for v in (vs[a][0], vs[a][n // 2]):
            out += sum(f.normal.dot(v.co - mid) for f in v.link_faces)
    if out < 0:
        bmesh.ops.reverse_faces(bm, faces=bm.faces)
    return bm


def circle(r, n, y=0.0):
    return [(r * math.sin(2 * math.pi * i / n), y, r * math.cos(2 * math.pi * i / n)) for i in range(n)]


# ------------------------------------------------------------------ head

HC = Vector((0, .030, .012))
HR = (.128, .150, .140)

# The hood from its opening back: center y, z, lean, half width, half height.
HOOD = [(.030, .112, -10, .158, .172), (.034, .074, -4, .178, .188), (.040, .010, 4, .188, .203), (.046, -.060, 14, .176, .190), (.058, -.120, 28, .140, .150),
        (.066, -.162, 44, .088, .094), (.062, -.186, 60, .034, .036)]


def on_helm(yaw, pitch, lift=0.0):
    a, p = math.radians(yaw), math.radians(pitch)
    d = (math.sin(a) * math.cos(p), math.sin(p), math.cos(a) * math.cos(p))
    return HC + Vector([d[i] * (HR[i] + lift) for i in range(3)])


def hood_loop(i, n, off=0.0):
    y, z, lean, rx, ry = HOOD[i]
    r, out = math.radians(lean), []
    fold = (0, .002, .005, .006, .005, .002, 0)[i]
    beak = (.060, .034, .008, 0, 0, 0, 0)[i]
    for q in range(n):
        a = 2 * math.pi * q / n - math.pi / 2
        up = max(0.0, math.sin(a))
        s = 1 + fold * (math.cos(a * 7 + i * .7) + .6 * math.sin(a * 4 - i)) / rx
        # A ridge down the crown that runs out to a beak over the brow.
        x, h = math.cos(a) * (rx + off) * s * (1 - .07 * up ** 2), math.sin(a) * (ry + off) * s * (1 + .07 * up ** 10)
        out.append((x, y + h * math.cos(r) - beak * .25 * up ** 8, z + h * math.sin(r) + beak * up ** 5))
    return out


def head(b):
    h = b.bone("head")
    b.add(vm.sphere_patch(HR[0], -95, 95, -40, 60, 12, 6, ry=HR[1], rz=HR[2], center=HC), PLAIN, h, at="head", color=flat(PLAT))
    # The visor: black glass with violet at its rim.
    mid = on_helm(0, 9, .012)

    def glass(co):
        e = math.hypot((co[0] - mid.x) / .118, (co[1] - mid.y) / .085)
        t = smoothstep(.55, 1.05, e)
        return tuple(k.srgb("07060C") * (1 - t) + k.srgb("4A2A6E") * t)
    b.add(vm.sphere_patch(HR[0] + .012, -60, 60, -23, 41, 16, 10, ry=HR[1] + .012, rz=HR[2] + .014, center=HC), METAL, h, at="head", ao=False, color=glass)
    edge = []
    for i in range(28):
        a = 2 * math.pi * i / 28
        c, s = math.cos(a), math.sin(a)
        edge.append(on_helm(61 * math.copysign(abs(c) ** .7, c), 9 + 32 * math.copysign(abs(s) ** .8, s), .012))
    b.add(k.sweep(edge, (0, 0, 1), k.ring_pts(.0115, .012, 5), close=True), METAL, h, at="head", color=flat(PLAT))
    # The horizon: a hard line of light, and the arcs it is bent into.
    n = 14
    pts = [on_helm(lerp(-54, 54, i / n), 7 + 3 * lerp(-1, 1, i / n), .0165) for i in range(n + 1)]
    secs = [[(w * a, .55 * w * c) for a, c in k.ring_pts(1, 1, 5)] for w in [.0025 + .0105 * math.cos(math.pi * (i / n - .5)) ** .8 for i in range(n + 1)]]
    b.add(k.sweep(pts, (0, 1, 0), secs), "core", h, at="head", ao=False)
    for sgn, wx, wy, r in ((1, 29, 20, .0062), (-1, 25, 16, .0042)):
        arc = []
        for i in range(13):
            a = math.radians(lerp(8, 172, i / 12))
            arc.append(on_helm(wx * math.cos(a), 7 + 1.6 * math.cos(a) + sgn * wy * math.sin(a), .0155))
        b.add(vm.tube(arc, r, 4, [r * (.35 + .65 * math.sin(math.pi * i / 12)) for i in range(13)]), "tint", h, at="head", ao=False)
    # Breather: a graphite jaw, a ribbed snout and two short hoses.
    b.add(vm.sphere_patch(HR[0] + .010, -52, 52, -66, -25, 10, 4, ry=HR[1] + .010, rz=HR[2] + .012, center=HC), PLAIN, h, at="head", color=flat(GRAPHITE))
    p = on_helm(0, -40, .006)
    m = k.place(p, (0, -.35, 1))
    b.add(k.block(.084, .052, .040, .009), METAL, h, at="head", local=m, flat=True, color=flat(PLAT_DK))
    for y in (-.013, 0, .013):
        b.add(k.bar(.056, .006, .010), PLAIN, h, at="head", local=m @ tr(0, y, .017), flat=True, color=flat(BLACK))
    for s in (-1, 1):
        q = on_helm(40 * s, -38, .010)
        hose = [q, q + Vector((.022 * s, -.018, .014)), q + Vector((.030 * s, -.052, -.004)), q + Vector((.022 * s, -.082, -.040)), q + Vector((-.004 * s, -.100, -.080))]
        b.add(vm.tube(hose, .014, 6), PLAIN, h, at="head", color=flat(BLACK))
        b.add(vm.torus(.0135, .006, 8, 3), METAL, h, at="head", local=k.place(q + Vector((.010 * s, -.008, .006)), (.75 * s, -.5, .4)) @ rot(x=90), color=flat(PLAT))

    # The hood: slate cloth, orchid lining, a platinum band round the opening.
    n = 24
    loops = [hood_loop(i, n) for i in range(len(HOOD))]
    b.add(tube_skin(loops, cap1=True), CLOTH, h, at="head", color=k.fade(ROBE_DK, ROBE_LT, -.12, .20, 1))
    lin = tube_skin([hood_loop(i, n, -.012) for i in range(3)])
    bmesh.ops.reverse_faces(lin, faces=lin.faces)
    b.add(lin, PLAIN, h, at="head", color=flat(ORCHID_DK))
    b.add(k.sweep(loops[0], (0, 0, 1), k.ring_pts(.017, .012, 5), close=True), METAL, h, at="head", color=flat(PLAT))
    b.add(vm.tube([Vector(l[n // 2]) + Vector((0, .003, 0)) for l in loops], .0065, 5), METAL, h, at="head", color=flat(PLAT))
    # The gunner's rangefinder, bolted to the right of the hood.
    m = tr(-.196, .085, .020) @ rot(x=90)
    b.add(vm.lathe([(.020, -.055), (.030, -.045), (.030, .040), (.038, .050), (.040, .098), (.034, .104)], 12, True, False), METAL_INK, h, at="head", local=m, color=flat(PLAT_DK))
    b.add(vm.torus(.036, .006, 12, 4), METAL, h, at="head", local=m @ tr(0, .100, 0), color=flat(PLAT))
    b.add(vm.ellipsoid(.031, .012, .031, 10, 4), "tint", h, at="head", local=m @ tr(0, .096, 0), ao=False)
    b.add(vm.torus(.031, .005, 10, 3), METAL, h, at="head", local=m @ tr(0, -.012, 0), color=flat(PLAT))
    b.add(k.block(.050, .036, .052, .006), PLAIN, h, at="head", local=tr(-.172, .068, .012), flat=True, color=flat(BLACK))


# ------------------------------------------------------------------ body

def body(b, hips, torso):
    waist = vm.split(torso, hips, .08, .12)
    ys = [.72, .64, .56, .48, .40, .32, .24, .16, .06]
    b.add(BODY.mesh(18, cap0=.2), CLOTH, waist, at="torso", color=k.fade(ROBE_DK, ROBE, .05, .45, 1))
    # Neck ring the helmet seals to.
    b.add(vm.loft([(.70, .108, .100, 2), (.75, .092, .088, 2), (.80, .088, .086, 2)], 16, cap0=None, cap1=None), PLAIN, torso, at="torso", color=flat(BLACK))
    b.add(vm.torus(.100, .013, 16, 4), METAL, torso, at="torso", local=tr(0, .752, .004) @ rot(x=8), color=flat(PLAT_DK))
    # Black plastron under the core, edged in platinum, with laced ribs.
    ang = [50, 48, 48, 46, 38, 28, 21, 17, 15]
    panel, _ = BODY.sheet([-a for a in ang], ang, ys, .008, .010, 9)
    b.add(panel, PLAIN, waist, at="torso", color=flat(BLACK))
    for s in (-1, 1):
        b.add(vm.tube([BODY.around(s * a, y, .010)[0] for a, y in zip(ang, ys)], .0080, 4), METAL, waist, at="torso", color=flat(PLAT))
        # Seams round the ribs, front and back.
        b.add(vm.tube([BODY.around(s * a, y, .002)[0] for a, y in ((84, .60), (78, .48), (74, .36), (78, .24), (86, .14))], .0045, 3), PLAIN, waist, at="torso", color=flat(ORCHID))
        b.add(vm.tube([BODY.around(s * a, y, .002)[0] for a, y in ((130, .58), (148, .46), (158, .34), (156, .22), (148, .14))], .0045, 3), PLAIN, waist, at="torso", color=flat(ORCHID))
    for y in (.255, .215):
        b.add(vm.tube([BODY.around(a, y - .012 * (1 - abs(a) / 20), .012)[0] for a in (-20, -10, 0, 10, 20)], .006, 4), METAL, waist, at="torso", color=flat(PLAT_DK))
    # Sash: folded orchid cloth between two platinum cords.
    ys = [.172, .152, .130, .108, .086, .062]
    puff = [0, .015, .008, .016, .009, 0]
    rows = [[BODY.around(360 * i / 22, y + .008 * math.sin(math.radians(360 * i / 22 + 40)), .026 + d)[0] for y, d in zip(ys, puff)] for i in range(23)]
    wrap, _ = k.shell(rows, .012)
    b.add(wrap, CLOTH, waist, at="torso", color=flat(ORCHID))
    for j, y in ((0, .178), (-1, .056)):
        b.add(k.sweep([BODY.around(360 * i / 20, y + .008 * math.sin(math.radians(360 * i / 20 + 40)), .030)[0] for i in range(20)], (0, 1, 0), k.ring_pts(.0085, .0075, 4), close=True),
              METAL, waist, at="torso", color=flat(PLAT))
    # Orbit buckle: a small ringed planet.
    p, nn = BODY.around(0, .112, .046)
    m = k.place(p, nn)
    b.add(vm.ellipsoid(.030, .030, .022, 10, 6), METAL, waist, at="torso", local=m, color=flat(PLAT))
    b.add(vm.moved(vm.torus(.047, .0062, 16, 4), vm.scl(1, 1, .55)), METAL, waist, at="torso", local=m @ rot(z=24) @ rot(x=38), color=flat(PLAT_DK))


def galaxy(b, torso):
    """The core in its jar: housing, star dust, clamps, and the spiral."""
    c = tr(0, .46, .118)
    q = c @ rot(x=90)
    b.add(vm.lathe([(.140, -.050), (.176, -.050), (.184, -.004), (.180, .016), (.164, .026), (.150, .024), (.136, .004), (.128, .000)], 24, False, False),
          METAL_INK, torso, at="torso", local=q, color=flat(PLAT))
    b.add(vm.torus(.146, .0125, 28, 5), "team", torso, at="torso", local=q @ tr(0, .020, 0), ao=False)

    # The dish: star dust painted in two arms.
    def dust(co):
        r, a = math.hypot(co[0], co[1]), math.atan2(co[1], co[0])
        arm = .5 + .5 * math.cos(2 * (a - 3.1 * math.log(max(r, .012) / .05)))
        t = smoothstep(.135, .02, r)
        c0 = k.srgb("140B26") * (1 - arm) + k.srgb("9A4FD0") * arm
        return tuple(c0 * (1 - t) + k.srgb("F0D8FF") * t)
    bm = bmesh.new()
    grid = [[bm.verts.new((r * math.cos(2 * math.pi * i / 28), r * math.sin(2 * math.pi * i / 28), .004 - .30 * (.138 - r) ** 2 * 6)) for i in range(28)] for r in (.012, .034, .056, .078, .098, .118, .138)]
    for x, y in zip(grid, grid[1:]):
        for i in range(28):
            bm.faces.new((x[i], y[i], y[(i + 1) % 28], x[(i + 1) % 28]))
    b.add(bm, PLAIN, torso, at="torso", local=c, ao=False, color=dust)
    # Four claws hold the jar shut.
    for i in range(4):
        m = c @ rot(z=45 + 90 * i)
        claw = [(-.026, .200), (-.030, .168), (-.012, .112), (.012, .112), (.030, .168), (.026, .200)]
        b.add(vm.slab(claw, .022, .004, 1), METAL_INK, torso, at="torso", local=m @ tr(0, 0, .034) @ rot(x=-5), flat=True, color=flat(GRAPHITE))
        b.add(vm.cylinder(.011, .011, .010, 8, .002), METAL, torso, at="torso", local=m @ tr(0, .172, .046) @ rot(x=85), color=flat(PLAT))
    # The spiral itself: the script swells it, so it stays inside the ring.
    g = b.bone("_core")
    tilt = rot(x=-8)
    b.add(vm.ellipsoid(.044, .044, .034, 14, 8), CORE, g, at="_core", ao=False, local=tr(0, 0, .010))
    for s in (0, math.pi):
        arm = []
        for i in range(15):
            t = i / 14
            a, r = s - 4.0 * t, .036 + .068 * t
            arm.append((r * math.cos(a), r * math.sin(a), .016 - .004 * t))
        b.add(vm.moved(vm.tube(arm, .01, 5, [lerp(.017, .0050, i / 14) for i in range(15)]), vm.scl(1, 1, .8)), CORE, g, at="_core", ao=False, local=tilt)


# ------------------------------------------------------------------ mantle and rig

def mantle_pt(deg, t, off=0.0):
    a = math.radians(deg)
    side, bk = abs(math.sin(a)), max(0.0, -math.cos(a))
    rx = float(np.interp(t, [0, .25, .5, .75, 1], [.118, .205, .290, .326, .336]))
    rz = float(np.interp(t, [0, .25, .5, .75, 1], [.106, .144, .168, .182, .190]))
    # Points over both arms and one down the spine.
    low = .590 - .085 * side ** 7 - .115 * bk ** 6
    y = lerp(.772 - .030 * math.cos(a), low, t) + .050 * math.sin(math.pi * t) * side * 1.1
    f = (math.cos(a * 9 + .4) + .5 * math.cos(a * 4)) * .0075 * t + off
    return Vector((math.sin(a) * (rx + f), y, math.cos(a) * (rz + f) - .006))


def mantle(b, torso, uppers):
    def rule(co):
        t = smoothstep(.16, .27, abs(co[0])) * .5
        return {torso: 1 - t, uppers[0 if co[0] > 0 else 1]: t} if t > 0 else {torso: 1.0}
    a0 = lambda t: lerp(20, 47, t ** .8)
    n, ts = 36, [0, .14, .3, .46, .62, .80, 1]
    at = lambda u, t, off=0.0: mantle_pt(lerp(a0(t), 360 - a0(t), u), t, off)
    g = [[at(i / n, t) for t in ts] for i in range(n + 1)]
    out, _ = k.shell(g, .012)
    _, lin = k.shell([[c[j] for j in (1, 3, 6)] for c in g[::2]], .012)
    b.add(out, CLOTH, rule, at="torso", color=k.fade(ROBE, ROBE_LT, .50, .76, 1))
    b.add(lin, PLAIN, rule, at="torso", color=flat(ORCHID_DK))
    edge = [at(0, t, .003) for t in (0, .2, .4, .6, .8)] + [at(i / 40, .985, .003) for i in range(41)] + [at(1, t, .003) for t in (.8, .6, .4, .2, 0)]
    b.add(vm.tube(edge, .0098, 4), METAL, rule, at="torso", color=flat(PLAT))
    # A team line inside the border, seen from above on every side.
    b.add(vm.tube([at(lerp(.02, .98, i / 40), .91, .004) for i in range(41)], .0078, 4), "team", rule, at="torso", ao=False)
    # A platinum crescent on each shoulder, bent to the mantle's own curve.
    for s in (-1, 1):
        rows, line = [], []
        for i in range(17):
            u = i / 16
            w = math.sin(math.pi * u) ** .75
            d = lerp(38, 146, u)
            rows.append([mantle_pt(s * d, .84 - (.05 + .47 * w) * v + .10 * (1 - w), .020 + .008 * math.sin(math.pi * v)) for v in (0, .33, .67, 1)])
            line.append(mantle_pt(s * d, .84 - (.05 + .47 * w) * .42 + .10 * (1 - w), .0305))
        plate, _ = k.shell(rows, .016)
        b.add(plate, METAL, rule, at="torso", color=flat(PLAT))
        b.add(vm.tube(line[3:-3], .0060, 4), PLAIN, rule, at="torso", color=flat(ORCHID))


def rig(b, torso):
    """Conduits from the jar, over the shoulders, to the injector barrel."""
    B = Vector((0, .62, -.225))
    for s in (-1, 1):
        path = [Vector((.160 * s, .505, .150)), Vector((.196 * s, .555, .178))]
        path += [mantle_pt(s * d, t, .028) for d, t in ((50, .66), (62, .44), (82, .26), (108, .22), (134, .30), (152, .44))]
        path += [B + Vector((.085 * s, .055, .010)), B + Vector((.040 * s, .040, 0))]
        fine = []
        for i in range(len(path) - 1):
            p0, p1, p2, p3 = path[max(i - 1, 0)], path[i], path[i + 1], path[min(i + 2, len(path) - 1)]
            for u in (0, .5):
                fine.append(.5 * ((2 * p1) + (p2 - p0) * u + (2 * p0 - 5 * p1 + 4 * p2 - p3) * u * u + (3 * p1 - p0 - 3 * p2 + p3) * u ** 3))
        fine.append(path[-1])
        b.add(vm.tube(fine, .0195, 7), CLOTH, torso, at="torso", color=flat(GLOVE))
        for i in range(2, len(fine) - 2, 3):
            d = fine[i + 1] - fine[i - 1]
            b.add(vm.torus(.0205, .0060, 8, 3), METAL, torso, at="torso", local=k.place(fine[i], d) @ rot(x=90), color=flat(PLAT))
    # The barrel: a coil-wound injector standing up her spine.
    m = tr(*B)
    b.add(k.block(.120, .130, .070, .012, (.8, 1)), METAL_INK, torso, at="torso", local=tr(0, .60, -.178), flat=True, color=flat(GRAPHITE))
    b.add(vm.lathe([(.030, -.150), (.050, -.150), (.056, -.128), (.040, -.104), (.040, .104), (.056, .128), (.050, .150), (.030, .150)], 12, True, True),
          METAL_INK, torso, at="torso", local=m, color=flat(PLAT))
    for y in (-.074, -.044, .044, .074):
        b.add(vm.torus(.046, .0105, 12, 4), METAL, torso, at="torso", local=m @ tr(0, y, 0), color=flat(ORCHID))
    b.add(vm.torus(.049, .015, 14, 5), "team", torso, at="torso", local=m, ao=False)


def lance(b):
    j = b.bone("_jets")
    b.add(vm.merge(vm.loft([(.05, .030, .030, 2), (.12, .042, .042, 2), (.30, .032, .032, 2), (.62, .016, .016, 2), (.95, .002, .002, 2)], 8, cap0=0, cap1=0),
                   vm.loft([(-.05, .030, .030, 2), (-.12, .040, .040, 2), (-.28, .024, .024, 2), (-.55, .002, .002, 2)], 8, cap0=0, cap1=0)), JET, j, at="_jets", ao=False)
    # Two threads of light wind up it and one winds down.
    for ph, y0, y1, turns in ((0, .14, .90, 2.0), (math.pi, .14, .90, 2.0), (1, -.14, -.52, -1.2)):
        pts, n = [], int(abs(turns) * 8)
        for i in range(n + 1):
            t = i / n
            r = lerp(.050, .010, t ** .8)
            a = ph + 2 * math.pi * turns * t
            pts.append((r * math.sin(a), lerp(y0, y1, t), r * math.cos(a)))
        b.add(vm.tube(pts, .005, 3, [lerp(.0062, .002, i / n) for i in range(n + 1)]), "core", j, at="_jets", ao=False)


def rings(b):
    # The inner ring is the accretion disc: light between two rails.
    q = b.bone("_rings[0]")
    add = lambda bm, role, local=None, **kw: b.add(bm, role, q, at="_rings[0]", local=local, **kw)
    disc = [(.0, .034), (-.0065, .008), (.0, -.034), (.0065, .008)]
    add(k.sweep(circle(.447, 56), (0, 1, 0), [[(a, c) for a, c in disc]] * 56, close=True), "tint", ao=False)
    for r in (.403, .490):
        add(vm.torus(r, .0075, 52, 3), METAL, color=flat(PLAT))
    for j in range(3):
        a = 2 * math.pi * j / 3
        add(vm.ellipsoid(.030, .022, .040, 10, 7), "core", tr(math.sin(a) * .447, 0, math.cos(a) * .447) @ rot(y=math.degrees(a) + 90), ao=False)
    # The outer ring is the cage: three salvaged arcs with a light between each.
    q = b.bone("_rings[1]")
    add = lambda bm, role, local=None, **kw: b.add(bm, role, q, at="_rings[1]", local=local, **kw)
    for j in range(3):
        a = 2 * math.pi * j / 3 + 1
        lo, hi = a + .16, a + 2 * math.pi / 3 - .16
        P = lambda u, r=.565, y=0.0: (math.sin(lerp(lo, hi, u)) * r, y, math.cos(lerp(lo, hi, u)) * r)
        add(k.sweep([P(i / 16) for i in range(17)], (0, 1, 0), k.chamfered(.046, .030, .007)), METAL_INK, color=flat("77758C"))
        for y in (-.024, .024):
            add(vm.tube([P(i / 16, .573, y) for i in range(17)], .0062, 3), METAL, color=flat(PLAT))
        for u in (.33, .67):
            ang = math.degrees(lerp(lo, hi, u))
            add(k.block(.040, .060, .044, .005), METAL, tr(*P(u)) @ rot(y=ang), flat=True, color=flat(ORCHID))
        for u in (0, 1):
            add(k.block(.030, .064, .052, .007), METAL_INK, tr(*P(u)) @ rot(y=math.degrees(lerp(lo, hi, u))), flat=True, color=flat(PLAT))
        add(vm.ellipsoid(.036, .036, .036, 10, 7), "core", tr(math.sin(a) * .565, 0, math.cos(a) * .565), ao=False)


# ------------------------------------------------------------------ skirts

def skirt_pt(deg, t, off=0.0):
    """A point on the robe, robe space: deg round her (0 front, 90 her left), t from waist to hem."""
    a = math.radians(deg)
    q = t ** .95
    f = (math.cos(a * 11 + .6) + .45 * math.cos(a * 5 + 1.9)) * .0150 * t ** 1.1
    rx, rz = .186 + .186 * q + f + off, .144 + .198 * q + f + off
    return Vector((math.sin(a) * rx, .08 - .955 * t - .030 * t * max(0, -math.cos(a)), math.cos(a) * rz))


def skirt(b, thighs):
    robe = b.bone("robe")

    def rule(co):
        low = smoothstep(-.12, -.65, co[1]) * .25
        left = smoothstep(-.12, .12, co[0])
        return {q: w for q, w in {robe: 1 - low, thighs[0]: low * left, thighs[1]: low * (1 - left)}.items() if w > 0}
    # The robe parts down the front and swings wide at the hem.
    a0 = lambda t: lerp(9, 37, t ** .9)
    at = lambda u, t, off=0.0: skirt_pt(lerp(a0(t), 360 - a0(t), u), t, off)
    cols, rows = 44, 10
    g = [[at(i / cols, j / (rows - 1)) for j in range(rows)] for i in range(cols + 1)]
    out, _ = k.shell(g, .012)
    _, lin = k.shell([[c[j] for j in (0, 3, 6, 9)] for c in g[::2]], .012)

    def dye(co):
        c0 = k.srgb(ROBE_DK) + (k.srgb(ROBE) - k.srgb(ROBE_DK)) * smoothstep(.05, -.35, co[1])
        return tuple(c0 + (k.srgb(ROBE_DK) - c0) * smoothstep(-.55, -.86, co[1]))
    b.add(out, CLOTH, rule, at="robe", color=dye)
    b.add(lin, PLAIN, rule, at="robe", color=flat(ORCHID))
    # Platinum border, the team line over the hem, and orbits stitched above it.
    border = [at(0, t, .003) for t in np.linspace(0, .93, 7)] + [at(i / 44, .988, .003) for i in range(45)] + [at(1, t, .003) for t in np.linspace(.93, 0, 7)]
    b.add(vm.tube(border, .0115, 4), METAL, rule, at="robe", color=flat(PLAT))
    b.add(k.sweep([at(lerp(.012, .988, i / 44), .935, .003) for i in range(45)], (0, 1, 0), k.ring_pts(.019, .010, 4)), "team", rule, at="robe", ao=False)
    for amp, t0, ph, w, c in ((.085, .765, .0, 2.5, LILAC), (.075, .765, 1.9, 2.5, ORCHID)):
        f = lambda u: at(u, t0 + amp * math.sin(2 * math.pi * w * u + ph), .004)
        b.add(vm.tube([f(lerp(.02, .98, i / 48)) for i in range(49)], .0060, 3), PLAIN, rule, at="robe", color=flat(c))
        for u in (.08, .29, .50, .71, .92):
            b.add(vm.ellipsoid(.0165, .0165, .0165, 6, 4), METAL, rule, at="robe", local=tr(*f(u)), color=flat(PLAT if c == LILAC else LILAC))
    # The underskirt: a strip of night sky with an orbit chart on it.
    U = lambda x, t, off=0.0: skirt_pt(x * lerp(26, 50, t), t * .975, -.030 + off)
    night = [[U(i / 10 * 2 - 1, j / 7) for j in range(8)] for i in range(11)]
    u, _ = k.shell(night, .008)

    def sky(co):
        t = smoothstep(-.30, -.90, co[1])
        return tuple(k.srgb(NIGHT) * (1 - t) + k.srgb(NIGHT_LT) * t)
    b.add(u, CLOTH, rule, at="robe", color=sky)
    b.add(k.sweep([U(lerp(-.95, .95, i / 14), .972, .003) for i in range(15)], (0, 1, 0), k.ring_pts(.014, .008, 4)), METAL, rule, at="robe", color=flat(PLAT))
    for r, t0 in ((.055, .52), (.100, .52), (.150, .52)):
        loop = [U(1.0 * r * 5.2 * math.cos(2 * math.pi * i / 24) / 1.5, t0 + r * 1.35 * math.sin(2 * math.pi * i / 24), .004) for i in range(24)]
        b.add(k.sweep(loop, (0, 0, 1), k.ring_pts(.0055, .0045, 3), close=True), PLAIN, rule, at="robe", color=flat(LILAC))
    b.add(vm.ellipsoid(.022, .022, .010, 10, 6), "tint", rule, at="robe", local=tr(*U(0, .52, .005)), ao=False)
    rng = np.random.default_rng(11)
    for i in range(14):
        x, t = rng.uniform(-.55, .55), lerp(.14, .92, (i + .5) / 14)
        s = rng.uniform(.6, 1.3)
        p = U(x, t, .004)
        b.add(k.bar(.0105 * s, .0105 * s, .005), PLAIN, rule, at="robe", local=k.place(p, (p.x, .1, p.z)) @ rot(z=45), flat=True, color=flat("F2ECFF"), ao=False)


def sash(b):
    """Two sash tails off the knot on her left hip."""
    q = b.bone("_sash")
    b.add(vm.ellipsoid(.034, .040, .034, 10, 7), CLOTH, q, at="_sash", color=flat(ORCHID))
    for x, ln, w0, w1, turn, lift in ((.0, .50, .060, .110, 0, .0), (.012, .36, .055, .090, -26, .010)):
        g = []
        for i in range(7):
            u = i / 6 * 2 - 1
            g.append([(u * lerp(w0, w1, t) * .5 + .04 * t * t, -t * ln * (1 + .13 * u), math.cos(u * 4.2) * .012 * (.4 + .6 * t) + math.sin(t * 5) * .010 + .185 * t * ln / .5)
                      for t in [j / 8 for j in range(9)]])
        m = tr(x + .014, -.012, lift) @ rot(y=72 + turn)
        face, back = k.shell(g, .008)
        b.add(face, CLOTH, q, at="_sash", local=m, color=k.fade("6E3A88", ORCHID, -.40, 0, 1))
        b.add(back, PLAIN, q, at="_sash", local=m, color=flat(ORCHID_DK))
        b.add(vm.tube([Vector(c[-1]) + Vector((0, .008, 0)) for c in g], .0085, 5), METAL, q, at="_sash", local=m, color=flat(PLAT))


def jar(b):
    """A spare jar on her right hip: something else for the core to eat."""
    q = b.bone("_jar")
    m = tr(-.030, -.145, 0)
    b.add(vm.tube([(0, .020, .018), (-.022, -.030, .030), (-.030, -.070, .034)], .008, 5), PLAIN, q, at="_jar", color=flat(BLACK))
    b.add(vm.tube([(0, .020, -.018), (-.022, -.030, -.030), (-.030, -.070, -.034)], .008, 5), PLAIN, q, at="_jar", color=flat(BLACK))
    for y, y1 in ((.052, 1), (-.052, -1)):
        b.add(vm.lathe([(.030, -.020), (.044, -.018), (.048, .006), (.040, .018), (.020, .022)], 12), METAL_INK, q, at="_jar", local=m @ tr(0, y, 0) @ rot(x=0 if y1 > 0 else 180), flat=True, color=flat(PLAT_DK))
    b.add(vm.cylinder(.034, .034, .080, 12), "tint", q, at="_jar", local=m @ tr(0, -.040, 0), ao=False)
    for i in range(4):
        a = math.pi / 2 * i + .78
        b.add(vm.tube([(math.sin(a) * .040, y, math.cos(a) * .040) for y in (-.045, .045)], .006, 5), METAL, q, at="_jar", local=m, color=flat(PLAT))


# ------------------------------------------------------------------ limbs

def leg(b, name):
    thigh, shin = b.leg(name, -.50, -.94)
    knee = vm.split(thigh, shin, -.50, .13)
    b.add(vm.loft([(.02, .070, .076, 2.2), (-.44, .058, .062, 2.2), (-.50, .058, .062, 2.2), (-.70, .052, .056, 2.2)], 9, cap0=0, cap1=None), PLAIN, knee, at=name, color=flat(BLACK))
    k.boot(b, name, shin, -.98, "rgb:34333F+ink", sole="rgb:1B1A24+ink", w=.80, length=.92, top=.34, segs=14)
    b.add(vm.sphere_patch(.064, -88, 88, 4, 78, 10, 4, ry=.050, rz=.086, center=(0, -.958, .088)), METAL, shin, at=name, color=flat(PLAT))


def cage_hand(b, h, hand, side, mat):
    """A gloved hand closed like a claw round the ball of light it fires."""
    c = Vector((0, -.082, .004))
    b.add(vm.loft([(.035, .030, .032, 2), (.0, .034, .038, 2.2), (-.028, .038, .044, 2.4), (-.044, .030, .036, 2.4)], 10, cap0=0, cap1=0), CLOTH, h, at=hand, color=flat(GLOVE))
    b.add(vm.ellipsoid(.047, .047, .047, 12, 8), mat, h, at=hand, local=tr(*c), ao=False)
    out = 0 if side > 0 else 180
    for deg, r, ln in ((-68, .0105, .92), (-24, .0115, 1.04), (20, .0115, 1.0), (64, .0100, .86), (165, .0125, .84)):
        a = math.radians(out + deg * (1 if side > 0 else -1))
        d = Vector((math.cos(a), 0, math.sin(a)))
        pts = [d * .028 + Vector((0, -.022, .002)), d * .064 + Vector((0, -.048 * ln, .003)), d * .072 + Vector((0, -.092 * ln, .004)), d * .060 + Vector((0, -.130 * ln, .004)), d * .040 + Vector((0, -.152 * ln, .004))]
        b.add(vm.tube(pts, r, 5, [r * 1.05, r * 1.05, r, r * .9, r * .5]), PLAIN, h, at=hand, color=flat(GLOVE))


def arm(b, name, hand, side, i):
    upper, fore = b.arm(name, -.32)
    elbow = vm.split(upper, fore, -.32, .12)
    # Loose sleeve, gathered into the gauntlet.
    loops = []
    for y, r, f in ((.03, .034, 0), (.0, .060, .001), (-.07, .070, .003), (-.14, .072, .004), (-.21, .076, .006), (-.28, .080, .008), (-.335, .074, .008), (-.38, .058, .004)):
        loops.append([(math.cos(a) * (r + f * math.cos(5 * a + y * 14)), y + .006 * math.sin(2 * a) * (y < -.1), math.sin(a) * (r + f * math.cos(5 * a + y * 14))) for a in [2 * math.pi * q / 13 for q in range(13)]])
    b.add(tube_skin(loops, cap0=True), CLOTH, elbow, at=name, color=k.fade(ROBE_DK, ROBE, -.36, -.12, 1))
    b.add(vm.band(-.186, -.160, .081, .081, 2, .012, 13), METAL, upper, at=name, color=flat(PLAT))
    # The gauntlet: a graphite barrel, a cuff that sweeps up past the elbow.
    b.add(vm.loft([(-.345, .058, .058, 2), (-.42, .058, .058, 2), (-.50, .052, .052, 2), (-.565, .046, .046, 2), (-.60, .046, .046, 2)], 12, cap0=0, cap1=0), CLOTH, fore, at=name, color=flat(GRAPHITE))
    g = []
    for q in range(17):
        a = 2 * math.pi * q / 16
        o = max(0.0, math.cos(a) * side)
        g.append([(math.cos(a) * r, y + t * (.075 * o ** 3 - .030 * (1 - o)), math.sin(a) * r) for y, r, t in ((-.440, .062, 0), (-.395, .070, .2), (-.350, .084, .6), (-.315, .101, 1.0))])
    cuff, lin = k.shell(g, .010)
    b.add(cuff, METAL_INK, fore, at=name, color=flat(PLAT))
    b.add(lin, PLAIN, fore, at=name, color=flat(ORCHID_DK))
    # Accelerator coils down to the wrist: orchid, light, orchid; then the team ring.
    mat = "var:_gaunt_mats[%d]" % i
    for y, r, role, c in ((-.462, .062, METAL, ORCHID), (-.490, .056, mat, None), (-.518, .058, METAL, ORCHID)):
        b.add(vm.torus(r, .0105 if c else .010, 14, 4), role, fore, at=name, local=tr(0, y, 0), color=flat(c) if c else None, ao=c is not None)
    b.add(vm.lathe([(.046, -.600), (.066, -.596), (.070, -.575), (.064, -.548), (.048, -.544)], 14, False, False), METAL_INK, fore, at=name, color=flat(PLAT))
    b.add(vm.torus(.069, .0100, 16, 4), "team", fore, at=name, local=tr(0, -.572, 0), ao=False)
    # A rail down the back of the forearm.
    b.add(k.block(.020, .150, .030, .005), METAL, fore, at=name, local=tr(.068 * side, -.470, 0) @ rot(z=-5 * side), flat=True, color=flat(PLAT_DK))
    cage_hand(b, b.bone(hand), hand, side, mat)


def build(b: vm.Build):
    hips, torso = b.bone("hips"), b.bone("torso")
    thighs = [b.leg(n, -.50, -.94)[0] for n in ("leg_l", "leg_r")]
    skirt(b, thighs)
    body(b, hips, torso)
    leg(b, "leg_l")
    leg(b, "leg_r")
    galaxy(b, torso)
    arm(b, "arm_l", "hand_l", 1, 0)
    arm(b, "arm_r", "hand_r", -1, 1)
    mantle(b, torso, [b.arm(n, -.32)[0] for n in ("arm_l", "arm_r")])
    rig(b, torso)
    sash(b)
    jar(b)
    head(b)
    rings(b)
    lance(b)
