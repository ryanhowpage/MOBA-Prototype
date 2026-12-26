"""Leviathan Works (Flagship): Drydock.

1, Old Dock: rust, red lead and sea weed, a ship half built on its blocks over
the cab (_ship), a small dock crane (_crane) and the shift bell (_bell).
2, Steel Whale: the hull is a whale of riveted steel standing on its machine's
legs. Its head lies over the cab, its lower jaw opens (_jaw), its fins hang from
the shoulders (_fin_l, _fin_r) and its tail rises behind (_tail and two more).
3, Free Whale: a dock of pearl and gold, brim full of lit water (_ship), and the
whale swims round it (_whale) in a ring of see-through water (_ring).
"""

import math

import vm
from skinkit import Skin
from skins import _harbor as hb
from skins import _sea_life as sea
from vm import Vector, lerp, rot, smoothstep, tr
from voyagers import o6kit as k

BLUE, NIGHT, PALE = "2C6E9E", "173F62", "E6EDE6"
STEEL, BRASS = "8FA3AE", "D8A544"
PEARL, GOLD, WATER = "F4F8FA", "EBBB4C", "5FDCEB"


def bell(s, metal, m=None):
    p = s.on("_bell")
    p.add(vm.tube([Vector((0, .02, 0)), Vector((0, -.02, 0))], .009, 5), "3A4048m")
    p.add(vm.lathe([(.018, -.018), (.040, -.030), (.046, -.075), (.062, -.110), (.066, -.120), (.054, -.118), (.0, -.060)], 12), metal + "m")
    p.add(vm.ellipsoid(.014, .016, .014, 6, 4), "2A3038m", tr(0, -.128, 0))


# ------------------------------------------------------------------ 1, the old dock

def ship_side(z, y, q):
    """The little ship's side: z from -1 at the stern to 1 at the bow, y from 0 at
    the keel to 1 at the rail."""
    full = 1 - max(z, 0) ** 2.4 - .30 * max(-z, 0) ** 3
    w = .150 * full * (.16 + .84 * min(y * 1.35, 1) ** .55)
    return Vector((q * w, .052 + y * (.165 + .040 * z * z), z * .335 + (.030 * y if z > .9 else 0)))


def old_dock(s):
    old = hb.rust("6F8696", "A9603A", "5E3A2A", 1.0, .42)

    def change(p):
        if isinstance(p["role"], str) and p["role"].startswith("hull"):
            hb.repaint(old)(p)
        elif p["node"] in ("leg_l", "leg_r") and isinstance(p["role"], str) and p["role"] == "rgb:FFFFFF+ink" and p["color"] is not None:
            # Green up to the high water mark.
            was = p["color"]
            p["color"] = lambda co, c=was: sea.blend(c(co), sea.rgb("4E7A58"), .75 * smoothstep(-.52, -.72, co[1] + .03 * math.sin(co[0] * 60 + co[2] * 40)))
    s.body(drop=list(range(163, 173)), change=change)
    p = s.on("_ship")
    # Timber cradle and keel blocks.
    for x in (-.115, .115):
        p.add(k.bar(.040, .026, .62), hb.planks("8A6238", "4A3018", 2, .11), tr(x, .010, 0), flat=True)
    for z in (-.22, 0, .22):
        p.add(k.bar(.30, .024, .040), "76522E", tr(0, .018, z), flat=True)
        p.add(k.bar(.050, .034, .046), "9A7044", tr(0, .042, z), flat=True)
        for q in (-1, 1):
            p.add(hb.pole((.135 * q, .025, z), (.128 * q, .150, z), .010, .008, 5), "9A7044")
    # Keel, stem and stern post.
    p.add(k.sweep([ship_side(z, 0, 0) + Vector((0, -.004, 0)) for z in (-1, -.5, 0, .5, .85)] + [Vector((0, .13, .345)), Vector((0, .19, .362)), Vector((0, .275, .376))], (1, 0, 0), [k.chamfered(.022, .026, .005)] * 8), "7A3A2A", flat=True)
    # Ribs all along; plating on the bow half, with a ragged edge where the crew stopped.
    for i in range(11):
        z = lerp(-.96, .80, i / 10)
        line = [ship_side(z, y, -1) for y in (1.0, .7, .4, .15, 0)] + [ship_side(z, y, 1) for y in (.15, .4, .7, 1.0)]
        p.add(vm.tube(line, .0095, 4), "D8894A" if i % 2 else "C4703A")
    for q in (-1, 1):
        for j in range(4):
            y0, y1 = j / 4, (j + 1) / 4 - .015
            z0 = (-.15, .10, -.05, .30)[j] if q > 0 else (-.40, -.25, .05, .15)[j]
            zs = [lerp(z0, .985, t / 7) for t in range(8)]
            g = [[ship_side(z, lerp(y0, y1, f), q) * 1.0 + Vector((.010 * q, 0, 0)) for f in (0, .5, 1)] for z in zs]
            out, inside = k.shell(g if q < 0 else g[::-1], .010)
            p.add(vm.merge(out, inside), ("B5452F", "B5452F", "3F6684", "E9E4D4")[j])
        p.add(vm.tube([ship_side(z, 1.0, q) for z in (-.96, -.5, 0, .5, .8, .97)], .010, 4), BRASS + "m")
    p.add(vm.tube([ship_side(-.96, 1.0, -1), ship_side(-.96, 1.0, 1)], .010, 4), BRASS + "m")
    p.add(hb.rivets([(ship_side(z, y, q) + Vector((.017 * q, 0, 0)), (q, 0, 0)) for q in (-1, 1) for z in (.25, .45, .65) for y in (.30, .56)], .008), "F0C890m")
    # A lit lamp for the night shift, and a team flag on the bow.
    hb.lantern(p, tr(0, .085, -.06), .085, "FFC45A", BRASS)
    p.add(hb.pole((0, .24, .37), (0, .37, .385), .007, .005, 5), "76522E")
    p.add(k.plate([(0, 0), (-.13, .012), (-.13, .075), (0, .085)][::-1], .008, .002), "team", tr(0, .285, .376) @ rot(y=90), flat=True)
    dock_crane(s)
    # Weed and barnacles, tires, the hull's own lit marks.
    for node, at, n, r in (("leg_l", (.10, -.62, .07), (1, 0, .6), .026), ("leg_r", (-.10, -.66, .06), (-1, 0, .5), .022), ("torso", (.24, .11, .255), (0, -.1, 1), .022), ("torso", (-.23, .30, .255), (0, 0, 1), .018), ("arm_l", (.10, -.42, .05), (1, 0, .4), .022)):
        bm, paint = sea.barnacle(r, 1.0, 5)
        sea.put(s, node, bm, paint, local=k.place(Vector(at), Vector(n)) @ rot(x=90), ink=False)
    for q in (-1, 1):
        s.on("torso").add(vm.torus(.066, .024, 12, 6), "20262C", tr(.402 * q, .30, .02) @ rot(z=90))
        s.on("torso").add(hb.rope([(.360 * q, .56, .02), (.405 * q, .46, .02), (.412 * q, .37, .02)], .010, 2), hb.WHITE and "C9A46A")
    bell(s, BRASS)


def dock_crane(s):
    t = s.on("torso")
    for x in (-.045, .045):
        for z in (-.375, -.285):
            t.add(k.bar(.018, .66, .018), "D0933A", tr(x, .62, z), flat=True)
    for i in range(5):
        y = .36 + .12 * i
        for z in (-.375, -.285):
            t.add(hb.pole((-.045, y, z), (.045, y + .10, z), .006, .006, 4), "D0933A")
    c = s.on("_crane")
    c.add(vm.lathe([(.075, 0), (.075, .025), (.050, .035)], 10), "3E4A54m")
    c.add(k.block(.110, .085, .110, .014), "E9E4D4", tr(0, .080, .020), flat=True)
    c.add(k.block(.080, .036, .012, .003), "FFC45Ag", tr(0, .092, .078), flat=True)
    c.add(hb.pole((0, .10, -.02), (0, .34, -.02), .013, .008, 5), "D0933A")
    # The jib over the ship, the short one behind with its weight, and the stays.
    for x in (-.026, .026):
        c.add(hb.pole((x, .150, .03), (0, .420, .36), .010, .007, 4), "D0933A")
        c.add(hb.pole((x, .140, -.04), (x * .6, .175, -.20), .010, .009, 4), "D0933A")
    for i in range(5):
        f = (i + .5) / 5
        w = .026 * (1 - f)
        c.add(k.bar(w * 2 + .010, .008, .008), "D0933A", tr(0, lerp(.150, .420, f), lerp(.03, .36, f)), flat=True)
    c.add(k.block(.070, .070, .055, .008), "3E4A54", tr(0, .150, -.165), flat=True)
    for z, y in ((.35, .413), (-.19, .176)):
        c.add(hb.pole((0, .335, -.02), (0, y, z), .0045, .0045, 3), "20262Cn")
    c.add(k.bar(.058, .012, .012), "team", tr(0, .345, -.02), flat=True)
    # A plank for the ship, on its way down.
    c.add(vm.tube([Vector((0, .415, .355)), Vector((0, .345, .355))], .0045, 3), "20262Cn")
    c.add(k.bar(.130, .012, .034), "9A7044", tr(0, .340, .355), flat=True)


# ------------------------------------------------------------------ 2, the steel whale

def steel(co):
    """Riveted plates: each its own blue, a dark seam between."""
    i, j = math.floor(co[2] / .125 + .25), math.floor(co[1] / .15)
    tone = hb.noise(i, j) * .30
    c = sea.blend(sea.rgb(NIGHT), sea.rgb(BLUE), .55 + tone)
    f = (co[2] / .125 + .25) % 1.0
    return sea.blend(c, sea.rgb("0E2A44"), 1 - smoothstep(.0, .12, min(f, 1 - f)))


def pleat(n, spread=1.0):
    """The throat's grooves: pale strips with a dark line between."""
    def paint(co):
        a = math.atan2(co[0], max(co[2], .001) + .25)
        f = abs(math.sin(a * n))
        return sea.blend(sea.rgb("6E8C98"), sea.rgb(PALE), smoothstep(.05, .5, f))
    return paint


def side_plates(rows, segs, front, back, cut):
    """A loft in two pieces: the belly in front of the angle `cut`, the back behind it."""
    out = []
    for a0, a1, n in ((-cut, cut, front), (cut, 360 - cut, back)):
        g = []
        for i in range(n + 1):
            a = math.radians(lerp(a0, a1, i / n))
            col = []
            for y, rx, rz, cz in rows:
                q = 2 / 2.4
                col.append(Vector((math.copysign(abs(math.sin(a)) ** q, math.sin(a)) * rx, y, math.copysign(abs(math.cos(a)) ** q, math.cos(a)) * rz + cz)))
            g.append(col)
        out.append(g)
    return out


BODY = [(.02, .250, .200, 0), (.10, .300, .245, 0), (.24, .335, .275, 0), (.42, .340, .280, -.005), (.58, .325, .265, -.010), (.70, .285, .235, -.015), (.80, .200, .180, -.020)]


def steel_whale(s):
    s.body(drop=list(range(81, 214)) + list(range(301, 338)) + list(range(343, 353)))
    t = s.on("torso")
    front, back = side_plates(BODY, 0, 26, 26, 62)
    # Throat grooves are real: every other column sinks.
    for i, col in enumerate(front):
        if i % 2:
            for p in col:
                p.x *= .972
                p.z *= .955
    out, inside = k.shell(front, .012)
    t.add(vm.merge(out, inside), lambda co: sea.blend(sea.rgb(PALE), sea.rgb("9FB9C4"), smoothstep(.6, .02, co[1]) * .5))
    for i in range(1, len(front) - 1, 2):
        t.add(vm.tube([p + Vector((0, 0, .004)) for p in front[i][1:]], .0055, 3), "4E7688n")
    out, inside = k.shell(back, .014)
    t.add(vm.merge(out, inside), steel)
    for col in (back[0], back[-1]):
        t.add(vm.tube([p * 1.01 for p in col], .013, 5), STEEL + "m")
    spots = []
    for i in range(3, 25, 3):
        for y in range(1, 6):
            p = back[i][y]
            spots.append((p * 1.012, (p.x, 0, p.z)))
    t.add(hb.rivets(spots, .011), "A8C0CCm")
    # Portholes lit in the team's color, on both sides and the back.
    for q in (-1, 1):
        for y, z in ((.46, .06), (.46, -.09), (.28, -.02)):
            m = k.place(Vector((.338 * q, y, z)), Vector((q, 0, z * .8)))
            t.add(vm.torus(.040, .011, 14, 5), BRASS + "m", m @ rot(x=90))
            t.add(vm.ellipsoid(.034, .034, .012, 12, 4), "team", m)
        t.add(k.block(.022, .30, .014, .003), "team", k.place(Vector((.205 * q, .42, -.268)), Vector((.5 * q, 0, -1))), flat=True)
    t.add(vm.moved(vm.torus(.318, .013, 34, 5), vm.scl(1, 1, .82)), "team", tr(0, .118, 0))
    # The fin on its back.
    t.add(k.plate([(.0, .0), (.17, .02), (.115, .085), (.085, .165), (.045, .110)], .034, .010), steel, tr(0, .52, -.235) @ rot(y=90) @ rot(z=-14), flat=True)
    head(s)
    fins(s)
    tail(s)
    # Its shoulders: round plates over the machine's arms.
    for arm, q in (("arm_l", 1), ("arm_r", -1)):
        p = s.on(arm)
        p.add(vm.ellipsoid(.128, .100, .128, 16, 8), steel, tr(.010 * q, .030, 0))
        p.add(vm.torus(.124, .012, 18, 5), STEEL + "m", tr(.010 * q, .012, 0))
        p.add(vm.torus(.120, .010, 18, 4), "team", tr(.010 * q, -.018, 0))
        p.add(hb.rivets([((.010 * q + math.sin(a) * .108, .078, math.cos(a) * .108), (math.sin(a), 1, math.cos(a))) for a in [math.pi * i / 4 for i in range(8)]], .010), "A8C0CCm")
    bell(s, BRASS)


UPPER = [(-.250, .110, .100, .020), (-.180, .215, .165, .030), (-.050, .268, .192, .045), (.110, .262, .160, .066), (.270, .222, .115, .078), (.400, .165, .076, .074), (.490, .100, .044, .062), (.535, .040, .018, .052)]


def upper(z):
    for a, b in zip(UPPER, UPPER[1:]):
        if a[0] <= z <= b[0]:
            f = (z - a[0]) / (b[0] - a[0])
            return [lerp(u, v, f) for u, v in zip(a, b)]
    return UPPER[-1]


def head(s):
    h = s.on("head")
    zs = sorted([r[0] for r in UPPER] + [-.12, .03, .19, .34])
    h.add(hb.hull_loft([(z, upper(z)[1], upper(z)[2], 2.3, 0, upper(z)[3]) for z in zs], 26), lambda co: sea.blend(steel(co), sea.rgb("9FB9C4"), .75 * smoothstep(.0, -.09, co[1])))
    # A ridge along the snout, the seams' rivets, the blowhole as a brass funnel.
    ridge = [Vector((0, upper(z)[3] + upper(z)[2] + .004, z)) for z in (.02, .12, .22, .32, .42, .50)]
    h.add(vm.tube(ridge, .016, 6, [.010, .018, .018, .016, .012, .006]), STEEL + "m")
    spots = []
    for z in (-.10, .03, .155, .28, .40):
        _, rx, ry, cy = upper(z)
        for a in (-62, -38, -14, 14, 38, 62):
            d = Vector((math.sin(math.radians(a)), math.cos(math.radians(a)), 0))
            spots.append(((d.x * rx * 1.02, cy + d.y * ry * 1.04, z), d))
    h.add(hb.rivets(spots, .0105), "A8C0CCm")
    h.add(vm.lathe([(.060, 0), (.052, .040), (.066, .078), (.058, .080), (.040, .050), (.0, .046)], 12), BRASS + "m", tr(0, .226, -.075) @ rot(x=-10))
    h.add(vm.torus(.062, .008, 14, 4), "team", tr(0, .262, -.081) @ rot(x=-10))
    # The eyes are the cab's windows now.
    for q in (-1, 1):
        m = k.place(Vector((.262 * q, .030, .085)), Vector((q, .10, .42)))
        h.add(vm.torus(.052, .014, 16, 5), BRASS + "m", m @ rot(x=90))
        h.add(vm.ellipsoid(.046, .040, .016, 14, 5), "var:_cockpit_mat", m)
        h.add(vm.ellipsoid(.016, .026, .010, 8, 4), "0B1822", m @ tr(0, 0, .012))
        h.add(k.plate([(-.075, 0), (.070, 0), (.045, .030), (-.050, .034)], .028, .006), STEEL + "m", m @ tr(0, .046, .004) @ rot(z=-10 * q), flat=True)
    # Baleen along the upper jaw.
    parts = []
    for i in range(25):
        a = math.radians(lerp(-100, 100, i / 24))
        z = .10 + math.cos(a) * .335
        _, rx, ry, cy = upper(max(min(z, .50), -.2))
        x = math.sin(a) * .222 if abs(math.degrees(a)) < 80 else math.copysign(.226, a)
        parts.append(vm.moved(k.bar(.020, .100, .008), tr(x * .93, cy - ry * .55 - .035, z) @ rot(y=math.degrees(a) + 90)))
    h.add(vm.merge(*parts), hb.fade("B89A5E", "F6E9C2", -.10, .02))
    j = s.on("_jaw")
    rows = [(-.13, .150, .050, -.050), (-.04, .245, .090, -.052), (.12, .262, .098, -.052), (.28, .232, .084, -.046), (.42, .165, .058, -.036), (.52, .080, .030, -.022), (.552, .030, .012, -.014)]
    bm = hb.hull_loft([(z, rx, ry, 2.2, 0, cy) for z, rx, ry, cy in rows], 30)
    vm.deform(bm, lambda co: Vector((co.x, min(co.y, .006), co.z)))
    j.add(bm, lambda co: sea.blend(sea.rgb(PALE), sea.rgb("4E7688"), .85 * (1 - smoothstep(.10, .55, abs(math.sin(co[0] * 62)))) * smoothstep(-.03, -.07, co[1])))
    rim = [Vector((math.sin(math.radians(a)) * .256, .006, .10 + math.cos(math.radians(a)) * .44)) for a in range(-100, 101, 14)]
    j.add(vm.tube(rim, .015, 5), steel)
    for q in (-1, 1):
        j.add(vm.moved(vm.cylinder(.050, .050, .040, 12), tr(.250 * q, .0, .0) @ rot(z=90)), BRASS + "m")


def fins(s):
    for node, q in (("_fin_l", 1), ("_fin_r", -1)):
        p = s.on(node)
        o = [(0, .055), (.045, .070), (.075, -.05), (.070, -.20), (.035, -.335), (.000, -.375), (-.020, -.330), (-.035, -.18), (-.050, -.03)]
        m = tr(.012 * q, .0, -.02) @ rot(z=13 * q) @ rot(y=90)
        p.add(k.plate(o[::-1], .026, .009), lambda co: sea.blend(steel((co[0], co[1], co[1])), sea.rgb(PALE), smoothstep(-.24, -.36, co[1])), m, flat=True)
        p.add(vm.ellipsoid(.040, .055, .055, 10, 6), STEEL + "m", tr(0, .015, -.02))
        for y in (-.05, -.15, -.25):
            p.add(hb.rivets([((.028 * q + .010 * q, y, z), (q, 0, 0)) for z in (-.045, .005)], .009), "A8C0CCm", rot(z=13 * q) @ tr(-.012 * q, 0, 0))


def tail(s):
    segs = ((("_tail"), ((0, -.03, .06), (0, .06, -.10), (0, .20, -.185), (0, .30, -.215)), (.150, .135, .112, .098)),
            (("_tail_b"), ((0, 0, 0), (0, .14, -.03), (0, .28, -.040), (0, .40, -.020)), (.098, .080, .060, .046)))
    for node, pts, r in segs:
        p = s.on(node)
        line = sea.smooth([Vector(v) for v in pts], 3)
        n = len(line) - 1
        rad = [sea_lerp(r, i / n) for i in range(n + 1)]
        bm = vm.tube(line, .1, 16, rad)
        p.add(bm, lambda co: sea.blend(steel((co[0], co[2], co[1])), sea.rgb(PALE), .85 * smoothstep(.45, .9, (co[2] + .10) / .12) if node == "_tail_b" and co[2] > .02 else 0))
        for i in (1, n - 1):
            d = (line[min(i + 1, n)] - line[i - 1]).normalized()
            q = Vector((0, 1, 0)).rotation_difference(d).to_matrix().to_4x4()
            p.add(vm.torus(rad[i] + .003, .010, 16, 4), STEEL + "m" if i == 1 else "team", tr(*line[i]) @ q)
    c = s.on("_tail_c")
    for q in (-1, 1):
        o = [(0, -.03), (.045, -.010), (.16, .055), (.285, .070), (.390, .030), (.330, .125), (.205, .180), (.095, .170), (0, .110)]
        o = [(x * q, y) for x, y in o]
        c.add(k.plate(o if q > 0 else o[::-1], .036, .012), lambda co: sea.blend(steel((co[2], co[1], abs(co[0]) * .9)), sea.rgb("0E2A44"), .5 * smoothstep(.12, .18, co[1])), rot(x=-16), flat=True)
        c.add(hb.rivets([((x * q, y, .020), (0, 0, 1)) for x, y in ((.09, .06), (.17, .10), (.25, .11))] + [((x * q, y, -.020), (0, 0, -1)) for x, y in ((.09, .06), (.17, .10), (.25, .11))], .010), "A8C0CCm", rot(x=-16))
    c.add(vm.ellipsoid(.050, .060, .046, 10, 6), steel, tr(0, .02, 0))


def sea_lerp(v, t):
    f = t * (len(v) - 1)
    i = min(int(f), len(v) - 2)
    return lerp(v[i], v[i + 1], f - i)


# ------------------------------------------------------------------ 3, the free whale

def free_whale(s):
    nacre = lambda co: sea.blend(sea.blend(sea.rgb(PEARL), sea.rgb("C8E6F2"), .5 + .5 * math.sin(co[1] * 9 + co[0] * 6)), sea.rgb("F6DDEB"), .35 + .35 * math.sin(co[2] * 11 - co[1] * 7))

    def change(p):
        if isinstance(p["role"], str) and p["role"].startswith("hull"):
            hb.repaint(nacre)(p)
    s.body(drop=[87, 88, 100, 101, 109, 110, 122, 123] + list(range(94, 100)) + list(range(116, 122)) + list(range(124, 131)) + list(range(132, 180)) + list(range(319, 334)) + list(range(343, 353)), change=change)
    t = s.on("torso")
    # Columns with gold shells for capitals.
    for x in (-.34, .34):
        for z in (-.24, .24):
            t.add(vm.lathe([(.052, .72), (.074, .765), (.078, .790), (.050, .800), (.030, .850), (.0, .880)], 10), GOLD + "m", tr(x, 0, z))
    # The hull behind, and water running down inside the frame, front and back.
    t.add(vm.loft([(.05, .270, .195, 4), (.09, .290, .205, 4), (.66, .290, .205, 4), (.74, .220, .170, 3)], 20, cap0=.1, cap1=.2), nacre)
    for q in (-1, 1):
        t.add(k.block(.50, .50, .014, .004), lambda co: sea.blend(sea.rgb("1C6FA8"), sea.rgb("8FF0F6"), smoothstep(-.22, .24, co[1])), tr(0, .345, .214 * q), flat=True)
        t.add(k.block(.52, .50, .010, .003), WATER + "a", tr(0, .345, .246 * q), flat=True)
        for i in range(6):
            x = lerp(-.21, .21, i / 5)
            t.add(vm.tube([Vector((x + .018 * math.sin(j * 1.7 + i), lerp(.58, .12, j / 5), .256 * q)) for j in range(6)], .0065, 4), "E8FCFFn")
        for y in (.610, .090):
            t.add(k.bar(.60, .036, .040), GOLD + "m", tr(0, y, .250 * q), flat=True)
        t.add(k.bar(.50, .014, .016), "team", tr(0, .640, .250 * q), flat=True)
    # The works' badge on the front: a gold whale's tail in a ring.
    m = tr(0, .350, .262)
    t.add(vm.torus(.150, .016, 24, 5), GOLD + "m", m @ rot(x=90))
    t.add(vm.torus(.124, .009, 24, 4), "team", m @ rot(x=90))
    for q in (-1, 1):
        o = [(0, -.085), (.022, -.080), (.026, -.010), (.050, .022), (.098, .040), (.080, .066), (.036, .066), (0, .036)]
        o = [(x * q, y) for x, y in o]
        t.add(k.plate(o if q > 0 else o[::-1], .026, .006), GOLD + "m", m, flat=True)
    for q in (-1, 1):
        t.add(k.block(.012, .42, .34, .004), WATER + "a", tr(.352 * q, .35, 0), flat=True)
        t.add(vm.torus(.085, .012, 20, 5), GOLD + "m", tr(.362 * q, .35, 0) @ rot(z=90))
        t.add(vm.torus(.060, .012, 18, 4), "team", tr(.364 * q, .35, 0) @ rot(z=90))
    basin(s)
    # Gold scallops on the shoulders.
    for arm, q in (("arm_l", 1), ("arm_r", -1)):
        bm, paint = sea.scallop(.235, 9, 62, .16, (GOLD, "FFF4D8"), 3, .012, .045)
        sea.put(s, arm, bm, paint, local=tr(.075 * q, -.075, 0) @ rot(z=-28 * q) @ rot(y=90 * q), metal=False)
        s.on(arm).add(vm.ellipsoid(.100, .080, .100, 12, 7), nacre, tr(.010 * q, .030, 0))
        s.on(arm).add(vm.torus(.108, .010, 18, 4), "team", tr(.010 * q, -.020, 0))
    ring(s)
    whale(s)
    bell(s, GOLD)


def basin(s):
    """The dock's basin, open and full to the brim, over the cab."""
    p = s.on("_ship")
    m = vm.scl(1, 1, 1.18)
    p.add(vm.moved(vm.lathe([(.150, -.075), (.140, -.045), (.150, -.020), (.205, .050), (.232, .115), (.245, .128), (.232, .138), (.214, .128), (.206, .112)], 20), m), lambda co: sea.blend(sea.rgb(PEARL), sea.rgb("BFE4F2"), smoothstep(.10, -.02, co[1])))
    p.add(vm.moved(vm.torus(.236, .012, 22, 5), m), GOLD + "m", tr(0, .134, 0))
    p.add(vm.moved(vm.torus(.226, .009, 22, 4), m), "team", tr(0, .088, 0))
    p.add(vm.moved(vm.ellipsoid(.212, .030, .212, 18, 4), m), lambda co: sea.blend(sea.rgb("C8FBFF"), sea.rgb("3FC4DC"), smoothstep(.20, .06, math.hypot(co[0], co[2]))), tr(0, .112, 0))
    # Two lazy waves curl over the brim.
    for i in range(6):
        a = math.radians(60 * i + 20)
        d = Vector((math.sin(a), 0, math.cos(a) * 1.18))
        side = Vector((math.cos(a), 0, -math.sin(a) * 1.18))
        pts = [d * .215 + Vector((0, .115, 0)), d * .245 + side * .02 + Vector((0, .165, 0)), d * .285 + side * .045 + Vector((0, .150, 0)), d * .290 + side * .060 + Vector((0, .100, 0))]
        p.add(vm.tube(sea.smooth(pts, 2), .02, 6, [.026, .025, .022, .018, .014, .009, .004]), "BFF4FAa")


def ring(s):
    """A ribbon of sea water round the dock, in the model's own space."""
    p = s.on("_ring")
    n = 44
    for r0, r1, y, c in ((.745, .845, .0, WATER + "a"),):
        g = []
        for i in range(n + 1):
            a = 2 * math.pi * i / n
            wave = .022 * math.sin(a * 5) + .012 * math.sin(a * 11 + 1)
            col = []
            for j, (r, dy) in enumerate(((r0, -.012), (.795, .012), (r1, -.012), (.795, -.034))):
                col.append(Vector((math.sin(a) * (r + wave * .5), y + dy + wave, math.cos(a) * (r + wave * .5))))
            g.append(col)
        out, _ = k.shell(g, .004)
        p.add(out, c)
    for r, dy, th in ((.852, -.008, .0055), (.738, -.008, .0045)):
        p.add(k.sweep([Vector((math.sin(a) * r, dy + .022 * math.sin(a * 5) + .012 * math.sin(a * 11 + 1), math.cos(a) * r)) for a in [2 * math.pi * i / n for i in range(n)]], (0, 1, 0), k.ring_pts(th, th, 4), close=True), "E8FCFFn")
    for i in range(14):
        a = 2 * math.pi * hb.noise(i, 1)
        r = lerp(.70, .90, hb.noise(i, 2))
        z = lerp(.008, .020, hb.noise(i, 3))
        p.add(vm.ellipsoid(z, z, z, 6, 4), "BFF4FAa", tr(math.sin(a) * r, .045 + .06 * hb.noise(i, 4), math.cos(a) * r))


def hide(co):
    """Night blue back with stars in it, a glowing pale belly."""
    c = sea.blend(sea.rgb("2E8FD0"), sea.rgb("14407E"), smoothstep(-.02, .06, co[1]))
    return sea.blend(sea.rgb("DDF8FF"), c, smoothstep(-.050, -.018, co[1]))


def whale(s):
    p = s.on("_whale")
    rows = [(-.180, .044, .046, .0), (-.110, .072, .074, .002), (-.02, .094, .094, .004), (.08, .100, .098, .002), (.17, .086, .080, -.002), (.24, .056, .050, -.008), (.285, .020, .018, -.012)]
    p.add(hb.hull_loft([(z, rx, ry, 2.1, 0, cy) for z, rx, ry, cy in rows], 18), hide)
    for x in (-.045, -.022, 0, .022, .045):
        p.add(vm.tube([Vector((x, -.012 - .078 * (1 - (x / .12) ** 2), .19)), Vector((x, -.012 - .088 * (1 - (x / .12) ** 2), .10)), Vector((x, -.008 - .084 * (1 - (x / .12) ** 2), .0))], .0035, 3), "5FB8DCn")
    for i in range(22):
        a = math.radians(lerp(-80, 80, hb.noise(i, 5)))
        z = lerp(-.14, .20, hb.noise(i, 6))
        rx = sea_lerp([r[1] for r in rows], (z + .18) / .465)
        r = lerp(.004, .009, hb.noise(i, 7))
        p.add(vm.ellipsoid(r, r, r, 5, 3), "BFF4FFg", tr(math.sin(a) * rx * 1.0, math.cos(a) * rx * 1.0, z))
    for q in (-1, 1):
        p.add(vm.ellipsoid(.010, .010, .010, 8, 5), "BFF4FFg", tr(.088 * q, -.012, .165))
        p.add(vm.ellipsoid(.007, .007, .005, 6, 4), "0B1822", tr(.095 * q, -.012, .170))
    p.add(k.plate([(0, 0), (.060, .002), (.018, .045), (.004, .040)], .012, .003), "1F5FA4", tr(0, .080, -.060) @ rot(y=90), flat=True)
    t = s.on("_whale_tail")
    t.add(hb.hull_loft([(-.20, .014, .018, 2), (-.10, .028, .030, 2), (.0, .046, .048, 2)], 14), hide)
    t.add(vm.torus(.034, .0055, 14, 4), "team", tr(0, 0, -.075) @ rot(x=90))
    f = s.on("_whale_fluke")
    for q in (-1, 1):
        o = [(0, .02), (.03, .012), (.10, -.030), (.155, -.085), (.095, -.080), (.045, -.070), (0, -.050)]
        o = [(x * q, y) for x, y in o]
        f.add(k.plate(o[::-1] if q > 0 else o, .014, .004), "2E8FD0", rot(x=90), flat=True)
    for node, q in (("_whale_fin_l", 1), ("_whale_fin_r", -1)):
        o = [(0, .030), (.05, .022), (.125, -.030), (.185, -.095), (.120, -.075), (.05, -.040), (0, -.030)]
        o = [(x * q, y) for x, y in o]
        s.on(node).add(k.plate(o[::-1] if q > 0 else o, .014, .004), hb.fade("DDF8FF", "2E8FD0", -.10, .0, 1), rot(z=-18 * q) @ rot(x=90), flat=True)


def build(b, form=1):
    s = Skin(b, __file__, form)
    (old_dock, steel_whale, free_whale)[form - 1](s)
