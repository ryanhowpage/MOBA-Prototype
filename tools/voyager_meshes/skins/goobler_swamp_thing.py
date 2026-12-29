"""Swamp Thing (Deep Space): Goobler.

Whatever got up out of the reeds with his suit inside it. A cowl of moss hangs
round the sealed helmet, two eyes shine in the dark of the visor and a frog
sits on top (`_frog`) on a lily pad. Fronds hang in rows from the shoulders
(`_moss`) and the waist (`_skirt_f`, `_skirt_b`), cattails stand behind him
(`_reeds_l`, `_reeds_r`), and a gator-skin strap holds a jar of pickles
(`_lasso`, where the tether used to hang).
"""

import math
import random

import bmesh
import vm
from mathutils import noise
from skinkit import Skin
from skins import _bones as o
from skins._sea_life import blend, put, rgb, smooth
from vm import Vector, lerp, rot, smoothstep, tr
from voyagers import o6kit as k

DEEP = ("2C4A20", "4E8030", "8AB850")
MOSS = ("38582A", "6A9A38", "B2D058")
DRY = ("4A5628", "94A048", "D6D070")
PINK = ("FFE2A8", "FF9CC8", "FFE8F2")
SEEDS = random.Random(8)


def fronds(pen, spots, rx, rz, y, cz=0.0, seed=1, rows=4):
    """Leaves round an oval: (degrees, length, width)."""
    rnd = random.Random(seed)
    for i, (deg, ln, w) in enumerate(spots):
        p, yaw = o.around(rx, rz, deg)
        bm, paint = o.frond(ln * rnd.uniform(.90, 1.10), w, bow=.045, tip=.05, stops=rnd.choice((DEEP, MOSS, MOSS, DRY)), twist=rnd.uniform(-.5, .5), rows=rows)
        pen.add(bm, paint, tr(p.x, y + rnd.uniform(-.012, .012), p.z + cz) @ rot(y=yaw) @ rot(x=-9 - rnd.uniform(0, 8), z=rnd.uniform(-9, 9)))


def lily(r, cut=26, cup=.12):
    """A lily pad lying in XZ, notched toward +Z."""
    bm, rings, n = bmesh.new(), [], 12
    for f, y in ((.18, 0), (.70, -.02), (1.0, cup)):
        rings.append([bm.verts.new((math.sin(math.radians(lerp(cut, 360 - cut, i / n))) * r * f, y * r, math.cos(math.radians(lerp(cut, 360 - cut, i / n))) * r * f)) for i in range(n + 1)])
    under = [bm.verts.new(v.co + Vector((0, -.018, 0))) for v in rings[-1]]
    mid, low = bm.verts.new((0, 0, 0)), bm.verts.new((0, -.03, 0))
    for i in range(n):
        bm.faces.new((mid, rings[0][i], rings[0][i + 1]))
        for a, b in zip(rings, rings[1:]):
            bm.faces.new((a[i], b[i], b[i + 1], a[i + 1]))
        bm.faces.new((rings[-1][i], under[i], under[i + 1], rings[-1][i + 1]))
        bm.faces.new((under[i], low, under[i + 1]))
    for i in (0, n):
        bm.faces.new((mid, rings[0][i], rings[1][i], rings[2][i], under[i], low))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    a, b, c = rgb("3F7A34"), rgb("6FA848"), rgb("C2D870")

    def paint(co):
        d = math.hypot(co[0], co[2]) / r
        vein = .5 + .5 * math.cos(math.atan2(co[0], co[2]) * 16)
        return blend(blend(a, b, d + .3 * vein), c, smoothstep(.86, 1.0, d) * .8)
    return bm, paint


def flower(s, node, at, r):
    """A water lily: two rings of petals round a gold heart."""
    for n, ln, lift, off in ((7, r, 20, 0), (5, r * .78, 54, 26)):
        for i in range(n):
            bm, paint = o.frond(ln, ln * .62, bow=-.10 * ln, tip=.30 * ln, stops=PINK, rows=3, thick=.004)
            # The leaf hangs down -Y, so lay it out flat and lift the tip.
            put(s, node, bm, paint, False, local=at @ rot(y=360 / n * i + off) @ rot(x=-90 - lift) @ tr(0, -r * .10, 0))
    s.on(node).add(vm.ellipsoid(r * .24, r * .18, r * .24, 8, 5), "FFC83An", at @ tr(0, r * .20, 0))


def cowl(s):
    h = s.on("head")

    def lumpy(v):
        n = noise.noise(v * 13.0) * .020 + noise.noise(v * 29.0) * .008
        return v * (1 + n / max(v.length, .05))
    cap = vm.deform(vm.ellipsoid(.232, .165, .238, 20, 10), lumpy)
    h.add(cap, o.cloudy("2E4A20", "86A440", 15, "527A2C"), tr(0, .105, -.004))
    # Long at the back and sides, a short fringe over the visor.
    fronds(h, [(d, .34, .135) for d in range(72, 300, 24)], .215, .225, .150, seed=3, rows=3)
    fronds(h, [(d, .23, .115) for d in range(84, 288, 40)], .200, .205, .215, seed=4, rows=3)
    fronds(h, [(d, .30, .10) for d in (-66, 66)], .222, .228, .135, seed=5, rows=3)
    fronds(h, [(-44, .165, .085), (-23, .105, .080), (-4, .125, .075), (15, .095, .080), (36, .150, .085)], .222, .232, .140, seed=6, rows=3)
    # Two lit eyes in the dark of the visor.
    for q in (-1, 1):
        m = o.aim((.078 * q, -.012, .2285), (.35 * q, .02, 1))
        h.add(vm.ellipsoid(.036, .024, .008, 12, 6), "var:_crack_mat", m @ rot(z=13 * q))
        h.add(vm.ellipsoid(.0065, .022, .006, 6, 5), "10160C", m @ tr(0, 0, .006))


def frog(s):
    f = s.on("_frog")
    bm, paint = lily(.200, 20, .16)
    f.add(bm, paint, tr(0, .008, -.005) @ rot(y=150))
    f.place = vm.scl(1.45, 1.45, 1.45)  # built small, worn large
    skin = lambda co: blend(rgb("DCE0A0"), blend(rgb("62B83E"), rgb("A8E05A"), .5 + .5 * noise.noise(Vector(co) * 30)), smoothstep(.030, .062, co[1] + .10 * min(0, .06 - co[2])))
    f.add(vm.ellipsoid(.074, .052, .084, 12, 7), skin, tr(0, .068, -.012) @ rot(x=-16))
    f.add(vm.ellipsoid(.072, .036, .058, 12, 6), skin, tr(0, .092, .052))
    f.add(vm.ellipsoid(.050, .030, .026, 10, 6), "E9E6B0", tr(0, .070, .070))  # throat
    line = [(.070 * math.sin(math.radians(a)), .090 + .010 * abs(a) / 80, .052 + .0595 * math.cos(math.radians(a))) for a in range(-80, 81, 20)]
    f.add(vm.tube(line, .0036, 4), "2A4A20n")
    for q in (-1, 1):
        f.add(vm.ellipsoid(.026, .026, .025, 10, 6), "8ED654", tr(.044 * q, .125, .050))
        f.add(vm.ellipsoid(.018, .018, .010, 10, 6), "FFD24An", tr(.053 * q, .130, .068) @ rot(y=28 * q))
        f.add(vm.ellipsoid(.012, .0055, .006, 6, 4), "14180En", tr(.0565 * q, .130, .0755) @ rot(y=28 * q))
        # Folded haunch, foot, and a front leg with three toes.
        f.add(o.along([(.050 * q, .055, -.050), (.100 * q, .078, -.010), (.092 * q, .030, -.052)], [.024, .029, .014], 6), "6CBC44")
        f.add(o.along([(.092 * q, .026, -.054), (.112 * q, .018, .000), (.118 * q, .016, .034)], [.012, .011, .013], 5), "7ECC4C")
        f.add(o.along([(.052 * q, .066, .030), (.074 * q, .040, .056), (.066 * q, .018, .074)], [.015, .012, .009], 5), "7ECC4C")
        for d in (-26, 0, 26):
            f.add(vm.tube([(.066 * q, .017, .074), (.066 * q + .028 * math.sin(math.radians(d + 14 * q)), .015, .074 + .028)], .006, 4, [.006, .0075]), "A8E05An")


def cloak(s):
    m = s.on("_moss", like="torso")
    fronds(m, [(d, .30, .150) for d in (-34, -14, 8, 28)], .285, .225, .665, .010, seed=11, rows=3)
    fronds(m, [(d, .43, .165) for d in (-104, -80, -56, 52, 76, 100)], .330, .235, .670, -.010, seed=12)
    fronds(m, [(d, .24, .150) for d in (128, 150, 172, 194, 216, 238)], .330, .335, .690, -.040, seed=13, rows=3)
    fronds(m, [(d, .20, .130) for d in range(-165, 181, 36)], .235, .215, .745, -.012, seed=14, rows=3)
    # A mossy ring to root them all.
    ring = vm.deform(vm.torus(.235, .048, 24, 7), lambda v: Vector((v.x * 1.12, v.y * (1 + .5 * noise.noise(v * 14)), v.z * 1.06 - .012)))
    m.add(ring, o.cloudy("2E4A20", "86A440", 16, "527A2C"), tr(0, .700, 0))
    for node, spots, seed in (("_skirt_f", [(d, .36, .150) for d in (-58, -36, -14, 10, 32, 56)], 21), ("_skirt_b", [(d, .39, .155) for d in (122, 144, 168, 192, 216, 238)], 22)):
        fronds(s.on(node, like="hips"), spots, .275, .225, .085, 0, seed)
    fronds(s.on("hips"), [(d, .33, .145) for d in (-100, -80, 80, 100)], .280, .225, .085, 0, 23)
    for name in ("arm_l", "arm_r"):
        fronds(s.on(name), [(d, .25, .125) for d in range(10, 360, 50)], .118, .118, .045, 0, 31 if name == "arm_l" else 32, rows=3)


def pads(s):
    for name, q, r in (("arm_l", 1, .165), ("arm_r", -1, .150)):
        a = s.on(name)
        at = tr(.030 * q, .118, .020) @ rot(x=14, z=-15 * q)
        bm, paint = lily(r)
        a.add(bm, paint, at @ rot(y=40 * q))
        flower(s, name, at @ tr(0, .012, .010), .125 if q > 0 else .095)


def reeds(s):
    for name, q, rows in (("_reeds_l", 1, ((.02, .000, .92, .10), (.13, .035, .70, .17))), ("_reeds_r", -1, ((.00, .000, 1.08, .06), (.12, .030, .82, .16)))):
        p = s.on(name)
        for x, z, ln, lean in rows:
            pts = [Vector((x * q, 0, z)), Vector(((x + lean * .25) * q, ln * .45, z - .030)), Vector(((x + lean) * q, ln, z - .055))]
            d = (pts[2] - pts[1]).normalized()
            p.add(vm.tube(pts, .012, 6, [.015, .013, .010]), "7A9A3E")
            top = tr(*pts[2]) @ vm.Vector((0, 1, 0)).rotation_difference(d).to_matrix().to_4x4()
            p.add(vm.lathe([(.012, -.17), (.034, -.155), (.038, -.02), (.034, .035), (.010, .05)], 10), o.cloudy("4E2C16", "8A5628", 40), top)
            p.add(vm.tube([(0, .04, 0), (0, .15, 0)], .006, 5, [.008, .002]), "C8B060", top)
        # Long blades of grass from the same root.
        for x, z, ln, w, lean, yaw in ((.07, .02, .74, .062, 9, 12), (-.05, -.02, .60, .056, -4, -20), (.17, -.01, .56, .056, 24, 30)):
            bm, paint = o.frond(ln, w, bow=.05, tip=-.10, stops=("34541F", "5E8A30", "A8C050"), rows=5)
            p.add(bm, paint, tr(x * q, -.02, z) @ rot(z=-lean * q) @ rot(y=yaw * q) @ rot(x=180))


def strap(s):
    t = s.on("torso")
    pts = [(-.225, .690, -.140), (-.255, .705, .020), (-.200, .620, .205), (-.080, .470, .292), (.060, .330, .306), (.190, .200, .262), (.292, .110, .120), (.300, .100, -.060)]
    line = smooth([Vector(p) for p in pts], 3)
    nrm = [Vector((p.x * .9, .10 if p.y < .64 else .9, p.z)).normalized() for p in line]
    hide = o.cloudy("34401E", "6C7C38", 34, "4C5C2A")
    t.add(vm.ribbon(line, nrm, .092, .020), hide)
    for i in range(1, len(line) - 1):
        d = (line[i + 1] - line[i - 1]).normalized()
        side = d.cross(nrm[i]).normalized()
        for u in (-.024, .024):
            t.add(vm.moved(vm.lathe([(.013, 0), (.002, .014 if u else .020)], 4, False, False), o.aim(line[i] + side * u, nrm[i]) @ rot(x=90)), "8C9848n")
    # His own collection of teeth along the lower edge.
    spots = []
    for i in range(6, 16, 1):
        d = (line[i + 1] - line[i - 1]).normalized()
        side = d.cross(nrm[i]).normalized()
        side = side if side.y < 0 else -side
        spots.append((line[i] + side * .040 + nrm[i] * .008, side + nrm[i] * .15, .062 if i % 2 else .046, .015))
    bm, paint = o.teeth(spots)
    t.add(bm, paint)
    # The jar: pickles, brine, a brass lid and a rag under it.
    j = s.on("_lasso")
    at = tr(.065, -.150, .055) @ rot(z=-6)
    for x, y, z, a in ((-.026, -.012, .018, 8), (.028, -.006, .012, -10), (.002, .004, -.028, 4)):
        j.add(vm.ellipsoid(.023, .062, .023, 8, 6), o.cloudy("4E7A22", "A0BC48", 60), at @ tr(x, y, z) @ rot(z=a))
    j.add(vm.lathe([(.060, -.085), (.078, -.075), (.080, .050), (.062, .078), (.062, .090)], 14), "E4FFB0c", at)
    j.add(vm.lathe([(.070, .078), (.072, .084), (.072, .112), (.064, .118)], 14), "C89A3Cm", at)
    j.add(vm.torus(.079, .0075, 14, 5), "C89A3Cm", at @ tr(0, -.066, 0))
    j.add(vm.tube([(.02, .06, -.03), (.045, .02, .02), (.062, -.035, .050)], .009, 5), "4C5C2A")
    j.add(vm.torus(.074, .008, 14, 5), "7E6A40", at @ tr(0, .068, 0))


def vines(s):
    """What has started to grow on his launcher and boots."""
    m = s.on("_launcher")
    turn = [Vector((math.sin(a) * .088, lerp(.13, -.13, a / 11.25), .05 + math.cos(a) * .088)) for a in [i * .75 for i in range(16)]]
    m.add(vm.tube(turn, .009, 5), "5C7E30")
    for i in (3, 8, 13):
        bm, paint = o.frond(.085, .048, stops=MOSS, rows=3)
        d = Vector((turn[i].x, 0, turn[i].z - .05)).normalized()
        m.add(bm, paint, tr(*turn[i]) @ rot(y=math.degrees(math.atan2(d.x, d.z))) @ rot(x=-40))
    for name in ("leg_l", "leg_r"):
        fronds(s.on(name), [(d, .15, .085) for d in range(20, 360, 60)], .128, .128, -.500, 0, 41 if name == "leg_l" else 42, rows=3)


def build(b):
    s = Skin(b, __file__)
    s.body(drop=["checked"] + list(range(210, 218)) + list(range(219, 236)) + list(range(242, 254)) + [46, 256, 257, 4, 5, 49, 50, 56, 57, 63, 101, 129, 122, 150, 120, 148, 163, 175, 199, 200] + list(range(89, 95)))
    cowl(s)
    frog(s)
    cloak(s)
    pads(s)
    reeds(s)
    strap(s)
    vines(s)
