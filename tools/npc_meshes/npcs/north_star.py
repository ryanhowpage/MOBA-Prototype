"""Lodestar's North Star: her own head star (tools/voyager_meshes/voyagers/
lodestar.py) grown to two meters, turning flat above the ground inside a
bearing ring. Needles are half light and half gold, so it reads as a
compass rose from the match camera; the ring is navy sky with a route of gold
stars, brass rims, bearing marks and the team's light round its edge.

Pivots: Spin (the star), Ring (the bearing ring, still by default).
Made by Opus 5.6 (Dec 2026)."""

import math

import bmesh
import vm
from vm import Vector, rot, tr
from voyagers import o6kit as k

from npcs._walls import METAL, PLAIN, TEAM, Pen, decals

BRASS, GOLD, PALE, SKY, WHITE = "E0A84C", "FFC352", "FFE6A6", "1D3354", "ECEAE2"


def needle(tip, w, d, sides):
    """The faces of a four-sided spike along +Z whose x * y has sign `sides`."""
    bm = bmesh.new()
    for sx in (1, -1):
        for sy in (1, -1):
            if sx * sy != sides:
                continue
            f = bm.faces.new([bm.verts.new(q) for q in ((0, 0, tip), (sx * w, 0, 0), (0, sy * d, 0))])
            f.normal_update()
            if f.normal.dot(Vector((sx, sy, 0))) < 0:
                f.normal_flip()
    return bm


def star4(r, waist):
    pts = []
    for i in range(8):
        a = math.pi * i / 4
        q = r if i % 2 == 0 else waist
        pts.append((q * math.sin(a), q * math.cos(a)))
    return pts


def build(b):
    p = Pen(b, "Spin")
    # Four long needles out, one up and a longer one down toward the ground.
    for i in range(4):
        m = rot(y=90 * i)
        p.lit(needle(.81, .165, .115, 1), "part:Ray", m)
        p.lit(needle(.81, .165, .115, -1), "part:Gold", m)
        m = rot(y=45 + 90 * i)
        p.lit(needle(.47, .105, .080, 1), "part:Ray", m)
        p.lit(needle(.47, .105, .080, -1), "part:Gold", m)
    for m, tip in ((rot(x=-90), .46), (rot(x=90), .62)):
        p.lit(needle(tip, .115, .115, 1), "part:Ray", m)
        p.lit(needle(tip, .115, .115, -1), "part:Gold", m)
    # The lamp in the middle, held in a brass gimbal.
    p.lit(vm.ellipsoid(.175, .175, .175, 16, 10), "part:Core", flat=False)
    p(vm.torus(.225, .026, 24, 6), BRASS, flat=False)
    for i in range(4):
        p(vm.ellipsoid(.040, .040, .040, 8, 5), BRASS, rot(y=45 + 90 * i) @ tr(0, 0, .235), flat=False)

    ring(b)


def ring(b):
    p = Pen(b, "Ring")
    n = 48
    circle = lambda r, y=0.0: [(r * math.cos(2 * math.pi * i / n), y, r * math.sin(2 * math.pi * i / n)) for i in range(n)]
    # The band of sky, its brass rims and the team light round the outside.
    p(k.sweep(circle(.945), (0, 1, 0), [(-.022, -.086), (.022, -.086), (.022, .086), (-.022, .086)], close=True), SKY, flat=True)
    for r in (.858, 1.032):
        p(k.sweep(circle(r), (0, 1, 0), [(-.036, 0), (0, -.017), (.036, 0), (0, .017)], close=True), BRASS, None, METAL)
    p.lit(k.sweep(circle(1.060), (0, 1, 0), [(-.028, -.016), (.028, -.016), (.028, .016), (-.028, .016)], close=True), TEAM)
    # Bearing marks and a route of stars, on both faces.
    for face in (0, 180):
        turn = rot(x=face)
        marks, stars = [], []
        for i in range(32):
            a = 2 * math.pi * (i + .5) / 32
            if i % 4 in (1, 2):
                continue
            c, s = math.sin(a), math.cos(a)
            marks.append([(c * r + s * w, s * r - c * w) for r, w in ((.888, -.008), (.888, .008), (.935, .008), (.935, -.008))])
        for i, (deg, q) in enumerate(((22, .056), (52, .040), (68, .060), (112, .044), (140, .062), (158, .040), (203, .058), (232, .046),
                                      (247, .062), (293, .044), (318, .060), (340, .040))):
            a = math.radians(deg)
            stars.append([(x + .955 * math.sin(a), y + .955 * math.cos(a)) for x, y in star4(q, q * .36)])
        lay = turn @ tr(0, .0235, 0) @ rot(x=-90)
        p(decals(marks), PALE, lay, PLAIN, ao=False)
        for s in stars:  # a star is not convex: fan it from its middle
            cx, cy = sum(q[0] for q in s) / 8, sum(q[1] for q in s) / 8
            p(decals([[(cx, cy), s[j], s[(j + 1) % 8]] for j in range(8)]), GOLD, lay, PLAIN, ao=False)
    # Four pointers on the ring, the north one longer, like the points on hers.
    for i in range(4):
        far = .165 if i == 0 else .105
        p(k.shard([(0, 0, far), (.052, 0, 0), (-.052, 0, 0), (0, .034, 0), (0, -.034, 0), (0, 0, -.13)], 0), GOLD if i == 0 else BRASS, rot(y=90 * i) @ tr(0, 0, 1.045))
