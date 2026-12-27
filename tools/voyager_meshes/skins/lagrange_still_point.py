"""Still Point (Flagship): Lagrange as somebody who has all the time there is.

Form 1, Five Beads: a monk in saffron over umber, a round straw hat on her back,
singing bowls on her shoulders and five big wooden beads in the air round her.
Form 2, Five Planets: the robe is the night, the beads are worlds on thin rings.
Form 3, Stopped Worlds: a robe of pearl light, a sun behind her head and a whole
solar system standing still.
The closed eyes on her visor are the same in every form.
"""

import math

import bmesh
import numpy as np
import skinkit
import vm
from skinkit import Skin
from vm import Vector, lerp, rot, scl, smoothstep, tr
from voyagers import o6kit as k

from skins import _orbits as o
from skins._court import legs, slim
from skins._silk import smooth, streamer

LOOKS = [
    dict(under="5B2E1C", under2="7A4024", cloth="F09A22", cloth2="D9761A", trim="FFD37A", dark="3A2016", metal="D9A648", skin="C98A4A", glow="FFD98A", eye="FFE7B0"),
    dict(under="1B2350", under2="2A3672", cloth="35479E", cloth2="22306F", trim="E9C46A", dark="10142E", metal="D9B25A", skin="3A4A8C", glow="9FC4FF", eye="CFE2FF"),
    dict(under="F3EEE2", under2="DCD8E8", cloth="FFF9EC", cloth2="E9E2F2", trim="F2C65A", dark="8E93B8", metal="F0CC74", skin="E9E4DA", glow="FFE9B0", eye="FFD27A"),
]
WORLDS = [
    (["C8683A", "E39A5C", "B0522C", "F0BC84"], .080), (["land", "2F6FC4", "D9C58A", "F2F6FF"], .094), (["D9B98A", "F1DFB8", "B98E5E", "EAC994"], .108),
    (["8FC7E8", "D6EEFF", "6FA6D6"], .076), (["7C5CC4", "B79AF0", "5B3FA0", "9C7BE0"], .088)]


def build(b, form):
    s = Skin(b, __file__, form)
    s.look, s.rng = LOOKS[form - 1], np.random.default_rng(form)
    base(s)
    head(s, form)
    robes(s, form)
    arms(s, form)
    scarf(s, form)
    halo(s, form)
    if form == 3:           # all her cloth is a little brighter than paint
        for p in b.pieces:
            if p["role"] == "rgb:FFFFFF+ink" and p["color"] is not None and min(p["color"](p["bm"].verts[:][0].co)) > .5:
                p["role"] = "rgb:FFFFFF+bright+ink"
    (beads, planets, stopped)[form - 1](s)
    if form == 3:
        slim(b, .80, 260)


def base(s):
    c = s.look
    s.body(drop=["pack", "wing", "buoy", "tabard", "coil", "gyro", "@head"] + list(range(1, 42)) + list(range(90, 97)) + list(range(99, 105)) + list(range(106, 113)) + list(range(115, 121))
           + list(range(122, 133)) + [134, 135, 136, 137, 140, 141] + list(range(154, 165)) + [166, 167, 168, 169, 172, 173],
           change=o.dress({"hull": c["under"], "958A66": c["under2"], "trim": c["dark"], "17191A": c["dark"], "B0834F": c["skin"]}, c["dark"]))


# ------------------------------------------------------------------ head

def head(s, form):
    c = s.look
    shell = ("E8C48C", o.speckle("2C3A7C", "1A2352", 4, 3), "FBF6EA")[form - 1]
    glass = (("2A150C", "6B3A1C"), ("0A0F28", "24357A"), ("C9B27C", "FFF3D0"))[form - 1]
    o.helmet(s, shell, glass, r=.180, wide=.126, brow=.088, seal=c["dark"], rim=c["metal"] + "m")
    # Closed eyes: two calm curves of light, and one dot between the brows.
    ink = c["eye"] + "g" if form < 3 else "8A5A1C"
    for q in (1, -1):
        o.visor_line(s, 11 * q, 39 * q, 4, ink, r=.1715, w=.0070, bow=-9)
    o.glints(s, "head", [(0, 19, .012)], ink, r=.168)
    s.on("head").add(vm.torus(.150, .026, 22, 7), c["cloth"], local=tr(0, -.150, 0) @ scl(1, .9, 1))
    # The crown of the head: a seam, or stars, or a ring of gold.
    if form == 1:
        s.on("head").add(vm.tube([Vector((0, .015 + math.sin(a) * .186, math.cos(a) * .184)) for a in [math.radians(44 + 12 * i) for i in range(11)]], .006, 5), c["metal"] + "m")
        dots = [(x, z) for x in (-.034, 0, .034) for z in (.050, .012)]
        s.on("head").add(vm.merge(*[vm.moved(vm.ellipsoid(.009, .005, .009, 6, 4), tr(x, .015 + math.sqrt(.184 ** 2 - x * x - z * z), z)) for x, z in dots]), c["under"])
    elif form == 2:
        pts = []
        for i in range(26):
            y = float(s.rng.uniform(.25, .98))
            a = float(s.rng.uniform(0, 6.283))
            q = math.sqrt(1 - y * y)
            d = Vector((math.sin(a) * q, y, math.cos(a) * q))
            pts.append((Vector((0, .015, 0)) + d * .183, d))
        o.specks(s, "head", pts, "DCE8FFg", (.007, .010, .016))
        s.on("head").add(o.arc(.176, 0, 360, .012, .014, 30), c["metal"] + "m", local=tr(0, .098, 0) @ rot(x=-8) @ scl(.93, 1, .93))
    else:
        for i in range(5):
            m = tr(0, .015, 0) @ rot(y=-52 + 26 * i) @ rot(x=-46)
            s.on("head").add(vm.ellipsoid(.016 if i == 2 else .012, .016 if i == 2 else .012, .008, 10, 6), (c["glow"] + "g", "9CC8FFg", "FFE9B0g", "9CC8FFg", c["glow"] + "g")[i], local=m @ tr(0, 0, .186))
        s.on("head").add(o.arc(.178, 0, 360, .012, .016, 30), c["metal"] + "m", local=tr(0, .108, 0) @ rot(x=-10) @ scl(.90, 1, .90))


# ------------------------------------------------------------------ robes

def robes(s, form):
    c, b = s.look, s.b
    rule = legs(b)
    t = s.on("torso")
    under = o.upward([c["under"], c["under2"]], .9, 1.5)
    t.add(o.robe([(.735, .150, .142), (.70, .215, .175), (.655, .300, .205), (.55, .330, .232), (.40, .334, .240), (.24, .318, .236), (.08, .300, .224)], 7, .006, cols=30), under)
    # The skirt: under robe down to the shins, the bright cloth over it.
    hips = s.on("hips", weights=rule)
    low = [(.09, .290, .214), (-.06, .318, .238), (-.22, .336, .256), (-.40, .350, .270), (-.60, .362, .284)]
    hips.add(o.robe(low, 11, .014, cols=38, seed=1), c["under"] if form < 3 else o.upward(["A9B8F0", "E6E6F6", "FFFBF0"], .28, .92))
    hips.add(vm.tube(o.edge_line(low, 4, .003, cols=38, folds=11, deep=.014, seed=1), .011, 5), c["trim"] + "m")
    top = [(.10, .305, .230), (-.05, .336, .258), (-.20, .356, .278), (-.36, .372, .296)]
    hem = lambda d: -.09 * math.cos(math.radians(d - 60))
    fade = {1: o.upward([c["cloth2"], c["cloth"], c["cloth"]], .40, .96), 2: o.upward(["5B74D8", c["cloth"], c["cloth2"]], .38, .96), 3: o.upward(["8FA8F2", "D9DDF6", "FFFAEE"], .40, .92)}[form]
    hips.add(o.robe(top, 8, .016, cols=38, hem=hem), fade)
    hips.add(vm.tube(o.edge_line(top, 3, .003, cols=38, folds=8, deep=.016, hem=hem), .011, 5), c["trim"] + "m")
    # The outer cloth crosses from the left shoulder to the right hip.
    line = lambda d: .47 + .235 * math.sin(math.radians(d + 8))
    rad = lambda y: (lerp(.352, .240, smoothstep(.56, .74, y)), lerp(.258, .184, smoothstep(.56, .74, y)))
    grid = []
    for i in range(33):
        d = lerp(-180, 180, i / 32)
        col = []
        for j in range(6):
            v = j / 5
            y = lerp(line(d), .075, v)
            rx, rz = rad(y)
            f = .007 * math.sin(math.radians(d) * 6 + v * 7) * (1 - v * .4)
            col.append(o.around(d, rx + f, rz + f, y))
        grid.append(col)
    t.add(o.sheet(grid, .012), {1: o.upward([c["cloth2"], c["cloth"]], .95, 1.5), 2: o.upward([c["cloth2"], c["cloth"]], .95, 1.5), 3: "FFFAEE"}[form])
    t.add(vm.tube([o.around(d, rad(line(d))[0] + .006, rad(line(d))[1] + .006, line(d)) for d in range(-180, 181, 15)], .012, 6), c["trim"] + "m")
    for q in range(3):      # soft folds that follow it
        t.add(vm.tube([o.around(d, rad(line(d) - .07 * (q + 1))[0] + .006, rad(line(d) - .07 * (q + 1))[1] + .006, line(d) - .07 * (q + 1) - .02 * math.sin(math.radians(d + 8))) for d in range(-128 + 14 * q, 129 - 14 * q, 12)], .0075, 5, None), c["cloth2"])
    # The clasp on the left of the chest, and the belt.
    m = k.place(o.around(38, rad(.60)[0] + .012, rad(.60)[1] + .012, .585), o.around(38, 1, 1, .2))
    t.add(vm.moved(vm.torus(.042, .011, 18, 6), rot(x=90)), c["metal"] + "m", local=m)
    t.add(vm.ellipsoid(.024, .024, .012, 12, 6), c["glow"] + "g", local=m)
    t.add(o.robe([(.135, .318, .240), (.06, .318, .242)], 4, .002, cols=30, thick=.016), c["dark"] if form < 3 else c["metal"] + "m")
    s.band("torso", (0, .098, 0), .326, (1, .765), thick=.011)
    # Team light over the back and shoulders, where the robe hides her own.
    t.add(vm.tube([o.around(d, .226, .182, .702) for d in range(-180, 181, 12)], .010, 5), "team")
    s.light("torso", (0, .46, -.262), .17, turn=(-3, 0, 0))
    # What hangs from the belt in front and behind.
    for node, z, turn in (("_tabard_f", 1, 0), ("_tabard_b", -1, 180)):
        n = 7
        pts = [Vector((0, -.70 * i / n, .062 + .075 * (i / n) ** .8 + .006 * math.sin(i * 1.3))) for i in range(n + 1)]
        widths = [lerp(.105, .185, i / n) for i in range(n + 1)]
        p = s.on(node)
        p.add(streamer(pts, Vector((1, 0, 0)), widths, .012), c["cloth"] if form == 1 else fade_local(form), local=rot(y=turn))
        for e in (1, -1):
            p.add(vm.tube([Vector((e * w / 2, q.y, q.z)) for q, w in zip(pts, widths)], .007, 5), c["trim"] + "m", local=rot(y=turn))
        mark(s, p, rot(y=turn) @ tr(0, -.40, .128), form)
        if form > 1:
            p.add(vm.merge(*[vm.moved(vm.ellipsoid(.008, .008, .005, 6, 4), rot(y=turn) @ tr(x, y, .130)) for x, y in ((-.05, -.22), (.03, -.16), (.055, -.56), (-.04, -.60), (.0, -.29))]), c["glow"] + "g")


def fade_local(form):
    stops = ["5B74D8", "35479E", "22306F"] if form == 2 else ["9FB4F4", "DCE0F8", "FFFAEE"]
    return o.upward(stops, -.70, 0)


def mark(s, p, m, form):
    """Her sign: one point with five on a ring round it."""
    c = s.look
    dark = c["under"] if form == 1 else c["trim"] + "m"
    p.add(vm.moved(vm.torus(.052, .0055, 24, 5), rot(x=90)), dark, local=m)
    p.add(vm.merge(*[vm.moved(vm.ellipsoid(.012, .012, .006, 8, 5), rot(z=72 * i) @ tr(0, .052, .002)) for i in range(5)]), dark, local=m)
    p.add(vm.ellipsoid(.018, .018, .008, 10, 5), c["glow"] + "g", local=m)


def arms(s, form):
    c = s.look
    for side, q in (("l", 1), ("r", -1)):
        bare = side == "r"
        cloth = {1: c["under"] if bare else o.upward([c["cloth2"], c["cloth"]], .9, 1.5), 2: c["cloth2"] if bare else c["cloth"], 3: "E9E6F6" if bare else "FFFAEE"}[form]
        o.sleeve(s, "arm_" + side, cloth, c["trim"] + "m", c["dark"], .015, -.36, .108, .172, .070, .010)
        s.on("arm_" + side).add(vm.ellipsoid(.150, .085, .128, 16, 8), cloth, local=tr(-.022 * q, .008, 0) @ rot(z=-16 * q))
        s.band("arm_" + side, (0, -.115, 0), .116, (1, 1.06), thick=.010)
        # The end of the sleeve hangs from the wrist.
        n = 5
        pts = [Vector((0, -.26 * i / n, -.075 - .030 * math.sin(math.pi * i / n))) for i in range(n + 1)]
        p = s.on("_sleeve_" + side)
        p.add(streamer(pts, Vector((1, 0, 0)), [lerp(.150, .085, i / n) for i in range(n + 1)], .012), cloth if isinstance(cloth, str) else c["cloth"])
        p.add(vm.tube([(-.043, -.26, -.075), (.043, -.26, -.075)], .010, 5), c["trim"] + "m")
        # A string of small beads round the wrist.
        s.on("hand_" + side).add(vm.merge(*[vm.moved(vm.ellipsoid(.013, .013, .013, 5, 3), tr(math.cos(a) * .072, .055, math.sin(a) * .072)) for a in [2 * math.pi * i / 11 for i in range(11)]]), "8A4A22" if form == 1 else c["metal"] + "m")
        # On the shoulder: a singing bowl, later a moon in a thin ring. The right one is thrown.
        p = s.on("_buoys[%d]" % (0 if side == "l" else 1))
        if form == 1:
            p.add(skinkit.turned([(0, -.055), (.045, -.050), (.088, -.012), (.098, .040), (.088, .040), (.078, -.004), (.040, -.036), (0, -.040)], 18), c["metal"] + "m")
            p.add(vm.torus(.093, .007, 20, 5), c["trim"] + "g", local=tr(0, .040, 0))
            p.add(vm.torus(.086, .005, 20, 4), c["dark"], local=tr(0, .008, 0))
            p.add(vm.torus(.052, .020, 14, 6), c["under2"], local=tr(0, -.052, 0))
            p.add(vm.tube([(-.05, .035, .05), (.055, .105, -.04)], .010, 6), "8A4A22")
        else:
            bm, fn = o.world(.070, ["D9DEEC", "AEB6CE", "F3F6FF"] if form == 2 else ["FFFDF4", "F2E3BE", "FFFFFF"], 3 + q)
            p.add(bm, fn, local=tr(0, .045, 0) @ rot(z=16 * q))
            p.add(vm.torus(.104, .006, 26, 5), c["metal"] + "m", local=tr(0, .045, 0) @ rot(z=-22 * q, x=10))
            p.add(vm.ellipsoid(.012, .012, .012, 7, 5), c["glow"] + "g", local=tr(0, .045, 0) @ rot(z=-22 * q, x=10) @ tr(0, 0, .104))


def scarf(s, form):
    """Two long ends of cloth behind the shoulders, on her fins."""
    c = s.look
    for i, q in ((0, -1), (1, 1)):
        n = 9
        pts = [Vector((.012 * q * j / n, .10 - .66 * j / n, -.060 - .075 * math.sin(math.pi * .55 * j / n) + .012 * math.sin(j * 1.5))) for j in range(n + 1)]
        widths = [lerp(.110, .165, j / n) for j in range(n + 1)]
        p = s.on("_fins[%d]" % i)
        paint = {1: o.upward(["C8621A", "F09A22", "F7B048"], -.56, .1), 2: o.upward(["7F98F0", "35479E", "1B2350"], -.56, .1), 3: o.upward(["7E9AF0", "C9D3FA", "FFFAEE"], -.56, .1)}[form]
        p.add(streamer(pts, Vector((1, 0, 0)), widths, .012), paint)
        p.add(vm.tube([(pts[-1] + Vector((x, 0, 0))) for x in (-.08, .08)], .011, 5), c["trim"] + "m")
        p.add(vm.tube([(q_ + Vector((w / 2 * q, 0, 0))) for q_, w in zip(pts, widths)], .006, 5), c["trim"] + "m")
        p.add(vm.moved(k.bar(.12, .022, .006), tr(.010 * q, -.36, pts[7].z - .010)), "team")
        if form > 1:
            stars = [(Vector((float(s.rng.uniform(-.05, .05)), -.05 - .06 * j, -.145 + .02 * math.sin(j))), (0, 0, -1)) for j in range(9) if j != 5]
            o.specks(s, "_fins[%d]" % i, stars, "E9F0FFg" if form == 2 else "FFE2A0g", (.008, .012, .018), 5 + i)


def halo(s, form):
    c = s.look
    p = s.on("_halo")
    if form == 1:       # a round straw hat on her back, under the nape
        m = tr(0, -.235, -.105) @ rot(x=-82)
        rows = [(.004, .115), (.060, .098), (.130, .066), (.200, .026), (.232, .0), (.222, -.006), (.120, .050), (.0, .095)]
        straw = lambda w: o.blend("D9B368", "B98A42", .5 + .5 * math.sin(math.hypot(w[0], w[2]) * 210))
        p.add(skinkit.turned(rows, 26), straw, local=m)
        for r, y in ((.232, .0), (.130, .069)):
            p.add(vm.torus(r, .006, 26, 5), c["under"], local=m @ tr(0, y, 0))
        p.add(vm.torus(.226, .007, 26, 5), "team", local=m @ tr(0, .008, 0))
    elif form == 2:
        for r, w in ((.285, .0055), (.245, .0035)):
            p.add(vm.moved(vm.torus(r, w, 44, 5), rot(x=90)), c["metal"] + "m")
        p.add(vm.merge(*[vm.moved(vm.ellipsoid(.011 if i % 3 else .020, .011 if i % 3 else .020, .010, 8, 5), rot(z=30 * i) @ tr(0, .265, 0)) for i in range(12)]), c["glow"] + "g")
    else:               # the sun, thin and quiet
        for r, w, col in ((.300, .0065, c["metal"] + "m"), (.236, .0045, c["metal"] + "m")):
            p.add(vm.moved(vm.torus(r, w, 48, 5), rot(x=90)), col)
        p.add(vm.moved(vm.torus(.268, .013, 44, 5, .5), rot(x=90)), "FFE2A0g")
        for i in range(24):
            ln = (.105, .050, .070, .050)[i % 4]
            p.add(vm.slab([(-.013, .305), (.013, .305), (.002, .305 + ln), (-.002, .305 + ln)], .010, .002, 1), c["metal"] + "m" if i % 2 == 0 else "FFE2A0g", local=rot(z=15 * i), flat=True)


# ------------------------------------------------------------------ what circles her

R = .60


def beads(s):
    c = s.look
    s.on("_gyro").add(vm.torus(R, .0055, 44, 4), c["under"])
    grain = lambda w: o.blend("A35A2A", "6E3616", .5 + .5 * math.sin(w[1] * 150 + 9 * w[0]))
    for i in range(5):
        p = s.on("_beads[%d]" % i)
        m = o.on_ring(72 * i, R)
        p.add(vm.ellipsoid(.076, .070, .076, 18, 11), grain, local=m @ rot(z=90))
        for q in (1, -1):
            p.add(vm.torus(.026, .010, 12, 5), c["metal"] + "m", local=m @ rot(z=90) @ tr(0, .064 * q, 0))
        p.add(vm.moved(vm.torus(.036, .0045, 16, 4), rot(x=90)), c["trim"] + "g", local=m @ tr(0, 0, .070))
        p.add(vm.ellipsoid(.010, .010, .005, 8, 5), c["trim"] + "g", local=m @ tr(0, 0, .076))
    # Small ones between, on the cord.
    s.on("_gyro").add(vm.merge(*[vm.moved(vm.ellipsoid(.019, .019, .019, 6, 4), o.on_ring(72 * i + d, R)) for i in range(5) for d in (14, 21, 28, 44, 51, 58)]), "8A4A22")


def planet(s, node, m, i, grow=1.0, pearl=False):
    kind, r = WORLDS[i]
    r *= grow
    bm, fn = o.world(r, kind, 2.0 + i * 1.7, 16, 10)
    p = s.on(node)
    p.add(bm, fn, local=m @ rot(z=(12, 20, -24, 8, -16)[i]))
    if i == 2:          # the one with rings
        p.add(o.arc(r * 1.55, 0, 360, r * .34, .006, 24), "E8CFA0", local=m @ rot(z=-24, x=10))
        p.add(o.arc(r * 1.92, 0, 360, r * .14, .005, 24), "C49C68", local=m @ rot(z=-24, x=10))
    if i in (1, 4):     # and two with moons
        p.add(vm.ellipsoid(.020, .020, .020, 9, 6), "D9DEEC", local=m @ tr(r * 1.05, r * .95, .02))
    return r


def planets(s):
    c = s.look
    s.on("_gyro").add(vm.torus(R, .0050, 52, 4), c["glow"] + "g")
    s.on("_gyro").add(vm.torus(R + .034, .0026, 52, 4), c["metal"] + "m")
    for i in range(5):
        planet(s, "_beads[%d]" % i, o.on_ring(72 * i, R), i)


def stopped(s):
    c = s.look
    s.on("_gyro").add(vm.torus(R, .0050, 52, 4), "FFE2A0g")
    s.on("_gyro").add(o.arc(R, 0, 360, .010, .006, 52), c["metal"] + "m")
    for i in range(5):
        m = o.on_ring(72 * i, R)
        r = planet(s, "_beads[%d]" % i, m, i, 1.16)
        # What holds it still: a thin square frame of light standing round it.
        p = s.on("_beads[%d]" % i)
        p.add(vm.torus(r * 1.26, .0036, 26, 4), c["metal"] + "mn", local=m @ rot(z=(24, -18, 0, -30, 14)[i], x=12))
        p.add(vm.merge(*[vm.moved(k.bar(.007, .040, .007), tr(0, q * r * 1.40, 0)) for q in (1, -1)]), "FFE2A0g", local=m)
    # The inner ring and the tilted outer one, each with moons that stopped too.
    lean = rot(x=16, z=-13)
    s.on("_orbit_out").add(vm.torus(.79, .0045, 56, 4), "FFE2A0g", local=lean)
    for i, (a, size, kind) in enumerate(((20, .040, ["C9D2EA", "8E9AC2"]), (118, .056, ["F0C27A", "D98E4A", "FFE0AC"]), (206, .034, ["D6EEFF", "8FC7E8"]), (298, .048, ["E3A6C8", "B878B0", "F2C9E0"]))):
        bm, fn = o.world(size, kind, i + 9, 14, 9)
        s.on("_orbit_out").add(bm, fn, local=lean @ o.on_ring(a, .79))
        s.on("_orbit_out").add(vm.torus(size * 1.5, .0035, 20, 4), c["metal"] + "m", local=lean @ o.on_ring(a, .79) @ rot(z=25))
    lean = rot(x=-9, z=8)
    s.on("_orbit_in").add(vm.torus(.455, .0040, 44, 4), c["metal"] + "m", local=lean)
    s.on("_orbit_in").add(vm.merge(*[vm.moved(vm.ellipsoid(r, r, r, 10, 7), lean @ o.on_ring(a, .455)) for a, r in ((35, .022), (98, .015), (160, .026), (250, .018), (322, .013))]), "FFF3D0g")
