"""Drill Dragon (Deep Space): Torque.

The rig dug too deep and something in the rock put it on. A stone dragon's head
with a drill for a horn (_nose) and a jaw full of steel (_jaw); three rows of
stone scales with the heat of his flywheel between them; a ridge of plates down
the back; a long jointed tail (_tail) that ends in a drill (_tail_bit). His
spanner has lost its jaw to a third (_bit). All three turn with his spin.
"""

import math

import vm
from skinkit import Skin
from skins import _fire_rock as f
from vm import Vector, lerp, rot, smoothstep, tr
from voyagers import o6kit as k

DARK, STONE, PALE = "7A5C40", "C09868", "F0D8A8"
STEEL = "D5D9DE"
HEAT, EYE = "var:_rim_mat", "var:_lamp_mat"
CHEST = k.Skin([(.82, .300, .200), (.77, .420, .275), (.72, .450, .292), (.50, .452, .296), (.30, .430, .290), (.22, .385, .262), (.10, .300, .215)], 4.0)


def rock(seed=0.0, freq=9.0):
    a, m, c = f.rgb(DARK), f.rgb(STONE), f.rgb(PALE)

    def paint(co):
        t = f.noise(co, freq, seed)
        return f.blend(f.blend(a, m, t * 1.7), c, max(0, t - .62) * 1.5)
    return paint


def skull(p):
    q = k.mirror(p)
    d = k.ell(q, (0, .130, -.030), (.225, .175, .225))
    d = k.su(d, k.cap(q, (0, .095, .080), (0, .035, .430), .158, .098), .08)
    d = k.su(d, k.ell(q, (.062, .070, .490), (.040, .038, .046)), .035)
    d = k.su(d, k.cap(q, (.085, .225, .240), (.215, .265, .020), .046, .040), .040)
    d = k.su(d, k.ell(q, (.185, .010, .030), (.080, .095, .130)), .06)
    d = k.su(d, k.cap(q, (.110, -.015, .160), (.080, -.010, .420), .045, .035), .04)
    d = k.ss(d, k.ell(q, (.165, .165, .215), (.060, .034, .060)), .018)
    d = k.ss(d, k.ell(q, (.052, .082, .545), (.017, .014, .022)), .010)
    d = k.ss(d, k.ell(q, (0, -.175, .360), (.200, .140, .340)), .020)
    return d


def jaw(p):
    q = k.mirror(p)
    d = k.cap(q, (0, -.045, -.080), (0, -.055, .270), .125, .080)
    d = k.su(d, k.ell(q, (.130, -.020, -.070), (.050, .070, .090)), .05)
    d = k.su(d, k.ell(q, (0, -.110, .270), (.045, .040, .045)), .04)
    return k.ss(d, k.ell(q, (0, .115, .130), (.260, .150, .420)), .016)


def head(s):
    pen, view = s.on("head"), (0, .080, .100)
    pen.add(k.sculpt(skull, view, k.dense_front(28, 14), [-80, -62, -48, -38, -30, -23, -16, -10, -4, 2, 8, 14, 21, 28, 36, 46, 60, 78], .75), rock(1), flat=True)
    low = s.on("_jaw")
    low.add(k.sculpt(jaw, (0, -.080, .060), k.dense_front(22, 10), [-80, -58, -40, -26, -14, -5, 3, 10, 18, 30, 50, 75], .55), rock(4), flat=True)
    # The furnace in his throat.
    low.add(vm.ellipsoid(.080, .022, .150, 12, 5), EYE, local=tr(0, -.022, .060))
    for q in (-1, 1):
        p = f.surface(skull, view, .160 * q, .165)
        m = tr(p.x, p.y, p.z - .004) @ rot(y=34 * q, z=18 * q)
        pen.add(vm.ellipsoid(.052, .024, .020, 12, 6), EYE, local=m)
        pen.add(vm.ellipsoid(.007, .023, .0225, 6, 4), "1A0E06", local=m)
        # Teeth: steel, long in front.
        for i in range(6):
            t = i / 5
            x, z, ln = lerp(.150, .055, t ** 1.4), lerp(.160, .485, t), (.070, .060, .072, .062, .080, .105)[i]
            f.metal(pen, vm.lathe([(.022, 0), (.017, -ln * .5), (.0015, -ln)], 6), STEEL, tr(x * q, -.030 + .012 * t, z))
            if i < 5:
                f.metal(low, vm.lathe([(.019, 0), (.014, ln * .45), (.0015, ln * .85)], 6), STEEL, tr(lerp(.115, .040, t ** 1.3) * q, -.042, lerp(.040, .310, t)))
        # Horns: rings of stone, pale and dark by turns, swept back.
        root = Vector((.140 * q, .245, -.070))
        pts = [root, root + Vector((.085 * q, .130, -.070)), root + Vector((.190 * q, .270, -.110)), root + Vector((.250 * q, .430, -.080)), root + Vector((.235 * q, .560, -.010))]
        ax = [Vector(p) for p in f.spline(pts, 4)]

        def bands(co, ax=ax):
            i = min(range(len(ax)), key=lambda n: (ax[n] - Vector(co)).length_squared)
            return f.rgb(PALE if (i // 2) % 2 == 0 else "6E5E4C")
        pen.add(f.horn(pts, .066, .006, 10, ridges=12, deep=.16), bands)
        # Spikes along the jaw.
        for i, (y, z, ln) in enumerate(((.030, -.020, .140), (-.040, .030, .105))):
            pen.add(f.shard(ln, .030, 5, seed=i), rock(i), local=f.aim((.225 * q, y, z), (q, .15 - .4 * i, -.75), 20), flat=True)
    # The horn on his nose is a drill in a steel collar.
    n = s.on("_nose")
    f.metal(n, f.drill(.300, .074, 3.5, .36, 14, 26), STEEL)
    n.add(vm.torus(.074, .014, 16, 6), HEAT)
    f.metal(pen, vm.lathe([(.100, -.060), (.092, -.010), (.078, .006)], 14), "8C8F96", tr(0, .118, .395) @ rot(x=38))


def scales(s):
    pen = s.on("torso")
    for row, (y0, y1, lift, n, off) in enumerate(((.445, .255, .004, 12, 0), (.620, .385, .016, 12, 15), (.790, .560, .026, 12, 0))):
        # The heat under each row's points.
        pts = [CHEST.around(d, lerp(y0, y1, .74), lift - .002)[0] for d in range(0, 360, 10)]
        pen.add(k.sweep(pts, (0, 1, 0), [(-.030, -.004), (.030, -.004), (.030, .004), (-.030, .004)], close=True), HEAT, flat=True)
        for i in range(n):
            d = off + 360 / n * i
            pen.add(f.scale_plate(CHEST, d, 360 / n * 1.06, y0, y1, lift, .020), rock(i * 1.3 + row * 5, 7.0), flat=True)
    # A gorget where the neck comes out.
    pen.add(vm.loft([(.755, .335, .225, 3.6), (.800, .300, .215, 3.0), (.840, .215, .190, 2.4)], 20, cap0=0, cap1=0), rock(9))
    # Plates down the spine, and his team between them.
    for i, (y, ln, z) in enumerate(((.790, .380, -.230), (.625, .430, -.310), (.440, .360, -.310), (.275, .250, -.285))):
        m = f.aim((0, y, z), (0, .62, -.80), 90)
        pen.add(f.shard(ln, .150 - .016 * i, 6, seed=i, waist=.34), rock(i * 3), local=m @ vm.scl(1, 1, .55), flat=True)
        pen.add(vm.ellipsoid(.075, .020, .050, 10, 4), HEAT, local=m)
    for q in (-1, 1):
        s.light("torso", (.215 * q, .505, -.366), .150, (0, 0, 24 * q), .050)
    for name, q in (("arm_l", 1), ("arm_r", -1)):
        arm = s.on(name)
        for i, (x, z, ln, out) in enumerate(((.10, .085, .150, .55), (.12, -.075, .165, .60), (.04, .005, .125, .25))):
            arm.add(f.shard(ln, .050, 5, seed=i + q), rock(i + q), local=f.aim((x * q, .130, z), (out * q, 1, -.25), 30 * i), flat=True)


def tail(s):
    line = f.spline([(0, .030, -.170), (.010, -.060, -.330), (.040, -.215, -.480), (.100, -.370, -.640), (.200, -.450, -.810), (.320, -.420, -.955)], 5)
    n = len(line) - 1
    pen = f.chain(s, ["_tail[%d]" % i for i in range(4)], "hips", line)
    count = 11
    for i in range(count):
        t = (i + .5) / count
        a = min(int(t * n), n - 1)
        p = line[a].lerp(line[a + 1], t * n - a)
        d = (line[min(a + 2, n)] - line[max(a - 1, 0)]).normalized()
        r, h = lerp(.155, .070, t), .050
        m = f.aim(p, d)
        pen.add(vm.lathe([(r * .80, -h), (r, -h * .5), (r * 1.02, h * .3), (r * .74, h)], 10), rock(i * 2, 12), local=m, flat=True)
        pen.add(vm.lathe([(r * .70, h * .7), (r * .70, h * 1.35)], 10), HEAT if i % 2 else "2E2720", local=m)
        # A row of small spikes along the top.
        up = (Vector((0, 1, 0)) - d * d.y).normalized()
        pen.add(f.shard(r * .85, r * .30, 4, seed=i), PALE, local=f.aim(p + up * r * .80, up + d * .55, 0), flat=True)
    bit = s.on("_tail_bit")
    f.metal(bit, vm.lathe([(.070, -.030), (.098, -.010), (.098, .020), (.084, .030)], 14), "8C8F96")
    f.metal(bit, f.drill(.270, .088, 3.0, .34, 14, 24), STEEL, tr(0, .028, 0))
    bit.add(vm.torus(.088, .013, 16, 6), HEAT, local=tr(0, .030, 0))


def spanner(s):
    bit = s.on("_bit")
    f.metal(bit, vm.lathe([(.060, -.090), (.110, -.060), (.128, -.020), (.128, .030), (.112, .045)], 16), "8C8F96")
    f.metal(bit, f.drill(.430, .124, 3.5, .34, 18, 34), STEEL, tr(0, .040, 0))
    bit.add(vm.torus(.132, .020, 22, 7), HEAT, local=tr(0, .010, 0))


def build(b):
    s = Skin(b, __file__)
    s.design["hide"] = ["_wheel", "_cap_l", "_cap_r", "_lever", "_chain", "_rag", "_jaw"]

    def paint(p):
        if p["role"].startswith("hull"):
            p["role"], p["color"] = "rgb:FFFFFF+ink", rock(p["i"] * .7, 10.0)
    s.body(drop=["head"] + list(range(10, 22)) + list(range(25, 54)) + list(range(55, 71)) + [54, 270, 271, 272, 273], change=paint)
    head(s)
    scales(s)
    tail(s)
    spanner(s)
