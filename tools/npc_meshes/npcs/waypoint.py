"""Meridian's Waypoint: a surveyor's tripod with a banded leg set, a brass head
with a graduated plate, the marker crystal turning in a brass cage above it, a
checkered pennant on a short mast and a plumb bob hanging under the head.

Pivots: Spin (the crystal and its cage), Flag (from the mast), Plumb (from the
head). The ring of team light on the ground is kept.
Made by Opus 5.6 (Dec 2026)."""

import math

import vm
from vm import Vector, rot, tr
from voyagers import o6kit as k

from npcs._survey import BRASS, CHART, DEEP, NAVY, OLD_BRASS, PALE, RED, checker
from npcs._walls import INK, METAL, PLAIN, TEAM, Pen, rod


def build(b):
    p = Pen(b)
    # Legs: two pale rails up top, a navy shank below, a brass shoe and spike.
    for i in range(3):
        a = 2 * math.pi * i / 3
        out = Vector((math.cos(a), 0, math.sin(a)))
        top, foot = out * .085 + Vector((0, 1.10, 0)), out * .46 + Vector((0, .02, 0))
        side = Vector((-out.z, 0, out.x))
        at = lambda t: top.lerp(foot, t)
        for s in (-1, 1):
            p(k.sweep([at(0) + side * .055 * s, at(.60) + side * .026 * s], side, k.chamfered(.026, .040, .006)), PALE)
        p(k.sweep([at(.42), at(.92)], side, k.chamfered(.036, .040, .008)), NAVY)
        p.lit(k.sweep([at(.70), at(.80)], side, k.chamfered(.054, .058, .010)), TEAM)
        for t in (.44, .58):
            p(k.sweep([at(t - .018), at(t + .018)], side, k.chamfered(.092, .062, .012)), BRASS, None, METAL)
        p(k.sweep([at(.90), at(.95), at(1.0)], side, [k.chamfered(q, q, q * .2) for q in (.062, .058, .010)]), OLD_BRASS)
    # Spreader ring between the legs.
    p(vm.moved(vm.torus(.215, .011, 18, 4), tr(0, .755, 0)), OLD_BRASS, None, METAL, flat=False)
    # Head: a navy drum, the graduated plate and its brass rims.
    p(vm.lathe([(.075, 1.045), (.135, 1.075), (.150, 1.115), (.150, 1.150), (.120, 1.165)], 16), NAVY, flat=False)
    p(rod(1.150, 1.172, .200, 20), PALE)
    p(vm.torus(.200, .016, 20, 5), BRASS, tr(0, 1.162, 0), flat=False)
    for i in range(12):
        long = i % 3 == 0
        p(k.bar(.012, .006, .055 if long else .030), RED if i == 0 else DEEP, rot(y=30 * i) @ tr(0, 1.175, .155 if long else .166), PLAIN, ao=False)
    p(vm.lathe([(.062, 1.170), (.050, 1.195), (.028, 1.205), (.024, 1.245)], 10), BRASS, None, METAL, flat=False)
    # Leveling screws under the plate.
    for i in range(3):
        a = 2 * math.pi * (i + .5) / 3
        p(rod(1.085, 1.150, .024, 7), BRASS, tr(.165 * math.cos(a), 0, .165 * math.sin(a)), METAL, flat=False)
    # Mast for the pennant, braced to the head.
    p(rod(1.02, 1.66, .017, 6), NAVY, tr(-.2, 0, 0), flat=False)
    for y in (1.10, 1.40):
        p(rod(y - .02, y + .02, .026, 6), BRASS, tr(-.2, 0, 0), METAL, flat=False)
    p(rod(1.655, 1.735, .030, 6, .003), BRASS, tr(-.2, 0, 0), flat=False)
    # A rolled chart strapped to one leg.
    a = math.pi * 4 / 3
    m = tr(.30 * math.cos(a), .62, .30 * math.sin(a)) @ rot(y=30) @ rot(x=0, z=14)
    p(rod(-.14, .14, .045, 8), CHART, m, flat=False)
    p(rod(-.02, .02, .049, 8), RED, m, PLAIN, flat=False)

    crystal(b)
    pennant(b)
    plumb(b)
    b.keep_part("TeamRing")


def crystal(b):
    p = Pen(b, "Spin")
    # The marker: a tall eight-sided cut stone where the diamond was.
    pts = [(0, .185, 0), (0, -.235, 0)]
    for i in range(6):
        a = 2 * math.pi * i / 6
        pts += [(.135 * math.cos(a), .035, .135 * math.sin(a)), (.118 * math.cos(a), -.055, .118 * math.sin(a))]
    p.lit(k.shard(pts, 0), "part:Diamond")
    # The cage: two brass meridians and an equator that turn with it.
    for y in (0, 90):
        p(k.sweep([(.185 * math.sin(t), .215 * math.cos(t) - .015, 0) for t in [2 * math.pi * i / 18 for i in range(18)]], (0, 0, 1),
                  [(-.013, -.008), (.013, -.008), (.013, .008), (-.013, .008)], close=True), BRASS, rot(y=y), METAL)
    p(k.sweep([(.192 * math.cos(t), -.015, .192 * math.sin(t)) for t in [2 * math.pi * i / 18 for i in range(18)]], (0, 1, 0),
              [(-.016, -.009), (.016, -.009), (.016, .009), (-.016, .009)], close=True), PALE)
    # A north arrow on the crown.
    p(vm.slab([(-.045, 0), (0, .022), (.045, 0), (0, .115)], .020, 0), RED, tr(0, .200, 0))


def pennant(b):
    p = Pen(b, "Flag")

    def at(u, v):
        notch = 1 - .26 * (1 - abs(v * 2 - 1)) * u
        return Vector((-.015 - .40 * u * notch, -.010 - .24 * v - .035 * u, .040 * math.sin(u * 5.0) * u))
    for bm, c in zip(checker(at, 4, 2), (PALE, NAVY)):
        p(bm, c, role=INK if c == PALE else PLAIN, flat=False)


def plumb(b):
    p = Pen(b, "Plumb")
    p(rod(-.42, -.02, .006, 4, ends=False), PALE, None, PLAIN)
    p(vm.lathe([(.012, -.40), (.030, -.43), (.036, -.48), (.026, -.54), (.003, -.62)], 8), BRASS, flat=False)
