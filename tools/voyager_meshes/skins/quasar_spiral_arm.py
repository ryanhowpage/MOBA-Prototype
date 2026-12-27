"""Spiral Arm (Deep Space): Quasar as the queen of the Star Court.

A silver crown stands round her hood, a deep blue cape hangs from two winged
shoulder plates, and constellations are stitched into both. The galaxy behind
her shoulders is drawn by visuals/skins/quasar_spiral_arm.gdshader on a disc
its model script adds; the bright stars in front of and behind it are here.
"""

import math

import bmesh
import numpy as np
import vm
from mathutils import noise
from skinkit import Skin
from vm import Vector, lerp, rot, smoothstep, tr
from voyagers import o6kit as k
from voyagers import quasar as q

SILVER, STEEL = "DCE6FFm", "8FA2D8m"
NAVY, BLUE, DUSK = "141A4C", "26348C", "5B3A8E"
THREAD = "9DB4F2n"
STAR, STAR_BLUE, STAR_PINK = "FFFFFFg", "BFD8FFg", "FFD0F0g"


def star(size, back=False, thick=.22):
    """A sharp four-pointed star that faces +Z, raised in the middle; closed
    behind only where that can be seen."""
    bm = bmesh.new()
    rim = []
    for i in range(8):
        r = size * (1.0 if i % 2 == 0 else .26)
        a = math.pi * i / 4 + math.pi / 2
        rim.append(bm.verts.new((r * math.cos(a), r * math.sin(a), 0)))
    for side in (1, -1) if back else (1,):
        top = bm.verts.new((0, 0, side * size * thick))
        for a, c in zip(rim, rim[1:] + rim[:1]):
            bm.faces.new((a, c, top) if side > 0 else (c, a, top))
    bm.normal_update()
    return bm


def gem(size):
    bm = bmesh.new()
    rim = [bm.verts.new(p) for p in ((size, 0, 0), (0, 0, -size), (-size, 0, 0), (0, 0, size))]
    for y in (size, -size):
        top = bm.verts.new((0, y, 0))
        for a, c in zip(rim, rim[1:] + rim[:1]):
            bm.faces.new((a, c, top) if y > 0 else (c, a, top))
    return bm


def rounded(rules):
    return {i: w for i, w in rules.items() if w > 0}


# ------------------------------------------------------------------ crown

def crown(s):
    p = s.on("_crown", like="head")
    m = tr(0, .142, -.012) @ rot(x=-5)
    spires, per = 8, 6
    n = spires * per

    def height(i):
        cell = (i + per / 2) % per / per * 2 - 1
        which = int((i + per / 2) // per) % spires
        tall = (.235 if which == 0 else .185) if which % 2 == 0 else .110
        return .046 + tall * (1 - abs(cell)) ** 1.7

    def at(i, v):
        a = 2 * math.pi * i / n
        y = v * height(i % n)
        r = .184 + .030 * (y / .2) ** 1.4
        return (math.sin(a) * r, y, math.cos(a) * r * 1.02)
    rows = [[at(i, v) for v in (0, .16, .45, 1)] for i in range(n + 1)]
    out, lin = k.shell(rows, .012)
    shine = lambda co: tuple(k.srgb("8FA2D8") + (k.srgb("F2F6FF") - k.srgb("8FA2D8")) * smoothstep(.0, .16, co.y))
    p.b.add(vm.moved(out, p.place @ m), "rgb:FFFFFF+metal+ink", p.w, at=p.at, color=lambda co: shine((p.place @ m).inverted() @ co))
    p.add(lin, "4A5AA0n", m)
    for y, r in ((.004, .0085), (.046, .0065)):
        p.add(vm.torus(.187 + y * .1, r, 32, 4), SILVER, m @ tr(0, y, 0))
    # A star on every point, sapphires round the band.
    for w in range(spires):
        i = w * per
        a = 360.0 * w / spires
        x, y, z = at(i, 1)
        size = .046 if w == 0 else .030 if w % 2 == 0 else .019
        p.add(star(size, True), STAR if w % 2 == 0 else STAR_BLUE, m @ tr(x, y + size * .4, z) @ rot(y=a), flat=True)
        b = math.radians(a + 22.5)
        p.add(vm.ellipsoid(.013, .013, .008, 6, 4), "5C86FFg" if w % 2 else STAR_PINK, m @ tr(math.sin(b) * .191, .025, math.cos(b) * .194) @ rot(y=a + 22.5))


# ------------------------------------------------------------------ shoulders

def shoulders(s):
    b = s.b
    torso = b.bone("torso")
    for side, name in ((1, "arm_l"), (-1, "arm_r")):
        upper = b._bone_index[(b.path(name), "upper")]

        def rule(co, upper=upper):
            t = smoothstep(.18, .30, abs(co[0])) * .5
            return rounded({torso: 1 - t, upper: t})
        p = s.on("torso", rule)
        for layer, (grow, drop, wing, paint) in enumerate(((1.04, -.052, .085, BLUE), (1.10, .0, .125, None))):
            def at(u, v, off=0.0):
                th = math.radians(lerp(-32, 104, v))
                r = 1.0 - .30 * abs(u) ** 2.4 * v
                x = .258 + .122 * grow * math.sin(th) * r + off * math.sin(th)
                y = .652 + drop + .100 * grow * math.cos(th) + off * math.cos(th)
                z = -.010 + .168 * grow * math.sin(math.radians(u * 78)) * (.72 + .28 * math.sin(math.pi * min(v * 1.2, 1)))
                y -= .050 * abs(u) ** 2.2
                tip = max(0.0, (v - .62) / .38) ** 1.5 * (1 - abs(u)) ** 1.5
                return Vector((side * (x + wing * tip), y + wing * .62 * tip, z))
            us = [-1, -.72, -.45, -.22, 0, .22, .45, .72, 1]
            vs = [0, .2, .4, .6, .75, .88, 1] if paint is None else [.55, .7, .88, 1]
            out, lin = k.shell([[at(side * u, v) for v in vs] for u in us], .012)
            if paint is None:
                shine = lambda co: tuple(k.srgb("7F92CC") + (k.srgb("F0F5FF") - k.srgb("7F92CC")) * smoothstep(.58, .76, co.y))
                b.add(out, "rgb:FFFFFF+metal+ink", rule, at="torso", color=shine)
            else:
                p.add(out, paint)
            p.add(lin, "0E1238n")
            edge = [at(u, 1, .004) for u in (-1, -.86, -.72, -.45, -.22, -.08, 0, .08, .22, .45, .72, .86, 1)]
            p.add(vm.tube(edge, .0072, 4), SILVER if layer == 0 else STEEL)
        # Enamel between two engraved lines, and a star set in it.
        for v in (.30, .56):
            p.add(vm.tube([at(u, v, .003) for u in np.linspace(-.86, .86, 9)], .0044, 3), "3E57C8n")
        c, d = at(0, .43, .008), at(0, .47, .008) - at(0, .39, .008)
        out = Vector((side * abs(d.y), abs(d.x), 0))
        p.add(star(.050), STAR, k.place(c, out), flat=True)
        # The clasp that holds the cape.
        c = Vector((side * .150, .665, .118))
        m = k.place(c, (side * .35, .35, 1))
        p.add(vm.lathe([(.038, -.008), (.042, .002), (.034, .010), (.0, .012)], 12), SILVER, m @ rot(x=90))
        p.add(star(.030), STAR_BLUE, m @ tr(0, 0, .014), flat=True)


# ------------------------------------------------------------------ cape

TOP, LONG = .742, 1.40


def cape_at(u, t, off=0.0):
    """Torso space: u -1 to 1 across (her right to her left), t 0 to 1 down."""
    wrap = u * lerp(1.0, .82, t)
    wide = lerp(.255, .640, t ** .8)
    fold = (math.cos(u * 10.5 + .4) + .35 * math.cos(u * 21)) * .030 * t ** .8
    x = math.sin(wrap * 1.25) / math.sin(1.25) * wide
    z = lerp(-.150, -.455, t ** .85) + (1 - math.cos(wrap * 1.25)) * lerp(.23, .30, t) - fold - off
    y = TOP - .045 * abs(u) ** 2 * (1 - t) - LONG * t + .05 * u * u * t
    return Vector((x, y, z))


CONSTELLATIONS = [
    # (stars as (u, t, size), lines between them)
    ([(-.62, .60, .7), (-.50, .55, .9), (-.36, .57, .7), (-.24, .63, 1.1), (-.20, .72, .8), (-.36, .755, .9), (-.42, .67, .7)], [(0, 1), (1, 2), (2, 3), (3, 4), (4, 5), (5, 6), (6, 3)]),
    ([(.18, .66, .8), (.30, .60, 1.2), (.42, .66, .8), (.55, .60, .9), (.68, .68, 1.1)], [(0, 1), (1, 2), (2, 3), (3, 4)]),
    ([(-.70, .82, .9), (-.52, .84, .7), (-.02, .80, 1.2), (.10, .75, .7), (.14, .84, .8), (-.14, .845, .7)], [(0, 1), (5, 2), (2, 3), (2, 4)]),
]


def cape(s):
    p = s.on("_cape", like="torso")
    nx, ny = 26, 11
    out, lin = k.shell([[cape_at(-(i / nx * 2 - 1), j / ny) for j in range(ny + 1)] for i in range(nx + 1)], .010)

    def night(co):
        v = (TOP - co.y) / LONG
        n = .5 + .5 * noise.noise(Vector((co.x * 3.2, co.y * 3.2, 4.0)))
        c = k.srgb("0E1240") * (1 - v) + k.srgb("22318F") * v
        return tuple(c + (k.srgb("4A3AA8") - c) * smoothstep(.45, .85, n) * smoothstep(.25, .8, v))
    base = p.place
    s.b.add(vm.moved(out, base), "rgb:FFFFFF+ink", p.w, at=p.at, color=lambda co: night(base.inverted() @ co))
    p.add(lin, lambda co: tuple(k.srgb("3A2A70") * (1 - (t := (TOP - co.y) / LONG)) + k.srgb("7A4CB4") * t))
    # Silver hem and sides, then the team line above it.
    hem = [cape_at(-1, t, .0) for t in np.linspace(.04, .94, 8)] + [cape_at(u, 1, .0) for u in np.linspace(-1, 1, 31)] + [cape_at(1, t, .0) for t in np.linspace(.94, .04, 8)]
    p.add(vm.tube(hem, .0105, 4), SILVER)
    p.add(k.sweep([cape_at(u, .915, .009) for u in np.linspace(-.93, .93, 29)], (0, 1, 0), k.ring_pts(.0165, .009, 4)), "team")
    for stars, lines in CONSTELLATIONS:
        for a, c in lines:
            (u0, t0, _), (u1, t1, _) = stars[a], stars[c]
            p.add(vm.tube([cape_at(lerp(u0, u1, f), lerp(t0, t1, f), .0125) for f in (0, .33, .67, 1)], .0036, 3), THREAD)
        for u, t, size in stars:
            c = cape_at(u, t, .016)
            across, down = cape_at(u + .02, t) - cape_at(u - .02, t), cape_at(u, t + .02) - cape_at(u, t - .02)
            out = across.cross(down)
            p.add(star(.030 * size), STAR if size > .85 else STAR_BLUE, k.place(c, out if out.z < 0 else -out), flat=True)
    # A silver collar bar across the back of the neck.
    p.add(vm.tube([cape_at(u, .0, .004) for u in np.linspace(-1, 1, 11)], .013, 6), SILVER)


# ------------------------------------------------------------------ robe

def robe(s):
    p = s.on("robe")
    thighs = [b_i for b_i in (s.b._bone_index[(s.b.path(n), "thigh")] for n in ("leg_l", "leg_r"))]
    bone = s.b.bone("robe")

    def rule(co):
        low = smoothstep(-.12, -.65, co[1]) * .25
        left = smoothstep(-.12, .12, co[0])
        return rounded({bone: 1 - low, thighs[0]: low * left, thighs[1]: low * (1 - left)})
    p = s.on("robe", rule)
    at = lambda d, t: q.skirt_pt(d, t, .010)
    out = lambda d, t: at(d, t) - q.skirt_pt(d, t, -.05)
    charts = [
        ([(48, .50, .8), (60, .58, 1.0), (56, .70, .8), (72, .76, 1.2), (88, .68, .9), (100, .78, .8)], [(0, 1), (1, 2), (2, 3), (3, 4), (4, 5)]),
        ([(-50, .80, .9), (-46, .66, 1.2), (-62, .60, .8), (-78, .66, 1.0), (-74, .79, .8), (-96, .56, .8)], [(0, 1), (1, 2), (2, 3), (3, 4), (3, 5), (4, 0)]),
    ]
    for stars, lines in charts:
        for a, c in lines:
            p.add(vm.tube([at(lerp(stars[a][0], stars[c][0], f), lerp(stars[a][1], stars[c][1], f)) for f in (0, .33, .67, 1)], .0040, 3), THREAD)
        for d, t, size in stars:
            p.add(star(.034 * size), STAR if size > .85 else STAR_BLUE, k.place(at(d, t), out(d, t)), flat=True)
    # Down the night sky of the underskirt: one falling line of stars.
    U = lambda x, t: q.skirt_pt(x * lerp(26, 50, t), t * .975, -.022)
    fall = [(.10, .20, .5), (-.30, .33, .7), (.25, .45, .8), (-.10, .58, 1.5), (.45, .68, .8), (-.45, .76, .9), (.10, .86, .8)]
    for a, c in zip(fall, fall[1:]):
        p.add(vm.tube([U(lerp(a[0], c[0], f), lerp(a[1], c[1], f)) for f in (0, .5, 1)], .0036, 3), THREAD)
    for x, t, size in fall:
        c = U(x, t)
        p.add(star(.032 * size), STAR if size > .75 else STAR_PINK, k.place(c + Vector((0, 0, .006)), (c.x, .1, c.z)), flat=True)


# ------------------------------------------------------------------ galaxy

def galaxy(s):
    """The stars nearest to us, in and around the disc; it turns round Z."""
    p = s.on("_galaxy")
    rng = np.random.default_rng(7)
    for i in range(64):
        if i < 46:
            r = lerp(.30, .97, rng.random() ** .8)
            a = 2 * math.pi * (i % 3) / 3 + math.log(r / .26) / .42 + rng.normal(0, .13)
            z = rng.normal(0, .022)
        else:
            r, a, z = rng.uniform(.25, .95), rng.uniform(0, 2 * math.pi), rng.normal(0, .06)
        size = .008 + .014 * rng.random() ** 3
        p.add(gem(size), (STAR, STAR_BLUE, STAR_PINK)[rng.integers(3)], tr(r * math.cos(a), r * math.sin(a), z))


def build(b):
    s = Skin(b, __file__)
    s.body(drop=["@_jets", "@_jar", "rig", 4, *range(5, 16), *range(18, 36), *range(115, 119), *range(172, 178)])
    crown(s)
    shoulders(s)
    cape(s)
    robe(s)
    galaxy(s)
    b.keep_part("_disc")
