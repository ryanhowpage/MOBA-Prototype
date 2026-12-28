"""What the two relay cells share: the caged core."""

import vm
from vm import tr
from voyagers import o6kit as k

from npcs._shared import DARK, STEEL, spin


def core(r, n=4, c=DARK):
    """The lit crystal, waisted between two sockets, behind `n` guard rails."""
    r.lit(vm.lathe([(.070, -.330), (.165, -.200), (.185, .0), (.165, .200), (.070, .330)], 6), "Core", flat=True)
    for s in (-1, 1):
        r(vm.lathe([(.190, .355 * s), (.205, .325 * s), (.150, .270 * s), (.110, .250 * s)], 12), STEEL)
    for m in spin(n):
        r(k.sweep([(0, -.345, .235), (0, -.260, .272), (0, .260, .272), (0, .345, .235)], (1, 0, 0), k.chamfered(.060, .038, .009)), c, m, flat=True)
