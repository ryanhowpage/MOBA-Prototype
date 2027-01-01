"""The Guardian Angel ward: eleven winters, then a promotion. Made by Opus 5.6 (Dec 2026).

A porcelain angel with gold trim, six white wings and a halo, holding the lens
in front of a paper-pleated gown.
"""

from npcs._flagwards import *

PORC, BLUSH, GILTU, SHADEU, PINE_U = "FBF8F4", "F4D4D0", "EBC062", "C8D2EC", "3A7A52"


def build(b):
    stand(b, PORC, PINE_U, GILTU, "leaves", "fluted", "beast", "ball")
    h = Head(b)
    pts = [(-.130, .110), (-.040, .094), (.050, .064), (.076, .036)]
    for i, m in enumerate(spin(12)):
        h.cut(k.shard([(x, y, z * q) for y, z in pts[::3] for x, q in ((-.034 * z / .11, .93), (0, 1.12), (.034 * z / .11, .93))] + [(0, -.120, .02)], 0), PORC if i % 2 else SHADEU, m, ao=False)
    h(vm.torus(.110, .009, 16, 4), GILTU, tr(0, -.124, 0))
    h(ball(.062, .064, .060, 11, 8), PORC, tr(0, .134, 0))
    h(dome(.068, .070, .068, .10, 1, 4, 11), GILTU, tr(0, .136, -.008))
    for s in (-1, 1):
        h.mark(vm.tube(bend([(.012, .134, .058), (.024, .128, .057), (.036, .134, .050)], s), .0035, 4), DARK, ao=False)
        h.mark(ball(.010, .007, .005, 6, 4), BLUSH, tr(.036 * s, .116, .048), ao=False)
        h(horn(bend(curve((.074, .046, .000), (.130, .000, .060), (.066, -.030, .108), 4), s), .024, .013, 6), PORC)
        for y, a, l in ((.060, 34, .240), (.040, 74, .230), (.010, 112, .190)):
            h.wing(PORC, s, (.034, y, -.060), 3, l, .062, a - 16, a + 18, GILTU if a == 74 else SHADEU, 20)
    h.eye(GILTU, .112, -.022, .058, .012)
    h(vm.torus(.068, .008, 18, 4), GILTU, tr(0, .238, -.006) @ rot(x=10), ao=False)
    h.beacon(GILTU, .304, 0, -.050, .190, .006)
    h.back(-.118, -.020, .070)
