"""Lodestar, The Fixed Star (Enchanter, Halcyon): a lighthouse given a body.

Made by Opus 5.6 (Dec 2026): a tall machine in white enamel over a dark steel
frame. Her chest is a lamp housing with a compass set in the front and a
ribbed lighthouse lens in the back; her collar is a lamp gallery with a brass
rail, open at the front, and the four-pointed star turns in it where a head
would be, inside a graduated bearing ring lit in the team color. Compass
needles stand on her shoulders. A gold tabard carries a strip of night sky
with a route of stars that lights up with her hand. The right hand holds the
starlight, the left a navigator's globe, and a plumb line hangs at her hip.
"""

import math

import bmesh
import vm
from vm import Vector, lerp, rot, scl, smoothstep, tr
from voyagers import o6kit as k

PAINT = "rgb:FFFFFF+ink"
MATTE = "rgb:FFFFFF"
BRASS = "rgb:FFC352+metal"
BRASS_INK = "rgb:FFC352+metal+ink"
STAR = "var:_star_mat"
HAND = "var:_hand_mat"


def flat(h):
    c = tuple(k.srgb(h))
    return lambda co: c


WHITE, NAVY, STEEL = flat("ECEAE2"), flat("22384F"), flat("39434E")
CLOTH, LINING, SKY, PALE, GLASS = flat("FFC04E"), flat("8A5E26"), flat("172A44"), flat("FFE6A6"), flat("A9D3DF")

CHEST = k.Skin([(.815, .142, .104), (.790, .176, .120), (.745, .208, .136), (.68, .222, .149), (.60, .215, .153), (.50, .190, .143), (.41, .163, .126), (.34, .146, .114)], 2.35)
PELVIS = k.Skin([(.150, .150, .118), (.10, .166, .128), (.02, .172, .130), (-.06, .150, .118), (-.12, .108, .098)], 2.4)


def half(s, tip, w, d, tail):
    """One side (s = 1 or -1) of a faceted needle along +Y: a tip, a widest
    point and a tail, ridged front and back. Every face has its own corners."""
    bm = bmesh.new()
    t, r, e = Vector((0, tip, 0)), Vector((0, -tail, 0)), Vector((s * w, 0, 0))
    for z in (d, -d):
        m = Vector((0, 0, z))
        for tri in ((t, e, m), (m, e, r)):
            f = bm.faces.new([bm.verts.new(p) for p in tri])
            f.normal_update()
            if f.normal.z * z < 0:
                f.normal_flip()
    return bm


def star4(b, bone, at, local, size, waist, depth, light, dark, dark_color=None, ao=False):
    """A flat compass star of four needles, each half lit and half dark."""
    for i in range(4):
        m = local @ rot(z=90 * i)
        b.add(half(1, size, waist, depth, 0), light, bone, at=at, local=m, ao=ao)
        b.add(half(-1, size, waist, depth, 0), dark, bone, at=at, local=m, ao=ao, color=dark_color)


# ------------------------------------------------------------------ star, ring

def head(b):
    h, star, halo = b.bone("head"), b.bone("_star"), b.bone("_halo")
    # The star: long needles, half light and half pale gold, short ones between.
    for i in range(4):
        m = rot(z=90 * i)
        b.add(half(1, .285, .062, .046, 0), STAR, star, at="_star", local=m, ao=False)
        b.add(half(-1, .285, .062, .046, 0), MATTE, star, at="_star", local=m, ao=False, color=PALE)
        for s in (1, -1):
            b.add(half(s, .150, .036, .030, 0), STAR if s > 0 else MATTE, star, at="_star", local=rot(z=45 + 90 * i), ao=False, color=None if s > 0 else PALE)
    for z in (1, -1):
        b.add(vm.torus(.062, .0085, 24, 6), BRASS, star, at="_star", local=tr(0, 0, .036 * z) @ rot(x=90))
    b.add(vm.ellipsoid(.055, .055, .056, 16, 10), "core", star, at="_star", ao=False)

    # The bearing ring: a team light in a brass rim with marks round it.
    c = tr(0, .08, -.06)
    b.add(vm.torus(.256, .0125, 40, 6), "team", halo, at="head", local=c @ rot(x=90), ao=False)
    b.add(vm.moved(vm.torus(.294, .0105, 40, 5), scl(1, 1.7, 1)), BRASS_INK, halo, at="head", local=c @ rot(x=90))
    for i in range(24):
        if i in (11, 12, 13):
            continue
        big = i % 6 == 0
        m = c @ rot(z=-15 * i)
        if big:
            top = i == 0
            b.add(k.shard([(0, .105 if top else .055, 0), (.026, 0, 0), (-.026, 0, 0), (0, -.022, 0), (0, 0, .016), (0, 0, -.016)], .0006), BRASS_INK, halo, at="head", local=m @ tr(0, .300, 0), flat=True)
        else:
            b.add(k.bar(.007, .024 if i % 2 else .034, .020), BRASS, halo, at="head", local=m @ tr(0, .306, 0), flat=True)
    # Two arms carry the ring from the gallery.
    for s in (-1, 1):
        b.add(vm.tube([(.118 * s, -.10, -.05), (.185 * s, -.065, -.058), (.232 * s, -.005, -.062), (.270 * s, .078, -.062)], .010, 6, [.013, .011, .010, .010]), BRASS, h, at="head")
        b.add(vm.cylinder(.024, .024, .046, 12, .004), BRASS_INK, h, at="head", local=tr(.276 * s, .08, -.083) @ rot(x=90))


# ------------------------------------------------------------------ body

def body(b, hips, torso):
    waist = vm.split(torso, hips, .235, .16)
    # Steel spine column with ribs, open between chest and hips.
    b.add(vm.loft([(.14, .128, .102, 2.2), (.24, .114, .092, 2.2), (.38, .122, .098, 2.2)], 16, cap0=None, cap1=None), PAINT, waist, at="torso", color=STEEL)
    for i, y in enumerate((.190, .222, .254, .286, .318)):
        r = (.132, .127, .125, .127, .132)[i]
        b.add(vm.moved(vm.torus(r, .0125, 16, 5), scl(1, 1, .82)), BRASS if i % 2 else MATTE, waist, at="torso", local=tr(0, y, 0), color=None if i % 2 else NAVY)

    # Lamp housing: the enamel chest, its rolled brass hem and plate seams.
    b.add(CHEST.mesh(28, cap0=None, cap1=None), PAINT, torso, at="torso", color=WHITE)
    ring = lambda y, lift=0.0: [CHEST.around(a, y, lift)[0] for a in range(0, 360, 15)]
    b.add(k.sweep(ring(.345, .002), (0, 1, 0), k.ring_pts(.014, .011, 5), True), BRASS_INK, torso, at="torso")
    for s in (-1, 1):
        for pts in (((58, .575), (54, .49), (46, .42), (40, .355)), ((122, .575), (126, .49), (134, .42), (140, .355))):
            b.add(vm.tube([CHEST.around(s * a, y, .001)[0] for a, y in pts], .0042, 4), MATTE, torso, at="torso", color=STEEL)
        # Vent slots on the flanks.
        for i in range(3):
            p, n = CHEST.around(90 * s, .515 - .036 * i, .001)
            b.add(k.bar(.074 - .010 * i, .012, .010), MATTE, torso, at="torso", local=k.place(p, n), color=NAVY, flat=True)
        for a, y in ((24, .385), (156, .385)):
            p, n = CHEST.around(s * a, y, .001)
            b.add(vm.ellipsoid(.0085, .0085, .006, 8, 4), BRASS, torso, at="torso", local=k.place(p, n))
    # A pointed gorget plate front and back, edged in brass.
    ys, ang = [.806, .765, .715, .672, .640], [50, 45, 33, 18, 3]
    for mid in (0, 180):
        plate, _ = CHEST.sheet([mid - a for a in ang], [mid + a for a in ang], ys, .011, .014, 11)
        b.add(plate, PAINT, torso, at="torso", color=WHITE)
        edge = [CHEST.around(mid - a, y, .011)[0] for a, y in zip(ang, ys)] + [CHEST.around(mid + a, y, .011)[0] for a, y in reversed(list(zip(ang, ys)))]
        b.add(vm.tube(edge, .0070, 5), BRASS, torso, at="torso")
        p, n = CHEST.around(mid, .725, .012)
        star4(b, torso, "torso", k.place(p, n), .044, .011, .008, BRASS, MATTE, NAVY)
    # Team light all round, between brass rails.
    b.add(k.sweep(ring(.610, .004), (0, 1, 0), [(.018, -.008), (.018, .008), (-.018, .008), (-.018, -.008)], True), "team", torso, at="torso", ao=False)
    for y in (.586, .634):
        b.add(k.sweep(ring(y, .004), (0, 1, 0), k.ring_pts(.0065, .0085, 4), True), BRASS, torso, at="torso")

    # The compass in her chest.
    p, n = CHEST.on(0, .495, .0)
    c = k.place(p, n)
    q = c @ rot(x=90)
    b.add(vm.lathe([(.072, -.02), (.092, -.02), (.096, .006), (.090, .018), (.080, .020), (.074, .010)], 22, False, False), BRASS_INK, torso, at="torso", local=q)
    b.add(vm.cylinder(.077, .077, .010, 24), MATTE, torso, at="torso", local=q @ tr(0, .000, 0), color=SKY, ao=False)
    star4(b, torso, "torso", c @ tr(0, 0, .010) @ rot(z=45), .040, .010, .006, BRASS, MATTE, WHITE)
    star4(b, torso, "torso", c @ tr(0, 0, .011), .066, .015, .010, HAND, MATTE, PALE)
    for i in range(8):
        a = math.radians(22.5 + 45 * i)
        b.add(k.bar(.005, .012, .005), BRASS, torso, at="torso", local=c @ tr(.067 * math.sin(a), .067 * math.cos(a), .011) @ rot(z=-22.5 - 45 * i), flat=True)

    # The lighthouse lens in her back: stepped glass rings round a lamp.
    p, n = CHEST.on(0, .490, .0, True)
    c = k.place(p, n)
    q = c @ rot(x=90)
    b.add(vm.lathe([(.098, -.03), (.118, -.03), (.122, .004), (.114, .020), (.102, .020), (.098, .006)], 24, False, False), BRASS_INK, torso, at="torso", local=q)
    b.add(vm.lathe([(.100, .004), (.082, .018), (.080, .008), (.062, .026), (.060, .014), (.042, .032), (.040, .016)], 20, False, False), MATTE, torso, at="torso", local=q, color=GLASS, ao=False)
    b.add(vm.ellipsoid(.038, .038, .030, 14, 8), HAND, torso, at="torso", local=c @ tr(0, 0, .016), ao=False)
    for i in range(4):
        b.add(k.bar(.008, .064, .012), BRASS, torso, at="torso", local=c @ rot(z=45 + 90 * i) @ tr(0, .072, .024), flat=True)

    # Gallery: a brass lip, the dark well the star turns in, a rail behind.
    b.add(vm.lathe([(.142, .000), (.158, .006), (.160, .020), (.146, .028), (.130, .020), (.112, -.040), (.060, -.085), (.0, -.09)], 24, False, True), MATTE, torso, at="torso", local=tr(0, .812, 0) @ scl(1, 1, .78), color=lambda co: tuple(k.srgb("FFC352" if co.y > .0 and abs(Vector((co.x, co.z)).length) > .125 else "14202E")), ao=False)
    post = lambda a, y, r: Vector((math.sin(a) * r, y, math.cos(a) * r * .80 - .004))
    angs = [math.radians(x) for x in range(52, 309, 64)]
    for a in angs:
        b.add(vm.tube([post(a, .830, .150), post(a, .872, .160), post(a, .915, .172)], .0065, 4, [.010, .007, .007]), BRASS, torso, at="torso")
    arc = [math.radians(lerp(46, 314, i / 16)) for i in range(17)]
    b.add(vm.tube([post(a, .916, .172) for a in arc], .0095, 6), BRASS_INK, torso, at="torso")
    b.add(vm.tube([post(a, .872, .160) for a in arc[::2]], .0055, 4), BRASS, torso, at="torso")
    for a in (arc[0], arc[-1]):
        b.add(vm.ellipsoid(.017, .017, .017, 10, 6), BRASS, torso, at="torso", local=tr(*post(a, .918, .172)))

    # Compass needles on the shoulders, gold to the north and navy to the south.
    for s in (-1, 1):
        m = tr(.236 * s, .800, -.050) @ rot(z=-27 * s)
        north = [(0, .345, 0), (.046, .035, 0), (-.046, .035, 0), (0, .035, .026), (0, .035, -.026), (.020, 0, 0), (-.020, 0, 0)]
        b.add(k.shard(north, .0008), PAINT, torso, at="torso", local=m, color=flat("FFCE66"), flat=True)
        b.add(half(s, .285, .043, .0285, .02), MATTE, torso, at="torso", local=m @ tr(0, .036, 0), color=PALE)
        south = [(0, -.13, 0), (.034, -.02, 0), (-.034, -.02, 0), (0, -.02, .022), (0, -.02, -.022), (.020, .01, 0), (-.020, .01, 0)]
        b.add(k.shard(south, .003), PAINT, torso, at="torso", local=m, color=NAVY, flat=True)
        b.add(vm.cylinder(.030, .030, .068, 14, .005), BRASS_INK, torso, at="torso", local=m @ tr(0, .012, -.034) @ rot(x=90))
        for z in (.036, -.036):
            b.add(vm.ellipsoid(.017, .017, .010, 10, 5), HAND, torso, at="torso", local=m @ tr(0, .012, z), ao=False)


def hip_plates(b, hips, thighs):
    b.add(PELVIS.mesh(18, cap0=.15, cap1=.12), PAINT, hips, at="hips", color=STEEL)
    ring = lambda y, lift: [PELVIS.around(a, y, lift)[0] for a in range(0, 360, 15)]
    b.add(k.sweep(ring(.130, .012), (0, 1, 0), k.chamfered(.052, .030, .008), True), PAINT, hips, at="hips", color=WHITE, flat=True)
    for y in (.104, .157):
        b.add(k.sweep(ring(y, .016), (0, 1, 0), k.ring_pts(.0065, .010, 4), True), BRASS, hips, at="hips")
    # Two enamel petals a side, the lower one under the upper.
    for s in (-1, 1):
        th = thighs[0 if s > 0 else 1]

        def rule(co, th=th):
            w = smoothstep(.06, -.20, co[1]) * .6
            return {hips: 1 - w, th: w}
        for j, (y0, y1, lift, a0, a1) in enumerate(((.100, -.270, .016, 48, 132), (.105, -.185, .032, 42, 138))):
            g, edge = [], []
            for i in range(9):
                u = i / 8
                a, deep = lerp(a0, a1, u), 1 - abs(2 * u - 1) ** 1.15
                col = []
                for t in (0, .33, .67, 1):
                    y = lerp(y0, lerp(-.05 if j == 0 else .01, y1, deep), t)
                    p, n = PELVIS.around(s * a, max(y, .0), lift + (.040 if j == 0 else .036) * t)
                    col.append((p.x, y, p.z))
                g.append(col)
                edge.append(Vector(col[-1]))
            out, inside = k.shell(g, .009)
            b.add(out, PAINT, rule, at="hips", color=WHITE if j else NAVY)
            b.add(inside, MATTE, rule, at="hips", color=STEEL)
            b.add(vm.tube(edge, .0075, 5), BRASS, rule, at="hips")


# ------------------------------------------------------------------ tabard

def tabard(b, name, zs, hips, thighs):
    pv = b.bone(name)

    def rule(co):
        w = smoothstep(.04, -.38, co[1]) * .72
        left = smoothstep(-.12, .12, co[0])
        return {pv: 1 - w, thighs[0]: w * left, thighs[1]: w * (1 - left)}

    def surf(u, t, off=0.0):
        """u from -1 to 1 across, t from 0 (belt) to 1 (hem point)."""
        wide = lerp(.118, .168, t ** .8)
        y = .148 - t * (.62 + .075 * (1 - abs(u) ** 1.3))
        fold = math.cos(u * 7.5) * .012 * t
        z = .150 + .030 * t ** .7 - .030 * u * u + fold + off
        return Vector((u * wide, y, zs * z))

    n = 13
    us = [-1 + 2 * i / (n - 1) for i in range(n)]
    ts = [j / 7 for j in range(8)]
    out, back = k.shell([[surf(u, t) for t in ts] for u in us], .009)
    b.add(out, PAINT, rule, at="hips", color=CLOTH)
    b.add(back, MATTE, rule, at="hips", color=LINING)
    # The strip of night sky down the middle, piped in brass.
    m = .56
    sky, _ = k.shell([[surf(u * m, t * .93 + .01, .005) for t in ts] for u in us[::2]], .006)
    b.add(sky, MATTE, rule, at="hips", color=SKY)
    for s in (-1, 1):
        b.add(vm.tube([surf(s * m, t * .93 + .01, .006) for t in ts], .0052, 4), BRASS, rule, at="hips")
        b.add(vm.tube([surf(s * .985, t, .001) for t in ts], .0065, 4), MATTE, rule, at="hips", color=NAVY)
        # Bearing marks along the gold border.
        for i in range(7):
            p = surf(s * .77, .17 + .115 * i, .002)
            b.add(k.bar(.040 if i % 3 == 0 else .022, .0065, .006), MATTE, rule, at="hips", local=tr(*p), color=LINING, flat=True)
    b.add(vm.tube([surf(u * m, .94, .006) for u in us[::2]], .0052, 4), BRASS, rule, at="hips")
    b.add(vm.tube([surf(u, 1.0, .0) for u in us], .0085, 5), BRASS, rule, at="hips")
    # The route: a line from star to star that lights with her hand.
    route = [(.20, .15), (-.26, .30), (.10, .45), (-.16, .60), (.24, .72), (0, .87)]
    pts = [surf(u, t, .010) for u, t in route]
    for p, q in zip(pts, pts[1:]):
        b.add(vm.tube([p.lerp(q, .16), p.lerp(q, .5), p.lerp(q, .84)], .0040, 4), HAND, rule, at="hips", ao=False)
    for i, p in enumerate(pts):
        r = .036 if i == 5 else .021
        for a in range(4):
            for s in (1, -1):
                b.add(half(s, r, r * .26, .006, 0), HAND, rule, at="hips", local=tr(*p) @ rot(z=90 * a), ao=False)
    # A brass weight on the point.
    b.add(k.crystal(.050, .016, 6, 0, 0), BRASS_INK, rule, at="hips", local=tr(*surf(0, 1.0)) @ rot(x=90), flat=True)
    # Brass clasps that hang it from the belt.
    for u in (-.72, .72):
        b.add(k.block(.034, .050, .016, .004), BRASS_INK, hips, at="hips", local=tr(*(surf(u, .02, .008))), flat=True)


def plumb(b):
    """A plumb line at the left hip: a ring, a cord and a brass bob."""
    p = b.bone("_plumb")
    b.add(vm.torus(.019, .005, 12, 5), BRASS, p, at="_plumb", local=tr(.022, 0, 0) @ rot(x=90))
    x = .062
    b.add(vm.tube([(.024, -.014, 0), (.052, -.035, 0), (x, -.10, 0), (x, -.185, 0)], .0042, 5), MATTE, p, at="_plumb", color=NAVY)
    b.add(vm.lathe([(.0, 0), (.011, .0), (.012, -.018), (.024, -.024), (.027, -.045), (.018, -.080), (.003, -.112), (0, -.113)], 12, False, False), BRASS_INK, p, at="_plumb", local=tr(x, -.183, 0))
    b.add(vm.torus(.0265, .004, 12, 4), MATTE, p, at="_plumb", local=tr(x, -.226, 0), color=NAVY)


# ------------------------------------------------------------------ limbs

def leg(b, name, s):
    thigh, shin = b.leg(name, -.50, -.93)
    knee = vm.split(thigh, shin, -.50, .10)
    b.add(vm.loft([(.03, .064, .066, 2), (-.10, .060, .062, 2), (-.30, .048, .050, 2), (-.44, .043, .046, 2), (-.50, .044, .048, 2), (-.60, .042, .046, 2)], 10, cap0=.3, cap1=None), PAINT, knee, at=name, color=STEEL)
    b.add(vm.loft([(-.05, .078, .084, 2.3), (-.09, .082, .090, 2.3), (-.20, .077, .086, 2.3), (-.32, .066, .074, 2.3), (-.405, .061, .067, 2.3)], 16, cap0=None, cap1=None), PAINT, thigh, at=name, color=WHITE)
    b.add(vm.band(-.418, -.396, .064, .070, 2.3, .012, 18), BRASS, thigh, at=name)
    b.add(vm.tube([(s * .083, -.08, 0), (s * .080, -.19, 0), (s * .069, -.31, 0), (s * .063, -.39, 0)], .0045, 4), MATTE, thigh, at=name, color=STEEL)
    # Knee: brass hinge drums and an enamel cap cut like a star point.
    for e in (-1, 1):
        b.add(vm.cylinder(.036, .032, .020, 12, .003), BRASS_INK, shin, at=name, local=tr(.040 * e, -.50, 0) @ rot(z=-90 * e))
        b.add(vm.ellipsoid(.012, .012, .012, 8, 5), MATTE, shin, at=name, local=tr(.060 * e, -.50, 0), color=NAVY)
    cap = [(0, .078), (.026, .026), (.044, 0), (.026, -.030), (0, -.090), (-.026, -.030), (-.044, 0), (-.026, .026)]
    b.add(k.shard(k.slate(cap, .026, -.012, (0, 0, .038), .6), .003), BRASS_INK, shin, at=name, local=tr(0, -.505, .058) @ rot(x=-3), flat=True)
    # Greave: full at the calf, narrow at the ankle, a ridge down the front.
    g = [(-.575, .062, .068, 2.3), (-.62, .069, .078, 2.3, 0, -.004), (-.69, .070, .080, 2.3, 0, -.006), (-.78, .058, .064, 2.3, 0, -.004), (-.855, .050, .054, 2.3)]
    b.add(vm.loft(g, 16, cap0=None, cap1=None), PAINT, shin, at=name, color=WHITE)
    b.add(vm.band(-.586, -.564, .066, .072, 2.3, .012, 18), BRASS, shin, at=name)
    ridge = [(0, -.60, .076), (0, -.69, .077), (0, -.78, .063), (0, -.84, .055)]
    b.add(vm.tube(ridge, .007, 5, [.003, .009, .008, .004]), BRASS, shin, at=name)
    # Boot: navy, with a brass ankle ring and toe cap.
    b.add(vm.band(-.866, -.842, .056, .060, 2.2, .014, 18), BRASS_INK, shin, at=name)
    b.add(vm.loft([(-.980, .054, .112, 2.6, 0, .036), (-.955, .058, .114, 2.5, 0, .034), (-.925, .055, .092, 2.3, 0, .022), (-.890, .049, .064, 2.2, 0, .006), (-.850, .047, .051, 2.2)], 16, cap0=0, cap1=None), PAINT, shin, at=name, color=NAVY)
    b.add(vm.loft([(-1.0, .057, .118, 2.8, 0, .038), (-.976, .061, .121, 2.8, 0, .038)], 18, cap0=0, cap1=0), PAINT, shin, at=name, color=STEEL)
    b.add(vm.sphere_patch(.060, -86, 86, 3, 82, 10, 4, ry=.042, rz=.066, center=(0, -.978, .092)), BRASS_INK, shin, at=name)
    # A little heel vane, like the tail of a needle.
    b.add(k.shard([(0, -.86, -.050), (0, -.955, -.078), (0, -.905, -.118), (.010, -.91, -.066), (-.010, -.91, -.066)], .002), BRASS_INK, shin, at=name, flat=True)


def cup(side, r):
    """A machine hand hanging down over a ball of radius r at the origin,
    fingers round it, the wrist up. side 1 left, -1 right."""
    parts, tips = [vm.loft([(r * 1.62, .024, .030, 2.2), (r * 1.34, .034, .044, 2.4), (r * 1.02, .036, .046, 2.4)], 10, cap0=0, cap1=.2)], []
    for deg, ln, w in ((-54, 104, .0125), (-18, 118, .0135), (18, 116, .0135), (54, 100, .0125), (178, 92, .0150)):
        a = math.radians(deg)
        p = []
        for i in range(5):
            f = math.radians(lerp(30, ln, i / 4))
            q = r + w * .9
            p.append(Vector((side * math.cos(a) * math.sin(f) * q, math.cos(f) * q, math.sin(a) * math.sin(f) * q)))
        parts.append(vm.tube(p[:4], w, 6, [w, w * 1.05, w, w * 1.02]))
        tips.append(vm.tube(p[3:], w, 6, [w * 1.12, w * .62]))
    return vm.merge(*parts), vm.merge(*tips)


def arm(b, name, hand, s):
    upper, fore = b.arm(name, -.32)
    elbow = vm.split(upper, fore, -.32, .08)
    b.add(vm.ellipsoid(.064, .064, .064, 10, 6), PAINT, upper, at=name, color=STEEL)
    b.add(vm.loft([(-.03, .042, .042, 2), (-.20, .036, .036, 2), (-.32, .034, .036, 2), (-.44, .034, .034, 2), (-.61, .029, .030, 2)], 10, cap0=None, cap1=None), PAINT, elbow, at=name, color=STEEL)
    # Pauldron: two enamel petals with brass edges.
    for r, y, tilt, dx in ((.096, -.034, -30, .020), (.094, .008, -14, .006)):
        m = tr(dx * s, y, 0) @ rot(z=tilt * s)
        b.add(vm.sphere_patch(r, -180, 180, 2, 88, 16, 4, ry=.072, rz=r * 1.08), PAINT, upper, at=name, local=m, color=WHITE)
        b.add(vm.moved(vm.torus(r, .0080, 16, 4), scl(1, 1, 1.08)), BRASS, upper, at=name, local=m)
    b.add(vm.loft([(-.085, .050, .052, 2.2), (-.12, .055, .058, 2.2), (-.19, .052, .054, 2.2), (-.262, .046, .048, 2.2)], 16, cap0=None, cap1=None), PAINT, upper, at=name, color=WHITE)
    b.add(vm.band(-.272, -.252, .049, .051, 2.2, .010, 16), BRASS, upper, at=name)
    for e in (-1, 1):
        b.add(vm.cylinder(.029, .026, .018, 10, 0), BRASS_INK, fore, at=name, local=tr(.030 * e, -.32, 0) @ rot(z=-90 * e))
    # Gauntlet: a bell open to the elbow, with a needle along the outside.
    g = [(-.372, .064, .068, 2.2), (-.40, .062, .066, 2.2), (-.47, .054, .057, 2.2), (-.545, .043, .045, 2.2), (-.575, .042, .044, 2.2)]
    b.add(vm.loft(g, 16, cap0=None, cap1=None), PAINT, fore, at=name, color=WHITE)
    b.add(vm.lathe([(.060, -.374), (.036, -.40)], 16, False, False), MATTE, fore, at=name, color=NAVY)
    b.add(vm.torus(.0655, .0075, 16, 4), BRASS, fore, at=name, local=tr(0, -.374, 0) @ scl(1, 1, 1.05))
    b.add(vm.band(-.592, -.562, .047, .049, 2.2, .014, 16), BRASS_INK, fore, at=name)
    b.add(k.shard([(s * .058, -.305, 0), (s * .066, -.40, .018), (s * .066, -.40, -.018), (s * .084, -.405, 0), (s * .045, -.55, 0), (s * .050, -.40, 0)], .002), BRASS_INK, fore, at=name, flat=True)
    for z in (1, -1):
        b.add(vm.tube([(s * .020, -.40, .064 * z), (s * .018, -.47, .055 * z), (s * .014, -.55, .044 * z)], .0045, 4), HAND if s < 0 else MATTE, fore, at=name, color=None if s < 0 else STEEL, ao=False)
    # Hands: the starlight in the right, a navigator's globe in the left.
    h = b.bone(hand)
    r = .066 if s < 0 else .056
    m = tr(0, -.045, 0)
    palm, tips = cup(s, r)
    b.add(palm, PAINT, h, at=hand, local=m, color=NAVY)
    b.add(tips, BRASS, h, at=hand, local=m)
    b.add(vm.torus(.033, .0065, 14, 5), BRASS, h, at=hand, local=tr(0, r * 1.5 - .045, 0))
    if s < 0:
        b.add(vm.ellipsoid(r, r, r, 14, 9), HAND, h, at=hand, local=m, ao=False)
    else:
        t = m @ rot(z=23)
        b.add(vm.ellipsoid(r, r, r, 14, 9), MATTE, h, at=hand, local=t, color=flat("2F5C86"))
        b.add(vm.torus(r, .0045, 16, 4), BRASS, h, at=hand, local=t)
        b.add(vm.torus(r, .0040, 16, 4), BRASS, h, at=hand, local=t @ rot(x=90))
        for y in (1, -1):
            b.add(vm.ellipsoid(.009, .012, .009, 8, 5), BRASS, h, at=hand, local=t @ tr(0, r * y, 0))


def build(b: vm.Build):
    hips, torso = b.bone("hips"), b.bone("torso")
    thighs = (b.leg("leg_l", -.50, -.93)[0], b.leg("leg_r", -.50, -.93)[0])
    body(b, hips, torso)
    hip_plates(b, hips, thighs)
    tabard(b, "_tabard_f", 1, hips, thighs)
    tabard(b, "_tabard_b", -1, hips, thighs)
    plumb(b)
    leg(b, "leg_l", 1)
    leg(b, "leg_r", -1)
    arm(b, "arm_l", "hand_l", 1)
    arm(b, "arm_r", "hand_r", -1)
    head(b)
