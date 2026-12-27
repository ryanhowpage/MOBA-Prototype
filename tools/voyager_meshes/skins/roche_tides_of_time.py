"""Tides Of Time (Flagship): Roche and the sea that follows them.

Form 1, Moon On A String: a pale suit under a sea green capelet, a rope belt,
and a small stone moon that floats on a string from the left wrist.
Form 2, Lifted Water: the moon has cracked, the coat is wet and blue, and two
curls of water have come up to circle them.
Form 3, Ocean Gown: the coat is an ocean now, wave over wave down to the
floor, two breakers for shoulders and the moon a broken ring behind the head.
"""

import math
import random

import vm
from mathutils import noise
from skinkit import Skin
from skins import _deep_water as w
from skins import _desert
from skins import _sky as sky
from skins._sea_life import blend, ramp, rgb, smooth
from vm import Vector, lerp, rot, scl, smoothstep, tr
from voyagers import o6kit as k
from voyagers import roche as ro

B = ro.BODY
PEARL = ("8E94A6", "C9CEDA", "F2F3F6")
SEA = ("08224A", "125A94", "2C9AC4", "8FE0EA")
SILVER = "DDE4F0m"


def skirt(s, form):
    """What hangs from the belt: a smock, a wet coat, then the sea."""
    y1, foot = {1: (-.36, (.285, .255)), 2: (-.60, (.350, .320)), 3: (-.845, (.440, .410))}[form]
    pen = s.on("_gown", sky.follow(s.b, "_gown", "hips", -.80, -.05, .46 if form == 3 else .60), like="hips")
    folds = {1: 9, 2: 11, 3: 12}[form]
    hem = (lambda u: .05 * (1 + math.sin(u * 2 * math.pi * 5))) if form == 2 else None
    at = sky.hang(0, 360, .150, y1, (.180, .142), foot, folds, {1: .012, 2: .018, 3: .022}[form], hem, .95)

    def paint(co):
        a = math.atan2(co[0], co[2])
        t = smoothstep(.15, y1, co[1])
        fold = .5 + .5 * math.cos(folds * a)
        if form == 1:
            return blend(rgb("B9C2C8"), rgb("F0F1EE"), fold)
        n = noise.noise(Vector((math.sin(a) * 2.6, co[1] * 7 + a * .9, math.cos(a) * 2.6)))
        c = ramp(("5E8FB8", "2F6C9E", "174A78") if form == 2 else ("9CE2EC", "3BA8CC", "145E9A", "0A2C5E"), min(1, t * (1.05 - .25 * fold)))
        return blend(c, rgb("EAFBFF"), (.35 if form == 2 else .6) * smoothstep(.22, .34, n) * smoothstep(.55, .36, n))
    sky.cloth(pen, at, 48, 7 if form == 3 else 5, paint, "0A2246" if form > 1 else "7D8C98", None)
    if form == 1:
        # Two rows of waves stitched round the hem.
        for t, c in ((.80, "3E9CB4"), (.90, "1F6A8E")):
            pen.add(sky.strip(at, 0, 1, t, t + .045, 72, .004, .006, lambda u: .018 * abs(math.sin(u * math.pi * 14))), c)
        pen.add(sky.strip(at, 0, 1, .955, .985, 48, .004, .007), "team")
        return
    if form == 2:
        pts = [at(i / 40, .97, .004) for i in range(40)]
        w.wet(pen, *w.wave(pts, [Vector((p.x, .0, p.z)) for p in pts], [.075 + .02 * math.sin(i * 1.7) for i in range(40)], ("174A78", "2F86B4", "86D6E6", w.FOAM), True, seed=4, light=True), ink=True)
        pen.add(sky.strip(at, 0, 1, .70, .735, 48, .005, .009), "team")
        return
    # Five breakers wind down the gown and one runs round the floor.
    for j in range(5):
        pts, outs, hs = [], [], []
        n = 22
        for i in range(n):
            t = i / (n - 1)
            u = (j / 5 + .42 * t) % 1.0
            p = at(u, lerp(.06, .93, t), -.012)
            pts.append(p)
            outs.append(Vector((p.x, .02, p.z)))
            hs.append(lerp(.040, .200, t ** .8) * (1 - .6 * smoothstep(.90, 1, t)) * (1 + .12 * math.sin(i * 2.3 + j)))
        w.wet(pen, *w.wave(pts, outs, hs, SEA[:3] + (w.FOAM,), up=(0, 1, 0), wide=.62, seed=10 + j), ink=True)
    pts = [at(i / 44, .985, -.010) for i in range(44)]
    w.wet(pen, *w.wave(pts, [Vector((p.x, 0, p.z)) for p in pts], [.085 + .022 * math.sin(i * 1.9) for i in range(44)], ("0A2C5E", "2C9AC4", "A8ECF2", w.FOAM), True, wide=.55, seed=6, light=True))
    pen.add(sky.strip(at, 0, 1, .80, .828, 48, .010, .012), "team")
    rnd = random.Random(8)
    for i in range(26):
        p = at(rnd.random(), rnd.uniform(.25, .9), .010)
        pen.add(vm.ellipsoid(.009, .009, .009, 6, 4), "FFFFFFg" if i % 3 == 0 else "F2F3F6n", tr(*p))


def top(s, form):
    pen = s.on("torso")
    hips = s.on("hips")
    ys = [.655, .600, .520, .430, .340, .250, .170, .080]
    if form == 1:
        out, _ = B.sheet([-180] * 8, [180] * 8, ys, .014, .010, 28)
        pen.add(out, sky.fade("C4CCD2", "F2F2EE", .15, .5))
        # A rope for a belt, its ends hanging, and the team's light over it.
        for y, ph in ((.118, 0), (.140, 1.6)):
            hips.add(vm.tube([(math.sin(a) * .190, y + .008 * math.sin(a * 9 + ph), math.cos(a) * .152) for a in [2 * math.pi * i / 36 for i in range(37)]], .014, 5), "C8B27E")
        for x, ln in ((.045, .24), (.085, .17)):
            hips.add(vm.tube([(x * .8, .130, .160), (x, .040, .186), (x * 1.2, .130 - ln, .200)], .011, 5), "C8B27E")
            hips.add(vm.ellipsoid(.019, .022, .019, 7, 5), "A8925E", tr(x * 1.2, .130 - ln, .200))
        hips.add(vm.band(.160, .185, .186, .148, 2.4, .014, 28), "team")
        # The capelet, a wave stitched along its edge.
        cols = 33

        def cape(deg, t, lift=0.0):
            r = lerp(.105, .245, t ** .75) + lift
            a = math.radians(deg)
            dip = .035 * math.cos(a * 2) * t
            return Vector((math.sin(a) * r * 1.08, .690 - .215 * t ** 1.3 - dip, math.cos(a) * r * .86))
        grid = [[cape(-180 + 360 * i / (cols - 1), t) for t in (0, .2, .45, .7, 1)] for i in range(cols)]
        a, c = k.shell(grid, .012)
        pen.add(a, lambda co: blend(rgb("5FA8A8"), rgb("A9D8CE"), smoothstep(.48, .68, co[1]) * .8 + .2 * math.sin(math.atan2(co[0], co[2]) * 14)))
        pen.add(c, "2F6A74")
        pen.add(vm.tube([cape(-180 + 360 * i / 60, .90 - .05 * abs(math.sin(i * math.pi / 5)), .008) for i in range(61)], .008, 4), "F4F6F2")
        pen.add(vm.moved(vm.torus(.108, .020, 24, 6), scl(1.02, 1, .94)), "E8E6DC", tr(0, .690, 0))
        pen.add(vm.cylinder(.026, .026, .012, 14, .003), SILVER, tr(0, .600, .196) @ rot(x=62))
        return
    out, _ = B.sheet([-180] * 8, [180] * 8, ys, .016, .012, 30)
    deep = form == 3

    def bodice(co):
        n = noise.noise(Vector((co[0] * 7, co[1] * 11 + co[0] * 8, co[2] * 7)))
        c = ramp(("2F6C9E", "5E9CC4", "A8D4E4") if not deep else ("3BA8CC", "8FDDEA", "DCF8FC"), smoothstep(.10, .64, co[1]))
        return blend(c, rgb("F4FEFF"), .55 * smoothstep(.20, .34, n) * smoothstep(.6, .36, n))
    pen.add(out, bodice)
    # Water folded across the breast, a moonstone where it meets.
    for d in (-1, 1):
        for j in range(3 if deep else 2):
            pts = [B.around(d * lerp(70 - 5 * j, -26 + 3 * j, i / 7), lerp(.630 - .028 * j, .330 - .016 * j, (i / 7) ** 1.1), .026)[0] for i in range(8)]
            w.wet(pen, *w.stream(pts, .022, .016, ("8FDDEA", "E8FBFF", "BDEBF4") if deep else ("2F86B4", "9AD4E6", "5E9CC4"), 6, .7, per=2), ink=True)
    p, n = B.around(0, .345, .040)
    pen.add(vm.ellipsoid(.034, .044, .022, 12, 8), "F2F4FAb", k.place(p, n))
    pen.add(vm.moved(vm.torus(.040, .008, 18, 5), rot(x=90)), SILVER, k.place(p, n) @ scl(1, 1.2, 1))
    hips.add(vm.band(.095, .165, .186, .148, 2.4, .018, 30), SILVER)
    hips.add(vm.band(.116, .144, .192, .154, 2.4, .012, 30), "team")
    # A collar of breaking water.
    pts, outs = w.ring(.120 if not deep else .125, .112, .640, 26)
    w.wet(pen, *w.wave(pts, outs, [(.085 if not deep else .105) * (1 + .18 * math.sin(i * 1.8)) for i in range(26)], SEA[1:] + (w.FOAM,), True, wide=1.0, seed=3, light=not deep), ink=True)
    s.light("torso", (0, .420, -.160), .13)


def stone_moon(s, form):
    pen = s.on("_moon")
    r = .150 if form == 1 else .170
    at = .700
    pen.add(vm.moved(vm.torus(.052, .012, 14, 5), tr(0, -.045, 0)), "C8B27E")
    line = [(0, -.02, 0), (.015, .18, .006), (-.012, .38, -.004), (0, at - r + .01, 0)]
    pen.add(vm.tube(smooth([Vector(p) for p in line], 5), .0075, 5), "F4ECD0n")
    bm, paint = sky.moon(r, "F6F4EA", "A8A89E", 26, 16)
    m = tr(0, at, 0) @ rot(y=30, x=12)
    if form == 1:
        pen.add(bm, paint, m)
        pen.add(vm.moved(vm.torus(.030, .008, 12, 4), rot(x=90)), SILVER, tr(0, at - r - .012, 0))
        for a in (0, 90):
            pen.add(vm.moved(vm.torus(r + .004, .007, 30, 4), rot(x=90, y=a)), "C8B27E", tr(0, at, 0))
        return
    # Cracked: a lit seam all the way round and water running out of it.
    pen.add(bm, paint, m)
    rnd = random.Random(5)
    for a0, turn in ((0, 20), (110, -35), (215, 50)):
        pts = []
        for i in range(10):
            la, lo = math.radians(-60 + 13 * i), math.radians(a0 + turn * math.sin(i * .5) + rnd.uniform(-13, 13))
            pts.append(Vector((math.cos(la) * math.sin(lo), math.sin(la), math.cos(la) * math.cos(lo))) * (r * .985) + Vector((0, at, 0)))
        pen.add(vm.tube(pts, .010, 4, [.003] + [.011] * 8 + [.003]), "7FE6FFg")
    for a, ln in ((25, .30), (150, .22), (265, .26)):
        d = Vector((math.sin(math.radians(a)), 0, math.cos(math.radians(a))))
        w.wet(pen, *w.stream([d * r * .9 + Vector((0, at - .05, 0)), d * r * 1.02 + Vector((0, at - .14, 0)), d * r * .8 + Vector((0, at - .14 - ln * .6, 0)), d * r * .75 + Vector((0, at - .14 - ln, 0))], .020, .008, SEA[2:] + (w.FOAM,), 5, .7, per=2))


def tides(s, form):
    """Two rings of water that go round them, open like a wave about to close."""
    for name, r, span, big, tilt in (("_tide_a", .46, 285, .130, 1), ("_tide_b", .43, 215, .100, -1)):
        pen = s.on(name)
        n = 34
        pts, outs, hs = [], [], []
        for i in range(n):
            t = i / (n - 1)
            a = math.radians(span * t) * tilt
            rr = r + .035 * math.sin(t * 7)
            pts.append(Vector((math.sin(a) * rr, .10 * math.sin(t * 5.0), math.cos(a) * rr)))
            outs.append(Vector((math.sin(a), .1, math.cos(a))))
            hs.append(big * math.sin(math.pi * min(1, .04 + t * .96)) ** .6 * (.55 + .75 * t))
        w.wet(pen, *w.wave(pts, outs, hs, ("125A94", "2C9AC4", "86DCEA", w.FOAM), wide=.75, seed=int(r * 100), light=form == 3), ink=True)
        end = pts[-1]
        rnd = random.Random(int(r * 100))
        w.wet(pen, w.drops([(pts[rnd.randrange(8, n)] + Vector((rnd.uniform(-.05, .05), rnd.uniform(.05, .16), rnd.uniform(-.05, .05))), rnd.uniform(.010, .020)) for _ in range(9)] + [(end + Vector((0, .06, 0)), .022)]), "C8F4FA")


def train(s):
    """The sea at their back: from the shoulders to the floor on two joints."""
    pen = s.on("_train", sky.bend(s.b, "_train", "_train_end", .56, .16))

    def at(u, t, lift=0.0):
        x = u * 2 - 1
        wide = lerp(.150, .400, t ** .85)
        z = -.030 - .155 * t ** 1.3 + .10 * x * x * t - .022 * math.cos(x * math.pi * 2.5) * smoothstep(0, .4, t) - lift
        return Vector((x * wide, .030 - 1.36 * t + .05 * x * x * t, z))

    def paint(co):
        t = smoothstep(.03, -1.33, co[1])
        n = noise.noise(Vector((co[0] * 5, co[1] * 6 + co[0] * 3, 1.5)))
        return blend(ramp(("BDEFF6", "4CB4D4", "1868A6", "0B3468"), t), rgb("F2FDFF"), .6 * smoothstep(.20, .30, n) * smoothstep(.55, .34, n))
    sky.cloth(pen, at, 14, 11, paint, "0B2C58", None)
    pen.add(sky.strip(at, .06, .94, .60, .625, 16, .004, .010), "team")
    # Its edges break: down both sides and along the floor.
    for q in (0, 1):
        pts = [at(q, .04 + .92 * i / 13, -.012) for i in range(14)]
        w.wet(pen, *w.wave(pts, [Vector((q * 2 - 1, 0, -.25))] * 14, [lerp(.035, .095, i / 13) * (1 + .2 * math.sin(i * 2.1)) for i in range(14)], ("1868A6", "4CB4D4", "A8ECF2", w.FOAM), up=(0, 0, -1), wide=.8, seed=20 + q, light=True))
    pts = [at(i / 15, 1.0, -.01) for i in range(16)]
    w.wet(pen, *w.wave(pts, [Vector((0, 0, -1))] * 16, [.090 + .02 * math.sin(i * 2) for i in range(16)], ("0B3468", "2C9AC4", "A8ECF2", w.FOAM), wide=.8, seed=22, light=True))


def halo(s):
    """The moon, broken into a ring. The gap at the top right has its last five stones."""
    pen = s.on("_halo")
    rock = w.mottled(("8E94A6", "C9CEDA", "F6F6F2", "D8DAE0"), 16, 2.0)
    n, rnd = 34, random.Random(12)
    pts, secs = [], []
    for i in range(n):
        t = i / (n - 1)
        a = math.radians(98 + 282 * t)
        r = .037 * (.55 + .45 * min(1, min(t, 1 - t) * 12)) * rnd.uniform(.86, 1.12)
        pts.append((math.sin(a) * .37, math.cos(a) * .37, 0))
        secs.append([(r * math.cos(q) * rnd.uniform(.88, 1.1), r * .72 * math.sin(q)) for q in [2 * math.pi * j / 7 for j in range(7)]])
    pen.add(k.sweep(pts, (0, 0, 1), [[(b_, a_) for a_, b_ in sec] for sec in secs]), rock)
    lit = [(math.sin(a) * .328, math.cos(a) * .328, 0) for a in [math.radians(104 + 270 * i / 30) for i in range(31)]]
    pen.add(vm.tube(lit, .0085, 5, [.002] + [.0085] * 29 + [.002]), "team")
    for a in (130, 172, 214, 262, 305, 344):
        q = math.radians(a)
        for z in (-1, 1):
            pen.add(vm.ellipsoid(.017, .017, .006, 8, 4), "8288A0", tr(math.sin(q) * .37, math.cos(q) * .37, .026 * z))
    for i in range(5):
        r = (.034, .028, .036, .024, .031)[i]
        bit = vm.deform(vm.ellipsoid(r, r * .85, r * .8, 7, 5), lambda v: v * (1 + .22 * math.sin(v.x * 130 + i * 2) * math.cos(v.y * 110)))
        s.on("_halo_bits[%d]" % i).add(bit, rock, flat=True)
    for q in (-1, 1):
        pen.add(vm.tube([(.05 * q, -.16, .03), (.11 * q, -.27, .01), (.14 * q, -.335, 0)], .011, 6), SILVER)


def crests(s):
    for q, name in ((1, "_crest_l"), (-1, "_crest_r")):
        pen = s.on(name)
        pts, outs, hs = [], [], []
        for i in range(12):
            t = i / 11
            a = math.radians(lerp(-68, 68, t))
            pts.append(Vector((q * (.005 + .055 * math.cos(a)), -.045 - .02 * abs(math.sin(a)), .13 * math.sin(a))))
            outs.append(Vector((q * math.cos(a) * 1.3, 0, .55 * math.sin(a))))
            hs.append(.185 * math.cos(a * .82) ** .8)
        w.wet(pen, *w.wave(pts, outs, hs, SEA[1:] + (w.FOAM,), wide=.95, seed=30 + q), ink=True)
        w.wet(pen, w.drops([((.17 * q, .13, .03), .014), ((.20 * q, .08, -.04), .011), ((.15 * q, .16, -.05), .010)], 3), "E4FAFF")


def cuffs(s, form):
    """Sleeves that run out as water at the wrist."""
    for q, a in ((1, "arm_l"), (-1, "arm_r")):
        pen = s.on(a)
        if form == 1:
            pen.add(vm.band(-.385, -.350, .084, .084, 2, .016, 16), "5FA8A8")
            continue
        top_, low, r0, r1 = (-.340, -.480, .080, .110) if form == 2 else (-.300, -.520, .078, .150)
        rows = [[Vector((math.sin(2 * math.pi * i / 16) * r, y, math.cos(2 * math.pi * i / 16) * r - .25 * (r - r0))) for y, r in ((top_, r0), (lerp(top_, low, .5), lerp(r0, r1, .35)), (low, r1))] for i in range(17)]
        o_, c = k.shell(rows, .010)
        w.wet(pen, o_, lambda co: ramp(("125A94", "4CB4D4", "D2F6FA"), smoothstep(top_, low, co[1])), ink=True)
        pen.add(c, "0B3468")
        ring_ = [r[2] for r in rows[:-1]]
        w.wet(pen, *w.wave(ring_, [Vector((p.x, 0, p.z)) for p in ring_], [.035 + .010 * math.sin(i * 2.2) for i in range(16)], ("4CB4D4", "8FE0EA", "D8F8FC", w.FOAM), True, up=(0, -1, 0), seed=40 + form, light=True))


def build(b, form):
    s = Skin(b, __file__, form)

    def change(p):
        if form == 3 and p["color"] is not None and p["i"] in (95, 113):
            return False
        # The loose stones round them are moon, not hull.
        if "debris" in p["by"] and p["role"].startswith("rgb:FFFFFF"):
            p["role"], p["color"] = "rgb:FFFFFF+ink", w.mottled(PEARL, 14, p["i"])
        return True
    drop = ["pack", "cloths", "salvage"] + list(range(2, 36)) + [36, 206, 207, 208, 209, 210, 91, 75, 76, 89, 90, 101, 119]
    if form == 3:
        drop += list(range(64, 72)) + list(range(79, 86)) + list(range(97, 101)) + list(range(115, 119)) + list(range(102, 108)) + list(range(120, 126))
    s.body(drop=drop, change=change)
    skirt(s, form)
    top(s, form)
    cuffs(s, form)
    if form < 3:
        stone_moon(s, form)
    else:
        train(s)
        halo(s)
        crests(s)
    if form == 2:
        tides(s, form)
    _desert.slim(b, 26500)
