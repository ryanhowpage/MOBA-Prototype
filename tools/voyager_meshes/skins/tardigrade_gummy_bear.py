"""Gummy Bear (Dock): Tardigrade as four hundred kilograms of orange candy.

Soft rounded folds that let the light through where he is thin, a crust of
sugar over his back, round bear ears, yellow candy claws and a sugared ring
for a mouth. The harness is gift-wrap ribbon, the boxes are presents and the
tank is a jar of gumballs with a striped straw."""

import math
import random

import numpy as np
import vm
from skinkit import Skin, turned
from skins import _waterbear as wb
from skins._sea_life import blend, rgb, smooth
from vm import Vector, lerp, rot, smoothstep, tr
from voyagers import o6kit as k
from voyagers import tardigrade as t

DEEP, ORANGE, GLOW, LEMON = "D04E12", "FF8A1C", "FFAE38", "FFD870"
RIBBON, EDGE = "6E3FA6", "FFE27A"
SUGAR = "rgb:FFFFFF+bright"
GUMBALLS = ("FFD23A", "FF8A2A", "B05AC8", "FFF1D0", "F0609A")


class Hide(wb.Hide):
    """Poured candy: few, wide, shallow folds."""

    def folds(self, p):
        x, y, z = p.T
        g = super().folds(p)
        wide = np.sin(y * 19 + z * 15)
        limb = np.clip((np.abs(x) - .50) / .10, 0, 1)
        return np.where(np.abs(g) > 1e-6, g * .25 + wide * .75 * (1 - limb) * np.minimum(np.abs(g) * 3, 1), 0)


def candy(h):
    def paint(co):
        p = np.array([list(co)])
        c = rgb(ORANGE)
        g = float(h.folds(p)[0])
        c = blend(c, rgb(DEEP), .55 * max(0, -g))
        # The light comes out where he is thin: hands, ears, feet and along the belly.
        far = max(smoothstep(.50, .82, abs(co[0])), smoothstep(1.80, 1.96, co[2]), smoothstep(.42, .02, co[2]) * .8, smoothstep(-.86, -1.06, co[1]))
        belly = smoothstep(.10, -.40, co[1]) * smoothstep(1.35, 1.0, co[2])
        c = blend(c, rgb(GLOW), max(far, belly * .8))
        c = blend(c, rgb(LEMON), .5 * far * max(0, g))
        n = math.sin(co[0] * 23 + 4 * math.sin(co[1] * 11)) * math.sin(co[1] * 19 + 3 * math.sin(co[2] * 17))
        return blend(c, rgb(LEMON), .55 * smoothstep(.72, .95, n))  # small bubbles
    return paint


def sugar(b, h, n=185):
    rng = random.Random(3)
    s = [rng.uniform(.0, 1.0) for _ in range(n)]
    d = [rng.gauss(0, 48) for _ in range(n)]
    p, nr, _ = h.back(s, d, False)
    grains = []
    for q, m in zip(p, nr):
        if abs(q[0]) > .9:
            continue
        r = rng.uniform(.009, .017)
        grains.append(vm.moved(k.bar(r * 2, r * 1.6, r * 2), tr(*(Vector(q) + Vector(m) * r * .4)) @ rot(x=rng.uniform(0, 90), y=rng.uniform(0, 90), z=rng.uniform(0, 90))))
    c = [Vector(((x * .62), -.42, 1.15)) for x in (1, -1)]
    lim = [(c[i % 2], (rng.uniform(-1, 1), rng.uniform(-.6, .6), rng.uniform(.2, 1))) for i in range(36)] + [((.56 * (1 if i % 2 else -1), .40, .30), (rng.uniform(0, 1) * (1 if i % 2 else -1), rng.uniform(-1, 1), .5)) for i in range(24)]
    p, nr = h.land([q[0] for q in lim], [q[1] for q in lim], start=.4)
    for q, m in zip(p, nr):
        r = rng.uniform(.009, .015)
        grains.append(vm.moved(k.bar(r * 2, r * 1.6, r * 2), tr(*(Vector(q) + Vector(m) * r * .4)) @ rot(x=rng.uniform(0, 90), y=rng.uniform(0, 90))))
    t.put(b, vm.merge(*grains), SUGAR, h.weights, color=t.flat("FFF8EA"), flat=True)


def face(b, h):
    head, snout = b.bone("head"), b.bone("_snout")
    m = t.aim((0, -1.000, 1.434), Vector((0, -1, -.19)))
    ring = lambda co: blend(rgb("FF9A3A"), rgb("FFE070"), .5 + .5 * math.sin(math.atan2(co[2], co[0]) * 2 + .6))
    t.put(b, vm.torus(.104, .046, 24, 9), wb.INKED, snout, m=m, color=ring)
    t.put(b, vm.cylinder(.085, .085, .012, 14), wb.PLAIN, snout, m=m @ tr(0, -.040, 0), color=t.flat("6A1E10"))
    rng = random.Random(5)
    grains = []
    for i in range(34):
        a, c = rng.uniform(0, 2 * math.pi), rng.uniform(-.2, 1.4)
        r = .104 + .046 * math.cos(c)
        grains.append(vm.moved(k.bar(.016, .012, .016), tr(math.cos(a) * r, .046 * math.sin(c), math.sin(a) * r) @ rot(x=40 * i, y=70 * i)))
    t.put(b, vm.merge(*grains), SUGAR, snout, m=m, color=t.flat("FFF8EA"), flat=True)
    for i in range(8):  # his teeth are little lemon drops
        a = 2 * math.pi * (i + .5) / 8
        c, s = math.cos(a), math.sin(a)
        t.put(b, vm.tube([(.082 * c, -.006, .082 * s), (.060 * c, .010, .060 * s), (.040 * c, .008, .040 * s)], .01, 5, [.017, .013, .004]), wb.PLAIN, snout, m=m, color=t.flat("FFF0A0"))
    for x, name in ((1, "_whisker_l"), (-1, "_whisker_r")):  # sour laces
        for pts, tone in (([(.11, -.74, 1.60), (.20, -.88, 1.69), (.275, -.95, 1.72), (.35, -.99, 1.70)], "FFD23A"), ([(.12, -.74, 1.49), (.235, -.85, 1.49), (.31, -.91, 1.465), (.38, -.95, 1.415)], "F0609A")):
            t.put(b, vm.tube(smooth([Vector((p[0] * x, p[1], p[2])) for p in pts], 2), .018, 6, [.021] * 6 + [.012]), wb.INKED, b.bone(name), color=t.flat(tone))
        t.put(b, vm.ellipsoid(.062, .060, .050, 12, 8), wb.PLAIN, head, m=tr(.236 * x, -.742, 1.685), color=t.flat("3A1408"))
        t.put(b, vm.ellipsoid(.018, .018, .012, 6, 5), wb.PLAIN, head, m=tr(.250 * x, -.788, 1.712), color=t.flat("FFF6E0"), ao=False)


def bow(b, bone, m, r, tone=RIBBON, wide=.075, tails=True):
    """A gift bow in XZ facing -Y (the design's axes), two loops a side."""
    for x in (1, -1):
        for turn, size in ((24, 1.0), (-22, .82)):
            pts, out = [], []
            for i in range(11):
                a = 2 * math.pi * i / 10
                f = (1 - math.cos(a)) / 2
                q = Vector((r * size * f, 0, .40 * r * size * math.sin(a) * max(f, .001) ** .45))
                pts.append(q)
                out.append((q - Vector((r * size * .58, 0, 0))).normalized())
            loop = vm.moved(vm.ribbon(pts, out, wide * size, .010), rot(y=-turn))
            t.put(b, loop if x > 0 else vm.moved(loop, vm.scl(-1, 1, 1)), wb.INKED, bone, m=m, color=t.flat(tone))
        if tails:
            pts = [Vector((0, .005, 0)), Vector((.22 * r * x, -.03, -.42 * r)), Vector((.50 * r * x, .01, -.95 * r))]
            t.put(b, vm.ribbon(pts, [Vector((0, -1, 0))] * 3, wide * .9, .010), wb.INKED, bone, m=m, color=t.flat(tone))
    t.put(b, vm.ellipsoid(wide * .42, wide * .42, wide * .48, 9, 6), wb.INKED, bone, m=m, color=t.flat(EDGE))


def wrapping(b, h):
    for center, normal, w, wide in (((0, .60, .68), (0, -.90, .42), h.body, .125), ((0, -.03, 1.13), (0, -.75, .66), h.weights, .115)):
        pts, out = t.belt(b, h, center, normal, w, wide)
        t.put(b, vm.ribbon([p + o * .008 for p, o in zip(pts, out)], out, wide * .30, .028), wb.PLAIN, w, color=t.flat(EDGE))
    q = h.on((0, -.18, 1.12), (0, -1, 0), .045)
    bow(b, h.chest, tr(*q) @ rot(x=-14), .21)
    for x, name in ((1, "_pack_l"), (-1, "_pack_r")):  # two presents
        p = b.bone(name)
        at = tr(.605 * x, .56, .80) @ rot(y=8 * x)
        paper, band = (("FFE27A", RIBBON), ("F6EBFF", "F0609A"))[x < 0]
        t.put(b, t.lump(.175, .31, .28, .012), wb.INKED, p, m=at, color=t.flat(paper), flat=True)
        t.put(b, t.lump(.190, .33, .060, .010), wb.INKED, p, m=at @ tr(0, 0, .135), color=t.flat(paper), flat=True)
        t.put(b, t.lump(.200, .050, .295, .006), wb.PLAIN, p, m=at @ tr(0, 0, .012), color=t.flat(band))
        dots = [vm.moved(vm.ellipsoid(.010, .020, .020, 6, 3), tr(.090 * x, y, z)) for y, z in ((-.10, .05), (.10, .05), (-.06, -.10), (.07, -.10), (-.125, -.03), (.125, -.03))]
        t.put(b, vm.merge(*dots), wb.PLAIN, p, m=at, color=t.flat(band))
        t.put(b, t.lump(.024, .22, .044, .006), "team", p, m=at @ tr(.092 * x, 0, -.035), ao=False)
        bow(b, p, at @ tr(0, 0, .17) @ rot(z=90) @ rot(x=-90), .13, band, .045, False)


def jar(b, h):
    """The gumball jar on his back, where the water tank is."""
    chest, m = h.chest, tr(0, .44, 1.40) @ rot(x=38) @ rot(x=90)
    rng = random.Random(9)
    for ring, (y, rr, n) in enumerate(((-.19, .090, 5), (-.09, .098, 6), (.01, .092, 5), (.10, .080, 5))):
        for i in range(n):
            a = 2 * math.pi * (i + .5 * ring) / n
            t.put(b, vm.ellipsoid(.052, .052, .052, 8, 6), wb.PLAIN, chest, m=m @ tr(math.cos(a) * rr, y, math.sin(a) * rr), color=t.flat(rng.choice(GUMBALLS)))
    t.put(b, vm.lathe([(.05, -.285), (.140, -.280), (.168, -.245), (.176, -.10), (.176, .10), (.160, .175), (.118, .215)], 18, False, False), "glass:FFF0D8", chest, m=m, ao=False)
    t.put(b, vm.lathe([(.128, .195), (.134, .205), (.134, .262), (.124, .275), (.001, .280)], 18), wb.INKED, chest, m=m, color=t.flat(RIBBON))
    t.put(b, vm.band(.215, .240, .138, .138, 2, .010, 18), wb.PLAIN, chest, m=m, color=t.flat(EDGE))
    t.put(b, vm.lathe([(.150, -.300), (.182, -.290), (.182, -.250), (.172, -.245)], 18), wb.INKED, chest, m=m, color=t.flat(RIBBON))
    for x in (1, -1):
        t.put(b, t.lump(.030, .24, .035, .008), "team", chest, m=m @ rot(x=-90) @ tr(.172 * x, 0, -.075), ao=False)
    top = m @ Vector((.04, .27, 0))
    pts = smooth([top, top + Vector((.05, -.01, .13)), Vector((.26, -.06, 1.93)), Vector((.41, -.30, 1.84)), Vector((.41, -.52, 1.63)), Vector((.34, -.70, 1.49)), Vector((.235, -.83, 1.43))], 3)

    def along(co):
        f = smoothstep(.0, -.55, t.FORWARD - co[2] / t.S)
        return {chest: 1 - f, h.head: f}
    rings = []
    for i in range(len(pts) - 1):  # stripes of their own, so they stay sharp
        rings.append(vm.tube([pts[i], pts[i + 1]], .027, 8))
    for q in (0, 1):
        t.put(b, vm.merge(*rings[q::2]), wb.INKED, along, color=t.flat(("FFF6E4", "F0609A")[q]))


def balls(s):
    rng = random.Random(12)

    def grains(node, r, n):
        out = []
        for _ in range(n):
            d = Vector((rng.gauss(0, 1), rng.gauss(0, 1), rng.gauss(0, 1))).normalized()
            q = rng.uniform(.010, .017)
            out.append(vm.moved(k.bar(q * 2, q * 1.6, q * 2), tr(d.x * r[0], d.y * r[1], d.z * r[2]) @ rot(x=rng.uniform(0, 90), y=rng.uniform(0, 90))))
        wb.on_ball(s, node, vm.merge(*out), SUGAR, t.flat("FFF8EA"), flat=True)
    # The Cannonball: a sugared jelly ball tied with ribbon, his ears showing.
    f = lambda p: k.ell(p, (0, 0, 0), (.54, .585, .585)) - .016 * np.sin(np.arctan2(p[:, 2], p[:, 1]) * 5) * np.clip(1.3 - np.abs(p[:, 0]) * 2, 0, 1)

    def jelly(co):
        g = math.sin(math.atan2(co[2], co[1]) * 5)
        return blend(blend(rgb(DEEP), rgb(ORANGE), .62 + .4 * g), rgb(GLOW), smoothstep(.30, .54, abs(co[0])) + .25 * max(0, g))
    wb.on_ball(s, "_ball", t.skin(f, (-.66,) * 3, (.66,) * 3, .045, 1500), wb.INKED, jelly)
    grains("_ball", (.55, .60, .60), 110)
    ring = [Vector((0, .612 * math.cos(a), .612 * math.sin(a))) for a in (2 * math.pi * i / 28 for i in range(29))]
    wb.on_ball(s, "_ball", vm.ribbon(ring, [p.normalized() for p in ring], .13, .02), wb.INKED, t.flat(RIBBON))
    wb.on_ball(s, "_ball", vm.ribbon([p * 1.012 for p in ring], [p.normalized() for p in ring], .04, .02), wb.PLAIN, t.flat(EDGE))
    wb.team_hubs(s, "_ball", .555)
    # Dry Spell: a boiled sweet in its paper, twisted at both ends.
    sweet = lambda co: blend(rgb("E8782A"), rgb("FFF1D0"), smoothstep(-.1, .1, math.sin(math.atan2(co[2], co[1]) * 6 + co[0] * 7)))
    f = lambda p: k.ell(p, (0, 0, 0), (.40, .43, .43)) - .010 * np.sin(np.arctan2(p[:, 2], p[:, 1]) * 6 + p[:, 0] * 7)
    wb.on_ball(s, "_husk", t.skin(f, (-.5,) * 3, (.5,) * 3, .036, 1500), wb.INKED, sweet)
    for x in (1, -1):
        n = 10
        prof = [(.10, 0), (.055, .055), (.13, .12), (.25, .20), (.24, .212), (.11, .135), (.001, .10)]
        bm = turned(prof, n * 2)
        for v in bm.verts:  # pleats
            a = math.atan2(v.co.z, v.co.x)
            v.co.y += .055 * math.cos(a * n) * smoothstep(.05, .20, math.hypot(v.co.x, v.co.z))
        wb.on_ball(s, "_husk", bm, wb.INKED, lambda co: blend(rgb("E8782A"), rgb("FFE9B8"), .5 + .5 * math.cos(math.atan2(co[2], co[0]) * n)), rot(z=-90 * x) @ tr(0, .37, 0))
    wb.team_hubs(s, "_husk", .50, .04, "FFE9B8")


def build(b):
    s = Skin(b, __file__)
    wb.colors(MOSS=ORANGE, DEEP=DEEP, PALE=GLOW, LIGHT="FFB040", PLUM="B8401E", CLAW="FFEC50", TOOTH="FFF0A0", STRAP=RIBBON, CANVAS="FFE27A", IVORY="FFF0D8", NAVY=RIBBON)
    h = Hide(b, amp=.012)
    for x in (1, -1):  # bear ears
        h.more("head", lambda p, x=x: k.ell(p, (.235 * x, -.48, 1.815), (.112, .068, .108)), ORANGE, .05)
    h.more("head", lambda p: k.ell(p, (0, -.80, 1.53), (.19, .17, .15)), GLOW, .06)
    h.add(6500, candy(h), "rgb:FFFFFF+bright+ink")
    for x in (1, -1):
        t.put(b, vm.ellipsoid(.066, .024, .066, 10, 5), wb.PLAIN, h.head, m=tr(.240 * x, -.542, 1.825) @ rot(x=-8), color=t.flat(LEMON))
    t.limbs(b)
    face(b, h)
    sugar(b, h)
    wrapping(b, h)
    jar(b, h)
    wb.lights(b, h)
    balls(s)
