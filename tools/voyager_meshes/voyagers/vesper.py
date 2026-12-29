"""Vesper, Marksman (Castellan officers): the sentry of Buoy Nine.

Made by Opus 5.6 (Dec 2026): a sealed olive helmet with a dark wrap visor, one
lit slit and an ivory jaw guard; a rose scarf with two tails down her back, a
plated watch jacket, a radio pack with a whip antenna and spare mines on her
belt. The coil cannon is ivory, braced on her chest: a slab receiver with a
long scope just under her visor, two upright grips, a finned shroud, six glowing
coils between steel collars, a slotted muzzle and a bipod that reaches the
floor. One tally mark for each thing she has shot in the nebula.

She is modeled standing. She kneels on knees and an ankle of her own (_knee_l,
_knee_r and _foot_r in the model script); SculptedBody's knees only add the bend
of the walk.
"""

import math

import numpy as np
import vm
from vm import Vector, lerp, rot, scl, smoothstep, tr
from voyagers import o6kit as k

OLIVE = "hull+ink"
IVORY = "rgb:DDD6C4+ink"
ROSE = "rgb:B8487C+ink"
LEATHER = "rgb:4A3326+ink"
BLACK = "rgb:17191A+ink"
STEEL = "rgb:A3ACAF+metal+ink"
IRON = "rgb:3A4245+metal+ink"
BRASS = "rgb:C9A24E+metal"
PAINTED = "rgb:FFFFFF"  # painted per vertex
MARK = "rgb:B8487C"
CHARGE = "var:_charge_mat"

LEG = .82  # hip to ankle

BODY = k.Skin([(.70, .098, .092), (.665, .160, .116), (.60, .203, .138), (.50, .206, .150), (.40, .186, .142), (.30, .166, .130),
               (.20, .170, .132), (.10, .186, .140), (.02, .190, .142)], 2.6)


def rod(bm, z, x=0.0, y=0.0):
    """A shape built up along +Y, laid along +Z from (x, y, z)."""
    return vm.moved(bm, tr(x, y, z) @ rot(x=90))


def digit9(h, w, t):
    """The 9 of Buoy Nine, facing +Z, centered."""
    r = w / 2
    ring = [(r * math.cos(a), h / 2 - r + r * math.sin(a), 0) for a in [2 * math.pi * i / 14 for i in range(14)]]
    tail = [(r * .98, h / 2 - r, 0), (r * .98, -h * .12, 0), (r * .55, -h * .40, 0), (-r * .55, -h / 2, 0)]
    sec = [(-.005, -t / 2), (.005, -t / 2), (.005, t / 2), (-.005, t / 2)]
    return vm.merge(k.sweep(ring, (0, 0, 1), sec, close=True), k.sweep(tail, (0, 0, 1), sec))


# ------------------------------------------------------------------ head

def dome(yaw, pitch, lift=0.0):
    """A point on the helmet's shell and its outward direction."""
    a, p = math.radians(yaw), math.radians(pitch)
    flare = 1.0 + .07 * smoothstep(10, -34, pitch)
    d = Vector((math.sin(a) * math.cos(p) * flare, math.sin(p), math.cos(a) * math.cos(p) * flare))
    q = Vector((d.x * .148, .030 + d.y * .150, -.012 + d.z * .166))
    n = Vector((d.x / .148, d.y / .150, d.z / .166)).normalized()
    return q + n * lift, n


def plate(yaws, rows, thick=.012):
    """A plate lying on the shell: `rows` of (pitch, lift, share of the width)."""
    return k.shell([[dome(y * w, p, lift)[0] for p, lift, w in rows] for y in yaws], thick)[0]


def head(b, torso):
    """A closed, sealed helmet: olive shell, ivory brow, dark wrap visor with a
    lit slit, and an ivory jaw guard with a breather."""
    h = b.bone("head")
    add = lambda bm, role, local=None, **kw: b.add(bm, role, h, at="head", local=local, **kw)
    span = lambda deg, n: [lerp(-deg, deg, i / n) for i in range(n + 1)]
    # Shell, closed all the way round, on a ribbed neck seal.
    n = 26
    cols = [[dome(180 + 360 * i / n, lerp(-44, 88, t))[0] for t in (0, .08, .22, .40, .58, .74, .88, 1)] for i in range(n + 1)]
    add(k.shell(cols, .014)[0], OLIVE)
    add(k.sweep([dome(360 * i / n, -43, .001)[0] for i in range(n)], (0, 1, 0), k.ring_pts(.016, .014, 4), close=True), BLACK)
    add(vm.loft([(-.150, .100, .098, 2.2), (-.125, .110, .108, 2.2), (-.108, .102, .100, 2.2), (-.090, .114, .112, 2.2), (-.060, .110, .116, 2.2)], 16, cap0=None, cap1=None), BLACK)
    # Center ridge, side ribs.
    ridge = [dome(0, p, .006)[0] for p in (46, 60, 76, 89)] + [dome(180, p, .006)[0] for p in (76, 60, 42, 22, 2, -20)]
    add(k.sweep(ridge, (1, 0, 0), k.chamfered(.050, .020, .006)), IVORY, flat=True)
    for s in (-1, 1):
        add(vm.tube([dome(s * yaw, p, .003)[0] for yaw, p in ((56, 50), (80, 52), (104, 46), (128, 32))], .008, 6), OLIVE)
    # Team light across the neck guard.
    add(k.sweep([dome(y, -20, .004)[0] for y in range(136, 226, 11)], (0, 1, 0), k.chamfered(.022, .012, .003)), "team", ao=False, flat=True)
    # Visor: dark glass from temple to temple, the lit slit she watches through.
    add(plate(span(66, 12), ((-10, .004, .96), (-4, .015, 1), (10, .019, 1), (22, .015, 1), (27, .004, .97))), BLACK)
    add(k.sweep([dome(y, 9, .021)[0] for y in span(54, 12)], (0, 1, 0), k.chamfered(.026, .010, .003)), "core", ao=False, flat=True)
    # Brow plate, a hood over the glass.
    add(plate(span(64, 12), ((21, .030, 1), (27, .026, 1), (40, .014, .96), (50, .006, .80))), IVORY)
    add(k.sweep([dome(y, 21, .030)[0] for y in span(63, 12)], (0, 1, 0), k.ring_pts(.010, .012, 4)), BRASS)
    # Jaw guard, drawn forward to a blunt chin.
    g = []
    for y in span(72, 14):
        f = math.cos(math.radians(y * 1.25)) ** 2
        g.append([dome(y * w, p, lift + push * f)[0] for p, lift, push, w in ((-5, .010, .012, 1), (-13, .015, .022, 1), (-29, .014, .030, .92), (-42, .006, .024, .80), (-50, -.004, .010, .72))])
    add(k.shell(g, .012)[0], IVORY)
    # Breather: an iron muzzle with three slots and a filter on each cheek.
    q, nr = dome(0, -25, .046)
    m = k.place(q, nr)
    add(k.block(.074, .064, .030, .010), IRON, m, flat=True)
    for i in range(3):
        add(k.block(.048, .007, .008, .002), BLACK, m @ tr(0, .017 - .017 * i, .015), flat=True)
    for s in (-1, 1):
        q, nr = dome(42 * s, -25, .026)
        m = k.place(q, nr) @ rot(x=90)
        add(vm.cylinder(.032, .028, .030, 10), IRON, m)
        add(vm.cylinder(.020, .018, .008, 8), BRASS if s < 0 else ROSE, m @ tr(0, .029, 0))
    # Ear cups, and the visor's hinges on them.
    for s in (-1, 1):
        e = tr(.136 * s, .012, -.010) @ rot(z=-90 * s)
        add(vm.cylinder(.050, .044, .034, 12), BLACK, e)
        add(vm.cylinder(.031, .027, .012, 10), ROSE if s > 0 else BRASS, e @ tr(0, .032, 0))
    # Air hose from the back of her left ear cup, over the shoulder to the pack.
    o = b.mat("head").inverted() @ b.mat("torso")
    path = [Vector((.128, -.030, -.060))] + [o @ Vector(p) for p in ((.160, .715, -.105), (.172, .672, -.170), (.176, .600, -.215), (.176, .505, -.215))]
    top, end = path[0].y, path[2].y

    def rule(co):
        t = smoothstep(top - .01, end, co[1])
        return {h: 1 - t, torso: t}
    hose = [path[0]]
    for i in range(len(path) - 1):
        a, p, c, d = path[max(i - 1, 0)], path[i], path[i + 1], path[min(i + 2, len(path) - 1)]
        for j in range(1, 6):
            t = j / 5
            hose.append(.5 * (2 * p + (c - a) * t + (2 * a - 5 * p + 4 * c - d) * t * t + (3 * p - a - 3 * c + d) * t ** 3))
    b.add(vm.tube(hose, .015, 7, [.0175 if i % 2 else .0135 for i in range(len(hose))]), "trim", rule, at="head")
    add(vm.ellipsoid(.022, .022, .022, 8, 5), BRASS, tr(*path[0]))


# ------------------------------------------------------------------ scarf

def scarf(b, torso):
    w = b.bone("_scarf")

    def ring(rx, rz, y, dip, phase, amp):
        out = []
        for i in range(20):
            a = 2 * math.pi * i / 20
            j = amp * (math.sin(3 * a + phase) + .6 * math.sin(5 * a + 2 * phase))
            out.append((math.sin(a) * (rx + j), y - dip * math.cos(a) + j * .8, .004 + math.cos(a) * (rz + j)))
        return out
    for rx, rz, y, dip, ph, amp, hgt in ((.150, .146, .668, .052, .4, .005, .040), (.126, .122, .700, .064, 2.2, .005, .032)):
        pts = ring(rx, rz, y, dip, ph, amp)
        sec = [[(x * (1 + .16 * math.sin(4 * i * .24 * 2 + ph)), z) for x, z in k.ring_pts(hgt, .025, 7)] for i in range(20)]
        b.add(k.sweep(pts, (0, 1, 0), sec, close=True), ROSE, torso, at="torso")
    # Two tails from the nape, over the pack and down.
    o = Vector((-.03, .70, -.11))
    for x0, x1, width, length, ph in ((.030, .058, .098, .78, 0.0), (-.030, -.052, .118, 1.0, 1.7)):
        path = [(0, .722, -.118), (.12, .708, -.190), (.24, .676, -.268), (.36, .610, -.322), (.52, .490, -.348), (.68, .365, -.362), (.84, .245, -.384), (1.0, .125, -.412)]
        g, bands = [], []
        for i in range(8):
            u = i / 7 * 2 - 1
            col = []
            for j in range(9):
                t = j / 8 * length
                y = float(np.interp(t, [q[0] for q in path], [q[1] for q in path]))
                z = float(np.interp(t, [q[0] for q in path], [q[2] for q in path]))
                fold = (.004 + .012 * t) * math.sin(u * 5.2 + ph + t * 3)
                wide = width * (.55 + .55 * smoothstep(0, .5, t)) * .5
                col.append(Vector((lerp(x0, x1, t) + u * wide + .010 * math.sin(t * 7 + ph), y + (.012 * u * t), z - fold - (.012 if x0 < 0 else 0))) - o)
            g.append(col)
        out, back = k.shell(g, .009)

        def rule(co):
            t = smoothstep(.0, -.07, co[2])
            return {torso: 1 - t, w: t}
        b.add(vm.merge(out, back), ROSE, rule, at="_scarf")
        for j in (6, 7):
            bands.append([c[j] for c in g])
        for row in bands:
            b.add(k.sweep([(p.x, p.y, p.z - .001) for p in row], (0, 1, 0), k.ring_pts(.008, .0085, 4)), IVORY, w, at="_scarf")
        for i in range(8):
            p = g[i][-1]
            b.add(vm.tube([(p.x, p.y + .008, p.z), (p.x + .002, p.y - .026, p.z - .004)], .005, 4, [.006, .003]), IVORY, w, at="_scarf")


# ------------------------------------------------------------------ body

def on(deg, y, lift=0.0):
    p, n = BODY.around(deg, y, lift)
    return k.place(p, n)


def body(b, hips, torso):
    waist = vm.split(torso, hips, .14, .16)
    add = lambda bm, role, local=None, bone=torso, **kw: b.add(bm, role, bone, at="torso", local=local, **kw)
    add(BODY.mesh(22, cap0=None), OLIVE, bone=waist)
    b.add(vm.loft([(-.125, .145, .105, 2.5, 0, .005), (-.05, .188, .136, 2.6), (.05, .192, .143, 2.6), (.09, .186, .140, 2.6)], 22, cap0=.4, cap1=None), OLIVE, hips, at="hips")
    # Quilted jacket: seams round the waist, and a short hem over the hips.
    for y in (.335, .285, .235):
        add(k.sweep([BODY.around(360 * i / 20, y, .001)[0] for i in range(20)], (0, 1, 0), k.ring_pts(.020, .011, 4), close=True), OLIVE, bone=waist)
    for lo, hi in ((14, 166), (194, 346)):
        g = [[(p.x * f, y, p.z * f) for y, f in ((.150, 1.03), (.075, 1.13), (-.010, 1.25 + .035 * math.sin(i * 1.5)))
              for p in [BODY.around(lerp(lo, hi, i / 11), max(y, .02))[0]]] for i in range(12)]
        out, lining = k.shell(g, .012)
        add(out, OLIVE, bone=hips)
        add(lining, ROSE, bone=hips)
        add(vm.tube([c[-1] for c in g], .0075, 5), LEATHER, bone=hips)

    # Vest: a front and a back plate, side straps, shoulder straps.
    ys = [.632, .60, .54, .47, .405, .375]
    front, _ = BODY.sheet([-34, -48, -56, -56, -50, -40], [34, 48, 56, 56, 50, 40], ys, .022, .024, 9)
    add(front, IVORY)
    back, _ = BODY.sheet([140, 128, 124, 126, 134], [220, 232, 236, 234, 226], [.63, .58, .50, .42, .37], .018, .020, 7)
    add(back, IRON)
    for y in (.52, .435):
        for s in (-1, 1):
            pts = [BODY.around(s * a, y, .020) for a in range(50, 140, 14)]
            add(vm.ribbon([p for p, _ in pts], [n for _, n in pts], .030, .010), LEATHER)
            add(k.block(.034, .040, .012, .003), BRASS, on(s * 88, y, .024), flat=True)
    for s in (-1, 1):
        q, m = BODY.on(s * .125, .60, .026)
        r, o = BODY.on(s * .120, .60, .022, True)
        pts, nrm = [q, (s * .132, .672, .092), (s * .134, .690, .0), (s * .130, .672, -.090), r], [m, (0, .8, .6), (0, 1, 0), (0, .8, -.6), o]
        add(vm.ribbon(pts, nrm, .056, .016), LEATHER)
    # The recoil cradle the cannon rests in, right of center.
    add(k.block(.150, .185, .030, .012), IRON, tr(-.062, .545, .182), flat=True)
    for x in (-.062 - .052, -.062 + .052):
        add(k.block(.024, .200, .040, .006), BRASS, tr(x, .545, .184), flat=True)
    # Tally card and buoy number on the left of the plate.
    add(digit9(.062, .040, .012), MARK, on(33, .565, .026))
    # Pouches under the plate, with flaps and studs.
    for a in (-44, -14, 16, 46):
        m = on(a, .345, .036)
        add(k.block(.066, .088, .044, .008), LEATHER, m, flat=True)
        add(k.block(.071, .030, .050, .006), OLIVE, m @ tr(0, .032, .001), flat=True)
        add(vm.ellipsoid(.008, .008, .007, 8, 4), BRASS, m @ tr(0, .024, .027))
    # Belt: leather above, team light below, all the way round.
    add(vm.band(.182, .222, .186, .148, 2.6, .024, 22), LEATHER, bone=waist)
    add(vm.band(.148, .183, .190, .152, 2.6, .024, 22), "team", bone=waist, ao=False)
    add(k.block(.074, .060, .024, .008), BRASS, tr(0, .190, .150), bone=waist, flat=True)
    add(k.block(.044, .032, .016, .004), IRON, tr(0, .190, .160), bone=waist, flat=True)
    # Two spare mines clipped to the back of the belt, lights off.
    for s in (-1, 1):
        m = tr(.086 * s, .150, -.176) @ rot(x=-90, z=0) @ rot(y=20 * s)
        mine_shape(b, hips, "torso", m @ scl(.62, .72, .62), None)


def pack(b, torso):
    add = lambda bm, role, local=None, **kw: b.add(bm, role, torso, at="torso", local=local, **kw)
    c = tr(0, .435, -.222)
    add(k.block(.270, .330, .125, .018, (.94, .90)), OLIVE, c, flat=True)
    # Iron carrying frame.
    for s in (-1, 1):
        add(vm.tube([(.140 * s, .250, -.165), (.146 * s, .262, -.290), (.146 * s, .600, -.284), (.128 * s, .628, -.262), (.118 * s, .628, -.165)], .011, 5), IRON)
        # Side canisters: water on her left, a charge cell on her right.
        if s > 0:
            add(vm.cylinder(.042, .042, .190, 10, .012), IVORY, tr(.176, .295, -.215))
            add(vm.cylinder(.022, .022, .030, 10, .004), BRASS, tr(.176, .485, -.215))
        else:
            add(vm.cylinder(.040, .040, .036, 10), IRON, tr(-.176, .280, -.215))
            add(vm.cylinder(.031, .031, .140, 8), CHARGE, tr(-.176, .314, -.215), ao=False)
            for a in range(4):
                q = rot(y=45 + 90 * a) @ Vector((.036, 0, 0))
                add(vm.cylinder(.0055, .0055, .150, 5), IRON, tr(-.176 + q.x, .310, -.215 + q.z))
            add(vm.cylinder(.040, .036, .040, 10), IRON, tr(-.176, .450, -.215))
        for y in (.345, .425):
            add(vm.tube([(.138 * s, y, -.176), (.216 * s, y, -.178), (.224 * s, y, -.215), (.216 * s, y, -.252), (.138 * s, y, -.254)], .008, 4), LEATHER)
    # Team light: a bar across the top edge and round the sides.
    add(k.block(.284, .026, .136, .006), "team", tr(0, .548, -.222), ao=False, flat=True)
    # Radio face, seen either side of the scarf.
    add(k.block(.250, .150, .022, .006), IRON, tr(0, .440, -.288), flat=True)
    for i in range(3):
        add(k.block(.018, .040, .010, .002), "core", tr(.104, .485 - i * .050, -.300), ao=False, flat=True)
    add(vm.cylinder(.018, .015, .016, 8), BRASS, tr(-.108, .485, -.298) @ rot(x=-90))
    add(vm.cylinder(.018, .015, .016, 8), BRASS, tr(-.108, .435, -.298) @ rot(x=-90))
    # Antenna: a sprung base on the pack, the whip on its own pivot.
    a = b.bone("_antenna")
    whip = lambda bm, role, local=None, **kw: b.add(bm, role, a, at="_antenna", local=local, **kw)
    add(vm.cylinder(.030, .024, .040, 10), IRON, tr(.10, .592, -.22))
    coil = [(.013 * math.cos(i * math.pi / 3), .004 + i * .0048, .013 * math.sin(i * math.pi / 3)) for i in range(19)]
    whip(vm.tube(coil, .005, 3), BRASS)
    whip(vm.tube([(0, 0, 0), (0, .22, 0), (0, .44, 0), (0, .655, 0)], .009, 5, [.010, .009, .0075, .006]), "trim")
    for y in (.16, .36):
        whip(vm.cylinder(.014, .014, .018, 8, .003), BRASS, tr(0, y, 0))
    whip(vm.ellipsoid(.033, .033, .033, 12, 8), "tint", tr(0, .672, 0), ao=False)


# ------------------------------------------------------------------ limbs

def leg(b, name, side):
    # Put the bend just above the knee pivots at -.45 so they ride the shin.
    thigh, shin = b.leg(name, -.4499, -.82)
    # The model script folds her knees itself, so nothing here has to keep her
    # ankles above the floor in the kneel: the fit's floor is out of the way.
    b.bones[shin]["floor"] = -LEG
    shin = b.bone("_knee_l" if side > 0 else "_knee_r")
    foot = shin if side > 0 else b.bone("_foot_r")
    knee = vm.split(thigh, shin, -.45, .13)
    rings = [(.06, .086, .090), (-.06, .094, .100), (-.17, .091, .097), (-.24, .084, .090), (-.28, .088, .094), (-.33, .078, .084), (-.37, .083, .088), (-.41, .072, .078),
             (-.45, .072, .076), (-.49, .074, .078), (-.54, .080, .084), (-.60, .076, .080), (-.65, .068, .070)]
    b.add(vm.loft([(y, x, z, 2.2) for y, x, z in rings], 12, cap0=.5, cap1=None), OLIVE, knee, at=name)
    # Boots: the shaft on the shin, the foot on its own ankle.
    ankle = vm.split(shin, foot, -.80, .05) if side < 0 else shin
    k.boot(b, name, ankle, -.90, LEATHER, w=1.0, length=1.0, top=.285, shaft=1.06, segs=14)
    b.add(vm.sphere_patch(.078, -88, 88, 3, 78, 10, 5, ry=.054, rz=.090, center=(0, -.878, .098)), IRON, foot, at=name)
    for y in (-.655, -.735):
        b.add(vm.band(y - .013, y + .013, .080, .086 if y > -.7 else .080, 2.2, .012, 10, cz=-.002), BLACK, shin, at=name)
        b.add(k.block(.026, .032, .014, .003), BRASS, shin, at=name, local=tr(.082 * side, y, 0) @ rot(y=90 * side), flat=True)
    # Knee pads: she kneels all day, so they are the best armor she has.
    pad = k.Skin([(-.36, .080, .086), (-.45, .074, .078), (-.54, .082, .086)], 2.2)
    g, _ = pad.sheet([-34, -56, -62, -56, -34], [34, 56, 62, 56, 34], [-.368, -.405, -.45, -.495, -.532], .014, .016, 9)
    b.add(g, IVORY, vm.split(thigh, shin, -.45, .16), at=name)
    b.add(vm.ellipsoid(.040, .046, .020, 10, 6), OLIVE, vm.split(thigh, shin, -.45, .05), at=name, local=tr(0, -.45, .094))
    for y, bone in ((-.375, thigh), (-.525, shin)):
        b.add(vm.band(y - .010, y + .010, .090, .095, 2.2, .010, 10), LEATHER, bone, at=name)
    if side > 0:  # a sidearm on her left thigh
        m = tr(.108, -.215, .0) @ rot(y=90, x=4)
        b.add(k.block(.080, .150, .040, .008, (1.15, 1)), LEATHER, thigh, at=name, local=m, flat=True)
        b.add(k.block(.036, .070, .028, .006), IRON, thigh, at=name, local=m @ tr(-.022, .098, 0) @ rot(z=14), flat=True)
        for y in (-.17, -.255):
            b.add(vm.band(y - .012, y + .012, .098, .103, 2.2, .010, 10), LEATHER, thigh, at=name)
    else:  # a map pocket on the right
        m = tr(-.094, -.20, .0) @ rot(y=-90)
        b.add(k.block(.110, .130, .030, .007), OLIVE, thigh, at=name, local=m, flat=True)
        b.add(k.block(.116, .040, .036, .006), LEATHER, thigh, at=name, local=m @ tr(0, .050, 0), flat=True)


def grip_frame(b, name, at, up, elbow):
    """Where a fist sits on the cannon: `at` and the grip's `up` in the
    cannon's space, its wrist toward `elbow` (in the arm's space)."""
    into = b.mat(name).inverted() @ b.mat("_gun")
    z = (into.to_3x3() @ Vector(up)).normalized()
    p = into @ Vector(at)
    y = Vector(elbow) - p
    y = (y - z * y.dot(z)).normalized()
    x = y.cross(z)
    return vm.Matrix(((x.x, y.x, z.x, p.x), (x.y, y.y, z.y, p.y), (x.z, y.z, z.z, p.z), (0, 0, 0, 1)))


GRIP_R, UP_R = (0, -.15, .10), (0, 1, .22)
GRIP_L, UP_L = (.05, -.13, .25), (-.32, 1, 0)


def arm(b, name, side):
    """Sleeve, elbow pad, cuff and glove along the arm. The right arm is made
    bent and stays so, since it never lets go of the cannon."""
    if side < 0:
        rule_u = rule_f = elbow_rule = b.bone(name)
        joint = Vector((-.6, 0, -.8)) * .186 + Vector((0, -.209, 0))
        hand = Vector((0, -.405, 0))
    else:
        rule_u, rule_f = b.arm(name, -.28)
        elbow_rule = vm.split(rule_u, rule_f, -.28, .12)
        joint, hand = Vector((0, -.28, 0)), Vector((0, -.55, 0))
    d1, d2 = joint.normalized(), (hand - joint).normalized()

    def along(s):
        """The arm's center line, s meters down from the shoulder, rounded at the elbow."""
        l1 = joint.length
        a, c = joint - d1 * .05, joint + d2 * .05
        if s < l1 - .05:
            return d1 * s
        if s > l1 + .05:
            return joint + d2 * (s - l1)
        t = (s - l1 + .05) / .10
        return a.lerp(joint, t).lerp(joint.lerp(c, t), t)
    prof = ((-.05, .060), (-.025, .084), (.03, .090), (.08, .083), (.12, .086), (.16, .075), (.20, .079), (.24, .070), (.28, .073),
            (.32, .069), (.36, .070), (.43, .062))
    pts = [along(s) if s > 0 else d1 * s for s, _ in prof]
    b.add(vm.tube(pts, .07, 12, [r for _, r in prof]), OLIVE, elbow_rule, at=name)
    # Elbow pad, forearm wrap, cuff.
    outer = (d1 - d2).normalized() if side < 0 else Vector((0, 0, -1))
    m = k.place(joint + outer * .062, outer)
    b.add(vm.ellipsoid(.046, .058, .026, 12, 7), IVORY, elbow_rule, at=name, local=m)
    total = joint.length + (hand - joint).length
    for s0, s1, r, role in ((.345, .425, .072, LEATHER), (.424, .440, .076, BRASS), (.336, .350, .076, BRASS), (total - .115, total - .052, .050, LEATHER)):
        p, q = along(s0), along(s1)
        if role == BRASS:
            b.add(vm.tube([p, q], r, 10), role, rule_f, at=name)
        else:
            b.add(vm.tube([p, p.lerp(q, .08), p.lerp(q, .92), q], r, 10, [r * .92, r, r, r * .92]), role, rule_f, at=name)
    # The glove, closed on its grip.
    f = grip_frame(b, name, GRIP_R if side < 0 else GRIP_L, UP_R if side < 0 else UP_L, joint)
    b.add(k.fist(-side, .024), LEATHER, rule_f, at=name, local=f @ scl(1.12, 1.12, 1.12))
    b.add(k.block(.022, .050, .082, .006), IVORY, rule_f, at=name, local=f @ tr(.060 * side, .012, 0), flat=True)
    # Shoulder: a capped pad with the team light on its rim.
    for j, (rows, role) in enumerate((((80, 52, 24, -6), IVORY if side > 0 else OLIVE), ((12, -10, -30), OLIVE if side > 0 else IVORY))):
        g = []
        for i in range(11):
            a = math.radians(lerp(-105, 105, i / 10))
            r = .112 + .006 * j
            g.append([(side * (math.cos(a) * r * math.cos(math.radians(p)) - .006), .012 - .018 * j + r * .86 * math.sin(math.radians(p)), math.sin(a) * r * math.cos(math.radians(p))) for p in rows])
        out, _ = k.shell(g, .012)
        b.add(out, role, rule_u, at=name)
        b.add(vm.tube([c[-1] for c in g], .007, 5), "team" if j else BRASS, rule_u, at=name, ao=not j)
    if side > 0:
        face = vm.Matrix(((0, 0, 1, 0), (1, 0, 0, 0), (0, 1, 0, 0), (0, 0, 0, 1)))  # outward, its top to the arm's front
        b.add(digit9(.086, .054, .016), MARK, rule_u, at=name, local=tr(.103, .046, 0) @ rot(z=16) @ face)


# ------------------------------------------------------------------ the coil cannon

def cannon(b, torso):
    """Barrel along +Z, sight on top; the butt pad meets her chest at z -.03."""
    gun = b.bone("_gun")
    add = lambda bm, role, local=None, **kw: b.add(bm, role, gun, at="_gun", local=local, **kw)
    box = lambda secs, role, x=0, y=0, cut=.26, **kw: add(k.sweep([(x, y, z) for z, _, _ in secs], (1, 0, 0), [k.chamfered(w, h, min(w, h) * cut) for _, w, h in secs]), role, flat=True, **kw)
    # Butt pad on two recoil rods.
    add(k.block(.118, .158, .034, .010), BLACK, tr(0, 0, -.018), flat=True)
    for y in (-.045, .045):
        add(rod(vm.cylinder(.016, .016, .07, 8), -.005, 0, y), BRASS)
    # Receiver, stepping down to the shroud.
    box(((.035, .100, .130), (.055, .132, .172), (.360, .132, .172), (.420, .118, .146), (.500, .112, .136)), IVORY)
    for z in (.075, .345):
        box(((z - .011, .142, .182), (z + .011, .142, .182)), IRON)
    for s in (-1, 1):
        # Side panel, charge line, ejection port or tallies.
        p = [(.095, -.058), (.325, -.058), (.325, -.006), (.300, .016), (.095, .016)]
        add(vm.slab([(z * -s, y) for z, y in (p if s < 0 else p[::-1])], .012, .003, 1), OLIVE, tr(.066 * s, 0, 0) @ rot(y=90 * s), flat=True)
        add(k.block(.012, .017, .395, .004), CHARGE, tr(.067 * s, .040, .275), ao=False, flat=True)
        for i in range(11):
            row, c = divmod(i, 6)
            add(k.bar(.008, .017, .006), MARK, tr(.073 * s, -.008 - row * .027, .125 + c * .026) @ rot(x=6 if c != 4 else -38))
    # Pistol grip, trigger and guard.
    lean = math.degrees(math.atan2(.22, 1))
    add(k.block(.044, .165, .052, .010), LEATHER, tr(*GRIP_R) @ rot(x=lean), flat=True)
    add(k.block(.052, .018, .062, .005), IRON, tr(0, -.232, .082) @ rot(x=lean), flat=True)
    add(vm.tube([(0, -.082, .200), (0, -.150, .196), (0, -.166, .165), (0, -.160, .118)], .0075, 5), IRON)
    add(k.block(.010, .046, .012, .002), BRASS, tr(0, -.108, .158) @ rot(x=-16), flat=True)
    # Foregrip for the left hand, canted out.
    cant = math.degrees(math.atan2(.32, 1))
    add(vm.cylinder(.024, .022, .170, 8), LEATHER, tr(*GRIP_L) @ rot(z=cant) @ tr(0, -.085, 0))
    add(k.block(.064, .034, .070, .008), IRON, tr(.020, -.072, .25) @ rot(z=cant), flat=True)
    # Power cell under the front of the receiver.
    cell = tr(0, -.135, .405) @ rot(x=-9)
    add(k.block(.082, .165, .092, .012), OLIVE, cell, flat=True)
    add(k.block(.088, .080, .046, .006), CHARGE, cell @ tr(0, -.008, 0), ao=False, flat=True)
    add(k.block(.092, .024, .102, .006), IRON, cell @ tr(0, -.076, 0), flat=True)
    # Rail and scope, its eyepiece at her right eye.
    add(k.block(.044, .024, .400, .005), IRON, tr(.010, .094, .235), flat=True)
    sx, sy = .019, .186
    for z in (.175, .335):
        add(k.block(.030, .070, .034, .006), IRON, tr(.014, .130, z), flat=True)
        add(rod(vm.cylinder(.044, .044, .028, 12), z - .014, sx, sy), BRASS)
    add(rod(vm.lathe([(.030, 0), (.032, .070), (.037, .085), (.037, .290), (.050, .335), (.050, .420)], 12, cap1=False), .120, sx, sy), IRON)
    add(rod(vm.cylinder(.038, .034, .034, 12), .096, sx, sy), BLACK)
    add(rod(vm.cylinder(.044, .044, .008, 12), .534, sx, sy), "core", ao=False)
    add(vm.moved(vm.torus(.047, .007, 14, 5), tr(sx, sy, .545) @ rot(x=90)), "tint", ao=False)
    add(vm.cylinder(.018, .016, .030, 8), BRASS, tr(sx, sy + .034, .250))
    add(vm.cylinder(.018, .016, .030, 8), BRASS, tr(sx + .034, sy, .250) @ rot(z=-90))
    # Finned shroud with a charge line on top, seen from above.
    box(((.480, .112, .136), (.505, .124, .148), (.790, .112, .132), (.815, .094, .110)), IVORY)
    for i in range(4):
        z = .555 + i * .062
        box(((z - .010, .134, .158 - i * .004), (z + .010, .134, .158 - i * .004)), IRON)
    add(k.block(.020, .012, .270, .003), CHARGE, tr(0, .076, .645) @ rot(x=1.6), ao=False, flat=True)
    box(((.822, .108, .124), (.848, .108, .124)), "team", ao=False)
    # Barrel, two rails, six coils between steel collars.
    add(vm.tube([(0, 0, .80), (0, 0, 1.80)], .032, 8), IRON)
    for s in (-1, 1):
        add(k.block(.018, .030, .900, .005), IVORY, tr(.068 * s, 0, 1.325), flat=True)
    for i in range(7):
        z = .885 + i * .142
        box(((z - .016, .150, .098), (z + .016, .150, .098)), STEEL, cut=.30)
        if i < 6:
            add(vm.moved(vm.torus(.054, .027, 12, 5), tr(0, 0, z + .071) @ rot(x=90)), CHARGE, ao=False)
    # Muzzle: a slotted ivory block with a dark bore.
    box(((1.760, .096, .096), (1.785, .150, .132), (1.900, .162, .140), (1.930, .140, .120)), IVORY)
    box(((1.772, .160, .104), (1.796, .160, .104)), BRASS)
    for z in (1.825, 1.866):
        add(k.block(.172, .070, .016, .003), "core", tr(0, 0, z), ao=False, flat=True)
        add(k.block(.080, .150, .016, .003), "core", tr(0, 0, z), ao=False, flat=True)
    add(rod(vm.cylinder(.042, .042, .010, 14), 1.926), BLACK)
    # Bipod: telescoping legs that stand on the floor.
    bi = b.bone("_bipod")
    b.add(k.block(.120, .060, .070, .010), IRON, bi, at="_bipod", local=tr(0, -.010, 0), flat=True)
    for s in (-1, 1):
        m = tr(.040 * s, -.020, 0) @ rot(z=16 * s) @ rot(x=180)
        b.add(vm.tube([(0, 0, 0), (0, .44, 0)], .019, 8), IRON, bi, at="_bipod", local=m)
        b.add(vm.cylinder(.026, .026, .036, 8), BRASS, bi, at="_bipod", local=m @ tr(0, .420, 0))
        b.add(vm.tube([(0, 0, 0), (0, .40, 0)], .012, 6), STEEL, bi, at="_bipod", local=m @ tr(0, .440, 0))
        b.add(vm.ellipsoid(.030, .018, .036, 8, 5), BLACK, bi, at="_bipod", local=m @ tr(0, .838, 0))
    # Power cable from the pack, round her right side, into the receiver.
    o = Vector((-.06, .55, .20))
    pts = [Vector(p) for p in ((-.176, .492, -.215), (-.215, .510, -.170), (-.232, .455, -.080), (-.226, .420, .040), (-.196, .420, .150), (-.150, .455, .235), (-.120, .500, .275))]

    def slack(co):
        t = smoothstep(-.06, .26, co[2])
        return {torso: 1 - t, gun: t}
    b.add(vm.tube(pts, .013, 7), BLACK, slack, at="torso")
    add(vm.cylinder(.022, .020, .034, 10, .004), BRASS, tr(*(pts[-1] - o)) @ rot(z=62))


def mine_shape(b, bone, at, m, light):
    add = lambda bm, role, local=tr(), **kw: b.add(bm, role, bone, at=at, local=m @ local, **kw)
    n = 14 if light else 10
    add(vm.lathe([(.0, -.036), (.112, -.036), (.128, -.022), (.128, -.004), (.098, .020), (.056, .030), (.0, .030)], n), IVORY if light else OLIVE)
    if light:
        add(vm.torus(.118, .010, n, 5), IRON, tr(0, -.012, 0))
    add(vm.cylinder(.052, .046, .018, 10), IRON, tr(0, .024, 0))
    if not light:
        add(vm.ellipsoid(.024, .014, .024, 8, 5), ROSE, tr(0, .042, 0))
        return
    for i in range(3):
        a = 30 + 120 * i
        add(k.block(.046, .022, .060, .006), OLIVE, rot(y=a) @ tr(0, .004, .098) @ rot(x=26), flat=True)
        add(k.block(.030, .014, .040, .004), IRON, rot(y=a) @ tr(0, -.030, .140), flat=True)
    add(vm.ellipsoid(.034, .030, .034, 12, 7), light, tr(0, .046, 0), ao=False)


def build(b: vm.Build):
    hips, torso = b.bone("hips"), b.bone("torso")
    body(b, hips, torso)
    pack(b, torso)
    scarf(b, torso)
    leg(b, "leg_l", 1)
    leg(b, "leg_r", -1)
    arm(b, "arm_l", 1)
    arm(b, "arm_r", -1)
    head(b, torso)
    cannon(b, torso)
    mine_shape(b, b.bone("_mine"), "_mine", tr(), "var:_mine_mat")
