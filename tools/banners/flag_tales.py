"""Flagship banners: tales, small heroes and winter. The rules at the top of build.py and skins.py hold."""
import math
import random

from build import glow, grad, save, stars
from scenery import *
from skins import ball, box, circle, cloud, group, line, oval, path, poly, ridge, spark, star

GOLD = [(0, "#fff0a8", 1), (0.5, "#e0a83c", 1), (1, "#8a5a1c", 1)]


def house(x, y, w, h, wall, roof, lit="#ffd87a", door=True):
    """A small house standing on `y`, its window lit."""
    return (box(x - w / 2, y - h, w, h, wall) + path(f"M{x - w * .64:.1f} {y - h}L{x} {y - h * 1.7:.1f}L{x + w * .64:.1f} {y - h}Z", roof)
            + box(x - w * .3, y - h * .75, w * .24, h * .32, lit, 1) + (box(x + w * .08, y - h * .6, w * .24, h * .6, "#3a2420", 1) if door else box(x + w * .08, y - h * .75, w * .24, h * .32, lit, 1)))


def tree(x, y, k, leaf_a, leaf_b, trunk="#5a3a28"):
    return group(box(-3, -22, 6, 24, trunk, 2) + "".join(circle(a, b, c, leaf_a) for a, b, c in [(-11, -28, 12), (11, -28, 12), (0, -38, 15)]) + circle(-5, -42, 7, leaf_b), x, y, k=k)


def accretor_world_builder():
    """Seven Days: the same rock seven times, beachfront by the last one."""
    defs = (grad("sky", [(0, "#0a1026", 1), (0.7, "#1c3a5e", 1), (1, "#3a7a8a", 1)]) + ball("rock", "#d8d4cc", "#8a8680", "#34323a") + ball("sea", "#c8f4ff", "#3a9ad8", "#0e2a5e") + ball("lava", "#ffd890", "#c8542c", "#3a1218") + ball("garden", "#d8ffb0", "#4ab070", "#0e3a4a")
            + glow("halo", "#a0f0d0", 0.9) + grad("ring", [(0, "#fff4c8", 0.3), (0.5, "#fff4c8", 1), (1, "#ffc87a", 0.4)], 0, 0, 1, 0) + glow("sun", "#fff0c0"))
    body = stars(61, 110) + circle(600, 20, 120, "url(#sun)") + path("M10 150Q160 40 320 100Q480 160 630 60", "none", stroke="#bfe8ff", stroke_width=1.2, stroke_dasharray="2 6", opacity=0.6)
    r = random.Random(2)
    for x, y, s, f in [(46, 130, 15, "rock"), (112, 98, 19, "lava"), (190, 80, 24, "rock"), (470, 134, 24, "sea"), (546, 104, 19, "sea"), (602, 72, 14, "garden")]:
        body += circle(x, y, s, f"url(#{f})")
        body += "".join(oval(x + r.uniform(-.55, .55) * s, y + r.uniform(-.5, .5) * s, s * .18, s * .12, {"rock": "#4a4850", "lava": "#ffe08a", "sea": "#f4ffff", "garden": "#e8ffd0"}[f], opacity=0.7) for _ in range(5))
    # The last day: seas, forests, clouds, a ring, and a deck chair.
    body += circle(320, 100, 150, "url(#halo)") + path("M208 122A118 24 -10 0 1 432 78", "none", stroke="url(#ring)", stroke_width=9) + circle(320, 100, 74, "url(#sea)")
    body += blob([(262, 72), (290, 46), (322, 50), (334, 72), (312, 92), (318, 112), (290, 126), (270, 104)], "#5ac06a") + blob([(350, 88), (378, 74), (390, 96), (384, 126), (360, 146), (346, 122)], "#4aae62") + blob([(284, 148), (312, 142), (330, 156), (312, 168)], "#7ad07a")
    body += "".join(group(line("M0 0V-9", "#6a4a2c", 1.6) + circle(0, -11, 4.5, "#2e8a4e"), x, y) for x, y in [(286, 68), (300, 62), (312, 74), (290, 86), (298, 108), (366, 98), (376, 110), (364, 124)])
    body += "".join(path(d, "none", stroke="#ffffff", stroke_width=w, stroke_linecap="round", opacity=0.8) for d, w in [("M254 98Q286 86 318 98", 6), ("M330 62Q356 56 372 66", 5), ("M300 132Q340 126 372 142", 6)])
    body += path("M208 122A118 24 -10 0 0 432 78", "none", stroke="url(#ring)", stroke_width=9) + path("M200 124A126 28 -10 0 0 440 76", "none", stroke="#ffffff", stroke_width=1.4, opacity=0.7)
    # Its first tourist, on the beach.
    body += path("M0 200V180Q160 160 320 178Q480 196 640 172V200Z", "#f0d8a0") + path("M0 200V190Q160 176 320 190Q480 204 640 186V200Z", "#d8b878")
    body += group(line("M0 0V-40", "#e8e0d0", 2.4) + path("M-26 -34Q0 -62 26 -34Z", "#e8543c") + path("M-9 -34Q0 -62 9 -34Z", "#fff4e0") + path("M-34 0L-18 -14L-14 0M-26 -6H-8", "none", stroke="#6a4a2c", stroke_width=2.4), 196, 178, 8)
    save("accretor_world_builder", defs, body + spark(384, 44, 9))


def ballast_sleeping_giant():
    """Do Not Wake: the hill has a nose, and the village is very quiet."""
    defs = (grad("sky", [(0, "#1c2450", 1), (0.6, "#6a5a90", 1), (1, "#f0a878", 1)]) + ball("moon", "#fffdf0", "#f0e8d0", "#b0a8c0") + glow("halo", "#fff4d0", 0.7) + grad("hill", [(0, "#6aa858", 1), (1, "#1e4a3c", 1)]) + grad("stone", [(0, "#b8b4a4", 1), (1, "#5a5e58", 1)]))
    body = stars(62, 70) + circle(520, 44, 110, "url(#halo)") + moon(520, 44, 22, "#d8d0c8") + ridge(4, 134, 10, "#4a4a78", 40)
    # He lies on his back: head at the left, belly in the middle, knees and toes.
    body += path("M70 200V168Q92 160 110 162Q104 132 128 118Q136 108 150 110L158 90Q166 84 172 96L176 114Q196 120 198 142Q210 158 232 148Q270 70 350 74Q424 80 440 136Q466 140 480 110Q500 90 522 116Q540 146 566 150Q580 128 592 150L600 200Z", "url(#hill)")
    body += path("M118 134Q138 122 150 130M182 128Q188 130 192 138", "none", stroke="#1e4a3c", stroke_width=3) + path("M130 142q9 7 18 0M170 140q6 6 14 0", "none", stroke="#12302a", stroke_width=2.6, stroke_linecap="round") + path("M154 160Q170 168 186 158", "none", stroke="#12302a", stroke_width=2.6, stroke_linecap="round")
    body += path("M160 164q6 7 12 0", "#e0f0d0") + path("M112 164Q124 196 160 196Q200 194 206 164Q190 180 160 178Q130 178 112 164Z", "#9ac07a")
    for i, (x, y, k) in enumerate([(214, 104, 7), (232, 78, 10), (258, 46, 14)]):  # breath, drawn as clouds that rise from him
        body += cloud(x, y, k / 40, "#fff4e8", 0.75)
    # The village on his belly, one sheep too many.
    hs = [(284, 108, 17, 13, "#e8d8b8", "#a8483c"), (306, 92, 18, 15, "#f0e4c8", "#7a4a6a"), (334, 80, 20, 17, "#e8d8b8", "#c86a3c"), (366, 82, 18, 15, "#f0e4c8", "#a8483c"), (390, 92, 17, 14, "#e8d8b8", "#4a6a8a"), (412, 110, 16, 13, "#f0e4c8", "#c86a3c")]
    body += box(345, 46, 13, 36, "#e8dcc4") + path("M341 47L351.500 26L362 47Z", "#4a5a7a") + box(349, 52, 5, 8, "#ffd87a", 2) + "".join(house(*h) for h in hs)
    body += "".join(tree(x, y, k, "#3a8a4a", "#7ac068") for x, y, k in [(262, 124, .6), (430, 130, .6), (484, 112, .7), (508, 104, .5), (572, 150, .5)]) + line("M334 82Q330 110 352 122Q380 138 360 170Q350 188 360 200", "#e8d0a0", 5, opacity=0.8)
    for x, y in [(300, 134), (320, 142), (398, 140), (410, 152), (276, 158)]:
        body += group("".join(circle(a, b, 5, "#fffaf0") for a, b in [(-5, 0), (5, 0), (0, -4), (0, 2)]) + oval(9, -2, 3, 3.6, "#3a3438") + line("M-4 5V10M4 5V10", "#3a3438", 1.8), x, y, k=.9)
    body += "".join(group(oval(0, 0, 13, 9, "url(#stone)"), x, y) for x, y in [(96, 192), (244, 190), (470, 188), (548, 190)]) + group(box(-22, -26, 44, 20, "#c89a60", 2, stroke="#5a3a24", stroke_width=2) + box(-2, -6, 4, 22, "#5a3a24") + oval(0, -16, 9, 4, "none", stroke="#5a3a24", stroke_width=2) + line("M-12 -9L12 -23", "#c8382c", 3), 224, 186)
    save("ballast_sleeping_giant", defs, body)


def astronaut_moon_landing():
    """Second Grade Play: the Moon is cardboard and everyone is on their feet."""
    defs = (grad("sky", [(0, "#101a44", 1), (1, "#2a3f86", 1)]) + grad("curtain", [(0, "#e04a48", 1), (1, "#7a1420", 1)]) + ball("moon", "#ffffff", "#d8d4c8", "#8a8894") + glow("spot", "#fff6d0", 0.8) + grad("beam", [(0, "#fff6d0", 0.5), (1, "#fff6d0", 0)]) + grad("wood", [(0, "#d89a58", 1), (1, "#7a4a2a", 1)]) + grad("foil", [(0, "#ffffff", 1), (0.5, "#b8c4d4", 1), (1, "#707c94", 1)], 0, 0, 1, 1))
    r = random.Random(5)
    body = ""
    for i in range(18):  # paper stars on strings
        x, y = 130 + i * 23, r.uniform(16, 84)
        body += line(f"M{x} 0V{y:.0f}", "#8a9ad0", 0.8) + group(path(star(5, r.choice([6, 8, 10]), 3.6), r.choice(["#ffe07a", "#fff4c0", "#ffc85a"])), x, y, r.uniform(-20, 20))
    body += circle(320, 80, 190, "url(#spot)") + path("M250 0H390L470 170H170Z", "url(#beam)")
    body += circle(236, 46, 20, "#3a8ad8") + blob([(226, 36), (240, 32), (246, 44), (234, 52)], "#5ac06a") + line("M236 0V26", "#8a9ad0", 1) + path("M226 60l10 -6 10 6", "none", stroke="#fff", stroke_width=2)
    # The Moon, painted by twenty-two people.
    body += path("M176 172Q196 118 262 112Q320 102 384 114Q446 122 464 172Z", "url(#moon)") + "".join(oval(x, y, a, a * .5, "#a8a49c") + oval(x, y + 1.5, a * .7, a * .32, "#8a8680") for x, y, a in [(232, 146, 16), (404, 142, 18), (284, 128, 9), (360, 126, 10), (430, 160, 10), (208, 162, 8)])
    # A box rocket with foil, buttons and a good deal of tape.
    ship = path("M-22 -8V-66Q-20 -92 0 -106Q20 -92 22 -66V-8Z", "url(#foil)", stroke="#4a5474", stroke_width=1.6) + path("M-16 -80Q-10 -96 0 -106Q10 -96 16 -80Z", "#e8483c") + circle(0, -58, 10, "#2a4a8a", stroke="#ffd04a", stroke_width=4) + path("M-22 -34L-42 -2L-22 -8Z M22 -34L42 -2L22 -8Z", "#e8483c")
    ship += box(-20, -30, 16, 6, "#e8c88a", 1, opacity=0.9) + box(4, -76, 18, 6, "#e8c88a", 1, opacity=0.9) + line("M-14 -84L-6 -20M12 -46L18 -14", "#ffffff", 1, opacity=0.7) + "".join(line(f"M{x} -8L{x * 1.5:.0f} 6", "#8a94a8", 4) for x in (-14, 0, 14))
    body += group(ship, 320, 118, 2, 0.94)
    body += group(line("M0 0V-52", "#e0c890", 3) + path("M1 -52Q12 -57 20 -52T38 -52V-30Q28 -25 20 -30T1 -30Z", "#f08a2c") + path("M22 -49A8.500 8.500 0 1 0 22 -33.500A9.500 9.500 0 0 1 22 -49Z", "#ffffff"), 408, 142, 6)
    # Stage, curtains and the front row.
    body += box(0, 168, 640, 34, "url(#wood)") + "".join(line(f"M{x} 170L{x + (x - 320) * .2:.0f} 200", "#6a3e22", 1.2, opacity=0.6) for x in range(20, 640, 44))
    for s in (0, 1):
        c = path("M0 0H128Q122 60 86 96Q62 118 66 176H0Z", "url(#curtain)") + "".join(path(f"M{x} 0Q{x - 4} 80 {x * .5:.0f} 172", "none", stroke="#5a0c18", stroke_width=4, opacity=0.5) for x in (22, 46, 70, 94, 114)) + box(0, 104, 78, 8, "#ffd04a", 3)
        body += group(c, 640 if s else 0, 0, 0, "-1 1" if s else "1 1")
    body += box(0, 0, 640, 14, "#a81e2a") + "".join(path(f"M{x} 12h40q-4 16 -20 16t-20 -16z", "#d83a3c") + line(f"M{x + 4} 24q16 10 32 0", "#ffd04a", 2.4) for x in range(0, 640, 40))
    body += "".join(circle(x, 204 - (x % 3) * 3, 12, "#101430") + line(f"M{x - 13} 200L{x - 15} 180M{x + 13} 200L{x + 15} 180", "#101430", 5) for x in range(24, 640, 54))
    save("astronaut_moon_landing", defs, body)


def bivouac_last_campfire():
    """The Last Story: the bear came to hear it."""
    defs = (grad("sky", [(0, "#0a1030", 1), (0.65, "#22305e", 1), (1, "#5a4a5e", 1)]) + glow("fire", "#ff9a3c", 1.0) + grad("bear", [(0, "#2c3c80", 0.95), (1, "#141c48", 0.95)]) + grad("ground", [(0, "#4a3a34", 1), (1, "#14121c", 1)]) + glow("eye", "#ffe8a0"))
    body = stars(63, 130)
    # A bear made of the night, leaning over the camp with its chin on its paws.
    bear = path("M-150 100Q-158 30 -96 6Q-92 -14 -78 -30Q-92 -58 -68 -68Q-46 -74 -38 -52Q0 -64 38 -52Q46 -74 68 -68Q92 -58 78 -30Q92 -14 96 6Q158 30 150 100Z", "url(#bear)", stroke="#7a94e8", stroke_width=1.6)
    bear += path("M-62 -46Q-72 -60 -60 -60Q-50 -60 -50 -50Z M62 -46Q72 -60 60 -60Q50 -60 50 -50Z", "#4a5cb0") + oval(0, 8, 32, 23, "#3a4c9c") + path("M-13 -6Q0 -14 13 -6Q8 8 0 9Q-8 8 -13 -6Z", "#0c1230") + path("M0 9V17Q-10 26 -18 18M0 17Q10 26 18 18", "none", stroke="#0c1230", stroke_width=2.4, stroke_linecap="round")
    bear += "".join(circle(x, -18, 13, "url(#eye)") + circle(x, -18, 4.6, "#fff4c8") + circle(x, -18, 2.4, "#14183a") for x in (-32, 32))
    marks = [(-120, 60), (-96, 24), (-70, -8), (-46, -38), (0, -46), (46, -38), (70, -8), (96, 24), (120, 60)]
    bear += line("M" + "L".join(f"{x} {y}" for x, y in marks), "#a8c0ff", 1, opacity=0.7) + "".join(spark(x, y, 6, "#ffffff") for x, y in marks)
    body += group(bear, 320, 76, 0, 1.0)
    body += "".join(pine(x, 176, h, "#0c1428") for x, h in [(18, 130), (58, 96), (96, 118), (134, 74), (506, 74), (546, 118), (584, 96), (624, 130)])
    body += path("M0 200V166Q160 154 320 160Q480 154 640 166V200Z", "url(#ground)") + circle(320, 160, 130, "url(#fire)")
    body += "".join(group(path("M-13 6Q-16 -6 -4 -6Q4 -8 14 -4Q18 2 14 6Z", "#2c3c80", stroke="#7a94e8", stroke_width=1) + "".join(line(f"M{x} 4v5", "#c8d4ff", 1.8) for x in (-7, 0, 7)), x, 172, k=1.5) for x in (222, 418))
    # The fire, the logs to sit on, a pot, and one empty place.
    body += "".join(line(d, "#6a4026", 9) for d in ("M290 180L346 168", "M350 180L294 168")) + "".join(circle(x, y, 6, "#6a625e") for x, y in [(276, 180), (290, 187), (310, 190), (332, 190), (350, 187), (364, 180)]) + flame(320, 172, 1.8, "#ff8a2a", "#fff0a0") + flame(304, 174, 1.1, "#ffb040", "#fff6c0") + flame(337, 174, 1.1, "#ffb040", "#fff6c0")
    body += "".join(line(f"M{x} 188H{x + 56}", "#5a3a26", 13) + oval(x + 58, 188, 5, 6.5, "#c89a68") for x in (164, 412)) + group(path("M-34 0L0 -46L34 0Z", "#d8783c") + path("M0 -46L-10 0H10Z", "#3a1e1c") + path("M0 -46L34 0H20Z", "#a8502c"), 102, 184) + group(box(-7, -16, 14, 18, "#ffe08a", 3) + box(-9, -19, 18, 5, "#4a4450", 2) + path("M-7 -19Q0 -32 7 -19", "none", stroke="#4a4450", stroke_width=2), 524, 186)
    save("bivouac_last_campfire", defs, body + dots(12, 40, ["#ffc060", "#ff8a3a"], (270, 40, 370, 160), (0.9, 1.4, 2)))


def kite_sky_whale():
    """More String: a very large kite, holding everyone up."""
    defs = (grad("sky", [(0, "#4a8ad8", 1), (0.6, "#a8d4f0", 1), (1, "#ffe4c0", 1)]) + grad("whale", [(0, "#4a78c0", 1), (1, "#22407e", 1)]) + grad("belly", [(0, "#f4faff", 1), (1, "#a8c8e8", 1)]) + glow("sun", "#fff4c8", 0.9) + grad("grass", [(0, "#9ad070", 1), (1, "#3a8a58", 1)]))
    body = circle(480, 60, 170, "url(#sun)") + "".join(cloud(*c) for c in [(80, 46, .7, "#ffffff", .8), (560, 34, .8, "#ffffff", .85), (40, 128, .6, "#fff8f0", .7), (600, 124, .8, "#fff8f0", .7)])
    whale = path("M-150 6Q-140 -48 -60 -58Q40 -66 104 -20Q134 -4 156 -26Q150 -48 166 -62Q178 -50 176 -36Q192 -46 208 -40Q202 -20 178 -14Q160 26 104 34Q0 56 -90 44Q-146 34 -150 6Z", "url(#whale)")
    whale += path("M-150 8Q-90 26 -20 24Q50 26 104 34Q0 56 -90 44Q-144 34 -150 8Z", "url(#belly)") + "".join(path(f"M{x} {16 + i * 1.4:.0f}Q{x + 40} {38 - i * .6:.0f} {x + 84} {40 - i:.0f}", "none", stroke="#7a9cc8", stroke_width=1.4) for i, x in enumerate(range(-134, -40, 18)))
    whale += path("M-40 26Q-56 62 -90 74Q-92 46 -72 26Z", "#2e539c") + circle(-104, -4, 6, "#ffffff") + circle(-105, -3.500, 4, "#14204a") + circle(-106.5, -5, 1.3, "#ffffff") + path("M-116 -13q10 -8 22 -2", "none", stroke="#1c3468", stroke_width=2.4, stroke_linecap="round") + path("M-146 12Q-120 20 -98 14", "none", stroke="#1c3468", stroke_width=2.4, stroke_linecap="round")
    whale += "".join(path(d, c, opacity=0.9) for d, c in [("M-50 -56L-20 -60L-6 -30L-40 -24Z", "#ffb84a"), ("M20 -54L50 -44L36 -14L8 -24Z", "#f06a5a"), ("M70 -30L98 -16L78 6L52 -4Z", "#5ad0b8")]) + line("M-50 -56L-20 -60L-6 -30L-40 -24ZM20 -54L50 -44L36 -14L8 -24ZM70 -30L98 -16L78 6L52 -4Z", "#fff4e0", 1.6, stroke_dasharray="3 4")
    whale += "".join(path(f"M-60 -60Q{-60 + s * 6} -82 {-60 + s * 20} -80", "none", stroke="#e8f8ff", stroke_width=4, stroke_linecap="round") for s in (-1, 1))
    def kite(x, y, k, a, b, turn):
        return group(path("M0 -20L14 0L0 24L-14 0Z", a) + path("M0 -20L14 0H-14Z", b) + line("M0 24Q8 34 0 42Q-8 50 0 58", a, 1.6) + "".join(path(f"M-5 {y}l5 3l5 -3v6l-5 -3l-5 3z", b) for y in (34, 46)), x, y, turn, k)
    kites = [(150, 88, .8, "#f06a5a", "#ffd04a", -16), (468, 128, .8, "#5ad0b8", "#fff4d0", 14), (544, 84, .7, "#ffb84a", "#f06a5a", 20), (100, 40, .6, "#a87ae0", "#ffd04a", -10)]
    strings = [(320, 176, 262, 116), (320, 176, 330, 124), (320, 176, 390, 110), (320, 176, 154, 104), (320, 176, 464, 144), (320, 176, 540, 98), (320, 176, 104, 54)]
    body += "".join(path(f"M{a} {b}Q{(a + c) / 2:.0f} {(b + d) / 2 + 14:.0f} {c} {d}", "none", stroke="#fffbe0", stroke_width=1.4) for a, b, c, d in strings) + group(whale, 306, 76, -4, 0.98) + "".join(kite(*k) for k in kites) + "".join(bird(x, y, k, "#ffffff", t) for x, y, k, t in [(196, 34, .5, -8), (222, 24, .4, 6), (520, 40, .4, 4)])
    # The hill, and a spool with a lot of string gone from it.
    body += path("M0 200V186Q160 176 250 184Q320 162 390 184Q480 176 640 188V200Z", "url(#grass)") + group(box(-15, -15, 30, 5, "#c88a4a", 2) + box(-15, 11, 30, 5, "#c88a4a", 2) + box(-11, -10, 22, 21, "#fff4d0") + "".join(line(f"M-11 {y}L11 {y + 3}", "#e0c890", 1.2) for y in range(-9, 9, 4)), 320, 174)
    save("kite_sky_whale", defs, body)


def rover_best_friend():
    """Who Is A Good Dog: they put the answer in the northern sky."""
    defs = (grad("sky", [(0, "#070c26", 1), (0.7, "#1c3260", 1), (1, "#3a6a88", 1)]) + glow("nose", "#bfe4ff") + glow("way", "#6a8ae0", 0.45) + grad("snow", [(0, "#dcecff", 1), (1, "#6a88b8", 1)]) + grad("roof", [(0, "#e05a48", 1), (1, "#8a2428", 1)]))
    body = stars(64, 200) + "".join(oval(320 + i * 66, 74 - i * 14, 130, 46, "url(#way)") for i in (-3, -1, 1, 3))
    # A running hound in stars.
    p = {"nose": (478, 62), "brow": (452, 44), "ear": (430, 26), "neck": (420, 62), "chest": (412, 98), "back": (330, 58), "rump": (240, 66), "tail": (196, 34), "tip": (164, 24), "belly": (330, 104), "hip": (248, 104), "fk": (446, 118), "fp": (486, 110), "gk": (424, 132), "gp": (462, 142), "hk": (212, 124), "hp": (168, 122), "ik": (232, 134), "ip": (196, 150), "jaw": (450, 72)}
    skin = "M" + "L".join(f"{p[k][0]} {p[k][1]}" for k in ("nose", "brow", "ear", "neck", "back", "rump", "hip", "belly", "chest", "neck", "jaw")) + "Z"
    body += path(skin, "#8ab4ff", opacity=0.14)
    for run in (("nose", "brow", "ear", "neck", "back", "rump", "tail", "tip"), ("nose", "jaw", "neck", "chest", "belly", "hip", "rump"), ("chest", "fk", "fp"), ("chest", "gk", "gp"), ("hip", "hk", "hp"), ("hip", "ik", "ip")):
        body += line("M" + "L".join(f"{p[k][0]} {p[k][1]}" for k in run), "#cfe4ff", 1.6, opacity=0.8)
    body += "".join(circle(x, y, 15, "url(#nose)") + spark(x, y, 9 if k in ("nose", "neck", "rump", "chest", "tip") else 6, "#ffffff") for k, (x, y) in p.items()) + circle(449, 53, 2.6, "#ffe08a")
    # Below: his house, his ball, and the way he went.
    body += "".join(pine(x, 178, h, "#12264a", "#bcd4f4") for x, h in [(30, 62), (60, 44), (590, 66), (620, 48), (556, 40)]) + path("M0 200V174Q160 160 320 172Q480 160 640 176V200Z", "url(#snow)")
    body += group(box(-26, -30, 52, 32, "#c88a52") + "".join(line(f"M-26 {y}H26", "#8a5a34", 1.2) for y in (-20, -10)) + path("M-34 -28L0 -56L34 -28Z", "url(#roof)") + path("M-13 2V-14Q0 -30 13 -14V2Z", "#2a1a20") + path("M-34 -28L0 -56L34 -28L28 -28L0 -50L-28 -28Z", "#ffffff"), 110, 180) + group(circle(0, 0, 8, "#f0d03c") + path("M-7 -4Q0 0 7 -4M-7 4Q0 0 7 4", "none", stroke="#fffbe0", stroke_width=1.6), 176, 184)
    for i in range(9):
        x, y = 226 + i * 34, 184 - math.sin(i / 8 * math.pi) * 6 + (i % 2) * 6
        body += group(oval(0, 2, 4.6, 3.8, "#4a78c8") + "".join(circle(a, b, 1.8, "#4a78c8") for a, b in [(-5, -3), (-1.8, -5), (1.8, -5), (5, -3)]), x, y, 80, 0.9)
    save("rover_best_friend", defs, body)


def comet_wish():
    """Make A Wish: he heard."""
    defs = (grad("sky", [(0, "#12103a", 1), (0.6, "#3a3a86", 1), (1, "#d88ab0", 1)]) + grad("tail", [(0, "#fff4c0", 1), (0.5, "#c8b4ff", 0.6), (1, "#c8b4ff", 0)], 0, 0, 1, 0) + grad("horse", [(0, "#ffffff", 1), (1, "#b8c8ff", 1)]) + glow("lit", "#e8ecff", 0.9) + grad("water", [(0, "#6a5a9a", 1), (1, "#1c1a48", 1)]) + grad("stone", [(0, "#b8aec8", 1), (1, "#5a5078", 1)]))
    body = stars(65, 140) + circle(290, 70, 190, "url(#lit)", opacity=0.7)
    for y, h, o in [(58, 30, .7), (74, 18, .8), (48, 10, .6), (92, 8, .5)]:
        body += path(f"M250 {y}Q440 {y - h} 650 {y - 50 - h}V{y - 34}Q440 {y + h * .4:.0f} 250 {y + 12}Z", "url(#tail)", opacity=o)
    # A horse of starlight mid leap.
    horse = path("M-96 -12Q-92 -26 -76 -32L-68 -44L-62 -34Q-46 -34 -36 -14Q-20 -2 14 -6Q44 -10 58 6Q66 18 60 32L82 52L92 72L84 74L70 58L46 42Q40 58 52 74L60 90L50 92L38 74Q26 56 30 38Q8 44 -12 36Q-22 52 -44 54L-64 46L-68 53L-76 48L-66 38L-44 42Q-36 36 -36 28Q-52 40 -72 34L-90 22L-86 15L-70 24Q-56 24 -46 12Q-54 -2 -62 -6Q-72 0 -84 -2Q-94 -2 -96 -12Z", "url(#horse)")
    horse += circle(-74, -20, 2.4, "#3a3470") + "".join(path(d, "none", stroke=c, stroke_width=w, stroke_linecap="round") for d, c, w in [("M-60 -36Q-34 -52 -8 -40", "#c8b4ff", 7), ("M-52 -28Q-24 -40 6 -26", "#ffffff", 6), ("M-44 -18Q-20 -26 6 -16", "#a8c0ff", 5), ("M58 8Q96 -8 134 -4", "#ffffff", 8), ("M60 14Q98 8 140 20", "#c8b4ff", 7), ("M60 20Q90 24 118 40", "#a8c0ff", 5)])
    horse += "".join(spark(x, y, s, "#fff6c0") for x, y, s in [(-30, -42, 6), (-6, -30, 5), (96, -4, 7), (116, 14, 6), (10, 14, 5), (30, 20, 4), (-14, 18, 4)])
    body += group(horse, 300, 74, 10, 1.0) + "".join(spark(x, y, s, "#fff0b0") for x, y, s in [(196, 120, 8), (170, 100, 5), (346, 158, 7), (372, 146, 5)])
    # A well on a hill, with one more coin going in.
    body += ridge(9, 172, 6, "#2a2458", 40) + path("M0 200V182Q170 158 320 166Q470 158 640 184V200Z", "url(#water)")
    body += group(box(-3 - 24, -52, 6, 50, "#6a4a48") + box(21, -52, 6, 50, "#6a4a48") + path("M-38 -48L0 -72L38 -48Z", "#a84a5a") + line("M-24 -40H24", "#4a3438", 4) + line("M0 -40V-22", "#e8dcc0", 1.4) + path("M-7 -22H7L5 -10H-5Z", "#8a6a58") + path("M-32 -10H32L28 22H-28Z", "url(#stone)") + oval(0, -10, 32, 7, "#d0c8dc") + oval(0, -9, 26, 5, "#1c1a48") + "".join(line(f"M-30 {y}H30", "#4a4268", 1.2) for y in (2, 12)), 470, 178, 0, 0.86) + circle(462, 146, 4, "#ffd04a", stroke="#fff4c0", stroke_width=1.2) + line("M440 128Q452 126 460 140", "#fff4c0", 1.2, stroke_dasharray="2 3")
    save("comet_wish", defs, body)


def beepis_night_express_mail():
    """Last Mail Out: four hundred letters, one night."""
    defs = (grad("sky", [(0, "#0c1438", 1), (0.6, "#2a3c78", 1), (1, "#7a6a9a", 1)]) + ball("moon", "#fffdf0", "#f4e8c8", "#c0b0a8") + glow("halo", "#fff0c8", 0.8) + grad("trail", [(0, "#ffe8a0", 0), (1, "#ffe8a0", 0.9)], 0, 0, 1, 0) + grad("hull", [(0, "#f05a4c", 1), (1, "#9a2030", 1)]) + grad("snow", [(0, "#e8f0ff", 1), (1, "#7a90c0", 1)]) + glow("lamp", "#ffd880"))
    r = random.Random(12)
    body = stars(66, 110) + circle(330, 84, 200, "url(#halo)") + moon(330, 84, 68, "#d8ccb8") + path("M0 128Q150 116 270 92L270 100Q150 134 0 150Z", "url(#trail)")
    def letter(x, y, k, t, seal="#e8483c"):
        return group(box(-11, -7.5, 22, 15, "#fffaf0", 1.5, stroke="#c8b898", stroke_width=0.8) + path("M-11 -7L0 2L11 -7", "none", stroke="#b8a888", stroke_width=1.2) + circle(0, 1.5, 2.6, seal), x, y, t, k)
    body += "".join(letter(r.uniform(20, 262), 128 - x * .08 + r.uniform(-22, 22), r.uniform(.5, .95), r.uniform(-40, 40), r.choice(["#e8483c", "#3a7ad8", "#3aae6a"])) for x in range(0, 260, 14))
    # The sleigh plane, and the cranes that pull it.
    plane = path("M-70 -4Q-66 -26 -30 -24H34Q62 -20 66 2Q60 20 26 20H-40Q-66 16 -70 -4Z", "url(#hull)") + path("M-70 -4L-92 -34L-62 -30L-48 -20Z", "#ffd04a") + box(-46, 0, 100, 4, "#fff4d8") + path("M8 -24Q12 -42 28 -40Q40 -38 40 -22Z", "#bfe8ff", stroke="#ffd04a", stroke_width=2.4) + path("M-24 6L-46 40H-12L20 8Z", "#c83a3c") + path("M-14 -24L-26 -50H0L14 -24Z", "#c83a3c") + path("M-44 20Q-46 32 -30 32H40Q60 32 66 20", "none", stroke="#ffd04a", stroke_width=4, stroke_linecap="round") + line("M-20 20V32M20 20V32", "#ffd04a", 3) + circle(66, -2, 26, "url(#lamp)") + circle(66, -2, 5, "#fff4c0")
    plane += group(letter(0, 0, 1.3, 0), -22, -4)
    body += group(plane, 322, 92, -8, 0.98)
    crane = path("M-22 6L0 -2L22 -14L10 2L-2 10Z", "#ffffff") + path("M-6 2L-2 -28L10 0Z", "#d8e4ff") + path("M-2 4L-16 -22L4 -2Z", "#f4f8ff") + path("M22 -14L32 -8L22 -10Z", "#e85a4c")
    cranes = [(450, 60, .95), (502, 42, .9), (492, 86, .9), (552, 58, .85), (600, 34, .8)]
    body += "".join(path(f"M388 84Q{(388 + x) / 2:.0f} {(84 + y) / 2 + 14:.0f} {x - 16:.0f} {y + 6}", "none", stroke="#ffe8a0", stroke_width=1.4) for x, y, _ in cranes) + "".join(group(crane, x, y, -8, k) for x, y, k in cranes)
    # Every chimney has a box.
    body += path("M0 200V170Q160 156 320 168Q480 156 640 172V200Z", "url(#snow)")
    for x, y, c in [(60, 180, "#5a4a78"), (118, 184, "#6a4a5a"), (188, 184, "#4a5a88"), (446, 184, "#6a4a5a"), (520, 184, "#4a5a88"), (584, 180, "#5a4a78")]:
        body += house(x, y, 34, 22, c, "#ffffff") + line(f"M{x + 28} {y}V{y - 12}", "#3a2a30", 2.4) + box(x + 22, y - 19, 13, 8, "#e8483c", 3)
    save("beepis_night_express_mail", defs, body + flakes(13, 70))


def lumen_guardian_angel():
    """Top Of The Tree: eleven winters, and the box it came down from is empty."""
    defs = (grad("sky", [(0, "#3a1e3a", 1), (0.6, "#6a3444", 1), (1, "#a8604a", 1)]) + glow("lit", "#fff4c8", 1.0) + grad("tree", [(0, "#3a9a64", 1), (1, "#0e3a34", 1)]) + grad("paper", [(0, "#ffffff", 1), (1, "#d8d0f0", 1)]) + grad("gold", GOLD) + glow("bulb", "#ffd070") + glow("heat", "#ff9a4a", 0.8) + grad("night", [(0, "#101c48", 1), (1, "#4a6aa8", 1)]))
    r = random.Random(3)
    body = "".join(box(x, 0, 20, 170, "#8a4a50", opacity=0.22) for x in range(0, 640, 40))
    for x in (76, 564):  # windows, snowing
        body += box(x - 44, 22, 88, 100, "#5a2c2c", 3) + box(x - 38, 28, 76, 88, "url(#night)") + "".join(circle(r.uniform(x - 36, x + 36), r.uniform(30, 112), r.choice([1, 1.6, 2.2]), "#ffffff") for _ in range(30)) + box(x - 2, 28, 4, 88, "#5a2c2c") + box(x - 38, 70, 76, 4, "#5a2c2c") + path(f"M{x - 38} 116Q{x - 20} 102 {x} 110Q{x + 22} 102 {x + 38} 116Z", "#ffffff") + path(f"M{x - 52} 14H{x + 52}L{x + 46} 34Q{x} 20 {x - 46} 34Z", "#c83a48")
    body += circle(320, 62, 210, "url(#lit)")
    # The top of a very tall tree.
    for y, w in [(210, 170), (174, 128), (138, 88), (108, 52)]:
        body += path(f"M320 {y - 58}Q{320 + w * .4:.0f} {y - 20} {320 + w} {y}Q{320 + w * .6:.0f} {y + 6} {320 + w * .5:.0f} {y - 2}Q{320 + w * .25:.0f} {y + 9} 320 {y}Q{320 - w * .25:.0f} {y + 9} {320 - w * .5:.0f} {y - 2}Q{320 - w * .6:.0f} {y + 6} {320 - w} {y}Q{320 - w * .4:.0f} {y - 20} 320 {y - 58}Z", "url(#tree)")
        body += line(f"M{320 - w * .72:.0f} {y - 12}Q320 {y + 6} {320 + w * .62:.0f} {y - 22}", "url(#gold)", 2.4)
        for i in range(int(w / 18) + 1):
            x = 320 - w * .66 + i * w * 1.3 / max(1, int(w / 18))
            body += circle(x, y - 10, 13, "url(#bulb)") + circle(x, y - 10, 4, r.choice(["#ffe08a", "#ff7a6a", "#8ad0ff", "#ffffff"]))
    body += "".join(circle(x, y, 8, c) + circle(x - 2.5, y - 3, 2.4, "#fff", opacity=0.8) + box(x - 2, y - 11, 4, 4, "#e0a83c") for x, y, c in [(268, 150, "#d83a48"), (372, 146, "#3a7ad8"), (300, 116, "#e8a83c"), (232, 184, "#8a4ac8"), (344, 180, "#d83a48"), (412, 186, "#e8a83c")])
    # A folded paper angel: six wings, no face, one good halo.
    wing = "".join(group(path("M0 0Q22 -26 62 -24Q52 -16 56 -10Q46 -6 48 0Q38 2 38 8Q18 12 0 6Z", "url(#paper)", stroke="#b0a4d8", stroke_width=1) + line("M8 0Q30 -14 52 -18M10 3Q30 -4 44 -5", "#b0a4d8", 1), 4, 0, t, k) for t, k in [(-34, .92), (0, .84), (34, .7)])
    angel = both(wing) + path("M0 -12L22 42Q11 48 0 42Q-11 48 -22 42Z", "url(#paper)", stroke="#b0a4d8", stroke_width=1) + line("M0 -10V42M-4 0L-12 44M4 0L12 44", "#c8bce8", 1) + circle(0, -18, 9, "#fffdf4", stroke="#d8c8a0", stroke_width=1) + oval(0, -34, 14, 4.4, "none", stroke="url(#gold)", stroke_width=3)
    body += group(angel, 320, 50, 0, 0.95)
    body += group(box(-24, -20, 48, 24, "#c89a68", 1) + path("M-24 -20L-38 -30L-12 -28L0 -20Z M24 -20L38 -30L12 -28L0 -20Z", "#e0b888") + "".join(path(f"M{x} -20q4 -10 8 0", "#f4f0ff") for x in (-18, -8, 2, 10)), 520, 196) + group(box(-20, -22, 40, 24, "#3a7ad8", 1) + box(-3, -22, 6, 24, "#ffe08a") + path("M0 -22Q-16 -36 -12 -24ZM0 -22Q16 -36 12 -24Z", "#ffe08a"), 128, 196)
    save("lumen_guardian_angel", defs, body)


def bloom_four_seasons():
    """The Whole Year: one tree, no days off."""
    defs = (grad("sky", [(0, "#8ac8e8", 1), (1, "#e8f0e0", 1)]) + grad("s1", [(0, "#a8d8f0", 1), (1, "#ffe0ec", 1)]) + grad("s2", [(0, "#4aa8e8", 1), (1, "#d8f4c8", 1)]) + grad("s3", [(0, "#c87a4a", 1), (1, "#ffe0a0", 1)]) + grad("s4", [(0, "#3a4a80", 1), (1, "#c8dcf4", 1)]) + grad("bark", [(0, "#8a5a40", 1), (1, "#3a2420", 1)]))
    r = random.Random(8)
    body = "".join(box(i * 160, 0, 161, 200, f"url(#s{i + 1})") for i in range(4))
    body += circle(236, 34, 18, "#fff4a8") + moon(590, 34, 15, "#c0ccec", "#f4f8ff") + cloud(60, 34, .5, "#ffffff", .9) + "".join(bird(x, y, .4, "#6a3a28", 0) for x, y in [(410, 26), (430, 36), (450, 24)])
    for i, (a, b) in enumerate([("#a8d880", "#7ab860"), ("#6ac04a", "#3a8a3c"), ("#d8964a", "#a8602c"), ("#f4f8ff", "#b8cce8")]):
        x = i * 160
        body += path(f"M{x} 200V{168 - (i % 2) * 4}Q{x + 80} {152 + (i % 2) * 10} {x + 161} {164 + (i % 2) * 4}V200Z", a) + path(f"M{x} 200V186Q{x + 80} 176 {x + 161} 186V200Z", b)
    # The tree stands across all four.
    limbs = [("M320 170Q312 120 320 86", 26), ("M318 120Q280 84 214 78Q160 74 112 88", 13), ("M322 118Q360 84 428 78Q480 72 534 86", 13), ("M318 98Q300 60 262 40", 9), ("M322 98Q340 58 384 38", 9), ("M212 78Q186 56 150 48", 7), ("M430 78Q456 54 492 46", 7), ("M320 88Q322 58 318 34", 9)]
    body += path("M288 178Q306 164 308 140H334Q336 164 354 178Q320 170 288 178Z", "url(#bark)") + "".join(line(d, "#5a3a2c", w) for d, w in limbs) + line("M316 160Q310 124 318 94", "#a87a58", 3, opacity=0.7)
    tips = [(112, 88), (150, 48), (180, 64), (214, 78), (240, 58), (262, 40), (290, 60), (318, 32), (350, 58), (384, 38), (406, 62), (430, 78), (456, 56), (492, 46), (510, 70), (534, 86), (140, 80), (200, 46), (470, 84)]
    for x, y in tips:
        kind = min(3, int(x // 160))
        for _ in range(26 if kind < 3 else 9):
            a, d = r.uniform(0, math.tau), r.uniform(0, 1) ** .5 * 30
            px, py = x + math.cos(a) * d, y + math.sin(a) * d * .72
            k = min(3, max(0, int(px // 160)))
            if k == 0:
                body += circle(px, py, r.uniform(3.5, 6), r.choice(["#ffb8d4", "#ffd8e8", "#ff9ac0", "#ffffff"]))
            elif k == 1:
                body += circle(px, py, r.uniform(5, 8), r.choice(["#3a9a48", "#5ab858", "#2a7a40"]))
            elif k == 2:
                body += leaf(px - 5, py, r.uniform(9, 14), r.uniform(0, 360), r.choice(["#e0562c", "#f0a03c", "#c83a2c", "#ffc85a"]), fat=.5)
            else:
                body += circle(px, py - 2, r.uniform(2.5, 4.5), r.choice(["#ffffff", "#dcecff"]))
        if kind == 1:
            body += "".join(circle(x + a, y + b, 5, "#f0603c") + circle(x + a - 1.5, y + b - 1.5, 1.4, "#ffd8c0") for a, b in [(-12, 6), (10, 10), (2, -8)])
    body += dots(14, 16, ["#ff9ac0", "#ffd8e8"], (10, 100, 156, 186), (2, 2.6, 3)) + "".join(leaf(r.uniform(326, 474), r.uniform(100, 188), 10, r.uniform(0, 360), r.choice(["#e0562c", "#f0a03c", "#c83a2c"]), fat=.5) for _ in range(20)) + dots(15, 50, ["#ffffff"], (484, 6, 636, 180), (1.2, 1.8, 2.6))
    # Her tools, one for each.
    body += "".join(path(f"M{x} 176v-9m0 0q-5 -5 0 -10q5 5 0 10", "#ff7ab0", stroke="#3a8a3c", stroke_width=1.6) for x in (34, 58, 96, 128)) + group(path("M-13 -14H11L9 8H-11Z", "#4a8ac8") + path("M10 -8L28 -18L30 -14L12 0Z", "#4a8ac8") + path("M-13 -10Q-26 -4 -11 4", "none", stroke="#4a8ac8", stroke_width=3), 210, 178) + group(line("M0 0L26 -44", "#a87a4a", 3.4) + line("M-9 -4L9 6M-9 -4L-12 6M-3 0L-6 10M3 3L0 13M9 6L6 16", "#6a6a74", 2.2), 452, 176) + group(line("M0 0L-20 -46", "#a87a4a", 3.4) + path("M-9 -2L9 -10L16 8L-2 16Z", "#c83a3c"), 548, 176)
    save("bloom_four_seasons", defs, body)


def monolith_city_that_walks():
    """Room To Let: a very good view, and it changes."""
    defs = (grad("sky", [(0, "#141238", 1), (0.6, "#4a2a6a", 1), (1, "#f0886a", 1)]) + glow("sun", "#ffb880", 0.9) + grad("b1", [(0, "#3a4a7a", 1), (1, "#1a1e40", 1)]) + grad("b2", [(0, "#6a4a7a", 1), (1, "#2a1a3e", 1)]) + grad("brick", [(0, "#d87a58", 1), (1, "#8a3a34", 1)]) + grad("street", [(0, "#2c2a4a", 1), (1, "#0c0c1c", 1)]) + grad("lamp", [(0, "#fff0b0", 0.7), (1, "#fff0b0", 0)], 0, 0, 1, 0))
    r = random.Random(19)
    body = stars(67, 60) + circle(320, 160, 260, "url(#sun)")
    x = -10
    while x < 650:
        w, h = r.uniform(22, 40), r.uniform(30, 84)
        body += box(x, 172 - h, w, h, "#2e2454")
        x += w - 2
    # The city's two legs, stepping over the old street.
    def tower(x, y, w, h, fill, seed, cols, roof=0):
        q = random.Random(seed)
        out = box(x, y, w, h, fill) + (path(f"M{x} {y}L{x + w / 2} {y - roof}L{x + w} {y}Z", fill) + line(f"M{x + w / 2} {y - roof}V{y - roof - 14}", "#8a9ad0", 1.6) + circle(x + w / 2, y - roof - 15, 2, "#ff6a5a") if roof else box(x - 2, y - 3, w + 4, 4, "#7a88b8"))
        step = w / cols
        for j in range(int(h // 10)):
            for i in range(cols):
                out += box(x + i * step + step * .26, y + 5 + j * 10, step * .5, 5.4, q.choice(["#ffe08a", "#ffc86a", "#fff4c8", "#2a2c58", "#2a2c58"]), .6)
        return out
    legs = group(tower(-20, 0, 40, 64, "url(#b1)", 1, 4) + path("M-26 62H32L42 78H-28Z", "#4a5a90"), 268, 104, 7) + group(tower(-20, 0, 40, 60, "url(#b2)", 2, 4) + path("M-28 58H26L40 76H-28Z", "#7a5a90"), 376, 104, -9)
    body += legs + tower(238, 62, 168, 48, "url(#b1)", 3, 15) + tower(232, 26, 30, 40, "url(#b2)", 4, 3) + tower(264, 6, 30, 58, "url(#b1)", 5, 3) + tower(350, 0, 32, 64, "url(#b2)", 6, 3) + tower(384, 30, 28, 36, "url(#b1)", 7, 3) + tower(298, 22, 46, 42, "url(#b2)", 8, 5, 12)
    body += path("M212 74Q322 92 430 72", "none", stroke="#a8b4e0", stroke_width=3) + "".join(box(x, y, 17, 7, "#f05a4c", 2) + "".join(box(x + 2 + i * 5, y + 1.6, 3, 2.6, "#fff4c8") for i in range(3)) for x, y in [(268, 74), (287, 76), (306, 77)])
    body += path("M198 60Q210 56 236 66V74Q208 74 198 66Z M442 58Q430 54 406 64V72Q434 72 442 64Z", "#7a88b8")
    # Where he started: one brick house, one bedroom.
    body += path("M0 200V176H640V200Z", "url(#street)") + "".join(box(x, 187, 24, 3, "#ffd87a", 1) for x in range(10, 640, 50)) + house(120, 178, 48, 32, "url(#brick)", "#5a2a3a") + house(180, 178, 34, 26, "#c8a078", "#5a3a5a") + house(486, 178, 34, 26, "#b87a6a", "#4a3a6a") + house(542, 178, 44, 32, "#c8a078", "#5a2a3a")
    body += group(line("M0 0V-34", "#c8b8a0", 3) + box(-20, -40, 40, 18, "#fffaf0", 2, stroke="#8a5a3a", stroke_width=2) + path("M-13 -28V-33L-8 -37L-3 -33V-28Z", "#d84a3c") + line("M3 -34H14M3 -29H11", "#4a4a6a", 2), 74, 180) + "".join(line(f"M{x} 178V146", "#1a1a34", 3) + circle(x, 144, 4, "#fff4c0") for x in (24, 222, 440, 604))
    save("monolith_city_that_walks", defs, body)


def summit_top_of_the_world():
    """Because It Was There: the top climbed down to say hello."""
    defs = (grad("sky", [(0, "#1c3a7a", 1), (0.55, "#6aa8dc", 1), (1, "#ffe0c0", 1)]) + glow("sun", "#fff4d8", 1.0) + grad("rock", [(0, "#8aa0c8", 1), (1, "#3a4a7a", 1)]) + grad("snow", [(0, "#ffffff", 1), (1, "#c8dcf8", 1)]) + grad("mist", [(0, "#ffffff", 0.95), (1, "#dcecff", 0.7)]))
    body = circle(320, 40, 230, "url(#sun)") + "".join(peak(x, 200, w, h, "#7a9ad0", "#5a78b4", "#eaf4ff") for x, w, h in [(60, 90, 110), (170, 80, 86), (470, 80, 92), (586, 96, 118)])
    # The great peak, with a kind old face in its snow.
    body += path("M150 210L214 128L236 132L262 78L280 82L320 8L356 66L374 62L404 122L424 118L492 210Z", "url(#rock)") + path("M320 8L356 66L374 62L404 122L424 118L492 210H400L372 150L350 120L336 70Z", "#4a5e94")
    body += path("M320 8L354 64L344 78L354 92Q372 96 372 112Q374 150 350 172L340 160L332 184L320 166L308 186L298 162L288 172Q266 150 268 112Q268 96 284 92L294 78L284 72Z", "url(#snow)")
    body += path("M276 92Q290 82 308 92M332 92Q350 82 364 92", "none", stroke="#ffffff", stroke_width=7, stroke_linecap="round") + path("M276 95Q290 87 308 96M332 96Q350 87 364 95", "none", stroke="#8aa8d8", stroke_width=2, stroke_linecap="round") + path("M284 104q8 7 16 0M340 104q8 7 16 0", "none", stroke="#2a3a6a", stroke_width=3, stroke_linecap="round") + path("M320 96L311 122Q320 128 329 122Z", "#b0c8ec") + path("M302 136Q320 146 338 136", "none", stroke="#5a78b4", stroke_width=3, stroke_linecap="round")
    body += "".join(path(f"M{x} {y}Q{x + 40} {y - 14} {x + 92} {y - 4}Q{x + 44} {y - 2} {x + 2} {y + 6}Z", "#ffffff", opacity=0.8) for x, y in [(326, 12), (358, 64)])
    # One flag, planted with permission, and the rope that got them there.
    body += group(line("M0 0V-22", "#5a3a28", 2) + path("M0 -22L20 -16L0 -9Z", "#e8483c"), 319, 30) + line("M176 178L200 150L226 140L248 112L264 92", "#ffb040", 1.8, stroke_dasharray="4 3")
    body += "".join(group(circle(0, -9, 3.6, c) + path("M-4 -5H4L3 5H-3Z", c) + line("M-2 5L-3 11M2 5L4 11M3 -3L9 -7", "#2a3050", 1.8) + box(-7, -5, 3.4, 8, "#2a3050", 1), x, y, 0, 1.0) for x, y, c in [(200, 142, "#e8483c"), (226, 130, "#ffb040"), (178, 170, "#3aa88a")])
    for x, y, k, o in [(120, 170, 1.0, .95), (230, 186, 1.0, 1), (420, 184, 1.1, 1), (530, 168, 1.0, .95), (320, 194, 1.2, 1), (30, 190, 1.1, 1), (620, 190, 1.1, 1)]:
        body += cloud(x, y, k, "url(#mist)", o)
    save("summit_top_of_the_world", defs, body + "".join(bird(x, y, k, "#2a3a6a") for x, y, k in [(430, 50, .5), (456, 40, .4), (200, 46, .4)]) + flakes(16, 30))


BANNERS = (accretor_world_builder, ballast_sleeping_giant, astronaut_moon_landing, bivouac_last_campfire, kite_sky_whale, rover_best_friend,
           comet_wish, beepis_night_express_mail, lumen_guardian_angel, bloom_four_seasons, monolith_city_that_walks, summit_top_of_the_world)
