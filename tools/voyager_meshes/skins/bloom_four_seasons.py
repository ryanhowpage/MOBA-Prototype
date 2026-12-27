"""Four Seasons (Flagship): Bloom.

Spring: a mantle and an overskirt of blossom petals, cherry boughs from the
greenhouse. High Summer: a straw hat, sunflowers, broad leaves and boughs heavy
with ripe fruit. First Frost: the leaves have turned, the boughs are nearly
bare, and a white crown of frost sits on the hood. The robe, the sealed mask and
the glass dome stay Bloom's own.
"""

import math
import random

import vm
from skinkit import Skin
from vm import Vector, lerp, rot, scl, smoothstep, tr
from voyagers import o6kit as k

from skins import _court as court
from skins import _ice as ice
from skins import _night_wings as nw
from skins import _wild as wild


def build(b, form):
    s = Skin(b, __file__, form)
    c = (dict(edge="FFE3EC", lining="A04A6C", hood="FFD0DE", moss="8FBF5A", glove="FFF2E6", glass="EFC3CF"),
         dict(edge="FFE27A", lining="7A8A2C", hood="FFE27A", moss="6E9A34", glove="D9B070", glass="6E8A3A"),
         dict(edge="F2B24A", lining="5A1E10", hood="E88A34", moss="8A4A1C", glove="7A4A2C", glass="6A2A18"))[form - 1]
    special = {}
    for ids, w in (((101, 106), "edge"), ((102, 107, 155), "lining"), ((157, 158, 160, 161, 163, 164), "hood"), ((176,), "moss"), ((5, 6, 12, 13, 114, 116, 120, 122), "glove"), ((169,), "glass")):
        special.update({i: c[w] for i in ids})
    s.body(drop=[98, 99, 103, 104, 233, 51, 56, "@_can"], change=ice.recolor({}, special))
    (spring, summer, frost)[form - 1](s)
    court.slim(b, (.52, .58, .58)[form - 1], 60)


def ring(p, n, y, rx, rz, shape, look, flare, start=0.0, skip=None, cz=0.0):
    """Petals, leaves or feathers hung in a circle round the body; `skip` leaves
    out the angles it says yes to."""
    for i in range(n):
        a = 360 / n * i + start
        if skip and skip((a + 180) % 360 - 180):
            continue
        r = math.radians(a)
        p.add(shape(i), look(i) if callable(look) else look, nw.hang((math.sin(r) * rx, y, math.cos(r) * rz + cz), a, flare))


def bough(p, pts, r, bark):
    """A branch through `pts`; returns the smoothed line."""
    line = wild.smooth([Vector(v) for v in pts], 4)
    p.add(vm.tube(line, r, 6, [lerp(r, r * .28, i / (len(line) - 1)) for i in range(len(line))]), bark)
    return line


BOUGHS = (((0, -.02, .02), (.09, .20, -.03), (.13, .44, .0), (.25, .66, .02), (.33, .74, .06)),
          ((.13, .42, .0), (.24, .47, .03), (.36, .46, .05)),
          ((.10, .25, -.03), (.24, .26, -.02), (.34, .20, .03)))


def boughs(s, bark):
    """The same three-forked bough each side, on _branch_l and _branch_r."""
    out = []
    for name, q in (("_branch_l", 1), ("_branch_r", -1)):
        p = s.on(name)
        out.append((p, q, [bough(p, [(x * q, y, z) for x, y, z in pts], (.028, .018, .018)[i], bark) for i, pts in enumerate(BOUGHS)]))
    return out


def team(s):
    """Two knotted cords of team light over the mantle, and one on the dome's back."""
    for q in (1, -1):
        s.on("torso").add(vm.tube([(.10 * q, .755, .17), (.20 * q, .745, .13), (.29 * q, .715, .03), (.27 * q, .72, -.08)], .016, 5), "team")


def blossom(p, m, r, petal, heart="FFD24A", n=5, cup=-18):
    wild.bare(p, wild.flower(r, n, cup), petal, m)
    p.add(vm.ellipsoid(r * .24, r * .20, r * .24, 6, 4), heart + "n", m @ tr(0, r * .10, 0))


# ------------------------------------------------------------------ form 1

def spring(s):
    rnd = random.Random(4)
    pinks = ("FFA8C6", "FF7FAC", "FFD8E4")
    petal = lambda ln, wd: (lambda i: nw.feather(ln, wd, bend=.05, cup=.22, ridge=.05, thick=.010))
    look = lambda a, b, ln: (lambda i: ice.fade(b, a, -ln, 0))
    t = s.on("torso")
    # A mantle like an open blossom, three rows deep.
    ring(t, 9, .690, .200, .145, petal(.27, .21), look("F0588E", "FFB4CE", .25), 46, 20)
    ring(t, 9, .725, .165, .125, petal(.21, .18), look("FA7CA8", "FFD0DF", .20), 58, 0)
    ring(t, 8, .750, .125, .105, petal(.14, .13), look("FF9DBE", "FFF0F4", .13), 70, 22)
    team(s)
    # Petals round the hem, open in front for the apron.
    w = s.on("torso", court.legs(s.b))
    ring(w, 13, .235, .205, .165, petal(.60, .235), look("EE5F92", "FFC4D8", .55), 17, 0, lambda a: abs(a) < 28)
    ring(w, 13, .245, .220, .175, petal(.36, .19), look("FF94B8", "FFE8EF", .33), 24, 14, lambda a: abs(a) < 26)
    for name in ("arm_l", "arm_r"):
        ring(s.on(name), 7, -.36, .080, .085, petal(.15, .10), look("F582AC", "FFD6E3", .14), 34)
    # Cherry boughs, thick with blossom.
    for p, q, lines in boughs(s, "6A4038"):
        for line in lines:
            for i in range(3, len(line), 2):
                m = tr(*line[i]) @ rot(y=rnd.uniform(0, 360)) @ rot(x=rnd.uniform(-70, 70), z=-40 * q)
                blossom(p, m @ tr(0, .02, 0), rnd.uniform(.055, .085), rnd.choice(pinks))
            blossom(p, tr(*line[-1]) @ rot(x=50, z=-30 * q), .085, "FFE0EA")
        # Wisteria at the hips.
        h = s.on("_hang_l" if q > 0 else "_hang_r")
        h.add(vm.tube([(0, .02, 0), (.035 * q, -.02, .02), (.045 * q, -.34, .02)], .008, 4), "6E9A4A")
        for i in range(9):
            y = -.05 - .034 * i
            r = lerp(.052, .014, i / 8)
            for j in range(3):
                a = 2.1 * j + i
                h.add(vm.ellipsoid(r * .62, r * .70, r * .62, 6, 4), ("C9A2F2", "B384E8", "E2CCFA")[(i + j) % 3] + "n", tr(.045 * q + math.sin(a) * r * .7, y, .02 + math.cos(a) * r * .7))
    # A wreath on the hood.
    c = s.on("_crown")
    for i in range(11):
        a = math.radians(360 / 11 * i)
        at = Vector((math.sin(a) * .185, .055 - .035 * math.cos(a), math.cos(a) * .165))
        blossom(c, k.place(at, (math.sin(a), .55, math.cos(a))) @ rot(x=90), .068 if i % 2 else .052, pinks[i % 3])
        c.add(wild.leaf(.10, .045), wild.leaf_paint("5E9A3E", "A8D870", .10), k.place(at, (math.sin(a + .9), .1, math.cos(a + .9))))
    blossom(t, tr(0, .655, .235) @ rot(x=78), .085, "FF9DBE", cup=-26)


# ------------------------------------------------------------------ form 2

def fruit(p, at, r, kind):
    """One ripe fruit hanging from `at`, its leaf on top."""
    at = Vector(at)
    body = {"orange": ("FF9A2A", "FFC04A"), "plum": ("6A2E8C", "A45CC8"), "lemon": ("F2C81E", "FFF07A")}[kind]
    p.add(vm.ellipsoid(r, r * (1.25 if kind == "lemon" else 1.0), r, 9, 7), ice.fade(body[0], body[1], -r, r), tr(at.x, at.y - r * 1.05, at.z))
    p.add(wild.leaf(r * 1.7, r * .9), wild.leaf_paint("3E6E22", "8CC24A", r * 1.7), tr(*at) @ rot(y=at.x * 900) @ rot(x=20))


def sunflower(p, m, r):
    wild.bare(p, wild.flower(r, 11, -6), "FFC92E", m)
    wild.bare(p, wild.flower(r * .78, 9, -20), "FFE36A", m @ rot(y=14) @ tr(0, r * .05, 0))
    p.add(vm.ellipsoid(r * .40, r * .16, r * .40, 10, 5), "5A3216", m @ tr(0, r * .06, 0))
    p.add(vm.torus(r * .27, r * .045, 10, 4), "8A5426n", m @ tr(0, r * .19, 0))


def summer(s):
    rnd = random.Random(8)
    green = ("3E7424", "5E9630", "86B83E")
    leaf = lambda ln, wd: (lambda i: nw.feather(ln, wd, bend=.04, cup=.10, ridge=.20, thick=.010))
    look = lambda ln: (lambda i: ice.fade(("9CCB4C", "B8DC62", "84B83C")[i % 3], ("35641E", "4C8428", "3E7424")[i % 3], -ln, 0))
    t = s.on("torso")
    ring(t, 9, .690, .200, .145, leaf(.30, .19), look(.28), 48, 20)
    ring(t, 8, .735, .150, .115, leaf(.21, .14), look(.20), 62, 0)
    team(s)
    w = s.on("torso", court.legs(s.b))
    ring(w, 12, .235, .205, .165, leaf(.58, .20), look(.54), 19, 0, lambda a: abs(a) < 28)
    ring(w, 13, .245, .220, .175, leaf(.33, .13), lambda i: ice.fade("FFE27A", "E8A422", -.30, 0), 28, 14, lambda a: abs(a) < 26)
    for x, y, z, r, turn in ((.235, .765, .10, .115, (52, 38)), (-.255, .755, .07, .100, (48, -44)), (0, .660, .235, .085, (78, 0))):
        sunflower(t, tr(x, y, z) @ rot(y=turn[1]) @ rot(x=turn[0]), r)
    # Vines round the sleeves.
    for name, q in (("arm_l", 1), ("arm_r", -1)):
        p = s.on(name)
        p.add(vm.tube([Vector((math.sin(a) * .098, lerp(.02, -.36, a / 12), math.cos(a) * .102)) for a in [12 * i / 20 for i in range(21)]], .013, 5), "4C7A28")
        for i in range(6):
            a = 1.1 + 2 * i
            p.add(wild.leaf(.10, .055), wild.leaf_paint("3E6E22", "A8D45A", .10), k.place((math.sin(a) * .100, lerp(.02, -.36, a / 12), math.cos(a) * .104), (math.sin(a), -.4, math.cos(a))))
    # Boughs bent with fruit.
    kinds = ("orange", "plum", "lemon")
    for p, q, lines in boughs(s, "5E4426"):
        for j, line in enumerate(lines):
            for i in range(2, len(line), 1 if j else 2):
                p.add(wild.leaf(.15, .080), wild.leaf_paint(green[i % 3], "A8D45A", .15), tr(*line[i]) @ rot(y=rnd.uniform(-60, 60) + 90 * q) @ rot(x=rnd.uniform(-35, 25)))
            fruit(p, line[-1] - Vector((.01 * q, .0, 0)), .066, kinds[j])
            fruit(p, line[len(line) * 3 // 5], .054, kinds[(j + 1) % 3])
        h = s.on("_hang_l" if q > 0 else "_hang_r")
        h.add(vm.tube([(0, .02, 0), (.05 * q, -.03, .02), (.055 * q, -.12, .02)], .010, 5), "4C7A28")
        for row, n, r in ((0, 5, .050), (1, 5, .054), (2, 4, .040), (3, 3, .026), (4, 1, .0)):
            for i in range(n):
                a = 2 * math.pi * i / n + row
                h.add(vm.ellipsoid(.027, .029, .027, 6, 5), ("7A3AA8", "9A5CC8", "5E2A88")[(i + row) % 3] + "n", tr(.055 * q + math.sin(a) * r, -.09 - .045 * row, .02 + math.cos(a) * r))
        h.add(wild.leaf(.13, .11), wild.leaf_paint("3E6E22", "8CC24A", .13), tr(.05 * q, -.05, .03) @ rot(y=50 * q) @ rot(x=35))
    # The straw hat, a ribbon and a poppy-gold band of flowers.
    c = s.on("_crown")
    straw = lambda co: wild.ramp(["C98E34", "F4CE72", "E2B04C"], .5 + .5 * math.sin(math.hypot(co[0], co[2]) * 130))
    grid = []
    for i in range(33):
        a = 2 * math.pi * i / 32
        dip = .022 * math.cos(2 * a) + .012 * math.sin(3 * a)
        grid.append([Vector((math.sin(a) * r, y + dip * (r / .33) ** 2, math.cos(a) * r - .005)) for r, y in ((.185, .055), (.250, .040), (.310, .015), (.345, -.020))])
    c.add(court.sheet(grid, .014), straw)
    c.add(vm.lathe([(.195, .045), (.190, .13), (.165, .20), (.10, .235), (0, .240)], 24, False, False), straw)
    c.add(vm.lathe([(.199, .050), (.203, .058), (.200, .098), (.194, .102)], 24, False, False), "team")
    for i in range(5):
        a = math.radians(-60 + 30 * i)
        blossom(c, k.place((math.sin(a) * .205, .078, math.cos(a) * .205), (math.sin(a), .35, math.cos(a))) @ rot(x=90), .060, ("FFF6E0", "FFC92E", "FF9A5A")[i % 3], "8A5426", 7)


# ------------------------------------------------------------------ form 3

def frost(s):
    rnd = random.Random(12)
    turned = (("F2A62A", "C2481A"), ("E8702A", "9A2A14"), ("FFD05A", "D8822A"), ("C8401E", "7A1E12"))
    maple = lambda size: vm.moved(vm.slab(court.maple(), .030, 0), scl(size, size, size * .6))
    paint = lambda i, size: ice.fade(turned[i % 4][1], turned[i % 4][0], -.2 * size, .9 * size)
    fall = lambda ln, wd: (lambda i: nw.feather(ln, wd, bend=.06, cup=.08, ridge=.24, thick=.010))
    look = lambda ln: (lambda i: ice.fade(turned[i % 4][0], turned[i % 4][1], -ln, 0))
    t = s.on("torso")

    def coat(p, n, y, rx, rz, size, flare, start, skip=None):
        for i in range(n):
            a = 360 / n * i + start
            if skip and skip((a + 180) % 360 - 180):
                continue
            r = math.radians(a)
            p.add(maple(size), paint(i * 3 + n, size), nw.hang((math.sin(r) * rx, y, math.cos(r) * rz), a, flare) @ rot(z=180 + rnd.uniform(-16, 16)), flat=True)
    coat(t, 10, .690, .205, .150, .25, 44, 18)
    coat(t, 9, .728, .165, .125, .20, 56, 0)
    ring(t, 8, .752, .120, .100, fall(.13, .10), look(.12), 68, 22)
    team(s)
    w = s.on("torso", court.legs(s.b))
    ring(w, 12, .235, .205, .165, fall(.58, .21), look(.54), 17, 0, lambda a: abs(a) < 28)
    coat(w, 11, .200, .235, .190, .26, 26, 16, lambda a: abs(a) < 26)
    # Frost has caught the hem, the sleeves and the shoulders.
    hem = [(math.sin(math.radians(a)) * .355, -.325, math.cos(math.radians(a)) * .315) for a in range(30, 331, 15)]
    ice.icicles(w, hem, .13, 6, .015)
    for name, q in (("arm_l", 1), ("arm_r", -1)):
        p = s.on(name)
        p.add(ice.fringe(ice.oval(-.44, .098, .102, 16), ice.away, (0, 1, 0), .075, .012, True, .55), "F2FAFF")
        for i in range(5):
            a = math.radians(90 * q + (i - 2) * 48)
            p.add(maple(.13), paint(i + 1, .13), nw.hang((math.sin(a) * .090, -.06 - .05 * (i % 2), math.cos(a) * .092), math.degrees(a), 12) @ rot(z=180), flat=True)
    # Boughs all but bare: a last gold leaf at each fork, rime on the bark.
    for p, q, lines in boughs(s, "4A2E26"):
        for j, line in enumerate(lines):
            for e, i in enumerate((len(line) - 1, len(line) // 2)):
                p.add(maple(.16 - .03 * e), paint(j + e * 2, .16), tr(*line[i]) @ rot(y=30 * q, z=180 + rnd.uniform(-40, 40)), flat=True)
            up = [v + Vector((0, .017, 0)) for v in line[3:-1]]
            ice.bright(p, vm.tube(up, .015, 5, [lerp(.017, .007, i / len(up)) for i in range(len(up))]), "F4FBFF", ink=False)
        ice.icicles(p, [tuple(v - Vector((0, .012, 0))) for v in lines[1][4::2] + lines[2][4::2]], .10, 5 + q, .010)
        h = s.on("_hang_l" if q > 0 else "_hang_r")
        h.add(vm.tube([(0, .02, 0), (.045 * q, -.03, .02), (.050 * q, -.40, .02)], .007, 4), "5A3A28")
        for i in range(4):
            h.add(maple(.115), paint(i + (q > 0), .115), tr(.050 * q, -.07 - .10 * i, .026) @ rot(y=45 * q, z=180 + 25 * (-1) ** i), flat=True)
    # Snow on the greenhouse, and a cold bell under the chin.
    ice.snow(s.on("_dome"), [((0, .305, 0), (.150, .050, .150)), ((.09, .275, .05), (.09, .045, .09)), ((-.08, .270, -.06), (.10, .045, .09)), ((-.05, .275, .09), (.08, .04, .07))], cols=18, rows=7)
    t.add(vm.lathe([(.075, -.055), (.062, -.040), (.050, .015), (.030, .050), (0, .060)], 14, False, False), "CFE6F6m", tr(0, .640, .235))
    t.add(vm.ellipsoid(.020, .020, .020, 7, 5), "8FB8D8m", tr(0, .575, .235))
    t.add(maple(.14), "F2B24A", tr(0, .72, .225) @ rot(z=180, x=0), flat=True)
    # The crown of first frost.
    c = s.on("_crown")
    c.add(vm.torus(.190, .017, 24, 6), "DDF2FF", tr(0, .045, 0) @ rot(x=6) @ scl(1, 1, .92))
    for i in range(11):
        a = math.radians(360 / 11 * i)
        f = .5 + .5 * math.cos(a)
        ln = (.26 if i % 2 == 0 else .15) * lerp(.75, 1.0, f)
        at = Vector((math.sin(a) * .190, .040 - .02 * math.cos(a), math.cos(a) * .175))
        ice.crystal(c, at, (math.sin(a) * .34, 1, math.cos(a) * .34), ln, .030 if i % 2 == 0 else .022, "8CCBF2", "FFFFFF", 6, 30 * i)
        if i % 2 == 0:
            m = k.place(at + Vector((0, .0, 0)), (math.sin(a), .2, math.cos(a)))
            c.add(ice.snowflake(.070, .008, .010, ((.5, .36),), 6, 0), "FFFFFFb", m @ tr(0, 0, .022), flat=True)
