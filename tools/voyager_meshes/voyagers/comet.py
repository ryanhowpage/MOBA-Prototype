"""Comet, Mage (Drifters): the comet itself, no body.

Made by Opus 5.6 (Dec 2026): a nucleus of cut dark rock under wind-swept
frost, cracked open at the front like a geode around a glowing heart, with
fissures running back from the break. Long ice crystals stream off its crown
the way it flies. The tail is a chain of frosted stones and crystal clusters
on their own pivots (the streamers and the coma stay the model's). A tow
chain and hook from his hauling days are still frozen into one side. Two
crystal claws orbit it as fists.
"""

import math

import numpy as np
import vm
from vm import Vector, lerp, rot, smoothstep, tr
from voyagers import o6kit as k

PAINTED = "rgb:FFFFFF+ink"
STEEL = "rgb:8D979E+metal+ink"
ORANGE = "rgb:E07B2C"
CRACK = "var:_crack_mat"
ROCK, ROCK_HI, FROST, FROST_LO, DEEP, CYAN = (k.srgb(c) for c in ("38455A", "5B6B82", "F3FBFF", "A9D3E6", "123A4C", "7FE3F5"))

_stone = k.cut_stone(7, 30, (.375, .335, .400), .15, .012)
_knobs = [(k.cut_stone(11, 16, (.20, .17, .21), .14, .010), (.225, .140, -.150)), (k.cut_stone(23, 16, (.19, .165, .20), .14, .010), (-.215, -.130, -.120)),
          (k.cut_stone(31, 14, (.13, .12, .14), .14, .009), (-.17, .20, -.06))]
_pits = [((.27, -.18, .20), .062), ((-.31, .06, .13), .052), ((.08, .315, .06), .055), ((-.10, -.30, .10), .060), ((.36, .02, -.06), .048)]
BREAK = (.015, .005, .43)


def _wave(p):
    return (np.sin(p[:, 0] * 17 + 1.3 * np.sin(p[:, 1] * 13)) + np.sin(p[:, 1] * 21 + p[:, 2] * 9) + np.sin(p[:, 2] * 15 - p[:, 0] * 8)) / 3


def _frost(p):
    """Where the frost lies: on top and along the side facing the wind."""
    up = p[:, 1] * 3.2 + p[:, 2] * .55 + .42 * _wave(p) - .16
    return k.step(-.06, .10, up)


def _gap(p):
    """Distance to the jagged break at the front."""
    q = p - np.array(BREAK)
    a = np.arctan2(q[:, 1], q[:, 0])
    r = .165 + .030 * np.sin(a * 3 + .5) + .020 * np.sin(a * 7 + 1.0)
    return np.sqrt((q[:, 0] / 1.18) ** 2 + (q[:, 1] / .86) ** 2 + (q[:, 2] * .62) ** 2) - r


def nucleus(p):
    d = _stone(p)
    for f, c in _knobs:
        d = k.su(d, f(p - np.array(c)), .025)
    for c, r in _pits:
        d = k.ss(d, np.linalg.norm(p - np.array(c), axis=1) - r, .018)
    d = d - _frost(p) * (.012 + .005 * np.sin(p[:, 0] * 60 + p[:, 2] * 20))
    return k.ss(d, _gap(p), .010)


def _paint(p):
    e = .012
    n = np.stack([_stone(p + np.eye(3)[i] * e) - _stone(p - np.eye(3)[i] * e) for i in range(3)], -1)
    light = np.clip(.5 + .5 * (n[:, 1] / (np.linalg.norm(n, axis=1) + 1e-9)), 0, 1)
    c = np.outer(1 - light, ROCK) + np.outer(light, ROCK_HI)
    f = _frost(p)
    c = k.mix(c, np.outer(1 - light, FROST_LO) + np.outer(light, FROST), k.step(.35, .65, f))
    for q, r in _pits:
        c = k.mix(c, np.tile(ROCK * .8, (len(p), 1)), .6 * k.step(r * 1.15, r * .7, np.linalg.norm(p - np.array(q), axis=1)))
    g = _gap(p)
    c = k.mix(c, np.tile(CYAN, (len(p), 1)), k.step(.030, .006, g))
    return k.mix(c, np.tile(DEEP, (len(p), 1)), k.step(.004, -.03, g))


def cluster(b, bone, at, spots, role=PAINTED, base="8CCFE6", tip="FFFFFF"):
    """Crystals: (point, direction, length, radius) each."""
    for p, d, ln, r in spots:
        m = tr(*p) @ Vector(d).to_track_quat('Z', 'Y').to_matrix().to_4x4()
        b.add(k.crystal(ln, r, 6 if r > .03 else 5, .0, .12 if r > .03 else 0), role, bone, at=at, local=m, color=k.fade(base, tip, 0, ln * .8), flat=True)


def core(b):
    s = b.bone("head")
    # The front gets the most columns, where the break is.
    yaws = [lerp(-62, 62, i / 46) for i in range(46)] + [lerp(62, 298, i / 46) for i in range(46)]
    pitches = [-82, -72, -63, -55, -48, -42, -37, -32.5, -28.5, -25, -22, -19] + [-16 + 2.9 * i for i in range(14)] + [25, 28.5, 32, 36, 40, 45, 50, 56, 63, 72, 82]
    b.add(k.sculpt(nucleus, (0, 0, 0), yaws, pitches, .75), PAINTED, s, at="head", color=k.paint(_paint))
    # The heart inside the break, ringed by crystals.
    b.add(vm.ellipsoid(.150, .118, .060, 16, 10), CRACK, s, at="head", local=tr(.015, .005, .215), ao=False)
    inner = []
    for i in range(11):
        a = 2 * math.pi * i / 11 + .2
        r = (.150, .118, .135)[i % 3]
        inner.append(((.015 + r * 1.12 * math.cos(a), .005 + r * .80 * math.sin(a), .235), (-.55 * math.cos(a), -.50 * math.sin(a), 1.0), (.105, .075, .090)[i % 3], (.024, .018, .021)[i % 3]))
    cluster(b, s, "head", inner, base="54C4DD", tip="EFFCFF")
    # Fissures running back from it.
    for path in ([(-27, 8), (-37, 15), (-44, 11), (-56, 20), (-70, 17), (-84, 26)], [(29, 5), (40, -3), (51, 3), (64, -6), (80, -2), (95, -10)],
                 [(8, -22), (14, -33), (7, -42), (16, -54)], [(-16, -20), (-27, -29), (-35, -27), (-47, -38)], [(14, 24), (24, 34), (20, 44), (32, 54)],
                 [(51, 3), (57, 14), (68, 19)], [(-44, 11), (-50, 0), (-62, -6)]):
        pts = [k.on_field(nucleus, (0, 0, 0), y, q, .002, .7)[0] for y, q in path]
        n = len(pts)
        b.add(vm.tube(pts, .014, 5, [lerp(.017, .006, i / (n - 1)) for i in range(n)]), CRACK, s, at="head", ao=False)
    # Crown: long crystals swept back off the top and sides.
    crown = []
    for yaw, pitch, ln, r in ((150, 58, .40, .058), (205, 50, .34, .050), (115, 48, .30, .046), (250, 40, .28, .044), (175, 32, .36, .052), (95, 26, .22, .036), (268, 18, .24, .038),
                              (60, 56, .20, .034), (-45, 58, .22, .036), (140, 10, .24, .040), (222, 6, .26, .040), (20, 66, .17, .030), (190, -18, .22, .038), (160, 74, .24, .040)):
        p, d = k.on_field(nucleus, (0, 0, 0), yaw, pitch, -.035, .7)
        crown.append((p, d * .75 + Vector((0, .12, -.85)), ln, r))
    cluster(b, s, "head", crown)
    # Team ring: a lit band with stones of ice riding it.
    ring = tr(0, -.045, 0) @ rot(x=8, z=-6)
    b.add(vm.torus(.452, .020, 40, 7, .8), "team", s, at="head", local=ring, ao=False)
    for i, deg in enumerate((25, 78, 130, 168, 214, 262, 305, 342)):
        a = math.radians(deg)
        st = k.cut_stone(50 + i, 10, (.036, .028, .034), .15, .004)
        yw, pt = k.turn(8, 5, 62)
        b.add(k.sculpt(st, (0, 0, 0), yw, pt, .08), PAINTED, s, at="head", local=ring @ tr(.462 * math.sin(a), .006, .462 * math.cos(a)), color=k.fade("6FA9C4", "F3FBFF", -.03, .03, 1))


def tow(b):
    """The tow chain, frozen in at the top link; it hangs from its own pivot."""
    t = b.bone("_tow")
    b.add(vm.moved(vm.torus(.040, .011, 12, 5), vm.scl(.75, 1, 1.2)), STEEL, t, at="_tow", local=rot(x=90))
    y, z = -.062, -.012
    for i in range(5):
        b.add(vm.moved(vm.torus(.030, .0095, 10, 5), vm.scl(.72, 1, 1.25)), STEEL, t, at="_tow", local=tr(0, y, z) @ rot(x=10) @ rot(y=90 * ((i + 1) % 2)) @ rot(x=90))
        y -= .052
        z -= .010
    hook = [(0, .055, 0), (0, .015, 0), (.004, -.02, .012), (.004, -.062, .030), (.002, -.092, .008), (0, -.084, -.030), (0, -.050, -.044)]
    b.add(vm.tube([Vector(p) + Vector((0, y - .012, z)) for p in hook], .015, 7, [.012, .014, .017, .019, .018, .014, .007]), STEEL, t, at="_tow")
    b.add(k.block(.060, .042, .016, .004), ORANGE, t, at="_tow", local=tr(.020, -.115, -.010) @ rot(y=30, z=14), flat=True)


def tail(b):
    yw, pt = k.turn(14, 8, 72)
    for i in range(9):
        name = "_tail_bits[%d]" % i
        s = b.bone(name)
        r = .168 - i * .0135
        off = Vector((.08 * math.sin(i * 2.1), .07 * math.cos(i * 1.7), -.05))
        field = k.cut_stone(100 + i * 7, 13, (r * .86, r * .74, r * 1.12), .2, r * .05)
        b.add(k.sculpt(field, (0, 0, 0), yw, pt, r * 1.8), PAINTED, s, at=name, local=tr(*off) @ rot(y=i * 37.0),
              color=k.fade("4A5B72" if i < 5 else "7FB4CC", "F3FBFF", -r * .35, r * .30, 1))
        spots = []
        for j in range(4 if i < 6 else 3):
            a = j * 1.9 + i * 1.1
            d = Vector((math.cos(a) * .55, math.sin(a) * .55 + .15, -1.0))
            spots.append((off + Vector((math.cos(a) * r * .55, math.sin(a) * r * .48, -r * .15)), d, r * (1.9 - .25 * j), r * (.27 - .03 * j)))
        cluster(b, s, name, spots)


def shards(b):
    for name, side in (("hand_r", -1.0), ("hand_l", 1.0)):
        s = b.bone(name)
        m = rot(z=25 * side)
        yw, pt = k.turn(14, 8, 72)
        cuff = k.cut_stone(200 + int(side), 14, (.098, .088, .092), .16, .007)
        b.add(k.sculpt(cuff, (0, 0, 0), yw, pt, .2), PAINTED, s, at=name, local=m @ tr(0, 0, -.070), color=k.fade("3E4C62", "EAF7FD", -.045, .045, 1))
        b.add(k.crystal(.33, .066, 6, 0, .12), PAINTED, s, at=name, local=m @ tr(0, 0, -.070), color=k.fade("6CC5DE", "FFFFFF", .05, .28), flat=True)
        claws = []
        for a in (20, 140, 260):
            c, q = math.cos(math.radians(a)), math.sin(math.radians(a))
            claws.append((m @ Vector((c * .062, q * .058, -.030)), (m @ Vector((c * .30, q * .30, 1.0))) - (m @ Vector((0, 0, 0))), .185, .032))
            b.add(vm.tube([m @ Vector((c * .052 + q * w, q * .050 - c * w, z)) for z, w in ((-.02, .034), (.045, .040), (.100, .030))], .011, 5, [.012, .010, .004]),
                  "var:_shard_mat", s, at=name, ao=False)
        cluster(b, s, name, claws)
        back = [(m @ Vector((x, y, -.110)), (m @ Vector((x * 6, y * 6 + .2, -1.0))) - (m @ Vector((0, 0, 0))), ln, .026) for x, y, ln in ((.03, .04, .16), (-.04, .02, .13), (.0, -.04, .11))]
        cluster(b, s, name, back)


def build(b: vm.Build):
    for i in range(9):
        b.keep_part("_streamers[%d]" % i)
    b.keep_part("_coma")
    core(b)
    tow(b)
    tail(b)
    shards(b)
