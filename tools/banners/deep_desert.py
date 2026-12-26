"""Deep Space banners: desert, night wings, fire and rock. The rules at the top of build.py and skins.py hold."""
import math
import random

from build import glow, grad, save, stars
from scenery import *
from skins import ball, box, circle, cloud, group, line, oval, path, poly, ridge, spark, star

DUSK = [(0, "#4a2468", 1), (0.55, "#e0704a", 1), (1, "#ffd08a", 1)]
GOLD = [(0, "#fff0a8", 1), (0.5, "#e0a83c", 1), (1, "#8a5a1c", 1)]


def dunes(rows):
    return "".join(land(points, lit) + (land([(x, y + 5) for x, y in points], shade, opacity=0.55) if shade else "") for points, lit, shade in rows)


def corona_desert_queen():
    """The Gold Dunes: the shrine is open and the sun is right behind it."""
    defs = (grad("sky", [(0, "#1c5a9c", 1), (0.6, "#ffc060", 1), (1, "#fff0b8", 1)]) + glow("halo", "#fff6c8", 1.0) + ball("sun", "#ffffff", "#ffe88a", "#ffb030", 0.5, 0.5) + grad("gold", GOLD) + grad("sand", [(0, "#ffd88a", 1), (1, "#d8903c", 1)]) + grad("shade", [(0, "#d08a40", 1), (1, "#9a5a28", 1)])
            + grad("blue", [(0, "#3a7ae0", 1), (1, "#163a8a", 1)]) + grad("carpet", [(0, "#2a6ad0", 1), (1, "#12307a", 1)]))
    body = rays(320, 92, 18, 420, "#fff6d0", 0.32, 0.55) + circle(320, 92, 200, "url(#halo)")
    body += "".join(path(f"M{x - w} 160L{x} {160 - h}L{x + w} 160Z", "#f0b45a") + path(f"M{x} {160 - h}L{x + w} 160H{x + w * .25:.0f}Z", "#b8742c") for x, w, h in [(96, 84, 78), (178, 46, 42), (556, 92, 86), (470, 44, 40)])
    body += dunes([([(80, 150), (200, 160), (320, 152), (450, 160), (570, 148)], "url(#sand)", None), ([(60, 176), (180, 164), (320, 174), (460, 164), (590, 178)], "#f0b860", "url(#shade)")])
    # The gold shrine, doors wide, a sun disk between two feathers inside.
    body += path("M250 158V58H390V158Z", "url(#gold)") + path("M240 60Q250 34 262 30H378Q390 34 400 60Z", "url(#gold)", stroke="#8a5a1c", stroke_width=1.2) + "".join(path(f"M{x} 58Q{x + 4} 44 {x + 8} 34H{x + 13}Q{x + 11} 46 {x + 10} 58Z", ["#3a7ae0", "#e8503c", "#3ac0b0"][i % 3]) for i, x in enumerate(range(252, 384, 13)))
    body += box(264, 68, 112, 90, "#5a2c14") + circle(320, 110, 78, "url(#halo)") + box(258, 62, 124, 6, "#163a8a") + "".join(circle(x, 65, 2, "#ffe89a") for x in range(266, 380, 12))
    body += circle(320, 100, 21, "url(#sun)", stroke="#c87a1c", stroke_width=2) + group(both(path("M24 128Q12 100 30 74Q42 92 36 128Z", "url(#blue)", stroke="#ffe08a", stroke_width=1.4) + line("M30 80V126M26 96L34 90M26 106L35 100M26 116L36 110", "#ffe08a", 1.2)), 320) + path("M290 134H350L356 144H284Z", "url(#gold)") + box(278, 144, 84, 14, "url(#gold)")
    for s in (-1, 1):  # doors
        door = path("M0 62L34 52V170L0 158Z", "url(#gold)", stroke="#8a5a1c", stroke_width=1.5) + path("M5 70L29 63V108L5 107Z", "url(#blue)") + path("M5 114L29 115V160L5 151Z", "url(#blue)") + path("M9 88Q17 78 25 86Q17 96 9 88Z", "#fff6d8") + circle(17, 87, 3.2, "#1a1210") + line("M17 93Q17 101 11 102", "#ffe08a", 1.6) + "".join(line(f"M{x} 122V{148 + (x - 9) * .4:.0f}", "#ffe08a", 1.8) for x in (10, 17, 24))
        body += group(door, 320 + s * 70, 0, 0, f"{s} 1")
    body += path("M284 160H356L392 200H248Z", "url(#carpet)") + line("M290 160L258 200M350 160L382 200", "#ffd87a", 3)
    for x in (196, 444):  # one tall banner pole and brazier each side
        body += box(x - 3, 40, 6, 132, "url(#gold)", 2) + path(f"M{x - 17} 48H{x + 17}V112L{x} 124L{x - 17} 112Z", "url(#blue)", stroke="#ffd87a", stroke_width=2) + group(around(8, box(-1, -15, 2, 6, "#ffe08a")) + circle(0, 0, 7, "url(#sun)"), x, 80) + box(x - 21, 42, 42, 6, "url(#gold)", 3) + circle(x, 36, 6, "url(#sun)")
    save("corona_desert_queen", defs, body + dots(3, 40, ["#fff0b0"], (0, 120, 640, 198), low=0.3))


def epoch_sand_king():
    """The Buried Clock: four empires down, and still running."""
    defs = (grad("sky", DUSK) + grad("gold", GOLD) + glow("halo", "#fff0b8", 0.9) + grad("glass", [(0, "#ffffff", 0.6), (0.5, "#ffe8c0", 0.25), (1, "#ffffff", 0.5)], 0, 0, 1, 0) + grad("sand", [(0, "#ffe0a0", 1), (1, "#d08a3c", 1)]) + grad("stone", [(0, "#e8b878", 1), (1, "#8a5030", 1)]))
    body = stars(5, 40, "#ffe8c8") + circle(320, 100, 220, "url(#halo)") + circle(478, 60, 24, "#fff4d0", opacity=0.9)
    body += dunes([([(70, 132), (210, 142), (330, 134), (460, 144), (580, 130)], "#c8703c", None)])
    # What is left of the four: a head, columns, a gate, a wheel.
    body += "".join(column(x, 166, h, 15, "url(#stone)", "#6a3c24") for x, h in [(56, 92), (92, 64)]) + path("M44 74L100 90L98 100L42 84Z", "url(#stone)")
    body += path("M150 176Q138 130 150 108Q166 88 188 96Q206 104 206 126L212 140L204 144V152L196 160Q190 176 188 184Z", "url(#stone)") + path("M144 116Q150 84 184 88Q206 92 208 112L148 120Z", "#6a3c24", opacity=0.55) + line("M188 122Q196 117 203 122", "#5a3020", 2.6) + line("M196 152H204", "#5a3020", 2)
    body += path("M520 180V96H546V120H574V96H600V180H578V146Q560 124 542 146V180Z", "url(#stone)") + "".join(box(x, 88, 10, 10, "url(#stone)") for x in (518, 536, 574, 592)) + circle(470, 168, 30, "none", stroke="url(#stone)", stroke_width=8) + group(around(8, box(-2, -28, 4, 24, "#b0744a")), 470, 168, 12)
    # The hourglass, leaning, half under.
    g = path("M-46 -84Q-48 -30 -8 0Q-48 30 -46 84H46Q48 30 8 0Q48 -30 46 -84Z", "url(#glass)") + path("M-37 -46Q-30 -22 -5 -1H5Q30 -22 37 -46Q18 -38 0 -44Q-18 -50 -37 -46Z", "url(#sand)") + line("M0 -2V70", "#ffd890", 3.4) + path("M-44 84Q-42 58 -22 54Q-8 34 0 32Q8 34 22 54Q42 58 44 84Z", "url(#sand)")
    g += path("M-46 -84Q-48 -30 -8 0Q-48 30 -46 84M46 -84Q48 -30 8 0Q48 30 46 84", "none", stroke="#fff6e0", stroke_width=2.6) + line("M-36 -72Q-36 -44 -22 -26", "#ffffff", 4.5, opacity=0.8)
    g += "".join(box(x, -86, 8, 172, "url(#gold)", 3) + oval(x + 4, 0, 7, 9, "url(#gold)") for x in (-66, 58)) + "".join(box(-76, y, 152, 14, "url(#gold)", 5) + "".join(circle(x, y + 7, 2.4, "#2a6ad0") for x in range(-60, 70, 20)) for y in (-98, 84))
    body += group(g, 322, 104, 9, .93)
    body += dunes([([(60, 168), (190, 178), (290, 160), (380, 172), (500, 180), (600, 164)], "#ffd488", "#c87c3a")])
    # A half-buried dial, still ticking.
    body += path("M196 196A40 40 0 0 1 276 196Z", "#fff0d0", stroke="#a8702c", stroke_width=5) + "".join(line(f"M{236 + math.cos(a) * 33:.1f} {196 - math.sin(a) * 33:.1f}L{236 + math.cos(a) * 27:.1f} {196 - math.sin(a) * 27:.1f}", "#5a3020", 2.2) for a in [math.pi * i / 6 for i in range(1, 6)]) + line("M236 196L220 174", "#5a3020", 3) + line("M236 196L244 168", "#c83a2c", 1.8)
    save("epoch_sand_king", defs, body + dots(8, 60, ["#fff0c0"], (0, 90, 640, 198), (0.8, 1.2), 0.3))


def mirage_desert_fox():
    """The Third Fox: count them again."""
    defs = (grad("sky", [(0, "#2a8a9c", 1), (0.5, "#ffc88a", 1), (1, "#ff9a5a", 1)]) + glow("halo", "#fff6d0", 1.0) + grad("fur", [(0, "#fff0d0", 1), (0.6, "#f0a850", 1), (1, "#c86a30", 1)]) + grad("pool", [(0, "#8af0e4", 1), (1, "#1c8a9c", 1)]) + grad("tail", [(0, "#ffffff", 1), (0.3, "#ffd8a0", 1), (1, "#d87a38", 1)]))
    body = circle(320, 72, 180, "url(#halo)") + circle(320, 70, 38, "#fffbe8") + "".join(line(f"M{x} {y}h{w}", "#fff0d0", 2, opacity=0.6) for x, y, w in [(210, 56, 60), (380, 48, 80), (150, 88, 40), (450, 84, 60)])
    body += dunes([([(80, 118), (220, 128), (320, 122), (430, 130), (570, 114)], "#f0a058", None), ([(60, 144), (200, 134), (320, 142), (450, 134), (590, 146)], "#ffc078", "#e08a48")])
    def palm(x, y, k, s=1):
        return group(line("M0 0Q6 -30 -2 -66", "#8a5230", 7) + "".join(line(f"M{-3 * (i % 2)} {-i * 11}h6", "#5a3020", 1.6) for i in range(1, 6)) + "".join(leaf(-2, -66, 42, a, "#3a9a6a", "#1c6a4c", .26) for a in (-160, -200, -120, 20, -20, -60)) + "".join(circle(a, -60, 4, "#c86a30") for a in (-6, 2)), x, y, 0, f"{k * s} {k}")
    def fox(k=1.0, o=1.0, x=0, y=0, s=1):
        out = path("M34 40Q82 48 92 8Q94 -26 66 -30Q50 -26 58 -8Q60 14 34 14Z", "url(#tail)") + path("M66 -30Q50 -26 58 -8Q66 -6 74 -14Q86 -20 88 -10Q86 -30 66 -30Z", "#ffffff")
        out += path("M-20 -4Q-32 24 -26 44H42Q48 20 30 4Q14 -10 -4 -10Z", "url(#fur)") + path("M-24 6Q-10 14 -2 2L-6 44H-24Q-30 24 -24 6Z", "#fff6e4")
        out += path("M-40 -34L-52 -82L-24 -56H-10L16 -84L6 -36Q2 -14 -20 -4Q-38 -14 -40 -34Z", "url(#fur)", stroke="#a8542a", stroke_width=1) + path("M-44 -70L-38 -48L-28 -56ZM9 -72L3 -46L-8 -55Z", "#e8806a")
        out += path("M-38 -30Q-28 -28 -20 -14Q-10 -28 4 -30Q0 -12 -20 -4Q-36 -12 -38 -30Z", "#ffffff") + "".join(path(f"M{a} -34q5 -6 11 -1q-5 5 -11 1z", "#1c1414") for a in (-34, -11)) + oval(-20, -13, 3.6, 2.8, "#1c1414")
        out += path("M-26 -2Q-10 8 10 -2L12 5Q-8 16 -28 5Z", "#2ab0a8") + "".join(circle(a, b, 2.2, "#ffe08a") for a, b in [(-20, 5), (-11, 8), (-2, 8), (6, 5)]) + circle(-8, 14, 4.4, "#5af0e0", stroke="#ffe08a", stroke_width=1.5)
        return group(out, x, y, 0, f"{k * s} {k}", opacity=o)
    # One fox, one that is nearly there and one that is not.
    body += palm(70, 160, 1.1) + palm(104, 166, .8, -1) + palm(572, 162, 1.1, -1) + palm(536, 168, .8)
    body += oval(320, 180, 200, 20, "url(#pool)") + "".join(oval(x, y, w, 1.8, "#e8fffa", opacity=0.8) for x, y, w in [(230, 176, 26), (400, 172, 34), (330, 192, 40), (450, 184, 20)])
    body += fox(.92, .5, 188, 132) + fox(.92, .25, 470, 130, -1) + fox(1.22, 1, 316, 122)
    # Heat ripples run straight through the two that are not.
    body += "".join(line(f"M{x} {y}q9 -5 18 0t18 0t18 0t18 0t18 0", "#fff0d0", 2.6, opacity=0.65) for x, y in [(140, 74), (146, 96), (138, 118), (148, 140), (420, 72), (428, 94), (418, 116), (430, 138), (424, 158), (142, 160)])
    save("mirage_desert_fox", defs, body + dots(12, 30, ["#fff6e0"], (0, 100, 640, 196), low=0.3))


def vela_silk_road():
    """The Far Market: every stall open, one carpet unsold and leaving."""
    defs = (grad("sky", [(0, "#1c1c5c", 1), (0.6, "#a83a7c", 1), (1, "#ff9a6a", 1)]) + glow("lamp", "#ffd87a", 1.0) + grad("rug", [(0, "#e83a7c", 1), (1, "#8a1c5a", 1)]) + grad("gold", GOLD) + grad("wall", [(0, "#c8784c", 1), (1, "#5a2a44", 1)]) + ball("moon", "#ffffff", "#ffe8d0", "#e8a88a"))
    body = stars(29, 70, "#ffe8f0") + group(crescent(26, "#fff0d0", turn=-24), 520, 40) + circle(320, 70, 180, "url(#lamp)", opacity=0.45)
    for x, w, h, d in [(40, 74, 76, 1), (118, 60, 52, 0), (196, 64, 66, 1), (446, 64, 62, 1), (522, 60, 50, 0), (602, 76, 80, 1)]:
        body += box(x - w / 2, 176 - h, w, h, "url(#wall)") + (path(f"M{x - w * .3:.0f} {176 - h}Q{x - w * .4:.0f} {176 - h - w * .4:.0f} {x} {176 - h - w * .66:.0f}Q{x + w * .4:.0f} {176 - h - w * .4:.0f} {x + w * .3:.0f} {176 - h}Z", "#2a9a9c") + circle(x, 174 - h - w * .7, 3, "#ffe08a") if d else "".join(box(x - w / 2 + i * w / 5, 170 - h, w / 9, 7, "#c8784c") for i in range(5))) + "".join(path(f"M{x + a - 5} {196 - h}v-9q5 -9 10 0v9z", "#ffd87a") for a in (-15, 13))
    body += box(0, 170, 640, 40, "#4a2040")
    # Stalls with striped awnings and heaps of spice.
    for x, c in [(84, "#ffc83a"), (212, "#3ac0c0"), (428, "#ff8a3a"), (556, "#5a7af0")]:
        body += box(x - 46, 138, 4, 52, "#3a1830") + box(x + 42, 138, 4, 52, "#3a1830") + "".join(path(f"M{x - 52 + i * 13} 122H{x - 39 + i * 13}V142Q{x - 45.5 + i * 13} 150 {x - 52 + i * 13} 142Z", c if i % 2 else "#fff4e4") for i in range(8)) + path(f"M{x - 52} 124L{x - 42} 112H{x + 42}L{x + 52} 124Z", c)
        body += box(x - 44, 172, 88, 26, "#7a4030", 2) + "".join(path(f"M{x + a - 12} 174Q{x + a} {150 + abs(a) % 5} {x + a + 12} 174Z", q) + oval(x + a, 174, 13, 3.4, "#3a1c1c") for a, q in [(-30, "#ff8a2c"), (0, "#e83a4c"), (30, "#ffd23a")])
    # Lanterns on a line.
    body += line("M0 74Q90 116 170 92Q250 60 320 26M640 74Q550 116 470 92Q390 60 320 26", "#ffe0b0", 1.4)
    for x, y, c in [(56, 95, "#ff6a8a"), (110, 101, "#5ae0d8"), (164, 94, "#ffc83a"), (216, 74, "#c88aff"), (424, 74, "#5ae0d8"), (476, 94, "#ff6a8a"), (530, 101, "#ffc83a"), (584, 95, "#c88aff")]:
        body += circle(x, y + 13, 24, "url(#lamp)", opacity=0.8) + path(f"M{x} {y + 3}Q{x + 11} {y + 10} {x} {y + 24}Q{x - 11} {y + 10} {x} {y + 3}Z", c) + box(x - 3, y, 6, 4, "url(#gold)", 1) + circle(x, y + 13, 2.6, "#fff6d0")
    # The carpet, and what fell off it.
    rug = path("M-96 16Q-60 -12 -20 4Q30 24 96 -14L78 -42Q30 -14 -14 -30Q-52 -44 -84 -16Z", "url(#rug)", stroke="#ffd87a", stroke_width=3) + path("M-78 8Q-50 -10 -18 -2Q28 14 78 -16L70 -30Q28 -4 -14 -18Q-46 -30 -70 -10Z", "none", stroke="#5ae0d8", stroke_width=2)
    rug += "".join(group(path("M0 -9L11 0L0 9L-11 0Z", "#ffd87a") + path("M0 -5L6 0L0 5L-6 0Z", "#2a1c6c"), x, y, t) for x, y, t in [(-50, -16, -6), (-18, -10, 14), (16, -4, 10), (50, -14, -20)]) + "".join(line(f"M{x} {y}l{a} {b}", "#ffe8b0", 2) for x, y, a, b in [(-95, 14, -9, 8), (-92, 5, -10, 4), (-88, -5, -11, 0), (-85, -13, -11, -4), (94, -16, 10, -2), (89, -24, 10, -5), (84, -32, 9, -8), (79, -40, 7, -10)])
    body += circle(320, 90, 110, "url(#lamp)", opacity=0.8) + group(rug, 320, 104, -4, 1.12) + "".join(line(f"M{x} {y}q-24 8 -48 2", "#fff0e0", 2, opacity=0.6) for x, y in [(206, 116), (214, 132), (228, 144)])
    chest = path("M-20 0H20V18H-20Z", "#8a4a2c", stroke="url(#gold)", stroke_width=2.4) + path("M-22 0Q-20 -16 0 -16Q20 -16 22 0Z", "#a85a34", stroke="url(#gold)", stroke_width=2.4) + circle(0, 4, 4, "url(#gold)") + "".join(circle(x, -14 + abs(x) * .3, 4.4, "#ffe08a", stroke="#b8742c", stroke_width=1) for x in (-9, 0, 9))
    body += group(chest, 330, 80, 8, 1.1) + "".join(oval(x, y, 5, 3.6, "#ffe08a", stroke="#b8742c", stroke_width=1) for x, y in [(284, 142), (300, 158), (262, 164), (318, 176), (352, 150), (340, 188)])
    save("vela_silk_road", defs, body)


def ballast_elephant_caravan():
    """The Lantern Road: eleven hundred miles, walked by lamplight."""
    defs = (grad("sky", [(0, "#101a44", 1), (0.6, "#5a3a74", 1), (1, "#f09a5a", 1)]) + glow("lamp", "#ffc860", 1.0) + ball("moon", "#ffffff", "#fff0d0", "#e0b890") + grad("beast", [(0, "#8a90b0", 1), (1, "#4a4c70", 1)]) + grad("red", [(0, "#e8483c", 1), (1, "#8a1c2c", 1)]) + grad("gold", GOLD))
    body = stars(38, 110, "#ffeedd") + circle(320, 78, 170, "url(#lamp)", opacity=0.35) + moon(320, 74, 62, "#e0c0a0")
    body += dunes([([(70, 128), (200, 144), (330, 134), (450, 146), (580, 126)], "#7a4a6c", None), ([(80, 158), (210, 150), (330, 160), (460, 152), (580, 160)], "#b0684c", "#7a4048")])
    def elephant(x, y, k, o=1.0):
        out = "".join(path(f"M{a} 16H{a + 17}V56Q{a + 8} 60 {a - 1} 56Z", "#3c3e60") for a in (-34, 16)) + path("M-58 20Q-62 -28 -20 -36Q20 -42 42 -28Q56 -40 74 -32Q92 -22 90 0Q90 28 96 40Q100 48 108 44Q112 52 102 56Q86 58 82 40Q78 24 74 16Q62 26 50 24V56Q40 60 32 56V26Q0 34 -26 26V56Q-36 60 -45 56V28Q-56 32 -58 20Z", "url(#beast)")
        out += path("M44 -28Q30 -34 26 -14Q24 12 44 14Q56 6 54 -14Z", "#6a6e90", stroke="#4a4c70", stroke_width=1.4) + circle(70, -14, 2.8, "#1a1a2c") + path("M76 10Q92 20 104 12Q94 14 82 2Z", "#fff6e0") + line("M-58 0Q-70 14 -66 30", "#4a4c70", 4)
        out += path("M-44 -30Q-10 -46 26 -32L30 6Q-8 18 -44 6Z", "url(#red)") + line("M-44 1Q-8 13 30 1", "#ffd87a", 3) + "".join(line(f"M{a} {10 - abs(a + 7) * .13:.0f}v7", "#ffd87a", 2) for a in range(-42, 32, 8)) + path("M58 -32Q68 -44 80 -30L74 -16L62 -20Z", "url(#red)") + circle(70, -25, 3, "#ffd87a")
        out += "".join(box(a, -76, 3, 40, "url(#gold)", 1) for a in (-32, 14)) + path("M-46 -74Q-10 -86 28 -74L4 -98Q-9 -104 -22 -98Z", "#2ab0a8") + path("M-48 -76H30V-70Q20 -64 12 -70Q2 -64 -6 -70Q-16 -64 -24 -70Q-34 -64 -48 -70Z", "#ffd87a") + circle(-9, -104, 4, "#ffd87a") + box(-32, -46, 49, 10, "url(#red)", 3)
        out += "".join(circle(a, b, 22, "url(#lamp)") + box(a - 4, b - 6, 8, 12, "#fff0b0", 2) + box(a - 5, b - 8, 10, 3, "url(#gold)", 1) for a, b in [(-9, -58), (-46, -58), (30, -58), (108, 34)])
        return group(out, x, y, 0, k, opacity=o)
    body += elephant(116, 130, .5) + elephant(208, 134, .66) + elephant(322, 128, 1.02) + elephant(478, 142, .6)
    body += dunes([([(60, 186), (180, 180), (320, 188), (460, 180), (590, 188)], "#e09a5c", "#a8604a")])
    for x, y in [(36, 178), (92, 176), (236, 184), (420, 184), (538, 180), (600, 184)]:  # lamps set along the way
        body += circle(x, y - 8, 30, "url(#lamp)") + box(x - 5, y - 12, 10, 13, "#fff0b0", 2) + path(f"M{x - 7} {y - 11}L{x} {y - 19}L{x + 7} {y - 11}Z", "#8a4a24") + box(x - 7, y, 14, 3, "#8a4a24", 1)
    save("ballast_elephant_caravan", defs, body)


def corvid_raven_court():
    """The Feathered Court: all rise."""
    defs = (grad("sky", [(0, "#0c1028", 1), (0.6, "#2c3a6c", 1), (1, "#6a80b0", 1)]) + glow("halo", "#c8d8ff", 0.9) + ball("moon", "#ffffff", "#dce6ff", "#8a9cc8") + grad("silver", [(0, "#ffffff", 1), (0.5, "#b0bcd8", 1), (1, "#4c5a80", 1)]) + grad("velvet", [(0, "#4a2a7c", 1), (1, "#1c1040", 1)]) + glow("lamp", "#b0e0ff", 1.0))
    ink = "#0a0c1c"
    body = stars(44, 60) + circle(320, 84, 210, "url(#halo)") + moon(320, 82, 74, "#a8b8dc")
    def raven(x, y, k, s=1, look=0):
        out = path("M-30 26L-52 40L-34 42L-14 28Z", ink) + path("M-34 26Q-26 -8 2 -18Q4 -34 20 -36Q30 -36 34 -28L54 -23L34 -18Q32 -6 26 8Q14 32 -14 32Z", ink) + path("M-28 22Q-12 6 10 4Q2 24 -18 28Z", "#2a3460") + line("M-22 22Q-8 12 4 10M-16 26Q-4 20 0 14", "#4a5c94", 1.3) + circle(24, -28, 2.8, "#c8e8ff") + line("M0 32V42M8 30V42M-4 43H6M4 43H14", ink, 2.4)
        return group(out, x, y, look, f"{k * s} {k}")
    def tree(s):
        return group(line("M-330 214Q-300 120 -240 96Q-190 70 -120 84M-262 106Q-220 60 -170 44Q-150 38 -130 40M-296 140Q-300 70 -276 30L-262 0M-286 70Q-310 40 -330 36M-196 80Q-180 100 -160 104", ink, 9) + line("M-170 44L-150 22M-276 30L-296 8M-150 82L-128 68", ink, 5), 320, 0, 0, f"{s} 1")
    body += tree(1) + tree(-1)
    body += raven(118, 36, .62) + raven(176, 14, .5) + raven(166, 58, .7) + raven(66, 14, .5) + raven(524, 36, .62, -1) + raven(462, 12, .5, -1) + raven(474, 58, .7, -1) + raven(578, 14, .5, -1)
    # The throne: high back, spread feathers, a crown waiting on the seat.
    body += land([(100, 184), (320, 176), (540, 184)], "#141a38")
    fan = "".join(group(path("M0 0Q-11 -50 0 -98Q11 -50 0 0Z", ink, stroke="#5a6ca8", stroke_width=1.4) + line("M0 -10V-86", "#5a6ca8", 1.2), 320, 122, a, 1 - abs(a) * .0022) for a in (-84, 84, -70, 70, -56, 56, -42, 42, -28, 28, -14, 14, 0))
    body += fan + path("M286 178V72Q286 46 320 40Q354 46 354 72V178Z", "url(#silver)") + path("M294 142V76Q294 56 320 50Q346 56 346 76V142Z", "url(#velvet)") + "".join(circle(x, y, 1.7, "#b0bcd8") for x, y in [(308, 76), (332, 76), (320, 90), (308, 104), (332, 104), (320, 64)])
    body += box(274, 138, 92, 13, "url(#velvet)", 4) + box(270, 149, 100, 9, "url(#silver)", 2) + "".join(box(x, 118, 11, 64, "url(#silver)", 3) + circle(x + 5.5, 115, 8, "url(#silver)") for x in (264, 365)) + box(250, 178, 140, 9, "url(#silver)", 2) + box(236, 186, 168, 12, "#4c5a80", 2)
    body += path("M300 138L294 112L307 124L313 104L320 120L327 104L333 124L346 112L340 138Z", "url(#silver)", stroke="#1c2448", stroke_width=1.2) + circle(320, 131, 3.4, "#9ae0ff") + circle(308, 132, 2, "#9ae0ff") + circle(332, 132, 2, "#9ae0ff") + circle(320, 124, 34, "url(#lamp)", opacity=0.7)
    # An empty birdcage, door open, and the two who hold the door.
    for x in (208, 432):
        body += circle(x, 142, 44, "url(#lamp)", opacity=0.8) + line(f"M{x - 16} 168V140Q{x - 16} 118 {x} 116Q{x + 16} 118 {x + 16} 140V168M{x} 116V168M{x - 8} 119V168M{x + 8} 119V168M{x - 16} 142H{x + 16}", "#c8d4f0", 1.8) + box(x - 19, 167, 38, 7, "url(#silver)", 2) + circle(x, 112, 4, "none", stroke="#c8d4f0", stroke_width=2) + circle(x, 152, 5, "#eafaff")
    body += raven(154, 154, .95) + raven(486, 154, .95, -1)
    r = random.Random(7)
    body += "".join(leaf(r.uniform(30, 610), r.uniform(20, 180), r.uniform(9, 16), r.uniform(0, 360), ink, "#5a6ca8", .3) for _ in range(16))
    save("corvid_raven_court", defs, body)


def drogue_owl_strike():
    """The Silent Hour: the mouse saw the moon go out."""
    defs = (grad("sky", [(0, "#080e24", 1), (0.6, "#1c3460", 1), (1, "#4a6c94", 1)]) + glow("halo", "#dce8ff", 0.9) + ball("moon", "#ffffff", "#e4ecff", "#a0b0d4") + grad("wing", [(0, "#f4e4c8", 1), (0.6, "#b08a60", 1), (1, "#6a4a34", 1)]) + ball("eye", "#fff6c0", "#ffc83a", "#c87a1c", 0.5, 0.5) + grad("wheat", [(0, "#d8c088", 1), (1, "#4a4a44", 1)]))
    body = stars(52, 90) + circle(320, 80, 220, "url(#halo)") + moon(320, 78, 74, "#b8c6e4") + ridge(15, 152, 6, "#122444", 30)
    # The owl, wings all the way out, every feather quiet.
    wing = ""
    for row, (n, long, c, w) in enumerate([(11, 118, "url(#wing)", 9), (9, 84, "#d8bc94", 8), (7, 54, "#f4e6cc", 7)]):
        for i in range(n):
            t = i / (n - 1)
            a = 172 - 96 * t
            size = long * (1 - .38 * t)
            ax, ay = 26 + (1 - t) * 58, -24 + (1 - t) * -14 + row * 2
            wing += group(path(f"M0 {-w}Q{size * .7:.0f} {-w * 1.1:.1f} {size:.0f} 0Q{size * .7:.0f} {w * 1.1:.1f} 0 {w}Z", c, stroke="#7a5a40", stroke_width=0.8) + (line(f"M{size * .6:.0f} {-w * .8:.1f}V{w * .8:.1f}M{size * .8:.0f} {-w * .6:.1f}V{w * .6:.1f}", "#7a5a40", 2.4, opacity=0.6) if row == 0 else ""), ax, ay, 180 - a)
    wing += path("M8 -28Q50 -52 96 -40Q92 -28 60 -20Q34 -10 12 4Z", "#f4e6cc", stroke="#7a5a40", stroke_width=1)
    owl = both(wing) + path("M-26 -20Q-34 26 0 56Q34 26 26 -20Z", "url(#wing)") + "".join(path(f"M{x - 5} {y}q5 8 10 0", "none", stroke="#7a5a40", stroke_width=1.6) for y, xs in [(0, (-12, 0, 12)), (11, (-16, -6, 6, 16)), (22, (-10, 0, 10)), (33, (-5, 5))] for x in xs)
    owl += both(line("M8 48L10 62M10 62L4 70M10 62L11 72M10 62L18 69", "#ffc83a", 3.4))
    owl += path("M-30 -28Q-34 -52 -26 -62Q-14 -56 0 -56Q14 -56 26 -62Q34 -52 30 -28Q18 -10 0 -10Q-18 -10 -30 -28Z", "#c8a478", stroke="#7a5a40", stroke_width=1) + both(circle(12, -34, 14, "#fff4e0") + circle(12, -34, 9.5, "url(#eye)") + circle(11, -34, 5, "#12100c") + circle(13.500, -37, 1.8, "#fff")) + path("M0 -30L5 -24L0 -15L-5 -24Z", "#ffb03a") + line("M-26 -58Q-12 -46 0 -40Q12 -46 26 -58", "#7a5a40", 3)
    body += group(owl, 320, 88, 0, 1.02)
    # Below, a field and one small reader of the sky.
    body += land([(80, 178), (240, 172), (400, 174), (560, 178)], "#1c2c3c")
    r = random.Random(30)
    for x in range(4, 640, 9):
        if abs(x - 320) > 44:
            h, l = r.uniform(26, 50), r.uniform(-8, 8)
            body += line(f"M{x} 204Q{x} {190 - h * .4:.0f} {x + l:.0f} {200 - h:.0f}", "url(#wheat)", 1.8) + group("".join(oval(s * 2.4, -k * 4.4, 1.9, 3.4, "#d8c088") for k in range(4) for s in (-1, 1)), x + l, 200 - h, l * 2)
    mouse = path("M-16 8Q-18 -10 0 -12Q10 -12 18 0Q20 6 14 8Z", "#b8a8a0") + circle(3, -13, 6, "#b8a8a0") + circle(3, -13, 3.6, "#e8a8a8") + circle(11, -4, 1.8, "#101010") + circle(19, 1, 1.8, "#e88a94") + line("M-16 6Q-32 10 -36 -4", "#e8a8a8", 2)
    body += group(mouse, 316, 186, -8, 1.0)
    save("drogue_owl_strike", defs, body + leaf(420, 134, 26, 200, "#f4e6cc", "#7a5a40"))


def moth_wings(up, low, edge, eye, dark):
    """Both wings of a big moth, its body at the origin."""
    side = path("M4 -10Q22 -66 92 -72Q112 -70 104 -50Q96 -14 54 0Q26 6 4 2Z", up, stroke=edge, stroke_width=2) + path("M4 2Q40 2 62 16Q74 38 56 54Q30 60 4 14Z", low, stroke=edge, stroke_width=2)
    side += line("M8 -10Q40 -40 88 -62M10 -6Q46 -24 92 -40M10 -2Q40 -8 74 -14M8 6Q34 18 52 44", edge, 1.2, opacity=0.6)
    side += circle(68, -42, 12, dark) + circle(68, -42, 8.5, eye) + circle(66, -44, 3.5, "#ffffff") + circle(42, 28, 8, dark) + circle(42, 28, 5.4, eye) + circle(41, 27, 2, "#fff")
    return both(side)


def hush_moth():
    """Porch Light: somebody left it on."""
    defs = (grad("sky", [(0, "#14141f", 1), (0.6, "#2e2c44", 1), (1, "#54506e", 1)]) + glow("lamp", "#ffe2a0", 1.0) + grad("wing", [(0, "#d8d4dc", 1), (0.6, "#8a8698", 1), (1, "#5a566c", 1)]) + grad("low", [(0, "#a8a4b4", 1), (1, "#5c586e", 1)]) + grad("wall", [(0, "#4a4860", 1), (1, "#2a2838", 1)]) + ball("bulb", "#ffffff", "#ffe8a8", "#ffb84a", 0.5, 0.5))
    body = "".join(box(0, y, 640, 15, "url(#wall)") + box(0, y, 640, 1.6, "#6a6684", opacity=0.7) for y in range(0, 176, 16))
    # The porch: door, window, steps and a boot scraper.
    body += box(66, 26, 88, 150, "#1c1a28", 2) + box(72, 32, 76, 144, "#5a3c50", 2) + "".join(box(x, y, 28, h, "#4a3044", 2) for x in (80, 112) for y, h in [(42, 50), (102, 62)]) + circle(140, 104, 4, "#e0b060") + box(484, 40, 96, 84, "#1c1a28", 2) + box(491, 47, 82, 70, "#2a2c4c") + line("M532 47V117M491 82H573", "#1c1a28", 4) + dots(5, 10, ["#dfe8ff"], (494, 50, 570, 114), (0.7, 1.1)) + box(478, 122, 108, 7, "#6a6684", 2)
    body += box(0, 174, 640, 30, "#3a364c") + "".join(line(f"M{320 + (x - 320) * .9:.0f} 175L{320 + (x - 320) * 1.5:.0f} 200", "#1c1a28", 1.6) for x in range(-60, 720, 34)) + oval(320, 188, 200, 14, "#ffe2a0", opacity=0.22)
    # The lamp, and who came to see it.
    body += circle(320, 72, 230, "url(#lamp)", opacity=0.85) + circle(320, 72, 120, "url(#lamp)")
    body += line("M320 -4V22", "#0e0d16", 5) + path("M288 44Q292 22 320 20Q348 22 352 44Z", "#0e0d16") + circle(320, 58, 21, "url(#bulb)") + line("M300 44V72Q300 82 320 84Q340 82 340 72V44M320 44V84", "#0e0d16", 2.4)
    moth = moth_wings("url(#wing)", "url(#low)", "#4a4658", "#b08ae8", "#2c2838") + "".join(circle(a, b, 7, "#e8e4ec") for a, b in [(-7, -14), (7, -14), (0, -18), (-5, -8), (5, -8)]) + path("M-7 -8Q-9 30 0 44Q9 30 7 -8Z", "#b8b4c4", stroke="#5a566c", stroke_width=1) + line("M-6 4H6M-6 13H6M-5 22H5M-4 31H4", "#5a566c", 1.6) + both(line("M3 -22Q8 -38 22 -42", "#4a4658", 2) + line("M8 -30L16 -30M12 -35L20 -34M7 -27L11 -24", "#4a4658", 1.4))
    body += group(moth, 320, 136, 0, .98)
    def small(x, y, k, t):
        return group(both(path("M0 0Q12 -18 22 -10Q22 2 0 4ZM0 3Q14 4 12 14Q4 14 0 5Z", "#c8c4d0")) + line("M0 -4V10", "#5a566c", 3), x, y, t, k)
    body += small(248, 40, .8, 40) + small(402, 48, .9, -50) + small(376, 18, .55, 120) + small(272, 84, .5, 70) + small(206, 78, .5, 20) + small(446, 92, .5, -30)
    save("hush_moth", defs, body + dots(17, 60, ["#ffe8b8", "#e0d8f0"], (190, 0, 450, 180), (0.6, 1, 1.4), 0.3))


def wane_lunar_moth():
    """Week Nine Hundred: once more round the moon."""
    defs = (grad("sky", [(0, "#06181e", 1), (0.6, "#124048", 1), (1, "#3a8a80", 1)]) + glow("halo", "#c8ffe8", 1.0) + ball("moon", "#ffffff", "#dcfff0", "#8ad0bc") + grad("wing", [(0, "#f0fff0", 1), (0.5, "#a8f0c8", 1), (1, "#4ab8a0", 1)]) + grad("dust", [(0, "#a8ffd8", 0), (1, "#e8fff4", 0.9)], 0, 0, 1, 0))
    body = stars(63, 110, "#dcfff0") + circle(320, 96, 230, "url(#halo)") + moon(320, 96, 84, "#a8dcc8")
    # Her path round it, drawn in dust.
    r = random.Random(9)
    for i in range(260):
        a = r.uniform(0, math.tau)
        wide = 236 + r.gauss(0, 9)
        px, py = math.cos(a) * wide, math.sin(a) * (44 + r.gauss(0, 4))
        c, s = math.cos(-.2), math.sin(-.2)
        x, y = 320 + px * c - py * s, 104 + px * s + py * c
        if not (py < 0 and abs(x - 320) < 84):
            body += circle(x, y, r.choice([.8, 1.2, 1.8, 2.6]), r.choice(["#ffffff", "#a8ffd8", "#e8ffb8"]), opacity=round(r.uniform(.4, 1), 2))
    side = path("M3 -12Q18 -62 84 -76Q102 -78 96 -60Q84 -20 44 -4Q22 2 3 0Z", "url(#wing)", stroke="#e8fff4", stroke_width=1.6) + path("M3 -12Q18 -62 84 -76Q92 -77 96 -73Q44 -60 14 -14Z", "#8a5ab0", opacity=0.8)
    side += path("M3 0Q34 0 46 18Q52 36 40 50Q34 66 44 88Q48 98 38 98Q24 78 24 54Q10 30 3 12Z", "url(#wing)", stroke="#e8fff4", stroke_width=1.6) + line("M8 -8Q40 -30 80 -58M10 -4Q40 -14 66 -28M8 6Q28 16 34 44", "#ffffff", 1.1, opacity=0.8)
    side += circle(56, -38, 8.5, "#2a6a68") + circle(56, -38, 6, "#ffe88a") + circle(55, -39, 2.4, "#fff") + circle(31, 24, 6, "#2a6a68") + circle(31, 24, 4, "#ffe88a")
    moth = both(side) + path("M-6 -14Q-8 22 0 34Q8 22 6 -14Z", "#ffffff") + "".join(circle(a, b, 6, "#ffffff") for a, b in [(-5, -12), (5, -12), (0, -17)]) + both(line("M3 -20Q10 -34 24 -34", "#e8ffb8", 2.4) + line("M9 -28L16 -26M13 -32L21 -29", "#e8ffb8", 1.6))
    body += circle(320, 100, 120, "url(#halo)", opacity=0.6) + group(moth, 320, 98, 10, .98)
    # Marks for the weeks, nine to a row.
    body += "".join(group(crescent(5, "#dcfff0", turn=-20), 458 + (i % 9) * 15, 158 + (i // 9) * 14, opacity=0.75) for i in range(27))
    save("wane_lunar_moth", defs, body)


def null_void_mantis():
    """Hold Still: it has been praying since before you came in."""
    defs = (grad("sky", [(0, "#10081f", 1), (0.6, "#3a1c64", 1), (1, "#7a3aa8", 1)]) + glow("rift", "#d8a0ff", 1.0) + grad("shell", [(0, "#7af0a8", 1), (0.5, "#1c8a5c", 1), (1, "#08342c", 1)]) + grad("blade", [(0, "#ffffff", 1), (1, "#b07aff", 1)]) + grad("glass", [(0, "#c86aff", 0.7), (0.5, "#6a9aff", 0.7), (1, "#ff8ad0", 0.7)], 0, 0, 1, 1) + ball("eye", "#ffffff", "#ff9af0", "#8a2ac0", 0.4, 0.3))
    # A chapel window of the void, with the congregation of one kneeling in front.
    body = box(0, 0, 640, 200, "#1c1034", opacity=0.7) + circle(320, 90, 250, "url(#rift)", opacity=0.55)
    for x, w, h in [(320, 118, 176), (178, 60, 130), (462, 60, 130), (84, 46, 104), (556, 46, 104)]:
        a = w / 2
        shape = f"M{x - a} 184V{184 - h * .6:.0f}Q{x - a} {184 - h * .86:.0f} {x} {184 - h}Q{x + a} {184 - h * .86:.0f} {x + a} {184 - h * .6:.0f}V184Z"
        body += path(shape, "url(#glass)", stroke="#0c0618", stroke_width=6) + line(f"M{x} {184 - h}V184M{x - a} {184 - h * .6:.0f}L{x + a} {184 - h * .3:.0f}M{x + a} {184 - h * .6:.0f}L{x - a} {184 - h * .3:.0f}M{x - a} {184 - h * .3:.0f}L{x} 184L{x + a} {184 - h * .3:.0f}", "#0c0618", 2.6) + circle(x, 184 - h * .66, w * .17, "#f8e8ff", opacity=0.85, stroke="#0c0618", stroke_width=2.4)
    body += box(0, 180, 640, 24, "#0c0618") + circle(320, 90, 110, "url(#rift)", opacity=0.6)
    # Folded forelegs, drawn blades, two patient eyes.
    arm = path("M10 74Q38 84 58 62L66 34Q70 26 62 24Q54 30 50 46L30 58Q16 58 8 52Z", "url(#shell)", stroke="#042018", stroke_width=1.4) + path("M66 32Q58 -10 20 -46Q24 -8 40 16Q48 34 56 40Z", "url(#blade)", stroke="#4a1c8a", stroke_width=1.4) + "".join(path(f"M{x} {y}l-9 1l5 7z", "#e8d0ff", stroke="#4a1c8a", stroke_width=0.8) for x, y in [(30, -10), (36, 2), (42, 13), (49, 24)]) + line("M60 26Q52 -8 28 -36", "#ffffff", 1.6)
    m = path("M-14 46Q-20 100 0 128Q20 100 14 46Z", "url(#shell)", stroke="#042018", stroke_width=1.4) + "".join(path(f"M{-15 + abs(y - 70) * .06:.1f} {y}q15 7 {30 - abs(y - 70) * .12:.1f} 0", "none", stroke="#042018", stroke_width=1.6) for y in (62, 76, 90, 104)) + path("M-9 0H9L14 52Q0 60 -14 52Z", "url(#shell)", stroke="#042018", stroke_width=1.4) + both(arm)
    m += path("M-38 -34Q-20 -26 0 -28Q20 -26 38 -34Q30 -8 8 8Q0 14 -8 8Q-30 -8 -38 -34Z", "url(#shell)", stroke="#042018", stroke_width=1.6) + both(group(oval(0, 0, 12, 15, "url(#eye)", stroke="#042018", stroke_width=1.6), 29, -26, 32) + line("M7 -28Q14 -54 46 -62", "#1c8a5c", 2.2)) + "".join(circle(a, -20, 1.8, "#ffd0ff") for a in (-5, 0, 5)) + path("M-5 4H5L0 12Z", "#042018")
    body += group(m, 320, 78, 0, 1.0)
    for x in (244, 396, 214, 426):
        body += candle(x, 186, 20 if x in (244, 396) else 12, "#d8b8ff") + circle(x, 158 if x in (244, 396) else 168, 20, "url(#rift)")
    save("null_void_mantis", defs, body + dots(33, 60, ["#f0d8ff", "#a8ffd0"], sizes=(0.7, 1.1, 1.7)))


BANNERS = (corona_desert_queen, epoch_sand_king, mirage_desert_fox, vela_silk_road, ballast_elephant_caravan,
           corvid_raven_court, drogue_owl_strike, hush_moth, wane_lunar_moth, null_void_mantis)
