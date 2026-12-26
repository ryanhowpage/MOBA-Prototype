"""Party Line (Orbit): Ansible."""

from skinkit import Skin


def build(b):
    s = Skin(b, __file__)
    s.body()
    s.draft()
    s.bring("torso")
    s.band("head", (0, .165, 0), .238, thick=.022)
