"""Lava Panther (Deep Space): Cinder.

A cat of volcanic glass that is still molten inside. The panther's head is a
faceted mask over the sealed helmet, with two lit eyes and thin lava cracks up
the brow; glass splinters stand on her shoulders (_ruff_l, _ruff_r) and down
her spine (_fin); her forearm blades are knapped glass with a hot edge, every
finger ends in a claw, and a long tail (_tail) hangs behind.
"""

import math

import numpy as np
import vm
from skinkit import Skin
from skins import _fire_rock as f
from vm import Vector, lerp, rot, smoothstep, tr
from voyagers import cinder, o6kit as k

GLASS, SHEEN = "1B1822", "57506B"
HOT, CORE = "FF6A1Ag", "FFC04Ag"
CRACK, EDGE = "var:_seam_mat", "var:_blade_mat"
GLASSY = f.mottled("231F2C", "5C5574", 11.0)


def face(p):
    q = k.mirror(p)
    d = k.ell(q, (0, .055, -.045), (.126, .112, .150))
    d = k.su(d, k.ell(q, (0, -.045, -.055), (.108, .105, .115)), .05)
    d = k.su(d, k.ell(q, (.078, -.026, .042), (.050, .050, .062)), .04)
    d = k.su(d, k.cap(q, (0, .078, .070), (0, .006, .168), .032, .021), .035)
    d = k.su(d, k.ell(q, (.024, -.034, .140), (.040, .036, .054)), .022)
    d = k.su(d, k.ell(q, (0, -.082, .088), (.044, .030, .076)), .020)
    d = k.su(d, k.cap(q, (.030, .092, .100), (.108, .104, .030), .018, .014), .024)
    d = k.ss(d, k.ell(q, (.064, .053, .118), (.036, .017, .040)), .012)
    d = k.ss(d, k.cap(q, (0, -.064, .205), (.074, -.048, .085), .007), .010)
    return d


def head(s):
    pen = s.on("head")
    pen.place = vm.scl(1.14, 1.14, 1.14)
    view = (0, .010, .010)
    bm = k.sculpt(face, view, k.dense_front(24, 14), [-78, -62, -50, -40, -31, -24, -17, -10, -3, 4, 11, 18, 25, 32, 40, 50, 63, 78], .32)
    pen.add(bm, GLASSY, flat=True)
    for q in (-1, 1):
        # Eyes: a long hot slit with a slit pupil.
        p = f.surface(face, view, .064 * q, .053)
        m = tr(p.x, p.y, p.z - .002) @ rot(y=30 * q, z=16 * q)
        pen.add(vm.ellipsoid(.038, .0165, .014, 12, 6), "var:_visor_mat", local=m)
        pen.add(vm.ellipsoid(.0052, .0165, .0165, 6, 4), "160C08", local=m)
        # Fangs over the lower jaw, whisker cracks on the cheeks.
        p = f.surface(face, view, .030 * q, -.048)
        pen.add(f.horn([(p.x, p.y, p.z - .012), (p.x + .002 * q, p.y - .028, p.z - .004), (p.x - .002 * q, p.y - .058, p.z - .016)], .0105, .0015, 6), "F4ECDC")
        for j, (x0, y0, x1, y1) in enumerate(((.052, -.020, .098, .000), (.052, -.034, .104, -.030))):
            pts = [f.surface(face, view, lerp(x0, x1, t) * q, lerp(y0, y1, t)) for t in (0, .33, .66, 1)]
            pen.add(f.crack(pts, .0042), CRACK)
        # Lava up the brow and over the crown.
        for rows in (((.018, .080), (.030, .108), (.022, .132), (.046, .150)), ((.030, .108), (.062, .122), (.082, .140))):
            pts = [f.surface(face, view, x * q, y) for x, y in rows]
            pen.add(f.crack(pts, .0052), CRACK)
        # Ears that can turn.
        out, lining = f.ear(.062, .135, point=.8)
        e = "_ears[%d]" % (0 if q > 0 else 1)
        m = rot(z=-20 * q) @ rot(y=16 * q)
        s.on(e).add(out, GLASSY, local=m)
        s.on(e).add(lining, "FF7A2A", local=m)
    p = f.surface(face, view, 0, .004)
    pen.add(k.block(.040, .024, .026, .008, (1.25, 1)), "0E0B10", local=tr(0, p.y, p.z - .004) @ rot(x=-18), flat=True)


def ruff(s):
    """Glass splinters standing on each shoulder, hot where they broke out."""
    rows = ((.02, .055, .045, .25, .040, 14, 0), (.055, .040, -.015, .31, .046, 34, -14), (.075, .015, -.085, .24, .038, 52, -34), (.015, .040, -.105, .23, .036, 18, -46),
            (.085, .000, .040, .18, .032, 62, 18))
    for q, name in ((1, "_ruff_l"), (-1, "_ruff_r")):
        for i, (x, y, z, ln, r, out, back) in enumerate(rows):
            d = rot(x=back) @ rot(z=-out) @ Vector((0, 1, 0))
            d.x *= q
            m = f.aim((x * q, y, z), d, i * 40)
            s.on(name).add(f.shard(ln, r, 5, seed=i + q), f.mottled("1B1822", "6A6286", 14, i), local=m, flat=True)
            s.on(name).add(vm.lathe([(r * .98, 0), (r * 1.05, .012), (r * .7, .030)], 7), HOT, local=m @ tr(0, -.006, 0))


def collar(s):
    """Her team, seen from anywhere: a collar, and a band round each arm."""
    m = tr(0, .592, .012) @ rot(x=10) @ vm.scl(1.12, 1, 1)
    s.on("torso").add(vm.torus(.138, .030, 22, 7), "1B1822", local=m)
    s.on("torso").add(vm.torus(.150, .023, 26, 6), "team", local=m)
    for q in (1, -1):
        s.on("arm_l" if q > 0 else "arm_r").add(vm.torus(.078, .015, 16, 6), "team", local=tr(.012 * q, -.085, 0) @ rot(z=8 * q))


def spine(s):
    for i in range(5):
        ln = .30 - .035 * i
        name = "_fin[%d]" % i
        d = Vector((0, .66, -.75))
        s.on(name).add(f.shard(ln, .046 - .004 * i, 5, seed=i * 2), f.mottled("1B1822", "6A6286", 14, i), local=f.aim((0, .02, -.01), d, 90), flat=True)
        s.on(name).add(f.shard(ln * .92, .024, 4, seed=i), EDGE, local=f.aim((0, .058, -.004), d + Vector((0, .10, 0)), 90), flat=True)
        for q in (-1, 1):
            s.on(name).add(f.shard(ln * .58, .026, 4, seed=i + q), GLASSY, local=f.aim((.030 * q, .0, -.005), d + Vector((.55 * q, -.1, 0)), 30), flat=True)


def tail(s):
    line = f.spline([(0, .01, -.11), (.02, -.12, -.24), (.07, -.34, -.33), (.16, -.56, -.38), (.29, -.67, -.44), (.42, -.60, -.50), (.47, -.44, -.52)], 5)
    n = len(line) - 1
    names = ["_tail[%d]" % i for i in range(4)]
    radii = [lerp(.044, .021, i / n) * (1.0 + .10 * math.sin(i * 1.9)) for i in range(n + 1)]
    pen = f.chain(s, names, "hips", line)
    pen.add(vm.tube(line, .04, 8, radii), GLASSY)
    for a in range(3, n - 1, 5):
        pts = []
        for j in range(4):
            i = min(a + j, n)
            d = (line[min(i + 1, n)] - line[max(i - 1, 0)]).normalized()
            side = d.cross(Vector((0, 1, .3))).normalized()
            up = side.cross(d)
            q = j * 1.0 + a
            pts.append(line[i] + (side * math.cos(q) + up * math.sin(q)) * radii[i] * .98)
        pen.add(f.crack(pts, .0085), CRACK)
    # The tip is a bundle of splinters, still hot.
    tip, d = line[-1], (line[-1] - line[-3]).normalized()
    for i in range(5):
        a = i * 2 * math.pi / 5
        o = Vector((math.cos(a), 0, math.sin(a)))
        pen.add(f.shard(.13, .022, 4, seed=i), GLASSY if i % 2 else EDGE, local=f.aim(tip - d * .02, d + o * .42), flat=True)
    pen.add(f.shard(.17, .024, 5, seed=2), EDGE, local=f.aim(tip - d * .02, d), flat=True)


def limbs(s):
    for name, blade, q in (("arm_l", "_blades[0]", 1), ("arm_r", "_blades[1]", -1)):
        pen = s.on(name)
        for i in range(4):
            x = (-.033 + .022 * i) * 1.0 + .010 * q
            pts = [(x, -.655, .022), (x * 1.1, -.700, .050), (x * 1.15, -.752, .056), (x * 1.1, -.792, .036)]
            pen.add(f.horn(pts[:3], .0125, .0085, 6), "2A2634")
            pen.add(f.horn(pts[1:], .0088, .0014, 6), HOT)
        # A knapped blade: glass down the middle, molten along the edge.
        out = [(.004, .13), (.034, .06), (.026, -.02), (.044, -.10), (.034, -.18), (.046, -.27), (.030, -.36), (-.004, -.47), (-.012, -.30), (-.008, -.08)]
        glass = vm.slab([(x, y) for x, y in reversed(out)], .024, .008, 1)
        s.on(blade).add(glass, f.mottled("1B1822", "6A6286", 16, 2), local=tr(0, 0, .026) @ rot(y=-90), flat=True)
        edge = vm.tube([(0, y, .026 + x) for x, y in out[1:8]], .008, 5, [.004, .007, .009, .008, .009, .007, .002])
        s.on(blade).add(edge, EDGE)
        s.on(blade).add(f.crack([(.013, .06, .040), (.013, -.05, .048), (.013, -.15, .040), (.013, -.28, .050)], .0035), CRACK)
        s.on(blade).add(f.crack([(-.013, .06, .040), (-.013, -.05, .048), (-.013, -.15, .040), (-.013, -.28, .050)], .0035), CRACK)
    for name, q in (("leg_l", 1), ("leg_r", -1)):
        for rows in (((24, -.05), (40, -.13), (18, -.20), (34, -.28), (20, -.35)), ((40, -.13), (74, -.17), (88, -.25))):
            s.on(name).add(f.crack(f.on_body(cinder.THIGH, [(d * q, y) for d, y in rows], .012), .0088), CRACK)
        # Claws over the toes.
        for x in (-.028, 0, .028):
            s.on(name).add(f.horn([(x, -.925, .165), (x * 1.1, -.930, .200), (x * 1.15, -.968, .224)], .013, .002, 6), HOT)


def chest(s):
    pen = s.on("torso")
    for rows in (((-6, .66), (8, .60), (-8, .54), (10, .47), (-4, .40), (8, .32), (-2, .24)), ((8, .60), (34, .63), (52, .70)), ((-8, .54), (-36, .56), (-58, .64)), ((10, .47), (38, .43), (56, .35)), ((-4, .40), (-32, .36), (-50, .27))):
        pen.add(f.crack(f.on_body(cinder.BODY, rows, .030), .0115), CRACK)


def build(b):
    s = Skin(b, __file__)
    s.design["hide"] = ["_sash_l", "_sash_r"]
    paints = {}

    def glass(p):
        if p["color"] is not None:
            i = p["i"]
            p["color"] = f.mottled("1D1A24", "4A445E", 10.0, i * 1.7)
    s.body(drop=["helmet", "courier", "fin", 13, 14] + [107, 108, 109, 110, 111, 112, 128, 129, 130, 131, 132, 133], change=glass)
    head(s)
    ruff(s)
    collar(s)
    spine(s)
    tail(s)
    limbs(s)
    chest(s)
