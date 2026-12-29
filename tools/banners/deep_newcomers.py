"""Deep Space banners of the seventeen newest Voyagers. The rules at the top of build.py and skins.py hold."""
import math
import random

from build import glow, grad, save, stars
from scenery import *
from skins import ball, bolt, box, circle, cloud, group, line, oval, path, poly, ridge, spark, star

GOLD = [(0, "#fff0a8", 1), (0.5, "#e0a83c", 1), (1, "#8a5a1c", 1)]


def polar(x, y, r, deg, squash=1.0):
    """A point r from (x, y); 0 degrees is up and they run clockwise."""
    a = math.radians(deg)
    return x + math.sin(a) * r, y - math.cos(a) * r * squash


def taper(points, widths, fill, **kw):
    """A body along `points`, as wide at each of them as `widths` says."""
    left, right = [], []
    for i, (x, y) in enumerate(points):
        (a, b), (c, d) = points[max(i - 1, 0)], points[min(i + 1, len(points) - 1)]
        long = math.hypot(c - a, d - b) or 1
        nx, ny = -(d - b) / long * widths[i], (c - a) / long * widths[i]
        left.append((x + nx, y + ny))
        right.insert(0, (x - nx, y - ny))
    return path(curve(left + right, True), fill, **kw)


def sapper_siege_engineer():
    """The Weak Wall: he checked every other stone first."""
    defs = (grad("sky", [(0, "#241a34", 1), (0.6, "#7a4a4e", 1), (1, "#e0a060", 1)]) + grad("stone", [(0, "#b0a49c", 1), (1, "#5e545c", 1)]) + glow("leak", "#ffd880", 1.0)
            + grad("wood", [(0, "#b07a48", 1), (1, "#5a3420", 1)]) + grad("bronze", [(0, "#ffdf98", 1), (0.5, "#c8843c", 1), (1, "#6a3a18", 1)], 0, 0, 1, 1) + grad("grass", [(0, "#5a5a3a", 1), (1, "#241e20", 1)]))
    r = random.Random(4)
    body = stars(91, 50, "#ffe8d0") + circle(96, 60, 26, "#ffe8c0", opacity=0.9)
    # The wall, course by course, with the one stone that gives.
    body += box(150, 40, 340, 140, "url(#stone)") + "".join(box(x, 24, 26, 20, "url(#stone)") for x in range(150, 480, 45))
    for row in range(7):
        for col in range(-1, 9):
            x, y = 150 + col * 42 + (row % 2) * 21, 46 + row * 19
            if 150 <= x and x + 40 <= 490 and not (row == 3 and col == 3):
                body += box(x + 1.5, y + 1.5, 38, 16, r.choice(["#a89c96", "#978b88", "#b8aca2", "#8a7e80"]), 2)
                if r.random() < .34:
                    body += line(f"M{x + 15} {y + 5}l8 8m0 -8l-8 8", "#fff4dc", 1.8, opacity=0.8)
    for x, top in [(118, 14), (486, 14)]:
        body += box(x, top, 40, 170, "#7a6e74") + "".join(box(x - 5 + i * 17, top - 14, 11, 16, "#7a6e74") for i in range(3)) + box(x - 5, top, 50, 6, "#94888a") + path(f"M{x + 14} {top + 54}V{top + 36}Q{x + 20} {top + 28} {x + 26} {top + 36}V{top + 54}Z", "#ffd070")
    body += circle(318, 113, 74, "url(#leak)") + path("M300 105l9 -4l11 2l8 -3l10 5l-3 9l4 8l-12 1l-7 3l-9 -4l-10 1l2 -9z", "#fff2c0") + line("M300 105L280 92L268 95M338 105L356 90L372 93M337 122L352 138L350 152M303 122L288 136L292 150", "#3a2c34", 2.4)
    body += path("M0 200V176Q160 166 320 176Q480 166 640 176V200Z", "url(#grass)")
    # The ram waits on its frame, a bronze face at the end.
    ram = "".join(line(f"M{x - 16} 58L{x} -6L{x + 16} 58", "#4a2c1c", 5) + line(f"M{x} -4V22", "#d8c8a0", 2) for x in (-70, 10)) + line("M-78 -6H18", "#4a2c1c", 5)
    ram += box(-120, 22, 160, 17, "url(#wood)", 6) + "".join(box(x, 21, 6, 19, "#3a3038") for x in (-108, -74, -36, 6)) + path("M36 14Q58 10 70 22Q80 30 72 42Q56 50 36 46Z", "url(#bronze)", stroke="#4a2814", stroke_width=1.5) + path("M46 18Q38 -2 24 6Q12 18 24 28Q34 32 36 22", "none", stroke="url(#bronze)", stroke_width=6, stroke_linecap="round") + circle(60, 24, 2.4, "#2a1410")
    ram += "".join(circle(x, 60, 10, "#5a3420", stroke="#2a1812", stroke_width=3) + circle(x, 60, 3, "#c8a070") for x in (-84, -56, -4, 24))
    body += group(ram, 214, 124, 0, .88)
    body += "".join(path(f"M{x} {y}l{s} {-s * .5:.1f}l{s * .5:.1f} {s * .8:.1f}l{-s} {s * .4:.1f}z", "#a89c96") for x, y, s in [(330, 176, 9), (352, 184, 7), (300, 186, 6), (378, 178, 5)])
    save("sapper_siege_engineer", defs, body)


def stoker_salamander():
    """The Warm Nest: it went out to complain about the draft."""
    defs = (grad("sky", [(0, "#160a10", 1), (0.6, "#4a1a18", 1), (1, "#a84a20", 1)]) + glow("heat", "#ff9a3a", 1.0) + ball("egg", "#fffbe0", "#ffc850", "#d86a1c") + grad("rock", [(0, "#4a3a40", 1), (1, "#140c12", 1)])
            + grad("hide", [(0, "#3a3438", 1), (1, "#0c080c", 1)]))
    r = random.Random(8)
    body = path("M0 0H640V200H590Q600 90 500 40Q420 6 320 8Q220 6 140 40Q40 90 50 200H0Z", "url(#rock)") + line("M50 200Q40 90 140 40Q220 6 320 8Q420 6 500 40Q600 90 590 200", "#c8602c", 2.4, opacity=0.7) + circle(320, 116, 240, "url(#heat)")
    body += dots(5, 60, ["#ffd080", "#ff9040"], (80, 10, 560, 150))
    # The tail comes round the back of the nest and the head rests in front.
    spine = [polar(320, 128, 156, d, .42) for d in range(-118, 119, 12)]
    body += taper(spine, [1 + 18 * min(1, i / 9) ** .8 for i in range(len(spine))], "url(#hide)", stroke="#ff9a50", stroke_width=1.2)
    body += "".join(oval(*polar(320, 128, 156, d, .42), 9, 5.5, "#ffd23c") for d in range(-94, 116, 21))
    for i in range(26):
        a = 360 * i / 26
        x, y = polar(320, 146, 104, a, .36)
        body += group(path(poly([(math.cos(t) * r.uniform(15, 22), math.sin(t) * r.uniform(9, 14)) for t in (math.tau * j / 7 for j in range(7))]), r.choice(["#2c2228", "#3c3036", "#221a20"]), stroke="#6a4038", stroke_width=1), x, y, r.uniform(-20, 20)) if math.cos(math.radians(a)) > -.1 else ""
    body += oval(320, 140, 92, 30, "#ff8a30") + oval(320, 140, 84, 25, "#ffc860")
    for x, y, t, k in [(268, 122, -14, .86), (372, 122, 14, .86), (302, 112, -6, .95), (340, 112, 7, .95), (286, 140, -8, 1.05), (354, 140, 8, 1.05), (320, 138, 0, 1.2)]:
        egg = circle(0, 0, 40, "url(#heat)", opacity=0.7) + path("M0 -26Q18 -14 18 6Q16 22 0 22Q-16 22 -18 6Q-18 -14 0 -26Z", "url(#egg)") + oval(-6, -8, 4, 6, "#ffffff", opacity=0.8) + "".join(circle(a, b, c, "#c85a18", opacity=0.5) for a, b, c in [(7, -4, 2.4), (2, 10, 3), (-9, 8, 2), (10, 9, 1.8)])
        body += group(egg, x, y, t, k)
    for i in range(15):
        a = 100 + 160 * i / 14
        x, y = polar(320, 146, 108, a, .40)
        body += group(path(poly([(math.cos(t) * r.uniform(16, 23), math.sin(t) * r.uniform(11, 15)) for t in (math.tau * j / 7 for j in range(7))]), r.choice(["#3a2e34", "#4a3c42", "#2a2026"]), stroke="#8a5040", stroke_width=1.2), x, y, r.uniform(-20, 20))
    head = path("M-52 14Q-58 -8 -30 -16Q-4 -26 26 -14Q48 -6 46 6Q40 18 0 20Q-36 22 -52 14Z", "url(#hide)", stroke="#ff9a50", stroke_width=1.2) + line("M42 6Q12 16 -28 8", "#ffd23c", 2) + "".join(circle(x, -13, 8, "#ffd23c") + circle(x, -13, 6, "#1a0c0c") + circle(x + 2, -15, 1.8, "#fff") for x in (4, -22)) + oval(-40, 2, 7, 4, "#ffd23c") + oval(26, -6, 6, 3, "#ffd23c")
    body += group(head, 462, 170, -4, .95)
    save("stoker_salamander", defs, body)


def gemini_comedy_and_tragedy():
    """Two Reviews: one bow, roses and tomatoes."""
    defs = (grad("sky", [(0, "#1c0a1c", 1), (1, "#4a1a34", 1)]) + grad("cloth", [(0, "#8a2a50", 1), (1, "#380c26", 1)]) + grad("gold", GOLD) + grad("silver", [(0, "#ffffff", 1), (0.5, "#c4c8d8", 1), (1, "#6a6e88", 1)])
            + grad("floor", [(0, "#c08a50", 1), (1, "#4a2a20", 1)]) + grad("beam", [(0, "#fff4d0", 0.7), (1, "#fff4d0", 0)]) + glow("lit", "#fff0c0", 0.9))
    body = "".join(path(f"M{x} -4Q{x + 14} 90 {x} 170H{x + 34}Q{x + 24} 90 {x + 34} -4Z", "url(#cloth)", opacity=1 if i % 2 else .82) for i, x in enumerate(range(-10, 640, 32)))
    body += path("M0 200V158H640V200Z", "url(#floor)") + "".join(line(f"M{320 + x * .6:.0f} 158L{320 + x * 1.3:.0f} 200", "#5a3424", 1.2) for x in range(-520, 540, 52))
    body += path("M230 0H290L340 164H130Z", "url(#beam)") + path("M350 0H410L510 164H300Z", "url(#beam)") + circle(320, 90, 190, "url(#lit)", opacity=0.6)
    body += "".join(path(f"M{x} -4H{x + 80}Q{x + 74} 26 {x + 40} 30Q{x + 6} 26 {x} -4Z", "#a83a60", stroke="url(#gold)", stroke_width=3) for x in range(0, 640, 80))
    shape = "M-46 -44Q0 -62 46 -44Q56 0 34 36Q18 58 0 60Q-18 58 -34 36Q-56 0 -46 -44Z"
    joy = path(shape, "url(#gold)", stroke="#6a3a14", stroke_width=2) + "".join(path(f"M{s * 10} -14Q{s * 22} -32 {s * 36} -14Q{s * 22} -20 {s * 10} -14Z", "#2a0e14") + line(f"M{s * 8} -30Q{s * 22} -44 {s * 40} -30", "#8a5a1c", 3) + circle(s * 30, 10, 7, "#f0a060", opacity=0.5) for s in (-1, 1)) + path("M-27 12Q0 28 27 12Q22 44 0 46Q-22 44 -27 12Z", "#2a0e14") + path("M-22 17Q0 30 22 17L20 24Q0 36 -20 24Z", "#fff8e0")
    woe = path(shape, "url(#silver)", stroke="#3a3c54", stroke_width=2) + "".join(path(f"M{s * 10} -12Q{s * 24} -6 {s * 36} -16Q{s * 30} 4 {s * 10} -12Z", "#141428") + line(f"M{s * 6} -36Q{s * 20} -34 {s * 40} -24", "#5a5e78", 3) for s in (-1, 1)) + path("M-24 40Q-16 14 0 14Q16 14 24 40Q14 28 0 28Q-14 28 -24 40Z", "#141428") + path("M-26 -2Q-34 12 -26 16Q-18 12 -26 -2Z", "#ffffff") + path("M28 6Q21 18 28 22Q35 18 28 6Z", "#ffffff")
    ribbon = lambda c, f: "".join(path(f"M{f * 44} -30Q{f * (70 + i * 14)} {-20 + i * 20} {f * (58 + i * 10)} {24 + i * 16}Q{f * (90 + i * 8)} {30 + i * 20} {f * (78 + i * 16)} {56 + i * 14}", "none", stroke=c, stroke_width=5 - i, stroke_linecap="round") for i in range(2))
    body += group(ribbon("#e8b04a", -1) + joy, 258, 92, -10, 1.12) + group(ribbon("#c8ccdc", 1) + woe, 384, 98, 10, 1.12)
    def rose(x, y, t):
        return group(line("M0 6Q4 20 -4 36", "#4a7a48", 3) + leaf(0, 20, 14, 30, "#4a7a48") + circle(0, 0, 9, "#f0a0b8") + path("M-7 0Q0 -8 7 0Q0 7 -4 2Q0 -2 3 1", "none", stroke="#a84a70", stroke_width=2), x, y, t)
    body += rose(170, 172, 70) + rose(214, 184, 100) + rose(122, 180, 60) + rose(262, 178, 80)
    body += "".join(path(f"M{x - 16} {y + 5}q4 -9 12 -7q8 -8 15 1q10 2 5 8q-14 5 -32 -2z", "#e07838") + circle(x, y - 2, 8, "#f08a40") + path(f"M{x - 5} {y - 9}l5 3l5 -3l-2 5h-6z", "#5a8a48") for x, y in [(404, 178), (456, 170), (500, 186), (544, 174)])
    save("gemini_comedy_and_tragedy", defs, body)


def broadside_nutcracker():
    """The Mouse War: twelve tin soldiers reported. Eleven, now."""
    defs = (grad("sky", [(0, "#1a1430", 1), (0.7, "#4a2a4a", 1), (1, "#8a4a4a", 1)]) + grad("gold", GOLD) + glow("lit", "#ffe0a0", 0.9) + grad("floor", [(0, "#a8744a", 1), (1, "#3a2220", 1)]) + grad("fur", [(0, "#a8a0a8", 1), (1, "#544c58", 1)]) + grad("tree", [(0, "#4a7a5a", 1), (1, "#1c3a30", 1)]))
    # Under the tree at night: lights, ribbons, and a battle.
    body = box(0, 0, 640, 156, "#2c1e3c", opacity=0.5) + "".join(box(x, 0, 14, 156, "#3c2a4c", opacity=0.6) for x in range(0, 640, 42)) + circle(320, 60, 240, "url(#lit)", opacity=0.8)
    body += path("M320 -90L470 96Q440 88 424 100Q400 90 376 104Q348 92 320 106Q292 92 264 104Q240 90 216 100Q200 88 170 96Z", "url(#tree)") + "".join(circle(x, y, 9, "url(#lit)") + circle(x, y, 4.5, c) for x, y, c in [(224, 78, "#ffd060"), (258, 48, "#e090d0"), (282, 84, "#ffb060"), (320, 40, "#ffd060"), (344, 78, "#e090d0"), (380, 52, "#ffd060"), (410, 84, "#ffb060"), (300, 14, "#ffb060"), (350, 14, "#e090d0")])
    body += box(309, 98, 22, 40, "#4a2c20") + path("M0 200V150H640V200Z", "url(#floor)") + "".join(line(f"M{320 + x * .7:.0f} 150L{320 + x * 1.5:.0f} 200", "#4a2a20", 1.2) for x in range(-460, 480, 58))
    def soldier(x, y, k=1.0):
        s = box(-7, -24, 6, 24, "#f4ecdc") + box(1, -24, 6, 24, "#f4ecdc") + box(-9, -50, 18, 28, "#7a3a80", 2) + line("M-7 -46L7 -28M7 -46L-7 -28", "#fff4dc", 2) + circle(0, -56, 7, "#f0c8a0") + box(-7.5, -80, 15, 21, "#241a2c", 3) + box(-7.5, -64, 15, 3, "url(#gold)") + circle(0, -83, 4, "#f0a040") + line("M11 -20V-74", "#c8ccd8", 2.4) + box(-11, -3, 22, 4, "#5a7a50", 1)
        return group(s, x, y, 0, k)
    body += "".join(soldier(x, y, k) for x, y, k in [(40, 160, .62), (76, 160, .62), (112, 160, .62), (148, 160, .62), (20, 178, .8), (66, 180, .8), (112, 180, .8), (158, 180, .8), (34, 200, .95), (92, 200, .95), (150, 200, .95)])
    body += group(soldier(0, 0, .8), 206, 194, -84)
    # The cannon and what it fires.
    gun = path("M-58 -14L44 -22Q54 -18 54 -4Q54 10 44 14L-58 10Q-70 -2 -58 -14Z", "url(#gold)", stroke="#5a3414", stroke_width=2) + "".join(path(f"M{x} -20V12", "none", stroke="#7a3a80", stroke_width=6) for x in (-40, -8, 30)) + path("M-66 10L10 8L-4 34H-80Z", "#7a3a80", stroke="#3a1a40", stroke_width=1.6) + circle(-22, 26, 22, "#f4ecdc", stroke="#7a3a80", stroke_width=5) + "".join(group(line("M0 0V-20", "#7a3a80", 4), -22, 26, 60 * i) for i in range(6)) + circle(-22, 26, 5, "url(#gold)")
    body += group(gun, 306, 146, -8, .95)
    nut = path("M0 -11Q11 -8 10 2Q8 11 0 12Q-8 11 -10 2Q-11 -8 0 -11Z", "url(#gold)", stroke="#6a4014", stroke_width=1.2) + line("M0 -10V11M-5 -7Q-3 0 -5 8M5 -7Q3 0 5 8", "#8a5a1c", 1.4)
    body += "".join(circle(x, y, 8 + i * 3, "#fff0e0", opacity=0.5) for i, (x, y) in enumerate([(372, 130), (386, 122), (400, 128)])) + "".join(group(nut, x, y, t) for x, y, t in [(428, 98, 30), (274, 184, 20), (258, 188, -30), (292, 190, 70)])
    # The mouse, with a paper crown and a fork.
    mouse = path("M42 32Q70 40 82 14Q88 -4 72 -8", "none", stroke="#d890a0", stroke_width=4, stroke_linecap="round") + path("M-22 40Q-34 0 -8 -14Q22 -24 40 4Q50 26 44 40Z", "url(#fur)") + circle(-18, -34, 15, "url(#fur)") + circle(-18, -34, 9, "#e8a8b8") + circle(18, -40, 15, "url(#fur)") + circle(18, -40, 9, "#e8a8b8") + path("M-42 -10Q-34 -34 0 -34Q28 -32 26 -10Q18 8 -12 6Q-34 4 -42 -10Z", "url(#fur)") + circle(-42, -9, 4, "#3a2030") + circle(-18, -16, 3.6, "#18101c") + circle(-17, -17, 1.2, "#ffffff") + line("M-34 -4L-54 0M-34 -8L-54 -12", "#e8e0e8", 1.2) + path("M-12 -34L-14 -56L-4 -46L4 -60L10 -46L22 -54L18 -34Z", "url(#gold)") + line("M-40 40V-60M-48 -60V-76M-40 -60V-76M-32 -60V-76M-48 -60H-32", "#c8ccd8", 3)
    body += group(mouse, 512, 152, 0, 1.0) + "".join(group(circle(-7, -8, 6, "#7a7280") + circle(5, -9, 6, "#7a7280") + oval(0, 0, 13, 9, "#7a7280") + circle(-9, -1, 1.6, "#18101c") + circle(-13, 2, 1.8, "#e8a8b8"), x, y, 0, k) for x, y, k in [(586, 156, .8), (616, 158, .8), (582, 186, 1.1), (622, 188, 1.1), (462, 190, 1.0)])
    save("broadside_nutcracker", defs, body)


def airlock_moon_gate():
    """The Closed Garden: open to anyone who leaves their friends outside."""
    defs = (grad("sky", [(0, "#141a34", 1), (0.7, "#3a3a5e", 1), (1, "#7a6a88", 1)]) + ball("moon", "#fffef4", "#f8ecc8", "#c8b088", 0.45, 0.4) + glow("halo", "#fff0d0", 0.9) + grad("wall", [(0, "#f4eee4", 1), (1, "#b0a4a8", 1)]) + grad("ring", [(0, "#ffffff", 1), (1, "#948a98", 1)], 0, 0, 1, 1)
            + grad("path", [(0, "#d8d0cc", 1), (1, "#6a6278", 1)]) + grad("tile", [(0, "#4a4458", 1), (1, "#1e1a2a", 1)]) + grad("mist", [(0, "#fff4e8", 0), (1, "#fff4e8", 0.5)]) + glow("lamp", "#ffd890", 1.0))
    # Inside: the moon, a far hill, still water.
    body = stars(93, 60) + circle(320, 80, 150, "url(#halo)") + circle(334, 70, 52, "url(#moon)") + "".join(oval(x, y, a, b, "#dcc8a0", opacity=0.6) for x, y, a, b in [(318, 54, 11, 8), (352, 66, 8, 7), (326, 86, 13, 8), (356, 92, 6, 5)])
    body += path("M210 140Q260 108 300 124Q350 96 430 138V160H210Z", "#4a4a70") + box(220, 134, 200, 30, "#6a7098") + "".join(line(f"M{320 - w} {y}H{334 + w}", "#fff0d0", 1.6, opacity=0.7) for y, w in [(140, 34), (146, 22), (152, 40)]) + box(210, 128, 220, 34, "url(#mist)")
    # The wall with its round gate.
    wall = "M0 34H640V172H0Z M320 10A84 84 0 1 0 320.1 178A84 84 0 1 0 320 10Z"
    body += path(wall, "url(#wall)", fill_rule="evenodd") + path("M0 34H640V26H0Z", "#5a4a50")
    body += "".join(path(f"M{x} 34V24Q{x + 8} 14 {x + 16} 24V34Z", "url(#tile)") for x in range(0, 640, 16) if not 234 < x < 398) + box(0, 34, 640, 5, "#8a7a80")
    body += circle(320, 94, 87, "none", stroke="url(#ring)", stroke_width=13) + circle(320, 94, 94, "none", stroke="#6a6070", stroke_width=1.6) + circle(320, 94, 80, "none", stroke="#6a6070", stroke_width=1.6) + "".join(line("M{:.1f} {:.1f}L{:.1f} {:.1f}".format(*polar(320, 94, 80, d), *polar(320, 94, 94, d)), "#6a6070", 1.4) for d in range(0, 360, 20))
    # Fan windows, lanterns, a pale stone path that stops at a rope.
    for s in (-1, 1):
        body += group(path("M-34 14Q0 -28 34 14L20 26Q0 4 -20 26Z", "#3a3a5e", stroke="#6a5a64", stroke_width=3) + line("M0 -7V13M-17 1L-10 19M17 1L10 19", "#6a5a64", 2), 320 + s * 172, 84) + circle(320 + s * 118, 92, 38, "url(#lamp)") + line(f"M{320 + s * 118} 44V76", "#5a4a50", 2) + path(f"M{320 + s * 118 - 11} 78H{320 + s * 118 + 11}Q{320 + s * 118 + 17} 92 {320 + s * 118 + 11} 106H{320 + s * 118 - 11}Q{320 + s * 118 - 17} 92 {320 + s * 118 - 11} 78Z", "#fff0c8") + box(320 + s * 118 - 10, 74, 20, 4, "#5a4a50") + box(320 + s * 118 - 10, 106, 20, 4, "#5a4a50")
    body += path("M0 200V168H640V200Z", "#4a4660") + path("M266 172H374L430 200H210Z", "url(#path)") + "".join(oval(x, y, a, a * .28, "#8a8298", opacity=0.6) for x, y, a in [(300, 180, 14), (338, 184, 16), (276, 192, 16), (318, 196, 14), (366, 194, 15)]) + "".join(box(x - 3, 146, 6, 38, "#5a3a3c", 2) + circle(x, 145, 5, "#e0b060") for x in (250, 390)) + line("M250 152Q320 178 390 152", "#c88a50", 4)
    # The plum branch lies across it all.
    body += path("M640 20Q560 30 500 18Q430 6 372 34Q330 54 280 50Q330 62 376 44Q432 22 496 32Q560 44 640 40Z", "#3a2630") + line("M470 18Q440 -2 420 -8M420 22Q396 48 400 70M356 42Q340 30 330 14M540 28Q520 50 526 68", "#3a2630", 4)
    r = random.Random(12)
    spots = [(284, 50), (330, 16), (344, 32), (372, 38), (400, 68), (402, 50), (424, 20), (450, 14), (432, -2), (486, 26), (526, 66), (524, 50), (546, 32), (590, 30), (310, 54)]
    body += "".join(group(around(5, circle(0, -5.5, 4.6, "#ffd8dc")) + circle(0, 0, 2.6, "#d87890"), x, y, r.uniform(0, 72), r.uniform(.9, 1.3)) for x, y in spots) + "".join(oval(r.uniform(180, 520), r.uniform(60, 196), 3.4, 2, "#ffd8dc", opacity=0.9) for _ in range(26))
    save("airlock_moon_gate", defs, body)


def retrograde_ouroboros():
    """Almost Full: ten thousand years into the meal."""
    defs = (grad("sky", [(0, "#0e0a1e", 1), (0.6, "#2e1c44", 1), (1, "#5a3448", 1)]) + grad("bronze", [(0, "#ffd890", 1), (0.5, "#b87a34", 1), (1, "#5a3014", 1)]) + glow("lit", "#c89aff", 0.7) + glow("eye", "#ffe070", 1.0) + ball("world", "#e8d8c0", "#8a6a8a", "#2a1a3c") + grad("sand", [(0, "#8a5a48", 1), (1, "#2a1828", 1)]))
    r = random.Random(3)
    body = stars(94, 120, "#f0e0ff") + circle(320, 96, 230, "url(#lit)")
    # The small world inside the ring.
    body += circle(320, 102, 32, "url(#world)") + path("M289 96Q320 88 351 96M290 110Q320 118 350 110", "none", stroke="#f4e4cc", stroke_width=3, opacity=0.4) + "".join(oval(x, y, a, b, "#4a3450", opacity=0.5) for x, y, a, b in [(308, 84, 6, 4), (334, 110, 7, 4), (330, 90, 4, 3)])
    n = 60
    pts = [polar(320, 102, 72, 24 + 328 * i / n) for i in range(n + 1)]
    wide = [2.5 + 15 * min(1, (n - i) / n * 1.7) ** .8 for i in range(n + 1)]
    body += taper(pts, wide, "url(#bronze)", stroke="#3a1c10", stroke_width=2)
    # Scales: bone and violet, in rows along the back.
    for i in range(1, n - 3):
        (x, y), w = pts[i], wide[i]
        t = 24 + 328 * i / n
        body += group(path(f"M{-w * .72:.1f} -3Q0 {w * .5:.1f} {w * .72:.1f} -3L0 -7Z", ["#f0e0c0", "#5a2a6a", "#d89a48"][i % 3], opacity=0.85), x, y, t + 90)
    hx, hy = pts[0]
    head = path("M-24 -4Q-26 -22 -4 -27Q24 -28 38 -12Q46 -2 40 4L8 6Q-16 8 -24 -4Z", "url(#bronze)", stroke="#3a1c10", stroke_width=2) + path("M-18 6L8 10L38 12Q38 22 18 24Q-10 24 -18 6Z", "#a86a30", stroke="#3a1c10", stroke_width=2) + "".join(path(f"M{x} 4l3 9l4 -9z", "#fff8e8") for x in (12, 28)) + circle(8, -13, 13, "url(#eye)") + oval(8, -13, 6, 5, "#ffe070") + oval(8, -13, 1.6, 4.6, "#1a0c14") + line("M-2 -21Q10 -25 20 -17", "#5a2a18", 3) + path("M-24 -8Q-38 -20 -50 -16Q-40 -10 -28 2Z", "#5a2a6a")
    body += group(head, hx - 12, hy - 2, 16, "-0.92 0.92")
    # Rings of years in the sand below, one for each thousand.
    body += path("M0 200V182Q160 170 320 180Q480 170 640 182V200Z", "url(#sand)")
    for s in (-1, 1):
        for i in range(5):
            x = 320 + s * (134 + i * 38)
            y = 98 + 8 * i
            body += circle(x, y, 15 - i * 2, "none", stroke="url(#bronze)", stroke_width=3.4 - i * .4, stroke_dasharray=f"{(15 - i * 2) * 5.4:.0f} 40", opacity=0.9 - i * .13) + circle(x, y, 2.2, "#f0e0c0", opacity=0.8 - i * .1)
    save("retrograde_ouroboros", defs, body + "".join(spark(*p) for p in [(180, 40, 9), (462, 34, 10), (560, 60, 7), (84, 70, 8)]))


def launchpad_turtle_island():
    """The Island Turned Its Head: the anchor was already down."""
    defs = (grad("sky", [(0, "#f0a878", 1), (0.6, "#ffe0b0", 1), (1, "#fff4d8", 1)]) + grad("sea", [(0, "#4aa8a8", 1), (1, "#124a58", 1)]) + grad("shell", [(0, "#8a9a58", 1), (1, "#4a4a30", 1)]) + grad("skin", [(0, "#b8a878", 1), (1, "#6a6048", 1)]) + grad("deep", [(0, "#4aa8a8", 0.2), (1, "#0c3a48", 0.9)]) + glow("sun", "#fff8e0", 1.0))
    body = circle(180, 84, 150, "url(#sun)") + circle(180, 84, 22, "#fffbe8") + "".join(cloud(x, y, k, "#fff4e4", .85) for x, y, k in [(70, 42, .7), (470, 30, .6), (580, 58, .8)]) + "".join(bird(x, y, .5, "#7a5a50", t) for x, y, t in [(250, 30, 6), (276, 22, -4), (222, 44, 0)])
    body += box(0, 122, 640, 80, "url(#sea)")
    # Below the line: flippers and the great dark body.
    body += path("M210 126Q170 150 120 190Q190 186 246 140Z M400 132Q440 160 430 198Q480 180 456 130Z M250 126Q320 196 440 126Z", "#5a5a40", opacity=0.75)
    # The shell is the island.
    body += path("M196 128Q214 70 290 56Q370 46 428 82Q458 104 462 128Q330 142 196 128Z", "url(#shell)", stroke="#3a3a24", stroke_width=2)
    body += "".join(path(d, "none", stroke="#3a3a24", stroke_width=2, opacity=0.7) for d in ("M262 64L272 92L250 120M272 92L322 96L342 60M322 96L330 130M322 96L380 92L404 72M380 92L398 126", "M210 100L250 120M398 126L440 100"))
    body += "".join(oval(x, y, a, b, "#a8b868", opacity=0.8) for x, y, a, b in [(300, 74, 16, 6), (360, 74, 14, 5), (288, 108, 14, 5), (352, 112, 18, 5), (420, 104, 12, 4)])
    # Hut, palms, a lookout of driftwood.
    body += box(296, 34, 34, 26, "#c89a60") + path("M288 38L313 14L338 38Z", "#e8c880") + "".join(line(f"M{x} 36L{313 + (x - 313) * .3:.0f} 18", "#b08a50", 1.2) for x in (296, 304, 313, 322, 330)) + box(306, 44, 11, 16, "#5a3a28") + box(321, 43, 6, 6, "#fff0a0")
    def palm(x, y, h, lean, k=1.0):
        out = path(f"M{x - 3} {y}Q{x + lean * .3:.0f} {y - h * .5:.0f} {x + lean} {y - h}", "none", stroke="#8a6440", stroke_width=5 * k, stroke_linecap="round")
        return out + group("".join(path(f"M0 0Q{math.cos(a) * 20:.0f} {math.sin(a) * 20 - 12:.0f} {math.cos(a) * 36:.0f} {math.sin(a) * 20 + 6:.0f}Q{math.cos(a) * 18:.0f} {math.sin(a) * 16 - 4:.0f} 0 0Z", c) for a, c in zip((-.4, .3, 1.2, 2.0, 2.9, 3.6, 4.7), ("#5a8a48", "#6a9a50", "#4a7a40") * 3)) + circle(-3, 3, 3.4, "#6a4028") + circle(4, 3, 3.4, "#6a4028"), x + lean, y - h, 0, k)
    body += palm(368, 62, 46, 12) + palm(268, 66, 34, -10, .8) + palm(402, 78, 30, 10, .7)
    # The head comes up and looks at the boat.
    head = path("M60 30Q30 34 10 20Q-26 18 -40 2Q-46 -18 -26 -30Q-2 -40 18 -24Q36 -14 66 -2Z", "url(#skin)", stroke="#4a4430", stroke_width=2) + path("M-40 2Q-26 10 -8 6", "none", stroke="#4a4430", stroke_width=2.4, stroke_linecap="round") + oval(-16, -14, 7, 8, "#fff8e4") + circle(-19, -13, 4, "#2a2418") + circle(-20, -15, 1.4, "#fff") + line("M-28 -24Q-16 -30 -6 -22", "#4a4430", 3) + "".join(oval(x, y, 4, 3, "#8a7c56") for x, y in [(8, -14), (18, -6), (6, 2), (24, 8), (38, 10), (40, 0)]) + "".join(line(f"M{x} {y}q4 6 1 12", "#6a9a50", 2) for x, y in [(20, 20), (34, 24), (48, 26)])
    body += group(head, 178, 108, 6, 1.12)
    boat = path("M-26 0H26L18 13H-18Z", "#8a4a3a") + line("M-26 1H26", "#ffe0b0", 2) + line("M0 0V-42", "#5a3a30", 2.4) + path("M2 -40L24 -6H2Z", "#fff8e8") + path("M-2 -34L-16 -6H-2Z", "#f4e0c8") + circle(-12, -4, 3, "#3a2a3a") + line("M-12 -8L-16 -15M-12 -8L-8 -15", "#3a2a3a", 1.6)
    body += group(boat, 92, 132, -5) + line("M108 142Q122 164 128 184", "#e8d8b0", 1.4, stroke_dasharray="3 3") + path("M128 178v14m-7 -5q7 8 14 0m-10 -9h6", "none", stroke="#e8d8b0", stroke_width=2.4)
    body += box(0, 140, 640, 60, "url(#deep)", opacity=0.6) + "".join(waves(y, "#e8fff4", l, 5, 1.8, s, opacity=o) for y, l, s, o in [(134, 44, 0, .8), (154, 60, 16, .45), (178, 80, 30, .3)])
    save("launchpad_turtle_island", defs, body)


def compactor_mimic():
    """Do Not Open: the lock was for your safety."""
    defs = (grad("sky", [(0, "#140e1c", 1), (1, "#3a2438", 1)]) + grad("oak", [(0, "#8a5834", 1), (1, "#3a2014", 1)]) + grad("iron", [(0, "#8a8a9a", 1), (1, "#34323e", 1)]) + glow("gold", "#ffd050", 1.0) + glow("eye", "#ffe860", 1.0) + grad("coin", GOLD) + grad("tongue", [(0, "#b878e0", 1), (1, "#5a2a8a", 1)]) + grad("floor", [(0, "#5a4a54", 1), (1, "#1e1620", 1)]))
    r = random.Random(6)
    body = "".join(box(x + (row % 2) * 32 - 32, row * 24, 62, 22, r.choice(["#2c2030", "#342638", "#261c2a"]), 2) for row in range(7) for x in range(0, 700, 64)) + "".join(path(f"M{x} 0H{x + 46}V120Q{x + 23} 96 {x} 120Z", "#1a121e", opacity=0.8) for x in (70, 524))
    body += path("M0 200V158H640V200Z", "url(#floor)") + circle(320, 108, 220, "url(#gold)", opacity=0.75) + oval(320, 182, 150, 12, "#0e080e", opacity=0.7)
    # Lid up, eyes in the dark of it.
    body += path("M214 92Q206 22 320 14Q434 22 426 92Z", "url(#oak)", stroke="#1a0e0c", stroke_width=3) + "".join(path(f"M{320 + s * 62 - 9} 92Q{320 + s * 58 - 9} 30 {320 + s * 48 - 7} 22H{320 + s * 48 + 7}Q{320 + s * 58 + 9} 30 {320 + s * 62 + 9} 92Z", "url(#iron)") for s in (-1, 1)) + path("M224 94Q230 50 320 44Q410 50 416 94Z", "#120810")
    body += "".join(circle(320 + s * 38, 70, 24, "url(#eye)") + path(f"M{320 + s * 22} 76Q{320 + s * 32} 56 {320 + s * 56} 62Q{320 + s * 52} 82 {320 + s * 22} 76Z", "#ffe860") + oval(320 + s * 39, 70, 2.4, 8, "#1a0c0c") for s in (-1, 1))
    body += path("M226 96H414L408 122H232Z", "#ffb838") + "".join(oval(r.uniform(240, 400), r.uniform(100, 118), 9, 4.5, "url(#coin)", stroke="#8a5a1c", stroke_width=1) for _ in range(40)) + spark(276, 98, 10) + spark(372, 102, 8)
    body += "".join(path(f"M{x - 8} 88L{x} {112 if i % 2 else 106}L{x + 8} 88Z", "#fff6e0", stroke="#a89878", stroke_width=1) for i, x in enumerate(range(232, 414, 16)))
    body += path("M300 116Q316 108 334 116Q340 150 366 162Q400 174 420 160Q436 150 446 162Q452 178 430 184Q388 194 350 180Q306 160 300 116Z", "url(#tongue)", stroke="#3a1a5a", stroke_width=2) + path("M318 118Q326 152 362 172Q396 182 424 172", "none", stroke="#e0b0ff", stroke_width=3, opacity=0.6)
    box_ = path("M216 122H424L418 184H222Z", "url(#oak)", stroke="#1a0e0c", stroke_width=3) + "".join(line(f"M220 {y}H420", "#2a1610", 2) for y in (142, 162)) + "".join(box(x, 120, 18, 65, "url(#iron)", 1) + "".join(circle(x + 9, y, 2.4, "#c8c8d8") for y in (130, 152, 174)) for x in (248, 374))
    body = body.replace(path("M300 116Q316 108 334 116Q340 150 366 162Q400 174 420 160Q436 150 446 162Q452 178 430 184Q388 194 350 180Q306 160 300 116Z", "url(#tongue)", stroke="#3a1a5a", stroke_width=2), box_ + "".join(path(f"M{x - 8} 126L{x} {104 if i % 2 else 110}L{x + 8} 126Z", "#fff6e0", stroke="#a89878", stroke_width=1) for i, x in enumerate(range(240, 414, 16))) + path("M300 116Q316 108 334 116Q340 150 366 162Q400 174 420 160Q436 150 446 162Q452 178 430 184Q388 194 350 180Q306 160 300 116Z", "url(#tongue)", stroke="#3a1a5a", stroke_width=2))
    # The key, the last hat, and a trail of coins that lead here.
    body += group(circle(0, 0, 10, "none", stroke="url(#iron)", stroke_width=5) + path("M10 -2H44V10H38V4H32V8H27V2H10Z", "url(#iron)"), 488, 184, -12) + group(oval(0, 0, 34, 7, "#6a4a3a") + path("M-18 -2Q-16 -24 0 -22Q16 -24 18 -2Z", "#7a5a44") + path("M-18 -4Q0 2 18 -4L17 -9Q0 -3 -17 -9Z", "#c8843c"), 150, 180, -8)
    body += "".join(oval(x, y, 9, 4, "url(#coin)", stroke="#8a5a1c", stroke_width=1) for x, y in [(40, 190), (74, 178), (106, 192), (196, 190), (206, 178), (560, 188), (596, 178)])
    save("compactor_mimic", defs, body)


def flyby_hummingbird():
    """Twelve Hundred Beats: a minute of her heart, on one flower."""
    defs = (grad("sky", [(0, "#3a2a5a", 1), (0.6, "#9a5a8a", 1), (1, "#f0b8a0", 1)], 0, 0, 1, 1) + grad("wing", [(0, "#f4e8ff", 0.9), (1, "#b088e0", 0.35)], 0, 1, 0, 0) + grad("body", [(0, "#a878d8", 1), (0.5, "#6a7a8a", 1), (1, "#c87a40", 1)]) + grad("throat", [(0, "#ffd070", 1), (1, "#e07a3c", 1)]) + grad("bell", [(0, "#ffe8b0", 1), (0.5, "#ff9a5a", 1), (1, "#c8508a", 1)], 0, 0, 1, 0) + glow("lit", "#fff0d8", 0.9))
    body = circle(330, 90, 230, "url(#lit)") + dots(9, 60, ["#fff0e0", "#ffd0e8"], low=.2)
    # A heartbeat runs behind her from edge to edge.
    beat = "M0 112" + "".join(f"H{x}l5 -7l5 7h5l4 9l8 {-h}l8 {h + 16}l5 -18h6" for x, h in [(24, 44), (100, 52), (176, 60), (446, 60), (522, 52), (592, 44)]) + "H640"
    body += line(beat, "#ffe0f0", 6, opacity=0.25) + line(beat, "#fff4f8", 2.2, opacity=0.85)
    # Trumpet flowers on a vine from the right.
    body += line("M640 26Q560 14 500 40Q450 60 440 100M520 32Q540 80 580 110", "#5a7a58", 5) + "".join(leaf(x, y, l, t, "#6a8a60", "#3a5a40") for x, y, l, t in [(560, 24, 40, 60), (500, 40, 38, 200), (600, 24, 36, 100), (468, 58, 34, 150), (552, 82, 30, 20)])
    trumpet = path("M0 -5Q-40 -8 -58 -30Q-70 -22 -64 -6Q-74 2 -64 10Q-70 24 -56 30Q-40 8 0 5Z", "url(#bell)", stroke="#a83c70", stroke_width=1.4) + path("M-58 -28Q-50 0 -57 28Q-46 0 -58 -28Z", "#fff0c0") + "".join(line(f"M-54 {y}L-76 {y * 1.6:.0f}", "#ffe8b0", 1.6) + circle(-77, y * 1.6, 2.4, "#ffd040") for y in (-5, 1, 6))
    body += group(trumpet, 456, 92, 10, 1.0) + group(trumpet, 588, 116, -48, .8) + group(trumpet, 520, 40, -70, .55)
    # The bird: wings drawn six times over, because that is what you see.
    wings = ""
    for i, a in enumerate((-58, -36, -14, 10, 34, 56)):
        wings += group(path("M0 0Q-14 -40 -4 -86Q16 -98 22 -70Q24 -30 10 2Z", "url(#wing)", opacity=.34 + .10 * (i % 3)), 0, 0, a - 32)
    tail = "".join(group(path("M0 0Q-7 26 -4 52Q0 58 5 52Q8 26 4 0Z", c, stroke="#3a2a4a", stroke_width=1), -44, 26, t) for t, c in [(78, "#6a4a9a"), (64, "#c87a40"), (50, "#7a8a94"), (36, "#c87a40"), (22, "#6a4a9a")])
    bird_ = tail + path("M-52 32Q-46 0 -14 -16Q8 -28 26 -24Q40 -18 34 -4Q22 22 -14 34Q-38 42 -52 32Z", "url(#body)", stroke="#3a2a4a", stroke_width=1.6) + path("M8 -8Q26 -4 34 -8Q30 14 6 24Q-6 10 8 -8Z", "url(#throat)") + "".join(path(f"M{x} {y}q4 5 8 0", "none", stroke="#fff0b0", stroke_width=1.4) for x, y in [(12, 0), (20, 0), (10, 8), (18, 8), (10, 15)]) + "".join(path(f"M{x} {y}q-5 5 -10 1", "none", stroke="#e0c8f8", stroke_width=1.6) for x, y in [(-2, -10), (-12, -4), (-22, 4), (-32, 12), (-6, 2), (-16, 10), (-26, 18)]) + circle(22, -14, 4.6, "#18101c") + circle(23.5, -15.5, 1.6, "#ffffff") + path("M34 -14Q66 -10 94 2Q64 -4 34 -8Z", "#241a2c")
    body += group(bird_ + group(wings, -10, -8), 300, 84, -6, 1.02)
    body += "".join(oval(x, y, 3.6, 3, "#ffe070", opacity=.9) for x, y in [(410, 108), (404, 122), (398, 96), (386, 134)])
    save("flyby_hummingbird", defs, body)


def torpor_ghost_orchid():
    """Seven Years: everybody who saw it slept well."""
    defs = (grad("sky", [(0, "#101826", 1), (0.6, "#24343c", 1), (1, "#44545a", 1)]) + grad("petal", [(0, "#ffffff", 1), (0.6, "#efe6f4", 1), (1, "#b498c8", 1)]) + glow("lit", "#f0e0ff", 1.0) + ball("moon", "#ffffff", "#ece8dc", "#a8a898") + grad("mist", [(0, "#d8e8e8", 0), (1, "#d8e8e8", 0.5)]) + grad("bark", [(0, "#4a4a44", 1), (1, "#1a1c1e", 1)], 0, 0, 1, 0))
    body = stars(95, 50, "#e8f0f0")
    # Seven moons, one a year; the last one is full.
    for i in range(7):
        x, y = polar(320, 190, 262, -38 + 76 * i / 6, .66)
        body += circle(x, y, 12, "url(#moon)") + (circle(x - 1.5 - i * 3.6, y, 12.6, "#1b2933") if i < 6 else "")
    body += "".join(path(f"M{x} 200Q{x + b} 100 {x + b * 2} -10H{x + b * 2 + w}Q{x + b + w} 100 {x + w + 14} 200Z", "url(#bark)") for x, w, b in [(20, 44, 8), (110, 26, -6), (500, 28, 6), (572, 50, -8)]) + "".join(line(d, "#5a6a5c", 3) for d in ("M46 0Q60 60 40 120", "M592 10Q580 70 600 130", "M514 -4Q530 40 516 84"))
    body += circle(320, 98, 200, "url(#lit)", opacity=0.85)
    # Roots, no leaves, one flower that hangs on nothing.
    body += "".join(line(d, "#6a7a68", w) for d, w in [("M130 60Q200 84 250 66Q290 52 318 72", 6), ("M130 60Q170 110 230 112", 4), ("M200 82Q190 130 214 164", 3), ("M318 72Q330 60 326 80", 5), ("M250 66Q262 40 246 22", 3)])
    lip = path("M0 0Q-30 10 -34 36Q-22 34 -14 26Q-18 56 -44 88Q-10 74 0 40Q10 74 44 88Q18 56 14 26Q22 34 34 36Q30 10 0 0Z", "url(#petal)", stroke="#a888b8", stroke_width=1.2)
    side = path("M0 0Q-34 -30 -78 -24Q-92 -16 -84 -2Q-50 10 0 0Z", "url(#petal)", stroke="#a888b8", stroke_width=1.2) + "".join(line(d, "#9a6ab8", 1.3, opacity=0.7) for d in ("M-6 -2Q-40 -20 -78 -14", "M-8 0Q-40 -8 -78 -5", "M-8 -5Q-34 -26 -62 -22"))
    top = path("M0 0Q-18 -30 -8 -66Q0 -78 8 -66Q18 -30 0 0Z", "url(#petal)", stroke="#a888b8", stroke_width=1.2) + "".join(line(d, "#9a6ab8", 1.3, opacity=0.7) for d in ("M0 -4V-62", "M-3 -8Q-9 -34 -5 -56", "M3 -8Q9 -34 5 -56"))
    freck = "".join(circle(x, y, 1.6, "#e0a838") for x, y in [(-8, 14), (8, 14), (0, 20), (-16, 22), (16, 22), (-4, 30), (4, 30)])
    low = path("M0 0Q-34 10 -56 44Q-48 54 -38 48Q-16 28 0 0Z", "url(#petal)", stroke="#a888b8", stroke_width=1.2)
    body += group(top + both(low) + both(side) + lip + freck + oval(0, 2, 8, 10, "#fff4d0", stroke="#c89a50", stroke_width=1.4) + circle(0, 6, 3, "#8a4aa8"), 322, 88, 0, 1.12)
    # The people under it, all asleep.
    body += box(0, 140, 640, 60, "url(#mist)") + path("M0 200V182Q160 172 320 180Q480 172 640 182V200Z", "#1c2628")
    sleeper = path("M-26 4Q-30 -8 -14 -10Q6 -14 22 -4L30 4Z", c := "#0e1618") + circle(-24, -6, 6, c)
    body += "".join(group(sleeper, x, y, 0, f"{f} 1") for x, y, f in [(180, 182, 1), (246, 188, 1), (404, 188, -1), (470, 182, -1)]) + dots(3, 40, ["#ffffff", "#f0d8ff"], (180, 20, 470, 180))
    save("torpor_ghost_orchid", defs, body)


def tardigrade_pangolin():
    """Every Door Is Shut: a scale for each one, and a lock on every scale."""
    defs = (grad("sky", [(0, "#3a2a4e", 1), (0.55, "#c87a54", 1), (1, "#f8d490", 1)]) + grad("scale", [(0, "#ffd890", 1), (0.5, "#c07a3c", 1), (1, "#6a3a1c", 1)]) + grad("scale2", [(0, "#f0a868", 1), (0.5, "#a05a34", 1), (1, "#54281a", 1)]) + grad("dune", [(0, "#f0c080", 1), (1, "#a8623c", 1)]) + grad("dune2", [(0, "#d8945c", 1), (1, "#7a4032", 1)]) + glow("sun", "#fff0c0", 1.0) + glow("lit", "#ffe8a0", 1.0))
    body = stars(96, 40, "#ffe8d0") + circle(470, 92, 130, "url(#sun)") + circle(470, 92, 24, "#fff8e0")
    body += land([(0, 140), (120, 118), (260, 146), (420, 128), (560, 110), (640, 126)], "url(#dune2)") + land([(0, 172), (150, 158), (320, 176), (480, 160), (640, 170)], "url(#dune)")
    body += "".join(path(d, "none", stroke="#8a4c34", stroke_width=1.6, opacity=0.4) for d in ("M20 186Q120 170 210 184", "M440 178Q540 166 620 182", "M60 196Q140 184 220 194"))
    # Curled up tight: a ball of bronze doors.
    body += oval(320, 182, 118, 11, "#5a2c24", opacity=0.55) + circle(320, 102, 86, "#4a2418")
    door = lambda f, big: (path("M-17 -15Q0 -22 17 -15Q20 8 0 22Q-20 8 -17 -15Z", f, stroke="#3a1a10", stroke_width=1.6) + path("M-9 11V-6Q-9 -13 0 -13Q9 -13 9 -6V11Z", "#5a2e1c", stroke="#ffe0a0", stroke_width=1.1) + circle(0, -2, 2.1, "#ffe8a8") + path("M-1.2 -1H1.2L2 6H-2Z", "#ffe8a8"))
    for row, (dist, n, k) in enumerate([(72, 15, 1.0), (49, 11, .94), (27, 7, .86)]):
        for i in range(n):
            a = 360 * (i + .5 * (row % 2)) / n
            x, y = polar(320, 102, dist, a)
            body += group(door("url(#scale)" if (i + row) % 2 else "url(#scale2)", row), x, y, a, k)
    body += circle(320, 102, 14, "#4a2418") + circle(320, 102, 22, "url(#lit)", opacity=0.8) + path("M307 104Q320 92 334 102Q324 100 319 104Q316 108 307 104Z", "#f4e0c0", stroke="#3a1a10", stroke_width=1.2) + line("M311 102q4 3 8 0", "#3a1a10", 1.6)
    # The tip of the tail, some bells, and a long line of keys that didn't fit.
    body += path("M240 142Q214 176 262 184Q330 194 388 178Q340 182 286 168Q262 160 262 146Z", "url(#scale)", stroke="#3a1a10", stroke_width=1.6) + "".join(path(f"M{x} {y}q10 -4 14 4", "none", stroke="#5a2e1c", stroke_width=2) for x, y in [(248, 160), (266, 170), (288, 174), (312, 178), (336, 180)])
    key = circle(0, 0, 8, "none", stroke="#e8c070", stroke_width=4) + path("M8 -2H34V8H29V3H24V7H20V2H8Z", "#e8c070")
    body += "".join(group(key, x, y, t, k) for x, y, t, k in [(92, 178, 20, .9), (140, 188, -30, .8), (188, 176, 70, .7), (446, 184, 10, .9), (506, 176, -50, .8), (556, 188, 30, .9), (604, 178, -10, .7)])
    body += group(path("M-3 0V-34Q-3 -44 -16 -42V-26Q-16 -18 -3 -16M3 -8V-26Q14 -28 14 -40", "none", stroke="#6a7a50", stroke_width=8, stroke_linecap="round"), 60, 164) + group(path("M0 0V-28M0 -10H10V-22M0 -4H-10V-16", "none", stroke="#6a7a50", stroke_width=7, stroke_linecap="round"), 588, 156)
    save("tardigrade_pangolin", defs, body)


def matriarch_coral_reef():
    """She Raised The Reef: four hundred kinds of fish, one by one."""
    defs = (grad("sky", [(0, "#3ab8c0", 1), (0.6, "#146078", 1), (1, "#0a2a40", 1)]) + grad("shaft", [(0, "#e0fff4", 0.4), (1, "#e0fff4", 0)]) + grad("stone", [(0, "#a8a498", 1), (1, "#4a5058", 1)]) + grad("fan", [(0, "#ffb060", 1), (1, "#d8607a", 1)]) + grad("fan2", [(0, "#d8a0f0", 1), (1, "#7a3ea0", 1)]) + grad("sand", [(0, "#e8d8b0", 1), (1, "#7a8a80", 1)]) + glow("pearl", "#fff4e0", 1.0))
    body = shafts() + bubbles(12, 50)
    def fan(x, y, k, fill, turn=0):
        out = path("M0 0Q-60 -14 -66 -58Q-58 -92 -30 -90Q-4 -104 24 -92Q58 -88 62 -54Q56 -14 0 0Z", fill, opacity=0.5)
        for a in range(-60, 61, 15):
            out += line(f"M0 0Q{math.sin(math.radians(a)) * 34:.0f} {-math.cos(math.radians(a * .6)) * 50:.0f} {math.sin(math.radians(a)) * 66:.0f} {-math.cos(math.radians(a)) * 84 - 6:.0f}", fill, 3.4)
        return group(out + "".join(path(f"M{-w} {-y0}Q0 {-y0 - 14} {w} {-y0}", "none", stroke=fill, stroke_width=2) for w, y0 in [(18, 30), (34, 50), (50, 66)]), x, y, turn, k)
    # Her head is the reef: stone brow, fan coral ears, branching tusks.
    body += fan(290, 108, 1.2, "url(#fan2)", -58) + fan(350, 108, 1.2, "url(#fan)", 58)
    body += path("M262 66Q280 26 320 26Q360 26 378 66Q388 100 360 122Q352 150 350 176Q352 196 330 198Q306 198 304 184Q312 182 318 184Q324 180 318 160Q306 136 290 122Q254 100 262 66Z", "url(#stone)", stroke="#2c3844", stroke_width=2)
    body += "".join(path(f"M{300 - i} {130 + i * 11}Q{326} {138 + i * 11} {350 + i * .3:.0f} {130 + i * 11}", "none", stroke="#3a444e", stroke_width=2, opacity=0.6) for i in range(5)) + "".join(path(f"M{320 + s * 20} 74Q{320 + s * 34} 62 {320 + s * 46} 76Q{320 + s * 34} 86 {320 + s * 20} 74Z", "#1c2830") + circle(320 + s * 33, 75, 5, "#ffd890") + circle(320 + s * 32, 73, 1.6, "#ffffff") for s in (-1, 1))
    tusk = line("M0 0Q-10 30 -34 40Q-52 44 -62 30M-22 34Q-26 48 -40 56M-44 42Q-54 50 -66 48M-12 22Q-26 24 -34 18", "#fff4e8", 7)
    body += group(tusk, 288, 122) + group(tusk, 352, 122, 0, "-1 1")
    body += "".join(group(around(7, oval(0, -5, 2.4, 5, c)) + circle(0, 0, 2.6, "#fff0b0"), x, y, 0, k) for x, y, k, c in [(300, 42, 1.3, "#ff9a70"), (340, 38, 1.0, "#e0a0f0"), (322, 54, .9, "#ffd070"), (278, 92, .9, "#ffd070"), (364, 94, 1.1, "#ff9a70")]) + "".join(path(f"M{x - s} {y}L{x - s * .4:.1f} {y - s}H{x + s * .4:.1f}L{x + s} {y}Z", "#e8e4d8", stroke="#4a5058", stroke_width=1) for x, y, s in [(318, 34, 6), (270, 74, 5), (372, 74, 5), (330, 106, 4)])
    body += land([(0, 176), (140, 168), (250, 186), (420, 188), (520, 168), (640, 178)], "url(#sand)")
    # The rest of the family.
    body += "".join(path(f"M{x} 190" + "".join(f"M{x} 190Q{x + a * .3:.0f} {190 - h * .6:.0f} {x + a} {190 - h}" for a, h in [(-26, 40), (-10, 58), (8, 50), (24, 36)]), "none", stroke=c, stroke_width=8, stroke_linecap="round") for x, c in [(60, "#f08a60"), (566, "#c070d8")]) + "".join(oval(x, y, w, h, c) + "".join(line(f"M{x - w * .7 + i * w * .35:.0f} {y - h * .3:.0f}q4 {h * .5:.0f} 0 {h}", "#8a5a6a", 1.4, opacity=0.6) for i in range(5)) for x, y, w, h, c in [(128, 182, 30, 16, "#e8b0a0"), (500, 184, 32, 15, "#f0c880")])
    r = random.Random(20)
    cols = ["#ffd060", "#ff9a5a", "#f4e8ff", "#e090d8", "#fff4d0"]
    for i in range(46):
        a = 360 * i / 46 + r.uniform(-4, 4)
        q = r.uniform(1.0, 1.32)
        x, y = polar(320, 92, 178 * q, a, .47)
        if y < 176:
            body += fish(x, y, r.uniform(.3, .62), cols[i % 5], math.degrees(math.atan2(math.sin(math.radians(a)) * .47, math.cos(math.radians(a)))))
    body += "".join(fish(*f) for f in [(118, 84, 1.0, "#ffd060", -8), (146, 112, .8, "#ff9a5a", -14), (528, 78, 1.0, "#e090d8", 8, -1), (498, 112, .8, "#fff4d0", 12, -1)]) + "".join(circle(x, y, 1.8, "#1c2830") for x, y in [(126, 82), (520, 76)])
    save("matriarch_coral_reef", defs, body)


def wingman_manta_ray():
    """The Quiet Flight: it flies the same down there."""
    defs = (grad("sky", [(0, "#5aa8b8", 1), (0.4, "#1e5068", 1), (1, "#0a1828", 1)]) + grad("shaft", [(0, "#e0fff8", 0.5), (1, "#e0fff8", 0)]) + grad("back", [(0, "#3a4454", 1), (1, "#0c1018", 1)]) + glow("lit", "#c8f4f0", 0.7) + glow("lamp", "#ffe0a0", 1.0) + grad("brass", GOLD))
    body = shafts(opacity=0.9, at=((60, 40, -60), (170, 26, -30), (270, 70, 0), (380, 40, 24), (500, 30, 70))) + circle(320, 60, 220, "url(#lit)") + "".join(waves(y, "#e8fff8", l, 7, 2, s, opacity=o) for y, l, s, o in [(6, 60, 0, .8), (14, 80, 24, .4)])
    # Far below, the ones that came along.
    small = path("M0 -10Q30 -16 58 4Q30 2 14 14Q6 20 0 34Q-6 20 -14 14Q-30 2 -58 4Q-30 -16 0 -10Z", "#143448")
    body += "".join(group(small, x, y, t, k) for x, y, t, k in [(96, 66, -10, .62), (150, 104, -8, .8), (56, 116, -6, .46), (544, 62, 10, .62), (492, 104, 8, .8), (590, 112, 6, .46)])
    whale = path("M-90 6Q-60 -26 0 -20Q46 -14 70 0Q84 -14 100 -12Q92 0 98 14Q82 12 70 6Q30 28 -30 24Q-80 22 -90 6Z", "#10303f")
    body += group(whale, 190, 168, -4, .8) + group(whale, 498, 172, 4, "-0.6 0.6")
    # The manta, wings up for the glide, and the passenger's lamp.
    m = path("M0 -34Q34 -40 74 -24Q136 -6 186 -50Q176 10 116 34Q70 46 34 44Q14 52 0 62Q-14 52 -34 44Q-70 46 -116 34Q-176 10 -186 -50Q-136 -6 -74 -24Q-34 -40 0 -34Z", "url(#back)", stroke="#a8d8dc", stroke_width=1.6)
    m += path("M-20 -34Q-30 -58 -14 -62Q-6 -52 -10 -34Z M20 -34Q30 -58 14 -62Q6 -52 10 -34Z", "#20283a", stroke="#a8d8dc", stroke_width=1.2) + line("M0 58Q8 90 -6 132", "#1a2230", 5) + "".join(path(f"M{s * 34} -26Q{s * 70} -14 {s * 96} -12Q{s * 74} 8 {s * 40} 0Z", "#dce8e8", opacity=0.85) for s in (-1, 1)) + "".join(circle(s * x, y, q, "#c8dcdc", opacity=0.8) for s in (-1, 1) for x, y, q in [(56, 20, 3), (72, 14, 4), (88, 22, 2.6), (104, 10, 3.4), (122, 14, 2.4), (30, 30, 2.6), (140, -4, 2.4)]) + "".join(line(f"M{s * 14} {y}q{s * 8} 3 {s * 16} 0", "#6a8a98", 1.6) for s in (-1, 1) for y in (12, 18, 24))
    m += box(-15, -20, 30, 34, "#5a3a28", 7, stroke="#1a1010", stroke_width=1.4) + line("M-15 -4H15", "url(#brass)", 3) + circle(0, -14, 26, "url(#lamp)") + circle(0, -16, 8, "url(#brass)") + circle(0, -16, 5, "#fff8dc") + "".join(line(f"M{s * 15} -8Q{s * 30} -20 {s * 22} -34", "#c8a060", 1.6) for s in (-1, 1))
    body += group(m, 320, 92, -5, 1.02)
    save("wingman_manta_ray", defs, body + bubbles(14, 34, (200, 20, 440, 190), "#e0fff8") + "".join(fish(*f) for f in [(244, 170, .4, "#8ac8cc"), (262, 178, .35, "#8ac8cc"), (400, 164, .4, "#8ac8cc", 0, -1)]))


def maser_electric_eel():
    """Eight Hundred Volts: and shy about it."""
    defs = (grad("sky", [(0, "#1a2a2c", 1), (0.6, "#1e4040", 1), (1, "#0c1618", 1)]) + glow("lit", "#fff0a8", 1.0) + glow("low", "#ffd860", 0.6) + grad("skin", [(0, "#6a6a48", 1), (0.5, "#3a3c2c", 1), (1, "#d8b850", 1)]) + grad("glass", [(0, "#ffffff", 0.9), (1, "#fff0b0", 0.5)]) + grad("brass", GOLD) + grad("rock", [(0, "#3a4a4a", 1), (1, "#0c1416", 1)]))
    body = circle(320, 88, 260, "url(#lit)", opacity=0.75) + land([(0, 170), (110, 150), (220, 178), (420, 180), (530, 150), (640, 168)], "url(#rock)") + "".join(line(f"M{x} 184Q{x + s} {184 - h * .5:.0f} {x - s * .5:.0f} {184 - h}", c, 5) for x, h, s, c in [(36, 90, 14, "#4a6a48"), (60, 64, -10, "#3a5a44"), (588, 96, -14, "#4a6a48"), (612, 60, 10, "#3a5a44"), (92, 48, 8, "#4a6a48"), (552, 50, -8, "#3a5a44")])
    # A bulb somebody dropped here long ago.
    bulb = path("M-16 44Q-16 28 -32 12Q-46 -4 -40 -28Q-30 -56 0 -56Q30 -56 40 -28Q46 -4 32 12Q16 28 16 44Z", "url(#glass)", stroke="#fffbe0", stroke_width=2.4) + line("M-9 44L-12 4L-5 -8L0 4L5 -8L12 4L9 44", "#e08a2c", 2.4) + circle(0, 0, 20, "url(#lit)") + path("M-26 -30Q-20 -44 -6 -48", "none", stroke="#ffffff", stroke_width=4, stroke_linecap="round") + "".join(box(-18, 44 + i * 8, 36, 7, "url(#brass)", 3, stroke="#5a3a14", stroke_width=1) for i in range(3)) + path("M-9 68H9L4 75H-4Z", "#3a3a3a")
    # The eel goes round it twice; the front half is drawn after the bulb.
    def coil(y, front, t0, t1, w0, w1, n=18):
        pts = [(320 + math.cos(math.radians(t0 + (t1 - t0) * i / n)) * 82, y + (t0 + (t1 - t0) * i / n) / 360 * 46 + math.sin(math.radians(t0 + (t1 - t0) * i / n)) * 21) for i in range(n + 1)]
        w = [w0 + (w1 - w0) * i / n for i in range(n + 1)]
        fin = path(curve([(x, a - q - 5) for (x, a), q in zip(pts, w)]), "none", stroke="#8a8a5c", stroke_width=5, stroke_dasharray="3 3")
        return fin + taper(pts, w, "url(#skin)", stroke="#14180f", stroke_width=1.6)
    back = coil(56, False, 180, 360, 15, 14) + coil(56, False, 540, 720, 12, 8)
    front = coil(56, True, 0, 180, 13, 15) + coil(56, True, 360, 540, 14, 12)
    body += back + group(bulb, 320, 88, 6, 1.16) + front
    tail = [(402, 148), (430, 152), (462, 142), (494, 150), (528, 140)]
    body += taper(tail, [8, 6.5, 5, 3.4, 1], "url(#skin)", stroke="#14180f", stroke_width=1.6)
    head = path("M58 4Q40 22 0 20Q-40 16 -62 4Q-44 -2 -30 -10Q-6 -24 24 -20Q52 -16 58 4Z", "url(#skin)", stroke="#14180f", stroke_width=1.8) + line("M-60 5Q-30 10 -6 5", "#14180f", 2.4) + circle(-10, -8, 6.5, "#fff8d8") + circle(-13, -6, 3.2, "#14180f") + path("M-18 -14Q-10 -20 -2 -14", "none", stroke="#14180f", stroke_width=3) + oval(-22, 2, 6, 3, "#ffa878", opacity=0.6)
    body += group(head, 420, 64, -160, "0.96 -0.96")
    body += "".join(bolt(p, 1.8, "#ffffff", "#ffe070") for p in ([(246, 52), (222, 38), (228, 58), (196, 46)], [(236, 118), (208, 126), (214, 108), (180, 122)], [(398, 104), (424, 112), (418, 96), (452, 108)], [(300, 14), (290, 2), (304, 4), (296, -10)]))
    body += "".join(circle(x, y, 26, "url(#low)") + fish(x, y, k, "#e8d8a0", 0, f) for x, y, k, f in [(120, 90, .7, -1), (90, 116, .5, -1), (146, 128, .5, -1), (540, 80, .6, 1), (576, 104, .5, 1)])
    save("maser_electric_eel", defs, body + bubbles(15, 40, color="#e8ffe0"))


def infall_nautilus():
    """One More Room: every year, and all of them lit."""
    defs = (grad("sky", [(0, "#1e4a5e", 1), (0.6, "#102c44", 1), (1, "#081424", 1)]) + grad("shell", [(0, "#fff0d8", 1), (0.6, "#e0a878", 1), (1, "#a85a3c", 1)]) + grad("room", [(0, "#ffe8a8", 1), (1, "#e08a4c", 1)]) + glow("lit", "#ffd8a0", 0.8) + glow("dust", "#ffe8c0", 0.9) + grad("sand", [(0, "#5a6a70", 1), (1, "#182430", 1)]))
    body = bubbles(16, 46, color="#c8e8f0") + circle(330, 96, 240, "url(#lit)") + land([(0, 182), (160, 174), (320, 188), (480, 176), (640, 184)], "url(#sand)")
    cx, cy = 312, 108
    R = lambda deg: 6.1 * math.exp(deg / 360 * 1.02)            # grows with every turn
    spot = lambda deg, q=1.0: (cx + math.cos(math.radians(deg)) * R(deg) * q, cy + math.sin(math.radians(deg)) * R(deg) * q)
    end = 985
    outer = [spot(d) for d in range(end - 360, end + 1, 12)]
    body += path(curve(outer) + "L{:.1f} {:.1f}Z".format(*spot(end - 360)), "url(#shell)", stroke="#6a3020", stroke_width=3)
    # Rooms, each with its own small life, smaller and older toward the middle.
    marks = []
    d = 300.0
    while d < 880:
        marks.append(d)
        d += 24 + 4 * math.sin(d)
    for i, (a, b) in enumerate(zip(marks, marks[1:])):
        a2, b2 = a + (b - a) * .08, b - (b - a) * .08
        o = [spot(a2 + (b2 - a2) * t / 4, .955) for t in range(5)]
        n = [spot(b2 - 360 - 5 - (b2 - a2) * t / 4, 1.10) for t in range(5)]
        lit = i % 5 != 3
        body += path(poly(o + n), "url(#room)" if lit else "#7a4a50", stroke="#8a4a30", stroke_width=1)
        if a > 560:
            x, y = (sum(p[0] for p in o + n) / 10, sum(p[1] for p in o + n) / 10)
            turn = (a + b) / 2 - 90
            k = R(a) / 82
            kind = i % 4
            item = {0: box(-9, 0, 18, 3, "#6a3828") + box(-7, 3, 3, 8, "#6a3828") + box(4, 3, 3, 8, "#6a3828") + circle(0, -5, 4, "#8a4a8a"),
                    1: box(-8, -8, 16, 18, "#6a3828", 1) + "".join(box(-6 + 4 * j, -6 + 8 * q, 3, 6, c) for q in range(2) for j, c in enumerate(("#c86a8a", "#f4e0b0", "#6a9a90"))),
                    2: path("M-10 9V0Q-10 -5 -5 -5V3H7V9Z", "#8a4a8a") + circle(8, -7, 3, "#fff8dc"),
                    3: line("M0 -12V-6", "#6a3828", 2) + path("M-6 1Q0 -10 6 1Z", "#fff0c0")}[kind]
            body += group(item, x, y, turn, round(k, 2))
    for q in range(625, end, 26):                                 # rust stripes on the outer wall
        body += path("M{:.1f} {:.1f}Q{:.1f} {:.1f} {:.1f} {:.1f}".format(*spot(q, 1.0), *spot(q + 5, .97), *spot(q + 11, .945)), "none", stroke="#a84a2c", stroke_width=5, stroke_linecap="round")
    # The newest room isn't finished: a door frame, a ladder and the feelers out.
    mx, my = spot(end - 20, .74)
    body += "".join(path(f"M{mx - 4:.0f} {my + i * 5 - 14:.0f}Q{mx + 34:.0f} {my - 22 + i * 9:.0f} {mx + 64 + i * 4:.0f} {my - 8 + i * 9:.0f}T{mx + 112 - i * 5:.0f} {my - 6 + i * 11:.0f}", "none", stroke=c, stroke_width=6 - i * .5, stroke_linecap="round") for i, c in enumerate(["#f0b088", "#e09a78", "#f0b088", "#d08a70", "#e09a78"]))
    ring_ = "".join(circle(320 + math.cos(t) * 270 * q, 100 + math.sin(t) * 40 * q, s, c, opacity=0.9) for t, q, s, c in (lambda r: [(r.uniform(-2.5, 1.0) + (0 if r.random() < .5 else 3.1), r.uniform(.92, 1.08), r.choice([1, 1.6, 2.4]), r.choice(["#ffe8c0", "#ffc890", "#ffffff"])) for _ in range(110)])(random.Random(9)))
    save("infall_nautilus", defs, body + ring_ + "".join(fish(*f) for f in [(104, 62, .6, "#7aa8b8", -6), (130, 78, .5, "#7aa8b8", -4), (520, 56, .6, "#7aa8b8", 6, -1), (548, 70, .5, "#7aa8b8", 0, -1)]))


def knell_lily_of_the_valley():
    """You Have To Be Very Sad: then you can hear them ring."""
    defs = (grad("sky", [(0, "#1e2434", 1), (0.6, "#4a5262", 1), (1, "#8a8a8c", 1)]) + grad("bell", [(0, "#ffffff", 1), (0.6, "#f0f0ea", 1), (1, "#b8bcc4", 1)]) + grad("leaf", [(0, "#8a9c88", 1), (1, "#38483e", 1)], 0, 0, 1, 1) + ball("moon", "#ffffff", "#e8e8e4", "#a8acb8") + glow("halo", "#f0f0ff", 0.8) + grad("ground", [(0, "#38423c", 1), (1, "#12181a", 1)]) + glow("dew", "#ffffff", 0.9))
    body = stars(97, 60) + circle(168, 56, 120, "url(#halo)") + circle(168, 56, 26, "url(#moon)")
    # Rain on the far hills, and stones with nobody's name on them.
    body += ridge(14, 150, 7, "#5a626c") + "".join(line(f"M{x} {y}l-4 14", "#d8dce8", 1, opacity=0.35) for x, y in [(random.Random(i).uniform(0, 640), random.Random(i + 99).uniform(0, 170)) for i in range(80)])
    body += "".join(path(f"M{x - 13} 178V{154 - h}Q{x - 13} {140 - h} {x} {140 - h}Q{x + 13} {140 - h} {x + 13} {154 - h}V178Z", c) for x, h, c in [(70, 6, "#565e68"), (112, 0, "#606872"), (548, 4, "#565e68"), (590, 10, "#606872"), (506, -4, "#565e68")]) + path("M0 200V174Q160 164 320 174Q480 164 640 174V200Z", "url(#ground)")
    # Broad leaves, one bent stem, and the bells down it from small to great.
    body += path("M300 196Q200 150 204 60Q232 30 246 56Q300 120 322 196Z", "url(#leaf)", stroke="#26342c", stroke_width=1.6) + path("M330 196Q420 170 456 96Q470 66 448 70Q360 110 316 196Z", "url(#leaf)", stroke="#26342c", stroke_width=1.6) + "".join(line(d, "#a8b8a4", 1.4, opacity=0.6) for d in ("M314 194Q236 130 222 54", "M306 192Q222 130 212 66", "M322 194Q380 130 450 82", "M326 195Q400 150 452 92"))
    body += line("M314 198Q296 110 320 50Q340 6 392 8Q430 12 446 42", "#7a8c74", 6)
    bell = path("M0 -26Q20 -24 22 -2Q23 12 32 20Q22 20 17 26Q10 19 0 27Q-10 19 -17 26Q-22 20 -32 20Q-23 12 -22 -2Q-20 -24 0 -26Z", "url(#bell)", stroke="#8a909c", stroke_width=1.3) + path("M-10 -16Q-15 -4 -13 8M10 -16Q15 -4 13 8", "none", stroke="#c8ccd4", stroke_width=1.6) + line("M0 20V30", "#c8b070", 2.4) + circle(0, 32, 4.4, "#e8c878")
    spots = [(446, 74, 1.32, 4), (388, 48, .98, -10), (352, 64, .86, 8), (300, 72, .74, -8), (344, 108, .7, 10), (286, 112, .62, -10), (330, 142, .52, 8)]
    stems = [(446, 42, 446, 44), (388, 8, 388, 24), (344, 22, 352, 42), (314, 66, 300, 54), (308, 96, 344, 92), (305, 118, 286, 98), (308, 142, 330, 130)]
    body += "".join(path(f"M{a} {b}Q{(a + c) / 2:.0f} {min(b, d) - 6} {c} {d}", "none", stroke="#7a8c74", stroke_width=3) for a, b, c, d in stems) + "".join(group(bell, x, y, t, k) for x, y, k, t in spots)
    # The sound they make.
    body += "".join(path(f"M{446 + s * (50 + i * 15)} {60 - i * 5}Q{446 + s * (60 + i * 17)} {82} {446 + s * (50 + i * 15)} {104 + i * 5}", "none", stroke="#f0f4ff", stroke_width=2.4 - i * .5, stroke_linecap="round", opacity=0.8 - i * .2) for s in (-1, 1) for i in range(3))
    body += "".join(circle(x, y, 9, "url(#dew)") + circle(x, y, 2.6, "#ffffff") for x, y in [(236, 74), (250, 110), (426, 112), (398, 138), (280, 154), (446, 122)])
    save("knell_lily_of_the_valley", defs, body)


def wiretap_pirate_radio():
    """The Parrot Repeats Everything: everything."""
    defs = (grad("sky", [(0, "#2a1a4a", 1), (0.6, "#8a3a6a", 1), (1, "#f0905a", 1)]) + grad("sea", [(0, "#5a3a6a", 1), (1, "#1a1230", 1)]) + grad("brass", GOLD) + grad("horn", [(0, "#fff0b8", 1), (0.5, "#d88a3c", 1), (1, "#6a2a3a", 1)], 0, 0, 1, 0) + glow("sun", "#ffe0a8", 1.0) + grad("wood", [(0, "#a86a40", 1), (1, "#4a2820", 1)]) + grad("sail", [(0, "#fff0d8", 1), (1, "#d8a890", 1)]))
    body = stars(98, 50, "#ffe8f0") + circle(320, 128, 230, "url(#sun)") + path("M276 140A44 44 0 0 1 364 140Z", "#fff0c8") + path("M0 200V138H640V200Z", "url(#sea)") + "".join(waves(y, "#ffc8a0", l, 6, 1.8, s, opacity=o) for y, l, s, o in [(146, 44, 0, .7), (160, 58, 14, .45), (176, 76, 30, .3)])
    # Waves of radio roll out over the water.
    body += "".join(path(f"M{320 + s * (96 + i * 34)} {42 - i * 9}Q{320 + s * (124 + i * 38)} 74 {320 + s * (96 + i * 34)} {106 + i * 9}", "none", stroke="#ffe8b8", stroke_width=5 - i * .8, stroke_linecap="round", opacity=0.9 - i * .17) for s in (-1, 1) for i in range(5))
    def ship(x, y, k, f):
        return group(path("M-26 0H26L18 10H-18Z", "#3a1c34") + line("M0 0V-36", "#3a1c34", 2.4) + path("M2 -34Q22 -24 20 -6H2Z M-2 -30Q-16 -20 -16 -6H-2Z", "url(#sail)") + box(0, -42, 13, 7, "#1a1018"), x, y, 0, f"{k * f} {k}")
    body += ship(96, 150, .9, 1) + ship(560, 148, .8, -1) + ship(40, 142, .5, 1) + ship(608, 141, .5, -1)
    # The mast, its yard, and the gramophone that got the captain's job.
    body += box(313, -4, 14, 206, "url(#wood)") + "".join(box(310, y, 20, 6, "url(#brass)", 2) for y in (108, 150, 186)) + box(196, 118, 248, 9, "url(#wood)", 4) + "".join(line(d, "#e8c890", 1.6) for d in ("M204 122L150 204", "M436 122L490 204", "M320 6L204 118", "M320 6L436 118"))
    horn_ = path("M0 -5L30 -9Q62 -18 78 -48Q90 -40 84 -22Q94 -12 86 0Q94 12 84 22Q90 40 78 48Q62 18 30 9L0 5Z", "url(#horn)", stroke="#4a1c2c", stroke_width=1.8) + path("M78 -48Q66 0 78 48Q90 0 78 -48Z", "#5a1e34") + "".join(line(d, "#fff0c0", 1.6, opacity=0.7) for d in ("M26 -4Q58 -8 80 -24", "M26 4Q58 8 80 24", "M26 0H80"))
    body += group(horn_, 262, 86, 196, .92) + box(236, 98, 58, 20, "#5a2a4a", 3, stroke="url(#brass)", stroke_width=2) + oval(265, 97, 25, 6, "#1a1018", stroke="url(#brass)", stroke_width=1.6) + line("M262 88Q276 78 282 94", "url(#brass)", 4)
    # The parrot, on the yard, saying it again.
    p = path("M-10 34Q-22 66 -16 92L-4 60L2 96L8 58L16 84Q18 56 8 34Z", "#2f8a84", stroke="#1c2434", stroke_width=1.4) + path("M-20 -14Q-26 14 -10 36Q4 46 16 32Q28 12 20 -14Q0 -34 -20 -14Z", "url(#brass)", stroke="#5a3014", stroke_width=1.6) + "".join(path(f"M{x} {y}q5 6 10 0", "none", stroke="#8a4a1c", stroke_width=1.5) for x, y in [(-6, 2), (4, 2), (-10, 10), (0, 10), (-6, 18), (4, 18)]) + path("M14 -12Q34 6 26 40Q14 30 10 10Z", "#2f8a84", stroke="#1c2434", stroke_width=1.4) + path("M18 2Q26 14 24 30", "none", stroke="#e07a4a", stroke_width=4, stroke_linecap="round") + circle(0, -30, 18, "url(#brass)", stroke="#5a3014", stroke_width=1.6) + path("M-15 -36Q-34 -36 -32 -20Q-24 -24 -15 -24Z", "#2a2030") + path("M-15 -22Q-24 -21 -26 -13Q-16 -12 -11 -18Z", "#2a2030") + circle(-4, -34, 5, "#fff8e0") + circle(-5, -34, 2.4, "#1a1018") + "".join(path(f"M{x} -46Q{x + 8} -66 {x + 20} {y}Q{x + 12} -56 {x + 7} -44Z", c, stroke="#1c2434", stroke_width=1) for x, y, c in [(-6, -70, "#2f8a84"), (0, -62, "#e07a4a"), (5, -54, "#2f8a84")]) + line("M-6 38v8M6 38v8", "#2a2030", 4)
    body += group(p, 380, 74, 0, 1.0)
    save("wiretap_pirate_radio", defs, body)


def hoo_ahn_wooden_horse():
    """Beware Of Gifts: the gate is open, the ribbon is tied, and its shadow is not a horse's."""
    defs = (grad("sky", [(0, "#1c1838", 1), (0.6, "#5a3a5c", 1), (1, "#c8785a", 1)]) + grad("wall", [(0, "#8a6a5a", 1), (1, "#4a3440", 1)]) + grad("wood", [(0, "#e8c08a", 1), (1, "#a8703c", 1)]) + grad("dark", [(0, "#9a6434", 1), (1, "#5a3420", 1)]) + grad("brass", GOLD) + grad("hall", [(0, "#ffe8a8", 1), (1, "#ffb04a", 1)]) + glow("lamp", "#ffd890", 1.0) + grad("floor", [(0, "#a86a4a", 1), (1, "#4a2c30", 1)]))
    body = stars(77, 90, "#ffeedd") + circle(320, 120, 250, "url(#lamp)", opacity=.55)
    # The city's wall, a tower on each side, and small windows still awake.
    body += box(-10, 66, 660, 100, "url(#wall)") + "".join(box(x, 54, 18, 14, "#8a6a5a") for x in range(-6, 650, 32)) + "".join(line(f"M{x} {y}h22", "#3a2834", 1.2, opacity=.5) for y in (84, 100, 116, 132, 148) for x in range((y // 16 % 2) * 18 - 8, 650, 38))
    body += "".join(box(x, 14, 66, 152, "url(#wall)", stroke="#3a2834", stroke_width=2) + "".join(box(x - 5 + i * 20, 2, 14, 16, "#8a6a5a") for i in range(4)) + box(x + 27, 40, 12, 24, "#ffd070", 6) + circle(x + 33, 52, 22, "url(#lamp)", opacity=.7) for x in (160, 414))
    # The gate stands open, and it is warm inside.
    body += path("M226 166V74Q226 34 320 34Q414 34 414 74V166Z", "url(#hall)", stroke="#3a2834", stroke_width=5)
    for s_ in (-1, 1):
        x = 320 + s_ * 94
        body += path(f"M{x} 166V62L{x - s_ * 26} 74V178Z", "url(#dark)", stroke="#2c1a18", stroke_width=2) + "".join(line(f"M{x} {y}L{x - s_ * 26} {y + 9}", "url(#brass)", 5) for y in (82, 116, 150))
    # The floor, and what the light behind the horse makes of it.
    body += path("M0 200V164H640V200Z", "url(#floor)") + path("M282 170L250 206H390L358 170Z", "#ffd890", opacity=.35)
    body += path("M288 176H352L372 206H268Z", "#241420", opacity=.7) + path("M312 180H328L336 206H304Z", "#0c060c", opacity=.9)
    # The horse, square on, small wheels, a very large ribbon.
    legs = "".join(box(x, 128, 15, 40, "url(#dark)", 2) + circle(x + 7.5, 170, 9, "url(#brass)", stroke="#4a2c14", stroke_width=2) + circle(x + 7.5, 170, 2.6, "#4a2c14") for x in (281, 344))
    barrel = path("M272 92Q272 74 320 74Q368 74 368 92V126Q368 142 320 142Q272 142 272 126Z", "url(#wood)", stroke="#5a3420", stroke_width=2) + "".join(line(f"M{x} 77V140", "#8a5a30", 1.6, opacity=.8) for x in (286, 302, 338, 354)) + line("M273 98H367M273 124H367", "url(#brass)", 4.5) + "".join(circle(x, y, 1.6, "#6a3c14") for x in (280, 296, 344, 360) for y in (98, 124))
    neck = path("M296 92L302 50H338L344 92Z", "url(#wood)", stroke="#5a3420", stroke_width=2) + path("M298 60L302 28Q320 18 338 28L342 60L332 84H308Z", "url(#wood)", stroke="#5a3420", stroke_width=2) + path("M302 30L298 10L312 24ZM338 30L342 10L328 24Z", "url(#dark)", stroke="#5a3420", stroke_width=1.4) + path("M314 20Q320 10 326 20L324 52Q320 60 316 52Z", "#d8b47a", stroke="#8a6434", stroke_width=1.2)
    neck += path("M304 46Q309 41 314 47Q309 50 304 46ZM336 46Q331 41 326 47Q331 50 336 46Z", "#2c1a14") + circle(310, 46, 1.7, "#ffd870") + circle(330, 46, 1.7, "#ffd870") + circle(314, 74, 2, "#5a3420") + circle(326, 74, 2, "#5a3420")
    bow = path("M320 108Q290 88 284 102Q282 120 320 110Q358 120 356 102Q350 88 320 108Z", "#c070d8", stroke="#6a3488", stroke_width=1.6) + path("M316 110L300 138L310 135L314 144L322 112ZM324 110L340 138L330 135L326 144L318 112Z", "#a858c4", stroke="#6a3488", stroke_width=1.4) + circle(320, 108, 6, "#e0a0f0", stroke="#6a3488", stroke_width=1.4)
    body += legs + barrel + neck + bow
    # Two torches, and nobody on guard.
    body += "".join(box(x - 3, 118, 6, 48, "#4a2c20") + path(f"M{x} 92Q{x + 11} 108 {x + 6} 119H{x - 6}Q{x - 11} 108 {x} 92Z", "#ffb040") + path(f"M{x} 102Q{x + 5} 111 {x + 3} 118H{x - 3}Q{x - 5} 111 {x} 102Z", "#fff0b0") + circle(x, 108, 40, "url(#lamp)", opacity=.7) for x in (122, 518))
    save("hoo_ahn_wooden_horse", defs, body)


BANNERS = (sapper_siege_engineer, stoker_salamander, gemini_comedy_and_tragedy, broadside_nutcracker, airlock_moon_gate, retrograde_ouroboros,
           launchpad_turtle_island, compactor_mimic, flyby_hummingbird, torpor_ghost_orchid, tardigrade_pangolin, matriarch_coral_reef,
           wingman_manta_ray, maser_electric_eel, infall_nautilus, knell_lily_of_the_valley, wiretap_pirate_radio, hoo_ahn_wooden_horse)
