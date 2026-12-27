"""Shapes shared by the Reactor, the Spire Beacon and the Siege Walker (Opus
5.6, Dec 2026): lean round parts, faceted energy cores and the objectives'
walkable hex deck."""

import math

import bmesh
import vm
from vm import merge, rot, slab, tr
from voyagers import o6kit as k

from npcs._o6 import _gam, _lin, flat_tone

# What the looks' paints come out as once their surface detail is laid on.
ALLOY = "8C95A7"
FLAT = rot(90, 0, 0)       # a plate drawn in XY, laid on the floor (its Y runs along +Z)
ALONG_Z = rot(90, 0, 0)    # a rod built up +Y, turned to run along +Z
ALONG_X = rot(0, 0, -90)   # the same, along +X


METAL = "rgb:FFFFFF+metal"
BRASS = "brass"


def few_surfaces(b, metal_only):
    """Draws all of a node's trim and brass as one white metal surface colored
    per vertex. On nodes whose name starts with one of `metal_only` the paint
    joins it, so a small moving part is a single surface."""
    add = b.add

    def merged(bm, role, weights, at="", color=None, **kw):
        base = role.split("+")[0]
        if base in ("trim", BRASS) or (base == "paint" and at.startswith(metal_only)):
            fixed = color and color(vm.Vector())
            if base == "paint":
                # A paint tone multiplies the look's paint: work out its result.
                fixed = tuple(_gam(_lin(c) * _lin(p)) for c, p in zip(fixed or (1, 1, 1), k.srgb(ALLOY)))
            else:
                fixed = tuple(k.srgb({"trim": "2A2F3A", BRASS: "B08A4A"}[base]))
            role, color = METAL, lambda co: fixed
        add(bm, role, weights, at=at, color=color, **kw)
    b.add = merged


def spin(profile, segs=16, cap0=True, cap1=True, phase=0.0):
    """Spins (radius, y) points round Y, one ring per point (vm.lathe adds
    more). A closed profile (first point = last) makes a ring."""
    bm = bmesh.new()
    closed = profile[0] == profile[-1]
    pts = profile[:-1] if closed else profile
    loops = [[bm.verts.new((r * math.sin(2 * math.pi * (i + phase) / segs), y, r * math.cos(2 * math.pi * (i + phase) / segs)))
              for i in range(segs)] for r, y in pts]
    for a, b in list(zip(loops, loops[1:])) + ([(loops[-1], loops[0])] if closed else []):
        for i in range(segs):
            j = (i + 1) % segs
            bm.faces.new((a[i], a[j], b[j], b[i]))
    if not closed:
        if cap0:
            bm.faces.new(loops[0])
        if cap1:
            bm.faces.new(loops[-1])
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    return bm


def rod(r0, r1, h, segs=12, w=0.012, phase=0.0):
    """A cylinder up +Y from 0 to h with chamfered rims."""
    return spin([(r0 - w, 0.0), (r0, w), (r1, h - w), (r1 - w, h)], segs, phase=phase)


def beam(points, side, sections, w=0.016):
    """k.sweep with its edges cut, for armor carried along a curve."""
    return k.bevel(k.sweep(points, side, sections), w)


def rect(a, b):
    return [(-a, -b), (a, -b), (a, b), (-a, b)]


def hexagon(r):
    """Corners on the Z axis, like the game's six-sided cylinders."""
    return [(r * math.sin(math.radians(60 * i)), r * math.cos(math.radians(60 * i))) for i in range(6)]


def hazard(w, h, d, n):
    """Slanted warning bars for the front of a (w x h) sign: lay them over a
    dark plate. `d` is their depth."""
    p = w / n
    return merge(*[slab([(x, -h / 2), (x + p * .5, -h / 2), (x + p * .5 + h * .5, h / 2), (x + h * .5, h / 2)], d, 0)
                   for x in [-w / 2 - h * .25 + p * (j + .25) for j in range(n)]])


def facets(bm, share):
    """Splits a cut stone into two by `share(normal, center)` (True goes to
    the first), so its faces can glow at two strengths."""
    out = []
    for keep in (True, False):
        c = bm.copy()
        c.normal_update()
        bmesh.ops.delete(c, geom=[f for f in c.faces if bool(share(f.normal, f.calc_center_median())) != keep], context='FACES')
        out.append(c)
    return out


def sector(i):
    """Turns a piece built along +Z to deck side `i` (0 to 5)."""
    return rot(0, 30 + 60 * i, 0)


def deck(b, r, rings, trenches=(), inner=1.5):
    """A hex deck of radius `r` on the Deck node: a dark tray, plates in
    `rings` (inner and outer distance to the side), a service strip up the
    middle of every side, capped corners. Sides in `trenches` are left open
    in the middle for a conduit."""
    d = b.bone("Deck")
    tan = math.tan(math.radians(30))
    b.add(slab(hexagon(r + 0.21), 0.045, 0.012, 1), "trim", d, at="Deck", local=tr(0, 0.0, 0) @ FLAT, flat=True)
    b.add(slab(hexagon(r - 0.02), 0.03, 0.005, 1), "paint", d, at="Deck", local=tr(0, 0.015, 0) @ FLAT, color=flat_tone("4C525E", ALLOY), ao=False, flat=True)
    tones = [flat_tone(c, ALLOY) for c in ("858C9A", "747B89", "656C7A")]
    ochre = flat_tone("8C7242", ALLOY)
    for i in range(6):
        for n, (z0, z1) in enumerate(rings):
            half = 0.26 if i in trenches else 0.17
            for s in (-1, 1):
                o = [(s * half, z0), (s * (z0 * tan - 0.028), z0), (s * (z1 * tan - 0.028), z1), (s * half, z1)]
                if n == len(rings) - 1:
                    # The last ring steps back from the corner cap.
                    o[2:3] = [(s * (z1 * tan - 0.42), z1), (s * (z1 * tan - 0.42 + 0.17), z1 - 0.29)]
                    o[2], o[3] = o[3], o[2]
                b.add(slab(o if s > 0 else o[::-1], 0.036, 0.012, 1), "paint", d, at="Deck", local=sector(i) @ tr(0, 0.028, 0) @ FLAT, ao=False,
                      color=tones[(n + (i % 2)) % 2] if n < len(rings) - 1 else tones[2], flat=True)
                if n > 0:
                    for z in (z0 + 0.14, z1 - 0.14):
                        b.add(k.bar(0.07, 0.012, 0.07), "trim", d, at="Deck", local=sector(i) @ tr(s * (half + 0.13), 0.049, z))
            if i not in trenches:
                b.add(k.block(0.24, 0.03, z1 - z0 - 0.02, 0.008), "trim", d, at="Deck", local=sector(i) @ tr(0, 0.03, (z0 + z1) / 2), flat=True)
                m = max(2, int((z1 - z0) / 0.26))
                for j in range(m):
                    b.add(k.bar(0.19, 0.012, 0.09), "paint", d, at="Deck", local=sector(i) @ tr(0, 0.049, z0 + (z1 - z0) * (j + 0.5) / m), color=tones[2])
        # Ochre corner cap.
        c = rot(0, 60 * i, 0)
        b.add(slab([(0, r + 0.12), (-0.52, r - 0.18), (-0.36, r - 0.46), (0, r - 0.26), (0.36, r - 0.46), (0.52, r - 0.18)], 0.05, 0.012, 1), "paint", d, at="Deck",
              local=c @ tr(0, 0.034, 0) @ FLAT, color=ochre, ao=False, flat=True)
