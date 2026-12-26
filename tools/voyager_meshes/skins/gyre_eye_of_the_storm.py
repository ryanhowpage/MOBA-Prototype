"""Eye Of The Storm (Flagship): Gyre.

1 Cloud Shepherd: a wide straw hat, a fleece collar, a sky blue cloak and a
wooden crook; nine small clouds go round her on leads, each with a bell.
2 Storm Skirt: three skirts of gray storm, wind cups turning over her head, an
iron crook with a lantern.
3 Pale Eye: pearl and deep indigo, a plate like an eyelid over each shoulder
and a fan of silver lashes. The eye behind her is drawn by her model script.

The clouds are drawn there too: nothing here is a sculpted cloud.
"""

import math
import random

import vm
from skinkit import Skin
from skins import _silk as si
from skins._desert import slim
from vm import Vector, lerp, rot, smoothstep, tr
from voyagers import gyre as gy
from voyagers import o6kit as k

LOOK = {
    1: dict(suit="F7F1E2", sleeve="F7F1E2", glove="B98552", boot="A9713F", sole="5C3A20", wrap="E3D2AE", cuff="6FB2E4",
            bands=("A8D0F2", "FFFFFF", "7FBBEA", "E4F2FD"), spot=("FFFFFF", "2F6FB4", "143A66")),
    2: dict(suit="39415A", sleeve="4B546E", glove="252B3E", boot="2A3044", sole="161A26", wrap="8C97AE", cuff="F2C84B",
            bands=("38415C", "8F9AB4", "525D7C", "B9C2D4"), spot=("D8DFEC", "2A3046", "141826")),
    3: dict(suit="26326E", sleeve="F1F6FF", glove="26326E", boot="E4ECFA", sole="26326E", wrap="C6D2EC", cuff="26326E",
            bands=("DCE8FB", "FFFFFF", "BFD4F6", "F4F9FF"), spot=("FFFFFF", "35539C", "0E1A48")),
}
SILVER = "D5DEEAm"


def ring(a, r, y=0.0):
    return Vector((r * math.sin(a), y, r * math.cos(a)))


def dress(s, c):
    """Her own body in the form's colors."""
    paint = {q: si.rgb(c[q]) for q in ("suit", "sleeve", "glove", "boot", "sole", "wrap", "cuff")}
    bands = [si.rgb(q) for q in c["bands"]]
    spot = [si.rgb(q) for q in c["spot"]]
    ink = "rgb:FFFFFF+ink"

    def solid(p, col, role=ink):
        p["role"], p["color"] = role, lambda co: col

    def change(p):
        i = p["i"]
        if i in (0, 1):
            solid(p, paint["suit"])
        elif 64 <= i < 100:
            j = (i - 64) % 18
            solid(p, paint[{0: "suit", 10: "boot", 11: "sole", 12: "boot", 13: "wrap"}[j]])
        elif i in (100, 109):
            solid(p, paint["sleeve"])
        elif i in (103, 112):
            solid(p, paint["cuff"])
        elif i in (108, 117):
            solid(p, paint["glove"])
        elif 137 <= i <= 140:
            a, b2 = bands[i - 137], bands[(i - 136) % 4]
            # Wisps of the next band run into this one.
            p["color"] = lambda co: si.blend(a, b2, .55 * smoothstep(.55, .95, .5 + .5 * math.sin(3 * math.atan2(co[0], co[2]) + co[1] * 60 + i)))
        elif i == 141:
            solid(p, bands[1])
        elif i in (142, 146):
            solid(p, spot[0], "rgb:FFFFFF")
        elif i == 143:
            solid(p, spot[1], "rgb:FFFFFF")
        elif i == 145:
            solid(p, spot[2], "rgb:FFFFFF")
    keep = {0, 1, 18, 100, 103, 105, 108, 109, 112, 114, 117, 137, 138, 139, 140, 142, 143, 144, 145, 146, 161, 162, 141}
    keep |= {64 + j + side for j in (0, 10, 11, 12, 13) for side in (0, 18)}
    s.body(keep=sorted(keep), change=change)
    # Her neck, and under the storm a bowl it sits in.
    h = s.on("head")
    metal = ("C99A3Fm", "7E8AA0m", SILVER)[s.form - 1]
    h.add(vm.lathe([(.10, -.262), (.17, -.236), (.222, -.190), (.250, -.140), (.258, -.115)], 24, True, False), metal)
    h.add(vm.torus(.256, .010, 24, 5), metal, tr(0, -.114, 0))


def belts(s, col, cord):
    t = s.on("torso", s.b.bone("hips"))
    for i in range(3):
        t.add(vm.moved(vm.torus(1, .085, 20, 5), rot(z=(3, -4, 2)[i]) @ vm.scl(.256 - .004 * i, .26, .194 - .003 * i)), col[i % len(col)], tr(0, .135 + i * .038, 0))
    t.add(vm.moved(vm.torus(1, .032, 26, 4), vm.scl(.262, .30, .198)), cord, tr(0, .112, 0))


def leads(s, col, bell, r=.0055):
    """The thin line each ring's three clouds are tied to, and their bells."""
    for i in range(3):
        p = s.on("_ring_parts[%d]" % i)
        rr = (.46, .53, .60)[i]
        p.add(vm.torus(rr, r, 36, 4), col + "n", tr(0, -.030, 0))
        for j in range(3):
            q = i + 3 * j
            if s.form == 3 and q == 8:
                continue
            c = s.on("_clouds[%d]" % q)
            c.add(vm.torus(.030, .006, 8, 3), col, tr(0, -.050, 0) @ rot(x=90))
            c.add(vm.lathe([(.0, -.018), (.026, -.018), (.022, .002), (.012, .014), (.0, .018)], 8), bell, tr(0, -.088, 0))


def crook(s, wood, wrap, bell, top=.70, curl=.135, fat=.016):
    """A shepherd's crook, slung across her back."""
    m = rot(z=17)
    c = s.on("_crook")
    pts = [(0, -.62, 0), (.004, -.3, .002), (-.004, 0, 0), (.004, .3, 0), (0, top - .12, 0), (0, top - .02, 0)]
    for i in range(1, 10):
        a = math.radians(180 - 30 * i)
        r = curl * (1 - .035 * i)
        pts.append((curl + r * math.cos(a), top - .02 + r * math.sin(a), 0))
    c.add(vm.tube(si.smooth(pts, 2), fat, 7), wood, m)
    for y in (-.10, -.06, .36, .40):
        c.add(vm.torus(fat * 1.15, .009, 9, 4), wrap, m @ tr(0, y, 0))
    c.add(vm.lathe([(.0, -.05), (fat * 1.5, -.02), (fat * 1.3, .05)], 8), wrap, m @ tr(0, -.61, 0))
    if bell:
        b = s.on("_bell")
        b.add(vm.tube([(0, .06, 0), (0, 0, 0)], .005, 4), wrap)
        b.add(vm.lathe([(.040, -.080), (.036, -.058), (.026, -.024), (.012, -.004), (.0, .0)], 10), bell)
        b.add(vm.ellipsoid(.012, .012, .012, 6, 4), bell, tr(0, -.086, 0))


def cloak(s, long, cols, wide=1.0, folds=9, cord=None, marks=None, open_at=58, split=0.0, rows=8):
    """A cloak from the shoulders down her back, the lower half on its own joint."""
    lo = s.b.bone("_cape_low")
    pen = s.on("_cape", vm.split(s.b.bone("_cape"), lo, -.42, .20), like="torso")

    def at(u, t, lift=0.0):
        a = math.pi - u * math.radians(180 - lerp(open_at, open_at + 30, t))
        w = .030 * smoothstep(.12, .8, t) * math.cos(a * folds)
        rx = lerp(.265, .43 * wide, t ** .8) * (1 + w * 2.2) + lift
        rz = lerp(.185, .40 * wide, t ** .85) * (1 + w * 2.2) + lift
        return Vector((rx * math.sin(a), .735 - long * t + split * t * t * smoothstep(.45, 0, abs(u)), rz * math.cos(a)))
    n = folds * 4
    us = [-1 + 2 * i / n for i in range(n + 1)]
    ts = [0, .06, .16, .30, .46, .62, .78, .90, 1.0]
    out, lining = k.shell([[at(u, t) for t in ts] for u in us], .012)
    y0, y1 = .735, .735 - long
    pen.add(si.outside(out), lambda co: si.ramp(cols, (y0 - co[1]) / (y0 - y1)))
    pen.add(si.inside(lining), "35458F" if s.form == 3 else cols[0])
    if cord:
        edge = [at(-1, t, .004) for t in ts[::-1]] + [at(1, t, .004) for t in ts]
        pen.add(vm.tube([at(u, 1.0, .003) for u in us], .0085, 4), cord)
        for q in (edge[:len(ts)], edge[len(ts):]):
            pen.add(vm.tube(q, .0085, 4), cord)
    if marks:
        marks(pen, at)
    return at


def shepherd(s):
    straw, straw_dk = "F0CF86", "C79A4C"
    h = s.on("_crown")
    m = tr(0, .0, -.035) @ rot(x=-15)

    def bent(v):
        d = math.hypot(v.x, v.z)
        a = math.atan2(v.x, v.z)
        return Vector((v.x, v.y + .035 * smoothstep(.2, .40, d) * math.cos(2 * a + .4) - .05 * smoothstep(.24, .42, d), v.z))
    brim = vm.lathe([(.195, .012), (.29, .018), (.40, .010), (.408, .0), (.40, -.010), (.29, -.004), (.195, -.010)], 30, False, False)
    weave = lambda co: si.blend(si.rgb(straw), si.rgb(straw_dk), .75 * smoothstep(.3, .7, .5 + .5 * math.cos(math.hypot(co[0], co[2]) * 150)))
    h.add(vm.deform(brim, bent), weave, m)
    h.add(vm.lathe([(.208, -.01), (.204, .06), (.188, .13), (.150, .175), (.08, .192), (.0, .19)], 22), si.fade([straw_dk, straw, "FBE4A8"], 0, .19), m)
    h.add(vm.band(.012, .062, .214, .214, 2, .012, 24), "3F8FD6", m)
    # The ribbon's two ends, and three feathers stuck in the band.
    for x, ln in ((-.03, .30), (.035, .24)):
        h.add(si.streamer([(x, .03, -.216), (x * 1.6, -.02, -.33), (x * 2.2, -.12, -.44), (x * 2.6, -.12 - ln * .5, -.46), (x * 3.4, -.12 - ln, -.50)], (1, 0, 0), [.05, .055, .06, .065, .07]), "3F8FD6", m)
    for i, (c, a) in enumerate((("FFFFFF", 12), ("8CC6F2", 26), ("FFFFFF", 40))):
        h.add(si.ray(.17 - .02 * i, .020, .010), c, m @ tr(.206, .03, .03 - .03 * i) @ rot(z=-a, x=-12 * i), flat=True)

    # Fleece round the shoulders: warm wool in small curls.
    t = s.on("torso")
    rnd = random.Random(4)
    for row, (y, rx, rz, n, size) in enumerate(((.735, .225, .19, 13, .052), (.675, .285, .225, 16, .058), (.605, .315, .245, 17, .056))):
        for i in range(n):
            a = 2 * math.pi * (i + .5 * (row % 2)) / n
            if row == 2 and abs(math.sin(a)) > .93:
                continue
            q = size * rnd.uniform(.85, 1.15)
            t.add(vm.ellipsoid(q, q * .82, q, 7, 4), rnd.choice(("FFF6DF", "F6E6C2", "EFDAAF")), tr(rx * math.sin(a), y + rnd.uniform(-.01, .01), rz * math.cos(a)))
    t.add(vm.torus(.030, .008, 12, 5), "E3B04Bm", tr(0, .60, .285) @ rot(x=80))
    for q in (-1, 1):
        t.add(vm.tube([(.022 * q, .59, .290), (.040 * q, .52, .275), (.052 * q, .45, .262)], .008, 5), "3F8FD6")
        si.tassel(t, (.052 * q, .455, .262), .07, .016, "FFFFFF")

    def marks(pen, at):
        # A row of little clouds sewn above the hem.
        lump = [(-.050, 0), (.050, 0), (.058, .018), (.040, .034), (.022, .034), (.006, .052), (-.018, .046), (-.030, .028), (-.052, .024)]
        for u in (-.8, -.53, -.27, 0, .27, .53, .8):
            p = at(u, .80, .016)
            pen.add(si.badge(lump, .007), "FFFFFFn", k.place(p, Vector((p.x, .12, p.z + .02)).normalized()), flat=True)
        pen.add(vm.tube([at(-1 + 2 * i / 40, .915, .006) for i in range(41)], .006, 3), "FFFFFFn")
    cloak(s, .92, ["2F7CC4", "5BA8E2", "9BD0F4"], cord="FFFFFF", marks=marks)

    c = si.Pleats([(.09, .235, .185), (-.02, .275, .235), (-.18, .33, .30), (-.36, .375, .35)], 14, .05, 6, .30, .006)
    p = s.on("_skirts[0]", like="hips")
    out, lining = c.cloth(rows=5, cols=56, thick=.010)
    p.add(out, si.fade(["FFFBF0", "FBF4E4", "E6D6B4"], -.36, .09))
    p.add(lining, "D9C6A4")
    for t0, t1, col in ((.80, .93, "4E9FE0"), (.70, .735, "4E9FE0")):
        b2, _ = c.cloth(rows=1, cols=56, t0=t0, t1=t1, lift=.006, thick=.006)
        p.add(b2, col)
    p.add(c.cord(1.0, .010, 0), "FFFFFF")
    belts(s, ["3F8FD6", "2F7CC4", "6DB4EA"], "F0CF86")
    # A wooden flute through the belt, and a waterskin.
    g = s.on("_tags")
    m = tr(.05, -.02, .055) @ rot(z=24, x=-8)
    g.add(vm.cylinder(.017, .014, .34, 9, .003), "9C6233", m @ tr(0, -.17, 0))
    for i in range(5):
        g.add(vm.ellipsoid(.006, .006, .003, 6, 3), "3A2010n", m @ tr(0, -.09 + .035 * i, .016))
    for y in (-.155, .06, .15):
        g.add(vm.torus(.017, .004, 9, 3), "E3B04Bm", m @ tr(0, y, 0))
    crook(s, si.fade(["6E4222", "A8713C", "C68C50"], -.6, .8), "3F8FD6", "E3B04Bm")
    leads(s, "4E9FE0", "E8B850m")
    for i in range(2):  # the wind she spins from a spindle
        v = s.on("_vortex[%d]" % i)
        v.add(vm.lathe([(.0, -.16), (.008, -.14), (.010, -.05), (.052, -.044), (.054, -.030), (.010, -.024), (.008, .02), (.0, .03)], 10), "B07A44", tr(0, 0, .01))
        v.add(vm.lathe([(.010, -.115), (.030, -.092), (.034, -.075), (.012, -.050)], 10), "BFE0FA", tr(0, 0, .01))


def lightning(c, pen, deg, t0, t1, col, w=.016, seed=1):
    """A forked line of thread down a skirt."""
    rnd = random.Random(seed)
    pts, d = [], deg
    for i in range(7):
        pts.append(c.at(d, lerp(t0, t1, i / 6), .009))
        d += (9 if i % 2 else -7) * rnd.uniform(.7, 1.3)
    nr = [Vector((p.x, 0, p.z)).normalized() for p in pts]
    pen.add(vm.ribbon(pts, nr, w, .007, [w, w * 1.1, w, w * .85, w * .7, w * .5, w * .15]), col)


def storm(s):
    dark, mid, pale, bolt = "2B3247", "5A6580", "A9B4C8", "FFD84Ab"
    rows = (("_skirts[0]", [(.115, .240, .19), (.045, .325, .28), (-.050, .445, .41), (-.150, .555, .53), (-.215, .610, .60)], 18, 30, ["1E2436", dark, "46506C"]),
            ("_skirts[1]", [(.050, .260, .21), (-.120, .420, .385), (-.270, .565, .55), (-.390, .655, .645)], 20, 26, [dark, "4B5670", "7A86A0"]),
            ("_skirts[2]", [(-.060, .300, .26), (-.260, .465, .44), (-.430, .600, .59), (-.560, .680, .67)], 20, 22, [mid, "8E9AB2", "CCD5E3"]))
    for n, (node, rings, folds, swirl, paint) in enumerate(rows):
        p = s.on(node, like="hips")
        # The hems hang in rags, like the underside of a squall.
        c = si.Pleats(rings, folds, .045, swirl, .5, .030)
        start = (0, .36, .42)[n]
        out, _ = c.cloth(rows=(5, 3, 3)[n], cols=folds * 4, thick=.010, t0=start)
        _, lining = c.cloth(rows=2, cols=folds * 2 + 1, thick=.012, t0=start, t1=.985)
        y0, y1 = rings[0][0], rings[-1][0]
        p.add(out, si.fade(paint[::-1], y1, y0))
        p.add(lining, "1A1F2E")
        p.add(c.cord(1.0, .008, 0), ("8792AA", "A9B4C8", "EEF3FA")[n])
        for i in range((5, 6, 6)[n]):
            lightning(c, p, 72 * i + 20 if n == 0 else 60 * i + 25 * n, (.35, .55, .60)[n], .94, bolt, .020, i + 7 * n)
        if n == 1:
            band, _ = c.cloth(rows=1, cols=folds * 4, t0=.80, t1=.865, lift=.008, thick=.008)
            p.add(band, "team")
    belts(s, ["2B3247", "46506C", "1E2436"], "FFD84Ab")

    # A high storm collar and layered shoulder capes.
    t = s.on("torso")
    for n, (y0, y1, r0, r1, z, cols) in enumerate(((.70, .43, .27, .385, .80, [dark, "46506C"]), (.735, .55, .24, .345, .82, ["4B5670", "8792AA"]))):
        c = si.Pleats([(y0, r0 * .82, r0 * z * .9), ((y0 + y1) / 2, (r0 + r1) / 2 * 1.02, (r0 + r1) / 2 * z), (y1, r1, r1 * z)], 14, .035, 14, .5, .018)
        out, lining = c.cloth(rows=3, cols=56, thick=.010)
        t.add(out, si.fade(cols[::-1], y1, y0))
        t.add(c.cord(1.0, .007, 0), "A9B4C8")
    for i in range(11):  # collar blades, open in front of the storm
        a = math.radians(50 + 26 * i)
        p = Vector((.215 * math.sin(a), .735, .20 * math.cos(a)))
        out = Vector((math.sin(a), .0, math.cos(a)))
        tall = lerp(.16, .27, .5 - .5 * math.cos(a))
        t.add(si.ray(tall, .052, .016, .012, .8), "39415A", k.place(p, out) @ rot(x=26), flat=True)
        t.add(si.ray(tall * .82, .016, .010, .004), "FFD84Ab", k.place(p + out * .010, out) @ rot(x=26), flat=True)

    # Wind cups turning over her head.
    h = s.on("_crown")
    h.add(vm.lathe([(.135, .035), (.150, .048), (.135, .066), (.06, .090), (.018, .100), (.014, .20), (.022, .215), (.0, .235)], 16), "7E8AA0m")
    for i in range(4):
        m = rot(y=90 * i) @ tr(0, .165, 0)
        h.add(vm.tube([(0, 0, 0), (.0, .012, .27)], .008, 5), "B9C2D4m", m)
        cup = vm.lathe([(.0, -.062), (.040, -.046), (.062, -.010), (.066, .012), (.058, .012), (.052, -.008), (.030, -.034), (.0, -.046)], 11)
        h.add(cup, ("FFD84A", "D5DEEA")[i % 2], m @ tr(0, .012, .31) @ rot(z=90))
    crook(s, si.fade(["1E2436", "46506C", "8792AA"], -.6, .8), "FFD84Ab", None)
    b = s.on("_bell")  # a storm lantern
    b.add(vm.tube([(0, .06, 0), (0, -.01, 0)], .005, 4), "8792AAm")
    b.add(vm.lathe([(.0, .0), (.042, -.018), (.046, -.030), (.0, -.030)], 8), "46506C", flat=True)
    b.add(vm.ellipsoid(.030, .040, .030, 8, 6), "FFE27Ag", tr(0, -.070, 0))
    b.add(vm.lathe([(.0, -.112), (.044, -.112), (.044, -.126), (.0, -.130)], 8), "46506C", flat=True)
    for i in range(4):
        b.add(vm.tube([ring(math.radians(45 + 90 * i), .038, -.028), ring(math.radians(45 + 90 * i), .040, -.114)], .004, 3), "8792AAm")
    leads(s, "8792AA", "FFD84Ab")
    for i in range(2):  # a silver top in each hand
        v = s.on("_vortex[%d]" % i)
        v.add(vm.lathe([(.0, -.19), (.010, -.15), (.026, -.11), (.054, -.07), (.060, -.052), (.030, -.044), (.010, -.03), (.0, -.028)], 10), "8792AAm", tr(0, 0, .01))
        v.add(vm.torus(.057, .007, 14, 4), "FFD84Ab", tr(0, -.058, .01))


def pale(s):
    pearl, shade, ink, ice = "F4F8FF", "B9CBEE", "1D2760", "9CDCFFb"
    # A long robe: indigo inside, pearl petals over it, each edged in silver.
    c = si.Pleats([(.09, .235, .185), (-.12, .29, .25), (-.38, .375, .345), (-.62, .45, .43)], 16, .035, 0, .3, .0)
    p = s.on("_skirts[2]", like="hips")
    out, lining = c.cloth(rows=5, cols=64, thick=.010)
    p.add(out, si.fade(["9DB9F2", "4C64BC", ink], -.62, .0))
    p.add(lining, "8FB4EA")
    p.add(c.cord(1.0, .010, 0), SILVER)
    # Rings of an iris round the hem, pale on the dark.
    for t0, r in ((.70, .0055), (.76, .0055), (.94, .007)):
        p.add(c.cord(t0, r, .005), "BFE6FFb")
    for i in range(32):
        p.add(c.thread(11.25 * i, .785, .92, .009, .006, 2), "BFE6FFb")

    def petal(pen, deg, y0, long, wide, r0, r1, z, tip):
        a = math.radians(deg)
        rows = []
        for i in range(7):
            u = -1 + i / 3
            col = []
            for j in range(8):
                t = j / 7
                w = wide * math.sin(math.pi * (.16 + .84 * t) ** .85) ** .8 if t < 1 else 0
                g = a + u * w
                r = lerp(r0, r1, t ** .8) + .018 * (1 - u * u)
                col.append(Vector((r * math.sin(g), y0 - long * t, r * z * math.cos(g))))
            rows.append(col)
        o, inn = k.shell(rows, .010)
        y1 = y0 - long
        pen.add(si.outside(o), si.fade([tip, pearl, "FFFFFF"], y1, y0))
        pen.add(si.inside(inn), "5670C4")
        pen.add(vm.tube(rows[0] + rows[-1][::-1][1:], .007, 4), SILVER)
        mid = [rows[3][j] * 1.0 + Vector((math.sin(a), 0, math.cos(a))) * .006 for j in range(1, 7)]
        pen.add(vm.tube(mid, .0045, 3), "9FB6E6n")
    for n, (node, y0, long, count, off, r0, r1, wide, tip) in enumerate((("_skirts[1]", .02, .50, 8, 22.5, .27, .47, .34, "A9C0EE"), ("_skirts[0]", .11, .34, 8, 0, .255, .43, .36, "CFE0FA"))):
        q = s.on(node, like="hips")
        for i in range(count):
            petal(q, off + 45 * i, y0, long, wide, r0, r1, .90, tip)
    belts(s, [ink, "35458F", ink], SILVER)
    t = s.on("torso", s.b.bone("hips"))
    m = tr(0, .17, .212)
    t.add(vm.moved(vm.ellipsoid(.075, .044, .022, 14, 6), m), SILVER)
    t.add(vm.moved(vm.ellipsoid(.034, .034, .020, 12, 6), m @ tr(0, 0, .012)), "9CDCFFg")
    t.add(vm.moved(vm.ellipsoid(.014, .024, .010, 8, 5), m @ tr(0, 0, .028)), ink)

    # Breastplate lines and a standing collar.
    t = s.on("torso")
    for i in range(3):
        for q in (-1, 1):
            pts = [gy.BODY.around(q * lerp(8, 100, j / 6), .36 + .085 * i + .10 * (j / 6) ** 1.5, .014)[0] for j in range(7)]
            t.add(vm.tube(pts, .008, 4), SILVER if i % 2 == 0 else "BFE6FFb")
    t.add(vm.lathe([(.20, .70), (.235, .73), (.262, .80), (.268, .80), (.246, .72), (.215, .685)], 26, False, False), pearl)
    # The lids: a curved plate over each shoulder, lashes along its edge.
    for i, q in enumerate((1, -1)):
        d = s.on("_lids[%d]" % i)
        for n, (size, lift, col) in enumerate(((1.30, 0, pearl), (1.05, .044, "D6E4FC"), (.78, .080, "9FB9EC"))):
            rows = []
            for a in range(9):
                u = -1 + a / 4
                rows.append([Vector(((.015 + .17 * f * math.cos(u * 1.05)) * size, lift + .085 * math.cos(f * 1.35) - .05 * f * abs(u), .205 * size * math.sin(u * 1.35) * (.55 + .45 * f))) for f in (0, .3, .6, .85, 1.0)])
            o, inn = k.shell(rows, .012)
            for bm, paint in ((o, col), (inn, "35458F")):
                bm.normal_update()
                up = sum(f.normal.y * f.calc_area() for f in bm.faces)
                if (up < 0) == (bm is o):
                    vm.bmesh.ops.reverse_faces(bm, faces=bm.faces)
                d.add(vm.moved(bm, vm.scl(q, 1, 1)), paint)
            edge = [r[-1] for r in rows]
            d.add(vm.moved(vm.tube(edge, .009, 5), vm.scl(q, 1, 1)), SILVER)
            if n == 0:
                for j in range(1, 8):
                    e, u = edge[j], -1 + j / 4
                    way = Vector((math.cos(u * 1.1), .55, math.sin(u * 1.1))).normalized()
                    lash = si.ray(.19 - .05 * abs(u), .018, .012, .002)
                    turn = Vector((0, 1, 0)).rotation_difference(way).to_matrix().to_4x4()
                    d.add(vm.moved(lash, vm.scl(q, 1, 1) @ tr(*e) @ turn), "D5DEEAn", flat=True)

    # A fan of lashes over the storm, a drop on the tip of each.
    h = s.on("_crown")
    h.add(vm.moved(vm.torus(.212, .014, 26, 5), rot(x=-14)), SILVER, tr(0, -.02, 0))
    for i in range(9):
        a = -64 + 16 * i
        ln = .32 - .10 * abs(i - 4) / 4
        m = tr(0, -.02, -.05) @ rot(z=-a) @ tr(0, .19, 0) @ rot(x=-16)
        h.add(si.ray(ln, .024, .020, .003), (pearl + "n", "C3D2F0n")[i % 2], m, flat=True)
        h.add(vm.ellipsoid(.017, .022, .017, 7, 5), "9CDCFFg", m @ tr(0, ln + .012, 0))

    def marks(pen, at):
        for u in (-.72, -.36, .36, .72):  # open eyes down the cloak, small to large
            for t0, size in ((.40, .7), (.62, .9), (.84, 1.15)):
                p = at(u, t0, .012)
                m = k.place(p, Vector((p.x, .1, p.z + .02)).normalized())
                w, hh = .060 * size, .030 * size
                lens = [(w * math.cos(g), hh * math.sin(g) * abs(math.sin(g)) ** .3) for g in (math.radians(30 * i) for i in range(12))]
                pen.add(si.badge(lens, .006), "35458Fn", m, flat=True)
                pen.add(si.badge([(.020 * size * math.cos(math.radians(45 * i)), .020 * size * math.sin(math.radians(45 * i))) for i in range(8)], .010), "6FC4FFb", m, flat=True)
    cloak(s, 1.10, [pearl, "DCE8FF", "7E9FEA"], wide=1.05, folds=8, cord=SILVER, marks=marks, open_at=74, split=.20)
    s.light("torso", (0, .60, -.255), .20, (0, 0, 0), .06)
    s.band("torso", (0, .705, 0), .262, (1.0, .84), thick=.017)
    band, _ = c.cloth(rows=1, cols=64, t0=.845, t1=.905, lift=.010, thick=.008)
    s.on("_skirts[2]", like="hips").add(band, "team")
    crook(s, SILVER, "35458F", None, curl=.125)
    b = s.on("_bell")
    b.add(vm.tube([(0, .06, 0), (0, 0, 0)], .005, 4), SILVER)
    b.add(vm.torus(.046, .009, 16, 5), SILVER, tr(0, -.05, 0) @ rot(x=90))
    b.add(vm.ellipsoid(.026, .026, .018, 10, 6), "9CDCFFg", tr(0, -.05, 0))
    leads(s, "BFE6FFb", SILVER, .006)
    for i in range(2):
        v = s.on("_vortex[%d]" % i)
        for r, y, x in ((.075, -.05, 18), (.055, -.09, -14), (.034, -.125, 10)):
            v.add(vm.torus(r, .007, 16, 4), SILVER, tr(0, y, .01) @ rot(x=x))
        v.add(vm.ellipsoid(.024, .024, .024, 9, 6), "9CDCFFg", tr(0, -.085, .01))


def build(b, form):
    s = Skin(b, __file__, form)
    dress(s, LOOK[form])
    (shepherd, storm, pale)[form - 1](s)
    for i in range(9):
        b.keep_part(b.path("_clouds[%d]" % i) + "/0")
    b.keep_part(b.path("_eye") + "/0")
    slim(b, 24600)
