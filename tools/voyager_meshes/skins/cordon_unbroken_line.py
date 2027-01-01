"""Unbroken Line (Flagship): Cordon.

A militia guard who was told to hold. Form 1 is an iron hat, a quilted coat and a
plain plank shield with one painted chevron. Form 2 is a knight of the line:
plate, a blue surcoat, and ghosts of other shields locked on at both sides.
Form 3 is polished silver, and the giant knight they became stands behind them
as a bust of silver light.
"""

import math

import vm
from skins._court import cords, lame, legs, sheet, slim, Cloak, layered_cloak
from skins._spirit import Put, fade, flat, ghost, repaint
from skinkit import Skin, turned
from vm import Vector, lerp, rot, scl, smoothstep, tr
from voyagers import o6kit as k
from voyagers.cordon import BODY, HELM

LOOKS = {
    1: dict(coat="A98F66", seam="7E6845", iron="6C7178", dark="33383F", cloth="3F6D9E", trim="8A7048", light="DCE6EE"),
    2: dict(coat="2A4E86", seam="182E57", iron="AEB9C6", dark="2A3442", cloth="2D5CA6", trim="D8DEE6", light="E2EAF2"),
    3: dict(coat="1D3F8C", seam="10234F", iron="EDF2FA", dark="33456B", cloth="1F4DB4", trim="E9C878", light="F0F5FA"),
}
for _form, _look in LOOKS.items():  # polished bright in form 3, a metal before that
    _look["steel"] = _look["iron"] + ("m" if _form < 3 else "")


# ------------------------------------------------------------------ the shield

class Board:
    """The shield as a bent sheet: at(u, v) with u -1..1 across and v 0..1 from
    the top edge to the bottom one. A flat-topped shield that comes to a point."""

    def __init__(self, half=.325, top=.755, low=-.800, corner=-.22, arch=.03, bend=.95, face=.035):
        self.v = (half, top, low, corner, arch, bend, face)

    def y(self, u, v):
        half, top, low, corner, arch, _, _ = self.v
        a = abs(u)
        hi = top + arch * (1 - a * a)
        lo = lerp(low, corner, a ** 1.9)
        return lerp(hi, lo, v)

    def on(self, x, y, lift=0.0):
        half, _, _, _, _, bend, face = self.v
        n = Vector((2 * bend * x, 0, 1)).normalized()
        return Vector((x, y, face - bend * x * x)) + n * lift, n

    def at(self, u, v, lift=0.0):
        return self.on(u * self.v[0], self.y(u, v), lift)[0]

    def edge(self, n=10, lift=0.0, size=1.0):
        us = [i / n * 2 - 1 for i in range(n + 1)]
        side = [self.y(1, v) for v in (0, .33, .66)]
        pts = [self.at(u * size, 0 if size == 1 else .035, lift) for u in us]
        x = size
        pts += [self.at(x, v if size == 1 else max(v, .045), lift) for v in (.33, .66)]
        pts += [self.at(u * size, 1 if size == 1 else .965, lift) for u in us[::-1]]
        pts += [self.at(-x, v, lift) for v in (.66, .33)]
        return pts

    def plank(self, u0, u1, v0=0.0, v1=1.0, lift=0.0, thick=.04, cols=2, rows=1):
        return sheet([[self.at(lerp(u0, u1, i / cols), lerp(v0, v1, j / rows), lift) for j in range(rows + 1)] for i in range(cols + 1)], thick)

    def strip(self, line, wide, lift, thick=.012, x0=-.9, x1=.9, n=10):
        """A strip across it: line(x) is its middle height."""
        return sheet([[self.on(lerp(x0, x1, i / n), line(lerp(x0, x1, i / n)) + d, lift)[0] for d in (wide / 2, -wide / 2)] for i in range(n + 1)], thick)


def heater(size, n=5):
    """A small shield's outline, `size` tall."""
    half = size * .38
    pts = [(-half, size / 2), (half, size / 2)]
    low = [(half * math.cos(math.pi / 2 * i / n), size * (-.02 - .48 * math.sin(math.pi / 2 * i / n))) for i in range(n + 1)]
    pts += low + [(-x, y) for x, y in low[-2::-1]]
    return pts[::-1]


def shield(s, form):
    look, put = LOOKS[form], Put(s, "_shield")
    bd = Board()
    rim = [(.016, -.030), (.016, .020), (-.014, .020), (-.014, -.030)]
    if form == 1:
        # Six rough planks, no two the same, held by an iron rim and two bars.
        oak = ("8B6238", "7A532E", "97703F", "81592F", "8F683B", "755029")
        for i in range(6):
            u0, u1 = i / 3 - 1, (i + 1) / 3 - 1
            put(bd.plank(u0 + .012, u1 - .012, .012, .99, -.004 * (i % 2), .038, 2, 3), fade(oak[i], "C09A62" if i % 2 else "A8814D", -.8, 1.4), flat_=True)
        put(bd.plank(-.98, .98, .02, .975, -.030, .012, 6), "3C2A1A")
        for line in (.52, -.10):
            put(bd.strip(lambda x: line, .055, .010, .012, -.315, .315, 8), look["steel"], flat_=True)
            for i in range(5):
                p, n = bd.on(-.27 + i * .135, line, .014)
                put(vm.ellipsoid(.013, .013, .009, 6, 4), "9AA0A8m", k.place(p, n))
        # One painted chevron, worn thin.
        chev = lambda y: (lambda x: y - .62 * abs(x))
        for side in (-1, 1):
            put(bd.strip(chev(.40), .150, .006, .012, .002 * side, .300 * side, 6), "3F6D9E", flat_=True)
        put(k.sweep(bd.edge(), (0, 0, 1), [(.020, -.012), (.020, .010), (-.034, .012), (-.034, -.014)], True), look["steel"], flat_=True)
        boss = [(0, .062), (.034, .055), (.060, .034), (.074, .010), (.108, .006), (.108, -.006), (0, -.006)]
        p, n = bd.on(0, .205, .012)
        put(turned(boss, 14), "7C828Am", k.place(p, n) @ rot(x=90))
    else:
        steel, field = look["iron"], look["cloth"]
        put(bd.plank(-1, 1, 0, 1, 0, .040, 12, 6), fade(look["seam"], field, -.8, .5) if form == 2 else fade("B9CBEA", "F6F9FF", -.8, .4))
        # The line itself: three shields locked edge to edge, in light.
        big = .27 if form == 2 else .31
        for i, x in ((-1, -big * .74), (1, big * .74), (0, 0)):
            p, n = bd.on(x, .28 - .02 * abs(i), .008 if i else .020)
            m = k.place(p, n)
            put(k.plate(heater(big), .018, .004), look["trim"] + "m", m, flat_=True)
            put(k.plate(heater(big * .80), .012, .003), field if form == 3 else "1E3D74", m @ tr(0, 0, .009), flat_=True)
            put(vm.slab(heater(big * (.40 if i else .50)), .010, 0), look["light"] + "g", m @ tr(0, 0, .015), flat_=True)
        # A keel down the middle and a chevron: what is left of the plank shield.
        for y, w in ((-.02, .055), (-.17, .040)) if form == 2 else ((0, .050), (-.12, .038), (-.23, .028)):
            for side in (-1, 1):
                put(bd.strip(lambda x: y - .62 * abs(x), w, .008, .012, .002 * side, .300 * side, 5), (look["trim"] + "m") if w > .038 else look["light"] + "g", flat_=True)
        put(k.sweep(bd.edge(12), (0, 0, 1), [(.024, -.014), (.024, .012), (-.030, .014), (-.030, -.016)], True), (steel if form == 2 else look["trim"]) + "m", flat_=True)
        put(k.sweep(bd.edge(12, .004), (0, 0, 1), [(.006, .020), (.006, .028), (-.006, .028), (-.006, .020)], True), look["light"] + "g", flat_=True)
        for x in (-.285, .285):
            for y in (.68, .30, -.08):
                p, n = bd.on(x, y, .012)
                put(vm.ellipsoid(.014, .014, .010, 6, 4), "F2F6FBm", k.place(p, n))
        if form == 3:
            # Wings of steel at the shoulders of the shield and a crown on it.
            for side in (-1, 1):
                for i in range(3):
                    pts = [(0, 0), (.115 - .02 * i, .030), (.135 - .02 * i, .075), (.02, .052)]
                    put(vm.slab([(x * side, y) for x, y in (pts if side > 0 else pts[::-1])], .016, .003, 1), "F6FAFFm", tr(.205 * side, .660 - .070 * i, -.004) @ rot(y=24 * side), flat_=True)
            p, n = bd.on(0, .765, .004)
            put(vm.slab(heater(.13)[::-1] and heater(.13), .034, .005, 1), look["trim"] + "m", k.place(p, n), flat_=True)
            put(vm.slab(heater(.07), .044, 0), look["light"] + "g", k.place(p, n), flat_=True)
    # The hard light that wakes on a cast, a blade all round this shield's own edge.
    Put(s, "_light")(k.sweep(bd.edge(12, 0, 1.0), (0, 0, 1), [(.020, .020), (.020, .044), (-.026, .044), (-.026, .020)], True), "var:_light_mat", flat_=True)
    # Team light: a bar over the top of the face, and one on its back.
    put(bd.strip(lambda x: .700 if form == 1 else .665, .022, .012, .012, -.27, .27, 8), "team", flat_=True)
    put(k.block(.44, .030, .014, .004), "team", tr(0, .655, -.055), flat_=True)
    for y in (.59, -.06, -.40):
        put(k.block(.52 if y > -.3 else .40, .045, .022, .006), look["dark"] + "m", tr(0, y, -.056), flat_=True)


def wall(s, form):
    """Ghosts of the next shields in the line."""
    light = LOOKS[form]["light"]
    for name, inner in (("_wall_l", 1.0), ("_wall_r", 1.0), ("_wall_l2", .80), ("_wall_r2", .80)):
        put = Put(s, name)
        bd = Board(.235 * inner, .62 * inner, -.62 * inner, -.18 * inner, .02, 1.1, 0)
        put.spirit(bd.plank(-1, 1, 0, 1, 0, .010, 8, 6), ghost(.85 * inner, .1, -.66, -.05))
        put(vm.tube(bd.edge(8) + [bd.edge(8)[0]], .0075 * inner, 4), light + "g")
        for y in (.16, .06):
            for side in (-1, 1):
                put.spirit(bd.strip(lambda x: y * inner - .62 * abs(x), .036, .008, .006, .002 * side, .21 * inner * side, 4), ghost(1, .9))
        p, n = bd.on(0, .34 * inner, .010)
        put.spirit(vm.slab(heater(.20 * inner), .012, 0), ghost(1, .7), k.place(p, n))


# ------------------------------------------------------------------ the armor

def ring(ys, lift, d0=0, d1=360, cols=24, skin=BODY, wave=0.0, n=0, back=None):
    """A sheet round the body, quilted when `wave` > 0. `ys`, `lift` per row."""
    g = []
    for i in range(cols + 1):
        d = lerp(d0, d1, i / cols)
        q = wave * abs(math.cos(math.radians(d) * n)) if n else 0
        g.append([skin.around(d, y, (l if not callable(l) else l(d)) + q)[0] for y, l in zip(ys, lift)])
    return sheet(g, .012)


def body(s, form):
    look, b = LOOKS[form], s.b
    put, skirt = Put(s, "torso"), Put(s, "torso", legs(b))
    iron = look["iron"]
    if form == 1:
        # A quilted coat, a leather bib with one iron plate, a hood of mail.
        put(ring([.70, .60, .48, .34, .20, .10], [.012, .020, .022, .020, .014, .012], cols=48, wave=.012, n=8), fade("8C744E", "B79C70", .1, .7))
        skirt(lame(-178, 178, (.205, .165, .10), (.285, .260, -.30), .018, 48, scallop=.012), fade("6F5B3B", "A98F66", -.3, .1))
        put(BODY.sheet(-34, 34, [.66, .56, .42, .30], .040, .022, 9)[0], iron + "m")
        put(BODY.sheet(-38, 38, [.675, .66], .044, .026, 9)[0], "4A3826")
        for side in (-1, 1):
            pts, ns = zip(*[BODY.around(d, y, .046) for d, y in ((side * 26, .66), (side * 34, .73))])
            put(vm.ribbon(pts, ns, .05, .012), "4A3826")
            put(vm.ribbon(*zip(*[BODY.around(side * d, .32, .046) for d in range(30, 181, 15)]), .045, .012), "4A3826")
        for x, y in ((-.10, .60), (.10, .60), (-.085, .36), (.085, .36)):
            p, n = BODY.on(x, y, .046)
            put(vm.ellipsoid(.012, .012, .008, 6, 4), "B9BEC5m", k.place(p, n))
        # The hood: rows of mail over the collar.
        for i, (y, rx, rz) in enumerate(((.770, .165, .160), (.735, .200, .185), (.700, .235, .200))):
            put(vm.torus(1, .10, 26, 5), "7F868Fm", tr(0, y, -.005) @ scl(rx, .19, rz))
        # On the back: a bedroll, a pot and a spare strap instead of the generator.
        put(vm.moved(vm.cylinder(.062, .062, .36, 12, .012), rot(z=90)), "5C7650", tr(.18, .335, -.235))
        for x in (-.10, .10):
            put(vm.moved(vm.torus(.066, .009, 12, 5), rot(z=90)), "4A3826", tr(x, .335, -.235))
        put(vm.lathe([(.02, 0), (.070, .006), (.082, .05), (.074, .085), (.080, .092)], 12), "3E4349m", tr(-.10, .43, -.295) @ rot(x=-82))
        s.light("torso", (0, .60, -.245), .20)
    else:
        put(BODY.sheet(-88, 88, [.70, .60, .48, .37], [0] and .030, .024, 17)[0], look["steel"])
        put(BODY.sheet(92, 268, [.70, .56, .42, .33], .026, .022, 17)[0], look["steel"])
        for y0, y1, l in ((.385, .315, .028), (.325, .255, .024), (.265, .195, .022)):
            put(ring([y0, y1], [l - .006, l + .004], cols=28), fade(look["dark"] if form == 2 else "9FB2D6", iron, y1, y0), metal=form == 2)
        # A ridge down the breastplate and a glowing row on its edge.
        pts, ns = zip(*[BODY.on(0, y, .034) for y in (.69, .60, .50, .38)])
        put(vm.ribbon(pts, ns, .030, .020), look["trim"] + "m")
        for side in (-1, 1):
            pts, ns = zip(*[BODY.around(side * d, y, .036) for d, y in ((6, .53), (24, .575), (44, .625), (62, .665))])
            put(vm.ribbon(pts, ns, .022, .012), look["light"] + "g")
        # Skirt plates over a blue surcoat.
        skirt(lame(-178, 178, (.205, .162, .12), (.300, .275, -.44 if form == 2 else -.52), .014, 32, scallop=.0), fade(look["seam"], look["cloth"], -.5, .05))
        for d0, d1 in ((22, 76), (-76, -22), (100, 170), (-170, -100)):
            for i in range(3):
                y = .10 - .078 * i
                skirt(lame(d0, d1, (.222 + .020 * i, .180 + .024 * i, y), (.246 + .020 * i, .206 + .024 * i, y - .092), .016, 6), look["steel"])
            skirt(lame(d0, d1, (.264, .230, -.128), (.267, .233, -.146), .020, 6), look["trim"] + "m")
        # The gorget.
        put(vm.moved(turned([(.92, -.05), (1.10, -.055), (1.0, .05), (.86, .055)], 24), scl(.200, 1, .185)), look["steel"], tr(0, .745, -.005))
        put(vm.torus(1, .06, 26, 5), look["trim"] + "m", tr(0, .795, -.005) @ scl(.172, .18, .160))
    # The belt and its buckle, and the team light under it.
    put(vm.torus(1, .10, 28, 6), "4A3826" if form == 1 else look["dark"], tr(0, .10, 0) @ scl(.225 if form == 1 else .232, .32, .182 if form == 1 else .190))
    s.band("torso", (0, .155, 0), 1.0, (.226, .184), thick=.022)
    put(k.block(.07, .065, .02, .006), "B08A46m" if form == 1 else look["trim"] + "m", tr(0, .10, .200), flat_=True)


def tabard(s, form):
    look, put = LOOKS[form], Put(s, "_tabard")
    long = {1: .30, 2: .52, 3: .60}[form]
    half = {1: .085, 2: .120, 3: .125}[form]
    g = [[Vector((u * half * (1 + .25 * t), -long * t * (1 + (.10 * (1 - abs(u)) if form > 1 else 0)), .062 + .045 * t - .05 * u * u + .010 * math.sin(u * 6) * t)) for t in (0, .25, .5, .75, 1)] for u in (-1, -.6, -.2, .2, .6, 1)]
    if form == 1:  # a leather apron
        return put(sheet(g, .012), fade("4A3422", "6B4C30", -.3, 0))
    put(sheet(g, .012), fade(look["seam"], look["cloth"], -long, -.05))
    put(vm.tube([c[-1] for c in g], .009, 5), look["trim"] + "m")
    m = tr(0, -long * .52, .092)
    put(k.plate(heater(.15), .012, .003), look["trim"] + "m", m, flat_=True)
    put(vm.slab(heater(.10), .012, 0), look["light"] + "g", m @ tr(0, 0, .006), flat_=True)


def cloak(s, form):
    if form == 1:
        return
    look, b = LOOKS[form], s.b
    c = Cloak(top=.70, length=1.02 if form == 2 else 1.34, w0=.22, w1=.30 if form == 2 else .40, back=.245, sweep=.10 if form == 2 else .16, wrap=.10, folds=3, deep=.022)
    put = Put(s, "_cloak", layered_cloak(b, "_cloak", .65), like="torso")
    out, lining = c.cloth(20, 8)
    put(out, fade(look["seam"], look["cloth"], -.6, .7))
    put(lining, "0F1E44" if form == 2 else "BFD2F2")
    put(vm.tube(c.edge(1, 20), .011, 5), look["trim"] + "m")
    put(c.strip(.145, .185), "team")
    put(c.badge(heater(1.0), .30, .42), look["trim"] + "m", flat_=True)
    put(c.badge(heater(1.0), .21, .42, .024), "E8EEF6" if form == 2 else look["light"] + "g", flat_=True)
    put(vm.tube([(-.20, .70, -.17), (-.10, .735, -.205), (.10, .735, -.205), (.20, .70, -.17)], .026, 7), look["cloth"])


def limbs(s, form):
    look = LOOKS[form]
    iron = look["steel"]
    thigh = k.Skin([(-.02, .102, .112), (-.20, .100, .108), (-.42, .086, .094)], 2.2)
    shin = k.Skin([(-.55, .086, .092), (-.68, .092, .098), (-.90, .086, .092)], 2.2)
    for name, side in (("leg_l", 1), ("leg_r", -1)):
        put = Put(s, name)
        if form == 1:
            # Wrapped shins and one iron cop on each knee.
            for i in range(6):
                put(vm.moved(vm.torus(1, .13, 14, 5), scl(.094, .19, .100)), "9A8258" if i % 2 else "866F49", tr(0, -.60 - .048 * i, 0) @ rot(z=7 * side, x=4))
            put(vm.sphere_patch(.085, -75, 75, -50, 50, 8, 6, center=(0, -.50, .045)), iron)
            put(vm.torus(.092, .010, 14, 5), "4A3826", tr(0, -.50, 0))
        else:
            put(thigh.sheet(-100, 100, [-.12, -.26, -.42], .014, .020, 9)[0], iron)
            put(thigh.sheet(-60, 60, [-.40, -.425], .024, .020, 7)[0], look["trim"] + "m")
            put(shin.sheet(-178, 178, [-.58, -.70, -.88], .014, .018, 14)[0], iron)
            put(vm.sphere_patch(.100, -80, 80, -55, 55, 8, 6, center=(0, -.50, .040)), iron)
            for y in (-.60, -.86):
                put(shin.sheet(-90, 90, [y, y - .022], .020, .018, 9)[0], look["trim"] + "m")
            pts, ns = zip(*[shin.on(0, y, .024) for y in (-.64, -.74, -.84)])
            put(vm.ribbon(pts, ns, .018, .012), look["light"] + "g")
            fan = [(0, -.05), (.07, -.03), (.085, .02), (.04, .06), (0, .05)]
            put(k.plate(fan if side > 0 else [(-x, y) for x, y in fan][::-1], .014, .003), look["trim"] + "m", tr(.10 * side, -.50, .02) @ rot(y=70 * side), flat_=True)
    cuff = k.Skin([(-.36, .080, .084), (-.55, .068, .072)], 2.2)
    fore = k.Skin([(-.07, .080, .084), (-.26, .068, .072)], 2.2)
    for node, sk, (a, c), side in (("arm_r", cuff, (-.37, -.55), -1), ("_fore_l", fore, (-.08, -.26), 1)):
        put = Put(s, node)
        mid = (a + c) / 2
        if form == 1:
            put(sk.sheet(-178, 178, [a, mid, c], .012, .016, 14)[0], "5B432C")
            for y in (a - .02, mid, c + .02):
                put(sk.sheet(-178, 178, [y + .009, y - .009], .018, .014, 14)[0], "3A2A1B")
        else:
            put(sk.sheet(-178, 178, [a + .03, a, c], .016, .018, 14)[0], iron)
            put(sk.sheet(-178, 178, [a + .035, a + .010], .024, .018, 14)[0], look["trim"] + "m")
            put(sk.sheet(60 * side, 120 * side, [a - .03, c + .03], .022, .012, 5)[0], look["light"] + "g" if form == 3 else look["cloth"])
    # Shoulders: stacked lames that sit on the default caps.
    for node, side, tilt in (("arm_r", -1, 0), ("arm_l", 1, 0)):
        put = Put(s, node)
        if form == 1:
            continue
        for i in range(2 if form == 2 else 3):
            r = .150 + .020 * i
            put(vm.moved(turned([(r * .55, .070 - .042 * i), (r, .030 - .046 * i), (r * 1.10, -.030 - .046 * i), (r * 1.02, -.030 - .046 * i), (r * .92, .022 - .046 * i)], 18), scl(.74, 1, 1.02)), iron, tr(.035 * side, .075, 0) @ rot(z=-10 * side))
        put(vm.torus(1, .045, 20, 5), look["trim"] + "m", tr(.035 * side, .075, 0) @ rot(z=-10 * side) @ tr(0, -.075 if form == 2 else -.120, 0) @ scl(.142 if form == 2 else .156, .26, .196 if form == 2 else .214))
        m = tr(.150 * side, .070, 0) @ rot(y=90 * side) @ rot(x=-24)
        put(k.plate(heater(.13), .016, .003), look["trim"] + "m", m, flat_=True)
        put(vm.slab(heater(.085), .014, 0), look["light"] + "g", m @ tr(0, 0, .008), flat_=True)


def helmet(s, form):
    look, put = LOOKS[form], Put(s, "head")
    iron = look["steel"]
    if form == 1:
        # An iron hat with a wide brim, pulled over the sealed helmet.
        hat = [(.150, .062), (.245, .040), (.262, .046), (.250, .058), (.176, .094), (.168, .130), (.135, .182), (.075, .214), (0, .222)]
        put(vm.moved(turned(hat, 22), scl(.94, 1, 1.06)), "7A8088m")
        put(vm.torus(1, .05, 24, 5), "4A3826", tr(0, .100, 0) @ scl(.170, .26, .192))
        for i in range(8):
            a = math.pi * (i + .5) / 4
            put(vm.ellipsoid(.010, .010, .010, 5, 4), "B9BEC5m", tr(.162 * math.sin(a), .118, .184 * math.cos(a)))
        put(k.block(.030, .125, .016, .004), "7A8088m", tr(0, .16, .165) @ rot(x=-34), flat_=True)
        for side in (-1, 1):
            put(vm.tube([(.158 * side, .05, -.01), (.156 * side, -.06, .03), (.085 * side, -.145, .100)], .010, 5), "4A3826")
        s.band("head", (0, .080, 0), 1.0, (.190, .212), thick=.026)
        return
    # A great helm: two shells with the lit slot between them.
    point = .016 if form == 2 else .050

    def shell(ys, lift, d0=-180, d1=180, cols=26):
        g = []
        for i in range(cols + 1):
            d = lerp(d0, d1, i / cols)
            nose = point * max(0, math.cos(math.radians(d))) ** 6
            g.append([HELM.around(d, y, l)[0] + Vector((0, 0, nose)) for y, l in zip(ys, lift)])
        return sheet(g, .016)
    put(shell([.180, .120, .038], [.034, .030, .026]), iron)
    put(shell([-.022, -.080, -.150], [.026, .028, .018]), iron)
    put(vm.moved(vm.lathe([(0, 0), (.118, 0), (.124, .010), (.060, .042 if form == 2 else .065), (0, .050 if form == 2 else .078)], 18), scl(.92, 1, 1.08)), iron, tr(0, .165, 0))
    put(shell([.054, .032], [.032, .032]), look["trim"] + "m")
    put(shell([-.014, -.034], [.032, .032]), look["trim"] + "m")
    nose = HELM.on(0, 0, .044)[0].z + point
    put(k.block(.026, .330, .018, .005), look["trim"] + "m", tr(0, .012, nose - .004), flat_=True)
    for side in (-1, 1):
        for i in range(3):
            for j in range(2):
                p, n = HELM.around(side * (24 + 15 * i), -.070 - .032 * j, .032)
                put(vm.ellipsoid(.0075, .0075, .005, 5, 3), look["dark"], k.place(p + Vector((0, 0, point * math.cos(math.radians(24 + 15 * i)) ** 6)), n))
    s.band("head", (0, .172, 0), 1.0, (.150, .180), thick=.03)
    if form == 2:
        put(k.sweep([(0, .185, .13), (0, .232, .05), (0, .240, -.05), (0, .20, -.16), (0, .10, -.20)], (1, 0, 0), [(.014, -.012), (.014, .016), (-.014, .016), (-.014, -.012)]), look["trim"] + "m", flat_=True)
        return
    # Form 3: a crown of little shields and a plume of light.
    for i in range(7):
        d = -78 + 26 * i
        p, n = HELM.around(d, .150, .040)
        m = k.place(p, n) @ rot(x=-8)
        size = .105 - .010 * abs(i - 3)
        put(k.plate([(x, -y) for x, y in heater(size)][::-1], .012, .003), look["trim"] + "m", m @ tr(0, .030, 0), flat_=True)
    # The plume: one long brush of blue hair that starts at the brow and falls
    # down the back, lit along its ridge.
    plume = Put(s, "_plume")
    for i in range(7):
        a = (i - 3) / 3
        grow = 1 - .16 * abs(a)
        pts = [(a * .006, .015, .040), (a * .020, .015 + .095 * grow, -.010), (a * .034, .015 + .115 * grow, -.100), (a * .044, .070 * grow - .01, -.200), (a * .050, -.080, -.262), (a * .046, -.250 + .02 * (i % 2), -.268), (a * .026, -.375 + .05 * abs(a), -.235)]
        plume(vm.tube(pts, .02, 6, [.010, .019, .023, .023, .021, .017, .003]), fade("1F4DB4", "7FB4FF", -.36, .10))
    plume(vm.tube([(0, .050, .045), (0, .137, -.010), (0, .158, -.100), (0, .092, -.215), (0, -.078, -.288), (0, -.250, -.290)], .007, 5), look["light"] + "g")
    plume(vm.lathe([(.024, 0), (.032, .02), (.022, .045)], 8), look["trim"] + "m", tr(0, -.01, .02))


def sword(s, form):
    look, put = LOOKS[form], Put(s, "_sword")
    m = rot(x=28) @ rot(z=6)
    long = {1: .44, 2: .58, 3: .62}[form]
    put(vm.loft([(0, .026, .036, 2.4), (-long * .9, .018, .028, 2.4), (-long, .004, .008, 2.0)], 10), "4A3422" if form == 1 else look["seam"], m)
    for y in (-.02, -long * .55, -long * .92):
        put(vm.band(y - .018, y + .018, .029, .040, 2.4, .010, 10), ("7A8088" if form == 1 else look["trim"]) + "m", m)
    put(k.block(.034, .026, .17, .006), ("7A8088" if form == 1 else look["trim"]) + "m", m @ tr(0, .022, 0), flat_=True)
    put(vm.cylinder(.014, .013, .125, 8), "3A2A1B" if form == 1 else look["cloth"], m @ tr(0, .03, 0))
    put(vm.ellipsoid(.024, .024, .024, 8, 6), ("7A8088m" if form == 1 else look["light"] + "g") if form != 2 else look["trim"] + "m", m @ tr(0, .170, 0))


# ------------------------------------------------------------------ the giant

def giant(s):
    """The bust of the knight they became. All of it is light, and it fades out
    before it reaches the hips."""
    put = Put(s, "_giant")
    put.pen.place = scl(1.38, 1.38, 1.0)
    low, high = -.36, .05
    chest = [(-.38, .16, .06, 2.4), (-.18, .26, .10, 2.5), (.02, .33, .135, 2.6), (.14, .31, .125, 2.6), (.21, .15, .10, 2.4)]
    put.spirit(vm.loft(chest, 24, cap0=None, cap1=0), ghost(.75, 0, low, high))
    for side in (-1, 1):
        for i in range(3):
            r = .165 + .018 * i
            put.spirit(vm.moved(turned([(.02, .125 - .05 * i), (r * .7, .100 - .05 * i), (r, .030 - .055 * i), (r * 1.05, -.030 - .055 * i)], 16), scl(.92, 1, .84)), ghost(.8, .1), tr(.355 * side, .10, 0) @ rot(z=-14 * side))
        put.spirit(vm.loft([(.0, .085, .075, 2.2), (-.18, .080, .070, 2.2), (-.36, .060, .055, 2.2)], 12, cap0=None, cap1=None), ghost(.6, 0, -.34, -.05), tr(.40 * side, .02, .01))
    put.spirit(vm.moved(turned([(.92, -.04), (1.12, -.05), (1.0, .05), (.80, .06)], 20), scl(.165, 1, .13)), ghost(.9, .3), tr(0, .215, 0))
    # The chevron on its chest, bright.
    for y in (.10, .02, -.06):
        for side in (-1, 1):
            pts = [Vector((side * x, y - .5 * x, .142 - .5 * x * x)) for x in (.002, .08, .16, .235)]
            put.spirit(vm.ribbon(pts, [Vector((.3 * side, 0, 1)).normalized()] * 4, .034, .010), ghost(1 if y > -.05 else .6, 1))
    head = Put(s, "_giant_head")
    head.pen.place = scl(1.25, 1.25, 1.15)
    helm = k.Skin([(.26, .120, .135), (.17, .158, .180), (.05, .170, .200), (-.07, .160, .185), (-.13, .135, .155)], 2.3)
    head.spirit(helm.mesh(22, cap0=.35), ghost(.85, .05))
    for y in (.075, .012):
        head.spirit(helm.sheet(-120, 120, [y + .012, y - .012], .012, .014, 15)[0], ghost(1, .8))
    pts, ns = zip(*[helm.on(0, y, .010) for y in (.25, .17, .05, -.05, -.12)])
    head.spirit(vm.ribbon(pts, ns, .030, .014), ghost(1, .8))
    slit = helm.sheet(-62, 62, [.056, .030], .004, .010, 11)[0]
    head(slit, "F6F8FAg")
    crest = [(0, .245, .11), (0, .33, .04), (0, .345, -.08), (0, .27, -.20), (0, .10, -.255), (0, -.10, -.25)]
    head.spirit(k.sweep(crest, (1, 0, 0), [[(.012, -.02), (.020, h), (-.020, h), (-.012, -.02)] for h in (.02, .06, .075, .07, .05, .015)]), ghost(.8, .4, -.12, .10))


def build(b, form):
    s = Skin(b, __file__, form)
    look = LOOKS[form]
    iron, dark, cloth = look["steel"], look["dark"], look["cloth"]
    # Off: tape, badges, pouches, generator, charter, the security shield.
    off = list(range(2, 75)) + list(range(79, 96)) + list(range(98, 151)) + list(range(157, 165)) + list(range(177, 189)) + list(range(198, 202))
    off = [i for i in off if i not in (142, 148, 162)] + list(range(206, 214)) + list(range(218, 240)) + list(range(240, 298))
    off += [96, 97, 311] if form > 1 else [98, 311]
    off = [i for i in off if i != 156]
    leather, wool = "4A3826", "5D5342"
    base = {(0, 1): "8C744E" if form == 1 else dark, (75, 76): "5A4B33" if form == 1 else dark, 78: leather, (96, 97): leather,
            142: wool if form == 1 else dark, 156: wool if form == 1 else dark, 148: leather if form == 1 else iron, 162: leather if form == 1 else iron,
            (151, 155): "3E2F20" if form == 1 else iron, (165, 169): "3E2F20" if form == 1 else iron, 152: "1C1815", 166: "1C1815",
            170: "8C744E" if form == 1 else dark, (202, 205): "8C744E" if form == 1 else dark,
            (171, 175): "7A8088m" if form == 1 else iron, (192, 196): "7A8088m" if form == 1 else iron,
            189: leather if form == 1 else dark, 190: "7A8088m" if form == 1 else iron, 301: leather if form == 1 else dark,
            214: "3A3F46", 215: "5B616A" if form == 1 else dark, (298, 300): "3A2A1B",
            302: "3A3F46m", 303: "8A7048" if form == 1 else look["trim"] + "m", (304, 305): "6C7178m" if form == 1 else iron, 307: look["trim"] + "m", (308, 310): "6C7178m" if form == 1 else iron}
    s.body(drop=off, change=repaint(base))
    shield(s, form)
    body(s, form)
    tabard(s, form)
    cloak(s, form)
    limbs(s, form)
    helmet(s, form)
    sword(s, form)
    if form > 1:
        wall(s, form)
    if form == 3:
        giant(s)
        slim(b, .72, 160, ("var:", "glow", "team"))
