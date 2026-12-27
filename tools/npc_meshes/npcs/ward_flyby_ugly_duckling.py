"""The Ugly Duckling ward: a swan that keeps one eye on the pond. Made by Opus 5.6 (Dec 2026).

White wings with gold quills stand open round the lens, a swan's neck bends over
them, and one small gray duckling looks out from under the left wing.
"""

from npcs._flagwards import *

SNOWF, SHADEF, GILT, GRAYF, BILL, INKF = "F6F2F6", "B8B0C8", "E4B658", "A09490", "D88A48", "2C2632"


def build(b):
    stand(b, SNOWF, GRAYF, GILT, "leaves", "post", "beast", "claw")
    h = Head(b)
    h(vm.ellipsoid(.112, .096, .104, 14, 9), SNOWF, tr(0, -.020, -.010))
    for s in (-1, 1):
        h.wing(SNOWF, s, (.080, -.030, -.030), 6, .220, .060, 14, 104, GILT, 22, .012)
        h.wing(SHADEF, s, (.074, -.030, -.004), 4, .124, .048, 24, 100, None, 22, .012)
    h(vm.tube([(.000, .050, -.040), (.030, .110, -.070), (.026, .176, -.070), (-.004, .226, -.044), (-.016, .240, .004)], .026, 9, radii=[.040, .030, .024, .022, .026]), SNOWF)
    h(ball(.032, .029, .038, 10, 7), SNOWF, tr(-.018, .238, .022))
    h.cut(vm.moved(vm.cylinder(.017, .006, .050, 6), rot(x=90)), BILL, tr(-.022, .230, .050), ao=False)
    h(ball(.018, .012, .012, 6, 4), INKF, tr(-.020, .242, .050), ao=False)
    for s in (-1, 1):
        h(ball(.006, segs=5, rings=4), INKF, tr(-.018 + .028 * s, .246, .036), ao=False)
    for i in range(5):
        h.cut(vm.cylinder(.006, .001, .024 if i % 2 else .034, 4), GILT, tr(-.018, .258, .014) @ rot(y=72 * i) @ tr(0, 0, .016), ao=False)
    d = tr(-.128, -.112, .058)
    h(ball(.040, .034, .044, 9, 6), GRAYF, d, ao=False)
    h(ball(.026, segs=8, rings=6), GRAYF, d @ tr(.006, .042, .020), ao=False)
    h.cut(k.block(.018, .008, .026, .002), BILL, d @ tr(.008, .038, .050), ao=False)
    for s in (-1, 1):
        h(ball(.005, segs=5, rings=3), INKF, d @ tr(.006 + .017 * s, .050, .036), ao=False)
    h.eye(GILT, .084, -.010, .062)
    h.beacon(GILT, .306, -.016, .004, .266)
    h.back(-.126, -.030)
