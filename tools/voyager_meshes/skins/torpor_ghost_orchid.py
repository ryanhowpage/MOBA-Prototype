"""Ghost Orchid (Deep Space): Torpor.

Four huge pale petals for wings, frilled at the margin, with violet veins and
gold freckles (`_wing_f`/`_tip_f`, `_wing_h`/`_tip_h`), the lower pair drawn
out into the flower's two long twisted ribbons. A slender body of green-gray
bark, a ruff of roots and white blossoms, curled tendrils for antennae
(`_ant_l`, `_ant_r`), a skirt of hanging roots (`_skirt`) and a dew drop held
where the vault key was (`_key`).
"""

import math

import vm
from skinkit import Skin
from skins import _night_wings as nw, _plumage as pl, _sails as sl
from vm import Vector, lerp, rot, scl, smoothstep, tr
from voyagers import o6kit as k

PALE, IVORY, LEAFY = "FFFDF4", "F3EFDC", "CFDCB2"
VIOLET, VEIN, BLUSH = "8A5CB8", "9C74C6", "D9C2EC"
GOLD, FRECKLE, LIT = "E9B64A", "D8962E", "FFE08Ag"
BARK, BARK_HI, BARK_D = "7D8C68", "B9C79C", "55624A"
ROOT, ROOT_HI = "93A07C", "EEF3D8"

FORE = [(.01, .10), (.16, .50), (.36, .92), (.64, 1.13), (.92, 1.08), (1.08, .84), (1.08, .52), (.90, .24), (.62, .04), (.30, -.05), (.0, -.05)]
HIND = [(.03, .04), (.30, .12), (.60, .08), (.78, -.10), (.80, -.36), (.66, -.60), (.50, -.70), (.32, -.62), (.12, -.38), (.0, -.06)]


def petals(s):
    for i, side, kind, pen in sl.each(s):
        w = sl.Sail(FORE if kind == 0 else HIND, cup=.13, scallop=.035, frill=.030, waves=6 if kind == 0 else 5, thick=.012)
        a = [nw.hexes(c) for c in (LEAFY, BLUSH, PALE, "FFF6DE")]

        def paint(u, v, w=w, a=a):
            c = nw.mix(a[0], a[1], smoothstep(.06, .30, v))
            c = nw.mix(c, a[2], smoothstep(.28, .62, v))
            c = nw.mix(c, a[3], smoothstep(.86, 1.0, v))
            stripe = max(0, math.cos(u * 2 * math.pi * 8)) ** 6 * smoothstep(.95, .35, v) * .40
            return nw.mix(c, nw.hexes(VIOLET), stripe)
        w.build(pen, side, tr(), paint, [.03, .16, .32, .50, .68, .85, 1.0], 31 if kind == 0 else 26)
        # Violet veins that fork toward the margin.
        for u in ((.10, .20, .32, .44, .56, .68, .80, .91) if kind == 0 else (.12, .26, .40, .54, .68, .82)):
            w.vein(u, .05, .86, .0072, VEIN + "n", 3)
        # Gold freckles, thickest near the heart.
        n = 15 if kind == 0 else 10
        for j in range(n):
            q = pl.noise(j, 3 + kind)
            u, v = (j + .5) / n * .84 + .07, .20 + .34 * q
            w.disc(u, v, 0, .021 - .013 * (v - .20) / .34, FRECKLE + "n", lift=.004, n=6)
        w.rimmed(.0085, IVORY, 36, 4)
        w.strip(.835, .862, .20, .74, "team", 18, lift=.007)
        if kind == 1:       # the long twisted ribbon
            line = [(.50, -.66), (.55, -.80), (.50, -.92), (.57, -1.02), (.68, -1.05), (.74, -.98)]
            pts = [Vector((x, y, w.z(.5, -.7) - .02 * q)) for q, (x, y) in enumerate(line)]
            from skins import _silk as sk
            pen.add(vm.moved(sk.streamer(pts, (.55, 0, .84), [.110, .076, .056, .046, .036, .012], .010), vm.scl(side, 1, 1)), k.fade("FFFDF4", "E6D2F2", -.70, -1.05, 1))
        # Moss-green sepal over the joint.
        for q, (g, ln) in enumerate(((74, .24), (40, .27), (6, .24)) if kind == 0 else ((-8, .20), (-42, .24), (-76, .20))):
            for z in (1, -1):
                bm = nw.feather(ln, .092, nw.BROAD, -.02, .10)
                nw.soft(pen, bm, nw.plume(ln, BARK, LEAFY), vm.scl(side, 1, 1) @ tr(0, 0, .014 * z) @ rot(z=g + 90) @ (rot(y=180) if z < 0 else rot()), (0, 0, 0))


def head(s):
    h = s.on("head")
    # A hood of sepals behind the face: one tall, two to each side.
    for a, ln, wd, lean in ((0, .285, .165, -20), (46, .235, .125, -16), (-46, .235, .125, -16), (92, .175, .100, -8), (-92, .175, .100, -8)):
        m = tr(0, .045, -.060) @ rot(z=a) @ rot(x=lean) @ tr(0, .055, 0) @ rot(z=180)
        rows = [.35, .7]
        c0, c1, c2 = (nw.hexes(x) for x in (LEAFY, PALE, VIOLET))

        def fn(co, ln=ln, wd=wd):
            t = -co[1] / ln
            c = nw.mix(c0, c1, smoothstep(.05, .45, t))
            return tuple(nw.mix(c, c2, .55 if abs(co[0]) < .003 else 0))
        h.add(nw.feather(ln, wd, nw.BROAD, .035, -.10, .05, .008, rows=rows), fn, m)
    # The lip under her eyes, freckled.
    h.add(nw.feather(.105, .095, nw.BROAD, .030, -.14, .06, .007), k.fade("FFFDF4", "F0D79A", -.02, -.10, 1), tr(0, -.020, .138) @ rot(x=-26))
    for x, y in ((-.016, -.045), (.014, -.058), (-.004, -.075)):
        h.add(vm.ellipsoid(.006, .006, .004, 6, 4), FRECKLE + "n", tr(x, y - .012, .160 + (-.012 - y) * .28))
    # Tendrils that end in a curl, a grain of pollen at the heart.
    for name, side in (("_ant_l", 1), ("_ant_r", -1)):
        p = s.on(name)
        line = [(0, -.02, -.01), (.045, .13, .070), (.120, .275, .110), (.235, .385, .105)]
        cx, cy, r0 = .300, .345, .085
        line += [(cx + r0 * f * math.cos(math.radians(g)), cy + r0 * f * math.sin(math.radians(g)), .095 - .004 * q) for q, (g, f) in enumerate(((110, 1.0), (55, .96), (0, .88), (-55, .78), (-110, .66), (-165, .54), (-220, .42), (-275, .30)))]
        sl.tendril(p, [(x * side, y, z) for x, y, z in line], .0150, k.fade(BARK, "D9E8B4", 0, .40, 1), 6, .42)
        p.add(vm.ellipsoid(.017, .017, .015, 9, 6), LIT, tr((cx + .004) * side, cy + .004, .068))
        # A side shoot and two leaves.
        sl.tendril(p, [(x * side, y, z) for x, y, z in ((.085, .215, .098), (.060, .290, .125), (.090, .345, .130), (.122, .330, .124), (.112, .300, .120))], .0085, "C4D49C", 5, .4)
        for y, x, g, ln in ((.150, .055, 128, .105), (.270, .118, 40, .090)):
            nw.soft(p, nw.feather(ln, .042, nw.BROAD, .012, .1, thick=.004), nw.plume(ln, BARK, "CFE09E"), tr(x * side, y, .085) @ rot(z=(g + 90) if side > 0 else (270 - g)), (0, 0, 0))


def ruff(s):
    t = s.on("torso")
    q = 0
    # Roots: they leave the neck, arch out over the shoulders and hang.
    for ring, (y, n, out, drop) in enumerate(((.655, 12, .285, .30), (.600, 10, .235, .40))):
        for i in range(n):
            q += 1
            r = pl.noise(q, 6)
            a = math.radians(360 / n * (i + .5 * ring) + 9 * (r - .5))
            if ring and math.cos(a) > .80:
                continue
            d, o, l = Vector((math.sin(a), 0, math.cos(a) * .88)), out * (.86 + .28 * r), drop * (.75 + .5 * r)
            line = [d * .085 + Vector((0, y, 0)), d * (o * .62) + Vector((0, y + .035, 0)), d * o + Vector((0, y - .070, 0)), d * (o * 1.02) + Vector((.018 * math.sin(q * 2.1), y - l * .62, 0)), d * (o * .90) + Vector((-.022 * math.sin(q * 2.1), y - l, 0))]
            sl.tendril(t, line, .019, k.fade(ROOT_HI, ROOT, .20, .60, 1), 4, .30, q % 3 == 0)
    # White blossoms among them.
    for i, (a, y, r, o) in enumerate(((-28, .565, .082, .262), (30, .600, .092, .262), (82, .640, .088, .268), (-80, .625, .094, .272), (134, .650, .086, .262), (-134, .655, .090, .262), (2, .690, .066, .215), (58, .500, .062, .286), (-56, .485, .066, .286))):
        g = math.radians(a)
        d = Vector((math.sin(g), 0, math.cos(g) * .9))
        m = k.place(d * o + Vector((0, y, 0)), d + Vector((0, .55, 0))) @ rot(z=40 * i)
        pl.petal_flower(t, m, r, ("E9DDF2", PALE), LIT if i % 2 else GOLD + "n", 5, .28)
    # A soft collar of moss under the roots.
    t.add(vm.loft([(.520, .165, .145, 2.1), (.580, .190, .170, 2.1), (.640, .160, .145, 2.1), (.690, .098, .098, 2.0)], 18, cap0=None, cap1=None), k.fade(BARK_D, BARK, .50, .68, 1))


def trunk(s):
    t = s.on("torso")
    # Ridges of bark winding up the waist.
    for i in range(7):
        a0 = 360 / 7 * i
        line = []
        for j in range(5):
            y = lerp(-.02, .50, j / 4)
            g = math.radians(a0 + 34 * j / 4 + 6 * math.sin(i * 2 + j))
            rr = lerp(.128, .196, smoothstep(0, .45, y))
            line.append((math.sin(g) * rr, y, math.cos(g) * rr * .90))
        sl.tendril(t, line, .0130, k.fade(BARK, "C3CFA6" if i % 2 else BARK_HI, 0, .4, 1), 4, .7, False)


def skirt(s):
    p = s.on("_skirt", like="torso")
    q = 0
    for ring, (n, l0, r0, r1) in enumerate(((12, .56, .135, .235), (9, .74, .115, .170))):
        for i in range(n):
            q += 1
            r = pl.noise(q, 9)
            a = math.radians(360 / n * (i + .5 * ring) + 8 * (r - .5))
            d = Vector((math.sin(a), 0, math.cos(a)))
            ln = l0 * (.80 + .36 * r) * (.80 if abs(a % (2 * math.pi) - math.pi) > 2.4 else 1.0)
            w = .030 * math.sin(q * 1.9)
            sidew = Vector((d.z, 0, -d.x))
            line = [d * r0 + Vector((0, .11, 0)), d * (r1 * .92) + Vector((0, .02, 0)), d * r1 + sidew * w + Vector((0, .07 - ln * .45, 0)), d * (r1 * 1.04) - sidew * w + Vector((0, .07 - ln * .78, 0)), d * (r1 * .98) + sidew * w * .6 + Vector((0, .07 - ln, 0))]
            sl.tendril(p, line, .0175, k.fade(ROOT_HI, ROOT, -.50, .0, 1), 4, .22, q % 3 == 0)
    # Leaves over the waist, and small drops of light at a few root tips.
    for i in range(9):
        a = 360 / 9 * i + 12
        m = tr(math.sin(math.radians(a)) * .125, .125, math.cos(math.radians(a)) * .118) @ rot(y=a) @ rot(x=-34 - 8 * (i % 2))
        nw.soft(p, nw.feather(.200, .092, nw.BROAD, .035, .12), nw.plume(.200, BARK, "D3E0AE", "EDF4CF"), m)
    s.band("_skirt", (0, .030, 0), .148, squash=(1, .95), thick=.013)


def dew(s):
    p = s.on("_key")
    p.add(vm.torus(.030, .0065, 14, 5), GOLD + "m", tr(0, -.030, 0) @ rot(x=90))
    drop = [(.001, -.255), (.034, -.246), (.056, -.215), (.060, -.180), (.044, -.130), (.019, -.085), (.004, -.055)]
    p.add(vm.lathe(drop, 16), "F2FFF0c", None)
    p.add(vm.lathe([(r * .60, y * .82 - .030) for r, y in drop], 10), LIT)
    p.add(vm.ellipsoid(.010, .016, .006, 7, 4), "FFFFFFg", tr(-.026, -.165, .046))


def build(b):
    s = Skin(b, __file__)
    s.body(drop=["wing", "tail", "antenna", "key", 1, 2, 3, 4, 5, 6, 13, 17, 24, 35, 40])
    petals(s)
    head(s)
    ruff(s)
    trunk(s)
    skirt(s)
    dew(s)
