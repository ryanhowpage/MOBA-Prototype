"""Ugly Duckling (Flagship): Flyby.

Form 1: a scruffy gray duckling hood over the sealed helmet, stubby wings of
fluff, rings of pond reeds and two boots that never matched. Form 2: a slim
white mask, long new wings with some gray feathers left, rings of silver
water. Form 3: the swan, white and gold with a black brow, great wings with
gold light in the quills, a train, a crown, rings of still water with stars.

Every form hangs on the same pivots: wings in three joints (`_wings[i]`,
`_mids[i]`, `_tips[i]`), `_neck`, `_train`, `_train_end`, `_crown`.
"""

import math

import numpy as np
import vm
from skinkit import Skin
from skins import _myths as my, _night_wings as nw, _plumage as pl
from vm import Vector, lerp, rot, scl, smoothstep, tr
from voyagers import flyby as fb, o6kit as k

GRAYS = [("857B70", "CFC6B8"), ("756B62", "B9AE9F"), ("958A7C", "E2D9CA"), ("6A615A", "A79C8E")]
WHITE, SHADE, DEEP = "FFFFFF", "C3C5D8", "9C9FBC"
GOLD, GOLD_D, LIT = "FFCB5C", "A9762A", "FFD98Ag"
BILL, BILL_D, BLACK = "EE9A3C", "B8642A", "1B171F"
REED, REED_D, CAT = "B8BE7C", "7F8A54", "7A4E32"

C = np.array((0.0, .035, -.008))


# ------------------------------------------------------------------ masks

def duckling(p):
    q = k.mirror(p)
    d = k.ell(q, (0, .048, -.008), (.142, .142, .146))
    d = k.su(d, k.ell(q, (.062, -.030, .058), (.066, .060, .062)), .05)    # round cheeks
    return k.su(d, k.ell(q, (0, -.050, .020), (.098, .070, .100)), .05)


def young(p):
    q = k.mirror(p)
    d = k.ell(q, (0, .045, -.012), (.132, .138, .152))
    d = k.su(d, k.ell(q, (0, .066, -.100), (.082, .080, .112)), .05)
    d = k.su(d, k.ell(q, (0, -.050, .036), (.088, .070, .094)), .05)
    return k.su(d, k.cap(q, (0, -.006, .100), (0, -.018, .150), .062, .034), .040)


def swan(p):
    q = k.mirror(p)
    d = k.ell(q, (0, .050, -.010), (.128, .146, .146))
    d = k.su(d, k.ell(q, (0, .100, -.080), (.076, .090, .110)), .06)
    d = k.su(d, k.ell(q, (0, -.054, .034), (.084, .072, .092)), .05)
    return k.su(d, k.cap(q, (0, .000, .100), (0, -.022, .166), .062, .030), .045)


def bill(pen, m, rings, color, low, seam=.0):
    """A bill along +Z: rings of (z, half width, half height, drop)."""
    up = vm.loft([(z, w, h, 2.3, 0, d) for z, w, h, d in rings], 14, cap0=0, cap1=.35)
    pen.add(vm.moved(up, rot(x=90)), color, m)
    dn = vm.loft([(z * .94, w * .86, h * .62, 2.3, 0, d + h * .62) for z, w, h, d in rings], 12, cap0=0, cap1=.35)
    pen.add(vm.moved(dn, rot(x=90)), low, m)


def back_light(h, field):
    for side in (-1, 1):
        g = [[pl.on(field, C, 180 + side * a, p, .010)[0] for p in (q - 9, q)] for a, q in ((0, -14), (20, -10), (42, -6), (62, -2))]
        h.add(k.shell(g, .010)[0], "team", ao=False)


def head(s, form):
    h, crown = s.on("head"), s.on("_crown", like="head")
    if form == 1:
        a, c = nw.hexes("7D746A"), nw.hexes("D9D0C2")
        pl.mask(h, duckling, C, lambda co: tuple(nw.mix(a, c, smoothstep(-.10, .16, co[1] * .4 + co[2]))), 18, 12)
        for side in (-1, 1):
            p, n = pl.on(duckling, C, 38 * side, 12, .003)
            pl.eye(h, p, n, .036, glass="1A1518", rim="F1EADD", squash=1.0)
            h.add(vm.moved(vm.torus(.0275, .0036, 16, 5), rot(x=90)), "var:_visor_mat", k.place(p, n) @ tr(0, 0, .0120))
            # Worried brows.
            b = [pl.on(duckling, C, y * side, q, .006)[0] for y, q in ((20, 36), (34, 34), (52, 27))]
            h.add(vm.tube(b, .010, 5, [.006, .011, .005]), "4C443D")
        bill(h, tr(0, -.012, .118) @ rot(x=6), [(0, .046, .024, 0), (.040, .047, .019, 0), (.080, .053, .013, .002), (.108, .046, .009, .002)], BILL, BILL_D)
        for side in (-1, 1):
            h.add(vm.ellipsoid(.006, .004, .009, 6, 4), "5A3218n", tr(.017 * side, .012, .168))
        # Scruffy down, in no order at all.
        at = lambda yaw, pitch: pl.on(duckling, C, yaw, pitch, -.010)[0]
        q = 0
        for pitch, n, a0, a1, ln in ((64, 7, 0, 360, .085), (40, 10, 50, 310, .080), (18, 9, 74, 286, .078), (-6, 9, 78, 282, .078), (-28, 9, 74, 286, .080)):
            for i in range(n):
                q += 1
                r = pl.noise(q, 4)
                p = at(lerp(a0, a1, (i + .5) / n) + 14 * (r - .5), pitch + 10 * (r - .5))
                nn = pl.normal(duckling, p)
                low, high = GRAYS[q % 4]
                nw.soft(h, nw.tuft(ln * (.8 + .5 * r), .030, .5), nw.fur(ln, low, high), k.place(p, nn) @ rot(x=30 + 34 * r) @ rot(y=30 * (r - .5)), (0, 0, 0))
        # The cowlick.
        for i, (x, ln, t) in enumerate(((-.018, .100, -16), (.004, .135, 4), (.024, .090, 24))):
            nw.soft(crown, nw.tuft(ln, .022, .5), nw.fur(ln, *GRAYS[i]), tr(x, .176, -.010) @ rot(z=-t) @ rot(x=-72), (0, 0, 0))
        back_light(h, duckling)
        return
    field = young if form == 2 else swan
    lo, hi = nw.hexes("B9BCD2"), nw.hexes("FFFFFF")

    def paint(co):
        c = nw.mix(lo, hi, smoothstep(-.12, .06, co[1] + .25 * co[2]))
        return tuple(c)
    pl.mask(h, field, C, paint, 20, 12)
    for side in (-1, 1):
        p, n = pl.on(field, C, 45 * side, 12 if form == 2 else 14, .002)
        pl.eye(h, p, n, .036 if form == 2 else .034, glass="1A1518", rim="5E6475" if form == 2 else GOLD + "m", squash=.74, turn=14 * side)
        h.add(vm.moved(vm.torus(.0270, .0040, 16, 5), rot(x=90)), "var:_visor_mat", k.place(p, n) @ rot(z=14 * side) @ scl(1, .74, 1) @ tr(0, 0, .0115))
    if form == 2:
        bill(h, tr(0, -.014, .150) @ rot(x=14), [(0, .034, .025, 0), (.040, .030, .018, 0), (.090, .030, .011, .002), (.124, .023, .007, .003)], BILL, BILL_D)
    else:
        bill(h, tr(0, -.014, .158) @ rot(x=20), [(0, .031, .027, 0), (.045, .026, .019, 0), (.100, .026, .011, .002), (.138, .019, .007, .003)], "F2A03A", GOLD_D)
        h.add(vm.ellipsoid(.017, .017, .022, 9, 6), BLACK, tr(0, .022, .164))
        h.add(vm.ellipsoid(.010, .005, .012, 7, 4), BLACK, tr(0, -.052, .282) @ rot(x=20))
        # The black brow, from the bill back round the eyes, framed in gold.
        yaws = [lerp(-66, 66, i / 26) for i in range(27)]
        top = lambda y: lerp(12, 28, smoothstep(0, 40, abs(y))) - 17 * smoothstep(48, 66, abs(y))
        low = lambda y: lerp(-24, 2, smoothstep(4, 44, abs(y))) + 6 * smoothstep(48, 66, abs(y))
        h.add(k.shell([[pl.on(field, C, y, lerp(low(y), top(y), j / 5), .0035)[0] for j in range(6)] for y in yaws], .006)[0], BLACK + "n")
        for side in (-1, 1):
            b = [pl.on(field, C, y * side, q, .005)[0] for y, q in ((3, 13), (12, 17), (24, 25), (42, 30), (56, 24), (68, 13), (84, 9))]
            h.add(vm.tube(b, .006, 5, [.004, .005, .006, .007, .006, .005, .003]), GOLD + "m")
    # Feathers laid back over the crown and down the nape.
    q = 0
    rows = ((66, 5, 60, .085), (40, 7, 128, .100), (12, 6, 120, .095)) if form == 2 else ((44, 5, 40, .075), (62, 5, 66, .095), (46, 6, 128, .115), (18, 6, 118, .110))
    for pitch, n, half, ln in rows:
        for i in range(n):
            q += 1
            wide = half > 100
            y = lerp(180 - half * .55, 180 + half * .55, i / (n - 1)) if wide else lerp(-half, half, i / (n - 1))
            p = pl.on(field, C, y, pitch, -.004)[0]
            low, high = (GRAYS[1] if form == 2 and q % 6 == 2 else (SHADE, WHITE))
            if form == 3 and q % 5 == 0:
                low, high = "F2D9A0", WHITE
            nw.soft(h, nw.feather(ln, .062, nw.BROAD, .0, .16), nw.plume(ln, low, high), pl.lay(p, pl.normal(field, p), (0, -.25 if wide else .15, -1)) @ rot(x=-13))
    back_light(h, field)
    if form == 2:
        for i, a in enumerate((-20, 0, 20)):
            nw.soft(crown, nw.feather(.120 - .02 * abs(i - 1), .036, nw.POINT, -.02), nw.plume(.12, SHADE, WHITE), tr(0, .168, -.020) @ rot(z=a) @ rot(x=-122), (0, 0, 0))
        return
    # The crown: a slim gold ring with five leaves and small lights.
    m = tr(0, .166, -.018) @ rot(x=-10)
    crown.add(vm.moved(vm.torus(.074, .0085, 24, 6), scl(1, 1.2, 1)), GOLD + "m", m)
    for i in range(7):
        a = 360 / 7 * i
        ln = .100 if i == 0 else (.082 if i % 2 else .062)
        crown.add(k.shard([(-.017, 0, .003), (.017, 0, .003), (.022, ln * .45, .006), (-.022, ln * .45, .006), (0, ln, 0), (0, ln * .4, .013), (0, 0, -.004), (0, ln * .5, -.006)], .002), GOLD + "m", m @ rot(y=a) @ tr(0, .004, .073) @ rot(x=10), flat=True)
        crown.add(vm.ellipsoid(.0085, .0085, .0085, 7, 5), LIT, m @ rot(y=a) @ tr(0, .010, .086))


# ------------------------------------------------------------------ wings

def wings(s, form):
    for i in (0, 1):
        w = pl.Wings(s, i, ["_mids[%d]", "_tips[%d]"], lean=22 if form > 1 else 10, sweep=16)
        if form == 1:
            w.bone(0, [(0, -.01, 0), (.065, .030, 0), (.125, .070, -.010)], [.030, .036, .030], "8A8075")
            w.bone(1, [(.120, .068, -.010), (.180, .110, -.012), (.245, .155, -.014)], [.030, .030, .020], "9A9084")
            w.bone(2, [(.240, .150, -.014), (.280, .180, -.016), (.315, .205, -.016)], [.022, .018, .008], "A79C8E")
            q = 0
            for joint, a0, a1, n in ((0, (.02, .0), (.12, .06), 9), (1, (.12, .06), (.24, .14), 11), (2, (.235, .145), (.315, .20), 9)):
                for j in range(n):
                    q += 1
                    r = pl.noise(q + 40 * i, 7)
                    t = j / (n - 1)
                    turn = (q % 4) * 90 + 40 * r
                    ln = .085 + .035 * r
                    nw.soft(w.pens[joint], nw.tuft(ln, .030, .7), nw.fur(ln, *GRAYS[q % 4]), w.m @ tr(lerp(a0[0], a1[0], t), lerp(a0[1], a1[1], t), -.012) @ rot(z=35) @ rot(x=turn) @ rot(y=32), (0, 0, 0))
            # The first few real feathers, sticking out at odd angles.
            for j, (a, ln) in enumerate(((36, .150), (8, .165), (-24, .150), (-52, .130))):
                w.feather(2, (.285 - .02 * j, .175 - .02 * j), a, ln, .050, nw.plume(ln, *GRAYS[j]), z=-.018 - .004 * j, shape=nw.BROAD, bend=-.02)
            for j, (a, ln) in enumerate(((-66, .135), (-84, .120))):
                w.feather(1, (.20 - .05 * j, .115 - .03 * j), a, ln, .052, nw.plume(ln, *GRAYS[j + 1]), z=-.030, shape=nw.BROAD)
            w.bar(1, [(.140, .108, .030), (.185, .140, .030), (.235, .172, .026)], .0095, "team")
            continue
        big = form == 3
        arm = SHADE if form == 2 else "F6E7C6"
        w.bone(0, [(0, -.015, 0), (.060, .030, .004), (.122, .072, 0)], [.024, .027, .023], arm)
        w.bone(1, [(.118, .070, 0), (.180, .118, 0), (.245, .160, 0)], [.023, .021, .017], arm)
        w.bone(2, [(.240, .158, 0), (.300, .205, 0), (.360, .245, 0)], [.018, .013, .004], arm)
        n = 9 if big else 8
        for j in range(n):              # primaries
            q = j / (n - 1)
            ln = lerp(.445, .330, q) if big else lerp(.380, .240, q)
            low, high = SHADE, WHITE
            if form == 2 and j in (2, 5):
                low, high = "857B70", "CFC6B8"
            paint = nw.plume(ln, low if not big else "E7C98A", high, start=.04, end=.55 if big else .8)
            w.feather(2, (lerp(.300, .240, q), lerp(.195, .150, q)), lerp(33, -52, q), ln, .082 if big else .074, paint, z=-.0036 * j, shape=nw.POINT if form == 2 else nw.ROUND, bend=-.03, quill=LIT if big and j % 2 == 0 else None)
        m = 7 if big else 6
        for j in range(m):              # secondaries
            q = j / (m - 1)
            ln = lerp(.350, .300, q) if big else lerp(.235, .190, q)
            low, high = (SHADE, WHITE) if not (form == 2 and j == 2) else ("857B70", "CFC6B8")
            w.feather(1 if q < .55 else 0, (lerp(.225, .030, q), lerp(.140, .000, q)), lerp(-58, -86, q), ln, .086 if big else .078, nw.plume(ln, "E7C98A" if big else low, high, start=.04, end=.6), z=-.034 - .003 * j, shape=nw.ROUND, bend=-.02, quill=LIT if big and j % 3 == 1 else None)
        for face in (1, -1):            # coverts
            rows = [(8, .150, .066, .016, 0)] + ([(7, .110, .056, .026, .018)] if big else [(5, .085, .050, .024, .016)])
            for cnt, ln, wide, z, up in rows:
                for j in range(cnt):
                    q = j / (cnt - 1)
                    joint = 2 if q < .34 else 1 if q < .7 else 0
                    low, high = (DEEP if face < 0 else SHADE), WHITE
                    if form == 2 and (j + cnt) % 5 == 0:
                        low, high = GRAYS[0]
                    w.feather(joint, (lerp(.330, .030, q), lerp(.222, .010, q) + up), lerp(24, -76, q), ln * lerp(1.1, .85, q), wide, nw.plume(ln, low, high), z=z * face - .008, shape=nw.BROAD, tilt=-3 * face, ink=False)
        if big:
            w.bar(1, [(.125, .098, .012), (.180, .142, .012), (.245, .186, .010)], .0065, GOLD + "m")
        w.bar(2, [(.250, .186, .012), (.300, .226, .012), (.352, .262, .010)], .0100, "team")


# ------------------------------------------------------------------ body

def skin(rx, rz, tilt=.3, cz=0.0):
    return lambda a, y: (Vector((math.sin(math.radians(a)) * rx, y, cz + math.cos(math.radians(a)) * rz)), Vector((math.sin(math.radians(a)), tilt, math.cos(math.radians(a)))))


def dress(s, form):
    b = s.b
    waist = vm.split(b.bone("torso"), b.bone("hips"), .16, .18)
    t, neck = s.on("torso", waist), s.on("_neck", like="torso")
    if form == 1:
        # An uneven jacket of down and a collar that never lies flat.
        nw.ruff(neck, [(.655, .085, .080, 11, .105, .032, 6, 0, 360), (.610, .115, .098, 12, .115, .034, 34, 0, 360)], GRAYS, 2)
        rings = [(.53, .155, .105, 13, .100, .034, 58, 0, 360), (.44, .150, .112, 12, .100, .034, 62, 0, 360), (.35, .124, .098, 11, .095, .032, 64, 0, 360)]
        nw.ruff(t, rings, GRAYS, 5)
        nw.ruff(s.on("torso", b.bone("hips")), [(.085, .150, .118, 13, .110, .036, 58, 0, 360)], GRAYS, 6)
        tail, end = s.on("_train"), s.on("_train_end", like="_train")
        for i, a in enumerate((-34, -12, 12, 34)):
            tail.add(nw.feather(.150, .060, nw.BROAD, .03, .14), nw.plume(.150, *GRAYS[i]), rot(x=58) @ rot(z=a))
        nw.ruff(tail, [(.010, .030, .020, 8, .080, .030, 40, 90, 270)], GRAYS, 9)
        end.add(vm.ellipsoid(.004, .004, .004, 4, 3), "857B70n", tr(0, -.02, -.05))   # keeps the pivot
        s.light("_train", (0, .045, -.045), .085, high=.028)
        for name, side in (("arm_l", 1), ("arm_r", -1)):
            up, fore = b.arm(name, -.290)
            nw.ruff(s.on(name, up), [(-.005, .062, .064, 8, .080, .030, 52, 0, 360)], GRAYS, 11 + side)
            nw.ruff(s.on(name, fore), [(-.360, .050, .052, 8, .072, .026, 40, 0, 360)], GRAYS, 13 + side)
            s.band(name, (0, -.170, 0), .060, thick=.008)
        for name, side in (("leg_l", 1), ("leg_r", -1)):
            th, sh = b.leg(name, -.465, -.860)
            nw.ruff(s.on(name, sh), [(-.545, .060, .068, 9, .076, .028, 34, 0, 360)], GRAYS, 15 + side)
        # A patch on the left knee, sewn on with big stitches.
        th, sh = b.leg("leg_l", -.465, -.860)
        p = s.on("leg_l", th)
        p.add(k.block(.078, .078, .012, .003), "C98A4E", tr(.0, -.300, .078) @ rot(z=12), flat=True)
        for i in range(4):
            p.add(k.bar(.005, .020, .004), "F3E6CFn", tr(0, -.300, .086) @ rot(z=12 + 90 * i) @ tr(0, .038, 0))
        return
    # Breast and shoulder feathers over a smooth suit.
    big = form == 3
    pale = lambda a, y, r: ("E8D3A4", WHITE) if big and r > .7 else (GRAYS[0] if not big and r > .90 else (SHADE, WHITE))
    at = lambda a, y: fb.BODY.around(a, y, .002)
    front = [(.300, 6, -64, 64, .110, .082), (.370, 7, -78, 78, .115, .084), (.440, 8, -92, 92, .120, .086), (.510, 8, -98, 98, .120, .086)] if big else [(.440, 6, -70, 70, .100, .080), (.500, 7, -84, 84, .105, .082)]
    pl.coat(t, at, front, pale, flare=8, seed=2)
    collar = skin(.100, .092, .8)
    pl.coat(neck, collar, [(.610, 12, 0, 360, .130, .070), (.640, 11, 0, 360, .110, .062)] + ([(.665, 10, 0, 360, .095, .054)] if big else []), pale, flare=30 if big else 22, seed=4, way=lambda a, y: (math.sin(math.radians(a)) * .9, -.8, math.cos(math.radians(a)) * .9))
    if big:
        neck.add(vm.moved(vm.torus(.098, .0075, 26, 6), scl(1, 1, .92)), GOLD + "m", tr(0, .690, .004))
        neck.add(k.shard([(0, .030, 0), (.020, 0, 0), (0, -.040, 0), (-.020, 0, 0), (0, 0, .018), (0, 0, -.006)], .001), LIT, tr(0, .600, .150))
    for name, side in (("arm_l", 1), ("arm_r", -1)):
        up, fore = b.arm(name, -.290)
        p = s.on(name, up)
        for y, n, ln in ((-.070, 7, .115), (-.020, 7, .110), (.034, 6, .100)) if big else ((-.040, 7, .100), (.020, 6, .095)):
            pl.coat(p, skin(.074, .076, .25), [(y, n, 90 * side - 105, 90 * side + 105, ln, .064)], pale, flare=10, seed=int(y * 100) + 9)
        pl.coat(s.on(name, fore), skin(.058, .060), [(-.362, 8, 0, 360, .080, .050)], pale, flare=16, seed=5)
        s.band(name, (0, -.170 if big else -.160, 0), .060, thick=.008)
    for name in ("leg_l", "leg_r"):
        th, sh = b.leg(name, -.465, -.860)
        pl.coat(s.on(name, sh), skin(.070, .078), [(-.555, 9, 0, 360, .105, .058)], pale, flare=20, seed=3)
        if big:
            pl.coat(s.on(name, sh), skin(.064, .072), [(-.800, 7, 60, 300, .085, .048)], pale, flare=28, seed=6)
    pl.coat(s.on("torso", b.bone("hips")), skin(.150, .118, .1), [(.105, 13, 0, 360, .150 if big else .120, .086)], pale, flare=12, seed=8)
    # Her train.
    tail, end = s.on("_train"), s.on("_train_end", like="_train")
    if big:
        for j, (n, ln, spread, y) in enumerate(((5, .330, 24, .02), (4, .250, 18, .04), (3, .170, 14, .055))):
            for i in range(n):
                a = lerp(-spread, spread, i / (n - 1))
                tail.add(nw.feather(ln, .104, nw.ROUND, -.03, .10), nw.plume(ln, "E7C98A" if j == 1 else SHADE, WHITE, start=.02, end=.6), tr(0, y, -.012 * (j + 1)) @ rot(x=22 + 3 * j) @ rot(z=a))
        for i in range(7):
            a = lerp(-27, 27, i / 6)
            ln = .430 - .030 * abs(i - 3)
            m = tr(.030 * (i - 3), -.235 + .012 * abs(i - 3), -.105) @ rot(x=22) @ rot(z=a)
            end.add(nw.feather(ln, .096, nw.ROUND, -.08, .10), nw.plume(ln, SHADE, WHITE, start=.1, end=.6), m)
            if i % 2:
                end.add(vm.tube([(0, -.08, .012), (0, -.24, -.010), (0, -.38, -.052)], .004, 3, [.0055, .0045, .002]), LIT, m)
                end.add(vm.ellipsoid(.020, .028, .006, 8, 4), GOLD + "m", m @ tr(0, -ln * .90, -.052) @ rot(x=16))
    else:
        for i in range(5):
            a = lerp(-26, 26, i / 4)
            ln = .250 - .02 * abs(i - 2)
            tail.add(nw.feather(ln, .080, nw.BROAD, -.03, .12), nw.plume(ln, *(GRAYS[0] if i == 1 else (SHADE, WHITE))), rot(x=30) @ rot(z=a))
        for i in range(3):
            end.add(nw.feather(.170, .062, nw.POINT, -.02, .12), nw.plume(.170, SHADE, WHITE), tr(.030 * (i - 1), -.170, -.095) @ rot(x=30) @ rot(z=14 * (i - 1)))
    s.light("_train", (0, .070, -.075) if big else (0, .045, -.045), .095, high=.030)


# ------------------------------------------------------------------ rings

def rings(s, form):
    r = .238
    for i in range(2):
        p = s.on("_rings[%d]" % i)
        go = lambda a, y=0, d=0: Vector(((r + d) * math.sin(math.radians(a)), y, (r + d) * math.cos(math.radians(a))))
        if form == 1:       # three reeds bent round, with a few cattails
            for q, (y, d, th) in enumerate(((.008, 0, .0075), (-.007, .006, .0065), (0, -.010, .0055))):
                pts = [go(360 / 26 * j, y + .006 * math.sin(j * 1.7 + q * 2), d + .005 * math.sin(j * 2.3 + q)) for j in range(27)]
                p.add(vm.tube(pts, th, 5), (REED, REED_D, "D2CC92")[q])
            for a in (30, 150, 262):
                m = rot(y=a + 30 * i) @ tr(0, .012, r + .006) @ rot(z=-78)
                p.add(vm.loft([(-.036, .010, .010, 2), (-.022, .017, .017, 2), (.022, .017, .017, 2), (.038, .009, .009, 2)], 9, cap0=.5, cap1=.5), CAT, m)
                p.add(vm.tube([(0, .03, 0), (0, .075, .004)], .004, 4, [.004, .0015]), REED, m)
            for a in (85, 205, 320):
                m = rot(y=a + 30 * i) @ tr(0, 0, r) @ rot(z=70 if a != 205 else -66) @ rot(x=-14)
                nw.soft(p, nw.feather(.120, .022, nw.POINT, .02, .1, thick=.003), nw.plume(.12, REED_D, REED), m, (0, 0, 0))
                p.add(vm.torus(.021, .004, 8, 4), "E6DCC0", rot(y=a + 14) @ tr(0, 0, r) @ rot(z=90))
            for a in (118, 296):
                p.add(vm.ellipsoid(.014, .014, .014, 8, 6), "var:_ring_mat", rot(y=a) @ tr(0, .014, r + .012))
            continue
        # Water: a smooth hoop that swells and thins, drops flying off it.
        n = 40
        pts = [go(360 / n * j, .006 * math.sin(j * .47 * 2)) for j in range(n + 1)]
        th = [.0105 + .0065 * math.sin(j / n * 4 * math.pi + i) for j in range(n)]
        body = "B8C6D8m" if form == 2 else "33406Eb"
        p.add(vm.tube(pts, .012, 7, th + th[:1]), body)
        pts = [go(360 / n * j, .012 + .005 * math.sin(j * .9), .007) for j in range(n + 1)]
        p.add(vm.tube(pts, .004, 4), "var:_ring_mat")
        for q in range(6):
            a = 60 * q + 20 * i
            y, d = .030 * (1 if q % 2 else -1), .012 * (q % 3)
            if form == 2:
                p.add(vm.lathe([(.001, -.012), (.011, -.004), (.009, .006), (.001, .022)], 8), "DDE7F2m", tr(*go(a, y, d)) @ rot(z=30 * (q % 3 - 1)))
            else:
                p.add(my.star(.026 if q % 2 else .018, .34, 4, .35), LIT, rot(y=a) @ tr(0, y * .5, r + .016), flat=True)


# ------------------------------------------------------------------ the whole

BOOT_L, BOOT_R = (63, 64, 65, 66, 67, 69, 71), (85, 86, 87, 88, 89, 91, 93)


def build(b, form=1):
    s = Skin(b, __file__, form)

    def change(p):
        if form == 1 and p["i"] in BOOT_L + BOOT_R:
            left = p["i"] in BOOT_L
            tone = {0: ("C9A24A", "EBC96E"), 2: ("8A6A2A", "A8843A"), 3: ("5A4630", "6A5238"), 4: ("EBC96E", "F6DC92")} if left else {0: ("5E4636", "86664C"), 2: ("3C2E26", "54423A"), 3: ("2A211C", "382C26"), 4: ("86664C", "A07C5E")}
            q = BOOT_L.index(p["i"]) if left else BOOT_R.index(p["i"])
            low, high = tone.get(q if q in tone else (2 if q == 1 else 0))
            my.repaint(p, lambda co, low=low, high=high: tuple(nw.mix(nw.hexes(low), nw.hexes(high), smoothstep(0, .42, co[1]))))
    drop = ["head", "pack", "wing", "ring", 2, 5, 8, 9, 10, 11, 12]
    if form == 1:
        drop += [3, 6, 4, 7, 16, 17, 60, 61, 82, 83, 77, 99, 73, 95, 74, 96]
    elif form == 2:
        drop += [16, 17, 4, 7]
    else:
        drop += [16, 17, 4, 7, 3, 6]
    s.body(drop=drop, change=change)
    head(s, form)
    wings(s, form)
    dress(s, form)
    rings(s, form)
    if form == 3:       # her white is brighter than paper
        for p in b.pieces:
            if p["color"] is not None and p["role"] in ("rgb:FFFFFF", "rgb:FFFFFF+ink"):
                p["role"] = p["role"].replace("FFFFFF", "FFFFFF+bright")
