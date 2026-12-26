"""Orbital Strike (Flagship): Payload, who points, and something in orbit does.

Field Spotter: khaki, a slouch hat over the sealed helmet and a big signal flag
on the mast (_pennant). Second form: navy with a white cape (_cape, _cape_low)
and six satellites on a ring round her (_sats). Commander: a white and gold
greatcoat, a crested helmet, and the cannon itself over her head (_cannon, with
its sight ring _coils).
"""

import math

import vm
from skinkit import Skin, Swap
from skins import _signals as sig, _sky as sky
from vm import Vector, lerp, rot, smoothstep, tr
from voyagers import o6kit as k, payload as pl

# The default's own paints, for (form 1, form 2, form 3).
PAINTS = {
    "hull": ("C2A878", "24386E", "F4F1EA"), "paint2": ("7C6238", "EDEFF4", "FBF9F4"), "accent": ("F08A24", "F2A93C", "F0B840"), "trim": ("4A3820", "141E40", "1A1E38"),
    "rgb:4A3626": ("6A4526", "141E40", "1A1E38"), "rgb:17191A": ("2A2018", "0C1226", "0E1022"), "rgb:E4DFD0": ("E9DDBE", "F4F6FA", "FFFDF8"), "rgb:1D1F1C": ("2A2219", "141E40", "1A1E38"),
}
SMALL = {"4E5D3A": ("2B2014", "101A38", "10132A"), "D2452F": ("F08A24", "F2A93C", "F0B840"), "C8402F": ("2A2219",) * 3, "E04A36": ("F08A24",) * 3,
         "2A3126": ("4A3820", "141E40", "1A1E38"), "442D22": ("442D22",) * 3, "34221B": ("34221B",) * 3, "3A241D": ("3A241D",) * 3, "F4F7DC": ("FFF6DC",) * 3, "FFE9DC": ("FFF6DC",) * 3}
GOLD, LIGHT, NAVY = "F0B840m", "FFB636g", "141E40"
BODY = k.Skin([(.700, .128, .118), (.660, .176, .140), (.600, .206, .162), (.52, .212, .174), (.42, .200, .170), (.32, .184, .158), (.22, .180, .152), (.12, .190, .156)], 2.4)


def build(b, form):
    s = Skin(b, __file__, form)
    s.swap = Swap(sig.swaps(SMALL, form - 1))
    gone = [118, 47, 48] + list(range(49, 55)) + list(range(25, 31))
    if form > 1:
        gone += list(range(43, 47)) + list(range(55, 103)) + list(range(9, 21)) + list(range(31, 42)) + [21, 22, 23, 24]
    if form == 3:
        gone += list(range(103, 119)) + [2, 3, 4, 5, 6, 7, 8] + list(range(175, 180)) + [148, 149, 151, 152, 153, 165, 166, 168, 169]
    s.body(drop=gone, change=lambda p: paint(p, form - 1))
    (spotter, ring, commander)[form - 1](s)
    sig.trim(b)


def paint(p, f):
    """Every named paint turns into a painted one, so forms can differ freely."""
    base, *flags = p["role"].split("+")
    if base in PAINTS:
        c = sig.rgb(PAINTS[base][f])
        p["role"] = "+".join(["rgb:FFFFFF"] + flags)
        p["color"] = lambda co: c
    return None


# ------------------------------------------------------------------ the spotter

def spotter(s):
    h = s.on("head")
    # A slouch hat pulled over the helmet: one side of the brim pinned up.

    def slouch(co):
        r = math.hypot(co.x, co.z)
        up = smoothstep(.15, .27, r)
        side = smoothstep(.10, .26, co.x)
        return Vector((co.x - .05 * side * up, co.y - .030 * up + .13 * side * up + .012 * math.sin(math.atan2(co.x, co.z) * 3) * up, co.z * 1.08))
    felt = lambda co: sig.mix("8A6C3C", "D0B27C", smoothstep(.10, .26, co.y))
    brim = vm.lathe([(.120, .118), (.170, .112), (.225, .108), (.268, .110), (.270, .119), (.222, .118), (.170, .123), (.130, .134)], 28, True, True)
    h.add(vm.deform(brim, slouch), felt, tr(0, .010, -.012))
    crown = vm.lathe([(.140, .118), (.146, .150), (.140, .205), (.118, .240), (.070, .248), (.020, .236)], 22, False, True)
    h.add(vm.deform(crown, lambda c: Vector((c.x * (1 - .18 * smoothstep(.20, .25, c.y)), c.y, c.z * 1.10))), felt, tr(0, .010, -.012))
    h.add(vm.deform(vm.lathe([(.149, .124), (.153, .134), (.151, .162), (.144, .168)], 22, False, False), lambda c: Vector((c.x, c.y, c.z * 1.10))), "F08A24", tr(0, .010, -.012))
    m = tr(.196, .218, .012) @ rot(y=90) @ rot(x=-16)
    h.add(vm.moved(vm.cylinder(.032, .032, .012, 14), rot(x=90)), GOLD, m)
    h.add(vm.moved(vm.cylinder(.017, .017, .018, 12), rot(x=90)), "team", m)
    h.add(k.block(.150, .012, .022, .004), "team", tr(0, .152, -.182), flat=True)
    # Field glasses on her chest.
    pen = s.on("torso")
    p, n = pl.VEST.around(0, .455, .040)
    m = k.place(p, n)
    for e in (-1, 1):
        pen.add(vm.lathe([(.022, -.060), (.024, -.010), (.034, .010), (.036, .052), (.030, .056)], 12), "2A2219", m @ tr(.036 * e, 0, 0) @ rot(z=5 * e))
        pen.add(vm.cylinder(.028, .028, .006, 12), LIGHT, m @ tr(.036 * e, 0, 0) @ rot(z=5 * e) @ tr(0, .055, 0))
        pen.add(vm.tube([pl.VEST.around(a * e, y, .012)[0] for a, y in ((14, .505), (26, .56), (38, .62), (52, .655))], .007, 4), "6A4526")
    pen.add(k.bar(.040, .040, .024), "4A3820", m, flat=True)
    flag(s, .56, .40, ("FFD23A", "F4F1EA"), "F08A24")


def flag(s, long, high, colors, mark, tail=0.0):
    """A signal flag flying from the mast: two triangles and a ring sight."""
    pen = s.on("_pennant")
    here = s.b.mat("_pennant").inverted() @ s.b.mat("_mast_top")
    m = here @ tr(0, .175, 0) @ rot(y=-52)

    def at(u, v, lift=0.0):
        y = lerp(-high / 2, high / 2, v) * (1 - tail * u)
        return Vector((.035 * math.sin(u * 6.5 + v * .8) * u ** .6 + lift, y - .02 * u, -.012 - long * u))
    nx, ny = 12, 8
    grid = [[at(i / nx, j / ny) for j in range(ny + 1)] for i in range(nx + 1)]
    a, c = k.shell(grid, .008)

    def two(co):
        u, v = (-co.z - .012) / long, (co.y + .02 * min(max(-co.z / long, 0), 1)) / high + .5
        return sig.rgb(colors[0] if v > u else colors[1])
    pen.add(a, two, m)
    pen.add(c, two, m)
    for lift in (.010, -.024):
        for r, w in ((.30, .030), (.13, .030)):
            pts = [at(.5 + math.cos(t) * r * high / long, .5 + math.sin(t) * r / (1 - tail * .5), lift) for t in [2 * math.pi * i / 16 for i in range(17)]]
            pen.add(vm.ribbon(pts, [Vector((1 if lift > 0 else -1, 0, 0))] * 17, w * high / .4, .006), mark, m)
        pen.add(vm.ribbon([at(0.02, .93, lift), at(.5, .93, lift), at(.98, .93, lift)], [Vector((1 if lift > 0 else -1, 0, 0))] * 3, .030, .008), "team", m)


# ------------------------------------------------------------------ the ring

def ring(s):
    pen = s.on("torso")
    # A gold ring sight on the chest and a plain collar.
    p, n = pl.VEST.around(0, .500, .014)
    sight(pen, k.place(p, n), .070)
    pen.add(vm.lathe([(.120, .640), (.128, .690), (.118, .735), (.104, .738), (.106, .690)], 20, False, False), "24386E")
    pen.add(vm.torus(.121, .007, 22, 5), GOLD, tr(0, .735, 0))
    for e in (-1, 1):
        pen.add(k.block(.150, .026, .150, .010), "EDEFF4", tr(.205 * e, .690, 0) @ rot(z=-16 * e), flat=True)
        pen.add(k.block(.110, .012, .050, .004), "team", tr(.208 * e, .706, 0) @ rot(z=-16 * e), flat=True)
    # The mast stands on a bracket that holds the cape too.
    pen.add(k.block(.30, .070, .060, .010), NAVY, tr(0, .650, -.175), flat=True)
    pen.add(k.block(.080, .110, .080, .010), GOLD, tr(.09, .640, -.215), flat=True)
    flag(s, .46, .20, ("24386E", "F2A93C"), "F4F6FA", .75)
    c = sig.Cape(s, "_cape", "_cape_low", y=.665, long=1.16, w0=.17, w1=.36, z0=-.180, z1=-.40, folds=3, deep=.018)
    c.cloth(sig.fade("D5DCEA", "FBFCFF", -.50, .20), "24386E", GOLD)
    c.strip(.88, "team", .036, .92)
    for r, w in ((.150, .016), (.098, .010)):
        c.ring(0, .42, r, "24386E", w, 26)
    for a in range(4):
        x, y = math.sin(math.pi / 2 * a), math.cos(math.pi / 2 * a)
        hw = lerp(.17, .36, .42 ** .7)
        c.line([(x * q / hw, .42 - y * q / 1.16) for q in (.060, .195)], "F2A93C", .018)
    # Six satellites on a thin track.
    o = s.on("_sats")
    o.add(sig.flat_hoop(.50, .010, 44), GOLD)
    o.add(sig.flat_hoop(.485, .005, 44), LIGHT)
    for i in range(6):
        sig.sat(o, rot(y=60 * i) @ tr(0, 0, .50), 1.12, "F4F6FA", "F2A93C", "2450B8", rich=False)
    # An aerial fin on the helmet.
    h = s.on("head")
    h.add(k.plate([(-.13, .0), (.13, .0), (.06, .075), (-.15, .110)], .018, .004), "F2A93C", tr(0, .205, -.020) @ rot(y=-90), flat=True)
    h.add(k.bar(.012, .010, .18), "team", tr(0, .243, -.03) @ rot(x=8), flat=True)


def sight(pen, m, r):
    pen.add(vm.moved(vm.cylinder(r, r, .010, 22), rot(x=90)), NAVY, m)
    pen.add(vm.moved(vm.torus(r, .008, 24, 5), rot(x=90)), GOLD, m @ tr(0, 0, .006))
    pen.add(sig.hoop(r * .52, .008, .008, 18), LIGHT, m @ tr(0, 0, .012))
    for i in range(4):
        pen.add(k.bar(.008, r * .55, .008), LIGHT, m @ rot(z=90 * i) @ tr(0, r * .74, .011), flat=True)


# ------------------------------------------------------------------ the commander

def commander(s):
    white = lambda co: sig.mix("C4CADC", "FFFEFA", smoothstep(.0, .55, co.y))
    pen = sig.coat(s, BODY, .12, .680, white, "2A2E52", GOLD, v=.60)
    for q in (-1, 1):
        for i in range(4):
            sig.stud(pen, k.place(*BODY.around(q * 24, .275 + .078 * i, .004)), .015, GOLD)
        for i in range(3):
            y = .310 + .078 * i
            pen.add(vm.tube([BODY.around(a * q, y + .010 * math.sin(math.radians(a * 7)), .010)[0] for a in (-20, -8, 8, 20)], .006, 4), GOLD)
        # Wide gold shoulders with a lit bar.
        m = tr(.215 * q, .690, 0) @ rot(z=-14 * q)
        pen.add(vm.lathe([(.098, -.020), (.112, -.006), (.106, .012), (.070, .030), (.0, .036)], 18), "FFFDF8", m @ vm.scl(1.02, 1, 1.05))
        pen.add(vm.torus(.110, .010, 20, 5), GOLD, m @ tr(0, -.006, 0) @ vm.scl(1.02, 1, 1.05))
        pen.add(k.block(.120, .010, .044, .003), "team", m @ tr(0, .036, 0), flat=True)
        for i in range(7):
            a = math.radians(-78 + 26 * i)
            v = Vector((q * math.cos(a) * .108, -.010, math.sin(a) * .112))
            pen.add(vm.tube([v, v + Vector((q * .008 * math.cos(a), -.062, .006 * math.sin(a)))], .013, 4, [.010, .014]), GOLD, m)
    # Collar, belt with the team's light, a gold gunsight for a buckle.
    pen.add(vm.lathe([(.122, .630), (.134, .690), (.124, .748), (.110, .750), (.108, .690)], 20, False, False), "1A1E38")
    pen.add(vm.torus(.126, .008, 22, 5), GOLD, tr(0, .748, 0))
    pen.add(vm.band(.155, .225, .190, .164, 2.4, .014, 28), "1A1E38")
    pen.add(vm.band(.178, .202, .195, .169, 2.4, .012, 28), "team")
    p, n = BODY.around(0, .190, .028)
    sight(pen, k.place(p, n), .052)
    # The greatcoat's skirt: two panels in front, open for the stride.
    for a0, a1, name in ((6, 104, "leg_l"), (-104, -6, "leg_r")):
        g = s.on("hips", sky.follow(s.b, "hips", "hips", -.60, -.05, .62), like="hips")
        at = sky.hang(a0, a1, .175, -.56, (.192, .160), (.262, .250), 3, .010, lambda u, e=a0 > 0: .12 * (1 - u if e else u) ** 2)
        sky.cloth(g, at, 12, 7, sig.fade("BFC7DC", "FFFEFA", -.55, .10), "2A2E52", GOLD, bead=.007, sides=True)
        g.add(sky.strip(at, .08, .92, .74, .80, 12), "team")
    c = sig.Cape(s, "_cape", "_cape_low", y=.690, long=1.36, w0=.19, w1=.44, z0=-.185, z1=-.44, folds=3, deep=.020, hem=lambda u: .10 * u * u)
    c.cloth(sig.fade("3A2F86", "12122E", -.65, .10), "F0B840", GOLD)
    c.strip(.900, "team", .036, .90)
    # The strike, sewn on: a target, and a beam falling into it from the collar.
    for r, w, col in ((.190, .012, GOLD), (.140, .008, LIGHT), (.075, .014, GOLD)):
        c.ring(0, .60, r, col, w, 28)
    c.line([(0, .10), (0, .30), (0, .60)], LIGHT, .030, .008)
    for e in (-1, 1):
        c.line([(.10 * e, .10), (.06 * e, .30), (.02 * e, .56)], GOLD, .008, .008)
        hw = lerp(.19, .44, .60 ** .7)
        c.line([(e * .11 / hw, .60), (e * .24 / hw, .60)], LIGHT, .012, .009)
    c.line([(0, .60 + .11 / 1.36), (0, .60 + .24 / 1.36)], LIGHT, .012, .009)
    crest(s)
    cannon(s)


def crest(s):
    """Seven gold blades down the middle of the helmet, tallest over the brow."""
    h = s.on("head")
    for i in range(7):
        a = lerp(62, 176, i / 6)
        p = Vector(pl.helm(0, a, .004))
        n = Vector((0, math.sin(math.radians(a)), math.cos(math.radians(a))))
        ln = (.090, .110, .115, .110, .100, .085, .070)[i]
        h.add(sky.leaf(ln, .040, .022, .02), "F0B840m" if i % 2 == 0 else "FFF3D0", vm.tr(*p) @ rot(x=90 - a) @ rot(x=-24), flat=True)
    for e in (-1, 1):
        h.add(sky.leaf(.17, .050, .014, .03), GOLD, tr(.150 * e, .040, -.020) @ rot(z=-8 * e) @ rot(x=-52), flat=True)
    h.add(vm.tube([pl.front(a, .128, .012)[0] for a in range(-80, 81, 16)], .008, 5), GOLD)


def cannon(s):
    """The thing in orbit, come down to where she can reach it."""
    pen = s.on("_cannon")
    q = rot(x=90)
    pen.add(vm.lathe([(.040, -.36), (.082, -.33), (.094, -.26), (.094, -.12), (.076, -.09), (.070, .06), (.080, .09), (.080, .17), (.056, .20), (.050, .40), (.064, .42), (.064, .47), (.044, .475), (.040, .42)], 16, True, False), lambda co: sig.mix("B9C2D6", "FFFEFA", smoothstep(-.10, .06, co.z)), q)
    pen.add(vm.moved(vm.cylinder(.041, .041, .008, 14), q), LIGHT, tr(0, 0, .440))
    for z in (-.29, -.19, .075, .185, .30, .36):
        pen.add(vm.moved(vm.torus((.090, .097, .078, .072, .056, .056)[(-.29, -.19, .075, .185, .30, .36).index(z)], .008, 18, 5), q), GOLD, tr(0, 0, z))
    for i in range(4):
        m = rot(z=90 * i + 45)
        pen.add(k.block(.022, .026, .46, .005), "1A1E38", m @ tr(0, .088, .07), flat=True)
        pen.add(k.bar(.010, .010, .40), LIGHT, m @ tr(0, .103, .08), flat=True)
    for e in (-1, 1):
        # Wings of solar cells, and the team's light along each flank.
        pen.add(k.block(.050, .036, .13, .008), "1A1E38", tr(.108 * e, 0, -.20), flat=True)
        for j in range(2):
            w = tr((.200 + .150 * j) * e, .012 + .022 * j, -.20) @ rot(z=8 * e)
            pen.add(k.block(.140, .012, .200, .003), "2450B8", w, flat=True)
            pen.add(k.bar(.146, .016, .010), GOLD + "n", w, flat=True)
            pen.add(k.bar(.010, .016, .206), GOLD + "n", w, flat=True)
        pen.add(k.block(.012, .040, .22, .004), "team", tr(.082 * e, 0, .03), flat=True)
    pen.add(k.block(.044, .012, .30, .004), "team", tr(0, .086, -.04), flat=True)
    pen.add(vm.moved(vm.cylinder(.052, .052, .014, 14), q), "team", tr(0, 0, -.372))
    # The sight ring turns at the muzzle.
    c = s.on("_coils")
    c.add(sig.hoop(.150, .014, .026, 28), GOLD)
    c.add(sig.hoop(.138, .006, .014, 28), LIGHT)
    for i in range(4):
        c.add(k.bar(.010, .066, .014), "1A1E38", rot(z=90 * i) @ tr(0, .108, 0), flat=True)
        c.add(k.block(.030, .038, .034, .005), "FFFDF8", rot(z=90 * i + 45) @ tr(0, .158, 0), flat=True)
