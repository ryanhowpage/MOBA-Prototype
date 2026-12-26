"""Day And Night (Deep Space): Equinox.

One round mask in two halves over the sealed helmet: a gold sun with an open
eye and half a smile on the right, a silver moon with its eye shut on the left,
and the team's light down the seam. A robe of the same two halves, bell
sleeves, and a short cloak lined with the other half's color.
"""

import math

import vm
from skinkit import Skin
from skins import _sky as sky
from vm import Vector, lerp, rot, smoothstep, tr
from voyagers import equinox as eq, o6kit as k

DAY, NIGHT = -1, 1  # his right and left, as signs of X
CLOTH = {DAY: ("D8901C", "FFD25A"), NIGHT: ("141C56", "3A5AD0")}
LINING = {DAY: "FFF0C8", NIGHT: "0E1236"}
TRIM = {DAY: "FFF3CF", NIGHT: "C7D2F2m"}
METAL = {DAY: "F2C04Am", NIGHT: "C7D2F2m"}


def dye(s, y0, y1):
    return sky.fade(CLOTH[s][0], CLOTH[s][1], y0, y1)


def badge(pen, s, size, m):
    """A sunburst for Day, a five-pointed star for Night."""
    if s == DAY:
        pen.add(sky.star(size, .62, 10, .008), "FFF6DAbn", m, flat=True)
        pen.add(vm.ellipsoid(size * .40, size * .40, .010, 10, 4), "E08A1En", m)
    else:
        pen.add(sky.star(size * 1.05, .42, 5, .011), "EEF2FFbn", m, flat=True)


def mask(s):
    m = sky.Mask(.172, .188, .118, .10, .026)
    at = tr(0, .010, .066)
    for side, node in ((DAY, "_mask_sun"), (NIGHT, "_mask_moon")):
        pen = s.on(node, like="head")
        span = (-1.0, -.035) if side == DAY else (.035, 1.0)
        out, lining = m.shell(*span, nx=10, ny=20, thick=.016)

        def skin(co, side=side):
            v = Vector((co.x / m.r[0], co.y / m.r[1], 0))
            if side == DAY:
                blush = math.exp(-((v.x + .50) / .20) ** 2 - ((v.y + .24) / .15) ** 2)
                return sky.mix(sky.mix("F7C443", "DE9420", smoothstep(.3, 1.0, v.length)), "F07A2A", .55 * blush)
            return sky.mix("DCE6FF", "8FA2DC", smoothstep(.25, 1.0, v.length))
        pen.add(out, skin, at)
        pen.add(lining, "3A2A18" if side == DAY else "161A38", at)
        rim = []
        for i in range(17):
            a = math.pi * i / 16
            w = m.r[0] * (1 - m.chin * smoothstep(.1, -1.0, math.cos(a)))
            rim.append(Vector((side * max(math.sin(a) * w, .006), math.cos(a) * m.r[1], .003)))
        pen.add(vm.tube(rim, .0095, 5), METAL[side], at)
        dark, top, low = m.eye(side, 1.35, 0.0 if side == DAY else 1.0, .002, 5)
        ink = "3A1E0A" if side == DAY else "20285E"
        if side == DAY:
            pen.add(dark, ink + "n", at)
            p = m.on(side * m.r[0] * .42, m.r[1] * .085, .004)
            pen.add(vm.ellipsoid(.0165, .0165, .007, 12, 5), "FFF2B0g", at @ tr(*p))
            pen.add(vm.ellipsoid(.0065, .0065, .005, 8, 4), ink + "n", at @ tr(p.x, p.y, p.z + .006))
            pen.add(vm.tube(top, .005, 5, [.002, .004, .005, .006, .006, .006, .005, .004, .002]), ink + "n", at)
        else:
            pen.add(vm.tube(low, .006, 5, [.002, .005, .006, .0065, .0065, .0065, .006, .005, .002]), ink + "n", at)
            for i in (2, 4, 6):
                q = low[i]
                pen.add(vm.tube([q, q + Vector(((i - 4) * .004, -.020, .001))], .0035, 4, [.004, .0015]), ink + "n", at)
        pen.add(m.line([(side * x, y) for x, y in ((.14, .30), (.32, .41), (.55, .41), (.76, .30))], .0075, .001), ink + "n", at)
        # Half a mouth each: Day's turns up, Night's is asleep.
        mouth = ((.05, -.52), (.20, -.51), (.36, -.44), (.48, -.33)) if side == DAY else ((.05, -.52), (.16, -.50), (.28, -.52), (.36, -.545))
        pen.add(m.line([(side * x, y) for x, y in mouth], .0095, .001), "B4471E" if side == DAY else "3C4890", at)
        if side == DAY:
            # A curl on the cheek, and rays: long flames and short points by turns.
            curl = [(-.50 + .16 * (1 - i / 11) * math.cos(i * .62), -.25 + .15 * (1 - i / 11) * math.sin(i * .62)) for i in range(11)]
            pen.add(m.line(curl, .0050, .002), "C8641Cn", at)
            for i in range(9):
                a = 4 + 21.5 * i
                long = i % 2 == 0
                q = at @ rot(z=a) @ tr(0, .172, -.006) @ rot(x=-10)
                ray = sky.leaf(.150 if long else .096, .078 if long else .062, .016)
                if long:
                    ray = vm.deform(ray, lambda co: Vector((co.x + .012 * math.sin(co.y * 42), co.y, co.z)))
                pen.add(ray, "FFC933m" if long else "F09A24m", q, flat=True)
        else:
            q = at @ rot(z=90)
            c = sky.crescent(.262, .088, .040, -98, 98, 22)
            pen.add(c, "E6EDFFm", q @ tr(0, .012, -.010))
            for a, r in ((62, .010), (38, .013), (8, .009), (-26, .012), (-52, .008)):
                w = math.radians(a)
                pen.add(vm.ellipsoid(r, r, .006, 8, 4), "9FB0E0n", q @ tr(math.sin(w) * .218, -math.cos(w) * .218 + .012, .012))
            # A star on a thread from the upper horn.
            tip = Vector((.030, .262, -.004))
            pen.add(vm.tube([tip, tip + Vector((.055, .020, 0)), tip + Vector((.095, .002, 0))], .0035, 4), METAL[NIGHT], at)
            pen.add(sky.star(.030, .40, 5, .010), "FFFFFFbn", at @ tr(tip.x + .100, tip.y - .024, 0), flat=True)
    # The seam: the team's light from brow to chin.
    pen = s.on("head")
    pts = [m.on(0, y * m.r[1], -.002) for y in (.985, .86, .66, .45, .28, .1, -.06, -.18, -.27, -.40, -.60, -.80, -.97)]
    pen.add(vm.tube(pts, .0100, 6), "team", at)
    pen.add(sky.star(.030, .34, 4, .010, 1.3), "FFFFFFbn", at @ tr(*m.on(0, .72 * m.r[1], .008)), flat=True)


def bodice(s):
    B = eq.BODY
    pen = s.on("torso")
    ys = [.735, .690, .620, .520, .420, .320, .220, .130]
    for d in (DAY, NIGHT):
        # Lapels fall away from the clasp at the throat.
        inner = [30, 20, 11, 4, 1, 1, 1, 1]
        out, _ = B.sheet([d * a for a in inner], [d * 179.5] * 8, ys, .016, .022, 13)
        pen.add(out, dye(d, .10, .70))
        edge = [B.around(d * a, y, .026)[0] for a, y in zip(inner, ys)]
        pen.add(vm.tube(edge, .0125, 5), TRIM[d])
        for a, y, size in ((38, .605, .044), (30, .455, .036), (150, .33, .040)):
            q, n = B.around(d * a, y, .027)
            badge(pen, d, size, k.place(q, n))


def robes(s):
    for d, node in ((DAY, "_robe_r"), (NIGHT, "_robe_l")):
        pen = s.on(node, sky.follow(s.b, node, "hips", -.74, -.06, .46), like="hips")
        at = sky.hang(d * 2.5, d * 178, .115, -.74, (.212, .166), (.318, .288), 5, .015, None, .8)
        sky.cloth(pen, at, 20, 7, dye(d, -.72, .05), LINING[d], None)
        pen.add(sky.strip(at, .005, .995, .925, .985, 24, .002, .009), TRIM[d])
        pen.add(sky.strip(at, .005, .995, .870, .892, 24, .003, .007), "team")
        pen.add(vm.tube([at(.004, j / 7, .008) for j in range(8)], .011, 5), TRIM[d])
        for u, t, size in ((.105, .34, .042), (.20, .64, .050), (.42, .46, .046), (.50, .74, .038), (.74, .58, .048), (.88, .34, .040)):
            badge(pen, d, size, sky.pin(at, u, t, .014))


def belt(s):
    """A white girdle over both halves, with the team's light in it."""
    pen = s.on("hips")
    pen.add(vm.band(.055, .150, .238, .192, 2.3, .020, 30), "FFF3CF")
    pen.add(vm.band(.084, .120, .245, .199, 2.3, .012, 30), "team")
    for d in (DAY, NIGHT):
        half = [(0, .052)] + [(d * math.sin(math.radians(a)) * .052, math.cos(math.radians(a)) * .052) for a in range(30, 180, 30)] + [(0, -.052)]
        pen.add(k.plate(half if d == DAY else half[::-1], .022, .004), METAL[d], tr(0, .102, .204))


def sleeves(s):
    for d, node, arm in ((DAY, "_sleeve_r", "arm_r"), (NIGHT, "_sleeve_l", "arm_l")):
        pen = s.on(node, like=arm)
        grid, n, m = [], 16, 5
        for i in range(n + 1):
            a = 2 * math.pi * i / n
            col = []
            for j in range(m + 1):
                t = j / m
                r = lerp(.080, .158, t ** 1.5)
                drop = .075 * t * t * max(0.0, -math.cos(a)) ** 1.3  # longest behind
                w = .008 * t * math.cos(6 * a)
                col.append(Vector((math.sin(a) * (r + w), -.275 - .255 * t - drop, math.cos(a) * (r + w) - .012 * t)))
            grid.append(col)
        out, lining = k.shell(grid, .011)
        pen.add(out, dye(d, -.58, -.28))
        pen.add(lining, LINING[d])
        pen.add(vm.tube([c[-1] for c in grid], .0125, 5), TRIM[d])
        pen.add(vm.moved(vm.torus(.080, .013, 20, 5), tr(0, -.280, 0)), METAL[d])
        for a in (d * 90, d * 20, d * 160):
            w = math.radians(a)
            badge(pen, d, .034, k.place(Vector((math.sin(w) * .124, -.450, math.cos(w) * .124 - .005)), Vector((math.sin(w), .25, math.cos(w)))))


def cloaks(s):
    for d, node in ((DAY, "_cloak_r"), (NIGHT, "_cloak_l")):
        pen = s.on(node, like="torso")

        def at(u, t, lift=0.0, d=d):
            w = lerp(.205, .300, t ** .8)
            wave = .016 * math.cos(u * math.pi * 5) * smoothstep(0, .6, t)
            z = -.158 - .035 * smoothstep(0, .3, t) - .085 * t + .105 * u * u - wave
            return Vector((d * (.004 + u * w), .735 - .62 * t * (1 - .12 * u), z - lift))
        sky.cloth(pen, at, 12, 7, dye(d, .10, .72), LINING[-d], None)
        rim = [at(1, j / 6) for j in range(7)] + [at(1 - i / 12, 1) for i in range(1, 13)]
        pen.add(vm.tube(rim, .0095, 5), TRIM[d])
        pen.add(sky.strip(at, .0, .97, .760, .815, 12, .004, .009), "team")
        # A great half sun, a great half moon: together one disc on the back.
        c = at(0, .40, .010)
        if d == DAY:
            for i in range(6):
                a = 14 + 30 * i
                pen.add(sky.leaf(.088, .036, .008), "FFF6DA", tr(c.x - .002, c.y, c.z - .004) @ rot(y=180) @ rot(z=-a) @ tr(0, .098, -.016), flat=True)
            disc = [(0, .085)] + [(-math.sin(math.radians(a)) * .085, math.cos(math.radians(a)) * .085) for a in range(20, 180, 20)] + [(0, -.085)]
            pen.add(k.plate(disc, .024, .004), "FFF6DA", tr(c.x, c.y, c.z - .012))
        else:
            disc = [(0, .085)] + [(math.sin(math.radians(a)) * .085, math.cos(math.radians(a)) * .085) for a in range(20, 180, 20)] + [(0, -.085)]
            pen.add(k.plate(disc[::-1], .024, .004), "DCE6FF", tr(c.x, c.y, c.z - .012))
            for u, t, size in ((.62, .20, .030), (.80, .44, .038), (.48, .62, .032)):
                p = at(u, t, .012)
                badge(pen, d, size, k.place(p, Vector((.15, .12, -1))))


def build(b):
    s = Skin(b, __file__)
    s.body(drop=list(range(47, 53)) + list(range(2, 18)) + list(range(23, 39)) + [0, 21] + list(range(53, 60)) + list(range(61, 65)) + list(range(78, 82)) + list(range(100, 116))
           + [129, 133, 134, 135, 152, 156, 157, 158] + list(range(198, 251)) + list(range(253, 259)) + list(range(265, 271)) + list(range(276, 284)) + list(range(286, 294)))
    mask(s)
    bodice(s)
    robes(s)
    belt(s)
    sleeves(s)
    cloaks(s)
