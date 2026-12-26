"""Obsidian Crown (Deep Space): Magnetar.

A queen of volcanic glass. Her head is a shell of separate cut plates with the
violet star shining through the gaps, shards stand on her shoulders, blades of
glass hang from her waist (`_blade`), and an iron crown floats over it all
(`_crown`). It has never touched her.
"""

import math
import random

import vm
from skinkit import Skin
from vm import Vector, lerp, rot, tr
from skins import _silk as si
from voyagers import magnetar as mg
from voyagers import o6kit as k

GLASS, EDGE, SHEEN = "1B1626m", "3A2E54m", "2A2140m"
IRON, WORN = "4C465Em", "8A82A6mn"
SEAM, HOT = "A650FFg", "E6C2FFg"


def sliver(length, wide, thick, lean=0.0, tip=.0):
    """A cut splinter of glass along +Y with an off-center ridge."""
    pts = [Vector((-wide * .55, 0, 0)), Vector((wide * .5, 0, 0)), Vector((wide, length * .30, 0)), Vector((lean, length, tip)), Vector((-wide * .85, length * .42, 0)),
           Vector((wide * .15, length * .28, thick)), Vector((-wide * .1, length * .05, thick * .7)), Vector((0, length * .30, -thick * .8))]
    return k.shard(pts, 0)


def edge(pen, length, wide, thick, m, lean=0.0, tip=.0):
    """The violet seam down one side of a sliver."""
    pen.add(vm.tube([m @ Vector(p) for p in ((wide * .5, 0, 0), (wide, length * .30, 0), (lean, length, tip))], .006, 4, [.003, .007, .002]), SEAM)


def head(s):
    f = s.on("_face")
    n = 8
    lv = [(.150, .105, .110), (.030, .152, .160), (-.095, .108, .122)]
    rings = [[Vector((rx * math.sin(2 * math.pi * (i + (.5 if j == 1 else 0)) / n), y, rz * math.cos(2 * math.pi * (i + (.5 if j == 1 else 0)) / n))) for i in range(n)] for j, (y, rx, rz) in enumerate(lv)]
    top, chin = Vector((0, .225, -.02)), Vector((0, -.215, .030))
    faces = []
    for i in range(n):
        j = (i + 1) % n
        faces.append([top, rings[0][i], rings[0][j]])
        faces.append([rings[0][i], rings[1][i], rings[0][j]])
        faces.append([rings[0][j], rings[1][i], rings[1][j]])
        faces.append([rings[1][i], rings[2][j], rings[1][j]])
        faces.append([rings[1][i], rings[2][i], rings[2][j]])
        faces.append([rings[2][i], chin, rings[2][j]])
    for i, bm in enumerate(si.facets(faces, (0, 0, 0), .90, .016, .0, w=0)):
        f.add(bm, (GLASS, SHEEN, GLASS, EDGE, SHEEN)[i % 5], flat=True)
    # The star shows through every crack.
    f.add(vm.ellipsoid(.112, .150, .118, 12, 9), "7A2EE0g", tr(0, .005, 0))
    for q in (-1, 1):
        f.add(k.shard([Vector(p) for p in ((.022 * q, .008, .158), (.040 * q, .036, .166), (.098 * q, .058, .128), (.052 * q, .012, .152), (.050 * q, .028, .176))], 0), HOT, flat=True)
    f.add(vm.tube([(.012, .150, .118), (-.006, .085, .150), (.014, .030, .172), (-.004, -.050, .152), (.012, -.115, .122)], .0055, 4), HOT)


def crown(s):
    c = s.on("_crown")
    r = .235
    c.add(vm.lathe([(r - .016, -.034), (r + .004, -.036), (r + .012, 0), (r + .004, .036), (r - .016, .034)], 24, False, False), IRON, flat=True)
    c.add(vm.lathe([(r - .016, .034), (r - .024, 0), (r - .016, -.034)], 24, False, False), "2A2636m", flat=True)
    for y in (-.036, .036):
        c.add(vm.torus(r, .008, 24, 4), WORN, tr(0, y, 0))
    tall = (.34, .17, .27, .13, .31, .19, .24, .15, .30, .18, .25)
    for i, ln in enumerate(tall):
        a = 360 / len(tall) * i
        m = rot(y=a) @ tr(0, .026, r - .004) @ rot(x=9 + (i % 3) * 3, z=(-4, 3, 0)[i % 3])
        c.add(sliver(ln, .036 if ln > .2 else .028, .026, .010), IRON if i % 2 else GLASS, m, flat=True)
        if i % 2 == 0:
            edge(c, ln, .036, .026, m, .010)
        g = rot(y=a) @ tr(0, 0, r + .012)
        gem = [(0, -.032), (.020, 0), (0, .032), (-.020, 0)]
        c.add(si.blade(gem, .012, -.004, (0, 0, .024), w=0), HOT if i % 2 == 0 else SEAM, g, flat=True)


def shoulders(s):
    for q, name in ((1, "_shard_l"), (-1, "_shard_r")):
        p = s.on(name)
        for i, (out, fwd, ln, w) in enumerate(((58, -8, .36, .085), (30, 14, .30, .075), (82, 16, .27, .075), (40, -34, .29, .070), (72, -38, .23, .062), (12, -14, .21, .058), (100, -12, .20, .060))):
            m = tr(.012 * q, -.01 - .004 * i, .02 * math.sin(i * 2)) @ rot(z=-out * q) @ rot(x=fwd) @ rot(y=(i * 47) % 360)
            p.add(sliver(ln, w, w * .62, .012), (GLASS, EDGE, SHEEN)[i % 3], m, flat=True)
            if i in (0, 1, 3):
                edge(p, ln, w, w * .62, m, .012)
        # The team light under the shards, front, side and back.
        p.add(k.sweep([(.135 * math.sin(math.radians(a)) * q, -.055, .135 * math.cos(math.radians(a))) for a in range(-10, 191, 25)], (0, 1, 0), k.chamfered(.028, .022, .005)), "team", tr(.015 * q, 0, 0), flat=True)


def blades(s):
    for i in range(9):
        p = s.on("_blade[%d]" % i)
        ln = (.62, .50, .57, .46, .64, .64, .46, .57, .50)[i]
        w = .100 if i % 2 == 0 else .086
        m = rot(z=180)
        p.add(sliver(ln, w, .042, .018 * (1 if i % 2 else -1)), (GLASS, SHEEN, EDGE)[i % 3], m, flat=True)
        edge(p, ln, w, .042, m, .018 * (1 if i % 2 else -1))
        p.add(sliver(ln * .55, w * .62, .030, 0), (EDGE, GLASS, SHEEN)[i % 3], tr(0, .004, .030) @ rot(z=180), flat=True)
        p.add(k.block(.060, .036, .026, .005), IRON, tr(0, 0, .012), flat=True)


def body(s):
    t = s.on("torso", vm.split(s.b.bone("torso"), s.b.bone("hips"), .12, .18))
    rnd = random.Random(7)
    # Breast and back in cut plates that follow the body.
    cols, ys = 14, [.665, .565, .455, .345, .235, .160]
    pt = lambda i, j: mg.BODY.around(360 / cols * (i + (.5 if j % 2 else 0) + .18 * math.sin(i * 5 + j * 3)), ys[j] + (.012 * math.sin(i * 7 + j) if 0 < j < 5 else 0), .020)[0]
    faces = []
    for j in range(5):
        for i in range(cols):
            a, b, c, d = pt(i, j), pt(i + 1, j), pt(i, j + 1), pt(i + 1, j + 1)
            faces += [[a, c, b], [b, c, d]] if j % 2 == 0 else [[a, d, b], [a, c, d]]
    for i, f in enumerate(faces):
        mid = sum(f, Vector()) / 3
        for bm in si.facets([f], (0, mid.y, 0), .93, .012 + .010 * rnd.random(), .0, w=0):
            t.add(bm, (GLASS, SHEEN, GLASS, EDGE)[rnd.randrange(4)], flat=True)
    t.add(mg.BODY.mesh(20, cap0=.2), "3E1C6E", vm.scl(1.045, 1, 1.05))
    # The great crack, from both shoulders to the belt.
    for line in (((-.150, .640), (-.095, .560), (-.110, .500), (-.030, .400), (.010, .330), (-.012, .250), (.012, .170)), ((.160, .645), (.120, .560), (.060, .500), (.045, .430), (-.030, .400)), ((-.110, .500), (-.170, .440)), ((.045, .430), (.110, .370))):
        t.add(vm.tube([mg.BODY.on(x, y, .044)[0] for x, y in line], .0085, 5), "var:_emit_mat")
    # A collar of short splinters round the neck, the star's light inside it.
    c = s.on("torso")
    for i in range(12):
        a = 30 * i + 15
        front = abs(((a + 180) % 360) - 180) < 40
        c.add(sliver(.10 if front else .19 + .04 * (i % 2), .052, .026, .0), (GLASS, EDGE)[i % 2], rot(y=a) @ tr(0, .705, .170) @ rot(x=26), flat=True)
    c.add(vm.cylinder(.130, .110, .020, 16), SEAM, tr(0, .735, 0))
    # The team light on her back.
    c.add(k.block(.060, .22, .030, .008), IRON, tr(0, .47, -.196), flat=True)
    c.add(k.block(.032, .18, .024, .006), "team", tr(0, .47, -.210), flat=True)


def fields(s):
    """What circles her: splinters on thin arcs of light."""
    for i in range(3):
        p = s.on("_fields[%d]" % i)
        r = (.34, .40, .46)[i]
        for j in range(2):
            a0 = 180 * j + 40 * i
            p.add(vm.tube([(r * math.cos(math.radians(a)), 0, r * math.sin(math.radians(a))) for a in range(a0, a0 + 91, 13)], .005, 4, [.001, .003, .005, .006, .006, .005, .003, .001]), SEAM)
            a = math.radians(a0 + 98)
            m = tr(r * math.cos(a), 0, r * math.sin(a)) @ rot(y=-math.degrees(a), z=20) @ tr(0, -.05, 0)
            p.add(sliver(.13 - .02 * i, .026, .018), (GLASS, EDGE)[j], m, flat=True)


def limbs(s):
    for a, q in (("arm_l", 1), ("arm_r", -1)):
        p = s.on(a)
        for i, (y, ang, ln, w) in enumerate(((-.36, 90, .20, .052), (-.38, 20, .16, .044), (-.38, 160, .16, .044))):
            p.add(sliver(ln, w, .030, .008), (EDGE, GLASS, SHEEN)[i], rot(y=ang * q) @ tr(0, y - .13, .068) @ rot(x=10), flat=True)
    for a, q in (("leg_l", 1), ("leg_r", -1)):
        p = s.on(a)
        for i, (y, ang, ln, w) in enumerate(((-.80, 0, .30, .070), (-.80, 75, .24, .056), (-.80, -75, .24, .056))):
            p.add(sliver(ln, w, .032, .006), (GLASS, EDGE, SHEEN)[i], rot(y=ang * q) @ tr(0, y, .082) @ rot(x=2), flat=True)
        p.add(vm.tube([(0, -.60, .118), (.012, -.66, .122), (-.008, -.72, .120), (0, -.79, .112)], .006, 4), SEAM)


def build(b):
    s = Skin(b, __file__)
    paint = {"C6CCDA": "241D34", "D6A02A": "6A6088", "939BAD": "5C5672", "3A2C2A": "241D34", "F2EBD8": "8A82A6", "241F2C": "14101C"}

    def change(p):
        role = p["role"]
        for old, new in paint.items():
            if role.startswith("rgb:" + old):
                p["role"] = role.replace(old, new)
        if role.startswith("hull") or role.startswith("trim"):
            p["role"] = role.replace("hull", "rgb:1E182B").replace("trim", "rgb:2E2640")
    drop = list(range(1, 16)) + ["bottle", "magnet", "skirt", "rings", "drift", "hip", "star@head"] + [69, 81, 129, 130, 131, 132, 149, 150, 151, 152, 167, 168, 169, 134, 135, 154, 155]
    drop += list(range(170, 212)) + list(range(212, 300))
    drop = [d for d in drop if d not in (211,)]
    s.body(drop=drop, change=change)
    head(s)
    crown(s)
    shoulders(s)
    blades(s)
    body(s)
    fields(s)
    limbs(s)
