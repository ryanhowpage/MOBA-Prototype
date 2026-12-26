"""Meteor Golem, a skin for Ferrite: the same broken body in black meteor
rock, pitted and rough, with hot pink crystal growing out of every crack."""

import math

import numpy as np
import vm
from skinkit import Skin
from vm import Vector, lerp, rot, tr
from voyagers import ferrite as iron
from voyagers import o6kit as k

from skins import _wild as w

# body, thick layer, thin layer, chipped edge, dust on top: see ferrite.Rock.
METEOR = ("332D3A", "241F2A", "4A3E52", "8A7A94", "4E4258")
CRUST = ("241F2A", "332D3A", "4A3E52", "6E6078", "3A3244")
CRYSTAL = ("8A1070", "F028B8", "FF62D8", "FFC4F0")


class Meteor(iron.Rock):
    """One of Ferrite's stones as meteor rock: no layers of ore, small pits
    burned into its faces, a violet sheen on the ones that look up."""
    all = {}

    def __init__(self, seed, r, faces=13, rough=.16, extra=(), tilt=14, w=.008, of=None, layers=0):
        super().__init__(seed, r, faces, rough + .05, extra, tilt, w, CRUST if seed % 3 == 0 else METEOR, 0)
        rng = np.random.default_rng(seed + 900)
        v = rng.normal(0, 1, (9, 3))
        self.pits = [(np.array(self.on(q)[0]), rng.uniform(.012, .030)) for q in v]

    def mesh(self):
        bm = super().mesh()
        Meteor.all[id(bm)] = (self, bm)
        return bm

    def paint(self, co):
        c = np.array(self.color(co))
        for at, r in self.pits:
            d = float(np.linalg.norm(np.array(co) - at))
            if d < r * 1.5:
                c = c * (.45 if d < r else 1.25)
        return tuple(np.clip(c, 0, 1))


def grow(p, at, toward, spikes, seed=1, glow=0):
    """Crystals out of the rock at `at`, fanned round `toward`: (lean, turn, length, radius) each."""
    f = w.aim(at, toward)
    for i, (lean, turn, l, r) in enumerate(spikes):
        m = f @ rot(z=turn) @ rot(x=lean) @ tr(0, 0, -.03)
        p.add(k.crystal(l, r, 5 + (i + seed) % 2, w=0), "FFC8F4g" if i < glow else (lambda co, l=l: w.ramp(CRYSTAL, co[2] / l)), m, flat=True)


BIG = ((0, 0, .30, .050), (24, 20, .22, .040), (28, 140, .24, .038), (30, 260, .18, .036), (52, 80, .13, .028), (50, 200, .14, .028), (54, 320, .12, .026))
MID = ((0, 0, .20, .036), (28, 40, .15, .030), (30, 170, .14, .028), (34, 290, .12, .026))
SMALL = ((0, 0, .12, .024), (32, 70, .09, .020), (34, 230, .08, .018))


def shoulders(s):
    """Two great jagged boulders, each on its own pivot, crystal bursting from the top."""
    for node, q, seed, r in (("_boulder_l", 1, 301, (.25, .225, .25)), ("_boulder_r", -1, 304, (.265, .215, .26))):
        p = s.on(node)
        big = Meteor(seed, r, 15, .30, w=.010)
        p.add(big.mesh(), big.paint, flat=True)
        for j, (x, y, z, rr) in enumerate(((.17 * q, -.10, .10, .115), (.13 * q, .05, -.17, .13), (-.06 * q, -.13, .16, .10))):
            c = Meteor(seed + 7 + j, (rr, rr * .9, rr), 12, .24)
            p.add(c.mesh(), c.paint, tr(x, y, z) @ rot(x=30 * j, y=70 * j), flat=True)
        grow(p, big.on((.45 * q, .9, -.25))[0], (.42 * q, 1, -.20), BIG if q > 0 else MID, 2, 1)
        grow(p, big.on((q, .1, .35))[0], (q, .15, .30), SMALL, 3)
        # A crack of light over its front face.
        pts = [big.on(d, .002)[0] for d in ((-.5 * q, .5, .8), (-.2 * q, .25, .9), (.15 * q, .35, .85), (.4 * q, .0, .8), (.55 * q, -.2, .6))]
        p.add(vm.tube(pts, .008, 5, [.004, .010, .008, .009, .003]), iron.SEAM)
        # His marker light stays, set into the rock where the game looks down on it.
        # A second one looks out to the side.
        for d in ((-.12 * q, .8, .55), (q, .10, -.12)):
            n = big.on(d)
            f = k.place(n[0], n[1])
            p.add(k.block(.150, .085, .05, .010), "17131C", f, flat=True)
            p.add(k.block(.115, .050, .05, .006), "team", f @ tr(0, 0, .008), flat=True)


def core(s):
    """The heart: a cut crystal in a broken geode, points standing out all round it."""
    t = s.on("torso")
    at = (0, .435, .225)
    f = tr(*at)
    for i in range(9):
        a = 360 / 9 * i + 8
        l = (.20, .13, .17)[i % 3]
        t.add(k.crystal(l, (.034, .026, .030)[i % 3], 5, w=0), lambda co, l=l: w.ramp(CRYSTAL, co[2] / l), f @ rot(z=a) @ rot(x=-62) @ tr(0, 0, .055), flat=True)
    for i in range(7):
        a = 2 * math.pi * i / 7 + .3
        c = Meteor(330 + i, (.062, .055, .055), 10, .25)
        t.add(c.mesh(), c.paint, f @ tr(math.cos(a) * .150, math.sin(a) * .165, .0), flat=True)
    gem = [(math.cos(a) * r, y, math.sin(a) * r * .8) for r, y in ((.030, .175), (.092, .055), (.100, -.030), (.026, -.185)) for a in [2 * math.pi * i / 6 for i in range(6)]]
    t.add(k.shard(gem, .004), lambda co: w.ramp(("E03AC8", "FF9AF0", "FFF0FC"), .5 + 2.6 * co[1] + 1.2 * co[0]), f @ tr(0, 0, .105), flat=True)
    t.add(k.shard([(x * .55, y * .80, z * .6) for x, y, z in gem], 0), "FF9AE8g", f @ tr(0, .0, .150), flat=True)
    t.add(k.shard([(0, y, z) for y, z in ((.10, .0), (-.10, 0))] + [(.03, 0, .02), (-.03, 0, .02), (0, 0, .045), (0, 0, -.02)], 0), "FFC8F4g", f @ tr(-.085, .10, .07) @ rot(z=28), flat=True)
    # Veins of light from it across the chest plates.
    for pts in ([(.10, .50, .29), (.17, .56, .27), (.20, .64, .24), (.27, .68, .20)], [(-.10, .50, .29), (-.16, .58, .27), (-.25, .60, .23)], [(.09, .34, .28), (.15, .27, .27), (.23, .25, .23), (.27, .17, .20)], [(-.09, .34, .28), (-.17, .30, .26), (-.20, .20, .24)]):
        t.add(vm.tube(pts, .008, 5, [lerp(.011, .003, i / (len(pts) - 1)) for i in range(len(pts))]), iron.SEAM)


def crest(s):
    h = s.on("head")
    # A crown of crystal, tallest in the middle, and shards down the back of the head.
    for x, z, l, r, lean, back in ((0, .055, .22, .034, 0, -8), (.075, .045, .17, .028, 18, -8), (-.075, .045, .17, .028, -18, -8), (.130, .02, .12, .022, 36, -6), (-.130, .02, .12, .022, -36, -6), (.035, -.03, .17, .030, 10, -30), (-.045, -.03, .16, .028, -12, -32)):
        h.add(k.crystal(l, r, 5, w=0), lambda co, l=l: w.ramp(CRYSTAL, co[2] / l), tr(x, .195, z) @ rot(z=-lean) @ rot(x=back) @ rot(x=-90), flat=True)
    for q in (-1, 1):
        h.add(k.shard([(x * q, y, z) for x, y, z in ((.030, .108, .190), (.100, .125, .170), (.095, .098, .172), (.040, .088, .190), (.065, .105, .205))], .002), "FFC8F4g", flat=True)
        h.add(k.shard([(x * q, y, z) for x, y, z in ((.012, .145, .20), (.118, .190, .165), (.125, .150, .160), (.020, .118, .215), (.060, .170, .215), (.014, .175, .14), (.120, .200, .11))], .006), "241F2A", flat=True)
    # The beard: crystal needles hanging from the jaw.
    j = s.on("_jaw")
    for i in range(9):
        a = lerp(-62, 62, i / 8)
        l = .20 - .11 * abs(i - 4) / 4 + (.02 if i % 2 else 0)
        j.add(k.crystal(l, .021 if i % 2 else .026, 5, w=0), lambda co, l=l: w.ramp(CRYSTAL, co[2] / l), tr(math.sin(math.radians(a)) * .118, -.095, .015 + math.cos(math.radians(a)) * .105) @ rot(z=a * .25) @ rot(x=78), flat=True)


def growth(s):
    for node, spots in (("arm_l", ((.13, -.42, .02, 1, .5, 0, MID),)), ("arm_r", ((-.13, -.45, .0, -1, .4, -.2, SMALL), (-.05, -.38, -.13, -.3, .5, -1, MID))),
                        ("leg_l", ((.12, -.55, .06, 1, .7, .4, SMALL),)), ("leg_r", ((-.13, -.62, .04, -1, .8, .3, MID),)),
                        ("torso", ((.24, .30, -.20, .5, .35, -1, MID), (-.24, .36, -.20, -.5, .5, -1, SMALL), (-.27, .13, .13, -.8, -.1, .8, SMALL)))):
        p = s.on(node)
        for x, y, z, a, b, c, group in spots:
            grow(p, (x, y, z), (a, b, c), group, 4)
    # Slabs of the crater still standing behind him, one pivot each.
    for i, (x, y, r, a) in enumerate(((-.27, .0, (.115, .235, .075), 24), (.0, .06, (.125, .230, .080), 0), (.27, .0, (.115, .225, .075), -24))):
        p = s.on("_slabs[%d]" % i)
        c = Meteor(340 + i, r, 12, .30)
        p.add(c.mesh(), c.paint, rot(z=a), flat=True)
        p.add(vm.tube([c.on(d, .002)[0] for d in ((.2, .9, -.6), (-.1, .4, -.8), (.15, .0, -.9), (-.1, -.5, -.8))], .007, 5, [.003, .009, .008, .003]), iron.SEAM, rot(z=a))
        p.add(k.crystal(.13, .026, 5, w=0), lambda co: w.ramp(CRYSTAL, co[2] / .13), rot(z=a) @ tr(0, r[1] * .72, 0) @ rot(x=-90), flat=True)
    # The pebbles that fell with him and never landed.
    for i in range(8):
        r = (.062, .040, .075, .046, .055, .036, .068, .042)[i]
        p = s.on("_pebbles[%d]" % i)
        c = Meteor(360 + i, (r, r * .85, r * 1.05), 11, .28)
        p.add(c.mesh(), c.paint, flat=True)
        if i % 2 == 0:
            p.add(k.crystal(r * 1.5, r * .34, 5, w=0), lambda co, r=r: w.ramp(CRYSTAL, co[2] / (r * 1.5)), rot(x=-50, y=50 * i) @ tr(0, 0, r * .45), flat=True)


def build(b):
    s = Skin(b, __file__)
    was, iron.Rock = iron.Rock, Meteor

    def change(p):
        if id(p["bm"]) in Meteor.all:
            p["color"] = Meteor.all[id(p["bm"])][0].paint
    try:
        s.body(drop=[30, 31, 32, 33, 34, 35, 43, 44, 45, 46, 47, 48, 49, 50, 51, 52, 53, 54, 55, 56, 57, 58, 59, 60, 61, 62, 63, 64, 65, 150] + list(range(66, 74)) + list(range(79, 83)), change=change)
    finally:
        iron.Rock = was
    shoulders(s)
    core(s)
    crest(s)
    growth(s)
