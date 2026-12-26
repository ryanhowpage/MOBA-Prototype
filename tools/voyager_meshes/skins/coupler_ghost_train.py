"""Ghost Train (Deep Space): Coupler, a rusted black steam engine.

The boiler is his chest, with a smokebox door and one pale lamp for a face.
Behind it the cab, its windows lit and somebody in every one of them.
"""

import math

import vm
from skinkit import Skin
from skins._clockwork import FRONT, digits, rivets, spokes
from vm import Vector, lerp, rot, smoothstep, tr
from voyagers import o6kit as k

COAL, SOOT, IRON = "25262D", "15161B", "4B4E59m"
RUST, BRASS = "84401F", "C8A860m"
PALE = "8AFFD8g"
SHADE = "0E2723n"
MID, R = .55, .355  # the boiler's middle and radius


def ring(n, r, off=0.0):
    return [(math.cos(a) * r, math.sin(a) * r) for a in [2 * math.pi * (i + off) / n for i in range(n)]]


def weathered(co):
    """Black iron, rusting from the bottom and in long streaks."""
    a = math.atan2(co[2], co[0])  # built along Y: -Z of the lathe ends up on top
    streak = max(0.0, math.sin(a * 9 + 3 * math.sin(co[1] * 7)) - .55) * 1.4
    low = smoothstep(-.05, 1.0, math.sin(a))
    w = min(1.0, .62 * low + .55 * streak * (.35 + low))
    c, d = k.srgb("2A2C34"), k.srgb("7E3D1E")
    return tuple(c + (d - c) * w)


def boiler(s):
    p = s.on("torso")
    m = tr(0, MID, 0) @ FRONT
    p.add(vm.lathe([(.30, -.26), (R, -.24), (R, .56), (R - .012, .585), (.30, .60)], 32), weathered, m)
    for z in (-.12, .10, .33, .55):
        p.add(vm.band(z - .018, z + .018, R + .012, R + .012, 2.0, .02, 32), RUST if z < .5 else IRON, m)
    p.add(rivets([((x, MID + y, .592), (0, 0, 1)) for x, y in ring(18, .332)], .0125), IRON)
    p.add(vm.torus(.352, .0095, 32, 5), "team", tr(0, MID, .592) @ FRONT)
    for e in (-1, 1):
        # Handrails, and the running board they stand over.
        rail = [(.372 * e, .70, z) for z in (-.10, .15, .38, .53)]
        p.add(vm.tube(rail, .0115, 6), BRASS)
        for z in (-.08, .22, .51):
            p.add(k.bar(.045, .016, .016), BRASS, tr(.355 * e, .70, z))
    # Steam dome, whistle and the bell's yoke.
    p.add(vm.lathe([(.115, -.03), (.105, .02), (.098, .10), (.080, .145), (.045, .170), (0, .178)], 20), BRASS, tr(0, MID + R, .03))
    p.add(vm.torus(.108, .012, 20, 5), IRON, tr(0, MID + R + .015, .03))
    for e in (-1, 1):
        p.add(vm.tube([(.055 * e, MID + R - .02, .19), (.055 * e, 1.02, .19), (.045 * e, 1.065, .19)], .010, 6), IRON)
    p.add(vm.cylinder(.020, .020, .13, 8, .004), BRASS, tr(.15, MID + R - .05, -.10))
    p.add(vm.ellipsoid(.026, .020, .026, 8, 5), BRASS, tr(.15, MID + R + .10, -.10))
    # A cradle down to the ring round his waist.
    p.add(k.block(.52, .16, .62, .020), SOOT, tr(0, .185, .04), flat=True)
    for e in (-1, 1):
        p.add(k.block(.09, .11, .10, .012), RUST, tr(.20 * e, .16, .39), flat=True)
        p.add(vm.moved(vm.cylinder(.070, .070, .20, 14, .010), FRONT), IRON, tr(.20 * e, .165, .36))
        p.add(vm.moved(vm.cylinder(.078, .078, .022, 14, .005), FRONT), BRASS, tr(.20 * e, .165, .55))
    b = s.on("_bell")
    b.add(vm.tube([(-.05, 0, 0), (.05, 0, 0)], .010, 6), IRON)
    b.add(vm.lathe([(.062, -.108), (.056, -.098), (.040, -.062), (.034, -.028), (.020, -.008), (0, -.004)], 16), BRASS)
    b.add(vm.ellipsoid(.016, .018, .016, 7, 5), IRON, tr(0, -.112, 0))


def funnel(s):
    p = s.on("_funnel")
    prof = [(.128, -.03), (.118, .015), (.088, .040), (.084, .19), (.098, .235), (.178, .355), (.190, .372), (.190, .415), (.176, .428), (.160, .420), (.150, .372), (.075, .24), (0, .235)]
    a, c = k.srgb("1E1F25"), k.srgb("6A3419")
    p.add(vm.lathe(prof, 24), lambda co: tuple(a + (c - a) * smoothstep(.27, .40, co[1]) * .55))
    p.add(vm.torus(.090, .013, 20, 5), BRASS, tr(0, .205, 0))
    p.add(vm.torus(.190, .010, 24, 5), RUST, tr(0, .392, 0))
    p.add(vm.cylinder(.120, .120, .006, 16), "var:_stack_mat", tr(0, .300, 0))


def face(s):
    p = s.on("_door", like="torso")
    z = .60
    p.add(vm.lathe([(.300, -.004), (.300, .014), (.284, .024), (.18, .050), (0, .064)], 32), "33353E", tr(0, MID, z) @ FRONT)
    p.add(vm.torus(.292, .011, 28, 4), RUST, tr(0, MID, z + .014) @ FRONT)
    for y in (-.13, .13):
        p.add(k.block(.30, .036, .020, .006), IRON, tr(.17, MID + y, z + .040) @ rot(y=10), flat=True)
    for x, y in ring(8, .272, .5):
        p.add(k.block(.030, .052, .018, .005), IRON, tr(x, MID + y, z + .026) @ rot(z=math.degrees(math.atan2(y, x)) + 90), flat=True)
    # The lamp, and the number nobody bought a ticket for.
    m = tr(0, MID + .085, z + .035) @ FRONT
    lamp = s.on("_lamp", like="torso")
    lamp.add(vm.lathe([(.150, 0), (.150, .070), (.162, .078), (.162, .096), (.140, .100), (.130, .086), (.124, .040)], 26), BRASS, m)
    lamp.add(vm.lathe([(.128, .050), (.124, .082), (.090, .104), (.045, .115), (0, .118)], 22), "var:_lamp_mat", m)
    p.add(k.block(.20, .115, .018, .008), BRASS, tr(0, MID - .155, z + .058), flat=True)
    p.add(k.bar(.176, .092, .006), SOOT, tr(0, MID - .155, z + .064))
    digits(p, "13", tr(.006, MID - .155, z + .070), .034, "FFF0C8n", .008)


def passenger(p, m, size, lean=0.0):
    """A head and shoulders against the light, looking out."""
    n = 12
    head = [(math.cos(a) * .043, math.sin(a) * .052 + .035) for a in [2 * math.pi * i / n for i in range(n)]]
    body = [(-.082, -.125), (.082, -.125), (.080, -.062), (.050, -.030), (-.050, -.030), (-.080, -.062)]
    q = m @ rot(z=lean) @ vm.scl(size, size, 1)
    p.add(vm.slab(head, .010, 0), SHADE, q)
    p.add(vm.slab(body, .010, 0), SHADE, q)
    for e in (-1, 1):
        p.add(k.bar(.013, .017, .004), PALE, q @ tr(.017 * e, .040, .007))


def cab(s):
    p = s.on("_cab", like="torso")
    w, d, z, sill, top = .94, .46, -.45, .84, 1.19
    p.add(k.block(w, sill - .30, d, .016), k.fade("5B2C17", "25262D", .30 - .57, .02, 1), tr(0, (sill + .30) / 2, z), flat=True)
    p.add(k.block(w + .03, .036, d + .03, .008), RUST, tr(0, sill, z), flat=True)
    high = (top + sill) / 2
    p.add(k.bar(w - .10, top - sill, d - .10), SHADE, tr(0, high, z))
    front, left, right, rear = (s.on("_panes[%d]" % i, like="torso") for i in range(4))
    for pane, wide, at in ((front, w - .08, tr(0, high, z + .195)), (rear, w - .08, tr(0, high, z - .195) @ rot(y=180)),
                           (left, d - .08, tr(.435, high, z) @ rot(y=90)), (right, d - .08, tr(-.435, high, z) @ rot(y=-90))):
        pane.add(k.bar(wide, top - sill, .010), "var:_glow_mat", at)
    for x in (-1, 1):
        for q in (-1, 1):
            p.add(k.block(.060, top - sill + .02, .060, .008), COAL, tr((w / 2 - .03) * x, (top + sill) / 2, z + (d / 2 - .03) * q), flat=True)
        p.add(k.block(.030, top - sill, .036, .006), COAL, tr((w / 2 - .022) * x, (top + sill) / 2, z), flat=True)
    for q in (-1, 1):
        p.add(k.block(.080, top - sill, .030, .006), COAL, tr(0, (top + sill) / 2, z + (d / 2 - .022) * q), flat=True)
        for x in (-1, 1):
            p.add(k.bar(.016, top - sill, .016), COAL, tr(.225 * x + .07 * x, (top + sill) / 2, z + (d / 2 - .028) * q))
        p.add(k.bar(w - .06, .016, .016), COAL, tr(0, top - .085, z + (d / 2 - .028) * q))
    mid = sill + .145
    passenger(front, tr(-.20, mid, z + .206), 1.0, 4)
    passenger(front, tr(.20, mid - .012, z + .206), .92, -5)
    passenger(rear, tr(.17, mid, z - .206) @ rot(y=180), 1.0, 3)
    passenger(rear, tr(-.19, mid - .03, z - .206) @ rot(y=180), .80, -4)
    for e in (-1, 1):
        side = left if e > 0 else right
        passenger(side, tr(.446 * e, mid - .01, z + .095) @ rot(y=90 * e), .86, 3 * e)
        passenger(side, tr(.446 * e, mid - .02, z - .100) @ rot(y=90 * e), .80, -4 * e)
        # His team down each side, under the windows.
        p.add(k.block(.020, .040, d - .08, .006), "team", tr((w / 2 + .006) * e, .765, z), flat=True)
        p.add(rivets([((w / 2 * e, y, z + q), (e, 0, 0)) for y in (.40, .56, .69) for q in (-.17, 0, .17)], .011), IRON)
    # The arched roof, with a clerestory of light and the team line on top.
    arch = [(lerp(-.56, .56, i / 12), .085 * math.cos(lerp(-1.35, 1.35, i / 12))) for i in range(13)]
    p.add(vm.slab([(x, y - .035) for x, y in arch] + [(x, y) for x, y in arch[::-1]], d + .16, .006, 1), k.fade("1B1C22", "3A2A24", -.02, .09, 1), tr(0, top + .010, z), flat=True)
    p.add(k.block(.070, .030, d + .06, .008), "team", tr(0, top + .098, z), flat=True)
    for e in (-1, 1):
        p.add(vm.lathe([(.034, 0), (.034, .05), (.058, .058), (.050, .076), (0, .084)], 12), RUST, tr(.24 * e, top + .068, z))
    # The back: a door with its handle, a team bar and two amber tail lamps.
    q = tr(0, 0, z - d / 2) @ rot(y=180)
    p.add(k.block(.34, .42, .018, .008), "31333C", q @ tr(0, .56, .006), flat=True)
    p.add(k.block(.26, .13, .012, .006), COAL, q @ tr(0, .50, .016), flat=True)
    p.add(vm.tube([(.12, .60, .02), (.12, .60, .045), (.12, .68, .045), (.12, .68, .02)], .009, 6), BRASS, q)
    p.add(k.block(.78, .042, .022, .007), "team", q @ tr(0, .795 - .025, .012), flat=True)
    for e in (-1, 1):
        p.add(vm.moved(vm.cylinder(.052, .052, .050, 14, .006), FRONT), BRASS, q @ tr(.34 * e, .60, 0))
        p.add(vm.moved(vm.ellipsoid(.038, .018, .038, 12, 5), FRONT), "FFB04Ag", q @ tr(.34 * e, .60, .050))
        p.add(rivets([((.44 * e, y, z - d / 2), (0, 0, -1)) for y in (.38, .50, .70)], .011), IRON)


def wheels(s):
    for i, e in ((0, -1), (1, 1)):
        p = s.on("_wheels[%d]" % i)
        m = rot(z=-90 * e)
        p.add(vm.band(-.020, .026, .172, .172, 2.0, .030, 24), IRON, m)
        p.add(vm.band(-.030, -.012, .186, .186, 2.0, .030, 24), IRON, m)
        p.add(spokes(.150, 9, .022, .020), RUST, m @ rot(x=-90))
        p.add(vm.cylinder(.044, .038, .052, 12, .006), BRASS, m @ tr(0, -.012, 0))


def catcher(s):
    p = s.on("_catcher")
    a, c = k.srgb("8E4722"), k.srgb("4A2413")
    paint = lambda co: tuple(a + (c - a) * vm.smoothstep(-.02, -.30, co[1]))
    top = lambda t: Vector((t * .40, 0, .060 + .035 * (1 - abs(t))))
    low = lambda t: Vector((t * .44, -.330 + .02 * abs(t), .10 + .285 * (1 - abs(t))))
    p.add(k.block(.90, .075, .075, .010), COAL, tr(0, .005, .030), flat=True)
    p.add(k.block(.56, .030, .020, .005), "team", tr(0, .008, .072), flat=True)
    for i in range(9):
        t = (i - 4) / 4
        u, v = top(t), low(t)
        mid = u.lerp(v, .5) + Vector((0, .012, -.030))
        p.add(k.sweep([u, u.lerp(mid, .55), mid, mid.lerp(v, .5), v], (1, 0, 0), k.chamfered(.036, .030, .006)), paint, flat=True)
    p.add(k.sweep([low(-1), low(-.5), low(-.04), low(.04), low(.5), low(1)], (0, 1, 0), k.chamfered(.042, .038, .008)), IRON, flat=True)


def build(b):
    s = Skin(b, __file__)
    s.body(drop=[15, *range(18, 19), *range(29, 75)])
    boiler(s)
    funnel(s)
    face(s)
    cab(s)
    wheels(s)
    catcher(s)
