"""Monolith, Tank (Kestrel gravity): the First Station's core, out of the rock.

Made by Opus 5.6 (Dec 2026): a standing slab hewn from pale violet stone, cut
into great blocks that never quite touch: violet light shows in the gaps. Deep
in the chest a bone-white core burns inside a ring, cut with the same slit
that Null wears. A heavy crown overhangs the sensor ridge like a brow; its
left corner has broken off and simply stays there, floating. On his back is
the socket he tore out of, cables and all. Raw rock from Anvil still clings to
his left side, and Bloom's roots climb the right one.
"""

import math

import bmesh
import numpy as np
import vm
from vm import Vector, lerp, rot, scl, smoothstep, tr
from voyagers import o6kit as k

INKED = "rgb:FFFFFF+ink"      # painted per vertex, like the next two
PLAIN = "rgb:FFFFFF"
METAL = "rgb:FFFFFF+metal"

STONE = "8F8AA6"
PALE = "AAA5BB"
SLATE = "625E79"
DARK = "2A2A38"
BLACK = "15151E"
STEEL = "A7ABBA"
COPPER = "B8733A"
DUST = "A48C6C"
ROCK = ("7C6654", "9C8466", "55463C")   # Anvil's ore rock
ROOT = "6A5138"
LEAF = "6F9A4C"
BLOSSOM = "F29BBE"


def tone(h):
    c = tuple(k.srgb(h))
    return lambda co: c


def stone(seed, base=STONE, spread=.09):
    """One block's stone: its own shade, a little uneven across it."""
    a = k.srgb(base) * (1 + spread * math.sin(seed * 2.37))
    return lambda co: tuple(np.clip(a * (1 + .05 * math.sin(co.x * 19 + co.y * 13 + co.z * 17 + seed)), 0, 1))


def dusty(h, y0, y1, most=.7):
    """Paint `h` with Anvil's dust caked on below y1 (most of it at y0)."""
    a, d = k.srgb(h), k.srgb(DUST)
    return lambda co: tuple(a + (d - a) * most * (1 - smoothstep(y0, y1, co.y + .03 * math.sin(co.x * 31 + co.z * 23))))


def ore(seed):
    a, b, c = (k.srgb(h) for h in ROCK)

    def fn(co):
        u = .5 + .5 * math.sin(co.x * 29 + co.y * 17 + seed * 1.7)
        v = .5 + .5 * math.sin(co.y * 37 - co.z * 23 + seed * 2.9)
        m = a + (b - a) * u
        return tuple(m + (c - m) * v * .7)
    return fn


class Pen:
    """Adds painted pieces to one node of the rig."""

    def __init__(self, b, at):
        self.b, self.at, self.bone = b, at, b.bone(at)

    def __call__(self, bm, color, local=None, role=PLAIN, flat=False, ao=True):
        self.b.add(bm, role, self.bone, at=self.at, local=local, ao=ao, flat=flat, color=tone(color) if isinstance(color, str) else color)

    def lit(self, bm, role, local=None, flat=True):
        self.b.add(bm, role, self.bone, at=self.at, local=local, ao=False, flat=flat)


# ---------------------------------------------------------------- hewn stone

def hewn(points, seed, chips=3, deep=(.025, .06), w=.009):
    """A block round `points` with `chips` of its corners knocked off."""
    rng = np.random.default_rng(seed)
    bm = k.shard(points, 0)
    vs = list(bm.verts)
    gone = {vs[i] for i in rng.choice(len(vs), min(chips, len(vs)), replace=False)}
    out = []
    for v in vs:
        if v not in gone:
            out.append(tuple(v.co))
            continue
        for e in v.link_edges:
            d = e.other_vert(v).co - v.co
            out.append(tuple(v.co + d.normalized() * min(rng.uniform(*deep), d.length * .4)))
    bm.free()
    return k.shard(out, w)


def prism(plan, y0, y1, top=1.0):
    """Points of an upright block over an (x, z) plan."""
    cx = sum(x for x, _ in plan) / len(plan)
    cz = sum(z for _, z in plan) / len(plan)
    return [(x, y0, z) for x, z in plan] + [(cx + (x - cx) * top, y1, cz + (z - cz) * top) for x, z in plan]


def cut(outline, z0, z1, c):
    """Points of a block over an (x, y) outline, its front and back edges cut."""
    cx = sum(x for x, _ in outline) / len(outline)
    cy = sum(y for _, y in outline) / len(outline)
    small = [(x - math.copysign(c, x - cx), y - math.copysign(c, y - cy)) for x, y in outline]
    return [(x, y, z) for x, y in outline for z in (z0 + c, z1 - c)] + [(x, y, z) for x, y in small for z in (z0, z1)]


def flip(plan, s):
    return [(x * s, z) for x, z in plan]


def groove(p, points, normal, wide=.030, glow=True):
    """A channel cut into the stone, light lying in it."""
    n = [normal] * len(points)
    off = Vector(normal)
    p(vm.ribbon([Vector(q) + off * .002 for q in points], n, wide, .010), DARK, None, PLAIN, True)
    if glow:
        p.lit(vm.ribbon([Vector(q) + off * .005 for q in points], n, wide * .42, .008), "tint")


def dial(p, f, r0, r1, n, every=6, color=DARK, skip=()):
    """Ticks round a circle, longer every few: the First Station's hand."""
    marks = [vm.moved(k.bar(.012 if i % every else .020, (r1 - r0) * (1.0 if i % every == 0 else .55), .008),
                      rot(z=360 * i / n) @ tr(0, r1 - (r1 - r0) * (.5 if i % every == 0 else .275), 0)) for i in range(n) if i not in skip]
    p(vm.merge(*marks), color, f, PLAIN, True)


PILLAR = [(.236, .300), (.425, .300), (.505, .220), (.505, -.200), (.425, -.280), (.236, -.280)]
PLINTH = [(.46, .335), (.545, .25), (.545, -.23), (.46, -.315), (-.46, -.315), (-.545, -.23), (-.545, .25), (-.46, .335)]


# ---------------------------------------------------------------- legs

def leg(b, name, s):
    p = Pen(b, name)
    o = [(.135 * math.cos(a), .135 * math.sin(a)) for a in [2 * math.pi * (i + .5) / 12 for i in range(12)]]
    p(vm.moved(vm.slab(o, .27, .012, 1), rot(y=90)), DARK, tr(0, -.035, 0), INKED, True)
    p(vm.moved(vm.slab([(x * .5, y * .5) for x, y in o], .30, .008, 1), rot(y=90)), STEEL, tr(0, -.035, 0), METAL, True)
    # Shin: a hewn block, a pale knee slab standing proud of it.
    p(hewn(prism([(.13, .12), (.09, .16), (-.09, .16), (-.13, .12), (-.13, -.11), (-.09, -.15), (.09, -.15), (.13, -.11)], -.31, -.07, .88), 50 + s, 3), stone(3 + s, SLATE), None, INKED, True)
    p(hewn(cut([(-.105, -.27), (.105, -.27), (.125, -.10), (.075, -.045), (-.075, -.045), (-.125, -.10)], .10, .205, .022), 60 + s, 2), stone(7 + s, PALE), None, INKED, True)
    groove(p, [(-.050 * s, -.215, .205), (-.050 * s, -.125, .205), (.045 * s, -.125, .205)], (0, 0, 1), .022)
    # Foot: two steps, like the base of a standing stone, and three toes.
    p(hewn(prism([(.165, .15), (.12, .20), (-.12, .20), (-.165, .15), (-.165, -.14), (-.12, -.18), (.12, -.18), (.165, -.14)], -.375, -.275, .92), 70 + s, 3), dusty(SLATE, -.45, -.26), None, INKED, True)
    p(hewn(prism([(.195, .15), (.15, .205), (-.15, .205), (-.195, .15), (-.195, -.17), (-.15, -.215), (.15, -.215), (.195, -.17)], -.45, -.365, .97), 80 + s, 3), dusty(DARK, -.47, -.33, .55), None, INKED, True)
    for i, x in enumerate((-.122, 0, .122)):
        z = .315 if i == 1 else .285
        toe = [(x + u, y, w) for u in (-.052, .052) for y, w in ((-.45, .10), (-.33, .10), (-.45, z), (-.395, z), (-.335, z - .075))]
        p(hewn(toe, 90 + i + s, 2, (.012, .03), .006), dusty(PALE, -.46, -.36), None, INKED, True)
    for d in (-1, 1):  # lit from inside where the steps meet
        p.lit(k.block(.012, .016, .20, .003), "tint", tr(.178 * d, -.352, -.01))


# ---------------------------------------------------------------- the slab

def slab(b):
    p = Pen(b, "_slab")
    # The dark works inside, seen in every gap.
    p(k.block(.86, 1.86, .30, .02), BLACK, tr(0, 1.0, -.09), PLAIN, True)
    p(k.block(.93, .10, .50, .02), DARK, tr(0, 1.62, .0), PLAIN, True)
    # Plinth: dark, stepped, with the team light all the way round.
    p(k.shard(prism([(x * .80, z * .78) for x, z in PLINTH], -.07, .02), .012), BLACK, None, INKED, True)
    p(hewn(prism([(x * .93, z * .92) for x, z in PLINTH], .0, .10) + prism(PLINTH, .09, .285, 1.0), 5, 4, (.02, .045)), dusty(DARK, -.05, .22, .45), None, INKED, True)
    p.lit(k.shard(prism([(x * 1.012, z * 1.018) for x, z in PLINTH], .165, .205), .004), "team")
    p(k.shard(prism([(x * .965, z * .955) for x, z in PLINTH], .28, .325), .008), stone(2, SLATE), None, INKED, True)
    pillars(p)
    middle(p)
    crown(p)
    back(p)
    anvil(p)
    roots(p)


BLOCKS = {1: ((.350, 1.000), (1.035, 1.330), (1.365, 1.575)), -1: ((.350, .760), (.795, 1.330), (1.365, 1.575))}


def pillars(p):
    for s in (-1, 1):
        plan = flip(PILLAR, s)
        for i, (y0, y1) in enumerate(BLOCKS[s]):
            push = 1 + .012 * ((i + (s > 0)) % 2)
            p(hewn(prism([(x * push, z * push) for x, z in plan], y0, y1), 11 * (i + 1) + s, 3), stone(i * 1.9 + s, STONE if i != 1 else PALE), None, INKED, True)
        # Light in the gaps between the blocks.
        for y in [(a[1] + c[0]) / 2 for a, c in zip(BLOCKS[s], BLOCKS[s][1:])]:
            p.lit(k.shard(prism([(x + (.02 if abs(x) < .3 else -.024) * s, z * .92) for x, z in plan], y - .012, y + .012), 0), "tint")
        # Team light up the four cut corners.
        for z, face in ((.262, 45), (-.242, 135)):
            f = tr(.4695 * s, 0, z) @ rot(y=face * s)
            for y, h in (((1.182, .24), (.775, .36)) if s > 0 else ((1.06, .46), (.56, .30))):
                p(k.block(.066, h + .036, .014, .005), BLACK, f @ tr(0, y, .004), PLAIN, True)
                p.lit(k.block(.036, h, .014, .004), "team", f @ tr(0, y, .009))
        # Sides: a tall sign, a half dial and its hand.
        x = .513 * s
        n = (s, 0, 0)
        for z in (-.085, .105):
            groove(p, [(x, .42, z), (x, .70, z), (x, .74, z * .45)], n, .030, z > 0)
        f = tr(x, 1.09 if s < 0 else 1.18, .01) @ rot(y=90 * s)
        dial(p, f, .070, .135, 24 if s < 0 else 12, 6 if s < 0 else 3)
        p.lit(vm.moved(vm.torus(.040, .008, 16, 4), rot(x=90)), "tint", f, False)
    # Front signs: broken lines that turn a corner, never the same twice.
    z = .306
    for pts in ([(-.375, .40, z), (-.375, .62, z), (-.300, .70, z)], [(-.385, 1.27, z), (-.385, 1.12, z), (-.300, 1.12, z), (-.300, .86, z)],
                [(.375, .94, z), (.375, .72, z), (.300, .64, z), (.300, .40, z)], [(.300, 1.28, z), (.300, 1.18, z), (.385, 1.18, z), (.385, 1.08, z)]):
        groove(p, pts, (0, 0, 1), .028)


def window(w, h, c, z):
    return [(x, y + 1.15, z) for x, y in k.chamfered(w, h, c)]


def middle(p):
    # Sill and the block over the window.
    p(hewn(cut([(-.215, .350), (.215, .350), (.215, .745), (-.215, .745)], -.05, .285, .022), 31, 3), stone(4, STONE), None, INKED, True)
    p(hewn(cut([(-.215, 1.545), (.215, 1.545), (.215, 1.590), (-.215, 1.590)], -.05, .270, .008), 33, 0), stone(5, SLATE), None, INKED, True)
    # The window: a dark frame, then steps going down to the light.
    f = tr(0, 1.15, 0)

    def ring(w0, h0, c0, w1, h1, c1, z0, z1, z2, color, role):
        """A chamfered frame: outside at z0..z1, sloping in to z2."""
        bm = bmesh.new()
        loops = [[bm.verts.new((x, y, z)) for x, y in k.chamfered(w, h, c)] for w, h, c, z in ((w0, h0, c0, z0), (w0, h0, c0, z1), (w1, h1, c1, z1), (w1 - .03, h1 - .03, c1, z2))]
        for a, c in zip(loops, loops[1:]):
            for i in range(8):
                bm.faces.new((a[i], a[(i + 1) % 8], c[(i + 1) % 8], c[i]))
        bm.normal_update()
        if list(bm.faces)[8].normal.z < 0:
            bmesh.ops.reverse_faces(bm, faces=bm.faces)
        p(bm, color, f, role, True)
    ring(.480, .800, .085, .400, .710, .075, .10, .322, .20, DARK, INKED)
    ring(.390, .700, .070, .330, .640, .060, .10, .245, .13, SLATE, PLAIN)
    p(vm.slab(k.chamfered(.36, .68, .06), .02, 0), "3A2F5C", f @ tr(0, 0, .085), PLAIN, True)
    # Clamps that hold the frame, and the light itself.
    for x in (-1, 1):
        for y in (-.27, .0, .27):
            p(k.block(.050, .070, .034, .008), STEEL, f @ tr(.222 * x, y, .322), METAL, True)
            p(k.bar(.026, .010, .010), BLACK, f @ tr(.222 * x, y, .340), PLAIN, True)
    p.lit(vm.ellipsoid(.128, .128, .105, 26, 16), "var:_core_mat", f @ tr(0, 0, .185), False)
    for y in (-1, 1):
        p.lit(k.block(.090, .185, .040, .006), "var:_core_mat", f @ tr(0, .222 * y, .115))
        for x in (-.092, .092):
            p.lit(k.block(.020, .150, .014, .003), "tint", f @ tr(x, .220 * y, .105))
    # The mark cut into the core: the same slit as in Null's helmet.
    bend = []
    for x in (-.104, -.078, -.040, 0, .040, .078, .104):
        bend.append((x, 0, .187 + .106 * math.sqrt(1 - (x / .128) ** 2)))
    p(vm.ribbon(bend, [(q[0] * .6, 0, q[2] - .10) for q in bend], .026, .012, [.004, .022, .036, .040, .036, .022, .004]), "1B1030", f, PLAIN, True, False)
    # Sill sign: a half dial like a sunrise under the window.
    s = tr(0, .455, .288)
    p(vm.merge(*[vm.moved(k.bar(.013 if i % 3 else .020, .055 if i % 3 else .095, .008), rot(z=-90 + 15 * i) @ tr(0, .175 if i % 3 else .190, 0)) for i in range(13)]), DARK, s, PLAIN, True)
    arc = [(.115 * math.sin(math.radians(a)), .115 * math.cos(math.radians(a)), .0) for a in range(-90, 91, 15)]
    p(vm.ribbon([(x, y, .003) for x, y, _ in arc], [(0, 0, 1)] * len(arc), .036, .008), DARK, s, PLAIN, True)
    p.lit(vm.ribbon([(x, y, .007) for x, y, _ in arc], [(0, 0, 1)] * len(arc), .016, .008), "tint", s)
    p(k.block(.30, .026, .012, .003), DARK, s @ tr(0, -.020, 0), PLAIN, True)


LINTEL = [(-.540, 1.640), (.375, 1.640), (.335, 1.720), (.345, 1.770), (.290, 1.840), (-.550, 1.840)]
CAP = [(-.565, 1.905), (.255, 1.905), (.230, 1.965), (.165, 2.045), (-.500, 2.095), (-.555, 2.040)]


def crown(p):
    p(hewn(cut(LINTEL, -.300, .325, .030), 41, 3), stone(1.1, PALE, .03), None, INKED, True)
    p(hewn(cut(CAP, -.315, .365, .035), 43, 3), stone(6, STONE), None, INKED, True)
    # A worn frieze: the hours of a day nobody remembers.
    for i in range(17):
        x = -.455 + i * .044
        if i not in (5, 11, 12):
            h = .085 if i % 4 == 0 else .045
            p(k.bar(.014, h, .008), DARK, tr(x, 1.783 - h / 2, .3265), PLAIN, True)
    p(k.bar(.70, .012, .008), DARK, tr(-.105, 1.796, .3265), PLAIN, True)
    for z in (-.13, .0, .13):
        p(k.bar(.008, .10 if z else .13, .018), DARK, tr(-.549, 1.745, z), PLAIN, True)
        p(k.bar(.008, .062, .018), DARK, tr(-.5615, 1.985, z), PLAIN, True)
    # Sensor ridge: a slot under the brow with a row of lenses.
    p(k.block(.80, .09, .56, .01), BLACK, tr(-.135, 1.872, .0), PLAIN, True)
    p.lit(k.block(.76, .030, .575, .004), "tint", tr(-.135, 1.872, .004))
    for i in range(5):
        x = -.44 + i * .145
        p(vm.moved(vm.cylinder(.036, .033, .034, 10, .006), rot(x=90)), DARK, tr(x, 1.872, .282), PLAIN)
        p.lit(vm.ellipsoid(.022, .022, .012, 10, 6), "core", tr(x, 1.872, .318), False)
    # The break: fresh pale stone with light running through it.
    for (x0, y0), (x1, y1), z in (((.350, 1.665), (.325, 1.80), .12), ((.330, 1.70), (.300, 1.82), -.10), ((.238, 1.93), (.180, 2.03), .16), ((.236, 1.94), (.195, 2.01), -.14)):
        p.lit(vm.tube([(x0 + .006, y0, z), ((x0 + x1) / 2 + .012, (y0 + y1) / 2 + .01, z + .045), (x1 + .010, y1, z + .02)], .009, 5), "tint", None, False)
    crack = [(.255, 2.0, .368), (.190, 1.985, .368), (.150, 1.955, .368), (.075, 1.972, .368), (.030, 1.945, .368)]
    p(vm.ribbon([(min(x, .175), y, z) for x, y, z in crack[1:]], [(0, 0, 1)] * 4, .016, .008, [.022, .018, .012, .003]), DARK, None, PLAIN, True)
    # Top: a well down to the core, ringed in team light (the game looks here).
    f = tr(-.165, 2.066, .02) @ rot(z=-4.3)
    p(vm.lathe([(.215, -.03), (.215, .012), (.200, .022), (.165, .022), (.155, -.004), (.155, -.03)], 24), DARK, f, INKED)
    p.lit(vm.lathe([(.196, .015), (.196, .028), (.174, .028), (.174, .015)], 24), "team", f, False)
    p(vm.cylinder(.155, .155, .008, 24), "3A2F5C", f @ tr(0, .0, 0))
    p.lit(vm.ellipsoid(.072, .026, .072, 18, 8), "var:_core_mat", f @ tr(0, .010, 0), False)
    p(vm.merge(*[vm.moved(k.block(.022, .018, .075, .004), rot(y=a) @ tr(0, .014, .118)) for a in range(0, 360, 45)]), STEEL, f, METAL, True)
    dial(p, f @ rot(x=-90) @ tr(0, 0, .006), .235, .285, 36, 9, DARK, tuple(range(24, 31)))


# ---------------------------------------------------------------- his back

def back(p):
    p(hewn(cut([(-.215, .350), (.215, .350), (.215, 1.590), (-.215, 1.590)], -.285, -.10, .022), 35, 3), stone(8, SLATE), None, INKED, True)
    # The socket that held him to the station.
    f = tr(0, 1.15, -.285) @ rot(y=180)
    m = f @ rot(x=90)
    p(vm.lathe([(.205, -.02), (.205, .030), (.188, .046), (.150, .046), (.138, .010), (.138, -.02)], 24), DARK, m, INKED)
    p(vm.cylinder(.140, .140, .008, 24), BLACK, m)
    p.lit(vm.moved(vm.torus(.118, .010, 24, 5), rot(x=90)), "tint", f @ tr(0, 0, .012), False)
    p(vm.merge(*[vm.moved(vm.cylinder(.016, .014, .036, 7, .003), tr(.078 * math.cos(a), 0, .078 * math.sin(a))) for a in [math.pi * i / 4 for i in range(8) if i != 6]]), COPPER, m, METAL)
    p.lit(vm.ellipsoid(.034, .034, .018, 12, 6), "var:_core_mat", f @ tr(0, 0, .010), False)
    for i, a in enumerate((20, 95, 160, 215, 330)):  # torn docking lugs
        q = f @ rot(z=a) @ tr(0, .205, .020)
        h = (.075, .040, .070, .030, .060)[i]
        p(k.shard([(x, y, z) for x in (-.030, .030) for z in (-.02, .022) for y in (-.01, h - (.022 if x > 0 else 0))], .005), STEEL, q, METAL, True)
    for y, half in ((1.475, .15), (1.525, .10)):
        groove(p, [(-half, y, -.287), (half, y, -.287)], (0, 0, -1), .026)
    # Team light down the spine, over the plinth.
    q = tr(0, .640, -.287) @ rot(y=180)
    p(k.block(.105, .42, .016, .006), BLACK, q, PLAIN, True)
    p.lit(k.block(.050, .37, .016, .004), "team", q @ tr(0, 0, .006))


def cables(b):
    """Station cables, torn off short: copper showing at the ends."""
    p = Pen(b, "_cables")
    for x, ln, r, sway, c in ((-.105, .30, .024, -.110, BLACK), (-.050, .52, .030, -.050, DARK), (.012, .24, .022, .010, "7A58A6"), (.058, .60, .026, .065, BLACK), (.108, .38, .022, .135, "7A58A6")):
        pts = [(x * .75, .075, .050), (x * .9, .055, -.028), (x, .0, -.055), (x + sway * .35, -ln * .45, -.055 - .02 * math.sin(x * 40)), (x + sway * .8, -ln * .8, -.045), (x + sway, -ln, -.050 + sway * .2)]
        p(vm.tube(pts, r, 8), c, None, INKED)
        for t in (.45, .8):
            q = pts[3] if t < .5 else pts[4]
            p(vm.band(-.014, .014, r + .008, r + .008, 2, .012, 9), STEEL, tr(*q), METAL)
        e = Vector(pts[-1])
        p(vm.merge(*[vm.tube([e, e + Vector((.010 * math.cos(a), -.035, .010 * math.sin(a))), e + Vector((.030 * math.cos(a), -.062, .030 * math.sin(a)))], .0055, 4, [.006, .005, .003]) for a in (.4, 1.9, 3.3, 5.0)]), COPPER, None, METAL)


# ---------------------------------------------------------------- rock, roots

def crag(seed, r):
    """A broken lump of ore rock, all flat faces."""
    rng = np.random.default_rng(seed)
    d = rng.normal(0, 1, (11, 3))
    d /= np.linalg.norm(d, axis=1)[:, None]
    return k.shard([tuple(q * np.array(r) * rng.uniform(.86, 1.12)) for q in d], .007)


def anvil(p):
    """Anvil's rock, still stuck to his left side and round to the back."""
    lumps = [(.50, .40, .05, (.075, .17, .14), 3), (.51, .60, -.07, (.060, .15, .11), 8), (.44, .45, -.27, (.13, .20, .085), 12), (.505, .80, -.19, (.050, .15, .080), 17), (.27, .38, -.30, (.13, .13, .070), 23),
             (.455, .40, .275, (.095, .15, .085), 31), (.520, .565, .165, (.050, .13, .095), 47), (.345, .345, .315, (.070, .065, .045), 53), (.40, .69, -.29, (.090, .13, .045), 37), (.12, .345, -.31, (.080, .070, .055), 41), (.515, .39, .20, (.050, .11, .080), 43)]
    for x, y, z, r, seed in lumps:
        p(crag(seed, r), ore(seed), tr(x, y, z), INKED, True)
    for x, y, z, ln, rx, rz in ((.555, .52, .06, .11, -60, -25), (.545, .47, .10, .08, -30, -50), (.40, .62, -.33, .10, -120, 15)):
        p.lit(k.crystal(ln, .022, 5), "tint", tr(x, y, z) @ rot(z=rz) @ rot(x=rx))
    # A miner's drill bit, snapped off in the rock.
    m = tr(.575, .50, -.20) @ rot(y=120) @ rot(x=-22)
    p(vm.tube([(0, 0, -.05), (0, 0, .15)], .019, 8), STEEL, m, METAL)
    helix = [(.026 * math.cos(a), .026 * math.sin(a), -.02 + .15 * a / 14.0) for a in [14.0 * i / 26 for i in range(27)]]
    p(vm.tube(helix, .0075, 4), COPPER, m, METAL)


def bloom(p, at, s=1.0):
    f = tr(*at)
    p(vm.merge(*[vm.moved(vm.ellipsoid(.020 * s, .008 * s, .015 * s, 6, 4), rot(y=72 * i) @ tr(.021 * s, 0, 0) @ rot(z=24)) for i in range(5)]), BLOSSOM, f)
    p(vm.ellipsoid(.010 * s, .010 * s, .010 * s, 6, 4), "F6D26B", f @ tr(0, .006, 0))


def leaf(length, wide):
    """A folded leaf along +Z, its face up."""
    o = [(0, 0), (.5, .30), (.38, .70), (0, 1.0), (-.38, .70), (-.5, .30)]
    pts = [(x * wide, abs(x) * wide * .5, z * length) for x, z in o]
    bm = bmesh.new()
    up = [bm.verts.new(q) for q in pts]
    lo = [bm.verts.new((x, y - .008, z)) for x, y, z in pts]
    bm.faces.new((up[0], up[1], up[2], up[3]))
    bm.faces.new((up[0], up[3], up[4], up[5]))
    bm.faces.new((lo[3], lo[2], lo[1], lo[0]))
    bm.faces.new((lo[5], lo[4], lo[3], lo[0]))
    for i in range(6):
        j = (i + 1) % 6
        bm.faces.new((up[j], up[i], lo[i], lo[j]))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    return bm


def roots(p):
    """Bloom's roots: up the right side from the plinth and across the front."""
    runs = [([(-.36, -.05, .20), (-.39, .05, .325), (-.44, .20, .350), (-.415, .335, .325), (-.452, .47, .285), (-.420, .63, .315), (-.440, .775, .300), (-.410, .90, .318), (-.355, 1.03, .318)], (.024, .006)),
            ([(-.43, .28, .335), (-.33, .36, .318), (-.265, .47, .316), (-.195, .56, .300), (-.12, .60, .298)], (.017, .005)),
            ([(-.38, -.05, .14), (-.51, .05, .16), (-.562, .20, .15), (-.525, .36, .13), (-.530, .56, .04), (-.527, .76, .07), (-.530, .93, -.04), (-.520, 1.16, .03), (-.517, 1.35, .0)], (.026, .006)),
            ([(-.530, .56, .04), (-.527, .66, -.07), (-.522, .84, -.13), (-.518, 1.00, -.16)], (.015, .004)),
            ([(-.53, .30, .13), (-.525, .42, .21), (-.480, .56, .262), (-.500, .70, .245)], (.015, .004))]
    for pts, (r0, r1) in runs:
        n = len(pts) - 1
        p(vm.tube(pts, r0, 6, [lerp(r0, r1, i / n) for i in range(n + 1)]), ROOT)
    greens = [(-.452, .47, .30, 200, 0, 1.1), (-.425, .64, .325, 30, 10, 1.0), (-.405, .90, .325, 150, 20, .9), (-.355, 1.03, .325, 20, 30, .8), (-.265, .47, .320, 40, 10, .9), (-.12, .60, .300, 60, 20, .8),
              (-.535, .56, .05, 270, 10, 1.1), (-.532, .76, .08, 330, 20, 1.0), (-.535, .93, -.04, 230, 20, 1.0), (-.525, 1.16, .03, 300, 20, .9), (-.520, 1.35, .0, 270, 40, .8), (-.522, 1.0, -.16, 240, 20, .8), (-.505, .70, .25, 330, 20, .9)]
    leaves = []
    for x, y, z, yaw, lift, s in greens:
        for d in (-38, 38):
            leaves.append(vm.moved(leaf(.085 * s, .062 * s), tr(x, y, z) @ rot(y=yaw + d) @ rot(x=-lift - 18)))
    p(vm.merge(*leaves), LEAF, None, PLAIN, True)
    for at, s in (((-.395, .925, .345), 1.2), ((-.250, .490, .335), 1.0), ((-.560, .80, .09), 1.2), ((-.545, 1.18, .05), 1.0)):
        bloom(p, at, s)


def vine(b):
    p = Pen(b, "_vine")
    for pts, r in (([(.02, .02, -.05), (-.02, .0, .0), (-.045, -.10, .015), (-.025, -.22, .02), (-.05, -.34, .01), (-.04, -.43, .02)], .011), ([(-.02, .0, -.06), (-.060, -.05, -.065), (-.068, -.16, -.06), (-.055, -.25, -.07)], .009)):
        p(vm.tube(pts, r, 5, [r, r, r, r * .85, r * .7, r * .4][:len(pts)]), ROOT)
        leaves = []
        for i, q in enumerate(pts[1:]):
            for d in (-55, 60):
                leaves.append(vm.moved(leaf(.080 - i * .006, .056 - i * .004), tr(*q) @ rot(y=-60 + d + i * 25) @ rot(x=22)))
        p(vm.merge(*leaves), LEAF, None, PLAIN, True)
    bloom(p, (-.055, -.10, .045), 1.1)
    bloom(p, (-.045, -.43, .035), .9)


# ---------------------------------------------------------------- loose stone

def corner(b):
    """The broken corner of the crown, held where it was by his own pull."""
    p = Pen(b, "_corner")
    o = Vector((.45, 1.86, .02))
    f = tr(.045, .045, 0) @ rot(z=-9) @ rot(y=5) @ tr(*-o)
    p(hewn(cut([(.425, 1.650), (.535, 1.665), (.550, 1.840), (.345, 1.840), (.398, 1.775), (.390, 1.715)], -.285, .310, .026), 45, 3), stone(1.4, PALE, .03), f, INKED, True)
    p(hewn(cut([(.310, 1.905), (.562, 1.905), (.552, 1.985), (.495, 2.030), (.240, 2.040), (.285, 1.965)], -.300, .350, .030), 47, 3), stone(6.2, STONE), f, INKED, True)
    p(k.block(.18, .09, .54, .01), BLACK, f @ tr(.445, 1.872, 0), PLAIN, True)
    p.lit(k.block(.19, .026, .545, .004), "tint", f @ tr(.446, 1.872, 0))
    # Splinters on their way after it.
    for x, y, z, r, seed in ((-.105, -.105, .16, .034, 4), (-.150, .055, -.09, .030, 6), (-.120, -.02, .27, .024, 9)):
        rng = np.random.default_rng(seed)
        p(k.shard([tuple(rng.uniform(-r, r, 3)) for _ in range(10)], .003), PALE, tr(x, y, z), PLAIN, True)


def gimbal(b):
    p = Pen(b, "_gimbal")
    p(vm.moved(vm.torus(.152, .012, 32, 6), rot(x=90)), DARK, tr(0, 0, .02))
    p(vm.merge(*[vm.moved(k.block(.022, .030, .034, .004), rot(z=a) @ tr(0, .154, .020)) for a in range(0, 360, 60)]), STEEL, None, METAL, True)


def debris(b, i):
    name = "_debris[%d]" % i
    p = Pen(b, name)
    x = .9 + (i % 2) * .15
    f = tr(x, 0, 0) @ rot(x=20 * i, y=30 * i, z=10)
    r = (.085, .125, .095, .115)[i]
    if i == 1:  # raw rock from Anvil
        p(crag(61, (r, r * .85, r * 1.1)), ore(61), f, INKED, True)
        for yaw, lz in ((20, -20), (70, 25)):
            p.lit(k.crystal(.09, .022, 5), "tint", f @ rot(z=lz) @ rot(y=yaw) @ rot(x=-75) @ tr(0, 0, r * .55))
        return
    # Pieces of the slab, their signs still lit.
    rng = np.random.default_rng((3, 0, 14, 21)[i])
    d = rng.normal(0, 1, (13, 3))
    d *= r * rng.uniform(1.05, 1.3, (13, 1)) / np.linalg.norm(d, axis=1)[:, None]
    d[:, 2] = np.clip(d[:, 2], -.62 * r, .62 * r)  # two sawn faces, the rest broken
    sawn = [(x * r, y * r, z * r * .62) for x, y in ((-.62, -.55), (.55, -.62), (.68, .40), (-.45, .66)) for z in (-1, 1)]
    p(k.shard([tuple(v) for v in d] + sawn, .007), stone(i * 2.1, (PALE, STONE, STONE, PALE)[i]), f, INKED, True)
    q = Pen(b, name)
    for d in (-1, 1):
        z = r * .62 + .002
        pts = [(-.50 * r, -.38 * r, z), (.10 * r, -.38 * r, z), (.42 * r, .20 * r, z)]
        g = f @ rot(y=90 - 90 * d)
        q(vm.ribbon(pts, [(0, 0, 1)] * 3, .026, .008), DARK, g, PLAIN, True)
        q.lit(vm.ribbon([(a, c, e + .004) for a, c, e in pts], [(0, 0, 1)] * 3, .012, .008), "tint", g)


def build(b: vm.Build):
    leg(b, "_legs[0]", -1)
    leg(b, "_legs[1]", 1)
    slab(b)
    gimbal(b)
    corner(b)
    cables(b)
    vine(b)
    for i in range(4):
        debris(b, i)
