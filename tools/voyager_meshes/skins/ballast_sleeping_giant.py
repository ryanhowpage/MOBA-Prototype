"""Sleeping Giant (Flagship): Ballast.

A mossy boulder of a man with a hill on his back where the freight was. At
level 6 the woods on the hill and on his shoulders wake up; at level 12 there is
a whole village up there, terraced round a church, with a mill that turns, a
stream, sheep and lit windows. He keeps his visor half shut throughout.
"""

import math
import random

import vm
from skinkit import Skin
from skins import _stones as st
from skins import _worlds as w
from vm import Vector, lerp, rot, scl, smoothstep, tr
from voyagers import o6kit as k

DARK, LIGHT = "6E5D45", "D3C49C"
MOSS = ("44702F", "A2C956")
GRASS = ("4C8A34", "B7DB5C")
BARK = "6A4A30"
RX, RZ = .47, .30


def stone(p, seed, r, at=(0, 0, 0), turn=(0, 0, 0), moss=.4, cols=14, rows=7, band=None, tone=None):
    bm, paint = st.river(seed, r, *(tone or (DARK, LIGHT)), band=band, moss=moss, cols=cols, rows=rows, rough=.13)
    p.add(bm, paint, tr(*at) @ rot(*turn))


def body(s, form):
    moss = (.34, .46, .40)[form - 1]
    p = s.on("torso")
    stone(p, 3, (.385, .40, .255), (0, .38, .015), moss=moss * .8, cols=20, rows=10, band="D8D0B4")
    stone(p, 4, (.320, .16, .225), (0, -.04, 0), moss=.1, cols=16)
    stone(p, 5, (.20, .085, .19), (0, .74, .04), moss=.1)
    for q in (-1, 1):
        stone(p, 7 + q, (.165, .150, .215), (.285 * q, .80, -.01), (0, 0, -12 * q), moss=.62)
    # A belt of roots with the team's light in it.
    s.band("torso", (0, .16, .010), .372, (1, .70), thick=.020)
    for y, r in ((.122, .372), (.198, .384)):
        pts = [Vector((r * math.sin(a), y + .012 * math.sin(a * 5 + y * 40), .01 + r * .70 * math.cos(a))) for a in (math.tau * i / 28 for i in range(29))]
        p.add(vm.tube(pts, .016, 5), BARK)
    # A carved sun on his chest that is older than he is.
    m = tr(0, .50, .262) @ rot(x=-8)
    p.add(vm.moved(vm.torus(.066, .012, 18, 5), m @ rot(x=90)), "tint")
    for i in range(8):
        w.bare(p, k.bar(.012, .034, .012), "EFE7C8", m @ rot(z=45 * i) @ tr(0, .098, -.004), flat=True)
    # The team's marks on his back, under the hill, and on his chest.
    for q in (-1, 1):
        p.add(k.bar(.026, .13, .02), "team", tr(.215 * q, .47, .246) @ rot(y=24 * q, z=8 * q), flat=True)
    for name, q in (("l", 1), ("r", -1)):
        a = s.on("arm_" + name)
        stone(a, 20 + q, (.118, .20, .120), (0, -.17, 0), moss=.12)
        stone(a, 23 + q, (.140, .155, .145), (.012 * q, -.45, .005), moss=moss * .8, band="D8D0B4")
        stone(a, 26 + q, (.092, .085, .115), (.03 * q, -.635, .02), moss=0)
        for i in range(3):
            stone(a, 30 + i, (.036, .040, .040), (.03 * q + (i - 1) * .055, -.668, .098), moss=0, cols=9, rows=5)
        stone(a, 33, (.034, .044, .040), (-.055 * q, -.62, .075), moss=0, cols=9, rows=5)
        s.band("arm_" + name, (.010 * q, -.305, 0), .120, thick=.016)
        g = s.on("leg_" + name)
        stone(g, 40 + q, (.135, .185, .140), (0, -.16, 0), moss=.18)
        stone(g, 43 + q, (.142, .180, .145), (0, -.545, .015), moss=moss * .7, band="D8D0B4")
        stone(g, 46 + q, (.145, .085, .200), (0, -.765, .050), moss=.16)
        for i in range(3):
            stone(g, 50 + i, (.042, .040, .050), ((i - 1) * .085, -.805, .215 - .02 * abs(i - 1)), moss=0, cols=9, rows=5)
        tufts(g, 60 + q, [(.10 * math.sin(a), -.70, .015 + .10 * math.cos(a)) for a in (0, 1.2, 2.4, 3.8, 5.1)], .07)


def tufts(p, seed, spots, h, tones=GRASS):
    """Blades of grass, one piece."""
    rng, parts = random.Random(seed), []
    for x, y, z in spots:
        for _ in range(4):
            lean, a, t = rng.uniform(8, 34), rng.uniform(0, 360), h * rng.uniform(.6, 1.1)
            parts.append(vm.moved(k.shard([(-.010, 0, 0), (.010, 0, 0), (0, 0, .008), (0, t, 0)], 0), tr(x, y, z) @ rot(y=a) @ rot(z=lean)))
    ys = [q[1] for q in spots]
    w.bare(p, vm.merge(*parts), w.rise(tones[0], tones[1], min(ys), max(ys) + h), flat=True)


def head(s, form):
    """A sealed stone helmet: a slit of visor with two sleepy lights in it."""
    h = s.on("head")
    stone(h, 70, (.158, .172, .165), (0, .012, -.004), moss=0, cols=20, rows=10)
    # Two slabs of brow and cheek with the dark visor between them.
    h.add(vm.moved(vm.ellipsoid(.140, .048, .070, 14, 6), tr(0, .000, .115)), "1A2026")
    for q in (-1, 1):
        h.add(vm.ellipsoid(.033, (.010, .015, .020)[form - 1], .014, 10, 6), "core", tr(.058 * q, .002, .176) @ rot(y=17 * q))
    stone(h, 71, (.160, .040, .075), (0, .055, .122), (10, 0, 0), moss=0, cols=16, rows=6, tone=("5C584E", "A9A48F"))
    stone(h, 72, (.036, .040, .036), (0, -.018, .188), moss=0, cols=9, rows=5)
    # Moss for hair, and eyebrows of it.
    cap = k.sculpt(lambda q: k.ell(q, (0, .085, -.025), (.168, .110, .165)) + st.wobble(9, .016, 2.2)(q), (0, .085, -.02), [22.5 * i for i in range(16)], [-24, -6, 10, 28, 46, 64, 84], .6)
    h.add(cap, w.rise(MOSS[0], MOSS[1], .02, .19))
    for q in (-1, 1):
        h.add(vm.ellipsoid(.055, .022, .026, 8, 5), MOSS[1], tr(.066 * q, .072, .182) @ rot(y=20 * q, z=-10 * q))
    # The beard hangs on its own joint, so that he can yawn.
    b = s.on("_beard", like="head")
    rng = random.Random(5)
    for i in range(7):
        u = (i - 3) / 3
        ln = (.17 - .075 * abs(u)) * (1, 1.12, 1.3)[form - 1]
        x, z = .125 * u, .165 - .085 * u * u
        pts = [Vector((x, -.062 - .01 * abs(u), z)), Vector((x * 1.05, -.062 - ln * .5, z + .035)), Vector((x * .8 + rng.uniform(-.015, .015), -.062 - ln, z + .020))]
        w.vine(b, pts, .036, .006, w.rise(MOSS[0], MOSS[1], -.25, -.06), segs=6)
    if form > 1:
        for i in range(form * 3):
            a = i * 2.4
            flower(b, tr(.085 * math.sin(a), -.115 - .028 * (i % 3), .222 - abs(math.sin(a)) * .045), .020, ("FFFFFF", "FFD84A", "FF9AC0", "9AD0FF")[i % 4])


def flower(p, at, r, color):
    for i in range(5):
        w.bare(p, vm.ellipsoid(r * .55, r * .30, r * .55, 5, 3), color, at @ rot(z=72 * i) @ tr(0, r * .75, 0))
    w.bare(p, vm.ellipsoid(r * .42, r * .42, r * .42, 5, 3), "FFC23A" if color != "FFD84A" else "B5702E", at @ tr(0, 0, r * .2))


def mushroom(p, at, h, cap="D8553A", glow=None):
    p.add(vm.cylinder(h * .14, h * .10, h * .8, 6), "F4EBD8", at)
    p.add(vm.lathe([(h * .20, h * .62), (h * .44, h * .66), (h * .38, h * .88), (h * .16, h * 1.02), (.001, h * 1.05)], 9, True, False), glow or cap, at)
    if not glow:
        for i in range(4):
            w.bare(p, vm.ellipsoid(h * .06, h * .03, h * .06, 5, 3), "FFF4DC", at @ rot(y=95 * i) @ tr(0, h * .90, h * .27) @ rot(x=35))


# ---------------------------------------------------------------- what he carries

def hang(s, form):
    """A brass bell at his left hip, something that lives there at his right."""
    p = s.on("_hook")
    p.add(vm.tube([Vector((0, .02, 0)), Vector((0, -.13, 0))], .009, 5), BARK)
    p.add(vm.lathe([(.070, -.262), (.060, -.235), (.046, -.17), (.026, -.135), (.001, -.125)], 12, True, False), "D9A33Cm")
    p.add(vm.ellipsoid(.018, .022, .018, 7, 5), "7A5530", tr(0, -.268, 0))
    p = s.on("_ledger")
    p.add(vm.tube([Vector((0, .02, 0)), Vector((0, -.10, 0))], .008, 5), BARK)
    if form == 1:
        p.add(vm.ellipsoid(.055, .062, .045, 9, 6), "A97C46", tr(0, -.16, 0))
        p.add(vm.torus(.030, .010, 10, 5), "6E2F26", tr(0, -.108, 0))
        tufts(p, 3, [(0, -.11, 0), (.012, -.11, 0)], .08)
    elif form == 2:
        w.cottage(p, tr(0, -.25, 0), .11, .11, .10, "C98A4E", "5A7E3A", glass="1B2440", chimney=False, windows=False)
        w.bare(p, vm.moved(vm.cylinder(.022, .022, .006, 9), rot(x=90)), "2A1A14", tr(0, -.19, .050))
        w.bird(p, tr(.04, -.10, .02) @ rot(y=40), .09, "5FA8E8")
    else:
        p.add(vm.lathe([(.042, -.24), (.048, -.225), (.048, -.215)], 8), "3A3238")
        p.add(vm.lathe([(.036, -.215), (.044, -.17), (.030, -.125)], 8), "var:_house_mats[4]")
        p.add(vm.lathe([(.050, -.130), (.030, -.105), (.006, -.09)], 8), "3A3238", flat=True)


def team_ring(s, y, r=1.0, tilt=0):
    s.band("_crate", (0, y, 0), RX * r, (1, RZ / RX), (0, 0, tilt), .022)


def boulder(s):
    p = s.on("_crate")
    stone(p, 81, (.455, .400, .285), (0, -.210, 0), (0, 0, 4), moss=.42, cols=26, rows=12, band="EFE4C4")
    stone(p, 82, (.345, .270, .245), (-.050, .285, -.005), (0, 0, -9), moss=.56, cols=20, rows=10)
    stone(p, 84, (.165, .145, .185), (.285, .200, .020), (0, 20, -16), moss=.60)
    stone(p, 83, (.17, .13, .17), (.27, -.47, -.09), (0, 0, -10), moss=.2)
    team_ring(s, -.16, 1.015, 4)
    # Old carved marks: one glows when he heaves.
    for z, r in ((-1, 180), (1, 0)):
        m = tr(-.04, .27, 0) @ rot(y=r) @ tr(0, 0, .245)
        pts = [Vector((math.cos(a) * (.028 + .017 * a), math.sin(a) * (.028 + .017 * a), 0)) for a in (i * .52 for i in range(17))]
        p.add(vm.tube(pts, .011, 5), "var:_load_mat", m)
    # Ferns, mushrooms and one hopeful sapling.
    for i, (x, y, z, h) in enumerate(((.30, .325, .08, .15), (.37, .30, .03, .10), (.23, .335, .12, .09), (-.37, .10, .10, .13), (-.40, .09, -.02, .09), (.32, .10, -.19, .11), (-.28, .10, -.20, .13))):
        mushroom(p, tr(x, y, z) @ rot(z=-14 if x > 0 else 14), h)
    w.oak(s.on("_woods[0]", like="_crate"), tr(-.06, .525, 0), .27, GRASS, 4, 4)
    tufts(p, 9, [(-.16, .52, .05), (.10, .50, .06), (.02, .52, -.10), (-.26, .45, .05), (-.38, .10, .02), (.40, .24, -.08), (.20, .32, -.05)], .11)
    trail(s, 1)
    snail(p, tr(-.16, .42, .200) @ rot(x=-50, z=30))


def snail(p, at):
    p.add(vm.ellipsoid(.014, .010, .050, 7, 4), "E8C99A", at @ tr(0, .008, .010))
    p.add(vm.moved(vm.torus(.018, .013, 10, 6), rot(z=90)), "B5562E", at @ tr(0, .032, -.004))


def trail(s, form):
    """Ivy, hanging where the straps hung."""
    q = s.on("_straps")
    rng = random.Random(4)
    for x, ln in ((-.28, .38), (-.16, .24), (.10, .30), (.27, .34)):
        pts = [Vector((x + .02 * math.sin(i * 1.7), .02 - ln * i / 5, -.012 * i / 5)) for i in range(6)]
        q.add(vm.tube(pts, .008, 5), BARK)
        ls = []
        for i in range(1, 11):
            t = i / 10
            ls.append(vm.moved(k.shard([(0, .030, 0), (.024, 0, 0), (0, -.030, 0), (-.024, 0, 0), (0, 0, .012), (0, 0, -.006)], 0), tr(x + .024 * (1 if i % 2 else -1), .02 - ln * t, -.018) @ rot(y=180, z=rng.uniform(0, 360))))
        w.bare(q, vm.merge(*ls), w.rise(MOSS[0], MOSS[1], -.35, .05), flat=True)


LEVELS = [(0.0, .335), (.34, .325), (.385, .11), (.66, .095), (.715, -.135), (.95, -.150), (1.0, -.20), (.985, -.36), (.90, -.50), (.70, -.60), (0, -.62)]


def hill(p, seed, levels, tones, steep=("8A7A5E", "5E5342"), n=34):
    """A hill of (share of its width, height) steps, grass on what is flat."""
    noise = w.Noise(seed, 1.6, 2)

    def pt(a, q, y):
        x, z = math.sin(a), math.cos(a)
        r = (abs(x) ** 2.6 + abs(z) ** 2.6) ** (-1 / 2.6)
        wob = 1 + .075 * noise((x * 1.1, y * 1.5, z * 1.1)) * (1 if q < .97 else .3)
        return Vector((x * r * q * RX * wob, y + .018 * noise((x * 2, 3, z * 2)) * (q > .1), z * r * q * RZ * wob))
    bm = vm.bmesh.new()
    rings = [[bm.verts.new(pt(math.tau * i / n, q, y)) for i in range(n)] if q > 0 else [bm.verts.new((0, y, 0))] for q, y in levels]
    for a, c in zip(rings, rings[1:]):
        for i in range(n):
            j = (i + 1) % n
            f = [a[i % len(a)], a[j % len(a)], c[j % len(c)], c[i % len(c)]]
            f = [v for q, v in enumerate(f) if v not in f[:q]]
            bm.faces.new(f)
    vm.bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    flats = [y for q, y in levels if y > -.17]
    g0, g1, e0, e1 = (w.rgb(c) for c in (*tones, *steep))

    def paint(co):
        near = min(abs(co[1] - y) for y in flats)
        up = smoothstep(-.7, .5, co[1])
        grass = w.blend(g0, g1, up * .8 + .25 * noise((co[0] * 6, 1, co[2] * 6)))
        earth = w.blend(e1, e0, .5 + .5 * math.sin(co[1] * 46))
        return w.blend(grass, earth, smoothstep(.026, .040, near) if co[1] > -.22 else 1.0)
    p.add(bm, paint)
    return pt


def ledge(level, deg, q):
    """A place on terrace 0 (low), 1 or 2 (top): `deg` round it, facing out."""
    a = math.radians(deg)
    x, z = math.sin(a), math.cos(a)
    r = (abs(x) ** 2.6 + abs(z) ** 2.6) ** (-1 / 2.6)
    return tr(x * r * q * RX, (-.150, .092, .322)[level], z * r * q * RZ) @ rot(y=deg)


def waking(p, at, h, seed, side):
    """A tree with its eyes just open and two arms of branches."""
    p.add(vm.lathe([(h * .15, 0), (h * .085, h * .10), (h * .075, h * .42), (h * .10, h * .52)], 8), BARK, at)
    for q in (-1, 1):
        p.add(vm.ellipsoid(h * .020, h * .026, h * .014, 6, 4), "core", at @ tr(q * h * .034, h * .30, h * .078))
        pts = [Vector((q * h * .05, h * .36, 0)), Vector((q * h * .19, h * .40, h * .03)), Vector((q * h * .27, h * (.54 if q == side else .30), h * .05))]
        p.add(vm.tube(pts, h * .024, 5, [h * .030, h * .022, h * .008]), BARK, at)
        p.add(vm.ellipsoid(h * .07, h * .055, h * .07, 7, 4), MOSS[1], at @ tr(*pts[-1]))
    rng = random.Random(seed)
    for i in range(6):
        a = i * 2.4
        far = 0 if i == 0 else h * .17
        r = h * (.27 if i == 0 else rng.uniform(.15, .20))
        p.add(vm.ellipsoid(r, r * .85, r, 9, 5), w.rise(GRASS[0], GRASS[1], -r * .7, r * .8), at @ tr(math.sin(a) * far, h * (.74 if i == 0 else rng.uniform(.58, .80)), math.cos(a) * far))


def forest(s):
    p = s.on("_crate")
    levels = [(0, .12), (.30, .11), (.55, .045), (.80, -.075), (.95, -.150), (1.0, -.22), (.985, -.38), (.90, -.51), (.70, -.60), (0, -.62)]
    hill(p, 2, levels, GRASS, ("9A958A", "5E5A52"))
    team_ring(s, -.30, 1.01, 3)
    for x, y, z, h, c in ((0, .08, .03, .52, 0), (-.20, .02, .06, .44, 1), (.20, .02, -.02, .46, 0), (-.34, -.10, -.04, .36, 1), (.35, -.10, .06, .36, 1), (-.09, .02, -.15, .42, 1), (.12, .01, -.17, .36, 0), (.06, .01, .18, .34, 1), (-.24, -.09, -.17, .30, 0), (.30, -.11, -.15, .30, 0)):
        w.pine(s.on("_woods[%d]" % (x <= 0), like="_crate"), tr(x, y, z) @ rot(y=x * 400), h, (("1F5638", "4FA05A"), ("2E6A34", "7FBE52"))[c])
    for x, y, z in ((-.40, -.17, .12), (.41, -.17, -.05), (-.05, -.10, -.255), (.17, -.10, .255)):
        mushroom(p, tr(x, y, z), .09, glow="var:_load_mat")
    for i in range(9):
        a = i * 40 + 12
        q = ledge(0, a, .93)
        flower(p, q @ tr(0, -.02, .045), .021, ("FFFFFF", "FFD84A", "FF9AC0", "9AD0FF")[i % 4])
    tufts(p, 12, [tuple(ledge(0, 30 * i + 5, .90).translation) for i in range(12)], .075)
    roots(p)
    trail(s, 2)
    for i, (q, x, h) in enumerate(((1, .29, .44), (-1, -.29, .47))):
        waking(s.on("_trees[%d]" % i), tr(0, -.02, 0) @ rot(z=-6 * q), h, 3 + i, q)
    for i, (x, y, z, c) in enumerate(((.02, .04, .0, "FFFFFF"), (0, .0, .02, "FFD84A"), (0, 0, 0, "7FC4FF"))):
        w.bird(s.on("_birds[%d]" % i), tr(x, y, z), .15, c)


def roots(p):
    for a in range(0, 360, 45):
        r = math.radians(a + 10)
        w.vine(p, [Vector((math.sin(r + .12 * i) * RX * q, y, math.cos(r + .12 * i) * RZ * q)) for i, (q, y) in enumerate(((.97, -.22), (1.03, -.36), (.96, -.50), (.80, -.62)))], .024, .006, BARK)


def village(s):
    p = s.on("_crate")
    hill(p, 5, LEVELS, ("5A9A3A", "C2E268"), ("A99C86", "6E6454"))
    team_ring(s, -.285, 1.012, 0)
    # Six houses, each with a set of windows that can go dark by itself.
    walls = ("FFF1D0", "F6C9A0", "FFFFFF", "F2D98A", "DDEBF5", "FFE3D0")
    tiles = ("C24E36", "4A6FA8", "B8573A", "7A4A8E", "C24E36", "3E8A7A")
    homes = [(0, 62, .80, .165, 0), (0, -72, .82, .175, 1), (0, 14, .88, .150, 2), (0, 180, .86, .170, 1), (0, -28, .88, .135, 3), (0, 122, .84, .140, 0), (0, -128, .84, .145, 2),
             (1, 88, .50, .150, 3), (1, -40, .52, .125, 0), (1, 205, .52, .130, 3)]
    for i, (lv, deg, q, size, lamp) in enumerate(homes):
        w.cottage(p, ledge(lv, deg, q) @ tr(0, -.015, 0), size, size * .72, size * .84, walls[i % 6], tiles[(i * 5 + 1) % 6], "var:_house_mats[%d]" % lamp, seed=i)
    church(p, tr(-.045, .315, 0))
    # A stream from the church green down the front and back.
    for deg in (38, 218):
        pts = [ledge(2, deg, .30).translation + Vector((0, .008, 0)), ledge(2, deg, .36).translation + Vector((0, -.02, 0)), ledge(1, deg, .40).translation + Vector((0, .02, 0)), ledge(1, deg, .64).translation + Vector((0, .008, 0)), ledge(0, deg, .73).translation + Vector((0, .03, 0)), ledge(0, deg, .94).translation + Vector((0, .008, 0)), ledge(0, deg, 1.04).translation + Vector((0, -.12, 0)), ledge(0, deg, 1.0).translation + Vector((0, -.30, 0))]
        w.bare(p, vm.tube(pts, .022, 6), "7FC8F2")
        w.bare(p, vm.ellipsoid(.05, .012, .04, 8, 4), "FFFFFF", tr(*pts[-1]))
    for lv, deg, q, h in ((0, 40, .84, .17), (0, -100, .86, .19), (0, 96, .92, .16), (0, 150, .86, .16), (0, -155, .88, .18), (0, -5, .93, .12), (1, 20, .55, .15), (1, 150, .55, .17), (2, 120, .20, .15)):
        spot = ledge(lv, deg, q) @ tr(0, -.01, 0)
        (w.oak if deg % 3 else w.pine)(s.on("_woods[%d]" % (spot.translation.x <= 0), like="_crate"), spot, h)
    flock = s.on("_flock", like="_crate")
    for i, (lv, deg, q) in enumerate(((1, -80, .56), (1, -100, .52), (1, -66, .60), (0, -50, .93), (0, 78, .97))):
        w.sheep(flock, ledge(lv, deg, q) @ rot(y=70 + 50 * i), .062)
    # Stepping stones up to the church, and a fence.
    for i in range(7):
        t = i / 6
        lv, q = (0, lerp(.92, .76, t * 2)) if t < .5 else (1, lerp(.62, .42, t * 2 - 1))
        w.bare(p, k.bar(.045, .012, .030), "E8DEC4", ledge(lv, -6 + 5 * math.sin(i), q) @ tr(0, .008, 0), flat=True)
    posts = [vm.moved(k.bar(.012, .06, .012), ledge(1, -120 + 10 * i, .63) @ tr(0, .03, 0)) for i in range(7)]
    rails = [vm.tube([ledge(1, -120 + 10 * i, .63) @ Vector((0, y, 0)) for i in range(7)], .005, 4) for y in (.025, .048)]
    w.bare(p, vm.merge(*posts, *rails), "F4EBD8", flat=True)
    # The mill.
    mill = tr(.235, .100, .05)
    p.add(vm.lathe([(.078, -.02), (.052, .20), (.056, .205)], 9), "FFF6E2", mill, flat=True)
    p.add(vm.lathe([(.066, .200), (.045, .255), (.002, .285)], 9), "7A4A8E", mill, flat=True)
    p.add(w.panes([(mill @ rot(y=a) @ tr(0, .10, .070), .028, .040) for a in (0, 180, 90)]), "var:_house_mats[2]", flat=True)
    m = s.on("_mill")
    m.add(vm.moved(vm.cylinder(.016, .012, .06, 8), rot(x=90)), BARK, tr(0, 0, -.03))
    for i in range(4):
        q = rot(z=90 * i + 45)
        m.add(k.bar(.010, .19, .008), BARK, q @ tr(0, .095, .018), flat=True)
        m.add(k.bar(.045, .13, .006), "FFFFFF", q @ tr(.024, .118, .022) @ rot(y=12), flat=True)
        w.bare(m, vm.merge(*[vm.moved(k.bar(.046, .006, .004), tr(0, -.05 + .033 * j, .005)) for j in range(4)]), "B5702E", q @ tr(.024, .118, .022) @ rot(y=12), flat=True)
    # Bunting in the team's color from the church to the mill and back.
    a, c = Vector((-.045, .53, .055)), Vector((.235, .36, .10))
    for u, v in ((a, c), (Vector((-.05, .53, -.055)), Vector((-.36, .05, -.10)))):
        pts = [u.lerp(v, i / 8) + Vector((0, -.05 * math.sin(math.pi * i / 8), 0)) for i in range(9)]
        w.bare(p, vm.tube(pts, .004, 4), "F4EBD8")
        p.add(vm.merge(*[vm.moved(k.shard([(-.020, 0, 0), (.020, 0, 0), (0, -.048, 0), (0, -.01, .006), (0, -.01, -.006)], 0), tr(*pts[i])) for i in range(1, 8)]), "team", flat=True)
    # Two cottages on his shoulders, with a tree each.
    for i, q in enumerate((1, -1)):
        t = s.on("_trees[%d]" % i)
        w.cottage(t, tr(-.01 * q, .005, .04) @ rot(y=24 * q), .165, .115, .135, ("FFFFFF", "F6C9A0")[i], ("4A6FA8", "C24E36")[i], "var:_house_mats[%d]" % (4 if i else 2), seed=9 + i)
        w.oak(t, tr(.055 * q, -.02, -.10), .23, GRASS, i, 4)
    trail(s, 3)
    for i, c in enumerate(("FFFFFF", "FFFFFF", "FFD84A")):
        w.bird(s.on("_birds[%d]" % i), tr(0, 0, 0), .12, c)


def church(p, at):
    p.add(k.bar(.13, .11, .19), "FFF6E2", at @ tr(.035, .055, -.02), flat=True)
    w.gable(p, at @ tr(.035, .11, -.02), .13, .075, .19, "FFF6E2", "4A5A78", rows=2, eave=.012, over=.006)
    p.add(k.bar(.082, .20, .082), "FFFFFF", at @ tr(-.012, .10, .055), flat=True)
    p.add(k.shard([(x * .048, 0, z * .048) for x in (-1, 1) for z in (-1, 1)] + [(0, .115, 0)], 0), "4A5A78", at @ tr(-.012, .20, .055), flat=True)
    p.add(vm.ellipsoid(.010, .010, .010, 6, 4), "E8B84Am", at @ tr(-.012, .322, .055))
    p.add(w.panes([(at @ tr(-.012, .135, .055) @ w.side(n, .0425), .028, .055) for n in range(4)] + [(at @ tr(.035, .06, -.02) @ w.side(n, .0665, z), .026, .055) for n in (1, 3) for z in (-.05, .02)]), "var:_house_mats[1]", flat=True)
    w.bare(p, k.bar(.030, .055, .006), "6B3F26", at @ tr(-.012, .028, .098), flat=True)


def build(b, form):
    s = Skin(b, __file__, form)
    s.body(drop=["crate", "body@torso", "towers", "leg", "arm", "head", "hanging"])
    body(s, form)
    head(s, form)
    hang(s, form)
    (boulder, forest, village)[form - 1](s)
    w.slim(b, 24500)
