"""Moon Landing (Flagship): Astronaut, from the school play to the Moon.

Form 1, School Play: a cardboard box with crayon buttons, dryer hose for arms
and legs, a box for a helmet round the real visor, and two soda bottle rockets
with paper flames. Paper stars hang off him on strings.
Form 2, Flight Suit: a white flight suit with big blue and orange couplings and
hoses, and a flag worn as a cape, hung from its own pole.
Form 3, Moonlight: the suit is cut from moonlight. A crater's rim is his crown,
two small moons are his shoulders, a crescent stands behind his head, the
Moon's phases run along the cape and a marble of an Earth floats beside him.
"""

import math

import numpy as np
import vm
from skinkit import Skin, rgb, turned
from skins import _heroes as h
from vm import Vector, lerp, rot, scl, smoothstep, tr
from voyagers import o6kit as k

CARD, CARD2, EDGE = "C99A62", "B98750", "8F6236"
FOIL = "D6DDE6m"
TAPE = "EDE6D2"
PAPER = "FFF6DC"
INKY = "2B2F45"
NAVY, GOLD, WHITE = "1D2C6B", "F0BE4A", "F6F7FA"
CRAYON = ("F2A32C", "3D7BE0", "8A4FD0", "F27F3D", "F4D03A")


def build(b, form):
    s = Skin(b, __file__, form)
    (play, flight, moonlight)[form - 1](s, b)


# ------------------------------------------------------------------ form 1

def play(s, b):
    gone = list(range(9, 34)) + list(range(34, 56)) + list(range(97, 106)) + list(range(112, 121)) + list(range(56, 62)) + list(range(80, 86))
    gone += list(range(72, 80)) + [96, 65, 89] + list(range(152, 154)) + list(range(159, 171)) + [1, 2, 3, 57, 81]

    def change(p):
        if p["i"] == 0:
            p["role"], p["color"] = "rgb:FFFFFF+metal+ink", lambda co: rgb("B9C2CE")    # foil trousers
        return True
    s.body(drop=gone, change=change)
    t = s.on("torso")
    # The box: panels, a folded edge at the arm holes, tape along the seams.
    t.add(k.block(.47, .50, .40, .010), CARD, tr(0, .455, -.005), flat=True)
    t.add(k.block(.40, .05, .34, .008), CARD2, tr(0, .72, -.005), flat=True)
    for z, y0 in ((.199, 1), (-.209, -1)):
        t.add(k.block(.43, .012, .006, .002), EDGE + "n", tr(0, .24, z), flat=True)
        t.add(k.block(.055, .50, .006, .002), TAPE + "n", tr(0 if z < 0 else -.19, .455, z) @ rot(z=2), flat=True)
    for x in (-.238, .238):
        t.add(k.block(.008, .06, .40, .002), TAPE + "n", tr(x, .66, -.005) @ rot(x=3), flat=True)
    # Crayon buttons, a dial with a needle, a drawn window.
    z = .200
    for i, (x, y, r) in enumerate(((-.115, .60, .036), (-.02, .615, .030), (.065, .60, .036), (.145, .615, .026), (-.13, .345, .028))):
        t.add(vm.cylinder(r + .009, r + .009, .006, 12), INKY + "n", tr(x, y, z) @ rot(x=90))
        t.add(vm.cylinder(r, r * .94, .016, 12), CRAYON[i % 5], tr(x, y, z) @ rot(x=90), flat=True)
    t.add(vm.cylinder(.066, .066, .008, 16), PAPER, tr(.085, .455, z) @ rot(x=90))
    for a in range(-60, 61, 30):
        t.add(k.bar(.006, .018, .003), INKY + "n", tr(.085, .455, z + .010) @ rot(z=-a) @ tr(0, .050, 0))
    t.add(k.bar(.010, .052, .004), CRAYON[3] + "n", tr(.085, .455, z + .011) @ rot(z=-34) @ tr(0, .020, 0))
    t.add(k.block(.13, .10, .008, .003), PAPER, tr(-.075, .468, z + .003) @ rot(z=-4), flat=True)
    line = [Vector((-.125 + .012 * i, .468 + .026 * (-1) ** i * (1 if i % 3 else .3), z + .010)) for i in range(9)]
    t.add(vm.tube(line, .004, 4), CRAYON[1] + "n")
    # A patch of blue cloth sewn over one corner, with big stitches.
    t.add(k.block(.12, .10, .010, .003), "5B7FC8", tr(.15, .305, z + .002) @ rot(z=12), flat=True)
    for i in range(4):
        for y in (.052, -.052):
            t.add(k.bar(.010, .020, .004), PAPER + "n", tr(.15, .305, z + .008) @ rot(z=12) @ tr(-.045 + .030 * i, y, 0))
    # String belt over the team light.
    t.add(vm.torus(.245, .010, 24, 5), "D9C49A", tr(0, .145, 0) @ scl(1, 1, .76))
    # Dryer hose arms and legs.
    for name, side in (("arm_l", 1), ("arm_r", -1)):
        p = s.on(name)
        p.add(h.crumple(h.duct([(0, .055, 0), (0, -.24, 0), (0, -.50, 0)], .102, 11, r1=.082), .003, 20, side), FOIL)
        p.add(vm.ellipsoid(.100, .055, .100, 12, 6), FOIL, tr(0, .055, 0))
        p.add(k.block(.03, .11, .115, .004), TAPE, tr(.092 * side, -.30, 0) @ rot(z=2 * side, x=8), flat=True)
    for name, side in (("leg_l", 1), ("leg_r", -1)):
        p = s.on(name)
        p.add(h.crumple(h.duct([(0, .02, 0), (0, -.34, 0), (0, -.70, 0)], .122, 13, r1=.104), .003, 20, side + 4), FOIL)
        # Knee pads cut from an egg box.
        for d in (-.046, .046):
            p.add(turned([(.052, 0), (.040, .034), (.022, .044), (0, .046)], 10), "A9B0C4", tr(d, -.44, .098) @ rot(x=90))
        # A star sticker on the toe of the rubber boots.
        p.add(h.star(5, .042, .019, .006, puff=.006), "3D7BE0", tr(0, -.815, .188) @ rot(x=-38), flat=True)
    head_box(s)
    rockets(s)
    dangling(s, "paper")


def head_box(s):
    p = s.on("head")
    # The visor is the real one; everything round it is card and foil.
    p.add(k.block(.52, .47, .36, .012), CARD, tr(0, .012, -.085), flat=True)
    for x, a in ((-.20, 16), (.20, -13)):
        p.add(k.block(.17, .010, .33, .003), CARD2, tr(x * 1.02, .262, -.085) @ rot(z=a), flat=True)
    p.add(k.block(.30, .008, .062, .002), TAPE, tr(0, .252, -.05), flat=True)
    ring = [Vector((math.copysign(abs(math.cos(a)) ** .62, math.cos(a)) * .205, .010 + math.copysign(abs(math.sin(a)) ** .62, math.sin(a)) * .142, .118)) for a in np.linspace(0, 2 * math.pi, 28, endpoint=False)]
    p.add(h.crumple(vm.tube(ring + ring[:1], .026, 7), .004, 30), FOIL)
    p.add(vm.lathe([(.18, -.235), (.205, -.20), (.18, -.19)], 18), FOIL)
    for x, y, r, c in ((-.215, .175, .036, 0), (.205, -.165, .034, 4), (.215, .185, .022, 1)):
        p.add(h.star(5, r, r * .45, .006, 12 * c, .006), CRAYON[c], tr(x, y, .100), flat=True)
    for d in (-1, 1):
        # Paper plate ear cups with a bottle cap in the middle.
        p.add(turned([(0, .0), (.055, .0), (.088, .020), (.092, .014), (.055, -.010), (0, -.010)], 16), PAPER, tr(.262 * d, -.01, -.08) @ rot(z=-90 * d))
        p.add(vm.cylinder(.030, .026, .020, 10), CRAYON[1], tr(.262 * d, -.01, -.08) @ rot(z=-90 * d))
        p.add(h.star(5, .055, .025, .006, puff=.006), CRAYON[4], tr(.263 * d, .15, -.10) @ rot(y=90 * d, x=0), flat=True)
    p.add(h.star(5, .115, .050, .006, puff=.010), GOLD, tr(0, .03, -.268) @ rot(y=180), flat=True)
    s.light("head", (0, -.150, -.268), .30)


def rockets(s):
    t = s.on("torso")
    for i, (d, body, lid) in enumerate(((1, "4C8AE8", "F2A32C"), (-1, "8A4FD0", "F4D03A"))):
        at = tr(.118 * d, .19, -.300)
        t.add(turned([(.030, 0), (.034, .03), (.060, .07), (.088, .12), (.092, .16), (.084, .20), (.092, .24), (.092, .38), (.078, .43), (.040, .46), (0, .465)], 14), body, at)
        t.add(turned([(0, .455), (.060, .43), (.044, .50), (0, .56)], 12), lid, at)
        t.add(vm.torus(.092, .008, 14, 5), FOIL, at @ tr(0, .20, 0))
        t.add(turned([(.052, -.030), (.040, .012), (.034, .012), (.044, -.030)], 12), FOIL, at)
        for a in (70, 180, 290):
            t.add(vm.slab([(0, 0), (.055, -.045), (.055, .01), (0, .09)], .008, .002, 1), CARD2, at @ rot(y=a * d) @ tr(.085, .09, 0), flat=True)
        f = s.on("_vents[%d]" % (1 if d > 0 else 0))
        # Paper flames; the vent pivot is upside down.
        for q, (c, r) in enumerate((("F27F3D", 1.0), ("FFD23E", .62))):
            pts = [(-.052, -.08), (.052, -.08), (.066, .02), (.034, -.005), (.040, .10), (.012, .045), (0, .15), (-.016, .05), (-.044, .11), (-.034, 0), (-.066, .03)]
            for turn in (0, 90):
                f.add(vm.slab([(x * r, (y + .08) * r - .08) for x, y in pts], .010 - .002 * q + .006 * q, .002, 1), c, rot(y=turn + 20), flat=True)
    t.add(k.block(.40, .060, .035, .006), TAPE, tr(0, .46, -.375), flat=True)
    t.add(k.block(.40, .060, .15, .006), TAPE, tr(0, .46, -.285), flat=True)
    s.light("torso", (0, .33, -.405), .26)


def dangling(s, how):
    """Stars on strings from both shoulders."""
    for q, d in (("_star_l", 1), ("_star_r", -1)):
        p = s.on(q)
        p.add(vm.tube([(0, 0, 0), (.012 * d, -.09, 0), (0, -.17, 0)], .004, 4), "E9E0C8n")
        p.add(h.star(5, .072, .032, .008, 8 * d, .014), PAPER if d > 0 else "FFD94E", tr(0, -.235, 0) @ rot(y=25 * d), flat=True)
        p.add(h.star(5, .042, .018, .006, -14 * d, .008), "BFD4FF" if d > 0 else PAPER, tr(.02 * d, -.105, .01) @ rot(y=-30 * d), flat=True)


# ------------------------------------------------------------------ the cape

def folds(s):
    """The cape's lower half bends on its second joint."""
    a, c = s.b.bone("_cape"), s.b.bone("_cape_low")

    def rule(co):
        w = smoothstep(-.34, -.66, co[1])
        return {a: 1 - w, c: w}
    return rule


def drape(top, long, w0, w1, blow, pack=1.0, z0=.12, wave=.026):
    """A cape over the life-support pack, in the torso's space."""
    def at(u, t):
        w = lerp(w0, w1, math.sqrt(max(t, 0)))
        x = u * w
        over = smoothstep(.41 + .5 * t * t, .23 - .16 * t * t, abs(x)) * smoothstep(0, .05, t) * pack
        z = z0 + .290 * over + .10 * smoothstep(0, .3, t) * (1 - over) + blow * t * t + wave * math.cos(u * 8.4) * smoothstep(.15, 1, t)
        return Vector((x, top - long * t + .05 * -u * u * (1 - t), -z))
    return at


def flight(s, b):
    s.body(drop=[20, 21, 22] + list(range(23, 32)) + list(range(73, 80)) + [160, 161, 171, 172, 173, 174, 40, 41, 35, 36, 37, 38, 39])
    t = s.on("torso")
    # Couplings on the chest and hoses that run round to the pack.
    for i, (x, y, c) in enumerate(((.105, .555, "2F62D9"), (.105, .435, "F07A2A"), (-.105, .435, "2F62D9"), (.0, .345, "F07A2A"))):
        at = tr(x, y, .185) @ rot(x=90 - 8, z=-x * 90)
        t.add(turned([(.046, 0), (.046, .018), (.036, .024), (.036, .050), (.026, .056), (0, .056)], 14), "C5CCD6m", at)
        t.add(vm.torus(.041, .010, 14, 5), c, at @ tr(0, .026, 0))
    for d, y, c in ((1, .555, "E9ECF2"), (1, .435, "E9ECF2"), (-1, .435, "E9ECF2")):
        t.add(h.duct([(.105 * d, y, .225), (.20 * d, y + .01, .265), (.285 * d, y - .055, .16), (.285 * d, y - .08, -.02), (.21 * d, y - .05, -.20)], .024, 13, 6, .16), c)
    # Ringed neck, wrist and boot couplings.
    t.add(turned([(.185, .690), (.215, .690), (.222, .712), (.215, .735), (.185, .735)], 24), "2F62D9", scl(1, 1, .93))
    for name, c in (("arm_l", "2F62D9"), ("arm_r", "F07A2A")):
        s.on(name).add(turned([(.075, -.548), (.096, -.548), (.102, -.530), (.096, -.512), (.075, -.512)], 16), c)
    for name, d in (("arm_l", 1), ("arm_r", -1)):
        p = s.on(name)
        # Soft pressure rolls at the shoulder and elbow.
        for y, r in ((-.150, .108), (-.215, .104), (-.262, .101), (-.309, .100), (-.355, .098)):
            p.add(vm.torus(r - .022, .026, 14, 5), WHITE, tr(0, y, 0) @ scl(1, .9, 1))
    for name, d in (("leg_l", 1), ("leg_r", -1)):
        p = s.on(name)
        for y, r in ((-.375, .126), (-.425, .124), (-.475, .124), (-.525, .122), (-.572, .120)):
            p.add(vm.torus(r - .024, .030, 14, 5), WHITE, tr(0, y, .004) @ scl(1, .9, 1.04))
        p.add(k.block(.020, .17, .15, .006), WHITE, tr(.122 * d, -.20, .01), flat=True)
        p.add(k.block(.024, .045, .158, .006), "AEB7C6", tr(.123 * d, -.13, .01), flat=True)
    helm = s.on("head")
    # Sun shades on the visor: a lifted hood and two blinkers.
    rows = [[Vector((math.sin(a) * r, y, math.cos(a) * r * 1.0)) for y, r in ((.120, .262), (.165, .270), (.205, .235), (.235, .150))] for a in np.radians(np.linspace(-82, 82, 13))]
    helm.add(vm.merge(*k.shell(rows, .016)), WHITE)
    for d in (-1, 1):
        rows = [[Vector((math.sin(a) * r * d, y, math.cos(a) * r)) for y, r in ((-.10, .262), (0, .276), (.115, .268))] for a in np.radians((58, 72, 86, 100))]
        helm.add(vm.merge(*k.shell(rows, .014)), WHITE)
        helm.add(vm.cylinder(.040, .036, .022, 12), "F0BE4Am", tr(.268 * d, .10, -.02) @ rot(z=-90 * d))
    # The pole and the flag.
    c = s.on("_cape", folds(s), like="torso")
    c.add(vm.moved(vm.cylinder(.014, .014, .98, 8), tr(-.49, .765, -.20) @ rot(z=-90)), GOLD + "m")
    for d in (-1, 1):
        c.add(vm.ellipsoid(.030, .030, .030, 10, 6), GOLD + "m", tr(.50 * d, .765, -.20))
        t.add(k.block(.050, .09, .06, .008), "C5CCD6m", tr(.14 * d, .735, -.18), flat=True)
    at = flag_at
    us, ts = [lerp(-1, 1, i / 26) for i in range(27)], [i / 18 for i in range(19)]

    def paint(u, t):
        if abs(u) > .93 or t > .965:
            return rgb(GOLD)
        # Two broad white bands across a navy field.
        return rgb(WHITE) if .56 < t < .66 or .76 < t < .86 else rgb(NAVY)
    h.cloth(c, at, us, ts, paint, rgb_paint("14204F"))
    c.add(h.wrap(at, h.crescent(.175, .012, spin=-18), .08, .27, 2.1, .86), WHITE + "n", flat=True)
    for x, y, r in ((.13, .035, .055), (.19, .135, .034), (.20, -.085, .034), (-.24, .15, .030), (-.26, -.12, .030)):
        c.add(h.wrap(at, vm.moved(h.star(5, r, r * .42, .012), tr(x, y, 0)), .08, .27, 2.1, .86), GOLD + "n", flat=True)
    team_hem(c, at, .905, .945)
    pack_light(s)


def flag_at(u, t):
    """The flag: square, stiff with its wire, and still rippling as they left it."""
    w = .47 + .02 * t
    over = smoothstep(.44, .24, abs(u * w)) * smoothstep(0, .10, t) * smoothstep(1.05, .72, t)
    z = .20 + .19 * over + .16 * t * t + (.020 + .026 * t) * math.sin(u * 7.5 + t * 2.2) * smoothstep(0, .15, t)
    return Vector((u * w, .755 - 1.20 * t, -z))


def rgb_paint(x):
    c = rgb(x)
    return lambda co: c


def team_hem(pen, at, t0, t1, reach=.80):
    rows = [[Vector(at(u, t)) + Vector((0, 0, -.018)) for t in (t0, t1)] for u in [lerp(-reach, reach, i / 22) for i in range(23)]]
    pen.add(vm.merge(*k.shell(rows, .010)), "team")


def pack_light(s):
    s.on("torso").add(k.block(.09, .035, .02, .005), "team", tr(-.10, .60, .195), flat=True)


# ------------------------------------------------------------------ form 3

def moonlight(s, b):
    ray = ("6F87D8", "A9C0F6", "E6F0FF", "FFFFFF")

    def change(p):
        if p["role"] in ("hull+ink",) or p["role"].startswith("rgb:F3EEE2"):
            place = p["place"].copy()
            p["role"] = "rgb:FFFFFF+bright+ink"
            p["color"] = lambda co: h.ramp(ray, ((place @ co).y - .05) / 1.75)
        return True
    s.body(drop=list(range(10, 33)) + [35, 36, 37, 38, 39, 40, 41] + list(range(72, 80)) + [96] + list(range(159, 175)) + list(range(43, 47)) + list(range(48, 52)), change=change)
    t = s.on("torso")
    # A little crater with a light in it over the heart.
    t.add(turned([(.080, 0), (.074, .020), (.052, .026), (.040, .010), (0, .004)], 16), "B9C6E8", tr(0, .53, .190) @ rot(x=82))
    t.add(vm.cylinder(.038, .038, .004, 14), "FFF3C4g", tr(0, .53, .200) @ rot(x=82))
    for i in range(7):
        a = math.radians(-60 + 20 * i)
        t.add(h.star(4, .016, .006, .003, puff=.003), "FFF3C4g", tr(math.sin(a) * .135, .53 - math.cos(a) * .125, .206) @ rot(x=-6))
    h.bright(t, turned([(.182, .690), (.232, .700), (.246, .735), (.225, .775), (.180, .760)], 24), h.fade(("93A8E6", "FFFFFF"), .69, .775), scl(1, 1, .93))
    # Shoulders: two small moons.
    pits = [((.9, .5, .25), .42, .022), ((.35, .85, .5), .30, .016), ((.4, .35, .9), .33, .018), ((.65, .75, -.5), .34, .018), ((.95, -.05, -.35), .25, .013), ((.1, .97, -.2), .22, .012), ((.95, .1, .6), .20, .011), ((.2, .5, -.85), .3, .015)]
    for name, d in (("arm_l", 1), ("arm_r", -1)):
        p = s.on(name)
        field = h.pitted((0, 0, 0), .150, [((x * d, y, z), a, c) for (x, y, z), a, c in pits])
        bm = k.sculpt(field, (0, 0, 0), [360 * i / 30 for i in range(30)], [-35 + 125 * j / 15 for j in range(15)] + [88], .25)
        lo, hi = rgb("7D8FC4"), rgb("FFFFFF")
        h.bright(p, bm, lambda co: h.mix(lo, hi, (Vector(co).length - .138) / .020), tr(.020 * d, -.005, 0))
        p.add(vm.torus(.128, .012, 20, 5), "F6D98Am", tr(.02 * d, -.090, 0))
    crown(s)
    cape3(s)
    # The marble.
    e = s.on("_earth")
    lands = ((.5, .5, .7), (-.7, .2, .6), (.1, -.6, .8), (-.3, .6, -.7), (.8, -.3, -.4), (-.8, -.4, -.3))
    from mathutils import noise

    def world(co):
        n = Vector(co).normalized()
        f = noise.noise(n * 1.9 + Vector((4, 2, 1))) + .4 * noise.noise(n * 4.5)
        c = rgb("2E7BE8") if f < .10 else rgb("E8C878") if f < .16 else rgb("6FA36A")
        w = noise.noise(n * 3.1 + Vector((1, 9, 5)))
        return (1, 1, 1) if w > .24 or abs(n.y) > .90 else c
    h.bright(e, vm.ellipsoid(.092, .092, .092, 24, 16), world)
    dangle = s.on("_star_l"), s.on("_star_r")
    for p, d in zip(dangle, (1, -1)):
        p.add(vm.tube([(0, 0, 0), (.010 * d, -.10, 0), (0, -.20, 0)], .004, 4), "CFE0FFg")
        p.add(h.star(4, .060, .018, .006, puff=.010), "FFF3C4g", tr(0, -.225, 0) @ rot(y=20 * d))
        p.add(h.star(4, .032, .010, .004, puff=.006), "FFFFFFg", tr(.008 * d, -.115, 0) @ rot(y=-30 * d))


def crown(s):
    p = s.on("_crown", like="head")
    ray = h.fade(("7C90D4", "E8F0FF", "FFFFFF"), .10, .36)
    # The rim: a broken ring of rock, highest over the brow, open in the middle.
    n, r = 13, h.rng(4)
    for i in range(n):
        a = 2 * math.pi * i / n
        tall = .115 + .065 * max(0, math.cos(a)) + r.uniform(-.018, .022)
        c, sn = math.cos(a), math.sin(a)
        f = Vector((sn, 0, c))
        o = [f * .170 + Vector((0, .085, 0)), f * .245 + Vector((0, .075, 0))]
        side = Vector((c, 0, -sn))
        pts = [q + side * w for q in o for w in (-.056, .056)]
        pts += [f * .212 + Vector((0, .11 + tall * .62, 0)) + side * w for w in (-.040, .030)] + [f * .250 + side * r.uniform(-.02, .02) + Vector((0, .105 + tall, 0))]
        h.bright(p, k.shard(pts, .005), ray, flat=True)
    p.add(vm.torus(.232, .014, 26, 6), "F6D98Am", tr(0, .092, 0))
    p.add(vm.ellipsoid(.172, .030, .172, 18, 6), "FFF3C4g", tr(0, .180, 0))
    # A crescent behind the head.
    m = tr(0, .02, -.265)
    p.add(h.crescent(.400, .020, .84, .34, 26, -28), "FFF3C4g", m, flat=True)
    p.add(h.crescent(.418, .014, .90, .30, 26, -28), "F6D98Am", m @ tr(0, -.002, -.010), flat=True)


def cape3(s):
    c = s.on("_cape", folds(s), like="torso")
    at = drape(.752, 1.44, .285, .600, .19)
    us, ts = [lerp(-1, 1, i / 28) for i in range(29)], [0, .02, .05] + [lerp(.10, 1, j / 16) for j in range(17)]
    stops = ("0E1540", "1B2A78", "3E5CC8", "A8C4FF", "FFFFFF")

    def paint(u, t):
        if abs(u) > .95:
            return rgb("F6D98A")
        return h.ramp(stops, (t - .16) / .84 + .05 * math.cos(u * 8.4))
    h.cloth(c, at, us, ts, paint, h.fade(("DCE8FF", "2A3C94"), -.6, .5), lit=True)
    # The phases, new to full to new.
    for i, x in enumerate((-.52, -.30, 0, .30, .52)):
        r = (.040, .056, .095, .056, .040)[i]
        bm = vm.cylinder(r, r, .012, 18) if i == 2 else None
        if bm is not None:
            bm = vm.moved(bm, rot(x=90))
        else:
            bm = h.crescent(r, .012, (.80, .95, 0, .95, .80)[i], .42, 14, 0 if i < 2 else 180)
        c.add(h.wrap(at, bm, x, .40 - .10 * (1 - abs(x) * 1.6), 2.2, .69), "FFF3C4g", flat=True)
    r = h.rng(8)
    for _ in range(26):
        u, t = r.uniform(-.85, .85), r.uniform(.06, .72)
        if .22 < t < .48 and abs(u) < .7:
            continue
        q = r.uniform(.010, .022)
        c.add(h.wrap(at, h.star(4, q, q * .3, .004), u, t, 2.0, .69), "EAF4FFg")
    team_hem(c, at, .845, .880, .74)
