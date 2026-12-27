"""Event Horizon (Flagship): Infall, as someone very far away sees her.

Form 1, Far Out: an old diving suit gone gray with dust, a big barred window,
one dull lamp and a thin ring of pebbles.
Form 2, The Approach: the suit is dark now, its seams run gold, and what light
there is is drawn into long threads down her sides.
Form 3, The Edge: a pure black figure with one thin line of light round it
(infall_event_horizon_edge.gdshader), stars drawn long in her disc.

The disc and the light bent over her head are the model script's own shaders.
"""

import math
import random

import vm
from skinkit import Pen, Skin
from skins import _night as night
from skins import _sea_life as sea
from skins import _sky as sky
from skins._court import slim
from vm import Vector, lerp, rot, scl, smoothstep, tr
from voyagers import infall as own
from voyagers import o6kit as k

EDGE = "var:_edge_mat"
WAIST = 1.02
LOOKS = [
    dict(suit="87817A", under="5A554F", metal="8E7A58m", dark="2C2A29", strap="6A5440", lead="6E6A66", glass="A98246g", lamp="C79A54g", thread="A08A66", dust="E0C79C"),
    dict(suit="33313A", under="1F1D24", metal="D9A650m", dark="121116", strap="4A3520", lead="4A4038", glass="FFD27Cg", lamp="FFC45Ag", thread="FFC860g", dust="4A4038"),
    dict(suit=EDGE, under=EDGE, metal=EDGE, dark=EDGE, strap=EDGE, lead=EDGE, glass="FFF6DCg", lamp="FFF6DCg", thread="FFE9B8g", dust=EDGE),
]


def dome(yaw, pitch, lift=0.0):
    """A place on the round helmet, in the head's space, and its normal."""
    a, e = math.radians(yaw), math.radians(pitch)
    n = Vector((math.sin(a) * math.cos(e), math.sin(e), math.cos(a) * math.cos(e)))
    return Vector((0, .055, -.010)) + Vector((n.x * .186, n.y * .190, n.z * .186)) + n * lift, n


def dusty(color, dust, y0, y1, much=.75):
    """Paint with dust lying on what faces up: thicker toward height y1."""
    a, b = sea.rgb(color), sea.rgb(dust)

    def paint(co):
        spot = .5 + .5 * math.sin(co[0] * 61 + 3 * math.sin(co[2] * 37)) * math.sin(co[2] * 53 + co[1] * 41)
        return sea.blend(a, b, much * min(1.0, smoothstep(y0, y1, co[1]) * (.55 + .7 * spot) + .16 * spot))
    return paint


def base(s, form):
    c = s.look
    drop = ["rocks", 77, 78, 79] + list(range(8, 12))
    if form == 3:
        drop += ["cable"] + list(range(4, 8)) + list(range(13, 29)) + [31, 34, 35, 38, 39] + list(range(40, 73)) + [74, 75, 76] + list(range(80, 86)) + [90, 94, 97, 102, 106, 109] + list(range(110, 124))
        roles = dict.fromkeys(("hull", "paint2", "rgb:A67F4B", "rgb:8D959D"), EDGE)
        s.body(drop=drop, change=night.repaint(s, {"1B1C21": EDGE}, roles))
        return
    drop += list(range(54, 62)) + list(range(63, 71)) + [111, 112, 113, 114, 115, 116]
    if form == 1:
        change = night.repaint(s, {"3A3C45": dusty("6A655F", c["dust"], .55, 1.05, .5), "1B1C21": c["dark"], "2E3038": "5C4A38", "6A6E77": c["lead"], "E9DFC8": "D8CBB0", "B3261E": "7A3A22", "4A3A2A": c["strap"], "363941": "4A4440", "50545E": "5C5650", "3A3D46": "4A3B2E", "5C636B": "7A6A54"},
                               {"hull": dusty(c["suit"], c["dust"], .02, .42, .95), "paint2": dusty(c["under"], c["dust"], -.14, .10, .6), "rgb:A67F4B": c["metal"], "rgb:8D959D": "7E7A74m"})
    else:
        change = night.repaint(s, {"3A3C45": lambda co: sea.blend(sea.rgb("2A2830"), sea.rgb("7A4310"), smoothstep(.95, .15, co[1]) * .8), "1B1C21": c["dark"], "2E3038": "2A262C", "6A6E77": c["lead"], "E9DFC8": "FFE9B8", "B3261E": "FFAE34", "4A3A2A": c["strap"], "363941": "26232A", "50545E": "33303A", "3A3D46": "1C1A20", "5C636B": "8A6530"},
                               {"hull": c["suit"], "paint2": c["under"], "rgb:A67F4B": c["metal"], "rgb:8D959D": "B98A48m"})
    s.body(drop=drop, change=change)


def window(s, form):
    """A big round window. Its bars are straight, then drawn out of shape; at
    the edge only the thin curve of the horizon is left of it."""
    c, h = s.look, s.on("head")
    if form == 3:
        # The horizon: one thin bright curve across a face with no features.
        for y, wide, r in ((9, 64, .0115), (-3, 42, .0045)):
            pts = [dome(wide * u, y - 9 * u * u, .003)[0] for u in [-1 + i / 9 for i in range(19)]]
            h.add(vm.tube(pts, r, 6, [r * math.sqrt(max(1 - (-1 + i / 9) ** 2, .02)) for i in range(19)]), c["glass"], ao=False)
        return
    wide, tall, y0 = ((36, 34, 3), (31, 40, 3))[form - 1]

    def at(q, a, lift):
        return dome(wide * q * math.sin(a), y0 + tall * q * math.cos(a), lift)[0]
    grid = [[at(j / 5, math.tau * i / 28, .004 + .010 * (1 - (j / 5) ** 2)) for j in range(6)] for i in range(29)]
    h.add(k.shell(grid, .008)[0], c["glass"], ao=False)
    ring = [at(1.05, math.tau * i / 32, .008) for i in range(32)]
    h.add(vm.tube(ring + ring[:1], .021, 8), c["metal"])
    for i in range(12):
        a = math.tau * (i + .5) / 12
        h.add(vm.ellipsoid(.0095, .0095, .0095, 6, 4), c["dark"] if form == 1 else "FFE2A0g", tr(*at(1.06, a, .028)))
    lean = 0 if form == 1 else 10
    for x in (-.42, .42):
        pts = []
        for j in range(9):
            v = -1 + j / 4
            pts.append(dome(wide * x * (1 - (lean / 22) * (.5 - v * .5)), y0 + v * tall * .97, .030)[0])
        h.add(vm.tube(pts, .0095, 6), c["metal"])
    h.add(vm.tube([dome(wide * .98 * (-1 + j / 5), y0 + lean * .5, .034)[0] for j in range(11)], .0095, 6), c["metal"])
    # A small round port on each side, above the hose sockets.
    for q in (-1, 1):
        p, n = dome(62 * q, 30, .002)
        m = k.place(p, n)
        h.add(vm.moved(vm.torus(.034, .010, 16, 6), rot(x=90)), c["metal"], m)
        h.add(night.dome(.032, .30, 14, 2), c["glass"], m, ao=False)


def lamp(s, form):
    """The one lamp on her breast."""
    c = s.look
    if form == 3:
        return
    p = s.on("_lamp")
    can = [(.0, -.030), (.040, -.028), (.050, -.012), (.052, .022), (.060, .034), (.054, .040), (.046, .030), (.0, .028)]
    p.add(vm.moved(vm.lathe(can, 18), rot(x=90)), c["metal"])
    p.add(night.dome(.046, .32, 16, 3), c["lamp"], tr(0, 0, .030), ao=False)
    for a in (0, 90):
        p.add(vm.moved(k.bar(.108, .007, .008), rot(z=a + 45)), c["metal"], tr(0, 0, .050))


def cone(s, form):
    """What winds round the long lower body, bending with its four links."""
    c, b = s.look, s.b
    links = [b.bone("_tail[%d]" % i) for i in range(4)]
    rule = own.on_tail(links)
    pen = Pen(b, "", rule)

    def thread(turn, t0, t1, r0, r1, off, twist=6.6, n=20):
        pts, rad = [], []
        for j in range(n + 1):
            t = lerp(t0, t1, j / n)
            m, r = own.centre(t), own.girth(t) * 1.10 + off * (1 - t)
            a = -t * twist + math.tau * turn
            pts.append(Vector((m.x + r * math.cos(a), m.y, m.z + r * math.sin(a) * .88)))
            rad.append(lerp(r0, r1, t) * min(1.0, .25 + j / 2.5))
        return vm.tube(pts, r0, 6, rad), pts
    if form == 1:
        # Old rope wound round the torn canvas, and patches sewn over it.
        for i in range(6):
            bm, _ = thread((i + .25) / 6, .10 + .05 * (i % 3), .985 - .02 * (i % 2), .0085, .0032, .012)
            pen.add(bm, c["thread"])
        for j, t in enumerate((.17, .23, .47)):
            m, r = own.centre(t), own.girth(t) * 1.10
            pts = [Vector((m.x + (r + .012) * math.cos(a), m.y + .016 * math.sin(a + j), m.z + (r + .012) * math.sin(a) * .88)) for a in [math.tau * i / 26 for i in range(27)]]
            pen.add(vm.tube(pts, .0125, 6, [.0125 * (1 - .22 * (q % 2)) for q in range(27)]), "B79C70")
    elif form == 2:
        for i in range(8):
            bm, _ = thread((i + .25) / 8, .06 + .045 * (i % 3), .992, .0100, .0034, .012, 7.4)
            pen.add(bm, c["thread"], ao=False)
    else:
        # Black, smooth, drawn out thin, a few threads of light still falling.
        secs, pts = [], []
        for j in range(30):
            t = j / 29
            pts.append(own.centre(t))
            r = own.girth(t) * 1.04
            secs.append(k.ring_pts(r, r * .88, 22))
        pen.add(k.sweep(pts, (1, 0, 0), secs), EDGE)
        for i in range(5):
            bm, _ = thread((i + .1) / 5, .10 + .08 * (i % 3), .995, .0062, .0022, .010, 7.4)
            pen.add(bm, c["thread"], ao=False)
        # Long strips of her, pulled down toward the tip.
        for i in range(9):
            a = math.tau * (i + .5) / 9
            n = Vector((math.sin(a), 0, math.cos(a)))
            side = Vector((n.z, 0, -n.x))
            long = (.60, .44, .52)[i % 3]
            g = []
            for u in range(5):
                x = -1 + u / 2
                col = []
                for v in range(9):
                    f = v / 8
                    y = 1.10 - long * f
                    t = max((1.045 - y) / .965, 0.0)
                    m, r = own.centre(t), own.girth(t)
                    flare = .034 * math.sin(math.pi * min(f * 1.25, 1.0)) + .012
                    ang = side * (x * .050 * (1 - f) ** .8)
                    col.append(Vector((m.x + n.x * (r + flare), y, m.z + n.z * (r * .88 + flare))) + ang)
                g.append(col)
            out, back = k.shell(g, .007)
            pen.add(vm.merge(out, back), EDGE)


def stretched(s, form):
    """Light and suit drawn into threads down her sides."""
    if form == 1:
        return
    c, t = s.look, s.on("torso")
    rnd = random.Random(form)
    for sd in (-1, 1):
        for i in range(5 if form == 2 else 4):
            deg = sd * (58 + 22 * i)
            y0, y1 = rnd.uniform(.40, .50), rnd.uniform(-.10, .06)
            pts, rad = [], []
            for j in range(12):
                f = j / 11
                y = lerp(y0, y1, f)
                a = math.radians(deg + sd * 10 * f)
                rx = lerp(.285, .200, smoothstep(.0, .9, f)) + .020
                rz = lerp(.225, .165, smoothstep(.0, .9, f)) + .020
                pts.append(Vector((math.sin(a) * rx, y, math.cos(a) * rz)))
                rad.append((.0075 if form == 2 else .0045) * max(math.sin(math.pi * min(f * 1.05 + .04, 1.0)), .12))
            t.add(vm.tube(pts, .006, 5, rad), c["thread"], ao=False)
    # The shoulders run out in long points that lean back.
    for sd in (-1, 1):
        for i in range(3):
            root = Vector((sd * (.215 + .022 * i), .515 - .012 * i, .045 - .055 * i))
            ln = (.13, .19, .15)[i] * (1.0 if form == 2 else 1.35)
            pts = [root + Vector((sd * ln * .40 * f, ln * (.55 * f - .10 * f * f), -ln * .85 * f ** 1.5)) for f in [j / 6 for j in range(7)]]
            t.add(vm.tube(pts, .02, 7, [.024 * (1 - j / 6) ** .7 + .0015 for j in range(7)]), c["suit"] if form == 2 else EDGE)
            if form == 2:
                t.add(vm.tube([p + Vector((0, .014 * (1 - j / 6), .004)) for j, p in enumerate(pts)], .004, 4, [.0045 * (1 - j / 7) for j in range(7)]), c["thread"], ao=False)
    if form == 3:
        # A long low crest that falls back from the crown of the helmet.
        h = s.on("head")
        for x in (-.075, 0, .075):
            ln = .30 if x == 0 else .22
            pts = [Vector((x * (1 - .5 * f), .205 - (.02 if x else 0) + .055 * math.sin(f * 2.2) - .13 * f * f, -.02 - ln * f)) for f in [j / 8 for j in range(9)]]
            h.add(vm.tube(pts, .02, 8, [.034 * (1 - j / 8) ** .75 + .0015 for j in range(9)]), EDGE)


def seams(s, form):
    """Form 2: gold in the seams of the brass and down the arms."""
    if form != 2:
        return
    c = s.look
    t = s.on("torso")
    chest = k.Skin([(.548, .150, .140), (.520, .200, .165), (.480, .243, .188), (.425, .262, .203), (.365, .256, .196), (.335, .250, .190)], 2.5)
    for deg in (-62, 62, 118, -118):
        t.add(vm.tube([chest.around(deg, y, .006)[0] for y in (.520, .48, .44, .40, .36, .345)], .0055, 5), c["thread"], ao=False)
    for name, q in (("arm_l", 1), ("arm_r", -1)):
        s.on(name).add(vm.tube([Vector((q * r, y, .012)) for y, r in ((.030, .094), (-.03, .098), (-.09, .088))], .005, 5), c["thread"], ao=False)
        s.on("_fore_" + name[-1]).add(vm.torus(.070, .0055, 20, 5), c["thread"], tr(0, -.085, 0) @ scl(1, 1, 1.07), ao=False)


def orbits(s, form):
    rnd = random.Random(40 + form)
    for i in range(3):
        pen = s.on("_orbits[%d]" % i)
        near, far = ((.40, .50), (.50, .63), (.62, .76))[i]
        n = ((9, 12, 13), (6, 8, 9), (0, 0, 0))[form - 1][i]
        for j in range(n):
            a, d = math.tau * j / n + rnd.uniform(-.3, .3), rnd.uniform(near, far)
            r = rnd.choice((.012, .016, .021, .028)) * (1 - .12 * i)
            col = rnd.choice(("7A6650", "94806A", "5E5148", "A8957C")) if form == 1 else rnd.choice(("3A3036", "57422E", "C07A2C"))
            pen.add(own.rock(100 + 20 * i + j, r), col if r > .02 else col + "n", tr(math.sin(a) * d, rnd.uniform(-.022, .026), math.cos(a) * d) @ rot(x=rnd.uniform(0, 180), y=rnd.uniform(0, 360)), flat=True)
        m = (0, (2, 3, 3), (4, 6, 7))[form - 1]
        for j in range(m[i] if m else 0):
            a, d = math.tau * (j + .5) / m[i] + rnd.uniform(-.25, .25) + i, rnd.uniform(near + .02, far)
            size = rnd.uniform(.016, .023) if form == 2 else rnd.uniform(.017, .026)
            long = 1.6 if form == 2 else 2.6 - .4 * i
            # Drawn long toward the middle, upright so that they show from the side too.
            here = tr(math.sin(a) * d, rnd.uniform(-.015, .035), math.cos(a) * d) @ rot(y=math.degrees(a)) @ rot(x=90)
            st = sky.star(size, .24, 4, size * .55, long)
            pen.add(st, ("FFDF9A", "FFF3D0")[form - 2] + "gn", here, ao=False)
            pen.add(vm.moved(sky.star(size, .24, 4, size * .55, long), rot(y=90)), ("FFDF9A", "FFF3D0")[form - 2] + "gn", here, ao=False)


def build(b, form):
    s = Skin(b, __file__, form)
    s.look = LOOKS[form - 1]
    base(s, form)
    window(s, form)
    lamp(s, form)
    cone(s, form)
    stretched(s, form)
    seams(s, form)
    orbits(s, form)
    s.band("torso", (0, .305, 0), .247, (1, .765), thick=.015 if form < 3 else .013)
    s.band("torso", (0, .600, .004), .152, thick=.013)
    for name in ("arm_l", "arm_r"):
        s.band(name, (0, -.050, 0), .096, (1, 1.03), thick=.012)
    s.light("torso", (0, .345, -.300 if form < 3 else -.196), .19)
    if form > 1:
        b.keep_part("_halo")
    slim(b, .92, 300, skip=("team", "var"))
