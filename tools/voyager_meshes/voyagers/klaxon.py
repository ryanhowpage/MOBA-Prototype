"""Klaxon, Engage (Kestrel industry): a hulking refinery alarm robot.

Made by Opus 5.6 (Dec 2026): a faceted graphite chest built round a barred
alarm speaker; a squat armored head with a stern strobe slit under a caged,
ribbed beacon whose two white reflectors sweep round; two amber air horns as
high as the beacon, with finned drivers fed from compressed-air tanks on its
back; pistoned arms with hazard-striped shoulder blocks and slab fists; and
wide steel-toed feet. What it kept from the refinery fire: soot up to the
elbows and knees, the lit EXIT board on its back, a hand-cranked siren and a
fire pull box on its forearms, the plant's windsock, and on its hip the muster
tags of the workers it led out.
"""

import math

import bmesh
import vm
from vm import Vector, lerp, rot, smoothstep, tr
from voyagers import o6kit as k

INKED = "rgb:FFFFFF+ink"
PLAIN = "rgb:FFFFFF"
METAL = "rgb:FFFFFF+metal"
HULL = "hull+ink"
AMBER = "paint2+ink"
HORN = "var:_horn_mat"
BEACON = "var:_beacon_mat"
STROBE = "var:_strobe_mat"

DARK = "2E3036"
BLACK = "1B1C20"
IRON = "5F646E"
STEEL = "A4A9B2"
YELLOW = "DCA032"
RED = "A9342A"
CREAM = "E8E0CC"
BRASS = "C2934A"
ORANGE = "D9662C"


def tone(h):
    c = tuple(k.srgb(h))
    return lambda co: c


def soot(low, high, axis=1, dark=.42, base="FFFFFF"):
    """Paint burnt dark below `low`, clean above `high`, with a ragged edge."""
    c = k.srgb(base)

    def fn(co):
        rag = .035 * math.sin(co.x * 41 + co.z * 23) + .02 * math.sin(co.z * 67 - co.x * 31)
        return tuple(c * lerp(dark, 1.0, smoothstep(low, high, co[axis] + rag)))
    return fn


class Pen:
    """Adds painted pieces to one bone, in the space of one node."""

    def __init__(self, b, at, bone=None):
        self.b, self.at = b, at
        self.bone = b.bone(at) if bone is None else bone

    def __call__(self, bm, color, local=None, role=PLAIN, flat=False, ao=True):
        color = tone(color) if isinstance(color, str) else color
        self.b.add(bm, role, self.bone, at=self.at, local=local, ao=ao, flat=flat, color=color)

    def own(self, bm, role, local=None, flat=True, color=None):
        """A piece in one of the model's own paints."""
        self.b.add(bm, role, self.bone, at=self.at, local=local, flat=flat, color=color)

    def lit(self, bm, role, local=None, flat=True):
        self.b.add(bm, role, self.bone, at=self.at, local=local, ao=False, flat=flat)

    def bolts(self, spots, r=.012, color=STEEL, local=None):
        self(vm.merge(*[vm.moved(vm.ellipsoid(r, r, r, 5, 3), tr(*p)) for p in spots]), color, local, METAL)


def mirrored(pts):
    return [(s * x, y, z) for x, y, z in pts for s in (-1, 1)]


def across(r, h, segs=14, bevel=.006):
    """A round pin along X, centered."""
    return vm.moved(vm.cylinder(r, r, h, segs, bevel), rot(z=90) @ tr(0, -h * .5, 0))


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


# ---------------------------------------------------------------- torso

CHEST = mirrored([
    (.270, .300, .315), (.290, .670, .315), (.290, .220, .235), (.300, .770, .205),
    (.440, .350, .180), (.470, .660, .180), (.440, .350, -.200), (.470, .660, -.200),
    (.330, .215, -.200), (.340, .775, -.200), (.280, .330, -.270), (.290, .680, -.270)])


def chest(b, hips, torso):
    p = Pen(b, "torso")
    waist = vm.split(torso, hips, .12, .20)
    # A rubber bellows waist, with the team band clamped round its top.
    rings = []
    for i in range(6):
        y = -.02 + i * .040
        rings += [(y, .270, .190, 3.2), (y + .020, .305, .222, 3.2)]
    b.add(vm.loft(rings, 24, cap0=None, cap1=None), INKED, waist, at="torso", color=tone(BLACK))
    b.add(vm.band(.135, .222, .372, .268, 4.0, .05, 28), INKED, torso, at="torso", color=tone(DARK), flat=True)
    p.lit(vm.band(.158, .200, .382, .278, 4.0, .02, 28), "team")
    p(k.block(.110, .080, .030, .008), YELLOW, tr(0, .178, .272), INKED, True)
    p(k.block(.050, .036, .014, .004), STEEL, tr(0, .178, .290), METAL, True)
    p.own(k.shard(CHEST, .016), HULL)

    # The alarm speaker: glowing panel, five hooded louvers, a bolted bezel.
    f = tr(0, .485, .315)
    p(vm.slab(k.chamfered(.510, .350, .060), .044, .010, 1), DARK, f @ tr(0, 0, .006), INKED, True)
    p.lit(vm.slab(k.chamfered(.400, .236, .024), .010, .002, 1), HORN, f @ tr(0, 0, .028))
    p(vm.merge(*[vm.moved(k.block(.404, .034, .016, .004), tr(0, -.096 + i * .048, .044) @ rot(x=-38)) for i in range(5)]), IRON, f, PLAIN, True)
    p(vm.merge(*[vm.moved(k.block(.020, .240, .018, .004), tr(x, 0, .050)) for x in (-.110, .110)]), BLACK, f, PLAIN, True)
    for y, s in ((.147, 1), (-.147, -1)):
        o = [(-.205, -.024), (.205, -.024), (.182, .024), (-.182, .024)]
        o = o if s > 0 else [(x, -v) for x, v in reversed(o)]
        p.own(vm.slab(o, .020, .004, 1), "paint2", f @ tr(0, y, .032))
        p(hazard(o, .072, .8 * s, .003), BLACK, f @ tr(0, y, .0415), PLAIN, True)
    p.bolts([(x, y, .034) for x in (-.230, .230) for y in (-.095, 0, .095)], .012, STEEL, f)

    for s in (-1, 1):
        # Team lights on the slanted front corners, over cooling slots.
        g = tr(.372 * s, .505, .250) @ rot(y=36 * s)
        p(k.block(.092, .270, .020, .006), DARK, g, PLAIN, True)
        p.lit(k.block(.036, .225, .014, .004), "team", g @ tr(0, 0, .012))
        # Side: an access hatch with a handle.
        h = tr(.456 * s, .470, -.010) @ rot(y=90 * s) @ rot(x=-5)
        p(vm.slab(k.chamfered(.270, .200, .034), .022, .006, 1), DARK, h, PLAIN, True)
        p.bolts([(x, y, .012) for x in (-.110, .110) for y in (-.072, .072)], .010, STEEL, h)
        p(k.sweep([(-.05, 0, .008), (-.045, 0, .032), (.045, 0, .032), (.05, 0, .008)], (0, 1, 0), [(-.010, -.007), (.010, -.007), (.010, .007), (-.010, .007)]), YELLOW, h, PLAIN, True)
        # The shoulder yoke that carries the horn and the arm.
        p.own(k.shard([(x * s, y, z) for x, y, z in (
            (.235, .700, .165), (.235, .700, -.205), (.470, .640, .165), (.470, .640, -.205),
            (.255, .815, .130), (.255, .815, -.170), (.440, .835, .115), (.440, .835, -.155))], .012), HULL)
        p(across(.092, .080, 14, 0), IRON, tr(.455 * s, .790, 0), PLAIN)
    # Collar.
    p(vm.lathe([(.225, .725), (.238, .750), (.226, .780), (.180, .784)], 24), DARK, tr(0, 0, .015), INKED)
    p.bolts([(.212 * math.sin(a), .782, .015 + .212 * math.cos(a)) for a in (-.5, 0, .5)], .011, YELLOW)


MAN = [  # The running figure: head apart, limbs as (x0, y0, x1, y1, width)
    (.004, .012, -.010, -.020, .026), (.002, .016, .026, .002, .012), (.026, .002, .040, .012, .011),
    (-.002, .016, -.026, .010, .012), (-.026, .010, -.034, -.008, .011), (-.008, -.020, .016, -.034, .014),
    (.016, -.034, .012, -.060, .013), (-.012, -.020, -.022, -.044, .014), (-.022, -.044, -.046, -.046, .013)]


def exit_board(p, f):
    """The refinery's exit board: a door, a running figure, and the way out."""
    p(k.block(.500, .190, .050, .010), DARK, f, INKED, True)
    p.lit(k.block(.452, .012, .014, .003), "team", f @ tr(0, .078, .022))
    p.lit(k.block(.452, .012, .014, .003), "team", f @ tr(0, -.078, .022))
    p(k.block(.452, .126, .012, .003), CREAM, f @ tr(0, 0, .025), PLAIN, True, False)
    m = f @ tr(-.035, .006, .031)
    marks = [prism(k.ring_pts(.0125, .0125, 10), .004)]
    marks = [vm.moved(marks[0], tr(.016, .034, 0))]
    for x0, y0, x1, y1, w in MAN:
        n = math.hypot(x1 - x0, y1 - y0) + w * .6
        a = math.degrees(math.atan2(y1 - y0, x1 - x0))
        marks.append(vm.moved(k.bar(n, w, .008), tr((x0 + x1) / 2, (y0 + y1) / 2, 0) @ rot(z=a)))
    # Door frame ahead of the figure, and an arrow pointing out.
    marks += [vm.moved(k.bar(w, h, .008), tr(x, y, 0)) for x, y, w, h in ((.066, .044, .054, .010), (.043, .034, .010, .030), (.090, -.008, .010, .106))]
    marks.append(vm.moved(prism([(-.030, -.013), (.004, -.013), (.004, -.034), (.042, 0), (.004, .034), (.004, .013), (-.030, .013)][::1], .004), tr(.190, -.006, 0)))
    marks += [vm.moved(k.bar(.012, .090, .008), tr(-.160 + d, -.006, 0) @ rot(z=-34)) for d in (-.030, .0, .030)]
    p(vm.merge(*marks), "274A3C", m, PLAIN, True, False)


def back(b):
    p = Pen(b, "torso")
    exit_board(p, tr(0, .665, -.292) @ rot(y=180) @ rot(x=-4))
    # Two compressed-air tanks lying across the back, in clamps.
    for y in (.475, .315):
        t = tr(-.275, y, -.345) @ rot(z=-90)
        p(vm.lathe([(.030, -.012), (.064, .004), (.080, .040), (.080, .240), (.080, .275), (.080, .310), (.080, .510), (.064, .546), (.030, .562)], 16), STEEL, t, "rgb:FFFFFF+metal+ink")
        p.own(vm.lathe([(.082, .245), (.084, .250), (.084, .300), (.082, .305)], 16), "paint2", t, False)
        for x in (.105, .405):
            p(vm.lathe([(.081, x), (.091, x + .004), (.091, x + .036), (.081, x + .040)], 16), BLACK, t, PLAIN, True)
        p(vm.cylinder(.020, .016, .040, 8), BRASS, t @ tr(0, .556, 0), METAL)
        p(vm.cylinder(.020, .016, .040, 8), BRASS, t @ rot(x=180) @ tr(0, .006, 0), METAL)
    for x in (-.148, .148):
        p(k.block(.060, .400, .060, .008), DARK, tr(x, .395, -.280), PLAIN, True)
    # Pressure gauge between them.
    g = tr(0, .395, -.420) @ rot(x=-90)
    p(vm.cylinder(.044, .044, .026, 16, .005), BRASS, g, METAL)
    p(vm.cylinder(.035, .035, .006, 16), CREAM, g @ tr(0, .024, 0), PLAIN, False, False)
    p(k.bar(.006, .004, .034), RED, g @ rot(y=35) @ tr(0, .032, .008), PLAIN, True)
    # Air hoses from the tanks to the horn drivers.
    for s in (-1, 1):
        p(vm.tube([(.300 * s, .475, -.345), (.375 * s, .500, -.350), (.430 * s, .600, -.330), (.435 * s, .740, -.300), (.405 * s, .880, -.255), (.385 * s, .965, -.225)], .019, 7), BLACK, None, PLAIN)
        p(vm.tube([(.295 * s, .315, -.345), (.340 * s, .325, -.330), (.355 * s, .345, -.270), (.350 * s, .350, -.200)], .017, 6), RED, None, PLAIN)
        p(vm.lathe([(.024, 0), (.028, .010), (.028, .030), (.024, .040)], 8), BRASS, tr(.432 * s, .640, -.324) @ rot(x=16), METAL)


# ---------------------------------------------------------------- horns

def horn(b, i, s):
    p = Pen(b, "_horns[%d]" % i)
    # A yoke bracket on the shoulder, with a pivot bolt each side.
    p(k.block(.150, .030, .130, .006), IRON, tr(.015 * s, .092, .010), PLAIN, True)
    for x in (-.070, .070):
        p(vm.slab([(-.050, .0), (.050, .0), (.024, .170), (-.024, .170)], .016, .004, 1), IRON, tr(.015 * s + x, .092, .0) @ rot(y=90), PLAIN, True)
        p(across(.018, .026, 6, 0), STEEL, tr(.015 * s + x, .235, 0), METAL)
    m = tr(.015 * s, .245, 0) @ rot(x=90)
    # Bell: amber outside, dark inside, a rolled steel lip.
    p.own(vm.outward(vm.lathe([(.050, -.040), (.058, .040), (.074, .095), (.102, .150), (.144, .200), (.184, .230), (.186, .242), (.160, .240), (.040, .100)], 24)), AMBER, m, False)
    p(vm.lathe([(.164, .243), (.128, .200), (.086, .150), (.058, .120)], 24, cap0=False), BLACK, m, PLAIN)
    p(vm.torus(.163, .007, 24, 4), STEEL, m @ tr(0, .243, 0), METAL)
    for y, r in ((.030, .058), (.090, .074)):
        p(vm.torus(r, .010, 12, 4), BLACK, m @ tr(0, y, 0), PLAIN)
    # Glowing throat ring round a steel center cone.
    p.lit(vm.torus(.124, .016, 24, 5), HORN, m @ tr(0, .205, 0), False)
    p(vm.lathe([(.066, .110), (.062, .150), (.040, .195), (.020, .215)], 16), STEEL, m, METAL)
    p.lit(vm.ellipsoid(.022, .016, .022, 10, 6), HORN, m @ tr(0, .216, 0), False)
    # Three struts hold the cone in the bell.
    p(vm.merge(*[vm.tube([(.045 * math.cos(a), .170, .045 * math.sin(a)), (.146 * math.cos(a), .222, .146 * math.sin(a))], .007, 5) for a in (.52, 2.62, 4.71)]), IRON, m, PLAIN)
    # Finned driver behind.
    p(vm.lathe([(.060, .0), (.078, -.030), (.078, -.046), (.090, -.050), (.090, -.064), (.078, -.068), (.078, -.086), (.090, -.090), (.090, -.104),
                (.078, -.108), (.074, -.146), (.040, -.150)], 14), DARK, m, INKED)
    p(vm.cylinder(.026, .026, .060, 10, .004), BRASS, m @ tr(0, -.200, 0), METAL)


# ---------------------------------------------------------------- head

def curved(r, half, y0, y1, thick, cols=6):
    """A panel wrapped round the Y axis, centered on +Z."""
    g = [[(r * math.sin(a), y, r * math.cos(a)) for y in (y0, y1)] for a in [math.radians(lerp(-half, half, i / (cols - 1))) for i in range(cols)]]
    a, c = k.shell(g, thick)
    return vm.merge(a, c)


def head(b):
    p = Pen(b, "head")
    p.own(k.shard(mirrored([
        (.150, -.105, .120), (.120, -.105, -.130), (.190, -.060, .165), (.205, -.050, -.120),
        (.195, -.012, .160), (.205, -.012, -.140), (.110, -.080, .195), (.110, -.020, .200)]), .008), HULL)
    p(k.shard(mirrored([(.180, -.030, .150), (.180, .050, .150), (.190, -.030, -.130), (.190, .050, -.130), (.090, -.030, .178), (.090, .050, .178)]), .006), BLACK, None, PLAIN, True)
    # A heavy amber brow, low in the middle, over the strobe slit.
    p.own(k.shard(mirrored([
        (.215, .048, .160), (.218, .040, -.140), (.205, .108, .110), (.200, .108, -.130),
        (.100, .036, .222), (.0, .024, .232), (.100, .102, .150), (.0, .102, .160)]), .008), AMBER)
    line = [(-.156, .022, .013), (-.085, .014, .018), (0, .002, .021), (.085, .014, .018), (.156, .022, .013)]
    p.lit(k.sweep([(x, y, .188 + .014 * (1 - abs(x) / .156)) for x, y, _ in line], (0, 1, 0), [[(-h, -.008), (h, -.008), (h, .008), (-h, .008)] for _, _, h in line]), STROBE)
    # Jaw: a small voice grille between two bolts.
    p(vm.merge(*[vm.moved(k.block(.016, .046, .014, .003), tr(x * .030, -.054, .201)) for x in (-2, -1, 0, 1, 2)]), STEEL, None, PLAIN, True)
    p.bolts([(-.098, -.052, .196), (.098, -.052, .196)], .011)
    # Ear cans.
    for s in (-1, 1):
        e = tr(.196 * s, .005, -.005) @ rot(z=-90 * s)
        p(vm.lathe([(.062, .0), (.062, .026), (.050, .036), (.030, .036)], 14), DARK, e, INKED)
        p.lit(vm.cylinder(.026, .026, .008, 12), "team", e @ tr(0, .034, 0), False)
    # Neck.
    p(vm.cylinder(.130, .130, .080, 18), BLACK, tr(0, -.160, -.005), PLAIN)
    # Beacon: a bolted base, six cage bars, a hoop and a cap that stay still.
    p(vm.lathe([(.205, .100), (.205, .122), (.186, .138), (.160, .142)], 24), DARK, None, INKED)
    p.bolts([(.186 * math.cos(a), .136, .186 * math.sin(a)) for a in [math.pi * i / 6 for i in range(12)]], .009)
    bars = []
    for i in range(6):
        a = math.pi * (i + .5) / 3
        bars.append(vm.tube([(r * math.cos(a), y, r * math.sin(a)) for r, y in ((.186, .135), (.190, .230), (.176, .300), (.120, .352), (.040, .372))], .0095, 5))
    p(vm.merge(*bars), IRON, None, INKED)
    p(vm.torus(.190, .009, 24, 5), IRON, tr(0, .235, 0), INKED)
    p.own(vm.lathe([(.062, .358), (.066, .372), (.050, .390), (.020, .398)], 14), AMBER, None, False)

    q = Pen(b, "_beacon")
    lens = [(.120, -.062)]
    for i in range(5):
        y = -.055 + i * .030
        lens += [(.146, y), (.156, y + .010), (.156, y + .018), (.146, y + .028)]
    lens += [(.138, .110), (.110, .138), (.060, .155), (.012, .160)]
    q.lit(vm.lathe(lens, 18), BEACON, None, False)
    for a in (0, 180):
        q.lit(curved(.163, 30, -.044, .084, .012), STROBE, rot(y=a), False)
        for d in (-33, 33):
            q(k.block(.014, .150, .022, .003), DARK, rot(y=a + d) @ tr(0, .020, .156), PLAIN, True)


# ---------------------------------------------------------------- arms

def arm(b, name, hand, s):
    upper, fore = b.arm(name, -.310)
    u, f = Pen(b, name, upper), Pen(b, name, fore)
    # Shoulder block: hull core, striped amber plate, team light on top.
    u.own(k.shard([(x * s, y, z) for x, y, z in (
        (-.120, -.120, .140), (-.120, -.120, -.140), (-.130, .090, .150), (-.130, .090, -.150), (-.060, .140, .110), (-.060, .140, -.110),
        (.110, .130, .120), (.110, .130, -.120), (.185, .060, .160), (.185, .060, -.160), (.175, -.120, .150), (.175, -.120, -.150))], .012), HULL)
    o = [(-.150, -.105), (.150, -.105), (.160, .040), (.115, .085), (-.115, .085), (-.160, .040)]
    m = tr(.190 * s, -.022, 0) @ rot(y=90 * s) @ rot(x=-3)
    u.own(vm.slab(o, .034, .008, 1), AMBER, m)
    inner = [(x * .90, y * .88 - .001) for x, y in o]
    u(hazard(inner, .098, .75 * s, .004), BLACK, m @ tr(0, 0, .015), PLAIN, True)
    u.bolts([(x, y, .020) for x in (-.128, .128) for y in (-.082, .040)], .013, STEEL, m)
    t = tr(.026 * s, .138, 0)
    u.own(k.block(.170, .026, .250, .007), AMBER, t)
    u(k.block(.076, .010, .196, .003), DARK, t @ tr(0, .016, 0), PLAIN, True)
    u.lit(k.block(.046, .012, .165, .004), "team", t @ tr(0, .021, 0))
    # Upper arm: an iron column between two pistons.
    u(vm.loft([(-.100, .088, .092, 3.4), (-.200, .080, .084, 3.4), (-.290, .076, .080, 3.4)], 14, cap0=0, cap1=0), IRON, None, INKED)
    for z in (-.100, .100):
        u(vm.cylinder(.026, .026, .110, 8), DARK, tr(.030 * s, -.220, z), PLAIN)
        u(vm.cylinder(.014, .014, .100, 8), STEEL, tr(.030 * s, -.310, z * .95), METAL)
    # Elbow: a wide pin with amber caps.
    u(across(.088, .176, 12, .010), DARK, tr(0, -.310, 0), INKED)
    for x in (-1, 1):
        u.own(vm.lathe([(.056, 0), (.056, .010), (.046, .018)], 12, cap0=False), "paint2", tr(.086 * x, -.310, 0) @ rot(z=-90 * x), False)
        u(vm.cylinder(.020, .020, .012, 6), STEEL, tr(.102 * x, -.310, 0) @ rot(z=-90 * x), METAL)
    # Forearm: a gauntlet that widens to the wrist, burnt from the hand up.
    f.own(k.shard([(x, y, z) for x, y, z in [(a * .080, -.335, c * .085) for a in (-1, 1) for c in (-1, 1)] +
                   [(a * w, -.400, c * d) for a in (-1, 1) for c in (-1, 1) for w, d in ((.115, .080), (.080, .120))] +
                   [(a * w, -.585, c * d) for a in (-1, 1) for c in (-1, 1) for w, d in ((.145, .105), (.105, .150))]], .010), HULL, None, True, soot(-.62, -.42))
    f(vm.loft([(-.320, .070, .074, 3), (-.350, .078, .080, 3)], 12, cap0=0, cap1=0), DARK, None, PLAIN)
    # Glowing wrist band in an iron cuff.
    cuff = k.chamfered(.314, .324, .050)
    f(vm.moved(vm.slab(cuff, .056, .008, 1), rot(x=90)), DARK, tr(0, -.606, 0), INKED, True)
    f.lit(vm.moved(vm.slab([(x * 1.03, y * 1.03) for x, y in cuff], .018, .004, 1), rot(x=90)), HORN, tr(0, -.606, 0))
    fist(f, s)
    if s > 0:
        siren(b, f)
    else:
        pull_box(f)


def fist(f, s):
    """A shut robot fist: slab palm, three square fingers, a thumb."""
    burnt = soot(-.95, -.70, dark=.6, base=IRON)
    f(vm.cylinder(.085, .085, .050, 14), BLACK, tr(0, -.672, 0), PLAIN)
    f(k.shard([(x * s, y, z) for x, y, z in (
        (-.060, -.650, .110), (-.060, -.650, -.110), (.110, -.650, .115), (.110, -.650, -.115), (.140, -.700, .130), (.140, -.700, -.130),
        (.138, -.800, .128), (.138, -.800, -.128), (-.060, -.800, .125), (-.060, -.800, -.125))], .010), burnt, None, INKED, True)
    for i, z in enumerate((.088, .0, -.088)):
        w = .080
        f(k.block(.160, .078, w, .010), burnt, tr(.056 * s, -.822, z), INKED, True)          # first joint, across the bottom
        f(k.block(.074, .126, w, .010), burnt, tr(-.070 * s, -.776, z), INKED, True)         # second joint, up the palm side
        f(k.block(.040, .036, w * .8, .006), DARK, tr(-.058 * s, -.700, z), PLAIN, True)     # finger tip in the palm
        f(k.block(.060, .060, w * .82, .012), STEEL, tr(.118 * s, -.832, z) @ rot(z=45), "rgb:FFFFFF+metal+ink", True)  # knuckle
    f(k.bevel(k.sweep([(.060 * s, -.690, .130), (.030 * s, -.740, .158), (-.050 * s, -.768, .160)], (0, .5, 1), k.chamfered(.060, .056, .012)), .004), burnt, None, INKED, True)
    # Hand guard.
    f.own(vm.slab(k.chamfered(.200, .095, .024), .026, .006, 1), "paint2", tr(.146 * s, -.728, 0) @ rot(y=90 * s))
    f.bolts([(z, 0, .015) for z in (-.072, .072)], .012, STEEL, tr(.146 * s, -.728, 0) @ rot(y=90 * s))


def siren(b, f):
    """The hand-cranked siren on its left forearm."""
    m = tr(.128, -.460, 0) @ rot(z=-90) @ rot(z=5)
    f(vm.lathe([(.088, -.030), (.088, .018), (.080, .028), (.030, .032)], 18), RED, m, INKED)
    f(vm.merge(*[vm.moved(k.bar(.012, .034, .024), rot(y=a) @ tr(0, -.004, .084)) for a in range(0, 360, 36)]), BLACK, m, PLAIN, True)
    c = Pen(b, "_crank")
    c(across(.024, .060, 10, .004), STEEL, tr(-.006, 0, 0), METAL)
    c(k.block(.014, .122, .026, .004), STEEL, tr(.024, .048, 0), METAL, True)
    c(across(.017, .062, 8, .005), CREAM, tr(.058, .098, 0), INKED)


def pull_box(f):
    """The fire pull box on its right forearm."""
    m = tr(-.128, -.462, 0) @ rot(y=-90) @ rot(x=-5)
    f(k.block(.130, .150, .054, .008), RED, m @ tr(0, 0, .010), INKED, True)
    f(k.block(.098, .116, .010, .003), BLACK, m @ tr(0, 0, .036), PLAIN, True)
    f(k.block(.026, .070, .018, .004), CREAM, m @ tr(0, .012, .044), PLAIN, True)
    f(k.block(.084, .030, .030, .006), CREAM, m @ tr(0, -.030, .050), PLAIN, True)


# ---------------------------------------------------------------- hips, legs

def pelvis(b):
    p = Pen(b, "hips")
    p(k.shard(mirrored([(.300, .060, .150), (.300, .060, -.170), (.200, .070, .230), (.200, .070, -.220), (.270, -.050, .130), (.270, -.050, -.150),
                        (.080, -.140, .150), (.080, -.140, -.150), (.090, -.040, .240), (.090, -.040, -.230)]), .012), DARK, None, INKED, True)
    p.own(vm.slab([(-.090, .070), (-.070, -.080), (0, -.125), (.070, -.080), (.090, .070)], .030, .008, 1), HULL, tr(0, -.010, .238) @ rot(x=6))
    p.bolts([(-.055, .035, .262), (.055, .035, .262)], .012)
    p.own(k.block(.240, .110, .030, .008), HULL, tr(0, .000, -.236))
    p.lit(k.block(.170, .022, .012, .003), "team", tr(0, .012, -.254))
    # Hip skirts over the legs.
    for s in (-1, 1):
        p.own(k.shard([(x * s, y, z) for x, y, z in (
            (.320, .080, .110), (.320, .080, -.130), (.345, -.020, .130), (.345, -.020, -.150), (.372, -.160, .080), (.372, -.160, -.100),
            (.290, .080, .110), (.290, .080, -.130), (.320, -.020, .130), (.320, -.020, -.150), (.352, -.160, .080), (.352, -.160, -.100))], .006), AMBER)
    # Muster tags: a split ring and four brass tags fanned under it.
    t = Pen(b, "_tags")
    t(k.block(.040, .034, .030, .005), IRON, tr(0, .012, -.006), PLAIN, True)
    t(vm.moved(vm.torus(.026, .006, 14, 5), rot(x=90)), STEEL, tr(0, -.026, .004), METAL)
    for i, (a, c) in enumerate(((-26, BRASS), (-9, CREAM), (8, BRASS), (25, ORANGE))):
        m = tr(0, -.040, .006 + .008 * (i % 2)) @ rot(z=a) @ tr(0, -.062, 0)
        t(vm.slab([(-.024, -.045), (.024, -.045), (.024, .028), (.010, .045), (-.010, .045), (-.024, .028)], .007, .002, 1), c, m, PLAIN, True)
        t(vm.merge(*[vm.moved(k.bar(.030, .005, .009), tr(0, y, 0)) for y in (-.006, -.020)]), BLACK, m, PLAIN, True)


def leg(b, name, s):
    thigh, shin = b.leg(name, -.350, -.700)
    u, f = Pen(b, name, thigh), Pen(b, name, shin)
    u(across(.105, .200, 12, 0), IRON, tr(0, -.030, 0), PLAIN)
    u.own(k.shard([(x, y, z) for x, y, z in
                   [(a * w, .0, c * d) for a in (-1, 1) for c in (-1, 1) for w, d in ((.115, .075), (.075, .125))] +
                   [(a * w, -.290, c * d) for a in (-1, 1) for c in (-1, 1) for w, d in ((.112, .070), (.072, .115))]], .010), HULL)
    # Knee pin with an amber cap plate.
    f(across(.092, .216, 12, .010), DARK, tr(0, -.350, .005), INKED)
    f.own(k.shard(k.slate([(-.080, -.040), (-.050, -.085), (.050, -.085), (.080, -.040), (.070, .060), (-.070, .060)], .040, .0, shrink=.70), .005), AMBER, tr(0, -.350, .092))
    for x in (-1, 1):
        f(vm.lathe([(.042, 0), (.036, .012)], 10, cap0=False), STEEL, tr(.106 * x, -.350, .005) @ rot(z=-90 * x), METAL)
    # Shin: flares to the ankle, scorched from the floor up.
    burn = soot(-.70, -.46)
    f.own(k.shard([(x, y, z) for x, y, z in
                   [(a * w, -.400, c * d) for a in (-1, 1) for c in (-1, 1) for w, d in ((.115, .070), (.075, .115))] +
                   [(a * w, -.620, c * d) for a in (-1, 1) for c in (-1, 1) for w, d in ((.158, .100), (.105, .155))] +
                   [(a * w, -.680, c * d) for a in (-1, 1) for c in (-1, 1) for w, d in ((.140, .090), (.095, .140))]], .010), HULL, None, True, burn)
    o = [(-.098, -.110), (.098, -.110), (.080, .070), (.045, .100), (-.045, .100), (-.080, .070)]
    g = tr(0, -.535, .146) @ rot(x=-10)
    f.own(vm.slab(o, .030, .007, 1), AMBER, g, True, soot(-.13, .02, dark=.55))
    f(hazard([(-.088, -.100), (.088, -.100), (.081, -.022), (-.081, -.022)], .066, .8 * s, .004), BLACK, g @ tr(0, 0, .014), PLAIN, True)
    f.bolts([(-.048, .070, .016), (.048, .070, .016)], .011, STEEL, g)
    # Calf piston.
    f(vm.cylinder(.030, .030, .130, 8), DARK, tr(0, -.620, -.150), PLAIN)
    f(vm.cylinder(.016, .016, .130, 8), STEEL, tr(0, -.500, -.146) @ rot(x=6), METAL)
    # Foot, on its own ankle joint: a wedge with a steel toe, a glowing line and a rubber sole.
    f, g = Pen(b, "_foot_l" if s > 0 else "_foot_r"), tr(0, .700, 0)
    f(k.shard([(x, y, z) for x, y, z in
               [(a * .165, -.745, z) for a in (-1, 1) for z in (-.170, .215)] + [(a * .120, -.745, .310) for a in (-1, 1)] +
               [(a * .150, -.680, z) for a in (-1, 1) for z in (-.150, .100)] + [(a * .110, -.640, z) for a in (-1, 1) for z in (-.110, .080)] +
               [(a * .110, -.710, .290) for a in (-1, 1)]], .010), soot(-.78, -.62, dark=.7, base="4A4E57"), g, INKED, True)
    f(k.shard([(a * x, y, z) for a in (-1, 1) for x, y, z in ((.170, -.752, .180), (.170, -.752, .235), (.122, -.752, .326), (.158, -.690, .170), (.112, -.694, .296), (.150, -.690, .215))], .008),
      STEEL, g, "rgb:FFFFFF+metal+ink", True)
    f.lit(k.sweep([(-.152, -.722, .262), (-.114, -.722, .322), (.114, -.722, .322), (.152, -.722, .262)], (0, 1, 0), [(-.011, -.008), (.011, -.008), (.011, .010), (-.011, .010)]), HORN, g)
    f(vm.moved(vm.slab([(-.170, -.170), (.170, -.170), (.178, .235), (.128, .330), (-.128, .330), (-.178, .235)], .036, .006, 1), rot(x=90)), BLACK, g @ tr(0, -.762, 0), PLAIN, True)
    f(vm.merge(*[vm.moved(k.bar(.352, .020, .030), tr(0, -.764, z)) for z in (-.130, -.060, .010, .080, .150)]), DARK, g, PLAIN, True)


# ---------------------------------------------------------------- mast

def mast(b):
    p = Pen(b, "_mast")
    p(vm.lathe([(.040, -.080), (.040, .000), (.030, .014), (.018, .020)], 10), DARK, None, INKED)
    for i in range(3):
        p(vm.torus(.020, .007, 8, 3), STEEL, tr(0, .030 + i * .017, 0), METAL)
    p(vm.tube([(0, .02, 0), (0, .16, -.018), (0, .30, -.038), (0, .395, -.052)], .010, 6, [.013, .011, .009, .008]), IRON, None, INKED)
    p.lit(vm.ellipsoid(.034, .034, .034, 12, 8), BEACON, tr(0, .415, -.055), False)
    # Windsock: striped cloth on a wire hoop, trailing behind.
    q = Pen(b, "_sock")
    q(vm.moved(vm.torus(.043, .005, 14, 4), rot(x=90)), STEEL, tr(0, -.020, -.030), METAL)
    q(vm.tube([(0, .0, .0), (0, .010, -.012), (0, .021, -.030)], .005, 5), STEEL, None, METAL)
    rows = [(-.030, .043, 0), (-.075, .041, .002), (-.076, .041, .002), (-.120, .037, -.004), (-.121, .037, -.004), (-.165, .032, -.016), (-.166, .032, -.016), (-.205, .026, -.036)]
    for i in range(4):
        z0, r0, y0 = rows[i * 2]
        z1, r1, y1 = rows[i * 2 + 1]
        bm = vm.loft([(-z0, r0, r0, 2, 0, y0 - .020), (-(z0 + z1) / 2, (r0 + r1) / 2 * 1.03, (r0 + r1) / 2 * 1.03, 2, 0, (y0 + y1) / 2 - .020), (-z1, r1, r1, 2, 0, y1 - .020)], 12, cap0=0, cap1=0)
        q(vm.moved(bm, rot(x=-90) @ vm.scl(1, 1, -1)), ORANGE if i % 2 == 0 else CREAM)


def build(b: vm.Build):
    hips, torso = b.bone("hips"), b.bone("torso")
    pelvis(b)
    chest(b, hips, torso)
    back(b)
    for i, s in ((0, -1.0), (1, 1.0)):
        horn(b, i, s)
    head(b)
    arm(b, "arm_l", "hand_l", 1.0)
    arm(b, "arm_r", "hand_r", -1.0)
    leg(b, "leg_l", 1.0)
    leg(b, "leg_r", -1.0)
    mast(b)
