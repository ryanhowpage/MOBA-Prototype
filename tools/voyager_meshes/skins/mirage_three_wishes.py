"""Three Wishes (Orbit): Mirage."""

import vm
from skinkit import Skin


def build(b):
    s = Skin(b, __file__)
    # The oil lamp takes the lantern's place; the lantern's light burns at its spout.
    s.body(drop=["lantern"])
    s.draft()
    s.on("_lantern").add(vm.moved(vm.ellipsoid(.035, .055, .035, 10, 8), vm.tr(0, -.05, .345)), "var:_lantern_mat")
