"""Before The Bell (Flagship): Tachyon, who leaves before the gun does.

Form 1, Race Starter: a marigold coat with checkered lapels and hem, a flat
cap, a whistle, a big checkered flag on her back; her guns are starting pistols.
Form 2, One Second Ahead: a white racing suit with a finned helmet, two ribbons
of finish tape from her waist, and the ghost of the next second in front of her.
Form 3, Photo Finish: a body of finish lines, checkered in light and dark, with
trails of light behind her shoulders and a clock that has no hands to stop it.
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

INK, COAL, CHALK, WHITE = "16171F", "2C2F3C", "F4F2EA", "FFFFFF"
SUN, AMBER, CREAM, GOLD = "FFB21E", "D9820F", "FFF1CC", "E8B23A"
ICE, SKY, PINK = "BFE9FF", "4FB8F0", "FF7AC0"
PAPER = list(range(84, 93))
TAILS = list(range(93, 99))
SHOULDERS = list(range(20, 30))


def build(b, form=1):
    s = Skin(b, __file__, form)
    (starter, racer, finish)[form - 1](b, s)
    court.slim(b, (.80, .80, .80)[form - 1], 60, ("team",))


def outfit(s, drop, hull, trim, paint2, gold, purple, kind=None, face="1A1C28"):
    s.body(drop=PAPER + drop, change=loud.Paints(
        {"D9A93C": gold, "E2B13C": gold, "6D4BC8": purple, "4A3E78": purple, "3B3066": INK, "2A2147": face, "CFC4F6": WHITE, "F2ECDA": WHITE,
         "1E1A28": INK, "15121C": INK, "0E0B14": INK, "9C9AA6": "C9CEDA", "C8322F": "E8463A", "E2E4E8": CHALK},
        named={"hull": hull, "trim": trim, "paint2": paint2}, kind=kind))


def wrap(pen, y0, y1, rx, rz, nu, nv, a=WHITE, b=INK, m=None, a0=0, a1=360, rx1=None, rz1=None, thick=.008, sub=2, cz=0.0):
    """A checkered band round an oval, from height y0 to y1."""
    rx1, rz1 = rx1 or rx, rz1 or rz

    def at(u, v):
        t = math.radians(lerp(a0, a1, u))
        return Vector((math.sin(t) * lerp(rx, rx1, v), lerp(y0, y1, v), math.cos(t) * lerp(rz, rz1, v) + cz))
    bm, look = loud.checks(at, nu, nv, a, b, thick, sub=sub)
    put(pen, bm, look, m, "+ink", True)


def pistols(s, cap, body=None):
    """Starting pistols: a bright cap on the muzzle and a puff cone."""
    for i in range(2):
        pen = s.on("_guns[%d]" % i)
        put(pen, vm.moved(vm.lathe([(.030, 0), (.038, .012), (.038, .050), (.028, .058), (.022, .040), (0, .040)], 12), tr(0, .050, .625) @ rot(x=90)), cap, kind="+ink")
        wrap(pen, 0, .055, .034, .034, 10, 2, m=tr(0, .050, .215) @ rot(x=90), sub=1, thick=.005)


def tape(s, a=WHITE, b=INK, wide=.095, lit=None):
    """Two ribbons of checkered finish tape, from the waist down and back."""
    rest = [Vector((0, 0, 0)), Vector((.03, -.27, -.09)), Vector((.05, -.54, -.17)), Vector((.065, -.80, -.27))]
    for q, name in ((1, "_tape_l"), (-1, "_tape_r")):
        pen = s.on(name + "[0]", loud.chain(s.b, [name + "[%d]" % i for i in range(3)], (-.27, -.54)))
        line = silk.smooth([Vector((p.x * q, p.y, p.z)) for p in rest], 6)

        def at(u, v, q=q):
            f = u * (len(line) - 1)
            i = min(int(f), len(line) - 2)
            p = line[i].lerp(line[i + 1], f - i)
            w = wide * lerp(.75, 1.15, u)
            return p + Vector(((v - .5) * w * math.cos(u * 1.6 * q), .012 * math.sin(v * 3), (v - .5) * w * math.sin(u * 1.6 * q) - .020 * math.sin(u * 7)))
        bm, look = loud.checks(at, 14, 3, a, b, .008)
        put(pen, bm, look, None, "+ink", True)
        for v in (0, 1):
            line2 = [at(i / 14, v) for i in range(15)]
            if lit:
                pen.add(vm.tube(line2, .0055, 4), lit)
            else:
                put(pen, vm.tube(line2, .006, 4), GOLD, kind="+metal")


# ------------------------------------------------------------------ Race Starter

def starter(b, s):
    coat = lambda w: blend(rgb(AMBER), rgb(SUN), smoothstep(.8, 1.6, w.y))
    outfit(s, TAILS + SHOULDERS + [17, 18, 19, 176, 177, 153], lambda w: rgb(CREAM) if w.y > 1.68 else rgb(CHALK) if w.y < .75 else coat(w),
           lambda w: rgb(COAL), lambda w: rgb(INK) if w.y < .98 else rgb(CREAM) if w.y > 1.68 else rgb("3A3E50"), GOLD, SUN)
    pen = s.on("torso")
    # Checkered lapels, a high collar, a rosette with ribbons, an arm band.
    for q in (-1, 1):
        at = lambda u, v, q=q: Vector((q * lerp(lerp(.050, .085, u), lerp(.120, .185, u), v), lerp(.34, .70, u), lerp(.158, .118, u) - .030 * v))
        bm, look = loud.checks(at, 7, 2, WHITE, INK, .010)
        put(pen, bm, look, None, "+ink", True)
        arm = s.on("arm_l" if q > 0 else "arm_r")
        put(arm, vm.lathe([(.060, .105), (.098, .075), (.108, .010), (.100, -.030)], 16), fade([AMBER, SUN], -.03, .1), tr(-q * .012, .010, 0))
        for i in range(8):
            put(arm, vm.lathe([(0, -.040), (.009, -.034), (.009, 0)], 5), GOLD, rot(y=45 * i) @ tr(0, -.020, .100), "+metal")
        wrap(arm, -.245, -.185, .082, .082, 12, 2)
        tail = s.on("_coat[%d]" % (1 if q > 0 else 0))
        side = Vector((q * .02, 0, 0))

        def hang(u, v, q=q):
            x = lerp(-.075, .115, u) * lerp(1, 1.45, v) * q
            return Vector((x + q * .02 * v, .045 - .62 * v, -.030 - .085 * v - .016 * math.cos(u * 9) * v + .16 * max(u - .5, 0) ** 1.5 * (1 - .3 * v)))
        g = [[hang(i / 10, j / 6 * .84) for j in range(7)] for i in range(11)]
        out, lining = k.shell(g if q < 0 else g[::-1], .012)
        put(tail, out, fade([AMBER, SUN], -.5, .05))
        put(tail, lining, CREAM, kind="")
        bm, look = loud.checks(lambda u, v, h=hang: h(u, lerp(.84, 1.0, v)), 8, 2, WHITE, INK, .014)
        put(tail, bm, look, None, "+ink", True)
    put(pen, vm.lathe([(.098, .655), (.120, .690), (.140, .770), (.132, .775), (.108, .700)], 18, False, False), fade([AMBER, SUN], .65, .77), tr(0, 0, -.015) @ vm.scl(1, 1, .92))
    s.band("torso", (0, .672, -.010), .150, (1, .5, .80), thick=.013)
    m = tr(.115, .560, .150) @ rot(y=14)
    for i in range(10):
        put(pen, k.shard([(-.014, 0, 0), (.014, 0, 0), (.010, .042, .006), (-.010, .042, .006), (0, .02, .012)], .001), (SUN, WHITE)[i % 2], m @ rot(z=36 * i) @ tr(0, .014, 0), "+ink", True)
    put(pen, vm.moved(vm.lathe([(.024, 0), (.024, .010), (0, .014)], 12), m @ tr(0, 0, .006) @ rot(x=90)), INK)
    for x in (-.012, .014):
        put(pen, silk.badge([(-.012, 0), (.012, 0), (.012, -.115), (0, -.100), (-.012, -.115)], .006), (SUN, WHITE)[x > 0], m @ tr(x, -.030, .002) @ rot(z=x * 500), "+ink", True)
    # The cap: flat, checkered band, black peak.
    head = s.on("head")
    t = tr(0, .075, -.020) @ rot(x=-5)
    put(head, vm.lathe([(.138, .0), (.142, .050), (.178, .085), (.170, .110), (.110, .130), (0, .136)], 20), lambda co: rgb(CREAM) if co[1] > .088 and int((math.degrees(math.atan2(co[0], co[2])) + 360) // 36) % 2 else blend(rgb(AMBER), rgb("FFD468"), co[1] / .13), t @ vm.scl(1, 1, 1.10))
    wrap(head, .006, .050, .143, .157, 18, 2, m=t, sub=1)
    peak = [[Vector((math.sin(math.radians(a)) * r, .004 - (r - .13) * .42, math.cos(math.radians(a)) * r * 1.10)) for r in (.135, .180, .225 - .040 * (abs(a) / 60) ** 2)] for a in range(-60, 61, 12)]
    out, lining = k.shell(peak, .010)
    put(head, out, INK, t)
    put(head, lining, "0C0D12", t, "")
    put(head, vm.ellipsoid(.014, .010, .014, 8, 5), GOLD, t @ tr(0, .138, 0), "+metal")
    # A whistle hangs with the spent round.
    fob = s.on("_fob")
    put(fob, vm.moved(vm.cylinder(.024, .024, .026, 12), tr(.030, -.112, .016) @ rot(z=90) @ tr(0, -.013, 0)), GOLD, kind="+metal+ink")
    put(fob, k.block(.024, .018, .050, .004), GOLD, tr(.030, -.096, .042), "+metal+ink", True)
    # The flag.
    flag = s.on("_flag")
    put(flag, vm.tube([(0, -.24, .01), (0, .30, 0), (0, .665, 0)], .013, 8), fade(["7A4A22", "D8A060"], -.2, .66), kind="+ink")
    put(flag, vm.ellipsoid(.026, .036, .026, 10, 6), GOLD, tr(0, .690, 0), "+metal+ink")
    for y in (-.10, .10):
        put(flag, k.block(.060, .040, .060, .008), INK, tr(0, y, .008), "+ink", True)
    flag.add(vm.moved(vm.torus(.024, .011, 12, 5), tr(0, .26, 0)), "team")
    cloth = s.on("_flag_cloth")

    def wave(u, v):
        return Vector((-.012 - .46 * u, .030 - .30 * v - .05 * u + .02 * u * math.sin(v * 3), -.02 - .10 * u - .040 * math.sin(u * 7.0 + v * 1.2) * (.3 + u)))
    bm, look = loud.checks(wave, 8, 5, WHITE, INK, .010)
    put(cloth, bm, look, None, "+ink", True)
    s.light("torso", (0, .47, -.150), .17, high=.040)
    pistols(s, "FF8A1E")


# ------------------------------------------------------------------ One Second Ahead

def racer(b, s):
    suit = lambda w: blend(rgb("D4E2F0"), rgb(WHITE), smoothstep(.2, 1.7, w.y))
    outfit(s, TAILS + SHOULDERS + [5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15, 16, 17, 18, 19, 176, 177, 153, 38, 39, 40, 45, 46, 47], suit, lambda w: rgb("22283A"), lambda w: rgb(SKY) if w.y > .95 else rgb("E8F2FC"), "AFC4DA", SKY, face="0E2036")
    pen = s.on("torso")
    # Speed lines and checkers down the ribs; a finned pack with the team light.
    for q in (-1, 1):
        at = lambda u, v, q=q: Vector((q * math.sin(math.radians(lerp(62, 122, v))) * lerp(.186, .212, u), lerp(.24, .60, u), math.cos(math.radians(lerp(62, 122, v))) * lerp(.142, .152, u)))
        bm, look = loud.checks(at, 8, 3, WHITE, INK, .010)
        put(pen, bm, look, None, "+ink", True)
        for i in range(2):
            pts = [(q * (.062 + .030 * i), .245, .140 - .006 * i), (q * (.112 + .025 * i), .34, .136 - .008 * i), (q * (.128 + .022 * i), .52, .128 - .010 * i), (q * (.085 + .030 * i), .655, .108 - .008 * i)]
            pen.add(vm.tube(silk.smooth(pts, 4), .0065, 5), "glow:%s" % (SKY if i else "FFE27A"))
        put(pen, silk.blade([(-.012, -.17), (.030, -.12), (.055, .16), (.018, .20), (-.012, .10)], .008, -.006), SKY, tr(q * .070, .47, -.185) @ rot(y=90) @ rot(z=0), "+ink", True)
        arm = s.on("arm_l" if q > 0 else "arm_r")
        put(arm, vm.lathe([(.055, .100), (.090, .070), (.098, .010), (.084, -.050)], 16), fade(["9CCBF0", WHITE], -.05, .1), tr(-q * .008, .005, 0))
        put(arm, silk.blade([(-.030, -.04), (.030, -.04), (.012, .15), (-.004, .17)], .010, -.008), SKY, tr(q * .080, .045, -.020) @ rot(y=q * 90) @ rot(x=-24), "+ink", True)
        wrap(arm, -.44, -.36, .072, .072, 10, 3, sub=1)
        leg = s.on("leg_l" if q > 0 else "leg_r")
        wrap(leg, -.42, -.32, .088, .098, 12, 3, sub=1)
        put(leg, silk.blade([(-.020, -.10), (.026, -.06), (.040, .10), (-.010, .04)], .008, -.006), SKY, tr(q * .010, -.80, -.085) @ rot(y=90), "+ink", True)
        for i in range(2):
            leg.add(vm.moved(k.block(.012, .16, .018, .003), tr(q * .092, -.66, .015 - .030 * i) @ rot(x=16)), "glow:%s" % (SKY if i else "FFE27A"), flat=True)
    # Race number plate: a one with a line under it, on a white disk behind.
    put(pen, k.block(.235, .30, .060, .024), "22283A", tr(0, .47, -.150), "+ink", True)
    s.light("torso", (0, .555, -.188), .17, high=.045)
    put(pen, vm.moved(vm.lathe([(.072, 0), (.072, .010), (0, .012)], 20), tr(0, .425, -.180) @ rot(x=-90)), WHITE)
    one = [(-.012, -.045), (.014, -.045), (.014, .045), (-.006, .045), (-.030, .022), (-.022, .012), (-.012, .020)]
    put(pen, silk.badge(one, .008), INK, tr(0, .425, -.193) @ rot(y=180), "", True)
    # The helmet: a tall fin, side vanes and a checkered stripe over the top.
    head = s.on("head")
    put(head, silk.blade([(-.21, .05), (-.02, .135), (.095, .120), (.02, .185), (-.13, .250), (-.24, .245)], .012, -.010, (-.1, .16, .016)), SKY, rot(y=90) @ vm.scl(-1, 1, 1), "+ink", True)
    stripe = lambda u, v: Vector(((v - .5) * .085, .010 + .150 * math.cos(lerp(-1.0, .95, u)), .152 * math.sin(lerp(-1.0, .95, u)) - .020))
    bm, look = loud.checks(stripe, 10, 3, WHITE, INK, .010)
    put(head, bm, look, None, "+ink", True)
    for q in (-1, 1):
        put(head, silk.blade([(.10, -.03), (.02, .03), (-.17, .055), (-.12, .0), (-.02, -.045)], .010, -.006), SKY, tr(q * .140, .010, -.02) @ rot(y=-90) @ vm.scl(1, 1, 1), "+ink", True)
    tape(s)
    # A short tail to the suit, split, so her walk still reads.
    for q in (-1, 1):
        tail = s.on("_coat[%d]" % (1 if q > 0 else 0))
        at = lambda u, v, q=q: Vector((q * lerp(-.05, .10, u) * lerp(1, .55, v) + q * .03 * v, .045 - .34 * v, -.028 - .075 * v + .16 * max(u - .5, 0) ** 1.5))
        g = [[at(i / 6, j / 5) for j in range(6)] for i in range(7)]
        out, lining = k.shell(g if q < 0 else g[::-1], .010)
        put(tail, out, fade([SKY, WHITE], -.30, .04))
        put(tail, lining, "9CCBF0", kind="")
    pistols(s, SKY)
    ghost(s)


def ghost(s):
    """The next second: a see-through runner in full stride, all in thin shapes."""
    pen = s.on("_ahead")
    role, line = "glass:BFEAFF", "glow:CFF2FF"
    add = lambda pts, rr, seg=9: pen.add(vm.tube(silk.smooth([Vector(p) for p in pts], 3), rr[0], seg, None if len(rr) == 1 else [ramp_r(rr, i / ((len(pts) - 1) * 3)) for i in range((len(pts) - 1) * 3 + 1)]), role, ao=False)
    add([(0, .98, .00), (0, 1.20, .06), (0, 1.42, .13), (0, 1.56, .16)], (.115, .125, .150, .060), 12)
    pen.add(vm.moved(vm.ellipsoid(.115, .140, .135, 14, 9), tr(0, 1.73, .22)), role, ao=False)
    # Left leg forward, right leg back; the arms the other way.
    add([(.09, .98, .02), (.10, .78, .24), (.10, .62, .30), (.10, .42, .18), (.10, .22, .10)], (.090, .080, .068, .056, .038))
    add([(.10, .20, .09), (.10, .165, .16), (.10, .19, .24)], (.040, .042, .024))
    add([(-.09, .98, -.02), (-.10, .74, -.14), (-.10, .58, -.20), (-.10, .46, -.36), (-.10, .40, -.46)], (.088, .076, .064, .050, .036))
    add([(-.20, 1.50, .13), (-.25, 1.32, .26), (-.24, 1.24, .36), (-.20, 1.34, .46)], (.056, .048, .042, .036))
    add([(.20, 1.50, .13), (.26, 1.32, .02), (.27, 1.22, -.08), (.25, 1.12, .04)], (.056, .048, .042, .036))
    for y, z, w in ((1.62, -.04, .20), (1.36, -.12, .26), (1.08, -.16, .20), (.70, -.06, .16)):
        for q in (-1, 1):
            pen.add(vm.tube([(q * .16, y, z + .14), (q * .17, y - .01, z), (q * .17, y - .01, z - w)], .004, 3, [.006, .004, .001]), line)
    # One bright edge of the visor.
    pen.add(vm.tube([(math.sin(math.radians(a)) * .118, 1.75, .22 + math.cos(math.radians(a)) * .138) for a in range(-60, 61, 15)], .007, 4), line)


def ramp_r(rr, t):
    f = min(max(t, 0), 1) * (len(rr) - 1)
    i = min(int(f), len(rr) - 2)
    return lerp(rr[i], rr[i + 1], f - i)


# ------------------------------------------------------------------ Photo Finish

def finish(b, s):
    dark = lambda w: blend(rgb("0E1018"), rgb("272C42"), smoothstep(.1, 1.8, w.y))
    pale = lambda w: blend(rgb("DCEBFF"), rgb(WHITE), smoothstep(.1, 1.8, w.y))
    outfit(s, TAILS + SHOULDERS + list(range(2, 20)) + list(range(32, 56)) + [176, 177, 153, 111, 112, 113, 126, 127, 128, 108, 109, 110, 123, 124, 125], pale, dark, lambda w: dark(w) if w.y < 1.68 else rgb(WHITE), "FFE9A8", WHITE,
           {"hull": "+bright+ink"}, face="0A0C14")
    pen = s.on("torso")
    lit = "glow:EAF8FF"
    # The body: finish lines wound round and round it.
    wrap(pen, .190, .420, .170, .125, 16, 5, rx1=.200, rz1=.146, cz=-.003)
    wrap(pen, .420, .640, .200, .146, 16, 5, a=INK, b=WHITE, rx1=.176, rz1=.120, cz=-.003)
    for y, rx, rz in ((.186, .176, .132), (.646, .182, .128)):
        pen.add(vm.moved(vm.torus(1, .042, 30, 4), tr(0, y, -.003) @ vm.scl(rx, .16, rz)), lit)
    s.light("torso", (0, .47, -.158), .18, high=.050)
    # A collar of light, open in front.
    for i in range(9):
        a = lerp(-130, 130, i / 8)
        put(pen, silk.ray(.16 - .012 * abs(i - 4), .034, .012, w=.002), fade([SKY, WHITE], 0, .15), tr(0, .665, -.02) @ rot(y=a + 180) @ tr(0, 0, .110) @ rot(x=26), "+bright+ink", True)
    for q, name in ((1, "arm_l"), (-1, "arm_r")):
        arm = s.on(name)
        put(arm, vm.lathe([(.050, .105), (.092, .072), (.102, .0), (.086, -.045)], 16), fade([ICE, WHITE], -.04, .1), tr(-q * .008, .005, 0), "+bright+ink")
        for i, (ln, a) in enumerate(((.25, 60), (.20, 78), (.15, 96))):
            put(arm, silk.ray(ln, .040, .014, w=.002), fade([WHITE, SKY], 0, ln), tr(q * .030, .055 - .030 * i, -.030) @ rot(y=q * 48) @ rot(z=-q * a), "+bright+ink", True)
        wrap(arm, -.30, -.20, .080, .080, 12, 3, sub=1)
        wrap(arm, -.50, -.36, .066, .066, 10, 4, a=INK, b=WHITE, sub=1)
        leg = s.on("leg_l" if q > 0 else "leg_r")
        wrap(leg, -.40, -.06, .080, .090, 12, 7, rx1=.100, rz1=.112, sub=1)
        leg.add(vm.moved(vm.torus(1, .06, 20, 4), tr(0, -.41, 0) @ vm.scl(.086, .14, .096)), lit)
        for i in range(2):
            put(leg, silk.ray(.26 - .06 * i, .050, .014, w=.002), fade([WHITE, SKY], 0, .26), tr(q * .02, -.80 + .08 * i, -.070) @ rot(x=-(58 + 14 * i)), "+bright+ink", True)
        # Trails of light: three from each shoulder, long and thin.
        trail = s.on("_trail_l" if q > 0 else "_trail_r")
        for i, (x, ln, c) in enumerate(((.02, .98, "8FDCFF"), (.09, .82, "FFE27A"), (.16, .66, "FFB0DC"))):
            pts = [Vector((q * (x + .10 * t + .02 * math.sin(t * 6 + i)), .02 - ln * t ** 1.15, -.05 - .30 * t + .05 * math.sin(t * 5 + i))) for t in [j / 10 for j in range(11)]]
            trail.add(silk.streamer(pts, (.7 * q, .1, .7), [.020, .034, .040, .040, .036, .032, .027, .021, .015, .009, .002], .005), "glow:" + c, ao=False)
    # The skirt is tape: strips that hang from the belt, short in front.
    hip = s.on("hips", loud.legs_rule(b, b.bone("hips")))
    for i in range(12):
        a = 30 * i + 15
        back = .5 - .5 * math.cos(math.radians(a))
        ln = lerp(.26, .50, back)
        ra = math.radians(a)
        c = Vector((math.sin(ra) * .165, .105, math.cos(ra) * .128))
        n = Vector((math.sin(ra), 0, math.cos(ra)))
        side = Vector((math.cos(ra), 0, -math.sin(ra)))
        at = lambda u, v, c=c, n=n, side=side, ln=ln: c + Vector((0, -ln * u, 0)) + n * (.012 + .090 * u) + side * (v - .5) * lerp(.080, .100, u)
        bm, look = loud.checks(at, 5 + int(back * 4), 2, WHITE if i % 2 else INK, INK if i % 2 else WHITE, .008)
        put(hip, bm, look, None, "+ink", True)
    tape(s, lit=lit, wide=.115)
    # The helmet: a stripe of checkers and a crest of three light blades.
    head = s.on("head")
    stripe = lambda u, v: Vector(((v - .5) * .130, .012 + .152 * math.cos(lerp(-1.35, .95, u)), .156 * math.sin(lerp(-1.35, .95, u)) - .020))
    bm, look = loud.checks(stripe, 12, 4, WHITE, INK, .010)
    put(head, bm, look, None, "+ink", True)
    for i in range(3):
        put(head, silk.ray(.30 - .05 * i, .042, .014, w=.002), fade([WHITE, ("8FDCFF", "FFE27A", "FFB0DC")[i]], 0, .28), tr(0, .135 - .050 * i, -.075 - .040 * i) @ rot(x=-(58 + 16 * i)), "+bright+ink", True)
    # Photo-finish clock: a thin rim and an outer ring round her own ticks.
    clock = s.on("_ticks")
    clock.add(vm.moved(vm.torus(.335, .0065, 40, 4), rot(x=90)), "var:_tick_mat")
    clock.add(vm.moved(vm.torus(.215, .0045, 32, 4), rot(x=90)), "var:_tick_mat")
    for i in range(24):
        put(clock, k.bar(.014, .040 if i % 2 else .062, .008), WHITE if i % 2 else "FFE9A8", rot(z=15 * i) @ tr(0, .352, 0), "+bright", True)
    pistols(s, WHITE)
