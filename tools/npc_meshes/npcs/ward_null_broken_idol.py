"""The Broken Idol ward: a marble bust that is coming apart. Made by Opus 5.6 (Dec 2026).

A white marble head with a gold sunburst halo on a fluted column. The left side
of the face has broken off: open night sky underneath, its slabs hanging in the
air beside it. From above: a white and black head with a gold halo and shards.
"""

import math

import bmesh
import vm
from vm import rot, tr
from voyagers import o6kit as k

from npcs._shared import Kit, dome, spin
from npcs._wards import FOOT, UP, knuckle, legs, lens, ring, spike, star4

MARBLE, SHADE, NIGHT, GOLD, DEEP, STAR = "F2F0EC", "B9BCC8", "141A38", "E3B04B", "94652A", "DCE8FF"


def build(b):
    r = Kit(b)
    r(k.block(.200, .050, .200, .010), MARBLE, tr(0, .345, 0), flat=True)
    r(vm.lathe([(.084, .370), (.092, .385), (.084, .402), (.062, .412)], 14), GOLD)
    flutes = []
    for y, s in ((.405, 1.0), (.690, .84)):
        flutes.append((y, [((.058 if i % 2 else .047) * s * math.sin(math.pi * i / 9), y, (.058 if i % 2 else .047) * s * math.cos(math.pi * i / 9)) for i in range(18)]))
    bm = bmesh.new()
    loops = [[bm.verts.new(p) for p in row] for _, row in flutes]
    for i in range(18):
        j = (i + 1) % 18
        bm.faces.new((loops[0][i], loops[0][j], loops[1][j], loops[1][i]))
    bm.faces.new(loops[0])
    bm.faces.new(loops[1])
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    r(bm, MARBLE, flat=True, ao=False)
    r(vm.lathe([(.046, .680), (.078, .705), (.078, .722), (.050, .735)], 14), GOLD)
    r(k.block(.150, .030, .150, .007), MARBLE, tr(0, .745, 0), flat=True)
    r.lit(vm.band(.710, .722, .086, .086, 2, .012, 14), "Tip")
    r.mark(k.bar(.008, .100, .006), NIGHT, tr(.020, .600, .046) @ rot(z=18), ao=False)
    r.mark(k.bar(.008, .070, .006), NIGHT, tr(.006, .528, .049) @ rot(z=-28), ao=False)
    for g in legs(b):  # a claw-footed stand
        knuckle(g, DEEP)
        g(k.block(.060, .270, .048, .009, (1.2, 1.1)), MARBLE, tr(0, -.180, 0), flat=True)
        g.mark(k.bar(.010, .200, .006), SHADE, tr(0, -.180, .026))
        g(k.block(.074, .034, .060, .007), GOLD, tr(0, -.310, 0), flat=True)
        g(k.block(.096, .044, .120, .012, (.7, .6)), MARBLE, FOOT, flat=True)

    h = Kit(b, "Head")
    h(vm.ellipsoid(.126, .150, .134, 16, 10), NIGHT, UP)
    # What is left of the marble: the back, the crown and the right cheek.
    def marble(yaw0, yaw1, p0, p1, segs, rows):
        rim = []
        for i in range(rows + 1):
            p = math.radians(vm.lerp(p0, p1, i / rows))
            rim.append([(.146 * math.cos(p) * math.sin(math.radians(vm.lerp(yaw0, yaw1, j / segs))), .172 * math.sin(p),
                         .154 * math.cos(p) * math.cos(math.radians(vm.lerp(yaw0, yaw1, j / segs)))) for j in range(segs + 1)])
        return k.shell(rim, .016)
    for args in ((36, 196, -52, 34, 8, 5), (10, 250, 34, 80, 10, 3), (200, 268, -40, 22, 4, 3)):
        out, lining = marble(*args)
        h(out, MARBLE, UP, flat=True)
        h(lining, SHADE, UP, ao=False)
    lens(h, GOLD, .058, (0, .004, .116), .011, .008)
    # Stars under the stone.
    for x, y, z in ((-.100, .060, .078), (-.114, -.020, .062), (-.070, -.090, .084), (-.062, .112, .070), (-.122, .022, .024), (-.040, -.118, .072)):
        n = vm.Vector((x / .016, y / .0225, z / .018)).normalized()
        h.mark(star4(.020, .006), STAR, UP @ tr(x * 1.02, y * 1.02, z * 1.02) @ k.place((0, 0, 0), n), flat=True, ao=False)
    # The halo, one ray snapped short.
    back = UP @ tr(0, .040, -.120) @ rot(x=-16)
    h(vm.moved(vm.torus(.158, .013, 22, 5), back @ rot(x=90)), GOLD)
    for i, m in enumerate(ring(14, .165)):
        h(spike(.034, .026 if i == 2 else .078 if i % 2 == 0 else .054, .014), GOLD, back @ m, flat=True)
    # Slabs that have come off, hanging where they were let go.
    for (x, y, z), (rx, ry, rz), (w, t) in (((-.206, .070, .040), (10, -70, 18), (.074, .110)), ((-.222, -.052, .000), (-14, -80, -24), (.058, .086)),
                                            ((-.176, -.128, .070), (20, -50, 40), (.044, .060)), ((-.180, .170, .010), (0, -60, -30), (.044, .066))):
        m = tr(x, y, z) @ rot(rx, ry, rz)
        h(vm.slab([(-w * .5, -t * .4), (w * .2, -t * .5), (w * .5, t * .1), (w * .1, t * .5), (-w * .4, t * .3)], .022, .005, 1), MARBLE, m, flat=True)
    h.lit(vm.ellipsoid(.026, .026, .026, 8, 6), "Tip", tr(0, .300, -.170))
    h(spike(.026, .070, .014), GOLD, tr(0, .222, -.166), flat=True)
    h.lit(k.bar(.080, .018, .012), "Tip", UP @ tr(0, -.030, -.156), flat=True)
