"""Old Faithful (Flagship): Geyser as a fountain that walks.

Form 1, Stone Fountain: a mossy gray bowl on six stone legs, still water, a
stone bud on top and four carved faces, all asleep.
Form 2, River Faces: pale stone. The faces wake, their eyes light up and water
runs out of every mouth; the upper bowl overflows and a jet stands on it.
Form 3, River God: white marble and gold, and a river goddess of clear water
rising out of the bowl with a jar on her arm and a crown of spray.
"""

import math
import random

import vm
from skinkit import Skin, turned
from skins import _bones as o
from skins import _deep_water as w
from skins import _desert
from skins import _sea_life as sea
from skins._sea_life import blend, rgb
from vm import Vector, lerp, rot, scl, smoothstep, tr
from voyagers import o6kit as k

RX, RZ = .600, .690
SPIN = math.pi / 180
# light, middle, dark
STONE = {1: ("A6ACAC", "7C8484", "4A5254"), 2: ("E6D8B8", "BFA980", "7C6646"), 3: ("FFFFFF", "E2E8EE", "9DB0C0")}
GOLD = "E2AE3Em"
AQUA = ("1577A8", "2FA9D6", "86DDF0")


def stone(form, seed=0.0):
    a, m, d = STONE[form]
    if form == 1:
        return w.grown(w.mottled([d, m, a, m], 9, seed), "617F36", .02, .34, .75, 7, seed)
    return w.mottled([m, a, a] if form == 3 else [m, a, a, "F4EBD2"], 6, seed)


def bowl(s, form):
    b = s.on("_body")
    prof = [(.780, .060), (.860, .085), (.850, .115), (.800, .130), (.880, .190), (.975, .275), (1.0, .305), (1.045, .315), (1.060, .340), (1.040, .368), (.975, .375),
            (.945, .350), (.920, .290)]
    bm = turned([(r * RX, y) for r, y in prof], 60)

    def flute(co):
        a = math.atan2(co.x, co.z)
        f = smoothstep(.13, .18, co.y) * smoothstep(.30, .25, co.y) * smoothstep(.90, .93, math.hypot(co.x, co.z) / RX / lerp(.80, 1.0, (co.y - .13) / .17) if .13 < co.y < .3 else 0)
        q = 1 + .030 * math.cos(a * 20) * f
        return Vector((co.x * q, co.y, co.z * q * RZ / RX))
    base = stone(form)
    b.add(vm.deform(bm, flute), base)
    oval = lambda d, y, r=1.0: Vector((math.sin(d * SPIN) * RX * r, y, math.cos(d * SPIN) * RZ * r))
    if form == 3:
        for y, r in ((.342, 1.066), (.100, .868)):
            b.add(vm.tube([oval(d, y, r) for d in range(0, 361, 10)], .011, 5), GOLD)
    if form == 2:
        # A frieze of glazed tile round the lip.
        for i in range(36):
            p = oval(i * 10, .345, 1.052)
            b.add(k.bar(.048, .030, .020), ("1E8FA8", "F2C14E", "1E8FA8", "15607E")[i % 4] + "n", tr(*p) @ rot(y=math.degrees(math.atan2(p.x / RX, p.z / RZ))))
    if form == 1:
        # Moss hanging over the lip, and a crack mended with nothing.
        rnd = random.Random(4)
        for i in range(17):
            d = i * 21 + rnd.uniform(-7, 7)
            if min(abs(d % 90), 90 - d % 90) < 14:
                continue
            p, z = oval(d, .355, 1.035), rnd.uniform(.05, .13)
            b.add(vm.deform(vm.ellipsoid(.055, z, .024, 8, 5), lambda v: v * (1 + .25 * math.sin(v.x * 90 + v.y * 70))), "5E7F34" if i % 2 else "7E9A48", tr(p.x, p.y - z * .5, p.z) @ rot(y=d))
        for d, pts in ((40, ((.0, .37), (.03, .30), (-.01, .24), (.04, .17))), (-47, ((.0, .37), (-.04, .31), (.01, .25)))):
            b.add(vm.tube([oval(d + x * 70, y, lerp(.86, 1.055, smoothstep(.13, .34, y))) for x, y in pts], .006, 4, [.008] * (len(pts) - 1) + [.002]), "2E3638n")
    # Water: dark and still, then bright and full.
    deep, pale = {1: ("27474A", "4E7F7C"), 2: ("1C86AC", "9CEBF0"), 3: ("1F90C4", "D2FBFF")}[form]
    q = s.on("_pool")
    w.wet(q, *w.pool(RX * .95, RZ * .95, deep, pale, high=.003 if form == 1 else .010), local=tr(0, -.030 if form == 1 else -.012, 0))
    if form == 1:
        for x, z, c in ((.30, .34, "B8803A"), (-.36, .24, "8FA24A"), (.24, -.42, "A85A30"), (-.22, -.46, "8FA24A")):
            q.add(vm.moved(vm.slab([(0, -.05), (.030, -.01), (.022, .03), (0, .055), (-.022, .03), (-.030, -.01)], .008, .002, 1), rot(x=90)), c, tr(x, -.022, z) @ rot(y=x * 300), flat=True)


def faces(s, form):
    light, mid, dark = STONE[form]
    awake = form > 1
    glow = {2: "7FF6FFg", 3: "FFE9A0g"}.get(form)
    moss = (lambda c, co: blend(c, rgb("617F36"), .75 * smoothstep(-.05, -.16, co[1]) * smoothstep(-.4, .5, math.sin(co[0] * 60) + math.sin(co[1] * 45)))) if form == 1 else None
    small, big = w.river(1.02, light, mid, dark, awake), w.river(1.42, light, mid, dark, awake)
    for i in range(3):
        f = s.on("_faces[%d]" % i)
        at = tr(0, .055, .000)
        shell, paint = sea.scallop(.205, 7, 100, .10, (mid, light) if form < 3 else ("C98F2C", "FFE08A"), 4, .02, .06)
        f.add(shell, paint, tr(0, .010, -.040))
        w.add_face(f, small, at, 20, 4, moss)
        if awake:
            w.open_eyes(s.on("_eyes[%d]" % i), small, at @ tr(0, -.05, -.08), glow)
        else:
            w.shut_eyes(f, small, at, light, dark)
    h = s.on("head")
    at = tr(0, .060, .015)
    w.add_face(h, big, at, 28, 6, moss)
    # His hair goes back to the bowl in waves; shells (then gold leaves) on his brow.
    for q in (-1, 1):
        for j in range(4):
            a = .16 + .045 * j
            pts = [(q * .085, .155 - .060 * j, .055), (q * (a + .01), .170 - .075 * j, -.02), (q * (a - .02), .110 - .070 * j, -.09), (q * (a + .035), .075 - .060 * j, -.17)]
            h.add(o.along(pts, [.030, .034, .028, .010], 6, .8, per=3), stone(form, j))
        h.add(o.along([(q * .02, -.10, .140), (q * .085, -.155, .130), (q * .115, -.215, .085), (q * .175, -.215, .070)], [.026, .030, .024, .007], 6, per=3), stone(form, 7))
    if form == 3:
        for i in range(9):
            a = lerp(-72, 72, i / 8)
            p, n = big.on(a, 38, .010)
            h.add(vm.moved(vm.slab([(0, -.01), (.022, .025), (.016, .060), (0, .095), (-.016, .060), (-.022, .025)], .012, .003, 1), rot(x=-14)), GOLD, at @ k.place(p, Vector((n.x, .25, n.z))) @ rot(z=-a * .25), flat=True)
    else:
        shell, paint = sea.scallop(.085, 5, 78, .3, (mid, light), 4)
        h.add(shell, paint, at @ tr(0, .150, .085) @ rot(x=-24))
    if awake:
        w.open_eyes(s.on("_eyes[3]"), big, at @ tr(0, -.06, -.12), glow)
    else:
        w.shut_eyes(h, big, at, light, dark)
    if not awake:
        return
    # What the river says: water out of every mouth.
    for i in range(4):
        p = s.on("_spouts[%d]" % i)
        z = .150 if i == 3 else .100
        w.wet(p, *w.stream([(0, .045 if i < 3 else .035, -z * .55), (0, .040, .045), (0, -.030, .120), (0, -.190, .175), (0, -.400 if i < 3 else -.330, .200)], .022, .050 if form == 2 else .062, AQUA[1:] + (w.FOAM,), 8, .5))
        w.wet(p, w.drops([((.07, -.33, .20), .016), ((-.065, -.36, .22), .013), ((.045, -.25, .235), .011), ((-.04, -.20, .20), .010)], i), "DDFBFF")


def stand(s, form):
    t = s.on("_stand")
    base = stone(form, 5)
    t.add(turned([(0, -.06), (.150, -.06), (.155, -.02), (.095, .010), (.060, .050), (.085, .095), (.055, .135), (.070, .160), (.165, .190), (.225, .225), (.245, .250), (.232, .268), (.205, .262), (.170, .235), (0, .228)], 24), base)
    n = 10
    for i in range(n):
        a = 2 * math.pi * i / n
        t.add(vm.ellipsoid(.030, .042, .018, 6, 4), base, tr(math.sin(a) * .192, .205, math.cos(a) * .192) @ rot(y=math.degrees(a)) @ rot(x=48))
    top = s.on("_top")
    if form == 1:
        t.add(vm.moved(vm.lathe([(0, .004), (.200, 0)], 16, False, False), tr(0, .250, 0)), "35595A")
        top.add(turned([(0, -.05), (.060, -.05), (.040, -.015), (.052, .010), (.070, .045), (.060, .100), (.030, .145), (0, .165)], 12), base)
        for r in range(4):
            for i in range(8):
                a = 2 * math.pi * (i + .5 * (r % 2)) / 8
                rr = (.066, .070, .056, .034)[r]
                top.add(vm.ellipsoid(.020, .026, .012, 5, 4), base, tr(math.sin(a) * rr, .025 + .036 * r, math.cos(a) * rr) @ rot(y=math.degrees(a)) @ rot(x=-24))
        for a in (30, 150, 255):
            t.add(vm.ellipsoid(.045, .055, .020, 7, 5), "6B8A3C", tr(math.sin(a * SPIN) * .232, .225, math.cos(a * SPIN) * .232) @ rot(y=a))
        return
    w.wet(t, *w.pool(.215, .215, "3FB8D6", "D6FBFF", (.45,), 18, .006), local=tr(0, .256, 0))
    for i in range(9):
        a = 2 * math.pi * (i + .5) / 9
        d = Vector((math.sin(a), 0, math.cos(a)))
        w.wet(t, *w.stream([d * .215 + Vector((0, .262, 0)), d * .262 + Vector((0, .235, 0)), d * .285 + Vector((0, .120, 0)), d * .300 + Vector((0, .005, 0))], .024, .032, AQUA[1:] + (w.FOAM,), 6, .45, d.cross(Vector((0, 1, 0))), 2))
    # The jet: up the middle and out over the top.
    w.wet(top, *w.stream([(0, -.04, 0), (0, .08, 0), (0, .19, 0), (0, .255, 0)], .036, .046, ("7FE0EE", "D8FBFF", w.FOAM), 8, 1.0))
    for i in range(7):
        a = 2 * math.pi * i / 7
        d = Vector((math.sin(a), 0, math.cos(a)))
        w.wet(top, *w.stream([d * .015 + Vector((0, .215, 0)), d * .060 + Vector((0, .285, 0)), d * .115 + Vector((0, .235, 0)), d * .150 + Vector((0, .100, 0))], .024, .011, ("C8F8FF", w.FOAM), 6, .8, d.cross(Vector((0, 1, 0))), 2))
    w.wet(top, w.drops([((.09, .31, .03), .013), ((-.06, .325, .05), .011), ((0, .345, -.05), .014), ((.17, .16, .06), .010), ((-.16, .19, -.07), .011)], 9), "E8FDFF")


def flesh(co):
    """Clear water in the shape of someone: deep where it leaves the bowl, light above."""
    y = co[1]
    c = sea.ramp(("1B86BC", "3FB4DC", "8FE2F0", "D6FAFF"), smoothstep(-.06, .40, y))
    s_ = math.sin(co[0] * 46 + 3 * math.sin(y * 24)) * math.sin(co[2] * 38 + y * 30)
    return blend(c, (1, 1, 1), .45 * smoothstep(.35, .8, s_))


def goddess(s):
    g = s.on("_god")
    w.wet(g, vm.loft([(-.08, .215, .185, 2.1), (-.01, .150, .125, 2.2), (.060, .108, .088, 2.3), (.130, .098, .078, 2.3), (.200, .118, .092, 2.3, 0, .004), (.255, .134, .104, 2.3, 0, .010), (.305, .140, .088, 2.3),
                   (.345, .108, .066, 2.2), (.372, .052, .046, 2), (.400, .040, .040, 2), (.460, .038, .038, 2)], 20), flesh)
    # A gown of falling water, gathered over one shoulder, and a gold belt.
    for j in range(5):
        pts = []
        for i in range(9):
            t = i / 8
            a = lerp(66, -88, t) * SPIN
            y = lerp(.335, .175, t) - .020 * j - .012 * math.sin(math.pi * t)
            rr = lerp(.150, .122, t)
            pts.append((math.sin(a) * rr, y, math.cos(a) * rr * .80 + .012))
        g.add(o.along(pts, [.010] + [.016] * 7 + [.008], 5, .8, per=1), "F4FEFF" if j % 2 == 0 else "8ADDF0")
    for a0 in range(-150, 181, 30):
        a = a0 * SPIN
        w.wet(g, *w.stream([(math.sin(a) * .100, .100, math.cos(a) * .082), (math.sin(a) * .135, .020, math.cos(a) * .115), (math.sin(a) * .205, -.045, math.cos(a) * .180)], .020, .034, ("9BE6F2", "E8FDFF"), 5, .5, (math.cos(a), 0, -math.sin(a)), 2))
    g.add(vm.band(.090, .120, .112, .092, 2.3, .012, 20), GOLD)
    g.add(vm.ellipsoid(.020, .020, .012, 8, 5), "8CF6FFg", tr(0, .105, .094))
    g.add(vm.moved(vm.torus(.062, .012, 16, 5), scl(1, 1, .85)), GOLD, tr(0, .372, .004) @ rot(x=10))
    # The swell she stands in.
    pts, outs = w.ring(.235, .215, -.035, 22)
    w.wet(g, *w.wave(pts, outs, [.085 + .035 * math.sin(i * 1.9) for i in range(22)], ("1577A8", "3FB4DC", "A8F0F8", w.FOAM), True, seed=5, light=True))
    # Her head: a face, the hair, the crown.
    h = s.on("_god_head")
    face = k.Face(.92, skin="BDF2FA", warm="8EDDF0", lip="4FB4DC", dark="3C9CCB", hair_dark="58C4E2", hair_light="F2FEFF", iris="FFFFFF", white="FFFFFF", jaw=.86, nose=.82, brow=.75,
                  hair=lambda q: k.np.clip(k.step(.060, .080, q[:, 2] + .4 * q[:, 0]) + k.step(.060, .072, q[:, 0]) * k.step(-.04, .0, q[:, 1]), 0, 1), hair_deep=.012)
    at = tr(0, .055, .012)
    w.add_face(h, face, at, 24, 8)
    w.open_eyes(h, face, at, "FFFFFFg")
    for q in (-1, 1):
        for j in range(3):
            w.wet(h, *w.stream([(q * .030, .165 - .02 * j, .045), (q * .092, .120 - .02 * j, .030 - .02 * j), (q * (.098 + .008 * j), .030, .000 - .03 * j), (q * (.120 + .012 * j), -.080, .030 - .04 * j), (q * (.100 + .02 * j), -.200 + .03 * j, .055 - .04 * j)],
                            .024, .010, ("58C4E2", "B4F0F8", w.FOAM), 6, .7, (0, 0, 1), 3))
    hair = s.on("_hair")
    for i in range(7):
        x = (i - 3) / 3
        w.wet(hair, *w.stream([(x * .060, .110 - .03 * x * x, .010), (x * .105, .020, -.050), (x * .125, -.140, -.085 - .02 * (i % 2)), (x * .175, -.320, -.120), (x * .235, -.500 + .05 * x * x, -.200 + .04 * abs(x))],
                           .036, .040, ("46B8DC", "9AE8F4", w.FOAM), 6, .6, (1, 0, 0), 3))
    c = s.on("_crown")
    c.add(vm.moved(vm.torus(.098, .012, 24, 6), scl(1, 1, 1.12)), GOLD, tr(0, -.010, .012))
    for i in range(11):
        a = 2 * math.pi * i / 11
        d = Vector((math.sin(a), 0, math.cos(a) * 1.1))
        z = .125 if i % 2 == 0 else .080
        w.wet(c, *w.stream([d * .095, d * .112 + Vector((0, z * .5, 0)), d * .140 + Vector((0, z * .95, 0)), d * .180 + Vector((0, z, 0)), d * .198 + Vector((0, z * .78, 0))], .017, .005, ("8FE6F2", "E4FCFF", w.FOAM), 5, .9, (0, 1, .1), 2))
        w.wet(c, w.drops([(d * .205 + Vector((0, z * .55, 0)), .011), (d * .160 + Vector((0, z * 1.18, 0)), .009)], i, 5), "FFFFFF")
    # Arms: the right one calls the water, the left one pours.
    r = s.on("_god_arm_r")
    w.wet(r, o.along([(.030, -.015, 0), (-.045, -.040, .010), (-.120, -.045, .050), (-.150, .060, .110), (-.165, .150, .150)], [.040, .038, .031, .027, .021], 8, per=3), flesh2)
    hand(r, (-.168, .185, .160), (-.05, 1, .2), 1)
    l_ = s.on("_god_arm_l")
    w.wet(l_, o.along([(-.030, -.015, 0), (.045, -.050, -.010), (.095, -.130, .000), (.100, -.160, .080), (.110, -.130, .150)], [.040, .038, .031, .027, .021], 8, per=3), flesh2)
    hand(l_, (.118, -.115, .185), (.1, .5, 1), -1)
    for pen, y in ((r, 0), (l_, 0)):
        q = -1 if pen is r else 1
        pen.add(vm.torus(.036, .010, 12, 5), GOLD, tr(.055 * q, -.050, .008) @ rot(z=62 * q))
    j = s.on("_jar")
    m = rot(z=-28) @ rot(x=62)
    j.add(turned([(0, -.150), (.040, -.150), (.034, -.130), (.075, -.070), (.092, -.010), (.080, .045), (.040, .085), (.036, .110), (.058, .130), (.046, .132), (.030, .108), (0, .100)], 16), stone(3, 2), m)
    for y, r_ in ((-.045, .088), (.030, .087)):
        j.add(vm.torus(r_, .007, 18, 4), GOLD, m @ tr(0, y, 0))
    for q in (-1, 1):
        j.add(vm.tube([(.040 * q, .100, 0), (.095 * q, .085, 0), (.100 * q, .040, 0), (.082 * q, .020, 0)], .008, 5), GOLD, m)
    w.wet(j, *w.stream([m @ Vector((0, .100, 0)), m @ Vector((0, .160, 0)), (.105, -.020, .205), (.115, -.130, .235), (.118, -.240, .245)], .028, .046, AQUA[1:] + (w.FOAM,), 7, .8))


def flesh2(co):
    return blend(rgb("7FDCEE"), rgb("E2FCFF"), .5 + .5 * math.sin(co[0] * 60 + co[1] * 40))


def hand(pen, at, d, side):
    """A small open hand at `at`, its fingers along d."""
    d = Vector(d).normalized()
    m = tr(*at) @ d.to_track_quat("Y", "Z").to_matrix().to_4x4()
    parts = [vm.moved(vm.ellipsoid(.022, .028, .011, 8, 5), tr(0, -.012, 0))]
    for i in range(4):
        x = (i - 1.5) * .0115
        parts.append(vm.tube([(x, .008, 0), (x * 1.5, .034, .003), (x * 1.9, .056 - abs(x) * .5, .012)], .006, 4, [.0065, .006, .003]))
    parts.append(vm.tube([(.018 * side, -.010, 0), (.036 * side, .010, .006), (.040 * side, .028, .012)], .006, 4, [.0075, .006, .003]))
    w.wet(pen, vm.merge(*parts), flesh2, m)


def legs(s, form):
    light, mid, dark = STONE[form]
    rnd = random.Random(2)
    for i in range(6):
        q = -1 if i % 2 == 0 else 1
        l_, f = s.on("_legs[%d]" % i), s.on("_shins[%d]" % i)
        if form == 1:
            l_.add(vm.deform(vm.ellipsoid(.085, .040, .080, 9, 5), lambda v: v * (1 + .2 * math.sin(v.x * 80 + v.z * 60 + i))), "67873A", tr(.320 * q, .262, 0) @ rot(z=-10 * q))
        else:
            shell, paint = sea.scallop(.115, 5, 80, .30, (mid, light) if form == 2 else ("C98F2C", "FFE08A"), 4, .012)
            l_.add(shell, paint, tr(.415 * q, .200, 0) @ rot(y=90 * q) @ rot(x=-32) @ tr(0, -.02, 0))
        for y in (-.120, -.330) if form < 3 else (-.120, -.225, -.330):
            f.add(vm.torus(.062 - .035 * -y, .012, 12, 5), STONE[form][0] if form < 3 else GOLD, tr(lerp(.045, .150, (-y - .05) / .38) * q, y, 0) @ rot(z=16 * q))


def build(b, form):
    s = Skin(b, __file__, form)

    def carve(p):
        role, node = p["role"], p["node"]
        if role.startswith(("var:", "team", "glow")):
            return True
        p["role"] = "rgb:FFFFFF+ink"
        shin = "_shins" in node
        light, mid, dark = STONE[form]
        if "belly" in p["by"]:
            p["color"] = w.mottled([dark, mid], 8)
        elif shin and p["i"] not in (152, 165, 178, 190, 202, 214):
            f = stone(form, p["i"])
            p["color"] = lambda co: blend(f(co), rgb(dark), .55 * smoothstep(.3, .9, math.sin(co[2] * 120)))
        else:
            p["color"] = w.mottled([dark, mid] if p["i"] in (147, 160, 173, 185, 197, 209, 152, 165, 178, 190, 202, 214) else [mid, light], 9, p["i"])
        return True
    s.body(drop=["shell", "vents", "head", "feelers", "tail", "drill", "ice"], change=carve)
    bowl(s, form)
    faces(s, form)
    legs(s, form)
    if form < 3:
        stand(s, form)
    else:
        goddess(s)
        # The bowl runs over between the faces.
        g = s.on("_body")
        for d in (38, -38, 142, -142):
            a = d * SPIN
            out = Vector((math.sin(a) * RX, 0, math.cos(a) * RZ))
            side = Vector((math.cos(a), 0, -math.sin(a)))
            for j in (-1, 0, 1):
                off = side * .062 * j
                w.wet(g, *w.stream([out * .95 + off + Vector((0, .372, 0)), out * 1.075 + off + Vector((0, .372, 0)), out * 1.105 + off * 1.1 + Vector((0, .250, 0)), out * 1.12 + off * 1.2 + Vector((0, .085 - .03 * abs(j), 0))],
                                .036, .040, AQUA[1:] + (w.FOAM,), 6, .35, side, 3))
    _desert.slim(b, 26500)
