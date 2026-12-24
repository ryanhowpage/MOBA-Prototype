"""Astronaut, Warden (The Star Command): the visitor from Home.

Made by Opus 5.6 (Dec 2026): a cream retro-future EVA suit that has seen a
long trip. A round helmet with a deep mirrored gold visor, side lamps and an
antenna; a hard upper torso with a control box and team status lights; ribbed
elbows and knees with gold bearing rings; a life-support pack with side tanks
and burning vents; a spool of real tether line on the right hip; a strap of
glowing nebula samples; and his field log, buckled to the left thigh.
"""

import math

import numpy as np
import vm
from vm import Vector, lerp, rot, smoothstep, tr
from voyagers import o6kit as k

SUIT = "hull+ink"
GRAY = "trim+ink"
GOLD = "accent+ink"
WHITE = "rgb:F3EEE2+ink"
METAL = "rgb:9DA5AE+metal+ink"
RUBBER = "rgb:23262D"
BRASS = "rgb:C99A3F+metal"
ORANGE = "rgb:D8662E"
LEATHER = "rgb:7A4A2C+ink"
ROPE = "rgb:E8842F"

BODY = k.Skin([(.735, .165, .125), (.69, .240, .160), (.60, .272, .182), (.48, .272, .186), (.36, .252, .176), (.24, .226, .164),
               (.12, .218, .160), (.02, .222, .162)], 2.7)


def ribs(y0, y1, count, r0, r1, deep=.012, n=2.2, depth=1.0):
    """Bellows between two heights, as loft rings."""
    out = []
    for i in range(count):
        for t, d in ((.0, 0.0), (.5, deep)):
            u = (i + t) / count
            r = lerp(r0, r1, u) + d
            out.append((lerp(y0, y1, u), r, r * depth, n))
    out.append((y1, r1, r1 * depth, n))
    return out


def leg(b, name, side):
    thigh, shin = b.leg(name, -.47, -.845)
    knee = vm.split(thigh, shin, -.47, .15)
    b.add(vm.loft([(.07, .098, .108, 2.3), (-.04, .118, .124, 2.3), (-.14, .118, .122, 2.3), (-.20, .108, .112, 2.3), (-.225, .112, .116, 2.3),
                   (-.33, .104, .108, 2.3), (-.37, .096, .100, 2.3)], 16, cap0=.5, cap1=None), SUIT, knee, at=name)
    b.add(vm.loft(ribs(-.365, -.575, 4, .092, .088, .014, 2.2, 1.05), 16, cap0=None, cap1=None), GRAY, knee, at=name)
    b.add(vm.loft([(-.565, .096, .100, 2.3), (-.62, .108, .112, 2.3), (-.70, .102, .106, 2.3), (-.74, .098, .102, 2.3)], 16, cap0=None, cap1=None), SUIT, shin, at=name)
    for y, bone in ((-.362, thigh), (-.572, shin)):
        b.add(vm.band(y - .013, y + .013, .108, .113, 2.3, .016, 16), GOLD, bone, at=name)
    # Kneepad.
    b.add(vm.ellipsoid(.066, .076, .034, 12, 8), WHITE, vm.split(thigh, shin, -.47, .05), at=name, local=tr(0, -.47, .098))
    # Moon boot: fat, strapped, on a ridged sole.
    k.boot(b, name, shin, -.92, GRAY, sole="rgb:23262D+ink", w=1.45, length=1.24, top=.245, shaft=1.10)
    b.add(vm.sphere_patch(.108, -88, 88, 4, 80, 10, 5, ry=.072, rz=.112, center=(0, -.896, .112)), SUIT, shin, at=name)
    b.add(vm.band(-.715, -.675, .112, .116, 2.3, .022, 16), GOLD, shin, at=name)
    b.add(vm.band(-.800, -.774, .106, .126, 2.4, .014, 14, cz=.016), ORANGE, shin, at=name)
    for i in range(5):
        b.add(vm.rbox(.236, .020, .024, .2, 1), RUBBER, shin, at=name, local=tr(0, -.910, -.095 + i * .066))
    # A gold stripe down the outside of the thigh.
    sk = k.Skin([(-.04, .118, .124), (-.14, .118, .122), (-.22, .112, .116), (-.33, .104, .108)], 2.3)
    out, _ = sk.sheet(90 * side - 13, 90 * side + 13, [-.05, -.14, -.23, -.33], .005, .006, 3)
    b.add(out, ORANGE, thigh, at=name)
    if side > 0:
        logbook(b, name, thigh, sk)


def logbook(b, name, thigh, sk):
    """His field log, strapped to the front of the left thigh, with a pencil."""
    p, n = sk.around(26, -.185, .020)
    f = k.place(p, n) @ rot(z=4)
    b.add(k.block(.120, .160, .034, .006), LEATHER, thigh, at=name, local=f, flat=True)
    b.add(k.block(.108, .146, .026, .003), "rgb:EFE6CF", thigh, at=name, local=f @ tr(.010, 0, 0), flat=True)
    b.add(k.block(.022, .168, .040, .004), BRASS, thigh, at=name, local=f @ tr(.032, 0, 0), flat=True)
    star = []
    for i in range(8):
        r, a = (.024, .009)[i % 2], math.pi / 2 + math.pi * i / 4
        star.append((r * math.cos(a), r * math.sin(a)))
    b.add(vm.slab(star, .040, .001, 1), BRASS, thigh, at=name, local=f @ tr(-.018, .014, 0), flat=True)
    b.add(vm.cylinder(.007, .007, .150, 6), ORANGE, thigh, at=name, local=f @ tr(-.070, -.070, .006))
    for y in (-.135, -.255):
        b.add(vm.band(y - .010, y + .010, .121, .126, 2.3, .010, 16), "rgb:7A4A2C+ink", thigh, at=name)


def arm(b, name, side):
    upper, fore = b.arm(name, -.29)
    elbow = vm.split(upper, fore, -.29, .13)
    b.add(vm.loft([(.075, .062, .062, 2.1), (.045, .096, .098, 2.1), (-.01, .104, .106, 2.1), (-.07, .098, .100, 2.1), (-.115, .090, .092, 2.1), (-.14, .094, .096, 2.1),
                   (-.19, .084, .086, 2.1)], 16, cap0=.5, cap1=None), SUIT, elbow, at=name)
    b.add(vm.loft(ribs(-.185, -.375, 4, .080, .074, .012, 2.1), 14, cap0=None, cap1=None), GRAY, elbow, at=name)
    b.add(vm.loft([(-.365, .080, .080, 2.1), (-.42, .090, .090, 2.1), (-.485, .084, .084, 2.1), (-.51, .078, .078, 2.1)], 16, cap0=None, cap1=None), SUIT, fore, at=name)
    for y, r, bone in ((-.188, .092, upper), (-.372, .088, fore)):
        b.add(vm.band(y - .012, y + .012, r, r, 2.1, .014, 16), GOLD, bone, at=name)
    # Orange band on the shoulder and a mission patch.
    b.add(vm.band(-.108, -.078, .104, .106, 2.1, .010, 16), ORANGE, upper, at=name)
    pt = tr(.106 * side, -.018, 0) @ rot(y=90 * side)
    b.add(vm.cylinder(.044, .044, .010, 16, .002), "rgb:2E4C74", upper, at=name, local=pt @ rot(x=90) @ tr(0, -.004, 0))
    b.add(vm.ellipsoid(.022, .022, .010, 12, 6), "rgb:69B3A6", upper, at=name, local=pt @ tr(-.004, -.004, .007), ao=False)
    b.add(vm.torus(.045, .0045, 16, 4), GOLD, upper, at=name, local=pt @ rot(x=90) @ tr(0, .006, 0))
    # Team light round the forearm, wrist lock, glove.
    b.add(vm.band(-.462, -.438, .094, .094, 2.1, .010, 16), "team", fore, at=name, ao=False)
    b.add(vm.band(-.535, -.505, .078, .078, 2.1, .020, 16), METAL, fore, at=name)
    b.add(vm.loft([(-.52, .060, .062, 2), (-.60, .056, .060, 2)], 12, cap0=None, cap1=None), GRAY, fore, at=name)
    b.add(k.fist(-side, .026), GRAY, fore, at=name, local=tr(.008 * side, -.635, 0) @ vm.scl(1.28, 1.28, 1.28))
    if side < 0:
        # The charging glove: a lit emitter over the knuckles and palm, coils.
        glow = "var:_glove_mat"
        b.add(k.block(.036, .078, .118, .010), METAL, fore, at=name, local=tr(-.058, -.612, 0), flat=True)
        b.add(k.block(.036, .052, .090, .010), glow, fore, at=name, local=tr(-.068, -.612, 0), ao=False, flat=True)
        for i, z in enumerate((-.045, -.015, .015, .045)):
            b.add(vm.ellipsoid(.013, .013, .011, 8, 5), glow, fore, at=name, local=tr(-.052, -.695, z), ao=False)
        b.add(vm.torus(.074, .010, 16, 5), glow, fore, at=name, local=tr(0, -.560, 0), ao=False)
    else:
        # A wrist slate on the other arm.
        b.add(k.block(.030, .090, .100, .008), GRAY, fore, at=name, local=tr(.094, -.425, .012), flat=True)
        b.add(k.block(.016, .062, .072, .004), "core", fore, at=name, local=tr(.106, -.425, .012), ao=False, flat=True)


def body(b, hips, torso):
    waist = vm.split(torso, hips, .13, .20)
    b.add(vm.loft([(-.135, .170, .115, 2.6, 0, .005), (-.06, .218, .150, 2.7), (.05, .222, .160, 2.7), (.11, .216, .158, 2.7)], 24, cap0=.3, cap1=None), SUIT, hips, at="hips")
    b.add(BODY.mesh(26, cap0=.3), SUIT, waist, at="torso")
    # Soft waist: ribbed gray between the hard torso and the trunks.
    b.add(vm.loft(ribs(.300, .095, 4, .232, .224, .012, 2.7, .735), 24, cap0=None, cap1=None), GRAY, waist, at="torso")
    b.add(vm.band(.292, .322, .246, .178, 2.7, .016, 26), GOLD, torso, at="torso")
    # Team belt with a buckle and two pouches.
    b.add(vm.band(.062, .100, .240, .178, 2.7, .024, 26), "team", hips, at="torso", ao=False)
    b.add(vm.band(.098, .114, .243, .181, 2.7, .026, 26), METAL, hips, at="torso")
    b.add(k.block(.090, .064, .030, .010), METAL, hips, at="torso", local=tr(0, .085, .190), flat=True)
    p, n = BODY.around(62, .040, .048)
    b.add(k.block(.105, .120, .066, .012), GRAY, hips, at="torso", local=k.place(p, n), flat=True)
    b.add(k.block(.112, .036, .074, .008), SUIT, hips, at="torso", local=k.place(p + Vector((0, .046, 0)), n), flat=True)

    # Hard upper torso: a chest plate with a seam and an orange stripe.
    ys = [.655, .60, .52, .44, .375]
    plate, _ = BODY.sheet([-44, -52, -56, -54, -46], [44, 52, 56, 54, 46], ys, .016, .020, 9)
    b.add(plate, WHITE, torso, at="torso")
    b.add(vm.tube([BODY.around(a, .378, .016)[0] for a in range(-44, 45, 11)], .008, 5), ORANGE, torso, at="torso")
    # Control box: team lights, a gauge, a dial and a switch row.
    box = tr(-.065, .565, .206) @ rot(x=-4)
    b.add(k.block(.190, .135, .062, .012), GRAY, torso, at="torso", local=box, flat=True)
    for i in range(3):
        b.add(k.block(.040, .034, .026, .005), "team", torso, at="torso", local=box @ tr(-.056 + i * .052, .034, .028), ao=False, flat=True)
    b.add(vm.cylinder(.026, .026, .018, 14, .004), BRASS, torso, at="torso", local=box @ tr(-.050, -.026, .026) @ rot(x=90))
    b.add(vm.ellipsoid(.019, .019, .006, 12, 4), "core", torso, at="torso", local=box @ tr(-.050, -.026, .045), ao=False)
    for i in range(3):
        b.add(k.block(.014, .034, .024, .003), (ORANGE, WHITE, WHITE)[i], torso, at="torso", local=box @ tr(.008 + i * .026, -.026, .030), flat=True)
    # Two hoses from the box round to the pack.
    b.add(vm.tube([(-.150, .55, .205), (-.215, .53, .195), (-.268, .47, .10), (-.262, .44, -.04), (-.215, .44, -.17)], .017, 7), RUBBER, torso, at="torso")
    b.add(vm.tube([(-.150, .59, .205), (-.205, .60, .190), (-.262, .575, .10), (-.268, .54, -.04), (-.215, .53, -.17)], .017, 7), ORANGE, torso, at="torso")

    # The strap of samples: shoulder to hip, three lit vials in clips.
    pts, nrm = [], []
    for i in range(9):
        t = i / 8
        q, n = BODY.on(lerp(.185, -.155, t), lerp(.690, .245, t), .034)
        pts.append(q); nrm.append(n)
    b.add(vm.ribbon(pts, nrm, .070, .014), LEATHER, torso, at="torso")
    for i, t in enumerate((.16, .74, .93)):
        q, n = BODY.on(lerp(.185, -.155, t), lerp(.690, .245, t), .052)
        f = k.place(q, n) @ rot(z=37)
        b.add(vm.cylinder(.0205, .0205, .076, 10, .004), "core", torso, at="torso", local=f @ tr(0, -.038, 0), ao=False)
        for y in (-.050, .030):
            b.add(vm.cylinder(.025, .025, .020, 10, .004), BRASS, torso, at="torso", local=f @ tr(0, y, 0))

    # Neck ring the helmet locks into.
    for y, r, t, role in ((.700, .196, .020, METAL), (.722, .186, .016, GOLD)):
        b.add(vm.band(y - .013, y + .013, r, r * .93, 2, t, 24), role, torso, at="torso")


def pack(b, torso):
    """Life support: a rounded shell, two side tanks, vent bells, a lamp bar."""
    m = tr(0, .46, -.270)
    b.add(vm.rbox(.400, .500, .190, .34, 3), SUIT, torso, at="torso", local=m)
    b.add(k.block(.300, .330, .040, .012), WHITE, torso, at="torso", local=m @ tr(0, .030, -.090), flat=True)
    for i in range(4):
        b.add(k.block(.200, .016, .020, .003), RUBBER, torso, at="torso", local=m @ tr(0, -.030 - i * .034, -.108), flat=True)
    # Home's emblem: a planet with its ring.
    b.add(vm.ellipsoid(.042, .042, .018, 14, 8), GOLD, torso, at="torso", local=m @ tr(0, .110, -.108))
    b.add(vm.torus(.066, .007, 20, 5), BRASS, torso, at="torso", local=m @ tr(0, .110, -.112) @ rot(z=-20) @ rot(x=68))
    b.add(k.block(.320, .030, .205, .006), "team", torso, at="torso", local=m @ tr(0, .222, 0), ao=False, flat=True)
    for s in (-1, 1):
        t = tr(.228 * s, .270, -.270)
        b.add(vm.lathe([(.030, 0), (.056, .026), (.056, .310), (.038, .352), (.020, .362), (.020, .388)], 12), METAL, torso, at="torso", local=t)
        for y in (.070, .250):
            b.add(vm.band(y, y + .028, .061, .061, 2, .010, 12), GOLD, torso, at="torso", local=t)
        b.add(vm.tube([(.228 * s, .655, -.270), (.200 * s, .700, -.270), (.130 * s, .705, -.270)], .012, 6), RUBBER, torso, at="torso")
        # Vent bell over each flame.
        b.add(vm.lathe([(.034, .245), (.046, .225), (.050, .190), (.068, .135), (.060, .135), (.040, .19)], 14, cap0=True, cap1=False), METAL, torso, at="torso",
              local=tr(.12 * s, 0, -.280))
    for name in ("_vents[0]", "_vents[1]"):
        v = b.bone(name)
        flame = vm.loft([(-.11, .046, .046, 2), (-.02, .040, .040, 2), (.06, .024, .024, 2), (.11, .004, .004, 2)], 12, cap0=0, cap1=0)
        b.add(flame, "var:_vent_mat", v, at=name, ao=False)
    b.add(vm.tube([(-.10, .735, -.270), (-.10, .775, -.270), (.10, .775, -.270), (.10, .735, -.270)], .013, 6), METAL, torso, at="torso")


def spool(b, hips):
    s = b.bone("_spool")
    r = rot(z=90)
    b.add(vm.cylinder(.040, .040, .150, 10), METAL, s, at="_spool", local=r @ tr(0, -.075, 0))
    rope = []
    for i in range(7):
        rope += [(.070 + (.006 if i % 2 else 0), -.048 + i * .016)]
    b.add(vm.lathe([(.03, -.050)] + rope + [(.03, .050)], 18), ROPE, s, at="_spool", local=r)
    for x in (-.056, .056):
        b.add(vm.cylinder(.106, .106, .014, 18, .004), GOLD, s, at="_spool", local=r @ tr(0, x - .007, 0))
        b.add(vm.torus(.086, .007, 18, 4), METAL, s, at="_spool", local=r @ tr(0, x + math.copysign(.008, x), 0))
        for i in range(5):
            a = 2 * math.pi * i / 5
            b.add(vm.cylinder(.015, .015, .018, 8), RUBBER, s, at="_spool", local=r @ tr(.054 * math.cos(a), x - .009, .054 * math.sin(a)))
    # Mount, guide and the loose end with its hook.
    b.add(k.block(.030, .150, .075, .010), GRAY, hips, at="torso", local=tr(-.232, .100, .02), flat=True)
    b.add(vm.tube([(-.232, .185, .02), (-.30, .235, .02), (-.375, .200, .02), (-.385, .10, .02)], .013, 6), METAL, hips, at="torso")
    b.add(vm.tube([(-.31, .035, .095), (-.315, -.03, .110), (-.318, -.09, .095)], .012, 6), ROPE, hips, at="torso")
    hook = [(.030 * math.sin(a), .034 * math.cos(a), 0) for a in [math.radians(lerp(-20, 290, i / 9)) for i in range(10)]]
    b.add(vm.tube(hook, .008, 5), BRASS, hips, at="torso", local=tr(-.318, -.128, .095) @ rot(y=60))


def helmet(b):
    h = b.bone("head")
    b.add(vm.ellipsoid(.236, .228, .236, 26, 16), WHITE, h, at="head")
    # Visor: a deep frame round mirrored gold.
    rim = []
    for i in range(28):
        a = 2 * math.pi * i / 28
        c, s = math.cos(a), math.sin(a)
        yaw = math.radians(63) * math.copysign(abs(c) ** .72, c)
        pit = math.radians(3 + 36 * math.copysign(abs(s) ** .72, s))
        rim.append((.240 * math.sin(yaw) * math.cos(pit), .236 * math.sin(pit), .240 * math.cos(yaw) * math.cos(pit)))
    b.add(k.sweep(rim, (0, 0, 1), k.ring_pts(.021, .021, 6), close=True), GRAY, h, at="head")
    b.add(vm.sphere_patch(.246, -62, 62, -32, 38, 20, 10, center=(0, 0, 0)), "var:_visor_mat", h, at="head", ao=False)
    # What it mirrors: dark ground under a horizon, and two streaks of sky.
    b.add(vm.sphere_patch(.2475, -57, 57, -29, -9, 16, 3, center=(0, 0, 0)), "rgb:7A4A1C", h, at="head", ao=False)
    b.add(vm.sphere_patch(.2475, -60, 60, -8, -5.5, 16, 1, center=(0, 0, 0)), "rgb:B5742A", h, at="head", ao=False)
    for y0, y1 in ((-44, -33), (-29, -25)):
        def slant(co):
            return Vector((co.x + (co.y - .06) * .45, co.y, co.z))
        streak = vm.deform(vm.sphere_patch(.2485, y0, y1, 2, 29, 3, 6, center=(0, 0, 0)), slant)
        for v in streak.verts:
            v.co = v.co.normalized() * .2485
        b.add(streak, "rgb:FFF6DC", h, at="head", ao=False)
    # A sun shade over it with a center stripe.
    b.add(vm.sphere_patch(.262, -66, 66, 40, 62, 14, 4, center=(0, 0, 0)), WHITE, h, at="head")
    stripe = []
    for i in range(11):
        a = math.radians(lerp(43, 205, i / 10))
        stripe.append((0, .240 * math.sin(a), .248 * math.cos(a)))
    b.add(k.sweep(stripe, (1, 0, 0), k.chamfered(.052, .030, .008)), ORANGE, h, at="head", flat=True)
    b.add(vm.tube([(.262 * math.sin(math.radians(a)) * math.cos(math.radians(40)), .262 * math.sin(math.radians(40)), .262 * math.cos(math.radians(a)) * math.cos(math.radians(40)))
                   for a in range(-66, 67, 12)], .009, 5), GOLD, h, at="head")
    # Collar ring.
    b.add(vm.band(-.205, -.160, .180, .178, 2, .022, 24), METAL, h, at="head")
    for s in (-1, 1):
        # Ear pods: a gold hub and a forward lamp.
        pod = tr(.222 * s, .005, -.010) @ rot(z=-90 * s)
        b.add(vm.cylinder(.068, .058, .046, 16, .008), GRAY, h, at="head", local=pod)
        b.add(vm.cylinder(.040, .034, .018, 14, .005), GOLD, h, at="head", local=pod @ tr(0, .044, 0))
        b.add(k.block(.040, .046, .080, .010), METAL, h, at="head", local=tr(.250 * s, .070, .045), flat=True)
        b.add(k.block(.030, .034, .018, .005), "core", h, at="head", local=tr(.250 * s, .070, .086), ao=False, flat=True)
    # Antenna on its own springy pivot.
    a = b.bone("_antenna")
    b.add(vm.cylinder(.026, .018, .040, 10, .005), GRAY, a, at="_antenna", local=tr(0, .010, -.01))
    coil = [(.011 * math.cos(i * math.pi / 3), .045 + i * .0028, .011 * math.sin(i * math.pi / 3) - .01) for i in range(19)]
    b.add(vm.tube(coil, .0042, 4), BRASS, a, at="_antenna")
    b.add(vm.tube([(0, .09, -.01), (.022, .150, -.01), (.04, .205, -.004)], .0075, 5), METAL, a, at="_antenna")
    b.add(vm.ellipsoid(.030, .030, .030, 12, 8), "team", a, at="_antenna", local=tr(.042, .215, 0), ao=False)


def build(b: vm.Build):
    hips, torso = b.bone("hips"), b.bone("torso")
    body(b, hips, torso)
    pack(b, torso)
    leg(b, "leg_l", 1)
    leg(b, "leg_r", -1)
    arm(b, "arm_l", 1)
    arm(b, "arm_r", -1)
    spool(b, hips)
    helmet(b)
