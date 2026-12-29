"""Hot Spring Monkey (Deep Space): Geyser.

A snow monkey up to the chest in a cedar tub, and the tub does the walking. The
shell is gone: the staves stand on the crawler's own hull, so its team light
runs all the way round under them. `_monkey` is all of him above the water,
`_face` his head, `_paw_l` and `_paw_r` the arms he hangs over the rim and
`_towel` the towel. `_fruit` (three) and `_tray` float, `_ladle` leans on the
rim and `_tag` is the bath house's sign.
"""

import math
import random

import vm
from mathutils import noise
from skinkit import Skin
from skins import _bones as o
from skins._sea_life import blend, put, rgb, smooth
from vm import Vector, lerp, rot, scl, smoothstep, tr
from voyagers import o6kit as k

CEDAR, HONEY, WET, ROPE, COPPER = "B87038", "E0A05C", "7A4422", "D8BC84", "C47840"
SNOW, FUR, SHADE = "FFFDF6", "EDE3D2", "B9A894"
FACE, ROSE = "F08E78", "D85C50"
RX, RZ, LOW, HIGH, WATER = .63, .70, .100, .500, .425  # the tub, at its rim


def oval(deg, y, out=0.0):
    """On the tub's outside: it leans out toward the rim."""
    f = lerp(.885, 1.0, (y - LOW) / (HIGH - LOW))
    a = math.radians(deg)
    return Vector((math.sin(a) * (RX * f + out), y, math.cos(a) * (RZ * f + out)))


def tub(s):
    t = s.on("_body")
    n = 26
    rnd = random.Random(5)
    wood = [rnd.uniform(0, 1) for _ in range(n)]
    lid = [rnd.uniform(-.010, .010) for _ in range(n)]
    for i in range(n):
        a0, a1 = 360 / n * (i + .035), 360 / n * (i + .965)
        top = HIGH + lid[i]
        cols = []
        for a in (a0, (a0 + a1) / 2, a1):
            cols.append([oval(a, LOW), oval(a, .30, .004), oval(a, top - .012), oval(a, top, -.012), oval(a, top, -.036), oval(a, WATER - .03, -.050)])
        grid, _ = k.shell(cols, .004)
        c0, c1 = blend(rgb(CEDAR), rgb(HONEY), wood[i]), rgb(WET)

        def grain(co, c0=c0, i=i, top=top):
            c = blend(c1, c0, smoothstep(LOW - .02, .30, co[1]))
            c = blend(c, rgb("F4CC92"), .55 * smoothstep(top - .03, top, co[1]))
            return blend(c, c1, .35 * smoothstep(.1, .6, noise.noise(Vector((co[0] * 34, co[1] * 5 + i * 3, co[2] * 34)))))
        t.add(grid, grain)
    for y, r, color in ((.185, .017, COPPER + "m"), (.405, .017, COPPER + "m")):
        t.add(vm.tube([oval(d, y, .010) for d in range(0, 361, 12)], r, 6), color)
    # A twist of rope with paper streamers under the rim.
    for ph in (0, math.pi):
        t.add(vm.tube([oval(d, .300 + .011 * math.sin(math.radians(d * 14) + ph), .018 + .010 * math.cos(math.radians(d * 14) + ph)) for d in range(0, 361, 5)], .012, 4), ROPE)
    for d in (-68, -22, 24, 70, 128, 180, 232):
        p = oval(d, .285, .036)
        zig = k.plate([(-.030, 0), (.010, 0), (.010, -.045), (.034, -.045), (.034, -.105), (-.004, -.105), (-.004, -.060), (-.030, -.060)][::-1], .006, .001)
        t.add(zig, SNOW, tr(*p) @ rot(y=math.degrees(math.atan2(p.x, p.z))), flat=True)
    # The water, brighter toward the middle, with rings round him.
    pool = vm.lathe([(.0, .010), (.30, .012), (.36, .004), (.45, .010), (.55, .003), (.585, .0)], 26, False, False)

    def lit(co):
        d = math.hypot(co[0], co[2])
        return blend(blend(rgb("C8FFF8"), rgb("62D0D8"), smoothstep(.25, .50, d)), rgb("F4FFFF"), .8 * smoothstep(.006, .011, co[1]))
    put(s, "_body", vm.moved(pool, scl(1, 1, RZ / RX)), lit, ink=False, ao=False, local=tr(0, WATER, 0))


def tufts(pen, spots, stops, rows=3):
    """Fur: (point, direction, length, width)."""
    for p, d, ln, w in spots:
        d = Vector(d).normalized()
        bm, paint = o.frond(ln, w, bow=.02, tip=-.02, stops=stops, rows=rows, thick=.012)
        out = Vector(p) - Vector((0, p[1], 0))
        x = (-d).cross(out)
        x = x.normalized() if x.length > .01 else Vector((1, 0, 0))
        z = x.cross(-d)
        m = tr(*p) @ vm.Matrix(((x.x, -d.x, z.x, 0), (x.y, -d.y, z.y, 0), (x.z, -d.z, z.z, 0), (0, 0, 0, 1)))
        pen.add(bm, paint, m)


COAT = (SHADE, FUR, SNOW)


def furry(co):
    n = noise.noise(Vector(co) * 16)
    return blend(blend(rgb(SHADE), rgb(FUR), smoothstep(-.5, .1, n)), rgb(SNOW), smoothstep(.0, .5, n))


def monkey(s):
    m = s.on("_monkey", like="_body")
    m.add(vm.deform(vm.ellipsoid(.290, .330, .255, 18, 11), lambda v: v * (1 + .05 * noise.noise(v * 9))), furry, tr(0, .520, -.075))
    rnd = random.Random(3)
    rows = []
    for y, r, n, ln in ((.745, .225, 11, .16), (.640, .285, 13, .17), (.540, .300, 11, .13)):
        for i in range(n):
            a = 2 * math.pi * (i + rnd.uniform(-.2, .2)) / n
            rows.append(((math.sin(a) * r, y, -.075 + math.cos(a) * r * .88), (math.sin(a) * .35, -1, math.cos(a) * .35), ln * rnd.uniform(.9, 1.2), .105))
    tufts(m, rows, COAT)
    # His legs, folded under the water until the tub tips over.
    for q in (-1, 1):
        m.add(o.along([(.120 * q, .290, .020), (.200 * q, .400, .200), (.130 * q, .235, .230)], [.095, .080, .055], 8), furry)
        m.add(vm.ellipsoid(.050, .034, .085, 9, 6), FACE, tr(.130 * q, .205, .275) @ rot(y=12 * q))
    for q, name in ((1, "_paw_l"), (-1, "_paw_r")):
        a = s.on(name, like="_body")
        pts = [(.215 * q, .690, -.060), (.390 * q, .640, .020), (.520 * q, .570, .175), (.485 * q, .530, .350)]
        a.add(o.along(pts, [.095, .100, .088, .066], 10, 1.0, (0, 1, 0)), furry)
        line = smooth([Vector(p) for p in pts], 3)
        spots = []
        for i, w in ((1, 1.), (3, 1.05), (5, 1.05), (7, .9)):
            d = (line[i + 1] - line[i - 1]).normalized()
            for u in (-70, 0, 70):
                n = rot(y=u * q) @ Vector((.75 * q, .55, -.15))
                spots.append((line[i] + n.normalized() * .070 * w, d * .85 + n.normalized() * .35 + Vector((0, -.25, 0)), .115, .085))
        tufts(a, spots, COAT, 2)
        # A long hand hooked over the edge of the tub.
        h = Vector((.480 * q, .528, .372))
        a.add(vm.ellipsoid(.052, .034, .058, 10, 6), FACE, tr(*h) @ rot(y=-38 * q, x=14))
        for i, u in enumerate((-.045, -.015, .015, .045)):
            side = Vector((.80, 0, -.60 * q)) if q > 0 else Vector((.80, 0, .60))
            b0 = h + side * u + Vector((.022 * q, .002, .030))
            a.add(vm.tube([b0, b0 + Vector((.034 * q, .006, .040)), b0 + Vector((.052 * q, -.030, .058)), b0 + Vector((.048 * q, -.070, .054))], .015, 6, [.016, .016, .014, .010]), FACE if i % 2 else "E88470")


def face(s):
    f = s.on("_face")
    f.add(vm.deform(vm.ellipsoid(.238, .225, .215, 18, 11), lambda v: v * (1 + .04 * noise.noise(v * 11))), furry, tr(0, .010, -.020))

    def mask(p):
        q = k.mirror(p)
        d = k.ell(q, (.058, .040, .120), (.092, .092, .086))
        d = k.su(d, k.ell(p, (0, -.050, .150), (.112, .088, .082)), .05)
        d = k.su(d, k.cap(q, (0, .085, .184), (.105, .078, .168), .020, .014), .030)  # brow
        d = k.su(d, k.ell(p, (0, -.062, .212), (.082, .056, .060)), .030)  # muzzle
        d = k.su(d, k.cap(p, (0, .055, .196), (0, -.012, .240), .020, .026), .026)  # nose
        d = k.ss(d, k.ell(q, (.068, .038, .212), (.036, .020, .018)), .016)
        return k.ss(d, k.ell(q, (.013, -.022, .272), (.0065, .009, .012)), .006)
    skin = k.sculpt(mask, (0, 0, .085), k.dense_front(24, 8), [-78, -58, -44, -34, -26, -19, -13, -7, -1, 5, 11, 17, 23, 30, 40, 54, 74], .42)

    def flush(co):
        c = blend(rgb(FACE), rgb("FFB49C"), smoothstep(-.02, .06, co[1]) * smoothstep(.12, .2, co[2]))
        c = blend(c, rgb("FFC8B0"), smoothstep(.235, .270, co[2] + .5 * min(0, co[1] + .03)))
        cheek = math.hypot(abs(co[0]) - .100, co[1] + .012)
        return blend(blend(c, rgb(ROSE), .80 * smoothstep(.055, .012, cheek)), rgb("7A2A28"), smoothstep(.0135, .006, math.hypot(abs(co[0]) - .013, co[1] + .022)) * smoothstep(.24, .25, co[2]))
    f.add(skin, flush)
    at = lambda x, y, lift=.003: Vector(k.on_field(mask, (0, 0, .085), math.degrees(math.atan2(x, .14)), math.degrees(math.atan2(y, .14)), lift, .42)[0])
    for q in (-1, 1):
        # Shut in bliss: a heavy lash line curving up, and two little creases.
        lash = [at(x * q, y, .004) for x, y in ((.026, .016), (.042, .031), (.062, .036), (.080, .028), (.094, .012))]
        f.add(vm.tube(lash, .0085, 5, [.004, .008, .0095, .008, .004]), "2A1C22n")
        f.add(vm.tube([at(x * q, y, .002) for x, y in ((.034, .058), (.058, .066), (.084, .058))], .0045, 4, [.002, .005, .002]), ROSE + "n")
        ear = tr(.232 * q, .010, -.005) @ rot(y=58 * q)
        f.add(vm.ellipsoid(.052, .062, .018, 12, 7), FACE, ear)
        f.add(vm.ellipsoid(.032, .042, .010, 10, 5), ROSE + "n", ear @ tr(0, 0, .013))
    smile = [at(x, y, .002) for x, y in ((-.062, -.066), (-.044, -.086), (-.020, -.094), (0, -.092), (.020, -.094), (.044, -.086), (.062, -.066))]
    f.add(vm.tube(smile, .0065, 5, [.003, .006, .007, .007, .007, .006, .003]), "6E2228n")
    # The ruff: long tufts swept back from the face, two rows.
    spots = []
    rnd = random.Random(9)
    for n, rx, ry, z, ln, w in ((15, .158, .158, .098, .17, .098), (13, .200, .190, .010, .16, .110)):
        for i in range(n):
            a = 2 * math.pi * (i + .5 * (z < .05)) / n
            c, u = math.sin(a), math.cos(a)
            spots.append(((c * rx, .010 + u * ry, z), (c, u * .8 - .15, -.75), ln * rnd.uniform(.85, 1.2) * (1.15 if u < 0 else .85), w))
    for p, d, ln, w in spots:
        d = Vector(d).normalized()
        bm, paint = o.frond(ln, w, bow=.03, tip=.03, stops=COAT, rows=3, thick=.012)
        z = Vector((p[0], p[1], .10)).normalized()
        x = (-d).cross(z).normalized()
        z = x.cross(-d)
        f.add(bm, paint, tr(*p) @ vm.Matrix(((x.x, -d.x, z.x, 0), (x.y, -d.y, z.y, 0), (x.z, -d.z, z.z, 0), (0, 0, 0, 1))))
    # Down the back of his head.
    back = []
    for y, r, n, ln in ((.150, .115, 5, .15), (.075, .190, 7, .16), (-.030, .205, 7, .17)):
        for i in range(n):
            a = math.radians(lerp(105, 255, (i + .5) / n))
            c, u = math.sin(a), math.cos(a)
            back.append(((c * r, y, -.020 + u * r), (c * .35, -1, u * .35), ln * rnd.uniform(.9, 1.15), .115))
    tufts(f, back, COAT)
    # A little snow that has not noticed how warm he is.
    f.add(vm.ellipsoid(.085, .022, .070, 12, 6), "FFFFFF", tr(-.090, .205, -.060) @ rot(z=24, x=-10))


def towel(s):
    t = s.on("_towel")
    for i, (y, w, d, a) in enumerate(((.032, .300, .225, 6), (.078, .290, .215, 3), (.120, .280, .205, 7))):
        fold = vm.moved(vm.rbox(w, .044, d, .48, 3), rot(y=a, z=-2 + i))
        t.add(fold, lambda co: rgb("4E86D8") if .055 < abs(co[0]) < .080 else rgb("4E86D8") if .092 < abs(co[0]) < .100 else rgb("FFFFFF"), tr(0, y, 0))
    # One end has slid down over his left ear.
    cols = [[Vector((.120 + .020 * math.sin(v * 3), .120 - .0 * v, z)) if v == 0 else Vector((.150 + .055 * math.sin(v * math.pi * .5), .135 - .185 * v ** 1.5, z * (1 + .10 * v) + .010 * math.sin(v * 5))) for v in (0, .25, .5, .75, 1)] for z in (-.075, -.038, 0, .038, .075)]
    a, b = k.shell(cols, .012)
    for bm in (a, b):
        t.add(bm, lambda co: rgb("4E86D8") if -.045 < co[1] < -.015 else rgb("FFFFFF"))


def floats(s):
    for i, r in enumerate((.078, .070, .074)):
        p = s.on("_fruit[%d]" % i)
        p.add(vm.deform(vm.ellipsoid(r, r * .90, r, 14, 9), lambda v: v * (1 + .05 * noise.noise(v * 38))), lambda co, r=r: blend(rgb("F08A1C"), rgb("FFC83C"), smoothstep(-r * .6, r * .8, co[1])), rot(z=14 * (i - 1), x=9 * i))
        p.add(vm.ellipsoid(.014, .008, .014, 6, 4), "5A7A2A", tr(0, r * .90, 0) @ rot(z=14 * (i - 1)))
        bm, paint = o.frond(.052, .030, stops=("4A6A24", "7C9A34", "B4C458"), rows=3, thick=.004)
        p.add(bm, paint, tr(0, r * .90, 0) @ rot(y=70 * i + 30) @ rot(x=-82))
    # The tray: a teapot and one cup, still upright.
    t = s.on("_tray")
    t.add(vm.moved(k.block(.200, .018, .150, .004), tr(0, .004, 0)), HONEY, flat=True)
    for x, z, w, d in ((0, .072, .200, .012), (0, -.072, .200, .012), (.097, 0, .012, .150), (-.097, 0, .012, .150)):
        t.add(vm.moved(k.block(w, .026, d, .003), tr(x, .020, z)), CEDAR, flat=True)
    t.add(vm.lathe([(.026, .012), (.044, .026), (.047, .050), (.032, .074), (.012, .080), (.008, .090), (.0, .094)], 12), "2E5A78", tr(-.040, 0, 0))
    t.add(vm.tube([(.0, .045, 0), (.022, .055, .004), (.034, .078, .006)], .008, 5, [.011, .008, .006]), "2E5A78", tr(.000, 0, .008))
    t.add(vm.lathe([(.013, .012), (.022, .024), (.025, .048), (.020, .046), (.0, .036)], 10), "F6F0E0", tr(.058, 0, .026))


def ladle(s):
    p = s.on("_ladle")
    p.add(vm.lathe([(.058, 0), (.064, .010), (.068, .080), (.058, .080), (.054, .014), (0, .012)], 14), HONEY, tr(0, -.02, 0))
    p.add(vm.torus(.068, .006, 14, 4), COPPER + "m", tr(0, .012, 0))
    p.add(vm.tube([(-.05, .035, 0), (.10, .120, -.03), (.30, .235, -.07)], .012, 6), CEDAR)


def sign(s):
    """The bath house's sign on the rim: three curls of steam over a bowl."""
    t = s.on("_tag")
    t.add(vm.tube([(-.004, .020, -.040), (-.020, -.010, 0), (-.004, .020, .040)], .006, 4), ROPE)
    m = tr(-.026, -.085, 0) @ rot(y=-90, z=0)
    t.add(k.block(.130, .150, .020, .006), HONEY, m, flat=True)
    for x in (-.026, 0, .026):
        t.add(vm.tube([(x, -.010, .013), (x + .009, .010, .013), (x - .007, .030, .013), (x + .003, .050, .013)], .0055, 4), "B02E2An", m)
    t.add(vm.tube([(-.046, -.006, .013), (-.036, -.036, .013), (0, -.048, .013), (.036, -.036, .013), (.046, -.006, .013)], .0065, 4), "B02E2An", m)


def build(b):
    s = Skin(b, __file__)

    def timber(p):
        node = p["node"]
        if "legs" in p["by"]:
            if "ice" in p["by"]:
                return False
            if not p["role"].startswith(("var:", "team", "glow")):
                shin = "_shins" in node
                p["role"] = "rgb:FFFFFF+ink"
                p["color"] = (lambda co: blend(rgb(CEDAR), rgb(WET), smoothstep(-.05, -.42, co[1]))) if shin else o.cloudy(WET, CEDAR, 14)
        elif "belly" in p["by"] and not p["role"].startswith(("var:", "team", "glow")):
            p["role"] = "rgb:FFFFFF+ink"
            p["color"] = o.cloudy("4A2A18", "7A4A28", 12)
    s.body(drop=["shell", "vents", "head", "feelers", "tail", "drill"], change=timber)
    tub(s)
    monkey(s)
    face(s)
    towel(s)
    floats(s)
    ladle(s)
    sign(s)
    # Snow on every knee, and a turn of rope where the leg is pegged.
    for i in range(6):
        q = -1 if i % 2 == 0 else 1
        s.on("_legs[%d]" % i).add(vm.deform(vm.ellipsoid(.092, .048, .082, 10, 6), lambda v: v * (1 + .12 * noise.noise(v * 20 + Vector((i, 0, 0))))), "FFFFFF", tr(.330 * q, .262, 0) @ rot(z=-10 * q))
        for y in (-.150, -.178):
            s.on("_shins[%d]" % i).add(vm.torus(.058, .013, 10, 5), ROPE, tr(.062 * q, y, 0) @ rot(z=14 * q))
