"""The Delta's Reactor: an ancient star held in three arms. Made by Opus 5.6
(Dec 2026).

A stepped hex plinth with grilles and coolant pipes carries three jointed
containment arms that bow out round the core and close on an open crown, so
the light shows from the game camera above as well as from the side. An
injector hangs from the crown and a dish faces it from the plinth; two loose
rings circle the core. Every arm has a lit seam inside and out, and feeds a
lit conduit that crosses the deck to the capture ring. The deck is plated in
sectors with striped corners, flat enough to fight on. Same height, plinth
and deck size as before.

Nodes: Deck, Core, Fin0..2 (arms, hinged at the plinth), Cap (crown),
Injector, CageA, CageB (rings round the core).
"""

import math

import bmesh
import vm
from vm import Vector, rot, tr
from voyagers import o6kit as k

from npcs._o6 import flat_tone
from npcs._objective import ALLOY, ALONG_X, ALONG_Z, BRASS, FLAT, beam, deck, facets, few_surfaces, hexagon, rect, rod, sector, spin

CORE = "part:Core"
STEEL = flat_tone("6C7482", ALLOY)
PALE = flat_tone("8C95A7", ALLOY)
# Deck sides that carry a conduit, in the order of the arms.
SIDES = (1, 5, 3)


def star(r, tall):
    """A cut ball: an icosphere's flat faces, a little taller than wide."""
    bm = bmesh.new()
    bmesh.ops.create_icosphere(bm, subdivisions=2, radius=1.0)
    for v in bm.verts:
        v.co = Vector((v.co.x * r, v.co.z * r * tall, v.co.y * r))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    return bm


def conduit(b, side):
    """A lit pipe in a clamped trench from the plinth to the ring."""
    d, m = b.bone("Deck"), sector(side)
    lit = "part:Light0"

    def add(bm, role, local, **kw):
        b.add(bm, role, d, at="Deck", local=m @ local, **kw)
    add(k.block(.13, .045, 4.05, .01), lit, tr(0, .052, 3.42), ao=False, flat=True)
    for s in (-1, 1):
        add(k.block(.07, .05, 4.1, .012), "trim", tr(s * .15, .038, 3.42), flat=True)
    for j in range(5):
        add(k.block(.44, .055, .14, .014, (.86, .8)), "paint", tr(0, .06, 1.75 + .82 * j), color=STEEL, flat=True)
    # The shoe where it meets the ring.
    add(k.plate([(-.52, 5.16), (.52, 5.16), (.40, 5.62), (.22, 5.76), (-.22, 5.76), (-.40, 5.62)], .055, .014), "paint", tr(0, .034, 0) @ FLAT, color=STEEL, flat=True)
    for s in (-1, 1):
        add(k.bar(.05, .02, .34), lit, tr(s * .27, .066, 5.44) @ rot(0, s * -10, 0), ao=False)


def plinth(b):
    n = b.bone("")

    def add(bm, role, local=None, **kw):
        b.add(bm, role, n, local=local, **kw)
    add(vm.slab(hexagon(1.50), .16, .03, 1), "trim", tr(0, .10, 0) @ FLAT, flat=True)
    add(k.shard([(x, .16, z) for x, z in hexagon(1.40)] + [(x, .30, z) for x, z in hexagon(1.36)] + [(x, .52, z) for x, z in hexagon(1.12)], .025), "paint", flat=True)
    add(vm.slab(hexagon(1.08), .12, .025, 1), "trim", tr(0, .56, 0) @ FLAT, flat=True)
    add(vm.slab(hexagon(.94), .08, .02, 1), "paint", tr(0, .65, 0) @ FLAT, flat=True)
    # The dish under the core.
    add(spin([(.60, .66), (.62, .72), (.56, .80), (.50, .80), (.36, .72), (.30, .72)], 24), "trim")
    add(spin([(.40, .745), (.42, .755), (.30, .765)], 18, False, True), CORE, ao=False)
    for a in range(6):
        add(k.block(.09, .13, .16, .018, (.8, .6)), BRASS, rot(0, 60 * a, 0) @ tr(0, .74, .60), flat=True)
    for i in range(6):
        m = sector(i)
        arm = i in SIDES
        # Corner posts.
        c = rot(0, 60 * i, 0)
        add(k.shard([(x * .13, y, z) for x in (-1, 1) for y, z in ((.12, 1.20), (.12, 1.50), (.26, 1.47), (.58, 1.12), (.58, .98))], .015), "paint", c, color=STEEL, flat=True)
        add(rod(.045, .035, .03, 6, .006), BRASS, c @ tr(0, .57, 1.05))
        if arm:
            # Hinge blocks and the ram's foot.
            for s in (-1, 1):
                add(k.plate([(-.16, 0), (.18, 0), (.10, .26), (-.06, .26)], .09, .018), "paint", m @ tr(s * .36, .50, .95) @ rot(0, -90, 0), color=PALE, flat=True)
            add(k.block(.34, .12, .16, .02), "trim", m @ tr(0, .27, 1.20), flat=True)
            continue
        # A sloped grille with a lit slit, and a coolant pipe either side.
        face = m @ tr(0, .405, 1.09) @ rot(-43, 0, 0)
        add(k.plate(k.chamfered(.66, .28, .05), .05, .012), "trim", face, flat=True)
        for j in range(3):
            add(k.bar(.56, .022, .06), "paint", face @ tr(0, -.085 + .055 * j, .02) @ rot(30, 0, 0), color=STEEL)
        add(k.block(.50, .045, .04, .01), "part:Light0", face @ tr(0, .088, .025), ao=False, flat=True)
        for s in (-1, 1):
            add(vm.tube([(s * .46, .10, 1.36), (s * .46, .30, 1.34), (s * .45, .52, 1.12), (s * .42, .66, .92), (s * .38, .70, .76)], .042, 7), BRASS, m)
            for y, z in ((.30, 1.33), (.60, 1.01)):
                add(k.block(.13, .06, .13, .012), "trim", m @ tr(s * .455, y, z) @ rot(-40, 0, 0), flat=True)


def arm(b, i):
    """One containment arm, +X outward from its hinge."""
    name, lit = "Fin%d" % i, "part:Light%d" % i
    f = b.bone(name)

    def add(bm, role, local=None, **kw):
        b.add(bm, role, f, at=name, local=local, **kw)
    z = (0, 0, 1)
    curve = [(-.02, .02, 0), (.14, .34, 0), (.23, .78, 0), (.23, 1.22, 0), (.15, 1.66, 0), (-.02, 2.04, 0), (-.13, 2.20, 0)]
    # Hinge, dark spine, then two armor shells split by a lit seam.
    add(rod(.13, .13, .62, 14, .02), "trim", tr(0, 0, -.31) @ ALONG_Z)
    for s in (-1, 1):
        add(rod(.07, .055, .05, 8), BRASS, tr(0, 0, s * .31) @ rot(90 * s, 0, 0))
    add(k.sweep(curve, z, [rect(w, .07) for w in (.15, .19, .21, .21, .19, .16, .14)]), "trim", flat=True)
    lower = [(.05, .16, 0), (.18, .40, 0), (.275, .76, 0), (.29, 1.04, 0)]
    upper = [(.29, 1.12, 0), (.265, 1.36, 0), (.20, 1.62, 0), (.06, 1.94, 0), (-.03, 2.08, 0)]
    for s in (-1, 1):
        for pts, w0, w1 in ((lower, (.055, .115, .135, .12), None), (upper, (.12, .135, .125, .09, .05), None)):
            secs = [[(s * .045, -.07), (s * (.045 + 2 * w), -.045), (s * (.045 + 2 * w), .045), (s * .045, .07)] for w in w0]
            if s < 0:
                secs = [q[::-1] for q in secs]
            add(k.bevel(k.sweep(pts, z, secs), .016), "paint", color=PALE if pts is upper else None, flat=True)
    # The seam outside, the strip that faces the core inside.
    add(k.sweep([(.10, .28, 0), (.215, .52, 0), (.29, .80, 0), (.30, 1.10, 0), (.275, 1.36, 0), (.205, 1.64, 0), (.07, 1.95, 0)], z, rect(.028, .052)), lit, ao=False, flat=True)
    add(k.sweep([(.01, .30, 0), (.13, .70, 0), (.155, 1.0, 0), (.13, 1.32, 0), (.04, 1.70, 0)], z, rect(.05, .035)), lit, ao=False, flat=True)
    # Joint cuff between the shells, side rails, the ram at its foot.
    add(k.block(.16, .11, .68, .025), "trim", tr(.25, 1.08, 0), flat=True)
    for s in (-1, 1):
        add(k.block(.10, .15, .06, .015), BRASS, tr(.27, 1.08, s * .345), flat=True)
        add(vm.tube([(.13, .44, s * .225), (.20, .78, s * .245), (.20, 1.24, s * .245), (.13, 1.62, s * .225)], .022, 5), "trim")
    add(vm.tube([(.36, -.28, 0), (.30, .16, 0)], .06, 8), "paint", color=STEEL)
    add(vm.tube([(.31, .12, 0), (.265, .50, 0)], .034, 8), BRASS)
    # The hand that grips the crown.
    add(k.block(.24, .16, .44, .03, (.85, .85)), "trim", tr(-.10, 2.22, 0), flat=True)


def crown(b):
    n, j = b.bone("Cap"), b.bone("Injector")

    def add(bm, role, local=None, **kw):
        b.add(bm, role, n, at="Cap", local=local, **kw)
    # An open hex ring: six beams, armored corners, brass pins.
    add(spin([(1.02, -.10), (1.08, -.05), (1.02, .06), (.86, .10), (.76, .04), (.78, -.08), (1.02, -.10)], 6), "trim", flat=True)
    for i in range(6):
        m = sector(i)
        add(k.shard([(x * f, y, z) for x in (-1, 1) for f, y, z in ((.40, .02, .955), (.36, .13, .86), (.34, .13, .74), (.36, .03, .70), (.40, -.07, .955))], .014), "paint", m,
            color=PALE, flat=True)
        c = rot(0, 60 * i, 0)
        add(k.shard([(x * .10, y, z) for x in (-1, 1) for y, z in ((-.11, .92), (-.09, 1.14), (.05, 1.12), (.17, .96), (.17, .84), (.05, .76))], .014), "paint", c, color=STEEL, flat=True)
        if i in SIDES:
            # A lit slot and a blunt horn over each arm.
            add(k.bar(.44, .02, .05), CORE, m @ tr(0, .135, .80), ao=False)
            add(beam([(0, .02, .92), (0, .20, .95), (0, .36, .88)], (1, 0, 0), [rect(.14, .065), rect(.11, .055), rect(.05, .025)], .01), "paint", m, color=PALE, flat=True)
        else:
            # Spokes to the injector's hub.
            add(beam([(0, .02, .80), (0, .12, .52), (0, .10, .20)], (1, 0, 0), [rect(.07, .045), rect(.05, .04), rect(.06, .05)], .01), "trim", m, flat=True)
            add(vm.tube([(.075, .07, .74), (.075, .175, .50), (.05, .16, .22)], .018, 5), BRASS, m)
    add(spin([(.20, -.02), (.24, .02), (.24, .17), (.19, .22), (.15, .22), (.13, .19)], 14), "trim")
    add(rod(.135, .11, .05, 14, .012), CORE, tr(0, .185, 0), ao=False)

    def rodp(bm, role, local=None, **kw):
        b.add(bm, role, j, at="Injector", local=local, **kw)
    rodp(spin([(.13, .0), (.15, -.03), (.15, -.14), (.10, -.18), (.08, -.32), (.05, -.36)], 12), "paint", color=STEEL)
    for y in (-.20, -.26):
        rodp(vm.torus(.10, .018, 14, 5), BRASS, tr(0, y, 0))
    rodp(spin([(.055, -.35), (.045, -.40), (.008, -.52)], 8), CORE, ao=False)


def ring(b, name, r, tilt, marks):
    """A thin broken ring with lit studs."""
    n = b.bone(name)
    m = rot(tilt[0], 0, tilt[1])
    for i in range(marks):
        half = 180.0 / marks - 11
        pts = [(r * math.sin(a), 0, r * math.cos(a)) for a in [math.radians(360 * i / marks - half + 2 * half * j / 7) for j in range(8)]]
        b.add(k.sweep(pts, (0, 1, 0), [rect(w, .02) for w in (.018, .038, .045, .048, .048, .045, .038, .018)]), "trim", n, at=name, local=m, flat=True)
        a = 360 * (i + .5) / marks
        b.add(k.block(.10, .085, .07, .014), BRASS, n, at=name, local=m @ rot(0, a, 0) @ tr(0, 0, r), flat=True)
        b.add(k.bar(.05, .04, .08), CORE, n, at=name, local=m @ rot(0, a, 0) @ tr(0, 0, r), ao=False)


def build(b):
    few_surfaces(b, ("Injector", "Cage"))
    deck(b, 6.0, [(1.36, 2.62), (2.68, 3.94), (4.0, 5.14)], SIDES)
    for i, side in enumerate(SIDES):
        conduit(b, side)
        arm(b, i)
    plinth(b)
    crown(b)
    bright, dim = facets(star(.44, 1.18), lambda n, c: math.sin(c.x * 31 + c.y * 17 + c.z * 23) > -.35)
    c = b.bone("Core")
    b.add(bright, CORE, c, at="Core", ao=False, flat=True)
    b.add(dim, "part:Light0", c, at="Core", ao=False, flat=True)
    ring(b, "CageA", .635, (18, 12), 3)
    ring(b, "CageB", .555, (74, -20), 4)
