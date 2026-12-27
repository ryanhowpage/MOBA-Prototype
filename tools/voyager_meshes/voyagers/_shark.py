"""Shapes shared by Sharkbite and the models that come with him: Jarvis, the
Javelin of Jarvis and the warning fin (tools/npc_meshes/npcs/shark_*.py)."""

import math

import vm
from vm import Vector, lerp, rot, tr
from voyagers import o6kit as k

STEEL = "B4BBC2"
CHROME = "CDD6DB"
IRON = "6E767E"
FRAME = "3A3F46"
BLACK = "17191C"
WHITE = "E6E8E8"
GUN = "4A525C"
GUNLIGHT = "68727D"
GUNDARK = "2C3138"
BELLY = "C9CED0"
YELLOW = "FFC64A"
RED = "D8343C"
BRASS = "C39A52"

# Paint surfaces of a Voyager mesh (SculptedBody) and of a prop (NpcSculpt).
BODY = {"ink": "rgb:FFFFFF+ink", "plain": "rgb:FFFFFF", "metal": "rgb:FFFFFF+metal", "steel": "rgb:FFFFFF+metal+ink"}
PROP = {"ink": "rgb:FFFFFF", "plain": "rgb:FFFFFF+plain", "metal": "rgb:FFFFFF+plain+metal", "steel": "rgb:FFFFFF+metal"}


def tone(h):
    c = tuple(k.srgb(h))
    return lambda co: c


class Pen:
    """Adds painted pieces to one node: pen(shape, color, place, finish)."""

    def __init__(self, b, at, rule=None, roles=BODY):
        self.b, self.at, self.roles = b, at, roles
        self.rule = b.bone(at) if rule is None else rule

    def __call__(self, bm, color, local=None, finish="ink", flat=True, ao=True):
        paint = color if callable(color) else tone(color)
        self.b.add(bm, self.roles[finish], self.rule, at=self.at, local=local, ao=ao, flat=flat, color=paint)

    def skin(self, bm, role, local=None, flat=True):
        self.b.add(bm, role, self.rule, at=self.at, local=local, flat=flat)

    def lit(self, bm, role, local=None, flat=True):
        self.b.add(bm, role, self.rule, at=self.at, local=local, ao=False, flat=flat)

    def bolts(self, spots, face=None, r=.010, color=STEEL):
        """Hex bolt heads on a face whose +Z points out."""
        self(vm.merge(*[vm.moved(vm.cylinder(r, r * .8, r * .9, 6), tr(*p) @ rot(x=90)) for p in spots]), color, face, "metal")


def rows(sections, c, w=.0):
    """Chamfered rectangles stacked up Y: (y, width, depth[, z])."""
    bm = k.sweep([(0, r[0], r[3] if len(r) > 3 else 0) for r in sections], (1, 0, 0),
                 [k.chamfered(r[1], r[2], min(c, r[1] * .3, r[2] * .3)) for r in sections])
    return k.bevel(bm, w) if w else bm


def side_on(outline, width, w=.006, sharp=None):
    """A shape drawn from the side as (z, y) points, `width` across.
    `sharp` = (z0, y0, z1, y1) thins it toward the second point (a blade)."""
    bm = vm.moved(vm.slab(outline, width, w, 1), rot(y=-90))
    if sharp:
        z0, y0, z1, y1, thin = sharp
        d = Vector((0, y1 - y0, z1 - z0))
        n = d.length_squared
        vm.deform(bm, lambda co: Vector((co.x * lerp(1.0, thin, min(max((co - Vector((0, y0, z0))).dot(d) / n, 0), 1)), co.y, co.z)))
    return bm


def across(r, h, segs=14, bevel=.0):
    """A round pin along X, centered."""
    return vm.moved(vm.cylinder(r, r, h, segs, bevel), rot(z=90) @ tr(0, -h * .5, 0))


def facing(r0, r1, h, segs=16, bevel=.0):
    """A round boss sticking out along +Z from 0 to h."""
    return vm.moved(vm.cylinder(r0, r1, h, segs, bevel), rot(x=90))


def tooth(w, h, d, tip=(0, 0)):
    """A shark's tooth hanging down -Y from the origin, facing +Z."""
    bm = k.shard([(-w / 2, 0, -d / 2), (w / 2, 0, -d / 2), (-w * .34, 0, d / 2), (w * .34, 0, d / 2),
                  (-w * .30, -h * .45, -d * .42), (w * .30, -h * .45, -d * .42), (tip[0], -h, tip[1])], 0)
    return bm


def upper(w, top, low):
    """The top half of a shark's section, down to the waterline `low`."""
    d = top - low
    half = [(w, low), (w * .97, low + .34 * d), (w * .74, low + .74 * d), (w * .30, top)]
    return half + [(-x, y) for x, y in reversed(half)]


def lower(w, bot, low):
    """The belly half, up to the waterline."""
    d = low - bot
    half = [(w, low), (w * .92, low - .50 * d), (w * .52, bot)]
    return ([(-x, y) for x, y in half] + list(reversed(half)))


def along(stations, shape, w=.0):
    """Carries upper() or lower() sections along Z: (z, w, a, b)."""
    stations = sorted(stations)  # toward +Z, so a section's second axis is up
    bm = k.sweep([(0, 0, s[0]) for s in stations], (1, 0, 0), [shape(*s[1:]) for s in stations])
    return k.bevel(bm, w) if w else bm


GLYPH = {  # strokes on a 2 by 4 grid
    "J": [((2, 4), (2, 1)), ((2, 1), (1.3, 0)), ((1.3, 0), (.6, 0)), ((.6, 0), (0, 1))],
    "4": [((1.4, 0), (1.4, 4)), ((1.4, 4), (0, 1.4)), ((0, 1.4), (2.1, 1.4))],
    "-": [((.4, 2), (1.7, 2))],
}


def letters(text, h, thick, depth):
    """Stencil letters of height h in the XY plane, centered on x."""
    s, out, x = h / 4, [], 0.0
    for ch in text:
        for a, b in GLYPH[ch]:
            a, b = Vector((x + a[0] * s, a[1] * s, 0)), Vector((x + b[0] * s, b[1] * s, 0))
            m = (a + b) / 2
            out.append(vm.moved(k.bar((b - a).length + thick * .7, thick, depth), tr(*m) @ rot(z=math.degrees(math.atan2(b.y - a.y, b.x - a.x)))))
        x += 2.9 * s
    return vm.moved(vm.merge(*out), tr(-(x - .9 * s) / 2, -h / 2, 0))


# The dorsal fin the harpoon broke, side on as (z, y) with its base on y = 0:
# leading edge, the break, trailing edge. The javelin's head is the piece that
# is missing.
FIN = [(.50, .0), (.36, .20), (.20, .385), (.07, .50), (.035, .455), (-.02, .505), (-.065, .425), (-.12, .455), (-.165, .36), (-.185, .22), (-.27, .09), (-.36, .0)]
BREAK = [(.07, .50), (.035, .455), (-.02, .505), (-.065, .425), (-.12, .455), (-.165, .36)]


def fin_edge(scale=1.0, lift=.0):
    return [(0, y * scale, z * scale + lift) for z, y in ((.475, .035), (.36, .200), (.20, .385), (.085, .488))]


def javelin(b, at, bone, visor, blood, tooth_role, roles=PROP):
    """The Javelin of Jarvis: +Y is the point. A dark pole with a red grip and
    a cyan ring, and Jarvis's own fin tip ground into a head."""
    p = Pen(b, at, bone, roles)
    # Pole, in three sleeved lengths.
    p(vm.lathe([(.0135, -.60), (.019, -.57), (.019, .22), (.017, .24), (.017, .74), (.0155, .76), (.0155, 1.20)], 10), FRAME, None, "ink", False)
    for y in (.23, .75):
        p(vm.lathe([(.020, y - .026), (.025, y - .018), (.025, y + .018), (.020, y + .026)], 10), STEEL, None, "metal", False)
    # Butt: a weighted spike with a ring for the recall line.
    p(vm.lathe([(.020, -.57), (.031, -.585), (.031, -.640), (.020, -.655), (.006, -.735)], 8), STEEL, None, "steel", False)
    p(vm.moved(vm.torus(.024, .006, 10, 5), tr(0, -.545, .036) @ rot(z=90)), BRASS, None, "metal", False)
    # Grip: red cells between wound cord.
    p.lit(vm.cylinder(.025, .025, .150, 10), blood, tr(0, -.275, 0), False)
    for i in range(5):
        p(vm.torus(.0265, .0062, 10, 5), BLACK, tr(0, -.270 + i * .035, 0) @ rot(x=9), "plain", False)
    # Socket: a clamp that holds the fin tip with two bolts, cyan light under it.
    p.lit(vm.lathe([(.020, 1.175), (.034, 1.185), (.034, 1.222), (.020, 1.232)], 12), visor, None, False)
    p(vm.lathe([(.022, 1.225), (.037, 1.235), (.033, 1.290), (.020, 1.300)], 12), STEEL, None, "steel", False)
    for s in (-1, 1):
        cheek = [(-.040, 1.270), (.044, 1.270), (.050, 1.345), (.012, 1.395), (-.034, 1.350)]
        p(vm.moved(vm.slab(cheek, .010, .003, 1), tr(.019 * s, 0, 0) @ rot(y=-90)), IRON, None, "steel")
        p(across(.0095, .010, 6), STEEL, tr(.026 * s, 1.315, .016), "metal")
        p(across(.0095, .010, 6), STEEL, tr(.026 * s, 1.325, -.016), "metal")
    # The fin tip: gunmetal with a jagged break at the bottom, its leading
    # edge ground to a bright cutting edge and a barb notched behind.
    tip = [(-.080, 1.300), (-.050, 1.322), (-.030, 1.300), (.030, 1.318), (.058, 1.296), (.092, 1.330), (.080, 1.420), (.052, 1.530),
           (.012, 1.640), (-.034, 1.735), (-.044, 1.600), (-.052, 1.500), (-.104, 1.440), (-.062, 1.400)]
    p(side_on(tip, .030, .005, (.0, 1.42, -.02, 1.73, .45)), GUNLIGHT, None, "steel")
    edge = [(0, y, z) for z, y in ((.098, 1.335), (.087, 1.422), (.058, 1.534), (.017, 1.645), (-.036, 1.752))]
    p.lit(k.sweep(edge, (1, 0, 0), [[(-a, 0), (0, -c), (a, 0), (0, c)] for a, c in ((.012, .009), (.013, .012), (.012, .012), (.010, .011), (.004, .005))]), tooth_role)
    # Three notches, one for each missed payment.
    for i in range(3):
        for s in (-1, 1):
            p(k.bar(.006, .007, .044), RED, tr(.0140 * s, 1.440 + i * .026, .004 - i * .006) @ rot(x=14), "plain", ao=False)
