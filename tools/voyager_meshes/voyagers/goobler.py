"""Goobler, Fighter (Drifters): the debris field wrangler.

Made by Opus 5.6 (Dec 2026): a ranch hand's kit built out of wreckage. A big
sealed helmet with a creased crown and a rolled hat brim cut from hull plate,
its dark visor cracked, glowing and taped; a checked bandana, quilted burnt
orange suit, split leather chaps, and mag boots with lit soles and gear-wheel
spurs. Mismatched plates cover old damage, one of them stamped with the
Pickler's footprint. On the back a maneuvering frame with two gas bottles, four
gimballed jets and a checked blanket roll. The right forearm carries the
tether-hook launcher: a rope reel, glowing charge coils and a yellow claw that
trails its line when it flies; a spare coil of tether hangs at the left hip.
"""

import math

import bmesh
import numpy as np
import vm
from vm import Vector, lerp, rot, smoothstep, tr
from voyagers import o6kit as k

# Four painted surfaces; the color of each piece is baked into its vertices.
P, P0 = "rgb:FFFFFF+ink", "rgb:FFFFFF"
M, M0 = "rgb:FFFFFF+metal+ink", "rgb:FFFFFF+metal"

SUIT, SUIT_D = "CB6C2E", "9C4C20"
DARK, BLACK = "3B3644", "1B1920"
CREAM, HIDE = "EADCBC", "65402A"
MOSS = "7FA08C"
GOLD = "F2BE45"
STEEL, IRON, BRASS = "B4B8BE", "565560", "D9A441"

ELBOW, KNEE, ANKLE, FLOOR = -.30, -.45, -.76, -.90

BODY = k.Skin([(.665, .165, .135), (.63, .225, .165), (.57, .268, .186), (.46, .284, .196), (.34, .278, .194), (.22, .266, .186),
               (.12, .264, .186), (.02, .262, .184), (-.06, .235, .170)], 2.6)
HELM = k.Skin([(.232, .060, .066), (.222, .110, .118), (.190, .158, .166), (.140, .186, .192), (.080, .200, .205), (.0, .206, .212),
               (-.080, .204, .210), (-.140, .194, .200), (-.185, .176, .182)], 2.9)


def flat(hexa):
    c = tuple(k.srgb(hexa))
    return lambda co: c


class Kit:
    """Adds pieces to one node: put(mesh, role, color)."""

    def __init__(self, b, at, bone, base=None):
        self.b, self.at, self.bone, self.base = b, at, bone, base or tr()

    def __call__(self, bm, role, color=None, local=None, w=None, **kw):
        if color is not None:
            kw["color"] = flat(color) if isinstance(color, str) else color
        self.b.add(bm, role, self.bone if w is None else w, at=self.at, local=self.base @ (local or tr()), **kw)


def quilt(rings, step, puff, n):
    """Rings (y, rx, rz) with stitched seams every `step`, high to low."""
    ys = [-r[0] for r in rings]
    top, low = rings[0][0], rings[-1][0]
    count = max(1, round((top - low) / step))
    out = []
    for i in range(count * 3 + 1):
        y = lerp(top, low, i / (count * 3))
        d = -puff if i % 3 == 0 else 0.0
        out.append((y, float(np.interp(-y, ys, [r[1] for r in rings])) + d, float(np.interp(-y, ys, [r[2] for r in rings])) + d, n))
    return out


def ribs(y0, y1, r0, r1, count, deep=.014, n=2.1):
    """An accordion joint."""
    out = []
    for i in range(count * 2 + 1):
        t = i / (count * 2)
        r = lerp(r0, r1, t) - (deep if i % 2 == 0 else 0)
        out.append((lerp(y0, y1, t), r, r * 1.04, n))
    return out


def toward(p, d):
    """A transform that stands a piece built along +Y at p, pointing along d."""
    return tr(*p) @ Vector(d).to_track_quat('Y', 'Z').to_matrix().to_4x4()


def checked(put, bm, cells, ca, cb, role=P, **kw):
    """Splits a sheet made by k.shell into two colors, by a rule on (column,
    row) of its faces. `cells` is (columns, rows, column step, row step)."""
    nu, nv, su, sv = cells
    bm.faces.ensure_lookup_table()
    for odd, color in ((0, ca), (1, cb)):
        c = bm.copy()
        c.faces.ensure_lookup_table()
        drop = []
        for i, f in enumerate(c.faces):
            rule = 1 if i >= nu * nv else ((i // nv) // su + (i % nv) // sv) % 2
            if rule != odd:
                drop.append(f)
        bmesh.ops.delete(c, geom=drop, context='FACES')
        put(c, role, color, **kw)


# ------------------------------------------------------------------ helmet

def pane(yaw, t, lift):
    """A point on the visor: yaw in degrees, t 0 at its lower edge, 1 at the top."""
    e = abs(yaw) / 60
    low, high = -.108 + .020 * e ** 4, .076 - .016 * e ** 4
    return HELM.around(yaw, lerp(low, high, t), lift + .016 * math.sin(math.pi * t) * (1 - .4 * e * e))[0]


def brim(u, deg):
    """The hat brim: u 0 at the crown, 1 at the rolled edge."""
    a = math.radians(deg)
    side = math.sin(a) ** 2
    out = lerp(.082, .128, side) - (.012 if math.cos(a) < 0 else 0) * (1 - side)
    p, n = HELM.around(deg, .112, -.006 + out * u)
    return p + Vector((0, (-.012 * (1 - side) + .076 * side * u) * u, 0))


def helmet(b):
    put = Kit(b, "head", b.bone("head"))

    def crease(v):
        """A cattleman's crease pressed into the crown."""
        d = .046 * math.exp(-(v.x / .046) ** 2) * smoothstep(.13, .21, v.y)
        d += .020 * smoothstep(.15, .21, v.y) * smoothstep(.04, .16, -v.z)
        return Vector((v.x, v.y - d, v.z))
    put(vm.deform(HELM.mesh(25, cap0=.15, cap1=0), crease), P, k.fade(SUIT_D, SUIT, -.17, -.02, 1))

    # Hat band, and the brim with a cream rolled edge. A bite is out of it.
    put(k.sweep([HELM.around(a, .138, .003)[0] for a in range(0, 360, 18)], (0, 1, 0), k.chamfered(.036, .014, .003), close=True), P, DARK, flat=True)
    degs = [180 + 360 * i / 36 for i in range(37)]
    under, top = k.shell([[brim(u, d) for u in (0, .33, .68, 1)] for d in degs], .012)
    put(under, P, SUIT)
    put(top, P0, HIDE)
    put(vm.tube([brim(1.0, d) + Vector((0, -.005, 0)) for d in degs], .0135, 4), P, CREAM)
    for d in (-128, 118, 146):
        p = brim(.60, d)
        put(vm.ellipsoid(.011, .008, .011, 6, 4), M0, BRASS, tr(p.x, p.y + .002, p.z))
    # A scrap riveted over a hole in the crown.
    p, n = HELM.around(-128, .168, .004)
    put(k.block(.090, .058, .012, .003), M, STEEL, k.place(p, n + Vector((0, .5, 0))) @ rot(z=9), flat=True)

    # The visor: one dark pane, the debris rings mirrored across it.
    yaws = [lerp(-60, 60, i / 16) for i in range(17)]
    glass, _ = k.shell([[pane(y, t, .010) for t in (0, .17, .34, .5, .66, .83, 1)] for y in yaws], .006)

    def sky(co):
        c = k.srgb("3A2A52") + (k.srgb("161B33") - k.srgb("3A2A52")) * smoothstep(-.10, -.03, co[1])
        return tuple(c + (k.srgb("4C86AE") - c) * smoothstep(-.01, .085, co[1] + .10 * co[0]))
    put(glass, M0, sky, ao=False)

    def decal(rows, color):
        bm = bmesh.new()
        g = [[bm.verts.new(pane(y, t, .0125)) for y, t in r] for r in rows]
        for lo, hi in zip(g, g[1:]):
            for i in range(len(lo) - 1):
                bm.faces.new((lo[i], lo[i + 1], hi[i + 1], hi[i]))
        put(bm, M0, color, ao=False)
    arc = lambda y: .30 + .30 * (y + 54) / 108 + .10 * math.sin(math.radians(y + 54) * 1.6)
    span = [lerp(-54, 54, i / 14) for i in range(15)]
    decal([[(y, arc(y) - .028) for y in span], [(y, arc(y) + .028) for y in span]], "C98B57")
    decal([[(y, arc(y) + .060) for y in span[1:-1]], [(y, arc(y) + .078) for y in span[1:-1]]], "E9C08A")
    for y, t, r in ((-43, .62, 3.4), (-35, .73, 1.8), (-20, .17, 2.4), (-49, .16, 1.6)):
        decal([[(y - r, t - .02), (y + r * .5, t - .05)], [(y - r * .6, t + .05), (y + r, t + .03)]], "D9B08C")
    for y0, y1 in ((-50, -43), (-40, -38)):  # the sun's glint
        decal([[(y + 7 * t, t) for y in (y0, y1)] for t in (.78, .86, .94)], "E8F6FF")

    # The crack: struck once, low on the left, and still glowing.
    lift = .0150
    hit = (20, .47)
    for path in ([hit, (15, .62), (19, .76), (13, .97)], [hit, (30, .60), (35, .72), (46, .80)], [hit, (10, .40), (4, .27), (-6, .20)],
                 [hit, (25, .30), (22, .16), (27, .03)], [hit, (34, .44), (43, .34)], [(35, .72), (37, .86), (34, .97)], [(4, .27), (5, .13)]):
        pts = [pane(y, t, lift) for y, t in path]
        put(vm.tube(pts, .005, 5, [lerp(.0068, .0022, i / (len(pts) - 1)) for i in range(len(pts))]), "var:_crack_mat", ao=False)
    # Two strips of tape holding the corner in.
    for a, z, m in (((33, .02), (55, .46), .032), ((54, .08), (34, .38), .030)):
        pts = [pane(lerp(a[0], z[0], i / 4), lerp(a[1], z[1], i / 4), .019) for i in range(5)]
        put(vm.ribbon(pts, [HELM.around(lerp(a[0], z[0], i / 4), 0)[1] for i in range(5)], m, .005), P0, CREAM)
    # Its frame: a dark gasket in a steel bezel, bolted.
    edge = [pane(y, 0, .008) for y in yaws] + [pane(60, t, .008) for t in (.25, .5, .75)] + [pane(y, 1, .008) for y in reversed(yaws)] + [pane(-60, t, .008) for t in (.75, .5, .25)]
    put(k.sweep(edge, (0, 0, 1), k.ring_pts(.017, .015, 6), close=True), P, DARK)
    for y, t in ((-61, .08), (-61, .92), (61, .08), (61, .92), (0, -.05)):
        p, n = HELM.around(y, lerp(-.108, .076, t), .020)
        put(vm.cylinder(.011, .011, .012, 6), M0, BRASS, k.place(p, n) @ rot(x=90))

    # Breather under the visor, slotted, and mismatched ear pods.
    p, n = HELM.around(0, -.152, .004)
    f = k.place(p, n)
    put(k.block(.150, .058, .050, .012, (1.12, 1)), P, DARK, f, flat=True)
    for i in range(5):
        put(k.bar(.012, .030, .006), P0, GOLD if i == 2 else BLACK, f @ tr(-.044 + .022 * i, 0, .027))
    pod = tr(.202, -.020, -.030) @ rot(z=-90)
    put(vm.lathe([(.066, 0), (.066, .020), (.054, .034), (.040, .036)], 16), P, CREAM, pod)
    put(vm.lathe([(.040, .030), (.030, .042), (.012, .044)], 12), M0, BRASS, pod)
    pod = tr(-.206, -.020, -.030)
    put(k.block(.036, .112, .104, .010), M, IRON, pod, flat=True)
    for i in range(3):
        put(k.bar(.008, .010, .070), P0, BLACK, pod @ tr(-.018, -.026 + .026 * i, 0))
    # Locking ring.
    put(vm.band(-.222, -.180, .206, .206, 2.3, .040, 22), M, IRON)
    put(vm.loft([(-.208, .2085, .2085, 2.3), (-.194, .2085, .2085, 2.3)], 22, cap0=None, cap1=None), P0, GOLD)

    # The headlamp clipped to the hat band.
    p, n = HELM.around(-33, .150, .012)
    lamp = tr(p.x, p.y + .004, p.z) @ rot(y=-18) @ rot(x=90)
    put(vm.lathe([(.024, -.030), (.040, -.016), (.044, .036), (.050, .042), (.050, .056), (.040, .058)], 14), P, DARK, lamp)
    put(vm.ellipsoid(.040, .013, .040, 12, 6), "core", None, lamp @ tr(0, .052, 0), ao=False)

    # The whip antenna, bent since the last tumble.
    a = Kit(b, "_antenna", b.bone("_antenna"))
    a(vm.lathe([(.020, -.012), (.022, .010), (.013, .030), (.013, .046)], 10), M, IRON)
    pts = [(0, .03, 0), (.004, .16, -.012), (.012, .265, -.026), (.034, .325, -.034), (.040, .420, -.050)]
    a(vm.tube(pts, .007, 5, [.011, .009, .009, .008, .007]), M0, STEEL)
    a(vm.tube([(.004, .13, -.009), (.007, .20, -.017)], .012, 6), P0, GOLD)
    a(vm.ellipsoid(.018, .018, .018, 8, 6), "team", None, tr(.040, .425, -.051), ao=False)


# ------------------------------------------------------------------ body

def body(b, hips, torso):
    waist = vm.split(torso, hips, .10, .18)
    put = Kit(b, "torso", torso)
    rows = quilt(BODY.rings[1:-1], .125, .013, 2.6)
    put(vm.loft([(.665, .165, .135, 2.5)] + rows, 22, cap0=.1, cap1=None), P, SUIT, w=waist)
    put(vm.loft([(.03, .258, .180, 2.6), (-.05, .240, .172, 2.6), (-.12, .175, .140, 2.6)], 22, cap0=None, cap1=.4), P, SUIT_D, w=hips)

    # The belt of team light, under a leather belt with a big buckle.
    put(vm.band(.166, .206, .284, .204, 2.6, .030, 30), "team", w=waist, ao=False)
    put(vm.band(.086, .150, .285, .206, 2.6, .030, 30), P, HIDE, w=waist)
    p, n = BODY.on(0, .118, .024)
    f = k.place(p, n)
    oval = [(.066 * math.cos(t), .046 * math.sin(t)) for t in [2 * math.pi * i / 16 for i in range(16)]]
    put(k.plate(oval, .024, .006), M, BRASS, f, w=waist, flat=True)
    paw(put, f @ tr(0, -.004, .013), .60, HIDE, waist)
    for a in (-34, -62, 58, 84):
        p, n = BODY.around(a, .118, .024)
        put(vm.ellipsoid(.014, .014, .007, 8, 4), M0, BRASS, k.place(p, n), w=waist)
    # A tool pouch on the right hip.
    p, n = BODY.around(-62, .060, .046)
    f = k.place(p, n) @ rot(z=4)
    put(k.block(.110, .120, .052, .012), P, HIDE, f, w=hips, flat=True)
    put(k.block(.118, .044, .062, .010), P, CREAM, f @ tr(0, .042, .002), w=hips, flat=True)
    put(vm.cylinder(.010, .010, .080, 6), M0, STEEL, f @ tr(-.030, .040, -.006), w=hips)

    # Harness of the jet frame: over the shoulders, down to the belt.
    for s in (-1, 1):
        pts, nrm = [Vector((.150 * s, .600, -.180)), Vector((.152 * s, .672, -.090)), Vector((.154 * s, .680, .020))], [Vector((0, .5, -1)), Vector((0, 1, -.3)), Vector((0, 1, .4))]
        for x, y in ((.156, .625), (.160, .555), (.164, .470), (.166, .380), (.166, .290), (.164, .215)):
            q, m = BODY.on(x * s, y, .014)
            pts.append(q)
            nrm.append(m)
        put(vm.ribbon(pts, nrm, .056, .018), P0, DARK, w=waist)
        q, m = BODY.on(.165 * s, .420, .022)
        put(k.block(.074, .046, .018, .005), M, STEEL, k.place(q, m), flat=True)
        put(k.bar(.040, .014, .012), P0, DARK, k.place(q + m * .006, m))
    # Three suit lights on the left strap.
    for i in range(3):
        q, m = BODY.on(.163, .555 - .036 * i, .022)
        put(k.block(.040, .024, .014, .004), "team", None, k.place(q, m), ao=False, flat=True)

    # Plates over old damage: cream with hazard bars on the right, gold on the left.
    out, _ = BODY.sheet([-41, -44, -44], [-84, -78, -80], [.27, .36, .45], .016, .020, 6)
    put(out, P, CREAM)
    for i in range(3):
        c = [BODY.around(-50 - 10 * i + 5 * j, lerp(.300, .345, j), .019)[0] for j in (0, 1)]
        m = BODY.around(-55 - 10 * i, .32)[1]
        put(vm.ribbon(c, [m, m], .016, .004), P0, DARK)
    out, _ = BODY.sheet([42, 39, 41], [74, 78, 72], [.245, .32, .385], .016, .020, 6)
    put(out, P, GOLD)
    for a, y in ((-47, .43), (-75, .43), (-47, .285), (-77, .285), (46, .365), (70, .365), (46, .262), (71, .262)):
        p, n = BODY.around(a, y, .017)
        put(vm.ellipsoid(.009, .009, .007, 6, 4), M0, IRON, k.place(p, n))

    # Chest box: air gauge, two knobs and a call light.
    p, n = BODY.on(0, .300, .026)
    f = k.place(p, n)
    put(k.block(.196, .124, .062, .012), P, DARK, f, flat=True)
    put(vm.lathe([(.044, 0), (.044, .014), (.036, .018)], 16), M, BRASS, f @ tr(-.044, .004, .028) @ rot(x=90))
    put(vm.cylinder(.034, .034, .006, 14), P0, CREAM, f @ tr(-.044, .004, .043) @ rot(x=90))
    put(k.bar(.007, .032, .004), P0, "C23B2A", f @ tr(-.044, .004, .051) @ rot(z=-38) @ tr(0, .010, 0))
    for y in (.030, -.024):
        put(vm.cylinder(.016, .014, .020, 8, .003), M0, STEEL if y > 0 else GOLD, f @ tr(.052, y, .030) @ rot(x=90))
    put(k.bar(.026, .010, .006), "core", None, f @ tr(.052, .004, .032), ao=False)

    # The bandana, checked like his marker, rolled round the neck.
    ring = []
    for i in range(21):
        a = 2 * math.pi * i / 20
        cz, r = math.cos(a), 1 + .02 * math.sin(a * 5)
        ring.append([(math.sin(a) * (.150 + q[0]) * r * 1.30, .632 + q[1] - .030 * max(cz, 0), .004 + cz * (.150 + q[0]) * r * 1.16)
                     for q in ((-.020, .052), (.020, .044), (.052, .012), (.056, -.024), (.030, -.052))])
    out, _ = k.shell(ring, .010)
    checked(put, out, (20, 4, 1, 2), GOLD, DARK)
    n = 8

    def cloth(i, j):
        u, t = i / n * 2 - 1, j / n
        w = lerp(.150, .010, t ** 1.15)
        fold = .010 * math.cos(u * 7) * (1 - .5 * t)
        return (u * w, .022 - .200 * t - .012 * (1 - abs(u)) * t, .020 + .024 * math.sin(math.pi * min(t * 1.2, 1)) - .085 * (u * w / .150) ** 2 + fold)
    fl = Kit(b, "_bandana", b.bone("_bandana"))
    out, back = k.shell([[cloth(i, j) for j in range(n + 1)] for i in range(n + 1)], .008)
    checked(fl, out, (n, n, 2, 2), GOLD, DARK)
    fl(back, P0, HIDE)


def curve(pts, n=3):
    """A curve through every point (Catmull-Rom), n steps between two."""
    p = [pts[0], *pts, pts[-1]]
    out = []
    for a, b, c, d in zip(p, p[1:], p[2:], p[3:]):
        for i in range(n):
            t = i / n
            out.append(.5 * (2 * b + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t * t + (3 * b - a - 3 * c + d) * t ** 3))
    return out + [pts[-1]]


def paw(put, f, s, color, w=None):
    """The Pickler's footprint: a square pad and four bolt-round toes."""
    put(k.block(.052 * s, .040 * s, .008, .003), P0, color, f @ tr(0, -.014 * s, 0), w=w, flat=True)
    for x, y in ((-.036, .012), (-.013, .030), (.013, .030), (.036, .012)):
        put(vm.cylinder(.0105 * s, .0105 * s, .008, 8), P0, color, f @ tr(x * s, y * s, -.004) @ rot(x=90), w=w)


# ------------------------------------------------------------------ jet frame

def frame(b, torso):
    put = Kit(b, "torso", torso)
    # Back plate and bent-tube rails.
    put(k.block(.400, .500, .060, .016), P, DARK, tr(0, .440, -.200), flat=True)
    for s in (-1, 1):
        rail = curve([Vector(q) for q in ((.140 * s, .150, -.200), (.225 * s, .160, -.300), (.245 * s, .260, -.340), (.245 * s, .620, -.340), (.225 * s, .735, -.300), (.140 * s, .745, -.200))], 2)
        put(vm.tube(rail, .021, 6), M, IRON)
        # A gas bottle in its clamps, cream over orange, ringed in team light.
        at = tr(.112 * s, .215, -.318)
        put(vm.lathe([(.030, -.030), (.072, -.012), (.092, .030), (.095, .10), (.095, .20)], 11), P, SUIT, at)
        put(vm.lathe([(.095, .20), (.095, .30), (.095, .385), (.080, .430), (.046, .455), (.030, .458)], 11), P, CREAM, at)
        put(vm.band(.182, .222, .102, .102, 2, .012, 14), "team", None, at, ao=False)
        for y in (.075, .335):
            put(vm.band(y - .015, y + .015, .102, .102, 2, .012, 13), P, DARK, at)
        put(vm.lathe([(.026, .450), (.026, .490), (.036, .494), (.036, .512), (.020, .520)], 10), M, BRASS, at)
    # Between the bottles: a spine with the valve wheel and a pressure light.
    put(k.block(.062, .460, .070, .012), P, DARK, tr(0, .440, -.372), flat=True)
    wheel = tr(0, .580, -.418)
    put(vm.moved(vm.torus(.046, .010, 14, 6), rot(x=90)), P, "C23B2A", wheel)
    for a in (0, 60, 120):
        put(k.bar(.088, .010, .010), P0, "C23B2A", wheel @ rot(z=a))
    put(vm.cylinder(.014, .014, .030, 8), M0, STEEL, wheel @ rot(x=90) @ tr(0, -.008, 0))
    put(k.block(.036, .090, .014, .004), "core", None, tr(0, .440, -.410), ao=False, flat=True)
    for y in (.300, .340):
        put(k.bar(.040, .012, .010), P0, GOLD, tr(0, y, -.410))
    # Four gimballed jets, each on a stub from the rail.
    for i, (s, y) in enumerate(((-1, .22), (-1, .68), (1, .22), (1, .68))):
        o = Vector((.27 * s, y, -.34))
        d = Vector((.40 * s, -1.1, 0))
        m = toward(o, d)
        put(vm.ellipsoid(.044, .044, .044, 8, 6), P, DARK, tr(*o))
        put(vm.lathe([(.030, .016), (.028, .038), (.044, .072), (.055, .112), (.058, .122), (.050, .122), (.034, .080)], 11, cap1=False), M, STEEL, m)
        put(vm.lathe([(.0545, .082), (.0575, .098)], 11, False, False), P0, GOLD, m)
        # The flame starts at the jet's own origin, so it grows out of the bell.
        jet = b.bone("_jets[%d]" % i)
        b.add(vm.lathe([(.020, -.020), (.040, .010), (.043, .045), (.030, .085), (.016, .120), (.003, .165)], 7), "var:_jet_mat", jet, at="_jets[%d]" % i, ao=False)
    # The blanket roll strapped underneath.
    n = 12
    roll = []
    for i in range(n + 1):
        x = lerp(-.215, .215, i / n)
        r = .072 + .004 * math.sin(i * 2.2)
        roll.append([(x, .085 + r * math.cos(t), -.290 + r * math.sin(t)) for t in [2 * math.pi * j / 12 for j in range(13)]])
    out, _ = k.shell(roll, .010)
    checked(put, out, (n, 12, 1, 2), CREAM, "A8442A")
    for s in (-1, 1):
        end = tr(.214 * s, .085, -.290) @ rot(z=-90 * s)
        put(vm.lathe([(.070, 0), (.050, .008), (.044, .002), (.026, .008), (.016, .002)], 12), P0, "8A3722", end)
        put(vm.band(-.014, .014, .083, .083, 2, .014, 14), P, HIDE, tr(.120 * s, .085, -.290) @ rot(z=90))
        put(k.block(.034, .110, .014, .004), P, HIDE, tr(.120 * s, .165, -.232) @ rot(x=-24), flat=True)


# ------------------------------------------------------------------ legs

def leg(b, name, s):
    thigh, shin = b.leg(name, KNEE, ANKLE)
    knee = vm.split(thigh, shin, KNEE, .13)
    put = Kit(b, name, shin)
    top = quilt([(.05, .092, .098), (-.03, .122, .126), (-.18, .122, .126), (-.34, .108, .112)], .098, .010, 2.2)
    put(vm.loft(top, 12, cap0=.5, cap1=None), P, SUIT, w=thigh)
    put(vm.loft(ribs(-.325, -.560, .110, .104, 4, .016), 14, cap0=None, cap1=None), P, DARK, w=knee)
    pad = vm.split(thigh, shin, KNEE, .05)
    put(vm.ellipsoid(.078, .078, .040, 12, 7), P, CREAM, tr(0, -.440, .092), w=pad)
    put(k.block(.060, .036, .022, .006), P, GOLD, tr(0, -.440, .130), w=pad, flat=True)
    # Split chaps: hide on the outside of the thigh, a cream edge, brass conchos.
    skin = k.Skin([(.02, .116, .120), (-.10, .126, .130), (-.24, .128, .134), (-.36, .134, .146), (-.43, .146, .160)], 2.2)
    ys = [-.005, -.10, -.20, -.30, -.41]
    a0, a1 = [38, 26, 18, 20, 30], [140, 146, 144, 136, 128]
    g = [[skin.around(s * lerp(a0[j], a1[j], i / 9), y, .010)[0] for j, y in enumerate(ys)] for i in range(10)]
    out, lining = k.shell(g, .012)
    put(out, P, HIDE, w=thigh)
    put(lining, P0, "3E281B", w=thigh)
    edge = g[0] + [g[i][-1] for i in range(1, 9)] + g[9][::-1]
    put(vm.tube(edge, .008, 5), P, CREAM, w=thigh)
    for a, y in ((42, -.100), (36, -.206), (42, -.320)):
        p, n = skin.around(a * s, y, .012)
        put(vm.ellipsoid(.018, .018, .008, 7, 3), M0, BRASS, k.place(p, n), w=thigh)
    for y in (-.150, -.262):
        arc = [skin.around(a * s, y, .022) for a in [lerp(12, 160, i / 8) for i in range(9)]]
        put(vm.ribbon([q for q, _ in arc], [n for _, n in arc], .030, .012), P0, DARK, w=thigh)
        p, n = skin.around(84 * s, y, .026)
        put(k.block(.046, .044, .014, .004), M, STEEL, k.place(p, n), w=thigh, flat=True)
    # Orange gaiter, then the mag boot with its lit sole.
    put(vm.loft([(-.535, .104, .108, 2.2), (-.548, .118, .122, 2.2), (-.60, .112, .118, 2.2), (-.655, .104, .110, 2.2)], 16, cap0=0, cap1=0), P, SUIT)
    put(vm.band(-.572, -.546, .124, .128, 2.2, .014, 14), P, CREAM)
    k.boot(b, name, shin, FLOOR, P, sole="team", w=1.52, length=1.20, top=.270, shaft=1.0, segs=15)
    b.pieces[-2]["color"] = flat(DARK)
    b.pieces[-1]["ao"] = False
    put(vm.sphere_patch(.116, -90, 90, 2, 80, 12, 5, ry=.080, rz=.112, center=(0, FLOOR + .024, .110)), M, STEEL)
    put(vm.band(FLOOR + .150, FLOOR + .186, .111, .119, 2.3, .016, 13), P, HIDE)
    p = tr(0, FLOOR + .168, .118)
    put(k.block(.052, .046, .018, .005), M, BRASS, p, flat=True)
    for t in (-1, 1):  # the magnet's shoes, either side of the arch
        put(k.block(.030, .062, .100, .008), M, IRON, tr(.112 * t, FLOOR + .066, -.004), flat=True)
        put(k.bar(.032, .016, .060), P0, GOLD, tr(.114 * t, FLOOR + .070, -.004))
    # A spur: a heel strap, a shank, and a gear out of some dead machine.
    heel = [(.118 * math.sin(a), FLOOR + .105, -.012 - .108 * math.cos(a)) for a in [math.radians(lerp(-88, 88, i / 8)) for i in range(9)]]
    put(k.sweep(heel, (0, 1, 0), k.chamfered(.026, .014, .003)), M, BRASS, flat=True)
    put(k.block(.026, .024, .074, .005), M, BRASS, tr(0, FLOOR + .105, -.150), flat=True)
    put(k.gear(.052, .018, 6, .014, .016, .5), M, BRASS, tr(0, FLOOR + .100, -.200) @ rot(y=90), flat=True)


# ------------------------------------------------------------------ arms

def arm(b, name, s):
    upper, fore = b.arm(name, ELBOW)
    elbow = vm.split(upper, fore, ELBOW, .11)
    put = Kit(b, name, fore)
    top = quilt([(.065, .074, .078), (.03, .102, .106), (-.07, .104, .106), (-.22, .092, .094)], .092, .010, 2.1)
    put(vm.loft(top, 13, cap0=.55, cap1=None), P, SUIT, w=upper)
    put(vm.loft(ribs(-.205, -.380, .094, .090, 3, .016), 13, cap0=None, cap1=None), P, DARK, w=elbow)
    put(vm.loft([(-.362, .088, .090, 2.1), (-.374, .099, .101, 2.1), (-.44, .094, .096, 2.1), (-.505, .080, .082, 2.1)], 16, cap0=0, cap1=0), P, SUIT)
    put(vm.loft([(-.490, .084, .086, 2.1), (-.504, .092, .094, 2.1), (-.545, .076, .080, 2.1), (-.580, .058, .064, 2.1)], 14, cap0=0, cap1=None), P, HIDE)
    put(vm.band(-.514, -.492, .097, .099, 2.1, .014, 12), P, CREAM)
    if s > 0:
        # The left hand is free; the Pickler's remote is on the wrist.
        put(k.open_hand(1, 1.2, 1.42), P, DARK, tr(0, -.570, .002))
        f = tr(.098, -.435, .010) @ rot(y=78) @ rot(x=-4)
        put(k.block(.112, .096, .034, .009), M, IRON, f, flat=True)
        put(k.block(.080, .050, .010, .003), "core", None, f @ tr(0, .012, .017), ao=False, flat=True)
        for i, c in enumerate((GOLD, "C23B2A", CREAM)):
            put(k.bar(.018, .012, .010), P0, c, f @ tr(-.028 + .028 * i, -.030, .017))
        put(vm.tube([(0, 0, 0), (0, .070, 0)], .007, 5), P, DARK, f @ tr(-.048, .040, 0))
    else:
        # The right hand holds the launcher's grip.
        m = tr(0, -.628, 0) @ vm.scl(1.34, 1.34, 1.34)
        put(k.fist(-1, .022), P, DARK, m)
        put(vm.tube([(0, -.628, -.074), (0, -.628, .070)], .027, 8), P0, BLACK)
        put(k.sweep([Vector((0, -.640, .074)), Vector((0, -.500, .092))], (1, 0, 0), k.chamfered(.044, .016, .004)), M, STEEL, flat=True)

    # Shoulder caps that don't match: hull plate on the left, a padded one on the right.
    g = []
    for i in range(11):
        a = math.radians(lerp(-108, 108, i / 10))
        g.append([(s * (math.cos(a) * .150 * math.cos(math.radians(q)) - .012), .018 + .128 * math.sin(math.radians(q)), math.sin(a) * .150 * math.cos(math.radians(q)))
                  for q in (84, 58, 32, 6, -20, -40)])
    out, _ = k.shell(g, .016)
    put(out, P, MOSS if s > 0 else DARK, w=upper)
    put(vm.tube([c[-1] for c in g], .010, 6), "team", None, w=upper, ao=False)
    if s > 0:
        def stamp(x, y):
            a, q = x / .150, .30 + y / .128
            p = Vector((.150 * math.cos(a) * math.cos(q) - .012, .018 + .128 * math.sin(q), -.150 * math.sin(a) * math.cos(q)))
            return k.place(p, Vector(((p.x + .012) / .0225, (p.y - .018) / .0164, p.z / .0225)))
        put(k.block(.070, .050, .006, .002), P0, CREAM, stamp(0, -.018), w=upper, flat=True)
        for x, y in ((-.049, .018), (-.018, .042), (.018, .042), (.049, .018)):
            put(vm.cylinder(.0145, .0145, .004, 9), P0, CREAM, stamp(x, y) @ rot(x=90), w=upper)
        for a in (-70, 70):
            p = Vector((math.cos(math.radians(a)) * .148 - .010, .030, math.sin(math.radians(a)) * .150))
            put(vm.ellipsoid(.010, .010, .010, 6, 4), M0, STEEL, tr(*p), w=upper)
    else:
        for q in (52, 18, -14):
            rib = [(-(math.cos(a) * .150 * math.cos(math.radians(q)) - .012), .018 + .128 * math.sin(math.radians(q)), math.sin(a) * .150 * math.cos(math.radians(q)))
                   for a in [math.radians(lerp(-100, 100, i / 8)) for i in range(9)]]
            put(vm.tube(rib, .010, 4), P0, SUIT, w=upper)


# ------------------------------------------------------------------ launcher

def launcher(b):
    gun, hook = b.bone("_launcher"), b.bone("_hook")
    put = Kit(b, "_launcher", gun)
    # Cradle: a housing on the forearm, held by two straps. (The arm's middle is .06 behind.)
    put(k.block(.124, .250, .076, .014), P, CREAM, tr(0, .000, .052), flat=True)
    for x in (-.050, .050):
        put(k.bar(.012, .170, .010), P0, DARK, tr(x, -.010, .090))
    for y in (-.075, .070):
        put(vm.band(y - .016, y + .016, .114, .116, 2.1, .014, 12, cz=-.060), P, HIDE)
    # Barrel, with the charge coils between two steel rails.
    low = lambda y: tr(0, y, .100)
    put(vm.lathe([(.040, .060), (.040, -.070), (.040, -.200)][::-1], 12), P, BLACK, low(0))
    for y in (.020, -.050, -.120):
        put(vm.torus(.054, .0135, 13, 5), "var:_coil_mat", None, low(y), ao=False)
    for x in (-.074, .074):
        put(k.block(.016, .260, .026, .005), M, STEEL, tr(x, -.070, .100), flat=True)
    put(vm.lathe([(.052, -.248), (.066, -.240), (.066, -.205), (.050, -.186), (.036, -.186)], 14, cap0=False), M, IRON, low(0))
    put(vm.band(-.236, -.222, .070, .070, 2, .010, 14), P0, GOLD, low(0))
    # Team light along the top, where he looks when he aims.
    put(k.block(.026, .170, .016, .004), "team", None, tr(0, -.050, .172), ao=False, flat=True)
    for y in (.050, -.150):
        put(k.block(.040, .024, .060, .005), M, STEEL, tr(0, y, .146), flat=True)
    # The reel of tether behind it, with its crank.
    ax = tr(0, .118, .092) @ rot(z=90)
    turns = []
    for i in range(5):
        y = -.040 + i * .016
        turns += [(y + .002, .044, .044, 2), (y + .008, .052, .052, 2), (y + .014, .044, .044, 2)]
    put(vm.loft(turns, 10, cap0=0, cap1=0), P0, GOLD, ax)
    for s in (-1, 1):
        put(vm.cylinder(.066, .066, .013, 13, .003), M, IRON, ax @ tr(0, .045 * s - .0065, 0))
    put(k.block(.014, .070, .020, .004), M, STEEL, tr(-.066, .140, .108) @ rot(x=30), flat=True)
    put(vm.cylinder(.013, .013, .040, 8, .003), P, "C23B2A", tr(-.066, .166, .124) @ rot(z=90))

    # The claw: three yellow prongs with steel points, spinning on a hub.
    claw = Kit(b, "_hook", hook)
    claw(vm.lathe([(.010, -.050), (.026, -.036), (.032, -.012), (.032, .012), (.020, .026)], 10), M, STEEL)
    for i in range(3):
        a = rot(y=120 * i)
        pts = [Vector(q) for q in ((.014, -.006, 0), (.046, -.022, 0), (.066, -.062, 0), (.060, -.106, 0), (.034, -.138, 0))]
        claw(vm.tube(curve(pts[:4], 2), .015, 7, [.016, .0165, .0165, .016, .0155, .015, .0135]), P, GOLD, a)
        claw(vm.tube([pts[3], (.050, -.124, 0), (.026, -.146, 0)], .012, 6, [.0145, .012, .003]), M, STEEL, a)
    # The end of its line, long enough to stay in the barrel through an attack.
    claw(vm.tube([(0, .020, 0), (0, .370, 0)], .009, 6), P0, GOLD)


def lasso(b):
    """A spare coil of tether on a hook at the left hip."""
    put = Kit(b, "_lasso", b.bone("_lasso"), rot(y=34))
    put(k.block(.034, .070, .022, .006), P, HIDE, tr(0, -.006, .002), flat=True)
    put(vm.moved(vm.torus(.020, .006, 10, 5), rot(x=90)), M, STEEL, tr(0, -.040, .010))
    for i, (r, z, x) in enumerate(((.082, .008, .004), (.088, .026, -.006), (.078, .042, .008))):
        n = 14
        ring = [(x + r * .86 * math.sin(a), -.040 - r * 1.12 + r * 1.12 * math.cos(a), z + .005 * math.sin(3 * a + i)) for a in [2 * math.pi * j / n for j in range(n)]]
        put(k.sweep(ring, (0, 0, 1), k.ring_pts(.0125, .0125, 5), close=True), P, GOLD if i != 1 else "C98F2C")
    put(vm.band(-.020, .020, .034, .036, 2.4, .012, 10), P, HIDE, tr(0, -.052, .025) @ rot(z=90))
    put(vm.tube([(.030, -.200, .034), (.040, -.245, .036), (.034, -.285, .034)], .0125, 6), P, GOLD)
    put(vm.cylinder(.018, .018, .024, 8, .004), M, STEEL, tr(.034, -.302, .034))


def build(b: vm.Build):
    hips, torso = b.bone("hips"), b.bone("torso")
    body(b, hips, torso)
    frame(b, torso)
    leg(b, "leg_l", 1)
    leg(b, "leg_r", -1)
    arm(b, "arm_l", 1)
    arm(b, "arm_r", -1)
    launcher(b)
    helmet(b)
    lasso(b)
