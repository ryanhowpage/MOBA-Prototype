"""Sand King (Deep Space): Epoch.

A gold burial mask in a striped headcloth over the sealed helmet, two
hourglasses that ride in yokes over the shoulders and can turn over, and a
pleated robe that runs out in sand at the floor. She has no dial ring.
The mask hangs on `_mask`, the hourglasses on `_glass_l` and `_glass_r`.
"""

import math

import numpy as np
import vm
from skinkit import Skin
from skins import _desert as d
from vm import Vector, lerp, rot, smoothstep, tr
from voyagers import o6kit as k

LAPIS, GOLD, TEAL, CORAL = d.LAPIS, "EDB23E", d.TEAL, d.CORAL
CENTER = Vector((0, .0, -.010))


def mask_field(p):
    q = k.mirror(p)
    f = k.ell(q, (0, .012, -.012), (.150, .176, .152))
    f = k.su(f, k.ell(q, (0, -.105, .062), (.070, .052, .066)), .060)  # chin
    f = k.su(f, k.ell(q, (.066, -.030, .088), (.046, .044, .044)), .040)  # cheeks
    f = k.su(f, k.cap(q, (.018, .074, .143), (.092, .066, .098), .011, .008), .018)  # brows
    f = k.su(f, k.cap(q, (0, .058, .140), (0, -.020, .176), .012, .019), .020)  # nose
    f = k.su(f, k.ell(q, (.014, -.026, .160), (.012, .010, .014)), .010)
    f = k.su(f, k.ell(q, (0, -.064, .136), (.036, .0085, .020)), .008)  # lips
    f = k.su(f, k.ell(q, (0, -.082, .133), (.030, .0095, .020)), .008)
    return k.ss(f, k.ell(q, (.054, .036, .146), (.034, .017, .018)), .014)  # eye sockets


def near(x, y, z, lift=0.0):
    v = Vector((x, y, z)) - CENTER
    return k.on_field(mask_field, CENTER, math.degrees(math.atan2(v.x, v.z)), math.degrees(math.asin(v.y / v.length)), lift, .5)[0]


def mask(s):
    m = s.on("_mask", like="head")
    side_ = [6, 10, 14, 18, 22, 27, 33, 41, 52, 66, 84]
    yaws = [-a for a in side_[::-1]] + [-3, 0, 3] + side_ + [110, 145, 180, 215, 250]
    pitch = [-78, -60, -48, -41, -36, -32, -29, -26, -23, -20, -16, -12, -8, -4, 0, 4, 8, 12, 16, 20, 25, 32, 42, 58, 76]
    m.add(k.sculpt(mask_field, CENTER, yaws, pitch, .5), GOLD + "m")
    for side in (-1, 1):
        # A lit almond in lapis lines, drawn out to the temple.
        rim = [near(x * side, y, .14, .005) for x, y in ((.024, .032), (.040, .047), (.062, .049), (.086, .036), (.062, .024), (.040, .023))]
        mid = sum(rim, Vector()) / 6 + Vector((0, 0, .004))
        import bmesh
        bm = bmesh.new()
        c = bm.verts.new(mid)
        v = [bm.verts.new(q) for q in rim]
        for i in range(6):
            f = bm.faces.new((c, v[i], v[(i + 1) % 6]))
            f.normal_update()
            if f.normal.z < 0:
                f.normal_flip()
        m.add(bm, "FFE6A0g")
        m.add(vm.ellipsoid(.0105, .0125, .006, 8, 5), "14203A", tr(*(mid + Vector((0, 0, .001)))))
        for path, r in ((rim + rim[:1], .0055), ([near(x * side, y, z, .004) for x, y, z in ((.086, .036, .11), (.112, .030, .08), (.136, .030, .03))], .0065),
                        ([near(x * side, y, z, .004) for x, y, z in ((.020, .080, .14), (.055, .090, .13), (.092, .080, .10), (.128, .060, .05))], .0085)):
            m.add(vm.tube(path, r, 5, [r] * (len(path) - 1) + [r * .4]), LAPIS + "n")
        m.add(vm.cylinder(.030, .024, .020, 12, .004), GOLD + "m", tr(.140 * side, -.022, .012) @ rot(z=-90 * side))
    # The braided beard.
    e = s.on("_beard", like="head")
    for i in range(6):
        t = i / 5
        e.add(vm.ellipsoid(.026 - .006 * t, .024, .022 - .005 * t, 10, 6), (LAPIS if i % 2 == 0 else GOLD + "m"), tr(0, -.166 - .036 * i, .132 + .016 * t + .020 * t * t))
    e.add(vm.ellipsoid(.024, .018, .024, 9, 6), GOLD + "mn", tr(0, -.366, .176))


def nemes(s):
    m = s.on("_mask", like="head")

    def dome(u, t):
        a = math.radians(360 * u - 180)
        q = t * math.pi / 2
        low = .102 * smoothstep(-.4, .9, math.cos(a)) + .010 * (1 - smoothstep(-.4, .9, math.cos(a)))
        return Vector((math.sin(a) * .174 * math.sin(q) ** .9, lerp(.205, low, 1 - math.cos(q)), math.cos(a) * .176 * math.sin(q) ** .9 - .012))
    ts = [.02, .22, .34, .46, .58, .70, .82, .92, 1]
    d.sheet(m, dome, [i / 26 for i in range(27)], ts, lambda u, t: GOLD + "m" if t > .92 or any(a < t < b for a, b in ((.22, .34), (.46, .58), (.70, .82))) else LAPIS, thick=.010)
    m.add(vm.tube([dome(i / 14 * .56 + .22, 1.0) * 1.0 + Vector((0, .002, 0)) for i in range(15)], .012, 6), GOLD + "m")

    def fall(u, t):
        a = math.radians(180 - 104 * u)
        w = abs(u)
        r = lerp(.176, .176 + .085 * w ** 2 + .030, smoothstep(.0, .75, t))
        return Vector((math.sin(a) * r, lerp(.050 - .02 * (1 - w), -.225 - .030 * (1 - w), t), math.cos(a) * r * .92 - .012))
    ts = [i / 13 for i in range(14)]
    d.sheet(m, fall, [i / 20 * 2 - 1 for i in range(21)], ts, lambda u, t: GOLD + "m" if int(t * 13) % 2 else LAPIS, lining=d.GOLD_DK + "n", thick=.012, out=(0, 0, -1))
    # Two lappets over the collar, in front of the shoulders.
    for side in (-1, 1):
        def lap(u, t, side=side):
            w = lerp(.040, .056, t)
            return Vector(((.178 - .040 * t) * side + u * w * side, lerp(.02, -.400, t), .055 + .125 * smoothstep(0, .6, t) - .030 * u * u + .012 * u))
        ts2 = [i / 15 for i in range(16)]
        d.sheet(m, lap, [-1, -.5, 0, .5, 1], ts2, lambda u, t: GOLD + "m" if int(t * 15) % 2 == 0 else LAPIS, thick=.014, out=(0, 0, 1))
        m.add(vm.tube([lap(u, 1) for u in (-1, -.5, 0, .5, 1)], .010, 5), GOLD + "mn")
    # The tail at the nape, bound in gold.
    for i in range(6):
        m.add(vm.ellipsoid(.040 - .003 * i, .028, .032 - .002 * i, 10, 6), GOLD + "m" if i % 2 else LAPIS, tr(0, -.235 - .042 * i, -.205 - .006 * i))
    d.cobra(m, near(0, .120, .13, .012), .150, 1.25, GOLD)


def glass_shape(s, name, side):
    g = s.on(name)
    turn = rot(z=-7 * side)
    bulb = lambda y: .118 * math.sqrt(max(0.0, 1 - ((abs(y) - .100) / .108) ** 2)) if abs(y) > .055 else lerp(.017, .107, (abs(y) / .055) ** 1.6)
    ys = [-.196, -.17, -.135, -.10, -.075, -.055, -.035, -.018, 0, .018, .035, .055, .075, .10, .135, .17, .196]
    g.add(vm.loft([(y, max(bulb(y), .016), max(bulb(y), .016), 2.0) for y in ys], 20, cap0=None, cap1=None), "DDF2FFc", turn)
    # Sand: a heap below with a peak, what is left above sinking in the middle.
    low = [(max(bulb(y) - .010, .010), y) for y in (-.194, -.17, -.135, -.105)]
    g.add(vm.lathe(low + [(.060, -.080), (.004, -.050)], 18), "BE7A1Cg", turn)
    g.add(vm.lathe([(.010, .012), (.030, .035), (.074, .055), (.088, .072), (.040, .058), (.002, .044)], 16), "BE7A1Cg", turn)
    g.add(vm.lathe([(.0045, -.062), (.0045, .02)], 6), "FFDF9Ag", turn)
    for y in (-1, 1):
        g.add(vm.lathe([(.146, .0), (.152, .008), (.152, .026), (.140, .034), (.120, .046)] if y > 0 else [(.120, -.046), (.140, -.034), (.152, -.026), (.152, -.008), (.146, 0)], 22), GOLD + "m", turn @ tr(0, .196 * y, 0), flat=True)
        g.add(vm.torus(.152, .007, 22, 5), LAPIS + "n", turn @ tr(0, .213 * y, 0))
        g.add(vm.ellipsoid(.034, .022, .034, 10, 6), CORAL + "n", turn @ tr(0, .242 * y, 0))
    for i in range(4):
        a = math.radians(90 * i + 45)
        path = [(math.cos(a) * .134, y, math.sin(a) * .134) for y in (-.196, -.10, 0, .10, .196)]
        g.add(vm.tube(path, .010, 6, [.012, .008, .015, .008, .012]), GOLD + "m", turn)
    # The hoop that turns in the yoke, joined to its posts.
    g.add(vm.torus(.142, .009, 26, 6), GOLD + "m", turn)
    # The yoke, on the shoulder.
    t = s.on("torso")
    x, y0 = .44 * side, 1.0
    for z in (-1, 1):
        arm = d.k_smooth([(.285 * side, .800, .0), (.335 * side, .790, .085 * z), (.405 * side, .845, .150 * z), (x, .93, .166 * z), (x, y0, .166 * z)], 3)
        t.add(vm.tube(arm, .016, 7, d.taper([.030, .024, .018, .016, .016], len(arm))), d.GOLD_DK + "m", tr(0, 0, -.04))
        t.add(vm.cylinder(.030, .030, .030, 12, .006), GOLD + "m", tr(x, y0, .166 * z - .04 - .015) @ rot(x=90) @ tr(0, 0, 0))
        t.add(vm.ellipsoid(.016, .016, .012, 8, 5), CORAL + "n", tr(x, y0, .184 * z - .04))


def robe_pt(deg, t, off=0.0):
    a = math.radians(deg)
    q = t ** .85
    f = (.55 * math.cos(a * 18) + .45 * math.cos(a * 7 + .8)) * .020 * t ** .7 + off
    rx, rz = .190 + .285 * q + f, .148 + .300 * q + f
    return Vector((math.sin(a) * rx, .165 - 1.165 * t, math.cos(a) * rz - .010))


def robe(s):
    b = s.b
    hips, torso = b.bone("hips"), b.bone("torso")
    panels = [b.bone(q) for q in ("_robe_l", "_robe_r", "_robe_back")]
    thighs = [b.leg("leg_l", -.50, -.945)[0], b.leg("leg_r", -.50, -.945)[0]]

    def rule(co):
        up = smoothstep(.04, .17, co[1])
        low = smoothstep(-.05, -.75, co[1])
        left = smoothstep(-.12, .12, co[0])
        back = smoothstep(-.02, -.26, co[2])
        loose = low * .66
        return {q: w for q, w in {torso: up, hips: (1 - up) * (1 - low), thighs[0]: low * .34 * left, thighs[1]: low * .34 * (1 - left),
                                  panels[0]: loose * (1 - back) * left, panels[1]: loose * (1 - back) * (1 - left), panels[2]: loose * back}.items() if w > 0}
    p = s.on("hips", rule)
    n = 54
    cols = [k.srgb(h) for h in ("FFF0CE", "EFCB86", "C98B40")]

    def sand(co):
        t = min(max((.165 - co[1]) / 1.165, 0), 1)
        r = math.hypot(co[0] / (.190 + .285 * t ** .85), co[2] / (.148 + .300 * t ** .85))
        c = cols[0] + (cols[1] - cols[0]) * smoothstep(.10, .60, t)
        c = c + (cols[2] - c) * smoothstep(.62, .98, t)
        return tuple(np.clip(c * (.66 + .34 * smoothstep(.955, 1.03, r)), 0, 1))
    # The hem runs out in tongues of sand on the floor.
    tongue = lambda deg: .012 * math.cos(math.radians(deg) * 18)
    d.sheet(p, lambda u, t: robe_pt(360 * u - 180, t) + Vector((0, tongue(360 * u) * t ** 6, 0)), [i / n for i in range(n + 1)], [0, .08, .2, .34, .5, .66, .80, .90, .96, 1], sand, lining="8A5A2A", thick=.012, by_point=True)
    # Streams of brighter sand down the folds.
    for i in range(18):
        if i in (0,):
            continue
        dg = 20 * i
        t0 = (.10, .34, .22)[i % 3]
        path = [robe_pt(dg, lerp(t0, 1.0, j / 9), .004) for j in range(10)]
        ns = [Vector((math.sin(math.radians(dg)), .2, math.cos(math.radians(dg)))) for _ in path]
        p.add(vm.ribbon(path, ns, .02, .010, d.taper([.004, .013, .018, .024, .040], 10)), "FFE3A0b" if i % 2 else "F4C468")
    # Little heaps round the hem.
    heaps = []
    for i in range(20):
        dg = 18 * i + 9 * (i % 2)
        q = robe_pt(dg, 1.0, .010)
        r = .044 + .020 * ((i * 7) % 5) / 4
        heaps.append(vm.moved(vm.ellipsoid(r * 2.6, r * .50, r * 1.5, 9, 4), tr(q.x, -1.012, q.z) @ rot(y=dg)))
    p.add(vm.merge(*heaps), "E2AC5A")
    # Two gold hoops with her team between them.
    for t, w in ((.795, .0085), (.865, .0085)):
        p.add(vm.tube([robe_pt(360 * i / 60, t, .010) for i in range(61)], w, 5), GOLD + "mn")
    p.add(k.sweep([robe_pt(360 * i / 60, .83, .008) for i in range(60)], (0, 1, 0), k.ring_pts(.024, .009, 5), close=True), "team")


def apron(s):
    p = s.on("_apron", like="hips")

    def at(u, t, lift=0.0):
        w = lerp(.086, .125, t)
        base = robe_pt(0, .06 + .62 * t)
        return Vector((u * w, base.y - .045 * (1 - abs(u)) * t, base.z + .022 - .3 * (u * w) ** 2 + lift))
    ts = [0, .05, .17, .20, .32, .35, .47, .50, .62, .65, .77, .80, .94, 1]
    gold = [(0, .05), (.17, .20), (.32, .35), (.47, .50), (.62, .65), (.77, .80), (.94, 1)]
    d.sheet(p, at, [-1, -.8, -.3, .3, .8, 1], ts, lambda u, t: GOLD + "m" if abs(u) > .8 or any(a < t < b for a, b in gold) else LAPIS, thick=.016, out=(0, 0, 1))
    for i, t in enumerate((.11, .26, .41, .56, .71, .87)):
        q = at(0, t, .004)
        # An hourglass in each panel.
        r = .021 + .002 * i
        p.add(vm.merge(vm.slab([(-r, r * 1.3), (0, 0), (r, r * 1.3)], .010, 0), vm.slab([(-r, -r * 1.3), (r, -r * 1.3), (0, 0)], .010, 0)), (d.PALE, TEAL)[i % 2] + "n", tr(*q) @ rot(x=-14), flat=True)


def collar_pt(deg, t, lift=0.0):
    a = math.radians(deg)
    side = abs(math.sin(a))
    rx = float(np.interp(t, [0, .4, .75, 1], [.110, .200, .275, .330]))
    rz = float(np.interp(t, [0, .4, .75, 1], [.105, .150, .176, .192]))
    y = .845 - .020 * t - (.165 - .075 * side ** 1.5) * t ** 1.4
    return Vector((math.sin(a) * (rx + lift * .8), y + lift, math.cos(a) * (rz + lift * .8) - .006))


def build(b):
    s = Skin(b, __file__)
    s.body(drop=list(range(20, 64)) + [4, 6, 7, 8, 9, 13, 15, 16, 17, 18, 93, 94, 95] + list(range(96, 104)) + list(range(140, 178)))
    mask(s)
    nemes(s)
    glass_shape(s, "_glass_l", 1)
    glass_shape(s, "_glass_r", -1)
    robe(s)
    apron(s)
    torso = b.bone("torso")
    t = s.on("torso", torso)
    d.collar(t, collar_pt, [(0, .16, GOLD + "mn", .010), (.16, .34, TEAL + "n", .007), (.34, .40, GOLD + "mn", .011), (.40, .58, LAPIS + "n", .007), (.58, .64, GOLD + "mn", .011),
                            (.64, .82, CORAL + "n", .007), (.82, 1.0, GOLD + "m", .013)], 32)
    d.drops(t, collar_pt, 1.0, 1.10, [TEAL + "n", LAPIS + "n"], 26, .0145)
    for name, side in (("arm_l", 1), ("arm_r", -1)):
        a = s.on(name)
        # Gold armlets with an inlay.
        a.add(vm.band(-.150, -.080, .076, .080, 2.1, .014, 18), GOLD + "m")
        a.add(vm.band(-.126, -.104, .080, .084, 2.1, .012, 18), LAPIS + "n")
    s.on("head").add(vm.cylinder(.075, .085, .14, 14), "2A1E22", tr(0, -.23, -.005))
    d.slim(b, 26500)
