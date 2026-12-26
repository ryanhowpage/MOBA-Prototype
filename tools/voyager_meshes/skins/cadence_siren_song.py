"""Siren Song (Deep Space): Cadence.

The signal-keeper as a siren. Teal scales run from her collar to the belt, a
scallop shell covers the breastplate and each shoulder, and the split tuning
fins of the skirt are soft coral ones, short in front and trailing like a
fish's tail behind. Webbed fins open at the head (_fin_l, _fin_r, _crest) and
along the forearms, her hair hangs in wet strands from _braid, and the lyre
has a shell for its sound box. The sealed helmet, the crescent and every team
light are the default ones.
"""

import math

import vm
from skinkit import Skin
from skins import _sea_life as sea
from vm import Matrix, Vector, lerp, rot, smoothstep, tr
from voyagers import cadence, o6kit as k

CORAL = ["E8405C", "FF6A70", "FF9A84", "FFC9A6"]
RAY = "FFE0C0"
DEEP, TEAL, AQUA = "0B6F7C", "17A3A0", "6FEBD2"
PEARL, GOLD = "FFF4EC", "F0C070"
SHELL = ("FF9C8C", "FFD9C2", "FFF0E2")


def pearl(s, node, p, r, segs=8):
    sea.put(s, node, vm.ellipsoid(r, r, r, segs, 5), PEARL, local=tr(*p), ink=False)


def scales(s):
    """Torso and upper arms, each row lighter than the one above."""
    spots, y, row = [], .640, 0
    while y > .115:
        rx, rz = cadence.BODY.section(y)
        n = max(12, round(math.pi * (rx + rz) / .062))
        for i in range(n):
            a = 360 * (i + .5 * (row % 2)) / n
            turn = abs((a + 180) % 360 - 180)
            if turn < 26 and y > .47 or turn > 150 and y > .40:
                continue  # under the shell, and round the level meters
            p, nr = cadence.BODY.around(a, y, .002)
            t = smoothstep(.62, .16, y) + .16 * math.sin(a * .12 + row)
            c = sea.ramp([DEEP, TEAL, AQUA], t * .9)
            d = sea.blend(c, sea.rgb("06424F"), .55)
            spots.append((p, nr, (0, -1, 0), tuple("%02X%02X%02X" % tuple(int(v * 255) for v in q) for q in (d, c))))
        y -= .043
        row += 1
    bm, paint = sea.scales(spots, .074, DEEP, AQUA, lift=.17)
    sea.put(s, "torso", bm, paint, ink=False)
    for q, name in ((1, "arm_l"), (-1, "arm_r")):
        spots = []
        for row, (y, r) in enumerate(((-.075, .056), (-.115, .052), (-.225, .044), (-.262, .042))):
            for i in range(9):
                a = 2 * math.pi * (i + .5 * (row % 2)) / 9
                n = Vector((math.sin(a), 0, math.cos(a)))
                spots.append((Vector((n.x * r, y, n.z * r * 1.05)), n, (0, -1, 0)))
        bm, paint = sea.scales(spots, .052, DEEP, "35CDBE", lift=.17)
        sea.put(s, name, bm, paint, ink=False)


def shells(s):
    # The breastplate: one wide scallop with a starfish pinned at its hinge.
    p, n = cadence.BODY.around(0, .470, .010)
    bm, paint = sea.scallop(.170, 9, 66, .20, SHELL, nv=6)
    sea.put(s, "torso", bm, paint, local=tr(*p) @ rot(x=-9))
    bm, paint = sea.starfish(.052, ("FFE08A", "F6A03C"), h=.30)
    sea.put(s, "torso", bm, paint, local=tr(0, .470, .158) @ rot(z=12))
    # One on each shoulder, fanning down and out, with the team light on its lip.
    m = Matrix(((0, .56, .83, -.012), (0, -.83, .56, .100), (1, 0, 0, 0), (0, 0, 0, 1)))
    shell = sea.scallop(.172, 7, 70, .40, SHELL, nv=5)
    vm.moved(shell[0], m)
    back = m.inverted()
    left = (shell[0], lambda co: shell[1](back @ Vector(co)))
    lip = [m @ p for p in sea.scallop_lip(.172, 70, .40)]
    for q, name in ((1, "arm_l"), (-1, "arm_r")):
        sea.put(s, name, *(sea.mirrored(*left) if q < 0 else left))
        s.on(name).add(vm.tube([(p.x * q, p.y, p.z) for p in lip], .0085, 5), "team")
        pearl(s, name, (-.018 * q, .108, 0), .024)


def necklace(s):
    n = 13
    for i in range(n):
        u = -1 + 2 * i / (n - 1)
        a, y = 74 * u, lerp(.628, .690, abs(u) ** 1.7)
        r = lerp(.0225, .0135, abs(u))
        p, _ = cadence.BODY.around(a, y, .030 - .010 * abs(u))
        pearl(s, "torso", p, r, 9)


def fins(s):
    # Ears: two webbed fans that stand out behind the headphone cups.
    rays = sea.fan((-.004, .0, -.004), (.80, .30, -.42), (-.12, 1, .10), lambda u: .285 - .055 * u * u + .035 * u, 58, 7, .040)
    ear = sea.fin(rays, CORAL, curl=(-.02, .03, -.05), nv=5, spine=RAY, scallop=.10, ruffle=.012)
    sea.put(s, "_fin_l", *ear)
    sea.put(s, "_fin_r", *sea.mirrored(*ear))
    # The crest, from the headband down the back of the helmet.
    rays = []
    for i in range(7):
        u = i / 6
        a = math.radians(lerp(8, 118, u))
        d = Vector((0, math.cos(a), -math.sin(a)))
        rays.append((d * .040 + Vector((0, -.035 - .02 * u, .02)), d * (.145 + .135 * math.sin(math.pi * lerp(.25, .95, u)))))
    bm, paint = sea.fin(rays, CORAL, curl=(0, -.02, -.03), nv=5, spine=RAY, scallop=.10)
    sea.put(s, "_crest", bm, paint)
    # Forearms: a fin swept back from wrist to elbow.
    rays = []
    for i in range(5):
        u = i / 4
        root = Vector((.040, lerp(-.525, -.365, u), -.018))
        rays.append((root, root + Vector((.105, lerp(-.02, .085, u), -.085)) * (.75 + .55 * math.sin(math.pi * lerp(.35, .95, u)))))
    arm = sea.fin(rays, CORAL, curl=(.0, .035, -.02), nv=4, spine=RAY, scallop=.10)
    sea.put(s, "arm_l", *arm)
    sea.put(s, "arm_r", *sea.mirrored(*arm))


def tail(s):
    """The skirt: five short fins in front, three long ones that trail."""
    for i in range(8):
        name = "_fins[%d]" % i
        back = (1 - math.cos(math.radians(45 * i))) / 2
        long = i in (3, 4, 5)
        ln = {0: .40, 1: .43, 7: .43, 2: .52, 6: .52, 3: .80, 5: .80, 4: .90}[i]
        out = Vector((0, -1, .10 if not long else .02))
        notch = .16 if long else .05
        rays = sea.fan((0, .222, .030), out, (1, 0, 0), lambda u, ln=ln, notch=notch: ln * (1 - notch + notch * 1.6 * abs(u) ** 1.4 - .10 * u * u),
                       (19, 22)[long], 7 if long else 6, .062)
        stops = ["C22C54", "F0506A", "FF8A7C", "FFC49E"] if long else CORAL
        bm, paint = sea.fin(rays, stops, curl=(0, .03 * back, .05 + .12 * back), nv=6 if long else 4, spine=RAY, scallop=.08, ruffle=.020 if long else .010, sub=2)
        sea.put(s, name, bm, paint)
        pearl(s, name, (0, .196, .046), .020, 8)


def hair(s):
    """Five wet strands, teal with coral ends, a pearl at each tip."""
    for i, (x, z, ln, way) in enumerate(((0, .000, .56, 1), (-.045, .012, .47, -1), (.045, .012, .50, 1), (-.082, .035, .36, 1), (.082, .035, .38, -1))):
        pts = []
        for j in range(6):
            t = j / 5
            pts.append((x * (1 + .5 * t) + way * .024 * math.sin(t * 6.5), .045 - ln * t, z - .050 * math.sin(math.pi * min(t * 1.3, 1)) + .018 * math.cos(t * 6.5)))
        bm, paint, line, radii = sea.tentacle(pts, .030, .010, ["0C6F7C", "1FB5AC", "7CE8CE", "FF9A8C"], 6, 2)
        sea.put(s, "_braid", bm, paint)
        pearl(s, "_braid", line[-1] - Vector((0, .010, 0)), .016, 7)


def lyre(s):
    # The sound box is a shell, seen from both sides behind the strings.
    for z in (1, -1):
        bm, paint = sea.scallop(.225, 9, 60, .16, SHELL, nv=6)
        sea.put(s, "_lyre", bm, paint, local=(tr(0, -.010, .022) if z > 0 else tr(0, -.010, -.022) @ rot(y=180)))
        bm, paint = sea.starfish(.040, ("FFE08A", "F6A03C"), h=.32)
        sea.put(s, "_lyre", bm, paint, ink=False, local=(tr(0, .035, .050) if z > 0 else tr(0, .035, -.050) @ rot(y=180)) @ rot(z=20))
    for q in (-1, 1):
        for x, y in ((.147, .16), (.172, .30), (.158, .385)):
            pearl(s, "_lyre", (x * q, y, -.030), .014, 7)


def build(b):
    s = Skin(b, __file__)
    s.body(drop=["speaker", "braid", "cords"] + list(range(25, 34)) + list(range(40, 47)) + list(range(53, 58)) + [67] + list(range(68, 100))
           + list(range(135, 140)) + list(range(153, 158)) + list(range(182, 195)))
    scales(s)
    shells(s)
    necklace(s)
    fins(s)
    tail(s)
    hair(s)
    lyre(s)
