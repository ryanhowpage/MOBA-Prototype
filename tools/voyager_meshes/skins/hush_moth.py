"""Moth (Deep Space): Hush.

A dusty gray moth: a furred mask with two great violet eyes over the sealed
helmet, combed feelers in two joints (`_feeler_l`, `_feeler_tip_l` and the
right ones), a deep ruff (`_ruff`), four wings with staring eyespots
(`_wing_l`, `_hind_l` and the right ones), fur at the wrists, shins and hem.
The tuning forks stay in her hands, their guards cut like wings.
"""

import math

import vm
from skinkit import Skin
from skins import _night_wings as nw
from vm import Vector, lerp, rot, smoothstep, tr
from voyagers import hush as hs
from voyagers import o6kit as k

SMOKE, DUST, ASH = "85787A", "C2B4AA", "EFE6DC"
SNOW, BARK, SOOT = "FBF6EF", "7A665C", "2C252E"
PLUM, LILAC, GLOW = "4B3568", "B79AE8", "E3CCFFg"
FURS = [("BBA898", "FFF9EF"), ("A8968A", "F4E6D6"), ("CBB9A9", "FFFFFF"), ("B09E90", "EADAC8")]


# ------------------------------------------------------------------ the mask

CENTER = Vector((0, .010, -.005))


def moth(p):
    q = k.mirror(p)
    d = k.ell(q, (0, .022, -.016), (.128, .130, .134))
    d = k.su(d, k.ell(q, (0, -.048, .050), (.074, .066, .084)), .06)
    return k.ss(d, k.ell(q, (.082, .022, .102), (.040, .052, .030)), .02)


def near(x, y, z, lift=0.0):
    d = Vector((x, y, z)) - CENTER
    return k.on_field(moth, CENTER, math.degrees(math.atan2(d.x, d.z)), math.degrees(math.asin(d.y / d.length)), lift, .5)[0]


def mask(s):
    h = s.on("head")
    yaws, pitch = k.turn(24, 13)
    a, c = k.srgb(SMOKE), k.srgb(ASH)
    h.add(k.sculpt(moth, CENTER, yaws, pitch, .5), lambda co: tuple(a + (c - a) * smoothstep(-.10, .13, co[1] + .4 * co[2])))
    for side in (-1, 1):
        # A great round eye of many small lenses, lit from inside.
        e = tr(.080 * side, .022, .078) @ rot(y=38 * side) @ rot(x=-6, z=-14 * side)
        dark, lit = k.srgb("4A2A86"), k.srgb("E2CCFF")

        def lens(co, dark=dark, lit=lit):
            r = math.hypot(co[0] + .010, co[1] - .012) / .062
            spark = .5 + .5 * math.cos(co[0] * 330) * math.cos(co[1] * 330)
            return tuple(dark + (lit - dark) * min(1, smoothstep(1.0, .15, r) * (.60 + .40 * spark)))
        h.add(vm.moved(vm.ellipsoid(.058, .070, .050, 20, 14), rot(x=0)), lens, e)
        h.add(vm.torus(.056, .0060, 20, 5), SOOT + "n", e @ tr(0, 0, .004) @ vm.scl(1, 1.24, 1) @ rot(x=90))
        ring = [Vector((.041 * math.cos(g), .051 * math.sin(g), .0370)) for g in (math.radians(20 + 300 * i / 18) for i in range(19))]
        h.add(vm.tube(ring, .0042, 4), GLOW, e)
        h.add(vm.ellipsoid(.0095, .0125, .004, 8, 5), "FFFFFFg", e @ tr(-.012, .022, .0465))
        # Feathered cheeks.
        for i in range(4):
            p = near(.105 * side, -.030 - .018 * i, .055 - .020 * i, -.010)
            nw.soft(h, nw.tuft(.076, .034, .4), nw.fur(.076, *FURS[i % 4]), tr(*p) @ rot(y=(64 + 14 * i) * side) @ rot(x=28), (0, -1, 0))
        for i in range(3):  # and brows
            p = near((.030 + .030 * i) * side, .098 + .008 * i, .080 - .012 * i, -.008)
            nw.soft(h, nw.tuft(.070, .027, .1), nw.fur(.070, *FURS[(i + 1) % 4]), tr(*p) @ rot(y=(18 + 24 * i) * side) @ rot(x=-52), (0, -1, 0))
        # The two palps at her mouth.
        h.add(vm.tube([near(.020 * side, -.062, .13, -.006), near(.022 * side, -.070, .14, .020), near(.017 * side, -.050, .15, .030)], .012, 6, [.014, .013, .003]), BARK)
        # Feelers, in two joints.
        root, tip = ("_feeler_l", "_feeler_tip_l") if side > 0 else ("_feeler_r", "_feeler_tip_r")
        nw.feeler(s.on(root), [(0, 0, 0), (.030, .055, .012), (.056, .105, .010), (.077, .152, .000)], side, .0150, 6, .088, ("8A7A74", "FFF6EA"), first=.25)
        nw.feeler(s.on(tip), [(0, 0, 0), (.026, .048, -.012), (.060, .098, -.036), (.108, .140, -.062)], side, .0120, 8, .086, ("8A7A74", "FFF6EA"), first=.02)
        h.add(vm.ellipsoid(.020, .017, .020, 8, 6), SOOT, tr(.050 * side, .118, .060))
    # A crest of fur over the crown and down the nape.
    nw.ruff(h, [(.112, .060, .062, 6, .085, .040, -34, 100, 260, -.020), (.062, .104, .106, 8, .095, .046, 6, 96, 264, -.016), (.002, .110, .112, 8, .095, .046, 30, 98, 262, -.016)], FURS, 3)


def ruff(s):
    r = s.on("_ruff", like="torso")
    # A plump collar underneath, so that no gap opens between the locks.
    r.add(vm.loft([(.470, .150, .120, 2.1), (.520, .222, .182, 2.1), (.580, .222, .186, 2.1), (.630, .165, .150, 2.1), (.655, .110, .105, 2.1)], 20, cap0=.2, cap1=None), k.fade("A2949A", ASH, .47, .64, 1))
    nw.ruff(r, [(.640, .100, .095, 11, .120, .052, -14, 0, 360), (.605, .140, .118, 13, .145, .060, 10, 0, 360), (.560, .165, .130, 14, .150, .064, 34, 0, 360), (.510, .165, .125, 13, .145, .060, 58, 0, 360)], FURS, 1)
    # A band of her team's light, worn under the ruff like a collar.
    r.add(vm.band(.470, .492, .215, .162, 2.2, .020, 26), "team")


# ------------------------------------------------------------------ the wings

FORE = [(.02, .06), (.20, .30), (.42, .50), (.60, .58), (.665, .50), (.62, .34), (.545, .17), (.45, .05), (.28, -.03), (.10, -.05), (.0, -.03)]
HIND = [(.03, .02), (.22, .05), (.40, .02), (.485, -.11), (.45, -.27), (.34, -.39), (.21, -.41), (.10, -.30), (.02, -.12), (.0, -.03)]


def dusty(bands, flecks):
    """Moth paint: bands of color along the wing, broken up by dust."""
    cols = [(v, k.srgb(c)) for v, c in bands]

    def paint(u, v):
        w = v + .030 * math.sin(u * 23 + 1.3) * (v < .97) + .016 * math.sin(u * 51)
        c = cols[0][1]
        for (a, p), (b, q) in zip(cols, cols[1:]):
            if w >= a:
                c = p + (q - p) * smoothstep(a, b, w)
        n = .5 + .5 * math.sin(u * 61 + v * 37) * math.sin(v * 83 - u * 29)
        return Vector(c * (1 - flecks * n))
    return paint


def eyespot(w, u, v, r, turn=0.0):
    w.disc(u, v, 0, r * 1.18, SOOT + "n", .003, .92, turn=turn)
    w.disc(u, v, 0, r * 1.02, "E9DCCB" + "n", .005, .92, turn=turn)
    w.disc(u, v, 0, r * .82, PLUM + "n", .007, .92, turn=turn)
    w.disc(u, v, r * .46, r * .60, GLOW, .009, .92, turn=turn)
    w.disc(u, v, 0, r * .36, "140D1C" + "n", .009, .92, turn=turn)
    w.disc(u, v, 0, r * .13, "FFFFFFg", .011, shift=(-r * .28, r * .34), n=8)


def wings(s):
    for side in (1, -1):
        f = nw.Wing(FORE, (0, 0), cup=.07, veins=7, pleat=.007, scallop=.075)
        paint = dusty([(0, SMOKE), (.20, "F3DDC8"), (.40, "CDB49E"), (.45, "FFF8EE"), (.66, "EDD5BD"), (.76, "8B7A78"), (.83, "F2E9DF"), (.90, "B09E95"), (1.0, "6E5F62")], .14)
        f.build(s.on("_wing_l" if side > 0 else "_wing_r"), side, rot(y=14) @ rot(x=-6), paint, [.02, .20, .40, .45, .66, .76, .83, .90, 1.0], 25)
        f.spar(.017, SOOT, .0, tip=.35)
        for u in (.16, .30, .45, .60, .75):
            f.vein(u, .05, .95, .0050, "9A8A86n")
        eyespot(f, .43, .62, .082, 20)
        f.strip(.845, .872, .10, .84, "team", 18)
        h = nw.Wing(HIND, (0, 0), cup=.05, veins=6, pleat=.007, scallop=.085)
        paint = dusty([(0, SMOKE), (.30, "F3DDC8"), (.52, "CDB49E"), (.60, "8B7A78"), (.72, "F2E9DF"), (.88, "B09E95"), (1.0, "6E5F62")], .14)
        h.build(s.on("_hind_l" if side > 0 else "_hind_r"), side, rot(y=20) @ rot(x=5) @ tr(0, 0, -.022), paint, [.02, .30, .52, .60, .72, .88, 1.0], 22)
        for u in (.25, .45, .65):
            h.vein(u, .05, .94, .0045, "9A8A86n")
        eyespot(h, .52, .60, .062, -30)
        h.strip(.845, .875, .22, .80, "team", 14)
        # Fur where the wings leave her back.
        t = s.on("torso")
        for i in range(5):
            nw.soft(t, nw.tuft(.115, .045, .3), nw.fur(.115, *FURS[i % 4]), tr(.050 * side, .52 - .045 * i, -.100) @ rot(y=180 - 34 - 8 * (i % 2) if side > 0 else 180 + 34 + 8 * (i % 2)) @ rot(x=12 + 6 * i), (0, -1, 0))


# ------------------------------------------------------------------ the rest

def trims(s):
    b = s.b
    for name, side in (("arm_l", 1), ("arm_r", -1)):
        fore = b.arm(name, -.26)[1]
        a = s.on(name, fore)
        nw.ruff(a, [(-.395, .040, .044, 7, .076, .036, 50, 0, 360), (-.352, .042, .046, 7, .074, .036, 36, 0, 360)], FURS, 5)
    for name in ("leg_l", "leg_r"):
        thigh, shin = hs.leg_bones(b, name)[:2]
        for q, y in enumerate((-.445, -.655)):
            p = s.on(name, shin)
            p.place = hs.DOWN
            nw.ruff(p, [(y, .046, .052, 7, .084, .036, 50, 0, 360)], FURS, 7 + q)
    t = s.on("hips")
    nw.ruff(t, [(-.070, .178, .142, 15, .140, .052, 64, 0, 360), (-.025, .168, .132, 14, .125, .050, 54, 0, 360)], FURS, 9)


def guards(s):
    """Small wings on the tuning forks."""
    for i in (0, 1):
        p = s.on("_blades[%d]" % i)
        for up in (1, -1):
            for q, (l, a) in enumerate(((.085, 24), (.060, 52))):
                bm = vm.moved(nw.feather(l, .040, nw.SHORT, .0), vm.scl(1, up, 1))
                p.add(bm, (lambda up, l: lambda co: tuple(k.srgb(DUST) + (k.srgb(SNOW) - k.srgb(DUST)) * min(1, abs(co[1]) / l)))(up, l), tr(0, -.02 - .012 * up, .068 + .010 * q) @ rot(x=-a * up) @ rot(y=90))


def ghost(s):
    """Her after-images: the outline of a moth, wings up."""
    for i in (0, 1):
        g = s.on("_ghosts[%d]" % i)
        body = vm.merge(vm.moved(vm.loft([(.02, .075, .070, 2), (.30, .10, .09, 2), (.70, .13, .11, 2), (1.02, .15, .12, 2), (1.30, .16, .12, 2)], 8), tr()), vm.moved(vm.ellipsoid(.13, .14, .13, 8, 5), tr(0, 1.50, .06)))
        g.add(body, "var:_ghost_mat")
        for side in (1, -1):
            for edge, y, vs in ((FORE, 1.30, (.02, 1)), (HIND, 1.20, (.02, 1))):
                w = nw.Wing(edge, cup=.05, pleat=0, scallop=0)
                us = [n / 9 for n in range(10)]
                sheet = nw.closed(*[[[w.at(u, v, z) for v in vs] for u in us] for z in (.004, -.004)])
                g.add(vm.moved(sheet, vm.scl(side, 1, 1) @ tr(.06, y, -.08) @ rot(y=16)), "var:_ghost_mat")


def build(b):
    s = Skin(b, __file__)
    vest = k.fade("4A4048", "85767C", .0, .5, 1)

    def change(p):
        if p["i"] in (13, 14, 16, 31, 32, 34):  # boots
            p["color"] = lambda co: tuple(k.srgb("6B5470"))
        elif p["i"] in (89, 110, 92, 113, 58):
            p["color"] = lambda co: tuple(k.srgb(PLUM))
    s.body(drop=[*range(81, 85), *range(102, 106), 91, 112, 44, 45, 46, 2, 3, 4, 5, "head", "cup", "cord", "scarf", "tails", "@_antenna", "radio", "image", 85, 87, 106, 108], change=change)
    mask(s)
    ruff(s)
    wings(s)
    trims(s)
    guards(s)
    ghost(s)
