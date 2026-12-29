"""Ice Palace (Deep Space): Albedo.

Winter built him a house. His four reflectors are the palace towers, tall
lancets of cut ice in white tracery (`_panel_nodes`, so they still wrap round
him and wheel). A rose window stands behind the helm (`_rose`), the great
shield is one thick pane under a snowflake, a crown of ice sits on the helm,
and snow has settled on both shoulders with icicles under it.
"""

import math

import vm
from skinkit import Skin, rgb
from skins import _ice as ice
from vm import Vector, lerp, rot, tr
from voyagers import o6kit as k

FRAME, SHADE = "F4FBFF", "B9D6EA"


def lancet(w, h):
    """A pointed arch, from its foot up."""
    pts = [(-w, 0), (w, 0)]
    for i in range(6):
        t = i / 5
        pts.append((w * math.cos(t * math.pi / 2) ** .8 if t < 1 else 0, h * .62 + h * .38 * math.sin(t * math.pi / 2) ** 1.15))
    left = [(-x, y) for x, y in pts[2:-1]][::-1]
    return pts + left


def tower(s, i):
    """One tower of the palace, leaning out like a hand of cards."""
    off = i - 1.5
    h, w = (.84, 1.10, 1.10, .84)[i], .118
    pen = s.on("_panel_nodes[%d]" % i)
    m = rot(z=-off * 9) @ tr(0, -.05, 0)
    # The pane: faceted, deep blue at the foot and white at the point.
    pane = [(x * .86, y * .97 + .012, -.012) for x, y in lancet(w, h)] + [(x * .5, lerp(.10, h * .80, (y / h)), .030) for x, y in lancet(w, h)]
    pane += [(x * .5, lerp(.10, h * .80, (y / h)), -.042) for x, y in lancet(w, h)]
    ice.bright(pen, k.shard(pane, 0), ice.fade("2F86CE", "E4F9FF", 0, h * .9), m, flat=True)
    # White stone tracery round it, a mullion and two arches.
    edge = [(x, y, -.006) for x, y in lancet(w, h)]
    ice.bright(pen, k.sweep(edge, (0, 0, 1), [(.020, -.012), (.020, .012), (-.020, .012), (-.020, -.012)], close=True), ice.fade(SHADE, FRAME, 0, h * .5), m, flat=True)
    pen.add(vm.tube([(0, .02, .034), (0, h * .60, .036)], .010, 4), FRAME + "n", m)
    for q in (1, -1):
        pen.add(vm.tube([(0, h * .52, .036), (w * .32 * q, h * .66, .034), (w * .62 * q, h * .60, .020), (w * .92 * q, h * .44, .004)], .008, 4), FRAME + "n", m)
    pen.add(vm.moved(ice.snowflake(.062, .007, .016, ((.45, .34),), bevel=0), tr(0, h * .72, .036)), FRAME + "n", m, flat=True)
    # A finial, two side spires and the light at its foot.
    ice.crystal(pen, m @ Vector((0, h - .03, -.006)), (off * -.0, 1, 0), .17, .030, "8FD4F6", "FFFFFF", 6)
    for q in (1, -1):
        ice.crystal(pen, m @ Vector((w * q, h * .56, -.006)), (.10 * q, 1, 0), .20, .026, "7CC8F2", "FFFFFF", 5, w=0)
    pen.add(k.block(w * 2 + .05, .075, .075, .010), SHADE, m @ tr(0, -.01, 0), flat=True)
    pen.add(k.block(w * 2 + .056, .030, .082, .006), "team", m @ tr(0, -.01, 0), flat=True)


def rose(s):
    """The rose window: eight petals of glass in a white wheel."""
    pen = s.on("_rose")
    r = .285
    ring = lambda q, n=32: [(q * math.sin(2 * math.pi * i / n), q * math.cos(2 * math.pi * i / n), 0) for i in range(n)]
    ice.bright(pen, k.sweep(ring(r + .028), (0, 0, 1), [(.034, -.026), (.034, .012), (.018, .026), (-.018, .026), (-.034, .012), (-.034, -.026)], close=True), ice.fade(SHADE, FRAME, -r, r * .4), flat=True)
    for i in range(8):
        m = rot(z=45 * i)
        leaf = [(0, .070), (.040, .125), (.068, .200), (.040, .246), (0, .262), (-.040, .246), (-.068, .200), (-.040, .125)]
        pen.add(k.shard([(x, y, -.014) for x, y in leaf] + [(x * .5, .165 + (y - .165) * .55, .020) for x, y in leaf] + [(x * .5, .165 + (y - .165) * .55, -.030) for x, y in leaf], 0),
                ice.fade(*(("1F6FC0", "7CCBF5") if i % 2 else ("4FAEE8", "D6F4FF")), .08, .26), m, flat=True)
        pen.add(vm.tube([(0, .055, .010), (0, .262, .010)], .0085, 4), FRAME + "n", rot(z=45 * i + 22.5))
        # A crocket on the rim between two petals.
        ice.crystal(pen, rot(z=45 * i + 22.5) @ Vector((0, r + .040, 0)), rot(z=45 * i + 22.5) @ Vector((0, 1, 0)), .085 if i % 2 else .12, .020, "8FD4F6", "FFFFFF", 5, w=0)
    pen.add(vm.moved(vm.torus(.062, .013, 16, 6), rot(x=90)), FRAME)
    pen.add(vm.ellipsoid(.052, .052, .030, 12, 6), "DDF6FFg")
    # What holds it: a buttress down to his collar.
    s.on("torso").add(vm.tube([(0, 1.42 - r - .02, -.235), (0, 1.42 - r - .20, -.265), (0, 1.42 - r - .42, -.24)], .030, 6, [.026, .034, .040]), SHADE)


def pane(u, v, lift=0.0):
    """The shield's bowed face: u -1..1 across, v 0 (top) to 1 (point)."""
    w = .365 * (1 - .10 * math.sin(math.pi * min(v * 1.7, 1))) if v < .45 else .365 * (1 - ((v - .45) / .55) ** 1.9) ** .72
    y = .60 - 1.30 * v + (.055 * (1 - abs(u)) if v < .02 else 0)
    return Vector((u * w, y, .075 - .085 * u * u - .05 * (v - .4) ** 2 + lift))


def shield(s):
    pen = s.on("_shield")
    outline = [pane(-1, v) for v in (0, .15, .3, .45, .6, .74, .86, .95)] + [pane(0, 1)] + [pane(1, v) for v in (.95, .86, .74, .6, .45, .3, .15, 0)] + [pane(0, 0) + Vector((0, .06, 0))]
    # One slab of thick clear ice, cut in facets round a flat table.
    front = [p * .74 + Vector((0, 0, .055)) for p in outline]
    ice.bright(pen, k.shard([p + Vector((0, 0, -.03)) for p in outline] + outline + front, .004), ice.fade("2E84CC", "DDF6FF", -.70, .55), flat=True)
    ice.bright(pen, k.sweep(outline, (0, 0, 1), [(.036, -.016), (.036, .010), (.012, .024), (-.020, .024), (-.036, .010), (-.036, -.016)], close=True), ice.fade(SHADE, FRAME, -.6, .1), flat=True)
    # The flake.
    at = tr(0, .045, .108)
    ice.bright(pen, ice.snowflake(.44, .021, .034, ((.34, .20), (.60, .26), (.82, .15)), bevel=0), FRAME, at @ rot(z=30), flat=True)
    pen.add(vm.moved(vm.torus(.085, .014, 6, 5), rot(x=90)), FRAME, at @ tr(0, 0, .006), flat=True)
    pen.add(k.crystal(.06, .055, 6, w=.12), "var:_mirror", at, flat=True)
    # The team's light down both edges and across the back.
    for q in (1, -1):
        line = [pane(q, v) + Vector((.022 * q, 0, .004)) for v in (.03, .15, .3, .45, .6, .74, .86, .95)]
        pen.add(k.sweep(line, (0, 0, 1), [(.030, -.007), (.030, .012), (-.030, .012), (-.030, -.007)]), "team", flat=True)
    # Ice growing off the corners.
    for q in (1, -1):
        p = pane(q, .02)
        for d, ln in (((.75 * q, 1, 0), .20), ((1.2 * q, .35, 0), .13), ((.15 * q, 1, .1), .13)):
            ice.crystal(pen, p, d, ln, .028, "7CC8F2", "FFFFFF", 5, w=0)
    ice.crystal(pen, pane(0, .97), (0, -1, 0), .16, .034, "7CC8F2", "FFFFFF", 6, w=0)


def crown(s):
    pen = s.on("head")
    ring = [(.178 * math.sin(2 * math.pi * i / 24), 0, .205 * math.cos(2 * math.pi * i / 24) - .005) for i in range(24)]
    pen.add(k.sweep(ring, (0, 1, 0), [(.026, -.012), (.026, .012), (-.026, .012), (-.026, -.012)], close=True), FRAME, tr(0, .150, 0), flat=True)
    for i in range(11):
        a = 2 * math.pi * i / 11
        x, z = .182 * math.sin(a), .208 * math.cos(a) - .005
        tall = (.27 if i == 0 else .20 if i % 2 == 0 else .13)
        ice.crystal(pen, (x, .165, z), (x * .9, 1, z * .9), tall, .032 if tall > .15 else .024, "58B2EA", "FFFFFF", 6, w=0)
    pen.add(k.crystal(.030, .026, 6, w=.12), "var:_visor", tr(0, .150, .205), flat=True)


def winter(s):
    """Snow on the shoulders and what drips from it."""
    for name, q in (("arm_l", 1), ("arm_r", -1)):
        pen = s.on(name)
        # Loose, on `_snow_l` and `_snow_r`: it can slide off.
        ice.snow(s.on("_snow_l" if q > 0 else "_snow_r", like=name), [((.045 * q, .185, .02), (.120, .062, .165)), ((.095 * q, .150, .085), (.070, .055, .070)), ((.02 * q, .215, -.045), (.080, .055, .085)), ((.115 * q, .130, -.070), (.055, .050, .075))], cols=22, rows=9)
        ice.icicles(pen, [Vector((.150 * q - .012 * q * abs(i), -.125, .055 * i)) for i in (-2.6, -1.7, -.8, .1, 1.0, 1.9, 2.7)], .20, seed=4 + q)
    torso = s.on("torso")
    ice.icicles(torso, [p for p in ice.oval(-.085, .335, .262, 9, 0, 62, 118)] + [p for p in ice.oval(-.085, .335, .262, 9, 0, -118, -62)], .13, seed=9, r=.013)
    for q in (1, -1):
        ice.cluster(s.on("leg_l" if q > 0 else "leg_r"), (.115 * q, -.60, .03), (q, .8, .1), .15, 4, 20 + q)


def cold(p):
    """His warm grays and leathers go to blue ice and white linen."""
    if not p["role"].startswith("rgb:FFFFFF") or p["color"] is None:
        return
    was = p["color"]

    def color(co):
        c = was(co)
        light = sum(c[:3]) / 3
        if c[2] > c[0] + .03:
            return c
        return tuple(lerp(a, b, min(1, light * 1.25)) for a, b in zip(rgb("24406E"), rgb("F2FAFF")))
    p["color"] = color


def build(b):
    s = Skin(b, __file__)
    s.design["hide"] = []
    s.body(drop=["reflector", "hub", "add@_shield", "ink", "lit@_shield", "glint@_shield"] + list(range(263, 291)) + list(range(318, 324)) + list(range(46, 52)), change=cold)
    for i in range(4):
        tower(s, i)
    rose(s)
    shield(s)
    crown(s)
    winter(s)
