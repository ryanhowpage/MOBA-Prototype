"""Last Aria (Flagship): Cadence, on the night nobody left early.

Form 1, Opening Night: an ivory opera gown with a gold hem and a train, long
gloves, a red velvet stole, roses at the hip and by the tiara, a gold lyre.
Form 2, Black Swan: the gown is feathers now, black with a sheen of violet, two
folded wings stand behind her shoulders, and a white porcelain mask, cracked
from brow to cheek, covers half the visor.
Form 3, Pure Light: a suit of pale gold light in a skirt of sharp rays, a fan
of organ pipes open behind her back, and staves of music for sleeves.

The sealed helmet stays under all three.
"""

import math

import vm
from skinkit import Skin, Swap
from skins import _court as court
from skins import _loud as loud
from skins import _night_wings as nw
from skins import _silk as silk
from skins._loud import blend, fade, put, ramp, rgb
from vm import Matrix, Vector, lerp, rot, smoothstep, tr
from voyagers import cadence, o6kit as k

IVORY, CREAM, PEARL = "FFF8EA", "EFE0C6", "FFFDF6"
GOLD, PALE = "D9A132", "FFE7A6"
VELVET, WINE = "B3122E", "5E0A1C"
JET, RAVEN, SHEEN, SILVER = "14111C", "211C2E", "4A3A78", "C9D0E0"
SKIRT = [(.115, .160, .120), (.03, .178, .136), (-.10, .205, .172), (-.32, .245, .222), (-.60, .295, .280), (-.945, .350, .345)]


def build(b, form=1):
    s = Skin(b, __file__, form)
    s.swap = Swap({})
    (opening, swan, light)[form - 1](b, s)
    court.slim(b, (.80, .60, .55)[form - 1], 40, ("team", "metal"))


# ------------------------------------------------------------------ Opening Night

BRAID = [255, 256, 257, 258, 259, 260, 261, 262, 263, 264, 265]
FINS = list(range(68, 100))
KEYS = list(range(135, 140)) + list(range(153, 158))
CUPS = [123, 125, 126, 127, 141, 143, 144, 145]


def opening(b, s):
    satin = lambda w: blend(rgb(IVORY), rgb(CREAM), .5 + .5 * math.sin(w.x * 30 + w.y * 9))
    s.body(drop=["crescent", "cords"] + BRAID + FINS + KEYS + CUPS + [66, 67, 124, 142] + list(range(40, 42)) + [53, 54], change=loud.Paints(
        {"1F5160": satin, "E8EEF1": PEARL, "86B4C6": "F3D9A0", "15252D": "3A2A22", "D2A657": GOLD, "0C2029": "2A0F18"}))
    gown(b, s, SKIRT, IVORY, "E9D5B4", GOLD)
    train(s, [VELVET, WINE], GOLD, 1.02)
    for q, name in ((1, "arm_l"), (-1, "arm_r")):
        puff(s, name, q)
    tiara(s)
    veil(s)
    stole(s)
    # Roses: three on the left hip, two by the tiara, one where the stole meets.
    hip = s.on("hips")
    for deg, y, r in ((38, -.015, .046), (56, -.060, .038), (24, -.075, .032)):
        a = math.radians(deg)
        n = Vector((math.sin(a), .12, math.cos(a)))
        loud.rose(hip, k.place((n.x * .205, y, n.z * .165), n), r)
    head = s.on("head")
    for yaw, pitch, r in ((58, 44, .040), (82, 30, .031)):
        p, n = cadence.on(yaw, pitch, .010)
        loud.rose(head, k.place(p, n), r)
    lyre(s, GOLD, PALE)


def gown(b, s, rings, high, low, hem, folds=16, deep=.07, rows=9, lift_hem=True):
    rule = loud.legs_rule(b, b.bone("hips"))
    pen = s.on("hips", rule)
    pl = silk.Pleats(rings, folds, deep, 0, .25)
    out, lining = pl.cloth(rows=rows, cols=folds * 4)

    def silkfold(co):
        t = smoothstep(rings[0][0], rings[-1][0], co.y)
        i = min(range(len(rings) - 1), key=lambda i: abs((rings[i][0] + rings[i + 1][0]) / 2 - co.y))
        rx = lerp(rings[i][1], rings[i + 1][1], .5)
        r = math.hypot(co.x, co.z) / max(rx, .01)
        c = blend(rgb(low), rgb(high), smoothstep(.93, 1.05, r) if t > .12 else .8)
        return blend(c, rgb(hem), smoothstep(.930, .945, t) * .9)
    put(pen, out, silkfold)
    put(pen, lining, blend(rgb(low), (0, 0, 0), .35), kind="")
    if lift_hem:
        # Gold embroidery: a cord, and a scroll that runs round over the hem.
        put(pen, pl.cord(.90, .0075, .004), PALE, kind="+metal")
        for i in range(folds):
            a = 360 / folds * i
            p = pl.at(a, .82, .008)
            n = Vector((p.x, 0, p.z)).normalized()
            m = k.place(p, n)
            put(pen, silk.badge([(0, -.040), (.020, 0), (0, .058), (-.020, 0)], .006), hem, m, "+metal", True)
            for q in (-1, 1):
                put(pen, silk.badge(silk.moon(.022, .5, 4), .005), hem, m @ tr(.038 * q, -.012, 0) @ vm.scl(q, 1, 1), "+metal", True)
    return pl


def train(s, stops, edge, length, light=True, name="_train"):
    """The long back of the gown: it hangs from the waist and trails."""
    pen = s.on(name, trail(s.b))

    def at(u, t):
        w = lerp(.115, .30, t ** .8)
        return Vector((u * w, .075 - t * length * (1 - .06 * u * u), -.030 - .215 * t ** .85 - .06 * t * t + .085 * u * u - .020 * math.cos(u * 14) * (.25 + t)))
    n, m = 24, 9
    out, lining = k.shell([[at(i / n * 2 - 1, j / m) for j in range(m + 1)] for i in range(n + 1)], .012)
    put(pen, out, fade(stops, .05, -length))
    put(pen, lining, stops[-1], kind="")
    line = [at(-1, j / m) for j in range(m + 1)] + [at(i / n * 2 - 1, 1) for i in range(1, n)] + [at(1, j / m) for j in range(m, -1, -1)]
    put(pen, vm.tube(line, .010, 5), edge, kind="+metal")
    if light:
        q = [at(i / 20 * 1.8 - .9, .66) + Vector((0, 0, -.010)) for i in range(21)]
        pen.add(vm.ribbon(q, [Vector((0, .1, -1))] * 21, .038, .012), "team")
    return at


def trail(b):
    return loud.chain(b, ["_train", "_train_mid", "_train_tip"], (-.34, -.68))


def puff(s, name, q, hi=IVORY, lo="E4CBA4", trim=GOLD, r=.092):
    """A gathered sleeve that sits off the shoulder, with a team band."""
    pen = s.on(name)
    bm = vm.ellipsoid(r, r * .82, r * 1.06, 22, 9)
    vm.deform(bm, lambda v: v * (1 + .085 * math.cos(11 * math.atan2(v.z, v.x)) * (1 - (v.y / r) ** 2)))
    m = tr(.014 * q, -.015, 0) @ rot(z=-14 * q)
    put(pen, bm, lambda co: blend(rgb(lo), rgb(hi), smoothstep(r * .90, r * 1.10, math.hypot(co.x, co.z) + abs(co.y) * .45)), m)
    pen.add(vm.moved(vm.torus(.071, .010, 18, 5), m @ tr(0, -.066, 0)), "team")
    put(pen, vm.torus(.066, .008, 18, 4), trim, m @ tr(0, -.081, 0), "+metal")


def tiara(s):
    """Five peaks of gold and pearl, with the crescent small at the front."""
    pen = s.on("head")
    base = []
    for i in range(17):
        a = math.radians(lerp(-88, 88, i / 16))
        base.append(Vector((math.sin(a) * .148, .112 + .030 * math.cos(a), .028 + math.cos(a) * .088)))
    put(pen, k.sweep(base, (0, 1, 0), k.chamfered(.026, .014, .004)), GOLD, kind="+metal", flat=True)
    for i, h in ((2, .060), (5, .095), (8, .150), (11, .095), (14, .060)):
        p = base[i]
        n = Vector((p.x, 0, p.z - .028)).normalized()
        m = k.place(p, n) @ rot(x=-8)
        put(pen, k.shard([(-.026, 0, 0), (.026, 0, 0), (0, h, 0), (0, h * .28, .013), (0, h * .28, -.010)], .002), GOLD, m, "+metal+ink", True)
        put(pen, vm.ellipsoid(.014, .014, .014, 8, 5), PEARL, m @ tr(0, h + .010, 0), "+bright")
        pen.add(vm.moved(k.shard([(0, .020, 0), (0, -.020, 0), (.012, 0, 0), (-.012, 0, 0), (0, 0, .009)], 0), m @ tr(0, h * .34, .012)), "var:_crown_mat", flat=True)
        for j in (-1, 1):
            q = (base[i] + base[i + j]) / 2
            put(pen, vm.ellipsoid(.009, .009, .009, 6, 4), PEARL, tr(q.x, q.y + .020, q.z), "+bright")


def veil(s):
    """Hair of twisted satin at the nape, and a veil that falls from it."""
    pen = s.on("_braid")
    for i, (x, y, r) in enumerate(((0, .062, .060), (-.044, .030, .046), (.044, .030, .046), (0, .005, .048))):
        pts = []
        for j in range(13):
            a = j / 12 * 2 * math.pi * 1.6 + i
            rr = r * (1 - .55 * j / 12)
            pts.append((x + rr * math.sin(a), y + rr * math.cos(a), -.022 - .026 * j / 12))
        put(pen, vm.tube(pts, .018, 6, [.010 + .012 * math.sin(math.pi * j / 12) for j in range(13)]), fade([VELVET, "E04058"], y - r, y + r))

    def at(u, t):
        return Vector((u * lerp(.075, .170, t ** .7), .040 - .56 * t * (1 - .10 * u * u), -.050 - .030 * t - .014 * math.cos(u * 13) * (.3 + t) + .045 * u * u))
    out, lining = k.shell([[at(i / 16 * 2 - 1, j / 5) for j in range(6)] for i in range(17)], .008)
    put(pen, out, fade([PEARL, IVORY, "F3DFC0"], .04, -.52))
    put(pen, lining, CREAM, kind="")
    put(pen, vm.tube([at(i / 24 * 2 - 1, 1) for i in range(25)], .008, 4), GOLD, kind="+metal")


def stole(s):
    """Red velvet round the shoulders; its ends hang behind the arms."""
    pen = s.on("torso")
    pts, rr = [], []
    for i in range(23):
        a = math.radians(lerp(-158, 158, i / 22))
        f = .5 + .5 * math.cos(a)
        pts.append((math.sin(a) * lerp(.215, .168, f), lerp(.655, .520, f ** 1.4), math.cos(a) * lerp(.120, .152, f) - .004))
        rr.append(.030 + .010 * math.cos(a * 9))
    put(pen, vm.tube(pts, .034, 8, rr), lambda co: ramp([WINE, VELVET, "D8304A"], smoothstep(-.03, .035, co.y - lerp(.655, .520, max(0, min(1, (co.z + .12) / .27)) ** 1.4))))
    loud.rose(pen, k.place(cadence.BODY.around(0, .505, .060)[0], (0, .1, 1)), .038)
    for q, name in ((1, "_ribbon_l"), (-1, "_ribbon_r")):
        tail = s.on(name)

        def at(u, v):
            return Vector((q * (.020 + .075 * u + (v - .5) * lerp(.075, .150, u)), .035 - .80 * u, -.035 - .06 * u + .020 * math.sin(v * 9 + q)))
        out, lining = loud.ribbon(at, 9, 6, .012)
        put(tail, out, fade([VELVET, VELVET, WINE], .04, -.78))
        put(tail, lining, "D8304A", kind="")
        put(tail, k.sweep([at(1, v / 8) for v in range(9)], (0, 0, 1), k.chamfered(.022, .022, .005)), GOLD, kind="+metal", flat=True)
        for v in (.04, .27, .5, .73, .96):
            silk.tassel(tail, at(1, v) + Vector((0, -.006, 0)), .070, .010, PALE, GOLD + "m", 5)


def lyre(s, body, high, scroll=True):
    pen = s.on("_lyre")
    for q in (-1, 1):
        # Carved leaves up both horns and a scroll at the shoulder.
        for y, x, r in ((.17, .163, .034), (.30, .172, .030), (.40, .150, .026)):
            for z in (1, -1):
                put(pen, silk.blade([(0, -r), (r * .62, 0), (0, r * 1.5), (-r * .62, 0)], .004, -.002, (0, 0, .012)), high, tr(x * q, y, .024 * z) @ rot(y=0 if z > 0 else 180), "+metal", True)
    for z in (1, -1):
        loud.rose(pen, tr(0, .062, .050 * z) @ rot(y=0 if z > 0 else 180), .036, leaves=False)


# ------------------------------------------------------------------ Black Swan

def swan(b, s):
    s.body(drop=["crescent", "cords", "braid"] + FINS + KEYS + CUPS + [66, 67, 124, 142, 41, 54, 29, 42, 40, 53] + list(range(59, 65)), change=loud.Paints(
        {"1F5160": RAVEN, "E8EEF1": "2C2540", "86B4C6": "7A2038", "15252D": "0D0B12", "D2A657": SILVER, "0C2029": "240810"}))
    feathers(b, s)
    for q in (1, -1):
        wing(s, q)
        shoulder(s, q)
    half_mask(s)
    crown(s)
    lyre_black(s)


def quill(ln, w, low=JET, high=RAVEN, shape=nw.POINT, bend=.03, sheen=SHEEN):
    """(shape, paint) of a black feather, its edge catching violet light."""
    a, c, e = rgb(low), rgb(high), rgb(sheen)

    def fn(co):
        t = -co[1] / ln
        x = abs(co[0]) / (w * .5)
        return blend(blend(a, c, t), e, .9 * smoothstep(.35, 1.0, x) * smoothstep(.15, .7, t) + (.35 if x < .1 else 0))
    return nw.feather(ln, w, shape, bend, .12, .10, .008), fn


def feathers(b, s):
    """The skirt: four rows of feathers, short in front, a long tail behind."""
    rule = loud.legs_rule(b, b.bone("hips"))
    pen = s.on("hips", rule)
    core = silk.Pleats([(.11, .158, .118), (0, .175, .135), (-.2, .215, .190), (-.50, .255, .245)], 12, .05)
    out, lining = core.cloth(rows=5, cols=36)
    put(pen, out, fade([RAVEN, JET], .1, -.5))
    put(pen, lining, "3B0A18", kind="")
    for row, (y, rx, rz, n, ln, w, flare) in enumerate(((-.330, .232, .212, 17, .44, .120, 9), (-.170, .206, .182, 16, .38, .112, 13), (-.030, .184, .150, 15, .31, .098, 18), (.095, .166, .126, 14, .21, .078, 26))):
        for i in range(n):
            a = 360 * (i + .5 * (row % 2)) / n
            back = .5 - .5 * math.cos(math.radians(a))
            r = Vector((math.sin(math.radians(a)) * rx, y, math.cos(math.radians(a)) * rz))
            bm, fn = quill(ln * lerp(.92, 1.16, back), w)
            put(pen, bm, fn, nw.hang(r, a, flare + 4 * math.sin(i * 2.4)))
    tail = s.on("_train", trail(b))
    for i, (x, turn, ln) in enumerate(((0, 0, .98), (.07, 7, .92), (-.07, -7, .92), (.13, 15, .80), (-.13, -15, .80))):
        bm, fn = quill(ln, .150, bend=.10)
        put(tail, bm, fn, tr(x, .040 - .012 * abs(i), -.055 - .012 * (i % 3)) @ rot(z=turn) @ rot(y=180) @ rot(x=-13))
        if i < 3:
            put(tail, vm.ellipsoid(.020, .032, .010, 8, 5), "FF4A5E", tr(x, .040, -.055) @ rot(z=turn) @ rot(x=13) @ tr(0, -ln * .86, -.040), "+bright")
    # Its team light: a clasp across the root of the tail.
    q = [Vector((lerp(-.165, .165, i / 12), .012 - .10 * (abs(i - 6) / 6) ** 2, -.095 + .035 * (abs(i - 6) / 6) ** 2)) for i in range(13)]
    tail.add(vm.ribbon(q, [Vector((0, .15, -1))] * 13, .040, .014), "team")
    # The bodice: rows of small feathers that part over the breast.
    body = s.on("torso", vm.split(b.bone("torso"), b.bone("hips"), .17, .14))
    for row in range(8):
        y = .235 + .052 * row
        n = 14
        for i in range(n):
            a = 360 * (i + .5 * (row % 2)) / n
            t = abs((a + 180) % 360 - 180)
            if t > 140 and y > .36 or t < 20 and y > .50:
                continue
            p, _ = cadence.BODY.around(a, y, .006)
            bm, fn = quill(.092, .076, shape=nw.SHORT, bend=.012)
            nw.soft(body, bm, fn, nw.hang(p, a, 12))
    # A line of silver thread down the front, a red stone at the heart.
    for q in (-1, 1):
        put(body, vm.tube([cadence.BODY.around(q * a, y, .022)[0] for a, y in ((34, .640), (22, .585), (10, .530), (3, .470))], .007, 4), SILVER, kind="+metal")


def wing(s, q):
    """A swan's wing, folded: the arm rises from her back and bends down."""
    pen = s.on("_wing_l" if q > 0 else "_wing_r")
    arm = silk.smooth([(0, 0, 0), (.075, .115, -.050), (.155, .230, -.065), (.225, .250, -.050), (.262, .200, -.035)], 4)
    flip = vm.scl(q, 1, 1)
    add = lambda bm, fn, m, kind="+ink": put(pen, vm.moved(bm, flip @ m), lambda co: fn(back @ Vector(co)), None, kind)
    n = len(arm) - 1
    # Flight feathers, then two rows that cover their roots.
    for row, (count, l0, l1, w, z, first) in enumerate(((10, .40, .74, .088, -.012, .10), (9, .24, .36, .076, .006, .05), (8, .13, .19, .062, .020, .0))):
        for i in range(count):
            t = lerp(first, 1.0, i / (count - 1))
            p = arm[int(round(t * n))]
            ln = lerp(l0, l1, math.sin(math.pi * .5 * t))
            turn = lerp(-2, 17, t)
            for face in (0,):
                bm, fn = quill(ln, w, bend=-.05, shape=nw.POINT if row == 0 else nw.ROUND, sheen=("5A48A0", SHEEN, "6E5AB8")[row])
                m = tr(p.x, p.y, p.z + z) @ rot(z=turn) @ rot(y=8)
                back = (flip @ m).inverted()
                add(bm, fn, m)
    back = Matrix.Identity(4)
    put(pen, vm.moved(vm.tube(arm, .024, 6, [lerp(.030, .017, i / n) for i in range(n + 1)]), flip), RAVEN)
    # The team light along the wrist, seen from behind and the side.
    pts = [Vector((p.x * q, p.y + .006, p.z - .030)) for p in arm[5:]]
    pen.add(vm.tube(pts, .012, 5), "team")


def shoulder(s, q):
    pen = s.on("arm_l" if q > 0 else "arm_r")
    for row, (n, y, r, ln) in enumerate(((9, .010, .046, .150), (7, .052, .028, .115))):
        for i in range(n):
            a = 360 * i / n + 20 * row
            bm, fn = quill(ln, .066, shape=nw.SHORT, bend=.02)
            at = Vector((math.sin(math.radians(a)) * r, y, math.cos(math.radians(a)) * r))
            put(pen, bm, fn, nw.hang(at, a, 34 + 12 * row))
    pen.add(vm.moved(vm.torus(.056, .0095, 18, 5), tr(0, -.150, 0)), "team")
    # The cuff of the glove: feathers that stand back from the wrist.
    for i in range(8):
        a = 45 * i
        bm, fn = quill(.110, .052, shape=nw.SHORT, bend=.01)
        put(pen, bm, fn, tr(math.sin(math.radians(a)) * .040, -.500, math.cos(math.radians(a)) * .042) @ rot(y=a) @ rot(x=180 + 22))


CRACKS = (((8, 62), (14, 44), (4, 30), (17, 16), (9, 4), (22, -12), (15, -30)), ((4, 30), (-6, 24)), ((17, 16), (32, 20), (43, 12), (58, 18)), ((22, -12), (38, -20), (46, -34)))


def half_mask(s):
    """White porcelain over the left of the visor and brow; it ends where it broke."""
    pen = s.on("_mask", like="head")
    edge = lambda p: -7 + 7 * math.sin(p * .16) + 5 * math.sin(p * .41 + 1)
    rows = [-46, -38, -30, -23, -16, -9, -2, 5, 12, 19, 26, 34, 43, 53, 63]
    eye = lambda y, p: ((y - 31) / 17) ** 2 + ((p - 6 - (y - 31) * .20) / 8.5) ** 2
    g = []
    for i in range(17):
        col = []
        for p in rows:
            wide = 74 * math.sqrt(max(1 - ((p - 8) / 62) ** 2, .05))
            y = lerp(edge(p), wide, i / 16)
            rise = .024 + .012 * math.exp(-((y - 30) / 26) ** 2 - ((p - 24) / 9) ** 2) - .009 * math.exp(-max(eye(y, p) - .6, 0) * 2)
            col.append(cadence.on(y, p, rise)[0])
        g.append(col)
    out, lining = k.shell(g, .012)
    center = Vector(cadence.C)

    def porcelain(co):
        d = (Vector(co) - center).normalized()
        y, p = math.degrees(math.atan2(d.x, d.z)), math.degrees(math.asin(max(-1, min(1, d.y))))
        e = eye(y, p)
        c = blend(rgb("FFFFFF"), rgb("D8D3E4"), smoothstep(50, 74, abs(y)))
        c = blend(c, rgb("B01430"), smoothstep(2.3, 1.2, e))
        return blend(c, rgb("16060C"), smoothstep(1.25, .95, e))
    import bmesh
    bmesh.ops.subdivide_edges(out, edges=[e for e in out.edges], cuts=1, use_grid_fill=True)
    put(pen, out, porcelain)
    put(pen, lining, "8A8398", kind="")
    for line in CRACKS:
        pts = []
        for (a, c), (d, e) in zip(line, line[1:]):
            pts += [cadence.on(lerp(a, d, t), lerp(c, e, t), .037)[0] for t in (0, .5)]
        pts.append(cadence.on(*line[-1], .036)[0])
        pen.add(vm.tube(pts, .0045, 4, [lerp(.0062, .002, i / (len(pts) - 1)) for i in range(len(pts))]), "glow:FF3A54")
    # What is left of the eye behind it: a lit slit.
    pen.add(vm.tube([cadence.on(y, 6 + (y - 31) * .20, .022)[0] for y in (17, 24, 31, 38, 45)], .006, 5, [.002, .006, .008, .006, .002]), "core")


def crown(s):
    """A silver swan crown with red stones; feathers sweep back from it."""
    pen = s.on("head")
    base = []
    for i in range(15):
        a = math.radians(lerp(-95, 95, i / 14))
        base.append(Vector((math.sin(a) * .150, .124 + .034 * math.cos(a), .012 + math.cos(a) * .092)))
    put(pen, k.sweep(base, (0, 1, 0), k.chamfered(.024, .014, .004)), SILVER, kind="+metal", flat=True)
    for i, h in ((1, .06), (3, .10), (5, .14), (7, .20), (9, .14), (11, .10), (13, .06)):
        p = base[i]
        n = Vector((p.x, 0, p.z - .012)).normalized()
        m = k.place(p, n) @ rot(x=-10)
        put(pen, k.shard([(-.018, 0, 0), (.018, 0, 0), (0, h, 0), (0, h * .3, .012), (0, h * .3, -.008)], .002), SILVER, m, "+metal+ink", True)
        if i % 4 == 3:
            pen.add(vm.moved(k.shard([(0, .026, 0), (0, -.026, 0), (.015, 0, 0), (-.015, 0, 0), (0, 0, .012)], 0), m @ tr(0, h * .30, .014)), "var:_crown_mat", flat=True)
    hair = s.on("_braid", like="head")
    for q in (-1, 1):
        for i in range(6):
            ln = .36 - .035 * i
            bm, fn = quill(ln, .072, bend=.06)
            put(hair, bm, fn, tr(q * (.072 + .012 * i), .115 - .034 * i, -.070 - .008 * i) @ rot(y=180 + q * 22) @ rot(z=-q * lerp(128, 40, i / 5)) @ rot(x=-16))
    for i in range(5):
        bm, fn = quill(.44 - .05 * abs(i - 2), .078, bend=.05)
        put(hair, bm, fn, tr((i - 2) * .036, .010, -.140) @ rot(y=180) @ rot(z=(i - 2) * 9) @ rot(x=-10))


def lyre_black(s):
    pen = s.on("_lyre")
    for q in (-1, 1):
        for i in range(5):
            t = i / 4
            bm, fn = quill(.150 - .015 * i, .050, shape=nw.ROUND, bend=.0)
            put(pen, bm, fn, tr(q * lerp(.165, .175, t), .12 + .085 * i, 0) @ rot(z=q * (138 - 6 * i)))
    for z in (1, -1):
        pen.add(vm.moved(k.shard([(0, .044, 0), (0, -.044, 0), (.030, 0, 0), (-.030, 0, 0), (0, 0, .020)], .002), tr(0, .054, .046 * z) @ rot(y=0 if z > 0 else 180)), "glow:FF3A54", flat=True)


# ------------------------------------------------------------------ Pure Light

SUN, HONEY, WHITEHOT = "FFD873", "F2A93A", "FFFFFF"


def glowing(low, high, y0, y1):
    return lambda w: ramp([low, high], smoothstep(y0, y1, w.y))


def light(b, s):
    body = glowing(HONEY, "FFF3C8", .95, 1.75)
    s.body(drop=["crescent", "cords", "braid"] + FINS + KEYS + CUPS + [66, 67, 124, 142, 41, 54, 40, 53] + list(range(59, 65)), change=loud.Paints(
        {"1F5160": body, "E8EEF1": WHITEHOT, "86B4C6": SUN, "15252D": "C97F1E", "D2A657": GOLD, "0C2029": "4A2A08"},
        kind={"1F5160": "+bright+ink", "E8EEF1": "+bright+ink", "86B4C6": "+bright"}))
    rays(b, s)
    fan(s)
    for q in (1, -1):
        sleeve(s, q)
        collar(s, q)
    halo(s)


def rays(b, s):
    """A skirt of light: long pointed panels, white at the waist, gold at the tips."""
    pen = s.on("hips", loud.legs_rule(b, b.bone("hips")))
    for row, (n, ln, w, y, rx, rz, flare) in enumerate(((13, .90, .215, .055, .150, .112, 13.5), (13, .60, .170, .085, .165, .126, 19), (11, .34, .120, .105, .172, .132, 27))):
        for i in range(n):
            a = 360 * (i + .5 * (row % 2)) / n
            ra = math.radians(a)
            back = .5 - .5 * math.cos(ra)
            long = ln * (1 + (.06 * back if row else 0)) * (1 if i % 2 else (.93 if row == 0 else .86))
            bm = nw.feather(long, w, ((0, .42), (.25, .72), (.55, 1.0), (.80, .74), (.95, .22)), .05, .22, .05, .010)
            c = (("FFFFFF", "FFE59A", "F0A028"), ("FFFFFF", "FFF2C4", "FFCB50"), ("FFFFFF", "FFFFFF", "FFE08A"))[row]
            put(pen, bm, fade(list(c), -.02, -long), nw.hang((math.sin(ra) * rx, y, math.cos(ra) * rz), a, flare), "+bright+ink")
            if row < 2:
                g = [(0, -long * t, .05 * t * t + .012) for t in (.22, .45, .7, .93)]
                pen.add(vm.moved(vm.tube(g, .007, 4, [.003, .008, .006, .002]), nw.hang((math.sin(ra) * rx, y, math.cos(ra) * rz), a, flare)), "glow:FFF6D8")
    # Team light: a sash that crosses over the back of the skirt.
    tail = s.on("_train", trail(b))
    q = [Vector((lerp(-.22, .22, i / 14), -.215 - .09 * math.cos((i / 14 - .5) * math.pi), -.135 - .055 * math.cos((i / 14 - .5) * math.pi))) for i in range(15)]
    tail.add(vm.ribbon(q, [Vector((0, .25, -1))] * 15, .042, .014), "team")
    for x in (-.10, .10):
        g = [Vector((x * (1 + .9 * t), .02 - .84 * t, -.060 - .23 * t ** .8)) for t in [i / 8 for i in range(9)]]
        put(tail, silk.streamer(g, (1, 0, 0), [.05, .075, .085, .09, .09, .08, .06, .04, .01], .008), fade([WHITEHOT, SUN, HONEY], .02, -.8), kind="+bright")


def fan(s):
    """The organ behind her: thirteen pipes that open like a peacock's tail."""
    for q, name in ((1, "_fan_l"), (-1, "_fan_r")):
        pen = s.on(name)
        for i in range(7):
            if i == 0 and q < 0:
                continue
            a = 13.5 * i
            ln = (.68, .64, .59, .54, .48, .41, .33)[i]
            r = .036 - .0026 * i
            m = tr(-.02 * q if i == 0 else 0, 0, -.012 * (i % 2) - .010) @ rot(z=-a * q) @ tr(0, .115, 0)
            loud.pipe(pen, m, ln, r, "B9761C", "FFF0B4", 10, glow="FFFFFF")
            put(pen, vm.ellipsoid(r * .75, r * .75, r * .75, 8, 5), WHITEHOT, m @ tr(0, ln + r * .9, 0), "+bright")
        # The wind chest they stand on, a bent rail, and its team light behind.
        for rad, wide, col, kind in ((.135, .050, "FFF6DC", "+bright+ink"), (.44, .022, GOLD, "+metal+ink")):
            pts = [(q * rad * math.sin(math.radians(a)), rad * math.cos(math.radians(a)), -.012 - (.030 if rad > .3 else 0)) for a in [lerp(-3, 84, j / 9) for j in range(10)]]
            put(pen, k.sweep(pts, (0, 0, 1), k.chamfered(.085 if rad < .3 else .020, wide, .006)), col, None, kind, True)
        pts = [(q * .30 * math.sin(math.radians(a)), .30 * math.cos(math.radians(a)), -.062) for a in [lerp(2, 80, j / 9) for j in range(10)]]
        pen.add(k.sweep(pts, (0, 0, 1), k.chamfered(.014, .040, .004)), "team", flat=True)


def sleeve(s, q):
    """A stave of music for a sleeve: it falls from the shoulder in one curl."""
    pen = s.on("_ribbon_l" if q > 0 else "_ribbon_r")

    def at(u, v):
        a = u * 4.6
        mid = Vector((q * (.075 + .150 * u + .055 * math.sin(a)), .060 - .86 * u + .03 * math.sin(a * 1.4), -.075 - .10 * u - .055 * math.cos(a)))
        side = Vector((q * .42 * math.cos(a * .8), .75, -.45 * math.sin(a * .8))).normalized()
        return mid + side * (v - .5) * lerp(.10, .17, math.sin(math.pi * min(u * 1.1, 1)))
    out, lining = loud.ribbon(at, 26, 2, .006)
    put(pen, out, fade([WHITEHOT, "FFF6D8", SUN], .06, -.84), kind="+bright+ink")
    put(pen, lining, "FFE9AE", kind="+bright")
    for i in range(5):
        for z in (1, -1):
            pts = []
            for j in range(27):
                u, v = j / 26, .22 + .14 * i
                n = (at(min(u + .02, 1), v) - at(max(u - .02, 0), v)).cross(at(u, 1) - at(u, 0)).normalized()
                pts.append(at(u, v) + n * (.0055 * z + (.003 if z > 0 else -.003)))
            put(pen, vm.tube(pts[::2], .0022, 3), "8A4A10", kind="")
    for j, u in enumerate((.12, .27, .41, .56, .70, .86)):
        v = (.36, .62, .45, .7, .32, .55)[j]
        n = (at(u + .02, v) - at(u - .02, v)).cross(at(u, 1) - at(u, 0)).normalized()
        for z in (1, -1):
            head, stem = loud.note(.062)
            m = k.place(at(u, v) + n * .010 * z, n * z)
            for o in (head, stem):
                put(pen, vm.slab(o, .006, 0), "6A3208", m, "", True)


def collar(s, q):
    """Rays that stand off the shoulder, with the team's light on their root."""
    pen = s.on("arm_l" if q > 0 else "arm_r")
    for i, (a, ln) in enumerate(((20, .16), (48, .21), (76, .19), (104, .14))):
        put(pen, silk.ray(ln, .026, .026), fade([SUN, WHITEHOT], 0, ln), tr(.010 * q, .035, 0) @ rot(z=-a * q) @ tr(0, .045, 0), "+bright+ink", True)
    m = tr(.022 * q, .035, 0) @ rot(z=-52 * q)
    pen.add(vm.moved(vm.torus(.070, .012, 18, 5), m), "team")
    put(pen, vm.ellipsoid(.062, .040, .062, 14, 7), WHITEHOT, m, "+bright")


def halo(s):
    """A ring over the crown with seven notes of light on it, and hair of light."""
    pen = s.on("head")
    m = tr(0, .235, -.030) @ rot(x=-20)
    pen.add(vm.moved(vm.torus(.165, .0095, 32, 5), m), "var:_crown_mat")
    for i in range(12):
        a = 30 * i
        ln = .095 if i % 3 == 0 else .050
        put(pen, silk.ray(ln, .011, .012), fade([SUN, WHITEHOT], 0, ln), m @ rot(y=a) @ tr(0, 0, .172) @ rot(x=62), "+bright", True)
    hair = s.on("_braid")
    for i, (x, ln, way) in enumerate(((0, .62, 1), (-.045, .52, -1), (.045, .54, 1), (-.080, .40, -1), (.080, .42, 1))):
        pts = [Vector((x * (1 + .8 * t) + way * .035 * math.sin(t * 6.2), .045 - ln * t, -.020 - .050 * math.sin(math.pi * t) - .02 * i * .2)) for t in [j / 9 for j in range(10)]]
        put(hair, silk.streamer(pts, (1, 0, .2), [.03, .055, .062, .06, .055, .05, .042, .032, .020, .004], .016), fade([WHITEHOT, "FFF0BC", SUN], .04, -ln), kind="+bright+ink")
    lyre = s.on("_lyre")
    for q in (-1, 1):
        for i in range(4):
            ln = .13 - .012 * i
            put(lyre, silk.ray(ln, .016, .018), fade([SUN, WHITEHOT], 0, ln), tr(q * .170, .13 + .10 * i, 0) @ rot(z=-q * (66 - 8 * i)), "+bright+ink", True)
