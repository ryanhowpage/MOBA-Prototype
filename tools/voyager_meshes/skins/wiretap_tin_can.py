"""Tin Can Phone (Dock): Wiretap, made in the back yard.

The head is a big tin can with a paper label, its lid bent open; a coat button
turns on the front of it (`_reel`). The coat is a cardboard box with tape seams
and drawn-on lapels, the reel on the back a kite spool (`_spool`) with a small
kite on the aerial's place, and the clamp a second tin can whose lid opens
(`_jaw_l`, `_jaw_r`).
"""

import math

import bmesh
import vm
from skinkit import Skin, turned
from skins import _sea_life as sea, _signals as sig, _sky as sky
from skins._wires import disc, ringed, tick
from vm import Vector, lerp, rot, smoothstep, tr
from voyagers import o6kit as k, wiretap as w

TIN, TIN_LT, TIN_DK = "C9CFD4", "EEF2F2", "8B9298"
CARD, CARD_LT, CARD_DK = "C6975C", "E4BF88", "8A6236"
TAPE, STRING, ORANGE, CREAM, LEAF, WOOD = "F1DEAC", "F4E8C8", "F0842A", "FFF4DC", "5E9A48", "D9A964"
LENS = "var:_lens_mat"
BOX = k.Skin([(.655, .172, .128), (.640, .212, .160), (.110, .216, .164), (.095, .200, .150)], 8)


def card(co):
    """Cardboard: a little lighter on top, faint ribs."""
    return sky.mix(CARD, CARD_LT, .16 + .16 * math.sin(co[0] * 150) * math.sin(co[2] * 130) + .25 * smoothstep(.0, .7, co[1]))


def can(r, h, lip=.006):
    """A tin can standing on Y with pressed ridges, open on top."""
    pts = [(0, -h), (r - .006, -h), (r + lip, -h + .003), (r + lip, -h + .013), (r, -h + .017)]
    for i in range(3):
        y = -h + .030 + .016 * i
        pts += [(r, y - .005), (r - .005, y), (r, y + .005)]
    pts += [(r, h - .040), (r - .005, h - .030), (r, h - .020), (r + lip, h - .012), (r + lip, h), (r - .008, h), (r - .012, h - .05), (0, h - .05)]
    return pts


def panel(at, nu, nv, thick):
    """A closed board between at(u, v) and the same `thick` further in. (A
    shell() of a flat grid can't tell its outside from its inside.)"""
    bm = bmesh.new()
    face, back = [[[bm.verts.new(at(i / nu, j / nv, -d)) for j in range(nv + 1)] for i in range(nu + 1)] for d in (0, thick)]
    for g in (face, back):
        for i in range(nu):
            for j in range(nv):
                bm.faces.new((g[i][j], g[i + 1][j], g[i + 1][j + 1], g[i][j + 1]))
    loop = [(i, 0) for i in range(nu)] + [(nu, j) for j in range(nv)] + [(i, nv) for i in range(nu, 0, -1)] + [(0, j) for j in range(nv, 0, -1)]
    for (a, c), (d, e) in zip(loop, loop[1:] + loop[:1]):
        bm.faces.new((face[a][c], face[d][e], back[d][e], back[a][c]))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    return bm


def knot(pen, m, size, color=STRING):
    for a in (0, 60, 120):
        pen.add(vm.moved(vm.torus(.013 * size, .0085 * size, 12, 5), rot(y=a) @ rot(x=70)), color, m)


def head(s):
    pen = s.on("_dial")
    at = tr(0, .000, -.040)
    r, h = .168, .190
    pen.add(turned(can(r, h), 30), lambda co: sky.mix(TIN, TIN_LT, smoothstep(-.2, .2, co[1])) if co[0] ** 2 + co[2] ** 2 > .158 ** 2 else sig.rgb(TIN_DK), at)
    # The paper label, its ends pasted over each other at the back.
    pen.add(vm.lathe([(r + .001, -.120), (r + .006, -.120), (r + .006, .120), (r + .001, .120)], 34, False, False), CREAM, at)
    for y0, y1, c in ((-.120, -.072, ORANGE), (-.066, -.058, LEAF), (.092, .120, ORANGE)):
        pen.add(vm.lathe([(r + .004, y0), (r + .0085, y0), (r + .0085, y1), (r + .004, y1)], 34, False, False), c + "n", at)
    pen.add(k.block(.020, .238, .006, .002), "E3D2A8", at @ rot(y=164) @ tr(0, 0, r + .008), flat=True)
    # Team light under the rim, all the way round.
    pen.add(vm.lathe([(r + .001, .127), (r + .010, .129), (r + .010, .147), (r + .001, .149)], 30, False, False), "team", at)
    # The lid, bent open to the back, with a sawtooth edge and a pull ring.
    pts = []
    for i in range(44):
        g = 2 * math.pi * i / 44
        e = .160 - (.010 if i % 2 else 0)
        pts.append((math.sin(g) * e, math.cos(g) * e))
    lid = at @ tr(0, h, -.158) @ rot(x=-132) @ tr(0, .160, 0)
    pen.add(vm.slab(pts[::-1], .008, 0), TIN_LT + "m", lid, flat=True)
    for q in (.060, .105):
        for z in (-.005, .005):
            pen.add(vm.moved(vm.torus(q, .0045, 26, 4), tr(0, 0, z) @ rot(x=90)), TIN + "mn", lid)
    # The button, and the eye in the middle of its ring of light.
    z = r - .040
    pen.add(disc(.098, z, z + .014, 28), CARD_DK, tr(0, .010, 0))
    pen.add(ringed(.092, z + .015, .0065, 30, 5), LENS, tr(0, .010, 0))
    pen.add(vm.moved(vm.ellipsoid(.020, .012, .020, 14, 7), tr(0, .010, z + .036) @ rot(x=90)), LENS)
    b = s.on("_reel")
    b.place = tr(0, .010, 0)
    b.add(vm.moved(turned([(0, .008), (.062, .008), (.066, .020), (.078, .020), (.080, .012), (.076, .002), (0, .002)][::-1], 26), tr(0, 0, z + .012) @ rot(x=90)), ORANGE)
    for i in range(4):
        a = rot(z=90 * i + 45)
        b.add(disc(.0125, 0, .003, 12), "5A2E12n", a @ tr(0, .038, z + .020))
        b.add(vm.tube([Vector((0, .038, z + .022)), Vector((.014, .024, z + .030)), Vector((.027, .000, z + .022)) + Vector((.011, 0, 0))], .006, 5), STRING + "n", a)
    # A knot of string on its left side; the string sags to the spool behind.
    side = tr(r + .012, -.010, -.040)
    knot(pen, side, 1.5)
    for e in ((.040, -.070, .030), (.052, -.055, .000)):
        pen.add(vm.tube([Vector((.004, 0, 0)), Vector((.030, -.016, .012)), Vector(e)], .0062, 5, [.007, .0065, .008]), STRING, side)
    hd, torso = s.b.bone("head"), s.b.bone("torso")
    line = sea.smooth([Vector(p) for p in ((.180, 1.02 - .02, .000), (.262, .93, -.080), (.250, .74, -.190), (.160, .52, -.262), (.060, .44, -.262))], 5)
    pen = s.on("torso", lambda co: {hd: smoothstep(.70, .98, co[1]), torso: 1 - smoothstep(.70, .98, co[1])})
    pen.add(vm.tube(line, .009, 5, [.0095 if i % 2 else .0078 for i in range(len(line))]), STRING)


def box(s):
    pen = s.on("torso")
    pen.add(BOX.mesh(32, cap0=0, cap1=0), card)
    # Tape: down the front and back seams, and once round the waist.
    for deg in (0, 180):
        pts = [BOX.around(deg, y, .004)[0] for y in (.635, .50, .36, .22, .115)]
        pen.add(vm.ribbon(pts, [BOX.around(deg, .3)[1]] * 5, .056, .006), TAPE)
    ring = [BOX.around(360 * i / 40, .168, .005) for i in range(41)]
    pen.add(vm.ribbon([p for p, _ in ring], [n for _, n in ring], .046, .006), TAPE)
    ring = [BOX.around(360 * i / 40, .168, .009) for i in range(41)]
    pen.add(vm.ribbon([p for p, _ in ring], [n for _, n in ring], .015, .006), "team", ao=False)
    # Lapels, a pocket and buttons drawn on with a crayon.
    def draw(pts, c=ORANGE, r=.0052, back=False):
        pen.add(vm.tube([BOX.on(x, y, .006, back)[0] for x, y in pts], r, 4), c + "n")
    for q in (-1, 1):
        draw([(.030 * q, .30), (.092 * q, .44), (.148 * q, .515), (.112 * q, .545), (.120 * q, .580), (.062 * q, .632)])
    draw([(.075, .275), (.155, .272), (.152, .212), (.080, .215), (.075, .275)])
    for y in (.345, .270):
        p, n = BOX.on(-.066, y, .007)
        pen.add(ringed(.016, 0, .0052, 12, 4), ORANGE + "n", k.place(p, n))
    # A flower out of the drawn pocket.
    draw([(.118, .275), (.112, .330)], LEAF)
    for i in range(5):
        g = 2 * math.pi * i / 5
        p, n = BOX.on(.112 + .017 * math.sin(g), .352 + .017 * math.cos(g), .008)
        pen.add(vm.ellipsoid(.0115, .0115, .005, 8, 4), "FFC24Dn", k.place(p, n))
    p, n = BOX.on(.112, .352, .011)
    pen.add(vm.ellipsoid(.009, .009, .006, 8, 4), ORANGE + "n", k.place(p, n))
    # The top flaps stand open round the neck like a collar.
    for m, wide in ((tr(.150, .652, 0) @ rot(z=-52) @ rot(y=90), .22), (tr(-.150, .652, 0) @ rot(z=52) @ rot(y=-90), .22), (tr(0, .650, -.112) @ rot(x=-22), .30)):
        pen.add(k.plate([(-wide / 2, 0), (wide / 2, 0), (wide / 2 - .012, .120), (-wide / 2 + .012, .120)], .014, .003), CARD_LT, m, flat=True)
        pen.add(k.bar(wide - .040, .022, .017), CARD_DK + "n", m @ tr(0, .121, 0))
    # Low flaps hang from the hips: two in front, one on each side, one behind.
    thighs = (s.b.bone("leg_l", "thigh"), s.b.bone("leg_r", "thigh"))
    skirt = s.on("hips", w.coat_rule(s.b, thighs))
    x, z = .208, .158
    for a, e, ln, out in (((.012, z), (x, z), .30, (0, 1)), ((-x, z), (-.012, z), .30, (0, 1)), ((x + .004, z), (x + .004, -z), .36, (1, 0)),
                          ((-x - .004, -z), (-x - .004, z), .36, (-1, 0)), ((x, -z - .004), (-x, -z - .004), .44, (0, -1))):
        def at(u, t, lift=0.0, a=a, e=e, ln=ln, out=out):
            far = .010 + .26 * ln * t ** 1.15 + lift
            c = 1 + .10 * t
            return Vector((lerp(a[0], e[0], u) * (c if out[0] == 0 else 1) + out[0] * far, .100 - ln * t, lerp(a[1], e[1], u) * (c if out[1] == 0 else 1) + out[1] * far))
        flip = Vector((out[0], 0, out[1]))
        skirt.add(panel(at, 6, 5, .013), card)
        skirt.add(vm.tube([at(i / 6, 1) for i in range(7)], .0095, 5), CARD_LT)
        nrm = [(flip + Vector((0, .25, 0))).normalized()] * 7
        skirt.add(vm.ribbon([at(i / 6, .80, .006) for i in range(7)], nrm, .030, .006), "team" if out[1] <= 0 else TAPE, ao=False)
        skirt.add(vm.ribbon([at(.5, t, .005) for t in (.0, .2, .36)], [flip] * 3, .046, .006), TAPE)


def kite(s):
    back = rot(y=180)
    b = s.on("_spool")
    for z in (.004, .074):
        b.add(disc(.196, z - .008, z + .008, 30), WOOD, back, ao=False)
    b.add(vm.moved(vm.lathe([(.128, -.062 + .0078 * i) if i % 2 else (.136, -.062 + .0078 * i) for i in range(8)], 26, False, False), tr(0, 0, -.004) @ rot(x=90)), STRING)
    for i in range(4):
        b.add(w.sector(.066, .176, 90 * i, 42, 42, .080, .086), ORANGE, back, flat=True, ao=False)
    b.add(vm.moved(turned([(0, 0), (.044, 0), (.044, .022), (.030, .034), (0, .036)], 16), back @ tr(0, 0, .080) @ rot(x=90)), CREAM)
    b.add(ringed(.187, .084, .0062, 30, 4), "team", back)
    # A small kite on a cane.
    a = s.on("_aerial")
    a.add(vm.tube([Vector((0, -.05, 0)), Vector((-.06, .20, -.02)), Vector((-.135, .47, -.05))], .0095, 6), WOOD)
    m = tr(-.150, .450, -.070) @ rot(z=16) @ rot(x=-8)
    tips = [(0, .175), (-.125, .030), (0, -.200), (.125, .030)]
    for i in range(4):
        p, q = tips[i], tips[(i + 1) % 4]
        a.add(vm.slab([(0, .030), p, q], .008, 0), ORANGE if i % 2 else CREAM, m, flat=True, ao=False)
    a.add(k.bar(.010, .375, .016), CARD_DK + "n", m @ tr(0, -.012, 0))
    a.add(k.bar(.250, .010, .016), CARD_DK + "n", m @ tr(0, .030, 0))
    # String tails with paper bows.
    bows = (ORANGE, CREAM, LEAF)
    for i, (x, ln) in enumerate(((-.05, .62), (.07, .52))):
        u, e = s.b.bone(f"_tails[{i}]"), s.b.bone(f"_tips[{i}]")
        pen = s.on(f"_tails[{i}]", lambda co, u=u, e=e: {u: 1 - smoothstep(-.22, -.42, co[1]), e: smoothstep(-.22, -.42, co[1])})
        line = sea.smooth([Vector(p) for p in ((0, .06, .02), (x * .3, -.12, -.06), (x, -.30, -.12), (x * .7, -ln, -.22))], 6)
        pen.add(vm.tube(line, .0075, 5), STRING)
        for j, n in enumerate((6, 10, 14, len(line) - 1)):
            t = tr(*line[n]) @ rot(z=16 * (-1) ** j)
            for q in (-1, 1):
                pen.add(vm.slab([(0, .006), (0, -.006), (.050 * q, -.026), (.050 * q, .026)][::q], .008, 0), bows[(i + j) % 3], t, flat=True)
            pen.add(vm.ellipsoid(.010, .012, .010, 8, 5), CREAM + "n", t)


def hand_can(s):
    """The second tin can: its mouth points along +Z and the lid is in halves."""
    c = s.on("_clamp")
    m = tr(0, 0, .030) @ rot(x=90)
    r, h = .058, .092
    pts = [(0, -h), (r - .004, -h), (r + .004, -h + .003), (r + .004, -h + .010), (r, -h + .013), (r, h - .013), (r + .004, h - .010), (r + .004, h), (r - .005, h), (r - .008, h - .07), (0, h - .07)]
    c.add(turned(pts, 22), lambda co: sig.rgb(TIN_LT if co[0] ** 2 + co[2] ** 2 > .053 ** 2 else TIN_DK), m)
    c.add(vm.lathe([(r + .001, -.062), (r + .004, -.062), (r + .004, .062), (r + .001, .062)], 24, False, False), CREAM, m)
    c.add(vm.lathe([(r + .003, -.026), (r + .006, -.026), (r + .006, .026), (r + .003, .026)], 24, False, False), ORANGE + "n", m)
    c.add(ringed(.044, .100, .0055, 18, 4), LENS)
    knot(c, tr(0, 0, -.076), 1.2)
    c.add(vm.tube([Vector((0, 0, -.070)), Vector((.006, -.012, -.110)), Vector((-.010, -.050, -.128))], .007, 5), STRING)
    for q, n in ((1, "_jaw_l"), (-1, "_jaw_r")):
        half = [(-.012 * q, -.060)] + [(-.012 * q + .060 * math.sin(math.pi * i / 10) * q, -.060 * math.cos(math.pi * i / 10)) for i in range(1, 10)] + [(-.012 * q, .060)]
        s.on(n).add(vm.slab(half[::q], .006, 0), TIN_LT + "m", tr(.002 * q, 0, .010), flat=True)
        s.on(n).add(k.bar(.026, .014, .009), ORANGE + "n", tr(.018 * q, 0, .012))


def build(b):
    s = Skin(b, __file__)
    s.body(drop=["skirt", "coat", "collar"] + list(range(90, 130)) + list(range(136, 164)) + list(range(192, 206)))
    head(s)
    box(s)
    kite(s)
    hand_can(s)
    sig.trim(b)
