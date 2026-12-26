"""Davy's Locker (Flagship): Salvor, and what he should have left down there.

Form 1, Salvage Diver: a copper helmet with barred ports, a canvas suit, and a
sea chest he has only just found, shut, barnacles and all, on his back.
Form 2, Ghost Chest: the lid is up. Teal light and old coins come out of it,
three ghost lights float over it and the copper has gone green.
Form 3, Ship's Bow: the sunken ship came up after its chest. Its whole bow
rides on his shoulders like a hood, with a lit lantern on the bowsprit, lit
portholes and what is left of a sail.
"""

import math
import random

import numpy as np
import vm
from skinkit import Skin, turned
from skins import _bones as o
from skins import _deep_water as w
from skins import _desert as d
from skins import _sea_life as sea
from skins._sea_life import blend, ramp, rgb, smooth
from vm import Vector, lerp, rot, scl, smoothstep, tr
from voyagers import o6kit as k
from voyagers import salvor as sv

GHOST, PALE = "2CC4CCg", "CFFFFAg"
COIN = "E8B840m"
IRON = "4A5458m"
R = .222
MID = tr(0, .092, .022)
METAL = {1: ("8E4A22", "C9793C", "F0B070"), 2: ("5E4A2E", "8C7A4C", "5FB0A0"), 3: ("2E4A48", "4E7F78", "8CC4B4")}
PLANKS = {1: ("4E331E", "8A5E36", "B98A54"), 2: ("33302A", "6A563C", "9A8258"), 3: ("20241F", "4A4636", "7E7758")}


def copper(form, seed=0.0):
    lo, mid, hi = METAL[form]
    return w.mottled((lo, mid, mid, hi) if form < 3 else (lo, mid, hi), 11, seed)


def bolt(pen, p, n, r=.011, c="E8C070m"):
    pen.add(vm.ellipsoid(r, r, r * .7, 6, 4), c + "n", k.place(p, n))


def shiny(pen, bm, paint, local=None, flat=False):
    if pen.place is not None:
        local = pen.place @ local if local is not None else pen.place
    pen.b.add(bm, "rgb:FFFFFF+metal+ink", pen.w, at=pen.at, local=local, flat=flat, color=paint)


def crust(pen, spots, seed=1, r=(.016, .034)):
    """Barnacles in little crowds on (point, normal) spots."""
    rnd = random.Random(seed)
    for p, n in spots:
        p, n = Vector(p), Vector(n).normalized()
        side = n.cross(Vector((0, 1, 0)))
        side = side.normalized() if side.length > .1 else Vector((1, 0, 0))
        up = side.cross(n)
        for j in range(rnd.randint(2, 4)):
            a, q = rnd.uniform(0, 6.3), (0 if j == 0 else rnd.uniform(.028, .048))
            bm, paint = sea.barnacle(rnd.uniform(*r) * (1 if j == 0 else .7), 1.0, 6)
            pen.add(bm, paint, k.place(p + side * math.cos(a) * q + up * math.sin(a) * q - n * .004, n) @ rot(x=90))


# ------------------------------------------------------------------ the helmet

def port(pen, m, r, form, bars=True, lit=False):
    """A round window: frame, glass, bolts and a cross of bars."""
    shiny(pen, turned([(r * .82, -.030), (r * 1.16, -.030), (r * 1.20, .000), (r * 1.12, .026), (r * .92, .030), (r * .84, .012)], 20), copper(form, 3), m @ rot(x=90))
    glass = {1: "0E3038mn", 2: "1A98A4g", 3: "4FE6E2g"}[form]
    pen.add(vm.ellipsoid(r * .90, r * .90, r * .34, 16, 7), glass, m @ tr(0, 0, -.012))
    if form == 1:
        pen.add(vm.ellipsoid(r * .16, r * .24, .006, 8, 4), "DFF6FAbn", m @ tr(-r * .36, r * .38, r * .20 - .004) @ rot(z=-40))
    for i in range(8):
        a = 2 * math.pi * (i + .5) / 8
        bolt(pen, m @ Vector((math.cos(a) * r * 1.03, math.sin(a) * r * 1.03, .028)), (m.to_3x3() @ Vector((0, 0, 1))), r * .085)
    if bars:
        for x in (-.36, .36) if r > .08 else (0,):
            h = math.sqrt(1 - x * x) * r * .95
            for g in (0, 90):
                pen.add(vm.tube([m @ rot(z=g) @ Vector((x * r, y * h, .024 + .040 * (1 - y * y) * r / .12)) for y in (-1, -.5, 0, .5, 1)], r * .066, 5), "E0B060m" if form == 1 else ("8CB8A0m" if form == 2 else "7FA898m"))


def helmet(s, form):
    h = s.on("head")
    shiny(h, vm.ellipsoid(R, R * 1.02, R, 24, 14), copper(form), MID)
    # The corselet: a deep collar bolted to the suit.
    t = s.on("torso")
    shiny(t, vm.deform(turned([(.150, .690), (.176, .690), (.182, .655), (.215, .635), (.270, .600), (.302, .545), (.310, .500), (.300, .492), (.270, .540)], 28), lambda v: Vector((v.x, v.y - .03 * abs(v.x) / .3, v.z * .82 + .030))), copper(form, 5))
    for i in range(12):
        a = 2 * math.pi * (i + .5) / 12
        x, z = math.sin(a) * .296, math.cos(a) * .296 * .82 + .030
        bolt(t, (x, .535 - .03 * abs(x) / .3, z), (math.sin(a), .8, math.cos(a)), .014)
    s.band("torso", (0, .700, .022), .178, (1, .98), thick=.016)
    # Three rings of riveted seam.
    h.add(vm.moved(vm.torus(R + .002, .011, 30, 5), rot(z=90)), "E8C070m" if form == 1 else "9CB89Cm", MID)
    for i in range(14):
        a = math.radians(-60 + 20 * i)
        n = Vector((0, math.sin(a), -math.cos(a)))
        bolt(h, MID @ (n * (R + .008) + Vector((.024, 0, 0))), n, .008)
    port(h, MID @ rot(x=-4) @ tr(0, .004, R - .022), .122, form)
    for q in (-1, 1):
        port(h, MID @ rot(y=82 * q) @ tr(0, .010, R - .024), .066, form)
    if form < 3:
        port(h, MID @ rot(x=-62) @ tr(0, 0, R - .020), .058, form)
        # Air comes in at the back, a wing nut on it.
        shiny(h, vm.lathe([(.040, 0), (.040, .05), (.030, .06), (.030, .10)], 12), copper(form, 8), MID @ rot(y=205) @ rot(x=62) @ tr(0, R - .015, 0))
    if form == 2:
        crust(h, [(MID @ (Vector(n).normalized() * R), n) for n in ((-.6, .7, .3), (.7, .5, -.5), (-.5, .2, -.8), (.3, .9, -.2))], 5, (.014, .026))


# ------------------------------------------------------------------ the chest

W, D, LOW, TOP = .300, .310, -.150, .170


def chest(s, form):
    c = s.on("_chest")
    wood = lambda q: w.planked(PLANKS[form], 26, q * 1.7, 0)
    open_ = form > 1
    n = 5
    for i in range(n):
        y = lerp(LOW, TOP, (i + .5) / n)
        hgt = (TOP - LOW) / n - .006
        for z in (-.020, -.020 - D):
            c.add(k.block(W * 2, hgt, .026, .004), wood(i + z * 9), tr(0, y, z), flat=True)
        for q in (-1, 1):
            c.add(k.block(.026, hgt, D, .004), w.planked(PLANKS[form], 26, i + q, 2), tr(q * (W - .012), y, -.020 - D / 2), flat=True)
    c.add(k.block(W * 2, .024, D + .02, .004), wood(9), tr(0, LOW, -.020 - D / 2), flat=True)
    iron = "5A6468m" if form == 1 else "3E5A58m"
    for x in (-.19, .19):
        c.add(k.block(.050, TOP - LOW + .02, .012, .003), iron, tr(x, (LOW + TOP) / 2, -.020 - D - .018), flat=True)
        for y in (-.11, .02, .13):
            c.add(vm.ellipsoid(.012, .012, .008, 6, 4), "D8C89Cmn", tr(x, y, -.020 - D - .025))
    for q in (-1, 1):
        for y in (LOW + .02, TOP - .02):
            c.add(k.block(.070, .045, .070, .004), iron, tr(q * (W - .025), y, -.020 - D + .025), flat=True)
        # Rope handles.
        c.add(vm.tube([(q * (W + .004), .06, -.10), (q * (W + .060), .02, -.12), (q * (W + .066), -.02, -.175), (q * (W + .060), .02, -.23), (q * (W + .004), .06, -.25)], .014, 6), "C8B07A" if form == 1 else "8A8460")
    c.add(k.block(W * 1.7, .034, .016, .003), "team", tr(0, -.085, -.020 - D - .016), flat=True)
    # Straps to his shoulders.
    t = s.on("torso")
    for q in (-1, 1):
        line = [Vector((.150 * q, .62, -.13)), Vector((.165 * q, .665, .00)), Vector((.175 * q, .600, .175)), Vector((.180 * q, .440, .262)), Vector((.170 * q, .290, .262))]
        pts = smooth(line, 3)
        t.add(vm.ribbon(pts, [Vector((q * .15, max(0, 1 - i / 6), (i - 4) / 6)) for i in range(len(pts))], .055, .012), "7A4B2C" if form == 1 else "3A3428", flat=True)
    crust(c, [((-.13, .02, -.350), (0, 0, -1)), ((.27, -.10, -.350), (0, 0, -1)), ((-.313, -.04, -.13), (-1, 0, 0)), ((.313, .10, -.20), (1, 0, 0)), ((.05, .10, -.350), (0, 0, -1))][:5 if form > 1 else 4], 3)
    if form > 1:
        for x, y in ((-.24, .13), (.10, -.03)):
            for a, ln in ((0, .13), (25, .10), (-22, .09)):
                c.add(vm.tube([(x, y, -.352), (x + .02 * math.sin(a), y - ln * .5, -.366), (x + math.sin(math.radians(a)) * ln, y - ln, -.356)], .010, 5, [.010, .012, .004]), "3E7A54")
    lid(s, form, wood, iron)
    if not open_:
        return
    # Inside: light, and more coins than a chest that size can hold.
    c.add(k.block(W * 1.86, .020, D - .03, .004), GHOST, tr(0, TOP - .045, -.020 - D / 2), flat=True)
    rnd = random.Random(7)
    coins = []
    for i in range(34 if form == 2 else 26):
        a, q = rnd.uniform(0, 6.3), rnd.random() ** .6
        x, z = math.cos(a) * q * .25, math.sin(a) * q * .115
        coins.append(vm.moved(vm.cylinder(.030, .030, .009, 9), tr(x, TOP - .030 + .075 * (1 - q * q) + rnd.uniform(0, .01), -.020 - D / 2 + z) @ rot(x=rnd.uniform(-50, 50), z=rnd.uniform(-50, 50))))
    c.add(vm.merge(*coins), COIN)
    c.add(vm.deform(vm.ellipsoid(.255, .070, .120, 12, 5), lambda v: v), "B88420m", tr(0, TOP - .035, -.020 - D / 2))
    g = s.on("_coins")
    drip = []
    for i in range(9):
        drip.append(vm.moved(vm.cylinder(.027, .027, .008, 9), tr(.012 * math.sin(i * 2.4), .060 - .042 * i, .012 - .006 * abs(i - 4) + .010 * math.cos(i * 1.7)) @ rot(x=62 + 22 * math.sin(i * 1.9), z=25 * math.cos(i * 2.7))))
    g.add(vm.merge(*drip), COIN)
    g.add(vm.tube([(0, .07, .012), (.008, -.10, .006), (0, -.30, .008)], .005, 4), "9A7020")
    # A pearl string and a goblet over the edge.
    c.add(vm.merge(*[vm.moved(vm.ellipsoid(.013, .013, .013, 6, 4), tr(-.17 + .010 * i, TOP + .025 - .0011 * (i - 3) ** 2 * 2.2, -.335 - .010 * math.sin(i))) for i in range(11)]), "F4F0E4")
    c.add(turned([(0, 0), (.030, 0), (.030, .008), (.008, .016), (.008, .050), (.034, .070), (.038, .110), (.030, .108), (.024, .075)], 10), COIN, tr(-.16, TOP + .020, -.13) @ rot(z=24, x=-12))
    for i in range(3):
        wisp(s.on("_lights[%d]" % i), (.044, .036, .050)[i], i)


def wisp(p, r, seed):
    """A ghost light: a bright heart, a pale body with a tail, two dark eyes."""
    p.add(vm.ellipsoid(r * .62, r * .70, r * .62, 9, 6), "FFFFFFg")
    body = [(r * .85, -r * .55), (r * 1.05, 0), (r * .85, r * .60), (r * .45, r * 1.25), (r * .10, r * 2.3)]
    bm = turned([(0, -r)] + body, 9)
    p.add(vm.deform(bm, lambda v: Vector((v.x + .25 * r * math.sin(v.y / r * 1.6 + seed), v.y, v.z))), "58F0EAa")
    for q in (-1, 1):
        for z in (-1, 1):
            p.add(vm.ellipsoid(r * .15, r * .24, r * .10, 6, 4), "06282Cn", tr(q * r * .34, r * .16, z * r * .98))


def lid(s, form, wood, iron):
    """Half a barrel on two hinges. Shut in form 1, thrown back after that."""
    p = s.on("_lid")
    m = tr() if form == 1 else tr(0, .020, .020) @ rot(x=108)
    n, hgt = 7, .115
    for i in range(n):
        a = math.pi * (i + .5) / n
        z, y = -D / 2 + math.cos(a) * D / 2, .012 + math.sin(a) * hgt
        ang = math.degrees(math.atan2(math.cos(a) * D / 2, math.sin(a) * hgt))
        p.add(k.block(W * 2 + .012, .024, D * .245, .004), wood(20 + i), m @ tr(0, y, z) @ rot(x=ang * .62), flat=True)
    for q in (-1, 1):
        pts = [(math.cos(math.pi * j / 10) * D / 2, math.sin(math.pi * j / 10) * hgt) for j in range(11)]
        p.add(vm.slab(pts, .024, .003, 1), wood(30 + q), m @ tr(q * (W - .010), .010, -D / 2) @ rot(y=90), flat=True)
    for x in (-.19, .19):
        band = [m @ Vector((x, .016 + math.sin(math.pi * j / 10) * (hgt + .016), -D / 2 + math.cos(math.pi * j / 10) * (D / 2 + .012))) for j in range(11)]
        up = [(m.to_3x3() @ Vector((0, math.sin(math.pi * j / 10), math.cos(math.pi * j / 10)))) for j in range(11)]
        p.add(vm.ribbon(band, up, .050, .010), iron, flat=True)
    # The lock, and in form 1 the padlock nobody has tried yet.
    p.add(k.block(.100, .090, .018, .004), "D8A848m", m @ tr(0, .020, -D - .020), flat=True)
    if form == 1:
        p.add(k.block(.080, .076, .036, .010), "8C98A0m", tr(0, -.060, -D - .042), flat=True)
        p.add(vm.tube([(-.026, -.025, -D - .042), (-.026, .010, -D - .042), (0, .028, -D - .042), (.026, .010, -D - .042), (.026, -.025, -D - .042)], .009, 6), "C8D0D4m")
        p.add(k.bar(.012, .030, .006), "14181A", tr(0, -.062, -D - .062))
    else:
        p.add(k.block(W * 1.80, .014, D * .80, .004), "1B7F8Cg" if form == 2 else GHOST, m @ tr(0, .020, -D / 2), flat=True)
    crust(p, [(m @ Vector((-.08, .118, -.17)), m.to_3x3() @ Vector((0, 1, -.1))), (m @ Vector((.25, .100, -.09)), m.to_3x3() @ Vector((0, 1, .4)))], 9)


# ------------------------------------------------------------------ the rest of him

def rig(s, form):
    t = s.on("torso")
    B = sv.BODY
    if form < 3:
        # The air hose, coiled at his side on three joints.
        c = "3A4044" if form == 1 else "2C4A48"
        way = [(0, 0, 0), (.10, -.05, .05), (.13, -.13, .06), (.12, -.20, .06), (.10, -.30, .075), (.13, -.38, .06), (.14, -.42, .06), (.10, -.52, .05), (.02, -.55, .05), (-.02, -.50, .06)]
        line = smooth([Vector(p) for p in way], 3)
        joints = [s.b.bone(q) for q in ("_hose", "_hose_b", "_hose_c")]

        def rule(co):
            a, b_ = smoothstep(-.15, -.25, co[1]), smoothstep(-.37, -.47, co[1])
            return {q: v for q, v in zip(joints, (1 - a, a * (1 - b_), a * b_)) if v > 0}
        h = s.on("_hose", rule)
        h.add(vm.tube(line, .026, 8), c)
        for i in range(2, len(line) - 1, 2):
            dr = (line[i + 1] - line[i - 1]).normalized()
            h.add(vm.moved(vm.torus(.027, .006, 8, 4), dr.to_track_quat("Y", "X").to_matrix().to_4x4()), "8C98A0mn", tr(*line[i]))
        shiny(h, vm.lathe([(.034, -.02), (.040, 0), (.034, .05)], 10), copper(form, 9), tr(*line[-1]) @ rot(x=30))
    # Lead weights on the breast, on a chain.
    for q in (-1, 1):
        p, n = B.around(27 * q, .400, .036)
        t.add(vm.slab([(-.055, -.055), (.055, -.055), (.062, .020), (.030, .060), (-.030, .060), (-.062, .020)], .040, .010, 1), "7E8A90m" if form == 1 else "4E6664m", k.place(p, n), flat=True)
    if form == 1:
        # A canvas suit has seams, patches and rope round the waist.
        for y in (.115, .145):
            t.add(k.sweep([B.around(a, y, .030)[0] for a in range(0, 360, 15)], (0, 1, 0), k.ring_pts(.014, .014, 5), close=True), "C8A868")
        for a, y, z in ((150, .30, 14), (-40, .23, -10)):
            t.add(k.plate([(-.045, -.04), (.045, -.04), (.045, .04), (-.045, .04)], .012, .003), "8E7A50", k.place(*B.around(a, y, .010)) @ rot(z=z), flat=True)
    else:
        for a, y in ((60, .30), (-70, .25), (-35, .22), (110, .20)):
            crust(t, [B.around(a, y, .002)], int(a) + 90, (.014, .024))
        # Weed over the shoulders.
        for q in (-1, 1):
            for i in range(4):
                a = lerp(30, 120, i / 3) * q
                p, n = B.around(a, .520, .055)
                ln = .16 + .05 * math.sin(i * 2.7 + q)
                t.add(vm.tube([p, p + n * .020 + Vector((.01, -ln * .5, 0)), p + n * .008 + Vector((-.012, -ln, 0))], .014, 5, [.012, .016, .004]), "2F6E56" if i % 2 else "4A8A62")


def anchor(s, form):
    """The hook: a brass one, or the ship's own anchor."""
    h = s.on("_hook")
    if form == 1:
        return
    c = "5E7C78m" if form == 2 else "6E8C84m"
    h.add(vm.cylinder(.026, .022, .330, 8), c, tr(0, -.350, 0))
    h.add(vm.cylinder(.018, .018, .220, 7), c, tr(-.110, -.060, 0) @ rot(z=-90))
    h.add(vm.torus(.042, .013, 14, 5), c, tr(0, .010, 0) @ rot(x=90))
    arc = [(math.sin(a) * .165, -.215 - math.cos(a) * .165, 0) for a in [math.radians(-78 + 13 * i) for i in range(13)]]
    h.add(vm.tube(arc, .024, 7, [.012] + [.020, .024, .027, .029, .030, .031, .030, .029, .027, .024, .020] + [.012]), c)
    for q in (-1, 1):
        h.add(k.plate([(-.040, 0), (.040, 0), (0, .095)], .016, .004), c, tr(q * .152, -.262, 0) @ rot(z=-14 * q), flat=True)
    crust(h, [((.05, -.375, .025), (0, -.2, 1)), ((-.012, -.16, .024), (0, 0, 1))], 14, (.012, .020))
    if form == 3:
        h.add(vm.tube([(0, .03, 0), (.03, -.06, .032), (-.028, -.13, .030), (.026, -.20, .032), (-.01, -.27, .034)], .009, 5), "2F6E56")


# ------------------------------------------------------------------ the ship

def bow(s):
    """The front of a ship on his shoulders. Local: x to his left, z forward,
    the helmet's middle at (0, .14, .18)."""
    p = s.on("_bow")

    def side(t):                             # half as wide as this at t, stern 0 to stem 1
        return .335 * (1 - t ** 2.7) + .012

    def rail(t):
        return .375 + .050 * (1 - t) ** 2 + .085 * t ** 2

    def low(t):
        return lerp(-.040, .335, smoothstep(.10, .66, t)) + .05 * t

    def at(t, v, q, lift=0.0):
        z = lerp(-.330, .560, t)
        y = lerp(low(t), rail(t), v)
        flare = 1 - .16 * max(0, 1 - v) ** 1.5
        return Vector((q * (side(t) * flare + lift), y, z + .035 * v * t))
    ts = [0, .09, .18, .28, .38, .48, .58, .68, .77, .85, .92, .97, 1]
    n = 6
    rnd = random.Random(21)
    for q in (-1, 1):
        for i in range(n):
            t0 = rnd.uniform(0, .10) if i % 2 else rnd.uniform(.02, .16)      # broken off at the back
            row = [t for t in ts if t > t0 + .02]
            row = [t0] + row
            v0_, v1 = i / n + .008, (i + 1) / n - .008
            grid = [[at(t, v, q, .010 * (n - i) / n * 0) for v in (v0_, (v0_ + v1) / 2, v1)] for t in row]
            a, c = k.shell(grid, .022)
            p.add(vm.merge(a, c), w.planked(("3A5650", "5E7A66", "8E9470", "C2B488"), 22, i * 2.3 + q), flat=False)
        # Rail, a wale of green copper, the team's light under it.
        p.add(vm.tube([at(t, 1.02, q, .004) for t in ts], .020, 6), w.planked(("6A6448", "B8AC7E"), 20, q))
        p.add(vm.tube([at(t, .66, q, .010) for t in ts], .015, 5), "5FA494m")
        p.add(vm.tube([at(t, .83, q, .012) for t in ts], .011, 5), "team")
        p.add(vm.tube([at(t, 0, q, .002) for t in ts], .016, 5), "2C3630")
        # Portholes, somebody home.
        for t in (.24, .46, .66):
            c, nx = at(t, .40 if t < .6 else .46, q, .008), at(t + .05, .4, q) - at(t - .05, .4, q)
            out = Vector((nx.z * q, 0, -nx.x * q)) if nx.z * q * q > 0 else Vector((q, 0, 0))
            m = k.place(c, Vector((abs(out.x) * q, -.05, abs(out.z) * .5)))
            r = .044 if t < .6 else .030
            p.add(vm.torus(r, .012, 14, 5), "7FBCA8m", m @ rot(x=90))
            p.add(vm.ellipsoid(r * .92, r * .92, .010, 12, 5), PALE if t < .6 else GHOST, m)
        crust(p, [(at(t, v, q, .010), (q, -.1, .2 * t)) for t, v in ((.12, .30), (.34, .16), (.56, .28), (.36, .74), (.80, .30))], 30 + q, (.016, .030))
        # Weed along the bottom edge.
        for i in range(6):
            t = lerp(.08, .62, i / 5)
            a = at(t, .02, q)
            ln = rnd.uniform(.08, .16)
            p.add(vm.tube([a, a + Vector((q * .012, -ln * .5, .01)), a + Vector((0, -ln, -.01))], .012, 5, [.010, .014, .003]), "2F6E56" if i % 2 else "57936A")
    # The deck over his head, one plank gone.
    for i in range(7):
        x = lerp(-.27, .27, i / 6)
        if i == 4:
            continue
        end = 1 - (abs(x) / .335) ** 1.4
        z0, z1 = -.33 + rnd.uniform(0, .10), lerp(-.33, .56, min(.93, max(.1, (1 - abs(x) / .345)) ** .37))
        if z1 - z0 > .1:
            p.add(k.block(.078, .018, z1 - z0, .003), w.planked(("44584C", "7E7C58", "B8AC7E"), 24, i * 3.1), tr(x, .372 + .012 * math.sin(i * 2), (z0 + z1) / 2), flat=True)
    # The stem, the bowsprit and a figurehead: a brass skull of a sea serpent would be too much; a star will do.
    stem = [Vector((0, low(1) - .015, .545)), Vector((0, .40, .580)), Vector((0, .475, .600)), Vector((0, .530, .590))]
    p.add(o.along(stem, [.026, .032, .030, .024], 7, per=3), w.planked(("44584C", "A09A70"), 20, 4, 1))
    p.add(vm.tube([(0, .400, .300), (0, .470, .560), (0, .530, .720)], .022, 7, [.028, .024, .016]), w.planked(("6A6448", "BCB084"), 24, 6))
    for z in (.590, .665):
        p.add(vm.moved(vm.torus(.026, .008, 10, 4), tr(0, lerp(.478, .512, (z - .59) / .09), z) @ rot(x=68)), "7FBCA8m")
    shell, paint = sea.starfish(.060, ("F2C66A", "C8803A"))
    p.add(shell, paint, tr(0, .405, .612) @ rot(x=6))
    # Ribs behind, where the rest of the ship used to be.
    for q in (-1, 1):
        for i, z in enumerate((-.345, -.255)):
            p.add(o.along([(q * .10, -.06, z), (q * .26, .02, z - .01), (q * .345, .20, z), (q * .335, .40 + .05 * i, z + .01)], [.020, .024, .020, .010], 6, per=3), w.planked(("44584C", "8E8A64"), 20, i + q, 1))
    # The lantern.
    ln = s.on("_lantern")
    ln.add(vm.torus(.018, .005, 10, 4), "7FBCA8m", tr(0, .060, 0) @ rot(x=90))
    ln.add(turned([(0, .045), (.022, .040), (.046, .010), (.040, .004)], 8), "5FA494m")
    ln.add(vm.ellipsoid(.034, .048, .034, 8, 6), PALE, tr(0, -.045, 0))
    for i in range(6):
        a = 2 * math.pi * i / 6
        ln.add(vm.tube([(math.sin(a) * .040, .008, math.cos(a) * .040), (math.sin(a) * .048, -.045, math.cos(a) * .048), (math.sin(a) * .036, -.100, math.cos(a) * .036)], .005, 4), "5FA494m")
    ln.add(vm.lathe([(.040, -.118), (.044, -.100), (.034, -.094)], 8), "5FA494m")
    # A stump of the mast with a rag of sail on its yard.
    sl = s.on("_sail")
    wood = w.planked(("6A6448", "BCB084"), 24, 9, 0)
    sl.add(vm.tube([(0, -.30, .02), (0, .05, 0), (.01, .175, -.01)], .022, 7, [.026, .022, .016]), w.planked(("6A6448", "BCB084"), 24, 9, 1))
    sl.add(vm.tube([(-.36, .080, -.02), (0, .110, -.022), (.36, .085, -.02)], .014, 6, [.008, .015, .008]), wood)

    def rag(u, t):
        x = lerp(-.34, .34, u)
        cut = .62 + .38 * abs(math.sin(u * 8.3 + .6)) * (.6 + .4 * math.sin(u * 23))
        y = .085 + .02 * (1 - abs(2 * u - 1)) - .480 * t * cut
        return Vector((x * (1 - .10 * t), y, -.030 - .075 * math.sin(math.pi * min(1, t * .9)) - .02 * math.cos(u * 12) * t))
    us = [i / 14 for i in range(15)]
    d.sheet(sl, rag, us, [0, .2, .4, .6, .8, 1], lambda u, t: "8FA498" if int(u * 14) % 3 else "6E887E", lining="5C746C", thick=.007, out=(0, 0, -1))


def build(b, form):
    s = Skin(b, __file__, form)

    def change(p):
        i = p["i"]
        if form > 1 and p["role"] == "tint":
            # Safety yellow does not last down there.
            c = rgb("C8A24A" if form == 2 else "5E8C80")
            p["role"], p["color"] = "rgb:FFFFFF+ink", lambda co: c
        return True
    drop = list(range(44, 87)) + list(range(130, 148)) + [158, 159, 160, 161, 162, 163] + list(range(164, 208)) + list(range(2, 28)) + [101, 102, 103, 104, 105, 106, 107]
    if form > 1:
        drop += list(range(208, 217))
    s.body(drop=drop, change=change)
    helmet(s, form)
    chest(s, form)
    rig(s, form)
    anchor(s, form)
    # Shoulder caps with the team's light.
    for q, a in ((1, "arm_l"), (-1, "arm_r")):
        p = s.on(a)
        shiny(p, vm.ellipsoid(.128, .085, .140, 14, 7), copper(form, 12 + q), tr(.030 * q, .030, 0) @ rot(z=-22 * q))
        p.add(vm.moved(vm.torus(.128, .012, 20, 5), scl(1, 1, 1.08)), "team", tr(.045 * q, -.020, 0) @ rot(z=-22 * q))
    if form == 3:
        bow(s)
    d.slim(b, 26500)
