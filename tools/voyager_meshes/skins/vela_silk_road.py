"""Silk Road (Deep Space): Vela.

Her foil sails are painted silk with a gold star tile, she wears a merchant's
turban over the sealed helmet, a long open coat hung with camel bells and her
best carpet rolled up behind her. The rifle is a carved bow gun. The stars and
the lit edge of each sail stay on the script's own materials, so Solar Sail
still turns them gold.
"""

import math

import numpy as np
import vm
from skinkit import Skin
from skins import _desert as d
from vm import Vector, lerp, rot, smoothstep, tr
from voyagers import o6kit as k
from voyagers import vela as v0

PINK, PLUM, ORANGE, TEAL, GOLD = "D8327E", "8E1F5C", "F08A34", "22A7A8", d.GOLD
CREAM, WOOD, WOOD_DK = "FFEFD6", "8A4E2A", "5C3019"


def turban(s):
    h = s.on("head")
    c = Vector((0, .150, -.018))
    # The cap inside, then five swathes wound across each other.
    h.add(vm.lathe([(.150, -.075), (.186, -.030), (.196, .020), (.172, .075), (.110, .112), (0, .124)], 20), PLUM, tr(*c))
    for i, (y, tilt, turn, w, col) in enumerate(((-.052, .020, 0, .034, PINK), (-.008, .040, 40, .040, ORANGE), (.002, -.048, -30, .040, PINK), (.048, .046, 80, .036, PINK), (.066, -.040, 150, .034, ORANGE))):
        path = []
        for g in range(26):
            a = 2 * math.pi * g / 26
            yy = y + tilt * math.sin(a + math.radians(turn))
            r = .198 * math.sqrt(max(.05, 1 - (max(yy, 0) / .145) ** 2)) - (.026 if yy < -.03 else 0) * smoothstep(-.03, -.07, yy)
            path.append(c + Vector((math.sin(a) * r, yy, math.cos(a) * r * 1.04)))
        h.add(k.sweep(path, (0, 1, 0), k.ring_pts(w, .017, 6), close=True), col)
        edge = [p + Vector((p.x - c.x, 0, p.z - c.z)).normalized() * .010 + Vector((0, w * .92, 0)) for p in path]
        if i in (0, 2, 3):
            h.add(k.sweep(edge, (0, 1, 0), k.ring_pts(.0045, .0045, 4), close=True), GOLD + "mn")
    # The brooch, and beads across the brow.
    m = tr(0, .172, .196) @ rot(x=78)
    h.add(vm.cylinder(.040, .036, .014, 16, .004), GOLD + "m", m)
    h.add(vm.ellipsoid(.024, .012, .030, 8, 5), "6FFFF0g", m @ tr(0, .014, 0), flat=True)
    pts = [c + Vector((math.sin(a) * .206, -.066 - .012 * math.cos(a), math.cos(a) * .212)) for a in [math.radians(q) for q in range(-60, 61, 10)]]
    d.beads(h, pts, .011, [GOLD + "mn", TEAL + "n"], 1.0, 6)


def plume(s):
    p = s.on("_plume", like="head")
    mid = lambda t: Vector((.02 * math.sin(t * 2.6), .175 + .43 * t - .06 * t ** 3, .205 - .06 * t - .20 * t ** 2.4))

    def at(u, t):
        w = .060 * math.sin(math.pi * min(.10 + t * .90, 1) ** .8) ** .7
        return mid(t) + Vector((u * w, -.020 * abs(u), -.012 * abs(u)))
    ts = [0, .10, .22, .36, .50, .62, .74, .86, .95, 1]
    d.sheet(p, at, [-1, -.5, 0, .5, 1], ts, lambda u, t: "F0B93C" if .74 < t < .95 and abs(u) < .5 else (TEAL if abs(u) > .5 else "5FE0D2"), lining="14807E", thick=.010, out=(0, 0, 1))
    p.add(vm.tube([mid(i / 8) + Vector((0, 0, .004)) for i in range(9)], .006, 5, d.taper([.007, .002], 9)), GOLD + "mn")
    p.add(vm.ellipsoid(.018, .026, .006, 8, 5), "2350A8", tr(*(mid(.85) + Vector((0, 0, .006)))))


def scarf(s):
    p = s.on("_scarf", like="head")

    def at(u, t):
        w = lerp(.055, .120, t ** .7)
        z = -float(np.interp(t, [0, .10, .25, .45, .62, .80, 1], [.175, .235, .285, .325, .365, .395, .430]))
        return Vector((.03 + .10 * t + .02 * math.sin(t * 6) + u * w, .125 - .95 * t, z - .014 * math.cos(u * 6.5) * min(t * 3, 1)))
    ts = [0, .1, .22, .34, .46, .52, .60, .72, .84, .93, 1]
    d.sheet(p, at, [-1, -.84, -.42, 0, .42, .84, 1], ts, lambda u, t: GOLD + "m" if abs(u) > .84 or t > .93 else ("team" if .52 < t < .60 else (PINK if .84 < t < .93 else ORANGE)), lining="B8602A", thick=.010, out=(0, 0, -1))
    d.fringe(p, [at(-.9 + 1.8 * i / 8, 1) for i in range(9)], .055, GOLD, .014)


def sails(s):
    b = s.b
    for i, side in ((0, -1), (1, 1)):
        base, tip = b.bone("_sails[%d]" % i), b.bone("_sail_tips[%d]" % i)

        def rule(co, base=base, tip=tip):
            t = smoothstep(.17, .33, abs(co[0]))
            return {q: w for q, w in ((base, 1 - t), (tip, t)) if w > 0}
        for q in b.pieces:
            if q.get("node") == "_sails[%d]" % i:
                q["weights"] = rule
        p = s.on("_sails[%d]" % i, rule)

        def at(u, v, side=side, z=0.0):
            # Wider than the foil, its edge cut in three deep scallops.
            q = v0.sail_at(u, v * (1.10 + .13 * abs(math.sin(3 * math.pi * u)) * smoothstep(.5, 1, v)))
            return Vector((q.x * side, q.y, q.z + z))
        us = [0, .04, .10, .167, .25, .333, .42, .5, .583, .667, .75, .833, .90, .96, 1]
        vs = [0, .12, .24, .40, .56, .70, .82, .87, 1]

        def paint(u, v):
            if v > .87 or u < .04:
                return ORANGE
            if .82 < v < .87 or .04 < u < .10:
                return GOLD + "m"
            return PLUM if v < .12 else PINK
        for z, out in ((.004, 1), (-.004, -1)):
            d.sheet(p, lambda u, v, z=z: at(u, v, z=z), us, vs, paint, thick=.004, out=(0, 0, out))
            # The star tile, with a small star above and below it.
            for u, v, r in ((.42, .47, .125), (.74, .50, .058), (.15, .48, .058)):
                p.add(d.wrapped(lambda a, c, z=z: at(a, c, z=z), d.star(r, 8, .56, .005), u, v, (0, 0, out), 1, .008), "var:_sail_mats[%d]" % i, flat=True)
                p.add(d.wrapped(lambda a, c, z=z: at(a, c, z=z), d.star(r * .62, 8, .56, .005), u, v, (0, 0, out), 1, .013), TEAL + "n", flat=True)
                p.add(d.wrapped(lambda a, c, z=z: at(a, c, z=z), vm.moved(vm.cylinder(r * .20, r * .20, .006, 8), rot(x=90)), u, v, (0, 0, out), 1, .013), GOLD + "mn")
        # The lit edge, and a bead on each point of the scallops.
        p.add(vm.tube([at(q / 24, 1) for q in range(25)], .0085, 5), "var:_seam_mat")
        for u in (0, 1 / 3, 2 / 3, 1):
            p.add(vm.ellipsoid(.018, .022, .018, 7, 5), GOLD + "mn", tr(*at(u, 1)))


def coat_pt(deg, t, lift=0.0):
    a = math.radians(deg)
    q = t ** .9
    f = .010 * math.cos(a * 11) * t + lift
    rx, rz = lerp(.158, .315, q) + f, lerp(.128, .300, q) + f
    return Vector((math.sin(a) * rx, .205 - .760 * t, math.cos(a) * rz - .012 - .02 * t))


def coat(s):
    b = s.b
    torso = b.bone("torso")
    thighs = [b.leg("leg_l", -.40, -.74)[0], b.leg("leg_r", -.40, -.74)[0]]
    for name, a0, a1 in (("_coat_l", 16, 92), ("_coat_back", 88, 272), ("_coat_r", 268, 344)):
        bone = b.bone(name)

        def rule(co, bone=bone):
            up = smoothstep(.10, .20, co[1])
            low, left = smoothstep(.0, -.45, co[1]) * .30, smoothstep(-.10, .10, co[0])
            return {q: w for q, w in {torso: up, bone: (1 - up) * (1 - low), thighs[0]: low * left, thighs[1]: low * (1 - left)}.items() if w > 0}
        p = s.on("hips", rule)
        at = lambda u, t, a0=a0, a1=a1: coat_pt(lerp(a0, a1, u), t)
        n = 14 if a1 - a0 > 100 else 8
        lead = {"_coat_l": 0, "_coat_r": 1}.get(name)
        us = [0] + [.11 + .78 * i / n for i in range(n + 1)] + [1]
        ts = [0, .16, .34, .50, .66, .735, .79, .86, .885, .97, 1]

        def paint(u, t, lead=lead):
            if t > .97 or .86 < t < .885:
                return GOLD + "m"
            if .735 < t < .79:
                return "team"
            if t > .885 or (lead is not None and abs(u - lead) < .11):
                return ORANGE
            return PINK
        d.sheet(p, at, us, ts, paint, lining="5E1A44", thick=.012)
        m = 6 if n > 10 else 3
        for i in range(m):
            u = (i + .7) / (m + .4)
            a = math.radians(lerp(a0, a1, u))
            out = (math.sin(a), 0, math.cos(a))
            p.add(d.wrapped(at, d.star(.036, 8, .55, .006), u, .57, out, 1, .005), TEAL + "n", flat=True)
            p.add(d.wrapped(at, d.star(.024, 4, .45, .006), u, .33, out, 1, .005), GOLD + "mn", flat=True)
    # The coat's top: a sleeveless body open down the front.
    t = s.on("torso")

    def top(u, q):
        p, n = v0.BODY.around(lerp(24, 336, u), lerp(.475, .255, q), .014)
        return Vector(p)
    d.sheet(t, top, [0, .05] + [.05 + .90 * i / 14 for i in range(1, 15)] + [1], [0, .10, .5, .90, 1], lambda u, q: GOLD + "m" if u < .05 or u > .95 or q < .10 else PINK, thick=.012)
    # The sash, its knot and two loose ends.
    h = s.on("hips")
    h.add(vm.band(.108, .190, .178, .146, 2.2, .020, 26), TEAL)
    h.add(vm.torus(.171, .0065, 26, 5), GOLD + "mn", tr(0, .150, 0) @ vm.scl(1.06, 1, .90))
    h.add(vm.ellipsoid(.040, .034, .026, 10, 6), TEAL, tr(-.05, .148, .160))
    for x, ln, tilt in ((-.075, .22, 9), (-.035, .28, -4)):
        def end(u, q, x=x, ln=ln, tilt=tilt):
            return Vector((x + u * lerp(.014, .030, q) - math.sin(math.radians(tilt)) * ln * q, .135 - ln * q, .172 + .055 * q + .010 * math.sin(q * 8)))
        d.sheet(h, end, [-1, 0, 1], [0, .3, .6, .84, 1], lambda u, q: GOLD + "m" if q > .84 else TEAL, thick=.008, out=(0, 0, 1))


def bells(s):
    p = s.on("_bells", like="hips")
    cord = []
    for i in range(17):
        v = i / 16 * 2 - 1
        a = v * 1.25
        y = .070 - .075 * (1 - v * v)
        r = coat_pt(math.degrees(a), (.205 - y) / .76, .020)
        cord.append(Vector((r.x, y, r.z)))
    p.add(vm.tube(cord, .007, 5), CREAM + "n")
    for i, r in ((2, .024), (5, .029), (8, .036), (11, .029), (14, .024)):
        d.bell(p, cord[i], r)
        p.add(vm.ellipsoid(.012, .012, .012, 6, 5), (TEAL if i % 2 else d.CORAL) + "n", tr(*(cord[i] + Vector((0, .004, .008)))))


def carpet(s):
    p = s.on("_carpet", like="hips")
    c = Vector((0, .055, -.262))
    r = .074
    stripes = [0, .05, .10, .13, .24, .27, .42, .45, .55, .58, .73, .76, .87, .90, .95, 1]
    cols = [CREAM, "2350A8", GOLD, "B8283C", GOLD, "B8283C", GOLD, "2350A8", GOLD, "B8283C", GOLD, "B8283C", GOLD, "2350A8", CREAM]
    at = lambda u, t: c + Vector((lerp(-.30, .30, u), math.cos(2 * math.pi * t) * r, math.sin(2 * math.pi * t) * r))
    bms = {}
    for i, col in enumerate(cols):
        x0, x1 = stripes[i], stripes[i + 1]
        bms.setdefault(col, []).append(vm.moved(vm.cylinder(r, r, (x1 - x0) * .60, 16), tr(lerp(-.30, .30, x0), c.y, c.z) @ rot(z=-90)))
    for col, parts in bms.items():
        p.add(vm.merge(*parts), col)
    for side in (-1, 1):
        # The end shows the roll; a fringe hangs from the loose edge.
        spiral = [(.302 * side, c.y + math.cos(q * .62) * r * (1 - q / 24), c.z + math.sin(q * .62) * r * (1 - q / 24)) for q in range(22)]
        p.add(vm.tube(spiral, .0055, 4), "B8283C")
        p.add(vm.torus(r + .006, .012, 16, 6), WOOD_DK, tr(.17 * side, c.y, c.z) @ rot(z=90))
        p.add(k.bar(.034, .030, .016), GOLD + "m", tr(.17 * side, c.y + .01, c.z - r - .008))
        p.add(vm.tube([(.17 * side, c.y + r, c.z), (.165 * side, c.y + r + .02, c.z + .06), (.15 * side, .150, -.130)], .010, 5), WOOD_DK)
        d.fringe(p, [(.312 * side, c.y + math.cos(q) * r * .8, c.z + math.sin(q) * r * .8) for q in np.linspace(0, 5.4, 8)], .034, CREAM, .012)
    for i in range(5):
        for a in (150, 215, 280):
            q = math.radians(a)
            n = Vector((0, math.cos(q), math.sin(q)))
            p.add(vm.moved(d.star(.026, 4, .5, .006), k.place(c + Vector((-.112 + .056 * i, 0, 0)) * 1.0 + n * (r + .001), n)), (GOLD + "n" if i % 2 else CREAM + "n"), flat=True)


def bow(s):
    p = s.on("_rifle")
    for side in (-1, 1):
        limb = d.k_smooth([(0, -.012, .600), (.075 * side, -.012, .640), (.200 * side, -.012, .622), (.310 * side, -.010, .540), (.375 * side, -.008, .470), (.405 * side, -.006, .490), (.400 * side, -.006, .520)], 3)
        n = len(limb)
        p.add(vm.tube(limb, .02, 7, d.taper([.028, .027, .023, .018, .013, .011, .012], n)), WOOD)
        for q in (3, 7, 11):
            run = (limb[q + 1] - limb[q - 1]).normalized()
            p.add(vm.torus((.027, .022, .017)[(q - 3) // 4], .0065, 10, 5), GOLD + "mn", k.place(limb[q], run) @ rot(x=90))
        p.add(vm.ellipsoid(.018, .018, .018, 8, 6), GOLD + "mn", tr(*limb[-1]))
        # Carved leaves along the front of the limb.
        for q in (5, 9):
            p.add(vm.ellipsoid(.024, .010, .008, 6, 4), ORANGE + "n", tr(*(limb[q] + Vector((0, .018, .006)))) @ rot(y=28 * side))
        p.add(vm.tube([limb[n - 5], (.19 * side, .030, .385), (0, .062, .300)], .0042, 4), CREAM + "n")
    p.add(k.block(.080, .056, .070, .012), WOOD_DK, tr(0, -.010, .600), flat=True)
    p.add(vm.cylinder(.016, .016, .090, 8), GOLD + "mn", tr(-.045, -.012, .600) @ rot(z=-90))
    p.add(k.block(.018, .024, .022, .004), GOLD + "m", tr(0, .060, .300), flat=True)


def build(b):
    s = Skin(b, __file__)
    wood = {245: WOOD, 246: ORANGE, 249: ORANGE, 252: WOOD_DK, 255: WOOD, 272: WOOD, 278: "C9A25A"}

    def change(p):
        if p["i"] in wood:
            c = tuple(k.srgb(wood[p["i"]]))
            p["role"], p["color"] = "rgb:FFFFFF+ink", lambda co: c
    sail_off = list(range(148, 159)) + list(range(171, 175)) + list(range(175, 186)) + list(range(198, 202))
    s.body(drop=sail_off + list(range(15, 21)) + list(range(118, 128)) + list(range(133, 140)) + list(range(220, 236)) + [282, 283, 286, 287, 288], change=change)
    turban(s)
    plume(s)
    scarf(s)
    sails(s)
    coat(s)
    bells(s)
    carpet(s)
    bow(s)
    d.slim(b, 26500)
