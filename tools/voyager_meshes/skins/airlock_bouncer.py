"""Bouncer (Orbit): Airlock on the door of a club. A black dinner jacket over
broad white armor, a bow tie, sunglasses over the slit, an earpiece, a velvet
rope between gold posts across the chest, and a padded door on its back."""

import math

import vm
from skinkit import Skin
from skins import _burning as bu
from skins import _court as court
from skins import _signals as sig
from skins import _sky as sky
from skins import _wild as wild
from vm import Vector, lerp, rot, smoothstep, tr
from voyagers import airlock as base
from voyagers import o6kit as k

BLACK, SATIN, WHITE, GOLD = "1C1B22", "34323E", "F4F1EA", "DDAE4Em"
ROPE, ROPE_D, PAD, PAD_D = "9A2450", "5E1232", "5A1838", "35101F"
SEAM = "var:_frost_mat"
JACKET = k.Skin([(.745, .086, .076), (.712, .166, .110), (.650, .206, .140), (.560, .206, .150), (.470, .182, .140), (.385, .152, .124), (.250, .146, .122), (.120, .172, .140), (.020, .192, .154), (-.090, .206, .164)], 2.6)


def jacket(s):
    b = s.b
    waist = vm.split(b.bone("torso"), b.bone("hips"), .24, .18)
    pen = s.on("torso", weights=waist)

    def edge(y):   # where the fronts meet: open in a V down to one button
        return lerp(9, 40, smoothstep(.34, .72, y)) if y > .34 else lerp(9, 26, smoothstep(.30, -.10, y))
    ys = [.735, .690, .620, .540, .460, .390, .330, .240, .140, .040, -.080]
    grid = []
    for i in range(25):
        grid.append([JACKET.around(lerp(edge(y), 360 - edge(y), i / 24), y, .004)[0] for y in ys])
    out, inner = k.shell(grid, .012)
    pen.add(out, lambda co: bu.mix(BLACK, "2A2932", smoothstep(.1, .7, co[1])))
    pen.add(inner, ROPE_D + "n")
    # Satin lapels, one gold button, a white square in the pocket.
    for q in (-1, 1):
        ln = [(.725, 20, .010), (.640, 40, .034), (.560, 38, .034), (.460, 24, .022), (.352, 11, .008)]
        g = []
        for y, a, w in ln:
            p, n = JACKET.around(q * edge(y) * .98, y, .020)
            p2, _ = JACKET.around(q * (edge(y) + w * 620), y, .018)
            g.append([p, (Vector(p) + Vector(p2)) / 2 + n * .008, p2])
        pen.add(k.shell(g if q < 0 else g[::-1], .008)[0], SATIN)
    p, n = JACKET.around(4, .325, .020)
    pen.add(vm.ellipsoid(.015, .015, .009, 10, 6), GOLD, k.place(p, n))
    p, n = JACKET.around(48, .585, .014)
    pen.add(vm.slab([(-.026, -.012), (.026, -.012), (.022, .010), (.008, .026), (0, .012), (-.012, .030), (-.024, .008)], .008, .001, 1), WHITE, k.place(p, n), flat=True)
    # The shirt with its studs, and the bow tie.
    out, _ = base.CHEST.sheet([-34, -30, -22, -14, -8], [34, 30, 22, 14, 8], [.715, .640, .550, .460, .390], .012, .010, 9)
    pen.add(out, WHITE)
    for y in (.610, .540, .470):
        p, n = base.CHEST.on(0, y, .024)
        pen.add(vm.ellipsoid(.0085, .0085, .006, 8, 5), GOLD, k.place(p, n))
    m = tr(0, .708, .108)
    for q in (-1, 1):
        pen.add(k.shard([(q * x, y, z) for z in (-.012, .014) for x, y in ((.008, -.012), (.008, .012), (.070, .032), (.076, 0), (.070, -.032))], .005), BLACK, m, flat=True)
    pen.add(k.block(.022, .030, .034, .005), SATIN, m, flat=True)
    # Sleeves, with white cuffs and gold links.
    for side, q in (("l", 1), ("r", -1)):
        arm = s.on("arm_" + side)
        arm.add(vm.loft([(-.060, .066, .076, 2.3, .010 * q, 0), (-.180, .064, .072, 2.2), (-.330, .056, .062, 2.1), (-.370, .058, .064, 2.1), (-.480, .062, .068, 2.2), (-.590, .058, .064, 2.2), (-.600, .050, .056, 2.2)], 16, cap0=0, cap1=0), BLACK)
        arm.add(vm.loft([(.128, .046, .060, 2.3, .010 * q, 0), (.112, .082, .104, 2.4, .030 * q, 0), (.040, .098, .118, 2.4, .040 * q, 0), (-.070, .080, .094, 2.3, .026 * q, 0), (-.080, .066, .080, 2.3, .020 * q, 0)], 18, cap0=.2, cap1=0), WHITE)
        arm.add(vm.band(-.092, -.074, .090, .104, 2.3, .014, 18, .024 * q), "team", ao=False)
        arm.add(vm.band(-.632, -.594, .058, .064, 2.2, .014, 16), WHITE)
        arm.add(vm.ellipsoid(.008, .010, .010, 7, 5), GOLD, tr(.062 * q, -.613, 0))
    # The guest list on its hip: a gold clip and a page of lines.
    lp = s.on("torso", weights=b.bone("hips"))
    m = tr(.214, -.060, .030) @ rot(y=78, z=-8)
    lp.add(k.block(.100, .135, .012, .003), "3A2A22", m, flat=True)
    lp.add(k.bar(.084, .112, .006), WHITE + "n", m @ tr(0, -.006, .008), flat=True)
    lp.add(k.block(.044, .018, .014, .003), GOLD, m @ tr(0, .060, .010), flat=True)
    for i in range(5):
        lp.add(k.bar((.060, .048, .064, .040, .056)[i], .005, .003), "6A6470n", m @ tr(-.004, .032 - .019 * i, .012), flat=True)


def face(s):
    pen = s.on("head")
    # Sunglasses, with the slit's light along their lower edge.
    for q in (-1, 1):
        g = [[base.HEAD.around(q * a, y + dy, .024)[0] for y, dy in ((.112, 0), (.080, 0), (.046, .014 * smoothstep(40, 66, a) + .008 * smoothstep(16, 6, a)))] for a in (6, 20, 36, 52, 66)]
        pen.add(k.shell(g if q < 0 else g[::-1], .010)[0], "0E0D14")
        pen.add(vm.tube([base.HEAD.around(q * a, .116, .028)[0] for a in (4, 20, 36, 52, 68)], .0055, 5), GOLD)
        pen.add(vm.tube([base.HEAD.around(q * a, y, .018)[0] for a, y in ((66, .108), (82, .104), (100, .098), (112, .082))], .0065, 5), GOLD)
        pen.add(vm.tube([base.HEAD.around(q * a, y, .034)[0] for a, y in ((14, .100), (22, .070))], .005, 4), "F4F4FFn")
    # A coiled earpiece down its right side.
    pts = []
    for i in range(33):
        t = i / 32
        c = Vector((-.104, lerp(.050, -.170, t), lerp(-.004, -.052, t))) + Vector((.018 * smoothstep(.3, 1, t), 0, 0))
        pts.append(c + Vector((.008 * math.cos(t * 44), 0, .008 * math.sin(t * 44))))
    pen.add(vm.tube(pts, .0045, 4), "E9DFC8")
    pen.add(vm.ellipsoid(.018, .026, .024, 10, 6), "E9DFC8", tr(-.104, .052, -.002))


def rope(s):
    """Gold posts at the shoulders and the velvet rope between them."""
    pen = s.on("torso")
    ends = []
    for q in (-1, 1):
        p, n = JACKET.around(56 * q, .655, .022)
        p = Vector(p)
        pen.add(vm.cylinder(.020, .024, .010, 12, .002), GOLD, tr(p.x, p.y - .100, p.z + .006))
        pen.add(vm.cylinder(.010, .010, .110, 8), GOLD, tr(p.x, p.y - .092, p.z + .006))
        pen.add(vm.ellipsoid(.021, .021, .021, 10, 7), GOLD, tr(p.x, p.y + .034, p.z + .006))
        ends.append(p + Vector((0, .002, .010)))
    a, c = ends
    for drop, lift in ((.155, .030), (.085, .034)):
        pts = [a.lerp(c, i / 14) + Vector((0, -drop * math.sin(math.pi * i / 14), lift + .055 * math.sin(math.pi * i / 14))) for i in range(15)]
        pen.add(vm.tube(pts, .0165, 8), lambda co: bu.mix(ROPE_D, ROPE, .5 + .5 * math.sin((co[0] + co[1]) * 210)))
        for p in (pts[0], pts[-1]):
            pen.add(vm.ellipsoid(.021, .021, .021, 9, 6), GOLD, tr(*p))


def club_door(s):
    ring = s.on("_ring")
    # A padded rim with studs, in place of the lamps and stripes.
    for z in (-.044, .034):
        for i in range(24):
            ring.add(vm.moved(vm.ellipsoid(.0125, .0125, .009, 7, 4), rot()), GOLD, rot(z=-15 * i) @ tr(0, .398, z))
    # The round window: warm light behind a brass frame, a cross bar, and a push plate.
    m = tr(0, 0, -.056) @ rot(y=180)
    ring.add(bu.disc(.108, .030, 26), SEAM, m, ao=False)
    ring.add(bu.hoop(.114, .032, .050, 28), GOLD, m)
    ring.add(vm.moved(vm.torus(.140, .009, 28, 5), rot(x=90)), "team", m @ tr(0, 0, .012), ao=False)
    ring.add(k.bar(.200, .010, .012), GOLD, m @ tr(0, 0, .018), flat=True)
    ring.add(k.bar(.010, .200, .012), GOLD, m @ tr(0, 0, .018), flat=True)
    # Quilted wedges: each panel is a cushion of its own.
    for i in range(8):
        pen = s.on("_panels[%d]" % i)
        w0, w1 = .052, .128
        pen.add(k.shard([(x, y, z) for z in (-.012, .012) for x, y in ((-w0, .128), (w0, .128), (w1, .335), (-w1, .335))], .006), PAD_D, flat=True)
        for r, (y, n, sz) in enumerate(((.160, 2, .034), (.213, 3, .036), (.268, 4, .036), (.316, 5, .034))):
            for j in range(n):
                x = (j - (n - 1) / 2) * lerp(.050, .049, r / 3)
                pen.add(vm.moved(vm.loft([(0, sz * .98, sz * .92, 1.25), (.010, sz * .66, sz * .62, 1.5), (.017, .004, .004, 2)], 8, cap0=None, cap1=0), rot(x=-90)), lambda co: bu.mix(PAD, ROPE, smoothstep(-.012, -.028, co[2])), tr(x, y, -.012))


def build(b):
    s = Skin(b, __file__)
    paint = bu.repaint({"hull": WHITE, "trim": "15141A", "paint2": "2A2832", "A9ACAF": GOLD, "FFFFFF": GOLD})

    def change(p):
        if p["i"] in (194, 195):   # the cheeks are white like the rest of its face
            p["role"] = "hull"
        elif p["i"] in (28, 30):   # the hips are trousers
            p["role"] = "trim+ink"
        return paint(p)
    s.body(drop=["@_panels[%d]" % i for i in range(8)] + [36, 37, 38, 39, 40, *range(41, 68), *range(69, 77), *range(4, 7), *range(10, 14), *range(15, 19), 7, 14, 2, 9, 128, 169, 129, 170, 130, 171, 131, 172, 132, 173, 135, 176, *range(137, 141), *range(178, 182), 208, *range(198, 201), *range(203, 206), 27],
           change=change)
    jacket(s)
    face(s)
    rope(s)
    club_door(s)
    sig.trim(b, most=26200)
