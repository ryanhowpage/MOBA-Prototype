"""Roche, The Tidal Limit (Enchanter, Ouros): a salvage-ring pilot who wears
the moon she flew through.

Made by Opus 5.6 (Dec 2026): a sealed helmet plated like a small cratered
moon, whose crown is breaking up and drifting off in shards with tide light
under it; a round black visor with one lit crescent, like a moon at its first
phase; a slim graphite flight suit under moon-gray plates and a tow harness; a
tide gauge on the chest and a power scoop on the back that fill with light as
her Tidal Mass grows; sea-glass cloth with wave hems; a netted moonstone on
the right hip. The broken ring round her waist is moon crust with light in
its fracture faces, and one torn hull plate among the rock.
"""

import math

import numpy as np
import vm
from vm import Vector, lerp, rot, smoothstep, tr
from voyagers import o6kit as k

# One white role per kind of surface; the paint is per vertex.
MATTE = "rgb:FFFFFF+ink"
PLAIN = "rgb:FFFFFF"
METAL = "rgb:FFFFFF+metal"
SUIT = "hull+ink"
TIDE = "var:_chip_mat"
VISOR = "var:_visor_mat"

MOON, MARIA, PIT = "CDD1DA", "9BA2B2", "6E7588"
DARK, RIB = "262B3A", "343B4E"
SILVER, STEEL = "D5DAE4", "8C95A8"
STRAP, STRAP_DARK = "C08A4E", "7E5733"
PALE, SEA, DEEP = "BFE3DD", "5FA39F", "23484F"

BODY = k.Skin([(.700, .086, .080), (.660, .130, .100), (.600, .178, .122), (.520, .184, .134), (.420, .164, .126), (.320, .141, .110),
               (.240, .137, .104), (.160, .148, .110), (.060, .160, .118)], 2.5)


def C(h):
    c = tuple(k.srgb(h))
    return lambda co: c


def moon(co):
    """Moon paint: bright highlands, gray seas."""
    x, y, z = co
    n = math.sin(x * 23 + 1.3) * math.sin(y * 19 + .4) + .7 * math.sin(z * 27 + x * 11) + .4 * math.sin(y * 47 + z * 31)
    t = smoothstep(.25, .95, n) * .75
    a, b = k.srgb(MOON), k.srgb(MARIA)
    return tuple(a + (b - a) * t)


# ---------------------------------------------------------------- moon crust

def basis(d):
    d = Vector(d).normalized()
    u = Vector((0, 1, 0)).cross(d)
    u = u.normalized() if u.length > .05 else Vector((1, 0, 0))
    return d, u, d.cross(u)


def crust(seeds, i, r0, r1, gap, drift=0.0, tilt=0.0, shrink=1.0):
    """The curved plate round seed i: its share of a sphere (radii r0..r1)
    split between all `seeds`, `gap` short of its neighbors, moved out by
    `drift` and tipped by `tilt` degrees."""
    d, u, v = basis(seeds[i])
    poly = [(-1.3, -1.3), (1.3, -1.3), (1.3, 1.3), (-1.3, 1.3)]
    for j, s in enumerate(seeds):
        if j == i:
            continue
        n = (d - Vector(s).normalized()).normalized()
        a, b, c = n.dot(u), n.dot(v), n.dot(d) - gap
        out = []
        for p, q in zip(poly, poly[1:] + poly[:1]):
            fp, fq = a * p[0] + b * p[1] + c, a * q[0] + b * q[1] + c
            if fp >= 0:
                out.append(p)
            if (fp >= 0) != (fq >= 0):
                t = fp / (fp - fq)
                out.append((lerp(p[0], q[0], t), lerp(p[1], q[1], t)))
        poly = out
    # Drop slivers, then a point in the middle of every edge.
    poly = [p for p, q in zip(poly, poly[1:] + poly[:1]) if math.hypot(p[0] - q[0], p[1] - q[1]) > .05]
    edge = []
    for p, q in zip(poly, poly[1:] + poly[:1]):
        edge += [p, ((p[0] + q[0]) / 2, (p[1] + q[1]) / 2)]
    cx, cy = (sum(p[a] for p in poly) / len(poly) for a in (0, 1))
    bm = vm.bmesh.new()

    def ring(f, r):
        return [bm.verts.new((d + u * lerp(cx, x, f * shrink) + v * lerp(cy, y, f * shrink)).normalized() * r) for x, y in edge]
    e = .010 / r1
    loops = [ring(.50, r1), ring(1 - 2.2 * e, r1), ring(1, r1 - .005), ring(1, r0)]
    n = len(edge)
    for a, b in zip(loops, loops[1:]):
        for q in range(n):
            bm.faces.new((a[q], a[(q + 1) % n], b[(q + 1) % n], b[q]))
    top = bm.verts.new((d + u * cx + v * cy).normalized() * r1)
    for q in range(n):
        bm.faces.new((loops[0][q], loops[0][(q + 1) % n], top))
    bm.faces.new(loops[-1])
    vm.bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    if drift or tilt:
        mid = d * r1
        vm.moved(bm, vm.tr(*(mid + d * drift)) @ vm.Matrix.Rotation(math.radians(tilt), 4, u + v * .6) @ vm.tr(*(-mid)))
    return bm


def crater(r):
    """A crater facing +Z: a raised rim round a shallow floor."""
    return vm.moved(vm.lathe([(r * 1.28, -.004), (r * .98, .0048), (r * .68, .0005)], 10, False, True), rot(x=90))


def pit(r):
    return lambda co: tuple(k.srgb(MOON if math.hypot(co[0], co[1]) > r * .80 else PIT))


# ---------------------------------------------------------------- helmet

HEAD = Vector((0, .018, -.004))


def disc(u, v, r):
    """A point on the helmet `u`, `v` degrees off straight ahead."""
    t, a = math.radians(math.hypot(u, v)), math.atan2(v, u)
    return HEAD + Vector((math.sin(t) * math.cos(a), math.sin(t) * math.sin(a), math.cos(t))) * r


def helmet(b):
    h = b.bone("head")
    at = tr(*HEAD)
    R = .194
    # The sealed inner helmet; the crust sits on it.
    b.add(vm.ellipsoid(.180, .180, .180, 20, 12), MATTE, h, at="head", local=at, color=C(DARK))
    broken = Vector((.42, .80, -.46)).normalized()
    seeds = [Vector((0, 0, 1))]
    for i in range(7):
        a = math.radians(360 / 7 * i + 12 + (0, 5, -4, 3, -5, 4, -2)[i])
        seeds.append(Vector((math.sin(math.radians(93)) * math.cos(a), math.sin(math.radians(93)) * math.sin(a), math.cos(math.radians(93)))))
    seeds += [Vector(p).normalized() for p in ((.55, .30, -.80), (-.62, .42, -.68), (-.70, -.35, -.65), (.0, -.10, -1.0), (.62, -.45, -.66), (-.05, -.75, -.68))]
    seeds += [Vector(p).normalized() for p in ((.10, .93, -.36), (.52, .82, -.20), (.22, .70, -.70), (.66, .62, -.46), (-.28, .82, -.52))]
    for i in range(1, len(seeds)):
        near = smoothstep(.70, .97, seeds[i].dot(broken))
        piece = crust(seeds, i, .176, R, .009 + .016 * near, .050 * near, (18 if i % 2 else -15) * near, 1.0 - .17 * near)
        b.add(piece, PLAIN, h, at="head", local=at, color=moon, flat=True, ao=False)
    # Tide light under the breaking crown, and loose crumbs over it.
    d, u, v = basis(broken)
    glow = vm.sphere_patch(.1835, -180, 180, 48, 90, 16, 4)
    m = vm.Matrix(((u.x, d.x, -v.x, 0), (u.y, d.y, -v.y, 0), (u.z, d.z, -v.z, 0), (0, 0, 0, 1)))
    b.add(glow, TIDE, h, at="head", local=at @ m, ao=False)
    for x, y, z, s in ((.02, .285, -.035, .018), (-.060, .262, .02, .012), (.055, .300, -.085, .012)):
        q = broken * y + u * x + v * z
        b.add(k.shard([(s * a, s * c * .8, s * e) for a, c, e in ((1, .2, 0), (-.8, .5, .3), (.1, -1, .4), (0, .2, 1), (-.1, .3, -1), (.3, 1, -.1))], 0),
              PLAIN, h, at="head", local=at @ tr(*q), color=C(MOON), flat=True, ao=False)
    # Craters on the whole plates.
    for deg, up, r in ((-78, 30, .030), (-104, 2, .019), (-62, 52, .016), (84, -6, .024), (118, 14, .017), (168, 4, .034), (-146, 24, .020), (-158, -14, .014), (140, -24, .022)):
        n = Vector((math.sin(math.radians(deg)) * math.cos(math.radians(up)), math.sin(math.radians(up)), math.cos(math.radians(deg)) * math.cos(math.radians(up))))
        b.add(crater(r), PLAIN, h, at="head", local=at @ k.place(n * (R - .001), n), color=pit(r), ao=False)

    # Visor: black glass in a silver frame, one lit crescent.
    rim = 49.0
    b.add(k.sweep([disc(rim * math.cos(a), rim * math.sin(a), R + .003) for a in [2 * math.pi * i / 28 for i in range(28)]], (0, 0, 1),
                  k.ring_pts(.0125, .0150, 6), close=True), METAL, h, at="head", color=C(SILVER))
    glass = vm.bmesh.new()
    loops = [[glass.verts.new(disc(t * math.cos(a), t * math.sin(a), R + .004 + .006 * (1 - (t / rim) ** 2))) for a in [2 * math.pi * i / 28 for i in range(28)]] for t in (rim, 36, 24, 12)]
    for p, q in zip(loops, loops[1:]):
        for i in range(28):
            glass.faces.new((p[i], p[(i + 1) % 28], q[(i + 1) % 28], q[i]))
    c = glass.verts.new(disc(0, 0, R + .010))
    for i in range(28):
        glass.faces.new((loops[-1][i], loops[-1][(i + 1) % 28], c))
    b.add(glass, METAL, h, at="head", color=C("121826"), ao=False)
    b.add(crescent(39, 38.0, 14.0, 38, R + .0125), VISOR, h, at="head", ao=False)
    # Stars and a cold glint across the dark of the glass.
    for u0, v0, s in ((-21, 15, 1.9), (-9, -20, 1.3), (-28, -7, 1.3), (-13, 27, 1.1)):
        b.add(patch([(u0 - s, v0), (u0, v0 - s), (u0 + s, v0), (u0, v0 + s)], R + .0125), VISOR, h, at="head", ao=False)

    # Ear hubs, one with a stub mast; a breather under the frame.
    for s in (-1, 1):
        e = tr(.180 * s, .012, -.012) @ rot(z=-90 * s)
        b.add(vm.cylinder(.052, .044, .034, 16, .007), MATTE, h, at="head", local=e, color=C(RIB))
        b.add(vm.lathe([(.040, .030), (.040, .038), (.030, .042), (.026, .036)], 16, False, False), METAL, h, at="head", local=e, color=C(SILVER))
        b.add(vm.cylinder(.024, .022, .006, 12), "team", h, at="head", local=e @ tr(0, .034, 0), ao=False)
    b.add(k.block(.110, .046, .050, .012, (.86, .9)), PLAIN, h, at="head", local=at @ tr(0, -.150, .128) @ rot(x=26), color=C(RIB), flat=True)
    for i in range(4):
        b.add(k.bar(.009, .030, .010), METAL, h, at="head", local=at @ tr(-.033 + .022 * i, -.150, .152) @ rot(x=26), color=C(SILVER), flat=True)
    b.add(vm.band(-.165, -.138, .124, .122, 2, .020, 22), METAL, h, at="head", color=C(STEEL))


def patch(uv, r):
    bm = vm.bmesh.new()
    f = bm.faces.new([bm.verts.new(disc(a, c, r)) for a, c in uv])
    f.normal_update()
    if f.normal.z < 0:
        f.normal_flip()
    return bm


def crescent(ro, ri, off, deg, r, segs=26):
    """A crescent on the visor, thickest toward `deg` (0 her left, 90 up)."""
    bm = vm.bmesh.new()
    rows = []
    for i in range(segs + 1):
        a = lerp(-1.80, 1.80, i / segs)
        inner = -off * math.cos(a) + math.sqrt(ri * ri - (off * math.sin(a)) ** 2)
        inner = min(inner, ro - .25)
        e = a + math.radians(deg)
        rows.append([bm.verts.new(disc(t * math.cos(e), t * math.sin(e), r)) for t in (ro, (ro + inner) / 2, inner)])
    for p, q in zip(rows, rows[1:]):
        for j in range(2):
            f = bm.faces.new((p[j], q[j], q[j + 1], p[j + 1]))
            f.normal_update()
            if f.normal.z < 0:
                f.normal_flip()
    return bm


# ---------------------------------------------------------------- body

def body(b, hips, torso):
    waist = vm.split(torso, hips, .14, .14)
    b.add(vm.loft([(-.125, .118, .092, 2.6, 0, .004), (-.04, .164, .118, 2.7), (.07, .163, .120, 2.7), (.12, .152, .112, 2.7)], 20, cap0=.35, cap1=None), SUIT, hips, at="hips")
    b.add(BODY.mesh(22, cap0=.25), SUIT, waist, at="torso")
    # Ribbed waist.
    for i in range(3):
        y = .268 + i * .032
        rx, rz = BODY.section(y)
        b.add(vm.band(y - .009, y + .009, rx + .006, rz + .006, 2.5, .012, 18), PLAIN, waist, at="torso", color=C(DARK))

    # Chest and back plates in moon paint, with a cut hem and a center line.
    ys = [.628, .585, .52, .45, .395, .362]
    for back in (0, 180):
        ang = [38, 52, 60, 56, 40, 20]
        plate, _ = BODY.sheet([back - a for a in ang], [back + a for a in ang], ys, .013, .020, 11)
        b.add(plate, MATTE, torso, at="torso", color=moon)
        edge = [BODY.around(back + s * a, y, .014)[0] for s, rows in ((-1, list(zip(ang, ys))), (1, list(zip(ang, ys))[::-1])) for a, y in rows]
        b.add(vm.tube(edge, .0060, 5), METAL, torso, at="torso", color=C(SILVER))
    for deg, y, r in ((-34, .570, .018), (-44, .455, .012), (40, .425, .015)):
        p, n = BODY.around(deg, y, .013)
        b.add(crater(r), PLAIN, torso, at="torso", local=k.place(p, n), color=pit(r), ao=False)

    # The tide gauge: a round glass, half full of light.
    p, n = BODY.around(0, .495, .012)
    g = k.place(p, n)
    b.add(vm.lathe([(.050, -.006), (.066, -.006), (.068, .010), (.060, .020), (.052, .018), (.050, .008)], 24, False, False), METAL, torso, at="torso", local=g @ rot(x=90), color=C(SILVER))
    b.add(vm.cylinder(.052, .052, .010, 20), PLAIN, torso, at="torso", local=g @ rot(x=90), color=C("121826"), ao=False)
    water = [(.046 * math.cos(a), .046 * math.sin(a)) for a in [math.radians(lerp(174, 366, i / 12)) for i in range(13)]]
    water += [(lerp(.036, -.036, i / 6), .006 + .007 * math.sin(i * 1.9 + .6)) for i in range(7)]
    b.add(vm.slab(water, .006, 0), TIDE, torso, at="torso", local=g @ tr(0, 0, .013), ao=False)
    for a in (35, 62, 90, 118, 145):
        q = math.radians(a)
        b.add(k.bar(.004, .010, .004), METAL, torso, at="torso", local=g @ tr(.040 * math.cos(q), .040 * math.sin(q), .013) @ rot(z=a - 90), color=C(SILVER), ao=False, flat=True)

    # Tow harness: two webbing straps with buckles, and a sternum strap.
    for s in (-1, 1):
        for back in (False, True):
            pts, nrm = [], []
            for i in range(9):
                t = i / 8
                q, m = BODY.on(s * lerp(.112, .094, t), lerp(.655, .245, t), .024, back)
                pts.append(q)
                nrm.append(m)
            b.add(vm.ribbon(pts, nrm, .036, .010), PLAIN, waist, at="torso", color=C(STRAP))
        q, m = BODY.on(s * .098, .395, .030)
        b.add(k.block(.050, .040, .014, .004), METAL, torso, at="torso", local=k.place(q, m), color=C(STEEL), flat=True)
        b.add(k.bar(.026, .008, .018), PLAIN, torso, at="torso", local=k.place(q, m), color=C(DARK), flat=True)
        # Strap over the shoulder.
        b.add(vm.ribbon([(s * .112, .632, .118), (s * .114, .690, .070), (s * .114, .702, 0), (s * .114, .690, -.070), (s * .112, .632, -.118)],
                        [(0, .5, 1), (0, 1, .5), (0, 1, 0), (0, 1, -.5), (0, .5, -1)], .036, .012), PLAIN, torso, at="torso", color=C(STRAP))

    # Belt: team light all the way round between silver rails, a crescent buckle.
    b.add(vm.band(.196, .232, .163, .126, 2.5, .022, 22), "team", waist, at="torso", ao=False)
    for y in (.190, .238):
        b.add(vm.band(y - .007, y + .007, .167, .130, 2.5, .026, 22), METAL, waist, at="torso", color=C(SILVER))
    b.add(vm.cylinder(.047, .047, .016, 16, .004), PLAIN, waist, at="torso", local=tr(0, .214, .122) @ rot(x=90), color=C(DARK))
    b.add(sigil(.036, .012), METAL, waist, at="torso", local=tr(-.004, .214, .141) @ rot(z=-35), color=C(SILVER), flat=True)

    # Rolled cowl of sea-glass cloth under the helmet.
    for y, rx, rz, w, ph, col in ((.628, .176, .148, .038, 0.0, SEA), (.672, .162, .146, .032, 1.4, PALE)):
        def roll(co, y=y, rx=rx, rz=rz, w=w, ph=ph):
            a = math.atan2(co.x, co.z)
            f = 1 + .16 * math.sin(a * 5 + ph + co.y * 25) + .07 * math.sin(a * 11 + ph)
            out = (math.hypot(co.x, co.z) - 1) * f
            return Vector((math.sin(a) * (rx + out), y + co.y * f + .012 * math.sin(a * 2 + ph) - .026 * math.cos(a), math.cos(a) * (rz + out) + .004))
        b.add(vm.deform(vm.torus(1.0, w, 26, 7), roll), MATTE, torso, at="torso", color=C(col))


def sigil(r, depth, fat=.42):
    """A crescent moon, flat, facing +Z, open to +X."""
    out = [(r * math.cos(a), r * math.sin(a)) for a in [math.radians(lerp(52, 308, i / 14)) for i in range(15)]]
    inner = [(r * fat + r * .80 * math.cos(a), r * .80 * math.sin(a)) for a in [math.radians(lerp(284, 76, i / 10)) for i in range(11)]]
    return vm.slab(out + inner, depth, .0015, 1)


def pack(b, torso):
    """The scoop that catches loose power, its two flasks and a team bar."""
    m = tr(0, .485, -.196)
    b.add(vm.rbox(.215, .290, .100, .30, 2), MATTE, torso, at="torso", local=m, color=C(RIB))
    for y in (-.118, .118):
        b.add(k.block(.224, .024, .108, .005), METAL, torso, at="torso", local=m @ tr(0, y, 0), color=C(STEEL), flat=True)
    q = m @ tr(0, -.004, -.048) @ rot(x=-90)
    b.add(vm.lathe([(.078, -.004), (.098, -.004), (.101, .016), (.090, .032), (.080, .030), (.074, .006)], 24, False, False), METAL, torso, at="torso", local=q, color=C(SILVER))
    b.add(vm.cylinder(.080, .080, .008, 20), PLAIN, torso, at="torso", local=q, color=C("121826"), ao=False)
    # A whirlpool of tide light: three arms winding into the middle.
    for i in range(3):
        arm = []
        for j in range(9):
            t = j / 8
            a = 2 * math.pi * i / 3 + t * 2.7
            arm.append((lerp(.070, .012, t) * math.cos(a), .014, lerp(.070, .012, t) * math.sin(a)))
        b.add(vm.tube(arm, .008, 5, [lerp(.0035, .0100, math.sin(math.pi * (.15 + .75 * j / 8))) for j in range(9)]), TIDE, torso, at="torso", local=q, ao=False)
    b.add(vm.ellipsoid(.014, .012, .014, 10, 6), METAL, torso, at="torso", local=q @ tr(0, .014, 0), color=C(SILVER))
    # Team bar on top, seen from the game camera.
    b.add(k.block(.150, .030, .070, .008), "team", torso, at="torso", local=m @ tr(0, .152, -.004), ao=False, flat=True)
    for s in (-1, 1):
        t = m @ tr(.136 * s, -.120, .004)
        b.add(vm.lathe([(.018, 0), (.032, .012), (.032, .058)], 10, True, True), METAL, torso, at="torso", local=t, color=C(SILVER))
        b.add(vm.cylinder(.026, .026, .100, 10), TIDE, torso, at="torso", local=t @ tr(0, .058, 0), ao=False)
        b.add(vm.lathe([(.032, .158), (.032, .212), (.018, .232), (.012, .234), (.012, .252)], 10, True, True), METAL, torso, at="torso", local=t, color=C(SILVER))
        for a in (45, 135, 225, 315):
            e = math.radians(a)
            b.add(k.bar(.007, .104, .007), METAL, torso, at="torso", local=t @ tr(.030 * math.cos(e), .108, .030 * math.sin(e)), color=C(STEEL), flat=True)
        b.add(vm.tube([(.136 * s, .612, -.192), (.140 * s, .655, -.180), (.095 * s, .672, -.150), (.050 * s, .655, -.150)], .011, 6), PLAIN, torso, at="torso", color=C(DARK))


# ---------------------------------------------------------------- limbs

def leg(b, name, side):
    thigh, shin = b.leg(name, -.44, -.80)
    knee = vm.split(thigh, shin, -.44, .13)
    b.add(vm.loft([(.07, .076, .080, 2.3), (-.05, .086, .092, 2.3), (-.16, .082, .088, 2.3), (-.30, .069, .075, 2.3), (-.40, .060, .066, 2.3), (-.44, .059, .064, 2.3),
                   (-.50, .060, .066, 2.3, 0, -.003), (-.58, .058, .066, 2.3, 0, -.006), (-.66, .050, .056, 2.3)], 14, cap0=.5, cap1=None), SUIT, knee, at=name)
    for i in range(2):
        b.add(vm.band(-.418 - i * .034, -.400 - i * .034, .066, .071, 2.3, .012, 12), PLAIN, knee, at=name, color=C(DARK))
    # Hip plate on the outside of the thigh.
    sk = k.Skin([(.03, .084, .088), (-.05, .088, .094), (-.16, .084, .090), (-.27, .074, .080)], 2.3)
    plate, _ = sk.sheet([90 * side - a for a in (30, 50, 48, 22)], [90 * side + a for a in (30, 44, 40, 14)], [.025, -.045, -.150, -.225], .016, .014, 7)
    b.add(plate, MATTE, thigh, at=name, color=moon)
    p, n = sk.around(90 * side + 4, -.075, .017)
    b.add(crater(.018), PLAIN, thigh, at=name, local=k.place(p, n), color=pit(.018), ao=False)
    # Knee cap, shin plate.
    b.add(vm.ellipsoid(.056, .066, .030, 10, 7), MATTE, vm.split(thigh, shin, -.44, .05), at=name, local=tr(0, -.436, .058), color=C(MOON))
    b.add(crater(.017), PLAIN, vm.split(thigh, shin, -.44, .05), at=name, local=tr(0, -.436, .087), color=pit(.017), ao=False)
    shn = k.Skin([(-.49, .060, .066), (-.58, .058, .064), (-.68, .054, .062), (-.74, .056, .066)], 2.3)
    plate, _ = shn.sheet([-44, -62, -60, -40], [44, 62, 60, 40], [-.500, -.545, -.640, -.725], .012, .012, 8)
    b.add(plate, MATTE, shin, at=name, color=moon)
    b.add(vm.tube([shn.around(0, y, .015)[0] for y in (-.510, -.57, -.64, -.715)], .007, 5), METAL, shin, at=name, color=C(SILVER))
    # Magnet boots: dark leather, silver welt, a strap.
    k.boot(b, name, shin, -.88, SUIT, sole="rgb:FFFFFF+metal", w=.86, length=.86, top=.200, shaft=.98, segs=14)
    b.add(vm.sphere_patch(.0655, -84, 84, 10, 78, 9, 4, ry=.050, rz=.0745, center=(0, -.858, .088)), MATTE, shin, at=name, color=C(MOON))
    b.add(vm.band(-.700, -.676, .069, .074, 2.3, .014, 16), PLAIN, shin, at=name, color=C(STRAP))
    b.add(vm.band(-.790, -.768, .062, .084, 2.4, .012, 14, cz=.008), PLAIN, shin, at=name, color=C(STRAP))
    if side < 0:
        # The strap that steadies the net on her right hip.
        b.add(vm.band(-.262, -.236, .080, .086, 2.3, .010, 16), PLAIN, thigh, at=name, color=C(STRAP))


def arm(b, name, side):
    upper, fore = b.arm(name, -.27)
    elbow = vm.split(upper, fore, -.27, .12)
    b.add(vm.loft([(.050, .046, .046, 2), (.02, .066, .066, 2.1), (-.04, .068, .068, 2.1), (-.13, .060, .060, 2.1), (-.22, .053, .053, 2.1), (-.27, .050, .050, 2.1),
                   (-.33, .053, .053, 2.1), (-.53, .036, .038, 2.1)], 12, cap0=.6, cap1=.2), SUIT, elbow, at=name)
    for i in range(2):
        b.add(vm.band(-.250 - i * .032, -.232 - i * .032, .058, .058, 2.1, .010, 12), PLAIN, elbow, at=name, color=C(DARK))
    # Shoulder: half a little moon, team light under its rim.
    s = 1.0 if side > 0 else .90
    cap = [(-.052, .070, .070, 2), (-.056, .094, .094, 2), (-.030, .101, .101, 2), (.012, .094, .094, 2), (.046, .072, .072, 2), (.066, .040, .040, 2)]
    place = tr(.012 * side, .012, 0) @ rot(z=14 * side) @ vm.scl(s, s, s)
    b.add(vm.loft(cap, 18, cap0=.0, cap1=.25), MATTE, upper, at=name, local=place, color=moon)
    b.add(vm.torus(.0965, .0085, 20, 4), "team", upper, at=name, local=place @ tr(0, -.062, 0), ao=False)
    for deg, up, r in ((62, 26, .024), (128, 42, .015), (20, 50, .013), (100, 4, .012)):
        d = Vector((math.sin(math.radians(deg)) * math.cos(math.radians(up)) * side, math.sin(math.radians(up)), math.cos(math.radians(deg)) * math.cos(math.radians(up))))
        o, hit = Vector((0, -.030, 0)), .0
        for i in range(60):
            q = o + d * hit
            if q.y > .070 or math.hypot(q.x, q.z) > float(np.interp(q.y, [c[0] for c in cap[1:]], [c[1] for c in cap[1:]])):
                break
            hit += .002
        n = (d + Vector((0, .15, 0))).normalized()
        b.add(crater(r), PLAIN, upper, at=name, local=place @ k.place(o + d * (hit - .002), n), color=pit(r), ao=False)
    b.add(vm.band(-.168, -.146, .068, .068, 2.1, .010, 12), PLAIN, upper, at=name, color=C(STRAP))
    # Silver bracers that carry the stolen light.
    b.add(vm.lathe([(.046, -.512), (.058, -.508), (.062, -.480), (.070, -.400), (.076, -.366), (.070, -.356), (.054, -.358)], 16, False, False), MATTE, fore, at=name, color=C(MOON))
    for y, r in ((-.500, .0610), (-.366, .0770)):
        b.add(vm.torus(r, .0075, 16, 4), METAL, fore, at=name, local=tr(0, y, 0), color=C(SILVER))
    b.add(vm.band(-.452, -.430, .0705, .0705, 2, .010, 18), TIDE, fore, at=name, ao=False)
    for y in (-.460, -.422):
        b.add(vm.torus(.0685, .0050, 14, 3), METAL, fore, at=name, local=tr(0, y, 0), color=C(STEEL))
    b.add(vm.moved(k.open_hand(side, .9, 1.06), tr(0, -.520, .002)), MATTE, fore, at=name, color=C(RIB))
    b.add(k.block(.014, .050, .062, .005), PLAIN, fore, at=name, local=tr(.026 * side, -.572, .004), color=C(MOON), flat=True)


# ---------------------------------------------------------------- cloth, salvage

def wave_strip(fn, t, u0, u1, amp, waves, w, n=20):
    """A line of waves sewn on a cloth given by fn(u, t)."""
    pts = []
    for i in range(n + 1):
        s = i / n
        pts.append(fn(lerp(u0, u1, s), t + amp * math.sin(s * waves * 2 * math.pi), .005))
    return k.sweep(pts, (0, 1, .1), k.ring_pts(w, .0045, 4))


def cloths(b, hips, thighs):
    tab, tl, tr_ = b.bone("_tabard"), b.bone("_tail_l"), b.bone("_tail_r")

    def tab_rule(co):
        low = smoothstep(.10, -.30, co[1]) * .50
        left = smoothstep(-.10, .10, co[0])
        return {tab: 1 - low, thighs[0]: low * left, thighs[1]: low * (1 - left)}

    def front(u, t, off=0.0):
        y = lerp(.200, -.400, t) - .045 * t * (1 - abs(u)) * smoothstep(.6, 1, t)
        w = lerp(.082, .112, t)
        z = lerp(.136, .150, smoothstep(0, .35, t)) + .012 * math.cos(u * 7.5) * t ** .8 - .016 * u * u + .018 * t + off
        return (u * w, y, z)
    rows = [[front(lerp(-1, 1, i / 12), j / 9) for j in range(10)] for i in range(13)]
    out, _ = k.shell(rows, .009)
    _, lining = k.shell([c[::3] for c in rows[::2]], .009)
    b.add(out, MATTE, tab_rule, at="torso", color=C(PALE))
    b.add(lining, PLAIN, tab_rule, at="torso", color=C(DEEP))
    for s in (-1, 1):
        b.add(vm.tube([front(s * .97, j / 9 * .985, .002) for j in range(10)], .0065, 5), METAL, tab_rule, at="torso", color=C(SILVER))
    b.add(wave_strip(front, .965, -.95, .95, .0, 1, .010, 12), METAL, tab_rule, at="torso", color=C(SILVER))
    for t, col in ((.79, '3D8A88'), (.87, '3D8A88')):
        b.add(wave_strip(front, t, -.90, .90, .015, 1.5, .0105, 16), PLAIN, tab_rule, at="torso", color=C(col))
    b.add(sigil(.050, .010), PLAIN, tab_rule, at="torso", local=tr(-.006, -.055, .183) @ rot(z=-35, x=-2), color=C("3D7F80"), flat=True)

    # Two long tails behind, like water running off.
    for s, bone, th in ((1, tl, thighs[0]), (-1, tr_, thighs[1])):
        def rule(co, bone=bone, th=th):
            low = smoothstep(.10, -.35, co[1]) * .35
            return {bone: 1 - low, th: low}

        def tail(u, t, off=0.0, s=s):
            # u: 0 at the spine, 1 at the hip.
            a = math.radians(lerp(176 - 8 * t, 98 + 12 * t, u))
            fold = .015 * math.cos(u * 11 + .5) * t ** .8
            r = .012 + fold + off
            rx, rz = lerp(.160, .215, t ** .8) + r, lerp(.126, .245, t ** .9) + r
            y = lerp(.200, -.50 + .20 * u ** 1.3, t)
            return (s * math.sin(a) * rx, y, math.cos(a) * rz)
        rows = [[tail(i / 10, j / 9) for j in range(10)] for i in range(11)]
        out, _ = k.shell(rows, .009)
        _, lining = k.shell([c[::3] for c in rows[::2]], .009)
        b.add(out, MATTE, rule, at="torso", color=C(SEA))
        b.add(lining, PLAIN, rule, at="torso", color=C(DEEP))
        for u in (.01, .99):
            b.add(vm.tube([tail(u, j / 9 * .985, .003) for j in range(10)], .0060, 5), METAL, rule, at="torso", color=C(SILVER))
        b.add(wave_strip(tail, .970, .03, .97, .0, 1, .010, 12), METAL, rule, at="torso", color=C(SILVER))
        for t in (.80, .87):
            b.add(wave_strip(tail, t, .05, .95, .018, 2, .0090, 16), PLAIN, rule, at="torso", color=C(PALE))


def salvage(b, torso):
    """A moonstone in a net on the right hip; a tow line reel on the left."""
    n = b.bone("_haul")
    b.add(vm.tube([(0, .004, 0), (-.004, -.040, 0), (0, -.062, 0)], .006, 5), METAL, n, at="_haul", color=C(STEEL))
    c = tr(0, -.125, 0)
    b.add(stone(3, .046, .056, .044, 7, 5), TIDE, n, at="_haul", local=c, ao=False)
    for a in range(0, 180, 45):
        ring = [(.054 * math.cos(q), .066 * math.sin(q), 0) for q in [2 * math.pi * i / 12 for i in range(12)]]
        b.add(k.sweep(ring, (0, 0, 1), k.ring_pts(.0065, .0045, 4), close=True), PLAIN, n, at="_haul", local=c @ rot(y=a), color=C(STRAP))
    b.add(vm.torus(.054, .006, 14, 4), PLAIN, n, at="_haul", local=c, color=C(STRAP_DARK))
    b.add(vm.cylinder(.018, .012, .020, 8), METAL, n, at="_haul", local=tr(0, -.070, 0), color=C(SILVER))
    r = tr(.176, .165, -.010) @ rot(z=90)
    b.add(vm.lathe([(.022, -.026), (.030, -.018), (.026, -.010), (.031, 0), (.026, .010), (.030, .018), (.022, .026)], 12), PLAIN, torso, at="hips", local=r, color=C(STRAP))
    for y in (-.030, .022):
        b.add(vm.cylinder(.042, .042, .010, 14, .003), METAL, torso, at="hips", local=r @ tr(0, y, 0), color=C(STEEL))


def stone(seed, rx, ry, rz, segs=7, rings=5, rough=.22):
    """A cut stone, every face flat."""
    rng = np.random.default_rng(seed)
    bm = vm.ellipsoid(rx, ry, rz, segs, rings)
    for v in bm.verts:
        v.co = v.co * (1 + rng.uniform(-rough, rough * .6))
    vm.bmesh.ops.split_edges(bm, edges=bm.edges[:])
    return bm


def lump(rng, r, z0, z1, n):
    """Corners of half a rock between two depths, for k.shard()."""
    pts = []
    for ring, (z, f) in enumerate(((z0, .95), (lerp(z0, z1, .45), 1.0), (z1, .55))):
        for i in range(n - ring % 2):
            a = 2 * math.pi * (i + .5 * ring + rng.uniform(-.22, .22)) / (n - ring % 2)
            q = r * f * rng.uniform(.80, 1.12)
            pts.append((q * 1.12 * math.cos(a), q * .88 * math.sin(a), z + r * rng.uniform(-.10, .10) * (ring > 0)))
    return pts


def debris(b):
    """The broken ring: lumps of moon crust, bright where they tore."""
    rng = np.random.default_rng(11)
    for i in range(9):
        at = "_chips[%d]" % i
        n = b.bone(at)
        if i == 4:
            hull_scrap(b, at, n)
            continue
        r = .086 * (1.0, .95, 1.15, .84, 1.0, 1.16, .92, 1.05, .82)[i]
        f = rot(x=(i * 47) % 360, y=(i * 71) % 360)
        if i % 3 == 1:
            # A dead rock with one seam of light and a crater.
            b.add(k.shard(lump(rng, r, 0, r * .72, 6) + lump(rng, r, 0, -r * .72, 6), .005), PLAIN, n, at=at, local=f, color=C(MARIA), flat=True, ao=False)
            b.add(k.sweep([(r * 1.10 * math.cos(a), r * .92 * math.sin(a), r * .16 * math.sin(a * 3)) for a in [math.radians(lerp(20, 250, q / 9)) for q in range(10)]],
                          (0, 0, 1), k.ring_pts(.0100, .0075, 4)), TIDE, n, at=at, local=f, ao=False)
        else:
            # Crust on one side, the lit fracture on the other.
            b.add(k.shard(lump(rng, r, 0, r * .62, 6), .005), PLAIN, n, at=at, local=f, color=moon, flat=True, ao=False)
            b.add(k.shard(lump(rng, r * .93, .004, -r * .78, 6), 0), TIDE, n, at=at, local=f, flat=True, ao=False)
            b.add(k.shard(lump(rng, r * .34, 0, r * .55, 5), 0), PLAIN, n, at=at, local=f @ tr(r * .55, r * .25, -r * .62), color=C(MOON), flat=True, ao=False)
        b.add(crater(r * .26), PLAIN, n, at=at, local=f @ tr(r * .10, 0, r * (.70 if i % 3 == 1 else .60)), color=pit(r * .26), ao=False)


def hull_scrap(b, at, n):
    """A torn plate off some ship, a bent spar still riveted to it."""
    torn = [(-.095, -.060), (-.030, -.072), (-.010, -.050), (.040, -.070), (.090, -.048), (.082, .010), (.098, .040), (.040, .066), (-.020, .058), (-.050, .070), (-.098, .046), (-.080, .0)]
    b.add(k.plate(torn, .018, .004), PLAIN, n, at=at, color=C(STEEL), flat=True, ao=False)
    b.add(k.block(.190, .024, .026, .004), METAL, n, at=at, local=tr(0, .010, .018) @ rot(z=8), color=C(SILVER), flat=True, ao=False)
    b.add(k.bar(.060, .030, .021), PLAIN, n, at=at, local=tr(-.050, -.030, 0), color=C(STRAP), flat=True, ao=False)
    b.add(vm.tube([(-.090, -.052, .010), (-.030, -.062, .012), (-.010, -.042, .012), (.040, -.060, .012), (.086, -.042, .010)], .0085, 5), TIDE, n, at=at, ao=False)


def build(b: vm.Build):
    hips, torso = b.bone("hips"), b.bone("torso")
    body(b, hips, torso)
    pack(b, torso)
    leg(b, "leg_l", 1)
    leg(b, "leg_r", -1)
    arm(b, "arm_l", 1)
    arm(b, "arm_r", -1)
    cloths(b, hips, (b.bone("leg_l", "thigh"), b.bone("leg_r", "thigh")))
    salvage(b, torso)
    helmet(b)
    debris(b)
