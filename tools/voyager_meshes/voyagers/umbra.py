"""Umbra, Warden (Drifter): the shadow a dying star cast, standing up.

Made by Opus 5.6 (Dec 2026). The body is the shadow itself, near-black violet
with the colony's stars still in it, and it shows in every gap of the plate he
wears. For a face he has the eclipse: a black disc with one dim lit limb. Behind
the disc a cowl of the same dusk runs back to a point, the shape an umbra has. The corona burns round it, a ring that thickens into a crescent on one
side, with its diamond bead and long streamers left and right. Each shoulder is
a dark moon held in a gold crescent. The cloak is more of the shadow, torn into
wisps, under a sundial. From the belt hang the things the colonists gave him: a
smoked glass for watching eclipses, a bell and a name tag.
"""

import math

import bmesh
import vm
from vm import Vector, lerp, rot, smoothstep, tr
from voyagers import o6kit as k

PLATE = "hull+ink"
PAINT = "rgb:FFFFFF+ink"  # colored per vertex, so every paint shares a surface
SMALL = "rgb:FFFFFF"
METAL = "rgb:FFFFFF+metal+ink"
SHINE = "rgb:FFFFFF+metal"
CORONA = "var:_corona_mat"
SEAM = "var:_gauntlet_mat"

GOLD = "D8AC58"
PALE = "F7E2A4"
VOID = "1D1830"
DEEP = "100D1A"
ASH = "77707C"
HAND = "524A5C"
SLATE = "6B626B"  # the big plates
LIGHT = "887D86"  # the breast
STAR = "FFF0BC"

BODY = k.Skin([(.715, .120, .095), (.680, .215, .138), (.60, .262, .170), (.47, .262, .172), (.33, .226, .156), (.18, .200, .146),
               (.04, .212, .154), (-.07, .200, .148)], 2.5)


def flat(hexa):
    c = tuple(k.srgb(hexa))
    return lambda co: c


class Kit:
    """Adds pieces to one node with one weight rule."""

    def __init__(self, b, at, weights):
        self.b, self.at, self.w = b, at, weights

    def __call__(self, bm, role, local=None, hexa=None, **kw):
        if hexa:
            kw["color"] = flat(hexa)
        self.b.add(bm, role, self.w, at=self.at, local=local, **kw)

    def plate(self, bm, role, local=None, **kw):
        self(bm, role, local, flat=True, **kw)

    def lit(self, bm, role, local=None, **kw):
        self(bm, role, local, ao=False, **kw)

    def star(self, p, n, r, spin=0.0):
        self.lit(star(r), SMALL, k.place(p, n) @ rot(z=spin), hexa=STAR)


# ------------------------------------------------------------------ shapes

KEELED = [(0, 1), (.60, .70), (1, .10), (.74, -.72), (0, -1), (-.74, -.72), (-1, .10), (-.60, .70)]


def faceted(rings, poly=KEELED, w=.006):
    """Flat-sided plate round the Y axis: rings of (y, rx, rz[, cz])."""
    bm = bmesh.new()
    loops = []
    for r in rings:
        cz = r[3] if len(r) > 3 else 0.0
        loops.append([bm.verts.new((x * r[1], r[0], z * r[2] + cz)) for x, z in poly])
    n = len(poly)
    for a, c in zip(loops, loops[1:]):
        for i in range(n):
            j = (i + 1) % n
            bm.faces.new((a[i], a[j], c[j], c[i]))
    bm.faces.new(loops[0])
    bm.faces.new(loops[-1])
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    return k.bevel(bm, w) if w else bm


def star(r):
    """A four-pointed star lying in XY, facing +Z."""
    bm = bmesh.new()
    rim = []
    for i in range(8):
        a, q = math.pi * i / 4, r if i % 2 == 0 else r * .30
        q *= 1.45 if i in (2, 6) else 1.0
        rim.append(bm.verts.new((q * math.cos(a), q * math.sin(a), .001)))
    c = bm.verts.new((0, 0, .003))
    for i in range(8):
        bm.faces.new((rim[i], rim[(i + 1) % 8], c))
    return bm


def crescent(inner, outer, off, depth, turn=0.0, span=150.0, segs=22):
    """A crescent moon in XY, thickest toward `turn` degrees from +X: the
    space between a circle and a larger one pushed off it. Beveled."""
    pts, secs = [], []
    for i in range(segs + 1):
        a = math.radians(-span + 2 * span * i / segs)
        # Where the ray at `a` leaves the larger circle, whose center is at `off`.
        far = off * math.cos(a) + math.sqrt(max(outer * outer - (off * math.sin(a)) ** 2, 0.0))
        w = max(far - inner, .003)
        g = a + math.radians(turn)
        m = inner + w * .5
        pts.append((m * math.cos(g), m * math.sin(g), 0))
        d = depth * (.35 + .65 * min(1.0, w / (outer + off - inner)))
        secs.append([(w * .5, 0), (w * .22, d * .5), (-w * .5, d * .30), (-w * .5, -d * .30), (w * .22, -d * .5)])
    bm = bmesh.new()
    loops = []
    for p, sec in zip(pts, secs):
        o = Vector(p).normalized()
        loops.append([bm.verts.new(Vector(p) + o * u + Vector((0, 0, v))) for u, v in sec])
    for a, c in zip(loops, loops[1:]):
        for i in range(5):
            j = (i + 1) % 5
            bm.faces.new((a[i], a[j], c[j], c[i]))
    bm.faces.new(loops[0])
    bm.faces.new(loops[-1])
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    return bm


def framed(add, outline, lift, peak, edge=.020, role=PAINT, shrink=.70, base=None, hexa=SLATE):
    """A cut plate with a ridge point, in a gold frame. `outline` is a list of
    (point, normal), `peak` (point, normal, height). No lift: facets run
    straight from the frame to the peak."""
    pts = [p + n * (-.010 if lift else -.003) for p, n in outline]
    c = sum((p for p, _ in outline), Vector()) / len(outline)
    if lift:
        pts += [c + (p - c) * shrink + n * lift for p, n in outline]
    pts.append(peak[0] + peak[1] * peak[2])
    add.plate(k.shard(pts, .005), role, base, hexa=hexa)
    n = peak[1]
    add.plate(k.sweep([p + q * .004 for p, q in outline], n, k.chamfered(edge, edge, edge * .28), close=True), METAL, base, hexa=GOLD)


# ------------------------------------------------------------------ head

FACE = tr(0, .045, .085) @ rot(x=90)


def limb(co):
    """The disc's paint: black, with a dim violet light on its lower limb."""
    x, y = co[0], -co[2]
    away = math.hypot(x + .052, y - .060) / .195
    c = k.srgb("07060C") * 1.0
    c = c + (k.srgb("3A2E63") - c) * smoothstep(.72, 1.25, away)
    return tuple(c + (k.srgb("8E76C4") - c) * smoothstep(1.08, 1.36, away) * .8)


COWL = [(.082, .206, .045), (.070, .222, .045), (.020, .224, .044), (-.040, .214, .043), (-.100, .194, .036), (-.155, .166, .022), (-.205, .132, -.002),
        (-.248, .098, -.038), (-.282, .068, -.086), (-.304, .044, -.142), (-.314, .026, -.200), (-.312, .008, -.262)]


def fold(g, i):
    """How far the cloth stands out at angle `g` of ring `i`."""
    return 1 + .085 * math.sin(g * 6 + .9) * smoothstep(1, 5, i)


def cowl():
    """Cloth drawn back from the disc into a drooping point, in folds."""
    n = 36
    bm = bmesh.new()
    loops = []
    for i, (z, r, y) in enumerate(COWL):
        a, c = COWL[max(i - 1, 0)], COWL[min(i + 1, len(COWL) - 1)]
        t = Vector((0, c[2] - a[2], c[0] - a[0])).normalized() if i > 2 else Vector((0, 0, -1))
        up = Vector((1, 0, 0)).cross(t) * -1
        up = up if up.y > 0 or (up.y == 0 and up.z < 0) else -up
        loop = []
        for j in range(n):
            g = 2 * math.pi * j / n
            q = r * fold(g, i)
            loop.append(bm.verts.new(Vector((q * math.sin(g), y, z)) + up * (q * math.cos(g))))
        loops.append(loop)
    for a, c in zip(loops, loops[1:]):
        for j in range(n):
            m = (j + 1) % n
            bm.faces.new((a[j], a[m], c[m], c[j]))
    bm.faces.new(loops[0])
    bm.faces.new(loops[-1])
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    return bm


def head(b):
    h, t = b.bone("head"), b.bone("_cone")
    add = Kit(b, "head", h)
    add(vm.loft([(-.200, .092, .092, 2.2, 0, -.020), (-.110, .100, .100, 2.2, 0, -.030)], 12, cap0=None, cap1=0), PAINT, hexa=VOID)
    # The disc, shallow as a lens, in a gold rim with a live line inside it.
    add.lit(vm.lathe([(.194, .0), (.186, .010), (.160, .019), (.120, .027), (.075, .032), (.030, .034)], 30, cap0=False), SMALL, FACE, color=limb)
    add(vm.lathe([(.190, -.020), (.208, -.018), (.217, -.004), (.213, .012), (.201, .018), (.192, .010)], 32, cap0=False, cap1=False), SHINE, FACE, hexa=GOLD)
    add.lit(vm.torus(.1925, .0050, 32, 5), CORONA, FACE @ tr(0, .013, 0))
    for i in range(5):  # the model's own five stars, which blink
        name = "_stars[%d]" % i
        b.add(star(.017 if i % 2 else .023), CORONA, b.bone(name), at=name, local=tr(0, .020, .050), ao=False)
    cloth = Kit(b, "head", lambda co: (lambda w: {h: 1 - w, t: w})(smoothstep(-.17, -.28, co[2])))
    top, tip = k.srgb("3B3252"), k.srgb("7259A2")
    cloth(cowl(), PAINT, color=lambda co: tuple(top + (tip - top) * smoothstep(-.12, -.33, co[2])))
    for g, i, r in ((30, 4, .026), (-30, 5, .032), (4, 5, .018), (74, 5, .020), (-78, 4, .018), (38, 7, .020), (-14, 7, .016)):
        a = math.radians(g)
        z, rad, y = COWL[i]
        q = COWL[i + 1]
        n = Vector((math.sin(a), math.cos(a), -(rad - q[1] + (y - q[2]) * math.cos(a)) / (z - q[0]))).normalized()
        cloth.star(Vector((rad * fold(a, i) * math.sin(a), y + rad * fold(a, i) * math.cos(a), z)) + n * .010, n, r)


def halo(b):
    """The corona, on the pivot that follows the model's corona ring."""
    add = Kit(b, "_halo", b.bone("_halo"))
    turn = 142.0
    add.lit(crescent(.232, .262, .024, .026, turn, 180, 40), CORONA)
    glow = k.srgb(PALE), k.srgb("E09A35"), k.srgb("B5602A")

    def burn(co):
        t = min(1.0, max(0.0, (math.hypot(co[0], co[1]) - .235) / .165))
        a, c = (glow[0], glow[1]) if t < .45 else (glow[1], glow[2])
        return tuple(a + (c - a) * (t / .45 if t < .45 else (t - .45) / .55))
    # Streamers: long along the shadow's equator, short plumes at the poles.
    n = 22
    for i in range(n):
        a = 2 * math.pi * (i + .5) / n
        side = abs(math.cos(a))
        ln = (.062 + .135 * side ** 3) * (1.0 if i % 2 else .66)
        bend = .16 * math.copysign(1, math.cos(a)) * (-1 if math.sin(a) > 0 else 1) * (1 - side) + .05 * (1 if i % 3 else -1)
        # The crescent is thicker on one side; start inside it.
        pts, secs = [], []
        for j in range(5):
            t = j / 4
            r, g = .240 + ln * t, a + bend * t * t
            pts.append((r * math.cos(g), r * math.sin(g), -.004))
            w = (.024 + .012 * side) * (1 - t) ** .8 + .0015
            secs.append([(w, 0), (0, .009 * (1 - t) + .001), (-w, 0), (0, -.009 * (1 - t) - .001)])
        add(k.sweep(pts, (-math.sin(a), math.cos(a), 0), secs), SHINE, color=burn, ao=False)
    # The diamond: the last bead of the star.
    q = math.radians(turn)
    spot = tr(.258 * math.cos(q), .258 * math.sin(q), .006)
    add.lit(vm.ellipsoid(.030, .030, .020, 12, 8), CORONA, spot)
    for g, ln in ((turn, .095), (turn + 90, .070), (turn - 90, .070), (turn + 180, .040)):
        c = math.radians(g)
        d = Vector((math.cos(c), math.sin(c), 0))
        add.lit(k.sweep([d * .015, d * ln], (0, 0, 1), [[(.008, .009), (-.008, .009), (-.008, -.009), (.008, -.009)], [(.001, .001), (-.001, .001), (-.001, -.001), (.001, -.001)]]),
                CORONA, spot)


# ------------------------------------------------------------------ body

def body(b, hips, torso):
    waist = vm.split(torso, hips, .10, .18)
    add, top, low = Kit(b, "torso", waist), Kit(b, "torso", torso), Kit(b, "torso", hips)
    add(BODY.mesh(20), PAINT, color=k.fade("2A2244", DEEP, .30, .66, 1))
    # Breast: two cut plates, points down, the shadow open between them.
    for s in (-1, 1):
        o = [BODY.on(x * s, y, .036) for x, y in ((.026, .628), (.130, .672), (.232, .640), (.250, .520), (.150, .372), (.058, .318), (.034, .420))]
        framed(top, o, 0, BODY.on(.128 * s, .560, 0) + (.100,), .019, hexa=LIGHT)
    for x, y, r, a in ((.0, .560, .020, 0), (-.006, .468, .012, 20), (.010, .395, .015, 0), (.0, .625, .010, 0), (-.05, .285, .012, 10), (.105, .292, .014, 0),
                       (-.128, .300, .010, 0)):
        top.star(*BODY.on(x, y, .018 if y > .35 else .004), r, a)
    # Three lames round the middle, points forward, each with a gold hem.
    for i, y in enumerate((.262, .188, .114)):
        rx, rz = BODY.section(y)
        g = .014 + .004 * i
        add.plate(faceted([(y - .030, rx + g + .020, rz + g + .032), (y + .014, rx + g + .012, rz + g + .024), (y + .026, rx + g, rz + g + .006)], w=.004), PLATE)
        ring = [(x * (rx + g + .022), y - .030, z * (rz + g + .034)) for x, z in KEELED]
        add.plate(k.sweep(ring, (0, 1, 0), k.chamfered(.012, .010, .002), close=True), SHINE, hexa=GOLD)

    # Back: a cut plate each side; the cloak hangs over them.
    for s in (-1, 1):
        o = [BODY.on(x * s, y, .008, True) for x, y in ((.020, .660), (.215, .650), (.240, .520), (.150, .360), (.020, .330))]
        framed(top, o, 0, BODY.on(.110 * s, .540, 0, True) + (.045,), .016)
    # Gorget: a cut collar, high behind the cone, low under the disc.
    ring = [(x * .190, .690 + .060 * (.5 - .5 * z) - .070 * max(0, z), z * .165 - .012) for x, z in KEELED]
    top.plate(k.sweep(ring, (0, 1, 0), [(-.050, -.040), (-.040, -.044), (.034, .004), (.034, .018), (.022, .022), (-.050, -.008)], close=True), PLATE)
    top.plate(k.sweep([(x * 1.03, y + .032, z * 1.03) for x, y, z in ring], (0, 1, 0), k.chamfered(.014, .022, .004), close=True), METAL, hexa=GOLD)

    # Team belt between gold cords, with a small crescent for a buckle.
    add.lit(vm.band(-.004, .044, .262, .202, 2.4, .030, 28), "team")
    for y0, y1 in ((-.018, .000), (.040, .058)):
        add(vm.band(y0, y1, .270, .210, 2.4, .034, 28), SHINE, hexa=GOLD)
    buckle = tr(0, .020, .206)
    add(vm.cylinder(.046, .040, .018, 14, .003), PAINT, buckle @ rot(x=90), hexa=DEEP)
    add(crescent(.032, .040, .018, .030, -90, 140, 16), SHINE, buckle @ tr(0, 0, .014), hexa=PALE)
    low(vm.loft([(.02, .206, .150, 2.5), (-.08, .205, .146, 2.5), (-.135, .130, .105, 2.5)], 16, cap0=None, cap1=.2), PAINT, hexa=VOID)
    # A short pointed plate in front, and one behind under the cloak.
    for z, y in ((1, 0), (-1, 180)):
        o = [(Vector((x, q, 0)), Vector((0, 0, 1))) for x, q in ((-.058, 0), (.058, 0), (.050, -.110), (0, -.185), (-.050, -.110))]
        framed(low, o, .022, (Vector((0, -.080, 0)), Vector((0, 0, 1)), .036), .013, base=rot(y=y) @ tr(0, -.030, .196) @ rot(x=-10))


def sundial(b, torso):
    """What holds the cloak: a shadow's own clock."""
    add = Kit(b, "torso", torso)
    at = tr(0, .520, -.262) @ rot(y=180) @ rot(x=-6)
    face = at @ rot(x=90)
    add(vm.lathe([(.112, -.030), (.122, -.020), (.122, .004), (.112, .014), (.098, .012)], 24, cap0=False, cap1=False), METAL, face, hexa=GOLD)
    add(vm.cylinder(.100, .100, .010, 24), SMALL, face, hexa=DEEP)
    for i in range(12):
        a = math.radians(30 * i)
        long = i % 3 == 0
        r = .080 if long else .086
        add.plate(k.bar(.009 if long else .006, .028 if long else .016, .006), SHINE, at @ tr(r * math.sin(a), r * math.cos(a), .012) @ rot(z=-30 * i), hexa=PALE)
    add.lit(vm.torus(.058, .009, 24, 6, .7), "team", face @ tr(0, .012, 0))
    # The gnomon: a gold fin standing off the plate.
    fin = [(.0, -.045), (.052, -.045), (.0, .062)]
    add.plate(k.plate(fin, .014, .003), METAL, at @ tr(0, 0, .008) @ rot(y=-90) @ vm.scl(-1, 1, 1), hexa=GOLD)
    # Two gold cords that run from it over the shoulders.
    for s in (-1, 1):
        add(vm.tube([(.085 * s, .590, -.262), (.150 * s, .650, -.235), (.205 * s, .712, -.140), (.205 * s, .722, -.040)], .011, 6), SHINE, hexa=GOLD)


# ------------------------------------------------------------------ cloak

def cloak(b, torso, legs):
    swing = b.bone("_mantle")

    def rule(co):
        up = smoothstep(.30, .52, co[1])
        leg = (1 - up) * smoothstep(-.05, -.60, co[1]) * .40
        left = smoothstep(-.14, .14, co[0])
        return {torso: up, swing: 1 - up - leg, legs[0]: leg * left, legs[1]: leg * (1 - left)}
    add = Kit(b, "torso", rule)
    nu, nv = 20, 9
    # How far down each column runs: long wisps with deep tears between.
    wisp = [.62, .90, .74, 1.0, .76, .93, .70, 1.0, .82, .96, .74, .97, .80, 1.0, .72, .94, .77, 1.0, .72, .88, .60]

    def at(i, t, off=0.0):
        u = 2 * i / nu - 1
        end = 1.24 * lerp(1.0, wisp[int(i)], .52)
        s = t ** .92
        x = u * (.235 + .175 * s) + .020 * math.sin(i * 1.7) * s
        z = -(.198 + .150 * s + .06 * s * s - .105 * u * u * (1 - .55 * s))
        z += .030 * math.sin(i * math.pi / 2.5) * smoothstep(.05, .55, t)
        return Vector((x, .672 - end * s, z - off))
    out, lining = k.shell([[at(i, j / nv) for j in range(nv + 1)] for i in range(nu + 1)], .010)
    top, mid, hem = k.srgb("2C2540"), k.srgb("453765"), k.srgb("8A6DBE")

    def dusk(co):
        y = co[1]
        return tuple(hem + (mid - hem) * smoothstep(-.58, -.22, y)) if y < -.2 else tuple(mid + (top - mid) * smoothstep(-.22, .55, y))
    add(out, PAINT, color=dusk)
    add(lining, SMALL, color=k.fade("5A4486", "16122A", -.55, .1, 1))
    # The stars it was seen against, still in it.
    for i, t, r, a in ((3, .42, .022, 0), (5, .58, .032, 10), (7, .47, .018, 0), (8, .66, .024, 0), (10, .55, .040, 0), (12, .70, .020, 15), (13, .50, .026, 0),
                       (15, .62, .034, -8), (17, .44, .020, 0), (16, .78, .016, 0), (4, .76, .018, 0), (2, .60, .016, 0), (11, .83, .018, 0), (18, .60, .016, 0)):
        p = at(i, t)
        n = (at(i, t + .05) - at(i, t - .05)).cross(at(i + 1, t) - at(i - 1, t)).normalized()
        n = n if n.z < 0 else -n
        add.star(p + n * .006, n, r, a)


# ------------------------------------------------------------------ limbs

def pauldron(b, i, side):
    """A dark moon in a gold crescent."""
    name = "_pauldrons[%d]" % i
    add = Kit(b, name, b.bone(name))
    c = Vector((.052 * side, .100, 0))
    for j, (y, r, qs) in enumerate(((.0, .150, (90, 62, 34, 8)), (-.052, .156, (24, 2, -18)), (-.102, .148, (14, -6, -26)))):
        g = []
        for m in range(9):
            a = math.radians(lerp(-112, 112, m / 8))
            g.append([(c.x + side * math.cos(a) * r * math.cos(math.radians(q)), c.y + y + r * .88 * math.sin(math.radians(q)),
                       math.sin(a) * r * 1.06 * math.cos(math.radians(q))) for q in qs])
        out, back = k.shell(g, .016)
        add.plate(out, PAINT, hexa=SLATE)
        if j == 2:
            add(back, SMALL, hexa=DEEP)
        add(vm.tube([m[-1] for m in g], .009, 5), SHINE, hexa=GOLD)
    # The crescent faces forward and out, thickest low on the outside.
    moon = tr(c.x + .010 * side, c.y - .010, .010) @ rot(y=38 * side)
    turn = -28 if side > 0 else 208
    add(crescent(.170, .180, .042, .052, turn, 146, 26), METAL, moon, hexa=GOLD)
    q = [math.radians(turn + d) for d in range(-96, 97, 16)]
    add.lit(vm.tube([(.168 * math.cos(a), .168 * math.sin(a), 0) for a in q], .009, 6, [.003] + [.009] * 11 + [.003]), CORONA, moon)
    # Team light on the outer face of the moon.
    spot = tr(c.x + .149 * side, c.y - .004, 0) @ rot(y=90 * side) @ rot(x=-6)
    add.lit(crescent(.036, .042, .016, .022, -90, 130, 14), "team", spot)


def arm(b, name, side):
    upper, fore = b.arm(name, -.27)
    add, up, low = Kit(b, name, vm.split(upper, fore, -.27, .10)), Kit(b, name, upper), Kit(b, name, fore)
    add(vm.loft([(.06, .070, .076, 2.1), (-.04, .086, .092, 2.1), (-.16, .078, .082, 2.1), (-.26, .064, .070, 2.1), (-.34, .070, .076, 2.1), (-.52, .050, .054, 2.1)],
                14, cap0=.4, cap1=.2), PAINT, hexa=VOID)
    for deg, y, r in ((62 * side, -.165, .015), (10, -.200, .011), (150 * side, -.190, .013)):
        a = math.radians(deg)
        up.star((.076 * math.sin(a), y, .082 * math.cos(a)), (math.sin(a), 0, math.cos(a)), r)
    # Elbow: a small cut cop on the back of the joint.
    cop = [(-.046, .010), (0, .072), (.046, .010), (.030, -.056), (-.030, -.056)]
    low.plate(k.shard(k.slate(cop, .032, -.020, (0, .0, .062), .62), .005), PLATE, tr(0, -.268, -.066) @ rot(y=180))
    # Vambrace, flared to the wrist like a bell, with a gold keel and hems.
    low.plate(faceted([(-.516, .104, .112), (-.492, .110, .118), (-.330, .084, .092), (-.312, .074, .082)]), PAINT, hexa=SLATE)
    low.plate(faceted([(-.528, .106, .114), (-.506, .118, .127)], w=.004), METAL, hexa=GOLD)
    low.plate(faceted([(-.336, .092, .100), (-.318, .086, .094)], w=.003), METAL, hexa=GOLD)
    o = [(0, .150), (.030, .110), (.020, -.040), (0, -.060), (-.020, -.040), (-.030, .110)]
    low.plate(k.shard([(x, y * .62, z) for x, y, z in k.slate(o, .016, -.006, shrink=.6)], .003), PAINT,
              tr(.104 * side, -.430, 0) @ rot(y=90 * side) @ rot(x=-9), hexa=LIGHT)
    # The live seam at the wrist, in a dark socket.
    low(vm.cylinder(.098, .098, .010, 14), SMALL, tr(0, -.534, 0), hexa=DEEP)
    low.lit(vm.band(-.556, -.534, .070, .076, 2.4, .012, 16), SEAM)
    # A gauntlet too big for the arm.
    if side > 0:
        low(k.open_hand(1, .95, 1.32), PAINT, tr(0, -.560, 0), hexa=HAND)
        low.plate(k.shard(k.slate([(-.052, .040), (.052, .040), (.046, -.050), (0, -.082), (-.046, -.050)], .024, 0, (0, -.01, .036), .68), .005), PLATE,
                  tr(.026, -.610, 0) @ rot(y=90))
        for z in (.043, .014, -.014, -.040):
            low(vm.ellipsoid(.013, .015, .015, 7, 5), SHINE, tr(.024, -.668, z), hexa=GOLD)
        return
    low(k.fist(-1, .012), PAINT, tr(0, -.622, 0) @ vm.scl(1.55, 1.30, 1.42), hexa=HAND)
    low.plate(k.shard(k.slate([(-.066, .052), (.066, .052), (.062, -.040), (0, -.066), (-.062, -.040)], .026, 0, (0, .0, .040), .70), .005), PLATE,
              tr(-.0, -.600, 0) @ rot(y=-90) @ tr(0, 0, .078 * 1.0 - .0))
    for z in (.050, .017, -.017, -.050):
        low(vm.ellipsoid(.015, .017, .016, 7, 5), SHINE, tr(-.040, -.664, z), hexa=GOLD)


def leg(b, name, side):
    thigh, shin = b.leg(name, -.46, -.86)
    add, up, low = Kit(b, name, vm.split(thigh, shin, -.46, .13)), Kit(b, name, thigh), Kit(b, name, shin)
    add(vm.loft([(.03, .100, .104, 2.2), (-.10, .108, .112, 2.2), (-.30, .090, .096, 2.2), (-.42, .076, .082, 2.2), (-.50, .078, .084, 2.2), (-.62, .082, .088, 2.2),
                 (-.86, .062, .068, 2.2)], 14, cap0=.4, cap1=None), PAINT, hexa=VOID)
    # Tassets: a long cut plate in front of the thigh and one at the side.
    for deg, w, ln, r in ((8 * side, .074, .300, .132), (88 * side, .078, .260, .136)):
        spot = rot(y=deg) @ tr(0, -.040, r) @ rot(x=-7)
        o = [(Vector((x * w, y * ln, 0)), Vector((0, 0, 1))) for x, y in ((-.86, 0), (.86, 0), (1, -.55), (0, -1), (-1, -.55))]
        framed(up, o, .024, (Vector((0, -.45 * ln, 0)), Vector((0, 0, 1)), .042), .014, base=spot)
    for deg, y, r in ((46 * side, -.330, .015), (20 * side, -.372, .010), (150 * side, -.260, .015), (190, -.340, .011)):
        a = math.radians(deg)
        up.star((.094 * math.sin(a), y, .100 * math.cos(a)), (math.sin(a), 0, math.cos(a)), r)
    # Knee: a half moon, flat side up.
    kn = Kit(b, name, vm.split(thigh, shin, -.46, .05))
    cop = [(-.078, .040), (0, .062), (.078, .040), (.066, -.030), (.030, -.076), (-.030, -.076), (-.066, -.030)]
    kn.plate(k.shard(k.slate(cop, .050, -.012, (0, .0, .078), .62), .006), PLATE, tr(0, -.462, .076))
    kn(crescent(.062, .068, .016, .026, -90, 118, 12), SHINE, tr(0, -.452, .096), hexa=GOLD)
    # Greave with a gold keel, and a hem at the ankle.
    low.plate(faceted([(-.836, .092, .108, .014), (-.806, .106, .124, .016), (-.645, .118, .136, .012), (-.560, .106, .122, .010), (-.540, .094, .108, .010)]), PAINT, hexa=SLATE)
    low.plate(k.sweep([(0, -.552, .130), (0, -.645, .152), (0, -.806, .144)], (1, 0, 0), [k.chamfered(w, .018, .004) for w in (.034, .022, .010)]), METAL, hexa=GOLD)
    low.plate(faceted([(-.848, .096, .112, .014), (-.824, .112, .130, .016)], w=.004), METAL, hexa=GOLD)
    # Sabaton: long and pointed, lapped twice.
    low(vm.loft([(-.945, .092, .178, 2.6, 0, .052), (-.918, .098, .186, 2.6, 0, .052)], 16, cap0=0, cap1=0), PAINT, hexa=DEEP)
    foot = [(0, 1), (.56, .50), (1, -.15), (.80, -.80), (0, -1), (-.80, -.80), (-1, -.15), (-.56, .50)]
    low.plate(faceted([(-.922, .102, .226, .066), (-.888, .100, .196, .044), (-.835, .080, .104, .010)], foot), PLATE)
    for i, (z, y) in enumerate(((.176, -.872), (.122, -.846))):
        w = .058 + .012 * i
        low.plate(k.sweep([(-w, y - .034, z - .040), (-w * .5, y + .004, z - .006), (0, y + .014, z + .012), (w * .5, y + .004, z - .006), (w, y - .034, z - .040)],
                          (0, .5, 1), k.chamfered(.022, .012, .003)), METAL, hexa=GOLD if i == 0 else ASH)


def charms(b):
    """What the colonists hung on their shadow."""
    add = Kit(b, "_charms", b.bone("_charms"))
    out = rot(y=52)
    add(vm.torus(.022, .005, 10, 5), SHINE, out @ tr(0, -.006, .030) @ rot(x=90), hexa=GOLD)
    # The smoked glass, on a cord.
    add(vm.tube([out @ Vector(p) for p in ((0, -.024, .032), (.004, -.075, .060), (0, -.118, .078))], .005, 5), SMALL, hexa="8A5A3A")
    glass = out @ tr(0, -.172, .088) @ rot(x=-8)
    add(vm.torus(.046, .010, 18, 6), SHINE, glass @ rot(x=90), hexa=GOLD)
    add(vm.ellipsoid(.042, .042, .010, 14, 6), SMALL, glass, hexa="4A2A1C")
    add.lit(crescent(.022, .025, .010, .008, 135, 130, 12), SMALL, glass @ tr(0, 0, .010), hexa="FFB347")
    add(vm.tube([glass @ Vector((0, -.050, 0)), glass @ Vector((0, -.108, 0))], .010, 6), SMALL, hexa="8A5A3A")
    # A bell and a name tag on a shorter cord.
    add(vm.tube([out @ Vector(p) for p in ((.014, -.022, .030), (.052, -.060, .046), (.056, -.090, .052))], .004, 5), SMALL, hexa="8A5A3A")
    add(vm.lathe([(.006, .0), (.014, -.008), (.018, -.030), (.026, -.042)], 10, cap1=True), SHINE, out @ tr(.056, -.088, .052), hexa=PALE)
    add.plate(k.block(.030, .050, .006, .002), SMALL, out @ tr(-.044, -.085, .050) @ rot(z=-12), hexa="C9C2D6")
    add(vm.tube([out @ Vector(p) for p in ((-.012, -.022, .030), (-.040, -.060, .050))], .004, 5), SMALL, hexa="8A5A3A")


def build(b: vm.Build):
    hips, torso = b.bone("hips"), b.bone("torso")
    legs = (b.leg("leg_l", -.46, -.86)[0], b.leg("leg_r", -.46, -.86)[0])
    body(b, hips, torso)
    leg(b, "leg_l", 1)
    leg(b, "leg_r", -1)
    arm(b, "arm_l", 1)
    arm(b, "arm_r", -1)
    pauldron(b, 0, -1)
    pauldron(b, 1, 1)
    cloak(b, torso, legs)
    sundial(b, torso)
    charms(b)
    head(b)
    halo(b)
