"""Faster Than Light (Flagship): Redshift, who gets ahead of her own picture.

One After-Image: a white sprint suit with a race bib and one pale copy a step
behind. Three Colors: a dark suit whose edges do not line up any more, with an
amber, a violet and a pearl copy (_ghosts, _copy). Two Lights: she is light, amber
on the left (what she left behind) and violet on the right (what is ahead) with a white-hot line between, in streamers
that hang from _stream_l and _stream_r and their outer halves.
"""

import math

import vm
from skinkit import Skin
from skins import _burning as f
from skins import _court as court
from vm import Vector, lerp, rot, smoothstep, tr
from voyagers import o6kit as k

AMBER, VIOLET, PEARL = "FFC23C", "A052FF", "EDE6FF"
GOLD, DEEP = "FFA81E", "9C3CF2"  # the light behind her and the light ahead


def light(p):
    """The two lights she is made of, by the place on her."""
    x = p[0] + .010 * math.sin(p[1] * 9)
    side = f.mix(DEEP, GOLD, smoothstep(-.012, .012, x))
    deep = f.mix(side, "7A3206" if x > 0 else "2E0A52", .34 * smoothstep(.10, .30, abs(x)) + .22 * smoothstep(.02, -.16, p[2]))
    return f.mix("FFFFFF", deep, smoothstep(.004, .045, abs(x)))


def build(b, form):
    s = Skin(b, __file__, form)
    s.swap = lambda c: c  # repaint() below does it all
    tables = [
        {"hull": "F2F4F8", "9E94A3": "F2F4F8", "6B6370": "2E3648", "3A343E": "39445A", "1D1A20": "232A38", "B0205E": "5E708E", "E07A3E": AMBER, "F3E3DA": "FFFFFF", "EFE0D7": "E3E9F2", "6C666F": "98A4B6",
         "635768": "C6CFDC", "A5989D": "C6CFDC", "2A252E": "F6F8FB", "B8306E": "5E708E", "201020": "141A26", "BA6533": "D89A28", "965F3F": "A87A2A", "6E3755": "4A5A74", "9C5A71": "7E8CA6", "8A5D42": "A87A2A",
         "tint": "DCE6F4", "var:_stripe_mat": "CFE2FFg", "var:_visor_mat": "BFD8FFg", "var:_blade_mat": "DCEAFFg", "ghost0": "D6E4FFc"},
        {"hull": "20222F", "9E94A3": "20222F", "6B6370": "12131B", "3A343E": "0F1018", "1D1A20": "0C0D13", "B0205E": AMBER, "E07A3E": AMBER, "F3E3DA": "F4F2F8", "EFE0D7": "3A3E54", "6C666F": "6A7088",
         "635768": "3A3E54", "A5989D": "3A3E54", "2A252E": "191B26", "B8306E": "B0761A", "201020": "07080C", "BA6533": "D89A28", "965F3F": "A87A2A", "6E3755": "A06A18", "9C5A71": "6A4AB0", "8A5D42": "A87A2A",
         "tint": AMBER, "var:_stripe_mat": "FFFFFFg", "var:_visor_mat": "FFFFFFg", "var:_blade_mat": "FFFFFFg", "ghost0": AMBER + "c", "ghost1": VIOLET + "c", "right": VIOLET, "right_g": "A878FFg", "left_g": "FFC65Ag"},
        {"hull": light, "9E94A3": light, "6B6370": light, "3A343E": light, "1D1A20": light, "B0205E": light, "E07A3E": light, "F3E3DA": light, "EFE0D7": light, "6C666F": light, "635768": light,
         "A5989D": light, "2A252E": light, "201020": "0A0612", "tint": light, "var:_stripe_mat": "FFFFFFg", "var:_visor_mat": "FFFFFFg", "var:_blade_mat": "FFFFFFg", "ghost0": GOLD + "c", "ghost1": DEEP + "c",
         "left_g": "FFC65Ag", "right_g": "A878FFg"}]
    bits = [*range(6, 9), *range(11, 17), *range(19, 25)]
    gone = {1: [177, *bits, *range(147, 151), *range(60, 72)],
            2: [*bits],
            3: [*bits, 2, 3, 4, 10, 18, *range(27, 43), 48, 49, 50, 56, 57, 58, *range(60, 72), 76, 77, 78, 93, 94, 95, 80, 81, 82, 97, 98, 99, 107, 108, 109, *range(117, 125), 126, 127, 128, 140, 141,
                *range(144, 151), 154, 155, *range(160, 163), *range(168, 171)]}[form]
    sides = {} if form == 1 else {10: "right_g", 18: "left_g", 74: "left_g", 75: "left_g", 88: "left_g", 91: "right_g", 92: "right_g", 105: "right_g"}
    if form == 2:
        sides.update({149: "right", 150: "right", 90: "right", 96: "right", 101: "right", 141: "right", 142: "left_g", 143: "right_g", 13: "right"})

    def only(p):
        return {176: "ghost0", 177: "ghost1"}.get(p["i"], sides.get(p["i"]))
    s.body(drop=gone, change=f.repaint(tables[form - 1], only))
    if form == 3:
        for p in b.pieces:
            if p["role"].startswith("rgb:FFFFFF") and p["color"] is not None and "bright" not in p["role"]:
                p["role"] = p["role"].replace("+metal", "").replace("+ink", "") + "+bright" + ("+ink" if "+ink" in p["role"] else "")
                p["ao"] = False
    (first, split, lights)[form - 1](s)


def bib(s, m, text, plate, ink, w=.19, h=.15):
    t = s.on("torso")
    t.add(court.sheet([[Vector((x * w / 2, y * h / 2, -.9 * (x * w / 2) ** 2 - .10 * (y * h / 2))) for y in (-1, 0, 1)] for x in [i / 6 * 2 - 1 for i in range(7)]], .010), plate, m)
    t.add(f.numeral(text, .092, .010, .24), ink, m @ tr(0, -.008, .008), flat=True)
    for x in (-1, 1):
        for y in (-1, 1):
            t.add(vm.ellipsoid(.008, .008, .006, 6, 4), "98A4B6m", m @ tr(x * w * .43, y * h * .38, .003))


# ------------------------------------------------------------------ 1

def tail(s, paint, ln, high):
    """The long teardrop of a sprinter's helmet."""
    h = s.on("head")
    rings = [(-.02, .118, .128, .015), (-.14, .112, .118, .020), (-.26, .078, .082, .034), (-.26 - ln * .6, .034, .040, .050 + high * .6), (-.26 - ln, .004, .006, .060 + high)]
    import bmesh
    bm = bmesh.new()
    loops = [[bm.verts.new((math.sin(2 * math.pi * i / 16) * rx, cy + math.cos(2 * math.pi * i / 16) * ry, z)) for i in range(16)] for z, rx, ry, cy in rings]
    for p, q in zip(loops, loops[1:]):
        for i in range(16):
            bm.faces.new((p[i], p[(i + 1) % 16], q[(i + 1) % 16], q[i]))
    bm.faces.new(loops[0])
    bm.faces.new(loops[-1])
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    h.add(bm, paint)


def first(s):
    tail(s, f.ramp([(-.42, "5E708E"), (-.20, "C6CFDC"), (-.05, "F6F8FB")], 2), .16, .02)
    bib(s, tr(0, .475, .172) @ rot(x=-4), "I", "FFFFFF", "232A38")
    t = s.on("torso")
    t.add(k.block(.19, .022, .008, .002), AMBER, tr(0, .408, .182), flat=True)
    # Spikes, laces and a stopwatch at the wrist: she takes this seriously.
    for d in (-1, 1):
        g = s.on("leg_l" if d > 0 else "leg_r")
        for z in (.13, .165, .06):
            g.add(vm.cylinder(.004, .009, .022, 6), "98A4B6m", tr(.018 * (1 if z != .165 else -1), -.990, z))
        g.add(vm.torus(.062, .008, 18, 5), "team", tr(0, -.82, 0))
        for i, z in enumerate((-.10, -.135, -.165)):
            g.add(f.blade(.13 - .025 * i, .018, .008, .8), (AMBER, "FFFFFF", "98A4B6")[i], tr(.012 * d, -.58 - .07 * i, -.05) @ rot(x=-112), flat=True)
    a = s.on("arm_l")
    a.add(f.disc(.030, .018, 18), AMBER, tr(.062, -.52, 0) @ rot(y=90))
    a.add(f.disc(.023, .022, 18), "FFFFFF", tr(.062, -.52, 0) @ rot(y=90))


# ------------------------------------------------------------------ 2

def off(s, node, bm_of, m, step=.022, flat=True):
    """The same shape three times, its colors not quite in line."""
    p = s.on(node)
    p.add(bm_of(), "F4F2F8", m, flat=flat)
    p.add(bm_of(), AMBER + "g", tr(step, .010, -step * .7) @ m, flat=flat)
    p.add(bm_of(), VIOLET + "g", tr(-step, -.010, -step * .7) @ m, flat=flat)


def split(s):
    b = s.b
    src = next(p for p in b.pieces if p.get("i") == 177)
    b.add(src["bm"].copy(), "glass:" + PEARL, b.bone("_copy"), at="_copy", ao=False)
    bib(s, tr(0, .475, .172) @ rot(x=-4), "III", "F4F2F8", "20222F")
    for x, col in ((.016, AMBER), (-.016, VIOLET)):
        s.on("torso").add(k.block(.19, .15, .006, .002), col + "g", tr(x, .475 + .6 * x, .150) @ rot(x=-4), flat=True)
    # Blades of the crest and the calves, printed out of register.
    for i, (y, z, ln, up) in enumerate(((.125, -.02, .30, 24), (.105, -.12, .26, 6))):
        off(s, "head", lambda ln=ln: f.blade(ln, .030, .010, .6), tr(0, y, z) @ rot(x=-(90 - up)) @ rot(y=90), .024)
    for d in (-1, 1):
        leg, arm = ("leg_l", "arm_l") if d > 0 else ("leg_r", "arm_r")
        off(s, leg, lambda: f.blade(.21, .026, .009, .7), tr(.020 * d, -.55, -.045) @ rot(x=-128) @ rot(y=90), .018)
        off(s, arm, lambda: f.blade(.23, .036, .012, .6), tr(.035 * d, .035, -.01) @ rot(z=-52 * d) @ rot(x=-34) @ rot(y=60), .020)
        s.on(leg).add(vm.torus(.066, .008, 18, 5), "team", tr(0, -.82, 0))
        # An amber edge down one side of her, a violet one down the other.
        col = (AMBER if d > 0 else VIOLET) + "g"
        s.on(arm).add(vm.tube([(.068 * d, y, -.01) for y in (-.06, -.18, -.26)], .007, 5), col)
    s.light("torso", (0, .60, -.150), .11, high=.030)


# ------------------------------------------------------------------ 3

def lights(s):
    # What her head leaves behind: a crest of both lights.
    h = s.on("head")
    for d in (-1, 1):
        col, hot = (GOLD, "FFE2A0g") if d > 0 else (DEEP, "C6A8FFg")
        for i, (y, up, ln) in enumerate(((.120, 34, .40), (.085, 16, .35), (.035, 0, .28))):
            m = tr((.030 + .035 * i) * d, y, -.06) @ rot(x=-(90 - up)) @ rot(z=-(5 + 8 * i) * d) @ rot(y=80)
            f.lit(h, f.blade(ln, .030, .010, .8), f.ramp([(0, "FFFFFF"), (ln * .35, col), (ln, f_dark(col))]), m)
            h.add(vm.tube([Vector((0, .0, 0)), Vector((0, ln * .95, 0))], .005, 4, [.006, .001]), hot, m)
        # Shoulders: three swept blades each.
        a = s.on("arm_l" if d > 0 else "arm_r")
        for i, (up, back, ln) in enumerate(((58, 40, .30), (28, 48, .26), (0, 55, .21))):
            m = tr(.030 * d, .045 - .03 * i, -.01) @ rot(y=back * d) @ rot(z=-(90 - up) * d) @ rot(y=70)
            f.lit(a, f.blade(ln, .036, .012, .75), f.ramp([(0, "FFFFFF"), (ln * .4, col), (ln, f_dark(col))]), m)
        a.add(vm.torus(.062, .010, 18, 5), "team", tr(0, -.17, 0))
        g = s.on("leg_l" if d > 0 else "leg_r")
        for i in range(3):
            ln = .26 - .05 * i
            f.lit(g, f.blade(ln, .028, .009, .8), f.ramp([(0, "FFFFFF"), (ln * .4, col), (ln, f_dark(col))]), tr(.010 * d, -.54 - .12 * i, -.040) @ rot(x=-126) @ rot(y=90))
        g.add(vm.torus(.066, .009, 18, 5), "team", tr(0, -.82, 0))
        # Streamers: two long ribbons a side, thin and clear at the ends.
        up_, low = ("_stream_l", "_stream_l_low") if d > 0 else ("_stream_r", "_stream_r_low")
        p, q = s.on(up_), s.on(low)
        for i, (x, w, wide) in enumerate(((0, .085, 0), (.085, .060, .06), (-.03, .050, -.03))):
            top = [Vector((x * d * t * .6 + .012 * i * d, -.20 * t - .05 * math.sin(3.14 * t) + .03 * i * t, -.30 * t)) for t in (0, .25, .5, .75, 1)]
            base = top[-1] - Vector((0, -.20, -.30))
            end = [base + Vector((wide * d * t, -.44 * t + .05 * math.sin(3.14 * t) + .10 * i * t, -.20 * t - .04 * math.sin(3.14 * t))) for t in (0, .2, .4, .6, .8, 1)]
            n = [Vector((.25 * d, .55, -.75)).normalized()]
            f.lit(p, vm.ribbon(top, n * 5, w, .010, [w * .5, w * .8, w, w, w]), f.ramp([(-.30, col), (-.12, col), (0, "FFFFFF")], 2))
            q.add(vm.ribbon(end, n * 6, w, .008, [w, w * 1.05, w, w * .8, w * .5, .004]), col + "a")
            q.add(vm.tube(end, .008, 4, [.010, .010, .009, .007, .005, .002]), hot)
            p.add(vm.tube(top, .008, 4, [.004, .008, .009, .010, .010]), hot)
    # The line where the two meet, and a core of white.
    t = s.on("torso")
    t.add(vm.tube([Vector(q) for q in ((0, .70, .125), (0, .56, .165), (0, .42, .158), (0, .26, .118))], .011, 6, [.004, .012, .012, .004]), "FFFFFFg")
    t.add(k.shard([(.036, .50, .165), (-.036, .50, .165), (0, .575, .160), (0, .425, .160), (0, .50, .190), (0, .50, .14)], .002), "FFFFFFg", flat=True)
    s.light("torso", (0, .60, -.150), .11, high=.034)


def f_dark(col):
    return "%02X%02X%02X" % tuple(int(c * 255) for c in f.mix(col, "8A3A08" if col == GOLD else "2E0A52", .45))
