"""The Dragonworks ward: a hatchling on watch. Made by Opus 5.6 (Dec 2026).

The bottom half of a speckled egg on three clawed feet, and out of it a small
teal dragon's head, its jaws open round the team's lens as if it were about to
breathe. Gold horns, a spine of fins and two short wings. From above: a teal
head between two wings.
"""

import math

import vm
from vm import rot, tr
from voyagers import o6kit as k

from npcs._shared import PIT, Kit, spin
from npcs._wards import FOOT, curve, horn, knuckle, legs, lens, ring, spike

TEAL, DARK, BELLY, GOLD, BONE, SHELL, SPOT = "2F9C94", "1C5A60", "CFE6C8", "E3A838", "FFF3D6", "EFE4CC", "4FB4A8"
HEAD = rot(x=-30)  # chin up, so the match camera looks down its throat


def build(b):
    r = Kit(b)
    # The egg, its rim broken in points.
    r(vm.lathe([(.040, .285), (.108, .308), (.150, .360), (.168, .430), (.164, .510)], 14, cap1=False), SHELL, ao=False)
    r(vm.lathe([(.148, .512), (.130, .480), (.020, .470)], 12, cap0=False), DARK)
    for i, m in enumerate(spin(8, 10)):
        t = .078 if i % 2 else .048
        r(vm.slab([(-.070, -.016), (.070, -.016), (.060, .010), (.010, t), (-.050, .012)], .018, 0, 1), SHELL, m @ tr(0, .518, .153) @ rot(x=4), flat=True, ao=False)
    for i, (yaw, y, s) in enumerate(((20, .410, .026), (62, .368, .020), (105, .420, .024), (150, .380, .028), (200, .414, .020), (245, .364, .024), (290, .414, .028), (335, .366, .018))):
        a = math.radians(yaw)
        rad = .169 if y > .4 else .155
        r.mark(vm.ellipsoid(s, s * 1.2, .008, 7, 3), SPOT, rot(y=yaw) @ tr(0, y, rad - .002) @ rot(x=0 if y > .4 else 26), ao=False)
    r.lit(vm.band(.318, .334, .134, .134, 2, .014, 14), "Tip")
    # The neck, with a pale belly of scales.
    r(vm.loft([(.470, .086, .088, 2.0), (.600, .068, .072, 2.0), (.710, .056, .062, 2.0), (.830, .062, .066, 2.0)], 10), TEAL)
    for i in range(4):
        y = .580 + i * .058
        r(k.bar(.066 - i * .004, .044, .020), BELLY, tr(0, y, .074 - i * .004) @ rot(x=-6), flat=True)
    for i, y in enumerate((.620, .710)):
        r(spike(.060, .070, .014), GOLD, tr(0, y, -.058) @ rot(y=90) @ rot(z=62), flat=True)
    for s in (-1, 1):  # wings: three gold fingers and the skin between
        w = tr(.050 * s, .620, -.050) @ rot(y=26 * s) @ rot(z=8 * s)
        web = [(0, 0), (.060, .110), (.186, .186), (.166, .090), (.200, .030), (.132, .012), (.102, -.046), (.052, -.018)]
        r(vm.slab([(x * s, y) for x, y in (web if s > 0 else web[::-1])], .010, 0, 1), DARK, w, flat=True)
        r(vm.tube([(0, 0, 0), (.060 * s, .110, 0), (.190 * s, .192, 0)], .012, 6, radii=[.014, .013, .005]), GOLD, w)
        for x, y in ((.202, .030), (.104, -.048)):
            r(vm.tube([(.060 * s, .110, 0), (x * s, y, 0)], .008, 4, radii=[.010, .004]), GOLD, w)
    for g in legs(b):
        knuckle(g, DARK, .034, .090)
        g(vm.loft([(-.040, .044, .046, 2.0), (-.150, .040, .044, 2.0), (-.250, .028, .030, 2.0), (-.370, .032, .034, 2.0)], 7, 0, 0), TEAL)
        g(k.block(.060, .070, .022, .008, (.7, 1)), DARK, tr(0, -.120, .042), flat=True)
        for a in (-30, 0, 30):
            g(vm.moved(vm.tube([(0, 0, 0), (0, .066, 0)], .018, 5), rot(x=90)), TEAL, FOOT @ rot(y=a) @ tr(0, .002, .006), flat=True)
            g(vm.cylinder(.012, .001, .042, 4), BONE, FOOT @ rot(y=a) @ tr(0, -.004, .074) @ rot(x=96), flat=True)

    h = Kit(b, "Head")
    # Skull and snout; the lower jaw hangs open under the lens.
    h(vm.loft([(-.150, .060, .052, 2.2, 0, .012), (-.090, .112, .092, 2.3, 0, .010), (.000, .122, .102, 2.4, 0, .010), (.070, .104, .076, 2.5, 0, .030)], 12, .4, 0), TEAL,
      HEAD @ tr(0, .020, 0) @ rot(x=90) @ rot(y=180) @ tr(0, 0, 0))
    h(vm.loft([(.040, .092, .040, 3.0), (.100, .076, .034, 3.0), (.156, .060, .028, 2.6)], 9, 0, .4), TEAL, HEAD @ tr(0, .098, 0) @ rot(x=78))
    h(vm.loft([(.000, .078, .026, 3.0), (.110, .062, .022, 3.0), (.170, .044, .016, 2.6)], 9, 0, .4), DARK, HEAD @ tr(0, -.076, .020) @ rot(x=108))
    h.mark(vm.ellipsoid(.080, .070, .030, 12, 6), PIT, HEAD @ tr(0, .008, .082))
    for s in (-1, 1):
        for i, z in enumerate((.084, .112, .138)):  # teeth
            h(vm.moved(spike(.022, .034, .014, 0), rot(z=180)), BONE, HEAD @ tr((.074 - i * .011) * s, .080 + i * .008, z), flat=True)
        for i, z in enumerate((.112, .146)):
            h(spike(.020, .030, .012, 0), BONE, HEAD @ tr((.062 - i * .009) * s, -.088 - i * .012, z), flat=True)
        h.mark(vm.ellipsoid(.011, .008, .010, 6, 4), PIT, HEAD @ tr(.024 * s, .150, .146), ao=False)
        # Brow and a sleepy gold eye.
        h(vm.ellipsoid(.026, .030, .034, 7, 5), GOLD, HEAD @ tr(.086 * s, .104, .058))
        h.mark(k.bar(.008, .040, .010), PIT, HEAD @ tr(.110 * s, .104, .064) @ rot(y=20 * s), ao=False)
        h(k.block(.030, .024, .100, .008), DARK, HEAD @ tr(.090 * s, .134, .054) @ rot(z=-22 * s), flat=True)
        # Horns back, small ones under them, a cheek fin.
        h(horn([(p[0] * s, p[1], p[2]) for p in curve((.062, .120, -.040), (.112, .180, -.110), (.104, .270, -.130), 5)], .026, .004, 5), GOLD, HEAD)
        h(horn([(p[0] * s, p[1], p[2]) for p in curve((.100, .050, -.060), (.146, .060, -.110), (.158, .110, -.150), 3)], .017, .003, 5), GOLD, HEAD)
    lens(h, GOLD, .056, (0, .010, .108), .010, .004, HEAD)
    for i, (y, z) in enumerate(((.146, .020), (.140, -.050), (.104, -.110))):
        h(spike(.056, .072 - i * .008, .014), GOLD, HEAD @ tr(0, y - .006, z) @ rot(x=-10 - 28 * i) @ rot(y=90), flat=True)
    h.lit(vm.ellipsoid(.026, .026, .026, 8, 6), "Tip", tr(-.080, .320, -.050) @ tr(.080, -.090, -.020))
    h(vm.cylinder(.012, .008, .080, 6), DARK, tr(0, .150, -.070))
