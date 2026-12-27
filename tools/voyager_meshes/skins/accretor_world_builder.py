"""World Builder (Flagship): Accretor.

His chest is a globe with the gravity core burning in its biggest crater. Day
one it is bare gray rock in a ring of rubble, at level 6 it has seas, beaches
and bands of cloud, and at level 12 it is a green garden world with woods,
rivers and snow on the peaks, inside a bright gold ring.
"""

import math
import random

import vm
from skinkit import Skin
from skins import _worlds as w
from vm import Vector, lerp, rot, scl, smoothstep, tr
from voyagers import o6kit as k

GLOBE, G_AT = (.435, .405, .375), (0, .430, .005)
CORE = Vector((0, .135, 1)).normalized()  # the big crater the core sits in
ROCK = ("33363F", "6B707C", "A4AAB6", "E6E9EF")
SEA = ("123E8A", "1F6FC8", "35B8DA", "8CF0E4")
SAND, GRASS, LEAF, SNOW = "F2DFA4", "6CB83E", "2F7A3A", "FFFFFF"
CRATERS = [((.75, .35, .6), .24), ((-.7, .55, .45), .20), ((-.75, -.25, .6), .26), ((.55, -.5, .7), .17), ((.9, -.1, -.2), .22), ((-.9, .15, -.3), .24), ((.3, .3, -.9), .30), ((-.45, -.3, -.8), .22), ((.5, -.45, -.7), .18), ((-.2, .75, -.6), .20), ((.25, .95, .1), .18), ((.35, .8, .5), .12), ((-.3, -.8, .4), .20)]


def dents(seed=None, n=6):
    if seed is None:
        return [(Vector(d).normalized(), r) for d, r in CRATERS]
    rng = random.Random(seed)
    return [(Vector((rng.gauss(0, 1), rng.gauss(0, 1), rng.gauss(0, 1))).normalized(), rng.uniform(.26, .48)) for _ in range(n)]


def crater(d, spots, deep=.085):
    """Height and shade of a cratered ground in direction d."""
    h, c = 0.0, 0.0
    for at, r in spots:
        q = (d - at).length / r
        if q < 1.35:
            h += deep * (r / .24) * (smoothstep(1.35, 1.0, q) * .55 if q > 1 else lerp(-.75, .55, smoothstep(.55, 1.0, q)))
            c += (smoothstep(1.3, 1.02, q) if q > 1 else lerp(-.8, 1.0, smoothstep(.62, 1.0, q)))
    return h, c


def bowl(d):
    """The core's own crater: flat inside, a rim round it."""
    q = (d - CORE).length
    return smoothstep(.60, .50, q), smoothstep(.10, .02, abs(q - .60))


# ---------------------------------------------------------------- three kinds of ground

def ground(form, seed, scale=1.0, land=0.0, spots=None, core=False, cap=False):
    """(height, paint) of a world's surface for w.ball: rock, sea or garden."""
    soft, fine = w.Noise(seed, 1.15 * scale, 3), w.Noise(seed + 7, 3.4 * scale, 2)
    spots = spots or []

    def level(d):
        return soft(d) + .35 * fine(d) + land

    def height(d):
        inn, rim = bowl(d) if core else (0, 0)
        if form == 1:
            h = crater(d, spots)[0] + .030 * soft(d) + .012 * fine(d)
        else:
            v = level(d)
            h = .050 * smoothstep(-.02, .10, v) + (.055 if form == 3 else .02) * smoothstep(.42, .85, v)
        return lerp(h, -.055, inn) + .060 * rim * (1 - inn)

    def paint(d, _):
        inn, rim = bowl(d) if core else (0, 0)
        if form == 1:
            t = .46 + .22 * soft(d) + .12 * fine(d) + .44 * crater(d, spots)[1]
            c = w.ramp(ROCK, t)
            return w.blend(w.blend(c, w.rgb("DDE1E8"), rim * .7), w.rgb("2A2C36"), inn)
        v = level(d)
        if v < 0:
            c = w.ramp(SEA, 1 + v * (1.9 if form == 2 else 2.6))
        elif form == 2:
            c = w.blend(w.rgb(SAND), w.rgb("8A9A5A"), smoothstep(.14, .34, v))
            c = w.blend(c, w.rgb("B09A78"), smoothstep(.5, .7, v))
        else:
            c = w.blend(w.rgb(SAND), w.rgb(GRASS), smoothstep(.02, .07, v))
            c = w.blend(c, w.rgb(LEAF), smoothstep(.22, .50, v + .25 * fine(d)))
            c = w.blend(c, w.rgb("8E8A84"), smoothstep(.74, .84, v))
            c = w.blend(c, w.rgb(SNOW), smoothstep(.92, 1.0, v))
        if form == 3 and not cap:
            c = w.blend(c, w.rgb(SNOW), smoothstep(.95, .99, d.y) * .9)
        edge = SAND if form == 2 else "7CC24A"
        return w.blend(w.blend(c, w.rgb(edge), rim), w.rgb("16202E"), inn)
    height.level = level
    return height, paint


def world(p, form, r, at, seed, cols=30, rows=18, turn=(0, 0, 0), **kw):
    h, c = ground(form, seed, **kw)
    m = tr(*at) @ rot(*turn)
    p.add(w.ball(r, cols, rows, h), w.over(r, c), m)
    return h, m


def on_world(h, m, r, d, sink=.0):
    """A place on a world's surface with Y pointing out of it."""
    d = Vector(d).normalized()
    at = Vector((d.x * r[0], d.y * r[1], d.z * r[2])) * (1 + h(d) - sink)
    n = Vector((d.x / r[0], d.y / r[1], d.z / r[2])).normalized()
    side = n.cross(Vector((0, 0, 1)) if abs(n.z) < .9 else Vector((0, 1, 0))).normalized()
    q = side.cross(n)
    return m @ vm.Matrix(((side.x, n.x, -q.x, at.x), (side.y, n.y, -q.y, at.y), (side.z, n.z, -q.z, at.z), (0, 0, 0, 1)))


def clouds(p, r, m, seed, share=.30, bands=True, lift=1.075, cols=40, rows=22, core=False):
    """White cloud lying over a world in ragged bands: thin, with soft rims."""
    n, f = w.Noise(seed, 1.6, 3), w.Noise(seed + 3, 4.5, 1)
    bm = vm.ellipsoid(1, 1, 1, cols, rows)

    def amount(d):
        v = n(Vector((d.x, d.y * (3.2 if bands else 1.5), d.z))) + .22 * f(d)
        if bands:
            v += .55 * math.cos(d.y * 8.5 + .8 * n(d)) - .30
        if core:
            v -= 3 * smoothstep(.86, .70, (d - CORE).length)
        return v
    gone = [fa for fa in bm.faces if amount(fa.calc_center_median().normalized()) < .62 - share]
    vm.bmesh.ops.delete(bm, geom=gone, context="FACES")
    rim = {v for v in bm.verts if v.is_boundary}
    for v in bm.verts:
        d = v.co.normalized()
        s = lift - .030 if v in rim else lift + .020 * min(max(amount(d) - .3, 0), 1)
        v.co = Vector((d.x * r[0], d.y * r[1], d.z * r[2])) * s
    if bm.faces:
        p.add(bm, w.rise("C9DCF2", "FFFFFF", -.9 * r[1], .5 * r[1]), m)


def cloud_bands(p, r, m, seed, rows, n=60, lift=1.085, core=False):
    """Long white bands of cloud round a world: rows of (height, half width),
    swelling, thinning and breaking off as they go round."""
    noise = w.Noise(seed, 1.5, 2)
    bm = vm.bmesh.new()
    for j, (y0, half) in enumerate(rows):
        strips = []
        for i in range(n + 1):
            a = math.tau * i / n
            here = Vector((math.sin(a), y0 + j, math.cos(a)))
            mid = y0 + .10 * noise(here * .8)
            wide = half * (.62 + .85 * noise(here * 1.7))
            d0 = Vector((math.sin(a) * math.sqrt(1 - mid * mid), mid, math.cos(a) * math.sqrt(1 - mid * mid)))
            if core:
                wide = min(wide, ((d0 - CORE).length - .72) * .8)
            if wide < .025:
                strips.append(None)
                continue
            col = []
            for t, up in ((-1, -.035), (-.62, 0), (0, .012), (.62, 0), (1, -.035)):
                y = min(max(mid + t * wide, -.97), .97)
                e = math.sqrt(1 - y * y)
                col.append(bm.verts.new(Vector((math.sin(a) * e * r[0], y * r[1], math.cos(a) * e * r[2])) * (lift + up)))
            strips.append(col)
        for a, c in zip(strips, strips[1:]):
            if a and c:
                for q in range(4):
                    bm.faces.new((a[q], c[q], c[q + 1], a[q + 1]))
    vm.bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    middle = [f for f in bm.faces if f.normal.dot(f.calc_center_median()) < 0]
    if middle:
        vm.bmesh.ops.reverse_faces(bm, faces=middle)
    p.add(bm, w.rise("D4E4F6", "FFFFFF", -.9 * r[1], .3 * r[1]), m)


# ---------------------------------------------------------------- the man

def core(s, form):
    p = s.on("torso")
    m = tr(0, .478, .335)
    rim = ("B9BECB", SAND, "E8B84Am")[form - 1]
    p.add(vm.moved(vm.torus(.205, .026, 24, 6), rot(x=90)), rim, m)
    if form == 1:
        for i in range(9):
            a = i * .7
            p.add(k.shard([(.045 * math.cos(j * 2.1 + i), .035 * math.sin(j * 1.7 + i), .03 * math.cos(j * 2.9)) for j in range(8)], .003), ROCK[2 - i % 2], m @ tr(.225 * math.sin(a), .225 * math.cos(a), -.005), flat=True)
    elif form == 2:
        # An atoll: palms on the ring of sand.
        for a in (35, 100, 160, 215, 300):
            q = m @ rot(z=a) @ tr(0, .215, .008)
            palm(p, q, .105)
    else:
        for i in range(12):
            q = m @ rot(z=30 * i) @ tr(0, .232, .012)
            w.bare(p, vm.ellipsoid(.024, .018, .020, 6, 4), ("FF9AC0", "FFFFFF", "FFD84A")[i % 3], q)
            w.bare(p, vm.ellipsoid(.022, .020, .016, 6, 4), GRASS, m @ rot(z=30 * i + 15) @ tr(0, .230, .006))


def palm(p, q, h):
    w.vine(p, [Vector((0, 0, 0)), Vector((h * .10, h * .45, 0)), Vector((h * .28, h * .85, 0))], h * .06, h * .035, "9A6B3E", q, segs=4, per=1)
    ls = []
    for i in range(6):
        ls.append(vm.moved(k.shard([(0, 0, 0), (h * .28, h * .06, h * .09), (h * .28, h * .06, -h * .09), (h * .52, -h * .10, 0), (h * .28, h * .10, 0)], 0), tr(h * .28, h * .85, 0) @ rot(y=60 * i)))
    w.bare(p, vm.merge(*ls), "4FA83C", q, flat=True)


def stone(p, form, seed, r, at, turn=(0, 0, 0), line=None, cols=14, rows=8):
    """A limb: rock, wet rock with a tide line, or rock grown green."""
    n, f = w.Noise(seed, 1.3, 2), w.Noise(seed + 9, 3.6, 1)
    spots = dents(seed, 4) if form == 1 else []

    def paint(d, _):
        if form == 1:
            return w.ramp(ROCK, .40 + .30 * n(d) + .15 * f(d) + .40 * crater(d, spots)[1])
        up = d.y + .22 * n(d)
        if form == 2:
            wet = w.ramp(SEA, .40 + .45 * d.y + .20 * f(d))
            c = w.blend(w.rgb("D9C08C"), wet, smoothstep(-.30, -.12, up))
            return w.blend(c, w.rgb("FFFFFF"), smoothstep(.09, .02, abs(up + .21)))
        rock = w.ramp(("6E6A62", "A8A294"), .5 + .4 * f(d))
        return w.blend(rock, w.blend(w.rgb(LEAF), w.rgb("9AD654"), .5 + .45 * d.y + .25 * f(d)), smoothstep(-.42, -.22, up))
    amount = .8 if form == 1 else .35
    p.add(w.ball(r, cols, rows, lambda d: crater(d, spots, .035)[0] + .05 * n(d) + .02 * amount * f(d)), w.over(r, paint), tr(*at) @ rot(*turn))


def limbs(s, form):
    h = s.on("hips")
    stone(h, form, 11, (.255, .115, .195), (0, -.03, 0), cols=18)
    s.band("torso", (0, .125, 0), .315, (1, .80), thick=.020)
    for name, q in (("l", 1), ("r", -1)):
        a = s.on("arm_" + name)
        stone(a, form, 20 + q, (.098, .135, .102), (0, -.12, 0))
        stone(a, form, 23 + q, (.128, .165, .135), (.012 * q, -.43, 0))
        # Scoops: three thick fingers of rock and a thumb.
        stone(a, form, 26 + q, (.128, .092, .128), (.008 * q, -.635, .015))
        for i in range(3):
            stone(a, form, 30 + i, (.042, .075, .048), (.008 * q + (i - 1) * .082, -.725, .085), (-22, 0, 0), cols=8, rows=6)
        stone(a, form, 34, (.040, .062, .044), (-.085 * q, -.700, -.030), (0, 0, -18 * q), cols=8, rows=6)
        s.band("arm_" + name, (.010 * q, -.275, 0), .100, thick=.016)
        g = s.on("leg_" + name)
        stone(g, form, 40 + q, (.118, .165, .125), (0, -.17, 0))
        stone(g, form, 43 + q, (.125, .185, .130), (0, -.53, .005))
        stone(g, form, 46 + q, (.128, .090, .190), (0, -.785, .070))
        for i in range(3):
            stone(g, form, 50 + i, (.042, .042, .050), ((i - 1) * .078, -.820, .220 - .018 * abs(i - 1)), cols=8, rows=5)
        if form == 3:
            for i in range(6):
                t = rot(y=60 * i + 20) @ tr(0, -.405, .118)
                w.bare(g, vm.ellipsoid(.020, .016, .016, 6, 4), ("FF9AC0", "FFFFFF", "FFD84A")[i % 3], t)
            w.pine(a, tr(.115 * q, -.37, 0) @ rot(z=-38 * q), .13)
        if form == 2:
            for i in range(3):
                w.bare(g, k.shard([(.026 * math.cos(1.256 * j + 1.57) * (1 if j < 5 else .4), .026 * math.sin(1.256 * j + 1.57), 0) for j in range(5)] + [(0, 0, .012)], 0), "FF8A5A", rot(y=100 * i + 30) @ tr(0, -.655, .128), flat=True)


def head(s, form):
    """A small world of its own for a helmet, shut but for a slit."""
    h = s.on("head")
    r = (.195, .150, .180)
    top, m = world(h, form, r, (0, .070, .010), 60 + form, cols=22, rows=14, scale=.8, land=(0, -.28, .16)[form - 1], spots=dents(5, 6), cap=True)
    h.add(vm.moved(vm.ellipsoid(.172, .052, .080, 16, 7), tr(0, .040, .115)), "14161E")
    for q in (-1, 1):
        h.add(vm.ellipsoid(.046, .021, .014, 10, 6), "core", tr(.074 * q, .040, .183) @ rot(y=22 * q))
    brow = ("9AA0AE", SAND, GRASS)[form - 1]
    w.vine(h, [Vector((-.185, .055, .085)), Vector((-.10, .092, .180)), Vector((0, .082, .205)), Vector((.10, .092, .180)), Vector((.185, .055, .085))], .026, .026, brow, segs=6, per=3)
    w.vine(h, [Vector((-.170, .010, .090)), Vector((-.09, -.018, .170)), Vector((0, -.022, .188)), Vector((.09, -.018, .170)), Vector((.170, .010, .090))], .022, .022, brow, segs=6, per=3)
    if form == 2:
        cloud_bands(h, r, m, 4, ((.72, .16),), 34, 1.10)
        palm(h, on_world(top, m, r, (.25, 1, -.1)), .15)
        palm(h, on_world(top, m, r, (-.3, 1, -.2)), .11)
    if form == 3:
        for d, t in (((0, 1, -.1), .20), ((.45, .9, 0), .14), ((-.45, .9, -.15), .15), ((.1, .75, -.75), .15), ((-.65, .5, -.5), .12), ((.7, .45, -.5), .13)):
            (w.oak if d[0] >= 0 else w.pine)(h, on_world(top, m, r, d, .02), t)


def shoulders(s, form):
    for i, q in ((1, 1), (0, -1)):
        p = s.on("_plates[%d]" % i)
        r = (.180, .140, .200)
        at = (.085 * q, .010, 0)
        h, m = world(p, form, r, at, 70 + i, cols=20, rows=12, turn=(0, 40 * q, -10 * q), scale=.8, land=(0, -.28, .16)[form - 1], spots=dents(30 + i, 7))
        s.band("_plates[%d]" % i, (.085 * q, -.045, 0), .205, (1, 1.10), (0, 0, -8 * q), .017)
        if form == 1:
            for j in range(5):
                a = j * 1.26 + i
                p.add(k.shard([(.05 * math.cos(b * 2.1 + j), .04 * math.sin(b * 1.7 + j), .05 * math.cos(b * 2.9 + 1)) for b in range(9)], .003), ROCK[1 + j % 2], tr(at[0] + .12 * math.sin(a), .115, .12 * math.cos(a)), flat=True)
        elif form == 2:
            cloud_bands(p, r, m, 8 + i, ((.45, .20), (-.15, .16)), 30, 1.11)
            palm(p, on_world(h, m, r, (.1 * q, 1, .3)), .14)
        else:
            for j, (d, t) in enumerate((((0, 1, 0), .19), ((.5, .85, .3), .14), ((-.5, .85, .2), .15), ((.1, .8, -.6), .15), ((-.1, .75, .65), .11), ((.75, .5, -.2), .11), ((-.75, .5, -.3), .12))):
                (w.oak if (j + i) % 2 else w.pine)(p, on_world(h, m, r, d, .03), t)


def rubble(p, seed, size, tone, m=None):
    rng = random.Random(seed)
    p.add(k.shard([(rng.gauss(0, 1) * size * .55, rng.gauss(0, 1) * size * .45, rng.gauss(0, 1) * size * .55) for _ in range(12)], size * .05), tone, m, flat=True)


def hoop(p, inner, outer, y, stripes, n=56, thick=.007):
    """A flat ring in stripes: (share of the way out, color)."""
    edges = [0.0] + [t for t, _ in stripes]
    for (t1, col), t0 in zip(stripes, edges):
        if col is None:
            continue
        a, c = lerp(inner, outer, t0), lerp(inner, outer, t1)
        p.add(vm.lathe([(a, y - thick / 2), (c, y - thick / 2), (c, y + thick / 2), (a, y + thick / 2), (a, y - thick / 2)], n, False, False), col, flat=False, ao=False)


def spot(i):
    a = math.tau * i / 12
    r = .80 + (i % 3) * .07
    return Vector((math.sin(a) * r, (i % 2) * .05 - .02, math.cos(a) * r))


def disk(s, form):
    d = s.on("_disk")
    if form == 1:
        hoop(d, .76, .81, 0, [(1, "6A6F7C")])
        hoop(d, .90, .93, 0, [(1, "8A909E")])
        rng = random.Random(3)
        bits = []
        for i in range(60):
            a, r = rng.uniform(0, 6.28), rng.uniform(.74, .95)
            z = rng.uniform(.012, .026)
            bits.append(vm.moved(k.shard([(z, 0, 0), (-z, 0, 0), (0, z, 0), (0, -z, 0), (0, 0, z), (0, 0, -z)], 0), tr(math.sin(a) * r, rng.uniform(-.03, .03), math.cos(a) * r) @ rot(y=rng.uniform(0, 90), x=30)))
        w.bare(d, vm.merge(*bits), "A9AFBC", flat=True)
        for i in range(12):
            rubble(s.on("_rocks[%d]" % i, like="_disk"), i, .055 + .022 * (i % 4), ROCK[1 + i % 3], tr(*spot(i)))
        return
    if form == 2:
        # A river of deep teal sea between two beaches, matte, so it can't be
        # taken for a team ring, and what floats in it.
        hoop(d, .75, .95, 0, [(.24, "E8CF92"), (.32, "2E7F7C"), (.68, "0E4A50"), (.76, "2E7F7C"), (1, "E8CF92")], thick=.012)
        for i in range(24):
            a = math.tau * i / 24
            d.add(vm.moved(vm.ellipsoid(.050, .014, .012, 6, 3), tr(math.sin(a) * (.83 + .04 * (i % 2)), .010, math.cos(a) * (.83 + .04 * (i % 2))) @ rot(y=math.degrees(a)) @ scl(.7, .7, .7)), "8FBDB2")
        for i in range(12):
            p = s.on("_rocks[%d]" % i, like="_disk")
            at = tr(*spot(i)) @ rot(y=30 * i)
            if i % 4 == 0:
                p.add(w.ball((.085, .045, .085), 10, 6, lambda q: .1 * math.sin(q.x * 7 + i)), w.rise(SAND, "7CB84A", 0, .04), at)
                palm(p, at @ tr(0, .03, 0), .15)
            elif i % 4 == 2:
                p.add(k.shard([(-.06, 0, -.05), (.06, 0, -.04), (.05, 0, .06), (-.05, 0, .05), (.01, .13, 0), (.03, .08, .02), (0, -.05, 0)], .004), "D8F4FF", at, flat=True)
            else:
                boat(p, at)
        return
    # The bright ring.
    hoop(d, .72, .97, 0, [(.10, "FFF3C0n"), (.18, None), (.46, "F2B33An"), (.52, "FFF3C0n"), (.80, "FFCF5An"), (.86, None), (1, "FFF3C0n")])
    d.add(vm.torus(.972, .008, 56, 4), "FFE28Ag")
    d.add(vm.torus(.718, .006, 48, 4), "FFE28Ag")
    for i in range(12):
        p = s.on("_rocks[%d]" % i, like="_disk")
        at = tr(*spot(i)) @ rot(y=30 * i)
        if i % 3 == 0:
            p.add(w.ball((.105, .055, .085), 12, 7, lambda q: .12 * math.sin(q.x * 6 + i) - (.25 * max(q.y, 0))), w.rise("8E7A5E", GRASS, -.02, .02), at)
            top = at @ tr(0, .036, 0)
            if i % 2:
                w.cottage(p, top @ tr(.02, 0, 0), .075, .055, .065, "FFF6E2", ("C24E36", "3E78B8")[i % 4 // 2])
            else:
                w.oak(p, top, .16, (LEAF, "9AD654"), i, 4)
            w.pine(p, top @ tr(-.055, -.005, .02), .12)
        else:
            rubble(p, i, .035 + .012 * (i % 3), ("FFD98A", "F7C04A")[i % 2], tr(*spot(i)))


def boat(p, at):
    p.add(vm.slab([(-.050, .02), (-.032, -.018), (.032, -.018), (.058, .02)], .036, .004, 1), "C24E36", at, flat=True)
    p.add(k.shard([(-.006, .03, 0), (-.006, .14, 0), (.050, .035, .012), (.0, .03, .008)], 0), "FFFFFF", at, flat=True)
    p.add(k.shard([(-.012, .03, 0), (-.012, .11, 0), (-.045, .035, .010), (-.012, .03, .008)], 0), "FFFFFF", at, flat=True)


def moons(s, form):
    for i, r in enumerate((.085, .062)):
        p = s.on("_moons[%d]" % i)
        n = w.Noise(80 + i, 1.4, 2)
        spots = dents(90 + i, 6)
        tones = (("6E7482", "B4BAC8"), ("C9B58E", "F7EBCB"), ("B99AD8", "F2DDFF"))[form - 1]
        p.add(w.ball((r, r, r), 14, 9, lambda d: crater(d, spots, .05)[0] + (.10 if form == 1 else .02) * n(d)), w.over((r, r, r), lambda d, _: w.ramp(tones, .5 + .3 * n(d) + .3 * crater(d, spots)[1])))


def hanging(s, form):
    """What swings at his back and hips: drips of vine, a chain of shells."""
    tone = (ROCK[1], "35B8DA", LEAF)[form - 1]
    for node, n in (("_boot", 3), ("_chain", 4), ("_tags", 4)):
        p = s.on(node)
        w.vine(p, [Vector((0, .02, 0)), Vector((.006, -.10, 0)), Vector((0, -.20 - .03 * n, 0))], .010, .005, ("3A3E4A", "F2DFA4", "4A6A2E")[form - 1], segs=5)
        for i in range(n):
            at = tr(0, -.05 - .055 * i, 0) @ rot(y=80 * i)
            if form == 1:
                rubble(p, 40 + i, .026 + .006 * i, tone, at)
            elif form == 2:
                p.add(vm.ellipsoid(.026, .022, .014, 7, 4), ("FFE3D0", "FF9E8A", "FFFFFF", "BFF2FF")[i], at)
            else:
                p.add(k.shard([(0, .03, 0), (.030, 0, 0), (0, -.045, 0), (-.030, 0, 0), (0, 0, .012), (0, 0, -.012)], 0), ("6CB83E", "9AD654")[i % 2], at, flat=True)


def build(b, form):
    s = Skin(b, __file__, form)
    s.body(keep=[40, 41, 42])
    p = s.on("torso")
    h, m = world(p, form, GLOBE, G_AT, (5, 21, 33)[form - 1], cols=44, rows=26, scale=1.0, land=(0, -.30, .14)[form - 1], spots=dents(), core=True)
    core(s, form)
    if form == 2:
        cloud_bands(p, GLOBE, m, 12, ((.70, .11), (.30, .13), (-.18, .12), (-.58, .11)), core=True)
    if form == 3:
        clouds(p, GLOBE, m, 17, .30, core=True, lift=1.12)
        rng, placed, tries = random.Random(8), 0, 0
        while placed < 30 and tries < 900:
            tries += 1
            d = Vector((rng.gauss(0, 1), rng.uniform(-.5, .85), rng.gauss(0, 1))).normalized()
            if .14 < h.level(d) < .62 and (d - CORE).length > .78 and abs(d.x) < .88:
                (w.pine if h.level(d) > .34 else w.oak)(p, on_world(h, m, GLOBE, d, .01), rng.uniform(.075, .115))
                placed += 1
        for i, d in enumerate(((.55, .45, .75), (-.6, .3, .75), (.2, .2, -1), (-.3, .35, -.9), (.45, -.3, -.8))):
            q = on_world(h, m, GLOBE, d, .02)
            w.cottage(p, q @ rot(y=180), .065, .050, .055, "FFF6E2", ("C24E36", "3E78B8")[i % 2])
    shoulders(s, form)
    limbs(s, form)
    head(s, form)
    disk(s, form)
    moons(s, form)
    hanging(s, form)
    w.slim(b, 24500)
