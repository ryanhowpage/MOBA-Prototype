"""Solar Clipper (Flagship): Vela, promoted twice.

Form 1, Rowboat: a rowboat captain in a striped jersey, one patched sail on two
spars, her rowboat and its oars on her back and a rifle with an oar for a stock.
Form 2, Gold Clipper: a navy captain's coat, a hat with a plume, tier on tier
of gold sails and two long pennants.
Form 3, Ship Of Light: the suit itself shines, a sunrise is spread between the
spars for canvas and half a sun stands behind her shoulders.
The lit edge of each sail stays on the script's own material, so Solar Sail
still lights them.
"""

import math

import numpy as np
import vm
from skinkit import Skin
from skins import _deep_water as w
from skins import _desert as d
from skins import _sky as sky
from skins._sea_life import blend, ramp, rgb, smooth
from vm import Vector, lerp, rot, scl, smoothstep, tr
from voyagers import o6kit as k
from voyagers import vela as v0

GOLD, NAVY, INK = "E8B23Em", "1F3866", "14223F"
CANVAS, WOOD, WOOD_DK = "F3E4C4", "A86C3C", "6A4124"
DAWN = ("5A3FA8", "C858A8", "FF8A7A", "FFC25A", "FFF2C0")


# ------------------------------------------------------------------ sails

def sails(s, form):
    b = s.b
    for i, side in ((0, -1), (1, 1)):
        base, tip = b.bone("_sails[%d]" % i), b.bone("_sail_tips[%d]" % i)

        def rule(co, base=base, tip=tip):
            t = smoothstep(.17, .33, abs(co[0]))
            return {q: v for q, v in ((base, 1 - t), (tip, t)) if v > 0}
        for q in b.pieces:
            if q.get("node") == "_sails[%d]" % i:
                q["weights"] = rule
        p = s.on("_sails[%d]" % i, rule)
        if form > 1:
            tiers(p, i, side, form)
            continue

        def at(u, v, z=0.0, side=side):
            torn = .02 * math.sin(u * 19) + .012 * math.sin(u * 47)
            q = v0.sail_at(u, v * (1.02 + torn * smoothstep(.5, 1, v)))
            return Vector((q.x * side, q.y, q.z * 1.2 + z))
        us = [j / 14 for j in range(15)]
        vs = [0, .10, .24, .40, .56, .72, .88, 1]
        for z, out in ((.004, 1), (-.004, -1)):
            seams = lambda u, v: "DCC79C" if int(u * 14) % 4 == 1 else CANVAS
            d.sheet(p, lambda u, v, z=z: at(u, v, z), us, vs, seams, thick=.005, out=(0, 0, out))
            # Patches, each with its stitches.
            for u, v, a, c, dx, dy in ((.30, .55, 12, "4F86A8", .16, .13), (.62, .40, -18, "C8863C", .12, .15), (.70, .76, 8, "7E9A6A", .11, .10)):
                if side > 0 and c == "7E9A6A":
                    continue
                patch = vm.moved(vm.slab([(-dx / 2, -dy / 2), (dx / 2, -dy / 2 + .01), (dx / 2 - .01, dy / 2), (-dx / 2 + .008, dy / 2 - .01)], .006, .0015, 1), rot(z=a))
                p.add(d.wrapped(lambda e, c_, z=z: at(e, c_, z), patch, u, v, (0, 0, out), 1, .006), c, flat=True)
                for q in range(4):
                    x = (-.5 + (q + .5) / 4) * dx
                    for y in (-.5, .5):
                        st = vm.moved(k.bar(.005, .028, .004), rot(z=a) @ tr(x, y * dy, 0))
                        p.add(d.wrapped(lambda e, c_, z=z: at(e, c_, z), st, u, v, (0, 0, out), 1, .011), "FFF9EAn")
        p.add(vm.tube([at(q / 24, 1) for q in range(25)], .0085, 5), "var:_seam_mat")
        # Rope laced through the spar.
        for q in range(7):
            a = at((q + .5) / 7, .02)
            p.add(vm.torus(.019, .005, 8, 4), "C9A66A", tr(*a) @ rot(z=30 * side) @ rot(x=90))


def dawn(co):
    """The sky at sunrise by height on a sail: gold at the sea, violet above."""
    c = ramp(("FFF6CC", "FFD878", "FFA05C", "F06A8C", "B04CB4", "5E3FB0"), smoothstep(-.27, .62, co[1] + .10 * abs(co[0])))
    return blend(c, rgb("FFFDF0"), .8 * smoothstep(.030, .058, co[2]) * smoothstep(.5, 0, co[1]))


def tiers(p, i, side, form):
    """A clipper's yards: four square sails, each full of wind. Beaten gold,
    then the sunrise."""
    for q, (y0, y1, x0, x1, xt) in enumerate(((-.250, .010, .090, .480, .500), (.020, .235, .130, .540, .520), (.245, .425, .215, .550, .515), (.435, .580, .320, .530, .490))):
        def at(u, t, z=0.0, y0=y0, y1=y1, x0=x0, x1=x1, xt=xt):
            y = lerp(y0, y1, t)
            left = x0 + (.10 * t if q < 3 else .06 * t)
            x = lerp(left, lerp(x1, xt, t), u)
            puff = max(0, math.sin(math.pi * u)) ** .8 * math.sin(math.pi * lerp(.08, .92, t)) ** .8
            y += .028 * (1 - t) * (1 - (2 * u - 1) ** 2)
            return Vector((x * side, y, .075 * puff + z - .020))
        us, ts = [0, .10, .25, .40, .5, .60, .75, .90, 1], [0, .12, .35, .65, .88, 1]
        tone = ("E0A22C", "EFBB46", "F8CF66", "FFE392")[q]
        if form == 3:
            d.sheet(w.Lit(p, False), at, us, ts, dawn, lining="FFD890", thick=.007, out=(0, 0, 1), by_point=True)
        else:
            d.sheet(p, at, us, ts, lambda u, t, tone=tone: tone + "m" if .10 < u < .90 and .12 < t < .88 else "B87A1Cm", lining="FFD978m", thick=.007, out=(0, 0, 1))
        bar = [at(u, 1.03, .004) for u in (-.05, .25, .5, .75, 1.05)]
        p.add(vm.tube(bar, .0095, 6), "7A4A20" if form == 2 else GOLD)
        p.add(vm.tube([at(u / 6, -.01, .002) for u in range(7)], .006, 5), "var:_seam_mat")
        for u in (-.06, 1.06):
            p.add(vm.ellipsoid(.013, .013, .013, 7, 5), GOLD + "n", tr(*at(u, 1.03, .004)))
    # A sun on the second sail, both faces.
    for z in (.082, .040):
        p.add(d.star(.070, 12, .58, .008), "var:_sail_mats[%d]" % i, tr(.330 * side, .128, z), flat=True)
        p.add(vm.moved(vm.cylinder(.026, .026, .012, 12), rot(x=90)), "FFF3C8bn", tr(.330 * side, .128, z - .006))


# ------------------------------------------------------------------ on her back

def rowboat(s):
    b = s.on("_boat")
    L, wide, deep = .880, .185, .150

    def hull(u, t, lift=0.0):
        """u along the keel (-1 stern, 1 bow), t from rail to rail (-1..1)."""
        f = max(0.0, 1 - max(0, (u - .05) / .95) ** 2.2) if u > .05 else 1 - .22 * ((.05 - u) / 1.05) ** 2
        a = t * math.pi / 2
        x = math.copysign(abs(math.sin(a)) ** .75, a) * wide * f
        z = -(abs(math.cos(a)) ** .85) * deep * (.55 + .45 * f) - lift
        return Vector((x, .130 + u * L / 2, z + .045 * u * u - .035))
    us = [-1, -.85, -.6, -.3, 0, .3, .55, .75, .9, 1]
    ts = [-1, -.78, -.76, -.5, -.48, -.2, .2, .48, .5, .76, .78, 1]

    def paint(u, t):
        if abs(t) > .77:
            return "3F7C9E"
        if .75 < abs(t) < .79 or .47 < abs(t) < .51:
            return WOOD_DK
        return "F4EBD8" if abs(t) > .5 else WOOD
    d.sheet(b, hull, us, ts, paint, lining="C08A54", thick=.014, out=(0, 0, -1))
    # Transom, rail, benches.
    end = [hull(-1, t) for t in (-1, -.7, -.35, 0, .35, .7, 1)]
    c = sum(end, Vector()) / len(end)
    bm = vm.bmesh.new()
    vs = [bm.verts.new(p) for p in end]
    bm.faces.new(vs)
    b.add(bm, WOOD_DK)
    for q in (-1, 1):
        b.add(vm.tube([hull(u, q) for u in us], .011, 5), WOOD_DK)
    b.add(vm.tube([hull(u, 0, .004) for u in us], .012, 5), WOOD_DK)
    for u in (-.66, .50):
        b.add(vm.tube([hull(u, t, .006) for t in (-1, -.7, -.4, -.1, .1, .4, .7, 1)], .015, 5), "team")
    for u in (-.45, .15):
        b.add(k.block(wide * 1.8, .050, .014, .003), "C08A54", tr(0, .130 + u * L / 2, -.055), flat=True)
    b.add(vm.moved(k.block(.150, .036, .012, .003), tr(0, .130 - L / 2 + .012, -.105) @ rot(x=90)), "team", flat=True)
    # Two oars, crossed over the hull, tied with rope.
    for q in (-1, 1):
        m = tr(0, .120, -.232 - .014 * (q > 0)) @ rot(z=29 * q)
        b.add(vm.cylinder(.0125, .0125, .860, 7), WOOD, m @ tr(0, -.340, 0))
        b.add(vm.slab([(-.012, 0), (.012, 0), (.045, .050), (.050, .160), (.034, .200), (-.034, .200), (-.050, .160), (-.045, .050)], .014, .004, 1), "F4EBD8", m @ tr(0, -.340, 0) @ rot(z=180), flat=True)
        b.add(k.bar(.100, .030, .016), "3F7C9E", m @ tr(0, -.490, 0))
        b.add(vm.cylinder(.019, .019, .080, 7), WOOD_DK, m @ tr(0, .470, 0))
    for y in (.105, .125, .145):
        b.add(vm.torus(.045, .009, 12, 4), "D8C08A", tr(0, y, -.232) @ rot(x=90))
    s.light("torso", (0, .600, -.250), .13)


def sunrise(s):
    """Half a sun with its rays, thin as light, behind her shoulders."""
    p = w.Lit(s.on("_sunrise"), False)
    for r, z, c in ((.300, -.045, "FF9A5C"), (.245, -.035, "FFC45A"), (.180, -.025, "FFE79A")):
        pts = [(math.cos(math.pi * j / 20) * r, math.sin(math.pi * j / 20) * r) for j in range(21)]
        p.add(vm.slab(pts, .010, .002, 1), c + "gn", tr(0, -.060, z), flat=True)
    for j in range(15):
        a = math.pi * (j + .5) / 15
        long = .165 if j % 2 else .090
        m = tr(0, -.060, -.040) @ rot(z=math.degrees(a) - 90) @ tr(0, .318, 0)
        p.add(vm.slab([(-.016, 0), (.016, 0), (0, long)], .010, .002, 1), ("FFF0B8" if j % 2 else "FFB45A") + "gn", m, flat=True)
    p.add(vm.tube([(math.cos(math.pi * j / 24) * .308, math.sin(math.pi * j / 24) * .308 - .060, -.040) for j in range(25)], .010, 5), "team")
    p.add(vm.tube([(x, -.066 + .010 * math.sin(x * 40), -.030) for x in np.linspace(-.36, .36, 15)], .011, 5), "FFFFFFg")


def pennants(s, form):
    long, wide = (.62, .060) if form == 2 else (.78, .075)
    for i, q in ((0, 1), (1, -1)):
        root, end = "_pennants[%d]" % i, "_pennant_ends[%d]" % i
        one, two = s.b.bone(root), s.b.bone(end)
        mid = Vector((.10 * q, -.14, -.26))

        def rule(co, one=one, two=two):
            t = smoothstep(.18, .40, -co[2] - co[1] * .5)
            return {a: v for a, v in ((one, 1 - t), (two, t)) if v > 0}
        p = s.on(root, rule) if form == 2 else w.Lit(s.on(root, rule), False)

        def at(u, t, q=q):
            f = t * long / .62
            c = Vector((q * (.10 * min(f * 1.9, 1.2) + .09 * max(0, f - .5)), -.14 * min(f * 1.9, 1.0) - .30 * max(0, f - .52), -.26 * min(f * 1.9, 1.0) - .16 * max(0, f - .52)))
            c.x += q * .025 * math.sin(t * 9)
            return c + Vector((0, u * wide * (1 - .72 * t), 0)) + Vector((q * .4 * u * wide, 0, 0))
        ts = [0, .08, .20, .32, .44, .56, .68, .80, .90, 1]
        if form == 2:
            color = lambda u, t: "team" if .08 < t < .20 else (GOLD if abs(u) > .6 else NAVY)
        else:
            color = lambda u, t: "team" if .08 < t < .20 else DAWN[4 - int(min(3.99, t * 4.4))] + "gn"
        d.sheet(p, at, [-1, -.6, 0, .6, 1], ts, color, lining=NAVY if form == 2 else "FFC25Agn", thick=.006, out=(q, 0, 0))
        p.add(vm.ellipsoid(.017, .017, .017, 8, 6), GOLD if form == 2 else "FFFFFFg")


# ------------------------------------------------------------------ clothes

def jersey(s):
    pen = s.on("torso")
    B = v0.BODY
    ys = [.655, .610, .545, .480, .410, .340, .270, .200, .120, .040]
    out, _ = B.sheet([-180] * 10, [180] * 10, ys, .010, .008, 26)

    def stripes(co):
        return rgb("2F5F88") if (co[1] * 1000 % 68) < 27 else rgb("F6F0E0")
    # Cut on the stripes, so that their edges stay clean.
    pen.add(out, "F6F0E0")
    for j in range(7):
        y = .590 - .070 * j
        pen.add(vm.moved(k.sweep([B.around(a, y, .012)[0] for a in range(0, 360, 14)], (0, 1, 0), k.ring_pts(.0135, .006, 6), close=True), tr()), "2F5F88n")
    # Braces, a knotted scarf, rolled cuffs over the boots.
    for q in (-1, 1):
        for back in (False, True):
            line = [B.around((180 - lerp(38, 24, t) if back else lerp(38, 24, t)) * q, lerp(.640, .240, t), .022) for t in (0, .2, .4, .6, .8, 1)]
            pen.add(vm.ribbon([a for a, _ in line], [n for _, n in line], .034, .008), "8A5E3C", flat=True)
            pen.add(vm.cylinder(.012, .012, .008, 10, .002), GOLD + "n", k.place(*B.around((180 - 24 if back else 24) * q, .262, .026)) @ rot(x=90))
        leg = s.on("leg_l" if q > 0 else "leg_r")
        leg.add(vm.band(-.545, -.485, .098, .102, 2, .022, 18), "D8C49A")
    pen.add(vm.moved(vm.torus(.108, .028, 20, 6), scl(1, .9, .92)), "E8B45A", tr(0, .660, 0))
    for x, ln in ((-.030, .13), (.035, .10)):
        pen.add(vm.slab([(-.012, 0), (.012, 0), (.030, -ln), (-.030, -ln * .92)], .014, .004, 1), "E8B45A", tr(x * .5, .635, .130) @ rot(z=x * 500, x=-12), flat=True)
    pen.add(vm.ellipsoid(.026, .022, .020, 9, 6), "D09A3C", tr(0, .635, .132))
    # A life ring at the hip.
    m = tr(.205, .060, -.030) @ rot(z=-10) @ rot(y=90) @ rot(x=90)
    s.on("hips").add(vm.torus(.098, .030, 24, 8), "F8F2E4", m)
    for a in (45, 135, 225, 315):
        q = math.radians(a)
        s.on("hips").add(vm.moved(vm.torus(.034, .009, 10, 5), scl(1, 2.2, 1)), "E8903A", m @ tr(math.cos(q) * .098, 0, math.sin(q) * .098) @ rot(y=-a) @ rot(x=90))


def coat(s, form):
    """The captain's coat, open in front; in form 3 the same coat made of light."""
    b, B = s.b, v0.BODY
    light = form == 3
    body, trim, lining = (NAVY, GOLD, "6E2F4A") if not light else ("FFF4D8", "FFD06Ag", "FFB08A")
    torso = b.bone("torso")
    thighs = [b.leg("leg_l", -.40, -.74)[0], b.leg("leg_r", -.40, -.74)[0]]
    long = .640 if not light else .800

    def pt(deg, t, lift=0.0):
        a = math.radians(deg)
        q = t ** .9
        f = .012 * math.cos(a * 9) * t + lift
        rx, rz = lerp(.162, .325, q) + f, lerp(.132, .315, q) + f
        cut = .16 * (.5 + .5 * math.cos(a)) if not light else .10 * (.5 + .5 * math.cos(a))
        return Vector((math.sin(a) * rx, .205 - (long - cut) * t, math.cos(a) * rz - .012 - .03 * t))
    for name, a0, a1 in (("_coat_l", 26, 94), ("_coat_back", 90, 270), ("_coat_r", 266, 334)):
        bone = b.bone(name)

        def rule(co, bone=bone):
            up = smoothstep(.10, .20, co[1])
            low, left = smoothstep(.0, -.45, co[1]) * .30, smoothstep(-.10, .10, co[0])
            return {q: v for q, v in {torso: up, bone: (1 - up) * (1 - low), thighs[0]: low * left, thighs[1]: low * (1 - left)}.items() if v > 0}
        p = s.on("hips", rule) if not light else w.Lit(s.on("hips", rule))
        at = lambda u, t, a0=a0, a1=a1: pt(lerp(a0, a1, u), t)
        n = 14 if a1 - a0 > 100 else 7
        lead = {"_coat_l": 0, "_coat_r": 1}.get(name)
        us = [0] + [.10 + .80 * i / n for i in range(n + 1)] + [1]
        ts = [0, .16, .34, .52, .68, .755, .80, .92, 1]

        def paint(u, t, lead=lead):
            if .755 < t < .80:
                return "team"
            if t > .92 or (lead is not None and abs(u - lead) < .10):
                return trim
            if not light:
                return body
            return ("FFF4D8", "FFE2A0", "FFB877", "F08FB4")[int(min(3.99, t * 4.2))]
        d.sheet(p, at, us, ts, paint, lining=lining, thick=.012)
    t = s.on("torso") if not light else w.Lit(s.on("torso"))
    top = lambda u, q: Vector(B.around(lerp(30, 330, u), lerp(.640, .225, q), .016)[0])
    d.sheet(t, top, [0, .05] + [.05 + .90 * i / 16 for i in range(1, 17)] + [1], [0, .15, .4, .65, 1], lambda u, q: trim if u < .05 or u > .95 else body, thick=.012)
    if light:
        for a in range(-150, 181, 30):
            line = [B.around(a + 8 * math.sin(i * .7), .600 - .06 * i, .030) for i in range(6)]
            if abs(a) > 30:
                t.add(vm.tube([p for p, _ in line], .005, 4, [.002, .006, .007, .006, .005, .002]), "FFD06Ag")
        t.add(sky.star(.070, .34, 8, .020), "FFFFFFg", k.place(*B.around(0, .470, .034)), flat=True)
    else:
        # Lapels, frogging, buttons and a sash.
        for q in (-1, 1):
            t.add(vm.slab([(0, 0), (.055, .035), (.085, -.045), (.012, -.180)] if q > 0 else [(0, 0), (-.012, -.180), (-.085, -.045), (-.055, .035)], .012, .003, 1), "F4EBD8", k.place(*B.around(24 * q, .595, .030)), flat=True)
            for j in range(4):
                y = .455 - .055 * j
                a = [B.around(q * lerp(30, 52, i / 3), y + .008 * math.sin(i * 1.6), .032)[0] for i in range(4)]
                t.add(vm.tube(a, .0065, 4), GOLD)
                t.add(vm.ellipsoid(.013, .013, .008, 8, 5), GOLD + "n", k.place(*B.around(33 * q, y, .036)))
        line = [B.around(lerp(58, -64, i / 9), lerp(.600, .245, i / 9), .034) for i in range(10)]
        t.add(vm.ribbon([a for a, _ in line], [n for _, n in line], .050, .008), "team", flat=True)
    # Epaulettes with a fringe; in form 3 small suns.
    for q, a in ((1, "arm_l"), (-1, "arm_r")):
        p = s.on(a) if not light else w.Lit(s.on(a))
        if light:
            p.add(sky.star(.105, .52, 10, .022), "FFE9A6g", tr(.050 * q, .062, 0) @ rot(z=-22 * q) @ rot(x=-90), flat=True)
            p.add(vm.ellipsoid(.040, .026, .040, 10, 6), "FFFFFFg", tr(.052 * q, .070, 0))
        else:
            p.add(vm.ellipsoid(.088, .028, .098, 14, 6), GOLD, tr(.038 * q, .066, 0) @ rot(z=-20 * q))
            for i in range(9):
                g = math.radians(-80 + 20 * i)
                p.add(vm.cylinder(.009, .011, .055, 5), GOLD, tr(.040 * q + q * math.cos(g) * .082, -.020 - .026 * math.cos(g), math.sin(g) * .092))
        p.add(vm.band(-.460, -.375, .082, .082, 2, .020, 16), "F4EBD8" if not light else "FFD06Ag")
        if not light:
            p.add(vm.band(-.390, -.372, .086, .086, 2, .012, 16), GOLD)


def cap(s):
    """Form 1: a flat captain's cap that has seen weather."""
    h = s.on("head")
    h.add(vm.loft([(.070, .150, .162, 2), (.115, .160, .172, 2), (.150, .185, .195, 2, 0, -.006), (.172, .178, .188, 2, .006, -.010)], 24, cap0=0, cap1=.16), "3C5A78")
    h.add(vm.band(.076, .112, .165, .177, 2, .010, 24), "F4EBD8")
    h.add(vm.moved(vm.ellipsoid(.128, .012, .095, 16, 6), rot(x=14)), INK, tr(0, .078, .160))
    h.add(vm.tube([(math.sin(a) * .142, .100, math.cos(a) * .168) for a in [math.radians(-60 + 12 * i) for i in range(11)]], .008, 5), GOLD + "n")
    # An anchor for a badge.
    m = tr(0, .137, .176) @ rot(x=-14)
    h.add(vm.tube([(0, .030, 0), (0, -.026, 0)], .005, 5), GOLD, m)
    h.add(vm.tube([(-.024, -.008, 0), (-.016, -.024, 0), (0, -.030, 0), (.016, -.024, 0), (.024, -.008, 0)], .005, 5), GOLD, m)
    h.add(vm.torus(.008, .003, 8, 4), GOLD, m @ tr(0, .036, 0) @ rot(x=90))


def hat(s, form):
    """The two pointed hat, broadside, or a crown of rays."""
    h = s.on("head")
    p = s.on("_plume", like="head") if form == 2 else s.on("_plume")
    if form == 3:
        h, p = w.Lit(h), w.Lit(p)
        h.add(vm.moved(vm.torus(.158, .015, 28, 6), scl(1, 1, 1.06)), GOLD, tr(0, .088, -.004) @ rot(x=-6))
        for i in range(9):
            a = math.radians(-80 + 20 * i)
            tall = .155 - .010 * abs(i - 4) * 1.4
            m = tr(math.sin(a) * .158, .094, math.cos(a) * .164) @ rot(y=math.degrees(a)) @ rot(x=14)
            h.add(vm.slab([(-.016, 0), (.016, 0), (0, tall)], .012, .003, 1), "FFE9A6g", m, flat=True)
        h.add(vm.ellipsoid(.024, .030, .014, 10, 6), "FFFFFFg", tr(0, .100, .172))
        for q in (-1, 0, 1):
            pts = [(q * .02, -.02, 0), (q * .05, .05, -.09), (q * .10, .02, -.21), (q * .13, -.10, -.30)]
            p.add(vm.tube(smooth([Vector(a) for a in pts], 4), .012, 5, d.taper([.014, .012, .004], 13)), ("FFB877", "FFE9A6", "F08FB4")[q + 1] + "g")
        return
    h.add(vm.ellipsoid(.158, .110, .166, 20, 8), NAVY, tr(0, .085, -.004))
    for q in (-1, 1):
        rows = []
        for i in range(17):
            u = -1 + i / 8
            x = u * .275
            rise = .185 * (1 - abs(u) ** 1.7) + .020
            z = q * (.150 * math.sqrt(max(0, 1 - (u * .96) ** 2)) + .012)
            rows.append([Vector((x, .082 + .045 * abs(u) ** 2.4, z * 1.12)), Vector((x * .97, .082 + rise * .5 + .035 * abs(u) ** 2, z * 1.10)), Vector((x * .92, .082 + rise + .030 * abs(u) ** 2, z * .72))])
        o_, c = k.shell(rows, .012)
        h.add(o_, NAVY)
        h.add(c, INK)
        h.add(vm.tube([r[2] for r in rows], .010, 5), GOLD)
    m = tr(.070, .190, .150) @ rot(x=-26)
    h.add(vm.moved(vm.cylinder(.040, .040, .012, 14, .003), rot(x=90)), "team", m)
    h.add(vm.moved(vm.torus(.040, .008, 16, 4), rot(x=90)), GOLD, m @ tr(0, 0, .010))
    from skins._wild import leaf
    for q, (ln, a) in enumerate(((.26, 16), (.22, -4), (.18, 34))):
        p.add(leaf(ln, .085, .16, .20, 7), "FFF6E2" if q % 2 == 0 else "FFE08A", tr(.060, .215, .060) @ rot(z=-a) @ rot(x=-42 - 6 * q))


def rifle(s, form):
    r = s.on("_rifle") if form < 3 else w.Lit(s.on("_rifle"))
    if form == 1:
        # The stock is an oar's blade, bound on with cord.
        r.add(vm.slab([(-.018, 0), (.018, 0), (.058, .060), (.064, .215), (.040, .260), (-.040, .260), (-.064, .215), (-.058, .060)], .024, .006, 1), "F4EBD8", tr(0, -.010, -.070) @ rot(x=-90) @ rot(y=90), flat=True)
        r.add(k.bar(.030, .130, .036), "3F7C9E", tr(0, -.010, -.255))
        for z in (.300, .322, .344, .560, .580):
            r.add(vm.torus(.040 if z < .5 else .028, .008, 12, 4), "D8C08A", tr(0, .012, z) @ rot(x=90))
        return
    if form == 3:
        r.add(d.star(.058, 12, .60, .012), "FFD06Ag", tr(0, .017, .880), flat=True)
    else:
        r.add(d.star(.050, 8, .55, .010), GOLD, tr(-.046, .012, .060) @ rot(y=90), flat=True)


def ship(s):
    """The ship itself, drawn in light round her hips: rail, planks and ribs,
    and a star for a figurehead."""
    pen = s.on("hips")
    p = w.Lit(pen, False)

    def at(u, v):
        """u stern to bow (-1..1), v rail to keel (0..1), on her left side."""
        f = (1 - max(0, u) ** 2.3) * (1 - .30 * max(0, -u) ** 2)
        x = .335 * f * math.cos(v * math.pi / 2) ** .7 if v < 1 else 0
        z = u * .47 + .05 * max(0, u) ** 2 * (1 - v)
        return Vector((x, .085 + .17 * max(0, u) ** 2.4 + .07 * max(0, -u) ** 2 - .235 * v * (1 - .35 * max(0, u) ** 2), z))
    us = [-1 + 2 * i / 16 for i in range(17)]
    for q in (-1, 1):
        m = scl(q, 1, 1)
        for v, r, c in ((0, .014, "team"), (.30, .007, "FFE9A6"), (.56, .007, "FFC878"), (.80, .006, "FFA878")):
            p.add(vm.tube([m @ at(u, v) for u in us], r, 5), c)
        for u in (-.98, -.6, -.2, .2, .55, .82):
            p.add(vm.tube([m @ at(u, v) for v in (0, .2, .4, .6, .8, 1)], .006, 4), "FFF3C8")
    p.add(vm.tube([at(u, 1) for u in us], .009, 5), "FFC25A")
    stem = [at(1, 1), at(1, .5), at(1, 0), at(1, 0) + Vector((0, .07, .03)), at(1, 0) + Vector((0, .13, .015))]
    p.add(vm.tube(smooth(stem, 3), .014, 6), "FFF3C8")
    pen.add(sky.star(.060, .30, 8, .016), "FFFFFFg", tr(*(stem[-1] + Vector((0, .02, .02)))), flat=True)
    # The wave she pushes in front of her.
    for q in (-1, 1):
        pts = [scl(q, 1, 1) @ (at(u, .70) + Vector((.030, 0, 0))) for u in (.95, .75, .5, .25, 0, -.25, -.5)]
        hs = [.030, .075, .090, .080, .060, .040, .012]
        w.wet(pen, *w.wave(pts, [Vector((q, 0, -.1))] * 7, hs, ("FFB45A", "FFD890", "FFF3C8", "FFFFFF"), seed=4))


def build(b, form):
    s = Skin(b, __file__, form)
    wood = {245: WOOD_DK, 246: WOOD, 249: WOOD, 252: WOOD_DK, 272: WOOD, 278: "8C98A0"}
    warm = {245: NAVY, 246: "F4EBD8", 249: "F4EBD8", 272: NAVY, 278: "E8B23E"}

    def change(p):
        i = p["i"]
        if form == 1 and i in wood or form == 2 and i in warm:
            c = rgb((wood if form == 1 else warm)[i])
            p["role"], p["color"] = "rgb:FFFFFF" + ("+metal" if i == 278 else "") + "+ink", lambda co: c
        if form == 3:
            if p["role"] == "hull+ink":
                # A suit of light: warm at the feet of it, white at the heart.
                at = p["place"].copy()

                def glow(co):
                    q = at @ co
                    return ramp(("F7A07A", "FFCB78", "FFEFC2", "FFFFFF"), smoothstep(.05, 1.45, q.y))
                p["role"], p["color"] = "rgb:FFFFFF+bright+ink", glow
            elif i in (2, 5, 59, 76, 62, 79, 86, 95, 89, 98):
                c = rgb("FFD890")
                p["role"], p["color"] = "rgb:FFFFFF+metal+ink", lambda co: c
        return True
    drop = list(range(148, 159)) + list(range(171, 176)) + list(range(176, 186)) + list(range(198, 202)) + list(range(220, 245)) + list(range(15, 21)) + list(range(25, 33)) + list(range(119, 128)) + list(range(133, 140))
    if form == 1:
        drop += list(range(2, 15)) + list(range(33, 57)) + list(range(103, 119)) + list(range(255, 264)) + [282, 283, 286, 287, 288, 60, 61, 77, 78, 59, 76]
    else:
        drop += list(range(8, 15)) + [53, 54, 55, 56, 282, 283]
    if form == 2:
        drop += [159, 186]
    if form == 3:
        drop += list(range(103, 119)) + [36, 35, 46, 45, 86, 88, 95, 97]
    s.body(drop=drop, change=change)
    sails(s, form)
    rifle(s, form)
    if form == 1:
        jersey(s)
        cap(s)
        rowboat(s)
    else:
        coat(s, form)
        hat(s, form)
        pennants(s, form)
        # The mast.
        t = s.on("torso")
        c = "8A5A2C" if form == 2 else GOLD
        t.add(vm.cylinder(.020, .012, .52, 8), c, tr(0, .440, -.215))
        for y in (.560, .700, .840):
            t.add(vm.torus(.022, .008, 10, 4), GOLD, tr(0, y, -.215))
        t.add(vm.ellipsoid(.026, .034, .026, 9, 6), "team", tr(0, .975, -.215))
        if form == 3:
            sunrise(s)
            ship(s)
        s.light("torso", (0, .330, -.250), .14)
    d.slim(b, 26500)
