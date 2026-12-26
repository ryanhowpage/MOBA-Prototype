"""Dragonworks (Flagship): Regolith.

The dig crew rebuilt their mining rig as a dragon. The rig keeps its furnace
window, ram bumper, exhausts, clamp and drill; the cab, the ore bin and the
rocks bolted on for armor are gone. In their place: a riveted neck and head with
a hinged jaw, plates of scale on the shoulders and knees, claws on the feet and
a row of fins down the back.

It grows: a hatchling with big eyes and stub horns, a drake with gold horns and
its first wings, and an ember dragon with full wings, a crown of horns and a
tail. The joints are in entities/models/skins/regolith_dragonworks.gd.
"""

import math

import vm
from skinkit import Skin, curve, rgb
from vm import Matrix, Vector, lerp, rot, scl, smoothstep, tr
from voyagers import o6kit as k

FLIP = scl(-1, 1, 1)
HULL = "hull+ink"
BLACK = "1A1614"
MOUTH = "3A1418"
# The joints, as the model script places them.
WING, HAND = Vector((.35, .91, -.45)), Vector((.52, .52, -.09))
TAIL = (Vector((0, .14, -.50)), Vector((.12, -.06, -.92)), Vector((.48, -.19, -1.14)))


class Look:
    """What changes from one form to the next."""

    def __init__(self, form):
        self.f = form
        pick = lambda *a: a[form - 1]
        self.scale = pick("2F7A5C", "1F6E78", "8E1F22")
        self.deep = pick("1B4637", "0F3B46", "3E0D12")
        self.light = pick("58A67A", "3FA3A6", "C8402E")
        self.belly = pick("DCC898", "E4CC90", "E8A552")
        self.horn = pick("F2E3B8", "E3B04B", "E3B04B")
        self.root = pick("A08A5E", "8A5A1C", "5E3414")
        self.shine = pick("", "m", "m")      # gold from the second form on
        self.brass = pick("8A6A2E", "A8792C", "A8792C")
        self.skin = pick("", "11504F", "7E1620")     # wing leather: at the bones, between them, at the edge
        self.sail = pick("", "2FA594", "D0452A")
        self.edge = pick("", "F2C866", "FFAE3C")
        self.snout = pick(.30, .38, .45)
        self.eye = pick(1.28, 1.0, .92)


def fade(low, high, a, b, axis=1):
    lo, hi = rgb(low), rgb(high)
    return lambda co: tuple(lerp(x, y, smoothstep(a, b, co[axis])) for x, y in zip(lo, hi))


def both(shape):
    """`shape()` and its mirror image."""
    return vm.merge(shape(), vm.moved(shape(), FLIP.copy()))


def horn(pts, r, look, rings=0):
    """A curved horn through `pts`, dark at the root, with ridges round it."""
    line = curve([Vector(p) for p in pts], 4)
    n = len(line) - 1
    rad = [max(r * (1 - (i / n) ** 1.35), .004) * (1 + (.10 if rings and i % 2 and i < n * .75 else 0)) for i in range(n + 1)]
    lo, hi, root = rgb(look.root), rgb(look.horn), line[0]
    far = (line[-1] - root).length

    def color(co):
        t = smoothstep(.0, .62, (Vector(co) - root).length / far)
        return tuple(lerp(a, b, t) for a, b in zip(lo, hi))
    return vm.tube(line, r, 7, rad), color


def fin(h, l, w=.030):
    """A blade that leans back, standing on y 0."""
    return k.shard([(w, 0, l * .08), (-w, 0, l * .08), (0, 0, l * .52), (0, 0, -l * .48), (0, h, -l * .62), (0, h * .52, l * .16), (w * .5, h * .4, -l * .12), (-w * .5, h * .4, -l * .12)], .004)


def scales(w, h, n, thick=.030):
    """A plate hanging down from y 0, its lower edge cut into `n` scales."""
    o = [(w / 2, 0), (-w / 2, 0)]
    step = w / n
    for i in range(n):
        x = -w / 2 + step * i
        o += [(x, -h * .66), (x + step * .28, -h * .92), (x + step * .72, -h * .92)]
    o.append((w / 2, -h * .66))
    return vm.slab(o[::-1] if area(o) < 0 else o, thick, .007, 1)


def area(o):
    return sum(p[0] * q[1] - q[0] * p[1] for p, q in zip(o, o[1:] + o[:1]))


def tooth(ln, r):
    """Point down, its root at the origin."""
    return vm.moved(k.shard([(r, 0, -.012), (0, r, -.012), (-r, 0, -.012), (0, -r, -.012), (r * .7, 0, ln * .5), (0, r * .7, ln * .5), (-r * .7, 0, ln * .5), (0, -r * .7, ln * .5), (0, -r * .4, ln)], 0), rot(x=90))


def studs(spots, r=.012):
    return vm.merge(*[vm.moved(vm.ellipsoid(r, r, r, 5, 3), tr(*p)) for p in spots])


def talon(ln, w, drop=.05):
    """A claw along +Z that hooks down."""
    pts = [(0, 0, 0), (0, .018, ln * .4), (0, .0, ln * .75), (0, -drop, ln)]
    return vm.moved(vm.tube(curve([Vector(p) for p in pts], 2), w, 6, [w * (1 - (i / 6) ** 1.6) + .003 for i in range(7)]), Matrix.Identity(4))


# ---------------------------------------------------------------- head

def head(s, o):
    p, L, f = s.on("_snout"), o.snout, o.f
    wide = 1.06 if f == 1 else 1.0
    # Skull and snout: one faceted casting, eight-sided all the way along.
    rows = [(-.22, .130, .02, .160), (-.12, .195, -.03, .235), (.02, .232, -.05, .272), (.13, .228, -.05, .250), (.235, .182, -.03, .172),
            (.235 + L * .55, .148, -.012, .128), (.235 + L * .86, .156, -.012, .150), (.235 + L, .142, .0, .134), (.265 + L, .095, .018, .085)]

    def ring(hw, lo, hi):
        h = hi - lo
        half = [(hw * .84, lo), (hw, lo + h * .32), (hw * .80, lo + h * .74), (hw * .36, hi)]
        return [(x * wide, y) for x, y in half] + [(-x * wide, y) for x, y in half[::-1]]
    p.add(k.bevel(k.sweep([(0, 0, r[0]) for r in rows], (1, 0, 0), [ring(*r[1:]) for r in rows]), .007), HULL, flat=True)
    # Roof of the mouth.
    p.add(k.shard([(x * s1, y, z) for s1 in (-1, 1) for x, z in ((.15, .05), (.115, .22 + L)) for y in (-.030, -.012)], 0), MOUTH, flat=True)
    # Plates shingled down the nose, the last one over the nostrils.
    for i in range(3):
        z, w = lerp(.27, .22 + L * .80, i / 2), lerp(.150, .115, i / 2)
        y = lerp(.166, .150, i / 2) + (.0 if i < 2 else .008)
        plate = [(w * .5, .0, -.075), (w * .5, .0, .02), (0, .0, .080), (0, .020, .050), (w * .28, .018, -.075)]
        p.add(k.shard([(x * d, a, b) for d in (-1, 1) for x, a, b in plate], .004), fade(o.deep, o.light, -.05, .08, 2), tr(0, y, z) @ rot(x=6 - 3 * i), flat=True)
    # Nostrils, with a raised rim.
    for d in (-1, 1):
        at = tr(.088 * d * wide, .118, .225 + L * .93) @ rot(y=34 * d) @ rot(x=-30)
        p.add(vm.torus(.030, .012, 9, 5), o.light, at @ rot(x=90))
        p.add(vm.ellipsoid(.028, .028, .008, 8, 4), BLACK + "n", at @ tr(0, 0, .004))
    eyes(p, o, wide)
    # Cheek guards over the hinge of the jaw: a scalloped plate and a big pin.
    for d in (-1, 1):
        at = tr(.236 * d * wide, .030, .060) @ rot(y=90 * d) @ rot(z=-0)
        p.add(vm.slab([(-.13, .07), (-.15, -.03), (-.08, -.10), (.04, -.105), (.10, -.05), (.07, .06), (0, .10)], .030, .007, 1), o.scale, at, flat=True)
        p.add(vm.moved(vm.lathe([(.058, 0), (.058, .012), (.044, .022), (.020, .022)], 12), rot(x=90)), o.brass + "m", at @ tr(-.02, -.030, .012))
        p.add(studs([(-.105, .02, .017), (.045, .035, .017), (-.02, .075, .017)], .010), o.belly, at)
        # Spikes swept back from the cheek.
        for i, (y, ln) in enumerate(((.045, .15), (-.045, .11))[:2]):
            ln *= (.8, 1.0, 1.25)[f - 1]
            bm, c = horn([(0, 0, 0), (.035 * d, .0, -ln * .5), (.045 * d, .030, -ln)], .024, o)
            p.add(bm, c if f == 1 else c, tr(.225 * d * wide, y, -.055))
    # Horns.
    pair(p, (((.125, .235, -.07), (.175, .335, -.15), (.19, .415, -.27)), ((.130, .235, -.05), (.23, .370, -.12), (.285, .545, -.25), (.265, .685, -.42)),
             ((.130, .235, -.04), (.27, .355, -.08), (.385, .540, -.20), (.375, .765, -.33)))[f - 1], (.046, .056, .064)[f - 1], o, 1)
    if f == 3:
        pair(p, ((.200, .150, -.10), (.330, .165, -.19), (.420, .260, -.31), (.425, .390, -.40)), .044, o, 1)
        pair(p, ((.060, .265, -.05), (.085, .385, -.12), (.080, .500, -.24)), .030, o)
        bm, c = horn([(0, .13, .225 + L * .70), (0, .235, .235 + L * .74), (0, .325, .215 + L * .64)], .034, o)
        p.add(bm, c)
    # A small crest between the horns.
    for i in range((2, 3, 0)[f - 1]):
        p.add(fin((.095, .125)[f - 1] * (1 - .12 * i), .105), fade(o.deep, o.horn, .02, .10), tr(0, .255 - .045 * max(i - 0, 0), .03 - .10 * i) @ rot(x=-8 - 14 * i), flat=True)
    # Teeth along the upper jaw, two long ones near the front.
    for d in (-1, 1):
        for i in range(6):
            t = i / 5
            z = lerp(.165, .215 + L * .97, t)
            x = float(lerp(.176, .118, min(t * 1.25, 1))) * wide
            ln = (.050, .062, .056, .074, .064, .098)[i] * (.82, 1.0, 1.12)[f - 1]
            p.add(tooth(ln, ln * .27), "F4EBD2", tr(x * d, -.010, z) @ rot(z=5 * d))
    for x in (-.045, .045):
        p.add(tooth(.045, .012), "F4EBD2", tr(x, .012, .250 + L))
    jaw(s, o, wide)
    neck(s, o)


def pair(p, pts, r, o, collar=0):
    for d in (-1, 1):
        line = [(x * d, y, z) for x, y, z in pts]
        bm, c = horn(line, r, o, 1)
        p.add(bm, c if not o.shine else c)
        if collar:
            a, b = Vector(line[0]), Vector(line[1])
            turn = Vector((0, 1, 0)).rotation_difference(b - a).to_matrix().to_4x4()
            p.add(vm.lathe([(r * 1.30, -.03), (r * 1.34, .018), (r * 1.10, .034), (r * .9, .034)], 10), o.brass + "m", Matrix.Translation(a) @ turn)


def eyes(p, o, wide):
    e = o.eye
    for d in (-1, 1):
        at = k.place((.163 * d * wide, .172, .182), (.66 * d, .42, .62)) @ rot(z=-16 * d)
        p.add(vm.ellipsoid(.088 * e, .064 * e, .022, 14, 6), BLACK, at @ tr(0, 0, -.004))
        p.add(vm.ellipsoid(.072 * e, .050 * e, .030, 14, 8), "FFC24Ag", at @ tr(0, -.002, .004))
        p.add(vm.ellipsoid(.018 * e, .046 * e, .036, 8, 6), "060404n", at @ tr(0, -.002, .004))
        # A heavy brow, low in the middle: the hatchling's sits higher.
        up = .016 if o.f == 1 else .0
        pts = [(.030, .200, .305), (.030, .235, .290), (.075, .262, .120), (.120, .215, .285), (.262, .262, .060), (.255, .285, -.020), (.175, .300, .030), (.235, .222, .120)]
        p.add(k.shard([(x * d * wide, y + up * (1 + x * 3), z) for x, y, z in pts], .006), o.deep if o.f > 1 else o.scale, flat=True)
        p.add(studs([(.225 * d * wide, .282 + up * 1.6, .040), (.150 * d * wide, .275 + up * 1.4, .115)], .011), o.brass + "m")


def jaw(s, o, wide):
    p, L = s.on("_jaw"), o.snout
    ajar = rot(x=(9, 11, 14)[o.f - 1])  # how far it hangs open at rest
    rows = [(-.03, .150, -.075, .005), (.10, .172, -.115, .010), (.235, .148, -.112, .008), (.215 + L * .7, .112, -.082, .010), (.215 + L, .088, -.062, .014), (.245 + L, .050, -.040, .010)]

    def ring(hw, lo, hi):
        half = [(hw * .50, lo), (hw * .95, lo * .45), (hw, hi)]
        return [(x * wide, y) for x, y in half] + [(-x * wide, y) for x, y in half[::-1]]
    body = k.bevel(k.sweep([(0, 0, r[0]) for r in rows], (1, 0, 0), [ring(*r[1:]) for r in rows]), .006)
    a, b = rgb(o.belly), rgb(o.scale)
    p.add(body, lambda co: tuple(lerp(x, y, smoothstep(-.090, -.035, co.y)) for x, y in zip(a, b)), ajar, flat=True)
    # Mouth: a dark tray, a tongue (or the fire behind it).
    p.add(k.shard([(x * d, y, z) for d in (-1, 1) for x, z in ((.125, .03), (.075, .20 + L)) for y in (.004, .018)], 0), MOUTH, ajar, flat=True)
    p.add(k.sweep([(0, .022, .08), (0, .034, .20), (0, .030, .19 + L * .5), (0, .040, .17 + L * .82)], (1, 0, 0), [k.chamfered(w, .022, .008) for w in (.09, .10, .085, .03)]), "C2504A", ajar)
    if o.f == 3:
        p.add(vm.ellipsoid(.085, .040, .070, 10, 6), "FF8A2Ag", ajar @ tr(0, .040, .070))
    for d in (-1, 1):
        for i in range(5):
            t = i / 4
            ln = (.045, .052, .048, .058, .082)[i] * (.82, 1.0, 1.12)[o.f - 1]
            at = tr(lerp(.140, .078, t) * d * wide, .010, lerp(.20, .205 + L * .94, t))
            p.add(vm.moved(tooth(ln, ln * .27), scl(1, -1, 1)), "F4EBD2", ajar @ at @ rot(z=-8 * d))
        # A row of plates with rivets along the lip, and the hinge's strap.
        p.add(studs([(lerp(.176, .118, t) * d * wide * .98, -.022, lerp(.13, .20 + L * .8, t)) for t in (0, .33, .66, 1)], .010), o.brass + "m", ajar)
    # Chin spikes.
    n = (1, 2, 3)[o.f - 1]
    for i in range(n):
        bm, c = horn([(0, 0, 0), (0, -.05, -.02), (0, -.085 - .02 * o.f, -.075)], .020, o)
        p.add(bm, c, ajar @ tr(0, -.085, .20 + L * (.75 - .33 * i)))


def neck(s, o):
    p = s.on("_body")
    p.add(vm.lathe([(.225, .80), (.205, .86), (.175, .95), (.150, 1.03)], 14), "2A2320", tr(0, 0, .02))
    for i in range(3):
        y, r = .835 + .055 * i, .262 - .030 * i
        bm = vm.lathe([(r * .80, -.030), (r, -.026), (r * .97, .010), (r * .80, .030)], 12)
        p.add(bm, fade(o.deep, o.scale, -.02, .02), tr(0, y, .02 + .008 * i) @ rot(x=6) @ scl(1, 1, .92))


# ---------------------------------------------------------------- body

def back(s, o):
    """Overlapping shells where the bin was, team light along both edges, and
    fins that ride on the loose ore's joint, so they rattle as it did."""
    p = s.on("_body")
    p.add(k.shard([(x * d, y, z) for d in (-1, 1) for x, y in ((.36, .83), (.30, .95), (.12, 1.01)) for z in (-.05, -.43)], .008), o.deep, flat=True)
    for i in range(4):
        z, up = -.085 - .105 * i, .012 * i
        line = [(.385 * math.sin(a), .845 + up + .195 * math.cos(a) ** .8, z) for a in [math.radians(-86 + 172 * j / 6) for j in range(7)]]
        sec = [(-.075, -.010), (.060, -.012), (.075, .0), (.060, .014), (-.075, .010)]
        tilt = math.radians(-11)
        sec = [(a * math.cos(tilt) - c * math.sin(tilt), a * math.sin(tilt) + c * math.cos(tilt)) for a, c in sec]
        p.add(k.sweep(line, (0, 0, -1), sec), fade(o.light, o.scale, z - .07, z + .05, 2), flat=True)
    for d in (-1, 1):
        p.add(k.block(.050, .030, .44, .006), o.brass, tr(.392 * d, .862, -.245), flat=True)
        p.add(k.block(.028, .026, .40, .005), "team", tr(.402 * d, .884, -.245), flat=True)
    q = s.on("_ore")  # its joint is at (0, .86, -.25)
    size = (.62, .86, 1.0)[o.f - 1]
    for i, (z, h) in enumerate(((.175, .20), (.060, .27), (-.060, .29), (-.180, .22))):
        q.add(fin(h * size, .165, .032), fade(o.deep, o.horn, .03, h * size * .85), tr(0, .150 + .010 * i, z) @ rot(x=-6 - 5 * i), flat=True)
        q.add(k.block(.085, .030, .130, .008), o.brass, tr(0, .150 + .010 * i, z - .01) @ rot(x=-4), flat=True)
    # The rig's plate stays on the tail board.
    # Scales down both flanks, over the skirt plates.
    for d in (-1, 1):
        for z, w in ((.215, .36), (-.225, .36)):
            p.add(scales(w, .155, 3, .022), fade(o.light, o.scale, -.15, -.04), tr(.606 * d, .345, z) @ rot(y=90 * d) @ rot(x=-7), flat=True)
    # Scales across the chest, under the chin.
    p.add(scales(.80, .150, 7, .026), fade(o.light, o.deep, -.15, -.01), tr(0, .735, .390) @ rot(x=-33), flat=True)
    if o.f == 1:
        return
    # Sockets the wings stand in.
    for d in (-1, 1):
        p.add(vm.moved(vm.lathe([(.080, -.05), (.080, .03), (.055, .050)], 12), rot(x=90)), o.brass, tr(.345 * d, .905, -.455) @ rot(y=180))


def shoulder(s, o, node, d):
    """Three shingled plates over the arm's frame, and a horn from the second
    form on. The arm's own space: x out from the hull."""
    p = s.on(node)
    for i, (x, y, tilt, w, h) in enumerate(((.225, .075, 66, .33, .19), (.150, .175, 42, .38, .20), (.020, .240, 14, .40, .22))):
        # Hangs outward: its lower edge points away from the hull.
        at = tr(x * d - .10 * d * math.cos(math.radians(tilt)), y + .10 * math.sin(math.radians(tilt)) * .4, 0) @ rot(z=(90 - tilt) * d) @ rot(y=90 * d)
        p.add(scales(w, h, 3, .032), fade(o.light, o.scale, -h, -h * .35), at, flat=True)
        p.add(studs([(z, -.030, .020) for z in (-w * .36, w * .36)], .014), o.brass + "m", at)
    if o.f == 1:
        return
    big = 1.0 if o.f == 3 else .72
    for z in ((0,) if o.f == 2 else (-.10, .10)):
        bm, c = horn([(0, 0, 0), (.05 * d * big, .10 * big, -.02), (.055 * d * big, .21 * big, -.09)], .036 * big, o, 1)
        p.add(bm, c, tr(.075 * d, .245, z))


def limbs(s, o):
    # The tow chain, slack between its shackles.
    links = []
    for i in range(9):
        x = -.24 + .06 * i
        links.append(vm.moved(vm.torus(.026, .010, 7, 3), tr(x, -.135 * (1 - (x / .27) ** 2), 0) @ rot(z=math.degrees(math.atan2(.27 * x / .27 ** 2, 1))) @ rot(x=90 * (i % 2)) @ scl(1.5, 1, 1)))
    s.on("_chain").add(vm.merge(*links), o.brass + "m")
    for name, d in (("_leg_l", 1), ("_leg_r", -1)):
        p = s.on(name)
        for i, (y, w) in enumerate(((-.205, .24), (-.125, .27))):
            p.add(scales(w, .165, 1 if i == 0 else 2, .036), fade(o.light, o.scale, -.16, -.04), tr(0, y + .010, .185 + .022 * i) @ rot(x=-9), flat=True)
        p.add(studs([(-.10, -.135, .230), (.10, -.135, .230)], .014), o.brass + "m")
        # Claws: three ahead, one behind.
        for x, turn in ((-.140, -14), (0, 0), (.140, 14)):
            p.add(vm.moved(talon(.200, .040, .038), scl(1, 1.05, 1)), fade(o.root, o.horn, .02, .12, 2), tr(x, -.566, .200 - abs(x) * .22) @ rot(y=turn))
            p.add(k.block(.094, .060, .070, .010), o.deep, tr(x, -.566, .225 - abs(x) * .22) @ rot(y=turn), flat=True)
        p.add(talon(.13, .032, .040), fade(o.root, o.horn, .01, .09, 2), tr(0, -.560, -.195) @ rot(y=180))
    shoulder(s, o, "_clamp_arm", 1)
    shoulder(s, o, "_drill_arm", -1)
    # The clamp ends in two hooked talons a side.
    for name, d in (("_jaw_a", 1), ("_jaw_b", -1)):
        p = s.on(name)
        for y in (-.062, .062):
            pts = [(.078 * d, y, .345), (.064 * d, y, .430), (.020 * d, y, .490), (-.045 * d, y * .8, .515)]
            p.add(vm.tube(curve([Vector(q) for q in pts], 2), .040, 6, [.044 * (1 - (i / 6) ** 1.7) + .003 for i in range(7)]),
                  lambda co, lo=rgb(o.root), hi=rgb(o.horn): tuple(lerp(a, b, smoothstep(.35, .46, co.z)) for a, b in zip(lo, hi)))
        p.add(k.block(.105, .185, .060, .010), o.deep, tr(.076 * d, 0, .345) @ rot(y=-10 * d), flat=True)


# ---------------------------------------------------------------- wings

def sheet(pts, thick=.012):
    """A closed leather sheet from rows of points."""
    import bmesh
    nu, nv = len(pts), len(pts[0])
    nrm = [[(Vector(pts[min(i + 1, nu - 1)][j]) - Vector(pts[max(i - 1, 0)][j])).cross(Vector(pts[i][min(j + 1, nv - 1)]) - Vector(pts[i][max(j - 1, 0)])) for j in range(nv)] for i in range(nu)]
    mean = sum((n for r in nrm for n in r), Vector()).normalized()
    bm = bmesh.new()
    a = [[bm.verts.new(p + mean * thick * .5) for p in r] for r in pts]
    b = [[bm.verts.new(p - mean * thick * .5) for p in r] for r in pts]
    for i in range(nu - 1):
        for j in range(nv - 1):
            bm.faces.new((a[i][j], a[i + 1][j], a[i + 1][j + 1], a[i][j + 1]))
            bm.faces.new((b[i][j], b[i][j + 1], b[i + 1][j + 1], b[i + 1][j]))
    rim = [(i, 0) for i in range(nu)] + [(nu - 1, j) for j in range(1, nv)] + [(i, nv - 1) for i in range(nu - 2, -1, -1)] + [(0, j) for j in range(nv - 2, 0, -1)]
    for (i, j), (m, n) in zip(rim, rim[1:] + rim[:1]):
        bm.faces.new((a[i][j], b[i][j], b[m][n], a[m][n]))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    return bm


def along(line, t):
    """The point a share `t` of the way down a line of points."""
    legs = [(b - a).length for a, b in zip(line, line[1:])]
    left = t * sum(legs)
    for a, b, n in zip(line, line[1:], legs):
        if left <= n or b is line[-1]:
            return a.lerp(b, min(left / n, 1.0))
        left -= n


def wing(s, o, side):
    node, hand = ("_wing_l", "_hand_l") if side > 0 else ("_wing_r", "_hand_r")
    b = s.b
    arm_bone, hand_bone = b.bone(node), b.bone(hand)
    full = o.f == 3
    elbow, wrist = Vector((.20, .30, -.02)), HAND
    reach = 1.0 if full else .70
    # Finger tips from the wrist; each finger bows a little.
    tips = [Vector(v) * reach for v in ((.62, .08, -.10), (.66, -.34, -.15), (.42, -.66, -.15), (.10, -.80, -.10))]
    lines = [curve([wrist, wrist + t * .5 + Vector((.05, .055, -.02)) * (1 - i * .28) * reach, wrist + t], 3) for i, t in enumerate(tips)]
    root = [wrist, elbow, Vector((.03, .02, .0)), Vector((.045, -.36 if full else -.24, -.03))]
    skin, sail, edge = rgb(o.skin), rgb(o.sail), rgb(o.edge)
    put = lambda bm, color, bone, flat=False: s.on(node, bone).add(bm if side > 0 else vm.moved(bm, FLIP.copy()), color, flat=flat)
    for i in range(4):
        a, c = lines[i], lines[i + 1] if i < 3 else root
        nu, nv = 6, 5
        rows, share, tone = [], {}, {}
        for u in range(nu + 1):
            row = []
            for v in range(nv + 1):
                t = v / nv
                w = math.sin(math.pi * t)
                r = u / nu * (1 - (.22 if i < 3 else .17) * w)      # scalloped edge
                q = along(a, max(r, .02)).lerp(along(c, max(r, .02)), t) + Vector((0, 0, -.075 * w * math.sin(math.pi * min(r * 1.05, 1)) * reach))
                row.append(q)
                key = (round(q.x, 3), round(q.y, 3))
                share[key] = 1.0 if i < 3 else 1.0 - t
                m = min(t, 1 - t) * 2
                base = [lerp(x, y, smoothstep(.05, .85, m)) for x, y in zip(skin, sail)]
                hot = smoothstep(.80 if full else .88, 1.0, u / nu)
                tone[key] = tuple(lerp(x, y, hot * (.9 if full else .55)) for x, y in zip(base, edge))
            rows.append(row)
        find = lambda table: (lambda co, table=table: table[min(table, key=lambda q: (q[0] - abs(co.x)) ** 2 + (q[1] - co.y) ** 2)])
        near, paint = find(share), find(tone)
        put(sheet(rows), paint, lambda co, near=near: {hand_bone: near(co), arm_bone: 1 - near(co)} if 0 < near(co) < 1 else {hand_bone if near(co) >= 1 else arm_bone: 1.0})
    # Fingers.
    for i, line in enumerate(lines):
        r = (.036, .028, .026, .024)[i] * (1 if full else .85)
        n = len(line) - 1
        put(vm.tube(line, r, 6, [lerp(r, .007, (j / n) ** .9) for j in range(n + 1)]), fade_to(o.horn, o.root, wrist, .5 * reach), hand_bone)
    # The arm: two struts with a joint between them, and a ram behind the first.
    for a, c, r0, r1 in ((Vector((0, 0, 0)), elbow, .060, .048), (elbow, wrist, .050, .038)):
        line = [a.lerp(c, t) for t in (0, .12, .5, .88, 1)]
        put(vm.tube(line, r0, 8, [r0 * .8, r0, lerp(r0, r1, .5) * .9, r1 * 1.1, r1 * .9]), o.scale, arm_bone)
    put(vm.moved(vm.cylinder(.062, .062, .110, 12, .010), Matrix.Translation(elbow + Vector((0, 0, -.055))) @ rot(x=90)), o.brass + "m", arm_bone)
    put(vm.moved(vm.cylinder(.052, .052, .096, 12, .010), Matrix.Translation(wrist + Vector((0, 0, -.048))) @ rot(x=90)), o.brass + "m", arm_bone)
    low, high = Vector((.085, -.03, .03)), elbow.lerp(wrist, .45) + Vector((.03, -.045, .015))
    put(vm.tube([low, low.lerp(high, .55)], .026, 8), o.brass, arm_bone)
    put(vm.tube([low.lerp(high, .5), high], .014, 6), "D8D4C6m", arm_bone)
    # Team light along the top of the arm, on both faces.
    way = (wrist - elbow).normalized()
    up = Vector((-way.y, way.x, 0))
    for a, c, lift in ((elbow, wrist, .052), (Vector((0, 0, 0)), elbow, .062)):
        w = (c - a).normalized()
        up = Vector((-w.y, w.x, 0)).normalized()
        put(vm.tube([a.lerp(c, .24) + up * lift, a.lerp(c, .84) + up * lift * .92], .015, 6), "team", arm_bone)
    # A claw on the wrist.
    bm, c = horn([wrist, wrist + Vector((-.02, .11, .02)), wrist + Vector((.04, .21 if full else .17, .06))], .034, o)
    if side < 0:
        c = (lambda was: lambda co: was(Vector((-co.x, co.y, co.z))))(c)
    put(bm, c, hand_bone)


def fade_to(near, far, at, dist):
    a, b = rgb(near), rgb(far)
    return lambda co: tuple(lerp(x, y, smoothstep(0, dist, (Vector((abs(co.x), co.y, co.z)) - at).length)) for x, y in zip(a, b))


# ---------------------------------------------------------------- tail

def tail(s, o):
    p = s.on("_body")
    b = s.b
    bones = [b.bone(n) for n in ("_tail", "_tail_b", "_tail_c")]
    line = curve([TAIL[0], TAIL[0].lerp(TAIL[1], .5) + Vector((-.03, .02, -.04)), TAIL[1], TAIL[1].lerp(TAIL[2], .5) + Vector((-.03, -.02, -.05)), TAIL[2], Vector((.80, -.17, -1.16)), Vector((1.02, -.04, -1.02))], 4)
    n = 12
    scale, belly, deep = rgb(o.scale), rgb(o.belly), rgb(o.deep)
    pts = [along(line, i / n) for i in range(n + 1)]
    joints = [0, 4, 8]
    for i in range(n):
        a, c = pts[i], pts[i + 1]
        t = i / n
        r = lerp(.150, .038, t ** .85)
        bone = bones[2 if i >= joints[2] else 1 if i >= joints[1] else 0]
        z = (c - a).normalized()
        x = Vector((0, 1, 0)).cross(z).normalized()
        frame = Matrix.Translation(a) @ Matrix((x, z.cross(x), z)).transposed().to_4x4()
        ln = (c - a).length
        # A flared shell that covers the start of the next one.
        bm = vm.moved(vm.lathe([(r * .80, -.010), (r * 1.10, ln * .98), (r * 1.05, ln * 1.12), (r * .74, ln * 1.10)], 9), rot(x=90) @ scl(1, 1, 1))
        color = lambda co, r=r, ln=ln: tuple(lerp(q, w, smoothstep(-r * .25, -r * .62, co.y)) for q, w in zip([lerp(e, f, smoothstep(0, ln, co.z)) for e, f in zip(deep, scale)], belly))
        s.on("_body", bone).add(bm, color, frame, flat=False)
        if i % 2 == 0 and i < 12:
            h = lerp(.150, .070, t)
            s.on("_body", bone).add(vm.moved(fin(h, .13 * lerp(1, .7, t), .018), rot(y=180)), fade(o.deep, o.horn, .02, h * .8), frame @ tr(0, r * .95, ln * .45), flat=True)
    end, way = pts[-1], (pts[-1] - pts[-2]).normalized()
    x = Vector((0, 1, 0)).cross(way).normalized()
    frame = Matrix.Translation(end) @ Matrix((x, way.cross(x), way)).transposed().to_4x4()
    spade = [(.0, .024, .04), (.0, -.024, .04), (.030, 0, -.02), (-.030, 0, -.02), (.125, 0, .035), (-.125, 0, .035), (0, 0, .270), (.055, .0, .150), (-.055, 0, .150)]
    s.on("_body", bones[2]).add(k.shard(spade, .004), fade(o.root, o.horn, .0, .12, 2), frame @ rot(z=35), flat=True)
    # Team light on the last link's root, for whoever stands behind it.
    p.add(vm.moved(vm.lathe([(.165, -.035), (.185, -.030), (.185, .010), (.165, .015)], 14), rot(x=90)), o.brass, tr(0, .14, -.505))


GONE = ["cab", "ore", "@_beacon", 40, 41, 42, *range(90, 102), 104, 105, 123,         # cab, ore, rocks and bin
        5, 6, 7, 8, 12, 13, 14, 15,                                                   # skirt plates, under the scales
        164, 165, 166, 168, 169, 170, 171, 188, 189, 190, 192, 193, 194, 195,         # knees and toes
        203, 204, 205, 242, 243, 244, 230, 239,                                      # rocks on the shoulders, the clamp's tips
        150, 17, 19, 50, 60, 116, 119, 124, 125, 153, 177, 201, 219, 221, 251,       # chain, rivets and slots too small to see
        156, 157, 180, 181, 172, 196, 158, 159, 160, 185, 186, 187, 211, 212, 213, 224, 233, 248, 34, 35, 36, 38, 39]
TUCKED = [114, 117, 199, 240, 113, 110, 252, 24, 25]  # behind the wings and under the shoulder plates


def build(b, form):
    s, o = Skin(b, __file__, form), Look(form)
    s.body(drop=GONE + (TUCKED if form > 1 else []))
    for n in b.joints:
        if n.startswith("_nuggets"):
            b.keep_part(n)
    head(s, o)
    back(s, o)
    limbs(s, o)
    if form > 1:
        wing(s, o, 1)
        wing(s, o, -1)
    if form > 2:
        tail(s, o)
    print("%s form %d: %d tri" % (s.id, form, sum(len(f.verts) - 2 for p in b.pieces for f in p["bm"].faces)))
