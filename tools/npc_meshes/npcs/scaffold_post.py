"""The post that closes the far end of Drydock's Scaffold Wall."""

from npcs._dock import scaffold_post
from npcs._walls import Pen


def build(b):
    scaffold_post(Pen(b), 0)
