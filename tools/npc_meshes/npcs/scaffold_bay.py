"""One bay of Drydock's Scaffold Wall, 1 m long with its post on the left: a
hazard-striped blast plate at the foot, a plank walkway, crossed braces and
two rails that carry the light. The see-through team screen fills it.
Made by Opus 5.6 (Dec 2026)."""

from vm import tr
from voyagers import o6kit as k

from npcs._dock import BLACK, DARK, IRON, OLIVE, STEEL, WOOD, YELLOW, scaffold_post
from npcs._walls import METAL, PLAIN, Pen, both, decals, dots, hazard


def build(b):
    p = Pen(b)
    scaffold_post(p, -.5)
    # Blast plate: olive like his hull, a striped panel bolted on each face.
    p(k.block(.90, .70, .060, .014), OLIVE, tr(0, .47, 0))
    both(p, lambda: panel(.80, .30), YELLOW, .64, .0325)
    both(p, lambda: hazard(.80, .30, .23), BLACK, .64, .0345)
    both(p, lambda: dots([(x, y) for x in (-.40, .40) for y in (-.10, .06)], .020, 5), STEEL, .30, .0325, 0, METAL)
    # Walkway planks on a dark bearer.
    p(k.bar(.92, .050, .10), DARK, tr(0, .955, 0), PLAIN)
    for z, c in ((-.088, WOOD), (.088, "A67C4B")):
        p(k.bar(.965, .036, .155), c, tr(0, .998, z))
    # Braces, one on each face, and the two rails.
    for s in (-1, 1):
        p(k.sweep([(-.46, 1.06, .045 * s), (.46, 1.54, .045 * s)][::s], (0, 0, 1), k.chamfered(.022, .050, .004)[::2]), IRON, None, PLAIN)
    p(k.bar(.92, .060, .080), YELLOW, tr(0, 1.735, 0))
    p.lit(k.bar(.92, .052, .100), "part:Rail", tr(0, 1.60, 0))
    p.lit(k.bar(.92, .040, .070), "part:Rail", tr(0, .855, 0))
    b.keep_part("Panel")


def panel(w, h):
    return decals([[(-w / 2, -h / 2), (w / 2, -h / 2), (w / 2, h / 2), (-w / 2, h / 2)]])
