"""Last Winter (Flagship): Rime.

Frosted Pod: a nightcap over the sealed helmet, an alarm clock on his chest and
half of his sleeping pod still on his back, quilt and all. Ice Armor: the shell
has burst, and what held it together is ice in slabs and spikes. Winter Dragon:
its skull lies over his helmet (_jaw), its wings of ice stand from his shoulders
(_wing_l, _tip_l), and his chest, shield and left hand are scale and claw.
"""

import math

import numpy as np
import vm
from skinkit import Skin
from vm import Vector, lerp, rot, scl, smoothstep, tr
from voyagers import o6kit as k

from skins import _court as court
from skins import _fur as fur
from skins import _ice as ice

SUIT, SOFT, WHITE, TRIM = (0, 129), (1, 2, 93, 113, 147), (4, 9, 41, 97, 102, 117, 122, 130, 148, 155, 167, 169, 209), (30, 32, 34, 98, 103, 118, 123, 131, 149, 156, 168, 237, 238, 240, 241, 256)


def build(b, form):
    s = Skin(b, __file__, form)
    look = (dict(suit="AFC6EE", soft="6F8FC8", white="FBF7EC", trim="F2A93C"),
            dict(suit="4B78BC", soft="28467E", white="CFE8FA", trim="8FE0FF"),
            dict(suit="24366E", soft="141E48", white="8CB8E4", trim="6FE4FFg"))[form - 1]
    special = {}
    for ids, c in ((SUIT, "suit"), (SOFT, "soft"), (WHITE, "white"), (TRIM, "trim")):
        special.update({i: look[c] for i in ids})
    drop = ["pack", "@_umbilical", 187, 188, 193]
    if form == 3:
        drop += [167, 168, 169, 170, 213, 214, 215, 216, 217, 220, 222, 223, 212, 15, 14, 4, 9]
    s.body(drop=drop, change=ice.recolor({}, special))
    (sleeper, armor, dragon)[form - 1](s)
    court.slim(b, (.85, .85, .56)[form - 1], 160)


def egg(a, y, grow=0.0):
    """A point of the pod's shell: `a` in degrees round Y, 180 behind him."""
    w = math.sqrt(max(0.0, 1 - ((y - .42) / .74) ** 2))
    a = math.radians(a)
    return Vector((math.sin(a) * (.455 * w + grow), y, math.cos(a) * (.40 * w + grow) - .03))


def shell(p, a0, a1, y0, y1, cols=14, rows=11, wild=0.0, look="F6F8FF", lining="5A74B8"):
    grid = []
    for i in range(cols + 1):
        a = lerp(a0, a1, i / cols)
        jag = wild * (1 if i % 2 else -.6)
        grid.append([egg(a, lerp(y0 + jag * .5, y1 + jag, j / rows)) for j in range(rows + 1)])
    out, inn = k.shell(grid, .028)
    p.add(out, look, flat=bool(wild))
    p.add(inn, lining, flat=bool(wild))
    return grid


def clock(s, frozen=False):
    p = s.on("_clock")
    brass = "E6B04Cm"
    p.add(vm.moved(vm.cylinder(.092, .092, .055, 18), rot(x=90)), brass)
    p.add(vm.moved(vm.cylinder(.076, .076, .010, 18), rot(x=90)), "FFF6DCb", tr(0, 0, .030))
    for deg, ln, w in ((40, .050, .009), (-62, .036, .012)):
        p.add(k.block(w, ln, .006, .001), "2A3458n", rot(z=deg) @ tr(0, ln * .5, .039), flat=True)
    for i in range(12):
        p.add(k.block(.006, .012 if i % 3 else .020, .004, 0), "2A3458n", rot(z=30 * i) @ tr(0, .064, .037), flat=True)
    for q in (1, -1):
        p.add(vm.ellipsoid(.036, .028, .034, 9, 5), brass, tr(.050 * q, .098, 0) @ rot(z=-28 * q))
        p.add(vm.tube([(.045 * q, -.075, 0), (.066 * q, -.112, .01)], .010, 5), brass)
    p.add(vm.tube([(0, .085, 0), (0, .135, 0)], .007, 4), brass)
    if frozen:
        for x, y, ln, d in ((-.07, -.05, .13, (-.6, -.5, .6)), (.08, -.02, .12, (.8, -.2, .5)), (.05, .10, .10, (.4, .8, .5)), (-.08, .07, .09, (-.8, .4, .4))):
            ice.crystal(p, (x, y, -.01), d, ln, .032, "3E9AD8", "E8F8FF")


# ------------------------------------------------------------------ form 1

def sleeper(s):
    gold, frost = "F2A93C", "EAF6FF"
    t = s.on("torso")
    grid = shell(t, 104, 256, -.20, 1.10)
    rim = [c[0] for c in grid][::1] + [v for v in grid[-1][1:]] + [c[-1] for c in grid[-2::-1]] + [v for v in grid[0][-2:0:-1]]
    t.add(vm.tube(rim + [rim[0]], .026, 6), gold)
    # The quilt inside, buttoned, and a pillow for the neck.
    for row in range(5):
        for i in range(5):
            a, y = 124 + 28 * i, .0 + .22 * row
            v = egg(a, y, -.050)
            t.add(vm.ellipsoid(.078, .092, .030, 8, 5), "7E9AD8" if (i + row) % 2 else "9DB6EA", k.place(v, (-math.sin(math.radians(a)), 0, -math.cos(math.radians(a)))))
    t.add(vm.ellipsoid(.235, .085, .075, 14, 7), "FFFBF0", tr(0, .84, -.235))
    # Outside: panel bands, team light, a small window, frost creeping up it.
    for y in (.12, .72):
        t.add(vm.tube([egg(a, y, .012) for a in range(108, 253, 12)], .014, 5), "B8C6E4")
    t.add(court.sheet([[egg(a, y, .016) for y in (.40, .435)] for a in range(110, 251, 10)], .010), "team")
    t.add(vm.tube([egg(a, 1.045, -.035) for a in range(120, 241, 12)], .018, 5), "team")
    t.add(vm.moved(vm.cylinder(.090, .090, .022, 18), rot(x=90)), gold, tr(0, .58, -.44))
    t.add(vm.moved(vm.cylinder(.068, .068, .012, 18), rot(x=90)), "9FE4FFg", tr(0, .58, -.455))
    for i, (a, y, r) in enumerate(((150, -.05, .13), (205, -.08, .15), (232, .0, .11), (128, .95, .10), (185, 1.02, .12), (222, .98, .09))):
        n = Vector((math.sin(math.radians(a)), .0, math.cos(math.radians(a))))
        t.add(ice.snowflake(r, .010, .010, ((.5, .34),), 6, 0), frost, k.place(egg(a, y, .010), n), flat=True)
    ice.icicles(t, [egg(a, -.18) for a in range(112, 250, 12)], .16, 4, .017)
    ice.snow(t, [((0, 1.075, -.235), (.20, .040, .10)), ((.12, 1.05, -.17), (.10, .04, .09)), ((-.12, 1.05, -.17), (.10, .04, .09))], cols=16, rows=6)
    # Nightcap: striped, its tip falling to his right.
    h = s.on("head")
    line = [Vector(v) for v in ((0, .10, -.02), (0, .20, -.03), (-.02, .29, -.05), (-.09, .345, -.075), (-.185, .325, -.085), (-.255, .240, -.075), (-.285, .130, -.055))]
    line = fur.smooth(line, 3)
    n = len(line) - 1
    radii = [lerp(.205, .022, (i / n) ** .85) for i in range(n + 1)]
    where = lambda co: min(range(n + 1), key=lambda i: (line[i] - Vector(co)).length_squared)
    h.add(vm.tube(line, .2, 16, radii), lambda co: ice.rgb("FFF6E0") if where(co) % 4 < 1 else ice.rgb("5B7FD0"))
    h.add(vm.moved(vm.torus(.200, .040, 24, 7), scl(1, 1, 1.04)), "FFFBF0", tr(0, .118, -.012) @ rot(x=-6))
    h.add(ice.fringe(ice.oval(0, .030, .030, 9), ice.away, (0, -1, 0), .06, .03, True, .8), "FFFBF0", tr(-.288, .135, -.055))
    h.add(vm.ellipsoid(.052, .052, .052, 9, 6), "FFFBF0", tr(-.290, .100, -.052))
    # The mask he slept in, pushed up on the cap's brim.
    for q in (1, -1):
        h.add(vm.ellipsoid(.070, .046, .020, 12, 5), "F2A93C", tr(.076 * q, .155, .205) @ rot(y=18 * q, x=-14))
        h.add(vm.tube([Vector((math.cos(a) * .036, math.sin(a) * .020, .020)) for a in [math.radians(x) for x in range(200, 341, 20)]], .006, 4), "4A3A20n", tr(.076 * q, .162, .205) @ rot(y=18 * q, x=-14))
    clock(s)
    s.band("arm_l", (0, -.27, 0), .135)
    # A blanket still over the left shoulder, frozen at the edge.
    a = s.on("arm_l")
    a.add(ice.fringe(ice.oval(-.02, .125, .130, 16), ice.away, (0, -1, 0), .07, .02, True, .8), frost)


# ------------------------------------------------------------------ form 2

def armor(s):
    low, high = "2C6CC0", "E4F6FF"
    t = s.on("torso")
    # The shell, burst: a shard each side and a collar of broken pieces.
    for a0, a1, y0, y1 in ((106, 152, -.10, .92), (208, 254, -.10, .92)):
        grid = shell(t, a0, a1, y0, y1, 6, 8, .11, "BFDCF4", "35589C")
    for i, (a, y, ln, r) in enumerate(((112, .94, .22, .045), (136, .98, .28, .050), (224, .98, .28, .050), (248, .94, .22, .045), (150, .55, .20, .045), (210, .55, .20, .045), (118, -.08, .16, .04), (242, -.08, .16, .04))):
        n = Vector((math.sin(math.radians(a)), (1.4 if y > .9 else -1 if y < 0 else .3), math.cos(math.radians(a)) * .5))
        ice.crystal(t, egg(a, y, -.03), n, ln, r, low, high, 6, 25 * i)
    # Between them, a spine of ice with the team's light behind it.
    t.add(k.block(.24, .62, .07, .02, (.8, 1)), "3E68AC", tr(0, .42, -.235), flat=True)
    for i in range(5):
        y = .16 + .135 * i
        t.add(k.shard([(-.090, .0, 0), (.090, 0, 0), (0, .110, -.05), (0, -.055, -.03), (0, .02, -.15), (0, .02, .02)], .004), ice.fade(low, high, 0, .10), tr(0, y, -.255), flat=True)
    for q in (1, -1):
        s.light("torso", (.105 * q, .42, -.276), .42, (0, 0, 90), .028)
    # A breastplate in facets over the suit.
    pts = {}
    for q in (1, -1):
        for o, d in ((((.012, .66), (.215, .70), (.245, .54), (.150, .40), (.012, .44)), .055), (((.012, .425), (.140, .385), (.185, .26), (.012, .20)), .045)):
            o = [(x * q, y - .50) for x, y in o]
            t.add(k.plate(o if q < 0 else o[::-1], d, .014), ice.fade(low, high, -.30, .22), tr(0, .50, .195), flat=True)
    # Helm: a crest, cheek guards and spikes swept back.
    h = s.on("head")
    for i, (y, z, ln, a) in enumerate(((.165, .13, .20, 62), (.195, .05, .27, 78), (.200, -.05, .28, 100), (.170, -.14, .24, 125), (.10, -.19, .18, 150))):
        d = Vector((0, math.sin(math.radians(a)), math.cos(math.radians(a))))
        ice.crystal(h, Vector((0, y, z)) - d * .03, d, ln, .040, low, high, 6, 30)
    for q in (1, -1):
        for y, z, ln, d in ((.10, .04, .24, (.75, .75, -.55)), (.02, -.02, .20, (.85, .25, -.75)), (-.07, -.02, .15, (.8, -.25, -.7))):
            ice.crystal(h, (.185 * q, y, z), (d[0] * q, d[1], d[2]), ln, .038, low, high, 6, 15)
        h.add(k.shard([(.205 * q, .06, .10), (.205 * q, -.10, .06), (.120 * q, -.19, .20), (.150 * q, -.04, .20), (.215 * q, -.03, .15)], .003), "BFE2F8", flat=True)
    # Pauldrons, elbows, knees and a rim of ice round the pod lid he carries.
    for name, q in (("arm_l", 1), ("arm_r", -1)):
        p = s.on(name)
        for j, (deg, up, ln, r) in enumerate(((90, .8, .24, .060), (30, .6, .18, .046), (150, .6, .18, .046))):
            a = math.radians(deg)
            d = Vector((math.sin(a) * q, up, math.cos(a)))
            ice.crystal(p, Vector((.02 * q, .05, 0)) + d.normalized() * .05, d, ln, r, low, high, 6, 20 * j)
        ice.crystal(p, (.07 * q, -.26, -.05), (.5 * q, -.1, -1), .15, .038, low, high)
    for name, q in (("leg_l", 1), ("leg_r", -1)):
        p = s.on(name)
        ice.cluster(p, (.0, -.42, .13), (.1 * q, .5, 1), .13, 4, 3 + q, .7, low, high)
        ice.crystal(p, (.10 * q, -.62, -.02), (.9 * q, .6, -.3), .14, .036, low, high)
    l = s.on("_lid")
    for i in range(16):
        a = 2 * math.pi * i / 16
        d = Vector((-.12, math.cos(a), math.sin(a)))
        ice.crystal(l, (-.045, math.cos(a) * .385, math.sin(a) * .275), d, .13 if i % 2 else .20, .036, low, high, 6, 10 * i)
    for y in (.335, -.120):
        s.light("_lid", (-.128, y, 0), .24, (0, 90, 0), .034)
    s.band("arm_l", (0, -.29, 0), .140)
    clock(s, True)


# ------------------------------------------------------------------ form 3

def skull(p):
    q = k.mirror(p)
    d = k.ell(p, (0, .165, -.05), (.225, .150, .230))
    d = k.su(d, k.ell(p, (0, .165, .215), (.120, .072, .215)), .07)
    d = k.su(d, k.ell(q, (.105, .235, .110), (.062, .044, .120)), .035)     # brows
    d = k.su(d, k.ell(q, (.185, .105, .02), (.060, .065, .120)), .05)       # cheekbones
    d = k.su(d, k.ell(q, (.052, .200, .385), (.040, .034, .045)), .025)     # nose
    d = k.ss(d, k.ell(q, (.138, .175, .135), (.048, .040, .062)), .018)     # sockets
    d = k.ss(d, k.ell(q, (.045, .222, .425), (.018, .016, .026)), .010)
    return np.maximum(d, .098 - p[:, 1])


def skull_paint(p):
    y, z = p[:, 1], p[:, 2]
    c = np.tile(k.srgb("CBE6F8"), (len(p), 1))
    c = k.mix(c, k.srgb("F6FCFF"), k.step(.18, .28, y) * .9)
    c = k.mix(c, k.srgb("6AA6DC"), k.step(.15, .09, y) * .85)
    q = np.abs(p[:, 0])
    hole = np.hypot((q - .145) * .9, (y - .175) * 1.2, )
    c = k.mix(c, k.srgb("142250"), k.step(.056, .036, hole) * k.step(.05, .08, z) * k.step(.22, .19, z))
    c = k.mix(c, k.srgb("142250"), k.step(.026, .014, np.hypot(q - .045, y - .222)) * k.step(.39, .41, z))
    lines = .5 + .5 * np.sin(z * 70 + q * 30)
    return c * (1 - .13 * lines * k.step(.24, .16, y))[:, None]


def dragon(s):
    low, high = "2A62C4", "DDF4FF"
    horns = ["9FD0F4", "4C8CDC", "1E3C8C", "101E50"]
    j = s.on("_jaw", like="head")
    j.add(k.sculpt(skull, (0, .165, .08), [360 * i / 34 for i in range(34)], [lerp(-62, 84, i / 13) for i in range(14)], .55), k.paint(skull_paint))
    for q in (1, -1):
        j.add(vm.ellipsoid(.024, .020, .024, 8, 5), "8FF4FFg", tr(.128 * q, .175, .145))
        for pts, r in ((((.10, .27, .02), (.17, .36, -.06), (.23, .41, -.19), (.24, .46, -.32)), .052), (((.19, .20, -.05), (.28, .22, -.13), (.34, .20, -.24), (.35, .24, -.33)), .038), (((.20, .11, -.02), (.27, .07, -.08), (.31, .03, -.17)), .028)):
            bm, paint = fur.horn([(x * q, y, z) for x, y, z in pts], r, .005, horns, 8, 4, .22)
            j.add(bm, paint)
        # Teeth down the sides of the snout, clear of the visor's light.
        for i in range(7):
            z = lerp(.395, .10, i / 6)
            x = lerp(.060, .185, (i / 6) ** 1.1)
            ln = .105 if i in (1, 6) else .060
            j.add(vm.tube([(x * q, .115, z), (x * q * 1.02, .115 - ln * .55, z + .006), (x * q, .115 - ln, z - .004)], .015, 5, [.015, .011, .001]), "F6FCFFb")
    for i in range(5):
        z = lerp(.20, -.22, i / 4)
        y = (.255, .295, .312, .295, .235)[i]
        j.add(k.shard([(-.020, 0, .04), (.020, 0, .04), (0, .0, -.07), (0, .085 + .02 * (i % 2), -.055), (0, -.02, 0)], .002), ice.fade(low, high, 0, .08), tr(0, y - .012, z), flat=True)
    wings(s)
    # Scales down the chest and the back, a cold heart in the middle.
    t = s.on("torso")
    for row in range(7):
        y = .64 - .085 * row
        n = 7 if row % 2 else 6
        for i in range(n):
            a = math.radians((i - (n - 1) / 2) * 19)
            x, z = math.sin(a) * lerp(.300, .275, row / 6), math.cos(a) * lerp(.205, .230, row / 6)
            t.add(k.shard([(-.050, .05, 0), (.050, .05, 0), (.042, -.02, .012), (-.042, -.02, .012), (0, -.075, .020), (0, .0, .034)], .003), ice.fade(("1E4AA8", "2A62C4", "3C7CD8")[row % 3], ("7FC4F4", "A8DCFA", "CDEEFF")[(row + i) % 3], -.07, .05), tr(x, y, z) @ rot(y=math.degrees(a)), flat=True)
    t.add(k.shard([(-.055, .02, 0), (.055, .02, 0), (0, .085, 0), (0, -.095, 0), (0, 0, .035), (0, 0, -.02)], .004), "8FF4FFg", tr(0, .52, .262), flat=True)
    for i in range(5):
        y = .66 - .15 * i
        t.add(k.shard([(-.036, .05, .02), (.036, .05, .02), (0, -.09, .01), (0, .085, -.17 + .012 * i), (0, 0, .03)], .003), ice.fade(low, high, -.02, .09), tr(0, y, -.205), flat=True)
    for q in (1, -1):
        s.light("torso", (.075 * q, .36, -.226), .42, (0, 0, 90), .024)
    # Shoulder of scales and horn, a claw for a hand, spurs on the boots.
    for name, q in (("arm_l", 1), ("arm_r", -1)):
        p = s.on(name)
        for r, (y, rad, ln) in enumerate(((-.06, .150, .12), (.03, .135, .12), (.10, .095, .11))):
            for i in range(7):
                a = math.radians(90 * q + (i - 3) * 30 + 15 * (r % 2))
                p.add(k.shard([(-.045, .045, 0), (.045, .045, 0), (0, -ln * .7, .028), (0, .0, .030), (0, .02, -.015)], .003), ice.fade(low, "BFE6FA", -.08, .05), tr(math.sin(a) * rad, y, math.cos(a) * rad) @ rot(y=math.degrees(a)) @ rot(x=-14 * r), flat=True)
        bm, paint = fur.horn([(.08 * q, .10, 0), (.17 * q, .20, -.02), (.21 * q, .30, -.07)], .036, .004, horns, 7, 4, .2)
        p.add(bm, paint)
    c = s.on("hand_l")
    for i, z in enumerate((-.045, .0, .045)):
        c.add(vm.tube([(.0, -.09, z), (.022, -.16, z * 1.3), (-.012, -.235, z * 1.4)], .022, 6, [.024, .018, .001]), "EAF8FFb")
    c.add(vm.tube([(-.02, -.03, .06), (-.06, -.09, .10), (-.075, -.15, .085)], .02, 6, [.022, .016, .001]), "EAF8FFb")
    for name in ("leg_l", "leg_r"):
        p = s.on(name)
        for i in range(3):
            p.add(k.shard([(-.060 + .008 * i, .05, 0), (.060 - .008 * i, .05, 0), (0, -.085, .012), (0, 0, .040), (0, .02, -.02)], .003), ice.fade(low, "CDEEFF", -.08, .05), tr(0, -.40 - .085 * i, .135 - .004 * i), flat=True)
        for x in (-.06, 0, .06):
            p.add(vm.tube([(x, -.845, .19), (x * 1.1, -.85, .235), (x * 1.1, -.89, .262)], .02, 5, [.022, .015, .001]), "EAF8FFb")
    # The lid is a shield of scales round one open eye.
    l = s.on("_lid")
    for ring, (ry, rz, n) in enumerate(((.36, .255, 16), (.265, .180, 12), (.175, .115, 8))):
        for i in range(n):
            a = 2 * math.pi * (i + .5 * (ring % 2)) / n
            m = tr(-.075 - .012 * ring, math.cos(a) * ry, math.sin(a) * rz) @ rot(x=math.degrees(a)) @ rot(y=-90)
            l.add(k.shard([(-.052, -.05, 0), (.052, -.05, 0), (0, .085, .004), (0, .0, .036), (0, -.03, -.01)], .003), ice.fade("1E4AA8", ("A8DCFA", "7FC4F4", "CDEEFF")[ring], -.05, .08), m, flat=True)
    l.add(vm.ellipsoid(.030, .110, .070, 12, 7), "8FF4FFg", tr(-.090, 0, 0))
    l.add(vm.ellipsoid(.014, .100, .018, 8, 6), "0E1A44n", tr(-.115, 0, 0))
    s.light("_lid", (-.112, .185, 0), .17, (0, 90, 0), .026)
    s.light("_lid", (-.112, -.185, 0), .17, (0, 90, 0), .026)
    # Tail: links of ice, each with its spike.
    p = s.on("_tail")
    pts = [Vector(v) for v in ((0, .02, .03), (0, -.10, -.09), (0, -.27, -.17), (0, -.45, -.20), (.02, -.60, -.27), (.05, -.66, -.37))]
    line = fur.smooth(pts, 3)
    p.add(vm.tube(line, .06, 8, [lerp(.075, .012, i / (len(line) - 1)) for i in range(len(line))]), ice.fade("7FC4F4", "24408C", -.7, 0))
    for i in range(1, len(line) - 1, 2):
        d = (line[i + 1] - line[i - 1]).normalized()
        up = Vector((0, d.z, -d.y)) if d.y < 0 else Vector((0, 1, 0))
        ice.crystal(p, line[i], Vector((0, -d.z, d.y)) + d * .5, lerp(.13, .07, i / len(line)), .024, low, high, 5)
    ice.crystal(p, line[-1], line[-1] - line[-3], .15, .038, low, high, 4, 45, .3)


def web(p, top, bottom, sag, looks):
    """A sheet of ice skin between two lines, its lower edge scalloped."""
    n = len(top) - 1
    grid = []
    for i in range(n + 1):
        t = i / n
        a, b = Vector(top[i]), Vector(bottom[i])
        b = b.lerp(a, sag * math.sin(math.pi * t))
        grid.append([a.lerp(b, j / 5) + Vector((0, 0, -.045 * math.sin(math.pi * t) * math.sin(math.pi * j / 5))) for j in range(6)])
    p.add(court.sheet(grid, .010), looks)


def wings(s):
    """Two wings of ice skin on fingers of bone."""
    ribs = ["DDF4FF", "9FD4F8", "4C8CDC"]
    for name, tip, q in (("_wing_l", "_tip_l", 1), ("_wing_r", "_tip_r", -1)):
        p, o = s.on(name), s.on(tip)
        v = lambda x, y, z: Vector((x * q, y, z))
        run = lambda a, b, n=8, bow=0.0: [a.lerp(b, i / n) + Vector((0, bow * math.sin(math.pi * i / n), 0)) for i in range(n + 1)]
        arm = [v(0, 0, 0), v(.10, .20, -.03), v(.25, .33, -.07), v(.40, .44, -.10)]
        bm, paint = fur.horn(arm, .046, .034, ribs[::-1], 8, 4)
        p.add(bm, paint)
        low = v(.375, -.42, -.10)
        web(p, fur.smooth(arm, 3)[:10], run(v(.03, -.36, -.03), low, 9), .30, ice_skin)
        f0, f1, f2 = v(.30, .16, -.05), v(.33, -.30, -.03), v(-.02, -.86, .0)
        root = v(0, 0, 0)
        for end, r, bow in ((f0, .028, .06), (f1, .024, .07), (f2, .024, .0)):
            pts = run(root, end, 5, bow)
            o.add(vm.tube(pts, r, 6, [lerp(r, .004, i / 5) for i in range(6)]), "BFE4FA")
        web(o, run(root, f0, 8, .06), run(root + (f1 - root) * .02, f1, 8, .07), .0, ice_skin)
        fan = lambda a, b, ba, bb: ([root.lerp(a, .04 + .0 * i) for i in range(9)], [a.lerp(b, i / 8) for i in range(9)])
        top, bot = fan(f1, f2, 0, 0)
        web(o, top, bot, .30, ice_skin)
        # Claw at the wrist and at the finger's end, team light along the arm.
        bm, paint = fur.horn([v(-.01, .01, .0), v(-.02, .10, .03), v(-.07, .17, .05)], .030, .002, ["9FD0F4", "1E3C8C"], 7, 3)
        o.add(bm, paint)
        for z in (-.050, .046):
            p.add(vm.tube([w + Vector((0, .0, z)) for w in fur.smooth(arm, 3)[2:9]], .013, 5), "team")


def ice_skin(co):
    return court.blend("B8E4FC", "2E62C8", smoothstep(.35, -.85, co[1]))
