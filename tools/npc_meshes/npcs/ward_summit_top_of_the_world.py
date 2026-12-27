"""The Top Of The World ward: the top climbed down. Made by Opus 5.6 (Dec 2026).

A snow-capped mountain peak with a sleepy face, white cloud round its waist, a
red flag on the very top and a rope of climbers going up.
"""

from npcs._flagwards import *

ROCKT, ROCKD, SNOWT, CLOUDT, FLAGT, ROPET = "7A8AA8", "56647E", "FFFFFF", "E4EEFA", "E0403C", "F0B040"


def build(b):
    stand(b, SNOWT, ROCKD, FLAGT, "rock", "cord", "strut", "boot")
    h = Head(b)
    peak = [(-.130, .160), (-.050, .142), (.060, .096), (.160, .050), (.250, .010)]
    def cone(rows, seed, grow):
        out = []
        for j, (y, q) in enumerate(rows):
            out += [(math.sin(math.tau * i / 9 + j * .3) * q * (grow + .10 * math.sin(i * 2.4 + seed + j)), y + .010 * math.sin(i * 3 + j), math.cos(math.tau * i / 9 + j * .3) * q * (grow + .10 * math.sin(i * 1.7 + seed + j)) * .92) for i in range(9)]
        return out
    h.cut(k.shard(cone(peak, 1, 1.0), .004), ROCKT)
    h.cut(k.shard(cone([(.090, .096), (.160, .060), (.256, .012)], 1, 1.0), .004), SNOWT)
    for i, m in enumerate(spin(7, 10)):
        h.cut(vm.moved(spike(.056, .050 + .024 * (i % 2), .020), rot(z=180)), SNOWT, m @ tr(0, .104, .074) @ rot(x=-22), ao=False)
    h.cut(k.shard([(-.180, -.130, -.080), (-.080, -.130, -.080), (-.180, -.130, .020), (-.080, -.130, .040), (-.140, .070, -.040)], .004), ROCKD)
    h.cut(k.shard([(.180, -.130, -.080), (.080, -.130, -.080), (.180, -.130, .010), (.080, -.130, .040), (.150, .110, -.050)], .004), ROCKD)
    for s, y in ((-1, .070), (1, .110)):
        h.cut(vm.lathe([(.030, 0), (.002, .044)], 5), SNOWT, tr(.140 * s + (.010 if s > 0 else 0), y - .040, -.044), ao=False)
        h(vm.tube(bend([(.028, .066, .110), (.048, .058, .112), (.068, .066, .102)], s), .005, 4), ROCKD, ao=False)
    h.eye(SNOWT, .134, -.014, .058, .013)
    for i, m in enumerate(spin(8, 20)):
        h(ball(.050 - .010 * (i % 2), .028, .034, 7, 5), CLOUDT, m @ tr(0, -.112 + .010 * (i % 3), .160), ao=False)
    h(vm.cylinder(.006, .006, .100, 5), ROCKD, tr(.010, .240, 0), ao=False)
    h.cut(vm.slab([(0, 0), (.070, .022), (0, .048)], .010, 0, 1), FLAGT, tr(.014, .286, 0), ao=False)
    c = curve((-.120, -.040, .080), (-.110, .070, .070), (-.034, .130, .060), 5)
    h(vm.tube(c, .004, 4), ROPET, ao=False)
    for i in (1, 3, 5):
        h(ball(.012, .018, .012, 6, 4), (FLAGT, ROPET, "3C78D0")[i // 2], tr(c[i][0], c[i][1] + .012, c[i][2] + .010), ao=False)
    h.beacon(ROCKD, .300, -.040, -.050, .130)
    h.back(-.140, .000)
