"""The caster minion, super minion look (see _uparmor.py)."""

from npcs import _uparmor, minion_caster


def build(b):
    minion_caster.build(b)
    _uparmor.caster(b, "super")
