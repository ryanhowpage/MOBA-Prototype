"""Best Friend (Flagship): Rover, who always was a good dog.

Form 1, Patched Flag: a battered little rover with rubber ears, a wet nose, a
collar, a spring for a tail and a flag sewn from everybody's old shirts.
Form 2, Steel Wolf: the crate is gone; a wolf of new steel stands there, in a
mane of blades, with a chest ram and the old flag for a saddle blanket.
Form 3, Star Hound: a hound of night sky with a star at every joint, thin
lines between them and a mane and tail of starlight.
Forms 2 and 3 stand on the model script's own legs; the wheels are gone.
"""

import math

import vm
from skinkit import Skin, curve, rgb, turned
from skins import _heroes as h
from skins._night_wings import feather, plume
from vm import Vector, lerp, rot, scl, smoothstep, tr
from voyagers import o6kit as k

BROWN, TAN, CREAM, BLACK, BONE = "7A4E30", "C98A4B", "F1E4CA", "20222A", "FFF6E2"
MAST = list(range(194, 203))
HULL, DECK, GEAR = list(range(0, 58)), list(range(58, 84)), list(range(84, 172))
BLADE, RADIO, WINCH, HOOK = list(range(172, 194)), list(range(227, 245)), list(range(245, 253)), list(range(253, 257))
HEAD = list(range(203, 227))


def build(b, form):
    s = Skin(b, __file__, form)
    (scruffy, wolf, stars)[form - 1](s, b)


# ------------------------------------------------------------------ form 1

def tape(p, m, w, hgt, color):
    """A patch of tape with two stitches."""
    p.add(k.block(w, hgt, .010, .003), color, m, flat=True)
    for d in (-1, 1):
        p.add(k.bar(.008, hgt * .5, .006), CREAM if color != CREAM else BROWN, m @ tr(w * .28 * d, 0, .005) @ rot(z=14 * d), flat=True)


def bone(size):
    parts = [vm.moved(vm.cylinder(size * .16, size * .16, size * .9, 8), tr(size * .45, 0, 0) @ rot(z=90))]
    for x in (-1, 1):
        for y in (-1, 1):
            parts.append(vm.moved(vm.ellipsoid(size * .19, size * .19, size * .14, 8, 6), tr(size * .47 * x, size * .14 * y, 0)))
    return vm.merge(*parts)


def scruffy(s, b):
    paint = {205: BROWN, 210: BROWN, 173: BROWN}      # 205 and 210: the patch round one eye

    def change(p):
        if p["i"] in paint:
            p["color"] = lambda co, c=rgb(paint[p["i"]]): c
        return True
    s.body(drop=MAST + [28, 29, 30, 31, 1, 8] + [231, 232, 233, 234, 235, 236, 237, 238, 223, 224] + WINCH[2:5], change=change)
    q = s.on("_body")
    tape(q, tr(-.21, .205, .23) @ rot(x=-90, y=0) @ rot(z=20), .17, .12, TAN)
    tape(q, tr(.462, .02, .16) @ rot(y=90) @ rot(z=-14), .20, .11, "6FA9B8")
    tape(q, tr(-.462, .02, .16) @ rot(y=-90) @ rot(z=10), .22, .12, "E8A33A")
    d = s.on("_panel")
    tape(d, tr(-.24, .036, .14) @ rot(x=-90) @ rot(z=28), .30, .16, "E8A33A")
    tape(d, tr(-.24, .040, .14) @ rot(x=-90) @ rot(z=-62), .30, .10, "F1E4CA")
    tape(d, tr(.27, .036, -.05) @ rot(x=-90) @ rot(z=-18), .24, .17, "6FA9B8")
    # A bone painted on the blade, and tooth marks along its edge.
    q = s.on("_blade")
    q.add(bone(.42), BONE, tr(0, .005, .222) @ rot(x=4) @ rot(z=-8) @ scl(1, 1, .32))
    for d in (-1, 1):
        q.add(h.star(4, .05, .02, .006, puff=.004), "6FA9B8", tr(.45 * d, .04, .235) @ rot(z=20 * d), flat=True)
    # A gooseneck that has been fixed before, in a collar: leather with studs,
    # the team's light and a brass tag.
    q = s.on("_mast")
    q.add(turned([(.095, -.03), (.100, .02), (.070, .055), (.045, .06)], 18), TAN)
    q.add(h.limb([(0, .03, -.01), (0, .16, -.03), (0, .27, .02), (0, .36, .10)], [.050, .046, .044, .042], 14), CREAM)
    for y, z, x in ((.10, -.022, 4), (.145, -.030, 0)):
        q.add(vm.torus(.052, .012, 16, 6), "39435A", tr(0, y, z) @ rot(x=-x))
    m = tr(0, .245, .002) @ rot(x=32)
    q.add(turned([(.050, -.032), (.074, -.030), (.080, 0), (.074, .030), (.050, .032)], 20), "2F6FB0", m)
    q.add(vm.torus(.078, .010, 20, 6), "team", m @ tr(0, .036, 0))
    q.add(vm.cylinder(.042, .042, .010, 14), "F6C452m", tr(0, .180, .078) @ rot(x=78), flat=True)
    q.add(h.star(5, .026, .012, .006, puff=.004), BROWN, tr(0, .182, .090) @ rot(x=-12), flat=True)
    # A dog's face: snout, nose, a jaw that drops open, one bent whisker wire.
    p = s.on("head")
    p.add(h.along([(.06, .075, .050, 0), (.14, .072, .050, 0), (.215, .058, .042, 0), (.240, .030, .022, 0)], 14, 2.6), CREAM, tr(0, -.105, 0))
    p.add(vm.ellipsoid(.036, .026, .028, 12, 8), BLACK, tr(0, -.075, .236))
    p.add(vm.ellipsoid(.010, .005, .006, 6, 4), "FFFFFFn", tr(-.010, -.060, .256))
    j = s.on("_jaw")
    j.add(h.along([(.0, .058, .018, 0), (.10, .055, .020, 0), (.17, .040, .014, 0)], 12, 2.6), TAN)
    j.add(vm.ellipsoid(.030, .008, .055, 10, 6), "F08A8An", tr(0, .018, .125) @ rot(x=12))
    for name, d in (("_ear_l", 1), ("_ear_r", -1)):
        e = s.on(name)
        rows = [(0, 0, 0), (.055 * d, -.015, -.005), (.085 * d, -.085, .0), (.090 * d, -.165, .012), (.078 * d, -.215, .022)]
        bm = vm.ribbon([Vector(r) for r in rows], [(0, 1, 0), (.6 * d, .8, 0), (1 * d, .2, 0), (1 * d, 0, 0), (1 * d, -.2, 0)], .1, .020, [.085, .105, .115, .10, .05])
        e.add(bm, BROWN)
        e.add(vm.cylinder(.020, .020, .024, 10), "A3ABB6m", tr(.012 * d, .006, 0))
        if d < 0:
            tape(e, tr(.103 * d, -.12, .006) @ rot(y=90 * d), .055, .07, TAN)
    # The tail: a spring with a tuft.
    spring(s)
    patched_flag(s)
    q = s.on("_hook")
    q.add(bone(.15), BONE, tr(0, -.24, 0) @ rot(y=90))


def spring(s):
    n = 0
    for i, turns in enumerate((3, 3, 2)):
        p = s.on("_tails[%d]" % i)
        pts, r = [], .040 - .006 * i
        for q in range(turns * 8 + 1):
            a = 2 * math.pi * q / 8
            pts.append(Vector((r * math.cos(a), r * math.sin(a), -.155 * q / (turns * 8))))
        p.add(vm.tube(pts, .010, 5), "C6CEDAm")
        n += turns
    p.add(vm.ellipsoid(.050, .050, .060, 12, 8), BROWN, tr(0, 0, -.16))
    p.add(h.dots([(Vector((.03 * math.cos(a), .03 * math.sin(a), -.205)), Vector((math.cos(a), math.sin(a), -1))) for a in (0, 2.1, 4.2)], .03), TAN)


def patched_flag(s):
    """A tall flag of nine scraps, on a pole that has been mended."""
    a = s.on("_antenna")
    a.add(vm.cylinder(.013, .016, .62, 8), "A9744A", tr(0, .07, 0))
    a.add(vm.torus(.018, .008, 10, 5), CREAM, tr(0, .30, 0))
    a.add(vm.torus(.018, .008, 10, 5), CREAM, tr(0, .325, 0))
    a.add(vm.ellipsoid(.028, .028, .028, 10, 7), "core", tr(0, .705, 0))
    f = s.on("_pennants")
    scraps = [["E8A33A", "6FA9B8", "F1E4CA"], ["F1E4CA", "D9694A", "E8A33A"], ["6FA9B8", "F1E4CA", "8A6BB0"]]
    at = lambda u, t: (.035 * math.sin(u * 5.5) * u + .010 * math.sin(t * 6), .165 - .34 * t * (1 - .10 * u), -.012 - .46 * u)
    for i in range(3):
        for j in range(3):
            us = [(i + q / 3) / 3 for q in range(4)]
            ts = [(j + q / 2) / 3 for q in range(3)]
            c = rgb(scraps[j][i])
            h.cloth(f, at, us, ts, lambda u, t, c=c: c, thick=.012)
    for w in (1 / 3, 2 / 3):
        f.add(vm.tube([Vector(at(q / 9, w)) for q in range(10)], .009, 4), "5A3A26n")
        f.add(vm.tube([Vector(at(w, q / 6)) for q in range(7)], .009, 4), "5A3A26n")
    # A paw print sewn on both sides, and the team's light along the free edge.
    for d in (-1, 1):
        for y, z, r in ((0, 0, .048), (.062, -.052, .020), (.080, -.018, .022), (.080, .020, .022), (.062, .054, .020)):
            c = Vector(at(.5, .5)) + Vector((.012 * d, y - .02, z))
            f.add(vm.ellipsoid(.006, r, r * .95, 10, 6), "3A2A22n", tr(*c))
    f.add(vm.tube([Vector(at(1.0, q / 6)) for q in range(7)], .013, 6), "team")


# ------------------------------------------------------------------ the hound (forms 2 and 3)

BODY = [(-.62, .06, .07, .13), (-.54, .16, .155, .11), (-.40, .205, .20, .08), (-.22, .175, .165, .08), (0, .205, .19, .06),
        (.20, .250, .245, .04), (.36, .245, .245, .05), (.47, .17, .19, .08), (.54, .07, .09, .10)]
SKULL = [(-.18, .05, .06, .01), (-.14, .115, .115, .01), (-.03, .145, .130, .015), (.07, .118, .100, .0), (.15, .078, .068, -.022),
         (.26, .062, .052, -.032), (.33, .048, .040, -.034), (.365, .020, .018, -.030)]
JAW = [(-.02, .06, .03, .0), (.08, .060, .030, .0), (.20, .046, .022, .004), (.29, .028, .014, .010)]
LEGS = (("_legs[0]", "_shins[0]", 1, 1), ("_legs[1]", "_shins[1]", -1, 1), ("_legs[2]", "_shins[2]", 1, -1), ("_legs[3]", "_shins[3]", -1, -1))


def ring_at(z, a, lift=0.0, rings=BODY):
    """A place on the body: `a` degrees from the back's middle, to the left."""
    import numpy as np
    w, t, y = (float(np.interp(z, [r[0] for r in rings], [r[i] for r in rings])) for i in (1, 2, 3))
    n = Vector((math.sin(math.radians(a)), math.cos(math.radians(a)), 0))
    return Vector((n.x * (w + lift), y + n.y * (t + lift), z)), n


def big(s, node):
    """A pen for the head and what hangs on it, drawn a fifth larger."""
    at = {"_jaw": (0, -.085, .02), "_ear_l": (.095, .1, -.05), "_ear_r": (-.095, .1, -.05)}.get(node, (0, 0, 0))
    p = s.on(node)
    p.place = tr(*[.2 * c for c in at]) @ scl(1.2, 1.2, 1.2)
    return p


def drape(s, paint):
    """A blanket over the back, hanging down both sides; the team's light on its hems."""
    p = s.on("_panel", like="_body")
    at = lambda u, t: ring_at(lerp(.12, -.34, t), lerp(-104, 104, u), .022 + .010 * math.sin(t * 9 + u * 7) * abs(u - .5))[0]
    us, ts = [i / 20 for i in range(21)], [i / 9 for i in range(10)]
    h.cloth(p, at, us, ts, paint, thick=.012)
    for u in (0, 1):
        p.add(vm.tube([Vector(at(u, t)) for t in ts], .012, 5), "team")
    for t in (0, 1):
        p.add(vm.tube([Vector(at(u, t)) for u in us], .010, 5), "F2C35Am")


def flesh(s, coat, lit, slim=1.0):
    """Body, neck, head, legs: the shape both hounds share."""
    put = (lambda p, bm, c=coat, m=None: h.bright(p, bm, c, m)) if lit else (lambda p, bm, c=coat, m=None: p.add(bm, c, m))
    put(s.on("_body"), vm.moved(h.along(BODY, 24, 2.1), scl(slim, 1, 1)))
    put(s.on("_mast"), h.limb([(0, -.20, -.12), (0, .06, -.05), (0, .25, .04), (0, .39, .10)], [.20, .195, .165, .125], 18, flat=.95))
    p = big(s, "head")
    put(p, h.along(SKULL, 18, 2.2))
    put(big(s, "_jaw"), h.along(JAW, 12, 2.3), coat, tr(0, -.01, 0))
    p.add(vm.ellipsoid(.032, .024, .026, 10, 7), BLACK, tr(0, -.005, .355))
    for leg, shin, d, front in LEGS:
        p, q = s.on(leg), s.on(shin)
        if front > 0:
            put(p, h.limb([(0, .08, -.02), (0, -.10, -.01), (0, -.27, -.03)], [.125, .092, .066], 14, flat=.9))
            put(q, h.limb([(0, .02, 0), (0, -.12, .010), (0, -.27, .015)], [.066, .054, .046], 12))
        else:
            put(p, h.limb([(0, .08, .02), (0, -.09, .06), (0, -.24, .06)], [.155, .125, .072], 14, flat=.8))
            put(q, h.limb([(0, .02, 0), (0, -.09, -.13), (0, -.27, -.115)], [.072, .046, .042], 12))
        z = .045 if front > 0 else -.085
        put(q, h.along([(-.07, .045, .030, 0), (-.01, .070, .042, .004), (.06, .072, .036, 0), (.10, .045, .024, -.006)], 12, 2.4), coat, tr(0, -.288, z))


def tail(s, spots_, low, high, lit):
    """Locks along the three joints: [(joint, z, count, length, radius)]."""
    r = h.rng(9)
    for i, z, n, ln, rad in spots_:
        rows = []
        for q in range(n):
            a = 2 * math.pi * (q + r.random() * .5) / n
            rows.append(((math.cos(a) * .035, math.sin(a) * .035, z), (math.cos(a) * .32, math.sin(a) * .32 + .05, -1), ln * r.uniform(.85, 1.1), rad))
        bm, look = h.locks(r, rows, low, high, droop=.05)
        p = s.on("_tails[%d]" % i)
        (h.bright if lit else lambda a, *c: a.add(*c))(p, bm, look)


def eyes(s, color):
    p = big(s, "head")
    for d in (-1, 1):
        m = tr(.098 * d, .038, .085) @ rot(y=52 * d) @ rot(z=-22 * d)
        p.add(vm.ellipsoid(.040, .022, .012, 10, 6), BLACK + "n", m)
        p.add(vm.ellipsoid(.031, .013, .012, 10, 6), color, m @ tr(0, 0, .005))


def blades(s, node, rows, low, high, quill, lit=False):
    """Rings of long blades swept back: (y, z, radius x, radius z, count, length, width, tilt, a0)."""
    from skins.kite_sky_whale import feather_paint
    p = s.on(node)
    for y, z, rx, rz, n, ln, w, tilt, a0 in rows:
        for i in range(n):
            a = a0 + (360 - 2 * a0) * (i / (n - 1) if a0 else i / n)
            q = math.radians(a)
            at = tr(math.sin(q) * rx, y, z + math.cos(q) * rz) @ rot(y=a) @ rot(x=-tilt)
            f = vm.moved(feather(ln, w, bend=-.02, cup=.16, ridge=.16), at)
            look = feather_paint(at, ln, low, high, quill)
            h.bright(p, f, look) if lit else p.add(f, look)


def gone(s):
    s.body(drop=HULL + DECK + GEAR + BLADE + RADIO + WINCH + HOOK + HEAD + MAST + [257, 258, 259])


def wolf(s, b):
    gone(s)
    steel, dark, pale, blue, gold = "7C8CA6m", "39435A", "F3F7FC", "2F62B8", "F2C35Am"
    flesh(s, steel, False)
    q = s.on("_body")
    # Plates: a spine of blades, big shoulders and haunches with gold rims.
    for i in range(2):
        c, n = ring_at(-.42 - .11 * i, 0, .012)
        q.add(k.shard([(.045, 0, .05), (-.045, 0, .05), (.030, 0, -.05), (-.030, 0, -.05), (0, .085 - .008 * i, -.085)], .002), pale, tr(*c), flat=True)
    for d in (-1, 1):
        for z, y, r, t in ((.33, .04, .185, .075), (-.42, .06, .190, .075)):
            at = tr(.205 * d, y, z) @ rot(z=-8 * d)
            q.add(vm.ellipsoid(t + .02, r, r * .92, 16, 9), pale, at)
            q.add(vm.moved(vm.torus(r * .94, .013, 22, 5), rot(z=90)), gold, at @ tr(.030 * d, 0, 0) @ scl(1, 1, .92))
            q.add(vm.moved(vm.torus(r * .62, .011, 20, 5), rot(z=90)), "team", at @ tr((t * .80 + .012) * d, 0, 0) @ scl(1, 1, .92))
            q.add(h.star(8, .060, .026, .014, puff=.014), blue, at @ tr((t + .020) * d, 0, 0) @ rot(y=90 * d), flat=True)
        # Ribs of dark steel between the plates.
        for j in range(4):
            z = -.17 + .085 * j
            pts = [ring_at(z + .02 * i / 6, d * (38 + 95 * i / 6), .006)[0] for i in range(7)]
            q.add(vm.tube(pts, .013, 5), dark)
    # The patched flag has become its saddle blanket.
    scraps = ["E8A33A", "2F62B8", "F1E4CA", "D9694A", "6FA9E8", "F1E4CA", "2F62B8"]
    quilt = lambda u, t: rgb(scraps[(int(min(u, .999) * 7) * 3 + int(min(t, .999) * 3) * 2) % 7])
    drape(s, quilt)
    s.light("_body", (0, .165, -.655), .16, turn=(12, 0, 0))
    # The chest ram: a crescent plow with teeth.
    p = s.on("_blade")
    for d in (-1, 1):
        for i, (x, w, y) in enumerate(((.10, .20, 0), (.27, .18, .015), (.42, .14, .04))):
            m = tr(x * d, y - .01, .155 - .040 * i - .02 * i * i) @ rot(y=(10 + 17 * i) * d)
            p.add(k.block(w, .30 - .055 * i, .030, .010), "DCE4EFm" if i % 2 == 0 else steel, m, flat=True)
            p.add(k.block(w, .020, .040, .006), "team", m @ tr(0, .160 - .028 * i, 0), flat=True)
            for t in (-.28, .28):
                p.add(k.shard([(.030, 0, .012), (-.030, 0, .012), (.030, 0, -.014), (-.030, 0, -.014), (0, -.085 + .012 * i, .045)], .002), gold, m @ tr(w * t, -.145 + .027 * i, 0), flat=True)
    for d in (-1, 1):
        p.add(vm.tube([Vector((.09 * d, .02, -.16)), Vector((.12 * d, .0, 0)), Vector((.15 * d, -.02, .13))], .026, 7), dark)
    p.add(h.star(4, .115, .040, .020, puff=.022), gold, tr(0, .0, .185), flat=True)
    p.add(vm.ellipsoid(.030, .030, .016, 10, 6), "core", tr(0, 0, .205))
    # The mane.
    blades(s, "_mast", ((.33, .065, .120, .125, 12, .22, .110, 30, 34), (.23, .025, .150, .150, 13, .26, .120, 32, 30), (.10, -.03, .185, .175, 14, .29, .13, 36, 28)), "5F6E88", "F4F8FD", "C9D4E4")
    q = s.on("_mast")
    q.add(vm.torus(.142, .016, 24, 6), "team", tr(0, .345, .075) @ rot(x=28))
    # Head: brow, cheeks and muzzle plates; ears of folded steel.
    p = big(s, "head")
    p.add(k.shard([(.045, .130, -.04), (-.045, .130, -.04), (.030, .055, .16), (-.030, .055, .16), (.055, .095, .06), (-.055, .095, .06), (0, .165, -.05), (0, .065, .19), (0, .110, -.13)], .004), pale, flat=True)
    p.add(h.star(4, .040, .014, .010, puff=.010), gold, tr(0, .128, .040) @ rot(x=-62), flat=True)
    for d in (-1, 1):
        for i, (y, ln) in enumerate(((.02, .15), (-.035, .17), (-.085, .14))):
            p.add(k.shard([(.105 * d, y + .032, .02), (.105 * d, y - .030, .02), (.130 * d, y, .03), (.150 * d, y - .030, -.02 - ln), (.095 * d, y, -.03)], .003), pale if i != 1 else "BCC8D8m", flat=True)
        p.add(k.shard([(.045 * d, .050, .115), (.112 * d, .078, .045), (.112 * d, .058, .045), (.050 * d, .030, .125), (.075 * d, .085, .06)], .003), dark, flat=True)
        for z in (.215, .262, .300):
            p.add(k.shard([(.050 * d, -.058, z + .012), (.050 * d, -.058, z - .012), (.038 * d, -.058, z), (.046 * d, -.095, z)], .001), "FFFFFF", flat=True)
        e = big(s, "_ear_l" if d > 0 else "_ear_r")
        e.add(h.ear([(0, -.02, 0), (.012 * d, .07, -.006), (.022 * d, .13, -.012), (.030 * d, .195, -.03)], [.058, .056, .034, .003], .016), pale, rot(y=16 * d))
        e.add(h.ear([(0, .0, .010), (.012 * d, .06, .006), (.020 * d, .12, .0)], [.032, .030, .008], .008), blue + "n", rot(y=16 * d))
    eyes(s, "FFD98Ag")
    # Legs: greaves and claws.
    for leg, shin, d, front in LEGS:
        q = s.on(shin)
        z = .010 if front > 0 else -.125
        q.add(turned([(.058, -.21), (.070, -.20), (.076, -.12), (.064, -.09)], 14), pale, tr(0, 0, z))
        q.add(vm.torus(.076, .010, 16, 5), "team", tr(0, -.125, z))
        for x in (-1, 0, 1):
            q.add(k.shard([(.014, .016, 0), (-.014, .016, 0), (.012, -.012, 0), (-.012, -.012, 0), (0, -.018, .065)], .001), gold, tr(.036 * x, -.292, z + .065 + (.03 if front > 0 else .055)), flat=True)
        s.on(leg).add(vm.ellipsoid(.055, .050, .060, 10, 7), dark, tr(0, -.265, -.02 if front > 0 else .065))
    tail(s, ((0, .02, 7, .24, .042), (0, -.09, 7, .24, .048), (1, -.03, 7, .25, .050), (1, -.12, 7, .24, .046), (2, -.04, 7, .25, .040), (2, -.12, 5, .22, .032)), "4C5A74", "F2F6FC", False)
    s.on("_tails[1]").add(vm.torus(.060, .013, 16, 6), "team", tr(0, 0, -.02) @ rot(x=90))
    s.on("_hook").add(h.star(4, .09, .035, .03, puff=.03), "core", flat=True)


# ------------------------------------------------------------------ form 3

def stars(s, b):
    gone(s)
    ink = h.night("090D34", "18277A", "5A38B4", "1F62B0", 3.6)
    line, star, silver = "BFE2FFg", "FFF4CFg", "E8F1FF"

    def coat(co):
        return h.mix(ink(co), rgb("5E8BE8"), .30 * smoothstep(.10, .26, co[1]))
    flesh(s, coat, True, .90)
    q = s.on("_body")
    r = h.rng(4)
    # The figure: a star at every joint, and lines from one to the next.
    for d in (-1, 1):
        fig = [(-.55, 22), (-.40, 62), (-.16, 48), (.08, 60), (.30, 44), (.36, 96), (.12, 118), (-.16, 112), (-.40, 62)]
        pts = [ring_at(z, a * d, .004) for z, a in fig]
        pts = [(Vector((c.x * .92, c.y, c.z)), n) for c, n in pts]
        q.add(h.dots([(c + n * .008, n, u) for (c, n), u in zip(pts[:-1], (.8, 1.5, .8, 1.0, 1.6, 1.0, .8, .9))], .046), star)
        for (c, n), (e, m) in zip(pts, pts[1:]):
            mid = (c + e) / 2
            z = mid.z
            a = math.degrees(math.atan2((n + m).x, (n + m).y))
            o, w = ring_at(z, a, .008)
            q.add(vm.tube(curve([c, Vector((o.x * .92, o.y, o.z)), e], 3), .0055, 4), line)
        for z in (.33, -.42):
            c, n = ring_at(z, 78 * d, .030)
            q.add(vm.torus(.115, .008, 24, 5), "team", k.place(Vector((c.x * .97, c.y, c.z)), n) @ rot(x=90))
    q.add(h.dots([(lambda c, n: (Vector((c.x * .92, c.y, c.z)), n, r.uniform(.4, .9)))(*ring_at(r.uniform(-.5, .45), r.uniform(-150, 150), .004)) for _ in range(110)], .016), "EAF4FFg")
    # The mane runs on down the spine, and streams off it like the northern lights.
    p = s.on("_panel", like="_body")
    rows = []
    for i in range(10):
        z = .20 - .080 * i
        for d in (-1, 0, 1):
            c, n = ring_at(z - (.03 if d else 0), 24 * d, -.02)
            rows.append((c, n * (.75 if d else 1.0) + Vector((0, .10, -1.25)), (.34 if d == 0 else .27) - .010 * i, .034))
    bm, look = h.locks(r, rows, "4F7BE6", "FFFFFF", droop=-.12)
    h.bright(p, bm, look)
    for d in (-1, 1):
        q.add(vm.tube([ring_at(.12 - .52 * i / 9, 40 * d, .004)[0] for i in range(10)], .012, 5), "team")
    s.light("_body", (0, .165, -.640), .12, turn=(12, 0, 0))
    # A comet-crescent rides before the chest in place of the ram.
    p = s.on("_blade")
    arc = [Vector((.46 * math.sin(a), .03 + .10 * (1 - math.cos(a)), .20 - .30 * (1 - math.cos(a)))) for a in [-1.15 + 2.3 * i / 8 for i in range(9)]]
    p.add(vm.tube(curve(arc, 2), .008, 5), line)
    p.add(h.dots([(c, Vector((c.x, 0, .35)), (.7, 1, .8, 1.2, 2.2, 1.2, .8, 1, .7)[i]) for i, c in enumerate(arc)], .058), star)
    low = [c + Vector((0, -.12 + .05 * abs(i - 4) / 4, -.03)) for i, c in enumerate(arc)]
    p.add(vm.tube(curve(low, 2), .010, 5), "team")
    p.add(h.lines(list(zip(arc[1:-1], low[1:-1])), .004), line)
    # Mane, tail, ears and brow of starlight.
    blades(s, "_mast", ((.35, .070, .118, .125, 12, .25, .095, 30, 34), (.24, .030, .148, .150, 13, .31, .105, 32, 30), (.10, -.03, .182, .175, 14, .36, .12, 36, 28)), "3F68DC", "FFFFFF", "FFFFFF", True)
    q = s.on("_mast")
    q.add(vm.torus(.140, .014, 24, 6), "team", tr(0, .350, .078) @ rot(x=28))
    q.add(h.star(8, .060, .024, .016, puff=.016), star, tr(0, .27, .235) @ rot(x=20), flat=True)
    p = big(s, "head")
    p.add(h.star(4, .072, .022, .012, puff=.014), star, tr(0, .128, .052) @ rot(x=-58), flat=True)
    p.add(h.lines([((0, .118, .09), (0, .050, .20)), ((0, .050, .20), (0, .022, .30)), ((.0, .128, .03), (.085, .135, -.04)), ((.0, .128, .03), (-.085, .135, -.04))], .005), line)
    p.add(h.dots([(Vector((0, .050, .205)), Vector((0, 1, .3)), .8), (Vector((0, .024, .30)), Vector((0, 1, .2)), .7)], .036), star)
    for d in (-1, 1):
        bm, look = h.locks(r, [((.105 * d, y, -.02), (.55 * d, u, -1), ln, .026) for y, u, ln in ((.03, .10, .17), (-.02, -.12, .19), (-.07, -.35, .17), (-.09, -.6, .13))], "3F68DC", "FFFFFF", droop=.1)
        h.bright(p, bm, look)
        e = big(s, "_ear_l" if d > 0 else "_ear_r")
        h.bright(e, h.ear([(0, -.02, 0), (.014 * d, .07, -.010), (.030 * d, .15, -.030), (.048 * d, .235, -.075)], [.052, .052, .032, .003], .014), h.fade(("24389E", "6FA0F0", "FFFFFF"), 0, .23), rot(y=16 * d))
        e.add(h.dots([(Vector((.050 * d, .240, -.075)), Vector((0, .4, 1)), 1)], .034), star)
    eyes(s, "FFF6D8g")
    for leg, shin, d, front in LEGS:
        p, q = s.on(leg), s.on(shin)
        z, zk = (.012, -.025) if front > 0 else (-.125, .065)
        out = Vector((d, 0, .25))
        p.add(h.dots([(Vector((.072 * d, -.265, zk + .015)), out, 1.2)], .050), star)
        q.add(h.dots([(Vector((.062 * d, -.235, z + .02)), out, 1.0)], .044), star)
        q.add(h.lines([((.072 * d, 0, .02 if front < 0 else 0), (.060 * d, -.12, z * .9)), ((.060 * d, -.12, z * .9), (.060 * d, -.235, z + .01))], .005), line)
        p.add(h.lines([((.120 * d, -.03, .01), (.074 * d, -.265, zk + .01))], .005), line)
        q.add(vm.torus(.062, .010, 16, 5), "team", tr(0, -.175, z))
        bm, look = h.locks(r, [((.045 * math.cos(a), -.22, z + .045 * math.sin(a)), (math.cos(a) * .5, -.5, math.sin(a) * .5 - .5), .11, .020) for a in [i * 1.05 + math.pi for i in range(6)]], "4F7BE6", "FFFFFF")
        h.bright(q, bm, look)
    tail(s, ((0, .02, 7, .28, .038), (0, -.09, 7, .30, .046), (1, -.03, 7, .32, .048), (1, -.12, 7, .32, .044), (2, -.04, 7, .32, .038), (2, -.12, 6, .30, .030)), "3F68DC", "FFFFFF", True)
    t = s.on("_tails[2]")
    t.add(h.dots([(Vector((0, .06, -.14)), Vector((0, 1, -.2)), 1.2), (Vector((.05, .02, -.30)), Vector((1, .5, 0)), .8), (Vector((-.05, .03, -.24)), Vector((-1, .5, 0)), .8)], .046), star)
    s.on("_tails[1]").add(vm.torus(.056, .012, 16, 6), "team", tr(0, 0, -.02) @ rot(x=90))
    s.on("_hook").add(h.star(4, .09, .035, .03, puff=.03), "core", flat=True)
