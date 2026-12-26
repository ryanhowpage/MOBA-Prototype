"""Gift Run (Orbit): Summit."""

import vm
from skinkit import Skin


def build(b):
    s = Skin(b, __file__)
    s.body(drop=[*range(148, 155), 160, 161])  # the breathing mask his beard hangs over
    s.draft()
    s.light("_pack", (.05, .2, -.81), .42)
    beard = s.on("head")
    for x, y, z, r in ((0, -.40, .11, .06), (-.07, -.33, .15, .065), (.07, -.33, .15, .065), (0, -.29, .19, .07), (-.13, -.23, .13, .06), (.13, -.23, .13, .06), (-.07, -.2, .2, .062), (.07, -.2, .2, .062)):
        beard.add(vm.ellipsoid(r, r * 1.15, r * .8, 10, 7), "F7F7F4n", vm.tr(x, y, z))
    for side in (1, -1):  # mustache
        beard.add(vm.tube([(side * .005, -.085, .235), (side * .07, -.095, .23), (side * .13, -.07, .19), (side * .165, -.03, .15)], .03, 8, [.03, .034, .024, .006]), "FFFFFF")
