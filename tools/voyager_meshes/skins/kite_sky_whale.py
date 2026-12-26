"""Sky Whale (Flagship): Kite, who keeps letting out more string.

Form 1, Paper Kite: a yellow raincoat and a folded paper hat. Her drones are
three small paper kites and a big one with a drawn-on smile rides on her back.
Form 2, Silk Birds: the kites have become birds of folded silk. She wears two
silk wings as a short cape, a skirt of long feathers and a plume of three.
Form 3, Sky Whale: a gentle whale of evening sky swims over her shoulder. Its
strings of light (drawn by the model script) hold her hand and all three birds.
"""

import math

import bmesh
import vm
from skinkit import Skin, curve, rgb, turned
from skins import _heroes as h
from skins._night_wings import feather, plume
from vm import Matrix, Vector, lerp, rot, scl, smoothstep, tr
from voyagers import o6kit as k

PAPER, CORAL, SKY, SUN, INKY = "FFF6DF", "FF8757", "5AA8F2", "FFD03E", "2C3560"
ROSE, IVORY, GOLD, PLUM = "E0609C", "FFF3E4", "F4C452", "4A2A62"
DEEP, BLUE, PALE, LIGHT = "141C58", "3C5BD0", "E4EEFF", "BFEAFFg"

RACK = list(range(50, 94))
DRONES = list(range(195, 218)) + list(range(225, 249)) + list(range(256, 281))
RIBBONS = list(range(218, 225)) + list(range(249, 256)) + list(range(281, 288))
BIRDS = ("1/0", "2/0", "3/0")


def build(b, form):
    s = Skin(b, __file__, form)
    (paper, silk, whale)[form - 1](s, b)


def straps(s, color, buckle):
    t = s.on("torso")
    t.add(k.block(.20, .24, .045, .008), color, tr(0, .46, -.165), flat=True)
    s.light("torso", (0, .335, -.192), .15)
    for d in (-1, 1):
        t.add(k.block(.045, .035, .018, .004), buckle, tr(.115 * d, .40, .150), flat=True)


# ------------------------------------------------------------------ form 1

def diamond(pen, m, w, up, down, colors, thick=.007, face=None, bow=.0):
    """A paper kite facing +Z: four sheets, a cross of sticks and taped edges."""
    top, bot, l, r, c = (0, up, 0), (0, -down, 0), (-w, 0, 0), (w, 0, 0), (0, 0, bow)
    for tri, col in zip(((c, r, top), (c, top, l), (c, l, bot), (c, bot, r)), colors):
        bm = bmesh.new()
        f = [bm.verts.new(Vector(p) + Vector((0, 0, thick / 2))) for p in tri]
        g = [bm.verts.new(Vector(p) - Vector((0, 0, thick / 2))) for p in tri]
        bm.faces.new(f)
        bm.faces.new(g[::-1])
        for i in range(3):
            j = (i + 1) % 3
            bm.faces.new((f[i], g[i], g[j], f[j]))
        bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
        h.bright(pen, bm, col, m, flat=True)
    q = thick * 1.1
    pen.add(vm.tube([(0, up, -q), (0, 0, bow - q), (0, -down, -q)], .008, 5), "B98750", m)
    pen.add(vm.tube([(-w, 0, -q), (0, 0, bow - q), (w, 0, -q)], .008, 5), "B98750", m)
    pen.add(vm.tube([top, r, bot, l, top], .007, 4), INKY + "n", m)


def bows(pen, m, long, n, colors, sway=.03, size=.05):
    path = lambda t: Vector((sway * math.sin(t * 7), -long * t, -.10 * long * t))
    pen.add(vm.tube([path(i / 8) for i in range(9)], .005, 4), PAPER + "n", m)
    for j in range(n):
        at = m @ tr(*path((j + 1) / n)) @ rot(z=18 * (-1) ** j, y=20 * (-1) ** j)
        for e in (-1, 1):
            w = [(0, .010), (size * e, size * .62), (size * e, -size * .62), (0, -.010)]
            pen.add(vm.slab(w if e < 0 else w[::-1], .008, 0), colors[j % len(colors)], at, flat=True)
        pen.add(k.block(.016, .020, .016, .003), INKY + "n", at, flat=True)


def paper(s, b):
    s.body(drop=RACK + DRONES + RIBBONS + [28, 29, 30, 31, 32, 171, 172, 194, 165, 166, 168, 169, 176, 182, 164, 167] + [99, 100, 101, 113, 114, 115])
    straps(s, INKY, SUN)
    t = s.on("torso")
    # The raincoat: a flared skirt, a big collar and two toggles.
    rain = "FFDC4A"
    skirt = [(.158, .235), (.175, .17), (.205, .06), (.236, -.075), (.240, -.100), (.226, -.100), (.190, .06), (.150, .235)]
    hips, legs = b.bone("hips"), (b.bone("leg_l", "thigh"), b.bone("leg_r", "thigh"))

    def swing(co):
        w = .42 * smoothstep(.05, -.10, co.y)
        left = smoothstep(-.10, .10, co.x)
        return {hips: 1 - w, legs[0]: w * left, legs[1]: w * (1 - left)}
    s.on("torso", swing).add(turned(skirt, 24), rain, scl(1, 1, .84))
    s.on("torso", swing).add(vm.torus(.239, .008, 24, 5), PAPER, tr(0, -.085, 0) @ scl(1, 1, .84))
    t.add(turned([(.125, .690), (.205, .665), (.212, .650), (.200, .640), (.120, .670)], 22), rain, scl(1, 1, .82))
    for y in (.50, .40, .06):
        t.add(vm.cylinder(.016, .016, .060, 8), "8A5A34", tr(-.030, y, .160 if y > .1 else .188) @ rot(z=-90))
    for d in (-1, 1):
        t.add(k.block(.085, .070, .016, .005), "F2B410", tr(.115 * d, .055, .172) @ rot(y=26 * d, x=-8), flat=True)
    # Paper boat on a string, tucked in a pocket.
    hull = k.shard([(.045, .030, 0), (-.045, .030, 0), (.026, -.006, .012), (-.026, -.006, .012), (.026, -.006, -.012), (-.026, -.006, -.012), (0, .062, 0)], .001)
    t.add(hull, PAPER, tr(.118, .115, .180) @ rot(z=-12), flat=True)
    for name, d in (("arm_l", 1), ("arm_r", -1)):
        s.on(name).add(turned([(.066, -.29), (.082, -.36), (.080, -.375), (.060, -.35)], 14), rain)
    for name in ("leg_l", "leg_r"):
        p = s.on(name)
        p.add(turned([(.078, -.49), (.092, -.49), (.094, -.515), (.080, -.53)], 14), CORAL)
        p.add(h.star(5, .032, .014, .006, puff=.004), PAPER, tr(0, -.60, .085), flat=True)
    paper_hat(s)
    # The big kite on her back, with a smile in crayon.
    t = s.on("_kite", like="torso")
    m = tr(0, .50, -.235) @ rot(y=180) @ rot(z=-7)
    diamond(t, m, .275, .285, .40, (SKY, SUN, PAPER, CORAL), .010, bow=.030)
    f = m @ tr(0, 0, .040)
    for d in (-1, 1):
        t.add(vm.ellipsoid(.017, .030, .006, 8, 5), INKY + "n", f @ tr(.070 * d, .045, -.004))
        t.add(vm.ellipsoid(.022, .013, .004, 8, 4), "FF9FB0n", f @ tr(.115 * d, -.012, -.010))
    t.add(vm.tube([(-.062, -.030, -.004), (-.032, -.060, 0), (0, -.070, .002), (.032, -.060, 0), (.062, -.030, -.004)], .007, 5), INKY + "n", f)
    for q, d in (("_tail_l", 1), ("_tail_r", -1)):
        bows(s.on(q), tr(-.06 * d, -.10, -.03), .42 if d > 0 else .34, 3, (CORAL, SKY, SUN), .025, .045)
    sets = ((CORAL, PAPER, SUN, SKY), (SKY, SUN, CORAL, PAPER), (SUN, SKY, PAPER, CORAL))
    for i, (node, c) in enumerate(zip(BIRDS, sets)):
        p = s.on(node)
        # Flying flat, nose along +X, tilted so their colors show.
        lay = tr(.02, .02, 0) @ rot(x=-62) @ rot(z=-90)
        diamond(p, lay, .185, .19, .27, c, .008, bow=.03)
        p.add(vm.ellipsoid(.030, .030, .030, 8, 5), "core", tr(.19, .02, 0))
        r = s.on("_ribbons[%d]" % i)
        bows(r, tr(-.03, 0, 0) @ rot(y=90), .30, 3, (c[3], c[0], c[2]), .02, .036)


def paper_hat(s):
    """A sailor hat folded out of a page of squared paper."""
    p = s.on("head")
    fold = lambda y, z: [(-.205, y, 0), (.205, y, 0), (0, y + .20, 0), (-.13, y, z), (.13, y, z), (-.13, y, -z), (.13, y, -z)]
    m = tr(0, .085, -.015) @ rot(x=-6)
    p.add(k.shard(fold(.030, .10), .002), PAPER, m, flat=True)
    for z in (1, -1):
        brim = [(-.235, 0), (.235, 0), (.165, .085), (-.165, .085)]
        p.add(vm.slab(brim if z > 0 else brim, .008, .002, 1), "FFFFFF", m @ tr(0, -.005, .135 * z) @ rot(x=-14 * z), flat=True)
        for x in (-.12, -.04, .04, .12):
            p.add(k.bar(.004, .074, .002), "8FB8F0n", m @ tr(x, .037, .142 * z) @ rot(x=-14 * z))
        p.add(k.bar(.36, .004, .002), "8FB8F0n", m @ tr(0, .040, .143 * z) @ rot(x=-14 * z))
    for d in (-1, 1):
        p.add(k.shard([(.235 * d, 0, 0), (.150 * d, 0, .14), (.150 * d, 0, -.14), (.150 * d, .08, .11), (.150 * d, .08, -.11)], .002), "FFFFFF", m, flat=True)
    p.add(h.star(5, .036, .016, .006, puff=.005), CORAL, m @ tr(0, .042, .150) @ rot(x=-14), flat=True)


# ------------------------------------------------------------------ silk

def sail(root, tips, low, high, sag=.16, thick=.007):
    """A wing of silk between points along `root` and `tips`."""
    us, n = [], len(root) - 1
    rows, cols = [], []
    a, c = rgb(low), rgb(high)
    for i in range(n * 3 + 1):
        j = min(i // 3, n - 1)
        f = i / 3 - j
        r = Vector(root[j]).lerp(Vector(root[j + 1]), f)
        t = Vector(tips[j]).lerp(Vector(tips[j + 1]), f)
        t = r + (t - r) * (1 - sag * math.sin(math.pi * f))
        lift = Vector((0, .05 * (t - r).length, 0))
        rows.append([r.lerp(t, q / 4) + lift * math.sin(math.pi * q / 4) for q in range(5)])
        cols.append([h.mix(a, c, smoothstep(.1, .95, q / 4) - (.18 if i % 3 == 0 else 0)) for q in range(5)])
    from skins._night_wings import spots
    out, back = k.shell(rows, thick)
    return vm.merge(out, back), spots([p for r in rows for p in r], [q for r in cols for q in r])


def bird(s, i, body, low, high, beak, lit=False, size=1.0):
    """A silk crane flying along +X. Its wings beat on pivots of their own."""
    p = s.on(BIRDS[i])
    line = [Vector(q) * size for q in ((-.17, .0, 0), (-.06, .0, 0), (.06, .02, 0), (.14, .06, 0), (.20, .115, 0), (.25, .118, 0))]
    c = curve(line, 3)
    n = len(c) - 1
    rad = [size * r for r in (.012, .034, .052, .058, .054, .046, .036, .027, .022, .020, .020, .022, .024, .026, .022, .012)]
    h.bright(p, vm.tube(c, .05, 8, [rad[min(j, len(rad) - 1)] for j in range(n + 1)]), body)
    p.add(vm.tube([Vector((.245, .118, 0)) * size, Vector((.33, .098, 0)) * size], .012, 5, [.013 * size, .002]), beak)
    for d in (-1, 1):
        p.add(vm.ellipsoid(.006, .006, .004, 6, 4), INKY + "n", tr(.245 * size, .126 * size, .020 * size * d))
    p.add(vm.ellipsoid(.018, .018, .018, 8, 5), "core", tr(.10 * size, .040 * size, 0) @ scl(1, 1, 3.0))
    for name, d in (("_bird_l", 1), ("_bird_r", -1)):
        w = s.on("%s[%d]" % (name, i), like=BIRDS[i])
        root = [Vector((x, .032, .030 * d)) * size for x in (.10, .05, 0, -.06, -.10)]
        tips = [Vector(q) * size for q in ((.10, .09, .33 * d), (-.01, .11, .37 * d), (-.10, .10, .32 * d), (-.17, .07, .23 * d), (-.19, .05, .12 * d))]
        bm, look = sail(root, tips, low, high)
        h.bright(w, bm, look)
        w.add(vm.tube([root[0], root[0].lerp(tips[0], .5) + Vector((.012, .02, 0)), tips[0]], .008, 5, [.011 * size, .008 * size, .003]), beak)
    r = s.on("_ribbons[%d]" % i, like=BIRDS[i])
    for q, (z, ln) in enumerate(((-.030, .30), (0, .40), (.030, .30))):
        pts = [Vector((-.15 - ln * t, -.02 - .05 * t + .018 * math.sin(6 * t + q), z * (1 + 1.6 * t))) * size for t in [j / 7 for j in range(8)]]
        bm = vm.ribbon(pts, [(0, 1, 0)] * 8, .04, .005, [size * .036 * (.6 + .8 * math.sin(math.pi * min(j / 6, 1)) ** .7) if j < 7 else .003 for j in range(8)])
        x0, x1 = -.15 * size, (-.15 - ln) * size
        h.bright(r, bm, h.fade((low, high), x0, x1, 0), ink=False)


def feather_skirt(s, b, rows, legs_share=.40):
    hips, legs = b.bone("hips"), (b.bone("leg_l", "thigh"), b.bone("leg_r", "thigh"))

    def swing(root):
        def fn(co):
            w = legs_share * smoothstep(.0, -.25, co.y)
            left = smoothstep(-.10, .10, co.x)
            return {hips: 1 - w, legs[0]: w * left, legs[1]: w * (1 - left)}
        return fn
    for y, r, n, ln, w, low, high, quill, a0 in rows:
        for i in range(n):
            a = a0 + (360 - 2 * a0) * i / (n - 1)
            p = math.radians(a)
            at = tr(math.sin(p) * r, y, math.cos(p) * r * .80) @ rot(y=a) @ rot(x=-16)
            pen = s.on("hips")
            pen.w = swing(None)
            h.bright(pen, vm.moved(feather(ln, w, bend=.05), at), feather_paint(at, ln, low, high, quill), ink=True)


def feather_paint(at, ln, low, high, quill):
    inv, look = at.inverted(), plume(ln, low, high, quill)
    return lambda co: look(inv @ Vector(co))


def back_wing(s, name, d, colors, n=8, long=.62, gold=GOLD):
    """Half of a cape of long silk feathers, folded behind the shoulder."""
    p = s.on(name, like="torso")
    for i in range(n):
        t = i / (n - 1)
        ln = long * (1 - .42 * t)
        at = tr((.060 + .150 * t) * d, .655 - .015 * t, -.215 + .030 * t) @ rot(y=180) @ rot(z=-(6 + 52 * t) * d) @ rot(x=-10 - 6 * t)
        low, high = colors[i % len(colors)]
        h.bright(p, vm.moved(feather(ln, .115, bend=.07), at), feather_paint(at, ln, low, high, gold))
    for i in range(5):
        t = i / 4
        at = tr((.050 + .165 * t) * d, .675 - .02 * t, -.235 + .035 * t) @ rot(y=180) @ rot(z=-(4 + 56 * t) * d) @ rot(x=-14)
        h.bright(p, vm.moved(feather(.24, .095, bend=.03), at), feather_paint(at, .24, colors[0][1], colors[0][0], gold))
    line = [(.03 * d, .69, -.205), (.12 * d, .71, -.215), (.215 * d, .695, -.185), (.255 * d, .655, -.13)]
    p.add(vm.tube(curve([Vector(q) for q in line]), .020, 7), gold + "m")
    # The team's light follows the fold of the wing.
    line = [(.055 * d, .475, -.330), (.15 * d, .490, -.325), (.24 * d, .525, -.300), (.31 * d, .575, -.255)]
    p.add(vm.tube(curve([Vector(q) for q in line]), .013, 6), "team")


def silk(s, b):
    s.body(drop=RACK + DRONES + RIBBONS + [28, 29, 30, 31, 32, 165, 166, 168, 169, 171, 172, 176, 182] + [101, 115, 9, 10, 11, 18, 19, 20])
    straps(s, PLUM, GOLD + "m")
    t = s.on("torso")
    # Crossed silk over the chest, and a broad sash with a knot.
    for d in (1, -1):
        pts = [Vector(q) for q in ((.155 * d, .675, .055), (.110 * d, .60, .155), (.020 * d, .49, .185), (-.085 * d, .375, .165), (-.150 * d, .29, .105))]
        line = curve(pts, 3)
        nn = [Vector((q.x * 1.2, .10, .20)) for q in line]
        h.bright(t, vm.ribbon(line, nn, .085, .012), ROSE if d > 0 else "F08AB6")
        t.add(vm.ribbon([q + n.normalized() * .004 + Vector((.030 * d, .028, 0)) for q, n in zip(line, nn)], nn, .012, .008), GOLD + "m")
    t.add(turned([(.160, .185), (.178, .190), (.184, .235), (.178, .285), (.160, .290)], 24), PLUM, scl(1, 1, .82))
    t.add(vm.torus(.181, .008, 24, 5), "team", tr(0, .262, 0) @ scl(1, 1, .82))
    t.add(vm.torus(.183, .007, 24, 5), GOLD + "m", tr(0, .205, 0) @ scl(1, 1, .82))
    t.add(h.star(8, .050, .026, .012, puff=.012), GOLD + "m", tr(0, .235, .160), flat=True)
    feather_skirt(s, b, ((.055, .165, 11, .40, .105, "7A2F8F", "F08AB6", GOLD, 26), (.075, .170, 10, .27, .100, ROSE, "FFE0C8", GOLD, 34)))
    for q, d in (("_tail_l", 1), ("_tail_r", -1)):
        p = s.on(q)
        pts = [Vector((.02 * d * math.sin(5 * j / 8), -.62 * j / 8, -.10 * (j / 8) ** 1.5 - .035)) for j in range(9)]
        bm = vm.ribbon(pts, [(0, .1, -1)] * 9, .07, .006, [.05 + .035 * j / 8 for j in range(9)])
        h.bright(p, bm, h.fade((GOLD, ROSE, "7A2F8F"), 0, -.62))
    pairs = ((ROSE, "FFE6D0"), ("C04AA6", "FFC2D8"))
    back_wing(s, "_wing_l", 1, pairs)
    back_wing(s, "_wing_r", -1, pairs)
    crest(s, ((ROSE, "FFE6D0"), (GOLD, "FFF3D0"), (ROSE, "FFE6D0")), GOLD)
    for i, (lo, hi) in enumerate((("D94E92", "FFE9D6"), ("F0A83A", "FFF6DC"), ("8A54D6", "F3DCFF"))):
        bird(s, i, IVORY, lo, hi, GOLD + "m")


def crest(s, colors, gold):
    p = s.on("head")
    for (lo, hi), a, ln in zip(colors, (-40, 0, 40), (.25, .30, .25)):
        at = tr(.045 * math.sin(math.radians(a)) * 2, .140, -.06) @ rot(y=180) @ rot(z=-a) @ rot(x=-112)
        h.bright(p, vm.moved(feather(ln, .075, bend=.10), at), feather_paint(at, ln, lo, hi, gold))
    p.add(vm.ellipsoid(.052, .032, .052, 12, 7), gold + "m", tr(0, .150, -.045))
    p.add(vm.torus(.152, .009, 24, 5), gold + "m", tr(0, .075, -.012) @ rot(x=-8) @ scl(1, 1, 1.10))
    p.add(h.star(4, .034, .012, .008, puff=.008), "core", tr(0, .098, .148) @ rot(x=-18), flat=True)


# ------------------------------------------------------------------ form 3

def whale(s, b):
    s.body(drop=RACK + DRONES + RIBBONS + [28, 29, 30, 31, 32, 165, 166, 168, 169, 171, 172, 176, 182] + [101, 115, 9, 10, 11, 18, 19, 20, 12, 13, 14, 21, 22, 23])
    straps(s, DEEP, "DCE8FFm")
    t = s.on("torso")
    pearl = "DDE9FF"
    # A mantle of cloud-white and deep blue feathers round the shoulders.
    for y, r, n, ln, lo, hi in ((.655, .175, 15, .20, BLUE, "BFD8FF"), (.690, .145, 13, .15, "BFD8FF", "FFFFFF")):
        for i in range(n):
            a = 360 * (i + .5) / n
            q = math.radians(a)
            at = tr(math.sin(q) * r, y, math.cos(q) * r * .74) @ rot(y=a) @ rot(x=-42)
            h.bright(t, vm.moved(feather(ln, .085, bend=.03), at), feather_paint(at, ln, lo, hi, "FFFFFF"))
    t.add(h.star(8, .055, .024, .010, puff=.012), LIGHT, tr(0, .56, .185), flat=True)
    t.add(turned([(.160, .185), (.178, .190), (.184, .235), (.178, .285), (.160, .290)], 24), DEEP, scl(1, 1, .82))
    t.add(vm.torus(.181, .008, 24, 5), "team", tr(0, .262, 0) @ scl(1, 1, .82))
    t.add(vm.torus(.183, .007, 24, 5), "DCE8FFm", tr(0, .205, 0) @ scl(1, 1, .82))
    feather_skirt(s, b, ((.055, .165, 11, .46, .105, DEEP, "4E8CF0", "BFEAFF", 26), (.075, .170, 10, .28, .100, BLUE, "E4EEFF", "FFFFFF", 34)))
    for q, d in (("_tail_l", 1), ("_tail_r", -1)):
        p = s.on(q)
        pts = [Vector((.03 * d * math.sin(5 * j / 9), -.74 * j / 9, -.12 * (j / 9) ** 1.5 - .035)) for j in range(10)]
        h.bright(p, vm.ribbon(pts, [(0, .1, -1)] * 10, .07, .006, [.05 + .04 * j / 9 for j in range(10)]), h.fade(("FFFFFF", "8FC4FF", BLUE), 0, -.74))
    crest(s, ((BLUE, "E4EEFF"), ("8FC4FF", "FFFFFF"), (BLUE, "E4EEFF")), "DCE8FF")
    for i in range(3):
        bird(s, i, "F4F9FF", ("3C6BE0", "6A5BE0", "2E8FE8")[i], "FFFFFF", "BFEAFFg", size=1.0)
    for name in ("_wing_l", "_wing_r"):
        d = 1 if name.endswith("l") else -1
        line = [(.055 * d, .43, -.215), (.14 * d, .46, -.215), (.21 * d, .52, -.17)]
        s.on(name, like="torso").add(vm.tube(curve([Vector(q) for q in line]), .012, 6), "team")
    the_whale(s)
    for i in range(4):
        b.keep_part("_strings[%d]" % i)


RINGS = ((-.47, .018, .040, .022), (-.40, .030, .052, .018), (-.30, .058, .070, .010), (-.18, .100, .100, .0), (-.04, .146, .140, -.008), (.10, .172, .160, -.012),
         (.22, .170, .150, -.012), (.32, .144, .118, -.008), (.39, .098, .076, -.004), (.43, .045, .034, -.002))


def the_whale(s):
    p = s.on("_whale")
    sky = h.night("131A56", "2A3FA8", "6A48C8", "2E86D8", 5.0)
    body = vm.moved(vm.loft([(z, x, y, 2.15, 0, -dy) for z, x, y, dy in RINGS], 26, cap0=.4, cap1=.7), rot(x=90))

    def skin(co):
        x, y, z = co
        low = smoothstep(.005, -.045, y - .10 * abs(x) + .04 * smoothstep(-.1, .4, z))
        c = sky(co)
        # The throat is pale, with grooves running back from the chin.
        groove = .5 + .5 * math.cos(x * 118)
        belly = h.mix(rgb("FFFFFF"), rgb("9FC0F4"), groove * smoothstep(-.10, .10, z) * .9)
        return h.mix(c, belly, low)
    h.bright(p, body, skin)
    for d in (-1, 1):
        # A small kind eye and the line of a smile.
        p.add(vm.ellipsoid(.012, .015, .012, 8, 6), "10143Cn", tr(.150 * d, -.012, .278))
        p.add(vm.ellipsoid(.004, .004, .004, 5, 4), "FFFFFFg", tr(.159 * d, -.006, .284))
        line = [Vector(q) for q in ((.035 * d, .012, .447), (.095 * d, .004, .400), (.140 * d, -.018, .335), (.160 * d, -.040, .270), (.166 * d, -.030, .235))]
        p.add(vm.tube(curve(line, 3), .004, 4), "0D1240n")
        # Pectoral fins, long like a humpback's.
        f = s.on("_fin_l" if d > 0 else "_fin_r", like="_whale")
        root = [(.140 * d, -.055, .16), (.145 * d, -.060, .10), (.140 * d, -.060, .03)]
        tips = [(.36 * d, -.13, .02), (.42 * d, -.14, -.09), (.30 * d, -.11, -.09)]
        bm, _ = sail(root, tips, "2A3FA8", "FFFFFF", .10, .014)
        h.bright(f, bm, lambda co, e=d: h.mix(rgb("2A3FA8"), rgb("E4EEFF"), smoothstep(.16, .40, abs(co[0]))))
    fin = k.shard([(0, .115, -.10), (0, .125, -.20), (0, .190, -.235), (.012, .10, -.16), (-.012, .10, -.16)], .003)
    p.add(fin, "2A3FA8", flat=True)
    # Flukes.
    t = s.on("_fluke", like="_whale")
    for d in (-1, 1):
        root = [(.004 * d, .022, -.44), (.004 * d, .024, -.475), (.002 * d, .024, -.50)]
        tips = [(.10 * d, .030, -.47), (.225 * d, .050, -.60), (.075 * d, .036, -.545)]
        bm, _ = sail(root, tips, "2A3FA8", "8FC4FF", .06, .014)
        h.bright(t, bm, lambda co: h.mix(rgb("2A3FA8"), rgb("BFEAFF"), smoothstep(.03, .20, abs(co[0]))))
    # Constellations down its back, and barnacles of light on the chin.
    at = lambda z, a: Vector((math.sin(a) * float(vm_interp(z, 1)), -float(vm_interp(z, 3)) + math.cos(a) * float(vm_interp(z, 2)), z))
    for pts in (((.30, .3), (.20, .75), (.08, .45), (-.03, .85), (-.12, .35)), ((.33, -.45), (.22, -.15), (.12, -.7), (-.02, -.3), (-.16, -.6))):
        q = [at(z, a) * 1.0 + Vector((math.sin(a), math.cos(a), 0)) * .006 for z, a in pts]
        nn = [Vector((math.sin(a), math.cos(a), 0)) for _, a in pts]
        p.add(h.dots([(c, n, (1.3, .8, 1.0, .8, 1.2)[i]) for i, (c, n) in enumerate(zip(q, nn))], .024), "FFF3C4g")
        p.add(h.lines(list(zip(q, q[1:])), .003), LIGHT)
    r = h.rng(5)
    more = []
    for _ in range(34):
        z, a = r.uniform(-.38, .38), r.uniform(-1.45, 1.45)
        n = Vector((math.sin(a), math.cos(a), 0))
        more.append((at(z, a) + n * .004, n, r.uniform(.3, .6)))
    p.add(h.dots(more, .022), "EAF4FFg")
    # A harness of light where the strings are tied, and the team's light on it.
    ring = [at(.045, 2 * math.pi * i / 26) * 1.0 for i in range(26)]
    ring = [Vector((c.x * 1.035, (c.y - .004) * 1.035, c.z)) for c in ring]
    p.add(vm.tube(ring + ring[:1], .011, 6), "team")


def vm_interp(z, i):
    import numpy as np
    return np.interp(z, [r[0] for r in RINGS], [r[i] for r in RINGS])
