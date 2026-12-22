"""One post of Drydock's Dry Dock: a shoring tower that looks at the middle of
the dock (+Z). A raked yellow column on a bolted foot, a buttress behind it, a
padded shore on a ram reaching in, and a lamp on top.
Made by Opus 5.6 (Dec 2026)."""

import vm
from vm import rot, tr
from voyagers import o6kit as k

from npcs._dock import BLACK, DARK, IRON, STEEL, YELLOW
from npcs._walls import METAL, PLAIN, TEAM, Pen, hazard, rod


def build(b):
    p = Pen(b)
    p(k.block(.52, .10, .56, .020), DARK, tr(0, .05, -.02))
    p(k.block(.25, 1.70, .27, .020, (.72, .72)), YELLOW, tr(0, .92, 0), ao=False)
    # Hazard skirt and the lit web, on the front and the back.
    for turn in (0, 180):
        m = rot(y=turn)
        p(hazard(.21, .26, .13), BLACK, m @ tr(0, .30, .1325) @ rot(x=-1.3), PLAIN, ao=False)
        p(k.bar(.108, .78, .02), DARK, m @ tr(0, 1.02, .112) @ rot(x=-1.3), PLAIN)
        p.lit(k.bar(.058, .70, .03), TEAM, m @ tr(0, 1.02, .115) @ rot(x=-1.3))
    for turn in (90, -90):
        p(hazard(.23, .26, .13), BLACK, rot(y=turn) @ tr(0, .30, .1225) @ rot(x=-1.2), PLAIN, ao=False)
    # Buttress behind, a tie across the sides.
    p(vm.slab([(0, 0), (.20, 0), (0, .85)], .07, 0), IRON, tr(0, .09, -.10) @ rot(y=90))
    p(k.bar(.268, .08, .288), DARK, tr(0, .60, 0), PLAIN)
    # The shore: a ram on a bracket with a pad.
    p(k.bar(.13, .13, .26), IRON, tr(0, 1.46, .20))
    p(k.bar(.06, .06, .16), STEEL, tr(0, 1.46, .39), METAL)
    p(k.block(.30, .26, .08, .018), DARK, tr(0, 1.46, .50))
    p(k.bar(.22, .18, .05), YELLOW, tr(0, 1.46, .445), PLAIN)
    # Cap and lamp.
    p(k.block(.34, .13, .34, .022), DARK, tr(0, 1.83, 0))
    p(k.bar(.25, .05, .25), YELLOW, tr(0, 1.915, 0), PLAIN)
    p.lit(rod(0, .15, .085, 7, .070), "part:Lamp", tr(0, 1.94, 0), flat=False)
    p(rod(.15, .20, .100, 7, .050), DARK, tr(0, 1.94, 0), flat=False)
