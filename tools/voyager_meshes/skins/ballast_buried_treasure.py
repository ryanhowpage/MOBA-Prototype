"""Buried Treasure (Dock): Ballast."""

import math

import vm
from skinkit import Skin, shape
from vm import Matrix, tr


def build(b):
    s = Skin(b, __file__)
    s.body()
    s.draft(skip=range(7, 18))
    chest = s.on("_crate")
    # Iron-bound lid.
    for x in (-.36, 0, .36):
        chest.add(shape("tor", (.315, .365))[0], "E3B04Bm", tr(x, .62, -.22) @ vm.rot(0, 0, 90) @ vm.scl(1, 2.2, 1))
    for x in (-.52, .52):
        chest.add(shape("cyl", (.35, .35, .05, 20))[0], "6A3E22", tr(x, .62, -.22) @ vm.rot(0, 0, 90))
    # The hoard, heaped up in front of the open lid.
    chest.add(vm.ellipsoid(.45, .2, .2, 16, 8), "E8B02Amb", tr(0, .44, .16))
    coin = lambda: shape("cyl", (.075, .075, .02, 14))[0]
    for i in range(22):
        a, up = i * 2.4, .15 + .8 * ((i * 7) % 22) / 22
        flat = math.sqrt(1 - up * up)
        at = (.45 * flat * math.cos(a), .2 * up, .2 * flat * abs(math.sin(a)))
        lean = Matrix.Rotation(a, 4, "Y") @ vm.rot(20 + (i * 31) % 50, 0, (i * 47) % 60 - 30)
        chest.add(coin(), ("FFD24Amb", "F2B82Amb")[i % 2], tr(at[0], .45 + at[1], .17 + at[2]) @ lean)
    for x, y, z, c in ((-.24, .6, .3, "FF4A6Ag"), (.2, .62, .28, "5AE8A0g"), (.02, .68, .2, "7AC8FFg")):
        chest.add(shape("gem", (.055, .06))[0], c, tr(x, y, z), True)
