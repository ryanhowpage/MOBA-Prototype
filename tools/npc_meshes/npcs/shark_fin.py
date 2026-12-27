"""The warning fin that circles Sharkbite at 70+ Shark Bar: Jarvis's broken
dorsal fin cutting up through the floor, lit red. Made by Opus 5.6 (Dec
2026). It travels toward -Z on the +X side of the ring."""

import vm
from vm import rot, tr
from voyagers import _shark as s
from voyagers import o6kit as k

GLOW = "part:0"


def build(b):
    b.keep_part("1")  # the thin red ring on the floor
    p = s.Pen(b, "", b.bone("0"), s.PROP)
    at = tr(.95, -.04, .02) @ rot(y=180)
    z = .92
    # A red blade with dark steel along its front and across the break.
    fin = [(a * z, c * z) for a, c in s.FIN]
    p.lit(s.side_on(fin, .046, .006, (0, 0, .0, .46, .5)), GLOW, at)
    p(k.bevel(k.sweep(s.fin_edge(z, .006), (1, 0, 0), [k.chamfered(w, .050, .010) for w in (.074, .066, .054, .040)]), .003), s.GUNDARK, at, "ink")
    for x in (-1, 1):
        for i in range(3):
            p(k.bar(.008, .020, .22 - i * .045), s.GUNDARK, at @ tr(.021 * x, .10 + i * .085, .02 - i * .012) @ rot(x=-4), "plain")
    # Split floor plates and a V of light where it breaks the surface.
    for x in (-1, 1):
        for i, (zz, h, t) in enumerate(((.40, .055, 34), (.16, .085, 24), (-.10, .065, 30), (-.32, .040, 40))):
            p(k.shard([(0, 0, -.10), (0, 0, .10), (.085, 0, -.07), (.080, 0, .08), (.012, h, -.05), (.018, h * .9, .06)], .003), s.IRON,
              at @ tr(.030 * x, .035, zz) @ rot(y=(8 + i * 5) * x + (180 if x < 0 else 0)), "ink")
        p.lit(k.sweep([(.020 * x, .052, .54), (.105 * x, .050, .26), (.150 * x, .048, -.10), (.215 * x, .046, -.50)], (0, 1, 0),
                      [k.chamfered(.012, w, .003) for w in (.020, .030, .026, .008)]), GLOW, at)
