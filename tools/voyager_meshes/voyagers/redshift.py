"""Redshift, Assassin (Drifters): a courier who once outran light, and whose
image still arrives a moment after she does.

Made by Opus 5.6 (Dec 2026): a lean racer in a charcoal carbon suit under
smooth racing shells. Every shell is painted like her name, pale where it
meets the light, ember along the side and deep red where it trails away, and
what trails comes in threes, each copy smaller and further back: the shoulder
fins, the calf fins, the marks behind her visor, the edges of the light blade.
A sealed racing helmet drawn out into a tail, with one bright line across a
black visor; the stolen drive on her back; two clocks on her left wrist that
no longer agree; a dispatch case and her race tags at the small of her back;
a long wound scarf; and two afterimages caught in mid-stride.
"""

import math

import bmesh
import bpy
import numpy as np
import vm
from vm import Vector, lerp, rot, smoothstep, tr
from voyagers import o6kit as k

SUIT = "hull+ink"  # her paint, darkened per vertex (see dark())
PAINT = "rgb:FFFFFF+ink"  # everything with its own colors
FLAT = "rgb:FFFFFF"  # patches and linings that lie on something else
CLOTH = "tint+ink"
STRIPE, BLADE, VISOR = "var:_stripe_mat", "var:_blade_mat", "var:_visor_mat"
PALE, EMBER, DEEP, CHAR, STEEL, PLUM = "F3E3DA", "E07A3E", "B0205E", "1D1A20", "6C666F", "625868"

BODY = k.Skin([(.735, .058, .058), (.70, .108, .082), (.66, .160, .102), (.60, .176, .116), (.53, .174, .128), (.46, .164, .126),
               (.38, .144, .110), (.30, .128, .096), (.23, .126, .095), (.16, .142, .102), (.08, .158, .110)], 2.35)
HIP = k.Skin([(.14, .152, .108), (.04, .168, .120), (-.06, .176, .124), (-.16, .176, .124)], 2.4)
THIGH = k.Skin([(.05, .080, .088), (-.08, .086, .094), (-.20, .079, .087), (-.32, .067, .074), (-.44, .058, .063), (-.50, .056, .060)], 2.2)
SHIN = k.Skin([(-.46, .056, .062), (-.54, .058, .069), (-.64, .056, .070), (-.74, .046, .055), (-.84, .037, .043), (-.90, .036, .043)], 2.2)
FORE = k.Skin([(-.31, .047, .050), (-.36, .051, .054), (-.45, .046, .049), (-.55, .035, .038)], 2.1)
FLOOR = -.98  # the floor in a leg's space


# ------------------------------------------------------------------ paint

def solid(hexa):
    c = tuple(k.srgb(hexa))
    return lambda co: c


def dark(co):
    return (.62, .58, .64)


def shift(front, back, axis=2, dim=1.0, mid=EMBER):
    """Her livery: pale at `front`, a middle paint, then deep red at `back`."""
    a, b, c = (k.srgb(h) * dim for h in (PALE, mid, DEEP))

    def fn(co):
        t = (co[axis] - front) / (back - front)
        return tuple(a + (b - a) * smoothstep(.0, .26, t) + (c - b) * smoothstep(.48, 1.0, t))
    return fn


# ------------------------------------------------------------------ shapes

def panel(skin, a0, a1, y0, y1, lift=.016, thick=.013, skew=0.0, nu=5, nv=4, edge=.007, pinch=0.0, swell=0.0):
    """A racing shell on a body between two angles and heights, its border let
    down into a bevel. `skew` raises it with the angle from the front, `pinch`
    narrows its lower end toward a0, `swell` lifts its middle."""
    us = [0, .06] + [lerp(.06, .94, i / nu) for i in range(1, nu)] + [.94, 1]
    vs = [0, .06] + [lerp(.06, .94, j / nv) for j in range(1, nv)] + [.94, 1]
    g = []
    for i, u in enumerate(us):
        col = []
        for j, v in enumerate(vs):
            a = lerp(a0, a1, u)
            a = lerp(a, a0, pinch * (1 - v) ** 1.4)
            rim = i in (0, len(us) - 1) or j in (0, len(vs) - 1)
            up = swell * math.sin(math.pi * u) * math.sin(math.pi * v)
            col.append(skin.around(a, lerp(y0, y1, v) + skew * abs(a) / 90, lift + up - (edge if rim else 0))[0])
        g.append(col)
    return k.shell(g, thick)[0]


def shield(skin, y0, y1, wide, lift=.018, thick=.014, cols=10):
    """One plate across the front, half `wide(v)` degrees wide at v 0..1."""
    us = [-1, -.92] + [lerp(-.92, .92, i / cols) for i in range(1, cols)] + [.92, 1]
    vs = [0, .05, .2, .4, .6, .8, .95, 1]
    g = [[skin.around(u * wide(v), lerp(y0, y1, v), lift + .006 * (1 - abs(u)) - (.007 if abs(u) == 1 or v in (0, 1) else 0))[0] for v in vs] for u in us]
    return k.shell(g, thick)[0]


def line(skin, pts, w, lift=.012, thick=.008):
    """A strip lying on a body through (angle, y) points."""
    on = [skin.around(a, y, lift) for a, y in pts]
    return vm.ribbon([p for p, _ in on], [n for _, n in on], w, thick)


def fin(root, tip, chord, thick, bend=(0, 0, 0), tipw=.22, n=5):
    """A curved blade from root to tip, its chord tipped up so it reads from the front."""
    r, t, m = Vector(root), Vector(tip), Vector(bend)
    pts, secs = [], []
    for i in range(n):
        u = i / (n - 1)
        pts.append(tuple(r.lerp(t, u) + m * math.sin(math.pi * u)))
        c, d = chord * lerp(1, tipw, u ** .8) * .5, thick * lerp(1, .5, u) * .5
        secs.append([(c, 0), (c * .55, d), (-c * .5, d * .8), (-c, 0), (-c * .5, -d * .8), (c * .55, -d)])
    return k.sweep(pts, (0, .62, .78), secs)


# ------------------------------------------------------------------ body

def body(b, hips, torso, legs):
    waist = vm.split(torso, hips, .15, .14)
    b.add(vm.loft([(-.115, .108, .080, 2.4), (-.05, .160, .110, 2.5), (.04, .165, .114, 2.5), (.12, .148, .104, 2.4)], 20, cap0=.3, cap1=None), SUIT, hips, at="hips", color=dark)
    b.add(BODY.mesh(24, cap0=.2), SUIT, waist, at="torso", color=dark)
    # Flex ribs round the waist.
    for y in (.232, .262, .292):
        rx, rz = BODY.section(y)
        b.add(vm.band(y - .009, y + .009, rx + .009, rz + .009, 2.35, .014, 22), PAINT, waist, at="torso", color=solid("3A343E"))

    # Chest: a keel plate with three chevrons falling away, a long shell
    # sweeping back each side.
    b.add(shield(BODY, .325, .640, lambda v: lerp(6, 25, smoothstep(0, .85, v))), PAINT, torso, at="torso", color=shift(.70, .27, axis=1))
    for i in range(3):
        q, y = 1 - .20 * i, .505 - i * .050
        pts = [BODY.around(a * q, y + abs(a) * .0019 * q, .0275 - .0002 * abs(a)) for a in (-15, -7.5, 0, 7.5, 15)]
        b.add(vm.ribbon([p for p, _ in pts], [n for _, n in pts], .016 * q, .006), FLAT, torso, at="torso", color=solid((PALE, "F2B58E", "DE7F6A")[i]))
    for s in (-1, 1):
        b.add(panel(BODY, 38 * s, 128 * s, .405, .615, .017, .014, .040, 8, 4, pinch=.30, swell=.006), PAINT, torso, at="torso", color=shift(.150, -.105, mid=PLUM))
        # Two lit stripes from the collarbones to the belt, her oldest mark.
        b.add(line(BODY, [(32 * s, .655), (32 * s, .60), (31 * s, .53), (28 * s, .46), (22 * s, .39), (17 * s, .32), (15 * s, .25), (15 * s, .205)], .021, .014),
              STRIPE, waist, at="torso", ao=False)
        # Three slashes on the shell, each fainter.
        for i in range(3):
            a = 62 + 12 * i
            b.add(line(BODY, [(a * s, .455 + .012 * i), ((a + 9) * s, .50 + .010 * i), ((a + 20) * s, .555)], .017 - .003 * i, .027, .006), FLAT, torso, at="torso",
                  color=solid((EMBER, "CC4F48", DEEP)[i]))
        # Rib gills: three short cuts, each shorter.
        for i in range(3):
            y = .375 - i * .030
            b.add(line(BODY, [(48 * s, y), (66 * s, y + .008), ((92 - 12 * i) * s, y + .020)], .013, .010), FLAT, torso, at="torso", color=shift(.11, -.02, dim=1 - .2 * i))
    b.add(k.shard(k.slate([(0, .030), (-.017, .004), (0, -.034), (.017, .004)], .010, 0, (0, 0, .016), .6), 0), VISOR, torso, at="torso",
          local=k.place(*BODY.on(0, .585, .020)), ao=False, flat=True)

    # Belt: team light all the way round between dark rails.
    b.add(vm.band(.146, .186, .160, .121, 2.4, .022, 24), "team", waist, at="torso", ao=False)
    for y0, y1 in ((.128, .148), (.184, .202)):
        b.add(vm.band(y0, y1, .165, .126, 2.4, .028, 24), PAINT, waist, at="torso", color=solid(CHAR))
    b.add(k.plate([(-.030, -.026), (0, -.042), (.030, -.026), (.040, .016), (0, .032), (-.040, .016)], .020, .005), PAINT, waist, at="torso",
          local=tr(0, .165, .128), flat=True, color=solid(STEEL))
    b.add(shield(HIP, -.120, .108, lambda v: lerp(5, 23, smoothstep(0, .8, v)), .010, .012, 6), PAINT, hips, at="hips", color=shift(.14, -.12, axis=1))
    # Hip shells, swept back, in twos: the second is the first a moment later.
    for s, thigh in ((1, legs[0]), (-1, legs[1])):
        def ride(co, t=thigh):
            w = .75 * smoothstep(.03, -.12, co[1])
            return {hips: 1 - w, t: w}
        b.add(panel(HIP, 30 * s, 92 * s, -.135, .105, .014, .012, 0, 5, 4, pinch=-.35), PAINT, ride, at="hips", color=shift(.13, -.06, mid=PLUM))
        b.add(panel(HIP, 98 * s, 128 * s, -.095, .098, .013, .012, 0, 3, 3, pinch=-.45), PAINT, ride, at="hips", color=shift(.18, -.11, dim=.85, mid=PLUM))
    # Shoulder fins: three a side, stepping back and fading.
    for s in (-1, 1):
        for i in range(3):
            q, z = 1 - i * .20, -.035 - i * .055
            b.add(fin((s * .120, .665 - i * .050, z), (s * (.320 - i * .040), .765 - i * .085, z - .150 * q), .120 * q, .028 * q, (0, .022, .020)), PAINT if i == 0 else FLAT, torso,
                  at="torso", color=shift(z + .05, z - .15 * q, dim=1 - .12 * i, mid=(EMBER, "C9503F", DEEP)[i]), flat=True)
        b.add(vm.tube([(s * .172, .744, -.022), (s * .222, .772, -.066), (s * .272, .785, -.120), (s * .306, .782, -.162)], .008, 5, [.007, .008, .008, .004]),
              "team", torso, at="torso", ao=False)


def drive(b, torso):
    """The stolen drive: two slim engines either side of the scarf."""
    b.add(k.block(.170, .200, .050, .012, (1.15, .8)), PAINT, torso, at="torso", local=tr(0, .470, -.128), flat=True, color=solid("2B2730"))
    for s in (-1, 1):
        m = tr(s * .098, .470, -.165) @ rot(z=-7 * s) @ rot(x=-10)
        b.add(vm.lathe([(.012, .180), (.030, .150), (.043, .090), (.047, .010), (.043, -.080), (.036, -.120)], 14, cap1=False), PAINT, torso, at="torso", local=m,
              color=shift(.22, -.12, axis=1, mid=PLUM))
        b.add(vm.lathe([(.034, -.112), (.041, -.126), (.036, -.160), (.030, -.160), (.024, -.120)], 14, cap0=False, cap1=False), PAINT, torso, at="torso", local=m, color=solid(STEEL))
        b.add(vm.lathe([(.029, -.146), (.018, -.168), (.004, -.200)], 10), STRIPE, torso, at="torso", local=m, ao=False)
        b.add(vm.band(.052, .072, .050, .050, 2, .010, 14), "team", torso, at="torso", local=m, ao=False)
        for y in (-.018, -.044, -.070):
            b.add(vm.band(y - .006, y + .006, .0485, .0485, 2, .008, 14), PAINT, torso, at="torso", local=m, color=solid(CHAR))
        b.add(vm.tube([(s * .070, .390, -.150), (s * .110, .330, -.140), (s * .128, .260, -.090), (s * .134, .215, -.050)], .011, 6), PAINT, torso, at="torso", color=solid(CHAR))


def courier(b, hips):
    """The dispatch case (tilted, sealed) and her race tags."""
    c = b.bone("_case")
    m = rot(z=9) @ tr(0, -.075, -.030)
    b.add(k.block(.190, .128, .050, .012), PAINT, c, at="_case", local=m, flat=True, color=solid("3B3038"))
    b.add(k.plate([(-.099, .068), (-.099, .012), (0, -.030), (.099, .012), (.099, .068)], .062, .006), PAINT, c, at="_case", local=m, flat=True, color=shift(.06, -.05, axis=1))
    b.add(k.block(.034, .034, .070, .006), PAINT, c, at="_case", local=m @ tr(0, -.022, 0), flat=True, color=solid(STEEL))
    b.add(k.bar(.016, .016, .076), STRIPE, c, at="_case", local=m @ tr(0, -.022, 0), ao=False)
    for x in (-.060, .060):
        b.add(k.block(.022, .150, .058, .004), PAINT, c, at="_case", local=m @ tr(x, .004, 0), flat=True, color=solid(CHAR))
        b.add(vm.tube([(x * .9, .055, .012), (x * .8, .075, .030)], .011, 6), PAINT, hips, at="_case", color=solid(CHAR))
    t = b.bone("_tags")
    b.add(vm.torus(.016, .005, 10, 4), PAINT, t, at="_tags", local=rot(x=90), color=solid(STEEL))
    for i, (z, l, col) in enumerate(((14, .150, PALE), (-4, .185, EMBER), (-20, .135, DEEP))):
        f = tr(0, -.012, -.006 * i) @ rot(z=z) @ rot(x=8 + i * 5)
        b.add(k.plate([(-.012, 0), (-.019, -.030), (-.019, -l), (0, -l + .020), (.019, -l), (.019, -.030), (.012, 0)], .005, 0), PAINT, t, at="_tags", local=f, flat=True, color=solid(col))


# ------------------------------------------------------------------ limbs

def leg(b, name, side):
    thigh, shin = b.leg(name, -.47, -.90)
    knee = vm.split(thigh, shin, -.47, .13)
    out = 90 * side
    b.add(vm.loft([(r[0], r[1], r[2], 2.2) for r in THIGH.rings[:-1]] + [(r[0], r[1], r[2], 2.2, 0, -.006) for r in SHIN.rings[1:]], 14, cap0=.4, cap1=None),
          SUIT, knee, at=name, color=dark)
    # Thigh shell in front, a lit stripe down the outside.
    b.add(panel(THIGH, -50 * side, 56 * side, -.395, -.130, .013, .012, 0, 6, 4, pinch=.25, swell=.004), PAINT, thigh, at=name, color=shift(-.05, -.42, axis=1))
    b.add(line(THIGH, [(out, -.05), (out, -.16), (out, -.28), (out, -.41)], .021, .012), STRIPE, thigh, at=name, ao=False)
    b.add(line(SHIN, [(out, -.535), (out, -.62), (out, -.72), (out, -.82)], .019, .012), STRIPE, shin, at=name, ao=False)
    for y in (-.495, -.447):
        rx, rz = THIGH.section(y)
        b.add(vm.band(y - .009, y + .009, rx + .008, rz + .008, 2.2, .012, 14), PAINT, knee, at=name, color=solid("3A343E"))
    # Knee cap and greave.
    b.add(k.shard([(0, .080, .006), (-.030, .036, .004), (.030, .036, .004), (-.040, -.020, 0), (.040, -.020, 0), (0, -.062, .010), (0, .010, .036), (0, -.026, .038),
                   (-.032, 0, -.026), (.032, 0, -.026)], .005), PAINT, vm.split(thigh, shin, -.47, .05), at=name, local=tr(0, -.470, .060), color=solid(PALE), flat=True)
    b.add(panel(SHIN, -66 * side, 66 * side, -.845, -.525, .014, .012, 0, 6, 5, pinch=.05, swell=.004), PAINT, shin, at=name, color=shift(-.42, -.88, axis=1, mid=PLUM))
    # Calf fins, three, each smaller and lower.
    for i in range(3):
        q = 1 - .22 * i
        y = -.590 - i * .072
        rz = SHIN.section(y)[1]
        b.add(k.plate([(rz - .006, .030 * q), (rz - .004, -.034 * q), (rz + .040 * q, -.004), (rz + .105 * q, .070 * q), (rz + .050 * q, .044 * q)], .015, .004), PAINT, shin, at=name,
              local=tr(0, y, -.004) @ rot(y=90), color=shift(.03, .16, axis=0, dim=1 - .17 * i), flat=True)
    # Sprint shoe: a pointed shell over a spiked plate, open at the heel.
    path = [(0, -.865, -.004), (0, -.905, .016), (0, -.934, .058), (0, -.946, .108), (0, -.955, .152), (0, -.963, .184)]
    size = [(.086, .092), (.090, .094), (.090, .076), (.086, .058), (.068, .040), (.024, .020)]
    b.add(k.sweep(path, (1, 0, 0), [k.chamfered(w, h, min(w, h) * .32) for w, h in size]), SUIT, shin, at=name, flat=True, color=dark)
    top = [(0, -.902, .066), (0, -.918, .108), (0, -.934, .150), (0, -.955, .188)]
    b.add(k.sweep(top, (1, 0, 0), [k.chamfered(w, h, .007) for w, h in ((.066, .020), (.080, .022), (.066, .022), (.018, .016))]), PAINT, shin, at=name, flat=True, color=shift(.19, .03))
    sole = [(-.030, -.040), (.030, -.040), (.040, .010), (.047, .080), (.046, .125), (.028, .175), (0, .194), (-.028, .175), (-.046, .125), (-.047, .080), (-.040, .010)]
    b.add(k.plate(sole, .020, .005), PAINT, shin, at=name, local=tr(0, FLOOR + .010, 0) @ rot(x=90) @ vm.scl(1, 1, -1), color=solid(PALE), flat=True)
    b.add(vm.band(-.875, -.850, .050, .055, 2.2, .012, 14), PAINT, shin, at=name, color=solid(CHAR))
    # Heel: a swept spur with a lit edge.
    b.add(k.plate([(.030, -.955), (.030, -.880), (.070, -.860), (.135, -.835), (.090, -.905), (.066, -.955)], .034, .007), PAINT, shin, at=name, local=rot(y=90), flat=True,
          color=shift(.02, .13, axis=0))
    b.add(vm.tube([(0, -.948, -.074), (0, -.905, -.095), (0, -.850, -.128)], .0065, 5, [.006, .0065, .003]), STRIPE, shin, at=name, ao=False)


def arm(b, name, side):
    upper, fore = b.arm(name, -.29)
    elbow = vm.split(upper, fore, -.29, .12)
    b.add(vm.loft([(.050, .042, .044, 2.1), (.026, .061, .064, 2.1), (-.03, .062, .067, 2.1), (-.10, .054, .059, 2.1), (-.20, .047, .050, 2.1), (-.29, .044, .047, 2.1),
                   (-.36, .049, .051, 2.1), (-.45, .044, .046, 2.1), (-.55, .033, .036, 2.1), (-.590, .032, .036, 2.1)], 12, cap0=.5, cap1=None), SUIT, elbow, at=name, color=dark)
    for y in (-.264, -.290, -.316):
        b.add(vm.torus(.048, .0075, 12, 4), PAINT, elbow, at=name, local=tr(0, y, 0), color=solid("3A343E"))
    # Shoulder cap: one long drop, its point trailing.
    g = []
    for i in range(9):
        u = lerp(-1, 1, i / 8)
        col = []
        for j in range(6):
            v = j / 5
            q = math.radians(lerp(86, -20 - 24 * (1 - abs(u)), v))
            a = math.radians(u * 86 + (0 if j == 0 else 0))
            r = 1.0 - (.06 if i in (0, 8) or j in (0, 5) else 0)
            col.append((side * (.006 + math.cos(a) * math.cos(q) * .082 * r), .004 + math.sin(q) * .080 * r - .02 * v, math.sin(a) * math.cos(q) * .092 * r - .012 * v))
        g.append(col)
    b.add(k.shell(g, .012)[0], PAINT, upper, at=name, color=shift(.095, -.10, mid=PLUM))
    # Upper arm sleeve plate.
    us = k.Skin([(-.08, .056, .061), (-.14, .051, .055), (-.20, .047, .050), (-.26, .045, .048)], 2.1)
    b.add(panel(us, 40 * side, 140 * side, -.245, -.135, .011, .011, 0, 4, 2), PAINT, upper, at=name, color=shift(.09, -.06))
    # Forearm shell with a swept fin at the elbow.
    b.add(panel(FORE, 12 * side, 172 * side, -.545, -.335, .013, .012, 0, 7, 4, swell=.003), PAINT, fore, at=name, color=shift(.085, -.06, mid=PLUM))
    b.add(k.plate([(.030, -.350), (.030, -.450), (.066, -.400), (.112, -.300), (.060, -.330)], .015, .004), PAINT, fore, at=name, local=tr(.030 * side, 0, 0) @ rot(y=90),
          color=shift(.02, .11, axis=0), flat=True)
    b.add(vm.band(-.572, -.548, .045, .049, 2.1, .012, 12), "team", fore, at=name, ao=False)
    b.add(k.fist(-side, .018), SUIT, fore, at=name, local=tr(0, -.648, 0) @ vm.scl(.86, .92, .88), color=lambda co: (.42, .39, .44))
    b.add(k.block(.018, .046, .072, .006), PAINT, fore, at=name, local=tr(.044 * side, -.632, 0), color=solid(EMBER), flat=True)
    if side > 0:
        # Two clocks: ship time, and hers.
        for i, (y, r) in enumerate(((-.405, .027), (-.475, .023))):
            m = tr(.054 * side + .012, y, .016) @ rot(y=16) @ rot(z=-90)
            b.add(vm.cylinder(r, r * .92, .018, 14, .004), PAINT, fore, at=name, local=m, color=solid(STEEL))
            b.add(vm.cylinder(r * .74, r * .74, .003, 12), FLAT, fore, at=name, local=m @ tr(0, .018, 0), color=solid("120E14"))
            for a, l in (((20, .8), (110, .5)), ((-65, .8), (200, .5)))[i]:
                b.add(k.bar(.0045, .002, r * .7 * l), VISOR, fore, at=name, local=m @ tr(0, .0225, 0) @ rot(y=a) @ tr(0, 0, r * .3 * l), ao=False)


def blade(b):
    """The blade of light in her right fist, out along +Z in hand space. Two
    thin copies of its edge trail beside it."""
    fore = b.arm("arm_r", -.29)[1]
    at = dict(at="hand_r")
    y = -.050
    b.add(vm.cylinder(.017, .017, .150, 10, .004), PAINT, fore, local=tr(0, y, -.080) @ rot(x=90), color=solid(CHAR), **at)
    b.add(vm.cylinder(.024, .018, .026, 10, .005), PAINT, fore, local=tr(0, y, -.098) @ rot(x=90), color=solid(EMBER), **at)
    b.add(k.plate([(-.082, .036), (-.044, .058), (0, .050), (.044, .058), (.082, .036), (.092, .084), (.046, .100), (0, .116), (-.046, .100), (-.092, .084)], .042, .008), PAINT, fore,
          local=tr(0, y, 0) @ rot(x=90) @ vm.scl(1, 1, -1), color=shift(.12, .03, axis=1), flat=True, **at)
    zs = [.095, .20, .36, .54, .70, .80, .880]
    ws = [.082, .092, .100, .104, .090, .058, .004]
    b.add(k.sweep([(.010 * smoothstep(.4, .88, z), y, z) for z in zs], (1, 0, 0), [[(w * .5, 0), (w * .16, .013), (-w * .16, .013), (-w * .5, 0), (-w * .16, -.013), (w * .16, -.013)] for w in ws]),
          BLADE, fore, ao=False, flat=True, **at)
    for f in (-1, 1):
        b.add(k.sweep([(.002, y + f * .0125, z) for z in (.11, .30, .50, .66)], (1, 0, 0), [k.chamfered(w, .005, .001) for w in (.024, .026, .020, .003)]), FLAT, fore,
              color=k.fade(DEEP, "C93A7E", .1, .66), **at)
    for i in range(2):
        x = -.078 - .030 * i
        z0, z1 = .125 + .02 * i, .60 - .16 * i
        b.add(k.sweep([(x, y, lerp(z0, z1, t)) for t in (0, .3, .75, 1)], (1, 0, 0), [[(w, 0), (0, .005), (-w, 0), (0, -.005)] for w in (.003, .008 - .002 * i, .006 - .002 * i, .001)]),
              BLADE, fore, ao=False, **at)


# ------------------------------------------------------------------ scarf

def scarf(b, torso):
    """Three winds round the collar, then two long tails over the links."""
    for i, (y, r, h, tilt, roll) in enumerate(((.640, .150, .034, 10, 5), (.678, .138, .032, 5, -7), (.708, .118, .026, 13, 3))):
        pts, secs = [], []
        for j in range(22):
            a = 2 * math.pi * j / 22
            w = 1 + .10 * math.sin(3 * a + i * 2)
            pts.append((math.sin(a) * r, .010 * math.sin(2 * a + i), math.cos(a) * r * .86))
            secs.append([(c * h * w, d * .024) for c, d in ((.9, .1), (.35, .95), (-.35, 1.0), (-.95, .3), (-.8, -.5), (.6, -.6))])
        b.add(k.sweep(pts, (0, 1, 0), secs, close=True), CLOTH, torso, at="torso", local=tr(0, y, -.012) @ rot(x=-tilt, z=roll),
              color=lambda co, h=h: (lerp(.72, 1, smoothstep(-h, h, co[1])),) * 3)
    names = ["_scarf"] + ["_scarf_links[%d]" % i for i in range(5)]
    bones = [b.bone(n) for n in names]
    mats = [b.mat(n) for n in names]
    knots = [mats[0] @ Vector((0, .005, .045))] + [m @ Vector((0, 0, 0)) for m in mats[1:]] + [mats[5] @ Vector((0, 0, -.30))]
    ups = [(m.to_3x3() @ Vector((0, 1, 0))).normalized() for m in mats] + [(mats[5].to_3x3() @ Vector((0, 1, 0))).normalized()]

    def at(t):  # t 0..6 along the chain
        i = min(int(t), 5)
        f = t - i
        return knots[i].lerp(knots[i + 1], f), ups[i].lerp(ups[min(i + 1, 6)], smoothstep(.5, 1.0, f)).normalized()

    def ride(co):
        best = (9, 0, 0)
        for i in range(6):
            a, d = knots[i], knots[i + 1] - knots[i]
            f = min(max((co - a).dot(d) / d.length_squared, 0), 1)
            best = min(best, ((co - a - d * f).length, i, f))
        _, i, f = best
        if f < .35 and i > 0:
            w = .5 + .5 * smoothstep(0, .35, f)
            return {bones[i]: w, bones[i - 1]: 1 - w}
        if f > .65 and i < 5:
            w = .5 + .5 * smoothstep(1, .65, f)
            return {bones[i]: w, bones[i + 1]: 1 - w}
        return {bones[i]: 1.0}
    for s, end in ((1, 6.0), (-1, 5.35)):
        rows = []
        for i in range(6):
            u, col = i / 5, []
            for j in range(17):
                t = end * j / 16
                p, up = at(t)
                v = t / 6
                w = lerp(.050, .088, smoothstep(0, .45, v)) * (1 - .35 * smoothstep(.75, 1, t / end))
                gap = .003 + .030 * smoothstep(.45, 1.0, v)
                x = s * (gap + u * w)
                lift = .011 * math.sin(u * 5.5 + s + t * .5) * smoothstep(0, .2, v) + .010 * s * smoothstep(.3, 1, v) + .012 * (1 - u) * (1 - smoothstep(0, .5, v))
                e = Vector((0, 0, 0))
                if j == 16:  # the end is cut on a slant
                    e = (knots[6] - knots[5]).normalized() * (.075 * u - .03)
                col.append(tuple(p + up * lift + Vector((x, 0, 0)) + e))
            rows.append(col)
        outside, lining = k.shell(rows, .008)

        def cloth(co, end=end):
            t = smoothstep(1.70, .95, co[1])
            edge = 1.0 - .12 * (.5 + .5 * math.sin(co[0] * 150))
            return (edge * lerp(1, .74, t), edge * lerp(1, .42, t), edge * lerp(1, .62, t))
        b.add(outside, CLOTH, ride, color=cloth)
        b.add(lining, FLAT, ride, color=lambda co: tuple(k.srgb("B8306E")))


# ------------------------------------------------------------------ helmet

VIEW = (0, 0, -.02)


def _shell(p):
    q = k.mirror(p)
    d = k.ell(q, (0, .012, -.008), (.114, .128, .146))
    # The tail she is known by, drawn out behind the crown.
    d = k.su(d, k.cap(q, (0, .040, -.085), (0, .088, -.285), .086, .014), .08)
    # Jaw and a pointed chin guard.
    d = k.su(d, k.ell(q, (0, -.074, .052), (.066, .050, .080)), .05)
    d = k.su(d, k.cap(q, (0, -.092, .110), (.030, -.088, .096), .022, .018), .035)
    # A brow edge and a cheek line sweeping back into the tail.
    d = k.su(d, k.cap(q, (0, .060, .124), (.098, .062, .040), .012, .010), .03)
    return k.su(d, k.cap(q, (.062, -.044, .100), (.108, -.010, -.050), .014, .012), .03)


def _opening(u):
    """The visor's lower and upper edge (pitch, degrees) at u -1..1."""
    return -14.0 + 19.0 * abs(u) ** 1.8, 21.0 - 8.0 * abs(u) ** 2


WIDE = 80.0  # how far round the visor goes


def _helmet_paint(p):
    q = k.mirror(p)
    x, y, z = q.T
    t = np.clip((.130 - z) / .40, 0, 1)
    c = np.tile(k.srgb("4A434F"), (len(p), 1))
    # Pale jaw and brow, drying back into charcoal; the tail runs deep red.
    c = k.mix(c, k.srgb(PALE), k.step(.24, .06, t))
    c = k.mix(c, k.srgb(EMBER), k.step(.46, .62, t))
    c = k.mix(c, k.srgb(DEEP), k.step(.66, .95, t))
    return k.mix(c, k.srgb("2A252E"), k.step(-.080, -.098, y) * k.step(.10, .07, z))


def helmet(b):
    h = b.bone("head")
    pit = [-78, -60, -46, -37, -30, -23, -16, -9, -2, 5, 12, 19, 26, 34, 43, 53, 65, 78]
    b.add(k.sculpt(_shell, VIEW, k.dense_front(28, 18), pit, .42), PAINT, h, at="head", color=k.paint(_helmet_paint))

    def on(yaw, pitch, lift):
        return k.on_field(_shell, VIEW, yaw, pitch, lift, .5)
    # The visor: black glass round to the temples, in a dark frame.
    grid, rim = [], []
    for i in range(23):
        u = lerp(-1, 1, i / 22)
        lo, hi = _opening(u)
        grid.append([tuple(on(WIDE * u, lerp(lo, hi, j / 5), .0035)[0]) for j in range(6)])
    b.add(k.shell(grid, .006)[0], FLAT, h, at="head", ao=False, color=k.fade("0C0910", "3C1B36", -.03, .062, 1))
    rim = [g[0] for g in grid] + grid[-1][1:-1] + [g[-1] for g in grid[::-1]] + grid[0][-2:0:-1]
    b.add(vm.tube(rim + rim[:1], .0065, 5), PAINT, h, at="head", color=solid(CHAR))
    # An ember stripe each side of the crest, widening back into the tail.
    for s in (-1, 1):
        pts, secs = [], []
        for i in range(12):
            a = lerp(34, 148, i / 11)
            q = on(0, a, 0)[0]
            x = s * lerp(.040, .030, i / 11)
            yaw = math.degrees(math.atan2(x, q.z - VIEW[2]))
            pch = math.degrees(math.atan2(q.y, math.hypot(x, q.z - VIEW[2])))
            pts.append(tuple(on(yaw, pch, .001)[0]))
            w = lerp(.006, .013, i / 11)
            secs.append([(w, -.004), (w, .003), (-w, .003), (-w, -.004)])
        b.add(k.sweep(pts, (1, 0, 0), secs), FLAT, h, at="head", color=k.fade(DEEP, EMBER, -.20, -.02))
    # The bright line across the glass, thinning toward the temples.
    pts, secs = [], []
    for i in range(15):
        u = lerp(-1, 1, i / 14)
        pts.append(tuple(on(68 * u, 3.5 + 5.5 * abs(u) ** 1.5, .0065)[0]))
        w = .0155 * (1 - .72 * abs(u) ** 1.7)
        secs.append([(w, 0), (w * .4, .005), (-w * .4, .005), (-w, 0), (-w * .4, -.005), (w * .4, -.005)])
    b.add(k.sweep(pts, (0, 1, 0), secs), VISOR, h, at="head", ao=False)
    for s in (-1, 1):
        # It carries on behind the visor as three marks, each smaller.
        for i in range(3):
            a, q = 93 + 17 * i, 1 - .24 * i
            m = k.place(*on(a * s, 10.5 + 1.2 * i, .001))
            b.add(k.plate([(-.016 * q * s, -.013 * q), (.010 * q * s, -.013 * q), (.022 * q * s, .013 * q), (-.004 * q * s, .013 * q)][::s], .010, 0), VISOR, h, at="head", local=m, ao=False)
        # Breather slots in the chin guard.
        for i in range(3):
            y = -31 - i * 5.0
            b.add(vm.tube([on((6 + i) * s, y, .0005)[0], on(15 * s, y + 1.0, .001)[0], on((25 - 3 * i) * s, y + 3.0, .0005)[0]], .0040, 4), FLAT, h, at="head", color=solid(CHAR))
        # Ear disc.
        p, n = on(88 * s, -8, -.004)
        m = k.place(p, n) @ rot(x=90)
        b.add(vm.cylinder(.030, .025, .016, 14, .004), PAINT, h, at="head", local=m, color=solid(STEEL))
        b.add(vm.cylinder(.012, .010, .020, 8), STRIPE, h, at="head", local=m, ao=False)
    # Crest fin: a low keel from the brow to the tail, team light along its top.
    top = [on(0, a, -.006)[0] for a in (46, 62, 78, 94, 110, 126, 140, 150, 157)]
    rise = [.001, .007, .011, .013, .016, .021, .029, .038, .046]
    prof = list(zip(top, rise))
    outline = [(q.z, q.y) for q in top] + [(q.z - .9 * r, q.y + r) for q, r in prof[::-1]]
    b.add(k.plate(outline, .018, .004), PAINT, h, at="head", local=rot(y=-90), color=solid("2A252E"), flat=True)
    b.add(vm.tube([(0, q.y + r + .002, q.z - .9 * r) for q, r in prof[1:]], .0065, 5), "team", h, at="head", ao=False)
    b.add(vm.loft([(-.17, .070, .070, 2), (-.09, .062, .066, 2)], 14, cap0=None, cap1=None), SUIT, h, at="head", color=dark)


# ------------------------------------------------------------------ afterimages

def image(tris):
    """Her outline caught mid-stride, as one skin."""
    limbs = [
        [((0, .98, -.02), .105), ((0, 1.18, .02), .098), ((0, 1.42, .08), .135), ((0, 1.55, .10), .090)],
        [((-.17, 1.50, .09), .060), ((.17, 1.50, .09), .060)],
        [((0, 1.55, .10), .055), ((0, 1.74, .15), .112), ((0, 1.80, -.02), .080), ((0, 1.86, -.17), .016)],
        [((.09, .97, .0), .092), ((.09, .64, .10), .070), ((.09, .36, .0), .052), ((.09, .13, -.04), .040), ((.09, .06, .07), .026)],
        [((-.09, .97, -.02), .092), ((-.09, .60, -.10), .068), ((-.09, .36, -.30), .050), ((-.09, .27, -.42), .036), ((-.09, .16, -.42), .024)],
        [((.18, 1.50, .08), .058), ((.23, 1.27, -.10), .046), ((.21, 1.15, .04), .040), ((.20, 1.14, .08), .042)],
        [((-.18, 1.50, .08), .058), ((-.24, 1.25, .02), .046), ((-.22, 1.30, -.0), .040), ((-.21, 1.36, .12), .042)],
    ]
    parts = [vm.tube([p for p, _ in l], .05, 10, [r for _, r in l]) for l in limbs]
    me = bpy.data.meshes.new("image")
    vm.merge(*parts).to_mesh(me)
    ob = bpy.data.objects.new("image", me)
    bpy.context.scene.collection.objects.link(ob)
    m = ob.modifiers.new("skin", 'REMESH')
    m.mode, m.voxel_size = 'VOXEL', .013
    m = ob.modifiers.new("soft", 'SMOOTH')
    m.factor, m.iterations = .5, 6
    ev = ob.evaluated_get(bpy.context.evaluated_depsgraph_get())
    n = sum(len(p.vertices) - 2 for p in ev.to_mesh().polygons)
    ev.to_mesh_clear()
    m = ob.modifiers.new("less", 'DECIMATE')
    m.ratio = tris / n
    bm = bmesh.new()
    ev = ob.evaluated_get(bpy.context.evaluated_depsgraph_get())
    bm.from_mesh(ev.to_mesh())
    ev.to_mesh_clear()
    bpy.data.objects.remove(ob)
    bpy.data.meshes.remove(me)
    return bm


def build(b: vm.Build):
    hips, torso = b.bone("hips"), b.bone("torso")
    legs = b.leg("leg_l", -.47, -.90)[0], b.leg("leg_r", -.47, -.90)[0]
    body(b, hips, torso, legs)
    drive(b, torso)
    courier(b, hips)
    for name, s in (("leg_l", 1), ("leg_r", -1)):
        leg(b, name, s)
    arm(b, "arm_l", 1)
    arm(b, "arm_r", -1)
    blade(b)
    scarf(b, torso)
    helmet(b)
    for i in range(2):
        name = "_ghosts[%d]" % i
        b.add(image(1500 - 300 * i), "var:_ghost_mats[%d]" % i, b.bone(name), at=name, ao=False)
