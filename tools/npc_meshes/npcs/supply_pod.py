"""The Supply Pod (drawn 1.4 times this size). Made by Opus 5.6 (Dec 2026).

A stubby white drop capsule: eight armored staves over a dark core with lime
light in the seams, a lit cross on four sides, and four roof doors parted along
a cross of lime light round the beacon, so it reads as a medical drop from
straight above. It stands on four sprung landing legs.

Nodes: root, Beacon (kept plain; the game pulses it), Leg0..3 (+Z is out).
"""

import math

import vm
from vm import rot, tr
from voyagers import o6kit as k

from npcs._shared import DARK, PIT, STEEL, WHITE, Kit, cross, prism, spin

GREEN, LIME = "39403C", "B9D84E"


def build(b):
    b.keep_part("Beacon")
    r = Kit(b)
    # Core, then staves with light between them. Flat sides face +Z.
    r(prism([(.10, .50), (.17, .66), (.30, .72), (1.14, .575), (1.28, .54)], 8, 0), GREEN, flat=True)
    lean = math.degrees(math.atan2(.145 * math.cos(math.pi / 8), .84))
    for i, m in enumerate(spin(8)):
        side = m @ tr(0, .715, .612) @ rot(x=-lean)
        stave = [(-.232, -.43), (.232, -.43), (.246, -.36), (.200, .36), (.186, .43), (-.186, .43), (-.200, .36), (-.246, -.36)]
        r(vm.slab(stave, .060, .012, 1), WHITE, side, flat=True)
        if i % 2 == 0:
            r.mark(cross(.330, .118, .010, 0), PIT, side @ tr(0, .02, .032), ao=False)
            r.lit(cross(.270, .082, .016, 0), "Seam", side @ tr(0, .02, .038), flat=True)
        else:
            for y in (.17, .06, -.05):
                r.mark(k.bar(.190, .034, .010), PIT, side @ tr(0, y, .032), ao=False)
            r.mark(k.bar(.240, .070, .010), LIME, side @ tr(0, -.26, .032), ao=False)
        for x in (-1, 1):
            r.bolt(side @ tr(.175 * x, -.375, .030), .016)
    for y, q in ((.265, .728), (1.140, .588)):
        r(prism([(y - .035, q + .030), (y + .035, q + .024)], 8, .010), GREEN, flat=True)
        r.lit(prism([(y - .010, q + .036), (y + .010, q + .035)], 8, 0), "Seam", flat=True)
    # The roof: a dark cone, four white doors, and the cross of light between.
    r(prism([(1.17, .560), (1.24, .530), (1.52, .230), (1.58, .200)], 8, .012), GREEN, flat=True)
    slope = math.degrees(math.atan2(.28, .30 * math.cos(math.pi / 8)))
    for m in spin(4):
        r.lit(k.block(.120, .460, .030, .006), "Seam", m @ tr(0, 1.395, .368) @ rot(x=slope - 90), flat=True)
    for m in spin(4, 45):
        door = [(-.170, -.200), (.170, -.200), (.185, -.160), (.075, .170), (-.075, .170), (-.185, -.160)]
        r(vm.slab(door, .050, .012, 1), WHITE, m @ tr(0, 1.390, .375) @ rot(x=slope - 90), flat=True)
        r.mark(k.bar(.120, .026, .010), PIT, m @ tr(0, 1.350, .420) @ rot(x=slope - 90) @ tr(0, -.02, .012), ao=False)
    r(vm.lathe([(.210, 1.560), (.215, 1.610), (.160, 1.640), (.130, 1.640)], 12), GREEN)
    r(vm.torus(.170, .018, 14, 5), STEEL, tr(0, 1.635, 0))
    # Shroud lines of the chute, cut and coiled on two sides.
    for a in (20, 200):
        r(vm.tube([rot(y=a) @ tr(0, 0, .185) @ vm.Vector((0, 1.62, 0)), rot(y=a + 14) @ vm.Vector((0, 1.50, .36)), rot(y=a + 22) @ vm.Vector((0, 1.28, .60)),
                   rot(y=a + 26) @ vm.Vector((0, 1.00, .655))], .016, 5), LIME)
    for i in range(4):
        g = Kit(b, "Leg%d" % i)
        g(k.block(.150, .150, .120, .014), GREEN, tr(0, .0, .050), flat=True)
        for s in (-1, 1):
            g(k.block(.034, .400, .060, .008), WHITE, tr(.046 * s, -.150, .150) @ rot(x=-32), flat=True)
        g(vm.tube([(0, -.060, .080), (0, -.330, .250)], .026, 7), STEEL)
        g(k.block(.200, .050, .200, .014, (.72, .72)), GREEN, tr(0, -.395, .265), flat=True)
        g(k.block(.130, .034, .110, .008), LIME, tr(0, -.362, .260), flat=True)
