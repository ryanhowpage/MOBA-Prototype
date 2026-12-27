"""Epoch, The Master Clock (Mage, Scions of Time): a tall, upright walking clock.

Made by Opus 5.6 (Dec 2026): an ivory cloche helm with a round watch crystal
for a face, its enamel dial reading one minute to midnight; a fitted ivory
coat over near-black, with a nipped waist, a tall teal-lined collar and a
long skirt whose brass hem is marked in minutes; the caesium core turning
among gears in her chest; flared cuffs, a wrist watch and a winding key at
the hip. The dial halo behind her shoulders is a toothed brass ring with
glowing hour marks and two watch hands.
"""

import math

import numpy as np
import vm
from vm import Vector, lerp, rot, smoothstep, tr
from voyagers import o6kit as k

IVORY = "rgb:EFE2C4+ink"
DARK = "rgb:2B2833+ink"
TEAL = "rgb:1F6F6A+ink"
BRASS = "rgb:CB9A45+metal"
BRASS_INK = "rgb:CB9A45+metal+ink"
ENAMEL = "rgb:0E2A2E"
LEATHER = "rgb:1D1A22+ink"
DIAL = "var:_dial_mat"
HAND = "var:_hand_mat"

BODY = k.Skin([(.835, .095, .085), (.80, .150, .108), (.745, .222, .138), (.66, .222, .156), (.56, .206, .160), (.45, .176, .142), (.36, .160, .128),
               (.28, .163, .130), (.18, .188, .142), (.08, .208, .150)], 2.3)


def dial_ring(deg, r, z=0.0):
    a = math.radians(deg)
    return Vector((r * math.sin(a), r * math.cos(a), z))


# ------------------------------------------------------------------ head

def head(b):
    h = b.bone("head")
    b.add(vm.loft([(-.30, .062, .060, 2), (-.20, .050, .050, 2), (-.09, .054, .056, 2)], 14, cap0=None, cap1=None), DARK, h, at="head")
    for y in (-.225, -.195, -.165):
        b.add(vm.torus(.054, .0055, 16, 4), BRASS, h, at="head", local=tr(0, y, 0))
    # Cloche: a smooth ivory dome that flares at the nape.
    n = 26
    rings = [(-.128, .116, .100, 2, 0, -.040), (-.120, .134, .118, 2, 0, -.036), (-.085, .134, .124, 2, 0, -.022), (-.03, .143, .138, 2, 0, -.010),
             (.03, .148, .146, 2, 0, -.006), (.085, .134, .134, 2, 0, -.008), (.125, .102, .104, 2, 0, -.012), (.150, .056, .058, 2, 0, -.016)]
    b.add(vm.loft(rings, n, cap0=.0, cap1=.4), IVORY, h, at="head")
    b.add(vm.tube([(.138 * math.sin(a), -.124, .122 * math.cos(a) - .036) for a in [math.radians(x) for x in range(60, 301, 15)]], .0085, 5), BRASS, h, at="head")
    # Teal enamel wings sweeping back from the bezel, edged in brass.
    for s in (-1, 1):
        g = []
        for i in range(8):
            t = i / 7
            yaw = math.radians(lerp(52, 158, t))
            mid, w = lerp(.030, .092, t), lerp(.036, .006, t ** 1.4)
            col = []
            for u in (-1, 0, 1):
                y = mid + u * w
                r = float(np.interp(y, [-.03, .03, .085, .125, .150], [.146, .150, .139, .107, .060])) + .010
                col.append((s * math.sin(yaw) * r, y, math.cos(yaw) * r - .008))
            g.append(col)
        wing, _ = k.shell(g, .012)
        b.add(wing, TEAL, h, at="head")
        for u in (0, 2):
            b.add(vm.tube([c[u] for c in g], .0055, 5), BRASS, h, at="head")
        # Ear bosses with a jewel.
        e = tr(.143 * s, -.012, -.012) @ rot(z=-90 * s)
        b.add(vm.cylinder(.040, .034, .026, 14, .006), BRASS_INK, h, at="head", local=e)
        b.add(vm.ellipsoid(.018, .009, .018, 10, 5), "tint", h, at="head", local=e @ tr(0, .026, 0), ao=False)
    # The face: a stepped bezel, an enamel dial, twelve marks and two hands.
    f = tr(0, 0, .112)
    q = f @ rot(x=90)
    b.add(vm.lathe([(.088, -.02), (.128, -.02), (.134, .004), (.128, .022), (.114, .030), (.108, .044), (.098, .046), (.094, .026)], 32, False, False), BRASS_INK, h, at="head", local=q)
    b.add(vm.cylinder(.100, .100, .028, 28), ENAMEL, h, at="head", local=q @ tr(0, -.004, 0), ao=False)
    b.add(vm.torus(.088, .0042, 28, 5), "tint", h, at="head", local=q @ tr(0, .026, 0), ao=False)
    for i in range(12):
        big = i % 3 == 0
        p = dial_ring(i * 30, .071 if big else .074, .027)
        b.add(k.block(.0095 if big else .005, .021 if big else .012, .008, .001), "core" if big else BRASS, h, at="head", local=f @ tr(*p) @ rot(z=-30 * i), ao=False, flat=True)
    for deg, ln, w, z in ((-6, .062, .0085, .034), (-1, .042, .013, .030)):
        blade = [(-w * .35, -.012), (w * .35, -.012), (w * .5, ln * .62), (0, ln), (-w * .5, ln * .62)]
        b.add(vm.slab(blade, .006, .001, 1), "core", h, at="head", local=f @ tr(0, 0, z) @ rot(z=-deg), ao=False)
    b.add(vm.ellipsoid(.010, .010, .007, 10, 5), BRASS, h, at="head", local=f @ tr(0, 0, .037))
    # Winding crown on top.
    c = tr(0, .148, -.014) @ rot(x=-6)
    b.add(vm.cylinder(.040, .030, .020, 14, .004), BRASS_INK, h, at="head", local=c)
    b.add(vm.cylinder(.016, .016, .030, 10), BRASS, h, at="head", local=c @ tr(0, .018, 0))
    b.add(k.gear(.034, .006, 12, .032, .006, .55), BRASS, h, at="head", local=c @ tr(0, .058, 0) @ rot(x=90), flat=True)
    b.add(vm.ellipsoid(.016, .012, .016, 10, 6), "tint", h, at="head", local=c @ tr(0, .078, 0), ao=False)


# ------------------------------------------------------------------ coat

def coat(b, hips, torso, thighs):
    tail_l, tail_r = b.bone("tail_l"), b.bone("tail_r")
    waist = vm.split(torso, hips, .16, .14)
    b.add(BODY.mesh(28, cap0=.2), IVORY, waist, at="torso")

    def rule(co):
        up = smoothstep(.10, .22, co[1])
        a = abs(math.atan2(co[0], co[2]))
        back = smoothstep(1.15, 2.25, a) * smoothstep(.16, .0, co[1])
        leg = smoothstep(.10, -.42, co[1]) * .62 * (1 - back)
        left = smoothstep(-.10, .10, co[0])
        tl = 1.0 if co[0] > 0 else 0.0
        low = 1 - up
        rest = low * (1 - leg) * (1 - back)
        # Four bones a point: the two sides only mix where they are near zero.
        out = {torso: up, hips: rest, thighs[0]: low * leg * left, thighs[1]: low * leg * (1 - left), tail_l: low * back * tl, tail_r: low * back * (1 - tl)}
        return {q: w for q, w in out.items() if w > 0}

    def skirt(phi, t, off=0.0):
        q = t ** .9
        fold = math.cos(phi * 9) * .022 * t ** 1.1
        rx, rz = .186 + .130 * q, .142 + .150 * q
        return (math.sin(phi) * (rx + fold + off), lerp(.225, -.60, t) - .05 * t * (1 - math.cos(phi)) * .5, math.cos(phi) * (rz + fold + off))
    for s in (-1, 1):
        rows, hem, front, vent = [], [], [], []
        cols = 21
        for i in range(cols):
            u = i / (cols - 1)
            col = []
            for j in range(10):
                t = j / 9
                a, e = .20 + .42 * t ** .9, math.pi - .012 - .05 * t
                col.append(skirt(s * lerp(a, e, u), t))
            rows.append(col)
        out, _ = k.shell(rows, .011)
        _, lining = k.shell([[c[j] for j in (0, 3, 6, 9)] for c in rows[::2]], .011)
        b.add(out, IVORY, rule, at="torso")
        b.add(lining, TEAL, rule, at="torso")
        # A brass hem, and minute marks above it: long on every fifth.
        for i in range(cols):
            hem.append(skirt(s * lerp(.62, math.pi - .062, i / (cols - 1)), .985, .003))
        b.add(k.sweep(hem, (0, 1, 0), k.ring_pts(.015, .008, 4)), BRASS, rule, at="torso")
        for i in range(15):
            a = s * lerp(.72, math.pi - .14, i / 14)
            big = i % 5 == 2
            t = .915 if big else .930
            p = Vector(skirt(a, t, .004))
            b.add(k.bar(.013 if big else .009, .064 if big else .034, .012), BRASS, rule, at="torso", local=k.place(p, (p.x, .02, p.z)), flat=True)
        for j in range(10):
            t = j / 9 * .985
            front.append(skirt(s * (.20 + .42 * t ** .9), t, .004))
            vent.append(skirt(s * (math.pi - .012 - .05 * t), t, .004))
        b.add(vm.tube(front, .0085, 5), BRASS, rule, at="torso")
        b.add(vm.tube(vent[2:], .0065, 4), BRASS, rule, at="torso")
        # The front corner folded back to show the lining.
        turn = []
        for j in range(8):
            t = lerp(.10, .95, j / 7)
            a = .20 + .42 * t ** .9
            turn.append([skirt(s * (a + (.05 + .30 * t) * i / 4), t, .006 + .014 * math.sin(math.pi * i / 4) * t) for i in range(5)])
        flap, _ = k.shell(turn, .007)
        b.add(flap, TEAL, rule, at="torso")
        b.add(vm.tube([c[-1] for c in turn], .0065, 5), BRASS, rule, at="torso")

    # Dark waistcoat panel down the front, brass edges and buttons.
    ys = [.735, .66, .56, .46, .36, .27, .20]
    ang = [36, 40, 34, 27, 24, 24, 26]
    panel, _ = BODY.sheet([-a for a in ang], ang, ys, .008, .010, 9)
    b.add(panel, DARK, waist, at="torso")
    for s in (-1, 1):
        b.add(vm.tube([BODY.around(s * a, y, .010)[0] for a, y in zip(ang, ys)], .0085, 5), BRASS, waist, at="torso")
        for y in (.40, .335, .27):
            p, n = BODY.around(s * 10, y, .012)
            b.add(vm.ellipsoid(.0125, .0125, .009, 8, 5), BRASS, waist, at="torso", local=k.place(p, n))
        # Ivory seams of the bodice, in brass, front and back.
        b.add(vm.tube([BODY.around(s * a, y, .003)[0] for a, y in ((74, .70), (64, .56), (62, .42), (66, .30), (72, .21))], .0050, 4), BRASS, waist, at="torso")
        b.add(vm.tube([BODY.around(s * a, y, .003)[0] for a, y in ((128, .72), (146, .56), (156, .42), (158, .30), (152, .21))], .0050, 4), BRASS, waist, at="torso")
    # Back: a small open dial over the spine.
    p, n = BODY.around(180, .60, .004)
    d = k.place(p, n)
    b.add(vm.lathe([(.040, -.004), (.062, -.004), (.064, .008), (.054, .014), (.044, .008)], 20, False, False), BRASS_INK, torso, at="torso", local=d @ rot(x=90))
    b.add(vm.cylinder(.048, .048, .008, 18), ENAMEL, torso, at="torso", local=d @ rot(x=90) @ tr(0, -.002, 0))
    b.add(k.gear(.036, .014, 10, .010, .007), BRASS, torso, at="torso", local=d @ tr(0, 0, .009), flat=True)
    b.add(vm.ellipsoid(.011, .011, .008, 8, 5), "tint", torso, at="torso", local=d @ tr(0, 0, .010), ao=False)

    # Belt: a team light all the way round between brass rails.
    b.add(vm.band(.196, .232, .199, .152, 2.3, .018, 28), "team", waist, at="torso", ao=False)
    for y in (.190, .238):
        b.add(vm.band(y - .007, y + .007, .200, .153, 2.3, .022, 28), BRASS, waist, at="torso")
    p, n = BODY.around(0, .214, .022)
    b.add(vm.lathe([(.0, 0), (.044, 0), (.046, .010), (.034, .018), (.0, .018)], 8), BRASS_INK, waist, at="torso", local=k.place(p, n) @ rot(x=90) @ rot(y=22.5), flat=True)
    b.add(vm.ellipsoid(.018, .018, .008, 10, 5), "core", waist, at="torso", local=k.place(p + n * .018, n), ao=False)

    # The caesium core in its clockwork: bezel, gears, team ring.
    c = tr(0, .56, .150)
    q = c @ rot(x=90)
    b.add(vm.lathe([(.082, -.02), (.104, -.02), (.108, .006), (.100, .020), (.088, .022), (.080, .006)], 26, False, False), BRASS_INK, torso, at="torso", local=q)
    b.add(vm.torus(.114, .0085, 28, 5), "team", torso, at="torso", local=q @ tr(0, .002, 0), ao=False)
    b.add(vm.cylinder(.086, .086, .012, 22), ENAMEL, torso, at="torso", local=q @ tr(0, -.008, 0), ao=False)
    b.add(k.gear(.076, .060, 18, .012, .008), BRASS, torso, at="torso", local=c @ tr(0, 0, .008), flat=True)
    for deg, r, t in ((52, .034, 9), (-128, .034, 9)):
        b.add(k.gear(r, .008, t, .010, .007), BRASS, torso, at="torso", local=c @ tr(*dial_ring(deg, .122, .004)), flat=True)
    core = b.bone("_core_mesh")
    b.add(vm.ellipsoid(.052, .052, .046, 16, 10), "var:_caesium", core, at="_core_mesh", ao=False)

    # Collar: tall ivory petals open at the front, teal inside.
    rows, rim = [], []
    for i in range(19):
        a = math.radians(lerp(38, 322, i / 18))
        bk = (1 - math.cos(a)) / 2
        row = []
        for h in (0, .35, .7, 1.0):
            r = .105 + .075 * h ** 1.5
            row.append((math.sin(a) * (r + .012), .775 + .022 * bk + (.060 + .090 * bk) * h, math.cos(a) * r - .020 * h - .012))
        rows.append(row)
        rim.append(row[-1])
    out, lining = k.shell(rows, .009)
    b.add(out, IVORY, torso, at="torso")
    b.add(lining, TEAL, torso, at="torso")
    b.add(vm.tube(rim, .0085, 5), BRASS, torso, at="torso")
    # Ceramic shoulder petals, two a side.
    for s in (-1, 1):
        for j, (r, y, tilt, dx) in enumerate(((.112, .762, -16, .225), (.098, .728, -34, .262))):
            m = tr(dx * s, y, 0) @ rot(z=tilt * s)
            b.add(vm.sphere_patch(r, -180, 180, 4, 88, 16, 4, ry=.052, rz=r * 1.22), IVORY, torso, at="torso", local=m)
            b.add(vm.moved(vm.torus(r, .0075, 16, 4), vm.scl(1, 1, 1.22)), BRASS, torso, at="torso", local=m)


# ------------------------------------------------------------------ limbs

def leg(b, name):
    thigh, shin = b.leg(name, -.50, -.945)
    knee = vm.split(thigh, shin, -.50, .13)
    b.add(vm.loft([(.06, .086, .092, 2.2), (-.10, .088, .094, 2.2), (-.30, .075, .080, 2.2), (-.44, .062, .067, 2.2), (-.50, .062, .068, 2.2), (-.58, .062, .068, 2.2)],
                  14, cap0=.5, cap1=None), DARK, knee, at=name)
    b.add(vm.loft([(-.985, .048, .108, 2.6, 0, .038), (-.965, .056, .116, 2.6, 0, .038), (-.935, .055, .100, 2.4, 0, .028), (-.885, .046, .062, 2.2, 0, .006),
                   (-.82, .046, .050, 2.1, 0, -.004), (-.70, .060, .064, 2.1, 0, -.006), (-.60, .067, .071, 2.1), (-.555, .072, .077, 2.1)], 16, cap0=0, cap1=None),
          IVORY, shin, at=name)
    b.add(vm.loft([(-1.02, .052, .112, 3, 0, .040), (-.982, .057, .118, 3, 0, .040)], 16, cap0=0, cap1=0), LEATHER, shin, at=name)
    b.add(vm.band(-.572, -.545, .076, .081, 2.1, .012, 16), BRASS, shin, at=name)
    b.add(vm.sphere_patch(.059, -88, 88, 3, 80, 10, 4, ry=.040, rz=.070, center=(0, -.978, .092)), BRASS_INK, shin, at=name)
    # Buttons up the outside of the boot.
    s = 1 if name == "leg_l" else -1
    for i in range(4):
        y = -.84 + i * .068
        r = float(np.interp(y, [-.82, -.70, -.60], [.047, .060, .067]))
        b.add(vm.ellipsoid(.008, .009, .009, 8, 4), BRASS, shin, at=name, local=tr(s * (r + .002), y, 0))


def arm(b, name, hand, side):
    upper, fore = b.arm(name, -.32)
    elbow = vm.split(upper, fore, -.32, .12)
    b.add(vm.loft([(.04, .040, .040, 2), (.02, .066, .070, 2), (-.05, .074, .078, 2), (-.13, .068, .070, 2), (-.19, .058, .060, 2)], 14, cap0=.5, cap1=None), IVORY, upper, at=name)
    b.add(vm.band(-.205, -.182, .062, .064, 2, .012, 14), BRASS, upper, at=name)
    b.add(vm.loft([(-.17, .054, .055, 2), (-.27, .052, .052, 2), (-.32, .048, .049, 2), (-.42, .048, .048, 2), (-.56, .040, .041, 2)], 12, cap0=None, cap1=None), DARK, elbow, at=name)
    h = b.bone(hand)
    # A flared cuff cut like a bell, teal inside, and its brass rings. It is
    # sewn to the sleeve, so it stays on the forearm when the wrist bends.
    prof = [(.205, .050), (.165, .054), (.115, .066), (.075, .088)]
    rows = []
    for i in range(17):
        a = 2 * math.pi * i / 16
        rows.append([(math.cos(a) * r * (1 + .10 * max(0, -math.cos(a) * side) * (1 if j == 3 else 0)), y, math.sin(a) * r) for j, (y, r) in enumerate(prof)])
    out, lining = k.shell(rows, .007)
    b.add(out, IVORY, fore, at=hand)
    b.add(lining, TEAL, fore, at=hand)
    b.add(vm.torus(.088, .0065, 16, 5), BRASS, fore, at=hand, local=tr(0, .075, 0))
    b.add(vm.torus(.056, .0050, 14, 4), BRASS, fore, at=hand, local=tr(0, .160, 0))
    b.add(vm.loft([(.11, .036, .038, 2), (.045, .030, .034, 2), (.015, .028, .034, 2)], 10, cap0=None, cap1=None), LEATHER, vm.split(fore, h, .060, .080), at=hand)
    b.add(k.open_hand(side, .9 if side > 0 else .55, 1.18), LEATHER, h, at=hand, local=tr(0, .035, 0))
    if side > 0:
        w = tr(.036, .000, .004) @ rot(z=-90)
        b.add(vm.cylinder(.042, .040, .012, 16, .003), BRASS, h, at=hand, local=w)
        b.add(vm.cylinder(.032, .032, .006, 14), HAND, h, at=hand, local=w @ tr(0, .012, 0), ao=False)
    else:
        for z, y in ((.013, -.085), (-.012, -.083)):
            b.add(vm.torus(.0145, .0045, 10, 4), BRASS, h, at=hand, local=tr(-.002, y, z))


def key(b, name, at=(0, 0, 0)):
    """The brass winding key, pointing down -Y, with a clover bow centered on
    `at` in the space of `name`."""
    q, m = b.bone(name), tr(*at)
    for x, y in ((0, .038), (-.034, -.004), (.034, -.004)):
        b.add(vm.torus(.025, .0085, 12, 5), BRASS, q, at=name, local=m @ tr(x, y, 0) @ rot(x=90))
    b.add(vm.cylinder(.013, .013, .165, 8, .002), BRASS, q, at=name, local=m @ tr(0, -.185, 0))
    b.add(vm.ellipsoid(.020, .012, .020, 8, 5), BRASS, q, at=name, local=m @ tr(0, -.045, 0))
    for y in (-.150, -.176):
        b.add(k.block(.046, .015, .014, .002), BRASS, q, at=name, local=m @ tr(.024, y, 0), flat=True)


# ------------------------------------------------------------------ the dial halo

def halo(b):
    h = b.bone("halo")
    add = lambda bm, role, local=None, **kw: b.add(bm, role, h, at="halo", local=local, **kw)
    add(k.gear(.536, .492, 36, .026, .016), BRASS_INK, flat=True)
    add(vm.torus(.500, .0095, 48, 5), DIAL, rot(x=90) @ vm.scl(1, 1.9, 1), ao=False)
    add(vm.torus(.402, .0070, 40, 4), BRASS, rot(x=90))
    for i in range(12):
        deg = i * 30
        m = tr(*dial_ring(deg, .448)) @ rot(z=-deg)
        if i % 3 == 0:
            wedge = [(-.020, -.040), (.020, -.040), (.028, .030), (0, .044), (-.028, .030)]
            add(vm.slab(wedge, .026, .003, 1), DIAL, m, ao=False, flat=True)
            add(vm.ellipsoid(.017, .017, .017, 8, 6), BRASS, tr(*dial_ring(deg, .402)))
        else:
            add(k.block(.019, .064, .020, .004), BRASS, m, flat=True)
    # Four curved spokes from the hub.
    for i in range(4):
        pts = [dial_ring(45 + 90 * i + 26 * math.sin(math.pi * t) * (1 - t), lerp(.04, .402, t), -.004) for t in (0, .2, .4, .6, .8, 1)]
        add(vm.tube(pts, .0065, 5, [.010, .008, .0065, .006, .006, .0065]), BRASS)
    add(vm.lathe([(0, -.02), (.046, -.02), (.050, 0), (.036, .014), (0, .018)], 16), BRASS_INK, rot(x=90))
    for name, ln, w, eye in (("halo_minute", .44, .030, .016), ("halo_hour", .30, .044, .024)):
        p = b.bone(name)
        blade = [(-w * .28, -.050), (w * .28, -.050), (w * .5, ln * .58), (w * .30, ln * .72), (w * .9, ln * .84), (0, ln + .065), (-w * .9, ln * .84), (-w * .30, ln * .72), (-w * .5, ln * .58)]
        b.add(vm.slab(blade, .016, .002, 1), HAND, p, at=name, ao=False, flat=True)
        b.add(vm.torus(eye * 1.5, .007, 14, 5), BRASS, p, at=name, local=tr(0, ln * .58, .006) @ rot(x=90))
    b.add(vm.ellipsoid(.020, .020, .014, 10, 6), "tint", h, at="halo", local=tr(0, 0, .048), ao=False)


def build(b: vm.Build):
    hips, torso = b.bone("hips"), b.bone("torso")
    b.add(vm.loft([(-.12, .140, .105, 2.4), (-.03, .172, .125, 2.4), (.10, .180, .130, 2.4)], 20, cap0=.4, cap1=None), DARK, hips, at="hips")
    leg(b, "leg_l")
    leg(b, "leg_r")
    coat(b, hips, torso, (b.leg("leg_l", -.50, -.945)[0], b.leg("leg_r", -.50, -.945)[0]))
    arm(b, "arm_l", "hand_l", 1)
    arm(b, "arm_r", "hand_r", -1)
    key(b, "_key_hip")
    # The bow sits between the thumb and the first finger.
    key(b, "_key_air", (.012, .035, -.027))
    head(b)
    halo(b)
