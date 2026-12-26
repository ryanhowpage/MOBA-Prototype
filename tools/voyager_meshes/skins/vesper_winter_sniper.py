"""Winter Sniper (Deep Space): Vesper.

The snow has been watching you for an hour. A white fox mask over the sealed
helmet with two frosted lenses (`_ear_l`, `_ear_r`), a ruff, a short cloak of
birch bark camouflage in two joints (`_cape`, `_cape_low`), a white brush of a
tail (`_tail`), and the cannon wrapped in birch with snow along the top and
icicles under it (`_icicles`).
"""

import math
import random

import vm
from skinkit import Skin, curve, rgb
from skins import _ice as ice
from vm import Vector, lerp, rot, smoothstep, tr
from voyagers import o6kit as k

FUR, SHADE, COAL = "FBFDFF", "94AACC", "2A3142"
BARK, TAN, MARK = "F3F3EE", "C98F5C", "3A3A44"
C = (0, .045, .000)


def fox(p):
    q = k.mirror(p)
    d = k.ell(q, (0, .060, -.020), (.176, .160, .186))
    d = k.su(d, k.cap(q, (.095, .010, .060), (.140, -.045, -.020), .062, .050), .05)    # cheek fur
    d = k.su(d, k.cap(q, (0, .030, .120), (0, -.022, .285), .074, .028), .055)          # snout
    d = k.su(d, k.cap(q, (.012, -.030, .110), (.004, -.048, .235), .044, .020), .025)   # jaw
    d = k.ss(d, k.cap(q, (.030, -.034, .160), (.012, -.040, .300), .0050, .0045), .008)  # mouth
    return k.ss(d, k.ell(q, (.074, .072, .165), (.054, .048, .030)), .012)


def on(x, y, z, lift=0.0):
    d = Vector((x, y, z)) - Vector(C)
    yaw, pitch = math.degrees(math.atan2(d.x, d.z)), math.degrees(math.asin(d.y / d.length))
    return k.on_field(fox, C, yaw, pitch, lift, .6)[0]


def fur(co):
    x, y, z = co
    c = [lerp(a, b, smoothstep(-.10, .05, y)) for a, b in zip(rgb("C2D2EA"), rgb(FUR))]
    w = smoothstep(.045, .010, abs(x)) * smoothstep(.03, .08, y) * smoothstep(.02, .10, z)
    return tuple(lerp(a, b, .60 * w) for a, b in zip(c, rgb("A5BAD8")))


def mask(s):
    pen = s.on("head")
    yaws = [6, 12, 19, 27, 36, 46, 58, 74, 94, 122]
    pitch = [-72, -52, -38, -29, -22, -16, -11, -6, -1, 5, 11, 18, 26, 37, 52, 70]
    ice.bright(pen, ice.mask(fox, C, yaws, 4, pitch, .6), fur)
    pen.add(vm.ellipsoid(.022, .017, .017, 10, 6), COAL, tr(*on(0, -.016, .36, .002)))
    for q in (1, -1):
        # Frosted goggles set into the mask.
        n = Vector((.36 * q, .08, 1)).normalized()
        m = k.place(Vector((.074 * q, .070, .148)), n)
        pen.add(vm.moved(vm.cylinder(.056, .052, .042, 16), rot(x=90)), COAL, m @ tr(0, 0, -.022))
        pen.add(vm.moved(vm.torus(.052, .0085, 16, 6), rot(x=90)), TAN + "m", m @ tr(0, 0, .020))
        pen.add(vm.ellipsoid(.046, .046, .016, 14, 6), "core", m @ tr(0, 0, .018), ao=False)
        ice.bright(pen, ice.snowflake(.040, .0032, .006, ((.5, .32),), bevel=0), "FFFFFF", m @ tr(0, 0, .034) @ rot(z=15 * q), True, False)
        for i in range(3):
            a = on(.036 * q, -.020 - .010 * i, .24)
            pen.add(vm.tube([a, a + Vector((.060 * q, .010 - .014 * i, -.004)), a + Vector((.115 * q, .000 - .030 * i, -.040))], .003, 4, [.0038, .003, .001]), COAL + "n")
        # Tall ears, coal at the tips.
        e = s.on("_ear_l" if q > 0 else "_ear_r", like="head")
        at = tr(.098 * q, .165, -.030) @ rot(z=-17 * q) @ rot(y=18 * q)
        out, lin = ice.cup(.064, .175, .044, point=.70)
        ice.bright(e, out, ice.fade(FUR, "5D6C8C", .115, .165), at)
        e.add(lin, "8FB4DCn", at)
        for i in range(3):
            p = at @ Vector((.012 * (i - 1), .010, .012))
            ice.bright(e, vm.tube([p, p + Vector((.004 * (i - 1), .040, .014)), p + Vector((.012 * (i - 1), .078, .010))], .010, 4, [.013, .010, .001]), "FFFFFF", ink=False)
    # The bridge of the goggles and their strap, with the team's light at the nape.
    pen.add(vm.tube([(-.030, .078, .172), (0, .088, .180), (.030, .078, .172)], .008, 5), TAN + "m")
    strap = [on(math.sin(math.radians(a)) * .3, .080, math.cos(math.radians(a)) * .3, .004) for a in range(48, 313, 16)]
    pen.add(k.sweep(strap, (0, 1, 0), [(.021, -.008), (.021, .006), (-.021, .006), (-.021, -.008)]), COAL, flat=True)
    pen.add(k.sweep([p + Vector((p.x, 0, p.z)).normalized() * .007 for p in strap[3:-3]], (0, 1, 0), [(.011, -.006), (.011, .006), (-.011, .006), (-.011, -.006)]), "team", flat=True)
    # Cheek ruffs.
    for q in (1, -1):
        pts = [Vector((q * x, y, z)) for x, y, z in ((.118, -.030, .085), (.142, -.018, .050), (.158, -.004, .012), (.166, .010, -.030), (.166, .020, -.070), (.156, .026, -.105), (.140, .028, -.135))]
        for j, (dy, ln) in enumerate(((-.020, .13), (.020, .10))):
            ice.bright(pen, ice.fringe([p + Vector((0, dy, 0)) for p in pts], ice.away, (.35 * q, -1, -.25), ln, .022, seed=20 + j), ice.fade(SHADE, FUR, -.16, -.03))


def ruff(s):
    t = s.on("torso")
    for j, (y, rx, rz, ln) in enumerate(((.655, .228, .200, .155), (.715, .205, .188, .145), (.765, .172, .170, .125))):
        pts = ice.oval(y, rx, rz, 25)
        ice.bright(t, ice.fringe(pts, ice.away, lambda p: Vector((p[0] * 1.6, -.40, p[2] * 1.6)), ln, .030, True, seed=30 + j), ice.fade("8AA2CA", FUR, y - ln * .85, y - ln * .15))


def cloak(s):
    """Two joints: below the middle it swings on `_cape_low`."""
    b = s.b
    high, low = b.bone("_cape"), b.bone("_cape_low")
    knee = (b.mat("_cape").inverted() @ b.pos("_cape_low")).y

    def bend(co):
        t = smoothstep(knee + .10, knee - .10, co[1])
        return {high: 1 - t, low: t}
    pen = s.on("_cape", weights=bend)
    long, cols, rows = .70, 18, 10

    def at(u, t, lift=0.0):
        a = math.radians(lerp(66, 74, t) * u)
        r = lerp(.170, .335, t ** .8)
        ripple = .020 * t * math.cos(u * 11)
        return Vector((math.sin(a) * (r + .045 + ripple + lift), -long * t - .03 * abs(u) * t, .150 - math.cos(a) * (lerp(.205, .375, t ** .9) + ripple + lift)))
    g = [[at(i / cols * 2 - 1, j / rows) for j in range(rows + 1)] for i in range(cols + 1)]
    out, lin = k.shell(g, .014)
    ice.bright(pen, out, ice.fade("B9CBE6", BARK, -long, -.18))
    pen.add(lin, "4A5C80n")
    # The marks of a birch: short dark dashes, thicker in the middle.
    rnd = random.Random(12)
    parts = []
    for i in range(38):
        u, t, w = rnd.uniform(-.88, .88), rnd.uniform(.06, .90), rnd.uniform(.05, .17)
        if abs(t - .60) < .055:
            continue
        line = [at(max(-1, min(1, u + w * f)), t + .010 * math.sin(f * 3 + i), .0045) for f in (-1, -.4, .4, 1)]
        h = rnd.uniform(.007, .015)
        parts.append(k.sweep(line, (0, 1, 0), [[(h * z, -.002), (h * z, .003), (-h * z, .003), (-h * z, -.002)] for z in (.25, 1, .9, .2)]))
    pen.add(vm.merge(*parts), MARK + "n")
    band = [at(u, .60, .004) for u in [lerp(-.93, .93, i / 14) for i in range(15)]]
    pen.add(k.sweep(band, (0, 1, 0), [(.019, -.006), (.019, .010), (-.019, .010), (-.019, -.006)]), "team", flat=True)
    hem = [at(lerp(-1, 1, i / 26), .955, .004) for i in range(27)]
    ice.bright(pen, ice.fringe(hem, lambda p: Vector((p[0], .1, p[2] - .15)), (0, -1, 0), .105, .020, seed=44), ice.fade("8AA2CA", FUR, -long - .08, -long + .01))
    # Snow that has settled on her shoulders.
    t = s.on("torso")
    for q in (1, -1):
        ice.snow(t, [((.185 * q, .700, -.075), (.075, .035, .080))], cols=12, rows=6)


def tail(s):
    b = s.b
    names = ["_tail[%d]" % i for i in range(4)]
    seat = [b.pos(n) for n in names]
    end = seat[-1] + Vector((.02, .09, -.16))
    pen = s.on("", weights=ice.chain(b, names, seat + [end]))
    thick = lambda t: float(lerp(.040, .118, smoothstep(0, .50, t)) * (1 - .72 * smoothstep(.62, 1, t)))
    for bm, t in ice.brush(curve(seat + [end], 4), thick, 11, 12, .16, .028, 50):
        if t is None:
            ice.bright(pen, bm, "D5E2F4")
        else:
            c = [lerp(p, q, smoothstep(.62, .92, t)) for p, q in zip(rgb(FUR), rgb("7F96BC"))]
            ice.bright(pen, bm, lambda co, c=tuple(c): c)


def rifle(s):
    pen = s.on("_gun")
    rnd = random.Random(5)
    for z0, z1 in ((.985, 1.215), (1.265, 1.495), (1.545, 1.745)):
        n = 16
        ln = z1 - z0
        # A sleeve of bark: tan inside, white out, its edge curling off.
        pen.add(vm.moved(vm.loft([(0, .060, .060, 2), (.004, .066, .066, 2), (ln * .3, .064, .064, 2), (ln * .7, .067, .067, 2), (ln - .004, .066, .066, 2), (ln, .060, .060, 2)], n, cap0=None, cap1=None), tr(0, 0, z0) @ rot(x=90)), BARK)
        for z in (z0 + .012, z1 - .012):
            pen.add(vm.moved(vm.torus(.066, .0075, 14, 5), rot(x=90)), TAN + "n", tr(0, 0, z))
        curl = [Vector((math.sin(a) * r, math.cos(a) * r, 0)) for a, r in ((.5, .066), (.75, .072), (1.0, .086), (1.2, .102), (1.45, .106), (1.6, .096))]
        pen.add(k.sweep([p + Vector((0, 0, (z0 + z1) / 2)) for p in curl], (0, 0, 1), [(ln * .34, -.003), (ln * .34, .003), (-ln * .34, .003), (-ln * .34, -.003)]), TAN, flat=True)
        for i in range(9):
            a, z, w = rnd.uniform(0, 6.28), rnd.uniform(z0 + .03, z1 - .03), rnd.uniform(.18, .55)
            line = [Vector((math.sin(a + w * f) * .0685, math.cos(a + w * f) * .0685, z)) for f in (-1, -.3, .3, 1)]
            h = rnd.uniform(.004, .008)
            pen.add(k.sweep(line, (0, 0, 1), [[(h * q, -.002), (h * q, .0025), (-h * q, .0025), (-h * q, -.002)] for q in (.2, 1, 1, .2)]), MARK + "n")
    # Snow along the top, clear of the sights.
    for z, w, r in ((1.05, .030, .085), (1.17, .024, .050), (1.36, .030, .090), (1.62, .028, .080), (1.84, .045, .075), (.66, .034, .075)):
        ice.bright(pen, vm.ellipsoid(w, .024, r, 10, 6), ice.fade("C9DCF2", "FFFFFF", -.02, .012), tr(rnd.uniform(-.008, .008), .064 if z < 1.8 and z > .9 else .078, z))
    hang = s.on("_icicles", like="_gun")
    ice.icicles(hang, [(rnd.uniform(-.02, .02), -.060, z) for z in (.60, .68, .75, 1.01, 1.07, 1.15, 1.20, 1.38, 1.44, 1.49, 1.57, 1.63, 1.71)], .17, 14, .014)
    ice.icicles(hang, [(x, -.068, 1.86) for x in (-.05, -.015, .02, .055)], .10, 15, .012)
    # Bark on the mine as well, with its light left free.
    m = s.on("_mine")
    for a in (20, 140, 260):
        p = Vector((math.sin(math.radians(a)) * .085, .030, math.cos(math.radians(a)) * .085))
        ice.bright(m, vm.ellipsoid(.050, .020, .036, 8, 5), "FFFFFF", tr(*p) @ rot(y=a))


def boots(s, kept):
    by = {p["i"]: p for p in kept}
    for name, i in (("leg_l", 102), ("leg_r", 118)):
        ice.bright(s.on(name, weights=by[i]["weights"]), ice.fringe(ice.oval(-.590, .094, .098, 16), ice.away, (0, -1, 0), .105, .024, True, seed=51), ice.fade("8AA2CA", FUR, -.70, -.62))
    for name, y in (("arm_l", -.430), ("arm_r", None)):
        if y is not None:
            ice.bright(s.on(name), ice.fringe(ice.oval(y, .074, .076, 14), ice.away, (0, -1, 0), .070, .020, True, seed=52), ice.fade("8AA2CA", FUR, y - .07, y - .015))


def build(b):
    s = Skin(b, __file__)
    s.design["hide"] = []
    kept = s.body(drop=["scarf", "pack", "head"] + list(range(43, 49)) + [140, 141, 153, 154, 243, 244] + list(range(245, 258)), change=ice.recolor({"hull": "BCC9DEb", "rgb:DDD6C4": "F0F4FAb", "rgb:4A3326": "8E7560"}))
    pen = s.on("_gun")
    for z in (.95, 1.24, 1.52, 1.77):
        pen.add(vm.moved(vm.torus(.066, .013, 16, 6), rot(x=90)), "var:_charge_mat", tr(0, 0, z), ao=False)
    s.on("head").add(vm.cylinder(.105, .095, .10, 16), "17191A", tr(0, -.160, 0))
    mask(s)
    ruff(s)
    cloak(s)
    tail(s)
    rifle(s)
    boots(s, kept)
