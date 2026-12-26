"""Clockwork Swarm (Deep Space): the Drone Druid, keeper of wound-up beetles.

A leather robe hung with cogs, a brass wheel for a mantle, a staff that is a
gear train, a winding key in his back, a beetle asleep on his hood and four
small machines with keys of their own for drones.
"""

import math

import vm
from skinkit import Skin
from skins._clockwork import FRONT, cog, key, rivets, spokes
from vm import Vector, lerp, rot, tr
from voyagers import o6kit as k
from voyagers import drone_druid as dd

BRASS, RICH, BRONZE, STEEL = "D2A040m", "F0C45Am", "8E5E2Am", "C6CCD6m"
VERDI, DARK = "4E8C80", "33221A"
EYE = "6AFFD8g"


def robe(s):
    p = s.on("robe")
    rows = ((-.34, 7, .112, 0), (-.655, 9, .122, .5))
    paints = (BRONZE, BRASS, VERDI + "m")
    for q, (y, n, r, off) in enumerate(rows):
        for i in range(n):
            a = 2 * math.pi * (i + off) / n
            wide = lerp(.225, .405, (-.04 - y) / .90) + .012
            at = Vector((math.sin(a) * wide, y, math.cos(a) * wide * .80))
            out = Vector((math.sin(a) * .8, .20, math.cos(a)))
            m = k.place(at, out) @ rot(z=17 * i)
            c = paints[(i + q) % 3]
            p.add(cog(r, r * .52, 11, .016, False), c, m @ tr(0, 0, -.002), flat=True)
            p.add(vm.lathe([(r * .56, 0), (r * .52, .008), (0, .008)], 12), DARK, m @ FRONT)
            p.add(spokes(r * .58, 4, r * .16, .008, .006), c, m)
            p.add(vm.lathe([(r * .20, .006), (r * .16, .024), (0, .026)], 8), RICH, m @ FRONT)


def mantle(s):
    p = s.on("_mantle")
    tilt = rot(x=6)
    p.add(cog(.335, .205, 20, .030), BRASS, tilt @ rot(x=-90) @ vm.scl(1, .82, 1), flat=True)
    p.add(cog(.275, .185, 26, .026), BRONZE, tilt @ tr(0, .028, 0) @ rot(x=-90) @ vm.scl(1, .84, 1), flat=True)
    p.add(rivets([((math.sin(a) * .250, .054, math.cos(a) * .210), (0, 1, 0)) for a in [math.pi / 5 * i for i in range(10)]], .011), RICH, tilt)


def works(s):
    """The spring barrel on his back, where the hive was."""
    p = s.on("torso")
    m = tr(0, .335, -.225)
    p.add(vm.cylinder(.125, .125, .29, 20, .014), k.fade("6A431F", "C28E3E", -.02, .30, 1), m @ tr(0, -.145, 0))
    for y in (-.135, .135):
        p.add(vm.torus(.126, .013, 22, 5), BRASS, m @ tr(0, y, 0))
    p.add(vm.torus(.128, .012, 22, 5), "team", m @ tr(0, .088, 0))
    p.add(vm.lathe([(.062, 0), (.062, .014), (.045, .024), (.030, .024)], 18), BRASS, m @ tr(0, .005, -.112) @ rot(x=-90))
    for e in (-1, 1):
        for y in (-.09, -.045, .040):
            p.add(k.bar(.034, .014, .02), EYE, m @ rot(y=52 * e) @ tr(0, y, -.119))
    key(s.on("_key"), tr(0, 0, .02), .072, STEEL, BRASS)


def beetle(s):
    """Asleep on the hood, six feet hooked into the cloth."""
    p = s.on("_perch")
    p.add(vm.ellipsoid(.098, .046, .138, 16, 8), DARK + "m", tr(0, .020, -.020))
    for e in (-1, 1):
        shell = vm.sphere_patch(.102, 5 if e > 0 else 185, 175 if e > 0 else 355, 4, 87, 10, 5, ry=.082, rz=.142)
        p.add(shell, k.fade("8A5A22", "F0BE52", .02, .09, 1), tr(.003 * e, .018, -.026), ao=True)
        p.add(vm.tube([(.040 * e, .092, .050), (.052 * e, .094, -.020), (.044 * e, .078, -.095)], .006, 4, [.003, .007, .003]), BRONZE)
        p.add(vm.ellipsoid(.017, .016, .014, 8, 5), EYE, tr(.034 * e, .040, .150))
        for z, a in ((.060, .5), (-.015, 0), (-.085, -.5)):
            d = Vector((e, 0, a * .55))
            root = Vector((.080 * e, .022, z))
            p.add(vm.tube([root, root + d * .060 + Vector((0, .034, 0)), root + d * .108 + Vector((0, -.050, 0)), root + d * .116 + Vector((0, -.092, 0))], .009, 5, [.011, .010, .007, .003]), BRONZE)
        p.add(vm.tube([(.018 * e, .044, .165), (.040 * e, .074, .205), (.064 * e, .076, .232)], .004, 4), BRONZE)
    p.add(vm.ellipsoid(.056, .038, .046, 12, 7), "5A3A20m", tr(0, .030, .120))
    p.add(vm.torus(.030, .010, 12, 5), BRASS, tr(0, .098, -.030))
    key(s.on("_perch_key"), rot(x=90), .040, STEEL, BRASS)


def staff(s):
    p = s.on("_staff")
    p.add(vm.cylinder(.030, .030, .10, 10, .008), BRASS, tr(0, 1.05, 0))
    arm = [(.0, 1.07, -.022), (-.12, 1.09, -.022), (-.21, 1.115, -.022)]
    p.add(vm.tube(arm, .014, 6), BRONZE)
    p.add(vm.tube([(0, 1.10, -.022), (.03, 1.20, -.022), (.05, 1.28, -.022)], .017, 6), BRONZE)
    g = s.on("_gear_big")
    g.add(cog(.190, .132, 18, .036), BRASS, tr(0, 0, -.018), flat=True)
    g.add(spokes(.140, 6, .022, .020, -.010), BRONZE, flat=True)
    for z in (-1, 1):
        q = rot(y=0 if z > 0 else 180)
        g.add(vm.lathe([(.062, 0), (.062, .022), (.054, .030), (.046, .030)], 18), RICH, q @ FRONT)
        # The brood shows in the hub, on both sides.
        g.add(vm.lathe([(.047, .020), (.034, .038), (0, .046)], 14), "var:_lantern_mat", q @ FRONT)
    g = s.on("_gear_small")
    g.add(cog(.118, .070, 11, .030), STEEL, tr(0, 0, -.015), flat=True)
    g.add(spokes(.080, 5, .017, .016, -.008), STEEL, flat=True)
    for z in (0, 180):
        g.add(vm.lathe([(.030, 0), (.028, .022), (0, .028)], 10), RICH, rot(y=z) @ FRONT)


def drones(s):
    """The three broods as wind-up toys: a fat bee with cog wings, a long wasp
    with blades, a shelled beetle. Each carries its key and its light."""
    for i in range(4):
        glow = "var:_drone_mats[%d]" % i
        for f in range(3):
            path = "1/%d/%d" % (i, f)
            q = s.b.bone(path)

            def add(bm, c, local=None, flat=False):
                role, paint = (c, None) if c.startswith("var:") else ("rgb:FFFFFF+metal", (lambda h: lambda co: h)(tuple(k.srgb(c))))
                s.b.add(bm, role, q, at=path, local=local, color=paint, ao=False, flat=flat)
            top, size = (.052, .016) if f == 0 else (.034, .014) if f == 1 else (.054, .017)
            back = -.022 if f != 1 else -.050
            add(vm.cylinder(size * .3, size * .3, size * 2.4, 5), "C6CCD6", tr(0, top - .006, back))
            for e in (-1, 1):
                add(vm.torus(size * .72, size * .26, 8, 4), "C6CCD6", tr(size * .92 * e, top + size * 2.5, back) @ FRONT)
            if f == 0:
                add(vm.moved(vm.lathe([(.012, -.072), (.044, -.050), (.058, -.018), (.050, .016), (.030, .030)], 10), FRONT), "C08A36")
                for z, r in ((-.044, .0505), (-.008, .0585)):
                    add(vm.torus(r, .0085, 10, 4), glow, tr(0, 0, z) @ FRONT)
                add(vm.ellipsoid(.034, .032, .028, 8, 5), "4A2E1A", tr(0, 0, .046))
                for e in (-1, 1):
                    add(cog(.052, .030, 8, .005), "E4BC62", tr(.064 * e, .040, .004) @ rot(x=-90, z=18 * e), flat=True)
                    add(vm.ellipsoid(.011, .012, .010, 5, 4), glow, tr(.018 * e, .008, .068))
            elif f == 1:
                add(vm.moved(vm.lathe([(.003, -.180), (.010, -.140), (.032, -.100), (.034, -.062), (.018, -.030), (.012, -.012)], 8), FRONT), "D8A648")
                for z, r in ((-.110, .029), (-.082, .035), (-.054, .032)):
                    add(vm.torus(r, .006, 8, 4), glow, tr(0, 0, z) @ FRONT)
                add(vm.ellipsoid(.028, .030, .036, 7, 5), "8A5A28", tr(0, .002, .014))
                add(vm.ellipsoid(.026, .022, .022, 7, 4), "3A2418", tr(0, 0, .062))
                for e in (-1, 1):
                    for a, n in ((16, .135), (-14, .100)):
                        add(vm.slab([(0, -.007), (n * .6, -.017), (n, -.004), (n * .8, .010), (0, .007)], .004, 0), "F0DCA8", tr(.016 * e, .030, .012) @ rot(y=0 if e > 0 else 180) @ rot(y=a * 1.0) @ rot(x=-78, z=12), flat=True)
                    add(vm.ellipsoid(.010, .011, .010, 5, 4), glow, tr(.017 * e, .004, .074))
            else:
                add(vm.ellipsoid(.066, .028, .078, 9, 5), "3A2418", tr(0, -.006, 0))
                for e in (-1, 1):
                    add(vm.sphere_patch(.070, 6 if e > 0 else 186, 174 if e > 0 else 354, 6, 86, 6, 3, ry=.056, rz=.084), "B8743A", tr(.002 * e, .002, -.012))
                    add(vm.tube([(.026 * e, .052, .030), (.038 * e, .050, -.012), (.030 * e, .042, -.058)], .008, 4, [.004, .009, .004]), glow)
                    add(vm.ellipsoid(.011, .010, .010, 5, 4), glow, tr(.022 * e, .006, .088))
                    for z in (-.040, .002, .040):
                        add(vm.tube([(.056 * e, -.006, z), (.092 * e, .004, z * 1.3), (.108 * e, -.036, z * 1.5)], .005, 3), "3A2418")
                add(vm.ellipsoid(.034, .024, .024, 8, 4), "5A3A20", tr(0, 0, .074))


def build(b):
    s = Skin(b, __file__)
    s.body(drop=["scapular", "hive", "drones", *range(5, 23), *range(85, 93), 94, 95, *range(111, 119), *range(204, 229)])
    robe(s)
    mantle(s)
    works(s)
    beetle(s)
    staff(s)
    drones(s)
