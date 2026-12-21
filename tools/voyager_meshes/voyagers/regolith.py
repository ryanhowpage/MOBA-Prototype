"""Regolith, Engage (Kestrel industry): a mining rig dug out of the belt.

Made by Opus 5.6 (Dec 2026): a wide faceted hull in rust-ore paint, caked with
dust from the feet up, with slabs of asteroid rock bolted on for armor. A
barred smelter window glows in its chest over a hazard-striped ram bumper. The
cab is far too small for the machine: a caged windshield with a scowl, lit
from inside, and only an empty headrest behind the glass. An open bin of ore
rides behind it between two exhaust stacks. Its left arm is a hydraulic clamp
with ochre jaws, its right a drill with a steel flight, carbide teeth and a
hot groove.
"""

import math

import bmesh
import numpy as np
import vm
from vm import Vector, lerp, rot, scl, smoothstep, tr
from voyagers import o6kit as k

HULL = "hull+ink"            # the rust-ore paint
INKED = "rgb:FFFFFF+ink"     # painted per vertex, like the next three
PLAIN = "rgb:FFFFFF"
METAL = "rgb:FFFFFF+metal"
STEELY = "rgb:FFFFFF+metal+ink"

DARK = "3A312C"
BLACK = "1F1A18"
IRON = "6A635C"
STEEL = "B9B4AA"
OCHRE = "C98F2C"
RUST = "8A5A3C"
CREAM = "E2D8C2"
DUST = "C6AC78"
OLIVE = "6F6F4C"
ROCK = ("9A907F", "C2B498", "655E55")


def tone(h):
    c = tuple(k.srgb(h))
    return lambda co: c


def dusty(h, y0, y1, most=.75, axis=1):
    """Paint `h` with dust caked on below y1 (all of it at y0)."""
    a, d = k.srgb(h), k.srgb(DUST)
    return lambda co: tuple(a + (d - a) * most * (1 - smoothstep(y0, y1, co[axis] + .03 * math.sin(co.x * 31 + co.z * 23))))


def stone(seed, dust=.35):
    """Asteroid rock: patches of three grays and dust."""
    a, b, c, d = (k.srgb(h) for h in (*ROCK, DUST))

    def fn(co):
        u = .5 + .5 * math.sin(co.x * 29 + co.y * 17 + seed * 1.7)
        v = .5 + .5 * math.sin(co.y * 37 - co.z * 23 + seed * 2.9)
        m = a + (b - a) * u
        m = m + (c - m) * v * .6
        return tuple(m + (d - m) * dust * u * v)
    return fn


class Pen:
    """Adds painted pieces to one node of the rig."""

    def __init__(self, b, at):
        self.b, self.at, self.bone = b, at, b.bone(at)

    def __call__(self, bm, color, local=None, role=PLAIN, flat=False, ao=True):
        self.b.add(bm, role, self.bone, at=self.at, local=local, ao=ao, flat=flat, color=tone(color) if isinstance(color, str) else color)

    def hull(self, bm, local=None, flat=True):
        self.b.add(bm, HULL, self.bone, at=self.at, local=local, flat=flat)

    def lit(self, bm, role, local=None, flat=True):
        self.b.add(bm, role, self.bone, at=self.at, local=local, ao=False, flat=flat)

    def bolts(self, spots, r=.014, color=STEEL, local=None):
        self(vm.merge(*[vm.moved(vm.ellipsoid(r, r, r, 5, 3), tr(*p)) for p in spots]), color, local, METAL)


def lying(outline, thick, w=.006):
    """A flat plate from an (x, z) outline, lying level."""
    return vm.moved(vm.slab(outline, thick, w, 1), rot(x=90))


def across(r, h, segs=16, w=.008):
    """A round pin along X, centered (use flat)."""
    o = [(r * math.cos(2 * math.pi * i / segs), r * math.sin(2 * math.pi * i / segs)) for i in range(segs)]
    return vm.moved(vm.slab(o, h, w, 1), rot(y=90))


def mirrored(pts):
    """Points on his left and their twins on the right."""
    return [(s * x, y, z) for s in (-1, 1) for x, y, z in pts]


def ram(p, a, c, r=.026, share=.55, color=OCHRE):
    """A hydraulic ram from a to c: a painted barrel and a bright rod."""
    a, c = Vector(a), Vector(c)
    m = a.lerp(c, share)
    p(vm.tube([a, m], r, 10), color)
    p(vm.tube([m.lerp(a, .10), m], r * 1.22, 10), DARK)
    p(vm.tube([m, c], r * .55, 8), STEEL, None, METAL)


def rock_plate(seed, w, h, thick=.07, sides=7):
    """A slab of asteroid facing +Z, its rim chipped by `seed`."""
    rng = np.random.default_rng(seed)
    o = []
    for i in range(sides):
        a = 2 * math.pi * (i + .5 + rng.uniform(-.22, .22)) / sides
        r = 1.0 / max(abs(math.cos(a)), abs(math.sin(a))) ** .75 * rng.uniform(.88, 1.04)
        o.append((.5 * w * r * math.cos(a), .5 * h * r * math.sin(a)))
    pts = [(x, y, -thick * .5) for x, y in o] + [(x * 1.03, y * 1.03, thick * .05) for x, y in o]
    pts += [(x * rng.uniform(.45, .82), y * rng.uniform(.45, .82), thick * rng.uniform(.38, .72)) for x, y in o]
    return k.shard(pts, .006)


def hazard(p, w, h, local, n=4, thick=.004):
    """Black stripes that lean out from the middle of an ochre panel w x h."""
    bars, lean, step = [], h * .75, w / (2 * n)
    for s in (-1, 1):
        for i in range(n):
            x = step * (i + .12)
            o = [(x, -h / 2), (x + step * .5, -h / 2), (x + step * .5 + lean, h / 2), (x + lean, h / 2)]
            o = [(min(a, w / 2), c if a <= w / 2 else lerp(-h / 2, h / 2, max(0, (w / 2 - x - step * .5) / lean))) for a, c in o]
            q = []
            for v in o:
                if not q or (Vector(v) - Vector(q[-1])).length > 1e-4:
                    q.append(v)
            q = [(s * a, c) for a, c in q]
            bars.append(vm.slab(q if s > 0 else q[::-1], thick, 0))
    p(vm.merge(*bars), BLACK, local, PLAIN, True)


# ---------------------------------------------------------------- legs

def leg(b, name, side):
    p = Pen(b, name)
    # Hip drum, thigh block and the ram down the back.
    p(across(.150, .30, 20, .014), DARK, tr(0, -.03, 0), INKED, True)
    p(across(.085, .33, 16, .010), OCHRE, tr(0, -.03, 0), PLAIN, True)
    p.bolts([(x, -.03 + .055 * math.cos(a), .055 * math.sin(a)) for x in (-.166, .166) for a in (0, 2.1, 4.2)], .012)
    p.hull(k.shard([(x, y, z) for x in (-.135, .135) for y, z in ((-.06, .15), (-.06, -.13), (-.31, .165), (-.31, -.12))]
                   + [(x, -.19, z) for x in (-.155, .155) for z in (.13, -.10)], .012))
    # Shin: a dark column into a wide ankle.
    p(vm.loft([(-.29, .125, .125, 3.4), (-.38, .115, .115, 3.4), (-.46, .135, .15, 3.6, 0, .01), (-.50, .15, .18, 3.6, 0, .02)], 16, cap0=0, cap1=0), dusty(DARK, -.54, -.30, .5), None, INKED)
    for y in (-.340, -.385):
        p(vm.band(y - .011, y + .011, .136, .136, 3.4, .014, 12), IRON)
    ram(p, (.075, -.13, -.165), (.075, -.47, -.150))
    ram(p, (-.075, -.13, -.165), (-.075, -.47, -.150))
    # Knee: a slab of asteroid on a steel bracket.
    p(k.block(.22, .20, .05, .008), IRON, tr(0, -.25, .165), PLAIN, True)
    p(rock_plate(11 if side > 0 else 14, .27, .26, .11), stone(3 + side), tr(0, -.235, .205) @ rot(x=-7), INKED, True)
    p.bolts([(.095, -.150, .232), (-.095, -.150, .232)], .016)
    # Foot: a treaded pad with three toe blades and a heel spur.
    pad = [(x * s, y, z) for s in (-1, 1) for x, y, z in ((.195, -.615, -.20), (.215, -.615, .20), (.165, -.615, .29), (.205, -.54, -.215), (.225, -.54, .20), (.17, -.545, .30), (.135, -.465, -.15), (.135, -.465, .13))]
    p(k.shard(pad, .010), dusty(RUST, -.62, -.44, .85), None, INKED, True)
    for x, turn in ((-.140, -14), (0, 0), (.140, 14)):
        toe = [(u, v, w) for u in (-.052, .052) for v, w in ((-.045, 0), (.040, 0), (-.045, .11), (.0, .09))] + [(u, -.045, .150) for u in (-.030, .030)]
        p(k.shard(toe, .006), dusty(STEEL, -.05, .06, .55), tr(x, -.572, .225 - abs(x) * .22) @ rot(y=turn), STEELY, True)
    p(k.shard([(u, v, w) for u in (-.05, .05) for v, w in ((-.045, 0), (.045, 0), (-.045, -.09), (-.01, -.08))], .006), dusty(STEEL, -.05, .06, .55), tr(0, -.570, -.200), STEELY, True)
    p(vm.merge(*[vm.moved(k.bar(.40, .020, .036), tr(0, -.612, -.16 + i * .080)) for i in range(5)]), BLACK, None, PLAIN, True)
    p(k.block(.030, .035, .20, .005), OCHRE, tr(.196 * side, -.505, .02) @ rot(z=-42 * side), PLAIN, True)
    p.lit(k.block(.020, .024, .15, .004), "team", tr(.208 * side, -.493, .02) @ rot(z=-42 * side))


# ---------------------------------------------------------------- hull

def hull(b):
    p = Pen(b, "_body")
    sides = [(.47, .02, .33), (.47, .02, -.33), (.570, .15, .45), (.570, .15, -.44), (.580, .56, .46), (.580, .62, -.45), (.50, .80, .29), (.50, .80, -.40)]
    p.hull(k.shard(mirrored(sides), .016))
    # Belly pan and the pelvis the hips turn on.
    p(k.block(.56, .14, .40, .014), DARK, tr(0, -.02, -.01), INKED, True)
    # Slide rails the arms ride on when they ram.
    for s in (-1, 1):
        p(k.block(.050, .20, .66, .010), DARK, tr(.588 * s, .47, .03), PLAIN, True)
        for y in (.40, .54):
            p(vm.tube([(.622 * s, y, -.32), (.622 * s, y, .38)], .020, 7), STEEL, None, METAL)
        # Skirt plates, caked with dust.
        for z, w in ((-.225, .36), (.200, .40)):
            p(k.block(.026, .20, w, .006), dusty(RUST, -.10, .14, .75), tr(.577 * s, .235, z), INKED, True)
            p.bolts([(.594 * s, y, z + d * (w * .5 - .03)) for y in (.165, .305) for d in (-1, 1)], .013)
    front(p)
    deck(p)
    cab(p)
    stern(p)


GLACIS = -35.3  # the slope of the upper front plate


def front(p):
    # Smelter window: a bolted hatch with bars over the hot core.
    f = tr(0, .375, .452)
    p(vm.moved(vm.lathe([(.205, .0), (.205, .030), (.190, .046), (.150, .050), (.142, .030), (.142, .0)], 28), rot(x=90)), DARK, f, INKED)
    p(vm.moved(vm.torus(.147, .013, 28, 6), rot(x=90)), OCHRE, f @ tr(0, 0, .050))
    p.lit(vm.ellipsoid(.140, .140, .055, 24, 10), "core", f @ tr(0, 0, .008), False)
    p.bolts([(.178 * math.cos(a), .178 * math.sin(a), .050) for a in [math.pi * (i + .5) / 5 for i in range(10)]], .013, STEEL, f)
    for y in (-.064, 0, .064):
        w = 2 * math.sqrt(.142 ** 2 - y * y)
        p(k.block(w, .022, .022, .005), BLACK, f @ tr(0, y, .062), PLAIN, True)
    p(k.block(.024, .27, .018, .005), BLACK, f @ tr(0, 0, .066), PLAIN, True)
    # Hatch hinge on his right, latch on his left.
    for y in (-.07, .07):
        p(k.block(.07, .034, .036, .006), IRON, f @ tr(-.212, y, .022), PLAIN, True)
    p(k.block(.080, .044, .040, .008), OCHRE, f @ tr(.215, 0, .024), PLAIN, True)
    # Ram bumper: ochre with hazard stripes, a team light on top, steel horns.
    pts = [(.545, y, z) for y, z in ((.015, .44), (.045, .555), (.150, .555), (.185, .44))] + [(.60, y, z) for y, z in ((.03, .30), (.045, .47), (.150, .47), (.17, .30))]
    p(k.shard(mirrored(pts), .010), dusty(OCHRE, -.02, .13, .55), None, INKED, True)
    hazard(p, 1.06, .092, tr(0, .098, .557), 5)
    p.lit(k.block(.96, .026, .030, .005), "team", tr(0, .183, .515) @ rot(x=-16))
    for s in (-1, 1):
        horn = [(u, v, w) for u in (-.055, .055) for v, w in ((-.070, 0), (.070, 0), (-.045, .07), (.020, .06))] + [(u, -.02, .115) for u in (-.030, .030)]
        p(k.shard(horn, .007), STEEL, tr(.475 * s, .098, .545), STEELY, True)
        # Shackles for the tow chain.
        p(vm.torus(.026, .009, 10, 5), IRON, tr(.27 * s, .018, .52) @ rot(z=90), METAL)
    # Rungs up to the cab on his right, a hook for the lantern on his left.
    for y in (.27, .37, .47):
        p(vm.tube([(-.49, y, .45), (-.49, y, .500), (-.33, y, .500), (-.33, y, .45)], .012, 6), OCHRE)
    p(vm.tube([(.42, .60, .43), (.42, .665, .47), (.42, .675, .515), (.42, .650, .535)], .013, 6), IRON, None, METAL)
    # Upper front plate: a rock slab each side of a vent, and caged lamps.
    g = tr(0, .685, .378) @ rot(x=GLACIS)
    p(k.block(.30, .19, .020, .006), DARK, g @ tr(0, -.012, .004), PLAIN, True)
    p(vm.merge(*[vm.moved(k.bar(.25, .014, .030), tr(0, -.075 + i * .042, .014) @ rot(x=30)) for i in range(4)]), IRON, g, PLAIN, True)
    p(rock_plate(21, .27, .24, .085), stone(1), g @ tr(-.315, -.015, .020) @ rot(z=4), INKED, True)
    p(rock_plate(27, .23, .21, .075), stone(5), g @ tr(.265, .008, .018) @ rot(z=-8), INKED, True)
    p.bolts([(-.385, .045, .052), (-.262, -.050, .052), (.320, .050, .048), (.215, -.040, .048)], .014, STEEL, g)


def deck(p):
    p(lying(k.chamfered(1.06, .74, .07), .040, .010), dusty(DARK, -.60, .80, .30, 2), tr(0, .812, -.065), INKED, True)
    for s in (-1, 1):
        # Big lamps on the front corners of the deck.
        m = tr(.385 * s, .885, .235)
        p(k.block(.036, .060, .036, .005), IRON, m @ tr(0, -.045, -.02), PLAIN, True)
        p(vm.moved(vm.lathe([(.035, -.055), (.058, -.040), (.068, .030), (.068, .045), (.056, .046)], 16), rot(x=90)), OCHRE, m, INKED)
        p.lit(vm.ellipsoid(.056, .056, .024, 14, 6), "core", m @ tr(0, 0, .034), False)
        p(vm.merge(k.bar(.128, .010, .010), k.bar(.010, .128, .010)), BLACK, m @ tr(0, 0, .062), PLAIN, True)
        # Exhaust stacks: a slotted heat shield, steel clamps, a hot throat.
        x = tr(.47 * s, .80, -.30)
        p(vm.lathe([(.082, .0), (.082, .05), (.060, .07), (.060, .44), (.066, .45), (.066, .495), (.046, .495), (.044, .44)], 13), DARK, x, INKED)
        p(vm.lathe([(.076, .12), (.080, .13), (.080, .35), (.076, .36)], 13, False, False), RUST, x, INKED)
        p(vm.merge(*[vm.moved(k.bar(.018, .13, .010), rot(y=a) @ tr(0, .24, .080)) for a in range(0, 360, 45)]), BLACK, x, PLAIN, True)
        for y in (.105, .385):
            p(vm.band(y - .012, y + .012, .086, .086, 2, .024, 13), STEEL, x, METAL)
        p.lit(vm.cylinder(.046, .046, .010, 12), "tint", x @ tr(0, .455, 0), False)


def cab(p):
    # Far too small for the machine: rust walls, a scowling split windshield.
    walls = [(.205, .82, .355), (.205, .82, -.035), (.225, .99, .390), (.225, .99, -.045), (.175, 1.225, .262), (.175, 1.225, -.020)]
    p.hull(k.shard(mirrored(walls), .010))
    w = tr(0, 1.108, .3265) @ rot(x=-28.6)
    p(vm.slab([(-.205, -.118), (.205, -.118), (.165, .122), (-.165, .122)], .016, .004, 1), BLACK, w, INKED, True)
    for s in (-1, 1):
        o = [(.014, -.098), (.180, -.092), (.156, .108), (.014, .052)]
        o = [(s * x, y) for x, y in o]
        p.lit(vm.slab(o if s > 0 else o[::-1], .010, .002, 1), "tint", w @ tr(0, 0, .008))
        # The headrest of an empty seat, in front of the light.
        o = [(.052, -.098), (.128, -.098), (.128, -.050), (.112, -.040), (.112, .000), (.068, .000), (.068, -.040), (.052, -.050)]
        if s > 0:
            p(vm.slab(o, .004, 0), "5A3F2A", w @ tr(0, 0, .013), PLAIN, True, False)
        # Side windows.
        q = tr(.203 * s, 1.105, .115) @ rot(y=90 * s) @ rot(x=-12)
        p(k.block(.225, .165, .014, .004), BLACK, q, PLAIN, True)
        p.lit(k.block(.185, .125, .012, .003), "tint", q @ tr(0, 0, .005))
        # Brow: two heavy ochre plates that dip to the middle.
        p(k.shard([(x * s, y, z) for x, lo in ((.0, -.022), (.225, .022)) for y, z in ((lo, .10), (lo + .030, .085), (lo + .005, -.03), (lo + .036, -.03))], .005), OCHRE, tr(0, 1.232, .235), INKED, True)
        # Cage.
        p(vm.tube([(.262 * s, .83, .425), (.262 * s, .985, .440), (.222 * s, 1.278, .285), (.222 * s, 1.285, -.02), (.255 * s, 1.0, -.075), (.255 * s, .83, -.075)], .0155, 8), OCHRE, None, INKED)
        p.bolts([(.262 * s, .842, .425), (.255 * s, .842, -.075)], .026, IRON)
        # Wiper.
        p(k.bar(.008, .105, .008), BLACK, w @ tr(.072 * s, -.040, .017) @ rot(z=-38 * s), PLAIN, True)
    p(vm.tube([(-.222, 1.284, .13), (.222, 1.284, .13)], .0135, 8), OCHRE)
    p(k.block(.34, .030, .27, .008), DARK, tr(0, 1.238, .115), PLAIN, True)
    # Grille and a printed badge under the glass.
    n = tr(0, .905, .378) @ rot(x=11.6)
    p(k.block(.30, .096, .016, .005), DARK, n, PLAIN, True)
    p(vm.merge(*[vm.moved(k.bar(.016, .074, .016), tr(-.120 + i * .030, 0, .010)) for i in range(9)]), STEEL, n, METAL, True)
    # Aerial and the beacon's seat.
    p(vm.tube([(.150, 1.24, .0), (.152, 1.40, -.02), (.160, 1.56, -.06)], .007, 5, [.009, .007, .004]), BLACK)
    p.lit(vm.ellipsoid(.015, .015, .015, 8, 6), "core", tr(.160, 1.57, -.062), False)
    p(vm.lathe([(.058, .0), (.058, .030), (.046, .042)], 14), DARK, tr(-.10, 1.250, .04), INKED)
    q = Pen(p.b, "_beacon")
    q.lit(vm.loft([(-.005, .038, .038, 2), (.035, .036, .036, 2), (.055, .026, .026, 2)], 12, cap0=0, cap1=.5), "tint", None, False)
    q(vm.sphere_patch(.042, -75, 75, -5, 60, 8, 3, ry=.080), BLACK, tr(0, -.002, 0))
    q(vm.merge(k.bar(.010, .080, .090), k.bar(.090, .010, .010)), BLACK, tr(0, .030, 0), PLAIN, True)


LETTERS = {  # strokes on a 2 x 4 grid: (x0, y0, x1, y1)
    "A": [(0, 0, 1, 4), (2, 0, 1, 4), (.5, 1.4, 1.5, 1.4)],
    "N": [(0, 0, 0, 4), (0, 4, 2, 0), (2, 0, 2, 4)],
    "V": [(0, 4, 1, 0), (2, 4, 1, 0)],
    "I": [(0, 0, 0, 4)],
    "L": [(0, 4, 0, 0), (0, 0, 1.8, 0)],
    "9": [(0, 2, 0, 4), (0, 4, 2, 4), (2, 4, 2, 0), (0, 2, 2, 2)],
}


def stencil(p, text, u, f, color=CREAM):
    """Painted block letters, centered on frame `f`, `u` meters a grid step."""
    bars, x = [], 0.0
    for ch in text:
        for x0, y0, x1, y1 in LETTERS.get(ch, ()):
            n = math.hypot(x1 - x0, y1 - y0)
            bars.append(vm.moved(k.bar(n * u + u * .5, u * .72, .004), tr((x + (x0 + x1) / 2) * u, ((y0 + y1) / 2 - 2) * u, 0) @ rot(z=math.degrees(math.atan2(y1 - y0, x1 - x0)))))
        x += {"I": 0, " ": .6}.get(ch, 2) + 1.2
    p(vm.merge(*bars), color, f @ tr(-(x - 1.2) * u * .5, 0, 0), PLAIN, True)


def stern(p):
    # Ore bin: ribbed walls round an open top, team light along the rim.
    for s in (-1, 1):
        p(k.block(.030, .200, .400, .006), RUST, tr(.345 * s, .925, -.250), INKED, True)
        for z in (-.38, -.25, -.12):
            p(k.block(.022, .170, .030, .004), DARK, tr(.366 * s, .915, z), PLAIN, True)
        p(k.block(.052, .030, .430, .007), OCHRE, tr(.345 * s, 1.030, -.250), PLAIN, True)
        p.lit(k.block(.026, .018, .360, .004), "team", tr(.349 * s, 1.048, -.250))
    p(k.block(.700, .200, .030, .006), RUST, tr(0, .925, -.450), INKED, True)
    p(k.block(.740, .030, .052, .007), OCHRE, tr(0, 1.030, -.448), PLAIN, True)
    p(k.block(.700, .200, .026, .006), DARK, tr(0, .925, -.060), PLAIN, True)
    p(k.block(.660, .020, .370, 0), BLACK, tr(0, .850, -.250), PLAIN, True)
    stencil(p, "ANVIL 9", .024, tr(0, .925, -.4675) @ rot(y=180))
    # Radiator with a fan behind slats, hoses to the stacks.
    f = tr(0, .455, -.452) @ rot(y=180)
    p(k.block(.56, .30, .050, .012), DARK, f, INKED, True)
    for x in (-.135, .135):
        m = f @ tr(x, 0, .026) @ rot(x=90)
        p(vm.lathe([(.120, .0), (.120, .016), (.104, .018), (.102, .0)], 16), OCHRE, m)
        p(vm.merge(*[vm.moved(k.bar(.034, .006, .088), rot(y=a) @ tr(0, .004, .056) @ rot(z=28)) for a in range(0, 360, 60)]), STEEL, m, METAL, True)
        p(vm.lathe([(.030, .0), (.026, .018)], 10), IRON, m)
    for s in (-1, 1):
        p(vm.tube([(.24 * s, .62, -.46), (.34 * s, .70, -.51), (.44 * s, .76, -.47), (.47 * s, .83, -.36)], .026, 8), BLACK, None, INKED)
        p(k.block(.10, .20, .040, .008), OCHRE, tr(.42 * s, .42, -.448), PLAIN, True)
        p.bolts([(.42 * s, y, -.470) for y in (.35, .49)], .014)
    # Team light over a tow hitch.
    p(k.block(.86, .066, .040, .008), DARK, tr(0, .225, -.450), PLAIN, True)
    p.lit(k.block(.80, .034, .022, .005), "team", tr(0, .225, -.470))
    p(k.block(.20, .10, .10, .012), DARK, tr(0, .110, -.44), INKED, True)
    p(vm.torus(.045, .016, 14, 6), STEEL, tr(0, .105, -.530), METAL)
    # Drydock's welded patch on the shoulder of the hull.
    m = tr(-.40, .672, -.452) @ rot(y=180)
    p(k.block(.15, .10, .014, .004), OLIVE, m @ rot(z=5), PLAIN, True)
    p.bolts([(x, y, .007) for x in (-.058, .058) for y in (-.034, .034)], .009, STEEL, m @ rot(z=5))


def ore(b):
    """The load: cut stones heaped in the bin, veined with hot crystal."""
    p = Pen(b, "_ore")
    lumps = [(-.190, .085, -.030, .150, 3), (.045, .115, -.025, .160, 8), (.225, .075, -.045, .115, 12), (-.080, .085, .075, .105, 17), (.150, .100, .065, .120, 23), (-.260, .070, .095, .080, 31), (.270, .080, .085, .075, 37)]
    cols, rows = k.turn(11, 6, 72)
    for x, y, z, r, seed in lumps:
        field = k.cut_stone(seed, 13, (r, r * .82, r * .92), .16, .010)
        p(k.sculpt(field, (0, 0, 0), cols, rows, reach=r * 1.7), stone(seed, .6), tr(x, y, z) @ rot(y=seed * 37), INKED, True)
    for x, y, z, ln, r, lx, lz in ((-.095, .13, .02, .165, .036, 20, 22), (-.060, .13, .02, .115, .028, -15, -20), (.150, .15, .02, .175, .038, -22, -14), (.190, .13, .02, .125, .030, 30, -38), (.105, .15, .05, .110, .026, 34, 24), (-.23, .13, -.04, .105, .028, -24, 30)):
        p.lit(k.crystal(ln, r, 5), "tint", tr(x, y, z) @ rot(z=lz) @ rot(x=lx - 90))


def loose(b):
    for name in ("_cap_l", "_cap_r"):  # rain caps, blown half open
        p = Pen(b, name)
        p(vm.cylinder(.074, .070, .014, 14, .004), STEEL, rot(x=-34) @ tr(0, .004, .064), STEELY)
        p(across(.012, .060, 8, 0), DARK, None, PLAIN, True)
        p(k.block(.022, .012, .070, .002), DARK, rot(x=-34) @ tr(0, .016, .035), PLAIN, True)
    p = Pen(b, "_lantern")
    p(vm.tube([(-.034, -.055, 0), (-.030, -.012, 0), (0, .004, 0), (.030, -.012, 0), (.034, -.055, 0)], .007, 5), STEEL, None, METAL)
    p(vm.lathe([(.050, -.090), (.050, -.075), (.026, -.050), (.012, -.045)], 12), OCHRE, None, INKED)
    p.lit(vm.cylinder(.034, .034, .085, 12), "core", tr(0, -.172, 0), False)
    p(vm.merge(*[vm.tube([(.042 * math.cos(a), -.175, .042 * math.sin(a)), (.042 * math.cos(a), -.085, .042 * math.sin(a))], .005, 4) for a in (.8, 2.4, 3.9, 5.5)]), BLACK)
    p(vm.lathe([(.042, -.205), (.050, -.195), (.050, -.172), (.034, -.170)], 12), OCHRE, None, INKED)
    p = Pen(b, "_chain")  # slack between the two shackles
    links, n = [], 12
    for i in range(n):
        x = -.26 + .52 * i / (n - 1)
        y = -.125 * (1 - (x / .26) ** 2)
        slope = math.degrees(math.atan2(.25 * x / .26 ** 2, 1))
        links.append(vm.moved(vm.torus(.022, .0085, 9, 3), tr(x, y - .01, 0) @ rot(z=slope) @ rot(x=90 * (i % 2)) @ scl(1.45, 1, 1)))
    p(vm.merge(*links), STEEL, None, METAL)


# ---------------------------------------------------------------- arms

def shoulder(p, side, seeds):
    """Rock armor over a shoulder, on a frame with a team light. The arm's own
    space: x out from the hull on `side`."""
    p(k.shard([(x * side, y, z) for x, y, z in ((-.12, .175, .20), (-.12, .175, -.20), (.12, .150, .18), (.12, .150, -.18), (.185, .06, .16), (.185, .06, -.16), (-.12, .12, .20), (-.12, .12, -.20), (.15, .04, .16), (.15, .04, -.16))], .008), DARK, None, INKED, True)
    top = tr(-.005 * side, .200, .0) @ rot(z=-10 * side) @ rot(x=-90)
    p(rock_plate(seeds[0], .27, .40, .12), stone(seeds[0]), top, INKED, True)
    p(rock_plate(seeds[1], .32, .21, .11), stone(seeds[1]), tr(.178 * side, .100, -.005) @ rot(y=90 * side) @ rot(x=-38), INKED, True)
    p.bolts([(x * side, .245 - .17 * max(0, x), z) for x, z in ((-.075, .135), (.075, .135), (-.075, -.135), (.075, -.135))], .017)
    for z in (-1, 1):
        p.lit(k.block(.215, .024, .020, .004), "team", tr(.005 * side, .155, .205 * z) @ rot(z=-6 * side))


def clamp(b):
    p = Pen(b, "_clamp_arm")
    p(across(.150, .16, 20, .012), DARK, tr(-.070, -.03, .0), INKED, True)
    p(across(.100, .14, 16, .010), OCHRE, tr(.150, -.04, .0), INKED, True)
    p.bolts([(.222, -.04 + .062 * math.cos(a), .062 * math.sin(a)) for a in (.5, 1.76, 3.0, 4.27, 5.5)], .013)
    shoulder(p, 1.0, (41, 44))
    # Boom: a rust box that narrows to a dark wrist, a ram along each side.
    p.hull(k.shard([(.05 + x, y, z) for x in (-.115, .115) for y, z in ((-.165, -.14), (.090, -.15), (-.185, .06), (.085, .12), (-.150, .33), (.050, .33))], .012))
    p(k.block(.022, .13, .17, .005), DARK, tr(.166, -.055, .190), PLAIN, True)
    stencil(p, "9", .020, tr(.179, -.055, .190) @ rot(y=90))
    for y in (-.205, .115):
        ram(p, (.05, y, .04), (.05, y * .82 - .005, .40), .028)
    p(k.block(.250, .215, .085, .012), DARK, tr(.05, -.05, .365), INKED, True)
    for y in (-.170, .070):  # clevis plates over and under the jaw pins
        p(lying([(-.095, .33), (.195, .33), (.200, .47), (.165, .535), (-.065, .535), (-.100, .47)], .030, .006), OCHRE, tr(0, y, 0), INKED, True)
        p.bolts([(x, y + (.018 if y > 0 else -.018), .48) for x in (.12, -.02)], .026, STEEL)
    for name, s in (("_jaw_a", 1.0), ("_jaw_b", -1.0)):
        jaw(b, name, s)


def jaw(b, name, s):
    p = Pen(b, name)
    mid = [(0, -.02), (.070, .075), (.122, .175), (.118, .290), (.066, .375), (-.004, .425)]
    half = [.036, .050, .048, .041, .031, .010]
    line = [Vector((x * s, z)) for x, z in mid]
    left, right = [], []
    for i, c in enumerate(line):
        d = (line[min(i + 1, 5)] - line[max(i - 1, 0)]).normalized()
        n = Vector((-d.y, d.x))
        left.append(tuple(c + n * half[i]))
        right.append(tuple(c - n * half[i]))
    o = right + left[::-1]
    for y in (-.066, .066):
        p(lying(o, .036, .006), dusty(OCHRE, -.35, .42, .30, 1), tr(0, y, 0), INKED, True)
    p(vm.cylinder(.040, .040, .190, 12, .006), STEEL, tr(0, -.095, 0), METAL)
    # The steel jaw between the plates, with teeth along its inner edge.
    inner = left if s > 0 else right
    web = [Vector((x * s * .96, 0, z)) for x, z in mid]
    p(k.sweep(web, (0, 1, 0), [[(-.050, -h * .72), (.050, -h * .72), (.050, h * .72), (-.050, h * .72)] for h in half]), DARK, None, PLAIN, True)
    for i in (1, 2, 3, 4):
        c, c2 = Vector(inner[i]), Vector(inner[min(i + 1, 5)])
        q = c.lerp(c2, .15)
        d = Vector((-s, 0, -.25 if i < 4 else -.9)).normalized()
        base = Vector((q.x, 0, q.y))
        t = Vector((-d.z, 0, d.x))
        tooth = [tuple(base + t * a * .036 + Vector((0, h, 0)) - d * .012) for a in (-1, 1) for h in (-.080, .080)] + [tuple(base + d * .052 + Vector((0, h, 0))) for h in (-.060, .060)]
        p(k.shard(tooth, .004), STEEL, None, METAL, True)
    c = Vector((line[5].x, 0, line[5].y))
    tip = [(c.x + a * s, h, c.z + z) for a, z in ((.075, -.055), (.010, -.050), (.045, .005), (-.034, .045)) for h in (-.098, .098)]
    p(k.shard(tip, .006), STEEL, None, STEELY, True)


def drill_arm(b):
    p = Pen(b, "_drill_arm")
    c = tr(0, -.04, 0)
    p(across(.150, .16, 20, .012), DARK, tr(.085, -.03, .0), INKED, True)
    shoulder(p, -1.0, (52, 57))
    # Motor: a finned barrel in a rust cowl with a flared guard at the chuck.
    turned = c @ rot(x=90)
    p(vm.lathe([(.100, -.215), (.125, -.195), (.150, -.150), (.150, .20), (.165, .235), (.185, .250), (.185, .300), (.150, .315)], 24), DARK, turned, INKED)
    p(vm.merge(*[vm.band(y - .010, y + .010, .172, .172, 2, .030, 18) for y in (.070, .115, .160, .205)]), IRON, turned, METAL)
    p.hull(k.shard([(x, y, z) for x in (-.165, .165) for y, z in ((-.10, -.175), (.09, -.175), (-.13, .02), (.10, .02))] + [(x, y, z) for x in (-.105, .105) for y, z in ((-.20, -.13), (-.205, .02))], .012))
    p(vm.band(.258, .296, .194, .194, 2, .020, 24), OCHRE, turned, INKED)
    p.bolts([(.196 * math.cos(a), .277, .196 * math.sin(a)) for a in [math.pi * (i + .5) / 4 for i in range(8)]], .012, STEEL, turned)
    # Coolant line, a ram under the barrel, and breach marks on the outside.
    p(vm.tube([(-.10, .09, -.16), (-.185, .02, -.10), (-.200, -.06, .08), (-.180, -.07, .25)], .020, 8), BLACK, None, INKED)
    ram(p, (.0, -.215, -.10), (.0, -.215, .26), .028)
    p(vm.merge(*[vm.moved(k.bar(.012, .070, .004), tr(-.036 + i * .024, 0, 0)) for i in range(4)] + [vm.moved(k.bar(.120, .012, .005), rot(z=28))]), CREAM, tr(-.1665, -.030, -.075) @ rot(y=-90), PLAIN, True)

    q = Pen(b, "_drill")
    axis = rot(x=90)
    q(vm.lathe([(.120, -.050), (.170, -.040), (.212, -.020), (.225, .0), (.225, .055), (.200, .075), (.160, .080)], 24), OCHRE, axis, INKED)
    stripes = [vm.moved(k.bar(.058, .074, .012), rot(y=60 * i) @ tr(0, .028, .2215) @ rot(z=32)) for i in range(6)]
    q(vm.merge(*stripes), BLACK, axis, PLAIN, True)
    q(vm.lathe([(.155, .070), (.140, .16), (.105, .34), (.066, .52), (.030, .66), (.004, .74)], 18), "4A413B", axis, INKED)
    turns, y0, y1 = 3.0, .100, .665

    def edge(t):
        return lerp(.250, .070, t ** .92)

    def wall(y):
        return float(np.interp(y, [.07, .16, .34, .52, .66, .74], [.155, .140, .105, .066, .030, .004]))
    q(flight(turns, y0, y1, edge, wall), STEEL, axis, STEELY, True)
    groove, rad = [], []
    for i in range(49):
        t = i / 48
        a, y = (t * turns + .5) * 2 * math.pi, lerp(y0, y1 - .02, t) + .012
        groove.append(((wall(y) + .004) * math.cos(a), y, (wall(y) + .004) * math.sin(a)))
        rad.append(lerp(.021, .008, t))
    q.lit(vm.tube(groove, .02, 6, rad), "tint", axis, False)
    teeth = []
    for i in range(13):  # carbide teeth along the flight
        t = (i + .6) / 13.6
        a, y, r = t * turns * 2 * math.pi, lerp(y0, y1, t), edge(t)
        s = lerp(1.0, .55, t)
        teeth.append(vm.moved(k.shard([(u, v, w) for u in (-.022, .022) for v, w in ((-.024, -.020), (.022, -.020))] + [(.016, .030, .026), (-.016, .010, .026)], .003), rot(y=90 - math.degrees(a)) @ tr(0, y, r) @ scl(s, s, s)))
    q(vm.merge(*teeth), "E8E2D4", axis, METAL, True)
    q(vm.merge(*[vm.moved(k.shard([(-.010, .60, .0), (.010, .60, .0), (-.010, .60, .062), (.010, .60, .062), (-.007, .745, .006), (.007, .745, .006), (.0, .665, .052)], .002), rot(y=a)) for a in (0, 120, 240)]), "E8E2D4", axis, METAL, True)


def flight(turns, y0, y1, edge, wall, steps=54):
    """A screw flight round Y: a thick wedge that leans toward the tip."""
    bm, loops = bmesh.new(), []
    for i in range(steps + 1):
        t = i / steps
        a, y, r = t * turns * 2 * math.pi, lerp(y0, y1, t), edge(t)
        c, s, f = math.cos(a), math.sin(a), lerp(1.0, .55, t)
        root = max(.006, wall(y) - .012)
        loops.append([bm.verts.new((q * c, y + h * f, q * s)) for q, h in ((root, -.034), (r, -.004), (r + .004, .008), (r - .006, .016), (root, .022))])
    n = len(loops[0])
    for m, o in zip(loops, loops[1:]):
        for i in range(n):
            j = (i + 1) % n
            bm.faces.new((m[i], m[j], o[j], o[i]))
    bm.faces.new(loops[0])
    bm.faces.new(loops[-1])
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    return bm


def build(b: vm.Build):
    b.keep_part("_ring")  # the shockwave of his landings
    hull(b)
    ore(b)
    loose(b)
    leg(b, "_leg_l", 1.0)
    leg(b, "_leg_r", -1.0)
    clamp(b)
    drill_arm(b)
