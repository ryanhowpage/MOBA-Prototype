"""First Contact (Flagship): Ansible, who said hello until something answered.

Listening Dish: white enamel and orange, a great lattice dish on her back.
Second Voice: the answer has started to rewrite her; her right side has gone
dark, letters turn round her waist and a black lens floats at her shoulder
(_voice). One Signal: no dish, no pack. A night-dark robe (_robe_f, _robe_b)
and one ring of round letters behind her (_ring, _ring_in).
"""

import math

import vm
from skinkit import Skin, Swap
from skins import _signals as sig, _sky as sky
from vm import Vector, lerp, rot, smoothstep, tr
from voyagers import ansible as an, o6kit as k

# The default body's paints, form by form. Form 2 starts as form 1 and is
# repainted dark from her right side.
SWAP = {
    "9A62B8": ("F6F3EC", "F6F3EC", "2A1F56"), "4B2D5C": ("3E4860", "3E4860", "120C2C"), "EDE3CF": ("D3D9E4", "D3D9E4", "F1E6FF"),
    "2B2638": ("262C3A", "262C3A", "0E0A20"), "120E1C": ("10141E", "10141E", "07050F"), "6B6580": ("8A93A6", "8A93A6", "4A3C80"),
    "D9A041": ("F5822A", "F5822A", "3A2A72"), "B27C2C": ("CC6418", "CC6418", "2A1F56"), "6E4A22": ("8A3E10", "8A3E10", "120C2C"),
    "B48ACB": ("E4E8F0", "E4E8F0", "2A1F56"), "5B4326": ("3E4860", "3E4860", "120C2C"), "F2EBDD": ("F5822A", "F5822A", "F1E6FF"),
}
DARK, DEEP, PEARL = "2A1F56", "0C081C", "F1E6FF"
VOICE, GOLD = "FF4FCBg", "F2B85Cm"
ORANGE, WHITE, SLATE, STEEL = "F5822A", "F6F3EC", "3E4860", "B9C2D0m"


def build(b, form):
    s = Skin(b, __file__, form)
    s.swap = Swap(sig.swaps(SWAP, form - 1))
    if form == 1:
        s.body(drop=["dish"] + list(range(73, 91)))
        dish(s, 1.0)
        first(s)
    elif form == 2:
        s.body(drop=["dish", "handset"] + list(range(73, 91)) + list(range(225, 236)), change=lambda p: rewritten(p))
        dish(s, .74)
        second(s)
    else:
        s.body(drop=["pack", "dish", "handset"] + list(range(10, 47)) + list(range(142, 161)) + list(range(225, 236)) + list(range(298, 305)))
        third(s)
    sig.trim(b)


# ------------------------------------------------------------------ the dish

def dish(s, size):
    """A radio telescope's dish: a white bowl, panel seams, a lattice behind
    and an orange feed on four legs."""
    pen = s.on("_dish")
    pen.add(vm.tube([(0, -.02, 0), (0, .060, -.060), (0, .150, -.110)], .02, 8, [.030, .024, .026]), SLATE)
    pen.add(vm.cylinder(.030, .030, .11, 12, .004), ORANGE, tr(-.055, 0, 0) @ rot(z=-90))
    m = tr(0, .235, -.085) @ rot(z=5) @ rot(x=58) @ vm.scl(size, size, size)
    prof = [(.0, 0), (.06, .004), (.13, .016), (.20, .036), (.27, .064), (.335, .098)]
    bowl = vm.lathe(prof[1:], 28, True, False)
    if sum(f.normal.y for f in bowl.faces) < 0:
        vm.bmesh.ops.reverse_faces(bowl, faces=bowl.faces)
    pen.add(bowl, lambda co: sig.mix("C2CADA", "FFFFFF", smoothstep(.04, .30, math.hypot(co.x, co.z))) if int(math.degrees(math.atan2(co.x, co.z)) // 30) % 2 else sig.mix("B4BDD0", "F2F4F8", smoothstep(.04, .30, math.hypot(co.x, co.z))), m)
    pen.add(vm.lathe([(r + .003, y - .013) for r, y in prof[1:]], 28, True, False), WHITE, m)
    pen.add(vm.torus(.338, .013, 32, 5), "team", m @ tr(0, .098, 0))
    pen.add(vm.torus(.205, .005, 24, 4), ORANGE + "n", m @ tr(0, .040, 0))
    # The lattice behind it: ribs and two rings.
    for i in range(12):
        r = m @ rot(y=30 * i)
        pen.add(vm.tube([(0, -.070, .060), (0, -.045, .17), (0, .072, .330)], .0055, 4), STEEL + "n", r)
        pen.add(vm.tube([(0, -.050, .150), (0, .020, .205)], .0045, 3), STEEL + "n", r)
    pen.add(vm.torus(.165, .0065, 24, 4), STEEL, m @ tr(0, -.047, 0))
    pen.add(vm.lathe([(.070, -.095), (.078, -.070), (.060, -.020)], 14), SLATE, m)
    for i in range(4):
        a = math.radians(90 * i + 45)
        pen.add(vm.tube([(.225 * math.sin(a), .048, .225 * math.cos(a)), (.018 * math.sin(a), .225, .018 * math.cos(a))], .006, 4), SLATE + "n", m)
    pen.add(vm.lathe([(.030, .185), (.036, .200), (.034, .245), (.018, .258)], 12), ORANGE, m)
    pen.add(vm.ellipsoid(.024, .016, .024, 12, 5), "tint", m @ tr(0, .184, 0))


def number(pen, m, h, color):
    """A stenciled 09: nine years."""
    w = h * .55
    for x, bars in ((-w * .75, "abcdef"), (w * .75, "abcdfg")):
        for c in bars:
            px, py, up = {"a": (0, .5, 0), "g": (0, 0, 0), "d": (0, -.5, 0), "b": (.5, .25, 1), "c": (.5, -.25, 1), "e": (-.5, -.25, 1), "f": (-.5, .25, 1)}[c]
            pen.add(k.bar(h * .14, h * .46, .003) if up else k.bar(w * .80, h * .14, .003), color, m @ tr(x + px * w, py * h, 0), flat=True)


def first(s):
    """A reel of tape on the pack: every hello she sent."""
    pen = s.on("torso")
    for x, y in ((-.060, .475), (.060, .475)):
        m = tr(x, y, -.292)
        pen.add(vm.moved(vm.cylinder(.050, .050, .016, 18, .003), rot(x=90)), WHITE, m @ tr(0, 0, -.008))
        pen.add(vm.moved(vm.cylinder(.020, .020, .026, 10), rot(x=90)), ORANGE + "n", m @ tr(0, 0, -.014))
        for i in range(3):
            a = math.radians(120 * i + x * 300)
            pen.add(vm.moved(vm.cylinder(.010, .010, .020, 8), rot(x=90)), SLATE + "n", m @ tr(math.sin(a) * .033, math.cos(a) * .033, -.009))
    pen.add(vm.tube([(-.075, .525, -.300), (0, .538, -.300), (.075, .525, -.300)], .004, 4), "8A3E10n")
    p, n = an.CHEST.on(-.100, .480, .016)
    number(pen, k.place(p, n), .036, ORANGE + "n")
    # Orange shoulder flashes, read from above.
    for e, arm in ((1, "arm_l"), (-1, "arm_r")):
        a = s.on(arm)
        a.add(k.block(.070, .010, .070, .003), ORANGE, tr(.040 * e, .088, 0) @ rot(z=-18 * e), flat=True)


# ------------------------------------------------------------------ the answer

def claimed(at):
    """How far the second voice has rewritten her at a standing place, 0..1."""
    edge = .020 + .055 * math.sin(at.y * 9.0) + .030 * math.sin(at.y * 23.0 + at.z * 11)
    return smoothstep(edge + .012, edge - .012, at.x)


def rewritten(p):
    if p["color"] is None:
        if p["role"].startswith(("rgb:4B2D5C", "rgb:E39A5C")):
            x = sum((p["place"] @ v.co).x for v in p["bm"].verts) / max(len(p["bm"].verts), 1)
            if x < -.02 and "4B2D5C" in p["role"]:
                p["role"] = "120C2C+ink" and vm_white(p, "120C2C")
        return None
    was, place = p["color"], p["place"].copy()

    def paint(co):
        a = was(co)
        lum = .3 * a[0] + .59 * a[1] + .11 * a[2]
        return sig.mix(a, sig.mix(DEEP, "3A2C78", smoothstep(.1, .9, lum)), claimed(place @ Vector(co)))
    p["color"] = paint
    return None


def vm_white(p, h):
    p["color"] = lambda co: sig.rgb(h)
    return "rgb:FFFFFF+ink"


def vein(s, node, pts, r=.0048):
    s.on(node).add(vm.tube(pts, r, 4, [r * (.35 + 1.0 * math.sin(math.pi * (i + .4) / len(pts))) for i in range(len(pts))]), VOICE)


def second(s):
    # The seam where the two meet is lit.
    for skin, node, y0, y1, up in ((an.CHEST, "torso", .36, .69, .98), (an.PELVIS, "hips", -.08, .10, .98)):
        for back in (False, True):
            if back and node == "torso":
                continue
            pts = []
            for i in range(9):
                y = lerp(y0, y1, i / 8)
                x = .020 + .055 * math.sin((y + up) * 9.0) + .02 * math.sin((y + up) * 23.0)
                pts.append(skin.on(x, y, .034 if node == "torso" else .018, back)[0])
            vein(s, node, pts, .0062)
    pts = [an.HEAD.on(.020 + .055 * math.sin((y + 1.62) * 9), y, .016)[0] for y in (-.10, -.06, -.02, .02, .06, .10, .13)]
    vein(s, "head", pts, .0055)
    # Letters on her right arm and leg.
    for node, y, z, r, q in (("arm_r", -.16, .060, .034, 5), ("arm_r", -.46, .062, .036, 9), ("leg_r", -.23, .086, .042, 12), ("leg_r", -.70, .092, .034, 3)):
        s.on(node).add(sig.glyph(r * 1.2, q, .20, 14, 3), VOICE, tr(0, y, z))
    lens(s)
    letters(s, .350, 8, .060)
    # Her half of the pair is theirs now.
    pen = s.on("_orb_r")
    pen.add(sig.glyph(.125, 21, .10, 20, 4), VOICE)


def lens(s):
    """The second voice: a tall smooth shell, hollow on the side that faces out."""
    pen = s.on("_voice")
    h, w = .37, .185

    def shape(co):
        # Curved like a leaf seen edge on, flat in front.
        y = co.y / h
        return Vector((co.x, co.y, co.z * (1.0 if co.z < 0 else .35) - .05 * y * y))
    pen.add(vm.deform(vm.ellipsoid(w, h, .085, 24, 16), shape), lambda co: sig.mix("2B2056", "0A0718", smoothstep(-.02, .02, co.z) * .8 + .2 * smoothstep(.3, -.3, co.y)))
    rim = [Vector((math.sin(a) * w * 1.01, math.cos(a) * h * 1.01, -.05 * math.cos(a) ** 2)) for a in [2 * math.pi * i / 32 for i in range(32)]]
    pen.add(k.sweep(rim, (0, 0, 1), k.ring_pts(.0075, .0075, 5), close=True), GOLD)
    pen.add(vm.moved(vm.torus(.062, .007, 16, 4), tr(0, 0, -.092) @ rot(x=90)), "team")
    for y, r in ((.205, .030), (-.205, .030)):
        pen.add(sig.glyph(r, int(y * 100), .2, 12, 3), VOICE, tr(0, y, .012))
    s.on("_voice_ring").add(sig.glyph(.112, 4, .20, 22, 4), VOICE, tr(0, 0, -.006))


def letters(s, r, n, size):
    pen = s.on("_orbit")
    for i in range(n):
        pen.add(sig.glyph(size * (1.0 if i % 3 else 1.25), i + 30, .20, 14, 4), VOICE, rot(y=360 / n * i) @ tr(0, .012 * (-1) ** i, r))


# ------------------------------------------------------------------ one signal

def third(s):
    robe(s)
    ring(s)
    letters(s, .385, 8, .054)
    pen = s.on("torso")
    # A pearl breastplate with the letter they made together.
    out, edge = an.panel(an.CHEST, -58, 58, lambda u: .425 + .060 * u * u, lambda u: .680 - .060 * abs(u) ** 2, .013, .018, 13, 5)
    pen.add(out, lambda co: sig.mix("CDB7F0", "FBF4FF", smoothstep(.42, .62, co.y)))
    pen.add(vm.tube(edge + edge[:1], .0065, 5), GOLD)
    p, n = an.CHEST.around(0, .560, .020)
    pen.add(vm.moved(vm.cylinder(.066, .066, .010, 20), rot(x=90)), DEEP + "n", k.place(p, n) @ tr(0, 0, -.006))
    pen.add(sig.glyph(.050, 4, .22, 18, 4), VOICE, k.place(p, n) @ tr(0, 0, .010))
    # Her back: a dark plate, a pearl spine and the team's light.
    out, edge = an.panel(an.CHEST, 118, 242, lambda u: .430 + .05 * u * u, lambda u: .670 - .05 * u * u, .012, .016, 11, 4)
    pen.add(out, DARK)
    pen.add(vm.tube(edge + edge[:1], .006, 4), GOLD)
    s.light("torso", (0, .530, -.172), .20)
    # Swept pauldrons: two crescents over each shoulder.
    for e, arm in ((1, "arm_l"), (-1, "arm_r")):
        a = s.on(arm)
        for r, y, c in ((.135, .030, PEARL), (.110, .075, DARK)):
            a.add(sky.crescent(r, .070, .034, -118, 118, 18), c, tr(.022 * e, y - .02, 0) @ rot(y=90) @ rot(x=0, z=180) @ rot(y=0))
        a.add(sig.glyph(.030, 40 + e, .18, 12, 3), VOICE, tr(.082 * e, .010, 0) @ rot(y=90 * e))
    # The crest: a pearl blade sweeping back from the brow.
    h = s.on("head")
    for x, ln, up in ((0, .25, 56),):
        h.add(sky.leaf(ln, .048, .016, .05), PEARL if x == 0 else "BFA6EC", tr(x, .125, -.075) @ rot(z=-x * 200) @ rot(x=-up - 28), flat=True)
    h.add(sig.glyph(.030, 8, .20, 12, 3), VOICE, tr(0, .118, .148) @ rot(x=-32))


def robe(s):
    """Night cloth, letters along the hem, the gold line of a signal over them."""
    b = s.b
    for name, a0, a1 in (("_robe_f", -58, 58), ("_robe_b", 100, 260)):
        pen = s.on(name, sky.follow(b, name, "hips", -.75, -.10, .42), like="hips")
        wide = name == "_robe_b"
        at = sky.hang(a0, a1, .120, -.84, (.180, .148), (.340, .330) if wide else (.290, .270), 6 if wide else 4, .016, lambda u: .10 * (2 * u - 1) ** 2 if wide else .22 * abs(2 * u - 1) ** 1.4)
        nu = 24 if wide else 16
        sky.cloth(pen, at, nu, 8, sig.fade("5B3FA8", "17102F", -.80, -.15), "0A0718", GOLD, bead=.0075, sides=True)
        pen.add(sky.strip(at, .05, .95, .60, .635, nu), "team")
        for i in range(7 if wide else 4):
            u = (i + .5) / (7 if wide else 4)
            pen.add(sig.glyph(.046, 50 + i + 10 * wide, .20, 14, 3), VOICE, sky.pin(at, u, .80, .008))
        # Stars, few and small.
        for i in range(8 if wide else 4):
            u, t = (i * .618 + .13) % 1 * .86 + .07, .16 + (i * .377) % .40
            pen.add(sky.star(.013 + .006 * (i % 2), .3, 4, .004), "FFE9C0g", sky.pin(at, u, t, .008), flat=True)
    pen = s.on("hips")
    pen.add(vm.band(.092, .150, .200, .168, 2.3, .022, 28), PEARL)
    pen.add(vm.band(.110, .132, .206, .174, 2.3, .012, 28), GOLD)
    pen.add(vm.moved(vm.cylinder(.044, .044, .018, 18, .003), rot(x=90)), GOLD, tr(0, .120, .166))
    pen.add(vm.ellipsoid(.030, .030, .012, 14, 6), "team", tr(0, .120, .186))


def ring(s):
    """One turning ring: what she sent on the inside, what came back outside."""
    pen = s.on("_ring")
    pen.add(sig.hoop(.405, .020, .030, 40), DARK)
    pen.add(sig.hoop(.418, .008, .034, 40), GOLD)
    pen.add(sig.hoop(.392, .008, .034, 40), "team")
    n = 11
    for i in range(n):
        m = rot(z=-360 / n * i) @ tr(0, .490 + .010 * (i % 2), 0)
        pen.add(sig.glyph((.068, .052, .060)[i % 3], 70 + i, .21, 16, 4), VOICE, m)
    inner = s.on("_ring_in")
    # Her own code, dots and dashes, running the other way.
    a = 0
    for c in ".-  .-.. ... .. -.. .- -- . ...  ":
        w = {".": 7, "-": 17, " ": 5}[c]
        if c != " " and a + w < 356:
            inner.add(sig.hoop(.345, .017, .012, 2 if c == "." else 4, a, a + w - 4), "FFC46Ag")
        a += w + 1
    for i in range(4):
        inner.add(k.bar(.010, .034, .008), GOLD + "n", rot(z=90 * i + 45) @ tr(0, .372, 0), flat=True)
