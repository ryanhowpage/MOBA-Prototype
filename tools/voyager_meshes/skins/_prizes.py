"""Fairground pieces for Claw Machine: plush toys, bulbs, prize balls, scallops
and the three-finger claw."""

import math

import vm
from skins import _islands as isle
from vm import Vector, lerp, rot, scl, smoothstep, tr
from voyagers import o6kit as k


def bear(pen, m, h, fur="C98A4E", light="F2D2A0", dark="3A2418", bow=None, press=False):
    """A sitting plush bear about `h` tall, looking along +Z. Pressed against
    glass it has its paws up and its nose flat."""
    at = lambda *p: m @ tr(*[q * h for q in p])
    e = lambda r, u=9, v=6: vm.ellipsoid(r[0] * h, r[1] * h, r[2] * h, u, v)
    z = .55 if press else 1.0
    pen.add(vm.merge(vm.moved(e((.27, .27, .22 * z)), at(0, .27, 0)), vm.moved(e((.25, .22, .21 * z), 11, 7), at(0, .68, .02))), fur + "b", ao=False)
    for q in (-1, 1):
        pen.add(e((.090, .090, .050)), fur + "b", at(.19 * q, .87, 0))
        isle.plain(pen, e((.055, .055, .030), 7, 4), light, at(.19 * q, .87, .034), bright=True, ao=False)
        arm = at(.27 * q, .60 if press else .40, .10 * z) @ rot(z=(-150 if press else -40) * -q, x=-20)
        pen.add(vm.merge(vm.moved(e((.075, .15, .075), 8, 5), arm), vm.moved(e((.10, .10, .15 * z), 8, 6), at(.17 * q, .10, .20 * z))), fur + "b", ao=False)
        isle.plain(pen, e((.060, .060, .018), 7, 4), light, at(.17 * q, .10, .345 * z), bright=True, ao=False)
        if press:
            isle.plain(pen, e((.060, .060, .018), 7, 4), light, at(.335 * q, .74, .115), bright=True, ao=False)
        isle.plain(pen, e((.026, .030, .018), 6, 4), dark, at(.095 * q, .72, .195 * z + .016), bright=True, ao=False)
    isle.plain(pen, e((.105, .085, .070 * z), 8, 5), light, at(0, .63, .185 * z), bright=True, ao=False)
    isle.plain(pen, e((.036, .026, .022), 6, 4), dark, at(0, .665, .245 * z + .006), bright=True, ao=False)
    isle.plain(pen, e((.15, .16, .05), 8, 5), light, at(0, .27, .19 * z), bright=True, ao=False)
    if bow:
        for q in (-1, 1):
            isle.plain(pen, e((.085, .055, .035), 6, 4), bow, at(.075 * q, .47, .20 * z) @ rot(z=20 * q), bright=True, ao=False)


def bunny(pen, m, h, fur="FFD6E4", light="FFFFFF"):
    at = lambda *p: m @ tr(*[q * h for q in p])
    e = lambda r, u=9, v=6: vm.ellipsoid(r[0] * h, r[1] * h, r[2] * h, u, v)
    pen.add(vm.merge(vm.moved(e((.24, .25, .22)), at(0, .22, 0)), vm.moved(e((.23, .20, .20)), at(0, .56, .03)),
                     *[vm.moved(e((.060, .20, .040), 7, 5), at(.10 * q, .85, -.01) @ rot(z=-9 * q)) for q in (-1, 1)],
                     *[vm.moved(e((.085, .080, .13), 7, 5), at(.15 * q, .07, .18)) for q in (-1, 1)]), fur + "b", ao=False)
    for q in (-1, 1):
        isle.plain(pen, e((.030, .13, .018), 6, 4), light, at(.10 * q, .84, .030) @ rot(z=-9 * q), bright=True, ao=False)
        isle.plain(pen, e((.026, .032, .018), 6, 4), "3A2418", at(.085 * q, .59, .215), bright=True, ao=False)
    isle.plain(pen, e((.070, .050, .040), 6, 4), light, at(0, .52, .215), bright=True, ao=False)


def duck(pen, m, h, body="FFD23F", bill="F58A2C"):
    at = lambda *p: m @ tr(*[q * h for q in p])
    e = lambda r, u=9, v=6: vm.ellipsoid(r[0] * h, r[1] * h, r[2] * h, u, v)
    pen.add(vm.merge(vm.moved(e((.30, .24, .38)), at(0, .22, 0)), vm.moved(e((.21, .21, .21)), at(0, .60, .16)), vm.moved(e((.12, .12, .16), 7, 5), at(0, .34, -.33))), body + "b", ao=False)
    isle.plain(pen, e((.13, .045, .12), 7, 4), bill, at(0, .56, .38), bright=True, ao=False)
    for q in (-1, 1):
        isle.plain(pen, e((.026, .034, .018), 6, 4), "3A2418", at(.10 * q, .66, .335), bright=True, ao=False)


def ball(pen, m, r, top, clear="E8F4FFc", band="FFF4DE"):
    """A prize ball: a colored half, a clear half and a seam."""
    half = [(r * math.cos(t), r * math.sin(t)) for t in [math.pi / 2 * i / 6 for i in range(7)]]
    pen.add(vm.lathe([(q, y) for q, y in half[:-1]] + [(.001, r)], 18), top, m)
    pen.add(vm.lathe([(.001, -r)] + [(q, -y) for q, y in reversed(half[:-1])], 18), clear, m)
    pen.add(vm.band(-r * .07, r * .07, r * 1.04, r * 1.04, 2, r * .10, 20), band, m)


def bulbs(pen, spots, r, color="FFE27Ag", rim=None):
    pen.add(vm.merge(*[vm.moved(vm.ellipsoid(r, r, r, 8, 5), tr(*p)) for p in spots]), color)
    if rim:
        pen.add(vm.merge(*[vm.moved(vm.moved(vm.cylinder(r * 1.25, r * 1.1, r * .5, 8), rot(x=90)), tr(*p) @ tr(0, 0, -r * .7)) for p in spots]), rim)


def awning(pen, m, wide, drop, deep, n, colors, thick=.014):
    """A striped valance of `n` round-ended flaps, hanging along X, facing +Z."""
    w = wide / n
    for j, c in enumerate(colors):
        flaps = []
        for i in range(j, n, len(colors)):
            x = (i + .5) * w - wide / 2
            pts = [(w / 2 * math.sin(a), -drop + w * .42 * (1 - math.cos(a))) for a in [math.pi / 2 * (q / 4) for q in range(-4, 5)]]
            flaps.append(vm.moved(vm.slab(pts + [(w / 2, 0), (-w / 2, 0)], thick, .003, 1), tr(x, 0, deep)))
        pen.add(vm.merge(*flaps), c, m, flat=True)


def finger(m, r0=.030, reach=1.0):
    """One bent finger of a prize claw: out from the hub, down, then in."""
    pts = [(0, 0, .03), (0, -.020, .105), (0, -.095, .165), (0, -.200, .170), (0, -.285, .115), (0, -.318, .055)]
    line = isle.smooth([m @ Vector((x * reach, y * reach, z * reach)) for x, y, z in pts], 3)
    n = len(line) - 1
    return vm.tube(line, r0, 7, [r0 * lerp(1, .62, i / n) if i < n else r0 * .25 for i in range(n + 1)])
