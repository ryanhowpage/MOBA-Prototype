"""Siege Walker: a two-legged gun platform dropped from orbit. Made by Opus
5.6 (Dec 2026).

A faceted ceramic hull with a lit visor slit under an armored brow, side
skirts over a lit rail, and a low gun house on top. The siege cannon sits in
a yoke over the left shoulder with its recoil cylinders, ammunition drum and
feed; a crew hatch, smoke launchers and an aerial balance the other side. The
back carries the radiator and two exhausts. The legs are drum hips, thigh
armor with rams, knee guards, sprung shins and split-toe feet. Warning ochre
marks what a crew must keep clear of. Same footprint as before.

Nodes: Body, Cannon, Barrel (recoils along Z), Hatch (hinged at its rear
edge), Antenna, FlapL/R (exhaust covers), LegL/R, KneeL/R, FootL/R.
"""

import math

import vm
from vm import rot, tr
from voyagers import o6kit as k

from npcs._o6 import STRUCTURE, flat_tone
from npcs._objective import ALONG_X, ALONG_Z, beam, hazard, rect, rod, spin

TEAM = "part:TeamLight"
STEEL = flat_tone("858D9C", STRUCTURE)
GRAY = flat_tone("9AA1AE", STRUCTURE)
OCHRE = flat_tone("B98F45", STRUCTURE)
DARK = flat_tone("343A46", STRUCTURE)


def dark(role, kw):
    """Turns a small part's trim into dark paint, so it is one surface."""
    if role != "trim":
        return role
    kw["color"] = DARK
    return "paint"


def both(points):
    """Points with their mirror images across the middle."""
    return [p for x, y, z in points for p in ((x, y, z), (-x, y, z))]


def bolts(b, bone, at, m, spots, r=0.03):
    for x, y in spots:
        b.add(rod(r, r * 0.8, 0.03, 6, 0.006), "trim", bone, at=at, local=m @ tr(x, y, 0) @ ALONG_Z)


def body(b):
    n = b.bone("Body")

    def add(bm, role, local=None, **kw):
        b.add(bm, role, n, at="Body", local=local, **kw)
    # Hull: a wedge-nosed tub, darker below the belt, on a trim pan.
    add(k.shard(both([(.62, -.36, .92), (.70, -.36, -.92), (.93, -.10, .80), (.95, -.10, -.98), (.60, -.10, 1.08), (.60, .30, 1.08),
                      (.93, .30, .66), (.80, .52, .50), (.80, .52, -.92), (.95, .30, -1.04)]), .03), "paint", flat=True)
    add(vm.slab(k.chamfered(1.98, 2.26, .34), .13, .03, 1), "trim", tr(0, -.40, .02) @ rot(90, 0, 0), flat=True)
    add(k.block(1.10, .24, .74, .04, (1.15, 1.1)), "trim", tr(0, -.54, 0), flat=True)
    for z in (-.55, -.18, .18, .55):
        add(k.bar(1.2, .03, .06), "paint", tr(0, -.475, z), color=STEEL)
    # Face: a sunken visor slit with two posts, under a brow; striped lip.
    add(k.plate(k.chamfered(1.32, .34, .08), .10, .02), "trim", tr(0, .13, 1.075), flat=True)
    add(k.plate(k.chamfered(1.12, .15, .04), .05, .01), TEAM, tr(0, .13, 1.12), ao=False, flat=True)
    for x in (-.28, .28):
        add(k.block(.055, .26, .07, .012), "trim", tr(x, .13, 1.145), flat=True)
    add(k.shard(both([(.70, .29, 1.03), (.62, .27, 1.20), (.60, .33, 1.21), (.70, .37, 1.02), (.62, .47, .74), (.62, .43, .72)]), .015), "paint", color=GRAY, flat=True)
    add(k.block(1.16, .15, .07, .02), "paint", tr(0, -.17, 1.09), color=DARK, flat=True)
    add(hazard(1.06, .10, .02, 7), "paint", tr(0, -.17, 1.127), color=OCHRE)
    for x in (-.74, .74):
        # Head lamps on the cheeks, tow eyes below.
        add(rod(.10, .085, .12, 10), "trim", tr(x, .10, .93) @ rot(0, 32 if x > 0 else -32, 0) @ ALONG_Z)
        add(rod(.065, .06, .03, 10, .006), TEAM, tr(x, .10, .93) @ rot(0, 32 if x > 0 else -32, 0) @ tr(0, 0, .11) @ ALONG_Z, ao=False)
        add(vm.torus(.065, .022, 10, 5), "trim", tr(x * .75, -.30, 1.12) @ rot(0, 0, 90))
    # Sides: two hung skirts, a lit rail under them, a step and a tool roll.
    for s in (-1, 1):
        face = rot(0, 90 * s, 0)
        m = tr(s * .985, .13, 0) @ face
        for (x0, x1, cut), tone in (((-.86, -.04, .16), None), ((.04, .92, .12), GRAY)):
            # x runs toward the back on the left side and forward on the right.
            o = [(x0 + cut * .5, -.20), (x1 - cut * .5, -.20), (x1, -.06), (x1, .13), (x1 - cut, .24), (x0 + cut, .24), (x0, .13), (x0, -.06)]
            add(k.plate([(-s * x, y) for x, y in (o if s < 0 else o[::-1])], .07, .02), "paint", m, color=tone, flat=True)
            bolts(b, n, "Body", m @ tr(0, 0, .03), [(-s * x, y) for x in (x0 + .12, x1 - .12) for y in (-.12,)] + [(-s * (x0 + x1) / 2, .17)])
        add(k.block(.04, .11, .30, .012), "paint", tr(s * 1.02, .06, -.46), color=OCHRE, flat=True)
        add(k.block(.05, .075, 1.62, .015), TEAM, tr(s * .975, -.205, -.05), ao=False, flat=True)
        for z in (-.80, -.42, -.05, .32, .70):
            add(k.block(.09, .13, .07, .015), "trim", tr(s * .975, -.205, z), flat=True)
        for z in (-.78, .56):
            add(vm.torus(.055, .018, 10, 5), "paint", tr(s * .82, .55, z) @ rot(0, 0, 90), color=OCHRE)
    # Gun house, its race, vents and a stenciled roof stripe.
    add(spin([(.70, .48), (.74, .50), (.74, .55), (.70, .58)], 20), "trim", vm.scl(1, 1, .95) @ tr(0, 0, -.12))
    add(k.shard(both([(.72, .55, .52), (.78, .55, .20), (.78, .55, -.82), (.62, .55, -.96), (.52, .93, .34), (.60, .93, .10), (.60, .93, -.74), (.48, .93, -.84)]), .028),
        "paint", flat=True)
    add(k.bar(.09, .012, .98), "paint", tr(.13, .934, -.27), color=OCHRE)
    for j in range(4):
        add(k.bar(.26, .03, .05), "trim", tr(.40, .94, -.40 - .10 * j))
    # Cupola ring round the hatch, with periscopes.
    add(spin([(.27, .0), (.31, .02), (.30, .09), (.25, .10), (.25, .0), (.27, .0)], 18), "trim", tr(-.36, .92, -.14))
    for a in (0, 60, -60):
        add(k.block(.10, .09, .07, .012), "paint", tr(-.36, .97, -.14) @ rot(0, a, 0) @ tr(0, 0, .31), color=GRAY, flat=True)
        add(k.bar(.07, .035, .02), TEAM, tr(-.36, .985, -.14) @ rot(0, a, 0) @ tr(0, 0, .35), ao=False)
    # Yoke: two cheeks and the trunnion the cannon rides in; its feed drum.
    for x in (.36, .84):
        add(k.plate([(-.36, -.24), (.26, -.24), (.20, .06), (.08, .17), (-.10, .17), (-.30, .02)], .07, .018), "paint", tr(x, .77, .32) @ rot(0, -90, 0), color=GRAY, flat=True)
        add(rod(.085, .075, .05, 10), "trim", tr(x + (.03 if x > .6 else -.08), .76, .32) @ ALONG_X)
    add(rod(.23, .23, .42, 16, .02), "paint", tr(.41, .80, -.52) @ ALONG_X, color=STEEL)
    for x in (.45, .74):
        add(rod(.245, .245, .05, 16, .01), "paint", tr(x, .80, -.52) @ ALONG_X, color=OCHRE)
    add(k.sweep([(.62, 1.01, -.50), (.61, 1.07, -.32), (.60, 1.03, -.14), (.60, .92, -.02)], (1, 0, 0), rect(.10, .028)), "trim", flat=True)
    for t, y, z in ((8, 1.052, -.42), (-14, 1.075, -.27), (-38, 1.02, -.12)):
        add(k.bar(.17, .035, .05), "paint", tr(.605, y, z) @ rot(-t, 0, 0), color=OCHRE)
    # Smoke launchers on the other shoulder.
    m = tr(-.62, .70, .50) @ rot(-32, -12, 0)
    add(k.block(.34, .22, .20, .025), "paint", m, color=GRAY, flat=True)
    for x in (-.09, .09):
        for y in (-.05, .06):
            add(spin([(.052, 0), (.058, .01), (.058, .15), (.040, .15), (.034, .09)], 8, True, True), "trim", m @ tr(x, y, .06) @ ALONG_Z)
    # Back: radiator behind slats, a lit rail, exhaust stacks, a tow hook.
    add(k.plate(k.chamfered(.66, .50, .08), .10, .02), "trim", tr(0, .12, -1.04), flat=True)
    for j in range(5):
        add(k.bar(.52, .03, .08), "paint", tr(0, -.05 + .085 * j, -1.10) @ rot(28, 0, 0), color=STEEL)
    add(k.block(.90, .075, .06, .015), TEAM, tr(0, -.20, -1.05), ao=False, flat=True)
    for x in (-.24, .0, .24):
        add(k.block(.06, .13, .09, .012), "trim", tr(x, -.20, -1.06), flat=True)
    for s in (-1, 1):
        x = s * .55
        add(k.block(.30, .46, .26, .03, (.85, .85)), "trim", tr(x, .18, -1.12), flat=True)
        add(spin([(.11, .0), (.11, .16), (.135, .18), (.135, .24), (.095, .24), (.085, .10)], 12), "trim", tr(x, .38, -1.15))
        add(rod(.122, .122, .05, 12, .008), "paint", tr(x, .44, -1.15), color=OCHRE)
        f = b.bone("Flap" + "LR"[s > 0])
        at = "Flap" + "LR"[s > 0]
        # A bent rain cover that opens as it breathes.
        b.add(k.plate(k.chamfered(.26, .28, .06), .025, .006), "paint", f, at=at, local=rot(-24, 0, 0) @ tr(0, .01, .14) @ rot(90, 0, 0), color=STEEL, flat=True)
        b.add(rod(.022, .022, .22, 6, .005), "paint", f, at=at, color=DARK, local=tr(-.11, 0, 0) @ ALONG_X)


def gun(b):
    c, r = b.bone("Cannon"), b.bone("Barrel")

    def add(bm, role, local=None, **kw):
        b.add(bm, role, c, at="Cannon", local=local, **kw)

    def slide(bm, role, local=None, **kw):
        role = dark(role, kw)
        b.add(bm, role, r, at="Barrel", local=local, **kw)
    # The cannon: breech, armored sleeve and recoil cylinders stay put.
    add(k.block(.38, .36, .36, .04), "paint", tr(0, 0, -.80), flat=True)
    add(k.block(.22, .24, .10, .02), "trim", tr(0, 0, -1.01), flat=True)
    add(beam([(0, 0, -.64), (0, 0, -.44), (0, 0, .10), (0, 0, .20)], (1, 0, 0), [k.chamfered(.40, .40, .11), k.chamfered(.44, .44, .12), k.chamfered(.38, .38, .10), k.chamfered(.32, .32, .08)], .014), "paint", flat=True)
    add(k.block(.36, .04, .34, .012), "paint", tr(0, .215, -.18), color=DARK, flat=True)
    add(hazard(.30, .28, .015, 3), "paint", tr(0, .238, -.18) @ rot(-90, 0, 0), color=OCHRE)
    for x in (-.15, .15):
        add(rod(.055, .055, .52, 8), "trim", tr(x, .22, -.52) @ ALONG_Z)
        add(rod(.034, .034, .36, 8, .006), "paint", tr(x, .22, -.02) @ ALONG_Z, color=STEEL)
    # The barrel: a fluted tube, a clamp for the recoil rods, a vented brake.
    slide(rod(.125, .115, .72, 14, .01), "trim", tr(0, 0, -.02) @ ALONG_Z)
    slide(k.block(.42, .13, .07, .02), "paint", tr(0, .16, .33), color=GRAY, flat=True)
    for z in (.36, .43, .50):
        slide(rod(.145, .145, .035, 14, .008), "trim", tr(0, 0, z) @ ALONG_Z)
    slide(spin([(.13, .56), (.20, .62), (.21, .66), (.21, .70), (.165, .71), (.165, .77), (.21, .78), (.21, .89), (.19, .92), (.135, .92), (.12, .80)], 14, True, True),
          "trim", ALONG_Z)
    slide(rod(.218, .218, .045, 14, .008), "paint", tr(0, 0, .81) @ ALONG_Z, color=OCHRE)
    for a in range(4):
        slide(k.block(.07, .05, .10, .01), "trim", rot(0, 0, 45 + 90 * a) @ tr(0, .185, .74), flat=True)
    slide(rod(.125, .125, .03, 14, .006), "part:Muzzle", tr(0, 0, .885) @ ALONG_Z, ao=False)
    # Hatch and aerial.
    h, a = b.bone("Hatch"), b.bone("Antenna")
    b.add(spin([(.25, .0), (.255, .03), (.20, .075), (.07, .095)], 16), "paint", h, at="Hatch", local=tr(.06, .06, .28))
    b.add(vm.tube([(-.07, .13, .28), (-.07, .175, .28), (.19, .175, .28), (.19, .13, .28)], .017, 5), "paint", h, at="Hatch", color=DARK)
    b.add(k.block(.20, .06, .10, .015), "paint", h, at="Hatch", local=tr(.06, .07, .03), color=DARK, flat=True)
    b.add(rod(.06, .035, .12, 8), "trim", a, at="Antenna")
    b.add(vm.tube([(0, .10, 0), (0, .30, -.05), (-.01, .52, -.19), (-.02, .66, -.38)], .014, 5, [.018, .015, .012, .010]), "trim", a, at="Antenna")
    b.add(vm.ellipsoid(.034, .034, .034, 8, 6), TEAM, a, at="Antenna", local=tr(-.02, .665, -.385), ao=False)


def leg(b, name, s):
    up, lo, ft = b.bone("Leg" + name), b.bone("Knee" + name), b.bone("Foot" + name)

    def hip(bm, role, local=None, **kw):
        b.add(bm, role, up, at="Leg" + name, local=local, **kw)

    def shin(bm, role, local=None, **kw):
        b.add(bm, role, lo, at="Knee" + name, local=local, **kw)

    def foot(bm, role, local=None, **kw):
        b.add(bm, role, ft, at="Foot" + name, local=local, **kw)
    # Geared hip under an armor cap.
    hip(rod(.25, .25, .42, 16, .02), "trim", tr(-.21, 0, 0) @ ALONG_X)
    cap = tr(s * .21, 0, 0) @ rot(0, 90 * s, 0)
    hip(k.shard([(.23 * math.cos(math.radians(22.5 + 45 * i)), .23 * math.sin(math.radians(22.5 + 45 * i)), .0) for i in range(8)] +
                [(.17 * math.cos(math.radians(22.5 + 45 * i)), .17 * math.sin(math.radians(22.5 + 45 * i)), .06) for i in range(8)], .01), "paint", cap, flat=True)
    hip(rod(.075, .06, .05, 8), "trim", cap @ tr(0, 0, .055) @ ALONG_Z)
    # Thigh: a trim bone, two armor plates, a ram behind it.
    hip(k.sweep([(0, -.10, .0), (0, -.52, .15), (0, -1.02, .29)], (1, 0, 0), [rect(.13, .12), rect(.12, .11), rect(.11, .10)]), "trim", flat=True)
    hip(beam([(0, -.16, .10), (0, -.42, .21), (0, -.76, .33), (0, -.88, .355)], (1, 0, 0), [rect(.16, .06), rect(.20, .08), rect(.17, .075), rect(.12, .05)], .02), "paint", flat=True)
    hip(k.block(.05, .48, .26, .018, (1, 1.15)), "paint", tr(s * .155, -.52, .14) @ rot(-18, 0, 0), color=GRAY, flat=True)
    hip(k.block(.03, .10, .20, .01), "paint", tr(s * .185, -.40, .11) @ rot(-18, 0, 0), color=OCHRE, flat=True)
    hip(vm.tube([(0, -.20, -.20), (0, -.60, -.05)], .075, 8), "paint", color=STEEL)
    hip(vm.tube([(0, -.56, -.065), (0, -.96, .16)], .042, 8), "trim")
    # Knee drum and guard with its lamp; one lamp faces back.
    shin(rod(.15, .15, .40, 14, .02), "trim", tr(-.20, 0, 0) @ ALONG_X)
    shin(k.shard(k.slate([(-.15, -.20), (.15, -.20), (.19, .02), (.13, .20), (-.13, .20), (-.19, .02)], .10, .0, None, .7), .014), "paint", tr(0, .0, .13) @ rot(-8, 0, 0), flat=True)
    shin(k.plate([(-.05, -.07), (.05, -.07), (.075, .06), (-.075, .06)], .03, .006), TEAM, tr(0, .0, .235) @ rot(-8, 0, 0), ao=False, flat=True)
    shin(k.block(.12, .05, .04, .01), TEAM, tr(0, -.02, -.15), ao=False, flat=True)
    for x in (-.205, .205):
        shin(rod(.085, .07, .035, 8), "paint", tr(x if x > 0 else x - .035, 0, 0) @ ALONG_X, color=STEEL)
    # Shin: a sprung strut between two rails.
    shin(k.sweep([(0, -.08, .0), (0, -.36, -.13), (0, -.64, -.26)], (1, 0, 0), [rect(.12, .10), rect(.10, .085), rect(.085, .08)]), "trim", flat=True)
    shin(beam([(0, -.22, .03), (0, -.44, -.075), (0, -.60, -.155)], (1, 0, 0), [rect(.145, .045), rect(.125, .05), rect(.09, .035)], .014), "paint", flat=True)
    shin(vm.tube([(0, -.10, -.16), (0, -.58, -.36)], .034, 7), "paint", color=STEEL)
    for j in range(3):
        shin(vm.torus(.062, .02, 9, 4), "trim", tr(0, -.22 - .11 * j, -.210 - .046 * j) @ rot(22.6, 0, 0))
    # Foot: ankle, two splayed toes and a heel, each a dark pad under a plate.
    foot(rod(.115, .115, .28, 12, .015), "trim", tr(-.14, 0, 0) @ ALONG_X)
    foot(k.block(.26, .16, .30, .03, (.7, .6)), "trim", tr(0, -.08, .02), flat=True)
    for yaw, z0, z1, w in ((17, .02, .53, .135), (-17, .02, .53, .135), (180, .02, .36, .12)):
        m = rot(0, yaw, 0)
        foot(k.shard([(x * w, y, z) for x in (-1, 1) for y, z in ((-.165, z0), (-.06, z0), (-.165, z1), (-.12, z1))], .012), "trim", m, flat=True)
        foot(k.shard([(x * w * f, y, z) for x in (-1, 1) for f, y, z in ((.86, -.075, z0 + .05), (.62, .0, z0 + .07), (.86, -.125, z1 - .06), (.5, -.075, z1 - .10))], .01),
             "paint", m, color=None if yaw != 180 else GRAY, flat=True)
        foot(k.block(w * 1.5, .06, .05, .012), "paint", m @ tr(0, -.135, z1 - .005), color=OCHRE, flat=True)


def build(b):
    body(b)
    gun(b)
    for name, s in (("L", -1), ("R", 1)):
        leg(b, name, s)
