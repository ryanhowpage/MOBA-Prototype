"""Tea Garden (Orbit): Thrum."""

from skinkit import Skin


def build(b):
    s = Skin(b, __file__)
    s.body(drop=[*range(154, 162), *range(174, 180)])  # mask rivets nobody sees under the pot
    s.draft()
    s.bring("_drone_ring")  # the cups go round with the drones
