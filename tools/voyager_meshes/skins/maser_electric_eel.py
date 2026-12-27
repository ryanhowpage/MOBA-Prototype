"""Electric Eel (Deep Space): Maser.

A sleek moray swallows the sealed helmet: a long upper jaw over the visor, a
lower one on its own pivot, small needle teeth, and the slit alight inside. The
suit is a wet, dark olive skin with a yellow line down its belly; a soft fin
runs down the back over three pivots and a long tail over five. The fork is a
second eel, held by its body, with a row of sparks between its jaws.
"""

import math

import numpy as np
import vm
from skinkit import Skin
from vm import Vector, lerp, rot, scl, smoothstep, tr
from voyagers import maser as base
from voyagers import o6kit as k

from skins import _sea_life as sea
from skins._wingman_kit import loaf

DARK, SKIN, SKIN_HI = "22271A", "434B2B", "7A7F45"
YELLOW, CREAM, EDGE = "F0C44A", "F8E9B4", "B98A2C"
SPARK, INSIDE, TOOTH = "FFF0B0", "7A4A3C", "FFF6DC"
GUM = "3A2018"


def mottled(co, front, up=0.0):
    """The eel's markings: `front` 0 on the back to 1 on the belly."""
    x, y, z = co
    n = math.sin(x * 61 + 2.1 * math.sin(y * 37)) * math.sin(y * 47 + 1.7 * math.sin(z * 41)) + .5 * math.sin(z * 71 + x * 29)
    c = sea.blend(sea.rgb(DARK), sea.rgb(SKIN), .75 + .25 * up)
    c = sea.blend(c, sea.rgb(SKIN_HI), .55 * smoothstep(.45, 1.0, n))
    c = sea.blend(c, sea.rgb(YELLOW), smoothstep(.70, .86, front))
    return sea.blend(c, sea.rgb(CREAM), .75 * smoothstep(.90, 1.0, front))


def suit(p):
    """The slim suit becomes skin: a yellow belly in front, dark elsewhere."""
    by, node = p["by"], p["node"]
    if p["role"].startswith("hull"):
        place = p["local"]
        p["role"] = "rgb:FFFFFF" + ("+ink" if "+ink" in p["role"] else "")
        if node in ("torso", "hips"):
            def paint(co, m=place):
                q = m @ co
                return mottled(q, smoothstep(.0, .10, q.z) * smoothstep(.125, .060, abs(q.x)))
        else:
            side = 1 if node.endswith("_l") else -1

            def paint(co, m=place):
                q = m @ co
                inward = -q.x * side / .075 if node.startswith("leg") else q.z / .058
                return mottled(q, smoothstep(.35, 1.1, inward) * .88)
        p["color"] = paint
        return None
    if "boot" in by and p["role"].startswith("paint2"):
        p["role"] = "rgb:FFFFFF+ink"
        p["color"] = lambda co: mottled(co, 0, 1)
    return None


# ------------------------------------------------------------------ the mask

# Down the middle of the eel's head, back to front: height of its axis, half width, how far it goes up and down.
HEAD = [(-.215, .105, .030, .040, .035), (-.185, .112, .085, .090, .070), (-.125, .130, .126, .138, .120), (-.050, .145, .145, .162, .155),
        (.040, .150, .146, .162, .160), (.110, .152, .132, .140, .135), (.170, .152, .108, .108, .092), (.235, .148, .086, .080, .062),
        (.305, .142, .069, .060, .044), (.370, .136, .055, .046, .033), (.420, .131, .040, .034, .024), (.446, .128, .016, .015, .012)]


def head_at(z):
    return [float(np.interp(z, [r[0] for r in HEAD], [r[i] for r in HEAD])) for i in range(1, 5)]


def ring(z, a, lift=0.0):
    """A point of the head at depth z; a in degrees, 0 at the right side, 90 on top."""
    y, w, up, down = head_at(z)
    c, s = math.cos(math.radians(a)), math.sin(math.radians(a))
    return Vector(((w + lift) * math.copysign(abs(c) ** .92, c), y + ((up if s > 0 else down) + lift) * s, z))


GAPE = .10    # the depth where the mouth's corners are


def face(s):
    p = s.on("head")

    def tint(co):
        x, y, z = co
        h = head_at(z)
        low = smoothstep(h[0] - .02, h[0] - h[3] * .85, y)
        return mottled(co, low * .95, smoothstep(.0, .3, z))
    zs = [r for r in np.linspace(-.215, .10, 11)]
    # The hood: closed all round behind the mouth.
    p.add(*loaf([[ring(z, a) for a in range(0, 360, 15)] for z in zs], tint))
    # The upper jaw: a bow from corner to corner with a palate under it.
    jz = [.10, .135, .17, .205, .24, .275, .31, .345, .38, .41, .432, .446]
    cols = []
    for z in jz:
        y, w, up, _ = head_at(z)
        top = [ring(z, a) + Vector((0, .030 * smoothstep(.10, .24, z) + .012, 0)) for a in range(0, 181, 15)]
        lip = y + .030 * smoothstep(.10, .24, z) + .004
        inner = [Vector((x * w * .80, lip + .020 * (1 - x * x), z - .004)) for x in (-1, -.5, 0, .5, 1)]
        cols.append(top + inner)
    p.add(*loaf(cols, lambda co: sea.rgb(INSIDE) if inside(co, 1) else tint(co)))
    # Brow ridges, eyes well forward on the snout, small nose tubes.
    for q in (-1, 1):
        e = ring(.205, 90 - 50 * q) + Vector((0, .038, 0))
        n = Vector((q * .80, .50, .28)).normalized()
        m = k.place(e, n)
        p.add(vm.ellipsoid(.040, .036, .026, 12, 7), lambda co: sea.rgb(SKIN_HI), m)
        p.add(vm.ellipsoid(.031, .031, .018, 14, 6), "FFE9A0b", m @ tr(0, 0, .015))
        p.add(vm.ellipsoid(.020, .021, .010, 10, 5), "0B0B08n", m @ tr(0, 0, .026))
        p.add(vm.ellipsoid(.005, .005, .003, 6, 3), "FFFFFFg", m @ tr(.006, .008, .037))
        t = ring(.405, 90 - 42 * q) + Vector((0, .036, 0))
        p.add(vm.tube([t, t + Vector((.010 * q, .018, .012)), t + Vector((.016 * q, .030, .026))], .008, 6, [.010, .008, .0075]), YELLOW)
        # Gill slits behind the cheek, a lateral line in the team's light.
        for i in range(3):
            g = [ring(-.115 - .032 * i, 90 - (90 + a) * q, .003) for a in (-16, -2, 14, 28)]
            p.add(vm.tube(g, .006, 5, [.002, .007, .007, .002]), "0A0B07n")
        line = [ring(z, 90 - (74 + 6 * math.sin(i * 1.3)) * q, .006) for i, z in enumerate(np.linspace(-.085, .085, 6))]
        p.add(vm.tube(line, .012, 6, [.006, .012, .013, .013, .012, .006]), "team")
    # The back fin starts on the crown.
    rays = [((0, ring(z, 90).y - .012, z), (0, ring(z, 90).y + r, z - r * .9 - .01)) for z, r in ((.13, .008), (.08, .045), (.02, .070), (-.05, .085), (-.12, .088), (-.17, .075), (-.205, .050))]
    bm, tone = sea.fin(rays, (SKIN, SKIN_HI, YELLOW), thick=.010, scallop=.13, nv=4, spine=DARK, sub=3)
    p.add(bm, tone)
    teeth(p, 1)
    j = s.on("_jaw", like="head")
    low = []
    for z in jz[:-1]:
        y, w, _, down = head_at(z)
        drop = -.012 - 0.028 * smoothstep(.10, .40, z)
        under = [ring(z, a) + Vector((0, drop, 0)) for a in range(180, 361, 15)]
        lip = y + drop - .002
        inner = [Vector((x * w * .80, lip - .016 * (1 - x * x), z)) for x in (1, .5, 0, -.5, -1)]
        low.append(under + inner)
    j.add(*loaf(low, lambda co: sea.rgb(INSIDE) if inside(co, -1) else mottled(co, .62 + .38 * smoothstep(head_at(co[2])[0] - .03, head_at(co[2])[0] - .09, co[1]))))
    teeth(j, -1)
    # The throat behind the jaws, dark, so the slit's light stands out.
    p.add(vm.ellipsoid(.128, .112, .030, 16, 8), "0C0B08n", tr(0, .152, .098))
    p.add(vm.moved(vm.torus(.108, .012, 20, 5), rot(x=90)), GUM, tr(0, .152, .112) @ scl(1.16, 1, 1))
    slit = [Vector((0, y, .126 + .012 * (1 - ((y - .152) / .09) ** 2))) for y in np.linspace(.072, .232, 7)]
    p.add(vm.tube(slit, .013, 6, [.003, .010, .014, .015, .014, .010, .003]), "var:_slit_mat")


def inside(co, side):
    """Whether a point of a jaw is the lining of the mouth."""
    y, w, _, _ = head_at(co[2])
    edge = (y + .030 * smoothstep(.10, .24, co[2]) + .004) if side > 0 else (y - .012 - 0.028 * smoothstep(.10, .40, co[2]) - .002)
    return abs(co[0]) <= w * .81 and (edge - .001 <= co[1] <= edge + .021 if side > 0 else edge - .017 <= co[1] <= edge + .001)


def teeth(pen, side):
    for q in (-1, 1):
        for i, z in enumerate(np.linspace(.165, .425, 7)):
            y, w, _, _ = head_at(z)
            r = lerp(.018, .027, (i % 3) / 2) * (1.2 if i > 4 else 1)
            base_y = y + .030 * smoothstep(.10, .24, z) + .012 if side > 0 else y - .012 - 0.028 * smoothstep(.10, .40, z) - .008
            at = Vector((q * w * .86, base_y, z + (.017 if side < 0 else 0)))
            pen.add(vm.tube([at, at + Vector((-.002 * q, -side * r * .6, -.003)), at + Vector((-.007 * q, -side * r, -.012))], .007, 5, [.0075, .0055, .0008]), TOOTH + "n")


# ------------------------------------------------------------------ fin, tail, body

def back_fin(s):
    b = s.b
    bones = [b.bone("_fin[%d]" % i) for i in range(3)]
    torso = b.bone("torso")
    spine = [(.70, -.085, .02), (.655, -.108, .105), (.60, -.122, .165), (.545, -.124, .195), (.49, -.122, .205), (.435, -.118, .205), (.38, -.112, .200), (.325, -.108, .190),
             (.27, -.106, .175), (.215, -.108, .155), (.16, -.112, .125), (.11, -.114, .08), (.07, -.116, .03)]
    rays = [((0, y, z), (0, y + .010 + .35 * r * (.3 if y > .4 else -.2), z - r)) for y, z, r in spine]
    bm, paint = sea.fin(rays, (SKIN, SKIN_HI, YELLOW), thick=.010, ridge=.006, scallop=.13, nv=5, spine=DARK, sub=3, ruffle=.020)

    def rule(co):
        t = smoothstep(-.120, -.165, co[2])
        a, c = smoothstep(.50, .42, co[1]), smoothstep(.34, .26, co[1])
        w = {torso: 1 - t, bones[0]: t * (1 - a), bones[1]: t * a * (1 - c), bones[2]: t * a * c}
        return {q: v for q, v in w.items() if v > .001}
    s.on("torso", rule).add(bm, paint)
    # Two beads of the team's light on each side of the spine: seen from behind.
    p = s.on("torso")
    for q in (-1, 1):
        line = [base.BODY.around(180 - 26 * q, y, .004)[0] for y in np.linspace(.60, .30, 7)]
        p.add(vm.tube(line, .012, 6, [.004, .012, .013, .013, .013, .012, .004]), "team")


TAIL = [Vector((0, 1.02, -.02)), Vector((0, 1.0, -.12)), Vector((0, .80, -.34)), Vector((0, .55, -.52)), Vector((0, .32, -.70)), Vector((0, .24, -.94)), Vector((0, .36, -1.16))]


def tail(s):
    b = s.b
    line = sea.smooth(TAIL, 4)
    n = len(line) - 1
    rad = [float(np.interp(i / n, [0, .12, .3, .55, .8, 1], [.072, .080, .072, .056, .036, .010])) for i in range(n + 1)]
    bones = [b.bone("hips")] + [b.bone("_tail[%d]" % i) for i in range(5)]
    root = b.mat("hips")
    joints = [4 * (i + 1) for i in range(5)]    # line index of each joint

    def along(p):
        """Where a point is along the tail, in steps of the line."""
        i = min(range(n), key=lambda i: near(p, line[i], line[i + 1])[0])
        return i + near(p, line[i], line[i + 1])[1]

    def rule(co):
        t = along(root @ co)
        g = [smoothstep(j - .9, j + .9, t) for j in joints] + [0]
        w = [1 - g[0]] + [g[i] - g[i + 1] for i in range(5)]
        return {q: v for q, v in zip(bones, w) if v > .001}
    pen = s.on("hips", rule, like="root")
    ways = [(line[min(i + 1, n)] - line[max(i - 1, 0)]).normalized() for i in range(n + 1)]
    ups = [Vector((1, 0, 0)).cross(d).normalized() for d in ways]    # toward the back's side

    def paint(co):
        i = min(range(n + 1), key=lambda i: (line[i] - co).length_squared)
        return mottled(co, smoothstep(-.1, 1.0, (co - line[i]).normalized().dot(-ups[i])) * .95, .4)
    cols = []
    for i, c in enumerate(line):
        r = rad[i]
        cols.append([c + Vector((1, 0, 0)) * math.cos(a) * r * .86 + ups[i] * math.sin(a) * r * 1.1 for a in np.linspace(0, 2 * math.pi, 11)[:-1]])
    pen.add(*loaf(cols, paint))
    # A fin above and below, one skin along the whole length, wide at the end.
    for side, wide in ((1, .085), (-1, .060)):
        rays = []
        for i in range(2 if side > 0 else 7, n + 1, 2):
            t = i / n
            reach = wide * (smoothstep(0, .35, t) * .75 + .5 * smoothstep(.6, .9, t)) * (1 if i < n else .7)
            a = line[i] + ups[i] * side * rad[i] * .95
            rays.append((a, a + ups[i] * side * reach + ways[i] * reach * .7))
        bm, tone = sea.fin(rays, (SKIN, SKIN_HI, YELLOW), thick=.009, scallop=.10, nv=3, spine=DARK, sub=2, ruffle=.008)
        pen.add(bm, tone)
    # The lateral line: team light down both sides.
    for q in (-1, 1):
        for i0, i1 in ((3, 8), (9, 14), (15, 20)):
            pts = [line[i] + Vector((q * rad[i] * .87, 0, 0)) for i in range(i0, i1 + 1)]
            m = len(pts) - 1
            pen.add(vm.tube(pts, .010, 5, [.003] + [lerp(.013, .008, i0 / n)] * (m - 1) + [.003]), "team")
    pen.add(vm.ellipsoid(.018, .018, .026, 8, 5), SPARK + "g", tr(*(line[-1] + ways[-1] * .010)))


def near(p, a, c):
    d = c - a
    t = max(0, min(1, (p - a).dot(d) / d.length_squared))
    return (a + d * t - p).length, t


def trunk(s):
    """What the suit wears: the light organ on the chest, small side fins."""
    p = s.on("torso")
    q, n = base.BODY.around(0, .545, .004)
    m = k.place(q, n) @ rot(x=90)
    p.add(vm.lathe([(.062, -.010), (.066, .008), (.054, .018), (.044, .012)], 18, cap1=False), EDGE, m)
    p.add(vm.lathe([(.046, .004), (.040, .016), (.022, .022), (.001, .023)], 16), "team", m)
    for i, (y, r) in enumerate(((.440, .026), (.385, .021), (.337, .016))):
        q, n = base.BODY.around(0, y, .002)
        p.add(vm.ellipsoid(r, r * .8, .012, 12, 5), "team", k.place(q, n))
    # A collar of frilled fin under the mask, and a belt of the same skin.
    rays = []
    for i in range(15):
        a = math.radians(-150 + 300 * i / 14)
        rays.append(((math.sin(a) * .112, .672, math.cos(a) * .100), (math.sin(a) * .205, .628, math.cos(a) * .172)))
    bm, tone = sea.fin(rays, (SKIN, SKIN_HI, YELLOW), thick=.010, scallop=.16, nv=4, spine=DARK, sub=3)
    p.add(bm, tone)
    waist = vm.split(s.b.bone("torso"), s.b.bone("hips"), .15, .15)
    w = s.on("torso", waist)
    w.add(vm.band(.150, .196, .148, .111, 2.4, .018, 20), GUM)
    for q in (-1, 1):
        for a0, a1 in ((14, 62), (72, 120), (130, 172)):
            line = [base.BODY.around(q * a, .172, .022)[0] for a in np.linspace(a0, a1, 6)]
            w.add(vm.tube(line, .013, 6), "team")
        # A side fin on each hip, laid back.
        at = base.BODY.around(q * 92, .090, .014)[0]
        bm, tone = sea.fin(sea.fan(at, (q * .55, -.62, -.50), (0, .35, -1), lambda u: .175 - .05 * abs(u), 44, 6, base=.045), (SKIN, SKIN_HI, YELLOW), thick=.009, scallop=.12, nv=4, spine=DARK, sub=2)
        w.add(bm, tone)
    p.add(vm.ellipsoid(.030, .024, .014, 12, 5), "FFE9A0b", k.place(*base.BODY.around(0, .173, .016)))


def limbs(s):
    for n, q in (("l", 1), ("r", -1)):
        up = s.on("_up_" + n)
        up.add(vm.ellipsoid(.082, .076, .082, 16, 9), lambda co: mottled(co, 0, 1), tr(.006 * q, .016, 0))
        line = [Vector((math.sin(a) * .078 * q + .004 * q, .020 + .012 * math.cos(a), math.cos(a) * .080)) for a in np.linspace(.35, 2.7, 8)]
        up.add(vm.tube(line, .011, 6, [.004] + [.0115] * 6 + [.004]), "team")
        fo = s.on("_fore_" + n, like="_up_" + n)
        # A fin along the outside of the forearm, and a cuff.
        rays = [((.048 * q, y, -.010), (.048 * q + r * q * .75, y + .030, -.010 - r * .65)) for y, r in ((-.350, .020), (-.385, .075), (-.425, .095), (-.465, .085), (-.505, .055), (-.530, .015))]
        bm, tone = sea.fin(rays, (SKIN, SKIN_HI, YELLOW), thick=.009, scallop=.12, nv=4, spine=DARK, sub=2)
        fo.add(bm, tone)
        fo.add(vm.torus(.050, .009, 14, 5), EDGE, tr(0, -.520, 0) @ scl(1, 1, 1.04))
        leg = s.on("leg_" + n)
        rays = [((q * .020, y, -.055), (q * .045, y + .035, -.055 - r)) for y, r in ((-.600, .020), (-.640, .070), (-.690, .092), (-.745, .085), (-.800, .055), (-.840, .015))]
        bm, tone = sea.fin(rays, (SKIN, SKIN_HI, YELLOW), thick=.009, scallop=.12, nv=4, spine=DARK, sub=2)
        leg.add(bm, tone)
        leg.add(vm.torus(.070, .010, 16, 5), EDGE, tr(0, -.588, 0) @ scl(1, 1, 1.04))
        leg.add(vm.ellipsoid(.046, .060, .026, 12, 7), YELLOW, tr(0, -.470, .050))
        # Webbed toes over the boot.
        for x in (-.034, 0, .034):
            leg.add(vm.tube([(x * .7, -.905, .095), (x, -.925, .150), (x * 1.15, -.955, .182)], .016, 6, [.012, .016, .008]), YELLOW)


# ------------------------------------------------------------------ the fork

def fork(s):
    p = s.on("_fork")
    # The body: from a curled tail end at the butt to the cheeks at the yoke.
    secs = [(-.385, -.070, .012, .020), (-.360, -.050, .022, .040), (-.300, -.025, .028, .048), (-.220, -.008, .031, .050), (-.120, .0, .035, .052), (-.02, .0, .038, .054), (.08, .0, .040, .056),
            (.18, .0, .045, .062), (.26, .0, .052, .074), (.33, .0, .055, .086), (.375, .0, .050, .082), (.400, .0, .036, .060)]
    tint = lambda co: mottled(co, smoothstep(-.005, -.052, co[1]) * .95, .5)
    p.add(*loaf([[Vector((math.cos(a) * w, y + math.sin(a) * h, z)) for a in np.linspace(0, 2 * math.pi, 13)[:-1]] for z, y, w, h in secs], tint))
    top = [((0, y + h * .9, z), (0, y + h + r, z - r * .8)) for (z, y, w, h), r in zip(secs[1:-2], (.015, .035, .050, .055, .055, .055, .052, .045, .020))]
    bm, tone = sea.fin(top, (SKIN, SKIN_HI, YELLOW), thick=.009, scallop=.12, nv=4, spine=DARK, sub=2)
    p.add(bm, tone)
    # The grips, exactly where the hands close.
    for at, lean, l in ((Vector((0, -.105, -.10)), .24, .135), (Vector((0, -.10, .30)), -.06, .130)):
        m = tr(*at) @ rot(x=math.degrees(lean))
        p.add(vm.cylinder(.0195, .0195, l, 10, .005), GUM, m @ tr(0, -l / 2, 0))
        p.add(vm.torus(.021, .006, 10, 4), EDGE, m @ tr(0, -l / 2, 0))
    for q in (-1, 1):
        m = k.place(Vector((.047 * q, .044, .300)), Vector((q, .35, .1)))
        p.add(vm.ellipsoid(.022, .022, .015, 12, 6), "FFE9A0b", m)
        p.add(vm.ellipsoid(.012, .015, .008, 8, 4), "0B0B08n", m @ tr(0, 0, .011))
        p.add(vm.tube([(.034 * q, -.002, z) for z in np.linspace(-.24, .05, 6)], .011, 6, [.004, .011, .012, .012, .011, .004]), "team")
        for i in range(3):
            z = .205 - .030 * i
            p.add(vm.tube([(.046 * q, .030, z), (.052 * q, 0, z - .006), (.046 * q, -.030, z)], .005, 5, [.002, .006, .002]), "0A0B07n")
    # The jaws: they start at the cheek and curve in at the very end.
    for side, name in ((1, "_prong_u"), (-1, "_prong_d")):
        j = s.on(name, like="_fork")
        way = [(.335, .040, .040, .036), (.39, .072, .038, .034), (.46, .098, .034, .031), (.58, .111, .031, .028), (.72, .115, .028, .026), (.86, .113, .025, .024), (.99, .107, .022, .021), (1.08, .100, .019, .018), (1.135, .090, .014, .014), (1.165, .078, .005, .006)]
        zs = sea.smooth([Vector((y, w, z)) for z, y, w, h in way], 2)
        cols = []
        for v in zs:
            y, w, z = v
            h = w * .92
            cols.append([Vector((math.cos(a) * w, side * y + math.sin(a) * h, z)) for a in np.linspace(0, 2 * math.pi, 11)[:-1]])

        def paint(co, side=side):
            y = float(np.interp(co[2], [r[0] for r in way], [r[1] for r in way]))
            inner = smoothstep(.002, -.016, side * co[1] - y)
            if side > 0:
                return sea.blend(mottled(co, 0, .8), sea.rgb(INSIDE), inner)
            return sea.blend(mottled(co, .80, .8), sea.rgb(INSIDE), inner)
        j.add(*loaf(cols, paint))
        for q in (-1, 1):
            for i, z in enumerate(np.linspace(.47, 1.11, 9)):
                y = float(np.interp(z, [r[0] for r in way], [r[1] for r in way]))
                w = float(np.interp(z, [r[0] for r in way], [r[2] for r in way]))
                r = (.030, .020)[i % 2]
                at = Vector((q * w * .72, side * (y - w * .50), z))
                j.add(vm.tube([at, at + Vector((-.004 * q, -side * r, -.010))], .006, 4, [.0065, .0008]), TOOTH + "n")
        j.add(vm.tube([(0, side * (y + w * .86), z) for y, w, z in zs[5:15]], .008, 5, [.003] + [.009] * 8 + [.003]), "team")
    # The collars of W: rings of gold that slide on the jaws.
    for i, z in enumerate((.62, .78, .94)):
        c = s.on("_collars[%d]" % i)
        for side in (-1, 1):
            c.add(vm.torus(.0355 - .002 * i, .0085, 14, 5), EDGE, tr(0, .112 * side, 0) @ rot(x=90))
            c.add(vm.torus(.0360 - .002 * i, .0035, 14, 4), SPARK + "g", tr(0, .112 * side, .009) @ rot(x=90))
    # The spark: beads of light strung down the middle, big and small.
    for i in range(9):
        r = (.024, .013, .018)[i % 3] * (1.2 if i == 0 else 1)
        p.add(vm.ellipsoid(r, r, r * 1.5, 9, 6), "var:_rod_mat", tr(.006 * math.sin(i * 2.3), .010 * math.sin(i * 1.7), .435 + .058 * i))


def build(b):
    s = Skin(b, __file__)
    s.body(drop=["helmet", "cape", "pack", "fork", *range(22, 58), 109, 110, 111, 112, 115, 116, 117, 118, 122, 123, 124, 125, 128, 129, 130, 131,
                 *range(135, 145), 146, 147, *range(151, 161), 162, 163], change=suit)
    face(s)
    trunk(s)
    back_fin(s)
    tail(s)
    limbs(s)
    fork(s)
