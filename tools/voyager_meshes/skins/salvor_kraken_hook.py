"""Kraken Hook (Deep Space): Salvor.

He went down for a wreck and came up with its owner. A brass kraken for a diving
helmet, riveted, with two lit portholes for eyes, fins (_fin_l, _fin_r) and four
arms for a beard (_beard); where the winch stood, six more arms of the real
thing (_arms, _arm_tips) reach out of a brass bulkhead. The hook is a ship's
anchor (_hook).
"""

import math

import numpy as np
import vm
from skinkit import Skin
from skins import _sea_life as sea
from vm import Vector, lerp, rot, smoothstep, tr
from voyagers import o6kit as k

SKIN = ["4A1E78", "7A34A8", "B04CC0", "F0A8E0"]
SUCKER = "F8DCEC"
BRASS, BRASS_DARK, COPPER, VERDE = "D89A3C", "7E4E1C", "B8623A", "4FA890"
IRON = "6E7C92"


def arm(s, node, pts, r0, r1, face, weights=None, segs=8, per=3, first=.10, last=.93, step=2, size=.62):
    """One arm of the kraken, suckers along the side that looks at `face`."""
    bm, paint, line, radii = sea.tentacle(pts, r0, r1, SKIN, segs, per, belly="E88AD0", face=face)
    w = weights(line) if weights else None
    sea.put(s, node, bm, paint, weights=w)
    cups = sea.suckers(line, radii, face, first, last, step, size, segs=6)
    if cups is not None:
        sea.put(s, node, cups, SUCKER, ink=False, weights=w)
    return line, radii


# ------------------------------------------------------------------ the helmet

def mantle_field(p):
    """The kraken's head and mantle, round the sealed helmet."""
    d = k.ell(p, (0, .085, .015), (.238, .215, .232))
    d = k.su(d, k.cap(p, (0, .20, -.015), (0, .47, -.10), .185, .095), .16)
    d = k.su(d, k.cap(p, (0, .44, -.09), (0, .615, -.165), .100, .022), .10)
    m = k.mirror(p)
    return k.su(d, k.ell(m, (.125, .120, .165), (.108, .108, .090)), .05)


def eye_place(q):
    return k.place(Vector((.128 * q, .118, .232)), Vector((.42 * q, .03, 1)))


def on_mantle(yaw, pitch, lift=0.0, center=(0, .22, -.03)):
    return k.on_field(mantle_field, center, yaw, pitch, lift)


def helmet(s):
    h = s.on("head")
    yaws = [360 * i / 30 for i in range(30)]
    pitches = [-58, -36, -20, -6, 6, 18, 30, 42, 54, 65, 76, 84]

    def brass(co):
        n = .5 * math.sin(co[0] * 37 + co[1] * 19) + .5 * math.sin(co[2] * 31 - co[1] * 23 + 1)
        c = sea.blend(sea.rgb(BRASS), sea.rgb(COPPER), .30 + .30 * n + .25 * smoothstep(.25, .60, co[1]))
        return sea.blend(c, sea.rgb(VERDE), .55 * smoothstep(.35, .95, n) + .30 * smoothstep(.0, -.10, co[1]))
    sea.put(s, "head", k.sculpt(mantle_field, (0, .22, -.03), yaws, pitches, .60), brass, metal=True)
    # Seams with rivets: over the top and round the brow.
    for yaw in (40, 90, 140, 220, 270, 320, 180):
        line = [on_mantle(yaw, pt, .002)[0] for pt in range(-10, 82, 13)]
        h.add(vm.tube(line, .009, 4, [.0095] * (len(line) - 1) + [.005]), "F0B85Am")
        for a, b_ in zip(line[:-1], line[1:]):
            p = a.lerp(b_, .5)
            n = (p - Vector((0, p.y - .02, -.05))).normalized()
            side = Vector((0, 1, 0)).cross(n).normalized() * .020
            h.add(vm.ellipsoid(.0078, .0078, .0078, 5, 3), "FFD98Amn", local=tr(*(p + side + n * .001)))
    ring = [on_mantle(360 * i / 28, 14 + 8 * math.cos(math.radians(360 * i / 28)), .003)[0] for i in range(29)]
    h.add(vm.tube(ring, .010, 4), "F0B85Am")
    # Eyes: portholes, lit in the team's color round the rim, a slit of a pupil in each.
    for q in (-1, 1):
        m = eye_place(q)
        h.add(vm.lathe([(.112, -.030), (.116, .000), (.110, .020), (.096, .026), (.088, .016), (.088, -.004)], 24, False, False), "F0B85Am", local=m @ rot(x=90))
        h.add(vm.torus(.101, .0065, 26, 5), "team", local=m @ tr(0, 0, .026) @ rot(x=90))
        h.add(vm.ellipsoid(.088, .088, .040, 18, 8), "D8920Eg", local=m @ tr(0, 0, -.004))
        h.add(vm.ellipsoid(.060, .021, .014, 14, 5), "0A0710b", local=m @ tr(0, 0, .031) @ rot(z=-8 * q))
        h.add(vm.ellipsoid(.012, .014, .006, 7, 5), "FFF6D8n", local=m @ tr(-.034, .036, .032))
        for i in range(8):
            a = 2 * math.pi * (i + .5) / 8
            h.add(vm.ellipsoid(.008, .008, .006, 5, 3), "7E4E1Cmn", local=m @ tr(math.cos(a) * .1135, math.sin(a) * .1135, .010))
        # A heavy lid gives him his temper.
        lid = [m @ Vector((math.sin(a) * .114, math.cos(a) * .112, .012 + .034 * math.cos(a * .9))) for a in [math.radians(-68 + 17 * i) for i in range(9)]]
        h.add(vm.tube(lid, .017, 6, [.007, .014, .018, .020, .021, .020, .018, .014, .007]), "B8783Am")
        # Fins: riveted copper on ribs, a lit line along each edge.
        node = "_fin_l" if q > 0 else "_fin_r"
        rays = []
        for i in range(6):
            a = math.radians((52, 34, 16, -2, -20, -40)[i])
            ln = (.080, .185, .290, .215, .125, .050)[i]
            root = Vector((lerp(-.115, -.045, i / 5) * q, lerp(.130, -.150, i / 5), .010 + .03 * (i / 5)))
            rays.append((root, root + Vector((q * math.cos(a) * ln, math.sin(a) * ln, -.050))))
        bm, paint = sea.fin(rays, ("7E4E1C", "C9763C", "F0B85A"), (0, 0, -.045), 5, .06, .008, 0, .011, "FFD98A", 2)
        sea.put(s, node, bm, paint, metal=True)
        tips = sea.smooth([Vector(b_) + Vector((0, 0, -.045)) for _, b_ in rays], 2)
        s.on(node).add(vm.tube([Vector((p.x * .985, p.y * .985, p.z)) for p in tips], .0075, 5), "team")


def beard(s):
    rows = {0: (-.085, .36, -1), 1: (-.022, .43, -1), 2: (.022, .41, 1), 3: (.085, .37, 1)}
    for i, (drift, ln, way) in rows.items():
        pts = [(0, .060, -.060), (drift * .12, .005, .020), (drift * .35, -ln * .28, .062), (drift * .70 - .014 * way, -ln * .62, .072), (drift, -ln * .90, .080), (drift + .036 * way, -ln, .098),
               (drift + .074 * way, -ln * .93, .112), (drift + .070 * way, -ln * .84, .118)]
        arm(s, "_beard[%d]" % i, [Vector(p) for p in pts], .050, .010, Vector((-.45 * way, .1, 1)), per=2, first=.26, size=.58, segs=6)


# ------------------------------------------------------------------ the arms on his back

MID = ((.27, .27, .02), (.38, .06, .06), (.36, -.13, .08))
BIG = (((-.10, -.02, .06), (0, 0, 0), (.13, .10, -.06), MID[0], (.40, .47, .10), (.47, .63, .14), (.40, .74, .15), (.28, .73, .13), (.25, .64, .11), (.32, .60, .10)),
       ((-.10, 0, .06), (0, 0, 0), (.17, .00, -.05), MID[1], (.56, .19, .15), (.63, .35, .19), (.56, .46, .20), (.45, .43, .19), (.45, .34, .18), (.52, .32, .17)),
       ((-.10, .02, .06), (0, 0, 0), (.16, -.09, -.04), MID[2], (.54, -.10, .18), (.64, .02, .24), (.60, .13, .26), (.50, .12, .25), (.49, .04, .24), (.55, .01, .23)))


def arms(s):
    b = s.b
    for i in range(6):
        q = 1 if i < 3 else -1
        node, tip = "_arms[%d]" % i, "_arm_tips[%d]" % i
        pts = [Vector((x * q, y, z)) for x, y, z in BIG[i % 3]]

        def weights(line, node=node, tip=tip):
            at = 3 * 3      # MID is the fourth point, three steps between points
            near = lambda co: min(range(len(line)), key=lambda j: (line[j] - co).length_squared)
            f = lambda co: smoothstep(at - 3, at + 3, near(co))
            return vm.blend((vm.rigid(b.bone(node)), lambda co: 1 - f(co)), (vm.rigid(b.bone(tip)), f))
        # Suckers face forward and in, toward whoever is in front of him.
        arm(s, node, pts, (.078, .074, .070)[i % 3], .013, Vector((-.55 * q, .25, 1)), weights, segs=7, per=3, first=.22, step=2, size=.72)


def bulkhead(s):
    """A ship's plate where the winch was, a brass collar round each arm's root."""
    t = s.on("torso")
    t.add(vm.slab(k.chamfered(.62, .50, .09), .075, .010, 1), IRON + "m", local=tr(0, .500, -.232), flat=True)
    t.add(vm.slab(k.chamfered(.50, .38, .07), .030, .008, 1), BRASS_DARK + "m", local=tr(0, .500, -.280), flat=True)
    for i in range(12):
        a = 2 * math.pi * (i + .5) / 12
        x, y = max(min(math.cos(a) * .36, .282), -.282), max(min(math.sin(a) * .30, .222), -.222)
        t.add(vm.ellipsoid(.013, .013, .009, 6, 3), "F0B85Am", local=tr(x, .500 + y, -.272))
    for q in (-1, 1):
        for y in (.62, .50, .38):
            m = k.place(Vector((.215 * q, y, -.296)), Vector((.55 * q, 0, -1)))
            t.add(vm.lathe([(.088, -.020), (.092, .010), (.080, .024), (.066, .016)], 12, False, False), BRASS + "m", local=m @ rot(x=90))
    # The lit bar on his back stays, and a valve wheel under it.
    t.add(k.block(.150, .330, .030, .006), "20242C", local=tr(0, .500, -.300), flat=True)
    for y in (.60, .50, .40):
        t.add(k.block(.120, .042, .020, .005), "team", local=tr(0, y, -.316), flat=True)
    for q in (-1, 1):
        t.add(vm.tube(sea.smooth([Vector((.250 * q, .700, -.240)), Vector((.235 * q, .735, -.10)), Vector((.228 * q, .690, .06)), Vector((.215 * q, .60, .185))], 3), .017, 7), "7A4B2C")
        t.add(k.block(.050, .050, .020, .005), "F0B85Am", local=tr(.214 * q, .590, .205) @ rot(x=-10), flat=True)
    # Brass shoulder plates with a lit edge.
    for q, node in ((1, "arm_l"), (-1, "arm_r")):
        p = s.on(node)
        p.add(vm.loft([(.105, .030, .040, 2.2), (.085, .090, .105, 2.2), (.030, .128, .142, 2.2), (-.045, .142, .156, 2.2)], 16, cap0=.4, cap1=0), "C98A3Cm", local=tr(.020 * q, .010, 0) @ rot(z=-10 * q))
        p.add(vm.band(-.062, -.040, .143, .157, 2.2, .014, 18), "team", local=tr(.020 * q, .010, 0) @ rot(z=-10 * q))
        for i in range(8):
            a = math.pi * (i + .5) / 4
            p.add(vm.ellipsoid(.0095, .0095, .0095, 5, 3), "FFD98Amn", local=tr(.020 * q, .010, 0) @ rot(z=-10 * q) @ tr(math.cos(a) * .137, -.018, math.sin(a) * .151))
    for node, p, n, r in (("arm_l", (.13, .045, .05), (1, .6, .4), .024), ("arm_l", (.12, .065, .015), (1, .8, 0), .017), ("torso", (-.27, .27, .13), (-1, 0, .5), .026), ("torso", (.28, .24, .10), (1, 0, .5), .022)):
        bm, paint = sea.barnacle(r, 1.0, 5)
        sea.put(s, node, bm, paint, local=k.place(Vector(p), Vector(n)) @ rot(x=90), ink=False)


def anchor(s):
    p = s.on("_hook")
    steel = lambda co: sea.blend(sea.rgb("8C9AB0"), sea.rgb("4A566A"), .45 + .4 * math.sin(co[0] * 40 + co[1] * 33))
    turn = rot(y=20)
    add = lambda bm, c, m=None, **kw: p.add(bm, c, local=turn @ m if m is not None else turn, **kw)
    add(vm.torus(.056, .013, 18, 6), "8C9AB0m", tr(0, -.045, 0) @ rot(x=90))
    add(vm.loft([(-.085, .024, .020, 3), (-.12, .030, .026, 3), (-.34, .034, .028, 3), (-.585, .044, .034, 3)], 10, cap0=.3, cap1=.3), "7C8AA0m")
    # A wooden stock across it, bound in brass.
    add(vm.loft([(-.200, .014, .014, 3), (-.17, .020, .020, 3), (0, .030, .030, 3), (.17, .020, .020, 3), (.200, .014, .014, 3)], 8, cap0=0, cap1=0, axis='z'), "7A4320", tr(0, -.150, 0))
    for z in (-.10, .10):
        add(vm.torus(.028, .007, 12, 4), "F0B85Am", tr(0, -.150, z) @ rot(x=90))
    curve = [Vector((math.sin(a) * .285, -.330 - math.cos(a) * .270, 0)) for a in [math.radians(-82 + 16.4 * i) for i in range(11)]]
    add(vm.tube(curve, .03, 9, [.018, .024, .029, .033, .038, .042, .038, .033, .029, .024, .018]), "7C8AA0m")
    for q in (-1, 1):
        # A fluke: a broad spade with its point up and out.
        fluke = vm.slab([(-.066, -.040), (.066, -.040), (.052, .030), (0, .120), (-.052, .030)], .022, .006, 1)
        add(fluke, "A9B8CEm", tr(.262 * q, -.330, 0) @ rot(z=-14 * q) @ rot(y=90), flat=True)
        add(vm.tube([Vector((.282 * q, -.30, 0)), Vector((.292 * q, -.245, 0)), Vector((.300 * q, -.195, 0))], .014, 6, [.018, .013, .004]), "C8D6EAm")
    add(vm.lathe([(.030, -.630), (.050, -.600), (.050, -.575), (.034, -.555)], 12), "F0B85Am")
    # Old rope round the shank, and one small arm that would not let go.
    for i in range(4):
        add(vm.torus(.040, .010, 12, 5), "C9A46A" if i % 2 else "A8824A", tr(0, -.225 - .017 * i, 0) @ rot(z=6))
    pts = [Vector((math.sin(a) * r, y, math.cos(a) * r)) for a, r, y in [(1.1 + i * .82, lerp(.062, .050, i / 11), lerp(-.560, -.300, i / 11)) for i in range(12)]]
    arm(s, "_hook", [turn @ v for v in [Vector((.17, -.560, .050)), Vector((.10, -.600, .066))] + pts], .030, .009, Vector((0, .2, 1)), segs=6, per=2, first=.1, step=3)
    for x, y, r in ((.115, -.590, .024), (-.150, -.565, .026), (-.105, -.592, .018)):
        bm, paint = sea.barnacle(r, 1.0, 5)
        sea.put(s, "_hook", bm, paint, local=turn @ k.place(Vector((x, y + .038, .012)), Vector((-x, .8, .3))) @ rot(x=90), ink=False)


def build(b):
    s = Skin(b, __file__)
    s.body(drop=list(range(65, 87)) + list(range(130, 148)) + [158, 159, 160, 161, 162, 163] + list(range(164, 198)) + list(range(207, 217)))
    helmet(s)
    beard(s)
    bulkhead(s)
    arms(s)
    anchor(s)
