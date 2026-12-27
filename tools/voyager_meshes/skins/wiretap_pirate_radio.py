"""Pirate Radio (Deep Space): Wiretap, a gramophone gone to sea.

The head is a fluted brass horn under a three-cornered hat, with a ship's wheel
turning round its throat (`_reel`) and another on the back (`_spool`). A plum
sea coat cut away in front hangs in two tails (`_coat_tail_l`, `_coat_tail_r`,
each with a second joint), a hook hangs on the curly cord, and a clockwork
parrot sits on the left shoulder (`_parrot`, its head and wings).
"""

import math

import vm
from skinkit import Skin, turned
from skins import _night_wings as nw, _sea_life as sea, _signals as sig, _sky as sky
from skins._wires import aim, tail_rule
from vm import Vector, lerp, rot, scl, smoothstep, tr
from voyagers import o6kit as k, wiretap as w

BRASS, GOLD, OLD, COPPER = "E8B452", "F4CE74", "9A6A2A", "C26A34"
PLUM, PLUM_DK, LINING = "6E3478", "3E1B4A", "2A1032"
BRAID, WOOD, WOOD_DK, IRON = "D6AC52", "9C5E32", "5E3218", "2A2630"
PATINA, SASH, HAT = "3FA394", "2F8378", "2B1A34"
LENS = "var:_lens_mat"
mix = sky.mix


def grain(lo=WOOD_DK, hi=WOOD):
    return lambda co: mix(lo, hi, .5 + .5 * math.sin(co[0] * 63 + co[1] * 41 + co[2] * 29))


# ------------------------------------------------------------------ the horn

def bell(t, a, lift=0.0):
    """On the horn: t from the throat to the lip, a (radians) round it."""
    z = lerp(-.100, .140, t ** .8)
    r = .034 + .040 * t + .108 * t ** 3.2
    flute = abs(math.cos(a * 4)) ** .7
    r *= 1 + .085 * (flute - .5) * smoothstep(.35, 1, t)
    z += .012 * (1 - flute) * smoothstep(.7, 1, t)
    return Vector((math.sin(a) * (r + lift), math.cos(a) * (r + lift), z))


def horn(s):
    pen = s.on("_dial")
    at = tr(0, -.028, 0)
    n = 32
    grid = [[bell(j / 7, 2 * math.pi * i / n) for j in range(8)] for i in range(n + 1)]
    out, inside = k.shell(grid, .011)

    def round_(lo, hi, deep):
        def paint(co):
            a = math.atan2(co[0], co[1])
            f = abs(math.cos(a * 4)) ** .7
            t = smoothstep(-.02, .13, co[2])
            return mix(mix(lo, hi, .25 + .75 * f), deep, 1 - t)
        return paint
    a, c = round_(OLD, BRASS, BRASS), round_(COPPER, GOLD, "4A1E3C")
    # shell() gives the +normal side first: find which one looks into the horn.
    f = next(iter(out.faces))
    f.normal_update()
    mid = f.calc_center_median()
    facing_in = f.normal.x * mid.x + f.normal.y * mid.y < 0
    pen.add(out, c if facing_in else a, at)
    pen.add(inside, a if facing_in else c, at)
    for p in s.b.pieces[-2:]:
        p["keep"] = True
    pen.add(vm.tube([bell(1, 2 * math.pi * i / 48) for i in range(49)], .0068, 5), GOLD + "m", at)
    # The eye, deep in the throat, on a three-armed bracket.
    pen.add(vm.moved(vm.ellipsoid(.036, .020, .036, 16, 8), at @ tr(0, 0, .034) @ rot(x=90)), LENS)
    pen.add(vm.moved(vm.torus(.054, .0055, 22, 5), at @ tr(0, 0, .044) @ rot(x=90)), LENS)
    pen.add(vm.moved(vm.torus(.041, .0065, 18, 5), at @ tr(0, 0, .034) @ rot(x=90)), IRON + "m")
    # Behind the horn: the sound box, its needle arm and the crooked neck.
    pen.add(vm.moved(turned([(0, -.030), (.066, -.030), (.074, -.020), (.074, .010), (.060, .020), (0, .020)], 20), at @ tr(0, 0, -.115) @ rot(x=90)), BRASS + "m")
    pen.add(vm.moved(vm.torus(.076, .009, 24, 5), at @ tr(0, 0, -.118) @ rot(x=90)), "team")
    line = sea.smooth([Vector(p) for p in ((0, -.028, -.135), (0, -.040, -.185), (0, -.120, -.195), (0, -.200, -.140), (0, -.290, -.075))], 4)
    pen.add(vm.tube(line, .03, 9, [lerp(.040, .032, i / (len(line) - 1)) for i in range(len(line))]), BRASS + "m")
    for i in (3, 9, 13):
        d = (line[i + 1] - line[i - 1]).normalized()
        pen.add(vm.torus(.040, .008, 14, 5), COPPER + "m", aim(line[i], d, (1, 0, 0)))


def helm(pen, m, ring, reach, both=False):
    """A ship's wheel facing +Z: rim `ring` wide, handles out to `reach`."""
    pen.add(vm.moved(vm.torus(ring, .0175, 30, 6), rot(x=90)), grain(), m)
    for z in (-.0145, .0145) if both else (.0145,):
        pen.add(vm.moved(vm.torus(ring, .0062, 30, 4), tr(0, 0, z) @ rot(x=90)), GOLD + "mn", m)
    g = reach - ring
    spoke = [(.0095, .035), (.014, ring * .45), (.009, ring * .72), (.013, ring), (.0095, ring + g * .25), (.0165, ring + g * .62), (.013, ring + g * .9), (0, reach)]
    for i in range(8):
        a = rot(z=-45 * i)
        pen.add(vm.lathe(spoke, 6), grain(), m @ a)
        pen.add(k.bar(.026, .042, .040), GOLD + "mn", m @ a @ tr(0, ring, 0), flat=True)


# ------------------------------------------------------------------ the hat

def brim(a, v, lift=0.0):
    c = (math.cos(3 * a) + 1) / 2
    r = lerp(.098, lerp(.158, .262, c ** 1.2), v) + lift
    y = lerp(.128, .010, c ** .75) * v ** 1.6
    return Vector((math.sin(a) * r, y, math.cos(a) * r * .98))


def hat(s):
    pen = s.on("_hat")
    n = 36
    grid = [[brim(2 * math.pi * i / n, j / 4) for j in range(5)] for i in range(n + 1)]
    a, c = k.shell(grid, .012)
    pen.add(a, HAT)
    pen.add(c, lambda co: mix("4A2C58", HAT, .3))
    pen.add(vm.tube([brim(2 * math.pi * i / 48, 1) for i in range(49)], .0085, 5), BRAID + "m")
    pen.add(turned([(.104, -.004), (.108, .030), (.100, .074), (.074, .104), (0, .116)], 20), lambda co: mix(HAT, "523062", smoothstep(.02, .12, co[1])))
    # The band is the team's, seen from every side between the folds.
    pen.add(vm.lathe([(.106, .010), (.1135, .012), (.1125, .036), (.104, .038)], 26, False, False), "team")
    # A brass disc for a cockade, two rings like a radio wave.
    p = brim(math.radians(62), .60)
    m = tr(p.x * 1.05, p.y + .030, p.z * 1.05) @ rot(y=62) @ rot(x=-28)
    pen.add(vm.moved(vm.cylinder(.030, .030, .010, 16), rot(x=90)), GOLD + "m", m)
    pen.add(vm.moved(vm.torus(.019, .0035, 14, 4), tr(0, 0, .008) @ rot(x=90)), PLUM_DK + "n", m)
    # The feather, long and purple, off the left fold and back.
    f = s.on("_hat_feather")
    ln = .44
    f.add(nw.feather(ln, .120, nw.ROUND, -.13, .14, .10, .006, .02, rows=(.2, .4, .6, .8)), nw.plume(ln, "7A35C8", "D9A6FF", "FFF0D8", .10, .95, "5A2494"),
          aim((0, 0, 0), (-.50, -.16, .90), (1, 0, .4)))
    f.add(nw.feather(ln * .55, .085, nw.ROUND, -.05, .14, .10, .006), nw.plume(ln * .55, "3FA394", "B8F0DC", "FFF0D8", .10, .95, "2A7268"),
          aim((0, -.004, .004), (-.62, -.30, .72), (1, 0, .4)))


# ------------------------------------------------------------------ the sea coat

def tails(s):
    for q in (1, -1):
        pen = s.on("hips", tail_rule(s.b, q))
        at = sky.hang(38 * q, 177 * q, .118, -.520, (.176, .140), (.318, .300), 4, .017, lambda u: .46 * (1 - u) ** 1.6, 1.0)
        sky.cloth(pen, at, 22, 8, sky.fade(PLUM_DK, PLUM, -.52, .02), BRAID, BRAID + "m", bead=.0085, sides=True)
        pen.add(sky.strip(at, .03, .97, .865, .900, 22, .006, .008), "team")
        pen.add(sky.strip(at, .03, .97, .775, .800, 22, .005, .007), BRAID + "mn")
        # A deep pocket flap with three buttons.
        u = .40
        m = sky.pin(at, u, .34, .010) @ rot(z=8 * q)
        pen.add(k.plate([(-.062, .024), (-.058, -.026), (0, -.040), (.058, -.026), (.062, .024)][::-1], .012, .004), PLUM_DK, m, flat=True)
        for x in (-.038, 0, .038):
            pen.add(vm.ellipsoid(.0095, .0095, .006, 8, 4), GOLD + "mn", m @ tr(x, -.012, .009))


def chest(s):
    pen = s.on("torso")
    # Two rows of buttons, joined by bars of braid.
    for y in (.400, .335, .270, .205):
        pts, nrm = [], []
        for i in range(9):
            p, n = w.BODY.around(lerp(-27, 33, i / 8), y + .010 * math.sin(math.pi * i / 8), .020)
            pts.append(p)
            nrm.append(n)
        pen.add(vm.ribbon(pts, nrm, .017, .007), BRAID + "mn")
        for i in (0, 8):
            pen.add(vm.moved(vm.ellipsoid(.018, .018, .010, 10, 5), k.place(pts[i], nrm[i])), GOLD + "m")
    # The sash, its knot on the right hip and two ends.
    pen.add(vm.band(.020, .078, .178, .140, 2.35, .024, 28), lambda co: mix(SASH, "5CC0B0", .5 + .5 * math.sin(co[1] * 190 + co[0] * 9)))
    knot = s.on("hips")
    knot.add(vm.ellipsoid(.034, .030, .024, 10, 6), SASH, tr(-.128, .058, .125))
    for i, (x, ln) in enumerate(((-.150, .27), (-.112, .21))):
        pts = [Vector((x, .045, .140)), Vector((x - .012, -.03, .170)), Vector((x - .004, -ln * .6, .190)), Vector((x - .020, -ln, .215))]
        knot.add(vm.ribbon(sea.smooth(pts, 3), [(-.2, .2, 1)] * 10, .05, .008, [lerp(.026, .062, j / 9) for j in range(10)]), lambda co, ln=ln: mix("5CC0B0", SASH, smoothstep(-ln, 0, co[1])))
    # Fringes on the shoulders.
    for q, arm in ((1, "arm_l"), (-1, "arm_r")):
        a = s.on(arm)
        a.add(vm.moved(vm.torus(.066, .013, 18, 5), tr(.012 * q, .030, 0) @ rot(z=-20 * q)), BRAID + "m")
        for i in range(9):
            g = math.radians(-88 + 22 * i)
            c, z = math.cos(g) * q, math.sin(g)
            a.add(vm.tube([(.012 * q + c * .072, .026 - .022, z * .074), (.012 * q + c * .086, -.050, z * .086)], .0095, 5, [.008, .0105]), GOLD + "n")
        # Turned-back cuffs with a braid and two buttons.
        f = s.on("_fore_" + ("l" if q > 0 else "r"))
        f.add(vm.loft([(-.246, .076, .080, 2.1), (-.236, .088, .092, 2.1), (-.176, .093, .097, 2.1), (-.168, .084, .088, 2.1)], 20, cap0=None, cap1=None), PLUM_DK)
        f.add(vm.band(-.182, -.170, .092, .096, 2.1, .010, 20), BRAID + "m")
        for y in (-.200, -.224):
            f.add(vm.ellipsoid(.007, .010, .010, 8, 5), GOLD + "mn", tr(.092 * q, y, .030))


def boots(s):
    for q, leg in ((1, "leg_l"), (-1, "leg_r")):
        pen = s.on(leg)
        pen.add(vm.loft([(-.850, .055, .066, 2.1, 0, .010), (-.780, .054, .060, 2.1, 0, .004), (-.660, .064, .070, 2.1, 0, -.004), (-.560, .070, .074, 2.1, 0, -.002), (-.520, .074, .078, 2.1)], 18, cap0=0, cap1=0),
                lambda co: mix("20161C", "4A3038", smoothstep(-.85, -.55, co[1])))
        pen.add(vm.loft([(-.600, .086, .090, 2.1), (-.592, .094, .098, 2.1), (-.530, .098, .102, 2.1), (-.505, .090, .094, 2.1), (-.500, .076, .080, 2.1)], 18, cap0=None, cap1=None), lambda co: mix("5A3A34", "7E5244", smoothstep(-.60, -.50, co[1])))
        pen.add(vm.band(-.612, -.602, .085, .089, 2.1, .010, 18), BRAID + "mn")


# ------------------------------------------------------------------ the parrot

BIRD = 1.38         # the parrot is drawn small and set up at this size


def perch(s, node):
    pen = s.on(node)
    pen.place = scl(BIRD, BIRD, BIRD)
    return pen


def parrot(s):
    """Clockwork: riveted brass plates, copper wings and a key between them."""
    body = perch(s, "_parrot")
    lean = rot(x=16)
    prof = [(-.004, .018), (.020, .038), (.058, .054), (.096, .057), (.130, .046), (.152, .034)]
    metal = lambda co: mix("F0C060", "FFE49A", smoothstep(-.05, .05, co[2] + .3 * (co[1] - .08)))
    body.add(vm.loft([(y, r, r * 1.04, 2.0) for y, r in prof], 14, cap0=.4, cap1=.3), metal, lean)
    spots = []
    for j, (y, r) in enumerate(((.118, .050), (.092, .057), (.064, .055), (.038, .046))):
        for i in range(7):
            a = 2 * math.pi * (i + .5 * (j % 2)) / 7
            d = Vector((math.sin(a), 0, math.cos(a)))
            if d.z < -.2:
                continue
            spots.append((d * r + Vector((0, y, 0)), d, (0, -1, 0)))
    bm, paint = sea.scales(spots, .040, "F0C060", "FFE9A8", .24, 5)
    sea.put(s, "_parrot", bm, paint, local=scl(BIRD, BIRD, BIRD) @ lean, ink=False)
    body.add(vm.torus(.040, .0075, 16, 5), "team", lean @ tr(0, .142, 0))
    # The key that winds it.
    m = lean @ tr(0, .098, -.056)
    body.add(vm.moved(vm.cylinder(.006, .006, .040, 6), m @ tr(0, 0, -.004) @ rot(x=-90)), IRON + "mn")
    for q in (-1, 1):
        body.add(vm.moved(vm.torus(.013, .0045, 10, 4), m @ tr(.014 * q, 0, -.044) @ rot(x=90)), GOLD + "mn")
    for q in (-1, 1):
        for a in (-1, 0, 1):
            body.add(vm.tube([Vector((.022 * q, .010, .012)), Vector((.022 * q + .010 * a, -.004, .036)), Vector((.022 * q + .012 * a, -.020, .042))], .005, 4, [.006, .006, .0025]), IRON + "mn")
    for i, (x, ln, c) in enumerate(((-.016, .150, COPPER), (.016, .150, COPPER), (0, .200, PATINA))):
        body.add(nw.feather(ln, .034, nw.ROUND, -.02, .10, .10, .006), nw.plume(ln, c, GOLD, None, .3, 1.0), tr(x, .024, -.030 - .004 * i) @ rot(x=30, z=x * 500))
    head = perch(s, "_parrot_head")
    head.add(vm.ellipsoid(.042, .041, .049, 14, 9), metal, tr(0, .022, .008))
    head.add(vm.moved(vm.torus(.043, .0035, 16, 4), tr(0, .022, .000) @ rot(x=90)), COPPER + "mn")
    for q in (-1, 1):
        head.add(vm.moved(vm.torus(.0155, .0045, 12, 4), tr(.036 * q, .030, .026) @ rot(y=24 * q) @ rot(z=90)), COPPER + "mn")
        head.add(vm.ellipsoid(.006, .0125, .0125, 9, 6), LENS, tr(.038 * q, .030, .027) @ rot(y=-66 * q + 90 * q))
    beak = sea.smooth([Vector(p) for p in ((0, .032, .044), (0, .032, .066), (0, .018, .083), (0, -.003, .084), (0, -.014, .076))], 2)
    head.add(vm.tube(beak, .02, 8, [lerp(.021, .003, (i / (len(beak) - 1)) ** 1.3) for i in range(len(beak))]), lambda co: mix(IRON, "6A5E70", smoothstep(-.005, .04, co[1])))
    head.add(vm.tube([Vector((0, .007, .048)), Vector((0, .000, .062)), Vector((0, .003, .069))], .012, 6, [.013, .010, .004]), IRON)
    for x, ln, c in ((-.013, .052, PATINA), (.013, .052, PATINA), (0, .072, COPPER)):
        head.add(nw.feather(ln, .022, nw.ROUND, -.02, .1, .1, .005), nw.plume(ln, c, GOLD, None, .4, 1), aim((x, .054, -.004), (-x * 3, -.55, 1.0), (1, 0, 0)))
    # Wings folded along its sides; they open round the shoulder (+Z axis).
    for q, name in ((1, "_parrot_wing_l"), (-1, "_parrot_wing_r")):
        wing = perch(s, name)
        side = rot(y=90 * q)
        for row, (n, l0, l1, wd, col, off) in enumerate(((5, .155, .098, .036, PATINA, 0), (4, .105, .070, .036, COPPER, .007), (3, .060, .045, .034, BRASS, .013))):
            for i in range(n):
                ln = lerp(l0, l1, i / (n - 1))
                wing.add(nw.feather(ln, wd, nw.ROUND, .0, .10, .10, .005), nw.plume(ln, col, GOLD, None, .55, 1.15),
                         tr((.004 + off) * q, -.002 * i, -.030 * i / (n - 1) + .012) @ rot(x=48 - 30 * i / (n - 1)) @ side)
        wing.add(vm.moved(vm.ellipsoid(.020, .020, .010, 12, 6), rot(y=90)), BRASS + "m", tr(.016 * q, -.004, .004))


# ------------------------------------------------------------------ gear

def gear(s):
    c = s.on("_clamp")
    c.add(vm.moved(vm.lathe([(0, -.100), (.022, -.100), (.030, -.090), (.026, -.066), (.024, .0), (.026, .062), (0, .066)], 14), rot(x=90)), grain())
    c.add(vm.moved(turned([(0, .062), (.040, .062), (.046, .070), (.040, .082), (.022, .092), (.018, .116), (0, .118)], 16), rot(x=90)), BRASS + "m")
    c.add(vm.moved(vm.torus(.030, .006, 14, 4), tr(0, 0, -.092) @ rot(x=90)), BRASS + "m")
    hook = sea.smooth([Vector(p) for p in ((0, 0, .100), (0, 0, .150), (-.045, 0, .185), (-.062, 0, .245), (-.022, 0, .300), (.036, 0, .286), (.058, 0, .236), (.050, 0, .196))], 3)
    c.add(vm.tube(hook, .016, 8, [lerp(.0175, .015, i / (len(hook) - 1)) if i < len(hook) - 5 else lerp(.015, .0025, (i - len(hook) + 5) / 4) for i in range(len(hook))]), "D4DAE2m")
    c.add(vm.ellipsoid(.017, .017, .017, 10, 7), LENS, tr(0, 0, .126))
    # A spring catch closes the hook, like a snap on a lifeline.
    s.on("_jaw_l").add(vm.tube([Vector((.004, 0, .006)), Vector((.030, 0, .050)), Vector((.040, 0, .090))], .0075, 6, [.009, .0075, .006]), COPPER + "m")
    # The wheel on the back turns; the pack behind it is a sea chest.
    helm(s.on("_reel"), tr(0, -.028, -.052), .170, .238)
    b = s.on("_spool")
    back = rot(y=180)
    helm(b, back @ tr(0, 0, .040), .158, .232, False)
    b.add(vm.moved(turned([(0, 0), (.050, 0), (.050, .052), (.040, .064), (0, .068)], 16), back @ rot(x=90)), BRASS + "m")
    b.add(vm.moved(vm.torus(.046, .007, 18, 5), back @ tr(0, 0, .056) @ rot(x=90)), "team")
    t = s.on("torso")
    for x in (-.085, .085):
        t.add(k.block(.024, .345, .104, .004), BRASS + "m", tr(x, .372, -.186), flat=True)
    # Rope ends where the tape was, a knot at each tip.
    for i, (x, ln) in enumerate(((-.05, .60), (.07, .50))):
        a, e = s.b.bone(f"_tails[{i}]"), s.b.bone(f"_tips[{i}]")
        pen = s.on(f"_tails[{i}]", lambda co, a=a, e=e: {a: 1 - smoothstep(-.22, -.42, co[1]), e: smoothstep(-.22, -.42, co[1])})
        line = sea.smooth([Vector(p) for p in ((0, .06, .02), (x * .3, -.12, -.05), (x, -.30, -.10), (x * .7, -ln, -.20))], 5)
        pen.add(vm.tube(line, .014, 6, [.0145 if j % 2 else .0118 for j in range(len(line))]), "C8A66A")
        pen.add(vm.ellipsoid(.023, .026, .023, 9, 6), "C8A66A", tr(*line[-2]))
        pen.add(vm.tube([line[-1], line[-1] + Vector((0, -.045, -.008))], .012, 6, [.010, .019]), "E6CE96")
    # A little black flag on the aerial: no skull, a radio wave.
    f = s.on("_aerial")
    pts = [Vector((-.100 - .150 * i / 6, .560 + .006 * i, -.050 + .016 * math.sin(i * 1.3))) for i in range(7)]
    f.add(vm.ribbon(pts, [(0, 0, 1)] * 7, .105, .006), "17131C")
    for z in (1, -1):
        for r in (.016, .030, .044):
            arc = [(-.142 - r * math.cos(g), .545 + r * math.sin(g)) for g in [math.radians(-48 + 16 * i) for i in range(7)]]
            f.add(vm.tube([Vector((x, y + .010, -.047 + .016 * math.sin((-.100 - x) / .150 * 6 * 1.3) + (.004 if z > 0 else -.010))) for x, y in arc], .0032, 3), "FFFFFFbn")
        f.add(vm.ellipsoid(.007, .007, .004, 8, 4), "FFFFFFbn", tr(-.142, .555, -.040 if z > 0 else -.056))
    f.add(vm.tube([Vector((-.060, .44, -.042)), Vector((-.130, .455, -.040))], .006, 5), WOOD)


def build(b):
    s = Skin(b, __file__)
    s.body(drop=["skirt", 10, 28] + list(range(58, 64)) + [65, 70, 74, 77] + list(range(90, 130)) + list(range(136, 155)) + [156, 157, 158] + list(range(192, 206)))
    horn(s)
    hat(s)
    chest(s)
    tails(s)
    boots(s)
    gear(s)
    parrot(s)
    sig.trim(b)
