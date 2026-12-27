"""Orrery's banded giant, set loose: violet belts and a storm."""

from npcs._props import belt, globe, land


def build(b):
    p = globe(b)
    for lat, wide, color in ((54, 6, "6E5BB0"), (24, 6, "8E78D2"), (-8, 8, "6E5BB0"), (-38, 6, "8E78D2"), (-62, 6, "5A4A96")):
        belt(p, lat, wide, color, 12)
    land(p, 40, -10, .046, .026, "F0C9A0")
    land(p, 160, 22, .036, .020, "F0C9A0")
