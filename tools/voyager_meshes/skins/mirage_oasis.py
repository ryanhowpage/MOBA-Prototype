"""Oasis (Flagship): Mirage, from the long walk to the place that is not there.

Form 1, Traveler: a patched poncho, goggles, a head wrap and a pack with its
bedroll.
Form 2, Oasis: a robe that runs from sand into blue water, two palms leaning
over the shoulders and a ring of water at the feet.
Form 3, Palace: white, gold and turquoise arcades for a robe, an onion dome
for a crown, a palace of haze behind and a crescent pool for a halo.
"""

import math

import vm
from skinkit import Skin, Swap
from skins import _bones as bones
from skins import _court as court
from skins import _looking_glass as g
from vm import Vector, lerp, rot, smoothstep, tr
from voyagers import o6kit as k

LOOKS = {
    1: dict(main="B8926A", second="8A6A4C", dark="4A3A34", metal="A08A5C", light="D8BE94"),
    2: dict(main="F4E6C4", second="2FA9B8", dark="14506E", metal="E8B84E", light="FFF4DA"),
    3: dict(main="FFFFFF", second="1FB4C4", dark="0E5F86", metal="F2BE4A", light="FFFFFF"),
}
OFF = list(range(18, 24)) + [24, 25, 26, 27, 28, 29, 30, 31, 32] + list(range(33, 44)) + list(range(66, 92)) + list(range(109, 129)) + list(range(148, 156))
WATER = [(0, "0B4F8E"), (.35, "1F9CCB"), (.6, "5FD6DE"), (.8, "F2E2B8"), (1, "F6EBCF")]


def build(b, form):
    s = Skin(b, __file__, form)
    s.swap = Swap({})
    c = LOOKS[form]
    drop = OFF + (list(range(92, 97)) if form == 3 else [])
    s.body(drop=drop, change=g.repaint(c["main"], c["second"], c["dark"], c["metal"], c["light"], special={97: c["light"], 98: {1: "2A2A34m", 2: "0E4A70m", 3: "0E4A70m"}[form]}))
    (traveler, oasis, palace)[form - 1](s, c)
    if form == 3:
        court.slim(s.b, .84, 200)


def tail(pen, x, y, z, ln, w, out, col, low, bend=0.0, stripe=None, rows=8, team=.80):
    """A hanging length of cloth, from (x, y, z) down and away from the back."""
    f = lambda u, v: Vector((x + bend * v + (u - .5) * w * (.75 + .45 * v), y - ln * v, z - out * v ** .8 - .02 * math.sin(v * 6 + x * 9) - .018 * math.cos(u * math.pi * 4) * v))
    o, lin = g.sheet(f, 8 if w > .2 else 4, rows, .010)
    g.put(pen, o, g.fade(low, col, y - ln, y), "rgb:FFFFFF+ink")
    g.put(pen, lin, low)
    n = 8 if w > .2 else 4
    pen.add(g.band_on(f, 0, 1, team, team + .045, n), "team")
    for v in stripe or ():
        pen.add(g.band_on(f, 0, 1, v, v + .02, n, lift=.006), "E8B84E")
    return f


def copies(s, bms):
    for i in (0, 1):
        s.on("_decoys[%d]" % i).add(vm.merge(*bms()), "var:_decoy_mats[%d]" % i)


# ------------------------------------------------------------------ form 1

def traveler(s, c):
    t = s.on("torso")
    pon = g.Gown([(.74, .105, .10), (.69, .225, .165), (.56, .30, .215), (.34, .335, .255), (.04, .375, .30)], folds=6, deep=.05)
    cut = lambda u: .80 + .20 * abs(math.cos(math.pi * 2 * u)) ** .7 - .03 * abs(math.sin(u * 40))     # longer in front and behind
    out, lin = pon.cloth(cols=32, rows=8, hem=cut)

    def weave(co):
        a = math.degrees(math.atan2(co.x, co.z))
        band = [(.60, .66, "A8552E"), (.36, .42, "E0C08A"), (.27, .30, "5E8A8C"), (.12, .17, "A8552E")]
        col = g.mix("96714C", "C9A272", smoothstep(0, .7, co.y))
        for lo, hi, h in band:
            if lo < co.y + .012 * math.cos(math.radians(a * 6)) < hi:
                col = g.rgb(h)
        return col
    g.put(t, out, weave, "rgb:FFFFFF+ink")
    g.put(t, lin, "5A4636")
    for a, tt, w, h, col, z in ((28, .62, .09, .10, "6F8F8C", 12), (-38, .74, .08, .07, "D9BC8C", -9), (150, .66, .10, .08, "7C5A40", 6), (-140, .52, .07, .09, "6F8F8C", -14)):
        m = pon.pin(a, tt, .016) @ rot(0, 0, z)
        t.add(vm.moved(vm.slab([(-w / 2, -h / 2), (w / 2, -h / 2), (w / 2, h / 2), (-w / 2, h / 2)], .012, .003, 1), m), col)
        for q in (-1, 1):
            for i in range(3):
                t.add(vm.moved(vm.tube([(q * w * .42, h * (i - 1) * .3, .010), (q * w * .60, h * (i - 1) * .3, .006)], .003, 4), m), "F4E6C4n")
    t.add(pon.strip(.70, .735, 0, 360, .010), "team")
    # A long dusty scarf, wound twice.
    for y, r, tl in ((.735, .125, 8), (.775, .110, -7)):
        t.add(vm.moved(vm.torus(r, .036, 20, 7), tr(0, y, .005) @ rot(tl, 0, tl * .6)), "3F8E96")
    tail(s.on("_cloak_l", like="torso"), .13, .74, -.14, .74, .13, .26, "3F8E96", "2A6470", .05, (.90,))
    tail(s.on("_cloak_r", like="torso"), -.07, .74, -.15, .50, .11, .20, "3F8E96", "2A6470", -.03, (.90,))
    # The pack, its bedroll, a pan and a rope.
    p = s.on("_pack", like="torso")
    p.add(vm.moved(vm.rbox(.34, .40, .17, .22, 3), tr(0, .42, -.30)), "7A5638")
    p.add(vm.moved(vm.rbox(.36, .13, .20, .3, 3), tr(0, .60, -.295)), "94704A")
    p.add(vm.moved(vm.rbox(.22, .15, .07, .25, 2), tr(0, .33, -.40)), "94704A")
    p.add(vm.moved(vm.cylinder(.075, .075, .50, 14, .012), tr(.25, .735, -.285) @ rot(0, 0, 90)), "5E8A8C")
    for x in (-.15, .15):
        p.add(vm.moved(vm.torus(.080, .011, 16, 5), tr(x, .735, -.285) @ rot(0, 0, 90)), "4A3A34")
        p.add(vm.tube([(x, .64, -.40), (x, .50, -.40), (x, .27, -.385)], .012, 5), "4A3A34")
    p.add(vm.moved(k.block(.18, .040, .02, .004), tr(0, .455, -.395)), "team", flat=True)
    p.add(vm.moved(vm.cylinder(.085, .085, .022, 16, .006), tr(-.20, .40, -.30) @ rot(0, 0, 90)), "6A6A72m")
    p.add(vm.tube([(-.21, .48, -.30), (-.215, .60, -.29)], .010, 5), "6A6A72m")
    # Head wrap and goggles.
    h = s.on("head")
    for y, rx, rz, th, tl in ((.115, .152, .165, .040, -8), (.175, .148, .160, .042, 6), (.230, .118, .128, .040, -5)):
        h.add(vm.moved(vm.torus(1, th / .14, 22, 7), tr(0, y, -.012) @ rot(tl, 0, tl * .8) @ vm.scl(rx * .93, .14, rz * .93)), "D8BE94" if tl < 0 else "C6A678")
    h.add(vm.moved(vm.ellipsoid(.140, .130, .148, 18, 10), tr(0, .145, -.03)), "C6A678")
    h.add(vm.moved(vm.rbox(.13, .20, .05, .3, 2), tr(.03, .02, -.165) @ rot(10, 0, -6)), "D8BE94")
    for q in (-1, 1):
        h.add(vm.moved(vm.cylinder(.052, .056, .035, 16, .006), tr(q * .060, .205, .165) @ rot(75, 0, 0) @ rot(0, 0, q * -9)), "4A3A34")
        h.add(vm.moved(vm.cylinder(.040, .040, .010, 14), tr(q * .060, .213, .188) @ rot(75, 0, 0)), "7FE6F2g")
    h.add(vm.moved(vm.torus(.158, .014, 22, 5), tr(0, .195, -.005) @ rot(-3, 0, 0)), "4A3A34")
    # Trousers, wrapped at the shin.
    for node in ("leg_l", "leg_r"):
        s.on(node).add(vm.loft([(-.62, .078, .082, 2), (-.55, .100, .102, 2), (-.30, .108, .110, 2), (-.04, .098, .100, 2)], 14), "7E6A58")
    copies(s, lambda: [vm.lathe([(.30, .90), (.32, .94), (.27, 1.30), (.20, 1.60), (.09, 1.70)], 16), vm.moved(vm.ellipsoid(.13, .16, .14, 12, 8), tr(0, 1.80, 0)), vm.moved(vm.cylinder(.19, .16, .09, 14), tr(0, 1.90, 0)), vm.moved(vm.rbox(.36, .5, .2, .3, 2), tr(0, 1.45, -.30)), vm.moved(vm.cylinder(.075, .075, .5, 10), tr(.25, 1.74, -.28) @ rot(0, 0, 90))] + [vm.tube([(q * .10, .94, 0), (q * .11, .5, .02), (q * .12, .03, 0)], .075, 8) for q in (-1, 1)] + [vm.tube(g.smooth([(q * .22, 1.5, 0), (q * .33, 1.2, .02), (q * .34, .92, .1)], 3), .055, 6) for q in (-1, 1)])


# ------------------------------------------------------------------ form 2

def robe(s, rings, paint, folds, deep, lining, hem=None, rows=8):
    pen = s.on("robe", g.gown_rule(s.b, .02, -.6, .62))
    skirt = g.Gown(rings, folds=folds, deep=deep)
    out, lin = skirt.cloth(rows=rows, hem=hem)
    g.put(pen, out, paint, "rgb:FFFFFF+ink")
    g.put(pen, lin, lining)
    return pen, skirt


def palm(pen, side):
    """A palm that leans out from the back and shades the shoulder."""
    m = vm.scl(side, 1, 1)
    trunk = g.smooth([(.05, .42, -.21), (.12, .66, -.27), (.20, .92, -.29), (.30, 1.10, -.25)], 3)
    pen.add(vm.moved(vm.tube(trunk, .024, 7, [.030 - .013 * i / 9 for i in range(10)]), m), "9A6E40")
    for i in range(1, 9, 2):
        pen.add(vm.moved(vm.torus(.027 - .001 * i, .006, 10, 4), m @ k.place(trunk[i], trunk[i + 1] - trunk[i]) @ rot(90, 0, 0)), "6E4C2C")
    top = trunk[-1]
    for i, (yaw, up, ln) in enumerate(((20, 28, .34), (75, 12, .34), (130, 24, .32), (185, 20, .28), (240, 26, .30), (300, 18, .32))):
        bm = bones.frond(ln, .15, .07, -.10, ("1E7A5A", "2FA86A", "8FD67A"), rows=6, notch=.55)
        f = m @ tr(*top) @ rot(0, yaw, 0) @ rot(-90 - up * .4 + 22, 0, 0)
        got = bm if not isinstance(bm, tuple) else bm[0]
        paint = bm[1] if isinstance(bm, tuple) else None
        inv = f.inverted()
        g.put(pen, vm.moved(got, f), lambda co, inv=inv, ln=ln: g.ramp([(0, "1E7A5A"), (.5, "2FA86A"), (1, "A6E07E")], -(inv @ co).y / ln), "rgb:FFFFFF+ink")
    for x, z in ((.03, .02), (-.02, .03), (.0, -.03)):
        pen.add(vm.moved(vm.ellipsoid(.026, .030, .026, 8, 6), m @ tr(top.x + x, top.y - .035, top.z + z)), "E8A23C")


def oasis(s, c):
    run = lambda co: g.ramp(WATER, (co.y + .86) / 1.7 + .025 * math.sin(math.atan2(co.x, co.z) * 7 + co.y * 9))
    pen, skirt = robe(s, [(.16, .198, .155), (.02, .225, .185), (-.22, .29, .255), (-.50, .355, .33), (-.82, .42, .40)], run, 10, .07, "0B3E66")
    pen.add(skirt.strip(.84, .885), "team")
    for i, (t0, amp) in enumerate(((.55, .020), (.66, .024), (.77, .020))):     # ripples of light
        pts = [skirt.at(a, t0 + amp * math.sin(math.radians(a * 5 + i * 70)), .008) for a in range(0, 361, 10)]
        pen.add(vm.tube(pts, .0065, 4), "BFF4F2g" if i == 1 else "DDFBF6n")
    t = s.on("torso")
    top = g.Gown([(.755, .10, .095), (.71, .205, .15), (.60, .232, .172), (.42, .212, .165), (.20, .190, .150), (.05, .215, .175)], folds=2, deep=0)
    out, _ = top.cloth(cols=22, rows=7)
    g.put(t, out, run and (lambda co: g.mix("F2E2B8", "FFF6E0", smoothstep(.1, .6, co.y))), "rgb:FFFFFF+ink")
    for q in (-1, 1):
        t.add(vm.tube(g.smooth([top.at((q * a) % 360, tt, .014) for a, tt in ((150, .06), (60, .12), (30, .30), (4, .55), (-14, .75))], 3), .016, 6), "1F9CCB" if q > 0 else "5FD6DE")
    belt = g.Gown([(.19, .200, .160), (.05, .222, .182)], folds=2, deep=0)
    g.put(t, belt.cloth(cols=24, rows=2, lift=.010, thick=.018)[0], "1B86B4", "rgb:FFFFFF+ink")
    t.add(belt.strip(.35, .65, lift=.018), "team")
    t.add(vm.moved(vm.ellipsoid(.045, .055, .022, 12, 8), tr(0, .12, .185)), "E8B84Em")
    t.add(vm.moved(vm.ellipsoid(.028, .036, .022, 10, 6), tr(0, .12, .197)), "7FE6F2g")
    # A cream turban, with a drop of water at the brow.
    h = s.on("head")
    for y, rx, rz, th, tl in ((.120, .165, .178, .050, -9), (.175, .172, .184, .056, 7), (.235, .158, .168, .054, -6), (.290, .115, .125, .050, 5)):
        h.add(vm.moved(vm.torus(1, th / .14, 24, 7), tr(0, y, -.010) @ rot(tl, 0, tl * .7) @ vm.scl(rx * .92, .14, rz * .92)), "FFF2D4" if tl < 0 else "F0DCB0")
    h.add(vm.moved(vm.ellipsoid(.150, .160, .158, 18, 10), tr(0, .165, -.03)), "F0DCB0")
    h.add(vm.moved(vm.ellipsoid(.034, .044, .016, 12, 8), tr(0, .220, .185) @ rot(-10, 0, 0)), "E8B84Em")
    h.add(vm.moved(vm.ellipsoid(.021, .030, .018, 10, 6), tr(0, .220, .196) @ rot(-10, 0, 0)), "7FE6F2g")
    tail(s.on("_cloak_b", like="torso"), 0, .72, -.17, 1.02, .36, .26, "5FD6DE", "0B4F8E", 0, (.72,), 9)
    for q, node in ((1, "_cloak_l"), (-1, "_cloak_r")):
        tail(s.on(node, like="torso"), q * .20, .70, -.12, .70, .13, .20, "F2E2B8", "2FA9B8", q * .06, None)
        palm(s.on("_palm_l" if q > 0 else "_palm_r", like="torso"), q)
    # Water round the hem, with two lily pads.
    w = s.on("_pool", like="hips")
    for r, y, m_, col in ((.45, -.855, .016, "7FE6F2g"), (.52, -.875, .011, "3FB8E0a"), (.40, -.83, .012, "3FB8E0a")):
        w.add(vm.tube([(r * math.sin(a) * (1 + .03 * math.sin(a * 5)), y + .018 * math.sin(a * 4 + r * 20), r * math.cos(a) * (1 + .03 * math.sin(a * 5))) for a in [math.radians(d) for d in range(0, 361, 12)]], m_, 4), col)
    for a in (40, 215):
        m = tr(.49 * math.sin(math.radians(a)), -.845, .49 * math.cos(math.radians(a)))
        w.add(vm.moved(vm.cylinder(.052, .060, .012, 12), m), "2FA86A")
        for j in range(5):
            w.add(vm.moved(vm.ellipsoid(.012, .030, .008, 6, 4), m @ rot(0, 72 * j, 0) @ tr(0, .028, .020) @ rot(35, 0, 0)), "FFE2F0")
    copies(s, lambda: [vm.lathe([(.42, .16), (.34, .5), (.22, .98), (.19, 1.2), (.24, 1.62), (.09, 1.75)], 16), vm.moved(vm.ellipsoid(.18, .20, .19, 12, 8), tr(0, 1.86, 0))] + [vm.tube(g.smooth([(q * .05, 1.42, -.2), (q * .2, 1.92, -.28), (q * .3, 2.1, -.25), (q * .56, 2.0, -.2)], 3), .035, 6) for q in (-1, 1)])


# ------------------------------------------------------------------ form 3

def onion(r, h, n=20, y=0.0):
    """An onion dome standing on y, `h` tall with its point."""
    return vm.lathe([(r * .80, y), (r * .98, y + h * .12), (r, y + h * .26), (r * .86, y + h * .44), (r * .52, y + h * .62), (r * .20, y + h * .78), (r * .07, y + h * .90), (.001, y + h)], n)


def ribs(pen, m, r, h, n, col, w=.007):
    for i in range(n):
        a = 2 * math.pi * i / n
        pts = [(q * r * 1.02 * math.sin(a), h * t, q * r * 1.02 * math.cos(a)) for q, t in ((.80, 0), (.98, .12), (1, .26), (.86, .44), (.52, .62), (.20, .78), (.06, .92))]
        pen.add(vm.moved(vm.tube(pts, w, 4), m), col)


def palace(s, c):
    gold, blue, deep = "F2BE4Am", "1FB4C4", "0E6E9A"
    pen, skirt = robe(s, [(.16, .200, .158), (.02, .235, .195), (-.20, .315, .28), (-.50, .375, .35), (-.84, .425, .41)], g.fade("BFEFF2", "FFFFFF", -.86, -.3), 2, 0, deep, rows=5)
    # Two storeys of arches round the robe, water behind them.
    for t0, t1, n, off in ((.50, .84, 12, 0), (.18, .44, 8, 22)):
        for i in range(n):
            a = 360 * i / n + off
            p, q = skirt.at(a, t1, .010), skirt.at(a, t0, .010)
            h = (q - p).length
            rad = math.hypot(p.x, p.z)
            w = math.pi * rad / n * .72
            up = (q - p).normalized()
            n_ = Vector((p.x, 0, p.z)).normalized()
            side = up.cross(n_).normalized()
            face = side.cross(up)
            m = vm.Matrix(((side.x, up.x, face.x, p.x), (side.y, up.y, face.y, p.y), (side.z, up.z, face.z, p.z), (0, 0, 0, 1)))
            o = [(-w, 0), (w, 0), (w, h * .58), (w * .80, h * .78), (0, h), (-w * .80, h * .78), (-w, h * .58)]
            g.put(pen, vm.moved(g.pane(o, 2, .002), m @ tr(0, 0, .004)), (lambda inv, h: lambda co: g.ramp([(0, "8FF0EE"), (.45, "24B4CE"), (1, "0B4F8E")], (inv @ co).y / h))(m.inverted(), h), "rgb:FFFFFF+bright")
            pen.add(vm.moved(vm.tube([(x, y, .006) for x, y in o + o[:1]], .0095, 4), m), gold)
    pen.add(skirt.strip(.455, .485), "F2BE4Am")
    pen.add(skirt.strip(.87, .915), "team")
    pen.add(skirt.strip(.94, .99), "F2BE4Am")
    t = s.on("torso")
    top = g.Gown([(.755, .10, .095), (.71, .205, .15), (.60, .235, .175), (.42, .215, .168), (.20, .192, .152), (.05, .218, .178)], folds=2, deep=0)
    out, _ = top.cloth(cols=22, rows=7)
    g.put(t, out, g.fade("E4F6F6", "FFFFFF", .1, .5), "rgb:FFFFFF+ink")
    # A breastplate like a gate: an arch of tile with the pool in it.
    o = [(-.085, 0), (.085, 0), (.095, .17), (.070, .25), (0, .32), (-.070, .25), (-.095, .17)]
    m = tr(0, .30, .172) @ rot(-3, 0, 0)
    g.put(t, vm.moved(g.pane(o, 5, .012), m), lambda co: g.ramp([(0, "8FF0EE"), (.5, "24B4CE"), (1, "0B4F8E")], (co.y - .3) / .32), "rgb:FFFFFF+bright")
    t.add(vm.moved(vm.tube([(x, y, .004) for x, y in o + o[:1]], .013, 6), m), gold)
    t.add(vm.moved(vm.ellipsoid(.030, .030, .012, 12, 6), m @ tr(0, .165, .016)), "E6FFFBg")
    belt = g.Gown([(.19, .202, .162), (.05, .224, .184)], folds=2, deep=0)
    g.put(t, belt.cloth(cols=24, rows=2, lift=.010, thick=.018)[0], deep, "rgb:FFFFFF+ink")
    t.add(belt.strip(.35, .65, lift=.018), "team")
    # A dome on each shoulder.
    for q, node in ((1, "arm_l"), (-1, "arm_r")):
        arm = s.on(node)
        m = tr(.02 * q, -.005, 0) @ rot(0, 0, -12 * q)
        arm.add(vm.moved(onion(.115, .24), m), blue)
        ribs(arm, m, .115, .24, 6, gold, .006)
        arm.add(vm.moved(vm.torus(.100, .016, 20, 6), m), gold)
    # The crown is the great dome.
    h = s.on("head")
    h.add(vm.moved(vm.ellipsoid(.150, .165, .160, 18, 10), tr(0, .135, -.03)), "F4FBFB")
    h.add(vm.moved(vm.cylinder(.158, .150, .060, 22, .006), tr(0, .235, -.012)), "FFFFFF")
    h.add(vm.moved(vm.torus(.158, .013, 22, 6), tr(0, .205, -.012)), gold)
    m = tr(0, .262, -.012)
    h.add(vm.moved(onion(.172, .31, 20), m), blue)
    ribs(h, m, .172, .31, 9, gold)
    h.add(vm.moved(vm.torus(.142, .014, 22, 6), m), gold)
    h.add(vm.moved(vm.ellipsoid(.024, .024, .024, 10, 6), m @ tr(0, .31, 0)), "FFF3C4g")
    h.add(vm.moved(vm.ellipsoid(.024, .036, .016, 10, 6), tr(0, .236, .150)), "7FE6F2g")
    # The palace of haze.
    p = s.on("_palace", like="torso")
    for q in (-1, 1):
        for x, w, y1, r in ((.27, .046, .84, .066), (.42, .036, .60, .052)):
            p.add(vm.moved(vm.cylinder(w, w, y1 - .12, 12), tr(q * x, .12, -.32)), "A8ECF4a")
            p.add(vm.moved(onion(r, .20, 12), tr(q * x, y1, -.32)), "FFE2A6a")
            p.add(vm.moved(vm.torus(w + .010, .008, 14, 4), tr(q * x, y1, -.32)), "FFF3C4g")
            p.add(vm.moved(vm.torus(w + .008, .007, 14, 4), tr(q * x, y1 - .20, -.32)), "team")
    # The crescent pool behind the head, open at the top.
    hal = s.on("_halo")
    R, thick = .45, .14
    n = 26
    outer = [(R * math.sin(math.radians(a)), R * math.cos(math.radians(a))) for a in [lerp(42, 318, i / n) for i in range(n + 1)]]
    inner = []
    for i in range(n + 1):
        a = math.radians(lerp(42, 318, i / n))
        w = thick * max(math.sin(math.pi * i / n), 0) ** .7 + .002
        inner.append(((R - w) * math.sin(a), (R - w) * math.cos(a) + .012 * math.sin(math.pi * i / n)))
    bm = vm.bmesh.new()
    rows = []
    for (ox, oy), (ix, iy) in zip(outer, inner):
        rows.append([bm.verts.new((lerp(ox, ix, u / 3), lerp(oy, iy, u / 3), z)) for z, us in ((.012, (0, 1, 2, 3)), (-.012, (3, 2, 1, 0))) for u in us])
    for a, b in zip(rows, rows[1:]):
        for i in range(8):
            j = (i + 1) % 8
            if len({a[i], a[j], b[j], b[i]}) == 4:
                bm.faces.new((a[i], a[j], b[j], b[i]))
    vm.bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=1e-5)
    vm.bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    g.put(hal, bm, lambda co: g.ramp([(0, "0B5FA0"), (.6, "2FB8DA"), (1, "B8F8F4")], .5 + .5 * math.sin(co.x * 14 + 3 * math.sin(co.y * 11))), "rgb:FFFFFF+bright")
    for line, r in ((outer, .011), (inner, .008)):
        hal.add(vm.tube([(x, y, 0) for x, y in line], r, 6), gold)
    hal.add(vm.tube([(x * .955, y * .955, .016) for x, y in outer[4:-4]], .006, 4), "E6FFFBg")
    hal.add(vm.tube([(x * .955, y * .955, -.020) for x, y in outer[4:-4]], .010, 4), "team")
    for x, y in (outer[0], outer[-1]):
        hal.add(vm.moved(vm.ellipsoid(.020, .020, .020, 10, 6), tr(x, y, 0)), "E6FFFBg")
    tail(s.on("_cloak_b", like="torso"), 0, .72, -.17, 1.18, .40, .26, "FFFFFF", "24B4CE", 0, (.64, .72), 8)
    for q, node in ((1, "_cloak_l"), (-1, "_cloak_r")):
        tail(s.on(node, like="torso"), q * .20, .70, -.12, .92, .15, .22, "1FB4C4", "0E6E9A", q * .08, (.72,), 9)
    w = s.on("_pool", like="hips")
    for r, y, m_, col in ((.47, -.865, .014, "7FE6F2g"), (.53, -.88, .010, "F2BE4Aa")):
        w.add(vm.tube([(r * math.sin(a) * (1 + .03 * math.sin(a * 6)), y + .012 * math.sin(a * 4), r * math.cos(a) * (1 + .03 * math.sin(a * 6))) for a in [math.radians(d) for d in range(0, 361, 12)]], m_, 4), col)
    copies(s, lambda: [vm.lathe([(.43, .15), (.37, .5), (.24, .98), (.20, 1.2), (.24, 1.62), (.09, 1.75)], 16), vm.moved(vm.ellipsoid(.16, .18, .17, 12, 8), tr(0, 1.82, 0)), onion(.17, .40, 14, 1.94)] + [vm.moved(vm.cylinder(.045, .045, .7, 8), tr(q * .27, 1.12, -.3)) for q in (-1, 1)] + [vm.moved(onion(.066, .2, 8), tr(q * .27, 1.82, -.3)) for q in (-1, 1)])
