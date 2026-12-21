"""Drydock, Tank (Kestrel industry): a shipyard repair rig that walked off
its berth.

Made by Opus 5.6 (Dec 2026): a yellow gantry of channel beams with team light
running down their webs, bolted round an olive hull; a rivet forge in its
chest with racks of brass rivets, its name on the header beam and a hazard
apron below; a crane cab for a head, with a split window, wipers and a roof
rail; a lit turntable for a waist; hydraulic arms with a tow clamp on the
left and a rivet welder on the right; a jib crane and two cable drums on its
back; and feet that still wear the deck plates it tore them out of. The tags
on its side are from ships it has patched, one color for each crew.
"""

import math

import bmesh
import vm
from vm import Vector, lerp, rot, tr
from voyagers import o6kit as k

INKED = "rgb:FFFFFF+ink"
PLAIN = "rgb:FFFFFF"
METAL = "rgb:FFFFFF+metal"
HULL = "hull+ink"
CREAM = "paint2+ink"

YELLOW = "E3B52C"
SUN = "D9AB28"  # the same paint on pieces that skip the baked shade
OLIVE = "6A6B3E"
DARK = "33342A"
BLACK = "1D1E18"
STEEL = "A9ACA2"
IRON = "62645A"
BONE = "DDD4BA"
BRASS = "E0A64A"
COPPER = "C56A33"
RUST = "A9522B"
TEAL = "3E8C86"
RED = "B63A2C"

KNEE, ANKLE, ELBOW = -.42, -.77, -.30


def tone(h):
    c = tuple(k.srgb(h))
    return lambda co: c


class Pen:
    """Adds painted pieces to one node of the rig, moving with `w` (that node
    unless another weight rule is given)."""

    def __init__(self, b, at, w=None):
        self.b, self.at, self.w = b, at, b.bone(at) if w is None else w

    def __call__(self, bm, color, local=None, role=PLAIN, flat=False, ao=True):
        self.b.add(bm, role, self.w, at=self.at, local=local, ao=ao, flat=flat, color=tone(color) if isinstance(color, str) else color)

    def paint(self, bm, role, local=None, flat=True):
        self.b.add(bm, role, self.w, at=self.at, local=local, flat=flat)

    def lit(self, bm, role, local=None, flat=True):
        self.b.add(bm, role, self.w, at=self.at, local=local, ao=False, flat=flat)

    def bolts(self, spots, r=.012, color=STEEL, local=None):
        self(vm.merge(*[vm.moved(vm.ellipsoid(r, r, r, 5, 3), tr(*p)) for p in spots]), color, local, METAL)


def cyl(r0, r1, h, segs=14, bevel=0.0):
    """Along +Y from 0 to h, like vm.cylinder but with fewer rings."""
    e = [(r0, 0), (r1, h)] if bevel <= 0 else [(r0 - bevel, 0), (r0, bevel), (r1, h - bevel), (r1 - bevel, h)]
    rings = [[(r * math.cos(2 * math.pi * i / segs), y, r * math.sin(2 * math.pi * i / segs)) for i in range(segs)] for r, y in e]
    bm = bmesh.new()
    loops = [[bm.verts.new(v) for v in q] for q in rings]
    for a, c in zip(loops, loops[1:]):
        for i in range(segs):
            bm.faces.new((a[i], a[(i + 1) % segs], c[(i + 1) % segs], c[i]))
    bm.faces.new(loops[0])
    bm.faces.new(loops[-1])
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    return bm


def across(r, h, segs=14, bevel=.006):
    """A round pin along X, centered."""
    return vm.moved(cyl(r, r, h, segs, bevel), rot(z=90) @ tr(0, -h * .5, 0))


def box(rows, w=.008, cut=.22):
    """A bevelled eight-sided housing down Y: rows of (y, width, depth[, z])."""
    secs = [k.chamfered(r[1], r[2], min(r[1], r[2]) * cut) for r in rows]
    return k.bevel(k.sweep([(0, r[0], r[3] if len(r) > 3 else 0) for r in rows], (1, 0, 0), secs), w)


def clip(poly, x0, x1, y0, y1):
    """A convex outline cut to a rectangle."""
    for axis, lim, sign in ((0, x0, 1), (0, x1, -1), (1, y0, 1), (1, y1, -1)):
        out = []
        for i, p in enumerate(poly):
            q = poly[(i + 1) % len(poly)]
            a, c = (p[axis] - lim) * sign, (q[axis] - lim) * sign
            if a >= 0:
                out.append(p)
            if a * c < 0:
                t = a / (a - c)
                out.append((lerp(p[0], q[0], t), lerp(p[1], q[1], t)))
        poly = out
        if len(poly) < 3:
            return []
    return poly


def hazard(w, h, pitch, lean=1.0, thick=.008):
    """Black hazard stripes for a w x h plate (centered, facing +Z)."""
    out, n = [], int((w + h * lean) / pitch) + 2
    for i in range(-n, n):
        x = i * pitch
        o = clip([(x, -h / 2), (x + pitch * .5, -h / 2), (x + pitch * .5 + h * lean, h / 2), (x + h * lean, h / 2)], -w / 2, w / 2, -h / 2, h / 2)
        if o:
            out.append(vm.slab(o, thick, 0))
    return vm.merge(*out)


def ram(p_out, p_in, a, c, r=.020, share=.55):
    """A hydraulic ram from a to c: the dark cylinder and the steel rod."""
    a, c = Vector(a), Vector(c)
    m = a.lerp(c, share)
    p_out(vm.tube([a, m], r, 7), DARK)
    p_out(vm.tube([m - (c - a) * .06, m + (c - a) * .02], r * 1.25, 7), YELLOW)
    p_in(vm.tube([a.lerp(c, share - .1), c], r * .55, 6), STEEL, None, METAL)


LETTERS = {  # strokes on a 2 x 4 grid: (x0, y0, x1, y1)
    "D": [(0, 0, 0, 4), (0, 4, 1.3, 4), (1.3, 4, 2, 3), (2, 3, 2, 1), (2, 1, 1.3, 0), (0, 0, 1.3, 0)],
    "R": [(0, 0, 0, 4), (0, 4, 2, 4), (2, 4, 2, 2), (0, 2, 2, 2), (.9, 2, 2, 0)],
    "Y": [(0, 4, 1, 2), (2, 4, 1, 2), (1, 2, 1, 0)],
    "O": [(0, 0, 0, 4), (0, 4, 2, 4), (2, 4, 2, 0), (0, 0, 2, 0)],
    "C": [(0, 0, 0, 4), (0, 4, 2, 4), (0, 0, 2, 0)],
    "K": [(0, 0, 0, 4), (0, 1.7, 2, 4), (.6, 2.3, 2, 0)],
}


def lettering(text, ux, uy, w, thick=.006):
    """Stencil letters, centered, facing +Z."""
    bars, x = [], 0.0
    for ch in text:
        for x0, y0, x1, y1 in LETTERS[ch]:
            dx, dy = (x1 - x0) * ux, (y1 - y0) * uy
            bars.append(vm.moved(k.bar(math.hypot(dx, dy) + w * .8, w, thick),
                                 tr((x + (x0 + x1) / 2) * ux, ((y0 + y1) / 2 - 2) * uy, 0) @ rot(z=math.degrees(math.atan2(dy, dx)))))
        x += 3.2
    return vm.moved(vm.merge(*bars), tr(-(x - 1.2) * ux * .5, 0, 0))


# ---------------------------------------------------------------- gantry

def channel(s, face):
    """A corner beam's section: a channel open to the front (face 1) or back."""
    w, d, t, web = .047, .044, .021, -.004
    o = [(-w, -d), (w, -d), (w, d), (w - t, d), (w - t, web), (-w + t, web), (-w + t, d), (-w, d)]
    return [(a, -f * face) for a, f in (o if face < 0 else reversed(o))]


def gantry(b):
    p = Pen(b, "torso")
    X, Z = .345, .238
    for s in (-1, 1):
        for f in (-1, 1):
            at = tr(X * s, 0, Z * f)
            p(k.bevel(k.sweep([(0, .045, 0), (0, .725, 0)], (1, 0, 0), channel(s, f)), .005), SUN, at, INKED, True, False)
            # Team light down the web of every beam.
            p.lit(k.block(.030, .30, .016, .004), "team", at @ tr(0, .335, .012 * f))
            for y in (.150, .520):
                p(k.block(.108, .052, .104, .008), DARK, at @ tr(0, y, 0), PLAIN, True)
                p.bolts([(x, y, .054 * f) for x in (-.034, .034)], .010, STEEL, at)
            p(k.block(.112, .034, .108, .008), DARK, at @ tr(0, .735, 0), INKED, True)
            p(k.block(.116, .046, .112, .010), DARK, at @ tr(0, .040, 0), INKED, True)
        # Side frames: a top beam that carries the shoulder, and a crossed brace.
        p(k.block(.066, .090, .40, .008), YELLOW, tr(X * s, .635, 0), INKED, True)
        p(k.block(.052, .046, .40, .006), IRON, tr(X * s, .070, 0), PLAIN, True)
        for a in (-1, 1):
            p(k.sweep([(.352 * s, .115, -.19 * a), (.352 * s, .590, .19 * a)], (1, 0, 0), [(-.008, -.017), (.008, -.017), (.008, .017), (-.008, .017)]), IRON, None, PLAIN, True)
        p(across(.052, .040, 8, .004), YELLOW, tr(.356 * s, .352, 0), PLAIN, True)
        p.bolts([(.382 * s, .352, 0)], .018)
    # Header beams, front and back; the front one has its name on it.
    for f in (-1, 1):
        p(k.block(.60, .098, .062, .008), SUN, tr(0, .612, .240 * f), INKED, True, False)
        p(k.block(.60, .048, .054, .008), IRON, tr(0, .066, .236 * f), PLAIN, True)
    p(lettering("DRYDOCK", .0225, .0150, .0140), BLACK, tr(0, .612, .272), PLAIN, True)
    p.bolts([(x, .612, .272) for x in (-.275, .275)], .013)
    p(hazard(.52, .085, .105), BLACK, tr(0, .612, -.271), PLAIN, True)


# ---------------------------------------------------------------- hull

def hull(b):
    p = Pen(b, "torso")
    p.paint(box([(.075, .46, .30, .02), (.130, .59, .37, .018), (.640, .60, .37, .018), (.715, .47, .30, .03)], .014, .20), HULL)
    # Hazard apron, hung on two hooks.
    a = tr(0, .200, .232) @ rot(x=-3)
    p(k.plate(k.chamfered(.565, .200, .026), .026, .006), SUN, a, INKED, True, False)
    p(hazard(.520, .160, .118, .8), BLACK, a @ tr(0, 0, .011), PLAIN, True)
    p.bolts([(x, y, .015) for x in (-.262, .262) for y in (-.076, .076)], .012, STEEL, a)
    # Rivet forge: an iron ring, a barred door with the fire behind it.
    g = tr(0, .438, .206)
    p(k.block(.575, .205, .024, .008), "54562F", g, PLAIN, True, False)
    m = g @ rot(x=90)
    p(vm.lathe([(.104, .0), (.104, .034), (.092, .046), (.078, .046), (.074, .022)], 18, True, False), IRON, m, INKED)
    p(cyl(.078, .078, .016, 18), "E2571E", m @ tr(0, .008, 0), PLAIN, False, False)
    p.lit(cyl(.046, .046, .010, 14), "tint", m @ tr(0, .018, 0))
    for i in range(4):
        x = -.042 + i * .028
        p(k.bar(.012, 2 * math.sqrt(.080 ** 2 - x * x), .014), BLACK, g @ tr(x, 0, .038), PLAIN, True)
    p(k.bar(.150, .014, .014), BLACK, g @ tr(0, 0, .044), PLAIN, True)
    p.bolts([(.097 * math.cos(t), .097 * math.sin(t), .044) for t in [math.pi * (i + .5) / 4 for i in range(8)]], .009, STEEL, g)
    # Racks of brass rivets either side of it.
    for s in (-1, 1):
        r = g @ tr(.198 * s, 0, .014)
        p(k.block(.140, .172, .014, .004), BLACK, r, PLAIN, True)
        p(vm.merge(*[vm.moved(vm.ellipsoid(.0175, .0175, .014, 6, 3), tr(x * .042, y * .040, .010)) for x in (-1, 0, 1) for y in (-1.5, -.5, .5, 1.5)]), BRASS, r, METAL, False, False)
        p(k.bar(.150, .010, .012), STEEL, r @ tr(0, .0, .016), METAL, True)
    # Plates it welded over its own holes.
    for f, w, h, c in ((tr(-.306, .50, -.085) @ rot(y=-90, z=0), .13, .11, RUST), (tr(.306, .47, .07) @ rot(y=90), .12, .14, TEAL)):
        p(k.block(w, h, .014, .004), c, f, PLAIN, True)
    # Collar the cab turns on.
    p(vm.lathe([(.185, .0), (.185, .030), (.165, .044), (.165, .062)], 18), DARK, tr(0, .690, .055), INKED)


def back(b):
    p = Pen(b, "torso")
    # Radiator between the lower beams, with its fan of fins.
    p(k.block(.565, .245, .100, .012), DARK, tr(0, .215, -.205), INKED, True)
    p(vm.merge(*[vm.moved(k.bar(.014, .190, .030), tr(x * .038, 0, 0)) for x in range(-6, 7)]), IRON, tr(0, .215, -.262), PLAIN, True)
    p(k.block(.52, .020, .042, .004), YELLOW, tr(0, .215, -.264), PLAIN, True)
    # Axle for the two cable drums.
    for x in (-.292, -.092, .092, .292):
        p(k.plate([(-.030, -.055), (.105, -.030), (.120, 0), (.105, .030), (-.030, .055)], .022, .004), YELLOW if abs(x) < .1 else IRON,
          tr(x, .50, -.205) @ rot(y=90), PLAIN, True)
    p(across(.024, .64, 10, .004), STEEL, tr(0, .50, -.300), METAL)
    # Jib crane: two cheeks bent back over the drums, rungs and a sheave.
    path = [(.24, -.215), (.40, -.225), (.80, -.235), (.93, -.290), (1.005, -.400), (1.015, -.515)]
    for s in (-1, 1):
        w = [.056, .048, .036, .032, .029, .025]
        pts = [(s * lerp(.062, .030, i / 5), y, z) for i, (y, z) in enumerate(path)]
        p(k.bevel(k.sweep(pts, (1, 0, 0), [[(-.010, -e), (.010, -e), (.010, e), (-.010, e)] for e in w]), .003), YELLOW, None, INKED, True)
    for i in range(5):
        y = .62 + i * .062
        p(across(.011, .10, 6, 0), IRON, tr(0, y, -.232), PLAIN)
    p(across(.050, .034, 14, .008), IRON, tr(0, 1.0, -.500), METAL)
    p(across(.018, .100, 8, .003), STEEL, tr(0, 1.0, -.500), METAL)
    p(vm.tube([(0, .52, -.250), (0, .80, -.262), (0, .97, -.360), (0, 1.045, -.44), (0, 1.050, -.500)], .009, 5), BLACK)
    # Exhaust stack with a sooty lip and a rain cap.
    e = tr(-.262, .640, -.292)
    p(vm.tube([(-.225, .60, -.20), (-.255, .62, -.27), (-.262, .67, -.292)], .036, 8), IRON)
    p(vm.lathe([(.034, .0), (.046, .020), (.046, .160), (.034, .180), (.034, .260), (.040, .275), (.028, .275), (.026, .250)], 12), STEEL, e, "rgb:FFFFFF+metal+ink")
    p(vm.lathe([(.049, .045), (.049, .135)], 12, False, False), IRON, e, PLAIN)
    p(vm.moved(cyl(.042, .042, .010, 12), rot(x=-38)), DARK, e @ tr(0, .292, -.014), PLAIN)
    # A fire bottle on the other side, for the welding.
    f = tr(.268, .660, -.285)
    p(vm.lathe([(.034, -.02), (.044, .0), (.044, .115), (.030, .145), (.015, .152), (.015, .172)], 12), RED, f, INKED)
    p(vm.band(.040, .062, .050, .050, 2, .010, 12), STEEL, f, METAL)
    p(k.block(.020, .018, .070, .003), BLACK, f @ tr(0, .180, .010), PLAIN, True)


def drum(b, i):
    """A cable drum: two flanges, five holes in each, and wound copper cable."""
    p = Pen(b, "_spools[%d]" % i)
    side = rot(z=90)
    for s in (-1, 1):
        m = side @ tr(0, .047 * s, 0)
        p(cyl(.127, .127, .018, 18, .004), DARK, m @ tr(0, -.009, 0), INKED, True)
        p(vm.torus(.119, .0085, 18, 3), YELLOW, side @ tr(0, .057 * s, 0), PLAIN)
        for j in range(5):
            a = 2 * math.pi * (j + .5 * (s > 0)) / 5
            p(cyl(.019, .019, .004, 6), BONE, side @ tr(.078 * math.cos(a), .056 * s - .002, .078 * math.sin(a)), PLAIN)
        p(cyl(.034, .030, .016, 7), YELLOW, side @ tr(0, .062 * s - .008, 0), PLAIN, True)
    prof = []
    for j in range(5):
        y = -.036 + j * .018
        prof += [(.090, y - .009), (.104, y)]
    p(vm.lathe(prof + [(.090, .045)], 14, False, False), COPPER, side, METAL)


# ---------------------------------------------------------------- waist and swinging things

def waist(b):
    p, t = Pen(b, "hips"), Pen(b, "torso")
    # Turntable: a bolted iron ring under the hull, turning on a lit bearing.
    t(cyl(.262, .262, .034, 20, .007), IRON, tr(0, .014, .006), INKED, True)
    t.bolts([(.264 * math.sin(a), .031, .006 + .264 * math.cos(a)) for a in [math.pi * i / 6 for i in range(12)]], .013)
    p.lit(vm.band(-.034, .006, .250, .250, 2, .03, 20), "team", tr(0, .0, .006), False)
    p(box([(-.165, .40, .26), (-.110, .52, .34), (-.045, .52, .36), (-.030, .46, .32)], .010), DARK, None, INKED, True)
    for s in (-1, 1):
        p(k.block(.024, .10, .20, .008), YELLOW, tr(.268 * s, -.090, 0), PLAIN, True)
    # Front plate with a tow eye.
    p.paint(k.plate([(-.075, -.115), (.075, -.115), (.115, -.040), (.115, .055), (-.115, .055), (-.115, -.040)], .036, .009), HULL, tr(0, -.090, .188))
    p(vm.moved(vm.torus(.032, .012, 12, 5), rot(x=90)), YELLOW, tr(0, -.115, .216), PLAIN)
    p.bolts([(x, -.058, .206) for x in (-.085, .085)], .012)


def curtain(b, legs):
    """The canvas welding curtain: hangs on a rail, leans with the legs."""
    c = b.bone("_curtain")

    def rule(co):
        g = vm.smoothstep(-.08, -.36, co[1]) * .45
        left = vm.smoothstep(-.10, .10, co[0])
        return {c: 1 - g, legs[0]: g * left, legs[1]: g * (1 - left)}
    p = Pen(b, "_curtain", rule)

    def at(u, v, off=0.0):
        return (u * (.215 + .020 * v), -.010 - .355 * v - .012 * math.cos(u * 6) * v, -.020 - .060 * v - .020 * (.3 + v) * math.cos(u * 10.5) + .05 * u * u - off)
    rows = [[at(lerp(-1, 1, i / 14), j / 4) for j in range(5)] for i in range(15)]
    out, lining = k.shell(rows, .012)
    p(out, k.fade("7E3A20", "C0602F", -.36, -.05, 1), None, INKED)
    p(lining, "6B3420")
    for v in (.88,):
        p(vm.tube([at(lerp(-.98, .98, i / 14), v, .004) for i in range(15)], .009, 4), YELLOW)
    q = Pen(b, "_curtain")
    q(across(.014, .44, 8, .003), STEEL, tr(0, .002, -.030), METAL)
    for i in range(5):
        x = -.18 + i * .09
        q(k.block(.022, .044, .044, .004), BLACK, tr(x, -.008, -.034), PLAIN, True)


def tags(b):
    """Tags from ships it has patched, on a ring at its side."""
    p = Pen(b, "_tags")
    p(vm.moved(vm.torus(.026, .006, 12, 4), rot(x=90)), STEEL, tr(0, -.018, 0), METAL)
    o = [(-.027, -.105), (.027, -.105), (.027, -.022), (.012, 0), (-.012, 0), (-.027, -.022)]
    for i, (c, a, z) in enumerate(((BONE, -26, .0), (TEAL, 20, .008), ("D8662E", -5, .016))):
        m = tr(0, -.036, z) @ rot(z=a)
        p(vm.slab(o, .007, 0), c, m, INKED, True)
        p(k.bar(.034, .008, .004), BLACK, m @ tr(0, -.055, .0045), PLAIN, True)
        p(k.bar(.034, .008, .004), BLACK, m @ tr(0, -.075, .0045), PLAIN, True)


def hook(b):
    p = Pen(b, "_hook")
    for x in (-.012, .012):
        p(vm.tube([(x, .0, -.048), (x, -.150, -.020)], .006, 5), BLACK)
    m = tr(0, 0, -.020)
    p(k.bevel(k.sweep([(0, -.135, 0), (0, -.165, 0), (0, -.215, 0), (0, -.240, 0)], (1, 0, 0), [k.chamfered(a, a * .8, .010) for a in (.052, .080, .080, .046)]), .004), YELLOW, m, INKED, True)
    p(hazard(.076, .046, .034), BLACK, m @ tr(0, -.190, -.033), PLAIN, True)
    pts, radii = [(0, -.235, 0), (0, -.262, 0)], [.013, .013]
    for i in range(8):
        a = math.radians(lerp(62, -205, i / 7))
        pts.append((0, -.318 + .046 * math.sin(a), .046 * math.cos(a) - .016))
        radii.append(lerp(.016, .019, i / 4) if i < 4 else lerp(.019, .007, (i - 4) / 3))
    p(vm.tube(pts, .016, 8, radii), STEEL, m, "rgb:FFFFFF+metal+ink")


# ---------------------------------------------------------------- legs

def leg(b, name, side):
    thigh, shin = b.leg(name, KNEE, ANKLE)
    t, s = Pen(b, name, thigh), Pen(b, name, shin)
    # Thigh: an iron strut in an olive housing, on a big hip pin.
    t(vm.loft([(-.02, .085, .085, 2.4), (-.20, .080, .080, 2.4), (KNEE, .070, .070, 2.4)], 8, cap0=.5, cap1=.3), DARK)
    t.paint(box([(-.070, .185, .205), (-.115, .235, .255), (-.260, .225, .245), (-.325, .175, .195)], .010), HULL)
    t(across(.070, .050, 14, .010), YELLOW, tr(.120 * side, -.150, 0), INKED)
    t.bolts([(.146 * side, -.150 + .040 * math.sin(a), .040 * math.cos(a)) for a in [math.pi * i / 2.5 for i in range(5)]], .010)
    t(k.block(.120, .090, .016, .005), DARK, tr(0, -.180, .124), PLAIN, True)
    for i in range(3):
        t(k.bar(.090, .012, .012), IRON, tr(0, -.156 - i * .024, .131), PLAIN, True)
    # Knee: a pin and a yellow cup.
    kp = Pen(b, name, vm.split(thigh, shin, KNEE, .05))
    kp(across(.062, .235, 14, .010), IRON, tr(0, KNEE, 0), METAL)
    kp(across(.034, .258, 8, .004), BRASS, tr(0, KNEE, 0), METAL)
    cup = k.slate([(-.075, -.085), (.075, -.085), (.108, -.010), (.095, .075), (.040, .100), (-.040, .100), (-.095, .075), (-.108, -.010)], .058, 0, None, .68)
    kp(k.shard(cup, .007), YELLOW, tr(0, KNEE + .005, .092), INKED, True)
    kp.bolts([(x, KNEE + .015, .148) for x in (-.038, .038)], .013, DARK)
    # Shin: flared, with a cream band of livery and side vents.
    s(vm.loft([(KNEE, .066, .066, 2.4), (-.56, .070, .070, 2.4), (ANKLE, .075, .080, 2.4)], 8, cap0=None, cap1=None), DARK)
    s.paint(box([(-.490, .180, .190), (-.525, .225, .235), (-.700, .270, .285), (-.735, .235, .255)], .010), HULL)
    s.paint(box([(-.600, .260, .272), (-.655, .276, .290)], .004), CREAM)
    s.lit(k.block(.100, .020, .012, .003), "team", tr(0, -.627, .146))
    for f in (-1, 1):
        s.lit(k.block(.012, .020, .100, .003), "team", tr(.139 * f, -.627, 0)) if f == side else None
    ram(t, s, (0, -.215, -.150), (0, -.640, -.165), .026, .50)
    t(k.block(.060, .050, .060, .008), DARK, tr(0, -.210, -.135), PLAIN, True)
    # Foot: a heavy shoe still bolted to the deck plate it tore loose.
    f = -.85
    o = [(-.150, -.120), (-.120, -.158), (.120, -.158), (.150, -.120), (.156, .160), (.112, .268), (-.112, .268), (-.156, .160)]
    pts = [(x, f + .030, z) for x, z in o] + [(x * .97, f + .062, z * .97) for x, z in o] + [(x * .74, f + .150, z) for x, z in ((-.13, -.12), (.13, -.12), (.13, .085), (-.13, .085))]
    s(k.shard(pts, .009), DARK, None, INKED, True)
    toe = [(x, f + .034, z) for x, z in ((-.160, .160), (.160, .160), (.116, .276), (-.116, .276))] + [(-.150, f + .092, .150), (.150, f + .092, .150), (.104, f + .076, .262), (-.104, f + .076, .262)]
    s(k.shard(toe, .008), YELLOW, None, INKED, True)
    for x in (-.075, 0, .075):
        s(k.bar(.030, .008, .110), BLACK, tr(x, f + .086, .204) @ rot(x=8, y=24), PLAIN, True)
    torn = [(-.176, -.165), (-.120, -.182), (-.040, -.168), (.030, -.190), (.120, -.172), (.172, -.150), (.164, -.050), (.182, .030), (.166, .120), (.180, .215),
            (.120, .292), (.050, .276), (-.020, .300), (-.090, .280), (-.170, .235), (-.162, .110), (-.184, .040), (-.168, -.060)]
    s(vm.moved(vm.slab([(x, -z) for x, z in reversed(torn)], .030, .004, 1), rot(x=-90) @ vm.scl(1, 1, 1)), STEEL, tr(0, f + .015, 0), "rgb:FFFFFF+metal+ink", True)
    for x, z in ((-.145, -.135), (.145, -.135), (.156, .125), (-.156, .125)):
        s(cyl(.020, .020, .026, 6, .003), RUST, tr(x, f + .030, z), PLAIN, True)
        s(cyl(.009, .007, .046, 5), STEEL, tr(x, f + .030, z), METAL)
    return thigh


# ---------------------------------------------------------------- arms

def arm(b, name, side):
    upper, fore = b.arm(name, ELBOW)
    u, f = Pen(b, name, upper), Pen(b, name, fore)
    # Shoulder: a bearing and a cream cowl with a yellow crash rail.
    u(across(.092, .165, 16, .012), DARK, None, INKED)
    pts = []
    for z, dz in ((-1, -.165), (1, .165)):
        pts += [(-.088 * side, .000, dz), (-.088 * side, .098, dz * .86), (.010 * side, .142, dz * .74), (.110 * side, .112, dz * .74), (.168 * side, .020, dz * .86), (.172 * side, -.052, dz * .86)]
        pts += [(.10 * side, .118, dz * .80), (.05 * side, -.030, dz)]
    u.paint(k.shard(pts, .012), CREAM)
    u(k.block(.052, .022, .250, .006), YELLOW, tr(.020 * side, .146, 0) @ rot(z=-6 * side), INKED, True)
    u.lit(k.block(.018, .018, .216, .004), "team", tr(.098 * side, .128, 0) @ rot(z=-28 * side))
    u(k.block(.014, .056, .200, .004), YELLOW, tr(.174 * side, -.016, 0) @ rot(z=2 * side), INKED, True)
    u(vm.moved(hazard(.190, .046, .058), rot(y=90 * side)), BLACK, tr(.180 * side, -.016, 0) @ rot(z=2 * side), PLAIN, True)
    u.bolts([(x * side, y, z * .5 * .30) for x, y in ((-.045, .128),) for z in (-.8, .8)], .013)
    # Upper arm.
    u.paint(box([(-.055, .125, .140), (-.085, .150, .165), (-.205, .142, .158), (-.240, .110, .125)], .008), HULL)
    u(k.block(.118, .110, .120, .010), DARK, tr(0, -.250, 0), PLAIN, True)
    # Elbow pin.
    e = Pen(b, name, vm.split(upper, fore, ELBOW, .04))
    e(across(.066, .172, 14, .010), YELLOW, tr(0, ELBOW, 0), INKED)
    e(across(.030, .192, 6, .004), IRON, tr(0, ELBOW, 0), METAL)
    # Forearm: a heavy housing with a cream band and a wrist light.
    f(vm.loft([(ELBOW, .055, .055, 2.4), (-.60, .062, .062, 2.4)], 8, cap0=None, cap1=None), DARK)
    f.paint(box([(-.345, .145, .155), (-.375, .185, .200), (-.500, .205, .220), (-.535, .170, .185)], .010), HULL)
    f.paint(box([(-.412, .198, .212), (-.462, .208, .222)], .004), CREAM)
    f(k.plate(k.chamfered(.125, .125, .024), .020, .005), YELLOW, tr(.108 * side, -.440, 0) @ rot(y=90 * side, z=0) @ rot(x=4), INKED, True)
    f.bolts([(.120 * side, -.440 + y, z) for y in (-.040, .040) for z in (-.040, .040)], .010)
    f(k.bar(.012, .050, .014), DARK, tr(.120 * side, -.440, 0), PLAIN, True)
    f.lit(vm.band(-.572, -.546, .077, .077, 2.4, .020, 16), "team", None, False)
    f(vm.band(-.606, -.572, .082, .082, 2.4, .024, 14), IRON, None, METAL)
    ram(u, f, (0, -.120, -.105), (0, -.420, -.122), .022, .48)
    ram(u, f, (0, -.130, .100), (0, -.400, .112), .017, .48)
    return upper, fore


def clamp(b):
    """The tow clamp: two doubled jaws with steel teeth, on a turning wrist."""
    p = Pen(b, "hand_l")
    p(cyl(.066, .070, .036, 14, .006), IRON, tr(0, -.036, 0), METAL)
    p(box([(-.030, .145, .130), (-.055, .180, .150), (-.105, .180, .150), (-.128, .130, .120)], .008), DARK, None, INKED, True)
    p(k.block(.080, .034, .160, .006), YELLOW, tr(0, -.078, 0), PLAIN, True)
    for s in (-1, 1):
        o = [(.034, -.088), (.080, -.082), (.134, -.140), (.150, -.205), (.128, -.275), (.068, -.340), (.030, -.345), (.052, -.300), (.088, -.245), (.094, -.200), (.080, -.160), (.036, -.128)]
        o = [(x * s, y) for x, y in o]
        if s > 0:
            o.reverse()
        for z in (-.046, .046):
            p(vm.slab(o, .030, .005, 1), YELLOW, tr(0, 0, z), INKED, True)
        # Steel between the plates: the grip and its teeth.
        g = [(.040, -.110), (.085, -.100), (.122, -.150), (.134, -.205), (.114, -.268), (.066, -.322), (.026, -.334), (.050, -.300), (.052, -.278), (.076, -.262), (.070, -.236), (.086, -.218), (.076, -.190), (.076, -.160)]
        g = [(x * s, y) for x, y in g]
        if s > 0:
            g.reverse()
        p(vm.slab(g, .064, 0), STEEL, None, METAL, True)
        p(vm.moved(cyl(.020, .020, .140, 8, .004), rot(x=90) @ tr(0, -.070, 0)), IRON, tr(.066 * s, -.110, 0), METAL)
        p(vm.moved(cyl(.015, .015, .136, 8, .003), rot(x=90) @ tr(0, -.068, 0)), IRON, tr(.120 * s, -.205, 0), METAL)


def welder(b):
    """The bolt gun: a rivet drum, a stepped barrel and a welding tip."""
    p = Pen(b, "hand_r")
    p(cyl(.066, .070, .036, 14, .006), IRON, tr(0, -.036, 0), METAL)
    p(box([(-.020, .135, .135), (-.042, .170, .180), (-.082, .170, .180), (-.100, .140, .150)], .008), YELLOW, None, INKED, True)
    # A drum of six rivets round the barrel.
    p(cyl(.066, .066, .078, 12, .004), DARK, tr(0, -.178, 0), INKED)
    for i in range(6):
        a = math.pi * i / 3
        m = tr(.062 * math.cos(a), -.182, .062 * math.sin(a))
        p(cyl(.021, .017, .074, 7), BRASS, m, METAL)
        p(vm.ellipsoid(.015, .012, .015, 5, 3), STEEL, m, METAL)
    p(vm.lathe([(.050, -.176), (.050, -.196), (.040, -.206), (.040, -.236), (.030, -.244), (.024, -.268), (.0, -.268)], 14), STEEL, None, "rgb:FFFFFF+metal+ink")
    p(vm.torus(.041, .006, 14, 4), YELLOW, tr(0, -.222, 0), PLAIN)
    p.lit(vm.ellipsoid(.028, .036, .028, 12, 8), "var:_weld_mat", tr(0, -.286, 0), False)
    # Spark guard: three bent prongs.
    for i in range(3):
        a = 2 * math.pi * i / 3 + .5
        c, s = math.cos(a), math.sin(a)
        p(vm.tube([(.046 * c, -.200, .046 * s), (.066 * c, -.235, .066 * s), (.062 * c, -.290, .062 * s)], .009, 6), IRON)
    # Gas line back up to the arm.
    p(vm.tube([(-.070, -.070, -.040), (-.120, -.040, -.060), (-.128, .060, -.075), (-.095, .150, -.080)], .013, 6), RED)
    p(vm.moved(cyl(.026, .026, .020, 10, .003), rot(x=90)), BONE, tr(0, -.062, .090), PLAIN)
    p(k.bar(.005, .020, .006), RED, tr(.004, -.058, .112) @ rot(z=-35), PLAIN)


# ---------------------------------------------------------------- cab

def cab(b):
    p, w = Pen(b, "head"), Pen(b, "_window")
    pts = []
    for s in (-1, 1):
        pts += [(s * .165, -.095, .120), (s * .200, -.050, .165), (s * .205, .105, .188), (s * .170, .135, .185),
                (s * .200, -.070, -.120), (s * .205, .105, -.150), (s * .165, .135, -.165), (s * .160, -.095, -.120), (s * .165, .090, -.180), (s * .160, -.050, -.165)]
    p.paint(k.shard(pts, .012), HULL)
    tilt = math.degrees(math.atan2(.023, .155))
    g = tr(0, .030, .172) @ rot(x=-tilt * -1)
    # Window: a dark well, two lit panes, a cream frame and the post between.
    p(k.block(.345, .150, .022, .005), BLACK, g, PLAIN, True)
    lo = tr(0, .030, .180).inverted() @ g @ tr(0, 0, .013)
    for s in (-1, 1):
        o = [(.017, -.050), (.142, -.056), (.153, -.044), (.153, .040), (.142, .050), (.017, .036)]
        o = [(x * s, y) for x, y in o]
        if s < 0:
            o.reverse()
        w.lit(vm.slab(o, .010, .002, 1), "var:_cockpit_mat", lo)
    f = [(-.176, .030), (-.162, .060), (0, .044), (.162, .060), (.176, .030), (.176, -.058), (.160, -.074), (-.160, -.074), (-.176, -.058)]
    ring = [Vector((x, y, .012)) for x, y in f]
    p(k.sweep(ring, (0, 0, 1), [(-.012, -.011), (.014, -.011), (.014, .011), (-.012, .011)], close=True), BONE, g, PLAIN, True)
    p(k.block(.026, .118, .024, .004), BONE, g @ tr(0, -.014, .012), PLAIN, True)
    for s in (-1, 1):  # wipers
        p(k.bar(.082, .007, .006), BLACK, g @ tr(.078 * s, -.026, .024) @ rot(z=28 * s), PLAIN, True)
        p.bolts([(.044 * s, -.058, .024)], .011, IRON, g)
    # Sun visor.
    p(k.bevel(k.sweep([(-.215, -.022, 0), (-.150, .004, 0), (0, -.010, 0), (.150, .004, 0), (.215, -.022, 0)], (0, 0, 1), [(-.058, -.008), (.058, -.008), (.058, .008), (-.058, .008)]), .003),
      YELLOW, tr(0, .112, .222) @ rot(x=16), INKED, True)
    # Bumper with a grille and two headlights.
    p(k.block(.350, .060, .044, .010), DARK, tr(0, -.078, .148), INKED, True)
    p(vm.merge(*[vm.moved(k.bar(.012, .040, .012), tr(x * .026, 0, 0)) for x in range(-3, 4)]), IRON, tr(0, -.078, .172), METAL, True)
    for s in (-1, 1):
        m = tr(.132 * s, -.074, .160) @ rot(x=90)
        p(vm.lathe([(.036, .0), (.038, .026), (.029, .028), (.027, .018)], 14, True, False), STEEL, m, METAL)
        p.lit(vm.ellipsoid(.028, .010, .028, 12, 5), "core", m @ tr(0, .016, 0), False)
        # Side window, louvres and team light.
        p(k.block(.012, .090, .130, .005), BLACK, tr(.203 * s, .040, .050), PLAIN, True)
        p.lit(k.block(.012, .064, .100, .004), "team", tr(.207 * s, .040, .050))
        p(vm.merge(*[vm.moved(k.bar(.012, .012, .090), tr(0, -y * .026, 0)) for y in range(4)]), DARK, tr(.204 * s, .080, -.085), PLAIN, True)
    # Roof: a yellow tray, a hatch, a team light each side and a rail.
    p(k.block(.420, .034, .370, .010), YELLOW, tr(0, .150, -.005), INKED, True)
    p(cyl(.092, .088, .022, 16, .005), OLIVE, tr(-.030, .162, .010), INKED)
    p(k.block(.080, .014, .018, .004), STEEL, tr(-.030, .190, .010) @ rot(y=30), METAL, True)
    for s in (-1, 1):
        p.lit(k.block(.026, .016, .230, .004), "team", tr(.160 * s, .170, .000))
    r = [(-.190, -.165), (-.190, .160), (-.120, .160)], [(.190, -.165), (.190, .160), (.120, .160)]
    for q in r:
        x, z = q[0]
        p(vm.tube([(x, .160, z), (x, .212, z), (x, .216, 0), (x, .212, q[1][1]), (q[2][0], .212, q[2][1]), (q[2][0], .160, q[2][1])], .010, 6), DARK)
        p(vm.tube([(x, .160, 0), (x, .216, 0)], .010, 5), DARK)
    # Beacon mast (the lamp itself is the model's own part), in a cage.
    p(vm.tube([(.150, .160, -.100), (.150, .335, -.100)], .009, 6), IRON)
    p(cyl(.030, .026, .014, 10, .003), DARK, tr(.150, .325, -.100), PLAIN)
    p(vm.merge(*[vm.tube([(.150 + .030 * c, .332, -.100 + .030 * s), (.150 + .036 * c, .362, -.100 + .036 * s), (.150, .398, -.100)], .004, 4)
                 for c, s in ((1, 0), (0, 1), (-1, 0), (0, -1))]), BLACK)
    # Back: a vent and a team light over it.
    p(vm.merge(*[vm.moved(k.bar(.200, .012, .020), tr(0, y * .026, 0)) for y in range(-2, 2)]), DARK, tr(0, .020, -.180), PLAIN, True)
    p.lit(k.block(.200, .020, .014, .004), "team", tr(0, .094, -.186))
    b.keep_part("0/2/15/4")


def build(b: vm.Build):
    legs = leg(b, "leg_l", 1), leg(b, "leg_r", -1)
    waist(b)
    gantry(b)
    hull(b)
    back(b)
    for i in (0, 1):
        drum(b, i)
    arm(b, "arm_l", 1)
    arm(b, "arm_r", -1)
    clamp(b)
    welder(b)
    cab(b)
    hook(b)
    tags(b)
    curtain(b, legs)
