"""Soft Serve (Dock): Infall, melting since Tuesday.

Her lower body is a long twist of vanilla and strawberry cream in a waffle
cone, the helmet is dipped in cherry chocolate, two wafer rolls stand for the
air tanks and sprinkles ride in a disc of caramel.
"""

import math
import random

import vm
from skinkit import Skin
from skins import _diver as diver
from skins import _night as night
from skins import _sea_life as sea
from skins._court import slim
from vm import Vector, lerp, rot, smoothstep, tr
from voyagers import infall as own
from voyagers import o6kit as k

VANILLA, BERRY, CHOC, CHOC_DK, CARAMEL = "FFF0D2", "F6B7A8", "5A2420", "3A1614", "D98A2E"
WAFFLE, WAFFLE_DK = "E0A860", "B87434"
SPRINKLES = ("FFFFFF", "FFCB3A", "8ED8C0", "F58A3A", "B48AE8")
CONE = .50


def sprinkle(ln):
    r = ln * .20
    return vm.tube([(0, -ln * .5, 0), (0, -ln * .36, 0), (0, ln * .36, 0), (0, ln * .5, 0)], r, 6, [r * .45, r, r, r * .45])


def twist(s):
    """The ice, six fat ropes of it twisted together, down into the cone."""
    pen, rnd = diver.tail(s), random.Random(4)
    van, ber = sea.rgb(VANILLA), sea.rgb(BERRY)
    turn = 8.4
    bm, paint = vm.bmesh.new(), sea.Paint()
    rows, segs, grid = 36, 48, []
    for j in range(rows + 1):
        t = -.02 + (CONE + .06) * j / rows
        ring = []
        for i in range(segs):
            a = math.tau * i / segs
            u = a + t * turn
            lobe = abs(math.sin(u * 3))
            grow = 1.02 + .16 * lobe ** .7
            col = van if math.sin(u * 3) > 0 else ber
            col = tuple(x * lerp(.80, 1.0, lobe ** .5) for x in col)
            ring.append(paint.vert(bm, diver.round_(max(t, 0), a, .014, grow) + Vector((0, -min(t, 0) * .965, 0)), col))
        grid.append(ring)
    for a, b in zip(grid, grid[1:]):
        for i in range(segs):
            m = (i + 1) % segs
            bm.faces.new((a[i], a[m], b[m], b[i]))
    vm.bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    pen.add(bm, paint)
    # The waffle cone: a thick lip, and ridges running both ways.
    ts = [CONE - .02 + (1.0 - CONE + .02) * j / 11 for j in range(12)]
    pen.add(k.sweep([own.centre(t) for t in ts], (1, 0, 0), [k.ring_pts(own.girth(t) * 1.16 + .010, (own.girth(t) * 1.16 + .010) * .88, 22) for t in ts]), WAFFLE)
    lip = [diver.round_(CONE - .02, math.tau * i / 26, .016, 1.16) for i in range(26)]
    pen.add(vm.tube(lip + lip[:1], .014, 7), WAFFLE_DK)
    for q in (1, -1):
        for i in range(7):
            pts = [diver.round_(t, q * t * 9.0 + math.tau * i / 7, .012, 1.16) for t in [lerp(CONE, .985, j / 12) for j in range(13)]]
            pen.add(vm.tube(pts, .004, 4, [lerp(.0062, .0028, j / 12) for j in range(13)]), WAFFLE_DK + "n")
    for i in range(46):         # sprinkles stuck in the ice
        t, a = rnd.uniform(.03, CONE - .05), rnd.uniform(0, math.tau)
        lobe = abs(math.sin((a + t * turn) * 3))
        p = diver.round_(t, a, .017, 1.02 + .16 * lobe ** .7)
        m = own.centre(t)
        pen.add(sprinkle(.030), rnd.choice(SPRINKLES) + "n", k.place(p, (p.x - m.x, .1, p.z - m.z)) @ rot(z=rnd.uniform(0, 180)))


def dipped(s):
    """The helmet: cream, dipped in cherry chocolate, with a cherry on top."""
    h, rnd = s.on("head"), random.Random(9)

    def edge(yaw):
        away = abs((yaw + 180) % 360 - 180)
        run = max(0.0, math.sin(math.radians(yaw * 7 + 40))) ** 2 * (16 + 9 * math.sin(math.radians(yaw * 3)))
        return lerp(24, -4, smoothstep(44, 74, away)) - run * smoothstep(36, 62, away)

    def at(u, v):
        yaw = 360 * u
        return diver.dome(yaw, lerp(89, edge(yaw), v), .006 + .010 * smoothstep(.55, .95, v) * (1 - smoothstep(.96, 1.0, v)))[0]
    out, lin = diver.poured(at, 84, 12, .010)
    h.add(out, CHOC + "m")
    rim = [at(i / 84, .975) for i in range(84)]
    h.add(vm.tube(rim + rim[:1], .0095, 6), CHOC + "m")
    for i in range(26):
        yaw, pitch = rnd.uniform(0, 360), rnd.uniform(34, 82)
        p, n = diver.dome(yaw, pitch, .010)
        h.add(sprinkle(.030), rnd.choice(SPRINKLES) + "n", k.place(p, n) @ rot(z=rnd.uniform(0, 180)))
    h.add(vm.lathe([(.0, .234), (.052, .236), (.066, .250), (.050, .266), (.030, .276), (.0, .282)], 18), "FFF7E6", tr(0, 0, -.010))
    h.add(vm.ellipsoid(.036, .034, .036, 14, 9), "C8303Am", tr(0, .302, -.010))
    h.add(vm.tube([(0, .328, -.010), (.012, .368, -.016), (.040, .398, -.030)], .0045, 5), "6E8A3An")


def suit(s):
    t, rnd = s.on("torso"), random.Random(2)
    # Caramel run down over the corselet.
    def at(u, v):
        deg = 360 * u
        low = .462 - .060 * max(0.0, math.sin(math.radians(deg * 6 + 20))) ** 2 * (1 + .5 * math.sin(math.radians(deg * 2 + 50)))
        return diver.CHEST.around(deg, lerp(.540, low, v), .008 + .008 * smoothstep(.6, .95, v))[0]
    out, _ = diver.poured(at, 66, 7, .010)
    t.add(out, CARAMEL + "m")
    # Two wafer rolls in place of the air tanks.
    for q in (-1, 1):
        def stripe(co, q=q):
            a = math.atan2(co[2] + .236, co[0] - .077 * q)
            return sea.blend(sea.rgb(WAFFLE), sea.rgb("7A3E20"), smoothstep(.45, .62, math.sin(a + co[1] * 42)))
        roll = vm.merge(*[vm.moved(vm.cylinder(.064, .064, .045, 18), tr(.077 * q, .125 + .045 * i, -.236)) for i in range(9)])
        t.add(roll, stripe)
        t.add(vm.cylinder(.050, .050, .012, 16), VANILLA + "n", tr(.077 * q, .524, -.236))
    for y in (.215, .44):
        t.add(k.block(.300, .030, .150, .010), CHOC, tr(0, y, -.232), flat=True)
    # Hoses like striped paper straws.
    for q in (-1, 1):
        pts = own.along([(.085 * q, .530, -.236), (.150 * q, .600, -.215), (.225 * q, .665, -.130), (.232 * q, .735, -.030), (.196 * q, .752, .004)], 18)
        for i in range(18):
            t.add(vm.tube([pts[i], pts[i + 1]], .0215, 9), "FFFDF6" if i % 2 else "F5A08C")
    # The gauge is a little ice wafer.
    r = s.on("_rocks")
    for i in range(20):
        a, d = math.tau * i * .618 + rnd.uniform(-.2, .2), rnd.uniform(.43, .76)
        r.add(sprinkle(rnd.uniform(.055, .080)), SPRINKLES[i % 5], tr(math.sin(a) * d, rnd.uniform(-.03, .034), math.cos(a) * d) @ rot(x=rnd.uniform(0, 180), z=rnd.uniform(0, 180)))
    for i in range(4):
        a, d = math.tau * i / 4 + .5, rnd.uniform(.50, .70)
        r.add(k.shard([(-.035, 0, -.03), (.04, 0, -.02), (.0, 0, .045), (-.035, .012, -.03), (.04, .012, -.02), (.0, .012, .045)]), WAFFLE, tr(math.sin(a) * d, .0, math.cos(a) * d) @ rot(x=rnd.uniform(20, 70), y=rnd.uniform(0, 360)), flat=True)


def build(b):
    s = Skin(b, __file__)
    drop = ["tail", "cable", "rocks", 8, 9, 10, 11, 82, 74, 71, 72, 50, 51, 52] + list(range(40, 50)) + list(range(53, 71))
    change = night.repaint(s, {"1B1C21": CHOC_DK, "6A6E77": WAFFLE, "E9DFC8": VANILLA, "B3261E": CARAMEL, "4A3A2A": "F5A08C", "2E3038": BERRY, "3A3D46": "D98C7C"},
                           {"hull": "FBE9CC", "paint2": "8A4A34", "rgb:A67F4B": CARAMEL + "m", "rgb:8D959D": CARAMEL + "m"})
    s.body(drop=drop, change=change)
    twist(s)
    dipped(s)
    suit(s)
    diver.lights(s, -.318)
    slim(b, .85, 200, skip=("team", "var"))
