"""The World Builder ward: a whole garden world on a stalk. Made by Opus 5.6 (Dec 2026).

A blue globe with green land and white cloud, a bright ring round it and one
small gray moon. From above: a blue and green ball inside a gold hoop.
"""

from npcs._flagwards import *

SEA, LAND, SHORE, CLOUD, RINGS, ROCK = "2F7FC8", "4FA84A", "8CCB5E", "FFFFFF", "F2D58A", "9AA0AA"


def build(b):
    stand(b, ROCK, "565C68", LAND, "rock", "trunk", "strut", "stone")
    h = Head(b)
    h(ball(.146, segs=16, rings=10), SEA)
    for x, y, z, s in ((-.6, .55, .35, .062), (.75, .35, .30, .056), (-.1, .95, -.1, .066), (.55, -.60, .30, .050), (-.8, -.25, .1, .058), (.2, .3, -.95, .070), (-.5, .5, -.7, .050), (.8, .1, -.5, .056)):
        n = vm.Vector((x, y, z)).normalized()
        m = k.place(n * .138, n)
        h(ball(s, s * .72, .018, 9, 5), LAND, m, ao=False)
        h(ball(s * .55, s * .4, .023, 7, 4), SHORE, m, ao=False)
    for y, a, l in ((.075, 20, 70), (-.070, 200, 90), (.020, 120, 60)):
        r = math.sqrt(.152 ** 2 - y * y)
        h(vm.tube([(math.sin(math.radians(a + l * i / 5)) * r, y, math.cos(math.radians(a + l * i / 5)) * r) for i in range(6)], .012, 5, radii=[.004, .012, .015, .012, .010, .003]), CLOUD, ao=False)
    h(vm.torus(.226, .020, 26, 4, .25), RINGS, rot(x=14, z=-16), ao=False)
    h(vm.torus(.194, .007, 24, 4, .5), "D9A24E", rot(x=14, z=-16), ao=False)
    h.eye(CLOUD, .124)
    h(vm.tube(curve((.030, .130, -.050), (.060, .230, -.060), (.120, .250, -.050)), .006, 5), ROCK, ao=False)
    h(rock(.034, .034, .034, 5, 12), ROCK, tr(.130, .254, -.050), flat=True)
    h.beacon(LAND, .290, 0, -.040, .130)
    h.back(-.156)
