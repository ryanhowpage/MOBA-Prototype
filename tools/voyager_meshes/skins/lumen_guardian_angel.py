"""Guardian Angel (Flagship): Lumen.

Paper Ornament: the drone is a pleated paper ball with fans for wings, a paper
gown and a gold loop to hang it by. Porcelain Wings: a glazed gown and two tall
wings of porcelain feathers, lilac and gold. Six Wings: three pairs of wings of
soft light, and eight open hands for a halo. The eye and the team's band are
the drone's own in every form.
"""

import math

import vm
from skinkit import Skin
from vm import Vector, lerp, rot, scl, smoothstep, tr
from voyagers import o6kit as k

from skins import _court as court
from skins import _night_wings as nw
from skins import _silk as silk
from skins import _sky as sky
from skins import _winter as w

GOLD = "E2AE48m"


def build(b, form):
    s = Skin(b, __file__, form)
    shell = lambda p: False if ("hull" in p["by"] and p["i"] > 0 and p["i"] not in (9, 10, 11)) or p["i"] in (118, 119, 120, 121) else None
    s.body(drop=["back", "vanes", "antenna", "tag", "arm", "motes"], change=shell)
    (paper, porcelain, light)[form - 1](s)


def ball(p, color, ribs=0, deep=.02, r=.392, z0=.02, z1=-.40):
    """The body behind the team's band: a dome, pleated by `ribs`."""
    segs = ribs * 2 if ribs else 28
    grid = []
    for i in range(segs + 1):
        a = 2 * math.pi * i / segs
        q = 1 - (deep / r if ribs and i % 2 else 0)
        grid.append([Vector((math.sin(a) * r * math.cos(f) * q, math.cos(a) * r * math.cos(f) * q, lerp(z0, z1, math.sin(f)))) for f in [math.radians(x) for x in (0, 18, 36, 54, 72, 88)]])
    out, _ = k.shell(grid, .010)
    p.add(out, color, flat=bool(ribs))


def brow(p, color, edge, ribs=0):
    """The front half of the ball, round the eye."""
    segs = ribs * 2 if ribs else 28
    grid = []
    for i in range(segs + 1):
        a = 2 * math.pi * i / segs
        q = 1 - (.03 if ribs and i % 2 else 0)
        grid.append([Vector((math.sin(a) * x * q, math.cos(a) * x * q + .03 * t, z)) for t, x, z in ((0, .385, .045), (.4, .368, .135), (.8, .325, .225), (1, .268, .300))])
    out, _ = k.shell(grid, .010)
    p.add(out, color, flat=bool(ribs))
    p.add(vm.tube([Vector(c[-1]) for c in grid], .013, 5), edge)


def pleated(p, rows, n, color, lining, edge=None, sharp=.10, m=None, scallop=0.0):
    """A gown folded like paper: rows of (y, radius), n pleats."""
    grid = []
    for i in range(n * 2 + 1):
        a = math.pi * i / n
        q = 1 + (sharp if i % 2 else -sharp) * .5
        grid.append([Vector((math.sin(a) * r * lerp(1, q, j / (len(rows) - 1)), y - (scallop if i % 2 and j == len(rows) - 1 else 0), math.cos(a) * r * lerp(1, q, j / (len(rows) - 1)))) for j, (y, r) in enumerate(rows)])
    out, inn = k.shell(grid, .010)
    p.add(out, color, m, flat=True)
    p.add(inn, lining, m, flat=True)
    if edge:
        p.add(vm.tube([Vector(c[-1]) for c in grid], .010, 4), edge, m)


# ------------------------------------------------------------------ form 1

def paper(s):
    cream, kraft, gold = "FFF4DE", "D8B27C", "E2AE48m"
    d = s.on("_drone")
    shade = lambda co: silk.blend(silk.rgb("E2B878"), silk.rgb("FFEFC8"), smoothstep(-.36, .30, co[1]))
    ball(d, shade, 18, .030)
    brow(d, shade, "D8B27C", 18)
    # Two layers of pleated gown, a gold cord between them.
    g = s.on("_gown")
    pleated(g, [(.0, .245), (-.12, .285), (-.30, .37), (-.50, .455)], 18, silk.fade(["E0A868", "FFE9BC"], -.52, -.05), "C99A5C", "C99A5C", .16, scallop=.03)
    pleated(g, [(.035, .262), (-.05, .305), (-.16, .375), (-.235, .425)], 18, silk.fade(["FFF6DC", "F2CD8C"], -.24, .03), "D8B27C", None, .15, scallop=.03)
    g.add(vm.torus(.258, .017, 24, 6), gold, tr(0, .045, 0))
    for i in range(9):
        a = 2 * math.pi * (i + .5) / 9
        m = tr(math.sin(a) * .425, -.33, math.cos(a) * .425) @ rot(y=math.degrees(a)) @ rot(x=-24)
        g.add(sky.star(.050, .42, 5, .010), "E0967A" if i % 2 else gold, m, flat=True)
    # Fans for wings: folded paper, a gold pin at the root.
    for i, q in enumerate((-1, 1)):
        p = s.on("_fins[%d]" % i)
        for r0, r1, a0, a1, z, c0, c1 in ((.06, .56, -38, 74, -.06, "FFEFC8", "DDB070"), (.05, .36, -26, 60, -.025, "F2C9A0", "D99A70")):
            n = 11
            grid = []
            for j in range(n * 2 + 1):
                a = math.radians(lerp(a0, a1, j / (n * 2)))
                fold = (.026 if j % 2 else -.010)
                rr = r1 * (1 - .10 * abs(j / n - 1)) - (.03 if j % 2 else 0)
                grid.append([Vector((math.cos(a) * r * q, math.sin(a) * r, z - .10 * r + fold * (r / r1))) for r in (r0, lerp(r0, rr, .5), rr)])
            both = vm.merge(*k.shell(grid, .010))
            p.add(both, (lambda c0, c1, r1: lambda co: silk.blend(silk.rgb(c1), silk.rgb(c0), smoothstep(.05, r1, math.hypot(co[0], co[1]))))(c0, c1, r1), flat=True)
        p.add(vm.moved(vm.cylinder(.040, .034, .05, 10), rot(x=90)), gold, tr(.02 * q, 0, -.03))
        s.light("_fins[%d]" % i, (.34 * q, .15, -.125), .17, (0, 0, 24 * q), .035)
    hands(s, "F7E3BC", "FFF6E4", candle=True)
    # Hanging loop and a flat paper halo on a wire.
    a = s.on("_antenna")
    a.add(vm.cylinder(.055, .030, .035, 10), gold, tr(0, -.01, 0))
    a.add(vm.moved(vm.torus(.050, .009, 14, 5), rot(x=90)), gold, tr(0, .300, .03))
    a.add(vm.tube([(0, .0, 0), (0, .25, .03)], .007, 4), gold)
    h = s.on("_halo")
    ring = vm.lathe([(.150, 0), (.205, .004), (.205, .014), (.150, .012), (.150, 0)], 26, False, False)
    h.add(ring, "F0BE58m", rot(x=6))
    for i in range(13):
        h.add(k.shard([(-.022, .0, 0), (.022, 0, 0), (0, .070, 0), (0, .02, .008), (0, .02, -.006)], 0), "F0BE58m", rot(x=6) @ rot(y=360 / 13 * i) @ tr(0, .008, .200) @ rot(x=90), flat=True)
    for i in range(3):
        s.on("_motes[%d]" % i).add(sky.star(.075, .42, 5, .022), "FFE2A0g", tr(.60, 0, 0) @ rot(y=70), flat=True)


def hands(s, cuff, glove, candle=False, glow=False):
    """Two small sleeves in place of the tool arms, their hands held out."""
    for name, q in (("_tool_l", 1), ("_tool_r", -1)):
        p = s.on(name)
        p.add(vm.tube([(-.03 * q, .03, -.05), (.03 * q, -.06, .02), (.02 * q, -.12, .12)], .05, 9, [.045, .058, .075]), cuff)
        p.add(vm.moved(vm.torus(.070, .012, 14, 4), k.place((.02 * q, -.122, .125), (-.05 * q, -.3, 1)) @ rot(x=90)), GOLD)
        w.hand(p, k.place((.015 * q, -.125, .13), (-.1 * q, 1, .1)) @ rot(z=180), 1.0, glove + ("g" if glow else ""))
        if candle:
            p.add(vm.cylinder(.020, .018, .085, 8), "FFF8E8", tr(.012 * q, -.100, .20))
            p.add(vm.ellipsoid(.013, .026, .013, 7, 5), "FFC860g", tr(.012 * q, .008, .20))


# ------------------------------------------------------------------ form 2

def porcelain(s):
    white, lilac, blush, gold = "FCFCFF", "8478C8", "E9E4FA", "EDBE52m"
    d = s.on("_drone")
    glaze = lambda co: silk.blend(silk.rgb("D9D4F0"), silk.rgb("FFFFFF"), smoothstep(-.42, .20, co[1] - .25 * co[2]))
    ball(d, glaze)
    brow(d, glaze, gold)
    # Painted garlands on the crown of the ball, and gold where it once broke.
    for i in range(7):
        a = math.radians(-66 + 22 * i)
        for f, r in ((26, .030), (44, .022)):
            fr = math.radians(f)
            at = Vector((math.sin(a) * .392 * math.cos(fr), math.cos(a) * .392 * math.cos(fr), lerp(.02, -.40, math.sin(fr))))
            n = Vector((at.x, at.y, at.z * .9)).normalized()
            for j in range(4):
                d.add(vm.ellipsoid(r * .62, r * .34, .006, 6, 3), (lilac if f == 26 else "B0A6E2") + "n", k.place(at + n * .004, n) @ rot(z=90 * j + 45) @ tr(r * .7, 0, 0))
            d.add(vm.ellipsoid(r * .32, r * .32, .010, 6, 3), gold, k.place(at + n * .004, n))
    for a0, path in ((140, ((8, 0), (24, 9), (38, 1), (56, 12))), (-120, ((6, 0), (20, -10), (40, -3), (52, -14), (68, -6)))):
        pts = []
        for f, da in path:
            a, fr = math.radians(a0 + da), math.radians(f)
            pts.append(Vector((math.sin(a) * .398 * math.cos(fr), math.cos(a) * .398 * math.cos(fr), lerp(.02, -.406, math.sin(fr)))))
        d.add(vm.tube(pts, .008, 4), gold)
    # The gown: a tall bell, glazed, three painted bands and a gold foot.
    g = s.on("_gown")
    prof = [(.215, .06), (.200, .0), (.215, -.08), (.270, -.20), (.345, -.34), (.405, -.47), (.420, -.55), (.395, -.575)]
    g.add(vm.lathe(prof[::-1], 30, False, False), silk.fade(["D8D2F0", "FFFFFF"], -.58, -.10))
    g.add(vm.lathe([(.02, -.545), (.39, -.565)], 24), "6A5FA8")
    for y, r, t, c in ((.0, .205, .016, gold), (-.565, .412, .017, gold), (-.47, .410, .011, lilac), (-.255, .305, .010, lilac)):
        g.add(vm.torus(r, t, 30, 5), c, tr(0, y, 0))
    for i in range(12):
        a = 2 * math.pi * i / 12
        q = tr(math.sin(a) * .378, -.375, math.cos(a) * .378) @ rot(y=math.degrees(a)) @ rot(x=-27)
        for j in range(3):
            g.add(vm.moved(vm.ellipsoid(.016, .044, .005, 6, 4), rot(z=-38 + 38 * j) @ tr(0, .040, 0)), lilac + "n", q)
        g.add(vm.ellipsoid(.012, .012, .010, 6, 3), gold, q)
    # A sash of gold under the eye, a rose at its knot.
    d.add(vm.tube([Vector((math.sin(a) * .355, -math.cos(a) * .355 + .0, .16 + .02 * math.cos(a * 3))) for a in [math.radians(x) for x in range(-100, 101, 20)]], .013, 5), gold)
    # Tall wings.
    white_f = lambda ln: nw.plume(ln, "FFFFFF", "BDB3EA", "FFFFFF", .35, 1.0)
    for i, q in enumerate((-1, 1)):
        p = s.on("_fins[%d]" % i)
        m = tr(.02 * q, .02, -.07) @ rot(y=20 * q)
        w.feathered(p, q, [
            (8, -34, 74, .40, .58, .125, ((.05, -.04), (.25, .28)), white_f, -.030),
            (6, -20, 70, .25, .34, .105, ((.05, .0), (.22, .27)), lambda ln: nw.plume(ln, "FFFFFF", "DCD5F6", "FFFFFF", .3, 1), .0),
            (5, -6, 66, .14, .18, .085, ((.05, .02), (.19, .25)), "EDBE52m", .026),
        ], m, arm=([(0, 0, .02), (.10, .10, .035), (.19, .22, .035), (.27, .32, .01)], .034, "FFFFFF"))
        s.on("_fins[%d]" % i).add(vm.moved(vm.tube([Vector((.09 * q, .06, .075)), Vector((.18 * q, .19, .075)), Vector((.26 * q, .30, .05))], .014, 5), m), "team")
        s.on("_fins[%d]" % i).add(vm.moved(vm.tube([Vector((.09 * q, .06, -.065)), Vector((.18 * q, .19, -.070)), Vector((.26 * q, .30, -.060))], .018, 5), m), "team")
    hands(s, "FFFFFF", "F1ECFF")
    # A gold halo with rays, on a slim stem.
    a = s.on("_antenna")
    a.add(vm.lathe([(.07, -.03), (.055, .0), (.020, .03), (.012, .10), (.0, .13)], 12), gold)
    h = s.on("_halo")
    h.add(vm.torus(.200, .017, 30, 6), gold, rot(x=8))
    h.add(vm.torus(.168, .007, 28, 4), "FFE8AEg", rot(x=8))
    for i in range(16):
        ln = .095 if i % 2 == 0 else .055
        h.add(k.shard([(-.012, 0, 0), (.012, 0, 0), (0, ln, 0), (0, .01, .008), (0, .01, -.008)], 0), gold, rot(x=8) @ rot(y=22.5 * i) @ tr(0, 0, .205) @ rot(x=90), flat=True)
    for i in range(3):
        at = s.on("_motes[%d]" % i)
        at.add(vm.lathe([(.0, -.055), (.030, -.050), (.040, -.018), (.026, .012), (.014, .030), (.0, .034)], 9), "FFFFFF", tr(.60, 0, 0))
        at.add(vm.torus(.036, .007, 10, 4), gold, tr(.60, -.045, 0))
        at.add(vm.ellipsoid(.016, .016, .016, 6, 4), "FFE8AEg", tr(.60, -.062, 0))


# ------------------------------------------------------------------ form 3

def light(s):
    gold = "FFCF62m"
    d = s.on("_drone")
    glow = lambda co: silk.blend(silk.rgb("F0C878"), silk.rgb("FFFBEC"), smoothstep(-.40, .25, co[1]))
    ball(d, glow)
    brow(d, glow, gold)
    # A sunburst round the eye.
    for i in range(16):
        ln = .15 if i % 2 == 0 else .09
        a = 2 * math.pi * i / 16
        base = Vector((math.sin(a) * .275, math.cos(a) * .275 + .03, .315))
        d.add(k.shard([(-.022, 0, 0), (.022, 0, 0), (0, ln, .0), (0, .012, .018), (0, .02, -.012)], 0), gold if i % 2 == 0 else "FFF0C0g", tr(*base) @ rot(z=-math.degrees(a)) @ rot(x=38), flat=True)
    # Gold filigree over the back of the ball.
    for i in range(8):
        a = 2 * math.pi * i / 8
        d.add(vm.tube([Vector((math.sin(a + .22 * math.sin(f * 2.2)) * .398 * math.cos(f), math.cos(a + .22 * math.sin(f * 2.2)) * .398 * math.cos(f), lerp(.02, -.408, math.sin(f)))) for f in [math.radians(x) for x in (12, 30, 48, 66, 82)]], .009, 4, [.012, .011, .009, .008, .005]), gold)
    # The gown is loose feathers of light, long in the middle.
    g = s.on("_gown")
    for row, (n, y, r, ln, wd, fl) in enumerate(((11, -.06, .17, .56, .17, 14), (13, .0, .205, .38, .13, 24), (13, .05, .235, .22, .105, 34))):
        for i in range(n):
            a = 360 / n * (i + .5 * (row % 2))
            f = nw.feather(ln * (1 - .10 * (i % 2)), wd, bend=.05, cup=.10, ridge=.08, thick=.008)
            g.add(f, nw.plume(ln, ("FFE6A8", "FFF0C8", "FFFFFF")[row], ("FFFDF2", "FFF8E0", "FFE9B4")[row], "FFFFFF", .2, 1), nw.hang((math.sin(math.radians(a)) * r, y, math.cos(math.radians(a)) * r), a, fl))
    g.add(vm.torus(.235, .018, 28, 6), gold, tr(0, .055, 0))
    # Six wings: soft white, lit gold along the tips.
    soft = lambda a, c: (lambda ln: nw.plume(ln, a, c, "FFFFFF", .30, 1.0))
    sets = (("_fins", (0, 0, -.07), 14, [(6, -24, 40, .56, .60, .150, ((.05, -.05), (.23, .12)), soft("FFF6DC", "FFC860"), -.03), (4, -12, 38, .32, .36, .120, ((.05, -.02), (.20, .12)), "FFE3A0g", .0)], [(0, 0, .02), (.12, .05, .035), (.26, .14, .02)]),
            ("_up", (0, 0, 0), 12, [(6, 44, 92, .46, .58, .140, ((.02, -.02), (.10, .22)), soft("FFF6DC", "FFC860"), -.03), (4, 48, 88, .28, .32, .115, ((.02, .0), (.08, .20)), "FFE3A0g", .0)], [(0, 0, .02), (.05, .12, .03), (.11, .25, .015)]),
            ("_low", (0, 0, 0), 12, [(5, -84, -40, .50, .56, .135, ((.0, -.06), (.17, -.03)), soft("FFF6DC", "FFC860"), -.03), (3, -74, -44, .30, .32, .110, ((.02, -.03), (.14, -.01)), "FFE3A0g", .0)], [(0, 0, .02), (.08, -.02, .03), (.18, -.04, .015)]))
    for name, at, yaw, tiers, arm in sets:
        for i, q in enumerate((-1, 1)):
            p = s.on("%s[%d]" % (name, i))
            m = tr(*at) @ rot(y=yaw * q)
            w.feathered(p, q, tiers, m, arm=(arm, .030, "FFE9B0g"))
            bar = [Vector((x * q, y, z)) for x, y, z in arm]
            p.add(vm.moved(vm.tube([v + Vector((0, .02, -.058)) for v in bar], .016, 5), m), "team")
            if name == "_fins":
                p.add(vm.moved(vm.tube([v + Vector((0, .02, .040)) for v in bar], .013, 5), m), "team")
    # A halo of eight open hands.
    h = s.on("_hands")
    for i in range(8):
        w.hand(h, rot(z=45 * i + 22.5) @ tr(0, .455, 0) @ rot(x=6), 1.30, "FFE6A6g", gold)
    h.add(vm.moved(vm.torus(.440, .011, 40, 5), rot(x=90)), gold)
    hands(s, "FFF6DC", "FFF0C8", glow=True)
    o = s.on("_halo")
    o.add(vm.torus(.175, .014, 28, 6), "FFF0C0g", rot(x=8) @ tr(0, .03, 0))
    for i in range(3):
        f = nw.feather(.17, .070, cup=.1, ridge=.1, bend=.03)
        s.on("_motes[%d]" % i).add(f, "FFF0C0g", tr(.60, .08, 0) @ rot(y=60, z=14))
    # Lit from within: every painted feather holds a little light of its own.
    for piece in s.b.pieces:
        if piece["role"].startswith("rgb:FFFFFF") and "bright" not in piece["role"]:
            piece["role"] = piece["role"].replace("rgb:FFFFFF", "rgb:FFFFFF+bright", 1)
