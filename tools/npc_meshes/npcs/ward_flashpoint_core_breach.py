"""The Core Breach ward: she put tape over the light. Made by Opus 5.6 (Dec 2026).

A reactor core held by three curved shields that hang clear of it, with yellow
and black stripes, one red lamp and a strip of tape.
"""

from npcs._flagwards import *

SHELL, CORE, HAZ, BLACK, RED, TAPE = "E2E8EE", "6CC8F8", "F4C030", "26282E", "E04038", "D8CDB0"


def build(b):
    stand(b, SHELL, BLACK, HAZ, "drum", "post", "twin", "pad")
    h = Head(b)
    h(ball(.092, segs=14, rings=9), CORE, ao=False)
    h(vm.lathe([(.060, -.140), (.076, -.120), (.060, -.076), (.034, -.070)], 12), BLACK)
    h(vm.lathe([(.034, .070), (.062, .080), (.070, .116), (.040, .134)], 12), SHELL)
    h.eye(BLACK, .072, 0, .060, .014)
    for i, a in enumerate((90, 180, 270)):
        for p0, p1, c in ((-46, 46, SHELL),):
            rows = []
            for j in range(5):
                p = math.radians(vm.lerp(p0, p1, j / 4))
                rows.append([(math.cos(p) * math.sin(math.radians(a + t)) * .170, math.sin(p) * .176, math.cos(p) * math.cos(math.radians(a + t)) * .170) for t in range(-34, 35, 17)])
            out, lining = k.shell(rows, .018)
            h(out, c, flat=True, ao=False)
            h(lining, BLACK, ao=False)
        for j in range(4):
            h.mark(stripe_(j), HAZ if j % 2 else BLACK, rot(y=a) @ tr(-.060 + j * .040, 0, .172), ao=False)
    h(vm.torus(.150, .008, 24, 4), CORE, rot(z=24, x=70), ao=False)
    h(vm.torus(.150, .008, 24, 4), CORE, rot(z=-24, x=70), ao=False)
    h(vm.lathe([(.034, .134), (.034, .150), (.024, .184), (.004, .194)], 10), RED)
    h.cut(k.bar(.016, .092, .004), TAPE, tr(.006, .172, .030) @ rot(x=-16, z=68), ao=False)
    h(vm.torus(.040, .008, 12, 4), BLACK, tr(0, .136, 0))
    h.beacon(BLACK, .300, -.070, -.040, .110)
    h(vm.tube([(-.020, .110, -.020), (-.070, .114, -.040)], .010, 5), BLACK)
    h.back(-.186, .080)


def stripe_(j):
    return vm.slab([(-.020, -.044), (.004, -.044), (.026, .044), (.002, .044)], .006, 0, 1)
