"""Comedy And Tragedy (Deep Space): Gemini.

Two players under one curtain. The gold half laughs, the silver half weeps:
theater masks on pegs over the sealed helmets, jester's caps with bells,
pleated collars, a quilted harlequin suit, slashed breeches, and a plum velvet
curtain in two halves. The blade is a stage sword, the launcher a curled horn.
"""

import math

import vm
from skinkit import Skin
from skins import _loud as loud
from skins._court import blend, sheet
from skins._duo import Put, SIDES, bend, bulb, curl, diamonds, facing, hull, others, patch, puff, quilt, ruff, spot, stocking, striped, two_joints
from skins._silk import smooth
from skins._spirit import repaint
from vm import Vector, lerp, rot, scl, smoothstep, tr
from voyagers import gemini as gm, o6kit as k

CREAM, GOLD, PLUM, DEEP = "F6E9CC", "E3A935", "7B2C66", "3A1636"
SILVER, LILAC, ASH = "EEF1F6", "A995CC", "4B4260"
# Per half: main, second, third (the diamonds), metal, dark.
LOOK = {-1: (CREAM, GOLD, PLUM, "EFB943m", DEEP), 1: (SILVER, LILAC, ASH, "DDE4EEm", "2C2540")}


# ------------------------------------------------------------------ the masks

def face_lift(happy):
    """How far the mask stands off the helmet at (yaw, pitch)."""
    def up(y, p):
        g = lambda y0, p0, sy, sp, h: h * math.exp(-((y - y0) / sy) ** 2 - ((p - p0) / sp) ** 2)
        d = .024 + g(0, 6, 8, 13, .034) + g(0, 0, 12, 7, .012)
        a = abs(y)
        if happy:
            d += g(0, 0, 1, 1, 0) + .016 * math.exp(-((a - 34) / 14) ** 2 - ((p + 4) / 12) ** 2) + .012 * math.exp(-((a - 26) / 15) ** 2 - ((p - 31 + a * .10) / 6) ** 2)
        else:
            d += .010 * math.exp(-((a - 34) / 12) ** 2 - ((p + 14) / 14) ** 2) + .014 * math.exp(-((a - 24) / 16) ** 2 - ((p - 34 + a * .42) / 6) ** 2)
        return d + .020 * smoothstep(-34, -62, p) * math.cos(math.radians(y))
    return up


def mask(s, side):
    q, happy = "l" if side > 0 else "r", side < 0
    put = Put(s, "_mask_" + q, like="_helm_" + q)
    main, metal = (("FFC94F", "E09A22") if happy else ("FFFFFF", "A9B2C6"))
    up = face_lift(happy)
    top = lambda y: 47 - 9 * (abs(y) / 66) ** 2
    low = lambda y: -66 + 40 * (abs(y) / 66) ** 2.2
    n, m = 14, 10
    g = [[gm.ball(y, p, up(y, p))[0] for p in (lerp(low(y), top(y), j / m) for j in range(m + 1))] for y in (lerp(-66, 66, i / n) for i in range(n + 1))]
    shade = lambda co: blend(metal, main, smoothstep(.140, .176, (Vector(co) - Vector((0, .04, 0))).length + .03 * co[1]))
    put(sheet(g, .012), shade)
    edge = [c[0] for c in g[::2]] + [c[-1] for c in reversed(g[::2])]
    put(vm.tube(edge + edge[:1], .0072, 4), "8A5A14" if happy else "6E7690")
    dark, light = "24101F" if happy else "1E1A2E", "var:_visor_" + q
    lay = lambda e: (lambda y, p: up(y, p) + e)
    for e in (-1, 1):
        if happy:  # eyes shut with laughing: arches
            lo = lambda t, e=e: (e * lerp(11, 45, t), 15 + 13 * math.sin(math.pi * t))
            hi = lambda t, e=e: (e * lerp(9, 47, t), 15 + 23 * math.sin(math.pi * t) ** .8)
        else:  # eyes that droop at the outside
            lo = lambda t, e=e: (e * lerp(10, 46, t), lerp(17, 3, t) - 7 * math.sin(math.pi * t))
            hi = lambda t, e=e: (e * lerp(10, 46, t), lerp(23, 5, t) + 6 * math.sin(math.pi * t))
        put(patch(lo, hi, lay(.004), 10, 2, .010), dark)
        shrink = lambda f, w: (lambda t: tuple(lerp(a, c, w) for a, c in zip(f(lerp(.12, .88, t)), (lo(lerp(.12, .88, t)) if f is hi else hi(lerp(.12, .88, t))))))
        put(patch(shrink(lo, .26), shrink(hi, .26), lay(.0085), 8, 1, .008), light)
        # Brows in relief.
        bro = [gm.ball(e * lerp(8, 50, t), (35 + 9 * math.sin(math.pi * t) if happy else lerp(43, 18, t) + 5 * math.sin(math.pi * t)), 0)[1] for t in (0, .2, .4, .6, .8, 1)]
        pts = []
        for d in bro:
            y, p = math.degrees(math.atan2(d.x, d.z)), math.degrees(math.asin(d.y))
            pts.append(gm.ball(y, p, up(y, p) + .004)[0])
        put(vm.tube(smooth(pts, 2), .008, 6, [.004, .007, .009, .010, .010, .010, .010, .009, .008, .006, .003]), PLUM if happy else ASH)
    if happy:
        lo = lambda t: (lerp(-44, 44, t), -6 - 33 * math.sin(math.pi * t) ** .75)
        hi = lambda t: (lerp(-46, 46, t), -3 - 9 * math.sin(math.pi * t))
    else:
        lo = lambda t: (lerp(-32, 32, t), -38 + 14 * math.sin(math.pi * t))
        hi = lambda t: (lerp(-34, 34, t), -37 + 27 * math.sin(math.pi * t) ** .8)
    put(patch(lo, hi, lay(.004), 14, 2, .010), dark)
    mid = lambda f, h, w: (lambda t: tuple(lerp(a, c, w) for a, c in zip(f(lerp(.1, .9, t)), h(lerp(.1, .9, t)))))
    if happy:  # a row of teeth
        put(patch(mid(hi, lo, .42), mid(hi, lo, .06), lay(.012), 9, 1, .008), "FFF6DEn")
    rim = [gm.ball(*f(t), up(*f(t)) + .006)[0] for f, ts in ((lo, [i / 8 for i in range(9)]), (hi, [1 - i / 8 for i in range(9)])) for t in ts]
    put(vm.tube(rim + rim[:1], .0055, 4), PLUM if happy else ASH)
    if happy:
        for e in (-1, 1):
            m = spot(e * 48, 1, up(48, 1) + .001)
            put(vm.ellipsoid(.017, .017, .005, 10, 4), PLUM, m)
    else:  # two tears
        for e, p, z in ((1, -9, 1.0), (1, -29, .7), (-1, -17, .85)):
            m = spot(e * 33, p, up(33, p) + .002) @ scl(z, z, z)
            put(vm.moved(vm.lathe([(0, -.016), (.011, -.009), (.012, .0), (.005, .014), (0, .024)], 8), scl(1, 1, .6)), "E6DCFFg", m)
    # The peg it hangs on.
    put(vm.moved(vm.cylinder(.016, .013, .030, 10, .004), rot(x=90)), LOOK[side][3], spot(0, 47, .010))


def cap(s, side):
    q, happy = "l" if side > 0 else "r", side < 0
    a, c, third, metal, dark = LOOK[side]
    h = Put(s, "_helm_" + q)
    tones = (GOLD, PLUM) if happy else (SILVER, "6A5A92")
    # The cap: one color each side of the crown, with a rolled brim in team light.
    for e, tone in ((-1, tones[0]), (1, tones[1])):
        g = [[gm.ball(e * y, p, .014)[0] for p in (16, 34, 52, 70, 86)] for y in (52, 80, 108, 136, 164, 180)]
        g2 = [[gm.ball(e * y, p, .014)[0] for p in (50, 60, 72, 86)] for y in (0, 18, 36, 52)]
        h(sheet(g, .010), tone)
        h(sheet(g2, .010), tone)
    brim = [gm.ball(y, 14 if abs(y) > 58 else lerp(50, 14, (abs(y) / 58) ** 3), .020)[0] for y in range(-180, 180, 20)]
    h(vm.tube(brim + brim[:1], .012, 5), metal + "n")
    back = [gm.ball(y, 25, .022)[0] for y in range(100, 261, 20)]
    h(vm.tube(back, .009, 5), "team")
    horns = Put(s, "_horns_" + q, like="_helm_" + q)
    o = side  # the outer side
    if happy:
        ways = [((.10 * o, .150, 0), (.170 * o, .235, -.01), (.225 * o, .250, -.02), (.262 * o, .200, -.02)), ((0, .160, -.07), (-.01 * o, .245, -.13), (0, .262, -.200), (.01 * o, .215, -.255))]
    else:
        ways = [((.10 * o, .150, 0), (.185 * o, .190, -.01), (.240 * o, .120, -.01), (.250 * o, .020, 0)), ((0, .160, -.07), (0, .220, -.16), (0, .150, -.235), (0, .040, -.250))]
    for i, way in enumerate(ways):
        bm, tip = curl(way, .062, .014, 8, 3)
        horns(bm, tones[1 - i] if i == 0 else tones[0])
        bell(horns, tip, .027, metal)


def bell(put, at, r, metal):
    at = Vector(at) - Vector((0, r * .7, 0))
    put(vm.ellipsoid(r, r, r, 9, 6), metal, tr(*at))
    put(vm.torus(r * .98, r * .13, 9, 3), metal, tr(*at))
    put(k.bar(r * .25, r * .5, r * 2.02), "24101F", tr(at.x, at.y - r * .55, at.z))


# ------------------------------------------------------------------ the suit

def suit(s):
    b = s.b
    torso = b.bone("torso")
    put = Put(s, "torso")
    for side, q in SIDES:
        a, c, third, metal, dark = LOOK[side]
        at = lambda u, v, lift, side=side: gm.HULL.around(u * side, v, .004 + lift)[0]
        bms = [facing(bm) for bm in diamonds(at, -40, 182, .245, .690, 12, 8)]
        quilt(b, torso, "torso", bms, (a, c, third), tr(gm.LOBE * side, 0, 0))
        # The collar.
        r = Put(s, "_ruff_" + q)
        for lift, r1 in ((0, .222), (.026, .196)):
            bm, rim = ruff(.118, r1, 10)
            m = tr(0, lift - .030, .004) @ rot(z=-5 * side, x=9)
            r(bm, "FFF9EC" if side < 0 else "F2F2FA", m)
            if lift == 0:
                r(vm.tube(rim, .0045, 4), metal, m)
    # A placket with four pompoms down the seam.
    g = [[Vector((x, y, d + .016 - abs(x) * .25)) for y, d in ((.700, .140), (.620, .168), (.480, .184), (.340, .174), (.215, .160))] for x in (-.040, 0, .040)]
    put(sheet(g, .020), DEEP)
    for i, (y, d) in enumerate(((.630, .184), (.510, .200), (.390, .196), (.275, .186))):
        put(vm.ellipsoid(.032, .032, .026, 8, 6), GOLD if i % 2 == 0 else SILVER, tr(0, y, d))
    # A sash over the belt's light, tied at the front.
    put(k.block(.120, .070, .036, .012), PLUM, tr(0, .180, .190), flat_=True)
    for e in (-1, 1):
        put(vm.moved(vm.lathe([(.012, 0), (.040, .040), (.044, .075), (.018, .105)], 9, False, False), scl(1, 1, .45)), PLUM, tr(.050 * e, .180, .200) @ rot(z=-78 * e))


def limbs(s):
    for side, q in SIDES:
        a, c, third, metal, dark = LOOK[side]
        o = side
        arm = bend(s, "arm_" + q)
        arm(puff([(.115, .030), (.105, .090), (.060, .142), (-.010, .152), (-.075, .128), (-.110, .088)], 8, .09, 24), striped(a, third, 8))
        arm(vm.torus(.092, .012, 14, 4), metal, tr(0, -.112, 0))
        # The forearm: tight cloth, then a pleated cuff.
        arm(vm.loft([(-.095, .080, .084, 2.1), (-.200, .078, .082, 2.1), (-.270, .072, .076, 2.1), (-.310, .078, .082, 2.1), (-.350, .088, .092, 2.1), (-.430, .082, .086, 2.1), (-.500, .070, .074, 2.1)], 12, cap0=None, cap1=None), c)
        for i in range(3):
            arm(vm.ellipsoid(.013, .013, .010, 6, 4), metal, tr(0, -.345 - .045 * i, 0) @ rot(y=90 * o) @ tr(0, 0, .092 - .004 * i))
        bm, rim = ruff(.066, .128, 7, .014, -.030)
        arm(bm, "FFF9EC" if o < 0 else "F2F2FA", tr(0, -.505, 0))
        # Points of cloth over the shoulder, a bell on each.
        bells = Put(s, "_bells_" + q)
        for i, (yaw, ln) in enumerate(((62, .175), (118, .175))):
            m = rot(y=yaw * o - (0 if o > 0 else 0))
            pts = [Vector((0, .010, -.02)), Vector((0, .020, .080)), Vector((0, -.015, .150)), Vector((0, -.085, ln + .010))]
            g = [[m @ (p + Vector((w * u, .010 * (1 - abs(u)), 0))) for p, w in zip(pts, (.060, .062, .044, .006))] for u in (-1, 0, 1)]
            bells(sheet(g, .012), (c, third)[i])
            bell(bells, m @ pts[-1], .024, metal)
        leg = bend(s, "leg_" + q)
        leg(puff([(-.030, .100), (-.060, .136), (-.150, .162), (-.260, .158), (-.345, .128), (-.385, .100)], 9, .08, 27), striped(third, a if o > 0 else GOLD, 9))
        leg(vm.torus(.103, .014, 14, 4), metal, tr(0, -.385, 0))
        # A bow under the knee, and a pompom on a curled toe.
        for e in (-1, 1):
            leg(vm.moved(vm.lathe([(.006, 0), (.026, .030), (.024, .052), (.006, .064)], 7, False, False), scl(1, 1, .5)), metal[:6], tr(.012 * e, -.392, .108) @ rot(z=-70 * e))
        leg(vm.ellipsoid(.014, .014, .012, 8, 5), metal, tr(0, -.392, .114))
        toe, tip = curl([(0, -.872, .130), (0, -.885, .215), (0, -.850, .262), (0, -.800, .250)], .062, .014, 8, 2)
        leg(vm.deform(toe, lambda v: Vector((v.x * 1.15, max(v.y, -.918), v.z))), PLUM if o < 0 else "6A5A92")
        leg(vm.ellipsoid(.030, .030, .030, 9, 6), a, tr(tip.x, tip.y, tip.z))
        leg(vm.loft([(-.690, .112, .118, 2.2), (-.720, .118, .124, 2.2), (-.745, .108, .114, 2.2)], 16, cap0=None, cap1=None), metal)


# ------------------------------------------------------------------ the curtain

def curtain(s):
    b = s.b
    TOP, LONG = .705, 1.36

    def at(side, u, t, off=0.0):
        """u 0 at the split to 1 at the outer edge, t 0 to 1 down."""
        w = lerp(.375, .455, t ** .8)
        fold = math.cos(u * math.pi * 9) * .022 * smoothstep(.0, .35, t)
        z = -.232 - .125 * t - .030 * t * t + .115 * u ** 2.6 * (1 - .55 * t)
        y = TOP - LONG * t + .035 * math.sin(math.pi * u) * (1 - t) - .030 * u * (1 - t)
        return Vector((side * (.006 + w * u), y, z + fold - off))

    for side, q in SIDES:
        a, c, third, metal, dark = LOOK[side]
        rule = two_joints(b, "_cape_" + q, "_cape_low_" + q, -.60, .16)
        put = Put(s, "_cape_" + q, rule, like="torso")
        n = 18
        out = sheet([[at(side, i / n, j / 7) for j in range(8)] for i in range(n + 1)], .012)
        velvet = lambda co: blend("4A1740", "A8448C", smoothstep(-.022, .030, -(co[2] + .232 + .125 * ((TOP - co[1]) / LONG))))
        put(out, velvet)
        # Gold bands and a fringe at the foot; the team's light across it.
        for t, r in ((.93, .010), (.985, .012)):
            put(vm.tube([at(side, i / n, t, .008) for i in range(n + 1)], r, 4), metal)
        fringe = [[at(side, i / 24, 1.0 + (0 if j == 0 else .045 + .012 * (i % 2)), .004) for j in range(2)] for i in range(25)]
        put(sheet(fringe, .008), metal[:6])
        g = [[at(side, lerp(.04, .96, i / n), t, .010) for t in (.375, .405)] for i in range(n + 1)]
        put(sheet(g, .010), "team")
        # Diamonds down the outer edge.
        for t in (.52, .64, .76):
            for u in (.22, .55, .88):
                p, e1 = at(side, u, t, .012), at(side, u + .02, t, .012) - at(side, u - .02, t, .012)
                m = k.place(p, Vector((0, .10, -1)))
                put(vm.slab([(0, -.048), (.030, 0), (0, .048), (-.030, 0)], .008, 0), (a, c)[int(round(t * 8 + u * 3)) % 2], m, flat_=True)
    # The pelmet: three swags of cloth over the top, on the shoulders.
    put = Put(s, "torso")
    for i in range(3):
        x0, x1 = (-.390, -.130, .130)[i], (-.130, .130, .390)[i]
        g = []
        for e in range(7):
            u = e / 6
            x = lerp(x0, x1, u)
            sag = math.sin(math.pi * u)
            edge = (abs(x) / .39) ** 2.6
            g.append([Vector((x, .728 - .020 * edge - (.030 + .115 * sag) * t, -.236 + .110 * edge - .034 * math.sin(math.pi * t) - .010 * sag)) for t in (0, .35, .7, 1)])
        put(sheet(g, .012), "93387A" if i != 1 else PLUM)
        put(vm.tube([c[-1] for c in g], .012, 5), "EFB943m")
    for x in (-.130, .130):
        put(vm.ellipsoid(.030, .030, .020, 9, 6), "EFB943m", tr(x, .712, -.262))
        put(vm.lathe([(.008, 0), (.018, -.020), (.022, -.100), (.0, -.100)], 8, False, False), "EFB943m", tr(x, .690, -.268))


# ------------------------------------------------------------------ sword and horn

def sword(s):
    put = Put(s, "_blade")
    lay = vm.Matrix(((0, 0, 1, 0), (1, 0, 0, 0), (0, 1, 0, 0), (0, 0, 0, 1)))
    put(vm.moved(vm.lathe([(.0, -.215), (.030, -.200), (.034, -.180), (.020, -.150)], 10), rot(x=90)), "EFB943m")
    # A cup guard with a bow over the hand.
    put(vm.moved(vm.lathe([(.022, .130), (.074, .100), (.094, .118), (.088, .134), (.030, .160)], 16, False, False), rot(x=90)), "EFB943m")
    put(vm.tube(smooth([Vector(p) for p in ((0, -.078, .118), (0, -.112, .030), (0, -.092, -.090), (0, -.020, -.170))], 3), .010, 6), "EFB943m")
    leaf = lambda w, tip: [(-w * .7, .150), (w * .7, .150), (w, .300), (w * .9, .660), (0, tip), (-w * .9, .660), (-w, .300)]
    put(vm.slab(leaf(.060, .880), .010, .003, 1), "var:_blade_mat", lay, flat_=True)
    put(vm.slab(leaf(.044, .822), .022, .006, 1), "F3F5FAm", lay, flat_=True)
    put(vm.slab([(-.010, .170), (.010, .170), (.007, .560), (0, .600), (-.007, .560)], .028, .002, 1), GOLD, lay, flat_=True)
    # A ribbon on the hilt, so it reads as a prop.
    for e, ln in ((-1, .17), (1, .13)):
        g = [[Vector((.020 * e + w * u, -.050 - ln * t, .130 - .050 * t + .012 * math.sin(6 * t + e))) for t in (0, .33, .66, 1)] for u, w in ((-1, .016), (1, .016))]
        put(sheet(g, .006), PLUM)


def horn(s):
    put, pen = Put(s, "_launcher"), s.on("_launcher")
    c = Vector((0, .172, 0))
    # Two turns of pipe over the hand, then straight out to the bell.
    pts = [Vector((.055, .172, -.235)), Vector((.055, .172, -.150))]
    for i in range(1, 9):
        a = math.radians(-90 + 45 * i)
        pts.append(Vector((lerp(.055, -.045, i / 8), .172 + .092 + .092 * math.sin(a), -.110 + .5 * .0 + .110 * math.cos(a))))
    pts += [Vector((-.030, .172, .000)), Vector((0, .172, .120)), Vector((0, .172, .250)), Vector((0, .172, .412))]
    loud.horn(pen, pts, .017, .108, "8E97AC", "FFFFFF", 9, 2, .26, "2C2540", "FFFFFF", "+metal+ink", None)
    put(vm.moved(vm.lathe([(.010, 0), (.026, .014), (.024, .022), (.010, .034)], 10), rot(x=90)), "EFB943m", tr(.055, .172, -.262))
    put(vm.moved(vm.torus(.093, .009, 20, 5), rot(x=90)), "var:_barrel_mat", tr(0, .172, .398))
    put(vm.moved(vm.torus(.034, .008, 14, 5), rot(x=90)), "var:_barrel_mat", tr(0, .172, .200))
    # A brace to the grip and three keys.
    put(k.block(.024, .070, .024, .004), "DDE4EEm", tr(0, .125, .010), flat_=True)
    for z in (-.05, .0, .05):
        put(vm.cylinder(.012, .012, .040, 8, .003), "EFB943m", tr(0, .185, z + .03))
    g = [[Vector((-.010 + .036 * u, .150 - .13 * t, .285 - .02 * t + .012 * math.sin(5 * t))) for t in (0, .33, .66, 1)] for u in (-1, 1)]
    put(sheet(g, .006), "6A5A92")


def build(b):
    s = Skin(b, __file__)
    keep = {13, 14, 16, 33, 34, 36, 51, 52, 56, 91, 92, 98, 104, 117, 118,
            130, 131, 137, 143, 156, 157, 159, 160, 176, 177}
    s.body(drop=others(keep), change=repaint({
        13: "EFB943m", 33: "DDE4EEm", (14, 14): DEEP, 34: DEEP, 16: GOLD, 36: SILVER, 51: DEEP, 56: "5A2450",
        91: "6A5A92", 130: PLUM, 92: "17121C", 131: "17121C", 104: "FFF9EC", 143: "FFF9EC",
        117: "DDE4EEm", 156: "EFB943m", 159: "FFF9EC", 176: "FFF9EC", 160: PLUM, 177: "2C2540"}))
    for side, q in SIDES:
        a, c, third, metal, dark = LOOK[side]
        hull(s, side, a, 12)
        bulb(s, q, "57496F" if side > 0 else "5A2450", dark)
        stocking(s, q, third, a)
        mask(s, side)
        cap(s, side)
    suit(s)
    limbs(s)
    curtain(s)
    sword(s)
    horn(s)
