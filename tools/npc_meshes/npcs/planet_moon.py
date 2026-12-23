"""Orrery's cratered violet world, set loose, its moon on a wire."""

import vm
from vm import rot, tr

from npcs._props import BRASS, INK, IVORY, METAL, PLAIN, R, Pen, globe, land


def build(b):
    p = globe(b)
    p(vm.sphere_patch(R + .004, -180, 180, 58, 90, 16, 3), IVORY, None, PLAIN, False, False)
    # Dark seas, then craters with darker floors.
    for yaw, pitch, q in ((-20, -6, .052), (115, -14, .058), (215, 8, .054), (60, 26, .040)):
        land(p, yaw, pitch, q, q * .7, "8C6FD0", 25)
    for yaw, pitch, q in ((22, 10, .036), (78, -24, .030), (145, 18, .037), (-58, 4, .040), (-110, -24, .030), (-165, -28, .033), (12, -40, .027), (-5, 38, .024), (180, 40, .025)):
        land(p, yaw, pitch, q, q, "5C429C")
        p(vm.moved(vm.ellipsoid(q * .62, q * .62, .010, 8, 4), tr(0, 0, R)), "3E2C78", rot(y=yaw) @ rot(x=-pitch), PLAIN, False, False)
    m = Pen(b, "Moon")
    at = (.150, .050, .175)
    m(vm.tube([(0, -R - .030, 0), (.080, -.125, .105), (.140, -.040, .172), at], .006, 5), BRASS, None, METAL, False)
    m(vm.ellipsoid(.042, .042, .042, 11, 8), IVORY, tr(*at), INK, False)
