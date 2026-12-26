"""Summit's landing beacon, planted where Peak Drop lifts off. Made by Opus
5.6 (Dec 2026).

The caged lamp and the survey pennant from the side of her pack, on a steel
pole with three legs folded out, a crampon spike on each, a red loop of rope
tied at the hub and the team's light under the lamp and on the hub.

Nodes: the root only.
"""

import vm
from vm import rot, tr
from voyagers import o6kit as k

from npcs._gear import Kit, bent, coil, spin, twist
from npcs._summit import BLACK, GOLD, IRON, RED, STEEL, lamp, pennant


def build(b):
    g = Kit(b)
    g.metal(vm.cylinder(.020, .017, .640, 8), STEEL, tr(0, .080, 0))
    # Legs: a slate strut, a gold knee and a spike in the ground.
    for m in spin(3, 20):
        g.metal(k.sweep([(0, .300, .030), (0, .180, .120), (0, .050, .218)], (1, 0, 0), k.chamfered(.032, .022, .006)), IRON, m, flat=True)
        g(k.block(.044, .040, .036, .006), GOLD, m @ tr(0, .180, .120) @ rot(x=40), flat=True)
        g.metal(vm.lathe([(.024, .060), (.028, .036), (.004, -.010)], 7), STEEL, m @ tr(0, 0, .222))
        g.metal(vm.cylinder(.008, .008, .100, 5), STEEL, m @ tr(0, .230, .015) @ rot(x=60))
    g(vm.lathe([(.030, .268), (.046, .280), (.046, .330), (.030, .344)], 12), GOLD)
    g.lit(vm.band(.296, .314, .052, .052, 2, .010, 12), "Team")
    # Rope tied off under the grip, with a loose end.
    g(coil(.036, .034, lambda u: .372 + .060 * u, 3, .0125, per=10, segs=5), twist("D0402F", "8E2219", 40))
    g(bent([(.034, .380, .010), (.070, .340, .030), (.074, .260, .020), (.090, .200, .034)], .011, 5), RED)
    g(vm.band(.470, .560, .025, .025, 2, .010, 10), BLACK)
    lamp(g, tr(0, .700, 0))
    # The pennant on its mast.
    g.metal(vm.cylinder(.0085, .0065, .190, 6), STEEL, tr(0, .940, 0))
    g(vm.ellipsoid(.016, .016, .016, 8, 6), GOLD, tr(0, 1.135, 0))
    out, back = k.shell([[pennant(i / 8, t) for t in (0, .29, .33, .67, .71, 1)] for i in range(9)], .008)
    a, c = tuple(k.srgb("F3E6C8")), tuple(k.srgb(RED))

    def stripe(co):
        u = min(1.0, max(0.0, -co.z / .262))
        return a if abs(co.y + .020 * u) < .38 * vm.lerp(.070, .012, u) else c
    g(vm.merge(out, back), stripe, tr(0, 1.050, -.004))
