"""Koi Pond (Dock): Roche."""

import vm
from skinkit import Skin, shape
from vm import Matrix, Vector


def build(b):
    s = Skin(b, __file__)
    fish = {1: ("FFFFFF", "F2602A"), 4: ("F7A05A", "FFFFFF"), 6: ("FFFFFF", "F2602A"), 8: ("F2602A", "FFFFFF")}
    s.body(drop=["@_chips[%d]" % i for i in fish])
    s.draft()
    for i, (coat, spots) in fish.items():
        koi(s, "_chips[%d]" % i, coat, spots)


def koi(s, node, coat, spots):
    """A koi in place of a stone, swimming the way the ring turns."""
    at = s.b.mat(node)
    ahead = Vector((0, 1, 0)).cross(at.translation - Vector((0, at.translation.y, 0))).normalized()
    side = Vector((0, 1, 0)).cross(ahead)
    level = Matrix((side, (0, 1, 0), ahead)).transposed().to_4x4()
    turn = at.to_3x3().normalized().inverted().to_4x4() @ level @ vm.scl(1.25)
    pen = s.on(node)
    # Nose to tail along Z, the body curved as if in a turn.
    body = [(0, 0, .15), (.012, 0, .1), (.02, 0, .03), (.012, 0, -.05), (-.012, 0, -.13)]
    pen.add(vm.moved(vm.tube([Vector(p) for p in body], .05, 10, [.022, .045, .055, .04, .014]), vm.scl(.85, 1.1, 1)), coat, turn)
    for x, z, r in ((.0, .07, .034), (.03, -.01, .04), (-.005, -.075, .028)):
        pen.add(vm.ellipsoid(r, .02, r * 1.15, 8, 5), spots + "n", turn @ vm.tr(x, .043, z))
    tail, flat = shape("poly", ([(0, .012), (.07, .075), (.045, 0), (.07, -.075), (0, -.012)], .01))
    pen.add(tail, spots, turn @ vm.tr(-.012, 0, -.12) @ vm.rot(0, 90, 0), flat)
    for side in (1, -1):
        fin, flat = shape("poly", ([(0, 0), (.06, -.02), (.05, -.055), (0, -.035)], .008))
        pen.add(fin, coat, turn @ vm.scl(side, 1, 1) @ vm.tr(.045, -.01, .06) @ vm.rot(80, 0, 0), flat)
        pen.add(vm.ellipsoid(.009, .009, .009, 6, 4), "14141An", turn @ vm.tr(.012 + side * .032, .012, .105))
