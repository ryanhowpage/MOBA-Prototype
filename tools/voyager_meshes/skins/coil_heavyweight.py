"""Heavyweight (Flagship): Coil, from the back street gym to the title.

Form 1, Gym Fighter: a gray hoodie with its sleeves cut off, mustard trunks,
worn leather gloves held together with tape, a head guard, a towel round the
neck and a skipping rope on the hip.
Form 2, Contender: a teal satin robe with gold trim, big glossy gloves with
white cuffs, laced boots and a champion's belt that glows.
Form 3, Champion: a body of polished copper wound with wire, copper gloves, the
winged belt, and a ring of three live ropes on four posts round him.
"""

import math

import vm
from skinkit import Skin
from skins import _court as court
from skins import _loud as loud
from skins import _silk as silk
from skins._loud import blend, fade, put, ramp, rgb
from vm import Matrix, Vector, lerp, rot, smoothstep, tr
from voyagers import o6kit as k

GRAY, ASH, COAL, MUSTARD, OCHRE = "8A8F9C", "B9BECA", "33363F", "E8AE2C", "A8741A"
LEATHER, TAN, TAPE = "7A3F22", "B4683A", "F4EEDF"
TEAL, SEA, MINT, GOLD, PALE = "0E7C8A", "075060", "4FD0D6", "E2A62C", "FFE9A8"
COPPER, EMBER, ROSE = "D9773A", "8A3E1A", "FFC08A"
LIVE = "glow:9FE0FF"

CHEST = list(range(5, 25))
BACK = list(range(39, 74))
CLOTHS = list(range(74, 95))
LEGS = [96, 97, 98, 99, 100, 101, 102, 103, 104, 105, 106, 107, 110, 111] + list(range(114, 123)) + [125, 126, 128, 129]
FISTS = list(range(152, 176)) + list(range(230, 253))
CAGES = list(range(133, 136)) + list(range(137, 152)) + list(range(211, 214)) + list(range(215, 230))
CLIPS = [i for a in (176, 181, 186, 253, 258, 263) for i in range(a + 1, a + 5)]
PADS = list(range(196, 208)) + list(range(272, 285)) + list(range(191, 196)) + list(range(268, 272))
BUCKLE = list(range(28, 33)) + list(range(35, 39))


def build(b, form=1):
    s = Skin(b, __file__, form)
    (fighter, contender, champion)[form - 1](b, s)
    court.slim(b, (.95, .90, .78)[form - 1], 60, ("team",))


def outfit(s, drop, suit, hull, paint2, wrap, steel, dark, kind=None):
    s.body(drop=drop, change=loud.Paints(
        {"4F4257": suit, "3B3C42": dark, "B9B5AB": steel, "9A5C86": wrap, "5E3752": wrap, "E9E0CC": TAPE, "1A191E": "17181E", "2A2630": "2A2630", "2C1B34": "141420", "8D7BA0": "FFFFFF", "D8D2C4": steel, "C9C4B8": steel},
        named={"hull": hull, "paint2": paint2}, kind=kind))


def glove(s, q, r, skin, shine, cuff, trim, lace=TAPE, kind="+ink", seam=None):
    """A boxing glove on the hand: a mitt, a thumb and a padded cuff."""
    pen = s.on("hand_l" if q > 0 else "hand_r")
    body = lambda co: blend(rgb(skin), rgb(shine), smoothstep(-.28, .02, co[1]) * .55 + smoothstep(.02, r * 1.1, co[2]) * .45)
    mitt = vm.ellipsoid(r * 1.02, r * 1.06, r * .96, 20, 12)
    # Flat over the knuckles, narrow at the wrist.
    vm.deform(mitt, lambda v: Vector((v.x * lerp(1, .78, smoothstep(0, r, v.y)), max(v.y, -r * .84), v.z * lerp(1.04, .74, smoothstep(0, r, v.y)) + r * .10 * smoothstep(0, -r, v.y))))
    put(pen, mitt, body, tr(0, -.125, .015), kind)
    thumb = vm.ellipsoid(r * .36, r * .62, r * .38, 12, 7)
    put(pen, thumb, body, tr(-q * r * .72, -.115, r * .70) @ rot(x=-22, z=-q * 16), kind)
    put(pen, vm.lathe([(r * .66, -.045), (r * .80, -.030), (r * .83, .055), (r * .74, .072)], 18), cuff, kind=kind)
    for y in (-.032, .058):
        put(pen, vm.torus(r * .82, .010, 18, 5), trim, tr(0, y, 0), kind)
    if seam:
        pen.add(vm.moved(vm.torus(r * 1.0, .0075, 24, 4), tr(0, -.125, .020) @ rot(z=90)), seam)
    if lace:
        for i in range(3):
            for a in (-1, 1):
                put(pen, k.bar(r * .62, .011, .010), lace, tr(q * r * .02, -.012 + .026 * i, -r * .80) @ rot(z=a * 20), "", True)
    return pen


def bolt(pen, m, h, role):
    """A lit bolt on the back of the glove: his own coil light."""
    pts = [(.10, .5), (-.30, -.06), (-.04, -.06), (-.16, -.5), (.30, .10), (.03, .10), (.22, .5)]
    pen.add(vm.moved(vm.slab([(x * h, y * h) for x, y in pts], .012, 0), m), role, flat=True)


def trunks(s, high, low, stripe, hem=-.36, flare=.185):
    """Boxer's trunks: a wide band and two flared legs with a side stripe."""
    for q, name in ((1, "leg_l"), (-1, "leg_r")):
        pen = s.on(name)
        n = 20
        g = []
        for i in range(n + 1):
            a = 2 * math.pi * i / n
            f = 1 + .045 * math.cos(6 * a)
            g.append([Vector((math.sin(a) * r * (1 + (f - 1) * t), y, math.cos(a) * r * 1.05 * (1 + (f - 1) * t))) for t, y, r in ((0, .060, .118), (.3, -.06, .142), (.7, -.22, .165), (1, hem, flare))])
        out, lining = k.shell(g, .010)

        def color(co, q=q):
            a = math.atan2(co[0] * q, co[2])
            if abs(a - math.pi / 2) < .34:
                return rgb(stripe)
            return blend(rgb(low), rgb(high), smoothstep(hem, .05, co[1]) * .7 + .3 * abs(math.sin(a * 3)))
        put(pen, out, color)
        put(pen, lining, low, kind="")
        put(pen, vm.tube([row[-1] for row in g], .009, 5), stripe)
    hip = s.on("torso")
    put(hip, vm.band(-.085, .062, .262, .195, 2.3, .03, 26), fade([low, high], -.09, .06))


def boots(s, color, high, lace, sole=None, top=-.50):
    """A laced boot shaft over his own boot."""
    for name in ("leg_l", "leg_r"):
        pen = s.on(name)
        put(pen, vm.lathe([(.098, top), (.108, top - .02), (.098, -.66), (.108, -.76)], 16), fade([color, high], -.76, top), tr(0, 0, .012))
        put(pen, vm.torus(.106, .012, 16, 5), lace, tr(0, top - .008, .012))
        for i in range(4):
            for a in (-1, 1):
                put(pen, k.bar(.085, .010, .010), lace, tr(0, -.58 - .045 * i, .124 + .004 * i) @ rot(z=a * 22), "", True)
        if sole:
            put(pen, k.block(.225, .034, .335, .010), sole, tr(0, -.862, .040), "+ink", True)


def shoulder_light(s, r=.128, y=-.075):
    for name in ("arm_l", "arm_r"):
        s.band(name, (0, y, 0), r, thick=.014)


# ------------------------------------------------------------------ Gym Fighter

def fighter(b, s):
    fleece = lambda w: blend(rgb(GRAY), rgb(ASH), .5 + .28 * math.sin(w.x * 55 + w.y * 23) + (w.y - 1.1) * .5)
    outfit(s, CHEST + BACK + CLOTHS + LEGS + FISTS + CAGES + CLIPS + PADS + BUCKLE + [2, 3, 4, 33, 34, 295],
           lambda w: rgb(COAL) if w.y < .92 or abs(w.x) > .33 else fleece(w), lambda w: rgb(LEATHER), lambda w: rgb(TAN), "2C2F38", "C9CEDA", "2A2C34")
    pen = s.on("torso")
    # The hoodie: a zip, two cords, a pouch, ribbed hem, frayed arm holes.
    put(pen, k.bar(.012, .46, .012), "E8ECF4", tr(0, .42, .204), "+metal", True)
    for q in (-1, 1):
        put(pen, vm.tube([(q * .055, .665, .165), (q * .062, .58, .205), (q * .058, .47, .222)], .0085, 5), TAPE)
        put(pen, vm.ellipsoid(.012, .022, .012, 6, 4), TAPE, tr(q * .058, .455, .222))
        pocket = [(q * .02, .205), (q * .20, .205), (q * .20, .255), (q * .145, .345), (q * .02, .345)]
        put(pen, k.plate(pocket if q > 0 else pocket[::-1], .022, .004), fade([GRAY, ASH], .2, .36), tr(0, 0, .200) @ rot(y=q * 4), "+ink", True)
        arm = s.on("arm_l" if q > 0 else "arm_r")
        put(arm, vm.lathe([(.108, .125), (.140, .085), (.150, .01), (.142, -.040)], 18), fade([GRAY, ASH], -.05, .12), tr(-q * .012, .015, 0) @ rot(z=q * 8))
        for i in range(12):
            a = 30 * i
            put(arm, k.shard([(-.022, 0, 0), (.022, 0, 0), (.004, -.040, 0), (0, 0, .008)], .001), ASH, tr(-q * .008, -.020, 0) @ rot(y=a) @ tr(0, 0, .138), "", True)
        # The forearm: tape from the elbow to the glove.
        hand = s.on("hand_l" if q > 0 else "hand_r")
        put(hand, vm.lathe([(.088, .06), (.100, .12), (.102, .24), (.092, .36), (.086, .41)], 14), "4A3A3E")
        for i in range(5):
            put(hand, vm.moved(vm.torus(.101, .013, 16, 4, .55), tr(0, .10 + .058 * i, 0) @ rot(x=9 * (-1) ** i, z=6)), blend(rgb(TAPE), rgb("CFC4AE"), .2 * (i % 3)))
        g = glove(s, q, .150, LEATHER, "C67E48", TAN, "4E2614", lace=None)
        # Tape round the mitt, one end loose.
        for y, a, c in ((-.075, 10, TAPE), (-.120, -12, "E4DAC4"), (-.165, 5, TAPE)):
            put(g, vm.moved(vm.torus(.152, .015, 20, 4, .5), tr(0, y, .017) @ rot(z=a, x=a * .6) @ vm.scl(.985, 1, .97)), c)
        put(g, silk.streamer([(q * .150, -.10, -.03), (q * .172, -.15, -.05), (q * .165, -.22, -.075), (q * .180, -.27, -.07)], (0, .2, 1), [.026, .030, .028, .016], .006), TAPE)
        bolt(g, tr(0, -.10, .172), .105, "var:_coil_mat")
    # Head guard: thick brown pads over the brow, cheeks and crown.
    head = s.on("head")
    put(head, vm.lathe([(.176, .060), (.184, .080), (.170, .125), (.125, .168), (.060, .190), (0, .195)], 20), fade([LEATHER, TAN], .05, .19), tr(0, 0, -.008))
    put(head, vm.tube([(math.sin(math.radians(a)) * .186, .078, math.cos(math.radians(a)) * .186 - .008) for a in range(-180, 181, 18)], .020, 7), TAN)
    for a in (-1, 0, 1):
        put(head, k.sweep([(a * .062 * (1 + .1 * math.cos(u)), .010 + .192 * math.cos(u) - abs(a) * .016, math.sin(u) * .184 - .008) for u in [lerp(-1.15, 1.15, i / 10) for i in range(11)]], (1, 0, 0), k.chamfered(.026, .016, .005)), "4E2614")
    for q in (-1, 1):
        put(head, vm.ellipsoid(.045, .085, .070, 12, 7), fade([LEATHER, "C67E48"], -.1, .1), tr(q * .160, -.060, .075) @ rot(y=q * 24))
        put(head, vm.lathe([(.050, 0), (.050, .020), (.026, .030), (.020, .018)], 12), "4E2614", tr(q * .175, .0, -.03) @ rot(z=-q * 90))
    # The towel hangs over both shoulders; the hood lies on the back.
    towel(s)
    robe = s.on("_robe")
    hood = vm.ellipsoid(.195, .115, .105, 18, 9)
    put(robe, hood, fade([GRAY, ASH], -.1, .1), tr(0, .055, -.030) @ rot(x=-18))
    put(robe, vm.moved(vm.torus(.120, .026, 20, 6), tr(0, .100, .005) @ rot(x=-24) @ vm.scl(1.15, 1, .72)), ASH)
    # On the back a pair of old gloves hangs by its laces, over the team's light.
    s.light("torso", (0, .30, -.213), .30, high=.075)
    for q in (-1, 1):
        put(robe, vm.tube([(q * .02, .02, -.125), (q * .050, -.09, -.130), (q * .075, -.15, -.110)], .006, 4), TAPE)
        put(robe, vm.ellipsoid(.052, .070, .050, 12, 7), fade(["5A2A16", "A85A30"], -.26, -.12), tr(q * .080, -.195, -.105))
        put(robe, vm.lathe([(.034, 0), (.038, .045)], 10), TAN, tr(q * .078, -.150, -.105))
    trunks(s, MUSTARD, OCHRE, "FFF6E0")
    boots(s, "2A2C36", "4A4E5E", TAPE, "E8E2D2")
    flap = s.on("_flap")
    put(flap, silk.badge([(-.055, 0), (.055, 0), (.062, -.16), (-.062, -.16)], .012), TAPE, tr(0, -.02, -.035) @ rot(y=180), "+ink", True)
    put(flap, k.bar(.10, .016, .006), "3E78C8", tr(0, -.145, -.044), "", True)
    cord = s.on("_tails")
    for q in (-1, 1):
        put(cord, vm.tube([(q * .012, .02, .01), (q * .035, -.05, .02), (q * .028, -.13, .012)], .0085, 5), TAPE)
    rope_ = s.on("_chain")
    for i in range(3):
        a = [2 * math.pi * j / 18 for j in range(18)]
        put(rope_, vm.tube([(-.03 + .012 * i, -.14 + (.115 - .012 * i) * math.cos(t), (.062 + .006 * i) * math.sin(t)) for t in a + a[:1]], .010, 5), ("E8AE2C", "F6D070", "D08A1E")[i])
    for z in (-.035, .040):
        put(rope_, vm.lathe([(.016, 0), (.019, .02), (.015, .10), (.018, .12)], 9), "3E78C8", tr(-.02, -.345, z) @ rot(x=8 if z > 0 else -8))
    shoulder_light(s, .150, -.048)


def towel(s):
    pen = s.on("torso")
    pts = []
    for i in range(17):
        a = math.radians(lerp(-150, 150, i / 16))
        pts.append((-math.sin(a) * .205, .735 + .030 * math.cos(a), -math.cos(a) * .165 + .005))
    put(pen, k.sweep(pts, (0, 1, 0), k.chamfered(.085, .040, .012)), lambda co: blend(rgb("DAD6CC"), rgb("FFFFFF"), .5 + .5 * math.sin(co[0] * 90 + co[2] * 70)))
    for q, name in ((1, "_towel_l"), (-1, "_towel_r")):
        end = s.on(name)
        at = lambda u, v, q=q: Vector((q * (.010 + .012 * u) + (v - .5) * .125, .070 - .40 * u, .092 + .035 * math.sin(u * 2.2) + .008 * math.sin(v * 9)))
        out, lining = loud.ribbon(at, 8, 4, .022)
        put(end, out, lambda co: rgb("3E78C8") if -.285 < co[1] < -.262 or -.245 < co[1] < -.222 else blend(rgb("DAD6CC"), rgb("FFFFFF"), .5 + .5 * math.sin(co[1] * 110)))
        put(end, lining, "E4E0D6", kind="")


# ------------------------------------------------------------------ Contender

def contender(b, s):
    satin = lambda w: blend(rgb(SEA), rgb(MINT), .30 + .30 * math.sin(w.x * 24 + w.y * 13) ** 2)
    outfit(s, CHEST + BACK + CLOTHS + LEGS + FISTS + CAGES + CLIPS + PADS + BUCKLE + [2, 3, 4, 33, 34, 295],
           lambda w: rgb("2B3140") if w.y > .5 or w.y < .3 else rgb("F6FAFF"), lambda w: rgb(TEAL), lambda w: rgb(GOLD), SEA, "F0F4FA", "1E2430")
    pen = s.on("torso")
    # A bare chest plate of padding shows between the robe's gold edges.
    for i, y in enumerate((.52, .415, .33)):
        for q in (-1, 1):
            put(pen, vm.ellipsoid(.080 - .010 * i, .050 - .006 * i, .030, 12, 6), fade(["3A4358", "6E7C9C"], y - .05, y + .05), tr(q * (.078 - .010 * i), y, .185 - .010 * i) @ rot(y=q * 14))
    robe = s.on("_robe")
    at = loud.cloth(robe, .100, -.70, .26, .37, .035, .20, fade([SEA, TEAL, MINT], -.72, .10), trim=GOLD, side=-1, n=18, rows=8, wave=.026, folds=5, curve=.05, fringe=False, lining_c=PALE)
    robe.add(vm.ribbon([at(u, .74) + Vector((0, 0, -.018)) for u in [lerp(-.9, .9, i / 20) for i in range(21)]], [Vector((0, .1, -1))] * 21, .046, .012), "team")
    # A gold glove and bolt on his back.
    m = tr(0, -.24, -.125) @ rot(y=180) @ rot(x=-9)
    put(robe, vm.moved(vm.torus(.125, .010, 26, 5), rot(x=90)), GOLD, m, "+metal+ink")
    pts = [(.10, .5), (-.30, -.06), (-.04, -.06), (-.16, -.5), (.30, .10), (.03, .10), (.22, .5)]
    put(robe, vm.slab([(x * .22, y * .22) for x, y in pts], .012, 0), PALE, m, "+metal+ink", True)
    # The hood, thrown back.
    put(robe, vm.ellipsoid(.225, .125, .110, 18, 9), fade([SEA, TEAL], -.1, .1), tr(0, .070, -.035) @ rot(x=-18))
    put(robe, vm.moved(vm.torus(.135, .024, 22, 6), tr(0, .125, .008) @ rot(x=-24) @ vm.scl(1.2, 1, .75)), GOLD, kind="+metal+ink")
    for q, name in ((1, "_towel_l"), (-1, "_towel_r")):
        end = s.on(name)

        def front(u, v, q=q):
            return Vector((q * (.030 + .055 * v + .055 * u + (v - .5) * .06 * u), .075 - .88 * u, .078 + .055 * math.sin(min(u * 2.4, 1.6)) + .035 * u - .085 * v * v + .010 * math.sin(v * 8 + u * 3) * u))
        out, lining = loud.ribbon(front, 12, 5, .014)
        put(end, out, fade([SEA, TEAL, MINT], -.8, .08))
        put(end, lining, TEAL, kind="")
        for v, w in ((0, .040), (1, .014)):
            put(end, k.sweep([front(i / 12, v) for i in range(13)], (1, 0, 0), k.chamfered(w, .022, .005)), GOLD, kind="+metal+ink")
        put(end, k.sweep([front(1, i / 5) for i in range(6)], (0, 1, 0), k.chamfered(.040, .022, .005)), GOLD, kind="+metal+ink")
        # Wide robe sleeve, short of the elbow.
        arm = s.on("arm_l" if q > 0 else "arm_r")
        put(arm, vm.lathe([(.105, .135), (.150, .090), (.165, .0), (.178, -.105)], 20), fade([TEAL, MINT, TEAL], -.10, .13), tr(-q * .008, .010, 0) @ rot(z=q * 7))
        put(arm, vm.moved(vm.torus(.178, .015, 22, 5), tr(-q * .008, .010, 0) @ rot(z=q * 7) @ tr(0, -.105, 0)), GOLD, kind="+metal+ink")
        hand = s.on("hand_l" if q > 0 else "hand_r")
        put(hand, vm.lathe([(.090, .06), (.104, .14), (.104, .26), (.090, .41)], 14), "F6FAFF")
        g = glove(s, q, .178, "B25A0A", "FFC04A", "FFFFFF", TEAL, lace="1E2430")
        bolt(g, tr(0, -.10, .200), .125, "var:_coil_mat")
    head = s.on("head")
    put(head, vm.band(.070, .115, .160, .168, 2.2, .022, 24, cz=-.005), GOLD, kind="+metal+ink")
    for q in (-1, 1):
        for i in range(3):
            put(head, silk.streamer([(q * .165, .10 - .012 * i, -.09), (q * (.19 + .02 * i), .085, -.17), (q * (.17 + .03 * i), .02 - .04 * i, -.24), (q * (.20 + .03 * i), -.05 - .05 * i, -.27)], (0, 1, 0), [.03, .036, .034, .010], .007), (MINT, TEAL, PALE)[i])
    trunks(s, "FFFFFF", "CFE4EA", TEAL, -.38, .195)
    boots(s, "E4EEF4", "FFFFFF", GOLD, TEAL, -.46)
    belt(s, 1.0)
    chain = s.on("_chain")
    put(chain, silk.streamer([(-.03, 0, 0), (-.035, -.08, .012), (-.03, -.16, .008)], (0, 0, 1), [.036, .036, .036], .006), TEAL)
    put(chain, vm.moved(vm.lathe([(.040, -.006), (.044, 0), (.040, .006)], 16), tr(-.032, -.205, .008) @ rot(z=90)), GOLD, kind="+metal+ink")
    tails = s.on("_tails")
    for q in (-1, 1):
        silk.tassel(tails, (q * .030, -.02, .015), .13, .016, PALE, GOLD + "m", 7)
    flap = s.on("_flap")
    s.on("_flap")
    put(flap, k.bar(.20, .030, .014), GOLD, tr(0, .01, -.030), "+metal", True)
    for name in ("leg_l", "leg_r"):
        s.on(name)
    for name in ("arm_l", "arm_r"):
        s.band(name, (0, -.128, 0), .172, thick=.013)


def belt(s, big, wings=False):
    """The champion's belt: an oval plate that glows, two side plates, a strap."""
    strap = s.on("hips")
    put(strap, vm.band(.030, .066, .302, .222, 2.3, .016, 28), "3A2412")
    put(strap, vm.band(.140, .168, .300, .220, 2.3, .016, 28), "3A2412")
    pen = s.on("_belt")
    m = tr(0, .0, .040)
    put(pen, vm.moved(vm.lathe([(.150, -.012), (.158, 0), (.146, .014), (.120, .018), (.112, .010)], 28, True, True), rot(x=90) @ vm.scl(big, 1, .74 * big)), fade(["B9781A", PALE], -.1, .1), m, "+metal+ink")
    pen.add(vm.moved(vm.lathe([(.108, .010), (.090, .024), (0, .032)], 24, False, False), m @ rot(x=90) @ vm.scl(big, 1, .74 * big)), "glow:FFC860")
    bolt(pen, m @ tr(0, 0, .038), .135, LIVE)
    for i in range(16):
        a = 2 * math.pi * i / 16
        put(pen, vm.ellipsoid(.011, .011, .009, 6, 4), "FFFFFF", m @ tr(.133 * big * math.cos(a), .098 * big * math.sin(a), .022), "+bright")
    for i in range(5):
        put(pen, silk.ray(.060 - .010 * abs(i - 2), .030, .016, w=.002), PALE, m @ tr((i - 2) * .036 * big, (.108 - .008 * abs(i - 2) ** 1.6) * big, .004) @ rot(z=-(i - 2) * 11), "+metal+ink", True)
    for q in (-1, 1):
        t = tr(q * .205, .0, -.030) @ rot(y=q * 52)
        put(pen, k.block(.090, .120, .020, .008), GOLD, t, "+metal+ink", True)
        pen.add(vm.moved(k.block(.052, .076, .014, .004), t @ tr(0, 0, .010)), "glow:FFC860", flat=True)
        if wings:
            for i in range(4):
                put(pen, silk.ray(.20 - .030 * i, .040, .016, w=.002), fade([GOLD, PALE], 0, .2), tr(q * .120, .020 - .022 * i, .030) @ rot(y=q * 24) @ rot(z=-q * (58 + 13 * i)), "+metal+ink", True)


# ------------------------------------------------------------------ Champion

def champion(b, s):
    metal = lambda w: ramp([EMBER, COPPER, "F29A5A", ROSE], smoothstep(.0, 1.75, w.y) + .05 * math.sin(w.y * 46))
    shine = lambda w: ramp(["B4571F", "FFB070"], smoothstep(.1, 1.7, w.y))
    drop = CHEST + CLOTHS + LEGS + FISTS + PADS + BUCKLE + [140, 143, 146, 149, 218, 221, 224, 227, 39] + list(range(60, 74))
    outfit(s, drop, metal, shine, lambda w: rgb(GOLD), EMBER, "FFD9A0", "4A2412")
    pen = s.on("torso")
    # Windings of bright wire on the chest, round a live heart.
    for y, rx, rz in ((.60, .252, .205), (.545, .262, .208), (.40, .262, .200), (.345, .252, .192), (.29, .240, .184)):
        put(pen, vm.torus(1.0, .012 / rx, 30, 5), "FFD9A0", tr(0, y, 0) @ vm.scl(rx + .012, rx, rz + .012), "+metal+ink")
    m = tr(0, .475, .200)
    put(pen, vm.moved(vm.lathe([(.090, 0), (.094, .014), (.076, .030), (.066, .016)], 20, True, False), m @ rot(x=90)), GOLD, kind="+metal+ink")
    pen.add(vm.moved(vm.ellipsoid(.064, .064, .026, 14, 7), m @ tr(0, 0, .014)), LIVE)
    # The plate between his two coil towers, with the team's light across it.
    put(pen, k.block(.30, .36, .075, .020), fade([EMBER, COPPER], .3, .7), tr(0, .52, -.225), "+metal+ink", True)
    s.light("torso", (0, .585, -.268), .26, high=.060)
    bolt(pen, tr(0, .44, -.268) @ rot(y=180), .15, LIVE)
    for q in (-1, 1):
        # Shoulders: domes wound with wire, a live ring under them.
        arm = s.on("arm_l" if q > 0 else "arm_r")
        t = tr(q * .035, .045, 0) @ rot(z=-q * 24)
        put(arm, vm.ellipsoid(.150, .105, .170, 18, 8), fade([COPPER, ROSE], -.1, .1), t, "+metal+ink")
        for i in range(4):
            r = math.sqrt(1 - (.03 + .026 * i) ** 2 / .105 ** 2) if .03 + .026 * i < .104 else 0
            put(arm, vm.moved(vm.torus(1, .07, 22, 4), t @ tr(0, .012 + .026 * i, 0) @ vm.scl(.153 * math.sqrt(max(1 - ((.012 + .026 * i) / .105) ** 2, .02)), .12, .173 * math.sqrt(max(1 - ((.012 + .026 * i) / .105) ** 2, .02)))), "FFD9A0", kind="+metal")
        arm.add(vm.moved(vm.torus(1, .085, 24, 5), t @ tr(0, -.030, 0) @ vm.scl(.152, .14, .172)), "team")
        g = glove(s, q, .172, "A34A18", "FFB878", GOLD, "FFD9A0", lace=None, kind="+metal+ink", seam=LIVE)
        bolt(g, tr(0, -.10, .194), .130, "var:_coil_mat")
        for i in range(4):
            put(g, vm.torus(.150, .009, 20, 4), "FFD9A0", tr(0, -.012 + .021 * i, 0), "+metal")
    # A laurel of copper leaves round the helmet.
    head = s.on("head")
    for q in (-1, 1):
        for i in range(8):
            a = math.radians(26 + 17 * i)
            p = Vector((q * math.sin(a) * .188, .095 + .035 * math.sin(i * .5), math.cos(a) * .192))
            put(head, silk.blade([(0, -.012), (.020, .024), (0, .078), (-.020, .024)], .005, -.002, (0, .02, .012)), (GOLD, PALE)[i % 2], k.place(p, Vector((p.x, .5 * .18, p.z))) @ rot(z=-q * (52 - 3 * i)), "+metal+ink", True)
    trunks(s, COPPER, EMBER, GOLD, -.30, .175)
    for name in ("leg_l", "leg_r"):
        leg = s.on(name)
        for i in range(6):
            put(leg, vm.torus(.110 - .002 * i, .011, 18, 5), ("FFD9A0", COPPER)[i % 2], tr(0, -.50 - .034 * i, .006), "+metal+ink")
        put(leg, silk.blade([(-.055, 0), (0, -.05), (.055, 0), (.046, .085), (0, .115), (-.046, .085)], .016, -.012, (0, .02, .036)), GOLD, tr(0, -.435, .108), "+metal+ink", True)
    belt(s, 1.12, True)
    flap = s.on("_flap")
    for i in range(5):
        put(flap, silk.blade([(-.030, 0), (.030, 0), (.034, -.20 - .03 * (i % 2)), (0, -.27 - .03 * (i % 2)), (-.034, -.20 - .03 * (i % 2))], .006, -.004, (0, -.1, .014)), (GOLD, COPPER)[i % 2], tr((i - 2) * .066, 0, -.030 + .004 * abs(i - 2) ** 2) @ rot(y=180) @ rot(x=-6), "+metal+ink", True)
    ring(s)


def ring(s):
    """Four short posts and three live ropes that hang in the air round him."""
    half = .56
    posts = s.on("_posts")
    for i in range(4):
        x, z = half * (1 if i in (0, 3) else -1), half * (1 if i < 2 else -1)
        m = tr(x, 0, z) @ rot(y=45)
        put(posts, vm.lathe([(.0, -.330), (.024, -.290), (.030, -.250), (.030, .220), (.040, .230), (.040, .255), (0, .275)], 10), fade([EMBER, COPPER, ROSE], -.3, .27), m, "+metal+ink")
        posts.add(vm.moved(k.block(.074, .150, .074, .012), m @ tr(0, -.065, 0)), "team", flat=True)
        put(posts, vm.torus(.034, .010, 12, 5), GOLD, m @ tr(0, .030, 0), "+metal")
        posts.add(vm.moved(vm.ellipsoid(.032, .040, .032, 10, 6), m @ tr(0, .300, 0)), LIVE)
    for i in range(3):
        pen = s.on("_ropes[%d]" % i)
        pts = []
        for c in range(4):
            a, d = [(1, 1), (-1, 1), (-1, -1), (1, -1)][c], [(-1, 1), (-1, -1), (1, -1), (1, 1)][c]
            for j in range(9):
                t = j / 9
                sag = 4 * t * (1 - t)
                x, z = lerp(a[0], d[0], t) * half, lerp(a[1], d[1], t) * half
                f = 1 - .075 * sag
                pts.append(Vector((x * (f if abs(a[0] + d[0]) > 1 else 1), -.022 * sag, z * (f if abs(a[1] + d[1]) > 1 else 1))))
        put(pen, loud.rope(pts, .0135, 44, 6, 2, close=True), (COPPER, ROSE, COPPER)[i], kind="+metal")
        coil = []
        for j in range(4 * 36):
            t = j / 36
            c, u = int(t / 1) % 4, t % 1
            p, q_ = pts[int(u * 9) + c * 9], pts[(int(u * 9) + 1 + c * 9) % 36]
            p = p.lerp(q_, (u * 9) % 1)
            w = 2 * math.pi * j / 6
            coil.append(p + Vector((math.cos(w) * .5 * .024, math.sin(w) * .024, math.cos(w) * .5 * .024)))
        pen.add(vm.tube(coil + coil[:1], .0045, 3), LIVE)
