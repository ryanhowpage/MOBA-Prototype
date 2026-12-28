"""Ballast, Tank (Drifter haulers): a broad hauler who walks a full cargo
container through the nebula.

Made by Opus 5.6 (Dec 2026): a small sealed helmet in worn cream, one dark
visor with a lit slit behind two guard bars, sunk between the engine housings
of a salvaged exo-frame; bronze canvas coveralls over a barrel body; a padded
restraint bar that locks over the chest; steel struts with lit pistons down
both legs to stirrups under the boots; loader fists. The container has real
corrugated walls, corner castings, lock rods on its doors, cream haulage
stripes, the Haulers' Tally on a plate, Bloom's flower stencilled on the door
and rust-orange cargo straps. A hook and chain hang from one hip and the
ledger of debts from the other.
"""

import math

import vm
from vm import Vector, lerp, rot, smoothstep, tr
from voyagers import o6kit as k

SUIT = "hull+ink"
CREAM = "rgb:DED4BC+ink"
MARK = "rgb:DED4BC"
STEEL = "rgb:9EA19D+metal+ink"
IRON = "paint2+metal+ink"
BLACK = "rgb:1D1B19"
LEATHER = "rgb:54382A+ink"
ORANGE = "rgb:C25F2B+ink"
BRASS = "rgb:C79A4A+metal"
CRATE = "rgb:A07E48+ink"

BODY = k.Skin([(.725, .150, .125), (.690, .285, .175), (.620, .350, .208), (.500, .368, .224), (.360, .358, .230), (.300, .345, .222),
               (.255, .350, .226), (.200, .338, .218), (.080, .325, .206), (-.050, .300, .190)], 2.7)
KNEE = -.43


def add_small(b, bm, hexa, *a, **kw):
    """A small matte part without an outline: they all share one surface and
    take their color per vertex."""
    c = tuple(k.srgb(hexa))
    return b.add(bm, "rgb:FFFFFF", *a, color=lambda co: c, **kw)


def bolt(b, bone, at, p, n, r=.013, role=STEEL):
    b.add(vm.ellipsoid(r, r, r * .6, 6, 4), role.replace("+ink", ""), bone, at=at, local=k.place(p, n))


# ------------------------------------------------------------------ head

HELM = k.Skin([(.150, .050, .058), (.135, .088, .100), (.105, .118, .133), (.060, .137, .153), (.0, .144, .161), (-.070, .141, .158), (-.125, .126, .142),
               (-.165, .100, .112)], 2.35)


def head(b, torso):
    h = b.bone("head")
    b.add(HELM.mesh(26, cap0=.15, cap1=0), CREAM, h, at="head")
    # One wide dark visor with the lit slit, in an iron frame.
    ys, half = (.052, .026, -.012, -.044, -.062), (54, 62, 64, 58, 46)
    glass, back = HELM.sheet([-a for a in half], list(half), list(ys), .008, .014, 13)
    b.add(vm.merge(glass, back), "rgb:15191C+metal+ink", h, at="head", ao=False)
    edge = [HELM.around(-a, y, .010)[0] for a, y in zip(half, ys)]
    edge += [HELM.around(lerp(-46, 46, t / 5), -.063, .010)[0] for t in range(1, 5)]
    edge += [HELM.around(a, y, .010)[0] for a, y in reversed(list(zip(half, ys)))]
    edge += [HELM.around(lerp(54, -54, t / 6), .053, .010)[0] for t in range(1, 7)]
    b.add(vm.tube(edge, .012, 6), IRON, h, at="head")
    slit = []
    for i in range(11):
        a = lerp(-46, 46, i / 10)
        slit.append([HELM.around(a, y, .019)[0] for y in (.012, -.012)])
    out, _ = k.shell(slit, .010)
    b.add(out, "core", h, at="head", ao=False)
    # Guard bars, brow to chin.
    for a in (-24, 24):
        pts = [HELM.around(a, y, lift)[0] for y, lift in ((.078, .004), (.056, .030), (.0, .040), (-.052, .030), (-.084, .006))]
        b.add(vm.tube(pts, .0085, 6), "rgb:9EA19D+metal", h, at="head")
    # Crown: a raised iron ridge between two bronze stripes.
    for x, w, role in ((0, .040, IRON), (-.048, .022, "hull"), (.048, .022, "hull")):
        pts = []
        for i in range(9):
            t = math.radians(lerp(-72, 62, i / 8))
            r = math.sqrt(max(0.0, 1 - (x / .150) ** 2))
            pts.append((x, .154 * r * max(0.0, math.cos(t)) ** .62 + (.004 if x == 0 else -.001), .155 * r * math.sin(t)))
        b.add(k.sweep(pts, (1, 0, 0), k.chamfered(w, .026, .006)), role, h, at="head", flat=True)
    # Breather: a bolted box on the chin with three slots, a hose each side
    # back to the frame.
    chin = tr(0, -.112, .140) @ rot(x=10)
    b.add(k.block(.118, .072, .056, .014, (.86, .9)), "paint2+metal", h, at="head", local=chin, flat=True)
    for i in range(3):
        add_small(b, k.bar(.070 - .010 * i, .008, .008), "C79A4A", h, at="head", local=chin @ tr(0, .016 - i * .017, .029))

    def hose(co):
        t = smoothstep(.09, .17, abs(co[0]))
        return {h: 1 - t, torso: t}
    for s in (-1, 1):
        pts = [(.056 * s, -.116, .150), (.095 * s, -.128, .160), (.140 * s, -.122, .130), (.172 * s, -.092, .070), (.180 * s, -.050, .020)]
        add_small(b, vm.tube(pts, .019, 7), "5E3F2E", hose, at="head")
        for j in (1, 2):
            p, q = Vector(pts[j]), Vector(pts[j + 1]) - Vector(pts[j - 1])
            b.add(vm.moved(vm.torus(.019, .0055, 8, 4), q.normalized().to_track_quat('Y', 'Z').to_matrix().to_4x4()), "rgb:C79A4A+metal", hose, at="head", local=tr(*p))
        e = tr(.139 * s, -.018, -.022) @ rot(z=-90 * s)
        b.add(vm.cylinder(.046, .040, .026, 12, .006), IRON, h, at="head", local=e)
        b.add(vm.cylinder(.022, .020, .032, 10, .003), "rgb:C79A4A+metal", h, at="head", local=e)
    b.add(vm.band(-.200, -.158, .128, .140, 2.2, .030, 22), STEEL, h, at="head")


# ------------------------------------------------------------------ body

def body(b, hips, torso):
    waist = vm.split(torso, hips, .16, .18)

    def fold(co):
        a = math.atan2(co.x, co.z)
        low = smoothstep(.34, .24, co.y) * smoothstep(.10, .20, co.y)
        d = 1.0 + low * .022 * math.sin(a * 11 + co.y * 38) + .010 * smoothstep(.62, .50, co.y) * math.sin(a * 5 + co.y * 22)
        return Vector((co.x * d, co.y, co.z * d))
    skin = BODY.mesh(34)
    vm.deform(skin, fold)
    b.add(skin, SUIT, waist, at="torso")
    b.add(vm.loft([(.10, .322, .204, 2.7), (.0, .322, .206, 2.7), (-.075, .275, .185, 2.6), (-.125, .180, .140, 2.4)], 22, cap0=None, cap1=.3), SUIT, hips, at="torso")
    # Coverall front: a covered zip and two patch pockets with flaps.
    pts = [BODY.on(0, y, .008) for y in (.185, .24, .30, .36)]
    b.add(vm.ribbon([p for p, _ in pts], [n for _, n in pts], .046, .014), CREAM, waist, at="torso")
    for i in range(3):
        p, n = BODY.on(0, .215 + i * .052, .012)
        bolt(b, waist, "torso", p, n, .010, BRASS)
    for s in (-1, 1):
        p, n = BODY.on(.165 * s, .275, .006)
        b.add(k.block(.120, .100, .026, .008), SUIT, waist, at="torso", local=k.place(p, n), flat=True)
        b.add(k.block(.128, .036, .032, .007), LEATHER, waist, at="torso", local=k.place(p + Vector((0, .042, 0)), n), flat=True)
    # Team light right round the chest, held by an iron band.
    b.add(vm.band(.372, .388, .385, .256, 2.7, .040, 34), IRON, torso, at="torso")
    b.add(vm.band(.388, .432, .392, .262, 2.7, .040, 34), "team", torso, at="torso", ao=False)
    b.add(vm.band(.432, .448, .387, .256, 2.7, .040, 34), IRON, torso, at="torso")
    # Belt, buckle, pouches.
    b.add(vm.band(.085, .165, .354, .234, 2.7, .032, 30), LEATHER, waist, at="torso")
    b.add(k.block(.128, .100, .034, .012), STEEL, waist, at="torso", local=tr(0, .125, .238), flat=True)
    b.add(k.block(.070, .044, .020, .006), "rgb:C79A4A+metal", waist, at="torso", local=tr(0, .125, .256), flat=True)
    for x in (-.170, .170):
        p, n = BODY.on(x, .105, .042)
        b.add(k.block(.112, .124, .062, .014, (1.0, .8)), LEATHER, vm.pinned(waist, .125), at="torso", local=k.place(p, n), flat=True)
        b.add(k.block(.022, .040, .012, .003), "rgb:C79A4A+metal", vm.pinned(waist, .125), at="torso", local=k.place(p + n * .033, n), flat=True)
    # Padded collar under the helmet lock.
    ring = [(math.sin(2 * math.pi * i / 18) * .172, .700 + .018 * math.cos(2 * math.pi * i / 18 + math.pi), math.cos(2 * math.pi * i / 18) * .165 + .035) for i in range(18)]
    b.add(k.sweep(ring, (0, 1, 0), k.ring_pts(.034, .036, 7), close=True), LEATHER, torso, at="torso")
    back_frame(b, torso)
    restraint(b, torso)


def back_frame(b, torso):
    """What shows when the container is off his back: two rails, a pad,
    cross bars and four latches."""
    b.add(k.block(.400, .400, .050, .016), LEATHER, torso, at="torso", local=tr(0, .47, -.232), flat=True)
    for s in (-1, 1):
        b.add(k.block(.058, .640, .050, .010), STEEL, torso, at="torso", local=tr(.190 * s, .54, -.246), flat=True)
        for y in (.30, .72):
            b.add(k.block(.080, .058, .070, .010), ORANGE, torso, at="torso", local=tr(.190 * s, y, -.252), flat=True)
    for y in (.40, .60):
        b.add(k.block(.330, .044, .036, .008), IRON, torso, at="torso", local=tr(0, y, -.254), flat=True)
    # Team light down the spine, for when the load is off.
    b.add(k.block(.050, .150, .020, .006), "team", torso, at="torso", local=tr(0, .50, -.266), ao=False, flat=True)
    # The yoke behind his head.
    b.add(k.block(.460, .110, .080, .016), IRON, torso, at="torso", local=tr(0, .800, -.175), flat=True)


def restraint(b, torso):
    """The bar that holds him in: padded arms over the shoulders to a lock."""
    for s in (-1, 1):
        path = [(.275 * s, .800, .085), (.225 * s, .803, .118), (.194 * s, .790, .172), (.188 * s, .715, .238), (.180 * s, .630, .268), (.155 * s, .575, .276),
                (.110 * s, .545, .278), (.050 * s, .540, .278)]
        b.add(vm.tube(path, .022, 8), ORANGE, torso, at="torso")
        pad = [(.194 * s, .794, .168), (.191 * s, .768, .206), (.188 * s, .715, .246), (.181 * s, .640, .272), (.176 * s, .612, .276)]
        sec = lambda w, d: k.chamfered(w, d, .016)
        add_small(b, k.sweep(pad, (1, 0, 0), [sec(.070, .046), sec(.092, .062), sec(.096, .064), sec(.092, .062), sec(.070, .046)]), "5E3F2E", torso, at="torso", flat=True)
        for i in (1, 3):
            q = Vector(pad[i + 1]) - Vector(pad[i - 1])
            add_small(b, k.bar(.098, .012, .070), "C79A4A", torso, at="torso", local=tr(*pad[i]) @ rot(x=math.degrees(math.atan2(-q.z, -q.y))))
    lock = tr(0, .543, .272)
    b.add(k.plate([(.078, -.034), (.078, .034), (.034, .074), (-.034, .074), (-.078, .034), (-.078, -.034), (-.034, -.074), (.034, -.074)], .050, .010),
          IRON, torso, at="torso", local=lock, flat=True)
    b.add(vm.torus(.044, .009, 16, 5), STEEL.replace("+ink", ""), torso, at="torso", local=lock @ tr(0, 0, .027) @ rot(x=90))
    b.add(vm.ellipsoid(.034, .034, .014, 12, 6), "tint", torso, at="torso", local=lock @ tr(0, 0, .024), ao=False)
    add_small(b, k.bar(.012, .060, .012), "1D1B19", torso, at="torso", local=lock @ tr(0, 0, .036))


def towers(b, torso):
    """The exo-frame's shoulder engines, sloped at the front so the helmet
    shows between them."""
    for s in (-1, 1):
        x = .300 * s
        side = rot(y=90)  # outline x is -z (front is negative), y is up
        o = [(-.215, .690), (.205, .690), (.215, .730), (.215, .930), (.180, .965), (-.030, .965), (-.190, .860), (-.215, .820)]
        b.add(k.plate(o, .170, .014), CREAM, torso, at="torso", local=tr(x, 0, 0) @ side, flat=True)
        # Iron skirt, a bronze stripe over the slope, and a grab rail on top.
        b.add(k.block(.186, .060, .440, .012), IRON, torso, at="torso", local=tr(x, .712, 0), flat=True)
        for q in (-.046, .046):
            run = [(x + q, .845, .207), (x + q, .871, .189), (x + q, .970, .040), (x + q, .972, .020), (x + q, .972, -.185)]
            b.add(vm.ribbon(run, [(0, .5, .9), (0, .75, .7), (0, .9, .4), (0, 1, 0), (0, 1, 0)], .028, .010), "hull", torso, at="torso")
        b.add(vm.tube([(x, .955, .000), (x, 1.000, -.015), (x, 1.004, -.090), (x, 1.000, -.165), (x, .955, -.180)], .014, 6), STEEL, torso, at="torso")
        # Work lamp on the front face.
        lamp = tr(x, .785, .205) @ rot(x=90)
        b.add(vm.cylinder(.052, .056, .040, 12, .008), IRON, torso, at="torso", local=lamp)
        b.add(vm.ellipsoid(.040, .012, .040, 12, 5), "tint", torso, at="torso", local=lamp @ tr(0, .040, 0), ao=False)
        add_small(b, k.bar(.012, .010, .100), "1D1B19", torso, at="torso", local=lamp @ tr(0, .052, 0))
        # Outer side: louvers and an exhaust stub.
        for i in range(4):
            b.add(k.block(.014, .018, .190, .003), IRON, torso, at="torso", local=tr(x + .087 * s, .790 + i * .036, -.045) @ rot(z=-22 * s), flat=True)
        for z in (-.160, .110):
            bolt(b, torso, "torso", Vector((x + .086 * s, .775, z)), (s, 0, 0), .015)


# ------------------------------------------------------------------ limbs

def leg(b, name, s):
    thigh, shin = b.leg(name, KNEE, -.785)
    knee = vm.split(thigh, shin, KNEE, .13)
    rings = [(y, r, r * 1.05, 2.3) for y, r in ((.06, .118), (-.08, .126), (-.22, .118), (-.31, .108), (-.355, .114), (-.40, .102), (-.45, .110), (-.52, .106),
                                                (-.565, .118), (-.60, .106))]
    b.add(vm.loft(rings, 14, cap0=.4, cap1=None), SUIT, knee, at=name)
    k.boot(b, name, shin, -.85, LEATHER, sole="rgb:1D1B19", toe=STEEL, w=1.30, length=1.15, top=.27, shaft=1.12)
    # Shin guard in cream with an iron edge and one bronze stripe; knee pad.
    guard = k.Skin([(-.76, .100, .106), (-.64, .112, .122), (-.50, .120, .130)], 2.3)
    out, _ = guard.sheet([-40, -52, -46], [40, 52, 46], [-.745, -.63, -.525], .014, .016, 7)
    b.add(out, CREAM, shin, at=name, ao=False)
    for y, a in ((-.745, 40), (-.525, 46)):
        b.add(vm.tube([guard.around(lerp(-a, a, i / 6), y, .015)[0] for i in range(7)], .010, 5), IRON, shin, at=name)
    out, _ = guard.sheet(-50, 50, [-.655, -.615], .020, .008, 7)
    b.add(out, "hull", shin, at=name, ao=False)
    b.add(vm.ellipsoid(.086, .080, .048, 12, 7), LEATHER, vm.split(thigh, shin, KNEE, .05), at=name, local=tr(0, KNEE, .098))
    b.add(k.plate([(-.050, -.020), (-.030, -.046), (.030, -.046), (.050, -.020), (.050, .024), (.026, .046), (-.026, .046), (-.050, .024)], .022, .006), STEEL,
          vm.split(thigh, shin, KNEE, .05), at=name, local=tr(0, KNEE, .144), flat=True)
    b.add(vm.band(-.285, -.245, .124, .130, 2.3, .018, 16), ORANGE, thigh, at=name)
    # The exo-frame strut: hip disc, thigh bar, knee disc, shin bar, stirrup.
    x = .148 * s
    disc = lambda y, r, bone, w=.050: (b.add(vm.cylinder(r, r, w, 12), IRON, bone, at=name, local=tr(x - .020 * s, y, 0) @ rot(z=-90 * s)),
                                       b.add(vm.cylinder(r * .45, r * .40, w + .012, 8), "rgb:C79A4A+metal", bone, at=name, local=tr(x - .020 * s, y, 0) @ rot(z=-90 * s)))
    disc(-.015, .072, thigh)
    disc(KNEE, .058, vm.split(thigh, shin, KNEE, .02))
    disc(-.775, .046, shin)
    sec = lambda w: k.chamfered(.030, w, .009)
    b.add(k.sweep([(x, -.060, 0), (x, -.20, .012), (x, KNEE + .045, .006)], (1, 0, 0), [sec(.066), sec(.080), sec(.058)]), STEEL, thigh, at=name, flat=True)
    b.add(k.sweep([(x, KNEE - .045, .004), (x, -.56, .010), (x, -.735, 0)], (1, 0, 0), [sec(.058), sec(.072), sec(.050)]), STEEL, shin, at=name, flat=True)
    # Its piston, behind the bars: dark sleeve, lit rod.
    b.add(vm.cylinder(.027, .027, .190, 8, .005), IRON, thigh, at=name, local=tr(x, -.335, -.078))
    b.add(vm.cylinder(.015, .015, .230, 8), "tint", knee, at=name, local=tr(x, -.555, -.078), ao=False)
    b.add(vm.cylinder(.029, .029, .110, 8, .005), IRON, shin, at=name, local=tr(x, -.655, -.078))
    b.add(k.sweep([(x, -.775, .0), (x - .004 * s, -.835, .010), (x - .045 * s, -.842, .012)], (0, 0, 1), k.chamfered(.110, .022, .006)), IRON, shin, at=name, flat=True)


def arm(b, name, s):
    upper, fore = b.arm(name, -.29)
    elbow = vm.split(upper, fore, -.29, .13)
    rings = [(y, r, r, 2.2) for y, r in ((.075, .070), (.035, .108), (-.04, .118), (-.12, .112), (-.17, .102), (-.205, .108), (-.24, .096), (-.28, .104),
                                         (-.32, .094), (-.36, .098))]
    b.add(vm.loft(rings, 14, cap0=.5, cap1=None), SUIT, elbow, at=name)
    # Shoulder: two lapped iron-edged plates.
    for j, (y, r, pit) in enumerate(((.030, .150, (80, 52, 24, -4)), (-.045, .152, (14, -6, -26)))):
        g = []
        for i in range(12):
            a = math.radians(lerp(-104, 104, i / 11))
            g.append([(s * (math.cos(a) * r * math.cos(math.radians(q)) - .014), y + r * .72 * math.sin(math.radians(q)), math.sin(a) * r * 1.04 * math.cos(math.radians(q)))
                      for q in pit])
        out, _ = k.shell(g, .016)
        b.add(out, IRON if j else CREAM, upper, at=name)
        b.add(vm.tube([c[-1] for c in g], .010, 5), "team" if j else STEEL, upper, at=name, ao=not j)
    # Loader gauntlet: a leather cuff, a steel sleeve and a piston outside.
    b.add(vm.loft([(-.335, .100, .100, 2.2), (-.345, .118, .118, 2.2), (-.385, .124, .124, 2.2), (-.395, .112, .112, 2.2)], 14, cap0=0, cap1=0), LEATHER, fore, at=name)
    g = [(-.385, .200, .204), (-.410, .230, .234), (-.500, .238, .242), (-.545, .206, .210)]
    b.add(k.sweep([(0, y, 0) for y, _, _ in g], (1, 0, 0), [k.chamfered(w, d, w * .27) for _, w, d in g]), IRON, fore, at=name, flat=True)
    b.add(k.block(.022, .110, .130, .008), CREAM, fore, at=name, local=tr(.122 * s, -.462, 0), flat=True)
    b.add(k.block(.030, .066, .046, .006), "tint", fore, at=name, local=tr(.124 * s, -.462, 0), ao=False, flat=True)
    # The fist, with a steel knuckle bar bolted over it.
    b.add(vm.loft([(-.53, .076, .080, 2.2), (-.60, .070, .076, 2.2)], 12, cap0=None, cap1=None), BLACK, fore, at=name)
    f = tr(.016 * s, -.640, .004) @ vm.scl(1.85, 1.75, 1.85)
    b.add(k.fist(-s, .011), LEATHER, fore, at=name, local=f)
    b.add(k.block(.034, .092, .176, .010), STEEL, fore, at=name, local=tr(.106 * s, -.622, .002), flat=True)
    b.add(k.block(.084, .030, .176, .009), STEEL, fore, at=name, local=tr(.026 * s, -.700, .002), flat=True)


# ------------------------------------------------------------------ hanging things

def chain(n, step, r, wire):
    links = []
    for i in range(n):
        links.append(vm.moved(vm.moved(vm.torus(r, wire, 8, 4), vm.scl(.68, 1, 1.25)), tr(0, -step * (i + .5), 0) @ rot(y=90 * (i % 2)) @ rot(x=90)))
    return vm.merge(*links)


def hanging(b):
    k1, k2 = b.bone("_hook"), b.bone("_ledger")
    b.add(chain(5, .040, .022, .0065), STEEL.replace("+ink", ""), k1, at="_hook")
    pts = [(0, -.200, 0), (0, -.235, 0), (.0, -.262, .022), (0, -.295, .036), (0, -.330, .018), (0, -.336, -.020), (0, -.306, -.044)]
    b.add(vm.tube(pts, .015, 7, [.013, .017, .017, .019, .018, .014, .006]), ORANGE, k1, at="_hook")
    # The ledger: a thick worn book shut with a strap.
    b.add(chain(2, .040, .022, .0065), STEEL.replace("+ink", ""), k2, at="_ledger")
    book = tr(-.012, -.165, .012) @ rot(y=-18)
    add_small(b, k.block(.130, .168, .048, .004), "EADFC4", k2, at="_ledger", local=book, flat=True)
    for z in (-.028, .028):
        b.add(k.block(.146, .184, .012, .004), "rgb:6E2F26+ink", k2, at="_ledger", local=book @ tr(0, 0, z), flat=True)
    b.add(k.block(.014, .184, .066, .005), "rgb:6E2F26+ink", k2, at="_ledger", local=book @ tr(.070, 0, 0), flat=True)
    b.add(k.block(.152, .022, .074, .004), BRASS, k2, at="_ledger", local=book @ tr(0, -.030, 0), flat=True)
    b.add(k.plate([(-.026, -.020), (.026, -.020), (.026, .020), (-.026, .020)], .012, .003), BRASS, k2, at="_ledger", local=book @ tr(0, .040, .034), flat=True)


# ------------------------------------------------------------------ the container

W, H, D = .84, 1.19, .50


def corrugated(w, h, n, deep=.026, rows=5):
    """A ribbed steel wall facing +Z, w by h, with n ribs."""
    prof, p = [(-w / 2, 0.0)], w / n
    for i in range(n):
        x = -w / 2 + i * p
        prof += [(x + p * .18, 0.0), (x + p * .32, deep), (x + p * .72, deep), (x + p * .86, 0.0)]
    prof.append((w / 2, 0.0))
    bm = vm.bmesh.new()
    g = [[bm.verts.new((x, lerp(-h / 2, h / 2, j / rows), z)) for x, z in prof] for j in range(rows + 1)]
    for j in range(rows):
        for i in range(len(prof) - 1):
            bm.faces.new((g[j][i], g[j][i + 1], g[j + 1][i + 1], g[j + 1][i]))
    bm.normal_update()
    return bm


def crate(b):
    c = b.bone("_crate")

    def add(bm, role, local=None, **kw):
        if role in ("rgb:1D1B19", MARK, "rgb:A07E48", "rgb:C25F2B", "rgb:F7B4CB", "rgb:C79A4A", "rgb:EADFC4"):
            return add_small(b, bm, role[4:], c, at="_crate", local=local, **kw)
        return b.add(bm, role, c, at="_crate", local=local, **kw)
    # Walls: corrugated on the front and sides, a ribbed roof and a floor.
    add(corrugated(W - .06, H - .10, 6), "rgb:A07E48", tr(0, 0, D / 2 - .030), flat=True)
    for s in (-1, 1):
        add(corrugated(D - .06, H - .10, 4), "rgb:A07E48", tr(s * (W / 2 - .030), 0, 0) @ rot(y=90 * s), flat=True)
    add(corrugated(W - .06, D - .06, 7, .016, 3), "rgb:A07E48", tr(0, H / 2 - .022, 0) @ rot(x=-90), flat=True)
    add(k.block(W - .04, .030, D - .04, .006), IRON, tr(0, -H / 2 + .015, 0), flat=True)
    # Frame: four posts and eight rails, then the castings.
    for sx in (-1, 1):
        for sz in (-1, 1):
            add(k.block(.062, H - .10, .062, .010), IRON, tr(sx * (W / 2 - .018), 0, sz * (D / 2 - .012)), flat=True)
            for sy in (-1, 1):
                add(k.block(.112, .104, .112, .016), STEEL, tr(sx * (W / 2 - .006), sy * (H / 2 - .010), sz * (D / 2 - .002)), flat=True)
                add(k.bar(.010, .052, .034), "rgb:1D1B19", tr(sx * (W / 2 + .047), sy * (H / 2 - .010), sz * (D / 2 - .002)))
                add(k.bar(.034, .052, .010), "rgb:1D1B19", tr(sx * (W / 2 - .006), sy * (H / 2 - .010), sz * (D / 2 + .051)))
    for sy in (-1, 1):
        for sz in (-1, 1):
            add(k.block(W - .10, .062, .056, .010), IRON, tr(0, sy * (H / 2 - .018), sz * (D / 2 - .012)), flat=True)
        for sx in (-1, 1):
            add(k.block(.056, .062, D - .10, .010), IRON, tr(sx * (W / 2 - .018), sy * (H / 2 - .018), 0), flat=True)
    # Load lights along the outer edges.
    for sx in (-1, 1):
        for sz in (-1, 1):
            add(k.block(.034, H - .15, .034, .008), "var:_load_mat", tr(sx * (W / 2 + .018), 0, sz * (D / 2 + .024)), ao=False, flat=True)
    for sy in (-1, 1):
        for sz in (-1, 1):
            add(k.block(W - .14, .034, .034, .008), "var:_load_mat", tr(0, sy * (H / 2 + .016), sz * (D / 2 + .022)), ao=False, flat=True)
    # Haulage stripes: two cream bars over the roof and down the sides.
    for x in (-.130, .130):
        add(k.block(.120, .012, D - .09, .003), MARK, tr(x, H / 2 - .001, 0), flat=True)
    add(k.block(.070, .012, D - .13, .003), "team", tr(0, H / 2 + .001, 0), ao=False, flat=True)
    doors(b, c, add)
    # Side plates: the tally on his right, a stencilled arrow on his left.
    for s in (-1, 1):
        q = tr(s * (W / 2 + .004), .085, 0) @ rot(y=90 * s)
        add(k.block(.300, .200, .018, .005), CREAM, q, flat=True)
        if s < 0:
            for r in range(2):
                for g in range(3):
                    for i in range(4):
                        add(k.bar(.007, .058, .006), "rgb:1D1B19", q @ tr(-.112 + g * .088 + i * .016, .042 - r * .084, .010))
                    add(k.bar(.007, .080, .007), "rgb:1D1B19", q @ tr(-.088 + g * .088, .042 - r * .084, .011) @ rot(z=62))
        else:
            for x in (-.070, .070):
                add(vm.slab([(-.016, -.066), (.016, -.066), (.016, .010), (.044, .010), (0, .066), (-.044, .010), (-.016, .010)], .008, 0), "rgb:1D1B19", q @ tr(x, 0, .010), flat=True)
        add(k.block(.330, .044, .024, .005), "team", tr(s * (W / 2 + .006), -.100, 0) @ rot(y=90 * s), ao=False, flat=True)
    # Two cargo straps with ratchets, and their loose ends on a pivot.
    for y in (-.320, .345):
        rx, rz, r = W / 2 + .028, D / 2 + .034, .030
        loop = [(rx, y, -rz + r), (rx, y, 0), (rx, y, rz - r), (rx - r, y, rz), (0, y, rz), (-rx + r, y, rz), (-rx, y, rz - r), (-rx, y, 0), (-rx, y, -rz + r), (-rx + r, y, -rz),
                (0, y, -rz), (rx - r, y, -rz)]
        add(k.sweep(loop, (0, 1, 0), k.chamfered(.070, .012, .003), close=True), ORANGE, flat=True)
        for x in (-.285, .285):
            add(k.block(.086, .098, .038, .008), STEEL, tr(x, y, -rz - .014), flat=True)
            add(vm.cylinder(.013, .013, .110, 7), IRON, tr(x - .055, y + .012, -rz - .042) @ rot(z=-90))
    loose = b.bone("_straps")
    for x, ln in ((-.285, .400), (.285, .320)):
        pts = [(x + .012 * math.sin(t * 5), -.020 - ln * t, -.012 - .010 * math.sin(t * 5.0)) for t in [i / 6 for i in range(7)]]
        b.add(vm.ribbon(pts, [(0, .1, -1)] * 7, .054, .010), ORANGE, loose, at="_straps")
        b.add(k.block(.062, .024, .022, .005), IRON, loose, at="_straps", local=tr(*pts[-1]), flat=True)


def flower(s=1.0):
    """Bloom's mark: five petals round a middle."""
    out = []
    for i in range(5):
        a = 2 * math.pi * i / 5
        o = [(.030 * math.cos(t) * s, (.040 + .034 * math.sin(t)) * s) for t in [2 * math.pi * j / 8 for j in range(8)]]
        out.append(vm.moved(vm.slab(o, .006, 0), rot(z=math.degrees(a))))
    return vm.merge(*out)


def doors(b, c, add):
    back = rot(y=180)
    for s in (-1, 1):
        x = .188 * s
        q = tr(x, 0, -D / 2 + .010) @ back
        add(k.block(.366, H - .11, .040, .010), CRATE, q, flat=True)
        for y, h in ((.375, .230), (.0, .330), (-.375, .230)):  # pressed panels
            add(k.block(.300, h, .018, .008), "rgb:A07E48", q @ tr(0, y, .022), flat=True)
        for y in (-.42, -.14, .14, .42):  # hinges
            add(k.block(.050, .050, .030, .006), "paint2+metal", tr(.372 * s, y, -D / 2 - .016), flat=True)
        for dx in (-.092, .062):  # lock rods, keepers and handles
            r = x + dx * s
            add(vm.cylinder(.014, .014, H - .14, 6), "rgb:9EA19D+metal", tr(r, -(H - .14) / 2, -D / 2 - .034))
            for y in (-.485, .485):
                add(k.block(.050, .036, .036, .006), "paint2+metal", tr(r, y, -D / 2 - .030), flat=True)
            add(k.block(.120, .024, .018, .004), "rgb:C25F2B", tr(r + .045 * s, -.105, -D / 2 - .050) @ rot(z=-8 * s), flat=True)
    # Cream haulage stripes across the lower doors, his team light on top.
    for i in range(4):
        x = -.27 + i * .155
        add(vm.slab([(-.075, -.055), (-.015, -.055), (.075, .055), (.015, .055)], .008, 0), MARK, tr(-x - .035, -.430, -D / 2 - .023) @ back, flat=True)
    add(k.block(.560, .046, .030, .008), "team", tr(0, .235, -D / 2 - .050), ao=False, flat=True)
    # Bloom's flower on the left door, a shipping label on the right.
    f = tr(-.173, .070, -D / 2 - .026) @ back
    add(flower(1.15), "rgb:F7B4CB", f, flat=True)
    add(vm.ellipsoid(.018, .018, .008, 8, 4), "rgb:C79A4A", f @ tr(0, 0, .004))
    label = tr(.195, .090, -D / 2 - .024) @ back
    add(k.bar(.130, .100, .006), "rgb:EADFC4", label)
    for i, w in enumerate((.010, .005, .014, .006, .010, .005)):
        add(k.bar(w, .044, .004), "rgb:1D1B19", label @ tr(-.046 + i * .018, -.018, .004))
    add(k.bar(.090, .012, .004), "rgb:1D1B19", label @ tr(0, .028, .004))


def build(b: vm.Build):
    hips, torso = b.bone("hips"), b.bone("torso")
    body(b, hips, torso)
    towers(b, torso)
    leg(b, "leg_l", 1)
    leg(b, "leg_r", -1)
    arm(b, "arm_l", 1)
    arm(b, "arm_r", -1)
    head(b, torso)
    hanging(b)
    crate(b)
