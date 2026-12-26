"""Bone Digger (Deep Space): Regolith.

Somebody dug up the wrong hill. A long dinosaur skull sits where the cab was
(`_skull`) with a jaw that opens (`_jawbone`), the ribs (`_ribs_l`, `_ribs_r`) close round
the engine,
and the backbone runs down the stern into a tail (`_tail_a`, `_tail_b`). The
museum already tagged him (`_lantern` and `_label`); the ore bin (`_ore`) holds
what he found on the way.
"""

import math
import random

import vm
from mathutils import noise
from skinkit import Skin
from skins import _bones as o
from skins._sea_life import blend, rgb, smooth
from vm import Vector, lerp, rot, smoothstep, tr
from voyagers import o6kit as k

IRON = "2C2A2C"
HEART = (0, .150, .270)


def whole(p):
    """The skull before its windows: long, deep behind, narrow at the nose."""
    q = k.mirror(p)
    d = k.ell(q, (0, .190, .030), (.215, .175, .215))
    d = k.su(d, k.ell(q, (.120, .130, .060), (.120, .115, .170)), .06)  # cheek
    d = k.su(d, k.cap(q, (.050, .180, .180), (.028, .105, .640), .135, .082), .07)  # snout
    d = k.su(d, k.cap(q, (.090, .080, .200), (.040, .060, .660), .062, .050), .04)  # upper jaw
    d = k.su(d, k.cap(q, (.070, .325, .230), (.185, .300, .070), .040, .050), .04)  # brow
    d = k.su(d, k.cap(p, (0, .230, .400), (0, .205, .590), .030, .034), .05)  # ridge of the nose
    return k.su(d, k.cap(q, (.130, .330, -.120), (.215, .200, -.160), .040, .040), .05)  # back of the skull


def windows(p):
    q = k.mirror(p)
    d = k.ell(q, (.235, .205, .165), (.085, .074, .078))
    d = np_min(d, k.ell(q, (.165, .150, .370), (.055, .048, .078)))
    d = np_min(d, k.ell(q, (.095, .150, .610), (.032, .028, .040)))
    d = np_min(d, k.ell(q, (.235, .180, -.045), (.050, .078, .058)))
    return np_min(d, k.ell(q, (.130, .372, -.060), (.050, .040, .070)))


def np_min(a, b):
    import numpy as np
    return np.minimum(a, b)


def skull_field(p):
    return k.ss(whole(p), windows(p), .022)


def at(origin, way, lift=0.0, reach=.5):
    """The skull's surface from `origin` toward `way`."""
    d = Vector(way).normalized()
    yaw, pitch = math.degrees(math.atan2(d.x, d.z)), math.degrees(math.asin(d.y))
    return Vector(k.on_field(skull_field, origin, yaw, pitch, lift, reach)[0])


def skull(s):
    import numpy as np
    m = s.on("_skull")
    yaws = [-90, -80, -71, -63, -55, -47, -39, -31, -24, -18, -13, -8.5, -4, 0, 4, 8.5, 13, 18, 24, 31, 39, 47, 55, 63, 71, 80, 90, 100, 110, 120, 130, 141, 153, 166, 180, 194, 207, 219, 230, 240, 250, 260]
    pitch = [-80, -58, -42, -31, -23, -17, -11.5, -6, -1, 4, 9, 14, 20, 27, 35, 45, 60, 80]
    bone, dark = o.bony(2.0, 6.0), rgb(o.MARROW)

    def color(co):
        deep = float(whole(np.array([co]))[0])
        return blend(bone(co), dark, smoothstep(-.012, -.042, deep))
    m.add(k.sculpt(skull_field, HEART, yaws, pitch, .8), color)
    # Eyes: an amber lamp deep in each socket.
    for q in (-1, 1):
        m.add(vm.ellipsoid(.034, .040, .040, 12, 8), "FFB040g", tr(.170 * q, .205, .165))
        m.add(vm.torus(.046, .010, 14, 5), IRON + "m", tr(.182 * q, .205, .165) @ rot(z=90))
        # Brow horn, and the horn on the nose below.
        horn = [(.135 * q, .325, .120), (.190 * q, .470, .060), (.225 * q, .620, .050), (.225 * q, .760, .110)]
        m.add(o.along(horn, [.062, .052, .036, .004], 9), lambda co: blend(rgb("8A6A42"), rgb("F8EED4"), smoothstep(.34, .62, co[1])))
        m.add(vm.torus(.062, .012, 12, 5), "8A6A42", tr(.146 * q, .350, .110) @ rot(z=-22 * q, x=-18))
        # Cracks, and one iron staple holding the left cheek together.
        crack = [at((0, .16, z), (q, u, 0), .001) for z, u in ((.270, .55), (.285, .30), (.262, .12), (.280, -.08))]
        m.add(vm.tube(crack, .005, 4, [.001, .006, .005, .001]), o.MARROW + "n")
    m.add(o.along([(0, .225, .510), (0, .330, .530), (0, .430, .600)], [.050, .034, .003], 8), lambda co: blend(rgb("8A6A42"), rgb("F8EED4"), smoothstep(.24, .36, co[1])))
    for z in (.33, .47):
        a, c = at((0, .16, z), (1, .9, 0), .010), at((0, .16, z), (1, .45, 0), .010)
        m.add(vm.tube([a - Vector((.02, 0, 0)), a, c, c - Vector((.02, 0, 0))], .007, 5), IRON + "mn")
    # Teeth: long in front, small behind.
    rnd = random.Random(6)
    spots = []
    for q in (-1, 1):
        for i in range(10):
            z = lerp(.215, .690, i / 9)
            p = at((0, .080, min(z, .640)), (q * (1 if z < .62 else .55), -.62, 0 if z < .62 else .5), -.010)
            spots.append((p, (.10 * q, -1, .06), lerp(.060, .105, math.sin(math.pi * (.15 + .7 * i / 9))) * rnd.uniform(.85, 1.2), .019))
    bm, paint = o.teeth(spots, .75, 4)
    m.add(bm, paint)
    # The iron stand it was mounted on, still bolted to the deck.
    b = s.on("_body")
    b.add(vm.tube([(0, .80, .02), (0, 1.02, .02), (0, 1.10, .06)], .034, 8), IRON + "m")
    b.add(vm.lathe([(.130, .825), (.130, .845), (.050, .865)], 14), IRON + "m", tr(0, 0, .02))
    for i in range(3):
        b.add(o.vertebra(.070 - .004 * i, .075, .05, .3, .05), o.bony(i), tr(0, .900 + .070 * i, -.045 - .012 * i) @ rot(x=-72))


def jaw(s):
    j = s.on("_jawbone")
    for q in (-1, 1):
        pts = [(.205 * q, .050, -.040), (.200 * q, -.005, .070), (.165 * q, -.030, .230), (.105 * q, -.030, .430), (.030 * q, -.010, .610)]
        j.add(o.along(pts, [.030, .036, .032, .028, .026], 8, 1.0, (0, 1, 0)), o.bony(8.0 + q))
        # The tall blade of bone at the back of the jaw.
        j.add(vm.moved(k.plate([(-.060, -.02), (.085, -.02), (.040, .095), (-.025, .110)], .034, .010), tr(.203 * q, .030, .000) @ rot(y=-90)), o.bony(4.0), flat=True)
    j.add(vm.ellipsoid(.060, .034, .048, 10, 6), o.bony(5.0), tr(0, -.012, .605))
    line = [smooth([Vector((x * q, y, z)) for x, y, z in ((.190, .012, .110), (.165, -.005, .230), (.105, -.006, .430), (.040, .012, .600))], 4) for q in (-1, 1)]
    spots = [(p, (0, 1, .10), (.050, .072)[i % 2], .016) for side in line for i, p in enumerate(side) if i > 1]
    bm, paint = o.teeth(spots, .75, 4)
    j.add(bm, paint)


def cage(s):
    b = s.on("_body")
    # Backbone down over the stern.
    way = smooth([Vector(p) for p in ((0, 1.02, -.13), (0, 1.055, -.34), (0, .960, -.530), (0, .740, -.565), (0, .560, -.560))], 3)
    parts = []
    for i in range(1, len(way) - 1, 1):
        d = way[i + 1] - way[i - 1]
        out = Vector((0, 1, .0)) if i < 3 else Vector((0, .35, -1))
        parts.append(vm.moved(o.vertebra(.052, .078, .080, .25, .045), o.aim(way[i], -d, out)))
    b.add(vm.merge(*parts), o.bony(12.0, 10))
    for q in (-1, 1):
        side = s.on("_ribs_l" if q > 0 else "_ribs_r", like="_body")
        ribs = (
            ((0, 1.030, -.33), (.28, 1.080, -.40), (.555, .985, -.34), (.640, .860, -.02), (.560, .745, .36), (.330, .640, .535)),
            ((0, .960, -.53), (.30, .975, -.545), (.560, .860, -.500), (.640, .690, -.400), (.655, .520, -.300)),
            ((0, .840, -.56), (.28, .820, -.580), (.520, .700, -.560), (.625, .520, -.470), (.640, .350, -.380)),
            ((0, .700, -.57), (.24, .660, -.580), (.440, .540, -.560), (.560, .380, -.500), (.590, .230, -.420)),
        )
        for i, pts in enumerate(ribs):
            side.add(o.along([(x * q, y, z) for x, y, z in pts], [.040, .040, .036, .032, .014], 7, .62, (0, 1, 0), 2), o.bony(20.0 + i * 3 + q, 7))
        # Breast ribs under the drill and the clamp.
        for i, y in enumerate((.255,)):
            side.add(o.along([(.590 * q, y, .30), (.560 * q, y - .01, .470), (.400 * q, y - .02, .540), (.270 * q, y - .01, .535)], [.012, .026, .026, .014], 6, .6, (0, 1, 0), 2), o.bony(30.0 + q))
    tail(s)


def tail(s):
    way = smooth([Vector(p) for p in ((0, .400, -.560), (0, .300, -.650), (0, .200, -.790), (0, .140, -.960), (0, .160, -1.130), (0, .230, -1.270))], 2)
    for name, lo, hi in (("_tail_a", 0, 6), ("_tail_b", 6, 11)):
        parts = []
        for i in range(lo, hi):
            d = way[min(i + 1, len(way) - 1)] - way[max(i - 1, 0)]
            t = i / 10
            r = lerp(.058, .018, t)
            parts.append(vm.moved(o.vertebra(r * 1.08, .108, lerp(.105, .02, t), .5, lerp(.060, .0, t)), o.aim(way[i], -d)))
        s.on(name, like="_body").add(vm.merge(*parts), o.bony(40.0 + lo, 10))


def tag(pen, m, wide, high, seed):
    """A museum label on a string: catalog lines and a red dot."""
    c = high * .22
    pen.add(k.plate([(-wide / 2, -high), (wide / 2, -high), (wide / 2, -c), (wide / 2 - c, 0), (-wide / 2 + c, 0), (-wide / 2, -c)], .012, .003), "F6EBCF", m, flat=True)
    for z in (.008, -.008):
        pen.add(vm.ellipsoid(wide * .15, wide * .15, .003, 10, 4), "D03A30n", m @ tr(-wide * .22, -high * .40, z))
        rnd = random.Random(seed)
        for i in range(4):
            w = wide * rnd.uniform(.45, .8)
            y = -high * (.62 + .10 * i)
            pen.add(k.bar(w, high * .035, .003), "4A3A30n", m @ tr(-wide * .42 + w / 2, y, z))
        for i in range(2):
            pen.add(k.bar(wide * .42, high * .05, .003), "4A3A30n", m @ tr(wide * .22, -high * (.34 + .11 * i), z))
    pen.add(vm.torus(.014, .005, 10, 4), "B8863An", m @ tr(0, -c * .55, .004) @ rot(x=90))
    pen.add(vm.tube([m @ Vector((0, -c * .55, .008)), m @ Vector((-.004, .030, .006)), m @ Vector((0, .080, 0))], .005, 4), "C8B080n")


def tags(s):
    tag(s.on("_lantern"), tr(-.020, -.050, .030) @ rot(z=-6), .150, .215, 1)
    tag(s.on("_label"), tr(0, -.060, 0) @ rot(y=20), .135, .190, 2)


def finds(s):
    """The bin: an ammonite, a femur and some rock around them."""
    p = s.on("_ore")
    spiral = []
    for i in range(27):
        a = i * .52
        r = .024 * math.exp(.135 * a * .92)
        spiral.append((math.cos(a) * r, math.sin(a) * r, 0))
    n = len(spiral)
    shell = vm.tube(spiral, .02, 8, [(.010 + .040 * (i / n) ** 1.6) * (1.12 if i % 2 else .92) for i in range(n)])
    p.add(shell, o.cloudy("8A5A34", "E0B884", 20, "B88850"), tr(.240, .125, -.02) @ rot(y=28, x=-22))
    leg = [(-.40, .06, .02), (-.30, .10, -.01), (-.15, .135, -.05), (-.02, .13, -.09)]
    p.add(o.along(leg, [.040, .028, .028, .042], 8), o.bony(50.0))
    for q, c in ((-1, leg[0]), (1, leg[-1])):
        for z in (-.028, .028):
            p.add(vm.ellipsoid(.042, .040, .036, 9, 6), o.bony(51.0), tr(c[0], c[1] + .005, c[2] + z))
    rnd = random.Random(2)
    for x, y, z, r in ((-.12, .035, .06, .10), (.10, .03, -.10, .11), (.34, .02, .05, .075), (-.33, .02, -.08, .085)):
        turn = Vector((rnd.uniform(0, 50), 0, 0))
        p.add(vm.deform(vm.ellipsoid(r, r * .8, r, 7, 5), lambda v, turn=turn: v * (1 + .35 * noise.noise(v * 14 + turn))), "8A7660", tr(x, y, z), flat=True)


def limbs(s):
    """Shin bones strapped to the legs, claws on the clamp."""
    for name, q in (("_leg_l", 1), ("_leg_r", -1)):
        for x in (-.105, .105):
            s.on(name).add(o.along([(x, -.150, .235), (x * .9, -.280, .285), (x, -.420, .250)], [.036, .023, .034], 7), o.bony(60 + x))
        s.on(name).add(vm.moved(k.block(.30, .030, .030, .006), tr(0, -.285, .300)), "4A3626", flat=True)
        for x in (-.15, 0, .15):
            s.on(name).add(o.along([(x, -.515, .300), (x * 1.08, -.500, .390), (x * 1.12, -.590, .455)], [.036, .034, .003], 6), lambda co: blend(rgb("F4E8CC"), rgb("6A4E30"), smoothstep(.36, .45, co[2])))
    for name, q in (("_jaw_a", 1), ("_jaw_b", -1)):
        for y in (-.07, .07):
            s.on(name).add(o.along([(.110 * q, y, .345), (.095 * q, y, .455), (.010 * q, y * .9, .525)], [.034, .032, .003], 6), lambda co: blend(rgb("F4E8CC"), rgb("6A4E30"), smoothstep(.42, .51, co[2])))


def build(b):
    s = Skin(b, __file__)
    s.body(drop=["cab", "ore", "@_beacon", "@_lantern", "stencil", 150])
    skull(s)
    jaw(s)
    cage(s)
    tags(s)
    finds(s)
    limbs(s)
