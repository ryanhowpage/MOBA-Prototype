"""Snow Leopard (Deep Space): Summit.

You can climb for ten years and never see one. The hood of her white coat is a
snow leopard's head drawn down over the climbing helmet (`_hood`, ears on
their own pivots), with a deep fur mantle, rosettes over coat and sleeves,
claws of ice on gloves and boots, a rope over the shoulder instead of the pack
and a long ringed tail (`_tail`) to balance on the ridge.
"""

import math
import random

import vm
from skinkit import Skin, rgb
from skins import _ice as ice
from vm import Vector, lerp, rot, smoothstep, tr
from voyagers import o6kit as k

FUR, SHADE, SPOT, GREY = "FBFDFF", "9DB2D2", "39435E", "C3D0E6"
C = (0, .130, .010)


def leopard(p):
    """The top of a leopard's head, muzzle over the visor like the peak of a cap."""
    q = k.mirror(p)
    d = k.ell(q, (0, .095, -.035), (.196, .158, .205))
    d = k.su(d, k.ell(q, (.110, .075, .070), (.072, .066, .080)), .05)          # cheeks
    d = k.su(d, k.cap(q, (0, .135, .120), (0, .108, .235), .078, .058), .06)     # muzzle
    d = k.su(d, k.ell(q, (.036, .088, .245), (.044, .036, .044)), .025)          # lips
    d = k.su(d, k.cap(q, (.045, .190, .125), (.100, .185, .085), .030, .026), .035)  # brow
    d = k.ss(d, k.ell(q, (.086, .148, .165), (.034, .024, .034)), .018)
    # Open underneath: the visor looks out from below the teeth.
    d = k.ss(d, k.ell(q, (0, -.085, .170), (.215, .150, .260)), .02)
    return d


def on(x, y, z, lift=0.0):
    d = Vector((x, y, z)) - Vector(C)
    yaw, pitch = math.degrees(math.atan2(d.x, d.z)), math.degrees(math.asin(d.y / d.length))
    return k.on_field(leopard, C, yaw, pitch, lift, .6)[0]


def coat_paint(co):
    x, y, z = co
    c = [lerp(a, b, smoothstep(.02, .20, y)) for a, b in zip(rgb(GREY), rgb(FUR))]
    # A paler muzzle, a grey bridge.
    w = smoothstep(.060, .010, abs(x)) * smoothstep(.12, .17, y) * smoothstep(.24, .14, z)
    return tuple(lerp(a, b, .55 * w) for a, b in zip(c, rgb("A9BAD6")))


def hood(s):
    pen = s.on("_hood", like="head")
    yaws = [7, 14, 22, 31, 41, 53, 68, 86, 108, 134]
    pitch = [-70, -48, -32, -22, -14, -7, -1, 5, 11, 18, 26, 36, 48, 64]
    head = ice.mask(leopard, C, yaws, 4, pitch, .6)
    surf = ice.Surface([head])
    ice.bright(pen, head, coat_paint)
    # Nose, eyes, whiskers, teeth.
    n = on(0, .128, .30, .002)
    pen.add(k.shard([(-.030, .016, 0), (.030, .016, 0), (.016, -.010, .002), (-.016, -.010, .002), (0, -.018, 0), (0, .010, .018), (-.02, .012, .010), (.02, .012, .010)], .003), "5C5470", tr(*n) @ rot(x=-14), flat=True)
    pen.add(vm.tube([n + Vector((0, -.014, -.002)), on(0, .080, .30, .003), on(0, .062, .28, .003)], .004, 4), SPOT + "n")
    for q in (1, -1):
        c, d = on(.086 * q, .150, .150), Vector((.50 * q, .24, .84)).normalized()
        m = k.place(c + d * .012, d) @ rot(z=16 * q)
        ring = [m @ Vector((math.cos(a) * .035, math.sin(a) * .023, 0)) for a in [2 * math.pi * i / 10 for i in range(10)]]
        pen.add(ice.lens(ring, d * .012), "8FF0FFg")
        pen.add(vm.tube(ring + ring[:1], .0065, 5), SPOT + "n")
        pen.add(vm.ellipsoid(.0055, .018, .004, 6, 4), "14203A" + "n", m @ tr(0, 0, .011))
        for i in range(3):
            a = on(.052 * q, .094 - .012 * i, .28, .000)
            pen.add(vm.tube([a, a + Vector((.075 * q, .020 - .016 * i, .000)), a + Vector((.160 * q, .012 - .040 * i, -.035))], .0035, 4, [.0042, .003, .001]), "FFFFFFn")
        for x, z, ln in ((.032, .262, .062), (.058, .235, .036), (.082, .195, .030)):
            p = Vector((x * q, .064, z))
            ice.bright(pen, vm.tube([p + Vector((0, .016, 0)), p + Vector((.002 * q, -ln * .5, .006)), p + Vector((0, -ln, 0))], .009, 5, [.011, .008, .001]), "FFFFFF", ink=False)
        # A tear line from the eye, as cats have.
        pen.add(vm.tube([on(.056 * q, .138, .20, .003), on(.050 * q, .112, .22, .003), on(.060 * q, .090, .21, .003)], .0055, 4, [.003, .007, .003]), SPOT + "n")
        # Ears, round and small, black behind.
        e = s.on("_ear_l" if q > 0 else "_ear_r", like="head")
        at = tr(.122 * q, .205, -.030) @ rot(z=-24 * q) @ rot(y=20 * q)
        out, lin = ice.cup(.064, .092, .034, point=.38)
        ice.bright(e, out, lambda co: rgb(SPOT) if co[1] > .058 and co[2] < -.002 else rgb(FUR), at)
        e.add(lin, "8FA2C4n", at)
    # Spots: small and solid on the brow, rosettes behind.
    parts = []
    for i, (x, y, z) in enumerate(((.022, .24, .16), (-.022, .24, .16), (.060, .25, .12), (-.060, .25, .12), (0, .28, .10), (.040, .30, .05), (-.040, .30, .05), (.17, .12, .10), (-.17, .12, .10), (.15, .09, .14), (-.15, .09, .14), (.13, .18, .09), (-.13, .18, .09))):
        d = Vector((x, y, z)) - Vector(C)
        parts.append(ice.spot(surf, Vector(C) + d.normalized() * .5, -d, .0125, i, 1, .004))
    for i, (yaw, pit) in enumerate(((180, 62), (150, 40), (210, 40), (180, 28), (118, 34), (242, 34), (140, 8), (220, 8), (178, -4), (105, 6), (255, 6), (0, 82))):
        a, b = math.radians(yaw), math.radians(pit)
        d = Vector((math.sin(a) * math.cos(b), math.sin(b), math.cos(a) * math.cos(b)))
        parts.append(ice.spot(surf, Vector(C) + d * .5, -d, .029, 50 + i, 3, .004))
    pen.add(vm.merge(*[p for p in parts if p is not None]), SPOT + "n")
    # The pelt hangs behind the helmet to the shoulders.
    for j, (y, rx, rz, ln) in enumerate(((-.055, .185, .195, .15), (.010, .188, .200, .12), (.060, .186, .200, .10))):
        pts = ice.oval(y, rx, rz, 19, -.030, 72, 288)
        ice.bright(pen, ice.fringe(pts, ice.away, (0, -1, 0), ln, .026, seed=60 + j), ice.fade(SHADE, FUR, y - ln, y - .03))


def coat(s, kept):
    """Fur and rosettes on her own white coat."""
    t = s.on("torso")
    by = {p["i"]: p for p in kept}
    look = lambda i: ice.Surface([vm.moved(by[i]["bm"].copy(), by[i]["local"])])
    rnd = random.Random(8)

    def rosettes(node, i, rows, r, seed, skip=None):
        surf, parts = look(i), []
        for j, (y, n, turn) in enumerate(rows):
            for q in range(n):
                a = 2 * math.pi * (q + turn) / n + rnd.uniform(-.12, .12)
                if skip and skip(math.degrees(a) % 360, y):
                    continue
                d = Vector((math.sin(a), rnd.uniform(-.02, .02), math.cos(a)))
                p = ice.spot(surf, Vector((d.x * .6, y + rnd.uniform(-.012, .012), d.z * .6)), -Vector((d.x, 0, d.z)), r * rnd.uniform(.85, 1.15), seed + j * 17 + q, 3, .006)
                if p is not None:
                    parts.append(p)
        s.on(node, weights=by[i]["weights"]).add(vm.merge(*parts), SPOT + "n")
    front = lambda a, y: a < 17 or a > 343
    rosettes("torso", 0, ((-.045, 11, 0), (.045, 11, .5), (.20, 10, 0), (.285, 10, .5), (.375, 10, 0)), .036, 100, front)
    for name, i in (("arm_l", 112), ("arm_r", 126)):
        rosettes(name, i, ((.02, 6, 0), (-.06, 6, .5), (-.14, 6, 0)), .028, 300 + i)
    # The mantle: three layers of fur over the shoulders.
    for j, (y, rx, rz, ln) in enumerate(((.665, .262, .222, .175), (.735, .232, .205, .165), (.800, .195, .180, .150))):
        pts = ice.oval(y, rx, rz, 26, .0)
        ice.bright(t, ice.fringe(pts, ice.away, lambda p: Vector((p[0] * 1.5, -.42, p[2] * 1.5)), ln, .034, True, seed=70 + j), ice.fade("8FA6CC", FUR, y - ln * .85, y - ln * .15))
    ice.bright(t, vm.moved(vm.torus(.165, .040, 20, 7), vm.scl(1.08, 1, .98)), FUR, tr(0, .815, .0))
    # Hem, cuffs and boot tops.
    hem = s.on("torso", weights=by[0]["weights"])
    ice.bright(hem, ice.fringe(ice.oval(-.060, .262, .202, 26), ice.away, (0, -1, 0), .105, .022, True, seed=80), ice.fade("8FA6CC", FUR, -.16, -.08))
    for name in ("arm_l", "arm_r"):
        ice.bright(s.on(name), ice.fringe(ice.oval(-.405, .084, .086, 16), ice.away, (0, -1, 0), .085, .024, True, seed=81), ice.fade("8FA6CC", FUR, -.49, -.42))
    for name in ("leg_l", "leg_r"):
        ice.bright(s.on(name), ice.fringe(ice.oval(-.530, .112, .118, 18), ice.away, (0, -1, 0), .115, .026, True, seed=82), ice.fade("8FA6CC", FUR, -.65, -.55))


def rope(s):
    """A climbing rope over one shoulder, hanging to the other hip."""
    t = s.on("torso")
    for j in range(3):
        pts = []
        for i in range(24):
            a = 2 * math.pi * i / 24
            x, z = math.sin(a), math.cos(a)
            w = .285 + .012 * j
            y = .400 - .275 * x + .018 * (j - 1)
            pts.append(Vector((x * w, y, z * (.215 + .010 * (j % 2)))))
        t.add(vm.tube(pts + pts[:1], .018, 5), ("4FB4EC", "E8F8FF", "4FB4EC")[j])
    # An ice screw and a carabiner on it, and her team's light between the shoulder blades.
    s.light("torso", (0, .425, -.232), .24, high=.055)
    # A cord of it lies on the mantle, for the view from above.
    s.band("torso", (0, .735, 0), .300, (1, .87), thick=.020)


def claws(s):
    for name, q in (("arm_l", 1), ("arm_r", -1)):
        pen = s.on(name)
        x0 = .030 * q if q > 0 else -.085
        for i, z in enumerate((-.045, -.012, .021, .054)):
            ln = (.15, .18, .18, .15)[i]
            ice.bright(pen, ice.claw(ln, .015), ice.fade("3E9FE4", "FFFFFF", 0, ln * .8, 2), ice.aim((x0, -.665, z), (.20 * q, -1, .22)))
        ice.bright(pen, k.block(.030, .050, .135, .008), "BFE6FA", tr(x0, -.655, .004), flat=True)
    for name in ("leg_l", "leg_r"):
        pen = s.on(name)
        for i, x in enumerate((-.066, -.023, .023, .066)):
            ln = (.10, .135, .135, .10)[i]
            ice.bright(pen, ice.claw(ln, .017), ice.fade("3E9FE4", "FFFFFF", 0, ln * .8, 2), ice.aim((x, -.872, .175 - abs(x) * .35), (x * 1.6, -.10, 1)))
    axe = s.on("_axe")
    ice.crystal(axe, (-.110, .640, .060), (0, -.42, 1), .30, .036, "3E9FE4", "FFFFFF", 5)
    ice.crystal(axe, (-.110, .650, .010), (0, .15, -1), .17, .030, "3E9FE4", "FFFFFF", 5)


def tail(s):
    b = s.b
    names = ["_tail[%d]" % i for i in range(6)]
    seat = [b.pos(n) for n in names]
    end = seat[-1] + Vector((0, .13, .085))
    from skinkit import curve
    line = curve(seat + [end], 4)
    pen = s.on("", weights=ice.chain(b, names, seat + [end]))
    thick = lambda t: .080 + .022 * math.sin(math.pi * min(t * 1.15, 1)) - .045 * smoothstep(.90, 1, t)
    for bm, t in ice.brush(line, thick, 14, 11, .155, .024, 90):
        if t is None:
            ice.bright(pen, bm, GREY)
            continue
        dark = t > .90 or (t > .22 and int(t * 14 + .5) % 3 == 0)
        ice.bright(pen, bm, "4A5674" if dark else FUR)


def build(b):
    s = Skin(b, __file__)
    s.design["hide"] = []
    gone = ["@_pack", "@_shell", "@_coil", "@_launcher", "@_pennant", "@_rope_end", "pack", "coil", "launcher", "peak_mark", 229, 5, 6, 116, 130] + list(range(143, 148)) + [231, 232]
    visor = {i: "4FA8E8g" for i in range(138, 141)}
    visor[137] = "16406A"
    kept = s.body(drop=gone, change=ice.recolor({"rgb:EAD9B2": "DCE6F5b"}, visor))
    hood(s)
    coat(s, kept)
    rope(s)
    claws(s)
    tail(s)
