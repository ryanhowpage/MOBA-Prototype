"""Chimney Ghost (Deep Space): Stowaway.

A chimney sweep who never came down. The stovepipe hat (_hat) is a chimney, open
at the top and still lit; under it a ball of smoked glass holds two ember eyes
and a crooked smile. Her capelet and tailcoat (_tail_l, _tail_r) are burnt to rags with the
edges still glowing, a long scarf blows behind (_scarf), a wire brush is slung
across her back (_brush) and a storm lamp swings at her hip (_lantern).
"""

import math

import vm
from skinkit import Skin, turned
from skins import _fire_rock as f
from vm import Vector, lerp, rot, smoothstep, tr
from voyagers import o6kit as k, stowaway

COAT, COAT_HI = "3F3A50", "827A98"
FELT, FELT_HI = "26232F", "575069"
ASH, SOOT, WOOD, BRASS = "A9A2AE", "15131A", "9A6236", "D89A4A"
EMBER, EYE, THREAD = "var:_pad_mat", "var:_eye_mat", "var:_thread_mat"


def cloth(a, c, seed=0.0, freq=12.0):
    return f.mottled(a, c, freq, seed, .55, .4)


def hat_at(co):
    """Bends and dents the straight hat into the one she fell down with."""
    x, y, z = co
    t = max(0, y) / .42
    lean = .075 * t * t
    crush = 1 - .10 * math.exp(-((t - .52) / .16) ** 2)
    x, z = x * crush, z * (crush + .02 * math.sin(y * 20))
    if y < .03:
        r = math.hypot(x, z)
        y += .20 * (x * x - z * z * .55) * smoothstep(.15, .26, r) * 3.2 - .02 * smoothstep(.2, .26, r)
    return Vector((x + lean, y - x * .10 * t, z - .035 * t))


def hat(s):
    pen = s.on("_hat")
    brim = [(.150, .012), (.215, .010), (.262, .016), (.268, .006), (.262, -.004), (.150, -.006)]
    pen.add(vm.deform(turned(brim + [brim[0]], 30), hat_at), cloth(FELT, FELT_HI, 1))
    pipe = [(.158, .0), (.150, .060), (.152, .130), (.160, .210), (.174, .300), (.186, .372), (.196, .378), (.196, .404), (.176, .404), (.166, .340), (.150, .230)]
    pen.add(vm.deform(turned(pipe, 24), hat_at), cloth(FELT, FELT_HI, 4))
    # The fire inside, a lit ring under the rim, and holes burnt through.
    pen.add(vm.deform(vm.lathe([(.158, .285), (.150, .300), (.0, .310)], 16), hat_at), EMBER)
    band = [(.1565, .030), (.1600, .036), (.1590, .094), (.1550, .100)]
    pen.add(vm.deform(vm.lathe(band, 24), hat_at), "C8762E")
    pen.add(vm.deform(vm.torus(.1575, .005, 24, 5), lambda c: hat_at(c + Vector((0, .066, 0)))), EMBER)
    for a, y, w in ((28, .225, .026), (52, .300, .018), (200, .250, .028), (-70, .180, .020), (128, .330, .022)):
        q = math.radians(a)
        r = lerp(.152, .186, (y - .06) / .32) + .001
        for kk, c in ((1.0, EMBER), (.62, SOOT)):
            hole = [(math.cos(i * math.pi / 4) * w * kk * (1 + .28 * math.sin(i * 2.7 + a)), math.sin(i * math.pi / 4) * w * kk * (1 + .25 * math.cos(i * 1.9 + a))) for i in range(8)]
            m = k.place((math.sin(q) * r, y, math.cos(q) * r), (math.sin(q), -.14, math.cos(q)))
            pen.add(vm.deform(vm.moved(vm.slab(hole, .006 if kk == 1 else .010, 0, 1), m), hat_at), c)
    # A patch, sewn on in a hurry.
    q = math.radians(-24)
    m = k.place((math.sin(q) * .168, .235, math.cos(q) * .168), (math.sin(q), -.12, math.cos(q))) @ rot(z=14)
    pen.add(vm.deform(vm.moved(k.block(.088, .080, .012, .004), m), hat_at), "7A5C86", flat=True)
    for i in range(8):
        e, x = divmod(i, 2)
        p = ((-.044, .044)[x], -.026 + .052 * (e % 2)) if e < 2 else (-.022 + .044 * (e % 2), (-.040, .040)[x])
        pen.add(vm.deform(vm.moved(k.bar(*((.024, .006, .018) if e < 2 else (.006, .024, .018))), m @ tr(p[0], p[1], 0)), hat_at), ASH)
    # A brass buckle and a raven-black feather of soot.
    f.metal(pen, vm.deform(vm.moved(k.sweep([(-.026, -.030, 0), (.026, -.030, 0), (.026, .030, 0), (-.026, .030, 0)], (0, 0, 1), k.chamfered(.012, .010, .003), close=True), k.place((math.sin(.5) * .160, .066, math.cos(.5) * .160), (math.sin(.5), 0, math.cos(.5)))), hat_at), BRASS, flat=True)


def head(s):
    pen = s.on("head")
    c = Vector((0, .020, .020))
    pen.add(vm.ellipsoid(.158, .156, .156, 24, 14), "rgb:17141F+metal+ink", local=tr(*c))

    def on_glass(x, y, lift=.0):
        z = math.sqrt(max(0, 1 - (x / .158) ** 2 - ((y - c.y) / .156) ** 2)) * .156 + c.z
        n = Vector((x / .158 ** 2, (y - c.y) / .156 ** 2, (z - c.z) / .156 ** 2)).normalized()
        return Vector((x, y, z)) + n * lift, n
    for q in (-1, 1):
        # Eyes: tall embers, one a little bigger, each with a heavy lid.
        p, n = on_glass(.062 * q, .038)
        m = k.place(p, n) @ rot(z=-10 * q)
        big = 1.12 if q > 0 else .94
        pen.add(vm.ellipsoid(.029 * big, .040 * big, .010, 14, 7), EYE, local=m)
        pen.add(vm.ellipsoid(.010, .015, .013, 8, 5), SOOT, local=m @ tr(-.004 * q, -.006, 0))
        pts = [on_glass(.062 * q + dx * q, .038 + dy, .004)[0] for dx, dy in ((-.036, .026), (-.012, .044), (.018, .046), (.040, .030))]
        pen.add(vm.tube(pts, .007, 5, [.003, .008, .008, .003]), "0C0A10")
    # The smile: a crooked seam with stitches.
    mouth = [(-.080, -.030), (-.052, -.058), (-.018, -.066), (.020, -.070), (.054, -.056), (.088, -.018)]
    pen.add(f.crack([on_glass(x, y, .001)[0] for x, y in mouth], .0095, .4), EYE)
    for i, (x, y) in enumerate(((-.058, -.052), (-.030, -.063), (0, -.068), (.030, -.066), (.060, -.050))):
        a, _ = on_glass(x - .004, y + .015, .005)
        e, _ = on_glass(x + .004, y - .015, .005)
        pen.add(vm.tube([a, e], .0042, 4), EYE)
    # The seal at the neck, iron with brass bolts.
    f.metal(pen, vm.lathe([(.118, -.142), (.136, -.128), (.132, -.098), (.120, -.088)], 20), "4C4856")
    for i in range(8):
        q = i * math.pi / 4 + .3
        f.metal(pen, vm.ellipsoid(.010, .010, .010, 6, 4), BRASS, tr(math.sin(q) * .136, -.114, math.cos(q) * .136), ink=False)


def rags(n, deep, seed):
    """How far each of n points of a torn hem falls short of its full length."""
    return [deep * (.5 + .5 * math.sin(i * 2.4 + seed) * math.cos(i * 1.1 + seed * 2)) + (deep * .5 if i % 3 == 1 else 0) for i in range(n)]


def coat(s):
    # Two long tails behind, split to the waist, where the old tarp hung.
    for q in (-1, 1):
        pen = s.on("_tail_l" if q > 0 else "_tail_r")
        n, m, g = 9, 8, []
        torn = rags(n, .085, q + 3)
        for i in range(n):
            u = i / (n - 1)
            col = []
            for j in range(m):
                t = j / (m - 1)
                ln = (.560 - torn[i] - .10 * abs(u - .45)) * t
                x = lerp(.006, .175, u) + (.020 + .055 * u) * t
                z = .055 * u * u - .030 - .125 * min(1, t * 1.6) ** .8 - .070 * t - .016 * math.cos(u * 9) * t
                col.append((x * q, -ln, z))
            g.append(col)
        out, lining = k.shell(g if q > 0 else g[::-1], .011)
        pen.add(out, cloth(COAT, COAT_HI, q))
        pen.add(lining, "4A2A26")
        pen.add(vm.tube([Vector(c[-1]) + Vector((0, .002, 0)) for c in g], .0065, 5), THREAD)
    # The skirts at her hips, open down the front.
    body = s.on("torso")
    for q in (-1, 1):
        n, g = 8, []
        torn = rags(n, .060, q * 2 + 7)
        for i in range(n):
            a = lerp(24, 118, i / (n - 1)) * q
            r = math.radians(a)
            col = []
            for j in range(6):
                t = j / 5
                w = lerp(.176, .262, t)
                col.append((math.sin(r) * w, .150 - (.290 - torn[i]) * t, math.cos(r) * lerp(.142, .215, t) + .012 * math.sin(i * 2) * t))
            g.append(col)
        out, lining = k.shell(g if q > 0 else g[::-1], .010)
        body.add(out, cloth(COAT, COAT_HI, q + 5))
        body.add(lining, "4A2A26")
        body.add(vm.tube([Vector(c[-1]) for c in g], .0060, 5), THREAD)
        # Lapels, with the lining turned out.
        lap = [(.018, .455), (.078, .500), (.128, .485), (.092, .400), (.030, .300)]
        pts = [stowaway.BODY.on(x * q, y, .034)[0] for x, y in lap]
        body.add(k.shard([tuple(p) for p in pts] + [tuple(p + Vector((0, 0, -.016))) for p in pts], .003), "8A5A3E", flat=True)
    for i, y in enumerate((.400, .325, .250)):
        p, n = stowaway.BODY.on(.0, y, .040)
        body.add(vm.ellipsoid(.021, .021, .010, 10, 5), EMBER, local=k.place(p, n))
        f.metal(body, vm.torus(.021, .006, 10, 5), BRASS, k.place(p, n) @ rot(x=90), ink=False)


def scarf(s):
    body = s.on("torso")
    for y, r, w, sd in ((.640, .142, .040, 0), (.594, .166, .036, 2)):
        loop, secs = [], []
        for i in range(20):
            a = 2 * math.pi * i / 20
            loop.append((math.sin(a) * r, y - .022 * math.cos(a + sd) - .010, math.cos(a) * r * .92 + .006))
            ww = w * (1 + .10 * math.sin(4 * a + sd))
            secs.append([(ww * math.cos(q), ww * .82 * math.sin(q)) for q in [2 * math.pi * m / 7 for m in range(7)]])
        body.add(k.sweep(loop, (0, 1, 0), secs, close=True), stripes_round(sd))
    names = ["_scarf[0]", "_scarf[1]"]
    line = f.spline([(0, 0, 0), (.025, -.060, -.110), (.050, -.170, -.185), (.095, -.290, -.215), (.110, -.420, -.270)], 4)
    pen = f.chain(s, names, "_scarf[0]", line)
    g = []
    n = len(line) - 1
    for i in range(5):
        u = i / 4 * 2 - 1
        g.append([p + Vector((u * lerp(.042, .066, j / n), -.010 * abs(u), .014 * math.sin(j * .9 + u))) for j, p in enumerate(line)])
    out, lining = k.shell(g, .014)
    band = lambda co: f.rgb("D07A34") if math.sin(co[1] * 48) > .45 else f.rgb(ASH)
    pen.add(vm.merge(out, lining), band)
    for i in range(5):
        p = g[i][-1]
        pen.add(vm.tube([p, p + Vector((0, -.035, -.012)), p + Vector((.006, -.066, -.010))], .009, 5, [.008, .011, .004]), ASH)


def stripes_round(seed):
    return lambda co: f.rgb("D07A34") if math.sin(math.atan2(co[0], co[2]) * 5 + seed) > .62 else f.rgb(ASH)


def brush(s):
    """The sweep's brush: a pole and three rings of flat steel wire."""
    pen = s.on("_brush")
    pen.add(vm.cylinder(.019, .017, 1.02, 8, .004), f.mottled("6A4024", WOOD, 22), local=tr(0, -.42, 0))
    for y in (-.40, -.22, .20, .40):
        f.metal(pen, vm.torus(.019, .008, 10, 5), "8A8694", tr(0, y, 0), ink=False)
    f.metal(pen, vm.lathe([(.022, .555), (.045, .575), (.052, .620), (.045, .665), (.018, .690)], 12), BRASS)
    wires = []
    for ring, (y, r, n, up) in enumerate(((.595, .235, 16, -.10), (.625, .262, 18, .05), (.655, .220, 14, .24))):
        for i in range(n):
            a = 2 * math.pi * (i + ring * .33) / n
            d = Vector((math.sin(a), up + .06 * math.sin(i * 2.1), math.cos(a)))
            ln = r * (1 + .09 * math.sin(i * 3.7 + ring))
            wires.append(vm.moved(vm.lathe([(.0075, 0), (.0055, ln * .7), (.0015, ln)], 4), f.aim((d.x * .03, y, d.z * .03), d)))
    f.metal(pen, vm.merge(*wires), f.mottled("6C6678", "C4BED0", 14))
    # Embers still caught in the wire.
    for a, y, r in ((.5, .60, .17), (2.2, .66, .14), (3.6, .62, .20), (5.1, .64, .16)):
        pen.add(vm.ellipsoid(.013, .013, .013, 6, 4), EMBER, local=tr(math.sin(a) * r, y, math.cos(a) * r))


def lantern(s):
    pen = s.on("_lantern")
    f.metal(pen, vm.torus(.028, .006, 12, 5), "6A6476", tr(0, -.026, 0) @ rot(x=90))
    f.metal(pen, vm.lathe([(.012, -.048), (.030, -.060), (.050, -.086), (.046, -.094)], 8), "6A6476", flat=True)
    pen.add(vm.lathe([(.032, -.176), (.040, -.150), (.040, -.115), (.032, -.094)], 8), EMBER)
    f.metal(pen, vm.lathe([(.046, -.202), (.052, -.194), (.050, -.178), (.036, -.172)], 8), "6A6476", flat=True)
    for i in range(4):
        q = i * math.pi / 2 + .4
        f.metal(pen, vm.tube([(math.cos(q) * .045, y, math.sin(q) * .045) for y in (-.182, -.135, -.090)], .005, 4), "6A6476")
    # The coil of rope on the other hip.
    body = s.on("torso")
    for i in range(3):
        body.add(vm.torus(.062 - .004 * i, .013, 14, 5), "B79B74", local=tr(-.215 - .008 * i, .075, .010 + .016 * i) @ rot(z=90) @ rot(x=14 * i - 10))


def build(b):
    s = Skin(b, __file__)
    s.design["hide"] = ["_hood_tip"]

    def paint(p):
        by, node = p["by"], p["node"]
        if "mantle" in by and p["i"] in (110, 121):
            p["color"] = cloth(COAT, "7A7290", 3, 9.0)
        elif "leg" in by and p["role"].startswith("rgb") and p["i"] % 15 in (6, 7, 8, 9, 10):
            p["color"] = cloth("3A3644", "837C90", p["i"], 20)
        elif p["i"] in (47, 48, 49):
            return False
    s.body(drop=["head", "tag", "tarp", 36, 37, 38, 39, 40, 113, 114, 115, 116, 117, 118, 119, 120, 121] + list(range(41, 55)) + list(range(60, 66)) + list(range(122, 146)), change=paint)
    head(s)
    hat(s)
    coat(s)
    scarf(s)
    brush(s)
    lantern(s)
    s.light("torso", (0, .330, -.175), .150, (0, 0, 0), .038)
