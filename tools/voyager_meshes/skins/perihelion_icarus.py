"""Icarus (Flagship): Perihelion and the wings she built, three drafts of them.

Form 1: feathers set in wax on a wooden frame, over a leather flying harness.
Form 2: the wax runs, gaps open in the rows and the feather tips glow. Form 3:
the feathers are gone and the new wings are plates of sunlight on a body of
white gold, with the sun's disc behind her head.

Her heavy gauntlets, the diamond on her breast and the vents on her back flare
as they always did. The flames are drawn by the game (body_fx_forms).
"""

import math

import vm
from skinkit import Skin, Swap
from skins import _fire_rock as f
from skins import _myths as my
from skins import _night_wings as nw
from vm import Vector, lerp, rot, smoothstep, tr
from voyagers import perihelion as pe, o6kit as k

HOT, VENT = "var:_hot", "var:_vent"
GOLD, PALE = "EDB23C", "FFE59A"
LEATHER, LEATHER_HI, DARK = "6E452A", "A26E40", "3E2A20"
WAX, WAX_HI = "E9B45A", "FFE2A0"
WOOD = "A9793F"


def grade(low, high, y0, y1):
    a, c = f.rgb(low), f.rgb(high)
    return lambda co: f.blend(a, c, smoothstep(y0, y1, co[1]))


def tones(form):
    """(suit, plate, metal, cloth) paints of a place on the standing model."""
    if form == 1:
        return grade("5E4632", "8A6A4A", 0, 1.8), grade(LEATHER, LEATHER_HI, .2, 1.8), grade("9A7030", "D9A548", 0, 1.8), grade("D2C09A", "FFF4DA", .4, 1.1)
    if form == 2:
        return grade("6E4422", "B87A3A", 0, 1.8), grade("A85E1E", "F0A640", .2, 1.8), grade("D08E26", "FFD46A", 0, 1.8), grade("FF9A24", "FFF0CC", .45, .95)
    return grade("E8A030", "FFDC8C", 0, 1.7), grade("FFCF6A", "FFEDB4", .1, 1.7), grade("FFA81E", "FFD868", 0, 1.8), grade("FFAE2C", "FFF4D0", .4, 1.0)


def body(b, s, form):
    suit, plate, gilt, cloth = tones(form)

    def change(p):
        if my.lit(p["role"]):
            return True
        i, r = p["i"], p["role"]
        lit_up = dict(bright=form > 1)
        if 55 <= i <= 72:                                   # the foil at her hips is linen now
            return my.repaint(p, cloth if "FBD070" in r or "EADFCB" in r else grade("8A6A3C", "C99A4E", .3, 1.1), **lit_up)
        if r == "hull+ink":
            return my.repaint(p, suit, **lit_up)
        if "D9982F" in r or "FBD070" in r or "8F8A86" in r or "EADFCB" in r:
            return my.repaint(p, gilt, **lit_up)
        if "221C1A" in r or "3A2A22" in r or "5A5049" in r:
            return my.repaint(p, (lambda co: f.rgb(DARK)) if form < 3 else gilt, **lit_up)
        return my.repaint(p, plate, **lit_up)

    drop = list(range(2, 26)) + list(range(30, 42)) + [48] + list(range(74, 114)) + list(range(118, 158)) + list(range(161, 203)) + list(range(406, 425))
    drop += list(range(204, 208)) + list(range(217, 223)) + list(range(225, 229)) + list(range(238, 244))
    drop += [57, 59, 60, 63, 65, 66, 69, 71, 72] + list(range(376, 381)) + list(range(383, 388)) + list(range(397, 406))
    s.body(drop=drop, change=change)
    pen = s.on("torso")
    say = lambda pn, bm, fn, m=None, flat=False: my.plain(pn, bm, fn, m, flat, bright=form == 3, ink=True)
    here = lambda fn: (lambda co, at=b.mat("torso"): fn(at @ Vector(co)))
    # The flying harness: two straps over the shoulders, crossed on the back.
    for q in (-1, 1):
        pts, nrm = [], []
        for x, y, bk in ((.20, .215, 0), (.185, .33, 0), (.175, .45, 0), (.165, .56, 0), (.15, .66, 0), (.14, .715, 0)):
            p, n = pe.BODY.on(x * q, y, .014, bool(bk))
            pts.append(tuple(p)); nrm.append(tuple(n))
        pen.add(vm.ribbon(pts, nrm, .050, .014), LEATHER if form < 3 else "E8A62E")
        for y in (.33, .60):
            p, n = pe.BODY.on((.185 if y < .5 else .158) * q, y, .024)
            f.metal(pen, vm.moved(k.plate(k.chamfered(.062, .044, .010), .012, .003), tr(0, 0, 0)), "C99A3E" if form < 3 else GOLD, k.place(p, n), flat=True)
        pts, nrm = [], []
        for x, y in ((.15, .690), (.08, .56), (.0, .43), (-.09, .30), (-.17, .20)):
            p, n = pe.BODY.on(x * q, y, .012 + .004 * (q > 0), True)
            pts.append(tuple(p)); nrm.append(tuple(n))
        pen.add(vm.ribbon(pts, nrm, .050, .014), LEATHER if form < 3 else "E8A62E")
        # The loose end at each hip.
        strap = s.on("_strap_l" if q > 0 else "_strap_r")
        strap.add(k.sweep([(0, 0, 0), (.022 * q, -.10, .012), (.028 * q, -.21, .012), (.040 * q, -.30, .020)], (.4, 0, 1), [(.017, .004), (-.017, .004), (-.017, -.004), (.017, -.004)]), LEATHER_HI if form < 3 else "FFD36A")
        f.metal(strap, k.block(.012, .030, .042, .004), GOLD, tr(.042 * q, -.305, .020), flat=True)
        # The frame's mount between the shoulder blades.
        f.metal(pen, vm.lathe([(.046, 0), (.050, .012), (.036, .026), (0, .030)], 12), "A87A34" if form < 3 else GOLD, tr(.110 * q, .555, -.165) @ rot(x=-90))
    # A collar: sheepskin, scorched sheepskin, then a gorget of rays.
    if form < 3:
        for i in range(11):
            a = math.radians(28 + 304 * i / 10)
            pen.add(vm.ellipsoid(.050, .038, .042, 7, 4), my.rock("D8C6A0" if form == 1 else "C99A5A", "FFF6E2" if form == 1 else "FFE2A8", None, 30, i), tr(math.sin(a) * .135, .742 + .012 * math.sin(i * 2.4), math.cos(a) * .118 - .005))
    else:
        for i in range(11):
            a = 40 + 28 * i
            pen.add(k.shard([(-.030, 0, .004), (.030, 0, .004), (0, .115, .030), (0, .02, .020), (0, .0, -.012)], 0), "glow:FFD466" if i % 2 else "FFF3CCn", tr(0, .700, -.005) @ rot(y=a) @ tr(0, 0, .120) @ rot(x=22), flat=True)
    # Over the shoulders: rows of short feathers, stuck down with wax; then light.
    for q in (-1, 1):
        for row, (r, y, n, ln) in enumerate(((.205, .690, 11, .125), (.165, .775, 9, .120), (.090, .828, 6, .105))):
            for i in range(n):
                a = 360 * (i + .5 * (row % 2)) / n
                m = tr(.36 * q + math.sin(math.radians(a)) * r * .60, y + .060, math.cos(math.radians(a)) * r * .70) @ rot(y=a) @ rot(x=(-34, -52, -68)[row])
                if form == 3:
                    pen.add(nw.feather(ln, .080, nw.SHORT, bend=.01), "FFEFC0n" if (i + row) % 2 else "FFC94An", m)
                else:
                    c = (("FFF0D0", "F0D8A4", "DDB878"), ("FFE2A0", "F6C469", "FFD88A"))[form - 1][(i * 2 + row) % 3]
                    tip = {1: c, 2: "FF8A1A"}[form]
                    say(pen, nw.feather(ln, .080, nw.SHORT, bend=.01), (lambda c, tip, ln: lambda co: f.blend(f.rgb(c), f.rgb(tip), smoothstep(-.55 * ln, -ln, co[1])))(c, tip, ln), m)
        if form < 3:                                        # a cap of wax holds them, running down in form 2
            pen.add(vm.ellipsoid(.075, .030, .075, 10, 5), WAX, tr(.36 * q, .868, 0))
            for i in range(5 if form == 1 else 7):
                a = math.radians(360 / (5 if form == 1 else 7) * i + 20)
                ln = (.055 if form == 1 else .120 + .035 * (i % 3))
                drip(pen, (.36 * q + math.sin(a) * .070, .868, math.cos(a) * .075), (math.sin(a) * .62, -.55, math.cos(a) * .62), ln, form)


def drip(pen, at, way, length, form, r=.013):
    """A run of wax, fat at its end; in form 2 the end is hot."""
    p, d = Vector(at), Vector(way).normalized()
    pts = [p + d * length * t + Vector((0, -.35 * length * t * t, 0)) for t in (0, .35, .7, 1)]
    pen.add(vm.tube(pts, r, 5, [r * 1.1, r * .75, r * .70, r * 1.2]), WAX_HI if form == 1 else "FFD27An")
    if form == 2:
        pen.add(vm.ellipsoid(r * 1.35, r * 1.7, r * 1.35, 5, 3), "glow:FFC24A", tr(*pts[-1]))


# ------------------------------------------------------------------ the wings

ROOT, ELBOW, WRIST = Vector((.12, .56, -.20)), Vector((.39, .78, -.25)), Vector((.64, .73, -.27))
TIP = Vector((.78, .56, -.27))


def flight(form):
    """Every flight feather: (joint, where on the frame, degrees out from straight down, length, width)."""
    out = []
    for joint, a, c, n in ((0, ROOT, ELBOW, 5), (1, ELBOW, WRIST, 6), (2, WRIST, TIP, 6)):
        for i in range(n):
            t = (i + .5) / n
            x = (joint + t) / 3
            ln = lerp(.36, .60, smoothstep(0, .75, x)) * (1 - .10 * smoothstep(.85, 1, x))
            ang = lerp(2, 30, x ** 1.5) if form < 3 else lerp(4, 46, x ** 1.4)
            out.append((joint, a.lerp(c, t), ang, ln, .088))
    return out


def wings(b, s, form):
    for q, side in ((1, "l"), (-1, "r")):
        pens = [s.on("_wing_" + side + n, like="torso") for n in ("", "2", "3")]
        flip = lambda v: Vector((v[0] * q, v[1], v[2]))
        feathers = flight(form)
        gaps = {1: (), 2: (2, 6, 9, 12, 15), 3: ()}[form]
        for i, (joint, at, ang, ln, wide) in enumerate(feathers):
            if i in gaps:
                continue
            m = tr(*flip(at)) @ rot(x=44) @ rot(z=ang * q) @ rot(y=9 * q)   # held out behind her: seen from above
            if form < 3:
                c = (("FFF2D6", "F2DCB0", "FFF6E2", "DDBB82", "FBE8C0"), ("FFE09A", "FFD07A", "FFEAB8", "F2BC62", "FFDC94"))[form - 1][(i * 3 + (q > 0)) % 5]
                tip = {1: "A87C48" if i % 4 == 1 else c, 2: "FF7A10"}[form]
                hot = -.25 if form == 2 else -.75
                my.plain(pens[joint], nw.feather(ln, wide, nw.BROAD, bend=-.05, lean=.02 * q),
                         (lambda c, tip, ln, hot: lambda co: f.blend(f.rgb(c), f.rgb(tip), smoothstep(hot * ln, -ln, co[1])))(c, tip, ln, hot), m, bright=True, ink=True)
                if form == 2:                               # the burning tip itself
                    pens[joint].add(nw.feather(.13, wide * .62, nw.SHORT, bend=-.01, thick=.010), "glow:FFB43A", m @ tr(.016 * q, -ln * .90, -.040))
            else:
                pens[joint].add(nw.feather(ln, wide * 1.10, nw.POINT, bend=-.05, lean=.03 * q), "ghost:FFB42E", m)
                pens[joint].add(nw.feather(ln * .80, wide * .52, nw.SHORT, bend=-.035, thick=.012, lean=.02 * q), "glow:FFD65E" if i % 2 else "glow:FFF3C4", m @ tr(0, -.01, 0))
        # A row of coverts on both faces, over the quills.
        for joint, a, c, n in ((0, ROOT, ELBOW, 4), (1, ELBOW, WRIST, 5), (2, WRIST, TIP, 4)):
            for i in range(n):
                t = (i + .5) / n
                at = a.lerp(c, t)
                ang = lerp(2, 26 if form < 3 else 40, ((joint + t) / 3) ** 1.5)
                for face in (1, -1):
                    m = tr(*flip(at + Vector((0, .012, .020 * face)))) @ rot(x=36) @ rot(z=ang * q) @ rot(y=0 if face > 0 else 180)
                    if form < 3:
                        col = (("E6CB96", "FFF1D6", "C89C62"), ("FFC860", "FFE4A4", "EFA948"))[form - 1][(i + joint + (face > 0)) % 3]
                        my.plain(pens[joint], nw.feather(.200, .084, nw.SHORT, bend=.012), col, m, bright=True, ink=True)
                    else:
                        pens[joint].add(nw.feather(.210, .080, nw.SHORT, bend=.012), "FFF6DAn" if i % 2 else "FFD466n", m)
        # The frame: a wooden spar bound with cord and wax, then one of gold.
        for joint, line in ((0, (ROOT, ROOT.lerp(ELBOW, .5) + Vector((-.012, .025, 0)), ELBOW)), (1, (ELBOW, ELBOW.lerp(WRIST, .5) + Vector((0, .018, 0)), WRIST)), (2, (WRIST, WRIST.lerp(TIP, .5) + Vector((.018, .016, 0)), TIP))):
            pts = [flip(v) + Vector((0, .016, 0)) for v in line]
            r = (.022, .019, .016)[joint]
            if form < 3:
                pens[joint].add(vm.tube(f.spline(pts, 3), r, 7, [r] * 6 + [r * .8]), WOOD)
                for t in ((.25, .75) if form == 1 else (.5,)):
                    p = pts[0].lerp(pts[2], t) + Vector((0, .016, 0))
                    d = pts[2] - pts[0]
                    pens[joint].add(vm.lathe([(r * 1.35, -.022), (r * 1.5, 0), (r * 1.35, .022)], 8), "E9DAB4", f.aim(p, d))
                    pens[joint].add(vm.ellipsoid(.036, .026, .036, 7, 4), WAX if form == 1 else "FFC95An", tr(*(p + Vector((0, -.022, 0)))))
                    if form == 2:
                        for z in (.020, -.020):
                            drip(pens[joint], p + Vector((0, -.03, z)), (0, -1, 0), .10 + .06 * t, 2, .011)
            else:
                my.plain(pens[joint], vm.tube(f.spline(pts, 3), r * 1.2, 7, [r * 1.2] * 6 + [r * .7]), "FFE9B0", bright=True, ink=True)
                pens[joint].add(vm.tube([v + Vector((0, .022, 0)) for v in f.spline(pts, 3)], .008, 4), HOT)
        elbow = pens[1]
        for at, pn in ((ELBOW, pens[1]), (WRIST, pens[2])):
            f.metal(pn, vm.ellipsoid(.032, .032, .032, 10, 6), "C08E3A" if form < 3 else GOLD, tr(*(flip(at) + Vector((0, .018, 0)))))
        # Her team, on the leading edge: seen from the front, the back and above.
        for face in (1, -1):
            a, c = flip(ELBOW), flip(WRIST)
            d = (c - a) * .30
            pens[1].add(vm.tube([a + d * .8 + Vector((0, .040, .012 * face)), c - d * .8 + Vector((0, .034, .012 * face))], .011, 5), "team")
    if form < 3:
        loose = s.on("_loose")
        loose.add(vm.tube([(-.02, .14, -.03), (-.006, .05, -.01), (0, 0, 0)], .0035, 4), "E9DAB4")
        loose.add(nw.feather(.200, .062, bend=-.03), "FFF6E2" if form == 1 else "glow:FFC24A")


def halo(b, s, form):
    pen = s.on("_halo")
    if form == 1:
        return
    if form == 2:                                           # the sun she is too near to: a thin ring
        pen.add(vm.moved(vm.torus(.250, .0085, 28, 4), rot(x=90)), HOT)
        for i in range(12):
            pen.add(k.shard([(-.010, .268, 0), (.010, .268, 0), (0, .315 + .03 * (i % 2), 0), (0, .275, .006), (0, .275, -.006)], 0), HOT, rot(z=30 * i), flat=True)
        return
    pen.add(vm.moved(vm.torus(.285, .016, 40, 6), rot(x=90)), "FFE3A0n")
    pen.add(vm.moved(vm.torus(.285, .0075, 40, 4), rot(x=90)), HOT, tr(0, 0, .014))
    pen.add(vm.moved(vm.torus(.215, .0065, 32, 4), rot(x=90)), HOT)
    for i in range(16):
        ln = .190 if i % 2 == 0 else .110
        pen.add(k.shard([(-.026, .300, 0), (.026, .300, 0), (0, .300 + ln, 0), (0, .312, .014), (0, .312, -.014)], 0), HOT if i % 2 == 0 else "FFD466n", rot(z=22.5 * i), flat=True)


def head(b, s, form):
    pen = s.on("head")
    if form < 3:
        # Flying goggles pushed up on the brow, a quill behind each ear.
        for q in (-1, 1):
            m = tr(.062 * q, .098, .128) @ rot(y=24 * q, x=-32)
            f.metal(pen, vm.lathe([(.046, 0), (.050, .010), (.050, .024), (.040, .030)], 14, cap1=False), "C99A3E", m @ rot(x=90))
            pen.add(vm.ellipsoid(.040, .040, .010, 12, 5), "3A4A58" if form == 1 else HOT, m @ tr(0, 0, .022))
            my.plain(pen, nw.feather(.190, .046, bend=.03), (lambda co: f.blend(f.rgb("FFF6E2"), f.rgb("C9A878" if form == 1 else "FF8E1E"), smoothstep(-.09, -.19, co[1]))), tr(.150 * q, .030, -.050) @ rot(x=128, z=-16 * q) @ rot(y=70 * q), bright=form == 2, ink=True)
        band = [(math.sin(math.radians(a)) * .152, .085 - .02 * math.cos(math.radians(a)) + .02, math.cos(math.radians(a)) * .166 - .012) for a in range(40, 325, 15)]
        pen.add(vm.tube(band, .012, 5), LEATHER)
    else:
        for q in (-1, 1):                                   # a small wing at each temple
            for i, (ln, ang) in enumerate(((.210, 128), (.175, 112), (.135, 96))):
                pen.add(nw.feather(ln, .046, nw.POINT, bend=.02), "FFF6DAn" if i % 2 else "glow:FFD65E", tr(.158 * q, .010 - .018 * i, -.030) @ rot(x=ang, z=-14 * q) @ rot(y=75 * q))
        pen.add(k.shard(k.slate([(0, .056), (-.026, .010), (0, -.030), (.026, .010)], .020, 0, (0, .012, .030), .6), 0), HOT, tr(0, .105, .142) @ rot(x=-28), flat=True)


def build(b, form):
    s = Skin(b, __file__, form)
    s.swap = Swap({})                       # every part is painted here
    body(b, s, form)
    head(b, s, form)
    halo(b, s, form)
    wings(b, s, form)
