"""Movie Night (Orbit): Photon."""

from skinkit import Skin


def build(b):
    s = Skin(b, __file__)
    s.body()
    s.draft(skip=[14])  # the beam is a game effect
    s.band("head", (0, .305, 0), .172, thick=.014)
