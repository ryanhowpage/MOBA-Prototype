"""Lumen, Medical drone AI (Enchanter, Halcyon): one of thousands of copies.

Made by Opus 5.6 (Dec 2026): a floating medic no bigger than a helmet. A dark
machine core shows in the gaps between green hull plates and a pale ceramic
face. One big camera eye looks out from under a ceramic brow, through a ring
of iris blades. Two small surgical arms work in front of it: one holds a
nanite ampoule, the other an injector. Two nanite tanks ride on the back with
hoses round a thruster, and feathered vanes steer it. Each copy is stamped
"01", because every copy believes it is the original. The glowing halo is the
model's own part (it spins and grows); it runs here round a steel rail.
"""

import math

import numpy as np
import vm
from vm import Vector, lerp, rot, scl, tr
from voyagers import o6kit as k

PAINT = "rgb:FFFFFF+ink"
MATTE = "rgb:FFFFFF"
METAL = "rgb:FFFFFF+metal"
HULL = "hull+ink"
EYE = "var:_eye_mat"
R = .400
TILT = rot(x=-4.4)  # the plates sit round the eye, which looks out a little above the middle


def flat(h):
    c = tuple(k.srgb(h))
    return lambda co: c


CERAMIC, CERAMIC2, STEEL, DARK = flat("E9EFE8"), flat("BFD0C8"), flat("A9BDB6"), flat("1C2726")
IRON, AMBER, GLASS, WELL = flat("55666A"), flat("E3A34C"), flat("BFF7E2"), flat("0C1413")


def ball(theta, phi, r=R):
    """A point round the eye's axis: theta away from the eye, phi clockwise
    from the top as seen from behind (90 is +X). Returns it and its normal."""
    a, f = math.radians(theta), math.radians(phi)
    n = TILT.to_3x3() @ Vector((math.sin(a) * math.sin(f), math.sin(a) * math.cos(f), math.cos(a)))
    return n * r, n


def on(theta, phi, lift=0.0):
    p, n = ball(theta, phi, R + lift)
    return k.place(p, n)


def aim(p, q):
    """A transform with +Y running from p to q."""
    p, q = Vector(p), Vector(q)
    return tr(*p) @ (q - p).to_track_quat('Y', 'Z').to_matrix().to_4x4()


def plate(t0, t1, f0, f1, lift=0.0, thick=.034, soft=.16, nu=11, nv=7):
    """A hull plate between two thetas and two phis, corners rounded."""
    g = []
    for i in range(nu):
        u = 2 * i / (nu - 1) - 1
        col = []
        for j in range(nv):
            v = 2 * j / (nv - 1) - 1
            # Pull the corners in; the edges roll down toward the core.
            x = u * (1 - soft * .55 * abs(v) ** 5)
            y = v * (1 - soft * .55 * abs(u) ** 5)
            e = max(abs(u), abs(v))
            drop = .010 if e > .99 else 0.0
            col.append(ball(lerp(t0, t1, .5 + .5 * y), lerp(f0, f1, .5 + .5 * x), R + lift - drop)[0])
        g.append(col)
    # Rows near the rim go close to it, so the roll reads as a bevel.
    return k.shell(g, thick)[0]


def bolt(b, bone, m, r=.011, color=IRON):
    b.add(vm.cylinder(r, r * .8, r * .8, 6), METAL, bone, at="_drone", local=m @ rot(x=90), color=color, flat=True)


def cross(size, w, depth):
    a, c = size, w
    return k.plate([(-c, -a), (c, -a), (c, -c), (a, -c), (a, c), (c, c), (c, a), (-c, a), (-c, c), (-a, c), (-a, -c), (-c, -c)], depth, .004)


# ------------------------------------------------------------------ hull

def hull(b, d):
    b.add(vm.ellipsoid(.368, .368, .368, 28, 18), PAINT, d, at="_drone", color=DARK)
    # Ceramic face plates round the eye, green ones on the chin and behind.
    for s in (-1, 1):
        b.add(plate(37, 79, 57 * s, 131 * s), PAINT, d, at="_drone", color=CERAMIC)
        b.add(plate(97, 146, 5 * s, 84 * s, nu=13), HULL, d, at="_drone")
        b.add(plate(97, 146, 96 * s, 175 * s, nu=13), HULL, d, at="_drone")
    b.add(plate(37, 79, -52, 52, nu=13), HULL, d, at="_drone")
    b.add(plate(37, 79, 136, 224, nu=13), HULL, d, at="_drone")

    # The team light: a band over the crown, down both sides and under.
    pts = [ball(88, f, R - .004)[0] for f in range(0, 360, 9)]
    ax = TILT.to_3x3() @ Vector((0, 0, 1))
    b.add(k.sweep(pts, ax, [(.019, -.012), (.019, .010), (-.019, .010), (-.019, -.012)], True), "team", d, at="_drone", ao=False)
    for t in (83, 93):
        ring = [ball(t, f, R)[0] for f in range(0, 360, 9)]
        b.add(k.sweep(ring, ax, k.ring_pts(.009, .011, 5), True), METAL, d, at="_drone", color=STEEL)

    # Medical crosses on the shoulders, seen from the game camera.
    for s in (-1, 1):
        m = on(119, 42 * s, .000)
        b.add(vm.cylinder(.088, .080, .016, 24, .004), PAINT, d, at="_drone", local=m @ rot(x=90), color=CERAMIC)
        b.add(cross(.060, .021, .016), "tint", d, at="_drone", local=m @ tr(0, 0, .018), ao=False, flat=True)
        # Vents behind the cheeks and a service hatch below the vanes.
        for i in range(4):
            b.add(k.bar(.060 - .007 * i, .009, .012), MATTE, d, at="_drone", local=on(107 + 6.5 * i, 128 * s, .001) @ rot(z=-36 * s), color=WELL, flat=True)
        for t, f in ((101, 10), (101, 78), (142, 80), (101, 102), (101, 168), (142, 168)):
            bolt(b, d, on(t, f * s, -.004))
        for t, f in ((74, 63), (74, 125)):
            bolt(b, d, on(t, f * s, -.004), color=STEEL)
        # Sensor slits on the cheeks.
        for i in range(2):
            pts = [ball(58 + 8 * i, f * s, R + .001) for f in (76, 82, 88, 94, 100)]
            b.add(vm.ribbon([p for p, _ in pts], [n for _, n in pts], .017 - .005 * i, .010), "tint", d, at="_drone", ao=False)

    # "01" on her right cheek, below the slits.
    m = on(66, -115, .001)
    seg = lambda x, y, w, h: b.add(k.bar(w, h, .006), MATTE, d, at="_drone", local=m @ tr(x, y, 0), color=DARK, flat=True)
    for x in (-.034, -.010):
        seg(x, 0, .008, .050)
    for y in (-.022, .022):
        seg(-.022, y, .018, .008)
    seg(.020, 0, .009, .052)
    seg(.013, .020, .010, .008)
    seg(.020, -.024, .026, .007)
    # An amber hazard tick on the chin.
    for i in (-1, 0, 1):
        b.add(k.shard([(x + i * .034, y, z) for x, y in ((-.016, -.013), (.000, -.013), (.014, .013), (-.002, .013)) for z in (-.004, .004)], 0),
              MATTE, d, at="_drone", local=on(70, 180, .000), color=AMBER, flat=True)


# ------------------------------------------------------------------ eye

def eye(b, d):
    e = b.bone("_eye")
    m = tr(0, .03, .30) @ rot(x=90)
    # A turned steel bezel in a dark seat, with a knurled focus ring.
    b.add(vm.lathe([(.262, -.045), (.272, .000), (.268, .030), (.254, .046), (.246, .048)], 36, False, False), PAINT, d, at="_drone", local=m, color=DARK)
    b.add(vm.lathe([(.248, .020), (.250, .056), (.240, .076), (.222, .086), (.206, .083), (.198, .070), (.194, .030)], 36, False, False), METAL, d, at="_drone", local=m, color=STEEL)
    for i in range(30):
        b.add(k.bar(.012, .012, .024), METAL, d, at="_drone", local=m @ rot(y=12 * i) @ tr(0, .040, .250), color=IRON, flat=True)
    b.add(vm.lathe([(.196, .050), (.190, .010), (.120, -.005), (.0, -.005)], 28, False, False), MATTE, d, at="_drone", local=m, color=WELL, ao=False)
    # Team light on the bezel, low on both sides, clear of the brow.
    for s in (-1, 1):
        arc = [(.261 * math.sin(math.radians(a)) * s, .044, -.261 * math.cos(math.radians(a))) for a in range(77, 158, 8)]
        b.add(vm.tube(arc, .0105, 6), "team", d, at="_drone", local=m, ao=False)
    # Iris blades: nine overlapping leaves round the lens.
    for i in range(9):
        leaf = [(-.074, .192), (.060, .196), (.052, .142), (-.020, .130)]
        b.add(k.plate([(x, y) for x, y in reversed(leaf)], .006, 0), METAL, d, at="_drone",
              local=tr(0, .03, .346 + .004 * (i % 3)) @ rot(z=40 * i), color=IRON if i % 3 else STEEL, flat=True)
    # The lens (it swells on a shot): a lit iris, a dark pupil and its glint.
    b.add(vm.sphere_patch(1.0, 0, 360, 0, 90, 28, 6, ry=1.0), EYE, e, at="_eye", local=tr(0, -.004, 0) @ scl(.134, .050, .134), ao=False)
    b.add(vm.torus(.134, .008, 28, 6), METAL, e, at="_eye", color=DARK)
    b.add(vm.moved(vm.sphere_patch(1.0, 0, 360, 25, 90, 20, 5), scl(.062, .024, .062)), MATTE, e, at="_eye", local=tr(0, .030, 0), color=WELL, ao=False)
    for i in range(16):
        a = 22.5 * i
        b.add(k.bar(.0055, .004, .026 if i % 2 else .036), MATTE, e, at="_eye", local=rot(y=a) @ tr(0, .0345, .084) @ rot(x=17), color=flat("3E7F70"), flat=True)
    b.add(vm.ellipsoid(.017, .006, .017, 10, 6), EYE, e, at="_eye", local=tr(.024, .052, -.024), ao=False)

    # The ceramic brow: a hood over the top of the eye, with a lit slot.
    def hood(lift):
        g = []
        for i in range(21):
            u = i / 10 - 1
            a = math.radians(74 * u)
            out = max(0.0, 1 - abs(u) ** 2.6)
            col = []
            for r, z in ((.306 + .031 * out, -.056 - .024 * out), (.309 + .006 * out, .000), (.302, .052 * out), (.284, .030 + .070 * out), (.262, .046 + .078 * out), (.246, .052 + .070 * out)):
                r += lift
                col.append((r * math.sin(a), .03 + r * math.cos(a) * (1 + .05 * out), .30 + z))
            g.append(col)
        return g
    out, lining = k.shell(hood(0), .016)
    b.add(out, PAINT, d, at="_drone", color=CERAMIC)
    b.add(lining, MATTE, d, at="_drone", color=DARK)
    # A raised crest on the brow, green, with the slot in it.
    g = np.array(hood(.010))[7:14, :5]
    b.add(k.shell(g, .014)[0], MATTE, d, at="_drone", color=flat("3F7A69"))
    g = np.array(hood(.0135))[9:12, 1:4]
    b.add(k.shell(g, .008)[0], "tint", d, at="_drone", ao=False)


# ------------------------------------------------------------------ back and belly

def back(b, d):
    m = on(180, 0, -.055)
    # Thruster: a bell in a green collar, team light round it, a lit throat.
    b.add(vm.lathe([(.196, -.010), (.200, .022), (.184, .044), (.150, .050)], 28, False, False), PAINT, d, at="_drone", local=m @ rot(x=90), color=CERAMIC2)
    b.add(vm.torus(.146, .013, 32, 6), "team", d, at="_drone", local=m @ rot(x=90) @ tr(0, .050, 0), ao=False)
    b.add(vm.lathe([(.130, .030), (.120, .062), (.092, .078), (.084, .100), (.098, .138), (.090, .140), (.074, .102), (.060, .080), (.0, .078)], 24, False, False), METAL, d, at="_drone", local=m @ rot(x=90), color=IRON)
    b.add(vm.ellipsoid(.058, .012, .058, 16, 6), "tint", d, at="_drone", local=m @ rot(x=90) @ tr(0, .086, 0), ao=False)
    for i in range(6):
        b.add(k.bar(.010, .030, .040), METAL, d, at="_drone", local=m @ rot(z=60 * i + 30) @ tr(0, .100, .108), color=STEEL, flat=True)

    # Nanite tanks: glass cells in capped cages, one each side.
    for s in (-1, 1):
        t = tr(.225 * s, .035, -.365) @ rot(z=-12 * s) @ rot(x=6)
        b.add(vm.cylinder(.046, .046, .170, 14), "tint", d, at="_drone", local=t @ tr(0, -.085, 0), ao=False)
        for y, h in ((-.122, .044), (.078, .044)):
            b.add(vm.cylinder(.058, .058, h, 16, .008), PAINT, d, at="_drone", local=t @ tr(0, y, 0), color=CERAMIC)
        b.add(vm.cylinder(.026, .020, .030, 10, .004), METAL, d, at="_drone", local=t @ tr(0, .120, 0), color=IRON)
        for i in range(5):
            a = math.radians(72 * i + 36)
            b.add(k.bar(.010, .160, .010), METAL, d, at="_drone", local=t @ tr(.053 * math.sin(a), 0, .053 * math.cos(a)) @ rot(y=72 * i + 36), color=STEEL, flat=True)
        # A saddle to the hull, and a hose from the cap round to the arms.
        b.add(k.block(.060, .110, .070, .008), PAINT, d, at="_drone", local=t @ tr(-.020 * s, 0, .052), color=DARK, flat=True)
        p = [t @ Vector((0, .146, 0)), t @ Vector((.030 * s, .185, .020))] + [ball(th, f * s, R + l)[0] for th, f, l in ((112, 74, .040), (100, 84, .050))]
        b.add(vm.tube(p[:3] + [ball(101, 81 * s, R - .01)[0]], .013, 6), MATTE, d, at="_drone", color=AMBER)
        q = [t @ Vector((0, -.120, 0)), t @ Vector((.012 * s, -.165, .010)), ball(118, 122 * s, R + .040)[0], ball(98, 128 * s, R + .034)[0], ball(80, 131 * s, R + .012)[0], ball(68, 134 * s, R - .015)[0]]
        b.add(vm.tube(smooth(q), .013, 6), MATTE, d, at="_drone", color=AMBER)

    # Hover drive under the belly: a ducted fan with a lit heart.
    n = tr(0, -.345, -.02)
    b.add(vm.lathe([(.168, .030), (.184, -.010), (.180, -.060), (.166, -.078), (.150, -.070), (.146, -.010)], 28, False, False), PAINT, d, at="_drone", local=n, color=CERAMIC2)
    b.add(vm.lathe([(.148, -.030), (.0, -.030)], 20, False, False), MATTE, d, at="_drone", local=n, color=WELL, ao=False)
    for i in range(9):
        b.add(k.bar(.044, .006, .100), METAL, d, at="_drone", local=n @ rot(y=40 * i) @ tr(0, -.050, .092) @ rot(z=28), color=IRON, flat=True)
    b.add(vm.ellipsoid(.050, .034, .050, 14, 8), "tint", d, at="_drone", local=n @ tr(0, -.056, 0), ao=False)


def smooth(pts, n=3):
    """Points on a soft curve through `pts`."""
    p = [Vector(v) for v in pts]
    p = [p[0] * 2 - p[1]] + p + [p[-1] * 2 - p[-2]]
    out = []
    for i in range(1, len(p) - 2):
        a, b, c, e = p[i - 1:i + 3]
        for j in range(n):
            t = j / n
            out.append(.5 * ((2 * b) + (c - a) * t + (2 * a - 5 * b + 4 * c - e) * t * t + (3 * b - a - 3 * c + e) * t ** 3))
    return out + [p[-2]]


# ------------------------------------------------------------------ vanes, antenna, tag

def vanes(b):
    for i in range(2):
        name = "_fins[%d]" % i
        f = b.bone(name)
        s = 1.0 if b.mat(name).translation.x > 0 else -1.0
        b.add(vm.ellipsoid(.066, .076, .076, 14, 9), PAINT, f, at=name, local=tr(.020 * s, 0, 0), color=DARK)
        b.add(vm.torus(.060, .014, 18, 6), METAL, f, at=name, local=tr(.044 * s, 0, 0) @ rot(z=90), color=STEEL)
        # Three feathers, the longest in front, each lower and further back.
        for j, (ln, w, yaw, y) in enumerate(((.262, .098, -6, .018), (.232, .088, 22, .000), (.182, .078, 50, -.018))):
            out = [(.0, -w * .36), (ln * .62, -w * .50), (ln * .93, -w * .16), (ln, w * .22), (ln * .84, w * .44), (.0, w * .40)]
            m = tr(.036 * s, y, 0) @ scl(s, 1, 1) @ rot(y=yaw) @ rot(x=90) @ rot(x=-8)  # mirrored, so it moves the mesh itself
            b.add(vm.moved(k.plate(out, .020, .005), m), HULL if j == 1 else PAINT, f, at=name, flat=True, color=None if j == 1 else CERAMIC)
            lead = [(ln * .16, -w * .40, 0), (ln * .62, -w * .50, 0), (ln * .93, -w * .16, 0), (ln * .995, w * .20, 0)]
            b.add(vm.moved(vm.tube(lead, .0095 if j == 0 else .0075, 5), m), "tint" if j == 0 else METAL, f, at=name, ao=False, color=None if j == 0 else STEEL)


def antenna(b, d):
    a = b.bone("_antenna")
    b.add(vm.lathe([(.056, -.045), (.058, -.006), (.046, .010), (.024, .016), (.0, .016)], 16, False, False), METAL, d, at="_antenna", color=STEEL)
    coil = [(.017 * math.cos(t * 1.05), .012 + .0032 * t, .017 * math.sin(t * 1.05)) for t in range(20)]
    b.add(vm.tube(coil, .0058, 4), METAL, a, at="_antenna", color=IRON)
    b.add(vm.tube([(0, .070, 0), (0, .130, -.006), (0, .205, -.022)], .010, 6, [.013, .010, .008]), MATTE, a, at="_antenna", color=CERAMIC2)
    t = tr(0, .232, -.028) @ rot(x=-14)
    b.add(vm.ellipsoid(.026, .026, .026, 12, 8), "core", a, at="_antenna", local=t, ao=False)
    b.add(vm.torus(.043, .0075, 20, 5), PAINT, a, at="_antenna", local=t @ rot(x=90), color=CERAMIC)


def tag(b):
    g = b.bone("_tag")
    b.add(vm.torus(.014, .004, 10, 4), METAL, g, at="_tag", local=rot(x=90), color=STEEL)
    b.add(vm.tube([(0, -.012, 0), (0, -.050, 0)], .004, 4), METAL, g, at="_tag", color=IRON)
    m = tr(0, -.108, 0) @ rot(y=-38)
    b.add(k.plate([(-.036, -.060), (.036, -.060), (.036, .040), (.020, .060), (-.020, .060), (-.036, .040)], .010, .002), PAINT, g, at="_tag", local=m, color=CERAMIC, flat=True)
    for z in (.0065, -.0065):
        b.add(k.bar(.072, .020, .004), MATTE, g, at="_tag", local=m @ tr(0, -.046, z), color=AMBER, flat=True)
        b.add(k.bar(.034, .011, .004), MATTE, g, at="_tag", local=m @ tr(0, .012, z), color=flat("2F7F6C"), flat=True)
        b.add(k.bar(.011, .034, .004), MATTE, g, at="_tag", local=m @ tr(0, .012, z), color=flat("2F7F6C"), flat=True)


# ------------------------------------------------------------------ surgical arms

def arm(b, d, s):
    name = "_tool_l" if s > 0 else "_tool_r"
    a = b.bone(name)
    # Shoulder: a dark socket on the hull, a steel ball in it.
    b.add(vm.ellipsoid(.052, .052, .052, 14, 9), METAL, a, at=name, color=STEEL)
    b.add(vm.torus(.052, .015, 18, 6), PAINT, d, at=name, local=k.place((0, 0, 0), (.62 * s, -.62, .5)) @ rot(x=90) @ tr(0, -.006, 0), color=DARK)
    e, w = Vector((.085 * s, -.130, .050)), Vector((-.010 * s, -.155, .235))
    m = aim((0, 0, 0), e)
    n = e.length
    b.add(vm.tube([(0, .02, 0), (0, n, 0)], .018, 8), METAL, a, at=name, local=m, color=IRON)
    b.add(vm.loft([(.040, .030, .030, 2.6), (.060, .036, .036, 2.6), (n - .045, .030, .030, 2.6), (n - .030, .024, .024, 2.6)], 12, cap0=.1, cap1=.1), PAINT, a, at=name, local=m, color=CERAMIC)
    # Elbow: a hinge drum with a cap.
    h = tr(*e) @ rot(z=90)
    b.add(vm.cylinder(.034, .034, .064, 14, .006), PAINT, a, at=name, local=h @ tr(0, -.032, 0), color=DARK)
    for y in (-.036, .030):
        b.add(vm.cylinder(.018, .018, .008, 10), METAL, a, at=name, local=h @ tr(0, y, 0), color=AMBER)
    # Forearm: a flared ceramic sleeve, a green stripe, a steel wrist.
    m = aim(e, w)
    n = (w - e).length
    b.add(vm.loft([(.026, .026, .028, 2.6), (.044, .038, .041, 2.8), (.120, .044, .046, 2.8), (n - .034, .036, .036, 2.6), (n - .022, .030, .030, 2.4)], 14, cap0=.1, cap1=.1), PAINT, a, at=name, local=m, color=CERAMIC)
    b.add(vm.band(n - .072, n - .052, .0445, .0445, 2.7, .010, 14), MATTE, a, at=name, local=m, color=flat("3F7A69"))
    b.add(vm.cylinder(.024, .024, .034, 12, .004), METAL, a, at=name, local=m @ tr(0, n - .024, 0), color=IRON)
    t = tr(*w)
    if s > 0:
        # Three steel fingers round an upright nanite ampoule.
        c = Vector((-.004, 0, .070))
        b.add(vm.ellipsoid(.030, .026, .026, 12, 8), METAL, a, at=name, local=t, color=STEEL)
        for y, side in ((.022, -1), (.022, 1), (-.026, 1), (-.026, -1)):
            f = [(.014 * side, y * .5, .012), (.044 * side, y, .034), (.046 * side, y, .068), (.024 * side, y, .098)]
            b.add(vm.tube(f, .010, 6, [.011, .011, .010, .006]), METAL, a, at=name, local=t, color=STEEL)
            b.add(vm.ellipsoid(.0125, .0125, .0125, 8, 5), MATTE, a, at=name, local=t @ tr(*f[1]), color=DARK)
        q = t @ tr(*c)
        b.add(vm.cylinder(.029, .029, .096, 14, .006), "tint", a, at=name, local=q @ tr(0, -.048, 0), ao=False)
        for y, l in ((-.070, .024), (.046, .024)):
            b.add(vm.cylinder(.034, .034, l, 14, .005), PAINT, a, at=name, local=q @ tr(0, y, 0), color=CERAMIC)
        b.add(vm.cylinder(.014, .010, .022, 8), METAL, a, at=name, local=q @ tr(0, .070, 0), color=AMBER)
    else:
        # The injector: a cradle, a lit vial on top and a long needle.
        m = t @ rot(x=90)
        b.add(vm.loft([(-.010, .030, .030, 3), (.010, .037, .037, 3), (.066, .037, .037, 3), (.086, .024, .024, 2.4)], 12, cap0=.1, cap1=.1), PAINT, a, at=name, local=m, color=DARK)
        b.add(vm.cylinder(.020, .020, .070, 12, .004), "tint", a, at=name, local=t @ tr(0, .046, 0) @ rot(x=90), ao=False)
        for z in (-.012, .066):
            b.add(vm.cylinder(.025, .025, .014, 12, .003), PAINT, a, at=name, local=t @ tr(0, .046, z) @ rot(x=90), color=CERAMIC)
        b.add(vm.cylinder(.016, .010, .030, 10), METAL, a, at=name, local=m @ tr(0, .086, 0), color=AMBER)
        b.add(vm.tube([(0, .110, 0), (0, .215, 0)], .006, 6, [.0065, .0015]), METAL, a, at=name, local=m, color=CERAMIC)


# ------------------------------------------------------------------ halo and motes

def halo(b):
    r = b.bone("_ring")
    node = "1/9/0"
    # A steel rail inside the light, marked like a protractor, so the glow is what shows from outside.
    b.add(vm.moved(vm.torus(.650, .0085, 56, 5), scl(1, 1.3, 1)), METAL, r, at=node, color=STEEL)
    for i in range(24):
        if i % 6:
            b.add(k.bar(.020 if i % 3 else .034, .010, .008), METAL, r, at=node, local=rot(y=15 * i) @ tr(.640, .000, 0), color=STEEL, flat=True)
    for i in range(4):
        m = rot(y=90 * i) @ tr(.686, 0, 0)
        b.add(k.block(.086, .062, .082, .012, (.86, .80)), PAINT, r, at=node, local=m, color=CERAMIC, flat=True)
        b.add(k.block(.094, .026, .050, .004), MATTE, r, at=node, local=m, color=DARK, flat=True)
        for y in (.034, -.034):
            b.add(vm.ellipsoid(.021, .009, .021, 10, 5), "core", r, at=node, local=m @ tr(0, y, 0), ao=False)


def motes(b):
    for i in range(3):
        name = "_motes[%d]" % i
        m, c = b.bone(name), tr(.60, 0, 0) @ rot(z=18)
        b.add(vm.ellipsoid(.042, .042, .042, 14, 9), "core", m, at=name, local=c, ao=False)
        for f in (0, 180):
            cap = vm.lathe([(.034, .024), (.036, .030), (.024, .046), (.0, .052)], 8, False, False)
            b.add(cap, METAL, m, at=name, local=c @ rot(x=f), color=CERAMIC)
        for j in range(4):
            a = math.radians(90 * j + 45)
            x, z = math.sin(a), math.cos(a)
            b.add(vm.tube([(.030 * x, -.030, .030 * z), (.056 * x, -.030, .056 * z), (.066 * x, -.058, .066 * z)], .005, 4, [.007, .0055, .003]), METAL, m, at=name, local=c, color=STEEL)


def build(b: vm.Build):
    d = b.bone("_drone")
    # The halo's light and the team-lit ground disc stay the model's own.
    b.keep_part("0")
    b.keep_part("1/9/0/0")
    hull(b, d)
    eye(b, d)
    back(b, d)
    vanes(b)
    antenna(b, d)
    tag(b)
    for s in (1, -1):
        arm(b, d, s)
    halo(b)
    motes(b)
