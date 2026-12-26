"""Mountain Yak (Deep Space): Bivouac.

A yak-pelt hood over the sealed helmet, the gold visor looking out under its
muzzle; long hair in rows down to the boots (_wool_f, _b, _l and _r swing), a woven saddle
blanket, a bedroll, and a string of flags between two bent poles (_flags). The
copper kettle hangs from the left fist (_kettle). The ears are _ear_l and _ear_r.
"""

import math

import numpy as np
import vm
from skinkit import Skin
from skins import _fur as fur
from skins._fur import blend, put, rgb
from vm import Vector, lerp, rot, scl, smoothstep, tr
from voyagers import bivouac, o6kit as k

HAIR = ["5A3820", "8A5A34", "B8824C", "E0B478"]
DARK = ["4A2E1C", "74492A", "A06C3E", "CE9C62"]
HORN = ["B8A488", "E6D8BA", "D8C6A0", "5A4636"]
RED, TEAL, GOLD, CREAM, BLUE = "C4342C", "2F8C94", "F0B23A", "F2E8D0", "3D6FB8"
COPPER, WOOD = "D07A3C", "8A5A32"


# ------------------------------------------------------------------ the hood

def hood_field(p):
    q = k.mirror(p)
    d = k.ell(p, (0, .055, -.045), (.305, .272, .300))
    d = k.su(d, k.ell(p, (0, .215, .140), (.150, .110, .170)), .10)       # brow
    d = k.su(d, k.ell(p, (0, .165, .330), (.128, .088, .120)), .07)       # muzzle
    d = k.su(d, k.ell(q, (.060, .150, .420), (.052, .050, .040)), .03)    # nostrils' pads
    d = k.ss(d, k.ell(q, (.060, .158, .462), (.020, .014, .020)), .012)
    # Open in front: the visor looks out under the muzzle.
    return k.ss(d, k.ell(p, (0, -.085, .300), (.196, .160, .240)), .03)


def hood_paint(p):
    x, y, z = np.abs(p[:, 0]), p[:, 1], p[:, 2]
    c = np.tile(k.srgb("5E3B24"), (len(p), 1))
    c = k.mix(c, k.srgb("7A5030"), k.step(.10, .30, y) * .7)
    snout = k.step(.255, .315, z)
    c = k.mix(c, k.srgb("DDBE94"), snout)
    c = k.mix(c, k.srgb("8E5F4C"), k.step(.405, .440, z) * .85)
    c = k.mix(c, k.srgb("22140F"), k.step(.030, .018, np.hypot(x - .060, (y - .158) * 1.3)) * k.step(.40, .43, z))
    c = k.mix(c, k.srgb("2A1A12"), k.step(.02, -.02, y) * k.step(.05, .12, z) * .8)
    return c


def hood(s):
    put(s, "head", vm.ellipsoid(.200, .170, .200, 14, 8), "2A1C10", local=tr(0, -.03, -.01), ink=False)
    yaws = k.dense_front(22, 12)
    bm, paint = fur.head(hood_field, (0, .10, .02), yaws, [-62, -46, -34, -24, -15, -7, 0, 6, 12, 18, 25, 34, 45, 58, 74], hood_paint)
    put(s, "head", bm, paint)
    for q in (-1, 1):
        # Kind, sleepy eyes either side of the muzzle, lit from inside.
        at = tr(.150 * q, .205, .238) @ rot(y=34 * q, x=-6)
        put(s, "head", vm.ellipsoid(.046, .040, .026, 12, 6), "24150E", local=at, ink=False)
        s.on("head").add(vm.ellipsoid(.034, .028, .018, 12, 6), "FFB24Ag", local=at @ tr(0, -.002, .013))
        put(s, "head", vm.ellipsoid(.013, .019, .010, 8, 4), "1A0E08", local=at @ tr(-.004 * q, -.004, .029), ink=False)
        put(s, "head", vm.ellipsoid(.006, .006, .005, 6, 3), "FFFFFF", local=at @ tr(.008, .008, .036), ink=False)
        put(s, "head", vm.ellipsoid(.050, .024, .034, 12, 5), "4A2E1C", local=at @ tr(0, .024, .004) @ rot(z=-14 * q), ink=False)
        pts = [(.17, .235, .02), (.300, .235, .035), (.420, .300, .055), (.475, .430, .065), (.440, .560, .050), (.375, .635, .020)]
        bm, paint = fur.horn([(x * q, y, z) for x, y, z in pts], .072, .012, HORN, 10, 5, ribs=.16)
        put(s, "head", bm, paint)
        # Hair round the root of the horn.
        spots = []
        for i in range(7):
            a = 2 * math.pi * i / 7
            n = Vector((.3 * q, math.cos(a), math.sin(a)))
            spots.append((Vector((.205 * q, .235 + math.cos(a) * .050, .025 + math.sin(a) * .055)), n, Vector((.8 * q, .1, 0)), .100, .060, .0))
        bm, paint = fur.locks(spots, HAIR, 40 + q, rings=3)
        put(s, "head", bm, paint, ink=False)
        # The ear: a drooping leaf with its own fringe.
        node = "_ear_l" if q > 0 else "_ear_r"
        g = [[Vector(((.02 + .20 * v) * q, -.030 - .085 * v * v + .030 * math.cos(u * math.pi), .055 * u * math.sin(math.pi * (.12 + .80 * v)) + .010)) for v in (0, .3, .6, .85, 1)] for u in (-1, -.5, 0, .5, 1)]
        out, back = k.shell(g, .016)
        put(s, node, vm.merge(out, back), k.fade("5A3822", "8A5E38", 0, .2, 0) if q > 0 else k.fade("8A5E38", "5A3822", -.2, 0, 0))
        spots = [(Vector(((.05 + .045 * i) * q, -.048 - .010 * i, .012)), Vector((0, .2, 1 if i % 2 else -1)), Vector((.5 * q, -1, 0)), .13 - .012 * i, .050) for i in range(4)]
        bm, paint = fur.locks(spots, HAIR, 60 + q, rings=3)
        put(s, node, bm, paint, ink=False)
    at = fur.round_body([(.33, .075, .075), (.30, .165, .165), (.22, .262, .255), (.10, .302, .292), (-.02, .308, .298), (-.20, .290, .280)], 2, cz=-.045)
    # Sides and back: long hair to the shoulders. The top: a part down the middle.
    shut = lambda deg, y: min(deg, 360 - deg) < 52
    side = fur.rows(at, [.04, .20], [15, 14], [.40, .36], [.130, .125], 3, skip=shut, flare=.12)
    side = [(p, n, d, ln * (.80 if p.z < -.2 else 1), w, l) for p, n, d, ln, w, l in side]
    bm, paint = fur.locks(side, HAIR, 5)
    put(s, "head", bm, paint, ink=False)
    fringe = []
    for i in range(9):
        a = math.radians(-64 + 16 * i)
        p = Vector((math.sin(a) * .13, .312 - .02 * abs(i - 4) / 4, math.cos(a) * .10 + .02))
        fringe.append((p, Vector((math.sin(a) * .5, 1, math.cos(a) * .6)), Vector((math.sin(a) * 1.5, -.55, math.cos(a))), .20 + .05 * abs(i - 4) / 4, .072, .016))
    for i in range(7):
        a = math.radians(-60 + 20 * i)
        fringe.append((Vector((math.sin(a) * .05, .336, math.cos(a) * .04 - .03)), Vector((math.sin(a) * .4, 1, .3)), Vector((math.sin(a), -.35, math.cos(a))), .16, .066, .018))
    bm, paint = fur.locks(fringe, ["54341F", "8A5E38", "C79A62", "E2BC86"], 9)
    put(s, "head", bm, paint, ink=False)
    # Its beard, from the edge of the opening.
    beard = [(Vector((x, -.150 + abs(x) * .3, .215 - abs(x) * .55)), Vector((x * 1.4, .2, 1)), Vector((x * .9, -1, .16)), .30 - abs(x) * .3, .092) for x in (-.19, -.125, -.06, .0, .06, .125, .19)]
    bm, paint = fur.locks(beard, DARK, 12)
    put(s, "head", bm, paint, ink=False)


# ------------------------------------------------------------------ the coat

def coat(s):
    at = fur.round_body([(.80, .17, .15), (.74, .285, .215), (.62, .345, .265), (.45, .365, .285), (.25, .365, .290), (.06, .372, .300)], 2.3)
    spots = fur.rows(at, [.24, .45], [16, 15], [.33, .33], .155, 21, flare=.06, lift=[.010, .030])
    bm, paint = fur.locks(spots, DARK, 22)
    put(s, "torso", bm, paint, ink=False)
    bib = fur.rows(at, [.655], 9, .32, .150, 27, arc=(-78, 78), flare=.06, lift=.044)
    bm, paint = fur.locks(bib, HAIR, 28)
    put(s, "torso", bm, paint, ink=False)
    # Skirt: two rows from the belt to the knee, the under one long and dark.
    hip = fur.round_body([(.06, .300, .240), (-.10, .325, .265), (-.40, .345, .285)], 2.2)
    wool = fur.swing(s, "hips", {0: "_wool_f", 90: "_wool_l", 180: "_wool_b", 270: "_wool_r"})
    under = fur.rows(hip, [-.07], [16], [.46], .150, 23, flare=.10)
    over = fur.rows(hip, [.05], [15], [.36], .155, 24, flare=.12, lift=.034)
    bm, paint = fur.locks(under, HAIR, 25)
    put(s, "hips", bm, paint, weights=wool)
    bm, paint = fur.locks(over, DARK, 26)
    put(s, "hips", bm, paint, weights=wool, ink=False)
    for name, seed in (("arm_l", 31), ("arm_r", 35)):
        arm = fur.round_body([(.12, .10, .10), (.06, .155, .160), (-.05, .165, .170), (-.30, .125, .130), (-.45, .118, .122)], 2)
        spots = fur.rows(arm, [-.215, .075], [8, 9], [.28, .23], [.125, .135], seed, flare=.12, lift=[.008, .02])
        bm, paint = fur.locks(spots, HAIR, seed + 1)
        put(s, name, bm, paint, ink=False)
    for name, seed in (("leg_l", 41), ("leg_r", 45)):
        leg = fur.round_body([(-.45, .125, .135), (-.80, .125, .150)], 2, cz=.01)
        spots = fur.rows(leg, [-.60], [9], .23, .112, seed, flare=.22)
        bm, paint = fur.locks(spots, HAIR, seed + 1)
        put(s, name, bm, paint, ink=False)


def blanket(s):
    """Over the shoulders and down the back, fringed."""
    body = k.Skin([(.80, .20, .17), (.74, .315, .245), (.62, .378, .300), (.45, .400, .325), (.25, .405, .335)], 2.3)
    y = .735
    for c, h in ((RED, .062), (GOLD, .024), (TEAL, .060), (CREAM, .020), (RED, .110), (CREAM, .020), (BLUE, .060), (GOLD, .024), (RED, .055)):
        bm, _ = body.sheet(98, 262, [y, y - h], .040, .020, cols=19)
        put(s, "torso", bm, c, ink=False)
        if h == .110:
            for i in range(9):
                p, n = body.around(lerp(106, 254, i / 8), y - h / 2, .042)
                put(s, "torso", k.plate([(.036, 0), (0, .044), (-.036, 0), (0, -.044)], .012, 0), (GOLD, CREAM)[i % 2], local=k.place(p, n), ink=False, flat=True)
        y -= h
    fringe = [(*body.around(lerp(100, 260, i / 16), .300, .036), Vector((0, -1, 0)), .11, .038, .0) for i in range(17)]
    bm, paint = fur.locks(fringe, [GOLD, CREAM], 51, rings=2, curl=.1)
    put(s, "torso", bm, paint, ink=False)
    # A woven collar with the bell.
    ring = [Vector((.235 * math.sin(a), .765 - .110 * max(0, math.cos(a)) ** 2, .035 + .235 * math.cos(a))) for a in (2 * math.pi * i / 24 for i in range(24))]
    put(s, "torso", k.sweep(ring, (0, 1, 0), k.ring_pts(.034, .020, 6), close=True), lambda co: rgb((RED, GOLD, RED, TEAL)[int((math.atan2(co.x, co.z) + math.pi) * 6) % 4]))
    bell = tr(0, -.195, .012)
    put(s, "_bell", vm.lathe([(.080, 0), (.086, .010), (.070, .036), (.058, .090), (.040, .118), (.012, .128)], 14), "E8B048", metal=True, local=bell)
    put(s, "_bell", vm.torus(.074, .008, 14, 4), "A87424", metal=True, local=bell @ tr(0, .012, 0), ink=False)
    put(s, "_bell", vm.ellipsoid(.024, .024, .024, 8, 5), "7A4E1E", metal=True, local=bell @ tr(0, -.012, 0))
    put(s, "_bell", vm.tube([(0, -.075, .010), (0, .004, -.050)], .016, 5), RED)


def camp(s):
    """Bedroll on the back, its straps, and the flags on their poles."""
    roll = tr(0, .130, -.430) @ rot(z=90)
    put(s, "torso", vm.lathe([(.060, -.300), (.108, -.292), (.120, -.27), (.122, -.13), (.116, -.12), (.122, -.11), (.122, .11), (.116, .12), (.122, .13), (.120, .27), (.108, .292), (.060, .300)], 14),
        lambda co: rgb(TEAL) if abs(co.y) < .20 else rgb("2A6E78"), local=roll)
    for y in (-.292, .292):
        put(s, "torso", vm.torus(.066, .012, 12, 4), CREAM, local=roll @ tr(0, y * 1.02, 0), ink=False)
    for y in (-.120, .120):
        put(s, "torso", vm.torus(.120, .014, 14, 4), "5A3A24", local=roll @ tr(0, y, 0), ink=False)
    s.light("torso", (0, .160, -.552), .26, high=.05)
    # Woven bands of team light over the wool of both arms and across the shoulders.
    for q, name in ((1, "arm_l"), (-1, "arm_r")):
        s.band(name, (0, -.105, 0), .205, thick=.022)
        s.light(name, (.050 * q, .190, .015), .24, turn=(68, 90 * q, 0), high=.060)
    pen = lambda *a, **kw: put(s, "_flags", *a, **kw)
    tops = []
    for q in (-1, 1):
        pts = [(.17 * q, -.62, -.03), (.20 * q, -.25, -.05), (.29 * q, .15, -.07), (.44 * q, .56, -.06), (.62 * q, .84, -.02)]
        pen(vm.tube(fur.smooth([Vector(p) for p in pts], 3), .021, 7, [lerp(.024, .014, i / 12) for i in range(13)]), lambda co: blend(rgb(WOOD), rgb("C08A50"), smoothstep(-.4, .7, co.y)))
        for x, y, z in pts[1:4]:
            pen(vm.torus(.024, .009, 8, 4), "5A3A24", local=tr(x, y, z), ink=False)
        pen(vm.ellipsoid(.032, .032, .032, 8, 5), GOLD, local=tr(*pts[-1]), metal=True)
        tops.append(Vector(pts[-1]))
    a, b = tops
    line = [a.lerp(b, t) + Vector((0, -.17 * 4 * t * (1 - t), -.10 * 4 * t * (1 - t))) for t in (i / 16 for i in range(17))]
    pen(vm.tube(line, .010, 5), CREAM, ink=False)
    for i, (c, mark) in enumerate(((BLUE, CREAM), (CREAM, RED), (RED, GOLD), (GOLD, BLUE), (TEAL, CREAM), (CREAM, BLUE), (RED, GOLD))):
        t = (i + .75) / 8.0 + .065
        t = lerp(.09, .91, i / 6)
        p = a.lerp(b, t) + Vector((0, -.17 * 4 * t * (1 - t), -.10 * 4 * t * (1 - t)))
        lean = tr(*p) @ rot(z=(t - .5) * 34, y=(t - .5) * 34)
        size = (.168, .245)
        pen(fur.flag(*size, nx=4, ny=4, wave=.024, phase=i * 1.7), c, local=lean)
        for y, h in ((-.055, .026), (-.185, .026)):
            strip = fur.flag(size[0] * 1.02, h, nx=4, ny=1, wave=0)
            v = -y / size[1]
            strip = vm.moved(strip, tr(0, y, .002))
            for q in strip.verts:
                u, v = q.co.x / size[0] + .5, -q.co.y / size[1]
                q.co.z = q.co.z * 2.2 + .024 * v * math.sin(u * 5 + i * 1.7) + .0336 * v * v
            pen(strip, mark, local=lean, ink=False)


def kettle(s):
    pen = lambda *a, **kw: put(s, "_kettle", *a, **kw)
    # The handle runs along Z through the fist; the pot hangs under it.
    pen(vm.cylinder(.022, .022, .125, 8), "7A3A22", local=tr(0, 0, -.0625) @ rot(x=90))
    for q in (-1, 1):
        pen(vm.tube(fur.smooth([Vector((0, 0, .058 * q)), Vector((0, -.012, .110 * q)), Vector((0, -.085, .138 * q)), Vector((0, -.180, .118 * q))], 3), .011, 6), "5A3422", ink=False)
    pot = tr(0, -.390, 0)
    shade = lambda co: blend(rgb("7A3E22"), rgb("E89A58"), smoothstep(-.02, .20, co.y))
    pen(vm.lathe([(.090, .0), (.126, .010), (.150, .050), (.156, .095), (.144, .145), (.112, .185), (.078, .202)], 18), shade, metal=True, local=pot)
    pen(vm.torus(.152, .008, 18, 4), "F0B878", metal=True, local=pot @ tr(0, .102, 0), ink=False)
    pen(vm.lathe([(.086, .200), (.082, .214), (.050, .232), (.014, .238)], 14), COPPER, metal=True, local=pot)
    pen(vm.ellipsoid(.020, .020, .020, 8, 5), GOLD, metal=True, local=pot @ tr(0, .252, 0))
    spout = fur.smooth([Vector((0, .055, .130)), Vector((0, .075, .205)), Vector((0, .150, .235)), Vector((0, .205, .285))], 3)
    pen(vm.tube(spout, .030, 8, [lerp(.040, .019, i / (len(spout) - 1)) for i in range(len(spout))]), COPPER, metal=True, local=pot)
    put(s, "hand_l", k.fist(-1, .022), "3A2A20", local=tr(0, -.075, .010))


def build(b):
    s = Skin(b, __file__)
    # The fur covers the harness, the pads' tape and the canister's straps;
    # headlamp, ear pods and tape make way for the hood.
    s.body(drop=list(range(3, 27)) + list(range(29, 49)) + list(range(107, 122)) + [162] + list(range(163, 166)) + list(range(190, 203)) + [204, 205] + list(range(209, 222)) + ["@_tarp"])
    hood(s)
    coat(s)
    blanket(s)
    camp(s)
    kettle(s)
