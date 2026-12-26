"""Severed Thread (Flagship): Shear, the tailor of fate.

Form 1: a tailor in a plum waistcoat and shirt sleeves, a measuring tape round
the neck, a pincushion on the wrist and a pair of silver scissors as long as a
leg in place of the saw. Form 2: the thread on their back has lit up and wound
itself round them, and needles stand in a crown. Form 3: the spinner of fate,
hooded in a night sky, gold scissors in hand, a loom strung with stars behind.

The face is a smooth sewing mask over the sealed helmet, with a seam down the
middle and the same lit slit. The thread's glow on the scissors is the saw's
heat (_blade_mat).
"""

import math

import vm
from skinkit import Skin, Swap
from skins import _court as c
from skins import _fire_rock as f
from skins import _myths as my
from vm import Vector, lerp, rot, smoothstep, tr
from voyagers import shear as sh, o6kit as k

EDGE = "var:_blade_mat"
GOLD, PALE = "E9B540", "FFE6A2"
SILVER, SILVER_D = "E4E6F2", "8C90A8"
LIT = "glow:C08CFF"
TAPE = "F2D44A"


def grade(low, high, y0, y1):
    a, b = f.rgb(low), f.rgb(high)
    return lambda co: f.blend(a, b, smoothstep(y0, y1, co[1]))


def tones(form):
    """vest, shirt, trousers, leather, linen, metal"""
    if form == 1:
        return grade("5A2E66", "8A4A94", .9, 1.6), grade("CFC3B4", "FFF8EA", .9, 1.6), grade("35303F", "5B5468", 0, .95), grade("4A2F28", "7C5240", 0, 1.6), grade("CDBFA8", "F6ECD8", .5, 1.1), GOLD
    if form == 2:
        return grade("6A2C90", "B062D8", .9, 1.6), grade("D2B8F0", "FBF4FF", .9, 1.6), grade("3C2660", "6E4A9C", 0, .95), grade("4C2A5C", "8A56A0", 0, 1.6), grade("B48AE6", "F2E6FF", .5, 1.1), GOLD
    return grade("5A1C78", "A650D0", .9, 1.6), grade("7A349C", "CE8CF0", .9, 1.6), grade("421458", "8038A0", 0, .95), grade("C08A28", "FFD468", 0, 1.6), grade("561870", "B862DC", .3, 1.1), GOLD


def body(b, s, form):
    vest, shirt, slacks, leather, linen, metal = tones(form)
    say = dict(bright=form == 3)

    def change(p):
        if my.lit(p["role"]):
            return True
        i = p["i"]
        if i in (0, 7, 8):
            return my.repaint(p, vest if i == 0 else shirt, **say)
        if i == 1 or i in (83, 96):
            return my.repaint(p, slacks, **say)
        if i in (115, 143):
            return my.repaint(p, shirt, **say)
        if 36 <= i <= 45 or 49 <= i <= 53:
            return my.repaint(p, linen if i in (36, 49) else (lambda co: f.rgb("8E5AC8" if form < 3 else "FFD468")), **say)
        if i in (46, 47, 48, 54, 55, 56):
            return my.repaint(p, vest, **say)
        if i in (87, 100):                                  # spats, buttoned
            return my.repaint(p, linen if form < 3 else leather, **say)
        if i in (84, 85, 97, 98, 116, 117, 118, 119):
            return my.repaint(p, leather, **say)
        if 196 <= i <= 211:
            return my.repaint(p, grade("3A3148", "6A5C80", 1.55, 1.95) if form < 3 else leather, **say)
        if "metal" in p["role"] or i in (86, 99):
            return my.repaint(p, lambda co: f.rgb(SILVER if form < 3 else "FFDC7E"), **say)
        return my.repaint(p, leather, **say)

    drop = [2, 3, 4, 5, 6] + list(range(9, 32)) + [37, 38, 41, 42, 43, 44, 45, 50, 51] + list(range(57, 83)) + list(range(88, 94)) + list(range(101, 107)) + list(range(109, 115))
    drop += [122, 123, 124] + list(range(126, 134)) + list(range(135, 143)) + [144, 145, 146] + list(range(148, 196)) + [197, 198, 199, 200, 201, 202, 205, 206, 209] + list(range(212, 237)) + [237, 238]
    s.body(drop=drop, change=change)


def mask(b, s, form):
    """A smooth sewing mask with a lit slit; the seam runs down its middle."""
    pen = s.on("_mask")
    face = {1: ("D8CCBE", "FFFAF0"), 2: ("D8C2F4", "FFFFFF"), 3: ("E2A93A", "FFEFB8")}[form]
    back = b.mat("_mask").inverted() @ b.mat("head")

    def at(a, v):
        r = math.radians(a)
        y = lerp(.155, -.150, v)
        brow = .016 * math.exp(-((v - .30) / .10) ** 2)
        nose = .026 * math.exp(-(a / 10) ** 2) * smoothstep(.30, .62, v) * smoothstep(.76, .62, v)
        w = lerp(.158, .092, smoothstep(.45, 1, v)) * (1 - .22 * smoothstep(.25, 0, v))
        d = lerp(.196, .186, v) - .050 * smoothstep(.25, 0, v)
        return Vector((math.sin(r) * (w + brow), y, -.012 + math.cos(r) * (d + brow + nose)))
    grid = [[back @ at(a, v / 9) for v in range(10)] for a in range(-84, 85, 12)]
    out, lining = k.shell(grid, .012)
    paint = f.rgb(face[0]), f.rgb(face[1])
    my.plain(pen, out, lambda co: f.blend(*paint, smoothstep(-.30, -.02, co[1])), bright=True, ink=True)
    pen.add(lining, "2A2234")
    # The slit: one narrow lit line under a dark brow.
    eye = [back @ (at(a, .395) + Vector((0, 0, .006))) for a in range(-52, 53, 8)]
    pen.add(vm.ribbon(eye, [Vector((math.sin(math.radians(a)), 0, math.cos(math.radians(a)))) for a in range(-52, 53, 8)], .046, .010), "1A1426")
    pen.add(vm.ribbon([p + Vector((0, 0, .004)) for p in eye[1:-1]], [Vector((math.sin(math.radians(a)), 0, math.cos(math.radians(a)))) for a in range(-44, 45, 8)], .026, .014), "core")
    # The seam, stitched across.
    seam = [back @ (at(0, v) + Vector((0, 0, .004))) for v in (.04, .14, .24, .32)]
    low = [back @ (at(0, v) + Vector((0, 0, .004))) for v in (.48, .56, .64, .72, .82, .94)]
    thread = {1: "8A4A94", 2: LIT, 3: LIT}[form]
    for line in (seam, low):
        pen.add(vm.tube(line, .0045, 4), thread)
        for j, p in enumerate(line[:-1]):
            q = p.lerp(line[j + 1], .5)
            pen.add(vm.tube([q + Vector((-.018, .006, .001)), q + Vector((.018, -.006, .001))], .0042, 4), thread)


def headwear(b, s, form):
    pen = s.on("head")
    if form == 1:
        # A flat tailor's cap, a threaded needle through it.
        dome = [(.170, .100), (.182, .118), (.178, .160), (.140, .196), (.070, .212), (0, .216)]
        pen.add(vm.lathe(dome, 18), grade("5A2E66", "9A5AA6", .10, .22), tr(0, 0, -.026) @ vm.Matrix.Diagonal((.92, 1, 1.08, 1)))
        pen.add(vm.moved(vm.torus(.172, .013, 20, 5), tr(0, .112, -.026)), "2F2438")
        my.plain(pen, vm.tube([(-.13, .150, .125), (.10, .190, .140)], .008, 5, [.003, .009]), "FFFFFF", bright=True)
        pen.add(vm.tube(f.spline([Vector(v) for v in ((.10, .190, .130), (.165, .15, .09), (.175, .06, .02), (.185, .0, .03))], 4), .004, 4), LIT)
        return
    if form == 2:
        # Needles standing in a crown, thread wound between them.
        ring = []
        for i in range(11):
            a = math.radians(-140 + 28 * i)
            o = Vector((math.sin(a) * .158, .118 + .02 * math.cos(a), -.018 + math.cos(a) * .180))
            up = Vector((math.sin(a) * .30, 1, math.cos(a) * .30)).normalized()
            ln = .125 + .035 * (i % 2 == 1) + .04 * (i == 5)
            my.plain(pen, vm.tube([o - up * .02, o + up * ln * .8, o + up * ln], .009, 5, [.011, .010, .002]), "FFFFFF" if i % 2 == 0 else "FFD97A", bright=True)
            ring.append(o + up * (.035 + .03 * (i % 2)))
        pen.add(vm.tube(ring, .0055, 4), LIT)
        pen.add(vm.tube([p + Vector((0, -.03, 0)) for p in ring[::-1]], .0045, 4), LIT)
        band = [(math.sin(math.radians(a)) * .160, .108 + .02 * math.cos(math.radians(a)), -.018 + math.cos(math.radians(a)) * .182) for a in range(-160, 161, 20)]
        pen.add(vm.tube(band, .014, 5), GOLD)
        return
    # The hood: night sky, gold hem, open at the face.
    def at(u, v):
        half = lerp(4, 54, smoothstep(0, .50, v))            # narrow over the brow, wide at the jaw
        a = math.radians(lerp(half, 360 - half, u))
        t = v
        y = lerp(.250, -.200, t ** 1.15)
        r = lerp(.030, .205, math.sin(min(1, t * 2.0) * math.pi / 2)) + .050 * smoothstep(.6, 1, t)
        peak = .035 * smoothstep(.25, 0, t)
        return Vector((math.sin(a) * r * .97, y + peak * (1 + math.cos(a)) * .5, -.030 + math.cos(a) * r * 1.10))
    out, lining = k.shell([[at(u / 20, v / 8) for v in range(9)] for u in range(21)], .014)
    my.plain(pen, out, grade("5A1A78", "B45CDC", -.20, .22), bright=True, ink=True)
    pen.add(lining, "1C0F40")
    for u in (0, 1):
        pen.add(vm.tube([at(u, v / 8) for v in range(9)], .010, 5), PALE + "n")
    pen.add(vm.tube([at(u / 20, 1) for u in range(21)], .010, 5), PALE + "n")
    for i in range(9):
        p = at(.12 + .76 * ((i * .382) % 1), .25 + .62 * (i / 9))
        n = Vector((p[0], .1, p[2] + .03)).normalized()
        pen.add(my.star(.022 + .010 * (i % 3 == 0)), "glow:FFE9B0", k.place(p + n * .012, n))
    # A crescent on the brow.
    moon = [(math.cos(math.radians(a)) * .058, math.sin(math.radians(a)) * .058) for a in range(-205, 26, 21)] + [(math.cos(math.radians(a)) * .046, .016 + math.sin(math.radians(a)) * .044) for a in range(12, -193, -23)]
    pen.add(k.plate(moon, .014, .003), "glow:FFE39A", tr(0, .215, .150) @ rot(x=-12), flat=True)


def tape(b, s, form):
    """The measuring tape round the neck; in form 3 a gold stole."""
    pen = s.on("torso")
    pts = [(.105, .52, .170), (.112, .62, .140), (.120, .705, .060), (.095, .735, -.060), (0, .735, -.115), (-.095, .735, -.060), (-.120, .705, .060), (-.112, .63, .138), (-.105, .56, .165)]
    nrm = [(0, 0, 1), (.2, .3, .9), (.5, .85, .2), (.5, .7, -.5), (0, .5, -.9), (-.5, .7, -.5), (-.5, .85, .2), (-.2, .3, .9), (0, 0, 1)]
    wide = .040 if form < 3 else .070
    col = {1: TAPE, 2: "FFE87A", 3: "FFCB4A"}[form]
    my.plain(pen, vm.ribbon(f.spline([Vector(p) for p in pts], 2), [Vector(nrm[min(8, round(i / 2))]).normalized() for i in range(17)], wide, .010), col, bright=True)
    for name, ln, q in (("_tape_l", .36, 1), ("_tape_r", .27, -1)):
        p = s.on(name)
        line = [(0, .015, 0), (.004 * q, -ln * .35, .012), (.010 * q, -ln * .7, .006), (.004 * q, -ln, .014)]
        my.plain(p, vm.ribbon(line, [(0, 0, 1)] * 4, wide, .010), col, bright=True)
        for j in range(int(ln / .036)):
            y = -.025 - .036 * j
            if form < 3:
                p.add(k.block(.026 if j % 3 == 0 else .016, .005, .004, .001), "3A2A44", tr((-.007 + (0 if j % 3 == 0 else -.005)), y, .017))
            elif j % 2 == 0:
                p.add(my.star(.020, .42, 4), LIT, tr(.004 * q, y, .018))
        if form == 3:
            for x in (-.026, -.009, .009, .026):
                p.add(vm.tube([(x, -ln, .014), (x * 1.1, -ln - .06, .014)], .006, 4), PALE + "n")
        else:
            f.metal(p, k.block(.044, .018, .014, .003), GOLD, tr(.004 * q, -ln, .014), flat=True)


def dress(b, s, form):
    """Waistcoat, buttons, pocket, sleeves' garters, pincushion; the robe."""
    pen = s.on("torso")
    vest, shirt, slacks, leather, linen, metal = tones(form)
    if form < 3:
        # The shirt front in the waistcoat's neck, lapels, a cravat, buttons.
        grid = []
        for i in range(7):
            u = i / 6
            grid.append([sh.BODY.on(lerp(-.085, .085, u) * (1 - v), lerp(.665, .43, v), .008)[0] for v in (0, .33, .66, .97)])
        pen.add(c.sheet(grid, .010), "FFF6E8" if form == 1 else "F4E8FF")
        for q in (-1, 1):
            lap = [sh.BODY.on(x * q, y, o)[0] for x, y, o in ((.100, .675, .020), (.150, .585, .024), (.105, .560, .026), (.115, .535, .026), (.012, .415, .020), (.050, .55, .018))]
            pen.add(c.sheet([[lap[0], lap[5]], [lap[1], lap[5].lerp(lap[4], .3)], [lap[2], lap[5].lerp(lap[4], .55)], [lap[3], lap[5].lerp(lap[4], .75)], [lap[4], lap[4] + Vector((.004 * q, .012, 0))]], .014), "B06ABE" if form == 1 else "D59AF2")
        for i in range(3):
            p, n = sh.BODY.on(0, .375 - .070 * i, .012)
            f.metal(pen, vm.lathe([(.017, 0), (.017, .006), (0, .010)], 10), GOLD, k.place(p, n) @ rot(x=90))
        pen.add(vm.ellipsoid(.022, .024, .018, 8, 5), LIT if form == 2 else "B06ABE", tr(0, .645, .160))
        for q in (-1, 1):
            pen.add(k.shard([(0, .645, .158), (.050 * q, .672, .160), (.052 * q, .615, .162), (.026 * q, .645, .176), (.026 * q, .645, .150)], 0), "B06ABE" if form == 1 else "D59AF2")
        # The breast pocket: chalk, a needle, a thimble.
        p, n = sh.BODY.on(-.120, .400, .012)
        m = k.place(p, n)
        pen.add(k.plate([(-.045, -.040), (.045, -.040), (.045, .035), (-.045, .035)], .016, .004), leather, m, flat=True)
        for x, ln, col in ((-.022, .060, "FFFFFF"), (.004, .085, SILVER), (.026, .050, "FFB3C8")):
            pen.add(vm.tube([(x, 0, .004), (x, ln, .004)], .0065, 5, [.0065, .004]), col, m)
        # Sleeve garters and the pincushion.
        arm = s.on("arm_l")
        for name in ("arm_l", "arm_r"):
            s.on(name).add(vm.moved(vm.torus(.090, .011, 16, 5), tr(0, -.215, 0)), GOLD)
        arm.add(vm.moved(vm.torus(.104, .012, 16, 5), tr(0, -.400, 0)), leather)
        arm.add(vm.ellipsoid(.050, .062, .062, 10, 6), "E0568E" if form == 1 else "C27AF0", tr(.100, -.400, 0))
        for i in range(7):
            a = i * 2.4
            r = .012 + .034 * (i / 6)
            o = Vector((.140 - .4 * r, -.400 + math.sin(a) * r, math.cos(a) * r))
            d = Vector((1, math.sin(a) * .5, math.cos(a) * .5)).normalized()
            arm.add(vm.tube([o - d * .01, o + d * .030], .0028, 3), SILVER)
            arm.add(vm.ellipsoid(.0095, .0095, .0095, 5, 4), (LIT, "FFE07A", "FFFFFF")[i % 3], tr(*(o + d * .034)))
        # A roll of padding at each shoulder seam.
        for q, name in ((1, "arm_l"), (-1, "arm_r")):
            cap = [[Vector((q * (.020 + math.sin(math.radians(e)) * .072), .012 + math.cos(math.radians(e)) * .078, math.sin(math.radians(a)) * .115 * math.sin(math.radians(40 + e * .55)))) for e in (0, 30, 60, 90)] for a in range(-80, 81, 20)]
            s.on(name).add(c.sheet(cap, .016), vest)
        return
    # The robe: a high collar, a wide sleeve on the left, a skirt of night sky.
    sky = lambda co: f.blend(f.rgb("4C1266"), f.rgb("B45CE0"), smoothstep(-.72, .20, co[1]))
    out, lining = my.skirt([(.170, .205, .160), (.060, .232, .182), (-.200, .300, .235), (-.440, .350, .275), (-.660, .385, .305)], 9, .022, a0=24, a1=336, cols=44, rows=7, thick=.012)
    pen = s.on("torso", c.legs(b))
    my.plain(pen, out, sky, bright=True, ink=True)
    pen.add(lining, "1C0F40")
    rim = []
    for i in range(45):
        a = math.radians(lerp(24, 336, i / 44))
        w = math.sin(a * 9); w = math.copysign(abs(w) ** .6, w)
        rim.append(Vector((math.sin(a) * (.385 + .022 * w), -.660, math.cos(a) * (.305 + .022 * w))))
    pen.add(vm.tube(rim, .011, 4), PALE + "n")
    for i in range(20):
        a, t = 40 + (i * 137.5) % 280, .18 + .74 * ((i * .618) % 1)
        rx, rz = lerp(.225, .372, t) + .026, lerp(.178, .294, t) + .026
        o = Vector((math.sin(math.radians(a)) * rx, lerp(.10, -.62, t), math.cos(math.radians(a)) * rz))
        n = Vector((math.sin(math.radians(a)), .15, math.cos(math.radians(a)))).normalized()
        pen.add(my.star(.026 if i % 3 else .042, .30), "glow:FFE9B0" if i % 2 else "glow:E2C6FF", k.place(o, n))
    pen = s.on("torso")
    for q in (-1, 1):                                       # crossed front of the robe, gold edged
        line = [sh.BODY.on(x * q, y, .016 + .004 * (q > 0)) for x, y in ((.130, .690), (.075, .56), (.0, .42), (-.085, .28), (-.130, .19))]
        pen.add(vm.ribbon([p for p, n in line], [n for p, n in line], .036, .012), PALE + "n")
    p, n = sh.BODY.on(0, .42, .026)
    pen.add(my.star(.060, .34, 4, .3), "glow:FFE39A", k.place(p, n))
    for q, name in ((1, "arm_l"), (-1, "arm_r")):           # shoulders: a crescent of gold over cloth
        arm = s.on(name)
        cap = [[Vector((q * (.010 + math.sin(math.radians(e)) * .110), .020 + math.cos(math.radians(e)) * .088, math.sin(math.radians(a)) * .150 * math.sin(math.radians(45 + e * .5)))) for e in (0, 30, 60, 90)] for a in range(-80, 81, 20)]
        my.plain(arm, c.sheet(cap, .016), "C274EC", bright=True, ink=True)
        arm.add(vm.tube([g[-1] for g in cap], .010, 5), PALE + "n")
        arm.add(my.star(.034), "glow:FFE9B0", tr(q * .112, .060, 0) @ rot(y=90 * q) @ rot(x=-30))
    arm = s.on("arm_l")                                      # the hanging sleeve
    rings = []
    for r, y, drop_ in ((.088, -.12, 0), (.105, -.24, .02), (.130, -.36, .07), (.150, -.44, .15)):
        rings.append([Vector((math.cos(2 * math.pi * i / 16) * r * .85, y - drop_ * (.5 - .5 * math.sin(2 * math.pi * i / 16)), math.sin(2 * math.pi * i / 16) * r)) for i in range(17)])
    out, lining = k.shell([[r[16 - i] for r in rings] for i in range(17)], .010)
    my.plain(arm, out, lambda co: f.blend(f.rgb("6A2A92"), f.rgb("CE8CF0"), smoothstep(-.55, -.12, co[1])), bright=True, ink=True)
    arm.add(lining, "1C0F40")
    arm.add(vm.tube(rings[-1], .009, 4), PALE + "n")


def scissors(b, s, form):
    """Two halves on one screw: `_blade_a` leans to the edge side when open."""
    steel = {1: SILVER, 2: "F0EAFF", 3: "FFD15A"}[form]
    spine = {1: SILVER_D, 2: "A98AD8", 3: "C98A24"}[form]
    ring_c = {1: "3A3148", 2: "7A48B0", 3: "FFE6A2"}[form]
    n, ln, wide = 9, .665, .135
    for q, name in ((1, "_blade_a"), (-1, "_blade_b")):
        pen = s.on(name)
        x = .0085 * q                                       # each half on its own side of the screw
        plate_, lit = [], []
        for i in range(n + 1):
            t = i / n
            y = lerp(-.030, ln, t)
            inner = -.016 * q                               # the cutting edge, almost straight
            w = wide * (1 - t) ** .55 * (1 - .15 * (1 - t)) + .004
            outer = inner + q * w
            cut = inner + q * w * .24
            h = .0085
            plate_.append([Vector((x - h, y, cut)), Vector((x - h, y, outer - q * w * .16)), Vector((x, y, outer)), Vector((x + h, y, outer - q * w * .16)), Vector((x + h, y, cut))])
            lit.append([Vector((x - h, y, cut)), Vector((x + h, y, cut)), Vector((x, y, inner))])
        bm = my.skinned(plate_)
        a, d = f.rgb(steel), f.rgb(spine)
        my.plain(pen, bm, lambda co: f.blend(a, d, smoothstep(.060, .115, abs(co[2]))), flat=True, bright=True, ink=True)
        pen.add(my.skinned(lit), EDGE)
        # A line of thread light let into the flat, longer with each form.
        groove = [Vector((x + q * .0095, lerp(.05, ln * (.45 + .15 * form), t), q * (.022 - .012 * t))) for t in (0, .5, 1)]
        pen.add(vm.tube(groove, .0085, 4), EDGE)
        # The shank and the finger ring, across the screw on the other side.
        r = .080 if q > 0 else .088
        end = Vector((x, -.225, -q * .135))
        shank = f.spline([Vector((x, -.01, 0)), Vector((x, -.075, -q * .030)), Vector((x, -.150, -q * .080)), Vector((x, end.y + r * .72, end.z + q * r * .55))], 3)
        my.plain(pen, vm.tube(shank, .020, 7, [.027, .025, .022, .020, .019, .018, .018, .018, .018, .018][:len(shank)]), steel, bright=True, ink=True)
        pen.add(vm.moved(vm.torus(r, .017, 18, 6), tr(*end) @ rot(z=90)), ring_c)
        if form == 3:                                       # rays round the ring
            for i in range(7):
                d_ = Vector((0, -math.sin(math.radians(30 * i)) * .9 - .1, q * math.cos(math.radians(30 * i))))
                d_.normalize()
                pen.add(vm.tube([end + d_ * r, end + d_ * (r + .045)], .010, 4, [.010, .001]), "glow:FFE39A")
    pen = s.on("_shears")
    screw = tr(0, .22, 0) @ rot(z=90)
    f.metal(pen, vm.lathe([(.034, -.024), (.036, -.012), (.036, .012), (.034, .024)], 14), GOLD, screw)
    for q in (-1, 1):
        pen.add(vm.ellipsoid(.012, .020, .020, 10, 5), LIT if form < 3 else "glow:FFE39A", tr(.027 * q, .22, 0))
    cuff = s.on("arm_r")
    my.plain(cuff, vm.lathe([(.098, -.270), (.104, -.285), (.094, -.330), (.094, -.390), (.098, -.410), (.088, -.500), (.080, -.545)], 16), {1: "7C5240", 2: "8A56A0", 3: "FFD468"}[form], bright=form == 3, ink=True)
    for y in (-.275, -.505):
        cuff.add(vm.moved(vm.torus(.106 if y > -.4 else .088, .010, 18, 5), tr(0, y, 0)), GOLD)
    # The gloved fist through both rings.
    glove = {1: "5A4038", 2: "6A3C84", 3: "FFC94E"}[form]
    pen.add(vm.ellipsoid(.066, .070, .058, 12, 7), glove, tr(0, -.010, 0))
    for i in range(4):
        pen.add(vm.ellipsoid(.018, .020, .036, 8, 5), glove, tr(-.052, .036 - .032 * i, .024))
    pen.add(vm.lathe([(.070, -.085), (.082, -.080), (.080, -.045), (.062, -.030)], 14), {1: "FFF8EA", 2: "F2E6FF", 3: "FFE6A2"}[form])


def spool(pen, m, r, h, form, col):
    f.metal(pen, vm.lathe([(r * 1.25, -h / 2 - .014), (r * 1.25, -h / 2), (r * .5, -h / 2)], 12, cap1=False), "B98448" if form == 1 else GOLD, m)
    f.metal(pen, vm.lathe([(r * .5, h / 2), (r * 1.25, h / 2), (r * 1.25, h / 2 + .014), (r * .3, h / 2 + .016)], 12), "B98448" if form == 1 else GOLD, m)
    prof = []
    for i in range(9):
        prof.append((r * (1.0 + (.06 if i % 2 else -.03)), lerp(-h / 2, h / 2, i / 8)))
    pen.add(vm.lathe(prof, 12), col, m)


def back(b, s, form):
    pen = s.on("_loom")
    if form < 3:
        cols = ("B45AC8", "F2C64A", "7FD6C8") if form == 1 else (LIT, "glow:E9C8FF", LIT)
        for i, (x, y, r, h) in enumerate(((-.090, -.06, .058, .150), (.090, -.06, .058, .150), (0, .115, .062, .170))):
            spool(pen, tr(x, y, .030) @ (rot(z=90) if i == 2 else rot()), r, h, form, cols[i])
        # The rack that holds them, on two straps.
        body = s.on("torso")
        f.metal(body, k.block(.270, .030, .030, .006), "7C5240" if form == 1 else GOLD, tr(0, .335, -.205), flat=True)
        f.metal(body, k.block(.030, .300, .030, .006), "7C5240" if form == 1 else GOLD, tr(0, .46, -.190), flat=True)
        body.add(vm.tube([(-.140, .310, -.222), (0, .306, -.232), (.140, .310, -.222)], .011, 5), "team")
        return
    # The loom: a gold ring strung like a harp, stars where the threads cross.
    pen.add(vm.moved(vm.torus(.400, .014, 44, 6), rot(x=90)), "FFD15An")
    pen.add(vm.moved(vm.torus(.425, .006, 44, 4), rot(x=90)), "glow:FFE39A")
    n = 12
    pts = [Vector((math.sin(2 * math.pi * i / n) * .398, math.cos(2 * math.pi * i / n) * .398, 0)) for i in range(n)]
    for i in range(n):
        pen.add(vm.tube([pts[i], pts[(i + 5) % n]], .0042, 3), LIT)
        pen.add(my.star(.040 if i % 3 == 0 else .024, .34), "glow:FFE9B0", tr(*pts[i]))
        a = 2 * math.pi * (i + .5) / n
        pen.add(my.star(.020, .4), "glow:FFFFFF", tr(math.sin(a) * .108, math.cos(a) * .108, 0))
        if i % 3 == 0:
            pen.add(k.shard([(-.024, .418, 0), (.024, .418, 0), (0, .495, 0), (0, .430, .012), (0, .430, -.012)], 0), "FFD15An", rot(z=30 * i), flat=True)
    sh_ = s.on("_shuttle")
    sh_.add(vm.ellipsoid(.085, .020, .016, 12, 6), "FFE6A2n")
    sh_.add(vm.ellipsoid(.040, .024, .018, 10, 5), LIT)
    body = s.on("torso")
    f.metal(body, vm.lathe([(.060, 0), (.064, .02), (.030, .10), (.024, .13)], 12), GOLD, tr(0, .50, -.160) @ rot(x=-90))
    body.add(vm.tube([(-.150, .340, -.170), (0, .322, -.200), (.150, .340, -.170)], .012, 5), "team")


def threads(b, s, form):
    paint = {1: "E8D8FFn", 2: LIT, 3: LIT}[form]
    r = .0055 if form == 1 else .0085
    for q, side in ((1, "l"), (-1, "r")):
        a, z = s.on("_thread_" + side), s.on("_thread_" + side + "2")
        a.add(vm.tube(f.spline([Vector(v) for v in ((0, 0, 0), (.030 * q, -.08, -.012), (.004 * q, -.18, .010), (.02 * q, -.26, 0))], 3), r, 4), paint)
        z.add(vm.tube(f.spline([Vector(v) for v in ((0, 0, 0), (.024 * q, -.07, .010), (-.004 * q, -.15, -.008), (.012 * q, -.24, 0))], 3), r, 4), paint)
        tip = tr(.012 * q, -.265, 0)
        if form == 3:
            z.add(my.star(.040, .34), "glow:FFE9B0", tip)
        else:
            my.plain(z, vm.tube([(0, .03, 0), (0, -.05, 0)], .008, 5, [.008, .002]), "FFFFFF", tip, bright=True)
    if form != 2:
        return
    # Lit thread wound round the chest, the arms and the shins.
    pen = s.on("torso")
    line = []
    for i in range(53):
        t = i / 52
        a = 2 * math.pi * 3.2 * t + .8
        y = lerp(.20, .66, t)
        w = lerp(.215, .262, smoothstep(.2, .6, t)) - .05 * smoothstep(.6, .66, y)
        line.append((math.sin(a) * w, y + .030 * math.sin(a + 1.0), math.cos(a) * (w * .78)))
    pen.add(vm.tube(line, .0095, 4), LIT)
    for name, y0, y1, r0, r1, turns in (("arm_l", -.14, -.56, .094, .108, 3.5), ("arm_r", -.10, -.38, .100, .118, 2.5), ("leg_l", -.36, -.84, .112, .118, 3.2), ("leg_r", -.30, -.84, .112, .118, 3.6)):
        n = int(turns * 11)
        s.on(name).add(vm.tube([(math.sin(2 * math.pi * turns * i / n) * lerp(r0, r1, i / n), lerp(y0, y1, i / n), math.cos(2 * math.pi * turns * i / n) * lerp(r0, r1, i / n) + (.010 if "leg" in name else 0)) for i in range(n + 1)], .0080, 4), LIT)


def build(b, form):
    s = Skin(b, __file__, form)
    s.swap = Swap({})                       # every part is painted here
    body(b, s, form)
    mask(b, s, form)
    headwear(b, s, form)
    tape(b, s, form)
    dress(b, s, form)
    back(b, s, form)
    threads(b, s, form)
    scissors(b, s, form)
    s.light("arm_l", (.095, -.47, .0), .07, (0, -90, 0), .03)
