"""Keystone: the field mast Truss drops at the middle of his site.
Made by Opus 5.6 (Dec 2026).

A lattice mast like the girder on his back, bolted to a plinth with four
clamped-down outriggers. Its amber core hangs in an open bay, inside a broken
ring of projector shoes. On top sits the namesake: a white and amber keystone,
wide at the top and narrow at the foot, under a low roof the game camera sees.
Team light runs round the plinth, down the mast and over the keystone.

Nodes: root (plinth, mast, core), Foot0..3 (outrigger hinges), CoreRing (spins
round the core), Cap (the keystone).
"""

import math

import vm
from vm import lerp, rot, tr
from voyagers import o6kit as k

from npcs._truss import AMBER, BRIGHT, DARK, HOSE, LAMP, PIT, STEEL, TEAL, TEAM, WHITE, arc, body, light, mark, rod, slant, stencil, tower

CORE = "part:Core"


def half(y):
    """How far the mast's corner posts stand from the middle at height y."""
    return lerp(.250, .185, (y - .40) / 2.1)


def plinth(b, r):
    body(b, tower([(.0, .56, .20), (.13, .56, .20), (.17, .52, .19)]), DARK, r, flat=True)
    body(b, tower([(.15, .50, .18), (.30, .47, .17), (.33, .43, .16)]), WHITE, r, flat=True)
    body(b, tower([(.31, .34, .11), (.41, .32, .10), (.44, .29, .09)]), STEEL, r, flat=True)
    for i in range(4):
        m = rot(y=90 * i)
        light(b, k.block(.42, .045, .03, .008), TEAM, r, local=m @ tr(0, .075, .560), flat=True)
        body(b, k.block(.40, .105, .035, .008), AMBER, r, local=m @ tr(0, .235, .492) @ rot(x=-11), flat=True)
        for j in range(5):
            mark(b, slant(.038, .092, .040), PIT, r, local=m @ tr(-.150 + .075 * j, .235, .511) @ rot(x=-11), ao=False, flat=True)


def foot(b, i):
    at = "Foot%d" % i
    f = b.bone(at)
    floor = -.270
    body(b, vm.moved(vm.cylinder(.055, .055, .170, 12), tr(-.085, 0, 0) @ rot(z=-90)), STEEL, f, at)
    body(b, k.sweep([(0, .010, .0), (0, .030, .090), (0, -.040, .185), (0, -.190, .235)], (1, 0, 0),
                    [[(-w, -t), (w, -t), (w * .75, t), (-w * .75, t)] for w, t in ((.062, .040), (.066, .040), (.058, .034), (.044, .028))]), WHITE, f, at, flat=True)
    body(b, k.block(.170, .060, .170, .014, (.70, .70)), AMBER, f, at, tr(0, floor + .031, .225), flat=True)
    body(b, rod((0, -.080, .050), (0, -.200, .190), .020, 8), BRIGHT, f, at)
    for s in (-1, 1):
        body(b, vm.cylinder(.017, .017, .055, 6), DARK, f, at, tr(.058 * s, floor + .045, .250), flat=True)
        mark(b, vm.moved(vm.cylinder(.030, .026, .012, 6), rot(z=-90 * s)), AMBER, f, at, tr(.084 * s, 0, 0), flat=True)


def mast(b, r):
    y0, y1 = .42, 2.50
    for i in range(4):
        m = rot(y=45 + 90 * i)
        d0, d1 = half(y0) * math.sqrt(2), half(y1) * math.sqrt(2)
        body(b, k.sweep([(0, y0, d0), (0, y1, d1)], (1, 0, 0), [(-.042, -.030), (.042, -.030), (.042, .010), (.018, .034), (-.018, .034), (-.042, .010)]), WHITE, r, local=m, flat=True)
        for y in (.62, .98, 2.28):
            mark(b, k.bar(.060, .034, .014), STEEL, r, local=m @ tr(0, y, half(y) * math.sqrt(2) + .035), flat=True)
        # Team light down the core bay's posts.
        light(b, k.block(.024, .52, .012, .004), TEAM, r, local=m @ tr(0, 1.60, half(1.6) * math.sqrt(2) + .036), flat=True)
    # Collars above and below the core bay, and one under the keystone.
    for y, h in ((1.14, .10), (2.06, .10), (2.48, .09)):
        w = half(y) + .045
        body(b, tower([(y - h / 2, w, .07), (y + h / 2, w - .004, .07)], .010), DARK, r, flat=True)
        for i in range(4):
            mark(b, k.bar(.17, .042, .010), AMBER, r, local=rot(y=90 * i) @ tr(0, y, w + .002), flat=True)
    # Teal lacing on the four faces, crossed below and above the bay.
    for i in range(4):
        m = rot(y=90 * i)
        for a, c in ((.46, .78), (.78, 1.09), (2.11, 2.43)):
            for s in (-1, 1):
                w0, w1 = half(a), half(c)
                z = .006 * s
                body(b, rod((-w0 * s, a, w0 + z), (w1 * s, c, w1 + z), .023, 4), TEAL, r, local=m, ao=False)
        body(b, rod((-half(.78), .78, half(.78)), (half(.78), .78, half(.78)), .015, 5), STEEL, r, local=m)
        light(b, k.block(.070, .200, .016, .005), LAMP, r, local=m @ tr(0, .78, half(.78) + .030), flat=True)
        body(b, k.bar(.100, .240, .030), DARK, r, local=m @ tr(0, .78, half(.78) + .012), flat=True)


def core(b, r):
    # Two cups hold the cell in the open bay.
    for up in (-1, 1):
        m = tr(0, 1.60, 0) @ (rot() if up < 0 else rot(x=180))
        body(b, vm.lathe([(.0, -.42), (.150, -.42), (.150, -.36), (.105, -.30), (.095, -.22), (.0, -.22)], 12, False, False), STEEL, r, local=m, flat=True)
        for j in range(3):
            body(b, k.block(.030, .150, .026, .006), AMBER, r, local=m @ rot(y=120 * j) @ tr(0, -.215, .108) @ rot(x=6), flat=True)
    light(b, vm.loft([(1.38, .075, .075, 2), (1.44, .118, .118, 2), (1.53, .142, .142, 2), (1.60, .148, .148, 2), (1.67, .142, .142, 2), (1.76, .118, .118, 2), (1.82, .075, .075, 2)], 16, cap0=0, cap1=0), CORE, r)
    for y in (1.50, 1.70):
        mark(b, vm.band(y - .010, y + .010, .145, .145, 2.0, .02, 16), PIT, r)


def fittings(b, r):
    """A control box on the front, its hose, and a ladder of rungs behind."""
    m = tr(0, .600, .262)
    body(b, k.block(.200, .200, .090, .014), WHITE, r, local=m @ tr(0, -.02, .045), flat=True)
    stencil(b, r, "", m @ tr(-.030, .030, .093), "04", .030)
    mark(b, k.bar(.150, .010, .006), PIT, r, local=m @ tr(0, -.030, .092), ao=False)
    for j, c in enumerate((TEAL, AMBER, HOSE)):
        mark(b, vm.moved(vm.cylinder(.014, .012, .014, 8), rot(x=90)), c, r, local=m @ tr(-.045 + .045 * j, -.070, .090), flat=True)
    body(b, vm.tube([(.090, .560, .300), (.170, .545, .330), (.225, .470, .360), (.235, .380, .380), (.230, .310, .390)], .022, 6), HOSE, r)


def halo(b):
    at = "CoreRing"
    h = b.bone(at)
    sec = [(-.030, -.016), (.030, -.016), (.038, .0), (.030, .016), (-.030, .016), (-.038, .0)]
    for i in range(3):
        a = 120 * i
        body(b, arc(.415, 0, a - 46, a + 46, sec, 6), WHITE, h, at, flat=True)
        body(b, k.block(.130, .150, .075, .014), AMBER, h, at, rot(y=a) @ tr(0, 0, .425), flat=True)
        body(b, k.block(.070, .090, .090, .010, (.6, .8)), DARK, h, at, rot(y=a) @ tr(0, 0, .370) @ rot(x=-90), flat=True)
        light(b, k.block(.060, .080, .012, .004), CORE, h, at, rot(y=a) @ tr(0, 0, .464), flat=True)
        for s in (-1, 1):
            body(b, k.block(.040, .100, .056, .008), DARK, h, at, rot(y=a + 44 * s) @ tr(0, 0, .415), flat=True)


def cap(b):
    at = "Cap"
    c = b.bone(at)
    body(b, tower([(-.090, .200, .06), (.010, .200, .06), (.030, .195, .06)]), STEEL, c, at, flat=True)
    # The keystone, in two courses with a dark joint, and its amber rim.
    body(b, tower([(.030, .205, .060), (.330, .400, .125)], .016), WHITE, c, at, flat=True)
    body(b, tower([(.325, .385, .12), (.350, .395, .12)], .004), DARK, c, at, flat=True)
    body(b, tower([(.350, .430, .135), (.455, .455, .140), (.475, .435, .135)], .010), AMBER, c, at, flat=True)
    lean = math.degrees(math.atan2(.195, .300))
    for i in range(4):
        m = rot(y=90 * i)
        for j in range(5):
            mark(b, slant(.040, .078, .038), PIT, c, at, m @ tr(-.170 + .085 * j, .402, .4475) @ rot(x=13), ao=False, flat=True)
        # A lit keystone let into each face.
        f = m @ tr(0, .180, .3065) @ rot(x=lean)
        body(b, k.plate([(-.095, -.135), (.095, -.135), (.170, .135), (-.170, .135)], .030, .006), DARK, c, at, f, flat=True)
        light(b, k.plate([(-.062, -.102), (.062, -.102), (.126, .102), (-.126, .102)], .020, .004), TEAM, c, at, f @ tr(0, 0, .012), flat=True)
        # Roof: a white plate per side, lifted off a dark deck, a lit seam between.
        q = m @ tr(0, .562, .235) @ rot(x=-90 + 17.5)
        body(b, k.plate([(-.235, -.135), (.235, -.135), (.085, .115), (-.085, .115)], .034, .008), WHITE, c, at, q, flat=True)
        light(b, k.block(.026, .018, .300, .005), TEAM, c, at, rot(y=45 + 90 * i) @ tr(0, .556, .300) @ rot(x=16), flat=True)
    body(b, tower([(.470, .415, .13), (.505, .390, .12), (.590, .120, .04)], .006), DARK, c, at, flat=True)
    # Beacon.
    body(b, vm.lathe([(.0, .575), (.115, .575), (.115, .605), (.085, .625), (.0, .625)], 12, False, False), STEEL, c, at, flat=True)
    light(b, vm.loft([(.62, .055, .055, 2), (.670, .055, .055, 2), (.690, .040, .040, 2)], 10, cap0=None, cap1=.4), LAMP, c, at)
    for j in range(3):
        body(b, k.bar(.016, .085, .016), DARK, c, at, rot(y=60 + 120 * j) @ tr(0, .655, .068), flat=True)


def build(b):
    r = b.bone("")
    plinth(b, r)
    for i in range(4):
        foot(b, i)
    mast(b, r)
    core(b, r)
    fittings(b, r)
    halo(b)
    cap(b)
