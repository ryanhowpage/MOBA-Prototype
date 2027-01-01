"""Void Mantis (Deep Space): Null.

A praying mantis in green armor: a three-cornered mask with great violet eyes,
two folding blades from the shoulders (`_claw_l`, `_shear_l` and the right
ones) on top of the blade on its forearm, whip antennae (`_feeler_l`,
`_feeler_r`), wing covers over violet glass wings (`_wing_l`, `_hind_l` and the
right ones) and a ringed `_abdomen`.
"""

import math

import vm
from skinkit import Skin
from skins import _night_wings as nw
from vm import Matrix, Vector, lerp, rot, smoothstep, tr
from voyagers import o6kit as k

LEAF, JADE, MOSS = "8FE6B4", "2FA878", "135B48"
NIGHT, SHELL = "0B211C", "DDF7DC"
VIOLET, EDGE = "B45CFFg", "EBCBFFg"


def frame(a, b, up):
    """X runs from a to b, Y as near `up` as it can."""
    a, b = Vector(a), Vector(b)
    x = (b - a).normalized()
    y = (Vector(up) - x * x.dot(Vector(up))).normalized()
    z = x.cross(y)
    m = Matrix((x, y, z)).transposed().to_4x4()
    m.translation = a
    return m


# ------------------------------------------------------------------ the mask

CENTER = Vector((0, .010, .000))


def mantis(p):
    q = k.mirror(p)
    d = k.ell(q, (0, .030, -.030), (.115, .105, .120))
    d = k.su(d, k.ell(q, (.095, .078, .020), (.062, .054, .066)), .05)
    d = k.su(d, k.ell(q, (0, -.070, .070), (.052, .085, .050)), .06)
    return k.ss(d, k.ell(q, (.075, -.035, .125), (.040, .075, .035)), .03)


def near(x, y, z, lift=0.0):
    d = Vector((x, y, z)) - CENTER
    return k.on_field(mantis, CENTER, math.degrees(math.atan2(d.x, d.z)), math.degrees(math.asin(d.y / d.length)), lift, .5)[0]


def mask(s):
    h = s.on("head")
    yaws, pitch = k.turn(30, 18)
    low, mid, top = (k.srgb(c) for c in (MOSS, JADE, LEAF))

    def coat(co):
        w = smoothstep(-.14, .13, co[1])
        c = low + (mid - low) * min(1, w * 2) if w < .5 else mid + (top - mid) * (w * 2 - 1)
        seam = math.exp(-(co[0] / .007) ** 2) * (co[2] > 0)
        return tuple(c * (1 - .45 * seam))
    h.add(k.sculpt(mantis, CENTER, yaws, pitch, .5), coat)
    for side in (-1, 1):
        # Eyes at the corners, leaning out, with the dark spot that always
        # seems to look at you.
        e = tr(.138 * side, .092, .030) @ rot(z=-24 * side) @ rot(y=30 * side)
        deep, lit = k.srgb("6A22B4"), k.srgb("F0D2FF")

        def eye(co, deep=deep, lit=lit):
            spot = math.hypot(co[0], co[1] + .010) / .020
            net = .5 + .5 * math.cos(co[0] * 420) * math.cos(co[1] * 420)
            c = deep + (lit - deep) * (smoothstep(-.085, .06, co[1]) * .85 + .15 * net)
            return tuple(c * (1 - .85 * smoothstep(1.2, .7, spot) * (co[2] > 0)))
        h.add(vm.ellipsoid(.054, .080, .062, 20, 14), eye, e)
        h.add(vm.torus(.052, .0080, 20, 5), NIGHT, e @ tr(-.016 * side, 0, -.006) @ rot(z=90) @ vm.scl(1.42, 1, 1.12))
        arc = [Vector((.034 * math.cos(g), .056 * math.sin(g), .050)) for g in (math.radians(35 + 110 * i / 8) for i in range(9))]
        h.add(vm.tube(arc, .0050, 4), EDGE, e)
        # Jaws: two hooked mandibles and a feeler beside each.
        h.add(vm.tube([near(.034 * side, -.120, .10, -.008), near(.044 * side, -.130, .10, .012) + Vector((0, -.020, .012)), near(.012 * side, -.150, .10, .0) + Vector((0, -.030, .020))], .014, 7, [.016, .014, .003]), "C9F2A8")
        h.add(vm.tube([near(.050 * side, -.090, .09, -.004), near(.066 * side, -.115, .09, .020), near(.056 * side, -.150, .10, .028)], .006, 5, [.007, .006, .003]), MOSS)
        # Cheek plates.
        h.add(vm.tube([near(.020 * side, .100, .10, .000), near(.052 * side, .040, .11, .002), near(.050 * side, -.040, .11, .002), near(.026 * side, -.105, .11, .000)], .006, 5), LEAF)
        f = s.on("_feeler_l" if side > 0 else "_feeler_r")
        pts = [(0, 0, 0), (.020 * side, .100, .030), (.070 * side, .205, .020), (.150 * side, .270, -.040), (.235 * side, .280, -.120)]
        from skinkit import curve
        line = curve([Vector(p) for p in pts], 4)
        f.add(vm.tube(line, .010, 6, [lerp(.0105, .0025, i / (len(line) - 1)) for i in range(len(line))]), k.fade("0E3A30", LEAF, .05, .28, 1))
        for i in range(2, len(line) - 2, 3):
            f.add(vm.ellipsoid(.0115 - .0004 * i, .0085, .0115 - .0004 * i, 7, 5), LEAF, tr(*line[i]))
        h.add(vm.ellipsoid(.017, .015, .017, 8, 6), NIGHT, tr(.035 * side, .100, .050))
    # The slit that opens when it strikes: three small eyes and a line.
    for x, y in ((0, .088), (-.022, .062), (.022, .062)):
        h.add(vm.ellipsoid(.0095, .0095, .007, 8, 6), "var:_slit_mat", tr(*near(x, y, .11, .002)))
    h.add(vm.tube([near(0, y, .12, .003) for y in (.030, .0, -.030, -.060, -.090)], .0055, 5, [.003, .006, .006, .005, .002]), "var:_slit_mat")
    # A crest over the back of the head, with its team's light.
    for i in range(4):
        p = near(0, .13 - .045 * i, -.03 - .035 * i, -.004)
        h.add(vm.moved(vm.ellipsoid(.082 - .010 * i, .026, .046, 12, 6), rot(x=-38 - 22 * i)), k.fade(MOSS, JADE, -.02, .03, 1), tr(*p))
    h.add(vm.tube([near(0, y, z, .022) for y, z in ((.135, .01), (.120, -.06), (.075, -.12), (.010, -.14))], .008, 5), "team")


# ------------------------------------------------------------------ the shell

def shell(s):
    t = s.on("torso")
    # The long neck shield of a mantis: a high collar ridged down the back.
    t.add(vm.loft([(.500, .150, .118, 2.2, 0, -.012), (.560, .176, .140, 2.2, 0, -.014), (.625, .150, .130, 2.1, 0, -.014), (.690, .098, .096, 2.0, 0, -.010), (.735, .070, .070, 2.0, 0, -.004)], 22, cap0=.2, cap1=None), k.fade(MOSS, JADE, .50, .72, 1))
    for i in range(4):
        y = .545 + .050 * i
        r = (.180, .160, .118, .086)[i]
        t.add(vm.moved(vm.band(-.008, .008, r, r * .80, 2.1, .014, 22), tr(0, y, -.013) @ rot(x=8)), LEAF)
    for i in range(5):  # thorns down the spine of the shield
        t.add(vm.moved(vm.tube([(0, 0, 0), (0, .010, -.028), (0, .030, -.050)], .012, 5, [.014, .010, .001]), tr(0, .700 - .050 * i, -.085 - .020 * i)), SHELL)
    # Belly plates: pale rings in front.
    for i in range(4):
        y = .215 + .062 * i
        t.add(k.plate([(-.070 + .004 * i, .024), (.070 - .004 * i, .024), (.054, -.030), (0, -.044), (-.054, -.030)], .018, .005), k.fade("A9DDB0", SHELL, -.04, .03, 1), tr(0, y, .104 + .008 * i) @ rot(x=-6), flat=True)
    # The abdomen.
    a = s.on("_abdomen")
    path = [Vector((0, 0, 0)), Vector((0, -.065, -.085)), Vector((0, -.150, -.150)), Vector((0, -.240, -.190)), Vector((0, -.325, -.205)), Vector((0, -.400, -.190)), Vector((0, -.455, -.155))]
    for i, (p, q) in enumerate(zip(path, path[1:])):
        d = q - p
        m = tr(*(p + d * .5)) @ rot(x=math.degrees(math.atan2(d.z, -d.y)) * -1)
        r = (.080, .094, .094, .084, .066, .044)[i]
        a.add(vm.ellipsoid(r, d.length * .74, r * .88, 14, 8), k.fade(LEAF, MOSS, -.06, .06, 1), m)
        if i in (1, 3):
            a.add(vm.band(-.007, .007, r * 1.02, r * .91, 2, .012, 18), "team", m @ tr(0, d.length * .40, 0))
        elif i < 5:
            a.add(vm.band(-.008, .008, r * .98, r * .86, 2, .010, 16), NIGHT, m @ tr(0, d.length * .42, 0))
    for side in (-1, 1):
        a.add(vm.tube([(.018 * side, -.450, -.150), (.040 * side, -.490, -.120), (.046 * side, -.520, -.070)], .008, 5, [.010, .007, .001]), SHELL)


# ------------------------------------------------------------------ the blades

HINGE = Vector((.30, -.22, .30))


def claws(s):
    for side in (1, -1):
        flip = vm.scl(side, 1, 1)
        c = s.on("_claw_l" if side > 0 else "_claw_r")
        knee = Vector((.255, .165, .130))
        green = k.fade(MOSS, JADE, -.05, .16, 1)
        c.add(vm.moved(vm.ellipsoid(.066, .062, .066, 12, 8), flip), JADE)
        c.add(vm.moved(vm.tube([(0, 0, 0), (.110, .080, .045), (.200, .150, .100), knee], .040, 10, [.040, .036, .034, .042]), flip), green)
        c.add(vm.moved(vm.ellipsoid(.047, .047, .047, 12, 8), flip @ tr(*knee)), LEAF)
        # The spined arm: deep in the middle, with thorns on its inner edge.
        mid = knee.lerp(HINGE, .42) + Vector((.040, 0, .020))
        c.add(vm.moved(vm.tube([knee, knee.lerp(mid, .5) + Vector((.012, 0, .010)), mid, mid.lerp(HINGE, .55), HINGE], .055, 12, [.038, .056, .062, .048, .030]), flip), k.fade(MOSS, LEAF, -.24, .20, 1))
        m = frame(knee, HINGE, (-1, .2, .7))
        long = (HINGE - knee).length
        for i in range(6):
            x = long * (.16 + .135 * i)
            l = (.060, .078, .066, .078, .060, .050)[i]
            c.add(vm.moved(vm.tube([(x, .030, .010), (x - .006, .030 + l * .6, .006), (x - .022, .040 + l, 0)], .010, 5, [.013, .009, .001]), flip @ m), SHELL)
        out = [knee.lerp(HINGE, t) + Vector((.062 + .036 * math.sin(math.pi * t), 0, .012 + .028 * math.sin(math.pi * t))) for t in (.14, .30, .46, .62, .78)]
        c.add(vm.moved(vm.tube(out, .009, 5), flip), "team")
        # The blade folds back along the arm.
        b = s.on("_shear_l" if side > 0 else "_shear_r")
        b.add(vm.moved(vm.ellipsoid(.036, .036, .036, 10, 7), flip), NIGHT)
        m = frame((0, 0, 0), (-.170, .365, .085), (-.5, -.2, .8))
        top = [(0, -.022), (.10, -.040), (.22, -.044), (.34, -.022), (.440, .034)]
        teeth = []
        for i in range(7):
            x = .385 - .050 * i
            y = .030 * math.sin(math.pi * min(1, x / .44)) + .014
            teeth += [(x + .010, y + .010), (x - .022, y - .002)]
        b.add(vm.moved(k.plate(top + teeth + [(0, .024)], .017, .005), flip @ m), VIOLET)
        b.add(vm.moved(vm.tube([m @ Vector((x, y, 0)) for x, y in ((-.01, -.018), (.10, -.040), (.22, -.045), (.34, -.024), (.430, .026))], .012, 6, [.022, .018, .015, .010, .002]), flip), JADE)


# ------------------------------------------------------------------ the wings

COVER = [(.0, .03), (.085, .02), (.190, -.110), (.285, -.300), (.335, -.500), (.330, -.625), (.255, -.560), (.145, -.390), (.050, -.200), (.0, -.05)]
GLASS = [(.01, .03), (.130, .00), (.300, -.120), (.425, -.300), (.470, -.500), (.395, -.560), (.300, -.640), (.215, -.600), (.130, -.610), (.060, -.420), (.0, -.10)]


def wings(s):
    jade = [k.srgb(c) for c in (MOSS, JADE, LEAF)]

    def leaf(u, v):
        w = .5 + .5 * math.sin(u * 40)
        c = jade[0] + (jade[1] - jade[0]) * smoothstep(0, .6, v)
        return Vector(c + (jade[2] - c) * (smoothstep(.70, 1, v) * .75 + .10 * w))
    for side in (1, -1):
        f = nw.Wing(COVER, (.02, -.01), cup=-.05, veins=5, pleat=.006, thick=.014)
        f.build(s.on("_wing_l" if side > 0 else "_wing_r"), side, rot(y=16) @ rot(x=9) @ tr(0, 0, -.020), leaf, [.02, .35, .65, .85, 1.0], 22)
        for u in (.22, .34, .46, .58, .72):
            f.vein(u, .05, .96, .0060, LEAF + "n")
        f.strip(.80, .85, .22, .62, "team", 12)
        h = nw.Wing(GLASS, (.02, -.01), cup=.04, veins=6, pleat=.008, scallop=.10, thick=.006)
        h.build(s.on("_hind_l" if side > 0 else "_hind_r"), side, rot(y=26) @ rot(x=5) @ rot(z=12), "A94DFFc", [.02, .5, 1.0], 26)
        for u in (.12, .25, .38, .50, .62, .75, .88):
            h.vein(u, .03, .97, .0060, "D9A6FFg")


def edge_at(piece, y):
    """How far forward (Z) a blade's cutting edge stands at height `y`."""
    pts = [piece["local"] @ v.co for v in piece["bm"].verts]
    hits = []
    for e in piece["bm"].edges:
        a, b = (piece["local"] @ v.co for v in e.verts)
        if min(a.y, b.y) <= y <= max(a.y, b.y) and abs(a.y - b.y) > 1e-6:
            hits.append(lerp(a.z, b.z, (y - a.y) / (b.y - a.y)))
    return max(hits, default=max(p.z for p in pts))


def build(b):
    s = Skin(b, __file__)

    def change(p):
        i = p["i"]
        if i == 105:
            p["color"] = lambda co: tuple(k.srgb(MOSS))
        elif i in (5, 6, 11, 12, 19, 20, 25, 26, 58, 61, 70, 73, 78, 88, 95, 100):
            p["color"] = k.fade(JADE, LEAF, -.70, .10, 1)
        elif i in (1, 15):
            p["color"] = k.fade(JADE, LEAF, -.30, .0, 1)
        elif i in (2, 7, 16, 21, 56, 57, 59, 60, 67, 68, 69, 87, 93, 96, 106):
            p["color"] = lambda co: tuple(k.srgb("1F7A60"))
    own = s.body(drop=["cowl", "@head", 29, 34, 35, 36, 37, 38, 39, 40, 41, 42, 43, 44, *range(45, 51)], change=change)
    steel = next(p for p in own if p["i"] == 102)
    mask(s)
    shell(s)
    claws(s)
    wings(s)
    # Teeth on the forearm blade.
    e = s.on("_blade")
    for y in (.06 - .10 * i for i in range(7)):
        z = edge_at(steel, y)
        e.add(vm.tube([(-.04, y, z - .012), (-.04, y - .015, z + .034)], .010, 4, [.015, .001]), VIOLET)
