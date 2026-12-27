"""The Last Campfire ward: the bear that came to hear the story. Made by Opus 5.6 (Dec 2026).

A bear's head of night sky with stars on it, the lens held like a lantern
under its nose, a small fire on its brow and logs for legs.
"""

from npcs._flagwards import *

NIGHT, FUR, MUZZLE, STAR, FLAME, EMBER = "2E3F86", "4A5EB0", "8A9AE0", "FFF4C4", "FFB43C", "F0602C"


def build(b):
    stand(b, WOOD, BARK, FLAME, "tub", "trunk", "root", "paw")
    h = Head(b)
    h(ball(.156, .140, .136, 12, 8), NIGHT, tr(0, .020, 0))
    for s in (-1, 1):
        h(ball(.056, .056, .030, 8, 5), NIGHT, tr(.112 * s, .132, -.010))
        h(ball(.032, .032, .022, 8, 5), MUZZLE, tr(.112 * s, .132, .010), ao=False)
        h(ball(.052, .050, .050, 7, 5), FUR, tr(.098 * s, -.040, .060))
        h(ball(.016, segs=7, rings=5), STAR, tr(.066 * s, .076, .110), ao=False)
        h.mark(ball(.008, segs=6, rings=4), PIT, tr(.066 * s, .076, .123), ao=False)
        h(ball(.040, .030, .046, 7, 5), FUR, tr(.074 * s, -.084, .100))
        for i in (-1, 0, 1):
            h(ball(.009, .008, .016, 5, 4), STAR, tr(.074 * s + i * .020, -.080, .142), ao=False)
    h(ball(.066, .046, .060, 10, 7), MUZZLE, tr(0, .062, .106))
    h(ball(.026, .018, .018, 8, 5), "151A34", tr(0, .080, .158))
    h.eye(GOLD, .134, -.022, .056, .011)
    for x, y, z in ((-.100, .090, .080), (.030, .150, .064), (.120, .020, .070), (-.060, .140, -.070), (.080, .110, -.090), (-.120, .000, -.070), (.060, -.010, -.128), (-.030, .070, -.132)):
        n = vm.Vector((x, y - .02, z)).normalized()
        h.mark(starry(4, .020, .006, .006), STAR, tr(0, .020, 0) @ k.place((n.x * .160, n.y * .144, n.z * .140), n), ao=False)
    for a, l, c in ((-36, .080, EMBER), (36, .080, EMBER), (0, .120, FLAME), (180, .070, EMBER)):
        h(vm.moved(vm.lathe([(.004, 0), (.028, .026), (.020, .060), (.002, .100)], 6), scl(1, l / .1, 1)), c, rot(y=a) @ tr(0, .160, .016) @ rot(x=16), ao=False)
    for t in (-35, 35):
        h(vm.moved(vm.cylinder(.012, .012, .110, 6), tr(-.055, 0, 0) @ rot(z=-90)), BARK, tr(0, .160, .008) @ rot(y=t))
    h.beacon(BARK, .310, 0, -.060, .130)
    h.back(-.140)
