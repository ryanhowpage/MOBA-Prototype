"""Galaxy Eater (Flagship): Quasar, who is hungry.

Form 1, Hungry Spark: a ragged dark cloak and hood, two small eyes, a crooked
grin and one gold spark behind iron teeth in her chest.
Form 2, Swallowed Stars: the teeth have grown, and a ring of stars in every
color, each in its little cage, turns round her shoulders.
Form 3, Spiral Galaxy: black and gold, a whole galaxy turning round her waist
(the haze is quasar_galaxy_eater_disc.gdshader, its stars are here on _arms) and
a dark mouth in the middle of her chest.
"""

import math

import bmesh
import numpy as np
import skinkit
import vm
from mathutils import noise
from skinkit import Skin, rgb
from vm import Vector, lerp, rot, scl, smoothstep, tr
from voyagers import o6kit as k

from skins import _orbits as o
from skins._court import legs, slim
from skins._silk import streamer

LOOKS = [
    dict(cloth="4A3D5C", low="2A2236", cloak="5C4C6E", lining="1C1626", trim="B08A4A", metal="8F8798", bone="D8CDB8", glow="FFC24A", eye="FFD98A"),
    dict(cloth="46204E", low="230F2C", cloak="6A2C62", lining="180A20", trim="E8A07C", metal="C98A74", bone="F0DCC8", glow="FFC24A", eye="FFE2A8"),
    dict(cloth="1E1730", low="120E20", cloak="2A2044", lining="0C0916", trim="FFD27A", metal="E9B24E", bone="FFE9B8", glow="FFC24A", eye="FFF0CC"),
]
STARS = ["FFC24A", "FF7FB4", "5FD8E8", "FFF1D0", "B79CFF"]


def build(b, form):
    s = Skin(b, __file__, form)
    s.look, s.rng = LOOKS[form - 1], np.random.default_rng(20 + form)
    base(s, form)
    hood(s, form)
    gown(s, form)
    cloak(s, form)
    mouth(s, form)
    arms(s, form)
    halo(s, form)
    if form > 1:
        swallowed(s, form)
    if form == 3:
        galaxy(s)
        slim(b, .84, 260)


def base(s, form):
    c = s.look
    s.body(drop=["skirt", "galaxy", "mantle", "rig", "rings", "lance", "sash", "jar", "@head", "@_jets"] + list(range(37, 53)) + [76, 78, 79, 80, 82, 83, 85, 94, 96, 97, 98, 100, 101, 103],
           change=o.dress({"806C9A": c["low"], "3E3D4B": c["lining"], "201F2A": c["lining"], "4C4A5C": c["metal"] + "m", "34333F": c["low"], "1B1A24": c["lining"], "F3F4FA": c["trim"] + "m"}, c["low"]))


def ragged(seed, deep, fine=17):
    """hem() for a torn edge."""
    return lambda d: deep * (.5 * math.sin(math.radians(d) * fine + seed) + .35 * math.sin(math.radians(d) * (fine * 1.7) + 2 * seed) + .4 * noise.noise(Vector((d * .06, seed, 0))))


def tooth(ln, w, thick=.018, bend=0.0):
    """A fang on +Y, its edges sharp."""
    return k.shard([Vector(p) for p in ((-w, 0, 0), (w, 0, 0), (0, 0, thick), (0, 0, -thick * .7), (w * .55, ln * .5, 0), (-w * .55, ln * .5, 0), (bend, ln, 0))], 0)


# ------------------------------------------------------------------ head

def hood(s, form):
    c = s.look
    r = .178
    # The closed face: black glass, two eyes and a grin.
    s.on("head").add(vm.ellipsoid(.140, .158, .150, 22, 14), c["lining"] + "m", local=tr(0, .030, .008))
    ey = c["eye"] + "g"
    on = lambda x, y, up=.004: Vector((x, y, .008 + (.150 + up) * math.sqrt(max(1 - (x / .140) ** 2 - ((y - .030) / .158) ** 2, 0))))
    size = (.021, .024, .027)[form - 1]
    for q in (1, -1):
        m = k.place(on(.052 * q, .058), Vector((.35 * q, .12, 1)))
        s.on("head").add(vm.ellipsoid(size, size * (1.25, .92, .72)[form - 1], .007, 12, 6), ey, local=m @ rot(z=14 * q * (form - 1)))
    n = (7, 11, 13)[form - 1]
    wide, deep = (.052, .078, .094)[form - 1], (.010, .016, .021)[form - 1]
    grin = []
    for i in range(n):
        t = i / (n - 1) * 2 - 1
        grin.append(on(t * wide, -.030 + .022 * t * t + (deep if i % 2 else -deep) * (1 - .55 * t * t)))
    s.on("head").add(vm.tube(grin, (.0055, .0065, .0072)[form - 1], 5), ey)
    # The hood: pulled forward over the face, its tip hanging back.
    def field(p):
        d = k.ell(p, (0, .040, -.020), (.186, .205, .196))
        tip = k.cap(p, (0, .150, -.120), (0, .185, -.255), .085, .020)
        d = k.su(d, tip, .09)
        return k.ss(d, k.ell(p, (0, .020, .185), (.128, .160, .150)), .012)
    bm = k.sculpt(field, (0, .030, -.030), k.dense_front(16, 14), [-66, -48, -34, -22, -11, 0, 11, 22, 34, 46, 60, 76], .5)
    cl = rgb(c["cloak"])
    s.on("head").add(bm, lambda w: o.blend(rgb(c["low"]), cl, smoothstep(-.14, .12, w.y)))
    # Its front edge.
    pts = []
    for i in range(29):
        a = 2 * math.pi * i / 28
        x, y = .126 * math.sin(a), .024 + .150 * math.cos(a)
        z = .10
        for _ in range(24):
            f = field(np.array([(x, y, z)]))[0]
            z -= f * .5 if abs(f) > .0004 else 0
            z = min(max(z, -.05), .19)
        pts.append(Vector((x, y, z + .004)))
    s.on("head").add(vm.tube(pts, .011, 6), c["trim"] + "m")
    s.on("head").add(vm.torus(.110, .030, 18, 6), c["low"], local=tr(0, -.150, 0))
    p = s.on("_crown", like="head")
    if form == 1:
        # A patch and its stitches.
        m = k.place(Vector((.135, .165, .010)), Vector((.8, .75, .1)))
        p.add(k.plate([(-.045, -.04), (.04, -.05), (.05, .038), (-.038, .045)], .010, .003), "7A6588", local=m, flat=True)
        p.add(vm.merge(*[vm.moved(k.bar(.006, .024, .006), tr(x, y, .006) @ rot(z=z)) for x, y, z in ((-.042, -.01, 90), (.045, .0, 90), (.0, .043, 0), (.01, -.047, 0), (-.03, .042, 8))]), c["trim"], local=m)
    else:
        # Star points round the brow, the middle one tallest.
        n = 7 if form == 2 else 9
        for i in range(n):
            a = lerp(-88, 88, i / (n - 1)) if form == 2 else lerp(-112, 112, i / (n - 1))
            mid = 1 - abs(i - (n - 1) / 2) / ((n - 1) / 2)
            h = lerp(.050, .105 if form == 2 else .150, mid)
            at = o.around(a, .172, .176, .118 + .012 * mid, -.020)
            m = k.place(at, o.around(a, 1, 1, .30)) @ rot(x=12)
            p.add(tooth(h, .017, .012), c["trim"] + "m", local=m, flat=True)
            if form == 3 and i % 2 == 0:
                p.add(vm.ellipsoid(.011, .011, .011, 7, 5), STARS[i // 2 % 5] + "g", local=m @ tr(0, h + .012, 0))
        p.add(vm.tube([o.around(a, .176, .180, .112, -.020) for a in range(-118, 119, 12)], .010, 5), c["trim"] + "m")
        p.add(vm.ellipsoid(.018, .024, .010, 10, 6), "FFE2A0g", local=k.place(o.around(0, 1, .186, .128, -.018), Vector((0, .3, 1))))


# ------------------------------------------------------------------ gown and cloak

def gown(s, form):
    c = s.look
    rule = legs(s.b)
    p = s.on("robe", weights=rule)
    rows = [(.10, .180, .140), (-.02, .205, .165), (-.18, .245, .200), (-.36, .285, .240), (-.56, .325, .280), (-.80, .365, .318)]
    hem = ragged(1.3, (.10, .05, .035)[form - 1], 13)
    fade = [o.upward([c["low"], c["cloth"]], -.80, .10), o.upward(["8A2F6A", c["cloth"], c["low"]], -.80, .10), o.upward(["C2577E", "5A2F78", c["cloth"], c["low"]], -.80, .10)][form - 1]
    p.add(o.robe(rows, 9, .020, cols=48, hem=hem), fade)
    p.add(vm.tube(o.edge_line(rows, 5, .002, cols=48, folds=9, deep=.020, hem=hem), .0095, 5), c["trim"] + "m")
    # Team light near the hem, all the way round.
    p.add(vm.tube([q + Vector((0, .115, 0)) for q in [o.around(d, .352 + .017 * math.sin(math.radians(d) * 9), .305 + .017 * math.sin(math.radians(d) * 9), -.80) for d in range(-180, 181, 8)]], .012, 5), "team")
    t = s.on("torso")
    body = [(.735, .110, .100), (.68, .175, .128), (.58, .212, .152), (.44, .200, .148), (.30, .182, .138), (.16, .182, .140), (.06, .186, .146)]
    t.add(o.robe(body, 6, .004, cols=28), o.upward([c["cloth"], c["low"] if form == 3 else c["cloth"]], .06, .735))
    # Sash of rope, a belt of gold coins, a belt of stars.
    if form == 1:
        for y in (.125, .095):
            t.add(vm.tube([o.around(d, .197, .154, y + .004 * math.sin(d)) for d in range(-180, 181, 14)], .014, 6), "9C8258")
    else:
        t.add(o.robe([(.155, .196, .152), (.075, .198, .156)], 3, .0, cols=28, thick=.014), c["trim"] + "m")
        t.add(vm.merge(*[vm.moved(vm.ellipsoid(.014, .014, .007, 8, 5), k.place(o.around(d, .204, .160, .115), o.around(d, 1, 1, 0))) for d in range(0, 360, 30)]), "FFE2A0g")
    s.light("torso", (0, .115, -.170), .13)
    # The torn end at her hip.
    p = s.on("_sash")
    for x, ln, w in ((.03, .50, .085), (.085, .38, .065)):
        pts = [Vector((x + .10 * (i / 6) ** 1.4, -ln * i / 6, .012 * math.sin(i * 1.7))) for i in range(7)]
        p.add(streamer(pts, Vector((.35, 0, 1)), [w, w, w * 1.05, w * 1.1, w * 1.1, w, w * .25], .012), c["cloak"])
        p.add(vm.tube([q + Vector((.012, 0, .010)) for q in pts[1:]], .005, 4), c["trim"] + "m")
    if form == 3:
        pts = []
        for i in range(90):
            d, v = float(s.rng.uniform(-180, 180)), float(s.rng.uniform(.10, .86))
            j = min(int(v * 5), 4)
            f = v * 5 - j
            y, rx, rz = (lerp(rows[j][q], rows[j + 1][q], f) for q in range(3))
            w = .020 * v ** .8 * (math.sin(math.radians(d) * 9) + .45 * math.sin(math.radians(d) * 15 + 1.3))
            pts.append((o.around(d, rx + w, rz + w, y), o.around(d, 1, 1.1, 0)))
        out = []
        for q, nn in pts:
            r = float(s.rng.choice([.006, .009, .014], p=[.5, .33, .17]))
            out.append(vm.moved(vm.moved(o.pane(r * 1.4, r * 1.4), rot(z=45)), k.place(q + Vector(nn).normalized() * .006, nn)))
        s.on("robe", weights=rule).add(vm.merge(*out), "FFE9B8g")


def cloak(s, form):
    c = s.look
    t = s.on("torso")
    # A mantle over the shoulders.
    rows = [(.735, .140, .128), (.70, .225, .175), (.63, .300, .205), (.53, .322, .215), (.46 if form == 1 else .50, .326, .215)]
    rag = ragged(4.0, (.085, .05, .02)[form - 1], 11)
    hem = lambda d: rag(d) * min(1, abs(d) / 60) + .150 * smoothstep(66, 24, abs(d))     # parted over the mouth
    t.add(o.robe(rows, 7, .008, cols=36, hem=hem), o.upward([c["cloth"], c["cloak"]], .46, .735))
    t.add(vm.tube(o.edge_line(rows, 4, .002, cols=36, folds=7, deep=.008, hem=hem), .009, 5), c["trim"] + "m")
    t.add(vm.tube([o.around(d, .314 + .005 * math.sin(math.radians(d) * 7), .214, .585) for d in range(52, 309, 9)], .011, 5), "team")
    t.add(vm.tube([o.around(d, .252, .186, .672) for d in range(-60, 61, 8)], .010, 5), "team")
    if form > 1:        # a collar of fangs, standing up
        n = 14 if form == 2 else 18
        for i in range(n):
            d = 360 / n * i + 180 / n
            h = lerp(.055, .120 if form == 2 else .150, .5 - .5 * math.cos(math.radians(d)))
            t.add(tooth(h, .022, .014), c["bone"] if form == 2 else c["trim"] + "m", local=k.place(o.around(d, .172, .142, .712), o.around(d, 1, 1, .9)), flat=True)
    if form == 3:       # shoulders like curled arms of stars
        for q in (1, -1):
            pts, w = [], []
            for i in range(15):
                a = i / 14 * 4.4
                rr = .022 + .026 * a
                pts.append(Vector((q * (.300 + math.cos(a + .6) * rr * .9), .665 + math.sin(a + .6) * rr * .95, .0)))
                w.append(lerp(.008, .022, i / 14))
            for z in (.075, -.075):
                t.add(vm.tube([v + Vector((0, 0, z * (1 - .25 * i / 14))) for i, v in enumerate(pts)], .01, 6, w), c["trim"] + "m")
            t.add(vm.ellipsoid(.030, .030, .085, 10, 7), "FF8FBFg", local=tr(q * .302, .672, 0))
    size = [(.34, .74, 1.02, .15), (.36, .80, 1.10, .16), (.38, .86, 1.16, .17)][form - 1]
    bm = skinkit.cloth(*size, nx=16, ny=9)
    rag = ragged(2.2, 1.0, 1)
    for v in bm.verts:
        if v.co.y < -size[2] * .97:
            v.co.y += (.16, .10, .07)[form - 1] * abs(math.sin(v.co.x * (19, 15, 13)[form - 1] + 1)) + .02 * math.sin(v.co.x * 47)
    stops = [[c["low"], c["cloak"], c["low"]], ["B0407E", "5E2A66", c["low"]], ["F0A35A", "D8568A", "5B3AA0", "1B1430", c["low"]]][form - 1]
    s.on("_cape").add(bm, o.upward(stops, -size[2], -.05))
    s.on("_cape").add(skinkit.cape_light(*size, t=.66), "team")
    pts = []
    for i in range((9, 26, 60)[form - 1]):
        u, v = float(s.rng.uniform(-.88, .88)), float(s.rng.uniform(.08, .93))
        if .58 < v < .74:
            continue
        pts.append((skinkit.on_cape(*size, u, v) + Vector((0, 0, -.017)), (0, .1, -1)))
    if form == 1:       # patches and holes sewn shut
        for i, (q, nn) in enumerate(pts[:6]):
            m = k.place(q, nn) @ rot(z=30 * i)
            s.on("_cape").add(k.plate([(-.04, -.035), (.038, -.04), (.042, .034), (-.034, .04)], .006, 0), ("7A6588", "3A2F48")[i % 2], local=m)
            s.on("_cape").add(vm.merge(*[vm.moved(k.bar(.005, .022, .005), tr(.04 * math.cos(a), .038 * math.sin(a), .004) @ rot(z=math.degrees(a) + 90)) for a in (.4, 1.9, 3.3, 4.9)]), c["trim"], local=m)
    else:
        o.specks(s, "_cape", pts, "FFE9B8g", (.008, .013, .021), 3)
    for q in (1, -1):   # pins
        s.on("torso").add(vm.moved(vm.cylinder(.030, .026, .020, 10, .004), rot(x=90)), c["trim"] + "m", local=tr(.150 * q, .655, -.165) @ rot(y=180))


# ------------------------------------------------------------------ the mouth

def mouth(s, form):
    c = s.look
    p = s.on("_maw")
    r = (.088, .118, .145)[form - 1]
    metal = c["metal"] + "m"
    p.add(vm.moved(vm.lathe([(r * .98, .0), (r * .90, -.020), (.01, -.030)], 22), rot(x=90)), "0A0710")
    p.add(vm.moved(vm.torus(r, (.016, .018, .017)[form - 1], 26, 7), rot(x=90)), c["trim"] + "m" if form > 1 else metal, local=tr(0, 0, .010))
    n = (7, 10, 14)[form - 1]
    for i in range(n):
        a = 360 / n * i + 90
        h = r * (.46, .50, .40)[form - 1] * (1.18 if i % 2 else .82)
        m = rot(z=a + 90) @ tr(0, -r + .006, .016) @ rot(x=16)
        p.add(tooth(h, r * (.21, .17, .13)[form - 1], .013), c["bone"], local=m, flat=True)
    # What is in it: a spark, then a star, then nothing at all with light falling in.
    core = s.on("_core")
    if form < 3:
        size = (.050, .064)[form - 1]
        for turn in (0, 45):
            pts = []
            for i in range(8):
                rr = size * ((1 if turn == 0 else .62) if i % 2 == 0 else .26)
                pts.append((rr * math.cos(math.pi * i / 4), rr * math.sin(math.pi * i / 4)))
            core.add(vm.slab(pts, .020, .004, 1), "var:_core_mat", local=tr(0, 0, .022) @ rot(z=turn), flat=True)
        core.add(vm.ellipsoid(size * .42, size * .42, .024, 10, 7), "FFF1D0g", local=tr(0, 0, .022))
    else:
        core.add(vm.ellipsoid(.052, .052, .030, 14, 8), "000000n", local=tr(0, 0, .004))
        for i in range(3):
            pts = []
            for j in range(15):
                t = j / 14
                a = 2 * math.pi * i / 3 + t * 3.6
                rr = lerp(.118, .052, t)
                pts.append(Vector((math.cos(a) * rr, math.sin(a) * rr, .012 - .006 * t)))
            core.add(vm.tube(pts, .006, 5, [lerp(.0015, .0085, math.sin(math.pi * min(j / 14 * .62, 1))) for j in range(15)]), ("FFC24Ag", "FF7FB4g", "FFF1D0g")[i])
        core.add(vm.moved(vm.torus(.055, .0065, 24, 5), rot(x=90)), "var:_core_mat", local=tr(0, 0, .018))
    # Straps that hold the thing shut.
    if form == 1:
        for q in (1, -1):
            s.on("torso").add(vm.tube([o.around(d, .214, .166, lerp(.46, .60, (d - 24) / 60)) if q > 0 else o.around(-d, .214, .166, lerp(.46, .60, (d - 24) / 60)) for d in range(24, 85, 10)], .012, 5), "7A5A38")


def arms(s, form):
    c = s.look
    for side, q in (("l", 1), ("r", -1)):
        cloth = o.upward([c["cloth"], c["cloak"]], -.42, .02) if form < 3 else o.upward(["D8568A", "4A2C78", c["cloth"]], -.42, .02)
        rows = dict(r0=.082, r1=(.120, .130, .140)[form - 1])
        o.sleeve(s, "arm_" + side, cloth, c["trim"] + "m", c["lining"], .02, -.42, rows["r0"], rows["r1"], (.10, .09, .10)[form - 1], .008)
        s.band("arm_" + side, (0, -.150, 0), .094, (1, 1.06), thick=.010)
        n = 6
        ln = (.24, .28, .34)[form - 1]
        pts = [Vector((0, -ln * i / n, -.070 - .040 * math.sin(math.pi * i / n))) for i in range(n + 1)]
        w = [.13, .14, .13, .12, .10, .07, .012]
        p = s.on("_sleeve_" + side)
        p.add(streamer(pts, Vector((1, 0, 0)), w, .012), c["cloak"] if form < 3 else o.upward(["FFB25A", "D8568A", "4A2C78"], -ln, 0))
        p.add(vm.tube([v + Vector((x * .5, 0, 0)) for v, x in zip(pts, w)], .005, 4), c["trim"] + "m")


def halo(s, form):
    c = s.look
    p = s.on("_rings[0]")
    p.add(vm.torus(.445, .006, 56, 5), c["trim"] + "mn")
    n = (3, 5, 9)[form - 1]
    p.add(vm.merge(*[vm.moved(vm.ellipsoid(.014 + .008 * (i % 2), .014 + .008 * (i % 2), .014 + .008 * (i % 2), 8, 6), o.on_ring(360 / n * i, .445)) for i in range(n)]), "FFD98Ag")
    if form == 1:       # one bite taken out of a second ring
        s.on("_rings[1]").add(o.arc(.520, 40, 250, .010, .010, 26), c["trim"] + "mn")
    else:               # two arms of light that chase each other
        for i in range(2):
            pts = []
            for j in range(26):
                a = math.pi * i + j / 25 * 2.75
                pts.append(Vector((math.cos(a) * lerp(.585, .47, j / 25), 0, math.sin(a) * lerp(.585, .47, j / 25))))
            s.on("_rings[1]").add(vm.tube(pts, .01, 5, [lerp(.002, .013, math.sin(math.pi * j / 25)) for j in range(26)]), ("FF8FBFg", "5FD8E8g")[i] if form == 3 else c["trim"] + "mn")


def swallowed(s, form):
    """The stars she ate, on a ring round her shoulders; later loose."""
    c = s.look
    p = s.on("_stars")
    n, R = (9, .47) if form == 2 else (5, .43)
    lean = rot(x=10, z=-7)
    if form == 2:
        p.add(vm.torus(R, .0050, 56, 5), c["trim"] + "mn", local=lean)
    for i in range(n):
        r = (.060, .082, .052, .070)[i % 4] * (1 if form == 2 else .72)
        m = lean @ o.on_ring(360 / n * i + 90, R)
        pts = [(r * (1.0 if q % 2 == 0 else .52) * math.cos(math.pi * q / 5 + math.pi / 2), r * (1.0 if q % 2 == 0 else .52) * math.sin(math.pi * q / 5 + math.pi / 2)) for q in range(10)]
        p.add(vm.slab(pts, r * .55, r * .14, 1), STARS[i % 5] + "g", local=m @ rot(z=11 * i), flat=True)
        if form == 2:   # a clasp to keep it from leaving
            p.add(vm.torus(.016, .006, 10, 5), c["trim"] + "m", local=m @ tr(0, 0, 0) @ rot(x=90) @ tr(0, r * .30, 0))


def galaxy(s):
    """Four arms of bright stars on the disc, thick near her and thin outside."""
    rng = np.random.default_rng(77)
    for i in range(4):
        by = {h: [] for h in ("FFD98A", "FF8FBF", "7FE3EE")}
        for j in range(64):
            t = float(rng.uniform(0, 1)) ** .8
            r = lerp(.33, .84, t)
            a = math.pi / 2 * i + math.log(r / .264) * 2.1 + float(rng.normal(0, .10))
            size = float(rng.choice([.008, .012, .019, .028], p=[.42, .32, .18, .08])) * (1.1 - .3 * t)
            at = tr(math.cos(a) * r, float(rng.normal(0, .010)), math.sin(a) * r)
            bm = vm.ellipsoid(size, size * .8, size, 6, 4) if size > .015 else skinkit.shape("gem", [size, size, size, 4])[0]
            by["FFD98A" if t < .38 else "FF8FBF" if t < .72 else "7FE3EE"].append(vm.moved(bm, at))
        for h, parts in by.items():
            if parts:
                s.on("_arms[%d]" % i).add(vm.merge(*parts), h + "g")
    s.on("_galaxy").add(vm.torus(.335, .0055, 48, 5), "FFE2A0g")
    s.b.keep_part("_disc")
