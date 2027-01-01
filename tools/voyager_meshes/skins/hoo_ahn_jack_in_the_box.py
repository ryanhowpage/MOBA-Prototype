"""Jack-In-The-Box (Dock): Hoo-Ahn.

A square tin toy box in plum and butter yellow diamonds, with a cream lid, a
brass latch and a crank on its side, standing on four candy-cane legs. Open, the
lid falls apart with the sides and the barrel jumps out on a fat coiled spring,
with a jester's ruffled collar and four bells behind the muzzle. Its shells are
jingle balls, its lamp a glass marble.
"""

import math

import vm
from skinkit import Skin
from skins import _desert as desert
from skins import _islands as isle
from skins import _siege as g
from vm import Vector, lerp, rot, tr
from voyagers import o6kit as k

PLUM, PLUM_DK, BUTTER, CREAM = "7A3F8F", "4A2358", "F3D060", "F8EFD9"
GOLD, GOLD_DK, TIN, DARK = "F0B93A", "A8701E", "C9CCD6", "2C1233"
X, F, B = .545, .665, -.625  # half the box's width, its front and its back
W, H = .112, .125  # half a diamond


def corners(p, off, s, y0, y1, z, color=GOLD):
    """A round tin edge up a corner, so nothing on the box is sharp."""
    q = Vector((X * s, 0, z)) - Vector(off)
    p(vm.tube([(q.x - .012 * s, y0 - off[1], q.z - math.copysign(.012, z)), (q.x - .012 * s, y1 - off[1], q.z - math.copysign(.012, z))], .034, 8), color, None, g.METAL_I, False)


def box(b):
    p = g.Pen(b, "_hull")
    # The tub the legs hang from, and the low walls that never move.
    p(k.block(.80, .20, 1.10, .020), PLUM_DK, tr(0, -.03, .02), g.INKED)
    p(k.block(1.02, .03, 1.22, .010), PLUM, tr(0, .085, .02))
    for s in (-1, 1):
        m, f = g.panel(p, g.flank(X, -.12, .325, B, F, s), BUTTER, ao=False)
        g.tiles(p, m, [(-.62, .62, -.205, .205)], W, H, PLUM)
        g.strip(p, m, .03 * s, -.02, .46)
        for z, back, y1 in ((F, False, .225), (B, True, .225)):
            m, f = g.panel(p, g.box_ring(0, X, -.12, y1, z, s, back), BUTTER, ao=False)
            g.tiles(p, m, [(-X / 2 + .005, X / 2 - .005, -.160, .160)], W, H, PLUM)
            g.strip(p, m, 0, .015, .22 if not back else .18)
            corners(p, (0, 0, 0), s, -.12, .325, z)
            p(vm.ellipsoid(.048, .040, .048, 10, 6), GOLD, tr((X - .012) * s, -.125, z - math.copysign(.012, z)), g.METAL_I, False)
        p(vm.tube([((X - .012) * s, -.125, F - .02), ((X - .012) * s, -.125, B + .02)], .024, 7), GOLD, None, g.METAL_I, False)
        for z in (F, B):
            p(vm.tube([(0, -.125, z - math.copysign(.012, z)), ((X - .02) * s, -.125, z - math.copysign(.012, z))], .024, 7), GOLD, None, g.METAL_I, False)
    # The boss the crank turns on.
    p(vm.moved(vm.lathe([(.085, 0), (.085, .012), (.060, .030), (.030, .034)], 14), tr(.545, .12, -.12) @ rot(z=-90)), GOLD, None, g.METAL_I, False)
    c = g.Pen(b, "_crank")
    c(vm.moved(vm.cylinder(.024, .024, .085, 10), rot(z=-90)), TIN, None, g.METAL_I, False)
    c(vm.tube([(.070, 0, 0), (.074, .10, 0), (.074, .20, 0)], .022, 8), TIN, None, g.METAL_I, False)
    c(vm.tube([(.060, .20, 0), (.150, .20, 0)], .016, 7), TIN, None, g.METAL, False)
    c(vm.ellipsoid(.062, .052, .052, 12, 8), PLUM, tr(.165, .20, 0), g.INKED, False)


def opening(b):
    """What falls open: two halves of the front, the sides with half the lid
    each, and two doors round the breech."""
    hole = g.round_hole(.218)
    for n, s in (("l", 1), ("r", -1)):
        for name, at, z, back in (("_front_" + n, g.FRONT, F, False), ("_rear_" + n, g.REAR, B, True)):
            p = g.Pen(b, name)
            at = g.side(at, s)
            m, to = g.half(p, at, s, z, X, .222, .92, hole, BUTTER, back=back, ao=False)
            o = to(0, .13)
            g.tiles(p, m, [g.patch(to, *q) for q in ((.006, X - .012, .662, .905), (.225, X - .012, .228, .66))], W, H, PLUM, o)
            # A tin hoop round the hole, and the plum inside.
            p(vm.tube([(x * s - at[0], y - at[1], z - at[2] + (.004 if z > 0 else -.004)) for x, y in hole], .020, 7), GOLD, None, g.METAL_I, False)
            q = to(.375, .80 if not back else .78)
            g.strip(p, m, q[0], q[1], .15 if not back else .12)
            a, c = to(.03, .70), to(X - .05, .88)
            p(k.block(abs(c[0] - a[0]), .17, .016, .004), PLUM_DK, m @ tr((a[0] + c[0]) / 2, (a[1] + c[1]) / 2, -.056))
            corners(p, at, s, .235, .905, z)
        p = g.Pen(b, "_side_" + n)
        at = g.side(g.SIDE, s)
        m, f = g.panel(p, g.flank(X, .335, .92, B + .03, F - .03, s), BUTTER, .05, at, PLUM, ao=False)
        g.tiles(p, m, [(-.605, .605, -.28, .28)], W, H, PLUM, (0, .045))
        g.strip(p, m, 0, .03, .44)
        # Half the lid: a cream tray with soft edges that sticks out all round.
        lid = tr(*(-Vector(at)))
        p(k.block(.585, .100, 1.41, .026), CREAM, lid @ tr(.296 * s, .955, .02), g.INKED)
        p(k.block(.50, .030, 1.24, .014), CREAM, lid @ tr(.262 * s, 1.012, .02), g.INKED)
        p(k.block(.50, .012, 1.22, .004), PLUM_DK, lid @ tr(.262 * s, .900, .02))
        m = lid @ tr(.262 * s, 1.028, .02) @ rot(x=-90)
        g.tiles(p, m, [(-.20, .20, -.55, .55)], .095, .110, BUTTER)
        g.strip(p, m, .02 * s, 0, .030, .46)
        p(vm.tube([(.02 * s, .925, F + .062), (.575 * s, .925, F + .062), (.588 * s, .925, F + .02), (.588 * s, .925, B - .02), (.575 * s, .925, B - .062), (.02 * s, .925, B - .062)], .013, 6), GOLD, lid, g.METAL, False)
        # The hinge it falls open on.
        for z in (-.38, 0, .38):
            p(vm.moved(vm.cylinder(.030, .030, .12, 10, .005), rot(x=90)), GOLD, tr(0, 0, z - .06), g.METAL_I, False)
        if s > 0:
            # The latch, with a hole for a key that nobody ever needed.
            m = lid @ tr(0, .885, F + .078)
            p(vm.slab(k.chamfered(.17, .19, .035), .034, .008, 1), GOLD, m, g.METAL_I)
            p(vm.merge(vm.moved(vm.cylinder(.024, .024, .008, 10), tr(0, .008, .017) @ rot(x=90)), vm.moved(k.bar(.020, .055, .008), tr(0, -.030, .020))), DARK, m)


def jack(b):
    """The jester on the spring: collar, bells and a drum of a muzzle."""
    q = g.Pen(b, "_tube_a")
    q(g.turned([(.104, .30), (.104, 1.045), (.092, 1.05)], 14, cap0=False, cap1=False), PLUM, None, g.INKED, False)
    p = g.Pen(b, "_spring")
    p(g.coil(.01, 1.50, .168, .030, 9, 14, 6), TIN, None, g.METAL_I, False)
    q = g.Pen(b, "_tube_b")
    q(g.turned([(.084, .40), (.082, 1.28)], 14, cap0=False, cap1=False), PLUM, None, g.INKED, False)
    q(vm.merge(*[g.turned([(.0855, z), (.0850, z + .055)], 14, cap0=False, cap1=False) for z in (.50, .62, .74, .86, .98, 1.10)]), BUTTER, None, g.PLAIN, False)
    # The ruff: a wavy disc in two layers, points in turn cream and plum.
    for r1, z, count, color, turn in ((.300, 1.225, 8, PLUM, 22.5), (.255, 1.262, 8, CREAM, 0)):
        grid = []
        for i in range(count * 6 + 1):
            a = math.tau * i / (count * 6) + math.radians(turn)
            wave = .5 + .5 * math.cos(count * (a - math.radians(turn)))
            grid.append([Vector((math.cos(a) * r, math.sin(a) * r, z + d)) for r, d in ((.085, .0), (lerp(.150, .185, wave), .030 + .030 * wave), (lerp(.190, r1, wave), .012 + .060 * (wave - .5)))])
        out, back = k.shell(grid, .012)
        q(vm.merge(out, back), color, None, g.INKED, False)
    for i in range(4):
        a = math.radians(45 * (2 * i) + 22.5 + 45)
        at = tr(math.cos(a) * .305, math.sin(a) * .305, 1.255)
        q(vm.ellipsoid(.044, .044, .044, 10, 7), GOLD, at, g.METAL_I, False)
        q(k.bar(.052, .010, .094), DARK, at)
    # The muzzle: a butter yellow drum with a plum mouth.
    q(g.turned([(.080, 1.27), (.132, 1.285), (.142, 1.305), (.142, 1.42), (.150, 1.44), (.150, 1.60), (.164, 1.615), (.164, 1.650), (.150, 1.662), (.100, 1.662), (.080, 1.60)], 20, cap0=False, cap1=False), BUTTER, None, g.INKED, False)
    q(vm.merge(*[g.turned([(.151, z - .016), (.156, z), (.151, z + .016)], 20, cap0=False, cap1=False) for z in (1.455, 1.575)]), PLUM, None, g.PLAIN, False)
    q.lit(g.turned([(.102, 1.655), (.078, 1.57), (.050, 1.50)], 14, cap0=False, cap1=False), "var:_heat_mat", None, False)
    q(g.turned([(.0785, 1.572), (.002, 1.54)], 14, cap0=False, cap1=False), DARK, None, g.PLAIN, False)
    for i in range(3):
        # Jingle balls.
        p = g.Pen(b, "_shells[%d]" % i)
        p(vm.ellipsoid(.058, .058, .058, 14, 9), GOLD, tr(0, .012, 0), g.METAL_I, False)
        p(g.turned([(.059, -.007), (.0605, 0), (.059, .007)], 16, cap0=False, cap1=False), GOLD_DK, tr(0, .012, 0) @ rot(x=90), g.METAL, False)
        p(vm.merge(k.bar(.074, .118, .012), k.bar(.012, .118, .074)), DARK, tr(0, .014, 0))
        p(vm.moved(vm.torus(.016, .005, 10, 5), tr(0, .083, 0) @ rot(x=90)), GOLD, None, g.METAL, False)


def marble(b):
    p = g.Pen(b, "_lamp")
    p(g.turned([(.060, -.150), (.115, -.130), (.145, -.080), (.150, -.060), (.150, .040), (.166, .046), (.166, .078), (.140, .084)], 18, cap1=False), CREAM, None, g.INKED, False)
    p(g.turned([(.151, -.030), (.158, -.022), (.158, .004), (.151, .012)], 18, cap0=False, cap1=False), PLUM, None, g.PLAIN, False)
    p.lit(vm.ellipsoid(.134, .134, .110, 18, 10), "var:_lamp_mat", tr(0, 0, .050), False)
    # The twist of color every marble has inside.
    for a, c in ((0, "E070B8"), (180, PLUM)):
        pts = []
        for i in range(9):
            t = lerp(-1, 1, i / 8)
            x, y = .118 * t, .050 * math.sin(t * math.pi)
            pts.append((x, y, .050 + .110 * math.sqrt(max(1 - (x * x + y * y) / .134 ** 2, 0)) + .002))
        p(vm.tube(pts, .012, 5, [.004 + .012 * math.sin(math.pi * i / 8) for i in range(9)]), c, rot(z=a + 35), g.PLAIN, False)
    p(g.pin(.020, .40, 8, .003), GOLD, None, g.METAL, False)


def legs(b):
    for i, s, hip, thigh, shin, foot in g.leg_pens(b):
        hip(vm.lathe([(.120, -.13), (.150, -.11), (.150, .06), (.120, .085)], 14), PLUM, None, g.INKED, False)
        hip(vm.lathe([(.152, -.045), (.160, -.038), (.160, -.002), (.152, .005)], 14, cap0=False, cap1=False), GOLD, None, g.METAL, False)
        # Candy canes.
        for pen, z1, r0, r1 in ((thigh, .56, .092, .080), (shin, .60, .078, .066)):
            pen(g.rod(.02, z1, r0, r1, 14), CREAM, None, g.INKED, False)
            pen(vm.moved(isle.winding(z1 - .02, r0, 2.6 * s, .46, 1, .009, 14, r1), tr(0, 0, .02) @ rot(x=90)), PLUM, None, g.PLAIN, False)
        thigh(vm.ellipsoid(.112, .112, .112, 14, 9), GOLD, None, g.METAL_I, False)
        shin(vm.ellipsoid(.118, .112, .112, 14, 9), GOLD, None, g.METAL_I, False)
        for q in (-1, 1):
            shin(vm.moved(vm.cylinder(.052, .044, .022, 10, .004), tr(.108 * q, 0, 0) @ rot(z=-90 * q)), PLUM, None, g.INKED, False)
        # A dark plate with the leg's team light.
        shin(k.block(.056, .014, .20, .004), "1C1A20", tr(0, .078, .30) @ rot(x=1.3))
        shin.lit(k.block(.030, .014, .165, .003), "team", tr(0, .084, .30) @ rot(x=1.3))
        foot(vm.ellipsoid(.076, .070, .076, 12, 7), GOLD, None, g.METAL_I, False)
        foot(vm.lathe([(.180, -.130), (.186, -.120), (.182, -.098), (.120, -.045), (.082, -.012)], 14), PLUM, None, g.INKED, False)
        foot(vm.lathe([(.184, -.118), (.192, -.110), (.188, -.098), (.180, -.094)], 14, cap0=False, cap1=False), GOLD, None, g.METAL, False)


def build(b):
    s = Skin(b, __file__)
    s.body(drop=["chassis", "gun@_tube_a", "gun@_tube_b", "shells", "lamp@_lamp", "fronts", "sides", "rears", "leg"])
    box(b)
    opening(b)
    jack(b)
    marble(b)
    legs(b)
    desert.slim(b, 24800)
