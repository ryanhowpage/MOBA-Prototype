"""Drogue, Assassin (Drifters): the drop-pod jumper.

Made by Opus 5.6 (Dec 2026): a lean trooper in scorched ablative tiles, with
hot embers showing in the gaps between them. A low drop helmet with a wide
smoked visor, a breather and a ridge down the crown; a parachutist's harness
that meets at a quick-release buckle; two chaff canisters; a wrist altimeter;
and the piton, a pile driver along the right forearm. On his back a capsule's
heat shield, laid in rings of tiles with one burned out, and the chute rolled
on top. The chute is stitched from station banners, and so is the strip of
cloth on his hip. Boots stand on spring soles with hot pistons at the calves.
"""

import math

import bmesh
import numpy as np
import vm
from vm import Vector, lerp, rot, smoothstep, tr
from voyagers import o6kit as k

SUIT = "hull+ink"
PAINT = "rgb:FFFFFF+ink"  # colored per vertex, see c()
SMALL = "rgb:FFFFFF"
METAL = "rgb:FFFFFF+metal+ink"
SEAM = "var:_seam_mat"

CHAR = "74717A"
CHAR2 = "5C595F"
SOOT = "2C2A2C"
BLACK = "1D1D22"
GLOVE = "6B5442"
WEB = "B79B68"
STEEL = "C2C6CC"
GUN = "6B6F78"
CREAM = "E6DFCD"
RUST = "B4532E"
MUSTARD = "CF9A35"
SLATE = "5C7F80"

BODY = k.Skin([(.725, .092, .082), (.685, .160, .112), (.61, .200, .134), (.51, .200, .136), (.41, .180, .126), (.31, .158, .114),
               (.21, .150, .108), (.10, .158, .112)], 2.6)


def c(hexa):
    """One flat color, for a white role."""
    v = tuple(k.srgb(hexa))
    return lambda co: v


def burnt(base, seed=0.0, dark=SOOT, amount=.55):
    """Paint licked by re-entry heat: soot in soft streaks."""
    a, b = k.srgb(base), k.srgb(dark)

    def fn(co):
        w = .5 + .5 * math.sin(co.x * 23 + seed * 2.1 + 1.3 * math.sin(co.y * 17 + seed)) * math.cos(co.y * 13 + co.z * 19 + seed)
        w = smoothstep(.35, .95, w) * amount
        return tuple(a + (b - a) * w)
    return fn


def panel(grid, thick, center, lining=False):
    """A sheet from a grid of points, `thick` deep, facing away from `center`,
    with its rim. Like o6kit.shell, for pieces whose own middle can't tell."""
    g = np.array(grid, float)
    nu, nv = g.shape[:2]
    n = np.cross(np.gradient(g, axis=0), np.gradient(g, axis=1))
    n /= np.linalg.norm(n, axis=2)[:, :, None] + 1e-9
    if ((g - np.array(center, float)) * n).sum() < 0.0:
        n = -n
    back = g - n * thick
    bm = bmesh.new()

    def sheet(a, want):
        vs = [[bm.verts.new(p) for p in row] for row in a.tolist()]
        for i in range(nu - 1):
            for j in range(nv - 1):
                f = bm.faces.new((vs[i][j], vs[i + 1][j], vs[i + 1][j + 1], vs[i][j + 1]))
                f.normal_update()
                if f.normal.dot(Vector(n[i][j])) * want < 0.0:
                    f.normal_flip()
    sheet(g, 1)
    if lining:
        sheet(back, -1)
    loop = ([(i, 0) for i in range(nu)] + [(nu - 1, j) for j in range(1, nv)] + [(i, nv - 1) for i in range(nu - 2, -1, -1)] +
            [(0, j) for j in range(nv - 2, 0, -1)])
    mid = Vector(g.reshape(-1, 3).mean(0))
    a = [bm.verts.new(g[i][j]) for i, j in loop]
    b = [bm.verts.new(back[i][j]) for i, j in loop]
    for q in range(len(loop)):
        m = (q + 1) % len(loop)
        f = bm.faces.new((a[q], a[m], b[m], b[q]))
        f.normal_update()
        if f.normal.dot(f.calc_center_median() - mid) < 0.0:
            f.normal_flip()
    return bm


def tile(deg0, deg1, ys, lift=.030, thick=.020, cols=5, back=False):
    """One ablative tile on the body between two angles (or lists, per y)."""
    g = []
    for i in range(cols):
        g.append([BODY.around(lerp(deg0[j] if isinstance(deg0, (list, tuple)) else deg0, deg1[j] if isinstance(deg1, (list, tuple)) else deg1,
                                   i / (cols - 1)), y, lift)[0] for j, y in enumerate(ys)])
    return panel(g, thick, (0, sum(ys) / len(ys), 0))


def strap(b, pts, nrm, bone, at, width=.036, local=None, color=WEB, thick=.012):
    b.add(vm.ribbon(pts, nrm, width, thick), PAINT, bone, at=at, local=local, color=c(color))


def buckle(b, m, bone, at, w=.052, h=.036):
    """A steel frame with the webbing showing through."""
    b.add(k.block(w, h, .014, .004), METAL, bone, at=at, local=m, color=c(STEEL), flat=True)
    b.add(k.bar(w * .56, h * .46, .018), SMALL, bone, at=at, local=m, color=c(BLACK), flat=True)


# ------------------------------------------------------------------ legs

def leg(b, name, side):
    thigh, shin = b.leg(name, -.47, -.845)
    knee = vm.split(thigh, shin, -.47, .13)
    b.add(vm.loft([(.06, .078, .092, 2.3), (-.05, .092, .104, 2.3), (-.16, .088, .100, 2.3), (-.30, .074, .084, 2.3), (-.42, .062, .070, 2.3),
                   (-.47, .062, .068, 2.3), (-.53, .062, .070, 2.3), (-.62, .064, .076, 2.3, 0, -.010), (-.74, .054, .060, 2.3, 0, -.006)], 14, cap0=.4, cap1=None),
          SUIT, knee, at=name)
    sk = k.Skin([(.0, .088, .100), (-.16, .088, .100), (-.30, .074, .084), (-.42, .062, .070)], 2.3)

    def plate_on(skin, d0, d1, ys, lift, thick, cols, bone, seed, base=CHAR):
        g = [[skin.around(lerp(d0[j], d1[j], i / (cols - 1)) * side, y, lift)[0] for j, y in enumerate(ys)] for i in range(cols)]
        b.add(panel(g, thick, (0, sum(ys) / len(ys), 0)), PAINT, bone, at=name, color=burnt(base, seed))
    # Two thigh tiles, wrapped to the outside, ember between them.
    under = [[sk.around(lerp(2, 112, i / 6) * side, y, .008)[0] for y in (-.085, -.20, -.335)] for i in range(7)]
    b.add(panel(under, .004, (0, -.2, 0)), SEAM, thigh, at=name, ao=False)
    plate_on(sk, (10, -8, -8, -2), (100, 118, 118, 112), (-.055, -.085, -.165, -.200), .026, .018, 7, thigh, 1.0 + side)
    plate_on(sk, (-2, -4, 6), (110, 104, 84), (-.216, -.27, -.345), .024, .018, 7, thigh, 3.0 + side, CHAR2)
    # Harness loop round the top of the thigh.
    b.add(vm.band(-.048, -.016, .104, .116, 2.3, .016, 16), PAINT, thigh, at=name, color=c(WEB))
    # Knee cup: a pointed plate with a hot slot.
    kp = tr(0, -.462, .078)
    b.add(k.shard(k.slate([(-.052, -.030), (0, -.085), (.052, -.030), (.056, .035), (.030, .070), (-.030, .070), (-.056, .035)], .034, -.018, (0, .005, .046)), .006),
          PAINT, vm.split(thigh, shin, -.47, .05), at=name, local=kp, color=c(CHAR), flat=True)
    b.add(vm.band(-.482, -.456, .070, .078, 2.3, .012, 14), PAINT, vm.split(thigh, shin, -.47, .05), at=name, color=c(BLACK))
    # Greave: ridged front plate, cream band.
    gr = [(-.045, -.165), (.045, -.165), (.060, -.060), (.066, .075), (.034, .110), (-.034, .110), (-.066, .075), (-.060, -.060)]
    b.add(k.shard(k.slate(gr, .036, -.030, (0, .06, .052)), .006), PAINT, shin, at=name, local=tr(0, -.655, .058), color=burnt(CHAR, 5 + side), flat=True)
    if side < 0:
        for i in range(3):
            b.add(k.bar(.048, .011, .010), SMALL, shin, at=name, local=tr(0, -.690 - i * .024, .106 - i * .003), color=c(CREAM), flat=True)
    b.add(vm.band(-.655, -.628, .0785, .0955, 2.4, .020, 16, cz=-.002), PAINT, shin, at=name, color=c(RUST))
    # Spring boot: ankle shell, toe cap, a sole on hot shock blocks.
    k.boot(b, name, shin, -.925, PAINT, sole=SMALL, w=1.0, length=1.06, top=.215, shaft=1.12)
    for p in b.pieces[-2:]:
        p["color"] = c(BLACK if p["role"] == SMALL else CHAR2)
    b.add(vm.sphere_patch(.079, -88, 88, 4, 80, 10, 5, ry=.062, rz=.100, center=(0, -.900, .098)), PAINT, shin, at=name, color=c(CHAR))
    b.add(k.block(.132, .070, .070, .012), PAINT, shin, at=name, local=tr(0, -.862, -.082), color=c(CHAR), flat=True)
    b.add(vm.band(-.815, -.785, .084, .104, 2.3, .014, 14, cz=.006), SEAM, shin, at=name, ao=False)
    for z in (-.066, .040, .142):
        b.add(k.bar(.150, .018, .050), SEAM, shin, at=name, local=tr(0, -.916, z), ao=False, flat=True)
    b.add(k.block(.150, .016, .300, .005), PAINT, shin, at=name, local=tr(0, -.940, .040), color=c(BLACK), flat=True)
    # Shock piston up the calf: two collars and the hot rod between them.
    z = -.108
    b.add(vm.cylinder(.034, .034, .075, 10, .006), METAL, shin, at=name, local=tr(0, -.590, z), color=c(STEEL))
    b.add(vm.cylinder(.038, .038, .080, 10, .006), METAL, shin, at=name, local=tr(0, -.835, z), color=c(GUN))
    b.add(k.block(.056, .034, .060, .006), PAINT, shin, at=name, local=tr(0, -.552, z + .036), color=c(BLACK), flat=True)
    pn = "_pistons[%d]" % (0 if side > 0 else 1)
    b.add(vm.cylinder(.020, .020, .215, 8), SEAM, b.bone(pn), at=pn, local=tr(0, -.107, z + .07), ao=False)
    if side > 0:
        # A hook knife for cutting cords, handle up, strapped to the thigh.
        p, n = sk.around(62, -.235, .040)
        f = k.place(p, n) @ rot(z=-6)
        b.add(k.block(.050, .150, .026, .006), PAINT, thigh, at=name, local=f @ tr(0, -.020, 0), color=c("6E4A30"), flat=True)
        b.add(k.block(.030, .085, .026, .008), PAINT, thigh, at=name, local=f @ tr(0, .092, .002), color=c(BLACK), flat=True)
        b.add(k.block(.058, .018, .034, .004), METAL, thigh, at=name, local=f @ tr(0, .050, 0), color=c(STEEL), flat=True)
    else:
        # A hank of rust cord on the other one.
        p, n = sk.around(-62, -.215, .036)
        f = k.place(p, n)
        for i in range(4):
            x = -.027 + i * .018
            b.add(vm.tube([(x, .058, 0), (x, .030, .014), (x, -.045, .014), (x, -.075, 0)], .0098, 5), PAINT, thigh, at=name, local=f, color=c(RUST))
        b.add(k.block(.088, .026, .034, .005), PAINT, thigh, at=name, local=f @ tr(0, -.006, .006), color=c(WEB), flat=True)


# ------------------------------------------------------------------ body

def body(b, hips, torso):
    waist = vm.split(torso, hips, .15, .14)
    b.add(vm.loft([(-.125, .120, .092, 2.5), (-.05, .160, .116, 2.6), (.04, .164, .118, 2.6), (.12, .156, .112, 2.6)], 22, cap0=.3, cap1=None), SUIT, hips, at="hips")
    b.add(BODY.mesh(24, cap0=.2), SUIT, waist, at="torso")
    # Embers under the tiles.
    g = [[BODY.around(lerp(-118, 118, i / 16), y, .008)[0] for y in (.275, .36, .46, .56, .615)] for i in range(17)]
    b.add(panel(g, .004, (0, .45, 0)), SEAM, torso, at="torso", ao=False)
    # Ablative tiles, shingled: collarbone pair, ribs, belly, flanks.
    for s in (-1, 1):
        def m(a):
            return [x * s for x in a]
        b.add(tile(m((3, 3, 3, 10)), m((44, 54, 58, 55)), (.672, .625, .555, .495), .036, .026, 7), PAINT, torso, at="torso", color=burnt(CHAR, 2 + s))
        b.add(tile(m((2.5, 2.5, 2.5)), m((54, 56, 50)), (.470, .425, .385), .030, .022, 7), PAINT, torso, at="torso", color=burnt(CHAR2, 5 + s))
        b.add(tile(m((56, 59, 58)), m((112, 116, 112)), (.618, .52, .435), .024, .018, 6), PAINT, torso, at="torso", color=burnt(CHAR2, 8 + s))
        b.add(tile(m((56, 58, 60)), m((112, 112, 106)), (.418, .35, .285), .022, .016, 6), PAINT, torso, at="torso", color=burnt(CHAR, 11 + s))
    b.add(tile((-48, -44, -30), (48, 44, 30), (.368, .325, .262), .026, .020, 9), PAINT, torso, at="torso", color=burnt(CHAR, 14))
    # Team belt, a steel buckle, pouches.
    b.add(vm.band(.180, .222, .172, .128, 2.6, .022, 26), "team", waist, at="torso", ao=False)
    b.add(vm.band(.160, .181, .176, .132, 2.6, .024, 26), PAINT, waist, at="torso", color=c(WEB))
    b.add(k.block(.078, .066, .028, .009), METAL, waist, at="torso", local=tr(0, .192, .130), color=c(STEEL), flat=True)
    for deg, w in ((52, .080), (-52, .080), (-88, .070)):
        p, n = BODY.around(deg, .118, .042)
        f = k.place(p, n)
        b.add(k.block(w, .092, .050, .010), PAINT, vm.pinned(waist, .185), at="torso", local=f, color=c("7C6844"), flat=True)
        b.add(k.block(w + .008, .032, .058, .007), PAINT, vm.pinned(waist, .185), at="torso", local=f @ tr(0, .034, 0), color=c(WEB), flat=True)
        b.add(k.bar(.016, .020, .006), SMALL, vm.pinned(waist, .185), at="torso", local=f @ tr(0, .022, .031), color=c(BLACK), flat=True)

    # Harness: over the shoulders to the quick release, then to the hips.
    hub = Vector((0, .405, 0))
    for s in (-1, 1):
        pts = [Vector((.105 * s, .690, -.120)), Vector((.108 * s, .738, -.055)), Vector((.110 * s, .742, .010)), Vector((.112 * s, .712, .085))]
        nrm = [Vector((0, .5, -1)), Vector((.1 * s, 1, -.3)), Vector((.1 * s, 1, .2)), Vector((.1 * s, .8, .8))]
        for i in range(7):
            t = i / 6
            p, n = BODY.on(lerp(.110, .030, t ** 1.2) * s, lerp(.665, .430, t), .049)
            pts.append(p); nrm.append(n)
        strap(b, pts, nrm, torso, "torso", .042)
        pts, nrm = [], []
        for i in range(7):
            t = i / 6
            p, n = BODY.on(lerp(.030, .138, t) * s, lerp(.385, .205, t), .040 if t < .9 else .030)
            pts.append(p); nrm.append(n)
        strap(b, pts, nrm, waist, "torso", .038)
        p, n = BODY.on(.095 * s, .600, .054)
        buckle(b, k.place(p, n) @ rot(z=14 * s), torso, "torso", .056, .042)
    p, n = BODY.on(0, hub.y, .050)
    f = k.place(p, n)
    b.add(vm.cylinder(.052, .046, .026, 16, .006), METAL, torso, at="torso", local=f @ rot(x=90) @ tr(0, -.008, 0), color=c(STEEL))
    b.add(vm.cylinder(.032, .030, .014, 14, .003), PAINT, torso, at="torso", local=f @ rot(x=90) @ tr(0, .016, 0), color=c(RUST))
    b.add(k.block(.050, .014, .012, .003), METAL, torso, at="torso", local=f @ tr(0, 0, .034) @ rot(z=35), color=c(STEEL), flat=True)
    # Ripcord: a hot D-ring on the right strap, its cable over the shoulder.
    d = [(-.030, .034, 0), (.030, .034, 0), (.036, .010, 0), (.022, -.034, 0), (-.022, -.034, 0), (-.036, .010, 0)]
    f = tr(-.158, .592, .160) @ rot(y=-24) @ rot(z=-8)
    b.add(k.sweep(d, (0, 0, 1), k.ring_pts(.0105, .0105, 6), close=True), PAINT, torso, at="torso", local=f, color=c("F07A2C"))
    b.add(k.block(.040, .026, .024, .005), METAL, torso, at="torso", local=f @ tr(0, .044, -.004), color=c(GUN), flat=True)
    b.add(vm.tube([(-.158, .645, .150), (-.165, .700, .105), (-.160, .750, .020), (-.150, .765, -.080), (-.130, .775, -.190)], .0095, 6), PAINT, torso, at="torso", color=c(BLACK))
    # Collar.
    b.add(vm.loft([(.690, .105, .098, 2.1), (.712, .112, .104, 2.1), (.735, .104, .098, 2.1), (.755, .108, .102, 2.1), (.775, .096, .092, 2.1)], 18, cap0=None, cap1=None),
          PAINT, torso, at="torso", color=c(BLACK))
    b.add(vm.band(.700, .722, .124, .116, 2.1, .020, 20), PAINT, torso, at="torso", color=c(CHAR2))


def canisters(b, torso):
    for i, s in enumerate((-1, 1)):
        cn = "_canisters[%d]" % i
        cb = b.bone(cn)
        lean = tr(0, 0, .024) @ rot(z=10 * s)
        # No ink here: a hidden canister would leave its outline behind as a black dot.
        b.add(vm.lathe([(.022, -.060), (.030, -.054), (.030, .040), (.024, .050), (.024, .058), (.015, .060), (.015, .072)], 12), "rgb:FFFFFF+metal", cb, at=cn, local=lean, color=c(STEEL))
        b.add(vm.band(-.014, .010, .0325, .0325, 2, .006, 12), SEAM, cb, at=cn, local=lean, ao=False)
        b.add(vm.torus(.016, .0045, 10, 4), SMALL, cb, at=cn, local=lean @ tr(0, .084, .004) @ rot(x=90), color=c(RUST))
        # The clip stays on the harness when the canister pops.
        b.add(k.block(.058, .070, .022, .005), PAINT, torso, at="torso", local=tr(.12 * s, .312, .132) @ rot(y=32 * s) @ rot(z=10 * s), color=c(BLACK), flat=True)


# ------------------------------------------------------------------ heat shield and chute

SH = (0, .470, -.150)


def dish(r, deg, lift=0.0):
    """A point of the shield: r 0 at the middle to 1 at the rim."""
    a = math.radians(deg)
    n = Vector((math.sin(a) * r * .55, math.cos(a) * r * .45, -1)).normalized()
    return Vector((.300 * r * math.sin(a), SH[1] + .345 * r * math.cos(a), SH[2] - .112 * (1 - r ** 2.3))) + n * lift


def shield(b, torso):
    front = (0, SH[1], .6)
    glow = [[dish(r, 360 * i / 24, .004) for r in (.12, .40, .70, .95)] for i in range(25)]
    b.add(panel(glow, .010, front), SEAM, torso, at="torso", ao=False)
    ash = k.srgb("8D8578")

    def ring(r0, r1, count, off, lift, thick, seed, skip=(), gap=.012):
        for i in range(count):
            if i in skip:
                continue
            g = []
            for u in range(4):
                col = []
                for r in (r0, (r0 + r1) / 2, r1):
                    edge = math.degrees(gap * .5 / (.32 * r))
                    col.append(dish(r, off + lerp(360 * i / count + edge, 360 * (i + 1) / count - edge, u / 3), lift))
                g.append(col)
            base = burnt((CHAR, "57504C", CHAR2, "6A5D54")[(i * 7 + seed) % 4], i + seed, amount=.7)

            def singe(co, fn=base):
                r = math.hypot(co.x / .300, (co.y - SH[1]) / .345)
                w = smoothstep(.84, 1.0, r) * .55
                v = fn(co)
                return tuple(v[j] * (1 - w) + ash[j] * w for j in range(3))
            b.add(panel(g, thick, front), PAINT, torso, at="torso", color=singe)
    ring(.225, .500, 6, 0, .030, .022, 0)
    ring(.535, .775, 11, 8, .028, .022, 3, skip=(6,))
    ring(.810, .985, 16, 0, .024, .022, 1)
    # Rim, and the bowl and ribs seen from the front.
    rim = [dish(1.0, 360 * i / 32) + Vector((0, 0, .012)) for i in range(32)]
    b.add(k.sweep(rim, (0, 0, 1), k.chamfered(.044, .024, .007), close=True), METAL, torso, at="torso", color=c(GUN), flat=True)
    hot = [dish(1.075, 360 * i / 36) + Vector((0, 0, .012)) for i in range(36)]
    b.add(k.sweep(hot, (0, 0, 1), k.ring_pts(.009, .009, 5), close=True), SEAM, torso, at="torso", ao=False)
    bowl = [[dish(r, -360 * i / 24, -.012) for r in (.03, .5, .97)] for i in range(25)]
    b.add(panel(bowl, .004, (0, SH[1], -2)), PAINT, torso, at="torso", color=c(BLACK))
    for i in range(10):
        a = 18 + i * 36
        b.add(k.sweep([dish(.62, a, -.022), dish(.96, a, -.022)], (math.cos(math.radians(a)), -math.sin(math.radians(a)), 0), k.chamfered(.020, .016, .004)),
              PAINT, torso, at="torso", color=c(CHAR2), flat=True)
    # Tracking beacon in the middle, team light.
    m = tr(0, SH[1], SH[2] - .112) @ rot(x=-90)
    b.add(vm.cylinder(.066, .058, .052, 16, .008), METAL, torso, at="torso", local=m, color=c(GUN))
    b.add(vm.cylinder(.044, .040, .016, 16, .003), "team", torso, at="torso", local=m @ tr(0, .048, 0), ao=False)
    for a in (0, 90):
        b.add(k.block(.104, .012, .014, .003), PAINT, torso, at="torso", local=m @ tr(0, .066, 0) @ rot(y=a + 45), color=c(BLACK), flat=True)
    # Mount from the harness to the bowl.
    for y in (.36, .58):
        b.add(k.block(.150, .040, .075, .008), PAINT, torso, at="torso", local=tr(0, y, -.155), color=c(BLACK), flat=True)


ROLL = tr(0, -.012, -.052)


def cloth_color(x, a):
    """Which banner this part of the roll was cut from."""
    if x < -.095:
        return CREAM if a % 90 < 60 else RUST
    if x < .035:
        return CREAM
    if x < .110:
        return MUSTARD if math.sin(math.radians(a)) > -.2 else CREAM
    return SLATE


def chute(b, torso):
    ch = b.bone("_chute")
    # The rolled canopy: fat between its straps, crumpled, its end rolled up.
    xs = [-.178, -.150, -.115, -.084, -.070, -.050, 0, .050, .070, .084, .115, .150, .178]
    rs = [.066, .080, .082, .072, .062, .076, .084, .076, .062, .072, .083, .080, .064]
    segs = 18
    for i in range(len(xs) - 1):
        g = []
        for x, r in ((xs[i], rs[i]), (xs[i + 1], rs[i + 1])):
            row = []
            for j in range(segs + 1):
                a = 2 * math.pi * j / segs
                q = r * (1 + .05 * math.sin(a * 4 + x * 31) + .03 * math.sin(a * 7 - x * 50))
                row.append((x, q * math.cos(a) * .92, q * math.sin(a)))
            g.append(row)
        bm = bmesh.new()
        vs = [[bm.verts.new(p) for p in row] for row in g]
        for j in range(segs):
            f = bm.faces.new((vs[0][j], vs[1][j], vs[1][j + 1], vs[0][j + 1]))
            f.normal_update()
            m = f.calc_center_median()
            if f.normal.dot(Vector((0, m.y, m.z))) < 0.0:
                f.normal_flip()
        mid = (xs[i] + xs[i + 1]) / 2
        b.add(bm, PAINT, ch, at="_chute", local=ROLL, color=lambda co, mid=mid: tuple(k.srgb(cloth_color(mid, math.degrees(math.atan2(co.z, co.y)) % 360))))
    for s in (-1, 1):
        # The rolled end: a spiral of layers.
        b.add(vm.lathe([(.066, 0), (.058, .010), (.050, .002), (.041, .010), (.033, .002), (.024, .010), (.014, .004)], 14), PAINT, ch, at="_chute",
              local=ROLL @ tr(.176 * s, 0, 0) @ rot(z=-90 * s), color=lambda co: tuple(k.srgb(CREAM if co.y > .006 else "8C8372")))
        # Strap round it, with a buckle on the back.
        x = .070 * s
        b.add(vm.band(-.017, .017, .078, .073, 2, .014, 18), PAINT, ch, at="_chute", local=ROLL @ tr(x, 0, 0) @ rot(z=90), color=c("8A5A34"))
        buckle(b, ROLL @ tr(x, .026, -.076) @ rot(x=-18) @ rot(y=180), ch, "_chute", .050, .040)
    # Stitches where the banners join.
    for x, col in ((.030, BLACK), (-.096, BLACK)):
        for j in range(5):
            a = math.radians(-20 - j * 32)
            r = .087 if x > 0 else .080
            b.add(k.bar(.026, .006, .006), SMALL, ch, at="_chute", local=ROLL @ tr(x, r * math.cos(a) * .94, r * math.sin(a)) @ rot(x=math.degrees(a)) @ rot(y=18),
                  color=c(col), flat=True)
    # Cradle under the roll, a team strip along its back edge.
    b.add(k.block(.300, .030, .110, .008), PAINT, torso, at="torso", local=tr(0, .735, -.235), color=c(CHAR2), flat=True)
    b.add(k.block(.330, .024, .026, .005), "team", torso, at="torso", local=tr(0, .728, -.300), ao=False, flat=True)
    for s in (-1, 1):
        b.add(k.block(.024, .052, .100, .006), METAL, torso, at="torso", local=tr(.170 * s, .738, -.240), color=c(GUN), flat=True)
    # Two loose risers with their clips, on their own pivot.
    t = b.bone("_tails")
    for s, n in ((-1, .30), (1, .23)):
        pts = [(.112 * s, .0, .0), (.116 * s, -.05, -.026), (.120 * s, -.12, -.034), (.120 * s, -.20, -.034), (.126 * s, -n, -.024)]
        strap(b, pts, [(0, .1, -1)] * 5, t, "_tails", .036, thick=.010)
        buckle(b, tr(.126 * s, -n - .016, -.024) @ rot(y=180), t, "_tails", .050, .040)


def canopy(b):
    """The open chute: twelve gores cut from banners, a vent, eight cords. Its
    node waits tiny in the pack until he lands (so the mesh's box stays his
    size), then grows and squashes it to under half height. No ink
    here: the outline keeps its width when a hidden node shrinks its bone."""
    o = b.bone("_chute_open")
    n = 12
    cols = (CREAM, RUST, CREAM, MUSTARD, CREAM, SLATE)
    for i in range(n):
        g = []
        for u in range(4):
            w = u / 3
            a = 2 * math.pi * (i + w) / n
            col = []
            for t in (.10, .32, .56, .80, 1.0):
                puff = math.sin(math.pi * w) * t
                q = math.radians(96 * t)
                r = .60 * math.sin(q) * (1 + .07 * puff)
                col.append((r * math.sin(a), .60 * math.cos(q) + .05 * puff * (1 - t) + .10 * (puff if t > .99 else 0), r * math.cos(a)))
            g.append(col)
        b.add(panel(g, .012, (0, -.3, 0), lining=True), SMALL, o, at="_chute_open", color=c(cols[i % 6]), ao=False)
        a = 2 * math.pi * i / n
        rib = [(.606 * math.sin(math.radians(96 * t)) * math.sin(a), .612 * math.cos(math.radians(96 * t)), .606 * math.sin(math.radians(96 * t)) * math.cos(a)) for t in (.10, .4, .7, 1.0)]
        b.add(vm.tube(rib, .010, 3), SMALL, o, at="_chute_open", color=c(BLACK), ao=False)
        if i % 3 != 1:
            b.add(vm.tube([rib[-1], (.05 * math.sin(a), -1.50, .05 * math.cos(a))], .007, 3), SMALL, o, at="_chute_open", color=c(CREAM), ao=False)


def sash(b):
    """A strip of station banner off his left hip: striped, torn, two patches."""
    s = b.bone("_sash")
    thigh = b.bone("leg_l", "thigh")

    def rule(co):
        w = smoothstep(-.12, -.45, co[1]) * .30
        return {s: 1 - w, thigh: w}

    def at(u, t, lift=0.0):
        a = lerp(52, 142, u) + 8 * t
        fold = math.sin(u * 13 + .5) * .020 * t ** .7
        r = .062 + .070 * t + fold + lift
        tear = (.045 * math.sin(u * 17 + 1) + .025 * math.sin(u * 41)) * smoothstep(.85, 1, t)
        return (math.sin(math.radians(a)) * r - .005, .015 - .50 * t - tear, math.cos(math.radians(a)) * r * 1.15 - .005)
    edges = [0, .32, .44, .56, .68, 1.0]
    for i, col in enumerate((CREAM, RUST, CREAM, RUST, CREAM)):
        ts = [lerp(edges[i], edges[i + 1], j / (3 if i in (0, 4) else 1)) for j in range(4 if i in (0, 4) else 2)]
        g = [[at(u / 10, t) for t in ts] for u in range(11)]
        b.add(panel(g, .010, (0, -.2, 0), lining=True), PAINT, rule, at="_sash", color=c(col))
    patch = [[at(lerp(.30, .66, u / 3), lerp(.76, .90, t / 2), .007) for t in range(3)] for u in range(4)]
    b.add(panel(patch, .008, (0, -.4, 0)), PAINT, rule, at="_sash", color=c(MUSTARD))
    b.add(k.block(.030, .044, .130, .008), METAL, s, at="_sash", local=tr(.052, .010, -.020) @ rot(y=-6), color=c(GUN), flat=True)


# ------------------------------------------------------------------ arms

def arm(b, name, side):
    upper, fore = b.arm(name, -.29)
    elbow = vm.split(upper, fore, -.29, .11)
    b.add(vm.loft([(.060, .040, .044, 2.1), (.035, .064, .070, 2.1), (-.02, .068, .074, 2.1), (-.10, .060, .066, 2.1), (-.20, .054, .058, 2.1), (-.28, .049, .052, 2.1),
                   (-.33, .052, .055, 2.1), (-.42, .050, .053, 2.1), (-.52, .040, .044, 2.1)], 14, cap0=.5, cap1=.2), SUIT, elbow, at=name)
    # Shoulder: a stack of three curved tiles, hot between them.
    for j, (y, r, q, col) in enumerate(((.012, .096, (84, 56, 26, 2), CHAR), (-.040, .098, (30, 8, -14), CHAR2), (-.088, .092, (22, 0, -20), CHAR))):
        g = []
        for i in range(9):
            a = math.radians(lerp(-98, 98, i / 8))
            g.append([(side * (math.cos(a) * r * math.cos(math.radians(p)) - .008), y + r * .78 * math.sin(math.radians(p)), math.sin(a) * r * 1.02 * math.cos(math.radians(p))) for p in q])
        b.add(panel(g, .014, (-.03 * side, y, 0)), PAINT, upper, at=name, color=burnt(col, j * 3 + side))
    b.add(vm.band(-.072, -.012, .078, .082, 2.1, .010, 14), SEAM, upper, at=name, ao=False)
    b.add(vm.tube([(side * (math.cos(math.radians(a)) * .098 - .008), .008, math.sin(math.radians(a)) * .100) for a in range(-90, 91, 22)], .0085, 5), "team", upper, at=name, ao=False)
    # Three cream stripes on the shoulder.
    for i in range(3):
        a = 38 + i * 13
        g = [[(side * (math.cos(math.radians(z)) * .0975 * math.cos(math.radians(p)) - .008), .012 + .0975 * .78 * math.sin(math.radians(p)), math.sin(math.radians(z)) * .0995 * math.cos(math.radians(p)))
              for z in (-46, -18, 18, 46)] for p in (a, a + 6)]
        b.add(panel(g, .004, (0, 0, 0)), SMALL, upper, at=name, color=c(CREAM))
    b.add(vm.band(-.180, -.156, .064, .068, 2.1, .012, 12), PAINT, upper, at=name, color=c(WEB))
    # Elbow cup.
    b.add(k.shard(k.slate([(-.036, -.048), (.036, -.048), (.044, .010), (.022, .050), (-.022, .050), (-.044, .010)], .024, -.018, (0, 0, .034)), .005), PAINT,
          vm.split(upper, fore, -.29, .04), at=name, local=tr(.012 * side, -.290, -.050) @ rot(y=180), color=c(CHAR), flat=True)
    # Cuff and glove.
    b.add(vm.loft([(-.500, .046, .050, 2.1), (-.535, .050, .054, 2.1), (-.550, .044, .048, 2.1)], 12, cap0=None, cap1=None), PAINT, fore, at=name, color=c(BLACK))
    return upper, fore


def left_arm(b):
    _, fore = arm(b, "arm_l", 1)
    at = "arm_l"
    g = [(-.350, .118, .124), (-.375, .138, .144), (-.460, .130, .136), (-.505, .108, .114)]
    b.add(k.sweep([(0, y, 0) for y, _, _ in g], (1, 0, 0), [k.chamfered(w, d, w * .27) for _, w, d in g]), PAINT, fore, at=at, color=burnt(CHAR, 21), flat=True)
    b.add(k.sweep([(0, -.402, 0), (0, -.418, 0)], (1, 0, 0), k.chamfered(.144, .150, .038)), SEAM, fore, at=at, ao=False, flat=True)
    # Wrist altimeter: a big dial, its needle near zero.
    f = tr(.068, -.452, .020) @ rot(y=72)
    b.add(vm.cylinder(.050, .046, .026, 16, .005), METAL, fore, at=at, local=f @ rot(x=90), color=c(STEEL))
    b.add(vm.cylinder(.037, .037, .006, 16), SMALL, fore, at=at, local=f @ rot(x=90) @ tr(0, .023, 0), color=c("F2EAD6"))
    for a in range(0, 360, 45):
        b.add(k.bar(.005, .010, .004), SMALL, fore, at=at, local=f @ tr(0, 0, .030) @ rot(z=a) @ tr(0, .029, 0), color=c(BLACK), flat=True)
    b.add(k.bar(.006, .034, .004), SEAM, fore, at=at, local=f @ tr(0, 0, .032) @ rot(z=-50) @ tr(0, .012, 0), ao=False, flat=True)
    b.add(k.open_hand(1, 1.5, 1.12), PAINT, fore, at=at, local=tr(0, -.545, 0), color=c(GLOVE))
    b.add(k.block(.022, .046, .078, .006), PAINT, fore, at=at, local=tr(.030, -.590, .002), color=c(CHAR), flat=True)


def right_arm(b):
    _, fore = arm(b, "arm_r", -1)
    at = "arm_r"
    b.add(vm.loft([(-.345, .062, .066, 2.4), (-.42, .064, .068, 2.4), (-.500, .056, .060, 2.4)], 12, cap0=0, cap1=0), PAINT, fore, at=at, color=c(CHAR2))
    b.add(k.fist(1, .022), PAINT, fore, at=at, local=tr(-.004, -.592, 0) @ vm.scl(1.12, 1.12, 1.12), color=c(GLOVE))
    # The piton: a pile driver along the outside of the forearm.
    p = b.bone("_piton")
    X = -.090

    def add(bm, role, local=None, **kw):
        b.add(bm, role, p, at="_piton", local=tr(X, 0, 0) @ (local if local is not None else tr()), **kw)
    s8 = lambda w, d: k.chamfered(w, d, min(w, d) * .27)
    add(k.sweep([(0, y, 0) for y in (.150, .125, .030, -.095, -.120)], (1, 0, 0), [s8(.062, .080), s8(.092, .116), s8(.100, .126), s8(.100, .126), s8(.074, .096)]),
        PAINT, color=burnt(CHAR, 31), flat=True)
    # Hot chamber behind cooling fins, on the outside and front.
    for m in (tr(-.048, -.010, 0) @ rot(y=-90), tr(0, -.010, .061)):
        add(k.block(.058, .120, .014, .003), SEAM, m, ao=False, flat=True)
        for i in range(4):
            add(k.block(.078, .013, .032, .003), PAINT, m @ tr(0, .048 - i * .032, 0), color=c(BLACK), flat=True)
    # Recoil rod with its spring on top, straps to the arm.
    add(vm.cylinder(.017, .017, .110, 8, .003), METAL, tr(0, .135, 0), color=c(STEEL))
    coil = [(.025 * math.cos(i * math.pi / 3), .150 + i * .0031, .025 * math.sin(i * math.pi / 3)) for i in range(25)]
    add(vm.tube(coil, .0056, 4), PAINT, color=c(RUST))
    add(vm.cylinder(.026, .022, .020, 10, .004), METAL, tr(0, .238, 0), color=c(GUN))
    for y in (.085, -.075):
        add(k.sweep([(0, y + .014, 0), (0, y - .014, 0)], (1, 0, 0), s8(.112, .138)), METAL, color=c(STEEL), flat=True)
        add(k.block(.100, .026, .100, .006), PAINT, tr(.070, y, 0), color=c(WEB), flat=True)
    # Collar, then the spike: four-sided, bright, its tip still hot.
    add(vm.lathe([(.034, -.112), (.047, -.120), (.047, -.150), (.040, -.158), (.030, -.160)], 12), METAL, color=c(GUN))
    d = lambda w: [(w, 0), (w * .22, w * .30), (0, w), (-w * .22, w * .30), (-w, 0), (-w * .22, -w * .30), (0, -w), (w * .22, -w * .30)]
    add(k.sweep([(0, y, 0) for y in (-.150, -.185, -.215, -.330)], (1, 0, 0), [d(.026), d(.030), d(.044), d(.026)]), METAL, color=c("E4E8EE"), flat=True)
    add(k.sweep([(0, y, 0) for y in (-.328, -.425)], (1, 0, 0), [d(.0265), d(.002)]), SEAM, ao=False, flat=True)


# ------------------------------------------------------------------ helmet

HR = (.160, .154, .174)
HC = (0, .012, -.006)


def shell_pt(yaw, pitch, lift=0.0):
    a, q = math.radians(yaw), math.radians(pitch)
    return Vector((HC[0] + (HR[0] + lift) * math.cos(q) * math.sin(a), HC[1] + (HR[1] + lift) * math.sin(q), HC[2] + (HR[2] + lift) * math.cos(q) * math.cos(a)))


def visor_at(u, v, lift):
    """The visor's shape: wide, swept up at the corners, dipped at the nose."""
    half = 17.5 * max(0.0, 1 - abs(u) ** 3.6) ** .45
    mid = 0.5 + 7.5 * abs(u) ** 1.6
    dip = -5 * max(0.0, 1 - abs(u) * 3.2) if v < 0 else 0.0
    return shell_pt(70 * u, mid + half * v + dip * -v, lift)


def helmet(b):
    h = b.bone("head")

    def add(bm, role, local=None, **kw):
        b.add(bm, role, h, at="head", local=local, **kw)
    a, s = k.srgb(CHAR), k.srgb(SOOT)

    def scorch(co):
        # Heat came up over the brow: sooty in front, bare at the back.
        w = smoothstep(-.02, .14, co.y) * smoothstep(-.12, .12, co.z) * (.6 + .4 * math.sin(co.x * 60))
        return tuple(a + (s - a) * w * .75)
    add(vm.ellipsoid(*HR, 22, 14), PAINT, tr(*HC), color=scorch)
    # Neck guard flare.
    g = [[shell_pt(y, p, l) for p, l in ((-14, .006), (-34, .012), (-52, .030))] for y in [lerp(84, 276, i / 12) for i in range(13)]]
    add(panel(g, .012, HC), PAINT, color=c(CHAR2))
    # Visor, its frame, and what it mirrors.
    us = [-.985, -.93, -.82, -.65, -.45, -.25, -.1, 0, .1, .25, .45, .65, .82, .93, .985]
    add(panel([[visor_at(u, v, .006) for v in (-1, -.5, 0, .5, 1)] for u in us], .003, HC), "var:_visor_mat", ao=False)
    loop = [visor_at(u, 1, .008) for u in us] + [visor_at(u, -1, .008) for u in reversed(us)]
    add(k.sweep(loop, (0, 0, 1), k.ring_pts(.014, .014, 6), close=True), PAINT, color=c(BLACK))
    for u0, u1 in ((-.62, -.46), (-.40, -.34)):
        add(panel([[visor_at(lerp(u0, u1, i / 2) + v * .07, v, .009) for v in (-.55, 0, .62)] for i in range(3)], .002, HC), SMALL, color=c("F3D9B8"), ao=False)
    # Hot line under the visor.
    add(k.sweep([visor_at(u, -1, .016) - Vector((0, .016, 0)) for u in us[2:-2]], (0, 1, 0), k.chamfered(.018, .016, .004)), SEAM, ao=False, flat=True)
    # Brow plate and the ridge down the crown, a hot slot along it.
    brow = [visor_at(u, 1, .018) + Vector((0, .013, 0)) for u in us[1:-1]]
    add(k.sweep(brow, (0, 1, .5), [k.chamfered(.044 * w, .036 * w, .009 * w) for w in [lerp(.55, 1.0, min(i, 12 - i) / 6) for i in range(13)]]), PAINT, color=c(CHAR), flat=True)
    ridge = [shell_pt(0, p, .010) for p in (30, 46, 64, 82, 100, 120, 142, 164, 184)]
    ws = (.5, .85, 1, 1, 1, 1, .95, .85, .6)
    add(k.sweep(ridge, (1, 0, 0), [k.chamfered(.064 * w, .046 * w, .012 * w) for w in ws]), PAINT, color=c(CHAR2), flat=True)
    add(k.sweep([p + (p - Vector(HC)).normalized() * .021 for p in ridge[1:-2]], (1, 0, 0), k.chamfered(.018, .010, .003)), SEAM, ao=False, flat=True)
    # Cream stripes over the crown on his left.
    for i in range(3):
        g = [[shell_pt(lerp(38, 118, t / 5), 46 - i * 8.5 + q, .004) for q in (0, 4.6)] for t in range(6)]
        add(panel(g, .003, HC), SMALL, color=c(CREAM))
    # Breather: a wedge under the visor, slots, two filters, a hose.
    jaw = [(-.062, .036), (.062, .036), (.072, .010), (.044, -.046), (-.044, -.046), (-.072, .010)]
    m = tr(0, -.098, .128) @ rot(x=14)
    add(k.shard(k.slate(jaw, .054, -.050, None, .70), .007), PAINT, m, color=c(CHAR2), flat=True)
    for i in range(3):
        add(k.block(.052 - i * .008, .008, .012, .002), SMALL, m @ tr(0, .016 - i * .016, .053), color=c(BLACK), flat=True)
    for s in (-1, 1):
        f = tr(.082 * s, -.108, .102) @ rot(y=46 * s) @ rot(x=78)
        add(vm.lathe([(.030, -.030), (.034, -.010), (.040, .004), (.040, .030), (.034, .038)], 12), METAL, f, color=c(GUN))
        add(vm.cylinder(.028, .026, .008, 12, .002), PAINT, f @ tr(0, .036, 0), color=c(RUST))
        # Ear pod with a team light.
        e = tr(.150 * s, .004, -.022) @ rot(z=-90 * s)
        add(vm.cylinder(.052, .044, .036, 14, .007), PAINT, e, color=c(BLACK))
        add(vm.cylinder(.029, .026, .012, 12, .003), "team", e @ tr(0, .032, 0), ao=False)
        add(k.block(.022, .030, .090, .006), METAL, tr(.158 * s, .052, -.040) @ rot(x=-18), color=c(GUN), flat=True)
    # Breather hose down to the harness.
    b.add(vm.tube([(.088, .655, .185), (.115, .640, .190), (.150, .600, .175), (.170, .545, .150)], .014, 6), PAINT, b.bone("torso"), at="torso", color=c(BLACK))


def build(b: vm.Build):
    hips, torso = b.bone("hips"), b.bone("torso")
    body(b, hips, torso)
    canisters(b, torso)
    shield(b, torso)
    chute(b, torso)
    canopy(b)
    leg(b, "leg_l", 1)
    leg(b, "leg_r", -1)
    left_arm(b)
    right_arm(b)
    sash(b)
    helmet(b)
