"""Jungle Idol, a skin for Monolith: his upper blocks are one carved face with
a jade eye that opens and shuts, and the jungle has grown all over him."""

import math

import vm
from skinkit import Skin
from vm import Vector, lerp, rot, tr
from voyagers import monolith as stone
from voyagers import o6kit as k

from skins import _wild as w

STONE, PALE, SLATE, CUT, JADE = "B0A67E", "CEC49A", "7E785C", "34382C", "2AE8B4"


def carve(p, pts, wide=.040, lit=False, normal=(0, 0, 1)):
    """A groove in the stone, jade light lying in it when `lit`."""
    n, off = [normal] * len(pts), Vector(normal)
    p.add(vm.ribbon([Vector(q) + off * .003 for q in pts], n, wide, .012), CUT, flat=True)
    if lit:
        p.add(vm.ribbon([Vector(q) + off * .008 for q in pts], n, wide * .36, .010), JADE + "g", flat=True)


def spiral(x, y, z, r, side=1, turns=1.4, back=False):
    """A square spiral, the way the idol carvers cut them."""
    out, a = [], r
    corners = ((1, 1), (-1, 1), (-1, -1), (1, -1))
    n = int(turns * 4) + 1
    for i in range(n):
        cx, cy = corners[i % 4]
        s = a * (1 - i / (n + 2.2))
        out.append((x + cx * s * side, y + cy * s, z))
    return out


def block(p, pts, seed, base=STONE, chips=3, m=None):
    p.add(stone.hewn(pts, seed, chips, (.02, .05)), stone.stone(seed, base), m, flat=True)


def face(s):
    p, brow, jaw = s.on("_slab"), s.on("_brow", like="_slab"), s.on("_jaw", like="_slab")
    # The brow: one slab right across, and two heavy ridges frowning over the eye.
    block(brow, stone.cut([(-.50, 1.545), (.50, 1.545), (.53, 1.70), (-.53, 1.70)], -.31, .36, .03), 3, PALE)
    for q in (-1, 1):
        pts = [(x * q, y, z) for x, y, z in ((.07, 1.47, .33), (.07, 1.56, .33), (.46, 1.62, .33), (.47, 1.51, .33), (.08, 1.485, .47), (.08, 1.55, .455), (.43, 1.60, .43), (.44, 1.525, .44))]
        block(brow, pts, 5 + q, PALE, 1)
        # Cheeks, each with a carved spiral.
        pts = [(x * q, y, z) for x, y in ((.20, .99), (.41, .95), (.41, 1.40), (.30, 1.46), (.24, 1.30)) for z in (.27, .355)]
        block(p, pts, 9 + q, STONE, 2)
        carve(p, spiral(.325 * q, 1.16, .357, .072, q), .024, True)
        # Ear spools: a jade boss in a stone ring, a stone drop under it.
        e = tr(.515 * q, 1.32, .06) @ rot(z=-90 * q)
        p.add(vm.cylinder(.135, .115, .080, 12, .012), stone.stone(13 + q, STONE), e, flat=True)
        p.add(vm.torus(.082, .022, 16, 6), stone.stone(15, PALE), e @ tr(0, .080, 0))
        p.add(vm.ellipsoid(.055, .030, .055, 12, 6), JADE + "g", e @ tr(0, .080, 0))
        block(p, [(x * q, y, z) for x, y in ((.53, 1.20), (.575, 1.20), (.585, 1.02), (.55, .98), (.52, 1.02)) for z in (.03, .10)], 17 + q, SLATE, 0)
    # The eye socket: a stepped ring, eight sided.
    f = tr(0, 1.28, 0) @ rot(x=90)
    p.add(vm.cylinder(.245, .225, .16, 8, .012), stone.stone(21, STONE), f @ tr(0, .23, 0), flat=True)
    p.add(vm.torus(.186, .030, 20, 6), stone.stone(22, PALE), f @ tr(0, .392, 0))
    p.add(vm.cylinder(.178, .178, .02, 20), CUT, f @ tr(0, .392, 0))
    for i in range(8):
        a = math.radians(22.5 + 45 * i)
        p.add(k.block(.024, .034, .014, .004), CUT, tr(math.sin(a) * .222, 1.28 + math.cos(a) * .222, .386) @ rot(z=-math.degrees(a)), flat=True)
    eye = s.on("_eye")
    eye.add(vm.ellipsoid(.150, .150, .105, 22, 14), lambda co: w.ramp(("04382E", "0E8A6A", "2AE8B4", "8AFFD8"), 1 - max(0, math.hypot(co[0], co[1]) - .05) / .11))
    ring = lambda r, t, z, c: eye.add(vm.moved(vm.torus(r, t, 22, 5), tr(0, 0, z) @ rot(x=90)), c)
    ring(.092, .010, .086, JADE + "g")
    ring(.128, .006, .060, "0A5A48")
    eye.add(vm.ellipsoid(.058, .058, .030, 14, 8), "D8FFF0g", tr(0, 0, .092))
    eye.add(vm.ellipsoid(.013, .046, .012, 8, 6), "062A22", tr(0, 0, .118))
    for i in range(12):
        a = math.radians(30 * i)
        eye.add(vm.tube([(math.sin(a) * r, math.cos(a) * r, .110 * math.sqrt(max(0, 1 - (r / .152) ** 2)) - .001) for r in (.072, .100, .122)], .0045, 3), "0A5A48")
    for node, up in (("_lid_t", 1), ("_lid_b", -1)):
        g = [[(.166 * math.cos(a) * math.sin(b), .166 * math.sin(a) * up, .124 * math.cos(a) * math.cos(b)) for a in (math.radians(lerp(-2, 86, j / 5)) for j in range(6))] for b in (math.radians(lerp(-88, 88, i / 12)) for i in range(13))]
        out, back = w.sheet(g, (0, 0, 1), .014)
        q = s.on(node)
        q.add(out, stone.stone(31 + up, STONE), flat=True)
        q.add(back, CUT)
        q.add(vm.tube([r[0] for r in g], .011, 5), stone.stone(33, PALE))
    # A broad nose, and the mouth: lips, square teeth, the light of him behind.
    block(p, [(x, y, z) for x, y, z in ((-.05, 1.10, .30), (.05, 1.10, .30), (-.04, 1.09, .40), (.04, 1.09, .40), (-.115, .985, .30), (.115, .985, .30), (-.10, .985, .43), (.10, .985, .43), (-.05, 1.0, .47), (.05, 1.0, .47))], 41, PALE, 0)
    for q in (-1, 1):
        p.add(vm.ellipsoid(.020, .012, .020, 6, 4), CUT, tr(.055 * q, .985, .425))
    block(p, stone.cut([(-.36, .905), (.36, .905), (.33, .980), (-.33, .980)], .10, .405, .018), 43, STONE)
    block(jaw, stone.cut([(-.33, .690), (.33, .690), (.36, .755), (-.36, .755)], .10, .400, .018), 44, STONE)
    for q in (-1, 1):
        block(p, stone.cut([(.300 * q, .750), (.365 * q, .750), (.365 * q, .910), (.300 * q, .910)], .10, .395, .012), 45 + q, SLATE, 0)
    p.add(k.block(.62, .17, .10, .01), "1A2018", tr(0, .83, .20), flat=True)
    p.add(k.block(.58, .13, .03, .005), "var:_core_mat", tr(0, .83, .265), flat=True)
    for row, y, n in ((1, .880, 5), (-1, .785, 4)):
        for i in range(n):
            x = (i - (n - 1) / 2) * .118
            h = .080 if row > 0 else .068
            tusk = row > 0 and i in (0, n - 1)
            pts = [(x + a * .043, y + b * h * .5 - (row * .025 if tusk and b * row < 0 else 0), z) for a in (-1, 1) for b in (-1, 1) for z in (.31, .385)]
            (p if row > 0 else jaw).add(stone.hewn(pts, 51 + i + row, 1, (.01, .02), .006), "E6DEC2", flat=True)
    # Jaw stone and a jade diamond on the chest.
    p.add(k.shard([(0, .11, 0), (0, -.11, 0), (.075, 0, 0), (-.075, 0, 0), (0, 0, .045), (0, 0, -.02)], .004), "8AFFD8g", tr(0, .555, .305), flat=True)


def crown(s):
    p = s.on("_crown", like="_slab")
    block(p, stone.prism([(.55, .37), (.55, -.33), (-.55, -.33), (-.55, .37)], 1.715, 1.815, .985), 61, SLATE, 3)
    block(p, stone.prism([(.45, .29), (.45, -.27), (-.45, -.27), (-.45, .29)], 1.825, 1.948, .96), 62, STONE, 3)
    # A stepped frieze along the front, lit every other step.
    for i in range(9):
        x = -.44 + i * .11
        p.add(k.block(.060, .050, .020, .005), JADE + "g" if i % 2 else CUT, tr(x, 1.765, .366), flat=True)
    for q in (-1, 1):
        for z in (-.20, 0, .20):
            p.add(k.block(.020, .050, .070, .005), CUT, tr(.546 * q, 1.765, z), flat=True)
    # The team light: a square channel round the top, where the game looks down on it, and a bar on the back.
    for m in (tr(0, 1.952, .16), tr(0, 1.952, -.14)):
        p.add(k.block(.62, .012, .075, .003), CUT, m, flat=True)
        p.add(k.block(.58, .020, .040, .004), "team", m, flat=True)
    for q in (-1, 1):
        p.add(k.block(.075, .012, .36, .003), CUT, tr(.30 * q, 1.952, .01), flat=True)
        p.add(k.block(.040, .020, .32, .004), "team", tr(.30 * q, 1.952, .01), flat=True)
    p.add(k.block(.70, .060, .02, .005), CUT, tr(0, 1.765, -.333), flat=True)
    p.add(k.block(.66, .032, .02, .004), "team", tr(0, 1.765, -.340), flat=True)
    # Five stone plumes standing at the back of the crown.
    for i in range(5):
        a = (i - 2) * 17
        h = (.21, .255, .285, .255, .21)[i]
        out = [(-.050, 0), (.050, 0), (.066, h * .62), (.035, h * .92), (0, h), (-.035, h * .92), (-.066, h * .62)]
        m = tr((i - 2) * .155, 1.90, -.235) @ rot(z=-a) @ rot(x=-6)
        p.add(stone.hewn(stone.cut(out, -.030, .030, .008), 71 + i, 0, w=.006), stone.stone(71 + i, PALE if i % 2 else STONE), m, flat=True)
        p.add(k.block(.020, h * .55, .070, .003), CUT, m @ tr(0, h * .42, 0), flat=True)
        p.add(k.shard([(0, .030, 0), (0, -.030, 0), (.022, 0, 0), (-.022, 0, 0), (0, 0, .042), (0, 0, -.042)], 0), JADE + "g", m @ tr(0, h * .74, 0), flat=True)


def jungle(s):
    p, top = s.on("_slab"), s.on("_crown", like="_slab")
    green = w.moss_paint()
    for x, y, z, a, b, c, seed in ((-.40, 1.80, .24, .16, .055, .12, 1), (.44, 1.81, .02, .12, .050, .20, 2), (-.18, 1.925, .22, .14, .040, .09, 3), (.36, 1.925, -.16, .13, .045, .11, 4),
                                   (-.46, 1.80, -.20, .11, .05, .13, 5), (.47, .315, .20, .11, .045, .13, 6), (-.30, .315, .29, .13, .04, .07, 7)):
        (top if y > 1 else p).add(w.moss(a, b, c, seed), green, tr(x, y + (.018 if y > 1.9 else 0), z))
    top.add(w.drape([(-.52, 1.735, .372), (-.36, 1.74, .374), (-.20, 1.735, .372)], .17, 3), green, flat=True)
    top.add(w.drape([(.53, 1.735, .372), (.44, 1.74, .374), (.34, 1.735, .372)], .13, 5), green, flat=True)
    top.add(w.drape([(.556, 1.74, .22), (.558, 1.74, .0), (.556, 1.74, -.18)], .20, 6, (1, 0, 0)), green, flat=True)
    top.add(w.drape([(-.556, 1.74, .20), (-.558, 1.74, .0)], .22, 7, (-1, 0, 0)), green, flat=True)
    top.add(w.drape([(-.40, 1.72, -.335), (-.30, 1.72, -.337), (-.16, 1.72, -.335)], .30, 8, (0, 0, -1)), green, flat=True)
    # Ferns on the crown.
    for x, y, z, n, l in ((-.40, 1.83, .20, 6, .20), (.42, 1.83, -.12, 5, .18)):
        for i in range(n):
            w.bare(top, vm.moved(w.leaf(l, .075, .9, .15, 6, .5, .005, .25), tr(x, y, z) @ rot(y=360 / n * i + 20) @ rot(x=-48)), w.leaf_paint("2E6A24", "A8DC5A", l))
    # The back: a carved sun, half under the leaves.
    b = tr(0, 1.17, -.285) @ rot(x=-90)
    p.add(vm.cylinder(.215, .200, .050, 12, .010), stone.stone(81, PALE), b, flat=True)
    p.add(vm.torus(.130, .014, 20, 5), JADE + "g", b @ tr(0, .052, 0))
    p.add(vm.cylinder(.075, .060, .040, 8, .008), stone.stone(82, STONE), b @ tr(0, .040, 0), flat=True)
    for i in range(12):
        a = math.radians(30 * i)
        p.add(k.block(.022, .040, .016, .003), CUT, tr(math.sin(a) * .172, 1.17 + math.cos(a) * .172, -.338) @ rot(z=-30 * i), flat=True)
    # Vines hang from the crown on pivots of their own.
    hang = (((0, 0, 0), (-.03, -.22, .03), (.02, -.50, .01), (-.02, -.82, .03)), ((0, 0, 0), (.03, -.20, .03), (-.01, -.44, .02), (.02, -.62, .03)),
            ((0, 0, 0), (.02, -.25, -.03), (-.02, -.55, -.02), (.01, -.90, -.03)), ((0, 0, 0), (-.02, -.25, -.03), (.02, -.60, -.02)))
    for i, pts in enumerate(hang):
        q = s.on("_vines[%d]" % i)
        turn = rot(y=180 if i > 1 else 0)
        stem, leaves = w.leafy(pts, .017, .125, 11 + i, .085)
        q.add(stem, "3A5A24")
        q.add(leaves, lambda co: w.blend(w.rgb("3A7A2A"), w.rgb("9AD850"), .5 + .5 * math.sin(co[1] * 41 + co[0] * 30)))
        end = Vector(pts[-1])
        q.add(w.flower(.070, 5, -30), lambda co: w.ramp(("FFE070", "FF9A5A", "F2607E"), math.hypot(co[0], co[2]) / .07), tr(*end) @ rot(x=100 if i < 2 else -100))
    # A toucan that has decided he is a tree.
    q = s.on("_bird")
    q.add(vm.loft([(.0, .022, .030, 2, 0, -.02), (.035, .044, .058, 2, 0, 0), (.085, .040, .050, 2, 0, .012), (.125, .034, .038, 2, 0, .030), (.155, .024, .026, 2, 0, .036)], 10), lambda co: w.rgb("F6E8A0") if co[2] > .035 and co[1] > .07 else w.rgb("1C2430"))
    q.add(vm.moved(w.sheet([[(x, y * f, z) for y, z, f in ((0, 0, 1), (.020, .045, 1), (.012, .095, 1), (-.012, .125, 1))] for x, f in ((-.012, .6), (0, 1.3), (.012, .6))], (0, 1, 0), .020)[0], tr(0, .125, .058)), lambda co: w.ramp(("F2C040", "F28A2A", "E84A2A"), co[2] / .12))
    q.add(k.shard([(x, y, z) for x in (-.013, .013) for y, z in ((.150, .055), (.158, .110), (.140, .165), (.118, .180), (.112, .150), (.112, .058))], .005), lambda co: w.ramp(("F2D04A", "F2A03A", "E8502A", "2A2020"), (co[2] - .055) / .12), flat=True)
    for sx in (-1, 1):
        q.add(vm.ellipsoid(.006, .008, .008, 6, 4), "8AD8FF", tr(.026 * sx, .140, .052))
        w.bare(q, vm.moved(w.leaf(.13, .052, .1, .1, 4, .6), tr(.036 * sx, .098, .0) @ rot(x=50, z=70 * sx)), "141C28")
        q.add(vm.tube([(.014 * sx, .008, .005), (.014 * sx, -.012, .012)], .005, 4), "F2A03A")
    w.bare(q, vm.moved(w.leaf(.11, .05, .1, .1, 4, .5), tr(0, .030, -.030) @ rot(x=48, y=180)), "141C28")
    # Moss on his feet.
    for i, sx in ((0, -1), (1, 1)):
        s.on("_legs[%d]" % i).add(w.moss(.10, .035, .09, 21 + i), green, tr(.05 * sx, -.245, .10))


def rubble(s):
    """Four small stones that broke off and still circle him, moss on top."""
    for i in range(4):
        p = s.on("_debris[%d]" % i)
        r = (.060, .078, .052, .070)[i]
        m = tr(.93 + (i % 2) * .12, 0, 0) @ rot(x=20 * i, y=30 * i, z=10)
        block(p, [(x * r, y * r, z * r) for x, y, z in ((-1, -.8, -.7), (1, -.7, -.8), (.8, .8, -.7), (-.8, .9, -.8), (-.9, -.9, .7), (.9, -.8, .8), (.7, .8, .7), (-.7, .8, .8))], 91 + i, PALE, 2, m)
        p.add(w.moss(r * .8, r * .35, r * .75, 31 + i), w.moss_paint(), m @ tr(0, r * .78, 0))


def build(b):
    s = Skin(b, __file__)
    s.body(drop=["crown", "anvil", "debris", "gimbal", "corner", "cables", "vine"] + list(range(77, 101)) + list(range(152, 166)))
    face(s)
    crown(s)
    jungle(s)
    rubble(s)
