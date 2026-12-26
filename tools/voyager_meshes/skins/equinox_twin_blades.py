"""Twin Blades (Flagship): Equinox as two duelists who share one body.

Form 1, One Duelist: pale kimono and hakama, a plain white mask under a straw
hat, one blade out and its sheath at the hip.
Form 2, The Twin: the hat is gone, ink has run down the left side and the ink
twin has stepped out behind.
Form 3, Two Halves: split down the middle, white on the right, ink on the
left: robe, horned mask, hair and the brush circle at their back.
"""

import math

import vm
from mathutils import noise
from skinkit import Skin, Swap
from skins import _looking_glass as g
from vm import Vector, lerp, rot, smoothstep, tr
from voyagers import o6kit as k

INK, INK_HI, WASH = "191430", "4A3F78", "6B5FA0"
PAPER, PAPER_LOW, GRAY = "FBF8F0", "C9C8D6", "8F93AE"
BLOOD = "C9A85A"
# Armor, belt, tails, weights, shoulder and shin plates, yoke, old face.
OFF = list(range(2, 21)) + list(range(23, 60)) + list(range(61, 66)) + list(range(69, 77)) + list(range(78, 83)) + list(range(86, 116)) + list(range(117, 128)) + list(range(129, 136)) + list(range(138, 151)) + list(range(152, 159)) + list(range(198, 251)) + list(range(253, 259)) + list(range(265, 271)) + list(range(276, 284)) + list(range(286, 294))


def side_color(form, s):
    """(low, high) cloth colors of a side: 1 is their left."""
    if form == 1:
        return ("9DA5C6", "D7DBEA")
    if form == 3:
        return (INK, INK_HI) if s > 0 else (PAPER_LOW, PAPER)
    return ("AEB4D0", "ECEBF2")


def cloth(form, s, y0, y1, spill=None):
    """Paint for one half: its own color, and in form 2 the ink run over it."""
    lo, hi = side_color(form, s)

    def fn(co):
        c = g.mix(lo, hi, smoothstep(y0, y1, co.y))
        if form == 2 and spill:
            n = noise.noise(Vector((co.x * 9, co.y * 3, co.z * 9 + 3)))
            t = smoothstep(-.03, .03, co.x - spill(co.y) + .09 * n)
            c = g.mix(c, g.mix(INK, INK_HI, smoothstep(y0, y1, co.y) * .7), t)
        return c
    return fn


def build(b, form):
    s = Skin(b, __file__, form)
    s.swap = Swap({})
    body(s, form)
    robe(s, form)
    sleeves(s, form)
    sash(s, form)
    face(s, form)
    if form < 3:
        scabbard(s)
    if form == 1:
        hat(s)
    if form == 2:
        scarf(s)
        twin(s)
    if form == 3:
        hair(s)
        enso(s)


def body(s, form):
    left, right = (INK_HI, PAPER_LOW) if form == 3 else (("3A315E", "C3C6DA") if form == 2 else ("8E95B4", "8E95B4"))
    special = {}
    for i in (21, 22, 60, 116, 264, 274, 275):
        special[i] = left
    for i in (0, 1, 77, 137, 252, 262, 263):
        special[i] = right
    for i in (66, 67, 68):
        special[i] = "F2F0EA" if form == 1 else INK
    for i in (83, 84, 85):
        special[i] = "F2F0EA"
    special[136] = "2A2342" if form > 1 else "D9D6DE"
    special[159] = "FFFFFF" if form == 3 else "D9D6DE"
    for i in list(range(163, 170)) + list(range(171, 182)):    # the white sword's hilt
        special[i] = "E9E4D6" if form == 3 else "3B3A4C"
    for i in list(range(187, 194)) + list(range(195, 198)):
        special[i] = INK_HI if form > 1 else "3B3A4C"
    for i in (161, 162):
        special[i] = "FFFFFFb"
    for i in (183, 184):
        special[i] = "8C7FC0" if form > 1 else "A8ACC4m"
    special[182] = INK if form > 1 else "D3D9EAm"
    s.body(drop=OFF, change=g.repaint("D7DBEA", "9DA5C6", "3B3A4C", "A8ACC4", special=special))


TOP = [(.755, .105, .10), (.715, .215, .155), (.62, .262, .195), (.46, .248, .19), (.28, .212, .172), (.05, .225, .18)]


def robe(s, form):
    t = s.on("torso")
    top = g.Gown(TOP, folds=2, deep=0)
    run = lambda y: .02 - .16 * smoothstep(.2, .8, y)
    for q, a in ((1, 0), (-1, 180)):
        out, lin = top.cloth(a, a + 180, cols=18, rows=9)
        g.put(t, out, cloth(form, q, .0, .75, run), "rgb:FFFFFF+ink")
        g.put(t, lin, "3B3A4C")
    # The collar, crossed left over right.
    for q, wide in ((-1, .0), (1, .006)):
        pts = []
        for i in range(8):
            u = i / 7
            a, f = lerp(150, -28, u) * q, lerp(.05, .80, max(u - .25, 0) / .75)
            pts.append(top.at(a % 360, f, .018 + wide))
        col = {1: "FFFFFF", 2: "FFFFFF" if q < 0 else INK_HI, 3: INK if q < 0 else PAPER}[form]
        t.add(vm.tube(g.smooth(pts, 2), .025, 6), col)
    # Hakama: deep pleats to the ankle.
    pen = s.on("hips", g.gown_rule(s.b, .02, -.5, .85))
    skirt = g.Gown([(.12, .212, .172), (-.04, .245, .21), (-.36, .315, .29), (-.86, .395, .375)], folds=14, deep=.075)
    frayed = (lambda u: 1 - .13 * abs(math.sin(u * 23) * math.sin(u * 9 + 1))) if form == 3 else None
    for q, a in ((1, 0), (-1, 180)):
        out, lin = skirt.cloth(a, a + 180, cols=28, rows=6, hem=frayed)
        g.put(pen, out, cloth(form, q, -.9, .1, lambda y: .12 + .25 * smoothstep(-.2, -.8, y)) if form == 2 else (g.fade("6E77A0", "B9BFD8", -.9, .1) if form == 1 else cloth(form, q, -.9, .1)), "rgb:FFFFFF+ink")
        g.put(pen, lin, "2A2740")
    pen.add(skirt.strip(.79, .835), "team")
    if form == 3:       # brush strokes crossing over: ink on the white, white on the ink
        for q, col in ((-1, INK), (1, "FFFFFF")):
            for a0, a1, t0, t1, r in ((30, 75, .30, .62, .020), (95, 140, .24, .55, .016), (45, 20, .55, .74, .013)):
                pts = [skirt.at((q * lerp(a0, a1, i / 8)) % 360, lerp(t0, t1, i / 8), .014) for i in range(9)]
                pen.add(vm.tube(pts, r, 5, [r * (1 - .8 * i / 8) for i in range(9)]), col + "n")


def sleeves(s, form):
    for q, node in ((1, "arm_l"), (-1, "arm_r")):
        pen = s.on(node)
        wide = 1.28 if form == 3 else 1.0
        sl = g.Gown([(.118, .004, .004), (.112, .060, .075), (.075, .105, .115), (-.10, .118, .130), (-.44, .150 * wide, .185 * wide)], folds=5, deep=.05)
        hem = (lambda u: 1 - .10 * abs(math.sin(u * 17))) if form == 3 else None
        out, lin = sl.cloth(cols=20, rows=6, hem=hem)
        lo, hi = side_color(form, q)
        paint = g.fade(lo, hi, -.45, .1)
        if form == 2:
            paint = g.fade(INK, INK_HI, -.45, .1) if q > 0 else (lambda co: g.mix(g.mix(lo, hi, smoothstep(-.45, .1, co.y)), INK, smoothstep(-.33, -.42, co.y + .05 * noise.noise(co * 16))))
        g.put(pen, out, paint, "rgb:FFFFFF+ink")
        g.put(pen, lin, {1: "F2F0EA", 2: "2A2342", 3: PAPER if q > 0 else INK}[form])
        pen.add(sl.strip(.60, .66), "team")


def sash(s, form):
    pen = s.on("hips")
    belt = g.Gown([(.185, .216, .176), (.02, .232, .192)], folds=2, deep=0)
    col = {1: "2F3350", 2: INK, 3: "F4EFE2"}[form]
    g.put(pen, belt.cloth(cols=24, rows=2, lift=.012, thick=.02)[0], col, "rgb:FFFFFF+ink")
    pen.add(belt.strip(.36, .62, lift=.018), "team")
    pen.add(vm.moved(vm.rbox(.15, .13, .06, .25, 2), tr(0, .105, -.205)), col)
    for q, node in ((1, "_sash_l"), (-1, "_sash_r")):
        w = s.on(node, like="hips")
        f = lambda u, v, q=q: Vector((q * (.045 + .05 * v) + (u - .5) * .085, .09 - .52 * v, -.225 - .13 * v - .015 * math.sin(v * 6)))
        out, lin = g.sheet(f, 2, 7, .010)
        c = {1: ("2F3350", "4A5078"), 2: (INK, INK_HI), 3: (INK, INK_HI) if q > 0 else (PAPER, PAPER)}[form]
        g.put(w, out, g.fade(c[1], c[0], -.4, .1), "rgb:FFFFFF+ink")
        g.put(w, lin, c[0])
        w.add(g.band_on(f, 0, 1, .82, .88, 2), "team")


def face(s, form):
    """The mask over the sealed helm: one calm face, one that is running, two."""
    pen = s.on("head")
    r = (.150, .178, .168)

    def on(yaw, pitch, lift=0.0):
        a, p = math.radians(yaw), math.radians(pitch)
        chin = 1 - .22 * smoothstep(-10, -65, pitch)
        return Vector(((r[0] + lift) * math.sin(a) * math.cos(p) * chin, (r[1] + lift) * math.sin(p) + .005, (r[2] + lift) * math.cos(a) * math.cos(p)))
    for q in (1, -1):
        out, lin = g.sheet(lambda u, v, q=q: on(q * 78 * u, lerp(62, -66, v)), 8, 12, .014)
        if form == 1:
            paint = g.fade("DAD8E0", "FFFFFF", -.18, .02)
        elif form == 2:
            paint = lambda co: g.mix("FFFFFF", INK, smoothstep(.02, .05, co.x + .035 * noise.noise(co * 22) - .02 * co.y / .1))
        else:
            paint = g.fade(INK, INK_HI, -.18, .16) if q > 0 else g.fade("D8D6E2", "FFFFFF", -.18, .02)
        g.put(pen, out, paint, "rgb:FFFFFF+ink")
        g.put(pen, lin, "221E34")
        # Eyes: closed lines, then one opens, then both burn.
        dark = q > 0 and form > 1
        lit = form == 3 or dark
        up = 9 if form == 3 else 2
        lid = [on(q * a, 4 + up * (a - 12) / 36 - 5 * math.sin(math.pi * (a - 12) / 36) * (1 if not lit else -.5), .006) for a in range(12, 49, 6)]
        pen.add(vm.tube(lid, .0095 if lit else .006, 5, [.003] + [.0095 if lit else .006] * (len(lid) - 2) + [.002]), ("D9CCFFg" if dark else "FFFFFFg") if lit and (dark or form < 3) else ("1B1630n" if form < 3 or q > 0 else "2A2342n"))
        if form == 3 and q < 0:
            pen.add(vm.tube([on(q * a, 3 + 9 * (a - 16) / 26, .014) for a in range(16, 43, 6)], .0055, 5), "FFE9B0g")
        brow = [on(q * a, 21 + (10 if form == 3 else 2) * (a - 14) / 26, .005) for a in range(14, 41, 8)]
        pen.add(vm.tube(brow, .010 if form == 3 else .007, 5, [.004, .010, .009, .003] if form == 3 else [.003, .008, .007, .002]), ("CFC6F0n" if q > 0 else "2A2342n") if form == 3 else "4A4560n")
        cheek = [on(q * a, p, .004) for a, p in ((34, -14), (40, -24), (34, -34))]
        if form == 3:
            pen.add(vm.tube(cheek, .006, 4, [.002, .006, .001]), "CFC6F0n" if q > 0 else "2A2342n")
            # A horn on each brow, swept up and back.
            horn = [on(q * 28, 50), on(q * 33, 56, .055), on(q * 40, 66, .115), on(q * 34, 76, .165)]
            pen.add(vm.tube(g.smooth(horn, 3), .024, 7, [.026, .025, .024, .022, .020, .017, .014, .010, .006, .002]), INK if q > 0 else "FFFFFF")
            pen.add(vm.moved(vm.torus(.026, .007, 12, 5), k.place(horn[1], horn[1] - horn[0]) @ rot(90, 0, 0)), BLOOD + "m")
    mouth = [on(a, -34 - (3 if form == 3 else 0) * math.cos(math.radians(a * 4)), .004) for a in range(-14, 15, 7)]
    pen.add(vm.tube(mouth, .005, 4, [.002, .005, .006, .005, .002]), "7A4A5E" if form == 1 else "4A3F78")
    if form > 1:
        pen.add(vm.tube([on(0, p, .010) for p in range(66, 90, 6)] + [Vector((0, .165, -.05)), Vector((0, .10, -.135))], .012, 5), "team")
    else:
        pen.add(vm.moved(vm.torus(.012, .005, 8, 4), tr(*on(0, 40, .004)) @ rot(65, 0, 0)), BLOOD + "m")


def hat(s):
    pen = s.on("_hat", like="head")
    n = 28
    out = vm.lathe([(.335, .095), (.345, .105), (.27, .155), (.17, .215), (.07, .258), (.001, .268)], n)
    under = vm.lathe([(.001, .20), (.10, .185), (.25, .135), (.33, .096)], n)
    lines = lambda co: g.mix("C9B48C", "F0E4C4", .5 + .5 * math.cos(math.atan2(co.z, co.x) * 14)) if co.y > 0 else g.rgb("C9B48C")
    g.put(pen, out, lines, "rgb:FFFFFF+ink")
    pen.add(under, "6E5C40n")
    for r, y in ((.325, .118), (.245, .172), (.145, .228)):
        pen.add(vm.moved(vm.torus(r, .006, n, 4), tr(0, y, 0)), "8E774E")
    pen.add(vm.moved(vm.torus(.343, .011, n, 5), tr(0, .101, 0)), "team")
    for q in (-1, 1):
        pen.add(vm.tube([(q * .16, .14, .02), (q * .150, -.02, .06), (q * .09, -.15, .10), (0, -.185, .115)], .007, 4), "2F3350")


def scabbard(s):
    pen = s.on("_scabbard", like="hips")
    a, z = Vector((.235, .11, .14)), Vector((.33, -.26, -.52))
    line = [a.lerp(z, i / 6) + Vector((0, .05 * math.sin(math.pi * i / 6), 0)) for i in range(7)]
    pen.add(vm.tube(line, .026, 8, [.030, .028, .027, .026, .025, .024, .020]), "221E34")
    for i, col in ((0, BLOOD + "m"), (2, "team"), (6, BLOOD + "m")):
        d = (line[min(i + 1, 6)] - line[max(i - 1, 0)]).normalized()
        pen.add(vm.moved(vm.cylinder(.033, .033, .035, 10), k.place(line[i], d) @ rot(90, 0, 0)), col)


def scarf(s):
    """Ink that was a scarf: two long tails off the left of the neck."""
    t = s.on("torso")
    t.add(vm.moved(vm.torus(.120, .038, 20, 7), tr(0, .755, .0) @ rot(6, 0, -5) @ vm.scl(1, 1, .95)), INK)
    pen = s.on("_hair_l", like="torso")
    for x, ln, w, out_ in ((.06, .92, .15, .30), (.15, .66, .12, .22)):
        f = lambda u, v, x=x, ln=ln, w=w, o=out_: Vector((x + .10 * v + (u - .5) * w * (1.1 - .75 * v) + .025 * math.sin(v * 7), .76 - ln * v, -.15 - o * v ** .8 - .03 * math.sin(v * 8)))
        out, lin = g.sheet(f, 3, 10, .010)
        g.put(pen, out, g.fade(WASH, INK, -.2, .6), "rgb:FFFFFF+ink")
        g.put(pen, lin, INK)
        pen.add(g.band_on(f, 0, 1, .60, .65, 3), "team")
    # Drops that have not landed.
    for x, y, z, r in ((.33, .40, -.32, .020), (.37, .22, -.36, .014), (.30, .02, -.40, .017)):
        pen.add(vm.moved(vm.ellipsoid(r, r * 1.4, r, 8, 6), tr(x, y, z)), INK)


def twin(s):
    """The ink twin: thin, dark and see-through, close behind."""
    ghost = "ghost:2A1E60"
    pen = s.on("_twin")
    robe_ = g.Gown([(1.70, .07, .06), (1.64, .19, .10), (1.40, .185, .11), (1.10, .15, .10), (.80, .20, .15), (.40, .25, .19), (.10, .29, .22)], folds=7, deep=.05)
    out, _ = robe_.cloth(cols=22, rows=9, thick=.006, hem=lambda u: 1 - .12 * abs(math.sin(u * 19)))
    pen.add(out, ghost)
    pen.add(vm.moved(vm.ellipsoid(.115, .145, .125, 14, 9), tr(0, 1.83, .01)), ghost)
    for q in (-1, 1):       # its eyes, the one thing that is white
        pen.add(vm.tube([(q * .025, 1.84, .137), (q * .055, 1.852, .125), (q * .08, 1.868, .108)], .008, 4, [.003, .008, .002]), "FFFFFFg")
        pen.add(vm.tube([(q * .05, 1.94, 0), (q * .085, 2.02, -.01), (q * .075, 2.09, -.03)], .018, 5, [.020, .013, .002]), INK_HI)
        arm = s.on("_twin_arm_l" if q > 0 else "_twin_arm_r")
        sl = g.Gown([(.06, .05, .05), (-.10, .075, .075), (-.42, .115, .13)], folds=4, deep=.06)
        arm.add(sl.cloth(cols=12, rows=4, thick=.006)[0], ghost)
        arm.add(vm.moved(vm.ellipsoid(.035, .05, .035, 8, 6), tr(0, -.47, .01)), INK_HI)
        m = tr(0, -.48, .02) @ rot(62, 0, 0)
        arm.add(vm.moved(vm.slab([(-.018, .06), (.018, .06), (.018, .62), (-.004, .72), (-.018, .66)], .010, .002, 1), m), "2E2650")
        arm.add(vm.moved(vm.tube([(.021, .06, 0), (.021, .62, 0), (-.004, .72, 0)], .0045, 4), m), "D9CCFFg")
        arm.add(vm.moved(vm.cylinder(.040, .040, .012, 10), m @ tr(0, .05, 0)), INK_HI)
    pen.add(robe_.strip(.77, .79, 0, 360, .004, .004), "team")


def hair(s):
    for q, node in ((1, "_hair_l"), (-1, "_hair_r")):
        pen = s.on(node, like="torso")
        lo, hi = (INK_HI, INK) if q > 0 else ("D9D8E6", "FFFFFF")
        for i, (x, ln, w, back) in enumerate(((.045, .98, .10, .30), (.105, .82, .085, .26), (.155, .60, .07, .20))):
            f = lambda u, v, x=x, ln=ln, w=w, bk=back, i=i: Vector((q * (x + (.05 + .05 * i) * v + (u - .5) * w * (1.15 - 1.05 * v) + .03 * math.sin(v * 6 + i)), .80 - ln * v, -.13 - bk * v ** .7 - .03 * math.sin(v * 7 + i)))
            out, lin = g.sheet(f, 3, 10, .014)
            g.put(pen, out, g.fade(lo, hi, -.1, .7), "rgb:FFFFFF+ink")
            g.put(pen, lin, hi)
        pen.add(g.band_on(lambda u, v: Vector((q * (.01 + .19 * u), .52 - v, -.29 - .03 * math.sin(u * 3))), 0, 1, 0, .035, 4, lift=.02), "team")
    # The top of the hair, over the helm.
    h = s.on("head")
    for q, c in ((1, INK), (-1, "FFFFFF")):
        out, _ = g.sheet(lambda u, v, q=q: Vector((q * math.sin(math.radians(88 * u)) * .152 * math.sin(math.radians(20 + 75 * v)), .015 + .165 * math.cos(math.radians(20 + 75 * v) * 1.0) - .10 * v * v, -.165 * math.cos(math.radians(88 * u)) * math.sin(math.radians(20 + 75 * v)) - .01)), 5, 5, .012)
        g.put(h, out, c, "rgb:FFFFFF+ink")


def enso(s):
    """One brush stroke round, half paper white and half ink."""
    pen = s.on("_enso")
    R = .46
    for q, col, edge in ((-1, "FFFFFFb", None), (1, INK, "8C7FC0g")):
        for r, w, a0, a1, z in ((R, .034, 3, 172, 0), (R - .045, .013, 14, 150, -.012), (R + .042, .010, 30, 176, .010)):
            n = 18
            pts = [(q * r * (1 + .03 * math.sin(i * .5)) * math.sin(math.radians(lerp(a0, a1, i / n))), r * math.cos(math.radians(lerp(a0, a1, i / n))) * (1 + .02 * math.sin(i)), z) for i in range(n + 1)]
            pen.add(vm.moved(vm.tube(pts, w, 6, [w * (.35 + .65 * math.sin(math.pi * min(1, (i + 2) / n) ** (.6)) + .12 * math.sin(i * 2.4)) for i in range(n + 1)]), vm.scl(1, 1, .5)), col)
        if edge:
            pen.add(vm.tube([(q * (R + .058) * math.sin(math.radians(a)), (R + .058) * math.cos(math.radians(a)), 0) for a in range(20, 161, 10)], .005, 4), edge)
    pen.add(vm.moved(vm.torus(R - .085, .009, 36, 4), rot(90, 0, 0)), "team")
