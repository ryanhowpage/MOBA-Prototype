"""Shared by the props Voyagers drop, throw or orbit (visuals/kit_props.gd):
paint roles, Capcom's crate, Accretor's wreckage and Orrery's globe. Made by
Opus 5.6 (Dec 2026) to match each owner's new model."""

import math

import bmesh
import numpy as np
import vm
from vm import Vector, lerp, rot, smoothstep, tr
from voyagers import o6kit as k

INK = "rgb:FFFFFF"            # painted per vertex, ink outline
PLAIN = "part:Paint"          # the same without an outline
METAL = "part:Paint+metal"
GLOW, TEAM = "part:Glow", "part:Team"


def flat(hexa):
    c = tuple(k.srgb(hexa))
    return lambda co: c


class Pen:
    """Adds pieces to one node of the model."""

    def __init__(self, b, node):
        self.b, self.at, self.bone = b, node, b.bone(node)

    def __call__(self, bm, color, local=None, role=PLAIN, crisp=True, ao=True):
        self.b.add(bm, role, self.bone, at=self.at, local=local, ao=ao, flat=crisp, color=color if callable(color) else flat(color))

    def lit(self, bm, role, local=None, crisp=True):
        self.b.add(bm, role, self.bone, at=self.at, local=local, ao=False, flat=crisp)


def disc(r, h, segs=12, cut=.004):
    """A turned part along +Y from 0 to h, open underneath."""
    return vm.lathe([(r, 0), (r, h - cut), (r - cut, h)], segs, False, True)


def hard(bm, deg=32):
    """Splits the sharp edges so a thin plate shades crisply."""
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    bmesh.ops.split_edges(bm, edges=[e for e in bm.edges if e.is_manifold and e.calc_face_angle(0) > math.radians(deg)])
    return bm


# ------------------------------------------------------------------ crates

CREAM, NAVY, DEEP, YELLOW, GOLD, ORANGE, STEEL = "F4ECD8", "39445A", "232A38", "F2DA62", "F0B23C", "D9682F", "A9B0B8"


def cross(s, d):
    """A plus sign in the XY plane, facing +Z."""
    a, c = s * .5, s * .17
    return vm.slab([(c, -a), (c, -c), (a, -c), (a, c), (c, c), (c, a), (-c, a), (-c, c), (-a, c), (-a, -c), (-c, -c), (-c, -a)], d, .004, 1)


def shield(s, d):
    """A heater shield with an open middle."""
    o = [(0, -.52), (.24, -.34), (.40, -.06), (.42, .36), (.20, .42), (0, .50), (-.20, .42), (-.42, .36), (-.40, -.06), (-.24, -.34)]
    bm = bmesh.new()
    loops = [[bm.verts.new((x * s * q, y * s * q, z)) for x, y in o] for q, z in ((1, d / 2), (1, -d / 2), (.66, -d / 2), (.66, d / 2))]
    for a, b in zip(loops, loops[1:] + loops[:1]):
        for i in range(10):
            j = (i + 1) % 10
            bm.faces.new((a[i], a[j], b[j], b[i]))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    return vm.merge(bm, k.plate([(x * s * .40, y * s * .40) for x, y in o], d, .003))


def chevrons(s, d):
    """Two arrows pointing up (+Y)."""
    v = [(-.44, -.16), (0, .20), (.44, -.16), (.44, .06), (0, .44), (-.44, .06)]
    v = [(x * s, y * s) for x, y in v]
    return vm.merge(*[vm.moved(vm.slab(v, d, .004, 1), tr(0, y * s, 0)) for y in (.10, -.34)])


def crate(b, sign, extras):
    """The supply crate: the drone's flight box, full size. `sign(size, deep)`
    is its emblem; `extras(p)` bolts on what sets the kind apart."""
    p, lid = Pen(b, ""), Pen(b, "Lid")
    p(k.block(.560, .420, .560, .014), CREAM, tr(0, .285, 0), INK, ao=False)
    # A yellow frame, navy corner posts and steel shock feet.
    for y in (.094, .476):
        for a in range(4):
            p(k.block(.520, .056, .040, .008), YELLOW, tr(0, y, 0) @ rot(y=90 * a) @ tr(0, 0, .286), INK)
    for sx in (-1, 1):
        for sz in (-1, 1):
            c = tr(.278 * sx, 0, .278 * sz)
            p(k.block(.092, .440, .092, .016), NAVY, c @ tr(0, .286, 0), INK)
            for y in (.200, .372):
                p(k.block(.100, .026, .100, .005), GOLD, c @ tr(0, y, 0))
            p(vm.lathe([(.030, .024), (.030, .090)], 8, False, False), STEEL, c, METAL, False)
            p(vm.lathe([(.058, .0), (.062, .012), (.050, .030), (.024, .036)], 8), DEEP, c, INK)
    for a in range(4):
        f = rot(y=90 * a) @ tr(0, .285, .280)
        for x in (-.196, .196):  # ribs
            p(k.bar(.022, .300, .024), "D8CDB4", f @ tr(x, 0, 0))
        # The light bars of its kind, low on every side.
        for x in (-.112, .112):
            p.lit(k.bar(.120, .024, .018), GLOW, f @ tr(x, -.132, .006))
        if a % 2 == 0:  # front and back: the lit sign on a dark plate
            p(k.plate(k.chamfered(.260, .220, .040), .020, .005), NAVY, f @ tr(0, .012, .008), INK)
            p.lit(sign(.160, .014), GLOW, f @ tr(0, .012, .022))
    extras(p)
    # Team light under the lid, on all four sides.
    for a in range(4):
        p.lit(k.bar(.470, .030, .020), TEAM, rot(y=90 * a) @ tr(0, .520, .284))
    # The lid, hinged at the back, with the big sign that reads from above.
    top = tr(0, 0, .30)
    lid(k.block(.590, .050, .590, .016, (.95, .95)), CREAM, top @ tr(0, .012, 0), INK, ao=False)
    lid(k.block(.450, .036, .450, .012, (.93, .93)), NAVY, top @ tr(0, .050, 0), INK)
    lid.lit(sign(.330, .030), GLOW, top @ tr(0, .072, 0) @ rot(x=-90))
    for x in (-.150, .150):
        lid(vm.merge(k.block(.080, .034, .040, .006), vm.moved(vm.cylinder(.018, .018, .110, 8), tr(-.0, .012, -.018) @ rot(z=90) @ tr(0, -.055, 0))), STEEL, tr(x, .006, .010), METAL)
        lid(k.block(.066, .070, .026, .006), ORANGE, top @ tr(x, -.014, .300))
    for x in (-1, 1):  # grab rails along the lid
        lid(vm.tube([(.246 * x, .030, .150), (.250 * x, .078, .165), (.250 * x, .078, .435), (.246 * x, .030, .450)], .012, 6), GOLD, None, PLAIN, False)


# ------------------------------------------------------------------ wreckage

HULLGOLD, IRON, BOLT, COPPER, TEAL, STONE, RUST, SOLAR = "D2A23C", "3A3E4A", "B4B8C0", "C4703A", "3C7F88", "8A7652", "9A5630", "2B4F92"


def stone(seed, r):
    """A broken rock with crisp faces: the hull of points on an ellipsoid."""
    rng = np.random.default_rng(seed)
    pts = []
    for i in range(15):
        y = 1 - 2 * (i + .5) / 15
        a = math.pi * (1 + 5 ** .5) * i + rng.normal(0, .25)
        q = math.sqrt(1 - y * y)
        s = 1 - rng.uniform(0, .16)
        pts.append((math.cos(a) * q * r[0] * s, y * r[1] * s, math.sin(a) * q * r[2] * s))
    return k.shard(pts, .007)


def torn(w, h, depth, bend=.0):
    """A hull plate with one ripped side, a little bent."""
    o = [(-.5, -.5), (.34, -.5), (.5, -.30), (.36, -.12), (.52, .06), (.33, .22), (.44, .5), (-.40, .5), (-.5, .40)]
    bm = k.plate([(x * w, y * h) for x, y in o], depth, .004)
    return vm.deform(bm, lambda co: Vector((co.x, co.y, co.z + bend * (co.x * co.x) / w)))


def screw(s):
    """A thick bolt along Y, head up, centered."""
    return vm.merge(k.bevel(vm.moved(vm.cylinder(.62 * s, .62 * s, .42 * s, 6), tr(0, .35 * s, 0)), .05 * s), vm.moved(vm.cylinder(.32 * s, .32 * s, 1.1 * s, 9), tr(0, -.75 * s, 0)),
                    *[vm.moved(vm.cylinder(.38 * s, .38 * s, .08 * s, 9), tr(0, (-.62 + .22 * i) * s, 0)) for i in range(4)])


def nut(r, h):
    """A hex nut facing +Z."""
    bm = bmesh.new()
    loops = [[bm.verts.new((math.cos(math.pi / 3 * i) * q, math.sin(math.pi / 3 * i) * q, z)) for i in range(6)] for q, z in ((r, h / 2), (r, -h / 2), (r * .55, -h / 2), (r * .55, h / 2))]
    for i in range(4):
        for j in range(6):
            bm.faces.new((loops[i][j], loops[i][(j + 1) % 6], loops[(i + 1) % 4][(j + 1) % 6], loops[(i + 1) % 4][j]))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    return k.bevel(bm, r * .08)


def ember(b):
    """The pull that holds a clump together: a hot core and two streaks of
    dust round it, like the ring Accretor wears."""
    p = Pen(b, "")
    p.lit(vm.moved(stone(5, (.074, .074, .074)), tr(0, .230, 0)), GLOW)
    m = tr(0, .215, 0) @ rot(x=9, z=6)
    for r, a0, a1, w in ((.285, 10, 150, .011), (.292, 190, 330, .011), (.262, 120, 215, .007)):
        pts, secs = [], []
        for i in range(13):
            t = i / 12
            a, q = math.radians(lerp(a0, a1, t)), w * max(.1, math.sin(math.pi * t) ** .6)
            pts.append((math.sin(a) * r, 0, math.cos(a) * r))
            secs.append([(0, -q), (q * .6, 0), (0, q), (-q * .6, 0)])
        p.lit(k.sweep(pts, (0, 1, 0), secs), GLOW, m)


# ------------------------------------------------------------------ planets

BRASS, IVORY = "D9A74C", "EFE4CB"
R = .15


def globe(b):
    """The lit ball in a brass half cradle, a team light on its pole."""
    p = Pen(b, "")
    p.lit(vm.ellipsoid(R, R, R, 22, 14), GLOW, None, False)
    ring = R + .030
    pts = [(0, math.cos(math.radians(a)) * ring, math.sin(math.radians(a)) * ring) for a in range(0, 181, 15)]
    p(k.sweep(pts, (1, 0, 0), k.chamfered(.026, .016, .005)), BRASS, rot(y=180), INK)
    for e in (-1, 1):
        p(vm.lathe([(.024, -.012), (.030, .0), (.022, .016), (.012, .026)], 10), BRASS, tr(0, (ring - .008) * e, 0) @ rot(x=0 if e > 0 else 180), METAL, False)
    p.lit(vm.ellipsoid(.036, .032, .036, 10, 7), TEAM, tr(0, ring + .034, 0), False)
    p.lit(vm.ellipsoid(.020, .020, .020, 8, 5), TEAM, tr(0, -ring - .024, 0), False)
    return p


def belt(p, lat, wide, color, tilt=0.0):
    pts = [(math.cos(math.radians(a)) * (R + .003), math.sin(math.radians(a)) * (R + .003)) for a in (lat - wide, lat, lat + wide)]
    p(vm.lathe(pts, 22, False, False), color, rot(x=tilt), PLAIN, False, False)


def land(p, yaw, pitch, rx, ry, color, turn=0.0):
    p(vm.moved(vm.ellipsoid(rx, ry, .007, 9, 4), tr(0, 0, R)), color, rot(y=yaw) @ rot(x=-pitch) @ rot(z=turn), PLAIN, False, False)
