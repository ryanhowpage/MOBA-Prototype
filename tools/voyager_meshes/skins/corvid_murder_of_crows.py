"""Murder Of Crows (Flagship): Corvid.

Form 1 is a ragged scout in a brown coat under one cloak of black feathers. In
form 2 the cloak starts to come apart: heads look out of it and six crows fly
beside her. Form 3 is the crow king, made from the whole flock: a mask of bone,
a jagged crown, and a collar and hem that are all crows.
"""

import math
import random

import vm
from skins._court import lame, legs, sheet, slim
from skins._flock import BLACK, HORN, RIME, SHEEN, Coat, crow, crow_head, crow_wing, feather, tint
from skins._spirit import Put, fade, repaint
from skinkit import Skin, turned
from vm import Vector, lerp, rot, scl, smoothstep, tr
from voyagers import o6kit as k
from voyagers.corvid import BODY

EYE = "F4F8FFg"
LOOKS = {
    1: dict(coat="6B4F38", coat2="3E2D22", scarf="C7A15A", wrap="8F7A5C", metal="6B665F", low="221F22", high="4B4048", tip="A79C92"),
    2: dict(coat="6A6076", coat2="2E2938", scarf="B9B2A4", wrap="5A5058", metal="8C8A90", low="1B1A22", high="57536A", tip="DDE6F2"),
    3: dict(coat="B4AEBB", coat2="4A4456", scarf="E8E1D0", wrap="2C2832", metal="B9B4AA", low="17161D", high="5D5974", tip="F6FAFF"),
}


def head(s, form):
    look, put, hood = LOOKS[form], Put(s, "head"), Put(s, "_hood")
    # The sealed mask: a dark face plate, two round lamps for eyes and a beak.
    face = "26232A" if form < 3 else "17151A"
    put(k.Skin([(.16, .070, .085), (.12, .108, .130), (.03, .122, .150), (-.06, .112, .138), (-.13, .080, .100)], 2.3).mesh(18, cap0=.3, cap1=.2), face)
    bone = "E9E0CB"
    for side in (-1, 1):
        put(vm.moved(vm.torus(.036, .010 if form < 3 else .014, 14, 5), rot(x=90)), look["metal"] + "m" if form < 3 else bone, tr(.054 * side, .030, .132) @ rot(y=24 * side))
        put(vm.ellipsoid(.030, .030, .012, 12, 6), EYE, tr(.054 * side, .030, .134) @ rot(y=24 * side))
    long, fat = {1: (.17, .046), 2: (.22, .050), 3: (.30, .060)}[form]
    ridge = [(0, -.020, .110), (0, -.022, .110 + long * .45), (0, -.050, .110 + long * .85), (0, -.090, .110 + long)]
    put(vm.tube(ridge, .04, 9, [fat, fat * .82, fat * .46, .004]), {1: look["wrap"], 2: "2A272F", 3: bone}[form])
    if form == 1:
        for i in range(3):
            put(vm.torus(fat * (.98 - .12 * i), .006, 12, 4), "3A2B20", tr(0, -.021, .125 + .036 * i) @ rot(x=90))
    else:
        jaw = [(0, -.062, .095), (0, -.068, .110 + long * .40), (0, -.096, .110 + long * .78)]
        put(vm.tube(jaw, .03, 7, [fat * .66, fat * .50, .004]), "1B191E" if form == 2 else "CFC4AB")
        for side in (-1, 1):
            put(vm.ellipsoid(.005, .005, .014, 5, 4), "0E0D10", tr(.034 * side if form == 3 else .030 * side, -.008, .175) @ rot(y=8 * side))
    if form == 3:
        # The skull over the brow and cheeks, cracked.
        skull = k.Skin([(.165, .074, .090), (.125, .114, .138), (.085, .126, .154), (.055, .128, .158)], 2.3)
        put(skull.sheet(-100, 100, [.160, .125, .085, .066], .012, .014, 15)[0], fade("CFC4AB", "F2EBDA", .06, .15))
        for side in (-1, 1):
            put(vm.tube([(.100 * side, .060, .108), (.116 * side, .0, .078), (.088 * side, -.060, .090), (.040 * side, -.070, .128)], .016, 6, [.018, .018, .014, .008]), bone)
            put(vm.tube([(.026 * side, .150, .118), (.036 * side, .118, .142), (.022 * side, .092, .160)], .0035, 4), "3A3430")
    # The hood, torn along the brim; form 3 wears feathers in its place.
    g = []
    for i in range(17):
        f = lerp(-132, 132, i / 16)
        a = math.radians(f)
        up = math.cos(a)
        col = []
        for t in (0, .14, .36, .62, .86, 1):
            z = lerp(.098 + .040 * max(up, 0) ** 2 - .050 * max(-up, 0), -.225, t)
            fat_ = math.sqrt(max(0.0, 1 - max(0.0, (t - .30) / .72) ** 2.2))
            rag = .012 * math.sin(i * 2.7) if t == 0 else 0
            col.append((math.sin(a) * .160 * fat_, .030 + up * (.172 if up > 0 else .190) * fat_ - .06 * t * t + .020 * max(up, 0) ** 3 * (1 - t), z + rag))
        g.append(col)
    hood(sheet(g, .013), fade(look["coat2"], look["coat"], -.20, .12) if form == 1 else fade("1B1A22", "37333F", -.20, .12))
    rng = random.Random(5)
    n = {1: 0, 2: 9, 3: 13}[form]
    for j, z in enumerate((-.03, -.12)):
        for i in range(n):
            f = lerp(-112, 112, (i + .5 * (j % 2)) / max(n - 1, 1))
            a = math.radians(f)
            q = .97 - .16 * j
            ln = rng.uniform(.13, .17) * (1.0 if form == 2 else 1.25)
            p = Vector((math.sin(a) * .166 * q, .030 + math.cos(a) * .178 * q, z))
            hood(feather(ln, .066, rng), tint(look["low"], look["high"], look["tip"], ln), tr(*p) @ rot(z=-f) @ rot(x=68 - 9 * j))
    hood(vm.tube([(.10 * side, -.130, .06 - .02 * abs(side)) for side in (-1, 0, 1)], .020, 6), look["coat"])
    s.band("head", (0, .060, -.045), 1.0, (.172, .178), (-62, 0, 0), .020)
    if form == 3:
        crown(s)


def crown(s):
    """Broken black iron, lit cold at every point."""
    put = Put(s, "_crown")
    for i in range(11):
        a = 360 * i / 11
        tall = (.235, .130, .180, .110, .205, .150)[i % 6] if i else .270
        w = .030
        spike = [(-w, 0), (w, 0), (w * .62, tall * .55), (w * .9, tall * .62), (.004, tall), (-w * .5, tall * .60), (-w * .8, tall * .40)]
        m = rot(y=a) @ tr(0, .010, .142) @ rot(x=14)
        put(k.plate(spike, .018, .004), "2A2730m", m, flat_=True)
        put(vm.slab([(-.007, tall * .66), (.009, tall * .66), (.004, tall * 1.03)], .024, 0), EYE, m, flat_=True)
    put(vm.moved(turned([(.150, -.010), (.162, -.010), (.166, .040), (.152, .040)], 24), scl(1, 1, 1.04)), "3A3642m")
    for i in range(5):
        a = -60 + 30 * i
        put(vm.ellipsoid(.014, .018, .010, 6, 4), EYE, rot(y=a) @ tr(0, .015, .172))


def coat(s, form):
    """The scout's own coat under it all."""
    look, b = LOOKS[form], s.b
    put, skirt = Put(s, "torso"), Put(s, "torso", legs(b))
    put(BODY.sheet(-178, 178, [.640, .53, .40, .26, .12], .012, .012, 25)[0], fade(look["coat2"], look["coat"], .05, .5))
    skirt(lame(-172, 172, (.176, .132, .12), (.255, .225, -.42 if form < 3 else -.50), .014, 30, scallop=.035), fade(look["coat2"], look["coat"], -.45, .10))
    # The scarf, and its torn ends.
    for i, (y, rx, rz) in enumerate(((.700, .115, .108), (.665, .138, .124), (.632, .152, .130))):
        put(vm.torus(1, .20, 20, 6), look["scarf"], tr(.004 * i, y, .004) @ rot(z=5 * (-1) ** i) @ scl(rx, .13, rz))
    if form < 3:
        for x, ln, z in ((.040, .27, 7), (.085, .20, 13)):
            put(sheet([[Vector((x + u * .034 + .02 * t, .640 - ln * t, .150 + .012 * math.sin(t * 5) - .02 * abs(u))) for t in (0, .35, .7, 1 - .10 * abs(u))] for u in (-1, 0, 1)], .010), look["scarf"], rot(z=0))
    for i in range(4):
        p, n = BODY.on(-.045, .54 - .105 * i, .024)
        put(vm.moved(vm.cylinder(.016, .014, .012, 8), rot(x=90)), look["metal"] + "m", k.place(p, n))
    put(vm.ribbon(*zip(*[BODY.around(lerp(-46, 70, i / 7), lerp(.62, .16, i / 7), .022) for i in range(8)]), .032, .012), "2A2019")
    put(vm.rbox(.09, .10, .055, .3, 2), look["wrap"], tr(.150, .110, .080) @ rot(y=60))
    s.band("torso", (0, .165, 0), 1.0, (.172, .130), thick=.014)
    for name, side in (("leg_l", 1), ("leg_r", -1)):
        leg = Put(s, name)
        shin = k.Skin([(-.50, .070, .076), (-.70, .066, .072), (-.86, .062, .070)], 2.2)
        for i in range(6):
            leg(vm.torus(1, .15, 12, 5), look["wrap"], tr(0, -.54 - .050 * i, .004) @ rot(z=8 * side * (-1) ** i, x=5) @ scl(.075, .16, .083))


def cloak(s, form):
    """One cloak in five pieces: back and sides, each with a lower half that
    swings on its own, all of black feathers with a cold edge."""
    look = LOOKS[form]
    hem = {1: -.40, 2: -.62, 3: -.80}[form]
    wide = {1: ((.180, .150), (.262, .215), (.320, .275), (.345, .310)), 2: ((.185, .155), (.280, .235), (.345, .305), (.385, .350)), 3: ((.190, .160), (.300, .250), (.380, .330), (.440, .410))}[form]
    c = Coat(.690, hem, wide)
    paint = lambda ln: tint(look["low"], look["high"], look["tip"], ln, {1: .80, 2: .60, 3: .55}[form])
    parts = (("_cloak", 122, 238), ("_cloak_l", 42, 122), ("_cloak_r", -122, -42))
    for name, d0, d1 in parts:
        up, low = Put(s, name, like="torso"), Put(s, name.replace("cloak", "cloak_low"), like="torso")
        back = name == "_cloak"
        end = 1.0 if back else .62
        base = fade(look["low"], look["coat2"], hem, .4)
        up(c.cloth(d0, d1, 0, .50, 7 if back else 5, 3), base)
        low(c.cloth(d0, d1, .46, end - .06, 7 if back else 5, 3, .002, .10), base)
        ts = [t for t in ((.0, .14, .28, .42, .56, .70, .84) if form < 3 else (.0, .13, .26, .39, .52, .65, .78, .90)) if t < end - .08]
        c.feathers(lambda t: low if t > .46 else up, d0, d1, ts, (17, 14.5 if back else 16) if form < 3 else (20, 17), (.15, .24 if form < 3 else .28), (.080, .092) if form < 3 else (.095, .125), paint, seed=3 + form)
        # Team light, in a line across the cloak.
        y = .24
        up(c.cloth(d0 + 3, d1 - 3, y - .010, y + .014, 8, 1, .050, thick=.012), "team")
    # Clasps at the throat.
    put = Put(s, "torso")
    for side in (-1, 1):
        put(vm.ellipsoid(.026, .026, .014, 10, 6), look["metal"] + "m", tr(.105 * side, .655, .120) @ rot(y=35 * side))
    if form > 1:
        # Heads that look out of the feathers.
        spots = [(150, .30, 0), (205, .37, 1), (176, .50, 0), (75, .28, 1), (-78, .34, 1)]
        if form == 3:
            spots += [(138, .62, 0), (222, .60, 0), (190, .72, 0), (160, .80, 0), (100, .44, 1), (-102, .46, 1)]
        for d, t, _ in spots:
            name = "_cloak" if 122 < d < 238 else "_cloak_l" if d > 0 else "_cloak_r"
            pen = Put(s, name if t < .46 else name.replace("cloak", "cloak_low"), like="torso")
            crow_head(pen, c.hang(d, t, 0, .058), 1.15, EYE)
    # The collar: short feathers, and in form 3 a ring of crows.
    ruff = Coat(.700, .600, ((.145, .125), (.215, .180)), -.01)
    rng = random.Random(9)
    for j in range(2):
        for i in range(14):
            d = lerp(34, 326, (i + .5 * j) / 13.5)
            ln = rng.uniform(.12, .15) + .02 * form
            put(feather(ln, .070, rng), paint(ln), ruff.hang(d, .1 + .35 * j, 46 - 12 * j, .010, rng.uniform(-8, 8)))
    if form == 3:
        for i, d in enumerate((-128, -92, -56, 56, 92, 128)):
            crow_head(put, ruff.hang(d, .15, 0, .050) @ rot(x=-6 if i % 2 else 8), 1.30, EYE)


def arms(s, form):
    look = LOOKS[form]
    for name, side, i in (("arm_l", 1, 0), ("arm_r", -1, 1)):
        put, sleeve = Put(s, name), Put(s, "_sleeve_l" if side > 0 else "_sleeve_r")
        put(vm.loft([(.07, .055, .060, 2.2), (-.04, .078, .082, 2.2), (-.18, .072, .076, 2.2), (-.34, .066, .070, 2.2), (-.40, .072, .076, 2.2)], 14, cap0=.5, cap1=0), fade(look["coat2"], look["coat"], -.4, .05))
        for j in range(4):
            put(vm.torus(1, .16, 12, 5), look["wrap"], tr(0, -.43 - .030 * j, 0) @ rot(z=9 * (-1) ** j) @ scl(.060, .16, .064))
        cuff = Coat(0, -.10, ((.066, .068), (.080, .082)), 0)
        rng = random.Random(20 + i)
        for j in range(2 if form < 3 else 3):
            for q in range(7):
                d = 360 * (q + .5 * (j % 2)) / 7
                ln = rng.uniform(.10, .13) + .02 * form
                sleeve(feather(ln, .062, rng), tint(look["low"], look["high"], look["tip"], ln), cuff.hang(d, .2 + .3 * j, 22, .004))
        # Her blades are quills with a cold edge.
        blade = Put(s, "_blades[%d]" % i)
        blade(vm.slab([(-.020, -.02), (.020, -.02), (.026, .16), (0, .34 + .03 * form), (-.012, .20)], .012, .003, 1), "26242C" if form < 3 else "E9E0CB", rot(y=90), flat_=True)
        blade(vm.slab([(.020, -.01), (.031, -.01), (.038, .16), (.002, .355 + .03 * form), (.024, .16)], .010, 0), EYE, rot(y=90), flat_=True)


def flock(s, form):
    """The crows on her chest stand in for the drones; the others are loose."""
    for i in range(8):
        put = Put(s, "_shells[%d]" % i)
        crow(put, tr(0, -.030, -.004) @ rot(x=-62), .62, "var:_eye_mats[%d]" % i, folded=True)
    if form == 1:
        return
    for i in range(6):
        big = (.95, .85, 1.0, .9, .8, .9)[i] * (1.0 if form == 2 else 1.12)
        crow(Put(s, "_crows[%d]" % i), None, big, EYE)
        for j, side in enumerate((1, -1)):
            crow_wing(Put(s, "_crow_wings[%d]" % (i * 2 + j)), side, big, (22, 6, -14, 16, 28, 2)[i])


def build(b, form):
    s = Skin(b, __file__, form)
    look = LOOKS[form]
    keep = {0, 1, 146, 147, 148, 150, 151, 152, 153, 166, 167, 168, 170, 171, 172, 173, 186, 205, 193, 212, 195, 214}
    s.body(drop=["drone", "wing", "scout", "head", "@_tail"] + [i for i in range(300) if i not in keep], change=repaint({
        (0, 1): look["coat2"], 146: "3A332E" if form == 1 else "1D1B22", 166: "3A332E" if form == 1 else "1D1B22",
        147: "3B2A1E" if form == 1 else "17161C", 167: "3B2A1E" if form == 1 else "17161C", (150, 153): HORN if form < 3 else "E9E0CB", (170, 173): HORN if form < 3 else "E9E0CB",
        (186, 186): look["coat2"], 205: look["coat2"], 195: "2A2019" if form == 1 else "17161C", 214: "2A2019" if form == 1 else "17161C"}))
    head(s, form)
    coat(s, form)
    cloak(s, form)
    arms(s, form)
    flock(s, form)
    slim(b, .40 if form == 3 else .60, 32 if form == 3 else 70, ("var:", "glow", "team")) if form > 1 else None
