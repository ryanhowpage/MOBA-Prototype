"""Equinox, Fighter (Halcyon): the duelist who settles quarrels evenly.

Made by Opus 5.6 (Dec 2026): a fencer divided down the middle. The right side
is day (ivory enamel edged in brass over midnight cloth), the left side is
night (midnight enamel edged in silver over ivory cloth), so each half wears
the other's color underneath. A sealed fencing helmet carries both on its
mask: a gold half with a dark eye slit and a dark half with a lit one, three
sun rays at one temple and a crescent moon at the other, and the team light
along the crest. On the back stands a real balance scale: a brass beam on a
sliding post, a needle that reads the tilt against a dial, and two pans on
chains, one holding a lit sun and one a dark moon. The sun hilt holds the
bright blade, the moon hilt the dark one.
"""

import math

import bmesh
import numpy as np
import vm
from vm import Vector, lerp, rot, smoothstep, tr
from voyagers import o6kit as k

DAY, NIGHT = -1, 1  # his right side is day, his left side is night
PLATE = {DAY: "hull+ink", NIGHT: "paint2+ink"}
FLAT = {DAY: "rgb:E4DCCB", NIGHT: "rgb:3B4268"}
CLOTH = {DAY: "rgb:2B2F4E+ink", NIGHT: "rgb:CFC3AB+ink"}
CLOTH_FLAT = {DAY: "rgb:2B2F4E", NIGHT: "rgb:CFC3AB"}
BRASS, SILVER = "rgb:D6A650+metal", "rgb:B9C2DE+metal"
EDGE = {DAY: BRASS, NIGHT: SILVER}
BRASS_INK, SILVER_INK = BRASS + "+ink", SILVER + "+ink"
EDGE_INK = {DAY: BRASS_INK, NIGHT: SILVER_INK}
DARK, DARK_FLAT = "rgb:1C1B28+ink", "rgb:1C1B28"
LEATHER = "rgb:6E4A33+ink"
SUN, MOON = "var:_bright", "var:_dark_glow"

BODY = k.Skin([(.765, .088, .078), (.725, .150, .102), (.680, .208, .126), (.600, .232, .146), (.500, .226, .150), (.400, .200, .138), (.300, .176, .124),
               (.220, .172, .122), (.120, .186, .130), (.020, .194, .134)], 2.5)


def half(bm, side):
    """The part of a shape on one side of the middle (x = 0), cut clean."""
    geom = list(bm.verts) + list(bm.edges) + list(bm.faces)
    bmesh.ops.bisect_plane(bm, geom=geom, dist=1e-5, plane_co=(0, 0, 0), plane_no=(-side, 0, 0), clear_outer=True)
    return bm


class Painted:
    """Build, with every plain `rgb:` paint moved into the vertex colors, so all
    of them share a few surfaces."""

    def __init__(self, b):
        self.b = b
        self.bone, self.leg, self.arm = b.bone, b.leg, b.arm

    def add(self, bm, role, *args, **kw):
        if role.startswith("rgb:"):
            c = tuple(k.srgb(role[4:10]))
            role = "rgb:FFFFFF" + role[10:]
            kw["color"] = lambda co: c
        return self.b.add(bm, role, *args, **kw)


def bead(points, r=.0056, segs=3):
    return vm.tube([tuple(p) for p in points], r, segs)


def crescent(radius, wide, thick, start=-125, end=125, n=17, edge=.004):
    """A moon in the XY plane, open toward +Y, widest at the bottom."""
    pts, secs = [], []
    for i in range(n):
        a = math.radians(lerp(start, end, i / (n - 1)))
        w = max(.10, math.cos(math.pi / 2 * min(1, abs(2 * i / (n - 1) - 1))) ** .8)
        r = radius - wide * w / 2
        pts.append((math.sin(a) * r, -math.cos(a) * r, 0))
        secs.append(k.chamfered(thick * lerp(.55, 1, w), wide * w, min(edge, wide * w * .3)))
    return k.sweep(pts, (0, 0, 1), secs)


# ------------------------------------------------------------------ helmet

C = (0, .0, 0)


def helm_field(p):
    q = k.mirror(p)
    d = k.ell(p, (0, .022, -.012), (.130, .142, .148))
    d = k.su(d, k.ell(p, (0, -.050, .040), (.092, .092, .098)), .07)
    d = k.su(d, k.cap(q, (0, .070, .108), (0, -.108, .112), .020, .016), .06)   # the keel of the mask
    return k.su(d, k.ell(p, (0, -.085, -.045), (.100, .055, .092)), .05)


def on(yaw, pitch, lift=0.0):
    return k.on_field(helm_field, C, yaw, pitch, lift, .35)


def mask_edge(a):
    """The mask's lower and upper pitch at an angle from the middle."""
    t = min(1, a / 66)
    return lerp(-46, -4, t ** 2.1), lerp(38, 13, t ** 1.9)


def helmet(b):
    h, torso = b.bone("head"), b.bone("torso")
    neck = [(-.200, .076, .072, 2)]
    for i in range(3):
        y = -.180 + i * .024
        neck += [(y, .084, .080, 2), (y + .012, .073, .070, 2)]
    b.add(vm.loft(neck + [(-.10, .078, .076, 2)], 14, cap0=None, cap1=None), DARK_FLAT, vm.split(h, torso, -.16, .06), at="head")
    for s in (DAY, NIGHT):
        shell = half(k.sculpt(helm_field, C, k.dense_front(16, 14), [-78, -64, -52, -40, -28, -16, -4, 8, 20, 32, 44, 56, 68, 80]), s)
        b.add(shell, PLATE[s], h, at="head")
        # The mask: one opaque sheet from the keel to the ear on each side.
        g = []
        for i in range(10):
            a = lerp(.6, 66, i / 9)
            lo, hi = mask_edge(a)
            g.append([on(s * a, lerp(lo, hi, j / 7), .006)[0] for j in range(8)])
        out, _ = k.shell(g, .008)
        b.add(out, "rgb:F0CF86+metal" if s == DAY else "rgb:141627+metal", h, at="head")
        rim = [c[-1] for c in g] + [c[0] for c in reversed(g)]
        b.add(bead(rim, .0085, 5), EDGE[s], h, at="head")
        # Eye slit: dark on the gold half, lit on the dark half.
        slit = [on(s * a, lerp(-2, 13, a / 50), .012)[0] for a in (10, 20, 30, 40, 51)]
        lens = [k.chamfered(w, .010, .003) for w in (.012, .022, .023, .017, .004)]
        b.add(k.sweep(slit, (0, 1, 0), lens), DARK_FLAT if s == DAY else SUN, h, at="head", ao=False, flat=True)
        # Breather cuts under the mask's cheek.
        for i in range(3):
            a = 13 + i * 8
            pts = [on(s * (a + j * 2), -15 + i - j * (6.5 - i), .0085)[0] for j in range(3)]
            b.add(bead(pts, .0042, 4), "rgb:7C5A26" if s == DAY else SILVER, h, at="head", ao=False)
        # Ear hub: the hinge of the mask.
        p, n = on(s * 88, -3, -.004)
        q = k.place(p, n) @ rot(x=90)
        b.add(vm.lathe([(.044, -.004), (.046, .010), (.038, .020)], 16), DARK, h, at="head", local=q)
        b.add(vm.torus(.034, .006, 16, 4), EDGE[s], h, at="head", local=q @ tr(0, .020, 0))
        b.add(vm.ellipsoid(.018, .010, .018, 10, 5), EDGE[s], h, at="head", local=q @ tr(0, .020, 0))
        # Nape lames.
        for j, (lo, hi) in enumerate(((-34, -12), (-8, 14))):
            lame, _ = k.shell([[on(s * lerp(108, 171, i / 5), lerp(lo, hi, t / 2), .007)[0] for t in range(3)] for i in range(6)], .009)
            b.add(lame, CLOTH_FLAT[s], h, at="head")
    # Mask details: rays engraved in the gold, stars pinned on the dark.
    for a0, p0, a1, p1 in ((12, 14, 13, 31), (24, 17, 30, 31), (36, 18, 47, 25)):
        b.add(bead([on(DAY * lerp(a0, a1, t), lerp(p0, p1, t), .0075)[0] for t in (0, .5, 1)], .0038, 4), "rgb:9C7230", h, at="head", ao=False)
    stars = [(16, 27), (28, 20), (38, 26), (50, 18)]
    for a, p in stars:
        q, n = on(a, p, .008)
        b.add(vm.ellipsoid(.0062, .0062, .003, 6, 4), "rgb:E9EEFF", h, at="head", local=k.place(q, n), ao=False)
    b.add(bead([on(a, p, .0065)[0] for a, p in stars], .0018, 3), SILVER, h, at="head", ao=False)

    # The crest: a low blade over the seam, the team light along its top.
    arc = [(on(0, p, 0)[0], on(0, p, 0)[1]) for p in (36, 50, 64, 78)] + [on(180, p, 0) for p in (86, 72, 56, 40, 24, 6, -12)]
    line = [q + n * .010 for q, n in arc]
    hts = [.018, .030, .038, .042, .042, .040, .038, .034, .030, .024, .016]
    b.add(k.sweep([tuple(p) for p in line], (1, 0, 0), [k.chamfered(.030, x, .006) for x in hts]), DARK, h, at="head", flat=True)
    lit = [q + n * (.010 + x * .5) for (q, n), x in zip(arc, hts)]
    b.add(k.sweep([tuple(p) for p in lit], (1, 0, 0), k.chamfered(.017, .016, .004)), "team", h, at="head", ao=False, flat=True)
    # The keel of the mask below it, also in the team's color.
    keel = [on(0, p, .008)[0] for p in (33, 18, 2, -14, -30, -44)]
    b.add(k.sweep([tuple(p) for p in keel], (1, 0, 0), k.chamfered(.026, .018, .004)), DARK_FLAT, h, at="head", flat=True)
    b.add(k.sweep([tuple(p) for p in [on(0, p, .017)[0] for p in (30, 16, 2, -12, -26)]], (1, 0, 0), k.chamfered(.012, .008, .002)), "team", h, at="head", ao=False, flat=True)

    # Day's temple: three sun rays. Night's temple: a crescent moon.
    p, n = on(DAY * 96, 24, -.006)
    base = tr(*p)
    for i, (z, ln) in enumerate(((14, .150), (44, .185), (74, .140))):
        ray = [(-.017, 0), (.017, 0), (.021, ln * .30), (.006, ln * .94), (0, ln), (-.006, ln * .94), (-.021, ln * .30)]
        b.add(k.plate(ray, .018, .005), BRASS_INK, h, at="head", local=base @ rot(x=-14 - 4 * i) @ rot(z=z), flat=True)
    b.add(vm.ellipsoid(.034, .034, .024, 10, 5), BRASS_INK, h, at="head", local=base @ rot(y=-90))
    p, n = on(NIGHT * 96, 24, -.006)
    b.add(crescent(.098, .052, .022, -112, 140, 17), SILVER_INK, h, at="head", local=tr(*p) @ tr(.052, .066, -.018) @ rot(x=-16) @ rot(z=-8), flat=True)
    b.add(vm.ellipsoid(.030, .030, .024, 12, 6), SILVER_INK, h, at="head", local=tr(*p) @ rot(y=90))


# ------------------------------------------------------------------ body

def body(b, hips, torso):
    waist = vm.split(torso, hips, .17, .14)
    for s in (DAY, NIGHT):
        b.add(half(vm.loft([(-.145, .080, .070, 2.3), (-.09, .150, .115, 2.4), (-.02, .190, .134, 2.5), (.06, .190, .134, 2.5)], 24, cap0=.4, cap1=None), s), CLOTH[s], hips, at="hips")
        b.add(half(BODY.mesh(26, cap0=None), s), CLOTH[s], waist, at="torso")
        # Quilted channels round the waist, where the jacket bends.
        for y in (.150, .182, .214, .246):
            b.add(bead([BODY.around(s * a, y, .001)[0] for a in range(2, 179, 22)], .0100, 4), CLOTH_FLAT[s], waist, at="torso")

        # Cuirass: a breast plate with a keel, a belly lame, a back plate.
        ys = [.700, .660, .600, .530, .460, .395, .340]
        inner = [24, 11, 3, 2, 2, 2, 2]
        outer = [60, 70, 80, 82, 80, 74, 58]
        plate, _ = BODY.sheet([s * a for a in inner], [s * a for a in outer], ys, .014, .018, 9)
        for v in plate.verts:  # the keel
            v.co.z += .020 * math.exp(-(v.co.x / .050) ** 2) * smoothstep(.70, .56, v.co.y) * smoothstep(.30, .42, v.co.y)
        b.add(plate, PLATE[s], torso, at="torso")
        b.add(bead([BODY.around(s * a, y, .016)[0] for a, y in zip(outer, ys)]), EDGE[s], torso, at="torso")
        b.add(bead([BODY.around(s * a, .698, .016)[0] for a in (24, 36, 48, 60)]), EDGE[s], torso, at="torso")
        # A channel across the breast, following the plate.
        chan = []
        for a, y in ((14, .470), (32, .452), (50, .462), (68, .500), (78, .560)):
            q, n = BODY.around(s * a, y, .016)
            chan.append(q + Vector((0, 0, .020 * math.exp(-(q.x / .050) ** 2))))
        b.add(bead(chan), EDGE[s], torso, at="torso")
        lame, _ = BODY.sheet([s * 3, s * 3, s * 3], [s * 66, s * 70, s * 62], [.345, .310, .272], .008, .012, 7)
        b.add(lame, PLATE[s], waist, at="torso")
        bys = [.715, .66, .58, .48, .39, .325]
        back, _ = BODY.sheet([s * a for a in (128, 112, 104, 106, 112, 128)], [s * 177] * 6, bys, .013, .016, 8, back=True)
        b.add(back, PLATE[s], torso, at="torso")
        b.add(bead([BODY.around(s * a, y, .015)[0] for a, y in zip((128, 112, 104, 106, 112, 128), bys)]), EDGE[s], torso, at="torso")
        # Side straps with buckles.
        for y in (.545, .425):
            pts = [BODY.around(s * a, y, .017) for a in (76, 86, 96, 106)]
            b.add(vm.ribbon([p for p, _ in pts], [n for _, n in pts], .026, .010), LEATHER, torso, at="torso")
            p, n = BODY.around(s * 91, y, .022)
            b.add(k.block(.030, .036, .010, .003), EDGE[s], torso, at="torso", local=k.place(p, n), flat=True)
        # Shoulder strap, front plate to back plate.
        pts, nrm = [], []
        for x, y, z in ((.120, .690, .082), (.128, .718, .044), (.130, .728, 0), (.128, .718, -.046), (.120, .690, -.084)):
            pts.append(Vector((x * s, y, z)))
            nrm.append(Vector((x * s * .4, 1, z * 9)))
        b.add(vm.ribbon(pts, nrm, .060, .016), PLATE[s], torso, at="torso")
        # High fencing bib: two standing leaves that part at the throat.
        g = []
        for i in range(9):
            deg = lerp(9, 172, i / 8)
            a, rise = math.radians(deg) * s, lerp(.040, .080, smoothstep(15, 110, deg))
            z0, z1 = (.128, .172) if deg < 90 else (.112, .130)
            g.append([(math.sin(a) * lerp(.140, .184, v), .690 + rise * v, math.cos(a) * lerp(z0, z1, v)) for v in (0, .5, 1)])
        leaf, lining = k.shell(g, .009)
        b.add(leaf, PLATE[s], torso, at="torso")
        b.add(lining, CLOTH_FLAT[s], torso, at="torso")
        b.add(bead([c[-1] for c in g]), EDGE[s], torso, at="torso")

    # The even badge: half gold, half dark, on the breastbone.
    p = BODY.on(0, .575, .036)[0]
    q = tr(*p) @ rot(x=90)
    for s in (DAY, NIGHT):
        b.add(half(vm.cylinder(.040, .040, .016, 20), s), "rgb:F0CF86+metal" if s == DAY else "rgb:141627+metal", torso, at="torso", local=q)
        b.add(half(vm.ellipsoid(.017, .010, .017, 12, 6), s), DARK_FLAT if s == DAY else SUN, torso, at="torso", local=q @ tr(0, .015, 0), ao=False)
    b.add(vm.torus(.041, .0070, 22, 5), BRASS, torso, at="torso", local=q @ tr(0, .013, 0))

    # Belt: the team light between two rails, with a round buckle.
    b.add(vm.band(.058, .092, .206, .150, 2.5, .026, 24), "team", hips, at="hips", ao=False)
    for y in (.050, .100):
        b.add(vm.band(y - .009, y + .009, .211, .155, 2.5, .034, 24), DARK_FLAT, hips, at="hips")
    d = tr(0, .075, .150) @ rot(x=90)
    b.add(vm.lathe([(.046, -.010), (.048, .008), (.040, .018), (.034, .010), (0, .010)], 20, True, False), BRASS_INK, hips, at="hips", local=d)
    for s in (DAY, NIGHT):
        b.add(half(vm.cylinder(.034, .034, .004, 18), s), FLAT[DAY] if s == DAY else DARK_FLAT, hips, at="hips", local=d @ tr(0, .010, 0))
    # Dueling balance weights on a ring at the right hip.
    w = b.bone("_weights")
    b.add(vm.torus(.020, .0048, 12, 4), SILVER, w, at="_weights", local=tr(-.006, .008, 0) @ rot(z=90))
    for i, (z, ln, r) in enumerate(((-.034, .060, .017), (0, .082, .021), (.036, .050, .014))):
        b.add(bead([(-.008, .0, z * .3), (-.016, -ln * .5, z * .8), (-.018, -ln, z)], .0036, 3), DARK_FLAT, w, at="_weights")
        b.add(vm.lathe([(.007, 0), (.007, -.012), (r * .55, -.016), (r, -.026), (r, -.026 - r * 1.7), (r * .8, -.032 - r * 1.7)], 10), BRASS_INK, w, at="_weights", local=tr(-.018, -ln, z))


def tails(b):
    """Two long coat tails: each hangs behind its own leg, so a kick lifts it."""
    hips = b.bone("hips")
    for s, name, leg in ((NIGHT, "_tail_l", "leg_l"), (DAY, "_tail_r", "leg_r")):
        t = b.bone(name)
        g = []
        for i in range(9):
            u = i / 8
            col = []
            for j in range(8):
                v = j / 7
                x = lerp(-.136, lerp(.075, .105, v), u) + (.0 if u > 0 else .020 * v)
                x = lerp(-.136 + .034 * v ** 1.5, .078 + .034 * v, u)
                fold = .013 * math.sin(u * math.pi * 3.2 + .4) * smoothstep(.05, .6, v)
                low = -.560 - .075 * (1 - abs(2 * u - .9))
                col.append((x * s, .008 + (low - .008) * v, .012 + .052 * max(0, u - .55) * (1 - v) * 2 - .078 * v ** 1.1 + fold))
            g.append(col)
        out, lining = k.shell(g, .009)
        rule = lambda co, t=t: {hips: 1 - smoothstep(.01, -.06, co[1]), t: smoothstep(.01, -.06, co[1])}
        # The sheet's near side faces the leg, so the far one is the outside.
        b.add(out, CLOTH_FLAT[s], rule, at=name)
        b.add(lining, PLATE[s], rule, at=name)
        hem = [c[-1] for c in g]
        edge = [tuple(c) for c in g[0][1:]] + hem[1:] + list(reversed([tuple(c) for c in g[-1][1:-1]]))
        b.add(bead(edge, .0062), EDGE[s], rule, at=name)
        # A sun or a moon near the hem, on the outside of the cloth.
        c = Vector(g[4][5]) + Vector((0, 0, -.006))
        q = tr(*c) @ rot(x=8)
        if s == DAY:
            b.add(vm.cylinder(.024, .024, .008, 14), BRASS, t, at=name, local=q @ rot(x=-90))
            for a in range(0, 360, 45):
                b.add(k.bar(.008, .022, .007), BRASS, t, at=name, local=q @ rot(z=a) @ tr(0, .042, -.004), flat=True)
        else:
            b.add(crescent(.044, .026, .010, n=11, edge=.002), SILVER, t, at=name, local=q @ rot(z=-55) @ tr(0, 0, -.005), flat=True)


# ------------------------------------------------------------------ limbs

def leg(b, name, s):
    o = -s  # the trousers wear the other half's color
    thigh, shin = b.leg(name, -.50, -.90)
    knee = vm.split(thigh, shin, -.50, .12)
    b.add(vm.loft([(.05, .086, .096, 2.1), (-.06, .100, .108, 2.1), (-.17, .102, .108, 2.1), (-.28, .096, .102, 2.1), (-.38, .084, .090, 2.1), (-.455, .070, .076, 2.1), (-.53, .062, .068, 2.1),
                   (-.62, .060, .066, 2.1)], 14, cap0=.5, cap1=None), CLOTH[s], knee, at=name)
    sk = k.Skin([(.05, .086, .096), (-.06, .100, .108), (-.17, .102, .108), (-.28, .096, .102), (-.38, .084, .090), (-.455, .070, .076)], 2.1)
    # Tasset: two lames over the front of the thigh.
    for j, (y0, y1, a0, a1) in enumerate(((.050, -.085, -26, 96), (-.070, -.195, -20, 86))):
        g = []
        for i in range(8):
            u = i / 7
            low = y1 - .026 * math.sin(math.pi * u)
            g.append([sk.around(s * lerp(a0, a1, u), lerp(y0, low, t), .020 - j * .007)[0] for t in (0, .5, 1)])
        out, _ = k.shell(g, .010)
        b.add(out, PLATE[s], thigh, at=name)
        b.add(bead([c[-1] for c in g]), EDGE[s], thigh, at=name)
    # Trouser band above the knee.
    b.add(vm.band(-.425, -.398, .086, .092, 2.1, .014, 14), CLOTH_FLAT[o], thigh, at=name)

    # Tall fencing boot, flat soled.
    b.add(vm.loft([(-.955, .044, .098, 2.5, 0, .044), (-.925, .050, .100, 2.4, 0, .036), (-.890, .050, .078, 2.2, 0, .014), (-.845, .047, .056, 2.1, 0, -.002), (-.77, .054, .062, 2.1, 0, -.006),
                   (-.68, .068, .076, 2.1, 0, -.008), (-.60, .071, .078, 2.1, 0, -.004), (-.545, .073, .080, 2.1)], 14, cap0=0, cap1=None), CLOTH[o], shin, at=name)
    b.add(vm.loft([(-.980, .046, .112, 2.8, 0, .046), (-.958, .053, .120, 2.8, 0, .046), (-.940, .052, .112, 2.7, 0, .044)], 16, cap0=0, cap1=0), DARK, shin, at=name)
    b.add(vm.sphere_patch(.054, -85, 85, 0, 78, 10, 4, ry=.044, rz=.072, center=(0, -.948, .080)), PLATE[s], shin, at=name)
    # Greave with a sharp ridge.
    gs = k.Skin([(-.86, .050, .060), (-.77, .058, .064), (-.68, .072, .076), (-.60, .076, .082), (-.54, .078, .085)], 2.1)
    g = []
    for i in range(9):
        u = -1 + i / 4
        g.append([gs.around(u * 78, lerp(-.560, -.862 + .030 * abs(u), t), .008 + .016 * max(0, 1 - 2 * abs(u)))[0] for t in (0, .25, .5, .75, 1)])
    out, _ = k.shell(g, .010)
    b.add(out, PLATE[s], shin, at=name)
    for c in (g[0], g[-1]):
        b.add(bead(c), EDGE[s], shin, at=name)
    b.add(bead([c[-1] for c in g]), EDGE[s], shin, at=name)
    for y in (-.655, -.775):
        rx, rz = (.074, .081) if y > -.7 else (.060, .067)
        pts = [(math.sin(a) * rx, y, math.cos(a) * rz - .004) for a in np.radians(np.linspace(80, 280, 8))]
        b.add(vm.ribbon(pts, [(p[0], 0, p[2]) for p in pts], .022, .010), LEATHER, shin, at=name)
    # Knee cup: a sun by day, a moon by night.
    kb = vm.split(thigh, shin, -.50, .05)
    b.add(vm.ellipsoid(.064, .072, .034, 14, 8), PLATE[s], kb, at=name, local=tr(0, -.500, .070))
    q = tr(0, -.500, .104)
    if s == DAY:
        b.add(vm.ellipsoid(.024, .024, .010, 12, 5), BRASS, kb, at=name, local=q)
        for a in range(0, 360, 60):
            b.add(k.bar(.007, .018, .008), BRASS, kb, at=name, local=q @ rot(z=a) @ tr(0, .036, -.006), flat=True)
    else:
        b.add(crescent(.040, .024, .012, n=11, edge=.002), SILVER, kb, at=name, local=q @ tr(0, 0, -.002) @ rot(z=-40), flat=True)


def arm(b, name, hand, s):
    o = -s
    upper, fore = b.arm(name, -.30)
    elbow = vm.split(upper, fore, -.30, .10)
    b.add(vm.loft([(.040, .040, .044, 2), (.015, .064, .070, 2), (-.05, .070, .074, 2), (-.13, .062, .066, 2), (-.22, .053, .056, 2), (-.30, .048, .052, 2), (-.38, .050, .053, 2), (-.48, .044, .046, 2)],
                  12, cap0=.5, cap1=None), CLOTH[s], elbow, at=name)
    # Sleeve gathers at the elbow.
    for y in (-.262, -.300, -.338):
        b.add(vm.torus(.049, .0085, 11, 3), CLOTH_FLAT[s], elbow, at=name, local=tr(0, y, 0))
    # Pauldron: a ribbed sun shell by day, stacked moon lames by night.
    out_x = lambda a, p, r=1.0: (s * .016 + s * math.sin(math.radians(a)) * math.cos(math.radians(p)) * .098 * r, -.012 + math.sin(math.radians(p)) * .098 * r,
                                 math.cos(math.radians(a)) * math.cos(math.radians(p)) * .104 * r)
    if s == DAY:
        g = []
        for i in range(17):
            a = lerp(-14, 194, i / 16)
            f = 1.0 + (.045 if i % 2 else 0)
            tip = -.32 if i % 2 else -.14
            g.append([out_x(a, p, r * (1 + (f - 1) * w)) for p, r, w in ((86, 1, 0), (62, 1.02, .5), (34, 1.05, 1), (8, 1.08, 1), (tip * 60, 1.10, 1))])
        shell, _ = k.shell(g, .010)
        b.add(shell, PLATE[s], upper, at=name)
        b.add(bead([c[-1] for c in g]), EDGE[s], upper, at=name)
        for c in g[2:16:2]:
            b.add(bead([Vector(q) + Vector((0, .002, 0)) for q in c[1:4]], .0048, 3), EDGE[s], upper, at=name)
        b.add(vm.ellipsoid(.030, .018, .030, 12, 6), BRASS_INK, upper, at=name, local=tr(s * .018, .088, 0))
    else:
        for j, (p0, p1, r) in enumerate(((88, 34, 1.10), (40, 4, 1.05), (10, -26, 1.0))):
            g = [[out_x(lerp(-12, 192, i / 12), lerp(p0, p1 - 9 * math.sin(math.pi * i / 12), t), r + .02 * t) for t in (0, .5, 1)] for i in range(13)]
            shell, _ = k.shell(g, .009)
            b.add(shell, PLATE[s], upper, at=name)
            b.add(bead([c[-1] for c in g]), EDGE[s], upper, at=name)
        b.add(vm.ellipsoid(.032, .016, .032, 10, 5), SILVER, upper, at=name, local=tr(s * .016, .096, 0))
        b.add(crescent(.036, .022, .012, n=11, edge=.002), SILVER, upper, at=name, local=tr(.114, .040, 0) @ rot(y=90) @ rot(x=-26), flat=True)
    # Team band on the upper arm.
    b.add(vm.band(-.192, -.168, .066, .070, 2, .012, 14), "team", upper, at=name, ao=False)

    # Dueling gauntlet with a flared, pointed cuff.
    g = []
    for i in range(17):
        a = 2 * math.pi * i / 16
        outw = max(0, math.sin(a) * s) ** 2
        g.append([(math.sin(a) * r, y + (.026 * outw if j == 0 else 0), math.cos(a) * r * 1.05) for j, (y, r) in enumerate(((-.372, .074), (-.42, .062), (-.49, .054), (-.565, .048)))])
    _, lining = k.shell(g, .008)
    b.add(lining, DARK_FLAT, fore, at=name)
    # The outside is one closed sleeve: a seam would draw its own ink line.
    sleeve = vm.loft([(-.372, .074, .0777, 2), (-.42, .062, .0651, 2), (-.49, .054, .0567, 2), (-.565, .048, .0504, 2)], 16, cap0=None, cap1=None)
    for v in sleeve.verts:
        if v.co.y > -.373:
            v.co.y += .026 * max(0, v.co.x * s / .074) ** 2
    b.add(sleeve, PLATE[s], fore, at=name)
    b.add(bead([c[0] for c in g], .0060), EDGE[s], fore, at=name)
    b.add(vm.band(-.584, -.560, .054, .055, 2, .016, 14), EDGE[s], fore, at=name)
    for y in (-.445, -.475, -.505):
        b.add(bead([(math.sin(math.radians(a)) * s * .061, y, math.cos(math.radians(a)) * .063) for a in (55, 90, 125)], .0045), EDGE[s], fore, at=name)
    h = b.bone(hand)
    b.add(k.fist(s, .024), DARK if s == DAY else CLOTH[s], h, at=hand, local=tr(0, -.020, 0))


# ------------------------------------------------------------------ blades

def sword(b, name, s):
    p = b.bone(name)
    base = tr(0, -.02, 0) @ rot(z=35)

    def add(bm, role, local=None, **kw):
        b.add(bm, role, p, at=name, local=base @ local if local else base, **kw)

    zs = [.075, .14, .30, .50, .70, .86, .98, 1.07, 1.13]
    ws = [.031, .039, .044, .047, .050, .050, .041, .023, .002]
    ts = [.015, .015, .015, .0145, .014, .013, .011, .008, .001]
    pts = [(0, 0, z) for z in zs]
    diamond = [[(t, 0), (0, w), (-t, 0), (0, -w)] for w, t in zip(ws, ts)]
    if s == DAY:
        add(k.sweep(pts, (1, 0, 0), diamond), SUN, ao=False, flat=True)
        for x in (-1, 1):
            add(k.sweep([(x * .0155, 0, z) for z in (.08, .20, .36, .48)], (1, 0, 0), [k.chamfered(.006, w, .002) for w in (.022, .020, .015, .004)]), BRASS, flat=True)
    else:
        add(k.sweep(pts, (1, 0, 0), diamond), "rgb:20233F+metal+ink", flat=True)
        for y in (-1, 1):  # a ground silver edge, so the dark blade reads on dark floors
            add(k.sweep([(0, y * (w - .002), z) for z, w in zip(zs[1:], ws[1:])], (1, 0, 0), k.ring_pts(.0050, .0050, 4)), SILVER)
        for x in (-1, 1):
            add(k.sweep([(x * .0145, 0, z) for z in (.10, .40, .70, .92)], (1, 0, 0), [k.chamfered(.007, w, .002) for w in (.018, .016, .014, .004)]), MOON, ao=False, flat=True)
    metal = EDGE_INK[s]
    # Grip with a wire wrap, collar, pommel in the team's color.
    add(k.sweep([(0, 0, -.085), (0, 0, .062)], (1, 0, 0), k.ring_pts(.020, .020, 9)), LEATHER)
    for i in range(5):
        add(vm.torus(.0205, .0034, 9, 3), EDGE[s], tr(0, 0, -.074 + i * .030) @ rot(x=90))
    add(vm.lathe([(.020, -.086), (.027, -.092), (.022, -.104)], 9), metal, rot(x=90))
    add(vm.ellipsoid(.032, .032, .032, 10, 6), "team", tr(0, 0, -.130), ao=False)
    add(k.block(.046, .060, .030, .006), metal, tr(0, 0, .066), flat=True)
    if s == DAY:
        # Sun guard: a disc with eight rays.
        add(vm.cylinder(.048, .048, .014, 16, .004), metal, tr(0, 0, .050) @ rot(x=90))
        for a in range(0, 360, 45):
            ln = .046 if a % 90 == 0 else .030
            ray = [(-.011, .040), (.011, .040), (.002, .050 + ln), (-.002, .050 + ln)]
            add(k.plate(ray, .012, .003), metal, tr(0, 0, .057) @ rot(z=a), flat=True)
    else:
        # Moon guard: a crescent whose horns catch the other blade.
        add(crescent(.098, .040, .020, -112, 112, 17), metal, tr(0, 0, .128) @ rot(y=90) @ rot(z=90), flat=True)
    # Knuckle bow from the guard to the pommel.
    add(bead([(0, -.040, .052), (0, -.074, .030), (0, -.078, -.040), (0, -.056, -.096), (0, -.020, -.106)], .0075, 5), metal)


# ------------------------------------------------------------------ scale

def scale(b, torso):
    """The balance on his back: sheath, sliding post with a dial, beam, pans."""
    y, m = b.bone("_yoke"), b.bone("_post")
    # Sheath bolted to the back plate.
    b.add(vm.lathe([(.020, .330), (.030, .345), (.030, .640), (.036, .648), (.036, .668), (.026, .674)], 9), DARK, torso, at="torso", local=tr(0, 0, -.186))
    for yy in (.390, .560):
        b.add(k.block(.120, .040, .034, .006), BRASS_INK, torso, at="torso", local=tr(0, yy, -.172), flat=True)
        for s in (-1, 1):
            b.add(vm.ellipsoid(.009, .009, .006, 8, 4), DARK_FLAT, torso, at="torso", local=tr(.045 * s, yy, -.190))
    b.add(k.block(.016, .100, .016, .003), "team", torso, at="torso", local=tr(0, .475, -.216), ao=False, flat=True)
    # Post and dial. The post slides in the sheath when the scale rises.
    b.add(vm.lathe([(.013, -.300), (.013, -.020), (.022, -.012), (.022, .010)], 10), SILVER, m, at="_post", local=tr(0, 0, -.026))
    arc = [(math.sin(a) * .120, .020 + math.cos(a) * .120, -.036) for a in np.radians(np.linspace(-62, 62, 13))]
    b.add(k.sweep(arc, (0, 0, 1), k.chamfered(.010, .022, .003)), "rgb:EDE4D0+ink", m, at="_post", flat=True)
    for i, a in enumerate(range(-50, 51, 20 if False else 25)):
        b.add(k.bar(.006, .016 if i != 2 else .024, .016), DARK_FLAT if i != 2 else "team", m, at="_post", local=tr(0, .020, -.036) @ rot(z=a) @ tr(0, .120, 0), ao=False, flat=True)
    for s in (-1, 1):
        a = math.radians(58) * s
        b.add(bead([(0, .0, -.030), (math.sin(a) * .060, .020 + math.cos(a) * .045, -.034), (math.sin(a) * .118, .020 + math.cos(a) * .118, -.036)], .0055), BRASS, m, at="_post")

    # The beam: deep at the middle, slim at the ends, curled over the hooks.
    xs = np.linspace(-.54, .54, 15)
    pts = [(x, .026 * math.cos(x / .54 * math.pi / 2) - .002, 0) for x in xs]
    secs = [k.chamfered(.022, lerp(.018, .046, (1 - abs(x) / .54) ** 1.2), .004) for x in xs]
    for s in (DAY, NIGHT):
        b.add(half(k.sweep(pts, (0, 0, 1), secs), s), EDGE_INK[s], y, at="_yoke", flat=True)
        for i in range(3):  # graduations
            x = s * (.17 + i * .11)
            b.add(k.bar(.007, .030 - i * .005, .026), DARK_FLAT, y, at="_yoke", local=tr(x, .026 * math.cos(x / .54 * math.pi / 2) - .002, 0), ao=False, flat=True)
        curl = [(s * (.540 + .026 * math.sin(a)), .020 - .026 * math.cos(a) + .006, 0) for a in np.radians((-10, 30, 75, 120, 165, 210))]
        b.add(bead(curl, .0085, 5), EDGE_INK[s], y, at="_yoke")
    # Fulcrum: the team's wedge, and the needle that reads the tilt.
    b.add(k.plate([(-.050, -.040), (.050, -.040), (.012, .046), (-.012, .046)], .040, .006), "team", y, at="_yoke", local=tr(0, 0, 0), ao=False, flat=True)
    b.add(vm.cylinder(.017, .017, .072, 10, .003), BRASS_INK, y, at="_yoke", local=tr(0, .004, -.046) @ rot(x=90))
    b.add(k.plate([(-.007, .02), (.007, .02), (.0015, .150), (-.0015, .150)], .007, .001), "rgb:E8503F", y, at="_yoke", local=tr(0, 0, -.052), flat=True)

    for s, name in ((NIGHT, "_pan_l"), (DAY, "_pan_r")):
        p = b.bone(name)
        glow = SUN if s == DAY else MOON
        b.add(vm.torus(.012, .0042, 10, 4), EDGE[s], p, at=name, local=tr(0, -.016, 0) @ rot(x=90))
        for a in (90, 210, 330):
            c, z = math.cos(math.radians(a)), math.sin(math.radians(a))
            n = 7
            links = [(c * .094 * (i / n) ** .85, -.026 - .136 * i / n, z * .094 * (i / n) ** .85) for i in range(n + 1)]
            b.add(vm.tube(links, .004, 4, [.0058 if i % 2 else .0034 for i in range(n + 1)]), EDGE[s], p, at=name)
        dish = [(.018, -.222), (.050, -.212), (.082, -.188), (.100, -.158)]
        b.add(vm.lathe(dish, 20, True, False), PLATE[s], p, at=name)
        b.add(vm.lathe([(.093, -.160), (.074, -.186), (.040, -.204)], 20, False, True), FLAT[DAY] if s == NIGHT else BRASS, p, at=name)
        b.add(vm.torus(.098, .0080, 20, 4), EDGE_INK[s], p, at=name, local=tr(0, -.158, 0))
        # A lit sun with a brass collar, a dark moon in a silver crescent.
        b.add(vm.ellipsoid(.048, .048, .048, 12, 7), glow, p, at=name, local=tr(0, -.156, 0), ao=False)
        if s == DAY:
            for a in range(0, 360, 60):
                b.add(k.bar(.012, .030, .012), BRASS, p, at=name, local=tr(0, -.156, 0) @ rot(z=a + 30) @ tr(0, .058, 0), flat=True)
        else:
            b.add(crescent(.064, .026, .020, n=13), SILVER, p, at=name, local=tr(0, -.154, 0) @ rot(z=-50), flat=True)


def build(b: vm.Build):
    b = Painted(b)
    hips, torso = b.bone("hips"), b.bone("torso")
    body(b, hips, torso)
    leg(b, "leg_l", NIGHT)
    leg(b, "leg_r", DAY)
    tails(b)
    arm(b, "arm_l", "hand_l", NIGHT)
    arm(b, "arm_r", "hand_r", DAY)
    sword(b, "_blade_r", DAY)
    sword(b, "_blade_l", NIGHT)
    scale(b, torso)
    helmet(b)
