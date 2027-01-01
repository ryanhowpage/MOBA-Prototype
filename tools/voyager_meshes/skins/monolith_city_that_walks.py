"""City That Walks (Flagship): Monolith.

He started as a one-bedroom: a brick house with a round lit window where the
core was. At level 6 he is a street of three row houses, each with its own
color, gable and shop, and at level 12 a night skyline with a clock tower,
elevated trains running round it and an airship over the roofs. The corner
lights are his own, and stay the team's.
"""

import math
import random

import vm
from skinkit import Skin
from skins import _worlds as w
from vm import Vector, lerp, rot, scl, tr
from voyagers import o6kit as k

STRIPS = [30, *range(37, 45), *range(55, 63), 166, 167]
JOINTS = [0, 1, 13, 14]
CORE = "var:_core_mat"
STONE, STONE_DK = "CFC6B4", "8D8578"


def feet(s, brick, tones, toe, lit=None):
    """A brick pier on each leg, standing on a doorstep."""
    for i in (0, 1):
        p = s.on("_legs[%d]" % i)
        p.add(k.block(.29, .25, .33, .008), brick, tr(0, -.20, 0), flat=True)
        for n in range(4):
            off, wide = (.166, .28) if n % 2 == 0 else (.146, .32)
            if lit:
                w.grid(p, w.side(n, off, 0, -.20), 3, 2, .050, .062, .082, .096, seed=i * 4 + n, lit=.7, colors=lit)
            else:
                w.bricks(p, w.side(n, off, 0, -.20), wide, .22, tones, 9, seed=i * 4 + n)
        p.add(k.block(.36, .050, .42, .008), toe, tr(0, -.345, .02), flat=True)
        p.add(k.block(.42, .075, .50, .010), w.shade(toe, -.18), tr(0, -.405, .04), flat=True)


def storeys(s):
    """Which floor a point of the building moves with, in the slab's space."""
    return w.storeys(s.b, "_slab", ["_floors[%d]" % i for i in range(3)], ((.350, .862, 1.400), (.300, .690, 1.350), (.262, .700, 1.300))[s.form - 1])


def core_window(p, r, y, z, frame):
    """The round window he glows from."""
    p.add(vm.moved(vm.lathe([(r + .055, 0), (r + .055, .030), (r + .02, .045), (r, .030), (r, 0)], 24, False, False), rot(x=90)), frame, tr(0, y, z))
    p.add(vm.moved(vm.cylinder(r, r, .012, 24), rot(x=90)), CORE, tr(0, y, z + .004))


# ---------------------------------------------------------------- form 1: a brick house

def house(s):
    p = s.on("_slab", storeys(s))
    wall, tones = "B4573A", ("C96B48", "A04A30", "8E4230", "D88258")
    p.add(k.block(.95, 1.26, .53, .006), wall, tr(0, .80, .01), flat=True)
    p.add(k.block(1.06, .26, .64, .012), STONE_DK, tr(0, .13, .01), flat=True)
    p.add(k.block(1.02, .035, .60, .005), STONE, tr(0, .335, .01), flat=True)
    front, back = w.side(0, .275, 0, .88), w.side(2, .255, 0, .88)
    w.bricks(p, front, .84, 1.06, tones, 44, 3, out=[(0, -.24, .34, .62), (0, .27, .46, .46), (.31, -.28, .26, .40), (-.31, -.28, .26, .40), (.32, .27, .24, .40), (-.32, .27, .24, .40)])
    w.bricks(p, back, .84, 1.06, tones, 40, 4, out=[(0, -.24, .16, .50), (.27, .22, .30, .40), (-.27, .22, .30, .40)])
    for n in (1, 3):
        w.bricks(p, w.side(n, .475, -.01 if n == 1 else .01, .88), .42, 1.06, tones, 24, 5 + n, out=[(0, .2, .28, .40)])
        at = w.side(n, .478, -.01 if n == 1 else .01, 1.08)
        w.window(p, at, .17, .25)
        w.shutters(p, at, .17, .25, "2E6E78")
    core_window(p, .135, 1.15, .278, STONE)
    for x in (-.31, .31):
        w.window(p, w.side(0, .280, x, 1.14), .135, .235)
        w.window(p, w.side(0, .280, x, .60), .165, .225)
        # A box of flowers under each lower window.
        p.add(k.block(.235, .060, .080, .006), "2E6E78", tr(x, .445, .325), flat=True)
        for i in range(5):
            w.bare(p, vm.ellipsoid(.026, .022, .024, 6, 4), ("FF8FB0", "FFD75A", "FFFFFF", "FF8FB0", "FFD75A")[i], tr(x - .088 + .044 * i, .487 + .008 * (i % 2), .330))
        p.add(vm.ellipsoid(.105, .022, .030, 8, 4), "4E8A3A", tr(x, .474, .327))
    for x in (-.27, .27):
        at = w.side(2, .258, x, 1.10)
        w.window(p, at, .17, .25)
    # The front door is his mouth: it has a hinge of its own.
    d = s.on("_door", like="_slab")
    w.door(d, tr(0, .345, .292), .205, .405, "2E6E78")
    p.add(k.bar(.205, .41, .02), "2A1A14", tr(0, .55, .272), flat=True)
    d.add(vm.moved(vm.torus(.026, .008, 12, 5), rot(x=80)), "E8B84Am", tr(0, .585, .325))
    d.add(vm.ellipsoid(.015, .015, .012, 7, 5), "E8B84Am", tr(.070, .54, .325))
    # A small gabled porch with a team lamp on each side.
    w.gable(p, tr(0, .845, .335), .34, .10, .13, "F4EBD8", "3E4A5E", rows=2, eave=.03, over=.012)
    for x in (-.155, .155):
        p.add(vm.cylinder(.014, .014, .49, 6), "F4EBD8", tr(x, .35, .375))
        p.add(k.block(.040, .080, .040, .006), "team", tr(x * 1.02, .72, .312), flat=True)
    for i, z in enumerate((.36, .315)):
        p.add(k.block(.30 - .05 * i, .045, .12, .006), STONE, tr(0, .285 + .035 * i, z + .02), flat=True)
    # The roof, with an attic window, and team light under the eaves.
    w.gable(p, tr(0, 1.43, .01), .98, .60, .56, wall, "3E4A5E", rows=5, eave=.06, trim="F4EBD8")
    w.bricks(p, w.side(0, .295, 0, 1.56), .50, .16, tones, 9, 9, out=[(0, .1, .2, .2)])
    for n, off in ((0, .292), (2, .272)):
        at = w.side(n, off, 0, 1.67)
        p.add(vm.moved(vm.cylinder(.088, .088, .03, 8), rot(x=90)), "F4EBD8", at @ rot(z=22.5), flat=True)
        p.add(vm.moved(vm.cylinder(.064, .064, .034, 8), rot(x=90)), w.LAMP, at @ rot(z=22.5), flat=True)
    p.add(k.bar(.78, .028, .03), "team", tr(0, 1.425, .292), flat=True)
    p.add(k.bar(.78, .028, .03), "team", tr(0, 1.425, -.262), flat=True)
    # The back door, over his own team strip, and ivy up one corner.
    ivy(p, 11)
    # The chimney hops on its own joint.
    c = s.on("_corner", like="_slab")
    c.add(k.block(.17, .52, .17, .006), wall, tr(.30, 1.76, -.02), flat=True)
    for n in range(4):
        w.bricks(c, tr(.30, 1.80, -.02) @ w.side(n, .086), .17, .38, tones, 7, 30 + n, size=(.060, .028))
    c.add(k.block(.22, .045, .22, .006), STONE, tr(.30, 2.02, -.02), flat=True)
    for x in (.26, .34):
        c.add(vm.cylinder(.030, .024, .07, 8), "C9744A", tr(x, 2.04, -.02))
    basket(s.on("_vine"))
    # What drifts round him: bricks, the mailbox, a flower pot and a gnome's hat.
    q = s.on("_debris[0]")
    q.add(k.block(.17, .075, .085, .006), "C96B48", tr(.90, 0, 0) @ rot(y=20, z=12), flat=True)
    q.add(k.block(.17, .075, .085, .006), "A04A30", tr(.94, .10, .03) @ rot(y=-35, z=-8), flat=True)
    mailbox(s.on("_debris[1]"), tr(1.05, -.10, 0))
    q = s.on("_debris[2]")
    q.add(vm.lathe([(.050, -.07), (.072, .03), (.082, .03), (.082, .055), (.060, .055)], 10), "C9744A", tr(.90, 0, 0))
    w.oak(q, tr(.90, .03, 0), .20, ("3F7A2E", "8FC24A"), 2, 3)
    q = s.on("_debris[3]")
    w.cottage(q, tr(1.04, -.10, 0) @ rot(y=90), .16, .10, .15, "F2D9A0", "3E4A5E", seed=3)
    feet(s, wall, tones, STONE)


def mailbox(q, at):
    q.add(vm.cylinder(.016, .016, .16, 6), "7A5236", at)
    q.add(vm.moved(vm.loft([(-.085, .050, .050, 2.2), (.085, .050, .050, 2.2)], 12, 0, 0), rot(x=90)), "3F7FC4", at @ tr(0, .20, 0))
    q.add(k.bar(.012, .07, .03), "FFC93A", at @ tr(.058, .235, 0), flat=True)


def basket(p):
    p.add(vm.tube([Vector((0, 0, .06)), Vector((0, -.12, .115))], .006, 5), "3A342E")
    p.add(vm.lathe([(.01, -.23), (.055, -.20), (.072, -.145)], 9), "8A5A34", tr(0, 0, .115))
    p.add(vm.ellipsoid(.088, .050, .088, 9, 6), "5F9C3E", tr(0, -.135, .115))
    for i in range(6):
        a = i * 1.05
        w.bare(p, vm.ellipsoid(.024, .022, .024, 6, 4), ("FF8FB0", "FFFFFF", "FFD75A")[i % 3], tr(math.sin(a) * .072, -.112 - .02 * (i % 2), .115 + math.cos(a) * .072))


def ivy(p, seed):
    rng = random.Random(seed)
    leaves = []
    for i in range(46):
        t = rng.random()
        x, y = -.40 + .24 * rng.random() * (1 - t) + .05 * t, .36 + .98 * t
        leaves.append(vm.moved(k.shard([(0, .034, 0), (.026, 0, 0), (0, -.030, 0), (-.026, 0, 0), (0, 0, .014)], 0), w.side(2, .262, -x, y) @ rot(z=rng.uniform(0, 360), x=rng.uniform(-15, 15))))
    p.add(vm.merge(*leaves), w.rise("35662A", "8CC24E", .3, 1.4), flat=True)


# ---------------------------------------------------------------- form 2: row houses

ROW = ((.315, "3F6FA8", "F4EBD8", 1.44, "step"), (0.0, "E9C46A", "FFF4DC", 1.62, "gable"), (-.315, "4F9A8C", "F4EBD8", 1.36, "bell"))


def street(s):
    p = s.on("_slab", storeys(s))
    p.add(k.block(1.08, .24, .66, .010), "6E6A78", tr(0, .12, .01), flat=True)
    p.add(k.block(1.04, .035, .62, .005), "B9B4BE", tr(0, .255, .01), flat=True)
    # Cobbles along the curb.
    for n, off, wide in ((0, .342, 1.0), (2, .322, 1.0), (1, .542, .58), (3, .542, .58)):
        w.bricks(p, w.side(n, off, 0, .09), wide, .10, ("85808F", "5C5866", "9A95A4"), int(14 * wide), 40 + n)
    for i, (x, wall, trim, top, roof) in enumerate(ROW):
        wide, deep = .312, .50 + .03 * (i == 1)
        p.add(k.block(wide, top - .26, deep, .005), wall, tr(x, (top + .26) / 2, .01), flat=True)
        z0, z1 = .01 + deep / 2, deep / 2 - .01
        # A shop on the ground floor: a wide lit window, a door and an awning.
        p.add(k.bar(wide - .02, .035, .05), trim, tr(x, .665, z0 + .01), flat=True)
        if i != 1:
            w.window(p, tr(x - .055, .47, z0 + .004), .145, .22, trim, sill=False)
            w.door(p, tr(x + .090, .285, z0), .080, .29, w.shade(wall, -.45), trim)
            awning(p, tr(x, .645, z0 + .012), wide - .03, ("F2F2F2", "FF9E3D") if i == 0 else ("F2F2F2", "7A5BC8"))
        # Two floors of windows, in front and behind.
        for j in range(2):
            y = .84 + j * .30 if i != 1 else (.86, 1.52)[j]
            for q in (-1, 1):
                glass = w.LAMP if (i + j + q) % 3 else "FFF0C4g"
                w.window(p, tr(x + q * .070, y, z0 + .004), .078, .165 if i != 1 or j == 0 else .10, trim, glass, cross=j == 0)
                w.window(p, w.side(2, z1 + .004, -(x + q * .070), y), .078, .165 if i != 1 or j == 0 else .10, trim, glass, cross=False)
        w.window(p, w.side(2, z1 + .004, -x, .50), .15, .20, trim)
        gable_of(p, x, wall, trim, top, wide, deep, roof)
    core_window(p, .108, 1.185, .278, "FFF4DC")
    # The street door in the middle house, on his own hinge.
    d = s.on("_door", like="_slab")
    p.add(k.bar(.135, .34, .02), "2A1A14", tr(0, .455, .272), flat=True)
    w.door(d, tr(0, .285, .288), .135, .335, "7A2F5A", "FFF4DC")
    d.add(vm.ellipsoid(.012, .012, .012, 7, 5), "E8B84Am", tr(.046, .43, .320))
    for i in range(2):
        p.add(k.block(.22 - .05 * i, .035, .09, .005), "CFC6B4", tr(0, .275 + .028 * i, .345 - .03 * i), flat=True)
    # The end walls.
    for n, i in ((1, 0), (3, 2)):
        for y in (.52, .84, 1.14):
            w.window(p, w.side(n, .473, -.01 if n == 1 else .01, y), .13, .165, ROW[i][2], w.LAMP if y != .84 else "FFF0C4g", cross=False)
    # Team light along the cornice, front and back.
    for z, q in ((.292, 1), (-.268, -1)):
        p.add(k.bar(.90, .024, .024), "team", tr(0, .700, z), flat=True)
    # Two street lamps on the curb, team colored glass.
    for x in (-.50, .50):
        p.add(vm.cylinder(.014, .010, .50, 6), "2B2B36", tr(x, .25, .355))
        p.add(vm.lathe([(.020, .75), (.036, .80), (.036, .805), (.010, .845)], 6), "2B2B36", tr(x, 0, .355), flat=True)
        p.add(vm.ellipsoid(.030, .036, .030, 7, 5), "team", tr(x, .770, .355))
    # Chimneys that hop, washing on a line behind, and a shop sign.
    c = s.on("_corner", like="_slab")
    c.add(k.block(.11, .30, .13, .005), "B4573A", tr(.37, 1.72, -.06), flat=True)
    c.add(k.block(.145, .030, .165, .004), "F4EBD8", tr(.37, 1.875, -.06), flat=True)
    for x in (.345, .395):
        c.add(vm.cylinder(.020, .016, .055, 7), "C9744A", tr(x, 1.89, -.06))
    cat(c, tr(.37, 1.885, .005))
    line = s.on("_cables", like="_slab")
    pts = [Vector((-.42 + .84 * i / 8, 1.33 - .07 * math.sin(math.pi * i / 8), -.33)) for i in range(9)]
    line.add(vm.tube(pts, .005, 4), "F4EBD8")
    for i, (c1, ln, wide) in enumerate((("FFFFFF", .17, .12), ("FF9E3D", .13, .10), ("8FC7F2", .19, .11), ("FFFFFF", .12, .08), ("7A5BC8", .16, .12))):
        x = -.31 + .155 * i
        y = 1.33 - .07 * math.sin(math.pi * (x + .42) / .84)
        line.add(k.block(wide, ln, .010, .003), c1, tr(x, y - ln / 2, -.332) @ rot(x=6), flat=True)
    for x in (-.42, .42):
        p.add(k.bar(.02, .02, .10), "3A342E", tr(x, 1.33, -.29), flat=True)
    sign = s.on("_vine")
    sign.add(vm.tube([Vector((.02, .02, .06)), Vector((.02, .02, .20))], .008, 5), "2B2B36")
    sign.add(vm.moved(vm.cylinder(.075, .075, .022, 16), rot(z=90)), "2B2B36", tr(.03, -.085, .15))
    for q in (-1, 1):
        w.bare(sign, vm.moved(vm.cylinder(.060, .060, .004, 14), rot(z=90)), "FFE3A0", tr(.018 + .013 * q, -.085, .15))
        w.bare(sign, vm.moved(vm.torus(.028, .010, 12, 5), rot(z=90)), "B5702E", tr(.020 + .017 * q, -.085, .15))
    # Out on the street: a bench of bricks, the mailbox, a tree in a tub, a tram.
    mailbox(s.on("_debris[0]"), tr(.90, -.12, 0))
    q = s.on("_debris[1]")
    q.add(k.block(.13, .09, .13, .008), "8A5A34", tr(1.05, -.06, 0), flat=True)
    w.oak(q, tr(1.05, -.03, 0), .26, ("3F7A2E", "A6D65A"), 5, 4)
    q = s.on("_debris[2]")
    bicycle(q, tr(.90, 0, 0))
    q = s.on("_debris[3]")
    car(q, tr(1.05, -.05, 0), .24, "FF9E3D", "FFF4DC")
    feet(s, "A55A44", ("BE6E54", "8E4A38", "D08A6A"), "B9B4BE")


def awning(p, at, wide, two):
    n = 6
    for i in range(n):
        x = (i - (n - 1) / 2) * wide / n
        p.add(k.bar(wide / n, .012, .115), two[i % 2], at @ tr(x, -.018, .050) @ rot(x=24), flat=True)


def gable_of(p, x, wall, trim, top, wide, deep, kind):
    """Each house its own roof line, no higher than he always was."""
    c = tr(x, top, .01)
    if kind == "gable":
        w.gable(p, c, wide + .01, .36, deep - .02, wall, "8E4A5E", rows=4, eave=.03, trim=trim, over=.016)
        for n in (0, 2):
            p.add(k.bar(.075, .10, .02), w.LAMP, c @ w.side(n, deep / 2 + .005, 0, .10), flat=True)
        return
    p.add(k.block(wide + .03, .030, deep + .03, .005), trim, c @ tr(0, .010, 0), flat=True)
    for q in (1, -1):
        z = q * (deep / 2 - .035)
        if kind == "step":
            for i, (ww, h) in enumerate(((.30, .10), (.21, .19), (.12, .27))):
                p.add(k.block(ww, h, .060, .004), wall, c @ tr(0, .02 + h / 2, z), flat=True)
                p.add(k.block(ww + .02, .018, .075, .003), trim, c @ tr(0, .025 + h, z), flat=True)
        else:
            o = [(-.15, .02), (.15, .02), (.15, .08), (.115, .10), (.10, .16), (.065, .20), (.055, .25), (0, .29), (-.055, .25), (-.065, .20), (-.10, .16), (-.115, .10), (-.15, .08)]
            p.add(vm.slab(o, .060, .005, 1), wall, c @ tr(0, 0, z), flat=True)
            p.add(vm.slab([(a * 1.09, b * 1.06) for a, b in o], .036, .004, 1), trim, c @ tr(0, 0, z - q * .006), flat=True)
        p.add(vm.moved(vm.cylinder(.030, .030, .012, 10), rot(x=90)), w.LAMP, c @ tr(0, .115, z + q * (.028 if q > 0 else .040)), flat=True)
    w.gable(p, c @ tr(0, .015, 0), wide - .02, .17, deep - .12, wall, "4A5068", rows=2, eave=.0, over=.0)


def cat(p, at):
    dark = "2E2A34"
    p.add(vm.ellipsoid(.030, .040, .032, 7, 5), dark, at @ tr(0, .045, 0))
    p.add(vm.ellipsoid(.024, .022, .022, 7, 5), dark, at @ tr(0, .096, .010))
    for q in (-1, 1):
        w.bare(p, k.shard([(q * .020, .11, .008), (q * .004, .115, .008), (q * .014, .114, 0), (q * .016, .140, .006)], 0), dark, at, flat=True)
        w.bare(p, vm.ellipsoid(.005, .006, .004, 5, 3), "FFE08A", at @ tr(q * .009, .100, .031))
    p.add(vm.tube([Vector((0, .02, -.02)), Vector((.03, .015, -.05)), Vector((.05, .05, -.055))], .008, 5), dark, at)


def bicycle(q, at):
    for z in (-.075, .075):
        q.add(vm.moved(vm.torus(.055, .008, 14, 4), rot(z=90)), "2B2B36", at @ tr(0, 0, z))
    for a, b in (((0, 0, -.075), (0, .075, -.03)), ((0, .075, -.03), (0, .080, .05)), ((0, 0, .075), (0, .115, .045)), ((0, 0, -.01), (0, .075, -.03)), ((0, 0, -.01), (0, .080, .05)), ((-.035, .118, .040), (.035, .118, .040))):
        q.add(vm.tube([Vector(a), Vector(b)], .008, 5), "FF9E3D", at)
    q.add(k.bar(.03, .015, .05), "5C3A24", at @ tr(0, .095, -.035), flat=True)


def car(q, at, ln, color, light, lamps=True):
    """A tram or a train's car, its nose to +Z."""
    q.add(k.block(ln * .42, ln * .40, ln, .010), color, at @ tr(0, ln * .22, 0), flat=True)
    q.add(k.block(ln * .38, ln * .05, ln * .94, .003), "F2F2F2", at @ tr(0, ln * .44, 0), flat=True)
    spots = [(at @ w.side(n, ln * .212, (i - 1.5) * ln * .22, ln * .27), ln * .16, ln * .15) for n in (1, 3) for i in range(4)]
    spots += [(at @ w.side(n, ln * .502, 0, ln * .28), ln * .30, ln * .14) for n in (0, 2)]
    q.add(vm.moved(w.panes(spots), tr()), "FFF0C4g", flat=True)


# ---------------------------------------------------------------- form 3: a night skyline

NIGHT = ("1E2A52", "26356A", "182244", "2E3F7A", "223060")
GLOW = ("FFD27Ag", "FFD27Ag", "FFF0C4g", "8FE8FFg")
#        x     z     width deep  top   color style
TOWERS = ((0, .00, .36, .40, 1.72, 1, "clock"), (.29, .10, .25, .33, 1.50, 0, "steps"), (-.29, .12, .24, .30, 1.36, 3, "slant"), (.37, -.13, .22, .24, 1.72, 2, "tank"),
          (-.36, -.12, .24, .26, 1.80, 0, "spire"), (.10, -.16, .24, .20, 1.86, 4, "flat"), (-.13, -.17, .20, .20, 1.58, 3, "flat"))


def skyline(s):
    p = s.on("_slab", storeys(s))
    # The ground: a dark block with a lit avenue round it.
    p.add(k.block(1.08, .24, .66, .010), "20243A", tr(0, .12, .01), flat=True)
    p.add(k.block(1.10, .030, .68, .004), "39406A", tr(0, .245, .01), flat=True)
    for n, off, wide in ((0, .346, 1.0), (2, .326, 1.0), (1, .546, .60), (3, .546, .60)):
        w.grid(p, w.side(n, off, 0, .10), int(13 * wide), 2, .040, .038, .072, .066, seed=70 + n, lit=.8, colors=GLOW)
    for i, (x, z, wide, deep, top, c, style) in enumerate(TOWERS):
        tower(p, x, z, wide, deep, .25, top, NIGHT[c], style, i)
    # The clock tower's face is the core, with hands that turn.
    p.add(vm.moved(vm.lathe([(.165, 0), (.165, .036), (.140, .052), (.122, .036), (.122, 0)], 28, False, False), rot(x=90)), "E8C46Am", tr(0, 1.15, .232))
    p.add(vm.moved(vm.cylinder(.124, .124, .014, 28), rot(x=90)), CORE, tr(0, 1.15, .236))
    ticks = [vm.moved(k.bar(.010, .026, .006), rot(z=30 * i) @ tr(0, .100, 0)) for i in range(12)]
    w.bare(p, vm.merge(*ticks), "141A34", tr(0, 1.15, .254), flat=True)
    h = s.on("_gimbal")
    w.bare(h, vm.merge(vm.moved(k.bar(.012, .095, .008), tr(0, .035, 0)), vm.moved(k.bar(.016, .070, .008), rot(z=-110) @ tr(0, .025, 0)), vm.moved(vm.cylinder(.014, .014, .012, 8), rot(x=90))), "141A34", tr(0, 0, .064), flat=True)
    # Bridges between the towers, a river of car lights on the front steps.
    for a, c in (((.13, .86, .21), (.22, .86, .24)), ((-.13, .98, .21), (-.24, .98, .24))):
        p.add(vm.tube([Vector(a), Vector(c)], .018, 6), "39406A")
    for j in range(2):
        y, z, x1 = .275 + .0 * j, .335 - .02 * j, .47
        w.bare(p, vm.merge(*[vm.moved(k.bar(.026, .010, .012), tr(-x1 + .078 * i + .03 * j, y - .034 * j, .352)) for i in range(13)]), "FFF4DC" if j else "FFB84A", flat=True)
    # The railway: a beam on posts that runs right round the city.
    track(p)
    t = s.on("_trains", like="_slab")
    for start, col in ((0, "FF9E3D"), (180, "35C2C8")):
        for i in range(3):
            a = start + 19.5 * i
            m = rot(y=a) @ tr(RAIL, 1.0, 0)
            car(t, tr(0, 0, .01) @ m @ tr(0, .012, 0) @ scl(1, 1, 1), .19, col, "FFF4DC")
    # Team light: a sign across the shoulders of the city, front and back.
    p.add(k.bar(.34, .034, .030), "team", tr(0, 1.735, .222), flat=True)
    p.add(k.bar(.62, .040, .030), "team", tr(-.02, 1.30, -.285), flat=True)
    airship(s.on("_corner"), tr(.10, .04, .0))
    neon(s.on("_vine"))
    # Smaller neighbors, floating round him with their lights on.
    for i, (ww, h1, c) in enumerate(((.13, .24, 0), (.17, .15, 3), (.12, .27, 4), (.15, .19, 1))):
        q = s.on("_debris[%d]" % i)
        at = tr((.90, 1.05)[i % 2], -h1 / 2, 0)
        q.add(k.bar(ww, h1, ww), NIGHT[c], at @ tr(0, h1 / 2, 0), flat=True)
        q.add(k.shard([(x * ww * .7, 0, z * ww * .7) for x in (-1, 1) for z in (-1, 1)] + [(0, -ww * .8, 0)], .004), "4A4668", at, flat=True)
        for n in range(4):
            w.grid(q, at @ w.side(n, ww / 2, 0, h1 * .52), 3, int(h1 / .042), ww * .19, .026, ww * .30, .042, seed=90 + i * 4 + n, lit=.7, colors=GLOW)
    feet(s, "1E2A52", (), "39406A", lit=GLOW)


def tower(p, x, z, wide, deep, low, top, color, style, seed):
    c = tr(x, 0, z + .01)
    lift = w.shade(color, .16)
    p.add(k.bar(wide, top - low, deep), w.rise(w.shade(color, .10), color, low, top), c @ tr(0, (top + low) / 2, 0), flat=True)
    p.add(k.bar(wide + .02, .022, deep + .02), lift, c @ tr(0, top, 0), flat=True)
    cols = lambda d: max(int((d - .03) / .052), 1)
    rows = int((top - low - .06) / .068)
    for n in range(4):
        d, off = (wide, deep / 2) if n % 2 == 0 else (deep, wide / 2)
        w.grid(p, c @ w.side(n, off, 0, (top + low) / 2), cols(d), rows, .030, .040, .052, .068, seed=seed * 4 + n, lit=.62, colors=GLOW)
    t = c @ tr(0, top, 0)
    if style in ("steps", "clock"):
        for i, (f, h) in enumerate(((.74, .10), (.48, .10))):
            p.add(k.bar(wide * f, h, deep * f), color, t @ tr(0, h * (i + .5) + .01, 0), flat=True)
            for n in range(4):
                w.grid(p, t @ w.side(n, (deep if n % 2 == 0 else wide) * f / 2, 0, h * (i + .5) + .01), 3 - i, 1, .030, .045, .056, .05, seed=n + i, lit=1, colors=("FFF0C4g",))
        top2 = t @ tr(0, .21, 0)
        if style == "clock":
            p.add(vm.lathe([(.082, 0), (.060, .05), (.012, .13), (.004, .20)], 8), "E8C46Am", top2, flat=True)
    elif style == "slant":
        p.add(k.shard([(q * wide / 2, 0, r * deep / 2) for q in (-1, 1) for r in (-1, 1)] + [(-wide / 2, .17, r * deep / 2) for r in (-1, 1)], .002), lift, t, flat=True)
        p.add(w.panes([(t @ tr(.004, .092, 0) @ rot(z=-math.degrees(math.atan2(.17, wide))) @ rot(x=-90), wide * .80, deep * .7)]), "8FE8FFg", flat=True)
    elif style == "tank":
        for q in (-1, 1):
            for r in (-1, 1):
                p.add(k.bar(.010, .10, .010), "5A4A44", t @ tr(q * .045, .05, r * .045), flat=True)
        p.add(vm.lathe([(.066, .09), (.066, .20), (.002, .26)], 10), "8A5A3C", t, flat=True)
    elif style == "spire":
        p.add(vm.lathe([(.10, 0), (.085, .08), (.030, .16), (.008, .20), (.004, .29)], 8), lift, t, flat=True)
        p.add(vm.ellipsoid(.016, .016, .016, 7, 5), "FFB84Ag", t @ tr(0, .295, 0))
    else:
        p.add(k.bar(wide * .35, .05, deep * .35), "39406A", t @ tr(.03, .03, 0), flat=True)


RAIL = .80


def track(p):
    m = tr(0, .985, .01)
    p.add(vm.lathe([(RAIL - .045, -.020), (RAIL + .045, -.020), (RAIL + .045, .006), (RAIL - .045, .006)], 48, False, False), "4A5488", m, flat=True)
    p.add(vm.torus(RAIL + .047, .007, 48, 4), "8FE8FFg", m)
    for i in range(6):
        a = math.radians(60 * i + 30)
        out = Vector((math.sin(a), 0, math.cos(a)))
        inner = Vector((math.copysign(min(abs(out.x) * .9, .46), out.x), -.20, math.copysign(.20, out.z)))
        p.add(vm.tube([out * (RAIL - .03) + Vector((0, -.02, 0)), out * .62 + Vector((0, -.08, 0)), inner], .016, 5), "39406A", m)


def airship(c, at):
    m = at @ rot(y=90)
    c.add(vm.moved(vm.ellipsoid(.082, .165, .082, 12, 8), rot(x=90)), lambda co: w.blend(w.rgb("F4EBD8"), w.rgb("FF9E3D"), 1.0 if abs(math.sin(math.atan2(co[1], co[0]) * 3)) > .75 else 0.0), m)
    c.add(k.block(.045, .035, .11, .005), "5A3A44", m @ tr(0, -.095, 0), flat=True)
    c.add(w.panes([(m @ w.side(n, .0235, 0, -.092), .085, .014) for n in (1, 3)]), "FFF0C4g", flat=True)
    for r in (0, 90, 180, 270):
        c.add(k.bar(.006, .075, .06), "FF9E3D", m @ rot(z=r) @ tr(0, .062, -.135), flat=True)


def neon(p):
    """A blade sign down the corner: stars and arrows, no letters."""
    p.add(k.block(.030, .42, .115, .006), "141A34", tr(-.015, -.20, .13), flat=True)
    p.add(vm.tube([Vector((.02, -.03, .04)), Vector((-.01, -.03, .12))], .010, 5), "39406A")
    for q in (-1, 1):
        x = -.015 + .0165 * q
        face = tr(x, 0, .13) @ rot(y=90 * q)
        p.add(vm.moved(vm.slab([((.040, .017)[i % 2] * math.sin(math.pi * i / 5), (.040, .017)[i % 2] * math.cos(math.pi * i / 5)) for i in range(10)][::-1], .006, 0, 1), face @ tr(0, -.055, 0)), "FFD27Ag", flat=True)
        for i in range(3):
            p.add(vm.moved(vm.slab([(-.036, .018), (0, -.018), (.036, .018), (.036, .036), (0, .0), (-.036, .036)], .006, 0, 1), face @ tr(0, -.160 - .075 * i, 0)), "8FE8FFg", flat=True)


def build(b, form):
    s = Skin(b, __file__, form)
    s.body(keep=JOINTS + STRIPS, change=lambda q: q.update(weights=storeys(s)) if q["node"] == "_slab" else None)
    (house, street, skyline)[form - 1](s)
    w.slim(b, 24500)
