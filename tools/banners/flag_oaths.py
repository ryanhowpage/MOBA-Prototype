"""Flagship banners: oaths, plans, nightmares and getaways. The rules at the top of build.py and skins.py hold."""
import math
import random

from build import glow, grad, save, stars
from scenery import *
from skins import ball, box, circle, cloud, group, line, oval, path, poly, ridge, spark, star

GOLD = [(0, "#fff0a8", 1), (0.5, "#e0a83c", 1), (1, "#8a5a1c", 1)]


def sable_nightmare():
    """Three In The Morning: you have had this one before."""
    defs = (grad("sky", [(0, "#1a1430", 1), (1, "#2e2448", 1)]) + grad("night", [(0, "#0c1038", 1), (1, "#4a4a8a", 1)]) + grad("mist", [(0, "#2a1c44", 1), (1, "#06040c", 1)]) + glow("moonlit", "#c8c8ff", 0.8) + glow("eye", "#c07aff", 1.0) + grad("quilt", [(0, "#6a5a9a", 1), (1, "#2c2450", 1)]) + grad("beam", [(0, "#c8c8ff", 0.4), (1, "#c8c8ff", 0)]) + glow("red", "#ff4a5a", 0.8))
    r = random.Random(3)
    body = "".join(box(x, 0, 18, 170, "#241c40") for x in range(0, 640, 44)) + box(0, 168, 640, 34, "#181026")
    body += box(36, 18, 116, 112, "#4a3e6a", 3) + box(43, 25, 102, 98, "url(#night)") + circle(110, 54, 50, "url(#moonlit)") + group(crescent(15, "#fff8e0"), 110, 54, -20) + "".join(circle(r.uniform(46, 142), r.uniform(28, 118), 1, "#fff") for _ in range(20)) + box(92, 25, 4, 98, "#4a3e6a") + box(43, 72, 102, 4, "#4a3e6a") + path("M43 123L145 123L300 200H130Z", "url(#beam)")
    # A horse of black mist, up out of the headboard, one crescent for a horn.
    body += circle(326, 70, 190, "url(#eye)", opacity=0.4)
    for x, y, s in [(250, 128, 34), (290, 140, 40), (340, 142, 42), (392, 134, 38), (428, 120, 30), (440, 92, 22), (222, 112, 22), (456, 66, 14), (204, 92, 12)]:
        body += circle(x, y, s, "url(#mist)")
    body += path("M396 150Q430 100 402 60Q388 36 360 28L362 6L346 24Q318 24 304 46L258 84Q244 96 254 108Q264 118 282 110L318 98Q322 124 300 150Z", "url(#mist)", stroke="#8a5ad8", stroke_width=1.6) + path("M344 22L338 2L330 28Z", "url(#mist)", stroke="#8a5ad8", stroke_width=1.4)
    body += "".join(path(f"M{360 + i * 7} {28 + i * 12}Q{400 + i * 9} {6 + i * 14} {438 + i * 6} {22 + i * 16}Q{410 + i * 6} {28 + i * 14} {384 + i * 4} {50 + i * 12}Z", "#120a20", stroke="#6a3ab8", stroke_width=1.2) for i in range(5)) + group(crescent(18, "#f4f0ff"), 312, 16, 30)
    body += circle(322, 56, 24, "url(#eye)") + path("M310 58Q322 46 336 54Q326 66 310 58Z", "#e8c8ff") + oval(323, 56, 2, 5, "#1a0a2c") + oval(264, 98, 3.6, 2.4, "#8a5ad8") + path("M258 108Q272 110 284 104", "none", stroke="#8a5ad8", stroke_width=1.6)
    # Eyes where there shouldn't be, all looking at the bed.
    for x, y, k in [(236, 126, .8), (276, 146, 1), (412, 128, 1.1), (436, 98, .8), (376, 148, .9), (446, 64, .55), (214, 104, .6), (344, 126, .8), (500, 40, .6), (560, 60, .8), (606, 32, .6), (196, 30, .6), (532, 100, .7)]:
        body += group(circle(0, 0, 17, "url(#eye)", opacity=.7) + path("M-12 0Q0 -11 12 0Q0 9 -12 0Z", "#f0d8ff") + circle(0, -.5, 4, "#5a1a9a") + circle(0, -.5, 1.8, "#0c0414"), x, y, r.uniform(-14, 14), k)
    body += path("M196 202V162Q196 150 210 150H448Q462 150 462 162V202Z", "url(#quilt)") + "".join(path(poly([(x, 164 + (i % 2) * 14), (x + 13, 157 + (i % 2) * 14), (x + 26, 164 + (i % 2) * 14), (x + 13, 171 + (i % 2) * 14)]), "#a890d8" if i % 3 else "#e0c0e8", opacity=0.6) for i, x in enumerate(range(204, 440, 20))) + path("M206 164Q212 144 244 146Q262 148 258 162Q236 172 206 164Z", "#f0ecff") + box(188, 142, 9, 60, "#5a3a4a", 3) + box(461, 142, 9, 60, "#5a3a4a", 3)
    body += box(500, 140, 86, 62, "#4a3040", 3) + circle(543, 128, 40, "url(#red)") + box(514, 114, 58, 26, "#120c18", 5)
    seg = {"3": "abcdg", "0": "abcdef"}
    cut = {"a": (0, 0, 7, 0), "b": (7, 0, 7, 7), "c": (7, 7, 7, 14), "d": (0, 14, 7, 14), "e": (0, 7, 0, 14), "f": (0, 0, 0, 7), "g": (0, 7, 7, 7)}
    body += "".join(line(f"M{x + cut[c][0]} {120 + cut[c][1]}L{x + cut[c][2]} {120 + cut[c][3]}", "#ff6a70", 2.2) for x, n in [(523, "3"), (541, "0"), (555, "0")] for c in seg[n]) + circle(535.5, 124, 1.3, "#ff6a70") + circle(535.5, 130, 1.3, "#ff6a70")
    save("sable_nightmare", defs, body)


def stowaway_thing_in_the_walls():
    """Check The Closet: you drew it when you were six."""
    defs = (grad("sky", [(0, "#3a4a6a", 1), (1, "#6a6a88", 1)]) + grad("dark", [(0, "#12101e", 1), (1, "#04040a", 1)]) + grad("wood", [(0, "#d8b48a", 1), (1, "#8a6448", 1)]) + glow("lamp", "#ffd88a", 1.0) + grad("floor", [(0, "#a87a5a", 1), (1, "#4a3230", 1)]) + grad("lit", [(0, "#ffe8a8", 0.55), (1, "#ffe8a8", 0)], 0, 0, 1, 0))
    r = random.Random(6)
    body = "".join(box(x, 0, 20, 160, "#4a5a7c", opacity=0.6) for x in range(0, 640, 40)) + "".join(group(path(star(5, 4, 1.8), "#e8e0c0", opacity=0.5), x, y) for x in range(10, 640, 40) for y in range(16, 150, 34)) + box(0, 156, 640, 46, "url(#floor)") + box(0, 152, 640, 7, "#e8dcc8") + "".join(line(f"M0 {y}H640", "#6a4a3c", 1.2) for y in (168, 182))
    # The closet, open just enough.
    body += box(250, 6, 140, 154, "#e8dcc8", 2) + box(258, 14, 124, 146, "url(#dark)")
    body += path("M300 160V72Q300 30 324 28Q350 30 350 72V160Z", "#1e1a30") + "".join(path(f"M{x} 40q{s * 5} -14 {s * 3} -20", "none", stroke="#1e1a30", stroke_width=5, stroke_linecap="round") for x, s in ((314, -1), (336, 1)))
    body += "".join(circle(x, 50, 6, "#fff8c8") + circle(x + 1, 51, 2, "#0a0814") for x in (314, 336)) + path("M294 66Q325 98 356 66Q350 92 325 94Q300 92 294 66Z", "#fffaf0") + "".join(line(f"M{x} {72 + (1 - abs(x - 325) / 30) * 9:.0f}V{84 + (1 - abs(x - 325) / 30) * 9:.0f}", "#1e1a30", 1.5) for x in (304, 311, 318, 325, 332, 339, 346)) + "".join(box(312, y, 26, 11, "#4a3a34", 1) + circle(334, y + 5.5, 1.3, "#ffd070") for y in (104, 120, 136))
    body += path("M258 14L222 2V176L258 160Z", "url(#wood)", stroke="#6a4a34", stroke_width=1.6) + path("M252 24L230 16V78L252 80Z M252 90L230 90V158L252 150Z", "none", stroke="#8a6448", stroke_width=2.4) + circle(228, 88, 3.4, "#ffd070")
    body += path("M382 14L406 6V170L382 160Z", "url(#wood)", stroke="#6a4a34", stroke_width=1.6)
    # Long fingers, round the edge of the door and along the floor.
    body += "".join(path(f"M262 {y}Q246 {y - 7} 234 {y + 1}Q230 {y + 7} 234 {y + 13}", "none", stroke="#0c0a16", stroke_width=5.4, stroke_linecap="round") for y in (96, 107, 118, 129)) + path("M352 152Q390 160 420 176", "none", stroke="#0c0a16", stroke_width=8, stroke_linecap="round") + "".join(path(f"M418 175Q{440 + i * 6} {168 + i * 8} {456 + i * 5} {172 + i * 9}", "none", stroke="#0c0a16", stroke_width=4.4, stroke_linecap="round") for i in range(3))
    # The drawing that started it.
    crayon = "".join(line(d, c, w) for d, c, w in [("M-18 34L-16 -8Q-14 -30 2 -30Q18 -28 18 -6L20 34", "#3a2a6a", 3.4), ("M-12 30L-8 -6M-4 32L-2 -14M4 32L6 -12M12 32L12 -4", "#5a4a9a", 2.6), ("M-10 -28L-16 -42M10 -28L18 -40", "#3a2a6a", 3.4), ("M-13 -4Q2 16 15 -4L12 4Q2 14 -9 4Z", "#e8485a", 2.6), ("M-18 6L-38 -8M20 6L38 -6M-38 -8l-6 -5m6 5l-7 2M38 -6l7 -4m-7 4l6 4", "#3a2a6a", 3)]) + circle(-6, -15, 5, "#ffe08a", stroke="#3a2a6a", stroke_width=2) + circle(9, -15, 6, "#ffe08a", stroke="#3a2a6a", stroke_width=2) + circle(-5, -14, 1.6, "#3a2a6a") + circle(10, -14, 1.6, "#3a2a6a")
    body += group(box(-54, -52, 108, 96, "#fffaf0", 1, stroke="#c8b8a0", stroke_width=1.2) + line("M-48 38Q-20 34 0 38T48 36", "#4aa860", 3.4) + circle(38, -38, 7, "none", stroke="#ffb030", stroke_width=3) + line("M38 -52v4M52 -38h-4M27 -47l3 3", "#ffb030", 2.4) + crayon + "".join(box(x - 8, -56, 16, 8, "#e8d8a0", opacity=0.85) for x in (-44, 44)), 140, 74, -4, 1.0)
    # The bed is a good distance away, and has a night light on.
    body += circle(486, 126, 74, "url(#lamp)") + path("M476 140L480 116Q486 108 492 116L496 140Z", "#ffe8a8") + box(474, 139, 24, 18, "#8a5a44", 1)
    body += box(516, 88, 8, 84, "#8a5a44", 3) + box(520, 128, 130, 40, "#5a8ac8", 4) + path("M520 128H650V144Q600 152 560 142Q540 138 520 146Z", "#8ab4e8") + path("M526 124Q528 108 552 110Q572 112 570 128Z", "#ffffff") + path("M562 128Q562 104 594 104Q622 104 626 128Z", "#6a9ad8") + "".join(circle(x, 121, 5.600, "#ffffff") + circle(x - 1.500, 121, 2.3, "#16161f") for x in (584, 600)) + path("M574 112Q592 100 612 112", "none", stroke="#4a78b8", stroke_width=3) + "".join(path(f"M{x} 128q2 -7 7 -7t6 7z", "#ffd8b8") for x in (570, 612))
    body += "".join(group(box(-12, -2.4, 20, 4.8, c, 1) + path("M8 -2.4L14 0L8 2.4Z", c), x, y, t) for x, y, t, c in [(110, 178, 20, "#e8485a"), (150, 188, -30, "#3a2a6a"), (184, 176, 60, "#ffb030"), (76, 188, -10, "#4aa860")])
    save("stowaway_thing_in_the_walls", defs, body)


def zerus_smoke_and_mirrors():
    """For My Last Trick: nothing up his sleeve. No arm, either."""
    defs = (grad("sky", [(0, "#160c2c", 1), (1, "#4a1e5a", 1)]) + grad("smoke", [(0, "#e0a8ff", 1), (0.5, "#9a4ae0", 1), (1, "#4a1a8a", 1)]) + glow("lit", "#c878ff", 0.9) + grad("hat", [(0, "#4a4a68", 1), (0.5, "#1e1c30", 1), (1, "#0a0814", 1)], 0, 0, 1, 0) + grad("gold", GOLD) + glow("bulb", "#ffe090", 1.0) + grad("table", [(0, "#c8344a", 1), (1, "#5a0e24", 1)]))
    r = random.Random(52)
    body = "".join(path(f"M320 -40L{320 + math.sin(math.radians(a)) * 480:.0f} {-40 + math.cos(math.radians(a)) * 480:.0f}L{320 + math.sin(math.radians(a + 7)) * 480:.0f} {-40 + math.cos(math.radians(a + 7)) * 480:.0f}Z", "#6a2c7a", opacity=0.45) for a in range(-84, 84, 14)) + circle(320, 80, 210, "url(#lit)")
    body += "".join(circle(x, y, 12, "url(#bulb)") + circle(x, y, 3.4, "#fff4c0") for x, y in [(18 + i * 43.1, 10 + math.sin(i / 14 * math.pi) * 14) for i in range(15)])
    # The smoke comes up out of the hat, and is delighted to see you.
    puffs = [(320, 122, 20), (306, 106, 22), (338, 104, 24), (284, 84, 26), (358, 82, 26), (320, 78, 42), (300, 56, 32), (342, 56, 32), (320, 42, 34), (262, 62, 14), (380, 60, 14), (252, 48, 9), (392, 44, 9)]
    body += "".join(circle(x, y, s, "url(#smoke)") for x, y, s in puffs) + path("M252 48Q224 42 214 62Q210 78 226 78Q236 76 232 68M392 44Q420 36 432 54Q438 70 422 72Q412 70 416 62", "none", stroke="#b06af0", stroke_width=8, stroke_linecap="round")
    body += "".join(path(f"M{320 + s * 32} {48}Q{320 + s * 18} {46} {320 + s * 10} {62}Q{320 + s * 24} {68} {320 + s * 32} {48}Z", "#fff4b0") + circle(320 + s * 19, 58, 2.6, "#2a0c44") for s in (-1, 1)) + path("M284 74Q320 90 356 74Q348 106 320 108Q292 106 284 74Z", "#2a0c44") + path("M287 77Q320 92 353 77L350 86Q320 99 290 86Z", "#ffffff") + "".join(line(f"M{x} {82 + (1 - abs(x - 320) / 36) * 3:.0f}v9", "#2a0c44", 1.2) for x in (298, 309, 320, 331, 342))
    # It wears the hat's twin.
    top = path("M-22 0L-25 -34Q0 -39 25 -34L22 0Q0 6 -22 0Z", "url(#hat)") + path("M-22.500 -9L-22 0Q0 6 22 0L22.500 -9Q0 -3 -22.5 -9Z", "#c8344a") + oval(0, 0, 38, 7, "url(#hat)") + path("M-22 -2Q0 4 22 -2", "none", stroke="#c8344a", stroke_width=5)
    body += group(top, 326, 20, 10, .62)
    body += path("M230 200L244 168H396L410 200Z", "url(#table)") + oval(320, 168, 78, 9, "#e85a6a") + "".join(path(f"M{x} 170v8q6 8 12 0v-8z", "url(#gold)") for x in range(246, 390, 16))
    body += path("M284 164L276 126H364L356 164Q320 172 284 164Z", "url(#hat)") + path("M278 134L280 143Q320 151 360 143L362 134Q320 142 278 134Z", "#c8344a") + oval(320, 126, 58, 9, "url(#hat)", stroke="#6a6a90", stroke_width=1) + oval(320, 125, 42, 5.500, "#8a3ad8")
    # Doves one way, cards the other, and a wand with nobody holding it.
    dove = path("M-24 4Q-8 -4 2 -2Q-6 -24 -22 -28Q4 -30 14 -6Q22 -12 28 -8L34 -5L28 -3Q26 8 8 10Q-6 12 -14 8L-28 12Z", "#ffffff") + path("M4 -2Q8 -20 24 -28Q22 -12 13 -2Z", "#d8d0f0") + circle(26, -7, 1.3, "#2a0c44")
    body += "".join(group(dove, x, y, t, f"{-k} {k}") for x, y, t, k in [(170, 70, 12, 1.0), (108, 48, 18, .85), (120, 108, 6, .8), (52, 78, 14, .7)])
    pip = {0: (path("M0 -6L5 0L0 6L-5 0Z", "#e8344a")), 1: path("M0 6L-6 -1Q-6 -6 -3 -6Q0 -6 0 -3Q0 -6 3 -6Q6 -6 6 -1Z", "#e8344a"), 2: path("M0 -6L6 1Q6 5 3 5Q1 5 1 3L2 7H-2L-1 3Q-1 5 -3 5Q-6 5 -6 1Z", "#1c1630")}
    body += "".join(group(box(-13, -19, 26, 38, "#ffffff", 3, stroke="#b8a8d0", stroke_width=0.8) + pip[i % 3] + group(pip[i % 3], -8, -13, 0, .42) + group(pip[i % 3], 8, 13, 180, .42), x, y, t, k) for i, (x, y, t, k) in enumerate([(462, 104, -20, .9), (494, 76, 6, .95), (530, 58, 26, 1), (570, 54, 44, .95), (606, 66, 66, .9), (516, 116, 40, .85), (560, 104, 70, .85)]))
    body += group(box(-34, -2.500, 68, 5, "#1c1630", 2) + box(-34, -2.5, 12, 5, "#ffffff", 2) + box(22, -2.5, 12, 5, "#ffffff", 2), 452, 160, -34) + spark(482, 138, 13, "#fff4b0") + spark(496, 156, 6, "#fff4b0") + "".join(group(path("M-7 -14H5V2Q5 12 -4 12Q-10 10 -8 2Z", "#ffffff") + "".join(line(f"M{-5 + i * 4} -2v6", "#c8b8e0", 1) for i in range(3)) + box(-9, -20, 16, 7, "#c8b8e0", 2), x, y, t) for x, y, t in [(178, 166, -20), (206, 176, 14)])
    save("zerus_smoke_and_mirrors", defs, body + dots(33, 50, ["#e0a8ff", "#fff0c0"]))


def drone_druid_wild_hunt():
    """The Midnight Ride: you hear the horn first."""
    defs = (grad("sky", [(0, "#071820", 1), (0.6, "#154048", 1), (1, "#4a8a7a", 1)]) + ball("moon", "#ffffff", "#e0fff0", "#98c8b8") + glow("halo", "#c0ffe0", 0.8) + grad("wolf", [(0, "#eafff8", 0.95), (1, "#6ae0d0", 0.35)], 0, 0, 1, 0) + grad("spirit", [(0, "#1c3a34", 1), (1, "#06100e", 1)]) + grad("ground", [(0, "#123028", 1), (1, "#040c0a", 1)]) + glow("eye", "#a0ffd8", 1.0))
    r = random.Random(12)
    body = stars(122, 80, "#d8fff0") + circle(320, 70, 220, "url(#halo)") + moon(320, 72, 58, "#a8d0c0")
    body += "".join(path(f"M{x} 200L{x + 4} 0H{x + w - 3}L{x + w} 200Z", "#0a2228") + "".join(line(f"M{x + w / 2:.0f} {y}l{s * l} {-l * .7:.0f}", "#0a2228", 4) for y, s, l in [(40, -1, 26), (70, 1, 30), (24, 1, 20)]) for x, w in [(12, 20), (66, 14), (120, 11), (512, 11), (560, 15), (606, 22)])
    # The rider is a forest with antlers.
    antler = path("M8 -28Q20 -52 14 -78M14 -46Q30 -54 36 -74M18 -62Q36 -66 48 -84M12 -36Q34 -36 50 -52", "none", stroke="#0c201c", stroke_width=5, stroke_linecap="round")
    spirit = path("M-22 -8Q-26 -34 0 -36Q26 -34 22 -8Q18 14 0 20Q-18 14 -22 -8Z", "url(#spirit)") + path("M-20 4Q-70 14 -86 90H86Q70 14 20 4Q0 24 -20 4Z", "url(#spirit)") + "".join(path(f"M{s * 6} -10L{s * 17} -15L{s * 15} -5Z", "#c0ffe0") + circle(s * 12, -10, 13, "url(#eye)") for s in (-1, 1)) + path("M-6 2L0 12L6 2", "none", stroke="#4a8a78", stroke_width=2)
    body += group(both(antler) + spirit, 320, 92, 0, .95) + "".join(pine(x, y, h, "#0c221c", "#3a7a68") for x, y, h in [(262, 132, 30), (278, 118, 34), (362, 118, 34), (380, 132, 30), (246, 146, 26), (396, 146, 26)])
    body += group(path("M-34 -10Q-10 22 34 8L38 20Q-16 38 -40 -6Z", "#e8d8b0", stroke="#5a4024", stroke_width=1.6) + "".join(line(d, "#a87a3c", 3) for d in ("M-20 6l-6 9", "M4 16l-1 12")) + oval(37, 14, 4, 7.500, "#5a4024"), 324, 136, -8, .8)
    # The wolves were already here.
    wolf = path("M58 -8L46 -14L44 -24L37 -15Q26 -12 14 -8Q-14 -14 -30 -6Q-44 -12 -62 -4Q-48 -2 -36 4Q-40 14 -56 20L-60 28L-46 22Q-30 18 -22 8Q0 14 16 8L36 20L54 20L40 12L30 2Q40 2 58 -2Z", "url(#wolf)") + circle(47, -10, 1.6, "#0a3a3a")
    wisps = path("M-60 -4Q-86 -12 -110 0M-50 8Q-80 6 -100 14", "none", stroke="#a0fff0", stroke_width=2, stroke_linecap="round", opacity=0.6)
    body += path("M0 200V170Q160 154 320 164Q480 154 640 170V200Z", "url(#ground)")
    body += "".join(group(wisps + wolf, x, y, t, f"{k * f} {k}") for x, y, t, k, f in [(206, 158, -4, .8, -1), (122, 142, 4, .66, -1), (100, 178, -2, 1.05, -1), (434, 158, -4, .8, 1), (520, 142, 4, .66, 1), (540, 178, -2, 1.05, 1)])
    body += "".join(leaf(r.uniform(0, 640), r.uniform(10, 190), 11, r.uniform(0, 360), r.choice(["#8ae0b0", "#3a8a70", "#d8e8a0"]), fat=.4) for _ in range(30))
    save("drone_druid_wild_hunt", defs, body)


def cordon_unbroken_line():
    """Hold The Line: until relieved. That was nine hundred years ago."""
    defs = (grad("sky", [(0, "#0e1a3c", 1), (0.6, "#2c4a7a", 1), (1, "#a8b8c8", 1)]) + grad("ghost", [(0, "#d8f0ff", 0.85), (1, "#5a9ae8", 0.25)]) + grad("shield", [(0, "#c8e4ff", 0.95), (0.5, "#5a98e0", 0.85), (1, "#23509a", 0.85)]) + grad("oak", [(0, "#d8b078", 1), (1, "#7a4e30", 1)]) + grad("steel", [(0, "#ffffff", 1), (1, "#8a98b0", 1)]) + glow("lit", "#a8d8ff", 0.9) + grad("grass", [(0, "#4a6a5a", 1), (1, "#16242c", 1)]))
    body = stars(123, 80) + circle(320, 70, 230, "url(#lit)")
    # A giant's helm and shoulders in blue light, behind them all.
    body += path("M150 170Q168 112 244 104Q270 100 272 84V44Q276 4 320 2Q364 4 368 44V84Q370 100 396 104Q472 112 490 170Z", "url(#ghost)", stroke="#e8f8ff", stroke_width=1.6) + path("M320 2V30M282 52H358M320 52V96", "none", stroke="#f4fcff", stroke_width=5) + path("M284 58H312V66H284ZM328 58H356V66H328Z", "#0e1a3c") + "".join(line(f"M{x} 78V{y}", "#0e1a3c", 2.4) for x, y in [(294, 92), (303, 94), (337, 94), (346, 92)]) + path("M320 4Q300 -14 270 -8Q296 0 304 10Z", "#d8f0ff", opacity=0.8) + "".join(path(f"M{320 + s * 82} 108Q{320 + s * 128} 116 {320 + s * 148} 150M{320 + s * 70} 122Q{320 + s * 110} 130 {320 + s * 126} 162", "none", stroke="#e8f8ff", stroke_width=2, opacity=0.8) for s in (-1, 1))
    def shield(f, mark, rim="#eaf6ff"):
        return path("M-25 -36H25V4Q25 30 0 44Q-25 30 -25 4Z", f, stroke=rim, stroke_width=2.4) + mark
    blue = lambda i: shield("url(#shield)", [path("M-3 -30H3V34H-3Z M-19 -12H19V-6H-19Z", "#eaf6ff"), path("M-20 14L0 -8L20 14V22L0 0L-20 22Z", "#eaf6ff"), group(path(star(8, 13, 5), "#eaf6ff"), 0, -2)][i % 3])
    body += path("M0 200V164Q160 152 320 158Q480 152 640 164V200Z", "url(#grass)")
    body += "".join(line(f"M{x} 176L{x + (x - 320) * .02:.0f} {62 + abs(x - 320) * .05:.0f}", "#a8c8e8", 2.4) + path(f"M{x + (x - 320) * .02 - 5:.0f} {64 + abs(x - 320) * .05:.0f}l5 -16l5 16z", "#e8f8ff") for x in range(26, 640, 49) if abs(x - 320) > 70)
    body += "".join(group(blue(i), x, 148, 0, 1.0) for i, x in enumerate([20, 69, 118, 167, 216, 424, 473, 522, 571, 620])) + "".join(group(blue(i + 1), x, 150, 0, 1.02) for i, x in enumerate([266, 374]))
    # The one that is wood. Nine hundred years of dents.
    oak = path("M-29 -42H29V6Q29 36 0 52Q-29 36 -29 6Z", "url(#oak)", stroke="url(#steel)", stroke_width=5) + "".join(line(f"M{x} -40V{y}", "#6a4028", 1.6) for x, y in [(-14, 32), (0, 46), (14, 32)]) + circle(0, -4, 11, "url(#steel)", stroke="#5a6478", stroke_width=1.4) + "".join(circle(x, y, 2.2, "#ffffff") for x, y in [(-24, -36), (24, -36), (-24, 4), (24, 4), (0, 44)]) + line("M-22 -26L-8 -14M10 14L20 6M-18 14L-10 24M12 -28L20 -22", "#4a2a18", 2.4) + line("M22 -10L44 -20M21 -4L40 -6", "#c8b8a0", 2.6) + path("M44 -20l7 -5l-3 7zM40 -6l8 -3l-5 6z", "#ffffff")
    body += circle(320, 140, 70, "url(#lit)") + group(oak, 320, 140, 0, 1.08)
    body += "".join(line(f"M{x} 200q{d} -10 {d} -{h}", "#7a9a88", 1.8) for x, d, h in [(40, 3, 16), (92, -3, 13), (150, 2, 17), (204, -2, 12), (262, 3, 13), (378, -3, 13), (436, 3, 15), (500, -2, 12), (560, 3, 17), (610, -3, 14)]) + "".join(circle(x, y, 3, c) for x, y, c in [(43, 183, "#ff8a8a"), (152, 182, "#ffffff"), (439, 184, "#ff8a8a"), (563, 182, "#ffffff")])
    save("cordon_unbroken_line", defs, body)


def vigil_oathkeeper():
    """One Word: she wrote it herself."""
    defs = (grad("sky", [(0, "#0c1230", 1), (0.6, "#2a3468", 1), (1, "#7a6a98", 1)]) + glow("lit", "#fff0b8", 1.0) + grad("steel", [(0, "#ffffff", 1), (0.5, "#c8d4f0", 1), (0.51, "#8a98c8", 1), (1, "#b8c4e8", 1)], 0, 0, 1, 0) + grad("gold", GOLD) + grad("stone", [(0, "#a8a8c0", 1), (1, "#3e3e60", 1)]) + grad("beam", [(0, "#fff4c8", 0.7), (1, "#fff4c8", 0)]) + grad("wing", [(0, "#ffffff", 0.95), (1, "#ffe0a0", 0.55)], 0, 0, 1, 0))
    body = stars(124, 110) + "".join(path(f"M{x - 34} 176V60Q{x - 34} 14 {x} -6Q{x + 34} 14 {x + 34} 60V176Z", "#1a2050") + path(f"M{x - 34} 176V60Q{x - 34} 14 {x} -6Q{x + 34} 14 {x + 34} 60V176", "none", stroke="#6a70a8", stroke_width=5) for x in (60, 150, 490, 580)) + "".join(box(x - 7, 0, 14, 178, "url(#stone)") for x in (14, 105, 196, 444, 535, 626))
    body += path("M280 -4H360L410 180H230Z", "url(#beam)") + circle(320, 84, 190, "url(#lit)", opacity=0.8)
    # Wings made of written light, line after line of it.
    q = random.Random(1)
    wing = ""
    for i, l in enumerate([128, 136, 134, 122, 104, 82]):
        script, x = "", 20
        while x < l:
            w = q.uniform(5, 14)
            script += path(f"M{x:.0f} 0q{w * .25:.1f} -7 {w * .5:.1f} 0t{w * .5:.1f} 0", "none", stroke="#fff8d8", stroke_width=2, stroke_linecap="round")
            x += w + 3
        wing += group(path(f"M8 -5Q{l * .5:.0f} -12 {l + 8} 0Q{l * .5:.0f} 10 8 6Z", "url(#wing)", opacity=0.42) + script, 0, i * 9, -44 + i * 14)
    body += group(both(wing), 320, 70)
    # The sword, point down in the step, and its one word.
    sword = path("M-9 -14H9V96L0 116L-9 96Z", "url(#steel)", stroke="#4a5688", stroke_width=1.2) + path("M-44 -22Q-30 -14 0 -16Q30 -14 44 -22L40 -8Q20 -4 0 -5Q-20 -4 -40 -8Z", "url(#gold)", stroke="#6a4010", stroke_width=1.2) + box(-5, -50, 10, 32, "#3a4a98", 2) + "".join(line(f"M-5 {y}L5 {y - 4}", "#ffe08a", 1.6) for y in (-24, -31, -38, -45)) + circle(0, -57, 8, "url(#gold)", stroke="#6a4010", stroke_width=1.2) + circle(0, -57, 3.6, "#8ad0ff")
    word = path("M0 8q-5 6 0 12q5 6 0 12M-4 38q4 -6 4 0q0 8 4 2M0 48q-5 5 0 10t0 10M-4 74q8 -4 4 4t4 4", "none", stroke="#ff9a30", stroke_width=2.6, stroke_linecap="round")
    body += circle(320, 92, 60, "url(#lit)") + group(sword + word, 320, 68, 0, 1.0)
    body += path("M210 200L226 184H414L430 200Z", "url(#stone)") + path("M262 184L272 168H368L378 184Z", "url(#stone)") + line("M272 168H368M226 184H414", "#e8e8f8", 1.6) + path("M308 170L320 164L332 170L326 176H314Z", "#fff4c8")
    # The page it was written on, signed and sealed.
    body += group(path("M-34 -22Q-30 -28 -22 -26H30Q36 -26 36 -20V20Q36 26 30 26H-28Q-36 26 -34 18Z", "#fff4d8", stroke="#b8986a", stroke_width=1.2) + path("M-14 -4q5 -10 10 0t10 0q4 -7 9 0", "none", stroke="#2a2a5a", stroke_width=3, stroke_linecap="round") + line("M-22 12H8", "#b8986a", 1.4) + circle(22, 12, 8, "#c8344a") + group(path(star(4, 5, 2), "#ff9aa0"), 22, 12), 168, 176, -8) + group(path("M0 0Q-4 -30 14 -52Q20 -30 6 -2Z", "#ffffff", stroke="#a8a8d0", stroke_width=1) + line("M2 8L8 -30", "#a8a8d0", 1.4), 212, 184, 18) + "".join(candle(x, 190, h, "#fff4e0", 1.2) for x, h in [(470, 24), (490, 34), (510, 18), (122, 20)])
    save("vigil_oathkeeper", defs, body + dots(34, 40, ["#fff0b0"], (190, 10, 450, 160)))


def truss_master_builder():
    """Page Two: the plan is forty years long."""
    defs = (grad("sky", [(0, "#123a80", 1), (1, "#0c2658", 1)]) + grad("stone", [(0, "#f0e8d8", 1), (1, "#a89c90", 1)], 0, 0, 1, 0) + glow("lit", "#8ac8ff", 0.7) + grad("wood", [(0, "#d8a060", 1), (1, "#8a5630", 1)]) + grad("roof", [(0, "#e8704a", 1), (1, "#9a3428", 1)]))
    body = "".join(line(f"M{x} 0V200", "#4a80d0", .7 if x % 80 else 1.4, opacity=0.6) for x in range(0, 641, 16)) + "".join(line(f"M0 {y}H640", "#4a80d0", .7 if y % 80 else 1.4, opacity=0.6) for y in range(0, 201, 16)) + circle(330, 90, 230, "url(#lit)")
    ln = "#d8f0ff"
    # A castle: drawn on the right, built on the left, and the join is moving.
    def tower(x, w, top, base, solid_, spire=True):
        n = max(3, int(w // 9))
        step = w / (2 * n - 1)
        teeth = "".join(f"M{x + i * 2 * step:.1f} {top}V{top - 8}H{x + (i * 2 + 1) * step:.1f}V{top}" for i in range(n))
        if solid_:
            out = box(x, top, w, base - top, "url(#stone)") + "".join(box(x + i * 2 * step, top - 8, step, 9, "url(#stone)") for i in range(n)) + "".join(line(f"M{x + (j % 2) * 7} {top + 10 + j * 10}h{w * .4:.0f}", "#b8a898", 1.4) for j in range(int((base - top - 10) // 10))) + path(f"M{x + w / 2 - 4} {top + 26}V{top + 16}q4 -6 8 0v10z", "#3a4a78")
            return out + (path(f"M{x - 4} {top - 8}L{x + w / 2} {top - 8 - w * 1.1:.0f}L{x + w + 4} {top - 8}Z", "url(#roof)") + line(f"M{x + w / 2} {top - 8 - w * 1.1:.0f}v-12", "#fffaf0", 1.6) + path(f"M{x + w / 2} {top - 20 - w * 1.1:.0f}l13 4l-13 4z", "#ffd04a") if spire else "")
        out = line(f"M{x} {base}V{top}H{x + w}V{base}{teeth}", ln, 1.8) + line(f"M{x + w / 2 - 4} {top + 26}V{top + 16}q4 -6 8 0v10z", ln, 1.4)
        return out + (line(f"M{x - 4} {top - 8}L{x + w / 2} {top - 8 - w * 1.1:.0f}L{x + w + 4} {top - 8}Z", ln, 1.8) + line(f"M{x + w / 2} {top - 24 - w * 1.1:.0f}V{base + 8}", ln, .9, stroke_dasharray="8 3 2 3") if spire else "")
    body += tower(180, 34, 74, 164, True) + tower(214, 54, 108, 164, True, False) + tower(268, 38, 58, 164, True) + box(306, 100, 16, 64, "url(#stone)")
    body += tower(368, 38, 58, 164, False) + tower(406, 54, 108, 164, False, False) + tower(460, 34, 74, 164, False) + line("M306 100H368M306 164H494", ln, 1.8) + path("M322 164V100H306V164Z", "url(#stone)") + "".join(box(322 + (j % 3) * 7 - 4, 104 + j * 10, 10, 8, "url(#stone)", 1) for j in range(6)) + path("M326 164V138Q337 122 348 138V164", "none", stroke=ln, stroke_width=1.8)
    body += "".join(box(x, y, 13, 9, "url(#stone)", 1, stroke=ln, stroke_width=1) for x, y in [(340, 84), (354, 72), (336, 58), (350, 46), (362, 90)]) + "".join(line(f"M{x + 6} {y + 12}v7", ln, 1.2, stroke_dasharray="2 2") for x, y in [(340, 84), (354, 72), (336, 58)])
    # Measurements, with ticks, all the way round it.
    body += line("M180 182H494M180 176V188M494 176V188M306 178V186M514 58V164M508 58H520M508 164H520", ln, 1.4) + "".join(line(f"M{x} 179V185", ln, 1) for x in range(196, 494, 16)) + path("M368 20A52 52 0 0 1 430 60", "none", stroke=ln, stroke_width=1.2, stroke_dasharray="5 3") + "".join(path(f"M{x} 182l{s * 8} -3v6z", ln) for x, s in ((180, 1), (494, -1)))
    body += "".join(line(d, "#d8a060", 3) for d in ("M168 166V60", "M176 166V60", "M160 134H182", "M160 104H182", "M160 74H182")) + line("M168 134L176 104L168 74", "#d8a060", 1.8)
    # Page one is done. Page two is under his cup.
    body += group(box(-48, -34, 96, 72, "#1c4a98", 1, stroke="#d8f0ff", stroke_width=1.6) + line("M-34 20V-6L-18 -20L-2 -6V20ZM-24 20V6H-12V20M10 -20H38M10 -12H34M10 -4H38M10 4H30", ln, 1.6) + path("M48 38L30 38L48 20Z", "#0a1e48") + path("M30 38L48 20L34 22Z", "#d8f0ff"), 82, 116, -8) + group("".join(box(-44 + i * 1.500, -26 - i * 2, 88, 58, "#1c4a98", 1, stroke="#d8f0ff", stroke_width=0.8) for i in range(7)), 568, 158, 5)
    body += group(path("M-15 -14H15L12 14H-12Z", "#fffaf0") + path("M15 -8Q28 -8 25 2Q22 9 13 6", "none", stroke="#fffaf0", stroke_width=4) + oval(0, -14, 15, 4, "#6a4028") + "".join(path(f"M{x} -20q5 -6 0 -12", "none", stroke="#ffffff", stroke_width=2, opacity=0.6) for x in (-5, 5)), 572, 116) + group(path("M0 -56L-5 -50L-20 4L-17 10L-13 5L0 -42L13 5L17 10L20 4L5 -50Z", "#e0b050", stroke="#6a4010", stroke_width=1) + circle(0, -52, 5, "#ffe8a0", stroke="#6a4010", stroke_width=1), 126, 40, -28, .8) + group(box(-34, -3, 60, 6, "#ffc840", 1) + path("M26 -3L38 0L26 3Z", "#ffe8c8") + path("M34 -1L38 0L34 1Z", "#2a2a3a") + box(-41, -3, 7, 6, "#f08a90", 2), 74, 182, 10)
    save("truss_master_builder", defs, body)


def strafe_double_trouble():
    """Same Train Twice: the second time, it stopped for her."""
    defs = (grad("sky", [(0, "#2a1c4a", 1), (0.5, "#b84a5a", 1), (1, "#ffb860", 1)]) + glow("sun", "#ffe8a0", 1.0) + grad("mesa", [(0, "#c8584a", 1), (1, "#6a2438", 1)]) + grad("sand", [(0, "#d8885a", 1), (1, "#5a2830", 1)]) + grad("engine", [(0, "#5a5a70", 1), (1, "#14121e", 1)]) + grad("gold", GOLD) + glow("lamp", "#fff4c0", 1.0) + grad("steam", [(0, "#ffffff", 0.95), (1, "#ffd8c0", 0.7)]))
    r = random.Random(2)
    body = stars(126, 50) + circle(320, 118, 230, "url(#sun)") + circle(320, 120, 42, "#fff0b8")
    body += "".join(path(d, "url(#mesa)") for d in ("M-6 160V74H26L34 92H78L90 160Z", "M96 160V104H140L152 160Z", "M646 160V70H606L598 96H556L544 160Z", "M536 160V110H494L484 160Z"))
    body += path("M0 200V156Q160 148 320 154Q480 148 640 156V200Z", "url(#sand)") + "".join(group(box(-5, -32, 10, 34, "#3a5a48", 5) + path("M-5 -14H-14V-24M5 -10H14V-22", "none", stroke="#3a5a48", stroke_width=6, stroke_linecap="round", stroke_linejoin="round"), x, y, 0, k) for x, y, k in [(116, 168, .9), (62, 178, 1.2), (516, 168, .9), (586, 180, 1.2)])
    # The engine, head on, brakes hard on.
    body += path("M246 204L292 158H348L394 204Z", "#3a2028") + "".join(line(f"M{320 - 30 - i * 13} {162 + i * 9}H{320 + 30 + i * 13}", "#8a5a3c", 4) for i in range(5)) + line("M296 160L258 204M344 160L382 204", "#e8e0f0", 3)
    body += "".join(circle(x, y, s, "url(#steam)", opacity=o) for x, y, s, o in [(300, 8, 20, .9), (326, 2, 24, .9), (350, 14, 16, .8), (270, 18, 14, .7), (374, 4, 14, .6), (232, 158, 20, .8), (210, 166, 15, .7), (408, 158, 20, .8), (430, 166, 15, .7)])
    body += path("M306 40L302 16H338L334 40Z", "url(#engine)") + box(298, 12, 44, 8, "url(#gold)", 2) + box(268, 92, 104, 50, "#1c1826", 4) + circle(320, 82, 47, "url(#engine)", stroke="url(#gold)", stroke_width=5) + circle(320, 82, 35, "none", stroke="#8a8aa0", stroke_width=1.6) + "".join(circle(320 + math.cos(a) * 40, 82 + math.sin(a) * 40, 2, "#ffe08a") for a in (math.tau * i / 16 for i in range(16))) + circle(320, 72, 60, "url(#lamp)") + circle(320, 72, 15, "#fffbe0", stroke="url(#gold)", stroke_width=4)
    body += group(path(star(5, 11, 5), "url(#gold)"), 320, 102) + box(260, 128, 120, 12, "#c8344a", 2) + "".join(circle(x, 134, 7, "url(#gold)") for x in (276, 364)) + path("M266 140H374L392 172H248Z", "#8a2434") + "".join(line(f"M{320 + i * 11} 142L{320 + i * 15} 171", "#ffd070", 2.4) for i in range(-4, 5))
    # She left her hat on the cowcatcher, and the poster has been corrected.
    body += group(path("M-30 2Q-18 -3 -13 -2Q-14 -20 -5 -20Q0 -16 5 -20Q14 -20 13 -2Q18 -3 30 2Q14 9 0 8Q-14 9 -30 2Z", "#5a2c2c", stroke="#2a1014", stroke_width=1.2) + path("M-13 -3Q0 2 13 -3L13 -7Q0 -3 -13 -7Z", "#ffd04a"), 320, 146, -6, .95)
    poster = box(-27, -36, 54, 72, "#f4dcb0", 1, stroke="#8a5a34", stroke_width=1.4) + "".join(box(-19 + i * 8, -31, 5.500, 7, "#5a2c2c", 1) for i in range(5)) + path("M-15 14Q-14 -2 0 -3Q14 -2 15 14Z", "#8a5a44") + circle(0, -8, 9, "#8a5a44") + path("M-18 -12Q0 -8 18 -12Q9 -16 8 -20H-8Q-9 -16 -18 -12Z", "#5a2c2c") + path("M-9 -6H9L0 5Z", "#e8344a") + line("M-14 22H14", "#e8344a", 2) + "".join(circle(x, 28, 2.4, "#5a2c2c") for x in (-6, 0, 6))
    body += box(162, 90, 6, 94, "#5a3428") + group(poster, 165, 100, -4) + box(475, 90, 6, 94, "#5a3428") + group(poster + "".join(circle(x, y, 2.4, "#2a1014") for x, y in [(-18, -14), (16, 4), (-8, 20)]), 478, 100, 5)
    # Two gold guns crossed on two aces.
    gun = path("M-30 -8H16V-12H20V2H2L-2 6H-12L-18 24Q-26 28 -32 22L-26 2Q-34 0 -30 -8Z", "url(#gold)", stroke="#6a4010", stroke_width=1.2) + path("M-6 6Q-4 13 -12 12", "none", stroke="#6a4010", stroke_width=2)
    body += "".join(group(box(-13, -19, 26, 38, "#fffaf0", 3, stroke="#8a7a70", stroke_width=0.8) + path("M0 -9L6 0L0 9L-6 0Z" if c else "M0 -9L8 1Q8 6 4 6Q2 6 1 4L3 10H-3L-1 4Q-2 6 -4 6Q-8 6 -8 1Z", "#e8344a" if c else "#1c1826"), x, 182, t) for x, t, c in [(92, -16, 1), (112, 10, 0), (536, -10, 0), (556, 14, 1)]) + group(gun, 214, 190, 12, .8) + group(gun, 426, 190, -12, "-0.8 0.8")
    save("strafe_double_trouble", defs, body)


def coupler_transcontinental():
    """Coast To Coast: noon sharp, ready or not."""
    defs = (grad("sky", [(0, "#0c1034", 1), (0.6, "#3a3a7a", 1), (1, "#e88a6a", 1)]) + grad("black", [(0, "#5a5a74", 1), (0.5, "#1e1c2c", 1), (1, "#0a0812", 1)]) + grad("gold", GOLD) + grad("beam", [(0, "#fff8d0", 0), (1, "#fff8d0", 0.85)], 0, 0, 1, 0) + glow("lamp", "#fff4c0", 1.0) + grad("smoke", [(0, "#ffffff", 0.9), (1, "#c8b8e0", 0.6)]) + grad("sea", [(0, "#4ab0d8", 1), (1, "#14407a", 1)]) + grad("land", [(0, "#c88a5a", 1), (1, "#4a2a34", 1)]))
    body = stars(127, 170) + ridge(26, 140, 14, "#4a3a6a", 40)
    # Sea to sea, with everything in between.
    body += path("M0 200V166Q160 158 320 162Q480 158 640 166V200Z", "url(#land)") + path("M-6 160Q50 158 88 170Q70 188 96 206H-6Z", "url(#sea)") + path("M646 160Q590 158 552 170Q570 188 544 206H646Z", "url(#sea)") + "".join(waves(y, "#d8f8ff", 26, 4, 1.6, 0, a, b) for y, a, b in [(174, 0, 60), (188, 0, 66), (174, 596, 640), (188, 590, 640)])
    body += "".join(group(line("M0 0V-20", "#5a3a3c", 2.4) + path("M0 -20q-10 -3 -14 5M0 -20q10 -3 14 5M0 -20q-7 -8 -14 -5M0 -20q7 -8 14 -5", "none", stroke="#3a8a5a", stroke_width=3), x, 168) for x in (102, 116)) + "".join(pine(x, 170, h, "#1c4a3c") for x, h in [(526, 26), (540, 20), (514, 18)])
    # The track has left the ground: one long loop of light.
    def rail(o):
        return f"M96 {178 + o * .4:.0f}Q220 {182 + o * .4:.0f} 330 {150 + o}Q470 {106 + o} 530 {56 + o * .7:.0f}Q560 {20 + o * .5:.0f} 520 {10 + o * .4:.0f}Q470 {2 + o * .4:.0f} 420 {24 + o * .4:.0f}"
    pts = []
    for (a, b, c) in [((96, 178), (220, 182), (330, 150)), ((330, 150), (470, 106), (530, 56)), ((530, 56), (560, 20), (520, 10)), ((520, 10), (470, 2), (420, 24))]:
        for i in range(11):
            t = i / 11
            pts.append(((1 - t) ** 2 * a[0] + 2 * t * (1 - t) * b[0] + t * t * c[0], (1 - t) ** 2 * a[1] + 2 * t * (1 - t) * b[1] + t * t * c[1]))
    body += "".join(line(f"M{x - 2:.0f} {y - 2:.0f}L{x + 3:.0f} {y + 13 - i * .15:.0f}", "#ffd890", 3, opacity=.85) for i, (x, y) in enumerate(pts)) + line(rail(0), "#8ae0ff", 7, opacity=0.35) + line(rail(0), "#e8fcff", 2.6) + line(rail(11), "#8ae0ff", 7, opacity=0.35) + line(rail(11), "#e8fcff", 2.6)
    body += "".join(circle(x, y, s, "url(#smoke)", opacity=o) for x, y, s, o in [(268, 40, 13, .95), (246, 30, 17, .9), (216, 24, 21, .8), (178, 24, 23, .65), (136, 30, 22, .5), (94, 40, 19, .35)])
    # A gold and black express, climbing.
    loco = box(-92, -34, 34, 44, "url(#black)", 3) + box(-98, -40, 46, 7, "url(#gold)", 2) + box(-86, -28, 20, 16, "#ffe8a0", 2) + box(-60, -22, 104, 32, "url(#black)", 9) + "".join(box(x, -23, 4, 34, "url(#gold)", 1) for x in (-38, -12, 14)) + path("M20 -22L15 -48H37L32 -22Z", "url(#black)") + box(12, -52, 28, 7, "url(#gold)", 2) + path("M-30 -22Q-30 -34 -20 -34Q-10 -34 -10 -22Z", "url(#gold)") + path("M42 -20Q52 -20 52 -6Q52 9 42 9Z", "url(#gold)") + circle(47, -26, 8, "url(#gold)") + circle(50, -26, 5, "#fffbe0")
    loco += path("M44 10H54L82 30H40Z", "url(#gold)", stroke="#6a4010", stroke_width=1) + "".join(line(f"M{46 + i * 3} 12L{46 + i * 9} 29", "#6a4010", 1.4) for i in range(4)) + "".join(circle(x, 17, q, "#1a1624", stroke="url(#gold)", stroke_width=3) + "".join(line(f"M{x} 17L{x + math.cos(a) * (q - 2):.1f} {17 + math.sin(a) * (q - 2):.1f}", "#e0a83c", 1.6) for a in (math.tau * i / 6 for i in range(6))) for x, q in [(-72, 14), (-40, 14), (-8, 14), (24, 9)]) + line("M-72 17H-8", "#fff0a8", 3.4)
    car = lambda c: box(-38, -26, 76, 32, c, 4) + box(-41, -31, 82, 7, "url(#gold)", 2) + "".join(box(-31 + i * 17, -18, 11, 13, "#ffe8a0", 1) for i in range(4)) + "".join(circle(x, 10, 8, "#1a1624", stroke="url(#gold)", stroke_width=2.4) for x in (-24, 24))
    body += path("M640 20L374 96V108L640 108Z", "url(#beam)", opacity=0.0) + group(car("#8a2434"), 146, 166, 1, .84) + group(car("#23407a"), 214, 163, -5, .86)
    body += group(path("M52 -26L190 -64V4Z", "#fff8d0", opacity=0.4) + loco, 322, 130, -17, 1.0) + group(circle(0, 0, 24, "url(#lamp)"), 362, 90)
    body += group(circle(0, 0, 17, "#fffaf0", stroke="url(#gold)", stroke_width=4) + "".join(group(line("M0 -14V-11", "#2a2434", 1.6), turn=30 * i) for i in range(12)) + line("M0 0V-11M0 0V-7", "#2a2434", 2.6), 456, 134) + line("M456 154V178", "#c8a878", 3)
    save("coupler_transcontinental", defs, body)


def goobler_pickle_king():
    """Royal Reserve: he read the small print on the crown."""
    defs = (grad("sky", [(0, "#3a1a3a", 1), (1, "#6a2c4a", 1)]) + grad("brine", [(0, "#e8ffb0", 0.95), (0.5, "#a0d850", 0.95), (1, "#4a8a2c", 1)]) + glow("lit", "#c8ff70", 0.9) + ball("pickle", "#c8f088", "#6ab03c", "#24581e") + grad("gold", GOLD) + grad("lid", [(0, "#ffffff", 1), (0.5, "#d8b850", 1), (1, "#8a641c", 1)]) + grad("shelf", [(0, "#a8683c", 1), (1, "#4a2820", 1)]) + grad("velvet", [(0, "#c8344a", 1), (1, "#6a1024", 1)]) + grad("glass", [(0, "#ffffff", 0.6), (1, "#ffffff", 0.05)], 0, 0, 1, 0))
    r = random.Random(9)
    body = "".join(box(x, 0, 22, 170, "#7a3a5a", opacity=0.4) for x in range(0, 640, 44)) + circle(320, 90, 230, "url(#lit)", opacity=0.75)
    body += "".join(path(f"M{x} 0H{x + 54}V96L{x + 27} 78L{x} 96Z", "url(#velvet)") + line(f"M{x + 3} 91L{x + 27} 74L{x + 51} 91", "#ffd860", 2.4) + group(path("M-13 8L-16 -8L-6 0L0 -13L6 0L16 -8L13 8Z", "url(#gold)"), x + 27, 40) for x in (22, 564))
    def pick(k=1.0, face=False):
        out = path("M-13 -34Q-14 -48 0 -48Q14 -48 14 -32Q18 0 13 32Q10 46 -1 46Q-14 46 -14 30Q-18 0 -13 -34Z", "url(#pickle)", stroke="#1c4a18", stroke_width=1.4) + "".join(circle(x, y, 1.9, "#d8f8a0") for x, y in [(-7, -26), (6, -18), (-9, 14), (8, 10), (2, 28), (-6, 34), (9, -34)])
        if face:
            out += "".join(circle(x, -12, 4.2, "#ffffff") + circle(x, -11, 1.8, "#16240e") for x in (-6, 6)) + path("M-6 -1Q0 5 6 -1", "none", stroke="#1c4a18", stroke_width=2, stroke_linecap="round")
        return group(out, k=k)
    def jar(w, h, inside):
        return path(f"M{-w} {-h + 14}Q{-w} {-h} {-w + 12} {-h}H{w - 12}Q{w} {-h} {w} {-h + 14}V-10Q{w} 0 {w - 10} 0H{-w + 10}Q{-w} 0 {-w} -10Z", "url(#brine)", stroke="#f4ffe0", stroke_width=2.4) + inside + path(f"M{-w + 7} {-h + 18}Q{-w + 7} {-h + 9} {-w + 14} {-h + 9}H{-w + 20}V-12H{-w + 7}Z", "url(#glass)") + box(-w + 6, -h - 12, 2 * w - 12, 14, "url(#lid)", 3, stroke="#6a4a14", stroke_width=1) + "".join(line(f"M{-w + 12 + i * 7} {-h - 9}V{-h - 1}", "#8a641c", 1.2) for i in range(int((2 * w - 20) // 7)))
    body += box(0, 164, 640, 12, "url(#shelf)") + box(0, 176, 640, 26, "#3a1c24")
    dill = "".join(line(f"M0 0Q{a} -14 {a * 1.7:.0f} -30M{a * .9:.0f} -14l-5 -6M{a * .9:.0f} -14l6 -5M{a * 1.3:.0f} -22l-5 -5M{a * 1.3:.0f} -22l5 -4", "#3a8a3c", 1.6) for a in (-7, 0, 7))
    # The household: small jars bowing toward the big one.
    for x, w, h, t in [(110, 24, 58, 0), (170, 28, 70, 0), (470, 28, 70, 0), (530, 24, 58, 0)]:
        body += group(jar(w, h, group(pick(.52 if h < 60 else .62, True), 0, -h * .48, 7 if x < 320 else -7) + "".join(circle(r.uniform(-w + 6, w - 6), r.uniform(-h + 12, -6), 1.8, "#f4ffd8") for _ in range(6))), x, 164)
        body += group(path("M-9 5L-11 -6L-4 0L0 -9L4 0L11 -6L9 5Z", "#fffaf0", stroke="#c8b890", stroke_width=0.8), x, 164 - h - 15)
    body += group(jar(66, 134, group(dill, -42, -6, -6, 1.3) + group(dill, 44, -6, 6, 1.3) + group(pick(1.0, True), 0, -64, 0, 1.12) + "".join(circle(r.uniform(-56, 56), r.uniform(-122, -8), r.choice([1.8, 2.6, 3.4]), "#f8ffe0", opacity=0.85) for _ in range(26)) + "".join(circle(x, y, 3.4, "#e8b840") for x, y in [(-34, -14), (-22, -9), (26, -10), (36, -30), (-44, -40)])), 320, 166)
    body += group(path("M-30 12L-36 -20L-17 -4L0 -30L17 -4L36 -20L30 12Q0 20 -30 12Z", "url(#gold)", stroke="#6a4010", stroke_width=1.4) + "".join(circle(x, y, 3.6, c) for x, y, c in [(-36, -21, "#e8344a"), (0, -31, "#e8344a"), (36, -21, "#e8344a"), (-15, 7, "#8ae060"), (0, 9, "#e8344a"), (15, 7, "#8ae060")]), 320, 98 - 58 + 14, 0, .42) + path("M268 72H372V84Q320 92 268 84Z", "#c8344a", opacity=0.0)
    body += group(path("M-54 -9H54L46 0L54 9H-54L-46 0Z", "url(#velvet)", stroke="#ffd860", stroke_width=1.4) + "".join(box(-34 + i * 11, -3.500, 7, 7, "#ffe08a", 1) for i in range(7)), 320, 156)
    # The crown's small print, under glass.
    body += group(box(-26, -18, 52, 34, "#fffaf0", 1) + "".join(line(f"M-20 {-12 + i * 4}H{18 - (i * 7) % 11}", "#6a5a5a", 1) for i in range(7)), 236, 186, -6) + group(circle(0, 0, 14, "#e8ffff", opacity=0.6) + circle(0, 0, 14, "none", stroke="url(#gold)", stroke_width=3.4) + line("M10 10L24 24", "#8a5a2c", 5) + line("M-8 -3H7M-8 3H4", "#3a2a2a", 2), 246, 182) + group(path("M-26 0H26L20 12H-20Z", "#8a5a34") + "".join(circle(x, 13, 6, "#4a2c20", stroke="#d8a060", stroke_width=1.6) for x in (-14, 14)) + line("M-18 0V-24M18 0V-24", "#8a5a34", 2) + "".join(path(f"M{-26 + i * 13} -24h13v5q-6.500 5 -13 0z", "#8ae060" if i % 2 else "#fffaf0") for i in range(4)), 406, 182, 0, .92)
    save("goobler_pickle_king", defs, body)


def rime_last_winter():
    """Do Not Thaw: nobody told him about the dragon."""
    defs = (grad("sky", [(0, "#0a1a3c", 1), (0.7, "#2a5a90", 1), (1, "#8ac8e8", 1)]) + grad("ice", [(0, "#f4fdff", 1), (0.5, "#8ad0f4", 1), (1, "#2a6ab8", 1)]) + grad("ice2", [(0, "#c8f0ff", 0.95), (1, "#4a90d0", 0.8)]) + glow("lit", "#c8f4ff", 0.9) + grad("pod", [(0, "#e8f0f8", 1), (1, "#6a80a0", 1)]) + grad("window", [(0, "#ffe0a0", 1), (1, "#f09a5a", 1)]) + glow("eye", "#4affff", 1.0) + grad("snow", [(0, "#ffffff", 1), (1, "#a8ccec", 1)]))
    r = random.Random(14)
    body = stars(129, 70) + circle(320, 90, 230, "url(#lit)")
    # Wings of ice from edge to edge, and a skull asleep on top of the pod.
    wing = path("M40 74Q90 6 178 -2L300 24Q276 34 268 56Q244 44 226 58Q216 78 196 74Q176 68 164 92Q148 112 124 100Q100 88 40 122Z", "url(#ice2)", stroke="#f4fdff", stroke_width=2) + "".join(line(d, "#f4fdff", 3.4, opacity=.95) for d in ("M44 84Q110 20 178 -2", "M178 -2Q230 20 268 56", "M178 -2Q206 30 226 58", "M176 0Q186 40 196 74", "M172 2Q168 50 164 92", "M164 6Q140 60 124 100")) + path("M176 0L186 -20L192 4Z", "url(#ice)")
    body += group(both(wing), 320, 44)
    body += path("M0 200V170Q120 156 240 168H400Q520 156 640 170V200Z", "url(#snow)")
    skull = path("M-54 6Q-62 -26 -36 -42L-62 -74Q-26 -66 -14 -48H14Q26 -66 62 -74L36 -42Q62 -26 54 6Q46 22 32 26L24 56Q0 70 -24 56L-32 26Q-46 22 -54 6Z", "url(#ice)", stroke="#f4fdff", stroke_width=2) + "".join(circle(s * 27, -4, 26, "url(#eye)") + path(f"M{s * 12} 2L{s * 40} -16Q{s * 44} 4 {s * 30} 12Q{s * 16} 14 {s * 12} 2Z", "#0c2450") + circle(s * 28, -1, 3.4, "#a8ffff") + oval(s * 9, 42, 3.4, 6, "#1c4a88") + path(f"M{s * 44} 8L{s * 70} 2L{s * 48} 18Z M{s * 36} 24L{s * 58} 26L{s * 34} 34Z", "url(#ice)") for s in (-1, 1)) + line("M0 -44L-6 -24L4 -10L-2 8M-34 -34L-22 -22M34 -34L24 -24", "#5aa8e0", 2) + "".join(path(f"M{x} {54 + (3 - abs(x) / 8)}l4 15l4 -15z", "#ffffff") for x in (-22, -12, -2, 8, 16))
    body += group(skull, 320, 72, 0, .84)
    # The pod: warm inside, a clock set for spring, and a sleeper's slippers.
    pod = box(-74, -32, 148, 62, "url(#pod)", 28, stroke="#3a5070", stroke_width=2) + box(-50, -21, 100, 34, "url(#window)", 15, stroke="#3a5070", stroke_width=2.4) + path("M-42 13Q-34 -8 -14 -8Q0 -8 2 4H40Q46 8 44 13Z", "#5a7ab8") + path("M-36 -2Q-26 -12 -14 -4L-16 8H-36Z", "#ffffff") + path("M-46 -8Q-30 -20 0 -18", "none", stroke="#ffffff", stroke_width=3, stroke_linecap="round", opacity=0.8) + "".join(circle(x, 22, 2.6, c) for x, c in [(-16, "#5affa0"), (-6, "#5affa0"), (4, "#5affa0"), (14, "#ff6a5a")]) + path("M-74 -8Q-62 -34 -30 -33H30Q62 -34 74 -8Q60 -20 40 -20L34 -12L26 -21L14 -13L4 -21L-8 -12L-16 -21L-30 -13L-40 -21Q-60 -20 -74 -8Z", "#ffffff")
    body += group(pod, 320, 164, 0, 1.0) + "".join(path(f"M{x} 200L{x - 9} {188 - h * .5:.0f}L{x + 2} {186 - h}L{x + 10} {190 - h * .4:.0f}L{x + 12} 200Z", "url(#ice)", stroke="#f4fdff", stroke_width=1) for x, h in [(30, 40), (52, 24), (112, 30), (190, 26), (208, 14), (430, 14), (450, 28), (526, 30), (586, 24), (608, 42)])
    body += group("".join(circle(s * 10, -15, 7, "#ffd04a", stroke="#8a5a1c", stroke_width=1.2) for s in (-1, 1)) + circle(0, 0, 16, "#fffaf0", stroke="#e8583c", stroke_width=4) + line("M-10 13L-14 20M10 13L14 20", "#e8583c", 3.4) + "".join(leaf(0, 0, 7, 72 * i - 90, "#ff9ac0", fat=.6) for i in range(5)) + circle(0, 0, 2.4, "#ffe08a"), 152, 172) + group(box(-22, -30, 44, 25, "#ffe0a0", 2, stroke="#8a5a34", stroke_width=2) + line("M0 -5V14", "#8a5a34", 4) + "".join(line(f"M0 -17L{math.cos(a) * 9:.1f} {-17 + math.sin(a) * 9:.1f}", "#3a7ac8", 2) for a in (math.radians(d) for d in range(30, 390, 60))) + line("M-14 -27L14 -8", "#e8485a", 0.01), 486, 176, 5)
    save("rime_last_winter", defs, body + flakes(35, 70))


def oort_long_winter():
    """Ninety Winters: the first was hard. After that, she ran it."""
    defs = (grad("sky", [(0, "#0c1638", 1), (0.6, "#3a5a94", 1), (1, "#c8d8f0", 1)]) + grad("ice", [(0, "#ffffff", 1), (0.5, "#a0d8f8", 1), (1, "#3a78c0", 1)]) + glow("lit", "#d8f4ff", 0.9) + grad("snow", [(0, "#ffffff", 1), (1, "#a0c0e8", 1)]) + grad("log", [(0, "#8a5a40", 1), (1, "#3e2628", 1)]) + glow("lamp", "#ffc060", 1.0) + grad("tail", [(0, "#c8f0ff", 0), (1, "#ffffff", 0.9)], 0, 0, 1, 0))
    r = random.Random(90)
    body = stars(130, 110) + circle(320, 84, 210, "url(#lit)")
    # A belt of frozen comets round the throne's back.
    for i in range(13):
        a = math.pi + math.pi * i / 12
        x, y = 320 + math.cos(a) * 262, 128 + math.sin(a) * 112
        body += group(path("M-40 0Q-20 -7 0 -6V6Q-20 7 -40 0Z", "url(#tail)") + path(poly([(math.cos(math.tau * k / 6) * 8, math.sin(math.tau * k / 6) * 7) for k in range(6)]), "url(#ice)", stroke="#ffffff", stroke_width=1), x, y, math.degrees(math.atan2(math.cos(a) * -112, math.sin(a) * 262)), .8 + (i % 3) * .2)
    body += "".join(pine(x, 176, h, "#1c3a5c", "#ffffff") for x, h in [(20, 84), (54, 62), (92, 74), (548, 74), (586, 62), (622, 84)]) + path("M0 200V170Q160 154 320 164Q480 154 640 170V200Z", "url(#snow)")
    # A throne that grew by itself, one winter at a time.
    for x, h, w in [(236, 74, 10), (252, 104, 11), (268, 132, 12), (286, 150, 13), (304, 164, 13), (322, 174, 15), (340, 162, 13), (358, 148, 13), (374, 130, 12), (390, 102, 11), (406, 72, 10)]:
        body += path(f"M{x - w} 178L{x - w * .8:.0f} {186 - h * .7:.0f}L{x} {182 - h}L{x + w * .8:.0f} {188 - h * .72:.0f}L{x + w} 178Z", "url(#ice)", stroke="#ffffff", stroke_width=1.2) + path(f"M{x} {182 - h}L{x + w * .8:.0f} {188 - h * .72:.0f}L{x + w} 178H{x + 2}Z", "#4a8ad0", opacity=0.45)
    body += path("M258 152H384L394 182H248Z", "url(#ice)", stroke="#ffffff", stroke_width=1.4) + path("M270 150Q320 132 372 150V164Q320 174 270 164Z", "#8a6a5a") + "".join(path(f"M{x} {152 + (i % 2) * 5}l3 8l3 -8", "none", stroke="#c8a890", stroke_width=1.8) for i, x in enumerate(range(276, 366, 9))) + "".join(path(f"M{x - 9} 154V124L{x} 112L{x + 9} 124V154Z", "url(#ice)", stroke="#ffffff", stroke_width=1.2) for x in (254, 388))
    body += group(path("M-30 10L-34 -14L-24 -4L-18 -30L-10 -6L0 -42L10 -6L18 -30L24 -4L34 -14L30 10Q0 17 -30 10Z", "url(#ice)", stroke="#ffffff", stroke_width=1.6) + circle(0, 4, 4, "#4affff") + circle(-14, 3, 2.6, "#4affff") + circle(14, 3, 2.6, "#4affff"), 321, 142, 0, .8)
    # The first cabin, still there, still lit. Snowshoes by the door.
    body += circle(150, 156, 60, "url(#lamp)") + "".join(box(120, 146 + i * 8, 62, 8, "url(#log)", 4) + "".join(circle(x, 150 + i * 8, 4, "#d8a878") for x in (120, 182)) for i in range(4)) + path("M106 150L151 116L196 150Q186 142 176 146Q164 136 151 142Q138 136 126 146Q116 142 106 150Z", "#ffffff") + box(158, 128, 10, 12, "#5a3a34") + box(156, 125, 14, 4, "#ffffff", 2) + box(130, 153, 14, 12, "#ffe0a0", 1) + line("M137 153V165M130 159H144", "#5a3a34", 1.4) + box(156, 154, 14, 24, "#4a2c28", 1)
    body += group("".join(group(oval(0, 0, 6, 17, "none", stroke="#a86a3c", stroke_width=2.4) + line("M-5 -6L5 2M5 -6L-5 2M-5 6H5M0 14V24", "#d8b088", 1.2), s * 7, 0, s * 12) for s in (-1, 1)), 200, 166, 0, .9) + "".join(oval(x, y, 7, 2.6, "#7aa0d0", opacity=0.8) for x, y in [(216, 188), (232, 182), (196, 192), (248, 188)])
    # Ninety notches on a post.
    body += box(470, 104, 24, 80, "url(#log)", 3) + oval(482, 104, 12, 4, "#e0b88c") + path("M468 106Q470 94 482 95Q494 94 496 106Q488 101 482 104Q476 101 468 106Z", "#ffffff") + "".join(line(f"M{474 + j * 6} {112 + i * 4.4:.1f}h3.600", "#f0d0a8", 1.2) for i in range(15) for j in range(3)) + group(line("M0 0L20 -20", "#8a5a40", 4) + path("M14 -26Q26 -30 30 -18L22 -14Z", "url(#ice)", stroke="#ffffff", stroke_width=1), 494, 150)
    body += "".join(path(f"M{x} -2h{w}l{-w / 2:.0f} {h}z", "url(#ice)", opacity=0.9) for x, w, h in [(r.uniform(0, 630), r.uniform(6, 12), r.uniform(8, 32)) for _ in range(38)])
    save("oort_long_winter", defs, body + flakes(36, 80))


BANNERS = (sable_nightmare, stowaway_thing_in_the_walls, zerus_smoke_and_mirrors, drone_druid_wild_hunt, cordon_unbroken_line, vigil_oathkeeper,
           truss_master_builder, strafe_double_trouble, coupler_transcontinental, goobler_pickle_king, rime_last_winter, oort_long_winter)
