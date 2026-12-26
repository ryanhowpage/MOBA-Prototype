"""Tesla Show (Orbit): Magnetar."""

from skinkit import Skin


def build(b):
    s = Skin(b, __file__)
    s.body(drop=["magnet"])
    s.draft()
