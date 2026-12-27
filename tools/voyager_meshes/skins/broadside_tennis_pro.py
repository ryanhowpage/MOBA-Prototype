"""Tennis Pro (Orbit): Broadside.

Center court whites: a long pleated coat with one orange stripe, a visor cap on
the sealed helmet and wristbands. The cannon is a ball machine with a wide
round mouth and a hopper full of yellow balls, and five tubes of balls stand on
the rack across her back.
"""

import math

import vm
from skinkit import Skin
from skins._court import blend, sheet
from skins._gunnery import SIDES, Put, each_shell, others, shell_x
from skins._spirit import repaint
from vm import Vector, lerp, rot, scl, smoothstep, tr
from voyagers import broadside as bs, o6kit as k

WHITE, SHADE, ORANGE, BALL, INK, GRAY = "FDFBF4", "DDDACF", "F2802A", "DDF03C", "2B2E3A", "8E95A3"
FWD = rot(x=90)
PLEATS = 26


def tennis_ball(put, m, r=.034):
    put(vm.ellipsoid(r, r, r, 10, 7), BALL, m)
    seam = [Vector((math.cos(a) * r * (.86 + .10 * math.cos(2 * a)), math.sin(2 * a) * r * .42, math.sin(a) * r * (.86 + .10 * math.cos(2 * a)))).normalized() * r * 1.02 for a in [2 * math.pi * i / 12 for i in range(13)]]
    put(vm.tube(seam, r * .10, 3), "FFFFFFn", m)


def pleats(s):
    """The long coat: sharp knife pleats from the belt, open in front."""
    b = s.b
    hips = b.bone("hips")
    legs = {1: b.bone("leg_l", "thigh"), -1: b.bone("leg_r", "thigh")}
    swing = {1: b.bone("_coat_l"), -1: b.bone("_coat_r")}
    back = b.bone("_coat_b")
    for side, q in SIDES:
        def rule(co, side=side):
            leg = smoothstep(-.10, -.62, co[1]) * .50
            cloth = smoothstep(.02, -.22, co[1]) * (1 - leg)
            rear = smoothstep(1.7, 2.7, abs(math.atan2(co[0], co[2])))
            return {i: w for i, w in {hips: 1 - leg - cloth, swing[side]: cloth * (1 - rear), back: cloth * rear, legs[side]: leg}.items() if w > 0}
        put = Put(s, "hips", rule)
        n = PLEATS

        def at(i, t, lift=0.0, side=side):
            u = i / n
            phi = lerp(bs.gap(t), math.pi - .01 - .04 * t, u)
            q = t ** .92
            fold = (.030 if i % 2 else -.006) * t ** .8
            rx, rz = .176 + .185 * q + fold + lift, .134 + .195 * q + fold + lift
            return Vector((side * math.sin(phi) * rx, .030 - .650 * t, math.cos(phi) * rz - .015 * t))
        ts = [0, .16, .40, .70, 1]
        g = [[at(i, t) for t in ts] for i in range(n + 1)]
        out, inner = k.shell(g if side > 0 else g[::-1], .010)
        put(out, WHITE)
        put(inner, SHADE)
        # The one orange stripe, and the team's light under it.
        for t0, t1, c in ((.74, .84, ORANGE), (.875, .905, "team")):
            put(sheet([[at(i, t, .004) for t in (t0, t1)] for i in range(n + 1)], .006), c)
        put(vm.tube([at(0, t, .002) for t in ts], .010, 4), ORANGE)


def coat(s):
    put, hips = Put(s, "torso"), Put(s, "hips")
    # A polo placket, two buttons, a wide open collar, the stripe over one shoulder.
    g = [[bs.COAT.on(x, y, .008)[0] for y in (.420, .500, .580, .610)] for x in (-.022, 0, .022)]
    put(sheet(g, .010), SHADE)
    for y in (.460, .530):
        put(vm.ellipsoid(.011, .011, .008, 8, 4), ORANGE, k.place(*bs.COAT.on(0, y, .015)))
    for e in (-1, 1):
        put(vm.slab([(0, .0), (.085, .035), (.105, -.020), (.030, -.085)][::e], .014, .003, 1), WHITE, tr(e * .012, .628, .118) @ rot(x=-16, y=22 * e) @ scl(e, 1, 1), flat_=True)
    for w, c, lift in ((.034, ORANGE, .008), (.007, "team", .012)):
        for bk in (False, True):
            g = [[bs.COAT.on(x + e * w, y, lift, bk)[0] for x, y in ((-.120, .585), (-.050, .470), (.030, .340), (.105, .215), (.140, .110))] for e in (-1, 1)]
            put(sheet(g, .008), c)
    hips(vm.band(.014, .060, .200, .158, 2.4, .020, 24), WHITE)
    hips(vm.band(.026, .046, .206, .164, 2.4, .012, 24), "team")
    for side, q in SIDES:
        # Short sleeves over long ones, wristbands, and a ball tucked in the belt.
        arm = Put(s, "_reach_" + q)
        arm(vm.loft([(.050, .060, .060, 2), (.030, .094, .094, 2), (-.060, .104, .104, 2), (-.150, .108, .108, 2)], 16, cap0=.5, cap1=None), WHITE)
        arm(vm.torus(.108, .010, 16, 4), ORANGE, tr(0, -.142, 0))
        fore = Put(s, "_fore_" + q)
        fore(vm.lathe([(.058, -.165), (.072, -.172), (.076, -.205), (.072, -.238), (.058, -.245)], 14, False, False), WHITE)
        fore(vm.lathe([(.0775, -.192), (.0790, -.205), (.0775, -.218)], 14, False, False), ORANGE)
        leg = Put(s, "leg_" + q)
        leg(vm.band(-.660, -.560, .078, .088, 2.2, .020, 14), WHITE)
        leg(vm.band(-.600, -.584, .081, .091, 2.2, .020, 14), ORANGE)
    for x, z in ((.190, .070), (.176, -.075)):
        tennis_ball(hips, tr(x + .018, -.018, z))


def cap(s):
    """A sun visor: a stiff band, a long peak, the helmet's crown showing."""
    put = Put(s, "head")
    wall = lambda a, y, r=1.0: Vector((math.sin(a) * .148 * r, y, math.cos(a) * .164 * r))
    put(vm.loft([(.085, .150, .166, 2), (.095, .155, .171, 2), (.150, .150, .165, 2), (.160, .142, .157, 2)], 22, cap0=0, cap1=0), WHITE)
    put(vm.loft([(.112, .1555, .1715, 2), (.130, .1535, .1695, 2)], 22, cap0=0, cap1=0), "team")
    put(vm.loft([(.150, .144, .158, 2), (.200, .126, .138, 2), (.236, .082, .090, 2), (.250, 0.02, .02, 2)], 18, cap0=None, cap1=0), WHITE)
    for i in range(6):  # seams over the crown
        a = math.radians(60 * i + 30)
        put(vm.tube([Vector((math.sin(a) * r, y, math.cos(a) * r * 1.09)) for r, y in ((.146, .152), (.127, .200), (.083, .237), (.0, .252))], .0055, 4), ORANGE)
    put(vm.ellipsoid(.016, .010, .016, 8, 5), ORANGE, tr(0, .252, 0))
    g = []
    for i in range(13):
        a = math.radians(lerp(-68, 68, i / 12))
        reach = .150 * math.cos(a * 1.12) ** .7
        g.append([wall(a, .100 - .030 * v ** 1.3, 1) + Vector((math.sin(a) * reach * v * .55, 0, reach * v)) for v in (0, .35, .7, 1)])
    put(sheet(g, .013), ORANGE)
    put(vm.tube([c[-1] for c in g], .009, 5), WHITE)
    # The strap and its bow behind.
    for e in (-1, 1):
        put(vm.slab([(0, 0), (.022, 0), (.034, -.120), (.004, -.112)], .010, .002, 1), WHITE, tr(e * .010, .110, -.176) @ rot(x=10, z=e * 14) @ scl(e, 1, 1), flat_=True)
    put(vm.ellipsoid(.022, .018, .016, 8, 5), ORANGE, tr(0, .112, -.176))


def machine(s):
    put = Put(s, "_gun")
    # The housing: white, rounded, with a stripe, and a wide round mouth.
    sq = lambda *rows: k.sweep([(0, 0, z) for z, _, _ in rows], (1, 0, 0), [k.chamfered(w, h, min(w, h) * .26) for _, w, h in rows])
    put(sq((-.335, .150, .150), (-.300, .215, .205), (.120, .215, .205), (.150, .180, .180)), WHITE, flat_=True)
    put(sq((-.100, .222, .212), (-.045, .222, .212)), ORANGE, flat_=True)
    prof = [(.082, .130), (.086, .330), (.090, .560), (.104, .640), (.132, .720), (.138, .800), (.134, .852), (.092, .852)]
    put(vm.lathe(prof, 20, False, False), WHITE, FWD)
    put(vm.lathe([(.092, .851), (.088, .800), (.080, .700)], 20, False, False), INK, FWD)
    for z, r, c in ((.170, .088, GRAY), (.400, .092, ORANGE), (.600, .099, GRAY), (.845, .128, ORANGE)):
        put(vm.moved(vm.torus(r, .011, 20, 5), FWD), c, tr(0, 0, z))
    # The two throwing wheels, half out of the sides of the barrel.
    for e in (-1, 1):
        put(vm.cylinder(.074, .074, .030, 16, .006), INK, tr(e * .070, -.015, .500))
        put(vm.cylinder(.034, .034, .042, 12, .004), ORANGE, tr(e * .070, -.021, .500))
    # A wire hopper over the breech, heaped with balls.
    top, low = .200, .120
    ring = lambda y, x, z0, z1: [Vector((-x, y, z0)), Vector((x, y, z0)), Vector((x, y, z1)), Vector((-x, y, z1)), Vector((-x, y, z0))]
    for y, x, z0, z1 in ((low, .072, -.285, -.055), (top, .098, -.315, -.025)):
        put(vm.tube(ring(y, x, z0, z1), .0085, 5), GRAY)
    for u in (0, 1, 2, 3):
        for e in (-1, 1):
            put(vm.tube([(e * .072, low, lerp(-.285, -.055, u / 3)), (e * .098, top, lerp(-.315, -.025, u / 3))], .0055, 4), GRAY)
    for x, y, z in ((-.045, .172, -.255), (.040, .170, -.250), (-.040, .170, -.180), (.045, .174, -.170), (-.042, .172, -.100), (.040, .170, -.095), (0, .212, -.215), (.004, .214, -.135)):
        tennis_ball(put, tr(x, y, z) @ rot(x=x * 900, z=z * 700))
    put(k.block(.060, .040, .012, .004), INK, tr(.112, .030, -.200) @ rot(y=90), flat_=True)
    for i in range(3):
        put(vm.ellipsoid(.009, .009, .006, 7, 4), (ORANGE, BALL, WHITE)[i], tr(.120, .030, -.218 + .018 * i) @ rot(y=90))


def tubes(s):
    put = Put(s, "_rack")
    # A courtside bench rail with a clip for each tube.
    put(k.block(.660, .034, .034, .008), WHITE, tr(0, .080, .030), flat_=True)
    put(k.block(.660, .034, .034, .008), WHITE, tr(0, -.080, .030), flat_=True)
    put(k.block(.660, .020, .096, .005), ORANGE, tr(0, -.172, -.010), flat_=True)
    put(k.block(.600, .012, .012, .003), "team", tr(0, -.172, -.062), flat_=True)
    for x in (-.300, .300):
        put(k.block(.030, .260, .030, .006), GRAY, tr(x, -.040, .030), flat_=True)
    for i in range(5):
        for y in (-.080, .080):
            put(vm.torus(.054, .007, 12, 4), GRAY, tr(shell_x(i), y, 0))

    def draw(p, m):
        p(vm.lathe([(.044, -.158), (.049, -.152), (.049, -.128), (.045, -.124)], 14, True, False), ORANGE, m)
        for y in (-.084, -.010, .064):
            tennis_ball(p, m @ tr(0, y, 0) @ rot(x=y * 800, z=40), .0385)
        for a in (40, 160, 280):  # a clear tube: only its edges show
            p(vm.tube([m @ (rot(y=a) @ Vector((0, y, .046))) for y in (-.128, .112)], .0045, 4), "FFFFFFn")
        p(vm.lathe([(.046, .108), (.050, .114), (.050, .134), (.040, .142), (0, .143)], 14, False, True), WHITE, m)
    each_shell(s, draw)


def build(b):
    s = Skin(b, __file__)
    keep = {0, 1, 2, 6, 7, 8, 36, 46, 57, 93, 100, 101, 102, 106, 113, 114, 115, 121, 138, 139, 140, 142, 143, 144, 148, 151, 152, 153, 154, 155, 156, 157, 159, 160,
            192, 193, 194, 195, 196, 197, 202, 203, 204, 205, 207}
    s.body(drop=others(keep, 233), change=repaint({
        0: WHITE, 6: WHITE, 1: WHITE, 7: WHITE, 2: ORANGE, 8: ORANGE, 36: WHITE, 57: ORANGE, 93: "F3F0E6", 106: "F3F0E6", (100, 102): WHITE, (113, 115): WHITE,
        138: GRAY, 139: GRAY, 140: INK, 142: GRAY, 143: GRAY, 144: INK, 152: INK, 153: WHITE, 154: ORANGE, 155: GRAY, 156: ORANGE, 157: ORANGE, 159: GRAY, 160: GRAY,
        192: WHITE, 194: ORANGE, 197: INK, 202: ORANGE, 203: WHITE, 204: ORANGE, 205: WHITE, 207: INK}))
    pleats(s)
    coat(s)
    cap(s)
    machine(s)
    tubes(s)
