"""Music Of The Spheres (Flagship): Maser.

Form 1 is the workshop: a canvas smock with pencils in its pocket, a plain
wooden tuning fork and a small brass metronome on the back. Form 2 is the first
chord: a velvet suit of the darkest blue with five silver staff lines running
round it, brass planets on short chains and a silver fork with four strings.
Form 3 is the whole sky: a suit of clear glass over the night, strings of light
from hand to shoulder, a golden harp for a fork, seven planets on three rings
and a cape of drawn sound waves.
"""

import math

import numpy as np
import vm
from skinkit import Skin
from vm import Vector, lerp, rot, scl, smoothstep, tr
from voyagers import maser as base
from voyagers import o6kit as k

from skins import _heroes as hero
from skins import _orbits as orb
from skins import _sea_life as sea

BRASS, BRASS_D, SILVER, SILVER_D, GOLD, GOLD_D = "C9993Fm", "7E5A26m", "D5D8E2m", "868B9Cm", "E0AE4Am", "9A6E2Am"
CANVAS, CANVAS_D, LINEN = "C9B48A", "9A835C", "E9DDC2"
VELVET, VELVET_HI, VELVET_D = "201C34", "433B66", "131020"
LINE, WIRE, GILT = "E4E7F0mn", "D9A94Amn", "EBC167mn"
SKY, GLOW, VIOLET = "231B3E", "FFE7A8", "B79CF0"
BODY = base.BODY

# What each planet of the last form is made of: size and bands.
WORLDS = [(.030, ["C7CAD6", "EDEFF5", "A7ABBA"]), (.040, ["E9C27A", "F6E2B0", "CF9A4A"]), (.034, ["8F78C8", "B9A5E6", "6E58A8"]), (.028, ["D88A5A", "EDB78A", "B06438"]),
          (.052, ["E3B663", "F4DDA2", "B98234", "EBCB86"]), (.044, ["CFC3EA", "F1ECFA", "A594D2"]), (.036, ["F1EAD6", "D9C9A2", "FFFFFF"])]


def grain(low, high, axis=2, size=70):
    a, b = sea.rgb(low), sea.rgb(high)
    return lambda co: sea.blend(a, b, .5 + .5 * math.sin(co[(axis + 1) % 3] * size + 3 * math.sin(co[axis] * 11) + co[(axis + 2) % 3] * size * .6))


def nap(co):
    """Velvet: light where it turns away, dark where it faces you."""
    return sea.blend(sea.rgb(VELVET_D), sea.rgb(VELVET_HI), .30 + .45 * smoothstep(-.02, .75, abs(co[0]) * 3.2) + .12 * math.sin(co[1] * 23))


NIGHT = hero.night("120D22", "2A2050", "4A2F74", "33254F", 4.0, 1.0)
DRESS = {
    1: {"hull": "B9A88A", "paint2": LINEN, "trim": "3A2C20", "accent": BRASS, "tint": BRASS, "A6AFB8": BRASS, 113: "7A5232", 114: "2A1C12", 116: "7A5232", 145: "8A5E38", 146: "8A5E38", 161: "8A5E38", 162: "8A5E38"},
    2: {"hull": nap, "paint2": VELVET, "trim": "15142A", "accent": SILVER, "tint": SILVER, "A6AFB8": SILVER, 0: "24234A", 145: "E9EAF2", 146: "E9EAF2", 161: "E9EAF2", 162: "E9EAF2", 113: "191830", 126: "191830", 114: SILVER_D, 127: SILVER_D},
    3: {"hull": lambda w: NIGHT(w), "paint2": SKY, "trim": "2A2146", "accent": GOLD, "tint": GOLD, "A6AFB8": GOLD, 0: lambda w: NIGHT(w), 145: "F4EEDF", 146: "F4EEDF", 161: "F4EEDF", 162: "F4EEDF", 113: lambda w: NIGHT(w), 126: lambda w: NIGHT(w), 114: GOLD_D, 127: GOLD_D},
}
DRESS[1].update({126: "7A5232", 127: "2A1C12", 129: "7A5232"})
DROP = ["cape", "pack", "fork", *range(22, 58), 109, 110, 111, 112, 115, 116, 117, 118, 122, 123, 124, 125, 128, 129, 130, 131, *range(135, 145), 147, *range(151, 161), 163]


def shine(pen, bm, color, local=None):
    """Paint with light in it and no outline: these parts are thin."""
    hero.bright(pen, bm, color, local, False, False)


def spots(pts):
    return [Vector(p) for p in pts]


# ------------------------------------------------------------------ what every form has

def light(s, f, waist):
    """The team's light: the chest, the belt, the shoulders and the boots."""
    metal, dark = {1: (BRASS, BRASS_D), 2: (SILVER, SILVER_D), 3: (GOLD, GOLD_D)}[f]
    p = s.on("torso")
    out = {1: .040, 2: .026, 3: .034}[f]
    q, n = BODY.around(0, .530, out)
    m = k.place(q, n) @ rot(x=90)
    p.add(vm.lathe([(.060, -.030), (.064, .008), (.052, .018), (.042, .012)], 18, cap1=False), metal, m)
    p.add(vm.lathe([(.044, .004), (.036, .016), (.018, .022), (.001, .023)], 16), "team", m)
    w = s.on("torso", waist)
    grow = {1: .032, 2: .012, 3: .012}[f]
    w.add(vm.band(.150, .196, .148 + grow, .111 + grow, 2.4, .018, 20), {1: "5A3B22", 2: VELVET_D, 3: "2A2146"}[f])
    for q in (-1, 1):
        for a0, a1 in ((16, 74), (100, 168)):
            w.add(vm.tube([BODY.around(q * a, .173, .022 + grow)[0] for a in np.linspace(a0, a1, 6)], .013, 6), "team")
    m = k.place(*BODY.around(0, .173, .018 + grow))
    w.add(vm.moved(vm.torus(.026, .007, 14, 5), rot(x=90)), metal, m)
    for n, q in (("l", 1), ("r", -1)):
        up = s.on("_up_" + n)
        lift = {1: .0, 2: .006, 3: .010}[f]
        line = [Vector((math.sin(a) * (.080 + lift) * q + .004 * q, .022 + .012 * math.cos(a), math.cos(a) * (.082 + lift))) for a in np.linspace(.35, 2.75, 8)]
        up.add(vm.tube(line, .011, 6, [.004] + [.0115] * 6 + [.004]), "team")
        leg = s.on("leg_" + n)
        leg.add(vm.torus(.071, .009, 16, 5), metal, tr(0, -.588, 0) @ scl(1, 1, 1.04))
        leg.add(vm.torus(.068, .0065, 16, 4), "team", tr(0, -.607, 0) @ scl(1, 1, 1.04))


def metronome(s, f):
    """On the back in every form: a case with a swinging arm."""
    p, a = s.on("torso"), s.on("_needle")
    case, metal, dark = {1: ("8A5E38", BRASS, "F0E3C4"), 2: ("24234A", SILVER, VELVET_D), 3: ("3A2D66", GOLD, "1A1430")}[f]
    at = tr(0, .600, -.215)
    g = [(-.045, .078, .052), (-.030, .070, .046), (.130, .044, .032), (.160, .036, .028)]
    p.add(vm.loft([(y, x, z, 5.0) for y, x, z in g], 12, cap0=.2, cap1=.2), BRASS if f == 1 else case, at)
    p.add(vm.lathe([(.030, .158), (.024, .178), (.008, .190), (.011, .200), (.0, .208)], 12), metal, at @ scl(1, 1, .8))
    p.add(k.block(.172, .022, .118, .006), "6A4426" if f == 1 else metal, at @ tr(0, -.056, 0), flat=True)
    # The dial behind the arm, with the team's light on each side of it.
    dial = [(-.052, -.028), (.052, -.028), (.030, .126), (-.030, .126)]
    p.add(k.plate(dial, .010, .003), dark, at @ tr(0, 0, -.045) @ rot(x=-7), flat=True)
    for q in (-1, 1):
        line = [(q * .064, -.030, -.040), (q * .056, .050, -.034), (q * .041, .135, -.024)]
        p.add(vm.tube(spots(line), .010, 6, [.004, .011, .004]), "team", at)
    for i in range(4):
        p.add(k.bar(.030 - .004 * i, .004, .004), metal, at @ tr(0, .0 + .028 * i, -.053 + .0035 * i))
    a.add(vm.tube(spots([(0, -.055, 0), (0, .04, .0), (0, .175, .012)]), .006, 6, [.007, .0055, .004]), metal)
    a.add(k.block(.034, .030, .016, .005, (.75, 1)) if f < 3 else vm.ellipsoid(.024, .024, .016, 12, 6), metal if f < 3 else GLOW + "g", tr(0, .085, .002), flat=f < 3)
    a.add(vm.ellipsoid(.012, .012, .009, 8, 5), dark if f > 1 else BRASS_D, tr(0, -.055, 0))


def cape(s, f, stops, sheet, paint, trim, length, wide):
    """A sheet over _cape and _cape_low; `sheet` bends it, `paint` colors it."""
    b = s.b
    torso, hi, lo = b.bone("torso"), b.bone("_cape"), b.bone("_cape_low")
    top = Vector((0, .560, -.118))

    def rule(co):
        t, u = smoothstep(.53, .46, co[1]), smoothstep(.32, .18, co[1])
        return {i: v for i, v in ((torso, 1 - t), (hi, t * (1 - u)), (lo, t * u)) if v > .001}
    pen = s.on("torso", rule)
    us, ts = np.linspace(-1, 1, 15), np.linspace(0, 1, 9)

    def at(x, t):
        half = lerp(.120, wide, t ** .75)
        back = -.150 * smoothstep(.02, .22, t) - .070 * t
        return top + Vector((x * half, -length * t + sheet(x, t), back + .060 * x * x * (1 - .4 * t) - .018 * math.cos(x * math.pi * 3) * t))
    out, low = k.shell([[at(x, t) for t in ts] for x in us], .010)
    if paint is not None:
        pen.add(out, stops[1])
        pen.add(low, paint)
    else:
        pen.add(out, stops[0])
    if trim:
        pen.add(vm.tube([at(x, 1) for x in us], .009, 5), trim)
        for q in (-1, 1):
            pen.add(vm.tube([at(q, t) for t in ts], .008, 5), trim)
    pen.add(vm.ribbon([at(x, .80) + Vector((0, 0, -.019)) for x in np.linspace(-.85, .85, 13)], [(0, .15, -1)] * 13, .026, .010), "team")
    return pen, at


def rings(s, f):
    """The orbits round the chest."""
    metal = {1: BRASS, 2: SILVER, 3: GOLD}[f]
    radii = (.345, .440, .535)
    fill = {1: [(1,)], 2: [(4,), (2,)], 3: [(0, 3), (1, 2), (4, 5, 6)]}[f]
    for i, worlds in enumerate(fill):
        p = s.on("_orbit[%d]" % i)
        r = radii[i]
        p.add(vm.torus(r, .0060, 40, 4), GLOW + "g" if f == 3 else LINE if f == 2 else WIRE)
        for j, w in enumerate(worlds):
            a = 2 * math.pi * j / len(worlds) + .9 * i
            size, kind = WORLDS[w]
            size *= {1: .85, 2: .95, 3: 1.0}[f]
            at = tr(math.cos(a) * r, 0, math.sin(a) * r)
            if f == 3:
                bm, tone = orb.world(size, kind, 1.0 + w, 12, 7)
                shine(p, bm, tone, at)
                if w == 5:
                    p.add(vm.moved(vm.torus(size * 1.6, size * .22, 20, 4), scl(1, .3, 1)), GLOW, at @ rot(x=22, z=12))
                if w == 4:
                    p.add(vm.ellipsoid(.013, .013, .013, 8, 5), "FFFFFFb", at @ tr(size * 1.5, .02, 0))
            else:
                p.add(vm.ellipsoid(size, size, size, 12, 8), BRASS if f == 2 else "B5793F", at)
                p.add(vm.torus(size * 1.04, .0050, 16, 4), LINE if f == 2 else WIRE, at @ rot(x=25))


def strings(s, f):
    for i in range(1 if f == 1 else 4):
        p = s.on("_strings[%d]" % i)
        ln = {1: .52, 2: .60, 3: .58}[f]
        r = .0085 if f == 1 else .0075
        p.add(vm.tube(spots([(0, 0, 0), (0, 0, ln * .5), (0, 0, ln)]), r, 6), "var:_rod_mat")


def grips(p, color, metal):
    for at, lean, l in ((Vector((0, -.105, -.10)), .24, .135), (Vector((0, -.10, .30)), -.06, .130)):
        m = tr(*at) @ rot(x=math.degrees(lean))
        p.add(vm.cylinder(.0195, .0195, l, 10, .005), color, m @ tr(0, -l / 2, 0))
        p.add(vm.cylinder(.0235, .0225, .014, 10, .003), metal, m @ tr(0, -l / 2 - .004, 0))


def prongs(p, rows, radii, color, segs=9, flat=None):
    for side in (-1, 1):
        way = sea.smooth([Vector((0, y * side, z)) for z, y in rows], 2)
        r = [float(np.interp(i / (len(way) - 1), np.linspace(0, 1, len(radii)), radii)) for i in range(len(way))]
        p.add(vm.tube(way, r[0], segs, r), color)


def collars(s, color, r, y=.104, bead=None):
    for i in range(3):
        c = s.on("_collars[%d]" % i)
        for side in (-1, 1):
            c.add(vm.torus(r, .0095, 14, 5), color, tr(0, y * side, 0) @ rot(x=90))
            if bead:
                c.add(vm.ellipsoid(.013, .013, .013, 8, 5), bead, tr(0, (y + r + .010) * side, 0))


# ------------------------------------------------------------------ form 1

def workshop(s, waist):
    p, w = s.on("torso"), s.on("torso", waist)
    # The smock: one flared sheet round the body, open at the neck.
    skirt = vm.split(s.b.bone("torso"), s.b.bone("hips"), .10, .30)
    c = s.on("torso", skirt)
    rows = [(.655, .112, .092), (.625, .172, .118), (.55, .196, .140), (.44, .190, .140), (.30, .176, .134), (.19, .178, .136), (.05, .208, .160), (-.06, .232, .182), (-.13, .244, .194)]
    fold = lambda a, y: .010 * math.sin(a * 9) * smoothstep(.45, -.13, y)
    g = [[Vector((math.sin(a) * (x + fold(a, y)), y, math.cos(a) * (z + fold(a, y)))) for y, x, z in rows] for a in np.linspace(math.radians(3), math.radians(357), 33)]
    weave = lambda co: sea.blend(sea.rgb(CANVAS), sea.rgb(CANVAS_D), .35 * smoothstep(.35, 1, math.sin(co[0] * 31 + co[1] * 17) * math.sin(co[1] * 27 - co[2] * 21)) + .25 * smoothstep(.05, -.12, co[1]))
    out, low = k.shell(g, .010)
    c.add(low, CANVAS_D)
    c.add(out, weave)
    for y, x, z in (rows[-1],):
        c.add(vm.tube([Vector((math.sin(a) * (x + fold(a, y)), y, math.cos(a) * (z + fold(a, y)))) for a in np.linspace(math.radians(3), math.radians(357), 33)], .010, 5), CANVAS_D)
    # Collar, buttons, two pockets, the pencils.
    for q in (-1, 1):
        p.add(k.shard([Vector((.012 * q, .655, .108)), Vector((.105 * q, .672, .062)), Vector((.105 * q, .610, .118)), Vector((.030 * q, .575, .146)), Vector((.012 * q, .655, .122)), Vector((.105 * q, .610, .130))], .004), LINEN, flat=True)
        c.add(k.block(.110, .100, .016, .005), CANVAS_D, k.place(Vector((.140 * q, .030, .150)), Vector((.62 * q, .16, .80))), flat=True)
    for y in (.455, .385, .315, .245):
        p.add(vm.ellipsoid(.012, .012, .008, 9, 4), BRASS, tr(0, y, .149))
    m = k.place(Vector((.105, .430, .132)), Vector((.42, .06, 1)))
    p.add(k.block(.100, .085, .018, .005), CANVAS_D, m, flat=True)
    for i, tone in enumerate(("E3A83A", "B0563A", "5C7F78", "E9DDC2")):
        at = m @ tr(-.034 + .023 * i, .050 + .008 * (i % 2), .002) @ rot(z=5 - 4 * i)
        p.add(vm.cylinder(.0085, .0085, .085, 6), tone, at @ tr(0, -.040, 0))
        p.add(vm.lathe([(.0085, .045), (.0030, .064), (.0, .070)], 6), "E8CFA2", at)
        p.add(vm.lathe([(.0032, .063), (.0, .072)], 5), "2A2018", at)
    # A folded rule and a small file in the other pocket, a cloth over the belt.
    p.add(k.block(.024, .120, .012, .003), "D9B45A", k.place(Vector((-.150, .075, .160)), Vector((-.62, .16, .80))) @ rot(z=7), flat=True)
    # Rolled sleeves.
    for n, q in (("l", 1), ("r", -1)):
        up = s.on("_up_" + n)
        up.add(vm.loft([(.095, .040, .044, 2), (.072, .078, .080, 2), (.020, .092, .090, 2), (-.060, .080, .080, 2), (-.200, .068, .070, 2), (-.248, .064, .066, 2)], 14, cap0=.4, cap1=None), weave)
        up.add(vm.torus(.064, .013, 14, 5), LINEN, tr(0, -.250, 0))
        fo = s.on("_fore_" + n, like="_up_" + n)
        fo.add(vm.loft([(-.470, .044, .044, 2), (-.480, .052, .052, 2), (-.545, .046, .047, 2)], 12, cap0=.2, cap1=.1), "7A5232")
        leg = s.on("leg_" + n)
        leg.add(vm.ellipsoid(.052, .066, .030, 12, 7), "7A5232", tr(0, -.470, .046))
    # A pencil behind the ear cup, a maker's glass pushed up on the brow.
    h = s.on("head")
    m = tr(.150, .205, -.02) @ rot(x=-72, z=-6)
    h.add(vm.cylinder(.0095, .0095, .16, 6), "E3A83A", m @ tr(0, -.07, 0))
    h.add(vm.lathe([(.0095, .09), (.0035, .112), (.0, .118)], 6), "E8CFA2", m)
    h.add(vm.tube([Vector((math.sin(a) * .137, .255 + .012 * math.cos(a), math.cos(a) * .128 - .004)) for a in np.linspace(0, 2 * math.pi, 21)], .010, 5), "5A3B22")
    m = k.place(Vector((.048, .272, .124)), Vector((.25, .55, 1))) @ rot(x=90)
    h.add(vm.lathe([(.034, -.012), (.036, .014), (.040, .030), (.030, .032), (.026, .016)], 16, cap1=False), BRASS, m)
    h.add(vm.lathe([(.029, .014), (.016, .024), (.0, .027)], 14), "EAF3EA", m)
    # The cape of this form: a canvas tool roll that hangs from the shoulders.
    weave2 = grain("B79F72", "C9B48A", 1, 60)
    pen, at = cape(s, 1, (CANVAS, CANVAS_D), lambda x, t: 0, weave2, "5A3B22", .52, .205)
    for x in (-.66, -.22, .22, .66):
        for t0, t1, tone in ((.34, .60, "8A5E38"),):
            a, b_ = at(x, t0) + Vector((0, 0, -.024)), at(x, t1) + Vector((0, 0, -.024))
            pen.add(vm.tube([a, a.lerp(b_, .5), b_], .012, 6, [.010, .013, .011]), tone)
            pen.add(vm.tube([b_, b_ + Vector((0, -.055, 0))], .007, 6, [.007, .009]), BRASS)
    pen.add(vm.ribbon([at(x, .50) + Vector((0, 0, -.036)) for x in np.linspace(-.9, .9, 11)], [(0, 0, -1)] * 11, .028, .008), "5A3B22")
    # The fork: one piece of pale maple, planed and waxed.
    f = s.on("_fork")
    maple = grain("B5793F", "DDAE72", 2, 95)
    secs = [(-.385, .038, .080, -.030), (-.330, .040, .070, -.022), (-.200, .046, .052, -.006), (-.060, .056, .080, 0), (.100, .056, .080, 0), (.240, .052, .070, 0), (.330, .056, .100, 0), (.365, .050, .110, 0)]
    f.add(k.sweep([(0, y, z) for z, _, _, y in secs], (1, 0, 0), [k.chamfered(x, y, .014) for _, x, y, _ in secs]), maple, flat=True)
    prongs(f, [(.335, .030), (.375, .075), (.440, .100), (.60, .106), (.86, .104), (1.12, .102)], [.028, .029, .027, .0245, .0225, .0200], maple)
    for side in (-1, 1):
        f.add(vm.ellipsoid(.026, .026, .030, 12, 7), BRASS, tr(0, .102 * side, 1.128))
        f.add(vm.tube([Vector((.030 * side, -.004, z)) for z in np.linspace(-.17, .06, 6)], .012, 6, [.004] + [.013] * 4 + [.004]), "team")
        for z in (.29, .155):
            f.add(vm.ellipsoid(.008, .008, .006, 7, 4), BRASS, tr(.027 * side, 0, z))
    f.add(vm.lathe([(.030, .392), (.034, .402), (.020, .428), (.0, .432)], 12), BRASS, tr(0, .045, .0) @ rot(x=90) @ scl(.6, 1, .6))
    f.add(vm.tube(spots([(0, .092, .93), (0, .066, .945), (0, .044, .945)]), .010, 6, [.012, .010, .008]), BRASS)
    grips(f, "5A3B22", BRASS)
    collars(s, BRASS, .0300)


# ------------------------------------------------------------------ form 2

def staff(pen, at, a0, a1, y0, y1, gap=.0165, n=26, r=.0048, beads=()):
    """Five silver lines that run round a body side by side; at(angle, height) is its surface."""
    for i in range(5):
        pen.add(vm.tube([at(lerp(a0, a1, t), lerp(y0, y1, t) + (i - 2) * gap + .010 * math.sin(t * 9)) for t in np.linspace(0, 1, n)], r, 3), LINE)
    for t, line in beads:
        q = at(lerp(a0, a1, t), lerp(y0, y1, t) + (line - 2) * gap * .5 * 2 + .010 * math.sin(t * 9))
        pen.add(vm.ellipsoid(.0115, .0100, .0095, 8, 5), BRASS, tr(*q))


def chord(s, waist):
    p, w = s.on("torso"), s.on("torso", waist)
    ring = lambda lift: (lambda a, y: BODY.around(a, y, lift)[0])
    # The jacket: a fitted shell with a deep collar and silver-edged lapels.
    skirt = vm.split(s.b.bone("torso"), s.b.bone("hips"), .10, .30)
    c = s.on("torso", skirt)
    ys = [.665, .625, .55, .46, .36, .27, .20, .10, .00, -.07]
    out = [.006, .008, .012, .012, .012, .013, .014, .022, .036, .046]
    g = [[BODY.around(a, max(y, -.01), l)[0] + Vector((0, min(0, y + .01) - (.10 * smoothstep(110, 180, abs(a - 180 + 180) if a < 180 else 360 - a) if y < .02 else 0), 0)) for y, l in zip(ys, out)] for a in np.linspace(9, 351, 31)]
    o, low = k.shell(g, .010)
    c.add(low, "4A4478")
    c.add(o, nap)
    edge = [r[-1] for r in g]
    c.add(vm.tube(edge, .0065, 5), SILVER)
    for i in (0, -1):
        c.add(vm.tube(g[i], .0065, 5), SILVER)
    for q in (-1, 1):
        lap = [BODY.around(q * a, y, .026)[0] for a, y in ((14, .400), (30, .640), (52, .655), (58, .590), (44, .565))]
        back = [v - (v - Vector((0, v.y, 0))).normalized() * .012 for v in lap]
        p.add(k.shard(lap + back, .004), "2C2A54", flat=True)
        p.add(vm.tube([lap[0], lap[4], lap[3], lap[2]], .0050, 4), SILVER)
        for y in (.340, .285):
            p.add(vm.ellipsoid(.011, .011, .009, 9, 5), SILVER, tr(*BODY.around(q * 17, y, .028)[0]))
    # White shirt front, a high collar.
    p.add(k.shell([[BODY.around(a, y, .008)[0] for y in (.655, .57, .48, .39)] for a in (-15, -7, 0, 7, 15)], .006)[0], "EEEFF6")
    p.add(vm.lathe([(.104, .640), (.118, .668), (.124, .712), (.112, .716), (.098, .690)], 24, False, False), VELVET, scl(1, 1, .92))
    p.add(vm.torus(.120, .0050, 24, 4), SILVER, tr(0, .714, 0) @ scl(1, 1, .92))
    # The staff, round the chest and round each leg.
    staff(p, ring(.036), 24, 200, .580, .330, beads=((.10, 1), (.21, 3), (.33, 0), (.60, 2), (.72, 4), (.84, 1)))
    for n, q in (("l", 1), ("r", -1)):
        up = s.on("_up_" + n)
        up.add(vm.loft([(.100, .034, .038, 2), (.080, .074, .076, 2), (.026, .090, .088, 2), (-.050, .074, .074, 2), (-.200, .060, .061, 2), (-.262, .056, .057, 2)], 14, cap0=.4, cap1=None), nap)
        fo = s.on("_fore_" + n, like="_up_" + n)
        fo.add(vm.loft([(-.335, .050, .051, 2), (-.480, .050, .051, 2), (-.545, .056, .056, 2), (-.556, .050, .050, 2)], 14, cap0=None, cap1=.1), nap)
        fo.add(vm.torus(.0575, .0060, 14, 4), SILVER, tr(0, -.545, 0))
        fo.add(vm.torus(.0400, .0100, 14, 5), "EEEFF6", tr(0, -.562, 0))
        # Epaulette and the brass planets on their chains.
        up.add(vm.lathe([(.090, .032), (.094, .044), (.060, .074), (.0, .084)], 16), VELVET_HI, tr(.004 * q, .012, 0))
        up.add(vm.torus(.092, .0060, 18, 4), SILVER, tr(.004 * q, .050, 0))
        for i, (a, drop, r) in enumerate(((55, .085, .024), (95, .125, .031), (135, .075, .020))):
            x, z = math.sin(math.radians(a)) * .098 * q, math.cos(math.radians(a)) * .098
            up.add(vm.tube(spots([(x, .050, z), (x * 1.10, .050 - drop * .5, z * 1.10), (x * 1.12, .050 - drop, z * 1.12)]), .0040, 4), LINE)
            up.add(vm.ellipsoid(r, r, r, 11, 7), BRASS, tr(x * 1.14, .050 - drop - r, z * 1.14))
            if i == 1:
                up.add(vm.moved(vm.torus(r * 1.5, .0050, 16, 4), scl(1, .4, 1)), SILVER, tr(x * 1.14, .050 - drop - r, z * 1.14) @ rot(x=20, z=14))
        leg = s.on("leg_" + n)
        leg.add(vm.tube([k.Skin([(-.05, .082, .092), (-.18, .078, .086), (-.30, .068, .074), (-.40, .059, .064)], 2.2).around(q * 88, y, .003)[0] for y in (-.10, -.20, -.30, -.39)], .0065, 5), LINE)
        thigh = k.Skin([(-.05, .082, .092), (-.18, .078, .086), (-.30, .068, .074), (-.40, .059, .064)], 2.2)
        staff(leg, lambda a, y, q=q: thigh.around(q * a, y, .004)[0], -80, 200, -.16, -.31, .0130, 18, .0040, ((.12, 1), (.34, 3), (.55, 0)))
        leg.add(vm.ellipsoid(.050, .064, .028, 12, 7), VELVET_HI, tr(0, -.470, .046))
    # The helmet: a silver frame to the slit and one thin tilted ring.
    helm(s, SILVER, SILVER_D)
    h = s.on("head")
    h.add(vm.torus(.205, .0065, 40, 4), LINE, tr(0, .150, 0) @ rot(x=18, z=-20))
    for a, r in ((40, .016), (205, .022)):
        h.add(vm.ellipsoid(r, r, r, 10, 7), BRASS, tr(0, .150, 0) @ rot(x=18, z=-20) @ tr(math.cos(math.radians(a)) * .205, 0, math.sin(math.radians(a)) * .205))
    pen, at = cape(s, 2, ("4A4478", "4A4478"), lambda x, t: -.05 * t * (1 - abs(x)), nap, SILVER, .66, .225)
    # The staff again, right across the cape: what everyone behind them sees.
    score = lambda x, i: at(x, .36 + .045 * i + .055 * math.sin(x * 2.6)) + Vector((0, 0, -.018))
    for i in range(5):
        pen.add(vm.tube([score(x, i) for x in np.linspace(-.96, .96, 15)], .0052, 3), LINE)
    for x, i in ((-.72, 1), (-.42, 3), (-.10, 0), (.20, 2), (.48, 4), (.76, 1)):
        pen.add(vm.ellipsoid(.017, .015, .010, 8, 5), BRASS, tr(*(score(x, i) + Vector((0, 0, -.004)))))
    # The fork in silver, round and slim, with a bridge for its strings.
    f = s.on("_fork")
    f.add(vm.lathe([(.0, -.395), (.030, -.385), (.038, -.360), (.022, -.320), (.018, -.240), (.026, -.190), (.040, -.150), (.044, -.040), (.040, .080), (.026, .130), (.022, .250), (.034, .300), (.044, .330), (.036, .375), (.0, .385)], 16, True, False), SILVER, rot(x=90) @ scl(1, 1, 1.25))
    for z, r in ((-.150, .042), (.080, .042), (.300, .037)):
        f.add(vm.torus(r, .0075, 16, 5), SILVER_D, tr(0, 0, z) @ rot(x=90) @ scl(1, 1, 1.25))
    prongs(f, [(.325, .012), (.370, .062), (.430, .098), (.60, .110), (.86, .108), (1.06, .100), (1.13, .108), (1.160, .130)], [.024, .026, .024, .021, .019, .017, .015, .008], SILVER)
    for side in (-1, 1):
        f.add(vm.ellipsoid(.020, .020, .020, 10, 7), BRASS, tr(0, .134 * side, 1.164))
        f.add(vm.tube([Vector((.043 * side, 0, z)) for z in np.linspace(-.13, .06, 6)], .011, 6, [.004] + [.012] * 4 + [.004]), "team")
    bridge(f, SILVER, SILVER_D, BRASS, 1.022)
    grips(f, VELVET_D, SILVER)
    collars(s, SILVER_D, .0275, .1085)


def bridge(f, metal, dark, peg, z):
    for at in (.414, z):
        f.add(k.block(.022, .200 if at > .5 else .150, .020, .005), metal, tr(0, 0, at), flat=True)
    for i in range(4):
        y = .045 - .030 * i
        for q in (-1, 1):
            f.add(vm.cylinder(.0065, .0080, .026, 7), peg, tr(.010 * q, y, z + .002) @ rot(z=-90 * q))
        f.add(vm.torus(.0090, .0035, 8, 4), dark, tr(0, y, .428) @ rot(x=90))


def helm(s, metal, dark):
    """The slit's frame and the seam over the crown, without the headset."""
    h = s.on("head")
    lens = lambda p: max(.10, 1 - abs((p - 2) / 42) ** 2.6)
    ps = base.spread(-40, 44, 12)
    rim = [base.dome(21 * lens(p), p, .008)[0] for p in ps] + [base.dome(-21 * lens(p), p, .008)[0] for p in reversed(ps)]
    h.add(k.sweep(rim, (0, 0, 1), k.ring_pts(.0095, .0095, 6), close=True), metal)
    for q in (-1, 1):
        e = tr(.128 * q, .140, -.008) @ rot(z=-90 * q)
        h.add(vm.cylinder(.040, .034, .022, 16, .005), dark, e)
        h.add(vm.cylinder(.026, .020, .014, 14, .004), metal, e @ tr(0, .018, 0))
        h.add(vm.cylinder(.012, .012, .008, 10), "team", e @ tr(0, .030, 0))


# ------------------------------------------------------------------ form 3

def whole_sky(s, waist):
    p, w = s.on("torso"), s.on("torso", waist)
    skirt = vm.split(s.b.bone("torso"), s.b.bone("hips"), .10, .30)
    c = s.on("torso", skirt)
    # Clear glass over the night: a cuirass, shoulders, bracers, greaves, each with a gold edge.
    ys = [.655, .60, .52, .43, .34, .26, .215]
    for a0, a1 in ((-78, 78), (102, 258)):
        g = [[BODY.around(a, y, .024 + .006 * math.sin(math.pi * i / 6))[0] for i, y in enumerate(ys)] for a in np.linspace(a0, a1, 13)]
        p.add(k.shell(g, .010)[0], "8C82BEc")
        edge = [r[0] for r in g] + g[-1][1:-1] + [r[-1] for r in reversed(g)] + list(reversed(g[0][1:-1]))
        p.add(vm.tube(edge + edge[:1], .0070, 5), GOLD)
    # Gold lines like the ribs of a dome, stars where they meet.
    r = hero.rng(8)
    stars = []
    for q in (-1, 1):
        for a in (28, 58):
            p.add(vm.tube([BODY.around(q * a * (1 - .25 * smoothstep(.55, .25, y)), y, .034)[0] for y in (.640, .56, .47, .38, .30, .235)], .0056, 3), GILT)
        for _ in range(5):
            a, y = r.uniform(12, 170) * q, r.uniform(.26, .62)
            v, n = BODY.around(a, y, .006)
            stars.append((v, n, r.uniform(.5, 1.0)))
    shine(p, hero.dots(stars, .014), GLOW)
    p.add(vm.lathe([(.100, .640), (.124, .664), (.150, .700), (.140, .704), (.112, .682)], 26, False, False), GOLD, scl(1, 1, .92))
    # A skirt of long glass petals over the hips.
    for i in range(10):
        a = 18 + 36 * i
        g = []
        for u in (-1, 0, 1):
            col = []
            for t in (0, .3, .65, 1):
                v = BODY.around(a + u * 16 * (1 - .75 * t ** 2), max(.150 - .20 * t, .0), .024 + .058 * t)[0]
                col.append(Vector((v.x, .150 - .235 * t, v.z)))
            g.append(col)
        c.add(k.shell(g, .008)[0], "7E70B8c")
        c.add(vm.tube(g[0] + list(reversed(g[-1][:-1])), .0056, 3), GOLD)
    for n, q in (("l", 1), ("r", -1)):
        up = s.on("_up_" + n)
        up.add(vm.lathe([(.100, -.020), (.106, .012), (.090, .060), (.050, .090), (.0, .100)], 18), "8C82BEc", tr(.005 * q, .012, 0))
        up.add(vm.torus(.102, .0070, 20, 5), GOLD, tr(.005 * q, -.010, 0))
        fo = s.on("_fore_" + n, like="_up_" + n)
        fo.add(vm.loft([(-.375, .060, .060, 2), (-.440, .058, .058, 2), (-.530, .050, .051, 2)], 14, cap0=None, cap1=None), "8C82BEc")
        for y, rr in ((-.375, .061), (-.530, .051)):
            fo.add(vm.torus(rr, .0065, 16, 5), GOLD, tr(0, y, 0))
        # Strings of light from the wrist to the shoulder.
        for i in range(4):
            a = math.radians(40 + 38 * i)
            x, z = math.sin(a) * q, math.cos(a)
            tone = GLOW if i % 2 else VIOLET
            line = [(x * .100, -.010, z * .100), (x * .086, -.120, z * .086), (x * .074, -.225, z * .074), (x * .062, -.290, z * .062)]
            shine(up, vm.tube(spots(line), .0054, 3), tone)
            line = [(x * .062, -.310, z * .062), (x * .068, -.375, z * .068), (x * .058, -.530, z * .058), (x * .044, -.560, z * .044)]
            shine(fo, vm.tube(spots(line), .0054, 3), tone)
        leg = s.on("leg_" + n)
        shin = k.Skin([(-.60, .066, .069), (-.76, .057, .062), (-.86, .056, .073)], 2.2)
        thigh = k.Skin([(-.05, .082, .092), (-.18, .078, .086), (-.30, .068, .074), (-.40, .059, .064)], 2.2)
        for sk, top, a0, a1, rows in ((thigh, .0, 25, 150, (-.10, -.18, -.27, -.355)), (shin, .0, -62, 62, (-.625, -.70, -.78, -.84))):
            g = [[sk.around(q * a, y, .016)[0] for y in rows] for a in np.linspace(a0, a1, 7)]
            leg.add(k.shell(g, .008)[0], "8C82BEc")
            edge = [t[0] for t in g] + g[-1][1:-1] + [t[-1] for t in reversed(g)] + list(reversed(g[0][1:-1]))
            leg.add(vm.tube(edge + edge[:1], .0056, 3), GOLD)
        leg.add(vm.ellipsoid(.050, .064, .030, 12, 7), GOLD, tr(0, -.470, .046))
        dots = [(sk.around(q * a, y, .004)[0], sk.around(q * a, y, .004)[1], z) for sk, a, y, z in ((thigh, 60, -.15, .9), (thigh, 110, -.25, .7), (shin, 10, -.68, .8), (shin, -30, -.78, .6), (thigh, 10, -.28, .6))]
        shine(leg, hero.dots(dots, .014), GLOW)
    # The helmet: gold round the slit, three arcs over the crown like the lines of a globe.
    helm(s, GOLD, "3A2D66")
    h = s.on("head")
    for i, (r_, lean) in enumerate(((.190, 0), (.205, 26), (.205, -26))):
        arc = [Vector((math.cos(a) * r_, .145 + math.sin(a) * r_, 0)) for a in np.linspace(.12, math.pi - .12, 17)]
        h.add(vm.tube(arc, .006, 5, [.003] + [.0075] * 15 + [.003]), GILT, tr(0, .145, 0) @ rot(x=lean - 8) @ tr(0, -.145, 0))
    shine(h, hero.star(4, .036, .011, .016, puff=.006), GLOW, tr(0, .345, .026))
    stars = [(base.dome(a, t, .003)[0], base.dome(a, t)[1], z) for a, t, z in ((50, 40, .9), (-62, 25, .7), (100, 55, .6), (-120, 40, .9), (150, 10, .8), (-160, -5, .6), (70, -10, .6), (-45, 58, .6))]
    shine(h, hero.dots(stars, .014), GLOW)
    # The cape: sound drawn as waves, one line under the other.
    wave = lambda x, t: .020 * math.sin(x * 8 + t * 14) * t
    pen, at = cape(s, 3, ("8F78D8a", "8F78D8a"), wave, None, None, .72, .250)
    tones = ["FFF3D2", GLOW, "E9E6F7", VIOLET]
    for i in range(12):
        t = .06 + .082 * i
        amp, turns = .010 + .012 * ((i * 5) % 4) / 3, 3 + (i * 3) % 5
        line = [at(x, min(1, t)) + Vector((0, amp * math.sin(x * math.pi * turns + i) * (1 - x * x) ** .5, -.017)) for x in np.linspace(-.98, .98, 21)]
        shine(pen, vm.tube(line, .0052, 3, [.0025] + [.0052 if i % 3 else .0072] * 19 + [.0025]), tones[i % 4])
    # The golden harp for a fork.
    f = s.on("_fork")
    f.add(vm.lathe([(.0, -.390), (.026, -.380), (.036, -.350), (.020, -.300), (.018, -.230), (.032, -.180), (.046, -.140), (.048, -.040), (.042, .070), (.028, .120), (.024, .240), (.038, .290), (.050, .330), (.040, .380), (.0, .390)], 16, True, False), GOLD, rot(x=90) @ scl(1, 1, 1.25))
    for z, r_ in ((-.140, .049), (.070, .046), (.290, .042)):
        f.add(vm.torus(r_, .0080, 16, 5), "FFF3D2", tr(0, 0, z) @ rot(x=90) @ scl(1, 1, 1.25))
    for side in (-1, 1):
        # Each prong ends in a scroll, with a leaf where it leaves the body.
        way = [(.320, .010), (.365, .070), (.430, .108), (.60, .120), (.84, .114), (1.02, .100), (1.100, .108), (1.150, .140), (1.140, .176), (1.105, .180), (1.092, .158), (1.112, .146)]
        line = sea.smooth([Vector((0, y * side, z)) for z, y in way], 2)
        r_ = [float(np.interp(i / (len(line) - 1), [0, .15, .5, .7, 1], [.026, .028, .022, .018, .009])) for i in range(len(line))]
        f.add(vm.tube(line, r_[0], 9, r_), GOLD)
        for q in (-1, 1):
            f.add(vm.tube([Vector((.012 * q, .080 * side, .385)), Vector((.034 * q, .104 * side, .450)), Vector((.022 * q, .118 * side, .540))], .010, 5, [.004, .013, .001]), "F6DE9C")
        shine(f, vm.ellipsoid(.017, .017, .017, 10, 7), GLOW, tr(0, .160 * side, 1.122))
        f.add(vm.tube([Vector((.050 * side, 0, z)) for z in np.linspace(-.13, .06, 6)], .012, 6, [.004] + [.013] * 4 + [.004]), "team")
        f.add(vm.tube([Vector((0, (y + .024) * side, z)) for z, y in ((.50, .116), (.62, .120), (.76, .117), (.90, .110))], .008, 5, [.003, .009, .009, .003]), "team")
    bridge(f, GOLD, GOLD_D, "FFF3D2", 1.000)
    grips(f, "3A2D66", GOLD)
    collars(s, "FFF3D2", .0290, .1160, GLOW + "g")


def build(b, form=1):
    s = Skin(b, __file__, form)
    s.body(drop=DROP + ([*range(7, 17)] if form > 1 else []), change=orb.dress(DRESS[form]))
    waist = vm.split(b.bone("torso"), b.bone("hips"), .15, .15)
    light(s, form, waist)
    metronome(s, form)
    rings(s, form)
    strings(s, form)
    {1: workshop, 2: chord, 3: whole_sky}[form](s, waist)
