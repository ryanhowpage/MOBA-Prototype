"""Flagship banners: the sea, its harbors and far shores. The rules at the top of build.py and skins.py hold."""
import math
import random

from build import glow, grad, save, stars
from scenery import *
from skins import ball, box, circle, cloud, group, line, oval, path, poly, ridge, spark, star

GOLD = [(0, "#fff0a8", 1), (0.5, "#e0a83c", 1), (1, "#8a5a1c", 1)]
SHAFT = grad("shaft", [(0, "#c8fff0", 0.35), (1, "#c8fff0", 0)])


def links(points, size, color, dark):
    """A heavy chain along `points`: links seen flat and edge on by turns."""
    out, n = "", 0
    for (a, b), (c, d) in zip(points, points[1:]):
        long, turn = math.hypot(c - a, d - b), math.degrees(math.atan2(d - b, c - a))
        steps = max(1, round(long / (size * 1.5)))
        for i in range(steps):
            t = (i + 0.5) / steps
            one = oval(0, 0, size, size * .62, "none", stroke=dark, stroke_width=size * .56) + oval(0, 0, size, size * .62, "none", stroke=color, stroke_width=size * .36) if n % 2 == 0 else box(-size, -size * .22, size * 2, size * .44, color, size * .2, stroke=dark, stroke_width=size * .1)
            out += group(one, a + (c - a) * t, b + (d - b) * t, turn)
            n += 1
    return out


def arc_points(x0, y0, x1, y1, sag, n=9):
    return [(x0 + (x1 - x0) * i / n, y0 + (y1 - y0) * i / n + math.sin(math.pi * i / n) * sag) for i in range(n + 1)]


def galleon(sail, hull, trim, k=1.0, torn=False):
    """A three-masted ship heading right, its waterline at the origin."""
    out = path("M-74 -22L-82 -44H-48L-44 -28H46L52 -36H80L62 0Q0 10 -62 0Z", hull) + line("M-46 -26H48M-78 -36H-50", trim, 2) + "".join(box(x, -18, 7, 6, trim, 1) for x in range(-50, 50, 16)) + line("M70 -34L108 -54", hull, 3.4)
    for x, h, w in [(-44, 84, 20), (0, 108, 27), (38, 88, 21)]:
        out += line(f"M{x} -28V{-28 - h}", hull, 3)
        for j, (a, b) in enumerate([(.12, 1.0), (.5, .74)]):
            y0, y1, s = -28 - h * (a + .36), -30 - h * a, w * b
            low = f"L{x + s * .5:.0f} {y1 - 8:.0f}L{x + s * .2:.0f} {y1 + 2:.0f}L{x - s * .3:.0f} {y1 - 9:.0f}L{x - s} {y1:.0f}" if torn else f"Q{x} {y1 - 9:.0f} {x - s} {y1:.0f}"
            out += path(f"M{x - s * .84:.0f} {y0:.0f}H{x + s * .84:.0f}Q{x + s * 1.4:.0f} {(y0 + y1) / 2:.0f} {x + s:.0f} {y1:.0f}{low}Q{x - s * .5:.0f} {(y0 + y1) / 2:.0f} {x - s * .84:.0f} {y0:.0f}Z", sail)
        out += path(f"M{x} {-28 - h}l-18 4l18 5z", trim)
    return group(out + path("M104 -52L44 -100L44 -44Z", sail), k=k)


def salvor_davys_locker():
    """Finders Keepers: the owner is still in the chest."""
    defs = (grad("sky", [(0, "#0e4a5a", 1), (1, "#04141e", 1)]) + SHAFT + glow("ghost", "#7affd8", 1.0) + grad("wood", [(0, "#8a5a3a", 1), (1, "#3a2018", 1)]) + grad("gold", GOLD) + grad("spirit", [(0, "#d8fff0", 0.95), (1, "#5ae8c0", 0)]) + grad("sand", [(0, "#4a7a78", 1), (1, "#0e2a32", 1)]))
    r = random.Random(41)
    body = shafts()
    # The bow of the ship it all came from.
    body += path("M640 0H470Q486 60 440 118L400 164Q500 190 640 180Z", "#1c2c30") + "".join(path(f"M640 {y}Q560 {y + 26} {470 - i * 14} {y + 18 + i * 6}", "none", stroke="#0c1a1e", stroke_width=3) for i, y in enumerate(range(8, 150, 26))) + "".join(circle(x, y, 13, "#0a161a") + circle(x, y, 13, "none", stroke="#8a7a4a", stroke_width=4) for x, y in [(516, 58), (572, 72), (624, 84)]) + links(arc_points(508, 30, 470, 172, 20, 6), 6, "#4a6a68", "#0c1a1e")
    body += path("M0 200V172Q120 150 260 166Q420 156 640 178V200Z", "url(#sand)") + circle(306, 96, 190, "url(#ghost)", opacity=0.75)
    # The chest, and who is in it.
    body += path("M284 128Q262 96 278 66Q262 40 296 28Q330 16 350 40Q372 60 350 82Q356 108 332 130Z", "url(#spirit)") + "".join(oval(x, 54, 5.5, 8, "#0c4a48") + circle(x + 1, 51, 1.8, "#ffffff") for x in (304, 328)) + path("M306 74Q316 84 328 72Q326 90 314 90Q306 86 306 74Z", "#0c4a48") + path("M272 70Q246 60 244 40M356 72Q384 66 390 44", "none", stroke="#a0ffe0", stroke_width=9, stroke_linecap="round", opacity=0.8) + "".join(circle(x, y, 5, "#d0fff0", opacity=.9) for x, y in [(244, 38), (390, 42)])
    body += path("M246 124L232 84Q300 58 392 84L378 124Z", "#2a1812") + path("M232 84Q300 58 392 84L388 96Q300 70 236 96Z", "url(#wood)") + path("M262 122Q316 98 364 122L360 128H264Z", "url(#gold)") + "".join(oval(r.uniform(256, 368), r.uniform(114, 126), 7, 3.4, "url(#gold)", stroke="#8a5a1c", stroke_width=0.8) for _ in range(26))
    body += box(240, 124, 144, 52, "url(#wood)", 3) + "".join(line(f"M242 {y}H382", "#2a1812", 1.8) for y in (140, 157)) + "".join(box(x, 122, 11, 55, "url(#gold)", 1) + "".join(circle(x + 5.5, y, 1.8, "#5a3a14") for y in (130, 148, 168)) for x in (250, 363)) + box(298, 126, 28, 26, "url(#gold)", 4) + circle(312, 136, 4, "#2a1812") + path("M310 137h4l2 9h-8z", "#2a1812")
    body += "".join(oval(r.uniform(180, 450), r.uniform(172, 194), 7, 3, "url(#gold)", stroke="#8a5a1c", stroke_width=0.8) for _ in range(28)) + "".join(line(f"M{x} 182Q{x + s} {182 - h * .5:.0f} {x - s * .4:.0f} {182 - h}", c, 4) for x, h, s, c in [(40, 70, 12, "#2a8a6a"), (58, 90, -10, "#1e6a58"), (76, 58, 9, "#2a8a6a"), (136, 44, -8, "#1e6a58"), (598, 46, 8, "#2a8a6a")])
    body += group(circle(0, 0, 20, "#c88a3c") + circle(0, 0, 13, "#123a44", stroke="#ffd88a", stroke_width=3) + line("M-13 0H13M0 -13V13", "#ffd88a", 2) + box(-17, 16, 34, 8, "#8a5a2c", 2) + path("M-22 -4h-6v10h6zM22 -4h6v10h-6z", "#8a5a2c"), 142, 166, -14)
    save("salvor_davys_locker", defs, body + "".join(fish(*f) for f in [(110, 52, .7, "#5ac8c0"), (146, 66, .5, "#5ac8c0"), (430, 34, .6, "#5ac8c0", 0, -1)]) + bubbles(3, 46))


def sharkbite_deep_king():
    """Uneasy Lies The Head: the crown is made of ships that argued."""
    defs = (grad("sky", [(0, "#1a5a88", 1), (0.6, "#0c2a50", 1), (1, "#040c20", 1)]) + SHAFT + grad("hide", [(0, "#6a90a8", 1), (1, "#1c3450", 1)]) + grad("maw", [(0, "#5a1420", 1), (1, "#16040c", 1)]) + grad("wood", [(0, "#c8925a", 1), (1, "#5a3420", 1)]) + grad("gold", GOLD) + glow("eye", "#ffd04a", 1.0) + glow("lit", "#4ab0e0", 0.7))
    body = shafts(opacity=0.8) + circle(320, 90, 230, "url(#lit)")
    body += "".join(group(path("M-46 0Q-20 -16 16 -8L24 -22L30 -6Q44 -2 50 0L64 -12L60 0L64 12L50 4Q10 14 -46 0Z", "#0e2c4c"), x, y, 0, f"{k * f} {k}") for x, y, k, f in [(86, 60, .9, -1), (40, 118, .7, -1), (552, 52, .9, 1), (604, 112, .7, 1), (150, 28, .5, -1), (498, 24, .5, 1)])
    # He fills the frame: brow, eyes, and the reason they keep their distance.
    body += path("M96 200Q126 128 190 100Q240 58 320 56Q400 58 450 100Q514 128 544 200Z", "url(#hide)") + path("M150 200Q190 136 320 134Q450 136 490 200Z", "url(#maw)")
    n = 15
    for i in range(n):
        t = (i + .5) / n
        x = 160 + 320 * t
        y = 200 - math.sin(math.pi * (0.06 + t * .88)) ** .7 * 66
        body += path(f"M{x - 11:.0f} {y - 1:.0f}L{x + (320 - x) * .05:.0f} {y + 27:.0f}L{x + 11:.0f} {y - 1:.0f}Z", "#fffaf0", stroke="#a8b0b8", stroke_width=0.8)
    body += "".join(path(f"M{x - 10} 204L{x} 180L{x + 10} 204Z", "#e8e0d0") for x in range(216, 440, 23))
    body += "".join(circle(x, 112, 26, "url(#eye)") + oval(x, 112, 11, 9, "#ffd860") + oval(x, 112, 3, 8, "#140c10") for x in (222, 418)) + line("M196 96L246 104M444 96L394 104", "#14283e", 7) + "".join(oval(x, 92, 5, 3, "#0c1a2c") for x in (300, 340)) + line("M356 74L384 112M366 72L380 90M250 82L262 96", "#a8c4d4", 2.6) + "".join(line(f"M{x} {168 + i * 3}Q{x + s * 6} 184 {x} 200", "#0e2238", 3) for s, x0 in ((-1, 132), (1, 508)) for i in range(3) for x in [x0 + s * i * 12])
    # The crown.
    def wreck(w, h, t):
        return path(f"M{-w} 0L{-w * .8:.0f} {-h * .2:.0f}L{-w * .5:.0f} {-h * .3:.0f}L0 {-h}L{w * .5:.0f} {-h * .3:.0f}L{w * .8:.0f} {-h * .2:.0f}L{w} 0Z", "url(#wood)", stroke="#3a2014", stroke_width=1.4) + "".join(line(f"M{-w * a:.0f} {-h * b:.0f}L0 {-h * (b + .16):.2f}L{w * a:.0f} {-h * b:.0f}", "#3a2014", 1.4) for a, b in [(.6, .1), (.45, .3), (.26, .52)])
    body += "".join(group(wreck(w, h, 0), x, y, t) for x, y, w, h, t in [(232, 72, 17, 44, -26), (274, 58, 19, 52, -12), (366, 58, 19, 52, 12), (408, 72, 17, 44, 26), (320, 54, 23, 54, 0)])
    body += path("M212 78Q320 26 428 78L424 92Q320 42 216 92Z", "url(#gold)") + "".join(circle(x, y, 4, c) for x, y, c in [(244, 72, "#d83a48"), (282, 60, "#3ad0a8"), (320, 57, "#d83a48"), (358, 60, "#3ad0a8"), (396, 72, "#d83a48")]) + line("M274 6V-6M366 6V-4", "#5a3420", 2.4) + path("M274 -2l18 5l-18 6z", "#d8e8f0") + group(path(star(8, 10, 7), "none", stroke="url(#gold)", stroke_width=2.4), 424, 42)
    save("sharkbite_deep_king", defs, body + bubbles(6, 40, (20, 4, 620, 120)))


def keel_ghost_fleet():
    """All Hands: nine hundred, and every one of them answered."""
    defs = (grad("sky", [(0, "#0c1c26", 1), (0.6, "#1e4a4a", 1), (1, "#6ab890", 1)]) + ball("moon", "#ffffff", "#d8f8e0", "#88b8a0") + glow("halo", "#c0ffd8", 0.9) + grad("sail", [(0, "#e8fff0", 0.95), (1, "#8ae0b8", 0.5)]) + grad("far", [(0, "#b0f0d0", 0.6), (1, "#5ab090", 0.25)]) + grad("mist", [(0, "#c8ffe0", 0.0), (0.5, "#c8ffe0", 0.55), (1, "#c8ffe0", 0.1)]) + grad("sea", [(0, "#2a6a62", 1), (1, "#081c22", 1)]) + glow("lamp", "#ffe08a"))
    body = stars(71, 60, "#d8ffe8") + circle(320, 70, 220, "url(#halo)") + moon(320, 66, 54, "#a8d0b8")
    body += path("M0 200V136H640V200Z", "url(#sea)")
    body += "".join(group(galleon("url(#far)", "#2a5a58", "#8ad0b0", k, True), x, y, 0, f"{f} 1") for x, y, k, f in [(60, 142, .42, 1), (150, 146, .56, 1), (494, 146, .56, -1), (586, 142, .42, -1)])
    body += group(galleon("url(#sail)", "#123032", "#7affc0", 1.12, True), 314, 160)
    body += "".join(circle(x, y, 18, "url(#lamp)") + circle(x, y, 2.6, "#fff4c0") for x, y in [(226, 106), (404, 114), (314, 14)])
    body += path("M0 150Q160 134 320 152Q480 170 640 146V178Q480 196 320 180Q160 164 0 182Z", "url(#mist)") + "".join(waves(y, "#8affc8", l, h, 1.6, s, opacity=o) for y, l, h, s, o in [(166, 46, 5, 0, .5), (180, 60, 7, 14, .4), (193, 80, 8, 30, .35)])
    # Hands, out of the water. They are only waving.
    hand = path("M-6 20V4Q-10 -2 -11 -10Q-9 -13 -7 -9L-5 -3V-18Q-3 -21 -1 -18V-5V-21Q1.500 -24 3 -21V-5V-18Q5 -21 7 -18V-2Q11 -10 13 -7Q12 2 7 8V20Z", "#b0ffd8", opacity=0.85)
    body += "".join(group(hand, x, y, t, k) for x, y, t, k in [(70, 180, -12, .9), (118, 190, 8, 1.1), (182, 184, -6, .8), (230, 194, 10, 1.0), (412, 194, -10, 1.0), (460, 184, 8, .8), (524, 190, -8, 1.1), (572, 180, 12, .9)])
    save("keel_ghost_fleet", defs, body)


def ferrite_iron_tide():
    """Low Tide: a plinth, two shoes, and a very long drag mark."""
    defs = (grad("sky", [(0, "#4a5a78", 1), (0.6, "#c8a090", 1), (1, "#f0d0a8", 1)]) + grad("iron", [(0, "#5a5e70", 1), (1, "#0c0c14", 1)]) + grad("mud", [(0, "#8a7468", 1), (1, "#3a2e34", 1)]) + grad("stone", [(0, "#d8d0c4", 1), (1, "#7a7478", 1)], 0, 0, 1, 1) + grad("rust", [(0, "#e08a4c", 1), (1, "#7a3420", 1)]) + glow("sun", "#fff0c8", 0.9))
    r = random.Random(77)
    body = circle(480, 80, 170, "url(#sun)") + circle(480, 84, 19, "#fff4d8") + "".join(box(x, 118 - h, w, h + 8, "#6a5a70") + path(f"M{x - 3} {118 - h}L{x + w / 2} {106 - h}L{x + w + 3} {118 - h}Z", "#54465e") for x, w, h in [(8, 30, 26), (40, 24, 40), (66, 34, 22), (104, 22, 32), (560, 28, 30), (590, 34, 44), (536, 22, 20)]) + box(0, 122, 640, 12, "#4a3e4e") + "".join(box(x, 130, 6, 40, "#3a3040") for x in range(6, 200, 34)) + "".join(box(x, 130, 6, 34, "#3a3040") for x in range(480, 640, 34))
    body += path("M0 200V158Q160 146 320 154Q480 146 640 160V200Z", "url(#mud)") + "".join(oval(x, y, w, 3, "#e8c8b0", opacity=0.5) for x, y, w in [(60, 176, 40), (190, 190, 50), (540, 184, 60), (430, 194, 34)])
    # A wave of filings, standing up on its own, trident first.
    body += path("M330 196Q360 150 410 140Q470 130 500 92Q520 56 486 40Q452 30 444 58Q462 52 468 66Q470 86 436 92Q380 98 352 136Q330 164 300 196Z", "url(#iron)")
    pts = [(330, 180), (344, 152), (362, 130), (388, 112), (418, 98), (444, 90), (414, 150), (446, 138), (474, 124), (496, 100), (508, 74), (500, 48), (478, 38), (456, 42), (380, 158), (356, 180)]
    for x, y in pts:
        for _ in range(4):
            a = math.atan2(y - 110, x - 430) + r.uniform(-.7, .7)
            d = r.uniform(12, 26)
            body += path(poly([(x - math.sin(a) * 4, y + math.cos(a) * 4), (x + math.cos(a) * d, y + math.sin(a) * d), (x + math.sin(a) * 4, y - math.cos(a) * 4)]), r.choice(["#1c1c28", "#2e303e", "#3c4052"]))
    body += group(line("M0 60V-46", "#2a2c3a", 5) + path("M-22 -72V-50Q-22 -38 0 -38Q22 -38 22 -50V-72L15 -60V-51Q13 -46 4 -46V-68L0 -84L-4 -68V-46Q-13 -46 -15 -51V-60Z", "#3c4052", stroke="#9aa4c0", stroke_width=1.2), 398, 88, -14)
    # The plinth: rust, and two feet.
    body += path("M204 182L210 170H314L320 182Z", "url(#stone)") + box(218, 108, 88, 62, "url(#stone)") + path("M210 108L216 98H308L314 108Z", "#e8e0d4") + box(238, 124, 48, 24, "url(#rust)", 2) + "".join(line(f"M244 {y}H{x}", "#ffe0b8", 2) for y, x in [(131, 280), (137, 272), (143, 276)])
    body += path("M236 98V84Q238 76 246 78L256 90Q262 92 262 98Z M270 98V84Q272 76 280 78L290 90Q296 92 296 98Z", "url(#rust)") + "".join(line(f"M{x} 102Q{x + 2} {104 + h * .5} {x - 1} {104 + h}", "#b8603c", 2.4, opacity=0.7) for x, h in [(228, 40), (246, 14), (292, 34), (300, 50)]) + path("M300 178Q340 172 344 196L330 200Q318 184 296 186Z", "#4a3a3c")
    body += group(path("M-40 0L-46 -16H40L30 0Q0 6 -40 0Z", "#a84a3c") + box(-20, -28, 22, 12, "#f0e4d0") + line("M8 -16V-44", "#4a3438", 2.4) + line("M-46 -12H40", "#f0e4d0", 2), 118, 176, -14) + "".join(bird(x, y, .5, "#f8f4f0", t) for x, y, t in [(260, 50, -8), (292, 36, 6), (220, 30, 0), (566, 60, 8)])
    save("ferrite_iron_tide", defs, body)


def hawser_world_anchor():
    """Fifty Fathoms: let go and the stars drift."""
    defs = (grad("sky", [(0, "#0a0e30", 1), (0.5, "#182a5e", 1), (1, "#0c4a6a", 1)]) + glow("lit", "#6ab8ff", 1.0) + grad("star", [(0, "#ffffff", 1), (0.5, "#8ad0ff", 1), (1, "#2a5ad0", 1)]) + grad("iron", [(0, "#c8d8f0", 1), (1, "#4a5a8a", 1)]) + grad("sea", [(0, "#2a8ab0", 1), (1, "#04142c", 1)]) + grad("floor", [(0, "#2a5a7a", 1), (1, "#081828", 1)]))
    body = stars(73, 170)
    # The sky, tied down: constellations hang from the chains.
    knots = [(46, 26), (110, 52), (178, 22), (238, 44), (402, 44), (462, 22), (530, 52), (594, 26)]
    body += line("M" + "L".join(f"{x} {y}" for x, y in knots[:4]) + "M" + "L".join(f"{x} {y}" for x, y in knots[4:]), "#a8d4ff", 1.2, opacity=0.6) + circle(320, 116, 190, "url(#lit)", opacity=0.8)
    for x, y in knots:
        s = 1 if x > 320 else -1
        body += links(arc_points(x, y, 320 + s * 16, 30, 26 + abs(x - 320) * .06, 8), 4.4, "#8ab0e0", "#1c2c5a") + spark(x, y, 11, "#ffffff")
    body += path("M0 200V128Q160 116 320 126Q480 136 640 122V200Z", "url(#sea)", opacity=0.72) + waves(128, "#bfeaff", 60, 6, 2, opacity=0.7) + waves(140, "#7ac8e8", 80, 6, 1.4, 20, opacity=0.4) + path("M0 200V188Q160 178 320 184Q480 178 640 190V200Z", "url(#floor)")
    anchor = path("M-5 -58H5V54Q42 48 52 14L38 22L58 -14L74 20L64 16Q56 72 0 84Q-56 72 -64 16L-74 20L-58 -14L-38 22L-52 14Q-42 48 -5 54Z", "url(#star)", stroke="#e8f8ff", stroke_width=2) + box(-32, -42, 64, 9, "url(#star)", 4, stroke="#e8f8ff", stroke_width=1.6) + circle(0, -70, 12, "none", stroke="#e8f8ff", stroke_width=9) + circle(0, -70, 12, "none", stroke="#6ab8ff", stroke_width=5)
    body += group(anchor, 320, 108, 0, 1.08) + "".join(spark(x, y, s) for x, y, s in [(320, 70, 9), (262, 128, 8), (378, 128, 8), (320, 178, 10), (300, 100, 5), (338, 140, 5)])
    body += "".join(fish(*f) for f in [(120, 160, .8, "#6ac8e0"), (152, 172, .6, "#6ac8e0"), (500, 164, .8, "#6ac8e0", 0, -1), (540, 152, .5, "#6ac8e0", 0, -1)])
    save("hawser_world_anchor", defs, body + bubbles(8, 26, (180, 136, 470, 190)))


def photon_last_light():
    """Two Hundred Years Lit: nobody has missed the harbor yet."""
    defs = (grad("sky", [(0, "#0c1230", 1), (0.6, "#2a3a68", 1), (1, "#6a6a90", 1)]) + grad("beam", [(0, "#fff4c0", 0), (1, "#fff4c0", 0.85)], 0, 0, 1, 0) + grad("beam2", [(0, "#fff4c0", 0.85), (1, "#fff4c0", 0)], 0, 0, 1, 0) + glow("lit", "#fff4c0", 1.0) + grad("tower", [(0, "#ffffff", 1), (1, "#a8b4d8", 1)], 0, 0, 1, 0) + grad("rock", [(0, "#4a5478", 1), (1, "#10142a", 1)]) + grad("sea", [(0, "#2e4a80", 1), (1, "#0a1028", 1)]) + grad("glass", [(0, "#ffffff", 1), (1, "#ffe08a", 1)]))
    body = stars(74, 100) + path("M306 50L-10 -6V112Z", "url(#beam)") + path("M334 50L650 -6V112Z", "url(#beam2)") + circle(320, 50, 130, "url(#lit)")
    body += path("M0 200V150Q160 142 320 150Q480 142 640 152V200Z", "url(#sea)") + "".join(waves(y, "#fff0c0", l, 5, 1.6, s, opacity=o) for y, l, s, o in [(160, 44, 0, .5), (172, 60, 16, .4), (186, 80, 30, .3)])
    body += path("M210 200L226 178L250 172L266 156H376L392 170L414 176L434 200Z", "url(#rock)")
    # The lamp room, big enough to see what keeps it lit.
    body += path("M294 82H346L362 160H278Z", "url(#tower)") + path("M291 98H349L353 116H287Z M284 132H356L360 150H280Z", "#4a78d8") + path("M312 160V144Q320 134 328 144V160Z", "#2a2a4a") + box(316, 104, 8, 11, "#ffe08a", 3) + box(282, 74, 76, 8, "#5a6690", 2) + "".join(line(f"M{x} 74V64", "#8a98c8", 1.6) for x in range(284, 360, 9)) + line("M282 64H358", "#8a98c8", 2)
    body += box(296, 28, 48, 46, "url(#glass)", 2) + "".join(line(f"M{x} 28V74", "#4a5688", 2) for x in (296, 312, 328, 344)) + path("M288 28Q292 6 320 2Q348 6 352 28Z", "#3a4478") + line("M320 2V-8", "#3a4478", 3) + circle(320, 50, 34, "url(#lit)") + "".join(group(oval(0, 0, 13 - i * 4, 18 - i * 5, "none", stroke="#ffb040", stroke_width=1.6), 320, 51) for i in range(3)) + circle(320, 51, 4.5, "#ffffff")
    # Ships she has seen home, one for every so many years.
    sail = path("M0 0V-26L16 -4Z M-2 -2V-20L-13 -4Z", "#fff4d8") + path("M-18 0H20L13 8H-12Z", "#5a3a3a")
    body += "".join(group(sail, x, y, t, f"{k * f} {k}") for x, y, t, k, f in [(70, 164, -4, .8, 1), (136, 176, 3, 1.0, 1), (186, 160, -2, .55, 1), (468, 160, 2, .55, -1), (512, 178, -3, 1.0, -1), (578, 164, 4, .8, -1)])
    body += group(path("M-8 -3H8V14H-8Z", "#ffe08a") + box(-10, -6, 20, 4, "#c88a3c", 1) + box(-10, 13, 20, 4, "#c88a3c", 1) + path("M-7 -6Q0 -22 7 -6", "none", stroke="#c88a3c", stroke_width=2) + circle(0, 4, 24, "url(#lit)"), 392, 156)
    save("photon_last_light", defs, body)


def roche_tides_of_time():
    """High Water: the tide came to ask about it."""
    defs = (grad("sky", [(0, "#0a1230", 1), (0.6, "#23346e", 1), (1, "#5a6ab0", 1)]) + ball("moon", "#ffffff", "#dce4f8", "#8a98c8") + glow("halo", "#c8d8ff", 0.9) + grad("wave", [(0, "#6ab8e0", 1), (0.5, "#2a62a8", 1), (1, "#0a1c4a", 1)]) + grad("wave2", [(0, "#3a7ac0", 1), (1, "#0c1e50", 1)]) + grad("foam", [(0, "#ffffff", 1), (1, "#c8e8ff", 1)]))
    r = random.Random(15)
    body = stars(75, 120) + circle(320, 74, 210, "url(#halo)")
    # The moon in three pieces, its crumbs strung out in a ring.
    a = "M320 74L300 20A57 57 0 0 0 264 82Z"
    body += "".join(circle(320 + math.cos(t) * 170 * q, 78 + math.sin(t) * 26 * q, r.choice([1.6, 2.4, 3.6, 5]), r.choice(["#dce4f8", "#a8b4dc", "#ffffff"])) for t, q in [(r.uniform(0, math.tau), r.uniform(.9, 1.1)) for _ in range(120)])
    body += group(path(a, "url(#moon)"), -10, -4, -3) + group(path("M326 74L306 17A57 57 0 0 1 376 62Z", "url(#moon)"), 6, -4, 2) + group(path("M322 82L378 70A57 57 0 0 1 268 92Z", "url(#moon)"), 2, 6) + "".join(oval(x, y, s, s * .8, "#a8b4dc", opacity=0.6) for x, y, s in [(282, 48, 6), (338, 34, 8), (354, 52, 5), (330, 108, 8), (300, 104, 5), (352, 98, 4)])
    # Water climbing both sides to have a look.
    side = path("M0 210V24Q30 -8 78 4Q128 18 134 58Q136 86 110 90Q92 90 92 74Q94 62 106 64Q92 48 78 66Q64 92 92 118Q130 148 210 158L330 176V210Z", "url(#wave)") + path("M0 24Q30 -8 78 4Q128 18 134 58Q136 86 110 90Q92 90 92 74Q94 62 106 64", "none", stroke="url(#foam)", stroke_width=6, stroke_linecap="round") + "".join(path(f"M{8 + i * 13} 200Q{-4 + i * 13} {110 - i * 5} {26 + i * 9} {30 + i * 8}", "none", stroke="#a8e0ff", stroke_width=2.4, opacity=0.5) for i in range(5)) + "".join(circle(x, y, s, "#ffffff") for x, y, s in [(140, 44, 3), (148, 60, 2), (126, 96, 3), (112, 100, 2), (146, 78, 2.4), (156, 36, 1.8)])
    body += side + group(side, 640, 0, 0, "-1 1") + path("M0 200V172Q80 152 160 168T320 166T480 168T640 172V200Z", "url(#wave2)") + waves(176, "#e8f8ff", 54, 9, 2.4, opacity=0.8) + waves(190, "#a8e0ff", 70, 8, 1.8, 20, opacity=0.5)
    body += group(path("M0 -30Q4 -18 0 0", "none", stroke="#e8dcc8", stroke_width=1.6) + path("M-26 0H26L16 12H-16Z", "#8a5a4a") + line("M-26 2H26", "#e8c890", 2) + box(-3, -16, 6, 14, "#ffe08a", 2) + circle(0, -34, 6, "url(#moon)"), 320, 166, 4)
    save("roche_tides_of_time", defs, body)


def vela_solar_clipper():
    """Leaving At Sunrise: she took it with her."""
    defs = (grad("sky", [(0, "#2a2a6a", 1), (0.45, "#c85a7a", 1), (0.8, "#ffb060", 1), (1, "#ffe8a0", 1)]) + glow("sun", "#fff8d0", 1.0) + grad("sail", [(0, "#fff8d8", 1), (0.6, "#ffc850", 1), (1, "#f0883c", 1)]) + grad("sea", [(0, "#ffd890", 1), (0.3, "#d8707a", 1), (1, "#2a2458", 1)]) + grad("band", [(0, "#fff8d0", 0), (0.5, "#fff8d0", 0.9), (1, "#fff8d0", 0)], 0, 0, 1, 0))
    body = stars(76, 60) + circle(320, 146, 280, "url(#sun)") + rays(320, 148, 26, 380, "#fff4c0", 0.16) + path("M262 150A58 58 0 0 1 378 150Z", "#fffbe0")
    body += "".join(path(f"M{x} {y}q{w * .3:.0f} -8 {w * .5:.0f} -2q{w * .3:.0f} -8 {w * .5:.0f} 2z", "#ffd8b0", opacity=0.8) for x, y, w in [(30, 60, 100), (520, 48, 110), (80, 96, 80), (470, 92, 90)])
    body += path("M0 200V150H640V200Z", "url(#sea)") + "".join(box(320 - w / 2, y, w, 2.4, "url(#band)", 1) for y, w in [(153, 420), (159, 300), (166, 380), (174, 260), (183, 340), (192, 220)])
    body += group(galleon("url(#sail)", "#4a1e3a", "#ffd870", 1.2), 314, 164) + "".join(path(f"M{x} {y}Q{x - 24} {y - 9} {x - 44} {y + 2}T{x - 84} {y - 4}", "none", stroke="#f05a5a", stroke_width=2.6, stroke_linecap="round") for x, y in [(314, 0), (262, 30), (360, 24)])
    body += path("M400 172Q440 160 474 176Q436 172 400 182Z", "#fff8e0", opacity=0.9) + path("M230 172Q170 166 110 182Q180 178 236 180Z", "#fff8e0", opacity=0.6)
    # The rowboat, tied up. No hard feelings.
    body += path("M480 200V186H640V200Z", "#3a1e34") + "".join(box(x, 176, 7, 30, "#2a1428") for x in (488, 536, 590)) + box(476, 182, 170, 6, "#6a3a44", 1) + group(path("M-28 0H28L18 11H-20Z", "#a85a4c") + line("M-28 1H28", "#ffd8a0", 1.8) + line("M-6 0V-30", "#5a2c34", 2) + path("M-4 -29L16 -4H-4Z", "#fff0d0"), 430, 188, -3) + line("M458 186Q470 192 488 184", "#e8c890", 1.4)
    save("vela_solar_clipper", defs, body + "".join(bird(x, y, k, "#4a1e3a", t) for x, y, k, t in [(140, 40, .5, -6), (166, 28, .4, 6), (476, 34, .5, 4), (550, 116, .4, 0)]))


def drydock_leviathan_works():
    """Hull Number One: built to carry ships. It had other plans."""
    defs = (grad("sky", [(0, "#e8b080", 1), (0.6, "#f4d8b0", 1), (1, "#c8c0b0", 1)]) + grad("steel", [(0, "#a8c0d0", 1), (0.6, "#5a7890", 1), (1, "#2a4058", 1)]) + grad("belly", [(0, "#e8f0f0", 1), (1, "#90a8b8", 1)]) + grad("water", [(0, "#5ac0c8", 1), (1, "#124a68", 1)]) + grad("dock", [(0, "#8a8078", 1), (1, "#4a4448", 1)]) + glow("spark", "#fff0a0"))
    body = circle(520, 40, 26, "#fff4d8") + "".join(box(x, 130 - h, w, h, "#c89a80", opacity=0.7) for x, w, h in [(0, 50, 40), (54, 30, 62), (90, 60, 34), (500, 60, 36), (566, 28, 66), (600, 50, 44)]) + "".join(path(f"M{x} {y}q-6 -14 4 -22q-8 -12 6 -20", "none", stroke="#fff4e8", stroke_width=8, stroke_linecap="round", opacity=0.6) for x, y in [(68, 66), (580, 62)])
    def crane(x, f):
        return group("".join(line(d, "#c8483c", 4) for d in ("M-12 0L-7 -110M12 0L7 -110M-14 0H14", )) + line("M-12 0L9 -28L-9 -52L8 -78L-7 -104", "#c8483c", 2) + line("M-40 -108H112M0 -132L-40 -108M0 -132L112 -108M0 -132V-108", "#c8483c", 3.4) + box(-48, -112, 18, 16, "#4a3a3c") + box(-8, -110, 16, 14, "#fff0c0", 1, stroke="#8a2c28", stroke_width=2) + line("M96 -108V-66", "#4a3a3c", 1.6) + path("M96 -66q8 4 4 10q-6 5 -9 -2", "none", stroke="#4a3a3c", stroke_width=3), x, 150, 0, f"{f} 1")
    body += crane(120, 1) + crane(520, -1) + path("M0 200V146H124L140 200Z M640 200V146H516L500 200Z", "url(#dock)") + "".join(box(x, 154 + j * 12, 26, 9, "#a89c90", 1, opacity=0.4) for j in range(4) for x in list(range(4, 110, 32)) + list(range(536, 640, 32)))
    body += path("M124 200V170H516V200Z", "url(#water)")
    # A whale of riveted plate, breaching out of her own dry dock.
    whale = path("M-150 74Q-160 20 -104 -14Q-46 -50 30 -40Q96 -30 128 6L160 -30Q150 -54 172 -62Q180 -44 176 -34Q196 -42 210 -28Q196 -12 178 -12Q160 24 134 74Z", "url(#steel)", stroke="#1c3044", stroke_width=2) + path("M-148 40Q-90 62 -20 48Q50 40 90 74H-150Q-154 56 -148 40Z", "url(#belly)")
    whale += "".join(path(d, "none", stroke="#2a4058", stroke_width=1.6) for d in ("M-100 -16Q-84 20 -96 48", "M-54 -34Q-34 10 -44 50", "M-4 -42Q20 4 14 44", "M46 -38Q70 8 70 58", "M90 -24Q110 14 108 70", "M-140 14Q0 -16 126 20")) + "".join(circle(x, y, 1.7, "#dcecf4") for x, y in [(-94, -8), (-88, 8), (-88, 26), (-46, -24), (-40, -6), (-39, 14), (-41, 34), (2, -32), (10, -12), (15, 10), (15, 30), (52, -28), (62, -8), (69, 14), (71, 36), (94, -14), (102, 4), (107, 26)]) + "".join(path(f"M{-140 + i * 16} {52 + i * 1.4:.0f}Q{-110 + i * 16} 66 {-90 + i * 16} 72", "none", stroke="#7a94a4", stroke_width=1.4) for i in range(6))
    whale += circle(-108, 20, 8, "#ffd870", stroke="#1c3044", stroke_width=3) + circle(-109, 20, 3, "#1c3044") + path("M-122 8q14 -8 26 0", "none", stroke="#1c3044", stroke_width=3) + path("M-40 46Q-50 84 -84 96Q-88 70 -72 48Z", "#46627a", stroke="#1c3044", stroke_width=1.6) + box(-24, -30, 34, 13, "#fff4d8", 2, stroke="#1c3044", stroke_width=1.4) + "".join(box(-19 + i * 9, -27, 5, 7, "#c8483c", 1) for i in range(3))
    body += group(whale, 312, 108, -7) + "".join(line(f"M{x} {y}Q{x + a} {y - 40} {x + a * 2} {y - 6}", "#e8ffff", 4, opacity=0.9) for x, y, a in [(160, 176, -12), (176, 174, -18), (470, 172, 12), (452, 172, 18)]) + path("M124 176Q160 160 196 172T270 174T350 172T430 174T516 172V184H124Z", "#d8fcff", opacity=0.75) + waves(188, "#d8fcff", 50, 5, 1.8, x0=140, x1=480, opacity=0.6)
    body += group(path("M212 60Q206 34 190 30M212 60Q214 30 230 24M212 60Q210 38 210 18", "none", stroke="#e8ffff", stroke_width=5, stroke_linecap="round"), 20, 22) + "".join(circle(x, y, 16, "url(#spark)") + spark(x, y, 8, "#fff8d0") for x, y in [(388, 82), (276, 72), (332, 56)])
    body += "".join(group(circle(0, -11, 3.6, "#ffd040") + path("M-4 -8H4L3 0H-3Z", "#3a4a78") + line("M4 -6L9 -13M-4 -6L-9 -13", "#3a4a78", 2), x, 146) for x in (36, 58, 84, 566, 592))
    save("drydock_leviathan_works", defs, body)


def geyser_old_faithful():
    """Right On Time: every ninety-one minutes. Set your watch."""
    defs = (grad("sky", [(0, "#3a88d0", 1), (0.7, "#b0e0f0", 1), (1, "#f4f4e0", 1)]) + grad("jet", [(0, "#ffffff", 1), (1, "#7ad0f0", 1)]) + grad("rock", [(0, "#f0d8b0", 1), (1, "#a87a58", 1)]) + grad("pool", [(0, "#4ae0e0", 1), (1, "#1a78b0", 1)]) + grad("gold", GOLD) + glow("lit", "#ffffff", 0.8))
    body = "".join(cloud(*c) for c in [(70, 40, .7, "#ffffff", .9), (572, 34, .8, "#ffffff", .9)]) + "".join(peak(x, 160, w, h, "#7a9ac0", "#5e7eaa", "#f4faff") for x, w, h in [(110, 90, 66), (210, 70, 46), (440, 74, 52), (548, 96, 74)])
    body += "".join(path(f"M{320 - q} 170A{q} {q * .9:.0f} 0 0 1 {320 + q} 170", "none", stroke=c, stroke_width=5, opacity=0.55) for q, c in [(176, "#f06a6a"), (171, "#ffb050"), (166, "#ffe870"), (161, "#6ad880"), (156, "#5ab0f0"), (151, "#9a7ae0")])
    body += "".join(pine(x, 166, h, "#2a6a4c") for x, h in [(20, 54), (44, 40), (70, 60), (566, 56), (594, 42), (620, 62), (536, 34)]) + path("M0 200V164Q160 154 320 160Q480 154 640 166V200Z", "url(#rock)")
    # The jet: a river goddess's hair, if you squint.
    body += circle(320, 60, 150, "url(#lit)") + path("M304 168Q312 110 302 70Q296 38 262 30Q230 26 220 50Q236 42 250 50Q228 56 228 82Q244 68 262 74Q250 90 262 106Q274 84 290 92Q302 130 292 168Z", "url(#jet)") + path("M336 168Q328 110 338 70Q344 38 378 30Q410 26 420 50Q404 42 390 50Q412 56 412 82Q396 68 378 74Q390 90 378 106Q366 84 350 92Q338 130 348 168Z", "url(#jet)") + path("M302 170Q312 90 296 30Q300 6 320 0Q340 6 344 30Q328 90 338 170Z", "url(#jet)")
    body += "".join(line(d, "#5ab8e0", 2.4, opacity=0.6) for d in ("M314 164Q318 90 308 34", "M326 164Q322 90 332 34", "M296 150Q300 110 290 76Q280 50 250 46", "M344 150Q340 110 350 76Q360 50 390 46"))
    r = random.Random(4)
    body += "".join(circle(320 + s * r.uniform(30, 130), r.uniform(20, 156), r.choice([1.6, 2.4, 3.4, 4.4]), r.choice(["#ffffff", "#c8f0ff", "#7ad0f0"])) for s in (-1, 1) for _ in range(44))
    body += oval(320, 172, 92, 13, "url(#pool)") + "".join(path(f"M{320 + math.cos(a) * 100 - 14:.0f} {174 + math.sin(a) * 15 + 6:.0f}q2 -14 14 -14t15 14z", c) for a, c in [(.1, "#c8a078"), (.6, "#e0b88c"), (1.1, "#c8a078"), (1.7, "#e0b88c"), (2.2, "#c8a078"), (2.8, "#e0b88c")])
    # The watch she is always checked against.
    watch = circle(0, 0, 22, "url(#gold)") + circle(0, 0, 17, "#fffaf0") + "".join(line(f"M{math.sin(a) * 14:.1f} {-math.cos(a) * 14:.1f}L{math.sin(a) * 11.500:.1f} {-math.cos(a) * 11.5:.1f}", "#4a3a34", 1.6) for a in (math.tau * i / 12 for i in range(12))) + line("M0 0V-11M0 0L7 5", "#2a2a3a", 2.4) + circle(0, 0, 2, "#d8483c") + box(-3, -29, 6, 7, "url(#gold)", 1) + circle(0, -33, 5, "none", stroke="url(#gold)", stroke_width=3)
    body += path("M500 146Q520 176 556 178Q590 176 606 196", "none", stroke="#e0a83c", stroke_width=2.6, stroke_dasharray="4 3") + group(watch, 496, 176, -10, 1.0)
    body += group(line("M0 0V-30", "#7a5a3c", 4) + box(-26, -44, 52, 22, "#a8784a", 2, stroke="#5a3a24", stroke_width=2) + path("M-18 -33H4M-2 -38L6 -33L-2 -28", "none", stroke="#fff4d8", stroke_width=2.6) + path("M14 -27q-5 -4 0 -12q5 8 0 12", "#8ae0ff"), 138, 188)
    save("geyser_old_faithful", defs, body)


def meridian_edge_of_the_map():
    """Uncharted: the map stops. The boat does not."""
    defs = (grad("sky", [(0, "#0c1038", 1), (1, "#3a2a6a", 1)]) + grad("paper", [(0, "#f4e4bc", 1), (1, "#d0a870", 1)]) + grad("fall", [(0, "#7ad0e8", 1), (1, "#7ad0e8", 0)]) + glow("lit", "#ffe8b0", 0.8) + grad("gold", GOLD))
    r = random.Random(22)
    body = stars(77, 150) + circle(420, 90, 170, "url(#lit)", opacity=0.6)
    edge = [(394, 0), (386, 18), (398, 34), (382, 52), (392, 70), (376, 88), (390, 106), (380, 126), (394, 146), (378, 166), (390, 184), (382, 200)]
    body += path("M-6 0L" + "L".join(f"{x + 5} {y + 3}" for x, y in edge) + "L-6 206Z", "#6a4a3a") + path("M-6 -6L" + "L".join(f"{x} {y}" for x, y in edge) + "L-6 206Z", "url(#paper)")
    body += "".join(line(f"M0 {y}H{x}", "#a8845a", 1, opacity=0.4) for y, x in [(40, 382), (80, 376), (120, 376), (160, 378)]) + "".join(line(f"M{x} 0V200", "#a8845a", 1, opacity=0.4) for x in range(50, 380, 60))
    body += path("M-6 30Q40 20 56 48Q90 58 74 86Q96 110 60 126Q50 158 -6 160Z", "#c89a62", stroke="#7a5030", stroke_width=2) + "".join(path(f"M{x} {y}l8 -13l8 13", "none", stroke="#7a5030", stroke_width=2) for x, y in [(8, 66), (24, 78), (10, 92), (34, 60)]) + "".join(group(line("M0 0V-6", "#7a5030", 1.6) + circle(0, -8, 4, "#8aa05a"), x, y) for x, y in [(20, 118), (34, 110), (12, 132), (44, 122)])
    rose = "".join(group(path("M0 -30L5 -5L0 0L-5 -5Z", "#b8483c") + path("M0 -30L5 -5L0 0Z", "#7a2c2c"), turn=90 * i) for i in range(4)) + "".join(group(path("M0 -19L4 -5L0 0L-4 -5Z", "#a8845a"), turn=45 + 90 * i) for i in range(4)) + circle(0, 0, 23, "none", stroke="#7a5030", stroke_width=1.4)
    body += group(rose, 142, 48, 0, 1.0)
    # An ink serpent, swimming off the page.
    ink = "#2a3a6a"
    body += "".join(path(d, "none", stroke=ink, stroke_width=w, stroke_linecap="round") for d, w in [("M118 158Q142 108 168 158", 13), ("M192 158Q220 98 248 158", 15), ("M274 158Q294 74 344 76Q372 78 392 92", 17)]) + "".join(path(f"M{x} {y}l5 -11l7 9z", ink) for x, y in [(136, 126), (148, 128), (210, 120), (224, 120), (290, 104), (304, 86), (324, 72)])
    body += path("M376 78Q398 62 424 74Q452 80 466 96Q446 100 430 100Q442 106 440 114Q414 116 396 106Q378 104 376 78Z", "#4a68b0") + circle(414, 82, 4.6, "#ffe08a") + circle(415, 82, 2, "#141a3a") + path("M392 72L384 50L406 68Z M382 82L364 66L386 74Z", "#4a68b0") + "".join(path(f"M{x} 100l3 7l4 -7z", "#fffaf0") for x in (434, 444, 454))
    body += "".join(path(f"M{x} {y}q8 -7 16 0t16 0", "none", stroke="#4a68a0", stroke_width=2) for x, y in [(104, 166), (180, 170), (258, 166), (90, 186), (150, 184), (230, 188), (310, 180), (326, 134), (290, 30), (210, 74), (100, 110)])
    # Over the edge: water falling into the stars, and a small boat that did not stop.
    body += path("M376 128Q388 122 398 132Q404 160 402 204H370Z", "url(#fall)") + "".join(line(f"M{x} 134V{y}", "#e8fcff", 1.8, opacity=0.7) for x, y in [(380, 190), (386, 200), (393, 184)]) + line("M250 130Q320 112 380 132Q440 158 500 140Q530 130 548 112", "#c8483c", 2.6, stroke_dasharray="6 6")
    body += group(path("M-22 0H24L15 11H-15Z", "#a85a3c") + line("M-22 1H24", "#ffe0a0", 2) + line("M0 0V-38", "#5a3420", 2.4) + path("M2 -37Q24 -22 20 -5H2Z M-2 -32Q-18 -20 -16 -5H-2Z", "#fff8e8") + path("M0 -38l12 4l-12 4z", "#e8483c"), 548, 104, -10, 1.2)
    body += "".join(spark(x, y, s, c) for x, y, s, c in [(480, 40, 9, "#fff4c0"), (590, 56, 8, "#ffffff"), (520, 172, 8, "#ffffff"), (606, 150, 10, "#fff4c0"), (450, 176, 6, "#ffffff")]) + ("".join(circle(r.uniform(480, 640), r.uniform(150, 200), 1.6, "#ffffff") for _ in range(10)))
    save("meridian_edge_of_the_map", defs, body)


def mirage_oasis():
    """Water Ahead: the pool is real. The traveler is a rumor."""
    defs = (grad("sky", [(0, "#f0a860", 1), (0.6, "#ffdc9c", 1), (1, "#fff4d0", 1)]) + glow("sun", "#fff4d0", 0.5) + grad("dune", [(0, "#f4c878", 1), (1, "#b87a3c", 1)]) + grad("dune2", [(0, "#e0a858", 1), (1, "#8a5228", 1)]) + grad("pool", [(0, "#c8fff8", 1), (0.5, "#3ac0d8", 1), (1, "#1a6aa8", 1)]) + grad("palace", [(0, "#fffaf0", 1), (1, "#ffc8a0", 0.8)]) + grad("flip", [(0, "#ffffff", 0.45), (1, "#ffffff", 0)]))
    body = circle(320, 46, 230, "url(#sun)") + circle(140, 40, 20, "#fffdf0") + land([(80, 132), (200, 118), (330, 130), (460, 116), (580, 130)], "url(#dune)")
    def palace():
        dome = lambda x, y, w, h: path(f"M{x - w} {y}Q{x - w * 1.15:.0f} {y - h * .6:.0f} {x} {y - h}Q{x + w * 1.15:.0f} {y - h * .6:.0f} {x + w} {y}Z", "url(#palace)") + line(f"M{x} {y - h}V{y - h - 9}", "#ffb860", 1.8) + circle(x, y - h - 10, 2.4, "#ffb860")
        out = box(-78, -40, 156, 40, "url(#palace)") + dome(0, -40, 32, 46) + dome(-52, -40, 17, 26) + dome(52, -40, 17, 26)
        for s in (-1, 1):
            out += box(s * 92 - 7, -72, 14, 72, "url(#palace)") + dome(s * 92, -72, 9, 17)
        return out + "".join(path(f"M{x - w} 0V{-h * .55:.0f}Q{x - w} {-h * .85:.0f} {x} {-h}Q{x + w} {-h * .85:.0f} {x + w} {-h * .55:.0f}V0Z", "#f0a868", opacity=0.75) for x, w, h in [(0, 13, 34), (-32, 7, 24), (32, 7, 24), (-58, 7, 24), (58, 7, 24)])
    body += group(palace(), 320, 138, 0, 1.08) + "".join(line(f"M{x} {y}q14 -5 28 0t28 0t28 0t28 0", "#ffffff", 2, opacity=0.75) for x, y in [(210, 128), (330, 120), (240, 104), (300, 138), (380, 134), (186, 140)])
    body += path("M196 156Q320 132 444 156Q470 172 420 184Q320 200 220 184Q170 172 196 156Z", "url(#pool)") + group(palace(), 320, 152, 0, "1.0 -0.36", opacity=0.3) + "".join(waves(y, "#ffffff", 34, 3, 1.4, 0, a, b, opacity=0.7) for y, a, b in [(164, 240, 380), (174, 250, 390), (184, 290, 350)])
    def palm(x, y, h, lean, k=1.0):
        tx, ty = x + lean, y - h
        fronds = "".join(group(path("M0 0Q22 -20 46 4Q22 -8 0 6Z", c), turn=t) for t, c in [(-150, "#2e8a4a"), (-110, "#3aa858"), (-60, "#2e8a4a"), (-20, "#3aa858"), (20, "#2e8a4a"), (160, "#3aa858"), (200, "#2e8a4a")])
        return path(f"M{x - 5} {y}Q{x + lean * .2:.0f} {y - h * .5:.0f} {tx - 2} {ty}L{tx + 3} {ty}Q{x + lean * .2 + 8:.0f} {y - h * .5:.0f} {x + 6} {y}Z", "#8a5a34") + group(fronds + circle(-3, 5, 4, "#6a3a20") + circle(4, 6, 4, "#7a4a28"), tx, ty, 0, k)
    body += palm(184, 172, 86, -14) + palm(206, 178, 60, 14, .8) + palm(456, 172, 86, 14) + palm(434, 178, 58, -12, .8)
    body += path("M0 200V166Q90 142 190 184Q320 206 450 184Q550 142 640 168V200Z", "url(#dune2)") + "".join(path(f"M{x} {y}Q{x + 30} {y - 8} {x + 64} {y + 2}", "none", stroke="#ffe0a0", stroke_width=1.6, opacity=0.6) for x, y in [(20, 180), (70, 186), (540, 180), (580, 190), (500, 194)])
    # Footprints that stop halfway, and a hat.
    body += "".join(oval(x, y, 3.4, 2, "#7a4824", opacity=.9 - i * .1) for i, (x, y) in enumerate([(612, 172), (598, 178), (582, 175), (566, 182), (550, 179), (534, 187), (518, 184)])) + group(oval(0, 0, 18, 5, "#fff4dc") + path("M-10 -1Q-9 -13 0 -13Q9 -13 10 -1Z", "#fff4dc") + path("M-10 -4Q0 0 10 -4V-1Q0 3 -10 -1Z", "#3a8ac0"), 94, 172, -12)
    save("mirage_oasis", defs, body)


BANNERS = (salvor_davys_locker, sharkbite_deep_king, keel_ghost_fleet, ferrite_iron_tide, hawser_world_anchor, photon_last_light,
           roche_tides_of_time, vela_solar_clipper, drydock_leviathan_works, geyser_old_faithful, meridian_edge_of_the_map, mirage_oasis)
