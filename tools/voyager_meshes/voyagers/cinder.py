"""Cinder, Assassin (The Solar Tribe): a courier who came in too steep and
never cooled down.

Made by Opus 5.6 (Dec 2026): a lean runner in a black ribbed heat suit under
a copper heat shield. The shield is laid in overlapping tiles, charred along
their leading edges, with the heat showing through every gap and a white-hot
heart at the breastbone. A swept re-entry helmet with a slanted visor slit, a
crest and pale side vanes; layered shoulder tiles; a heat blade on a dark rail
along each forearm; sharp greaves over running boots whose heels are thruster
bells; a crest of ember shards down her spine; and the courier in her: a sealed
message capsule on the back of the belt over the two burnt tails of a sash.
"""

import math

import numpy as np
import vm
from vm import Vector, lerp, rot, smoothstep, tr
from voyagers import o6kit as k

SUIT = "hull+ink"  # her paint, darkened per vertex (see dark())
PAINT = "rgb:FFFFFF+ink"  # everything with its own colors
STEEL = "rgb:4A4543+metal+ink"
SEAM, BLADE, HOT, HEEL = "var:_seam_mat", "var:_blade_mat", "var:_visor_mat", "var:_heel_mat"
COPPER, ASH, CHAR = "C2703A", "E2D7C4", "2A211D"

BODY = k.Skin([(.735, .062, .060), (.70, .120, .086), (.66, .176, .108), (.60, .190, .122), (.53, .186, .134), (.46, .176, .134),
               (.38, .154, .116), (.30, .140, .102), (.23, .142, .102), (.16, .158, .110), (.08, .170, .116)], 2.4)
THIGH = k.Skin([(.05, .086, .094), (-.08, .090, .097), (-.20, .083, .090), (-.32, .071, .078), (-.44, .062, .067), (-.50, .060, .064)], 2.2)
SHIN = k.Skin([(-.46, .060, .066), (-.54, .062, .072), (-.64, .060, .072), (-.74, .050, .058), (-.84, .041, .046), (-.90, .040, .046)], 2.2)
SHOE = -.98  # the floor in a leg's space


# ------------------------------------------------------------------ paint

def solid(hexa):
    c = tuple(k.srgb(hexa))
    return lambda co: c


def soot(co, f=30.0):
    """Smooth blotches, 0..1."""
    x, y, z = co
    return .5 + .25 * (math.sin(x * f + 1.3 * math.sin(y * f * .7)) + math.sin(y * f * 1.3 + 1.7 * math.sin(z * f * .9 + x * 9)))


def charred(y_burnt, y_clean, paint=COPPER, low=.22):
    """A paint burnt toward `y_burnt`."""
    clean, burnt = k.srgb(paint), k.srgb(CHAR)

    def fn(co):
        t = smoothstep(y_burnt, y_clean, co[1] + (soot(co) - .5) * .5 * (y_clean - y_burnt))
        return tuple(burnt + (clean - burnt) * lerp(low, 1.0, t))
    return fn


def dark(co):
    """The heat suit: her hull paint, dimmed."""
    return (.44, .41, .42)


# ------------------------------------------------------------------ shapes

def tile(skin, a0, a1, y0, y1, lift=.016, thick=.014, skew=0.0, nu=4, nv=3, edge=.007, pinch=0.0):
    """A heat-shield tile on a body between two angles and two heights, its
    border let down into a bevel. `skew` raises it with the angle from the
    front (chevrons); `pinch` narrows its lower end."""
    us = [0, .05] + [lerp(.05, .95, i / nu) for i in range(1, nu)] + [.95, 1]
    vs = [0, .07] + [lerp(.07, .93, j / nv) for j in range(1, nv)] + [.93, 1]
    g, mid = [], (a0 + a1) / 2
    for i, u in enumerate(us):
        col = []
        for j, v in enumerate(vs):
            a = lerp(a0, a1, u)
            a = lerp(a, mid, pinch * (1 - v))
            rim = i in (0, len(us) - 1) or j in (0, len(vs) - 1)
            col.append(skin.around(a, lerp(y0, y1, v) + skew * abs(a) / 90, lift - (edge if rim else 0))[0])
        g.append(col)
    return k.shell(g, thick)[0]


def under(skin, a0, a1, ys, lift, cols=11, skew=0.0):
    """The lit layer under the tiles: only its gaps show."""
    g = []
    for i in range(cols):
        u, col = i / (cols - 1), []
        for j, y in enumerate(ys):
            a = lerp(a0[j], a1[j], u) if isinstance(a0, list) else lerp(a0, a1, u)
            col.append(skin.around(a, y + skew * abs(a) / 90, lift)[0])
        g.append(col)
    return k.shell(g, .003)[0]


def dome(side, y, rx, ry, rz, p0, p1, spread, point=0.0, lift=0.0, cols=9, rows=5):
    """A shoulder tile: part of an ellipsoid facing outward, from pitch p0
    down to p1, its lower edge drawn to a point by `point` degrees."""
    g = []
    for i in range(cols):
        u = lerp(-1, 1, i / (cols - 1))
        a = math.radians(u * spread)
        col = []
        for j in range(rows):
            v = j / (rows - 1)
            low = p1 - point * (1 - abs(u)) ** 1.2
            q = math.radians(lerp(p0, low, v))
            rim = i in (0, cols - 1) or j in (0, rows - 1)
            r = 1.0 + (lift - (.05 if rim else 0))
            col.append((side * math.cos(a) * math.cos(q) * rx * r, y + math.sin(q) * ry * r, math.sin(a) * math.cos(q) * rz * r))
        g.append(col)
    return k.shell(g, .013)[0]


def ember(length, width, thick, lean=.25):
    """A knapped shard along +Y: a ridge down each face, swept toward -Z."""
    pts, secs = [], []
    for t, w in ((0, .62), (.22, 1.0), (.60, .72), (.86, .36), (1.0, .05)):
        pts.append((0, length * t, -lean * length * t * t))
        w2, d = width * w * .5, thick * (.35 + .65 * w) * .5
        secs.append([(w2, 0), (.15 * w2, d), (-w2, 0), (.15 * w2, -d)])
    return k.sweep(pts, (0, 0, 1), secs)


# ------------------------------------------------------------------ body

def body(b, hips, torso, legs):
    waist = vm.split(torso, hips, .17, .24)
    # Hard parts on the waist turn halfway between hips and torso as one piece:
    # the split would stretch them when she tucks (E) or arches (R).
    belt = lambda co: {torso: .5, hips: .5}
    b.add(vm.loft([(-.115, .115, .085, 2.4), (-.05, .172, .118, 2.5), (.04, .180, .122, 2.5), (.12, .166, .114, 2.4)], 22, cap0=.3, cap1=None), SUIT, hips, at="hips", color=dark)
    b.add(BODY.mesh(24, cap0=.2), SUIT, waist, at="torso", color=dark)

    # The shield: rows of chevron tiles over a lit layer.
    skew = .085
    b.add(under(BODY, [-53, -55, -56, -55, -45, -41], [53, 55, 56, 55, 45, 41], [.225, .30, .38, .46, .54, .603], .006, 13, skew), SEAM, torso, at="torso", ao=False)
    rows = [(.222, .292, 56, 60), (.306, .378, 60, 62), (.392, .494, 62, 60), (.508, .610, 58, 44)]
    for y0, y1, low, high in rows:
        chest = y0 > .38
        for s in (-1, 1):
            b.add(tile(BODY, 3.4 * s, (low + high) / 2 * s, y0, y1, .021 if chest else .017, .016, skew, 5, 3), PAINT, torso, at="torso",
                  color=charred(y0 - .012, y0 + (y1 - y0) * .85))
    # Collarbone tiles, pale from the heat that ran off them.
    for s in (-1, 1):
        b.add(tile(BODY, 5 * s, 62 * s, .628, .682, .016, .014, .030, 5, 2), PAINT, torso, at="torso", color=charred(.615, .668, ASH))
    # Her heart: a cut white-hot stone in a dark claw.
    p, n = BODY.on(0, .500, .020)
    f = k.place(p, n)
    b.add(k.shard(k.slate([(0, .052), (-.030, .006), (0, -.056), (.030, .006)], .010, -.008, None, .80), .004), PAINT, torso, at="torso",
          local=f, color=solid(CHAR), flat=True)
    b.add(k.shard(k.slate([(0, .036), (-.018, .005), (0, -.040), (.018, .005)], .012, 0, (0, 0, .021), .6), 0), HOT, torso, at="torso",
          local=f, ao=False, flat=True)
    # Collar: two tall tiles open at the throat, high at the back.
    for s in (-1, 1):
        g = []
        for i in range(8):
            a = math.radians(lerp(24, 172, i / 7)) * s
            back = (1 - math.cos(a)) / 2
            g.append([(math.sin(a) * (.118 + .012 * h), .672 + .012 * back + (.030 + .058 * back) * h, math.cos(a) * (.092 + .016 * h) - .010 * back) for h in (0, .12, .55, .9, 1.0)])
        b.add(k.shell(g, .012)[0], PAINT, torso, at="torso", color=charred(.640, .700))
    b.add(vm.loft([(.66, .072, .068, 2), (.72, .060, .062, 2), (.79, .058, .062, 2)], 14, cap0=None, cap1=None), SUIT, torso, at="torso", color=dark)
    for y in (.725, .745):
        b.add(vm.torus(.062, .006, 14, 4), PAINT, torso, at="torso", local=tr(0, y, 0), color=solid(CHAR))

    # Back shield: tiles each side of the spine, vertebrae under the fin.
    b.add(under(BODY, [124, 121, 119, 122, 127], [236, 239, 241, 238, 233], [.236, .32, .42, .52, .632], .005, 11), SEAM, torso, at="torso", ao=False)
    for y0, y1, a in ((.232, .318, 116), (.332, .420, 112), (.434, .522, 112), (.536, .672, 118)):
        for s in (-1, 1):
            b.add(tile(BODY, 169 * s, a * s, y0, y1, .017, .015, 0, 4, 2), PAINT, torso, at="torso", color=charred(y0 - .01, y1))
    for i in range(5):
        y = .66 - i * .1
        q = BODY.on(0, max(y, .23), 0, True)[0]
        z1 = -.13 - i * .025
        b.add(k.block(.050 - i * .003, .058, max(q.z - z1, .02) + .040, .010, (.7, .8)), STEEL, torso, at="torso",
              local=tr(0, y - .008, (q.z + z1) / 2 + .012), flat=True)

    # Belt: team light all the way round between dark rails, a buckle.
    b.add(vm.band(.150, .192, .180, .132, 2.4, .022, 26), "team", belt, at="torso", ao=False)
    for y0, y1 in ((.132, .152), (.190, .208)):
        b.add(vm.band(y0, y1, .184, .136, 2.4, .026, 26), STEEL, belt, at="torso")
    b.add(k.plate([(-.036, -.030), (0, -.046), (.036, -.030), (.044, .020), (0, .034), (-.044, .020)], .020, .005), STEEL, belt, at="torso",
          local=tr(0, .170, .140), flat=True)
    b.add(k.shard(k.slate([(0, .017), (-.018, .004), (0, -.024), (.018, .004)], .008, 0, None, .6), 0), PAINT, belt, at="torso", local=tr(0, .168, .150),
          color=solid(ASH), flat=True)
    # Hip tiles: a front fall and two swept tassets a side.
    hip = k.Skin([(.14, .172, .124), (.04, .184, .130), (-.06, .186, .134), (-.16, .182, .134)], 2.4)
    b.add(tile(hip, -25, 25, -.115, .110, .012, .013, 0, 5, 4, pinch=.70), PAINT, hips, at="hips", color=charred(-.11, .07))
    for s, thigh in ((1, legs[0]), (-1, legs[1])):
        ride = lambda co, t=thigh: {hips: 1 - .75 * smoothstep(.02, -.14, co[1]), t: .75 * smoothstep(.02, -.14, co[1])}
        for a0, a1, y0, y1, l in ((31, 86, -.155, .105, .015), (76, 134, -.120, .108, .024)):
            b.add(tile(hip, a0 * s, a1 * s, y0, y1, l, .013, 0, 4, 4, pinch=.45), PAINT, ride, at="hips", color=charred(y0 - .01, y0 + .19))


def courier(b, hips, legs):
    """The capsule she carries and the burnt sash tied under it."""
    m = tr(.004, .118, -.172) @ rot(z=-11) @ rot(z=90)
    b.add(vm.lathe([(.034, -.130), (.043, -.120), (.043, .120), (.034, .130)], 12), PAINT, hips, at="hips", local=m,
          color=lambda co: tuple(k.srgb(ASH) * lerp(.86, 1, soot(co, 40))), ao=False)
    for y, h, r in ((-.148, .030, .047), (.118, .030, .047), (-.058, .012, .046), (.046, .012, .046)):
        b.add(vm.cylinder(r, r, h, 12, .004), STEEL, hips, at="hips", local=m @ tr(0, y, 0))
    b.add(vm.cylinder(.016, .013, .012, 10, .003), SEAM, hips, at="hips", local=m @ tr(0, 0, -.038) @ rot(x=-90), ao=False)
    for s, name, thigh, length in ((1, "_sash_l", legs[0], .50), (-1, "_sash_r", legs[1], .40)):
        p = b.bone(name)
        rows, hem = [], []
        for i in range(8):
            u = lerp(-1, 1, i / 7)
            end = length * (1 - .16 * (i % 2) - .10 * (1 - u * s) + (.03 if i in (2, 5) else 0))
            col = []
            for j in range(9):
                t = j / 8
                w = lerp(.036, .088, t ** .8)
                fold = math.sin(u * 5.2 + s) * .020 * t ** .7 + math.sin(t * 5 + s) * .008
                col.append((u * w + s * (.018 + .050 * t), .004 - end * t, -.012 - .115 * t ** 1.3 + fold))
            rows.append(col)
            hem.append(Vector(col[-1]) + Vector((0, -.002, -.004)))
        out, lining = k.shell(rows, .009)
        ash, burnt, hot = k.srgb(ASH), k.srgb(CHAR), k.srgb("B4481C")

        def cloth(co, L=length):
            t = -co[1] / L + (soot(co, 38) - .5) * .28
            c = ash + (hot - ash) * smoothstep(.50, .66, t)
            return tuple(c + (burnt - c) * smoothstep(.62, .80, t))

        def swing(co, p=p, thigh=thigh, L=length):
            w = .55 * smoothstep(-.12, -L, co[1])
            return {p: 1 - w, thigh: w}
        b.add(out, PAINT, swing, at=name, color=cloth)
        b.add(lining, PAINT, swing, at=name, color=cloth)
        b.add(vm.tube(hem, .0048, 4), SEAM, swing, at=name, ao=False)


# ------------------------------------------------------------------ limbs

def leg(b, name, side):
    thigh, shin = b.leg(name, -.47, -.90)
    knee = vm.split(thigh, shin, -.47, .13)
    b.add(vm.loft([(r[0], r[1], r[2], 2.2) for r in THIGH.rings[:-1]] + [(r[0], r[1], r[2], 2.2, 0, -.006) for r in SHIN.rings[1:]], 14, cap0=.4, cap1=None),
          SUIT, knee, at=name, color=dark)
    out = 90 * side
    b.add(tile(THIGH, out - 118 * side, out + 22 * side, -.395, -.135, .013, .012, 0, 6, 4), PAINT, thigh, at=name, color=charred(-.40, -.22))
    b.add(vm.band(-.405, -.385, .076, .083, 2.2, .010, 14), STEEL, thigh, at=name)
    # Greave: sharp at the knee, a lit split down the middle.
    b.add(under(SHIN, -16, 16, [-.83, -.70, -.60, -.52], .008, 4), SEAM, shin, at=name, ao=False)
    for s in (-1, 1):
        b.add(tile(SHIN, 6 * s, 104 * s, -.845, -.515, .017, .014, -.030, 4, 5), PAINT, shin, at=name, color=charred(-.86, -.62))
    b.add(k.shard([(0, .105, .012), (-.034, .030, .006), (.034, .030, .006), (-.042, -.022, 0), (.042, -.022, 0), (0, -.070, .010), (0, .012, .048), (0, -.030, .046),
                   (-.036, 0, -.030), (.036, 0, -.030)], .005), PAINT, shin, at=name, local=tr(0, -.470, .064),
          color=charred(-.10, -.01, ASH), flat=True)
    # A swept vane on the calf.
    b.add(k.plate([(-.050, .030), (-.050, -.150), (-.075, -.120), (-.120, .035), (-.128, .095)], .016, .005), PAINT, shin, at=name,
          local=tr(0, -.640, 0) @ rot(y=-90), color=charred(-.14, .06), flat=True)
    # Running boot: plates over the instep down to a pointed toe.
    path = [(0, -.865, -.004), (0, -.905, .018), (0, -.935, .060), (0, -.946, .108), (0, -.955, .150), (0, -.962, .176)]
    size = [(.096, .098), (.098, .098), (.096, .080), (.094, .062), (.074, .044), (.030, .024)]
    b.add(k.sweep(path, (1, 0, 0), [k.chamfered(w, h, min(w, h) * .30) for w, h in size]), SUIT, shin, at=name, flat=True, color=dark)
    for z, w, y, tilt in ((.060, .108, -.905, 34), (.098, .104, -.922, 22), (.134, .088, -.934, 16)):
        b.add(k.block(w, .024, .052, .008, (.72, .9)), PAINT, shin, at=name, local=tr(0, y, z) @ rot(x=tilt), color=charred(-.03, .02), flat=True)
    sole = [(-.036, .010), (.036, .010), (.050, .070), (.050, .120), (.030, .170), (0, .186), (-.030, .170), (-.050, .120), (-.050, .070)]
    b.add(k.plate(sole, .022, .005), PAINT, shin, at=name, local=tr(0, SHOE + .011, 0) @ rot(x=90) @ vm.scl(1, 1, -1), color=solid(CHAR), flat=True)
    b.add(vm.band(-.880, -.852, .058, .062, 2.2, .014, 14), STEEL, shin, at=name)
    # Heel: a thruster bell with its throat lit.
    m = tr(0, -.888, -.052) @ rot(x=38)
    b.add(vm.lathe([(.026, .040), (.040, .028), (.032, -.004), (.034, -.022), (.052, -.078), (.046, -.078), (.030, -.030)], 14, cap1=False), STEEL, shin, at=name, local=m)
    b.add(vm.lathe([(.041, -.070), (.034, -.040), (.012, -.030)], 12, cap0=False), HEEL, shin, at=name, local=m, ao=False)
    b.add(vm.loft([(-.060, .026, .026, 2), (-.092, .016, .016, 2), (-.118, .003, .003, 2)], 8, cap0=0, cap1=0), HEEL, shin, at=name, local=m, ao=False)


def arm(b, name, hand, blade, side):
    upper, fore = b.arm(name, -.29)
    elbow = vm.split(upper, fore, -.29, .12)
    b.add(vm.loft([(.055, .044, .046, 2.1), (.030, .066, .068, 2.1), (-.03, .068, .072, 2.1), (-.10, .060, .064, 2.1), (-.20, .052, .055, 2.1), (-.29, .049, .052, 2.1),
                   (-.36, .054, .056, 2.1), (-.45, .048, .050, 2.1), (-.55, .037, .040, 2.1), (-.585, .036, .040, 2.1)], 12, cap0=.5, cap1=None), SUIT, elbow, at=name, color=dark)
    for y in (-.262, -.290, -.318):
        b.add(vm.torus(.053, .008, 12, 4), SUIT, elbow, at=name, local=tr(0, y, 0), color=dark)
    # Shoulder: three tiles stepping down over a lit gap.
    lay = ((.018, .100, .090, .104, 84, 4, 88, 14, .03), (-.038, .096, .080, .100, 36, -16, 80, 20, 0), (-.088, .088, .070, .090, 28, -24, 68, 26, 0))
    b.add(vm.ellipsoid(.066, .080, .068, 12, 8), SEAM, upper, at=name, local=tr(.020 * side, -.010, 0), ao=False)
    for i, (y, rx, ry, rz, p0, p1, spread, point, l) in enumerate(lay):
        b.add(dome(side, y, rx, ry, rz, p0, p1, spread, point, l), PAINT, upper, at=name, color=charred(y - .05, y + .03, ASH if i == 0 else COPPER))
    # Team light over the top tile, front to back.
    arc = [(side * .046, .018 + .096 * math.cos(a), .110 * math.sin(a)) for a in [math.radians(lerp(-62, 62, i / 8)) for i in range(9)]]
    b.add(vm.tube(arc, .0085, 5), "team", upper, at=name, ao=False)
    # A tile on the outside of the upper arm.
    us = k.Skin([(-.08, .062, .066), (-.14, .057, .061), (-.20, .052, .055), (-.26, .050, .053)], 2.1)
    b.add(tile(us, 24 * side, 156 * side, -.245, -.115, .012, .012, 0, 5, 2), PAINT, upper, at=name, color=charred(-.25, -.17))
    if side > 0:
        # Her courier's mark: two chevrons.
        for i in range(2):
            pts = []
            for x in (-1, -.5, 0, .5, 1):
                q, a = math.radians(27 - i * 12 + 9 * abs(x)), math.radians(17 * x)
                pts.append((.1045 * math.cos(a) * math.cos(q), .018 + .094 * math.sin(q), .1085 * math.sin(a) * math.cos(q)))
            b.add(vm.tube(pts, .0062, 5), "rgb:B4481C", upper, at=name)
    # Bracer: two tiles round the forearm and the blade's rail.
    fs = k.Skin([(-.32, .052, .054), (-.36, .054, .056), (-.45, .048, .050), (-.55, .037, .040)], 2.1)
    for s in (-1, 1):
        b.add(tile(fs, 14 * s, 166 * s, -.548, -.345, .014, .012, 0, 5, 3), PAINT, fore, at=name, color=charred(-.56, -.42))
    b.add(vm.band(-.572, -.548, .050, .053, 2.1, .012, 12), STEEL, fore, at=name)
    b.add(k.fist(-side, .018), SUIT, fore, at=name, local=tr(.004 * side, -.622, 0) @ vm.scl(.86, .92, .88), color=dark)
    b.add(k.block(.020, .050, .074, .006), PAINT, fore, at=name, local=tr(.048 * side, -.604, 0), color=charred(-.04, .02), flat=True)
    # The heat blade (its own pivot): a dark spine, a lit body, a white edge.
    p = b.bone(blade)
    ys = [.085, .030, -.060, -.170, -.280, -.370, -.440]
    back = [.004, .002, .002, .004, .012, .026, .050]
    wide = [.020, .052, .066, .064, .052, .032, .004]
    mid = [(0, y, z + w * .5) for y, z, w in zip(ys, back, wide)]
    b.add(k.sweep(mid, (0, 0, 1), [[(w * .5, 0), (0, .011), (-w * .5, .005), (-w * .5, -.005), (0, -.011)] for w in wide]), BLADE, p, at=blade, ao=False, flat=True)
    b.add(vm.tube([(0, y, z + w) for y, z, w in zip(ys, back, wide)], .0055, 5, [.003, .0055, .0055, .0055, .005, .004, .002]), HOT, p, at=blade, ao=False)
    b.add(k.sweep([(0, y, z - .004) for y, z in zip(ys[:-1], back)], (0, 0, 1), [k.chamfered(d, t, .005) for d, t in
          ((.020, .024), (.026, .030), (.026, .028), (.022, .024), (.016, .018), (.006, .008))]), STEEL, p, at=blade, flat=True)
    for y in (.045, -.050, -.135):
        b.add(k.block(.042, .024, .044, .006), STEEL, p, at=blade, local=tr(0, y, .008), flat=True)


def fin(b):
    """The ember crest: three shards to a pivot, dark at the root."""
    for i in range(5):
        name = "_fin[%d]" % i
        f = b.bone(name)
        size = 1 - i * .11
        for a, l in ((0, .37), (30, .24), (-30, .24)):
            m = tr(0, -.010, 0) @ rot(x=-34) @ rot(z=-a)
            b.add(ember(l * size, .082 * size * (1 if a == 0 else .72), .042 * size), BLADE, f, at=name, local=m, ao=False, flat=True)
            if a == 0:
                b.add(ember(l * size * .52, .100 * size, .060 * size, .13), PAINT, f, at=name, local=m @ tr(0, -.004, .004), color=k.fade(CHAR, "7A3214", .04, l * size * .5, 1), flat=True)


# ------------------------------------------------------------------ helmet

def _shell(p):
    q = k.mirror(p)
    d = k.ell(q, (0, .012, -.018), (.118, .134, .152))
    d = k.su(d, k.cap(q, (0, .045, -.09), (0, .092, -.245), .088, .026), .07)
    d = k.su(d, k.ell(q, (0, -.080, .062), (.066, .052, .078)), .05)
    d = k.su(d, k.cap(q, (0, -.100, .108), (0, -.122, .140), .026, .012), .03)
    d = k.su(d, k.cap(q, (0, .050, .136), (.100, .070, .056), .012, .010), .034)
    return k.su(d, k.cap(q, (.040, -.052, .128), (.112, -.014, .020), .016, .016), .024)


VIEW = (0, 0, -.02)  # the point the helmet is sculpted from


def _brow(u, lift):
    """The visor's line over the uncut helmet: u -1..1 from her right to left,
    level at the nose and rising to the temples."""
    return k.on_field(_shell, VIEW, 58 * u, 1.0 + 12.0 * abs(u) ** 1.3, lift, .4)[0]


CUT = [tuple(_brow(i / 5, .004)) for i in range(6)]


def _slot(q):
    d = np.full(len(q), 1.0)
    for i, (p0, p1) in enumerate(zip(CUT, CUT[1:])):
        d = np.minimum(d, k.cap(q, p0, p1, .022 - .0022 * i, .022 - .0022 * (i + 1)))
    return d


def _helmet(p):
    return k.ss(_shell(p), _slot(k.mirror(p)), .006)


def _helmet_paint(p):
    q = k.mirror(p)
    x, y, z = q.T
    n = np.sin(x * 34 + 2 * np.sin(y * 22)) * .5 + np.sin(y * 60 + z * 26) * .3
    # Burnt from the face back, in streaks.
    burn = k.step(.085, -.075, z + .035 * n + .10 * np.maximum(y - .03, 0))
    c = k.mix(np.tile(k.srgb(CHAR), (len(p), 1)), k.srgb(COPPER), .10 + .90 * burn)
    # An ash stripe each side of the crest, and the cut round the visor black.
    c = k.mix(c, k.srgb(ASH), k.step(.004, -.002, np.abs(x - .052) - .012) * k.step(.05, .08, y) * k.step(.10, .02, z + .03 * n))
    return np.where((_slot(q) < .004)[:, None], k.srgb("120D0B"), c)


def helmet(b):
    h = b.bone("head")
    pit = [-78, -62, -50, -42, -35, -29, -23, -17, -12, -8, -5, -2, 1, 4, 7, 10, 13, 16, 19, 22, 26, 32, 40, 50, 62, 76]
    b.add(k.sculpt(_helmet, VIEW, k.dense_front(32, 14), pit, .36), PAINT, h, at="head", color=k.paint(_helmet_paint))

    def on(x_deg, y_deg, lift):
        return k.on_field(_shell, VIEW, x_deg, y_deg, lift, .4)[0]
    # The visor: one slanted white-hot slit.
    pts, secs = [], []
    for i in range(13):
        u = lerp(-1, 1, i / 12)
        pts.append(_brow(u * .97, -.008))
        w = .0125 * (1 - .60 * abs(u) ** 2)
        secs.append([(w, 0), (w * .4, .006), (-w * .4, .006), (-w, 0), (-w * .4, -.006), (w * .4, -.006)])
    b.add(k.sweep(pts, (0, 1, 0), secs), HOT, h, at="head", ao=False)
    # Breather slits on each cheek, lit from inside.
    for s in (-1, 1):
        for i in range(3):
            a, y = (17 + i * 9) * s, -27 + i * 3.5
            b.add(vm.tube([on(a, y - 5, .001), on(a + 2 * s, y, .0025), on(a + 4 * s, y + 5, .001)], .0042, 4), SEAM, h, at="head", ao=False)
        # Pale side vanes swept back past the helmet.
        v = [(.050, -.036), (.062, .010), (-.030, .046), (-.215, .098), (-.120, .012), (-.040, -.040)]
        b.add(k.plate(v if s > 0 else v, .016, .005), PAINT, h, at="head", local=tr(.118 * s, .002, -.040) @ rot(y=9 * s) @ rot(y=-90), flat=True,
              color=lambda co: tuple(k.srgb(ASH) * lerp(.28, 1, smoothstep(.070, -.06, co[0] + .03 * soot(co, 44)))))
        b.add(vm.cylinder(.030, .024, .018, 12, .004), STEEL, h, at="head", local=tr(.120 * s, -.004, -.012) @ rot(z=-90 * s))
        b.add(vm.cylinder(.013, .010, .008, 8), SEAM, h, at="head", local=tr(.137 * s, -.004, -.012) @ rot(z=-90 * s), ao=False)
    # Crest: a dark blade over the crown with a strip of team light.
    top = [on(0, a, -.006) for a in (38, 55, 72, 90, 108, 125, 140, 152)]
    rise = [.001, .008, .013, .016, .019, .024, .031, .040]
    out = [(q.z, q.y) for q in top] + [(q.z - .8 * r, q.y + r) for q, r in list(zip(top, rise))[::-1]]
    b.add(k.plate(out, .022, .005), PAINT, h, at="head", local=rot(y=-90), color=solid("2B2220"), flat=True)
    b.add(vm.tube([(0, q.y + r + .002, q.z - .8 * r) for q, r in list(zip(top, rise))[1:]], .0065, 5), "team", h, at="head", ao=False)


def build(b: vm.Build):
    hips, torso = b.bone("hips"), b.bone("torso")
    legs = b.leg("leg_l", -.47, -.90)[0], b.leg("leg_r", -.47, -.90)[0]
    body(b, hips, torso, legs)
    courier(b, hips, legs)
    for name, s in (("leg_l", 1), ("leg_r", -1)):
        leg(b, name, s)
    arm(b, "arm_l", "hand_l", "_blades[0]", 1)
    arm(b, "arm_r", "hand_r", "_blades[1]", -1)
    fin(b)
    helmet(b)
