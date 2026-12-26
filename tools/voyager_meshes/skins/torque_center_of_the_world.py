"""Center Of The World (Flagship): Torque, from the pit head to the core.

Mine Cart Rig: a wooden mine cart with legs, ore up to his neck, a cart wheel on
his back and an auger in his fist. Hot Drill: the wood is gone; black basalt
slabs over a glow, and the drill runs orange. Molten Core: the middle of a world
with six pieces of its crust still on it, grass, pines and lit windows on top.
The six slabs hang on _plate_1 to _plate_6 in every form.
"""

import math
import random

import vm
from skinkit import Skin
from skins import _engines as e
from skins._engines import metal, pick
from vm import Vector, lerp, rot, smoothstep, tr
from voyagers import o6kit as k

HEAT, EYE = "var:_rim_mat", "var:_lamp_mat"
CHEST = k.Skin([(.82, .300, .200), (.77, .420, .275), (.72, .450, .292), (.50, .452, .296), (.30, .430, .290), (.22, .385, .262), (.10, .300, .215)], 4.0)
# Slab: the side it is on, where it starts and ends round the body, its pivot.
PLATES = [(14, 64, (.26, .5, .30)), (-64, -14, (-.26, .5, .30)), (70, 116, (.46, .5, 0)), (-116, -70, (-.46, .5, 0)), (122, 164, (.26, .5, -.30)), (-164, -122, (-.26, .5, -.30))]
CORE = (0, .500, .285)


def build(b, form):
    s = Skin(b, __file__, form)
    off = list(range(8, 22)) + list(range(25, 39)) + [39, 44, 53, 57] + list(range(55, 57)) + list(range(59, 71)) + list(range(96, 101)) + list(range(109, 140)) + [260, 261, 262] + list(range(266, 274))
    off += list(range(143, 146)) + list(range(174, 177))
    off += pick(form, [], [78, 84, 85, 140, 171], [78, 84, 85, 86, 91, 82, 140, 171])
    s.body(drop=off)
    chest(s, form)
    for i in range(6):
        slab(s, form, i)
    head(s, form)
    wheel(s, form)
    tool(s, form)
    for q, arm in ((1, "arm_l"), (-1, "arm_r")):
        shoulder(s, form, arm, q)
    if form > 1:
        legs(s, form)


def stone(lo, hi, seed=0, freq=10):
    return e.worn(lo, hi, freq, seed)


def chest(s, f):
    pen = s.on("torso")
    ys = [.790, .740, .620, .480, .340, .250]
    out, back = CHEST.sheet(0, 352, ys, -.010, .012, 30)
    pen.add(out, pick(f, "3A2A20", HEAT, HEAT))
    pen.add(vm.lathe([(.36, .0), (.30, .030), (.0, .040)], 20), pick(f, "2A2320", "1C1A1C", "1C1A1C"), local=tr(0, .775, 0) @ vm.scl(1, 1, .66))
    core = s.on("_core")
    core.place = tr(*[-a for a in CORE])
    at = tr(*CORE)
    if f == 1:
        # The cart's coupling plate, with a round window of lamp glass in it.
        metal(core, e.forward([(0, .0), (.110, .0), (.110, .040), (.092, .056), (.078, .056), (.078, .040), (0, .040)], 18), "6E655C", at)
        core.add(vm.moved(vm.ellipsoid(.078, .078, .020, 16, 6), tr(0, 0, .040)), EYE, local=at)
        metal(core, vm.merge(k.bar(.014, .150, .014), k.bar(.150, .014, .014)), "4A433C", at @ tr(0, 0, .062), flat=True)
        metal(core, e.rivets([(.100 * math.sin(a), .100 * math.cos(a), .046) for a in [math.tau * i / 8 for i in range(8)]], .010), "C9B48E", at, ink=False)
        # Ore to the brim.
        dice = random.Random(3)
        for i in range(15):
            a = math.tau * i / 15
            p = (.330 * math.sin(a), .800 + dice.uniform(0, .025), .205 * math.cos(a) - .01)
            hot = i % 5 == 2
            pen.add(e.rock(i, [dice.uniform(.058, .082)] * 3, 11), "E2A13A" if hot else stone("4A4038", "8A7A68", i), local=tr(*p), flat=True)
        # Iron straps of the tub: a rim, a belt, and corners.
        for y, w in ((.745, .050), (.262, .044)):
            metal(pen, k.sweep([CHEST.around(d, y, .042)[0] for d in range(0, 360, 12)], (0, 1, 0), k.chamfered(w, .030, .006), close=True), "6A625A", flat=True)
        return
    # The core itself: a ball of light in an iron collar.
    r = pick(f, 0, .105, .150)
    ring = [(r * 1.10 * math.sin(a), r * 1.10 * math.cos(a), .020) for a in [math.tau * i / 9 for i in range(9)]]
    metal(core, k.sweep(ring, (0, 0, 1), k.chamfered(.040, .054, .010), close=True), pick(f, 0, "3A3638", "5A5458"), at, flat=True)
    core.add(vm.moved(vm.ellipsoid(r, r, r * .55, 18, 9), tr(0, 0, .010)), EYE, local=at)
    if f == 3:
        for d in (30, 150, 270):
            m = at @ rot(z=d)
            metal(core, k.sweep([(.0, r * 1.12, .030), (0, r * .66, r * .50 + .020), (0, r * .30, r * .55 + .026)], (1, 0, 0), [k.chamfered(.040, .030, .006), k.chamfered(.030, .024, .005), k.chamfered(.008, .010, .002)]), "8A8488", m, flat=True)
        for i in range(9):
            a = math.tau * (i + .5) / 9
            pen.add(e.rock(30 + i, (.075, .060, .070), 11), stone("2E2A2C", "6A605C", i), local=tr(.300 * math.sin(a), .800, .180 * math.cos(a) - .02), flat=True)


def slab(s, f, i):
    a0, a1, at = PLATES[i]
    pen = s.on("_plate_%d" % (i + 1))
    pen.place = tr(*[-c for c in at])
    dice = random.Random(i + 11 * f)
    if f == 1:
        # Three boards each, their grain and nails showing.
        ys = [.730, .640, .500, .360, .275]
        for j in range(3):
            lo, hi = lerp(a0, a1, j / 3) + .8, lerp(a0, a1, (j + 1) / 3) - .8
            out, back = CHEST.sheet(lo, hi, ys, .030, .036, 4)
            c = [("7E4E2A", "B87E48"), ("8E5C34", "CC9258"), ("744524", "A87040")][(j + i) % 3]
            pen.add(vm.merge(out, back), e.worn(c[0], c[1], 13, i * 3 + j), flat=True)
            for y in (.690, .315):
                p, n = CHEST.around((lo + hi) / 2, y, .034)
                metal(pen, e.rivets([p], .012), "3A3430", ink=False)
        return
    if i < 2:
        inner = 22 if f == 2 else 30
        a0, a1 = (inner, a1) if a0 > 0 else (a0, -inner)
    ys = [.775, .690, .600, .500, .400, .310, .235]
    jag = lambda amt: [dice.uniform(-amt, amt) for _ in ys]
    n = pick(f, 0, 3, 4)
    lo = [a0 + v for v in jag(n)]
    hi = [a1 + v for v in jag(n)]
    # Front slabs open round the core like a broken bowl.
    if i < 2:
        for j, y in enumerate(ys):
            dip = pick(f, 0, 3, 5) * max(0, 1 - abs(y - .50) / .22)
            if i == 0:
                lo[j] += dip
            else:
                hi[j] -= dip
    lift, thick = pick(f, 0, .030, .052), pick(f, 0, .036, .058)
    out, back = CHEST.sheet(lo, hi, ys, lift, thick, 6)
    bm = vm.merge(out, back)
    for v in bm.verts:
        v.co += Vector((v.co.x, 0, v.co.z)).normalized() * (.022 * (e.noise(v.co, 15, i) - .4))
    if f == 2:
        pen.add(bm, stone("262326", "5E5658", i, 12), flat=True)
    else:
        bands = [e.rgb(c) for c in ("2B2426", "5A3A2C", "8E6A48", "6E5140", "A98A60", "86C85C")]

        def strata(co):
            y = co[1] + .014 * math.sin(co[0] * 22 + co[2] * 17)
            t = (y - .24) / .52
            j = 5 if t > .86 else min(int(max(t, 0) / .86 * 5), 4)
            return e.blend(bands[j], [c * .75 for c in bands[j]], e.noise(co, 14, i) * .6)
        pen.add(bm, strata, flat=True)
    mid = (a0 + a1) / 2
    for q in range(2):
        x = mid + (q - .5) * (a1 - a0) * .46
        y, rows = dice.uniform(.62, .72), []
        for _ in range(dice.choice((3, 4, 5))):
            rows.append((x, y))
            x += dice.uniform(-7, 7)
            y -= dice.uniform(.05, .11)
        rows = [r for r in rows if r[1] > .26]
        pen.add(e.f.crack([CHEST.around(d, h, lift + .006)[0] for d, h in rows], dice.uniform(.010, .017), .3), HEAT)
        if q == i % 2:
            d, h = rows[1]
            pen.add(e.f.crack([CHEST.around(d, h, lift + .006)[0], CHEST.around(d + 7, h + .03, lift + .006)[0], CHEST.around(d + 12, h + .09, lift + .006)[0]], .009, .3), HEAT)
    # The lower edge still drips light.
    pen.add(k.sweep([CHEST.around(lerp(lo[-1], hi[-1], t), .238, lift * .6)[0] for t in (0, .25, .5, .75, 1)], (0, 1, 0), k.chamfered(.018, .022, .004)), HEAT, flat=True)
    if f == 3:
        land(pen, i, dice, lo, hi)


def land(pen, i, dice, lo, hi):
    """Grass, pines and a house on top of a slab: how big he has become."""
    pts = [CHEST.around(lerp(lo[0], hi[0], t), .782, .040)[0] for t in (0, .33, .66, 1)]
    pen.add(k.sweep(pts, (0, 1, 0), [k.chamfered(w, .034, .010) for w in (.050, .085, .080, .045)]), e.worn("6CB04E", "A8DC6C", 14, i), flat=True)
    for t in ((.22, .50, .80) if i != 2 else (.3,)):
        p, _ = CHEST.around(lerp(lo[0], hi[0], t), .795, .040)
        h = dice.uniform(.085, .120)
        leaves, trunk = e.pine(h, h * .36)
        pen.add(leaves, "4F9E4A", local=tr(*p), flat=True)
    if i in (0, 1, 4):
        house(pen, CHEST.around(lerp(lo[0], hi[0], .36), .815, .050)[0], (lo[0] + hi[0]) / 2)


def house(pen, p, deg, w=.050):
    m = tr(*p) @ rot(y=deg)
    pen.add(k.block(w, w * .8, w, .003), "F0E6CE", local=m, flat=True)
    pen.add(vm.slab([(-w * .66, 0), (w * .66, 0), (0, w * .62)], w * 1.2, .002, 1), "B5663A", local=m @ tr(0, w * .40, 0), flat=True)
    pen.add(k.bar(w * .40, w * .40, .008), "FFD98Ag", local=m @ tr(0, 0, w * .51), flat=True)


def head(s, f):
    pen = s.on("head")
    if f == 1:
        # A dented pit helmet with a big lamp and a band of cream paint.
        metal(pen, vm.moved(vm.lathe([(.275, .0), (.262, .016), (.222, .022), (.216, .080), (.176, .150), (.100, .194), (.0, .206)], 22), vm.scl(1, 1, .92)), e.worn("C9962E", "F0C25A", 8), tr(0, .150, .110))
        metal(pen, k.sweep([(0, .208 + .150 - .010 * abs(j) ** 1.6, .110 + .05 * j) for j in range(-3, 4)], (1, 0, 0), k.chamfered(.044, .020, .005)), "8A5A24", flat=True)
        metal(pen, e.forward([(0, 0), (.060, .0), (.074, .060), (.078, .070), (.066, .074), (0, .066)], 16), "6E655C", tr(0, .240, .290))
        pen.add(vm.moved(vm.ellipsoid(.062, .062, .020, 14, 6), tr(0, 0, .066)), EYE, local=tr(0, .240, .290))
        return
    M = lambda pts: [(q * x, y, z) for x, y, z in pts for q in (-1, 1)]
    lo, hi = pick(f, 0, ("262326", "5E5658"), ("3A3030", "8A7666"))
    skull = [(.215, -.070, .02), (.215, -.070, .30), (.225, .090, .02), (.225, .080, .31), (.170, .200, .06), (.150, .190, .28), (.185, -.060, .325), (.190, .080, .328)]
    pen.add(k.shard(M(skull), .006), stone(lo, hi, 5, 12), flat=True)
    brow = [(.230, .060, .30), (.235, .130, .27), (.200, .075, .380), (.030, .045, .395), (.030, .130, .370), (.180, .150, .330)]
    for q in (-1, 1):
        pen.add(k.shard([(x * q, y, z) for x, y, z in brow], .004), stone(lo, hi, 6 + q, 14), flat=True)
    for q in (-1, 1):
        for pts in (((.226, .06, .10), (.229, .00, .16), (.224, -.05, .12)), ((.10, .197, .10), (.13, .199, .17), (.09, .196, .24))):
            pen.add(e.f.crack([(x * q, y, z) for x, y, z in pts], .010, .4), HEAT)
    if f == 2:
        # A crest of broken basalt columns.
        for x, z, h, r in ((0, .16, .150, .060), (-.090, .14, .105, .052), (.090, .14, .115, .052), (-.050, .07, .095, .050), (.055, .06, .085, .050), (.0, .25, .090, .048)):
            pen.add(vm.cylinder(r, r * .94, h, 6, .006), stone(lo, hi, x * 9, 12), local=tr(x, .175 + h / 2, z), flat=True)
            pen.add(vm.cylinder(r * .58, r * .50, .010, 6), HEAT, local=tr(x, .178 + h, z), flat=True)
    else:
        # The highest mountain is on his head, snow and all.
        from skins.crucible_forge_god import peak
        for i, (x, z, h, r, lean) in enumerate(((0, .14, .215, .125, 0), (-.125, .13, .125, .085, 16), (.125, .13, .140, .085, -16), (.03, .26, .100, .070, 0))):
            peak(pen, tr(x, .165, z) @ rot(z=lean), h, r, 80 + i, .74, "5A4A40", "A08C74", "F4F6F8")
        for x, z in ((-.18, .24), (.18, .25), (-.09, .30)):
            leaves, _ = e.pine(.075, .028)
            pen.add(leaves, "4F9E4A", local=tr(x, .160, z), flat=True)


def wheel(s, f):
    """What turns on his back: a cart wheel, a burning ring gear, a ring of broken world."""
    pen, side = s.on("_wheel"), rot(z=90)
    if f == 1:
        metal(pen, vm.lathe([(.400, -.045), (.452, -.045), (.470, -.036), (.470, -.018), (.440, -.010), (.440, .045), (.400, .045)], 32, False, False), e.worn("5A524A", "9A9084", 8), side)
        metal(pen, vm.lathe([(.400, .045), (.400, -.045)], 32, False, False), "3E3832", side, ink=False)
        for i in range(6):
            metal(pen, k.sweep([(0, .06, 0), (0, .24, .030), (0, .41, 0)], (1, 0, 0), [k.chamfered(.060, .070, .012), k.chamfered(.040, .040, .010), k.chamfered(.055, .056, .012)]), "6E655C", rot(x=60 * i), flat=True)
        pen.add(vm.torus(.448, .012, 32, 5), HEAT, local=side @ tr(0, .050, 0))
        metal(pen, vm.lathe([(.090, -.085), (.100, -.060), (.100, .060), (.090, .085)], 16), "8A7F72", side)
        for q in (-1, 1):
            pen.add(vm.ellipsoid(.055, .014, .055, 12, 5), EYE, local=side @ tr(0, .086 * q, 0))
        return
    pen.add(vm.torus(.395, pick(f, 0, .030, .046), 34, 7), HEAT, local=side)
    n = pick(f, 0, 12, 8)
    for i in range(n):
        m = rot(x=360 * i / n)
        if f == 2:
            pen.add(k.shard([(x * a, y, z * c) for a in (-1, 1) for c in (-1, 1) for x, y, z in ((.050, .365, .075), (.044, .440, .070), (.030, .475, .038))], .005), stone("262326", "5E5658", i, 12), local=m, flat=True)
        else:
            pts = [(x * a, y, z * c) for a in (-1, 1) for c in (-1, 1) for x, y, z in ((.040, .372, .070), (.058, .405, .118), (.050, .446, .112))]
            pen.add(k.shard(pts, .005), stone("4A3A34", "9A8068", i, 12), local=m, flat=True)
            pen.add(k.shard([(x * a, y, z * c) for a in (-1, 1) for c in (-1, 1) for x, y, z in ((.053, .444, .114), (.040, .462, .088))], .003), "7CC25A" if i % 4 != 1 else "F0E6CE", local=m, flat=True)
    for i in range(3):
        metal(pen, k.sweep([(0, .05, 0), (0, .20, 0), (0, .37, 0)], (1, 0, 0), [k.chamfered(.070, .060, .012), k.chamfered(.036, .040, .008), k.chamfered(.050, .070, .010)]), pick(f, 0, "4A4448", "6A6468"), rot(x=120 * i + 30), flat=True)
    metal(pen, vm.lathe([(.090, -.080), (.104, -.055), (.104, .055), (.090, .080)], 14), pick(f, 0, "4A4448", "6A6468"), side)
    for q in (-1, 1):
        pen.add(vm.ellipsoid(.070, .018, .070, 12, 5), EYE, local=side @ tr(0, .082 * q, 0))


def tool(s, f):
    shaft, bit = s.on("_spanner"), s.on("_drill")
    lean = rot(x=195) @ tr(0, -.215, 0)     # the point goes out past his knuckles
    metal(shaft, vm.cylinder(.034, .034, .60, 10, .004), pick(f, "8A7F72", "4A4448", "6A6468"), lean @ tr(0, .170, 0))
    # The motor's housing at the root of the bit, and a pommel.
    metal(shaft, vm.lathe([(.040, .400), (.086, .425), (.100, .460), (.100, .540), (.084, .565)], 14), pick(f, e.worn("8E5C34", "CC9258", 9), "2E2A2D", "5A5054"), lean)
    for y in (.475, .525):
        shaft.add(vm.torus(.100, .009, 16, 5), pick(f, "C9962Em", HEAT, HEAT), local=lean @ tr(0, y, 0))
    metal(shaft, vm.lathe([(.020, -.330), (.052, -.310), (.056, -.270), (.034, -.235)], 12), pick(f, "6E655C", "4A4448", "8A8488"), lean)
    if f == 1:
        # An auger: a screw of bright steel round a thin rod.
        metal(bit, e.f.drill(.520, .110, 4.0, .52, 14, 34), e.worn("8E9096", "DADDE2", 9))
        metal(bit, vm.lathe([(.060, -.010), (.118, .004), (.118, .034), (.090, .050)], 14), "6E655C")
        return
    color = HEAT
    n = pick(f, 0, .128, .138)
    bit.add(e.f.drill(.530, n, 3.2, .46, 14, 32), color)
    # Dark steel still rides the thread.
    pts, secs = [], []
    for j in range(40):
        t = j / 39 * .90
        a = math.tau * t * 3.2
        r = lerp(n * 1.05, .010, t ** .85)
        pts.append((math.cos(a) * r, t * .530, math.sin(a) * r))
        secs.append(k.chamfered(lerp(.030, .008, t), lerp(.026, .008, t), .002))
    metal(bit, k.sweep(pts, (0, 1, 0), secs), pick(f, 0, "3A3638", "8A8488"), flat=True)
    if f == 3:
        for i in range(4):
            m = rot(y=90 * i)
            bit.add(k.shard([(x * a, y, z) for a in (-1, 1) for x, y, z in ((.050, .010, .120), (.045, .150, .115), (.012, .250, .095), (.040, .020, .165), (.034, .120, .150))], .004), stone("4A3A34", "9A8068", i, 12), local=m, flat=True)


def shoulder(s, f, arm, q):
    pen = s.on(arm)
    if f == 1:
        # A little cart wheel bolted outside, boards on top.
        out = tr(.198 * q, .040, .010) @ rot(z=-90 * q)
        metal(pen, vm.lathe([(.078, .0), (.112, .0), (.118, .010), (.100, .016), (.100, .036), (.078, .036)], 20, False, False), "9A9084", out)
        for i in range(4):
            metal(pen, k.bar(.022, .020, .170), "6E655C", out @ rot(y=45 * i) @ tr(0, .016, 0), flat=True, ink=False)
        metal(pen, vm.lathe([(.032, .0), (.032, .040), (.0, .046)], 10), "C9962E", out, ink=False)
        for i in range(3):
            pen.add(k.block(.250, .026, .098, .006), e.worn("7E4E2A", "B87E48", 13, i), local=tr(.03 * q, .166, -.108 + .108 * i), flat=True)
        return
    big = k.shard([(x * q, y, z * c) for c in (-1, 1) for x, y, z in ((-.10, -.05, .150), (.185, -.05, .150), (-.105, .110, .130), (.150, .130, .145), (.205, .060, .080), (.060, .185, .090), (-.060, .165, .060))], .006)
    pen.add(big, stone(*pick(f, 0, ("262326", "5E5658"), ("4A3A34", "9A8068")), 9 + q, 11), flat=True)
    for pts in (((.06, .186, .02), (.10, .165, .10), (.09, .090, .150), (.13, .02, .154)), ((.198, .10, -.02), (.204, .03, .04), (.190, -.03, .0)), ((.05, .186, -.03), (.08, .150, -.12), (.05, .06, -.152))):
        pen.add(e.f.crack([(x * q, y, z) for x, y, z in pts], .014, .4), HEAT)
    if f == 3:
        top = k.shard([(x * q, y, z * c) for c in (-1, 1) for x, y, z in ((-.080, .150, .085), (.155, .125, .135), (.060, .205, .085), (-.040, .190, .050), (.195, .080, .070))], .005)
        pen.add(top, e.worn("6CB04E", "A8DC6C", 12, q), flat=True)
        for x, y, z, h in ((.09, .185, .075, .13), (.14, .150, .010, .11), (.02, .200, -.050, .14), (.11, .175, -.075, .12)):
            leaves, _ = e.pine(h, h * .38)
            pen.add(leaves, "4F9E4A", local=tr(x * q, y, z), flat=True)
        house(pen, (.045 * q, .218, .030), 20 * q, .060)


def legs(s, f):
    for q, leg in ((1, "leg_l"), (-1, "leg_r")):
        pen = s.on(leg)
        knee = [(x, y, z) for x in (-.12, .12) for y, z in ((-.10, .130), (-.27, .150), (-.18, .185), (-.10, .02))]
        pen.add(k.shard(knee, .005), stone(*pick(f, 0, ("262326", "5E5658"), ("4A3A34", "9A8068")), q, 12), flat=True)
        pen.add(e.f.crack([(-.07, -.13, .160), (-.02, -.17, .188), (.03, -.20, .182), (.05, -.25, .160)], .012, .4), HEAT)
        shin = [(x, y, z) for x in (-.125, .125) for y, z in ((-.35, .185), (-.52, .200), (-.44, .225), (-.36, .06), (-.52, .06))]
        pen.add(k.shard(shin, .005), stone(*pick(f, 0, ("262326", "5E5658"), ("4A3A34", "9A8068")), q + 5, 12), flat=True)
        pen.add(e.f.crack([(.06, -.36, .200), (.0, -.42, .228), (.04, -.47, .222), (-.02, -.52, .206)], .012, .4), HEAT)
