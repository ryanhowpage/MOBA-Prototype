"""Capcom, Enchanter (Home): mission control on the ground.

Made by Opus 5.6 (Dec 2026): a flight director who walked out of the control
room with her sleeves rolled up. A solid mirrored gold visor over a navy jaw
guard hides her whole face; auburn hair swept into a top knot with a pencil
stuck through it, a big headset with a boom mic and a coiled cord down to her
pack. A pale quilted
vest with a gold yoke, pens in the pocket, a mission patch and an ID badge on
a lanyard; her navy flight jacket tied round her waist by the sleeves. On her
back, the comms pack with its whip antenna and folding umbrella dish. In her
left hand a rugged tablet, at her shoulder the supply crate drone with four
ducted rotors.
"""

import math

import numpy as np
import vm
from vm import Vector, lerp, rot, smoothstep, tr
from voyagers import o6kit as k

SUIT = "hull+ink"
VEST = "F6F0E2"
CREAM = "E9E1CF"
NAVY = "39445A"
DEEP = "232A38"
GOLD = "F0B23C"
YELLOW = "F2DA62"
ORANGE = "D9682F"
STEEL = "A9B0B8"
HAIR0, HAIR1 = "5A2A1B", "A4552F"

BODY = k.Skin([(.765, .058, .060), (.725, .125, .092), (.675, .192, .124), (.60, .207, .143), (.52, .203, .148), (.43, .188, .138), (.33, .172, .126),
               (.22, .166, .123), (.12, .182, .134), (.02, .196, .144), (-.06, .192, .140)], 2.5)


def paint(hexa):
    c = tuple(k.srgb(hexa))
    return lambda co: c


def put(b, bm, hexa, bone, at, local=None, ink=False, metal=False, **kw):
    """Adds a painted piece. The paint sits in the vertices, so every painted
    piece shares one of four surfaces."""
    color = hexa if callable(hexa) else paint(hexa)
    b.add(bm, "rgb:FFFFFF" + ("+metal" if metal else "") + ("+ink" if ink else ""), bone, at=at, local=local, color=color, **kw)


def disc(r0, r1, h, segs=12, bevel=0.0):
    """A turned part along +Y from 0 to h: a wall, one bevel and a cap on top.
    Its bottom stays open, since it always sits on something."""
    rows = [(0.0, r0, r0, 2), (h - bevel, r1, r1, 2)] + ([(h, r1 - bevel, r1 - bevel, 2)] if bevel else [])
    return vm.outward(k.sweep([(0, y, 0) for y, *_ in rows], (1, 0, 0), [k.ring_pts(r, r, segs) for _, r, _, _ in rows]))


# ------------------------------------------------------------------ head

LIFT = tr(0, .034, .004)
SIZE = 1.24


PART = .024  # the parting, a little to her left


def _hair_region(p):
    """1 where she has hair: from behind the visor's brow bar,
    back past the ears, and down to the nape."""
    x, y, z = p.T
    top = k.step(-.007, .007, z - .055 + .10 * np.clip(y + .075, 0, 1))  # its edge hides behind the brow bar
    side = k.step(-.036, -.020, y + .10 * np.clip(z, -1, .05))
    return np.maximum(top, side) * k.step(-.100, -.080, z + .25 * np.clip(y, -1, .05))


def _strands(p):
    """Grooves: fanning from the parting in front, up to the knot behind."""
    x, y, z = p.T
    back = np.arctan2(np.abs(x), .30 * (y + .10) + .55 * (z + .02) + .035) * 46 + np.sin(y * 34) * .9
    fan = np.arctan2(x - PART, .118 - z) * 15 + np.sin(z * 60) * .5
    f = k.step(-.015, -.045, y)
    return (.5 + .5 * np.sin(back)) * (1 - f) + (.5 + .5 * np.sin(fan)) * f


def _bang(p):
    """How much the swept bang stands off the forehead."""
    x, y, z = p.T
    return k.step(-.02, -.055, y) * k.step(.0, .030, np.abs(x - PART)) * k.step(.118, .085, z) * k.step(.052, .072, z)


MASK = k.Skin([(.120, .080, .092), (.090, .110, .131), (.050, .116, .141), (.005, .115, .143), (-.040, .106, .138), (-.080, .090, .126), (-.110, .070, .106), (-.128, .046, .080)], 2.2)


def visor(b, h):
    """Mirrored gold from her hairline to below the nose, a navy jaw guard under
    it. No face shows."""
    def top(a):
        return .093 - .012 * (a / 80) ** 2

    def low(a):
        return -.040 - .016 * math.exp(-(a / 20) ** 2) + .026 * smoothstep(30, 78, abs(a))

    def panel(a0, a1, hi, lo, lift, thick, cols, rows):
        g = [[MASK.around(a, lerp(hi(a), lo(a), j / rows), lift)[0] for j in range(rows + 1)] for a in [lerp(a0, a1, i / cols) for i in range(cols + 1)]]
        return k.shell(g, thick)[0]

    def gold(co):
        """Sky above, a dark horizon, warm ground below: what the mirror sees."""
        if co.y > .004:
            c = k.srgb("F0B63A") + (k.srgb("FFE28A") - k.srgb("F0B63A")) * smoothstep(.0, .085, co.y)
        else:
            c = k.srgb("8F5517") + (k.srgb("D08F2C") - k.srgb("8F5517")) * smoothstep(-.004, -.05, co.y)
        return tuple(c)
    put(b, panel(-78, 78, top, lambda a: .006, .010, .008, 22, 5), gold, h, "head", ao=False)
    put(b, panel(-78, 78, lambda a: .006, low, .010, .008, 22, 3), lambda co: gold(Vector((co.x, min(co.y, .003), co.z))), h, "head", ao=False)
    # Two slanted streaks of light across her right side.
    for a0, a1 in ((-46, -34), (-29, -25)):
        g = [[MASK.around(a + 15 * j / 5, lerp(.016, .078, j / 5), .0115)[0] for j in range(6)] for a in (a0, (a0 + a1) / 2, a1)]
        put(b, k.shell(g, .001)[0], "FFF8DF", h, "head", ao=False)
    # A dark seal all round it, and a gold brow bar.
    ang = [lerp(-78, 78, i / 20) for i in range(21)]
    ring = [MASK.around(a, top(a), .010)[0] for a in ang] + [MASK.around(a, low(a), .010)[0] for a in reversed(ang)]
    put(b, vm.tube(ring + ring[:1], .0065, 5), DEEP, h, "head")
    put(b, k.sweep([MASK.around(a, top(a) + .010, .015)[0] for a in ang[::2]], (0, 1, 0), k.chamfered(.018, .016, .004)), GOLD, h, "head", flat=True)
    # Jaw guard: two cheek plates and a grille over the mouth.
    put(b, panel(-74, 74, lambda a: low(a) - .010, lambda a: -.112 + .040 * smoothstep(25, 74, abs(a)), .008, .012, 18, 4), NAVY, h, "head", ink=True)
    p, n = MASK.around(0, -.088, .012)
    f = k.place(p, n)
    put(b, k.plate([(-.030, -.017), (.030, -.017), (.038, .004), (.030, .017), (-.030, .017), (-.038, .004)], .016, .004), CREAM, h, "head", f, flat=True)
    for i in range(3):
        put(b, k.bar(.044, .0045, .010), DEEP, h, "head", f @ tr(0, .009 - i * .009, .005), flat=True)
    for s in (-1, 1):
        for i in range(3):
            p, n = MASK.around((34 + i * 9) * s, -.066 + i * .007, .010)
            put(b, k.bar(.007, .026, .008), ORANGE if i == 0 else STEEL, h, "head", k.place(p, n) @ rot(z=-14 * s), flat=True)


def head(b, torso):
    h = b.bone("head")

    face = k.Face(size=SIZE)  # only the skull her hair lies on: the visor covers the rest
    b.add(MASK.mesh(26, cap0=.3, cap1=.3), "rgb:FFFFFF", h, at="head", color=paint(DEEP))
    put(b, vm.loft([(-.17, .070, .068, 2), (-.135, .066, .068, 2), (-.10, .070, .074, 2), (-.05, .070, .074, 2)], 14, cap0=None, cap1=None), NAVY, h, "head", tr(0, 0, -.012))

    # Hair: a skin over the skull that dives under the face at the hairline.
    def field(p):
        q = face.to_sculpt(p)
        w = _hair_region(q)
        full = .013 + .007 * k.step(.03, .12, q[:, 2]) + .009 * _bang(q)
        return (face.skull(q) - (full * w - .014 * (1 - w)) - (_strands(q) - .5) * .0045 * w) * SIZE

    def shade(p):
        q = face.to_sculpt(p)
        t = _strands(q)
        c = np.outer(1 - t, k.srgb(HAIR0)) + np.outer(t, k.srgb(HAIR1))
        # Twelve years on the desk: a gray streak at each temple.
        return k.mix(c, k.srgb("CFC6BA"), .6 * np.exp(-((q[:, 1] + .010) ** 2 / .0003 + (q[:, 2] - .040) ** 2 / .0010)))
    cap = k.sculpt(field, face.center, k.dense_front(36, 20), [-50, -34, -20, -6, 6, 15, 22, 28, 34, 40, 47, 55, 64, 74, 82])
    inside = [f for f in cap.faces if max(_hair_region(face.to_sculpt(np.array([v.co for v in f.verts])))) < .02]
    vm.bmesh.ops.delete(cap, geom=inside, context='FACES')
    b.add(cap, "rgb:FFFFFF", h, at="head", local=LIFT, color=k.paint(shade), ao=False)
    # Top knot: a twisted coil in a gold tie, a yellow pencil through it.
    knot = LIFT @ tr(0, .186, -.066) @ rot(x=-24)

    def twist(co):
        a, r = math.atan2(co.x, co.z), math.hypot(co.x, co.z)
        f = 1 + .075 * math.sin(3 * a + co.y * 46)
        return Vector((co.x * f, co.y, co.z * f)) if r > 1e-6 else co

    def coil(co):
        t = .5 + .5 * math.sin(3 * math.atan2(co.x, co.z) + co.y * 46)
        return tuple(k.srgb(HAIR0) * (1 - t) + k.srgb(HAIR1) * t)
    b.add(vm.deform(vm.ellipsoid(.066, .056, .066, 22, 9), twist), "rgb:FFFFFF+ink", h, at="head", local=knot, color=coil)
    put(b, vm.torus(.046, .012, 14, 5), GOLD, h, "head", knot @ tr(0, -.044, 0))
    pen = knot @ tr(0, .006, .010) @ rot(z=72, y=24)
    put(b, disc(.0095, .0095, .172, 6), "F2C531", h, "head", pen @ tr(0, -.090, 0), flat=True)
    put(b, disc(.0005, .0095, .026, 6), "EBC9A0", h, "head", pen @ tr(0, -.116, 0))
    put(b, disc(.0110, .0110, .016, 8), STEEL, h, "head", pen @ tr(0, .082, 0), metal=True)
    put(b, disc(.0105, .0095, .018, 8, .003), "D8707A", h, "head", pen @ tr(0, .098, 0))

    visor(b, h)

    # Headset: a padded band over the crown and two big ear cups.
    band = [(math.sin(a) * .144, math.cos(a) * .192 + .020, -.004 - .012 * math.cos(a)) for a in [math.radians(lerp(-84, 84, i / 18)) for i in range(19)]]
    put(b, k.sweep(band[::2], (0, 0, 1), k.chamfered(.036, .018, .005)), DEEP, h, "head", ink=True, flat=True)
    put(b, k.sweep([(x * 1.055, y * 1.0 + .0075, z) for x, y, z in band[4:15:2]], (0, 0, 1), k.chamfered(.022, .010, .003)), GOLD, h, "head", flat=True)
    for s in (-1, 1):
        cup = tr(.114 * s, .030, -.006) @ rot(z=-90 * s)
        put(b, disc(.056, .060, .024, 18, .008), "1B2029", h, "head", cup @ tr(0, -.006, 0))
        put(b, disc(.062, .050, .034, 18, .008), NAVY, h, "head", cup @ tr(0, .016, 0), ink=True)
        b.add(vm.torus(.042, .0070, 14, 3), "team", h, at="head", local=cup @ tr(0, .050, 0), ao=False)
        put(b, disc(.034, .030, .010, 16, .003), YELLOW, h, "head", cup @ tr(0, .048, 0))
        put(b, k.block(.020, .070, .024, .005), STEEL, h, "head", tr(.149 * s, .088, -.006) @ rot(z=8 * s), metal=True, flat=True)
    # Boom mic, clear of the jaw guard even when the arm swings in.
    m = b.bone("_boom")
    put(b, disc(.018, .018, .016, 10, .003), STEEL, m, "_boom", tr(.006, .010, -.004) @ rot(z=-90), metal=True)
    put(b, vm.tube([(.010, .010, -.004), (.012, -.016, .040), (.000, -.036, .110), (-.040, -.046, .170), (-.074, -.046, .186)], .0065, 6), DEEP, m, "_boom")
    put(b, vm.ellipsoid(.024, .017, .017, 10, 6), "14181F", m, "_boom", tr(-.086, -.046, .190) @ rot(y=20))
    b.add(vm.torus(.0165, .0045, 10, 3), "core", m, at="_boom", local=tr(-.068, -.046, .184) @ rot(z=90) @ rot(x=-20), ao=False)

    # Coiled cord from the left cup to the pack, held by both ends.
    def slack(co):
        t = smoothstep(1.60, 1.78, co[1])
        return {h: t, torso: 1 - t}
    path = [Vector(p) for p in ((.160, 1.800, -.010), (.178, 1.735, -.045), (.180, 1.670, -.100), (.160, 1.610, -.165), (.135, 1.585, -.215))]
    cord = []
    for i in range(49):
        t = i / 48 * (len(path) - 1)
        j = min(int(t), len(path) - 2)
        p = path[j].lerp(path[j + 1], t - j)
        a = i * 2 * math.pi / 6
        r = .013 * min(1, i / 4, (48 - i) / 4)
        cord.append(p + Vector((math.cos(a) * r, 0, math.sin(a) * r)))
    put(b, vm.tube(cord, .0060, 3), DEEP, slack, "")


# ------------------------------------------------------------------ body

SEAMS = (.655, .566, .477, .389)
VY = [.742, .728, .708, .680, .661, .655, .649, .611, .572, .566, .560, .522, .483, .477, .471, .433, .395, .389, .383, .344, .300]


def _open(y):
    """Half the vest's front opening, in degrees: a V down to the zip."""
    return lerp(3.0, 40.0, smoothstep(.50, .74, y) ** 1.1)


def _puff(y):
    """How far the quilted baffles stand out at height y."""
    if y > .655:
        return .013 + .017 * smoothstep(.67, .74, y)
    return .009 + .010 * abs(math.sin(math.pi * (.655 - y) / .0888)) ** .5


def star(r, r2, points=5):
    return [((r if i % 2 == 0 else r2) * math.sin(math.pi * i / points), (r if i % 2 == 0 else r2) * math.cos(math.pi * i / points)) for i in range(points * 2)][::-1]


def patch(b, bone, at, f, r):
    """Home's mission patch: a gold ring, a planet, a star and an orbit."""
    put(b, disc(r, r, .010, 14), "2D4A78", bone, at, f @ rot(x=90) @ tr(0, -.004, 0))
    put(b, vm.torus(r, r * .11, 14, 3), GOLD, bone, at, f @ rot(x=90) @ tr(0, .006, 0))
    put(b, vm.sphere_patch(r * .80, -89, 89, -10, 70, 8, 2, ry=r * .55, rz=.006, center=(0, -r * .62, .006)), "5FA79A", bone, at, f)
    put(b, vm.slab(star(r * .42, r * .17), .010, 0), "FFF3CF", bone, at, f @ tr(r * .06, r * .32, .006), flat=True)


def body(b, hips, torso):
    waist = vm.split(torso, hips, .16, .16)
    suit = BODY.mesh(18, cap0=None)
    vm.bmesh.ops.delete(suit, geom=[f for f in suit.faces if .36 < f.calc_center_median().y < .50], context='FACES')  # under the vest
    b.add(suit, SUIT, waist, at="torso")
    b.add(vm.loft([(-.135, .140, .108, 2.5), (-.075, .190, .138, 2.6), (-.02, .197, .146, 2.6)], 24, cap0=.3, cap1=None), SUIT, hips, at="torso")
    # Navy undershirt in the V of the vest, and its collar.
    tee, _ = BODY.sheet([-46, -40, -32, -22], [46, 40, 32, 22], [.72, .66, .59, .50], .005, .006, 9)
    put(b, tee, NAVY, torso, "torso")
    g = []
    for i in range(19):
        a = math.radians(lerp(24, 336, i / 18))
        f = .5 + .5 * math.cos(a)
        g.append([(math.sin(a) * r, y - .040 * f, math.cos(a) * r * .98 + z) for r, y, z in ((.096, .728, -.010), (.088, .768, -.012), (.086, .796, -.014))])
    out, lining = k.shell(g, .010)
    put(b, vm.merge(out, lining), NAVY, torso, "torso")
    b.add(vm.loft([(.70, .085, .080, 2), (.755, .066, .066, 2)], 14, cap0=None, cap1=0), "rgb:FFFFFF", torso, at="torso", color=paint(NAVY))

    # Quilted vest, open in a V, with a gold yoke over the shoulders.
    rows = []
    cols = 30
    for i in range(cols + 1):
        rows.append([BODY.around(lerp(_open(y), 360 - _open(y), i / cols), y, _puff(y))[0] for y in VY])
    out, _ = k.shell(rows, .012)

    def quilt(co):
        if min(abs(co.y - y) for y in SEAMS) < .003:
            return tuple(k.srgb("8E846F"))
        return tuple(k.srgb(GOLD if co.y > .655 else VEST))
    put(b, out, quilt, torso, "torso", ink=True)
    for s in (0, 1):  # zip tapes down both front edges
        edge = [BODY.around((360 - _open(y)) if s else _open(y), y, .018)[0] for y in VY]
        put(b, vm.tube([edge[i] for i in (0, 2, 5, 9, 13, 17, 20)], .0075, 4), GOLD, torso, "torso")
    put(b, k.block(.016, .034, .012, .003), STEEL, torso, "torso", tr(.0, .500, BODY.section(.5)[1] + .030), metal=True, flat=True)
    # Team stripe all the way round the hem, between two navy bindings.
    for y0, y1, lift, role in ((.292, .306, .030, None), (.306, .338, .026, "team"), (.338, .350, .030, None)):
        rx, rz = BODY.section((y0 + y1) / 2)
        bm = vm.band(y0, y1, rx + lift, rz + lift, 2.5, .016, 24)
        if role:
            b.add(bm, role, torso, at="torso", ao=False)
        else:
            put(b, bm, NAVY, torso, "torso")

    # Chest pockets with flaps; pens in one, a clip light on the other.
    for s in (-1, 1):
        p, n = BODY.on(.100 * s, .425, .034)
        f = k.place(p, n)
        put(b, k.block(.098, .100, .030, .008), CREAM, torso, "torso", f, ink=True, flat=True)
        put(b, k.block(.106, .034, .038, .006), NAVY, torso, "torso", f @ tr(0, .040, .002), flat=True)
        put(b, vm.ellipsoid(.008, .008, .006, 8, 4), GOLD, torso, "torso", f @ tr(0, .034, .022))
    p, n = BODY.on(-.100, .425, .034)
    f = k.place(p, n)
    for x, c in ((-.026, ORANGE), (-.006, "F2C531"), (.014, "3F78B8")):
        put(b, disc(.0070, .0070, .070, 6), c, torso, "torso", f @ tr(x, .030, -.006))
    # Mission patch, and a lit name tag.
    p, n = BODY.on(-.088, .570, .030)
    patch(b, torso, "torso", k.place(p, n), .040)
    p, n = BODY.on(.100, .580, .028)
    f = k.place(p, n)
    put(b, k.block(.092, .038, .012, .003), DEEP, torso, "torso", f, flat=True)
    b.add(k.block(.076, .022, .014, .003), "core", torso, at="torso", local=f @ tr(0, 0, .003), ao=False, flat=True)

    # Shoulder boards with a team light, over the seam of the sleeve.
    for s in (-1, 1):
        f = tr(.198 * s, .716, -.004) @ rot(z=-19 * s)
        put(b, k.block(.124, .026, .150, .009), NAVY, torso, "torso", f, ink=True, flat=True)
        b.add(k.block(.088, .012, .030, .003), "team", torso, at="torso", local=f @ tr(0, .016, 0), ao=False, flat=True)
        for z in (-.046, .046):
            put(b, k.block(.096, .010, .012, .002), GOLD, torso, "torso", f @ tr(0, .015, z), flat=True)

    # Belt: buckle, radio, and a roll of tape on a clip.
    rx, rz = BODY.section(.185)
    put(b, vm.band(.160, .206, rx + .016, rz + .016, 2.5, .020, 22), DEEP, waist, "torso", ink=True)
    put(b, k.block(.066, .052, .018, .006), GOLD, waist, "torso", tr(0, .183, rz + .018), flat=True)
    put(b, k.block(.036, .024, .022, .004), DEEP, waist, "torso", tr(0, .183, rz + .021), flat=True)
    p, n = BODY.around(52, .175, .036)
    f = k.place(p, n)
    put(b, k.block(.060, .096, .040, .008), NAVY, waist, "torso", f, ink=True, flat=True)
    b.add(k.block(.036, .022, .012, .003), "tint", waist, at="torso", local=f @ tr(0, .020, .018), ao=False, flat=True)
    put(b, disc(.007, .005, .060, 6), DEEP, waist, "torso", f @ tr(.018, .046, 0))
    p, n = BODY.around(-50, .172, .034)
    put(b, vm.torus(.034, .015, 12, 5), STEEL, waist, "torso", k.place(p, n) @ rot(x=90), metal=True)

    # Lanyard and ID badge.
    badge = b.bone("_badge")
    for s in (-1, 1):
        pts, nrm = [], []
        for x, y in ((.082, .712), (.074, .660), (.052, .600), (.026, .545), (.004, .502)):
            q, m = BODY.on(x * s, y, .032 if y < .7 else .024)
            pts.append(q); nrm.append(m)
        put(b, vm.ribbon(pts, nrm, .015, .005), ORANGE, torso, "torso")
    put(b, k.block(.014, .026, .012, .003), STEEL, badge, "_badge", tr(0, -.008, .018), metal=True, flat=True)
    card = tr(0, -.066, .022)
    put(b, k.block(.072, .094, .009, .002), "FBF7EA", badge, "_badge", card, ink=True, flat=True)
    put(b, k.bar(.072, .020, .012), ORANGE, badge, "_badge", card @ tr(0, .034, 0), flat=True)
    put(b, k.bar(.030, .034, .012), "6D9AC4", badge, "_badge", card @ tr(-.014, 0, 0), flat=True)
    put(b, vm.ellipsoid(.008, .009, .008, 8, 5), HAIR1, badge, "_badge", card @ tr(-.014, .002, .004))
    for y, w in ((.008, .020), (-.004, .020), (-.028, .052)):
        put(b, k.bar(w, .006, .012), NAVY, badge, "_badge", card @ tr(.018 if w < .03 else 0, y, 0), flat=True)


# ------------------------------------------------------------------ the jacket tied round her waist

def jacket(b, hips, legs):
    swing = b.bone("_jacket")

    def cloth(u, t, off=0.0):
        """u -1..1 from her right hip round the back to her left; t down. Bunched
        where it is tied, with deep folds, and shorter toward the open front."""
        a = math.radians(180 - u * lerp(100, 84, t))
        deep = .35 + .65 * t
        fold = (math.cos(u * 17.0 + .6) * .017 + math.cos(u * 7.5 + 1.3) * .014) * deep
        rx = .208 + .030 * t + fold + off
        rz = .155 + .080 * t - .025 * t * t + fold + off
        y = lerp(.092, -.345, t) + (.10 * abs(u) ** 3 + .012 * math.cos(u * 8.5)) * t
        return (math.sin(a) * rx, y, math.cos(a) * rz)

    def rule(co):
        top = smoothstep(-.06, .08, co[1])
        leg = .42 * smoothstep(-.08, -.36, co[1])
        left = smoothstep(-.10, .10, co[0])
        return {hips: top, swing: (1 - top) * (1 - leg), legs[0]: (1 - top) * leg * left, legs[1]: (1 - top) * leg * (1 - left)}
    cols, rows = 26, 7
    g = [[cloth(lerp(-1, 1, i / cols), j / rows) for j in range(rows + 1)] for i in range(cols + 1)]
    out, _ = k.shell(g, .012)
    _, lining = k.shell([c[::2] + c[-1:] for c in g[::2]], .014)
    put(b, out, NAVY, rule, "torso", ink=True)
    put(b, lining, ORANGE, rule, "torso")
    # Knit hem in gold, a center seam, and the crew patch on the back.
    hem = [[cloth(lerp(-1, 1, i / cols), t, .007) for t in (.90, .955, 1.012)] for i in range(cols + 1)]
    out, _ = k.shell(hem, .022)
    put(b, out, lambda co: tuple(k.srgb(GOLD) * (1.0 if math.sin(math.atan2(co.x, co.z) * 60) > -.2 else .80)), rule, "torso", ink=True)
    for u in (-.50, .50):
        put(b, vm.tube([cloth(u, t, .002) for t in (.06, .2, .35, .5, .65, .8, .88)], .005, 4), DEEP, rule, "torso")
    # A yoke seam and two slash pockets, so it reads as a jacket.
    put(b, vm.tube([cloth(u, .20, .003) for u in [lerp(-.5, .5, i / 8) for i in range(9)]], .005, 4), DEEP, rule, "torso")
    for u in (-.70, .70):
        put(b, vm.tube([cloth(u * .93, .50, .004), cloth(u, .72, .004)], .008, 4), GOLD, rule, "torso")
    p = Vector(cloth(0, .52, .012))
    patch(b, rule, "torso", k.place(p, (0, .16, -1)), .070)
    # The sleeves, rolled round her hips and knotted off center.
    ring = []
    for i in range(28):
        a = 2 * math.pi * i / 28
        ring.append((math.sin(a) * .216, .086 + .010 * math.sin(3 * a) - .016 * math.cos(a), math.cos(a) * .163))
    roll = [[(x * (1 + .10 * math.sin(i * 2.1)), y * (1 + .10 * math.sin(i * 2.1))) for x, y in k.ring_pts(.030, .024, 6)] for i in range(28)]
    put(b, k.sweep(ring, (0, 1, 0), roll, close=True), NAVY, hips, "torso", ink=True)
    put(b, vm.ellipsoid(.040, .036, .034, 10, 6), NAVY, hips, "torso", tr(.050, .066, .180) @ rot(z=24), ink=True)
    put(b, vm.torus(.030, .014, 10, 5), "4A5772", hips, "torso", tr(.050, .066, .188) @ rot(z=70))
    for pts, thigh in (([(.056, .052, .190), (.078, -.010, .196), (.092, -.080, .186), (.098, -.150, .176)], legs[0]),
                       ([(.040, .050, .190), (.022, -.020, .194), (.012, -.090, .182), (-.004, -.185, .172)], None)):
        q = []
        for a, e in zip(pts, pts[1:]):
            q += [Vector(a).lerp(Vector(e), t) for t in (0, .5)]
        q.append(Vector(pts[-1]))

        def hang(co, thigh=thigh):
            t = .55 * smoothstep(.03, -.16, co[1])
            return {hips: 1 - t, thigh: t} if thigh is not None else {hips: 1 - t, legs[0]: t * .5, legs[1]: t * .5}
        secs = [k.ring_pts(w, .017 + .004 * (i % 2), 7) for i, w in enumerate((.022, .030, .034, .037, .037, .038, .036))]
        put(b, k.sweep(q, (1, 0, 0), secs), NAVY, hang, "torso", ink=True)
        put(b, k.sweep([q[-1] + Vector((0, .012, 0)), q[-1] + Vector((0, -.030, -.002))], (1, 0, 0), [k.ring_pts(.040, .023, 10), k.ring_pts(.033, .019, 10)]),
            GOLD, hang, "torso", ink=True)


# ------------------------------------------------------------------ comms pack

def pack(b, torso):
    m = tr(0, .475, -.222)
    put(b, k.block(.312, .330, .134, .018, (.94, .90)), CREAM, torso, "torso", m, ink=True, flat=True)
    # A navy frame of tubes with corner guards.
    for s in (-1, 1):
        put(b, vm.tube([(.166 * s, .310, -.180), (.172 * s, .320, -.285), (.166 * s, .640, -.278), (.150 * s, .672, -.200)], .013, 6), NAVY, torso, "torso", ink=True)
    for y in (.330, .622):
        put(b, k.block(.330, .026, .150, .006), NAVY, torso, "torso", tr(0, y, -.222), flat=True)
    # Lid panel with a speaker grille and three lamps; the team bar below.
    face = tr(0, .475, -.291) @ rot(y=180)
    put(b, k.block(.236, .118, .020, .006), DEEP, torso, "torso", face @ tr(0, .062, 0), flat=True)
    for i in range(3):
        b.add(vm.ellipsoid(.016, .016, .010, 8, 4), "core", torso, at="torso", local=face @ tr(-.064 + i * .064, .092, .010), ao=False)
        put(b, vm.torus(.019, .005, 10, 3), GOLD, torso, "torso", face @ tr(-.064 + i * .064, .092, .009) @ rot(x=90))
    for i in range(3):
        put(b, k.bar(.180, .009, .012), STEEL, torso, "torso", face @ tr(0, .052 - i * .019, .007), flat=True)
    b.add(k.block(.250, .040, .026, .005), "team", torso, at="torso", local=face @ tr(0, -.034, .002), ao=False, flat=True)
    put(b, k.block(.150, .060, .044, .008), GOLD, torso, "torso", face @ tr(0, -.096, .004), ink=True, flat=True)
    put(b, k.block(.040, .034, .052, .004), DEEP, torso, "torso", face @ tr(0, -.084, .008), flat=True)
    # A cable reel on each side.
    for s in (-1, 1):
        r = tr(.164 * s, .425, -.222) @ rot(z=-90 * s)
        put(b, disc(.052, .052, .012, 16, .003), NAVY, torso, "torso", r @ tr(0, .030, 0), ink=True)
        put(b, vm.lathe([(.040, 0), (.046, .007), (.040, .014), (.046, .021), (.040, .030)], 10), ORANGE, torso, "torso", r)
        put(b, disc(.016, .016, .014, 8, .003), GOLD, torso, "torso", r @ tr(0, .036, 0))
    # Straps over the shoulders to the chest pockets.
    for s in (-1, 1):
        pts, nrm = [], []
        for x, y in ((.142, .462), (.152, .540), (.153, .610), (.146, .668)):
            q, n = BODY.on(x * s, y, .036)
            pts.append(q); nrm.append(n)
        for x, y, z, ny, nz in ((.130, .752, .048, 1, .35), (.126, .758, -.040, 1, -.3), (.118, .700, -.158, .4, -1)):
            pts.append(Vector((x * s, y, z))); nrm.append(Vector((0, ny, nz)))
        put(b, vm.ribbon(pts, nrm, .046, .014), NAVY, torso, "torso", ink=True)
        q, n = BODY.on(.153 * s, .625, .044)
        put(b, k.block(.058, .026, .014, .004), GOLD, torso, "torso", k.place(q, n), flat=True)

    # Whip antenna on a spring.
    a = b.bone("_antenna")
    put(b, disc(.026, .020, .044, 10, .005), NAVY, a, "_antenna", tr(0, -.012, 0), ink=True)
    coil = [(.014 * math.cos(i * math.pi / 3), .030 + i * .0030, .014 * math.sin(i * math.pi / 3)) for i in range(25)]
    put(b, vm.tube(coil, .0055, 3), GOLD, a, "_antenna")
    put(b, vm.tube([(0, .02, 0), (0, .20, 0), (0, .36, 0), (0, .545, 0)], .009, 6, [.009, .008, .0065, .005]), STEEL, a, "_antenna", metal=True)
    for y in (.20, .36):
        put(b, disc(.012, .012, .018, 8, .003), GOLD, a, "_antenna", tr(0, y, 0))
    b.add(vm.ellipsoid(.027, .027, .027, 12, 8), "core", a, at="_antenna", local=tr(0, .560, 0), ao=False)

    # The folding dish: eight petals like an umbrella on a jointed arm.
    j = b.bone("_dish_arm")
    put(b, disc(.032, .026, .036, 12, .005), NAVY, j, "_dish_arm", tr(0, -.014, 0), ink=True)
    put(b, disc(.014, .014, .165, 8, .003), STEEL, j, "_dish_arm", metal=True, ink=True)
    d = b.bone("_dish")
    put(b, disc(.022, .022, .052, 10, .004), GOLD, d, "_dish", tr(-.026, 0, 0) @ rot(z=-90))
    tilt = rot(x=-60)
    n = 16

    def petal(r, i, lift=0.0):
        a = 2 * math.pi * i / n
        rr = r * (1.0 if i % 2 == 0 else .945)  # points at the ribs, cloth pulled in between
        return Vector((rr * math.cos(a), 1.9 * r * r + lift - (.004 if i % 2 else 0), rr * math.sin(a)))
    for up, c in ((True, "E9C450"), (False, "FFF8E8")):
        bm = vm.bmesh.new()
        lift = .006 if up else 0
        hub = bm.verts.new((0, lift, 0))
        loops = [[bm.verts.new(petal(r, i, lift)) for i in range(n)] for r in (.055, .105, .160)]
        for i in range(n):
            e = (i + 1) % n
            bm.faces.new((hub, loops[0][i], loops[0][e]))
            for p, q in zip(loops, loops[1:]):
                bm.faces.new((p[i], q[i], q[e], p[e]))
        bm.normal_update()
        if (sum(f.normal.y for f in bm.faces) > 0) != up:
            vm.bmesh.ops.reverse_faces(bm, faces=bm.faces)
        put(b, bm, c, d, "_dish", tilt, ink=not up, ao=False)
    put(b, k.sweep([petal(.161, i, .003) for i in range(n)], (0, 1, 0), k.ring_pts(.006, .006, 5), close=True), NAVY, d, "_dish", tilt)
    for i in range(0, n, 2):
        put(b, vm.tube([petal(r, i, .009) for r in (.02, .09, .158)], .004, 4), NAVY, d, "_dish", tilt)
        put(b, vm.tube([petal(r, i, -.005) for r in (.02, .09, .158)], .005, 4), NAVY, d, "_dish", tilt)
    for i in (0, 5, 11):
        a = 2 * math.pi * i / n
        put(b, vm.tube([(.10 * math.cos(a), .022, .10 * math.sin(a)), (0, .118, 0)], .004, 4), STEEL, d, "_dish", tilt)
    put(b, disc(.020, .012, .026, 10, .003), NAVY, d, "_dish", tilt @ tr(0, .104, 0))
    b.add(vm.ellipsoid(.017, .012, .017, 10, 6), "core", d, at="_dish", local=tilt @ tr(0, .100, 0), ao=False)


# ------------------------------------------------------------------ limbs

def leg(b, name, side):
    thigh, shin = b.leg(name, -.48, -.87)
    knee = vm.split(thigh, shin, -.48, .14)
    rings = []
    for y, r in ((.05, .090), (-.06, .097), (-.18, .090), (-.31, .080), (-.42, .081), (-.455, .074), (-.49, .078), (-.525, .072), (-.60, .075),
                 (-.665, .073), (-.695, .080), (-.725, .073), (-.75, .079), (-.775, .070)):
        rings.append((y, r, r * 1.05, 2.3))
    b.add(vm.loft(rings, 12, cap0=.5, cap1=None), SUIT, knee, at=name)
    # Gold side stripe, a cargo pocket and a strapped knee pad.
    sk = k.Skin([(y, x, z) for y, x, z, _ in rings], 2.3)
    out, _ = sk.sheet(90 * side - 11, 90 * side + 11, [-.05, -.12, -.20, -.29, -.38], .005, .006, 3)
    put(b, out, GOLD, thigh, name)
    p, n = sk.around(66 * side, -.245, .016)
    f = k.place(p, n)
    put(b, k.block(.092, .120, .034, .008), CREAM, thigh, name, f, ink=True, flat=True)
    put(b, k.block(.100, .036, .042, .006), NAVY, thigh, name, f @ tr(0, .048, 0), flat=True)
    if side < 0:  # a rolled chart sticks out
        put(b, disc(.012, .012, .110, 8, .002), "FBF7EA", thigh, name, f @ tr(-.020, .020, -.004) @ rot(z=6))
        put(b, disc(.0135, .0135, .014, 8), ORANGE, thigh, name, f @ tr(-.026, .078, -.004) @ rot(z=6))
    pad, _ = k.Skin([(-.40, .080, .084), (-.48, .082, .092), (-.56, .078, .084)], 2.2).sheet([-40, -54, -54, -40], [40, 54, 54, 40], [-.418, -.455, -.510, -.550], .012, .016, 7)
    put(b, pad, NAVY, vm.split(thigh, shin, -.48, .06), name, ink=True)
    put(b, k.block(.056, .050, .016, .006), GOLD, vm.split(thigh, shin, -.48, .06), name, tr(0, -.482, .107), flat=True)
    # Boots: navy, laced, a cream toe cap on a thick sole.
    hexa = "rgb:FFFFFF+ink"
    k_boot(b, name, shin, hexa)
    put(b, vm.band(-.775, -.735, .080, .084, 2.2, .018, 12), GOLD, shin, name)


def k_boot(b, name, shin, role):
    f = -.96
    rings = [(f + .024, .066, .124, 2.8, 0, .040), (f + .045, .073, .133, 2.8, 0, .040), (f + .080, .071, .116, 2.5, 0, .028), (f + .125, .063, .082, 2.3, 0, .008),
             (f + .170, .066, .072, 2.2, 0, -.002), (f + .215, .073, .077, 2.2)]
    b.add(vm.loft(rings, 14, cap0=None, cap1=None), role, shin, at=name, color=paint(NAVY))
    b.add(vm.loft([(f, .074, .137, 3.0, 0, .040), (f + .014, .080, .143, 3.0, 0, .040), (f + .032, .078, .141, 3.0, 0, .040)], 16, cap0=0, cap1=0), role, shin, at=name,
          color=paint("EDE6D6"))
    put(b, vm.sphere_patch(.080, -88, 88, 3, 78, 10, 5, ry=.066, rz=.090, center=(0, f + .030, .096)), CREAM, shin, name)
    for i in range(3):
        put(b, vm.tube([(-.034, f + .098 + i * .024, .122 - i * .024), (0, f + .106 + i * .024, .130 - i * .024), (.034, f + .098 + i * .024, .122 - i * .024)], .0055, 4),
            GOLD, shin, name)


def arm(b, name, hand, side):
    upper, fore = b.arm(name, -.30)
    elbow = vm.split(upper, fore, -.30, .12)
    rings = []
    for y, r in ((.070, .046), (.045, .070), (-.01, .077), (-.07, .072), (-.12, .069), (-.155, .073), (-.18, .066), (-.21, .071), (-.24, .063), (-.27, .067), (-.295, .060)):
        rings.append((y, r, r, 2.1))
    b.add(vm.loft(rings, 11, cap0=.5, cap1=None), SUIT, elbow, at=name)
    # Sleeves rolled above the forearm, orange lining out.
    put(b, vm.loft([(-.325, .056, .056, 2), (-.332, .070, .070, 2), (-.312, .076, .076, 2), (-.290, .072, .072, 2), (-.276, .062, .062, 2)], 14, cap0=None, cap1=None), ORANGE, fore, name, ink=True)
    skin = "D2966F"
    b.add(vm.loft([(-.29, .050, .050, 2), (-.36, .049, .048, 2), (-.44, .042, .041, 2), (-.55, .034, .036, 2)], 12, cap0=None, cap1=None), "rgb:FFFFFF+ink", fore, at=name,
          color=paint(skin))
    # Shoulder patch.
    if side > 0:
        patch(b, upper, name, tr(.076, -.050, 0) @ rot(y=90), .036)
    else:
        f = tr(-.076, -.050, 0) @ rot(y=-90)
        put(b, k.block(.066, .046, .010, .003), "2D4A78", upper, name, f, flat=True)
        for i, c in enumerate(("FBF7EA", ORANGE, "FBF7EA")):
            put(b, k.bar(.058, .007, .013), c, upper, name, f @ tr(0, .012 - i * .012, 0), flat=True)
    # Fingerless gloves; a fat mission watch on the left, a cord bracelet on the right.
    h = b.bone(hand)
    put(b, vm.loft([(.098, .042, .043, 2), (.090, .045, .046, 2), (.060, .043, .045, 2), (.030, .036, .040, 2)], 12, cap0=None, cap1=None), NAVY, h, hand, ink=True)
    if side > 0:
        put(b, vm.band(.106, .136, .046, .046, 2, .010, 14), ORANGE, h, hand)
        w = tr(.046, .121, .010) @ rot(z=-90)
        put(b, disc(.030, .028, .014, 14, .003), STEEL, h, hand, w, metal=True)
        b.add(vm.ellipsoid(.021, .004, .021, 12, 4), "tint", h, at=hand, local=w @ tr(0, .014, 0), ao=False)
        holding(b, h, hand)
    else:
        put(b, vm.torus(.043, .006, 12, 4), ORANGE, h, hand, tr(0, .120, 0))

        def glove(co):
            return tuple(k.srgb(NAVY if co.y > -.108 else skin))
        put(b, k.open_hand(side, .85, 1.06), glove, h, hand, tr(0, .030, 0), ink=True)


def holding(b, h, hand):
    """The left hand, gripping the tablet's lower edge: fingers flat behind
    it, thumb on the frame."""
    def glove(co):
        return tuple(k.srgb(NAVY if co.z < .052 else "D2966F"))
    palm = vm.loft([(.035, .034, .036, 2.2), (.008, .040, .036, 2.4, 0, .004), (-.024, .044, .032, 2.6, 0, .008), (-.052, .040, .022, 2.6, 0, .012)], 12, cap0=.2, cap1=.5)
    parts = [palm]
    for i, x in enumerate((.033, .011, -.011, -.032)):
        n = (.112, .124, .118, .096)[i]
        parts.append(vm.tube([(x, -.040, .012), (x * 1.08, -.050, .040), (x * 1.18, -.051, .040 + (n - .04) * .55), (x * 1.22, -.047, n)], .0115, 6, [.0115, .0125, .0115, .008]))
    parts.append(vm.tube([(-.030, .004, .012), (-.040, .006, .040), (-.038, .003, .076), (-.034, .000, .098)], .012, 6, [.013, .0135, .012, .008]))
    put(b, vm.merge(*parts), glove, h, hand, ink=True)


# ------------------------------------------------------------------ tablet and crate drone

def tablet(b):
    """Its pivot sits in her palm; the slate stands up from there, screen (+Y) to her."""
    t = b.bone("_tablet")
    m = tr(0, 0, .068)
    out = [(x, z) for x, z in k.chamfered(.310, .218, .026)]
    put(b, k.plate(out, .026, .005), NAVY, t, "_tablet", m @ rot(x=-90), ink=True, flat=True)
    for sx in (-1, 1):
        for sz in (-1, 1):
            put(b, k.block(.052, .036, .052, .010), GOLD, t, "_tablet", m @ tr(.138 * sx, 0, .092 * sz), flat=True)
    b.add(k.block(.250, .010, .160, .003), "var:_tablet_glow", t, at="_tablet", local=m @ tr(0, .012, 0), ao=False, flat=True)
    # On screen: a ground track, three crates and a map frame.
    track = [(x, .019, .034 * math.sin(x * 30)) for x in [lerp(-.110, .110, i / 14) for i in range(15)]]
    put(b, vm.tube(track, .0035, 4), "8A5A12", t, "_tablet", m, ao=False)
    for i in range(3):
        b.add(k.bar(.024, .006, .024), "core", t, at="_tablet", local=m @ tr(-.070 + i * .070, .0185, -.052), ao=False, flat=True)
    # The back others see: Home's star, a handle, and a team light bar.
    put(b, disc(.046, .046, .008, 18, .002), CREAM, t, "_tablet", m @ tr(.0, -.013, .034) @ rot(x=180))
    put(b, vm.slab(star(.038, .016), .008, 0), ORANGE, t, "_tablet", m @ tr(0, -.022, .034) @ rot(x=90), flat=True)
    b.add(k.block(.190, .012, .018, .003), "team", t, at="_tablet", local=m @ tr(0, -.013, .092), ao=False, flat=True)
    put(b, disc(.006, .004, .060, 6), STEEL, t, "_tablet", m @ tr(.120, 0, .100) @ rot(x=90), metal=True)
    b.add(vm.ellipsoid(.009, .009, .009, 8, 5), "core", t, at="_tablet", local=m @ tr(.120, 0, .164), ao=False)


def drone(b):
    c = b.bone("_crate_spin")
    add = lambda bm, hexa, local=None, **kw: put(b, bm, hexa, c, "_crate_spin", local, **kw)
    # The crate: ribbed cream panels in a yellow frame with navy corners.
    add(k.block(.272, .220, .272, .010), "FFF6E0", ink=True, flat=True, ao=False)
    for y in (-.104, .098):
        for a in range(4):
            add(k.bar(.260, .036, .026), YELLOW, rot(y=90 * a) @ tr(0, y, .136), flat=True, ink=True, ao=False)
    for sx in (-1, 1):
        for sz in (-1, 1):
            add(k.block(.050, .250, .050, .010), NAVY, tr(.135 * sx, -.002, .135 * sz), ink=True, flat=True)
    for a in range(4):
        f = rot(y=90 * a) @ tr(0, -.004, .138)
        for x in (-.080, .080):
            add(k.bar(.014, .160, .012), "CFC5AF", f @ tr(x, 0, 0), flat=True)
        if a % 2 == 0:  # front and back: a relief cross on a round plate
            add(disc(.058, .058, .014, 18, .003), NAVY, f @ rot(x=90) @ tr(0, -.004, 0))
            for w, h in ((.070, .022), (.022, .070)):
                b.add(k.bar(w, h, .012), "core", c, at="_crate_spin", local=f @ tr(0, 0, .010), ao=False, flat=True)
        else:  # sides: a latch and a carry handle
            add(k.block(.062, .046, .022, .005), GOLD, f @ tr(0, .040, .006), flat=True)
            add(vm.tube([(-.046, -.040, .004), (-.040, -.044, .036), (.040, -.044, .036), (.046, -.040, .004)], .009, 6), DEEP, f)
    # Lid: the flight box with a lit cross that reads from above.
    add(k.block(.170, .046, .170, .012, (.84, .84)), NAVY, tr(0, .136, 0), ink=True, flat=True)
    for w, d in ((.104, .034), (.034, .104)):
        b.add(k.block(w, .012, d, .003), "core", c, at="_crate_spin", local=tr(0, .162, 0), ao=False, flat=True)
    # Four arms, four ducted rotors.
    for i in range(4):
        a = 2 * math.pi * (i + .5) / 4
        d = Vector((math.sin(a), 0, math.cos(a)))
        arm_ = k.sweep([d * .085 + Vector((0, .138, 0)), d * .16 + Vector((0, .150, 0)), d * .275 + Vector((0, .142, 0))], (d.z, 0, -d.x),
                       [k.chamfered(.036, .026, .006), k.chamfered(.030, .022, .006), k.chamfered(.022, .018, .005)])
        add(arm_, STEEL, metal=True, flat=True, ink=True)
        p = tr(*(d * .275)) @ tr(0, .150, 0)
        add(vm.loft([(-.026, .086, .086, 2), (-.030, .098, .098, 2), (.022, .102, .102, 2), (.030, .092, .092, 2), (-.026, .086, .086, 2)], 14, cap0=None, cap1=None),
            NAVY, p, ink=True)
        b.add(vm.torus(.095, .0085, 14, 3), "team", c, at="_crate_spin", local=p @ tr(0, .031, 0), ao=False)
        add(disc(.020, .015, .040, 10, .004), GOLD, p @ tr(0, -.008, 0))
        for j in range(3):
            blade = [(-.012, .010), (-.020, .076), (.006, .084), (.016, .012)]
            b.add(vm.slab(blade[::-1], .005, 0), "team", c, at="_crate_spin", local=p @ tr(0, .014, 0) @ rot(y=120 * j + 30 * i) @ rot(x=90) @ rot(y=14), ao=False, flat=True)
    # Landing skids and a drop hook underneath.
    for s in (-1, 1):
        add(vm.tube([(.105 * s, -.110, -.090), (.120 * s, -.158, -.110), (.120 * s, -.158, .110), (.105 * s, -.110, .090)], .010, 6), STEEL, metal=True, ink=True)
    b.add(vm.ellipsoid(.030, .018, .030, 8, 4), "tint", c, at="_crate_spin", local=tr(0, -.114, 0), ao=False)


def build(b: vm.Build):
    hips, torso = b.bone("hips"), b.bone("torso")
    legs = (b.leg("leg_l", -.48, -.87)[0], b.leg("leg_r", -.48, -.87)[0])
    body(b, hips, torso)
    jacket(b, hips, legs)
    pack(b, torso)
    leg(b, "leg_l", 1)
    leg(b, "leg_r", -1)
    arm(b, "arm_l", "hand_l", 1)
    arm(b, "arm_r", "hand_r", -1)
    head(b, torso)
    tablet(b)
    drone(b)
