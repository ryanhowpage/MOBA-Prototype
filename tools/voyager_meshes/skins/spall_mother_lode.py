"""Mother Lode (Flagship): Spall, who dug for forty years for what was in him.

One Bright Stone: an old prospector in a dust coat and a wide hat over the sealed
mask, one purple stone on a cord. Crystal Arms: gray rock has come through the
coat and crystal grows over both arms. Walking Geode: a shell of plain gray rock,
open at the heart and all along the back, and everything inside it is purple.
"""

import math
import random

import bmesh
import vm
from skinkit import Skin
from skins import _engines as e
from skins._engines import metal, pick
from vm import Vector, lerp, rot, smoothstep, tr
from voyagers import o6kit as k
from voyagers import spall as miner

BODY, YOKE = miner.BODY, miner.YOKE
GEM = ("551A8E", "A040E8", "F2D6FF")
LIT = "D49AFFg"
SIDES = [6]     # how many sides a crystal has; five in the form that has most
ROCK, ROCK_LT = "5C5A5E", "A9A6A6"
COAT, COAT_LT, HIDE = "9A7A4C", "CDAE78", "5A3C26"
SHELL = k.Skin([(.735, .120, .120), (.690, .172, .160), (.600, .204, .186), (.480, .206, .190), (.360, .198, .182), (.250, .188, .168), (.170, .176, .150)], 2.3)
HEART = {1: (.150, .480, .080), -1: (-.150, .480, .080)}
STONE = (.045, .600, .150)


def build(b, form):
    s = Skin(b, __file__, form)
    SIDES[0] = pick(form, 6, 6, 5)
    # The hard hat, the lamp, the pack, the hoses and the raw crystals go.
    off = list(range(116, 150)) + list(range(50, 71)) + list(range(197, 201)) + list(range(46, 50))
    off += pick(form, [6, 71, 72, 133, 140], list(range(29, 46)) + [6, 71, 72], list(range(29, 46)) + [6, 71, 72, 158, 176, 159, 177, 160, 178, 187, 202, 204, 205] + list(range(2, 6)) + list(range(7, 11)) + list(range(73, 78)) + list(range(161, 168)) + list(range(179, 186)) + list(range(284, 296)))
    if form > 1:
        off += list(range(251, 256))
    s.body(drop=off)
    pick(form, prospector, crystal_arms, geode)(s)
    stone(s, form)
    pickaxe(s, form)
    rifle(s, form)
    s.band("torso", (0, .150, 0), pick(form, .186, .186, .184), (1, .80), thick=.017)


def gems(pen, rows, glow=()):
    """Cut crystals in one piece; those whose number is in `glow` shine."""
    dull = [r for i, r in enumerate(rows) if i not in glow]
    lit = [r for i, r in enumerate(rows) if i in glow]
    if dull:
        pen.add(e.crystals(dull, SIDES[0]), e.gem_paint(dull, *GEM), flat=True)
    if lit:
        pen.add(e.crystals(lit, SIDES[0]), LIT, flat=True)


def cluster(at, out, n, long, r, seed=0, spread=.55):
    """Rows for a burst of crystals round `out`: one long in the middle."""
    dice = random.Random(seed)
    at, out = Vector(at), Vector(out).normalized()
    side = out.cross(Vector((.3, .8, .5))).normalized()
    up = out.cross(side)
    rows = [(at, out, long, r)]
    for i in range(n - 1):
        a = math.tau * i / (n - 1) + dice.uniform(-.3, .3)
        w = side * math.cos(a) + up * math.sin(a)
        d = (out + w * spread * dice.uniform(.6, 1.2)).normalized()
        q = dice.uniform(.45, .80)
        rows.append((at + w * r * 1.1, d, long * q, r * lerp(.55, .85, q)))
    return rows


def crust(skin, lo, hi, ys, lift, thick, seed, n=9, rough=.030):
    """A slab of broken gray rock lying on a body."""
    out, back = skin.sheet(lo, hi, ys, lift, thick, n)
    bm = vm.merge(out, back)
    for v in bm.verts:
        d = Vector((v.co.x, 0, v.co.z)).normalized()
        v.co += d * rough * (e.noise(v.co, 21, seed) - .35)
    return bm


def bones(b, side):
    """Shoulder, elbow and wrist in the torso's space, as the default bends them."""
    name = "l" if side > 0 else "r"
    inv = b.mat("torso").inverted()
    a = inv @ b.mat("arm_" + name).translation
    g = inv @ (b.mat("_gun") @ Vector(miner.GRIP[name]))
    out = (-.80, -.60, -.10) if side < 0 else (.45, -.90, 0)
    l0, l1 = (.285, .262) if side < 0 else (.310, .245)
    el = miner.bend(a, g, l0, l1, out)
    back = (el - g).normalized()
    return a, el, g + back * .080


# ---------------------------------------------------------------- form 1

def prospector(s):
    pen = s.on("torso")
    cloth = e.worn(COAT, COAT_LT, 9, 1)
    # The dust coat: a yoke, two fronts that hang open, and tails.
    out, back = BODY.sheet([34, 38, 42, 44, 40], [326, 322, 318, 316, 320], [.690, .560, .400, .260, .170], .034, .012, 24)
    pen.add(out, cloth)
    pen.add(back, HIDE)
    tails(s, cloth, 42, 318, .170, -.330, HIDE)
    for q, node in ((1, "_heart_l"), (-1, "_heart_r")):
        lap = s.on(node, like="torso")
        pts = [BODY.around(d * q, y, .048)[0] for d, y in ((62, .690), (40, .620), (36, .500), (42, .380), (43, .260), (40, .172))]
        lap.add(k.sweep(pts, (0, 1, 0), [k.chamfered(w, .016, .004) for w in (.050, .085, .070, .046, .040, .040)]), e.worn("7A5C36", "A98A56", 10, 3), flat=True)
        p, n = BODY.around(64 * q, .300, .050)
        lap.add(k.block(.085, .034, .012, .003), HIDE, local=k.place(p, n), flat=True)
    collar = [(.150 * math.sin(a), .715, .130 * math.cos(a)) for a in [math.radians(d) for d in range(50, 311, 20)]]
    pen.add(k.sweep(collar, (0, 1, 0), k.chamfered(.085, .026, .008)), "7A5C36")
    # A mustard scarf, knotted, over the seal of the mask.
    ring = [(.128 * math.sin(a), .700 + .010 * math.sin(3 * a), .116 * math.cos(a)) for a in [math.tau * i / 16 for i in range(16)]]
    pen.add(k.sweep(ring, (0, 1, 0), k.chamfered(.060, .036, .012), close=True), e.worn("B0842A", "E8C25A", 16))
    # Shoulder capes of the coat, and the sleeves' turned cuffs.
    for q, arm in ((1, "arm_l"), (-1, "arm_r")):
        a, el, w = bones(s.b, q)
        p = s.on(arm, weights=s.b.bone(arm), like="torso")
        cap = k.Skin([(.092, .035, .040), (.066, .082, .090), (.010, .104, .110), (-.045, .110, .116)], 2.2)
        p.add(cap.mesh(18, cap0=.3, cap1=0), cloth, local=tr(*(a + Vector((.004 * q, .004, 0)))) @ rot(z=-14 * q))
        d = (w - el).normalized()
        p.add(vm.tube([el + d * .070, el + d * .120], .066, 14, [.066, .074]), e.worn("7A5C36", "A98A56", 10, 5))
    # A bedroll and a tin cup on his back.
    pen.add(vm.moved(vm.cylinder(.072, .072, .360, 16, .012), tr(-.180, .600, -.215) @ rot(z=-90)), e.worn("7E3F6E", "A8609A", 14))
    for x in (-.110, .110):
        pen.add(vm.moved(vm.torus(.075, .009, 16, 5), tr(x, .600, -.215) @ rot(z=90)), HIDE)
    pen.add(k.block(.250, .260, .090, .020), e.worn("8A6A40", "B8945E", 9), local=tr(0, .400, -.195), flat=True)
    pen.add(k.block(.262, .070, .100, .012), HIDE, local=tr(0, .500, -.195), flat=True)
    s.light("torso", (0, .400, -.246), .170)
    metal(pen, vm.lathe([(.034, .0), (.038, .062), (.034, .062), (.030, .006)], 12), "B9B4AC", tr(.150, .270, -.200))
    hat(s, 1)


def tails(s, paint, a0, a1, y0, y1, dark, flare=.075, seed=0):
    """The coat below the belt, slit at the back, on the hips."""
    pen = s.on("hips", like="torso")
    for lo, hi in ((a0, 176), (184, a1)):
        bm, n = bmesh.new(), 8
        rows = [(y0, .0), (lerp(y0, y1, .33), .25), (lerp(y0, y1, .66), .6), (y1, 1.0), (y1 + .002, .8), (lerp(y0, y1, .33), .05), (y0, -.2)]
        g = []
        for y, t in rows:
            line = []
            for i in range(n + 1):
                a = math.radians(lerp(lo, hi, i / n))
                r = .196 + flare * t
                line.append(bm.verts.new((math.sin(a) * r, y - (.024 * math.sin(a * 7 + seed) if y < y1 + .01 else 0), math.cos(a) * r * .80)))
            g.append(line)
        for u, v in zip(g, g[1:]):
            for i in range(n):
                bm.faces.new((u[i], v[i], v[i + 1], u[i + 1]))
        for i in (0, n):
            f = [r[i] for r in g]
            bm.faces.new(f[::-1] if i else f)
        pen.add(bm, paint)


def hat(s, f):
    """A wide hat, sweated through, pulled down on the helmet."""
    pen = s.on("_hat", like="head")
    felt = pick(f, e.worn("5E4028", "8E6640", 9), e.worn("4C3A34", "7A6258", 9), None)
    n, bm = 28, bmesh.new()
    rows = [(.150, .056, 0), (.200, .050, .3), (.235, .048, 1.0), (.238, .058, 1.0), (.200, .066, .3), (.166, .072, 0), (.158, .130, 0), (.140, .190, 0), (.110, .216, 0), (.060, .200, 0), (.0, .190, 0)]
    g = []
    for r, y, w in rows[:-1]:
        line = []
        for i in range(n):
            a = math.tau * i / n
            roll = w * (.046 * abs(math.sin(a)) ** 3 - .026 * abs(math.cos(a)))
            pinch = 1 - .14 * smoothstep(.15, .21, y) * abs(math.sin(a)) * (r > .05)
            line.append(bm.verts.new((math.sin(a) * r * pinch, y + roll, math.cos(a) * r * 1.04)))
        g.append(line)
    for u, v in zip(g, g[1:]):
        for i in range(n):
            j = (i + 1) % n
            bm.faces.new((u[i], u[j], v[j], v[i]))
    bm.faces.new(g[-1])
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    pen.add(bm, felt)
    band = [(math.sin(a) * .166, .092, math.cos(a) * .172) for a in [math.tau * i / 20 for i in range(20)]]
    pen.add(k.sweep(band, (0, 1, 0), k.chamfered(.036, .014, .004), close=True), "E2B04A" if f == 1 else "8E4FE8")
    if f == 1:
        # A miner's candle lamp on the front of the band.
        metal(pen, e.forward([(0, 0), (.034, .0), (.044, .026), (.046, .036), (.036, .038), (0, .030)], 14), "C9A25A", tr(0, .118, .160))
        pen.add(vm.moved(vm.ellipsoid(.034, .034, .012, 12, 5), tr(0, 0, .032)), "core", local=tr(0, .118, .160))
    else:
        gems(pen, cluster((.085, .150, -.020), (.45, 1, -.1), 7, .165, .024, 4) + cluster((-.100, .120, .040), (-.7, 1, .3), 5, .100, .018, 5), (0, 8))


# ---------------------------------------------------------------- form 2

def crystal_arms(s):
    pen = s.on("torso")
    cloth = e.worn("6A5A52", "9A867A", 9, 1)
    out, back = BODY.sheet([40, 44, 48, 48, 44], [320, 316, 312, 312, 316], [.690, .560, .400, .260, .170], .030, .012, 24)
    pen.add(out, cloth)
    pen.add(back, "3A2E2C")
    tails(s, cloth, 46, 314, .170, -.230, "3A2E2C", .060, 2)
    for q, node in ((1, "_heart_l"), (-1, "_heart_r")):
        # Rock has come up through his chest, either side of the stone.
        h = s.on(node, like="torso")
        h.add(crust(BODY, *sorted((26 * q, 92 * q)), [.680, .590, .500, .410, .340], .030, .036, 3 + q, 6), e.worn(ROCK, ROCK_LT, 13, q), flat=True)
        p, n = BODY.around(30 * q, .600, .050)
        gems(h, cluster(p, n + Vector((.5 * q, .5, 0)), 4, .080, .016, 7 + q))
    collar = [(.150 * math.sin(a), .715, .130 * math.cos(a)) for a in [math.radians(d) for d in range(50, 311, 20)]]
    pen.add(k.sweep(collar, (0, 1, 0), k.chamfered(.085, .026, .008)), "4C3A3E")
    grown_arms(s, 2)
    b = s.on("_gems_back", like="torso")
    for i, (x, y, r) in enumerate(((-.075, .610, .105), (.085, .560, .115), (.0, .440, .110), (-.090, .400, .080), (.095, .390, .080))):
        b.add(e.rock(40 + i, (r, r * .85, r * .75), 15), e.worn(ROCK, ROCK_LT, 13, i), local=tr(x, y, -.170), flat=True)
    rows = cluster((-.070, .640, -.225), (-.35, .9, -.75), 7, .200, .032, 1) + cluster((.085, .600, -.235), (.5, .6, -.9), 7, .180, .030, 2) + cluster((.0, .430, -.240), (0, .1, -1), 6, .110, .026, 3)
    gems(b, rows, (0, 7, 15))
    s.light("torso", (0, .300, -.200), .190)
    hat(s, 2)


def grown_arms(s, f):
    """Crystal over both arms: a pauldron of rock, then spears down to the cuff."""
    for q, arm in ((1, "l"), (-1, "r")):
        a, el, w = bones(s.b, q)
        pen = s.on("_gems_" + arm, like="torso")
        big = pick(f, 0, 1.0, 1.15)
        out = Vector((.80 * q, .60, .05)).normalized()
        c = a + out * .022
        pen.add(e.rock(60 + q, (.112 * big, .098 * big, .118 * big), 18, .12), e.worn(ROCK, ROCK_LT, 13, q), local=tr(*c), flat=True)
        rows = cluster(c + out * .070, out + Vector((0, .35, 0)), 7, .190 * big, .034, 11 + q)
        rows += cluster(c + Vector((.030 * q, .030, .085)), (.45 * q, .5, .9), 4, .105, .021, 13 + q) + cluster(c + Vector((.030 * q, .030, -.085)), (.45 * q, .5, -.9), 4, .115, .022, 15 + q)
        # Outward from the arm, away from his chest and the rifle.
        dice = random.Random(20 + q)
        for (p0, p1), n in (((a, el), 7), ((el, w), 9)):
            ax = (p1 - p0).normalized()
            far = Vector((q, -.25, -.25 if q > 0 else -.45))
            far = (far - ax * far.dot(ax)).normalized()
            side = ax.cross(far)
            for i in range(n):
                t = lerp(.42 if p0 is a else .02, .92, i / (n - 1))
                g = math.radians(dice.uniform(-75, 75))
                d = far * math.cos(g) + side * math.sin(g)
                rows.append((p0.lerp(p1, t) + d * .036, d - ax * .55, dice.uniform(.070, .115) * big, dice.uniform(.016, .023)))
        gems(pen, rows, (0, 7, 11, 17, 22, 26))


# ---------------------------------------------------------------- form 3

def geode(s):
    pen = s.on("torso")
    gray = lambda i: e.worn("6A686C", "BDB9B6", 13, i)
    # What he is made of now: a dark lining thick with crystal.
    out, back = BODY.sheet(0, 354, [.690, .560, .430, .300, .200], .012, .010, 24)
    pen.add(out, "3A1A78")
    ys = [.725, .665, .590, .505, .420, .340, .265, .195]
    dice = random.Random(9)
    for q, node in ((1, "_heart_l"), (-1, "_heart_r")):
        # Two halves of a shell; the front edges are broken back from the heart.
        h = s.on(node, like="torso")
        gap = [52, 44, 36, 33, 35, 40, 34, 26] if q > 0 else [56, 52, 48, 46, 46, 44, 36, 27]
        gap = [d + dice.uniform(-3, 3) for d in gap]
        shell = crust(SHELL, gap if q > 0 else [-150] * 8, [150] * 8 if q > 0 else [-d for d in gap], ys, .000, .040, 5 + q, 9, .034)
        h.add(shell, gray(q), flat=True)
        # The rind: a pale band of agate, a violet one, then crystal pointing in.
        edge = [SHELL.around(d * q, y, .002)[0] for d, y in zip(gap, ys)]
        h.add(k.sweep(edge, (0, 1, 0), k.chamfered(.026, .034, .006)), "F3E9FF", flat=True)
        inner = [SHELL.around((d - 4.5) * q, y, -.010)[0] for d, y in zip(gap, ys)]
        h.add(k.sweep(inner, (0, 1, 0), k.chamfered(.022, .026, .005)), "7A3FD0", flat=True)
        rows = []
        for j in range(13):
            t = j / 12 * 6.8
            i = min(int(t), 6)
            p = inner[i].lerp(inner[i + 1], t - i)
            d = Vector((-.75 * q, dice.uniform(-.35, .35), .65))
            rows.append((p, d, dice.uniform(.040, .072), dice.uniform(.012, .018)))
        gems(h, rows, (2, 6, 10))
    # The back is one great open geode.
    b = s.on("_gems_back", like="torso")
    n = 14
    at = Vector((0, .470, -.165))
    ring = []
    for i in range(n):
        a = math.tau * i / n
        r = 1 + .10 * math.sin(a * 3 + 1) + dice.uniform(-.05, .05)
        ring.append(at + Vector((math.sin(a) * .185 * r, math.cos(a) * .250 * r, -.080 - .020 * math.cos(a * 2))))
    for i in range(n):
        p = ring[i]
        d = (p - at)
        b.add(e.rock(80 + i, (.060, .056, .066), 12), gray(i), local=tr(*(p - d * .03)), flat=True)
    b.add(vm.moved(vm.ellipsoid(.190, .250, .090, 16, 10), tr(*at)), gray(3), flat=True)
    for w, c, z in ((.036, "F3E9FF", -.092), (.030, "7A3FD0", -.096)):
        k0 = .86 if c[0] == "F" else .70
        pts = [at + Vector(((p - at).x * k0, (p - at).y * k0, z)) for p in ring]
        b.add(k.sweep(pts, (0, 0, 1), k.chamfered(w, .030, .006), close=True), c, flat=True)
    b.add(vm.moved(vm.ellipsoid(.128, .175, .040, 14, 8), tr(*(at + Vector((0, 0, -.076))))), "3A1A78")
    rows = []
    for i in range(22):
        a = i * 2.39996
        r = math.sqrt((i + .5) / 22)
        x, y = math.sin(a) * r, math.cos(a) * r
        rows.append((at + Vector((x * .115, y * .160, -.085)), (-x * .35, -y * .30 + .15, -1), lerp(.115, .060, r) * dice.uniform(.8, 1.2), dice.uniform(.017, .026)))
    gems(b, rows, (0, 3, 8, 13, 18))
    grown_arms(s, 3)
    hood(s, gray)
    # Rock and crystal on the legs, and a broken skirt of stone at the hips.
    hips = s.on("hips", like="torso")
    for i, deg in enumerate((62, 98, 134, 180, 226, 262, 298)):
        a = math.radians(deg)
        p = Vector((math.sin(a) * .186, .065, math.cos(a) * .150))
        hips.add(e.rock(100 + i, (.070, .095, .050), 14), gray(i), local=tr(*p) @ rot(y=deg), flat=True)
        if i % 2 == 0:
            gems(hips, cluster(p + Vector((math.sin(a) * .03, -.02, math.cos(a) * .03)), (math.sin(a), -.5, math.cos(a)), 4, .070, .015, i))
    for q, leg in ((1, "leg_l"), (-1, "leg_r")):
        l = s.on(leg)
        for i, (y, z, rx, ry, rz) in enumerate(((-.240, .012, .122, .165, .132), (-.500, .045, .098, .090, .085), (-.780, .012, .118, .150, .125))):
            l.add(e.rock(120 + i, (rx, ry, rz), 14, .12), gray(i + 4), local=tr(.004 * q, y, z), flat=True)
        gems(l, cluster((.100 * q, -.200, .070), (q, .3, .5), 5, .085, .018, 31) + cluster((.030 * q, -.500, .115), (.3 * q, .5, 1), 4, .055, .014, 32) + cluster((.095 * q, -.770, .050), (q, .5, .2), 4, .080, .017, 33), (0, 5))
    s.light("torso", (0, .185, -.190), .190)


def hood(s, gray):
    """Half a geode for a hood: the mask looks out from the crystal."""
    pen = s.on("head")
    shell = k.Skin([(.240, .070, .075), (.205, .130, .140), (.140, .176, .186), (.050, .196, .206), (-.040, .196, .204), (-.120, .176, .184), (-.180, .150, .158)], 2.1)
    ys = [.232, .190, .130, .060, -.020, -.100, -.170]
    gap = [30, 40, 47, 52, 55, 57, 60]
    bm = crust(shell, gap, [360 - g for g in gap], ys, .0, .030, 9, 18, .034)
    pen.add(bm, gray(1), flat=True)
    top = _dome(shell)
    pen.add(top, gray(2), flat=True)
    for lift, back, c, w in ((.004, 0, "F3E9FF", .026), (-.006, 5, "7A3FD0", .022)):
        left = [shell.around(g - back, y, lift)[0] for g, y in zip(gap, ys)]
        right = [shell.around(back - g, y, lift)[0] for g, y in zip(gap, ys)]
        line = left[::-1] + [Vector((0, .243 - back * .002, .085 - back * .002))] + right
        pen.add(k.sweep(line, (0, 0, 1), k.chamfered(w, .030, .005)), c, flat=True)
    dice = random.Random(4)
    rows = []
    for j in range(15):
        a = lerp(-128, 128, j / 14)
        q = math.radians(a)
        p = Vector((math.sin(q) * .150, .020 + math.cos(q) * .190, .118 + .030 * math.cos(q) * -1))
        rows.append((p, (-math.sin(q) * .45, -math.cos(q) * .45, .9), dice.uniform(.040, .064), dice.uniform(.012, .017)))
    gems(pen, rows, (3, 7, 11))
    crown = s.on("_hat", like="head")
    rows = cluster((.0, .215, -.040), (0, 1, -.35), 8, .150, .030, 41, .75) + cluster((.120, .130, -.060), (.8, .8, -.4), 5, .100, .021, 42) + cluster((-.120, .130, -.060), (-.8, .8, -.4), 5, .110, .021, 43)
    gems(crown, rows, (0, 8, 13))


def _dome(shell):
    pts = [shell.around(d, .215, .004)[0] for d in range(0, 360, 30)] + [Vector((0, .262, -.01)), Vector((.05, .254, .02)), Vector((-.05, .256, -.04))]
    return k.shard(pts, 0)


# ---------------------------------------------------------------- the stone, pick and rifle

def stone(s, f):
    """The one bright stone: on a cord, then in the rock of his chest, then his heart."""
    pen = s.on("_stone", like="torso")
    at = Vector(STONE)
    size = pick(f, .040, .046, .060)
    pts = []
    for y, r, n, off in ((.0, 0, 1, 0), (.55, .75, 6, 0), (1.05, 1.0, 6, .5), (1.65, .55, 6, 0), (2.0, 0, 1, 0)):
        for i in range(n):
            a = math.tau * (i + off) / n
            pts.append(at + Vector((math.cos(a) * r * size, (y - 1) * size, math.sin(a) * r * size * .7)))
    pen.add(k.shard(pts, 0), "D9B0FFg", flat=True)
    if f == 1:
        cord = [BODY.around(d, y, .020)[0] for d, y in ((62, .690), (40, .650), (22, .610))] + [at + Vector((.006, .040, -.004))]
        other = [BODY.around(d, y, .020)[0] for d, y in ((-52, .690), (-30, .650), (-8, .612))] + [at + Vector((-.006, .040, -.004))]
        for line in (cord, other):
            s.on("torso").add(vm.tube(line, .006, 5), "3A2A1C")
        metal(pen, vm.torus(.016, .005, 10, 5), "C9A25A", tr(*(at + Vector((0, .034, 0)))) @ rot(x=90), ink=False)
    else:
        rows = [(at + Vector((math.sin(a) * size * 1.05, math.cos(a) * size * 1.15, -.022)), (math.sin(a), math.cos(a), .55), size * 1.15, .014) for a in [math.tau * i / 9 for i in range(9)]]
        gems(pen, rows)


def pickaxe(s, f):
    """His pick, in a loop at the right hip."""
    pen = s.on("_pick", like="torso")
    m = tr(-.215, .130, -.050) @ rot(x=-10) @ rot(z=-7)
    pen.add(vm.cylinder(.015, .013, .420, 7, .004), e.worn("6A4526", "A87844", 26), local=m @ tr(0, -.330, 0))
    if f == 1:
        head = [(0, .062, -.170), (0, .092, -.085), (0, .100, 0), (0, .092, .085), (0, .055, .175)]
        metal(pen, k.sweep(head, (1, 0, 0), [k.chamfered(w, h, .004) for w, h in ((.010, .010), (.026, .030), (.036, .040), (.026, .030), (.034, .008))]), e.worn("5E5A56", "B4AEA6", 14), m, flat=True)
    else:
        metal(pen, k.block(.040, .046, .060, .006), "6A666A", m @ tr(0, .098, 0), flat=True)
        for z in (-1, 1):
            rows = [(m @ Vector((0, .098, .026 * z)), m.to_3x3() @ Vector((0, -.22, z)), .165, .022)]
            gems(pen, rows, (0,) if f == 3 and z > 0 else ())


def rifle(s, f):
    if f == 1:
        return
    pen = s.on("_gun")
    dice = random.Random(6)
    rows = []
    # Crystal grows along the top of it; the sight stays clear.
    for i in range(pick(f, 0, 7, 9)):
        z = .080 + i * .042
        rows.append(((dice.uniform(-.012, .012), .070, z), (dice.uniform(-.35, .35), 1, dice.uniform(-.2, .5)), dice.uniform(.060, .095), .017))
    for i in range(pick(f, 0, 6, 12)):
        z = lerp(.74, 1.34, i / pick(f, 0, 5, 11))
        a = i * 2.4
        d = Vector((math.cos(a), math.sin(a), .75))
        rows.append(((math.cos(a) * .034, math.sin(a) * .034, z), d, dice.uniform(.055, .090) * pick(f, 0, 1, 1.15), .016))
    gems(pen, rows, (2, 5, 9, 12, 16))
    if f == 3:
        for i, (y, z, r) in enumerate(((-.010, .050, .060), (-.045, .420, .052), (.0, .98, .070), (.0, 1.42, .076))):
            pen.add(e.rock(140 + i, (r * .95, r, r * 1.2), 16), e.worn("6A686C", "BDB9B6", 13, i), local=tr(0, y, z), flat=True)
