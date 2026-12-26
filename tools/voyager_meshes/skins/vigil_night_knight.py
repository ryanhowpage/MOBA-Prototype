"""Night Knight (Orbit): Vigil."""

from skinkit import Skin


def build(b):
    s = Skin(b, __file__)
    s.body()
    s.draft()
    # Held upright in the hand, as it stands at rest.
    s.bring("hand_r", shift=(.215, -.05, -.17), held=((.977, -.188, .102), (.214, .865, -.455), (-.003, .466, .885), (-.486, 1.140, .292)))
    s.band("head", (0, .19, 0), .245, thick=.02)
