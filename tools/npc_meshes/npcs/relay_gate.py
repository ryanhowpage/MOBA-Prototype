"""Relay Gate: a ring portal of weathered alloy, older than the station round
it. Made by Opus 5.6 (Dec 2026).

A dark hex plinth carries six deck stones; the gate's light shows in the gaps
between them and in four lantern posts. Two pylons on the side corners each
split into a front and a back tine that pin the ring between them, and a
spire hovers over each. The ring is eight armored arcs with lit runes, held by
eight clamps whose crystals point into the field, and a toothed dial runs
inside it. Same footprint and height as before (3.5 m dais, ring axis at
3.1 m, field 1.97 m), and front and back match.

Nodes: Body (static), Ring (static; the field hangs on it), Dial (the toothed
inner ring; turn it on its own Z), SpireL and SpireR (the hovering spires;
lift or turn them on their own Y). The field's see-through discs and its
pulsing heart keep drawing.
"""

import math

import vm
from vm import lerp, rot, tr
from voyagers import o6kit as k

from npcs._o6 import dark_trim, flat_tone

PAINT, TRIM = "8C95A7", "707888"  # the look's two paints as they reach the shader
LIGHT = "part:0/2"      # deck gaps, lanterns, spire sockets
RUNE = "part:0/9/1"     # the ring's own light
GEM = "part:0/9/3"      # emitter crystals
STRIP = "part:0/4"      # pylon strips
GOLD = flat_tone("7E6A45", PAINT)
WORN = flat_tone("6A7284", PAINT)
SLATE = flat_tone("4A5162", PAINT)
FLAT = rot(90, 0, 0)    # lays an XY outline on the ground; turns a lathe to face Z


def polar(r, deg):
    return (r * math.cos(math.radians(deg)), r * math.sin(math.radians(deg)))


def hexagon(r):
    return [polar(r, 60 * i) for i in range(6)]


def stone(i, r0, r1, gap):
    """One of the deck's six stones: a hex sector with `gap` cut off both sides."""
    a, e = 60 * i, 60 * i + 60
    d = [math.degrees(math.asin(gap / r)) for r in (r0, r1)]
    return [polar(r0, a + d[0]), polar(r1, a + d[1]), polar(r1, e - d[1]), polar(r0, e - d[0])]


def arc(r0, r1, z, deg, half, n=8, cut=.05):
    """A chamfered armor arc of the ring, `half` degrees to each side of `deg`."""
    m = (r0 + r1) / 2
    w = (r1 - r0) / 2
    pts = [(*polar(m, deg - half + 2 * half * j / (n - 1)), 0) for j in range(n)]
    return k.sweep(pts, (0, 0, 1), k.chamfered(2 * z, 2 * w, cut))


def dais(b, body):
    b.add(vm.slab(hexagon(3.47), .17, .04, 1), "trim", body, local=tr(0, .085, 0) @ FLAT, flat=True)
    b.add(vm.slab(hexagon(3.36), .18, .04, 1), "paint", body, local=tr(0, .255, 0) @ FLAT, color=WORN, flat=True)
    # The light under the deck stones, seen through the gaps.
    b.add(vm.slab(hexagon(2.74), .06, .01, 1), LIGHT, body, local=tr(0, .47, 0) @ FLAT, ao=False, flat=True)
    for i in range(6):
        b.add(vm.slab(stone(i, 1.02, 2.88, .055), .22, .035, 1), "paint", body, local=tr(0, .45, 0) @ FLAT, flat=True)
        b.add(vm.slab(stone(i, 1.30, 2.52, .24), .03, .01, 1), "trim", body, local=tr(0, .565, 0) @ FLAT, flat=True)
        # Gold inlay across each stone.
        m = rot(0, 60 * i + 30, 0)
        for r, w in ((2.05, .95), (1.86, .62), (1.67, .30)):
            b.add(k.bar(.055, .02, w), "paint", body, local=m @ tr(r, .585, 0), color=GOLD)
        # A dark footing and two bolts on each side of the plinth.
        b.add(k.block(.10, .20, 1.7, .025), "trim", body, local=m @ tr(2.92, .15, 0), flat=True)
        for s in (-1, 1):
            b.add(vm.cylinder(.07, .06, .05, 6), "trim", body, local=m @ tr(2.70, .34, s * 1.22))
    b.add(vm.slab(hexagon(.94), .24, .04, 1), "trim", body, local=tr(0, .46, 0) @ FLAT, flat=True)
    # Lantern posts on the four free corners.
    for deg in (60, 120, 240, 300):
        x, z = polar(3.06, deg)
        m = tr(x, .34, z) @ rot(0, -deg, 0)
        b.add(k.block(.40, .14, .40, .03, (.8, .8)), "trim", body, local=m @ tr(0, .07, 0), flat=True)
        b.add(k.block(.22, .13, .22, .02), LIGHT, body, local=m @ tr(0, .20, 0), ao=False, flat=True)
        b.add(k.block(.34, .12, .34, .03, (.5, .5)), "paint", body, local=m @ tr(0, .32, 0), flat=True)
        for s in (-1, 1):
            for t in (-1, 1):
                b.add(k.bar(.05, .16, .05), "trim", body, local=m @ tr(s * .12, .20, t * .12))
    # Steps between low walls, front and back.
    for s in (-1, 1):
        b.add(k.block(1.30, .11, .30, .025), "paint", body, local=tr(0, .395, s * 2.66), flat=True)
        for t in (-1, 1):
            b.add(k.block(.18, .26, .50, .03, (.8, .85)), "trim", body, local=tr(t * .76, .46, s * 2.64), flat=True)
            b.add(k.bar(.09, .03, .34), "paint", body, local=tr(t * .76, .60, s * 2.63), color=GOLD)
    # The cradle the ring stands in.
    for s in (-1, 1):
        o = [(-.74, 0), (.74, 0), (.66, .22), (.50, .40), (.22, .30), (-.22, .30), (-.50, .40), (-.66, .22)]
        b.add(vm.slab(o, .18, .03, 1), "paint", body, local=tr(0, .54, s * .38), flat=True)
        for t in (-1, 1):
            b.add(vm.cylinder(.07, .07, .05, 8, .01), "paint", body, local=tr(t * .50, .70, s * .47) @ rot(s * 90, 0, 0), color=GOLD)
    # Feed lines from the pylons to the cradle.
    for s in (-1, 1):
        for t in (-1, 1):
            b.add(vm.tube([(s * 2.36, .62, t * .30), (s * 2.10, .62, t * .30), (s * 1.0, .62, t * .30), (s * .62, .64, t * .30)], .055, 6), "trim", body)
            for x in (1.15, 1.75):
                b.add(k.block(.12, .10, .18, .02), "paint", body, local=tr(s * x, .62, t * .30), color=GOLD, flat=True)


def pylon(b, body, s):
    m = tr(s * 2.75, .34, 0) @ rot(0, 0, s * 6)
    b.add(k.block(1.04, .16, 1.40, .035), "trim", body, local=tr(s * 2.76, .42, 0), flat=True)
    b.add(k.block(.94, .46, 1.24, .05, (.78, .80)), "paint", body, local=m @ tr(0, .36, 0), flat=True)
    b.add(k.block(.62, 1.30, .72, .04, (.86, .92)), "trim", body, local=m @ tr(0, 1.10, 0), flat=True)
    for t in (-1, 1):
        # The two tines, wide at the shoulder, that hold the ring between them.
        pts = [(0, .56, t * .42), (0, 1.15, t * .47), (0, 1.75, t * .46), (0, 2.75, t * .45), (0, 3.40, t * .38)]
        secs = [[(-w, -d), (w, -d), (w, d * .3), (w * .68, d), (-w * .68, d), (-w, d * .3)] if t < 0 else
                [(-w, d), (-w, -d * .3), (-w * .68, -d), (w * .68, -d), (w, -d * .3), (w, d)]
                for w, d in ((.36, .12), (.35, .13), (.29, .12), (.27, .11), (.24, .09))]
        b.add(k.bevel(k.sweep(pts, (1, 0, 0), [[(x, -y) for x, y in c] for c in secs]), .02), "paint", body, local=m, flat=True)
        # Its lit strip in a dark slot, and gold straps across it.
        b.add(k.block(.19, 1.62, .06, .02), "trim", body, local=m @ tr(0, 1.86, t * .555), flat=True)
        b.add(k.block(.095, 1.48, .05, .015), STRIP, body, local=m @ tr(0, 1.86, t * .575), ao=False, flat=True)
        for y, w in ((1.12, .74), (2.60, .60)):
            b.add(k.block(w, .11, .16, .025), "paint", body, local=m @ tr(0, y, t * .555), color=GOLD, flat=True)
        for y in (1.62, 2.10):
            b.add(k.bar(.22, .05, .06), "trim", body, local=m @ tr(0, y, t * .585))
        # The pin through the ring.
        b.add(vm.cylinder(.17, .15, .10, 8, .02), "trim", body, local=m @ tr(0, 2.86, t * .50) @ rot(t * 90, 0, 0), flat=True)
        b.add(vm.cylinder(.08, .06, .05, 6), "paint", body, local=m @ tr(0, 2.86, t * .60) @ rot(t * 90, 0, 0), color=GOLD, flat=True)
        for x in (-.32, .32):
            b.add(vm.cylinder(.05, .045, .05, 6), "trim", body, local=m @ tr(x, .54, t * .53) @ rot(0, 30, 0))
    # A flying buttress down the outside.
    pts = [(s * .44, .10, 0), (s * .47, .70, 0), (s * .42, 1.40, 0), (s * .24, 2.10, 0)]
    b.add(k.bevel(k.sweep(pts, (0, 0, 1), [k.chamfered(2 * w, 2 * d, .03) for w, d in ((.17, .10), (.15, .09), (.12, .08), (.09, .06))]), .012), "paint", body, local=m, color=WORN, flat=True)
    b.add(k.block(.20, .26, .30, .03), "trim", body, local=m @ tr(s * .24, 2.08, 0), flat=True)
    # The head that ties the tines together, with the socket under the spire.
    b.add(k.block(.60, .30, 1.04, .05, (.72, .74)), "paint", body, local=m @ tr(0, 3.44, 0), flat=True)
    b.add(k.block(.66, .08, 1.10, .02), "trim", body, local=m @ tr(0, 3.28, 0), flat=True)
    b.add(k.block(.30, .06, .30, .015), LIGHT, body, local=m @ tr(0, 3.60, 0), ao=False, flat=True)


def spire(b, name):
    n = b.bone(name)
    sq = [(-1, -1), (1, -1), (1, 1), (-1, 1)]

    def spike(rows):
        return k.sweep([(0, y, 0) for y, _ in rows], (1, 0, 0), [[(x * w, z * w) for x, z in sq] for _, w in rows])
    turn = rot(0, 45, 0)
    b.add(k.bevel(spike([(.18, .05), (.36, .21), (.46, .215), (1.20, .02)]), .016), "paint", n, at=name, local=turn, flat=True)
    b.add(k.block(.41, .07, .41, .015), "paint", n, at=name, local=turn @ tr(0, .41, 0), color=GOLD, flat=True)
    b.add(spike([(.03, .008), (.12, .07), (.20, .075)]), LIGHT, n, at=name, local=turn, ao=False, flat=True)
    for i in range(4):
        b.add(k.bar(.045, .32, .02), LIGHT, n, at=name, local=turn @ rot(0, 90 * i, 0) @ tr(0, .68, .156) @ rot(-14.8, 0, 0), ao=False)


RUNES = (  # strokes (x, y, w, h) on a tile about .3 wide
    ((-.09, 0, .035, .16), (.03, .06, .17, .035), (.03, -.04, .17, .035)),
    ((0, 0, .035, .18), (-.10, .04, .035, .10), (.10, -.04, .035, .10)),
    ((0, .06, .24, .035), (-.06, -.03, .035, .12), (.06, -.03, .035, .12)),
    ((-.08, -.05, .10, .035), (0, .01, .035, .16), (.08, .06, .10, .035)),
)


def portal(b, ring):
    b.add(vm.lathe([(2.17, -.10), (2.17, .10), (2.40, .13), (2.40, -.13), (2.17, -.10)], 56, False, False), "trim", ring, at="Ring", local=FLAT)
    for i in range(8):
        mid = 45 * i + 22.5
        b.add(k.bevel(arc(2.18, 2.54, .20, mid, 15.0), .012), "paint", ring, at="Ring", flat=True)
        b.add(arc(2.50, 2.585, .09, mid, 11.0, 6, .02), "paint", ring, at="Ring", color=GOLD, flat=True)
        for s in (-1, 1):
            # A dark tile with a lit rune, upright as seen from the center.
            t = rot(0, 0, mid - 90) @ tr(0, 2.355, s * .20) @ rot(0, 90 - 90 * s, 0)
            b.add(k.plate(k.chamfered(.46, .27, .05), .04, .01), "trim", ring, at="Ring", local=t, flat=True)
            for x, y, w, h in RUNES[i % 4]:
                b.add(k.bar(w, h, .03), RUNE, ring, at="Ring", local=t @ tr(x, y, .02), ao=False)
            for e in (-1, 1):
                u = rot(0, 0, mid - 90 + e * 11.5) @ tr(0, 2.36, s * .20) @ rot(s * 90, 0, 0)
                b.add(vm.cylinder(.04, .035, .035, 6), "trim", ring, at="Ring", local=u)
    # Clamps: a dark jaw over the ring, cheek plates, and two crystals each.
    for i in range(8):
        a = rot(0, 0, 45 * i - 90)  # local +Y points away from the center
        top = i == 2
        b.add(k.block(.34, .56, .52, .04), "trim", ring, at="Ring", local=a @ tr(0, 2.38, 0), flat=True)
        b.add(k.block(.42, .13, .40, .03, (.7, .8)), "paint", ring, at="Ring", local=a @ tr(0, 2.63, 0), color=GOLD, flat=True)
        for s in (-1, 1):
            o = [(-.13, -.20), (0, -.27), (.13, -.20), (.17, .10), (.10, .22), (-.10, .22), (-.17, .10)]
            if top:
                o = [(-.17, -.20), (0, -.34), (.17, -.20), (.34, .06), (.24, .27), (-.24, .27), (-.34, .06)]
            f = a @ tr(0, 2.42, s * .27) @ rot(0, 90 - 90 * s, 0)
            b.add(k.plate(o, .08, .02), "paint", ring, at="Ring", local=f, flat=True)
            if top:
                b.add(k.plate([(0, -.17), (.11, 0), (0, .17), (-.11, 0)], .06, .015), GEM, ring, at="Ring", local=f @ tr(0, .02, .05), ao=False, flat=True)
            else:
                b.add(vm.cylinder(.055, .045, .04, 6), "trim", ring, at="Ring", local=f @ tr(0, .04, .035) @ rot(90, 0, 0))
            # The crystal leans in toward the field, clear of the dial.
            c = a @ tr(0, 2.17, s * .20) @ rot(90 + s * 10, 0, 0)
            b.add(k.crystal(.30, .065, 5, w=0), GEM, ring, at="Ring", local=c, ao=False, flat=True)
            b.add(vm.cylinder(.085, .10, .08, 6), "trim", ring, at="Ring", local=a @ tr(0, 2.12, s * .20))


def dial(b):
    n = b.bone("Dial")
    b.add(k.gear(2.15, 2.03, 48, .26, .045), "paint", n, at="Dial", color=GOLD, flat=True)
    b.add(vm.lathe([(1.95, -.045), (1.95, .045), (2.04, .045), (2.04, -.045), (1.95, -.045)], 56, False, False), RUNE, n, at="Dial", local=FLAT, ao=False)
    # Three index marks, so its turning shows.
    for i in range(3):
        b.add(k.block(.20, .17, .34, .025), "paint", n, at="Dial", local=rot(0, 0, 120 * i + 22.5) @ tr(0, 2.045, 0), color=SLATE, flat=True)


def build(b):
    dark_trim(b, "343A48", TRIM)
    body = b.bone("Body")
    dais(b, body)
    for s in (-1, 1):
        pylon(b, body, s)
    portal(b, b.bone("Ring"))
    dial(b)
    spire(b, "SpireL")
    spire(b, "SpireR")
    # The field (see-through spinning discs) and its pulsing heart.
    for path in ("0/9/18/0/0", "0/9/18/1/0", "0/9/18/2/0", "0/9/18/3"):
        b.keep_part(path)
