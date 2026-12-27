"""Shared by the Opus 5.6 salvage machines (the Hauler and the drones): their
worn work-yard paint, warning stripes with crisp edges, and a few hard shapes."""

import math

import bmesh
import vm
from vm import Vector, rot, tr
from voyagers import o6kit as k

INK = "rgb:FFFFFF"  # painted per vertex, ink outlined
OCHRE, SAND, RUST = "C08A35", "BBAE90", "84492C"
STEEL, IRON, SOOT = "868A92", "50525A", "2B2C32"
FANG, SAFETY = "E6DDC6", "E9B93A"


def flat(hexa):
    c = tuple(k.srgb(hexa))
    return lambda co: c


def worn(hexa, amount=0.6, scale=6.0, to=RUST):
    """Paint with rust creeping in by patches."""
    a, r = k.srgb(hexa), k.srgb(to)

    def fn(co):
        n = (math.sin(co.x * scale * 1.7 + 1.3) + math.sin(co.y * scale * 2.1 + co.z * 5.0) + math.sin(co.z * scale * 1.3 - co.x * 7.0)) / 3
        return tuple(a + (r - a) * min(1.0, max(0.0, n - 0.1) * 2.2) * amount)
    return fn


class Stripes:
    """Warning stripes across `axis`, one light and one dark band per `pitch`.
    cut() slices a piece along them, so each band keeps a crisp edge; pass the
    object itself as the piece's color."""

    def __init__(self, axis, pitch, light=OCHRE, dark=SOOT, off=0.0):
        self.n = Vector(axis).normalized()
        self.half = pitch * 0.5
        self.off = off
        self.colors = (tuple(k.srgb(light)), tuple(k.srgb(dark)))

    def at(self, co):
        return self.n.dot(co) / self.half + self.off

    def __call__(self, co):
        return self.colors[math.floor(self.at(co)) % 2]

    def cut(self, bm):
        v = [self.at(q.co) for q in bm.verts]
        for i in range(math.ceil(min(v)), math.floor(max(v)) + 1):
            geom = list(bm.verts) + list(bm.edges) + list(bm.faces)
            c = bmesh.ops.bisect_plane(bm, geom=geom, plane_co=self.n * ((i - self.off) * self.half), plane_no=self.n)
            bmesh.ops.split_edges(bm, edges=[e for e in c["geom_cut"] if isinstance(e, bmesh.types.BMEdge)])
        for q in list(bm.verts):   # a hair to its own side of the cut
            if q.link_faces:
                m = sum((f.calc_center_median() for f in q.link_faces), Vector()) / len(q.link_faces)
                q.co += self.n * (0.0004 if self.at(m) > self.at(q.co) else -0.0004)
        return bm


def beam(points, sizes, c=0.25, side=(1, 0, 0)):
    """A chamfered beam through `points`, (width along side, depth) at each."""
    return k.sweep(points, side, [k.chamfered(w, d, min(w, d) * c) for w, d in sizes])


def disc(r, w, segs=12, x=0.0):
    """A drum across X, centered on x."""
    return vm.moved(vm.cylinder(r, r, w, segs), tr(x, 0, 0) @ rot(0, 0, 90) @ tr(0, -w * 0.5, 0))


def facing(outline, thick, w=0.012):
    """A plate drawn as (z, y) seen from the side, `thick` across X."""
    return vm.moved(k.plate(outline, thick, w), rot(0, -90, 0))


def armor(top, thick, w=0.016, spread=0.03, s=1):
    """A bevelled armor plate: `top` is its outer face as points (x, y, z),
    mirrored to side `s`; the back is `thick` lower and a little wider."""
    cx, cz = (sum(p[i] for p in top) / len(top) for i in (0, 2))
    pts = []
    for x, y, z in top:
        q = Vector((x - cx, 0, z - cz))
        q = q.normalized() * spread if q.length > 1e-6 else q
        pts += [(x * s, y, z), ((x + q.x) * s, y - thick, z + q.z)]
    return k.shard(pts, w)


def arc(r, a0, a1, w, h, n=5, c=0.012):
    """A piece of a ring round Y at radius r (its middle), `w` across and `h`
    tall, from a0 to a1 degrees (0 = +Z)."""
    pts = []
    for i in range(n + 1):
        a = math.radians(vm.lerp(a0, a1, i / n))
        pts.append((r * math.sin(a), 0, r * math.cos(a)))
    return k.sweep(pts, (0, 1, 0), k.chamfered(h, w, c))


def hoop(r, w, h, n=20, c=0.012):
    """A whole ring round Y with the same section as arc()."""
    pts = [(r * math.sin(2 * math.pi * i / n), 0, r * math.cos(2 * math.pi * i / n)) for i in range(n)]
    return k.sweep(pts, (0, 1, 0), k.chamfered(h, w, c), close=True)


def blade(r0, r1, w0, w1, thick, pitch=14.0, sweep=0.0):
    """A rotor blade along +X, its flat face up, pitched and swept back."""
    o = [(r0, -w0 * 0.45), (r1 - w1 * 0.4, -w1 * 0.55 - sweep), (r1, -w1 * 0.1 - sweep), (r1 - w1 * 0.2, w1 * 0.45 - sweep), (r0, w0 * 0.55)]
    return vm.moved(k.plate(o, thick, 0), rot(-90 + pitch, 0, 0))


def crisp(bm):
    """Splits every edge, so a small facetted piece keeps hard corners."""
    bmesh.ops.split_edges(bm, edges=list(bm.edges))
    return bm


def tooth(h, w, d, lean=0.0):
    """A four-sided tooth pointing up (+Y), its root sunk 0.02."""
    return crisp(k.shard([(x * w / 2, -0.02, z * d / 2) for x in (-1, 1) for z in (-1, 1)] + [(0, h, lean)], 0))
