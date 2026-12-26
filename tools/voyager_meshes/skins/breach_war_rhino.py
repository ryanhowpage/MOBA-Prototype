"""War Rhino (Deep Space): Breach.

The siege engine and the beast that pulled it, in one suit. An armored rhino's
head is a mask over the sealed helmet, with a steel-shod horn and ears that turn
(_ears); a castle tower stands on each shoulder (_tower_l, _tower_r) with a pennant on
it (_banner_l, _banner_r); the vent in his chest burns behind a portcullis; and the ram on his
left arm has a horn of its own.
"""

import math

import vm
from skinkit import Skin
from skins import _fire_rock as f
from vm import Vector, lerp, rot, smoothstep, tr
from voyagers import breach, o6kit as k

HIDE_LOW, HIDE, HIDE_HI = "4A5260", "8C96A6", "C2CAD4"
STONE_LOW, STONE_HI = "8A8478", "C9C1B0"
GOLD, STEEL, IVORY, DARK = "E8B84E", "DDE4EC", "EFE4CC", "23262E"
VENT, RING = "var:_vent_mat", "var:_ring_mat"


def hide(co):
    t = f.noise(co, 9.0, 2)
    c = f.blend(f.rgb(HIDE_LOW), f.rgb(HIDE), .45 + .7 * smoothstep(-.20, .12, co[1]) * (.6 + .4 * t))
    return f.blend(c, f.rgb(HIDE_HI), max(0, t - .60) * 1.2)


def face(p):
    q = k.mirror(p)
    d = k.ell(q, (0, .055, -.040), (.172, .160, .185))
    d = k.su(d, k.cap(q, (0, .010, .090), (0, -.095, .285), .138, .104), .07)
    d = k.su(d, k.ell(q, (0, -.020, .300), (.082, .070, .080)), .04)
    d = k.su(d, k.ell(q, (.040, -.150, .320), (.052, .040, .052)), .03)
    d = k.su(d, k.ell(q, (.112, -.060, .040), (.068, .110, .115)), .05)
    d = k.su(d, k.cap(q, (.070, .105, .130), (.145, .105, .050), .034, .032), .03)
    d = k.su(d, k.ell(q, (0, -.170, .150), (.082, .050, .130)), .04)
    # Folds of thick hide behind the jaw.
    for x, y, z in ((.150, -.040, -.010), (.160, -.050, -.080)):
        d = k.ss(d, k.cap(q, (x, y + .11, z), (x - .02, y - .10, z + .03), .010), .014)
    d = k.ss(d, k.ell(q, (.118, .052, .150), (.042, .020, .034)), .014)
    d = k.ss(d, k.ell(q, (.064, -.085, .392), (.021, .015, .022)), .010)
    return k.ss(d, k.cap(q, (0, -.172, .400), (.105, -.128, .190), .008), .010)


VIEW = (0, -.030, .070)


def head(s):
    pen = s.on("head")
    pen.add(k.sculpt(face, VIEW, k.dense_front(28, 14), [-80, -62, -48, -38, -30, -23, -16, -10, -4, 2, 8, 14, 21, 28, 36, 46, 60, 78], .70), hide, flat=True)
    # The great horn: ivory, with a steel shoe on its point; a small one behind.
    root = f.on_field(face, VIEW, 0, 16, -.030)
    pts = [root, root + Vector((0, .085, .075)), root + Vector((0, .215, .110)), root + Vector((0, .360, .090)), root + Vector((0, .490, .025))]
    pen.add(f.horn(pts, .074, .013, 12, ridges=9, deep=.10, power=.9), lambda co: f.blend(f.rgb("9A8A6E"), f.rgb(IVORY), smoothstep(root.y, root.y + .26, co[1])))
    line = f.spline(pts, 6)
    f.metal(pen, vm.tube(line[-9:] + [line[-1] + (line[-1] - line[-2]) * 1.6], .03, 10, [.0405, .039, .036, .033, .029, .025, .021, .016, .010, .002]), STEEL)
    f.metal(pen, vm.torus(.040, .010, 14, 6), GOLD, f.aim(line[-9], line[-8] - line[-9]))
    r2 = f.on_field(face, VIEW, 0, 48, -.020)
    pen.add(f.horn([r2, r2 + Vector((0, .080, .045)), r2 + Vector((0, .175, .045))], .046, .004, 10, ridges=5, deep=.10), IVORY)
    # Wide nostrils and the long line of a stubborn mouth.
    for q in (-1, 1):
        p = f.surface(face, VIEW, .062 * q, -.088)
        pen.add(vm.ellipsoid(.024, .016, .012, 10, 5), "1A1C24", local=tr(p.x, p.y, p.z - .003) @ rot(y=30 * q, z=24 * q))
        pts = [f.surface(face, VIEW, x * q, y) for x, y in ((0, -.172), (.040, -.168), (.075, -.152), (.098, -.128))]
        pen.add(vm.tube(pts, .0075, 5), "1A1C24")
    # A chanfron: the plate between the horns and down each side of the brow.
    for q in (-1, 1):
        g = [[f.on_field(face, VIEW, yaw * q, pitch, .014) for pitch in pitches] for yaw, pitches in
             ((9, (30, 40, 52, 66, 80)), (24, (31, 41, 52, 66, 80)), (40, (38, 45, 54, 66, 80)), (58, (47, 52, 58, 68, 80)))]
        f.metal(pen, k.shell(g, .016)[0], "7A8496", flat=True)
        rim = [c[0] for c in g] + g[-1][1:]
        f.metal(pen, vm.tube(rim, .0085, 6), GOLD, ink=False)
        # Eyes, small and lit, under the brow.
        p = f.surface(face, VIEW, .116 * q, .050)
        m = tr(p.x, p.y, p.z + .012) @ rot(y=38 * q, z=-14 * q)
        pen.add(vm.ellipsoid(.040, .023, .018, 12, 7), RING, local=m)
        pen.add(vm.ellipsoid(.009, .019, .0205, 6, 4), "160E08", local=m)
        # Ears like rolled leaves.
        e = s.on("_ears[%d]" % (0 if q > 0 else 1))
        out, lining = f.ear(.050, .150, 1.1, .75, .012)
        m = rot(z=-26 * q) @ rot(y=20 * q, x=6)
        e.add(out, hide, local=m)
        e.add(lining, "B08A80", local=m)
        f.metal(e, vm.torus(.036, .008, 12, 5), GOLD, m @ tr(0, .030, -.020))
    f.metal(pen, vm.cylinder(.026, .020, .016, 6, .003), GOLD, k.place(f.on_field(face, VIEW, 0, 68, .020), (0, 1, .3)))


def tower(s, q):
    """A round tower of cut stone on the shoulder plate."""
    pen = s.on("_tower_l" if q > 0 else "_tower_r")
    base = tr(0, 0, 0)
    stone = lambda i: f.mottled(STONE_LOW, STONE_HI, 16, i * 1.9, .45, .35)
    pen.add(vm.lathe([(.225, -.040), (.262, .000), (.262, .025), (.236, .035), (.236, .245), (.200, .245), (.200, .175)], 14), "6A655C", local=base, flat=True)
    for row in range(2):
        for i in range(10):
            a = 36 * i + 18 * row
            pen.add(k.block(.144, .086, .040, .009), stone(i + row * 7), local=base @ rot(y=a) @ tr(0, .083 + .096 * row, .232), flat=True)
    # The parapet leans out over the wall.
    pen.add(vm.lathe([(.236, .222), (.284, .252), (.284, .280), (.205, .280)], 14), STONE_HI, local=base, flat=True)
    for i in range(7):
        pen.add(k.block(.110, .092, .062, .010), stone(i + 30), local=base @ rot(y=360 / 7 * i + 10 * q) @ tr(0, .322, .250), flat=True)
    f.metal(pen, vm.torus(.268, .012, 24, 5), GOLD, base @ tr(0, .016, 0), ink=False)
    # His team, seen from above: a lit ring round the roof, inside the wall.
    pen.add(vm.torus(.212, .020, 24, 6), "team", local=base @ tr(0, .284, 0))
    # Watch fires: arrow slits lit from inside, and embers on the roof.
    for a in (0, 90 * q, 180, 45 * q, 135 * q):
        m = base @ rot(y=a) @ tr(0, .130, .254)
        pen.add(k.block(.046, .120, .012, .003), DARK, local=m, flat=True)
        pen.add(k.bar(.016, .092, .008), RING, local=m @ tr(0, 0, .007))
        pen.add(k.bar(.034, .014, .008), RING, local=m @ tr(0, .008, .007))
    pen.add(vm.lathe([(.196, .190), (.0, .200)], 12), RING, local=base)
    # The pennant hangs from the parapet, in front.
    ban = s.on("_banner_l" if q > 0 else "_banner_r")
    f.metal(ban, vm.tube([(-.105, 0, 0), (.105, 0, 0)], .012, 6), GOLD)
    g = []
    for i in range(7):
        u = i / 6 * 2 - 1
        end = .300 - .070 * (1 - abs(u))
        g.append([(u * .088, -.002 - end * j / 5, .012 * math.sin(j * 1.3 + u * 2) * j / 5) for j in range(6)])
    out, lining = k.shell(g, .010)
    ban.add(out, lambda co: f.blend(f.rgb("3A3348"), f.rgb("5A4E70"), smoothstep(-.3, 0, co[1])))
    ban.add(lining, "3A3348")
    horn = [(-.040, -.060), (.030, -.070), (.052, -.030), (.030, .012), (.024, .070), (.002, .020), (-.018, .004), (-.050, -.018)]
    f.metal(ban, vm.slab([(x, y - .130) for x, y in horn], .012, .003, 1), GOLD, tr(0, 0, .012), flat=True)


def gate(s):
    """The chest vent, behind a portcullis in an arch of stone."""
    pen = s.on("torso")
    z = .332
    pen.add(vm.slab([(-.120, .255), (.120, .255), (.120, .430), (.085, .500), (0, .535), (-.085, .500), (-.120, .430)], .020, .003, 1), VENT, local=tr(0, 0, z - .012))
    for i in range(9):
        t = i / 8
        if t < .25:
            x, y, a = -.142, lerp(.285, .420, t / .25), 90
        elif t > .75:
            x, y, a = .142, lerp(.420, .285, (t - .75) / .25), -90
        else:
            g = math.radians(lerp(160, 20, (t - .25) / .5))
            x, y, a = math.cos(g) * .150, .425 + math.sin(g) * .130, math.degrees(g) - 90
        pen.add(k.block(.082, .056, .056, .009), f.mottled(STONE_LOW, STONE_HI, 16, i * 2.3, .45, .35), local=tr(x, y, z) @ rot(z=a), flat=True)
    for x in (-.080, -.040, 0, .040, .080):
        top = .515 - abs(x) * .75
        f.metal(pen, k.bar(.016, top - .290, .014), "4A5160", tr(x, (top + .290) / 2, z + .012), ink=False)
        f.metal(pen, vm.lathe([(.013, 0), (.0015, -.040)], 4), GOLD, tr(x, .290, z + .012), ink=False)
    for y in (.330, .385, .440):
        f.metal(pen, k.bar(.215, .014, .014), "4A5160", tr(0, y, z + .020), ink=False)
    # Plate either side of the gate, edged in gold.
    for q in (-1, 1):
        out = [(.185, .260), (.345, .330), (.360, .520), (.300, .640), (.190, .640)]
        pts = [breach.BODY.on(x * q, y, .040)[0] for x, y in out]
        f.metal(pen, vm.tube(pts + [pts[0]], .011, 6), GOLD, ink=False)


def ram(s):
    pen = s.on("_ram")
    m = rot(x=90)
    f.metal(pen, vm.lathe([(.205, .425), (.236, .450), (.236, .500), (.212, .525)], 18), "6A7384", m)
    f.metal(pen, vm.torus(.232, .022, 26, 7), GOLD, m @ tr(0, .475, 0))
    horn = [(.206, .515), (.196, .580), (.206, .592), (.168, .690), (.176, .702), (.132, .800), (.138, .812), (.086, .910), (.040, .985), (.003, 1.030)]
    f.metal(pen, vm.lathe(horn, 18), STEEL, m)
    for i in range(6):
        a = 60 * i
        pen.b.add(k.block(.056, .120, .040, .008, (.5, .6)), "rgb:FFFFFF+metal+ink", pen.w, at=pen.at, local=rot(z=a) @ tr(0, .214, .560) @ rot(x=72), flat=True, color=lambda co: f.rgb("9AA3B2"))
        f.metal(pen, vm.ellipsoid(.016, .016, .010, 6, 4), GOLD, rot(z=a + 30) @ tr(0, .240, .475) @ rot(x=-90), ink=False)


def build(b):
    s = Skin(b, __file__)
    s.body(drop=["helmet", "breastplate", "collar", "shoulder"] + list(range(177, 206)) + list(range(209, 221)))
    # What the towers stand on: his shoulder plates and their team light.
    s.body(keep=[53, 54, 55, 60, 61, 62, 2])
    head(s)
    for q in (1, -1):
        tower(s, q)
    gate(s)
    ram(s)
    # A mail collar under the jaw.
    s.on("torso").add(vm.loft([(.660, .290, .200, 3.0), (.740, .250, .190, 2.6), (.800, .180, .160, 2.3)], 18, cap0=0, cap1=0), "3A404C")
