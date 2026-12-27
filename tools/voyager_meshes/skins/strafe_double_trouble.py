"""Double Trouble (Flagship): Strafe.

Form 1 robs trains in a flat black hat, a spotted bandana and a gray duster,
with the loot over one shoulder. In form 2 the coat is sewn from playing cards
and both guns are gold. Form 3 is the legend: ivory and gold, with a wheel of
six more guns in the air behind her.
"""

import math
import random

import vm
from skins._court import sheet, slim
from skins._flock import Coat
from skins._spirit import Put, fade, flat, repaint
from skinkit import Skin, curve, turned
from vm import Vector, lerp, rot, scl, smoothstep, tr
from voyagers import o6kit as k
from voyagers.strafe import BODY, JACKET

GOLD, LIGHT, INKY = "EDB73Em", "FFE3A0g", "17171C"
LOOKS = {
    1: dict(coat="6E7280", coat2="3B3E4A", lining="2A2B33", vest="8A5E3C", shirt="E2D7BD", legs="2E313B", boot="4A3426", hat="24252C", trim="9A9FA8m", band="8A5E3C", scarf="1B1C22", dot="F4F0E6", glove="4A3426"),
    2: dict(coat="2A3154", coat2="171B30", lining="8A6424", vest="C08A2E", shirt="F1E8D2", legs="1D1F2B", boot="1D1A20", hat="1B1C24", trim=GOLD, band="EDB73Em", scarf="C58E2C", dot="1B1C22", glove="1D1A20"),
    3: dict(coat="FBF4E2", coat2="D9C391", lining="1E2036", vest="1E2036", shirt="F6EFDC", legs="20222F", boot="F0E3C4", hat="FBF4E2", trim=GOLD, band="1E2036", scarf="1E2036", dot="F2C458", glove="1E2036"),
}
HELM = k.Skin([(.170, .070, .080), (.135, .115, .130), (.080, .140, .165), (.020, .145, .170), (-.050, .138, .160), (-.120, .118, .138)], 2.6)


# ------------------------------------------------------------------ cards

def pip(kind, r):
    """A heart, diamond, club or spade, r tall each way from the middle."""
    if kind == 0:
        return [(0, -r), (r * .72, 0), (0, r), (-r * .72, 0)]
    heart = [(0, -r), (r * .85, .15 * r), (r * .72, .70 * r), (r * .30, .78 * r), (0, .42 * r), (-r * .30, .78 * r), (-r * .72, .70 * r), (-r * .85, .15 * r)]
    if kind == 1:
        return heart
    spade = [(-x, -y * .85 + .10 * r) for x, y in heart]
    return spade[:1] + spade[1:]


def card(put, m, size=.12, kind=0, face=True, edge=False):
    """One playing card facing +Z, its middle at the origin."""
    w, h = size * .70, size
    put(k.bar(w, h, .006), "FBF6E8" if face else "C58E2C", m, flat_=True)
    if edge:
        put(k.bar(w * 1.07, h * 1.05, .003), GOLD, m, flat_=True)
    ink = ("C98A1E", "C98A1E", "22242E", "22242E")[kind % 4]
    if face:
        put(vm.slab(pip(min(kind, 2), size * .20), .0095, 0), ink, m, flat_=True)
        for q in (-1, 1):
            put(k.bar(size * .07, size * .10, .0085), ink, m @ tr(-w * .34 * q, h * .37 * q, 0), flat_=True)
    else:
        put(vm.slab(pip(0, size * .30), .0095, 0), "2A3154", m, flat_=True)


# ------------------------------------------------------------------ guns

def gun(put, mag, look, m, light="var:_stripe_mat", heat="var:_heat_mat", far=False):
    """A break-top six-shooter: Y up, muzzle toward +Z, the grip at the origin."""
    metal, dark, grip = look
    side = m @ rot(y=-90)
    out = lambda pts, depth, c, x=0.0, w=.004: put(k.plate(pts, depth, w), c, side @ tr(0, 0, x), flat_=True)
    # A bird's-head grip, the frame, a round guard.
    out([(.014, .046), (-.020, .050), (-.034, .020), (-.044, -.030), (-.064, -.068), (-.050, -.094), (-.022, -.092), (-.004, -.052), (.016, -.006), (.030, .012)], .040, grip, 0, .009)
    out([(-.024, .044), (.018, .006), (.150, .008), (.168, .030), (.050, .028), (.044, .096), (.012, .112), (-.012, .092)], .044, metal)
    out([(.036, .094), (.170, .094), (.186, .106), (.170, .122), (.030, .116)], .032, metal)
    out([(-.008, .090), (-.026, .130), (-.048, .138), (-.040, .118), (-.024, .086)], .016, dark, 0, .003)
    if not far:
        put(k.sweep(curve([Vector(p) for p in ((0, .008, .010), (0, -.030, .020), (0, -.040, .048), (0, -.022, .074), (0, .010, .078))], 2), (1, 0, 0), k.chamfered(.014, .008, .002)), metal, m, flat_=True)
    # An eight-sided barrel with a rib, a ring at the muzzle and its sight.
    z = m @ tr(0, .076, .160) @ rot(x=90)
    put(vm.moved(vm.lathe([(.026, 0), (.024, .030), (.021, .040), (.021, .235), (.027, .240), (.027, .268), (.013, .268), (.012, .236)], 8, True, False), rot(y=22.5)), metal, z, flat_=True)
    put(vm.cylinder(.0125, .0125, .004, 8), "14110F", z @ tr(0, .254, 0))
    put(k.block(.012, .014, .250, .002), dark, m @ tr(0, .104, .285), flat_=True)
    out([(.396, .104), (.426, .104), (.418, .134), (.408, .134)], .009, metal, 0, .002)
    for e in (-1, 1):
        put(k.block(.006, .008, .175, .002), light, m @ tr(.0205 * e, .076, .290), flat_=True)
        put(vm.ellipsoid(.012, .012, .005, 7, 3), dark, m @ tr(.021 * e, -.018, -.026) @ rot(y=90))
        put(vm.slab(pip(0, .013), .008, 0), dark, m @ tr(.022 * e, .034, .020) @ rot(y=90), flat_=True)
    drum = m @ tr(0, .060, .048) @ rot(x=90)
    mag(turned([(.012, -.004), (.038, -.004), (.045, .006), (.045, .098), (.038, .112), (.012, .112)], 12), dark if metal != GOLD else metal, drum)
    for i in range(6):
        mag(k.bar(.017, .074, .010) if far else k.block(.017, .074, .010, .003), heat, drum @ rot(y=i * 60 + 30) @ tr(0, .066, .041), flat_=True)
        if far:
            continue
        mag(vm.cylinder(.0095, .0095, .006, 6), "F0C86Am", drum @ rot(y=i * 60) @ tr(0, -.007, .026))


def guns(s, form):
    looks = {1: ("A5ACB4m", "4C525Am", "6B4226"), 2: (GOLD, "7A5218m", "1D1A20"), 3: (GOLD, "FFF4D6", "FBF4E2")}[form]
    for c in "lr":
        gun(Put(s, "_gun_" + c), Put(s, "_mag_" + c, like="_gun_" + c), looks, rot(x=90))
    if form < 3:
        return
    for i in range(6):
        put = Put(s, "_guns[%d]" % i)
        gun(put, put, (GOLD, "8A6424m", "FBF4E2" if i % 2 else "1E2036"), scl(.92, .92, .92) @ rot(x=-90) @ tr(0, -.05, -.14), LIGHT, LIGHT, True)
    # The wheel they ride on: a thin ring of light and six spokes.
    hub = Put(s, "_fan")
    hub(vm.moved(vm.torus(.205, .0055, 36, 4), rot(x=90)), LIGHT)
    hub(vm.moved(vm.torus(.160, .009, 30, 5), rot(x=90)), GOLD)
    for i in range(6):
        a = 60 * i
        hub(k.bar(.009, .100, .009), GOLD, rot(z=a) @ tr(0, .110, 0), flat_=True)
        hub(vm.slab(pip(0, .028), .012, 0), LIGHT, rot(z=a + 30) @ tr(0, .183, 0), flat_=True)
    hub(vm.slab([(.062 * math.cos(math.radians(60 * i)), .062 * math.sin(math.radians(60 * i))) for i in range(6)], .020, .004, 1), GOLD, flat_=True)
    for i in range(6):
        hub(vm.moved(vm.cylinder(.012, .012, .026, 8), rot(x=90)), INKY, rot(z=60 * i + 30) @ tr(0, .036, -.013))


# ------------------------------------------------------------------ head

def hat(s, form):
    look, put = LOOKS[form], Put(s, "_hat")
    wide = {1: .245, 2: .255, 3: .285}[form]
    tall = {1: .118, 2: .130, 3: .150}[form]

    def curl(v):
        r = math.hypot(v.x, v.z)
        up = smoothstep(.15, wide, r)
        side = (abs(v.x) / max(r, 1e-6)) ** 2
        v.y += up * (.055 * side - .020 * (1 - side)) * (1.0 if form < 3 else 1.35)
        return v
    brim = turned([(.120, .0), (.165, -.004), (.215, -.004), (wide, .0), (wide, .010), (.215, .008), (.165, .010), (.120, .014)], 30)
    put(vm.deform(brim, curl), look["hat"], scl(.94, 1, 1.06))
    crown = [(.150, .004), (.150, .030), (.143, tall * .82), (.132, tall), (.100, tall + .008), (.050, tall - .006), (0, tall - .012)]
    put(vm.moved(turned(crown, 24), scl(.94, 1, 1.10)), look["hat"])
    put(vm.moved(turned([(.153, .010), (.157, .012), (.156, .046), (.151, .048)], 24), scl(.94, 1, 1.10)), look["band"])
    put(vm.moved(vm.torus(.157, .0075, 26, 5), scl(.94, 1, 1.10)), "team", tr(0, .056, 0))
    if form > 1:
        ring = [curl(Vector((math.sin(math.radians(12 * i)) * wide, .005, math.cos(math.radians(12 * i)) * wide))) for i in range(30)]
        put(vm.moved(k.sweep(ring, (0, 1, 0), k.ring_pts(.007, .007, 5), close=True), scl(.94, 1, 1.06)), GOLD)
        for i, a in enumerate((52, 64) if form == 2 else (44, 54, 64)):
            card(put, rot(y=a) @ tr(0, .085, .168) @ rot(z=-10 + 14 * i, x=-6), .105, (2, 1, 0)[i])
    if form == 3:
        for i in range(8):
            put(vm.slab(pip(0, .016), .008, 0), LIGHT, rot(y=45 * i + 22) @ tr(0, .030, .168 if i % 4 in (0, 3) else .156), flat_=True)


def bandana(s, form):
    look, put, tails = LOOKS[form], Put(s, "head"), Put(s, "_tails")
    g, n = [], 28
    low = lambda d: -.120 - .115 * max(0, math.cos(math.radians(d))) ** 2.2
    for i in range(n + 1):
        d = lerp(-180, 180, i / n)
        col = []
        for t in (0, .3, .6, 1):
            y = lerp(-.012 + .012 * math.cos(math.radians(d)), low(d), t)
            col.append(HELM.around(d, max(y, -.118), .016 + .014 * math.sin(t * math.pi) + .010 * t)[0] + Vector((0, min(0, y + .118), 0)))
        g.append(col)
    put(sheet(g, .010), look["scarf"])
    for i in range(9):
        for j in range(3):
            d = -72 + 18 * i + 9 * (j % 2)
            y = lerp(-.030, low(d), (j + .45) / 3)
            p, r = HELM.around(d, max(y, -.118), .036)
            put(vm.slab(pip(0, .0125), .005, 0), look["dot"], k.place(p + Vector((0, min(0, y + .118), 0)), r), flat_=True)
    if form > 1:
        put(vm.tube([c[-1] for c in g], .006, 4), GOLD)
    tails(vm.ellipsoid(.030, .024, .022, 8, 6), look["scarf"], tr(0, -.040, -.010))
    for side, ln in ((-1, .26), (1, .21)):
        tails(sheet([[Vector((side * (.012 + .075 * t) + u * lerp(.014, .040, t), -.045 - ln * t, -.018 - .055 * t + .012 * math.sin(5 * t + side))) for t in (0, .3, .6, 1)] for u in (-1, 0, 1)], .009), look["scarf"])


# ------------------------------------------------------------------ clothes

def coat(s, form):
    look, put = LOOKS[form], Put(s, "torso")
    paint = fade(look["coat2"], look["coat"], -.65, .35)
    # Vest and tie over the shirt, then the coat, open in front.
    put(BODY.sheet(-70, 70, [.560, .46, .34, .22, .15], .012, .012, 13)[0], look["vest"])
    for i in range(4):
        p, n = BODY.on(.0, .48 - .075 * i, .022)
        put(vm.ellipsoid(.010, .010, .006, 7, 4), look["trim"], k.place(p, n))
    chain = [BODY.on(x, .33 - .035 * math.sin((x + .02) * 25), .020)[0] for x in (.0, .03, .06, .09, .115)]
    put(vm.tube(chain, .0045, 4), GOLD)
    ys = [.672, .62, .54, .44, .33, .21, .145]
    put(JACKET.sheet([44, 40, 36, 38, 42, 44, 44], [316, 320, 324, 322, 318, 316, 316], ys, .024, .014, 25)[0], paint)
    for side in (-1, 1):
        # Lapels and the turned-up collar.
        rows = ((.670, 44, 14), (.61, 39, 26), (.52, 36, 25), (.43, 38, 8))
        g = [[JACKET.around(side * (a + w * u), y, .038 + .006 * u)[0] for y, a, w in rows] for u in (0, .5, 1)]
        put(sheet(g, .010), look["lining"] if form != 1 else look["coat2"])
    put(sheet([[Vector((math.sin(math.radians(d)) * r, y - .012 * abs(math.cos(math.radians(d / 2))), math.cos(math.radians(d)) * r * .92)) for r, y in ((.128, .665), (.150, .720), (.172, .735))] for d in range(62, 299, 18)], .012), look["coat"])
    c = Coat(.185, {1: -.60, 2: -.62, 3: -.70}[form], ((.180, .150), (.215, .190), (.265, .245), (.310, .300)), -.005)
    for name, d0, d1 in (("_coat_l", 36, 176), ("_coat_r", -176, -36)):
        up, low = Put(s, name, like="torso"), Put(s, name.replace("coat", "coat_low"), like="torso")
        # The shade runs on over the joint: each half counts from its own pivot.
        up(c.cloth(d0, d1, 0, .50, 8, 3), fade(look["coat2"], look["coat"], -.81, .19))
        low(c.cloth(d0, d1, .47, 1, 8, 3, .002), fade(look["coat2"], look["coat"], -.45, .55))
        up(c.cloth(d0 + 4, d1 - 4, .015, .50, 6, 3, -.018, thick=.006), look["lining"])
        low(c.cloth(d0 + 4, d1 - 4, .47, .97, 6, 3, -.018, thick=.006), look["lining"])
        up(c.cloth(d0 + 2, d1 - 2, .30, .335, 8, 1, .036 if form == 2 else .020, thick=.010), "team")
        if form > 1:
            low(vm.tube([c.at(lerp(d0, d1, i / 8), 1, .004) for i in range(9)], .008, 5), GOLD)
            for pen, t0, t1 in ((up, 0, .5), (low, .5, 1)):
                pen(vm.tube([c.at(d0 if d0 > 0 else d1, lerp(t0, t1, i / 3), .006) for i in range(4)], .007, 5), GOLD)
        rng = random.Random(5)
        if form == 2:  # shingled with cards
            for j, t in enumerate((.10, .24, .43, .58, .73, .88)):
                n = 6
                for i in range(n):
                    d = lerp(d0, d1, (i + (.5 if j % 2 else .32)) / n)
                    card(low if t > .47 else up, c.hang(d, t, 9, .022 + .005 * (i % 2), rng.uniform(-9, 9)), .128, rng.randrange(4), rng.random() > .22)
        elif form == 3:
            for i in range(5):
                d = lerp(d0, d1, (i + .5) / 5)
                for t, kind in ((.62, 0), (.82, 2)):
                    low(vm.slab(pip((i + kind) % 3, .030), .008, 0), GOLD, c.hang(d, t + .04 * (i % 2), 8, .012), flat_=True)
    if form == 2:
        for j, y in enumerate((.60, .50, .40)):
            for i in range(9):
                d = 108 + 18 * i + 9 * (j % 2)
                p, n = JACKET.around(d, y, .042)
                card(put, k.place(p, n) @ rot(z=6 * (-1) ** i), .120, (i * 3 + j) % 4, (i + j) % 4 != 0)
    if form == 3:
        # A big ace on her back, under the wheel.
        p, n = JACKET.around(180, .47, .044)
        put(vm.slab(pip(2, .085), .012, .002, 1), GOLD, k.place(p, n), flat_=True)
        for side in (-1, 1):
            for i in range(5):
                put(vm.tube([Vector((side * (.175 + .012 * i), .640 - .006 * i, .075 - .036 * i)), Vector((side * (.200 + .012 * i), .575, .080 - .040 * i))], .006, 4), GOLD)
    s.light("torso", (0, .635 if form < 3 else .585, -.190 if form < 3 else -.195), .14)
    # Two gun belts, crossed, full of rounds.
    for side in (-1, 1):
        put(vm.ribbon(*zip(*[BODY.around(d, .120 + .034 * side * math.sin(math.radians(d)), .036 + .008 * (side > 0)) for d in range(-180, 181, 20)]), .036, .012), look["boot"] if form < 3 else look["vest"])
        for i in range(7):
            d = side * (22 + 11 * i)
            p, n = BODY.around(d, .120 + .034 * math.sin(math.radians(abs(d))) * (1 if side * d > 0 else -1), .052)
            put(vm.cylinder(.0075, .006, .036, 6), GOLD, k.place(p, n) @ tr(0, -.018, 0))
    p, n = BODY.around(0, .120, .054)
    put(k.block(.070, .054, .014, .004), look["trim"], k.place(p, n), flat_=True)
    put(vm.slab(pip(0, .018), .018, 0), LIGHT if form == 3 else INKY, k.place(p, n), flat_=True)


def limbs(s, form):
    look = LOOKS[form]
    paint = fade(look["coat2"], look["coat"], -.45, -.05)
    for name, side in (("arm_l", 1), ("arm_r", -1)):
        put = Put(s, name)
        put(vm.loft([(.075, .050, .055, 2.2), (.040, .076, .084, 2.2), (-.06, .080, .086, 2.2), (-.20, .070, .074, 2.2), (-.33, .070, .074, 2.2), (-.44, .078, .082, 2.2)], 16, cap0=.5, cap1=None), paint)
        put(vm.band(-.450, -.385, .086, .090, 2.2, .014, 18), look["lining"] if form != 1 else look["coat2"])
        put(vm.torus(1, .10, 18, 5), "team", tr(0, -.115, 0) @ scl(.083, .10, .089))
        if form > 1:
            put(vm.torus(1, .07, 18, 5), GOLD, tr(0, -.386, 0) @ scl(.086, .10, .090))
        if form == 2:
            for i in range(4):
                card(put, rot(y=90 * side - 48 + 32 * i) @ tr(0, .005 - .015 * (i % 2), .092) @ rot(x=-6, z=5 * (-1) ** i), .110, i)
        if form == 3:
            for i in range(3):
                put(vm.slab(pip(i, .020), .008, 0), GOLD, rot(y=90 * side - 36 + 36 * i) @ tr(0, -.030, .086), flat_=True)
    shaft = k.Skin([(-.46, .072, .080), (-.60, .066, .074), (-.76, .060, .070)], 2.1)
    for name, side in (("leg_l", 1), ("leg_r", -1)):
        put = Put(s, name)
        put(shaft.sheet(-178, 178, [-.50, -.60, -.75], .010, .012, 15)[0], look["boot"])
        put(shaft.sheet(-178, 178, [-.485, -.510], .018, .014, 15)[0], look["trim"] if form > 1 else "6B4C34")
        for i in range(3):
            p, n = shaft.around(side * 90, -.56 - .06 * i, .014)
            put(vm.slab(pip(0, .016), .008, 0), look["trim"], k.place(p, n), flat_=True)
        put(vm.moved(k.gear(.034, .018, 8, .008), rot(y=90)), look["trim"], tr(0, -.850, -.135)) if form > 1 else None
        put(k.sweep([(-.052, -.850, -.02), (-.040, -.850, -.090), (0, -.850, -.112), (.040, -.850, -.090), (.052, -.850, -.02)], (0, 1, 0), k.chamfered(.014, .008, .002)), look["trim"], flat_=True)


def loot(s):
    """The money sack: tied at the neck, a few coins working loose."""
    put = Put(s, "_sack")
    m = tr(.03, -.17, -.105) @ rot(z=-10)
    put(vm.loft([(-.150, .060, .050, 2.2), (-.120, .125, .095, 2.2), (-.030, .150, .110, 2.2), (.070, .115, .085, 2.2), (.125, .045, .036, 2.0), (.150, .036, .030, 2.0), (.195, .068, .052, 2.0)], 16, cap0=.4, cap1=.1), fade("8E7446", "CDB07A", -.15, .15), m)
    put(vm.torus(.042, .010, 12, 5), "4A3426", m @ tr(0, .138, 0))
    put(vm.moved(vm.torus(.052, .009, 18, 4), rot(x=90)), "4A3426", m @ tr(.0, -.030, -.110))
    put(vm.slab(pip(0, .026), .014, 0), "4A3426", m @ tr(0, -.030, -.112), flat_=True)
    put(k.block(.075, .060, .010, .002), "B0965F", m @ tr(.085, .040, -.078) @ rot(y=-34, z=12), flat_=True)
    for x, y, z, a in ((.035, .205, 0, 30), (-.030, .210, .010, 70), (.0, .222, -.020, 10)):
        put(vm.cylinder(.026, .026, .008, 12), GOLD, m @ tr(x, y, z) @ rot(x=60, y=a))
    strap = [Vector(p) for p in ((.02, -.045, -.085), (.075, .100, -.020), (.080, .185, .115), (.040, .120, .270), (-.02, -.02, .310))]
    put(vm.ribbon(curve(strap, 3), [Vector((.5, .5, d)) for d in [lerp(-1, 1, i / 12) for i in range(13)]], .034, .010), "6B4C34")


def hand_of_cards(s, form):
    put = Put(s, "_cards")
    for i in range(5):
        a = 34 - 17 * i
        card(put, rot(y=-18) @ rot(z=a) @ tr(0, .135, .008 * i), .150, (2, 1, 0, 2, 1)[i], True, form == 3)


def build(b, form):
    s = Skin(b, __file__, form)
    look = LOOKS[form]
    keep = {0, 1, 10, 39, 40, 66, 69, 71, 72, 73, 93, 97, 101, 103, 104, 158, 161, 163, 164, 165, 184, 188, 192, 194, 195, 239, 240, 241, 242}
    s.body(drop=[i for i in range(290) if i not in keep], change=repaint({
        (0, 1): look["legs"], 10: look["shirt"], 40: look["boot"], 66: look["legs"], 158: look["legs"], 69: look["legs"], 161: look["legs"],
        (71, 71): look["boot"], 163: look["boot"], 72: "2A211B", 164: "2A211B", 73: look["boot"], 165: look["boot"],
        93: look["shirt"], 184: look["shirt"], (101, 104): look["glove"], 192: look["glove"], (194, 195): look["glove"], 239: INKY, 240: "26272F", 242: "26272F"}))
    hat(s, form)
    bandana(s, form)
    coat(s, form)
    limbs(s, form)
    guns(s, form)
    if form == 1:
        loot(s)
    else:
        hand_of_cards(s, form)
