"""The range pole that closes the far end of Meridian's Fence."""

from npcs._survey import stake
from npcs._walls import Pen


def build(b):
    stake(Pen(b), 0)
