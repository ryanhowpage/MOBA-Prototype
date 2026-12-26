"""Last Trumpet (Flagship): Klaxon, from the school band to the end of days.

Form 1, School Bugle: a navy blazer over a white shirt and a burgundy tie, gray
shorts, long striped socks, a band cap, a school bag with a flask, a lunch box,
and two dented bugles held together with tape.
Form 2, Herald: a tabard in violet and gold quarters, a plumed helm, and six
brass horns with banners round the shoulders.
Form 3, Trumpet Angel: gold from head to foot in a white robe, with folded
golden wings, six great trumpets, and three rings of sound behind its head.
"""

import math

import vm
from skinkit import Skin
from skins import _court as court
from skins import _loud as loud
from skins import _night_wings as nw
from skins import _silk as silk
from skins._loud import blend, fade, put, ramp, rgb
from vm import Matrix, Vector, lerp, rot, smoothstep, tr
from voyagers import o6kit as k

NAVY, DEEP, BURGUNDY, GRAY, CREAM = "24356E", "151F45", "8E1F3E", "8C93A4", "FFF6E2"
GOLD, PALE, BRASS, DULL = "DDA42E", "FFE9A8", "C98F2E", "8A5E1E"
VIOLET, PLUM, WHITE, YOLK = "5B2FB0", "2F1766", "FFFFFF", "F0B832"
HORN = Vector((0, .12, .10))                 # where a bell's pivot is on its horn
GONE = list(range(7, 17)) + list(range(23, 32)) + list(range(48, 108)) + list(range(119, 131)) + list(range(169, 174)) + list(range(212, 216)) + list(range(250, 262)) + [133, 176, 224, 241]


def build(b, form=1):
    s = Skin(b, __file__, form)
    (bugler, herald, angel)[form - 1](b, s)
    court.slim(b, (.95, .80, .69)[form - 1], 60, ("team",))


def outfit(s, hull, paint2, dark, mid, black, steel, brass, kind=None):
    s.body(drop=GONE, change=loud.Paints(
        {"2E3036": dark, "5F646E": mid, "1B1C20": black, "A4A9B2": steel, "C2934A": brass, "DCA032": GOLD, "E8E0CC": CREAM, "40444B": black, "A9342A": BURGUNDY},
        named={"hull": hull, "paint2": paint2}, kind=kind))


def plate(pen, pts, z, color, thick=.014, kind="+ink"):
    put(pen, k.plate(pts, thick, .003), color, tr(0, 0, z), kind, True)


def back_light(s, at, wide=.40, high=.07):
    s.light("torso", at, wide, high=high)


# ------------------------------------------------------------------ horns

def horn(s, side, which, tail, mouth, bell, r=.020, low=BRASS, high=PALE, flare=.62, coil=.0, glow=None, inside="5A3410"):
    """One horn: the tube up to the middle on its pivot, the bell on the pivot
    in front of it. `tail` and `mouth` are points in the horn's own space."""
    i = 0 if side < 0 else 1
    pen = s.on("%s[%d]" % (which, i))
    line = silk.smooth([Vector(p) for p in tail] + [HORN], 4)
    put(pen, vm.tube(line, r, 9, [lerp(r * .72, r, j / (len(line) - 1)) for j in range(len(line))]), fade([low, high, low], line[0].z, HORN.z, 2), kind="+metal+ink")
    first, second = line[0], line[1]
    m = k.place(first, first - second)
    put(pen, vm.moved(vm.lathe([(r * .7, 0), (r * .8, .02), (r * 1.7, .045), (r * 1.6, .052), (0, .040)], 9), m @ rot(x=90)), high, kind="+metal")
    if coil:
        pts = [HORN + Vector((0, -coil * (1 - math.cos(a)), -.02 - coil * 1.3 * math.sin(a))) + Vector((.026 * a / 6.3 * -side, 0, 0)) for a in [2 * math.pi * j / 14 for j in range(15)]]
        put(pen, vm.tube(pts, r * .85, 7), fade([low, high], HORN.y - 2 * coil, HORN.y), kind="+metal+ink")
    put(pen, vm.moved(vm.torus(r * 1.15, r * .45, 10, 5), k.place(HORN, line[-1] - line[-2]) @ rot(x=90)), high, kind="+metal")
    front = s.on("_bells[%d]" % ({"_horns": 0, "_horn_up": 2, "_horn_out": 4}[which] + i))
    pts = [Vector(p) - HORN for p in [HORN] + mouth]
    return loud.horn(front, pts, r, bell, low, high, segs=16, per=3, flare=flare, glow=glow, inside=inside)


def banner(pen, at, w, h, colors, trim=GOLD, face=90, tail=.06):
    """A small swallowtail hanging in the plane that `face` turns to."""
    m = tr(*at) @ rot(y=face)
    shape = [(-w / 2, 0), (-w / 2, -h), (0, -h + tail), (w / 2, -h), (w / 2, 0)]
    for z in (1, -1):
        t = m @ (tr(0, 0, .003) if z > 0 else rot(y=180) @ tr(0, 0, .003))
        put(pen, silk.badge(shape, .006), fade(list(colors), -h, 0), t, "+ink", True)
        put(pen, silk.badge([(0, .034), (-.026, 0), (0, -.040), (.026, 0)], .004), trim, t @ tr(0, -h * .42, .006), "+metal", True)
    put(pen, vm.tube([(-w / 2 - .012, .004, 0), (w / 2 + .012, .004, 0)], .008, 5), trim, m, "+metal")


# ------------------------------------------------------------------ School Bugle

def bugler(b, s):
    top, hem, sock = 1.02, .80, .40

    def suit(w):
        if w.y > 1.62 and abs(w.x) < .26:
            return rgb("E9D7B0")                                    # the head: old brass, polished
        if w.y > hem:
            return blend(rgb(DEEP), rgb(NAVY), smoothstep(hem, 1.45, w.y))
        if w.y > .44:
            return blend(rgb("6E7688"), rgb(GRAY), .5 + .5 * math.sin(w.x * 60))
        return rgb(WHITE if .30 < w.y < .335 or .365 < w.y < .40 else BURGUNDY if w.y > .285 else NAVY)
    outfit(s, suit, lambda w: rgb("D8B25C") if w.y > 1.62 and abs(w.x) < .26 else rgb(NAVY) if w.y > .8 else rgb(BURGUNDY), "3A4156", "C9CEDA", "22242E", "D5DAE4", BRASS)
    pen = s.on("torso")
    # Shirt, tie, lapels, buttons, a crest on the pocket.
    plate(pen, [(-.170, .765), (0, .330), (.170, .765)], .312, CREAM)
    plate(pen, [(-.036, .725), (.036, .725), (.026, .670), (-.026, .670)], .334, "A82A4C", .024)
    plate(pen, [(-.026, .672), (.026, .672), (.050, .430), (0, .372), (-.050, .430)], .330, lambda co: rgb(GOLD) if (co[1] * 1.0 + co[0] * .6) % .072 < .016 else rgb(BURGUNDY), .016)
    for q in (-1, 1):
        lap = [(.075, .780), (.205, .770), (.245, .650), (.190, .630), (.225, .595), (.016, .300), (.004, .320)]
        plate(pen, [(q * x, y) for x, y in (lap[::-1] if q > 0 else lap)], .338, "2F4488", .020)
        put(pen, k.sweep([(q * .225, .592, .352), (q * .018, .300, .352)], (0, 0, 1), k.chamfered(.010, .012, .003)), GOLD, None, "+metal", True)
        for y in (.30, .235):
            put(pen, vm.moved(vm.lathe([(.022, 0), (.022, .010), (.012, .016), (0, .016)], 10), tr(q * .105, y, .305) @ rot(x=90)), GOLD, kind="+metal+ink")
        # Epaulettes with a short fringe.
        arm = s.on("arm_l" if q > 0 else "arm_r")
        for i in range(7):
            put(arm, vm.lathe([(.013, 0), (.013, -.045), (.008, -.055)][::-1], 6), PALE, tr(q * .205, .085, lerp(-.12, .12, i / 6)), "+metal")
        put(arm, k.block(.035, .030, .30, .008), GOLD, tr(q * .200, .092, 0), "+metal+ink", True)
        for y in (-.56, -.525):
            put(arm, k.block(.305, .014, .315, .004), GOLD, tr(0, y, 0), "+metal", True)
    crest = [(-.052, .055), (.052, .055), (.052, -.010), (0, -.066), (-.052, -.010)]
    plate(pen, [(x + .300, y + .560) for x, y in crest], .330, GOLD, .014, "+metal+ink")
    plate(pen, [(x * .72 + .300, y * .72 + .560) for x, y in crest], .338, BURGUNDY, .012)
    # Band cap: a flat crown wider than its band, a black peak, a gold cord.
    head = s.on("head")
    put(head, vm.lathe([(.205, .105), (.205, .165), (.262, .235), (.258, .262), (.20, .280), (0, .286)], 20), fade([DEEP, NAVY, "33498F"], .10, .28), rot(x=-4))
    put(head, vm.lathe([(.211, .112), (.211, .150)], 20, False, False), BURGUNDY)
    put(head, vm.torus(.211, .008, 22, 5), GOLD, tr(0, .155, 0), "+metal")
    peak = [[Vector((math.sin(math.radians(a)) * r, .118 - (r - .20) * .55, math.cos(math.radians(a)) * r)) for r in (.200, .250, .300 - .045 * (abs(a) / 62) ** 2)] for a in range(-62, 63, 12)]
    out, lining = k.shell(peak, .012)
    put(head, out, "1B1D28")
    put(head, lining, "0E0F16", kind="")
    put(head, vm.tube([(math.sin(math.radians(a)) * .216, .128 + .010 * math.cos(math.radians(a * 2)), math.cos(math.radians(a)) * .216 + .006) for a in range(-60, 61, 12)], .009, 5), PALE, kind="+metal")
    badge = s.on("_beacon")
    put(badge, vm.moved(vm.lathe([(.050, 0), (.050, .010), (.030, .018), (0, .018)], 14), tr(0, -.004, .226) @ rot(x=78)), GOLD, kind="+metal+ink")
    badge.add(vm.moved(vm.ellipsoid(.026, .026, .012, 10, 6), tr(0, -.002, .246) @ rot(x=-12)), "var:_beacon_mat")
    put(badge, vm.lathe([(.012, .070), (.030, .100), (.036, .150), (.026, .195), (0, .210)], 9), fade([WHITE, "FFE9B0"], .08, .2), tr(0, 0, .150) @ rot(x=6), "+ink")
    # Bugles: short, dented, patched with tape; the right one's lip is cracked.
    for q in (-1, 1):
        mid, end = horn(s, q, "_horns", [(q * .02, .02, -.26), (0, .05, -.10)], [(0, .150, .20), (-q * .02, .175, .33)], .140 if q < 0 else .125, .021, "A8741F", "F2CD74", coil=.075)
        front = s.on("_bells[%d]" % (0 if q < 0 else 1))
        for j in range(2):
            put(front, vm.moved(vm.cylinder(.034 + .004 * j, .036 + .004 * j, .030, 10), tr(-q * .003, .010 + .012 * j, .025 + .040 * j) @ rot(x=78, z=8 * q)), "F4EFE0", kind="+ink")
        if q < 0:
            # The crack: a dark, jagged line from the lip in.
            fr = k.place(mid, end)
            put(front, silk.badge([(-.010, 0), (.010, 0), (.022, .035), (.006, .050), (.016, .085), (-.006, .055), (.004, .036)], .006), "1A0F08", fr @ rot(z=-30) @ tr(0, .058, .004), "", True)
        strap = s.on("_horns[%d]" % (0 if q < 0 else 1))
        put(strap, k.block(.10, .050, .12, .010), DEEP, tr(0, .015, .02), "+ink", True)
    # The school bag, its flask and rolled music, with the team's light on the flap.
    put(pen, k.block(.52, .44, .15, .030), fade(["6E2B1C", "A5492C"], .2, .7), tr(0, .475, -.345), "+ink", True)
    put(pen, k.block(.56, .20, .19, .024), "B85A34", tr(0, .610, -.345), "+ink", True)
    for x in (-.16, .16):
        put(pen, k.block(.040, .34, .014, .004), "5A2114", tr(x, .500, -.443), "+ink", True)
        put(pen, k.block(.058, .044, .016, .004), GOLD, tr(x, .440, -.450), "+metal+ink", True)
        put(pen, vm.tube(silk.smooth([(x * 1.35, .72, -.28), (x * 1.4, .795, -.10), (x * 1.4, .79, .14), (x * 1.38, .66, .325)], 4), .020, 5), "8A3A22", kind="+ink")
    back_light(s, (0, .605, -.455), .24, .060)
    put(pen, vm.lathe([(.050, .26), (.052, .50), (.036, .53), (.036, .57), (0, .57)], 12), fade(["2F6FD0", "7FB4FF"], .26, .5), tr(-.320, 0, -.345), "+ink")
    put(pen, vm.lathe([(.040, .54), (.040, .60), (0, .605)], 12), WHITE, tr(-.320, 0, -.345), "+ink")
    put(pen, vm.tube([(.22, .745, -.30), (-.20, .775, -.36)], .040, 10), CREAM, kind="+ink")
    put(pen, vm.tube([(.03, .757, -.327), (-.03, .762, -.335)], .044, 10), BURGUNDY, kind="+ink")
    # A lunch box swings where the tags were.
    box = s.on("_tags")
    put(box, k.block(.070, .125, .165, .014), fade(["2F6FD0", "6FA8FF"], -.17, -.04), tr(.075, -.120, -.02), "+ink", True)
    put(box, k.block(.076, .012, .171, .003), CREAM, tr(.075, -.085, -.02), "", True)
    put(box, vm.tube([(.075, -.055, -.065), (.075, -.015, -.045), (.075, -.015, .005), (.075, -.055, .025)], .008, 5), "E8ECF4", kind="+metal")
    # Socks have a turned-over top, shoes a lace.
    for name in ("leg_l", "leg_r"):
        leg = s.on(name)
        put(leg, k.block(.325, .050, .325, .012), CREAM, tr(0, -.405, 0), "+ink", True)
        put(leg, k.block(.285, .060, .305, .012), "6E7688", tr(0, -.265, 0), "+ink", True)


# ------------------------------------------------------------------ Herald

def emblem(pen, m, r, color=PALE):
    """A small trumpet over a sunburst."""
    for i in range(12):
        put(pen, silk.ray(r * (1.0 if i % 2 else .78), r * .13, .008, w=.001), color, m @ rot(z=30 * i) @ tr(0, r * .30, 0), "+metal", True)
    put(pen, vm.moved(vm.lathe([(r * .34, 0), (r * .34, .010), (0, .018)], 14), rot(x=90)), GOLD, m, "+metal+ink")


def herald(b, s):
    steel = lambda w: blend(rgb("6A6F92"), rgb("DDE2F4"), smoothstep(.2, 1.7, w.y))
    outfit(s, steel, lambda w: rgb(GOLD), "3A3560", "9AA0BE", "1C1830", "E4E8F6", GOLD)
    pen = s.on("torso")
    def chest(u, v):
        x, y = lerp(-.36, .36, u), lerp(.790, .215, v)
        return Vector((x, y, .336 - .55 * max(abs(x) - .24, 0) ** 1.5))
    bm, look = loud.checks(chest, 2, 2, VIOLET, YOLK, .024, sub=5)
    put(pen, bm, look, flat=True)
    put(pen, k.sweep([(-.36, .79, .325), (-.18, .755, .350), (0, .735, .355), (.18, .755, .350), (.36, .79, .325)], (0, 1, 0), k.chamfered(.034, .024, .006)), GOLD, None, "+metal+ink", True)
    emblem(pen, tr(0, .505, .352), .135)
    low = s.on("_robe_f")
    loud.cloth(low, .10, -.42, .235, .285, .015, .060, VIOLET, curve=.05, two=(VIOLET, YOLK))
    emblem(low, tr(0, -.165, .056) @ rot(x=6), .085)
    cape = s.on("_robe_b")
    at = loud.cloth(cape, .06, -1.02, .37, .47, .06, .24, fade([PLUM, VIOLET, "7A48D8"], -1.0, .05), side=-1, n=16, rows=8, wave=.026, folds=5)
    cape.add(vm.ribbon([at(u, .62) + Vector((0, 0, -.018)) for u in [lerp(-.9, .9, i / 20) for i in range(21)]], [Vector((0, .1, -1))] * 21, .046, .012), "team")
    emblem(cape, tr(0, -.28, -.150) @ rot(y=180) @ rot(x=-8), .17)
    # A belt with a round seal, and a sealed writ on a cord.
    put(s.on("hips"), k.block(.62, .060, .52, .012), GOLD, tr(0, .055, 0), "+metal+ink", True)
    tag = s.on("_tags")
    put(tag, vm.tube([(.04, -.02, .02), (.045, -.24, .035)], .030, 9), CREAM, kind="+ink")
    put(tag, vm.moved(vm.lathe([(.030, 0), (.030, .010), (0, .016)], 10), tr(.043, -.13, .062) @ rot(x=90)), "B01838", kind="+ink")
    # The helm: a gold crown band, a comb and a tall plume.
    head = s.on("head")
    put(head, vm.lathe([(.222, .100), (.215, .190), (.165, .275), (.080, .320), (0, .330)], 18), fade(["8E94B8", "F2F5FF"], .10, .32), kind="+metal+ink")
    put(head, vm.lathe([(.230, .100), (.230, .150)], 18, False, False), GOLD, kind="+metal+ink")
    for i in range(9):
        a = -100 + 25 * i
        put(head, k.shard([(-.026, 0, 0), (.026, 0, 0), (0, .085, 0), (0, .025, .012), (0, .025, -.008)], .002), PALE, rot(y=a) @ tr(0, .145, .228) @ rot(x=8), "+metal+ink", True)
    put(head, k.sweep([(0, .150, .222), (0, .270, .150), (0, .340, .0), (0, .270, -.160), (0, .130, -.226)], (1, 0, 0), k.chamfered(.030, .036, .006)), GOLD, None, "+metal+ink", True)
    plume = s.on("_beacon")
    plume.add(vm.moved(vm.ellipsoid(.030, .030, .018, 10, 6), tr(0, .010, .232)), "var:_beacon_mat")
    for i in range(6):
        for q in ((-1, 1) if i else (0,)):
            bm = nw.feather(.34 - .020 * i, .105, nw.ROUND, -.10, .16, .10, .008)
            put(plume, bm, fade([WHITE, "E8DCFF", "8A5AE8"], -.34, 0), tr(.012 * q, .125 - .010 * i, .02 - .042 * i) @ rot(z=q * (7 + 2 * i)) @ rot(x=-12 - 17 * i) @ rot(z=180), "+ink")
    # Six horns. Two forward over the shoulders, two up, two out, with banners.
    for q in (-1, 1):
        horn(s, q, "_horns", [(0, .10, -.26), (0, .11, -.08)], [(0, .13, .22), (0, .14, .36)], .118, .020, coil=.055)
        horn(s, q, "_horn_up", [(-q * .02, -.30, -.10), (0, -.10, -.06)], [(q * .040, .30, .165), (q * .085, .50, .22)], .110, .019)
        horn(s, q, "_horn_out", [(-q * .24, .02, -.03), (-q * .10, .07, .06)], [(q * .13, .245, .115), (q * .30, .370, .120)], .110, .019)
        i = 0 if q < 0 else 1
        banner(s.on("_horn_out[%d]" % i), (q * .015, .095, .10), .150, .26, (PLUM, VIOLET), face=0)
        banner(s.on("_horns[%d]" % i), (0, .085, -.10), .150, .20, ("B97A18", "F6C64A"), VIOLET)
        s.on("_horn_up[%d]" % i).add(vm.moved(vm.torus(.034, .012, 12, 5), tr(-q * .008, -.16, -.075) @ rot(x=14)), "team")
        # Shoulder plates in quarters.
        arm = s.on("arm_l" if q > 0 else "arm_r")
        for j in range(3):
            put(arm, k.block(.33 - .025 * j, .034, .345 - .025 * j, .012), (GOLD, VIOLET, GOLD)[j], tr(q * (.035 + .010 * j), .160 - .050 * j, 0) @ rot(z=-7 * q), "+metal+ink" if j != 1 else "+ink", True)
        arm.add(vm.moved(k.block(.060, .020, .20, .005), tr(q * .035, .182, 0) @ rot(z=-7 * q)), "team", flat=True)


# ------------------------------------------------------------------ Trumpet Angel

IVORY, SAND = "FFFBF0", "E9D3A0"


def angel(b, s):
    gold = lambda w: ramp(["D08A1E", "F6BE3E", "FFE48E"], smoothstep(.1, 1.75, w.y))
    outfit(s, gold, lambda w: rgb(IVORY), "8A5A14", "F0C860", "4A2E0C", "FFF0C0", PALE, None)
    pen = s.on("torso")
    # A breastplate of rays round a warm core.
    sun = tr(0, .500, .330)
    for i in range(16):
        ln = .30 if i % 2 == 0 else .215
        put(pen, silk.ray(ln * (.70 if i % 8 in (0,) else 1), .034, .020, w=.002), fade([GOLD, IVORY], 0, ln), sun @ rot(z=22.5 * i) @ tr(0, .085, 0) @ rot(x=-3), "+metal+ink", True)
    put(pen, vm.moved(vm.torus(.092, .016, 24, 6), rot(x=90)), PALE, sun @ tr(0, 0, .012), "+metal+ink")
    pen.add(vm.moved(vm.ellipsoid(.078, .078, .030, 14, 7), sun @ tr(0, 0, .010)), "var:_horn_mat")
    # White robe: a mantle over the shoulders, a panel in front, a train behind.
    mantle = []
    for i in range(25):
        a = math.radians(lerp(-180, 180, i / 24))
        f = 1 + .03 * math.cos(9 * a)
        mantle.append([Vector((math.sin(a) * rx * f, y, math.cos(a) * rz * f + .005)) for rx, rz, y in ((.245, .235, .800), (.36, .30, .775), (.455, .345, .705), (.490, .365, .610))])
    out, lining = k.shell(mantle, .014)
    put(pen, out, lambda co: ramp([SAND, IVORY, WHITE], smoothstep(.60, .80, co[1])))
    put(pen, lining, SAND, kind="")
    put(pen, vm.tube([row[-1] for row in mantle], .014, 5), GOLD, kind="+metal+ink")
    robe = lambda y0, y1: (lambda co: blend(rgb(SAND), rgb(WHITE), smoothstep(y0, y1, co[1]) * .7 + .3 * abs(math.sin(co[0] * 26))))
    low = s.on("_robe_f")
    loud.cloth(low, .10, -.60, .24, .335, .010, .085, robe(-.6, .0), curve=.07, n=16, wave=.022, fringe=False, folds=4, lining_c=SAND)
    for i in range(5):
        put(low, silk.badge([(0, .045), (-.022, 0), (0, -.045), (.022, 0)], .006), GOLD, tr(lerp(-.24, .24, i / 4), -.505, .115 - .07 * ((i - 2) / 2) ** 2) @ rot(x=6), "+metal", True)
    cape = s.on("_robe_b")
    at = loud.cloth(cape, .02, -1.24, .36, .50, .075, .30, robe(-1.2, -.1), side=-1, n=20, rows=8, wave=.030, fringe=False, folds=6, lining_c=SAND)
    cape.add(vm.ribbon([at(u, .70) + Vector((0, 0, -.020)) for u in [lerp(-.92, .92, i / 22) for i in range(23)]], [Vector((0, .1, -1))] * 23, .046, .012), "team")
    put(s.on("hips"), k.block(.63, .070, .53, .014), GOLD, tr(0, .060, 0), "+metal+ink", True)
    # The head: a smooth golden helm with a crown of rays.
    head = s.on("head")
    put(head, vm.lathe([(.225, .095), (.222, .180), (.175, .270), (.085, .322), (0, .334)], 18), fade(["C98A20", "FFE79C"], .10, .32), kind="+metal+ink")
    for i in range(9):
        a = -96 + 24 * i
        ln = .20 - .10 * abs(i - 4) / 4
        put(head, silk.ray(ln, .034, .022, w=.002), fade([GOLD, IVORY], 0, ln), rot(y=a) @ tr(0, .135, .222) @ rot(x=16), "+metal+ink", True)
    put(head, vm.torus(.226, .013, 22, 5), IVORY, tr(0, .125, 0), "+metal")
    lamp = s.on("_beacon")
    lamp.add(vm.lathe([(0, .125), (.036, .165), (.040, .195), (.022, .255), (0, .310)], 9), "var:_beacon_mat")
    put(lamp, vm.torus(.034, .008, 12, 5), GOLD, tr(0, .150, 0), "+metal")
    # Rings of sound behind the head: thin, lit, each with its own notches.
    for i, (r, n) in enumerate(((.245, 12), (.335, 18), (.425, 24))):
        ring = s.on("_sound[%d]" % i)
        ring.add(vm.moved(vm.torus(r, .010 - .0015 * i, 36, 5), rot(x=90)), "glow:FFC83A")
        for j in range(n):
            if i == 1 and j % 3 == 0:
                continue
            put(ring, silk.ray(.040 if j % 3 else .062, .012, .008, w=.001), PALE, rot(z=360 / n * j) @ tr(0, r + .010, 0), "+bright", True)
    for q in (-1, 1):
        wing(s, q)
        horn(s, q, "_horns", [(0, .10, -.28), (0, .11, -.08)], [(0, .135, .24), (0, .150, .40)], .140, .023, "C48A22", "FFF0B8", glow="FFD98A")
        horn(s, q, "_horn_up", [(-q * .04, -.34, -.08), (0, -.10, -.05)], [(q * .055, .36, .14), (q * .115, .62, .18)], .125, .021, "C48A22", "FFF0B8", glow="FFD98A")
        horn(s, q, "_horn_out", [(-q * .24, .00, -.03), (-q * .10, .06, .05)], [(q * .15, .260, .110), (q * .34, .400, .115)], .122, .020, "C48A22", "FFF0B8", glow="FFD98A")
        arm = s.on("arm_l" if q > 0 else "arm_r")
        for i in range(5):
            a = lerp(-60, 60, i / 4)
            bm = nw.feather(.24, .115, nw.SHORT, .03, .12, .10, .008)
            put(arm, bm, fade([IVORY, GOLD], -.24, 0), tr(q * .115, .150, .035 * (i - 2)) @ rot(y=q * 90 - a * q) @ rot(x=-16), "+metal+ink")
        put(arm, k.block(.315, .040, .325, .010), IVORY, tr(0, -.35, 0), "+ink", True)
        arm.add(vm.moved(k.block(.325, .022, .335, .006), tr(0, -.385, 0)), "team", flat=True)


def wing(s, q):
    """A golden wing, half folded: up from the back, then down behind the arm."""
    pen = s.on("_wing_l" if q > 0 else "_wing_r")
    arm = silk.smooth([(0, -.05, -.02), (.10, .12, -.075), (.215, .275, -.095), (.330, .330, -.085), (.420, .270, -.065)], 4)
    flip = vm.scl(q, 1, 1)
    n = len(arm) - 1
    for row, (count, l0, l1, w, z, first, stops) in enumerate((
            (9, .52, 1.02, .128, -.016, .12, ("FFF8DC", "FFCE58", "D8931E")),
            (8, .32, .50, .108, .006, .06, ("FFF0B8", "F2B53A", "C07C16")),
            (7, .17, .26, .090, .024, .0, ("FFFBEA", "FFD76E", "DB9A2A")))):
        for i in range(count):
            t = lerp(first, 1.0, i / (count - 1))
            p = arm[int(round(t * n))]
            ln = lerp(l0, l1, math.sin(math.pi * .5 * t))
            m = tr(p.x, p.y, p.z + z) @ rot(z=lerp(-4, 13, t)) @ rot(y=8)
            bm = nw.feather(ln, w, nw.POINT if row == 0 else nw.ROUND, -.06, .12, .10, .008)
            inv = (flip @ m).inverted()
            c = fade(list(stops), -ln, 0)
            put(pen, vm.moved(bm, flip @ m), lambda co, inv=inv, c=c: c(inv @ Vector(co)), None, "+ink")
    put(pen, vm.moved(vm.tube(arm, .030, 7, [lerp(.040, .022, i / n) for i in range(n + 1)]), flip), PALE, kind="+metal+ink")
    pen.add(vm.tube([Vector((p.x * q, p.y + .004, p.z - .036)) for p in arm[4:]], .015, 5), "team")
