"""Issue Number One (Flagship): Sapper, drawn, printed and colored in.

Form 1, Pencil Sketch: paper white in rough pencil lines, hatched shadows,
strokes that run past their corners, a plain slab for a hammer.
Form 2, Newsprint: black and orange ink on cream, printed dots in the shadows,
a short cape.
Form 3, Full Color: the finished hero in yellow, violet and orange, with a long
cape, a plain starburst on the chest, a starburst hammer and three comic panels
hanging behind the back.
"""

import math

import vm
from skinkit import Skin
from skins import _burning as f
from skins import _court as c
from skins import _fire_rock as r
from skins import _powder as p
from vm import Vector, lerp, rot, scl, smoothstep, tr
from voyagers import o6kit as k
from voyagers.sapper import BODY, HELM

SLIT, BLINK, FACE = "var:_glow_mat", "var:_blink_mat", "var:_hammer_head_mat"
LEG = k.Skin([(.060, .106, .112), (-.120, .114, .120), (-.300, .104, .110), (-.440, .094, .100), (-.520, .088, .094), (-.640, .092, .098), (-.800, .084, .090)], 2.2)
ARM = k.Skin([(.050, .087, .091), (-.060, .095, .099), (-.200, .085, .089), (-.340, .075, .079), (-.440, .079, .083)], 2.1)
TRUNK = k.Skin([(y, rx + .017, rz + .017) for y, rx, rz in BODY.rings], 2.5)
PENCIL, SOFT = "35353D", "8E8E98"
# suit, second, dark, light, spot: what each form is drawn in.
INKS = {1: ("F1EEE6", "DEDBD3", "C6C3BC", "FBF9F3", "D3D0C9"), 2: ("F2E4C4", "EE7A1C", "1D1A1C", "FBF2DC", "EE7A1C"), 3: ("F8C41C", "8E35B0", "4E1A6A", "FFF4D8", "F07A1C")}


def build(b, form):
    s = Skin(b, __file__, form)
    s.swap = lambda q: q
    suit, second, dark, light, spot = INKS[form]
    table = {"hull": suit, "trim": dark if form < 3 else second, "paint2": second, "A9ACAF": light, "55585C": dark, "F2C230": spot, "17161A": dark, "6A4024": dark, "D9CDA8": light, "C9B489": light,
             "4B2E1C": {1: "E8E5DD", 2: "1D1A1C", 3: "4E1A6A"}[form], "17191A": {1: "A9A7A4", 2: "1D1A1C", 3: "2E0F40"}[form], "C9402C": spot, "A63A22": spot, "4A4335": light, "2E2A24": dark}
    drop = [3, *range(5, 25), *range(28, 61), 61, *range(63, 66), 67, 68, *range(72, 76), *range(77, 80), 81, 82, 86, 88, 89, *range(96, 102), 104, 105, 112, 113, *range(119, 144), *range(152, 203)]
    if form == 3:
        drop += [0, 2, 66, 80, 116, 117, 118]
    if form == 2:
        drop += [66, 80, 116, 118]
    only = lambda q: "paint2" if q["i"] == 1 else None
    paint = f.repaint(table, only)

    def change(q):
        # Paper stays paper in the shade.
        done = paint(q)
        if form < 3 and q["role"].startswith("rgb:FFFFFF") and "bright" not in q["role"]:
            q["role"] = q["role"].replace("rgb:FFFFFF", "rgb:FFFFFF+bright", 1)
        return done
    s.body(drop=drop, change=change)
    head(s, form)
    trunk(s, form)
    limbs(s, form)
    sash(s, form)
    hammer(s, form)
    carried(s, form)
    if form > 1:
        cape(s, form)
    else:
        board(s)
    if form == 3:
        panels(s)


# ------------------------------------------------------------------ drawing tools

def line(pen, pts, w=.0045, color=PENCIL, m=None):
    """A pencil line through points, thin at both ends."""
    n = len(pts) - 1
    pen.add(vm.tube([Vector(q) for q in pts], w, 4, [w * (.35 if i in (0, n) else 1) for i in range(n + 1)]), color + "n", m)


def corners(pen, w, h, d, m=None, over=.022, size=.0045):
    """The edges of a box in pencil, each running past its corners."""
    x, y, z = w / 2, h / 2, d / 2
    out = []
    for a in (-1, 1):
        for q in (-1, 1):
            out += [((-x - over, y * a, z * q), (x + over * .5, y * a + .004 * q, z * q)), ((x * a, -y - over * .6, z * q), (x * a, y + over, z * q)), ((x * a, y * q, -z - over), (x * a + .003, y * q, z + over * .7))]
    pen.add(vm.merge(*[vm.tube([Vector(u), (Vector(u) + Vector(v)) / 2, Vector(v)], size, 4, [size * .4, size, size * .4]) for u, v in out]), PENCIL + "n", m)


def dot(z, up=.004, n=8):
    """One printed dot facing +Z: a few flat faces."""
    import bmesh
    bm = bmesh.new()
    rim = [bm.verts.new((math.cos(2 * math.pi * i / n) * z, math.sin(2 * math.pi * i / n) * z, 0)) for i in range(n)]
    mid = bm.verts.new((0, 0, up))
    for i in range(n):
        bm.faces.new((rim[i], rim[(i + 1) % n], mid))
    return bm


def dots(pen, body, d0, d1, y0, y1, cols, rows, big, small, color, lift=.004):
    """Printed dots: rows set off by half a step, larger toward d1."""
    out = []
    for j in range(rows):
        for i in range(cols):
            t = (i + (.5 if j % 2 else 0)) / cols
            q, n = body.around(lerp(d0, d1, t), lerp(y0, y1, (j + .5) / rows), lift)
            z = lerp(small, big, t)
            out.append(vm.moved(dot(z), k.place(q, n)))
    pen.add(vm.merge(*out), color + "n")


# ------------------------------------------------------------------ head

def head(s, form):
    pen = s.on("head")
    suit, second, dark, light, spot = INKS[form]
    if form == 1:
        # Guide lines the hand never rubbed out: a circle, the middle, the eye line.
        for turn, off in ((0, 0), (90, .006)):
            line(pen, [(math.sin(a) * .196, .055 + off + math.cos(a) * .196, 0) for a in [math.radians(lerp(12, 368, i / 22)) for i in range(23)]], .0035, SOFT, rot(y=turn))
        pen.add(p.stroke(HELM, [(0, .198), (1, .15), (0, .125)], .008, .004), PENCIL + "n")
        for d0, d1, y0, y1, n in ((-150, -80, .16, -.05, 9), (100, 150, .15, .02, 6), (-60, -20, .175, .13, 5)):
            pen.add(p.hatch(HELM, d0, d1, y0, y1, n, .007, 12, .003, int(d0)), PENCIL + "n")
        pen.add(p.hatch(HELM, -50, 6, .018, -.075, 8, .007, 10, .036, 5), PENCIL + "n")
        pen.add(p.hatch(HELM, 18, 40, -.03, -.08, 3, .006, 10, .036, 6), SOFT + "n")
        for q in (-1, 1):
            at, n = HELM.around(84 * q, .040, .004)
            pen.add(f.disc(.040, .020, 14), light, k.place(at, n))
            line(pen, [(math.cos(a) * .047, math.sin(a) * .045, .010) for a in [i * .52 for i in range(14)]], .004, PENCIL, k.place(at, n))
        return
    # A mask over the slit, swept back to two points; the eyes are two cut shapes of light.
    ink = dark if form == 2 else second
    rows = []
    for i in range(23):
        a = lerp(-104, 104, i / 22)
        e = abs(a) / 104
        top = lerp(.088, .150, e ** 1.7) + (.012 if 20 < abs(a) < 60 else 0)
        low = lerp(.006, .128, e ** 2.6) - .018 * math.exp(-((abs(a) - 34) / 16) ** 2)
        rows.append([HELM.around(a, lerp(top, low, t), lerp(.016, .040, e ** 3))[0] for t in (0, .5, 1)])
    out, back = k.shell(rows, .014)
    pen.add(vm.merge(out, back), ink)
    for q in (-1, 1):
        g = [[HELM.around(q * a, y, .024)[0] for y in ys] for a, ys in ((12, (.050, .040, .034)), (22, (.066, .046, .026)), (34, (.080, .054, .026)), (46, (.094, .066, .040)), (54, (.104, .090, .078)))]
        eye, _ = k.shell(g if q > 0 else g[::-1], .010)
        pen.add(eye, SLIT)
        # Ear discs, with a fin on the hero's.
        at, n = HELM.around(90 * q, .030, .004)
        m = k.place(at, n)
        pen.add(vm.moved(vm.lathe([(.050, 0), (.048, .018), (.030, .026), (.0, .028)], 14), rot(x=90)), spot, m)
        if form == 3:
            pen.add(k.plate([(-.018, .020), (.030, .0), (.034, .040), (-.030, .165), (-.034, .120)], .014, .004), "FFF4D8", tr(.182 * q, .030, .004) @ rot(y=-90, z=-7 * q), flat=True)
    # The mouth guard: ribs on a plain plate.
    up, back = HELM.sheet([-40, -44, -32], [40, 44, 32], [-.018, -.052, -.090], .020, .018, 9)
    if form == 3:
        pen.add(vm.merge(up, back), "FFF4D8")
    for a in (-22, -11, 0, 11, 22):
        g = [HELM.around(a, y, .040)[0] for y in (-.030, -.075)]
        pen.add(vm.tube(g, .0055, 5), dark)
    if form == 2:
        dots(pen, HELM, 60, 168, .150, -.06, 6, 7, .019, .005, dark)
        dots(pen, HELM, -60, -168, .150, -.06, 6, 7, .019, .005, spot)
        ridge = [HELM.around(a, y, .008)[0] for a, y in ((0, .125), (0, .165), (0, .19))] + [Vector((0, .213, .04)), Vector((0, .215, -.03))] + [HELM.around(180, y, .008)[0] for y in (.185, .15, .115)]
        pen.add(vm.tube(ridge, .010, 6), dark)
    else:
        # A star's burst for a brow piece.
        at, n = HELM.around(0, .128, .010)
        pen.add(p.burst(8, .052, .028, .014, .010), "F07A1C", k.place(at, n), flat=True)
        ridge = [HELM.around(0, .180, .010)[0], Vector((0, .216, .04)), Vector((0, .218, -.03))] + [HELM.around(180, y, .010)[0] for y in (.185, .165)]
        pen.add(vm.tube(ridge, .017, 6), second)


# ------------------------------------------------------------------ body

def hero(q):
    e = k.mirror(q)
    d = k.ell(q, (0, .545, -.004), (.214, .190, .142))
    d = k.su(d, k.ell(q, (0, .250, 0), (.158, .270, .122)), .09)
    d = k.su(d, k.ell(e, (.098, .572, .090), (.104, .076, .066)), .018)
    for y, x in ((.435, .044), (.355, .042), (.280, .038)):
        d = k.su(d, k.ell(e, (x, y, .098), (.044, .036, .036)), .012)
    d = k.su(d, k.ell(e, (.088, .705, -.010), (.095, .055, .075)), .05)
    d = k.su(d, k.ell(e, (.130, .500, -.075), (.080, .130, .070)), .03)
    return d


def trunk(s, form):
    b = s.b
    waist = vm.split(b.bone("torso"), b.bone("hips"), .12, .20)
    pen = s.on("torso", weights=waist)
    suit, second, dark, light, spot = INKS[form]
    if form == 1:
        for d0, d1, y0, y1, n, sd in ((-120, -52, .70, .46, 10, 1), (-126, -60, .45, .24, 9, 2), (-40, -14, .40, .26, 4, 3), (120, 170, .66, .40, 7, 4), (150, 215, .40, .24, 7, 5), (62, 90, .34, .24, 3, 6)):
            pen.add(p.hatch(TRUNK, d0, d1, y0, y1, n, .008, 13, .003, sd), PENCIL + "n")
        # Doubled seams down the front and across the chest.
        for rows in (((1, .74), (-1, .56), (1, .40), (-1, .24)), ((4, .72), (2, .55), (4, .42), (2, .30)), ((-48, .58), (-20, .545), (0, .555), (24, .54), (50, .575)), ((-40, .56), (-16, .53), (4, .54), (30, .525))):
            pen.add(p.stroke(TRUNK, rows, .007, .004), PENCIL + "n")
        return
    if form == 2:
        dots(pen, TRUNK, -34, -168, .70, .24, 8, 10, .023, .005, dark)
        dots(pen, TRUNK, 60, 168, .70, .24, 6, 10, .021, .005, spot)
        # Heavy printed outlines: chest, middle and flanks.
        for rows in (((-56, .60), (-34, .535), (0, .555), (34, .535), (56, .60)), ((0, .55), (0, .42), (0, .24)), ((-30, .44), (0, .425), (30, .44)), ((-26, .335), (0, .32), (26, .335))):
            pen.add(p.stroke(TRUNK, rows, .016, .004, .007), dark + "n")
    else:
        pen.add(k.sculpt(hero, (0, .43, 0), k.dense_front(22, 14), [-72, -58, -46, -36, -28, -21, -14, -7, 0, 7, 14, 21, 28, 36, 46, 58, 72], .5), suit)
        pen.add(vm.loft([(.72, .130, .118, 2.2), (.765, .148, .132, 2.2), (.80, .140, .126, 2.2)], 18, cap0=None, cap1=None), second)
        # The side panels of the suit.
        for q in (-1, 1):
            g = [[r.on_field(hero, (0, y, 0), q * a, 0, .004) for a in ((64, 76, 88) if y > .3 else (56, 72, 88))] for y in (.52, .44, .36, .28, .215)]
            pen.add(vm.merge(*k.shell(g, .010)), second)
        burst(s.on("torso"), tr(0, .545, .185), form)
        return
    burst(s.on("torso"), tr(0, .560, .182), form)


def burst(pen, m, form):
    """The plain starburst on the chest."""
    suit, second, dark, light, spot = INKS[form]
    z = 1.0 if form == 3 else .82
    pen.add(p.burst(11, .128 * z, .082 * z, .012, .0), dark if form == 2 else "FFF4D8", m, flat=True)
    pen.add(p.burst(11, .108 * z, .066 * z, .018, .016), spot, m @ tr(0, 0, .008), flat=True)
    pen.add(p.burst(11, .060 * z, .036 * z, .014, .012), "FFF4D8" if form == 3 else light, m @ tr(0, 0, .028), flat=True)


def limbs(s, form):
    suit, second, dark, light, spot = INKS[form]
    for name, q in (("leg_l", 1), ("leg_r", -1)):
        pen = s.on(name)
        if form == 1:
            for d0, d1, y0, y1, n in ((-130, -60, -.06, -.26, 7), (-130, -66, -.30, -.44, 6), (-120, -50, -.56, -.74, 7), (110, 160, -.14, -.36, 5)):
                pen.add(p.hatch(LEG, d0, d1, y0, y1, n, .008, 13, .003, int(d0 + q * 9 + y0 * 90)), PENCIL + "n")
            # The boots are only roughed in: rings round them and lines that trail off.
            for y, z0, x0, z1 in ((-.845, -.075, .098, .100), (-.905, -.080, .098, .130)):
                line(pen, [(math.cos(a) * x0, y - .012 * math.sin(a), .010 + math.sin(a) * z1) for a in [math.radians(lerp(-20, 200, i / 9)) for i in range(10)]], .005)
            pen.add(p.hatch(k.Skin([(-.80, .092, .098), (-.98, .094, .104)], 2.2), -120, -50, -.82, -.96, 5, .007, 13, .004, q + 40), PENCIL + "n")
            line(pen, [(.10 * q, -.80, -.02), (.108 * q, -.90, -.03), (.115 * q, -1.0, -.10), (.12 * q, -1.005, -.17)], .0045)
            line(pen, [(-.09, -.82, .06), (0, -.80, .105), (.10, -.83, .05)], .005)
            continue
        if form == 2:
            dots(pen, LEG, -30, -170, -.04, -.68, 5, 12, .021, .005, dark)
            dots(pen, LEG, 50, 160, -.04, -.68, 4, 12, .019, .005, spot)
        # Boots with a pointed, turned-over top.
        g = []
        for i in range(17):
            a = 360 * i / 16
            up = -.690 + .070 * max(0, math.cos(math.radians(a))) ** 3
            g.append([LEG.around(a, y, z)[0] for y, z in ((up, .034), (lerp(up, -.800, .5), .024), (-.800, .014), (-.860, .006))])
        pen.add(vm.merge(*k.shell(g, .014)), second if form == 3 else dark)
        g = [[LEG.around(a, y, z)[0] for y, z in ((up, .040), (up - .034, .040))] for a in range(0, 361, 24) for up in [-.686 + .070 * max(0, math.cos(math.radians(a))) ** 3]]
        pen.add(vm.merge(*k.shell(g, .010)), spot)
        if form == 3:
            pen.add(p.burst(8, .046, .026, .012, .010), "FFF4D8", tr(0, -.655, .150) @ rot(x=-8), flat=True)
    for name, q in (("arm_l", 1), ("arm_r", -1)):
        pen = s.on(name)
        if form == 1:
            for d0, d1, y0, y1, n in ((-130, -50, -.12, -.24, 6), (-130, -50, -.28, -.40, 6), (110, 160, -.16, -.34, 4)):
                pen.add(p.hatch(ARM, d0, d1, y0, y1, n, .007, 13, .003, int(d0 + q * 5 + y0 * 70)), PENCIL + "n")
            cuff = k.Skin([(-.420, .090, .094), (-.445, .100, .104), (-.540, .086, .090), (-.640, .066, .070)], 2.2)
            pen.add(p.hatch(cuff, -120, -40, -.46, -.60, 6, .007, 12, .003, q + 3), PENCIL + "n")
            line(pen, [(q * .06, .125, .06), (q * .115, .085, .05), (q * .150, .02, .03), (q * .162, -.06, .02)], .0045)
            continue
        if form == 2:
            dots(pen, ARM, -40, -170, -.12, -.40, 4, 6, .018, .005, dark)
            dots(pen, ARM, 50, 160, -.12, -.40, 4, 6, .017, .005, spot)
        # A glove cuff that flares to one point on the outside.
        g = []
        for i in range(17):
            a = 360 * i / 16
            out = max(0, math.cos(math.radians(a - 90 * q))) ** 3
            g.append([Vector((math.sin(math.radians(a)) * z, y, math.cos(math.radians(a)) * z * 1.04)) for y, z in ((-.400 + .075 * out, .108 + .016 * out), (-.445, .104), (-.520, .092))])
        pen.add(vm.merge(*k.shell(g, .012)), second if form == 3 else dark)
        pen.add(vm.tube([c_[0] for c_ in g], .010, 5), spot)


# ------------------------------------------------------------------ the bandolier

def bomb(pen, m, z, form, light=True):
    """A plain round cartoon bomb with a cap and a fuse; a taped brick while it is still a sketch."""
    suit, second, dark, lite, spot = INKS[form]
    if form == 1:
        pen.add(k.block(.098 * z, .074 * z, .054 * z, .006), lite, m, flat=True)
        corners(pen, .098 * z, .074 * z, .054 * z, m, .012 * z, .003)
        pen.add(vm.ellipsoid(.013 * z, .013 * z, .010 * z, 8, 5), BLINK, m @ tr(.020 * z, 0, .034 * z))
        return
    seg = 14 if z > 2 else 10
    pen.add(vm.ellipsoid(.046 * z, .046 * z, .046 * z, seg, seg * 2 // 3), "1D1A1C" if form == 2 else "2E123C", m)
    pen.add(vm.cylinder(.019 * z, .017 * z, .016 * z, 8), spot, m @ tr(0, .042 * z, 0))
    pen.add(vm.tube([(0, .055 * z, 0), (.004 * z, .072 * z, 0), (.018 * z, .084 * z, 0)], .005 * z, 5), lite, m)
    pen.add(vm.ellipsoid(.011 * z, .011 * z, .011 * z, 7, 5), BLINK, m @ tr(.020 * z, .086 * z, 0))
    pen.add(vm.ellipsoid(.011 * z, .016 * z, .004 * z, 7, 3), "FFF8E6n", m @ rot(y=-24, x=-30) @ tr(0, 0, .0455 * z) @ rot(z=20))


def sash(s, form):
    suit, second, dark, light, spot = INKS[form]
    pen = s.on("_sash", like="torso")
    lift = .034 if form < 3 else .046
    pts, nrm = [], []
    for x, y in ((.150, .700), (.115, .620), (.060, .530), (-.005, .440), (-.075, .345), (-.140, .255)):
        q, n = BODY.on(x, y, lift)
        pts.append(q); nrm.append(n)
    for x, y in ((-.170, .225), (-.100, .280), (0, .400), (.090, .540), (.150, .660)):
        q, n = BODY.on(x, y, .034, True)
        pts.append(q); nrm.append(n)
    q = Vector((.165, .765, -.02))
    pts += [q, pts[0]]
    nrm += [Vector((.25, 1, 0)), nrm[0]]
    pen.add(vm.ribbon(pts, nrm, .056, .014), {1: light, 2: dark, 3: "F07A1C"}[form])
    for x, y in ((.132, .660), (.0, .430), (-.062, .352), (-.124, .272)):
        q, n = BODY.on(x, y, lift + .034)
        bomb(pen, k.place(q, n) @ rot(z=-33), .92, form)


# ------------------------------------------------------------------ cape, board and panels

def cape(s, form):
    suit, second, dark, light, spot = INKS[form]
    b = s.b
    if form == 2:
        cloak = c.Cloak(.735, .66, .175, .33, .165, .13, .10, 3, .018, lambda u: 1.0 - .10 * abs(math.sin(u * 9.4)))
    else:
        cloak = c.Cloak(.735, 1.38, .180, .46, .165, .25, .13, 4, .026, lambda u: 1.0 - .07 * u * u)
    low = -.62

    def rule(co):
        up = smoothstep(-.12, .02, co[1])
        down = smoothstep(low + .16, low - .16, co[1])
        return {q: v for q, v in {b.bone("torso"): up, b.bone("_cape"): (1 - up) * (1 - down), b.bone("_cape_b"): (1 - up) * down}.items() if v > 0}
    pen = s.on("_cape", weights=rule, like="torso")
    rows = 8 if form == 2 else 13
    out, lining = cloak.cloth(28, rows, .012)
    pen.add(out, second if form == 3 else spot)
    pen.add(lining, "F07A1C" if form == 3 else dark)
    hem = [q + Vector((0, 0, -.004)) for q in cloak.edge(1.0, 28)]
    pen.add(vm.tube(hem, .010, 5), "FFF4D8" if form == 3 else dark)
    # Team light: a wide band across the back, and both edges of the long cape.
    pen.add(cloak.strip(.30 if form == 2 else .20, .37 if form == 2 else .235, .86, 22), "team")
    if form == 3:
        pen.add(cloak.strip(.905, .930, .92, 26), "team")
        star = cloak.at(0, .46, .020)
        pen.add(p.burst(11, .150, .096, .010, .004), "FFF4D8", tr(*star) @ rot(y=180, x=-14), flat=True)
        pen.add(p.burst(11, .125, .076, .016, .010), "F8C41C", tr(*(star + Vector((0, 0, -.008)))) @ rot(y=180, x=-14), flat=True)
    else:
        spots = []
        for j in range(5):
            for i in range(9):
                u, t = -.80 + .2 * i + (.1 if j % 2 else 0), .46 + .105 * j
                if abs(u) < .9:
                    z = lerp(.007, .020, j / 4)
                    spots.append(vm.moved(dot(z), tr(*cloak.at(u, t, .004)) @ rot(y=180) @ rot(x=-12)))
        pen.add(vm.merge(*spots), dark + "n")
    if form == 2:
        return
    # Two round clasps on the shoulders.
    t = s.on("torso")
    for q in (-1, 1):
        t.add(vm.moved(vm.lathe([(.040, 0), (.038, .014), (.022, .022), (.0, .024)], 12), rot(x=90)), light if form == 3 else dark, k.place((.128 * q, .705, .118), (q * .3, .5, 1)))


def board(s):
    """The sketch carries his things on a drawing board with the corners overshot."""
    pen = s.on("torso")
    pen.add(k.block(.300, .400, .110, .006), "F1EEE6b", tr(0, .490, -.225), flat=True)
    corners(pen, .300, .400, .110, tr(0, .490, -.225), .030)
    pen.add(k.block(.250, .036, .016, .004), "team", tr(0, .560, -.282), flat=True)
    # On it, one quick burst and its shading.
    pts = [(math.sin(a) * z, math.cos(a) * z, 0) for i in range(17) for a, z in [(math.pi * i / 8, .080 if i % 2 == 0 else .044)]]
    line(pen, pts, .004, PENCIL, tr(0, .420, -.283) @ rot(y=180))
    for i in range(6):
        line(pen, [(-.12 + .018 * i, .330, -.283), (-.10 + .018 * i, .375, -.284)], .0035)
    for x in (-.09, 0, .09):
        pen.add(vm.cylinder(.026, .026, .090, 9), "F6F4EC", tr(x, .672, -.225))
        pen.add(vm.ellipsoid(.013, .013, .013, 7, 5), BLINK, tr(x, .775, -.225))
        line(pen, [(x - .028, .700, -.200), (x - .029, .770, -.200)], .0035)


def picture(pen, w, h, back, art, m=None):
    """One comic panel, the same on both sides: ink frame, white gutter, a flat picture."""
    m = m if m is not None else tr()
    pen.add(k.block(w, h, .010, .002), "FFF8E8", m, flat=True)
    e = [(-w / 2, -h / 2, 0), (w / 2, -h / 2, 0), (w / 2, h / 2, 0), (-w / 2, h / 2, 0)]
    for a, q in zip(e, e[1:] + e[:1]):
        pen.add(vm.tube([Vector(a), Vector(q)], .009, 5), "1D1426", m)
    pen.add(k.block(w - .050, h - .050, .016, .002), back, m, flat=True)
    for side in (0, 180):
        art(pen, m @ rot(y=side) @ tr(0, 0, .010))
    for q in (-1, 1):
        pen.add(k.block(w * .5, .013, .022, .002), "team", m @ tr(0, q * h / 2, 0), flat=True)


def panels(s):
    def blast(pen, m):
        pen.add(p.burst(9, .115, .064, .008, .004), "FFF4D8", m, flat=True)
        pen.add(p.burst(9, .080, .044, .010, .006), "F07A1C", m @ tr(0, 0, .004), flat=True)

    def city(pen, m):
        pen.add(f.disc(.070, .006, 18), "F8C41C", m @ tr(.050, .030, 0))
        for i, (x, h) in enumerate(((-.150, .12), (-.100, .17), (-.050, .10), (.0, .14), (.052, .09), (.105, .15), (.152, .11))):
            pen.add(k.block(.046, h, .008, .001), "2E123C", m @ tr(x, -.115 + h / 2, .004), flat=True)

    def dash(pen, m):
        for i, (y, x, w) in enumerate(((.110, .0, .16), (.070, -.03, .19), (.028, .02, .20), (-.014, -.01, .20), (-.056, .03, .15), (-.098, -.02, .18))):
            pen.add(k.block(w, .012, .006, .001), "FFF4D8" if i % 2 else "F8C41C", m @ tr(x, y, 0) @ rot(z=14), flat=True)
        pen.add(vm.ellipsoid(.038, .038, .010, 12, 4), "2E123C", m @ tr(.030, .010, .006))
    for node, w, h, back, art, turn in (("_panel_a", .270, .350, "8E35B0", blast, -16), ("_panel_b", .420, .300, "F07A1C", city, 0), ("_panel_c", .270, .350, "A850C8", dash, 16)):
        picture(s.on(node), w, h, back, art, rot(y=turn))


# ------------------------------------------------------------------ hammer and what he carries

def hammer(s, form):
    pen = s.on("_hammer")
    suit, second, dark, light, spot = INKS[form]
    at = tr(0, -.860, 0)
    if form == 1:
        pen.add(k.block(.170, .170, .390, .004), "F1EEE6b", at, flat=True)
        corners(pen, .170, .170, .390, at, .034, .0055)
        for i in range(8):
            z = -.17 + .030 * i
            line(pen, [(-.087, -.075, z), (-.088, -.01, z + .02), (-.087, .045, z + .034)], .004, PENCIL, at)
            line(pen, [(-.075, .087, z), (-.01, .088, z + .015)], .0035, SOFT, at)
        line(pen, [(.024, -.42, .0), (.026, -.55, .004), (.024, -.70, .0)], .004)
        for z in (-1, 1):
            pen.add(vm.moved(vm.cylinder(.052, .052, .006, 14), rot(x=90)), FACE, at @ tr(0, 0, .196 * z - .003))
        return
    if form == 2:
        for z in (-1, 1):
            pen.add(k.block(.180, .180, .110, .012), "F2E4C4", at @ tr(0, 0, .140 * z), flat=True)
            pen.add(k.block(.190, .190, .022, .004), dark, at @ tr(0, 0, .086 * z), flat=True)
            pen.add(k.block(.188, .188, .016, .004), dark, at @ tr(0, 0, .188 * z), flat=True)
            pen.add(vm.moved(vm.cylinder(.060, .060, .008, 16), rot(x=90)), FACE, at @ tr(0, 0, .200 * z - .004))
        pen.add(k.block(.140, .140, .160, .008), spot, at, flat=True)
        out = []
        for z in (-1, 1):
            for i in range(4):
                for j in range(3):
                    q = lerp(.005, .014, i / 3)
                    out.append(vm.moved(dot(q), tr(-.092, -.066 + .042 * i, (.104 + .034 * j) * z) @ rot(y=-90)))
                    out.append(vm.moved(dot(q), tr(-.066 + .042 * i, .092, (.104 + .034 * j) * z) @ rot(x=-90)))
        pen.add(vm.merge(*out), dark + "n", at)
        return
    # The finished hammer: a starburst at each end of a violet drum.
    pen.add(vm.moved(vm.lathe([(.060, -.110), (.082, -.080), (.082, .080), (.060, .110)], 12), rot(x=90)), second, at)
    pen.add(vm.moved(vm.band(-.020, .020, .092, .092, 2, .014, 14), rot(x=90)), "FFF4D8", at)
    for z in (0, 180):
        m = at @ rot(y=z) @ tr(0, 0, .130)
        pen.add(p.burst(10, .172, .100, .050, .0), "FFF4D8", m, flat=True)
        pen.add(p.burst(10, .158, .090, .066, .006), "F8C41C", m @ tr(0, 0, .012), flat=True)
        pen.add(p.burst(10, .112, .062, .050, .012), "F07A1C", m @ tr(0, 0, .030), flat=True)
        pen.add(vm.moved(vm.ellipsoid(.046, .046, .022, 14, 6), tr(0, 0, .058)), FACE, m)


def carried(s, form):
    suit, second, dark, light, spot = INKS[form]
    bomb(s.on("_toss"), tr(), 1.0, form)
    bomb(s.on("_big"), tr(0, .600, 0), 3.2, form)
    # Blast Mat: one big panel held up like a shield, clear of the fist.
    pen = s.on("_mat")
    pen.place = tr(0, 0, .396 if form == 1 else .378)
    if form == 1:
        pen.add(k.block(.600, .700, .020, .004), "F7F5EEb", tr(0, 0, .020), flat=True)
        corners(pen, .600, .700, .024, tr(0, 0, .020), .040, .006)
        pts = [(math.sin(a) * z, math.cos(a) * z, .036) for i in range(21) for a, z in [(math.pi * i / 10, .240 if i % 2 == 0 else .140)]]
        line(pen, pts, .007)
        for i in range(9):
            line(pen, [(-.27 + .024 * i, -.31, .034), (-.23 + .024 * i, -.22, .035), (-.20 + .024 * i, -.16, .034)], .005)
    else:
        pen.add(k.block(.600, .700, .024, .004), dark, tr(0, 0, .016), flat=True)
        pen.add(k.block(.560, .660, .026, .003), light, tr(0, 0, .020), flat=True)
        pen.add(k.block(.500, .600, .026, .003), "F2E4C4" if form == 2 else "8E35B0", tr(0, 0, .025), flat=True)
        pen.add(p.burst(12, .240, .150, .016, .0), dark if form == 2 else "FFF4D8", tr(0, 0, .042), flat=True)
        pen.add(p.burst(12, .205, .124, .020, .012), spot if form == 2 else "F8C41C", tr(0, 0, .050), flat=True)
        pen.add(p.burst(12, .110, .064, .020, .010), light if form == 2 else "F07A1C", tr(0, 0, .068), flat=True)
        if form == 2:
            out = [vm.moved(dot(z), tr(-.225 + .045 * i, -.275 + .040 * j, .039)) for i in range(11) for j in range(4) for z in [lerp(.015, .005, j / 3)]]
            pen.add(vm.merge(*out), dark + "n")
    pen.add(k.block(.480, .026, .040, .005), SLIT, tr(0, .335, .030), flat=True)
