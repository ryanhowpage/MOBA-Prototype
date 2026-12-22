"""Blast Wall: one panel of the barrier Truss slams up. Made by Opus 5.6
(Dec 2026).

A telescoping site barrier, the same from both sides: steel guide posts with
rack teeth, a white armor door with a hazard band and his stenciled number,
a teal truss let into the upper bay, and a crown that slides up on two rods.
Panels repeat along the wall (abilities/construct.gd) and stretch a little to
fit, so nothing here is round in plan. Team light runs along the foot.

Nodes: root (panel), Crown (the top course; every second one stands higher).
"""

import vm
from vm import rot, tr
from voyagers import o6kit as k

from npcs._truss import AMBER, BRIGHT, DARK, LAMP, PIT, STEEL, TEAL, TEAM, WHITE, body, bolt, light, mark, rod, slant, stencil

W = 1.25


def build(b):
    r, c = b.bone(""), b.bone("Crown")
    # Foot: a dark sill the width of the panel with a lit strip on each side.
    body(b, k.block(W - .01, .130, .420, .014, (1, .86)), DARK, r, local=tr(0, .065, 0), flat=True)
    # Core, and the two guide posts.
    body(b, k.block(W - .10, 1.46, .150, .010), DARK, r, local=tr(0, .85, 0), flat=True)
    for s in (-1, 1):
        body(b, k.block(.110, 1.60, .260, .014), STEEL, r, local=tr(.555 * s, .84, 0), flat=True)
        body(b, rod((.30 * s, 1.40, 0), (.30 * s, 1.62, 0), .045, 6), BRIGHT, r)
    for side in (0, 180):
        m = rot(y=side)
        light(b, k.block(W - .06, .070, .020, .005), TEAM, r, local=m @ tr(0, .066, .205) @ rot(x=-13), flat=True)
        # Lower door, hazard band, upper frame.
        body(b, k.plate(k.chamfered(.96, .56, .08), .070, .012), WHITE, r, local=m @ tr(0, .445, .105), flat=True)
        body(b, k.block(.98, .240, .080, .012), AMBER, r, local=m @ tr(0, .860, .110), flat=True)
        for j in range(5):
            mark(b, slant(.090, .200, .110), PIT, r, local=m @ tr(-.380 + .190 * j, .860, .1515), ao=False, flat=True)
        for x, y, w, h in ((0, 1.015, .98, .060), (0, 1.505, .98, .070), (-.455, 1.26, .070, .46), (.455, 1.26, .070, .46)):
            body(b, k.block(w, h, .060, .010), WHITE, r, local=m @ tr(x, y, .100), flat=True)
        for e in (-1, 1):  # crossed teal braces in the open bay
            body(b, rod((-.40 * e, 1.05, .095), (.40 * e, 1.47, .095), .026, 4), TEAL, r, local=m, ao=False)
        light(b, k.block(.120, .120, .030, .008), LAMP, r, local=m @ tr(0, 1.26, .115) @ rot(z=45), flat=True)
        # Marks: number, ribs, bolts, rack teeth on the posts.
        stencil(b, r, "", m @ tr(-.27, .500, .142), "04", .075)
        for j in range(3):
            mark(b, k.bar(.300, .028, .008), PIT, r, local=m @ tr(.220, .530 - .070 * j, .142), ao=False)
        for x, y in ((.40, .230), (-.40, .665)):
            bolt(b, r, "", m @ tr(x, y, .138), .022)
        for s in (-1, 1):
            for j in range(4):
                mark(b, k.bar(.050, .150, .020), PIT, r, local=m @ tr(.555 * s, .48 + .29 * j, .128), ao=False)
        # Prop: a short strut from the sill to the post.
        for s in (-1, 1):
            body(b, k.block(.070, .200, .070, .010, (.8, .5)), AMBER, r, local=m @ tr(.555 * s, .215, .155), flat=True)
    # Crown: a white cap over a lit rail, with amber corner blocks. The skirt
    # reaches down into the panel, so it still meets it when it stands high.
    at = "Crown"
    for s in (-1, 1):
        body(b, rod((.30 * s, -.24, 0), (.30 * s, .05, 0), .032, 6), BRIGHT, c, at)
    body(b, k.block(W - .16, .330, .110, .010), DARK, c, at, tr(0, -.135, 0), flat=True)
    body(b, k.block(W - .03, .150, .280, .020), WHITE, c, at, tr(0, .105, 0), flat=True)
    body(b, k.block(W - .20, .120, .240, .030, (.92, .55)), WHITE, c, at, tr(0, .235, 0), flat=True)
    for s in (-1, 1):
        body(b, k.block(.130, .190, .300, .018), AMBER, c, at, tr(.540 * s, .115, 0), flat=True)
    for side in (0, 180):
        m = rot(y=side)
        light(b, k.block(W - .32, .045, .020, .005), "part:Edge", c, at, m @ tr(0, .105, .141), flat=True)
        for s in (-1, 1):
            mark(b, k.bar(.040, .110, .008), PIT, c, at, m @ tr(.540 * s, .115, .150), ao=False)
    # The lit ridge the game camera sees from above.
    light(b, k.block(W - .34, .018, .120, .004), "part:Edge", c, at, tr(0, .298, 0), flat=True)
