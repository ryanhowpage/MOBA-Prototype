"""Manta Ray (Deep Space): Wingman.

The fighter is a living manta. One soft skin runs from wing tip to wing tip
over three joints a side, ink black above with pale shoulders and rows of
pearl spots, white below with five gill slits a side; two head fins curl
beside a wide mouth and a whip of a tail trails in four joints. The pilot
kneels low on its back in a brass diving helmet with a pearl collar and holds
two coral grips. The guns are spiral shells.
"""

import math

import numpy as np
import vm
from skinkit import Skin
from vm import Vector, lerp, rot, scl, smoothstep, tr
from voyagers import o6kit as k

from skins import _sea_life as sea
from skins import _wingman_kit as wk

INK, INK_HI, PALE, BELLY, PEARL = "18222C", "3B4C58", "D9DCCF", "F1EFE6", "FFF6DC"
BRASS, BRASS_D, LEATHER = "C9973Am", "7E5A22m", "5A3A26"
CORAL, CORAL_D, SHELL, SHELL_D = "E88A5A", "A8482E", "F2DDBE", "B9825A"

# x from the middle -> where the skin starts and ends, its middle and half height.
LEAD = [(0, .80), (.14, .805), (.24, .74), (.34, .60), (.52, .44), (.74, .22), (.92, -.02), (1.04, -.24), (1.10, -.42)]
TRAIL = [(0, -.66), (.10, -.62), (.22, -.50), (.36, -.40), (.55, -.37), (.75, -.38), (.92, -.43), (1.04, -.47), (1.10, -.46)]
MID = [(0, .985), (.20, .985), (.40, .985), (.62, .995), (.84, .975), (1.0, .93), (1.10, .895)]
HIGH = [(0, .245), (.12, .240), (.24, .195), (.36, .135), (.52, .088), (.74, .054), (.92, .032), (1.04, .018), (1.10, .006)]


def at(table, x):
    return float(np.interp(abs(x), [r[0] for r in table], [r[1] for r in table]))


def curve(table, x):
    """The table with its corners taken off."""
    return sum(at(table, abs(x) + d) if abs(x) + d >= 0 else at(table, -(abs(x) + d)) for d in (-.05, -.025, 0, .025, .05)) / 5 if abs(x) < 1.05 else at(table, x)


def surface(x, t, up):
    """A point of the skin: t 0 at the leading edge, 1 behind."""
    z0, z1, y, h = (curve(q, x) for q in (LEAD, TRAIL, MID, HIGH))
    body = smoothstep(.34, .10, abs(x))
    round_ = math.sin(math.pi * t ** lerp(.62, .72, body)) ** lerp(.80, .62, body)
    return Vector((x, y + h * round_ * (1.0 if up else -.78), lerp(z0, z1, t)))


def hide(co):
    """The manta's own markings."""
    x, y, z = co
    a, up = abs(x), y > curve(MID, x) - .004
    ink, hi, pale, belly = (sea.rgb(c) for c in (INK, INK_HI, PALE, BELLY))
    if not up:
        edge = smoothstep(.80, 1.06, a) + smoothstep(curve(TRAIL, x) + .10, curve(TRAIL, x) + .02, z)
        c = sea.blend(belly, sea.rgb("8C959A"), edge * .8)
        # Five gill slits a side, and a few dark freckles.
        for i in range(5):
            gz = .36 - .085 * i
            c = sea.blend(c, ink, .85 * smoothstep(.024, .010, abs(z - gz - (a - .2) * .25)) * smoothstep(.09, .12, a) * smoothstep(.29, .25, a))
        return c
    # A lighter back that shades to ink at the edges, the pale shoulder patches.
    c = sea.blend(ink, hi, .65 * smoothstep(.95, .15, a) * smoothstep(-.60, .10, z) + .30 * smoothstep(.02, .10, curve(LEAD, x) - z))
    d = abs(z - (.50 - .62 * a - .35 * a * a))
    c = sea.blend(c, pale, .92 * smoothstep(.098, .078, d) * smoothstep(.13, .21, a) * smoothstep(.72, .50, a))
    # The white tips of the wings.
    return sea.blend(c, pale, .85 * smoothstep(1.00, 1.08, a))


def over(s):
    """Which joints move a point of the skin."""
    b = s.b
    ship = b.bone("_ship")
    chain = {1: [b.bone(n) for n in ("_wing_l", "_ray_l2", "_ray_l3")], -1: [b.bone(n) for n in ("_wing_r", "_ray_r2", "_ray_r3")]}

    def rule(co):
        a, joints = abs(co[0]), chain[1 if co[0] >= 0 else -1]
        g = [smoothstep(x - w, x + w, a) for x, w in ((.31, .09), (.54, .11), (.82, .13))]
        return {q: w for q, w in ((ship, 1 - g[0]), (joints[0], g[0] - g[1]), (joints[1], g[1] - g[2]), (joints[2], g[2])) if w > .001}
    return rule


def body(s, skin):
    xs = [0, .05, .10, .15, .20, .25, .30, .35, .40, .46, .52, .58, .64, .70, .76, .82, .88, .94, .99, 1.03, 1.07, 1.10]
    xs = [-x for x in xs[:0:-1]] + xs
    ts = [0, .015, .05, .10, .16, .23, .30, .37, .44, .51, .58, .65, .72, .80, .88, .95, 1]
    cols = [[surface(x, t, True) for t in ts] + [surface(x, t, False) for t in ts[-2:0:-1]] for x in xs]
    skin.add(*wk.loaf(cols, hide))
    # Rows of pearls that follow the back edge of each wing, and a line down the spine.
    for q in (-1, 1):
        for i in range(9):
            x = .30 + .083 * i
            p = surface(x * q, .60 + .10 * math.sin(i * 1.9), True)
            r = lerp(.024, .013, i / 8)
            skin.add(vm.ellipsoid(r, r * .45, r, 7, 4), PEARL + "g", tr(*p))
    # Team light: a band along the front edge of each wing, a dot at each tip.
    for q in (-1, 1):
        for up, x0, x1 in ((True, .40, .94), (False, .46, .90)):
            pts = [surface(lerp(x0, x1, i / 9) * q, .115, up) + Vector((0, .006 if up else -.006, 0)) for i in range(10)]
            skin.add(vm.ribbon(pts, [(0, 1 if up else -1, .25)] * 10, .030, .010, [lerp(.036, .018, i / 9) for i in range(10)]), "team")
        skin.add(vm.ellipsoid(.020, .014, .050, 8, 5), "team", tr(1.075 * q, .905, -.40))


def face(s):
    p = s.on("_ship", like="root")
    # The wide mouth: a dark slot with a pale lip under it.
    lip = [Vector((x, .955 - .30 * x * x, .800 + .016 * math.cos(x * 7))) for x in np.linspace(-.215, .215, 11)]
    p.add(vm.tube(lip, .030, 7, [.012, .026] + [.031] * 7 + [.026, .012]), "0C1116n", scl(1, 1, 1))
    p.add(vm.tube([v + Vector((0, -.036, .002)) for v in lip], .017, 6), BELLY)
    p.add(vm.tube([v + Vector((0, .034, -.006)) for v in lip], .015, 6), INK_HI)
    for q in (-1, 1):
        # An eye on its own bulge, with a gold ring and a glint.
        m = tr(.268 * q, 1.005, .655) @ rot(y=58 * q)
        p.add(vm.ellipsoid(.058, .056, .052, 12, 8), INK_HI, m)
        p.add(vm.ellipsoid(.038, .036, .024, 12, 6), "0A0D10n", m @ tr(0, .004, .038))
        p.add(vm.moved(vm.torus(.036, .0065, 14, 5), rot(x=90)), "E9C46Am", m @ tr(0, .004, .044))
        p.add(vm.ellipsoid(.011, .011, .005, 6, 4), "FFFFFFg", m @ tr(.010, .016, .061))
        # A head fin: a soft scoop that curls forward and in.
        h = s.on("_horn_" + ("l" if q > 0 else "r"), like="root")
        way = [Vector((.235 * q, .985, .70)), Vector((.262 * q, .975, .83)), Vector((.262 * q, .950, .95)), Vector((.232 * q, .912, 1.045)), Vector((.180 * q, .880, 1.095)), Vector((.130 * q, .872, 1.090))]
        line = sea.smooth(way, 3)
        g = []
        for i, c in enumerate(line):
            t = i / (len(line) - 1)
            w = lerp(.088, .044, t ** 1.5) * math.sqrt(max(.03, 1 - max(0, (t - .72) / .28) ** 2))
            d = (line[min(i + 1, len(line) - 1)] - line[max(i - 1, 0)]).normalized()
            out = d.cross(Vector((0, 1, 0))).normalized() * q
            g.append([c + Vector((0, 1, 0)) * w * v - out * (.034 * (1 - v * v)) * (1 - .4 * t) * -1 for v in (-1, -.6, -.2, .2, .6, 1)])
        rind, lining = k.shell(g, .024)
        dark = lambda co: sea.blend(sea.rgb(INK), sea.rgb(INK_HI), smoothstep(.86, 1.06, co[1]))
        h.add(rind, dark)
        h.add(lining, BELLY)


def tail(s):
    pts = [(-.55, .990), (-.62, 1.010), (-.86, 1.020), (-1.06, 1.035), (-1.25, 1.055), (-1.45, 1.080)]
    rad = [.070, .062, .040, .028, .019, .006]
    bones = [s.b.bone("_ship")] + [s.b.bone("_tail[%d]" % i) for i in range(4)]
    root = s.b.mat("_ship")

    def rule(co):
        z = (root @ co).z
        g = [smoothstep(a + .035, a - .035, z) for a in (-.62, -.86, -1.06, -1.25)]
        w = [1 - g[0], g[0] - g[1], g[1] - g[2], g[2] - g[3], g[3]]
        return {q: v for q, v in zip(bones, w) if v > .001}
    pen = s.on("_ship", rule, like="root")
    line = sea.smooth([Vector((0, y, z)) for z, y in pts], 3)
    r = [float(np.interp(-v.z, [-p[0] for p in pts], rad)) for v in line]
    pen.add(vm.tube(line, .03, 8, r), lambda co: sea.blend(sea.rgb(INK), sea.rgb(INK_HI), .5 + .5 * math.sin(co[2] * 26)))
    # A small back fin at its root, pale rings, the team's light at the end.
    fin, paint = sea.fin([((0, 1.05, -.52 - .035 * i), (0, 1.17 - .018 * i, -.66 - .055 * i)) for i in range(4)], (INK, INK_HI, PALE), thick=.014)
    s.on("_ship", like="root").add(fin, paint)
    for i, (z, y, rr) in enumerate(((-.74, 1.016, .054), (-.95, 1.027, .037), (-1.15, 1.044, .027))):
        s.on("_tail[%d]" % i, like="root").add(vm.moved(vm.torus(rr, .010, 12, 5), rot(x=90)), "team", tr(0, y, z))
    s.on("_tail[3]", like="root").add(vm.ellipsoid(.020, .020, .046, 8, 6), "team", tr(0, 1.078, -1.43))


def seat(s):
    """The saddle and harness of brass and leather on the manta's back."""
    p = s.on("_ship", like="root")
    g = [[Vector((x, surface(x, t, True).y + .016 + .030 * smoothstep(.10, .20, abs(x)) * smoothstep(.25, .5, t), surface(x, t, True).z)) for t in np.linspace(.42, .84, 7)] for x in np.linspace(-.235, .235, 9)]
    top, low = k.shell(g, .026)
    p.add(top, LEATHER)
    p.add(low, "33201A")
    edge = [r[0] for r in g] + g[-1][1:-1] + [r[-1] for r in reversed(g)] + list(reversed(g[0][1:-1]))
    p.add(vm.tube(edge + edge[:1], .013, 6), BRASS)
    # Two straps forward to a brass plate between the grips.
    for q in (-1, 1):
        pts = [surface(lerp(.16, .085, i / 5) * q, lerp(.42, .24, i / 5), True) + Vector((0, .012, 0)) for i in range(6)]
        p.add(vm.ribbon(pts, [(0, 1, .2)] * 6, .044, .016), LEATHER)
    top = surface(0, .27, True)
    p.add(k.block(.250, .026, .120, .008), BRASS, tr(top.x + .06, top.y + .010, top.z) @ rot(x=9), flat=True)
    # Belly straps with the shells' brackets are under the wings (guns()).


def grips(s):
    """Branches of coral where the stick and the throttle were."""
    for node, top in (("_stick", .135), ("_throttle", .100)):
        p = s.on(node)
        p.add(vm.lathe([(.040, -.045), (.036, .000), (.020, .030)], 10, False, False), BRASS_D)
        p.add(vm.tube([(0, -.01, 0), (0, top - .06, 0), (0, top + .05, 0), (.006, top + .085, .006)], .017, 7, [.016, .0165, .018, .013]), CORAL)
        for x, y, z in ((.032, .115, .012), (-.030, .125, .014), (.004, .122, -.034)):
            p.add(vm.tube([(0, top + .055, 0), (x * .7, top + .080, z * .7), (x, top + y - .015, z)], .010, 5, [.011, .010, .006]), CORAL)
            p.add(vm.ellipsoid(.009, .009, .009, 6, 4), PEARL, tr(x, top + y - .015, z))


def helmet(s):
    """A round brass diving helmet: a barred front window, two side ones."""
    p = s.on("head")
    c = Vector((0, .145, .0))
    p.add(vm.moved(vm.ellipsoid(.172, .170, .176, 26, 18), tr(*c)), BRASS)
    for x, y in ((0, 0),):
        p.add(vm.lathe([(.148, -.030), (.152, -.018), (.128, .002), (.108, .010)], 24, False, False), BRASS_D, tr(0, .0, 0))
    glass = lambda co: sea.blend(sea.rgb("0C1C20"), sea.rgb("4F8F88"), smoothstep(-.02, .07, co[2]) * .8)
    windows = [(0, 2, .098, .150), (88, 2, .056, .158), (-88, 2, .056, .158), (0, 62, .040, .160)]
    for yaw, pitch, r, far in windows:
        m = tr(*c) @ rot(y=yaw) @ rot(x=-pitch) @ tr(0, 0, far) @ rot(x=90)
        p.add(vm.lathe([(r + .016, -.030), (r + .018, .014), (r + .010, .026), (r - .004, .026), (r - .008, .008)], 22, False, False), BRASS, m)
        p.add(vm.lathe([(r - .004, .004), (r * .6, .014), (.0, .018)], 18, False), glass, m)
        for i in range(8 if r > .07 else 5):
            a = 2 * math.pi * i / (8 if r > .07 else 5)
            p.add(vm.ellipsoid(.0085, .0075, .0085, 6, 4), BRASS_D, m @ tr(math.cos(a) * (r + .010), .022, math.sin(a) * (r + .010)))
    m = tr(*c) @ rot(x=-2) @ tr(0, 0, .150) @ rot(x=90)
    for t in (-1, 1):
        p.add(vm.tube([(t * .034, .020, -.092), (t * .036, .034, 0), (t * .034, .020, .092)], .0075, 5), BRASS, m)
    p.add(vm.tube([(-.098, .018, 0), (0, .032, 0), (.098, .018, 0)], .0075, 5), BRASS, m)
    # Bright marks on the front glass.
    p.add(vm.ribbon([(-.060, .016, -.052), (-.030, .020, -.068), (.0, .021, -.074)], [(0, 1, 0)] * 3, .012, .003), "EAF7F0n", m)
    # A valve on top, an air pipe behind.
    p.add(vm.cylinder(.026, .020, .030, 10, .004), BRASS_D, tr(0, .305, -.050) @ rot(x=-16))
    p.add(vm.moved(k.gear(.030, .010, 6, .014), rot(x=90)), BRASS, tr(0, .342, -.060) @ rot(x=-16), flat=True)


def rider(s):
    p = s.on("_chest")
    # The corselet: a brass breastplate that the helmet locks onto.
    p.add(vm.loft([(.175, .192, .134, 2.6), (.215, .196, .134, 2.6), (.262, .164, .122, 2.4), (.300, .118, .108, 2.1), (.325, .112, .108, 2.0)], 24, cap0=None, cap1=0), BRASS)
    p.add(vm.band(.168, .186, .200, .142, 2.6, .014, 26), BRASS_D)
    for i in range(10):
        a = 2 * math.pi * i / 10 + .31
        p.add(vm.ellipsoid(.011, .011, .011, 6, 4), BRASS_D, tr(math.sin(a) * .166, .262, math.cos(a) * .124))
    # The pearl collar: one row of big pearls.
    for i in range(16):
        a = 2 * math.pi * i / 16
        r = .024 + .004 * math.cos(a)
        p.add(vm.ellipsoid(r, r, r, 9, 6), PEARL + "b", tr(math.sin(a) * .134, .330, math.cos(a) * .128))
    # His back: the air tank, a team light on it.
    p.add(vm.loft([(-.02, .066, .060, 2), (.0, .078, .070, 2), (.20, .078, .070, 2), (.235, .050, .046, 2)], 14, cap0=.2, cap1=.4), BRASS, tr(0, .0, -.185))
    for y in (.035, .165):
        p.add(vm.band(y, y + .022, .084, .076, 2, .012, 16), LEATHER, tr(0, 0, -.185))
    p.add(k.block(.080, .060, .014, .004), "20242C", tr(0, .110, -.258), flat=True)
    p.add(k.block(.060, .040, .014, .004), "team", tr(0, .110, -.264), flat=True)
    p.add(vm.tube([(0, .240, -.190), (.02, .335, -.235), (.02, .430, -.215), (0, .520, -.165)], .017, 7), "2A2C31")
    q = s.on("_ship", like="root")
    for side in (-1, 1):
        wk.leg(q, (.085 * side, 1.215, -.15), (.215 * side, 1.292, .085), (.225 * side, 1.235, -.215), (.215 * side, 1.215, -.345), "C09A66", "3A2A20", "")


def guns(s):
    for q, n in ((1, "l"), (-1, "r")):
        p = s.on("_gun_" + n)
        # A long spiral shell, its mouth forward, turns of cream and brown.
        turns, rows = 5.5, []
        prof = []
        n_ = 46
        for i in range(n_ + 1):
            t = i / n_
            r = .010 + .094 * t ** .9
            prof.append((r * (1 + .15 * abs(math.sin(math.pi * turns * t))), lerp(-.24, .40, t)))
        prof += [(.112, .455), (.118, .500), (.104, .512)]
        paint = lambda co: sea.ramp((SHELL_D, SHELL, SHELL, SHELL_D), (((co[1] + .24) / .64 * turns + math.atan2(co[2], co[0]) / (2 * math.pi)) % 1))
        p.add(vm.lathe(prof, 14, True, False), paint, rot(x=90))
        p.add(vm.lathe([(.106, .508), (.080, .480), (.052, .380), (.0, .340)], 14, False), "6A2E34", rot(x=90))
        p.add(vm.lathe([(.040, .372), (.036, .430), (.0, .444)], 10, False), CORAL + "g", rot(x=90))
        # Little knobs along its shoulder, the strap that holds it.
        for i in range(6):
            a = math.radians(60 + 24 * i)
            z = lerp(.10, .40, i / 5)
            r = .010 + .094 * ((z + .24) / .64) ** .9
            p.add(vm.lathe([(.016, 0), (.009, .018), (0, .030)], 6, False), SHELL, tr(math.cos(a) * r * 1.1, math.sin(a) * r * 1.1, z) @ rot(z=math.degrees(a) - 90))
        p.add(vm.moved(vm.torus(.094, .011, 16, 5), rot(x=90)), BRASS, tr(0, 0, .15))
        p.add(k.block(.040, .100, .060, .008), BRASS_D, tr(0, .110, .15), flat=True)


def build(b):
    s = Skin(b, __file__)
    s.body(drop=wk.SHIP + ["scarf", "helmet", "controls"], change=wk.no_hose)
    skin = s.on("_ship", over(s), like="root")
    # over() reads x in the ship's own space, where it is the same.
    body(s, skin)
    face(s)
    tail(s)
    seat(s)
    grips(s)
    helmet(s)
    rider(s)
    guns(s)
