"""Desert Fox (Deep Space): Mirage.

A sand fox's mask with tall cupped ears over the sealed helmet, a skirt in
three ruffled layers, a cream shawl hung with beads, a long turquoise veil and
a tail as big as the fox. The shimmer copies are foxes too.
"""

import math

import numpy as np
import vm
from skinkit import Skin
from skins import _desert as d
from vm import Vector, lerp, rot, smoothstep, tr
from voyagers import o6kit as k

TAN, TAN_DK, CREAM = "DE9C4C", "A8692C", "FFF1DA"
RUST, TEAL, GOLD = "D9663A", "1FA9A8", d.GOLD
C = Vector((0, .095, .010))


def fox_field(p):
    q = k.mirror(p)
    f = k.ell(q, (0, .112, -.004), (.168, .160, .165))
    f = k.su(f, k.ell(q, (.095, .040, .045), (.080, .070, .080)), .05)  # cheeks
    f = k.su(f, k.cap(q, (0, .052, .130), (0, .022, .285), .070, .027), .05)  # snout
    f = k.su(f, k.cap(q, (0, .000, .110), (0, -.012, .235), .046, .020), .025)  # jaw
    f = k.su(f, k.cap(q, (.028, .150, .150), (.100, .165, .110), .020, .014), .035)  # brow
    f = k.ss(f, k.ell(q, (.072, .110, .165), (.040, .022, .030)), .020)  # eyes
    return k.ss(f, k.cap(q, (0, .004, .20), (.05, -.002, .17), .005, .005), .008)  # mouth


def on_fox(x, y, z, lift=0.0):
    v = Vector((x, y, z)) - C
    return k.on_field(fox_field, C, math.degrees(math.atan2(v.x, v.z)), math.degrees(math.asin(v.y / v.length)), lift, .6)[0]


def fur(co):
    x, y, z = abs(co[0]), co[1], co[2]
    a, b = k.srgb(TAN), k.srgb(CREAM)
    # Cream runs under the snout, up the cheeks and in a spot over each eye.
    low = smoothstep(.052, .030, y + .10 * max(z - .17, 0) - .42 * max(x - .05, 0))
    spot = smoothstep(.026, .014, math.hypot(x - .050, (y - .168) * 1.3)) if z > .05 else 0
    dark = smoothstep(.022, .010, abs(x - .012 - .1 * max(.28 - z, 0))) * smoothstep(.17, .24, z) * (1 - low) * .5
    c = a + (b - a) * max(low, spot)
    return tuple(np.clip(c * (1 - dark) * (.80 + .20 * smoothstep(-.16, .02, z)), 0, 1))


def mask(s):
    h = s.on("head")
    half = [5, 9, 13, 17, 22, 28, 34, 42, 52, 66, 84, 106, 134]
    yaws = [-a for a in half[::-1]] + [0] + half + [180]
    pitch = [-80, -58, -46, -38, -32, -27, -22, -18, -14, -10, -6, -2, 2, 6, 10, 15, 21, 28, 38, 52, 72]
    h.add(k.sculpt(fox_field, C, yaws, pitch, .6), fur)
    h.add(vm.ellipsoid(.028, .021, .022, 10, 7), "1C1A22", tr(0, .036, .306))
    for side in (-1, 1):
        # Long turquoise eyes in a dark line.
        rim = [on_fox(x * side, y, z, .003) for x, y, z in ((.034, .092, .17), (.050, .118, .16), (.078, .130, .14), (.112, .134, .11), (.092, .108, .13), (.062, .092, .15))]
        mid = sum(rim, Vector()) / 6
        import bmesh
        bm = bmesh.new()
        c = bm.verts.new(mid + (mid - C).normalized() * .006)
        v = [bm.verts.new(q) for q in rim]
        for i in range(6):
            f = bm.faces.new((c, v[i], v[(i + 1) % 6]))
            f.normal_update()
            if f.normal.dot(mid - C) < 0:
                f.normal_flip()
        h.add(bm, "3AF0E0g")
        loop = rim + rim[:1]
        h.add(vm.tube(loop, .006, 5), "3A2016n")
        h.add(vm.tube([rim[3], on_fox(.140 * side, .148, .06, .003)], .006, 5, [.007, .002]), "3A2016n")
        # Three gold whisker lines on the cheek.
        for i in range(3):
            path = [on_fox(x * side, y, z, .003) for x, y, z in ((.080, .052 - .022 * i, .150), (.118, .058 - .028 * i, .110), (.150, .070 - .034 * i, .060))]
            h.add(vm.tube(d.k_smooth(path, 3), .0045, 4, d.taper([.002, .005, .001], 7)), GOLD + "mn")
        # Cheek tufts.
        for i in range(3):
            at = on_fox(.150 * side, .070 - .045 * i, .030 - .02 * i, -.012)
            h.add(vm.moved(vm.ellipsoid(.022, .060, .030, 7, 5), tr(*(at + Vector((.012 * side, -.022, -.018)))) @ rot(z=26 * side) @ rot(x=18)), CREAM)
    # The brow band: beads with a turquoise drop in the middle.
    band = [on_fox(math.sin(math.radians(a)) * .165, .205 - .012 * abs(a) / 60, math.cos(math.radians(a)) * .165, .010) for a in range(-78, 79, 12)]
    h.add(vm.tube(band, .008, 5), GOLD + "mn")
    d.beads(h, band, .0145, [TEAL + "n", GOLD + "mn", d.CORAL + "n"], 1.0, 6)
    for x, y, r in ((0, .172, .020), (-.040, .176, .014), (.040, .176, .014)):
        q = on_fox(x, y, .17, .010)
        h.add(vm.moved(vm.ellipsoid(r, r * 1.6, r * .6, 6, 4), tr(*q) @ rot(x=-24)), TEAL + "b", flat=True)
    h.add(vm.cylinder(.070, .080, .15, 12), "2A2230", tr(0, -.15, -.005))


def ears(s):
    for side, name in ((1, "_ear_l"), (-1, "_ear_r")):
        p = s.on(name, like="head")

        def at(u, t, side=side):
            w = .092 * (1 - t) ** .62 * (1 + .55 * math.sin(math.pi * min(t * 1.25, 1)) * .55)
            x = .100 + .150 * t + .02 * math.sin(t * 3) + u * w
            return Vector((x * side, .205 + .400 * t - .030 * u * u * (1 - t) - .05 * u, -.030 - .055 * (1 - u * u) * (1 - .7 * t) + .035 * t))
        us = [-1, -.72, -.4, 0, .4, .72, 1]
        d.sheet(p, at, us, [0, .12, .26, .42, .58, .74, .87, .98], lambda u, t: CREAM if abs(u) > .72 or t > .87 else "F0B09A", lining=TAN, thick=.022, out=(0, 0, 1))
        # Fur in the cup, a gold ring and a bead at the edge.
        for i in range(3):
            q = at(-.45 + .45 * i, .06)
            p.add(vm.moved(vm.ellipsoid(.016, .062, .012, 6, 4), tr(*(q + Vector((0, .040, .016))))), CREAM)
        e = at(1, .46)
        p.add(vm.torus(.022, .005, 12, 4), GOLD + "mn", tr(e.x, e.y - .012, e.z) @ rot(y=30))
        p.add(vm.ellipsoid(.012, .018, .012, 6, 5), TEAL + "n", tr(e.x, e.y - .045, e.z))


def head_veil(s):
    p = s.on("_head_veil", like="head")

    def at(u, t):
        a = math.radians(180 - 96 * u)
        r = lerp(.182, .250, t ** 1.3) + .010 * math.cos(u * 14) * t
        y = lerp(.225 - .05 * u * u, -.235 - .05 * (1 - u * u), t)
        r *= lerp(.80, 1, smoothstep(0, .22, t))
        return Vector((math.sin(a) * r, y, math.cos(a) * r * .95))
    d.sheet(p, at, d.steps((-1, -.92, 1), (-.92, .92, 14), (.92, 1, 1)), [0, .15, .32, .5, .68, .84, .90, 1], lambda u, t: GOLD + "m" if abs(u) > .92 or t > .90 else TEAL, lining="14706F", thick=.010, out=(0, 0, -1))
    pts = [at(-1 + 2 * (i + .5) / 13, 1) + Vector((0, -.014, 0)) for i in range(13)]
    d.beads(p, pts, .013, [d.CORAL + "n", GOLD + "mn", CREAM + "n"], 1.5, 5)


TIERS = [("_skirt_top", RUST, .135, -.165, .186, .315), ("_skirt_mid", CREAM, -.085, -.385, .262, .400), ("_skirt_low", TEAL, -.290, -.610, .345, .475)]


def skirt(s):
    b = s.b
    thighs = [b.leg("leg_l", -.46, -.86)[0], b.leg("leg_r", -.46, -.86)[0]]
    for j, (name, col, y0, y1, r0, r1) in enumerate(TIERS):
        bone = b.bone(name)

        def rule(co, bone=bone):
            low, left = smoothstep(-.05, -.55, co[1]) * .30, smoothstep(-.12, .12, co[0])
            return {q: w for q, w in {bone: 1 - low, thighs[0]: low * left, thighs[1]: low * (1 - left)}.items() if w > 0}
        p = s.on("hips", rule)

        def at(u, t, y0=y0, y1=y1, r0=r0, r1=r1, j=j):
            a = 2 * math.pi * u
            r = lerp(r0, r1, t ** .8) + .017 * math.cos(a * (14 + 2 * j)) * t ** 1.2
            return Vector((math.sin(a) * r, lerp(y0, y1, t) - .010 * math.cos(a * (14 + 2 * j)) * t ** 2, math.cos(a) * r * .94))
        n = 44
        ts = [0, .25, .52, .78, .90, 1] if j < 2 else [0, .22, .45, .62, .80, .92, 1]

        def paint(u, t, j=j, col=col):
            if t > (.90 if j < 2 else .92):
                return GOLD + "m"
            if j == 2 and .62 < t < .80:
                return "team"
            return col
        d.sheet(p, at, [i / n for i in range(n + 1)], ts, paint, lining="7A4630", thick=.012)
        # A row of little shapes sewn round each layer.
        m = (14, 18, 22)[j]
        for c, off in (((TEAL, CREAM), (RUST, TEAL), (CREAM, GOLD))[j][0], 0), (((TEAL, CREAM), (RUST, TEAL), (CREAM, GOLD))[j][1], 1):
            parts = []
            for i in range(off, m, 2):
                u = (i + .5) / m
                a = 2 * math.pi * u
                parts.append(d.wrapped(at, vm.slab([(0, -.026), (.017, 0), (0, .026), (-.017, 0)], .006, 0), u, .60 if j < 2 else .33, (math.sin(a), 0, math.cos(a)), 1.0, .004))
            p.add(vm.merge(*parts), c + "n", flat=True)
    # A sash with a knot, and two strings of beads across the front.
    h = s.on("hips")
    h.add(vm.band(.085, .150, .195, .160, 2.2, .022, 26), TEAL)
    h.add(vm.torus(.030, .012, 12, 6), GOLD + "mn", tr(.06, .118, .178) @ rot(x=90))
    top = s.on("_skirt_top", like="hips")
    for i, sag in enumerate((.07, .13)):
        pts = []
        for q in range(13 + 2 * i):
            v = q / (12 + 2 * i) * 2 - 1
            y = .085 - sag * (1 - v * v)
            t = max((.135 - y) / .300, 0)
            r = lerp(.186, .315, t ** .8) + .026
            a = v * 1.05
            pts.append((math.sin(a) * r, y, math.cos(a) * r * .94))
        d.beads(top, pts, .0125, [GOLD + "mn", d.CORAL + "n", CREAM + "n"] if i == 0 else [GOLD + "mn", TEAL + "n"], 1.0, 5)


TAIL = [(-.02, .02, -.17), (-.10, -.15, -.33), (-.26, -.25, -.47), (-.42, -.21, -.515), (-.53, -.09, -.51), (-.60, .03, -.51), (-.63, .15, -.51), (-.61, .30, -.49), (-.55, .41, -.455), (-.50, .455, -.43)]
JOINTS = [2, 4, 6]


def tail(s):
    b = s.b
    bones = [b.bone(q) for q in ("_tail", "_tail_mid", "_tail_tip", "_tail_end")]
    pts = d.k_smooth(TAIL, 3)
    n = len(pts)
    along = np.array([tuple(p) for p in pts])

    def where(co):
        i = int(np.argmin(((along - np.array(tuple(co))) ** 2).sum(1)))
        return i / (n - 1) * (len(TAIL) - 1)

    def rule(co):
        q, w = where(co), {}
        left = 1.0
        for i, j in enumerate(JOINTS):
            t = smoothstep(j - .7, j + .7, q)
            w[bones[i]] = left * (1 - t)
            left *= t
        w[bones[3]] = left
        return {a: v for a, v in w.items() if v > .001}
    p = s.on("hips", rule)
    rad = d.taper([.045, .072, .098, .120, .134, .142, .140, .116, .062, .004], n)
    rings, up = [], Vector((0, 1, 0))
    for i, q in enumerate(pts):
        run = (pts[min(i + 1, n - 1)] - pts[max(i - 1, 0)]).normalized()
        x = run.cross(Vector((0, 0, 1))).normalized()
        y = x.cross(run)
        # Fur in locks: each ring's ridges sit between the last one's.
        rings.append([q + (x * math.cos(a) + y * math.sin(a)) * rad[i] * (1 + (.055 if (g + i // 2) % 2 else -.04)) for g in range(12) for a in [2 * math.pi * g / 12]])

    def paint(co):
        q = where(co)
        t = smoothstep(6.0, 6.7, q + .25 * math.sin(co[0] * 60) * math.cos(co[2] * 60))
        a, c = k.srgb(TAN), k.srgb(CREAM)
        dark = 1 - .22 * smoothstep(5.0, 6.0, q) * (1 - t)
        return tuple(np.clip((a * dark) * (1 - t) + c * t, 0, 1))
    from voyagers.mirage import grid_mesh
    p.add(grid_mesh(rings, True, True), paint)
    # Locks that stand off it, pointing to the tip.
    locks = []
    for i in range(16):
        g = 5 + i * (n - 9) // 16
        run = (pts[g + 1] - pts[g - 1]).normalized()
        a = i * 2.4
        x = run.cross(Vector((0, 0, 1))).normalized()
        off = (x * math.cos(a) + x.cross(run) * math.sin(a))
        at = pts[g] + off * rad[g] * .93
        dirn = (run + off * .16).normalized()
        locks.append(vm.moved(vm.lathe([(.004, -.07), (.026, -.02), (.024, .04), (.0, .125)], 6), k.place(at, dirn) @ rot(x=90)))
    p.add(vm.merge(*locks), paint)
    # Two gold rings with a bell where it leaves the skirt.
    r = s.on("_tail", like="hips")
    q, run = pts[5], (pts[6] - pts[4]).normalized()
    r.add(vm.torus(rad[5] * 1.10, .013, 18, 6), GOLD + "m", k.place(q, run) @ rot(x=90))
    d.bell(r, q + Vector((0, -rad[5] * 1.12, 0)), .026)


def veil(s):
    p = s.on("_veil", like="torso")

    def at(u, t):
        w = lerp(.150, .205, t)
        y = .70 - 1.17 * t
        z = -float(np.interp(t, [0, .10, .30, .55, .75, 1], [.165, .215, .245, .345, .445, .545])) - .016 * math.cos(u * 7.5) * t - .02 * math.sin(t * 7)
        return Vector((.03 + .11 * t + u * w, y - .03 * (1 - u * u) * t, z))
    ts = [0, .04, .16, .30, .44, .52, .58, .72, .86, .93, 1]

    def paint(u, t):
        if abs(u) > .90 or t < .04 or t > .93:
            return GOLD + "m"
        return "team" if .52 < t < .58 else TEAL
    d.sheet(p, at, d.steps((-1, -.90, 1), (-.90, .90, 9), (.90, 1, 1)), ts, paint, lining="167C7C", thick=.010, out=(0, 0, -1))
    for t, r, c in ((.22, .055, CREAM), (.38, .040, d.CORAL), (.70, .062, CREAM), (.84, .034, d.CORAL)):
        p.add(d.wrapped(at, d.star(r, 8, .55, .006), 0, t, (0, 0, -1), 1, .005), c + "n", flat=True)
    d.fringe(p, [at(-.94 + 1.88 * i / 11, 1) for i in range(12)], .06, GOLD, .014)


def ghosts(s):
    for i in (0, 1):
        g = s.on("_decoys[%d]" % i)
        parts = [vm.lathe([(.475, .39), (.345, .71), (.40, .72), (.262, .92), (.315, .935), (.19, 1.13), (.20, 1.30), (.33, 1.40), (.24, 1.60), (.09, 1.70), (.08, 1.74)], 18),
                 vm.moved(vm.ellipsoid(.165, .155, .160, 12, 8), tr(0, 1.82, 0)), vm.moved(vm.lathe([(.07, 0), (.05, .10), (.0, .19)], 8), tr(0, 1.77, .11) @ rot(x=96))]
        for side in (-1, 1):
            parts.append(vm.moved(vm.lathe([(.085, 0), (.075, .13), (0, .42)], 5), tr(.10 * side, 1.90, -.02) @ rot(z=-20 * side) @ vm.scl(1, 1, .45)))
        pts = d.k_smooth([Vector(q) + Vector((0, 1.0, 0)) for q in TAIL[1:]], 2)
        parts.append(vm.tube(pts, .1, 8, d.taper([.07, .098, .12, .134, .142, .14, .116, .062, .01], len(pts))))
        g.add(vm.merge(*parts), "var:_decoy_mats[%d]" % i)


def build(b):
    s = Skin(b, __file__)
    solid = {66: CREAM, 67: "A8552E", 68: RUST, 69: "1FA9A8", 78: TEAL, 79: CREAM}

    def change(p):
        if p["i"] in solid:
            c = tuple(k.srgb(solid[p["i"]]))
            p["color"] = lambda co: c
    s.body(drop=list(range(33, 44)) + [29, 30, 31, 32] + list(range(80, 97)) + list(range(97, 129)) + list(range(148, 156)), change=change)
    mask(s)
    ears(s)
    head_veil(s)
    skirt(s)
    tail(s)
    veil(s)
    ghosts(s)
    # Beads round the shawl's edge.
    t = s.on("torso")
    hem = next(p for p in b.pieces if p.get("i") == 68)
    low = {}
    for v in hem["bm"].verts:
        q = hem["local"] @ v.co
        g = round(math.atan2(q.x, q.z) / (math.pi / 13)) % 26
        if g not in low or q.y < low[g].y:
            low[g] = q
    pts = [low[g] + Vector((0, -.010, 0)) for g in sorted(low)]
    d.beads(t, pts, .0165, [TEAL + "n", GOLD + "mn", d.CORAL + "n"], 1.2, 5)
    d.slim(b, 26000)
