"""Summit's ice axe on the ground after she falls. Made by Opus 5.6 (Dec
2026). The axe from her hand, piece for piece: red shaft, taped grip, gold
collars, a toothed steel pick and an adze.

Nodes: the root only; the grip is at the origin, the pick toward +Z.
"""

import vm
from vm import rot, tr
from voyagers import o6kit as k

from npcs._gear import Kit
from npcs._summit import BLACK, GOLD, IRON, RED, STEEL


def build(b):
    g = Kit(b)
    oval = k.ring_pts(.019, .026, 8)
    g(k.sweep([(0, -.120, .006), (0, .05, .002), (0, .25, 0), (0, .45, .002), (0, .640, .010)], (1, 0, 0), oval), RED)
    wrap = []
    for i in range(5):
        y = -.092 + i * .038
        wrap += [(y, .023, .029, 2, 0, .004), (y + .019, .028, .034, 2, 0, .004)]
    g(vm.loft(wrap, 8, cap0=0, cap1=0), BLACK)
    g(vm.loft([(-.122, .030, .037, 2, 0, .006), (-.100, .026, .032, 2, 0, .006)], 10, cap0=0, cap1=0), GOLD)
    g.metal(vm.loft([(-.120, .018, .022, 2, 0, .006), (-.150, .015, .018, 2, 0, .006), (-.225, .002, .002, 2, 0, .006)], 8, cap0=0, cap1=0), STEEL)
    for y in (.300, .560):
        g(vm.loft([(y - .014, .0225, .030, 2, 0, .003), (y + .014, .0225, .030, 2, 0, .003)], 10, cap0=0, cap1=0), GOLD)
    side = tr(0, .660, 0) @ rot(y=-90)
    g.metal(k.block(.052, .092, .078, .010), IRON, tr(0, .660, .008), flat=True)
    top = [(.030, .034), (.090, .032), (.155, .012), (.215, -.026), (.262, -.078), (.292, -.140)]
    low = [(.268, -.108), (.246, -.092), (.244, -.076), (.220, -.072), (.216, -.056), (.190, -.054), (.184, -.040), (.156, -.040), (.148, -.028), (.100, -.026), (.030, -.030)]
    g.metal(vm.slab((top + low)[::-1], .030, .005, 1), STEEL, side, flat=True)
    adze = [(-.030, .028), (-.030, -.026), (-.095, -.020), (-.170, -.052), (-.182, -.036), (-.110, .022)]
    g.metal(vm.slab(adze, .092, .006, 1), STEEL, side, flat=True)
    g(vm.tube([(-.002, .235, .028), (-.030, .18, .050), (-.036, .10, .052), (-.024, .03, .046)], .0085, 5), GOLD)
