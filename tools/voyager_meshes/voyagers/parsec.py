"""Parsec, Engage (Drifters): the long-haul pilot who wears a jump drive.

Made by Opus 5.6 (Dec 2026): a bone-white Corsa racing suit under magenta
plate. A sealed helmet drawn out into a ram's prow, with a gold visor band
over it, swept fins, and a rear-view mirror that he has taped over. The jump
drive from his broken ship is held on with yellow cargo webbing: a lit coil
between two nacelles with gold bells, and swept wings with a racing check.
Coil-spring shins and wide landing boots. On the left arm, a hatch cut out of
the same ship, wearing its mark: the parallax triangle that a parsec is named
for, a star at the tip and a planet's orbit at the foot.
"""

import math

import vm
from vm import Vector, lerp, rot, tr
from voyagers import o6kit as k

SUIT = "hull+ink"
WHITE = "hull"
PLATE = "paint2+ink"
MAGENTA = "paint2"
DARK = "trim+ink"
GRAPHITE = "trim"
GOLD = "accent+ink"
BRASS = "accent"
METAL = "rgb:9DA3AD+metal+ink"
STEEL = "rgb:9DA3AD+metal"
RUBBER = "rgb:19171E+ink"
PAINT = "rgb:FFFFFF"
WEB, CLOTH = "E3A02E", "625B6E"

BODY = k.Skin([(.755, .085, .085), (.71, .165, .115), (.65, .226, .146), (.55, .246, .166), (.43, .226, .156), (.30, .192, .138),
               (.18, .178, .130), (.06, .188, .134), (.0, .184, .134)], 2.6)
FLOOR, KNEE = -.96, -.47


def flat(hexa):
    c = tuple(k.srgb(hexa))
    return lambda co: c


# ---------------------------------------------------------------- legs

def leg(b, name, s):
    thigh, shin = b.leg(name, KNEE, -.875)
    knee = vm.split(thigh, shin, KNEE, .14)
    b.add(vm.loft([(.06, .088, .098, 2.3), (-.05, .104, .114, 2.3), (-.16, .104, .112, 2.3), (-.30, .092, .098, 2.3), (-.385, .078, .084, 2.3)], 14, cap0=.5, cap1=None),
          SUIT, knee, at=name)
    # Bellows at the knee, under a two-part cap.
    rings = []
    for i in range(4):
        for t, r in ((0, .076), (.5, .088)):
            rings.append((lerp(-.375, -.545, (i + t) / 4), r, r * 1.05, 2.2))
    b.add(vm.loft(rings + [(-.545, .074, .078, 2.2)], 14, cap0=None, cap1=None), PAINT + "+ink", knee, at=name, color=flat(CLOTH))
    cap = [(-.062, .02), (-.040, .075), (.040, .075), (.062, .02), (.034, -.075), (-.034, -.075)]
    b.add(k.shard(k.slate(cap, .036, -.045, (0, .012, .048)), .006), PLATE, thigh, at=name, local=tr(0, KNEE + .012, .100), flat=True)
    # Thigh plate: wraps the front and the outside, gold edge, dark center.
    sk = k.Skin([(-.05, .104, .114), (-.16, .104, .112), (-.30, .092, .098), (-.36, .084, .090)], 2.3)
    a0, a1 = (-34, 104) if s > 0 else (-104, 34)
    ys = [-.075, -.13, -.21, -.29, -.355]
    q0 = [a0 + d for d in ((16, 2, 0, 8, 26) if s > 0 else (34, 10, 0, 6, 30))]
    q1 = [a1 - d for d in ((34, 10, 0, 6, 30) if s > 0 else (16, 2, 0, 8, 26))]
    out, back = sk.sheet(q0, q1, ys, .024, .016, 9)
    b.add(out, PLATE, thigh, at=name)
    b.add(back, GRAPHITE, thigh, at=name)
    mid = 40 * s
    out, _ = sk.sheet(mid - 11, mid + 11, [-.080, -.21, -.350], .029, .006, 3)
    b.add(out, WHITE, thigh, at=name)
    b.add(vm.tube([sk.around(a, y, .025)[0] for a, y in zip(q0 + q1[::-1] + q0[:1], ys + ys[::-1] + ys[:1])], .0065, 5), BRASS, thigh, at=name)

    # The spring shin: a piston between two collars, a fat gold coil round it.
    b.add(vm.lathe([(.070, -.525), (.092, -.535), (.096, -.555), (.092, -.575), (.060, -.582)], 16), PLATE, shin, at=name)
    b.add(vm.lathe([(.036, -.57), (.036, -.76)], 10), STEEL, shin, at=name)
    turns, n = 4, 40
    coil = [(.074 * math.sin(2 * math.pi * turns * i / n), lerp(-.590, -.752, i / n), .074 * math.cos(2 * math.pi * turns * i / n)) for i in range(n + 1)]
    b.add(vm.tube(coil, .0155, 5), GOLD, shin, at=name)
    b.add(vm.lathe([(.060, -.752), (.090, -.758), (.094, -.775), (.088, -.795)], 16), DARK, shin, at=name)
    # Guide rod on the outside, bolted top and bottom.
    for y0, y1, r, role in ((-.560, -.66, .017, DARK), (-.65, -.79, .010, STEEL)):
        b.add(vm.tube([(.112 * s, y0, -.012), (.112 * s, y1, -.012)], r, 7), role, shin, at=name)
    for y in (-.556, -.786):
        b.add(vm.cylinder(.022, .022, .030, 8, .005), BRASS, shin, at=name, local=tr(.092 * s, y, -.012) @ rot(z=-90 * s))
    # Landing boot: wide, magenta toe and a heel spur.
    k.boot(b, name, shin, FLOOR, DARK, sole="rgb:19171E+ink", toe=PLATE, w=1.30, length=1.16, top=.185, shaft=1.06)
    b.add(vm.band(FLOOR + .118, FLOOR + .142, .092, .118, 2.4, .014, 16, cz=.012), BRASS, shin, at=name)
    b.add(k.block(.060, .070, .050, .010, (.7, .6)), GOLD, shin, at=name, local=tr(0, FLOOR + .055, -.126), flat=True)


# ---------------------------------------------------------------- body

def ribs(y0, y1, count, r0, r1, deep, n, depth):
    out = []
    for i in range(count):
        for t, d in ((0, 0), (.5, deep)):
            r = lerp(r0, r1, (i + t) / count) + d
            out.append((lerp(y0, y1, (i + t) / count), r, r * depth, n))
    return out + [(y1, r1, r1 * depth, n)]


def body(b, hips, torso):
    waist = vm.split(torso, hips, .13, .16)
    b.add(vm.loft([(-.115, .125, .095, 2.5), (-.05, .178, .130, 2.6), (.04, .190, .137, 2.6), (.10, .184, .134, 2.6)], 22, cap0=.3, cap1=None), SUIT, hips, at="hips")
    b.add(BODY.mesh(22, cap0=.2), SUIT, waist, at="torso")
    b.add(vm.loft(ribs(.335, .115, 4, .204, .186, .013, 2.6, .74), 22, cap0=None, cap1=None), PAINT + "+ink", waist, at="torso", color=flat(CLOTH))
    # Belt: team light over a graphite band, a gold buckle.
    b.add(vm.band(.020, .066, .207, .153, 2.6, .024, 26), DARK, hips, at="torso")
    b.add(vm.band(.066, .100, .204, .150, 2.6, .022, 26), "team", hips, at="torso", ao=False)
    b.add(k.shard(k.slate([(-.052, 0), (-.030, .046), (.030, .046), (.052, 0), (.030, -.046), (-.030, -.046)], .020, -.02), .005), GOLD, hips, at="torso",
          local=tr(0, .055, .158), flat=True)
    # Breastplate: two halves with a white center channel, gold lower edge.
    ys = [.672, .615, .53, .45, .385, .345]
    for s in (-1, 1):
        inner, outer = [9, 7, 6, 6, 9, 16], [50, 66, 76, 72, 56, 34]
        a, e = (inner, outer) if s > 0 else ([-x for x in outer], [-x for x in inner])
        out, back = BODY.sheet(a, e, ys, .036, .026, 9)
        b.add(out, PLATE, torso, at="torso")
        b.add(back, GRAPHITE, torso, at="torso")
        edge = [BODY.around(x * s, y, .037)[0] for x, y in zip(outer[2:] + [16, 9, 6], ys[2:] + [.345, .385, .45])]
        b.add(vm.tube(edge, .0085, 5), BRASS, torso, at="torso")
        # A light under the collarbone.
        out, _ = BODY.sheet(min(29 * s, 61 * s), max(29 * s, 61 * s), [.632, .604], .044, .012, 5)
        b.add(out, "team", torso, at="torso", ao=False)
        # Side vents.
        for i in range(3):
            p, n = BODY.around(86 * s, .50 - i * .036, .012)
            b.add(k.block(.070, .018, .026, .004), GRAPHITE, torso, at="torso", local=k.place(p, n), flat=True)
    out, _ = BODY.sheet(-7, 7, [.67, .56, .46, .36], .022, .014, 3)
    b.add(out, DARK, torso, at="torso")

    # The webbing that holds the drive on: over both shoulders to one buckle,
    # and round the ribs.
    def web(pts, nrm, w=.052):
        b.add(vm.ribbon(pts, nrm, w, .012), PAINT + "+ink", torso, at="torso", color=flat(WEB))
    hub = Vector((0, .435, .215))
    for s in (-1, 1):
        pts, nrm = [], []
        for i in range(6):
            t = i / 5
            p, n = BODY.on(lerp(.022, .142, t ** .9) * s, lerp(.448, .660, t), .052)
            pts.append(p); nrm.append(n)
        for y, z, n in ((.722, .098, (0, .75, .65)), (.752, .02, (0, 1, 0)), (.742, -.07, (0, .9, -.4)), (.690, -.150, (0, .5, -.85))):
            pts.append(Vector((.148 * s, y, z))); nrm.append(Vector(n))
        web(pts, nrm)
        # A ratchet on each strap.
        p, n = BODY.on(.088 * s, .565, .060)
        f = k.place(p, n) @ rot(z=-29 * s)
        b.add(k.block(.072, .046, .024, .006), METAL, torso, at="torso", local=f, flat=True)
        b.add(k.block(.050, .014, .034, .004), GRAPHITE, torso, at="torso", local=f @ tr(0, .004, 0), flat=True)
        pts, nrm = [], []
        for a in range(6, 151, 18):
            p, n = BODY.around(a * s, lerp(.425, .375, min(1, a / 80)), .046 if a < 70 else .022)
            pts.append(p); nrm.append(n)
        web(pts, nrm, .044)
    f = tr(*hub) @ rot(x=90)
    b.add(vm.cylinder(.056, .050, .030, 18, .007), GOLD, torso, at="torso", local=f)
    b.add(vm.cylinder(.034, .030, .014, 14, .004), GRAPHITE, torso, at="torso", local=f @ tr(0, .026, 0))
    b.add(k.block(.050, .014, .012, .003), WHITE, torso, at="torso", local=tr(*hub) @ tr(0, 0, .044) @ rot(z=30), flat=True)

    # Collar the helmet locks into.
    b.add(vm.band(.690, .728, .142, .134, 2.1, .030, 22), DARK, torso, at="torso")
    b.add(vm.band(.726, .744, .136, .128, 2.1, .026, 22), BRASS, torso, at="torso")


def straps(b):
    """The loose ends of the webbing, hanging at each hip."""
    for s, name in ((1, "_strap_l"), (-1, "_strap_r")):
        j = b.bone(name)
        b.add(k.block(.030, .050, .066, .006), METAL, j, at=name, local=tr(.032 * s, .012, 0), flat=True)
        long = .27 if s > 0 else .20
        pts = [Vector((s * (.046 + .030 * math.sin(t * 2.2)), .02 - long * t, .012 * math.sin(t * 5))) for t in [i / 5 for i in range(6)]]
        b.add(vm.ribbon(pts, [Vector((s, 0, 0))] * 6, .050, .011), PAINT + "+ink", j, at=name, color=flat(WEB))
        b.add(k.block(.020, .032, .058, .005), DARK, j, at=name, local=tr(*pts[-1]) @ tr(-.005 * s, -.006, 0), flat=True)


# ---------------------------------------------------------------- arms

def pad(b, name, bone, s):
    """A layered shoulder: a white lame with team light under a magenta cap."""
    m = tr(.022 * s, .022, 0) @ rot(z=-10 * s)
    for r, y0, y1, role in ((.142, -.090, -.050, SUIT),):
        b.add(vm.loft([(y0, r * .95, r, 2.4), (y1, r, r * 1.04, 2.4), (y1 + .05, r * .92, r * .98, 2.4)], 16, cap0=None, cap1=.2), role, bone, at=name, local=m)
        b.add(vm.band(y0 - .004, y0 + .016, r * .985, r * 1.035, 2.4, .016, 16), "team", bone, at=name, local=m, ao=False)
    b.add(vm.loft([(-.030, .140, .148, 2.5), (.025, .136, .144, 2.5), (.070, .104, .116, 2.4)], 16, cap0=None, cap1=.30), PLATE, bone, at=name, local=m)
    b.add(vm.band(-.040, -.024, .145, .153, 2.5, .014, 16), BRASS, bone, at=name, local=m)
    # Racing stripe over the cap, front to back.
    side = [(.151, -.012), (.147, .024), (.119, .070), (.086, .090), (.044, .103)]
    line = side + [(0, .106)] + [(-z, y) for z, y in reversed(side)]
    pts = [Vector((0, y, z)) for z, y in line]
    b.add(vm.ribbon(pts, [Vector((0, max(0, p.y) ** 1.4 * 9, p.z * 3)) for p in pts], .052, .016), WHITE, bone, at=name, local=m)


def arm(b, name, hand, s):
    hy = (b.mat(name).inverted() @ b.mat(hand).translation)
    if s > 0:
        # The shield hangs off this one, so it stays straight.
        up = fore = bend = b.bone(name)
    else:
        up, fore = b.arm(name, -.29)
        bend = vm.split(up, fore, -.29, .12)
    b.add(vm.loft([(.05, .060, .060, 2.1), (.0, .080, .084, 2.1), (-.10, .078, .080, 2.1), (-.20, .071, .073, 2.1), (-.238, .077, .079, 2.1)], 14, cap0=.5, cap1=None), SUIT, bend, at=name)
    b.add(vm.loft(ribs(-.225, -.350, 3, .064, .062, .012, 2.1, 1.02), 12, cap0=None, cap1=None), PAINT + "+ink", bend, at=name, color=flat(CLOTH))
    b.add(vm.band(-.196, -.170, .077, .079, 2.1, .012, 14), BRASS, up, at=name)
    # Gauntlet, flared at the elbow.
    b.add(vm.loft([(-.335, .082, .086, 2.5), (-.36, .086, .090, 2.6), (-.46, .072, .076, 2.6), (-.545, .062, .066, 2.4)], 14, cap0=.05, cap1=None), PLATE, fore, at=name)
    b.add(vm.band(-.352, -.334, .091, .095, 2.6, .014, 14), BRASS, fore, at=name)
    b.add(vm.band(-.470, -.440, .080, .084, 2.6, .014, 14), WHITE, fore, at=name)
    b.add(vm.band(-.560, -.535, .067, .070, 2.3, .018, 14), DARK, fore, at=name)
    grip = tr(hy.x, hy.y, hy.z)
    b.add(k.fist(-s, .024), DARK, fore, at=name, local=grip @ vm.scl(1.16, 1.16, 1.16))
    if s < 0:
        # The hammer hand: a gold knuckle bar and a bolted back plate.
        b.add(k.block(.032, .110, .104, .012, (.8, .8)), PLATE, fore, at=name, local=grip @ tr(-.060, .016, 0), flat=True)
        b.add(k.block(.080, .030, .124, .009), GOLD, fore, at=name, local=grip @ tr(-.004, -.062, 0), flat=True)
    else:
        b.add(vm.tube([(hy.x, hy.y, hy.z - .092), (hy.x, hy.y, hy.z + .092)], .018, 8), STEEL, fore, at=name)
    pad(b, name, up, s)


# ---------------------------------------------------------------- shield

def bent(x, y, lift=0.0):
    """A point on the hatch, x across, y up, its face toward +Z."""
    nz = 2 * .95 * x
    d = math.hypot(1, nz)
    return Vector((x + lift * nz / d, y, -.95 * x * x + lift / d))


def panel(half, ys, lift, thick, cols=9, skew=0.0, cx=0.0):
    """A sheet on the hatch: `half` widths at heights `ys`."""
    return k.shell([[bent(cx + skew * y + lerp(-1, 1, i / (cols - 1)) * h, y, lift) for h, y in zip(half, ys)] for i in range(cols)], thick)


def shield(b):
    j = b.bone("_shield")
    m = tr(.044, .02, -.055) @ rot(y=90)

    def add(bm, role, **kw):
        b.add(bm, role, j, at="_shield", local=m, **kw)
    ys, half = [.310, .245, .12, 0, -.12, -.245, -.310], [.135, .215, .222, .222, .222, .215, .135]
    out, back = panel(half, ys, 0, .030, 11)
    add(out, PLATE)
    add(back, PAINT, color=flat("A9A3B0"))
    # Rim: a graphite rail with gold corner bolts.
    loop = [bent(x, y, -.012) for x, y in ((.135, .31), (.215, .245), (.222, .12), (.222, 0), (.222, -.12), (.215, -.245), (.135, -.31), (0, -.31))]
    loop += [bent(x, y, -.012) for x, y in ((-.135, -.31), (-.215, -.245), (-.222, -.12), (-.222, 0), (-.222, .12), (-.215, .245), (-.135, .31), (0, .31))]
    add(k.sweep(loop, (0, 0, 1), k.chamfered(.056, .030, .008), close=True), DARK, flat=True)
    for x, y in ((.180, .205), (-.180, .205), (.180, -.205), (-.180, -.205)):
        p = bent(x, y, .004)
        b.add(vm.cylinder(.016, .013, .012, 8, .003), BRASS, j, at="_shield", local=m @ k.place(p, bent(x, y, 1) - bent(x, y)) @ rot(x=90))
    # The two lugs that carry the handle he grips.
    for z in (-.084, .084):
        b.add(k.block(.084, .034, .024, .005), METAL, j, at="_shield", local=tr(-.036, .05, -.08 + z), flat=True)
    # Team light along the foot, a white and a gold line over it.
    add(panel([.158] * 2, [-.205, -.243], .012, .014, 7)[0], "team", ao=False)
    add(panel([.205] * 2, [-.150, -.182], .005, .006, 9)[0], WHITE)
    add(panel([.205] * 2, [-.134, -.142], .006, .006, 9)[0], BRASS)
    # The hatch's window: gold glass in a bolted frame.
    add(panel([.128] * 2, [.222, .132], .014, .018, 7)[0], DARK)
    add(panel([.106] * 2, [.200, .154], .018, .006, 7)[0], PAINT, color=lambda co: tuple(k.srgb("FFDC85") if co.y > .18 else k.srgb("E09A2C")), ao=False)
    # The mark: two sight lines meeting at a star, over an orbit with its sun.
    def mark(bm, role):
        add(vm.deform(bm, lambda co: bent(co.x, co.y, .010 + co.z)), role, ao=False)
    for s in (-1, 1):
        ray = [(.128 * s, -.082), (.0, .108)]
        d = (Vector(ray[1]) - Vector(ray[0])).normalized()
        q = Vector((-d.y, d.x)) * .013
        strip = [Vector(ray[0]) + (Vector(ray[1]) - Vector(ray[0])) * i / 5 for i in range(6)]
        mark(k.sweep([(p.x, p.y, 0) for p in strip], (q.x, q.y, 0), k.chamfered(.026, .010, .002)), WHITE)
    mark(k.sweep([(.128 * math.cos(a), -.082 + .034 * math.sin(a), 0) for a in [2 * math.pi * i / 20 for i in range(20)]], (0, 0, 1), k.ring_pts(.007, .010, 5), close=True), WHITE)
    mark(vm.moved(vm.ellipsoid(.024, .024, .012, 12, 6), tr(0, -.082, .002)), BRASS)
    star = [((.046, .017)[i % 2] * math.sin(math.pi * i / 4), (.046, .017)[i % 2] * math.cos(math.pi * i / 4)) for i in range(8)][::-1]
    mark(vm.moved(vm.slab(star, .016, .002, 1), tr(0, .096, .008)), BRASS)
    # Inside: a pale lining, two braces, the window's glow and a webbing sling.
    for x in (-.120, .120):
        add(vm.deform(k.bar(.030, .54, .022), lambda co: bent(co.x + x, co.y, -.040 + co.z)), GRAPHITE)
    add(vm.deform(k.bar(.33, .030, .020), lambda co: bent(co.x, co.y - .19, -.046 + co.z)), GRAPHITE)
    add(panel([.100] * 2, [.200, .154], -.026, .010, 7)[1], PAINT, color=flat("E09A2C"), ao=False)
    # Two hinge lugs torn off with it, and scorched scrapes at the foot.
    for y in (.13, -.13):
        p = bent(-.232, y, -.012)
        b.add(vm.cylinder(.020, .020, .090, 10, .004), METAL, j, at="_shield", local=m @ tr(p.x - .010, y - .045, p.z))
        b.add(k.block(.030, .034, .024, .004), GOLD, j, at="_shield", local=m @ tr(p.x - .012, y, p.z), flat=True)
    for x, y, a, w in ((.160, .110, 52, .075), (.182, .118, 48, .050), (-.165, -.080, -35, .060)):
        bm = vm.moved(k.bar(w, .010, .006), tr(x, y, 0) @ rot(z=a))
        add(vm.deform(bm, lambda co: bent(co.x, co.y, .006 + co.z)), STEEL, ao=False)


# ---------------------------------------------------------------- jump drive

def nacelle(b, j, s):
    t = tr(.2 * s, 0, -.12)
    b.add(vm.lathe([(.088, -.215), (.112, -.17), (.122, -.06), (.122, .08), (.114, .17), (.100, .235)], 15, cap0=False, cap1=False), PLATE, j, at="_pack", local=t)
    # Intake: gold lip, dark throat, a white spike.
    b.add(vm.torus(.092, .017, 15, 6), GOLD, j, at="_pack", local=t @ tr(0, .240, 0))
    b.add(vm.cylinder(.084, .084, .010, 16), RUBBER, j, at="_pack", local=t @ tr(0, .222, 0))
    b.add(vm.lathe([(.050, .225), (.044, .265), (.022, .310), (.004, .330)], 12), SUIT, j, at="_pack", local=t)
    b.add(vm.band(.100, .132, .127, .127, 2, .014, 15), "team", j, at="_pack", local=t, ao=False)
    b.add(vm.band(-.02, .058, .1255, .1255, 2, .008, 15), WHITE, j, at="_pack", local=t)
    b.add(vm.band(-.160, -.130, .124, .124, 2, .014, 15), DARK, j, at="_pack", local=t)
    # Bell: ribbed gold, dark inside.
    b.add(vm.lathe([(.070, -.205), (.080, -.24), (.100, -.29), (.128, -.365), (.116, -.365), (.090, -.29), (.060, -.25)], 15, cap0=False, cap1=True), GOLD, j, at="_pack", local=t)
    b.add(vm.lathe([(.108, -.352), (.084, -.29), (.050, -.255)], 14, cap0=False, cap1=True), RUBBER, j, at="_pack", local=t)
    for y, r in ((-.272, .098), (-.318, .114)):
        b.add(vm.torus(r, .0075, 15, 5), BRASS, j, at="_pack", local=t @ tr(0, y, 0))
    # Fuel line down the outside.
    b.add(vm.tube([(.29 * s, .15, -.045), (.335 * s, .11, -.075), (.338 * s, -.05, -.085), (.300 * s, -.17, -.095)], .013, 6), STEEL, j, at="_pack")


def mirrored(pts, s):
    return pts if s > 0 else [(-x, y) for x, y in reversed(pts)]


def wing(b, j, s):
    z = tr(0, 0, -.095)
    lead, tip, root = Vector((.27, .215)), Vector((.77, .400)), Vector((.27, -.035))
    outline = [(.27, -.035), (.38, .040), (.63, .205), (.735, .285), (.79, .415), (.66, .372), (.27, .215)]
    b.add(vm.slab(mirrored(outline, s), .034, .009, 1), SUIT, j, at="_pack", local=z, flat=True)
    b.add(vm.slab(mirrored([(.672, .234), (.738, .284), (.798, .425), (.700, .392)], s), .044, .006, 1), PLATE, j, at="_pack", local=z, flat=True)
    b.add(vm.slab(mirrored([(.25, -.05), (.345, .010), (.330, .245), (.25, .222)], s), .058, .010, 1), DARK, j, at="_pack", local=z, flat=True)
    # Gold leading edge.
    b.add(vm.tube([(.335 * s, .243, -.095), (.52 * s, .318, -.095), (.70 * s, .394, -.095), (.80 * s, .428, -.095)], .0125, 6, [.012, .013, .013, .006]), BRASS, j, at="_pack")
    # Racing check, both faces.
    ux, uy = Vector((.93, .37)), Vector((-.10, .995))
    for i in range(4):
        for r in range(2):
            if (i + r) % 2:
                continue
            c = Vector((.405, .125)) + ux * (i * .062) + uy * (r * .062)
            sq = [c, c + ux * .062, c + ux * .062 + uy * .062, c + uy * .062]
            b.add(vm.slab(mirrored([(p.x, p.y) for p in sq], s), .041, 0), GRAPHITE, j, at="_pack", local=z, flat=True)


def flap(b, name, s):
    """The control flap on a wing's trailing edge."""
    j = b.bone(name)
    m = tr(0, 0, .005)
    d = Vector((.250, .165))
    o = [(-.004, -.006), (.030, -.066), (.266, .090), (d.x + .012, d.y + .012)]
    b.add(vm.slab(mirrored(o, s), .026, .006, 1), PLATE, j, at=name, local=m, flat=True)
    b.add(vm.tube([(0, 0, .005), (d.x * s, d.y, .005)], .013, 6), STEEL, j, at=name)


def drive(b):
    j = b.bone("_pack")
    b.keep_part("_jets[0]")
    b.keep_part("_jets[1]")
    # Frame: a graphite block, a roll bar over it, a white service plate.
    b.add(k.block(.420, .440, .150, .024), DARK, j, at="_pack", local=tr(0, 0, .005), flat=True)
    b.add(vm.tube([(-.17, .18, -.03), (-.15, .285, -.035), (-.10, .315, -.04), (.10, .315, -.04), (.15, .285, -.035), (.17, .18, -.03)], .018, 8), METAL, j, at="_pack")
    b.add(k.block(.150, .170, .060, .012), SUIT, j, at="_pack", local=tr(0, -.135, -.075), flat=True)
    for i in range(3):
        b.add(k.block(.104, .017, .012, .003), GRAPHITE, j, at="_pack", local=tr(0, -.092 - i * .036, -.108), flat=True)
    # The jump coil: gold windings on a ring, lit from inside.
    c = tr(0, .085, -.225) @ rot(x=90)
    b.add(vm.cylinder(.100, .108, .130, 18, .008), DARK, j, at="_pack", local=c @ tr(0, 0, 0))
    b.add(vm.torus(.090, .024, 20, 6), GRAPHITE, j, at="_pack", local=c @ tr(0, -.012, 0))
    for i in range(9):
        a = 2 * math.pi * i / 9
        p = tr(.090 * math.cos(a), -.012, .090 * math.sin(a)) @ rot(y=-math.degrees(a)) @ rot(x=90)
        b.add(vm.torus(.0310, .0120, 7, 3), BRASS, j, at="_pack", local=c @ p)
    b.add(vm.ellipsoid(.043, .030, .043, 14, 7), "var:_jet_mat", j, at="_pack", local=c @ tr(0, -.006, 0), ao=False)
    # Webbing round the whole drive.
    pts = [Vector(p) for p in ((-.215, -.03, .07), (-.225, -.04, -.03), (-.09, -.045, -.105), (.09, -.045, -.105), (.225, -.04, -.03), (.215, -.03, .07))]
    nrm = [Vector(p) for p in ((-1, 0, 0), (-1, 0, -.3), (-.2, 0, -1), (.2, 0, -1), (1, 0, -.3), (1, 0, 0))]
    b.add(vm.ribbon(pts, nrm, .046, .012), PAINT + "+ink", j, at="_pack", color=flat(WEB))
    for s in (-1, 1):
        nacelle(b, j, s)
        wing(b, j, s)
    flap(b, "_flap_l", 1)
    flap(b, "_flap_r", -1)
    # The streamer he never pulled off.
    r = b.bone("_ribbon")
    b.add(vm.torus(.020, .006, 10, 5), STEEL, r, at="_ribbon", local=tr(0, -.012, 0) @ rot(x=90))
    pts = [Vector((.016 * math.sin(i * 1.1), -.026 - .056 * i, -.018 * math.sin(i * .95) - .010 * i)) for i in range(8)]
    nr = [Vector((0, .15 * math.cos(i), -1)) for i in range(8)]
    stripes = lambda co: tuple(k.srgb("F1ECE2") if -.33 < co.y < -.235 else k.srgb("B8457E"))
    b.add(vm.ribbon(pts, nr, .078, .008), PAINT + "+ink", r, at="_ribbon", color=stripes)


# ---------------------------------------------------------------- helmet

C, R = (0, .018, -.022), (.160, .162, .192)


def on_shell(yaw, pitch, lift=0.0):
    a, p = math.radians(yaw), math.radians(pitch)
    d = Vector((math.sin(a) * math.cos(p), math.sin(p), math.cos(a) * math.cos(p)))
    return Vector((C[0] + d.x * (R[0] + lift), C[1] + d.y * (R[1] + lift), C[2] + d.z * (R[2] + lift)))


def brow(yaw):
    """Pitch of the visor's top edge: low in the middle, for a scowl."""
    return 16 + 11 * vm.smoothstep(0, 46, abs(yaw))


def helmet(b):
    h = b.bone("head")

    def add(bm, role, local=None, **kw):
        b.add(bm, role, h, at="head", local=local, **kw)
    add(vm.moved(vm.ellipsoid(*R, 22, 13), tr(*C)), SUIT)
    add(vm.loft([(-.165, .112, .112, 2.2, 0, -.018), (-.115, .132, .140, 2.2, 0, -.018), (-.06, .140, .160, 2.2, 0, -.02)], 20, cap0=.05, cap1=None), DARK)

    # Visor: one gold band, darker toward the ram, with a hard sky streak.
    def visor(y0, y1, p0, p1, lift, cols, rows, slant=0.0):
        g = [[on_shell(lerp(y0, y1, i / cols) + slant * r / rows, lerp(p0, p1(lerp(y0, y1, i / cols)) if callable(p1) else p1, r / rows), lift) for r in range(rows + 1)] for i in range(cols + 1)]
        return k.shell(g, .010)[0]
    add(visor(-70, 70, -12, brow, .009, 16, 4), PAINT, ao=False, color=lambda co: tuple(k.mix(k.srgb("B8661E")[None], k.srgb("FFD166")[None], k.np.array([vm.smoothstep(-.01, .06, co.y)]))[0]))
    for y0, y1 in ((-58, -42), (-37, -32)):
        add(visor(y0, y1, 3, lambda y: brow(y) - 3, .0115, 3, 4, 17), "rgb:FFF4D2", ao=False)
    top = [on_shell(y, brow(y) + 1.5, .012) for y in range(-74, 75, 12)]
    add(k.sweep(top, (0, 1, 0), k.chamfered(.026, .034, .007)), DARK, flat=True)
    # Peak: a magenta brow plate pointing into the ram.
    g = [[on_shell(y, brow(y) + p, l) for p, l in ((3, .030), (12, .022), (24, .012), (34, .006))] for y in range(-60, 61, 12)]
    add(k.shell(g, .012)[0], PLATE)

    # The ram: a tall ship's bow from the visor to the chin, a gold keel.
    crest, nose, chin = (0, .006, .238), (0, -.050, .292), (0, -.158, .178)
    bow = [crest, nose, chin]
    for s in (-1, 1):
        bow += [(.098 * s, -.002, .168), (.163 * s, .010, .040), (.160 * s, -.060, .005), (.122 * s, -.135, .010), (.086 * s, -.152, .090)]
    add(k.shard(bow, .008), PLATE, flat=True)
    line = [(0, .000, .205), (0, .008, .240), (0, -.050, .296), (0, -.108, .238), (0, -.162, .180), (0, -.164, .130)]
    add(k.sweep(line, (1, 0, 0), [k.chamfered(w, t, .006) for w, t in ((.018, .016), (.024, .022), (.030, .028), (.028, .026), (.024, .024), (.018, .016))]), GOLD, flat=True)
    for s in (-1, 1):
        # Breather slots, raked like the bow.
        a, c, d = Vector(nose), Vector((.098 * s, -.002, .168)), Vector((.086 * s, -.152, .090))
        n = (c - a).cross(d - a) * s
        n = -n if n.z < 0 else n
        for i in range(3):
            u = .40 + .17 * i
            add(k.block(.017, .066 + .010 * i, .016, .004), DARK, k.place(a + (c - a) * u * .55 + (d - a) * u * .45, n) @ rot(z=-20 * s), flat=True)
        # Ear pod with a team ring, and a swept fin.
        pod = tr(.150 * s, .010, -.030) @ rot(z=-90 * s)
        add(vm.cylinder(.060, .052, .036, 16, .008), DARK, pod)
        add(vm.torus(.043, .008, 16, 5), "team", pod @ tr(0, .037, 0), ao=False)
        add(vm.cylinder(.026, .022, .014, 10, .004), BRASS, pod @ tr(0, .032, 0))
        fin = [(.030, -.030), (.060, .018), (-.120, .050), (-.270, .062), (-.190, .012), (-.090, -.030)]
        f = tr(.172 * s, .026, -.045) @ rot(y=9 * s) @ rot(y=-90)
        add(vm.slab(fin, .020, .006, 1), SUIT, f, flat=True)
        add(vm.slab([(-.170, .010), (-.150, .055), (-.278, .066), (-.196, .006)][::-1], .027, .004, 1), PLATE, f, flat=True)
    # Stripe over the crown, gold on both sides.
    pts = [on_shell(0, a, .006) for a in range(52, 161, 12)]
    nrm = [Vector((0, p.y - C[1], p.z - C[2])) for p in pts]
    add(vm.ribbon(pts, nrm, .060, .016), DARK)
    for s in (-1, 1):
        add(vm.tube([p + Vector((.036 * s, -.001, 0)) for p in pts], .006, 5), BRASS)
    # Team light across the back of the skull.
    add(visor(148, 212, 0, 9, .010, 8, 1), "team", ao=False)

    # The rear-view mirror, on a stalk off the right ear, taped over.
    a = Vector((-.170, .030, .015))
    m = Vector((-.278, .070, .050))
    add(vm.tube([a, (-.215, .040, .030), (-.262, .060, .048)], .011, 6), METAL)
    f = tr(*m) @ rot(y=-8) @ rot(z=-6) @ vm.scl(.82, .82, .82)
    add(vm.moved(vm.loft([(-.012, .068, .046, 2.6), (.006, .068, .046, 2.6), (.030, .048, .031, 2.4)], 16, cap0=0, cap1=.35), rot(x=90)), PLATE, f)
    add(vm.moved(vm.band(-.020, -.006, .073, .051, 2.6, .012, 16), rot(x=90)), DARK, f)
    add(vm.moved(vm.loft([(-.018, .062, .040, 2.6), (-.015, .062, .040, 2.6)], 16, cap0=0, cap1=0), rot(x=90)), "rgb:C9D6E2+metal", f)
    for z in (30, -30):
        add(k.block(.128, .021, .008, .002), PAINT, f @ tr(0, 0, -.022) @ rot(z=z), flat=True, color=flat("D9CFAE"))


def build(b: vm.Build):
    hips, torso = b.bone("hips"), b.bone("torso")
    body(b, hips, torso)
    leg(b, "leg_l", 1)
    leg(b, "leg_r", -1)
    arm(b, "arm_l", "hand_l", 1)
    arm(b, "arm_r", "hand_r", -1)
    shield(b)
    drive(b)
    straps(b)
    helmet(b)
