"""Grand Design (Flagship): Orrery, whose first model had a small error.

Brass Model: a bench model of walnut, brass and string with bead planets. Great
Clockwork: dark iron, stained glass arches for a skirt, spires, a clock face
behind the head (_gear, _wheel) and a pendulum down her back (_pendulum). True
Sun: a gown of night (_train, _train_low), an asteroid belt (_belt), worlds as
they are, and the orbits of all of them behind her head.
"""

import math

import vm
from skinkit import Skin, Swap
from skins import _clockwork as clock, _signals as sig, _sky as sky
from vm import Vector, lerp, rot, smoothstep, tr
from voyagers import o6kit as k, orrery as orr

SWAP = {
    "8E72C0": ("B87840", "2C3650", "231A5E"), "594288": ("7A4526", "1A2136", "120D38"), "5A438A": ("8A5230", "242C44", "1C154C"), "35284D": ("3E2414", "10141F", "0A0722"),
    "EFE4CB": ("F2E4C2", "EDE3CC", "FFF6E6"), "D3C5A8": ("E8D6AE", "DCD2BC", "F6EAD8"), "6B4128": ("6B4128", "10141F", "0A0722"), "D98A4E": ("C2452F", "D9A74C", "D98A4E"),
    "B7A2EE": ("3E7FA8", "D9A74C", "B7A2EE"), "F3D98A": ("F0D090", "F3D98A", "FFE9A8"),
}
BRASS, GOLD, IRON, WALNUT, TWINE = "D9A74Cm", "F6C45Cm", "2C3650", "8A5230", "F2E4C2"
SUN, WARM = "FFC94Ag", "FFB04Ag"
METAL = ("C8963E", "D9A74C", "F6C45C")


def build(b, form):
    s = Skin(b, __file__, form)
    s.swap = Swap(sig.swaps(SWAP, form - 1))
    gone = ["worlds", "halo"]
    if form == 2:
        gone += list(range(65, 120)) + ["bell"] + list(range(176, 201)) + list(range(205, 207))
    elif form == 3:
        gone += list(range(61, 120)) + ["bell"] + list(range(176, 201)) + list(range(42, 60)) + list(range(29, 33)) + list(range(205, 207))
    s.body(drop=gone, change=lambda p: metal(p, form))
    b.keep = []  # her own glowing stand-in planets stay hidden
    (bench, cathedral, sky_itself)[form - 1](s)
    sig.trim(b)


def metal(p, form):
    """Brass is a named paint; every form gets its own."""
    for name, to in (("rgb:D9A74C", METAL[form - 1]), ("rgb:F3D98A", ("F0D090", "F3D98A", "FFE9A8")[form - 1])):
        if p["role"].startswith(name):
            c = sig.rgb(to)
            p["role"] = p["role"].replace(name, "rgb:FFFFFF")
            p["color"] = lambda co: c
    if form == 1 and p["color"] is not None and "metal" not in p["role"]:
        was = p["color"]

        def grain(co):
            c = was(co)
            if c[0] > c[2] * 1.7 and c[0] < .80:
                f = .5 + .5 * math.sin(co[1] * 90 + 5 * math.sin(co[0] * 22) + 3 * math.sin(co[2] * 31))
                return sig.mix(c, tuple(x * .72 for x in c), f * .7)
            return c
        p["color"] = grain
    return None


def rod(pen, r, at, color, thick=.007, beads=1):
    pen.add(vm.tube([(0, 0, .05), (0, 0, r - at)], thick, 6), color)
    for i in range(beads):
        pen.add(vm.ellipsoid(thick * 2.6, thick * 2.6, thick * 2.0, 8, 5), color, tr(0, 0, lerp(.32, r - at - .06, i / max(beads - 1, 1))))


RADII = (.60, .77, .94)


# ------------------------------------------------------------------ the bench model

def bench(s):
    # A wooden wheel for a halo, with brass pins; string runs from it.
    g = s.on("_gear")
    g.add(sig.hoop(.270, .062, .026, 36), sig.fade("9A5E34", "C8894E", -.3, .3))
    g.add(sig.hoop(.236, .010, .032, 32), BRASS)
    g.add(clock.spokes(.240, 6, .024, .018, -.009), WALNUT)
    g.add(vm.moved(vm.cylinder(.055, .055, .036, 16), rot(x=90)), BRASS, tr(0, 0, -.018))
    for i in range(12):
        m = rot(z=30 * i) @ tr(0, .270, 0)
        g.add(vm.ellipsoid(.013, .013, .020, 8, 5), BRASS, m)
    line = [Vector((math.sin(math.radians(150 * i)) * .268, math.cos(math.radians(150 * i)) * .268, .024)) for i in range(13)]
    g.add(vm.tube(line, .0035, 3), TWINE)
    g.add(vm.moved(vm.torus(.200, .008, 28, 5), rot(x=90)), "team")
    # Twine wound round wrists, waist and ankles.
    for node, y, r in (("arm_l", -.40, .046), ("arm_r", -.40, .046), ("leg_l", -.60, .070), ("leg_r", -.60, .070)):
        pen = s.on(node)
        for i in range(4):
            pen.add(vm.torus(r, .0075, 14, 4), TWINE, tr(0, y - .015 * i, 0) @ rot(z=4))
    # A spool on the back, and a maker's plate.
    t = s.on("torso")
    m = tr(0, .565, -.175)
    t.add(vm.cylinder(.020, .020, .22, 10), BRASS, m @ rot(z=90) @ tr(0, -.11, 0))
    t.add(vm.cylinder(.046, .046, .120, 16), TWINE, m @ rot(z=90) @ tr(0, -.06, 0))
    for e in (-1, 1):
        t.add(vm.cylinder(.066, .066, .016, 18, .004), WALNUT, m @ rot(z=90) @ tr(0, .066 * e - .008, 0))
    s.light("torso", (0, .460, -.190), .12)
    # Beads on brass wire: a sun-red one, a ringed blue one, a green sea.
    for i, (r, base, stripe) in enumerate(((.095, "C2452F", "F0A050"), (.080, "F0C060", "C27A34"), (.066, "2F78A8", "F2E4C2"))):
        p = s.on("_planets[%d]" % i)
        rod(p, RADII[i], r, "C8963Em", .006, 2)
        bead = lambda co, base=base, stripe=stripe, r=r: sig.rgb(stripe) if abs(co.y) < r * .20 or abs(co.y) > r * .80 else sig.mix(base, "FFFFFF", .15 * smoothstep(-r, r, co.y))
        p.add(vm.ellipsoid(r, r, r, 18, 15), bead, tr(0, 0, RADII[i]))
        p.add(vm.cylinder(r * .22, r * .22, r * 2.14, 10), BRASS, tr(0, -r * 1.07, RADII[i]))
        p.add(vm.torus(r * .30, r * .09, 12, 4), "team", tr(0, r * 1.03, RADII[i]))
        if i == 1:
            p.add(vm.deform(sig.flat_hoop(r * 1.55, r * .36, 26), lambda c: Vector((c.x, c.y * .16, c.z))), WALNUT, tr(0, 0, RADII[i]) @ rot(x=16))
        # String from the bead back to the arm.
        q = RADII[i]
        p.add(vm.tube([(0, r * 1.05, q), (0, r * .55, q - r * 1.8), (0, .008, q - r * 3.2)], .0032, 3), TWINE)


# ------------------------------------------------------------------ the great clockwork

def arch(w, h, thick, n=7):
    """A pointed window: outline points, base at y 0, standing in XY."""
    pts = [(-w / 2, 0), (w / 2, 0), (w / 2, h * .55)]
    for i in range(1, n):
        a = math.radians(60 * i / n)
        pts.append((-w / 2 + w * math.cos(a), h * .55 + w * math.sin(a) * (h * .45) / (w * math.sin(math.radians(60)))))
    pts.append((0, h))
    pts += [(-x, y) for x, y in pts[-2:2:-1]] + [(-w / 2, h * .55)]
    return pts


def spire(pen, m, r, h, lamp=True):
    """A pinnacle: a square tower, a steep roof, a ball."""
    pen.add(k.block(r * 1.7, h * .42, r * 1.7, r * .2), IRON, m @ tr(0, h * .21, 0), flat=True)
    pen.add(vm.lathe([(r * 1.35, h * .40), (r * .95, h * .46), (r * .02, h)], 4, True, False), BRASS, m @ rot(y=45), flat=True)
    if lamp:
        for a in range(0, 360, 90):
            pen.add(k.plate(arch(r * .8, h * .26, 0, 3), .006, .001), WARM, m @ rot(y=a) @ tr(0, h * .09, r * .86), flat=True)
    pen.add(vm.ellipsoid(r * .30, r * .30, r * .30, 8, 5), BRASS, m @ tr(0, h * 1.0, 0))


def cathedral(s):
    # The skirt: eight tall windows, lit from inside.
    hoops = s.on("_hoops")
    hoops.add(vm.lathe([(.200, -.100), (.215, -.085), (.215, -.060), (.190, -.045)], 24), IRON, tr(0, .06, 0) @ vm.scl(1, 1, .88))
    glass = ("E8553C", "F2A93C", "5B8FE8", "9A6CE8")
    for i in range(8):
        m = rot(y=45 * i + 22.5) @ tr(0, -.44, .285) @ rot(x=-13)
        w, h = .185, .43
        hoops.add(k.plate(arch(w, h, 0), .022, .004), IRON, m, flat=True)
        inner = arch(w * .74, h * .84, 0)

        def pane(co, i=i, h=h):
            row = int(co.y / (h * .84) * 5)
            return sig.mix(glass[(row + i + (co.x > 0)) % 4], "FFFFFF", .15)
        hoops.add(k.plate(inner, .028, .002), pane, m @ tr(0, h * .06, 0), flat=True)
        for y in (.26, .46, .66):
            hoops.add(k.bar(w * .76, .008, .036), "F3D98An", m @ tr(0, h * y, 0), flat=True)
        hoops.add(k.bar(.009, h * .84, .036), "F3D98An", m @ tr(0, h * .48, 0), flat=True)
        hoops.add(sig.hoop(.030, .010, .008, 12), "FFC46Ag", m @ tr(0, h * .60, .018))
        # A buttress and its pinnacle between two windows.
        q = rot(y=45 * i) @ tr(0, -.46, .315) @ rot(x=-13)
        hoops.add(k.block(.026, .42, .034, .005), IRON, q @ tr(0, .21, 0), flat=True)
        hoops.add(vm.lathe([(.024, .0), (.024, .02), (.001, .085)], 4, True, False), BRASS, q @ tr(0, .42, 0) @ rot(y=45), flat=True)
    hoops.add(vm.torus(.322, .013, 36, 5), BRASS, tr(0, -.45, 0))
    hoops.add(vm.torus(.330, .008, 36, 4), "team", tr(0, -.425, 0))
    # Spires on the shoulders.
    for e, arm in ((1, "arm_l"), (-1, "arm_r")):
        a = s.on(arm)
        spire(a, tr(.028 * e, .085, 0), .030, .235)
        spire(a, tr(.072 * e, .052, .045) @ rot(z=-14 * e), .020, .150, False)
        spire(a, tr(.072 * e, .052, -.045) @ rot(z=-14 * e), .020, .150, False)
    h = s.on("head")
    spire(h, tr(0, .140, -.005), .034, .200)
    for e in (-1, 1):
        spire(h, tr(.075 * e, .108, -.010) @ rot(z=-20 * e), .020, .120, False)
    # The clock face behind her head, and a wheel turning against it.
    g = s.on("_gear")
    g.add(vm.moved(vm.cylinder(.255, .255, .014, 36), rot(x=90)), lambda c: sig.mix("FFF3D6", "E8D3A0", smoothstep(.05, .26, math.hypot(c.x, c.y))), tr(0, 0, -.007))
    g.add(sig.hoop(.268, .030, .030, 40), IRON)
    g.add(sig.hoop(.288, .012, .034, 40), BRASS)
    g.add(sig.hoop(.160, .006, .020, 32), BRASS)
    for i in range(12):
        m = rot(z=30 * i)
        for x in ((0,) if i % 3 else (-.010, .010)):
            for z in (-.010, .010):
                g.add(k.bar(.010, .048 if i % 3 else .060, .004), "10141Fn", m @ tr(x, .218, z), flat=True)
        g.add(vm.lathe([(.016, 0), (.012, .02), (.001, .060 if i % 3 else .100)], 4, True, False), BRASS, m @ tr(0, .290, 0), flat=True)
    w = s.on("_wheel")
    w.add(clock.cog(.330, .270, 28, .020), BRASS, tr(0, 0, -.026))
    w.add(sig.hoop(.262, .010, .012, 36), "team", tr(0, 0, -.034))
    w.add(clock.spokes(.275, 8, .016, .010, -.032), IRON)
    w.add(vm.moved(vm.cylinder(.060, .060, .016, 16), rot(x=90)), BRASS, tr(0, 0, -.044))
    # The hands, in front, on the face.
    for a, ln, wd in ((-50, .135, .020), (60, .195, .014)):
        g.add(sky.leaf(ln, wd, .008), "10141F", rot(z=a) @ tr(0, 0, -.013))
    # Her back is the clock's case: a pendulum behind a pointed door.
    t = s.on("torso")
    p = s.on("_pendulum")
    t.add(k.plate(arch(.20, .30, 0), .030, .006), IRON, tr(0, .355, -.165) @ rot(y=180), flat=True)
    p.add(k.bar(.012, .30, .010), BRASS, tr(0, -.150, -.045), flat=True)
    p.add(vm.moved(vm.cylinder(.062, .062, .020, 20), rot(x=90)), BRASS, tr(0, -.315, -.055))
    p.add(vm.moved(vm.torus(.044, .008, 18, 5), rot(x=90)), "team", tr(0, -.315, -.068))
    # Worlds of iron and brass, a light in each.
    for i, r in enumerate((.098, .084, .070)):
        q = s.on("_planets[%d]" % i)
        rod(q, RADII[i], r, "D9A74Cm", .010, 3)
        m = tr(0, 0, RADII[i])
        q.add(vm.ellipsoid(r * .60, r * .60, r * .60, 14, 9), WARM, m)
        for a in (0, 60, 120):
            q.add(vm.moved(vm.torus(r * .93, r * .13, 20, 4), rot(y=a) @ rot(x=90)), IRON if a else BRASS, m)
        q.add(vm.torus(r * .97, r * .15, 22, 4), BRASS, m)
        q.add(vm.torus(r * 1.02, r * .07, 22, 4), "team", m)
        if i == 1:
            q.add(vm.moved(clock.cog(r * 1.75, r * 1.36, 18, .012), rot(x=90)), BRASS, m @ rot(x=14))


# ------------------------------------------------------------------ the sun and all of it

BANDS = ("B8744A", "F2DDB8", "C98A58", "F6E8CC", "A8603C", "EBCB9C", "D8A878", "F2DDB8")


def jupiter(co, r):
    y = co.y / r + .03 * math.sin(math.atan2(co.x, co.z) * 5)
    f = (y + 1) * .5 * 7.99
    i = min(max(int(f), 0), 7)
    if (co.x / r - .55) ** 2 * 2 + (y + .30) ** 2 * 7 < .10 and co.z > 0:
        return sig.rgb("D2503A")
    return sig.rgb(BANDS[i])


def world(pen, m, r, kind):
    """A planet as it is: (Jupiter, Saturn, the Earth and its moon ...)."""
    if kind == "jupiter":
        pen.add(vm.ellipsoid(r, r * .95, r, 20, 17), lambda c: jupiter(c, r), m)
    elif kind == "saturn":
        pen.add(vm.ellipsoid(r, r * .90, r, 18, 13), lambda c: sig.mix("D9B070", "F8E6B8", .5 + .5 * math.sin(c.y / r * 9)), m @ rot(x=20))
        for q, w, c in ((1.42, .26, "E8CFA0"), (1.72, .22, "C9A468"), (1.94, .10, "F6E4BC")):
            pen.add(vm.deform(sig.flat_hoop(r * q, r * w, 30), lambda v: Vector((v.x, v.y * .10, v.z))), c, m @ rot(x=20))
    else:
        bm, paint = sig.globe(r, "5FA85A", "2464B8", 4, 20, 14, 2.4, .10)
        pen.add(bm, lambda c: sig.mix(paint(c), "FFFFFF", max(smoothstep(.78, .88, abs(c.y) / r), .85 * smoothstep(.62, .72, sig.continent(c.x / r * 3.4, c.y / r * 7, c.z / r * 3.4, 9)))), m)
        pen.add(vm.ellipsoid(r * .28, r * .28, r * .28, 10, 7), "D8DCE6", m @ tr(r * 1.35, r * .55, r * .4))


def sky_itself(s):
    night = sig.fade("4A35B0", "120C3A", -.86, .05)
    # The gown: closed in front of the train, with two slits for the stride.
    for a0, a1 in ((-62, 62), (56, 128), (-128, -56)):
        front = a0 == -62
        pen = s.on("hips", sky.follow(s.b, "hips", "hips", -.80, -.10, .55), like="hips")
        at = sky.hang(a0, a1, .150, -.84, (.172, .134) if front else (.168, .130), (.315, .300) if front else (.300, .285), 3 if front else 2, .014, (lambda u: .10 * (2 * u - 1) ** 2) if front else None)
        sky.cloth(pen, at, 14 if front else 8, 8, night, "0A0722", GOLD, bead=.007, sides=front)
        pen.add(sky.strip(at, .04, .96, .84, .875, 14 if front else 8), "team")
        if front:
            # Orbits, one inside the other, falling down the front.
            for j, t in enumerate((.26, .40, .56)):
                pen.add(vm.ribbon([at(u / 12, t + .10 * (1 - (u / 6 - 1) ** 2), .008) for u in range(1, 12)], [Vector((0, 0, 1))] * 11, .008, .006), GOLD)
                m = sky.pin(at, (.30, .66, .42)[j], t + .10 * (1 - ((.30, .66, .42)[j] * 2 - 1) ** 2), .012)
                pen.add(vm.ellipsoid(.020 + .006 * j, .020 + .006 * j, .014, 10, 6), ("E8845A", "5AA8F0", "F2D9A0")[j], m)
        for i in range(9 if front else 5):
            u, t = (i * .618 + .21) % 1 * .84 + .08, .14 + (i * .377 + .1) % 1 * .60
            pen.add(sky.star(.013 + .007 * (i % 3 == 0), .3, 4, .004), "FFF0C0g", sky.pin(at, u, t, .008), flat=True)
    h = s.on("hips")
    h.add(vm.band(.085, .150, .190, .150, 2.3, .016, 28), GOLD)
    h.add(vm.band(.106, .130, .195, .155, 2.3, .012, 28), "team")
    # The train: the rest of the sky, and the Milky Way across it.
    c = sig.Cape(s, "_train", "_train_low", y=.655, long=1.44, w0=.150, w1=.46, z0=-.155, z1=-.44, folds=4, deep=.022, hem=lambda u: .08 * u * u)

    def milky(co):
        a = sig.mix("4A35B0", "0E0930", smoothstep(-.70, .30, co.y))
        d = co.x * .8 - co.y * .55 - .10 + .04 * math.sin(co.y * 14)
        return sig.mix(a, "A88CF0", .75 * math.exp(-(d / .075) ** 2))
    c.cloth(milky, "0A0722", GOLD, 28, 18)
    c.strip(.915, "team", .036, .90)
    for i in range(20):
        u, t = (i * .618 % 1) * 1.7 - .85, .12 + (i * .377 % 1) * .72
        c.pen.add(sky.star(.012 + .010 * (i % 4 == 0), .28, 4, .004), "FFF0C0g", c.spot(u, t, .009), flat=True)
    # The sun in her chest gets its corona back.
    t = s.on("torso")
    for i in range(16):
        a = 22.5 * i
        t.add(sky.leaf(.085 if i % 2 == 0 else .055, .026, .008, .010), GOLD if i % 2 == 0 else "FFE9A8", tr(0, .480, .130) @ rot(z=a) @ tr(0, .092, 0) @ rot(x=14), flat=True)
    # Shoulders: moons in their last quarter.
    for e, arm in ((1, "arm_l"), (-1, "arm_r")):
        a = s.on(arm)
        a.add(sky.crescent(.125, .064, .034, -120, 120, 18), GOLD, tr(.030 * e, .025, 0) @ rot(y=90) @ rot(z=180))
        a.add(vm.ellipsoid(.024, .024, .024, 10, 7), "E6E9F4", tr(.045 * e, .085, 0))
    # Behind the head: the sun's own rays, then every orbit with its world.
    g = s.on("_gear")
    g.add(vm.moved(vm.cylinder(.098, .098, .016, 24), rot(x=90)), SUN, tr(0, 0, -.008))
    for i in range(20):
        g.add(sky.leaf(.120 if i % 2 == 0 else .075, .030, .008), GOLD if i % 2 == 0 else "FFE9A8", rot(z=18 * i) @ tr(0, .098, 0), flat=True)
    w = s.on("_wheel")
    for r0 in (.235, .290, .345):
        w.add(sig.hoop(r0, .007, .008, 44), GOLD)
    w.add(sig.hoop(.372, .010, .014, 44), "team")
    for r0, a, r, c0 in ((.235, 20, .016, "C8B8A8"), (.235, 190, .022, "F0C890"), (.290, 75, .024, "3C84D8"), (.290, 250, .020, "D85A38"), (.345, 320, .034, "E0B080"), (.345, 130, .026, "8FD8E8")):
        w.add(vm.ellipsoid(r, r, r, 12, 8), c0, rot(z=a) @ tr(0, r0, 0))
    # The asteroid belt.
    b = s.on("_belt")
    for i in range(34):
        a = 360 / 34 * i + 5 * math.sin(i * 2.4)
        r = .455 + .030 * math.sin(i * 1.7)
        z = .010 + .008 * (i * 7 % 5) / 2
        b.add(vm.ellipsoid(z * 1.3, z, z * 1.1, 6, 4), ("A8927A", "8A7460", "C8B498")[i % 3], rot(y=a) @ tr(0, .018 * math.sin(i * 3.1), r) @ rot(x=i * 40, y=i * 71), flat=True)
    b.add(sig.flat_hoop(.455, .004, 40), "FFD98Ag")
    # Worlds on threads of light.
    for i, (r, kind) in enumerate(((.105, "jupiter"), (.078, "saturn"), (.076, "earth"))):
        q = s.on("_planets[%d]" % i)
        q.add(vm.tube([(0, 0, .30), (0, 0, RADII[i] - r)], .004, 5), "FFD98Ag")
        world(q, tr(0, 0, RADII[i]), r, kind)
        q.add(vm.torus(r * 1.30 if kind != "saturn" else r * 2.12, .0055, 28, 4), "team", tr(0, 0, RADII[i]) @ rot(x=20 if kind == "saturn" else 0))
