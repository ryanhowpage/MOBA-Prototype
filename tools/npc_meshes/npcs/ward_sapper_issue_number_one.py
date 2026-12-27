"""The Issue Number One ward: the first panel, folded out on a stand. Made by Opus 5.6 (Dec 2026).

An open comic book with drawn panels (a wall, a crash, a skyline), the lens in
the crash itself and a round comic bomb on top.
"""

from npcs._flagwards import *

PAGE, INK, ORANGE, YOLK, PLUM, TEALC = "F4ECD8", "26222A", "E8803A", "F4CE6A", "6A4A80", "4E8A88"


def build(b):
    stand(b, PAGE, INK, ORANGE, "block", "post", "strut", "boot")
    h = Head(b)
    h.cut(k.block(.050, .270, .040, .006), INK, tr(0, .010, -.040))
    for s in (-1, 1):  # the cover, a thick stack of pages, then three panels
        m = tr(0, .010, -.020) @ rot(y=16 * s)
        h.cut(k.block(.216, .276, .016, .004), ORANGE if s < 0 else PLUM, m @ tr(.112 * s, 0, -.022))
        h.cut(k.block(.204, .258, .026, .004), PAGE, m @ tr(.108 * s, 0, 0))
        for i, (x, y, w, q, c) in enumerate(((.150, .070, .086, .096, TEALC), (.150, -.060, .086, .114, YOLK), (.062, .096, .066, .046, PLUM), (.062, -.094, .066, .050, ORANGE))):
            h.cut(k.bar(w + .010, q + .010, .006), INK, m @ tr(x * s, y, .015), ao=False)
            h.cut(k.bar(w, q, .006), c, m @ tr(x * s, y, .018), ao=False)
            if i == 0:
                for j, t in enumerate((.030, .050, .022)):
                    h.cut(k.bar(.020, t, .006), INK, m @ tr((x - .026 + j * .025) * s, y - .046 + t / 2, .022), ao=False)
            if i == 1:
                for j in range(6):
                    h.cut(disc(.010, .005, 6), ORANGE, m @ tr((x - .026 + (j % 3) * .026) * s, y - .024 + (j // 3) * .036, .020), ao=False)
    h.cut(starry(11, .132, .088, .022), INK, tr(0, 0, .044))
    h.cut(starry(11, .120, .080, .022), YOLK, tr(0, 0, .054) @ rot(z=6))
    h.eye(ORANGE, .078, 0, .058)
    h(ball(.048, segs=12, rings=8), INK, tr(0, .196, -.030))
    h.cut(vm.cylinder(.018, .018, .022, 8), ORANGE, tr(0, .236, -.030))
    h.mark(ball(.012, .016, .006, 6, 4), PAGE, tr(-.018, .212, .010), ao=False)
    h.beacon(YOLK, .300, 0, -.030, .250)
    h.back(-.076, -.020)
