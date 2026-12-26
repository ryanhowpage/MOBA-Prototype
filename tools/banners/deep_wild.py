"""Deep Space banners: wild things, sun and dance. The rules at the top of build.py and skins.py hold."""
import math
import random

from build import glow, grad, save, stars
from scenery import *
from skins import ball, bolt, box, circle, cloud, group, line, oval, path, poly, ridge, spark, star

GOLD = [(0, "#fff0a8", 1), (0.5, "#e0a83c", 1), (1, "#8a5a1c", 1)]


def bloom_venus_trap():
    """Feeding Time: water the plants, then stand well back."""
    defs = (grad("sky", [(0, "#0c2c24", 1), (0.6, "#2c7a4c", 1), (1, "#b8e07a", 1)]) + grad("mouth", [(0, "#ff9ac0", 1), (0.6, "#e83a7c", 1), (1, "#8a1450", 1)]) + grad("rind", [(0, "#b8f06a", 1), (1, "#3a8a34", 1)]) + glow("sun", "#f4ffc0", 0.9) + glow("sap", "#ffe86a", 1.0) + grad("pot", [(0, "#f0905a", 1), (1, "#8a3c24", 1)]) + grad("can", [(0, "#8ad0e8", 1), (1, "#2a6a94", 1)]) + grad("wood", [(0, "#a8744c", 1), (1, "#4a2c20", 1)]))
    body = circle(320, 60, 240, "url(#sun)") + line("M20 170V70L320 -50L620 70V170M120 170V30M220 170V-10M420 170V-10M520 170V30M20 70H620M20 120H620", "#e8fff0", 2.4, opacity=0.4)
    r = random.Random(28)
    body += "".join(leaf(x, y, r.uniform(40, 70), t + r.uniform(-14, 14), r.choice(["#1c5a38", "#2a7044", "#174a34"]), "#4a9a5c", .26) for x, y in [(20, 176), (80, 172), (560, 172), (624, 176), (0, 120), (640, 116)] for t in (-150, -120, -90, -60, -30))
    body += box(0, 172, 640, 10, "url(#wood)") + box(0, 182, 640, 30, "#2c1a16")
    def trap(k, gape, x, y, turn=0):
        """An open trap, hinge at the origin, mouth to the right."""
        def lobe():
            teeth = "".join(path(f"M{px - 3.4:.1f} {py + 2:.1f}L{px + tx:.1f} {py - 17:.1f}L{px + 3.4:.1f} {py + 2:.1f}Z", "#f4ffd8") for px, py, tx in [(12, -27, -6), (24, -33, -3), (37, -36, 0), (50, -36, 3), (63, -32, 6), (75, -25, 9), (84, -15, 12)])
            return teeth + path("M0 0Q-4 -26 24 -34Q60 -44 84 -20Q92 -8 88 0Q60 14 28 10Q6 10 0 0Z", "url(#rind)", stroke="#1c5a24", stroke_width=1.4) + path("M8 -2Q8 -22 30 -28Q58 -34 78 -16Q82 -8 78 -3Q54 6 28 4Q12 4 8 -2Z", "url(#mouth)") + "".join(circle(a, b, 2.4, "#ffe86a") for a, b in [(26, -12), (44, -17), (62, -10), (40, -5)])
        return group(group(lobe(), 0, 0, -gape) + group(lobe(), 0, 0, gape, "1 -1"), x, y, turn, k)
    def plant(x, k, heads):
        return "".join(line(f"M{x} 160Q{x + a * .2:.0f} {(160 + b) / 2:.0f} {x + a} {b}", "#3a8a34", 7 * k) for a, b, *_ in heads) + "".join(trap(kk, g, x + a, b, t) for a, b, kk, g, t in heads)
    body += plant(126, .8, [(-34, 122, .4, 26, -150), (30, 112, .46, 24, -40), (-4, 84, .52, 28, -96)]) + plant(516, .8, [(34, 122, .4, 26, -30), (-30, 110, .46, 24, -142), (4, 80, .54, 28, -84)])
    body += "".join(path(f"M{x - 25} 152H{x + 25}L{x + 18} 182H{x - 18}Z", "url(#pot)") + box(x - 29, 146, 58, 10, "url(#pot)", 2) for x in (126, 516))
    # The big one has noticed the fly.
    body += line("M320 170Q296 130 318 98", "#3a8a34", 13) + line("M316 168Q294 130 314 100", "#a8e06a", 2.6) + leaf(312, 158, 62, 196, "url(#rind)", "#e8ffb0") + leaf(318, 160, 62, -14, "url(#rind)", "#e8ffb0") + leaf(306, 146, 44, 222, "url(#rind)", "#e8ffb0")
    body += circle(320, 56, 100, "url(#sap)", opacity=0.6) + trap(1.16, 40, 320, 106, -90)
    body += path("M278 158H362L350 196H290Z", "url(#pot)") + box(270, 150, 100, 13, "url(#pot)", 3) + path("M290 172Q320 182 350 172", "none", stroke="#ffd0a8", stroke_width=3)
    fly = both(path("M0 -2Q12 -16 20 -8Q18 2 0 2Z", "#e8fbff", opacity=0.85)) + oval(0, 2, 5, 7, "#1c2430") + circle(0, -6, 4, "#1c2430") + both(circle(2.6, -8, 2.4, "#e83a3a"))
    body += group(fly, 321, 36, 14, 1.0) + line("M330 22Q352 4 372 16Q388 28 374 34Q362 34 372 18", "#f4ffd8", 1.6, stroke_dasharray="2 5")
    can = path("M-22 -18H22L26 24H-26Z", "url(#can)") + path("M22 12L52 -22L58 -18L28 22Z", "url(#can)") + path("M48 -30L68 -12L62 -8L46 -22Z", "#2a6a94") + path("M-22 -10Q-50 -14 -46 6Q-42 20 -26 16", "none", stroke="#2a6a94", stroke_width=5) + path("M-14 -18Q0 -36 14 -18", "none", stroke="#2a6a94", stroke_width=4)
    body += group(can, 216, 158, 0, .9) + "".join(circle(x, y, 2.2, "#c8f4ff") for x, y in [(276, 140), (282, 148), (272, 150)])
    save("bloom_venus_trap", defs, body + dots(9, 50, ["#ffe86a", "#f4ffd8"], (180, 0, 460, 150), (0.9, 1.5, 2.2)))


def monolith_jungle_idol():
    """The Green Eye: even the trees keep back."""
    defs = (grad("sky", [(0, "#1c4a3c", 1), (0.6, "#5aa06a", 1), (1, "#d8f0a0", 1)]) + grad("stone", [(0, "#c0c8b0", 1), (1, "#4c5c50", 1)]) + grad("shade", [(0, "#8a9684", 1), (1, "#34443c", 1)]) + ball("jade", "#ffffff", "#5affb0", "#0c8a5c", 0.4, 0.35) + glow("look", "#7affc0", 1.0) + grad("fall", [(0, "#ffffff", 0.95), (1, "#a8f0e8", 0.7)]) + glow("sun", "#fbffd0", 0.8))
    r = random.Random(16)
    body = circle(320, 40, 240, "url(#sun)") + path("M0 60Q60 34 120 52L150 90V210H0ZM640 56Q580 34 520 50L490 90V210H640Z", "#2c6a4c")
    for x, w in [(92, 26), (548, 26)]:  # waterfalls
        body += box(x - w / 2, 48, w, 130, "url(#fall)", 4) + "".join(line(f"M{x + a} 54V174", "#7ad8d0", 1.6, opacity=0.6) for a in (-7, 0, 7)) + oval(x, 178, 34, 8, "#e8fffa", opacity=0.8)
    body += land([(80, 176), (220, 170), (420, 170), (560, 176)], "#1c4430")
    # A great head, four blocks high, one eye still open.
    body += path("M222 190V66L240 30H400L418 66V190Z", "url(#stone)") + path("M222 66L240 30H400L418 66Z", "url(#shade)") + box(252, 6, 136, 26, "url(#stone)", 3) + "".join(box(x, -4, 20, 14, "url(#shade)", 2) for x in (258, 292, 328, 362))
    body += line("M222 104H262M378 104H418M222 146H270M370 146H418M320 30V46M300 6V32M344 6V32", "#34443c", 2)
    body += group("".join(path(d, "none", stroke="#34443c", stroke_width=2.6) for d in ["M-86 -50h18v12h-12v-6h6M86 -50h-18v12h12v-6h-6M-90 60h16v14h-10v-7h5M90 60h-16v14h10v-7h-5"]), 320, 100)
    body += path("M250 80Q320 34 390 80Q320 128 250 80Z", "#24342c") + circle(320, 80, 90, "url(#look)") + path("M260 80Q320 44 380 80Q320 116 260 80Z", "#e8fff0") + circle(320, 80, 19, "url(#jade)") + path("M320 64L327 80L320 96L313 80Z", "#04241c") + circle(313, 72, 3.6, "#fff") + path("M244 72Q320 20 396 72L390 60Q320 10 250 60Z", "url(#stone)", stroke="#34443c", stroke_width=1.6)
    body += path("M304 104H336L344 128H296Z", "url(#shade)", stroke="#34443c", stroke_width=1.6) + path("M262 140H378V166Q320 178 262 166Z", "#24342c") + "".join(box(x, y, 14, h, "url(#stone)", 2) for x, y, h in [(268, 140, 14), (286, 140, 16), (304, 140, 13), (322, 140, 16), (340, 140, 13), (358, 140, 15), (277, 157, 13), (295, 159, 13), (331, 159, 13), (349, 157, 13)])
    body += line("M392 34L380 52L390 62M232 130L246 140L240 158", "#24342c", 2.4)
    for x, y in [(206, 70), (434, 70)]:  # ears with jade plugs
        body += box(x - 14, y, 28, 74, "url(#shade)", 4) + circle(x, y + 56, 9, "url(#jade)", stroke="#24342c", stroke_width=2)
    for pts in ([(246, 28), (236, 60), (246, 96), (234, 134), (244, 180)], [(400, 30), (410, 70), (398, 110), (412, 150), (402, 184)], [(268, 4), (264, 30), (274, 48)], [(372, 6), (380, 26), (374, 44)]):
        body += line(curve(pts), "#2c7a3c", 4) + "".join(leaf(ax + (bx - ax) * t, ay + (by - ay) * t, r.uniform(11, 17), r.uniform(0, 360), r.choice(["#4ab050", "#7ad05a", "#2c8a40"]), None, .4) for (ax, ay), (bx, by) in zip(pts, pts[1:]) for t in (.1, .45, .8))
    # Jungle in front, one toucan on watch.
    for x, y, s, base in [(30, 210, 1, -90), (120, 214, .9, -90), (180, 212, .7, -90), (520, 214, .9, -90), (612, 210, 1, -90), (460, 212, .7, -90)]:
        body += "".join(leaf(x, y, r.uniform(66, 92) * s, base + a, c, "#1c5a34", .22) for a, c in [(-64, "#2c7a44"), (64, "#2c7a44"), (-36, "#3a9450"), (36, "#3a9450"), (-10, "#4eae58"), (14, "#4eae58")])
    body += line("M640 40Q560 34 500 48", "#4a3424", 7) + group(path("M-10 22L-16 46L-6 44L2 24Z", "#141c24") + path("M-12 -4Q-14 24 0 28Q14 24 12 -4Q10 -20 0 -20Q-10 -20 -12 -4Z", "#141c24") + path("M-11 0Q-6 -14 4 -12Q4 6 -4 12Q-11 10 -11 0Z", "#fff6d8") + path("M-8 -18Q-34 -24 -40 -4Q-30 -10 -8 -6Z", "#ff9a2c") + path("M-34 -14L-40 -4L-32 -8Z", "#1c1410") + circle(-1, -13, 3.4, "#5ad0ff") + circle(-1, -13, 1.6, "#101010"), 536, 22, 0, .9)
    save("monolith_jungle_idol", defs, body + dots(19, 40, ["#d8ffb0", "#a8ffd8"], (130, 10, 510, 180), (0.9, 1.4, 2)))


def spall_crystal_stag():
    """The Still Wood: something between the trees has flowers on it."""
    defs = (grad("sky", [(0, "#181034", 1), (0.6, "#4a3a8a", 1), (1, "#a88ad8", 1)]) + glow("halo", "#e0c8ff", 1.0) + grad("gem", [(0, "#ffffff", 1), (0.5, "#c88aff", 1), (1, "#5a2ab8", 1)]) + grad("coat", [(0, "#4a3a7c", 1), (1, "#1c1440", 1)]) + grad("trunk", [(0, "#1c1438", 1), (0.5, "#34285c", 1), (1, "#120c28", 1)], 0, 0, 1, 0) + grad("moss", [(0, "#6ab08a", 1), (1, "#1c3c44", 1)]))
    r = random.Random(60)
    body = circle(320, 84, 210, "url(#halo)") + "".join(box(x, 0, w, 180, "#6a58b0", opacity=0.5) for x, w in [(60, 10), (120, 8), (170, 11), (226, 7), (414, 7), (466, 11), (520, 8), (576, 10)]) + path("M260 -10H380L450 190H190Z", "#fff0ff", opacity=0.14)
    body += "".join(box(x, 0, w, 190, "#3a2e6c", opacity=0.85) for x, w in [(90, 17), (196, 14), (432, 14), (540, 17)])
    body += land([(80, 164), (220, 170), (320, 160), (430, 170), (560, 164)], "url(#moss)")
    # The stag, side on, antlers of cut crystal.
    st = path("M-58 6Q-62 -16 -40 -20Q0 -28 26 -24Q34 -40 40 -56L36 -66Q44 -72 54 -70L62 -78L62 -68Q76 -62 86 -50Q88 -44 80 -42L62 -44Q58 -16 48 2Q42 14 40 26L42 70H34L28 28Q0 18 -28 22L-40 38L-36 70H-44L-52 36Q-60 24 -58 6Z", "url(#coat)", stroke="#d8c0ff", stroke_width=1.4)
    st += path("M20 26L22 70H15L10 24ZM-28 22L-24 46L-28 70H-34L-32 44L-42 26Z", "#1c1440") + path("M-56 -4Q-68 -8 -66 6Q-60 8 -56 6Z", "#e8d8ff") + circle(64, -57, 2.4, "#ffffff") + path("M36 -52Q30 -28 40 -4Q52 -20 54 -44Z", "#8a6ad0", opacity=0.6)
    def horn(s):
        out = ""
        for x0, y0, x1, y1, w in [(0, 0, -10, -24, 4.500), (-10, -24, -4, -50, 4), (-4, -50, 12, -68, 3.2), (-10, -24, -30, -34, 3.4), (-30, -34, -38, -54, 2.8), (-4, -50, -20, -66, 2.8), (-6, -12, 12, -26, 3), (-7, -38, 10, -44, 2.8)]:
            a = math.atan2(y1 - y0, x1 - x0)
            nx, ny = -math.sin(a) * w, math.cos(a) * w
            mx, my = x0 + (x1 - x0) * .3, y0 + (y1 - y0) * .3
            out += path(f"M{x0} {y0}L{mx + nx:.1f} {my + ny:.1f}L{x1 + (x1 - x0) * .16:.1f} {y1 + (y1 - y0) * .16:.1f}L{mx - nx:.1f} {my - ny:.1f}Z", "url(#gem)", stroke="#7a4ad0", stroke_width=0.8)
        return group(out, 50, -70, 20 * s, f"{-1.2 * s} 1.2")
    body += circle(346, 50, 100, "url(#halo)") + group(horn(-1) + horn(1) + st, 306, 126, 0, .78)
    # Crystals grow at the feet of the trees, and flowers wherever he stood.
    for x, y, k in [(150, 178, 1.1), (236, 184, .7), (408, 184, .8), (488, 178, 1.15), (40, 184, .9), (604, 184, .9)]:
        body += group("".join(group(path("M-6 0L-7 -26L0 -40L0 0Z", "#f4e8ff") + path("M6 0L7 -26L0 -40L0 0Z", "url(#gem)"), a, 0, t, q) for a, t, q in [(-9, -24, .7), (9, 22, .8), (0, 2, 1.1)]), x, y, 0, k)
    for x, w in [(4, 54), (120, 28), (506, 28), (590, 54)]:
        body += path(f"M{x} -10H{x + w}V160Q{x + w + 4} 184 {x + w + 20} 200H{x - 20}Q{x - 4} 184 {x} 160Z", "url(#trunk)") + line(f"M{x + w * .3:.0f} 10V70M{x + w * .6:.0f} 60V140M{x + w * .35:.0f} 110V170", "#5a4a90", 1.6, opacity=0.6)
    for _ in range(26):
        x, y = r.uniform(190, 450), r.uniform(174, 196)
        c = r.choice(["#ffc0f0", "#ffffff", "#c8a0ff"])
        body += group(around(5, circle(0, -2.6, 1.9, c)) + circle(0, 0, 1.4, "#ffe08a"), x, y, r.uniform(0, 72))
    body += "".join(leaf(r.uniform(20, 620), r.uniform(10, 170), r.uniform(8, 13), r.uniform(0, 360), r.choice(["#c8a0ff", "#ffb0e8", "#8ad0b0"]), None, .4) for _ in range(26))
    save("spall_crystal_stag", defs, body + dots(4, 50, ["#ffffff"], (180, 0, 460, 180), (0.7, 1.2, 1.8)))


def beepis_dragonfly():
    """Still Water: one ripple, and it was not the frog."""
    defs = (grad("sky", [(0, "#0c4a4c", 1), (0.6, "#2a9a7c", 1), (1, "#c8f4b0", 1)]) + grad("water", [(0, "#8ae8c0", 1), (1, "#0c4a54", 1)]) + grad("wing", [(0, "#ffffff", 0.85), (0.6, "#a8fff0", 0.6), (1, "#7ac8ff", 0.65)], 0, 0, 1, 0) + grad("tail", [(0, "#8affb0", 1), (0.5, "#12a878", 1), (1, "#0c4a4c", 1)]) + ball("eye", "#ffffff", "#ff5a8a", "#8a1440", 0.35, 0.3) + glow("sun", "#fffbd0", 1.0) + ball("body", "#c8ffd0", "#1cb07c", "#0c4a44"))
    body = circle(320, 50, 220, "url(#sun)") + circle(320, 56, 34, "#fffde8", opacity=0.9) + ridge(21, 118, 9, "#2a7a68", 26, opacity=0.7) + ridge(22, 126, 6, "#1c5c54", 18)
    body += box(0, 130, 640, 78, "url(#water)") + "".join(oval(320, y, w, 2, "#fffde8", opacity=o) for y, w, o in [(134, 34, .9), (140, 26, .7), (147, 40, .5)])
    body += "".join(oval(334, 172, 26 * i, 6.4 * i, "none", stroke="#eafff0", stroke_width=2.6 - i * .3, opacity=round(1 - i * .14, 2)) for i in range(1, 7))
    def wing(long, wide, turn):
        out = path(f"M0 0Q{long * .3:.0f} {-wide * 1.2:.0f} {long * .8:.0f} {-wide}Q{long * 1.04:.0f} {-wide * .7:.0f} {long} {wide * .1:.0f}Q{long * .7:.0f} {wide * .8:.0f} 0 0Z", "url(#wing)", stroke="#0c5a54", stroke_width=1.5)
        out += line(f"M4 -1Q{long * .5:.0f} {-wide * .6:.0f} {long * .96:.0f} {-wide * .3:.0f}M{long * .3:.0f} {-wide * .8:.0f}L{long * .34:.0f} {wide * .2:.0f}M{long * .48:.0f} {-wide:.0f}L{long * .52:.0f} {wide * .3:.0f}M{long * .66:.0f} {-wide:.0f}L{long * .7:.0f} {wide * .34:.0f}M{long * .82:.0f} {-wide * .96:.0f}L{long * .85:.0f} {wide * .24:.0f}", "#0c5a54", 0.9, opacity=0.65)
        return group(out + box(long * .8, -wide * .96, long * .1, wide * .22, "#0c5a54", 1), 0, 0, turn)
    # Seen from above and behind, hanging over the ring it just made.
    d = both(group(wing(138, 17, -13), 6, -14) + group(wing(124, 20, 13), 6, -4))
    d += "".join(oval(0, 22 + i * 11, 5.200 - i * .25, 7.4, "url(#tail)", stroke="#0c4a44", stroke_width=1) for i in range(8)) + path("M-5 108L0 100L5 108L0 113Z", "#0c4a44")
    d += oval(0, -6, 12, 20, "url(#body)", stroke="#0c4a44", stroke_width=1.4) + line("M-8 -10Q0 -4 8 -10M-9 0Q0 6 9 0", "#0c4a44", 1.6) + both(circle(8.500, -30, 10.500, "url(#eye)", stroke="#5a0c30", stroke_width=1) + circle(6, -34, 2.6, "#fff")) + oval(0, -25, 5, 5, "#0c4a44")
    body += group(both(oval(66, -8, 70, 12, "#0c4a54", opacity=0.22)) + oval(0, 6, 7, 18, "#0c4a54", opacity=0.3), 334, 166) + group(d, 328, 72, 8, .9)
    def lily(x, y, k, flower):
        out = oval(0, 3, 34, 9.500, "#0c4a44", opacity=0.5) + path("M0 0L30 -7Q34 9 0 10Q-34 10 -34 0Q-34 -10 0 -10Q18 -10 24 -9Z", "#4ab05a") + line("M0 0L-28 -2M0 0L-14 8M0 0L14 8M0 0L-12 -8", "#8ae07a", 1)
        return group(out + (group(around(8, path("M0 0Q-6 -9 0 -18Q6 -9 0 0Z", "#ffe0f4")) + around(8, path("M0 0Q-4 -6 0 -12Q4 -6 0 0Z", "#ff9acc"), 22) + circle(0, 0, 3.4, "#ffe08a"), 0, -5, 0, "1 .7") if flower else ""), x, y, 0, k)
    body += lily(108, 172, 1.35, True) + lily(180, 190, .9, False) + lily(522, 176, 1.4, True) + lily(456, 194, .8, False) + lily(40, 150, .7, False) + lily(596, 148, .75, True)
    body += "".join(reed(*q, "#1c6a4c", "#8a5a30") for q in [(16, 206, 130, 6), (38, 206, 96, -4), (62, 206, 116, 8), (582, 206, 118, -8), (606, 206, 96, 5), (628, 206, 134, -7)])
    save("beepis_dragonfly", defs, body + dots(27, 40, ["#ffffd0"], (80, 10, 560, 130), (0.8, 1.3, 2)))


def hawser_spider_rig():
    """The Web Line: every thread runs back to one place."""
    defs = (grad("sky", [(0, "#0c0814", 1), (0.6, "#38142c", 1), (1, "#8a2c44", 1)]) + glow("red", "#ff3a5c", 1.0) + ball("moon", "#ffffff", "#f0e0e8", "#b090a8") + grad("beam", [(0, "#5a4a5c", 1), (1, "#1c141f", 1)]) + ball("orb", "#ff9ab0", "#d81c44", "#4a0820", 0.4, 0.3) + ball("shell", "#5a4a68", "#1c1424", "#08040c", 0.4, 0.25))
    cx, cy = 320, 92
    body = stars(36, 60, "#ffe0ea") + circle(320, 92, 220, "url(#red)", opacity=0.4) + moon(320, 92, 80, "#c8aabc")
    # A shipyard gantry holds up the web.
    for s in (-1, 1):
        g = box(-9, -10, 18, 220, "url(#beam)") + "".join(line(f"M-8 {y}L8 {y + 22}M8 {y}L-8 {y + 22}", "#7a687c", 2) for y in range(-6, 200, 24)) + box(-14, 190, 28, 12, "#1c141f")
        body += group(g, 320 + s * 208, 0) + group(g, 320 + s * 292, 0, 0, .8)
    body += box(0, -4, 640, 16, "url(#beam)") + "".join(line(f"M{x} 11L{x + 14} -3L{x + 28} 11", "#7a687c", 2) for x in range(0, 640, 28)) + ridge(9, 184, 4, "#0c0610", 24)
    r = random.Random(8)
    n = 16
    spokes = [math.tau * i / n + r.uniform(-.06, .06) for i in range(n)]
    def edge(a):
        x, y = math.cos(a), math.sin(a)
        return min((200 / abs(x)) if x else 999, ((cy - 12) / -y) if y < 0 else (100 / y if y > 0 else 999))
    ends = [(a, edge(a)) for a in spokes]
    body += "".join(line(f"M{cx} {cy}L{cx + math.cos(a) * d:.0f} {cy + math.sin(a) * d:.0f}", "#f4e8f0", 1.3, opacity=0.85) for a, d in ends)
    for ring in range(1, 10):
        t = ring / 9.6
        pts = [(cx + math.cos(a) * min(d, 150 + 40 * abs(math.cos(a))) * t, cy + math.sin(a) * min(d, 150) * t) for a, d in ends]
        d = f"M{pts[0][0]:.1f} {pts[0][1]:.1f}"
        for i in range(n):
            (ax, ay), (bx, by) = pts[i], pts[(i + 1) % n]
            mx, my = (ax + bx) / 2, (ay + by) / 2
            d += f"Q{mx + (cx - mx) * .14:.1f} {my + (cy - my) * .14:.1f} {bx:.1f} {by:.1f}"
        body += path(d, "none", stroke="#ffffff", stroke_width=1.3, opacity=0.8)
        body += "".join(circle(x, y, r.choice([1.4, 2, 2.6]), r.choice(["#ffffff", "#ffc0d0"])) for x, y in pts if r.random() < .5)
    # Her, small and patient; one line hums red.
    body += line(f"M{cx} {cy}L528 170", "#ff3a5c", 6, opacity=0.35) + line(f"M{cx} {cy}L528 170", "#ff8aa0", 2)
    leg = "".join(line(d, "#08040c", 5) + line(d, "#7a5a78", 1.6) for d in ["M8 -10L30 -34L40 -8", "M10 -4L40 -16L58 10", "M10 4L38 14L52 40", "M8 10L26 34L30 60"])
    sp = both(leg) + oval(0, 20, 18, 23, "url(#shell)", stroke="#7a5a78", stroke_width=1.2) + path("M-7 12H7L0 21L7 30H-7L0 21Z", "url(#orb)") + circle(0, 21, 22, "url(#red)", opacity=0.6) + oval(0, -5, 11, 10, "url(#shell)", stroke="#7a5a78", stroke_width=1.2) + "".join(circle(a, b, c, "#ff5a78") for a, b, c in [(-3.4, -9, 2.2), (3.4, -9, 2.2), (-7, -6, 1.4), (7, -6, 1.4)])
    body += group(sp, cx, cy - 6, 180, .98)
    # What the line was waiting for: a small bolt, already wrapped.
    body += circle(446, 138, 30, "url(#red)", opacity=0.8) + group(oval(0, 0, 15, 9, "#f4e8f0") + line("M-12 -4L-4 8M-6 -8L4 8M2 -9L11 5M10 -6L-10 5", "#b090a8", 1.6), 446, 140, 22) + line("M464 128L472 120M470 138L482 136M440 122L436 112", "#ffffff", 2)
    save("hawser_spider_rig", defs, body)


def ferrite_meteor_golem():
    """The Crater: he landed in a field. The field moved out."""
    defs = (grad("sky", [(0, "#14102c", 1), (0.6, "#4a2a5c", 1), (1, "#e08a7a", 1)]) + glow("pink", "#ff6ad8", 1.0) + grad("gem", [(0, "#ffffff", 1), (0.4, "#ff9ae8", 1), (1, "#a81c94", 1)]) + grad("rock", [(0, "#6a5c78", 1), (0.5, "#34283f", 1), (1, "#140e1c", 1)]) + grad("field", [(0, "#d8b05a", 1), (1, "#6a4a2c", 1)]) + grad("pit", [(0, "#2a1a24", 1), (1, "#7a2c5c", 1)]) + grad("trail", [(0, "#ff9ae8", 0), (1, "#ffe0f8", 0.9)]))
    r = random.Random(33)
    body = stars(58, 100) + group(path("M-7 0L-2 -190H2L7 0Z", "url(#trail)"), 372, 96, 34, opacity=0.6) + ridge(13, 124, 6, "#3a2448", 30)
    # A farm that would like a word.
    farm = box(-26, -30, 52, 32, "#c8483c") + path("M-32 -28L-18 -46H18L32 -28Z", "#5a2430") + box(-9, -20, 18, 22, "#fff0e0") + line("M-9 -20L9 2M9 -20L-9 2", "#c8483c", 2) + box(36, -52, 18, 54, "#c8c0d0") + path("M34 -52Q45 -66 56 -52Z", "#8a8098")
    body += group(farm, 112, 126, -9, .95) + land([(80, 130), (200, 122), (320, 132), (440, 122), (560, 130)], "url(#field)")
    body += "".join(line(f"M{320 + (x - 320) * .82:.0f} {126 + abs(x - 320) * .01:.0f}L{320 + (x - 320) * 1.9:.0f} 204", "#8a6434", 2.4, opacity=0.6) for x in range(-20, 680, 30))
    # The pit, its rim thrown up, and a crystal the size of a barn in it.
    body += "".join(line(f"M{320 + math.cos(a) * 170:.0f} {158 + math.sin(a) * 34:.0f}L{320 + math.cos(a + .05) * 226:.0f} {158 + math.sin(a + .05) * 47:.0f}", "#4a2c2c", 3, opacity=0.6) for a in [math.tau * i / 26 for i in range(26)])
    body += oval(320, 156, 184, 38, "#5a3c30") + oval(320, 158, 160, 30, "url(#pit)") + oval(320, 164, 120, 19, "#a83a80", opacity=0.6) + circle(320, 120, 150, "url(#pink)", opacity=0.85)
    for i in range(22):
        a = math.tau * i / 22 + r.uniform(-.08, .08)
        x, y, s = 320 + math.cos(a) * 178, 155 + math.sin(a) * 36, r.uniform(9, 19)
        if math.sin(a) < .82:
            body += group(path(poly([(-s, s * .4), (-s * .7, -s * .5), (0, -s * .9), (s * .8, -s * .4), (s, s * .4)]), "url(#rock)"), x, y, r.uniform(-14, 14))
    def shard(x, y, w, h, t):
        return group(path(f"M{-w} 0L{-w} {-h * .72:.0f}L0 {-h}V0Z", "#ffd8f8") + path(f"M{w} 0L{w} {-h * .66:.0f}L0 {-h}V0Z", "url(#gem)") + path(f"M{-w * .4:.1f} 0V{-h * .8:.0f}", "none", stroke="#fff", stroke_width=1.6), x, y, t)
    body += shard(284, 170, 11, 74, -30) + shard(360, 170, 11, 80, 28) + shard(300, 172, 13, 104, -13) + shard(342, 172, 13, 98, 14) + shard(320, 174, 18, 140, 1)
    body += path("M252 182L266 158L292 150L318 160L350 150L378 160L390 182Q320 194 252 182Z", "url(#rock)") + line("M272 176L288 166L300 176M334 172L350 162L366 174", "#ff6ad8", 2.4)
    # Pebbles that never came down, and footprints that go up and out.
    for x, y, s in [(238, 96, 10), (262, 54, 7), (398, 84, 11), (420, 124, 7), (376, 36, 6), (220, 132, 6), (286, 24, 5), (440, 62, 5), (206, 66, 4)]:
        pts = [(math.cos(math.tau * k / 6) * s * r.uniform(.8, 1.15), math.sin(math.tau * k / 6) * s * r.uniform(.7, 1.0)) for k in range(6)]
        body += group(path(poly(pts), "url(#rock)", stroke="#ff9ae8", stroke_width=1), x, y, r.uniform(0, 90))
    body += "".join(group(path("M-13 7L-15 -5L-4 -10L9 -8L14 2L7 9Z", "#4a2c24") + path("M-8 3L-9 -3L-2 -6L6 -4L8 2L3 5Z", "#ff6ad8", opacity=0.55), x, y, t, k) for x, y, t, k in [(516, 176, 10, 1.0), (548, 158, -8, .8), (572, 148, 10, .6), (592, 138, -4, .45)])
    cow = path("M-16 0V-10Q-16 -16 -8 -16H10L18 -20L24 -14L20 -8L14 -8V0H10V-6H-10V0Z", "#fff4f0") + path("M-10 -15Q-4 -8 2 -15ZM8 -15l4 5l3 -7z", "#3a2430") + line("M-16 -12L-20 -4", "#fff4f0", 1.6)
    body += group(cow, 62, 158, 0, 1.0) + group(cow, 38, 176, 0, "-1.2 1.2") + group(cow, 612, 188, 0, 1.2)
    save("ferrite_meteor_golem", defs, body + dots(2, 40, ["#ffc0f0"], (200, 10, 440, 170), (0.8, 1.4, 2)))


def gyre_whirling_dancer():
    """The Turning Hall: if she stops, the room starts."""
    defs = (grad("sky", [(0, "#3a0c2c", 1), (0.6, "#8a2c4c", 1), (1, "#f0a05a", 1)]) + grad("gold", GOLD) + glow("lamp", "#ffd88a", 1.0) + grad("silk", [(0, "#ffffff", 1), (1, "#f0c8a8", 1)]) + grad("teal", [(0, "#4ad0d0", 1), (1, "#0c5a74", 1)]) + grad("red", [(0, "#ff6a4a", 1), (1, "#a81c34", 1)]) + grad("wall", [(0, "#6a1c3c", 1), (1, "#b85a50", 1)]) + grad("night", [(0, "#1c1450", 1), (1, "#8a4a90", 1)]) + grad("floor", [(0, "#e0a060", 1), (1, "#5a2430", 1)]))
    body = box(0, 0, 640, 160, "url(#wall)")
    for x in (52, 156, 484, 588):  # arches onto the evening
        body += path(f"M{x - 36} 154V72Q{x - 44} 56 {x - 30} 42Q{x - 18} 30 {x} 16Q{x + 18} 30 {x + 30} 42Q{x + 44} 56 {x + 36} 72V154Z", "url(#gold)") + path(f"M{x - 30} 154V74Q{x - 37} 58 {x - 25} 46Q{x - 14} 34 {x} 24Q{x + 14} 34 {x + 25} 46Q{x + 37} 58 {x + 30} 74V154Z", "url(#night)") + dots(x, 10, ["#fff"], (x - 22, 50, x + 22, 130), (0.8, 1.2)) + line(f"M{x} -4V60", "#e0a83c", 1.4) + circle(x, 74, 30, "url(#lamp)") + path(f"M{x - 8} 66Q{x} 58 {x + 8} 66L{x + 5} 82Q{x} 88 {x - 5} 82Z", "#fff0b8", stroke="#a86a1c", stroke_width=1.4)
    body += box(0, 0, 640, 9, "url(#gold)") + "".join(path(f"M{x} 9h20l-10 11z", "url(#teal)") for x in range(0, 640, 20)) + box(0, 152, 640, 6, "url(#gold)") + box(0, 158, 640, 50, "url(#floor)")
    # Floor tiles run in rings, all of them round the same point.
    body += "".join(oval(320, 178, 60 + i * 44, 10 + i * 7.5, "none", stroke="#fff0c8", stroke_width=2, opacity=0.5) for i in range(6)) + circle(320, 90, 210, "url(#lamp)", opacity=0.8)
    # The skirt at full turn, from low in the front row.
    def hoop(y, a, b, fill, edge, folds, phase):
        n, pts = folds * 6, []
        for i in range(n):
            t = math.tau * i / n
            w = 1 + .035 * math.sin(folds * t + phase)
            pts.append((320 + math.cos(t) * a * w, y + math.sin(t) * b * w + 3.4 * math.sin(folds * t + phase)))
        return blob(pts, fill, stroke=edge, stroke_width=2.4) + "".join(line(f"M{320 + math.cos(t) * a * .22:.0f} {y + math.sin(t) * b * .22 - 6:.0f}Q{320 + math.cos(t + .16) * a * .6:.0f} {y + math.sin(t + .16) * b * .6 - 3:.0f} {320 + math.cos(t + .3) * a * .95:.0f} {y + math.sin(t + .3) * b * .95:.0f}", edge, 1.6, opacity=0.55) for t in [math.tau * i / folds for i in range(folds)])
    body += oval(320, 186, 150, 11, "#3a0c1c", opacity=0.45) + hoop(150, 178, 30, "url(#silk)", "#e0a83c", 18, 0) + hoop(134, 132, 23, "url(#teal)", "#ffe08a", 15, 1) + hoop(120, 88, 16, "url(#silk)", "#e0a83c", 12, 2)
    body += path("M284 120Q300 86 304 70H336Q340 86 356 120Q320 134 284 120Z", "url(#red)", stroke="#ffe08a", stroke_width=1.6) + box(302, 62, 36, 11, "url(#gold)", 4)
    # Where the dancer would be: one flame, standing perfectly straight.
    body += circle(320, 40, 70, "url(#lamp)") + flame(320, 60, 1.75) + circle(320, 60, 4, "#fff")
    for a, b, t, o in [(150, 34, -8, .95), (196, 44, 7, .7), (238, 52, -4, .45)]:
        body += group(path(f"M{-a} 0A{a} {b} 0 0 0 {a} 0", "none", stroke="#ffe08a", stroke_width=3.4, opacity=o) + path(f"M{-a} 0A{a} {b} 0 0 1 {-a * .5:.0f} {-b * .87:.0f}", "none", stroke="#ffe08a", stroke_width=2, opacity=o * .7) + circle(a * .7, b * .714, 4, "#fff6d0"), 320, 88, t)
    body += path("M338 66Q400 40 452 58Q500 74 536 52Q510 92 456 78Q400 60 344 78Z", "url(#teal)", opacity=0.95) + path("M302 66Q240 44 190 64Q140 82 104 62Q128 100 186 84Q240 64 296 78Z", "url(#red)", opacity=0.95)
    save("gyre_whirling_dancer", defs, body + dots(6, 60, ["#fff0c0"], (120, 10, 520, 180), (0.8, 1.3, 2)))


def solstice_sun_and_moon_dance():
    """The Two Fans: the festival ends when both of them close."""
    defs = (grad("sky", [(0, "#2a0c4c", 1), (0.6, "#8a2a7c", 1), (1, "#ff9a7a", 1)]) + grad("gold", [(0, "#fff6c0", 1), (0.6, "#ffc040", 1), (1, "#d8701c", 1)]) + grad("silver", [(0, "#ffffff", 1), (0.6, "#b8c4f4", 1), (1, "#4a5ac0", 1)]) + glow("lamp", "#ffb06a", 1.0) + ball("bell", "#fffbd8", "#f0b840", "#8a5a1c") + grad("rib", [(0, "#6a2c2c", 1), (1, "#2a1018", 1)]))
    r = random.Random(44)
    body = stars(30, 60, "#ffe8f8") + circle(320, 110, 240, "url(#lamp)", opacity=0.6)
    # Festival lights over the rooftops.
    body += path("M-10 210V150H30L44 134H108L122 150H168L180 138H232L244 156H396L408 138H460L472 150H518L532 134H596L610 150H650V210Z", "#3a1248")
    for y, sag in [(6, 30), (30, 38)]:
        body += path(f"M0 {y}Q160 {y + sag * 2} 320 {y}Q480 {y + sag * 2} 640 {y}", "none", stroke="#2a0c34", stroke_width=1.6)
        for i in range(1, 16):
            for x0 in (0, 320):
                t = i / 16
                if i % 3 == (1 if y < 10 else 2):
                    x, yy = x0 + 320 * t, y + sag * 4 * t * (1 - t)
                    if abs(x - 320) > 150:
                        body += circle(x, yy + 11, 22, "url(#lamp)", opacity=0.8) + oval(x, yy + 11, 8, 9.500, r.choice(["#ff6a5a", "#ffd06a", "#f8f0ff"])) + line(f"M{x - 7:.0f} {yy + 8:.0f}H{x + 7:.0f}M{x - 7:.0f} {yy + 14:.0f}H{x + 7:.0f}", "#a83a3c", 1, opacity=0.6) + box(x - 4, yy, 8, 3, "#2a0c34")
    def fan(sheet, edge, art, n=11, span=140, big=122, low=42):
        def at(d, a):
            return math.sin(math.radians(a)) * d, -math.cos(math.radians(a)) * d
        out = ""
        for i in range(n):
            a0, a1 = -span / 2 + span * i / n, -span / 2 + span * (i + 1) / n
            am = (a0 + a1) / 2
            p = [at(low, a0), at(big, a0), at(big + 4, am), at(big, a1), at(low, a1)]
            out += path(poly(p), sheet, stroke=edge, stroke_width=1) + path(poly([at(low, am), at(big + 4, am), at(big, a1), at(low, a1)]), edge, opacity=0.3)
        out += art + "".join(group(box(-2, -low - 6, 4, low + 10, "url(#rib)", 1.5), 0, 0, -span / 2 + span * i / n) for i in range(n + 1))
        out += path("M" + "L".join(f"{at(big + 1, -span / 2 + span * i / 40)[0]:.1f} {at(big + 1, -span / 2 + span * i / 40)[1]:.1f}" for i in range(41)), "none", stroke=edge, stroke_width=3.4)
        return out + circle(0, 0, 6, "url(#bell)")
    sun = group(around(12, path("M-5 -21L0 -34L5 -21Z", "#e8502c")) + circle(0, 0, 18, "#e8502c") + circle(0, 0, 12, "#ffd84a"), 0, -82)
    night = group(crescent(22, "#ffffff", turn=-20), 0, -82) + "".join(spark(x, y, s, "#ffffff") for x, y, s in [(34, -90, 8), (-44, -76, 6), (56, -66, 5), (-28, -104, 5), (66, -90, 4)])
    # Crossed, still open, the ribbons not yet down.
    body += line("M394 178Q440 200 480 176Q520 150 560 172Q590 190 630 166", "#ff6a8a", 7) + line("M394 178Q430 160 470 188Q510 208 548 186", "#ffd06a", 5) + line("M246 178Q200 200 160 176Q120 150 80 172Q50 190 10 166", "#8a9aff", 7) + line("M246 178Q210 160 170 188Q130 208 92 186", "#ffffff", 5)
    body += group(fan("url(#silver)", "#4a5ac0", night), 392, 176, 14, 1.12) + group(fan("url(#gold)", "#c8601c", sun), 248, 176, -14, 1.12)
    for x, y in [(320, 178), (292, 190), (348, 190)]:
        body += circle(x, y, 11, "url(#bell)", stroke="#6a3c10", stroke_width=1.2) + line(f"M{x - 7} {y + 2}H{x + 7}", "#6a3c10", 2) + circle(x, y + 6, 2.2, "#4a2408")
    body += "".join(group(path("M0 0Q-4 -5 0 -9Q4 -5 0 0Z", r.choice(["#ffd0e8", "#ffffff", "#ffb0a0"])), r.uniform(10, 630), r.uniform(6, 194), r.uniform(0, 360), r.uniform(.8, 1.3)) for _ in range(46))
    save("solstice_sun_and_moon_dance", defs, body)


def kite_dragon_kite():
    """The Long Parade: twelve people to carry it, and nobody holding on."""
    defs = (grad("sky", [(0, "#1c1450", 1), (0.6, "#a8345c", 1), (1, "#ffb06a", 1)]) + grad("scale", [(0, "#ff8a5a", 1), (0.5, "#e0302c", 1), (1, "#8a1430", 1)]) + grad("gold", GOLD) + glow("lamp", "#ffc860", 1.0) + ball("eye", "#ffffff", "#ffe08a", "#e08a1c", 0.4, 0.4) + grad("fin", [(0, "#ffe08a", 1), (1, "#ff7a3a", 1)]))
    r = random.Random(5)
    body = stars(24, 60, "#fff0e0") + circle(320, 80, 240, "url(#lamp)", opacity=0.45)
    # Curling eaves and the crowd's lanterns under them.
    def roof(x, y, w, c):
        return path(f"M{x - w - 14} {y - 7}Q{x - w} {y + 3} {x - w + 12} {y}Q{x - w * .4:.0f} {y - 10} {x - w * .3:.0f} {y - 28}H{x + w * .3:.0f}Q{x + w * .4:.0f} {y - 10} {x + w - 12} {y}Q{x + w} {y + 3} {x + w + 14} {y - 7}L{x + w - 6} {y + 9}H{x - w + 6}Z", c) + box(x - w * .34, y - 32, w * .68, 6, "url(#gold)", 2) + box(x - w * .72, y + 8, w * 1.44, 60, "#2a1030") + "".join(box(x - w * .6 + i * w * .3, y + 16, w * .18, 16, "#ffc870", 1) for i in range(5))
    body += "".join(roof(*q) for q in [(66, 146, 62, "#34508a"), (210, 160, 56, "#2a6a74"), (344, 166, 58, "#34508a"), (470, 160, 54, "#2a6a74"), (590, 146, 60, "#34508a")]) + path("M0 194Q320 184 640 194V210H0Z", "#1c0a20") + "".join(circle(x + r.uniform(-4, 4), 198, 8, "#1c0a20") for x in range(4, 640, 15))
    # The dragon: round paper disks on one line, head in the middle of the sky.
    pts = [(368, 84), (408, 108), (452, 116), (494, 96), (520, 62), (556, 36), (600, 40), (630, 66)]
    spine = []
    for i in range(len(pts) - 1):
        for t in (0, .25, .5, .75):
            a, b = pts[i], pts[i + 1]
            p0, p3 = pts[max(0, i - 1)], pts[min(len(pts) - 1, i + 2)]
            spine.append(tuple(.5 * (2 * a[k] + (b[k] - p0[k]) * t + (2 * p0[k] - 5 * a[k] + 4 * b[k] - p3[k]) * t * t + (3 * a[k] - p0[k] - 3 * b[k] + p3[k]) * t ** 3) for k in (0, 1)))
    for i, (x, y) in reversed(list(enumerate(spine))):
        s = 25 - i * .55
        c = ["#ffd84a", "#e0302c", "#ff8a3a", "#2ab0a8"][i % 4]
        body += line(f"M{x:.0f} {y - s:.0f}q-3 -9 -9 -13M{x:.0f} {y + s:.0f}q-3 9 -9 13", "#fff0c0", 1.6) + circle(x, y, s, c, stroke="#5a0c24", stroke_width=1.6) + circle(x, y, s * .62, "none", stroke="#fff6d8", stroke_width=1.8) + circle(x, y, s * .24, "#fff6d8")
    head = both(path("M20 -34Q30 -64 58 -70Q46 -56 46 -40L30 -24Z", "url(#gold)", stroke="#8a4a14", stroke_width=1.4) + path("M34 -8Q66 -16 76 -2Q60 0 66 12Q50 10 52 24Q40 18 34 12Z", "url(#fin)", stroke="#a83a1c", stroke_width=1.4))
    head += path("M-40 -22Q-36 -48 0 -48Q36 -48 40 -22Q46 4 32 18L26 40Q0 54 -26 40L-32 18Q-46 4 -40 -22Z", "url(#scale)", stroke="#5a0c24", stroke_width=2) + path("M-8 -46L0 -70L8 -46L0 -34Z", "url(#gold)", stroke="#8a4a14", stroke_width=1.2) + path("M-24 24Q0 14 24 24L20 40Q0 50 -20 40Z", "#4a0818") + "".join(path(f"M{x} {22 - abs(x + 3) * -.08:.1f}h6l-3 8z", "#fff") for x in (-20, -12, 6, 14)) + path("M-8 40Q0 26 8 40L4 56L0 50L-4 56Z", "#ff8aa0")
    head += both(circle(18, -16, 12, "#fff6d8", stroke="#5a0c24", stroke_width=1.6) + circle(18, -16, 8, "url(#eye)") + circle(16, -15, 3.8, "#1c0a10") + path("M6 -30Q20 -40 34 -28L32 -22Q20 -32 8 -24Z", "url(#gold)") + circle(8, 10, 5.500, "#ff8a5a", stroke="#5a0c24", stroke_width=1.2) + circle(8, 11, 2, "#5a0c24") + line("M22 16Q48 20 52 42Q54 54 64 52", "#ffd84a", 2.6))
    body += circle(320, 76, 96, "url(#lamp)", opacity=0.7) + group(head, 320, 82, -6, 1.04)
    # A cut string, and lanterns off on their own.
    body += line("M300 136Q270 150 250 140Q226 128 214 150", "#fff6d8", 1.6) + line("M210 158Q200 172 206 184", "#fff6d8", 1.6)
    for x, y, k in [(66, 60, 1.1), (118, 98, .8), (166, 44, .95), (216, 88, .7), (30, 104, .7), (236, 26, .6), (426, 40, .6), (100, 24, .6)]:
        body += circle(x, y, 30 * k, "url(#lamp)") + group(path("M-9 -14H9Q14 0 8 14H-8Q-14 0 -9 -14Z", "#ff8a4a", stroke="#a8341c", stroke_width=1.2) + path("M-4 14Q0 2 4 14Z", "#fff6c0") + line("M-4 -13Q-7 0 -4 13M4 -13Q7 0 4 13", "#ffd08a", 1), x, y, (x % 13) - 6, k)
    save("kite_dragon_kite", defs, body + dots(7, 60, ["#ffd84a", "#ff8a8a", "#ffffff"], (10, 4, 630, 150), (1, 1.5, 2)))


def parsec_moon_rabbit():
    """Mallet And Moon: that shape up there is at work."""
    defs = (grad("sky", [(0, "#0c1040", 1), (0.6, "#2c3488", 1), (1, "#a88ac8", 1)]) + glow("halo", "#ffe8a8", 1.0) + ball("moon", "#fffdf0", "#ffe08a", "#e0a040", 0.4, 0.35) + grad("wood", [(0, "#d89a5c", 1), (1, "#7a4424", 1)]) + ball("cake", "#ffffff", "#fff4f0", "#e0c0c8") + ball("pink", "#fff0f4", "#ffc0d0", "#d87a9c") + ball("green", "#f8fff0", "#c8e8a8", "#7ab06a") + grad("tray", [(0, "#a83a2c", 1), (1, "#4a1420", 1)]))
    r = random.Random(15)
    body = stars(93, 120) + circle(320, 96, 240, "url(#halo)") + moon(320, 96, 92, "#e8b45c")
    body += "".join(cloud(x, y, k, c, o) for x, y, k, c, o in [(120, 60, .8, "#8a90d8", .5), (530, 50, .9, "#8a90d8", .5), (60, 130, 1.0, "#a8a0e0", .5), (590, 128, 1.0, "#a8a0e0", .5)])
    # Rabbit, mortar and mallet, the way they look from the ground.
    ink = "#5a2c1c"
    rab = path("M-14 44Q-30 30 -22 6Q-18 -10 -4 -14Q-14 -22 -12 -34Q-10 -42 -2 -44Q-14 -66 -10 -84Q-2 -86 2 -66L4 -46L10 -48Q10 -70 20 -82Q28 -78 22 -58L18 -42Q28 -34 26 -24Q22 -14 12 -12Q22 -2 22 16L20 44Z", ink) + circle(-26, 30, 8, ink) + circle(17, -30, 2, "#ffe08a") + oval(6, 44, 22, 5, ink) + line("M8 -4Q24 -14 34 -30M2 2Q20 -8 40 -20", ink, 7)
    rab += line("M20 0L58 -62", ink, 5) + group(box(-22, -11, 44, 22, ink, 4), 60, -66, 32) + path("M44 14H92L84 48H52Z", ink) + path("M46 14Q56 0 68 4Q80 0 90 14Z", "#fff6e0") + box(40, 10, 56, 6, ink, 2)
    body += group(rab, 294, 118, 0, 1.0) + "".join(line(f"M{x} {y}l{a} {b}", "#fffbe8", 2.4) for x, y, a, b in [(336, 116, -8, -8), (346, 108, -4, -10), (386, 112, 8, -8), (394, 122, 10, -3)])
    # The day's cakes on a stand, and a plate for whoever is looking up.
    def plate(x, y, rows, k):
        out = "".join(circle((i - (n - 1) / 2) * 22, -10 - j * 17, 12, f"url(#{r.choice(['cake', 'pink', 'green'])})", stroke="#c89aa8", stroke_width=0.8) for j, n in enumerate(rows) for i in range(n))
        return group(out + box(-48, 0, 96, 8, "url(#tray)", 2) + path("M-34 8H34L28 32H-28Z", "url(#tray)") + circle(0, 19, 6, "#ffe08a"), x, y, 0, k)
    body += land([(80, 188), (220, 194), (420, 194), (560, 188)], "#1c1c58") + plate(148, 160, (4, 3, 2, 1), 1.0) + plate(492, 160, (4, 3, 2, 1), 1.0)
    for x, s in [(30, 1), (58, 1), (84, 1), (556, -1), (582, -1), (610, -1)]:  # autumn grass
        body += line(f"M{x} 204Q{x + 4 * s} 150 {x + 30 * s} {118 + x % 17}", "#e8d8a8", 2) + "".join(line(f"M{x + 30 * s} {118 + x % 17}q{s * a} {b} {s * a * 1.7:.0f} {b * 2.4:.0f}", "#f8ecc8", 2.4) for a, b in [(8, 3), (6, 7), (2, 9), (10, 0)])
    body += "".join(group(path("M0 0Q-5 -5 -1 -10L0 -8L1 -10Q5 -5 0 0Z", "#ffd0e0"), r.uniform(10, 630), r.uniform(6, 180), r.uniform(0, 360), r.uniform(.8, 1.3)) for _ in range(34))
    save("parsec_moon_rabbit", defs, body)


def perihelion_sun_lion():
    """The Gold Pride: one lion, and it is noon wherever she looks."""
    defs = (grad("sky", [(0, "#c83a1c", 1), (0.5, "#ff9a30", 1), (1, "#ffe89a", 1)]) + glow("halo", "#fff6c0", 1.0) + grad("ray", [(0, "#fff6b8", 1), (0.6, "#ffb42c", 1), (1, "#e0501c", 1)], 0, 0, 0, 1) + grad("face", [(0, "#ffe8a0", 1), (0.6, "#f0a83c", 1), (1, "#b8641c", 1)]) + ball("eye", "#ffffff", "#ffd84a", "#c86a0c", 0.5, 0.4) + grad("grass", [(0, "#e8a03c", 1), (1, "#6a2c14", 1)]))
    body = rays(320, 96, 20, 420, "#fff0a0", .26, .5) + circle(320, 96, 230, "url(#halo)")
    # Flat-topped trees and one watering hole's worth of heat haze.
    def acacia(x, y, k, s=1):
        return group(line("M0 0Q4 -26 -6 -44M-1 -20Q12 -36 26 -48M-3 -30Q-18 -40 -26 -50", "#5a1c10", 5) + "".join(oval(a, b, c, d, "#7a2814") for a, b, c, d in [(-20, -56, 32, 9), (22, -54, 30, 8), (0, -64, 34, 9)]), x, y, 0, f"{k * s} {k}")
    body += ridge(17, 150, 4, "#d8702c", 44, opacity=0.8) + acacia(92, 168, 1.25) + acacia(560, 168, 1.2, -1) + acacia(182, 158, .6) + acacia(476, 158, .55) + land([(80, 166), (240, 172), (400, 172), (560, 166)], "url(#grass)")
    # The mane is the sun.
    mane = "".join(group(path("M-13 0Q-16 -34 0 -62Q16 -34 13 0Z", "url(#ray)", stroke="#c8501c", stroke_width=1.2), math.sin(a) * 38, -math.cos(a) * 38, math.degrees(a)) for a in [math.tau * i / 16 for i in range(16)])
    mane += "".join(group(path("M-12 0Q-14 -22 0 -42Q14 -22 12 0Z", "#ffd860", stroke="#e0801c", stroke_width=1.2), math.sin(a) * 34, -math.cos(a) * 34, math.degrees(a)) for a in [math.tau * (i + .5) / 16 for i in range(16)])
    f = both(circle(36, -34, 13, "url(#face)", stroke="#8a4414", stroke_width=1.6) + circle(36, -34, 7, "#b8541c")) + path("M0 -48Q40 -48 44 -12Q46 14 28 26Q26 46 0 50Q-26 46 -28 26Q-46 14 -44 -12Q-40 -48 0 -48Z", "url(#face)", stroke="#8a4414", stroke_width=1.8)
    f += path("M-9 -20H9L13 14L0 26L-13 14Z", "#ffe8b0") + path("M0 20Q26 14 25 32Q20 46 0 46Q-20 46 -25 32Q-26 14 0 20Z", "#fff4d8") + path("M-11 10H11Q12 18 0 25Q-12 18 -11 10Z", "#6a2414") + line("M0 25V32M0 32Q8 40 16 34M0 32Q-8 40 -16 34", "#6a2414", 2.4) + both(path("M9 -11Q20 -24 35 -15Q24 -3 9 -11Z", "url(#eye)", stroke="#4a1c0c", stroke_width=2) + circle(21, -13, 3.6, "#2a0c08") + circle(22.500, -15, 1.2, "#fff") + line("M8 -20Q20 -32 36 -23", "#a85418", 3) + "".join(circle(a, b, 1.2, "#8a4414") for a, b in [(12, 31), (17, 28), (18, 34)]))
    f += group(around(8, path("M-2.500 -7L0 -13L2.5 -7Z", "#ffffff")) + circle(0, 0, 6, "#ffffff"), 0, -34)
    body += group(mane + f, 320, 98, 0, .98)
    r = random.Random(3)
    body += "".join(line(f"M{x:.0f} 206q{l:.0f} -14 {l * 2:.0f} {-h:.0f}", c, 2) for x, l, h, c in [(r.uniform(0, 640), r.uniform(-5, 5), r.uniform(18, 34), r.choice(["#ffc860", "#c8641c", "#8a3414"])) for _ in range(110)] if abs(x - 320) > 60)
    body += "".join(bird(*b) for b in [(150, 40, .5, "#8a2814", -6), (172, 30, .4, "#8a2814", 6), (476, 36, .5, "#8a2814", 4), (500, 48, .4, "#8a2814", -6)])
    save("perihelion_sun_lion", defs, body + dots(12, 40, ["#fff6c0"], (120, 6, 520, 180), (0.9, 1.4, 2)))


def magnetar_obsidian_crown():
    """The Black Throne: the crown will not come any closer."""
    defs = (grad("sky", [(0, "#0a0616", 1), (0.6, "#2c1450", 1), (1, "#6a34a0", 1)]) + glow("seam", "#c87aff", 1.0) + grad("glass", [(0, "#6a5a8c", 1), (0.35, "#241a38", 1), (1, "#08040f", 1)], 0, 0, 1, 1) + grad("lit", [(0, "#a890d0", 1), (1, "#34264c", 1)]) + grad("crown", [(0, "#d8c8f8", 1), (0.4, "#4a3a6c", 1), (1, "#120a20", 1)], 0, 0, 1, 1) + grad("line", [(0, "#c87aff", 0.1), (0.5, "#e8c0ff", 0.9), (1, "#c87aff", 0.1)], 0, 0, 1, 0))
    body = stars(75, 100, "#ecdcff") + circle(320, 80, 230, "url(#seam)", opacity=0.45)
    # Field lines loop from pole to pole, straight through the crown.
    for i, (w, h) in enumerate([(70, 46), (128, 76), (196, 106), (276, 140)]):
        o = round(.85 - i * .17, 2)
        body += "".join(path(f"M320 {52 - 4 * i}C{320 + s * w * .5:.0f} {52 - h} {320 + s * w * 1.3:.0f} {52 - h * .5:.0f} {320 + s * w} {76}C{320 + s * w * .8:.0f} {76 + h * .8:.0f} {320 + s * w * .4:.0f} {84 + h * .9:.0f} 320 {92 + h * .5:.0f}", "none", stroke="#d8a0ff", stroke_width=2.2 - i * .3, opacity=o) for s in (-1, 1))
    # Knives of black glass on every side.
    def shard(x, y, w, h, t):
        return group(path(f"M{-w} 0L{-w * .7:.1f} {-h * .7:.0f}L0 {-h}L{w * .1:.1f} 0Z", "url(#lit)") + path(f"M{w} 0L{w * .8:.1f} {-h * .6:.0f}L0 {-h}L{w * .1:.1f} 0Z", "url(#glass)") + line(f"M{w * .1:.1f} -2L0 {-h + 4}", "#c87aff", 1.2), x, y, t)
    body += "".join(shard(*q) for q in [(40, 200, 22, 120, -10), (92, 200, 18, 88, 6), (136, 200, 20, 110, -6), (182, 200, 14, 66, 10), (600, 200, 22, 124, 10), (548, 200, 18, 86, -6), (504, 200, 20, 108, 6), (458, 200, 14, 64, -10), (10, 200, 14, 70, 8), (632, 200, 14, 74, -8)])
    # The seat: no cushion, no comfort.
    body += "".join(shard(320 + s * x, 180, w, h, s * t) for s in (-1, 1) for x, w, h, t in [(62, 11, 84, 24), (50, 13, 104, 15), (34, 14, 116, 7)]) + path("M282 182L290 78L320 62L350 78L358 182Z", "url(#glass)", stroke="#8a5ad0", stroke_width=1.4) + path("M290 78L320 62V150L298 150Z", "url(#lit)", opacity=0.7)
    body += circle(320, 116, 46, "url(#seam)", opacity=0.8) + line("M320 74L312 94L326 108L314 128L322 146M312 94L300 104M326 108L340 114", "#e8b0ff", 2.6)
    body += path("M264 150H376L386 166H254Z", "url(#lit)", stroke="#8a5ad0", stroke_width=1.2) + path("M254 166H386L378 200H262Z", "url(#glass)") + "".join(path(f"M{320 + s * 58} 128L{320 + s * 72} 122L{320 + s * 74} 168L{320 + s * 58} 168Z", "url(#glass)", stroke="#8a5ad0", stroke_width=1.2) for s in (-1, 1)) + line("M284 172L294 184L288 198M346 168L340 182L352 196", "#c87aff", 2) + box(222, 192, 196, 10, "url(#glass)", 1) + line("M222 192H418", "#a87ae0", 1.6)
    # The crown stays a hand's width up.
    c = path("M-40 12L-52 -22L-32 -6L-26 -38L-12 -10L0 -50L12 -10L26 -38L32 -6L52 -22L40 12Q0 24 -40 12Z", "url(#crown)", stroke="#e0b8ff", stroke_width=1.6) + path("M-40 12Q0 24 40 12L38 22Q0 34 -38 22Z", "url(#crown)", stroke="#e0b8ff", stroke_width=1.4) + "".join(circle(x, y, 3.2, "#e8a0ff") for x, y in [(-22, 13), (0, 16), (22, 13)]) + line("M0 -44V8M-25 -30L-20 6M25 -30L20 6", "#c87aff", 1.2, opacity=0.8)
    body += circle(320, 36, 90, "url(#seam)", opacity=0.9) + group(c, 320, 50, -5, .84) + "".join(group(path("M0 -9L4 1L0 9L-4 -1Z", "url(#crown)", stroke="#d8a0ff", stroke_width=0.8), x, y, t, k) for x, y, t, k in [(258, 40, 30, 1), (384, 34, -24, 1.1), (244, 72, 70, .8), (398, 68, 10, .9), (276, 14, 50, .7), (366, 12, 0, .8), (222, 26, 0, .6), (420, 24, 40, .7)])
    save("magnetar_obsidian_crown", defs, body + dots(13, 50, ["#f0d8ff"], (200, 0, 440, 190), (0.7, 1.2, 1.8)))


BANNERS = (bloom_venus_trap, monolith_jungle_idol, spall_crystal_stag, beepis_dragonfly, hawser_spider_rig, ferrite_meteor_golem,
           gyre_whirling_dancer, solstice_sun_and_moon_dance, kite_dragon_kite, parsec_moon_rabbit, perihelion_sun_lion, magnetar_obsidian_crown)
