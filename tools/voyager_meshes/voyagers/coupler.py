"""Coupler, Engage (Halcyon): a freight engine that walks.

Made by Opus 5.6 (Dec 2026): a faceted olive locomotive nose with a hazard
striped chest plate and the number 41 on it, for the forty-one ore cars of
its record run; a squat wheelhouse for a head, scowling through a lime strip
of windshield under a cream roof, with a hooded headlamp and air horns; a
ribbed rubber tug fender round the waist over a steel pilot; arms driven like
wheels, with a flanged wheel at each shoulder joined to the elbow by a side
rod; rusted forearms with sprung rail buffers; coupling claws whose lower
knuckle closes between two hooked fingers; feet built as rail trucks on rubber
tracks. A flared smokestack and a radiator ride on its back. Heavy chain runs
over both shoulders and hangs from the claws and the rear coupler, and every
few links glow.
"""

import math

import bmesh
import vm
from vm import Vector, lerp, rot, smoothstep, tr
from voyagers import o6kit as k

HULL = "hull+ink"            # the olive paint
INKED = "rgb:FFFFFF+ink"     # painted per vertex, like the next three
PLAIN = "rgb:FFFFFF"
METAL = "rgb:FFFFFF+metal"
STEELY = "rgb:FFFFFF+metal+ink"
GLOW = "var:_glow_mat"
LAMP = "var:_lamp_mat"
STACK = "var:_stack_mat"

BLACK = "1A1B19"
DARK = "30322C"
IRON = "62655F"
STEEL = "AEB2B0"
YELLOW = "DDB52E"
OLIVE = "68743A"
RUST = "8A4A24"
DEEP = "5E3019"
CREAM = "E6DEC6"
CLAWS = {"arm_l": "0/2/4/5", "arm_r": "0/2/3/5"}


def tone(h):
    c = tuple(k.srgb(h))
    return lambda co: c


def grimy(h, y0, y1, dirt=DEEP, most=.7, axis=1):
    """Paint `h` with rust dust: all of it below y0, none above y1."""
    a, d = k.srgb(h), k.srgb(dirt)
    return lambda co: tuple(a + (d - a) * most * (1 - smoothstep(y0, y1, co[axis] + .025 * math.sin(co.x * 37 + co.z * 29))))


class Pen:
    """Adds painted pieces to one bone, in the space of one node."""

    def __init__(self, b, at, bone=None):
        self.b, self.at = b, at
        self.bone = b.bone(at) if bone is None else bone

    def __call__(self, bm, color, local=None, role=PLAIN, flat=False, ao=True):
        self.b.add(bm, role, self.bone, at=self.at, local=local, ao=ao, flat=flat, color=tone(color) if isinstance(color, str) else color)

    def hull(self, bm, local=None, flat=True, color=None):
        self.b.add(bm, HULL, self.bone, at=self.at, local=local, flat=flat, color=color)

    def lit(self, bm, role, local=None, flat=True):
        self.b.add(bm, role, self.bone, at=self.at, local=local, ao=False, flat=flat)

    def bolts(self, spots, r=.013, color=STEEL, local=None):
        self(vm.merge(*[vm.moved(vm.ellipsoid(r, r, r, 5, 3), tr(*p)) for p in spots]), color, local, METAL)


def mirrored(pts):
    return [(s * x, y, z) for x, y, z in pts for s in (-1, 1)]


def across(r, h, segs=14, bevel=.006):
    """A round pin along X, centered (use flat)."""
    return vm.moved(vm.slab(k.ring_pts(r, r, segs), h, bevel, 1), rot(y=90))


def profile(zy, width, w=.006):
    """A plate cut to a side view outline of (z, y) points, `width` across X."""
    return vm.moved(vm.slab(zy, width, w, 1), rot(y=-90))


def clip(poly, nx, ny, d):
    """The part of a convex outline where nx*x + ny*y <= d."""
    out = []
    for p, q in zip(poly, poly[1:] + poly[:1]):
        a, c = nx * p[0] + ny * p[1] - d, nx * q[0] + ny * q[1] - d
        if a <= 0:
            out.append(p)
        if (a < 0 < c) or (c < 0 < a):
            t = a / (a - c)
            out.append((lerp(p[0], q[0], t), lerp(p[1], q[1], t)))
    return out


def prism(poly, t):
    """A thin painted mark: the outline at z = t with its sides down to 0."""
    bm = bmesh.new()
    a = [bm.verts.new((x, y, t)) for x, y in poly]
    c = [bm.verts.new((x, y, 0)) for x, y in poly]
    bm.faces.new(a)
    bm.faces.new(list(reversed(c)))
    for i in range(len(poly)):
        j = (i + 1) % len(poly)
        bm.faces.new((a[i], c[i], c[j], a[j]))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    return bm


def hazard(poly, pitch=.07, lean=.8, t=.004, start=0.0):
    """Slanted warning stripes cut to a convex outline, facing +Z."""
    us = [x - lean * y for x, y in poly]
    bits, u = [], min(us) + start
    while u < max(us):
        part = clip(clip(poly, 1, -lean, u + pitch * .5), -1, lean, -u)
        if len(part) > 2:
            bits.append(prism(part, t))
        u += pitch
    return vm.merge(*bits)


def streaks(spots, t=.003):
    """Rust runs, facing +Z: (x, top, width, length) each, tapering down."""
    return vm.merge(*[prism([(x - w * .5, y), (x - w * .28, y - n * .55), (x + w * .05, y - n), (x + w * .34, y - n * .45), (x + w * .5, y)], t)
                      for x, y, w, n in spots])


def link(length, width, r):
    """One chain link in the XY plane, long along Y."""
    pts, a, h = [], width * .5 - r, length * .5 - width * .5
    for s in (1, -1):
        pts += [(a * math.cos(t) * s, (h + a * math.sin(t)) * s, 0) for t in [math.pi * i / 4 for i in range(5)]]
    return k.sweep(pts, (0, 0, 1), k.ring_pts(r, r, 4), close=True)


def chain(p, path, out, pitch=.108, r=.0165, lit=lambda i, n: i % 4 == 2):
    """Links laid along `path`, every other one on edge. out(point) is the
    way the flat links face."""
    pts = [Vector(q) for q in path]
    runs = [(c - a).length for a, c in zip(pts, pts[1:])]
    n = max(1, round(sum(runs) / pitch))
    pitch = sum(runs) / n
    dull, bright = [], []
    for i in range(n):
        d, j = (i + .5) * pitch, 0
        while j < len(runs) - 1 and d > runs[j]:
            d -= runs[j]
            j += 1
        at = pts[j].lerp(pts[j + 1], d / runs[j])
        y = (pts[j + 1] - pts[j]).normalized()
        z = Vector(out(at))
        z = (z - y * z.dot(y)).normalized()
        x = y.cross(z)
        m = tr(*at) @ vm.Matrix(((x.x, y.x, z.x, 0), (x.y, y.y, z.y, 0), (x.z, y.z, z.z, 0), (0, 0, 0, 1))) @ rot(y=20 if i % 2 else 96)
        (bright if lit(i, n) else dull).append(vm.moved(link(pitch + r * 2.9, pitch * .92, r), m))
    p(vm.merge(*dull), STEEL, None, STEELY)
    if bright:
        p.lit(vm.merge(*bright), GLOW, None, False)


def spring(p, r, y0, y1, turns, local=None, wire=.012, color=YELLOW, segs=10):
    """A coil spring round Y, drawn as stacked rings."""
    p(vm.merge(*[vm.moved(vm.torus(r, wire, segs, 4), tr(0, lerp(y0, y1, (i + .5) / turns), 0) @ rot(x=7)) for i in range(turns)]), color, local)


def rail_wheel(p, r, local, hub=YELLOW, segs=18, holes=True):
    """A flanged rail wheel lying on its side: the flange down, hub up +Y."""
    p(vm.lathe([(r, .0), (r, .016), (r * .90, .024), (r * .90, .052), (r * .78, .056), (r * .70, .036), (r * .40, .034), (r * .34, .056), (r * .30, .058)], segs), STEEL, local, STEELY)
    if holes:
        p(vm.merge(*[vm.moved(k.bar(r * .20, .008, r * .13), rot(y=a) @ tr(0, .037, r * .56)) for a in range(0, 360, 60)]), BLACK, local, PLAIN, True)
    p(vm.cylinder(r * .24, r * .20, .024, 8), hub, local @ tr(0, .052, 0))


# ---------------------------------------------------------------- torso

NOSE = mirrored([
    (.330, .190, .190), (.250, .190, .270), (.330, .190, -.230), (.250, .190, -.270),
    (.415, .420, .200), (.300, .400, .330), (.415, .420, -.250), (.330, .420, -.300),
    (.418, .700, .180), (.300, .690, .320), (.418, .720, -.250), (.330, .720, -.300),
    (.330, .815, .110), (.240, .805, .215), (.330, .815, -.220)])


def ring_path(rx, rz, y, n, power=3.0):
    return [(x, y, z) for x, z in vm.superellipse(rx, rz, power, n)]


def torso(b, hips, body):
    p = Pen(b, "torso")
    waist = vm.split(body, hips, .10, .16)
    # A rubber bellows waist.
    rings = []
    for i in range(3):
        y = -.04 + i * .050
        rings += [(y, .270, .190, 3.2), (y + .025, .305, .225, 3.2)]
    b.add(vm.loft(rings, 14, cap0=None, cap1=None), PLAIN, waist, at="torso", color=tone(BLACK))
    # The locomotive nose.
    p.hull(k.shard(NOSE, .016), None, True, lambda co: tuple(lerp(a, 1.0, smoothstep(.16, .50, co.y + .03 * math.sin(co.x * 31))) for a in (1.0, .70, .55)))

    # Tug fender: ribbed rubber held by steel clamps.
    fender = ring_path(.425, .325, .120, 38)
    p(k.sweep(fender, (0, 1, 0), [[(a * f, c * f) for a, c in k.ring_pts(.064, .050, 6)] for f in [1.0 if i % 2 else .85 for i in range(38)]], close=True), BLACK, None, INKED)
    for a in (38, 90, 142, 218, 270, 322):
        s, c = math.sin(math.radians(a)), math.cos(math.radians(a))
        q = (abs(s / .425) ** 3 + abs(c / .325) ** 3) ** (-1 / 3)
        m = tr(s * q, .120, c * q) @ rot(y=math.degrees(math.atan2(s * abs(s) / .425 ** 3, c * abs(c) / .325 ** 3)))
        p(k.block(.052, .152, .124, .010), STEEL, m, STEELY, True)
        p.bolts([(0, .045, .064), (0, -.045, .064)], .011, IRON, m)

    front(p)
    sides(p)
    back(p)

    # Chains over both shoulders, from the rear clamps to the front ones.
    for s in (-1, 1):
        path = [(.355 * s, .160, .315), (.385 * s, .270, .300), (.398 * s, .420, .302), (.396 * s, .600, .296), (.390 * s, .700, .282), (.345 * s, .800, .215),
                (.300 * s, .850, .100), (.290 * s, .855, -.080), (.300 * s, .850, -.210), (.330 * s, .780, -.310), (.345 * s, .600, -.335), (.345 * s, .420, -.335), (.330 * s, .170, -.300)]
        chain(p, path, lambda q, s=s: (q.x * .8, max(0, q.y - .72) * 6, q.z * 1.4), lit=lambda i, n: i in (1, 5, n - 6, n - 2))
        # Fairlead rollers on the deck keep the chain in place.
        for z in (.095, -.165):
            p(k.block(.120, .030, .050, .006), IRON, tr(.292 * s, .822, z), PLAIN, True)


DIGITS = {"4": ((-.030, .024, .020, .070), (.024, .0, .020, .118), (.0, -.010, .080, .020)), "1": ((.006, .0, .022, .118), (-.012, .044, .020, .018), (.006, -.051, .058, .018))}


def front(p):
    # Team light under the brow of the nose.
    g = tr(0, .652, .329) @ rot(x=2)
    p(k.block(.470, .056, .030, .008), DARK, g, PLAIN, True)
    p.lit(k.block(.430, .028, .016, .004), "team", g @ tr(0, 0, .014))
    # Chest plate: hazard chevrons each side of the number board.
    f = tr(0, .512, .345)
    o = [(-.290, -.070), (-.255, -.105), (.255, -.105), (.290, -.070), (.290, .068), (.255, .103), (-.255, .103), (-.290, .068)]
    p(vm.slab(o, .050, .009, 1), grimy(YELLOW, -.13, -.02, RUST, .55), f, INKED, True)
    for s in (-1, 1):
        half = [(.108, -.092), (.250, -.092), (.277, -.064), (.277, .062), (.250, .090), (.108, .090)]
        half = half if s > 0 else [(-x, y) for x, y in half[::-1]]
        p(hazard(half, .092, -.75 * s, .004, .010), BLACK, f @ tr(0, 0, .0245), PLAIN, True)
    p(vm.slab(k.chamfered(.216, .186, .026), .034, .007, 1), BLACK, f @ tr(0, 0, .022), INKED, True)
    p(vm.slab(k.chamfered(.196, .166, .020), .006, .0), CREAM, f @ tr(0, 0, .040), PLAIN, True)
    p(vm.slab(k.chamfered(.182, .152, .016), .006, .0), BLACK, f @ tr(0, 0, .0425), PLAIN, True)
    for x, d in ((-.040, "4"), (.044, "1")):
        p(vm.merge(*[vm.moved(k.bar(w, h, .008), tr(cx + x, cy, 0)) for cx, cy, w, h in DIGITS[d]]), CREAM, f @ tr(0, 0, .046), PLAIN, True, False)
    p.bolts([(x, y, .027) for x in (-.262, .262) for y in (-.076, .074)], .014, STEEL, f)
    # Radiator grille over a rusted panel.
    g = tr(0, .310, .306) @ rot(x=16)
    p(k.block(.430, .150, .030, .008), grimy(RUST, -.09, .03), g, INKED, True)
    p(vm.merge(*[vm.moved(k.block(.046, .120, .022, .005), tr(-.171 + i * .057, 0, .020)) for i in range(7)]), STEEL, g, METAL, True)
    p(vm.merge(*[k.bar(.420, .014, .058), vm.moved(k.bar(.420, .014, .058), tr(0, .055, 0)), vm.moved(k.bar(.420, .014, .058), tr(0, -.055, 0))]), DARK, g @ tr(0, 0, .010), PLAIN, True)


def sides(p):
    for s in (-1, 1):
        # Yellow grab irons up the flank, rust running from the seams.
        m = tr(.420 * s, .0, -.030) @ rot(y=90 * s)
        for y in (.470, .560):
            p(vm.tube([(-.10, y, 0), (-.10, y, .032), (.10, y, .032), (.10, y, 0)], .011, 5), YELLOW, m)
        p(streaks([(-.150, .690, .040, .20), (-.060, .690, .026, .13), (.160, .700, .036, .22)]), DEEP, m @ tr(0, 0, -.002), PLAIN, True)
        # Rust under the deck edge on the front corners.
        c = tr(.360 * s, .0, .2595) @ rot(y=49 * s)
        p(streaks([(-.020, .660, .040, .17), (.030, .670, .028, .24)]), DEEP, c, PLAIN, True)


def back(p):
    # Engine box: a radiator with a fan behind bars, louvers, a team light.
    e = tr(-.075, .510, -.350) @ rot(y=180)
    p(k.shard([(x, y, z) for x, y in ((-.235, -.190), (.235, -.190), (.235, .150), (-.235, .150)) for z in (-.08,)] +
              [(x, y, z) for x, y, z in ((-.215, -.180, .070), (.215, -.180, .070), (.215, .120, .070), (-.215, .120, .070), (-.215, .175, .0), (.215, .175, .0), (.235, .150, -.08), (-.235, .150, -.08))], .010),
      DARK, e, INKED, True)
    n = e @ tr(0, -.030, .070)
    p(vm.moved(vm.lathe([(.138, .0), (.138, .022), (.120, .028), (.112, .010), (.112, .0)], 22), rot(x=90)), YELLOW, n, INKED)
    p(vm.moved(vm.cylinder(.114, .114, .006, 22), rot(x=90)), BLACK, n, PLAIN)
    p(vm.merge(*[vm.moved(k.bar(.040, .088, .006), rot(z=a) @ tr(.008, .058, .010) @ rot(y=28)) for a in range(0, 360, 60)]), STEEL, n, METAL, True)
    p(vm.moved(vm.cylinder(.028, .024, .022, 10, .003), rot(x=90)), IRON, n, PLAIN)
    p(vm.merge(*[vm.moved(k.bar(.012, .248, .008), tr(x, 0, .027)) for x in (-.050, .050)] + [vm.moved(k.bar(.248, .012, .008), tr(0, y, .027)) for y in (-.050, .050)]), DARK, n, PLAIN, True)
    p(vm.merge(*[vm.moved(k.bar(.050, .010, .014), tr(x, y, .072) @ rot(x=30)) for x in (-.180, .180) for y in (-.110, -.080, -.050, -.020, .010, .040)]), IRON, e, PLAIN, True)
    p.lit(k.block(.350, .024, .014, .004), "team", e @ tr(0, .148, .040) @ rot(x=-52))
    # Smokestack: a riveted pipe flaring to a hot lip.
    t = tr(.210, .640, -.330)
    p(k.block(.200, .200, .200, .014), grimy(RUST, -.10, .12, DEEP, .8), t @ tr(0, -.030, .0), INKED, True)
    p(vm.lathe([(.088, .050), (.088, .085), (.066, .100), (.062, .300), (.074, .330), (.112, .420), (.118, .440), (.118, .476), (.100, .490), (.082, .486), (.066, .400)], 13, True, True), DARK, t, INKED)
    for y, r in ((.150, .069), (.265, .068)):
        p(vm.band(y - .013, y + .013, r + .006, r + .006, 2, .014, 14), STEEL, t, METAL)
    p.lit(vm.torus(.098, .016, 18, 5), STACK, t @ tr(0, .490, 0), False)
    p.lit(vm.cylinder(.074, .074, .010, 14), STACK, t @ tr(0, .440, 0), False)
    p(vm.tube([(.075, .10, .02), (.115, .14, .05), (.105, .22, .09), (.02, .24, .12)], .012, 5), IRON, t)
    p(k.bar(.050, .110, .020), IRON, t @ tr(0, .475, -.114), PLAIN, True)


def flap(b):
    p = Pen(b, "_flap")
    # The rain cap stands ajar on its hinge, a counterweight behind.
    p(across(.014, .080, 6, 0), IRON, None, METAL, True)
    m = rot(x=-30)
    p(vm.cylinder(.098, .090, .018, 14, .004), DARK, m @ tr(0, .004, .098), INKED)
    p(k.block(.030, .016, .120, .004), YELLOW, m @ tr(0, .020, .050), PLAIN, True)
    p(vm.ellipsoid(.024, .024, .024, 6, 4), STEEL, m @ tr(0, .004, -.040), METAL)


# ---------------------------------------------------------------- lantern, tow chain

def lantern(b):
    p = Pen(b, "_lantern")
    p(vm.moved(vm.torus(.030, .006, 10, 4), rot(x=90)), STEEL, tr(0, -.024, 0), METAL)
    p(vm.lathe([(.016, -.052), (.034, -.062), (.046, -.078), (.046, -.090)], 10), YELLOW, None, INKED)
    p.lit(vm.lathe([(.030, -.088), (.039, -.105), (.039, -.140), (.030, -.156)], 10), GLOW, None, False)
    p(vm.merge(*[vm.moved(k.bar(.007, .076, .007), rot(y=a) @ tr(0, -.122, .044)) for a in (45, 135, 225, 315)]), DARK, None, PLAIN, True)
    p(vm.lathe([(.046, -.155), (.050, -.164), (.050, -.184), (.036, -.190)], 10), YELLOW, None, INKED)


def tow(b):
    p = Pen(b, "_tow")
    chain(p, [(0, .0, 0), (0, -.300, 0)], lambda q: (0, 0, 1), .080, .0145, lambda i, n: i == 1)
    hook = [(0, -.300), (0, -.345), (.030, -.372), (.045, -.410), (.020, -.446), (-.024, -.440), (-.042, -.404)]
    p(vm.tube([(x, y, 0) for x, y in hook], .018, 6, [.013, .018, .020, .022, .021, .017, .008]), YELLOW, rot(y=90), INKED)


# ---------------------------------------------------------------- hips

def pelvis(b):
    p = Pen(b, "hips")
    p(k.shard(mirrored([(.280, .050, .160), (.280, .050, -.180), (.200, .060, .230), (.200, .060, -.240), (.090, -.120, .150), (.090, -.120, -.150),
                        (.100, -.050, .235), (.100, -.050, -.240)]), .012), DARK, None, INKED, True)
    # The pilot: a raked steel wedge of slats under the fender.
    top = [(-.250, .300), (0, .400), (.250, .300)]
    for x0, x1, z0, z1 in ((-.250, 0, .300, .400), (0, .250, .400, .300)):
        for i in range(4):
            t = (i + .5) / 4
            x, z = lerp(x0, x1, t), lerp(z0, z1, t)
            turn = math.degrees(math.atan2(-(z1 - z0), x1 - x0))
            n = .140 + .045 * (1 - abs(x) / .25)
            p(k.block(.044, n, .022, .005), STEEL, tr(x * .97, .060 - n * .5, z - .022) @ rot(y=turn) @ rot(x=14), STEELY, True)
    p(k.sweep([(x, .058, z - .012) for x, z in top], (0, 1, 0), k.chamfered(.040, .050, .010)), YELLOW, None, INKED, True)
    p(k.block(.060, .040, .240, .006), IRON, tr(0, .010, .280), PLAIN, True)
    # Rear coupler: a drawhead, its knuckle and the pin the tow chain hangs on.
    p(k.block(.160, .110, .150, .012), IRON, tr(0, .010, -.300), INKED, True)
    p(profile([(-.34, .075), (-.34, -.045), (-.40, -.060), (-.445, -.030), (-.445, .010), (-.41, .010), (-.40, .045), (-.445, .055), (-.44, .085), (-.40, .092)][::-1], .110), STEEL, None, STEELY, True)
    p(vm.cylinder(.018, .018, .170, 8), YELLOW, tr(0, -.065, -.415))


# ---------------------------------------------------------------- head

def head(b):
    p = Pen(b, "head")
    # Cab: walls, then a raked windshield that wraps the corners.
    p.hull(k.shard(mirrored([(.215, -.110, .150), (.170, -.110, .195), (.215, -.110, -.170), (.232, .005, .160), (.180, .005, .212), (.232, .005, -.180),
                             (.200, .140, .110), (.150, .140, .160), (.200, .140, -.160)]), .009))
    strip = [(-.236, .060, -.060), (-.232, .058, .100), (-.180, .052, .190), (0, .042, .204), (.180, .052, .190), (.232, .058, .100), (.236, .060, -.060)]
    p(k.sweep([(x, y, z) for x, y, z in strip], (0, 1, 0), k.chamfered(.112, .030, .006)), BLACK, None, INKED, True)
    p.lit(k.sweep([(x * 1.03, y - .004, z * 1.035 + .004) for x, y, z in strip], (0, 1, 0), k.chamfered(.070, .024, .004)), GLOW)
    # Window posts: one in the middle, one on each corner.
    p(k.block(.022, .104, .020, .004), BLACK, tr(0, .044, .222), PLAIN, True)
    for s in (-1, 1):
        p(k.block(.018, .104, .020, .004), BLACK, tr(.193 * s, .052, .200) @ rot(y=45 * s), PLAIN, True)
        p(k.block(.018, .104, .020, .004), BLACK, tr(.248 * s, .060, .055) @ rot(y=90 * s), PLAIN, True)
        # Wipers and mirrors.
        p(vm.tube([(.040 * s, .004, .222), (.120 * s, .058, .221)], .0055, 4), DARK)
        p(vm.tube([(.225 * s, .000, .150), (.320 * s, .010, .160), (.322 * s, .050, .160)], .008, 4), IRON)
        p(k.block(.022, .082, .046, .006), YELLOW, tr(.322 * s, .060, .162), INKED, True)
    # Cream roof: its brow dips in the middle, so the windshield scowls.
    p(k.shard(mirrored([(.262, .118, .130), (.258, .112, -.205), (.200, .104, .245), (0, .084, .285), (.250, .150, .125), (.250, .150, -.200), (.190, .146, .228), (0, .132, .262),
                        (.165, .190, .070), (.165, .190, -.150), (0, .205, .120), (0, .208, -.150)]), .007), grimy(CREAM, .10, .15, RUST, .35), None, INKED, True)
    p.lit(k.block(.052, .014, .190, .004), "team", tr(0, .210, -.020))
    # Two ribs and a rust run on the roof, so it is not one blank sheet.
    for x in (-.180, .180):
        p(k.bar(.016, .012, .270), IRON, tr(x, .184, -.050) @ rot(z=-24 * (1 if x > 0 else -1)), PLAIN, True)
    p(k.bar(.300, .010, .016), IRON, tr(0, .196, .100) @ rot(x=14), PLAIN, True)
    # Air horns on his right, a beacon on his left.
    for x, n in ((-.125, .150), (-.075, .115)):
        h = tr(x, .222, -.060) @ rot(x=90)
        p(vm.lathe([(.012, .0), (.014, n * .6), (.022, n * .85), (.036, n), (.028, n), (.012, n * .8)], 8), STEEL, h, METAL)
    p(k.block(.100, .034, .040, .006), DARK, tr(-.100, .200, -.050), PLAIN, True)
    p(vm.cylinder(.038, .034, .026, 12, .004), DARK, tr(.115, .186, -.060), INKED)
    p.lit(vm.ellipsoid(.027, .034, .027, 10, 6), GLOW, tr(.115, .220, -.060), False)
    # Hooded headlamp, like a nose.
    m = tr(0, -.066, .190) @ rot(x=90)
    p(vm.lathe([(.060, -.010), (.066, .010), (.076, .050), (.082, .070), (.076, .080), (.064, .074), (.060, .050)], 18), STEEL, m, STEELY)
    p.lit(vm.ellipsoid(.062, .026, .062, 16, 8), LAMP, m @ tr(0, .058, 0), False)
    p(k.shard([(x, y, z) for x, y, z in ((-.085, .010, .230), (.085, .010, .230), (-.070, -.004, .306), (.070, -.004, .306), (-.060, .026, .230), (.060, .026, .230), (-.052, .010, .300), (.052, .010, .300))], .004), YELLOW, None, INKED, True)
    # Cheek vents either side of the lamp.
    p(vm.merge(*[vm.moved(k.bar(.050, .010, .012), tr(s * .135, y, .204)) for s in (-1, 1) for y in (-.090, -.066, -.042)]), BLACK, None, PLAIN, True)


# ---------------------------------------------------------------- arms

def arm(b, name, s):
    upper, fore = b.arm(name, -.300)
    u, f = Pen(b, name, upper), Pen(b, name, fore)
    # Shoulder housing: olive, a rusted lid with a team light.
    u.hull(k.shard([(x * s, y, z) for x, y, z in (
        (-.110, -.110, .130), (-.110, -.110, -.130), (-.125, .080, .160), (-.125, .080, -.160), (-.070, .130, .120), (-.070, .130, -.120),
        (.110, .130, .120), (.110, .130, -.120), (.165, .070, .165), (.165, .070, -.165), (.155, -.110, .140), (.155, -.110, -.140))], .012))
    t = tr(.022 * s, .134, 0)
    u(k.block(.160, .026, .230, .007), grimy(RUST, -.02, .03, DEEP, .6, 0), t, INKED, True)
    u.lit(k.block(.050, .014, .170, .004), "team", t @ tr(0, .016, 0))
    # Drive wheels at the shoulder and the elbow, joined by a side rod.
    out = tr(.160 * s, -.005, 0) @ rot(z=-90 * s)
    rail_wheel(u, .146, out)
    u(vm.loft([(-.095, .090, .094, 3.4), (-.200, .080, .084, 3.4), (-.290, .074, .078, 3.4)], 14, cap0=0, cap1=0), DARK, None, INKED)
    spring(u, .092, -.225, -.125, 2, None, .016)
    u(across(.082, .190, 14, .010), IRON, tr(0, -.300, 0), INKED, True)
    rail_wheel(u, .092, tr(.095 * s, -.300, 0) @ rot(z=-90 * s), YELLOW, 14, False)
    u(k.shard([(.212 * s, .000, -.030), (.212 * s, .000, .030), (.236 * s, .000, -.026), (.236 * s, .000, .026), (.150 * s, -.300, -.026), (.150 * s, -.300, .026), (.176 * s, -.300, -.022), (.176 * s, -.300, .022)], .005), YELLOW, tr(0, 0, .068), INKED, True)
    for x, y, r in ((.224, .000, .036), (.166, -.298, .030)):
        u(across(r, .044, 12, .005), STEEL, tr(x * s, y, .068), STEELY, True)
    # Forearm: a rusted gondola car, ribbed, with an olive top rail.
    f(vm.cylinder(.066, .066, .080, 12), DARK, tr(0, -.390, 0), PLAIN)
    f(k.shard([(a * x, y, c * z) for a in (-1, 1) for c in (-1, 1) for x, y, z in ((.100, -.350, .085), (.080, -.350, .110), (.128, -.400, .115), (.110, -.400, .138), (.128, -.545, .115), (.110, -.545, .138), (.100, -.575, .100))], .010),
      grimy(RUST, -.60, -.42), None, INKED, True)
    f.hull(vm.moved(vm.slab(k.chamfered(.282, .302, .046), .040, .008, 1), rot(x=90)), tr(0, -.392, 0))
    for z in (-.080, 0, .080):
        f(k.block(.020, .140, .026, .005), IRON, tr(.134 * s, -.490, z), PLAIN, True)
    f.lit(k.block(.014, .024, .140, .004), "team", tr(.144 * s, -.392, 0))
    f(streaks([(-.060, -.415, .034, .11), (.050, -.415, .042, .14)]), DEEP, tr(0, 0, -.1385) @ rot(y=180), PLAIN, True)
    # Sprung rail buffer: it slides out along +Z.
    f(vm.moved(vm.lathe([(.080, .0), (.080, .016), (.062, .024)], 14), rot(x=90)), DARK, tr(0, -.470, .132), INKED)
    q = Pen(b, "_buffers[%d]" % (0 if s > 0 else 1))
    d = tr(0, -.050, 0)
    q(vm.moved(vm.tube([(0, 0, 0), (0, .210, 0)], .034, 9), rot(x=90)), STEEL, d @ tr(0, 0, -.160), METAL)
    spring(q, .046, .0, .055, 2, d @ rot(x=90), .011, YELLOW)
    q(vm.moved(vm.lathe([(.060, .050), (.112, .062), (.116, .074), (.112, .086), (.080, .096), (.0801, .0961)], 16), rot(x=90)), IRON, d, STEELY)
    q.lit(vm.moved(vm.torus(.086, .010, 16, 4), rot(x=90)), GLOW, d @ tr(0, 0, .092), False)
    q(vm.moved(vm.cylinder(.032, .026, .012, 10), rot(x=90)), YELLOW, d @ tr(0, 0, .094))
    claw(b, name, s)


UPPER = [(-.060, -.030), (.080, -.020), (.150, -.030), (.205, -.062), (.232, -.112), (.262, -.112), (.290, -.050), (.270, .022), (.205, .068), (.110, .086), (-.060, .080)]
LOWER = [(-.036, .010), (-.030, -.052), (.040, -.092), (.118, -.090), (.180, -.056), (.206, .006), (.196, .062), (.170, .062), (.152, .010), (.104, -.026), (.040, -.030), (.010, .026)]


def claw(b, name, s):
    """The coupling claw (its node is scaled 1.4 by the model)."""
    p = Pen(b, CLAWS[name])
    p(k.shard([(a * x, y, z) for a in (-1, 1) for x, y, z in ((.080, .086, .060), (.080, .086, -.080), (.118, .040, .080), (.118, .050, -.110), (.118, -.080, .040), (.110, -.080, -.100), (.070, -.110, .020), (.070, -.110, -.080))], .008),
      DARK, None, INKED, True)
    # Two hooked fingers above, with a glowing inlay down each front.
    for x in (-.088, .088):
        p(profile(UPPER, .078, .008), grimy(STEEL, -.03, .17, RUST, .8, 2), tr(x, 0, 0), STEELY, True)
        p.lit(k.sweep([(x, .052, .234), (x, .018, .276), (x, -.046, .293), (x, -.092, .275)], (1, 0, 0), k.chamfered(.022, .014, .003)), GLOW)
    p(k.block(.150, .026, .090, .006), YELLOW, tr(0, .084, .070), INKED, True)
    # The palm lights up behind the open jaw.
    p.lit(k.block(.100, .050, .014, .004), GLOW, tr(0, -.042, .086))
    p(across(.034, .284, 12, .005), IRON, tr(0, -.080, .060), INKED, True)
    for x in (-1, 1):
        p(vm.cylinder(.022, .018, .014, 6), YELLOW, tr(.140 * x, -.080, .060) @ rot(z=-90 * x))
    # The uncoupling lever.
    p(vm.tube([(.060 * s, .080, -.060), (.128 * s, .070, -.070), (.150 * s, .020, -.060), (.150 * s, -.030, -.020)], .011, 5), YELLOW, None, PLAIN)
    j = Pen(b, "_jaws[%d]" % (0 if s > 0 else 1))
    j(profile(LOWER, .092, .008), grimy(STEEL, -.03, .14, RUST, .8, 2), None, STEELY, True)
    j.lit(k.sweep([(0, -.050, .186), (0, .006, .210), (0, .050, .201)], (1, 0, 0), k.chamfered(.026, .014, .003)), GLOW)
    h = Pen(b, "_hang[%d]" % (0 if s > 0 else 1))
    chain(h, [(0, .020, 0), (0, -.420, 0)], lambda q: (1, 0, 0), .084, .0135, lambda i, n: i == n - 1)


# ---------------------------------------------------------------- legs

def leg(b, name, s):
    thigh, shin = b.leg(name, -.370, -.640)
    u, f = Pen(b, name, thigh), Pen(b, name, shin)
    u(across(.105, .200, 14, .008), IRON, tr(0, -.030, 0), PLAIN, True)
    u.hull(k.shard([(a * x, y, c * z) for a in (-1, 1) for c in (-1, 1) for x, y, z in ((.120, -.010, .085), (.085, .010, .130), (.135, -.120, .100), (.095, -.120, .150), (.118, -.310, .080), (.080, -.310, .122))], .011),
           None, True, lambda co: tuple(lerp(a, 1.0, smoothstep(-.34, -.12, co.y)) for a in (1.0, .72, .58)))
    u(k.block(.020, .170, .110, .006), RUST, tr(.134 * s, -.180, 0), INKED, True)
    u.bolts([(.146 * s, y, z) for y in (-.115, -.245) for z in (-.036, .036)], .012)
    # Knee: a wide pin under a rusted guard with a yellow edge.
    f(across(.090, .236, 14, .010), DARK, tr(0, -.370, 0), INKED, True)
    for x in (-1, 1):
        f(vm.cylinder(.044, .036, .014, 8), YELLOW, tr(.116 * x, -.370, 0) @ rot(z=-90 * x))
    g = tr(0, -.375, .098) @ rot(x=-6)
    f(k.shard(k.slate([(-.108, -.050), (-.070, -.110), (.070, -.110), (.108, -.050), (.108, .060), (.070, .095), (-.070, .095), (-.108, .060)], .062, -.010, shrink=.74), .007), grimy(RUST, -.12, .06), g, INKED, True)
    f(k.block(.130, .022, .016, .004), YELLOW, g @ tr(0, .046, .062), PLAIN, True)
    f(k.block(.130, .022, .016, .004), YELLOW, g @ tr(0, .008, .062), PLAIN, True)
    # Shin: a dark post between two yellow springs.
    f(vm.loft([(-.380, .076, .086, 3.4), (-.480, .070, .080, 3.4), (-.590, .086, .110, 3.4)], 14, cap0=0, cap1=0), DARK, None, INKED)
    for x in (-.104, .104):
        f(vm.tube([(x, -.610, 0), (x, -.415, 0)], .020, 6), STEEL, None, METAL)
        spring(f, .036, -.575, -.440, 3, tr(x, 0, 0), .015, YELLOW, 8)
    # Foot: a rail truck. A bolster, side frames, and a rubber track.
    f(k.shard([(a * x, y, z) for a in (-1, 1) for x, y, z in ((.150, -.640, .150), (.150, -.640, -.130), (.140, -.575, .070), (.140, -.575, -.080), (.080, -.560, .080), (.080, -.560, -.090), (.110, -.640, .235))], .010),
      grimy(OLIVE, -.65, -.55, DEEP, .5), None, INKED, True)
    loop = [(.220, -.800), (.292, -.745), (.302, -.700), (.270, -.650), (.215, -.630), (-.125, -.630), (-.180, -.655), (-.205, -.710), (-.190, -.765), (-.140, -.800)]
    f(profile(loop, .260, .012), BLACK, None, INKED, True)
    # Steel cleats round the track.
    pts = [Vector((0, y, z)) for z, y in loop]
    bits = []
    for i, n in ((0, 1), (1, 1), (3, 1), (4, 4), (6, 1), (8, 1), (9, 4)):
        a, c = pts[i], pts[(i + 1) % 10]
        d = (c - a).normalized()
        for j in range(n):
            m = a.lerp(c, (j + .5) / n)
            if n == 1 or i == 9 or abs(m.z - .04) > .12:
                bits.append(vm.moved(k.bar(.284, .020, .034), tr(*m) @ rot(x=math.degrees(math.atan2(-d.y, d.z)))))
    f(vm.merge(*bits), IRON, None, METAL, True)
    for z in (-.090, .180):
        rail_wheel(f, .078, tr(.128 * s, -.712, z) @ rot(z=-90 * s), YELLOW, 14, False)
        f(across(.066, .030, 12, .006), IRON, tr(-.140 * s, -.712, z), METAL, True)
    f(k.block(.022, .042, .320, .006), YELLOW, tr(.186 * s, -.712, .045), INKED, True)
    # Toe light.
    f(k.block(.180, .040, .030, .006), DARK, tr(0, -.655, .262) @ rot(x=-38), PLAIN, True)
    f.lit(k.block(.140, .018, .014, .003), "team", tr(0, -.648, .275) @ rot(x=-38))


def build(b: vm.Build):
    hips, body = b.bone("hips"), b.bone("torso")
    pelvis(b)
    torso(b, hips, body)
    head(b)
    for name, s in (("arm_l", 1.0), ("arm_r", -1.0)):
        arm(b, name, s)
    for name, s in (("leg_l", 1.0), ("leg_r", -1.0)):
        leg(b, name, s)
    flap(b)
    lantern(b)
    tow(b)
