"""Moon Goddess (Deep Space): Roche.

The moon-plated helmet under a tall silver crescent with a pearl between its
horns, a pleated gown that shades from white silk to evening blue, a crescent
for a buckle, three lengths of silk on two joints each, and two small cratered
moons that go round on their own.
"""

import math

import vm
from skinkit import Skin
from skins import _sky as sky
from vm import Vector, lerp, rot, smoothstep, tr
from voyagers import roche as ro, o6kit as k

SILK, PEARL, DUSK, DEEP = "F7F8FF", "E4E9FB", "9FB0E8", "5466B8"
SILVER, SILVER_N = "DDE4F5m", "DDE4F5mn"


def gown(s):
    B = ro.BODY
    pen = s.on("torso")
    ys = [.655, .600, .520, .430, .340, .250, .170, .080]
    out, _ = B.sheet([-180] * 8, [180] * 8, ys, .018, .012, 32)
    pen.add(out, sky.fade("CBD5F6", SILK, .15, .5))
    # Soft folds crossing at the breast, pinned at each shoulder.
    for d in (-1, 1):
        for j in range(4):
            pts = []
            for i in range(7):
                t = i / 6
                p, _ = B.around(d * lerp(66 - 4 * j, -30 + 2 * j, t), lerp(.632 - .020 * j, .360 - .012 * j, t ** 1.1), .034)
                pts.append(p)
            pen.add(vm.tube(pts, .017, 4, [.012] + [.018] * 5 + [.010]), "F7F8FFn" if j % 2 == 0 else "C3CFF6n")
        p, n = B.around(d * 62, .628, .044)
        m = k.place(p, n)
        pen.add(vm.cylinder(.030, .030, .014, 16, .003), SILVER, m @ rot(x=90))
        pen.add(vm.cylinder(.020, .020, .012, 12, .003), "team", m @ tr(0, 0, .008) @ rot(x=90))
    pen.add(vm.moved(vm.tube([B.around(a, .650, .022)[0] for a in range(0, 361, 15)], .012, 5), tr(0, 0, 0)), SILVER)
    # The girdle and its crescent.
    hips = s.on("hips")
    hips.add(vm.band(.095, .165, .184, .146, 2.4, .020, 30), SILVER)
    hips.add(vm.band(.117, .143, .190, .152, 2.4, .012, 30), "team")
    hips.add(sky.crescent(.088, .050, .034, -128, 128, 20), "FFFFFFb", tr(0, .110, .172))
    hips.add(vm.ellipsoid(.018, .018, .018, 10, 7), "F4F7FFg", tr(0, .120, .176))
    # The skirt: one pleated bell.
    skirt = s.on("_gown", sky.follow(s.b, "_gown", "hips", -.80, -.05, .46), like="hips")
    folds = 14
    at = sky.hang(0, 360, .150, -.835, (.176, .138), (.415, .395), folds, .026, None, .95)

    def paint(co):
        a = math.atan2(co[0], co[2]) / (2 * math.pi)
        fold = .5 + .5 * math.cos(2 * math.pi * folds * a)
        low = smoothstep(-.20, -.84, co[1])
        return sky.mix(sky.mix("B9C6F2", DEEP, low), sky.mix(SILK, "7488DC", low * .85), fold)
    sky.cloth(skirt, at, 56, 6, paint, "7F8FD6", SILVER, bead=.010)
    skirt.add(sky.strip(at, 0, 1, .885, .912, 56, .003, .008), "team")
    # Phases of the moon round the hem.
    for i in range(8):
        a, full = rot(y=45 * i + 12.86), .5 + .5 * math.cos(math.pi * i / 4)
        p = at((45 * i + 12.86) / 360, .780, .026)
        m = k.place(p, Vector((p.x, .10, p.z)))
        if full > .85:
            skirt.add(vm.cylinder(.030, .030, .010, 14, .002), "FFFFFFbn", m @ rot(x=90))
        else:
            skirt.add(sky.crescent(.032, lerp(.014, .040, full), .014, -120, 120, 10), "FFFFFFbn", m @ rot(z=90 if i < 4 else -90))


def crown(s):
    pen = s.on("_crown")
    m = tr(0, .105, 0)
    pen.add(sky.crescent(.325, .125, .058, -142, 142, 24), lambda co: sky.mix("BFCBEF", "FFFFFF", smoothstep(-.30, .15, co[1])), m)
    # The team's light runs along its inner edge.
    inner = []
    for i in range(25):
        t = i / 24
        a = math.radians(lerp(-124, 124, t))
        w = max(math.sin(math.pi * (.5 + (t - .5) * 124 / 142)), 0) ** .75
        r = .325 - .125 * w - .002
        inner.append(Vector((math.sin(a) * r, -math.cos(a) * r, 0)))
    pen.add(vm.tube(inner, .0085, 5, [.002] + [.0085] * 23 + [.002]), "team", m)
    for a, r in ((-78, .017), (-52, .012), (60, .015), (88, .011), (108, .008)):
        w = math.radians(a)
        for z in (-1, 1):
            pen.add(vm.ellipsoid(r, r, .006, 8, 4), "A9B6E2", m @ tr(math.sin(w) * .285, -math.cos(w) * .285, .016 * z))
    # A silver stem rises behind the helmet and carries the pearl.
    pen.add(vm.tube([(0, -.10, -.006), (0, .10, -.020), (0, .215, -.004)], .009, 6, [.014, .009, .007]), SILVER)
    pen.add(vm.cylinder(.030, .018, .020, 12, .004), SILVER, tr(0, .222, 0))
    pen.add(vm.ellipsoid(.046, .046, .046, 14, 10), "F6F9FFg", tr(0, .268, 0))
    for d in (-1, 1):
        pen.add(vm.tube([(0, .215, -.002), (.060 * d, .225, 0), (.105 * d, .270, 0)], .006, 5, [.008, .006, .002]), SILVER)


def silks(s):
    for i in range(3):
        root, end = "_silk[%d]" % i, "_silk_end[%d]" % i
        veil = i == 2
        joint = .60 if veil else .52
        pen = s.on(root, sky.bend(s.b, root, end, joint, .16))
        side = (1, -1, 0)[i]

        def at(u, t, lift=0.0, side=side, veil=veil):
            a = u * 2 - 1
            w = lerp(.095, .245, t ** .8) if veil else lerp(.045, .125, t ** .7)
            long = 1.22 if veil else 1.06
            wave = .018 * math.cos(a * math.pi * (3 if veil else 2)) * smoothstep(0, .5, t)
            z = -.020 - (.24 if veil else .12) * t ** 1.2 + (.05 if veil else 0) * a * a - wave - lift
            return Vector((a * w + side * (.040 + .13 * t), .015 - long * t - .05 * t * (1 - a * a if veil else a * side * -1), z))
        sky.cloth(pen, at, 10 if veil else 6, 10, sky.fade(DEEP, SILK if veil else PEARL, -1.05, -.10), "C6D0F6", SILVER, .010, .0065, True)
        pen.add(sky.strip(at, 0, 1, .885, .912, 10 if veil else 6, .010, .009), "team")
        if veil:
            for u, t in ((.5, .30), (.32, .46), (.66, .56), (.45, .70)):
                pen.add(sky.star(.028, .28, 4, .009, 1.3), "FFFFFFg", k.place(at(u, t, .010), Vector((0, .1, -1))), flat=True)
        s.on(root).add(sky.crescent(.036, .022, .018, -125, 125, 12), SILVER, tr(.030 * side, 0, -.034) @ rot(y=180), flat=True)


def moons(s):
    a = s.on("_moon_a")
    ball, paint = sky.moon(.105, segs=20, rings=13)
    a.add(ball, paint)
    a.add(vm.moved(vm.torus(.168, .0085, 34, 5, .5), rot(z=18, x=8)), "F2F6FFg")
    a.add(vm.moved(vm.torus(.186, .0050, 34, 4, .5), rot(z=18, x=8)), SILVER_N)
    c = s.on("_moon_b")
    ball, paint = sky.moon(.075, "DDE4FF", "8E9BD0", 20, 12)
    c.add(ball, paint)
    c.add(vm.moved(vm.torus(.079, .0040, 22, 4), rot(z=-20)), "team")


def build(b):
    s = Skin(b, __file__)
    s.body(drop=["pack", "cloths", "salvage"] + list(range(2, 35)) + list(range(64, 72)) + list(range(79, 87)) + [75, 76, 89, 90, 91])
    gown(s)
    crown(s)
    silks(s)
    moons(s)
