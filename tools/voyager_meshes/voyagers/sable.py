"""Sable, Assassin (Halcyon): the night watch, who keeps the dark between the
station's lights.

Made by Opus 5.6 (Dec 2026): a sealed black-glass faceplate deep in a sharp
leather hood, one thin eye line across it and three cuts scored in its cheek.
A close sable-brown jerkin under a team sash; a mantle of real sable over the
left shoulder and folded-wing leather over the right; a ragged half-cloak that
fades from brass into night sky, with stars in it. Three crescent charms hang
on the belt and a snuffed dock lantern behind her hip. The crescent blade is
ground like a moon, with its lit edge on the outside of the curve.
"""

import math

import bmesh
import numpy as np
import vm
from vm import Vector, lerp, rot, smoothstep, tr
from voyagers import o6kit as k

INK = "rgb:FFFFFF+ink"    # painted per vertex
PLAIN = "rgb:FFFFFF"      # the same without an outline: linings, small marks
SUIT = "hull+ink"
BRASS = "rgb:C99C52+metal"
STEEL = "rgb:FFFFFF+metal"
EYE, EDGE, CHARM = "var:_eye", "var:_edge", "var:_charm_mat"

LEATHER, LEATHER_DK, LEATHER_LT = "755340", "4A3428", "9A7152"
CLOTH, CLOTH_DK = "B8935A", "7E6140"
NIGHT, BLACK, GLOVE = "231F47", "17141B", "332824"

BODY = k.Skin([(.725, .056, .058), (.68, .100, .078), (.64, .152, .098), (.58, .176, .112), (.50, .172, .124), (.43, .158, .120), (.34, .136, .102),
               (.24, .124, .092), (.15, .132, .098), (.06, .156, .110), (-.02, .166, .118)], 2.4)
THIGH = k.Skin([(.05, .080, .088), (-.08, .083, .092), (-.20, .077, .084), (-.32, .066, .073), (-.44, .057, .063), (-.50, .055, .060)], 2.2)
SHIN = k.Skin([(-.46, .055, .060), (-.54, .057, .068), (-.64, .055, .068), (-.74, .047, .055), (-.84, .041, .046), (-.92, .041, .048)], 2.2)
FLOOR = -.98


# ------------------------------------------------------------------ paint

def flat(h):
    c = tuple(k.srgb(h))
    return lambda co: c


def grain(co, f=26.0):
    x, y, z = co
    return .5 + .25 * (math.sin(x * f + 1.6 * math.sin(y * f * .8)) + math.sin(y * f * 1.2 + 1.5 * math.sin(z * f + x * 7)))


def hide(paint=LEATHER, dark=LEATHER_DK, y0=None, y1=None):
    """Worn leather; darker toward y0 when given."""
    a, d = k.srgb(paint), k.srgb(dark)

    def fn(co):
        t = .72 + .28 * grain(co)
        if y0 is not None:
            t *= .35 + .65 * smoothstep(y0, y1, co[1])
        return tuple(d + (a - d) * t)
    return fn


def under(co):
    """Her suit: the hull paint, dimmed."""
    return (.52, .47, .47)


# ------------------------------------------------------------------ shapes

def rounds(loops, cap0=False, cap1=False):
    """A closed-round skin through loops of points."""
    bm = bmesh.new()
    vs = [[bm.verts.new(p) for p in q] for q in loops]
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
    for q in vs[:-1]:
        mid = sum((v.co for v in q), Vector()) / n
        out += sum(f.normal.dot(v.co - mid) for v in q[::max(1, n // 4)] for f in v.link_faces)
    if out < 0:
        bmesh.ops.reverse_faces(bm, faces=bm.faces)
    return bm


def panel(skin, a0, a1, y0, y1, lift=.014, thick=.012, nu=6, nv=4, point=0.0, edge=.006):
    """A leather panel on a body between two angles, its border let down; the
    lower edge drawn to a point by `point`. Returns (mesh, lower edge)."""
    us = [0, .04] + [lerp(.04, .96, i / nu) for i in range(1, nu)] + [.96, 1]
    vs = [0, .06] + [lerp(.06, .94, j / nv) for j in range(1, nv)] + [.94, 1]
    g, hem = [], []
    for i, u in enumerate(us):
        low = y0 - point * (1 - abs(2 * u - 1)) ** 1.1
        col = []
        for j, v in enumerate(vs):
            rim = i in (0, len(us) - 1) or j in (0, len(vs) - 1)
            col.append(skin.around(lerp(a0, a1, u), lerp(low, y1, v), lift - (edge if rim else 0))[0])
        g.append(col)
        hem.append(skin.around(lerp(a0, a1, u), low + .010, lift + .001)[0])
    return k.shell(g, thick)[0], hem


def crescent(r, w, thick, span=250, n=14):
    """A flat crescent moon in the XY plane, horns up."""
    pts, secs = [], []
    for i in range(n + 1):
        t = i / n
        a = math.radians(-90 + (t - .5) * span)
        h = max(w * math.sin(math.pi * t) ** .8, w * .06) * .5
        q = r - w * .5 + h
        pts.append((math.cos(a) * q, math.sin(a) * q, 0))
        d = thick * (.4 + .6 * h * 2 / w) * .5
        secs.append([(d, 0), (0, h), (-d, 0), (0, -h)])
    return k.sweep(pts, (0, 0, 1), secs)


def star(r):
    """A four-pointed star, facing +Z."""
    bm = bmesh.new()
    rim = [bm.verts.new((math.cos(i * math.pi / 4) * (r if i % 2 == 0 else r * .34), math.sin(i * math.pi / 4) * (r if i % 2 == 0 else r * .34), 0)) for i in range(8)]
    for z in (r * .35, -r * .35):
        c = bm.verts.new((0, 0, z))
        for i in range(8):
            bm.faces.new((rim[i], rim[(i + 1) % 8], c))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    return bm


# ------------------------------------------------------------------ head

HC = Vector((0, .002, .004))
HR = (.104, .132, .126)
# The hood from its opening to its tip: crown (y, z), base (y, z), half width.
HOOD = [((.150, .172), (-.116, .080), .121), ((.168, .144), (-.127, .048), .138), ((.186, .098), (-.132, .004), .148), ((.203, .042), (-.126, -.050), .144),
        ((.222, -.016), (-.098, -.098), .124), ((.243, -.070), (-.040, -.130), .096), ((.265, -.118), (.044, -.156), .065), ((.285, -.160), (.140, -.180), .035), ((.300, -.198), (.283, -.202), .006)]


def on_face(yaw, pitch, lift=0.0):
    a, p = math.radians(yaw), math.radians(pitch)
    d = Vector((math.sin(a) * math.cos(p), math.sin(p), math.cos(a) * math.cos(p)))
    t = k.on_field(face_field, HC, yaw, pitch, lift, .3)[0]
    return Vector(t), d


def face_field(p):
    """The faceplate: a smooth shield with a keel down to a sharp chin."""
    q = k.mirror(p)
    d = k.ell(q, tuple(HC), HR)
    d = k.su(d, k.cap(q, (0, .064, .112), (0, -.082, .114), .016, .020), .050)
    return k.su(d, k.cap(q, (0, -.096, .086), (0, -.116, .102), .028, .016), .035)


def hood_loop(i, n, off=0.0):
    (ty, tz), (by, bz), rx = HOOD[i]
    fold = (0, .002, .005, .007, .006, .004, .002, 0, 0)[i]
    ry, out = math.hypot(ty - by, tz - bz) / 2, []
    for q in range(n):
        a = 2 * math.pi * q / n - math.pi / 2
        c, s = math.cos(a), math.sin(a)
        f = 1 + fold * (math.cos(a * 6 + i * .8) + .6 * math.sin(a * 3 - i)) * (1 - max(0, s) ** 4) / rx
        # Wide at the cheeks, drawn to a ridge along the crown.
        x = c * (rx * f + off) * (1 - .26 * max(0.0, s) ** 2)
        v = s * (1 + off / ry)
        out.append((x, (ty + by) / 2 + v * (ty - by) / 2, (tz + bz) / 2 + v * (tz - bz) / 2))
    return out


def head(b):
    h = b.bone("head")
    # The faceplate, black glass with a sliver of moon caught in it.
    top, low = k.srgb("3E3560"), k.srgb("0E0B14")

    def glass(co):
        x, y, z = co
        c = low + (top - low) * smoothstep(-.05, .12, y + .15 * x) ** 1.4
        moon = math.hypot(x - .030, y - .040) < .052 and math.hypot(x - .012, y - .052) > .052
        return tuple(k.srgb("7D72B4")) if moon and z > 0 else tuple(c)
    pit = [-72, -56, -46, -37, -28, -20, -12, -5, 2, 9, 17, 25, 34, 46, 64]
    b.add(k.sculpt(face_field, HC, k.dense_front(24, 8), pit, .3), STEEL, h, at="head", ao=False, color=glass)
    # The eye: one thin line, dipping a little at the nose, in a dark rail.
    pts = [on_face(lerp(-47, 47, i / 14), 4.5 - 4.5 * abs(i / 7 - 1) ** 1.7, .001)[0] for i in range(15)]
    b.add(k.sweep(pts, (0, 1, 0), [[(q[0] * 1.0, q[1]) for q in k.ring_pts(.0165 * (1 - .5 * abs(i / 7 - 1) ** 3), .006, 6)] for i in range(15)]), PLAIN, h, at="head", ao=False, color=flat("0A080E"))
    b.add(k.sweep([p + Vector((0, 0, .004)) for p in pts[1:-1]], (0, 1, 0), [k.ring_pts(.0095 * (1 - .75 * abs((i + 1) / 7 - 1) ** 3), .0055, 6) for i in range(13)]), EYE, h, at="head", ao=False)
    # Three cuts down her left cheek, one for each mark.
    for i in range(3):
        a = 15 + i * 9
        b.add(vm.tube([on_face(a + 5, -12, .000)[0], on_face(a + 1, -21, .0018)[0], on_face(a - 4, -31, .000)[0]], .0034, 5, [.001, .0036, .001]), PLAIN, h, at="head", ao=False, color=flat("C9BBE8"))
    # Breather: a brass grille either side of the chin keel.
    for s in (-1, 1):
        for i in range(3):
            y = -37 - i * 7
            b.add(vm.tube([on_face(s * 9, y - 1, .001)[0], on_face(s * 25, y + 5, .002)[0]], .0042, 5), BRASS, h, at="head")
    # Bezel where the glass seals into the hood.
    ring = []
    for i in range(36):
        a = 2 * math.pi * i / 36
        ring.append(on_face(62 * math.copysign(abs(math.cos(a)) ** .8, math.cos(a)), 2 + 54 * math.sin(a), .003)[0])
    b.add(k.sweep(ring, (0, 0, 1), k.ring_pts(.0075, .0075, 5), close=True), BRASS, h, at="head")

    # The hood: stiff leather with a beaked brow and a sharp crown.
    n = 24
    loops = [hood_loop(i, n) for i in range(len(HOOD))]
    b.add(rounds(loops, cap1=True), INK, h, at="head", color=hide(LEATHER, LEATHER_DK, -.22, .12))
    lin = rounds([hood_loop(i, n, -.011) for i in range(3)])
    bmesh.ops.reverse_faces(lin, faces=lin.faces)
    b.add(lin, PLAIN, h, at="head", color=flat(NIGHT))
    b.add(k.sweep(loops[0], (0, 0, 1), k.ring_pts(.0135, .0115, 6), close=True), INK, h, at="head", color=flat(LEATHER_LT))
    b.add(k.sweep([Vector(p) + Vector((0, 0, .010)) for p in loops[0]], (0, 0, 1), k.ring_pts(.0045, .0045, 4), close=True), BRASS, h, at="head")
    # Seams: team light along the crown and down the nape, stitching beside.
    m, up = n // 2, Vector((0, .004, 0))
    crown = [Vector(q[m]) + up + Vector((0, 0, .002)) for q in loops]
    nape = [Vector(q[0]) + Vector((0, 0, -.004)) for q in loops[:1:-1]]
    b.add(vm.tube(crown, .0080, 5, [.007, .008, .008, .008, .008, .0075, .0065, .005, .003]), "team", h, at="head", ao=False)
    b.add(vm.tube(nape, .0085, 5, [.004, .006, .008, .009, .009, .009, .009]), "team", h, at="head", ao=False)
    for s in (-1, 1):
        side = [Vector(q[m + s * 4]) * 1.012 for q in loops[:8]]
        b.add(vm.tube(side, .0042, 4), PLAIN, h, at="head", color=flat(LEATHER_LT))


# ------------------------------------------------------------------ torso

def body(b, hips, torso):
    waist = vm.split(torso, hips, .10, .14)
    b.add(BODY.mesh(14, cap0=None), SUIT, waist, at="torso", color=under)
    # Cowl: three rolls of cloth between the collar and the helmet.
    for y, rx, rz, r, tilt in ((.632, .142, .112, .024, 5), (.664, .118, .100, .025, -4), (.694, .096, .088, .024, 6)):
        pts = []
        for i in range(16):
            a = 2 * math.pi * i / 16
            pts.append((math.sin(a) * rx, y + math.cos(a) * -.018 + math.sin(a) * tilt * .0016 + .004 * math.sin(a * 3 + y * 40), math.cos(a) * rz))
        b.add(k.sweep(pts, (0, 1, 0), k.ring_pts(r, r * .85, 6), close=True), INK, torso, at="torso", color=hide(CLOTH, CLOTH_DK))
    # Jerkin: the back, her right front, then the left front lapped over it.
    ys = [.665, .62, .57, .50, .43, .35, .27, .19, .115]
    skin = hide(LEATHER, LEATHER_DK, .02, .40)
    b.add(BODY.sheet(94, 266, ys, .010, .010, 11)[0], INK, waist, at="torso", color=skin)
    b.add(BODY.sheet([-96] * 9, [-6] * 9, ys, .010, .010, 8)[0], INK, waist, at="torso", color=skin)
    lap = [-12, -15, -19, -23, -26, -28, -29, -30, -31]
    b.add(BODY.sheet(lap, [96] * 9, ys, .020, .011, 11)[0], INK, waist, at="torso", color=skin)
    line = [BODY.around(a, y, .021)[0] for a, y in zip(lap, ys)]
    b.add(k.sweep(line, (1, 0, .2), k.ring_pts(.014, .007, 6)), PLAIN, waist, at="torso", color=flat(CLOTH))
    # Toggles down the lap.
    for y in (.560, .485, .345, .285):
        a = float(np.interp(-y, [-q for q in ys], lap))
        pts, nn = zip(*[BODY.around(a + d, y - .002 * abs(d) * .3, .024) for d in (-13, -5, 4, 13)])
        b.add(vm.ribbon(pts, nn, .024, .009), PLAIN, waist, at="torso", color=flat(LEATHER_DK))
        p, q = BODY.around(a - 3, y, .030)
        b.add(k.block(.020, .036, .014, .004), BRASS, waist, at="torso", local=k.place(p, q), flat=True)
    # Shaped seams on the lapped front and the back.
    for a0, a1 in ((52, 36), (128, 150), (232, 210)):
        pts = [BODY.around(lerp(a0, a1, (.64 - y) / .5), y, .0215 if a0 < 90 else .0115)[0] for y in ys[1:]]
        b.add(vm.tube(pts, .0042, 4), PLAIN, waist, at="torso", color=flat(LEATHER_LT))

    # A cloth wrap round her waist, wound in four turns.
    ys = [.262, .246, .228, .210, .190, .172, .152, .134, .112, .094]
    puff = [0, .014, .006, .016, .007, .017, .007, .017, .008, 0]
    wind = [[BODY.around(360 * i / 24, y + .010 * math.sin(math.radians(360 * i / 24 + 40 * (j // 2))), .022 + d)[0] for j, (y, d) in enumerate(zip(ys, puff))] for i in range(25)]
    b.add(k.shell(wind, .010)[0], INK, waist, at="torso", color=hide(CLOTH, CLOTH_DK, .08, .20))

    # The sash: over her right shoulder, down to the left hip and up her back.
    way = [(-46, .640), (-33, .580), (-14, .490), (10, .385), (36, .275), (62, .180), (95, .130), (128, .180), (152, .275), (176, .385), (198, .490), (216, .580), (228, .640)]
    knots = [(Vector(p), Vector(q)) for p, q in [BODY.around(a, y, float(np.interp(a, [128, 152, 176, 198], [.047, .040, .028, .024]))) for a, y in way]] + [(Vector((-.150, .694, 0)), Vector((-.35, 1, 0)))]
    m, pts, nn = len(knots), [], []
    for i in range(m):
        for t in ((0, .5) if i % 13 else (0, .33, .67)):
            c = [knots[(i + d) % m] for d in (-1, 0, 1, 2)]
            w = [(-t + 2 * t * t - t ** 3) / 2, (2 - 5 * t * t + 3 * t ** 3) / 2, (t + 4 * t * t - 3 * t ** 3) / 2, (t ** 3 - t * t) / 2]
            pts.append(sum((q[0] * e for q, e in zip(c, w)), Vector()))
            nn.append(sum((q[1] * e for q, e in zip(c, w)), Vector()).normalized())
    rows, rim = [], []
    for i, (p, q) in enumerate(zip(pts, nn)):
        d = (pts[(i + 1) % len(pts)] - pts[i - 1]).normalized()
        w = d.cross(q).normalized()
        q = w.cross(d)
        rows.append([p + w * (e * .028) + q * f for e, f in ((-1, 0), (-.5, .007), (0, .002), (.5, .007), (1, 0))])
        rim.append([p + w * (e * .040) - q * f for e, f in ((-1, .010), (-.88, .002), (.88, .002), (1, .010))])
    for g, role, c in ((rows, "team", None), (rim, INK, flat(BLACK))):
        b.add(k.shell(g + [g[0]], .008)[0], role, waist, at="torso", ao=role != "team", color=c)

    # Belt, buckle and the drop of leather in front.
    b.add(vm.band(.034, .088, .184, .138, 2.4, .026, 26), INK, hips, at="torso", color=flat(BLACK))
    for y in (.036, .086):
        b.add(vm.band(y - .004, y + .004, .187, .141, 2.4, .010, 26), BRASS, hips, at="torso")
    b.add(k.plate([(-.030, -.026), (.030, -.026), (.040, 0), (.030, .026), (-.030, .026), (-.040, 0)], .018, .005), BRASS, hips, at="torso", local=tr(0, .061, .142), flat=True)
    b.add(crescent(.018, .012, .008, 240, 8), PLAIN, hips, at="torso", local=tr(0, .062, .152) @ rot(z=-90), color=flat(BLACK), flat=True)
    hip = k.Skin([(.06, .170, .122), (-.05, .180, .130), (-.16, .176, .130), (-.30, .150, .126)], 2.4)
    b.add(vm.loft([(-.115, .110, .082, 2.4), (-.05, .160, .112, 2.5), (.04, .170, .118, 2.5)], 20, cap0=.3, cap1=None), SUIT, hips, at="hips", color=under)
    drop, hem = panel(hip, -22, 22, -.150, .050, .004, .011, 4, 4, .070)
    b.add(drop, INK, hips, at="hips", color=hide(LEATHER, LEATHER_DK, -.26, .0))
    b.add(vm.tube(hem, .0055, 4), BRASS, hips, at="hips")
    back, hem = panel(hip, 148, 212, -.200, .050, .004, .011, 5, 4, .060)
    b.add(back, INK, hips, at="hips", color=hide(LEATHER, LEATHER_DK, -.30, .0))
    b.add(vm.tube(hem, .0055, 4), BRASS, hips, at="hips")


def hangings(b):
    # Three crescents on short chains, the middle one lowest.
    c = b.bone("_charms")
    for i in range(3):
        x, d = (i - 1) * .068, -.022 - .034 * (i == 1)
        b.add(vm.tube([(x, .020, .022 - .006 * abs(i - 1)), (x, d + .008, .032 - .006 * abs(i - 1))], .0042, 5), BRASS, c, at="_charms")
        m = tr(x, d - .026, .034 - .006 * abs(i - 1)) @ rot(z=-24)
        b.add(crescent(.030, .0205, .014, 262, 12), CHARM, c, at="_charms", local=m, ao=False, flat=True)
    # Sash knot and two tails at her left hip.
    q = b.bone("_sash")
    face = rot(y=66)
    b.add(vm.ellipsoid(.030, .034, .024, 10, 7), "team", q, at="_sash", local=face @ tr(0, .012, .040), ao=False)
    for l, lean, w, z in ((.33, .045, .070, .036), (.25, -.050, .060, .046)):
        g = []
        for i in range(6):
            u = i / 5 * 2 - 1
            col = []
            for j in range(7):
                t = j / 6
                ww = lerp(.018, w, t ** .7) * .5
                col.append((u * ww + lean * t, -t * l * (1 - .13 * abs(u - .2)), z + .024 * t + math.cos(u * 5) * .007 * t + .007 * math.sin(t * 6)))
            g.append(col)
        a, lin = k.shell(g, .008)
        b.add(a, INK, q, at="_sash", local=face, color=flat(BLACK))
        b.add(lin, PLAIN, q, at="_sash", local=face, color=flat(BLACK))
        # A lit band down the middle of each tail.
        for i0, i1 in ((1, 4),):
            mid = [[Vector(p) + Vector((0, 0, .003)) for p in g[i][:-1]] for i in range(i0, i1 + 1)]
            b.add(k.shell(mid, .003)[0], "team", q, at="_sash", local=face, ao=False)
    # The dock lantern she put out: brass cage, dead glass.
    p = b.bone("_lantern")
    m = tr(-.030, -.105, -.030)
    b.add(vm.tube([(0, .010, 0), (-.020, -.020, -.020), (-.030, -.040, -.030)], .006, 5), PLAIN, p, at="_lantern", color=flat(BLACK))
    b.add(vm.lathe([(.012, .062), (.026, .052), (.040, .040), (.044, .030), (.036, .028)], 10, cap1=False), BRASS, p, at="_lantern", local=m, flat=True)
    b.add(vm.lathe([(.032, .032), (.036, .0), (.032, -.036)], 10), STEEL, p, at="_lantern", local=m, color=flat("2A2738"))
    b.add(vm.lathe([(.036, -.034), (.046, -.038), (.046, -.050), (.034, -.056)], 10), BRASS, p, at="_lantern", local=m, flat=True)
    for i in range(5):
        a = 2 * math.pi * (i + .5) / 5
        x, z = math.sin(a), math.cos(a)
        b.add(vm.tube([(x * .041, .032, z * .041), (x * .043, 0, z * .043), (x * .041, -.038, z * .041)], .0042, 4), BRASS, p, at="_lantern", local=m)


# ------------------------------------------------------------------ mantle and cloak

def mantle_pt(deg, t, lift=0.0):
    a = math.radians(deg)
    ks = [0, .25, .5, .75, 1]
    rx, rz = float(np.interp(t, ks, [.092, .170, .240, .290, .312])), float(np.interp(t, ks, [.090, .124, .150, .168, .180]))
    side = max(0, math.sin(a))
    y = lerp(.738, .565 - .030 * side, t ** 1.7) - .012 * math.cos(a)
    return Vector((math.sin(a) * (rx + lift), y + lift * .8, math.cos(a) * (rz + lift)))


def tuft(p, d, n, length, width):
    """One lock of fur from p along d, curling down off the normal n."""
    side = d.cross(n).normalized()
    pts, secs = [], []
    for t, w in ((0, .7), (.38, 1), (.75, .55), (1, .05)):
        pts.append(p + d * (length * t) + n * (length * (.34 * t - .42 * t * t)))
        secs.append([(width * w * .5, 0), (0, width * w * .30), (-width * w * .5, 0), (0, -width * w * .12)])
    return k.sweep(pts, side, secs)


def mantle(b, torso, arm):
    def rule(co):
        t = smoothstep(.17, .30, co[0]) * .45
        return {torso: 1 - t, arm: t} if t > 0 else {torso: 1.0}
    g = [[mantle_pt(lerp(6, 222, i / 18), t) for t in (0, .2, .4, .6, .8, .96)] for i in range(19)]
    out, lin = k.shell(g, .014)
    b.add(out, INK, rule, at="torso", color=flat("4A3428"))
    b.add(lin, PLAIN, rule, at="torso", color=flat(NIGHT))
    rng = np.random.default_rng(9)
    root, mid, tip = k.srgb("4A3428"), k.srgb("805B42"), k.srgb("D9B07C")
    for r, (t, n) in enumerate(((.92, 18), (.70, 17), (.48, 14), (.26, 11), (.06, 9))):
        for i in range(n):
            deg = lerp(12, 224, (i + .5 * (r % 2) + .25) / n) + rng.uniform(-3, 3)
            p = mantle_pt(deg, t, .004)
            d = (mantle_pt(deg + rng.uniform(-6, 6), min(t + .12, 1.15), .004) - p).normalized()
            s = mantle_pt(deg + 2, t, .004) - mantle_pt(deg - 2, t, .004)
            nn = d.cross(s).normalized()
            if nn.dot(p - Vector((.08, .5, 0))) < 0:
                nn = -nn
            l = rng.uniform(.105, .135) * (1.08 if r == 0 else 1)
            q0, dd = p.copy(), d.copy()

            def fur(co, q0=q0, dd=dd, l=l):
                f = (Vector(co) - q0).dot(dd) / l
                c = root + (mid - root) * smoothstep(.0, .45, f)
                return tuple(c + (tip - c) * smoothstep(.55, 1.0, f))
            b.add(tuft(p, d, nn, l, .058), INK if r == 0 else PLAIN, rule, at="torso", color=fur, flat=False)
    # The night watch's badge pins it at her collar.
    m = k.place(mantle_pt(14, .42, .036), Vector((.20, .22, 1)))
    b.add(vm.lathe([(0, -.010), (.034, -.010), (.036, .002), (.030, .008), (0, .008)], 14), PLAIN, torso, at="torso", local=m @ rot(x=90), color=flat(BLACK))
    b.add(crescent(.044, .026, .020, 262, 16), BRASS, torso, at="torso", local=m @ tr(0, 0, .010) @ rot(z=-38), flat=True)
    b.add(star(.017), CHARM, torso, at="torso", local=m @ tr(.004, .004, .013), ao=False)


TAILS = 5


def hem_y(u):
    f = (u * TAILS) % 1.0
    return lerp(.060, -.400, u ** .85) + .150 * abs(2 * f - 1) ** 1.4


def cloak_pt(u, v, lift=0.0):
    x = lerp(lerp(-.165, .255, u), lerp(-.235, .335, u), v)
    e = abs(2 * u - 1)
    z = -.152 + .055 * e ** 2.5 * (1 - .5 * v) - .025 * v - .050 * v * v
    fold = math.cos(u * 2 * math.pi * TAILS + 3.1) * .020 * (.25 + .75 * v) + math.cos(u * 23 + 1) * .006 * v
    return Vector((x, lerp(.672, hem_y(u), v), z + fold - lift))


def cloak(b, torso):
    c = b.bone("_cloak")
    strips = [b.bone("_cloak_strips[%d]" % i) for i in range(5)]

    def uv(co):
        v = .5
        for _ in range(5):
            x0, x1 = lerp(-.165, -.235, v), lerp(.255, .335, v)
            u = min(max((co[0] - x0) / (x1 - x0), 0), 1)
            v = min(max((.672 - co[1]) / (.672 - hem_y(u)), 0), 1)
        return u, v

    def rule(co):
        u, v = uv(co)
        f = min(max(u * TAILS - .5, 0), 4)
        i = min(int(f), 3)
        s, hold = smoothstep(.12, .48, v), smoothstep(.20, .02, v)
        w = {torso: hold, c: (1 - hold) * (1 - s), strips[i]: s * (1 - f + i), strips[i + 1]: s * (f - i)}
        return {q: e for q, e in w.items() if e > 1e-4}
    brass, mid, night = k.srgb(CLOTH), k.srgb("6E4E5C"), k.srgb(NIGHT)

    def dusk(co):
        u, v = uv(co)
        t = v + .10 * (grain(co, 17) - .5)
        a = brass + (mid - brass) * smoothstep(.22, .52, t)
        a = a + (night - a) * smoothstep(.46, .74, t)
        return tuple(a * (.9 + .1 * math.cos(u * 2 * math.pi * TAILS + 3.1)))
    nu, vs = 40, [0, .07, .15, .24, .34, .44, .54, .64, .74, .83, .92, 1]
    g = [[cloak_pt(i / nu, v) for v in vs] for i in range(nu + 1)]
    out, _ = k.shell(g, .010)
    _, lin = k.shell([q[::2] + q[-1:] for q in g[::2]], .010)
    b.add(out, INK, rule, at="torso", color=dusk)
    b.add(lin, PLAIN, rule, at="torso", color=flat("3A3468"))
    # Stars: five handfuls that twinkle in turn, thicker toward the hem.
    rng = np.random.default_rng(4)
    for i in range(5):
        s = b.bone("_specks[%d]" % i)
        for j in range(5):
            u = (i + .5 + rng.uniform(-.36, .36)) / TAILS
            v = (.48, .60, .70, .80, .89)[j] + rng.uniform(-.03, .03)
            p = cloak_pt(u, v, .004)
            du, dv = cloak_pt(u + .01, v) - cloak_pt(u - .01, v), cloak_pt(u, v - .02) - cloak_pt(u, v + .02)
            nn = du.cross(dv)
            nn = nn if nn.z < 0 else -nn
            b.add(star((.020, .012, .016, .011, .018)[(i * 2 + j) % 5]), CHARM, s, at="torso", local=k.place(p, nn) @ rot(z=rng.uniform(-20, 20)), ao=False)


# ------------------------------------------------------------------ limbs

def leg(b, name, side):
    thigh, shin = b.leg(name, -.47, -.90)
    knee = vm.split(thigh, shin, -.47, .13)
    b.add(vm.loft([(r[0], r[1], r[2], 2.2) for r in THIGH.rings[:-1]] + [(r[0], r[1], r[2], 2.2, 0, -.006) for r in SHIN.rings[1:]], 10, cap0=.4, cap1=None),
          SUIT, knee, at=name, color=under)
    # Thigh: a cloth wrap under two straps.
    wrap, _ = panel(THIGH, -178, 178, -.385, -.210, .007, .008, 12, 2)
    b.add(wrap, INK, thigh, at=name, color=hide(CLOTH_DK, "4E3C2C"))
    for y in (-.240, -.345):
        b.add(vm.band(y - .013, y + .013, float(np.interp(-y, [.2, .32, .44], [.077, .066, .057])) + .016, float(np.interp(-y, [.2, .32, .44], [.084, .073, .063])) + .016, 2.2, .012, 10),
              PLAIN, thigh, at=name, color=flat(BLACK))
    if side < 0:
        # Two spare throwing knives, points down in their sheath.
        for dz in (-.024, .024):
            m = tr(-.096, -.290, dz) @ rot(z=3)
            b.add(k.block(.018, .120, .036, .005, (1, 1.0)), INK, thigh, at=name, local=m, color=flat(LEATHER_DK), flat=True)
            b.add(vm.cylinder(.010, .012, .056, 7), PLAIN, thigh, at=name, local=m @ tr(0, .064, 0), color=flat(BLACK))
            b.add(vm.torus(.012, .0045, 9, 4), BRASS, thigh, at=name, local=m @ tr(0, .128, 0) @ rot(z=90))
            b.add(k.block(.022, .010, .040, .003), BRASS, thigh, at=name, local=m @ tr(0, .062, 0), flat=True)
    # Greave: leather all round, a brass plate down the shin, a moon at the knee.
    gr, _ = panel(SHIN, -176, 176, -.830, -.545, .008, .009, 12, 3)
    b.add(gr, INK, shin, at=name, color=hide(LEATHER, LEATHER_DK, -.86, -.60))
    pl, _ = panel(SHIN, -42, 42, -.800, -.520, .017, .010, 5, 4, .030)
    b.add(pl, INK, shin, at=name, color=hide("BC9152", "7E5C32", -.86, -.62))
    for y in (-.620, -.740):
        rx, rz = SHIN.section(y)
        b.add(vm.band(y - .010, y + .010, rx + .021, rz + .023, 2.2, .010, 11), PLAIN, shin, at=name, color=flat(BLACK))
    kn = vm.split(thigh, shin, -.47, .05)
    b.add(k.shard(k.slate([(0, -.066), (.040, -.034), (.050, .012), (.030, .044), (0, .054), (-.030, .044), (-.050, .012), (-.040, -.034)], .030, -.012, (0, -.006, .036)), .005),
          INK, kn, at=name, local=tr(0, -.474, .056), color=hide(), flat=True)
    b.add(crescent(.040, .020, .014, 220, 10), BRASS, kn, at=name, local=tr(0, -.466, .090), flat=True)
    # Soft boot with a split toe.
    ankle = [(-.800, .046, .052, 2.2), (-.860, .048, .056, 2.2, 0, .002), (-.905, .050, .068, 2.3, 0, .012), (-.935, .053, .096, 2.5, 0, .034), (FLOOR + .020, .054, .112, 2.6, 0, .044)]
    b.add(vm.loft(ankle, 12, cap0=None, cap1=0), INK, shin, at=name, color=flat("2E2420"))
    b.add(vm.loft([(FLOOR, .055, .117, 2.8, 0, .046), (FLOOR + .022, .058, .121, 2.8, 0, .046)], 12, cap0=0, cap1=0), PLAIN, shin, at=name, color=flat(BLACK))
    b.add(k.bar(.007, .030, .070), PLAIN, shin, at=name, local=tr(0, -.944, .130), color=flat(BLACK))
    for y, z, w in ((-.872, .010, .062), (-.902, .022, .074)):
        b.add(vm.band(y - .009, y + .009, .057, w, 2.3, .012, 11, 0, z), PLAIN, shin, at=name, color=flat(CLOTH_DK))
    # Coat skirt on its own pivot: a long leather panel to the side.
    c = b.bone("_coat_l" if side > 0 else "_coat_r")
    skirt = k.Skin([(.02, .118, .124), (-.10, .130, .140), (-.22, .132, .148), (-.40, .132, .156)], 2.2)
    a0, a1 = (28, 146) if side > 0 else (-28, -146)
    g, hem = [], []
    for i in range(12):
        u, col = i / 11, []
        a = lerp(a0, a1, u)
        low = -.225 - .130 * u - .020 * math.sin(math.pi * u)
        for j in range(7):
            y = lerp(.012, low, j / 6)
            q = skirt.around(a, y, .016 * math.sin(u * 13 + 1) * j / 6)[0]
            col.append(q - Vector((.055 * side, 0, 0)))
        g.append(col)
        hem.append(Vector(col[-1]) + Vector((0, .008, 0)))
    at = "_coat_l" if side > 0 else "_coat_r"
    out, lin = k.shell(g, .010)
    b.add(out, INK, c, at=at, color=hide(LEATHER, LEATHER_DK, -.36, -.05))
    b.add(lin, PLAIN, c, at=at, color=flat(NIGHT))
    b.add(vm.tube(hem, .0065, 5), BRASS, c, at=at)
    b.add(vm.tube([Vector(q) for q in g[0]], .0055, 4), PLAIN, c, at=at, color=flat(LEATHER_LT))


def wing(b, upper, side):
    """Right shoulder: leather cut like a folded wing, three feathers deep."""
    for i, (y, rx, ry, rz, p0, p1, spread, point) in enumerate(((.012, .094, .084, .100, 80, 6, 92, 20), (-.040, .090, .078, .096, 34, -16, 82, 30), (-.090, .082, .070, .086, 26, -26, 70, 36))):
        g, hem = [], []
        for c in range(11):
            u = lerp(-1, 1, c / 10)
            a = math.radians(u * spread)
            low = p1 - point * (1 - abs(u)) ** 1.1
            col = []
            for j in range(5):
                q = math.radians(lerp(p0, low, j / 4))
                r = 1.02 if 0 < c < 10 and 0 < j < 4 else .97
                col.append(Vector((side * math.cos(a) * math.cos(q) * rx * r, y + math.sin(q) * ry * r, math.sin(a) * math.cos(q) * rz * r)))
            g.append(col)
            hem.append(col[-1] * 1.02)
        b.add(k.shell(g, .012)[0], INK, upper, at="arm_r", color=hide(LEATHER, LEATHER_DK, y - .10, y + .03))
        b.add(vm.tube(hem, .0062, 5), "team" if i == 0 else BRASS, upper, at="arm_r", ao=i > 0)


def arm(b, name, side):
    upper, fore = b.arm(name, -.29)
    elbow = vm.split(upper, fore, -.29, .12)
    b.add(vm.loft([(.050, .040, .042, 2.1), (.025, .058, .060, 2.1), (-.04, .060, .064, 2.1), (-.12, .053, .057, 2.1), (-.21, .047, .050, 2.1), (-.29, .044, .047, 2.1), (-.36, .049, .051, 2.1),
                   (-.45, .044, .046, 2.1), (-.54, .034, .036, 2.1, 0, .004), (-.590, .030, .033, 2.1, 0, .012)], 10, cap0=.5, cap1=.6), SUIT, elbow, at=name, color=under)
    sleeve = k.Skin([(-.10, .056, .060), (-.20, .048, .051), (-.26, .046, .049)], 2.1)
    for i, y in enumerate((-.150, -.185, -.220)):
        rx, rz = sleeve.section(y)
        b.add(vm.band(y - .011, y + .011, rx + .007, rz + .007, 2.1, .010, 12), PLAIN, upper, at=name, local=rot(z=(3, -3, 2)[i]), color=flat(CLOTH_DK))
    fs = k.Skin([(-.32, .048, .050), (-.36, .049, .051), (-.45, .044, .046), (-.55, .034, .037)], 2.1)
    br, _ = panel(fs, -176, 176, -.560, -.345, .008, .009, 10, 3)
    b.add(br, INK, fore, at=name, color=hide())
    # A guard plate on the outside: nine notches on the right for nine years
    # on watch, a moon on the left.
    out, _ = panel(fs, (90 - 48) * side, (90 + 48) * side, -.545, -.335, .018, .010, 5, 4, .012)
    b.add(out, INK, fore, at=name, color=hide("BC9152", "7E5C32"))
    if side < 0:
        for i in range(9):
            y = -.365 - .018 * i
            pts = [fs.around(-90 + d, y, .0195)[0] for d in (-15, 0, 15)]
            b.add(vm.tube(pts, .0036, 4), PLAIN, fore, at=name, color=flat(BLACK))
    else:
        p, q = fs.around(90, -.435, .021)
        b.add(crescent(.034, .020, .010, 250, 12), PLAIN, fore, at=name, local=k.place(p, q) @ rot(z=-60), color=flat(BLACK))
    for y in (-.350, -.545):
        rx, rz = fs.section(y)
        b.add(vm.band(y - .008, y + .008, rx + .015, rz + .015, 2.1, .010, 12), PLAIN, fore, at=name, color=flat(BLACK))
    return fore


def weapons(b, fore_l):
    # The crescent blade. Its grip runs along Z through her right fist.
    p, f = b.bone("_blade"), b.bone("_fist")
    b.add(k.fist(1, .0165), INK, f, at="_fist", color=flat(GLOVE))
    b.add(k.block(.018, .050, .076, .005), INK, f, at="_fist", local=tr(-.052, .012, 0), color=hide(), flat=True)
    b.add(vm.cylinder(.0165, .0165, .270, 10), PLAIN, p, at="_blade", local=tr(0, 0, -.105) @ rot(x=90), color=flat("5A3E6E"))
    for z in (-.088, -.070, .064, .080, .096, .112):
        b.add(vm.torus(.0165, .0045, 10, 4), PLAIN, p, at="_blade", local=tr(0, 0, z) @ rot(x=90), color=flat(BLACK))
    b.add(vm.lathe([(.012, 0), (.023, .006), (.026, .018), (.018, .032), (0, .036)], 10, cap0=True), BRASS, p, at="_blade", local=tr(0, 0, -.100) @ rot(x=-90), flat=True)
    b.add(vm.torus(.017, .005, 12, 5), BRASS, p, at="_blade", local=tr(0, 0, -.150) @ rot(z=90))
    # Guard: a small moon, horns toward the blade.
    b.add(crescent(.062, .030, .026, 190, 12), BRASS, p, at="_blade", local=tr(0, 0, .182) @ rot(y=-90) @ rot(z=90), flat=True)
    R, n = .55, 20
    spine, sec_s, sec_e, inlay = [], [], [], []
    for i in range(n + 1):
        t = i / n
        a = lerp(-.02, 1.50, t)
        w = .040 + .078 * math.sin(math.pi * min(t * 1.02 + .06, 1)) ** .9
        w *= 1 - smoothstep(.80, 1.0, t) * .96
        o = Vector((0, -math.cos(a), math.sin(a)))
        c = Vector((0, R * (1 - math.cos(a)), .150 + R * math.sin(a)))
        spine.append(c)
        th = .0115 * (1 - .75 * smoothstep(.7, 1, t))
        # Side vector is outward (toward the edge), then across the blade.
        sec_s.append([(-w * .50, th * .55), (-w * .50, -th * .55), (-w * .20, -th), (w * .28, -th * .8), (w * .28, th * .8), (-w * .20, th)])
        sec_e.append([(w * .25, th * .86), (w * .25, -th * .86), (w * .54, 0)])
        inlay.append(c - o * w * .20)
    ends = [Vector((0, -math.cos(lerp(-.02, 1.5, i / n)), math.sin(lerp(-.02, 1.5, i / n)))) for i in range(n + 1)]
    b.add(blade_skin(spine, ends, sec_s), STEEL, p, at="_blade", color=flat("77719A"), flat=True)
    b.add(blade_skin(spine, ends, sec_e), EDGE, p, at="_blade", ao=False, flat=True)
    for s in (-1, 1):
        b.add(vm.tube([q + Vector((s * .0105 * (1 - .75 * smoothstep(.7, 1, i / n)), 0, 0)) for i, q in enumerate(inlay)][2:-4], .0030, 4), BRASS, p, at="_blade")
    # A hook on the back of the blade, near the guard.
    b.add(k.plate([(.188, .010), (.262, .022), (.250, .052), (.232, .078), (.226, .046), (.206, .026)], .014, .004), STEEL, p, at="_blade", local=rot(y=-90) , color=flat("77719A"), flat=True)

    # The throwing knife, point forward and down in her left fist.
    q = b.bone("_knife")
    m = tr(0, -.645, .022) @ rot(x=34)
    b.add(k.fist(-1, .0135), INK, fore_l, at="arm_l", local=m, color=flat(GLOVE))
    b.add(k.block(.018, .050, .076, .005), INK, fore_l, at="arm_l", local=m @ tr(.050, .012, 0), color=hide(), flat=True)
    m = b.mat("_knife").inverted() @ b.mat("arm_l") @ m
    b.add(vm.cylinder(.0135, .0135, .150, 8), PLAIN, q, at="_knife", local=m @ tr(0, 0, -.078) @ rot(x=90), color=flat("5A3E6E"))
    b.add(vm.torus(.016, .005, 10, 4), BRASS, q, at="_knife", local=m @ tr(0, 0, -.094) @ rot(z=90))
    b.add(k.block(.022, .052, .014, .004), BRASS, q, at="_knife", local=m @ tr(0, 0, .076), flat=True)
    leaf, core = [], []
    for z, w in ((.082, .016), (.118, .030), (.165, .024), (.215, .012), (.248, .001)):
        leaf.append([(w, 0), (0, .0075 * min(1, w / .015)), (-w, 0), (0, -.0075 * min(1, w / .015))])
        core.append((0, 0, z))
    b.add(k.sweep(core, (0, 1, 0), leaf), EDGE, q, at="_knife", local=m, ao=False, flat=True)
    b.add(k.sweep([(0, 0, z) for z in (.080, .120, .170, .205)], (0, 1, 0), [k.chamfered(w, t, .002) for w, t in ((.022, .019), (.026, .019), (.018, .017), (.004, .010))]), STEEL, q, at="_knife", local=m, color=flat("77719A"), flat=True)


def blade_skin(spine, outs, sections):
    """A blade through cross sections given along each `outs` and across X."""
    bm = bmesh.new()
    loops = [[bm.verts.new(c + o * a + Vector((d, 0, 0))) for a, d in sec] for c, o, sec in zip(spine, outs, sections)]
    m = len(loops[0])
    for a, b in zip(loops, loops[1:]):
        for i in range(m):
            j = (i + 1) % m
            bm.faces.new((a[i], a[j], b[j], b[i]))
    bm.faces.new(loops[0])
    bm.faces.new(list(reversed(loops[-1])))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    return bm


def build(b: vm.Build):
    hips, torso = b.bone("hips"), b.bone("torso")
    body(b, hips, torso)
    for name, s in (("leg_l", 1), ("leg_r", -1)):
        leg(b, name, s)
    fore = arm(b, "arm_l", 1)
    arm(b, "arm_r", -1)
    wing(b, b.arm("arm_r", -.29)[0], -1)
    cloak(b, torso)
    mantle(b, torso, b.arm("arm_l", -.29)[0])
    hangings(b)
    weapons(b, fore)
    head(b)
