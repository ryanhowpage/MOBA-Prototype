"""Shadow Puppet (Orbit): Null."""

from skinkit import Skin


def build(b):
    s = Skin(b, __file__)
    s.body()
    s.draft()
    s.bring("torso", [n for n, p in enumerate(s.design["parts"]) if p["s"] == "cyl"])
    s.light("torso", (0, -.05, .245), .30, (0, 180, 0))
