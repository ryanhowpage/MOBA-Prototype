"""Angler's Light (Deep Space): Photon.

The keeper of a lighthouse that sank. A yellow slicker over the armor, its lower
half in two panels (_skirt_f, _skirt_b), a sou'wester (_hat) with its brim
turned up over the lens visor, and an anglerfish's lure growing out of it on a
jointed stalk (_lure, _lure_tip) with the lamp (_lamp) at the end. Scallop
shells for mirrors, weed under the hem, coral wherever it liked.
"""

import math

import vm
from skinkit import Skin
from skins import _sea_life as sea
from vm import Vector, lerp, rot, smoothstep, tr
from voyagers import o6kit as k

YELLOW, DEEP, PALE = "FFD026", "E89A10", "FFF08A"
LINING, BRASS, DARK = "3A3420", "E0A83C", "16242E"
SKIN = ["123A44", "1F6E74", "46B4A8"]
WEED = ["155240", "2F9468", "9AD86A"]
PINK, PURPLE, ORANGE = ["B8325E", "FF6E92", "FFD0D6"], ["5A3AA8", "9A74F0", "DCC8FF"], ["C85A1E", "FF9E48", "FFE0A0"]

BODY = k.Skin([(.800, .150, .150), (.755, .198, .165), (.70, .222, .176), (.60, .226, .188), (.48, .222, .194), (.34, .218, .188), (.20, .220, .184), (.09, .222, .184)], 2.25)
SKIRT = k.Skin([(.135, .220, .182), (.02, .246, .210), (-.12, .282, .248), (-.27, .318, .288), (-.43, .350, .322)], 2.1)


def oilskin(co):
    """Yellow oilcloth, deeper in its folds and near the hem, salt pale on top."""
    a = math.atan2(co[0], co[2])
    f = .5 + .5 * math.sin(a * 8 + .6)
    c = sea.blend(sea.rgb(YELLOW), sea.rgb(DEEP), .10 + .34 * f * smoothstep(.45, -.40, co[1]))
    return sea.blend(c, sea.rgb(PALE), .5 * smoothstep(.45, .75, co[1]))


def crust(s, node, p, n, r, weights=None):
    bm, paint = sea.barnacle(r, 1.0, 5)
    sea.put(s, node, bm, paint, local=k.place(Vector(p), Vector(n)) @ rot(x=90), ink=False, weights=weights)


def sheet(pen, g, thick, paint=oilskin, lining=LINING):
    out, inside = k.shell(g, thick)
    pen.add(out, paint)
    pen.add(inside, lining + "n")


def tape(pen, body, y, yaws, wide=.050, lift=.010):
    """Reflective tape sewn round the coat, its middle lit in the team's color."""
    at = [body.around(a, y, lift) for a in yaws]
    pen.add(vm.ribbon([p for p, _ in at], [n for _, n in at], wide, .008), "D9DEE2n")
    at = [body.around(a, y, lift + .003) for a in yaws]
    pen.add(vm.ribbon([p for p, _ in at], [n for _, n in at], wide * .46, .008), "team")


def buckle(pen, p, n):
    """A brass clasp: a plate, a hook and a ring."""
    m = k.place(p, n)
    pen.add(k.bar(.060, .032, .010), BRASS + "m", local=m, flat=True)
    pen.add(vm.tube([Vector((-.028, 0, .008)), Vector((.0, .0, .020)), Vector((.030, 0, .008))], .007, 4), "FFE08Amn", local=m)


def coat(s):
    t = s.on("torso")
    yaws = [18 * i for i in range(21)]
    sheet(t, [[BODY.around(a, y)[0] for y in (.09, .30, .50, .64, .72, .800)] for a in yaws], .012)
    # The storm flap down the front, with its clasps.
    flap, inside = BODY.sheet(-9, 13, (.10, .22, .36, .50, .62, .70), .014, .012, 4)
    t.add(vm.merge(flap, inside), oilskin)
    for y in (.155, .375, .505, .635):
        buckle(t, *BODY.around(-7, y, .020))
    tape(t, BODY, .270, yaws, lift=.021)
    # A tall collar standing round the helmet, open at the front.
    g = []
    for i in range(17):
        a = math.radians(lerp(30, 330, i / 16))
        d = Vector((math.sin(a), 0, math.cos(a)))
        g.append([Vector((d.x * r, y, d.z * r * .96 - .004)) for r, y in ((.168, .765), (.188, .790), (.202, .822 - .012 * math.cos(a)))])
    sheet(t, g, .012)
    # A cape over the shoulders: it hides the joins of the sleeves.
    g = []
    for a in yaws:
        d = Vector((math.sin(math.radians(a)), 0, math.cos(math.radians(a))))
        side = abs(d.x) ** 1.5
        g.append([Vector((d.x * r, y, d.z * rz)) for r, rz, y in ((.166, .158, .798), (.235, .186, .765), (.290, .205, .715 + .010 * side), (lerp(.262, .350, side), .216, .628 - .012 * math.cos(math.radians(a) * 8)))])
    sheet(t, g, .010)
    t.add(vm.tube([c[-1] for c in g], .0055, 4), DEEP + "n")
    # Its hem carries a second lit line, seen from every side.
    ring = [c[2].lerp(c[3], .62) for c in g]
    n = [Vector((p.x, .10, p.z)).normalized() for p in ring]
    t.add(vm.ribbon([p + q * .005 for p, q in zip(ring, n)], n, .020, .006), "team")
    # Pockets.
    for q in (-1, 1):
        out, inside = BODY.sheet([q * 34, q * 34], [q * 64, q * 64], (.205, .155), .016, .012, 4)
        t.add(vm.merge(out, inside), YELLOW)
    # A life buoy's rope and a gutting knife's worth of keepsakes: a net float on his left hip.
    t.add(vm.ellipsoid(.046, .046, .046, 12, 8), "2E8C86cn", local=tr(.250, .175, .075))
    for a in (0, 60, 120):
        t.add(vm.torus(.0475, .0042, 12, 3), "C9A46An", local=tr(.250, .175, .075) @ rot(x=90) @ rot(z=a))
    t.add(vm.tube([Vector((.225, .275, .080)), Vector((.246, .250, .078)), Vector((.250, .222, .075))], .005, 4), "C9A46An")


def skirt(s):
    b = s.b
    ys = (.135, .01, -.14, -.29, -.43)
    for node, a0, a1 in (("_skirt_f", 100, -100), ("_skirt_b", 92, 268)):
        dy = (b.mat(node).inverted() @ b.mat("hips") @ Vector((0, 0, 0))).y

        def share(co, dy=dy):
            return .55 * smoothstep(-.02, -.42, co.y - dy)
        w = vm.blend((vm.rigid(b.bone(node)), lambda co, f=share: 1 - f(co)),
                     (vm.rigid(b.bone("leg_l", "thigh")), lambda co, f=share: f(co) * smoothstep(-.12, .12, co.x)),
                     (vm.rigid(b.bone("leg_r", "thigh")), lambda co, f=share: f(co) * (1 - smoothstep(-.12, .12, co.x))))
        yaws = [lerp(a0, a1, i / 14) for i in range(15)]
        lift = 0.0 if node == "_skirt_f" else -.012
        fold = lambda a, y: lift + .014 * math.sin(math.radians(a) * 8 + .6) * smoothstep(.02, -.42, y)
        pen = s.on(node, w, "hips")
        sheet(pen, [[SKIRT.around(a, y, fold(a, y))[0] for y in ys] for a in yaws], .012)
        at = [SKIRT.around(a, -.345, fold(a, -.345) + .008) for a in yaws]
        pen.add(vm.ribbon([p for p, _ in at], [n for _, n in at], .050, .008), "D9DEE2n")
        at = [SKIRT.around(a, -.345, fold(a, -.345) + .011) for a in yaws]
        pen.add(vm.ribbon([p for p, _ in at], [n for _, n in at], .023, .008), "team")
        pen.add(vm.tube([SKIRT.around(a, -.43, fold(a, -.43))[0] for a in yaws], .009, 4), DEEP + "n")
        if node == "_skirt_f":
            at = [SKIRT.around(3, y, .010) for y in (.12, .0, -.14, -.29, -.42)]
            pen.add(vm.ribbon([p for p, _ in at], [n for _, n in at], .056, .010), YELLOW)
            for y in (.045, -.085, -.215):
                buckle(pen, *SKIRT.around(-3, y, .016))
            spots = ((38, -.20, .030), (47, -.245, .022), (33, -.265, .018), (-52, -.08, .028), (-60, -.13, .020))
        else:
            spots = ((150, -.22, .030), (160, -.27, .020), (214, -.12, .026), (222, -.16, .018))
        inv = b.mat(node).inverted() @ b.mat("hips")
        for a, y, r in spots:
            p, n = SKIRT.around(a, y, fold(a, y) + .002)
            bm, paint = sea.barnacle(r, 1.0, 5)
            sea.put(s, node, bm, paint, local=inv @ k.place(p, n) @ rot(x=90), weights=w, ink=False)


def sleeves(s):
    for arm, q in (("arm_l", 1), ("arm_r", -1)):
        p = s.on(arm)
        p.add(vm.loft([(.050, .070, .078, 2.2), (-.06, .090, .096, 2.2), (-.20, .088, .094, 2.2), (-.34, .090, .096, 2.2), (-.470, .098, .104, 2.2)], 16, cap0=.4, cap1=0), oilskin)
        p.add(vm.loft([(-.430, .108, .114, 2.2), (-.495, .114, .120, 2.2), (-.505, .108, .114, 2.2)], 16, cap0=0, cap1=0), DEEP)
        p.add(vm.band(-.405, -.365, .099, .105, 2.2, .010, 18), "D9DEE2n")
        p.add(vm.band(-.394, -.376, .1015, .1075, 2.2, .010, 18), "team")
        crust(s, arm, (.095 * q, -.16, .02), (q, .1, .2), .022)
        crust(s, arm, (.092 * q, -.20, .035), (q, 0, .3), .016)


# ------------------------------------------------------------------ the hat and its lure

def hat_grid():
    """Columns of the sou'wester: from the crown out over the rim to the brim's edge."""
    g = []
    n = 30
    for i in range(n + 1):
        a = 2 * math.pi * i / n
        d = Vector((math.sin(a), 0, math.cos(a)))
        front = smoothstep(.10, .85, d.z)
        back = smoothstep(.2, -1.0, d.z)
        seam = 1.0 - .030 * (i % 5 == 0)
        rim = lerp(lerp(.030, -.030, back), .098, front)
        rx, rz = .188, .198
        col = [Vector((d.x * .052 * seam, .232, d.z * .055)), Vector((d.x * .118 * seam, .206, d.z * .125)), Vector((d.x * .168 * seam, .150 + .01 * front, d.z * .178)), Vector((d.x * rx, rim, d.z * rz))]
        out = lerp(lerp(.085, .185, back), .050, front)
        fall = lerp(lerp(-.045, -.150, back), .072, front)
        for t in (.5, 1.0):
            col.append(Vector((d.x * (rx + out * t), rim + fall * t ** 1.4, d.z * (rz + out * t))))
        g.append(col)
    return g


def hat(s):
    h = s.on("_hat")
    g = hat_grid()
    out, inside = k.shell(g, .010)
    h.add(out, lambda co: sea.blend(sea.rgb(YELLOW), sea.rgb(DEEP), .45 * smoothstep(.02, -.17, co[1]) + (.25 if abs(co[0]) < .012 else .0)))
    h.add(inside, LINING + "n")
    h.add(vm.tube([c[-1] for c in g], .0075, 4), DEEP + "n")
    h.add(vm.cylinder(.054, .050, .016, 14), DEEP, local=tr(0, .234, 0))
    # A lit band round the crown.
    band = [c[2].lerp(c[3], .45) for c in g]
    nrm = [Vector((p.x, .02, p.z)).normalized() for p in band]
    h.add(vm.ribbon([p + q * .010 for p, q in zip(band, nrm)], nrm, .034, .008), DARK + "n")
    h.add(vm.ribbon([p + q * .013 for p, q in zip(band, nrm)], nrm, .017, .008), "team")
    for p, up, size, stops, seed in (((-.150, .135, -.03), (-1, 1.0, -.1), .30, PINK, 3), ((.150, .130, .035), (.9, 1.0, .1), .24, PURPLE, 9), ((.115, .165, -.09), (.6, 1.0, -.7), .22, ORANGE, 14)):
        bm, paint = sea.coral(p, up, size, stops, seed=seed, levels=2 if seed != 14 else 1, r=.022)
        sea.put(s, "_hat", bm, paint)
    bm, paint = sea.starfish(.050, ("FF9E7A", "D8486A"), h=.30)
    sea.put(s, "_hat", bm, paint, local=k.place(Vector((-.085, .180, .125)), Vector((-.5, .7, 1))) @ rot(z=12))
    for p, n, r in (((.075, .190, .115), (.4, 1, .6), .022), ((.105, .165, .130), (.6, .8, .8), .016), ((-.10, -.085, -.29), (-.2, 1, -.6), .024), ((-.05, -.10, -.31), (-.1, 1, -.6), .017)):
        crust(s, "_hat", p, n, r)
    lure(s)


def lure(s):
    """The stalk is one skin over two joints."""
    b = s.b
    pts = [Vector(p) for p in ((0, .012, 0), (0, .10, -.035), (0, .22, -.035), (0, .33, .020), (0, .40, .10), (0, .445, .22), (0, .450, .34), (0, .425, .435), (0, .392, .478))]
    bend = 4 * 3
    line = sea.smooth(pts, 3)
    n = len(line) - 1
    radii = [lerp(.030, .011, (i / n) ** .7) * (1.10 if i % 2 else .96) for i in range(n + 1)]

    def along(co):
        return min(range(n + 1), key=lambda i: (line[i] - co).length_squared)
    w = vm.blend((vm.rigid(b.bone("_lure")), lambda co: 1 - smoothstep(bend - 2, bend + 2, along(co))), (vm.rigid(b.bone("_lure_tip")), lambda co: smoothstep(bend - 2, bend + 2, along(co))))
    sea.put(s, "_lure", vm.tube(line, .03, 8, radii), lambda co: sea.ramp(SKIN, along(co) / n), weights=w)
    for i in range(3, n - 1, 3):
        d = Vector((1 if i % 2 else -1, .3, 0)).normalized()
        sea.put(s, "_lure", vm.ellipsoid(.009, .009, .009, 7, 5), "7AF0D8", weights=w, local=tr(*(line[i] + d * radii[i])), ink=False)
    p = s.on("_lamp")
    # The lamp itself: a clear bulb with a lit heart, held by a little hand of skin.
    p.add(vm.ellipsoid(.050, .056, .050, 10, 7), "4AD8C8g", local=tr(0, -.075, 0))
    p.add(vm.ellipsoid(.084, .090, .084, 14, 8), "7AF0E0a", local=tr(0, -.078, 0))
    sea.put(s, "_lamp", vm.lathe([(.013, .040), (.020, .018), (.046, -.004), (.050, -.018), (.028, -.022)], 12), SKIN[1])
    for i in range(5):
        a = 2 * math.pi * i / 5
        d = Vector((math.sin(a), 0, math.cos(a)))
        pts = [d * .036 + Vector((0, -.008, 0)), d * .082 + Vector((0, -.038, 0)), d * .094 + Vector((0, -.090, 0)), d * .074 + Vector((0, -.140, 0)), d * .082 + Vector((0, -.168, 0))]
        sea.put(s, "_lamp", vm.tube(pts, .01, 5, [.012, .011, .009, .006, .003]), lambda co: sea.ramp(SKIN, .3 - co[1] * 4))


def weed(s):
    """Long fronds under the hem, and one thin tentacle with each bunch."""
    for i, (q, back) in enumerate(((-1, 0), (0, 1), (1, 0))):
        node = "_weed[%d]" % i
        for j, (dx, dz, ln, wide) in enumerate(((-.040, .010, .38, .044), (.034, -.012, .30, .038), (0, .035, .44, .050))):
            line = sea.smooth([Vector((dx, .02, dz)), Vector((dx * 1.3 + .018 * (-1) ** j, -ln * .33, dz + .016)), Vector((dx * 1.6 - .016 * (-1) ** j, -ln * .68, dz - .012)), Vector((dx * 1.8 + .010, -ln, dz + .008))], 2)
            m = len(line)
            out = Vector((q, 0, -back + .3)).normalized()
            bm = vm.ribbon(line, [out + Vector((.3 * math.sin(a * 1.5), 0, .3 * math.cos(a * 1.5))) for a in range(m)], wide, .006, [wide * (.40 + .70 * math.sin(math.pi * (.10 + .84 * a / (m - 1)))) for a in range(m)])
            sea.put(s, node, bm, lambda co, ln=ln: sea.ramp(WEED, -co[1] / ln))
        face = Vector((q, 0, -back)).normalized()
        o = face * .030
        pts = [o + Vector((0, .02, 0)), o + face * .010 + Vector((.01, -.14, .0)), o + face * .030 + Vector((-.012, -.28, .012)), o + face * .078 + Vector((0, -.365, .02)), o + face * .130 + Vector((0, -.355, .02)), o + face * .135 + Vector((0, -.310, .02))]
        bm, paint, line, radii = sea.tentacle(pts, .030, .007, SKIN, 6, 3)
        sea.put(s, node, bm, paint)


def mirrors(s):
    """Her two mirrors: scallop shells with a mother-of-pearl glass set in each."""
    for i in (0, 1):
        node = "_mirrors[%d]" % i
        bm, paint = sea.scallop(.36, 9, 62, .16, ("F08C78", "FFE9D4"), 4, .012, .045)
        sea.put(s, node, bm, paint, local=tr(0, -.185, -.062), metal=False)
        s.on(node).add(vm.ellipsoid(.112, .132, .010, 18, 4), "var:_mirror_mat", local=tr(0, .012, .030))
        s.on(node).add(vm.torus(.120, .010, 20, 4), BRASS + "m", local=tr(0, .012, .028) @ rot(x=90) @ vm.scl(1, 1, 1.16))
        sea.put(s, node, vm.lathe([(.0, -.02), (.040, -.012), (.046, .010), (.020, .028), (0, .030)], 8), "FFE9D4", local=tr(0, -.180, -.040) @ rot(x=90))


def lamp_gun(s):
    """The lamp room on her rifle, big as a ship's searchlight, tied on with rope."""
    p = s.on("_rifle")
    m = tr(0, .02, .86) @ rot(x=90)
    p.add(vm.lathe([(.075, -.060), (.112, -.020), (.128, .040), (.134, .046), (.134, .060), (.122, .060), (.118, .040), (.090, .000)], 22, False, False), BRASS + "m", local=m)
    p.add(vm.torus(.128, .008, 22, 4), "team", local=m @ tr(0, .030, 0))
    for i, z in enumerate((.36, .375, .39, .405)):
        p.add(vm.torus(.083, .0085, 14, 4), "C9A46A" if i % 2 else "B08A50", local=tr(0, .02, z) @ rot(x=90, y=4))
    crust(s, "_rifle", (.052, .080, .560), (.6, 1, 0), .022)
    crust(s, "_rifle", (.040, .092, .600), (.4, 1, 0), .015)
    bm, paint = sea.coral((-.045, .078, .50), (-.8, 1, .1), .15, PINK, seed=17, levels=2, r=.012)
    sea.put(s, "_rifle", bm, paint)


def build(b):
    s = Skin(b, __file__)
    s.body(drop=[53, 55, 56, 57, 14, 15, 16] + list(range(32, 53)) + list(range(58, 157)) + list(range(216, 220)) + [221, 222] + list(range(227, 231)) + list(range(233, 237)) + [238, 239] + [215, 232])
    coat(s)
    skirt(s)
    sleeves(s)
    hat(s)
    weed(s)
    mirrors(s)
    lamp_gun(s)
