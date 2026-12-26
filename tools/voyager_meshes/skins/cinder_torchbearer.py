"""Torchbearer (Flagship): Cinder as the runner who carries the first flame.

Form 1: a relay runner in a linen tunic with a small torch and a plain headband.
Form 2: a laurel crown, gold greaves, a wide cup on the torch and a long ribbon
burning at its end. Form 3: a runner of white-hot gold, with wings at both sides
of each heel, a tall crown and two broad bands of light behind her.

Her sealed helmet, the heat blades on her forearms and the seams that flare when
she casts are the ones she always had. The fire itself is drawn by the game
(body_fx_forms in visuals/skins/cinder_torchbearer.gd).
"""

import math

import vm
from skinkit import Skin, Swap
from skins import _court as court
from skins import _fire_rock as f
from skins import _myths as my
from skins import _night_wings as nw
from vm import Vector, lerp, rot, smoothstep, tr
from voyagers import cinder, o6kit as k

SEAM = "var:_seam_mat"
GOLD, PALE = "EDB23C", "FFE59A"
LINEN_LOW, LINEN = "CDBB98", "FFF7E6"
LEATHER, LEATHER_HI = "7A4F2C", "A8733F"


def grade(low, high, y0, y1):
    a, c = f.rgb(low), f.rgb(high)
    return lambda co: f.blend(a, c, smoothstep(y0, y1, co[1]))


def tones(form):
    """(suit, plate, metal) paints of a place on the standing model."""
    if form == 1:
        return grade("6E4A30", "9A6B44", 0, 1.7), grade("D8C8A8", "FFF4DC", .2, 1.7), grade("B07A2C", "E0A648", 0, 1.8)
    if form == 2:
        return grade("7A4A24", "B8793A", 0, 1.7), grade("E6CF9C", "FFF6DC", .2, 1.7), grade("D2922C", "FFD064", 0, 1.8)
    return grade("F09A22", "FFD25E", 0, 1.6), grade("FFC64A", "FFF6CC", .1, 1.5), grade("FFAA1E", "FFDC7A", 0, 1.8)


def gold(pen, bm, form, local=None):
    """Gold trim: metal, and in form 3 bright paint (metal goes gray there)."""
    if form < 3:
        f.metal(pen, bm, GOLD, local, ink=False)
    else:
        my.plain(pen, bm, "FFCE5E", local, bright=True)


def body(b, s, form):
    suit, plate, gilt = tones(form)

    def change(p):
        if my.lit(p["role"]):
            return True
        i, r = p["i"], p["role"]
        if i == 154:                                        # the helmet: pale, with a golden jaw
            return my.repaint(p, lambda co: f.blend(gilt(co), plate(co), smoothstep(1.71, 1.74, co[1] + .10 * co[2])), bright=form == 3)
        if r == "hull+ink":
            return my.repaint(p, suit, bright=form == 3)
        return my.repaint(p, gilt if "4A4543" in r else plate, bright=form == 3)

    drop = list(range(2, 17)) + list(range(20, 34)) + list(range(37, 56)) + list(range(57, 63)) + list(range(65, 68)) + list(range(74, 80)) + list(range(82, 85))
    drop += [63, 80, 100, 101, 123, 124, 96, 97, 99, 102, 103, 106, 119, 120, 122, 125, 126, 127] + list(range(134, 154))
    drop += [159, 165, 168]
    s.body(drop=drop, change=change)
    pen = s.on("head")
    # A plume of flat gold along the crest, taller with each form.
    for i in range(5):
        h = (.050, .070, .100)[form - 1] * (1 - .10 * i)
        pen.add(k.shard([(0, .118 - .012 * i, .02 - .060 * i), (.010, .110 - .012 * i, -.02 - .060 * i), (-.010, .110 - .012 * i, -.02 - .060 * i),
                         (0, .118 - .012 * i + h, -.055 - .070 * i), (0, .095 - .012 * i, -.07 - .060 * i)], 0), GOLD if form < 3 else "glow:FFD466", flat=True)


# ------------------------------------------------------------------ clothes

def tunic(b, s, form):
    """Linen over one shoulder, folds running up to the clasp."""
    suit, plate, gilt = tones(form)
    pen = s.on("torso")
    low, high = {1: (LINEN_LOW, LINEN), 2: ("E2C68C", "FFF9EA"), 3: ("FFBE3A", "FFF8DC")}[form]
    cloth = grade(low, high, .15, .70)
    top = lambda deg: .575 + .115 * math.cos(math.radians(deg - 82))
    n, rows, g = 40, 8, []
    for i in range(n + 1):
        d = 360 * i / n
        col = []
        for j in range(rows + 1):
            t = j / rows
            y = lerp(.212, top(d), t)
            fold = .008 * math.sin(math.radians(d) * 11 + 5 * t) * math.sin(math.pi * min(1, t * 1.1 + .05))
            col.append(cinder.BODY.around(d, y, .014 + fold + .010 * (1 - t))[0])
        g.append(col)
    out, lining = k.shell(g, .010)
    my.plain(pen, out, cloth, bright=form == 3, ink=True)
    pen.add(lining, low)
    # The border, which flares with her seams.
    edge = [cinder.BODY.around(360 * i / 36, top(360 * i / 36), .020)[0] for i in range(37)]
    gold(pen, vm.tube(edge, .010, 5), form)
    band = [cinder.BODY.around(360 * i / 36, top(360 * i / 36) - .032, .021)[0] for i in range(37)]
    pen.add(vm.tube(band, .0055, 4), SEAM)
    # The clasp at her left shoulder, and the relay's mark over the heart: a flame in a ring.
    p, q = cinder.BODY.around(66, .650, .030)
    f.metal(pen, vm.lathe([(.036, 0), (.038, .010), (.026, .020), (0, .024)], 12), GOLD, k.place(p, q) @ rot(x=90))
    p, q = cinder.BODY.around(-4, .455, .024)
    m = k.place(p, q)
    f.metal(pen, vm.moved(vm.torus(.052, .0075, 22, 5), rot(x=90)), GOLD, m)
    flame = [(0, -.034), (.024, -.018), (.026, .004), (.012, .018), (.010, .038), (-.006, .026), (-.022, .008), (-.024, -.016)]
    pen.add(vm.slab(flame, .012, .003, 1), "var:_visor_mat", m @ tr(0, 0, .004), flat=True)
    # Skirt: short pleats, slit for running.
    rule = court.legs(b)
    hip = s.on("hips", rule)
    ln = (-.235, -.250, -.270)[form - 1]
    rings = [(.128, .188, .138), (.050, .202, .150), (-.080, .222, .172), (ln, .246, .196)]
    out, lining = my.skirt(rings, 14, .015, rows=5, cols=56, thick=.010)
    my.plain(hip, out, grade(low, high, ln, .10), bright=form == 3, ink=True)
    hip.add(lining, low)
    hem = []
    for i in range(57):
        a = 2 * math.pi * i / 56
        w = math.sin(a * 14)
        w = math.copysign(abs(w) ** .6, w)
        hem.append((math.sin(a) * (.250 + .015 * w), ln + .008, math.cos(a) * (.200 + .015 * w)))
    hip.add(vm.tube(hem, .0085, 4), (GOLD + "n") if form == 1 else SEAM)
    # The sash: from the belt round to the back, its two tails free.
    f.metal(pen, vm.lathe([(.046, 0), (.050, .010), (.034, .020), (0, .026)], 14), GOLD, tr(0, .170, .140) @ rot(x=90))
    for q, name in ((1, "_sash_l"), (-1, "_sash_r")):
        tail = s.on(name)
        color = {1: "E08A2E", 2: "F2A02E", 3: "FFC23A"}[form]
        pts = [(.0, .02, -.020), (.022 * q, -.080, -.052), (.030 * q, -.190, -.056), (.060 * q, -.300, -.075), (.052 * q, -.390, -.070)]
        from skins import _silk as si
        tail.add(si.streamer(pts, (1, 0, .25 * q), [.050, .072, .078, .070, .056], .008), grade(color, "FFD98A", -.40, 0))
        tail.add(k.block(.060, .014, .016, .003), GOLD + "n", tr(.052 * q, -.392, -.070), flat=True)


def limbs(b, s, form):
    suit, plate, gilt = tones(form)
    m = "n" if form == 3 else "m"
    for q, name in ((1, "arm_l"), (-1, "arm_r")):
        up, fore = b.arm(name, -.29)
        arm = s.on(name, up)
        gold(arm, vm.lathe([(.064, -.205), (.072, -.200), (.072, -.176), (.064, -.171)], 14), form)
        # Wrapped forearms, then bracers of gold.
        low = s.on(name, fore)
        if form == 1:
            for i in range(5):
                low.add(vm.moved(vm.torus(.0585 - .0015 * i, .010, 14, 5), rot(x=8 * (-1) ** i)), LEATHER_HI if i % 2 else LEATHER, tr(0, -.38 - .036 * i, 0))
        else:
            low.add(vm.lathe([(.052, -.560), (.061, -.550), (.068, -.440), (.071, -.370), (.064, -.355)], 14), gilt if form == 2 else plate)
            low.add(vm.torus(.0705, .0065, 16, 4), SEAM, tr(0, -.392, 0))
            low.add(vm.torus(.061, .0065, 16, 4), SEAM, tr(0, -.536, 0))
    for q, name in ((1, "leg_l"), (-1, "leg_r")):
        thigh, shin = b.leg(name, -.46, -.86)
        leg = s.on(name, shin)
        if form == 1:
            # Sandals laced up the calf.
            for q2 in (-1, 1):
                pts = []
                for i in range(25):
                    t = i / 24
                    y = lerp(-.88, -.56, t)
                    a = math.radians(180 + q2 * (360 * 1.5 * t))
                    r = cinder.SHIN.section(y)
                    pts.append((math.sin(a) * (r[0] + .005), y, math.cos(a) * (r[1] + .005)))
                leg.add(vm.tube(pts, .0085, 4), LEATHER)
            leg.add(vm.torus(.066, .0105, 16, 5), LEATHER_HI, tr(0, -.555, 0))
        else:
            # Greaves with a ridge, a sunburst at the knee, a lit seam down the front.
            g = []
            for i in range(9):
                a = lerp(-105, 105, i / 8)
                g.append([cinder.SHIN.around(a, y, lift + .010 * max(0, math.cos(math.radians(a))))[0] for y, lift in ((-.850, .008), (-.740, .012), (-.620, .014), (-.510, .013))])
            out, lining = k.shell(g, .010)
            leg.add(out, gilt if form == 2 else plate)
            leg.add(lining, LEATHER)
            for t in ((-.500, .020), ):
                for i in range(7):
                    ang = -72 + 24 * i
                    p = Vector((0, -.500, .078))
                    leg.add(k.shard([(-.012, 0, 0), (.012, 0, 0), (0, .056 - .003 * abs(i - 3), 0), (0, .01, .014)], 0), GOLD + "n" if form == 2 else "glow:FFD466", tr(*p) @ rot(z=ang), flat=True)
            leg.add(vm.tube([cinder.SHIN.around(0, y, .026)[0] for y in (-.560, -.640, -.740, -.830)], .008, 5), SEAM)
            if form == 3:
                b.add(vm.torus(.088, .0075, 18, 4), SEAM, thigh, at=name, local=tr(0, -.300, .002), ao=False)


# ------------------------------------------------------------------ crown, torch, ribbon, wings

def crown(b, s, form):
    pen = s.on("_laurel", like="head")
    ring = lambda deg, lift=0.0: Vector((math.sin(math.radians(deg)) * (.124 + lift), .052 - .012 * math.cos(math.radians(deg)), -.020 + math.cos(math.radians(deg)) * (.158 + lift)))
    if form == 1:
        pts = [ring(10 * i, .004) for i in range(37)]
        pen.add(k.sweep(pts[:-1], (0, 1, 0), [(.017, .005), (-.017, .005), (-.017, -.005), (.017, -.005)], close=True), "E08A2E")
        for q in (-1, 1):
            pen.add(k.sweep([(.008 * q, .064, -.182), (.030 * q, .040, -.215), (.040 * q, -.020, -.235), (.062 * q, -.080, -.232)], (1, 0, 0), [(.014, .003), (-.014, .003), (-.014, -.003), (.014, -.003)]), "E08A2E")
        return
    a = "E8A92E" if form == 2 else "FFD25A"
    paint = lambda co: f.blend(f.rgb(a), f.rgb("FFF0B0"), smoothstep(0, .08, co[1]))
    n = 9 if form == 2 else 10
    for q in (-1, 1):
        pen.add(vm.tube([ring((14 + 15.5 * i) * q, .006) for i in range(11)], .0060, 5), a + "n")
        for i in range(n):
            d = (166 - 15.5 * i) * q
            p = ring(d, .008)
            ahead = (ring(d - 8 * q, .008) - p).normalized()
            for up in (1, -1) if form == 2 or i % 2 else (1, -1):
                long = (.072 if up > 0 else .050) * (1.0 if form == 2 else 1.35 if up > 0 else 1.0)
                way = ahead + Vector((p.x * 2.6, .75 * up + (.35 if form == 3 and up > 0 else 0), (p.z + .02) * 2.2))
                role = paint if form == 2 or up < 0 else "glow:FFE08A"
                bm, at = my.leaf(long * 1.15, .019 if form == 2 else .021, .15, .005), f.aim(p, way, 90 * q)
                if callable(role):
                    my.plain(pen, bm, role, at, bright=True)
                else:
                    pen.add(bm, role, at)
    # Berries where the two sprays meet.
    for i in (-1, 0, 1):
        pen.add(vm.ellipsoid(.010, .010, .010, 7, 5), SEAM, tr(*(ring(7 * i, .012))))


def torch(b, s, form):
    pen = s.on("_torch")
    suit, plate, gilt = tones(form)
    pen.add(vm.moved(k.fist(1, .019), rot(x=-90)), suit)
    top = {1: .235, 2: .250, 3: .270}[form]
    wood = lambda co: f.blend(f.rgb(LEATHER), f.rgb(LEATHER_HI), .5 + .5 * math.sin(co[1] * 60))
    pen.add(vm.lathe([(.0, -.200), (.020, -.195), (.024, -.180), (.017, -.165), (.0175, .06), (.022, top - .06), (.018, top - .045)], 10), wood if form == 1 else gilt)
    if form == 1:
        f.metal(pen, vm.lathe([(.018, top - .055), (.030, top - .035), (.050, top + .020), (.056, top + .038), (.044, top + .038), (.034, top + .010), (0, top)], 14), GOLD)
        for i in range(3):
            f.metal(pen, vm.torus(.0225, .0055, 12, 4), GOLD, tr(0, top - .085 - .018 * i, 0), ink=False)
    else:
        r = 1.0 if form == 2 else 1.18
        gold(pen, vm.lathe([(.018, top - .060), (.034, top - .040), (.040 * r, top - .010), (.078 * r, top + .034), (.090 * r, top + .066), (.074 * r, top + .066), (.056 * r, top + .030), (0, top + .015)], 18), form)
        pen.add(vm.torus(.091 * r, .0075, 22, 5), SEAM, tr(0, top + .066, 0))
        n = 8
        for i in range(n):                                  # a collar of leaves under the cup
            pen.add(my.leaf(.070 * r, .016, .5, .005), "F6C860n" if form == 2 else "glow:FFD466", tr(0, top - .050, 0) @ rot(y=360 / n * i) @ tr(0, 0, .024) @ rot(x=28))
        for y in (-.150, .085):
            f.metal(pen, vm.torus(.023, .0065, 12, 5), GOLD, tr(0, y, 0), ink=False)
    if form == 3:
        for q in (-1, 1):                                   # wings on the torch itself
            for i in range(4):
                pen.add(nw.feather(.150 - .024 * i, .030, bend=.02), "FFF6D8n" if i % 2 else "FFD978n", tr(.030 * q, top - .030 - .014 * i, 0) @ rot(z=(128 - 17 * i) * q))


def ribbon(b, s, form):
    from skins import _silk as si
    names = ["_ribbon", "_ribbon2", "_ribbon3"]
    end = {1: .52, 2: 1.02, 3: 1.06}[form]
    y0 = .62
    n = 16
    line = [(0, y0 + .01 - end * i / n, -.165 - .06 * i / n) for i in range(n + 1)]
    pen = f.chain(s, names, "torso", line)
    knot = s.on("torso")
    f.metal(knot, vm.lathe([(.040, 0), (.043, .010), (.030, .022), (0, .026)], 12), GOLD, tr(0, .635, -.150) @ rot(x=-100))
    bands = {1: ((0, .110, 0),), 2: ((0, .190, 0),), 3: ((.085, .165, 1), (-.085, .165, -1))}[form]
    low, high = {1: ("E08A2E", "FFD08A"), 2: ("FF8A1E", "FFE9B8"), 3: ("FFA21E", "FFF0B4")}[form]
    for x0, wide, lean in bands:
        g = []
        for j in range(n + 1):
            t = j / n
            w = wide * (.35 + .65 * smoothstep(0, .30, t)) * (1 - .30 * smoothstep(.7, 1, t))
            cx = x0 * smoothstep(0, .45, t) + .03 * math.sin(t * 7 + lean)
            row = []
            for i in range(5):
                u = i / 4 * 2 - 1
                row.append((cx + u * w / 2, line[j][1] - (.045 * (1 - abs(u)) if j == n else 0), line[j][2] + .016 * math.sin(u * 2.6 + t * 9 + lean)))
            g.append(row)
        out, lining = k.shell(g, .008)
        paint = lambda co: f.blend(f.rgb(high), f.rgb(low), smoothstep(y0 - .10, y0 - end, co[1]))
        my.plain(pen, out, paint, bright=form > 1, ink=True)
        my.plain(pen, lining, paint, bright=form > 1)
        for u in (0, 4):                                    # lit borders
            edge = [Vector(row[u]) for row in g[1:]]
            pen.add(vm.tube(edge, .0055 if form < 3 else .0080, 4), GOLD + "n" if form == 1 else "glow:FFC24A")
        if form > 1:
            # Tongues of the same light run up from the burning end.
            for i in range(4):
                u = -.75 + .5 * i
                h = .26 + .10 * (i % 2)
                pts = [Vector(g[n][2]) + Vector((u * wide * .36, .02, .012)), Vector(g[n - 2][2]) + Vector((u * wide * .40, h * .3, .012)), Vector(g[n - 4][2]) + Vector((u * wide * .30, 0, .012))]
                pen.add(vm.tube(pts, .01, 4, [.013, .009, .002]), "glow:FFD466")


def wings(b, s, form):
    for name, q in (("_wing_lo", 1), ("_wing_ri", 1), ("_wing_li", -1), ("_wing_ro", -1)):
        pen = s.on(name)
        rows = {1: ((.085, 140, .026),), 2: ((.135, 146, .034), (.105, 124, .030)), 3: ((.300, 164, .062), (.290, 148, .060), (.250, 132, .056), (.200, 116, .050), (.140, 100, .042))}[form]
        for i, (long, ang, wide) in enumerate(rows):
            m = tr(.006 * q, 0, -.004 * i) @ rot(y=(16 + 5 * i) * -q) @ rot(x=ang) @ rot(y=90)
            fe = nw.feather(long, wide, bend=.03)
            if form == 3:
                my.plain(pen, fe, (lambda ln: lambda co: f.blend(f.rgb("FFFDF0"), f.rgb("FFC23A"), smoothstep(-.30 * ln, -ln, co[1])))(long), m, bright=True, ink=True)
            else:
                pen.add(fe, "FFF4DC" if form == 1 else "FFE3A0", m)
        if form == 3:
            pen.add(vm.ellipsoid(.020, .034, .034, 9, 6), SEAM)
        else:
            f.metal(pen, vm.ellipsoid(.012, .020, .020, 8, 5), GOLD)


def build(b, form):
    s = Skin(b, __file__, form)
    s.swap = Swap({})                       # every part is painted here
    body(b, s, form)
    tunic(b, s, form)
    limbs(b, s, form)
    crown(b, s, form)
    torch(b, s, form)
    ribbon(b, s, form)
    wings(b, s, form)
    if form == 3:                           # her gold drowns the lights on the default suit
        for leg in ("leg_l", "leg_r"):
            s.band(leg, (0, -.500, .004), .088, thick=.013)
