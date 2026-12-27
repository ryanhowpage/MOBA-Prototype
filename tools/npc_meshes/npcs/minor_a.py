"""Shardback mite (minor_a) and its leader: a low armored crab whose rust
shell has been split open by nebula crystals. Made by Opus 5.6 (Dec 2026).

A horned front shield, then three lapped back plates with worn, pale lips; a
glowing bed shows in the crack between them and the crystals grow out of it.
The leader has a crown of tall crystals, two great horns and a spiked rim, so
its outline is not its pack's.

Pivots: Body (bob), Eye, Core (glow), leg_*/knee_* (gait), pincer_*/finger_*
(the clack), plate_0..2 (hinged at their front edges, crystals ride on them),
tail, antenna_*, mandible_*.
"""

import math

import numpy as np
import vm
from mathutils import kdtree
from vm import Vector, lerp, rot, smoothstep, tr
from voyagers import o6kit as k

SHELL = "rgb:FFFFFF"   # every painted piece; its colors are in the vertices
RUST_LO, RUST, RUST_HI, WORN = "5E301F", "9C5631", "BF7A48", "E2BC8A"
MEAT_LO, MEAT, BONE, CLAW = "2E2230", "54405A", "E9D8B8", "33262A"
GEM_LO, GEM_HI = "6A35C8", "F4E2FF"


def flat(h):
    c = tuple(k.srgb(h))
    return lambda co: c


def ramp(*stops):
    """Colors by a number: ramp((0, hex), (1, hex), ...)."""
    xs, cs = [s[0] for s in stops], np.array([k.srgb(s[1]) for s in stops])
    return lambda v: tuple(float(np.interp(v, xs, cs[:, i])) for i in range(3))


def along(a, b, *stops):
    """Paint running from point a to point b."""
    a, d = Vector(a), Vector(b) - Vector(a)
    r = ramp(*stops)
    return lambda co: r((Vector(co) - a).dot(d) / d.length_squared)


def hexa(w, h):
    return [(w, 0), (w * .5, h), (-w * .5, h), (-w, 0), (-w * .5, -h), (w * .5, -h)]


def limb(points, sizes, side):
    """A hard-edged shell tube: (half width, half height) at each point."""
    return k.sweep(points, side, [hexa(w, h) for w, h in sizes])


# ---------------------------------------------------------------- the shell

def half(z):
    """Half width and height of the shell over z (Body space)."""
    q = max(0.0, 1.0 - abs(z / .86) ** 2.3)
    return .72 * q ** .5, .33 * q ** .55


def ridges(u):
    return sum(max(0.0, 1 - abs(u - c) / .20) for c in (-.52, 0, .52))


def on_plate(u, t, z0, z1, spread, lift, point, notch=0.0):
    """A plate's outside at u (-1..1 across) and t (0 front, 1 lip)."""
    a, ridge = math.radians(spread) * u, ridges(u)
    end = z1 - point * ridge + notch * max(0.0, 1 - abs(u) / .30) - point * 1.6 * smoothstep(.84, 1.0, abs(u))
    w, h = half(lerp(z0, z1, t))
    up = lift * (t ** 1.7) - .035 * (t == 0) + .062 * ridge * (.35 + .65 * t)
    out = 1.0 + .07 * t * smoothstep(.6, 1.0, abs(u))
    c = math.cos(a)
    return (w + up) * out * math.sin(a), -.02 + (h + up if c > 0 else .22) * c, lerp(z0, end, t)


def lapped(z0, z1, cols, rows, spread, lift, point, notch=0.0, seed=0, thick=.05):
    """A curved back plate from z0 back to z1. Its rear lip flares up, runs to
    `point` deep teeth over three ridges and is notched in the middle."""
    paint = ramp((0, "3E2620"), (.22, "4E2E22"), (.50, RUST), (.80, RUST_HI), (.94, WORN), (1, WORN))
    g, pts = [], []
    for i in range(cols):
        u = lerp(-1, 1, i / (cols - 1))
        row = []
        for j in range(rows):
            t = j / (rows - 1)
            p = on_plate(u, t, z0, z1, spread, lift, point, notch)
            row.append(p)
            band = .10 * math.sin(u * 9 + seed * 2.1 + 3 * t) + .07 * math.sin(u * 21 - seed + t * 7)
            c = np.array(paint(min(1.0, max(0.0, t + band * (1 - t)))))
            c = c * (1.0 - .34 * (1 - ridges(u)) * (t < .86)) * (1.0 - .22 * smoothstep(.55, 1.0, abs(u)) * (t < .8))
            pts.append((p, tuple(np.clip(c, 0, 1))))
        g.append(row)
    kd = kdtree.KDTree(len(pts))
    for n, (p, _) in enumerate(pts):
        kd.insert(p, n)
    kd.balance()
    out, lining = k.shell(g, thick)
    return out, lining, lambda co: pts[kd.find(co)[1]][1]


def plate(b, bone, *a, inside=True, **kw):
    out, lining, color = lapped(*a, **kw)
    b.add(out, SHELL, bone, at="Body", color=color)
    if inside:
        b.add(lining, SHELL, bone, at="Body", color=flat(MEAT_LO), ao=False)


def spike(b, bone, p, d, length, r, tip=BONE, root=RUST, bend=(0, 0, 0), at="Body"):
    """A curved horn from p along d."""
    p, d = Vector(p), Vector(d).normalized()
    pts = [p + d * length * t + Vector(bend) * t * t for t in (0, .35, .7, 1)]
    side = d.orthogonal()
    b.add(limb(pts, [(r * s, r * s) for s in (1, .84, .5, .08)], side), SHELL, bone, at=at, flat=True,
          color=along(p, pts[-1], (0, root), (.35, root), (.6, tip), (1, tip)))


def gem(b, bone, p, d, length, r, glow, seed=0):
    """A crystal growing from p: a painted, faceted one, or a lit one."""
    m = tr(*p) @ Vector(d).to_track_quat('Z', 'Y').to_matrix().to_4x4() @ rot(0, 0, seed * 37)
    b.add(k.crystal(length, r, 6 if r > .06 else 5, 0, .10 if r > .06 else 0), glow or SHELL, bone, at="Body", local=m, flat=True, ao=False,
          color=None if glow else k.fade(GEM_LO, GEM_HI, length * .05, length * .85))


def cluster(b, bone, x, z, y, d, length, r, seed, lit, small=3):
    """One tall crystal, smaller ones leaning off its foot, and the broken
    shell pushed up round them."""
    d = Vector(d).normalized()
    base = Vector((x, y - .07, z))
    gem(b, bone, base, d, length, r, None, seed)
    for i in range(small):
        a = 2 * math.pi * (i + .31 * seed) / small
        o = Vector((math.cos(a), 0, math.sin(a)))
        gem(b, bone, base + o * r * 1.05, d + o * (.55 + .12 * (i % 2)), length * (.62 - .10 * (i % 3)), r * .62, lit if i % 2 == 0 else None, i + seed)
    for i in range(4):
        a = 2 * math.pi * (i + .5) / 4 + seed
        o = Vector((math.cos(a), 0, math.sin(a)))
        c = base + o * r * 2.0 + Vector((0, .045, 0))
        b.add(k.block(.05 + r * .55, .085, .05, .012, (.55, .5)), SHELL, bone, at="Body", flat=True, color=k.fade(RUST, WORN, -.03, .035, 1),
              local=tr(*c) @ rot(0, 90 - math.degrees(a), 0) @ rot(24, 0, (i % 3 - 1) * 14))


# ---------------------------------------------------------------- the animal

def shell(b, leader, lit):
    body = b.bone("Body")
    # The soft body under the plates, ribbed, and a lit bed on its back.
    b.add(vm.loft([(-.72, .30, .15, 2.4, 0, -.01), (-.50, .47, .21, 2.4, 0, .00), (-.18, .62, .27, 2.4, 0, .00), (.16, .64, .28, 2.4, 0, .00),
                   (.46, .52, .23, 2.4, 0, .01), (.66, .34, .16, 2.4, 0, .02)], 12, cap0=.2, cap1=.2),
          SHELL, body, at="Body", local=rot(90, 0, 0), color=lambda co: tuple(k.srgb(MEAT if math.sin(co.y * 34) > -.3 else MEAT_LO)))
    for z in (.225, -.035, -.355):
        pts = []
        for i in range(13):
            u = lerp(-1, 1, i / 12)
            a = math.radians(80) * u
            hw, hh = half(z)
            ridge = sum(max(0.0, 1 - abs(u - c) / .20) for c in (-.52, 0, .52))
            pts.append(((hw + .035) * math.sin(a), -.02 + (hh + .035 + .02 * ridge) * math.cos(a), z - .045 * ridge))
        b.add(vm.tube(pts, .026, 4), lit, body, at="Body", ao=False)

    # Front shield, with its corners drawn back into horns.
    front = (.76, .20, 84, .095, .05)
    plate(b, body, .76, .20, 17, 6, 84, .095, .05, seed=4, thick=.055, inside=False)
    # Light breaks through it in cracks that start at the lip.
    cracks = [[(-.20, .97), (-.27, .78), (-.18, .62), (-.25, .42)], [(.30, .97), (.24, .80), (.33, .66), (.28, .52), (.36, .36)], [(.70, .95), (.64, .74), (.71, .58)]]
    if leader:
        cracks += [[(-.70, .95), (-.66, .70), (-.74, .50)], [(-.27, .78), (-.40, .66), (-.45, .52)], [(.03, .96), (.07, .80), (.0, .66)]]
    for c in cracks:
        pts = [Vector(on_plate(u, t, *front)) for u, t in c]
        b.add(vm.tube(pts, .02, 4, [lerp(.026, .009, i / (len(pts) - 1)) for i in range(len(pts))]), lit, body, at="Body", ao=False)
    for s in (-1, 1):
        spike(b, body, (s * .60, .04, .42), (s * .9, .10, .38), .30 if leader else .24, .085, bend=(-s * .06, .02, .10))
        spike(b, body, (s * .24, .22, .62), (s * .35, .55, .8), .42 if leader else .17, .075 if leader else .055, bend=(-s * .04, .16 if leader else .03, .04))
    # Back plates.
    for i, (z0, z1, lift, notch) in enumerate(((.32, -.06, .105, .13), (.02, -.38, .100, 0), (-.30, -.66, .035, 0))):
        p = b.bone("plate_%d" % i)
        plate(b, p, z0, z1, 17, 5, (92, 92, 88)[i], lift, .06, notch=notch, seed=i)
        w, _ = half((z0 + z1) / 2)
        for s in (-1, 1):
            spike(b, p, (s * (w - .02), .0, z1 + .10), (s, .10, -.55), (.24, .24, .18)[i] * (1.35 if leader else .8), .06, bend=(0, .04, -.03))

    # Crystals: they ride on the plates.
    L = 1.32 if leader else 1.0
    p0, p1, p2 = (b.bone("plate_%d" % i) for i in range(3))
    cluster(b, p1, .02, -.17, .33, (.10, 1, -.16), .70 * L, .105, 0, lit, 4)
    cluster(b, p0, -.33, .08, .28, (-.42, 1, .10), .50 * L, .080, 1, lit)
    cluster(b, p1, .34, -.24, .25, (.50, 1, -.22), .56 * L, .085, 2, lit)
    cluster(b, p2, -.16, -.46, .25, (-.22, 1, -.50), .42 * L, .070, 3, lit, 2)
    if leader:
        cluster(b, p0, .30, .14, .28, (.36, 1, .20), .52, .078, 4, lit, 2)
        cluster(b, p1, -.32, -.26, .26, (-.44, 1, -.20), .66, .085, 5, lit, 2)
        cluster(b, p2, .18, -.50, .23, (.24, 1, -.55), .52, .072, 6, lit, 2)
    # The heart in the notch behind the first plate.
    b.add(k.sculpt(k.cut_stone(5, 16, (.17, .16, .15), .12, .006), (0, 0, 0), *k.turn(10, 6), .4), "part:Core", b.bone("Core"), at="Core",
          local=tr(0, .05, .03), ao=False, flat=True)

    # Tail: two ringed segments and a forked spine.
    t = b.bone("tail")
    b.add(limb([(0, .02, .10), (0, .05, -.05), (0, .03, -.16)], [(.36, .15), (.31, .15), (.20, .10)], (1, 0, 0)), SHELL, t, at="tail", flat=True,
          color=along((0, 0, .1), (0, 0, -.16), (0, RUST_LO), (.6, RUST), (1, WORN)))
    b.add(limb([(0, .02, -.13), (0, .035, -.23), (0, .02, -.30)], [(.19, .09), (.17, .09), (.10, .06)], (1, 0, 0)), SHELL, t, at="tail", flat=True,
          color=along((0, 0, -.13), (0, 0, -.30), (0, RUST_LO), (.6, RUST), (1, WORN)))
    for s in (-1, 1):
        spike(b, t, (s * .07, .02, -.25), (s * .55, .25, -1), .19 if leader else .15, .045, bend=(-s * .02, .06, 0), at="tail")


def _head(p):
    q = k.mirror(p)
    d = k.ell(q, (0, .0, .72), (.30, .17, .24))
    d = k.su(d, k.cap(q, (0, -.05, .80), (.0, -.07, .92), .11, .07), .08)
    d = k.su(d, k.cap(q, (.03, .16, .90), (.24, .20, .80), .040, .045), .05)     # brow
    d = k.su(d, k.ell(q, (.23, .01, .80), (.08, .07, .10)), .06)                 # cheeks
    return k.ss(d, k.ell(q, (.13, .105, .95), (.095, .070, .09)), .03)          # sockets


def _face(p):
    q = k.mirror(p)
    c = np.tile(k.srgb(RUST), (len(p), 1))
    c = k.mix(c, k.srgb(WORN), .8 * k.step(.13, .19, q[:, 1]))
    c = k.mix(c, k.srgb(MEAT_LO), k.step(-.01, -.09, q[:, 1]))
    return k.mix(c, k.srgb("1C1420"), k.step(.03, -.005, k.ell(q, (.13, .105, .95), (.095, .070, .09))))


def head(b):
    body, eye = b.bone("Body"), b.bone("Eye")
    yaws = [lerp(-100, 100, i / 24) for i in range(24)] + [lerp(100, 260, i / 6) for i in range(6)]
    b.add(k.sculpt(_head, (0, .02, .70), yaws, [-75, -55, -38, -24, -12, -3, 4, 10, 16, 22, 29, 38, 52, 72], .5), SHELL, body, at="Body", color=k.paint(_face))
    for s in (-1, 1):
        b.add(vm.ellipsoid(.082, .046, .050, 8, 6), "part:Eye", eye, at="Eye", local=tr(s * .128, -.012, -.005) @ rot(0, s * 16, s * 24), ao=False, flat=True)
        b.add(vm.ellipsoid(.026, .024, .022, 6, 4), "part:Eye", eye, at="Eye", local=tr(s * .235, -.045, -.055), ao=False, flat=True)
        # Mouth hooks.
        m = "mandible_" + ("r" if s > 0 else "l")
        pts = [(0, .01, -.04), (s * .055, -.035, .055), (s * .045, -.065, .135), (-s * .035, -.070, .185)]
        b.add(limb(pts, [(.045, .040), (.045, .038), (.032, .028), (.006, .006)], (0, 1, 0)), SHELL, b.bone(m), at=m, flat=True,
              color=along(pts[0], pts[-1], (0, MEAT), (.4, RUST_LO), (.75, BONE), (1, BONE)))
        # Feelers: jointed, swept out and up.
        a = "antenna_" + ("r" if s > 0 else "l")
        f = b.bone(a)
        pts = [(0, -.02, -.02), (s * .07, .10, .08), (s * .16, .17, .20), (s * .28, .17, .32), (s * .40, .09, .38)]
        b.add(limb(pts, [(.036, .036), (.028, .028), (.023, .023), (.018, .018), (.006, .006)], (0, 0, 1)), SHELL, f, at=a, flat=True,
              color=along(pts[0], pts[-1], (0, RUST_LO), (.6, RUST), (.85, RUST_HI), (1, BONE)))


def legs(b, leader):
    for side, s in (("l", -1), ("r", 1)):
        for i in range(3):
            hip, knee = "leg_%s%d" % (side, i), "knee_%s%d" % (side, i)
            h, n = b.bone(hip), b.bone(knee)
            big = (1.08, 1.0, .94)[i]
            b.add(vm.ellipsoid(.095, .085, .095, 7, 5), SHELL, h, at=hip, color=flat(MEAT_LO))
            pts = [(s * .02, .0, 0), (s * .16, .11, 0), (s * .33, .145, 0), (s * .45, .09, 0)]
            b.add(limb(pts, [(.060 * big, .055 * big), (.088 * big, .078 * big), (.078 * big, .070 * big), (.055, .050)], (0, 0, 1)), SHELL, h, at=hip, flat=True,
                  color=along(pts[0], pts[-1], (0, RUST_LO), (.5, RUST), (.85, RUST_HI), (1, WORN)))
            spike(b, h, (s * .30, .19, 0), (s * .55, 1, 0), .13 if leader else .10, .035, at=hip)
            b.add(vm.ellipsoid(.058, .058, .070, 7, 5), SHELL, n, at=knee, color=flat(MEAT_LO))
            pts = [(s * .0, .035, 0), (s * .085, -.10, 0), (s * .105, -.27, 0), (s * .075, -.43, 0), (s * .035, -.565, 0)]
            b.add(limb(pts, [(.050, .052), (.070 * big, .078 * big), (.055 * big, .062 * big), (.036, .040), (.006, .006)], (0, 0, 1)), SHELL, n, at=knee, flat=True,
                  color=along(pts[0], pts[-1], (0, RUST_HI), (.40, RUST), (.58, RUST_LO), (.66, CLAW), (1, CLAW)))
            spike(b, n, (s * .13, -.17, 0), (s, -.25, 0), .09, .030, at=knee)


def claws(b, leader):
    body = b.bone("Body")
    for side, s in (("l", -1), ("r", 1)):
        pin, fin = "pincer_" + side, "finger_" + side
        p, f = b.bone(pin), b.bone(fin)
        g = 1.12 if leader else 1.0
        # Arm out from under the shield, and the wrist it turns on.
        pts = [(s * .30, -.10, .44), (s * .42, -.09, .62), (s * .36, -.05, .78)]
        b.add(limb(pts, [(.08, .07), (.095, .085), (.07, .065)], (0, 1, 0)), SHELL, body, at="Body", flat=True, color=along(pts[0], pts[2], (0, MEAT_LO), (.5, RUST_LO), (1, RUST)))
        b.add(vm.ellipsoid(.085, .085, .085, 8, 6), SHELL, p, at=pin, color=flat(MEAT))
        # Palm and the fixed inner jaw in one curved piece.
        pts = [(0, 0, .00), (s * .015, .01, .10), (-s * .005, .015, .21), (-s * .050, .010, .33), (-s * .055, 0, .45), (-s * .005, -.005, .56)]
        b.add(limb(pts, [(.075 * g, .085 * g), (.135 * g, .125 * g), (.130 * g, .105 * g), (.085 * g, .062 * g), (.055 * g, .042 * g), (.006, .006)], (0, 1, 0)), SHELL, p, at=pin, flat=True,
              color=along(pts[0], (0, 0, .56), (0, RUST_LO), (.18, RUST), (.42, RUST_HI), (.62, RUST), (.72, BONE), (1, BONE)))
        for z, w in ((.30, .035), (.385, .032)):
            b.add(limb([(-s * .03, .01, z), (s * .025, .01, z + .012)], [(w, w), (.004, .004)], (0, 1, 0)), SHELL, p, at=pin, flat=True, color=flat(BONE))
        spike(b, p, (0, .10, .13), (s * .25, 1, .15), .12 if leader else .085, .04, at=pin)
        # The outer finger swings open from its hinge.
        b.add(vm.ellipsoid(.070 * g, .075 * g, .070 * g, 8, 6), SHELL, f, at=fin, color=flat(MEAT_LO))
        pts = [(s * .01, .0, .02), (s * .085, .005, .13), (s * .115, .005, .25), (s * .080, 0, .37), (-s * .010, -.01, .47)]
        b.add(limb(pts, [(.065 * g, .055 * g), (.085 * g, .062 * g), (.070 * g, .052 * g), (.045 * g, .036 * g), (.006, .006)], (0, 1, 0)), SHELL, f, at=fin, flat=True,
              color=along((0, 0, 0), (0, 0, .47), (0, RUST), (.4, RUST_HI), (.6, RUST), (.72, BONE), (1, BONE)))


def build(b):
    leader = b.id.endswith("_leader")
    lit = "part:" + b.path("Body") + "/11"
    shell(b, leader, lit)
    head(b)
    legs(b, leader)
    claws(b, leader)
