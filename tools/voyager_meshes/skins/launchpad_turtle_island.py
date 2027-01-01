"""Turtle Island (Deep Space): Launchpad.

A great old sea turtle with a beach on its back. The deck is the shell: mossy
plates round the rim, sand in the middle with the launch ring in it. Its kind
head looks out in front, four flippers stand where the legs were, a palm grows
where the tower stood with a driftwood lookout round its trunk, two coconuts
lie where the tanks were and the cab is a beach hut with a straw roof.
"""

import math
import random

import vm
from skinkit import Skin
from skins import _desert as desert
from skins import _harbor as harbor
from skins import _islands as isle
from skins import _sea_life as sea
from skins import _wild as wild
from vm import Vector, lerp, rot, scl, smoothstep, tr
from voyagers import o6kit as k

RING, TRENCH, VENT, BEACON = "var:_ring_mat", "var:_trench_mat", "var:_vent_mat", "var:_beacon_mat"
SPOTS = [(-.62, .52), (.62, .52), (-.62, -.52), (.62, -.52)]
SKIN, SKIN_DK, CREAM = "8CCB8A", "4FA085", "FBEEC2"
WOOD, WOOD_DK = "E6CDA2", "A08258"
N = 3.2


def hide(co):
    """Its skin: green in patches, each one darker in the middle."""
    return isle.mix(SKIN_DK, SKIN, .55 + .45 * isle.cloud(co, 8, 2.0))


def shell(s):
    p = s.on("_deck")
    # The belly, pale and ribbed, and the skin between it and the shell.
    belly = vm.loft([(-.185, .40, .34, N), (-.165, .50, .43, N), (-.115, .58, .50, N), (-.060, .625, .545, N)], 28, 0.0, None)
    p.add(belly, lambda co: isle.mix("B9A46C", CREAM, .5 + .5 * math.sin(co[2] * 58)))
    p.add(vm.loft([(-.090, .60, .52, N), (-.030, .68, .59, N), (.010, .70, .61, N)], 28, None, None), hide)
    # The rim: plates that overlap like tiles, mossy on top. In front they leave
    # room for the neck.
    n = 22
    for i in range(n):
        a = 360 / n * (i + .5)
        front = min(a, 360 - a) < 12
        half = 360 / n * .47
        lift = .030 if front else 0.0
        rows = [(.590, .495, .176), (.660, .562, .184), (.735, .636, .158), (.780, .676, .092 + lift), (.788, .682, .030 + lift * 1.6), (.752, .648, .000 + lift * 1.8)]
        tone = ("C98C42", "D99F50", "B97C38")[i * 7 % 3]
        p.add(isle.around(rows, a - half, a + half, N, 3, .030), lambda co, c=tone: isle.mix("8A5426", c, smoothstep(.0, .10, co[1])))
        # A dark heart stands out of each plate, some of them grown over.
        heart = [(rx + .012, rz + .012, y + .004) for rx, rz, y in ((.625, .528, .180), (.700, .602, .172), (.762, .660, .120 + lift), (.780, .676, .062 + lift))]
        p.add(isle.around(heart, a - half * .60, a + half * .60, N, 2, .016), "6E9A3A" if i % 7 in (1, 2) else "6E4222")
    for i in range(n):
        a = 360 / n * i
        if min(a, 360 - a) > 14:
            # A pale growth line down every seam.
            p.add(isle.around([(.600, .505, .170), (.655, .557, .176), (.728, .630, .150), (.770, .667, .090), (.776, .672, .030)], a - 1.0, a + 1.0, N, 1, .016), "F0D88E")
    # Team light: a line of glowing water all round, under the plates.
    p.add(vm.band(-.034, .000, .748, .646, N, .020, 44), "team")
    # Light from the seams of its belly where the flame trench was, blowholes under it.
    for q in (-1, 1):
        for j in range(3):
            pts = [isle.oval(.655 - .018 * j, .570 - .014 * j, q * lerp(17, 41, t / 4), N) + Vector((0, -.046 - .026 * j, .010)) for t in range(5)]
            p.add(vm.tube(pts, .0085, 5), TRENCH)
    for x in (-.45, .45):
        for z in (-.35, .35):
            p.add(*sea.barnacle(.105, .72, 10), tr(x, -.110, z) @ rot(x=180))
            p.add(vm.cylinder(.052, .052, .006, 10), VENT, tr(x, -.166, z))
    # The countdown: four pearls in open shells along the front.
    for i, a in enumerate((-40, -21, 21, 40)):
        w = isle.oval_way(.78, .68, a, N)
        at = isle.facing(isle.oval(.792, .686, a, N) + Vector((0, .038, 0)), w)
        bm, paint = sea.scallop(.105, 6, 74, .30, ("E08A5E", "FFE9D2"), 4, .010)
        p.add(bm, paint, at @ tr(0, -.040, -.004) @ rot(x=-10), flat=False)
        p.add(vm.ellipsoid(.030, .030, .024, 10, 6), "var:_lamps[%d]" % i, at @ tr(0, .012, .030))
    # Barnacles and a starfish that came along for the ride.
    for a, y, r in ((98, .040, .034), (104, .075, .024), (91, .088, .020), (152, .045, .030), (158, .082, .021), (247, .042, .032), (241, .080, .022), (204, .05, .026)):
        w = isle.oval_way(.78, .68, a, N)
        p.add(*sea.barnacle(r, .9, 7), isle.facing(isle.oval(.778 - .25 * max(y - .05, 0), .674, a, N) + Vector((0, y, 0)), w) @ rot(x=78))
    for a, y, c in ((66, .062, ("FFC98A", "E8743C")), (-104, .058, ("F6D3E8", "C46AA8"))):
        bm, paint = sea.starfish(.062, c)
        p.add(bm, paint, isle.facing(isle.oval(.790, .684, a, N) + Vector((0, y, 0)), isle.oval_way(.78, .68, a, N)) @ rot(x=-12, z=20))


def beach(s):
    p = s.on("_deck")
    sand = lambda co: isle.mix(isle.mix("F0D49A", "FFF1CC", isle.cloud(co, 16, 1.0)), "DDBB80", .8 * smoothstep(.485, .43, math.hypot(co[0], co[2] - .05)))
    p.add(vm.lathe([(.001, .152), (.36, .160)], 3), "E3C68C")  # keeps the middle closed under the ring
    bm = vm.loft([(.120, .600, .505, N), (.166, .600, .505, N), (.174, .570, .480, N), (.173, .50, .43, 2.6), (.170, .30, .28, 2.0), (.170, .10, .10, 2.0)], 36, None, 0.0)
    p.add(bm, sand)
    # The launch ring lies in wet sand, with a hem of shells and pebbles.
    c = tr(0, 0, .05)
    p.add(vm.moved(vm.torus(.372, .020, 40, 6), scl(1, .75, 1)), RING, c @ tr(0, .180, 0))
    p.add(vm.moved(vm.torus(.120, .010, 24, 5), scl(1, .7, 1)), RING, c @ tr(0, .178, 0))
    for i in range(4):
        p.add(k.bar(.026, .008, .150), RING, c @ rot(y=90 * i) @ tr(0, .176, .245))
        bm, paint = sea.scallop(.088, 6, 70, .16, ("F0A890", "FFF3E4"), 4, .006, .03)
        isle.plain(p, bm, paint, c @ rot(y=45 + 90 * i) @ tr(0, .176, .285) @ rot(x=-90), ao=False)
    rng = random.Random(4)
    for i in range(26):
        a = 360 / 26 * i
        q = c @ rot(y=a) @ tr(0, .174, .432 + rng.uniform(-.012, .012))
        isle.plain(p, vm.ellipsoid(rng.uniform(.018, .030), .010, rng.uniform(.015, .024), 7, 4), rng.choice(("FFF3DC", "D9C6A6", "B9B2A2", "F3C9B0")), q)
    # Grass, moss cushions and flowers where the sand meets the plates.
    for i in range(17):
        a = (i * 360 / 17 + rng.uniform(-6, 6)) % 360
        if min(a, 360 - a) < 22 or 25 < a < 72:
            continue
        o = isle.oval(.585, .492, a, N) + Vector((0, .168, 0))
        r = rng.uniform(.045, .075)
        isle.plain(p, wild.moss(r * 1.25, r * .55, r, i, 7), wild.moss_paint("3E6A24", "93C24E"), tr(*o) @ rot(y=a))
        for j in range(4):
            isle.plain(p, wild.leaf(rng.uniform(.10, .16), .020, .5, .3, 3), wild.leaf_paint("3E6A24", "B4D968", .14), tr(*o) @ rot(y=rng.uniform(0, 360)) @ rot(x=-rng.uniform(48, 74)))
        if i % 3 == 0:
            isle.plain(p, vm.ellipsoid(.018, .014, .018, 7, 4), rng.choice(("FFD75A", "FF9ABF", "FFFFFF")), tr(*o) @ tr(.02, r * .62, .01))
    # Two big coconuts, one of them freshly green, in a nest of leaves.
    husk = lambda co: isle.mix("4A2C18", "9A6A3A", isle.cloud((co[0], co[1] * .25, co[2]), 30, 3.0))
    for x, z, r, y, turn in ((.555, -.440, .150, .305, (-12, 25, 10)), (.310, -.485, .108, .262, (14, -30, -8))):
        m = tr(x, y, z) @ rot(*turn)
        p.add(vm.ellipsoid(r, r * 1.10, r, 16, 10), husk, m)
        for i in range(3):
            a = 2.1 * i
            isle.plain(p, vm.ellipsoid(r * .15, r * .13, r * .07, 7, 4), "2A170C", m @ tr(math.sin(a) * r * .28, r * .52 + math.cos(a) * r * .22, r * .80) @ rot(x=-32))
        for i in range(6):
            isle.plain(p, wild.leaf(r * 1.5, r * .55, .35, .3, 4), wild.leaf_paint("3E6A24", "9CCB52", r * 1.5), tr(x, .176, z) @ rot(y=60 * i + 20) @ rot(x=-24))


def flippers(s):
    b = s.b
    for i, (x, z) in enumerate(SPOTS):
        sx = 1 if x > 0 else -1
        leg, rod = "_legs[%d]" % i, "_rods[%d]" % i
        lb, rb = b.bone(leg), b.bone(rod)

        def rule(co, lb=lb, rb=rb):
            t = smoothstep(-.10, -.42, co[1])
            return {lb: 1 - t, rb: t}
        front = i < 2
        fz = -1 if front else 1
        p = s.on(leg, rule)
        rings = [(.030, .085, .110, 2, -.150 * sx, .04 * fz), (-.060, .120, .165, 2.2, -.070 * sx, .02 * fz), (-.170, .118, .185, 2.2, -.005 * sx, 0), (-.300, .096, .178, 2.2, .022 * sx, 0), (-.430, .074, .150, 2.2, .018 * sx, 0), (-.560, .060, .112, 2.2, 0, 0)]
        p.add(vm.loft(rings, 16, .4, .5), hide)
        # Big pale scales down the leading edge, and a ring of team light like an old tag.
        for j, (y, z, w) in enumerate(((-.150, .176, .058), (-.245, .176, .052), (-.420, .150, .040))):
            p.add(vm.ellipsoid(.046, w * .78, .010, 8, 6), "CFE8AE", tr(.010 * sx, y, -z * fz) @ rot(x=6 * -fz))
        p.add(vm.band(-.352, -.314, .100, .180, 2.2, .018, 22, .022 * sx), "team")
        # The paddle, on its own hinge at the wrist.
        q = s.on("_paddles[%d]" % i)
        if front:
            path, wide, thick = [(-.05 * sx, .020, .040), (.040 * sx, .004, .075), (.130 * sx, -.022, .015), (.175 * sx, -.040, -.130), (.180 * sx, -.053, -.270), (.140 * sx, -.062, -.390)], [.085, .130, .150, .128, .082, .014], [.060, .046, .036, .024, .015, .006]
        else:
            path, wide, thick = [(-.03 * sx, .020, .060), (.030 * sx, .002, -.010), (.090 * sx, -.024, -.090), (.140 * sx, -.046, -.170), (.165 * sx, -.060, -.250)], [.090, .135, .140, .095, .016], [.062, .046, .032, .018, .006]
        line = isle.smooth(path, 3)
        t = [j / (len(line) - 1) * (len(path) - 1) for j in range(len(line))]
        at = lambda v, u: lerp(v[int(u)], v[min(int(u) + 1, len(v) - 1)], u - int(u))
        q.add(isle.paddle(line, [at(wide, u) for u in t], [at(thick, u) for u in t], 12), hide)
        # Three big scales along its leading edge.
        for j in range(4):
            c = line[2 + j * 2]
            d = (line[3 + j * 2] - line[1 + j * 2]).normalized()
            q.add(vm.ellipsoid(.062 - .008 * j, .014, .040 - .004 * j, 8, 5), "CFE8AE", tr(c.x, c.y + at(thick, t[2 + j * 2]) * .80, c.z) @ rot(y=math.degrees(math.atan2(d.x, d.z)) + 90))


class Grown:
    """A pen that draws everything `size` times as large, round its node."""

    def __init__(self, pen, size):
        self.b, self.at, self.w, self.pen = pen.b, pen.at, pen.w, pen
        self.place = scl(size, size, size)
        pen.place = self.place

    def add(self, *a, **kw):
        self.pen.add(*a, **kw)


def head(s):
    n = s.on("_neck")
    pts = isle.smooth([(0, -.020, -.120), (0, .000, .000), (0, .070, .100), (0, .175, .190)], 3)
    n.add(vm.tube(pts, .1, 14, [lerp(.165, .128, j / (len(pts) - 1)) for j in range(len(pts))]), lambda co: isle.mix(hide(co), CREAM, .8 * smoothstep(.02, -.06, co[1] - .55 * max(co[2], 0))))
    for j, z in enumerate((.020, .075)):
        n.add(vm.torus(.134 - .012 * j, .010, 16, 5), SKIN_DK, tr(0, .010 + .036 * j, z) @ rot(x=68 - 14 * j))
    f = Grown(s.on("_face"), 1.28)

    def field(p):
        import numpy as np
        q = k.mirror(p)
        d = k.ell(q, (0, .030, .090), (.128, .112, .150))
        d = k.su(d, k.ell(q, (0, .012, .215), (.076, .070, .085)), .06)
        d = k.su(d, k.ell(q, (.062, .085, .160), (.052, .030, .062)), .03)   # brow
        d = k.su(d, k.ell(q, (.074, -.020, .110), (.060, .055, .080)), .03)  # cheek
        d = k.su(d, k.ell(q, (0, -.052, .150), (.082, .036, .115)), .02)     # lower jaw
        d = k.ss(d, k.ell(q, (.100, .060, .182), (.034, .030, .034)), .012)  # eye socket
        return d
    yaws, pitches = k.dense_front(22, 10), [-80, -62, -48, -38, -30, -23, -16, -9, -2, 5, 12, 20, 29, 40, 54, 70, 84]
    scales = lambda co: smoothstep(.60, .74, isle.cloud(co, 30, 9.0))

    def paint(co):
        c = isle.mix(hide(co), "D6EDB0", .6 * scales(co) * smoothstep(.02, .06, co[1]))
        c = isle.mix(c, CREAM, .85 * smoothstep(-.005, -.045, co[1] - .10 * abs(co[0])))
        return isle.mix(c, "D9BE7C", .85 * smoothstep(.225, .275, co[2]))  # the beak
    bm = k.sculpt(field, (0, .02, .10), yaws, pitches, .45)
    f.add(bm, paint)
    # A slow smile, nostrils and lines round the eyes.
    smile = [k.on_field(field, (0, .02, .10), y, -17 + 11 * (abs(y) / 78) ** 2 * (1 if abs(y) > 40 else .4), .001, .45)[0] for y in range(-78, 79, 13)]
    isle.plain(f, vm.tube([Vector(q) for q in smile], .0075, 5), "2B3A2C")
    for q in (-1, 1):
        at, w = k.on_field(field, (0, .02, .10), 9 * q, 12, .0, .45)
        isle.plain(f, vm.ellipsoid(.008, .006, .006, 6, 4), "3A3220", tr(*at))
        eye = (.098 * q, .062, .175)
        f.add(vm.ellipsoid(.031, .031, .031, 12, 8), "2A1A10", tr(*eye))
        look = rot(y=48 * q, x=-6)
        isle.plain(f, vm.moved(vm.lathe([(.022, 0), (.016, .009), (0, .013)], 12), rot(x=90)), "E9B24A", tr(*eye) @ look @ tr(0, 0, .0245), bright=True)
        isle.plain(f, vm.moved(vm.lathe([(.013, 0), (0, .006)], 10), rot(x=90)), "1A100A", tr(*eye) @ look @ tr(0, 0, .0350))
        isle.plain(f, vm.ellipsoid(.0055, .0055, .003, 6, 4), "FFFFFF", tr(*eye) @ look @ tr(.006, .010, .0385), bright=True)
        lid = Grown(s.on("_lid_l" if q > 0 else "_lid_r"), 1.28)
        cup = vm.sphere_patch(.036, -100, 100, 8, 88, 12, 4)
        lid.add(vm.merge(*k.shell([[Vector((math.sin(math.radians(u)) * math.cos(math.radians(v)), math.sin(math.radians(v)), math.cos(math.radians(u)) * math.cos(math.radians(v)))) * .0365 for v in (4, 28, 52, 76)] for u in range(-115, 116, 23)], .006)), "B4DC96", rot(y=48 * q) @ rot(x=-34))
        # Bushy brows and whiskers of pale seaweed: it is very old.
        for j in range(5):
            isle.plain(f, wild.leaf(.082 - .006 * abs(j - 2), .024, .75, .3, 4), wild.leaf_paint("9FB48C", "F1F3DC", .08), tr((.052 + .017 * j) * q, .106 - .003 * j, .196 - .016 * j) @ rot(y=(20 + 22 * j) * q) @ rot(x=-26))
    for j in range(7):
        x = (j - 3) * .021
        isle.plain(f, wild.leaf(.120 - .014 * abs(j - 3), .026, .5, .25, 4), wild.leaf_paint("8FA67C", "EEF1D8", .12), tr(x, -.078 + .002 * abs(j - 3), .178) @ rot(y=9 * (j - 3)) @ rot(x=66))


def palm(s):
    p = s.on("_deck")
    base, top = Vector((-.600, .150, -.500)), Vector((-.565, 1.200, -.505))
    line = isle.smooth([base, (-.632, .46, -.470), (-.622, .82, -.485), top], 5)
    m = len(line) - 1
    ringed = lambda co: isle.mix("8A6A44", "E2C48E", .5 + .5 * math.sin(co[1] * 95))
    p.add(vm.tube(line, .06, 10, [lerp(.072, .040, j / m) * (1.10 if j % 2 else .94) for j in range(m + 1)]), ringed)
    for i in range(5):
        a = math.radians(72 * i)
        p.add(isle.paddle([base + Vector((math.sin(a) * r, .035 - r * .20, math.cos(a) * r)) for r in (.02, .07, .125)], [.030, .024, .006], [.030, .020, .008], 6), "7E6448")
    # The crown: fronds cut into fingers, and a few small green nuts.
    c = s.on("_palm")
    for i in range(9):
        ln = .40 if i % 2 else .345
        m2 = rot(y=40 * i + 12) @ rot(x=-(26 if i % 2 else 6))
        c.add(wild.leaf(ln, .150, .95, .35, 9, .75, .007, .30), wild.leaf_paint("2F6A2C", "A9D85A", ln, "D9E89A"), m2)
    for i in range(3):
        c.add(vm.ellipsoid(.038, .044, .038, 9, 6), "8FAE3E", rot(y=120 * i + 50) @ tr(0, -.045, .048))
    # The lookout: driftwood boards round the trunk, with a rail and a ladder.
    wood = isle.grain(WOOD_DK, WOOD, 30, 2)
    o = tr(-.605, .700, -.470)
    for i in range(6):
        x = -.112 + .045 * i
        p.add(k.block(.040, .020, .250 - .02 * (i % 2), .004), wood, o @ tr(x, .004 * (i % 2), .004 * i) @ rot(y=2 - (i * 5) % 7), flat=True)
    for x, z in ((-.095, .095), (.095, .095), (-.095, -.095), (.095, -.095)):
        p.add(vm.tube([o @ Vector((x * .35, -.20, z * .35)), o @ Vector((x, -.008, z))], .013, 6), WOOD_DK)
        if (x, z) != (.095, .095):
            p.add(vm.tube([o @ Vector((x, 0, z)), o @ Vector((x * 1.06, .135, z * 1.06))], .011, 6), WOOD)
    rail = [o @ Vector(q) for q in ((.100, .115, -.100), (0, .095, -.106), (-.100, .118, -.100), (-.106, .098, 0), (-.100, .118, .100))]
    p.add(harbor.rope(rail, .008), "E9DCB8")
    # Its lamp, lit in the team's color on all sides.
    for n, (dx, dz) in enumerate(((0, .134), (.122, 0), (0, -.124), (-.128, 0))):
        p.add(k.bar(.200 if dx == 0 else .012, .022, .012 if dx == 0 else .200), "team", o @ tr(dx, -.002, dz))
    for x in (-.030, .030):
        p.add(vm.tube([Vector((-.600 + x, .165, -.352)), Vector((-.600 + x, .720, -.352))], .008, 5), WOOD)
    for i in range(7):
        p.add(vm.tube([Vector((-.640, .22 + .072 * i, -.352)), Vector((-.560, .222 + .072 * i, -.350))], .007, 5), WOOD_DK)
    p.add(k.bar(.074, .058, .014), RING, tr(-.605, .610, -.358))
    # The flag on its crooked pole, and a red-roofed lantern as the beacon.
    p.add(vm.tube(isle.smooth([(-.700, .700, -.365), (-.708, .95, -.360), (-.680, 1.235, -.360)], 3), .009, 5), WOOD)
    fl = s.on("_flag")
    fl.add(vm.moved(k.shard([(0, .055, 0), (0, -.055, 0), (.16, 0, .010), (0, 0, .008), (0, 0, -.008)], .001), rot(y=180)), "FFF1D0", flat=True)
    fl.add(vm.moved(k.shard([(.010, .026, .010), (.010, -.026, .010), (.090, 0, .014), (.010, .026, -.010), (.010, -.026, -.010), (.090, 0, -.006)], 0), rot(y=180)), "team", flat=True)
    p.add(vm.ellipsoid(.024, .030, .024, 9, 6), BEACON, tr(-.680, 1.262, -.360))


def boom(s):
    a = s.on("_tower_arm")
    a.add(harbor.rope([(math.cos(t * 1.3) * .032, -.045 + .011 * t, math.sin(t * 1.3) * .032) for t in range(9)], .010, 2), "E9DCB8")
    line = isle.smooth([(0, 0, -.070), (.012, .010, .140), (-.010, .024, .380), (0, 0, .620)], 4)
    a.add(vm.tube(line, .03, 8, [lerp(.034, .020, j / (len(line) - 1)) * (1.08 if j % 3 == 0 else .95) for j in range(len(line))]), isle.grain(WOOD_DK, WOOD, 30, 2))
    a.add(vm.tube([Vector((-.004, .022, .33)), Vector((-.055, .062, .40))], .010, 5, [.011, .004]), WOOD)
    for z in (.10, .30, .575):
        a.add(vm.moved(vm.torus(.028, .008, 10, 4), rot(x=90)), "E9DCB8", tr(0, .012, z))
        a.add(vm.moved(vm.torus(.028, .008, 10, 4), rot(x=90)), "D6C496", tr(0, .012, z + .014))
    a.add(vm.tube([Vector((0, .016, .10)), Vector((0, -.052, .30)), Vector((0, .0, .575))], .006, 4), "E9DCB8")
    # The raft that hangs from it: a coil of woven rope with a lit hem.
    d = s.on("_pad")
    d.add(vm.tube([(0, .030, 0), (0, -.205, 0)], .007, 5), "E9DCB8")
    for q in range(3):
        d.add(vm.tube([(0, -.200, 0), rot(y=120 * q) @ Vector((.104, -.292, 0))], .006, 4), "E9DCB8")
    d.add(vm.ellipsoid(.018, .018, .018, 7, 5), WOOD, tr(0, -.200, 0))
    for r, c in ((.022, "D9BE7C"), (.050, "B9945A"), (.078, "D9BE7C"), (.106, "B9945A")):
        d.add(vm.torus(r, .015, 18, 5), c, tr(0, -.312, 0))
    d.add(vm.torus(.121, .013, 20, 5), "E9DCB8", tr(0, -.300, 0))
    d.add(vm.torus(.088, .009, 20, 5), RING, tr(0, -.294, 0))
    d.add(vm.cylinder(.050, .050, .006, 12), "team", tr(0, -.300, 0))
    # The hammock, from the palm to a post in the sand.
    p = s.on("_deck")
    p.add(vm.tube([(.130, .150, -.530), (.146, .34, -.535), (.128, .505, -.545)], .016, 6, [.020, .017, .013]), WOOD)
    h = s.on("_hammock", like="_deck")
    x0, x1, y, z = -.520, .128, .480, -.545
    grid = []
    for i in range(11):
        t = i / 10
        x = lerp(-.40, .02, t)
        sag = .125 * math.sin(math.pi * t) + .015
        w = lerp(.030, .085, math.sin(math.pi * t) ** .6)
        grid.append([Vector((x, y - .015 - sag + abs(u) ** 2 * .040, z + u * w)) for u in (-1, -.5, 0, .5, 1)])
    stripes = lambda co: isle.mix("F6EBD0", "E8A03C", 1.0 if math.sin(co[0] * 62) > .1 else 0.0)
    h.add(vm.merge(*k.shell(grid, .008)), stripes)
    for q, x in ((-1, x0), (1, x1)):
        end = grid[0 if q < 0 else -1]
        for v in (end[0], end[2], end[4]):
            h.add(vm.tube([Vector((x, y + (.03 if q < 0 else 0), z)), v], .005, 4), "E9DCB8")
    h.add(vm.ellipsoid(.052, .020, .036, 8, 5), "FFFFFF", tr(-.330, .415, -.545) @ rot(z=-22))


def hut(s):
    h = s.on("head")
    reed = lambda co: isle.mix("9A7440", "E0BE7E", .5 + .5 * math.sin((co[0] + co[2]) * 190))
    h.add(k.block(.330, .030, .300, .006), isle.grain(WOOD_DK, WOOD, 30, 0), tr(0, .010, 0), flat=True)
    h.add(k.block(.270, .200, .240, .010), reed, tr(0, .120, 0), flat=True)
    for x in (-.138, .138):
        for z in (-.122, .122):
            h.add(vm.cylinder(.016, .014, .215, 7), WOOD, tr(x, .010, z))
    # Lit windows: a wide one in front with a shutter propped open, one at each side.
    for at, w in ((tr(0, .140, .122), .170), (tr(.137, .140, 0) @ rot(y=90), .130), (tr(-.137, .140, 0) @ rot(y=-90), .130)):
        h.add(k.bar(w + .026, .106, .010), WOOD_DK, at, flat=True)
        h.add(k.bar(w, .082, .014), "core", at @ tr(0, 0, .002))
        h.add(k.bar(.010, .084, .018), WOOD, at @ tr(0, 0, .002), flat=True)
        h.add(k.block(w + .020, .008, .080, .002), "C4A060", at @ tr(0, .072, .038) @ rot(x=24), flat=True)
    h.add(k.bar(.070, .150, .012), WOOD_DK, tr(-.050, .098, -.124), flat=True)
    h.add(k.block(.150, .030, .014, .004), "team", tr(.050, .190, -.124), flat=True)
    # A straw roof in three shaggy tiers with a tuft on top.
    straw = lambda co: isle.mix("A87A34", "F0D58A", .45 + .55 * math.sin(math.atan2(co[0], co[2]) * 34) * .6 + 1.4 * (co[1] - .30))
    for y, r0, r1, hh in ((.205, .235, .120, .110), (.268, .170, .070, .095), (.322, .110, .016, .100)):
        rows = [[Vector((math.sin(a) * r * (1.05 if i % 2 else .94), yy - (.016 if i % 2 and r == r0 else 0), math.cos(a) * r * (1.05 if i % 2 else .94) * .92)) for r, yy in ((r1, y + hh), ((r0 + r1) / 2, y + hh * .56), (r0, y))] for i, a in enumerate([2 * math.pi * j / 26 for j in range(27)])]
        h.add(vm.merge(*k.shell(rows, .016)), straw)
    h.add(vm.ellipsoid(.024, .030, .024, 7, 5), "E8C46A", tr(0, .425, 0))
    # A surfboard leans on the wall.
    h.add(vm.moved(vm.ellipsoid(.034, .118, .009, 10, 8), rot(x=-9, z=6)), lambda co: isle.mix("FFF6E2", "F2A33C", 1.0 if abs(co[0]) < .010 else 0.0), tr(-.112, .118, .158))


def build(b):
    s = Skin(b, __file__)
    s.body(drop=["deck", "cab", "tower", "leg"])
    shell(s)
    beach(s)
    flippers(s)
    head(s)
    palm(s)
    boom(s)
    hut(s)
    desert.slim(b, 24600)
