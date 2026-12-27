"""Rewound (Flagship): Retrograde lives his life from its last day to its first.

The Last Day: a rusted wreck with half its armor gone, a cracked dead moon for
a head, a snapped arc for a ring and tatters for a coat. The Middle: the pieces
hang in the air and drift home, and what is broken glows along its seams. The
First Day: new white and gold, a living planet with seas and cities inside a
bright double ring, and the ring behind his back shining like a sunrise.
"""

import math
import random

import numpy as np
import vm
from skinkit import Skin
from skins import _burning as bu
from skins import _signals as sig
from skins import _sky as sky
from vm import Vector, lerp, rot, smoothstep, tr
from voyagers import o6kit as k
from voyagers import retrograde as base

GLOW = "var:_glow_mat"
GOLD, GOLD_L = "EDB949", "FFDF8C"
WHITE = "FBF6EA"
SUIT = {1: "262024", 2: "2C2440", 3: "3A2C66"}
BONE = {1: "9A8E7C", 2: "DCD0BC", 3: WHITE}
METAL = {1: "6E4E34", 2: "C39A4Am", 3: GOLD + "m"}


def rust(co):
    """Old violet paint that has mostly gone to rust."""
    x, y, z = co[0], co[1], co[2]
    n = math.sin(x * 47 + 2.1 * math.sin(y * 31)) * math.sin(y * 39 + z * 43) + .5 * math.sin(z * 71 - y * 23 + x * 30)
    c = bu.mix("5A3222", "A8623A", .5 + .5 * math.sin(x * 90 + y * 70 + z * 50))
    return bu.mix(c, "5E4C78", smoothstep(.35, .75, n))


def dusk(co):
    n = math.sin(co[0] * 23 + 2 * math.sin(co[1] * 19)) * math.sin(co[1] * 17 + co[2] * 21)
    return bu.mix("7A58A8", "C9B6DE", smoothstep(-.2, .8, n))


SHELL = {1: rust, 2: dusk, 3: WHITE}


def body(s):
    f = s.form
    gone = [*range(2, 5), *range(8, 11), *range(64, 71), *range(103, 110), 53, 54, 92, 93, *range(85, 91), *range(124, 130), *range(130, 136), *range(141, 164), *range(46, 52)]
    if f == 1:   # half of it is missing
        gone += [23, 24, 25, 114, 115, 116, 117, 118, 119, 120, 121, 58, 61, 95, 100, 36, 39, 137, 11, 13, 19]
    s.body(drop=gone, change=bu.repaint({"hull": SHELL[f], "trim": SUIT[f], "paint2": BONE[f], "C39A4A": METAL[f], "B9A2E6": {1: "4A3E48", 2: "8C6AC0", 3: "6E4AB0"}[f], "D9572B": METAL[f], "FFFFFF": SHELL[f]}))


# ------------------------------------------------------------------ the six pieces

def seam(pen, pts, w=.0055):
    """The line where a loose piece belongs."""
    pen.add(vm.tube(pts, w, 4), GLOW, ao=False)


def pieces(s):
    f = s.form
    metal, shell = METAL[f], SHELL[f]
    here = {1: (0, 3, 4), 2: range(6), 3: range(6)}[f]
    for i in range(6):
        q = 1 if i % 2 == 0 else -1
        node = ("arm_l", "arm_r", "torso", "torso", "leg_l", "leg_r")[i]
        pen, home = s.on("_bits[%d]" % i, like=node), s.on(node)
        if i < 2:
            for n, (lift, e0, e1, half) in enumerate(((.000, -46, 6, 96), (.010, -18, 40, 104), (.020, 14, 80, 116))):
                if f == 1 and n == 1:
                    continue
                g = []
                for c in range(9):
                    a = math.radians(lerp(-half, half, c / 8))
                    r = .080 + lift
                    e_low = e0 + (14 * math.sin(c * 2.7 + n) if f == 1 else 0)
                    g.append([(q * (math.cos(a) * r * math.cos(math.radians(e)) + .006), .010 + (r + .008) * math.sin(math.radians(e)), math.sin(a) * (r + .010) * math.cos(math.radians(e))) for e in (lerp(e1, e_low, j / 3) for j in range(4))])
                if i in here:
                    out, inner = k.shell(g, .010)
                    pen.add(vm.merge(out, inner), shell)
                    pen.add(vm.tube([c[-1] for c in g], .0062, 4), metal)
                if n == 0 and f == 2:
                    seam(home, [Vector(c[-1]) * .97 for c in g])
            if f == 3:
                # A tall gold fin on top, and a white one inside it.
                fin = [(-.066, .000), (.054, .000), (.034, .044), (-.020, .074), (-.086, .096)]
                for deep, size, c in ((.012, 1.0, GOLD + "m"), (.020, .66, WHITE)):
                    pen.add(vm.slab([(x * size, y * size) for x, y in fin], deep, .003, 1), c, tr(.036 * q, .094, 0) @ rot(z=-22 * q) @ rot(y=-90), flat=True)
            if i in here:
                p = tr(.098 * q, .040, 0) @ rot(y=90 * q)
                pen.add(vm.moved(vm.cylinder(.030, .026, .014, 14, .003), rot(x=90)), metal, p)
                pen.add(vm.moved(vm.cylinder(.018, .016, .010, 10), rot(x=90)), "team", p @ tr(0, 0, .010), ao=False)
        elif i < 4:
            g = []
            for c in range(8):
                t = c / 7
                top, low = .575 - .055 * t ** 1.6, lerp(.205, .400, t ** .8)
                if f == 1:
                    low += .035 * math.sin(c * 2.9) + .02
                g.append([base.BODY.around(q * lerp({1: 32, 2: 15, 3: 4}[f], 74, t), lerp(top, low, j / 6), .017 - .004 * t)[0] for j in range(7)])
            rim = [Vector(c[-1]) for c in g] + [Vector(p) for p in reversed(g[-1][:-1])]
            if i in here:
                out, inner = k.shell(g, .015)
                pen.add(vm.merge(out, inner), shell)
                pen.add(vm.tube(rim, .0065, 5), metal)
                g2 = [[base.BODY.around(q * lerp(20 if f == 2 else 9, 60, c / 5), lerp(.560 - .040 * (c / 5) ** 1.6, lerp(.300, .430, (c / 5) ** .8), j / 4), .025)[0] for j in range(5)] for c in range(6)]
                if f > 1:
                    out, inner = k.shell(g2, .010)
                    pen.add(out, WHITE if f == 3 else "9676C4")
                if f == 3:
                    for a in (14, 40, 66, 92, 118, 144, 166):   # rays of a sunrise round the clock
                        x, y = .113 * math.sin(math.radians(a)) * q, .460 + .113 * math.cos(math.radians(a))
                        p, n = base.BODY.on(x, y, .034)
                        ln = .034 if (a // 26) % 2 else .020
                        pen.add(vm.slab([(-.009, 0), (.009, 0), (0, ln)], .008, .001, 1), GOLD + "mn", k.place(p, n) @ rot(z=-a * q), flat=True)
            if f == 2:
                seam(home, [p * 1 for p in rim])
        else:
            skin = k.Skin([(-.040, .080, .086), (-.120, .080, .087), (-.300, .062, .069), (-.380, .056, .062)], 2.1)
            g = [[skin.around(q * a, y - .030 * math.cos(math.radians(a - 60)) + (.018 * math.sin(a * .31) if f == 1 and y < -.3 else 0), .006)[0] for y in (-.060, -.130, -.220, -.310)] for a in (-30, 0, 30, 60, 90, 120, 146)]
            if i in here:
                out, inner = k.shell(g, .011)
                pen.add(vm.merge(out, inner), shell)
                pen.add(vm.tube([Vector(c[-1]) for c in g], .0062, 5), metal)
                if f == 3:
                    pen.add(vm.tube([skin.around(q * a, -.100 - .16 * math.sin(math.radians((a + 10) * 1.4)), .020)[0] for a in range(-10, 121, 13)], .006, 5), GOLD + "m")
            if f == 2:
                seam(home, [Vector(c[-1]) * .985 for c in g])


def damage(s):
    """What the years did: cracks and holes in form 1, shining cracks and small
    pieces in the air in form 2."""
    f = s.form
    rng = random.Random(5)
    pen = s.on("torso")
    cracks = [[(20, .50), (28, .44), (24, .38), (36, .33), (32, .27)], [(-150, .55), (-160, .48), (-148, .42), (-158, .34), (-150, .25)], [(140, .52), (150, .45), (138, .37), (146, .30)],
              [(-60, .30), (-48, .25), (-56, .18), (-40, .13)]]
    for c in cracks:
        pts, nrm = zip(*[base.BODY.around(a, y, .004 if f == 1 else .008) for a, y in c])
        pen.add(bu.crack(pts, .020 if f == 1 else .016, nrm, .006), "0E0A0Cn" if f == 1 else GLOW, ao=False)
    # The chest clock's glass is cracked.
    if f < 3:
        for pts in ([(-.07, .05), (-.02, .02), (.01, -.03), (.06, -.05)], [(-.02, .02), (.02, .05), (.03, .08)], [(.01, -.03), (-.02, -.075)]):
            pen.add(bu.crack([(x, .460 + y, .149) for x, y in pts], .007, None, .003), "1A1216n" if f == 1 else GLOW, ao=False)
    if f == 1:
        # Bare ribs and cable where the plate is gone, and one bent spar.
        for i in range(4):
            y = .520 - .062 * i
            pts = [base.BODY.around(a, y + .018 * (a / 60) ** 2, .006)[0] for a in (22, 38, 54, 70, 84)]
            pen.add(k.sweep(pts, (0, 1, 0), [k.chamfered(.022 - .003 * j, .013, .003) for j in range(5)]), BONE[1] if i % 2 else "6E4E34", flat=True)
        for pts in ([(.060, .30, .115), (.090, .24, .135), (.070, .17, .125), (.095, .12, .110)], [(-.10, .60, .03), (-.15, .66, .06), (-.13, .72, .10)]):
            pen.add(vm.tube([Vector(p) for p in pts], .008, 5), "3A2E2C")
        arm = s.on("arm_r")
        for a in (30, 150, 270):   # what is left inside the bare forearm
            arm.add(vm.tube([(.034 * math.sin(math.radians(a)), y, .034 * math.cos(math.radians(a))) for y in (-.40, -.50, -.62)], .010, 5, [.012, .008, .010]), rust)
        arm.add(vm.band(-.625, -.600, .046, .050, 2.4, .012, 14), METAL[1])
        arm.add(vm.band(-.425, -.400, .050, .054, 2.4, .012, 14), METAL[1])
        arm.add(vm.ellipsoid(.058, .060, .058, 12, 8), "3A2E2C", None)
    if f == 2:
        spots = [("torso", (.23, .30, .12)), ("torso", (-.24, .24, .10)), ("torso", (.17, .62, .10)), ("torso", (-.16, .66, .04)), ("arm_l", (.13, -.42, .05)), ("arm_l", (.12, -.58, -.06)), ("arm_r", (-.13, -.46, .06)), ("arm_r", (-.12, -.30, -.07)),
                 ("leg_l", (.13, -.48, .06)), ("leg_l", (.10, -.70, .11)), ("leg_r", (-.13, -.56, .05)), ("leg_r", (-.11, -.78, .10))]
        for i, (node, at) in enumerate(spots):
            r = rng.uniform(.020, .034)
            pts = [Vector((math.cos(a) * r * rng.uniform(.7, 1.3), math.sin(a) * r * rng.uniform(.7, 1.3), 0)) for a in [math.tau * j / 5 for j in range(5)]]
            m = tr(*at) @ rot(x=rng.uniform(-40, 40), y=rng.uniform(0, 90), z=rng.uniform(0, 90))
            pn = s.on(node)
            pn.add(k.shard([p + Vector((0, 0, z)) for p in pts for z in (-.007, .007)], .002), ["9676C4", "DCD0BC", "C39A4Am"][i % 3], m, flat=True)
            pn.add(vm.tube([pts[0], pts[1], pts[2]], .0045, 4), GLOW, m, ao=False)


# ------------------------------------------------------------------ the head

def moon(s):
    f = s.form
    g, d, h = s.on("_globe"), s.on("_band"), s.on("head")
    flat = rot(x=90)
    if f == 1:
        # A dead moon: craters, dark cracks, and a bite gone from it.
        hits = [(Vector((math.sin(a) * math.cos(e), math.sin(e), math.cos(a) * math.cos(e))), r) for a, e, r in ((.5, .2, .34), (-.5, -.35, .28), (1.7, .5, .3), (3.0, 0, .4), (-1.6, .1, .30), (-.3, .75, .22), (.9, -.7, .24), (4.1, .6, .26), (.05, -.15, .14))]
        bite = np.array([.118, .112, .078])

        def field(p):
            r = np.linalg.norm(p, axis=1)
            n = p / r[:, None]
            dent = sum(.012 * np.clip(1 - np.arccos(np.clip(n @ np.array(c), -1, 1)) / w, 0, 1) for c, w in hits)
            return np.maximum(r - (.156 - dent), .082 + .010 * np.sin(p[:, 0] * 90) - np.linalg.norm(p - bite, axis=1))
        bm = k.sculpt(field, (-.03, -.03, -.02), [360 * i / 34 for i in range(34)], [lerp(-82, 82, i / 18) for i in range(19)], .3)

        def paint(co):
            v = Vector(co)
            if (v - Vector(bite)).length < .094:
                return bu.mix("2A1A20", "5A3A34", .5 + .5 * math.sin(co[1] * 160))
            n = v.normalized()
            c = bu.rgb(["8C8478", "A29A8C"][math.sin(n.x * 9 + 4 * math.sin(n.y * 5)) * math.sin(n.z * 7) > 0])
            for p, w in hits:
                a = math.acos(max(-1, min(1, n.dot(p)))) / w
                if a < 1.15:
                    c = bu.mix("%02X%02X%02X" % tuple(int(x * 255) for x in c), "C4BCAA" if a > .8 else "544C4C", .8)
            return c
        g.add(bm, paint)
        for path in ([(1.2, .30), (.85, .05), (1.0, -.25), (.55, -.45), (.6, -.8)], [(.2, .75), (-.15, .45), (.0, .15), (-.35, -.05), (-.25, -.4)], [(-1.2, .5), (-1.5, .1), (-1.25, -.3)], [(2.6, .6), (2.9, .2), (2.5, -.2), (2.8, -.6)]):
            v = [Vector((math.sin(a) * math.cos(e), math.sin(e), math.cos(a) * math.cos(e))) for a, e in path]
            g.add(bu.crack([n * .154 for n in v], .017, v, .008), "0E0A0Cn")
        rng = random.Random(3)
        for i, a in enumerate((20, 42, 58, 150, 172, 200, 300)):   # what is left of its ring
            m = rot(y=a) @ tr(0, rng.uniform(-.012, .012), .262) @ rot(x=rng.uniform(-25, 25), z=rng.uniform(-30, 30))
            d.add(bu.chunk(rng.uniform(.018, .034), i + 2, (1.5, .5, 1), 9), ["7A7068", "9A8E7C"][i % 2], m, flat=True)
        d.add(vm.moved(bu.hoop(.268, .040, .012, 44, 60, 142), flat), METAL[1])
        return
    if f == 2:
        def paint(co):
            x, y, z = co[0] / .158, co[1] / .150, co[2] / .158
            a = math.atan2(x, z)
            cloud = math.sin(y * 9 + 1.2 * math.sin(a * 2 + y * 5)) + .5 * math.sin(a * 5 - y * 13)
            return bu.mix(bu.mix("4A2C78", "8A5CC0", smoothstep(-1, .4, cloud)), "F6DDB4", smoothstep(.45, 1.1, cloud))
        g.add(vm.ellipsoid(.158, .150, .158, 28, 18), paint)
        for path in ([(1.2, .30), (.85, .05), (1.0, -.25), (.55, -.45)], [(2.6, .6), (2.9, .2), (2.5, -.2), (2.8, -.6)], [(-1.2, .5), (-1.5, .1), (-1.25, -.3)]):
            v = [Vector((math.sin(a) * math.cos(e), math.sin(e) * .95, math.cos(a) * math.cos(e))) for a, e in path]
            g.add(bu.crack([n * .160 for n in v], .011, v, .005), GLOW, ao=False)
        for a0, a1, dy in ((8, 98, .0), (106, 170, .008), (180, 262, -.006), (272, 318, .010)):
            d.add(vm.moved(bu.hoop(.226, .050, .010, 40, a0, a1), flat), BONE[2], tr(0, dy, 0))
            d.add(vm.moved(bu.hoop(.289, .044, .012, 40, a0 + 6, a1 + 4), flat), METAL[2], tr(0, -dy, 0))
        for i, a in enumerate((327, 339, 351)):
            d.add(bu.chunk(.024 - .003 * i, i + 9, (1.4, .5, 1), 9), [BONE[2], METAL[2]][i % 2], rot(y=a) @ tr(0, .014 * (i - 1), .262) @ rot(x=30 * i, z=20), flat=True)
        d.add(vm.ellipsoid(.026, .026, .026, 12, 8), GLOW, tr(.262, 0, 0), ao=False)
        return

    # The first day: seas, green and gold land, weather, and cities on the dark side.
    def world(co):
        x, y, z = co[0] / .158, co[1] / .150, co[2] / .158
        a = math.atan2(x, z)
        land = math.sin(a * 2 + 1.3 * math.sin(y * 4)) * math.cos(y * 3.1 + .7) + .45 * math.sin(a * 5 + y * 8) + .25 * math.sin(a * 9 - y * 14)
        c = bu.mix("3C8C98", "6CC4C0", smoothstep(-.5, .35, land))
        if land > .35:
            c = bu.mix("E6CE7E", "94A552", smoothstep(.35, .8, land))
        if abs(y) > .86:
            c = bu.rgb("FFFFFF")
        cloud = math.sin(y * 11 + 1.6 * math.sin(a * 3 + 1)) + .6 * math.sin(a * 6 + y * 5)
        return bu.mix("%02X%02X%02X" % tuple(int(q * 255) for q in c), "FFFFFF", smoothstep(1.0, 1.4, cloud) * .9)
    g.add(vm.ellipsoid(.158, .150, .158, 34, 22), world)
    rng = random.Random(8)
    for i in range(22):
        a, e = rng.uniform(1.9, 4.4), rng.uniform(-.7, .7)
        n = Vector((math.sin(a) * math.cos(e), math.sin(e) * .95, math.cos(a) * math.cos(e)))
        bu.lit(g, vm.ellipsoid(.0055, .0055, .003, 5, 3), lambda co: bu.rgb("FFE9A0"), k.place(n * .1585, n))
    d.add(vm.moved(bu.hoop(.216, .036, .012, 44), flat), WHITE)
    d.add(vm.moved(bu.hoop(.262, .016, .010, 44), flat), "B79AE8")
    d.add(vm.moved(bu.hoop(.294, .034, .013, 44), flat), GOLD + "m")
    for i in range(12):
        bu.lit(d, vm.ellipsoid(.0085, .006, .0085, 7, 4), lambda co: bu.rgb("FFF3C8"), rot(y=30 * i) @ tr(0, .006, .294))
    d.add(vm.ellipsoid(.026, .026, .026, 14, 9), "FFF6E0", tr(.255, 0, 0))
    # A collar of short sun rays round the cradle.
    for i in range(11):
        a = 30 * i + 30
        s.on("torso").add(vm.slab([(-.017, 0), (.017, 0), (0, .062 + .022 * (i % 2))], .009, .002, 1), GOLD + "m" if i % 2 else WHITE, tr(.108 * math.sin(math.radians(a)), .600, .094 * math.cos(math.radians(a))) @ rot(y=a) @ rot(x=28), flat=True)


# ------------------------------------------------------------------ the bladed ring

def halo(s):
    f, pen = s.form, s.on("_halo")
    blade = [(-.074, -.022), (.052, -.022), (.066, .030), (.112, .142), (.030, .100), (-.030, .050)]
    core = [(-.036, -.004), (.034, -.004), (.046, .038), (.070, .096), (.026, .072), (-.012, .034)]
    if f == 1:
        # One snapped arc with three blades left on it.
        parts = [(206, 338, 0, 0), (346, 372, .012, 7)]
        for a0, a1, out, turn in parts:
            m = rot(z=-turn)
            pen.add(bu.hoop(.412, .100, .040, 44, a0, a1), rust, m @ tr(0, out, 0))
            pen.add(bu.hoop(.372, .012, .048, 44, a0 + 5, a1 - 8), METAL[1], m)
        for a in (206, 338, 346):   # torn ends
            for j in range(4):
                pen.add(vm.slab([(-.012, 0), (.012, 0), (.006 * (-1) ** j, .030 + .012 * (j % 3))], .026, .002, 1), rust, rot(z=-a) @ tr(0, .372 + .026 * j, 0) @ rot(z=(90 if a in (206, 346) else -90) + 14 * (j - 1.5)), flat=True)
        for a, tilt in ((224, 0), (270, 9), (315, -22)):
            pen.add(vm.slab(blade, .022, .004, 1), rust, rot(z=-a) @ tr(0, .462, 0) @ rot(z=tilt, x=tilt), flat=True)
        for a in (240, 290):
            pen.add(bu.crack([(math.sin(math.radians(a + da)) * r, math.cos(math.radians(a + da)) * r, -.0215) for da, r in ((0, .365), (3, .395), (-2, .425), (2, .460))], .018, [(0, 0, -1)] * 4, .004), "0E0A0Cn")
        # Bare spokes still hold it to the yoke.
        for a in (232, 300):
            r = math.radians(a)
            pen.add(vm.tube([(0, 0, .02), (math.sin(r) * .18, math.cos(r) * .18, .030), (math.sin(r) * .37, math.cos(r) * .37, 0)], .011, 6, [.013, .009, .011]), "4A3A34")
        for z in (-.022, .022):
            pen.add(vm.tube([(math.sin(math.radians(a)) * .412, math.cos(math.radians(a)) * .412, z) for a in range(248, 300, 8)], .0065, 4), GLOW, ao=False)
        return
    gaps = [(4, 56, .010), (64, 118, -.004), (126, 172, .014), (180, 236, 0), (246, 300, .008), (308, 340, .020)] if f == 2 else [(0, 360, 0)]
    for a0, a1, out in gaps:
        r = math.radians((a0 + a1) / 2)
        m = tr(math.sin(r) * out, math.cos(r) * out, 0) if f == 2 else rot()
        pen.add(bu.hoop(.412, .096, .040, 56, a0, a1), "B9A4D8" if f == 2 else WHITE, m)
        for z in (-.0215, .0215):
            line = [(math.sin(math.radians(a)) * .384, math.cos(math.radians(a)) * .384, z) for a in np.linspace(a0 + 2, a1 - 2 if f == 2 else a1, max(4, int((a1 - a0) / 8)))]
            pen.add(vm.tube(line, .0085, 4), GLOW, m, ao=False)
            pen.add(bu.hoop(.446, .014, .006, 56, a0, a1), METAL[f], m @ tr(0, 0, z))
    for i in range(12):
        if f == 2 and i in (2, 4, 6, 8, 10, 0):
            continue
        for z in (-1, 1):
            pen.add(k.block(.012 if i % 3 else .024, .030, .010, .002), METAL[f], rot(z=-30 * i) @ tr(0, .416, .022 * z), flat=True)
    rng = random.Random(6)
    for i in range(8):
        a = 45 * i + 22.5
        if f == 2:
            if i == 7:
                continue
            loose = i in (1, 4)
            m = rot(z=-a) @ tr(0, .462 + (.030 if loose else 0), 0) @ rot(z=18 if loose else 0, y=20 if loose else 0)
            pen.add(vm.slab(blade, .022, .004, 1), dusk, m, flat=True)
            pen.add(vm.slab(core, .030, .002, 1), "E8DCC8", m, flat=True)
            if loose:
                pen.add(vm.tube([rot(z=-a) @ Vector((x, .464, 0)) for x in (-.05, 0, .045)], .006, 4), GLOW, ao=False)
        else:
            m = rot(z=-a) @ tr(0, .462, 0)
            pen.add(vm.slab(blade, .022, .004, 1), GOLD + "m", m, flat=True)
            bu.lit(pen, vm.slab(core, .032, .002, 1), lambda co: bu.mix("FFC24A", "FFF6D0", smoothstep(.45, .56, math.hypot(co[0], co[1]))), m)
            for da, ln in ((-22.5, .062), (-13, .040), (13, .034)):   # the rays of a sunrise
                pen.add(vm.slab([(-.012, 0), (.012, 0), (0, ln)], .012, .002, 1), GOLD + "m", rot(z=-a - da) @ tr(0, .458, 0), flat=True)
    if f == 2:
        for i, a in enumerate((348, 354, 60, 122, 241)):
            r = math.radians(a)
            pen.add(bu.chunk(.020, i + 3, (1, 1.3, .7), 9), ["B9A4D8", "C39A4Am"][i % 2], tr(math.sin(r) * (.405 + .02 * (i % 3)), math.cos(r) * (.405 + .02 * (i % 3)), .01 * (i % 2)), flat=True)
    else:
        pen.add(k.shard([(x, y, z) for z in (-.032, .032) for x, y in ((-.034, .352), (.034, .352), (.030, .446), (0, .476), (-.030, .446))], .005), GOLD + "m", flat=True)
        for z in (-1, 1):
            bu.lit(pen, sky.star(.030, .34, 4, .010), lambda co: bu.rgb("FFF6D0"), tr(0, .404, .033 * z) @ rot(y=0 if z > 0 else 180))


# ------------------------------------------------------------------ the coat

def coat(s):
    b, f = s.b, s.form
    hips = b.bone("hips")
    for side, q in (("l", 1), ("r", -1)):
        t0, t1, thigh = b.bone("_tail_" + side), b.bone("_tail_%s2" % side), b.bone("leg_" + side, "thigh")

        def cloth(phi, t, off=0.0, end=1.0, q=q):
            t = t * end
            u = t ** .9
            a = math.radians(phi)
            fold = math.sin(a * 7.5 + .8) + .45 * math.sin(a * 13 + 1.1)
            amp = .030 * t
            rx, rz = .160 + .120 * u, .130 + .165 * u
            front = smoothstep(110, 48, phi)
            drop = lerp(.034, -.660 + .230 * front - .040 * math.sin(math.radians(phi - 90) * 2), t)
            return Vector((q * math.sin(a) * (rx + fold * amp + off), drop, math.cos(a) * (rz + fold * amp + off)))

        def rule(co, q=q, t0=t0, t1=t1, thigh=thigh):
            phi = math.degrees(math.atan2(q * co[0], co[2])) % 360
            low = smoothstep(.02, -.20, co[1])
            out = smoothstep(150, 70, phi) * .60 * smoothstep(-.02, -.40, co[1])
            end = smoothstep(-.20, -.40, co[1]) * (1 - out)
            w = {hips: 1 - low, t0: low * (1 - out) * (1 - end), t1: low * (1 - out) * end, thigh: low * out}
            return {n: v for n, v in w.items() if v > .001}
        pen = s.on("hips", weights=rule)
        if f == 3:
            strips = [(50, 174, 1.0)]
        elif f == 2:
            strips = [(50, 76, .78), (79, 104, .95), (107, 130, .70), (133, 152, .92), (155, 174, .80)]
        else:
            strips = [(54, 70, .50), (78, 96, .86), (112, 122, .42), (128, 150, .97), (158, 172, .66)] if q > 0 else [(60, 74, .34), (92, 108, .95), (126, 146, .72), (154, 173, .90)]
        color = {1: lambda co: bu.mix("3A2C34", "7A5C62", .5 + .5 * math.sin(co[0] * 60 + co[1] * 25)), 2: dusk, 3: WHITE}[f]
        lining = {1: "2A2026", 2: "5A3A92", 3: "6E4AB0"}[f]
        for a0, a1, end in strips:
            n = max(3, int((a1 - a0) / 8.5))
            cols = 15 if f == 3 else n
            rows = []
            for i in range(cols):
                u = i / (cols - 1)
                torn = end if f == 3 else end * (1 - (.16 if f == 1 else .10) * abs(math.sin(i * 2.4 + a0)))
                rows.append([cloth(lerp(a0 + 8 * t, a1 - 5 * t, u), t, 0, torn) for t in [j / 8 for j in range(9)]])
            out, inner = k.shell(rows, .011)
            pen.add(out, color)
            pen.add(inner, lining + "n")
            if f == 2:
                pen.add(vm.tube([r[-1] for r in rows], .0055, 4), GLOW, ao=False)
            if f == 3:
                pen.add(k.sweep([r[-1] for r in rows], (0, 1, 0), k.ring_pts(.018, .009, 6)), GOLD + "m")
                for line in (rows[0], rows[-1]):
                    pen.add(vm.tube(line, .0065, 5), GOLD + "m")
                band = [cloth(lerp(a0 + 7, a1 - 5, i / 16), .88 - .04 * (i % 2), .006) for i in range(17)]
                pen.add(vm.tube(band, .0055, 4), GOLD + "m")
        if f == 2:   # scraps of cloth on their way back
            rng = random.Random(4 + q)
            for i, (phi, t) in enumerate(((68, .93), (92, 1.06), (118, .86), (142, 1.05), (164, .96))):
                p = cloth(phi, t, .02)
                w = rng.uniform(.020, .032)
                pen.add(k.shard([Vector((x, y, z)) for z in (-.004, .004) for x, y in ((-w, -w * .7), (w * .8, -w), (w, w * .6), (-w * .5, w))], .001), "9676C4" if i % 2 else "C9B6DE", tr(*p) @ rot(y=phi * q, z=rng.uniform(-40, 40)), flat=True)
        if f == 3:
            pen.add(vm.tube([cloth(a, .05, .010) for a in range(56, 172, 12)], .009, 6), GOLD + "m")


def light(s):
    """Team light that a torn or crowded back would hide."""
    pen = s.on("torso")
    for i in range(3):
        p, n = base.BODY.around(180, .350 - .070 * i, .012)
        for q in (-1, 1):
            pen.add(k.bar(.050, .018, .010), "team", k.place(p, n) @ tr(.050 * q, 0, .006) @ rot(z=20 * q), ao=False, flat=True)
    for side in "lr":
        s.on("arm_" + side).add(vm.band(-.300, -.284, .049, .052, 2, .012, 16), "team", ao=False)
        s.on("leg_" + side).add(vm.band(-.556, -.540, .076, .085, 2.2, .010, 16), "team", ao=False)


def build(b, form=1):
    s = Skin(b, __file__, form)
    body(s)
    pieces(s)
    if form < 3:
        damage(s)
    moon(s)
    halo(s)
    coat(s)
    light(s)
    sig.trim(b, most=26200)
