"""Night Express Mail (Flagship): Beepis.

Postal Flyer: a navy flight suit, a leather cap and goggles, a full mailbag and
one lantern on a pole. Crane Sleigh: his packs carry a sleigh with a sack of
letters, short ribbed wings and gold bells, and two paper cranes fly ahead of
his shoulders. Comet Mail: folded paper wings edged in light, a comet's star on
the helmet and the gun, and six bright letters on a ring round him. The comet's
tail is in visuals/skins/beepis_night_express_mail.gd.
"""

import math
import random

import vm
from skinkit import Skin
from vm import Vector, lerp, rot, scl, tr
from voyagers import o6kit as k

from skins import _court as court
from skins import _night_wings as nw
from skins import _silk as silk
from skins import _winter as w

BRASS, GOLD, CREAM = "D9A03Em", "F2BC4Cm", "FFF3DA"
NAVY, LEATHER, PLUM = "2C3A5E", "8A5A30", "8A3A5A"


def build(b, form):
    s = Skin(b, __file__, form)
    s.body(drop=["satchel", "@_antenna", "@_tag", 65, 66, 121, 122, 151, 152, 123, 153, 271, 272, 273, 274, 275, 280, 281] + list(range(276, 280)) + list(range(282, 286)))
    (flyer, sleigh, comet)[form - 1](s)
    satchel(s, form)
    scarf(s, form)
    if form == 2:
        court.slim(b, .74, 200)


def rim_goggles(p, y, z, r, glass, metal):
    for q in (1, -1):
        m = tr(.066 * q, y, z) @ rot(y=20 * q) @ rot(x=-22)
        p.add(vm.lathe([(r * .82, -.02), (r * 1.12, -.012), (r * 1.12, .016), (r * .86, .026)], 14, True, False), metal, m @ rot(x=90))
        p.add(vm.ellipsoid(r * .88, r * .88, .018, 12, 5), glass, m @ tr(0, 0, .016))


def satchel(s, form):
    """The mailbag on his left hip, letters standing out of it."""
    p = s.on("_satchel")
    bag, flap, trim = ((LEATHER, "B27C44", BRASS), ("B8486A", "F3EBDD", GOLD), ("4A3C9A", "B9A8F2", "FFD069m"))[form - 1]
    p.add(k.block(.115, .235, .30, .018, (1.12, 1.06)), bag, tr(.065, -.145, 0), flat=True)
    p.add(k.block(.030, .150, .312, .010), flap, tr(.132, -.100, 0) @ rot(z=5), flat=True)
    p.add(vm.moved(vm.cylinder(.030, .026, .018, 10), rot(z=-90)), trim, tr(.142, -.150, 0))
    for z in (.10, -.10):
        p.add(k.bar(.012, .13, .022), trim, tr(.150, -.115, z))
    for i, (z, tip, up) in enumerate(((-.085, 12, .02), (-.030, -8, .05), (.035, 6, .035), (.088, -14, .015))):
        w.envelope(p, tr(.050 + .018 * (i % 2), .005 + up, z) @ rot(y=90) @ rot(z=90 + tip), .15, glow=form == 3, paper="FFE2A0" if form == 3 else "FFF6E0", flap="C98A2C" if form == 3 else "E8D2A4", seal="FF9A4A" if form == 3 else "D8642C", stripes=None)
    # The strap over his chest.
    strap = {1: "6E4524", 2: "D9A03E", 3: "FFD069"}[form]
    body = k.Skin([(.70, .15, .115), (.60, .215, .150), (.45, .200, .150), (.30, .185, .145), (.18, .185, .140)], 2.6)
    pts, nrm = [], []
    for i in range(9):
        t = i / 8
        a, n = body.on(lerp(-.13, .15, t), lerp(.685, .235, t), .012)
        pts.append(a)
        nrm.append(n)
    s.on("_torso").add(vm.ribbon(pts, nrm, .040, .014), strap)


def scarf(s, form):
    t = s.on("_torso")
    a, c = ((("E07A3A", "FFF3DA")), (("F3EBDD", "F0B84A")), (("FFD98A", "8E7BFF")))[form - 1]
    t.add(vm.moved(vm.torus(.135, .040, 20, 7), scl(1, .9, 1.02)), a, tr(0, .715, -.005) @ rot(x=8))
    t.add(vm.moved(vm.torus(.118, .030, 18, 6), scl(1, .9, 1.02)), c, tr(0, .752, -.005) @ rot(x=-5, z=5))
    p = s.on("_scarf")
    for q, ln, dx in ((1, .56, .10), (-1, .44, -.13)):
        pts = [Vector((.03 * q, .0, -.02)), Vector((.03 * q + dx * .3, .02, -.16)), Vector((.02 * q + dx * .8, -.06, -.16 - ln * .45)), Vector((dx * 1.4, -.02, -.16 - ln))]
        p.add(silk.streamer(pts, (.85, .5 * q, .1), [.07, .10, .115, .12], .010), a)
        for f in (.72, .86):
            n = f * 3
            i = min(int(n), 2)
            at = pts[i].lerp(pts[i + 1], n - i)
            p.add(k.bar(.128, .016, .030), c, k.place(at, (.5 * q, -.85, .1)) @ rot(z=30 * q))


# ------------------------------------------------------------------ form 1

def flyer(s):
    t = s.on("_torso")
    # Leather flying cap with a fur edge, ear pads and goggles pushed up.
    t.add(vm.moved(vm.sphere_patch(.176, 0, 360, 14, 90, 22, 7, ry=.180, rz=.205), tr(0, .845, -.035)), LEATHER)
    t.add(vm.moved(vm.torus(.176, .024, 24, 7), scl(1, .8, 1.16)), "F0DFBE", tr(0, .892, -.035) @ rot(x=-6))
    t.add(vm.tube([(0, .925, .150), (0, 1.010, .06), (0, 1.030, -.05), (0, .97, -.18), (0, .89, -.235)], .009, 5), "5A3A1E")
    for q in (1, -1):
        t.add(vm.ellipsoid(.030, .080, .065, 10, 6), LEATHER, tr(.165 * q, .815, -.02))
        t.add(vm.moved(vm.cylinder(.040, .034, .022, 12), rot(z=-90 * q)), BRASS, tr(.180 * q, .815, -.02))
    rim_goggles(t, .962, .118, .054, "FFC45Ag", BRASS)
    t.add(vm.band(.0, .034, .186, .216, 2.2, .014, 22), "4A2E18", tr(0, .925, -.035) @ rot(x=-8))
    # A winged letter for a badge, and airmail stripes over the chest plates.
    badge(t, tr(0, .565, .170) @ rot(x=-6), 1.0, BRASS)
    for q in (1, -1):
        for i in range(3):
            t.add(k.bar(.030, .062, .016), ("E07A3A", "2C3A5E", "E07A3A")[i] + "n", tr((.075 + .042 * i) * q, .455, .150 - .010 * i) @ rot(y=16 * q) @ rot(z=-18))
    # Packs: rolled parcels strapped across the top, twine round them.
    t.add(vm.moved(k.block(.40, .13, .15, .016), rot(z=2)), "D8B27A", tr(0, .765, -.285), flat=True)
    t.add(k.bar(.026, .142, .162), "E07A3A", tr(-.09, .765, -.285) @ rot(z=2))
    t.add(k.bar(.026, .142, .162), "E07A3A", tr(.10, .768, -.285) @ rot(z=2))
    t.add(vm.moved(vm.cylinder(.055, .055, .36, 12, .008), rot(z=90)), "FFF3DA", tr(.18, .880, -.290))
    for x in (.155, -.155):
        t.add(vm.moved(vm.torus(.056, .010, 12, 4), rot(z=90)), "2C3A5E", tr(x, .880, -.290))
    # Short canvas fins under the parcels.
    for q in (1, -1):
        p = s.on("_wing_l" if q > 0 else "_wing_r")
        m = scl(q, 1, 1)
        p.add(vm.moved(k.shard([(.06, .06, .01), (.06, -.13, .01), (.40, .13, -.10), (.36, .0, -.12), (.06, .06, -.015), (.06, -.13, -.015), (.40, .13, -.12), (.36, .0, -.14)], .004), m), "F0DFBE", flat=True)
        A, B, C, D = (Vector(v) for v in ((.06, .06, 0), (.06, -.13, 0), (.36, .0, -.13), (.40, .13, -.11)))
        for i in range(3):
            u0, u1 = .30 + .22 * i, .42 + .22 * i
            pts = [e.lerp(f, u) + Vector((.002, 0, z)) for u in (u0, u1) for e, f in ((A, D), (B, C)) for z in (.017, -.023)]
            p.add(vm.moved(k.shard(pts, 0), m), ("E07A3A", "2C3A5E", "E07A3A")[i] + "n", flat=True)
    # The lantern on its pole.
    t.add(vm.tube([(.17, .42, -.33), (.24, .80, -.30), (.29, .985, -.20), (.36, 1.012, -.06)], .013, 6, [.015, .014, .012, .010]), "6E4524")
    w.lantern(s.on("_lantern"), tr(0, 0, 0), 1.25)
    g = s.on("_gun")
    parcel(g, tr(.0, .125, .42), "D8B27A", "E07A3A")
    tag(s, "FFF6E0", "D8642C")


def badge(p, m, z, metal, paper="FFF6E0", seal="D8642C"):
    w.envelope(p, m @ tr(0, 0, .010), .105 * z, paper, seal=seal, stripes=None)
    for q in (1, -1):
        for i in range(3):
            f = nw.feather((.125 - .022 * i) * z, .038 * z, cup=0, ridge=.1, thick=.004)
            p.add(vm.moved(f, scl(q, 1, 1) @ tr(.040 * z, (.018 - .022 * i) * z, .004) @ rot(z=104 - 14 * i)), metal, m)


def parcel(p, m, box, twine):
    p.add(k.block(.11, .085, .20, .010), box, m, flat=True)
    p.add(k.bar(.118, .092, .018), twine, m)
    p.add(k.bar(.020, .092, .208), twine, m)


def tag(s, paper, seal, glow=False):
    p = s.on("_tag")
    p.add(vm.tube([(0, .03, 0), (.004, -.03, 0), (0, -.055, 0)], .005, 4), "FFF0D2n")
    w.envelope(p, tr(0, -.10, 0) @ rot(y=90), .15, paper, seal=seal, glow=glow, flap="C98A2C" if glow else "E2CC9C")


# ------------------------------------------------------------------ form 2

def sleigh(s):
    t = s.on("_torso")
    red, lite, dark = "9A3558", "C05A7C", "5A2B3C"
    # The sleigh's body on his back, its dash curling up over his shoulders.
    grid = []
    for i in range(13):
        a = math.radians(lerp(100, 260, i / 12))
        col = []
        for t_, r, y in ((0, .74, .10), (.2, .98, .16), (.45, 1.06, .34), (.7, 1.02, .54), (.88, 1.10, .68), (1, 1.24, .74)):
            back = -math.cos(a)
            y_ = y + (.10 * abs(math.sin(a)) ** 3 * t_)
            col.append((math.sin(a) * .335 * r, y_, -.17 + math.cos(a) * .27 * r * (.55 + .45 * back)))
        grid.append(col)
    out, inn = k.shell(grid, .016)
    t.add(out, silk.fade([dark, red, lite], .10, .78))
    t.add(inn, "F0B84An")
    t.add(vm.tube([Vector(c[-1]) for c in grid], .016, 6), GOLD)
    t.add(vm.tube([Vector(c[2]) + Vector((c[2][0], 0, c[2][2] + .17)).normalized() * .008 for c in grid], .009, 4), GOLD)
    for q in (1, -1):
        c = Vector((.405 * q, .86, -.20))
        pts = [c + Vector((0, .0, 0)) + Vector((q * .4 * math.sin(a) * r, math.cos(a) * r, math.sin(a) * r * .8)) for a, r in ((math.radians(200 - 62 * i), .085 - .0085 * i) for i in range(8))]
        t.add(vm.tube([Vector((.375 * q, .70, -.21)), Vector((.40 * q, .765, -.225))] + pts[1:], .018, 6, [.018] * 4 + [.016, .014, .012, .010, .009]), GOLD)
        # Runners: along the bottom, curling up behind.
        run = [(.20 * q, .02, .02), (.225 * q, -.045, -.14), (.22 * q, -.050, -.32), (.20 * q, .0, -.48), (.19 * q, .10, -.555), (.19 * q, .185, -.51), (.19 * q, .175, -.44)]
        t.add(vm.tube(silk.smooth(run, 3), .017, 6), GOLD)
        for z, y in ((-.14, .10), (-.30, .12)):
            t.add(vm.tube([(.222 * q, -.045, z), (.20 * q, y + .02, z)], .011, 5), GOLD)
    # A fat sack of letters in it.
    t.add(vm.moved(vm.ellipsoid(.215, .185, .140, 16, 9), tr(0, .74, -.285)), silk.fade(["C9B48C", "FFF3DA"], .56, .86))
    rnd = random.Random(4)
    for i, (x, y, z, r) in enumerate(((-.12, .90, -.26, 20), (.02, .945, -.28, -8), (.14, .895, -.27, -26), (-.05, .90, -.36, 8), (.09, .90, -.37, -14))):
        w.envelope(t, tr(x, y, z) @ rot(y=rnd.uniform(-30, 30) + (180 if i > 2 else 0)) @ rot(z=r), .165, stripes=("8A3A5A", "F0B84A") if i % 2 else None)
    t.add(vm.torus(.150, .016, 16, 5), GOLD, tr(0, .845, -.285))
    s.light("_torso", (0, .40, -.462), .30, high=.055)
    # Wings: gold ribs over cream canvas.
    for q in (1, -1):
        p = s.on("_wing_l" if q > 0 else "_wing_r")
        flip = scl(q, 1, 1)
        rows = []
        for i in range(9):
            u = i / 8
            x = .16 + .56 * u
            c = .20 * (1 - .35 * u * u)
            rib = .010 * math.cos(u * 8 * math.pi)
            rows.append([(x, .10 + .10 * u + .02 * math.sin(v * math.pi) + rib, .11 - .16 * u - c * 2 * v + .02) for v in (0, .3, .65, 1)])
        o, i_ = k.shell(rows, .016)
        p.add(vm.moved(vm.merge(o, i_), flip), silk.fade(["F3EBDD", "FFFBF2"], .1, .2))
        p.add(vm.moved(vm.tube([Vector(r[0]) for r in rows], .017, 6), flip), GOLD)
        for r in rows[::2]:
            p.add(vm.moved(vm.tube([Vector(v) + Vector((0, .008, 0)) for v in r], .009, 4), flip), GOLD)
        p.add(vm.moved(vm.tube([Vector(r[3]) for r in rows], .009, 4), flip), "8A3A5A")
        p.add(vm.moved(k.bar(.075, .030, .26), flip @ tr(.60, .196, -.12)), "team")
        silk.bell(p, (.72 * q, .190, -.05), .040)
    # Two cranes in front, their ribbons back to the sleigh.
    for i, q in enumerate((1, -1)):
        p = s.on("_cranes[%d]" % i)
        m = rot(y=-6 * q)
        w.crane_body(p, m, 1.0, "FFFDF6", "E9DCEB")
        p.add(vm.torus(.048, .009, 12, 4), GOLD, m @ tr(0, .012, .055) @ rot(x=90))
        silk.bell(p, (0, -.045, .06), .022, small=True)
        p.add(silk.streamer([Vector((0, .0, -.06)), Vector((-.03 * q, -.03, -.17)), Vector((-.10 * q, .0, -.30)), Vector((-.17 * q, -.04, -.40))], (.3, .9, .1), [.022, .024, .026, .02], .006), "E0608A")
        for j, side in enumerate((1, -1)):
            w.crane_wing(s.on("_crane_wings[%d]" % (i * 2 + j)), rot(z=14 * side), 1.0, side, "FFFDF6", "E3D2E6")
    # Cap: white fur and a gold crest, goggles down over the brow.
    t.add(vm.moved(vm.sphere_patch(.176, 0, 360, 18, 90, 22, 7, ry=.180, rz=.205), tr(0, .845, -.035)), red)
    t.add(vm.moved(vm.torus(.178, .034, 24, 7), scl(1, .85, 1.16)), "FFFBF2", tr(0, .905, -.035) @ rot(x=-6))
    for q in (1, -1):
        t.add(vm.ellipsoid(.040, .058, .058, 10, 6), "FFFBF2", tr(.172 * q, .815, -.02))
        for i in range(3):
            f = nw.feather(.18 - .03 * i, .052, cup=.05, ridge=.1)
            t.add(vm.moved(f, scl(q, 1, 1) @ tr(.175, .90 - .012 * i, -.05 - .01 * i) @ rot(y=64) @ rot(z=118 + 16 * -i)), GOLD if i % 2 == 0 else "FFF3DA")
    rim_goggles(t, .975, .112, .050, "FFE08Ag", GOLD)
    # Bells on a strap over the chest and round the barrel.
    for i in range(5):
        a = math.radians(-56 + 28 * i)
        silk.bell(t, (math.sin(a) * .21, .395 - .02 * math.cos(a), .150 * math.cos(a) + .012), .026)
    badge(t, tr(0, .560, .172) @ rot(x=-6), 1.0, GOLD, seal="8A3A5A")
    g = s.on("_gun")
    for z in (.18, .42, .68, .92):
        g.add(vm.moved(vm.torus(.074, .013, 14, 5), rot(x=90)), GOLD, tr(0, .010, z))
    for z in (.42, .68, .92):
        silk.bell(g, (0, -.075, z), .028)
    w.bow(g, tr(0, .135, .92), .9, "E0608A", "B8486A")
    tag(s, "FFF6E0", "8A3A5A")


# ------------------------------------------------------------------ form 3

def comet(s):
    t = s.on("_torso")
    lilac, deep, night = "CDBEFF", "7A5FD6", "4A35A0"
    # Folded paper wings: three long planes a side, lit along every fold.
    for q in (1, -1):
        p = s.on("_wing_l" if q > 0 else "_wing_r")
        for i, (tipx, tipy, tipz, y0, y1, hi) in enumerate(((.62, .46, -.42, .16, .02, "FFFFFF"), (.72, .10, -.50, .03, -.10, "E6DCFF"), (.52, -.26, -.46, -.08, -.21, "B9A0FF"))):
            root0, root1, tip = Vector((.02, y0, .02)), Vector((.03, y1, -.05)), Vector((tipx, tipy, tipz))
            mid = root0.lerp(tip, .45) + Vector((.05, .055, .02))
            low = root1.lerp(tip, .42) + Vector((0, -.045, -.06))
            bk = Vector((0, 0, -.018))
            p.add(vm.moved(k.shard([root0, mid, tip, root0 + bk, mid + bk, root1, root1 + bk], .002), scl(q, 1, 1)), silk.fade([deep, hi], .0, .62, 0), flat=True)
            p.add(vm.moved(k.shard([root1, low, tip, root1 + bk, low + bk, mid + bk * 2, root0 + bk * 2], .002), scl(q, 1, 1)), silk.fade([night, deep], .0, .6, 0), flat=True)
            p.add(vm.moved(vm.tube([root0, mid, tip], .012, 5, [.010, .014, .003]), scl(q, 1, 1)), "FFD98Ag")
        a, c = Vector((.12, .05, -.09)), Vector((.50, .075, -.385))
        p.add(vm.moved(vm.ribbon([a.lerp(c, i / 4) for i in range(5)], [(0, .3, -1)] * 5, .045, .030), scl(q, 1, 1) @ tr(0, .0, -.03)), "team")
        p.add(vm.moved(vm.ribbon([a.lerp(c, i / 4) for i in range(5)], [(0, .3, 1)] * 5, .040, .030), scl(q, 1, 1) @ tr(0, .03, .05)), "team")
    # The comet's heart between them: a many-pointed star.
    star(t, tr(0, .60, -.335) @ rot(y=180), .20, 8, "FFD98Ag", "FFF6E0g")
    t.add(vm.moved(vm.torus(.150, .016, 24, 6), rot(x=90)), "FFD069m", tr(0, .60, -.315))
    # Helmet: a star on the brow and three long rays blown back from it.
    star(t, tr(0, .965, .150) @ rot(x=-20), .095, 8, "FFE2A0g", "FFFFFFg")
    for x, y, r, ln, dy in ((0, .985, .030, .42, .06), (.080, .960, .024, .34, .02), (-.080, .960, .024, .34, .02), (.135, .905, .020, .26, -.02), (-.135, .905, .020, .26, -.02)):
        t.add(vm.tube([(x * .5, y - .01, .145 - abs(x) * .3), (x, y + .035, .02), (x * 1.18, y + .03 + dy * .4, -ln * .55), (x * 1.3, y + dy, -ln)], r, 6, [r * .5, r, r * .7, .002]), silk.fade(["FFE8B0", lilac, deep], .14, -ln, 2))
    # A night-sky mantle: indigo plates with small stars.
    for q in (1, -1):
        for i in range(3):
            m = tr((.205 + .045 * i) * q, .665 - .050 * i, -.004) @ rot(z=-(20 + 20 * i) * q)
            t.add(k.shard([(x, y, z) for x, y, z in ((-.09, .0, .12), (.09, -.01, .10), (.13, -.03, 0), (.09, -.01, -.10), (-.09, 0, -.12), (0, .045, .06), (0, .045, -.06), (.06, .035, 0))] if q > 0 else [(-x, y, z) for x, y, z in ((-.09, .0, .12), (.09, -.01, .10), (.13, -.03, 0), (.09, -.01, -.10), (-.09, 0, -.12), (0, .045, .06), (0, .045, -.06), (.06, .035, 0))], .006), (deep, "3A2F78", night)[i], m, flat=True)
            t.add(vm.tube([Vector((q * .092, -.004, .10)), Vector((q * .133, -.024, 0)), Vector((q * .092, -.004, -.10))], .008, 4), "FFD98Ag", m)
    badge(t, tr(0, .560, .172) @ rot(x=-6), 1.15, "FFD069m", "FFE8B0", "FF9A4A")
    for q in (1, -1):
        t.add(k.block(.085, .022, .02, .004), "team", tr(.115 * q, .455, .158) @ rot(y=16 * q), flat=True)
    # Six letters on their ring.
    p = s.on("_letters")
    for i in range(6):
        a = 2 * math.pi * i / 6
        m = tr(math.sin(a) * .80, .05 * math.sin(i * 2.2), math.cos(a) * .80) @ rot(y=math.degrees(a)) @ rot(z=(-12, 9, 16, -7, 5, -15)[i])
        w.envelope(p, m, .185, "FFE2A0", "B8741E", "FF9A4A", glow=True)
        for j in range(3):
            b_ = a - .16 - .085 * j
            p.add(vm.ellipsoid(.014 - .003 * j, .014 - .003 * j, .014 - .003 * j, 5, 3), "FFF0C0g", tr(math.sin(b_) * .80, .05 * math.sin(i * 2.2), math.cos(b_) * .80))
    g = s.on("_gun")
    star(g, tr(0, .125, 1.02) @ rot(x=-90), .085, 8, "FFD98Ag", "FFF6E0g")
    for z, r in ((.42, .082), (.68, .078), (.92, .074)):
        for q in (1, -1):
            g.add(k.shard([(.045 * q, .02, z + .08), (.045 * q, .02, z - .10), (.045 * q, -.02, z), (.150 * q, .055, z - .19), (.06 * q, .03, z - .05)], .003), lilac, flat=True)
    tag(s, "FFE2A0", "FF9A4A", True)


def star(p, m, r, n, color, heart):
    """A sharp star facing +Z, ridged down each point."""
    for i in range(n):
        ln = r if i % 2 == 0 else r * .58
        wd = r * .17
        p.add(k.shard([(-wd, 0, 0), (wd, 0, 0), (0, ln, 0), (0, 0, r * .16), (0, 0, -r * .06)], 0), color, m @ rot(z=360 / n * i), flat=True)
    p.add(vm.ellipsoid(r * .22, r * .22, r * .20, 10, 6), heart, m)
