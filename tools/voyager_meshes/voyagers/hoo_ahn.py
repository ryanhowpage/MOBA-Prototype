"""Hoo-Ahn, Tank (Halcyon): Gun Four, a Kestrel siege gun that stood down.

Made by Opus 5.6 (Dec 2026): old dark iron under white enamel plates, brass
bands, four heavy legs and a round lighthouse lamp beside the barrel. Built in
its folded shape (Tank form): two prow plates, two sides that each carry half
the roof, and two doors round the breech, all on their own hinges, so the model
script can open them. The gun is a cradle with two tubes inside it that run
out, and three brass shells lie in a tray on top. Under a worn patch on its
flank the old foundry number still shows, and the rope that got the Fifth
Tower's climbers out is coiled on its back deck.
"""

import math
import random

import bmesh
import vm
from vm import Matrix, Vector, lerp, rot, smoothstep, tr
from voyagers import o6kit as k

INKED, PLAIN = "rgb:FFFFFF+ink", "rgb:FFFFFF"
METAL, METAL_I = "rgb:FFFFFF+metal", "rgb:FFFFFF+metal+ink"
HULL = "hull+ink"

IRON, DARK, BLACK = "4A4E55", "33363B", "17181B"
STEEL, BRASS, BRASS_D = "8D9298", "C9973F", "8E6526"
CREAM, INNER, ROPE = "EBE4D4", "CFC7B4", "B49A6A"
GUN_Y = .44
AMBER = "E0A032"
# What its old army paint left under the enamel: the number and the hazard
# stripes. Faint here, and plain to see on the skin Gun Four, which swaps them.
OLD_WHITE, OLD_RED = "D4D6D8", "9FB59A"
FAT = vm.scl(1.28, 1.16, 1.0)  # how much heavier the leg girders are than drawn


def tone(h):
    c = tuple(k.srgb(h))
    return lambda co: c


def worn(low, high, axis=1, dark=.72):
    """White enamel, dirty below `low` and clean above `high`."""
    mud = k.np.array([.86, .78, .66])

    def fn(co):
        rag = .03 * math.sin(co.x * 31 + co.z * 23) + .02 * math.sin(co.z * 57 - co.x * 27)
        w = smoothstep(low, high, co[axis] + rag)
        return tuple(dark * mud + (1 - dark * mud) * w)
    return fn


class Pen:
    """Adds painted pieces to the bone of one node, in that node's space."""

    def __init__(self, b, at):
        self.b, self.at, self.bone = b, at, b.bone(at)

    def __call__(self, bm, color, local=None, role=PLAIN, flat=True, ao=True):
        color = tone(color) if isinstance(color, str) else color
        self.b.add(bm, role, self.bone, at=self.at, local=local, ao=ao, flat=flat, color=color)

    def hull(self, bm, local=None, color=None, role=HULL):
        self.b.add(bm, role, self.bone, at=self.at, local=local, ao=False, flat=True, color=color)

    def lit(self, bm, role, local=None, flat=True):
        self.b.add(bm, role, self.bone, at=self.at, local=local, ao=False, flat=flat)

    def bolts(self, spots, r=.013, color=BRASS, local=None):
        self(vm.merge(*[vm.moved(vm.ellipsoid(r, r, r, 5, 2), tr(*p)) for p in spots]), color, local, METAL, False)


def turned(profile, segs=18, **kw):
    """A lathe along +Z: (radius, z) points."""
    return vm.moved(vm.lathe(profile, segs, **kw), rot(x=90))


def pin(r, h, segs=14, bevel=.006):
    """A round pin along X, centered."""
    return vm.moved(vm.lathe([(r - bevel, 0), (r, bevel), (r, h - bevel), (r - bevel, h)], segs), rot(z=90) @ tr(0, -h * .5, 0))


def on_plane(points):
    """The placement of a flat plate through 3D `points` (counter-clockwise
    from outside) and the same points in the plate's own XY plane."""
    p = [Vector(q) for q in points]
    mid = sum(p, Vector()) / len(p)
    n = Vector()
    for a, c in zip(p, p[1:] + p[:1]):
        n += (a - mid).cross(c - mid)
    n.normalize()
    x = (Vector((0, 1, 0)).cross(n))
    x = x.normalized() if x.length > .2 else Vector((1, 0, 0))
    y = n.cross(x)
    m = Matrix.Identity(4)
    for i in range(3):
        m[i][0], m[i][1], m[i][2], m[i][3] = x[i], y[i], n[i], mid[i]
    return m, [((q - mid).dot(x), (q - mid).dot(y)) for q in p]


def sheet(pen, points, thick=.06, role=HULL, color=None, off=(0, 0, 0), inside=True, w=.012):
    """An enamel plate through 3D `points`, its outside on them, with an iron
    backing on the inside. `off` is the node's own place (subtracted)."""
    m, flat = on_plane([Vector(q) - Vector(off) for q in points])
    pen.hull(vm.slab(flat, thick, w, 1), m @ tr(0, 0, -thick * .5), color, role)
    if inside:
        cx = sum(q[0] for q in flat) / len(flat)
        cy = sum(q[1] for q in flat) / len(flat)
        pen(vm.slab([(cx + (x - cx) * .86, cy + (y - cy) * .86) for x, y in flat], .024, .005, 1), INNER, m @ tr(0, 0, -thick - .008))
    return m, flat


def rim(pen, m, flat, inset=.80, width=.012):
    """A brass line set into a plate, running round it."""
    cx = sum(q[0] for q in flat) / len(flat)
    cy = sum(q[1] for q in flat) / len(flat)
    pts = [Vector((cx + (x - cx) * inset, cy + (y - cy) * inset, .003)) for x, y in flat]
    out = []
    for a, c in zip(pts, pts[1:] + pts[:1]):
        d = c - a
        if d.length < .03:
            continue
        out.append(vm.moved(k.bar(d.length + width, width, .010), tr(*((a + c) / 2)) @ rot(z=math.degrees(math.atan2(d.y, d.x)))))
    pen(vm.merge(*out), BRASS, m, METAL)


def chips(pen, m, spots, seed):
    """Enamel knocked off: ragged flakes of the old iron."""
    rnd, out = random.Random(seed), []
    for x, y, w, h in spots:
        pts = [(x + w * .5 * math.cos(math.tau * i / 7) * rnd.uniform(.6, 1.1), y + h * .5 * math.sin(math.tau * i / 7) * rnd.uniform(.6, 1.1)) for i in range(7)]
        bm = bmesh.new()
        bm.faces.new([bm.verts.new((a, c, .0035)) for a, c in pts])
        out.append(bm)
    pen(vm.merge(*out), IRON, m)


def stencil(pen, m, shapes, color):
    """Flat paint on a plate: each shape is the corners of one patch."""
    bm = bmesh.new()
    for pts in shapes:
        bm.faces.new([bm.verts.new((x, y, .0045)) for x, y in pts])
    pen(bm, color, m)


# ---------------------------------------------------------------- the hull
# Corner points of the closed hull, left side (+X).

A0, A1 = (.015, -.12, .66), (.40, -.12, .477)
B0, B1 = (.015, .33, .92), (.56, .33, .657)
C0, C1 = (.015, 1.00, .56), (.32, 1.00, .413)
D1, D0 = (.56, .33, -.58), (.015, .33, -.76)
E1, E0 = (.32, 1.00, -.40), (.015, 1.00, -.50)
F1, F0 = (.40, -.12, -.46), (.015, -.12, -.58)


def flip(p, s):
    return (p[0] * s, p[1], p[2])


def ring(points, s):
    """Mirrors a plate's outline to side `s`, keeping it counter-clockwise."""
    q = [flip(p, s) for p in points]
    return q if s > 0 else q[::-1]


def mix(a, c, t):
    return tuple(lerp(x, y, t) for x, y in zip(a, c))


def chassis(b):
    p = Pen(b, "_hull")
    # The iron tub the legs hang from, and the open deck.
    p(k.block(.74, .20, .98, .016), DARK, tr(0, -.03, 0), INKED)
    p(k.block(.66, .05, .90, .008), IRON, tr(0, .095, 0))
    p(vm.merge(*[vm.moved(k.bar(.60, .012, .030), tr(0, .124, z)) for z in (-.36, -.24, -.12, .12, .24, .36)]), BLACK)
    # The lower hull never moves: a low white wedge in both forms.
    for s in (-1, 1):
        m, f = sheet(p, ring([A0, A1, mix(A1, B1, .93), mix(A0, B0, .93)], s), .06, color=worn(-.26, .02))
        rim(p, m, f)
        chips(p, m, [(.10 * s, -.17, .10, .06), (-.12, .16, .07, .04)], 3 + s)
        m, f = sheet(p, ring([A1, F1, mix(F1, D1, .93), mix(A1, B1, .93)], s), .06, color=worn(-.26, .02))
        rim(p, m, f, .84)
        chips(p, m, [(-.36, .12, .09, .06), (.30, -.18, .14, .05), (.02, -.19, .10, .03)], 7 + s)
        # A long team light down each flank.
        p(k.block(.52, .058, .020, .006), DARK, m @ tr(0, .045, .008))
        p.lit(k.block(.46, .030, .020, .004), "team", m @ tr(0, .045, .016))
        m, f = sheet(p, ring([F1, F0, mix(F0, D0, .93), mix(F1, D1, .93)], s), .06, color=worn(-.26, .02))
        rim(p, m, f)
        p(k.block(.20, .050, .018, .005), DARK, m @ tr(0, .03, .008))
        p.lit(k.block(.16, .026, .018, .004), "team", m @ tr(0, .03, .015))
    # The prow: a brass edge with a towing shackle and a team light each side.
    p(vm.tube([(0, -.13, .665), (0, .30, .905)], .022, 8), BRASS, None, METAL_I, False)
    p(vm.torus(.045, .014, 14, 6), STEEL, tr(0, -.15, .70) @ rot(z=90), METAL_I, False)
    for s in (-1, 1):
        m, _ = on_plane(ring([A0, A1, B1, B0], s))
        p(k.block(.22, .052, .020, .006), DARK, m @ tr(.02 * s, .09, .008))
        p.lit(k.block(.18, .028, .020, .004), "team", m @ tr(.02 * s, .09, .016))
    # Trunnion rails the mount climbs.
    for s in (-1, 1):
        p(k.block(.050, .46, .16, .008), IRON, tr(.275 * s, .30, -.02), INKED)
        p(k.bar(.012, .40, .040), BRASS, tr(.302 * s, .30, -.02), METAL)
    # The coil of rope on the back deck, and its hook.
    for i, r in enumerate((.095, .100, .092)):
        p(vm.torus(r, .017, 16, 5), ROPE, tr(0, .135 + .028 * i, -.32) @ rot(x=3 * i, z=-2 * i), PLAIN, False)


def mount(b):
    p = Pen(b, "_mount")
    # Cheeks either side of the gun, with the axle through them.
    for s in (-1, 1):
        cheek = [(-.17, .10), (.17, .10), (.11, .50), (.05, .56), (-.05, .56), (-.11, .50)]
        p(vm.slab(cheek, .050, .008, 1), DARK, tr(.222 * s, 0, 0) @ rot(y=-90), INKED)
        p(pin(.075, .036, 16), BRASS, tr(.262 * s, GUN_Y, 0), METAL_I, False)
        p(pin(.035, .050, 8), STEEL, tr(.262 * s, GUN_Y, 0), METAL, False)
        p.bolts([(.250 * s, y, z) for y, z in ((.16, .11), (.16, -.11), (.30, .08), (.30, -.08))], .012, STEEL)
    p(k.block(.40, .06, .30, .008), IRON, tr(0, .13, 0), INKED)
    # The elevating wheel's quadrant.
    p(vm.moved(k.gear(.13, .095, 14, .026), rot(y=90)), BRASS, tr(-.196, GUN_Y - .02, -.05), METAL, True)


def gun(b):
    p = Pen(b, "_cradle")
    # The jacket: a thick iron sleeve, stepped, with brass bands.
    p(turned([(.120, -.54), (.165, -.52), (.165, -.20), (.150, -.18), (.150, .30), (.142, .32), (.142, .90), (.150, .915), (.150, .96), (.112, .965)], 20, cap0=False, cap1=False), IRON, None, INKED, False)
    p(turned([(.112, .90), (.100, .96)], 18, cap0=False, cap1=False), BLACK, None, PLAIN, False)
    for z, r in ((-.17, .170), (.31, .156), (.62, .150), (.93, .158)):
        p(turned([(r - .012, z - .026), (r, z - .020), (r, z + .020), (r - .012, z + .026)], 20, cap0=False, cap1=False), BRASS, None, METAL_I, False)
    # Recoil cylinders under it.
    for s in (-1, 1):
        p(turned([(.030, -.42), (.042, -.41), (.042, .34), (.030, .35)], 10), DARK, tr(.075 * s, -.165, 0), PLAIN, False)
        p(turned([(.018, .34), (.018, .60)], 8), STEEL, tr(.075 * s, -.165, 0), METAL, False)
        p.lit(k.block(.012, .022, .34, .003), "team", tr(.152 * s, .035, .08))
    p(k.block(.21, .06, .06, .008), BRASS, tr(0, -.160, .60), METAL)
    # The breech ring: a square block with cut corners.
    p(vm.slab(k.chamfered(.36, .36, .07), .32, .012, 1), DARK, tr(0, 0, -.70), INKED)
    p(vm.slab(k.chamfered(.385, .385, .075), .045, .008, 1), BRASS, tr(0, 0, -.60), METAL_I)
    p.bolts([(x * .150, y * .150, -.862) for x, y in ((-1, .55), (-1, -.55), (1, .55), (1, -.55), (-.55, 1), (.55, 1), (-.55, -1), (.55, -1))], .013)
    p(turned([(.100, -.868), (.085, -.80)], 16, cap0=False), BLACK, None, PLAIN, False)
    p.lit(turned([(.078, -.846), (.002, -.846)], 14, cap0=False, cap1=False), "var:_heat_mat", None, False)
    # The tray on top that holds the three shells.
    p(k.block(.40, .030, .44, .006), DARK, tr(0, .185, -.32), INKED)
    for z in (-.50, -.32, -.14):
        p(k.block(.41, .040, .026, .005), BRASS, tr(0, .205, z), METAL)
    # The lamp's bracket.
    p(vm.tube([(.13, .08, .10), (.24, .13, .10), (.29, .13, .20)], .026, 8), DARK, None, PLAIN, False)

    q = Pen(b, "_breech")
    q(turned([(.150, .0), (.158, -.012), (.158, -.060), (.120, -.085), (.060, -.092)], 18), IRON, tr(-.15, 0, 0), INKED, False)
    q(turned([(.062, -.088), (.050, -.112), (.004, -.114)], 14, cap0=False), BRASS, tr(-.15, 0, 0), METAL, False)
    q(vm.moved(vm.torus(.105, .013, 18, 5), rot(x=90)), BRASS, tr(-.15, 0, -.125), METAL_I, False)
    q(vm.merge(*[vm.moved(k.bar(.200, .018, .012), rot(z=a)) for a in (0, 60, 120)]), BRASS_D, tr(-.15, 0, -.122), METAL)
    q(vm.moved(vm.cylinder(.022, .022, .24, 10), tr(0, -.12, -.03)), STEEL, None, METAL, False)

    q = Pen(b, "_tube_a")
    q(turned([(.104, .30), (.104, .97), (.112, .98), (.112, 1.04), (.092, 1.045)], 18, cap0=False, cap1=False), STEEL, None, METAL_I, False)
    q(turned([(.092, .98), (.084, 1.04)], 16, cap0=False, cap1=False), BLACK, None, PLAIN, False)
    q(turned([(.108, .985), (.119, .990), (.119, 1.030), (.108, 1.035)], 18, cap0=False, cap1=False), BRASS, None, METAL, False)

    q = Pen(b, "_tube_b")
    q(turned([(.084, .40), (.080, 1.30)], 16, cap0=False, cap1=False), IRON, None, INKED, False)
    q(turned([(.081, 1.10), (.092, 1.105), (.092, 1.135), (.081, 1.14)], 16, cap0=False, cap1=False), BRASS, None, METAL, False)
    # The muzzle brake: two brass-lipped drums with an open slot between them.
    q(turned([(.080, 1.27), (.118, 1.29), (.128, 1.31), (.128, 1.39), (.118, 1.40), (.070, 1.40)], 18, cap0=False, cap1=False), DARK, None, INKED, False)
    q(turned([(.070, 1.49), (.118, 1.49), (.128, 1.50), (.132, 1.60), (.140, 1.61), (.140, 1.65), (.126, 1.66), (.090, 1.66), (.074, 1.60)], 18, cap0=False, cap1=False), DARK, None, INKED, False)
    q(turned([(.134, 1.555), (.146, 1.560), (.146, 1.590), (.134, 1.595)], 18, cap0=False, cap1=False), BRASS, None, METAL_I, False)
    q(vm.merge(*[vm.moved(k.bar(.040, .024, .11), rot(z=a) @ tr(.100, 0, 1.445)) for a in range(0, 360, 60)]), DARK, None, PLAIN)
    q.lit(turned([(.062, 1.39), (.062, 1.50)], 12, cap0=False, cap1=False), "var:_heat_mat", None, False)
    q(turned([(.090, 1.655), (.075, 1.58), (.002, 1.56)], 14, cap0=False, cap1=False), BLACK, None, PLAIN, False)


def shells(b):
    for i in range(3):
        p = Pen(b, "_shells[%d]" % i)
        p(turned([(.050, -.200), (.054, -.196), (.054, -.180), (.047, -.176), (.047, .050), (.043, .066)], 12, cap1=False), BRASS, None, METAL_I, False)
        p(turned([(.043, .064), (.044, .075), (.040, .120), (.026, .175), (.004, .205)], 12, cap0=False), CREAM, None, INKED, False)
        p(turned([(.0455, .078), (.0440, .100)], 12, cap0=False, cap1=False), "B4532A", None, PLAIN, False)


def lamp(b):
    p = Pen(b, "_lamp")
    # A lighthouse lamp: brass drum, stepped glass, a cage and a little roof.
    p(turned([(.060, -.150), (.105, -.135), (.140, -.085), (.150, -.070), (.150, .040), (.164, .046), (.164, .080), (.148, .086)], 18, cap1=False), BRASS, None, METAL_I, False)
    p(turned([(.148, .084), (.130, .060)], 18, cap0=False, cap1=False), BRASS_D, None, METAL, False)
    lens = []
    for r0, r1, z0, z1 in ((.132, .108, .062, .088), (.106, .076, .076, .104), (.074, .036, .092, .118), (.034, .001, .110, .124)):
        lens.append(turned([(r0, z0), (r0 * .99, z0 + .012), (r1, z1)], 16, cap0=False, cap1=False))
    p.lit(vm.merge(*lens), "var:_lamp_mat", None, False)
    for a in (45, 135, 225, 315):
        p(k.bar(.014, .062, .012), BRASS_D, rot(z=a) @ tr(0, .128, .092), METAL)
    # Cooling ribs, the chimney, the carrying ring.
    for z in (-.050, -.018, .014):
        p(turned([(.150, z - .006), (.158, z - .004), (.158, z + .004), (.150, z + .006)], 16, cap0=False, cap1=False), BRASS_D, None, METAL, False)
    p(vm.lathe([(.046, .135), (.046, .175), (.064, .180), (.064, .192), (.020, .225)], 12), DARK, tr(0, 0, -.030), INKED, False)
    # A white enamel hood, like a brow.
    a = [math.radians(lerp(20, 160, i / 8)) for i in range(9)]
    out, back = k.shell([[(.176 * math.cos(q), .176 * math.sin(q), z) for z in (.030, .165 + .02 * math.sin(q))] for q in a], .014)
    p(vm.merge(out, back), CREAM, None, INKED, False)
    p(pin(.020, .40, 8, .003), STEEL, None, METAL, False)
    # The lid: half a brass shell that turns down over the glass.
    q = Pen(b, "_lid")
    rows = []
    for i in range(7):
        t = math.radians(lerp(8, 172, i / 6))
        rows.append([(.183 * math.cos(t), .183 * math.sin(t) * math.cos(u), .183 * math.sin(t) * math.sin(u)) for u in [math.radians(lerp(-38, 8, j / 4)) for j in range(5)]])
    out, back = k.shell(rows, .010)
    q(vm.merge(out, back), BRASS_D, None, METAL_I, False)


# ---------------------------------------------------------------- the plates

def fronts(b):
    for name, s in (("_front_l", 1), ("_front_r", -1)):
        p = Pen(b, name)
        at = (.30 * s, .66, .66)
        # One big plate, cut out round the barrel.
        r = .20
        edge = mix(B0, C0, .43)
        notch = [edge, (.10, edge[1] - .035, edge[2] - .025), (r - .02, .53, .795), (r, .42, .785), (r, .345, .823)]
        m, f = sheet(p, ring([mix(B0, B1, .37), B1, C1, C0] + notch, s), .075, color=worn(-.42, -.12), off=at, inside=False)
        p(vm.slab([(x * .80, y * .62 + .10) for x, y in ([(-.22, -.30), (.24, -.30), (.20, .30), (-.20, .30)])], .024, .005, 1), INNER, m @ tr(.02 * s, .02, -.085))
        p(vm.merge(*[vm.moved(k.block(.36, .040, .030, .005), tr(.03 * s, y, -.105)) for y in (-.04, .22)]), IRON, m)
        # Brass corner straps, bolts and chips.
        top = [flip(mix(C0, C1, t), s) for t in (.06, .94)]
        p(vm.tube([tuple(Vector(q) - Vector(at) + Vector((0, -.002, .004))) for q in top], .017, 7), BRASS, None, METAL_I, False)
        p.bolts([(x * s, y, .004) for x, y in ((.20, -.26), (.10, .30), (-.10, .30), (.17, .05))], .015, BRASS, m)
        chips(p, m, [(.21 * s, -.13, .06, .11), (-.03 * s, .335, .10, .03), (.10 * s, -.31, .11, .04)], 21 + s)
        # Each side has a light of its own, so the team shows from the front.
        p(k.block(.19, .058, .020, .006), DARK, m @ tr(.055 * s, .205, .008))
        p.lit(k.block(.15, .030, .020, .004), "team", m @ tr(.055 * s, .205, .016))
        # Hazard stripes along the lower lip, long since painted over.
        stencil(p, m, [[(q + dx + .075 * s, dy - .245) for dx, dy in ((-.030, -.040), (.014, -.040), (.044, .040), (0, .040))] for q in [-.15 + .088 * i for i in range(4)]], OLD_RED)
        if s > 0:
            # The number it had, stenciled in four pieces.
            four = ([(-.095, -.050), (.110, -.050), (.110, -.010), (-.044, -.010), (-.095, -.012)], [(-.095, .000), (-.044, .000), (.034, .150), (-.014, .150)],
                    [(.040, .002), (.082, .002), (.082, .150), (.046, .150)], [(.040, -.130), (.082, -.130), (.082, -.062), (.040, -.062)])
            stencil(p, m, [[(x + .075, y - .01) for x, y in q] for q in four], OLD_WHITE)
        if s < 0:
            # The tower's mark on its right plate: a lighthouse, in brass.
            g = m @ tr(-.080, -.02, .004) @ vm.scl(1.7, 1.7, 1.0)
            p(vm.merge(vm.slab([(-.030, -.09), (.030, -.09), (.018, .04), (-.018, .04)], .008, .002, 1), vm.moved(k.bar(.052, .012, .008), tr(0, .048, 0)),
                       vm.moved(k.bar(.026, .030, .008), tr(0, .068, 0)), vm.moved(vm.slab([(-.024, 0), (.024, 0), (0, .022)], .008, .002, 1), tr(0, .084, 0))), BRASS, g, METAL)


def sides(b):
    for name, s in (("_side_l", 1), ("_side_r", -1)):
        p = Pen(b, name)
        at = (.565 * s, .34, 0)
        m, f = sheet(p, ring([B1, D1, E1, C1], s), .065, color=worn(-.42, -.16), off=at)
        rim(p, m, f, .86)
        # An amber stripe up the flank and over the roof, and what shows when
        # the side lies open: iron ribs, a brass rail and a light.
        x = -.27 * s
        p(vm.slab([(x - .055, -.335), (x + .055, -.335), (x + .055, .335), (x - .055, .335)], .006, .001, 1), AMBER, m @ tr(0, 0, .001))
        p(vm.merge(*[vm.moved(k.block(.044, .58, .030, .006), tr(q, 0, -.088)) for q in (-.34, 0, .34)]), IRON, m)
        p(k.block(.86, .040, .026, .006), BRASS, m @ tr(0, -.17, -.094), METAL)
        p(k.block(.50, .060, .022, .005), DARK, m @ tr(0, .16, -.094))
        p.lit(k.block(.44, .032, .022, .004), "team", m @ tr(0, .16, -.102))
        chips(p, m, [(-.42, -.28, .13, .05), (.38, .26, .07, .07), (.10, -.31, .16, .04), (-.24, .31, .12, .03)], 31 + s)
        p.bolts([(x, y, .003) for x in (-.36, 0, .36) for y in (-.24, .24)], .014, BRASS, m)
        if s > 0:
            # A worn patch: the old foundry number shows through the enamel.
            chips(p, m, [(.10, .01, .30, .34)], 44)
            bars = ((-.030, .045, .024, .130, 24), (.034, .000, .024, .210, 0), (.000, -.020, .150, .024, 0))
            p(vm.merge(*[vm.moved(k.bar(w, h, .006), tr(.10 + x, .01 + y, .006) @ rot(z=-a)) for x, y, w, h, a in bars]), CREAM, m)
        else:
            # A grab rail and three rungs up to the roof.
            p(vm.merge(*[vm.tube([(x - .07, y, -.01), (x - .07, y, .035), (x + .07, y, .035), (x + .07, y, -.01)], .010, 6) for x, y in ((-.20, -.16), (-.20, 0), (-.20, .16))]), STEEL, m, METAL, False)
        # Half the roof, hinged with this side.
        m, f = sheet(p, ring([C1, E1, E0, C0], s), .060, off=at)
        p.lit(k.block(.030, .46, .020, .004) if abs(f[0][1]) > abs(f[0][0]) else k.block(.46, .030, .020, .004), "team", m @ tr(0, 0, .004))
        p(k.block(.060, .50, .012, .004) if abs(f[0][1]) > abs(f[0][0]) else k.block(.50, .060, .012, .004), DARK, m @ tr(0, 0, .002))
        long_y = abs(f[0][1]) > abs(f[0][0])
        q = (-.27 if long_y else -.27 * s)
        p(vm.slab([(-.13, q - .055), (.13, q - .055), (.13, q + .055), (-.13, q + .055)] if long_y else [(q - .055, -.13), (q + .055, -.13), (q + .055, .13), (q - .055, .13)], .006, .001, 1), AMBER, m @ tr(0, 0, .0005))
        # Hinge barrel along the edge.
        p(vm.moved(vm.cylinder(.024, .024, 1.10, 8), rot(x=90) @ tr(0, -.55, 0)), BRASS_D, tr(0, 0, .02), METAL_I, False)
        p(vm.merge(*[vm.moved(vm.cylinder(.034, .034, .09, 10, .005), rot(x=90) @ tr(0, z - .045, 0)) for z in (-.40, 0, .40)]), DARK, tr(0, 0, .02), PLAIN, False)


def rears(b):
    for name, s in (("_rear_l", 1), ("_rear_r", -1)):
        p = Pen(b, name)
        at = (.50 * s, .60, -.62)
        r = .215
        notch = [(r, .345, -.695), (r, .56, -.600), (.12, .645, -.590), mix(D0, E0, .49)]
        m, f = sheet(p, ring([D1, mix(D1, D0, .62)] + notch[1:] + [E0, E1], s), .060, color=worn(-.36, -.10), off=at)
        p.bolts([(x * s, y, .003) for x, y in ((-.17, .20), (.05, .28), (-.17, -.08), (-.16, -.24))], .014, BRASS, m)
        p(k.block(.13, .050, .018, .005), DARK, m @ tr(-.03 * s, .20, .006))
        p.lit(k.block(.10, .026, .018, .004), "team", m @ tr(-.03 * s, .20, .013))
        chips(p, m, [(-.19 * s, .06, .05, .10), (.06 * s, .33, .10, .03)], 51 + s)


# ---------------------------------------------------------------- the legs

def leg(b, i):
    side = 1 if i % 2 == 0 else -1
    # Hip: a turntable under the hull's corner.
    p = Pen(b, "_hips[%d]" % i)
    p(vm.lathe([(.120, -.13), (.150, -.11), (.150, .06), (.130, .08)], 12), DARK, None, INKED, False)
    p(vm.lathe([(.153, -.045), (.160, -.040), (.160, .000), (.153, .005)], 12, cap0=False, cap1=False), BRASS, None, METAL, False)
    for s in (-1, 1):
        p(vm.slab([(-.02, -.10), (.13, -.09), (.15, .02), (.09, .09), (-.02, .07)], .036, .006, 1), IRON, tr(.092 * s, 0, 0) @ rot(y=-90), PLAIN)
    # Thigh: a box girder with a white guard on top and a ram under it.
    q = Pen(b, "_thighs[%d]" % i)
    q(pin(.095, .250, 14), STEEL, None, METAL_I, False)
    q(pin(.045, .270, 8), BRASS, None, METAL, False)
    q(k.shard([(x * w, y, z) for x in (-1, 1) for w, y, z in ((.062, .065, .02), (.062, -.075, .02), (.080, .080, .22), (.080, -.075, .22), (.060, .055, .53), (.060, -.055, .53))], .012), IRON, FAT, INKED)
    q.hull(k.shard([(x * w, y, z) for x in (-1, 1) for w, y, z in ((.080, .085, .10), (.092, .060, .12), (.092, .098, .24), (.100, .050, .26), (.066, .092, .47), (.074, .045, .47))], .010), FAT, worn(.0, .1, 1, .8))
    q(k.block(.062, .010, .24, .003), BRASS, FAT @ tr(0, .101, .29) @ rot(x=1), METAL)
    q(vm.tube([(0, -.105, .06), (0, -.120, .28)], .034, 10), DARK, None, PLAIN, False)
    q(vm.tube([(0, -.119, .26), (0, -.090, .50)], .018, 8), STEEL, None, METAL, False)
    # Knee and shin.
    g = Pen(b, "_shins[%d]" % i)
    g(pin(.108, .240, 16), DARK, None, INKED, False)
    g(pin(.072, .262, 12), BRASS, None, METAL_I, False)
    g(pin(.030, .276, 6, .004), STEEL, None, METAL, False)
    g(k.shard([(x * w, y, z) for x in (-1, 1) for w, y, z in ((.058, .060, .04), (.058, -.060, .04), (.066, .066, .24), (.066, -.070, .24), (.040, .040, .68), (.040, -.040, .68))], .010), IRON, FAT, INKED)
    # Enamel shin guard with a brass foot band and a team light.
    g.hull(k.shard([(x * w, y, z) for x in (-1, 1) for w, y, z in ((.070, .100, .02), (.088, .050, .06), (.082, .118, .18), (.098, .050, .22), (.054, .078, .54), (.064, .030, .54))], .011), FAT, worn(.0, .1, 1, .8))
    g(k.block(.120, .110, .038, .006), BRASS, FAT @ tr(0, .005, .575), METAL_I)
    g(k.block(.050, .012, .19, .004), DARK, FAT @ tr(0, .100, .36) @ rot(x=6.5))
    g.lit(k.block(.028, .014, .16, .003), "team", FAT @ tr(0, .104, .36) @ rot(x=6.5))
    g(vm.tube([(.0, -.085, .10), (.0, -.085, .60)], .016, 7), BLACK, None, PLAIN, False)
    # Foot: a ball ankle over a broad pad with three claws.
    h = Pen(b, "_feet[%d]" % i)
    h(vm.ellipsoid(.074, .074, .074, 10, 6), STEEL, None, METAL_I, False)
    h(vm.lathe([(.178, -.130), (.184, -.118), (.184, -.092), (.120, -.050), (.082, -.030)], 12), DARK, None, INKED, False)
    h(vm.lathe([(.187, -.108), (.190, -.105), (.190, -.095), (.183, -.090)], 12, cap0=False, cap1=False), BRASS_D, None, METAL, False)
    for a in (-48, 0, 48):
        h(k.shard([(x * w, y, z) for x in (-1, 1) for w, y, z in ((.040, -.130, .13), (.040, -.070, .13), (.034, -.130, .25), (.022, -.112, .275), (.034, -.085, .20))], .007), IRON, rot(y=a), INKED)
    h(k.shard([(x * w, y, z) for x in (-1, 1) for w, y, z in ((.045, -.130, -.13), (.045, -.070, -.12), (.034, -.130, -.24), (.030, -.095, -.20))], .007), IRON, None, INKED)


def build(b: vm.Build):
    chassis(b)
    mount(b)
    gun(b)
    shells(b)
    lamp(b)
    fronts(b)
    sides(b)
    rears(b)
    for i in range(4):
        leg(b, i)
