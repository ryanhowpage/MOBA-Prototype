"""Party Line (Orbit): Ansible."""

from skinkit import Skin


def build(b):
    s = Skin(b, __file__)
    s.body()
    s.draft()
    s.bring("torso")
