"""The City That Walks ward: he started as a one-bedroom. Made by Opus 5.6 (Dec 2026).

Five night-blue towers with yellow windows round a brick front door, the lens
for a station clock and a small red train on a bridge.
"""

from npcs._flagwards import *

TOWER, TOWERB, BRICK, WINDOW, ROOFM, RAIL = "3E4A7E", "586AA8", "B85A44", "FFD870", "2A3054", "D8DCE8"


def build(b):
    stand(b, BRICK, ROOFM, RAIL, "block", "truss", "strut", "boot")
    h = Head(b)
    def tower(x, z, w, y0, y1, c, cols):
        h.cut(k.block(w, y1 - y0, w, .006), c, tr(x, (y0 + y1) / 2, z))
        for f in (0, 180, 90 if x > 0 else -90):
            for i in range(cols):
                for j in range(int((y1 - y0 - .030) / .044)):
                    if (i * 3 + j * 5 + int(x * 100) + f) % 4 == 0:
                        continue
                    h.mark(k.bar(w * .5 / cols, .020, .004), WINDOW, tr(x, y1 - .036 - j * .044, z) @ rot(y=f) @ tr((i - (cols - 1) / 2) * w * .8 / cols, 0, w / 2), ao=False)
    h.cut(k.block(.200, .180, .120, .008), BRICK, tr(0, -.040, .010))
    tower(-.140, -.010, .092, -.120, .110, TOWER, 2)
    tower(.140, -.020, .086, -.120, .150, TOWERB, 2)
    tower(-.060, -.070, .100, -.110, .200, TOWERB, 2)
    tower(.056, -.076, .092, -.110, .250, TOWER, 2)
    h.cut(vm.lathe([(.050, 0), (.030, .034), (.002, .070)], 4), ROOFM, tr(-.060, .200, -.070) @ rot(y=45))
    h.cut(k.block(.060, .022, .060, .004), ROOFM, tr(.056, .260, -.076))
    h(vm.cylinder(.026, .026, .040, 8), BRICK, tr(-.140, .118, -.010))
    h(vm.lathe([(.030, 0), (.002, .024)], 8), ROOFM, tr(-.140, .158, -.010))
    h.cut(k.block(.214, .020, .140, .004), RAIL, tr(0, .058, .010))
    h.eye(RAIL, .076, -.030, .060, .014)
    h.cut(k.bar(.400, .012, .040), RAIL, tr(0, .078, .076))
    for i, x in enumerate((-.110, -.044, .022)):
        h.cut(k.block(.060, .034, .034, .006), "D8443C" if i else "F0843C", tr(x, .102, .076))
        h.mark(k.bar(.040, .012, .036), WINDOW, tr(x, .106, .076), ao=False)
    h.beacon(RAIL, .320, .056, -.076, .270, .007)
    h.back(-.126, 0)
