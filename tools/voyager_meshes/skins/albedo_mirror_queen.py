"""Mirror Queen (Flagship): Albedo as the king who believed his own mirror.

Form 1, Hand Mirror: a plain dove-gray gown, a linen veil, four plain silver
hand mirrors and a bigger one for a shield.
Form 2, Cracked: the gown has gone dark, every glass is broken and briars
climb the mirror, the skirt and the crown.
Form 3, Court Of Skies: midnight and gold, a tall gilt mirror for each sky
(dawn, noon, dusk and storm, the night on his arm), a collar of mirror shards
and a court of small mirrors at his sides.
"""

import math

import vm
from skinkit import Skin, Swap
from vm import Vector, rot, tr
from voyagers import o6kit as k

from skins import _looking_glass as g

LOOKS = {
    1: dict(main="AEB6CC", second="7E88A4", dark="3C4358", metal="D3DBE8", top="8C96B4", hem="C6CCDC", trim="F1F3FA", frame="CBD4E2m", back="6F7A94", briar=None),
    2: dict(main="4B3460", second="33233F", dark="1A1422", metal="9AA2B6", top="2A1C38", hem="7A5790", trim="A9AFC2", frame="8D95A8m", back="2B2036", briar="15111C"),
    3: dict(main="26367E", second="18224F", dark="0E1330", metal="EDBB4A", top="141C4C", hem="4A3CA6", trim="F2C862", frame="EDBB4Am", back="1B2558", briar="EDBB4Am"),
}
# What the gown, the mirrors and the crown stand in for: tabard, sail, shield
# front, the reflectors with their hub, the collar's vane and the crest.
OFF = list(range(200, 205)) + list(range(206, 220)) + list(range(220, 288)) + list(range(46, 52)) + list(range(52, 107)) + list(range(318, 324)) + list(range(108, 114)) + list(range(127, 133)) + [45, 44, 43, 42]


def build(b, form):
    s = Skin(b, __file__, form)
    s.swap = Swap({})
    c = LOOKS[form]
    s.body(drop=OFF, change=g.repaint(c["main"], c["second"], c["dark"], c["metal"]))
    gown(s, c, form)
    shield(s, c, form)
    panels(s, c, form)
    crown(s, c, form)
    if form == 1:
        veil(s, c)
    else:
        briars(s, c, form)
    if form == 3:
        collar(s, c)
        court(s, c)
    else:
        keepsake(s, c, form)


# ------------------------------------------------------------------ the gown

def gown(s, c, form):
    pen = s.on("hips", g.gown_rule(s.b, .02, -.6))
    wide = {1: 1.0, 2: 1.04, 3: 1.10}[form]
    skirt = g.Gown([(.05, .31, .25), (-.08, .345, .285), (-.26, .37 * wide, .32 * wide), (-.52, .395 * wide, .36 * wide), (-.80, .425 * wide, .40 * wide)], folds=9, deep=.055, train=.10)
    out, lining = skirt.cloth(rows=7)
    g.put(pen, out, g.fade(c["hem"], c["top"], -.80, .0), "rgb:FFFFFF+ink")
    g.put(pen, lining, c["dark"])
    g.put(pen, skirt.strip(.90, .985), c["trim"], "rgb:FFFFFF+metal" if form == 3 else "rgb:FFFFFF")
    pen.add(skirt.strip(.80, .86), "team")
    # A lighter front panel, open over the dark of the robe.
    if form > 1:
        front, _ = skirt.cloth(-26, 26, .04, .80, cols=10, lift=.016, rows=6)
        g.put(pen, front, g.fade(c["main"], c["hem"], -.6, .0) if form == 2 else g.fade("8E7BE0", "26367E", -.62, .0))
        for a in (-27, 27):
            pts = [skirt.at(a, .04 + .77 * i / 8, .026) for i in range(9)]
            pen.add(vm.tube(pts, .011, 5), c["frame"])
    if form == 3:
        for i, (a, t) in enumerate([(-15, .3), (4, .42), (14, .22), (-8, .6), (16, .66), (60, .5), (85, .7), (110, .45), (-60, .6), (-88, .4), (-112, .66), (150, .55), (-150, .5), (180, .4), (165, .72), (-168, .7), (45, .72), (-45, .36)]):
            g.stars(pen, skirt.pin(a, t, .024), [(0, 0)], 0, .022, "FFE9A8g")
    # The train, on the sail's pivot.
    if form > 1:
        tail = s.on("_sail", like="hips")
        train = g.Gown([(.05, .27, .27), (-.12, .33, .33), (-.34, .41, .40), (-.60, .45, .47), (-.86, .47, .56)], folds=9, deep=.05)
        hem = (lambda u: 1 - .10 * abs(math.sin(u * math.pi * 5))) if form == 2 else (lambda u: .86 + .14 * math.sin(u * math.pi))
        out, lining = train.cloth(118, 242, 0, 1, cols=20, rows=7, hem=hem)
        g.put(tail, out, g.fade("9A74AE" if form == 2 else "6A4FD0", c["top"], -.86, .0), "rgb:FFFFFF+ink")
        g.put(tail, lining, c["dark"])
        tail.add(train.strip(.52, .57, 124, 236, .012), "team")
        if form == 3:
            for a in (150, 180, 210):
                tail.add(vm.tube([train.at(a, t / 8, .014) for t in range(1, 8)], .009, 5), c["frame"])


# ------------------------------------------------------------------ mirrors

def mirror(pen, m, outline, name, y0, y1, c, w, d=.018, seed=0.0, back=True):
    """One framed mirror, face to +Z, with the sky `name` in it."""
    face = g.pane(outline, 10 if w > .035 else 6, .010)
    g.put(pen, vm.moved(face, m), (lambda inv, fn: lambda co: fn(inv @ co))(m.inverted(), g.sky(name, y0, y1, seed)), "rgb:FFFFFF+bright")
    pen.add(vm.moved(g.rim(outline, w, d), m), c["frame"])
    if back:
        pen.add(vm.moved(vm.slab(outline, .012, .003, 1), m @ tr(0, 0, -.012)), c["back"])


def shield(s, c, form):
    pen = s.on("_shield")
    if form < 3:
        # A hand mirror as tall as his chest: oval glass, a neck and a turned handle.
        o = g.oval(.285, .40, 32, .13)
        mirror(pen, tr(0, 0, .02), o, "silver" if form == 1 else "ink", -.27, .53, c, .040, .026)
        pen.add(vm.moved(g.rim(g.oval(.330, .445, 32, .13), .010, .012), tr(0, 0, .015)), "team")
        pen.add(vm.moved(vm.lathe([(.001, -.72), (.040, -.70), (.046, -.665), (.026, -.63), (.030, -.52), (.038, -.42), (.028, -.35), (.052, -.32), (.060, -.29), (.001, -.28)], 12), tr(0, 0, .015)), c["frame"])
        for x, y, r in ((0, .60, .042), (-.055, .575, .026), (.055, .575, .026)):
            pen.add(vm.moved(vm.ellipsoid(r, r, .022, 10, 6), tr(x, y, .025)), c["frame"])
        if form == 2:
            pen.add(g.crack((.06, .22), o, .036, 4, 9, .0052), "F2F4FFn")
            pen.add(g.crack((-.09, -.04), g.oval(.17, .2, 20, -.02), .036, 9, 6, .004), "F2F4FFn")
    else:
        # The night, under a pointed arch of gold.
        o = [(-.26, -.52), (.26, -.52), (.30, -.30), (.31, 0), (.29, .22), (.20, .40), (.10, .50), (0, .585), (-.10, .50), (-.20, .40), (-.29, .22), (-.31, 0), (-.30, -.30)]
        mirror(pen, tr(0, 0, .02), o, "night", -.52, .55, c, .042, .030, 5.0)
        m = tr(0, 0, .034)
        pen.add(vm.moved(g.rim([(x * 1.17, y * 1.10) for x, y in o], .010, .012), tr(0, 0, .015)), "team")
        moon = [(.105 * math.cos(math.radians(a)), .105 * math.sin(math.radians(a))) for a in range(60, 301, 20)] + [(.105 * math.cos(math.radians(a)) * .72 + .035, .092 * math.sin(math.radians(a))) for a in range(290, 69, -20)]
        pen.add(vm.moved(vm.slab(moon, .006, 0), m @ tr(-.02, .20, 0) @ rot(0, 0, -20)), "FFF1C4g")
        g.stars(pen, m, [(-.18, .28), (.15, .33), (.19, .10), (-.21, .05), (-.05, -.02), (.10, -.12), (-.14, -.20), (.20, -.26), (0, .43), (-.02, -.34), (.09, .02)], 0, .017)
        # Hills at the foot of the glass, and gold work at the top, sides and foot.
        g.put(pen, vm.moved(vm.slab([(-.255, -.50), (.255, -.50), (.275, -.36), (.16, -.30), (.05, -.37), (-.08, -.28), (-.20, -.36), (-.275, -.33)], .010, 0), tr(0, 0, .034)), "0B0D2A")
        for x, t in ((-.17, -.30), (.17, .30)):
            pen.add(vm.moved(vm.tube([(0, 0, 0), (x * .5, .07, 0), (x * 1.1, .05, 0), (x * 1.35, -.02, 0), (x * 1.05, -.05, 0), (x * .85, -.015, 0)], .014, 6), tr(0, .60, .02)), c["frame"])
            pen.add(vm.moved(vm.tube([(0, 0, 0), (x * .6, -.05, 0), (x * 1.3, -.01, 0), (x * 1.5, .06, 0)], .014, 6), tr(0, -.55, .02)), c["frame"])
        pen.add(vm.moved(k.crystal(.13, .035, 6), tr(0, .60, .02) @ rot(-90, 0, 0)), "FFF1C4g")


def panels(s, c, form):
    lean = (14, 5, -5, -14)
    names = {1: ["silver"] * 4, 2: ["ink"] * 4, 3: ["dawn", "noon", "dusk", "storm"]}[form]
    for i in range(4):
        pen = s.on("_panel_nodes[%d]" % i)
        m = rot(0, 0, lean[i])
        pen.add(vm.moved(k.block(.17, .045, .05, .008), m @ tr(0, .01, 0)), "team")
        if form < 3:
            # Plain hand mirrors, standing on their handles.
            o = g.oval(.105, .145, 22, .33)
            mirror(pen, m, o, names[i], .18, .48, c, .022, .016, i)
            pen.add(vm.moved(vm.lathe([(.001, .02), (.024, .03), (.015, .07), (.020, .12), (.030, .165), (.001, .19)], 8), m), c["frame"])
            if form == 2:
                pen.add(vm.moved(g.crack((.03 - .02 * i, .35), o, .014, 20 + i, 6, .0035), m), "F2F4FFn")
                if i in (0, 2):     # a piece has fallen out of these
                    g.put(pen, vm.moved(vm.slab([(.0, .30), (.07, .235), (.095, .30), (.05, .35)], .004, 0), m @ tr(0, 0, .013)), "0C0812")
        else:
            h = .55 if i in (1, 2) else .50
            o = [(x, y + .05) for x, y in g.arch(.115, h - .05, 8)]
            mirror(pen, m, o, names[i], .05, h, c, .024, .018, i * 3.0)
            pen.add(vm.moved(vm.tube([(-.135, .06, 0), (-.16, .02, 0), (-.12, -.01, 0), (-.06, .02, 0), (0, -.02, 0), (.06, .02, 0), (.12, -.01, 0), (.16, .02, 0), (.135, .06, 0)], .012, 5), m), c["frame"])
            pen.add(vm.moved(k.crystal(.075, .020, 6), m @ tr(0, h + .01, 0) @ rot(-90, 0, 0)), c["frame"])
            sun = {0: (0, .22, .035, "FFF0B8g"), 1: (.03, .40, .034, "FFF6C8g"), 2: (-.03, .16, .030, "FFD0E8g")}.get(i)
            if sun:
                pen.add(vm.moved(vm.cylinder(sun[2], sun[2], .006, 14), m @ tr(sun[0], sun[1], .012) @ rot(90, 0, 0)), sun[3])
            else:       # rain
                for x, y in ((-.05, .20), (.0, .14), (.05, .22), (.02, .28), (-.03, .30)):
                    pen.add(vm.moved(vm.tube([(x, y, .012), (x - .012, y - .05, .012)], .0035, 4), m), "DDF0FFg")


def keepsake(s, c, form):
    """The little mirror that began it, on his belt."""
    pen = s.on("_hand_mirror")
    m = tr(-.02, -.13, .05) @ rot(0, -35, 180) @ tr(0, -.12, 0)
    o = g.oval(.052, .068, 16, .20)
    mirror(pen, m, o, "silver", .13, .27, c, .013, .010)
    pen.add(vm.moved(vm.tube([(0, .125, 0), (0, .02, 0)], .010, 6, [.012, .008]), m), c["frame"])
    pen.add(vm.tube([(0, .02, .02), (-.02, -.10, .06)], .006, 4), c["trim"])


# ------------------------------------------------------------------ the head

def crown(s, c, form):
    pen = s.on("head")
    base = .165
    ring = lambda r, y: vm.band(y, y + .035, .175 * r, .200 * r, thick=.014, segs=22)
    if form == 1:
        pen.add(vm.moved(ring(1, base), rot(6, 0, 0)), c["frame"])
        m = tr(0, .195, .215) @ rot(-14, 0, 0)
        mirror(pen, m, g.oval(.034, .044, 14), "silver", -.04, .05, c, .011, .009)
        return
    n = 9
    for i in range(n):
        a = math.radians(i * 360 / n)
        lift = .5 + .5 * math.cos(a)
        at = Vector((math.sin(a) * .178, base + .02, math.cos(a) * .203))
        out = Vector((math.sin(a) * .28, 1, math.cos(a) * .28))
        h = (.13 + .06 * lift) if form == 2 else (.13 + .08 * lift)
        if form == 2:
            bend = Vector((math.cos(a), 0, -math.sin(a))) * (.035 if i % 2 else -.035)
            pen.add(vm.tube([at, at + out * h * .55 + bend, at + out * h], .013, 5, [.015, .009, .001]), c["briar"])
        else:
            m = k.place(at, Vector((math.sin(a), .0, math.cos(a)))) @ rot(-14, 0, 0)
            pen.add(vm.moved(vm.slab([(-.034, 0), (.034, 0), (.020, h * .45), (.030, h * .60), (0, h), (-.030, h * .60), (-.020, h * .45)], .014, .003, 1), m), c["frame"])
            if i in (0, 1, 2, 7, 8):
                pen.add(vm.moved(vm.slab([(0, h * .10), (.013, h * .30), (0, h * .52), (-.013, h * .30)], .008, 0), m @ tr(0, 0, .010)), "BFE4FFg")
    if form == 2:
        for q in range(2):
            pts = [(math.sin(t) * (.180 + .012 * math.sin(3 * t + q * 3)), base + .02 + .022 * math.sin(4 * t + q * math.pi), math.cos(t) * (.205 + .012 * math.sin(3 * t + q * 3))) for t in [2 * math.pi * i / 14 for i in range(15)]]
            pen.add(g.briar(pts, .012, .045, 3, 5 + q, 2, 5, lambda p: (p.x, .1, p.z)), c["briar"])
    else:
        pen.add(ring(1.02, base), c["frame"])
        pen.add(ring(1.05, base + .055), c["frame"])


def veil(s, c):
    pen = s.on("_veil", like="head")

    def at(u, v):
        a = math.radians(70 + 220 * u)
        t = min(v / .28, 1)
        y = .275 - .10 * t * t - .56 * max(v - .28, 0) / .72
        r = (.05 + .16 * math.sin(t * math.pi / 2)) * (1 + .22 * max(v - .28, 0)) * (1 + .05 * max(v - .3, 0) * math.cos(u * math.pi * 12))
        return Vector((math.sin(a) * r * .98, y, math.cos(a) * r * 1.12 - .008))
    out, lining = g.sheet(at, 26, 9, .008)
    g.put(pen, out, g.fade("DDE2F0", "FFFFFF", -.38, .2), "rgb:FFFFFF+ink")
    g.put(pen, lining, "8C96B4")
    pen.add(g.band_on(at, .22, .78, .88, .94, 18), "team")


def collar(s, c):
    """Mirror shards standing up behind the head."""
    pen = s.on("_collar")
    names = ("dusk", "noon", "dawn", "silver", "dawn", "noon", "dusk")
    for i in range(7):
        a = (i - 3) * 24
        ln = .47 - .035 * abs(i - 3)
        m = rot(-12, 0, -a) @ tr(0, .10, -.012 * abs(i - 3))
        o = [(-.030, 0), (.030, 0), (.064, ln * .55), (.040, ln * .80), (0, ln), (-.052, ln * .74), (-.060, ln * .50)]
        mirror(pen, m, o, names[i], 0, ln, c, .012, .010, i)
    pen.add(vm.tube([(.30 * math.sin(math.radians(a)) * .75, .11 * math.cos(math.radians(a)) + .02, -.01) for a in range(-90, 91, 15)], .020, 6), c["frame"])


def court(s, c):
    for side, node in ((1, "_court_l"), (-1, "_court_r")):
        pen = s.on(node)
        for j, (x, y, z, rx, ry, name) in enumerate(((.02, .10, .0, .075, .105, "dawn" if side > 0 else "dusk"), (.10, -.20, -.06, .055, .078, "noon" if side > 0 else "night"))):
            m = tr(x * side, y, z) @ rot(0, 20 * side, -8 * side)
            mirror(pen, m, g.oval(rx, ry, 18), name, -ry, ry, c, .015, .011, j + 7 * side)
            pen.add(vm.moved(k.crystal(.05, .013, 5), m @ tr(0, ry + .012, 0) @ rot(-90, 0, 0)), c["frame"])


# ------------------------------------------------------------------ briars

def briars(s, c, form):
    col, gold = c["briar"], form == 3
    # Up the frame of the big mirror, from the handle.
    pen = s.on("_thorns", like="_shield")
    if gold:
        for q in (1, -1):
            pts = [(q * .06, -.58, .05), (q * .24, -.56, .06), (q * .345, -.42, .05), (q * .315, -.22, .06), (q * .365, -.02, .05), (q * .325, .16, .06), (q * .30, .32, .05)]
            pen.add(g.briar(pts, .013, .055, 3, 3 + q, 3, 5, lambda p: (p.x, 0, .4)), col)
    else:
        for q, top in ((1, 8), (-1, 6)):
            pts = [(q * -.03, -.68, .04), (q * .04, -.58, .055), (q * -.04, -.46, .06), (q * .05, -.36, .06)]
            pts += [((.325 + .02 * (-1) ** i) * q * math.cos(a), .13 + (.44 + .02 * (-1) ** i) * math.sin(a), .055) for i, a in enumerate([-1.15 + .27 * j for j in range(top)])]
            pen.add(g.briar(pts, .019, .075, 3, 7 + q, 3, 5, lambda p: (p.x, p.y - .1, .1)), col)
        pen.add(g.briar([(.30, -.10, .05), (.16, -.12, .06), (.05, -.02, .055), (-.04, -.04, .055), (-.08, .05, .05)], .012, .05, 3, 12, 3, 5), col)
    # Round the skirt, from the hem up.
    pen = s.on("hips", g.gown_rule(s.b, .02, -.6))
    wide = 1.04 if form == 2 else 1.10
    skirt = g.Gown([(.05, .31, .25), (-.08, .345, .285), (-.26, .37 * wide, .32 * wide), (-.52, .395 * wide, .36 * wide), (-.80, .425 * wide, .40 * wide)], folds=9, deep=.055, train=.10)
    runs = ((20, 150, .96, .34, 1), (-30, -165, .97, .40, 2), (50, -40, .97, .52, 3)) if form == 2 else ((34, 130, .97, .60, 1), (-34, -130, .97, .60, 2))
    for a0, a1, t0, t1, seed in runs:
        pts = g.coil(lambda a, t: skirt.at(a, t, .030 + .010 * math.sin(a * .2)), a0, a1, t0, t1, 9)
        pen.add(g.briar(pts, .017 if form == 2 else .012, .07 if form == 2 else .05, 3, seed, 3, 5, lambda p: (p.x, .2, p.z)), col)
    if form == 2:
        # Up over the right shoulder.
        pen = s.on("torso")
        pen.add(g.briar([(-.20, .06, .24), (-.05, .18, .26), (-.15, .34, .28), (-.24, .50, .27), (-.20, .66, .23), (-.12, .74, .16)], .016, .06, 3, 21, 3, 5, lambda p: (p.x, 0, .5)), col)
        arm = s.on("arm_r")
        pts = [(math.sin(t * 2.4) * .16 - .03, .12 - t * .10, math.cos(t * 2.4) * .20) for t in [i * .5 for i in range(10)]]
        arm.add(g.briar(pts, .013, .055, 3, 31, 2, 5, lambda p: (p.x, 0, p.z)), col)
