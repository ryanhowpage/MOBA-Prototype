"""Thousand Cuts (Flagship): Glass, who left the ball at midnight.

Form 1, Glass Slipper: an ice-blue dancer in a long tutu, a tiara and bright
glass slippers.
Form 2, Shattered Gown: the skirt has burst into rings of thin rose and ice
petals that float round a dark body.
Form 3, Queen Of Broken Windows: leaded shards of stained glass for wings, a
skirt and a crown.
"""

import math

import vm
from skinkit import Skin, Swap
from skins import _looking_glass as g
from vm import Vector, lerp, rot, smoothstep, tr
from voyagers import o6kit as k

OFF = ["panes", "pack", "grow", "shoulders", "drape", "tether", 104] + list(range(40, 46)) + list(range(51, 57)) + list(range(107, 112)) + list(range(127, 132)) + list(range(245, 255)) + [26, 39, 150, 236, 239]
LOOKS = {
    1: dict(main="BFE0FF", second="86B8F0", dark="3E6CB0", metal="E9C66A"),
    2: dict(main="3A2C66", second="2A2050", dark="191233", metal="C9B2E8"),
    3: dict(main="241F33", second="1B1728", dark="100D1A", metal="8B8798"),
}
STAIN = ("FF6FC0", "7AD4FF", "AE80FF", "FFD060", "5C8CFF", "FFB4E2", "9AF2FA")
LEAD = "17131F"


def build(b, form):
    s = Skin(b, __file__, form)
    s.swap = Swap({})
    c = LOOKS[form]
    ribs = {i: c["second"] for i in list(range(31, 36)) + [139, 140, 141, 166, 167, 168]}
    shoe = "D8F6FFb" if form < 3 else "FF8FD0b"
    slippers = {i: shoe for q in (112, 132) for i in (q, q + 1, q + 3)} | {i: "8FD0F2b" if form < 3 else "8A3F78" for i in (114, 134)}
    gloves = {i: {1: "FFFFFF", 2: "5B46A0", 3: "3A3350"}[form] for i in [138, 165, 182, 183] + [185, 186, 187, 189, 191, 193, 195]}
    helm = {229: {1: "E4F3FF", 2: "4A3A80", 3: "2C2640"}[form], 230: {1: "24447Cm", 2: "150F30m", 3: "0D0A16m"}[form]}
    s.body(drop=OFF, change=g.repaint(c["main"], c["second"], c["dark"], c["metal"], special=ribs | slippers | gloves | helm))
    for side, leg in ((1, "leg_l"), (-1, "leg_r")):     # a light in each heel
        s.on(leg).add(vm.moved(k.crystal(.045, .016, 6), tr(0, -.885, .115) @ rot(-60, 0, 0)), "DDF8FFg" if form < 3 else "FFB8E6g")
    (dancer, shattered, queen)[form - 1](s, c)


# ------------------------------------------------------------------ form 1

def dancer(s, c):
    pen = s.on("hips", g.gown_rule(s.b, .02, -.5))
    skirt = g.Gown([(.13, .165, .125), (.03, .205, .17), (-.14, .29, .265), (-.38, .365, .35), (-.70, .43, .42)], folds=12, deep=.075)
    under, lining = skirt.cloth(t1=.86, rows=7)
    g.put(pen, under, g.fade("E8F6FF", "5FA4EE", -.66, .10), "rgb:FFFFFF+ink")
    g.put(pen, lining, "7FA6D6")
    veil, _ = skirt.cloth(t0=.10, t1=1.0, rows=6, lift=.028, thick=.004)
    pen.add(veil, "8CCBFFa")
    pen.add(skirt.strip(.74, .80, lift=.012), "team")
    for i in range(12):     # drops of light on the folds
        a = i * 30
        pen.add(vm.moved(k.crystal(.040, .013, 5), skirt.pin(a, .955, .034) @ rot(90, 0, 0)), "E6FAFFg")
        if i % 2:
            pen.add(vm.moved(vm.ellipsoid(.011, .011, .011, 6, 4), skirt.pin(a, .5, .034)), "FFFFFFg")
    # The bodice: a heart-shaped front, laced, with a clasp.
    t = s.on("torso")
    for side in (-1, 1):
        t.add(vm.moved(vm.ellipsoid(.085, .075, .045, 14, 8), tr(.062 * side, .475, .085)), "B9D8F4")
        t.add(vm.tube([(side * a, y, z) for a, y, z in ((.012, .20, .125), (.045, .33, .122), (.105, .44, .128), (.135, .535, .10), (.075, .555, .118), (.0, .505, .135))], .009, 5), "FFFFFF")
        s.on("arm_l" if side > 0 else "arm_r").add(vm.moved(vm.ellipsoid(.082, .070, .085, 14, 8), tr(0, .01, 0)), "CFE4F8")
        s.on("arm_l" if side > 0 else "arm_r").add(vm.moved(vm.torus(.060, .012, 14, 5), tr(0, -.075, 0)), c["metal"] + "m")
    t.add(vm.moved(k.crystal(.07, .022, 6), tr(0, .525, .135) @ rot(-90, 0, 0)), "DDF8FFg")
    # The bow at the back.
    w = s.on("_bow", like="torso")
    for side in (-1, 1):
        w.add(vm.moved(vm.ellipsoid(.085, .050, .028, 12, 6), tr(.075 * side, .155, -.155) @ rot(0, 0, 18 * side)), "FFFFFF")
        out, lin = g.sheet(lambda u, v, q=side: Vector((q * (.02 + .10 * v) + (u - .5) * (.05 + .06 * v), .14 - .48 * v, -.165 - .14 * v - .01 * math.sin(v * 7))), 3, 6, .008)
        g.put(w, out, g.fade("CFE4F8", "FFFFFF", -.3, .15), "rgb:FFFFFF+ink")
        g.put(w, lin, "A9C9EA")
    w.add(vm.moved(vm.ellipsoid(.032, .036, .030, 10, 6), tr(0, .155, -.165)), c["metal"] + "m")
    # A bun on the helm, and a tiara.
    h = s.on("head")
    h.add(vm.moved(vm.ellipsoid(.075, .070, .070, 16, 10), tr(0, .205, -.075)), "FFFFFF")
    h.add(vm.moved(vm.torus(.062, .014, 16, 6), tr(0, .165, -.065) @ rot(-25, 0, 0)), "8FBCEA")
    q = s.on("_crown", like="head")
    q.add(vm.tube([(.128 * math.sin(math.radians(a)), .150 + .012 * math.cos(math.radians(a)), .138 * math.cos(math.radians(a)) - .012) for a in range(-100, 101, 20)], .010, 6), c["metal"] + "m")
    for a, ln in ((-60, .035), (-32, .05), (0, .085), (32, .05), (60, .035)):
        r = math.radians(a)
        q.add(vm.moved(k.crystal(ln, .016, 6), tr(.130 * math.sin(r), .160, .140 * math.cos(r) - .012) @ rot(-80, 0, -a * .3)), "DDF8FFg")


# ------------------------------------------------------------------ form 2

def petal(length, width, curl, cup=.25):
    """A thin glass petal hanging down -Y from the origin, face to +Z."""
    def at(u, v):
        x = (u - .5) * width * (.28 + .95 * math.sin(math.pi * min(v * .86 + .10, 1)) ** .8)
        return Vector((x, -length * v * math.cos(curl * v * .5), length * math.sin(curl * v) * .55 + cup * abs(x) * (.4 - v)))
    out, lin = g.sheet(at, 4, 6, .009)
    edge = [at(0, v / 6) for v in range(7)] + [at(1, 1 - v / 6) for v in range(7)]
    return out, lin, vm.tube(edge, .0055, 4)


def ring(pen, n, r, y, size, tilt, colors, seed=0, flat=1.0, team=False):
    for i in range(n):
        a = 360 * (i + .5 * (seed % 2)) / n + 5 * math.sin(i * 7 + seed)
        s = 1 + .13 * math.sin(i * 5 + seed)
        m = rot(0, a, 0) @ tr(0, y + .02 * math.sin(i * 3 + seed), r * flat) @ rot(-tilt - 6 * math.sin(i * 2.3), 0, 7 * math.sin(i * 4.1))
        out, lin, edge = petal(size[1] * s, size[0] * s, .9)
        inv = m.inverted()
        lo, hi = colors
        g.put(pen, vm.moved(out, m), lambda co, inv=inv: g.mix(hi, lo, smoothstep(0, size[1], -(inv @ co).y)), "rgb:FFFFFF+bright+ink")
        g.put(pen, vm.moved(lin, m), lo)
        pen.add(vm.moved(edge, m), "team" if team and i % 2 == 0 else "FFFFFFn")


def shattered(s, c):
    ring(s.on("_petals_in", like="hips"), 9, .150, .10, (.17, .27), 42, ("FF8CCB", "EAF6FF"), 1)
    ring(s.on("_petals_out", like="hips"), 10, .255, -.14, (.22, .38), 28, ("7FCBFF", "FFC2E6"), 2, team=True)
    pen = s.on("_petals_out", like="hips")
    ring(pen, 7, .30, -.50, (.12, .20), 24, ("FF9AD6", "BFE4FF"), 3)
    ring(s.on("_petals_up", like="torso"), 6, .285, .60, (.115, .18), 68, ("FF8CCB", "D8F0FF"), 5, .8)
    # What is left of the bodice, cracked, with light in the cracks.
    t = s.on("torso")
    for side, node in ((1, "arm_l"), (-1, "arm_r")):
        t.add(vm.moved(vm.ellipsoid(.080, .070, .040, 14, 8), tr(.060 * side, .475, .085)), "7C62C4")
        ring(s.on(node), 4, .045, .07, (.10, .15), 50, ("FF9AD6", "D8F0FF"), 7 + side)
    for pts in ([(0, .56, .125), (-.03, .48, .145), (.012, .40, .125), (-.02, .31, .118), (.01, .22, .122)], [(.012, .40, .125), (.07, .37, .115), (.115, .30, .09)], [(-.03, .48, .145), (-.08, .43, .128), (-.12, .36, .09)],
                [(0, .60, -.118), (.03, .50, -.125), (-.02, .40, -.122), (.02, .28, -.118)], [(.03, .50, -.125), (.09, .46, -.11)], [(-.02, .40, -.122), (-.08, .34, -.11)]):
        t.add(vm.tube(pts, .0075, 5, [.004] + [.0075] * (len(pts) - 2) + [.002]), "FFC2E8g")
    for q, node in ((1, "leg_l"), (-1, "leg_r")):
        s.on(node).add(vm.tube([(.02 * q, -.16, .085), (-.02 * q, -.25, .082), (.02 * q, -.34, .076), (0, -.44, .085)], .006, 4), "FFC2E8g")
    s.light("torso", (0, .47, -.128), .10)
    h = s.on("head")
    h.add(vm.moved(vm.ellipsoid(.072, .066, .066, 14, 8), tr(0, .200, -.075)), "6A54B4")
    q = s.on("_crown", like="head")
    for i, (a, ln) in enumerate(((-95, .07), (-62, .09), (-32, .11), (0, .15), (32, .11), (62, .09), (95, .07))):
        r = math.radians(a)
        m = tr(.120 * math.sin(r), .130, .128 * math.cos(r) - .012) @ rot(0, a, 0) @ rot(-12, 0, -a * .16)
        q.add(vm.moved(g.splinter(ln, .020, .008), m), "FF9AD6b" if i % 2 else "D8F0FFb", flat=True)


# ------------------------------------------------------------------ form 3

def leaded(pen, m, length, width, colors, lean=0.0, team=False):
    """A shard of stained glass along +Y in a lead frame, its panes cut across."""
    def half(t):
        return width * (.30 + .70 * smoothstep(0, .34, t)) * (1 - smoothstep(.34, 1, t) ** 1.3) + .003
    n = len(colors)
    cuts = [0] + [(i + .5 * math.sin(i * 2.1)) / n * .92 for i in range(1, n)] + [1]
    for i, (a, b) in enumerate(zip(cuts, cuts[1:])):
        tilt = .05 * (-1) ** i
        t = [a + .012, lerp(a, b, .5), b - .012]
        right = [(half(q) * .92 + lean * q * q, length * (q + (tilt if q not in (0, 1) and j != 1 else 0) * .6)) for j, q in enumerate(t)]
        left = [(-half(q) * .80 + lean * q * q, length * (q - (tilt if j != 1 else 0) * .6)) for j, q in enumerate(t)]
        o = [(x, max(0, min(y, length))) for x, y in right + left[::-1]]
        pen.add(vm.moved(vm.slab(o, .012, 0), m), "team" if team and i == n - 2 else colors[i] + "b", flat=True)
        if i:
            pen.add(vm.moved(vm.tube([(half(a) * .95 + lean * a * a, length * (a + tilt * -.6), 0), (-half(a) * .85 + lean * a * a, length * (a + tilt * .6), 0)], .0095, 4), m), LEAD + "n")
    line = [(half(q) + lean * q * q, length * q, 0) for q in (0, .16, .34, .6, .82, 1)] + [(-half(q) * .88 + lean * q * q, length * q, 0) for q in (.82, .6, .34, .16, 0)]
    pen.add(vm.moved(vm.tube(line + line[:1], .0115, 5), m), LEAD)


def queen(s, c):
    for side in (1, -1):
        flip = vm.scl(side, 1, 1)
        q = "l" if side > 0 else "r"
        root, tip = s.on("_wing_" + q, like="torso"), s.on("_wing_tip_" + q, like="torso")
        def feather(pen, at, deg, ln, w, i, z=0.0, team=False):
            col = [STAIN[(i * 2 + j * 3) % len(STAIN)] for j in range(4 if ln > .42 else 3)]
            leaded(pen, flip @ tr(*at) @ rot(0, 14, 0) @ rot(0, 0, deg - 90) @ tr(0, 0, z), ln, w, col, .02, team)
        feather(tip, (.27, .62, -.19), 82, .46, .070, 0, .012, True)
        feather(tip, (.30, .62, -.20), 60, .52, .078, 1)
        feather(tip, (.32, .60, -.21), 38, .47, .072, 2, -.014)
        feather(root, (.20, .55, -.18), 14, .50, .070, 3, .010, True)
        feather(root, (.16, .50, -.17), -10, .44, .066, 4)
        feather(root, (.13, .45, -.16), -34, .38, .058, 5, -.012)
        root.add(vm.moved(vm.tube([(.05, .46, -.13), (.14, .56, -.17), (.29, .62, -.19)], .022, 6, [.026, .022, .016]), flip), LEAD)
        tip.add(vm.moved(vm.tube([(.27, .61, -.19), (.34, .64, -.20)], .018, 6), flip), LEAD)
        # Shoulders of the same glass.
        arm = s.on("arm_" + q)
        for i, d in enumerate((62, 30, -4)):
            leaded(arm, flip @ tr(.015, .02, 0) @ rot(0, 0, d - 90), .20 - .02 * i, .050, [STAIN[(i + 1) % 7], STAIN[(i + 4) % 7]])
    # A skirt of long hanging shards, two deep.
    pen = s.on("hips", g.gown_rule(s.b, .04, -.42))
    for row, (n, r, y, ln, w, tilt) in enumerate(((9, .155, .10, .74, .085, 17), (9, .172, .13, .50, .078, 25))):
        for i in range(n):
            a = 360 * (i + .5 * row) / n
            z = r * (1 - .22 * abs(math.cos(math.radians(a))))
            col = [STAIN[(i * 3 + row + j * 2) % 7] for j in range(4 if row == 0 else 3)]
            leaded(pen, rot(0, a, 0) @ tr(0, y, z) @ rot(-tilt, 0, 0) @ rot(0, 0, 180), ln, w, col, 0, row == 1 and i % 2 == 0)
    pen.add(vm.moved(vm.torus(.165, .020, 22, 6), tr(0, .12, 0) @ vm.scl(1, 1, .78)), LEAD)
    # A rose window over the heart.
    t = s.on("torso")
    m = tr(0, .47, .125) @ rot(-8, 0, 0)
    for i in range(6):
        t.add(vm.moved(vm.slab([(.016, .018), (.060, .048), (.030, .076), (-.010, .068)], .014, 0), m @ rot(0, 0, 60 * i)), STAIN[i % 5] + "b", flat=True)
    t.add(vm.moved(vm.torus(.082, .010, 24, 6), m @ rot(90, 0, 0)), LEAD)
    t.add(vm.moved(k.crystal(.03, .018, 6), m), "FFE2F4g")
    s.light("torso", (0, .30, -.125), .12)
    # The crown.
    q = s.on("_crown", like="head")
    for i, (a, ln) in enumerate(((180, .10), (-130, .12), (130, .12), (-84, .16), (84, .16), (-42, .19), (42, .19), (0, .21))):
        r = math.radians(a)
        m = tr(.125 * math.sin(r), .125, .135 * math.cos(r) - .012) @ rot(0, a, 0) @ rot(16, 0, 0)
        leaded(q, m, ln, .030, [STAIN[i % 7], STAIN[(i + 3) % 7]] if ln > .13 else [STAIN[i % 7]])
    q.add(vm.moved(vm.torus(.130, .014, 22, 6), tr(0, .135, -.012) @ vm.scl(1, 1, 1.05)), LEAD)
