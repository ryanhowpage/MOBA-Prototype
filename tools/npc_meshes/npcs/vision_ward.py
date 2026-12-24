"""The vision ward: a sentry eye on a tripod. Made by Opus 5.6 (Dec 2026).

The eye of its shop icon made real: two white lids open on a dark ball with a
big lit iris, held between two curved sensor plates that stand up like ears.
From above it is a small white head with a plate each side and a lit crest.

Nodes: root (hub and mast), Head (sweeps), Leg0..2 (fold).
"""

import vm
from vm import rot, tr
from voyagers import o6kit as k

from npcs._shared import BRASS, DARK, PIT, STEEL, WHITE, Kit, arc, dome, sentry_legs, spin


def build(b):
    r = Kit(b)
    r(vm.lathe([(.050, .285), (.092, .300), (.104, .325), (.104, .392), (.082, .412), (.052, .420)], 14), DARK)
    r.lit(vm.band(.340, .366, .110, .110, 2, .014, 14), "Tip")
    r(vm.cylinder(.052, .046, .250, 12), WHITE, tr(0, .405, 0))
    r(vm.band(.600, .650, .064, .064, 2, .024, 12), DARK)
    r(vm.cylinder(.032, .032, .170, 10), STEEL, tr(0, .640, 0))
    r(vm.lathe([(.034, .770), (.070, .795), (.070, .820), (.040, .835)], 12), DARK)
    r.mark(k.bar(.030, .110, .012), BRASS, tr(0, .505, .049))
    sentry_legs(b, WHITE, DARK, BRASS)

    h = Kit(b, "Head")
    up = rot(x=-13)  # it looks up a little, so the match camera sees the eye
    h.mark(vm.ellipsoid(.148, .094, .122, 14, 8), PIT, up)
    # Lids: hinged at the back, open at the front.
    h(dome(.170, .118, .146, .10, .96), WHITE, up @ tr(0, .012, -.006) @ rot(x=-10))
    h(vm.moved(dome(.166, .108, .142, .16, .94), rot(z=180)), WHITE, up @ tr(0, -.012, -.006) @ rot(x=10))
    # The iris: a brass ring, the lens and its pupil.
    eye = up @ tr(0, 0, .100) @ rot(x=90)
    h(vm.moved(vm.torus(.072, .012, 16, 5), eye), BRASS)
    h.lit(vm.ellipsoid(.062, .062, .050, 12, 8), "Lens", up @ tr(0, 0, .104))
    h.mark(vm.ellipsoid(.021, .021, .012, 8, 5), PIT, up @ tr(0, 0, .152))
    # A lit crest over the top lid, and the light bar behind.
    h.lit(k.sweep([(0, .078, .098), (0, .117, .050), (0, .130, -.010), (0, .118, -.072), (0, .080, -.122)], (1, 0, 0),
                  [(-.021, -.012), (.021, -.012), (.015, .012), (-.015, .012)]), "Tip", up @ tr(0, .008, 0), flat=True)
    h.lit(k.block(.110, .022, .020, .004), "Tip", up @ tr(0, .0, -.140), flat=True)
    # Sensor plates like the brackets of the icon, on short arms.
    for s in (-1, 1):
        h(k.block(.070, .034, .044, .007), DARK, tr(.170 * s, 0, 0), flat=True)
        plate = arc(.190, 0, 90 - 46, 90 + 46, [(-.036, -.009), (.036, -.009), (.030, .009), (-.030, .009)], 7)
        h(vm.moved(plate, tr(.022 * s, 0, 0) @ rot(x=90) @ rot(y=0 if s > 0 else 180)), WHITE, flat=True)
        for q in (-1, 1):
            h(k.block(.030, .026, .066, .005), BRASS, tr(.156 * s, .152 * q, 0) @ rot(z=-42 * s * q), flat=True)
    # Antenna.
    h(vm.lathe([(.024, .076), (.024, .108), (.012, .118)], 8), DARK, tr(-.080, 0, -.050))
    h(vm.cylinder(.010, .007, .205, 6), STEEL, tr(-.080, .105, -.050))
    h.lit(vm.ellipsoid(.026, .026, .026, 8, 6), "Tip", tr(-.080, .320, -.050))
