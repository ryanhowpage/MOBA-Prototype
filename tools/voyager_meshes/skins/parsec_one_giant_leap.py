"""One Giant Leap (Flagship): Parsec the high jumper.

Form 1, Track Athlete: singlet, number bib, headband over a sealed helmet,
striped jacket round the waist and running shoes with little wings.
Form 2, Folded Boots: boots folded out of space itself, sharp violet paper with
light in the creases, and folded wings on a small pack.
Form 3, Star Leaper: a body of night full of stars, a glowing visor, and a
small spiral galaxy turning round each boot.
"""

import math

import bmesh
import numpy as np
import skinkit
import vm
from skinkit import Skin, rgb
from vm import Vector, lerp, rot, scl, smoothstep, tr
from voyagers import o6kit as k
from voyagers import parsec as pc

from skins import _orbits as o
from skins import null_broken_idol as idol
from skins._clockwork import digits
from skins._court import slim
from skins._silk import smooth, streamer

LOOKS = [
    dict(suit="F2EFE6", main="FF9A2E", second="1F7F96", dark="22303C", trim="FFD98A", metal="C9D0DA", skin="E8E4DA", glow="FFB45A", lamp="FFE2A8"),
    dict(suit="CFCBF4", main="7C6CF0", second="4A3AC8", dark="191638", trim="B9C6FF", metal="AEB8E8", skin="CFCBF4", glow="9FB4FF", lamp="EAF2FF"),
    dict(suit="1A1846", main="C9BEFF", second="8F7CFF", dark="0C0A24", trim="FFE2A0", metal="E4DCFF", skin="2A2668", glow="BFAEFF", lamp="FFFFFF"),
]


def build(b, form):
    s = Skin(b, __file__, form)
    s.look, s.rng = LOOKS[form - 1], np.random.default_rng(70 + form)
    base(s, form)
    head(s, form)
    top(s, form)
    pack(s, form)
    board(s, form)
    trail(s, form)
    if form == 1:
        shoes(s)
    else:
        folded(s, form)
    if form == 2:
        wings(s, form)
    if form == 3:
        wings(s, form)
        galaxies(s)
        idol.stars(b, 130)


def base(s, form):
    c = s.look
    keep_pistons = [42, 62]
    s.body(drop=["shield", "drive", "straps", "flap", "@head", "web", "pad"] + list(range(5, 34)) + [i for i in list(range(36, 54)) + list(range(56, 74)) if i not in keep_pistons and form > 1]
           + ([36, 37, 38, 39, 40, 45, 46, 47, 48, 53, 56, 57, 58, 59, 60, 65, 66, 67, 68, 73] if form == 1 else []) + [76, 77, 78, 79, 82, 90, 91, 92, 93, 96, 97],
           change=o.dress({"hull": c["suit"] if form < 3 else idol.sky(.30), "trim": c["dark"], "paint2": c["main"], "accent": c["trim"], "625B6E": c["second"] if form < 3 else idol.sky(.05), "9DA3AD": c["metal"] + "m", "19171E": c["dark"],
                           **{n: c["main"] if form == 1 else c["suit"] if form == 2 else idol.sky(.1) for n in range(5)}, 34: c["skin"] if form == 1 else "C4BFF2" if form == 2 else idol.sky(.30), 54: c["skin"] if form == 1 else "C4BFF2" if form == 2 else idol.sky(.30)}, c["dark"]))


# ------------------------------------------------------------------ head

def head(s, form):
    c = s.look
    if form == 1:
        o.helmet(s, "F7F4EC", ("1B3A4A", "5FC4D6"), rim=c["dark"], seal=c["dark"], wide=.132, brow=.096)
        o.glints(s, "head", [(-22, 13, .012), (-29, 5, .006)], "F0FFFFg")
        band, knot = c["main"], c["main"]
    elif form == 2:
        o.helmet(s, "E2E0FA", ("16123C", "8FA0FF"), rim=c["trim"] + "m", seal=c["dark"], wide=.132, brow=.096)
        o.visor_line(s, -36, 36, 6, c["lamp"] + "g", w=.007, bow=-9)
        band, knot = c["trim"], c["main"]
        for i, (yaw, up, z) in enumerate(((-64, 38, 20), (64, 38, -20), (-118, 30, 10), (118, 30, -10), (180, 44, 0), (0, 76, 0))):
            a, e = math.radians(yaw), math.radians(up)
            d = Vector((math.sin(a) * math.cos(e), math.sin(e), math.cos(a) * math.cos(e)))
            facet(s.on("head"), k.place(Vector((0, .015, 0)) + d * .188, d) @ rot(z=z), .078, .078, .020, c, i)
    else:
        o.helmet(s, idol.sky(.34), ("8F7CFF", "F4F0FF"), rim=c["trim"] + "m", seal=c["dark"], wide=.132, brow=.096)
        glass = s.b.pieces[-3]
        glass["role"], glass["color"] = "glow:CFC4FF", None
        band, knot = "FFE2A0g", "FFE2A0g"
        for i in range(5):      # a brow of light, swept back
            a = lerp(-50, 50, i / 4)
            m = k.place(o.around(a, .182, .184, .118), o.around(a, 1, 1, .8))
            s.on("head").add(k.crystal((.060, .080, .115, .080, .060)[i], .013, 4), c["trim"] + "m" if i % 2 else "FFE2A0g", local=m @ rot(x=-46), flat=True)
    # The headband, tied behind.
    s.on("head").add(o.arc(.187, 0, 360, .012, .036 if form == 1 else .018, 32), band, local=tr(0, .098, 0) @ rot(x=-7) @ scl(.925, 1, .925))
    if form == 1:
        s.on("head").add(o.arc(.190, 0, 360, .012, .010, 32), "F7F4EC", local=tr(0, .098, 0) @ rot(x=-7) @ scl(.925, 1, .925))
    s.on("head").add(vm.ellipsoid(.030, .026, .020, 10, 6), knot, local=tr(0, .070, -.186))
    for name, q, ln in (("_band_l", 1, .34), ("_band_r", -1, .27)):
        ln *= (1, 1.05, 1.35)[form - 1]
        n = 8
        pts = [Vector((q * (.012 + .055 * j / n), -ln * .72 * j / n + .020 * math.sin(j * 1.1), -ln * .50 * (j / n) ** .9)) for j in range(n + 1)]
        w = [lerp(.030, (.052, .046, .040)[form - 1], j / n) if form < 3 else lerp(.034, .004, j / n) for j in range(n + 1)]
        s.on(name).add(streamer(pts, Vector((1, .3, 0)), w, .008), band if form != 2 else c["main"])
        if form == 1:
            s.on(name).add(streamer([p + Vector((0, 0, -.0045)) for p in pts[6:]], Vector((1, .3, 0)), [.052] * 3, .010), "F7F4EC")


def facet(pen, m, w, h, up, c, i, glow=True):
    """One fold of paper space: a kite with a ridge, and light along the crease."""
    pts = [Vector((0, -h, 0)), Vector((w * .62, 0, 0)), Vector((0, h, 0)), Vector((-w * .62, 0, 0)), Vector((0, -h * .1, up)), Vector((0, h * .4, up * .6)), Vector((0, 0, -.006))]
    pen.add(k.shard(pts, 0), (c["main"], c["second"], c["skin"])[i % 3], local=m, flat=True)
    if glow:
        pen.add(vm.tube([(0, -h, .002), (0, -h * .1, up + .002), (0, h * .4, up * .6 + .002), (0, h, .002)], .0042, 4), c["glow"] + "g", local=m)


# ------------------------------------------------------------------ singlet, bib, arms

def top(s, form):
    c = s.look
    t = s.on("torso")
    rows = [(.690, .158, .128), (.62, .250, .180), (.50, .272, .200), (.36, .240, .186), (.22, .218, .168), (.10, .218, .164)]
    if form == 1:
        scoop = lambda u, v: -.090 * max(0, 1 - v * 2.2) * math.exp(-((u - .5) / .13) ** 2)
        t.add(o.wrap(-180, 180, rows, .012, 32, cut=scoop), c["main"])
        for q in (1, -1):       # side stripes
            for d, col in ((82, "F7F4EC"), (98, c["second"])):
                t.add(vm.ribbon([o.around(d * q, rx + .008, rz + .008, y) for y, rx, rz in rows[1:]], [o.around(d * q, 1, 1, 0) for _ in rows[1:]], .030, .006), col)
        t.add(o.wrap(-180, 180, [(.118, .214, .162), (.062, .214, .162)], .014, 24), c["dark"])
    elif form == 2:
        t.add(o.wrap(-180, 180, rows, .012, 24), "D3D0F6")
        for i, (d, y, z) in enumerate(((0, .545, 0), (-32, .50, 24), (32, .50, -24), (-62, .555, 44), (62, .555, -44), (-20, .37, 8), (20, .37, -8), (0, .30, 0), (-50, .36, 18), (50, .36, -18))):
            n = o.around(d, 1, 1.1, .05)
            facet(t, k.place(o.around(d, .262, .192, y), n) @ rot(z=z), .088, .098, .030, c, i)
        t.add(o.wrap(-180, 180, [(.118, .214, .162), (.062, .214, .162)], .014, 24), c["metal"] + "m")
    else:
        t.add(o.wrap(-180, 180, rows, .012, 26), idol.sky(.30))
        # A sash of light from hip to shoulder, and a star where they meet.
        for off, w, col in ((0, .011, "FFE2A0g"), (-.045, .006, c["glow"] + "g"), (.045, .006, c["glow"] + "g")):
            pts = [o.around(lerp(-96, 70, j / 16), lerp(.232, .274, j / 16), lerp(.178, .206, j / 16), lerp(.16, .625, (j / 16) ** .9) + off) for j in range(17)]
            t.add(vm.tube(pts, w, 5, [w * (.35 + .65 * math.sin(math.pi * j / 16)) for j in range(17)]), col)
        t.add(o.wrap(-180, 180, [(.112, .214, .162), (.070, .214, .162)], .014, 24), c["trim"] + "m")
    # Team light on the collar, the belt keeps the Voyager's own.
    t.add(vm.torus(.140, .012, 24, 5), "team", local=tr(0, .712, 0) @ scl(1, 1, .92))
    s.band("torso", (0, .085, 0), .219, (1, .76), thick=.010)
    # The number, from its top edge down.
    p = s.on("_number")
    if form < 3:
        paper = [(-.120, -.165), (.120, -.165), (.120, .0), (-.120, .0)]
        bm = k.plate(paper, .008, .002)
        p.add(bm, "FBF8F0" if form == 1 else c["skin"], local=tr(0, 0, .022) @ rot(x=-4), flat=True)
        p.add(k.bar(.240, .030, .010), c["second"], local=tr(0, -.018, .022) @ rot(x=-4))
        digits(p, "01", tr(0, 0, .022) @ rot(x=-4) @ tr(0, -.096, .008), .050, (c["dark"] if form == 1 else c["second"]) + "n", .010)
        p.add(vm.merge(*[vm.moved(vm.ellipsoid(.008, .008, .006, 6, 4), tr(x, y, .030)) for x in (-.108, .108) for y in (-.012, -.150)]), c["metal"] + "mn")
    else:
        pts = [((.085 if i % 2 == 0 else .026) * math.cos(math.pi * i / 4 + math.pi / 2) * (1 if i % 4 == 0 else .62 if i % 2 == 0 else 1), (.085 if i % 2 == 0 else .026) * math.sin(math.pi * i / 4 + math.pi / 2) * (1 if i % 4 == 0 else .62 if i % 2 == 0 else 1)) for i in range(8)]
        p.add(vm.slab(pts, .026, .004, 1), "FFF1D0g", local=tr(0, -.085, .030), flat=True)
        p.add(vm.moved(vm.torus(.074, .005, 28, 5), rot(x=90)), c["trim"] + "m", local=tr(0, -.085, .026))
    for name, q in (("arm_l", 1), ("arm_r", -1)):
        p = s.on(name)
        if form == 1:
            p.add(vm.ellipsoid(.096, .070, .098, 14, 8), c["main"], local=tr(-.006 * q, .012, 0))
            p.add(vm.torus(.079, .010, 18, 5), "F7F4EC", local=tr(0, -.052, 0) @ scl(1, 1, 1.05))
            p.add(o.wrap(-180, 180, [(-.375, .070, .073), (-.455, .068, .071)], .012, 16), c["second"])
            p.add(vm.torus(.071, .006, 16, 4), "F7F4EC", local=tr(0, -.415, 0))
        elif form == 2:
            p.add(vm.ellipsoid(.088, .066, .092, 14, 8), c["dark"], local=tr(0, .010, 0))
            for i, (d, y, z) in enumerate(((90, .050, 0), (40, .020, 20), (140, .020, -20), (90, -.030, 0))):
                facet(p, k.place(o.around(d * q, .094, .098, y), o.around(d * q, 1, 1, .7 if y > .04 else .15)) @ rot(z=z * q), .080, .072, .034, c, i)
            for i, d in enumerate((30, 90, 150)):
                facet(p, k.place(o.around(d * q, .066, .070, -.425), o.around(d * q, 1, 1, 0)), .058, .100, .022, c, i + 1)
        else:
            p.add(vm.ellipsoid(.098, .074, .102, 14, 8), idol.sky(.40), local=tr(-.004 * q, .010, 0))
            for i in range(3):
                m = tr(.078 * q, .040 - .030 * i, -.02 * i) @ rot(z=(-52 - 24 * i) * q)
                p.add(k.crystal((.130, .105, .080)[i], .018, 4), (c["trim"] + "m", c["glow"] + "g", c["trim"] + "m")[i], local=m @ rot(x=-90), flat=True)
            p.add(vm.torus(.071, .009, 18, 5), "FFE2A0g", local=tr(0, -.365, 0))
            p.add(o.wrap(-180, 180, [(-.375, .072, .075), (-.485, .064, .068)], .012, 16), c["second"] if form == 2 else idol.sky(.5))
        s.band(name, (0, -.105, 0), .080, (1, 1.05), thick=.011)
    if form == 1:               # shorts
        for name, q in (("leg_l", 1), ("leg_r", -1)):
            s.on(name).add(o.wrap(-180, 180, [(.045, .112, .128), (-.08, .124, .136), (-.215, .128, .138)], .012, 20), c["second"])
            s.on(name).add(vm.torus(.129, .007, 22, 4), "F7F4EC", local=tr(0, -.214, 0) @ scl(1, 1, 1.07))
            s.on(name).add(vm.ribbon([o.around(90 * q, r, r, y) for y, r in ((.04, .118), (-.08, .130), (-.21, .134))], [o.around(90 * q, 1, 1, 0)] * 3, .034, .006), c["main"])


# ------------------------------------------------------------------ pack, wings, board

def pack(s, form):
    c = s.look
    p = s.on("_pack")
    body = c["second"] if form == 1 else "4A3AC8" if form == 2 else idol.sky(.40)
    p.add(vm.loft([(-.150, .115, .050, 3), (.0, .135, .062, 3), (.150, .100, .048, 3)], 18, .4, .4), body, local=tr(0, 0, .010))
    p.add(k.block(.110, .040, .020, .006), c["main"] if form == 1 else c["trim"] + "m", local=tr(0, .100, -.050), flat=True)
    for q in (1, -1):
        p.add(vm.lathe([(.030, -.110), (.040, -.150), (.050, -.205), (.042, -.205), (.030, -.150)], 12), c["metal"] + "m", local=tr(.085 * q, .0, -.050))
        p.add(vm.torus(.045, .006, 14, 5), c["glow"] + "g", local=tr(.085 * q, -.203, -.050))
        f = s.on("_flap_l" if q > 0 else "_flap_r", like="_pack")
        fin = [Vector((.120 * q, .110, -.04)), Vector((.120 * q, -.050, -.04)), Vector((.235 * q, -.105, -.075)), Vector((.262 * q, -.075, -.080)), Vector((.135 * q, .030, -.060)), Vector((.135 * q, .030, -.030))]
        f.add(k.shard(fin, .003), c["main"], flat=True)
        # Straps over the shoulders.
        s.on("torso").add(vm.tube(smooth([(.115 * q, .64, -.160), (.135 * q, .735, -.03), (.130 * q, .66, .160), (.152 * q, .52, .186), (.215 * q, .36, .10)], 3), .013, 5), c["dark"] if form < 3 else c["trim"] + "m")
    s.light("_pack", (0, .010, -.066), .13)
    r = s.on("_ribbon")
    pts = [Vector((.02 * math.sin(j * 1.2), -.040 - .30 * j / 6, -.02 - .02 * j / 6)) for j in range(7)]
    r.add(streamer(pts, Vector((1, 0, 0)), [.060, .065, .070, .070, .070, .072, .010 if form == 3 else .072], .008), ("F7F4EC", c["trim"], c["glow"] + "g")[form - 1])


def wings(s, form):
    """Folded out of the pack: paper first, then light."""
    c = s.look
    for name, q in (("_wing_l", 1), ("_wing_r", -1)):
        p = s.on(name)
        n = (0, 4, 5)[form - 1]
        for i in range(n):
            a = lerp(62, -22, i / (n - 1)) + (0 if form == 2 else 6)
            ln = ((.36, .40, .34, .25), (.46, .52, .47, .38, .27))[form - 2][i]
            w = (.074, .046)[form - 2]
            d = Vector((math.cos(math.radians(a)) * q, math.sin(math.radians(a)), -.16))
            side = Vector((-math.sin(math.radians(a)) * q, math.cos(math.radians(a)), 0))
            root = Vector((.01 * q, -.03 * i, -.012 * i))
            tip = root + d * ln
            mid = root + d * ln * .42
            pts = [root, tip, mid + side * w, mid - side * w, mid + Vector((0, 0, -.026)), mid + Vector((0, 0, .012))]
            if form == 2:
                p.add(k.shard(pts, 0), (c["main"], c["second"], c["skin"], c["main"])[i], flat=True)
                p.add(vm.tube([root + Vector((0, 0, -.01)), mid + Vector((0, 0, -.029)), tip], .0045, 4), c["glow"] + "g")
            else:
                p.add(k.shard(pts, 0), lambda co: o.blend(rgb("3A2F9A"), rgb("D9CCFF"), smoothstep(.10, .48, math.hypot(co[0], co[1]))), flat=True)
                p.add(vm.tube([root + Vector((0, 0, -.01)), mid + Vector((0, 0, -.029)), tip], .0055, 4, [.006, .006, .002]), (c["trim"], c["glow"])[i % 2] + "g")
                p.add(vm.ellipsoid(.012, .012, .012, 7, 5), "FFF1D0g", local=tr(*tip))


def board(s, form):
    """On the left arm: a lane board, then a shield folded out of space."""
    c = s.look
    p = s.on("_shield")
    if form == 1:
        out = [(-.180, -.250), (.180, -.250), (.215, -.215), (.215, .215), (.180, .250), (-.180, .250), (-.215, .215), (-.215, -.215)]
        m = tr(.020, .020, -.060) @ rot(y=90)
        p.add(k.plate(out, .026, .006), "F7F4EC", local=m, flat=True)
        p.add(k.plate([(x * .90, y * .915) for x, y in out], .034, .004), c["second"], local=m, flat=True)
        for i in range(3):      # lanes
            p.add(k.bar(.340, .010, .040), "F7F4EC", local=m @ tr(0, -.180 + .085 * i, 0))
        digits(p, "1", m @ tr(.03, .115, .020), .082, c["main"], .008)
        p.add(vm.merge(*[vm.moved(k.bar(.034, .034, .042), tr(-.153 + .034 * i, .222 - .034 * (i % 2), 0)) for i in range(10)]), c["dark"], local=m)
        p.add(k.bar(.330, .030, .046), "team", local=m @ tr(0, -.215, 0))
        p.add(k.block(.030, .180, .060, .008), c["dark"], local=tr(-.015, .02, -.06), flat=True)
        return
    m = tr(.028, .020, -.060) @ rot(y=90)
    rim = [(0, -.310), (.165, -.170), (.205, .060), (.120, .240), (0, .290), (-.120, .240), (-.205, .060), (-.165, -.170)]
    mid = [(0, -.10, .055), (.055, .040, .062), (-.055, .040, .062)]
    for i in range(8):
        a, b_ = rim[i], rim[(i + 1) % 8]
        cx = min(mid, key=lambda q: (q[0] - (a[0] + b_[0]) / 2) ** 2 + (q[1] - (a[1] + b_[1]) / 2) ** 2)
        cen = Vector(((a[0] + b_[0] + cx[0]) / 3, (a[1] + b_[1] + cx[1]) / 3, .02))
        pts = [Vector((a[0], a[1], 0)), Vector((b_[0], b_[1], 0)), Vector(cx)]
        pts = [cen + (v - cen) * .93 for v in pts]
        pts += [v + Vector((0, 0, -.022)) for v in pts]
        p.add(k.shard(pts, 0), (c["main"], c["second"], c["skin"])[i % 3] if form == 2 else (lambda co, i=i: o.blend(rgb("2A2378"), rgb("CDBFFF"), smoothstep(.05, .30, math.hypot(co[0], co[1])))), local=m, flat=True)
    p.add(vm.slab([(x * .97, y * .97) for x, y in rim], .012, 0), "1E1A50" if form == 2 else "1A1846", local=m @ tr(0, 0, -.022))
    p.add(vm.slab([(x * .86, y * .86) for x, y in rim], .006, 0), c["glow"] + "g", local=m @ tr(0, 0, -.004))
    for a in mid:              # creases on the inside too
        for e in rim[::3]:
            p.add(vm.tube([Vector((a[0], a[1], -.030)), Vector((e[0] * .95, e[1] * .95, -.030))], .0045, 4), c["glow"] + "g", local=m)
    p.add(vm.ellipsoid(.036, .036, .016, 12, 6), c["lamp"] + "g" if form == 2 else "FFE2A0g", local=m @ tr(0, .0, .060))
    p.add(vm.merge(*[vm.moved(vm.tube([Vector((a[0], a[1], -.010)), Vector((b_[0], b_[1], -.010))], .009, 5), m) for a, b_ in ((rim[i], rim[(i + 1) % 8]) for i in range(8))]), "team")
    p.add(k.block(.030, .180, .060, .008), c["dark"], local=tr(-.015, .02, -.06), flat=True)


# ------------------------------------------------------------------ boots

def shoes(s):
    c = s.look
    for name, fold, q in (("leg_l", "_fold_l", 1), ("leg_r", "_fold_r", -1)):
        p = s.on(name)
        # Long socks with rings, and a bright shoe.
        p.add(o.wrap(-180, 180, [(-.545, .092, .096), (-.64, .096, .102), (-.76, .078, .084)], .012, 18), "F7F4EC")
        for y, r in ((-.560, .096), (-.590, .098)):
            p.add(vm.torus(r, .010, 18, 4), c["main"] if y > -.57 else c["second"], local=tr(0, y, 0) @ scl(1, 1, 1.05))
        p.add(vm.loft([(-.945, .098, .168, 2.6, 0, .040), (-.915, .106, .176, 2.6, 0, .040), (-.870, .102, .160, 2.5, 0, .032), (-.820, .088, .118, 2.3, 0, .010), (-.770, .082, .094, 2.2, 0, .0)], 20, .1, .2), c["main"])
        p.add(vm.loft([(-.960, .104, .178, 2.8, 0, .042), (-.928, .110, .184, 2.8, 0, .042)], 20, .05, .05), "F7F4EC")
        p.add(vm.merge(*[vm.moved(k.bar(.070, .010, .010), tr(0, -.850 + .018 * i, .140 - .022 * i) @ rot(x=-45)) for i in range(4)]), "F7F4EC")
        for d in (1, -1):
            p.add(vm.tube(smooth([(.107 * d, -.905, .140), (.112 * d, -.870, .060), (.100 * d, -.895, -.050)], 3), .010, 5), c["second"])
        f = s.on(fold)
        for i in range(3):      # little wings at the heel
            m = tr(.088 * q, -.030 + .030 * i, -.055) @ rot(y=-118 * q + 180 * (q < 0), z=(18 + 22 * i))
            f.add(k.shard([Vector(v) for v in ((0, -.014, 0), (0, .016, 0), (.060, .030, 0), (.125 - .022 * i, .022, 0), (.070, -.010, 0), (.05, .008, .010), (.05, .008, -.008))], 0), "FBF8F0" if i % 2 == 0 else c["trim"], local=m, flat=True)


def folded(s, form):
    """Boots of folded space."""
    c = s.look
    dark = "3A2FA8" if form == 2 else idol.sky(.22)
    for name, fold, q in (("leg_l", "_fold_l", 1), ("leg_r", "_fold_r", -1)):
        p = s.on(name)
        p.add(vm.loft([(-.950, .094, .160, 2.6, 0, .040), (-.880, .100, .150, 2.5, 0, .034), (-.800, .088, .108, 2.3, 0, .008), (-.64, .088, .094, 2.2), (-.50, .096, .100, 2.2)], 18, .1, .2), dark)
        rows = ((-.56, (0, 72, 144, 216, 288), .085, .105), (-.70, (36, 108, 180, 252, 324), .085, .110))
        i = 0
        for y, ds, w, h in rows:
            for d in ds:
                facet(p, k.place(o.around(d, .096, .100, y), o.around(d, 1, 1, .12)), w, h, .030, c if form == 2 else dict(c, main="5A48D8", second="2E2690", skin="A99AFF"), i)
                i += 1
        # The foot: a paper boat of a toe, wide soles of light.
        toe = [Vector((0, -.955, .245)), Vector((.100, -.955, .060)), Vector((-.100, -.955, .060)), Vector((0, -.840, .070)), Vector((.085, -.880, -.010)), Vector((-.085, -.880, -.010)), Vector((0, -.905, .200))]
        p.add(k.shard(toe, .003), c["main"] if form == 2 else "6A58E8", flat=True)
        heel = [Vector((.085, -.955, -.030)), Vector((-.085, -.955, -.030)), Vector((0, -.955, -.160)), Vector((0, -.780, -.150)), Vector((.070, -.860, -.050)), Vector((-.070, -.860, -.050))]
        p.add(k.shard(heel, .003), c["second"] if form == 2 else "3A2F9A", flat=True)
        p.add(vm.tube([(0, -.952, .247), (0, -.903, .204), (0, -.838, .072)], .0055, 4), c["glow"] + "g")
        p.add(vm.loft([(-.968, .098, .176, 2.4, 0, .040), (-.952, .100, .178, 2.4, 0, .040)], 18, .0, .0), c["lamp"] + "g")
        if form == 2:
            f = s.on(fold)
            for i, d in enumerate((70, 110, 150)):      # loose folds that hang in the air beside it
                m = k.place(o.around(d * q, .150, .155, .055 + .055 * i), o.around(d * q, 1, 1, .5)) @ rot(z=20 * q)
                facet(f, m, .064, .078, .022, c, i)
        knee = k.place(Vector((0, -.42, .098)), Vector((0, .15, 1)))
        facet(p, knee, .100, .095, .034, c if form == 2 else dict(c, main="7A68F0"), 0)


def galaxies(s):
    """A small spiral round each ankle: two arms of light and their stars."""
    c = s.look
    for name, q in (("_fold_l", 1), ("_fold_r", -1)):
        p = s.on(name)
        m = tr(0, .010, .012) @ rot(z=-11 * q, x=6)
        for arm in range(2):
            pts, w = [], []
            for j in range(22):
                t = j / 21
                a = math.pi * arm + t * 4.2 * q
                r = lerp(.122, .255, t)
                pts.append(Vector((math.cos(a) * r, 0, math.sin(a) * r)))
                w.append(lerp(.0105, .0015, t))
            p.add(vm.tube(pts, .01, 5, w), ("FFE2A0g", c["glow"] + "g")[arm], local=m)
        out = []
        for j in range(26):
            t = float(s.rng.uniform(0, 1))
            a = math.pi * int(s.rng.integers(0, 2)) + t * 4.2 * q + float(s.rng.normal(0, .22))
            r = lerp(.125, .260, t)
            z = float(s.rng.choice([.006, .009, .014], p=[.5, .33, .17]))
            out.append(vm.moved(vm.ellipsoid(z, z, z, 5, 3), tr(math.cos(a) * r, float(s.rng.normal(0, .010)), math.sin(a) * r)))
        p.add(vm.merge(*out), "FFFFFFg", local=m)


def trail(s, form):
    """Form 1: a jacket tied round the waist. Then a trail that follows him."""
    c = s.look
    a, b_ = s.on("_trail"), s.on("_trail_tip", like="_trail")
    if form == 1:
        s.on("hips").add(o.wrap(-180, 180, [(.050, .205, .160), (-.010, .212, .168)], .016, 22), c["dark"])
        for q, ln in ((1, .15), (-1, .12)):     # the sleeves, knotted at his left hip
            pts = [o.around(38 + 15 * q * u, .222 + .012 * u, .182 + .012 * u, .012 - ln * u) for u in (0, .35, .7, 1)]
            s.on("hips").add(streamer(pts, Vector((1, 0, -.75)), [.040, .056, .060, .062], .018), c["dark"])
            s.on("hips").add(streamer([v + o.around(38, .005, .005, 0) for v in pts[2:]], Vector((1, 0, -.75)), .064, .018), c["main"])
        s.on("hips").add(vm.ellipsoid(.036, .028, .028, 9, 6), c["dark"], local=k.place(o.around(38, .222, .184, .014), o.around(38, 1, 1, 0)))
        pts = [Vector((0, -.60 * j / 8, -.015 - .070 * (j / 8))) for j in range(9)]
        w = [lerp(.250, .330, j / 8) for j in range(9)]
        a.add(streamer(pts[:5], Vector((1, 0, 0)), w[:5], .018), c["dark"])
        b_.add(streamer(pts[4:], Vector((1, 0, 0)), w[4:], .018), c["dark"])
        for x in (-1, 1):
            for pen, sl in ((a, slice(0, 5)), (b_, slice(4, 9))):
                pen.add(streamer([p + Vector((x * ww * .36, 0, -.008)) for p, ww in zip(pts[sl], w[sl])], Vector((1, 0, 0)), .030, .012), c["main"])
        b_.add(k.bar(.250, .022, .012), "team", local=tr(0, -.500, -.088) @ rot(x=8))
        return
    n = 10
    for i, (x, w0, col) in enumerate(((0, .10, c["glow"] + "a"), (.055, .045, "FFE2A0a"), (-.055, .045, "FFE2A0a"))):
        ln = (.74, .60, .60)[i] * (1 if form == 3 else .82)
        pts = [Vector((x * (1 + 1.5 * j / n), -ln * j / n, -.02 - .15 * (j / n) ** 1.3)) for j in range(n + 1)]
        w = [w0 * (.6 + .7 * j / n) * (1 if j < n else .12) for j in range(n + 1)]
        half = 5
        a.add(streamer(pts[:half + 1], Vector((1, 0, 0)), w[:half + 1], .006), col)
        b_.add(streamer(pts[half:], Vector((1, 0, 0)), w[half:], .006), col)
    pts = []
    for j in range(12 if form == 2 else 26):
        t = float(s.rng.uniform(.05, .98))
        pts.append(((Vector((float(s.rng.normal(0, .07)) * (.7 + t), -.70 * t, -.035 - .15 * t ** 1.3))), (0, 0, -1), t))
    for pen, low in ((("_trail"), True), (("_trail_tip"), False)):
        part = [(p, nn) for p, nn, t in pts if (t < .46) == low]
        if part:
            o.specks(s, pen, part, "FFFFFFg", (.010, .015, .024), 8, like="_trail")
