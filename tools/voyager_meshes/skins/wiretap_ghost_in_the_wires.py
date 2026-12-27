"""Ghost In The Wires (Flagship): Wiretap."""

from skinkit import Skin


def build(b, form=1):
    s = Skin(b, __file__, form)
    s.body()
