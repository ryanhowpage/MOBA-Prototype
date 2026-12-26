"""The Last Light ward: two hundred years, one lamp. Made by Opus 5.6 (Dec 2026).

The top of a lighthouse: a striped tower, a railed gallery, the lens in the lamp
room and a blue dome with a gold beam ring round it.
"""

from npcs._flagwards import *

WHITEL, BLUEL, GLASSL, GOLDL, IRONL = "F8F6EE", "2E6AB0", "FFF0B8", "EDBE54", "2E3A54"


def build(b):
    stand(b, WHITEL, IRONL, BLUEL, "block", "striped", "strut", "stone")
    h = Head(b)
    h(vm.lathe([(.074, -.150), (.090, -.120), (.150, -.100), (.152, -.084)], 14), IRONL)
    for m in spin(10):
        h(vm.cylinder(.005, .005, .050, 4), WHITEL, m @ tr(0, -.086, .142), ao=False)
    h(vm.torus(.143, .006, 20, 4), WHITEL, tr(0, -.034, 0), ao=False)
    h(vm.cylinder(.094, .094, .170, 12), GLASSL, tr(0, -.090, 0))
    for i, m in enumerate(spin(8, 22.5)):
        h.cut(k.bar(.010, .180, .010), IRONL, m @ tr(0, 0, .094))
    h(vm.lathe([(.120, .080), (.122, .094), (.104, .140), (.060, .176), (.016, .196)], 14), BLUEL)
    h(vm.torus(.120, .010, 16, 4), GOLDL, tr(0, .086, 0))
    h.eye(GOLDL, .108, .010, .064, .014)
    h(hoop(.186, .010, 28, 4), GOLDL, tr(0, .040, -.060), ao=False)
    for s in (-1, 1):  # the beam, held still
        h.cut(vm.slab(mirrored([(.110, -.012), (.262, -.050), (.262, .050), (.110, .012)], s), .012, 0, 1), GLASSL, tr(0, .010, -.020), ao=False)
    h(ball(.020, segs=7, rings=5), GOLDL, tr(0, .204, 0))
    h.beacon(IRONL, .300, 0, 0, .210, .007)
    h.back(-.106, 0, .070)
