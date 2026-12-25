"""Falconer (Orbit): Kite."""

import vm
from skinkit import Skin, shape
from vm import Vector


def build(b):
    s = Skin(b, __file__)
    s.body(drop=["drone"])
    s.draft()
    for i, node in enumerate(("1/0", "2/0", "3/0")):
        falcon(s.on(node), ("8A6A4A", "6E5A4C", "A07A4E")[i])


def falcon(pen, coat):
    """A falcon on the glide in place of a drone, nose along X."""
    dark, pale = "4A3424", "F2E9DA"
    pen.add(vm.tube([Vector(p) for p in ((-.17, -.005, 0), (-.06, -.015, 0), (.06, 0, 0), (.14, .025, 0))], .06, 10, [.022, .056, .06, .042]), coat)
    pen.add(vm.moved(vm.ellipsoid(.05, .035, .042, 10, 6), vm.tr(.05, -.032, 0)), pale + "n")
    pen.add(vm.moved(vm.ellipsoid(.05, .045, .045, 12, 8), vm.tr(.165, .035, 0)), pale)
    pen.add(vm.moved(vm.ellipsoid(.042, .026, .04, 10, 6), vm.tr(.155, .062, 0)), dark + "n")
    beak, flat = shape("gem", (.018, .02, .05, 6))
    pen.add(beak, "F2B03A", vm.tr(.21, .025, 0) @ vm.rot(0, 0, -115), flat)
    for side in (1, -1):
        pen.add(vm.ellipsoid(.01, .01, .01, 6, 4), "FFE27Ag", vm.tr(.185, .045, side * .036))
        # Two layers of feathers: a dark flight edge under a coat of the body's color.
        for pts, color, low in (
                ([(.07, 0), (.085, .16), (.02, .33), (-.02, .31), (-.035, .255), (-.06, .25), (-.07, .19), (-.095, .18), (-.10, .10), (-.12, .06), (-.09, 0)], dark, .0),
                ([(.07, 0), (.088, .16), (.03, .30), (.0, .2), (-.045, .1), (-.05, 0)], coat, .012)):
            wing, flat = shape("poly", (pts, .014))
            flat_down = vm.rot(-90, 0, 0) if side < 0 else vm.rot(90, 0, 0)
            pen.add(wing, color, vm.tr(0, .02 + low, side * .03) @ vm.rot(-side * 16, 0, 0) @ flat_down, flat)
        leg = vm.tube([Vector(p) for p in ((-.01, -.05, side * .025), (-.045, -.085, side * .025), (-.02, -.1, side * .025))], .009, 6)
        pen.add(leg, "F2B03A")
    fan, flat = shape("poly", ([(0, .02), (-.05, .045), (-.17, .075), (-.18, .025), (-.19, 0), (-.18, -.025), (-.17, -.075), (-.05, -.045), (0, -.02)], .012))
    pen.add(fan, dark, vm.tr(-.13, -.002, 0) @ vm.rot(90, 0, 0), flat)
