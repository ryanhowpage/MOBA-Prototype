"""Kite's drone, in the air: four sail panels over a jade hull, an eye in the
nose, a team lamp on the peak, two lit thrusters and a ribbon with bows.
Faces +Z."""

import vm
from vm import Vector, rot, tr
from voyagers import o6kit as k

from npcs._props import GLOW, INK, METAL, PLAIN, TEAM, Pen

JADE, CREAM, GOLD, RUST, DARK, STEEL = "2F8A78", "F6EDD8", "E2A834", "B9603A", "27302E", "A9AFA8"


def build(b):
    p = Pen(b, "")
    nose, end, peak = Vector((0, -.004, .215)), Vector((0, .002, -.200)), Vector((0, .082, .030))
    tip = {1: Vector((.185, -.006, .035)), -1: Vector((-.185, -.006, .035))}
    for (a, s), c in zip(((nose, 1), (nose, -1), (end, 1), (end, -1)), (CREAM, JADE, JADE, CREAM)):
        tri = [a, tip[s], peak]
        mid = (a + tip[s] + peak) / 3
        tri = [q.lerp(mid, .03) for q in tri]
        p(k.shard([(q.x, q.y + dy, q.z) for q in tri for dy in (.004, -.012)], 0), c, ao=False)
    q = [nose.lerp(peak, .60).lerp(nose.lerp(tip[e], .60), abs(e) * .75) + Vector((0, .010, 0)) for e in (-1, 1)]
    p(vm.tube([q[0], nose.lerp(peak, .60) + Vector((0, .013, .018)), q[1]], .0085, 4), GOLD, ao=False, crisp=False)
    # The frame round the sails and the spine over them.
    rim, o = [], [nose, tip[1], end, tip[-1]]
    for j, v in enumerate(o):
        rim += [v.lerp(o[j - 1], .08), v.lerp(o[(j + 1) % 4], .08)]
    p(k.sweep(rim, (0, 1, 0), k.chamfered(.022, .018, .005), close=True), DARK, None, INK)
    p(k.sweep([nose, peak, end], (1, 0, 0), k.chamfered(.014, .012, .004)), DARK)
    p(k.sweep([tip[1], peak, tip[-1]], (0, 0, 1), k.chamfered(.014, .012, .004)), DARK)
    p(vm.lathe([(.032, -.012), (.032, .006), (.024, .012)], 9, False, True), STEEL, tr(*peak), METAL)
    p.lit(vm.ellipsoid(.024, .018, .024, 9, 5), TEAM, tr(*peak) @ tr(0, .012, 0), False)
    # The hull and its eye.
    p(vm.loft([(-.130, .022, .020, 2.4, 0, .002), (-.07, .044, .036, 2.6, 0, .006), (.05, .058, .046, 2.7, 0, .010), (.190, .046, .038, 2.3, 0, .010)], 10, cap0=.2, cap1=0),
      JADE, rot(x=90) @ tr(0, 0, .012), INK, False)
    e = tr(0, -.022, .205) @ rot(x=-16)
    p(vm.lathe([(.040, -.016), (.052, -.006), (.052, .012), (.040, .018)], 11, False, False), DARK, e @ rot(x=90), PLAIN, False)
    p.lit(vm.ellipsoid(.040, .040, .026, 10, 6), GLOW, e @ tr(0, 0, .008), False)
    p(k.block(.100, .016, .046, .004), GOLD, e @ tr(0, .044, .010) @ rot(x=14, z=-8))
    for s in (-1, 1):
        t = tr(.165 * s, -.014, .010) @ rot(x=-90)
        p(vm.lathe([(.012, -.040), (.024, -.026), (.024, .030), (.029, .048), (.020, .046)], 8, True, False), STEEL, t, METAL, False)
        p.lit(vm.cylinder(.022, .022, .006, 8), GLOW, t @ tr(0, .036, 0), False)
    # The ribbon streaming out behind.
    r = Pen(b, "Ribbon")
    pts = [(0, 0, 0), (.012, -.008, -.060), (-.010, -.004, -.120), (.010, -.014, -.180), (0, -.018, -.225)]
    r(vm.ribbon(pts, [(0, 1, 0)] * 5, .014, .005), CREAM, crisp=False)
    for i, c in ((2, RUST), (4, GOLD)):
        for s in (-1, 1):
            r(k.plate([(0, -.005), (.040, -.024), (.040, .024), (0, .005)][::s], .010, 0) if s > 0 else k.plate([(0, .005), (-.040, .024), (-.040, -.024), (0, -.005)], .010, 0),
              c, tr(*pts[i]) @ rot(x=90) @ rot(y=0))
