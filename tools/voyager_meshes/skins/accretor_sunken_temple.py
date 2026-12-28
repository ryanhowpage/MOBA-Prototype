"""Sunken Temple (Deep Space): Accretor.

The junk he pulls in is a drowned temple now. A round temple stands on his
collar with his own visor looking out between its columns (its copper dome is
_dome), a small gabled temple on each shoulder (_plates), five broken columns
ride the ring (_columns), blocks, a capital and jars drift with it (_rocks),
and the scrap hopper is full of jars and coral. Weed hangs down his front.
"""

import math
import random

import bmesh
import vm
from skinkit import Skin
from skins import _sea_life as sea
from vm import Vector, lerp, rot, smoothstep, tr
from voyagers import o6kit as k

STONE, SHADE, WEED = "FBF6E6", "B9C2B0", "3F9A7C"
COPPER, PATINA = "B8683A", "58B8A0"
KELP = ["1E6B4A", "3FA468", "A8D86A"]
CORAL = (["C2385A", "FF7E88", "FFD2C4"], ["D8742A", "FFB05A", "FFE6A8"])


def speckle(co):
    """Uneven growth on old stone, -1 to 1."""
    x, y, z = co[0], co[1], co[2]
    return .5 * math.sin(x * 47 + z * 29 + 1.7) + .5 * math.sin(y * 41 - x * 23 + z * 53)


def stone(low, high, reach=.5):
    """Marble, green with growth at `low` and clean from `reach` of the way up to `high`."""
    a, b, c = sea.rgb(STONE), sea.rgb(SHADE), sea.rgb(WEED)

    def fn(co):
        t = (co[1] - low) / max(high - low, 1e-6)
        n = speckle(co)
        return sea.blend(sea.blend(a, b, .22 + .30 * n), c, (1 - smoothstep(0.0, reach, t + .16 * n)) * .85)
    return fn


def fluted(h, r, flutes=10, taper=.86, rough=0.0, seed=0, rows=2):
    """A fluted shaft standing on the origin; `rough` breaks its top off."""
    rnd, n = random.Random(seed), flutes * 2
    cut = [rnd.uniform(-1, 1) * rough for _ in range(n)]
    tilt = rnd.uniform(0, 6.28)
    bm, loops = bmesh.new(), []
    for j in range(rows + 1):
        t = j / rows
        row = []
        for i in range(n):
            a = 2 * math.pi * i / n
            rr = r * lerp(1, taper, t) * (1.0 if i % 2 else .86)
            y = h * t
            if j == rows and rough:
                y += cut[i] * .5 + rough * 1.2 * math.cos(a - tilt)
            row.append(bm.verts.new((math.sin(a) * rr, y, math.cos(a) * rr)))
        loops.append(row)
    for a, b in zip(loops, loops[1:]):
        for i in range(n):
            j = (i + 1) % n
            bm.faces.new((a[i], a[j], b[j], b[i]))
    bm.faces.new(list(reversed(loops[0])))
    if rough:
        mid = bm.verts.new((0, h - rough * .4, 0))
        for i in range(n):
            bm.faces.new((loops[-1][i], loops[-1][(i + 1) % n], mid))
    else:
        bm.faces.new(loops[-1])
    return bm


def capital(r, wide=1.5, segs=12):
    """A Doric capital: a round cushion and a square slab, on the origin."""
    cushion = vm.lathe([(r * .92, 0), (r * 1.02, r * .10), (r * 1.0, r * .22), (r * wide * .92, r * .62), (r * wide * .92, r * .70)], segs)
    return vm.merge(cushion, vm.moved(k.block(r * wide * 2, r * .42, r * wide * 2, r * .08), tr(0, r * .90, 0)))


def crust(s, node, p, n, r):
    bm, paint = sea.barnacle(r, 1.0, 5)
    sea.put(s, node, bm, paint, local=k.place(Vector(p), Vector(n)) @ rot(x=90), ink=False)


# ------------------------------------------------------------------ the temple on his head

def round_temple(s):
    base = stone(-.09, .03, 1.0)
    for r, y in ((.310, -.075), (.285, -.045)):
        sea.put(s, "head", vm.lathe([(r - .008, y - .015), (r, y - .010), (r, y + .010), (r - .008, y + .015)], 20), base)
    for i in range(8):
        a = math.radians(22.5 + 45 * i)
        x, z = math.sin(a) * .250, math.cos(a) * .250 + .01
        sea.put(s, "head", fluted(.200, .028, 6, rows=1), stone(-.03, .17, .7), local=tr(x, -.030, z), ao=False)
        sea.put(s, "head", capital(.026, 1.35, 6), STONE, local=tr(x, .160, z) @ rot(y=22.5 + 45 * i), flat=True, ao=False)
    # The dome and its ring lift off as one piece.
    ring = vm.lathe([(.225, .066), (.292, .066), (.292, .100), (.283, .104), (.283, .136), (.306, .142), (.312, .160), (.300, .166), (.200, .168)], 26, False, False)
    sea.put(s, "_dome", ring, stone(-.05, .16, .5), local=tr(0, 0, .01))
    for i in range(18):
        a = math.radians(20 * i)
        sea.put(s, "_dome", k.bar(.030, .024, .010), SHADE, local=tr(math.sin(a) * .284, .120, .01 + math.cos(a) * .284) @ rot(y=20 * i), ink=False, flat=True)
    n, prof = 36, [(.272, .160), (.276, .190), (.262, .250), (.222, .315), (.155, .365), (.085, .392), (.050, .398)]
    bm, rows = bmesh.new(), []
    for r, y in prof:
        rows.append([bm.verts.new((math.sin(2 * math.pi * i / n) * r * (1.035 if i % 3 == 0 else 1), y, .01 + math.cos(2 * math.pi * i / n) * r * (1.035 if i % 3 == 0 else 1))) for i in range(n)])
    for a, b in zip(rows, rows[1:]):
        for i in range(n):
            j = (i + 1) % n
            bm.faces.new((a[i], a[j], b[j], b[i]))

    def dome(co):
        t = speckle(co) * .30 + (co[1] - .16) / .24
        c = sea.blend(sea.rgb(PATINA), sea.rgb(COPPER), smoothstep(.12, .60, t))
        rib = math.cos(math.atan2(co[0], co[2] - .01) * 12)
        return sea.blend(c, sea.rgb("F0B07A") if rib > .9 else sea.rgb("5C3524"), .30 if rib > .9 else (.28 if rib < .2 else .10))
    sea.put(s, "_dome", bm, dome, metal=True)
    fin = vm.lathe([(.056, .392), (.062, .402), (.034, .416), (.030, .440), (.050, .458), (.052, .478), (.026, .500), (.010, .545), (.004, .575)], 12)
    sea.put(s, "_dome", fin, "E0B45C", metal=True, local=tr(0, 0, .01))
    for deg, y, r in ((150, .215, .024), (166, .186, .018), (-60, .200, .022), (-46, .225, .015), (62, .190, .017)):
        a = math.radians(deg)
        crust(s, "_dome", (math.sin(a) * .268, y, .01 + math.cos(a) * .268), (math.sin(a), .35, math.cos(a)), r)
    bm, paint = sea.coral((-.16, .345, -.10), (-.5, 1, -.35), .24, CORAL[0], seed=5, levels=2, r=.017)
    sea.put(s, "_dome", bm, paint)


# ------------------------------------------------------------------ the temples on his shoulders

def shoulder(s, node, q):
    x0 = .105 * q
    at = lambda x, y, z=0: tr(x0 + x, y, z)
    base = stone(-.11, .02, .9)
    for w, d, y in ((.350, .470, -.095), (.318, .438, -.030)):
        sea.put(s, node, k.block(w, .034, d, .006), base, local=at(0, y), flat=True)
    s.on(node).add(k.block(.340, .030, .460, .004), "team", local=at(0, -.062), flat=True)
    for x in (-.115, .115):
        for z in (-.170, 0, .170):
            sea.put(s, node, fluted(.150, .024, 6, .88, rows=1), stone(-.01, .16, .6), local=at(x, -.013, z))
            sea.put(s, node, k.bar(.066, .018, .066), STONE, local=at(x, .144, z), flat=True)
    # The room between the columns, lit from inside.
    sea.put(s, node, k.block(.135, .150, .270, .006), "4B7C78", local=at(0, .062), flat=True, ink=False)
    for z in (-1, 1):
        s.on(node).add(k.bar(.070, .112, .010), "38C8BAg", local=at(0, .046, .134 * z))
    for side in (-1, 1):
        for z in (-.085, .085):
            s.on(node).add(k.bar(.010, .070, .040), "38C8BAg", local=at(.068 * side, .075, z))
    sea.put(s, node, k.block(.312, .036, .432, .005), stone(-.3, .17, .5), local=at(0, .171), flat=True)
    roof = vm.slab([(-.186, 0), (.186, 0), (.186, .016), (0, .118), (-.186, .016)], .470, .005, 1)
    sea.put(s, node, roof, lambda co: sea.blend(sea.rgb("B9724A"), sea.rgb(PATINA), smoothstep(-.1, .5, speckle(co) + (.05 - co[1]) * 8)), local=at(0, .190), flat=True)
    for z in (-1, 1):
        sea.put(s, node, vm.slab([(-.140, .016), (.140, .016), (0, .092)], .008, .002, 1), STONE, local=at(0, .190, .238 * z), flat=True, ink=False)
        sea.put(s, node, vm.cylinder(.022, .022, .010, 10), "E0B45C", metal=True, local=at(0, .228, .243 * z) @ rot(x=90), ink=False)
        sea.put(s, node, vm.lathe([(.020, 0), (.012, .020), (.024, .040), (.004, .068)], 8), "E0B45C", metal=True, local=at(0, .300, .215 * z))
    # Weed over the eaves on the outside, a starfish on the front step.
    for z, ln in ((-.10, .17), (.02, .11), (.13, .20)):
        frond(s, node, [(x0 + q * .182, .206, z), (x0 + q * .196, .206 - ln * .5, z + .012), (x0 + q * .188, .206 - ln, z - .008)], .020)
    bm, paint = sea.starfish(.050, ("FFC46A", "F2682E"), h=.32)
    sea.put(s, node, bm, paint, local=at(.10 * q, -.050, .234) @ rot(z=20))
    crust(s, node, (x0 - .12 * q, -.012, .195), (0, 1, .2), .022)
    crust(s, node, (x0 + .176 * q, -.090, -.12), (q, .2, 0), .026)
    crust(s, node, (x0 + .176 * q, -.088, -.17), (q, .2, 0), .018)


# ------------------------------------------------------------------ weed

def frond(s, node, pts, w):
    line = sea.smooth([Vector(p) for p in pts], 3)
    n = len(line) - 1
    out = Vector((line[0].x, 0, 0)).normalized() if abs(line[0].x) > .01 else Vector((0, 0, 1))
    bm = vm.ribbon(line, [out + Vector((0, .3 * math.sin(i * 1.7), .3 * math.cos(i * 1.7))) for i in range(n + 1)], w, .006,
                   [w * (.35 + .75 * math.sin(math.pi * (.12 + .80 * i / n))) for i in range(n + 1)])
    hi, lo = max(p.y for p in line), min(p.y for p in line)
    sea.put(s, node, bm, lambda co: sea.ramp(KELP, (hi - co.y) / max(hi - lo, .01)))


def kelp(s, node, q):
    """A long strand over his collar and down his chest: a stem, leaves and floats."""
    pts = [(.02 * q, .015, -.20), (.02 * q, .052, -.10), (.015 * q, .035, .01), (0, -.055, .058), (-.030 * q, -.18, .050), (.012 * q, -.32, .062), (-.020 * q, -.46, .050), (.006 * q, -.60, .052)]
    line = sea.smooth([Vector(p) for p in pts], 3)
    n = len(line) - 1
    sea.put(s, node, vm.tube(line, .013, 5, [lerp(.015, .005, i / n) for i in range(n + 1)]), KELP[0])
    for j, i in enumerate(range(6, n + 1, 3)):
        p, side = line[i], (1 if j % 2 else -1)
        t = i / n
        ln = lerp(.17, .10, t)
        leaf = [p, p + Vector((side * ln * .45, -ln * .10, .022)), p + Vector((side * ln * .85, -ln * .45, .016)), p + Vector((side * ln, -ln * .95, .004))]
        nrm = [Vector((0, .25, 1))] * 4
        bm = vm.ribbon(leaf, nrm, .05, .006, [.012, .052, .046, .010])
        sea.put(s, node, bm, lambda co, p=p, ln=ln: sea.ramp(KELP, .25 + (co - p).length / ln * .6))
        if j % 2 == 0:
            sea.put(s, node, vm.ellipsoid(.013, .016, .013, 7, 5), "D8E27A", local=tr(*(p + Vector((-side * .012, -.006, .016)))), ink=False)


# ------------------------------------------------------------------ what he carries

def jar(h, broken=False):
    """An amphora on the origin, h tall, with two handles."""
    prof = [(.05, 0), (.10, .03), (.24, .22), (.31, .44), (.29, .60), (.16, .76), (.10, .84), (.10, .93), (.15, .97), (.15, 1.0), (.09, 1.0), (.08, .90)]
    if broken:
        prof = prof[:5] + [(.25, .58), (.23, .40)]
    bm = vm.lathe([(r * h, y * h) for r, y in prof], 10, True, True)
    if not broken:
        for q in (-1, 1):
            bm = vm.merge(bm, vm.tube([Vector((q * .10 * h, .90 * h, 0)), Vector((q * .25 * h, .90 * h, 0)), Vector((q * .29 * h, .76 * h, 0)), Vector((q * .24 * h, .62 * h, 0))], .028 * h, 5))
    return bm


def clay(h):
    def fn(co):
        t = co[1] / h
        c = sea.rgb("C9683C")
        if .36 < t < .50 or .60 < t < .64:
            c = sea.rgb("2E3A4A") if .39 < t < .47 or t > .6 else sea.rgb("F0D9B0")
        return sea.blend(c, sea.rgb(PATINA), max(speckle(co), 0) * .35)
    return fn


def hopper(s):
    """The bin on his back: jars, a fallen column and coral on a bed of sand."""
    bed = vm.ellipsoid(.235, .050, .110, 16, 6)
    sea.put(s, "torso", bed, lambda co: sea.blend(sea.rgb("D8C79A"), sea.rgb("A89468"), .5 + .5 * speckle(co)), local=tr(0, .655, -.38))
    sea.put(s, "torso", jar(.36), clay(.36), local=tr(.135, .665, -.40) @ rot(z=-14, x=-10, y=30))
    sea.put(s, "torso", jar(.27), clay(.27), local=tr(-.020, .660, -.455) @ rot(z=10, x=-16, y=-20))
    sea.put(s, "torso", fluted(.30, .062, 9, .9, rough=.03, seed=4), stone(-.05, .30, .9), local=tr(-.150, .645, -.39) @ rot(z=16, x=6))
    bm, paint = sea.coral((.015, .665, -.330), (.10, 1, -.10), .42, CORAL[1], seed=8, levels=3, r=.028)
    sea.put(s, "torso", bm, paint)
    # A carved wave in place of the poster.
    sea.put(s, "torso", k.block(.250, .215, .030, .006), stone(.33, .60, .5), local=tr(0, .46, -.500), flat=True)
    wave = []
    for i in range(16):
        a = -.6 + i * .42
        r = .078 * (1 - i / 17)
        wave.append(Vector((math.sin(a) * r + .010, .465 + math.cos(a) * r, -.520)))
    sea.put(s, "torso", vm.tube([Vector((.105, .395, -.520)), Vector((.02, .385, -.520)), Vector((-.055, .410, -.520))] + wave, .0115, 5), "2F8F88")
    for x, y, r in ((-.245, .655, .026), (-.215, .645, .018), (.250, .660, .022)):
        crust(s, "torso", (x, y, -.535), (0, .4, -1), r)


def drift(s):
    """Everything that rides the ring."""
    for i in range(5):
        node = "_columns[%d]" % i
        h, whole = (.46, .38, .52, .42, .36)[i], i in (0, 2)
        c = stone(-.30, .30, .9)
        for y, w in ((-.105, .235), (-.075, .200)):
            sea.put(s, node, k.block(w, .034, w, .006), c, local=tr(0, y, 0), flat=True)
        sea.put(s, node, vm.lathe([(.080, -.060), (.093, -.050), (.093, -.036), (.078, -.026)], 14), c)
        sea.put(s, node, fluted(h, .077, 10, .84, 0 if whole else .045, seed=i + 2, rows=1), c, local=tr(0, -.028, 0))
        if whole:
            sea.put(s, node, capital(.066, 1.55), c, local=tr(0, h - .030, 0), flat=True)
            frond(s, node, [(.085, h + .02, .05), (.112, h - .10, .058), (.098, h - .24, .046)], .036)
        for deg, y, r in ((40 + 70 * i, .06, .026), (200 + 50 * i, h * .55, .022)):
            a = math.radians(deg)
            crust(s, node, (math.sin(a) * .072, y, math.cos(a) * .072), (math.sin(a), .1, math.cos(a)), r)
    bm, paint = sea.starfish(.056, ("FFC46A", "F2682E"), h=.32)
    sea.put(s, "_columns[4]", bm, paint, local=tr(0, .16, .068) @ rot(z=10))
    for i, r in {0: (.115, .065, .085), 2: (.095, .085, .085), 3: (.10, .095, .080), 7: (.090, .075, .090), 10: (.080, .090, .085)}.items():
        sea.put(s, "_rocks[%d]" % i, k.block(r[0] * 1.9, r[1] * 1.8, r[2] * 1.9, .012, (.93, .95)), stone(-.10, .09, .8), local=rot(y=20 * i, z=8), flat=True)
        crust(s, "_rocks[%d]" % i, (r[0] * .4, r[1] * .85, r[2] * .3), (.2, 1, .1), .024)
    sea.put(s, "_rocks[1]", jar(.17, True), clay(.17), local=tr(0, -.06, 0) @ rot(z=30))
    sea.put(s, "_rocks[4]", capital(.062, 1.5), stone(-.05, .09, .8), local=tr(0, -.03, 0) @ rot(x=25), flat=True)
    sea.put(s, "_rocks[5]", jar(.24), clay(.24), local=tr(0, -.10, 0) @ rot(z=70))
    sea.put(s, "_rocks[6]", fluted(.13, .062, 8, 1, .02, 7, 1), stone(-.05, .12, .8), local=tr(0, 0, .06) @ rot(x=-80))
    sea.put(s, "_rocks[8]", capital(.055, 1.5), stone(-.05, .09, .8), local=tr(0, -.02, 0) @ rot(z=150), flat=True)
    bm, paint = sea.scallop(.11, 7, 70, .30, ("F0907A", "FFEBD8"), 4)
    sea.put(s, "_rocks[9]", bm, paint, local=tr(0, -.05, 0))
    sea.put(s, "_rocks[11]", fluted(.12, .055, 8, 1, .02, 9, 1), stone(-.05, .12, .8), local=tr(-.06, 0, 0) @ rot(z=-80))


def build(b):
    s = Skin(b, __file__)
    s.body(drop=list(range(54, 95)) + [38, 39, 100, 101, 102, 103, 139, 140, 230] + list(range(232, 256)))
    # The pull at his heart is a slow glowing pearl of water.
    s.on("torso").add(vm.ellipsoid(.105, .105, .060, 16, 10), "1C7F80g", local=tr(0, .48, .335))
    s.on("torso").add(vm.ellipsoid(.165, .165, .085, 16, 8), "3AD0C8a", local=tr(0, .48, .335))
    round_temple(s)
    shoulder(s, "_plates[0]", -1)
    shoulder(s, "_plates[1]", 1)
    kelp(s, "_kelp_l", 1)
    kelp(s, "_kelp_r", -1)
    hopper(s)
    drift(s)
    # What grew on the rest of him.
    for node, p, n, r in (("torso", (-.30, .73, .15), (-.3, 1, .4), .026), ("torso", (.31, .25, .24), (.5, 0, 1), .024), ("torso", (.27, .21, .26), (.4, -.2, 1), .017), ("torso", (-.36, .28, .18), (-1, 0, .5), .026)):
        crust(s, node, p, n, r)
