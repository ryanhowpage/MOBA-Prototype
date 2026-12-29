"""Whale Fall (Deep Space): Drydock.

The walking crane carries the bones of a whale that came down long ago. Its
skull (_skull) lies over the cab like a hood, the cab's window lit under it, its
two jawbones (_jaw) reach round in front, its ribs (_ribs_l, _ribs_r) close
round the hull from a spine down his back. Coral, anemones and barnacles have
moved in, and small lit fish (_fish) live between them.
"""

import math
import random

import numpy as np
import vm
from skinkit import Skin
from skins import _sea_life as sea
from vm import Vector, lerp, rot, smoothstep, tr
from voyagers import o6kit as k

BONE, WORN, MOSS = "F4EBD6", "C4AF8E", "4F8E86"
PINK, ORANGE, PURPLE = ["B8325E", "FF6E92", "FFD0D6"], ["C85A1E", "FF9E48", "FFE0A0"], ["5A3AA8", "9A74F0", "DCC8FF"]
LONG = 2.3


def bone(co):
    """Old bone: pale on top, brown in the hollows, a little green below."""
    n = .5 * math.sin(co[0] * 31 + co[2] * 17) + .5 * math.sin(co[1] * 43 - co[2] * 27 + 2)
    return sea.blend(sea.rgb(BONE), sea.rgb(WORN), .22 + .26 * n)


def crust(s, node, p, n, r):
    bm, paint = sea.barnacle(r, 1.0, 5)
    sea.put(s, node, bm, paint, local=k.place(Vector(p), Vector(n)) @ rot(x=90), ink=False)


def anemone(s, node, p, up, r, stops, n=7):
    """A stalk with a crown of soft arms."""
    m = k.place(Vector(p), Vector(up)) @ rot(x=90)
    parts = [vm.lathe([(r * .60, 0), (r * .48, r * .5), (r * .62, r * 1.0), (r * .30, r * 1.04)], 7)]
    for i in range(n):
        a = 2 * math.pi * i / n
        d = Vector((math.cos(a), 0, math.sin(a)))
        parts.append(vm.tube([d * r * .42 + Vector((0, r * .92, 0)), d * r * .85 + Vector((0, r * 1.45, 0)), d * r * 1.20 + Vector((0, r * 1.62, 0))], r * .16, 4, [r * .20, r * .17, r * .08]))
    sea.put(s, node, vm.merge(*parts), lambda co: sea.ramp(stops, co[1] / (r * 1.6)), local=m, ink=False)


# ------------------------------------------------------------------ the skull

def skull_field(q):
    """The skull, its length squeezed by LONG so that rays from the middle reach all of it evenly."""
    p = q * np.array([1.0, 1.0, LONG])
    z = p[:, 2]
    p = p.copy()
    p[:, 1] += .30 * np.clip(z - .10, 0, None) ** 2          # the beak bows down
    m = k.mirror(p)
    d = k.ell(p, (0, .035, -.02), (.205, .165, .215))           # braincase
    d = k.su(d, k.cap(m, (.10, .02, .08), (.285, -.055, .13), .080, .062), .10)   # brow, out to the eye
    d = k.su(d, k.cap(m, (.285, -.055, .13), (.235, -.095, -.13), .048, .062), .06)   # cheek, back to the jaw hinge
    d = k.su(d, k.cap(m, (.095, .040, .10), (.030, .010, .84), .078, .030), .07)   # the two long bones of the beak
    d = k.su(d, k.ell(p, (0, -.010, .40), (.150, .045, .44)), .06)
    d = k.ss(d, k.cap(p, (0, .125, .22), (0, .055, .80), .030, .016), .03)   # the groove between them
    d = k.ss(d, k.ell(m, (.040, .150, .175), (.030, .070, .085)), .03)       # blowholes
    d = k.ss(d, k.ell(m, (.330, -.045, .175), (.075, .058, .085)), .03)     # eyes
    d = k.ss(d, k.ell(m, (.215, .085, -.04), (.075, .070, .110)), .05)      # temples
    return d / LONG


def skull(s):
    pitches = [-78, -55, -38, -24, -13, -4, 4, 12, 20, 28, 37, 48, 62, 78]
    bm = k.sculpt(skull_field, (0, .0, .13), [360 * i / 38 for i in range(38)], pitches, .55)
    m = vm.scl(1, 1, LONG)

    def paint(co):
        c = bone(co)
        deep = max(0.0, 1 - math.hypot(co[0], (co[1] - .10) * 1.2) / .055) * smoothstep(.05, .09, co[2])
        eye = max(0.0, 1 - math.hypot(abs(co[0]) - .30, co[1] + .06) / .075) * smoothstep(.03, .06, co[2])
        low = smoothstep(-.02, -.12, co[1])
        return sea.blend(sea.blend(c, sea.rgb("5C4630"), max(deep, eye) * .8), sea.rgb(MOSS), low * .45)
    up = tr(0, .02, .16)
    sea.put(s, "_skull", bm, paint, local=up @ m)
    pen = s.on("_skull")
    for q in (-1, 1):
        # Something still looks out of it.
        pen.add(vm.ellipsoid(.030, .030, .034, 8, 5), "2ED8D0g", local=up @ tr(.300 * q, -.060, .172))
        pen.add(vm.ellipsoid(.046, .044, .050, 10, 6), "3AA8F0a", local=up @ tr(.302 * q, -.060, .172))
    # Stitched to the cab by its own collar of rope.
    for q in (-1, 1):
        pen.add(vm.tube(sea.smooth([Vector((.20 * q, .04, .06)), Vector((.25 * q, -.05, .02)), Vector((.23 * q, -.16, .03))], 2), .013, 6), "C9A46A")
    top = lambda x, z: _drop(x, z)
    for x, z, up_, size, stops, seed in ((-.15, .06, (-.55, 1, -.10), .36, PINK, 3), (.135, .02, (.45, 1, -.30), .32, ORANGE, 12), (-.02, -.08, (-.05, 1, -.75), .30, PURPLE, 7)):
        bm, paint = sea.coral((x, top(x, z) - .012, z + .0), up_, size, stops, seed=seed, levels=3, r=.024)
        sea.put(s, "_skull", bm, paint)
    for x, z, r, stops in ((.045, .10, .036, PINK), (-.085, -.02, .030, ORANGE)):
        anemone(s, "_skull", (x, top(x, z) - .008, z), (x, 1, 0), r, stops)
    for x, z, r in ((.075, .46, .024), (.050, .52, .017), (-.085, .36, .026), (-.070, .43, .018), (.19, .22, .022), (-.05, .70, .016), (-.21, .24, .018)):
        crust(s, "_skull", (x, top(x, z) - .004, z), (x * 1.5, 1, 0), r)
    bm, paint = sea.starfish(.050, ("FFC46A", "F2682E"), h=.30)
    sea.put(s, "_skull", bm, paint, local=k.place(Vector((.085, top(.085, .335) + .004, .335)), Vector((.5, 1, .1))) @ rot(z=25))


def _drop(x, z):
    """Height of the skull's top at (x, z), in _skull's space."""
    y = .30
    while y > -.30:
        q = np.array([[x, y - .02, (z - .16) / LONG]])
        if skull_field(q)[0] < 0:
            return y
        y -= .004
    return 0.0


def jaw(s):
    for q in (-1, 1):
        pts = [(.235, .000, -.100), (.300, -.020, .02), (.372, -.075, .20), (.375, -.135, .38), (.275, -.180, .54), (.135, -.195, .635), (.030, -.190, .665)]
        line = sea.smooth([Vector((x * q, y, z)) for x, y, z in pts], 3)
        n = len(line) - 1
        bm = vm.tube(line, .04, 9, [lerp(.050, .021, smoothstep(0, 1, i / n)) for i in range(n + 1)])
        sea.put(s, "_jaw", bm, bone)
        sea.put(s, "_jaw", vm.ellipsoid(.058, .056, .058, 9, 5), bone, local=tr(.235 * q, .0, -.105))
        for i, r in ((8, .024), (10, .017), (13, .020)):
            crust(s, "_jaw", line[i] + Vector((.022 * q, .020, .008)), (q, .8, .3), r)
    bm, paint = sea.coral((.345, -.030, .24), (.55, 1, .25), .20, PURPLE, seed=21, levels=2, r=.016)
    sea.put(s, "_jaw", bm, paint)


# ------------------------------------------------------------------ the spine and ribs

RIBS = (.635, .490, .345, .200)


def rib_line(y, q, i):
    w = (1.0, 1.04, 1.02, .94)[i]
    pts = [(.045, .030, -.405), (.165, .050, -.420), (.300, .020, -.355), (.372 * w, -.035, -.170), (.385 * w, -.080, .020), (.360 * w, -.120, .205), (.270 * w, -.145, .315), (.150 * w, -.150, .350)]
    return sea.smooth([Vector((x * q, y + dy, z)) for x, dy, z in pts], 2)


def ribs(s):
    for q, node in ((1, "_ribs_l"), (-1, "_ribs_r")):
        to = s.b.mat(node).inverted() @ s.b.mat("torso")
        for i, y in enumerate(RIBS):
            line = rib_line(y, q, i)
            n = len(line) - 1
            bm = vm.tube(line, .02, 7, [lerp(.027, .015, j / n) * (1.12 if j == 1 else 1) for j in range(n + 1)])
            # Flat across, like a real one.
            mid = {j: p for j, p in enumerate(line)}
            for v in bm.verts:
                j = min(mid, key=lambda a: (mid[a] - v.co).length_squared)
                v.co.y = mid[j].y + (v.co.y - mid[j].y) * 1.45
            sea.put(s, node, bm, bone, local=to)
            if i in (0, 2):
                p = line[8 + i]
                crust(s, node, to @ (p + Vector((.012 * q, .020, 0))), (q, .8, .2), .022)
            if (i, q) in ((1, 1), (2, -1), (0, -1)):
                p = line[-3] + Vector((0, .018, .008))
                bm, paint = sea.coral(to @ p, (.25 * q, 1, .8), .17, (PINK, ORANGE, PURPLE)[i], seed=30 + i, levels=2, r=.014)
                sea.put(s, node, bm, paint)
    for i in range(8):
        y = lerp(.130, .860, i / 7)
        z = -.395 - .025 * math.sin(math.pi * i / 7)
        r = lerp(.050, .040, i / 7)
        m = tr(0, y, z)
        sea.put(s, "torso", vm.lathe([(r * .9, -.036), (r * 1.06, -.028), (r * .82, 0), (r * 1.06, .028), (r * .9, .036)], 9), bone, local=m)
        sea.put(s, "torso", vm.slab([(-.006, .030), (-.006, -.022), (.090, -.045), (.040, .024)], .020, .003, 1), bone, local=m @ tr(0, 0, -.030) @ rot(y=90), flat=True)
        for q in (-1, 1):
            sea.put(s, "torso", vm.tube([Vector((.030 * q, 0, 0)), Vector((.085 * q, .010, -.012)), Vector((.110 * q, .014, -.020))], .013, 5, [.018, .013, .007]), bone, local=m)
        if i < 7:
            sea.put(s, "torso", vm.cylinder(r * .85, r * .85, .040, 8), "3A8C98", local=tr(0, y + .052, z), ink=False)


def reef(s):
    """What lives on the machine itself: shoulders, back and boots."""
    for node, p, up, size, stops, seed in (("arm_l", (.050, .075, -.02), (.6, 1, -.2), .24, PINK, 41), ("arm_r", (-.050, .075, -.02), (-.6, 1, -.1), .26, PURPLE, 43)):
        bm, paint = sea.coral(p, up, size, stops, seed=seed, levels=2, r=.021)
        sea.put(s, node, bm, paint)
    anemone(s, "arm_l", (.035, .080, .050), (.3, 1, .4), .034, ORANGE)
    anemone(s, "arm_r", (-.035, .080, .055), (-.3, 1, .4), .032, PINK)
    for node, p, n, r in (("arm_l", (.10, -.42, .06), (1, 0, .4), .026), ("arm_l", (.10, -.47, .02), (1, 0, 0), .018), ("arm_r", (-.10, -.42, .05), (-1, 0, .4), .026),
                          ("torso", (.24, .30, .245), (.2, .3, 1), .022), ("torso", (-.25, .11, .24), (-.2, 0, 1), .024), ("torso", (-.21, .10, .25), (0, -.2, 1), .016),
                          ("torso", (.24, .32, -.255), (.2, .3, -1), .026), ("torso", (-.22, .14, -.27), (-.2, 0, -1), .022)):
        crust(s, node, p, n, r)
    # The hull's own lights, shining out between the ribs on every side.
    pen = s.on("torso")
    for q in (-1, 1):
        pen.add(k.block(.030, .42, .020, .004), "team", local=tr(.250 * q, .43, -.215), flat=True)
        pen.add(k.block(.044, .44, .020, .004), "0E2A38", local=tr(.250 * q, .43, -.208), flat=True)
        pen.add(k.block(.020, .40, .030, .004), "team", local=tr(.308 * q, .43, .10), flat=True)


def fish(s):
    """Small lit fish: one leads, two follow. They face +Z."""
    rnd = random.Random(6)
    for i in range(4):
        pen = s.on("_fish[%d]" % i)
        c, fin = (("2EC8E8g", "1E7AD0g"), ("5AE8C8g", "1E9AA8g"))[i % 2]
        for j, (at, sz) in enumerate((((0, 0, .02), 1.0), ((.052, .030, -.090), .60))):
            m = tr(*at) @ rot(y=rnd.uniform(-14, 14) if j else 0) @ vm.scl(sz, sz, sz)
            pen.add(vm.loft([(-.060, .005, .010, 2), (-.030, .016, .026, 2), (.005, .023, .038, 2), (.040, .019, .030, 2), (.066, .006, .010, 2)], 7, axis='z'), c, local=m)
            pen.add(vm.slab([(0, 0), (.045, .040), (.032, 0), (.045, -.040)], .006, .001, 1), fin, local=m @ tr(0, 0, -.054) @ rot(y=90), flat=True)
            pen.add(vm.slab([(-.030, 0), (.020, 0), (.030, .030)], .005, .001, 1), fin, local=m @ tr(0, .032, .0) @ rot(y=90), flat=True)
            if j == 0:
                for q in (-1, 1):
                    pen.add(vm.ellipsoid(.003, .0065, .0065, 7, 4), "0A1A2An", local=m @ tr(.0165 * q, .008, .042))


def build(b):
    s = Skin(b, __file__)
    s.body(drop=list(range(81, 132)) + list(range(156, 180)))
    skull(s)
    jaw(s)
    ribs(s)
    reef(s)
    fish(s)
