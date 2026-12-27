"""Hula Hoop (Orbit): Infall, and a world record still going.

A shiny roller-disco track suit in violet and orange with a zip collar, a
sweatband on the round helmet, four striped hoops where the disc was, and a
long twisted streamer for the lower body.

Pivots of its own (entities/models/skins/infall_hula_hoop.gd): `_hoops`.
"""

import math

import vm
from skinkit import Skin
from skins import _diver as diver
from skins import _night as night
from skins import _sea_life as sea
from skins import _sky as sky
from skins import _wild as wild
from skins._court import slim
from vm import Vector, lerp, rot, scl, smoothstep, tr
from voyagers import infall as own
from voyagers import o6kit as k

VIOLET, DEEP, ORANGE, WHITE, SUN, PINK = "7A3CC4", "3E1D78", "FF8E24", "FFF6EA", "FFD23A", "F07AD0"
JACKET = k.Skin([(.600, .120, .118), (.560, .160, .146), (.520, .212, .170), (.470, .248, .188), (.400, .262, .200), (.300, .240, .186), (.200, .212, .168), (.110, .206, .164), (.070, .200, .160), (.040, .204, .164)], 2.4)


def jacket(s):
    t = s.on("torso")
    deep, vio = sea.rgb(DEEP), sea.rgb(VIOLET)
    cloth = lambda co: sea.blend(deep, vio, smoothstep(.06, .30, co[1]))
    n = 44
    grid = [[JACKET.around(360 * i / n, lerp(.598, .045, j / 16), .006)[0] for j in range(17)] for i in range(n + 1)]
    out, _ = k.shell(grid, .012)
    t.add(out, cloth)
    # Three stripes across chest and back, meeting in a point at the zip.
    for y, wide, col in ((.462, .036, ORANGE), (.428, .020, WHITE), (.400, .026, SUN)):
        pts, nr = [], []
        for i in range(49):
            deg = 7.5 * i
            away = abs((deg + 180) % 360 - 180)
            p, d = JACKET.around(deg, y - .062 * (1 - min(away, 180 - away) / 90) ** 1.2 * (1 if away < 90 else .6), .012)
            pts.append(p)
            nr.append(d)
        t.add(vm.ribbon(pts, nr, wide, .008), col + "n")
    # Ribbed hem, the zip and its pull, a stand-up collar open in front.
    t.add(vm.band(.028, .078, .212, .172, 2.4, .016, 36), DEEP)
    zip_ = [JACKET.around(0, y, .010)[0] for y in (.555, .50, .44, .38, .32, .26, .20, .14, .08)]
    t.add(vm.tube(zip_, .0075, 5), "E8E4F0m")
    t.add(k.block(.018, .040, .010, .003), "E8E4F0m", k.place(JACKET.around(0, .505, .018)[0], (0, 0, 1)) @ tr(0, -.012, 0), flat=True)
    col = []
    for i in range(29):
        a = math.radians(lerp(16, 344, i / 28))
        lean = .018 * math.cos(a)
        col.append([Vector((math.sin(a) * r, y + lean * f, math.cos(a) * r * .96 + .002)) for y, r, f in ((.545, .176, 0), (.580, .196, .3), (.625, .214, 1), (.655, .222, 1.4))])
    o, l = k.shell(col, .012)
    t.add(o, ORANGE)
    t.add(l, SUN + "n")
    # A big round "record holder" medal on a ribbon.
    for q in (-1, 1):
        t.add(vm.ribbon([JACKET.around(d * q, y, .014)[0] for d, y in ((26, .545), (18, .47), (9, .40), (2, .345))], [JACKET.around(d * q, y)[1] for d, y in ((26, .545), (18, .47), (9, .40), (2, .345))], .022, .006), WHITE + "n")
    p, nr = JACKET.around(0, .325, .020)
    t.add(vm.moved(vm.lathe([(.0, -.004), (.042, -.004), (.046, .003), (.040, .009), (.030, .006), (.0, .008)], 20), rot(x=90)), "FFC93Am", k.place(p, nr))


def arms(s):
    for side, q in (("l", 1), ("r", -1)):
        a, f = s.on("arm_" + side), s.on("_fore_" + side)
        # Stripes down the outside of the sleeves.
        for off, col in ((-.022, ORANGE), (0, WHITE), (.022, ORANGE)):
            a.add(vm.ribbon([Vector((q * r, y, off)) for y, r in ((.030, .083), (-.02, .100), (-.075, .092), (-.13, .092), (-.18, .089), (-.225, .087), (-.30, .073))], [(q, 0, 0)] * 7, .018, .010), col + "n")
        f.add(vm.torus(.062, .024, 20, 8), ORANGE, tr(0, -.245, 0) @ scl(1, 1.25, 1))
        f.add(vm.torus(.0645, .0245, 20, 6), WHITE + "n", tr(0, -.245, 0) @ scl(1, .35, 1))


def helmet(s):
    h = s.on("head")
    # The sweatband: a fat soft hoop of towel, two stripes in it.
    for lo, hi, lift, col in ((20, 44, .016, ORANGE), (25, 30, .019, WHITE), (34, 39, .019, SUN)):
        grid = []
        for i in range(41):
            yaw = 360 * i / 40
            tip = 3.5 * math.cos(math.radians(yaw))
            grid.append([diver.dome(yaw, lerp(lo, hi, j / 4) + tip, lift * math.sin(math.pi * (.18 + .64 * j / 4)))[0] for j in range(5)])
        h.add(k.shell(grid, .012)[0], col)
    # A knot at the back and its two ends.
    p, n = diver.dome(180, 29, .018)
    h.add(vm.ellipsoid(.030, .026, .024, 10, 7), ORANGE, tr(*p))
    for q in (-1, 1):
        g = [[p + Vector((q * (.012 + .055 * v) + u * .016, -.13 * v, -.012 - .05 * math.sin(v * 2.4) + .006 * u)) for v in [j / 5 for j in range(6)]] for u in (-1, 0, 1)]
        o, l = k.shell(g, .007)
        h.add(o, ORANGE)
        h.add(l, SUN + "n")
    # Star stickers on both sides, a white stripe over the crown.
    for q in (-1, 1):
        p, n = diver.dome(88 * q, -2, .004)
        h.add(vm.moved(vm.lathe([(.0, .010), (.046, .010), (.052, .0)], 18), rot(x=90)), WHITE, k.place(p, n))
        h.add(sky.star(.044, .45, 5, .012), ORANGE, k.place(p, n) @ tr(0, 0, .012))
    rib = [diver.dome(0, x, .003)[0] for x in range(50, 90, 8)] + [diver.dome(180, x, .003)[0] for x in range(90, 46, -8)]
    h.add(k.sweep(rib, (1, 0, 0), [(-.020, -.003), (.020, -.003), (.020, .005), (-.020, .005)]), WHITE)


def hoops(s):
    pairs = ((ORANGE, WHITE), (SUN, VIOLET), (PINK, WHITE), (WHITE, ORANGE))
    for i, (a, c) in enumerate(pairs):
        r, thick = .415 + .108 * i, .0175
        one, two = sea.rgb(a), sea.rgb(c)
        n = 12 + 2 * i
        bm, paint = vm.bmesh.new(), sea.Paint()
        rings = []
        segs = n * 4
        for j in range(segs + 1):       # stripes that lean, with a sharp edge
            w = math.tau * j / segs
            for col in ((one, two)[(j - 1) // 2 % 2], (one, two)[j // 2 % 2]):
                rings.append([paint.vert(bm, (math.sin(w) * (r + thick * math.cos(x)), thick * math.sin(x), math.cos(w) * (r + thick * math.cos(x))), col) for x in [math.tau * q / 7 for q in range(7)]])
        for j in range(1, len(rings) - 2, 2):
            for q in range(7):
                m = (q + 1) % 7
                bm.faces.new((rings[j][q], rings[j][m], rings[j + 1][m], rings[j + 1][q]))
        vm.bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
        wild.bare(s.on("_hoops[%d]" % i), bm, paint)


def streamer(s):
    """Two long ribbons wound round each other down to a point."""
    pen = diver.tail(s)
    ts = [j / 14 for j in range(15)]
    pen.add(k.sweep([own.centre(t) for t in ts], (1, 0, 0), [k.ring_pts(own.girth(t) * .80, own.girth(t) * .70, 18) for t in ts]), DEEP)
    for i, (col, back) in enumerate(((ORANGE, SUN), (VIOLET, PINK), (WHITE, "D9C8F4"))):
        grid = []
        turn = 13.5
        n = 58
        for j in range(n + 1):
            t = lerp(.0, .985, j / n)
            a = -t * turn + math.tau * i / 3
            wide = lerp(.062, .020, t)
            row = []
            for v in range(4):
                x = v / 3 * 2 - 1
                tt = min(max(t + x * wide * .5, 0), 1)
                row.append(diver.round_(tt, a, .010 + .016 * x * x * (1 - .7 * t), 1.04))
            grid.append(row)
        o, l = k.shell(grid, .007)
        pen.add(o, col)
        pen.add(l, back + "n")
    # The loose ends at the tip.
    end = own.centre(1.0)
    for i, col in enumerate((ORANGE, VIOLET, WHITE)):
        a = math.tau * i / 3 + .4
        d = Vector((math.cos(a), 0, math.sin(a)))
        pen.add(vm.tube([own.centre(.95), end + d * .012, end + d * .045 + Vector((0, -.018, 0)), end + d * .075 + Vector((0, .004, 0))], .006, 5, [.008, .008, .007, .003]), col)


def build(b):
    s = Skin(b, __file__)
    drop = ["tail", "cable", "rocks", "tanks"] + list(range(1, 40)) + [74, 75, 76, 80, 81, 82, 87, 93, 94, 99, 105, 106, 90, 91, 102, 103]
    change = night.repaint(s, {"1B1C21": DEEP, "2E3038": WHITE, "3A3D46": ORANGE},
                           {"hull": VIOLET, "paint2": VIOLET, "rgb:A67F4B": ORANGE, "rgb:8D959D": WHITE})
    s.body(drop=drop, change=change)
    jacket(s)
    arms(s)
    helmet(s)
    hoops(s)
    streamer(s)
    diver.lights(s, -.195, .254)
    # The arms' bellows are gone: a plain sleeve.
    for side in ("l", "r"):
        s.on("arm_" + side).add(vm.loft([(-.060, .088, .090, 2.2), (-.14, .086, .088, 2.2), (-.225, .080, .082, 2.2)], 18, cap0=None, cap1=None), VIOLET)
    slim(b, .85, 200, skip=("team", "var"))
