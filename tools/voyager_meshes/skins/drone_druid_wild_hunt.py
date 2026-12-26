"""Wild Hunt (Flagship): Drone Druid.

Form 1 is a hunter in a carved stag mask, a fur collar and a cloak of dry
leaves, with small wooden wolves for drones. In form 2 the wolves wake up: they
run round him as pale light, and the antlers shine with them. In form 3 he is
the spirit of the forest, in bark and moss, with a small wood growing on his back.
"""

import math
import random

import vm
from skins._court import sheet, slim
from skins._flock import Coat, feather, tint
from skins._spirit import Put, fade, flat, ghost, repaint
from skinkit import Skin, curve, rgb, turned
from vm import Vector, lerp, rot, scl, smoothstep, tr
from voyagers import o6kit as k
from voyagers.drone_druid import BODY

PALE = "D8FFF4g"
LOOKS = {
    1: dict(robe="6A4E34", robe2="3A2A1D", fur=("4B3A2B", "A08863", "D8C49C"), wood="B98A54", wood2="6E4B2B", trim="9C7A48", horn=("6B5238", "D9C49A"),
            leaves=(("6E4A22", "C98B34"), ("5B4420", "A9782E"), ("7A5A28", "DDAE4C"), ("4E4A24", "8C8A3E")), edge="F0D28A"),
    2: dict(robe="2F5B5A", robe2="16302F", fur=("5A6A6C", "B9C9C6", "F2FAF6"), wood="DAD3C0", wood2="8C8672", trim="C9D8D2", horn=("A9B8B0", "F2FFFA"),
            leaves=(("1F4A4C", "5FA39B"), ("2A5A58", "86C4B8"), ("173B40", "4A8A88"), ("3A6A66", "A9DCD0")), edge="E9FFF7"),
    3: dict(robe="A3937A", robe2="4A4032", fur=("2F4A2C", "6F8F45", "B9CC72"), wood="E2D8C0", wood2="7C6E58", trim="A9B86A", horn=("8A7A62", "F4EAD0"),
            leaves=(("2A4A2A", "6E9440"), ("35562C", "8CAE4C"), ("20402C", "4F7E44"), ("4A5E2A", "B4C25A")), edge="E4F2A8"),
}


# ------------------------------------------------------------------ the mask

def antler(s, form, side):
    look, put = LOOKS[form], Put(s, "_antler_l" if side > 0 else "_antler_r")
    size = {1: .78, 2: 1.0, 3: 1.18}[form]
    beam = curve([Vector(p) * size for p in ((0, 0, 0), (.085, .070, -.035), (.190, .175, -.045), (.215, .310, .0), (.150, .420, .060))], 4)
    fat = .027 * (.85 + .2 * size)
    n = len(beam) - 1
    girth = [lerp(fat, .007, (i / n) ** .85) for i in range(n + 1)]
    paint = fade(look["horn"][0], look["horn"][1], 0, .34 * size)
    flip = scl(side, 1, 1)
    put(vm.moved(vm.tube(beam, .02, 7, girth), flip), paint)
    put(vm.moved(vm.torus(fat * 1.2, fat * .45, 9, 4), rot(z=-40)), look["wood2"], flip)
    tines = [(3, (.10, .35, 1), .13), (8, (.9, .7, .15), .12), (11, (-.35, .8, .8), .11)]
    if form > 1:
        tines += [(5, (.9, .15, -.2), .10), (13, (.8, .9, -.2), .10)]
    if form == 3:
        tines += [(7, (.0, .5, -1), .11), (10, (.95, .5, -.5), .10), (14, (-.7, 1, -.1), .09)]
    ends = [(beam[-1], beam[-1] - beam[-2])]
    for at, way, long in tines:
        p, d, ln = beam[at], Vector(way).normalized(), long * size
        pts = [p, p + d * ln * .55, p + d * ln + Vector((0, .30 * ln, 0))]
        put(vm.moved(vm.tube(pts, .01, 5, [girth[at] * .8, girth[at] * .55, .004]), flip), paint)
        ends.append((pts[-1], pts[-1] - pts[-2]))
    if form > 1:
        # Light runs up the front of the beam and sits on every point.
        put(vm.moved(vm.tube([p + Vector((0, 0, g * .8)) for p, g in zip(beam[1:-1], girth[1:-1])], .0055, 4), flip), PALE)
        for p, d in ends:
            put(vm.moved(vm.lathe([(0, -.014), (.0095, 0), (0, .038)], 5), k.place(p, d) @ rot(x=90)), PALE, flip)
    if form == 3:
        rng = random.Random(4 + side)
        for i in range(11):
            p = beam[3 + i]
            ln = rng.uniform(.075, .105)
            leaf(put, look, rng, ln, flip @ tr(*p) @ rot(y=rng.uniform(0, 360)) @ rot(x=-rng.uniform(25, 80)))
        for q in (6, 10):  # moss that hangs from the beams
            p = beam[q]
            put(vm.moved(vm.tube([p, p + Vector((.006, -.07, 0)), p + Vector((-.004, -.15, .008))], .01, 5, [.014, .012, .003]), flip), "7F9A4C")


def leaf(put, look, rng, long, m, wide=.52):
    a, c = look["leaves"][rng.randrange(4)]
    put(feather(long, long * wide, rng, .006), tint(a, c, look["edge"], long, .86), m)


def mask(s, form):
    look, put = LOOKS[form], Put(s, "_mask")
    put.pen.place = scl(1.12, 1.10, 1.06)
    wood, dark = look["wood"], look["wood2"]
    # A long carved face, a ridge down the nose, cheeks, brow and ears.
    spine = [(0, .165, .020), (0, .115, .075), (0, .030, .110), (0, -.050, .150), (0, -.105, .175), (0, -.130, .172)]
    size = [.070, .106, .098, .070, .056, .020]
    put(vm.moved(vm.tube(spine, .1, 14, size), scl(1.0, 1, .84)), fade(dark, wood, -.14, .06))
    ridge = [(0, .170, .092), (0, .105, .160), (0, .020, .190), (0, -.060, .206), (0, -.105, .208)]
    put(k.sweep([Vector(p) + Vector((0, 0, -.004)) for p in ridge], (1, 0, 0), [[(w, -.02), (w * .5, .012), (-w * .5, .012), (-w, -.02)] for w in (.012, .026, .022, .024, .034)]), look["trim"] if form != 3 else dark, flat_=True)
    for side in (-1, 1):
        brow = [(.024 * side, .070, .180), (.062 * side, .088, .150), (.104 * side, .078, .095)]
        put(vm.tube(brow, .015, 6, [.012, .018, .010]), dark)
        eye = [(.030, .046), (.054, .060), (.086, .058), (.070, .036), (.044, .032)]
        eye = [(x * side, y) for x, y in eye]
        put(vm.moved(vm.slab(eye if side > 0 else eye[::-1], .030, 0), tr(.002 * side, .002, .158) @ rot(y=30 * side)), "FFF1B8g" if form == 1 else PALE, flat_=True)
        put(vm.ellipsoid(.010, .013, .008, 6, 4), "1A130E", tr(.022 * side, -.098, .214))
        ear = [(0, -.012), (.10, .030), (.165, .012), (.10, -.032)]
        put(k.plate([(x * side, y) for x, y in (ear if side > 0 else ear[::-1])][::-1], .022, .005), wood, tr(.088 * side, .098, .058) @ rot(y=28 * side, z=-12 * side), flat_=True)
        for i in range(3):
            put(vm.tube([(.046 * side, -.020 - .026 * i, .176 + .008 * i), (.086 * side, .008 - .030 * i, .132 + .006 * i)], .0045, 4), dark if form < 3 else "9CB05A")
    if form == 1:
        for y, w in ((.128, .060), (.142, .040)):
            put(k.bar(w, .008, .010), "E2C98F", tr(0, y, .166 - (y - .128) * 1.2) @ rot(x=-32), flat_=True)
    else:
        # A mark on the brow: a small moon with a point under it.
        put(vm.moved(vm.torus(.022, .006, 14, 4), rot(x=62)), PALE, tr(0, .135, .176))
        put(vm.lathe([(0, 0), (.010, .018), (0, .055)], 4), PALE, tr(0, .060, .200) @ rot(x=-14))
    for side in (1, -1):
        antler(s, form, side)
    hood = Put(s, "head")
    s.band("head", (0, .085, -.055), 1.0, (.200, .245), (-52, 0, 0), .026)
    if form == 3:
        rng = random.Random(2)
        for i in range(16):
            a = math.radians(lerp(-104, 104, i / 15))
            leaf(hood, look, rng, rng.uniform(.10, .14), tr(math.sin(a) * .185, .085 + math.cos(a) * .200, .03) @ rot(z=-math.degrees(a)) @ rot(x=60))


# ------------------------------------------------------------------ body

def fur(s, form):
    """The collar: three rows of long locks (moss in form 3)."""
    look, put, rng = LOOKS[form], Put(s, "torso"), random.Random(11)
    ruff = Coat(.735, .520, ((.150, .130), (.275, .205), (.325, .240)), -.005)
    lo, hi, tip = look["fur"]
    for j, (t, n, ln) in enumerate(((.92, 21, .16), (.55, 18, .17), (.18, 14, .16))):
        for i in range(n):
            q = ln * rng.uniform(.85, 1.18)
            put(feather(q, .092, rng, .012), tint(lo, hi, tip, q, .62), ruff.hang(360 * (i + .5 * (j % 2)) / n, t, 24 - 6 * j, .006, rng.uniform(-9, 9)))


def body(s, form):
    look, put, robe = LOOKS[form], Put(s, "torso"), Put(s, "robe")
    trim = look["trim"]
    if form == 3:
        # Bark: rough ridges that run down the chest and split into roots below.
        rng = random.Random(8)
        for i in range(15):
            d = -168 + 24 * i
            pts = [BODY.around(d + rng.uniform(-6, 6), y, .010)[0] for y in (.50, .38, .26, .14, .02)]
            put(vm.tube(pts, .02, 5, [.012, .024, .020, .026, .018]), fade("8A7C66", "D0C3A8", 0, .5) if i % 2 else fade("6B5E4B", "A99B82", 0, .5))
        for i in range(15):
            a = math.radians(24 * i + 6)
            r = lambda t: (lerp(.205, .425, t ** .9), lerp(.165, .345, t ** .9))
            pts = [(math.sin(a + .10 * math.sin(4 * t + i)) * r(t)[0], lerp(-.02, -.93, t), math.cos(a + .10 * math.sin(4 * t + i)) * r(t)[1]) for t in (0, .22, .45, .68, .88, 1)]
            robe(vm.tube(pts, .02, 5, [.014, .024, .022, .026, .030, .008]), fade("6B5E4B", "CFC2A6", -.95, 0) if i % 2 else fade("6F9145", "A99B82", -.95, -.30))
        for i in (1, 4, 6, 8, 11, 14):  # light that runs down between the roots
            a = math.radians(24 * i - 6)
            pts = [(math.sin(a) * lerp(.215, .425, t ** .9), lerp(-.02, -.93, t), math.cos(a) * lerp(.175, .345, t ** .9)) for t in (.16, .34, .52, .70)]
            robe(vm.tube(pts, .01, 4, [.003, .010, .010, .003]), PALE)
        # Light in the cracks of the chest.
        for pts in (((-.05, .46), (-.02, .38), (-.055, .30), (-.02, .20)), ((.04, .42), (.075, .34), (.045, .25)), ((-.11, .36), (-.09, .28), (-.115, .20))):
            line = [BODY.on(x, y, .016) for x, y in pts]
            put(vm.ribbon([p for p, _ in line], [n for _, n in line], .020, .012, [.006] + [.020] * (len(line) - 2) + [.006]), PALE)
    else:
        # Laced hide on the chest, and two long strips of fur down the front.
        put(BODY.sheet(-46, 46, [.50, .38, .26, .16], .014, .014, 9)[0], fade(look["robe2"], look["robe"], .1, .5))
        for i in range(4):
            y = .46 - .085 * i
            for a, c in ((-.045, .045), (.045, -.045)):
                p, q = BODY.on(a, y, .034)[0], BODY.on(c, y - .060, .034)[0]
                put(vm.tube([p, q], .006, 4), trim if form == 1 else PALE)
        rng = random.Random(6)
        for side in (-1, 1):
            for j in range(6):
                t = .06 + .15 * j
                a = math.radians(19 * side)
                p = Vector((math.sin(a) * lerp(.22, .43, t ** .9), lerp(0, -.90, t), math.cos(a) * lerp(.18, .355, t ** .9)))
                q = rng.uniform(.19, .23)
                robe(feather(q, .115, rng, .012), tint(*look["fur"], q, .62), tr(*p) @ rot(y=16 * side) @ rot(x=-16))
    # Belt of antler and cord; the horn on its strap.
    put(vm.torus(1, .09, 26, 6), "4A3422" if form != 2 else "24403F", tr(0, .075, 0) @ scl(.232, .30, .185))
    put(vm.ribbon(*zip(*[BODY.around(lerp(-46, 84, i / 8), lerp(.60, .11, i / 8), .030) for i in range(9)]), .036, .012), "4A3422")
    for i in range(3):
        p, n = BODY.on(-.05 + .05 * i, .075, .052)
        put(vm.lathe([(0, -.04), (.014, -.02), (.010, .02), (0, .05)], 6), look["horn"][1], k.place(p, n) @ rot(z=-14 + 14 * i))
    horn = Put(s, "_horn")
    pts = curve([Vector(p) for p in ((.0, .06, .07), (.045, -.02, .075), (.060, -.10, .030), (.045, -.135, -.050), (.02, -.110, -.125))], 3)
    n = len(pts) - 1
    horn(vm.tube(pts, .02, 8, [lerp(.013, .044, (i / n) ** 1.2) for i in range(n + 1)]), fade(look["horn"][1], look["horn"][0], -.14, .06))
    for i, c in ((3, trim), (7, "team"), (11, trim)):
        d = (pts[min(i + 1, n)] - pts[i - 1]).normalized()
        horn(vm.torus(lerp(.013, .044, (i / n) ** 1.2) + .003, .006, 12, 4), c, k.place(pts[i], d) @ rot(x=90))


def cloak(s, form):
    look, rng = LOOKS[form], random.Random(14)
    up, low = Put(s, "_cloak", like="torso"), Put(s, "_cloak_low", like="torso")
    c = Coat(.640, {1: -.50, 2: -.68, 3: -.74}[form], ((.250, .215), (.320, .285), (.395, .365), (.450, .425)), -.01)
    d0, d1 = 104, 256
    base = fade(look["robe2"], look["leaves"][0][0], -.6, .6)
    up(c.cloth(d0, d1, 0, .50, 10, 3), base)
    low(c.cloth(d0, d1, .46, .93, 10, 3, .002, .08), base)
    ts = (.05, .19, .33, .47, .61, .75, .88) if form < 3 else (.36, .49, .62, .75, .88)
    for j, t in enumerate(ts):
        n = round((d1 - d0) / lerp(17, 14, t))
        for i in range(n):
            ln = lerp(.17, .23, t) * rng.uniform(.85, 1.15)
            leaf(low if t > .46 else up, look, rng, ln, c.hang(lerp(d0, d1, (i + .5 + .3 * (-1) ** j) / n), t, rng.uniform(14, 26), .014, rng.uniform(-16, 16)))
    y = .30 if form < 3 else .42
    up(c.cloth(d0 + 6, d1 - 6, y - .010, y + .016, 10, 1, .060, thick=.012), "team")


def staff(s, form):
    look, put = LOOKS[form], Put(s, "_spear")
    if form == 1:  # a flint point, tied on
        put(vm.slab([(.020, -.03), (.046, .06), (0, .23), (-.046, .06), (-.020, -.03)], .026, .010, 1), "7E8488", flat_=True)
        for i in range(4):
            put(vm.torus(.030, .008, 9, 4), "D8C49C", tr(0, -.03 - .020 * i, 0) @ rot(z=8 * (-1) ** i))
    elif form == 2:
        put(vm.slab([(.020, -.03), (.052, .07), (0, .27), (-.052, .07), (-.020, -.03)], .024, .010, 1), "EAF4F0", flat_=True)
        put(vm.slab([(.010, .02), (.022, .08), (0, .20), (-.022, .08), (-.010, .02)], .034, 0), PALE, flat_=True)
        for side in (-1, 1):
            pts = curve([Vector(p) for p in ((0, -.02, 0), (.085 * side, .03, 0), (.110 * side, .13, 0), (.070 * side, .22, 0))], 3)
            put(vm.tube(pts, .01, 6, [lerp(.016, .004, i / (len(pts) - 1)) for i in range(len(pts))]), look["horn"][1])
    else:  # a living branch
        rng = random.Random(3)
        for a, ln in ((10, .30), (-38, .24), (52, .22), (-75, .16)):
            d = Vector((math.sin(math.radians(a)), math.cos(math.radians(a)), .18 * math.sin(a)))
            put(vm.tube([(0, -.05, 0), d * ln * .5 + Vector((0, .02, 0)), d * ln], .01, 6, [.022, .015, .005]), "C4B596")
            for q in (.5, .72, .95):
                leaf(put, look, rng, rng.uniform(.09, .13), tr(*(d * ln * q)) @ rot(y=rng.uniform(0, 360)) @ rot(x=-rng.uniform(30, 90)))
            put(vm.ellipsoid(.016, .020, .016, 7, 5), PALE, tr(*(d * ln)))


# ------------------------------------------------------------------ the wolves

POSES = (  # front feet, back feet (z, y from the hip), how the back bends, head, tail
    dict(front=((.115, -.050), (.085, -.075)), back=((-.105, -.055), (-.075, -.080)), arch=.0, head=(.128, .040), tail=(-.120, .020)),
    dict(front=((-.030, -.085), (.030, -.090)), back=((.060, -.080), (.020, -.090)), arch=.024, head=(.105, .020), tail=(-.110, .050)),
    dict(front=((.060, -.095), (.095, -.080)), back=((-.030, -.098), (-.060, -.092)), arch=.006, head=(.095, .085), tail=(-.115, -.020)),
)


def wolf(put, form, f, i):
    """A running wolf, .36 m from nose to tail."""
    q, mat = POSES[f], "var:_drone_mats[%d]" % i
    solid = form == 1
    put.pen.place = scl(1, 1, 1) if solid else scl(1.28, 1.28, 1.28)
    wood = fade("5E4026", "C09A62", -.06, .05)

    def add(bm, lit=.0):
        put(bm, wood) if solid else put.spirit(bm, ghost(1, lit))
    arch = q["arch"]
    add(vm.tube([(0, .000, -.095), (0, .008 + arch, -.045), (0, .006 + arch, .010), (0, .012, .062), (0, q["head"][1] * .55 + .008, .086)], .03, 8, [.020, .030, .032, .037, .025]))
    hz, hy = q["head"]
    tilt = 24 if f == 2 else -6
    m = tr(0, hy, hz) @ rot(x=-tilt)
    add(vm.moved(vm.tube([(0, 0, -.030), (0, .004, .004), (0, -.004, .030), (0, -.010, .066)], .02, 7, [.018, .026, .017, .008]), m), .2)
    for side in (-1, 1):
        add(vm.moved(vm.moved(vm.lathe([(.010, 0), (0, .036)], 4), rot(x=-16, z=-12 * side)), m @ tr(.014 * side, .018, -.006)), .4)
        put(vm.ellipsoid(.0055, .0065, .0085, 5, 4), mat, m @ tr(.0165 * side, .008, .018))
        for (z, y), z0 in ((q["front"][side > 0], .058), (q["back"][side > 0], -.072)):
            mid = (lerp(z0, z, .45) + (.014 if z0 < 0 else -.006), y * .50)
            add(vm.tube([(.020 * side, -.004, z0), (.021 * side, mid[1], mid[0]), (.020 * side, y, z), (.020 * side, y - .004, z + .018)], .01, 5, [.018, .010, .007, .005]))
    tz, ty = q["tail"]
    add(vm.tube([(0, .004, -.090), (0, ty * .6, -.120), (0, ty, tz - .050), (0, ty * 1.1, tz - .080)], .01, 6, [.010, .017, .015, .002]), .3)
    # The brood's own color: a stripe on the back, and a collar on the carved ones.
    back = [(0, .036 + arch * .8, -.070), (0, .042 + arch, -.020), (0, .044 + arch * .8, .030)]
    put(vm.tube(back, .006, 4), mat)
    if solid:
        put(vm.torus(.031, .006, 9, 4), mat, tr(0, .020, .078) @ rot(x=62))


# ------------------------------------------------------------------ the forest

def fir(put, at, tall, lean=0, dark=0):
    m = tr(*at) @ rot(z=lean)
    put(vm.cylinder(.012, .008, tall * .4, 5), "5A4028", m)
    for i in range(4):
        y, r = tall * (.20 + .20 * i), tall * (.30 - .062 * i)
        put(turned([(0, 0), (r, -.010), (r * .55, tall * .12), (0, tall * .27)], 7), fade(("1F4A34", "24523A")[dark % 2], ("5E9A58", "78B060")[dark % 2], 0, tall * .22), m @ tr(0, y, 0) @ rot(y=25 * i))
    put(vm.lathe([(0, 0), (.007, .010), (0, .034)], 4), PALE, m @ tr(0, tall * 1.06, 0))


def forest(s):
    look, put, rng = LOOKS[3], Put(s, "_forest"), random.Random(21)
    # A bank of earth and moss across the shoulders.
    put(vm.ellipsoid(.270, .075, .120, 18, 8), fade("4A3524", "6F9145", -.05, .05), tr(0, .040, -.060))
    for i in range(9):
        a = i * 40
        put(vm.ellipsoid(.060, .040, .045, 8, 5), ("6F9145", "88A850", "557A3A")[i % 3], tr(.20 * math.sin(a), .075, -.060 + .070 * math.cos(a * 1.7)))
    trees = ((-.215, .08, -.075, .30, 7), (-.125, .10, -.120, .40, 3), (-.02, .10, -.140, .34, 0), (.085, .10, -.125, .43, -2), (.175, .09, -.095, .33, -6), (.245, .07, -.050, .22, -10), (-.270, .06, -.040, .20, 12), (.03, .10, -.060, .20, 2), (-.17, .09, -.02, .17, 6))
    for i, (x, y, z, h, lean) in enumerate(trees):
        fir(put, (x, y, z), h, lean, i)
    # A birch, some stones and two mushrooms with a light in them.
    put(vm.tube([(.135, .08, -.03), (.150, .17, -.025), (.140, .25, -.03)], .01, 6, [.013, .010, .006]), "E8E4D4")
    for d in ((0, .28, 0), (.045, .24, .02), (-.04, .235, .015), (.01, .245, -.045)):
        put(vm.ellipsoid(.052, .042, .048, 8, 5), "C9C258", tr(.140 + d[0], d[1], -.03 + d[2]))
    for x, z in ((-.07, -.005), (-.035, .015), (.075, .0)):
        put(vm.cylinder(.007, .006, .045, 5), "EDE6D0", tr(x, .095, z))
        put(turned([(.0, .022), (.024, .0), (.0, .004)], 8), PALE, tr(x, .135, z))
    birds = Put(s, "_birds")
    for i in range(3):
        a = 120 * i
        m = rot(y=a) @ tr(.20, .05 * (i % 2), 0) @ rot(x=-10, z=12)
        birds.spirit(vm.tube([(0, 0, -.045), (0, .004, -.010), (0, .008, .022), (0, .012, .044)], .01, 6, [.003, .014, .013, .003]), ghost(1, .8), m)
        for side in (-1, 1):
            birds.spirit(vm.moved(feather(.085, .038), rot(z=side * 72) @ rot(x=6)), ghost(1, .7), m @ tr(.006 * side, .008, .004))


def build(b, form):
    s = Skin(b, __file__, form)
    look = LOOKS[form]
    keep = {0, 1, 2, 3, 4, 23, 24, 25, 26, 27, 28, 29, 30, 31, 81, 82, 96, 128, 129, 130, 131, 132, 136, 137, 138, 140, 141, 142, 143, 144, 148, 149, 150, 151, 152, 190, 191, 196, *range(197, 204), *range(229, 243)}
    if form == 3:
        keep -= {3, 4}
    robe, robe2, trim = look["robe"], look["robe2"], look["trim"]
    metal = trim + ("m" if form < 3 else "")
    cloth = fade(robe2, robe, -.95, -.1)
    glove = {1: "4A3422", 2: "24403F", 3: "7C6E58"}[form]
    s.body(drop=["drones"] + [i for i in range(420) if i not in keep], change=repaint({
        0: cloth, 1: robe2, 2: look["fur"][1], (3, 4): metal, 23: robe2, 27: robe2, 24: glove, 28: glove, 25: "1C1510", 29: "1C1510", 26: metal, 30: metal,
        31: robe2, 81: robe if form < 3 else "4F6E36", 82: robe2, 128: robe2, 140: robe2, 129: robe, 141: robe, 130: robe2, 142: robe2, 131: look["fur"][1], 143: look["fur"][1],
        132: metal, 144: metal, 136: glove, 148: glove, (137, 138): glove, (149, 150): glove, (151, 152): "20241F",
        190: robe if form < 3 else "4F6E36", 191: robe2, 196: {1: "8A6238", 2: "CFC8B4", 3: "B7A98C"}[form], (197, 201): metal, (202, 203): "2E2218",
        (229, 232): metal, (234, 242): metal}))
    mask(s, form)
    fur(s, form)
    body(s, form)
    cloak(s, form)
    staff(s, form)
    for i in range(4):
        for f in range(3):
            wolf(Put(s, "1/%d/%d" % (i, f)), form, f, i)
    if form == 3:
        forest(s)
    slim(b, {1: .55, 2: .50, 3: .42}[form], 80, ("var:_l", "glow", "team"))
