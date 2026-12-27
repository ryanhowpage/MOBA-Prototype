"""Deep Space banners: fire, rock and machines. The rules at the top of build.py and skins.py hold."""
import math
import random

from build import glow, grad, save, stars
from scenery import *
from skins import ball, box, circle, cloud, group, line, oval, path, poly, ridge, spark, star

GOLD = [(0, "#fff0a8", 1), (0.5, "#e0a83c", 1), (1, "#8a5a1c", 1)]
BRONZE = [(0, "#ffe0a0", 1), (0.5, "#c8843c", 1), (1, "#6a3a18", 1)]


def cinder_lava_panther():
    """Under The Mountain: two eyes, and that was the slow part."""
    defs = (grad("sky", [(0, "#1c0a10", 1), (0.6, "#5a1a18", 1), (1, "#c84a1c", 1)]) + glow("heat", "#ff8a30", 1.0) + grad("lava", [(0, "#fff0a0", 1), (0.4, "#ff9a30", 1), (1, "#d83a14", 1)]) + grad("rock", [(0, "#3a2028", 1), (1, "#0c0608", 1)]) + grad("fur", [(0, "#3a2630", 1), (1, "#0a0608", 1)]) + glow("eye", "#ffc040", 1.0))
    r = random.Random(14)
    body = circle(320, 150, 280, "url(#heat)", opacity=0.8)
    for x, w in [(210, 16), (446, 20), (556, 11), (92, 12)]:  # lava falls
        body += circle(x, 100, 60, "url(#heat)", opacity=0.6) + box(x - w / 2, 0, w, 170, "url(#lava)") + box(x - w * .16, 0, w * .3, 170, "#fff6c8", opacity=0.6)
    body += path("M-10 -10H650V50Q620 40 600 62L580 34L560 24L536 40L510 22L480 34L464 16L430 14L400 34L372 16L330 26L290 14L262 34L232 12L196 16L170 40L140 24L112 30L96 20L74 40L50 70L-10 60Z", "url(#rock)")
    body += "".join(path(f"M{x - w} 200L{x - w * .5:.0f} {200 - h * .7:.0f}L{x} {200 - h}L{x + w * .6:.0f} {200 - h * .5:.0f}L{x + w} 200Z", "url(#rock)") for x, w, h in [(20, 60, 110), (640, 64, 120), (130, 40, 50), (520, 44, 56)])
    body += path("M0 200V176Q160 160 320 170Q480 160 640 176V200Z", "url(#lava)") + "".join(oval(x, y, w, 4, "#5a1a14") + oval(x, y - 1.5, w * .8, 2, "#8a3420") for x, y, w in [(80, 184, 34), (180, 190, 26), (470, 186, 36), (580, 192, 28), (380, 194, 22)])
    # She is lying on the ledge, tail over the edge. The cracks in her glow.
    body += path("M172 164L210 142H440L476 160L450 184L380 178L330 192L270 180L210 186Z", "url(#rock)") + line("M210 142H440", "#ff9a40", 1.6, opacity=0.7)
    cat = line("M118 34Q158 36 160 64Q160 92 144 96Q134 96 136 86", "#120a0e", 10) + path("M-96 50Q-92 32 -64 28Q-50 -4 -14 -2Q20 0 50 -8Q92 -16 114 12Q128 34 118 50Z", "url(#fur)", stroke="#7a3428", stroke_width=1.4) + path("M-90 50Q-96 40 -80 38H-40Q-30 44 -34 50Z M40 50Q34 40 50 38H92Q100 44 96 50Z", "#1c1218", stroke="#7a3428", stroke_width=1)
    cat += path("M-98 4Q-102 -16 -96 -34L-82 -22Q-70 -27 -58 -22L-44 -34Q-38 -14 -42 6Q-52 26 -70 26Q-90 26 -98 4Z", "#1c1218", stroke="#7a3428", stroke_width=1.4)
    cat += line("M-20 4L-8 14L-16 26L-2 38M22 2L18 16L32 24L28 40M62 -4L70 10L60 22L74 34M96 8L104 22L98 34M-8 14L6 12M18 16L6 26M70 10L82 14", "#ff8a30", 3.2) + line("M-20 4L-8 14L-16 26L-2 38M22 2L18 16L32 24L28 40M62 -4L70 10L60 22L74 34M96 8L104 22L98 34", "#fff0a0", 1.2)
    cat += "".join(circle(x, -3, 17, "url(#eye)") + path(f"M{x - 8} {-3 + s}Q{x} -11 {x + 8} {-3 - s}Q{x} 4 {x - 8} {-3 + s}Z", "#ffe070") + oval(x, -4, 1.4, 4.4, "#1c0a08") for x, s in [(-83, -2.5), (-57, 2.5)]) + path("M-74 10H-66L-70 15Z", "#5a2a28") + line("M-70 15Q-72 20 -78 19M-70 15Q-68 20 -62 19", "#5a2a28", 1.4) + line("M-70 -22V-13M-76 -21L-74 -14M-64 -21L-66 -14", "#ff8a30", 1.8)
    body += group(cat, 316, 94, 0, 1.08)
    save("cinder_lava_panther", defs, body + dots(4, 70, ["#ffd27a", "#ff8a3a"]))


def bell(k=1.0, fill="url(#bronze)"):
    """A cast bell, its top at the origin."""
    out = path("M-9 0Q-9 -13 0 -13Q9 -13 9 0", "none", stroke="#8a5220", stroke_width=5) + path("M-26 6Q-24 -2 0 -2Q24 -2 26 6Q30 48 50 74H-50Q-30 48 -26 6Z", fill) + path("M-53 72H53V80Q0 88 -53 80Z", fill) + path("M-19 8Q-20 44 -34 70H-24Q-12 44 -11 6Z", "#fff6d8", opacity=0.45)
    out += line("M-28 18H28M-30 23H30M-40 60H40", "#6a3a18", 1.8, opacity=0.7) + group(path(star(8, 13, 5), "#ffe8a8"), 0, 41)
    return group(out, k=k)


def crucible_bell_founder():
    """The First Pour: stand back."""
    defs = (grad("sky", [(0, "#1c0e10", 1), (0.7, "#5a2618", 1), (1, "#a04a1c", 1)]) + grad("bronze", BRONZE) + glow("heat", "#ff9a30", 1.0) + grad("melt", [(0, "#ffffe0", 1), (0.5, "#ffd050", 1), (1, "#ff7a1c", 1)]) + grad("iron", [(0, "#6a6068", 1), (1, "#1c161c", 1)]) + grad("clay", [(0, "#b0785a", 1), (1, "#4a2a20", 1)]))
    r = random.Random(23)
    body = "".join(box(i * 40 + (j % 2) * 20 - 20, j * 16, 38, 14, r.choice(["#4a2420", "#3a1c1a", "#5a2e26"]), 1, opacity=0.7) for j in range(11) for i in range(17)) + circle(330, 110, 260, "url(#heat)", opacity=0.85)
    # Roof beam with finished bells, each one a note lower.
    body += box(0, 8, 640, 12, "#2a1614") + box(0, 8, 640, 2.5, "#8a4a30") + "".join(line(f"M{x} 18V36", "#1c161c", 3) + group(bell(k), x, 44) for x, k in [(48, .46), (112, .62), (196, .8), (560, .72), (616, .5)])
    body += "".join(line(f"M{x + s * d} {84 - d * .4:.0f}Q{x + s * (d + 9)} 88 {x + s * d} {92 + d * .4:.0f}", "#ffe0a0", 2.6, opacity=o) for x in (196,) for s in (-1, 1) for d, o in [(54, .8), (68, .5), (82, .3)])
    # The ladle tips, and the first of it goes into the ground.
    body += line("M412 0V34M470 0V52", "#1c161c", 5)
    pot = path("M-44 -34H44L34 34Q0 50 -34 34Z", "url(#iron)", stroke="#0c080c", stroke_width=2) + oval(0, -34, 44, 9, "url(#melt)", stroke="#8a7a80", stroke_width=3) + box(-48, -8, 96, 9, "#8a7a80", 3) + "".join(circle(x, -3.5, 2.4, "#2a2028") for x in (-38, -19, 0, 19, 38)) + path("M-44 -36L-62 -44L-50 -24Z", "url(#iron)")
    body += group(pot, 432, 62, -34, 1.0)
    body += circle(330, 120, 70, "url(#heat)") + path("M362 58Q334 62 328 92V152H342V96Q346 80 374 74Z", "url(#melt)") + line("M352 66Q336 74 334 98V150", "#ffffff", 2.6)
    # The mold, cut away so the bell inside shows.
    body += path("M236 200L252 128Q256 116 274 116H396Q414 116 418 128L434 200Z", "url(#clay)") + "".join(line(f"M{a} {y}H{b}", "#3a2018", 1.6, opacity=0.6) for y, a, b in [(140, 250, 420), (162, 244, 426), (184, 240, 430)]) + box(244, 134, 182, 5, "#6a6068", 2) + box(236, 176, 198, 6, "#6a6068", 2)
    body += circle(335, 160, 90, "url(#heat)") + path("M308 128H362Q364 160 386 190H284Q306 160 308 128Z", "url(#melt)") + path("M282 188H388V196Q335 202 282 196Z", "url(#melt)") + path("M318 118H352L346 130H324Z", "#2a1614") + path("M322 118H348L343 129H327Z", "url(#melt)")
    for _ in range(90):
        a, d = r.uniform(-math.pi, 0), r.uniform(20, 130)
        x, y = 335 + math.cos(a) * d * 1.5, 126 + math.sin(a) * d * .8
        body += circle(x, y, r.choice([1, 1.5, 2.2]), r.choice(["#fff6c0", "#ffc040", "#ff8a30"])) if r.random() < .6 else line(f"M{x:.0f} {y:.0f}l{math.cos(a) * 8:.1f} {math.sin(a) * 8:.1f}", "#ffe08a", 1.6)
    save("crucible_bell_founder", defs, body)


def torque_drill_dragon():
    """The Deep Shaft: they dug one level too far."""
    defs = (grad("sky", [(0, "#6aa0b8", 1), (0.12, "#d8c090", 1), (0.13, "#7a5038", 1), (1, "#2a1a1c", 1)]) + grad("cave", [(0, "#1c1014", 1), (1, "#5a2a18", 1)]) + grad("scale", [(0, "#a89888", 1), (0.6, "#6a5a54", 1), (1, "#2e2628", 1)]) + grad("steel", [(0, "#f4f4f8", 1), (0.5, "#a0a4b0", 1), (1, "#4a4c58", 1)]) + glow("ember", "#ff8a30", 1.0) + glow("lamp", "#ffe08a", 1.0))
    r = random.Random(6)
    body = "".join(land([(x, y + r.uniform(-4, 4)) for x in range(40, 640, 80)], c, opacity=0.9) for y, c in [(26, "#8a5a3c"), (54, "#6e4634"), (90, "#54352e"), (140, "#3c2628")]) + "".join(oval(r.uniform(0, 640), r.uniform(36, 190), r.uniform(4, 11), r.uniform(2, 4), "#1c1014", opacity=0.35) for _ in range(40))
    # Headframe, shaft and one cage on its way down.
    body += box(302, 24, 36, 60, "#1c1014") + "".join(box(300, y, 40, 3, "#b0804a") for y in range(30, 84, 13)) + box(299, 24, 4, 58, "#b0804a") + box(337, 24, 4, 58, "#b0804a") + line("M298 26L314 0H326L342 26M305 14H335", "#5a3420", 3.4) + circle(320, 1, 7, "none", stroke="#3a2a28", stroke_width=2.6) + line("M320 0V46", "#e8e0d0", 1.2) + box(311, 46, 18, 17, "#e0a83c", 2) + box(314, 50, 12, 8, "#fff6c8")
    # The chamber at the bottom.
    body += blob([(120, 126), (190, 88), (320, 74), (450, 86), (528, 122), (540, 176), (470, 206), (320, 214), (170, 206), (104, 172)], "url(#cave)") + circle(320, 160, 190, "url(#ember)", opacity=0.55)
    def drill(long, wide):
        out = path(f"M0 {-wide}L{long} 0L0 {wide}Z", "url(#steel)", stroke="#3a3a44", stroke_width=1)
        return out + "".join(line(f"M{long * t:.0f} {-wide * (1 - t):.1f}L{long * (t + .1):.0f} {wide * (1 - t - .1):.1f}", "#4a4c58", 2.4) for t in (.06, .24, .42, .6, .76))
    # A stone dragon curled round, tail drill to nose drill. One eye is open.
    ring = line("M424 154Q420 104 330 102Q206 102 198 152Q200 190 300 192Q360 192 392 184", "#1c1416", 47) + line("M424 154Q420 104 330 102Q206 102 198 152Q200 190 300 192Q360 192 392 184", "#7a6a62", 42) + line("M414 142Q404 104 330 98Q214 96 192 146", "#a89888", 9, opacity=0.7)
    for t in range(15):
        a = math.pi * (1.02 + t * .067)
        ring += group(path("M-9 4L0 -17L9 4Z", "url(#scale)", stroke="#1c1416", stroke_width=1), 312 + math.cos(a) * 122, 152 + math.sin(a) * 66, math.degrees(a) + 90)
    ring += "".join(path(f"M{x - 9} {y}q9 11 18 0", "none", stroke="#4a3c3a", stroke_width=2.2) for x, y in [(214, 132), (228, 116), (208, 152), (246, 108), (234, 134), (268, 102), (258, 122), (290, 98), (284, 116), (314, 98), (308, 114), (338, 100), (334, 116), (362, 104), (358, 120), (384, 112), (222, 168), (244, 180), (270, 186)])
    body += oval(320, 204, 170, 12, "#0c0608", opacity=0.6) + ring + group(drill(62, 15), 382, 186, 10)
    head = path("M-46 -24Q-10 -40 28 -20Q58 -10 66 12Q64 26 40 28L-20 34Q-52 24 -54 2Z", "url(#scale)", stroke="#1c1416", stroke_width=2) + group(drill(50, 11), -34, -24, -118) + group(drill(44, 10), -14, -30, -96) + group(drill(30, 9), 52, -8, -44)
    head += path("M-6 20Q30 26 62 16", "none", stroke="#1c1416", stroke_width=2.4) + "".join(path(f"M{x} {23 - x * .06:.1f}l4 8l4 -8z", "#fff0d8") for x in (6, 18, 30, 42)) + circle(8, -8, 22, "url(#ember)") + path("M-4 -6Q8 -20 22 -8Q10 0 -4 -6Z", "#ffc040") + oval(10, -9, 1.8, 5, "#1c0a08") + line("M-8 -12Q8 -28 26 -13", "#3a2e30", 4.5) + oval(54, 4, 3.4, 2.2, "#1c1416") + "".join(circle(66 + i * 10, 6 - i * 5, 4 + i * 1.6, "#d8c8b8", opacity=.6 - i * .15) for i in range(3))
    body += group(head, 312, 160, 0, 1.0) + "".join(line(f"M{x} {y}l{a} {b}l{c} {d}", "#ff9a40", 2) for x, y, a, b, c, d in [(204, 140, 10, 8, -4, 10), (262, 112, 8, 8, 8, -4), (350, 110, 6, 10, 10, -2), (396, 126, -2, 12, 8, 4)])
    for x, y in [(148, 126), (494, 124)]:
        body += circle(x, y, 40, "url(#lamp)") + box(x - 5, y - 6, 10, 13, "#fff0b0", 2) + line(f"M{x} {y - 6}V{y - 24}", "#1c1014", 2)
    body += "".join(path(f"M{x} {y}l5 -11l6 3l3 9z", c) for x, y, c in [(130, 192, "#ffb84a"), (500, 194, "#ffb84a"), (520, 184, "#ff8a50"), (150, 200, "#ff8a50"), (66, 120, "#ffb84a"), (590, 104, "#ff8a50")])
    save("torque_drill_dragon", defs, body)


def breach_war_rhino():
    """The Broken Gate: it was locked. That was its mistake."""
    defs = (grad("sky", [(0, "#4a4238", 1), (1, "#8a765c", 1)]) + grad("stone", [(0, "#c0ac8c", 1), (1, "#5c4a3c", 1)]) + grad("day", [(0, "#8ad0ff", 1), (0.7, "#fff0c8", 1), (1, "#e8b870", 1)]) + grad("wood", [(0, "#a0683c", 1), (1, "#4a2a1a", 1)]) + glow("light", "#fff0c0", 1.0) + grad("beam", [(0, "#fff0c0", 0.7), (1, "#fff0c0", 0)]) + grad("iron", [(0, "#8a8c98", 1), (1, "#34343e", 1)]) + grad("floor", [(0, "#8a7458", 1), (1, "#3a2e26", 1)]))
    r = random.Random(37)
    body = box(0, 0, 640, 170, "url(#stone)") + "".join(box(i * 44 + (j % 2) * 22 - 22, j * 17, 41, 14, r.choice(["#d0bc9c", "#a08c70", "#8a765c", "#b8a484"]), 2, opacity=0.55) for j in range(10) for i in range(16)) + box(0, 168, 640, 40, "url(#floor)")
    for x in (72, 568):  # shields on the wall that saw it all
        body += path(f"M{x - 25} 44H{x + 25}V76Q{x + 25} 104 {x} 116Q{x - 25} 104 {x - 25} 76Z", "url(#iron)") + path(f"M{x - 19} 50H{x + 19}V76Q{x + 19} 98 {x} 108Q{x - 19} 98 {x - 19} 76Z", "#a8283c") + group(path(star(4, 17, 5), "#ffd87a"), x, 76)
    # A gate, with a hole in it exactly the shape of what went through.
    body += path("M146 172V70Q150 -20 320 -20Q490 -20 494 70V172Z", "#4a3c32") + path("M158 172V72Q162 -8 320 -8Q478 -8 482 72V172Z", "url(#wood)") + "".join(line(f"M{x} -8V172", "#34200f", 2.6) for x in range(180, 480, 24)) + "".join(box(158, y, 324, 12, "url(#iron)") + "".join(circle(x, y + 6, 3, "#c8ccd8") for x in range(168, 480, 24)) for y in (22, 136))
    hole = "M196 170V146L186 128L188 96L206 74L232 58L262 60L286 46L318 48L344 40L356 26L364 42L382 48L396 36L398 54L414 66L424 44L438 8L442 52L444 74L458 62L464 34L470 72L462 92L446 106L424 112L410 128L406 170H372L370 138L340 142L290 142L250 134L240 146V170Z"
    body += group(path(hole, "#2a180e"), -5, 2) + path(hole, "url(#day)") + circle(330, 96, 130, "url(#light)")
    body += path("M196 170V152Q218 146 240 150V170Z M371 170V148Q390 146 406 152V170Z", "#7aa84a") + "".join(path(f"M{x} {y}l{a} {b}l{c} {d}z", "#d8a468", stroke="#4a2a1a", stroke_width=1.4) for x, y, a, b, c, d in [(206, 74, -10, -16, 18, 6), (286, 46, -4, -18, 14, 10), (344, 40, -14, -10, 18, -2), (188, 110, -16, 2, 14, 10), (410, 128, 16, 4, -6, 12), (250, 136, 6, 14, 10, -12), (330, 142, 4, 12, 10, -12)])
    # Light on the floor, boards everywhere, three-toed prints going out.
    body += path("M196 170H406L460 206H140Z", "url(#beam)")
    body += "".join(group(box(-w / 2, -5, w, 10, "url(#wood)", 1) + path(f"M{w / 2} -5l9 3l-6 2l7 5h-10z M{-w / 2} -5l-8 5l5 1l-6 4h9z", "#d8a468"), x, y, t) for x, y, w, t in [(162, 184, 56, -14), (226, 192, 40, 20), (452, 182, 60, 12), (400, 194, 44, -18), (108, 178, 34, 34), (522, 192, 38, -30), (560, 180, 26, 14)]) + "".join(path(f"M{x} {y}l7 -5l6 4l-3 6h-8z", "#b8a484") for x, y in [(70, 190), (136, 196), (270, 198), (348, 196), (490, 198), (600, 188)])
    body += "".join(group("".join(oval(a, b, 3.4, 5, "#4a3c2e") for a, b in [(-8, -6), (0, -10), (8, -6)]) + oval(0, 3, 8, 6, "#4a3c2e"), x, y, 0, k, opacity=0.6) for x, y, k in [(296, 192, .95), (330, 180, .75), (302, 172, .55)])
    body += group(path("M-16 -8H16V20Q16 26 10 26H-10Q-16 26 -16 20Z", "#e0a83c", stroke="#5a3a14", stroke_width=2) + path("M-10 -8V-18Q-10 -28 0 -28Q10 -28 12 -20", "none", stroke="#c8ccd8", stroke_width=5) + circle(0, 6, 4, "#3a2410") + path("M-2 7h4l2 9h-8z", "#3a2410"), 366, 178, 58, .62)
    save("breach_war_rhino", defs, body + dots(8, 60, ["#fff0d0"], (150, 10, 500, 190), (0.8, 1.3, 2), 0.3))


def stowaway_chimney_ghost():
    """Soot And Ember: the fire went out in 1866."""
    defs = (grad("sky", [(0, "#12162c", 1), (0.6, "#3a4468", 1), (1, "#8a7a8c", 1)]) + glow("halo", "#e8ecff", 0.8) + ball("moon", "#ffffff", "#e4e8f8", "#a0a8c8") + glow("ember", "#ff9a40", 1.0) + grad("brick", [(0, "#8a4a40", 1), (1, "#3a2028", 1)]) + grad("hat", [(0, "#4a4c60", 1), (1, "#12121c", 1)]))
    r = random.Random(18)
    body = stars(46, 70) + circle(320, 72, 200, "url(#halo)") + moon(320, 70, 58, "#b4bcd8")
    # Rooftops all the way back.
    for base, c, k, seed in [(150, "#2e3656", .7, 1), (176, "#1e2440", 1.0, 2)]:
        q = random.Random(seed)
        x = -20
        while x < 660:
            w, h = q.uniform(50, 86) * k, q.uniform(20, 46) * k
            body += path(f"M{x:.0f} 210V{base:.0f}L{x + w / 2:.0f} {base - h:.0f}L{x + w:.0f} {base:.0f}V210Z", c) + box(x + w * .66, base - h * .9, 9 * k, h * .8, c)
            if q.random() < .5:
                body += box(x + w * .4, base + 6, 7 * k, 9 * k, "#ffc070", 1)
            x += w * .86
    # The big chimney in front, three pots, embers and somebody's hat.
    body += box(258, 132, 124, 80, "url(#brick)") + "".join(box(258 + i * 21 + (j % 2) * 10.500, 136 + j * 11, 19, 9, r.choice(["#a85c4c", "#7a4038", "#944e42"]), 1, opacity=0.75) for j in range(7) for i in range(6) if 258 + i * 21 + (j % 2) * 10.5 + 19 <= 382) + box(250, 122, 140, 13, "#5a3034", 2) + box(250, 122, 140, 2.5, "#c87a68", 1)
    body += "".join(path(f"M{x - 13} 122L{x - 10} 98H{x + 10}L{x + 13} 122Z", "#a85c40") + box(x - 13, 94, 26, 6, "#c87a58", 2) + oval(x, 95, 10, 2.6, "#1c0e10") for x in (278, 362)) + circle(320, 110, 60, "url(#ember)") + path("M302 122L305 90H335L338 122Z", "#a85c40") + box(300, 85, 40, 7, "#c87a58", 2) + oval(320, 86, 16, 3.6, "#ffb050")
    puff = "".join(circle(x, y, s, c, opacity=o) for x, y, s, c, o in [(320, 80, 12, "#16161f", .9), (330, 68, 15, "#1c1c28", .9), (314, 60, 17, "#16161f", .9), (328, 50, 19, "#20202e", .92), (308, 46, 14, "#1c1c28", .9), (344, 58, 11, "#20202e", .8), (300, 62, 10, "#20202e", .7), (352, 42, 9, "#2a2a3a", .6), (290, 48, 8, "#2a2a3a", .55)])
    body += puff + path("M313 53q4 -5 8 0M329 53q4 -5 8 0", "none", stroke="#ffc060", stroke_width=2.6, stroke_linecap="round")
    body += group(oval(0, 0, 30, 6, "#0c0c14") + path("M-18 -1L-21 -38Q0 -43 21 -38L18 -1Q0 4 -18 -1Z", "url(#hat)") + path("M-18.500 -10L-18 -2Q0 3 18 -2L18.5 -10Q0 -5 -18.5 -10Z", "#a8343c") + line("M-14 -34L-12 -12", "#8a8ca8", 2.4), 324, 34, 12, .82)
    # Her brush, leaning where she left it, and a line of small black prints.
    body += group(box(-2.5, -100, 5, 112, "#a8744a", 2) + group(around(20, line("M0 -4V-22", "#1c1c28", 2.4)), 0, -102) + circle(0, -102, 6, "#5a4a4c"), 420, 184, 14)
    body += path("M384 200L470 168L640 196V210H384Z", "#2a2030") + path("M256 200L170 168L0 196V210H256Z", "#2a2030") + "".join(oval(x, y, 4, 2, "#0c0a12") for x, y in [(236, 189), (222, 180), (206, 180), (192, 172)])
    body += "".join(bird(*b) for b in [(120, 52, .5, "#12162c", -6), (142, 42, .4, "#12162c", 8), (520, 44, .5, "#12162c", 4)])
    save("stowaway_chimney_ghost", defs, body + dots(10, 60, ["#ffb050", "#ff8030", "#ffd890"], (240, 4, 410, 124), (0.9, 1.4, 2)))


def bulkhead_bank_vault():
    """After Hours: it is always four-thirty."""
    defs = (grad("sky", [(0, "#1c2848", 1), (1, "#3a4c7c", 1)]) + grad("steel", [(0, "#f0f4fc", 1), (0.5, "#a0acc8", 1), (1, "#4c5878", 1)], 0, 0, 1, 1) + grad("gold", GOLD) + glow("shine", "#ffd860", 1.0) + ball("door", "#ffffff", "#b4c0d8", "#5a6888", 0.35, 0.3) + grad("floor", [(0, "#5a6890", 1), (1, "#1a2440", 1)]) + grad("dark", [(0, "#0c1228", 1), (1, "#4a3420", 1)]))
    body = "".join(box(x, 0, 78, 168, "#2a3860", 2) + box(x + 5, 6, 68, 156, "#344470", 2) for x in range(-8, 640, 82))
    # Deposit boxes down both sides.
    for x0 in (20, 494):
        body += box(x0 - 4, 28, 134, 128, "#141c38", 3) + "".join(box(x0 + i * 32, 32 + j * 30, 29, 27, "url(#steel)", 2) + circle(x0 + i * 32 + 20, 45 + j * 30, 3, "#e0a83c") + box(x0 + i * 32 + 5, 38 + j * 30, 10, 4, "#4c5878", 1) for j in range(4) for i in range(4) if not (x0 == 494 and i == 1 and j == 1)) + (box(x0 + 32, 62, 29, 27, "#0c1228", 2) if x0 == 494 else "")
    body += box(0, 164, 640, 40, "url(#floor)") + "".join(line(f"M{320 + (x - 320) * .8:.0f} 165L{320 + (x - 320) * 1.5:.0f} 200", "#8a9cc8", 1.2, opacity=0.35) for x in range(-60, 720, 52))
    # The opening, stacked to the top, and the door swung wide.
    body += circle(300, 92, 88, "url(#steel)", stroke="#2a3450", stroke_width=2) + circle(300, 92, 72, "url(#dark)") + circle(300, 110, 92, "url(#shine)", opacity=0.8) + "".join(circle(300 + math.cos(a) * 80, 92 + math.sin(a) * 80, 3.6, "#4c5878") for a in [math.tau * i / 16 for i in range(16)])
    def bar(x, y):
        return path(f"M{x - 14} {y}L{x - 10} {y - 10}H{x + 10}L{x + 14} {y}Z", "url(#gold)", stroke="#7a4e14", stroke_width=1) + line(f"M{x - 8} {y - 8}H{x + 6}", "#fff8d8", 1.8)
    body += "".join(bar(300 + (i - (n - 1) / 2) * 29, 154 - j * 11.5) for j, n in enumerate([3, 4, 3, 4, 3, 2, 1]) for i in range(n))
    door = circle(0, 0, 80, "#2a3450") + circle(-5, 0, 80, "url(#door)", stroke="#3a4668", stroke_width=2) + circle(-5, 0, 62, "none", stroke="#5a6888", stroke_width=4) + "".join(circle(-5 + math.cos(a) * 71, math.sin(a) * 71, 4.4, "url(#gold)") for a in [math.tau * i / 12 for i in range(12)])
    door += "".join(group(box(74, -6, 20, 12, "url(#steel)", 2, stroke="#3a4668", stroke_width=1), -5, 0, a) for a in (-150, -120, -90, 90, 120, 150, 180))
    door += group(around(5, box(-3.5, -44, 7, 40, "url(#gold)", 3) + circle(0, -46, 6, "url(#gold)")) + circle(0, 0, 30, "none", stroke="url(#gold)", stroke_width=6) + circle(0, 0, 11, "url(#gold)", stroke="#7a4e14", stroke_width=1.5), -5, 0, 14)
    body += group(door, 432, 92, 0, "0.62 1")
    # The clock over it all.
    body += group(circle(0, 0, 20, "url(#gold)") + circle(0, 0, 16, "#fff8e4") + around(12, box(-.8, -14.5, 1.6, 3.4, "#1c2440")) + line("M0 0V11", "#1c2440", 1.8) + line("M0 0L5.500 6", "#1c2440", 2.8) + circle(0, 0, 1.8, "#c83a2c"), 196, 34)
    body += "".join(bar(x, y) for x, y in [(214, 190), (243, 190), (228, 179)]) + "".join(oval(x, y, 6, 3, "url(#gold)", stroke="#7a4e14", stroke_width=0.8) for x, y in [(270, 186), (282, 192), (330, 190), (350, 184), (366, 192), (190, 194)]) + "".join(spark(x, y, s, "#fff8d8") for x, y, s in [(300, 78, 10), (258, 118, 7), (342, 128, 8), (228, 172, 7)])
    save("bulkhead_bank_vault", defs, body)


def coupler_ghost_train():
    """The Last Platform: right on time, a hundred years late."""
    defs = (grad("sky", [(0, "#081418", 1), (0.6, "#1c4448", 1), (1, "#4a8478", 1)]) + glow("lamp", "#c8ffe0", 1.0) + ball("boiler", "#4a6464", "#1c2c30", "#080e12", 0.4, 0.3) + grad("iron", [(0, "#4a6060", 1), (1, "#0c1416", 1)]) + grad("rust", [(0, "#c86a3c", 1), (1, "#5a2418", 1)]) + grad("floor", [(0, "#34504c", 1), (1, "#0c1a1c", 1)]) + grad("beam", [(0, "#d8fff0", 0.6), (1, "#d8fff0", 0)]))
    body = stars(66, 40, "#c8ffe8") + circle(320, 90, 260, "url(#lamp)", opacity=0.55) + ridge(3, 138, 10, "#0c2226", 34)
    # Rails run straight at you, a platform on each side.
    body += path("M284 140H356L470 206H170Z", "#14262a") + "".join(box(320 - w, y, 2 * w, h, "#2e2420") for y, w, h in [(160, 62, 3), (170, 80, 4), (182, 102, 5), (194, 126, 6)]) + line("M296 142L206 206M344 142L434 206", "#a8d8c8", 4)
    for s in (-1, 1):
        body += group(path("M-46 138L-330 138V210H-176Z", "url(#floor)") + line("M-46 138L-176 210", "#e8d870", 3) + box(-330, 134, 284, 5, "#6a8a80") + "".join(box(x, 26, 6, 110, "#0c1416", 1) + path(f"M{x - 22} 26Q{x - 2} 46 {x + 3} 58Q{x + 8} 46 {x + 28} 26Z", "#0c1416") for x in (-268, -166)) + path("M-330 14L-120 14L-96 28H-330Z", "#0c1416") + "".join(path(f"M{x} 28h14l-7 11z", "#0c1416") for x in range(-326, -108, 14)), 320, 0, 0, f"{s} 1")
    # The engine: boiler face, lamp, stack, cowcatcher in rust.
    body += group(path("M-14 -66L-20 -98H20L14 -66Z", "url(#iron)") + box(-26, -106, 52, 10, "#1c2c30", 3) + box(-64, -20, 128, 62, "url(#iron)", 5) + circle(0, -8, 62, "#0c1416") + circle(0, -8, 56, "url(#boiler)") + circle(0, -8, 44, "none", stroke="#6a8a84", stroke_width=2.4) + "".join(circle(math.cos(a) * 50, -8 + math.sin(a) * 50, 2.4, "#8aa8a0") for a in [math.tau * i / 16 for i in range(16)])
                  + box(-70, 36, 140, 13, "url(#rust)", 3) + path("M-58 49H58L78 88H-78Z", "url(#rust)") + "".join(line(f"M{x} 50L{x * 1.34:.0f} 87", "#2a100c", 3) for x in (-48, -32, -16, 0, 16, 32, 48)) + "".join(circle(x, 42, 9, "#1c2c30") + circle(x, 42, 5.5, "#c8ffe0") for x in (-54, 54)), 320, 92, 0, .98)
    body += circle(320, 84, 120, "url(#lamp)") + circle(320, 84, 23, "#0c1416") + circle(320, 84, 19, "#f4fff8") + path("M320 84L180 210H460Z", "url(#beam)", opacity=0.5)
    body += "".join(circle(x, y, s, "#c8f0e0", opacity=o) for x, y, s, o in [(320, -10, 16, .5), (344, -8, 18, .4), (296, -4, 15, .35), (372, 2, 20, .3), (404, 8, 20, .2), (270, 6, 18, .22)])
    # Midnight on the clock, a bench, one suitcase nobody collected.
    body += line("M494 28V44", "#0c1416", 3) + circle(494, 62, 20, "#0c1416") + circle(494, 62, 16, "#e8fff0") + group(around(12, box(-.7, -14, 1.4, 3, "#0c1416")), 494, 62) + line("M494 62V49M494 62V52", "#0c1416", 2.4)
    body += box(92, 112, 78, 5, "#7a4a34", 1) + box(92, 101, 78, 5, "#7a4a34", 1) + box(90, 122, 82, 6, "#7a4a34", 1) + line("M98 100V142M164 100V142", "#0c1416", 3.4) + box(188, 122, 32, 22, "#a8643c", 3) + box(194, 122, 4, 22, "#5a2e1c") + box(210, 122, 4, 22, "#5a2e1c") + path("M198 122V116H210V122", "none", stroke="#5a2e1c", stroke_width=2.6)
    body += "".join(oval(x, y, a, 11, "#c8f0e0", opacity=o) for x, y, a, o in [(110, 172, 150, .16), (540, 176, 150, .16), (320, 194, 190, .2), (220, 150, 90, .12), (430, 152, 90, .12)])
    save("coupler_ghost_train", defs, body)


def tachyon_clockwork_racer():
    """The Brass Mile: four hundred turns of the key, all at once."""
    defs = (grad("sky", [(0, "#3a7a94", 1), (0.6, "#f4d088", 1), (1, "#e89a4a", 1)]) + grad("gold", GOLD) + grad("red", [(0, "#ff6a4a", 1), (0.5, "#d82c2c", 1), (1, "#7a1420", 1)]) + grad("road", [(0, "#7a5a4a", 1), (1, "#2e2024", 1)]) + grad("rush", [(0, "#fff6c8", 0), (1, "#fff6c8", 0.95)], 0, 0, 1, 0) + ball("tire", "#5a4c4c", "#2a2024", "#0c080c", 0.4, 0.3) + glow("sun", "#fffbe0", 0.9))
    body = circle(320, 60, 220, "url(#sun)")
    # Clockwork hills turn in the distance.
    body += "".join(group(gear(s, t, c, .2, "#8a5a2c"), x, y, a, opacity=0.75) for x, y, s, t, c, a in [(60, 142, 58, 16, "#c88a40", 4), (156, 152, 42, 12, "#d8a050", 9), (520, 146, 54, 15, "#c88a40", 2), (610, 150, 46, 13, "#d8a050", 6), (440, 160, 30, 10, "#b87a38", 0), (228, 164, 26, 9, "#b87a38", 0)])
    # Grandstand flags and the finish arch.
    body += box(0, 142, 640, 66, "url(#road)") + box(0, 140, 640, 5, "#fff0d0") + "".join(box(x, 140, 16, 5, "#d82c2c") for x in range(0, 640, 32)) + "".join(box(x, 190, 40, 4, "#fff0d0", 1) for x in range(-10, 640, 74))
    body += "".join(box(x, 20, 10, 124, "url(#gold)", 2) + circle(x + 5, 16, 8, "url(#gold)") for x in (468, 604)) + box(468, 26, 146, 32, "#fff8e8", 2, stroke="#8a5a1c", stroke_width=2) + "".join(box(472 + i * 11.500, 30 + j * 8, 11.5, 8, "#1c1418") for i in range(12) for j in range(3) if (i + j) % 2)
    body += "".join(box(20, y, long, w, "url(#rush)", w / 2) for y, long, w in [(66, 190, 3), (84, 230, 5), (104, 180, 7), (124, 210, 4), (150, 170, 6), (168, 190, 3), (48, 130, 2)])
    # The car: six pipes, one key, and it's still winding down.
    car = oval(8, 48, 142, 8, "#120c0e", opacity=0.5) + "".join(line(f"M{-30 - i * 10} {2 - i * 3}Q{-70 - i * 10} {-4 - i * 5} {-104 - i * 6} {-20 - i * 9}", "url(#gold)", 7) + oval(-105 - i * 6, -20 - i * 9, 4, 5.500, "#3a1c10") for i in range(3))
    car += path("M-122 18Q-126 -6 -86 -12L-34 -16Q-20 -40 8 -40L16 -18Q80 -18 122 0Q144 10 142 24Q138 32 120 32H-100Q-120 32 -122 18Z", "url(#red)", stroke="#5a0c18", stroke_width=2) + path("M-28 -16Q-16 -34 6 -34L11 -18Z", "#c8f4ff") + path("M-118 14H140Q142 20 140 24H-119Z", "url(#gold)") + line("M22 -12Q80 -12 118 4", "#ffc0a8", 3) + circle(130, 12, 8, "#fff8d0", stroke="#8a5a1c", stroke_width=2)
    car += circle(56, 2, 14, "#fff8e8") + line("M52 -4L57 -7V10M51 10H62", "#1c1418", 3)
    for x in (-74, 84):
        car += circle(x, 30, 25, "url(#tire)") + circle(x, 30, 18, "#fff0d8") + group(gear(17, 12, "url(#gold)", .26), x, 30, x)
    car += wing_key(-58, -42, 1.1, "url(#gold)", -8) + line("M-92 -72Q-58 -92 -24 -72M-30 -78L-22 -71L-32 -67", "#fff6c8", 3)
    body += group(car, 326, 126, -3, 1.0) + "".join(circle(x, y, s, "#f4dcb0", opacity=o) for x, y, s, o in [(182, 172, 12, .8), (160, 168, 15, .6), (132, 172, 13, .45), (104, 166, 16, .3)])
    body += "".join(group(gear(s, 8, "url(#gold)", .3), x, y, a) for x, y, s, a in [(196, 34, 8, 10), (156, 56, 6, 30), (232, 24, 5, 0), (120, 36, 5, 20)])
    save("tachyon_clockwork_racer", defs, body)


def drone_druid_clockwork_swarm():
    """The Wound Garden: water nothing, wind everything."""
    defs = (grad("sky", [(0, "#0c2420", 1), (0.6, "#2a5a44", 1), (1, "#a8a850", 1)]) + grad("gold", GOLD) + grad("copper", [(0, "#ffc8a0", 1), (0.5, "#c86a3c", 1), (1, "#5a2414", 1)]) + grad("green", [(0, "#8ad0a0", 1), (0.5, "#3a8a68", 1), (1, "#16443a", 1)]) + glow("sun", "#fff0a0", 0.9) + glow("eye", "#a8ff6a", 1.0) + grad("soil", [(0, "#4a3a28", 1), (1, "#140e0c", 1)]))
    r = random.Random(26)
    body = stars(8, 40, "#eaffc8") + circle(320, 90, 220, "url(#sun)", opacity=0.8) + "".join(group(gear(s, t, "#1c4438", .2, "#143830"), x, y, a, opacity=0.8) for x, y, s, t, a in [(80, 60, 52, 14, 5), (170, 30, 34, 10, 0), (560, 56, 56, 15, 3), (470, 26, 36, 11, 8), (24, 130, 40, 12, 0), (622, 138, 38, 12, 9)])
    # A glasshouse frame behind the beds.
    body += line("M150 180V84Q150 6 320 6Q490 6 490 84V180M235 180V24M405 180V24M150 84H490M320 6V60", "#c8a04a", 3, opacity=0.6) + land([(100, 172), (240, 178), (400, 176), (560, 172)], "url(#soil)")
    def flower(x, y, h, s, petals, c, lean=0):
        tip = (x + lean, y - h)
        out = line(f"M{x} {y}Q{x - lean * .4:.0f} {y - h * .5:.0f} {tip[0]} {tip[1]}", "#8a6a2c", 4) + "".join(circle(x + lean * t * t, y - h * t, 3, "url(#gold)") for t in (.25, .5, .75))
        out += leaf(x, y - h * .28, s * 1.3, -28, "url(#green)", "#d8f0b0") + leaf(x, y - h * .4, s * 1.2, 206, "url(#green)", "#d8f0b0")
        return out + group(around(petals, path(f"M0 0Q{-s * .5:.1f} {-s * .7:.1f} 0 {-s * 1.25:.1f}Q{s * .5:.1f} {-s * .7:.1f} 0 0Z", c, stroke="#4a2414", stroke_width=1)) + gear(s * .56, 10, "url(#gold)", .34, "#3a2410"), tip[0], tip[1], lean)
    body += flower(64, 190, 84, 24, 8, "url(#copper)", -6) + flower(124, 188, 58, 18, 7, "url(#gold)", 5) + flower(196, 188, 92, 24, 9, "url(#copper)", -5) + flower(446, 188, 94, 24, 9, "url(#copper)", 6) + flower(516, 188, 60, 18, 7, "url(#gold)", -5) + flower(580, 190, 86, 24, 8, "url(#copper)", 6)
    # The tallest one has its own key.
    body += flower(320, 186, 104, 40, 10, "url(#gold)") + wing_key(320, 30, .95, "url(#copper)") + box(296, 176, 48, 26, "url(#copper)", 3) + box(290, 172, 60, 8, "url(#gold)", 2) + wing_key(362, 188, .5, "url(#gold)", 90)
    def beetle(x, y, k, t):
        out = line("M-14 6L-26 16M-4 10L-8 24M10 8L16 22M-14 -6L-24 -12", "#4a2c14", 2.6) + oval(0, 0, 20, 14, "url(#gold)", stroke="#4a2c14", stroke_width=1.5) + line("M-18 -3Q0 -9 18 -3M0 -13V13", "#4a2c14", 1.5) + circle(22, 1, 9, "url(#copper)", stroke="#4a2c14", stroke_width=1.5) + circle(25, -1, 9, "url(#eye)") + circle(25, -1, 3, "#e8ffb0") + wing_key(-3, -26, .55, "url(#copper)") + "".join(oval(a, -20, 17, 5, "#eafff0", opacity=0.55, transform=f"rotate({b} {a} -20)") for a, b in [(-20, 24), (12, -24)])
        return group(out, x, y, t, k)
    body += beetle(238, 54, .85, -12) + group(beetle(0, 0, .8, -10), 402, 62, 0, "-1 1") + beetle(150, 92, .6, 10) + group(beetle(0, 0, .62, 8), 492, 96, 0, "-1 1") + beetle(252, 150, .7, -4) + group(beetle(0, 0, .7, 0), 396, 156, 0, "-1 1")
    save("drone_druid_clockwork_swarm", defs, body + dots(20, 40, ["#f0ffb0"], (30, 10, 610, 170), (0.8, 1.3, 1.8)))


def rover_war_beetle():
    """Under The Log: the strongest thing in the garden, moving house."""
    defs = (grad("sky", [(0, "#1c3a24", 1), (0.6, "#5a8a3c", 1), (1, "#c8d870", 1)]) + grad("bark", [(0, "#a87850", 1), (0.4, "#6a4430", 1), (1, "#2a1a16", 1)]) + grad("shell", [(0, "#fff0a0", 1), (0.35, "#d8982c", 1), (1, "#4a2c10", 1)]) + grad("horn", [(0, "#ffe08a", 1), (1, "#6a3e14", 1)]) + ball("cap", "#ff9a7a", "#d8402c", "#6a1418", 0.35, 0.2) + grad("moss", [(0, "#c8e86a", 1), (1, "#4a8a2c", 1)]) + glow("sun", "#fffbd0", 0.9) + glow("eye", "#a8ff6a", 1.0) + grad("soil", [(0, "#5a4028", 1), (1, "#1c120e", 1)]))
    r = random.Random(12)
    body = circle(480, 30, 220, "url(#sun)") + rays(480, 0, 10, 380, "#fff8c0", .14, .6, 18)
    for i in range(34):  # grass as tall as trees
        x, h, l = r.uniform(-10, 650), r.uniform(80, 180), r.uniform(-26, 26)
        body += path(f"M{x - 6:.0f} 190Q{x:.0f} {190 - h * .6:.0f} {x + l:.0f} {190 - h:.0f}Q{x + 8:.0f} {190 - h * .5:.0f} {x + 7:.0f} 190Z", r.choice(["#3a7430", "#4e8c38", "#2c5e2a"]), opacity=0.85)
    body += land([(80, 176), (230, 182), (400, 178), (560, 182)], "url(#soil)")
    # The log rests across the top; he is what is holding it up.
    body += path("M-20 26Q160 6 330 14Q500 4 660 22V74Q500 60 330 70Q160 62 -20 78Z", "url(#bark)") + "".join(line(f"M{x} {y}q{w / 2} {d} {w} 0", "#2a1a16", 2, opacity=0.7) for x, y, w, d in [(20, 44, 90, 6), (140, 36, 120, -5), (290, 46, 110, 6), (430, 34, 100, -4), (520, 52, 90, 5), (60, 62, 120, -4), (220, 58, 80, 4), (380, 58, 120, -5)]) + oval(180, 48, 15, 9, "#2a1a16") + oval(180, 48, 8, 4.500, "#6a4430")
    body += path("M-20 28Q160 6 330 14Q500 4 660 24V14Q630 2 590 8Q540 -6 480 2Q400 -8 330 2Q250 -8 190 4Q120 -4 60 12Q20 6 -20 16Z", "url(#moss)") + "".join(path(f"M{x - 12} {y}Q{x} {y + h} {x + 12} {y}Z", "url(#moss)") for x, y, h in [(80, 17, 40), (118, 13, 26), (250, 11, 36), (404, 10, 40), (560, 13, 38), (604, 17, 26)])
    def shroom(x, y, k):
        return group(path("M-7 0Q-4 -20 -6 -34H6Q4 -20 7 0Z", "#fff0d8") + path("M-28 -30Q-26 -58 0 -60Q26 -58 28 -30Q0 -22 -28 -30Z", "url(#cap)") + "".join(oval(a, b, c, c * .7, "#fff4e0") for a, b, c in [(-12, -42, 5), (4, -51, 5), (14, -38, 4), (-2, -34, 3)]), x, y, 0, k)
    body += shroom(92, 188, 1.25) + shroom(134, 190, .75) + shroom(548, 188, 1.15) + shroom(588, 190, .8) + shroom(56, 192, .6)
    # The beetle, legs braced.
    b = line("M-60 34L-92 40L-104 70M-20 44L-34 58L-40 78M34 42L48 58L46 78M66 30L92 38L100 70", "#1c1008", 9) + line("M-60 34L-92 40L-104 70M-20 44L-34 58L-40 78M34 42L48 58L46 78M66 30L92 38L100 70", "#8a5a1c", 4)
    b += path("M-98 26Q-100 -34 -34 -46Q18 -50 44 -22L46 34Q-20 54 -98 26Z", "url(#shell)", stroke="#1c1008", stroke_width=2) + line("M-94 6Q-40 -18 44 -8", "#1c1008", 2.4) + path("M-80 -10Q-60 -36 -24 -38", "none", stroke="#fffbe0", stroke_width=6, stroke_linecap="round", opacity=0.7) + "".join(circle(x, y, 4, "#4a2c10", opacity=0.6) for x, y in [(-66, 16), (-36, 24), (-6, 28), (22, 26), (-52, 2)])
    b += path("M40 -24Q74 -34 92 -6Q98 20 78 34Q58 40 42 34Z", "url(#shell)", stroke="#1c1008", stroke_width=2) + path("M62 -24Q66 -58 104 -66Q128 -70 134 -60Q112 -58 98 -44Q88 -34 86 -14Z", "url(#horn)", stroke="#1c1008", stroke_width=2)
    b += path("M82 6Q108 0 116 16Q112 30 90 32Q78 26 82 6Z", "#5a3814", stroke="#1c1008", stroke_width=2) + path("M108 12Q142 8 152 -26Q158 -46 176 -50Q164 -60 148 -50Q136 -20 104 0Z", "url(#horn)", stroke="#1c1008", stroke_width=2) + path("M152 -36L140 -52L156 -48Z", "url(#horn)", stroke="#1c1008", stroke_width=1.4) + circle(100, 15, 12, "url(#eye)") + circle(100, 15, 4.400, "#d8ff9a") + line("M112 24Q128 26 134 36M110 27Q122 34 124 44", "#1c1008", 2)
    body += oval(316, 186, 110, 9, "#0c0806", opacity=0.6) + group(b, 306, 112, 0, .96)
    body += "".join(group(circle(0, 0, 3.4, "#1c1008") + circle(5, -1, 2.6, "#1c1008") + circle(-5, 0, 4, "#1c1008") + line("M-3 2L-5 7M0 2V7M3 2L5 7", "#1c1008", 1) + (leaf(-6, -6, 14, -30, "#8ad04a", "#3a7430", .4)), x, y, 0, 1.0) for x, y in [(430, 186), (456, 187), (482, 186), (508, 188)])
    save("rover_war_beetle", defs, body + dots(31, 40, ["#ffffc8"], (150, 74, 600, 180), (0.8, 1.3, 2)))


BANNERS = (cinder_lava_panther, crucible_bell_founder, torque_drill_dragon, breach_war_rhino, stowaway_chimney_ghost,
           bulkhead_bank_vault, coupler_ghost_train, tachyon_clockwork_racer, drone_druid_clockwork_swarm, rover_war_beetle)
