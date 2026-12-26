"""Recaptured tower pad: the repair works round a tower brought back online.
Made by Opus 5.6 (Dec 2026). Always seen with tower.py standing in it, so it
is built round that model: the rim plates sit outside its pad, the posts
stand on its six corners and reach in between its buttresses, and the front
bay stays open for the door.

New plates, hazard-striped plates and two scorched ones from the ruin make up
the rim, each with a lit team strip. Six telescopic posts brace the shaft
under caged lamps, joined by rails, tie rods and a plank walk at the back; an
ochre belt holds the armor slabs together, and plates are bolted over the
plinth.

Nodes: Body (static), Core (the lamp on the +X post; flashes), Hook (chain
and hook under the crane boom on the left; swing it), Pennant (team flag on
the back right post; flutters round Y).
"""

import math

import vm
from vm import Vector, lerp, rot, tr
from voyagers import o6kit as k

from npcs.ruin_destroyed import CERAMIC, GUN, MAT, OCHRE, STEEL, TRIM, charred, rod

PALE, ALLOY, YELLOW = "C3C8D2", "929AA8", "BE9650"


def flat(c):
    return lambda co: tuple(k.srgb(c))


def hazard(a="B08C4E", d="343840", pitch=0.22):
    ca, cd = tuple(k.srgb(a)), tuple(k.srgb(d))
    return lambda co: ca if ((co.x + co.y) / pitch) % 1.0 < 0.5 else cd


def build(b):
    body, core = b.bone("Body"), b.bone("Core")
    team = "part:" + b.path("Body") + "/1"

    def put(bm, m=None, color=TRIM, bone=body, at="", smooth=False):
        b.add(bm, MAT, bone, at=at, local=m, color=color if callable(color) else flat(color), flat=not smooth)

    def lit(bm, m, bone=body, at=""):
        b.add(bm, team, bone, at=at, local=m, ao=False, flat=True)

    def tie(p, q, r, color=GUN, segs=5):
        put(vm.tube([p, q], r, segs), color=color, smooth=True)

    # ---- the rim: a plate and a lit strip per side, no two neighbors alike.
    skin = (hazard(), PALE, charred(CERAMIC, 0.42), PALE, hazard(), charred(CERAMIC, 0.42))
    for i in range(6):
        m = rot(0, 60 * i, 0)
        n = 8 if i in (0, 4) else 1
        for j in range(n):     # striped plates are cut up, so the stripes stay crisp
            w = 1.28 / n
            put(k.block(w * 0.985 if n > 1 else w, 0.085, 0.115, 0.012), m @ tr((j - (n - 1) / 2) * w, 0.043, 1.395), color=skin[i] if n == 1 else ("B08C4E", "3A3E48")[j % 2])
        lit(k.block(0.86, 0.035, 0.040, 0.008), m @ tr(0, 0.092, 1.385))
        for s in (-1, 1):
            put(k.block(0.09, 0.05, 0.16, 0.012), m @ tr(s * 0.50, 0.10, 1.375), color=GUN)

    # ---- posts on the six corners.
    def at_post(i, r, y):
        a = math.radians(60 * i)
        return Vector((r * math.cos(a), y, r * math.sin(a)))
    lamps = ["Core"] + [b.path("Body") + "/%d" % j for j in (8, 10, 12, 14, 16)]
    for i in range(6):
        turn = rot(0, 90 - 60 * i, 0)          # +Z out through this corner
        put(k.block(0.30, 0.25, 0.25, 0.03, (0.8, 0.8)), turn @ tr(0, 0.125, 1.49), color=TRIM)
        put(k.block(0.36, 0.05, 0.30, 0.014), turn @ tr(0, 0.025, 1.50), color=GUN)
        lean = turn @ tr(0, 0.22, 1.475) @ rot(-8, 0, 0)
        put(k.block(0.125, 0.66, 0.125, 0.022), lean @ tr(0, 0.33, 0), color=YELLOW if i % 2 else PALE)
        put(k.block(0.165, 0.09, 0.165, 0.02), lean @ tr(0, 0.65, 0), color=GUN)
        put(k.block(0.085, 0.72, 0.085, 0.012), lean @ tr(0, 1.02, 0), color=ALLOY)
        put(rod(0.022, 0.24, 6), lean @ tr(-0.12, 0.65, 0) @ rot(0, 0, -90), color=GUN)
        top = at_post(i, 1.29, 1.60)
        put(k.block(0.17, 0.07, 0.17, 0.018), tr(*top), color=GUN)
        # Its lamp, in a cage of two hoops.
        bone = core if i == 0 else body
        lamp = vm.lathe([(0.035, -0.06), (0.062, -0.02), (0.062, 0.03), (0.02, 0.075)], 8, True, True)
        lit(lamp, None, bone, lamps[i])
        for j in (0, 1):
            hoop = [(0.09, -0.06, 0), (0.092, 0.03, 0), (0.05, 0.105, 0), (-0.05, 0.105, 0), (-0.092, 0.03, 0), (-0.09, -0.06, 0)]
            b.add(vm.tube(hoop, 0.012, 4), MAT, body, at=lamps[i], local=rot(0, 90 * j + 45, 0), color=flat(GUN))
        # The arm in to the shaft, with a padded foot flat on the armor.
        a = 60 * i
        x, z = {0: (0.75, 0.0), 180: (-0.75, 0.0)}.get(a, (0.42 * (1 if a in (60, 300) else -1), 0.75 * (1 if a < 180 else -1)))
        out = at_post(i, 1.345, 1.24)
        tie(tuple(out), (x * 1.04, 1.24, z * 1.04), 0.040, ALLOY, 6)
        mid = Vector((lerp(out.x, x, 0.45), 1.24, lerp(out.z, z, 0.45)))
        d = Vector((x - out.x, 0, z - out.z)).normalized()
        put(rod(0.062, 0.14, 8), tr(*(mid - d * 0.07)) @ d.to_track_quat('Y', 'Z').to_matrix().to_4x4(), color=OCHRE, smooth=True)
        put(k.block(0.06 if z == 0 else 0.20, 0.20, 0.20 if z == 0 else 0.06, 0.014), tr(x * 1.02, 1.24, z * 1.02), color=GUN)

    # Rails round five bays, tie rods in the side bays, planks at the back.
    for i in range(6):
        if i == 1:      # the door's bay stays open
            continue
        p, q = at_post(i, 1.31, 1.46), at_post(i + 1, 1.31, 1.46)
        tie(tuple(p), tuple(q), 0.030, ALLOY if i % 2 else YELLOW, 6)
        if i in (0, 2, 3, 5):
            lo, hi = at_post(i, 1.46, 0.42), at_post(i + 1, 1.33, 1.36)
            lo2, hi2 = at_post(i + 1, 1.46, 0.42), at_post(i, 1.33, 1.36)
            tie(tuple(lo), tuple(hi), 0.016, GUN, 4)
            tie(tuple(lo2), tuple(hi2), 0.016, GUN, 4)
            put(k.block(0.10, 0.10, 0.05, 0.014), tr(*((lo + hi + lo2 + hi2) / 4)) @ rot(0, 60 - 60 * i, 0) @ rot(0, 0, 45), color=OCHRE)
    for j in range(2):
        put(k.block(1.24, 0.035, 0.115, 0.008), tr(0.03 * (1 if j else -1), 1.015, -1.17 - 0.13 * j) @ rot(0, 0, 0.8 if j else -0.6), color=("8A7A5E", "7A6B52")[j])
    for s in (-1, 1):
        put(k.block(0.05, 0.05, 0.34, 0.01), tr(s * 0.52, 0.975, -1.22), color=GUN)
    # A toolbox left on the planks and two gas bottles chained to a post.
    put(k.block(0.24, 0.12, 0.13, 0.016), tr(-0.30, 1.095, -1.235) @ rot(0, 9, 0), color="A35A3C")
    put(k.block(0.12, 0.03, 0.03, 0.006), tr(-0.30, 1.185, -1.235) @ rot(0, 9, 0), color=GUN)
    for s, c in ((-1, OCHRE), (1, "6F8F8A")):
        m = rot(0, 90 - 120, 0) @ tr(0.10 * s - 0.04, 0.0, 1.70)
        put(vm.lathe([(0.07, 0.0), (0.075, 0.02), (0.075, 0.42), (0.03, 0.50), (0.03, 0.56)], 8, True, True), m, color=c, smooth=True)
    put(k.block(0.36, 0.035, 0.20, 0.01), rot(0, -30, 0) @ tr(-0.04, 0.30, 1.69), color=GUN)

    # ---- on the tower itself: an ochre belt round the slabs, plates on the plinth.
    put(vm.band(1.90, 2.04, 0.79, 0.79, 6.0, 0.05, 28), color=YELLOW)
    for i in range(4):
        for s in (-1, 1):
            put(k.block(0.09, 0.20, 0.07, 0.014), rot(0, 90 * i, 0) @ tr(s * 0.30, 1.97, 0.80), color=GUN)
    for a, w, h, y, c in ((90, 0.56, 0.36, 0.60, hazard(pitch=0.20)), (-90, 0.62, 0.34, 0.58, PALE), (180, 0.40, 0.30, 0.56, charred(CERAMIC, 0.45))):
        m = rot(0, a, 0) @ tr(0.0 if a != 180 else -0.42, y, 0.885) @ rot(-3, 0, 4 if a > 0 else -5)
        put(k.plate(k.chamfered(w, h, 0.05), 0.045, 0.01), m, color=c if a != 90 else "B08C4E")
        for x in (-1, 1):
            for t in (-1, 1):
                put(vm.ellipsoid(0.026, 0.026, 0.018, 6, 4), m @ tr(x * (w / 2 - 0.06), t * (h / 2 - 0.06), 0.024), color=GUN)

    # ---- crane boom on the left post, its hook, and the flag at the back right.
    tie((-1.29, 1.62, 0), (-1.76, 1.72, 0), 0.034, YELLOW, 6)
    tie((-1.31, 1.40, 0), (-1.58, 1.67, 0), 0.022, GUN, 5)
    put(k.block(0.07, 0.11, 0.09, 0.014), tr(-1.70, 1.70, 0), color=GUN)
    hook = b.bone("hook")
    for j in range(5):
        put(vm.torus(0.026, 0.009, 6, 3, 1.0), tr(0, -0.045 - 0.055 * j, 0) @ rot(0, 90 * (j % 2), 0) @ rot(90, 0, 0) @ vm.scl(1, 1, 1.35), color=STEEL, bone=hook, at="hook")
    put(k.block(0.07, 0.09, 0.07, 0.014), tr(0, -0.34, 0), color=OCHRE, bone=hook, at="hook")
    put(vm.tube([(0, -0.38, 0), (0, -0.44, 0.0), (0, -0.50, 0.045), (0, -0.55, 0.0), (0, -0.52, -0.05), (0, -0.47, -0.06)], 0.016, 5), color=GUN, bone=hook, at="hook", smooth=True)
    flag = b.bone("pennant")
    put(rod(0.018, 0.62, 5), tr(0, -0.18, 0), color=GUN, bone=flag, at="pennant")
    lit(k.plate([(0.02, 0.10), (0.02, 0.40), (0.42, 0.33), (0.30, 0.25), (0.42, 0.17)][::-1], 0.02, 0.005), rot(0, 40, 0), flag, "pennant")
