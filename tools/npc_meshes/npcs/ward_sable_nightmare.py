"""The Nightmare ward: she has had it before, too. Made by Opus 5.6 (Dec 2026).

A black robe's hood full of small violet eyes, all half open, with a white
crescent for a horn and mist running off it.
"""

from npcs._flagwards import *

BLACKN, MISTN, VIOLETN, LID, HORNN = "1E1828", "4A3A6E", "B078F0", "7A4AC0", "F4F0FF"


def build(b):
    stand(b, BLACKN, MISTN, VIOLETN, "cloud", "trunk", "beast", "hoof")
    h = Head(b)
    h(vm.loft([(-.140, .126, .116, 2.0, 0, -.010), (-.050, .142, .130, 2.0, 0, -.010), (.050, .126, .120, 2.0, 0, -.016), (.130, .076, .086, 2.0, 0, -.040), (.190, .020, .030, 2.0, 0, -.080)], 11, .2, .4), BLACKN)
    h(ball(.092, .108, .050, 11, 7), "0C0912", tr(0, -.010, .086))
    h(vm.moved(vm.torus(.100, .015, 14, 4), tr(0, -.010, .096) @ scl(1, 1.16, 1) @ rot(x=90)), MISTN)
    h.eye(VIOLETN, .114, -.006, .060)
    for i, (x, y, z, q, t) in enumerate(((-.100, .070, .070, .022, 20), (.108, .050, .066, .019, -30), (-.130, -.030, .030, .020, 60), (.130, -.040, .030, .023, -50), (.060, .120, .040, .018, -14), (-.040, .134, .020, .021, 10), (-.110, .050, -.070, .024, 30), (.100, .060, -.080, .022, -20), (0, .100, -.120, .026, 4), (.060, -.050, -.128, .022, 24), (-.070, -.050, -.126, .019, -24))):
        n = vm.Vector((x, y * .7, z + .01)).normalized()
        m = k.place((x, y, z), n) @ rot(z=t)
        h(ball(q, q * .62, q * .5, 6, 4), LID, m, ao=False)
        h(ball(q * .74, q * .40, q * .62, 6, 4), HORNN, m, ao=False)
        h.mark(ball(q * .26, q * .36, q * .72, 5, 3), "2A0C4C", m, ao=False)
    h.cut(moon(.066, .054, .026, .020, 10), HORNN, tr(0, .222, .010) @ rot(z=118))
    for s in (-1, 1):
        for i in range(3):
            h(horn(bend(curve((.040 + i * .030, .110 - i * .070, -.090), (.150, .130 - i * .070, -.130), (.170 + i * .020, .200 - i * .090, -.200), 4), s), .022, .003, 5), MISTN if i % 2 else BLACKN, ao=False)
    h.beacon(MISTN, .300, 0, -.070, .160)
    h.back(-.146, .010, .070)
