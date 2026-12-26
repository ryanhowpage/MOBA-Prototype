"""Bone Shark (Deep Space): Sharkbite.

A fossil somebody woke up, in both shapes. On foot: a shark's skull with a jaw
that opens (`_chin`), ribs (`_ribs_l`, `_ribs_r`) round an amber ember, a fin
of bare rays (`_dorsal`) and the backbone running on into a tail (`_spine_a`,
`_spine_b`, `_spine_c`), all of it held together by an old anchor chain
(`_wrap`). Riding: Jarvis is the same animal, eight ribs longer. His skeleton
hangs on the default rig's own pivots, so he swims and bites as he always did.
"""

import math

import numpy as np
import vm  # first: it loads Blender
import bmesh
from skinkit import Skin
from skins import _bones as o
from skins._sea_life import blend, rgb, smooth
from vm import Vector, lerp, rot, scl, smoothstep, tr
from voyagers import o6kit as k

IRON, EMBER = "3A2E2A", "FFA030g"
HEART = (0, .085, .080)
BIG = 3.0  # Jarvis's skull next to his rider's


def whole(p):
    """A shark's skull before its windows: flat brain case, blunt long nose."""
    q = k.mirror(p)
    d = k.ell(q, (0, .115, -.030), (.125, .095, .150))
    d = k.su(d, k.cap(q, (.030, .105, .080), (.012, .118, .335), .092, .040), .05)
    d = k.su(d, k.cap(q, (.095, .040, .010), (.045, .040, .265), .046, .034), .03)  # upper jaw
    d = k.su(d, k.cap(q, (.060, .185, .110), (.135, .165, -.015), .020, .030), .03)  # brow
    d = k.su(d, k.ell(q, (.085, .105, -.060), (.060, .060, .100)), .03)  # temple
    d = k.su(d, k.cap(p, (0, .195, .020), (0, .200, -.150), .018, .026), .03)  # crest
    return k.su(d, k.cap(q, (.110, .070, -.060), (.140, .050, -.120), .034, .026), .03)  # hinge


def windows(p, fine=True):
    q = k.mirror(p)
    d = k.ell(q, (.128, .112, .082), (.050, .044, .052))
    d = np.minimum(d, k.ell(q, (.046, .108, .318), (.018, .018, .030)))
    if not fine:
        return d
    d = np.minimum(d, k.ell(q, (.034, .180, .215), (.016, .040, .050)))
    return np.minimum(d, k.ell(q, (.115, .110, -.070), (.030, .038, .034)))


def field(p, fine=True):
    return k.ss(whole(p), windows(p, fine), .010)


def skull_mesh(fine):
    if fine:
        yaws = [-90, -76, -64, -54, -45, -36, -28, -21, -14.5, -9, -4.5, 0, 4.5, 9, 14.5, 21, 28, 36, 45, 54, 64, 76, 90, 104, 120, 138, 160, 180, 200, 222, 240, 256]
        pitch = [-78, -52, -36, -25, -16, -9, -3, 3, 9, 15, 22, 30, 40, 54, 74]
    else:
        yaws = [-90, -74, -60, -48, -37, -28, -20, -12, -5, 5, 12, 20, 28, 37, 48, 60, 74, 90, 108, 130, 155, 180, 205, 230, 252]
        pitch = [-76, -46, -28, -15, -6, 2, 10, 18, 28, 42, 66]
    bm = k.sculpt(lambda p: field(p, fine), HEART, yaws, pitch, .45)
    # Flat faces only: skinkit.hollow() takes a big bent one for a hidden one.
    bmesh.ops.triangulate(bm, faces=bm.faces)
    return bm


def cavity(seed, size, m=None):
    """Bone that darkens inside the skull's windows. `m` puts a point back into
    the small skull's space."""
    bone, dark = o.bony(seed, size), rgb(o.MARROW)

    def color(co):
        at = np.array([co if m is None else tuple(m @ Vector(co))])
        return blend(bone(co), dark, smoothstep(-.006, -.022, float(whole(at)[0])))
    return color


def on_jaw(z, y=.03):
    """Along the upper jaw's edge at z, on the +X side."""
    hit = k.on_field(field, (0, .06, min(z, .245)), 90 if z < .245 else 90 - (z - .245) * 900, -34, -.004, .3)
    return Vector(hit[0])


def upper_teeth(n):
    spots = []
    for q in (-1, 1):
        for i in range(n):
            t = i / (n - 1)
            p = on_jaw(lerp(.045, .320, t))
            spots.append((Vector((p.x * q, p.y, p.z)), (.18 * q, -1, .10), lerp(.040, .062, math.sin(math.pi * (.2 + .6 * t))), .0155))
    return spots


JAWLINE = [(.132, .012, -.020), (.134, -.030, .045), (.100, -.052, .140), (.052, -.050, .230), (0, -.042, .262)]


def jaw_bones():
    """The lower jaw as one hoop and its teeth, in the skull's space."""
    hoop = JAWLINE + [(-x, y, z) for x, y, z in JAWLINE[-2::-1]]
    bar = o.along(hoop, [.026, .024, .020, .020, .024, .020, .020, .024, .026], 7, 1.0, (0, 1, 0), 2)
    line = smooth([Vector(p) for p in JAWLINE], 3)
    spots = []
    for q in (-1, 1):
        for i, p in enumerate(line[4:]):
            spots.append((Vector(((p.x + .001) * q, p.y + .012, p.z)), (.12 * q, 1, .10), (.036, .050)[i % 2], .0135))
    return bar, spots


def head(s):
    h = s.on("head")
    h.add(skull_mesh(True), cavity(1.0, 13.0))
    h.add(vm.ellipsoid(.080, .050, .110, 8, 5), "2A1A12n", tr(0, .110, .000))
    h.add(*o.teeth(upper_teeth(8), .5, 4))
    for q in (-1, 1):
        h.add(vm.ellipsoid(.022, .024, .026, 10, 6), EMBER, tr(.096 * q, .112, .086))
    # Rostral cracks, and a staple of iron over the right brow.
    at = lambda x, z, lift: Vector(k.on_field(field, (0, .1, z), 90 if x > 0 else -90, math.degrees(math.atan2(1, abs(x) * 12)), lift, .4)[0])
    for pts in ([(.05, .13), (.09, .15), (.04, .19), (.08, .23)], [(-.02, -.01), (-.07, -.05), (-.03, -.09)]):
        h.add(vm.tube([at(x, z, .0005) for x, z in pts], .003, 4, [.001] + [.0036] * (len(pts) - 2) + [.001]), o.MARROW + "n")
    bar, spots = jaw_bones()
    j = s.on("_chin", like="head")
    j.add(bar, o.bony(3.0, 13.0))
    j.add(*o.teeth(spots, .5, 4))
    j.add(vm.ellipsoid(.055, .010, .080, 10, 5), IRON + "m", tr(0, -.040, .130))
    # An ember down his throat.
    h.add(vm.ellipsoid(.036, .026, .055, 7, 4), EMBER, tr(0, .012, .030))


def rib(q, pts, r, seed, segs=6):
    n = len(pts)
    return o.along([(x * q, y, z) for x, y, z in pts], [r * (1.1 - .55 * i / (n - 1)) for i in range(n)], segs, .60, (0, 1, 0), 2), o.bony(seed, 16)


def fin(rays, seed, r=.014, cross=()):
    """A fin of bare rays [(root, tip, bend)] with strips of cartilage across."""
    parts = []
    lines = []
    for a, b, bend in rays:
        a, b = Vector(a), Vector(b)
        mid = a.lerp(b, .5) + Vector(bend)
        line = [a, mid, b]
        lines.append(smooth(line, 4))
        parts.append(o.along(line, [r, r * .85, r * .30], 5, .8, (1, 0, 0), 2))
    for t in cross:
        parts.append(o.along([ln[int(t * (len(ln) - 1))] for ln in lines], [r * .6, r * .6], 4, per=1))
    return vm.merge(*parts), o.bony(seed, 16)


def trunk(s):
    t = s.on("torso")
    # The ember he runs on, in an iron basket behind the ribs.
    t.add(vm.ellipsoid(.070, .100, .060, 8, 6), EMBER, tr(0, .435, .075))
    for a in (-50, 0, 50):
        t.add(vm.tube([(math.sin(math.radians(a)) * .088, y, .070 + math.cos(math.radians(a)) * .080) for y in (.33, .435, .54)], .008, 5), IRON + "m")
    # Backbone and breastbone.
    for i in range(8):
        t.add(o.vertebra(.036, .075, .055 if i > 1 else .03, .5, .028), o.bony(5.0 + i, 16), tr(0, .055 + i * .082, -.128 - .028 * math.sin(i / 7 * math.pi)) @ rot(x=-90) @ rot(z=180))
    t.add(o.along([(0, .640, .150), (0, .520, .185), (0, .380, .180), (0, .330, .165)], [.024, .020, .024, .012], 7, 1.7, per=2), o.bony(9.0, 16))
    for q, name in ((1, "_ribs_l"), (-1, "_ribs_r")):
        r = s.on(name, like="torso")
        for i, (y, w, reach) in enumerate(((.640, .150, .020), (.565, .180, .020), (.490, .190, .020), (.415, .180, .022), (.345, .160, .070), (.285, .135, .095))):
            r.add(*rib(q, [(.020, y + .015, -.145), (w * .72, y + .030, -.135), (w + .012, y, -.010), (w * .74, y - .040, .125), (reach, y - .060 + (.02 if i < 4 else 0), .180 if i < 4 else .155)], .0195, 11.0 + i + q))
        # Collar bone.
        t.add(o.along([(.020 * q, .650, .140), (.105 * q, .690, .105), (.185 * q, .665, .020)], [.018, .015, .022], 6), o.bony(17.0 + q, 16))
    d = s.on("_dorsal", like="torso")
    rays = [((0, .640 - i * .062, -.175 - .012 * i), (0, .930 - i * .105 + (.02 if i == 0 else 0), -.330 - .030 * i - .02 * (i % 2)), (0, .020, .030)) for i in range(5)]
    d.add(*fin(rays, 21.0, .015, (.40,)))
    # Anchor chain over the right shoulder to the left hip and back.
    w = s.on("_wrap", like="torso")
    loop = [(-.150, .735, .030), (-.090, .640, .205), (.030, .480, .240), (.140, .330, .200), (.205, .250, .040), (.150, .300, -.150), (.020, .440, -.235), (-.100, .600, -.215), (-.150, .735, -.060), (-.150, .735, .030)]
    w.add(o.chain(loop, .058, .034, .0115, 5, 6, 3, lambda p: Vector((p.x, (p.y - .5) * .6, p.z))), o.rusty(2.0))
    s.light("torso", (0, .235, -.150), .15)
    # Hoops of team light seen from every side: round the hips, the neck and both arms.
    # (Drawn by hand, not with s.band: his bones leave few triangles over.)
    for y, z, r in ((.190, 0, .165), (.735, -.010, .175)):
        t.add(vm.torus(r, .022, 16, 4), "team", tr(0, y, z) @ vm.scl(1, 1, .85))
    for name in ("arm_l", "arm_r"):
        s.on(name).add(vm.torus(.078, .018, 14, 4), "team", local=tr(0, -.120, 0))


def tail(s):
    way = smooth([Vector(p) for p in ((0, .010, -.105), (0, -.070, -.200), (0, -.115, -.340), (0, -.090, -.500), (0, -.010, -.640), (0, .090, -.750))], 2)
    n = len(way) - 1
    for name, lo, hi in (("_spine_a", 0, 4), ("_spine_b", 4, 7), ("_spine_c", 7, n + 1)):
        parts = []
        for i in range(lo, hi):
            d = way[min(i + 1, n)] - way[max(i - 1, 0)]
            t = i / n
            parts.append(vm.moved(o.vertebra(lerp(.040, .019, t), .074, lerp(.060, .02, t), .5, lerp(.034, 0, t)), o.aim(way[i], -d)))
        s.on(name, like="hips").add(vm.merge(*parts), o.bony(31.0 + lo, 16))
    e = way[-1]
    rays = [(e, e + Vector((0, .300 - .045 * i, -.090 - .050 * i)), (0, -.010, -.035)) for i in range(4)]
    rays += [(e, e + Vector((0, -.150 + .030 * i, -.100 - .035 * i)), (0, .010, -.030)) for i in range(3)]
    s.on("_spine_c", like="hips").add(*fin(rays, 35.0, .015))


def limbs(s):
    for q, a in ((1, "arm_l"), (-1, "arm_r")):
        p = s.on(a)
        p.add(vm.ellipsoid(.075, .058, .085, 10, 6), o.bony(41.0 + q, 14), tr(.030 * q, .035, 0) @ rot(z=-18 * q))
        rays = [((.060 * q, .050, .050 - .035 * i), ((.215 - .018 * i) * q, .060 - .055 * i, -.040 - .055 * i), (.0, .030, .0)) for i in range(4)]
        p.add(*fin(rays, 43.0 + q, .015, (.45,)))


# ---------------------------------------------------------------- Jarvis

def jarvis(s):
    b = s.on("_body")
    m = tr(0, -.150, 1.150) @ scl(BIG, BIG, BIG)
    back = m.inverted()
    b.add(vm.moved(skull_mesh(False), m), cavity(51.0, 5.0, back))
    big = lambda spots: [(m @ Vector(p), d, ln * BIG, w * BIG) for p, d, ln, w in spots]
    b.add(*o.teeth(big(upper_teeth(8)), .5, 4))
    for q in (-1, 1):
        b.add(vm.ellipsoid(.066, .072, .078, 9, 6), EMBER, m @ tr(.096 * q, .112, .086) @ scl(1 / BIG, 1 / BIG, 1 / BIG))
    bar, spots = jaw_bones()
    j = s.on("_jaw", like="_body")
    j.add(vm.moved(bar, m), o.bony(53.0, 5.0))
    j.add(*o.teeth(big(spots), .5, 4))
    for q in (-1, 1):
        # Iron pins through the hinge, where the hydraulics were.
        j.add(vm.moved(vm.lathe([(.075, -.05), (.080, 0), (.050, .03), (0, .035)], 8), rot(z=-90 * q)), o.rusty(4.0), tr(.430 * q, -.130, 1.070))
    # Backbone from the skull to the tail.
    ridge = lambda z: .335 - .10 * smoothstep(-.4, -1.4, z)
    parts = [vm.moved(o.vertebra(.085, .165, .10 if abs(z - .05) > .45 else .03, .5, .07), tr(0, ridge(z), z)) for z in [.72 - .188 * i for i in range(11)]]
    b.add(vm.merge(*parts), o.bony(55.0, 6))
    for q in (-1, 1):
        for i in range(7):
            z = .60 - .265 * i
            w = .485 * (1 - .42 * smoothstep(-.35, -1.15, z))
            low = -.40 * (1 - .45 * smoothstep(-.35, -1.15, z))
            y = ridge(z)
            b.add(*rib(q, [(.050, y, z), (w * .74, y - .010, z - .03), (w, y * .25, z - .07), (w * .80, low * .70, z - .05), (w * .26, low, z + .03)], .040, 57.0 + i, 5))
        # Team rails wired along the ribs, over iron bars.
        b.add(vm.tube([(.500 * q, .060, .66), (.525 * q, .055, .20), (.505 * q, .050, -.30), (.445 * q, .045, -.72)], .030, 6), IRON + "m")
        b.add(vm.tube([(.522 * q, .062, .62), (.548 * q, .057, .20), (.528 * q, .052, -.30), (.468 * q, .047, -.68)], .024, 6), "team")
        # Salvaged thrusters, rusted through.
        pod = tr(.43 * q, -.240, -.62) @ rot(x=-90)
        b.add(vm.lathe([(.050, -.24), (.095, -.20), (.110, .08), (.085, .16), (.125, .28), (.100, .28), (.060, .18)], 10), o.rusty(6.0), pod)
        b.add(vm.lathe([(.075, .215), (0, .215)], 10), EMBER, pod)
        # Where the rider stands: deck plate, bolted down.
        foot = (.44, .345, .05) if q > 0 else (-.44, .335, -.35)
        b.add(k.block(.25, .035, .34, .008), o.rusty(8.0 + q), tr(*foot), flat=True)
        b.add(vm.tube([(foot[0] * .75, foot[1] - .02, foot[2] - .1), (.05 * q, .36, foot[2] - .1)], .022, 5), IRON + "m")
        b.add(vm.tube([(foot[0] * .75, foot[1] - .02, foot[2] + .1), (.05 * q, .36, foot[2] + .1)], .022, 5), IRON + "m")
        for x in (-.09, .09):
            for z in (-.13, .13):
                b.add(vm.ellipsoid(.016, .012, .016, 6, 4), IRON + "m", tr(foot[0] + x, foot[1] + .018, foot[2] + z))
        fan = [((0, 0, .10 - .055 * i), ((.62 - .055 * i) * q, -.200 + .012 * i, -.10 - .135 * i), (0, .05, .05)) for i in range(5)]
        s.on("_pec_l" if q > 0 else "_pec_r").add(*fin(fan, 71.0 + q, .034, (.35,)))
        s.on("_pec_l" if q > 0 else "_pec_r").add(vm.ellipsoid(.075, .060, .130, 9, 6), o.bony(73.0, 6), tr(-.01 * q, 0, 0))
    b.add(vm.ellipsoid(.17, .19, .34, 9, 6), EMBER, tr(0, -.02, .10))
    # The fin, its tip still missing: it is on the javelin.
    dorsal = [((0, .42, .36 - .15 * i), (0, (.93, 1.02, .90, .70)[i], .02 - .145 * i), (0, .03, .04)) for i in range(4)]
    b.add(*fin(dorsal, 75.0, .032, (.35, .68)))
    ring = [(math.sin(a) * .560, -.035 + math.cos(a) * (.475 if math.cos(a) > 0 else .440), -.72 + .10 * math.sin(a)) for a in [2 * math.pi * i / 10 for i in range(11)]]
    ring = [(x * .86, y * .92, z) for x, y, z in ring]
    b.add(o.chain(ring, .105, .060, .021, 3, 7, 3, lambda p: Vector((p.x, p.y, 0))), o.rusty(9.0))
    # A torn end off the fin, and the "on loan" tag.
    s.on("_line").add(o.chain([(0, 0, 0), (0, -.10, -.10), (.02, -.24, -.17), (.02, -.40, -.19)], .058, .034, .012, 3, 7, 3), o.rusty(10.0))
    s.on("_loan_tag").add(k.plate([(-.06, -.21), (.06, -.21), (.06, -.04), (.03, 0), (-.03, 0), (-.06, -.04)], .012, .003), "E8D8A8", rot(y=80), flat=True)
    # Tail and its crescent.
    t = s.on("_tail")
    parts = [vm.moved(o.vertebra(lerp(.080, .050, i / 5), .150, lerp(.09, .04, i / 5), .5, lerp(.07, .01, i / 5)), tr(0, lerp(.21, .02, i / 5), .04 - .165 * i)) for i in range(6)]
    t.add(vm.merge(*parts), o.bony(77.0, 6))
    rays = [((0, .01, 0), (0, .80 - .13 * i, -.42 - .06 * i), (0, -.03, -.10)) for i in range(4)] + [((0, -.01, 0), (0, -.48 + .10 * i, -.34 - .05 * i), (0, .03, -.09)) for i in range(3)]
    s.on("_tail_fin").add(*fin(rays, 79.0, .036))


def javelins(s):
    """A tooth nobody has a name for, on an anchor bar."""
    for node in ("_javelin", "_sling"):
        j = s.on(node)
        j.add(vm.lathe([(.004, -.640), (.022, -.585), (.019, -.56), (.020, 0), (.018, 1.22), (0, 1.23)], 8), o.rusty(12.0))
        blade = k.plate([(-.060, 0), (.055, 0), (.078, .075), (.066, .170), (.030, .300), (-.030, .430), (-.028, .300), (-.050, .170), (-.075, .075)], .034, .013)
        j.add(blade, lambda co: blend(rgb("C09A5C"), rgb("FFFAEA"), smoothstep(1.24, 1.42, co[1])), tr(0, 1.215, 0) @ rot(y=90), flat=True)
        for i in range(4):
            y = 1.33 + i * .070
            for z in (-1, 1):
                j.add(vm.moved(o.tooth(.026, .013, 0, .5, 4), rot(x=62 * z)), "F4E8CC", tr(0, y, (.066 - .010 * i) * -z + (.004 if z > 0 else -.005 * i)))
        j.add(o.vertebra(.044, .080, 0, 0, .030), o.bony(81.0, 16), tr(0, 1.195, 0) @ rot(x=90))
        j.add(vm.torus(.030, .012, 10, 5), EMBER, tr(0, 1.135, 0))
        coil = [(math.cos(a) * .030, 1.10 - a * .0165, math.sin(a) * .030) for a in [i * 1.0 for i in range(10)]]
        j.add(vm.tube(coil, .009, 4), "6A4A30")
        j.add(vm.lathe([(.024, -.10), (.028, -.09), (.028, .10), (.024, .11)], 8), "6A4A30")


def build(b):
    s = Skin(b, __file__)
    s.body(drop=["head", "forearm_fin", "belt"] + list(range(7, 19)) + list(range(22, 53)) + list(range(55, 69)) + [125, 126, 127, 128, 129, 130, 131, 162, 163, 164, 165, 166, 167])
    head(s)
    trunk(s)
    tail(s)
    limbs(s)
    jarvis(s)
    javelins(s)
