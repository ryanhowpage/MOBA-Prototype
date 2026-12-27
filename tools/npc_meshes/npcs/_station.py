"""Shared by the base structures (core, lane gate, fountain turret): the
shapes that make them one family with the tower. Made by Opus 5.6 (Dec 2026).

Pale armor slabs bolted over a dark core, team light in the slots between
them, stepped pads with a light per side, sprung legs with ochre pistons, and
jointed claws round whatever gives off energy, inside a broken ring.
"""

import math

import bmesh
import vm
from vm import lerp, rot, tr
from voyagers import o6kit as k

from npcs._o6 import STRUCTURE, dark_trim, flat_tone

STEEL = flat_tone("8B93A2", STRUCTURE)
OCHRE = flat_tone("B08C4E", STRUCTURE)
DARK = flat_tone("2A2E38", "9BA2AF")  # on trim
BLACK = flat_tone("2A2E38", STRUCTURE)  # the same on paint
SEAM = flat_tone("0C0E12", STRUCTURE)
IRON = flat_tone("5C6372", STRUCTURE)


def one_paint(b, root):
    """Dark trim on `root` in the tower's color. On every moving node the trim
    becomes dark paint instead, so each costs one painted surface."""
    dark_trim(b, "5C6372", "9BA2AF")
    add = b.add

    def painted(bm, role, bone, **kw):
        if role.startswith("trim") and bone != root:
            role = "paint"
            kw["color"] = {None: IRON, DARK: BLACK}.get(kw.get("color"), kw.get("color"))
        add(bm, role, bone, **kw)
    b.add = painted


def prism(rings, sides, w=0.02):
    """A many-sided block from (y, flat radius) rings, a flat side toward +Z,
    with its edges cut (add it with flat=True)."""
    bm = bmesh.new()
    loops = []
    for y, r in rings:
        c = r / math.cos(math.pi / sides)
        loops.append([bm.verts.new((c * math.sin(a), y, c * math.cos(a))) for a in [2 * math.pi * (i + 0.5) / sides for i in range(sides)]])
    for a, b in zip(loops, loops[1:]):
        for i in range(sides):
            j = (i + 1) % sides
            bm.faces.new((a[i], a[j], b[j], b[i]))
    bm.faces.new(list(reversed(loops[0])))
    bm.faces.new(loops[-1])
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    return k.bevel(bm, w) if w else bm


def hoop(y0, y1, r, sides, thick):
    """A many-sided ring band, a flat side toward +Z."""
    bm = bmesh.new()
    loops = []
    for y, q in ((y0, r), (y1, r), (y1, r - thick), (y0, r - thick)):
        c = q / math.cos(math.pi / sides)
        loops.append([bm.verts.new((c * math.sin(a), y, c * math.cos(a))) for a in [2 * math.pi * (i + 0.5) / sides for i in range(sides)]])
    for a, b in zip(loops, loops[1:] + loops[:1]):
        for i in range(sides):
            j = (i + 1) % sides
            bm.faces.new((a[i], a[j], b[j], b[i]))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    return bm


def quad(w, d):
    """A claw or leg section: full width outside, narrower inside."""
    return [(-w, -d), (w, -d), (w * 0.55, d), (-w * 0.55, d)]


def beam(points, sizes):
    """A tapering bar through `points` in the YZ plane; sizes are half widths
    (across, deep)."""
    return k.sweep(points, (1, 0, 0), [quad(w, d) for w, d in sizes])


def bolt(b, bone, m, r=0.036, at=""):
    b.add(vm.ellipsoid(r, r, r * 0.66, 6, 4), "trim+metal", bone, at=at, local=m)


def piston(b, bone, m, p0, p1, r, at=""):
    """A dark rod from p0 to p1 with an ochre sleeve on its lower half."""
    p = [tuple(lerp(a, c, t) for a, c in zip(p0, p1)) for t in (0.0, 0.10, 0.55, 1.0)]
    b.add(vm.tube([p[0], p[3]], r, 8), "trim+metal", bone, at=at, local=m)
    b.add(vm.tube([p[1], p[2]], r * 1.55, 8), "paint", bone, at=at, local=m, color=OCHRE)


def claw(b, bone, at, m, lower, upper, s, glow):
    """A jointed claw: dark forearm, pale hooked blade, knuckle pin and a lit
    seam inside the blade. `s` scales the widths (1 = the tower's)."""
    b.add(beam(lower, [(0.13 * s, 0.09 * s), (0.12 * s, 0.08 * s), (0.10 * s, 0.07 * s)]), "trim", bone, at=at, local=m, flat=True)
    b.add(beam(upper, [(0.13 * s, 0.08 * s), (0.15 * s, 0.10 * s), (0.11 * s, 0.08 * s), (0.015 * s, 0.012 * s)]), "paint", bone, at=at, local=m, flat=True)
    y, z = lower[-1][1] - 0.03 * s, lower[-1][2]
    b.add(vm.cylinder(0.085 * s, 0.085 * s, 0.30 * s, 10, 0.015 * s), "trim+metal", bone, at=at, local=m @ tr(0.15 * s, y, z) @ rot(0, 0, 90))
    seam = [(0, lerp(p[1], q[1], t), lerp(p[2], q[2], t) - 0.10 * s) for p, q, t in ((upper[0], upper[1], 0.35), (upper[1], upper[2], 0.0), (upper[1], upper[2], 0.85))]
    b.add(vm.tube(seam, 0.026 * s, 5, [0.012 * s, 0.028 * s, 0.010 * s]), glow, bone, at=at, local=m, ao=False)


def broken_ring(b, bone, at, r, s, glow, local=None, n=3, thin=0.03, gap=0.23):
    """Armored arcs round the Y axis with a pale block and a lit seam on each.
    `thin` is the half height of their ends, `gap` the open share."""
    local = local if local is not None else tr()
    half = 180.0 / n * (1.0 - gap)
    for i in range(n):
        m = local @ rot(0, 360.0 / n * i, 0)
        a = [math.radians(lerp(-half, half, j / 9)) for j in range(10)]
        b.add(k.sweep([(r * math.sin(t), 0.0, r * math.cos(t)) for t in a], (0, 1, 0),
                      [[(-w, -0.028 * s), (w, -0.028 * s), (w, 0.028 * s), (-w, 0.028 * s)] for w in [(thin + 0.05 * math.sin(math.pi * j / 9)) * s for j in range(10)]]),
              "trim+metal", bone, at=at, local=m, flat=True)
        b.add(k.block(0.17 * s, 0.19 * s, 0.09 * s, 0.02 * s), "paint", bone, at=at, local=m @ tr(0, 0, r + 0.015 * s), flat=True)
        b.add(k.block(0.05 * s, 0.12 * s, 0.10 * s, 0.01 * s), glow, bone, at=at, local=m @ tr(0, 0, r + 0.02 * s), ao=False, flat=True)


def slit(b, bone, m, s, glow, at=""):
    """The tower's lit arrow slit in a dark frame."""
    b.add(k.block(0.30 * s, 0.56 * s, 0.05 * s, 0.02 * s), "trim", bone, at=at, local=m, color=DARK, flat=True)
    b.add(k.plate([(-0.06 * s, -0.18 * s), (0.06 * s, -0.18 * s), (0.06 * s, 0.12 * s), (0.0, 0.20 * s), (-0.06 * s, 0.12 * s)], 0.03 * s, 0.006 * s), glow, bone, at=at,
          local=m @ tr(0, 0, 0.03 * s), ao=False, flat=True)


def vent(b, bone, m, w, h, n, at=""):
    """A dark recess with slanted slats."""
    b.add(k.block(w, h, 0.05, 0.015), "trim", bone, at=at, local=m, color=DARK, flat=True)
    for j in range(n):
        b.add(k.bar(w * 0.84, h / n * 0.34, 0.05), "paint", bone, at=at, local=m @ tr(0, h * ((j + 0.5) / n - 0.5) * 0.88, 0.025) @ rot(25, 0, 0), color=STEEL)


def hazard(b, bone, m, w, h, n, at=""):
    """A dark strip with slanted ochre warning stripes, facing +Z."""
    b.add(k.block(w, h, 0.03, 0.006), "paint", bone, at=at, local=m, color=BLACK, flat=True)
    p = w / n
    for i in range(n):
        x = -w / 2 + p * (i + 0.12)
        b.add(k.plate([(x, -h * 0.42), (x + p * 0.42, -h * 0.42), (x + p * 0.76, h * 0.42), (x + p * 0.34, h * 0.42)], 0.02, 0.0), "paint", bone, at=at, local=m @ tr(0, 0, 0.012), color=OCHRE, flat=True)
