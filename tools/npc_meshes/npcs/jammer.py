"""Jammer: a field jamming station, bolted down in a hurry. Made by Opus 5.6
(Dec 2026).

A hex pad clamped to the floor, an armored generator with lit vents on all
four sides behind raised armor flaps, three whip antennas, and a lattice mast. At
its head a listening dish turns inside a big tuning fork whose two electrodes
hold the magenta jamming core. Same footprint and height as before (1.35 m
pad, dish at 3.4 m, core at 3.95 m).

Nodes: Body (static), the three antenna pivots, Dish (turns; droops when the
station is captured, on the ball joint at its center), Feed (the dish's horn),
ForkL and ForkR (the fork's tines, hinged at the mast head), Flap0 to Flap3
(the
vent armor, open; hinged at its top edge). Kept as they are: the core and
its halo, which the station flickers and fades.
"""

import math

import vm
from vm import lerp, rot, tr
from voyagers import o6kit as k

from npcs._o6 import STRUCTURE, dark_trim, flat_tone, stripes

SEAM = "part:0/2"      # team light round the pad
RIM = "part:0/23/0/1"  # team light round the dish
CORE = "part:0/24"     # the jamming core's magenta
TILT = "0/23/0"
STEEL = flat_tone("7C8494", STRUCTURE)
DARK = flat_tone("454B58", STRUCTURE)
OCHRE = flat_tone("B08C4E", STRUCTURE)
CERAMIC = flat_tone("8A5B45", STRUCTURE)
LIE = rot(90, 0, 0)


def hexagon(r):
    return [(r * math.cos(math.radians(60 * i)), r * math.sin(math.radians(60 * i))) for i in range(6)]


def ribs(r, h, n, core=.55, segs=10):
    """A ribbed ceramic insulator along +Y from 0 to h."""
    p = []
    for i in range(n):
        y = h * i / n
        p += [(r * core, y), (r, y + h * .35 / n), (r, y + h * .6 / n)]
    return vm.lathe(p + [(r * core, h)], segs)


def pad(b, body):
    b.add(vm.slab(hexagon(1.35), .15, .03, 1), "trim", body, local=tr(0, .09, 0) @ LIE, flat=True)
    b.add(vm.slab(hexagon(1.27), .16, .03, 1), "paint", body, local=tr(0, .225, 0) @ LIE, ao=False, flat=True)
    b.add(vm.slab(hexagon(.98), .20, .03, 1), "paint", body, local=tr(0, .39, 0) @ LIE, flat=True)
    for i in range(6):
        # Team light set into the deck, where the match camera sees it.
        m = rot(0, 60 * i, 0)
        b.add(k.block(.86, .05, .075, .012), SEAM, body, local=m @ tr(0, .312, .955), ao=False, flat=True)
        b.add(k.block(.50, .05, .04, .01), SEAM, body, local=m @ tr(0, .10, 1.165), ao=False, flat=True)
        # A floor clamp on every corner.
        c = rot(0, 60 * i + 30, 0)
        b.add(k.block(.34, .10, .38, .02), "trim", body, local=c @ tr(0, .33, 1.11), flat=True)
        b.add(k.block(.28, .16, .32, .03, (.8, .7)), "paint", body, local=c @ tr(0, .41, 1.11), flat=True)
        b.add(vm.cylinder(.07, .07, .07, 6, .012), "paint", body, local=c @ tr(0, .48, 1.11), color=OCHRE, flat=True)
    b.add(k.block(.62, .04, .11, .008), "paint", body, local=tr(0, .309, 1.045), color=stripes("B08C4E", "3A3E48", STRUCTURE, 1.0, .14), flat=True)


def housing(b, body):
    b.add(k.block(1.12, .94, 1.12, .05), "trim", body, local=tr(0, .93, 0), flat=True)
    for i in range(4):
        m = rot(0, 90 * i, 0)
        # Sill, lintel and jambs round the vents.
        b.add(k.block(.98, .20, .14, .03), "paint", body, local=m @ tr(0, .575, .565), flat=True)
        b.add(k.block(.98, .17, .14, .03), "paint", body, local=m @ tr(0, 1.295, .565), flat=True)
        for s in (-1, 1):
            b.add(k.block(.13, .56, .12, .025), "paint", body, local=m @ tr(s * .425, .935, .56), flat=True)
            b.add(vm.cylinder(.03, .028, .03, 6), "trim", body, local=m @ tr(s * .40, .575, .63) @ LIE)
        for j in range(3):
            y = .75 + .16 * j
            b.add(k.block(.68, .085, .05, .012), "part:0/%d" % (5 + j), body, local=m @ tr(0, y, .575), ao=False, flat=True)
        for j in range(2):
            b.add(k.block(.72, .04, .075, .01), "trim", body, local=m @ tr(0, .83 + .16 * j, .605) @ rot(12, 0, 0), flat=True)
        # The armor flap, standing open; shut, it hangs over the vents.
        f = "Flap%d" % i
        hinge = b.bone(f)
        o = [(-.40, .02), (.40, .02), (.40, .30), (.28, .42), (-.28, .42), (-.40, .30)]
        lid = rot(28, 0, 0)
        b.add(k.plate(o, .06, .015), "paint", hinge, at=f, local=lid, ao=False, flat=True)
        b.add(k.block(.50, .07, .03, .01), "paint", hinge, at=f, local=lid @ tr(0, .30, .035), color=stripes("B08C4E", "3A3E48", STRUCTURE, 1.0, .125), ao=False, flat=True)
        b.add(k.block(.44, .11, .03, .01), "paint", hinge, at=f, local=lid @ tr(0, .16, .032), color=DARK, flat=True)
        b.add(vm.cylinder(.03, .03, .76, 6), "paint", hinge, at=f, local=tr(.38, 0, 0) @ rot(0, 0, 90), color=DARK)
        # Corner posts with a lifting eye.
        c = rot(0, 45 + 90 * i, 0)
        b.add(k.block(.30, .96, .16, .035, (.86, 1)), "paint", body, local=c @ tr(0, .97, .755), flat=True)
        b.add(k.block(.20, .10, .18, .02), "paint", body, local=c @ tr(0, .60, .775), color=OCHRE, flat=True)
        b.add(k.block(.24, .09, .20, .02), "trim", body, local=c @ tr(0, 1.47, .745), flat=True)
    # The roof: a stepped cowl, and two hoses down to the pad.
    b.add(k.block(1.10, .16, 1.10, .035, (.86, .86)), "paint", body, local=tr(0, 1.48, 0), flat=True)
    b.add(k.block(.72, .16, .72, .035, (.72, .72)), "trim", body, local=tr(0, 1.63, 0), flat=True)
    # Two hoses from the back sill to the pad, under the shut flap.
    for x, c in ((.20, OCHRE), (-.20, DARK)):
        b.add(vm.cylinder(.075, .075, .06, 8, .01), "trim", body, local=tr(x, .60, -.62) @ rot(-90, 0, 0))
        b.add(vm.tube([(x, .60, -.60), (x, .61, -.74), (x, .54, -.83), (x, .40, -.87), (x, .30, -.88)], .048, 7), "paint", body, color=c)


def whips(b):
    """Three antennas: insulator, rod, loading coil and a lit tip."""
    for i in (17, 18, 19):
        p = "0/%d" % i
        n = b.bone(p)
        b.add(vm.moved(ribs(.085, .22, 3), tr(0, .02, 0)), "paint", n, at=p, color=CERAMIC)
        b.add(vm.cylinder(.034, .018, .66, 6), "paint", n, at=p, local=tr(0, .22, 0), color=STEEL)
        b.add(ribs(.062, .16, 4, .75, 8), "paint", n, at=p, local=tr(0, .46, 0), color=DARK)
        b.add(vm.ellipsoid(.068, .085, .068, 8, 6), "part:%s/1" % p, n, at=p + "/1", ao=False)


def mast(b, body):
    lo, hi, y0, y1 = .20, .125, 1.68, 2.70
    q = [(-1, -1), (1, -1), (1, 1), (-1, 1)]

    def leg(i, t):
        w = lerp(lo, hi, t)
        return (q[i % 4][0] * w, lerp(y0, y1, t), q[i % 4][1] * w)
    for i in range(4):
        b.add(vm.tube([leg(i, 0), leg(i, 1)], .038, 6), "paint", body)
        for j in range(2):
            up = (i + j) % 2
            b.add(vm.tube([leg(i + up, j / 2), leg(i + 1 - up, (j + 1) / 2)], .022, 5), "paint", body, color=STEEL)
    # The head: a drum with the fork's hinge ears, and the post under the dish.
    b.add(vm.lathe([(.15, 2.64), (.23, 2.69), (.23, 2.80), (.17, 2.86), (.09, 2.88)], 16), "trim", body)
    for s in (-1, 1):
        for t in (-1, 1):
            b.add(k.block(.13, .16, .05, .012), "trim", body, local=tr(s * .22, 2.78, t * .115), flat=True)
    b.add(vm.lathe([(.075, 2.86), (.055, 2.92), (.055, 3.26), (.085, 3.31)], 10), "paint", body, color=STEEL)
    b.add(vm.ellipsoid(.10, .10, .10, 12, 8), "trim", body, local=tr(0, 3.40, 0))


def fork(b, name, s):
    n = b.bone(name)
    # Points from the hinge at (.2, 2.78): out under the dish and straight up.
    pts = [(s * x, y, 0) for x, y in ((.0, .0), (.26, .02), (.46, .14), (.555, .36), (.565, .75), (.545, 1.15), (.50, 1.52))]
    secs = [k.chamfered(2 * w, 2 * d, .02) for w, d in ((.075, .055), (.085, .06), (.10, .065), (.105, .06), (.095, .052), (.085, .046), (.045, .03))]
    b.add(k.bevel(k.sweep(pts, (0, 0, 1), secs), .008), "paint", n, at=name, flat=True)
    b.add(vm.cylinder(.075, .075, .20, 10, .012), "paint", n, at=name, local=tr(0, 0, -.10) @ rot(90, 0, 0), color=DARK, flat=True)
    b.add(k.block(.17, .12, .25, .02), "paint", n, at=name, local=tr(s * .565, .62, 0), color=OCHRE, flat=True)
    # The electrode: insulator, collar and a lit cup facing the core.
    e = tr(s * .52, 1.17, 0) @ rot(0, 0, s * 90)
    b.add(k.block(.17, .20, .20, .025), "paint", n, at=name, local=tr(s * .535, 1.17, 0), color=DARK, flat=True)
    b.add(ribs(.085, .17, 3), "paint", n, at=name, local=e @ tr(0, .04, 0), color=CERAMIC)
    b.add(vm.lathe([(.05, .20), (.10, .22), (.11, .25), (.06, .25)], 10), CORE, n, at=name, local=e, ao=False)
    b.add(vm.tube([(s * .60, .40, .055), (s * .61, .75, .05), (s * .59, 1.08, .045)], .016, 5), CORE, n, at=name, ao=False)
    b.add(vm.tube([(s * .60, .40, -.055), (s * .61, .75, -.05), (s * .59, 1.08, -.045)], .016, 5), CORE, n, at=name, ao=False)


def dish(b):
    n = b.bone("Dish")
    c = tr(0, -.04, 0) @ LIE  # a lathe's +Y becomes the way the dish looks
    # One closed bowl, back and front, with eight ribs behind it.
    out = [(.05, .05), (.20, .065), (.34, .11), (.45, .175), (.505, .235)]
    inn = [(.48, .235), (.42, .185), (.31, .13), (.18, .095), (.04, .085)]
    b.add(vm.lathe(out + inn, 24), "paint", n, at=TILT, local=c)
    for i in range(6):
        a = tr(0, -.04, 0) @ rot(0, 0, 60 * i)
        b.add(k.sweep([(0, .09, .035), (0, .24, .055), (0, .40, .12), (0, .49, .20)], (1, 0, 0), [[(-.014, -w), (.014, -w), (.014, w), (-.014, w)] for w in (.035, .035, .026, .014)]), "paint", n, at=TILT, local=a, color=STEEL, flat=True)
    b.add(vm.torus(.505, .032, 24, 6), RIM, n, at=TILT, local=c @ tr(0, .235, 0), ao=False)
    b.add(vm.lathe([(.12, -.03), (.13, .02), (.10, .07)], 12), "paint", n, at=TILT, local=LIE, color=DARK)
    # The horn on its stalk; it slides on its own node.
    f = b.bone("Feed")
    z = -.05  # Feed sits .05 out along the dish's axis
    up = tr(0, .08, z)
    b.add(vm.lathe([(.075, .07), (.045, .12), (.026, .22), (.026, .46)], 10), "paint", f, at="Feed", local=up @ LIE, color=DARK)
    b.add(vm.lathe([(.05, .42), (.10, .46), (.10, .50), (.05, .57)], 12), "paint", f, at="Feed", local=up @ LIE, color=OCHRE)


def build(b):
    dark_trim(b, "4E5564", "98A0AE")
    body = b.bone("Body")
    pad(b, body)
    housing(b, body)
    whips(b)
    mast(b, body)
    fork(b, "ForkL", 1)
    fork(b, "ForkR", -1)
    dish(b)
    b.keep_part("0/24")  # the core
    b.keep_part("0/25")  # its halo
