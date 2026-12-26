"""Zerus, Mage / Assassin (Drifters): a lean skimmer pilot full of violet dust.

Made by Opus 5.6 (Dec 2026). Both forms share the pilot: a sun-worn khaki
pressure suit with rust patches and gathered folds, a leather flight cap,
wide goggles, a scoop-intake mask with a bladed fan, a rust scarf that
streams from its own pivot, a harness of dust canisters and an intake pack.
Shroud Form wraps him in torn veils of glowing haze (coat, sleeves, hood and
leg wisps). Condensed Form grows black glass armor over him, cut in facets
with violet light in the cracks, and a long glass blade along each forearm;
every plate is bound to its own node, so it still shatters on death.
"""

import math

import numpy as np
import vm
from vm import Vector, lerp, rot, smoothstep, tr
from voyagers import o6kit as k

SUIT = "hull+ink"
STRAP = "trim+ink"
RUST = "paint2+ink"
LEATHER = "rgb:5B4030+ink"
METAL = "rgb:8E8A84+metal+ink"
BRASS = "rgb:B98F4C+metal"
DARK = "rgb:17131C"
HAZE, SOFT, SEAM = "var:_haze_mat", "var:_haze_soft", "var:_seam_mat"
PLATE, CRACK, GLASS = "rgb:2B2338+metal+ink", "var:_crack_mat", "var:_blade_mat"

BODY = k.Skin([(.70, .100, .080), (.665, .150, .098), (.60, .180, .112), (.50, .176, .116), (.38, .156, .106), (.27, .143, .098), (.17, .146, .100), (.04, .150, .102)], 2.5)


# ------------------------------------------------------------------ the pilot

def body(b, hips, torso):
    waist = vm.split(torso, hips, .11, .14)
    b.add(vm.loft([(-.10, .115, .080, 2.4), (-.02, .150, .102, 2.5), (.07, .150, .103, 2.5)], 20, cap0=.4, cap1=None), SUIT, hips, at="hips")
    b.add(BODY.mesh(24, cap0=.3), SUIT, waist, at="torso")
    # Side seams, chest zip, patches with stitches.
    for a in (88, -88):
        b.add(vm.tube([BODY.around(a, y, .002)[0] for y in (.60, .48, .36, .27)], .005, 4), STRAP, torso, at="torso")
    b.add(vm.tube([BODY.around(6, y, .002)[0] for y in (.66, .52, .40, .27)], .0055, 4), BRASS, torso, at="torso")
    for deg, y, w, h, tilt in ((-32, .355, .085, .075, -8), (152, .52, .115, .100, 7), (-150, .33, .090, .085, -10)):
        p, n = BODY.around(deg, y, .003)
        m = k.place(p, n) @ rot(z=tilt)
        b.add(k.block(w, h, .012, .003), RUST, torso, at="torso", local=m, flat=True)
        for i in range(3):
            for s in (-1, 1):
                b.add(k.bar(.020, .005, .008), DARK, torso, at="torso", local=m @ tr(s * w * .5, (i - 1) * h * .32, .004))
    # Harness: a strap over each shoulder meeting at a round buckle, canisters.
    for s in (-1, 1):
        for back in (0, 1):
            pts, nrm = [], []
            for i in range(7):
                t = i / 6
                q, n = BODY.on(s * lerp(.115, .0 if not back else -.02, t ** 1.2), lerp(.678, .43 if not back else .30, t), .010, bool(back))
                pts.append(q); nrm.append(n)
            b.add(vm.ribbon(pts, nrm, .036, .012), STRAP, torso, at="torso")
    p, n = BODY.on(0, .425, .012)
    b.add(vm.cylinder(.034, .030, .020, 14, .005), BRASS, torso, at="torso", local=k.place(p, n) @ rot(x=90))
    b.add(vm.ellipsoid(.017, .017, .008, 10, 5), "core", torso, at="torso", local=k.place(p + n * .020, n), ao=False)
    # Belt: the team light all the way round, and three dust canisters.
    b.add(vm.band(.195, .232, .154, .106, 2.5, .018, 26), "team", waist, at="torso", ao=False)
    b.add(vm.band(.236, .250, .154, .106, 2.5, .022, 26), STRAP, waist, at="torso")
    b.add(k.block(.060, .058, .020, .006), METAL, waist, at="torso", local=tr(0, .214, .122), flat=True)
    for deg in (62, 88, 114):
        p, n = BODY.around(deg, .145, .034)
        m = k.place(p, n)
        b.add(vm.cylinder(.021, .021, .080, 10, .004), "tint", torso, at="torso", local=m @ tr(0, -.040, 0), ao=False)
        for y in (-.052, .030):
            b.add(vm.cylinder(.026, .026, .022, 10, .004), METAL, torso, at="torso", local=m @ tr(0, y, 0))
    p, n = BODY.around(-80, .120, .028)
    b.add(k.block(.085, .100, .046, .008), LEATHER, torso, at="torso", local=k.place(p, n), flat=True)
    b.add(k.block(.092, .034, .054, .006), STRAP, torso, at="torso", local=k.place(p + Vector((0, .038, 0)), n), flat=True)
    # Intake pack: a scoop with a bladed fan, feeding the mask hose.
    m = tr(0, .485, -.155)
    b.add(vm.rbox(.215, .255, .095, .30, 2), LEATHER, torso, at="torso", local=m)
    f = m @ tr(0, .020, -.046) @ rot(x=-90)
    b.add(vm.lathe([(.058, -.01), (.082, -.01), (.088, .016), (.078, .036), (.064, .030), (.058, .004)], 20, False, False), METAL, torso, at="torso", local=f)
    b.add(vm.cylinder(.062, .062, .008, 16), DARK, torso, at="torso", local=f)
    for i in range(6):
        b.add(k.bar(.012, .006, .056), METAL, torso, at="torso", local=f @ rot(y=60 * i) @ tr(0, .016, .030) @ rot(z=35))
    b.add(vm.ellipsoid(.014, .010, .014, 8, 5), CRACK, torso, at="torso", local=f @ tr(0, .020, 0), ao=False)
    b.add(k.block(.150, .022, .020, .004), SEAM, torso, at="torso", local=m @ tr(0, -.098, -.046), ao=False, flat=True)
    # Quilted collar the cap sits in.
    b.add(vm.torus(.092, .028, 18, 7, .95), SUIT, torso, at="torso", local=tr(0, .690, 0))
    # Glowing seams where the dust leaks: Shroud Form only (they snap in with it).
    s_t = b.bone("_s_roots[1]")
    for deg in (38, -38, 142, -142):
        b.add(vm.tube([BODY.around(deg, y, .004)[0] for y in (.62, .54, .44, .34, .26)], .0075, 5), SEAM, s_t, at="_s_roots[1]", ao=False)


def scarf(b, torso):
    """A rust scarf wound at the neck; its two tails hang from their own pivot."""
    b.add(k.sweep([(.118 * math.sin(a), .672 + .016 * math.cos(a) + .010 * math.sin(3 * a), .110 * math.cos(a)) for a in [2 * math.pi * i / 18 for i in range(18)]],
                  (0, 1, 0), k.ring_pts(.044, .026, 7), close=True), RUST, torso, at="torso")
    b.add(vm.ellipsoid(.040, .036, .030, 10, 7), RUST, torso, at="torso", local=tr(-.085, .660, -.100))
    s = b.bone("_scarf")
    base = b.mat("_scarf").inverted() @ b.mat("torso")
    for x0, ln, ph in ((-.092, .56, 0), (-.060, .43, 1.4)):
        g = []
        for i in range(5):
            u = i / 4 - .5
            col = []
            for j in range(9):
                t = j / 8
                w = .070 + .055 * t
                q = Vector((x0 + u * w - .10 * t + .012 * math.sin(t * 7 + ph), .655 - ln * t ** 1.15 + (.03 * (i % 2) if j == 8 else 0),
                            -.112 - .20 * t ** .8 - .022 * math.sin(u * 7 + t * 5 + ph)))
                col.append(tuple(base @ q))
            g.append(col)
        out, back = k.shell(g, .009)
        b.add(vm.merge(out, back), RUST, s, at="_scarf")


def leg(b, name, side):
    t = b.bone(name)
    rings = []
    for y, r in ((.05, .070), (-.06, .080), (-.20, .074), (-.32, .066), (-.40, .062), (-.435, .068), (-.47, .060), (-.505, .067), (-.545, .062), (-.585, .068), (-.62, .062)):
        rings.append((y, r, r * 1.06, 2.2))
    b.add(vm.loft(rings, 14, cap0=.5, cap1=None), SUIT, t, at=name)
    k.boot(b, name, t, -.95, STRAP, sole="rgb:17131C+ink", w=.82, length=.90, top=.36, shaft=.92, toe=LEATHER)
    b.add(vm.band(-.600, -.565, .069, .074, 2.2, .014, 14), LEATHER, t, at=name)
    for y in (-.655, -.735, -.815):
        b.add(vm.band(y - .010, y + .010, .057, .062, 2.2, .010, 12), LEATHER, t, at=name)
        b.add(k.block(.022, .026, .012, .003), BRASS, t, at=name, local=tr(.062 * side, y, .006) @ rot(y=90), flat=True)
    # Knee pad; a rust patch on the left thigh, a map pocket on the right.
    b.add(vm.ellipsoid(.048, .062, .026, 10, 7), LEATHER, t, at=name, local=tr(0, -.475, .058))
    sk = k.Skin([(-.06, .080, .085), (-.20, .074, .078), (-.32, .066, .070)], 2.2)
    if side > 0:
        out, _ = sk.sheet(-46, 40, [-.150, -.215, -.285], .004, .010, 6)
        b.add(out, RUST, t, at=name)
        for i in range(3):
            p, n = sk.around(-46, -.17 - i * .045, .006)
            b.add(k.bar(.022, .006, .008), DARK, t, at=name, local=k.place(p, n))
    else:
        p, n = sk.around(-62, -.205, .010)
        b.add(k.block(.080, .110, .026, .005), LEATHER, t, at=name, local=k.place(p, n), flat=True)
        b.add(k.block(.086, .036, .034, .004), STRAP, t, at=name, local=k.place(p + Vector((0, .040, 0)), n), flat=True)


def arm(b, name, side):
    t = b.bone(name)
    rings = []
    for y, r in ((.055, .044), (.03, .064), (-.03, .066), (-.12, .058), (-.20, .053), (-.235, .058), (-.265, .051), (-.295, .058), (-.33, .050), (-.40, .050), (-.47, .045)):
        rings.append((y, r, r, 2.1))
    b.add(vm.loft(rings, 13, cap0=.5, cap1=None), SUIT, t, at=name)
    b.add(vm.band(-.085, -.062, .066, .066, 2.1, .012, 13), STRAP, t, at=name)
    b.add(vm.loft([(-.415, .056, .056, 2.1), (-.455, .058, .058, 2.1), (-.53, .044, .046, 2.1), (-.585, .036, .042, 2.1)], 12, cap0=0, cap1=None), LEATHER, t, at=name)
    b.add(vm.band(-.545, -.525, .048, .050, 2.1, .010, 12), BRASS, t, at=name)
    b.add(k.open_hand(side, 1.15, 1.02), LEATHER, t, at=name, local=tr(0, -.565, 0))
    if side < 0:
        b.add(vm.band(-.215, -.135, .061, .061, 2.1, .008, 13), RUST, t, at=name)
    else:
        b.add(vm.cylinder(.030, .030, .014, 12, .004), BRASS, t, at=name, local=tr(.052, -.485, 0) @ rot(z=-90))
        b.add(vm.ellipsoid(.021, .005, .021, 10, 4), "core", t, at=name, local=tr(.066, -.485, 0) @ rot(z=-90), ao=False)


def head(b):
    h = b.bone("head")
    b.add(vm.cylinder(.056, .052, .12, 12), DARK, h, at="head", local=tr(0, -.20, -.008))
    # Leather flight cap: dome, center seam, flaps with a chin strap.
    b.add(vm.loft([(-.135, .070, .074, 2.1, 0, -.012), (-.10, .098, .100, 2.1, 0, -.010), (-.04, .116, .120, 2.1, 0, -.010), (.03, .124, .128, 2.1, 0, -.012), (.085, .110, .116, 2.1, 0, -.014),
                   (.122, .076, .082, 2.0, 0, -.016), (.138, .036, .040, 2.0, 0, -.016)], 22, cap0=.3, cap1=.4), LEATHER, h, at="head")
    seam = [(0, .146 * math.sin(a) + .002, .143 * math.cos(a) - .013) for a in [math.radians(x) for x in range(24, 200, 11)]]
    b.add(k.sweep(seam, (1, 0, 0), k.ring_pts(.013, .006, 6)), STRAP, h, at="head")
    for s in (-1, 1):
        e = tr(.119 * s, -.030, -.012) @ rot(z=-90 * s)
        b.add(vm.cylinder(.044, .038, .024, 14, .006), STRAP, h, at="head", local=e)
        b.add(vm.cylinder(.024, .020, .012, 10, .003), BRASS, h, at="head", local=e @ tr(0, .022, 0))
        # Fleece peeking out of the cap's edge.
        b.add(vm.tube([(.110 * s, .010, .040), (.104 * s, -.030, .052), (.090 * s, -.068, .054), (.066 * s, -.108, .044)], .013, 6), "rgb:D8C6A0+ink", h, at="head")
        # Goggles: two deep brass cups with lit violet lenses.
        g = tr(.050 * s, .022, .098) @ rot(y=17 * s) @ rot(x=90)
        b.add(vm.lathe([(.034, -.012), (.048, -.012), (.050, .010), (.044, .024), (.036, .022), (.034, .010)], 16, False, False), BRASS, h, at="head", local=g)
        b.add(vm.ellipsoid(.038, .013, .038, 14, 6), "tint", h, at="head", local=g @ tr(0, .010, 0), ao=False)
        b.add(k.bar(.006, .004, .026), "rgb:FFFFFF", h, at="head", local=g @ tr(-.012, .0225, -.010) @ rot(y=35), ao=False)
    b.add(k.bar(.026, .016, .016), STRAP, h, at="head", local=tr(0, .022, .118))
    b.add(vm.band(.010, .038, .125, .128, 2.1, .010, 20, cz=-.012), STRAP, h, at="head")
    # Scoop mask: a snout, a wide intake ring with fan blades, side filters.
    q = tr(0, -.062, .070) @ rot(x=90) @ rot(x=6)
    b.add(vm.loft([(-.02, .070, .060, 2.2), (.022, .064, .056, 2.2), (.050, .046, .046, 2.0), (.066, .046, .046, 2.0)], 16, cap0=None, cap1=None), STRAP, h, at="head", local=q)
    b.add(vm.lathe([(.040, .058), (.058, .060), (.066, .084), (.060, .100), (.048, .098), (.042, .080)], 20, False, False), METAL, h, at="head", local=q)
    b.add(vm.cylinder(.046, .046, .008, 16), DARK, h, at="head", local=q @ tr(0, .070, 0))
    b.add(vm.torus(.0485, .0055, 18, 5), CRACK, h, at="head", local=q @ tr(0, .094, 0), ao=False)
    for i in range(5):
        b.add(k.bar(.013, .005, .042), METAL, h, at="head", local=q @ rot(y=72 * i) @ tr(0, .085, .021) @ rot(z=32))
    b.add(vm.ellipsoid(.012, .010, .012, 8, 5), BRASS, h, at="head", local=q @ tr(0, .088, 0))
    for s in (-1, 1):
        f = tr(.068 * s, -.082, .092) @ rot(y=48 * s) @ rot(x=90)
        b.add(vm.cylinder(.030, .026, .030, 12, .005), METAL, h, at="head", local=f)
        b.add(vm.cylinder(.019, .019, .008, 10), DARK, h, at="head", local=f @ tr(0, .028, 0))
    b.add(vm.tube([(.080, -.095, .100), (.118, -.135, .070), (.130, -.190, -.01), (.108, -.215, -.085), (.075, -.235, -.13)], .0155, 7), STRAP, h, at="head")


# ------------------------------------------------------------------ Shroud Form

def veil(phis, ln, r0, r1, seed, cols=5, rows=9, taper=.35):
    """One torn strip of haze: round `phis` (degrees from the front), hanging
    `ln`, flaring from radius r0 to r1 and narrowing to a ragged end."""
    rng = np.random.default_rng(seed)
    mid, half = (phis[0] + phis[1]) / 2, (phis[1] - phis[0]) / 2
    cut = rng.uniform(.78, 1.0, cols)
    cut[cols // 2] = 1.0
    g = []
    for i in range(cols):
        u = 2 * i / (cols - 1) - 1
        col = []
        for j in range(rows):
            t = j / (rows - 1) * cut[i]
            a = math.radians(mid + half * u * (1 - (1 - taper) * t ** 1.6))
            r = lerp(r0, r1, t ** .85) + .020 * math.sin(4 * u + 6 * t + seed) * t
            col.append((math.sin(a) * r * 1.12, -ln * t, math.cos(a) * r * .92 + .07 - .10 * t))
        g.append(col)
    out, back = k.shell(g, .006)
    return vm.merge(out, back)


def shroud(b):
    c = b.bone("_coat")
    for i, (a0, a1, ln, r1) in enumerate(((62, 118, 1.06, .33), (108, 160, 1.26, .37), (152, 208, 1.38, .40), (200, 252, 1.24, .37), (242, 298, 1.04, .33))):
        b.add(veil((a0, a1), ln, .185, r1, 3 + i), HAZE, c, at="_coat", ao=False)
    for i, (a0, a1, ln, r1) in enumerate(((84, 138, 1.16, .43), (132, 182, 1.02, .46), (178, 228, 1.20, .46), (222, 276, .98, .43))):
        b.add(veil((a0, a1), ln, .200, r1, 13 + i), SOFT, c, at="_coat", ao=False)
    # Cowl on the shoulders.
    s_t = b.bone("_s_roots[1]")
    g = []
    for i in range(17):
        a = math.radians(lerp(35, 325, i / 16))
        g.append([(math.sin(a) * r * 1.25, y + .012 * math.sin(a * 5), math.cos(a) * r) for r, y in ((.118, .735), (.150, .700), (.178, .640), (.200, .560 + .03 * math.sin(a * 7)))])
    out, back = k.shell(g, .006)
    b.add(vm.merge(out, back), HAZE, s_t, at="_s_roots[1]", ao=False)
    # Hood: a loose half shell round the back of the cap, rising to a wisp.
    s_h = b.bone("_s_roots[2]")
    g = []
    for i in range(13):
        a = math.radians(lerp(62, 298, i / 12))
        bk = (1 - math.cos(a)) / 2
        g.append([(math.sin(a) * r, y, math.cos(a) * r - .012 - z * bk) for r, y, z in ((.150, -.15, .02), (.168, -.05, .02), (.170, .05, .03), (.140, .135, .05), (.075, .190, .09), (.02, .215, .15))])
    out, back = k.shell(g, .005)
    b.add(vm.merge(out, back), SOFT, s_h, at="_s_roots[2]", ao=False)
    # Sleeves: bells of haze torn at the hem; wisps round the legs.
    for i in (3, 4):
        s_a = b.bone("_s_roots[%d]" % i)
        for role, r0, r1, y0, y1, n in ((HAZE, .060, .125, -.27, -.60, 7), (SOFT, .066, .150, -.36, -.66, 5)):
            g = []
            for q in range(17):
                a = 2 * math.pi * q / 16
                tear = .035 * math.sin(n * a)
                g.append([(math.sin(a) * r, y + tear * t ** 2, math.cos(a) * r - .05 * t * t) for t, r, y in ((0, r0, y0), (.35, lerp(r0, r1, .3), lerp(y0, y1, .35)), (.7, lerp(r0, r1, .7), lerp(y0, y1, .7)), (1, r1, y1))])
            out, back = k.shell(g, .005)
            b.add(vm.merge(out, back), role, s_a, at="_s_roots[%d]" % i, ao=False)
    for i in (5, 6):
        s_l = b.bone("_s_roots[%d]" % i)
        for j in range(3):
            pts = []
            for q in range(9):
                t = q / 8
                a = j * 2.09 + t * 4.4 * (1 if i == 5 else -1)
                r = .095 - .035 * t
                pts.append((r * math.sin(a), -.22 - .78 * t, r * math.cos(a)))
            b.add(vm.tube(pts, .018, 5, [.006, .014, .020, .022, .021, .018, .014, .009, .003]), SOFT, s_l, at="_s_roots[%d]" % i, ao=False)


# ------------------------------------------------------------------ Condensed Form

def condensed(b):
    def plate(i, root, pts, w=.007):
        name = "_plates[%d]" % i
        m = b.mat(name).inverted() @ b.mat(root)
        b.add(k.shard(pts, w), PLATE, b.bone(name), at=name, local=m, flat=True)

    def glow(root, pts, r, taper=True):
        n = len(pts)
        b.add(vm.tube(pts, r, 5, [r * (1 if 0 < i < n - 1 or not taper else .35) for i in range(n)]), CRACK, b.bone(root), at=root, ao=False)
    T, H, P = "_c_roots[1]", "_c_roots[2]", "_c_roots[0]"
    # Chest: two raked plates, a keel under them, a back shell and a ruff.
    for i, s in ((0, 1), (1, -1)):
        o = [(.012 * s, .665), (.125 * s, .690), (.205 * s, .600), (.170 * s, .470), (.070 * s, .400), (.012 * s, .440)]
        plate(i, T, k.slate(o, .150, .095, (.085 * s, .575, .185)) + [(.215 * s, .600, .02), (.180 * s, .470, .02)])
    plate(2, T, k.slate([(-.115, .405), (.115, .405), (.085, .290), (0, .205), (-.085, .290)], .130, .085, (0, .335, .152)))
    plate(3, T, [(x * s, y, z) for s in (-1, 1) for x, y, z in ((.06, .72, -.10), (.185, .64, -.09), (.165, .42, -.095), (.06, .24, -.09), (.05, .66, -.165), (.11, .56, -.155), (.04, .34, -.140))] + [(0, .54, -.190)])
    plate(4, T, [(x * s, y, z) for s in (-1, 1) for x, y, z in ((.05, .66, -.085), (.16, .70, -.07), (.215, .84, -.12), (.10, .80, -.15), (.03, .73, -.16))] + [(0, .88, -.17)])
    glow(T, [(0, .68, .128), (.006, .60, .140), (-.006, .52, .138), (0, .43, .124)], .011)
    glow(T, [(-.15, .455, .106), (-.07, .400, .128), (0, .425, .128), (.07, .400, .128), (.15, .455, .106)], .010)
    glow(T, [(0, .70, -.150), (.02, .60, -.178), (-.015, .48, -.180), (.01, .34, -.150)], .011)
    for s in (-1, 1):
        glow(T, [(.02 * s, .60, -.176), (.09 * s, .53, -.160), (.15 * s, .55, -.128)], .008)
    # Helm: a wedge over the cap with a lit slit, and a swept crest.
    plate(5, H, [(x * s, y, z) for s in (-1, 1) for x, y, z in ((.05, -.055, .184), (.132, -.02, .098), (.150, .05, -.03), (.115, -.10, -.09), (.10, .145, .03), (.03, .125, .147), (.085, .10, -.135), (.10, -.12, .06))]
          + [(0, -.105, .162), (0, .165, .03)], .008)
    plate(6, H, [(0, .13, .135), (.034, .150, .03), (-.034, .150, .03), (.022, .16, -.10), (-.022, .16, -.10), (0, .275, -.18), (0, .215, .02), (0, .12, -.14)], .006)
    for s in (-1, 1):
        plate_pts = [(.018 * s, .012, .189), (.075 * s, .036, .158), (.130 * s, .058, .066)]
        glow(H, plate_pts, .012)
        glow(H, [(.030 * s, -.035, .188), (.038 * s, -.075, .176), (.030 * s, -.10, .157)], .007)
    # Arms: a hooked pauldron, a forearm guard, and the glass blade.
    for i, root, s, bl in ((7, "_c_roots[3]", 1, "_blade_l"), (9, "_c_roots[4]", -1, "_blade_r")):
        plate(i, root, [(-.045 * s, .085, .075), (-.045 * s, .085, -.075), (.075 * s, .075, .080), (.075 * s, .075, -.080), (.105 * s, -.055, .060), (.105 * s, -.055, -.060), (.055 * s, -.115, 0),
                        (.175 * s, .150, -.035), (.02 * s, .125, .0)])
        plate(i + 1, root, [(x * q, y, z) for q in (-1, 1) for x, y, z in ((.045, -.295, .060), (.045, -.295, -.060), (.068, -.375, .062), (.068, -.375, -.062), (.040, -.555, .045), (.040, -.555, -.045))]
              + [(.090 * s, -.385, 0), (0, -.375, .088), (0, -.30, .078)])
        glow(root, [(.050 * s, -.30, .066), (.030 * s, -.38, .086), (.046 * s, -.46, .066), (.030 * s, -.54, .058)], .008)
        glow(root, [(-.02 * s, .105, .072), (.05 * s, .02, .090), (.078 * s, -.05, .072)], .008)
        # The blade: a long leaf in the plane of the forearm, lit along its spine.
        q = b.bone(bl)
        edge = [(.030, .130), (.058, .040), (.066, -.120), (.050, -.300), (.0, -.500), (-.070, -.650), (-.062, -.460), (-.050, -.250), (-.052, -.060), (-.024, .070)]
        leaf = vm.slab([(z, y) for z, y in edge][::-1], .022, .009, 1)
        b.add(leaf, GLASS, q, at=bl, local=tr(.030 * s, 0, 0) @ rot(y=-90), flat=True)
        b.add(vm.tube([(.030 * s, y, z) for z, y in ((.012, .080), (.012, -.12), (-.002, -.32), (-.030, -.50), (-.062, -.62))], .009, 5, [.003, .009, .009, .007, .002]), CRACK, q, at=bl, ao=False)
        for z, y, r in ((.036, .02, .03), (.040, -.15, .034)):
            b.add(k.shard([(0, -.03, -r), (0, .05, -r), (.028 * s, .0, -r * .4), (.004 * s, .02, r * .8), (.0, -.05, r * .5)], .004), PLATE, q, at=bl, local=tr(.040 * s, y, z - .02), flat=True)
    # Hips and legs.
    plate(11, P, [(x * s, y, z) for s in (-1, 1) for x, y, z in ((.150, .075, .075), (.150, .075, -.085), (.195, -.03, .055), (.195, -.03, -.065), (.115, -.115, .070), (.115, -.115, -.080), (.05, .07, .125), (.05, .07, -.120))]
          + [(0, -.120, .115), (0, -.13, -.11)])
    glow(P, [(-.12, .02, .113), (-.04, -.03, .134), (.04, -.03, .134), (.12, .02, .113)], .009)
    for i, root, s in ((12, "_c_roots[5]", 1), (14, "_c_roots[6]", -1)):
        plate(i, root, [(x * q, y, z) for q in (-1, 1) for x, y, z in ((.040, -.475, .080), (.070, -.560, .070), (.066, -.560, -.02), (.055, -.72, .070), (.040, -.86, .085), (.050, -.86, .02))]
              + [(0, -.440, .125), (0, -.58, .130), (0, -.84, .110)])
        plate(i + 1, root, [(x * q, y, z) for q in (-1, 1) for x, y, z in ((.070, -.085, .070), (.088, -.13, .0), (.070, -.10, -.065), (.062, -.30, .070))] + [(0, -.110, .118), (0, -.375, .100), (.100 * s, -.17, .02)])
        glow(root, [(.028, -.50, .112), (.040, -.60, .098), (.022, -.70, .100), (.032, -.80, .092)], .008)


def build(b: vm.Build):
    hips, torso = b.bone("hips"), b.bone("torso")
    b.keep_part("_burst_mesh")
    b.keep_part("_bolt")
    for i in range(10):
        b.keep_part("_haze[%d]" % i)
    body(b, hips, torso)
    scarf(b, torso)
    leg(b, "leg_l", 1)
    leg(b, "leg_r", -1)
    arm(b, "arm_l", 1)
    arm(b, "arm_r", -1)
    head(b)
    shroud(b)
    condensed(b)
