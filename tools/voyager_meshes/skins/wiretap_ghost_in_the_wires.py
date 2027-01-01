"""Ghost In The Wires (Flagship): Wiretap, who was on the line all along.

Telegraph: a pole of weathered wood with glass insulators for shoulders, a
clock-faced sounder for a head and paper tape round the neck. Switchboard: a
dark cabinet full of lit jacks and cloth cords, a rotary dial that turns under
its own handset, three amber screens on the back. No Body At All: a coat drawn
in lines of light, held by a few last cables, a ring of signal bars for a head
and three telephones that circle it.
"""

import math
import random

import vm
from skinkit import Skin, turned
from skins import _signals as sig, _sky as sky
from skins._wires import aim, cord, disc, handset, phone_lines, plug, ringed, tail_rule, tick
from vm import Vector, lerp, rot, smoothstep, tr
from voyagers import o6kit as k, wiretap as w

BRASS, GOLD, IRON = "D9A548m", "F4CE74m", "2E2C32m"
WOOD, WOOD_DK, PALE = "B4885C", "755234", "DDB98C"
PAPER, INK = "F6ECD2", "2A2026"
GLASS = "8FE0CC"
CASE, CASE_LT, BAKELITE = "6A3E2A", "8E5A3A", "1C1418"
CREAM, PLUM, AMBER_CLOTH = "F1E4C8", "8A55D0", "E0913A"
VIOLET, WHITE, AMBER = "B46CFFg", "F2E8FFg", "FFBE5Cg"
LENS, SCREEN = "var:_lens_mat", "var:_screen_mat"
DROP_HEAD = list(range(90, 130))
DROP_BACK = list(range(130, 164))
DROP_CLAMP = list(range(192, 206))
mix = sky.mix


def build(b, form=1):
    s = Skin(b, __file__, form)
    (telegraph, switchboard, no_body)[form - 1](s)
    sig.trim(b)


def grain(lo=WOOD_DK, hi=WOOD, pale=PALE):
    """Old wood split along its length (Y)."""
    def paint(co):
        a = math.atan2(co[0], co[2])
        t = .5 + .5 * math.sin(a * 13 + 1.7 * math.sin(co[1] * 9) + co[0] * 31)
        c = mix(lo, hi, .25 + .75 * t)
        return mix(c, pale, .45 * smoothstep(.35, 1, math.sin(a * 5 + co[1] * 3.1)))
    return paint


def beam(co):
    """The same for a beam along X."""
    t = .5 + .5 * math.sin(co[1] * 130 + co[2] * 90 + 1.3 * math.sin(co[0] * 11))
    return mix(WOOD_DK, PALE, .2 + .6 * t)


def tails(s, out, lining, edge, foot=(.318, .300), end=-.520, hem=.46, light=(.875, .910)):
    """The coat's two tails with the team's light over the hem."""
    ats = []
    for q in (1, -1):
        pen = s.on("hips", tail_rule(s.b, q))
        at = sky.hang(38 * q, 177 * q, .118, end, (.172, .138), foot, 4, .017, lambda u: hem * (1 - u) ** 1.6, 1.0)
        sky.cloth(pen, at, 20, 8, out, lining, edge, bead=.0075, sides=True)
        pen.add(sky.strip(at, .03, .97, light[0], light[1], 20, .006, .008), "team")
        ats.append((pen, at))
    return ats


def loose(s, i, r, color, ln=.66, sway=1, end=None):
    """One of the three cords on the back, bending at its second joint."""
    a, e = s.b.bone(f"_lines[{i}]"), s.b.bone(f"_line_ends[{i}]")
    pen = s.on(f"_lines[{i}]", lambda co: {a: 1 - smoothstep(-.24, -.42, co[1]), e: smoothstep(-.24, -.42, co[1])})
    x = (.06, -.06, .025)[i] * sway
    bm, line = cord([(0, .04, .05), (x * .4, -.10, -.02), (x, -.30, -.07), (x * 1.3, -ln * .75, -.10), (x * .9, -ln, -.13)], r)
    pen.add(bm, color)
    m = aim(line[-1], line[-2] - line[-1])
    if end is not None:
        end(pen, m)
    return pen, line


# ================================================================ 1, Telegraph

def insulator(pen, m, size=1.0, light=True):
    """A glass bell on an iron pin."""
    prof = [(.016, 0), (.040, .004), (.043, .020), (.034, .030), (.036, .036), (.039, .052), (.030, .062), (.022, .070), (.026, .080), (.022, .098), (0, .108)]
    pen.add(vm.lathe([(r * size, y * size) for r, y in prof], 12), lambda co: mix("3E9C8C", "C8FFF0", smoothstep(0, .10 * size, co[1])), m)
    if light:
        pen.add(vm.moved(vm.torus(.026 * size, .0085 * size, 14, 5), tr(0, .071 * size, 0)), "FFC46Ag", m)


def telegraph(s):
    s.body(drop=["skirt", "coat", "collar"] + list(range(0, 8)) + [10] + list(range(18, 26)) + [28] + DROP_HEAD + [130, 132, 134, 138, 139] + list(range(140, 164))
           + [164, 165, 166, 167, 178, 179, 180, 181] + DROP_CLAMP, change=gloves("B98A56"))
    t = s.on("torso")
    # The pole: split, tarred at the foot, iron bands round it.
    t.add(vm.loft([(-.075, .100, .098, 2), (-.02, .124, .120, 2), (.20, .128, .122, 2), (.45, .124, .118, 2), (.640, .116, .110, 2), (.672, .090, .086, 2)], 22, cap0=.1, cap1=.15), grain())
    for y in (.110, .330, .560):
        t.add(vm.band(y - .014, y + .014, .131, .126, 2, .012, 22), IRON)
        t.add(vm.moved(vm.cylinder(.012, .012, .030, 6), tr(0, y, .128) @ rot(x=90)), BRASS + "n")
    # A crack that lets the line's light out.
    crack = [w.Vector((x, y, .1265)) for x, y in ((.030, .500), (.018, .455), (.034, .420), (.014, .385), (.026, .352))]
    t.add(vm.tube(crack, .007, 4, [.002, .007, .009, .007, .002]), LENS)
    # Two cross arms, the insulators and the wires that sag between them.
    t.add(k.block(.600, .070, .072, .008), beam, tr(0, .622, -.050), flat=True)
    t.add(k.block(.430, .052, .056, .006), beam, tr(0, .455, -.142), flat=True)
    for q in (-1, 1):
        t.add(vm.tube([Vector((.205 * q, .600, -.090)), Vector((.05 * q, .440, -.126))], .011, 5), IRON)
        t.add(k.block(.082, .014, .082, .004), "team", tr(.255 * q, .664, -.050))
        t.add(k.block(.010, .076, .078, .003), "team", tr(.303 * q, .622, -.050))
        insulator(t, tr(.255 * q, .672, -.050), 1.22)
        insulator(t, tr(.160 * q, .656, -.050), .95)
        insulator(t, tr(.185 * q, .480, -.142), .72, False)
        t.add(vm.tube([Vector((.255 * q, .740, -.050)), Vector((.262 * q, .640, -.140)), Vector((.185 * q, .530, -.150))], .0055, 4), IRON + "n")
    # Climbing pegs up the back, the team's light on their ends.
    for i, y in enumerate((.300, .390, .520)):
        x = .030 * (-1) ** i
        t.add(vm.tube([Vector((x, y, -.10)), Vector((x * 3.2, y, -.185)), Vector((x * 3.2, y + .022, -.195))], .010, 6), IRON)
    # A paper reel at the back and the tape round its neck.
    tape(s)
    # The lineman's belt with its brass buckle.
    t.add(vm.band(.020, .078, .145, .140, 2.1, .022, 24), "6B4024")
    t.add(k.block(.080, .062, .012, .003), BRASS, tr(0, .049, .153), flat=True)
    t.add(k.bar(.046, .030, .008), INK, tr(0, .049, .158), flat=True)
    for pen, at in tails(s, sky.fade("54402F", "93755A", -.52, .02), "2A1D18", "C49A68"):
        pen.add(sky.strip(at, .06, .94, .60, .62, 16, .004, .005), "C49A68n")
    for q, n in ((1, "l"), (-1, "r")):
        limb(s, q, n)
    sounder(s)
    key(s)
    # Three bare wires, a small insulator still tied to each.
    for i in range(3):
        loose(s, i, .0075, IRON + "n", .60, end=lambda pen, m: insulator(pen, m @ tr(0, -.052, 0), .58))


def gloves(color):
    def change(p):
        if p["i"] in (177, 191):
            p["color"] = lambda co: sig.rgb(color)
    return change


def limb(s, q, n):
    """Arms and legs of the same wood, iron at the joints."""
    a = s.on("arm_" + n)
    a.add(vm.loft([(.050, .040, .040, 2), (.020, .062, .062, 2), (-.05, .060, .060, 2), (-.18, .052, .052, 2), (-.265, .056, .056, 2), (-.275, .040, .040, 2)], 14, cap0=.2, cap1=.2), grain())
    a.add(vm.ellipsoid(.046, .046, .046, 12, 7), IRON, tr(0, -.300, 0))
    f = s.on("_fore_" + n)
    f.add(vm.loft([(-.030, .040, .040, 2), (-.042, .054, .054, 2), (-.14, .056, .056, 2), (-.205, .062, .062, 2), (-.218, .050, .050, 2)], 14, cap0=.2, cap1=.2), grain())
    f.add(vm.band(-.092, -.066, .058, .058, 2, .010, 16), IRON)
    # Friction tape wound at the wrist.
    for y in (-.188, -.200, -.212):
        f.add(vm.moved(vm.torus(.0625, .0085, 16, 5), tr(0, y, 0) @ rot(z=5 * q)), BAKELITE + "n")
    g = s.on("leg_" + n)
    g.add(vm.loft([(.02, .050, .050, 2), (-.03, .074, .072, 2), (-.20, .068, .066, 2), (-.395, .060, .058, 2), (-.410, .044, .044, 2)], 14, cap0=.2, cap1=.2), grain())
    g.add(vm.loft([(-.490, .044, .044, 2), (-.502, .060, .058, 2), (-.66, .062, .060, 2), (-.815, .055, .055, 2), (-.830, .044, .044, 2)], 14, cap0=.2, cap1=.2), grain("33231C", "6E4A30", "8A6444"))
    # Climbing irons: a stirrup and a spike on the inner side.
    g.add(vm.band(-.610, -.580, .066, .064, 2, .012, 16), "6B4024")
    g.add(vm.tube([Vector((-.066 * q, -.590, 0)), Vector((-.074 * q, -.780, 0)), Vector((-.062 * q, -.880, .01))], .0095, 5), IRON)
    g.add(vm.tube([Vector((-.074 * q, -.800, 0)), Vector((-.098 * q, -.850, .004))], .010, 5, [.010, .001]), IRON)


def code(pts, nrm, seed, face=1):
    """Dots and dashes along a strip: small dark bars, one shape."""
    r, out, i = random.Random(seed), [], 1
    while i < len(pts) - 2:
        dash = r.random() < .5
        p, n = pts[i], Vector(nrm[i]).normalized()
        d = (pts[i + 1] - pts[i - 1]).normalized()
        x = d.cross(n).normalized()
        m = tr(*(p + n * (.0035 * face))) @ vm.Matrix(((d.x, x.x, n.x, 0), (d.y, x.y, n.y, 0), (d.z, x.z, n.z, 0), (0, 0, 0, 1)))
        out.append(vm.moved(k.bar(.030 if dash else .012, .013, .005), m))
        i += 2 if dash else 1
    return vm.merge(*out)


def tape(s):
    t = s.on("torso")
    for i, (y, r, tilt, z) in enumerate(((.700, .118, 10, 3), (.728, .134, -4, -8), (.752, .120, 7, 9))):
        pts, nrm = [], []
        for j in range(29):
            a = 2 * math.pi * j / 28
            d = Vector((math.sin(a), 0, math.cos(a)))
            pts.append(rot(x=tilt, z=z) @ (d * (r + .010 * math.sin(3 * a + i))) + Vector((0, y, -.010)))
            nrm.append(d)
        t.add(vm.ribbon(pts, nrm, .050, .007), PAPER, ao=False)
        t.add(code(pts, nrm, 3 + i), INK + "n")
    # Two ends blow behind.
    for i, (pts, tw) in enumerate((([(.10, .48, .22), (.06, .30, .06), (-.01, .12, -.04), (-.06, -.10, -.08), (-.02, -.32, -.10), (-.09, -.52, -.18)], 1.9), ([(-.10, .44, .18), (-.06, .24, .02), (.02, .06, -.05), (.08, -.14, -.10), (.05, -.34, -.12), (.12, -.48, -.22)], -2.2))):
        a, e = s.b.bone(f"_tails[{i}]"), s.b.bone(f"_tips[{i}]")
        s.on(f"_tails[{i}]", lambda co, a=a, e=e: {a: 1 - smoothstep(-.22, -.42, co[1]), e: smoothstep(-.22, -.42, co[1])}).add(w.strip(pts, .050, 22, tw, 0), PAPER, ao=False)


def sounder(s):
    d, r = s.on("_dial"), s.on("_reel")
    d.add(vm.moved(turned([(0, -.100), (.120, -.100), (.186, -.066), (.196, -.030), (.196, .012), (.208, .018), (.210, .030), (.200, .040), (.186, .038), (.180, .020), (0, .020)], 36), rot(x=90)), BRASS)
    d.add(ringed(.2015, -.028, .0105, 36, 5), "team")
    d.add(disc(.182, .018, .024, 36), lambda co: mix("FFF6DE", "E4CFA4", smoothstep(.09, .18, math.hypot(co[0], co[1]))), ao=False)
    for i in range(24):
        bm, m = tick(.156, 15 * i, .030 if i % 3 == 0 else .012, .009 if i % 3 == 0 else .006, .0255)
        d.add(bm, INK + "n", m)
    d.add(ringed(.128, .0255, .0025, 30, 3), "B9853A" + "n")
    # The needle turns; the eye behind its boss does not.
    needle = [(-.010, -.052), (.010, -.052), (.016, -.030), (.008, .0), (.013, .070), (.0, .142), (-.013, .070), (-.008, .0), (-.016, -.030)]
    r.add(vm.moved(k.plate(needle, .007, .002), tr(0, 0, .036)), INK, flat=True)
    d.add(vm.moved(vm.cylinder(.042, .038, .016, 20, .003), tr(0, 0, .046) @ rot(x=90)), BRASS)
    d.add(vm.moved(vm.cylinder(.028, .024, .010, 18, .002), tr(0, 0, .055) @ rot(x=90)), LENS)
    d.add(ringed(.062, .028, .005, 24, 5), LENS)
    # Its own little cross arm on top, like the poles down the road.
    d.add(vm.loft([(.180, .022, .022, 2), (.262, .018, .018, 2)], 10, cap0=0, cap1=.4), grain(), tr(0, 0, -.030))
    d.add(k.block(.300, .030, .034, .005), beam, tr(0, .222, -.030), flat=True)
    for q in (-1, 1):
        insulator(d, tr(.122 * q, .236, -.030), .62)
    # Behind: the resonator box and the two coils that click.
    d.add(k.block(.190, .150, .050, .008), "7E4E2C", tr(0, 0, -.118), flat=True)
    for q in (-1, 1):
        for i in range(4):
            d.add(vm.torus(.026, .0095, 12, 5), "C4713Am", tr(.040 * q, -.036 + .019 * i, -.158))
        d.add(vm.cylinder(.017, .017, .100, 8), IRON, tr(.040 * q, -.057, -.158))


def key(s):
    """A brass telegraph key, held by its own handle."""
    c = s.on("_clamp")
    c.add(vm.moved(vm.lathe([(0, -.096), (.022, -.096), (.029, -.086), (.025, 0), (.026, .066), (0, .070)], 14), rot(x=90)), "7E4E2C")
    c.add(k.block(.112, .020, .200, .006), "93643C", tr(0, .014, .165), flat=True)
    c.add(k.block(.080, .008, .160, .002), BRASS, tr(0, .001, .165), flat=True)
    c.add(vm.cylinder(.010, .010, .030, 8), IRON + "n", tr(0, -.0, .235))
    c.add(vm.ellipsoid(.013, .013, .013, 8, 6), LENS, tr(0, -.034, .235))
    for q in (-1, 1):
        c.add(k.block(.012, .052, .026, .003), BRASS, tr(.026 * q, -.026, .150), flat=True)
    # The lever, tipped by its knob: it swings with the jaw.
    j = s.on("_jaw_l")
    j.add(k.block(.022, .014, .185, .004), GOLD, tr(-.012, -.040, .040), flat=True)
    j.add(vm.moved(vm.lathe([(.008, .046), (.012, .062), (.030, .068), (.032, .078), (0, .086)], 14), rot(x=180)), BAKELITE, tr(-.012, -0, .115))


# ================================================================ 2, Switchboard

def switchboard(s):
    s.body(drop=["skirt", "coat", "collar"] + DROP_HEAD + DROP_BACK + DROP_CLAMP, change=gloves("241C30"))
    cabinet(s)
    rotary(s)
    screens(s)
    clothes = (PLUM, CREAM, AMBER_CLOTH)
    for i in range(3):
        loose(s, i, .0125, clothes[i], .68, end=lambda pen, m, i=i: plug(pen, m @ tr(0, -.030, 0), BAKELITE, GOLD, 1.35))
    for pen, at in tails(s, sky.fade("33182F", "74406E", -.52, .02), "D98A34", GOLD):
        pen.add(sky.strip(at, .03, .97, .785, .805, 20, .005, .006), GOLD + "n")
        # Spare plugs stand along the hem like buttons.
        for i in range(4):
            u = .30 + .19 * i
            plug(pen, sky.pin(at, u, .42 + .05 * (i % 2), .014), clothes[i % 3], GOLD, .95)
    # One big jack plug in the fist; its tip is split and opens.
    c = s.on("_clamp")
    c.add(vm.moved(vm.lathe([(0, -.104), (.020, -.104), (.028, -.094), (.026, -.02), (.028, .060), (.036, .066), (.036, .082), (.026, .090), (0, .090)], 16), rot(x=90)), AMBER_CLOTH)
    c.add(vm.moved(vm.lathe([(.026, .088), (.030, .094), (.030, .124), (.020, .130), (0, .130)], 16), rot(x=90)), GOLD)
    c.add(ringed(.031, .110, .0055, 16, 4), LENS)
    for q, n in ((1, "_jaw_l"), (-1, "_jaw_r")):
        half = vm.moved(vm.lathe([(.016, 0), (.017, .070), (.010, .078), (.010, .086), (.018, .096), (.015, .120), (0, .142)], 12), tr(-.012 * q, 0, 0) @ rot(x=90))
        for v in half.verts:
            x = v.co.x + .012 * q
            v.co.x = (max(x, .0015) if q > 0 else min(x, -.0015)) - .012 * q
        s.on(n).add(half, GOLD)


def cabinet(s):
    t = s.on("torso")
    t.add(k.block(.390, .500, .240, .012), lambda co: mix("40241A", CASE, smoothstep(-.25, .25, co[1])), tr(0, .395, -.004), flat=True)
    # Brass corners and edges.
    for x in (-1, 1):
        for z in (-1, 1):
            t.add(k.block(.022, .512, .022, .004), GOLD, tr(.190 * x, .395, -.004 + .114 * z), flat=True)
    for y in (.150, .642):
        t.add(k.block(.402, .020, .252, .005), GOLD, tr(0, y, -.004), flat=True)
    # The field of jacks: five rows, some lit, and cords from one to another.
    face = .119
    r = random.Random(7)
    lit, rims = {}, []
    for j in range(5):
        for i in range(7):
            x, y = -.138 + .046 * i, .325 + .056 * j
            rims.append(vm.moved(vm.lathe([(.0165, 0), (.0165, .007), (.0105, .009), (.0095, .002)], 8, False, False), tr(x, y, face) @ rot(x=90)))
            c = (AMBER, WHITE, VIOLET, AMBER, None, None)[r.randrange(6)]
            if c:
                lit.setdefault(c, []).append(vm.ellipsoid(.0105, .0105, .006, 8, 4))
                vm.moved(lit[c][-1], tr(x, y, face + .006))
            else:
                lit.setdefault("0C0912n", []).append(vm.moved(vm.cylinder(.0095, .0095, .003, 8), tr(x, y, face + .003) @ rot(x=90)))
    t.add(vm.merge(*rims), "C99A45mn")
    for c, parts in lit.items():
        t.add(vm.merge(*parts), c)
    at = lambda i, j: Vector((-.138 + .046 * i, .325 + .056 * j, face))
    for a, b_, c, drop in (((0, 4), (3, 1), PLUM, .10), ((6, 3), (2, 2), AMBER_CLOTH, .13), ((1, 1), (5, 0), CREAM, .07), ((5, 4), (4, 2), "3FA394", .06)):
        p, q = at(*a), at(*b_)
        out = Vector((0, -.012, .050))
        mid = (p + q) / 2 + Vector((0, -drop, .060))
        bm, _ = cord([p + Vector((0, 0, .012)), p + out, mid, q + out, q + Vector((0, 0, .012))], .0098)
        t.add(bm, c)
        for e in (p, q):
            t.add(vm.moved(vm.lathe([(.0145, .004), (.0145, .026), (.0105, .034), (0, .034)], 8), rot(x=90)), BAKELITE + "n", tr(*e))
    # The operator's shelf: a slope of keys, its front edge in team light.
    m = tr(0, .235, .165) @ rot(x=24)
    t.add(k.block(.400, .026, .130, .006), CASE_LT, m, flat=True)
    t.add(k.block(.330, .016, .012, .003), "team", m @ tr(0, .0, .066))
    for i in range(7):
        t.add(k.block(.026, .018, .046, .004), CREAM if i % 3 else AMBER_CLOTH, m @ tr(-.138 + .046 * i, .018, .010) @ rot(x=8 if i % 2 else -6), flat=True)
    for q in (-1, 1):
        t.add(k.plate([(0, 0), (.110, 0), (.0, -.110)], .016, .003), GOLD, tr(.165 * q, .218, .116) @ rot(y=-90), flat=True)
        # Louvers and a strip of the team's light down each side.
        t.add(vm.merge(*[vm.moved(k.block(.008, .012, .130, .002), tr(.197 * q, .26 + .034 * i, -.004) @ rot(z=20 * q)) for i in range(5)]), CASE_LT + "n", flat=True)
        t.add(k.block(.012, .022, .150, .003), "team", tr(.197 * q, .470, -.004))
        # Shoulder caps: brass bells off an old telephone.
        a = s.on("arm_" + ("l" if q > 0 else "r"))
        a.add(turned([(.030, .012), (.082, -.014), (.090, -.010), (.084, .020), (.060, .054), (.026, .074), (0, .080)], 20), GOLD, tr(.010 * q, .010, 0) @ rot(z=-22 * q))
        a.add(vm.ellipsoid(.015, .013, .015, 10, 6), BAKELITE, tr(.010 * q, .010, 0) @ rot(z=-22 * q) @ tr(0, .084, 0))
    # The cabinet narrows to a skirting board on the hips.
    t.add(vm.loft([(.020, .150, .122, 3), (.070, .160, .128, 3), (.140, .184, .122, 4)], 24, cap0=0, cap1=0), CASE)
    t.add(vm.band(.028, .058, .158, .130, 3, .014, 26), GOLD)


def rotary(s):
    d, r = s.on("_dial"), s.on("_reel")
    d.add(vm.moved(turned([(0, -.110), (.130, -.110), (.196, -.080), (.212, -.040), (.212, -.008), (.200, .004), (0, .004)], 36), rot(x=90)), BAKELITE)
    d.add(ringed(.2125, -.026, .0105, 36, 5), "team")
    d.add(disc(.196, .002, .010, 36), CREAM, ao=False)
    # Under every finger hole a lamp; the wheel turns over them.
    hole = lambda i: math.radians(32 + 30 * i)
    for i in range(10):
        a = hole(i)
        d.add(vm.moved(vm.cylinder(.0165, .0165, .003, 12), tr(math.sin(a) * .142, math.cos(a) * .142, .0105) @ rot(x=90)), LENS)
    ann = lambda r0, r1, z0, z1, n: vm.moved(vm.lathe([(r0, z0), (r1, z0), (r1, z1), (r0, z1), (r0, z0)], n, cap0=False, cap1=False), rot(x=90))
    r.add(ann(.170, .200, .018, .030, 40), "3C2630", flat=True)
    r.add(ann(.060, .114, .018, .030, 30), "3C2630", flat=True)
    for i in range(10):
        a = math.degrees(hole(i)) + 15
        if i < 9:
            r.add(w.sector(.108, .174, a, 16, 11, .018, .030), "3C2630", flat=True)
        g = hole(i)
        r.add(vm.moved(vm.torus(.0285, .0058, 14, 4), tr(math.sin(g) * .142, math.cos(g) * .142, .029) @ rot(x=90)), GOLD + "n")
    r.add(w.sector(.108, .174, 347, 34, 38, .018, .030), "3C2630", flat=True)
    r.add(ringed(.199, .026, .005, 40, 4), GOLD + "n")
    d.add(vm.moved(turned([(.062, .010), (.066, .038), (.058, .046), (0, .046)], 26), rot(x=90)), CREAM)
    d.add(vm.moved(vm.cylinder(.036, .030, .012, 20, .002), tr(0, 0, .050) @ rot(x=90)), LENS)
    d.add(ringed(.052, .046, .005, 24, 5), GOLD + "n")
    # The finger stop.
    d.add(vm.tube([Vector((.180, -.080, .010)), Vector((.176, -.078, .040)), Vector((.130, -.066, .040)), Vector((.110, -.060, .034))], .008, 6), GOLD)
    # Its handset lies on a brass fork, on top.
    for q in (-1, 1):
        d.add(vm.tube([Vector((.050 * q, .196, -.050)), Vector((.066 * q, .222, -.046)), Vector((.074 * q, .250, -.046))], .011, 6), GOLD)
    handset(d, tr(0, .232, -.046), "2E1C24", GOLD, 1.12)
    # The cord from the handset to the cabinet.
    a, e = s.b.bone("_dial"), s.b.bone("torso")
    pts = [Vector(p) for p in ((-.205, .190, -.060), (-.265, .080, -.110), (-.250, -.120, -.140), (-.160, -.280, -.170))]
    d2 = s.on("_dial", lambda co: {a: smoothstep(-.24, .10, co[1]), e: 1 - smoothstep(-.24, .10, co[1])})
    d2.add(cord(pts, .0105)[0], PLUM)


def screens(s):
    """Three amber screens stacked on the back, none quite straight."""
    for i, (wd, h, turn, tilt) in enumerate(((.235, .165, 5, -3), (.200, .140, -7, 2), (.165, .120, 9, -4))):
        p = s.on(f"_screens[{i}]")
        m = rot(y=turn, z=tilt) @ rot(y=180)
        p.add(k.block(wd, h, .100, .012, (.94, .90)), (CASE, CASE_LT, "2E1C24")[i], m, flat=True)
        p.add(k.block(wd * .80, h * .72, .012, .004), "2A1808", m @ tr(0, .004, .050), flat=True)
        p.add(k.block(wd * .74, h * .64, .008, .003), SCREEN, m @ tr(0, .004, .054), flat=True)
        # What is on the line right now, as dark waves on the amber.
        pts = [Vector((lerp(-.33, .33, j / 12) * wd, .004 + h * .20 * math.sin(j * (1.1 + .5 * i)) * math.sin(math.pi * j / 12), .060)) for j in range(13)]
        p.add(vm.tube(pts, .0048, 3), "3A2008n", m)
        p.add(k.bar(wd * .60, .010, .006), "team", m @ tr(0, -h * .43, .052))
        for q in (-1, 1):
            p.add(vm.moved(vm.cylinder(.008, .008, .010, 8), rot(x=90)), GOLD + "n", m @ tr(wd * .42 * q, -h * .20, .054))
        for q in (-1, 1):
            p.add(k.bar(.020, .030, .050), GOLD + "n", tr(wd * .30 * q, -h * .55, .020))


# ================================================================ 3, No Body At All

def no_body(s):
    veil = {56: "9A48CEa", 79: "9A48CEa", 164: "9A48CEa", 178: "9A48CEa"}

    def change(p):
        i = p["i"]
        if i in veil:
            p["role"], p["color"] = "ghost:" + veil[i][:6], None
            p["ao"] = False
        elif i in (3, 21):
            p["role"], p["color"] = "glow:" + VIOLET[:6], None
        elif i in (6, 24):
            p["role"], p["color"] = "glow:" + WHITE[:6], None
        elif i == 227:
            p["role"], p["color"] = "glow:" + AMBER[:6], None
        elif i in (177, 191):
            p["color"] = lambda co: sig.rgb("B79AF0")
    s.body(drop=["skirt", 0, 2, 4, 7, 18, 20, 22, 25] + list(range(8, 18)) + list(range(26, 36)) + list(range(57, 67)) + [68, 69, 70, 71] + list(range(73, 79)) + [80, 81, 84, 87]
           + DROP_HEAD + DROP_BACK + [165, 166, 167, 169, 170, 173, 179, 180, 181, 183, 184, 187] + DROP_CLAMP + [206] + list(range(208, 215)) + list(range(216, 227)), change=change)
    drawn_coat(s)
    bars(s)
    circling(s)
    # The last cables: from the neck down through where a chest would be.
    t = s.on("torso", vm.split(s.b.bone("torso"), s.b.bone("hips"), .04, .10))
    for i, (x, z, c) in enumerate(((.030, .020, "1B1626"), (-.034, -.010, "1B1626"), (.004, -.040, "C4713A"))):
        t.add(cord([(x * .8, .680, z - .01), (x * 2.6, .520, z * 1.6), (-x * 1.6, .330, z), (x * 2.2, .150, -z), (.095 if i == 0 else (-.095 if i == 1 else .02), -.030, 0)], .0155)[0], c)
    t.add(vm.ellipsoid(.040, .055, .040, 14, 9), LENS, tr(0, .425, .010))
    # It stands on two plugs.
    for n in "lr":
        g = s.on("leg_" + n)
        plug(g, tr(0, -.770, .004), BAKELITE, GOLD, 1.70)
        g.add(vm.torus(.040, .006, 18, 4), AMBER, tr(0, -.690, .004))
        for i, (y, r) in enumerate(((-.10, .078), (-.24, .072), (-.38, .066), (-.52, .062), (-.64, .056))):
            g.add(vm.torus(r, .0042, 18, 3), (VIOLET, WHITE, VIOLET, AMBER, VIOLET)[i], tr(0, y, 0))
    # The recorder is only its outline and what is on its screen.
    m = tr(.052, -.080, .055) @ rot(y=44)
    q = s.on("_recorder")
    for z in (-.046, .046):
        c = [Vector((x * .125, y * .095, z)) for x, y in ((-1, -1), (1, -1), (1, 1), (-1, 1), (-1, -1))]
        q.add(vm.tube(c, .0060, 4), AMBER, m)
    for x, y in ((-1, -1), (1, -1), (1, 1), (-1, 1)):
        q.add(vm.tube([Vector((x * .125, y * .095, -.046)), Vector((x * .125, y * .095, .046))], .0060, 4), AMBER, m)
    q.add(k.block(.244, .184, .086, .004), "2A1A5Aa", m, flat=True)
    # What it holds is one bright end of a line.
    c = s.on("_clamp")
    c.add(vm.moved(vm.lathe([(0, -.100), (.018, -.100), (.026, -.088), (.024, .060), (.030, .070), (.022, .084), (0, .084)], 14), rot(x=90)), BAKELITE)
    c.add(ringed(.031, .074, .006, 16, 4), GOLD)
    for d, n in ((1, "_jaw_l"), (-1, "_jaw_r")):
        s.on(n).add(vm.tube([Vector((-.012 * d + x * d, 0, z)) for x, z in ((.012, -.030), (.046, .035), (.050, .100), (.018, .165))], .008, 6, [.010, .0085, .007, .002]), AMBER)
        s.on(n).add(vm.tube([Vector((-.012 * d + x * d, 0, z)) for x, z in ((.012, -.030), (.026, .040), (.026, .095), (.008, .130))], .005, 5, [.006, .005, .004, .001]), WHITE)
    clothes = (VIOLET, WHITE, AMBER)
    for i in range(3):
        loose(s, i, .0085, clothes[i], .72, 1.5, end=lambda pen, m: plug(pen, m @ tr(0, -.030, 0), BAKELITE, GOLD, 1.2))
    # The screens are panes of light now.
    for i, (wd, h, turn) in enumerate(((.220, .150, 5), (.185, .128, -9), (.150, .108, 12))):
        p = s.on(f"_screens[{i}]")
        m = rot(y=turn) @ rot(y=180)
        p.add(k.block(wd, h, .006, .002), "FFB04Aa", m, flat=True)
        c = [Vector((x * wd / 2, y * h / 2, 0)) for x, y in ((-1, -1), (1, -1), (1, 1), (-1, 1), (-1, -1))]
        p.add(vm.tube(c, .0048, 4), AMBER, m)
        pts = [Vector((lerp(-.42, .42, j / 14) * wd, h * .28 * math.sin(j * (1.2 + .4 * i)) * math.sin(math.pi * j / 14), .008)) for j in range(15)]
        p.add(vm.tube(pts, .0046, 4), WHITE, m)
        p.add(k.bar(wd * .7, .010, .008), "team", m @ tr(0, -h * .56, 0))


def drawn_coat(s):
    """The coat's shape as lines: hoops across it, threads down it."""
    waist = vm.split(s.b.bone("torso"), s.b.bone("hips"), .10, .12)
    t = s.on("torso", waist)
    colors = (VIOLET, WHITE, VIOLET, AMBER)
    for j in range(9):
        y = .120 + .062 * j
        pts = [w.BODY.around(360 * i / 30, y + .010 * math.sin(3 * 2 * math.pi * i / 30 + j), .010)[0] for i in range(31)]
        t.add(vm.tube(pts, .0044, 3), colors[j % 4])
    for i in range(12):
        d = 15 + 30 * i
        t.add(vm.tube([w.BODY.around(d + 7 * math.sin(m * .9 + i), lerp(.10, .640, m / 8), .012)[0] for m in range(9)], .0040, 3), (WHITE, VIOLET, VIOLET)[i % 3])
    # Lapels and belt, the last solid light on it.
    for q in (-1, 1):
        for a, c in ((0, AMBER), (.022, WHITE)):
            pts = [w.BODY.on(q * (x + a), y, .020)[0] for x, y in ((.010, .330), (.050, .440), (.118, .530), (.088, .580), (.070, .650))]
            t.add(vm.tube(pts, .0062, 4), c)
    t.add(vm.band(.086, .112, .180, .142, 2.35, .010, 28), "team")
    for (pen, at), q in zip(tails(s, "9A48CEa", "9A48CEa", VIOLET, light=(.90, .935)), (1, -1)):
        for i in range(8):
            u = (i + .5) / 8
            pen.add(vm.tube([at(u + .012 * math.sin(j * 1.4 + i), j / 9, .008) for j in range(10)], .0044, 3), (VIOLET, WHITE, VIOLET, AMBER)[i % 4])
        for j, v in enumerate((.16, .34, .52, .70)):
            pen.add(vm.tube([at(i / 16, v + .018 * math.sin(i * .9 + j), .008) for i in range(17)], .0044, 3), (WHITE, VIOLET, AMBER, VIOLET)[j])
    for q, n in ((1, "l"), (-1, "r")):
        up, fore = s.on("arm_" + n), s.on("_fore_" + n)
        for i, y in enumerate((.030, -.045, -.120, -.195)):
            up.add(vm.moved(vm.torus(.076 - .004 * i, .0043, 18, 3), tr(0, y, 0)), colors[i])
        for i, y in enumerate((-.045, -.110, -.205)):
            fore.add(vm.moved(vm.torus(.072 + .004 * i, .0043, 18, 3), tr(0, y, 0)), colors[(i + 1) % 4])
        for i in range(6):
            a = math.radians(60 * i + 20)
            up.add(vm.tube([Vector((math.sin(a + .2 * m) * .073, .050 - .066 * m, math.cos(a + .2 * m) * .076)) for m in range(5)], .0040, 3), (VIOLET, WHITE)[i % 2])
            fore.add(vm.tube([Vector((math.sin(a + .2 * m) * .071, -.020 - .052 * m, math.cos(a + .2 * m) * .073)) for m in range(5)], .0040, 3), (VIOLET, WHITE)[i % 2])
    # The collar keeps its edge.
    pts = []
    for i in range(27):
        a = math.radians(lerp(38, 322, i / 26))
        c = math.cos(a)
        pts.append(Vector((math.sin(a) * .162, .628 + .175 * (.66 - .34 * c), c * .154 - .012)))
    s.on("torso").add(vm.tube(pts, .0062, 5), WHITE)


def bars(s):
    """A ring of signal bars where a head was."""
    r, h, d = s.on("_reel"), s.on("_halo"), s.on("_dial")
    n = 32
    for i in range(n):
        a = 2 * math.pi * i / n
        up = .5 + .28 * math.sin(3 * a + .6) + .22 * math.sin(7 * a + 2)
        ln = lerp(.030, .100, max(0, min(up, 1)))
        c = AMBER if up > .72 else (WHITE if up > .42 else VIOLET)
        r.add(k.bar(.015, ln, .014), c, rot(z=-math.degrees(a)) @ tr(0, .152 + ln / 2, 0), flat=True)
    # The inner ring turns the other way: dots and dashes.
    a = 0
    for ch in "-.-. .- .-.. .-.. .. -. --. ":
        wd = {"-": 13, ".": 5, " ": 4}[ch]
        if ch != " " and a + wd < 356:
            h.add(sig.hoop(.130, .010, .012, 3 if ch == "-" else 2, a, a + wd - 3), AMBER)
        a += wd + 3
    d.add(ringed(.262, -.022, .0075, 44, 5), "team")
    d.add(ringed(.141, -.006, .0050, 36, 4), WHITE)
    d.add(disc(.122, -.020, -.012, 30), lambda co: mix("2A1A4E", "0E0918", smoothstep(.02, .12, math.hypot(co[0], co[1]))))
    # The eye.
    d.add(vm.moved(vm.ellipsoid(.036, .016, .036, 18, 8), tr(0, 0, .010) @ rot(x=90)), LENS)
    d.add(ringed(.064, .004, .0055, 26, 5), LENS)
    # A thin veil from the ring into the collar.
    d.add(vm.moved(turned([(.085, -.05), (.072, -.12), (.060, -.20)], 18), tr(0, -.09, -.035)), "9A48CEa")


def circling(s):
    """Three old telephones, faint, on their way round it."""
    for i in range(3):
        phone_lines(s.on(f"_phones[{i}]"), rot(y=0), 1.2, ("E9DCFFa", "FFCF8Aa", "C9A6FFa")[i], .0072)


