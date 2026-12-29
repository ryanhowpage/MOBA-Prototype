"""Shapes shared by Hoo-Ahn's higher tier skins: flat panels with their own
paint, checkers, team light strips and the four legs' plain parts."""

import math

import vm
from vm import Vector, lerp, rot, tr
from voyagers import hoo_ahn as h
from voyagers import o6kit as k

INKED, PLAIN, METAL, METAL_I = h.INKED, h.PLAIN, h.METAL, h.METAL_I
Pen, on_plane, pin, turned = h.Pen, h.on_plane, h.pin, h.turned

# Where the plates hang (entities/models/hoo_ahn.gd), left side.
FRONT, SIDE, REAR = (.30, .66, .66), (.565, .34, 0), (.50, .60, -.62)


def side(at, s):
    """A left-hand place, on side `s`."""
    return (at[0] * s, at[1], at[2])


def panel(p, points, color, thick=.05, off=(0, 0, 0), lining=None, role=INKED, w=.010, ao=True):
    """A flat plate through 3D `points` (its outside on them, counter-clockwise
    seen from outside), painted, with a lining. Returns its place and outline."""
    m, flat = on_plane([Vector(q) - Vector(off) for q in points])
    p(vm.slab(flat, thick, w, 1), color, m @ tr(0, 0, -thick * .5), role, ao=ao)
    if lining:
        cx, cy = (sum(q[i] for q in flat) / len(flat) for i in (0, 1))
        p(vm.slab([(cx + (x - cx) * .90, cy + (y - cy) * .90) for x, y in flat], .014, .004, 1), lining, m @ tr(0, 0, -thick - .004))
    return m, flat


def box_ring(x0, x1, y0, y1, z, s, back=False):
    """An upright rectangle facing +Z (or -Z), on side `s`."""
    q = [(x0 * s, y0, z), (x1 * s, y0, z), (x1 * s, y1, z), (x0 * s, y1, z)]
    return q if (s > 0) != back else q[::-1]


def flank(x, y0, y1, z0, z1, s):
    """An upright rectangle facing out sideways, on side `s`."""
    q = [(x * s, y0, z1), (x * s, y0, z0), (x * s, y1, z0), (x * s, y1, z1)]
    return q if s > 0 else q[::-1]


def tiles(p, m, rects, w, high, color, at=(0, 0), lift=.0035):
    """Painted diamonds (half sizes `w`, `high`) over `rects` of a plate."""
    out = []
    for x0, x1, y0, y1 in rects:
        for i in range(math.floor((x0 - at[0]) / w) - 1, math.ceil((x1 - at[0]) / w) + 2):
            for j in range(math.floor((y0 - at[1]) / high) - 1, math.ceil((y1 - at[1]) / high) + 2):
                if i % 2 or j % 2:
                    continue
                cx, cy = at[0] + i * w, at[1] + j * high
                poly = k.clip_rect([(cx + w, cy), (cx, cy + high), (cx - w, cy), (cx, cy - high)], x0, x1, y0, y1)
                if len(poly) > 2:
                    bm = h.bmesh.new()
                    bm.faces.new([bm.verts.new((x, y, lift)) for x, y in poly])
                    out.append(bm)
    p(vm.merge(*out), color, m, ao=False)


def strip(p, m, x, y, wide, high=.030, back="1C1A20"):
    """Team light on a dark plate, at (x, y) of a plate."""
    p(k.block(wide + .045, high + .026, .020, .006), back, m @ tr(x, y, .008))
    p.lit(k.block(wide, high, .020, .004), "team", m @ tr(x, y, .016))


def leg_pens(b):
    """The four legs: (number, side, hip, thigh, shin, foot)."""
    for i in range(4):
        yield i, 1 if i % 2 == 0 else -1, Pen(b, "_hips[%d]" % i), Pen(b, "_thighs[%d]" % i), Pen(b, "_shins[%d]" % i), Pen(b, "_feet[%d]" % i)


def rod(z0, z1, r0, r1, segs=12, dome=True):
    """A round limb along +Z with soft ends."""
    n = 5
    pts = [(lerp(r0, r1, i / n), lerp(z0, z1, i / n)) for i in range(n + 1)]
    return turned(([(r0 * .55, z0 - r0 * .45)] if dome else []) + pts + ([(r1 * .55, z1 + r1 * .45)] if dome else []), segs)


def coil(z0, z1, r, wire, turns, segs=14, sides=6):
    """A spring round +Z."""
    n = int(turns * segs)
    return vm.tube([(r * math.cos(math.tau * i / segs), r * math.sin(math.tau * i / segs), lerp(z0, z1, i / n)) for i in range(n + 1)], wire, sides)


def round_hole(r, y=.44, step=30):
    """Half a round hole's rim from top to bottom, left side: (x, y)."""
    return [(r * math.sin(math.radians(a)) if 0 < a < 180 else .004, y + r * math.cos(math.radians(a))) for a in range(0, 181, step)]


def half(p, at, s, z, x1, y0, y1, hole, color, thick=.05, back=False, ao=True):
    """Half a flat front (or back) wall with half the gun's hole cut out of its
    inner edge. `at` is its pivot. Returns its place and a function that turns
    (x from the middle, height) into its own coordinates."""
    pts = [(.004, y0, z)] if hole[-1][1] > y0 + .002 else []
    pts += [(x1, y0, z), (x1, y1, z), (.004, y1, z)] + [(x, y, z) for x, y in hole]
    pts = [(x * s, y, q) for x, y, q in pts]
    m, _ = panel(p, pts if (s > 0) != back else pts[::-1], color, thick, at, ao=ao)
    o = m.inverted() @ (Vector((0, 0, z)) - Vector(at))
    q = s * (-1 if back else 1)
    return m, lambda x, y: (o.x + x * q, o.y + y)


def patch(to, x0, x1, y0, y1):
    """A rectangle of such a half as (x0, x1, y0, y1) in its own coordinates."""
    a, c = to(x0, y0), to(x1, y1)
    return min(a[0], c[0]), max(a[0], c[0]), a[1], c[1]
