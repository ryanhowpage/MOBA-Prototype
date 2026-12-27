"""Queen Of Dreams (Flagship): Torpor, in three forms.

1 Gray Sleeper: a plain gray moth wrapped in its own wings like a blanket, a
  tasseled nightcap (`_crown`, `_cap_tip`) and a bedside candle (`_key`). The
  blanket keeps to the body and follows the wing pivots part of the way.
2 First Dream: the wings are open and carry a painted moon, soft hills and
  paper clouds; silk pillows at the ruff, a silver key.
3 The Whole Night: four wings that are windows into dreams (a whale over
  rooftops, a stair to the moon, a lit door on an island, a train across the
  stars), a crescent crown and a train of night silk (`_train`, `_train_end`).
"""

import math

import bmesh
import vm
from skinkit import Skin
from skins import _night_wings as nw, _plumage as pl, _sails as sl, _silk as sk
from vm import Vector, lerp, rot, scl, smoothstep, tr
from voyagers import o6kit as k

SILVER, SILVER_HI = "B9B4CE", "E9E5F6"
CREAM, LIT, MOON = "FFF6E2", "FFE3A0g", "FFF0C8"


def polar(deg, r, y, squash=.95, cz=0.0):
    a = math.radians(deg)
    return Vector((math.sin(a) * r, y, math.cos(a) * r * squash + cz))


def profile(rows, t):
    x = min(max(t, 0), 1) * (len(rows) - 1)
    i = min(int(x), len(rows) - 2)
    return [lerp(p, q, x - i) for p, q in zip(rows[i], rows[i + 1])]


# ------------------------------------------------------------------ form 1

class Blanket:
    """Half of the blanket: rows (y, radius) from the top, from angle a0 at the
    front to a1 behind her, with soft folds."""

    def __init__(self, side, rows, a0, a1, folds, deep, spread=0.0, cz=-.02):
        self.side, self.rows, self.a0, self.a1, self.folds, self.deep, self.spread, self.cz = side, rows, a0, a1, folds, deep, spread, cz

    def at(self, u, t, lift=0.0):
        y, r = profile(self.rows, t)
        a = lerp(self.a0 + self.spread * t, self.a1, u)
        wave = math.cos(u * 2 * math.pi * self.folds + 1.7 * t)
        r += self.deep * smoothstep(.12, .9, t) * wave + lift
        y -= .030 * smoothstep(.6, 1, t) * wave
        p = polar(a, r, y, .97, self.cz)
        p.x *= self.side
        return p

    def sheet(self, us, ts, h0, h1):
        g = [[[self.at(u, t, h) for t in ts] for u in us] for h in (h1, h0)]
        if self.side < 0:
            g = [c[::-1] for c in g]
        return nw.closed(*g)

    def edge(self, line, r, segs=6):
        return vm.tube([self.at(u, t, .004) for u, t in line], r, segs)


def follow(s, i, kind):
    """The blanket moves with her body and about a third of the way with a
    wing, so that it stirs when the wings beat and never cuts through her."""
    t = s.b.bone("torso")
    root, tip = (("_wing_f[%d]", "_tip_f[%d]"), ("_wing_h[%d]", "_tip_h[%d]"))[kind]
    r, e = s.b.bone(root % i), s.b.bone(tip % i)

    def rule(co):
        low = smoothstep(.55, -.35, co[1])
        return {t: 1 - .16 - .22 * low, r: .16 + .10 * low, e: .12 * low + 1e-4}
    return s.on("torso", rule)


def sleeper(s):
    wool, light, dark, deep = "A7A1A6", "CFC9C6", "8B8590", "6E6876"
    for i, side in ((0, 1), (1, -1)):
        # The hind wings: the long under layer.
        pen = follow(s, i, 1)
        q = Blanket(side, [(.10, .350), (-.12, .375), (-.42, .395), (-.86, .425)], 24, 181 if side > 0 else 178, 4, .022, 6)
        us, ts = [j / 20 for j in range(21)], [j / 6 for j in range(7)]
        pen.add(q.sheet(us, ts, -.012, .012), k.fade(deep, "9A949C", -.90, -.25, 1))
        pen.add(q.edge([(j / 22, 1.0) for j in range(23)], .017), light)
        # The fore wings: over the shoulders, down to the hips.
        pen = follow(s, i, 0)
        w = Blanket(side, [(.735, .175), (.700, .235), (.635, .300), (.530, .352), (.350, .388), (.080, .410), (-.18, .438), (-.44, .485)], 17 if side > 0 else 22, 184 if side > 0 else 176, 5, .034, 10)
        us, ts = [j / 30 for j in range(31)], [0, .10, .22, .36, .52, .68, .84, 1.0]
        a, c, d = nw.hexes(wool), nw.hexes(light), nw.hexes(dark)

        def paint(co):
            t = (.735 - co[1]) / 1.17
            col = nw.mix(c, a, smoothstep(0, .22, t))
            col = nw.mix(col, d, .85 * smoothstep(.55, .95, t))
            deg = abs(math.degrees(math.atan2(co[0], co[2] + .02)))      # darker down in the folds
            u = (deg - w.a0 - 10 * t) / (w.a1 - w.a0 - 10 * t)
            return tuple(nw.mix(col, nw.hexes(deep), .65 * smoothstep(.2, .6, t) * smoothstep(.1, -.9, math.cos(u * 2 * math.pi * w.folds + 1.7 * t))))
        pen.add(w.sheet(us, ts, -.013, .013), paint)
        # A moth's quiet markings: two wavy bands and a gray eye spot.
        for t0, t1, col in ((.40, .425, deep), (.725, .765, light)):
            pen.add(w.sheet([j / 30 for j in range(31)], [t0, t1], .012, .017), col + "n")
        for u in (.24, .60):
            for r, col, h in ((.062, deep, .018), (.044, light, .022), (.022, "4A4552", .026)):
                c0 = w.at(u, .575, 0)
                nrm = Vector((c0.x, 0, c0.z + .02)).normalized()
                pen.add(vm.moved(sk.badge([(r * math.cos(g * math.pi / 6), r * 1.15 * math.sin(g * math.pi / 6)) for g in range(12)], .006), k.place(c0 + nrm * (h - .004), nrm)), col + "n")
        # Rolled margins, and the light sewn along them.
        pen.add(w.edge([(0, j / 14) for j in range(15)] + [(j / 26, 1.0) for j in range(1, 27)], .021), light)
        pen.add(w.sheet([j / 30 for j in range(31)], [.905, .930], .010, .022), "team")
        pen.add(w.sheet([.045, .075], [.12 + .06 * j for j in range(14)], .010, .022), "team")
    t = s.on("torso")
    # The rolled top of the blanket, round her neck.
    roll = [polar(a, .205 + .012 * math.sin(a * .09), .700 + .020 * math.cos(math.radians(a)) + .008 * math.sin(a * .13), .97, -.02) for a in range(20, 341, 16)]
    t.add(vm.tube(roll, .052, 8, [.034] + [.054] * (len(roll) - 2) + [.034]), k.fade(dark, light, .65, .75, 1))
    # Plain fur at the opening.
    nw.ruff(t, [(.560, .185, .165, 9, .15, .046, 52, -70, 70), (.640, .150, .130, 9, .15, .046, 38, -80, 80)], [("8B8590", "DAD4CF"), ("9A949A", "E6E0DA")], 3)
    s.light("torso", (0, .470, -.425), .15, high=.05)
    ends(s, light, dark)
    nightcap(s)
    candle(s)
    lids(s, .47, "8F8992", "CFC9C6")


def ends(s, light, dark):
    """The blanket's trailing corner, with a fringe."""
    lo = s.b.bone("_train_end")
    p = s.on("_train", lambda co, up=s.b.bone("_train"): {up: 1 - (w := smoothstep(-.20, -.52, co[1])), lo: w} if co[1] < -.20 else {up: 1.0}, like="torso")
    p.w = (lambda up: lambda co: {up: 1 - smoothstep(-.12, -.62, co[1]), lo: smoothstep(-.12, -.62, co[1])})(s.b.bone("_train"))
    pts = [Vector((0, -.38, -.40)), Vector((.02, -.62, -.445)), Vector((.0, -.84, -.50)), Vector((-.01, -.97, -.60))]
    p.add(sk.streamer(pts, (1, 0, 0), [.30, .34, .30, .22], .022), k.fade("9A949C", dark, -.95, -.4, 1))
    for i in range(6):
        x = -.09 + .036 * i
        p.add(vm.tube([Vector((x, -.965, -.60)), Vector((x * 1.1, -1.00, -.635)), Vector((x * 1.15, -1.015, -.675))], .010, 4, [.010, .010, .005]), light)


def nightcap(s):
    path = [Vector(q) for q in ((0, .135, -.040), (0, .225, -.055), (0, .315, -.065), (.010, .385, -.075), (.055, .450, -.105), (.130, .455, -.150), (.195, .390, -.180), (.225, .285, -.190))]
    r = [.142, .134, .108, .084, .064, .050, .040, .028]
    from skinkit import curve
    fine = curve(path, 4)
    n = len(fine) - 1
    rr = [lerp(r[min(int(i / n * 7), 6)], r[min(int(i / n * 7), 6) + 1], i / n * 7 - min(int(i / n * 7), 6)) for i in range(n + 1)]
    a, b = nw.hexes("5F5870"), nw.hexes("E2DCD6")

    def stripes(co):
        q = Vector(co) + Vector((0, .17, 0))
        j = min(range(n + 1), key=lambda i: (fine[i] - q).length_squared)
        return tuple(a if (j // 2) % 2 else b)
    low, tip = s.b.bone("_crown"), s.b.bone("_cap_tip")
    p = s.on("_crown", lambda co: {low: 1 - (w := smoothstep(.17, .27, co[1] + co[0])), tip: w})
    p.add(vm.tube([q - Vector((0, .17, 0)) for q in fine], .1, 14, rr), stripes)
    # The folded brim.
    p.add(vm.moved(vm.torus(.140, .030, 20, 7), tr(0, -.030, -.040) @ rot(x=-10) @ scl(1, 1.25, 1)), "D6D0CC")
    e = s.on("_cap_tip")
    sk.tassel(e, Vector((.225, .29, -.19)) - Vector((0, .37, -.07)), .17, .030, k.fade("CFC6B8", "FFF6E2", -.16, -.26, 1), "C9A45Am", 9)


def candle(s):
    p = s.on("_key")
    brass = "C9A45Am"
    p.add(vm.lathe([(.001, -.150), (.060, -.150), (.092, -.128), (.098, -.118), (.090, -.116), (.058, -.136), (.001, -.138)], 18), brass)
    p.add(vm.moved(vm.torus(.030, .008, 12, 5), tr(.118, -.124, 0) @ rot(x=90)), brass)
    p.add(vm.lathe([(.034, -.140), (.036, -.100), (.030, -.096)], 12, ), brass)
    p.add(vm.lathe([(.026, -.120), (.026, -.006), (.022, .004), (.012, .000), (.001, -.002)], 12), "FFF3DC")
    for a, h in ((30, .030), (150, .055), (260, .040)):     # drips
        d = polar(a, .026, 0, 1)
        p.add(vm.tube([d + Vector((0, .000, 0)), d * 1.1 + Vector((0, -h * .6, 0)), d * 1.05 + Vector((0, -h, 0))], .006, 4, [.005, .006, .008]), "FFF9EC")
    p.add(vm.tube([Vector((0, 0, 0)), Vector((.002, .022, 0))], .0032, 4), "2A2430")


def lids(s, open_, low, high):
    """Heavy lids over the tops of her eyes."""
    h = s.on("head")
    for side in (1, -1):
        bm = vm.ellipsoid(.0865, .1035, .0785, 14, 10)
        bmesh.ops.bisect_plane(bm, geom=[*bm.verts, *bm.edges, *bm.faces], plane_co=(0, .1 * (open_ * 2 - 1), 0), plane_no=Vector((.12 * side, 1, -.30)).normalized(), clear_inner=True)
        bmesh.ops.holes_fill(bm, edges=[e for e in bm.edges if e.is_boundary])
        h.add(bm, k.fade(low, high, .06, .19, 1), tr(.105 * side, .085, .078) @ rot(y=24 * side))


# ------------------------------------------------------------------ forms 2 and 3

def moved(pts, x, y, size=1.0, turn=0.0, flip=1):
    c, n = math.cos(math.radians(turn)), math.sin(math.radians(turn))
    return [(x + size * (flip * a * c - b * n), y + size * (flip * a * n + b * c)) for a, b in pts]


def crescent(r, thick=.46, n=9, open_=70):
    """A crescent whose horns point to +X."""
    out = [(r * math.cos(t), r * math.sin(t)) for t in (math.radians(open_ + (360 - 2 * open_) * i / n) for i in range(n + 1))]
    hx, hy = r * math.cos(math.radians(open_)), r * math.sin(math.radians(open_))
    deep = -r + 2 * r * thick
    inner = []
    for i in range(1, n):
        f = 1 - 2 * i / n
        inner.append((hx + (deep - hx) * (1 - f * f) ** .5 if abs(f) < 1 else hx, hy * f))
    return out + inner[::-1]


def cloud(w, h):
    """A paper cloud: a flat foot and four round heads."""
    out = [(-w * .5, 0)]
    for cx, r in ((-.33, .17), (-.08, .27), (.20, .22), (.40, .13)):
        out += [(w * (cx + r * math.cos(math.radians(a))), h * (.16 + 1.9 * r * math.sin(math.radians(a)) * 1.55)) for a in (150, 105, 60, 25)]
    return out + [(w * .52, 0)]


def paper(w, pts, color, lift, border=None, grow=1.12):
    """A cut-out with a pale paper edge showing behind it."""
    if border:
        cx, cy = sum(p[0] for p in pts) / len(pts), sum(p[1] for p in pts) / len(pts)
        w.cut([(cx + (x - cx) * grow, cy + (y - cy) * grow) for x, y in pts], border, lift - .003)
    w.cut(pts, color, lift)


def sky(stops):
    """Paint by height on the wing."""
    cols = [nw.hexes(c) for _, c in stops]
    ys = [y for y, _ in stops]

    def at(y):
        for i in range(len(ys) - 1):
            if y <= ys[i + 1]:
                return nw.mix(cols[i], cols[i + 1], smoothstep(ys[i], ys[i + 1], y))
        return cols[-1]
    return at


ROWS = [.03, .18, .36, .54, .72, .88, 1.0]


def sheet(pen, side, kind, tint, rim, thick=.012, cup=.07, nu=31):
    w = sl.Sail(sl.FORE if kind == 0 else sl.HIND, cup=cup, veins=6 if kind == 0 else 5, scallop=.05, thick=thick)
    w.build(pen, side, tr(), lambda u, v: tint(w.flat(u, v).y), ROWS, nu if kind == 0 else nu - 4)
    w.rimmed(.0125, rim, 40, 5)
    return w


def dreaming(s):
    """Form 2: a child's painted sky, cut from paper."""
    fore = sky([(-.1, "FFE3D2"), (.25, "F3BFD6"), (.62, "B99AE0"), (1.12, "7E68C4")])
    hind = sky([(-.88, "8E7CC8"), (-.45, "C6A6E2"), (-.05, "F6CFDC")])
    for i, side, kind, pen in sl.each(s):
        w = sheet(pen, side, kind, fore if kind == 0 else hind, SILVER_HI + "m")
        if kind == 0:
            paper(w, moved(crescent(.185), .66, .74, 1, 25), MOON + "bn", .009, "B79BD8n", 1.0)
            w.dot(.60, .70, .012, "C9A05An", .013, 6)
            paper(w, moved(cloud(.52, .20), .40, .40, 1, 6), "FFFDF8bn", .010, "D9C6EEn", 1.13)
            paper(w, moved(cloud(.36, .15), .80, .30, 1, 14, -1), "FFF1F4bn", .009, "DDBFE6n", 1.13)
            for x, y, r in ((.90, .88, .045), (.52, .98, .030), (.40, .66, .034), (.88, .60, .030), (.24, .36, .026)):
                w.star(x, y, r, "FFF3C4bn", .008, 5, .45)
        else:
            hills = lambda y0, amp, ph, x0=.10, x1=.86: [(x, y0 + amp * math.sin(x * 9 + ph)) for x in [lerp(x0, x1, j / 12) for j in range(13)]]
            foot = [(.80, -.55), (.68, -.70), (.46, -.82), (.26, -.75), (.17, -.60)]
            w.cut([(.13, -.44)] + hills(-.40, .045, .4, .16, .80) + foot, "A58FD6n", .005)
            w.cut([(.15, -.53)] + hills(-.52, .04, 2.6, .18, .78) + foot[1:], "8A78C6n", .007)
            w.cut(hills(-.64, .03, 4.6, .24, .70) + foot[2:4], "6E5EAEn", .009)
            # A little house asleep on the hill.
            w.cut(moved([(-.045, 0), (.045, 0), (.045, .06), (-.045, .06)], .46, -.50), "FFF3E4bn", .010)
            w.cut(moved([(-.060, .058), (.060, .058), (0, .115)], .46, -.50), "9A5F9En", .011)
            w.cut(moved([(-.014, .012), (.014, .012), (.014, .045), (-.014, .045)], .46, -.50), "FFD98Agn", .013)
            paper(w, moved(cloud(.34, .14), .50, -.16, 1, -8), "FFFDF8bn", .010, "D9C6EEn", 1.13)
            for x, y, r in ((.72, -.18, .032), (.24, -.12, .024), (.74, -.36, .022)):
                w.star(x, y, r, "FFF3C4bn", .008, 5, .45)
        w.strip(.905, .932, .20, .74, "team", 18, lift=.009)
        socket(pen, side, kind, "F1E4F4", "B9A2DC")


def socket(pen, side, kind, light, dark):
    """Small pillow feathers over the joint."""
    for g, ln in ((74, .25), (42, .28), (8, .25)) if kind == 0 else ((-8, .20), (-42, .24), (-76, .20)):
        for z in (1, -1):
            nw.soft(pen, nw.feather(ln, .100, nw.BROAD, -.02, .10), nw.plume(ln, dark, light), scl(side, 1, 1) @ tr(0, 0, .015 * z) @ rot(z=g + 90) @ (rot(y=180) if z < 0 else rot()), (0, 0, 0))


WHALE = [(.30, .01), (.285, .075), (.22, .125), (.11, .150), (-.02, .135), (-.14, .090), (-.24, .050), (-.30, .055), (-.345, .115), (-.40, .150), (-.392, .085), (-.43, .035), (-.365, .025), (-.31, -.005), (-.21, -.045), (-.08, -.095), (.06, -.118), (.19, -.105), (.275, -.055)]
BELLY = [(.297, -.010), (.275, -.055), (.19, -.105), (.06, -.118), (-.08, -.095), (-.17, -.060), (-.04, -.060), (.10, -.062), (.21, -.040)]


def window_whale(w):
    # Rooftops along the lower margin, their windows lit.
    base = lambda x: lerp(-.055, .235, smoothstep(.30, 1.0, x))
    for q, (x, wd, h, roof) in enumerate(((.33, .12, .10, .07), (.45, .10, .16, .09), (.565, .12, .09, .06), (.69, .11, .17, .10), (.81, .11, .10, .07), (.92, .09, .15, .08))):
        y = base(x)
        w.cut([(x - wd / 2, y - .02), (x + wd / 2, y - .02 + .02), (x + wd / 2, y + h), (x - wd / 2, y + h)], "2E1748n" if q % 2 else "3C2058n", .006)
        w.cut([(x - wd * .64, y + h - .004), (x + wd * .64, y + h - .004), (x + wd * .10, y + h + roof), (x - wd * .10, y + h + roof)], "6A4E9An" if q % 2 else "7E5CA8n", .008)
        w.cut([(x + wd * .22, y + h + roof * .3), (x + wd * .42, y + h + roof * .3), (x + wd * .42, y + h + roof * 1.25), (x + wd * .22, y + h + roof * 1.25)], "4A3878n", .007)
        for j in (-1, 1):
            if (q + j) % 3:
                a, b = x + j * wd * .22, y + h * .52
                w.cut([(a - .013, b - .018), (a + .013, b - .018), (a + .013, b + .018), (a - .013, b + .018)], "FFD67Agn", .010)
    x, y, turn = .615, .670, 24
    paper(w, moved(WHALE, x, y, 1.02, turn), "8E80D8n", .012, "E9E2FFbn", 1.07)
    w.cut(moved(BELLY, x, y, 1.02, turn), "EFE8FFbn", .015)
    for j in range(3):
        f = -.075 - .010 * j
        w.cut(moved([(.26 - .02 * j, f + .035), (.05, f - .012 + .02), (.05, f - .018 + .02), (.26 - .02 * j, f + .029)], x, y, 1.02, turn), "9C8EDEn", .017)
    w.cut(moved([(.06, -.045), (.015, -.045), (-.05, -.150), (-.035, -.185), (.01, -.165)], x, y, 1.02, turn), "6E60BCn", .018)
    w.dot(*moved([(.205, .010)], x, y, 1.02, turn)[0], .013, "241A3An", .017, 7)
    for q, (a, b, r) in enumerate(((.12, .20, .024), (.09, .255, .018), (.155, .26, .020), (.05, .30, .013), (.19, .31, .014))):
        w.dot(*moved([(a, b)], x, y, 1.0, turn)[0], r, "F6F1FFbn", .010, 7)
    stars(w, ((.92, .98, .040), (.42, .84, .030), (.30, .52, .026), (.96, .52, .030), (.24, .24, .022)))


def stars(w, rows):
    for x, y, r in rows:
        w.star(x, y, r, "FFF3CCgn", .009, 4, .30)


def window_stair(w):
    paper(w, moved(crescent(.200, .44), .700, .800, 1, 150), "FFEFC0gn", .012, "9C86D8n", 1.0)
    # Steps that climb by themselves, each with a lit edge.
    a, b = Vector((.20, .03, 0)), Vector((.80, .545, 0))
    for j in range(9):
        t = j / 8
        x = lerp(a.x, b.x, t) + .07 * math.sin(t * math.pi) * -1
        y = lerp(a.y, b.y, t) + .06 * math.sin(t * math.pi)
        wd = lerp(.105, .070, t)
        w.cut([(x - wd, y - .010), (x + wd, y - .010), (x + wd * .8, y - .048), (x - wd * .8, y - .048)], "7A66BCn", .009)
        w.cut([(x - wd, y - .012), (x + wd, y - .012), (x + wd, y + .012), (x - wd, y + .012)], "F4EDFFbn", .011)
    for x, y, wd, f in ((.46, .66, .30, 1), (.90, .42, .26, -1), (.56, .10, .30, 1)):
        paper(w, moved(cloud(wd, wd * .42), x, y, 1, 8, f), "A996E0n", .007, "D8CCF6bn", 1.12)
    stars(w, ((.92, 1.00, .034), (.44, .86, .036), (.98, .68, .032), (.30, .48, .030), (.62, .34, .026), (.20, .28, .022)))


def window_door(w):
    # The sea, the door's light lying on it, and the island.
    w.cut([(.10, -.52), (.30, -.505), (.55, -.50), (.80, -.515), (.795, -.56), (.68, -.70), (.46, -.83), (.25, -.75), (.14, -.60)], "5E3694n", .005)
    for j, (y, wd) in enumerate(((-.590, .105), (-.635, .085), (-.680, .065), (-.725, .045))):
        w.cut([(.45 - wd, y), (.45 + wd, y), (.45 + wd * .8, y - .018), (.45 - wd * .8, y - .018)], "FFDC94gn", .008)
    w.cut([(.17, -.545), (.23, -.495), (.33, -.455), (.45, -.440), (.57, -.452), (.67, -.492), (.73, -.545), (.45, -.572)], "8674C6n", .009)
    w.cut([(.20, -.535), (.33, -.480), (.45, -.466), (.57, -.478), (.70, -.535), (.45, -.560)], "5E4EA2n", .011)
    # The door stands open; its light falls out.
    w.cut(moved([(-.092, 0), (.092, 0), (.092, .215), (.060, .262), (0, .282), (-.060, .262), (-.092, .215)], .45, -.485), "F1E9FFbn", .013)
    w.cut(moved([(-.068, 0), (.068, 0), (.068, .205), (.044, .240), (0, .256), (-.044, .240), (-.068, .205)], .45, -.485), "FFE19Agn", .015)
    w.cut(moved([(.068, 0), (.150, -.020), (.150, .222), (.068, .205)], .45, -.485), "9C5E9An", .016)
    w.dot(.584, -.390, .008, "FFE9B0bn", .019, 6)
    # A round tree beside it.
    w.cut(moved([(-.010, 0), (.010, 0), (.006, .13), (-.006, .13)], .285, -.480), "3A2C68n", .012)
    w.dot(.285, -.335, .062, "8E7CD2n", .014, 9)
    w.dot(.268, -.318, .030, "B4A4ECn", .016, 7)
    stars(w, ((.24, -.10, .028), (.52, -.09, .032), (.72, -.22, .030), (.66, -.36, .020), (.16, -.24, .020)))


def window_train(w):
    # A hill of cloud with the track on it, and the train going up it.
    def track(x):
        return -.545 + .20 * math.sin((x - .10) * 2.2)
    xs = [lerp(.17, .82, j / 10) for j in range(11)]
    w.cut([(x, track(x)) for x in xs] + [(x, track(x) - .020) for x in xs[::-1]], "F1E9FFbn", .009)
    for x in xs[1:-1:1]:
        w.cut([(x - .008, track(x) - .018), (x + .008, track(x) - .018), (x + .008, track(x) - .050), (x - .008, track(x) - .050)], "A996E0n", .008)
    def car(x, wd, pts, color, lift=.012):
        a = math.degrees(math.atan(.44 * math.cos((x - .10) * 2.2)))
        w.cut(moved([(p * wd, q) for p, q in pts], x, track(x), 1, a), color, lift)
        return a
    for j, x in enumerate((.255, .385)):
        car(x, .115, [(-.5, .018), (.5, .018), (.5, .105), (.42, .122), (-.42, .122), (-.5, .105)], "9A6CB8n" if j else "7E66C4n")
        car(x, .115, [(-.56, .108), (.56, .108), (.44, .132), (-.44, .132)], "F1E9FFbn", .014)
        for q in (-.30, 0, .30):
            car(x, .115, [(q - .10, .052), (q + .10, .052), (q + .10, .090), (q - .10, .090)], "FFDC8Agn", .015)
    # The engine: cab, boiler, chimney and lamp.
    x = .535
    car(x, .16, [(-.5, .018), (.42, .018), (.56, .012), (.50, .050), (.50, .092), (-.08, .092), (-.08, .150), (-.5, .150)], "5C4AA6n")
    car(x, .16, [(-.56, .148), (-.02, .148), (-.08, .170), (-.50, .170)], "F1E9FFbn", .014)
    car(x, .16, [(-.40, .085), (-.18, .085), (-.18, .132), (-.40, .132)], "FFDC8Agn", .015)
    car(x, .16, [(.20, .090), (.34, .090), (.40, .150), (.14, .150)], "F1E9FFbn", .013)
    a = math.degrees(math.atan(.44 * math.cos((x - .10) * 2.2)))
    w.dot(*moved([(.080, .070)], x, track(x), 1, a)[0], .017, "FFF0B8gn", .016, 8)
    for cx, r in ((.215, .017), (.295, .017), (.345, .017), (.425, .017), (.490, .021), (.545, .021), (.600, .015)):
        w.dot(cx, track(cx) + .016, r, "2A1E4Cn", .017, 8)
        w.dot(cx, track(cx) + .016, r * .45, "E9B64An", .019, 5)
    # Its smoke is paper.
    for q, (px, py, r) in enumerate(((.555, -.105, .026), (.505, -.070, .034), (.435, -.062, .042), (.350, -.078, .036), (.275, -.095, .026))):
        w.dot(px, py, r, "D8CCF6bn" if q % 2 else "F4EDFFbn", .010 + .002 * (q % 2), 9)
    paper(w, moved(cloud(.36, .14), .50, -.735, 1, 4), "8674C6n", .007, "C9BAF0n", 1.10)
    stars(w, ((.70, -.12, .030), (.78, -.30, .024), (.66, -.60, .026), (.32, -.60, .022), (.15, -.18, .020)))


def windows(s):
    fore = sky([(-.1, "8E50A8"), (.22, "613494"), (.62, "42246F"), (1.12, "2C1750")])
    hind = sky([(-.88, "4A2A7E"), (-.50, "8A4EA6"), (-.25, "562F8C"), (.1, "34195E")])
    show = {(0, 0): window_whale, (1, 0): window_stair, (0, 1): window_door, (1, 1): window_train}
    for i, side, kind, pen in sl.each(s):
        w = sheet(pen, side, kind, fore if kind == 0 else hind, SILVER_HI + "m", .014)
        # The window's frame: a second silver line inside the margin.
        n = 34
        for way in (1, -1):
            pen.add(vm.moved(vm.tube([w.at(j / n, .885, way * .008) for j in range(n + 1)], .0062, 4), w.place), SILVER + "mn")
        show[(i, kind)](w)
        w.strip(.925, .955, .18, .76, "team", 20, lift=.010)
        socket(pen, side, kind, "DCD4F6", "5A4A9E")


def pillow(wide, high, puff):
    """A silk pillow in the XY plane: round in the middle, its corners drawn out."""
    n = 6

    def at(i, j, way):
        x, y = i / n * 2 - 1, j / n * 2 - 1
        f = ((1 - x ** 4) * (1 - y ** 4)) ** .5
        q = 1 - .13 * (1 - x * x) * abs(y) ** 3 - .13 * (1 - y * y) * abs(x) ** 3
        return Vector((x * wide / 2 * q, y * high / 2 * q, way * (puff * f + .002)))
    return nw.closed(*[[[at(i, j, w) for j in range(n + 1)] for i in range(n + 1)] for w in (1, -1)])


def pillows(s):
    t = s.on("torso")
    silk = [("A080DC", "D9BEFA"), ("EE9CC2", "FFD9E4"), ("F6DDA8", "FFF6DC")]
    for q, (a, y, wd, r, lean, spin) in enumerate(((-34, .520, .235, .285, -30, 12), (36, .515, .245, .285, -30, -14), (88, .560, .250, .300, -38, 8), (-88, .565, .245, .300, -38, -8), (140, .600, .230, .270, -34, -12), (-140, .595, .235, .270, -34, 14), (0, .585, .185, .250, -34, 45), (180, .640, .200, .225, -30, 45))):
        lo, hi = silk[q % 3]
        m = tr(*polar(a, r, y)) @ rot(y=a) @ rot(x=lean) @ rot(z=spin)
        t.add(pillow(wd, wd * .82, .060), k.fade(lo, hi, -.03, .055, 2), m)
        for x, h in ((1, 1), (-1, 1), (1, -1), (-1, -1)):
            if (x + h + q) % 4 == 0 or h < 0:
                c = m @ Vector((x * wd * .5, h * wd * .41, 0))
                sk.tassel(t, c, .075, .013, "FFF0D6" if q % 3 else "9A84D0", "C9C4DAm", 5)


def silver_key(s):
    """The vault key grown up: a crescent for its bow."""
    p = s.on("_key")
    m = "D5D1E4m"
    p.add(vm.moved(sk.badge(crescent(.062, .42, 10), .018), tr(0, -.030, -.009) @ rot(z=90)), m)
    p.add(vm.tube([Vector((0, -.085, 0)), Vector((0, -.285, 0))], .013, 8), m)
    for y in (-.100, -.120):
        p.add(vm.moved(vm.torus(.016, .007, 10, 5), tr(0, y, 0)), m)
    for y, ln in ((-.225, .050), (-.250, .035), (-.275, .055)):
        p.add(k.bar(ln, .015, .014), m, tr(ln / 2, y, 0))
    star3(p, (0, -.022, 0), .026, "FFF0C0b")


def star3(pen, at, r, color, points=5, inner=.45, thick=.35, turn=0.0):
    """A puffed star facing front and back."""
    rim = [Vector((q * math.cos(a), q * math.sin(a), 0)) for q, a in ((r if i % 2 == 0 else r * inner, math.pi / 2 + math.pi * i / points) for i in range(points * 2))]
    bm = bmesh.new()
    ring = [bm.verts.new(v) for v in rim]
    for z in (1, -1):
        c = bm.verts.new((0, 0, z * r * thick))
        for i in range(len(ring)):
            bm.faces.new((c, ring[i], ring[(i + 1) % len(ring)]))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    pen.add(bm, color, tr(*at) @ rot(y=turn))


def hung(s, form):
    """The three stars on threads."""
    for i, (ln, r) in enumerate(((.20, .052), (.24, .046), (.17, .056))):
        p = s.on("_stars[%d]" % i)
        z = (.215, .215, .095)[i]
        lean = Vector(((.045, -.045, 0)[i], 0, z))
        p.add(vm.tube(sk.smooth([Vector((0, .015, -.02)), lean * .55 + Vector((0, .035, 0)), lean * .92 + Vector((0, -.020, 0)), lean + Vector((0, -.10, 0)), lean + Vector((0, -ln, 0))], 2), .0036, 4), SILVER_HI + "n")
        at = lean + Vector((0, -ln - r * .9, 0))
        if form == 2:
            star3(p, at, r, ("FFF6DEb", "E6D4F8b", "FFE6A8b")[i], 5, .48, .28)
        else:
            star3(p, at, r * 1.08, SILVER_HI + "m", 4, .34, .34)
            star3(p, at + Vector((0, 0, 0)), r * .62, "FFF0C0g", 4, .60, .85)


def paper_moon(s):
    """Form 2's crown: a slim silver band with a paper moon standing on it."""
    p = s.on("_crown")
    p.add(vm.moved(vm.torus(.120, .013, 24, 6), tr(0, .005, -.030) @ rot(x=-14)), "CFCAE0m")
    m = tr(0, .150, -.045) @ rot(x=-8) @ rot(z=90)
    p.add(vm.moved(sk.badge(crescent(.112, .42, 12), .018), m), "FFF0C8b")
    p.add(vm.moved(sk.badge(crescent(.112, .42, 12), .018), m @ rot(x=180)), "FFE7B4b")
    e = s.on("_cap_tip")
    star3(e, (0, -.020, .022), .036, "FFFBEEb", 5, .48, .3)


def moon_crown(s):
    """Form 3: a tall crescent, its horns up, and a star hung between them."""
    p = s.on("_crown")
    pearl = k.fade("CFC4EE", "FFFDF2", -.02, .24, 1)
    # A band of silver points.
    p.add(vm.moved(vm.torus(.124, .016, 26, 6), tr(0, .000, -.030) @ rot(x=-14)), "D5D1E4m")
    for a in (-128, -96, -64, 64, 96, 128, 160, -160, 180):
        c = polar(a, .126, .000 - .030 * math.cos(math.radians(a)) * -1 * .9, 1, -.030)
        p.add(vm.ellipsoid(.012, .036, .012, 6, 5), "EDEAF8m", tr(*c) @ tr(0, .026, 0))
    r, c = .168, Vector((0, .235, -.060))
    n = 20
    pts, rad = [], []
    for i in range(n + 1):
        t = i / n
        a = math.radians(lerp(40, -220, t))
        pts.append(c + Vector((r * math.cos(a), r * math.sin(a), 0)))
        rad.append(.004 + .040 * math.sin(math.pi * t) ** .8)
    p.add(vm.tube(pts, .04, 8, rad), pearl)
    p.add(vm.tube([q + Vector((0, 0, x + .004)) for q, x in zip(pts[3:-3], rad[3:-3])], .006, 4), "FFEFB8g")
    p.add(vm.tube([q - Vector((0, 0, x + .004)) for q, x in zip(pts[3:-3], rad[3:-3])], .006, 4), "FFEFB8g")
    e = s.on("_cap_tip", like="_crown")
    at = c + Vector((0, .035, 0))
    for x in (1, -1):
        horn = c + Vector((x * r * math.cos(math.radians(40)), r * math.sin(math.radians(40)), 0))
        e.add(vm.tube([horn, horn.lerp(at, .5) - Vector((0, .012, 0)), at], .0036, 4), SILVER_HI + "n")
    star3(e, at, .074, SILVER_HI + "m", 4, .34, .30)
    star3(e, at, .044, "FFF0C0g", 4, .6, .8)


def sash(s):
    """Form 2: a bow of night silk at her back, its two ends in `_train`."""
    p = train_pen(s)
    for side in (1, -1):
        loop = [Vector((0, .10, -.215)), Vector((side * .10, .165, -.275)), Vector((side * .185, .120, -.270)), Vector((side * .10, .070, -.260)), Vector((0, .095, -.225))]
        p.add(sk.streamer(loop, (0, 1, .15), [.05, .10, .12, .10, .05], .010), k.fade("9C86D8", "E9DCF8", .02, .20, 1))
        pts = [Vector((side * .02, .08, -.225)), Vector((side * .085, -.14, -.300)), Vector((side * .120, -.38, -.345)), Vector((side * .165, -.62, -.420)), Vector((side * .195, -.84, -.450))]
        p.add(sk.streamer(pts, (1, 0, -.25 * side), [.06, .13, .17, .20, .15], .010), k.fade("6E5EAE", "E9DCF8", -.80, .05, 1))
        for x, y, z, r in ((.105, -.30, -.352, .026), (.150, -.52, -.408, .032), (.185, -.72, -.452, .024)):
            star3(p, (x * side, y, z), r, "FFF3C4b", 5, .48, .42)
    p.add(vm.ellipsoid(.034, .040, .030, 8, 6), "FFF6E2", tr(0, .095, -.235))


def train_pen(s):
    up, lo = s.b.bone("_train"), s.b.bone("_train_end")

    def rule(co):
        w = smoothstep(-.28, -.62, co[1])
        return {up: 1 - w, lo: w} if 0 < w < 1 else {lo if w else up: 1.0}
    return s.on("_train", rule, like="torso")


def night_train(s):
    """Form 3: a wide train of night silk from her waist to the floor."""
    p = train_pen(s)
    rows = [(.170, .150, .130), (.060, .205, .195), (-.180, .285, .290), (-.450, .365, .380), (-.740, .465, .490), (-.960, .570, .630), (-1.055, .640, .780)]

    def at(u, t, lift=0.0):
        y, rx, rz = profile(rows, t)
        edge = abs(u * 2 - 1)
        a = math.radians(180 + lerp(-1, 1, u) * lerp(118, 74, t))
        f = 1 + .055 * smoothstep(.05, .6, t) * math.cos(u * 2 * math.pi * 7)
        y += .22 * edge ** 4 * smoothstep(.35, 1, t)         # swept up toward the front
        return Vector((math.sin(a) * (rx * f + lift), y, math.cos(a) * (rz * f + lift)))
    us, ts = [i / 42 for i in range(43)], [0, .10, .24, .40, .56, .72, .87, 1.0]
    grid = lambda h: [[at(u, t, h) for t in ts] for u in us]
    a, b, c = nw.hexes("341A5E"), nw.hexes("6A3AA0"), nw.hexes("D9A6DC")

    def paint(co):
        t = smoothstep(.15, -1.05, co[1])
        return tuple(nw.mix(nw.mix(a, b, t * 1.5), c, smoothstep(.78, 1.0, t)))
    p.add(nw.closed(grid(.008), grid(-.008)), paint)
    p.add(vm.tube([at(0, 1 - j / 7, .0) for j in range(7)][::-1] + [at(i / 44, 1.0, 0) for i in range(1, 44)] + [at(1, 1 - j / 7, 0) for j in range(7)], .013, 5), SILVER_HI + "m")
    p.add(nw.closed([[at(i / 44, t, .016) for t in (.900, .925)] for i in range(3, 42)], [[at(i / 44, t, .004) for t in (.900, .925)] for i in range(3, 42)]), "team")
    for q, (u, t, r) in enumerate(((.50, .30, .030), (.36, .42, .026), (.64, .44, .028), (.44, .58, .038), (.57, .66, .030), (.28, .66, .034), (.72, .64, .036), (.50, .80, .036), (.36, .80, .028), (.65, .81, .030), (.20, .82, .028), (.80, .80, .028))):
        c0 = at(u, t, .010)
        n = (at(u + .01, t) - at(u - .01, t)).cross(at(u, t + .01) - at(u, t - .01)).normalized()
        if n.dot(Vector((c0.x, 0, c0.z))) < 0:
            n = -n
        bm = sk.badge([(x * (r if j % 2 == 0 else r * .32), y * (r if j % 2 == 0 else r * .32)) for j, (x, y) in enumerate((math.cos(math.pi / 2 + math.pi * j / 4), math.sin(math.pi / 2 + math.pi * j / 4)) for j in range(8))], .006)
        p.add(vm.moved(bm, k.place(c0, n)), "FFF3CCgn" if q % 3 == 0 else SILVER_HI + "bn")
    # A silver girdle with a crescent clasp.
    s.on("torso").add(vm.moved(vm.torus(.172, .016, 28, 6), tr(0, .165, 0) @ scl(1, 1.3, .90)), "D5D1E4m")
    s.on("torso").add(vm.moved(sk.badge(crescent(.055, .42, 10), .018), tr(0, .165, .165) @ rot(z=90)), "FFF0C8b")


def moon_lamp(s):
    """Form 3: the moon she carries, on a ring where the key was."""
    p = s.on("_key")
    p.add(vm.moved(vm.torus(.026, .006, 14, 5), tr(0, -.026, 0) @ rot(x=90)), "D5D1E4m")
    p.add(vm.tube([Vector((0, -.052, 0)), Vector((0, -.090, 0))], .005, 5), "D5D1E4m")
    p.add(vm.ellipsoid(.078, .078, .078, 16, 11), k.fade("FFE3A8", "FFFBEE", -.24, -.10, 1), tr(0, -.166, 0))
    p.add(vm.moved(vm.torus(.082, .0055, 22, 4), tr(0, -.166, 0) @ rot(z=24)), "D5D1E4m")
    for a, b, r in ((20, 22, .020), (-28, -8, .015), (30, -30, .012), (-8, 36, .011)):
        d = rot(y=a) @ rot(x=-b) @ Vector((0, 0, .077))
        n = d.normalized()
        p.add(vm.moved(sk.badge([(r * math.cos(g * math.pi / 4), r * math.sin(g * math.pi / 4)) for g in range(8)], .003), tr(0, -.166, 0) @ k.place(d, n)), "FFD890gn")


def feelers(s, low, high):
    for name, side in (("_ant_l", 1), ("_ant_r", -1)):
        nw.feeler(s.on(name), [(0, -.02, -.01), (.050, .13, .055), (.140, .27, .085), (.255, .37, .075), (.350, .39, .035)], side, .012, 11, .085, (low, high))


def build(b, form=1):
    s = Skin(b, __file__, form)
    drop = ["wing", "key", 13, 4, 5, 6]
    s.body(drop=drop + [["tail", 2, 3, 7, 8, 9, 10, 11, 12], ["tail", 3], ["tail"]][form - 1])
    if form == 1:
        sleeper(s)
        return
    if form == 2:
        dreaming(s)
        pillows(s)
        silver_key(s)
        paper_moon(s)
        sash(s)
    else:
        windows(s)
        moon_crown(s)
        moon_lamp(s)
        night_train(s)
    hung(s, form)
