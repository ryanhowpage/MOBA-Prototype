"""Crystal Stag, a skin for Spall: a carved stag's mask over the sealed
helmet, antlers cut from violet crystal, armor of overlapping leaves."""

import math

import numpy as np
import vm
from skinkit import Skin
from vm import Vector, lerp, rot, tr
from voyagers import o6kit as k
from voyagers import spall

from skins import _wild as w

WOOD, WOOD_D, WOOD_L, LEAF, LEAF_D, LEAF_L, AMBER = "9A6236", "5A3420", "D8A468", "5CB044", "2E6A28", "B8EC62", "F2B03E"
DEEP, MID, HIGH, PALE = "7A2AC0", "A050EC", "CC96FF", "F0DEFF"


def mask_field(p):
    d = k.ell(p, (0, .045, -.005), (.185, .185, .185))
    d = k.su(d, k.cap(p, (0, .025, .12), (0, -.070, .330), .092, .050), .07)
    m = k.mirror(p)
    d = k.su(d, k.cap(m, (.045, .125, .150), (.125, .115, .110), .026, .018), .03)      # brows
    d = k.su(d, k.cap(p, (0, .150, .125), (0, -.010, .300), .020, .016), .03)           # the ridge of the nose
    # Cut straight at the back and under the jaw: the helmet shows there.
    return np.maximum(np.maximum(d, -.015 - p[:, 2]), -.128 - p[:, 1] + .10 * np.clip(p[:, 2], 0, .3))


def mask_paint(p):
    c = np.repeat(k.srgb(WOOD)[None], len(p), 0)
    grain = .5 + .5 * np.sin(p[:, 1] * 150 + 3.2 * np.sin(p[:, 0] * 22) + p[:, 2] * 40)
    c = k.mix(c, k.srgb(WOOD_D)[None], .28 * grain ** 3)
    x = np.abs(p[:, 0])
    stripe = k.step(.034, .024, x) * k.step(-.02, .02, p[:, 1]) * k.step(.05, .10, p[:, 2])
    c = k.mix(c, k.srgb("F0E0C0")[None], .9 * stripe)
    cheek = k.step(-.035, -.075, p[:, 1]) * k.step(.0, .08, p[:, 2])
    c = k.mix(c, k.srgb("EBD6B0")[None], .85 * cheek)
    nose = k.step(.325, .345, p[:, 2])
    return k.mix(c, k.srgb("1C1420")[None], nose)


def crystal_paint(at, tip):
    """Deep violet at the skull, near white at the tips."""
    a = Vector(at)
    return lambda co: w.ramp((DEEP, MID, HIGH, PALE), (Vector(co) - a).length / tip)


def head(s):
    h = s.on("head")
    h.add(k.sculpt(mask_field, (0, .02, .06), k.dense_front(22, 12), [-78, -60, -45, -33, -22, -12, -3, 6, 15, 25, 36, 48, 62, 78], .55), k.paint(mask_paint))
    for q in (-1, 1):
        p, d = k.on_field(mask_field, (0, .02, .02), 40 * q, 17, .0)
        f = k.place(p, (d.x * 1.25, d.y * .4, d.z))
        almond = [(-.050, -.006), (-.018, -.024), (.024, -.018), (.052, .012), (.016, .024), (-.026, .016)]
        almond = [(x * q, y) for x, y in almond][::q]
        h.add(k.plate([(x * 1.35, y * 1.45) for x, y in almond], .022, .004), "1A1226", f, flat=True)
        h.add(k.plate(almond, .034, .005), "E2C4FFg", f, flat=True)
        # Leaves carved into the cheek, a dark nostril.
        for i in range(3):
            c, d = k.on_field(mask_field, (0, .02, .06), (58 + 13 * i) * q, -8 + 9 * i, .004)
            w.bare(h, vm.moved(w.leaf(.075, .036, .1, .1, 4, .6, .006), k.place(c, d) @ rot(x=-90) @ rot(y=-35 * q)), WOOD_L)
        h.add(vm.ellipsoid(.010, .014, .010, 6, 4), "08060A", tr(.026 * q, -.052, .372))
        ear = s.on("_ear_l" if q > 0 else "_ear_r")
        m = rot(z=-62 * q) @ rot(x=-90) @ rot(z=0)
        ear.add(w.leaf(.25, .125, .10, -.35, 6, .62, .020), w.fade(WOOD, WOOD_D, .05, .24), m)
        ear.add(w.leaf(.20, .075, .10, -.30, 5, .62, .008), "F0D8B4", m @ tr(0, -.022, .012))
        antler(s, q)
    # A crystal set in the brow, straps back to the helmet.
    h.add(k.shard([(0, .052, 0), (0, -.052, 0), (.026, .006, 0), (-.026, .006, 0), (0, .004, .030), (0, 0, -.02)], .003), "D8B8FFg", tr(0, .150, .172) @ rot(x=-28), flat=True)
    h.add(vm.band(.035, .070, .178, .178, 2.1, .012, 26, 0, -.012), WOOD_D)
    # A small crown of leaves where the antlers grow.
    for i in range(7):
        a = lerp(-150, 150, i / 6) + 180
        w.bare(h, vm.moved(w.leaf(.145, .085, .5, .2, 5, .65), tr(math.sin(math.radians(a)) * .075, .185, math.cos(math.radians(a)) * .075 - .02) @ rot(y=a) @ rot(x=-22)), w.leaf_paint(LEAF_D, AMBER if i in (2, 5) else LEAF_L, .145))


def antler(s, q):
    p = s.on("_antler_l" if q > 0 else "_antler_r")
    col = crystal_paint((0, 0, 0), .92)
    main = [(0, -.05, 0), (.075, .10, -.045), (.195, .26, -.085), (.225, .44, -.070), (.190, .62, -.030), (.215, .82, .015)]
    tines = [[(.115, .150, -.055), (.165, .200, .075), (.175, .310, .150)],
             [(.205, .300, -.085), (.345, .390, -.060), (.405, .560, -.020)],
             [(.220, .470, -.065), (.350, .600, -.060), (.375, .760, -.030)],
             [(.195, .600, -.035), (.105, .700, .010), (.085, .830, .040)]]
    flip = lambda pts: [(x * q, y, z) for x, y, z in pts]
    p.add(w.gem_path(flip(main), (.052, .046, .040, .034, .029, .001), 5, .35), col, flat=True)
    for i, t in enumerate(tines):
        p.add(w.gem_path(flip(t), (.030, .027, .001), 5, .3), col, flat=True)
    # Buds of clear light along the beam, and the root wrapped in moss.
    for (x, y, z), l, lean in (((.150, .205, -.070), .10, 30), ((.225, .380, -.075), .085, -35), ((.200, .560, -.045), .08, 40)):
        p.add(k.crystal(l, .016, 5, w=0), "E8D8FFg", tr(x * q, y, z) @ rot(z=-lean * q) @ rot(x=-100), flat=True)
    p.add(w.moss(.062, .035, .062, 3 + q), w.moss_paint(), tr(.008 * q, .0, 0))


def leaves(s):
    t = s.on("torso")
    # The mantle: three overlapping rows over each shoulder, meeting at the back.
    for row, (r, y, l, wd, tip, n) in enumerate(((.17, .665, .33, .20, 34, 12), (.135, .725, .28, .18, 16, 11), (.10, .765, .20, .15, -6, 9))):
        for i in range(n):
            a = lerp(34, 326, i / (n - 1))
            c, e = math.sin(math.radians(a)), math.cos(math.radians(a))
            low, high = ((LEAF_D, LEAF), ("3A8030", "7CCB4C"), ("5AA83E", LEAF_L))[row]
            if (i * 5 + row * 3) % 11 == 4:
                low, high = "8A4A1E", AMBER
            f = tr(c * r * 1.12, y - .02 * abs(e), e * r * .82) @ rot(y=a) @ rot(x=tip)
            (t.add if row == 0 else lambda *a: w.bare(t, *a))(vm.moved(w.leaf(l, wd, .50, .16, 7, .68, .009, .07), f), w.leaf_paint(low, high, l, "D8F0A0", wd))
    # The breastplate: five broad leaves, lapped like scales over the chest.
    for x, y, l, z in ((.085, .56, .25, 20), (-.085, .56, .25, -20), (0, .50, .27, 0), (.075, .40, .20, 12), (-.075, .40, .20, -12)):
        f = tr(x, y, .150 - .04 * abs(x) / .085) @ rot(z=z) @ rot(x=82)
        w.bare(t, vm.moved(w.leaf(l, .18, .10, .12, 7, .60, .010, .06), f), w.leaf_paint("3A8030", "8CDA54", l, "D8F0A0", .18))
    t.add(vm.torus(.040, .010, 14, 5), WOOD_L, tr(0, .625, .172) @ rot(x=80))
    t.add(k.shard([(0, .038, 0), (0, -.038, 0), (.028, 0, 0), (-.028, 0, 0), (0, 0, .024), (0, 0, -.024)], .003), "D8B8FFg", tr(0, .625, .176), flat=True)
    # The skirt: four panels of long leaves.
    for i, (a0, a1, n) in enumerate(((-38, 38, 3), (52, 128, 3), (142, 218, 3), (232, 308, 3))):
        q = s.on("_skirt[%d]" % i, like="hips")
        for row in (0, 1):
            for j in range(n + row):
                a = lerp(a0 - 8 * row, a1 + 8 * row, j / (n - 1 + row))
                c, e = math.sin(math.radians(a)), math.cos(math.radians(a))
                l = (.40, .30)[row]
                f = tr(c * (.170 + .012 * row), .075 + .015 * row, e * (.130 + .012 * row)) @ rot(y=a) @ rot(x=74 - 5 * row)
                low, high = ((LEAF_D, LEAF), ("4A9A38", LEAF_L))[row]
                if row and (i * 3 + j) % 5 == 2:
                    low, high = "8A4A1E", AMBER
                (q.add if row == 0 else lambda *a: w.bare(q, *a))(vm.moved(w.leaf(l, (.17, .13)[row], .08, .14, 7, .72, .009, .07), f), w.leaf_paint(low, high, l, "D8F0A0", .16))
    # Leaf guards on the arms' outsides, and crystal on the pack.
    t.add(vm.merge(*[vm.moved(k.crystal(l, r, 5, w=0), tr(x, y, -.285) @ rot(x=180 - e, z=0) @ rot(y=z)) for x, y, l, r, e, z in ((-.06, .56, .24, .040, 48, 10), (-.10, .50, .17, .030, 25, -25), (.0, .50, .16, .030, 30, 30), (.09, .47, .20, .032, 42, 22))]),
          lambda co: w.ramp((DEEP, MID, HIGH, PALE), (-co[2] - .28) / .2), flat=True)
    tail = s.on("_tail")
    for i, (a, l) in enumerate(((-26, .17), (26, .17), (0, .21))):
        w.bare(tail, vm.moved(w.leaf(l, .085, -.3, .2, 5, .62, .012), rot(y=180 + a) @ rot(x=38)), w.fade(WOOD if i < 2 else "F0E0C0", WOOD_D if i < 2 else "FFF6E0", 0, l))


def legs(s):
    for node, q in (("leg_l", 1), ("leg_r", -1)):
        p = s.on(node)
        # Shin of bound wood, then the fetlock and a split hoof.
        p.add(vm.loft([(-.60, .078, .084, 2.2), (-.70, .080, .088, 2.2, 0, .002), (-.82, .062, .068, 2.2, 0, -.004), (-.885, .070, .078, 2.2, 0, .004)], 14, cap0=None), w.fade(WOOD_D, WOOD, -.88, -.62, 1))
        for y in (-.74, -.80):
            p.add(vm.moved(vm.torus(.074, .009, 16, 5), tr(0, y, 0)), LEAF_L)
        for x in (-1, 1):
            pts = [(x * a, y, z) for a, y, z in ((.006, -1.02, -.055), (.072, -1.02, -.050), (.080, -1.02, .080), (.040, -1.02, .165), (.008, -1.02, .150), (.006, -.885, -.050), (.056, -.885, -.045), (.054, -.890, .045), (.020, -.905, .085), (.006, -.905, .085))]
            p.add(k.shard(pts, .008), lambda co: w.ramp(("1C1420", "2E2030", "4A3448"), (co[1] + 1.02) / .13), flat=True)
        for i in range(6):
            a = 60 * i + 10
            w.bare(p, vm.moved(w.leaf(.115, .055, .2, .2, 4, .6), tr(math.sin(math.radians(a)) * .060, -.850, math.cos(math.radians(a)) * .066) @ rot(y=a) @ rot(x=62)), w.fade(WOOD, WOOD_D, 0, .11))
        for y, l, a in ((-.585, .20, 62), (-.655, .17, 66)):
            w.bare(p, vm.moved(w.leaf(l, .13, .1, .15, 6, .65, .009, .06), tr(0, y, .078) @ rot(x=a + 14)), w.leaf_paint("3A8030", "8CDA54", l, "D8F0A0", .13))


def rifle(s):
    p = s.on("_gun")
    pts = [(.050 * math.cos(i * 1.15), .010 + .058 * math.sin(i * 1.15), .30 + .105 * i) for i in range(10)]
    stem, lf = w.leafy(pts, .013, .060, 5, .16)
    p.add(stem, "3A6A2A")
    p.add(lf, w.moss_paint("2E6A26", "9AD850"))
    # Crystal grows along the barrel's side, clear of the sights.
    for q in (-1, 1):
        for z, l in ((.66, .15), (.90, .12)):
            p.add(k.crystal(l, .022, 5, w=0), lambda co, l=l: w.ramp((DEEP, MID, HIGH, PALE), co[2] / l), tr(.030 * q, .015, z) @ rot(y=48 * q) @ rot(x=-14), flat=True)


def build(b):
    s = Skin(b, __file__)
    s.body(drop=["cluster@torso"] + list(range(116, 150)) + list(range(151, 158)) + list(range(165, 168)) + list(range(169, 176)) + list(range(183, 186)))
    head(s)
    leaves(s)
    legs(s)
    rifle(s)
