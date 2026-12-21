"""Rover (Q.U.I.N.N.), Tank (Home): the first explorer, re-plated for war.

Made by Opus 5.6 (Dec 2026): a faceted cream hull with its name on both sides
and Drydock's welded patches; six spoked wheels with steel chevron cleats on
rocker beams, under scalloped yellow guards that carry the glowing tread
armor; a curved dozer blade with hazard stripes, a bolted steel edge and rams;
a jointed mast with a stern pair of camera eyes; a hinged solar deck; a radio
dish; a whip antenna with one pennant for each mission team it outlived; a tow
winch with a real hook; and an auger that comes out of the belly.
"""

import math

import bmesh
import numpy as np
import vm
from vm import Vector, lerp, rot, tr
from voyagers import o6kit as k

INKED = "rgb:FFFFFF+ink"
PLAIN = "rgb:FFFFFF"
METAL = "rgb:FFFFFF+metal"
HULL = "hull+ink"

YELLOW = "C9A738"
DARK = "3B414E"
BLACK = "23262E"
STEEL = "A3ABB6"
IRON = "6C7482"
CREAM = "E4DDCC"
ORANGE = "D8662E"
TEAL = "3E8C86"
OLIVE = "71734A"
GOLD = "C99A3F"

TEAMS = (ORANGE, TEAL, CREAM)  # one color for each mission team it outlived
WHEEL_Y = -.16                 # the axles, in the bogies' space


def tone(h):
    c = tuple(k.srgb(h))
    return lambda co: c


class Pen:
    """Adds painted pieces to one node of the rig."""

    def __init__(self, b, at):
        self.b, self.at, self.bone = b, at, b.bone(at)

    def __call__(self, bm, color, local=None, role=PLAIN, flat=False, ao=True):
        self.b.add(bm, role, self.bone, at=self.at, local=local, ao=ao, flat=flat, color=tone(color) if isinstance(color, str) else color)

    def lit(self, bm, role, local=None, flat=True):
        self.b.add(bm, role, self.bone, at=self.at, local=local, ao=False, flat=flat)

    def bolts(self, spots, r=.012, color=STEEL, local=None):
        self(vm.merge(*[vm.moved(vm.ellipsoid(r, r, r, 5, 3), tr(*p)) for p in spots]), color, local, METAL)


def lying(outline, thick, w=.006):
    """A flat plate from an (x, z) outline, lying level."""
    return vm.moved(vm.slab(outline, thick, w, 1), rot(x=90))


def across(r, h, segs=14, bevel=.006):
    """A round pin along X, centered."""
    return vm.moved(vm.cylinder(r, r, h, segs, bevel), rot(z=90) @ tr(0, -h * .5, 0))


# ---------------------------------------------------------------- wheels

def wheel(b, name, side):
    p = Pen(b, name)
    out = rot(z=-90 * side)  # local +Y points away from the hull
    p(vm.lathe([(.206, -.080), (.222, -.068), (.222, .068), (.210, .080), (.193, .080), (.184, .050), (.178, .004), (.070, .004)], 20), BLACK, out, INKED)
    p(vm.torus(.202, .0085, 18, 3), STEEL, out @ tr(0, .081, 0), METAL)
    cleats, spokes = [], []
    for i in range(13):
        a = 2 * math.pi * (i + .5) / 13
        c, s = math.cos(a), math.sin(a)
        r = .236
        pts = [(x, r * c + s * dz, r * s - c * dz) for x, dz in ((-.083, .030), (0, -.026), (.083, .030))]
        cleats.append(k.sweep(pts, (0, -s, c), [(-.013, -.018), (.013, -.018), (.009, .012), (-.009, .012)]))
    p(vm.merge(*cleats), STEEL, None, METAL, True)
    for i in range(6):
        a = 2 * math.pi * i / 6
        pts = [(math.cos(a + d) * r, .040 + h, math.sin(a + d) * r) for r, d, h in ((.060, 0, .012), (.105, .30, .012), (.150, .38, .006), (.188, .22, .0))]
        spokes.append(k.sweep(pts, (0, 1, 0), [(-.016, -.010), (.016, -.010), (.016, .010), (-.016, .010)]))
    p(vm.merge(*spokes), STEEL, out, METAL, True)
    p(vm.lathe([(.080, .0), (.080, .050), (.066, .066), (.040, .072)], 10), YELLOW, out)


# ---------------------------------------------------------------- running gear

def hump_path(r, step_deg=16):
    """The line of the guards over the three wheels, back to front (z, y)."""
    pts = []
    for n, z in enumerate((-.46, 0, .46)):
        a0, a1 = (-74 if n == 0 else -48), (66 if n == 2 else 48)
        m = max(2, round((a1 - a0) / step_deg))
        for i in range(m + 1):
            a = math.radians(lerp(a0, a1, i / m))
            pts.append((0, WHEEL_Y + r * math.cos(a), z + r * math.sin(a)))
    return pts


def running_gear(b, i, side):
    p = Pen(b, "_bogies[%d]" % i)
    mid = tr(.07 * side, 0, 0)
    lip = [(-.105, 0), (-.105, .020), (.092, .020), (.112, .006), (.122, -.036), (.108, -.036), (.098, 0)]
    lip = [(a * side, h) for a, h in lip]
    p(k.sweep(hump_path(.277), (1, 0, 0), lip), YELLOW, mid, INKED, True)
    # Tread armor: a dark saddle on each guard with three glowing chevrons.
    for z in (-.46, 0, .46):
        def arc(r, a, x=0.0):
            a = math.radians(a)
            return (x, WHEEL_Y + r * math.cos(a), z + r * math.sin(a))
        p(k.sweep([arc(.297, a) for a in (-37, -19, 0, 19, 37)], (1, 0, 0), [(-.080, -.006), (.080, -.006), (.070, .014), (-.070, .014)]), DARK, mid, PLAIN, True)
        for a in (-24, 0, 24):
            t = math.radians(a + 2)
            pts = [arc(.314, a - 6, -.058), arc(.314, a + 5, 0), arc(.314, a - 6, .058)]
            p.lit(k.sweep(pts, (0, -math.sin(t), math.cos(t)), [(-.020, -.006), (.020, -.006), (.015, .008), (-.015, .008)]), "var:_armor_mat", mid)
        p.bolts([arc(.311, a, x) for a in (-34, 34) for x in (-.055, .055)], .010, STEEL, mid)
    # Rocker beams outside the wheels, from hub to hub.
    x = .182 * side
    bar = [(-.017, -.010), (.017, -.010), (.017, .010), (-.017, .010)]
    p(k.bevel(k.sweep([(x, WHEEL_Y, .46), (x, -.080, .335), (x, -.080, .125), (x, WHEEL_Y, 0)], (0, 1, 0), bar), .004), IRON, None, PLAIN, True)
    x2 = .200 * side
    p(k.bevel(k.sweep([(x2, -.078, .23), (x2, -.045, .02), (x2, -.068, -.32), (x2, WHEEL_Y, -.46)], (0, 1, 0), bar), .004), IRON, None, PLAIN, True)
    for z, y, r in ((.46, WHEEL_Y, .040), (0, WHEEL_Y, .040), (-.46, WHEEL_Y, .040)):
        p(across(r, .042, 12, 0), DARK, tr(.186 * side, y, z), PLAIN)
        p.lit(across(.025, .014, 10, 0), "team", tr(.211 * side, y, z), False)
    p(across(.030, .050, 10, 0), YELLOW, tr(.194 * side, -.078, .23), PLAIN)
    p(across(.09, .12, 12, 0), DARK, tr(-.02 * side, .0, 0), PLAIN)
    # Rubber mud flap on its hinge.
    f = Pen(b, "_flaps[%d]" % i)
    f(across(.011, .19, 6, 0), STEEL, None, METAL)
    f(k.block(.178, .200, .014, .004), BLACK, tr(0, -.108, 0), INKED, True)
    f(vm.slab([(-.055, -.02), (0, .025), (.055, -.02), (.055, .012), (0, .057), (-.055, .012)], .006, .001, 1), YELLOW, tr(0, -.120, -.008), PLAIN, True)


# ---------------------------------------------------------------- hull

LETTERS = {  # strokes on a 2 x 4 grid: (x0, y0, x1, y1)
    "Q": [(0, 0, 0, 4), (0, 4, 2, 4), (2, 4, 2, 0), (0, 0, 2, 0), (1.2, 1.1, 2.5, -.5)],
    "U": [(0, 4, 0, 0), (0, 0, 2, 0), (2, 0, 2, 4)],
    "I": [(.0, 0, .0, 4)],
    "N": [(0, 0, 0, 4), (0, 4, 2, 0), (2, 0, 2, 4)],
}


def name_plate(p, side):
    """Its name, painted on the side it is read from."""
    u, bars, x = .0185, [], 0.0
    for ch in "QUINN":
        for x0, y0, x1, y1 in LETTERS[ch]:
            a = math.degrees(math.atan2(y1 - y0, x1 - x0))
            n = math.hypot(x1 - x0, y1 - y0)
            bars.append(vm.moved(k.bar(n * u + .013, .013, .006), tr((x + (x0 + x1) / 2) * u, (y0 + y1) / 2 * u, 0) @ rot(z=a)))
        x += (0 if ch == "I" else 2) + 1.1
        bars.append(vm.moved(k.bar(.013, .013, .006), tr(x * u - .002, 0, 0)))
        x += 1.1
    f = tr(.463 * side, .008, 0) @ rot(y=90 * side) @ tr(-(x - 1.1) * u * .5, 0, 0)
    p(vm.merge(*bars), DARK, f, PLAIN, True)


def patch(p, f, w, h, color, turn=0.0):
    """A plate welded over a hole: four corner bolts and a bead round it."""
    f = f @ rot(z=turn)
    p(k.block(w, h, .016, .004), color, f, PLAIN, True)
    p.bolts([(x * (w * .5 - .018), y * (h * .5 - .018), .008) for x in (-1, 1) for y in (-1, 1)], .009, STEEL, f)


def hull(b):
    p = Pen(b, "_body")
    pts = []
    for s in (-1, 1):
        pts += [(s * .34, -.17, -.54), (s * .34, -.17, .46), (s * .44, -.07, -.60), (s * .44, -.05, .60),
                (s * .46, -.04, -.58), (s * .46, -.03, .50), (s * .46, .125, -.58), (s * .46, .115, .42),
                (s * .42, .170, -.60), (s * .42, .170, .36), (s * .40, .040, .645), (s * .40, .135, -.625), (s * .40, -.09, -.61)]
    b.add(k.shard(pts, .014), HULL, p.bone, at="_body", flat=True)
    for s in (-1, 1):
        name_plate(p, s)
        side = tr(.462 * s, 0, 0) @ rot(y=90 * s)
        # Team light along the belt line, in a dark rail.
        p(k.block(.94, .036, .014, .004), DARK, side @ tr(.09 * s, .100, 0), PLAIN, True)
        p.lit(k.block(.90, .016, .012, .003), "team", side @ tr(.09 * s, .100, .008))
        # Mission badges: three teams, three colors.
        for i, c in enumerate(TEAMS):
            p(vm.cylinder(.031, .027, .014, 12), c, side @ tr((.50 - i * .072) * s, .028, -.003) @ rot(x=90), PLAIN)
        # Corner brackets of the hull.
        p(k.block(.036, .13, .030, .006), DARK, tr(.437 * s, .02, -.606), PLAIN, True)
    patch(p, tr(.463, .030, .375) @ rot(y=90), .15, .10, OLIVE, 5)
    patch(p, tr(-.463, .030, .375) @ rot(y=-90), .14, .10, TEAL, -5)
    
    # Nose: slit headlights in armored boxes either side of a team light bar.
    slope = math.degrees(math.atan2(.130, .285))
    nose = tr(0, .110, .492) @ rot(x=slope)
    p(k.block(.36, .020, .090, .005), DARK, nose, PLAIN, True)
    p.lit(k.block(.32, .016, .034, .004), "team", nose @ tr(0, .012, 0))
    for s in (-1, 1):
        m = nose @ tr(.300 * s, .026, .0)
        p(k.block(.150, .066, .110, .014, (.88, .74)), YELLOW, m, INKED, True)
        p(k.block(.122, .040, .020, .004), BLACK, m @ tr(0, -.002, .050), PLAIN, True)
        p.lit(k.block(.100, .018, .014, .003), "core", m @ tr(0, -.002, .060))

    # Front deck: a dark plate, the crew hatch, sample tubes and grab rails.
    p(lying(k.chamfered(.80, .27, .04), .020), DARK, tr(0, .176, .235), INKED, True)
    m = tr(-.20, .184, .235)
    p(vm.lathe([(.118, .0), (.118, .012), (.098, .028), (.040, .034)], 20), CREAM, m, INKED)
    p(vm.torus(.052, .009, 16, 5), ORANGE, m @ tr(0, .046, 0), PLAIN)
    p(vm.merge(*[vm.moved(k.bar(.10, .010, .012), rot(y=a)) for a in (20, 110)]), ORANGE, m @ tr(0, .046, 0), PLAIN, True)
    p.bolts([(.084 * math.cos(a), .030, .084 * math.sin(a)) for a in [math.pi * i / 4 for i in range(8)]], .008, STEEL, m)
    p(k.block(.26, .030, .070, .006), IRON, tr(.215, .196, .170), PLAIN, True)
    for i in range(5):
        x = .115 + i * .050
        p(vm.cylinder(.016, .016, .062, 8), TEAMS[i % 3], tr(x, .200, .170), PLAIN)
        p(vm.cylinder(.018, .015, .014, 8), STEEL, tr(x, .258, .170), METAL)
    for s in (-1, 1):
        p(vm.tube([(.385 * s, .17, .125), (.390 * s, .235, .145), (.390 * s, .235, .325), (.385 * s, .17, .345)], .011, 6), YELLOW, None, PLAIN)

    # Back: winch cheeks, a finned cooler and two team lights.
    for s in (-1, 1):
        p(vm.slab([(-.10, -.12), (.09, -.12), (.09, .0), (.03, .075), (-.03, .075), (-.10, .0)], .024, .005, 1), YELLOW, tr(.185 * s, .115, -.640) @ rot(y=90), INKED, True)
        p(across(.034, .014, 10, .003), STEEL, tr(.204 * s, .120, -.620), METAL)
        p(k.block(.15, .056, .022, .005), DARK, tr(.325 * s, .055, -.622), PLAIN, True)
        p.lit(k.block(.13, .032, .014, .004), "team", tr(.325 * s, .055, -.634))
        p(k.block(.10, .05, .09, .010), DARK, tr(.38 * s, .180, -.50), PLAIN, True)
    p(vm.merge(*[vm.moved(k.bar(.013, .085, .05), tr(x * .036, 0, 0)) for x in range(-7, 8)]), IRON, tr(0, -.060, -.628), PLAIN, True)
    p(k.block(.60, .022, .062, .005), DARK, tr(0, -.112, -.622), PLAIN, True)
    # Drill housing under the belly.
    p(vm.lathe([(.19, -.02), (.19, -.06), (.17, -.075), (.15, -.075), (.14, -.03)], 16), YELLOW, tr(0, -.13, 0), PLAIN)


def solar_deck(b):
    p = Pen(b, "_panel")
    o = [(.53, -.13), (.53, .28), (.48, .33), (-.48, .33), (-.53, .28), (-.53, -.13), (-.49, -.17), (-.29, -.17), (-.29, -.29), (-.25, -.33), (.25, -.33), (.29, -.29), (.29, -.17), (.49, -.17)]
    p(lying(o, .030, .007), DARK, None, INKED, True)

    def sheen(co):
        t = min(1.0, max(0.0, .5 + co.x * 2.4 + co.z * 3.2))
        a, c = k.srgb("A47B2C"), k.srgb("F0D065")
        return tuple(a + (c - a) * t)
    cells = [(x, z, .234, .148) for x in (-.369, -.123, .123, .369) for z in (.247, .087, -.073)] + [(x, -.243, .262, .128) for x in (-.138, .138)]
    for x, z, w, d in cells:
        p(k.block(w, .012, d, .004), sheen, tr(x, .018, z), PLAIN, True)
    p(vm.merge(*[vm.moved(k.bar(w, .004, .006), tr(x, .025, z)) for x, z, w, d in cells]), DARK, None, PLAIN, True)
    for s in (-1, 1):
        p.lit(k.block(.020, .034, .36, .005), "team", tr(.528 * s, .006, .075))
        p(k.block(.024, .028, .56, .004), IRON, tr(.30 * s, -.024, .03), PLAIN, True)
        p(vm.tube([(.30 * s, -.03, .10), (.30 * s, -.075, .02)], .016, 8), STEEL, None, METAL)
        p.bolts([(.500 * s, .016, .305), (.505 * s, .016, -.145), (.265 * s, .016, -.305)], .010)
    # Foil under the deck, seen when it tips up as a shield.
    p(k.block(.94, .008, .44, .003), GOLD, tr(0, -.018, .08), METAL, True)
    p(across(.028, .50, 12), STEEL, tr(0, -.045, -.02), METAL)


# ---------------------------------------------------------------- blade

def mold(y):
    """How far forward the blade's face is at height y."""
    return .130 + (2.60 if y < -.05 else .75) * (y + .05) ** 2


BLADE_X = [-.60, -.54, -.47, -.36, 0, .36, .47, .54, .60]
BLADE_Y = [-.245, -.195, -.140, -.085, -.01, .07, .145, .195]


def wing(x):
    """How far the ends of the blade sweep forward."""
    return .075 * max(0.0, (abs(x) - .36) / .24) ** 1.5


def face(x, y):
    """The blade's face as its mesh has it: straight between the grid lines."""
    return float(np.interp(y, BLADE_Y, [mold(v) for v in BLADE_Y]) + np.interp(x, BLADE_X, [wing(v) for v in BLADE_X]))


def backed(bm, thick):
    """Closes a sheet that faces +Z with a back, `thick` behind it."""
    r = bmesh.ops.extrude_face_region(bm, geom=list(bm.faces))
    for v in r["geom"]:
        if isinstance(v, bmesh.types.BMVert):
            v.co.z -= thick
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    return bm


def skin(lift, thick=0.0):
    """The blade's face, `lift` in front of it, with a back if it has a thickness."""
    bm = bmesh.new()
    g = [[bm.verts.new((x, y, face(x, y) + lift)) for y in BLADE_Y] for x in BLADE_X]
    for a, c in zip(g, g[1:]):
        for j in range(len(BLADE_Y) - 1):
            bm.faces.new((a[j], c[j], c[j + 1], a[j + 1]))
    return backed(bm, thick) if thick else bm


def stripe(side, i, low=-.172, high=.158, width=.082, lean=.62):
    """One hazard stripe as a thin skin just off the blade's face."""
    bm = skin(.003)
    x0 = .012 + i * .165 - .115
    out = Vector((side, -lean, 0))  # across the stripe, away from the middle
    foot = Vector((side * x0, low, 0))
    cuts = [(foot, -out), (foot + Vector((side * width, 0, 0)), out), (Vector((0, 0, 0)), Vector((-side, 0, 0))),
            (Vector((0, low, 0)), Vector((0, -1, 0))), (Vector((0, high, 0)), Vector((0, 1, 0)))]
    for at, n in cuts:
        bmesh.ops.bisect_plane(bm, geom=list(bm.verts) + list(bm.edges) + list(bm.faces), plane_co=at, plane_no=n, clear_outer=True)
    return backed(bm, .006)


def blade(b):
    p = Pen(b, "_blade")
    ys, xs = BLADE_Y, BLADE_X
    p(skin(.0, .036), YELLOW, None, INKED, True, False)
    # Hazard chevrons: broad stripes that lean out from the middle, cut from
    # a copy of the face so they lie on it exactly.
    p(vm.merge(*[stripe(s, i) for s in (-1, 1) for i in range(4)]), BLACK, None, PLAIN, True, False)
    # The steel cutting edge, bolted on in plates.
    p(k.bevel(k.sweep([(x, -.213, face(x, -.213) + .012) for x in xs], (0, 1, 0), [(-.060, .020), (-.066, .006), (-.040, -.022), (.030, -.022), (.036, .012), (.020, .020)]), .003), STEEL, None, METAL, True)
    for x in (-.36, -.12, .12, .36):
        p(k.bar(.010, .098, .012), BLACK, tr(x, -.228, face(x, -.228) + .030) @ rot(x=24), PLAIN, True)
    p.bolts([(x + d, -.207, face(x + d, -.207) + .030) for x in (-.24, 0, .24) for d in (-.06, .06)] + [(x, -.207, face(x, -.207) + .030) for x in (-.51, -.43, .43, .51)], .013, IRON)
    # Team light along a dark crown rail.
    top = [(x, .195, mold(.195) + wing(x)) for x in xs]
    p(k.bevel(k.sweep([(x, y + .006, z - .014) for x, y, z in top], (0, 1, 0), [(-.014, -.040), (.018, -.040), (.018, .034), (-.014, .034)]), .005), DARK, None, INKED, True)
    p.lit(k.sweep([(x * .95, y + .020, z + .012) for x, y, z in top], (0, .7, .7), [(-.017, -.012), (.017, -.012), (.013, .012), (-.013, .012)]), "team")
    # End plates, ribs, push arms and two rams behind it.
    for s in (-1, 1):
        o = [(mold(y) + wing(.6) + .014, y) for y in ys] + [(mold(.195) - .045 + wing(.6), .205), (mold(-.05) - .062 + wing(.6), .02), (mold(-.05) - .062 + wing(.6), -.12), (mold(-.245) - .062 + wing(.6), -.245)]
        p(vm.slab([(-z, y) for z, y in o], .022, .005, 1), DARK, tr(.606 * s, 0, 0) @ rot(y=90), INKED, True)
        for x in (.12, .36):
            p(k.sweep([(x * s, y, mold(y) - .050) for y in (-.215, -.13, -.05, .06, .17)], (1, 0, 0), [(-.014, -.022), (.014, -.022), (.014, .022), (-.014, .022)]), DARK, None, PLAIN, True)
        p(k.bevel(k.sweep([(.36 * s, -.10, .10), (.36 * s, -.075, -.06), (.33 * s, -.03, -.20)], (1, 0, 0), k.chamfered(.05, .07, .012)), .003), DARK, None, PLAIN, True)
        p(vm.tube([(.22 * s, .09, .125), (.21 * s, .06, .02)], .015, 8), STEEL, None, METAL)
        p(vm.tube([(.212 * s, .065, .035), (.20 * s, .015, -.12)], .028, 10), YELLOW, None, PLAIN)


# ---------------------------------------------------------------- mast and eyes

def mast(b):
    p = Pen(b, "_mast")
    p(vm.lathe([(.090, -.03), (.090, .012), (.070, .034), (.060, .060)], 16), YELLOW, None, INKED)
    p.bolts([(.076 * math.cos(a), .020, .076 * math.sin(a)) for a in [math.pi * i / 3 for i in range(6)]], .009)
    p(vm.loft([(.03, .044, .044, 3.4), (.10, .040, .040, 3.4), (.30, .034, .034, 3.4), (.36, .038, .038, 3.4)], 12, cap0=0, cap1=0), DARK, None, INKED)
    p(across(.052, .116, 16, .010), YELLOW, tr(0, .385, 0), INKED)
    p(across(.026, .130, 10, .004), STEEL, tr(0, .385, 0), METAL)
    p(vm.loft([(.41, .036, .036, 3.2), (.47, .032, .032, 3.2), (.66, .029, .029, 3.2), (.70, .034, .034, 3.2)], 12, cap0=0, cap1=0), CREAM, None, INKED)
    for y in (.17, .56):
        p(vm.band(y - .012, y + .012, .046 if y < .3 else .039, .046 if y < .3 else .039, 3.2, .010, 12), GOLD, None, PLAIN)
    # Data cable: out of the deck, clipped to both arms, up to the neck.
    p(vm.tube([(-.10, -.02, -.02), (-.095, .05, -.03), (-.055, .13, -.045), (-.045, .28, -.050), (-.070, .385, -.075), (-.040, .50, -.045), (-.032, .63, -.040), (-.010, .71, -.030)], .011, 6), ORANGE, None, PLAIN)


def head(b):
    p = Pen(b, "head")
    p(vm.lathe([(.034, -.13), (.044, -.105), (.044, -.08)], 12), DARK, None, PLAIN)
    pts = []
    for s in (-1, 1):
        pts += [(s * .185, y, z) for y, z in ((.040, .070), (-.045, .070), (.050, -.070), (-.040, -.080))]
        pts += [(s * .150, y, z) for y, z in ((.082, .055), (-.085, .060), (.078, -.095), (-.070, -.105))]
    b.add(k.shard(pts, .009), HULL, p.bone, at="head", flat=True)
    for s in (-1, 1):
        m = tr(.092 * s, -.004, .060) @ rot(x=90)
        p(vm.lathe([(.078, .0), (.080, .060), (.086, .078), (.086, .098), (.072, .099), (.066, .070)], 20), DARK, m, INKED)
        p(vm.torus(.070, .007, 18, 4), GOLD, m @ tr(0, .096, 0), METAL)
        # An eye: a bright iris round a dark pupil, with a glint.
        p.lit(vm.lathe([(.067, .066), (.064, .080), (.034, .086)], 18), "core", m, False)
        p(vm.lathe([(.037, .084), (.034, .091), (.010, .094)], 14), "14161C", m, PLAIN, ao=False)
        p.lit(vm.ellipsoid(.010, .005, .010, 8, 5), "core", m @ tr(.012, .094, -.013), False)
        # Sun shades: low toward the nose, so it looks stern.
        p(k.bevel(k.sweep([(-.098, -.018, 0), (-.060, .000, 0), (.060, .000, 0), (.098, -.018, 0)], (0, 0, 1), [(-.100, -.009), (.100, -.009), (.100, .009), (-.100, .009)]), .004),
          YELLOW, tr(.098 * s, .098, .080) @ rot(z=11 * s) @ rot(x=7), INKED, True)
        # Side pods.
        p(k.block(.030, .085, .110, .010), DARK, tr(.194 * s, -.002, -.012), PLAIN, True)
        p.lit(k.block(.010, .040, .064, .003), "team", tr(.211 * s, -.002, -.012))
    # Laser on its right cheek, a stub aerial on the left, cooling fins behind.
    p(vm.cylinder(.020, .020, .13, 10, .004), IRON, tr(-.194, -.058, -.030) @ rot(x=90), PLAIN)
    p(vm.cylinder(.012, .012, .010, 8, .002), ORANGE, tr(-.194, -.058, .100) @ rot(x=90), PLAIN)
    p(vm.tube([(.150, .07, -.060), (.158, .165, -.075)], .007, 5), STEEL, None, METAL)
    p(vm.ellipsoid(.013, .013, .013, 8, 6), ORANGE, tr(.158, .168, -.075), PLAIN)
    p(vm.merge(*[vm.moved(k.bar(.012, .095, .040), tr(x * .036, 0, 0)) for x in range(-3, 4)]), IRON, tr(0, .002, -.100), PLAIN, True)
    p.lit(k.block(.085, .018, .055, .004), "team", tr(0, .088, -.050))


# ---------------------------------------------------------------- radio

def radio(b):
    p = Pen(b, "_antenna")
    p(vm.lathe([(.040, .02), (.040, .040), (.022, .052)], 12), YELLOW, None, PLAIN)
    for i in range(3):
        p(vm.torus(.019, .007, 8, 4), STEEL, tr(0, .062 + i * .018, 0), METAL)
    p(vm.tube([(0, .05, 0), (0, .20, 0), (0, .50, 0), (0, .68, -.012)], .008, 6, [.012, .010, .007, .005]), BLACK, None, INKED)
    p.lit(vm.ellipsoid(.024, .024, .024, 10, 8), "core", tr(0, .70, -.014), False)
    f = Pen(b, "_pennants")
    for i, c in enumerate(TEAMS):
        y, n = .085 - i * .092, .215 - i * .022
        g = []
        for u in range(6):
            t = u / 5
            h = lerp(.040, .012, t)
            g.append([(.018 * math.sin(t * 5.2 + i) * t, y - .02 * t + h * q, -.004 - n * t) for q in (1, 0, -1)])
        a, back = k.shell(g, .005)
        f(vm.merge(a, back), c, None, PLAIN)
        f(vm.cylinder(.013, .013, .060, 5), STEEL, tr(0, y - .030, 0), METAL)

    d = Pen(b, "_dish")
    d(vm.lathe([(.046, .02), (.046, .042), (.024, .056), (.022, .120)], 12), DARK, None, PLAIN)
    d(across(.026, .070, 12, .004), YELLOW, tr(0, .130, 0), PLAIN)
    m = tr(0, .150, 0) @ rot(x=26, z=-16)
    d(vm.lathe([(.030, .0), (.090, .016), (.145, .048), (.172, .082), (.166, .090), (.135, .062), (.080, .034), (.020, .022)], 20), CREAM, m, INKED)
    d(vm.torus(.170, .007, 20, 4), YELLOW, m @ tr(0, .086, 0), PLAIN)
    d(vm.merge(*[vm.tube([(.130 * math.cos(a), .060, .130 * math.sin(a)), (.010 * math.cos(a), .150, .010 * math.sin(a))], .006, 5) for a in (.5, 2.6, 4.7)]), DARK, m, PLAIN)
    d(vm.cylinder(.020, .026, .034, 10, .004), ORANGE, m @ tr(0, .134, 0), PLAIN)


# ---------------------------------------------------------------- winch and drill

def winch(b):
    p = Pen(b, "_winch")
    coil = [(.060, -.135), (.104, -.135), (.104, -.120)]
    for i in range(5):
        y = -.115 + i * .049
        coil += [(.076, y), (.092, y + .015), (.092, y + .030)]
    coil += [(.104, .120), (.104, .135), (.060, .135)]
    p(vm.lathe(coil, 14), IRON, rot(z=90), INKED)
    p(vm.lathe([(.040, .0), (.040, .16), (.028, .165)], 10), YELLOW, rot(z=90) @ tr(0, -.0825, 0), PLAIN)
    for s in (-1, 1):
        p(k.bevel(k.sweep([(.118 * s, .0, .0), (.095 * s, .105, -.150), (.034 * s, .030, -.330)], (1, 0, 0), [(-.014, -.028), (.014, -.028), (.014, .028), (-.014, .028)]), .005), YELLOW, None, INKED, True)
    p(k.block(.19, .024, .036, .005), DARK, tr(0, .100, -.150) @ rot(x=-12), PLAIN, True)
    p(across(.036, .034, 14), STEEL, tr(0, .036, -.335), METAL)
    p(across(.016, .104, 8, .003), DARK, tr(0, .036, -.335), PLAIN)
    p(vm.tube([(0, .088, -.02), (0, .076, -.18), (0, .066, -.32), (0, .046, -.366), (0, .02, -.368)], .009, 6), STEEL, None, METAL)

    h = Pen(b, "_hook")
    h.lit(vm.moved(vm.torus(.030, .010, 14, 5), rot(z=90)), "core", tr(0, -.010, 0), False)
    h(vm.lathe([(.014, -.080), (.026, -.070), (.026, -.045), (.012, -.036)], 10), YELLOW, None, PLAIN)
    pts, rr = [(0, -.075, 0)], [.015]
    for i in range(8):
        a = math.radians(100 + i * 36)
        pts.append((0, -.140 + .048 * math.sin(a), -.006 + .048 * math.cos(a)))
        rr.append((.017, .019, .022, .023, .022, .019, .013, .005)[i])
    h(vm.tube(pts, .02, 8, rr), STEEL, None, "rgb:FFFFFF+metal+ink")
    h(vm.tube([(0, -.092, -.002), (0, -.122, .040)], .007, 5), ORANGE, None, PLAIN)


def auger(turns, r0, r1, y0, y1, core=.6, steps=42):
    """A screw flight round Y: a thin wedge winding from r0 at y0 to r1 at y1."""
    bm, loops = bmesh.new(), []
    for i in range(steps + 1):
        t = i / steps
        a, y, r = t * turns * 2 * math.pi, lerp(y0, y1, t), lerp(r0, r1, t)
        c, s = math.cos(a), math.sin(a)
        loops.append([bm.verts.new((q * c, y + h, q * s)) for q, h in ((r * core, .022), (r, .004), (r, -.004), (r * core, -.012))])
    for m, n in zip(loops, loops[1:]):
        for i in range(4):
            j = (i + 1) % 4
            bm.faces.new((m[i], m[j], n[j], n[i]))
    bm.faces.new(loops[0])
    bm.faces.new(loops[-1])
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    return bm


def drill(b):
    p = Pen(b, "_drill_bit")  # no ink: hidden, the outline would leave a black dot
    p(vm.lathe([(.050, .36), (.050, .03), (.120, .020), (.120, -.030), (.095, -.045), (.030, -.44), (.004, -.50)], 14), IRON, None, PLAIN)
    p(auger(4, .165, .045, -.045, -.43), YELLOW, None, PLAIN, True)
    p(vm.merge(*[vm.moved(k.block(.020, .050, .030, .004), rot(y=a) @ tr(.026, -.435, 0) @ rot(z=20)) for a in (0, 120, 240)]), STEEL, None, METAL, True)


def build(b: vm.Build):
    b.keep_part("_cable")  # the tow line, stretched by the model
    hull(b)
    solar_deck(b)
    for i, side in ((0, -1.0), (1, 1.0)):
        running_gear(b, i, side)
        for j in range(3):
            wheel(b, "_wheels[%d]" % (i * 3 + j), side)
    blade(b)
    mast(b)
    head(b)
    radio(b)
    winch(b)
    drill(b)
