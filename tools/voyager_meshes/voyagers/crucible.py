"""Crucible, Warden (Kestrel foundry crew): the foundry warden who came back
from a nebula pocket with a ring of violet glass.

Made by Opus 5.6 (Dec 2026): a broad woman in a quilted heat suit under
furnace plate that has half melted, its edges run into drips that still glow.
A barred furnace mouth burns in her chest and a finned heat sink vents it on
her back; a slit visor sits inside a silver heat hood. Each fist carries a
fireclay ladle of molten metal by its bail. Violet glass grows through her
left pauldron, and the broken glass ring turns round her waist.
"""

import math

import vm
from vm import Vector, lerp, rot, smoothstep, tr
from voyagers import o6kit as k

BRONZE = "hull+metal+ink"
PAINT = "rgb:FFFFFF+ink"            # painted per vertex: melted plate, apron, clay, glass
SUIT = "rgb:7A6E63+ink"
CLOTH = "rgb:C6C1B4+ink"
IRON = "rgb:56514C+metal+ink"
BLACK = "rgb:191614"
STRAP = "rgb:4A3024+ink"
BRASS = "rgb:C9923E+metal"
FIRE, MOLTEN = "var:_grill_mat", "var:_ladle_mat"
RING, SHARD = "var:_ring_mat", "var:_shard_mat"

BODY = k.Skin([(.755, .150, .125), (.70, .262, .165), (.63, .322, .198), (.50, .332, .212), (.36, .300, .202), (.22, .270, .192),
               (.05, .284, .204), (-.06, .262, .190)], 2.7)


# ------------------------------------------------------------------ melted plate

def melt(surf, a0, a1, top, bottom, drips, rows=5, step=10.0, lift=.016, thick=.016):
    """A plate over `surf(angle, y, lift)` whose lower edge has run into drips
    [(angle, half width, length)]. top and bottom are heights, or fn(angle)."""
    fn = lambda v: v if callable(v) else (lambda a: v)
    top, bottom = fn(top), fn(bottom)
    n = max(2, round(abs(a1 - a0) / step))
    angs = {round(lerp(a0, a1, i / n), 2) for i in range(n + 1)}
    for a, w, _ in drips:
        angs = {x for x in angs if abs(x - a) > w * 1.7 or x in (a0, a1)} | {a + w * f for f in (-1.5, -.7, -.3, .3, .7, 1.5)}
    grid = []
    for a in sorted(angs):
        d = max([0.0] + [ln * (1.0 if abs(a - c) < w * .4 else .62 if abs(a - c) < w else 0.0) for c, w, ln in drips])
        low = bottom(a) - d
        ts = [j / (rows - 1) for j in range(rows)]
        grid.append([surf(a, lerp(top(a), low, t), lift + (.010 if d else .004) * smoothstep(.55, .95, t)) for t in ts])
    return k.shell(grid, thick)[0]  # the lining lies on the body


def hot(cold_y, hot_y, cold="8C5A3C", warm="FF9A3A", axis=1):
    """Bronze that turns to glowing orange toward the tips of its drips."""
    a, m, c = k.srgb(cold), k.srgb("B8562A"), k.srgb(warm)

    def fn(co):
        t = smoothstep(cold_y, hot_y, co[axis])
        return tuple(a + (m - a) * min(1.0, t * 2) if t < .5 else m + (c - m) * (t * 2 - 1))
    return fn


def quilt(rings, bulge=.007, pitch=.052):
    """Quilted padding: a loft's rings (y, rx, rz, n) with soft rolls."""
    rs = sorted(rings, key=lambda r: -r[0])
    n = max(1, round((rs[0][0] - rs[-1][0]) / pitch))
    out = []
    for i in range(2 * n + 1):
        y = lerp(rs[0][0], rs[-1][0], i / (2 * n))
        for a, b in zip(rs, rs[1:]):
            if a[0] >= y >= b[0]:
                t = (a[0] - y) / (a[0] - b[0])
                w = bulge if i % 2 else -bulge * .6
                out.append((y, lerp(a[1], b[1], t) + w, lerp(a[2], b[2], t) + w, a[3]))
                break
    return out


# ------------------------------------------------------------------ head

def helm(b, torso):
    h = b.bone("head")
    at = tr(0, .074, .012)
    add = lambda bm, role, local=None, **kw: b.add(bm, role, h, at="head", local=at @ (local or tr()), **kw)
    skull = k.Skin([(.135, .062, .074), (.120, .098, .112), (.085, .126, .143), (.03, .138, .156), (-.06, .137, .154), (-.15, .124, .138)], 2.3)
    add(skull.mesh(26, cap0=.18), BRONZE)
    # A cast ridge over the crown, and the brow plate.
    ridge = [(0, .046, .176), (0, .092, .162), (0, .130, .120), (0, .150, .062), (0, .156, 0), (0, .150, -.050)]
    add(k.sweep(ridge, (1, 0, 0), k.chamfered(.030, .024, .006)), BRASS, flat=True)
    surf = lambda a, y, l: skull.around(a, y, l)[0]
    add(melt(surf, -94, 94, .092, lambda a: .036 - .012 * abs(a / 100), [(-64, 6, .045), (70, 5, .028)], 4, 12, .014, .014), PAINT, color=hot(.02, -.035))
    # The lit slit, deep between brow and jaw.
    out, back = skull.sheet(-58, 58, [.034, .004], .006, .006, 13)
    add(vm.merge(out, back), "core", ao=False)
    # Jaw guard: a wedge with vents, bolted at the temples.
    g = []
    for i in range(15):
        a = lerp(-84, 84, i / 14)
        f = math.cos(math.radians(a)) ** 2
        g.append([skull.around(a, y, l)[0] + Vector((0, -.022 * f * (y < -.1), .020 * f * t)) for y, l, t in
                  ((.002, .013, .2), (-.03, .020, .9), (-.09, .020, 1.0), (-.150, .010, .2))])
    out, back = k.shell(g, .014)
    add(vm.merge(out, back), IRON)
    add(k.sweep([(0, -.010, .190), (0, -.034, .204), (0, -.092, .205), (0, -.165, .172)], (1, 0, 0), k.chamfered(.026, .020, .005)), BRASS, flat=True)
    for s in (-1, 1):
        for i in range(3):
            p, n = skull.around(s * (19 + 9 * i), -.062, .036 - .004 * i)
            add(k.bar(.012, .058 - .008 * i, .010), FIRE, k.place(p, n), ao=False)
        bolt = tr(.146 * s, .012, -.004) @ rot(z=-90 * s)
        add(vm.cylinder(.040, .036, .020, 12, .005), BRASS, bolt)
        add(vm.cylinder(.020, .018, .012, 6, .003), IRON, bolt @ tr(0, .018, 0))
    # The silver heat hood: over the back of the helm and out on the shoulders.
    rows = []
    prof = [(.156, .062, .070), (.122, .128, .142), (.065, .162, .180), (-.03, .170, .188), (-.115, .184, .194), (-.180, .236, .218), (-.225, .288, .240)]
    for i in range(19):
        a = lerp(96, 264, i / 18)
        r, col = math.radians(a), []
        for j, (y, rx, rz) in enumerate(prof):
            f = 1 + (.045 * smoothstep(3, 6, j)) * math.cos(r * 9)
            col.append((math.sin(r) * rx * f, y - .012 * smoothstep(4, 6, j) * math.cos(r * 9 + 1), math.cos(r) * rz * f))
        rows.append(col)
    out, back = k.shell(rows, .012)
    drape = lambda co: {h: 1 - smoothstep(-.04, -.14, co[1]), torso: smoothstep(-.04, -.14, co[1])}
    b.add(vm.merge(out, back), CLOTH, drape, at="head", local=at)
    edge = [rows[0][j] for j in range(6, -1, -1)] + [rows[i][0] for i in range(1, 18)] + [rows[18][j] for j in range(7)]
    b.add(vm.tube(edge, .010, 5), STRAP, drape, at="head", local=at)


# ------------------------------------------------------------------ body

def body(b, hips, torso, legs):
    waist = vm.split(torso, hips, .12, .20)
    surf = lambda a, y, l: BODY.around(a, y, l)[0]
    b.add(vm.loft(quilt([(r[0], r[1], r[2], 2.7) for r in BODY.rings], .008, .068), 22, cap0=.2, cap1=None), SUIT, waist, at="torso")
    b.add(vm.loft([(.0, .262, .190, 2.7), (-.06, .250, .185, 2.7), (-.12, .20, .16, 2.6)], 20, cap0=None, cap1=.45), SUIT, hips, at="torso")
    # Breastplate and backplate, half melted, over an iron gorget.
    b.add(melt(surf, -74, 74, lambda a: .715 - .05 * (a / 74) ** 2, lambda a: .335 + .05 * (a / 74) ** 2,
               [(-55, 4, .09), (-38, 3.4, .15), (-20, 3, .06), (24, 3.4, .11), (43, 3.2, .06), (60, 4, .13)], 5, 12, .022, .020), PAINT, torso, at="torso", color=hot(.345, .215))
    b.add(melt(surf, 104, 256, .70, .33, [(122, 4, .06), (148, 4, .11), (205, 4, .08), (236, 4, .12)], 5, 14, .020, .018), PAINT, torso, at="torso", color=hot(.325, .215))
    b.add(k.sweep([(math.sin(a) * .196, .708 + .008 * math.cos(a), math.cos(a) * .172 + .004) for a in [2 * math.pi * i / 22 for i in range(22)]],
                  (0, 1, 0), [(-.040, -.030), (.030, -.012), (.042, .002), (.034, .014), (-.040, .010)], close=True), IRON, torso, at="torso")
    for deg in (28, -28, 62, -62):
        p, n = BODY.around(deg, .672, .026)
        b.add(vm.ellipsoid(.015, .015, .010, 8, 5), BRASS, torso, at="torso", local=k.place(p, n))
    furnace(b, torso)
    heat_sink(b, torso)

    # Belt with the team light all the way round.
    b.add(vm.band(.165, .222, .298, .220, 2.7, .028, 28), STRAP, waist, at="torso")
    b.add(vm.band(.118, .160, .303, .225, 2.7, .030, 28), "team", waist, at="torso", ao=False)
    b.add(k.plate([(-.075, -.034), (-.050, -.058), (.050, -.058), (.075, -.034), (.075, .034), (.050, .058), (-.050, .058), (-.075, .034)], .034, .008),
          BRONZE, waist, at="torso", local=tr(0, .172, .232), flat=True)
    b.add(vm.cylinder(.030, .026, .016, 12, .004), BRASS, waist, at="torso", local=tr(0, .172, .247) @ rot(x=90))
    p, n = BODY.around(97, .075, .050)
    b.add(k.block(.120, .135, .070, .012), STRAP, vm.pinned(waist, .165), at="torso", local=k.place(p, n), flat=True)
    b.add(k.block(.128, .048, .080, .010), BRONZE, vm.pinned(waist, .165), at="torso", local=k.place(p + Vector((0, .046, 0)), n), flat=True)
    cloth(b, hips, torso, legs)
    tongs(b)


def furnace(b, torso):
    """The furnace mouth in her chest: an arched iron frame, bars, the fire."""
    at = tr(0, .500, .236) @ rot(x=-3)
    add = lambda bm, role, local=None, **kw: b.add(bm, role, torso, at="torso", local=at @ (local or tr()), **kw)

    def arch(w, h0, h1, n=9):
        return [(-w, h0), (w, h0)] + [(w * math.cos(math.pi * i / n), h1 + w * .52 * math.sin(math.pi * i / n)) for i in range(n + 1)]
    outer, inner = arch(.182, -.128, .050), arch(.138, -.092, .040)
    loops = [[Vector((x, y, z)) for x, y in o] for o, z in ((outer, -.03), (outer, .020), ([(x * .95, y * .95) for x, y in outer], .032),
                                                           ([(x * 1.05, y * 1.05) for x, y in inner], .032), (inner, .022), (inner, -.02))]
    bm = k.bmesh.new()
    vs = [[bm.verts.new(v) for v in lp] for lp in loops]
    for a, c in zip(vs, vs[1:]):
        for i in range(len(a)):
            j = (i + 1) % len(a)
            bm.faces.new((a[i], a[j], c[j], c[i]))
    k.bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    add(bm, IRON, flat=True)
    add(vm.slab(inner, .012, 0), FIRE, tr(0, 0, -.006), ao=False)
    # Four bars leave three lines of fire.
    for i in range(4):
        y = -.084 + i * .056
        add(k.block(.286 if y < .05 else .220, .023, .024, .004), BLACK, tr(0, y, .014), flat=True)
    for s in (-1, 1):
        for y in (-.100, .0, .058):
            add(vm.ellipsoid(.011, .011, .009, 8, 5), BRASS, tr(.160 * s, y, .031))
        add(k.block(.030, .062, .030, .006), BRONZE, tr(-.186, .030 + .066 * s - .04, .012), flat=True)
    add(k.block(.060, .024, .024, .006), BRASS, tr(.178, -.010, .034), flat=True)
    # Metal running from the sill down the plate.
    for x, end, r in ((-.062, .285, .012), (.048, .236, .015)):
        pts = [(x, .396, .262), (x, .372, .270), (x, .352, .258), (x, .325, .243), (x, lerp(.325, end, .5), .238), (x, end + .012, .237), (x, end, .236)]
        b.add(vm.tube(pts, r, 7, [r * .6, r, r * .95, r * .8, r * .75, r * 1.2, r * .7]), FIRE, torso, at="torso", ao=False)


def heat_sink(b, torso):
    """Finned heat sink and two flues on her back."""
    at = tr(0, .490, -.236)
    add = lambda bm, role, local=None, **kw: b.add(bm, role, torso, at="torso", local=at @ (local or tr()), **kw)
    add(k.block(.340, .270, .040, .010), IRON, flat=True)
    add(k.block(.280, .200, .020, .004), FIRE, tr(0, 0, -.018), ao=False, flat=True)
    for i in range(7):
        x = (i - 3) * .044
        add(k.block(.020, .236 - abs(i - 3) * .012, .085, .005), BRONZE, tr(x, 0, -.054), flat=True)
    for y in (-.128, .128):
        add(k.block(.350, .034, .086, .010), IRON, tr(0, y, -.030), flat=True)
    for s in (-1, 1):
        f = tr(.212 * s, -.075, -.022) @ rot(z=-9 * s, x=-6)
        add(vm.lathe([(.034, 0), (.042, .012), (.042, .245), (.052, .255), (.052, .295), (.036, .295), (.034, .260)], 12, True, True), IRON, f)
        add(vm.cylinder(.035, .035, .008, 12), FIRE, f @ tr(0, .268, 0), ao=False)
        for y in (.055, .175):
            add(vm.band(y, y + .024, .048, .048, 2, .010, 12), BRASS, f)


def cloth(b, hips, torso, legs):
    apron, tail = b.bone("_apron"), b.bone("_tail")

    def rule(own, share, mid):
        def fn(co):
            up = smoothstep(.06, .20, co[1])
            leg = smoothstep(.02, -.42, co[1]) * share
            left = smoothstep(-mid, mid, co[0])
            rest = 1 - up
            hang = smoothstep(.12, -.10, co[1]) * rest * (1 - leg)
            return {torso: up, hips: rest * (1 - leg) - hang, own: hang, legs[0]: rest * leg * left, legs[1]: rest * leg * (1 - left)}
        return fn

    # Leather apron, its hem burnt ragged.
    def skirt(u, t, off=0.0):
        a = math.radians(u * (50 - 4 * t))
        r = 1.0 + .16 * t + .025 * t * math.cos(u * 8)
        rag = (.020 * math.sin(u * 9 + 1) + .014 * math.sin(u * 23)) * smoothstep(.7, 1, t)
        return (math.sin(a) * (.300 * r + off), lerp(.17, -.49, t) + .10 * u * u * t + rag, math.cos(a) * (.226 * r + .035 * t + off))
    nu = 18
    rows = [[skirt(lerp(-1, 1, i / nu), t) for t in (0, .16, .33, .5, .67, .82, .93, 1)] for i in range(nu + 1)]
    out, back = k.shell(rows, .015)
    lea, burnt = k.srgb("8A5038"), k.srgb("2A1C17")
    b.add(vm.merge(out, back), PAINT, rule(apron, .5, .13), at="torso",
          color=lambda co: tuple(lea + (burnt - lea) * smoothstep(-.33, -.50, co[1] - .22 * co[0] ** 2)))
    for s in (-1, 1):
        b.add(vm.tube([skirt(s, j / 6 * .86, .005) for j in range(7)], .009, 5), BRASS, rule(apron, .5, .13), at="torso")
        for t in (.20, .45, .70):
            q = Vector(skirt(s * .80, t, .008))
            b.add(vm.ellipsoid(.015, .015, .010, 8, 5), BRASS, rule(apron, .5, .13), at="torso", local=k.place(q, (q.x, 0, q.z)))
    # A stitched patch with Kestrel's plate mark.
    q = Vector(skirt(0, .36, .010))
    b.add(k.plate([(-.052, -.030), (0, -.058), (.052, -.030), (.052, .030), (0, .058), (-.052, .030)], .014, .004), IRON, rule(apron, .5, .13), at="torso",
          local=k.place(q, (0, 0, 1)), flat=True)
    b.add(vm.ellipsoid(.020, .020, .012, 10, 5), "tint", rule(apron, .5, .13), at="torso", local=k.place(q + Vector((0, 0, .009)), (0, 0, 1)), ao=False)

    # Heat-cloth skirt behind, in folds, hemmed with leather.
    def back_skirt(u, t, off=0.0):
        a = math.radians(180 + u * (74 - 4 * t))
        r = 1.0 + .24 * t + .055 * t * math.cos(u * 14)
        return (math.sin(a) * (.302 * r + off), lerp(.17, -.56, t) + .05 * u * u * t, math.cos(a) * (.224 * r + .06 * t + off))
    nu = 22
    rows = [[back_skirt(lerp(-1, 1, i / nu), j / 7) for j in range(8)] for i in range(nu + 1)]
    out, back = k.shell(rows, .013)
    clean, soot = k.srgb("C6C1B4"), k.srgb("5E554D")
    b.add(vm.merge(out, back), PAINT, rule(tail, .3, .24), at="torso",
          color=lambda co: tuple(clean + (soot - clean) * smoothstep(-.26, -.60, co[1] + .035 * math.sin(co[0] * 31) + .02 * math.sin(co[0] * 67))))
    # Two leather chevrons, the foundry's rank stripes.
    for t0 in (.30, .42):
        pts = [Vector(back_skirt(u / 11, t0 - .16 * abs(u) / 6, .014)) for u in range(-6, 7)]
        b.add(vm.ribbon(pts, [(p.x, 0, p.z) for p in pts], .036, .016), STRAP, rule(tail, .3, .24), at="torso")
    hem = [back_skirt(lerp(-1, 1, i / nu), .97, .004) for i in range(nu + 1)]
    b.add(vm.tube([back_skirt(-1, j / 5, .003) for j in range(5)] + hem + [back_skirt(1, j / 5, .003) for j in reversed(range(5))], .011, 5), STRAP, rule(tail, .3, .24), at="torso")


def tongs(b):
    """Pouring tongs hung from a ring on her right hip."""
    t = b.bone("_tongs")
    add = lambda bm, role, local=None, **kw: b.add(bm, role, t, at="_tongs", local=rot(y=-62) @ rot(x=-7) @ (local or tr()), **kw)
    m = tr(0, 0, .050)
    add(vm.moved(vm.torus(.030, .008, 12, 5), rot(x=90)), BRASS, m @ tr(0, -.005, 0))
    for s in (-1, 1):
        pts = [(.020 * s, -.030, 0), (.046 * s, -.090, 0), (.040 * s, -.170, 0), (0, -.255, .008 * s), (-.046 * s, -.320, 0), (-.050 * s, -.375, 0), (-.012 * s, -.420, 0)]
        add(k.sweep(pts, (0, 0, 1), k.chamfered(.024, .020, .005)), IRON, m, flat=True)
    add(vm.cylinder(.020, .020, .040, 8, .004), BRASS, m @ tr(0, -.255, -.020) @ rot(x=90))


# ------------------------------------------------------------------ limbs

def leg(b, name, side):
    thigh, shin = b.leg(name, -.46, -.86)
    knee = vm.split(thigh, shin, -.46, .13)
    rings = [(.06, .124, .132, 2.3), (-.10, .130, .138, 2.3), (-.30, .116, .122, 2.3), (-.46, .102, .108, 2.3), (-.60, .112, .118, 2.3), (-.70, .108, .112, 2.3)]
    b.add(vm.loft(quilt(rings, .007, .075), 12, cap0=.4, cap1=None), SUIT, knee, at=name)
    k.boot(b, name, shin, -.95, STRAP, sole="rgb:191614", toe=BRONZE, w=1.36, length=1.26, top=.27, shaft=1.10)
    # Thigh plate, knee cup and a greave that has run over the boot.
    th = k.Skin([(.0, .134, .142), (-.20, .130, .136), (-.36, .118, .124)], 2.3)
    b.add(melt(lambda a, y, l: th.around(a, y, l)[0], 30 * side - 70, 30 * side + 70, -.10, -.27, [(50 * side, 7, .06), (8 * side, 6, .035)], 4, 18, .012, .014),
          PAINT, thigh, at=name, color=hot(-.28, -.335))
    sh = k.Skin([(-.50, .114, .120), (-.62, .122, .130), (-.74, .108, .118), (-.86, .100, .112)], 2.3)
    b.add(melt(lambda a, y, l: sh.around(a, y, l)[0], -78, 78, lambda a: -.505 - .03 * (a / 78) ** 2, -.735, [(-46, 7, .06), (-10, 6, .035), (30, 7, .085)], 5, 16, .014, .015),
          PAINT, shin, at=name, color=hot(-.745, -.815))
    cup = vm.split(thigh, shin, -.46, .05)
    b.add(vm.ellipsoid(.086, .090, .052, 14, 8), IRON, cup, at=name, local=tr(0, -.462, .100))
    b.add(vm.cylinder(.034, .028, .016, 8, .004), BRASS, cup, at=name, local=tr(0, -.462, .146) @ rot(x=90))
    b.add(vm.band(-.215, -.185, .143, .151, 2.3, .012, 16), STRAP, thigh, at=name)


def arm(b, name, side):
    up, fore = b.arm(name, -.27)
    elbow = vm.split(up, fore, -.27, .11)
    b.add(vm.loft(quilt([(.05, .088, .092, 2.1), (-.08, .102, .104, 2.1), (-.27, .082, .084, 2.1), (-.36, .080, .080, 2.1)], .006, .066), 12, cap0=.6, cap1=None), SUIT, elbow, at=name)
    b.add(vm.ellipsoid(.062, .062, .036, 12, 8), IRON, vm.split(up, fore, -.27, .05), at=name, local=tr(.020 * side, -.268, -.078))
    # Silver heat gauntlet: a flared cuff to the elbow, strapped.
    cuff = [(-.300, .122, .122, 2.2), (-.312, .126, .126, 2.2), (-.36, .112, .112, 2.2), (-.44, .094, .094, 2.2), (-.515, .078, .080, 2.2), (-.550, .070, .074, 2.2)]
    b.add(vm.loft(cuff, 16, cap0=None, cap1=0.0), CLOTH, fore, at=name)
    # The glove's wrist: from inside the cuff into the palm, so the hand can
    # tip the ladle (E, W) without coming away from the forearm.
    hand = b.bone("hand_l" if side > 0 else "hand_r")
    wrist = [(-.515, .062, .064, 2.2), (-.545, .062, .064, 2.2, 0, -.006), (-.570, .058, .058, 2.2, 0, -.020), (-.592, .056, .052, 2.2, 0, -.036)]
    b.add(vm.loft(wrist, 12, cap0=.0, cap1=.7), STRAP, vm.split(fore, hand, -.562, .050), at=name)
    b.add(vm.loft([(-.330, .110, .110, 2.2), (-.301, .118, .118, 2.2)], 16, cap0=.0, cap1=None), BLACK, fore, at=name)
    b.add(vm.band(-.328, -.298, .131, .131, 2.2, .012, 16), STRAP, fore, at=name)
    for y, w in ((-.400, .114), (-.466, .101)):
        b.add(vm.band(y, y + .024, w, w, 2.2, .018, 16), STRAP, fore, at=name)
        b.add(k.block(.036, .036, .014, .004), BRASS, fore, at=name, local=tr(w * side, y + .011, 0) @ rot(y=90 * side), flat=True)
    b.add(vm.band(-.548, -.518, .086, .088, 2.2, .014, 14), BRASS, fore, at=name)
    pauldron(b, name, side, up)
    ladle(b, "hand_l" if side > 0 else "hand_r", side)


def pauldron(b, name, side, up):
    """Two domed plates; the upper has melted over the lit rim of the lower."""
    r = .186

    def dome(a, e, l):
        c, q = math.cos(math.radians(e)), math.radians(a)
        return Vector((math.sin(q) * (r + l) * c * 1.02 - .012 * side, .030 + (r + l) * .82 * math.sin(math.radians(e)), math.cos(q) * (r + l) * 1.06 * c))
    mid = 90 * side
    low = [[dome(lerp(mid - 122, mid + 122, i / 12), e, l) for e, l in ((14, -.004), (-8, .002), (-32, .010))] for i in range(13)]
    out, _ = k.shell(low, .016)
    b.add(out, IRON, up, at=name)
    b.add(vm.tube([c[-1] for c in low], .012, 6), "team", up, at=name, ao=False)
    drips = [(-86, 7, 17), (-48, 6, 8), (-14, 7, 20), (34, 6, 11), (76, 8, 19)] if side > 0 else [(-70, 8, 20), (-30, 6, 9), (8, 7, 17), (44, 6, 7), (88, 7, 15)]
    top = melt(dome, mid - 180, mid + 180, 88, 8, [(mid + a, w, ln) for a, w, ln in drips], 5, 24, .012, .016)
    b.add(top, PAINT, up, at=name, color=hot(.045, -.030))
    p = dome(mid, 88, .012)
    b.add(vm.cylinder(.030, .026, .018, 8, .004), BRASS, up, at=name, local=tr(p.x, p.y - .006, p.z))
    if side > 0:
        # Nebula glass growing up through the plate.
        for a, e, ln, w, tilt in ((78, 44, .165, .035, 8), (112, 36, .125, .029, -14), (44, 34, .100, .025, 16), (84, 20, .090, .024, -6), (132, 52, .085, .022, -20)):
            p = dome(a, e, -.012)
            d = (p - Vector((-.02, -.06, 0))).normalized() + Vector((0, .15, 0))
            b.add(k.crystal(ln, w, 6, 0, .12), PAINT, up, at=name, local=k.place(p, d) @ rot(z=tilt * 4), color=k.fade("5A3796", "DCC4FF", 0, ln), flat=True)
        for a, e in ((60, 46), (98, 30), (112, 50)):
            p = dome(a, e, .014)
            b.add(vm.ellipsoid(.026, .010, .026, 8, 4), SHARD, up, at=name, local=k.place(p, p) @ rot(x=90), ao=False)


def ladle(b, hand, side):
    """A gloved fist on the bail of a fireclay ladle, full of molten metal."""
    h = b.bone(hand)
    add = lambda bm, role, local=None, **kw: b.add(bm, role, h, at=hand, local=local, **kw)
    # The rod runs across her; the fist closes over it from behind.
    add(k.fist(-side, .026), STRAP, rot(y=-90 * side) @ vm.scl(1.45, 1.45, 1.35) @ tr(0, 0, 0))
    bail = [(-.172, -.150, 0), (-.176, -.090, 0), (-.150, -.028, 0), (-.095, 0, 0), (.095, 0, 0), (.150, -.028, 0), (.176, -.090, 0), (.172, -.150, 0)]
    add(vm.tube(bail, .015, 7), IRON)
    top, r = -.120, .158
    prof = [(.0, -.335), (.088, -.335), (.098, -.325), (.128, -.285), (.150, -.225), (.162, -.165), (.168, top - .006), (.162, top), (.146, top), (.140, top - .008), (.138, -.160)]
    bm = vm.lathe(prof, 20, False, False)

    def lip(v):
        # The rim pulled out into a spout at the front.
        f = max(0.0, v.z / max(1e-6, math.hypot(v.x, v.z))) ** 10 * smoothstep(-.215, top, v.y)
        return Vector((v.x, v.y - .012 * f, v.z * (1 + .30 * f)))
    vm.deform(bm, lip)
    clay, soot = k.srgb("EEDFC4"), k.srgb("77614F")
    add(bm, PAINT, color=lambda co: tuple(clay + (soot - clay) * max(smoothstep(-.150, top, co[1]) * .8, smoothstep(-.27, -.335, co[1]))))
    add(vm.deform(vm.cylinder(.144, .144, .012, 20), lambda v: Vector((v.x, v.y, v.z * (1.12 if v.z > .1 else 1)))), MOLTEN, tr(0, -.146, 0), ao=False)
    # An iron band, trunnions, and a run of metal over the spout.
    add(vm.band(-.246, -.214, .160, .163, 2, .014, 20), IRON)
    for s in (-1, 1):
        add(vm.cylinder(.026, .022, .032, 10, .004), BRASS, tr(.156 * s, -.150, 0) @ rot(z=-90 * s))
    add(vm.tube([(0, -.128, .184), (.002, -.136, .218), (.003, -.165, .216), (.003, -.205, .188), (.004, -.258, .164)], .012, 6, [.016, .015, .012, .009, .014]), MOLTEN, ao=False)


# ------------------------------------------------------------------ the glass ring

def ring(b):
    """Five broken arcs of violet glass and the shards between them."""
    g = b.bone("_ring")
    add = lambda bm, role, local=None, **kw: b.add(bm, role, g, at="_ring", local=local, **kw)
    R = .90
    for i in range(5):
        c = i * 72.0
        pts, secs = [], []
        for j in range(12):
            a = math.radians(c + lerp(12, 60, j / 11))
            w = .026 * math.sin(math.pi * lerp(.06, .94, j / 11)) ** .5
            pts.append((math.cos(a) * R, 0, math.sin(a) * R))
            secs.append([(-w, 0), (0, .55 * w), (w, 0), (0, -.55 * w)])
        add(k.sweep(pts, (0, 1, 0), secs), RING, ao=False, flat=True)
        # A big cut shard in each gap, and two glowing slivers.
        m = rot(y=-c) @ tr(R, 0, 0) @ rot(z=(14, -10, 20, -16, 6)[i]) @ rot(x=(8, 16, -14, 4, -10)[i])
        ln = (.150, .120, .165, .125, .140)[i]
        pts = [(0, ln, 0), (0, -ln * .85, 0)] + [(math.cos(q) * .050, y, math.sin(q) * .062) for y, o in ((ln * .28, 0), (-ln * .22, .5)) for q in [math.tau * (n + o) / 5 for n in range(5)]]
        add(k.shard(pts, .004), PAINT, m, color=k.fade("7046B8", "E6D2FF", -ln * .8, ln * .8, 1), flat=True)
        for d, y, s in ((9, .050, .055), (-10, -.045, .045)):
            q = rot(y=-(c + d)) @ tr(R + .02, y, 0) @ rot(z=30 * (1 if d > 0 else -1), x=20)
            add(k.shard([(0, s, 0), (0, -s, 0), (.018, 0, 0), (-.014, .01, .014), (-.010, 0, -.018)], 0), SHARD, q, ao=False, flat=True)


def build(b: vm.Build):
    hips, torso = b.bone("hips"), b.bone("torso")
    thighs = b.leg("leg_l", -.46, -.86)[0], b.leg("leg_r", -.46, -.86)[0]
    body(b, hips, torso, thighs)
    for name, side in (("leg_l", 1), ("leg_r", -1)):
        leg(b, name, side)
    for name, side in (("arm_l", 1), ("arm_r", -1)):
        arm(b, name, side)
    helm(b, torso)
    ring(b)
