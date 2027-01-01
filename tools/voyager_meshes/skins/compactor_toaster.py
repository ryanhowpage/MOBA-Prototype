"""Toaster (Dock): Compactor.

A chrome toaster on two legs: round shoulders, two slices standing in the slots,
red-hot wires behind the teeth, a lever on one side and a dial on the other, a
plug on its cord at the back and oven mitts for hands.
"""

import math
import random

import vm
from skinkit import Skin
from skins import _desert as desert
from skins import _islands as isle
from vm import Vector, lerp, rot, scl, smoothstep, tr
from voyagers import o6kit as k

BAY, LAMP, WARN = "var:_bay_mat", "var:_lamp_mat", "var:_warn_mat"
CHROME, CHROME_DK, BAKE, BAKE_LT = "E4EAF0", "9AA6B4", "1E1B1C", "3A3436"
MITT, MITT_LT, CUFF = "F29A38", "FFC06A", "FFF1D8"
CRUST, TOAST, BUTTER = "9A5A24", "E9B568", "FFE27A"


def shine(co):
    """Chrome that carries a painted horizon: pale above, dark below."""
    y = co[1] - .52
    c = isle.mix("8794A4", "F6FAFF", smoothstep(-.45, .40, y))
    return isle.mix(c, "59636F", .75 * smoothstep(.07, .0, abs(y + .06)))


def body(s):
    def change(p):
        if p["role"] == "hull" and "door" in p["by"]:
            p["role"], p["color"] = BAY, None  # the slats in the doors are the wires
        return True
    s.body(drop=["funnel", "cube", "engine", "brow", "hopper", "arm@hand_l", "arm@hand_r"], change=change)
    p = s.on("torso")
    # The mouth's own frame: sides, floor, roof and back, in black bakelite.
    for q in (-1, 1):
        p.add(k.block(.060, .94, .70, .010), BAKE, tr(.440 * q, .53, 0), flat=True)
        p.add(k.block(.018, .74, .030, .004), BAY, tr(.402 * q, .53, .26), flat=True)
    p.add(k.block(.92, .94, .060, .010), BAKE, tr(0, .53, -.330), flat=True)
    p.add(k.block(.98, .090, .72, .014), BAKE, tr(0, .045, 0), flat=True)
    p.add(k.block(.96, .080, .72, .014), BAKE, tr(0, 1.010, 0), flat=True)
    # The shell: one bent sheet of chrome from door to door, and the round top.
    def bend(y, grow):
        pts = []
        for i in range(25):
            a = lerp(47, 313, i / 24)
            pts.append(isle.oval(.520 + grow, .400 + grow, a, 5.0) + Vector((0, y, -.004)))
        return pts
    rows = [bend(y, g) for y, g in ((.085, -.004), (.12, .004), (.30, .010), (.46, .012), (.62, .012), (.80, .010), (1.00, .004))]
    grid = [[rows[j][i] for j in range(len(rows))] for i in range(25)]
    p.add(vm.merge(*k.shell(grid, .020)), shine, flat=False)
    top = [(.985, .528, .408, 5.0), (1.060, .522, .402, 5.0), (1.130, .488, .368, 4.6), (1.170, .430, .310, 4.4), (1.184, .36, .24, 4.4)]
    p.add(vm.loft([(y, rx, rz, n, 0, -.004) for y, rx, rz, n in top], 40, None, 0.0), lambda co: isle.mix("A9B6C4", "FFFFFF", smoothstep(.99, 1.13, co[1])))
    for y, w in ((.060, .535), (.990, .536)):
        p.add(vm.band(y, y + .026, w, w - .120, 5.0, .018, 44, 0, -.004), BAKE_LT)
    p.add(vm.band(.028, .058, .532, .412, 5.0, .018, 44, 0, -.004), "team")
    p.add(vm.band(1.018, 1.034, .533, .413, 5.0, .012, 44, 0, -.004), "team")
    # Two slots, framed in black.
    for z in (-.130, .085):
        p.add(vm.slab(k.chamfered(.70, .150, .045), .018, .005, 1), BAKE, tr(0, 1.186, z) @ rot(x=90), flat=True)
        p.add(k.block(.60, .006, .080, .002), BAY, tr(0, 1.197, z), flat=True)
    # A long window over the doors: five wires glow behind it.
    h = s.on("head")
    h.add(vm.slab(k.chamfered(.78, .165, .060), .080, .012, 1), BAKE, tr(0, 0, .030), flat=True)
    h.add(vm.slab(k.chamfered(.72, .110, .042), .020, .005, 1), CHROME_DK + "m", tr(0, 0, .068), flat=True)
    h.add(vm.slab(k.chamfered(.69, .080, .034), .020, .004, 1), BAKE, tr(0, 0, .072), flat=True)
    for i, x in enumerate((-.265, -.140, 0, .140, .265)):
        r = (.024, .034, .024, .034, .024)[i]
        h.add(vm.ellipsoid(r * 1.55, r, .016, 12, 6), LAMP, tr(x, 0, .084))
    # The lever on its left, in a long slot.
    m = tr(.534, .60, .040) @ rot(y=90)
    p.add(vm.slab(k.chamfered(.075, .52, .030), .016, .004, 1), BAKE, m, flat=True)
    p.add(k.bar(.020, .43, .010), "4A4446", m @ tr(0, 0, .006))
    p.add(k.block(.040, .046, .060, .006), CHROME_DK + "m", m @ tr(0, .120, .024), flat=True)
    p.add(vm.loft([(-.036, .090, .026, 4.0), (0, .098, .034, 4.0), (.036, .090, .026, 4.0)], 14, 0.0, 0.0), BAKE, m @ tr(0, .120, .062))
    # The dial on its right, turned to dark, with a small light under it.
    m = tr(-.534, .56, .02) @ rot(y=-90)
    p.add(vm.moved(vm.cylinder(.120, .116, .016, 24, .004), rot(x=90)), CHROME_DK + "m", m)
    for i in range(9):
        a = -120 + 30 * i
        isle.plain(p, k.bar(.010, .026, .006), (CUFF, "FF9A3C")[i > 5], m @ rot(z=-a) @ tr(0, .098, .018), ao=False)
    p.add(vm.moved(vm.lathe([(.078, 0), (.074, .040), (.060, .050), (.001, .050)], 18), rot(x=90)), BAKE, m @ tr(0, 0, .012))
    p.add(k.block(.022, .120, .020, .005), CUFF, m @ rot(z=-105) @ tr(0, .008, .066), flat=True)
    p.add(vm.moved(vm.ellipsoid(.018, .018, .012, 8, 5), rot()), BAY, m @ tr(0, -.170, .010))
    # The beacon is the ready light.
    p.add(vm.lathe([(.036, 1.080), (.040, 1.096), (.028, 1.110)], 12), BAKE, tr(-.435, 0, .290))
    s.on("_warn").add(vm.lathe([(.030, .016), (.032, .040), (.020, .062), (.001, .070)], 12), WARN)
    # Behind: the crumb tray with its handle, and the cord.
    p.add(k.block(.54, .070, .040, .008), CHROME_DK + "m", tr(0, .130, -.415), flat=True)
    p.add(vm.tube([(-.10, .130, -.430), (-.10, .130, -.470), (.10, .130, -.470), (.10, .130, -.430)], .012, 6), BAKE)
    p.add(k.block(.36, .040, .020, .006), "team", tr(0, .80, -.424), flat=True)
    cord = isle.smooth([(.20, .22, -.400), (.23, .24, -.480), (.10, .40, -.500), (-.12, .36, -.500), (-.26, .56, -.490), (-.36, .70, -.480), (-.40, .675, -.500)], 5)
    p.add(vm.tube(cord, .017, 7), BAKE_LT)
    c = s.on("_can")
    c.add(vm.tube([(0, .010, 0), (0, -.060, 0)], .017, 7), BAKE_LT)
    c.add(vm.loft([(-.050, .026, .024, 3.0), (-.080, .046, .034, 3.4), (-.150, .050, .036, 3.4), (-.165, .040, .028, 3.4)], 14, 0.0, 0.0), BAKE)
    for x in (-.022, .022):
        c.add(k.block(.010, .060, .024, .002), "E8B84Am", tr(x, -.192, 0), flat=True)


def slice_(w, h, thick):
    """A slice of bread standing on y 0: its outline has the round top loaf."""
    pts = [(-w * .42, 0), (w * .42, 0), (w * .44, h * .52), (w * .50, h * .66), (w * .49, h * .84), (w * .38, h * .96), (w * .16, h), (0, h * .975), (-w * .16, h), (-w * .38, h * .96), (-w * .49, h * .84), (-w * .50, h * .66), (-w * .44, h * .52)]
    return pts, vm.slab(pts, thick, .016, 1)


def bread(s):
    p = s.on("_cube")
    for z, tilt, dy in ((-.090, 2, .0), (.125, -4, -.050)):
        m = tr(0, -.330 + dy, z) @ rot(z=tilt)
        pts, bm = slice_(.58, .540, .090)
        p.add(bm, lambda co: isle.mix(CRUST, "C07A34", isle.cloud(co, 12, 2)), m, flat=True)
        inner = [(x * .86, .020 + y * .93) for x, y in pts]
        for q in (-1, 1):
            face = vm.slab(inner, .012, .004, 1)
            p.add(face, lambda co: isle.mix("D08A3C", "F6CF8A", .25 + .95 * isle.cloud(co, 9, 5)), m @ tr(0, 0, .046 * q), flat=True)
    # A pat of butter slides down the front one.
    m = tr(.03, -.380, .125) @ rot(z=-4)
    p.add(k.block(.130, .110, .030, .010), BUTTER, m @ tr(0, .390, .064) @ rot(z=12), flat=True)
    p.add(vm.merge(vm.moved(vm.ellipsoid(.075, .055, .010, 10, 5), tr(0, .330, .054)), vm.moved(vm.ellipsoid(.018, .055, .012, 7, 5), tr(-.030, .270, .054))), "FFD65A", m)
    # Crumbs, in the teeth and on the floor.
    rnd = random.Random(3)
    for name, q in (("_door_l", 1), ("_door_r", -1)):
        d = s.on(name)
        for i in range(9):
            r = rnd.uniform(.010, .020)
            isle.plain(d, k.block(r * 1.6, r, r * 1.3, r * .3), (TOAST, CRUST, "F6CF8A")[i % 3], tr(-q * rnd.uniform(.41, .47), rnd.uniform(-.40, .40), rnd.uniform(.045, .060)) @ rot(rnd.uniform(0, 90), rnd.uniform(0, 90), 0), True)


def mitts(s):
    for name, q in (("hand_l", 1), ("hand_r", -1)):
        p = s.on(name)
        quilt = lambda co: isle.mix("D97A1E", MITT_LT, .35 + .65 * min(abs(math.sin((co[0] + co[1]) * 38)), abs(math.sin((co[0] - co[1]) * 38))) ** .5)
        p.add(vm.loft([(-.040, .130, .078, 2.6), (-.110, .158, .092, 2.6), (-.220, .172, .096, 2.6), (-.330, .165, .090, 2.6), (-.420, .125, .072, 2.4), (-.465, .060, .040, 2.2)], 22, .3, .6), quilt)
        # The thumb, on the inner side, and a loop to hang it by.
        p.add(vm.loft([(-.150, .055, .060, 2.2, -.120 * q, 0), (-.215, .062, .062, 2.2, -.185 * q, .010), (-.290, .058, .056, 2.2, -.222 * q, .016), (-.345, .034, .036, 2.0, -.230 * q, .016)], 14, .4, .6), quilt)
        p.add(vm.loft([(.040, .118, .082, 2.6), (.030, .142, .096, 2.6), (-.040, .148, .100, 2.6), (-.056, .140, .092, 2.6)], 22, None, None), CUFF)
        p.add(vm.band(-.030, -.006, .150, .102, 2.6, .012, 24), "team")
        p.add(vm.moved(vm.torus(.026, .007, 10, 5), rot(y=90)), CUFF, tr(.150 * q, .030, 0))


def build(b):
    s = Skin(b, __file__)
    body(s)
    bread(s)
    mitts(s)
    desert.slim(b, 24600)
