"""Dragon Gate (Flagship): Bulkhead as the gate of a mountain temple.

Form 1: red lacquer doors, shut and barred, under a tiled roof; two bronze
knockers asleep on them. Form 2: the knockers wake as dragon heads and light
shows through the crack between the leaves. Form 3: the leaves stand open on a
gold sky, golden dragons lie coiled round the posts, and clouds and the sun
stand behind a gilded roof.

The pilot's window stays where it was, over the doors.
"""

import math

import numpy as np
import vm
from skinkit import Skin, Swap
from skins import _fire_rock as f
from skins import _myths as my
from vm import Vector, lerp, rot, smoothstep, tr
from voyagers import o6kit as k

LIT = "var:_slat_mat"
RED, RED_HI, RED_LOW = "B23A28", "D65238", "7A2018"
WOOD, WOOD_HI = "3B2420", "5E3A2E"
BRONZE, BRONZE_HI = "9A6A34", "E0A858"
GOLD, PALE = "E9B040", "FFE08A"
IVORY = "F3E7CC"


def lacquer(co):
    t = f.noise(co, 5, 3)
    return f.blend(f.rgb(RED), f.rgb(RED_HI), .75 * smoothstep(.35, .9, t))


def timber(co):
    t = f.noise((co[0] * 4, co[1] * .8, co[2] * 4), 9, 1)
    return f.blend(f.rgb(WOOD), f.rgb(WOOD_HI), smoothstep(.3, .8, t))


def metal(form):
    """Paint for the metalwork: dull bronze, polished bronze, gold."""
    low, high = {1: ("7E5630", "C08C4C"), 2: ("9A6A34", "ECB765"), 3: ("D9982E", "FFE08A")}[form]
    a, c = f.rgb(low), f.rgb(high)
    return lambda co: f.blend(a, c, smoothstep(.25, .85, f.noise(co, 12, 4)))


# ------------------------------------------------------------------ the frame

def body(b, s, form):
    gilt = metal(form)

    def change(p):
        if my.lit(p["role"]) or p["i"] in range(105, 128):
            return True                         # lights, and the pilot at the levers
        r = p["role"]
        if r == "hull+ink":
            return my.repaint(p, lacquer)
        if r.startswith("paint2") or "A3A6A6" in r:
            return my.repaint(p, gilt)
        if r.startswith("accent"):
            return my.repaint(p, lambda co: f.rgb(IVORY))
        return my.repaint(p, timber)

    drop = list(range(14, 30)) + list(range(32, 49)) + list(range(53, 73)) + list(range(74, 92)) + list(range(93, 105))
    drop += list(range(130, 189)) + [190, 191, 192, 193, 194, 195, 196, 197] + list(range(198, 219)) + list(range(220, 234)) + ["hanging", "stripes", *range(244, 250), *range(257, 260), 261, 263, 265, *range(271, 277), *range(287, 290),
             *range(300, 306), *range(313, 316), 317, 319, 321, *range(327, 333), *range(343, 346)]
    s.body(drop=drop, change=change)


def posts(b, s, form):
    pen, gilt = s.on("_frame"), metal(form)
    n = 11 if form == 3 else 14
    for q in (-1, 1):
        at = tr(.398 * q, .075, .215)
        pen.add(vm.lathe([(.060, 0), (.064, .02), (.064, 1.28), (.060, 1.32)], n), lacquer, at)
        for y, h in ((.0, .085), (1.215, .085)):
            pen.add(vm.lathe([(.066, y), (.078, y + .012), (.078, y + h - .012), (.066, y + h)], n), gilt, at)
        # Back posts.
        pen.add(vm.lathe([(.052, 0), (.052, 1.30)], 7 if form == 3 else 9), lacquer, tr(.400 * q, .075, -.200))
        for y in (.0, 1.21):
            pen.add(vm.lathe([(.056, y), (.066, y + .012), (.066, y + .070), (.056, y + .082)], 7 if form == 3 else 9), gilt, tr(.400 * q, .075, -.200))
    # Window: a timber surround with cut corners, and a lattice while the gate is shut.
    x, y0, y1, c = .285, 1.010, 1.362, .04
    loop = [(x, y0 + c), (x, y1 - c), (x - c, y1), (-x + c, y1), (-x, y1 - c), (-x, y0 + c), (-x + c, y0), (x - c, y0)]
    pen.add(k.sweep([(px, py, .218) for px, py in loop], (0, 0, 1), k.chamfered(.054, .040, .010), close=True), gilt, flat=True)
    if form < 3:
        for px in (-.150, .150):
            pen.add(k.bar(.016, .330, .016), lacquer, tr(px, 1.186, .214), flat=True)
        for q in (-1, 1):
            for py in (1.090, 1.282):
                pen.add(k.bar(.120, .014, .014), lacquer, tr(.208 * q, py, .214), flat=True)
    # Lintel with a carved cloud board.
    pen.add(k.block(.760, .110, .070, .010), timber, tr(0, 1.418, .215), flat=True)
    for i, (px, r) in enumerate(((0, .040), (.090, .030), (-.090, .030), (.165, .024), (-.165, .024), (.235, .020), (-.235, .020))):
        pen.add(my.scroll(r, 1.1, .5, 12, start=math.pi * .5, hand=1 if px >= 0 else -1), gilt, tr(px, 1.418, .256))
    # The sill.
    pen.add(k.block(.800, .100, .090, .012), timber, tr(0, .110, .205), flat=True)
    for i in range(7):
        pen.add(vm.ellipsoid(.018, .018, .012, 8, 4), gilt, tr(-.300 + .1 * i, .112, .252))


def back(b, s, form):
    """The back wall: a big round boss of cloud scrolls between rows of studs."""
    pen, gilt = s.on("_frame"), metal(form)
    turn = tr(0, .710, -.200) @ rot(y=180)
    pen.add(k.plate(k.chamfered(.640, 1.180, .05), .034, .008), lacquer, turn, flat=True)
    ring = [(px, py, 0) for px, py in ((.290, -.510), (.290, .510), (.250, .555), (-.250, .555), (-.290, .510), (-.290, -.510), (-.250, -.555), (.250, -.555))]
    pen.add(k.sweep(ring, (0, 0, 1), k.chamfered(.030, .022, .006), close=True), gilt, turn @ tr(0, 0, .022), flat=True)
    m = turn @ tr(0, .120, .020)
    pen.add(vm.lathe([(.205, 0), (.215, .014), (.205, .030), (.185, .030), (.178, .014), (0, .018)], 26), gilt, m @ rot(x=90))
    for i in range(5):
        pen.add(my.scroll(.062, 1.2, .5, 11, start=.6), LIT if form == 3 else gilt, m @ rot(z=72 * i) @ tr(0, .108, .028))
    pen.add(vm.ellipsoid(.042, .042, .026, 12, 6), LIT if form > 1 else gilt, m @ tr(0, 0, .028))
    for q in (-1, 1):
        for i in range(4):
            pen.add(vm.ellipsoid(.022, .022, .018, 8, 4), gilt, turn @ tr(.215 * q, -.460 + .090 * i, .022))
    # Side walls: three gold studs and a plaque each, so the profile is not bare.
    for q in (-1, 1):
        w = tr(.424 * q, 0, 0) @ rot(y=90 * q)
        for y in (.32, 1.24):
            pen.add(k.plate(k.chamfered(.250, .200, .03), .022, .005), timber, w @ tr(0, y, .004), flat=True)
            pen.add(my.scroll(.055, 1.2, .45, 12, hand=q), gilt, w @ tr(0, y, .020))


# ------------------------------------------------------------------ the roof

def eave(u, v, side, w0, w1, y1, h, deep, lift):
    """A point of a swept roof: u -1..1 along the ridge, v 0 (ridge) to 1 (eave)."""
    w = lerp(w0, w1, v ** .8)
    y = y1 - h * (1 - (1 - v) ** 1.8) + lift * abs(u) ** 3 * v ** 2
    return (u * w, y, side * deep * v * (1 + .10 * abs(u) ** 3))


def one_roof(pen, form, w0, w1, y1, h, deep, lift, tiles, gilt, ridge_team=True):
    tile = {1: ("2E3C46", "5A7280"), 2: ("24505A", "4C98A0"), 3: ("D08A24", "FFD36A")}[form]
    a, c = f.rgb(tile[0]), f.rgb(tile[1])
    glaze = lambda co: f.blend(a, c, .25 + .75 * smoothstep(y1 - h, y1, co[1]))
    under = lambda co: f.rgb(RED_LOW)
    for side in (1, -1):
        g = [[eave(lerp(-1, 1, i / 10), j / 5, side, w0, w1, y1, h, deep, lift) for j in range(6)] for i in range(11)]
        out, lining = k.shell(g, .030)
        pen.add(out, under)
        pen.add(lining, glaze)
        # Rolls of round tile, each closed by a gilt disc at the eave.
        for i in range(tiles):
            u = lerp(-.95, .95, i / (tiles - 1))
            pts = [Vector(eave(u, v, side, w0, w1, y1, h, deep, lift)) + Vector((0, .026, 0)) for v in (0, .25, .55, 1.0)]
            pen.add(vm.tube(pts, .021, 5), glaze)
            pen.add(vm.ellipsoid(.026, .026, .012, 7, 3), gilt, tr(*pts[-1]) @ tr(0, -.004, .006 * side))
        # The gilt board along the eave, turned up at the corners.
        line = [Vector(eave(lerp(-1.03, 1.03, i / 12), 1.0, side, w0, w1, y1, h, deep, lift)) + Vector((0, -.030, .004 * side)) for i in range(13)]
        pen.add(vm.tube(line, .017, 5), gilt)
    # The ridge, with a curl at each end, and his team's light along the top.
    pen.add(k.block(w0 * 2 + .05, .060, .062, .012), gilt, tr(0, y1 + .020, 0), flat=True)
    if ridge_team:
        pen.add(k.block(w0 * 2 - .06, .024, .040, .006), "team", tr(0, y1 + .058, 0), flat=True)
    for q in (-1, 1):
        pts = [(w0 * q, y1 + .02, 0), ((w0 + .050) * q, y1 + .050, 0), ((w0 + .072) * q, y1 + .110, 0), ((w0 + .040) * q, y1 + .150, 0), ((w0 + .008) * q, y1 + .130, 0)]
        pen.add(vm.tube(f.spline(pts, 3), .03, 7, [lerp(.036, .012, i / 12) for i in range(13)]), gilt)


def roof(b, s, form):
    pen, gilt = s.on("_frame"), metal(form)
    one_roof(pen, form, .34, .66, 1.780, .240, .400, .115, 11, gilt)
    # Brackets under the eaves.
    for side in (1, -1):
        for x in (-.36, -.12, .12, .36):
            pen.add(k.block(.060, .046, .150, .008), gilt, tr(x, 1.492, .225 * side), flat=True)
            pen.add(k.block(.044, .040, .190, .008), lacquer, tr(x, 1.526, .245 * side), flat=True)
    # Beams under the roof carry his team's light front and back.
    for side in (1, -1):
        pen.add(k.block(.600, .026, .020, .005), "team", tr(0, 1.487, .238 * side + .0), flat=True) if side > 0 else None
    # What the mast lifts: a pearl on a lotus, over the ridge.
    top = s.on("_sensor")
    for i in range(8):
        top.add(my.leaf(.090, .034, .45), gilt, tr(0, .322, 0) @ rot(y=45 * i) @ tr(0, 0, .018) @ rot(x=52))
    top.add(vm.lathe([(.030, .22), (.052, .300), (.044, .330), (.030, .345)], 10), gilt)
    r = {1: .050, 2: .058, 3: .066}[form]
    top.add(vm.ellipsoid(r, r, r, 14, 9), IVORY if form == 1 else LIT, tr(0, .360 + r * .8, 0))
    for q, name in ((1, "l"), (-1, "r")):
        lantern(s, name, form, gilt)


def lantern(s, name, form, gilt):
    pen = s.on("_lantern_" + name)
    pen.add(vm.tube([(0, .020, 0), (0, -.045, 0)], .007, 5), gilt)
    pen.add(vm.lathe([(.020, -.034), (.048, -.050), (.048, -.064), (.030, -.068)], 10), gilt)
    pen.add(vm.lathe([(.046, -.064), (.070, -.092), (.074, -.112)], 12, cap0=0, cap1=0), lacquer)
    pen.add(vm.lathe([(.074, -.110), (.076, -.130), (.074, -.150)], 12, cap0=0, cap1=0), "team")
    pen.add(vm.lathe([(.074, -.148), (.068, -.172), (.044, -.198)], 12, cap0=0, cap1=0), lacquer)
    pen.add(vm.lathe([(.046, -.194), (.046, -.210), (.018, -.220)], 10), gilt)
    t = s.on("_tassel_" + name)
    t.add(vm.ellipsoid(.017, .017, .017, 7, 4), gilt, tr(0, -.012, 0))
    t.add(vm.lathe([(.012, -.020), (.022, -.050), (.027, -.135), (.022, -.140)], 8), "C8402C" if form < 3 else PALE)


# ------------------------------------------------------------------ doors and dragons

def doors(b, s, form):
    gilt = metal(form)
    back_ = s.on("_slats")
    y0, y1 = -.110, .665
    mid, high = (y0 + y1) / 2, y1 - y0
    if form < 3:
        # Light behind the leaves: only the cracks show it.
        back_.add(k.bar(.700, high - .02, .010), LIT, tr(0, mid, .000), flat=True)
    else:
        sky(back_, y0, y1)
    for q, name in ((1, "l"), (-1, "r")):
        leaf = s.on("_leaf_" + name)
        w = .345 if form > 1 else .347
        cx = -q * w / 2
        leaf.add(k.block(w, high, .044, .008), lacquer, tr(cx, mid, .006), flat=True)
        # Timber edge, gilt corners, and rows of studs.
        for x, y, ww, hh in ((cx, y1 - .025, w, .050), (cx, y0 + .025, w, .050)):
            leaf.add(k.block(ww, hh, .056, .008), gilt, tr(x, y, .006), flat=True)
        for x in (-q * .022, -q * (w - .022)):
            leaf.add(k.block(.034, high - .10, .052, .007), timber, tr(x, mid, .006), flat=True)
        for i in range(3):
            for j in range(6):
                y = lerp(y0 + .10, y1 - .10, j / 5)
                if abs(y - .33) < .13 and i == 1:
                    continue
                leaf.add(vm.ellipsoid(.019, .019, .019, 6, 3), gilt, tr(-q * (.075 + i * .100), y, .030))
        # The leaf's own back, seen when it stands open.
        leaf.add(k.plate(k.chamfered(w - .10, high - .16, .03), .012, .003), timber, tr(cx, mid, -.018), flat=True)
        for y in (.05, .52):
            leaf.add(k.block(w - .06, .040, .018, .004), gilt, tr(cx, y, -.024), flat=True)
        dragon(s, name, form, gilt)
        if form == 3:
            pen = s.on("_frame")
            coil(pen, q, gilt)
    if form == 1:
        bar = s.on("_bar")
        bar.add(k.block(.660, .066, .050, .010), timber, flat=True)
        for x in (-.310, .310):
            bar.add(k.block(.040, .078, .062, .008), gilt, tr(x, 0, 0), flat=True)
        for q, name in ((1, "l"), (-1, "r")):
            leaf = s.on("_leaf_" + name)
            for x in (.10, .24):
                leaf.add(k.block(.032, .110, .034, .006), gilt, tr(-q * x, .100, .040), flat=True)


def sky(pen, y0, y1):
    """The gold sky inside: a glowing panel, a sun and banks of cloud."""
    mid, high = (y0 + y1) / 2, y1 - y0
    pen.add(k.bar(.720, high, .012), LIT, tr(0, mid, -.080), flat=True)
    for x in (-.350, .350):
        pen.add(k.block(.020, high, .090, .004), "D9982E", tr(x, mid, -.040), flat=True)
    pen.add(vm.moved(vm.torus(.128, .012, 28, 5), rot(x=90)), "glow:FFFBEA", tr(0, .400, -.060))
    pen.add(vm.moved(vm.lathe([(.104, 0), (.104, .008), (0, .014)], 24), rot(x=90)), "glow:FFFFFF", tr(0, .400, -.070))
    rows = ((-.200, .085, .100, 1), (.130, .060, .115, -1), (-.010, .020, .090, 1), (-.265, -.010, .080, -1), (.255, .000, .092, 1), (.235, .205, .070, 1), (-.240, .235, .062, -1))
    for i, (x, y, r, hand) in enumerate(rows):
        z = -.052 + .010 * (i % 3)
        pen.add(my.scroll(r, 1.15, .60, 12, start=0 if hand > 0 else math.pi, hand=hand, sides=5), "glow:FFF6DC" if i % 2 else "glow:E08A20", tr(x, y, z) @ vm.scl(1, 1, .6))
    for x, y, w in ((-.02, -.060, .60), (.10, .125, .34), (-.16, .165, .26)):
        pen.add(vm.tube([(x - w / 2, y, -.045), (x, y - .006, -.040), (x + w / 2, y, -.045)], .02, 6, [.008, .022, .008]), "glow:FFF6DC")


def dragon_field(p):
    """The upper head of a temple dragon, looking along +Z."""
    q = k.mirror(p)
    d = k.ell(p, (0, .030, .040), (.076, .066, .078))
    d = k.su(d, k.cap(p, (0, .012, .070), (0, .000, .200), .054, .040), .03)
    d = k.su(d, k.ell(q, (.028, .022, .214), (.026, .024, .028)), .014)     # nostrils flare
    d = k.su(d, k.cap(q, (.030, .076, .110), (.080, .084, .020), .018, .026), .018)  # brows
    d = k.su(d, k.ell(q, (.062, .000, .050), (.034, .040, .046)), .02)
    d = k.ss(d, k.ell(q, (.034, .022, .240), (.010, .009, .014)), .006)
    d = k.ss(d, k.ell(q, (.060, .046, .098), (.020, .013, .026)), .008)
    return k.ss(d, k.ell(p, (0, -.050, .150), (.040, .030, .110)), .012)


EYE = (0, .020, .080)


def dragon(s, name, form, gilt):
    pen, jaw = s.on("_dragon_" + name), s.on("_jaw_" + name)
    if form == 1:
        # Asleep: a round boss with a flat face, eyes shut, a ring in its mouth.
        pen.add(vm.lathe([(.115, 0), (.120, .012), (.108, .026), (.088, .028), (.080, .018), (0, .030)], 20), gilt, rot(x=90))
        pen.add(vm.moved(k.sculpt(dragon_field, EYE, k.dense_front(12, 5), [-60, -34, -14, 4, 22, 42, 66], .30), vm.scl(.98, .98, .40)), gilt, tr(0, .010, .020))
        for q in (-1, 1):
            pen.add(vm.tube([(.030 * q, .046, .074), (.050 * q, .036, .066), (.070 * q, .044, .050)], .006, 5), "3A2414n")
            pen.add(f.horn([(.040 * q, .080, .030), (.075 * q, .118, .030), (.060 * q, .150, .026)], .015, .004, 6, per=2), gilt)
        jaw.add(vm.moved(vm.torus(.066, .0115, 20, 6), rot(x=90)), gilt, tr(0, -.040, .040))
        return
    g = 1.36 if form == 2 else 1.46
    big = vm.scl(g, g, g)
    pen.add(vm.lathe([(.125, 0), (.130, .012), (.112, .024), (0, .020)], 18), gilt, rot(x=90))
    pen.add(vm.moved(k.sculpt(dragon_field, EYE, k.dense_front(14, 6), [-74, -44, -24, -10, 2, 14, 27, 43, 62, 80], .30), big), gilt, tr(0, 0, .010))
    eye = "glow:FFC24A" if form == 2 else "glow:FFF2C0"
    for q in (-1, 1):
        p = f.surface(dragon_field, EYE, .056 * q, .046, .3)
        pen.add(vm.ellipsoid(.017, .012, .013, 9, 5), eye, big @ tr(p.x, p.y, p.z + .014) @ rot(y=35 * q, z=10 * q))
        pen.add(vm.ellipsoid(.0035, .010, .006, 5, 3), "2A1408n", big @ tr(p.x + .006 * q, p.y, p.z + .024))
        # Swept antlers, ears, a mane of flat curls, and long whiskers.
        pen.add(f.horn([(.036 * q, .085, .040), (.062 * q, .140, .010), (.068 * q, .200, -.010), (.050 * q, .250, .000)], .017, .004, 6, per=2), PALE if form == 3 else IVORY, big)
        pen.add(f.horn([(.060 * q, .150, .008), (.092 * q, .180, .010), (.108 * q, .215, .020)], .010, .003, 5, per=2), PALE if form == 3 else IVORY, big)
        for i, (x, y, z, turn) in enumerate(((.082, .060, -.010, 60), (.098, .020, -.010, 88), (.094, -.024, -.010, 118), (.070, -.060, -.006, 146))):
            pen.add(my.leaf(.090 + .012 * (i % 2), .024, -.35), "F2C04C" if form == 3 else "2F8E92", big @ tr(x * q, y, z) @ rot(z=-turn * q) @ rot(x=14))
        pen.add(vm.tube(f.spline([(.040 * q, .006, .205), (.085 * q, -.006, .225), (.120 * q, .030, .200), (.135 * q, .080, .190), (.120 * q, .110, .205)], 3), .006, 5, [lerp(.0075, .003, i / 12) for i in range(13)]), PALE, big)
        for i in range(3):                      # upper teeth
            pen.add(vm.lathe([(.0065, 0), (0, -.022 if i == 0 else -.014)], 5), "FFF9E8n", big @ tr((.032 + .004 * i) * q, -.020, .195 - .036 * i))
    # The jaw, with its tongue and a curl of beard.
    low = lambda p: k.su(k.cap(p, (0, -.030, .020), (0, -.034, .160), .046, .030), k.ell(p, (0, -.030, .165), (.032, .016, .026)), .014)
    shift = tr(0, .035, -.020)
    jaw.add(vm.moved(k.sculpt(lambda p: np.maximum(low(p), p[:, 1] + .026), (0, -.045, .090), k.dense_front(10, 6), [-70, -40, -18, 0, 20, 50, 78], .25), big), gilt, shift)
    jaw.add(vm.moved(vm.ellipsoid(.018, .006, .062, 8, 4), big), "E0603A" if form == 2 else "glow:FF9A3A", shift @ tr(0, -.022 * g, .110 * g))
    for q in (-1, 1):
        for i in range(2):
            jaw.add(vm.lathe([(.006, 0), (0, .016)], 5), "FFF9E8n", shift @ big @ tr(.026 * q, -.028, .165 - .05 * i))
    jaw.add(my.leaf(.080, .020, .3), "F2C04C" if form == 3 else "2F8E92", shift @ big @ tr(0, -.062, .130) @ rot(x=160))


def coil(pen, q, gilt):
    """A golden dragon's body wound up the front post."""
    pts, rad, n = [], [], 44
    for i in range(n + 1):
        t = i / n
        a = math.radians(-60 + 2.6 * 360 * t) * q
        r = .092
        pts.append((.398 * q + math.sin(a) * r, .17 + 1.10 * t, .215 + math.cos(a) * r))
        rad.append(.036 * math.sin(math.pi * min(.93, .10 + .86 * t)) ** .7)
    pen.add(vm.tube(pts, .03, 6, rad), lambda co: f.blend(f.rgb("C98424"), f.rgb("FFE08A"), .5 + .5 * math.sin(co[1] * 90)))
    for i in range(3, n - 3, 4):                # a row of low spines
        p = Vector(pts[i])
        out = (p - Vector((.398 * q, p.y, .215))).normalized()
        pen.add(k.shard([tuple(p + out * .026 + Vector((0, .024, 0))), tuple(p + out * .026 - Vector((0, .024, 0))), tuple(p + out * .068 + Vector((0, .014, 0))),
                         tuple(p + out * .024 + out.cross(Vector((0, 1, 0))) * .010), tuple(p + out * .024 - out.cross(Vector((0, 1, 0))) * .010)], 0), "glow:FFC24A", flat=True)


def clouds(s):
    """Behind the roof: the sun's disc and banks of gold cloud, thin and clear."""
    pen = s.on("_clouds")
    pen.add(vm.moved(vm.torus(.480, .014, 28, 4), rot(x=90)), "glow:FFD25A", tr(0, .240, -.020))
    pen.add(vm.moved(vm.torus(.400, .006, 28, 3), rot(x=90)), "glow:FFE9A8", tr(0, .240, -.020))
    for i in range(24):
        a = 15 * i
        pen.add(k.shard([(-.012, .505, 0), (.012, .505, 0), (0, .560 + .045 * (i % 2), 0), (0, .505, .008), (0, .505, -.008)], 0), "glow:FFC24A", tr(0, .240, -.020) @ rot(z=a), flat=True)
    for q in (-1, 1):
        for x, y, r, st in ((.590, .020, .135, 0), (.730, -.110, .090, .5), (.610, -.240, .110, 0), (.720, -.360, .070, .3)):
            pen.add(my.scroll(r, 1.15, .62, 12, start=st if q > 0 else math.pi - st, hand=q, sides=5), "glow:FFC24A", tr(x * q, y, 0) @ vm.scl(1, 1, .5))


def build(b, form):
    s = Skin(b, __file__, form)
    s.swap = Swap({})                       # every part is painted here
    body(b, s, form)
    posts(b, s, form)
    back(b, s, form)
    roof(b, s, form)
    doors(b, s, form)
    if form == 3:
        clouds(s)
