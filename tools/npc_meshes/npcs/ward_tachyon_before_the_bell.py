"""The Before The Bell ward: she has already won. Made by Opus 5.6 (Dec 2026).

A white stopwatch with the lens in its face and a red button, a checkered flag
flying each side and a small brass bell under it.
"""

from npcs._flagwards import *

WATCH, RIM_T, REDT, BLACKT, BRASST, GHOSTT = "F6F6FA", "2E3A5E", "E8403C", "24242C", "E8B448", "8AD8F0"


def build(b):
    stand(b, WATCH, RIM_T, REDT, "drum", "striped", "rod", "boot")
    h = Head(b)
    h(disc(.138, .060, 22), RIM_T, tr(0, .000, -.030))
    h(disc(.120, .010, 22), WATCH, tr(0, .000, .030))
    h(hoop(.134, .013, 22, 5), BRASST, tr(0, 0, .030))
    for i, m in enumerate(ring(12, .100)):
        h.mark(k.bar(.007, .020 if i % 3 else .030, .006), REDT if i == 0 else BLACKT, tr(0, 0, .042) @ m, ao=False)
    h.eye(RIM_T, .066, 0, .060)
    h.cut(vm.slab([(-.006, .040), (.006, .040), (0, .112)], .008, 0, 1), REDT, tr(0, 0, .050) @ rot(z=20), ao=False)
    h(vm.cylinder(.024, .024, .040, 9), BRASST, tr(0, .136, 0))
    h(vm.cylinder(.034, .034, .024, 10, .005), REDT, tr(0, .174, 0))
    for s in (-1, 1):
        h(vm.cylinder(.016, .018, .034, 8), BRASST, rot(z=-38 * s) @ tr(0, .136, 0))
        m = tr(.090 * s, .060, -.060) @ rot(z=-22 * s)
        h(vm.cylinder(.008, .008, .240, 6), BRASST, m, ao=False)
        for i in range(4):
            for j in range(3):
                h.cut(k.bar(.028, .030, .008), BLACKT if (i + j) % 2 else WATCH, m @ tr((.020 + i * .028) * s, .220 - j * .030, .008 * math.sin(i * 1.4)), ao=False)
    for i in range(3):  # where she was a second ago
        h(hoop(.140 - i * .012, .005, 18, 4), GHOSTT, tr(-.022 - .022 * i, .004 * i, -.046 - .022 * i), ao=False)
    h(vm.lathe([(.052, -.186), (.040, -.168), (.030, -.140), (.012, -.124)], 11), BRASST, tr(0, 0, .076))
    h(ball(.012, segs=6, rings=4), RIM_T, tr(0, -.190, .076), ao=False)
    h.beacon(RIM_T, .306, 0, -.050, .110)
    h.back(-.114, 0, .070)
