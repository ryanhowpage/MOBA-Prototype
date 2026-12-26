"""Letters, paper birds, lanterns, open hands and feathered wings for the
Winter Lights Flagships. Everything takes a pen (Skin.on) and a place."""

import math

import vm
from vm import Vector, lerp, rot, scl, smoothstep, tr
from voyagers import o6kit as k

from skins import _night_wings as nw


def envelope(pen, m, w=.15, paper="F6E8C8", flap="E2CC9C", seal="D8642C", stripes=("3A4C78", "E07A3A"), glow=False):
    """A sealed letter in the XY plane, facing +Z. `glow`: made of light."""
    h = w * .66
    if glow:
        pen.add(k.bar(w, h, .012), paper + "g", m)
        pen.add(vm.tube([(-w * .5, h * .5, .008), (0, -h * .08, .010), (w * .5, h * .5, .008)], w * .030, 3), flap + "bn", m)
        pen.add(vm.cylinder(w * .13, w * .11, .024, 7), seal + "g", m @ tr(0, -h * .06, -.012) @ rot(x=90))
        return
    pen.add(k.block(w, h, .012, .002), paper, m, flat=True)
    pen.add(k.shard([(-w * .49, h * .49, .004), (w * .49, h * .49, .004), (0, -h * .10, .004), (-w * .40, h * .46, .011), (w * .40, h * .46, .011), (0, -h * .02, .014)], 0), flap, m, flat=True)
    if stripes:
        n = 6
        for i in range(n):
            x = lerp(-w * .43, w * .43, i / (n - 1))
            pen.add(k.bar(w * .085, h * .10, .016), stripes[i % 2] + "n", m @ tr(x, -h * .42, 0) @ rot(z=-14))
    pen.add(vm.cylinder(w * .10, w * .085, .020, 7), seal + "n", m @ tr(0, -h * .08, .006) @ rot(x=90))


def crane_body(pen, m, s, paper, shade, eye=None):
    """A folded paper crane flying along +Z, without its wings."""
    # Body: a keel with a peaked back; neck and tail are long folded spikes.
    pen.add(k.shard([(0, .045 * s, 0), (.045 * s, .02 * s, 0), (-.045 * s, .02 * s, 0), (0, -.055 * s, .01 * s), (0, .02 * s, .10 * s), (0, .02 * s, -.10 * s)], 0), paper, m, flat=True)
    pen.add(k.shard([(.022 * s, .0, .05 * s), (-.022 * s, 0, .05 * s), (0, -.03 * s, .05 * s), (0, .04 * s, .07 * s), (.006 * s, .17 * s, .19 * s), (-.006 * s, .17 * s, .19 * s), (0, .16 * s, .175 * s)], 0), shade, m, flat=True)
    pen.add(k.shard([(.014 * s, .172 * s, .185 * s), (-.014 * s, .172 * s, .185 * s), (0, .190 * s, .185 * s), (0, .115 * s, .275 * s), (0, .150 * s, .19 * s)], 0), paper, m, flat=True)
    pen.add(k.shard([(.022 * s, .0, -.05 * s), (-.022 * s, 0, -.05 * s), (0, -.03 * s, -.05 * s), (0, .04 * s, -.06 * s), (0, .16 * s, -.25 * s)], 0), shade, m, flat=True)


def crane_wing(pen, m, s, side, paper, shade):
    """One wing from its root out along `side` X: two folds."""
    q = side
    a = [(0, 0, .085 * s), (0, 0, -.085 * s), (.17 * q * s, .035 * s, .070 * s), (.17 * q * s, .035 * s, -.060 * s), (.09 * q * s, .035 * s, 0)]
    pen.add(k.shard(a + [(x, y - .008, z) for x, y, z in a], 0), paper, m, flat=True)
    b = [(.17 * q * s, .035 * s, .070 * s), (.17 * q * s, .035 * s, -.060 * s), (.37 * q * s, .0, -.055 * s), (.25 * q * s, .035 * s, .01 * s)]
    pen.add(k.shard(b + [(x, y - .008, z) for x, y, z in b], 0), shade, m, flat=True)


def lantern(pen, m, s, metal="C8923C", light="FFC860", sides=6, dark="4A3420"):
    """A storm lantern hanging from the origin."""
    pen.add(vm.moved(vm.torus(.030 * s, .006 * s, 10, 4), rot(x=90)), metal + "m", m @ tr(0, -.030 * s, 0))
    pen.add(vm.lathe([(.030 * s, -.055 * s), (.070 * s, -.085 * s), (.092 * s, -.100 * s), (.088 * s, -.112 * s)][::-1], sides), metal + "m", m, flat=True)
    pen.add(vm.lathe([(.060 * s, -.260 * s), (.072 * s, -.185 * s), (.060 * s, -.110 * s)], sides), light + "g", m, flat=True)
    for i in range(sides):
        a = 2 * math.pi * i / sides
        x, z = math.cos(a), math.sin(a)
        pen.add(vm.tube([(x * .064 * s, -.262 * s, z * .064 * s), (x * .080 * s, -.185 * s, z * .080 * s), (x * .066 * s, -.108 * s, z * .066 * s)], .0075 * s, 3), metal + "m", m)
    pen.add(vm.lathe([(.055 * s, -.300 * s), (.082 * s, -.285 * s), (.080 * s, -.262 * s)], sides), dark, m, flat=True)


def hand(pen, m, s, color, lace=None):
    """An open hand of light in the XY plane, fingers up (+Y), palm to +Z."""
    parts = [vm.moved(vm.ellipsoid(.040 * s, .050 * s, .016 * s, 8, 5), tr(0, .050 * s, 0))]
    for x, ln, lean in ((-.030, .085, -9), (-.010, .100, -3), (.011, .094, 3), (.030, .074, 10)):
        d = Vector((math.sin(math.radians(lean)), math.cos(math.radians(lean)), 0))
        p = Vector((x, .085, 0)) * s
        parts.append(vm.tube([p, p + d * ln * .55 * s, p + d * ln * s], .010 * s, 5, [.0115 * s, .0105 * s, .005 * s]))
    parts.append(vm.tube([Vector((.030, .035, .004)) * s, Vector((.062, .065, .012)) * s, Vector((.074, .100, .014)) * s], .011 * s, 5, [.014 * s, .011 * s, .005 * s]))
    parts.append(vm.moved(vm.lathe([(.024 * s, -.03 * s), (.022 * s, .012 * s)], 7), tr(0, 0, 0)))
    pen.add(vm.merge(*parts), color, m)
    if lace:
        pen.add(vm.torus(.028 * s, .008 * s, 9, 4), lace, m @ tr(0, -.018 * s, 0))


def feathered(pen, side, tiers, m=None, back=True, arm=None):
    """A bird's wing from its root, spread along `side` X in the XY plane.
    tiers: from the longest feathers to the shortest, each (count, first angle,
    last angle (0 straight out, 90 up), first and last length, width, root arc
    [(x, y) from, to], paint(length) or color, z)."""
    m = m or tr(0, 0, 0)
    flip = scl(side, 1, 1)
    for n, a0, a1, l0, l1, w, (p0, p1), color, z in tiers:
        for i in range(n):
            t = i / max(n - 1, 1)
            ln, a = lerp(l0, l1, t), lerp(a0, a1, t)
            at = Vector((lerp(p0[0], p1[0], t), lerp(p0[1], p1[1], t), z + .004 * (i % 2)))
            f = nw.feather(ln, w, bend=-.05 * ln, cup=.10, ridge=.08, thick=.010)
            pen.add(vm.moved(f, flip @ tr(*at) @ rot(z=a + 90)), color(ln) if callable(color) else color, m)
    if arm:
        pts, r, col = arm
        pen.add(vm.tube([Vector((x * side, y, z)) for x, y, z in pts], r, 7, [r * lerp(1.15, .5, i / (len(pts) - 1)) for i in range(len(pts))]), col, m)


def bow(pen, m, s, color, dark):
    """A ribbon tied in a bow, facing +Z."""
    for q in (1, -1):
        pen.add(k.shard([(0, .018 * s, .02 * s), (0, -.018 * s, .02 * s), (.10 * s * q, .055 * s, .01), (.10 * s * q, -.045 * s, .01), (.055 * s * q, .0, .05 * s), (.05 * s * q, 0, -.01)], 0), color, m, flat=True)
        pen.add(k.shard([(0, 0, .015 * s), (.03 * s * q, 0, .015 * s), (.045 * s * q, -.16 * s, .01), (.10 * s * q, -.145 * s, .01), (.05 * s * q, -.08 * s, .03 * s)], 0), dark, m, flat=True)
    pen.add(vm.ellipsoid(.024 * s, .026 * s, .024 * s, 7, 4), dark, m @ tr(0, 0, .022 * s))
