"""Star Press (Flagship): Compactor.

A night shift bin of dented dark steel with a star stuck in its teeth. Then a
press in midnight violet enamel and brass, its round mouth open on a small
galaxy, two crushed planets in the top. Last the Diamond Works: black and gold
plates round a white-gold furnace, teeth of cut diamond, a halo of star cubes
and arms like observatories.
"""

import math
import random

import vm
from skinkit import Skin
from skins import _desert as desert
from skins import _islands as isle
from skins import _myths as myths
from vm import Vector, lerp, rot, scl, smoothstep, tr
from voyagers import o6kit as k

BAY, LAMP, WARN = "var:_bay_mat", "var:_lamp_mat", "var:_warn_mat"
MOUTH = .236  # the round window's radius
STAR = [(0, 1), (.27, .32), (.95, .31), (.42, -.14), (.59, -.81), (0, -.42), (-.59, -.81), (-.42, -.14), (-.95, .31), (-.27, .32)]


class Look:
    """What a form is made of."""

    def __init__(self, form):
        if form == 2:
            self.metal, self.dark, self.trim = "D8A24A", "8A5A22", "251640"
            self.enamel = coat("3C2272", "8250C8")
            self.light, self.line = "E9C6FF", "F0C878"
        else:
            self.metal, self.dark, self.trim = "FFC845", "B87E1E", "0F0D14"
            self.enamel = coat("1E1A26", "45404F")
            self.light, self.line = "FFF3CF", "FFD98A"


def coat(low, high):
    """Deep enamel, lighter toward the top."""
    return lambda co: isle.mix(low, high, smoothstep(-.55, .55, co[1]) * .8 + .25 * isle.cloud(co, 5, 2))


def star(r, thick=.3):
    """A five-pointed star with a ridge on every arm, facing +Z."""
    import bmesh
    bm = bmesh.new()
    ring = [bm.verts.new((x * r, y * r, 0)) for x, y in reversed(STAR)]
    for z in (r * thick, -r * thick):
        tip = bm.verts.new((0, 0, z))
        for a, c in zip(ring, ring[1:] + ring[:1]):
            bm.faces.new((a, c, tip))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    return bm


def diamond(r, h):
    """A cut diamond, its point along -Y."""
    return vm.lathe([(.001, -h * .70), (r * .55, -h * .32), (r, 0), (r * .74, h * .20), (r * .45, h * .26), (.001, h * .26)], 8)


def heavens(pen, at, w, h, seed, look, n=7):
    """Stars let into a panel w x h that faces +Z, joined by a thin line."""
    rnd = random.Random(seed)
    pts = [((i / (n - 1) - .5) * w * .84, rnd.uniform(-.42, .42) * h) for i in range(n)]
    if h > w:
        pts = [(rnd.uniform(-.40, .40) * w, (i / (n - 1) - .5) * h * .84) for i in range(n)]
    lines = [vm.tube([Vector((*a, .002)), Vector((*c, .002))], .003, 4) for a, c in zip(pts, pts[1:])]
    isle.plain(pen, vm.merge(*lines), look.line, at, ao=False)
    pen.add(vm.merge(*[vm.moved(myths.star(rnd.uniform(.018, .032), .38, 4, .25), tr(x, y, .006)) for x, y in pts]), look.light + "g", at, flat=True)


# ------------------------------------------------------------------ form 1

def night_shift(s):
    """The bin it was, in dark steel, with what the night left on it."""
    lamps = {"n": 0}

    def change(p):
        # The second lamp is dead: its glass is gray and cracked.
        if p["role"] == "var:_lamp_mat":
            lamps["n"] += 1
            if lamps["n"] == 2:
                p["role"], p["color"] = "rgb:FFFFFF+ink", lambda co: isle.rgb("5A6070")
        return True
    s.body(change=change)
    h = s.on("head")
    crack = [(-.052, .036), (-.018, .010), (-.030, -.012), (.006, -.026), (.020, -.052)]
    for line in (crack, [(-.018, .010), (.020, .022), (.052, .014)], [(.006, -.026), (.044, -.030)]):
        isle.plain(h, vm.tube([Vector((-.150 + x, -.004 + y, .118 - (x * x + y * y) * 6)) for x, y in line], .0038, 4), "14161C", ao=False)
    # A star caught between the teeth, still warm.
    d = s.on("_door_l")
    m = tr(-.440, .080, .070) @ rot(z=16)
    d.add(star(.100, .34), "FFE9A0g", m, flat=True)
    d.add(star(.074, .40), "FFFBE8g", m @ tr(0, 0, .012), flat=True)
    # Its dust, in every scratch.
    rnd = random.Random(6)
    for name, q in (("_door_l", 1), ("_door_r", -1)):
        p = s.on(name)
        for i in range(5):
            x, y, ln, a = -q * rnd.uniform(.06, .36), rnd.choice((-1, 1)) * rnd.uniform(.30, .42), rnd.uniform(.05, .12), rnd.uniform(20, 60) * q
            c = tr(x, y, .037) @ rot(z=a)
            isle.plain(p, k.bar(ln, .006, .004), "2A2D34", c, ao=False)
            p.add(vm.merge(*[vm.moved(myths.star(rnd.uniform(.007, .014), .4, 4, .3), tr(ln * u, rnd.uniform(-.010, .010), .004)) for u in (-.4, -.1, .15, .42)]), "FFE9A0g", c, flat=True)
    t = s.on("torso")
    for q in (-1, 1):
        for i in range(6):
            c = tr(.524 * q, rnd.uniform(.20, .90), rnd.uniform(-.26, .26)) @ rot(y=90 * q) @ rot(z=rnd.uniform(-60, 60))
            isle.plain(t, k.bar(.11, .006, .004), "2A2D34", c, ao=False)
            t.add(vm.merge(*[vm.moved(myths.star(rnd.uniform(.008, .015), .4, 4, .3), tr(u, rnd.uniform(-.010, .010), .004)) for u in (-.045, -.01, .035)]), "FFE9A0g", c, flat=True)
    # Two more small stars, half pressed, in the scrap.
    c = s.on("_cube")
    c.add(star(.060, .4), "FFE9A0g", tr(.09, .222, .06) @ rot(x=-80, z=20), flat=True)
    c.add(star(.045, .4), "FFE9A0g", tr(-.12, .05, .222) @ rot(z=-14), flat=True)
    # The flap that was once a lid.
    f = s.on("_hopper")
    m = rot(x=-60)
    f.add(k.block(.78, .022, .34, .008), "565E6B", m @ tr(0, .012, .180), flat=True)
    for x in (-.30, 0, .30):
        f.add(k.block(.040, .016, .30, .005), "3A404B", m @ tr(x, .028, .180), flat=True)
    f.add(vm.moved(vm.cylinder(.018, .018, .74, 8), tr(-.37, 0, 0) @ rot(z=-90)), "8E96A2m")
    f.add(k.block(.60, .020, .012, .003), "team", m @ tr(0, -.004, .200), flat=True)


# ------------------------------------------------------------------ forms 2 and 3: the press

def housing(s, form, a):
    p = s.on("torso")
    for q in (-1, 1):
        p.add(k.block(.070, .92, .70, .014), a.enamel, tr(.455 * q, .52, -.005), flat=True)
        m = tr(.492 * q, .52, -.005) @ rot(y=90 * q)
        # A framed panel of night on each side.
        p.add(vm.slab(k.chamfered(.52, .74, .07), .022, .006, 1), a.metal + "m", m, flat=True)
        p.add(vm.slab(k.chamfered(.465, .685, .06), .022, .004, 1), a.trim, m @ tr(0, 0, .005), flat=True)
        heavens(p, m @ tr(0, 0, .018), .42, .62, 3 + q, a, 8)
    p.add(k.block(.92, .92, .07, .014), a.enamel, tr(0, .52, -.345), flat=True)
    isle.plain(p, k.block(.82, .84, .012, .003), a.trim, tr(0, .53, -.304), True)
    for q in (-1, 1):
        isle.plain(p, k.block(.012, .84, .60, .003), a.trim, tr(.413 * q, .53, -.02), True)
        p.add(k.block(.018, .78, .030, .004), BAY, tr(.402 * q, .53, .250), flat=True)
    # Corner posts turned like the legs of a fine instrument.
    for x in (-.482, .482):
        for z in (-.360, .345):
            p.add(vm.lathe([(.050, .05), (.050, .12), (.036, .15), (.036, .46), (.046, .49), (.046, .55), (.036, .58), (.036, .89), (.050, .92), (.050, .985)], 12), a.metal + "m", tr(x, 0, z))
    # Foot and brow: stepped plates, with the team's light between.
    for y, w, d, h in ((.030, 1.05, .84, .070), (1.005, 1.05, .84, .055)):
        p.add(k.block(w, h, d, .016), a.enamel, tr(0, y, -.005), flat=True)
    p.add(vm.band(.066, .100, .528, .424, 11.0, .020, 44, 0, -.005), "team")
    for y in (-.012, .052, .972, 1.040):
        p.add(vm.band(y, y + .016, .536, .430, 11.0, .020, 44, 0, -.005), a.metal + "m")
    # The funnel.
    z0 = -.04
    rows = [(1.035, .34, .27), (1.110, .36, .285), (1.215, .43, .345), (1.275, .45, .362)]
    shell = [[Vector((math.copysign(abs(math.sin(t)) ** .36, math.sin(t)) * rx, y, z0 + math.copysign(abs(math.cos(t)) ** .36, math.cos(t)) * rz)) for y, rx, rz in rows] for t in [2 * math.pi * i / 32 for i in range(33)]]
    out, back = k.shell(shell, .026)
    p.add(vm.merge(out, back), a.enamel)
    p.add(vm.band(1.262, 1.298, .462, .374, 5.5, .036, 44, 0, z0), a.metal + "m")
    p.add(vm.band(1.296, 1.306, .452, .364, 5.5, .012, 44, 0, z0), "team")
    p.add(vm.band(1.040, 1.062, .356, .286, 5.5, .020, 36, 0, z0), a.metal + "m")
    isle.plain(p, k.bar(.64, .012, .50), a.trim, tr(0, 1.10, z0))
    if form == 3:
        # Small diamonds set round the rim.
        for i in range(14):
            t = 2 * math.pi * (i + .5) / 14
            w = isle.oval(.468, .380, math.degrees(t), 5.5)
            p.add(vm.moved(diamond(.022, .030), rot(x=90)), "EAF8FFbm", isle.facing(w + Vector((0, 1.280, z0)), isle.oval_way(.46, .37, math.degrees(t), 5.5)) @ tr(0, 0, .004), flat=True)
    # The back: a brass plate with a little model of the heavens, or a sun of gold.
    m = tr(0, .55, -.385) @ rot(y=180)
    p.add(vm.moved(vm.cylinder(.285, .275, .030, 28, .006), rot(x=90)), a.metal + "m", m)
    p.add(vm.moved(vm.cylinder(.248, .248, .010, 28), rot(x=90)), a.trim, m @ tr(0, 0, .026))
    if form == 2:
        for r, ang, size, c in ((.090, 40, .026, "5FD0C0"), (.150, 160, .034, "F0A050"), (.212, 275, .028, "E58AD0")):
            p.add(vm.moved(vm.torus(r, .005, 30, 4), rot(x=90)), a.metal + "mn", m @ tr(0, 0, .042))
            p.add(vm.ellipsoid(size, size, size, 10, 7), c, m @ tr(math.cos(math.radians(ang)) * r, math.sin(math.radians(ang)) * r, .052))
        p.add(vm.ellipsoid(.046, .046, .034, 12, 8), BAY, m @ tr(0, 0, .040))
    else:
        for i in range(20):
            ln = (.225, .165)[i % 2]
            p.add(vm.slab([(-.016, .062), (.016, .062), (.002, ln)], .016, .003, 1), a.metal + "mn", m @ rot(z=18 * i) @ tr(0, 0, .040), flat=True)
        p.add(vm.moved(diamond(.058, .075), rot(x=90)), "EAF8FFbm", m @ tr(0, 0, .052), flat=True)
    p.add(k.block(.40, .034, .022, .006), "team", tr(0, .905, -.386), flat=True)
    # Two short chimneys where the exhaust was, each with a cap.
    for q in (-1, 1):
        p.add(vm.lathe([(.056, .10), (.056, .16), (.040, .18), (.040, 1.02), (.054, 1.05), (.054, 1.14), (.040, 1.15)], 12), a.metal + "m", tr(.335 * q, .04, -.420))
        for y in (.42, .66):
            p.add(vm.moved(vm.torus(.043, .008, 12, 5), tr(0, 0, 0)), a.dark + "m", tr(.335 * q, y, -.420))
    # The furnace door's little step.
    p.add(k.block(.60, .040, .040, .008), a.metal + "m", tr(0, .058, .425), flat=True)


def doors(s, form, a):
    top = .445
    for name, q in (("_door_l", 1), ("_door_r", -1)):
        p = s.on(name)
        f = tr() if q > 0 else scl(-1, 1, 1)
        hinge = .49

        # A sheet from the window's rim out to the frame.
        r = MOUTH + .010
        corner = math.atan2(hinge, top)
        turns = sorted([math.pi * i / 14 for i in range(15)] + [corner, math.pi - corner])
        grid = []
        for t in turns:
            x, y = math.sin(t), math.cos(t)
            far = min(hinge / max(x, 1e-6), top / max(abs(y), 1e-6))
            grid.append([Vector((-hinge + .004 + x * g * .992, y * g, .033)) for g in (r, (r + far) / 2, far)])
        p.add(vm.merge(*k.shell(grid, .066)), lambda co: isle.mix(*(("452A82", "7A4AC0") if form == 2 else ("1C1924", "3C3746")), co[1] + .5), f, flat=True, ao=False)
        # A metal frame on the outside, and the rim of the window.
        for bar_, at in ((k.block(.030, top * 2, .020, .004), (-.012, 0)), (k.block(.40, .030, .020, .004), (-.215, top - .016)), (k.block(.40, .030, .020, .004), (-.215, -top + .016))):
            p.add(bar_, a.metal + "m", f @ tr(at[0], at[1], .036), flat=True)
        ring = [Vector((-hinge + (r + .014) * math.sin(t), (r + .014) * math.cos(t), .034)) for t in [math.pi * i / 14 for i in range(15)]]
        p.add(vm.tube(ring, .022, 8), a.metal + "m", f)
        ring2 = [Vector((-hinge + (r + .050) * math.sin(t), (r + .050) * math.cos(t), .036)) for t in [math.pi * (i + .6) / 15 for i in range(15)]]
        p.add(vm.tube(ring2, .007, 5), a.metal + "mn", f)
        # Teeth down the seam, and round the window like a mouth.
        for y in ((.300, .405) if q > 0 else (.352,)):
            for up in (-1, 1):
                tooth(p, f @ tr(-hinge + .045, y * up, .024) @ rot(z=90), .092, .030, form, a)
        for i in range(5):
            t = math.radians(24 + 33 * i)
            tooth(p, f @ tr(-hinge + (r + .012) * math.sin(t), (r + .012) * math.cos(t), .012) @ rot(z=180 - math.degrees(t)), .066, .034, form, a)
        # Rays of metal, or a sprinkle of stars.
        if form == 3:
            for i in range(7):
                t = math.radians(33 + 19 * i)
                far = min(.40, (.448) / max(abs(math.sin(t)), .01), (top - .05) / max(abs(math.cos(t)), .01))
                if far - (r + .07) > .03:
                    ln = far - (r + .07)
                    p.add(k.block(.014, ln, .012, .003), a.metal + "mn", f @ tr(-hinge, 0, .036) @ rot(z=-math.degrees(t)) @ tr(0, r + .07 + ln / 2, 0), flat=True)
        else:
            for x, y, z in ((-.13, .36, .022), (-.30, .37, .014), (-.08, .22, .015), (-.10, -.24, .016), (-.16, -.36, .024), (-.32, -.37, .014)):
                p.add(myths.star(z, .38, 4, .3), a.light + "g", f @ tr(x, y, .038), flat=True)
        # Hinges, and the lining.
        for y in (-.30, .30):
            p.add(vm.cylinder(.034, .034, .12, 10, .006), a.metal + "m", f @ tr(.008, y - .06, .018))
        isle.plain(p, k.block(.18, .84, .010, .003), a.trim, f @ tr(-.105, 0, -.036), True)


def tooth(p, m, ln, w, form, a):
    """One tooth along +Y: brass, or cut diamond."""
    pts = [(-w, 0, .0), (w, 0, .0), (0, 0, .030), (0, ln, .006), (-w * .8, 0, -.018), (w * .8, 0, -.018)]
    p.add(k.shard(pts, .003), ("EAF8FFbm" if form == 3 else a.metal + "m"), m, flat=True)


def brow(s, form, a):
    """Five lamps: moons in brass rims, then five cut stones."""
    h = s.on("head")
    h.add(k.shard([(x * .400, y, .045) for x in (-1, 1) for y in (-.075, .070)] + [(x * .350, y, .080) for x in (-1, 1) for y in (-.062, .056)] + [(x * .400, y, -.080) for x in (-1, 1) for y in (-.080, .080)], .010), a.enamel, flat=True)
    for y in (-.082, .078):
        h.add(k.block(.79, .016, .10, .004), a.metal + "m", tr(0, y, .008), flat=True)
    for i, r in enumerate((.040, .058, .068, .058, .040)):
        m = tr((-.292, -.158, 0, .158, .292)[i], 0, .070) @ rot(x=90)
        h.add(vm.lathe([(r + .018, -.02), (r + .020, .030), (r + .008, .040), (r, .034)], 18, cap0=False, cap1=False), a.metal + "m", m)
        if form == 2:
            h.add(vm.lathe([(r, .020), (r * .9, .034), (r * .55, .048), (.001, .053)], 16, cap0=False), LAMP, m)
            # Each moon a day further on.
            shade = (.72, .38, 0, -.38, -.72)[i]
            if shade:
                sg = 1 if shade > 0 else -1
                grid = [[(sg * r * 1.02 * math.sin(t) * lerp(1, 1 - abs(shade) * 1.3, j), r * 1.02 * math.cos(t), .050 * (1 - .7 * max(abs(math.cos(t)), (1 - j) * math.sin(t))) + .080) for j in (0, .5, 1)] for t in [math.pi * i2 / 8 for i2 in range(9)]]
                h.add(vm.merge(*k.shell(grid, .004)), a.trim, tr((-.292, -.158, 0, .158, .292)[i], 0, 0))
        else:
            h.add(vm.lathe([(r, .020), (r * .98, .030), (r * .66, .056), (.001, .056)], 8, cap0=False), LAMP, m, flat=True)
    # A star on a pin where the beacon was.
    s.on("torso").add(vm.lathe([(.046, 1.030), (.046, 1.050), (.014, 1.062), (.010, 1.105)], 10), a.metal + "m", tr(-.435, 0, .290))
    w = s.on("_warn")
    w.add(star(.052, .34), WARN, tr(0, .068, 0), flat=True)
    w.add(vm.moved(vm.torus(.060, .006, 18, 4), rot(x=90)), a.metal + "mn", tr(0, .066, 0))


def insides(s, form, a):
    """The press plate with the galaxy or the furnace on its face."""
    r = s.on("_ram")
    r.add(k.block(.78, .74, .050, .010), a.enamel, flat=True)
    for x in (-.375, .375):
        r.add(k.block(.030, .74, .062, .006), a.metal + "m", tr(x, 0, 0), flat=True)
    for y in (-.355, .355):
        r.add(k.block(.78, .030, .062, .006), a.metal + "m", tr(0, y, 0), flat=True)
    for x in (-.31, .31):
        for y in (-.29, .29):
            r.add(vm.moved(diamond(.034, .05), rot(x=90)), ("EAF8FFbm" if form == 3 else a.metal + "m"), tr(x, y, .030), flat=True)
    g = s.on("_galaxy")
    g.place = scl(1.22, 1.22, 1.0)
    if form == 2:
        for arm in range(2):
            for c, off, w0 in (("8A54E0g", 0, .050), ("F3B8FFg", 10, .022)):
                pts, rad = [], []
                for i in range(19):
                    t = i / 18
                    an = math.radians(arm * 180 + off + 400 * t)
                    rr = .050 + .235 * t
                    pts.append(Vector((math.cos(an) * rr, math.sin(an) * rr, .004 + (.006 if off else 0))))
                    rad.append(w0 * (1 - .80 * t))
                g.add(vm.moved(vm.tube(pts, .02, 6, rad), scl(1, 1, .45)), c)
        g.add(vm.ellipsoid(.080, .080, .050, 14, 8), BAY)
        rnd = random.Random(4)
        for i in range(20):
            an, rr = rnd.uniform(0, 6.28), rnd.uniform(.12, .30)
            g.add(myths.star(rnd.uniform(.008, .016), .4, 4, .3), "FFF3D8g", tr(math.cos(an) * rr, math.sin(an) * rr, .030), flat=True)
    else:
        for i in range(12):
            ln = (.285, .215)[i % 2]
            g.add(vm.slab([(-.030, .120), (.030, .120), (.004, ln)], .018, .004, 1), a.metal + "m", rot(z=30 * i), flat=True)
        g.add(vm.moved(vm.torus(.128, .018, 26, 6), rot(x=90)), a.metal + "m")
        g.add(vm.ellipsoid(.116, .116, .052, 18, 10), BAY)
        g.add(vm.moved(vm.torus(.195, .008, 28, 5), rot(x=90)), BAY)


def crushed(s, form, a):
    c = s.on("_cube")
    if form == 2:
        # Two worlds, pressed square: one of amber bands, one of teal seas.
        amber = lambda co: isle.mix("F6D08A", "C2652E", .5 + .5 * math.sin(co[1] * 62 + 1.4 * math.sin(co[0] * 14)))
        sea = lambda co: isle.mix("2D8C93", "BFE6B0", smoothstep(.50, .62, isle.cloud(co, 9, 6)))
        m = tr(-.085, -.045, .02) @ rot(4, 14, 5)
        c.add(cube(.250, 5), amber, m)
        ring = vm.moved(vm.lathe([(.178, -.004), (.212, -.004), (.212, .004), (.178, .004)], 28, cap0=False, cap1=False), rot(x=12, z=-16))
        c.add(ring, "FFE2A8m", m, flat=True)
        c.add(cube(.200, 5), sea, tr(.135, .020, -.045) @ rot(-10, -24, -8))
        c.add(gold_strap(.258), a.metal + "m", m, flat=True)
        c.add(k.block(.60, .02, .44, .004), a.trim, tr(0, -.205, 0), flat=True)
    else:
        c.add(k.block(.300, .300, .300, .030), "FFF0BEg", tr(0, -.010, 0) @ rot(0, 20, 0), flat=True)
        for i in range(3):
            c.add(gold_strap(.312), a.metal + "m", tr(0, -.010, 0) @ rot(0, 20, 0) @ (tr(), rot(z=90), rot(x=90))[i], flat=True)
        for x in (-1, 1):
            for y in (-1, 1):
                for z in (-1, 1):
                    c.add(k.block(.060, .060, .060, .010), a.metal + "m", tr(0, -.010, 0) @ rot(0, 20, 0) @ tr(x * .142, y * .142, z * .142), flat=True)
        c.add(k.block(.60, .02, .44, .004), a.trim, tr(0, -.205, 0), flat=True)
    # The flap: a half lid of enamel with a metal hem.
    f = s.on("_hopper")
    m = rot(x=-60)
    f.add(k.block(.80, .026, .33, .010), a.enamel, m @ tr(0, .014, .175), flat=True)
    f.add(k.block(.82, .034, .030, .006), a.metal + "m", m @ tr(0, .014, .335), flat=True)
    for x in (-.395, .395):
        f.add(k.block(.026, .034, .33, .006), a.metal + "m", m @ tr(x, .014, .175), flat=True)
    f.add(star(.090, .10), a.metal + "m", m @ tr(0, .028, .175) @ rot(x=-90), flat=True)
    f.add(vm.moved(vm.cylinder(.020, .020, .78, 8), tr(-.39, 0, 0) @ rot(z=-90)), a.metal + "m")


def cube(size, n):
    """A ball pressed into a cube: soft corners and enough points to paint."""
    r = size / 2
    rows = []
    for j in range(n + 3):
        t = -1 + 2 * j / (n + 2)
        e = (1 - abs(t) ** 6) ** (1 / 6)
        rows.append((t * r, max(e, .35) * r, max(e, .35) * r, 6.0))
    return vm.loft(rows, 20, 0.0, 0.0)


def gold_strap(size):
    """A square hoop round a cube, level."""
    return vm.merge(*[vm.moved(k.block(size + .012, .030, .012, .003), rot(y=90 * i) @ tr(0, 0, size / 2)) for i in range(4)])


def jar(s, form, a):
    """A star kept in a jar, at its back."""
    s.on("torso").add(vm.tube([(-.40, .665, -.37), (-.40, .665, -.48), (-.40, .690, -.505)], .011, 6), a.metal + "m")
    c = s.on("_can")
    c.add(vm.moved(vm.torus(.030, .006, 12, 5), rot(z=90)), a.metal + "m", tr(0, -.024, 0))
    c.add(vm.lathe([(.034, -.052), (.040, -.058), (.040, -.076), (.030, -.082)], 12), a.metal + "m")
    c.add(vm.lathe([(.030, -.082), (.054, -.104), (.056, -.170), (.044, -.190)], 14), "D8E4FFc")
    c.add(star(.036, .35), "FFF0B8g", tr(0, -.138, 0) @ rot(y=30), flat=True)
    c.add(vm.lathe([(.046, -.186), (.052, -.190), (.050, -.204)], 14), a.metal + "m")


def arm(s, name, hand, q, form, a):
    b = s.b
    upper, fore = b.arm(name, -.370)
    u, f = s.on(name, weights=upper), s.on(name, weights=fore)
    # The shoulder is a dome with a slit, like the roof of an observatory.
    u.add(vm.moved(vm.cylinder(.140, .140, .080, 20, .008), tr(-.100 * q, 0, 0) @ rot(z=-90 * q)), a.metal + "m")
    dome = vm.moved(vm.lathe([(.150 * math.cos(t), .150 * math.sin(t)) for t in [math.pi / 2 * i / 6 * .98 for i in range(7)]], 22), tr(-.020 * q, 0, 0) @ rot(z=-55 * q))
    u.add(dome, a.enamel)
    m = tr(-.020 * q, 0, 0) @ rot(z=-55 * q)
    u.add(vm.moved(vm.torus(.150, .013, 24, 6), m), a.metal + "m")
    for z in (-.034, .034):
        u.add(vm.tube([m @ Vector((math.cos(t) * .150 * math.cos(math.asin(z / .150)), math.sin(t) * .150 * math.cos(math.asin(z / .150)), z)) for t in [math.pi * i / 10 for i in range(11)]], .008, 5), a.metal + "mn")
    slit = [[m @ Vector((math.cos(t) * .1505, math.sin(t) * .1505, z)) for z in (-.026, .026)] for t in [math.radians(lerp(18, 162, i / 8)) for i in range(9)]]
    u.add(vm.merge(*k.shell(slit, .004)), (a.light + "g"))
    # Upper tube.
    m = tr(.095 * q, -.205, 0) @ rot(z=25 * q)
    u.add(vm.moved(vm.lathe([(.074, -.17), (.074, .15)], 16), m), a.enamel)
    for y in (-.150, -.02, .11):
        u.add(vm.moved(vm.torus(.076, .013, 18, 6), m @ tr(0, y, 0)), a.metal + "m")
    e = tr(.182 * q, -.375, 0)
    u.add(vm.moved(vm.cylinder(.092, .092, .19, 18, .012), e @ tr(-.095, 0, 0) @ rot(z=-90)), a.metal + "m")
    u.add(vm.moved(vm.cylinder(.060, .060, .215, 14, .006), e @ tr(-.1075, 0, 0) @ rot(z=-90)), a.trim)
    for x in (-.108, .108):
        u.add(vm.moved(diamond(.036, .04), rot(z=-90 if x > 0 else 90)), ("EAF8FFbm" if form == 3 else a.light + "g"), e @ tr(x, 0, 0), flat=True)
    # The forearm: a telescope in three draws, wide end down.
    c = .188 * q
    for y0, y1, r in ((-.430, -.505, .078), (-.505, -.585, .096), (-.585, -.655, .116)):
        f.add(vm.lathe([(r, y1), (r, y0)], 18), a.enamel, tr(c, 0, 0))
        f.add(vm.moved(vm.torus(r + .002, .012, 20, 6), tr(c, y0, 0)), a.metal + "m")
    f.add(vm.band(-.652, -.622, .126, .126, 2, .016, 22, c, 0), "team")
    f.add(vm.moved(vm.torus(.120, .014, 22, 6), tr(c, -.660, 0)), a.metal + "m")
    f.add(vm.tube([Vector((c + .02 * q, -.440, -.105)), Vector((c + .02 * q, -.600, -.140))], .020, 8), a.metal + "m")
    # The hand: a press plate.
    h = s.on(hand)
    h.add(vm.slab(k.chamfered(.395, .340, .055), .085, .010, 1), a.enamel, tr(0, -.180, .005), flat=True)
    h.add(vm.slab(k.chamfered(.335, .280, .045), .022, .006, 1), a.metal + "m", tr(0, -.180, .054), flat=True)
    h.add(vm.slab(k.chamfered(.285, .230, .036), .018, .004, 1), a.trim, tr(0, -.180, .060), flat=True)
    h.add(star(.078, .14), a.metal + "m", tr(0, -.182, .068), flat=True)
    if form == 3:
        for x in (-.105, .105):
            for y in (-.095, -.265):
                h.add(vm.moved(diamond(.020, .028), rot(x=90)), "EAF8FFbm", tr(x, y, .070), flat=True)
    for i in (-1, 0, 1):
        x = i * .122
        h.add(k.block(.098, .085, .086, .014), a.metal + "m", tr(x, -.372, .010) @ rot(x=-12), flat=True)
        h.add(k.block(.088, .080, .074, .016), a.enamel, tr(x, -.440, .036) @ rot(x=-34), flat=True)
    h.add(vm.moved(vm.cylinder(.050, .040, .040, 12, .006), tr(0, -.18, -.036) @ rot(x=-90)), a.metal + "m")


def leg(s, name, foot, q, form, a):
    thigh, shin = s.b.leg(name, -.200, -.420)
    u, f, g = s.on(name, weights=thigh), s.on(name, weights=shin), s.on(foot)
    u.add(vm.lathe([(.120, -.225), (.142, -.200), (.146, -.110), (.128, -.030), (.095, .020)], 18), a.enamel)
    u.add(vm.moved(vm.torus(.140, .014, 22, 6), tr(0, -.215, 0)), a.metal + "m")
    f.add(vm.lathe([(.082, -.430), (.076, -.300), (.086, -.200)], 16), a.metal + "m")
    f.add(vm.band(-.330, -.298, .092, .092, 2, .018, 18), "team")
    for y in (-.262, -.372):
        f.add(vm.moved(vm.torus(.084, .012, 18, 5), tr(0, y, 0)), a.dark + "m")
    g.add(vm.loft([(-.138, .155, .200, 3.2, 0, .020), (-.095, .158, .200, 3.2, 0, .020), (-.050, .130, .160, 2.8, 0, .005), (.012, .098, .105, 2.2)], 24, 0.0, 0.0), a.enamel)
    g.add(vm.band(-.138, -.108, .166, .209, 3.2, .024, 28, 0, .020), a.metal + "m")
    g.add(star(.060, .16), a.metal + "m", tr(0, -.052, .160) @ rot(x=-52), flat=True)


def halo(s, a):
    """Six pressed stars, small bright cubes in gold corners, on a thin ring."""
    h = s.on("_halo")
    h.add(vm.moved(vm.torus(.5, .0075, 48, 5), scl(1, 1, .92)), a.metal + "m")
    for i in range(6):
        p = s.on("_stars[%d]" % i)
        m = rot(y=60 * i) @ rot(20, 45, 12)
        p.add(k.block(.084, .084, .084, .010), "FFF3CFg", m, flat=True)
        for j in range(3):
            p.add(gold_strap(.086), a.metal + "mn", m @ scl(1, .5, 1) @ tr() if j == 0 else m @ (rot(z=90) if j == 1 else rot(x=90)) @ scl(1, .5, 1), flat=True)


def build(b, form=1):
    s = Skin(b, __file__, form)
    if form == 1:
        night_shift(s)
    else:
        a = Look(form)
        s.body(keep=["none"])
        s.on("hips").add(k.block(.70, .10, .46, .014), a.trim, tr(0, -.040, 0), flat=True)
        housing(s, form, a)
        doors(s, form, a)
        brow(s, form, a)
        insides(s, form, a)
        crushed(s, form, a)
        jar(s, form, a)
        for q, x, h in ((1, "arm_l", "hand_l"), (-1, "arm_r", "hand_r")):
            arm(s, x, h, q, form, a)
        for q, x, h in ((1, "leg_l", "_foot_l"), (-1, "leg_r", "_foot_r")):
            leg(s, x, h, q, form, a)
        if form == 3:
            halo(s, a)
    desert.slim(b, 24600)
