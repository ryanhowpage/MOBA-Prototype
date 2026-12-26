"""Venus Trap, a skin for Bloom: two lobes of a flytrap open behind her
shoulders, small ones snap on stalks, pitcher plants swing from her belt."""

import math

import vm
from skinkit import Skin
from vm import Vector, lerp, rot, tr
from voyagers import o6kit as k

from skins import _wild as w

GREEN, DARK, LIME, PINK, TOOTH = "4A9A3A", "234A1C", "A8D85A", "E8305A", "F2F6C0"


def lobe(s, node, side):
    p = s.on(node)
    lean = rot(z=-24 * side) @ rot(x=-4)
    inside, outside, teeth, hairs, rim = w.trap(.66, .98, side, .30, 10, .22)
    p.add(inside, w.trap_paint(.66), lean)
    p.add(outside, lambda co: w.blend(w.rgb("1F4A1C"), w.rgb("7CC048"), abs(co[0]) / .62), lean)
    p.add(rim, "9AD04A", lean)
    p.add(teeth, TOOTH, lean)
    p.add(hairs, "F6FFB0g", lean)
    # The ribs of its back, the middle one lit in the team's color.
    for v in (-.52, .52):
        pts = [Vector((side * .66 * u * .9, .49 * v * (.55 + .55 * u), -.036 - .198 * math.sin(math.pi * u * .82) * .93 + .09 * u ** 4)) for u in (.04, .25, .5, .75, .95)]
        p.add(vm.tube(pts, .014, 5, [.02, .018, .015, .012, .007]), "2E6A24", lean)
    pts = [Vector((side * .66 * u, 0, -.050 - .198 * math.sin(math.pi * u * .82) + .105 * u ** 4)) for u in [i / 8 for i in range(1, 9)]]
    p.add(vm.ribbon(pts, [(-side * .25 * (1 if q.x * side < .35 else -1), 0, -1) for q in pts], .078, .014), "1C2A18", lean, flat=True)
    p.add(vm.ribbon([q + Vector((0, 0, -.008)) for q in pts], [(0, 0, -1)] * 8, .046, .012), "team", lean)


def snapper(s, stalk, jaw, side):
    """A small trap on a stalk over the shoulder; its top half is the jaw."""
    p = s.on(stalk)
    p.add(w.rope([(0, -.08, 0), (.05 * side, .07, .03), (.12 * side, .17, .06), (.13 * side, .22, .12)], .026, .018, 7), w.fade("1F4A1C", "7CC048", -.08, .22, 1))
    at = tr(.13 * side, .225, .125) @ rot(y=18 * side)
    for node, up in ((stalk, -1), (jaw, 1)):
        q = s.on(node, like=stalk)
        # Its hinge lies across: the lobe's X points forward, its inside at the other half.
        f = at @ rot(x=-28 * up) @ vm.Matrix(((0, 1, 0, 0), (0, 0, -up, 0), (1, 0, 0, 0), (0, 0, 0, 1)))
        inside, outside, teeth, _, rim = w.trap(.17, .20, 1, .34, 5, .07, 6, 9)
        for bm, c in ((inside, w.trap_paint(.17)), (outside, GREEN), (teeth, TOOTH), (rim, LIME)):
            (q.add if bm is outside else lambda *a: w.bare(q, *a))(vm.moved(bm, f), c)


def pitcher(s, node, seed, tone):
    """A pitcher plant hanging from its pivot: jug, curled lip, wings, lid."""
    p = s.on(node)
    prof = [(.016, -.345), (.040, -.335), (.062, -.295), (.070, -.245), (.062, -.180), (.046, -.115), (.044, -.085), (.058, -.055)]
    lo, hi = tone

    def color(co):
        c = w.blend(w.rgb(lo), w.rgb(hi), (co[1] + .34) / .26)
        spot = math.sin(co[0] * 95 + seed) * math.sin(co[1] * 70 + seed * 2) * math.sin(co[2] * 95)
        return w.blend(c, w.rgb("A01C40"), vm.smoothstep(.12, .35, spot) * vm.smoothstep(-.30, -.10, co[1]))
    p.add(vm.lathe(prof, 12, cap1=False), color)
    p.add(vm.moved(vm.torus(.056, .015, 14, 6), tr(0, -.052, .004) @ rot(x=-14)), lambda co: w.rgb("E8305A") if math.sin(math.atan2(co[2], co[0]) * 9) > -.2 else w.rgb("7A1030"))
    p.add(vm.moved(vm.cylinder(.050, .050, .006, 12), tr(0, -.066, 0)), "3A0A1C")
    for sx in (-1, 1):
        p.add(vm.tube([(.018 * sx, -.09, .046), (.022 * sx, -.17, .068), (.022 * sx, -.25, .076), (.012 * sx, -.32, .05)], .007, 4), LIME)
    w.bare(p, vm.moved(w.leaf(.125, .12, .30, .15, 5, .55), tr(0, -.03, -.055) @ rot(x=-28)), w.leaf_paint("E8305A", "F28AA0", .125, "7A1030", .12))
    p.add(w.rope([(0, -.040, -.056), (0, .0, -.060), (0, .03, -.03), (0, .035, 0)], .011, .013, 6), DARK)


def build(b):
    s = Skin(b, __file__)
    # Her greenhouse, hood and apron went to the plants; the shoulder leaves replace the short mantle.
    s.body(drop=["mantle", "vine", "hood", "apron", "greenhouse"])
    lobe(s, "_lobe_l", 1)
    lobe(s, "_lobe_r", -1)
    t = s.on("torso")
    # The stem both lobes grow from, rooted in a pot on her back.
    t.add(w.rope([(0, .10, -.21), (0, .30, -.30), (0, .52, -.33), (0, .98, -.35)], .058, .034, 9), w.fade("1F4A1C", "6AB040", .1, 1.0, 1))
    t.add(vm.lathe([(.075, .10), (.115, .14), (.128, .25), (.140, .26), (.140, .30), (.118, .30)], 14), "5A3A24", tr(0, .0, -.215))
    t.add(w.moss(.118, .035, .118, 4), w.moss_paint(), tr(0, .30, -.215))
    t.add(vm.band(.185, .225, .134, .134, 2, .02, 14), "team", tr(0, 0, -.215))
    for i in range(3):
        a = (-38, 180, 38)[i]
        w.bare(t, vm.moved(w.leaf(.24, .13, .5, .2, 6, .7), tr(0, .32, -.25) @ rot(y=180 + a) @ rot(x=-40)), w.leaf_paint(DARK, "8AC84A", .24, "C8E88A", .13))
    # A collar of toothed leaves, two rows deep, closing round her shoulders.
    for row, (n, l, wd, y, r, tip, tone) in enumerate(((8, .36, .24, .715, .13, -12, ("3A7A2E", "7CC84E")), (7, .25, .19, .760, .105, -24, ("5A9A3A", "C8E86A")))):
        for i in range(n):
            a = lerp(38, 322, (i + (.0 if row else 0)) / (n - 1))
            f = tr(math.sin(math.radians(a)) * (r + .03), y, math.cos(math.radians(a)) * r - .01) @ rot(y=a) @ rot(x=tip)
            w.bare(t, vm.moved(w.leaf(l, wd, .60, .22, 7, .7, .008, .16), f), w.leaf_paint(tone[0], tone[1], l, "D8F09A", wd))
    # Red hairs along the collar's front, a sap drop at her throat.
    t.add(vm.ellipsoid(.030, .040, .022, 10, 7), "F6FFB0g", tr(0, .665, .185))
    t.add(vm.torus(.036, .008, 12, 5), "2E6A24", tr(0, .665, .182) @ rot(x=90))
    snapper(s, "_bud_l", "_jaw_l", 1)
    snapper(s, "_bud_r", "_jaw_r", -1)
    for i, tone in enumerate((("5A9A2E", "B8D85A"), ("9AA83A", "E0E07A"), ("5A9A2E", "B8D85A"), ("9AA83A", "E0E07A"))):
        pitcher(s, "_pitchers[%d]" % i, i * 1.7, tone)
    # A crown of three leaves over the helmet, one curled forward like a lash.
    h = s.on("head")
    for a, l, x in ((180, .26, -34), (140, .22, -26), (-140, .22, -26)):
        w.bare(h, vm.moved(w.leaf(l, .15, .55, .25, 6, .7, .007, .12), tr(0, .135, .03) @ rot(y=a) @ rot(x=x)), w.leaf_paint(DARK, "8AC84A", l, "D8F09A", .15))
    h.add(w.flower(.085, 6, -30), lambda co: w.ramp(("7A1030", "E8305A", "FF9AB4"), math.hypot(co[0], co[2]) / .085), tr(0, .145, .02))
    h.add(vm.ellipsoid(.026, .022, .026, 8, 5), "F6FFB0g", tr(0, .165, .02))
    # Vines up both arms and legs, with leaves that lie along them.
    for node, side in (("arm_l", 1), ("arm_r", -1)):
        pts = [(math.sin(a) * .088 * side, -.20 - .062 * i, math.cos(a) * .088) for i, a in enumerate(q * 1.15 for q in range(6))]
        p = s.on(node)
        p.add(w.rope(pts, .013, .009, 5, 3), "2E6A24")
        for i in (1, 3, 5):
            q = Vector(pts[i])
            w.bare(p, vm.moved(w.leaf(.11, .075, .3, .2, 4, .65), w.aim(q, (q.x, .10, q.z))), w.leaf_paint(DARK, LIME, .11))
    for node, side in (("leg_l", 1), ("leg_r", -1)):
        pts = [(math.sin(a) * .098 * side, -.30 - .062 * i, math.cos(a) * .104 + .008) for i, a in enumerate(q * 1.0 for q in range(7))]
        p = s.on(node)
        p.add(w.rope(pts, .015, .010, 5, 3), "2E6A24")
        for i in (0, 2, 4, 6):
            q = Vector(pts[i])
            w.bare(p, vm.moved(w.leaf(.13, .085, .3, .2, 4, .65), w.aim(q, (q.x, .09, q.z))), w.leaf_paint(DARK, LIME, .13))
