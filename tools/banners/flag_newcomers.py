"""Flagship banners of the seventeen newest Voyagers. The rules at the top of build.py and skins.py hold."""
import math
import random

from build import glow, grad, save, stars
from deep_newcomers import polar, taper
from scenery import *
from skins import ball, bolt, box, circle, cloud, group, line, oval, path, poly, ridge, spark, star

GOLD = [(0, "#fff0a8", 1), (0.5, "#e0a83c", 1), (1, "#8a5a1c", 1)]
SILVER = [(0, "#ffffff", 1), (0.5, "#c4cadc", 1), (1, "#5e6684", 1)]


def sapper_issue_number_one():
    """To Be Continued: pencil, then print, then color."""
    defs = (grad("sky", [(0, "#2a1c3a", 1), (1, "#5a3a5a", 1)]) + grad("dawn", [(0, "#7a3ab0", 1), (1, "#f0a040", 1)]) + grad("suit", [(0, "#ffe050", 1), (1, "#f0a020", 1)]))
    r = random.Random(10)
    body = "".join(circle(x + (y // 14 % 2) * 7, y, 2.2, "#7a5078", opacity=0.6) for y in range(6, 200, 14) for x in range(4, 640, 14))
    paper, ink = "#f8f2e4", "#1c1824"
    def panel(pts, inside, fill):
        return path(poly([(x + 5, y + 6) for x, y in pts]), "#160e20", opacity=0.6) + path(poly(pts), fill) + inside + path(poly(pts), "none", stroke=paper, stroke_width=7, stroke_linejoin="miter") + path(poly(pts), "none", stroke=ink, stroke_width=2)
    # One: pencil. A wall, a fuse, and a lot of rubbing out.
    a = [(44, 24), (212, 14), (196, 182), (36, 176)]
    one = "".join(line(f"M{x} {y}l{l} {-l * .5:.0f}", "#a49e94", 1, opacity=0.8) for x, y, l in [(r.uniform(50, 168), r.uniform(60, 170), r.uniform(14, 28)) for _ in range(60)])
    one += "".join(line(d, "#3a3640", 2) for d in ("M60 164L62 78L112 70L116 164", "M62 100L114 94M61 124L115 120M60 146L116 144M86 74L88 97M76 100L77 122M98 97L99 120M88 122L89 146", "M58 166L200 162", "M132 160V126Q132 118 140 118H158Q166 118 166 126V160Z", "M149 118Q152 98 172 92Q184 88 184 74")) + line("M59 163L64 76L110 73", "#6a6670", 1) + spark(184, 68, 12, "#3a3640") + "".join(line(f"M{184 + math.cos(q) * 13:.0f} {68 + math.sin(q) * 13:.0f}L{184 + math.cos(q) * 19:.0f} {68 + math.sin(q) * 19:.0f}", "#3a3640", 1.6) for q in (math.tau * i / 9 for i in range(9)))
    body += panel(a, one, "#f4f0e8")
    # Three goes under two: the page is running out.
    c = [(420, 18), (600, 26), (604, 178), (436, 186)]
    three = "".join(path(f"M512 102L{512 + math.cos(q - .06) * 78:.0f} {102 + math.sin(q - .06) * 66:.0f}L{512 + math.cos(q + .06) * 78:.0f} {102 + math.sin(q + .06) * 66:.0f}Z", "#ffd860", opacity=0.7) for q in (math.tau * i / 14 for i in range(14))) + "".join(box(x, 176 - h, w, h, "#4a2470") + "".join(box(x + 4 + i * 8, 182 - h + j * 11, 4, 5, "#ffd860") for i in range(int(w // 9)) for j in range(int(h // 14))) for x, w, h in [(438, 26, 46), (466, 22, 32), (560, 24, 38), (584, 20, 54)])
    three += group(path(star(12, 62, 38), "#fff4c0", stroke=ink, stroke_width=3) + path(star(12, 44, 27, -80), "#ff9a30", stroke=ink, stroke_width=2) + path(star(12, 24, 14, -70), "#fffbe8", stroke=ink, stroke_width=2), 514, 96, 8) + "".join(path(f"M{x} {y}l{s} {-s * .4:.0f}l{s * .3:.0f} {s * .8:.0f}l{-s} {s * .3:.0f}z", "#c0a0e0", stroke=ink, stroke_width=1.6) for x, y, s in [(450, 52, 12), (572, 60, 13), (462, 122, 11), (566, 128, 12), (506, 30, 9), (528, 164, 10)])
    body += panel(c, three, "url(#dawn)")
    # Two: two inks and a hammer on its way down.
    b = [(222, 8), (424, 22), (410, 190), (208, 184)]
    two = "".join(circle(x + (y // 9 % 2) * 4.5, y, 1.0 + 2.2 * max(0, (y - 60) / 130), "#f08a30") for y in range(14, 190, 9) for x in range(222, 420, 9) if x > 214 + (y < 40) * 8 and x < 408)
    two += "".join(line(f"M{x} 26L{x + 26} {y}", ink, w) for x, y, w in [(244, 86, 3), (266, 74, 2), (290, 60, 3), (372, 64, 2), (388, 80, 3)])
    ham = path("M-44 -24H44L50 -16V20L44 28H-44L-50 20V-16Z", "#f08a30", stroke=ink, stroke_width=4) + path("M-50 6V20L-44 28H44L50 20V6Z", ink) + box(-8, -86, 16, 62, paper, 2, stroke=ink, stroke_width=4) + "".join(line(f"M-8 {y}L8 {y + 8}", ink, 3) for y in (-78, -64, -50, -36)) + line("M-36 -14H20", paper, 5)
    two += group(ham, 318, 106, 24, 1.0) + path("M246 176L268 158L280 170L300 150L314 168L340 152L350 170L376 160L390 180Z", paper, stroke=ink, stroke_width=3)
    body += panel(b, two, "#f6ead0")
    # The corner of the next page.
    body += path("M640 200V130Q622 150 598 160Q612 176 596 200Z", paper, stroke=ink, stroke_width=2) + path("M640 130Q622 150 598 160Q622 160 640 150Z", "#c8b8a8") + "".join(circle(x, 184, 3, ink) for x in (610, 621, 632))
    save("sapper_issue_number_one", defs, body)


def stoker_walking_volcano():
    """The Island Stood Up: it had been thinking about it for a while."""
    defs = (grad("sky", [(0, "#241a3c", 1), (0.5, "#9a4a5a", 1), (1, "#ffc080", 1)]) + grad("rock", [(0, "#4a4048", 1), (1, "#1c1820", 1)]) + grad("lava", [(0, "#fff0a0", 1), (0.5, "#ff9a30", 1), (1, "#e0601c", 1)]) + grad("sea", [(0, "#c87a70", 1), (1, "#2a2a50", 1)]) + glow("fire", "#ffb050", 1.0) + glow("lamp", "#ffe8a0", 1.0))
    body = stars(101, 40, "#ffe8d8") + circle(320, 34, 210, "url(#fire)")
    # Ash, drawn as the big soft clouds it is.
    body += "".join(cloud(x, y, k, c, .92) for x, y, k, c in [(220, 14, 1.0, "#5a3a50"), (420, 10, 1.1, "#5a3a50"), (300, -6, 1.2, "#7a4a58"), (370, 0, .9, "#8a5660")])
    body += "".join(line(f"M320 40Q{320 + dx * .6:.0f} {-20 - abs(dx) * .1:.0f} {320 + dx} {y}", "#ffb050", 2.4, opacity=.85) + circle(320 + dx, y, 4.5, "#fff0a0") for dx, y in [(-120, 70), (-76, 58), (80, 52), (126, 76), (-160, 104), (164, 110)])
    body += path("M0 200V140H640V200Z", "url(#sea)")
    # Two legs like sea cliffs, a body, shoulders, and a crater for a crown.
    body += path("M232 206L246 122H300L306 206Z", "url(#rock)") + path("M394 206L384 122H336L334 206Z", "url(#rock)") + path("M178 128Q164 100 206 92Q244 84 268 84L284 40L300 46L320 38L340 46L356 40L372 84Q396 84 434 92Q476 100 462 128Q470 156 444 160Q420 158 420 132L404 118L396 142H244L236 118L220 132Q220 158 196 160Q170 156 178 128Z", "url(#rock)", stroke="#120e14", stroke_width=2)
    body += path("M286 40L300 46L320 38L340 46L354 40Q344 56 320 56Q296 56 286 40Z", "url(#lava)")
    body += "".join(line(d, "url(#lava)", w) for d, w in [("M314 84L300 98L310 112L298 126L306 140", 5), ("M326 84L344 98L336 112L350 126L344 140", 5), ("M300 98L272 100L256 116", 3), ("M344 98L372 100L388 116", 3), ("M256 128L264 156L254 184L262 204", 3.4), ("M376 128L366 158L378 182L370 204", 3.4), ("M206 96L198 118L206 142", 3), ("M434 96L444 118L434 142", 3)])
    body += "".join(path(f"M{320 + s * 8} 70L{320 + s * 32} 62L{320 + s * 29} 74L{320 + s * 10} 78Z", "#fff6c0") + circle(320 + s * 20, 71, 17, "url(#fire)", opacity=.7) for s in (-1, 1))
    # The village on its shoulder, still in bed; palms on the other.
    body += path("M392 82Q414 70 446 88L438 94Q414 84 396 92Z", "#6a7a48") + "".join(box(x, y - 11, 11, 11, "#f4e0c0") + path(f"M{x - 2} {y - 10}L{x + 5.5} {y - 19}L{x + 13} {y - 10}Z", "#c86a4a") + box(x + 4, y - 7, 4, 5, "#fff0a0") + circle(x + 6, y - 4, 12, "url(#lamp)", opacity=.7) for x, y in [(398, 86), (412, 84), (426, 89)])
    body += path("M196 92Q216 78 246 82L244 90Q220 88 204 98Z", "#6a7a48") + "".join(path(f"M{x} {y}Q{x + l * .2:.0f} {y - h * .5:.0f} {x + l} {y - h}", "none", stroke="#7a5038", stroke_width=3) + "".join(path(f"M{x + l} {y - h}q{a} {-8 + abs(a) * .2:.0f} {a * 1.7:.0f} {4 + abs(a) * .3:.0f}q{-a * .8:.0f} -6 {-a * 1.7:.0f} {-4 - abs(a) * .3:.0f}z", "#5a8a48") for a in (-13, -8, 8, 13)) for x, y, h, l in [(210, 90, 28, -8), (226, 86, 34, 2), (238, 86, 24, 8)])
    # Water running off, and one boat reconsidering.
    body += "".join(path(f"M{x - w} 204Q{x - w * .6:.0f} 176 {x} 180Q{x + w * .6:.0f} 176 {x + w} 204Z", "#ffe8d8", opacity=0.8) for x, w in [(270, 58), (366, 58)]) + "".join(line(f"M{x} {y}v{h}", "#ffe0d0", 1.8, opacity=0.7) for x, y, h in [(250, 146, 26), (286, 146, 20), (352, 146, 24), (392, 146, 18), (190, 162, 22), (206, 162, 14), (448, 162, 20), (434, 162, 14)]) + "".join(waves(y, "#ffd8c0", l, 7, 1.8, s, opacity=o) for y, l, s, o in [(150, 50, 0, .5), (170, 70, 20, .45), (190, 90, 40, .4)])
    body += group(path("M-22 0H22L15 11H-15Z", "#3a2038") + line("M0 0V-32", "#3a2038", 2.2) + path("M2 -30L18 -5H2Z", "#fff0e0"), 94, 166, 14) + group(path("M-22 0H22L15 11H-15Z", "#3a2038") + line("M0 0V-32", "#3a2038", 2.2) + path("M-2 -30L-18 -5H-2Z", "#fff0e0"), 556, 160, -10, .8)
    save("stoker_walking_volcano", defs, body)


def gemini_binary_star():
    """Nine Billion Years: still arguing about which way is left."""
    defs = (grad("sky", [(0, "#0a0818", 1), (0.6, "#1e1638", 1), (1, "#3a2448", 1)], 0, 0, 1, 1) + ball("sun1", "#fffbe0", "#ffc850", "#e8842c", 0.5, 0.45) + ball("sun2", "#ffffff", "#dcc8ff", "#9a6ae0", 0.5, 0.45) + glow("g1", "#ffc050", 1.0) + glow("g2", "#c8a0ff", 1.0) + grad("flow", [(0, "#ffd070", 1), (1, "#d8b8ff", 1)], 0, 0, 1, 0) + ball("pl", "#f4e0c8", "#a87a6a", "#3a2438"))
    body = stars(102, 170) + circle(214, 104, 190, "url(#g1)") + circle(432, 92, 160, "url(#g2)")
    # Their orbits, drawn many times: nine billion is a lot of laps.
    for i in range(9):
        k = 1 - i * .045
        body += group(oval(0, 0, 226 * k, 66 * k, "none", stroke="#ffe0a8" if i % 2 else "#d8c0ff", stroke_width=1.3, opacity=round(.65 - i * .06, 2)), 322, 98, -5 + i * 2.6)
    # A stream of light between them, folded like a ribbon.
    body += path("M250 92Q296 40 330 76Q356 108 402 86Q366 128 324 104Q290 74 250 118Z", "url(#flow)", opacity=0.9) + path("M256 100Q300 58 328 88Q356 114 398 92", "none", stroke="#ffffff", stroke_width=2, opacity=0.8)
    def sun(x, y, q, fill, rim, spots):
        out = "".join(path(f"M{x + math.cos(a) * q * .96:.0f} {y + math.sin(a) * q * .96:.0f}Q{x + math.cos(a + .16) * q * 1.62:.0f} {y + math.sin(a + .16) * q * 1.62:.0f} {x + math.cos(a + .32) * q * .96:.0f} {y + math.sin(a + .32) * q * .96:.0f}", "none", stroke=rim, stroke_width=3, opacity=.85) for a in (math.tau * i / 9 for i in range(9)))
        return out + circle(x, y, q, fill) + "".join(oval(x + a * q, y + b * q, c * q, d * q, rim, opacity=.55) for a, b, c, d in spots)
    body += sun(214, 104, 50, "url(#sun1)", "#ffb040", [(-.4, -.2, .16, .09), (.2, .3, .2, .1), (.35, -.4, .12, .07), (-.2, .55, .12, .06)]) + sun(432, 92, 40, "url(#sun2)", "#c0a0f8", [(-.3, .3, .16, .09), (.3, -.1, .18, .09), (-.1, -.5, .14, .07)])
    # Small worlds caught in the middle of it.
    body += "".join(circle(x, y, q, "url(#pl)") for x, y, q in [(320, 160, 9), (330, 34, 6), (118, 62, 6), (540, 132, 8), (96, 134, 4), (552, 62, 4)]) + oval(320, 160, 16, 4, "none", stroke="#ffe8c8", stroke_width=1.8)
    body += "".join(spark(*p) for p in [(60, 40, 10), (590, 40, 9), (580, 170, 8), (44, 168, 8), (330, 90, 12)])
    save("gemini_binary_star", defs, body)


def broadside_ship_of_the_line():
    """One Hundred Guns: she knows each of them by name."""
    defs = (grad("sky", [(0, "#4a5a80", 1), (0.6, "#e8a888", 1), (1, "#ffe0b0", 1)]) + grad("hull", [(0, "#6a4030", 1), (1, "#2a1818", 1)]) + grad("band", [(0, "#ffe098", 1), (1, "#d89a48", 1)]) + grad("sail", [(0, "#fffaf0", 1), (1, "#e8c8a8", 1)]) + grad("sea", [(0, "#8a7a90", 1), (1, "#1e2c44", 1)]) + grad("gold", GOLD) + glow("shot", "#ffe8a0", 1.0) + glow("lamp", "#ffd870", 1.0))
    body = circle(90, 70, 24, "#fff4dc") + "".join(cloud(x, y, k, "#ffe8d8", .8) for x, y, k in [(150, 40, .8), (560, 36, .9), (40, 120, .6)]) + path("M0 200V158H640V200Z", "url(#sea)")
    # Sails above, more than the frame can hold.
    for x, w in [(206, 48), (308, 58), (404, 50)]:
        body += box(x - 3, -10, 6, 90, "#3a2420") + "".join(path(f"M{x - w * k:.0f} {y}H{x + w * k:.0f}Q{x + w * k * 1.16:.0f} {y + 18} {x + w * k:.0f} {y + 32}Q{x} {y + 22} {x - w * k:.0f} {y + 32}Q{x - w * k * .92:.0f} {y + 16} {x - w * k:.0f} {y}Z", "url(#sail)", stroke="#a88a78", stroke_width=1) + line(f"M{x - w * k - 5:.0f} {y}H{x + w * k + 5:.0f}", "#3a2420", 3.4) for y, k in [(-14, .84), (26, 1.0)])
    body += path("M118 70Q150 44 162 60L156 84Z M452 66L538 24L470 82Z", "url(#sail)", stroke="#a88a78", stroke_width=1) + line("M462 88L560 42", "#3a2420", 5)
    # The hull: three rows of ports, a gilded stern with lit windows.
    body += path("M88 66Q74 60 70 66L84 156Q96 178 130 180H440Q482 170 500 92L506 78Q480 90 460 88L440 92H176L164 74Z", "url(#hull)", stroke="#1a0e10", stroke_width=2.4)
    body += "".join(path(f"M{a} {y}Q300 {y + 8} {b} {y}L{b - 3} {y + 14}Q300 {y + 22} {a + 2} {y + 14}Z", "url(#band)") for a, b, y in [(158, 488, 96), (150, 482, 120), (146, 470, 144)])
    for a, b, y, n in [(166, 478, 98, 17), (158, 470, 122, 17), (154, 456, 146, 16)]:
        for i in range(n):
            x = a + (b - a) * (i + .5) / n
            d = 4 - 4 * (abs(x - 310) / 160) ** 2
            body += box(x - 5, y + d - 6, 10, 4, "#7a2c2c") + box(x - 5, y + d, 10, 9.5, "#160c10") + circle(x + 1, y + d + 5, 3.2, "url(#gold)") + circle(x + 1, y + d + 5, 1.5, "#160c10")
    body += path("M84 66L160 74L156 158L96 154Z", "url(#gold)", stroke="#5a3414", stroke_width=2) + "".join(box(x, y, 9, 13, "#fff0b0", 2, stroke="#7a4a1c", stroke_width=1.4) for y in (82, 106, 130) for x in (96, 110, 124, 138)) + circle(122, 112, 60, "url(#lamp)", opacity=.5) + path("M80 64Q122 46 164 72L160 78Q122 58 84 70Z", "url(#gold)", stroke="#5a3414", stroke_width=1.6) + "".join(box(x - 5, 40, 10, 14, "#fff0a8", 3, stroke="#7a4a1c", stroke_width=1.6) + circle(x, 47, 17, "url(#lamp)") for x in (94, 122, 150))
    lion = path("M-10 18Q-22 4 -14 -10Q-6 -24 10 -20Q26 -18 30 -4Q26 4 14 4Q12 18 0 22Z", "url(#gold)", stroke="#5a3414", stroke_width=1.6) + circle(12, -8, 2, "#3a1c10") + "".join(line(f"M-8 {y}Q0 {y + 5} 4 {y - 2}", "#8a5a1c", 1.6) for y in (-4, 4, 12))
    body += group(lion, 508, 78, -12)
    # A salute from the middle deck.
    body += "".join(path(f"M{x} {y}l5 13l-5 9l-5 -9z", "#fff4c0") + circle(x, y + 8, 18, "url(#shot)") + cloud(x, y + 24, .22, "#fff0e4", .9) for x, y in [(236, 134), (274, 136), (312, 136), (350, 136), (388, 134)])
    body += path("M0 188Q60 184 120 176T240 180T360 178T480 176T640 190V200H0Z", "#e8d8d8", opacity=.55) + "".join(waves(y, "#ffe8d8", l, 6, 1.8, s, opacity=o) for y, l, s, o in [(176, 44, 0, .6), (190, 62, 18, .45)])
    save("broadside_ship_of_the_line", defs, body)


def airlock_every_door():
    """Somebody Waved: behind one of the nine thousand."""
    defs = (grad("sky", [(0, "#160e2c", 1), (1, "#3a2450", 1)]) + grad("night", [(0, "#0c2030", 1), (0.6, "#1c4448", 1), (1, "#4a7a5c", 1)]) + grad("gold", GOLD) + glow("lit", "#ffe8a8", 1.0) + glow("fly", "#f4ffa0", 1.0) + grad("wood", [(0, "#8a5a3c", 1), (1, "#4a2a20", 1)]) + grad("spill", [(0, "#d8f0b0", 0.7), (1, "#d8f0b0", 0)]))
    r = random.Random(9)
    body = stars(104, 130) + circle(320, 100, 230, "url(#lit)", opacity=.7)
    cols = ["#c86a4a", "#e0a848", "#7a4a9a", "#5a7a80", "#a85a7a", "#8a9a58", "#c8b8a0", "#6a5aa8"]
    def door(c, kind, k=1.0):
        top = {0: "M-12 20V-20H12V20Z", 1: "M-12 20V-10Q-12 -24 0 -24Q12 -24 12 -10V20Z", 2: "M-12 20V-14L0 -26L12 -14V20Z", 3: "M0 -21A21 21 0 1 1 -.1 -21Z"}[kind]
        out = group(path(top, "#f0dcb0"), k="1.24 1.16") + path(top, c)
        out += {0: "".join(box(a, b, 7, 13, "#ffffff", 1, opacity=.25) for a in (-9, 2) for b in (-16, 2)), 1: circle(0, -10, 5, "#fff0b0") + line("M0 -4V18", "#1a1020", 1.2, opacity=.4), 2: "".join(line(f"M{a} -14V18", "#1a1020", 1.2, opacity=.4) for a in (-5, 5)), 3: line("M-19 0H19M0 -19V19", "#1a1020", 1.4, opacity=.4)}[kind]
        return group(out + circle(8, 3 if kind != 3 else 5, 1.9, "#ffe08a"), k=k)
    for ring_, n, q, k, o in ((250, 26, .50, .55, .65), (176, 18, .60, .86, 1)):
        for i in range(n):
            a = 360 * (i + .5) / n
            x, y = polar(320, 100, ring_, a, q)
            if -20 < y < 220:
                body += group(door(cols[(i * 3 + n) % 8], (i * 5) % 4, k), x, y, r.uniform(-12, 12), 1, opacity=o)
    body += "".join(group(door(cols[i % 8], i % 4, .7), x, y, t, 1, opacity=.8) for i, (x, y, t) in enumerate([(24, 34, -14), (26, 166, 10), (616, 36, 12), (614, 164, -10)]))
    # The one that's open: a forest at night, fireflies, and an arm.
    body += path("M250 200V40Q250 -6 320 -6Q390 -6 390 40V200Z", "url(#gold)", stroke="#5a3414", stroke_width=2) + path("M262 200V44Q262 6 320 6Q378 6 378 44V200Z", "url(#night)")
    body += "".join(path(f"M{x} 200L{x + 3} 30H{x + w - 3}L{x + w} 200Z", c) for x, w, c in [(268, 12, "#0c2428"), (292, 9, "#14343a"), (346, 10, "#14343a"), (362, 13, "#0c2428")]) + path("M262 60Q280 40 300 52Q320 30 340 50Q360 38 378 58V20Q360 6 320 6Q276 6 262 22Z", "#12302e") + path("M262 200V172Q290 160 320 170Q350 160 378 172V200Z", "#1c4034")
    body += "".join(circle(x, y, 9, "url(#fly)") + circle(x, y, 1.8, "#fbffd8") for x, y in [(276, 90), (300, 74), (352, 82), (368, 110), (286, 134), (334, 60), (310, 108), (358, 146), (272, 158)])
    body += path("M300 176Q306 150 318 146Q322 128 334 108L342 112Q336 132 334 150Q344 158 344 176Z", "#0a181c") + circle(320, 138, 10, "#0a181c") + path("M334 110Q328 98 330 88L334 97L334 84L338 96L341 83L343 97L349 88L347 104Q346 112 340 114Z", "#0a181c") + path("M352 92q8 4 9 14M326 84q-8 5 -9 14", "none", stroke="#e8ffc0", stroke_width=2, stroke_linecap="round")
    # Its leaf stands open, with a letter slot and a number nobody reads.
    body += path("M378 44Q378 14 384 12L446 -4V206L378 200Z", "url(#wood)", stroke="#2a1410", stroke_width=2) + "".join(path(d, "none", stroke="#2a1410", stroke_width=2) for d in ("M388 34L436 24V86L388 90Z", "M388 106L436 104V178L388 172Z")) + path("M400 97L424 95V101L400 103Z", "url(#gold)") + circle(438, 98, 4.5, "url(#gold)") + path("M320 200L262 200L180 200L262 150Z", "url(#spill)", opacity=.5)
    body += "".join(leaf(x, y, 15, t, "#6a9a58") for x, y, t in [(252, 60, -120), (250, 84, 200), (254, 110, 160), (250, 134, 210), (256, 34, -80), (274, 12, -60), (386, 24, -40)])
    save("airlock_every_door", defs, body)


def retrograde_rewound():
    """The First Day: he saved it for last."""
    defs = (grad("sky", [(0, "#1a1a40", 1), (0.5, "#7a4a80", 1), (1, "#ffd090", 1)]) + ball("dead", "#a8a0a8", "#5a5260", "#1e1a28") + ball("half", "#d8c0c8", "#7a5a90", "#2a1c48") + ball("new", "#f0ffff", "#4ab8b0", "#1c4a78") + glow("dawn", "#fff4c8", 1.0) + grad("gold", GOLD) + grad("white", [(0, "#ffffff", 1), (1, "#d8c8d8", 1)]) + grad("track", [(0, "#c0a0c8", 0.2), (0.5, "#ffe8b8", 1), (1, "#c0a0c8", 0.2)], 0, 0, 1, 0))
    r = random.Random(23)
    body = stars(105, 110) + circle(320, 104, 260, "url(#dawn)") + rays(320, 104, 24, 360, "#fff0c0", .22)
    body += line("M-10 136Q320 48 650 136", "url(#track)", 3) + "".join(line(f"M{x} {y}l{-9 if x < 320 else -9} {-7}m9 7l-9 7", "#ffe8b8", 2.6, opacity=.85) for x, y in [(150, 95), (160, 93), (500, 95), (510, 97)])
    # The last day, on the far right: cracked, and coming apart less and less.
    def chips(x, y, n, lo, hi, c):
        return "".join(group(path(f"M0 {-s}L{s * .8:.1f} {s * .3:.1f}L{-s * .6:.1f} {s * .7:.1f}Z", c), x + math.cos(a) * d, y + math.sin(a) * d, r.uniform(0, 360)) for a, d, s in [(r.uniform(0, math.tau), r.uniform(lo, hi), r.uniform(3, 8)) for _ in range(n)])
    body += circle(588, 122, 30, "url(#dead)") + line("M570 98L584 114L576 126L594 148M584 114L606 110", "#120e1a", 3) + path("M596 92L616 104L604 116Z", "#4a3a68") + chips(588, 122, 26, 34, 62, "#8a8290")
    body += circle(464, 88, 30, "url(#half)") + path("M437 78Q464 70 491 80M436 96Q464 106 492 94", "none", stroke="#f0d8f0", stroke_width=3, opacity=.5) + chips(464, 88, 14, 34, 48, "#c8a8d8") + line("M452 62L462 78L456 90", "#ffd890", 2.4)
    # The first day: the same world, the ring whole, all its lights on.
    rg = lambda sw: "".join(path(f"M{-a} 0A{a} {b} 0 0 {sw} {a} 0", "none", stroke=c, stroke_width=w) for a, b, c, w in [(98, 26, "url(#gold)", 7), (112, 30, "#fff8e0", 3)])
    world = circle(0, 0, 60, "url(#new)") + path("M-44 -30Q-30 -44 -12 -40Q0 -30 -14 -22Q-10 -8 -26 -2Q-44 -8 -44 -30Z M6 -8Q26 -20 44 -6Q46 16 28 28Q12 20 6 -8Z M-30 22Q-16 14 -6 28Q-10 44 -20 46Q-34 38 -30 22Z M10 -48Q26 -46 34 -34L20 -34Z", "#b8d880") + path("M-56 8Q-20 -4 20 6M-20 -52Q10 -46 40 -40M-40 40Q0 34 44 38", "none", stroke="#ffffff", stroke_width=5, stroke_linecap="round", opacity=.75) + "".join(circle(x, y, 1.7, "#fff4b0") for x, y in [(-30, -26), (-24, -14), (24, -4), (34, 6), (24, 16), (-20, 30)])
    body += group(rg(1) + world + rg(0), 312, 96, -14)
    # The hands of his clock, which only ever go the one way.
    body += group("".join(group(box(-1.5 if i % 3 else -3, -128, 3 if i % 3 else 6, 8 if i % 3 else 14, "url(#white)"), turn=30 * i) for i in range(12)), 312, 96)
    # A cradle, a bird, a green hill: day one.
    body += land([(0, 176), (110, 166), (240, 182), (400, 180), (520, 172), (640, 184)], "#4a3a68") + land([(0, 190), (140, 180), (320, 190), (500, 184), (640, 194)], "#2e2448")
    body += circle(80, 104, 70, "url(#dawn)") + "".join(circle(80, 104, q, "none", stroke="#fff4d0", stroke_width=1.6, opacity=o) for q, o in [(16, .9), (25, .6), (35, .35)]) + circle(80, 104, 8, "#fffbe8") + "".join(bird(x, y, .5, "#fff4e0", t) for x, y, t in [(190, 40, -10), (214, 28, 4), (168, 58, 0)])
    save("retrograde_rewound", defs, body)


def launchpad_olympus():
    """The Twelve Chairs: and one sink."""
    defs = (grad("sky", [(0, "#4a5ab0", 1), (0.6, "#c8a0d0", 1), (1, "#ffe8c8", 1)]) + grad("stone", [(0, "#ffffff", 1), (1, "#c8bcd0", 1)]) + grad("gold", GOLD) + glow("sun", "#fff8d8", 1.0) + grad("shade", [(0, "#d8cce0", 1), (1, "#9a8cb0", 1)]))
    body = circle(320, 62, 230, "url(#sun)") + rays(320, 62, 28, 330, "#fff8d8", .3)
    body += "".join(cloud(x, y, k, "#ffffff", o) for x, y, k, o in [(70, 60, .8, .7), (570, 54, .8, .7), (150, 24, .5, .6), (500, 20, .5, .6)])
    # Columns that don't bother to touch the floor.
    body += "".join(column(x, 146, 118, 26, "url(#stone)", "#a89cc0", "url(#gold)") + oval(x, 156, 18, 3.4, "#7a6a98", opacity=.35) for x in (92, 176, 464, 548)) + path("M60 20H208L200 8H68Z M432 20H580L572 8H440Z", "url(#stone)")
    disc_ = circle(0, 0, 40, "url(#gold)", stroke="#8a5a1c", stroke_width=2) + circle(0, 0, 30, "none", stroke="#fff4c8", stroke_width=2) + group(path(star(12, 27, 14), "#fff4c8")) + circle(0, 0, 10, "url(#gold)") + around(24, path("M-3 -43L0 -56L3 -43Z", "#ffe8a0"))
    body += group(disc_, 320, 60)
    # Twelve of them, in a half ring, the greatest in the middle.
    def chair(k, back, seat, crest):
        c = path("M-13 20V-22Q-13 -38 0 -44Q13 -38 13 -22V20Z", back, stroke="#8a5a1c", stroke_width=1.6) + path("M-9 8V-20Q-9 -31 0 -36Q9 -31 9 -20V8Z", seat) + box(-17, 6, 34, 9, "url(#stone)", 2, stroke="#8a5a1c", stroke_width=1.2) + box(-17, -4, 5, 24, back, 1) + box(12, -4, 5, 24, back, 1) + path(f"M-15 15H15L13 26H-13Z", "url(#shade)")
        return group(c + group(crest, 0, -45), k=k)
    seats = ["#c86a7a", "#7a5ab0", "#5a8a9a", "#c89a48", "#8a9a5a", "#b0608a", "#d88a4a", "#6a6ab8", "#a88a70", "#9a5a9a", "#7a9a88", "#c87a5a"]
    crests = [path(star(5, 7, 3), "#ffe8a0"), circle(0, 0, 5, "#ffe8a0"), path("M-6 3Q0 -10 6 3Z", "#ffe8a0"), path(star(4, 8, 2.6), "#ffe8a0")]
    order = sorted(range(12), key=lambda i: -abs(i - 5.5))
    for i in order:
        t = (i - 5.5) / 5.5
        x, y, k = 320 + t * 226, 146 + 26 * abs(t) ** 1.6, .92 + .30 * abs(t) ** 1.4
        body += group(chair(k, "url(#gold)", seats[i], crests[i % 4]), x, y)
    body += path("M150 200Q320 158 490 200Z", "url(#stone)") + path("M190 200Q320 168 450 200Z", "url(#shade)", opacity=.5)
    # Somebody has to.
    tub = path("M-30 0H30L24 20H-24Z", "url(#gold)", stroke="#8a5a1c", stroke_width=1.6) + "".join(circle(a, b, q, "#ffffff", stroke="#b8c8e8", stroke_width=1) for a, b, q in [(-20, -3, 6), (-9, -6, 8), (4, -5, 7), (15, -4, 6), (23, -1, 4), (-2, -14, 4), (10, -16, 3), (-14, -18, 3)]) + "".join(oval(44, 16 - i * 4, 15, 3.6, c, stroke="#8a7a98", stroke_width=1) for i, c in enumerate(["#ffffff", "#f0e4f8", "#ffffff", "#f0e4f8"]))
    body += group(tub, 312, 178, 0, .92) + "".join(cloud(x, y, k, "#ffffff", .95) for x, y, k in [(30, 194, 1.1), (150, 204, .9), (490, 204, .9), (612, 194, 1.1)])
    save("launchpad_olympus", defs, body)


def compactor_star_press():
    """Diamond Works: stars go in, diamonds come out."""
    defs = (grad("sky", [(0, "#0c0a18", 1), (1, "#2a1c40", 1)]) + grad("steel", [(0, "#4a4060", 1), (1, "#15101f", 1)]) + grad("gold", GOLD) + glow("lit", "#fff4c8", 1.0) + glow("st", "#ffe8a0", 1.0) + grad("gem", [(0, "#ffffff", 1), (0.5, "#e0d8ff", 1), (1, "#a898e0", 1)]) + grad("beam", [(0, "#fffbe0", 0.95), (1, "#ffd070", 0.5)]))
    r = random.Random(13)
    body = stars(107, 130) + "".join(oval(320, 40, q, q * .24, "none", stroke="#c8a0f0", stroke_width=2, opacity=o) for q, o in [(300, .2), (250, .25), (200, .35)])
    st = lambda x, y, q, t=0: circle(x, y, q * 2.6, "url(#st)") + group(path(star(5, q, q * .5), "#fff4c0", stroke="#ffb840", stroke_width=1.4), x, y, t)
    body += "".join(st(*a) for a in [(120, 44, 12, 10), (176, 30, 14, -14), (228, 40, 13, 20), (74, 62, 9, 40), (276, 24, 15, 0), (366, 22, 14, 30), (414, 38, 12, -20), (464, 28, 13, 12), (520, 44, 11, 34), (566, 62, 9, -8)])
    # The hopper, the two jaws and the light between them.
    body += circle(320, 112, 170, "url(#lit)") + path("M232 34H408L370 72H270Z", "url(#steel)", stroke="url(#gold)", stroke_width=4) + st(306, 40, 13, 14) + st(340, 46, 12, -16) + st(322, 58, 11, 40)
    body += box(212, 70, 26, 116, "url(#steel)", 3, stroke="url(#gold)", stroke_width=3) + box(402, 70, 26, 116, "url(#steel)", 3, stroke="url(#gold)", stroke_width=3) + box(206, 64, 228, 14, "url(#gold)", 4)
    body += box(306, 66, 28, 24, "url(#gold)", 2) + path("M254 88H386V106L374 116H266L254 106Z", "url(#steel)", stroke="url(#gold)", stroke_width=3) + path("M266 116L280 128L293 116L306 128L320 116L334 128L347 116L360 128L374 116Z", "url(#gem)")
    body += path("M262 128H378V146H262Z", "url(#beam)") + "".join(line(f"M320 137L{320 + math.cos(a) * 96:.0f} {137 + math.sin(a) * 26:.0f}", "#fff8d8", 1.6, opacity=.8) for a in (math.tau * i / 16 for i in range(16)))
    body += path("M266 158L280 146L293 158L306 146L320 158L334 146L347 158L360 146L374 158V166H266Z", "url(#gem)") + box(246, 164, 148, 16, "url(#steel)", 3, stroke="url(#gold)", stroke_width=3)
    body += "".join(circle(x, y, 13, "url(#gold)", stroke="#5a3414", stroke_width=1.6) + circle(x, y, 8, "#1c1428") + line(f"M{x} {y}L{x + math.cos(a) * 7:.0f} {y + math.sin(a) * 7:.0f}", "#ffd870", 2) for x, y, a in [(225, 96, -.6), (415, 96, -2.2), (225, 128, .4), (415, 128, -1.2)])
    # A belt of finished work to either side.
    body += box(-10, 178, 660, 12, "#3a3050") + "".join(circle(x, 190, 8, "#1c1428", stroke="#8a7a98", stroke_width=2.4) for x in range(10, 640, 34))
    def gem(q):
        return path(f"M{-q} {-q * .3:.1f}L{-q * .56:.1f} {-q * .8:.1f}H{q * .56:.1f}L{q} {-q * .3:.1f}L0 {q}Z", "url(#gem)", stroke="#ffffff", stroke_width=1.2) + path(f"M{-q} {-q * .3:.1f}H{q}M{-q * .4:.1f} {-q * .3:.1f}L0 {q}L{q * .4:.1f} {-q * .3:.1f}L0 {-q * .8:.1f}Z", "none", stroke="#8a78d0", stroke_width=1.1)
    body += "".join(group(gem(q), x, 178 - q * .8, 0) + spark(x + q * .6, 178 - q * 1.6, 7) for x, q in [(56, 15), (110, 18), (164, 21), (476, 21), (530, 18), (584, 15)])
    save("compactor_star_press", defs, body)


def flyby_ugly_duckling():
    """She Remembers Who: they are all still there, on the far side of the pond."""
    defs = (grad("sky", [(0, "#1c2444", 1), (0.6, "#6a5a88", 1), (1, "#f0b8a0", 1)]) + grad("pond", [(0, "#e0a8a0", 1), (0.4, "#5a5484", 1), (1, "#141c38", 1)]) + grad("white", [(0, "#ffffff", 1), (0.7, "#f0ecf4", 1), (1, "#c0b8d8", 1)]) + grad("gold", GOLD) + glow("lit", "#fff4e0", 1.0) + grad("mist", [(0, "#ffe8dc", 0), (0.5, "#ffe8dc", 0.6), (1, "#ffe8dc", 0)]))
    body = stars(108, 90) + circle(330, 90, 220, "url(#lit)", opacity=.8) + ridge(18, 112, 6, "#3a3a60") + path("M0 200V122H640V200Z", "url(#pond)") + box(0, 106, 640, 32, "url(#mist)")
    # The others, small, close together, looking anywhere else.
    duck = path("M-16 2Q-18 -8 -6 -9Q4 -10 7 -14Q4 -24 12 -26Q21 -26 21 -18L28 -16L21 -13Q20 -4 14 4Q0 10 -16 2Z", "#8a7a70") + circle(15, -19, 1.4, "#1c1824")
    body += "".join(group(duck, x, y, 0, f"{f * k} {k}") for x, y, f, k in [(44, 128, -1, .8), (76, 126, -1, .8), (108, 130, -1, .9), (540, 128, 1, .9), (574, 126, 1, .8), (604, 130, 1, .8)]) + "".join(line(f"M{x - 18} {y}H{x + 18}", "#ffe8e0", 1.2, opacity=.6) for x, y in [(44, 134), (76, 132), (108, 136), (540, 134), (574, 132), (604, 136)])
    # The swan, one great wing raised.
    def quill(l, w):
        return path(f"M0 0Q{-w} {-l * .4:.0f} {-w * .5:.0f} {-l * .86:.0f}Q0 {-l * 1.06:.0f} {w * .5:.0f} {-l * .86:.0f}Q{w} {-l * .4:.0f} 0 0Z", "url(#white)", stroke="#a898c0", stroke_width=1) + line(f"M0 -4V{-l * .9:.0f}", "url(#gold)", 1.4)
    swan = path("M-96 26Q-110 0 -84 -8Q-40 -28 16 -14Q52 -6 58 14Q52 40 0 44Q-68 48 -96 26Z", "url(#white)", stroke="#a898c0", stroke_width=1.4)
    swan += "".join(group(quill(l, w), -52 + i * 9, -2 + i * 1.2, a) for i, (l, w, a) in enumerate([(88, 10, -62), (100, 11, -50), (108, 11, -38), (110, 11, -26), (106, 11, -15), (96, 10, -5), (82, 10, 5), (66, 9, 14)])) + "".join(group(quill(l, 8), -40 + i * 10, 4, a) for i, (l, a) in enumerate([(54, -56), (58, -42), (60, -28), (56, -14), (48, 0), (38, 12)]))
    swan += path("M30 20Q66 8 62 -30Q58 -64 74 -80Q88 -92 104 -82Q114 -72 106 -62Q92 -72 84 -60Q80 -46 84 -22Q88 16 54 34Z", "url(#white)", stroke="#a898c0", stroke_width=1.4) + path("M100 -84Q112 -80 128 -64Q112 -62 100 -68Z", "url(#gold)", stroke="#8a5a1c", stroke_width=1) + path("M88 -80Q102 -84 106 -74L98 -70Q92 -72 88 -80Z", "#1c1420") + circle(94, -76, 2, "#ffffff") + path("M76 -86L74 -104L83 -95L89 -110L95 -95L104 -103L100 -86Q88 -92 76 -86Z", "url(#gold)", stroke="#8a5a1c", stroke_width=1)
    body += group(swan, 300, 106, 0, .95)
    # And what the water still shows: a small gray one with odd boots.
    refl = path("M-32 0Q-40 22 -14 28Q8 32 22 24Q24 44 40 44Q56 42 54 26L70 22L54 16Q52 4 36 0Z", "#a89ca0", opacity=.75) + circle(42, 30, 3, "#241c2c") + path("M-18 26L-24 40H-8L-10 27Z M4 28L6 42H22L14 27Z", "#6a5a78", opacity=.7) + "".join(line(f"M{x} {y}q-6 4 -12 2", "#ece0e4", 1.6, opacity=.7) for x, y in [(-8, 8), (6, 12), (-10, 18), (8, 20)])
    body += group(refl, 298, 152, 0, .9) + "".join(line(f"M{320 - w} {y}H{320 + w}", "#ffe8e4", 1.8, opacity=o) for y, w, o in [(151, 130, .9), (164, 74, .4), (178, 92, .4), (191, 60, .3)]) + "".join(oval(310, 152, q, q * .11, "none", stroke="#ffe8e4", stroke_width=1.4, opacity=.4) for q in (150, 186, 224))
    body += "".join(reed(*a, "#3a4a50", "#6a4a40") for a in [(16, 204, 86, 8), (34, 204, 64, -4), (606, 204, 74, -8), (624, 204, 92, 6)]) + "".join(group(quill(16, 4), x, y, t) for x, y, t in [(180, 60, 60), (206, 32, 110), (470, 84, 80), (446, 40, 40)])
    save("flyby_ugly_duckling", defs, body)


def torpor_queen_of_dreams():
    """The Whole Night: four windows, and somebody asleep behind each."""
    defs = (grad("sky", [(0, "#120c2c", 1), (1, "#3a2458", 1)]) + grad("w1", [(0, "#1c2a68", 1), (1, "#7a6ac0", 1)]) + grad("w2", [(0, "#2a1c58", 1), (1, "#c88ac8", 1)]) + grad("w3", [(0, "#5a3a80", 1), (1, "#ffb890", 1)]) + grad("w4", [(0, "#101840", 1), (1, "#4a5a98", 1)]) + grad("gold", GOLD) + glow("lit", "#e8c8ff", .9) + ball("moon", "#ffffff", "#fff0c8", "#d8b880") + grad("fur", [(0, "#ffffff", 1), (1, "#b8a8d0", 1)]))
    body = stars(109, 130) + circle(320, 100, 240, "url(#lit)", opacity=.7)
    edge = dict(stroke="#f4e0b0", stroke_width=4)
    # Upper left: a whale over rooftops.
    ul = path("M316 92Q270 20 160 6Q100 0 72 26Q64 62 112 88Q190 118 316 104Z", "url(#w1)", **edge) + "".join(circle(x, y, 1.4, "#fff") for x, y in [(110, 30), (140, 18), (196, 30), (232, 40), (96, 52), (262, 62)])
    ul += group(path("M-50 2Q-34 -18 0 -16Q34 -12 46 0Q56 -12 68 -10Q62 -2 66 8Q54 8 46 4Q20 20 -14 18Q-44 14 -50 2Z", "#c8d0f8") + path("M-46 6Q-20 18 10 14", "none", stroke="#8a90d0", stroke_width=2) + circle(-36, 0, 2, "#1c1c40") + path("M-6 12Q-10 26 -22 28Q-18 16 -12 12Z", "#a0a8e0"), 172, 44, -6, .92) + path("M106 86L112 74L124 72V64L134 56L144 66V80L156 74L168 82V88L182 76L196 88V94L212 84L226 96V104Q150 108 106 86Z", "#1a1840") + "".join(box(x, y, 4, 5, "#ffe08a") for x, y in [(131, 70), (152, 82), (180, 88), (210, 94)])
    # Upper right: a stair to the moon.
    ur = path("M324 92Q370 20 480 6Q540 0 568 26Q576 62 528 88Q450 118 324 104Z", "url(#w2)", **edge) + circle(520, 34, 17, "url(#moon)") + "".join(path(f"M{402 + i * 12} {96 - i * 6}h15v{4}h-15z", "#fff0d8") + line(f"M{404 + i * 12} {100 - i * 6}v{5}", "#b088b8", 1.4) for i in range(9)) + "".join(cloud(x, y, k, "#f0d0f0", .7) for x, y, k in [(454, 34, .26), (400, 60, .3), (540, 66, .26)]) + "".join(circle(x, y, 1.4, "#fff") for x, y in [(430, 26), (480, 20), (380, 48), (554, 34)])
    # Lower left: a lit door on an island.
    ll = path("M316 108Q230 112 150 122Q122 140 146 172Q186 198 240 186Q292 164 318 116Z", "url(#w3)", **edge) + path("M150 168Q200 158 262 170Q240 190 200 188Q166 186 150 168Z", "#4a3a78") + path("M182 164Q202 146 230 164Z", "#6a8a68") + path("M198 158V140Q198 132 206 132Q214 132 214 140V158Z", "#fff4b8", stroke="#6a3a48", stroke_width=2) + circle(206, 146, 20, "url(#lit)") + "".join(line(f"M{206 - w} {y}H{206 + w}", "#fff0c0", 1.4, opacity=.7) for y, w in [(170, 10), (175, 7), (180, 11)])
    # Lower right: a train that crosses the stars.
    lr = path("M324 108Q410 112 490 122Q518 140 494 172Q454 198 400 186Q348 164 322 116Z", "url(#w4)", **edge) + "".join(circle(x, y, 1.5, "#fff") for x, y in [(380, 124), (410, 132), (450, 126), (490, 148), (474, 176), (430, 184), (396, 172)]) + path("M356 156Q420 176 500 146", "none", stroke="#c8b0f0", stroke_width=2, stroke_dasharray="5 4") + "".join(group(box(-13, -13, 26, 13, c, 2) + "".join(box(a, -10, 5, 5, "#ffe08a") for a in (-9, -2, 5)) + circle(-7, 1, 2.6, "#1a1838") + circle(7, 1, 2.6, "#1a1838"), x, y, t) for x, y, t, c in [(392, 162, 8, "#d88a70"), (422, 164, 0, "#a86ab8"), (452, 160, -9, "#d88a70")]) + group(path("M-12 0V-9H4V-15H14V0Z", "#f0c060") + box(-9, -16, 5, 8, "#f0c060") + circle(-6, 1, 3, "#1a1838") + circle(7, 1, 3, "#1a1838") + circle(-10, -21, 3.4, "#fff", opacity=.8) + circle(-17, -25, 4.6, "#fff", opacity=.6), 482, 151, -15, "-1 1")
    body += ul + ur + ll + lr
    # The moth herself is only a shape in the middle, under a crescent.
    body += path("M320 44Q334 48 334 70Q340 100 332 136Q328 164 320 176Q312 164 308 136Q300 100 306 70Q306 48 320 44Z", "url(#fur)", stroke="#8a78a8", stroke_width=1.4) + "".join(path(f"M309 {y}Q320 {y + 8} 331 {y}", "none", stroke="#a890c0", stroke_width=2) for y in (92, 106, 120, 134, 148)) + "".join(path(f"M{320 + s * 5} 50Q{320 + s * 16} 26 {320 + s * 40} 18", "none", stroke="#f4e0b0", stroke_width=2.6, stroke_linecap="round") + "".join(line(f"M{320 + s * (10 + i * 6)} {38 - i * 4}l{s * 5} {8}", "#f4e0b0", 1.6) for i in range(5)) for s in (-1, 1)) + group(crescent(17, "url(#gold)"), 320, 26, 90)
    save("torpor_queen_of_dreams", defs, body + "".join(spark(*p) for p in [(50, 110, 9), (590, 110, 9), (92, 166, 7), (548, 166, 7)]))


def tardigrade_kaiju():
    """The City Has Been Informed: half a millimeter tall, and coming."""
    defs = (grad("sky", [(0, "#1a1428", 1), (0.6, "#5a2c3c", 1), (1, "#f0904a", 1)]) + grad("hide", [(0, "#3a3440", 1), (1, "#0e0c14", 1)]) + grad("plate", [(0, "#fff0a0", 1), (0.5, "#ffa830", 1), (1, "#c85a18", 1)]) + grad("beam", [(0, "#fff8d8", 0.0), (1, "#fff8d8", 0.6)]) + glow("lit", "#ffb050", 1.0) + glow("eye", "#ffe070", 1.0))
    r = random.Random(33)
    body = stars(110, 40, "#ffe8d0") + circle(320, 110, 250, "url(#lit)")
    # Search lights find it. They were hoping not to.
    body += "".join(path(f"M{a} 204L{b - w} -10H{b + w}Z", "url(#beam)", opacity=.7) for a, b, w in [(90, 236, 26), (170, 330, 22), (470, 306, 22), (556, 408, 26)])
    body += "".join(box(x, 150 - h, 26, h + 30, "#5a3044") for x, h in zip(range(0, 640, 27), [r.uniform(4, 40) for _ in range(24)]))
    # Plates along the back, then a round body with a great many legs.
    plate_ = lambda w, h: path(f"M{-w} 6L{-w * .8:.0f} {-h * .5:.0f}L{-w * .3:.0f} {-h * .4:.0f}L0 {-h}L{w * .4:.0f} {-h * .45:.0f}L{w * .85:.0f} {-h * .5:.0f}L{w} 6Z", "url(#plate)", stroke="#4a1c10", stroke_width=1.8)
    for x, y, t, w, h in [(196, 104, -46, 13, 30), (222, 78, -34, 16, 38), (254, 58, -20, 19, 44), (320, 40, 0, 21, 40), (386, 58, 20, 19, 44), (418, 78, 34, 16, 38), (444, 104, 46, 13, 30)]:
        body += circle(x, y, 30, "url(#lit)", opacity=.8) + group(plate_(w, h), x, y, t)
    body += path("M180 210Q168 130 214 88Q262 44 320 42Q378 44 426 88Q472 130 460 210Z", "url(#hide)", stroke="#0a080e", stroke_width=2) + "".join(path(f"M{320 - w} {y}Q320 {y - q} {320 + w} {y}", "none", stroke="#5a4e5c", stroke_width=3, opacity=.8) for y, w, q in [(76, 86, 26), (100, 118, 30)])
    # The face: a round mouth, tusks, two very small eyes under a heavy brow.
    body += oval(320, 134, 62, 50, "#2a2430", stroke="#5a4e5c", stroke_width=2) + circle(320, 150, 25, "#5a4a4c", stroke="#8a7470", stroke_width=3) + circle(320, 150, 17, "#1a0c10") + circle(320, 150, 24, "url(#lit)") + group(around(10, path("M-3.5 -17L0 -7L3.5 -17Z", "#fff4dc")), 320, 150)
    body += "".join(path(f"M{320 + s * 30} 150Q{320 + s * 52} 156 {320 + s * 50} 180Q{320 + s * 38} 170 {320 + s * 26} 166Z", "#fff0d8", stroke="#8a7470", stroke_width=1.4) + circle(320 + s * 36, 114, 16, "url(#eye)") + path(f"M{320 + s * 24} 116Q{320 + s * 34} 106 {320 + s * 48} 112Q{320 + s * 40} 124 {320 + s * 24} 116Z", "#ffe870") + circle(320 + s * 36, 115, 2.6, "#1a0c10") + line(f"M{320 + s * 18} 108L{320 + s * 54} 100", "#0e0c14", 8) + path(f"M{320 + s * 34} 92L{320 + s * 48} 62L{320 + s * 56} 96Z", "#fff0d8", stroke="#8a7470", stroke_width=1.4) for s in (-1, 1))
    arm = path("M0 0Q-34 6 -48 34Q-52 54 -38 60Q-18 60 -8 40Z", "url(#hide)", stroke="#5a4e5c", stroke_width=1.8) + "".join(path(f"M{x} {y}q-6 8 -3 16q6 -5 8 -13z", "#fff0d8") for x, y in [(-46, 48), (-38, 54), (-28, 54), (-18, 50)])
    body += group(arm, 206, 118) + group(arm, 434, 118, 0, "-1 1")
    # The city, standing very still.
    for x, w, h in [(-4, 38, 64), (36, 30, 90), (68, 40, 52), (110, 28, 74), (140, 36, 44), (178, 30, 30), (212, 40, 22), (256, 34, 14), (350, 34, 14), (388, 40, 24), (430, 30, 32), (462, 38, 48), (502, 28, 70), (532, 40, 54), (574, 30, 88), (606, 38, 62)]:
        body += box(x, 200 - h, w, h, "#1a1220") + "".join(box(x + 5 + i * 8, 206 - h + j * 11, 4, 5, "#ffd070" if r.random() < .6 else "#4a3040") for i in range(int((w - 6) // 8)) for j in range(max(1, int((h - 8) // 11))))
    def copter(x, y, f):
        return group(line("M-26 -13H22", "#fff0d8", 1.8) + line("M-2 -13V-7", "#1a1220", 2) + path("M-14 -4Q-12 -8 0 -8Q14 -8 16 2Q14 8 0 8Q-10 6 -14 0L-34 -3V-9L-30 -4Z", "#1a1220", stroke="#ffb870", stroke_width=1.2) + path("M4 -5Q12 -4 13 2H4Z", "#ffe8b0") + line("M-8 12H14M-4 8V12M8 8V12", "#1a1220", 1.8), x, y, 0, f"{f} 1")
    body += path("M150 42L262 84L240 118Z", "url(#beam)", opacity=.8) + path("M490 34L380 84L402 116Z", "url(#beam)", opacity=.8) + copter(134, 38, 1) + copter(506, 30, -1)
    save("tardigrade_kaiju", defs, body)


def matriarch_never_forgets():
    """Every Name: everyone who ever fed her is on the wall."""
    defs = (grad("sky", [(0, "#2a1c30", 1), (0.6, "#7a4040", 1), (1, "#e0a060", 1)]) + grad("ivory", [(0, "#fffaf0", 1), (0.6, "#ecdcc4", 1), (1, "#a88c78", 1)]) + grad("gold", GOLD) + grad("ear", [(0, "#ffe8a8", .95), (1, "#f0a050", .7)]) + glow("lit", "#ffe0a0", 1.0) + grad("floor", [(0, "#8a5a48", 1), (1, "#2a1824", 1)]))
    r = random.Random(3)
    # Niches from floor to roof: a little lamp for every name.
    body = "".join(path(f"M{x} {y + 30}V{y + 12}Q{x} {y} {x + 11} {y}Q{x + 22} {y} {x + 22} {y + 12}V{y + 30}Z", "#3a2030", stroke="#8a5a48", stroke_width=1.4) + circle(x + 11, y + 18, 18, "url(#lit)", opacity=.8) + path(f"M{x + 5} {y + 25}h12l-3 4h-6z", "#d89a48") + path(f"M{x + 11} {y + 14}q4 6 0 10q-4 -4 0 -10z", "#fff4c0") for row, y in enumerate((4, 40, 76, 112)) for x in range(8 + (row % 2) * 17, 640, 34) if abs(x + 11 - 320) > 40 - row * 4)
    body += path("M0 200V152H640V200Z", "url(#floor)") + circle(320, 92, 210, "url(#lit)", opacity=.9)
    # Ears like sheets of warm light, small scenes painted on them.
    ear = path("M-30 -34Q-70 -70 -122 -56Q-152 -36 -146 8Q-136 54 -98 68Q-66 60 -48 28Z", "url(#ear)", stroke="url(#gold)", stroke_width=5)
    person = lambda x, y, k, c, up=0: group(circle(0, -15, 4.4, c) + path("M-6 4Q-7 -10 0 -10Q7 -10 6 4Z", c) + (line("M4 -7L13 -13", c, 2.6) + circle(15, -15, 3.2, "#c84a4a") if up else line("M4 -7L11 -1", c, 2.6) + box(8, -2, 7, 4, "#fff4d0", 1)), x, y, 0, k)
    calf = path("M-14 8V-4Q-12 -13 0 -13Q12 -13 14 -4V8H9V0H-7V8Z M12 -8Q20 -6 19 4Q16 4 15 0Z", "#8a4a3c")
    scene = person(-104, -22, 1.0, "#8a4a3c", 1) + person(-70, -22, .9, "#6a3a50") + group(calf, -112, 18, 0, .95) + person(-82, 22, 1.0, "#a85a30") + path("M-126 -4Q-100 -12 -60 -6M-124 28Q-100 22 -66 28", "none", stroke="#a8602c", stroke_width=2) + path("M-108 48q8 -12 16 0q8 -10 14 2", "none", stroke="#8a4a3c", stroke_width=3) + circle(-132, -30, 5, "#fff4c8") + line("M-132 -40V-37M-142 -30H-139M-125 -30H-122", "#fff4c8", 1.6)
    for s in (1, -1):
        body += group(ear + scene, 320, 82, 0, f"{s} 1")
    # Her face, broken once and mended with gold.
    body += path("M280 50Q296 12 320 12Q344 12 360 50Q374 78 352 104Q348 130 350 156Q354 182 372 182Q384 180 384 170L394 174Q392 196 366 198Q334 196 326 166Q320 140 306 116Q264 90 280 50Z", "url(#ivory)", stroke="#6a4838", stroke_width=2) + "".join(line(d, "url(#gold)", w) for d, w in [("M318 13L312 30L324 44L316 62", 3.4), ("M324 44L342 50L350 66", 2.4), ("M286 58L300 70L296 88L308 98", 3), ("M340 112L330 128L342 144L338 164L348 176", 2.8), ("M362 84L348 88", 2.4)]) + "".join(path(f"M318 {y}Q334 {y + 6} 350 {y - 1}", "none", stroke="#a08470", stroke_width=1.8, opacity=.7) for y in (120, 132, 156))
    body += "".join(path(f"M{320 + s * 14} 66Q{320 + s * 24} 56 {320 + s * 36} 66Q{320 + s * 25} 74 {320 + s * 14} 66Z", "#3a2430") + circle(320 + s * 24, 66, 4, "#e0a040") + circle(320 + s * 23, 64, 1.5, "#ffffff") + line(f"M{320 + s * 12} 76Q{320 + s * 24} 82 {320 + s * 36} 75", "#a08470", 1.8) for s in (-1, 1)) + "".join(path(f"M{320 + s * 26} 100Q{320 + s * 40} 128 {320 + s * 74} 130Q{320 + s * 44} 140 {320 + s * 20} 112Z", "url(#gold)", stroke="#6a3a14", stroke_width=1.4) for s in (-1, 1))
    body += path("M296 22Q320 40 344 22L340 34Q320 50 300 34Z", "url(#gold)", stroke="#6a3a14", stroke_width=1.2) + circle(320, 44, 6, "#c86a4a", stroke="url(#gold)", stroke_width=2) + "".join(circle(320 + s * x, y, 2.6, "url(#gold)") for s in (-1, 1) for x, y in [(12, 40), (22, 36)])
    # Fruit, left tonight.
    body += "".join(path(f"M{x - 20} {y}Q{x} {y + 16} {x + 20} {y}Z", "#7a4a30", stroke="#e0a858", stroke_width=1.6) + "".join(circle(x + a, y + b, 6, c) for a, b, c in [(-10, -3, "#f0a040"), (2, -5, "#e8784a"), (12, -2, "#f0c050"), (-3, -12, "#f0a040")]) for x, y in [(212, 182), (442, 182), (136, 176), (516, 176)]) + "".join(candle(x, 192, h, k=.9) + circle(x, 184 - h, 20, "url(#lit)", opacity=.8) for x, h in [(60, 20), (86, 14), (554, 14), (582, 22), (268, 12), (404, 10)])
    save("matriarch_never_forgets", defs, body)


def wingman_pegasus():
    """The Horse Was Told The Same: so it went and looked."""
    defs = (grad("sky", [(0, "#0a0e2c", 1), (0.6, "#24285c", 1), (1, "#6a4a80", 1)]) + grad("dark", [(0, "#3a3c78", 1), (1, "#12122c", 1)]) + grad("wing", [(0, "#fffbe0", 1), (0.6, "#ffd878", 1), (1, "#e09040", .8)]) + grad("gold", GOLD) + glow("lit", "#c8b8ff", .8) + glow("st", "#fff4d0", 1.0) + grad("mist", [(0, "#d8c0f0", 0), (1, "#d8c0f0", .5)]) + grad("roof", [(0, "#ffe0b0", 1), (1, "#c86a6a", 1)]))
    body = stars(112, 190) + circle(330, 90, 230, "url(#lit)")
    # Down below: a fairground carousel, one pole without its horse.
    body += box(0, 140, 640, 60, "url(#mist)") + land([(0, 188), (160, 180), (320, 190), (480, 182), (640, 188)], "#1a1838")
    c = path("M-62 -44L0 -78L62 -44Q56 -36 46 -42Q38 -34 30 -42Q22 -34 14 -42Q6 -34 0 -42Q-6 -34 -14 -42Q-22 -34 -30 -42Q-38 -34 -46 -42Q-56 -36 -62 -44Z", "url(#roof)", stroke="#4a2440", stroke_width=1.4) + circle(0, -80, 4, "url(#gold)") + box(-58, 0, 116, 8, "#8a4a68", 2) + box(-9, -42, 18, 42, "#a86a8a") + "".join(line(f"M{x} -40V0", "url(#gold)", 2) for x in (-44, -24, 24, 44)) + "".join(circle(x, -40, 9, "url(#st)") + circle(x, -40, 1.8, "#fff8e0") for x in (-52, -36, -20, 0, 20, 36, 52))
    pony = path("M-12 8L-10 -2Q-12 -9 -2 -9H6L10 -18Q16 -20 18 -14L20 -10L14 -9Q14 -2 10 2L12 10H8L6 3H-5L-7 8Z", "#fff0dc")
    body += group(c + group(pony, -44, -14, 0, .9) + group(pony, 24, -16, 0, .9) + group(pony, 44, -10, 0, .8), 118, 182, 0, 1.0) + line("M94 178Q150 150 176 120T236 92", "#ffe8b0", 1.6, stroke_dasharray="2 6", opacity=.9)
    # The horse itself, night-dark, a star in every joint.
    h = path("M112 -58Q124 -66 132 -58L142 -40Q144 -30 134 -30L118 -36Q108 -30 102 -12Q100 14 84 26L98 48L120 52L116 60L90 58L70 34Q30 44 -10 32L-26 52L-14 78L-24 82L-42 54L-36 28L-56 46L-84 44L-88 52L-98 42L-90 34L-60 32L-50 8Q-54 -14 -28 -18Q20 -20 50 -16Q70 -44 96 -60L98 -74L108 -64Z", "url(#dark)", stroke="#c8b8ff", stroke_width=1.8)
    mane = "".join(path(f"M{x} {y}Q{x - 30} {y - 14 + i * 2} {x - 54 - i * 4} {y + 4 + i * 5}Q{x - 30} {y - 2 + i * 3} {x - 4} {y + 12}Z", "#e8d8ff", opacity=.85 - i * .08) for i, (x, y) in enumerate([(104, -62), (94, -52), (84, -42), (74, -30), (64, -20)])) + "".join(path(f"M-48 {-4 + i * 4}Q-84 {-24 + i * 10} -122 {-8 + i * 13}Q-88 {-8 + i * 9} -52 {8 + i * 4}Z", "#e8d8ff", opacity=.8 - i * .14) for i in range(4))
    def wing(n, l0, l1, a0, a1):
        out = ""
        for i in range(n):
            t = i / (n - 1)
            l, a = l0 + (l1 - l0) * t, a0 + (a1 - a0) * t
            out += group(path(f"M0 0Q-11 {-l * .4:.0f} -7 {-l * .84:.0f}Q0 {-l * 1.05:.0f} 7 {-l * .84:.0f}Q11 {-l * .4:.0f} 0 0Z", "url(#wing)", stroke="#b8702c", stroke_width=1), i * 5.5, 0, a)
        return out
    joints = [(136, -36), (112, -58), (98, -14), (84, 26), (94, 54), (116, 56), (46, -14), (-10, 30), (-36, 40), (-24, 78), (-34, 54), (-52, 8), (-60, 36), (-92, 42), (-26, -16)]
    lines_ = [(0, 1), (1, 2), (2, 3), (3, 4), (4, 5), (2, 6), (6, 14), (14, 11), (11, 7), (7, 3), (7, 8), (8, 10), (10, 9), (11, 12), (12, 13)]
    net = "".join(line(f"M{joints[a][0]} {joints[a][1]}L{joints[b][0]} {joints[b][1]}", "url(#gold)" if abs(joints[a][1] - joints[b][1]) > .5 and abs(joints[a][0] - joints[b][0]) > .5 else "#ffd878", 1.4) for a, b in lines_) + "".join(circle(x, y, 10, "url(#st)") + spark(x, y, 7, "#ffffff") for x, y in joints)
    body += group(group(wing(8, 84, 52, -58, 6), 8, -12, 0, .86, opacity=.7) + mane + h + net + group(wing(9, 104, 58, -66, 2), -6, -8) + group(wing(7, 54, 34, -60, 0), 2, -4) + circle(118, -50, 2.4, "#fff8e0"), 326, 104, -8, .98)
    save("wingman_pegasus", defs, body)


def maser_music_of_the_spheres():
    """Seven Notes: one for each planet, and they stay in tune."""
    defs = (grad("sky", [(0, "#0c1024", 1), (0.6, "#241c48", 1), (1, "#4a2c58", 1)]) + grad("gold", GOLD) + glow("lit", "#ffe8b0", 1.0) + grad("string", [(0, "#ffffff", .2), (0.5, "#fff4d0", 1), (1, "#ffffff", .2)]) + ball("p0", "#fff0d0", "#d8a060", "#5a3020") + ball("p1", "#ffe0c0", "#e08050", "#5a2428") + ball("p2", "#f0ffff", "#6ab0b0", "#1c4050") + ball("p3", "#ffe8f0", "#c878a0", "#4a1c40") + ball("p4", "#fff8d0", "#e0b850", "#6a4418") + ball("p5", "#f0e0ff", "#9a78d0", "#2c1c58") + ball("p6", "#ffffff", "#b0b0c8", "#3a3a58"))
    body = stars(113, 170) + circle(320, 96, 230, "url(#lit)", opacity=.8)
    # Five orbits: a staff that somebody bent round a fork.
    ys = lambda i, x: 54 + i * 21 + 26 * math.sin((x - 60) / 520 * math.pi * 2 + .3)
    for i in range(5):
        body += path(curve([(x, ys(i, x)) for x in range(-20, 680, 40)]), "none", stroke="#f0e0ff", stroke_width=1.8, opacity=.75)
    # The harp-fork.
    fork = path("M-7 100V56Q-52 46 -54 -10Q-56 -52 -34 -86Q-22 -98 -16 -88Q-18 -80 -26 -76Q-40 -46 -38 -10Q-36 34 0 38Q36 34 38 -10Q40 -46 26 -76Q18 -80 16 -88Q22 -98 34 -86Q56 -52 54 -10Q52 46 7 56V100Z", "url(#gold)", stroke="#6a3a14", stroke_width=2) + "".join(line(f"M{x} {-72 + abs(x) * .5:.0f}Q{x + .6} 0 {x} {34 - abs(x) * .55:.0f}", "url(#string)", 2) for x in (-24, -16, -8, 0, 8, 16, 24)) + box(-28, -78, 56, 6, "url(#gold)", 3, stroke="#6a3a14", stroke_width=1.2) + circle(0, 54, 8, "#c86a8a", stroke="url(#gold)", stroke_width=3)
    body += circle(320, 90, 120, "url(#lit)") + group(fork, 320, 100, 0, .98)
    # Seven planets sit on it like notes, each with its stem and flag.
    for i, (x, on, q, ring_) in enumerate([(62, 3, 12, 0), (134, 1, 15, 0), (206, 2.5, 13, 1), (404, 3.5, 13, 0), (468, 1.5, 17, 1), (536, 3, 13, 0), (600, 2, 11, 0)]):
        y = ys(on, x)
        up = 1 if i % 2 == 0 else -1
        stem = line(f"M{x + up * (q - 1)} {y:.0f}V{y - up * 48:.0f}", "#ffe8b8", 3)
        flagd = path(f"M{x + up * (q - 1)} {y - up * 48:.0f}q{4} {up * 16} {16} {up * 22}q-2 {-up * 14} -16 {-up * 12}z", "#ffe8b8")
        body += stem + flagd + circle(x, y, q * 2, "url(#lit)", opacity=.6) + circle(x, y, q, f"url(#p{i})") + "".join(line(f"M{x - q * .85:.0f} {y + b:.0f}Q{x} {y + b + 3:.0f} {x + q * .85:.0f} {y + b:.0f}", "#ffffff", 1.4, opacity=.35) for b in (-q * .3, q * .25))
        if ring_:
            body += group(oval(0, 0, q * 1.7, q * .42, "none", stroke="#ffe8c8", stroke_width=2.4), x, y, -14)
    # Sound, leaving.
    body += "".join(path(f"M{320 + s * (72 + i * 16)} {52 - i * 6}Q{320 + s * (86 + i * 18)} 84 {320 + s * (72 + i * 16)} {116 + i * 6}", "none", stroke="#ffe8b0", stroke_width=2.4 - i * .5, stroke_linecap="round", opacity=.7 - i * .18) for s in (-1, 1) for i in range(3)) + "".join(spark(*p) for p in [(40, 30, 8), (180, 24, 9), (440, 22, 8), (610, 40, 9), (96, 178, 7), (560, 176, 8)])
    save("maser_music_of_the_spheres", defs, body)


def infall_event_horizon():
    """A Nice Afternoon: a thousand years of it so far."""
    defs = (grad("sky", [(0, "#08060e", 1), (0.6, "#1a1220", 1), (1, "#3a2028", 1)]) + glow("lit", "#ffc870", 1.0) + grad("disc", [(0, "#ffb040", 0), (0.2, "#ffc860", .9), (0.5, "#fffbe8", 1), (0.8, "#ffc860", .9), (1, "#ffb040", 0)], 0, 0, 1, 0) + grad("halo", [(0, "#fff8e0", 1), (1, "#ffb050", .7)]) + grad("rock", [(0, "#c8a088", 1), (1, "#4a3038", 1)]) + grad("grass", [(0, "#a8c070", 1), (1, "#5a7a48", 1)]))
    r = random.Random(29)
    body = stars(114, 120, "#fff0e0")
    # Stars that stretch as they come round and never quite arrive.
    for i in range(70):
        a, d = r.uniform(0, math.tau), r.uniform(1.15, 2.7)
        l = .34 / d
        x0, y0 = 352 + math.cos(a) * 104 * d, 92 + math.sin(a) * 66 * d
        x1, y1 = 352 + math.cos(a + l) * 104 * (d - .06), 92 + math.sin(a + l) * 66 * (d - .06)
        body += line(f"M{x0:.0f} {y0:.0f}L{x1:.0f} {y1:.0f}", r.choice(["#ffffff", "#ffe0a8", "#ffc890"]), r.choice([1.2, 1.8, 2.4]), opacity=round(r.uniform(.4, .95), 2))
    body += circle(352, 92, 210, "url(#lit)", opacity=.9)
    # The edge: light bent over the top and under, a black middle, the disc across.
    body += circle(352, 90, 72, "none", stroke="url(#halo)", stroke_width=15, opacity=.55) + circle(352, 90, 66, "none", stroke="#fff4d0", stroke_width=6) + circle(352, 90, 60, "#040306") + circle(352, 90, 60, "none", stroke="#fffdf0", stroke_width=1.6)
    body += path("M110 96Q230 78 352 82Q474 78 594 96Q474 118 352 112Q230 118 110 96Z", "url(#disc)") + path("M150 97Q250 90 352 91Q454 90 554 97Q454 106 352 103Q250 106 150 97Z", "#fffdf0", opacity=.8) + "".join(path(f"M{352 - w} {97 + o}Q352 {97 + o + b} {352 + w} {97 + o}", "none", stroke="#e08a3c", stroke_width=1.4, opacity=.6) for w, o, b in [(190, -4, -10), (200, 4, 12), (150, 7, 12), (150, -6, -9)])
    # A small rock with a lawn, a deck chair, and tea.
    body += path("M60 158Q84 138 150 140Q214 138 236 158Q226 184 188 188Q160 204 128 190Q78 188 60 158Z", "url(#rock)") + path("M60 158Q84 136 150 138Q214 136 236 158Q206 164 150 162Q92 164 60 158Z", "url(#grass)") + "".join(oval(x, y, a, a * .5, "#3a2430", opacity=.5) for x, y, a in [(110, 176, 8), (178, 178, 10), (146, 186, 6)])
    body += line("M176 152V84", "#fff0d8", 3.4) + path("M124 96Q132 60 176 58Q220 60 228 96Q218 88 210 96Q202 88 193 96Q185 88 176 96Q167 88 159 96Q150 88 142 96Q134 88 124 96Z", "#f4e8d0") + path("M142 96Q148 62 176 58Q159 66 159 96Q150 88 142 96Z M193 96Q193 66 176 58Q204 62 210 96Q202 88 193 96Z", "#d8785a") + circle(176, 56, 3, "#d8785a")
    body += line("M112 152L146 118M150 152L122 128M100 128L118 152", "#a86a40", 3.4) + path("M98 116L104 112L128 138L152 140L150 146L124 144Z", "#8a5aa8") + path("M103 119l4 -3l22 24l-2 4z", "#f4e0b0")
    body += box(190, 132, 26, 4, "#a86a40", 1) + line("M194 136L190 152M212 136L216 152", "#a86a40", 2.6) + path("M196 122H208V128Q208 132 202 132Q196 132 196 128Z", "#ffffff") + path("M208 124q5 0 4 3q-1 3 -4 2", "none", stroke="#ffffff", stroke_width=1.6) + path("M200 119q-3 -4 0 -7M205 119q-3 -4 0 -7", "none", stroke="#ffffff", stroke_width=1.4, opacity=.7) + box(80, 146, 16, 5, "#d8785a", 1) + box(81, 142, 14, 4, "#5a8a88", 1)
    save("infall_event_horizon", defs, body)


def knell_thousand_lanterns():
    """One For Everyone: who did not come home."""
    defs = (grad("sky", [(0, "#141430", 1), (0.6, "#3a2850", 1), (1, "#8a4a58", 1)]) + grad("river", [(0, "#8a4a58", 1), (0.4, "#2e2448", 1), (1, "#0c1024", 1)]) + grad("lan", [(0, "#ffe8a0", 1), (0.6, "#ffb050", 1), (1, "#e07838", 1)]) + glow("lit", "#ffc870", 1.0) + grad("bell", GOLD) + grad("wood", [(0, "#7a4038", 1), (1, "#2c1420", 1)]))
    r = random.Random(40)
    body = stars(115, 80, "#ffe8e0")
    # The ones already let go, small and far.
    def lamp(x, y, k, o=1.0):
        return circle(x, y, 26 * k, "url(#lit)", opacity=o) + group(path("M-7 -9H7Q12 0 7 9H-7Q-12 0 -7 -9Z", "url(#lan)") + box(-6, -11, 12, 2.6, "#5a2430") + box(-6, 8.5, 12, 2.6, "#5a2430") + line("M-9.5 -3H9.5M-9.5 3H9.5", "#c8602c", .9, opacity=.6), x, y, 0, k)
    sky_ = sorted(((r.uniform(10, 630), r.uniform(4, 112), r.uniform(.22, .6)) for _ in range(70)), key=lambda q: q[2])
    body += "".join(lamp(x, y, k, .8) for x, y, k in sky_ if abs(x - 320) > 74 or y < 14)
    body += ridge(21, 124, 9, "#2a1c3c") + path("M0 200V132H640V200Z", "url(#river)")
    # A gate over the river, and the bell in it.
    body += "".join(box(x, 34, 13, 126, "url(#wood)") + box(x - 4, 152, 21, 8, "#1c1018") for x in (228, 399)) + path("M196 26Q320 6 444 26L454 12Q320 -8 186 12Z", "url(#wood)", stroke="#e0a858", stroke_width=1.6) + box(214, 42, 212, 9, "url(#wood)") + box(311, 20, 18, 24, "url(#wood)")
    bell = path("M-9 -52Q-9 -62 0 -62Q9 -62 9 -52", "none", stroke="url(#bell)", stroke_width=5) + path("M-34 44Q-32 -8 -28 -28Q-22 -52 0 -52Q22 -52 28 -28Q32 -8 34 44Q36 50 40 54H-40Q-36 50 -34 44Z", "url(#bell)", stroke="#6a3a14", stroke_width=2) + "".join(path(f"M{-w} {y}Q0 {y + 6} {w} {y}", "none", stroke="#8a5a1c", stroke_width=2.4) for y, w in [(-26, 27), (-18, 29), (34, 34)]) + "".join(circle(a * 7, b, 2.4, "#fff0b0") for b in (-40, -33) for a in (-2, -1, 0, 1, 2)) + circle(0, 8, 12, "none", stroke="#8a5a1c", stroke_width=2.4) + around(8, oval(0, 15 - 23, 2, 4, "#fff0b0"), 0).replace("translate(0.0 0.0)", "translate(0 8)") + oval(0, 54, 34, 5, "#4a2414") + circle(0, 60, 34, "url(#lit)")
    body += circle(320, 100, 120, "url(#lit)", opacity=.7) + group(bell, 320, 108, 0, .84) + line("M320 44V58", "#3a1c20", 4)
    # The river carries the rest, one little boat each.
    boats = sorted([(56, 150), (112, 164), (168, 148), (196, 178), (258, 170), (300, 186), (352, 172), (398, 188), (446, 166), (486, 148), (524, 176), (580, 156), (616, 182), (30, 186), (140, 190), (90, 142), (548, 142), (246, 152), (392, 152), (320, 160)], key=lambda q: q[1])
    for x, y in boats:
        k = .5 + (y - 140) / 62
        body += oval(x, y + 11 * k, 22 * k, 3 * k, "#ffc870", opacity=.45) + path(f"M{x} {y + 14 * k:.0f}q{3 * k:.0f} {8 * k:.0f} 0 {16 * k:.0f}q{-3 * k:.0f} {-8 * k:.0f} 0 {-16 * k:.0f}z", "#ffc870", opacity=.3) + lamp(x, y, k) + path(f"M{x - 17 * k:.1f} {y + 8 * k:.1f}H{x + 17 * k:.1f}L{x + 10 * k:.1f} {y + 14 * k:.1f}H{x - 10 * k:.1f}Z", "#f4e4d8")
    save("knell_thousand_lanterns", defs, body)


def wiretap_ghost_in_the_wires():
    """Still Ringing: the line was cut a long time ago."""
    defs = (grad("sky", [(0, "#120e24", 1), (0.6, "#3a2650", 1), (1, "#a8607a", 1)]) + glow("lit", "#ffd27a", 1.0) + glow("vio", "#d08aff", .9) + grad("wood", [(0, "#9a6a48", 1), (1, "#3a2220", 1)]) + grad("bake", [(0, "#4a3c50", 1), (1, "#15101a", 1)]) + grad("gold", GOLD) + grad("floor", [(0, "#4a2c44", 1), (1, "#140e1c", 1)]))
    r = random.Random(31)
    body = stars(116, 90, "#ffe8f8") + ridge(24, 148, 6, "#2c1c3c") + path("M0 200V158H640V200Z", "url(#floor)")
    # Poles go off to both sides. Every wire is down; the light still hops along them.
    def pole(x, y, h, k):
        return line(f"M{x} {y}V{y - h}", "#1c1220", 6 * k) + "".join(line(f"M{x - w * k} {y - h + d * k}H{x + w * k}", "#1c1220", 4 * k) + "".join(box(x + a * w * k - 2.4 * k, y - h + (d - 9) * k, 4.8 * k, 8 * k, "#8ad0c0", 1) for a in (-.85, -.4, .4, .85)) for w, d in ((26, 10), (20, 26)))
    pl = [(26, 178, 160, 1.3), (118, 170, 122, 1.0), (186, 164, 92, .74), (452, 164, 92, .74), (522, 170, 122, 1.0), (614, 178, 160, 1.3)]
    wires = [("M4 20Q60 74 96 50", "M44 30Q90 84 138 58"), ("M100 50Q140 104 172 76", "M136 66Q160 104 200 84"), ("M636 20Q580 74 544 50", "M596 30Q550 84 502 58"), ("M540 50Q500 104 468 76", "M504 66Q480 104 440 84")]
    body += "".join(line(d, "#6a4a80", 1.8) for w in wires for d in w) + "".join(pole(*p) for p in pl)
    body += line("M200 80Q216 100 214 128Q210 146 222 156", "#6a4a80", 2) + line("M440 80Q424 100 426 128Q430 146 418 156", "#6a4a80", 2) + "".join(circle(x, y, 13, "url(#lit)") + spark(x, y, 8, "#fff4c8") for x, y in [(222, 156), (418, 156)])
    body += "".join(circle(x, y, 11, "url(#lit)") + circle(x, y, 2.6, "#fff0b8") for x, y in [(52, 54), (72, 57), (88, 53), (142, 84), (152, 85), (588, 54), (568, 57), (552, 53), (498, 84), (488, 85)])
    # The telephone, on its table, off the hook by one jump.
    body += circle(320, 88, 170, "url(#vio)", opacity=.75) + oval(320, 192, 92, 7, "#0c0814", opacity=.6) + path("M228 150Q320 138 412 150L408 162Q320 172 232 162Z", "url(#wood)", stroke="#241014", stroke_width=2) + line("M320 166V192", "#5a3428", 12) + path("M284 194Q320 178 356 194Z", "#5a3428")
    ph = path("M-52 42Q-50 14 -30 0L-24 -18H24L30 0Q50 14 52 42Q0 54 -52 42Z", "url(#bake)", stroke="#d8b0ff", stroke_width=1.6) + path("M-54 42Q0 54 54 42L56 50Q0 62 -56 50Z", "url(#gold)") + circle(0, 20, 25, "url(#gold)") + circle(0, 20, 21, "#fff4dc") + "".join(circle(math.sin(a) * 14.5, 20 - math.cos(a) * 14.5, 3.4, "#2a1c30") for a in (math.radians(-60 + 32 * i) for i in range(10))) + circle(0, 20, 7.5, "url(#gold)") + "".join(box(s * 24 - 4, -28, 8, 14, "url(#gold)", 2) for s in (-1, 1))
    hs = path("M-62 10Q-60 -20 0 -22Q60 -20 62 10L58 18H34L30 8Q32 -6 0 -8Q-32 -6 -30 8L-34 18H-58Z", "url(#bake)", stroke="#d8b0ff", stroke_width=1.6) + "".join(box(s * 46 - 14, 14, 28, 6, "url(#gold)", 2) for s in (-1, 1))
    body += group(ph, 320, 102) + group(hs, 322, 54, -10) + line("M268 146Q250 134 262 122Q276 112 266 100Q256 88 268 76", "#8a6aa0", 3.4)
    # It rings in light: rings, dots and dashes.
    body += "".join(path(f"M{320 + s * (84 + i * 17)} {46 - i * 7}Q{320 + s * (96 + i * 20)} 76 {320 + s * (84 + i * 17)} {106 + i * 7}", "none", stroke="#ffd27a" if i % 2 == 0 else "#d8a0ff", stroke_width=4.4 - i * .8, stroke_linecap="round", opacity=.95 - i * .2) for s in (-1, 1) for i in range(4)) + "".join(line(f"M{320 + math.cos(a) * 74:.0f} {48 + math.sin(a) * 40:.0f}L{320 + math.cos(a) * 88:.0f} {48 + math.sin(a) * 50:.0f}", "#ffe8b0", 3) for a in (math.radians(d) for d in (-126, -104, -76, -54)))
    save("wiretap_ghost_in_the_wires", defs, body)


def hoo_ahn_deep_field():
    """The First Star: the mirror opens, and there it is, still lit."""
    defs = (grad("sky", [(0, "#0a0718", 1), (0.6, "#22164a", 1), (1, "#5a3a7a", 1)]) + grad("gold", GOLD) + grad("hex", [(0, "#fff0b0", 1), (0.5, "#dca440", 1), (1, "#7a4c1c", 1)]) + glow("lit", "#fff6dc", 1.0) + glow("haze", "#a884ff", 0.8) + glow("warm", "#ffd890", 1.0) + grad("ray", [(0, "#fffbe8", 0.95), (1, "#ffe0a0", 0.0)]) + grad("hill", [(0, "#2a1c48", 1), (1, "#0c0818", 1)]) + grad("tent", [(0, "#f0c050", 1), (1, "#b07820", 1)]))
    r = random.Random(41)
    body = stars(211, 190, "#f4ecff") + circle(320, 84, 260, "url(#haze)", opacity=.7)
    # Galaxies, each as far away as the one before it was.
    def galaxy(x, y, q, tilt, c, core):
        arms = ""
        for k_ in range(2):
            pts = [(math.cos(k_ * math.pi + t * 4.6) * q * (.14 + .86 * t), math.sin(k_ * math.pi + t * 4.6) * q * .42 * (.14 + .86 * t)) for t in (i / 16 for i in range(17))]
            arms += "".join(line(f"M{a[0]:.1f} {a[1]:.1f}L{b_[0]:.1f} {b_[1]:.1f}", c, q * .15 * (1.15 - i / 16), opacity=.9 - i * .04) for i, (a, b_) in enumerate(zip(pts, pts[1:])))
        return group(oval(0, 0, q * 1.1, q * .48, c, opacity=.16) + arms + oval(0, 0, q * .24, q * .16, core), x, y, tilt)
    for a in [(70, 48, 34, -24, "#c8a4ff", "#fff4d8"), (158, 104, 22, 30, "#ffd890", "#fffbe8"), (116, 146, 13, -50, "#e0c8ff", "#fff"), (572, 60, 38, 22, "#ffd890", "#fffbe8"), (490, 112, 20, -34, "#c8a4ff", "#fff4d8"), (532, 150, 12, 40, "#e0c8ff", "#fff"), (204, 30, 14, 12, "#c8a4ff", "#fff"), (440, 26, 15, -18, "#ffd890", "#fff"), (28, 118, 12, 60, "#ffd890", "#fff"), (616, 126, 14, -12, "#c8a4ff", "#fff")]:
        body += galaxy(*a)
    # Eighteen mirrors in a ring, every one of them turned the same way.
    def cell(x, y, q):
        pts = [(x + math.cos(math.tau * i / 6 + math.pi / 6) * q, y + math.sin(math.tau * i / 6 + math.pi / 6) * q) for i in range(6)]
        small = [(x + (a - x) * .74, y + (b_ - y) * .74 - 1) for a, b_ in pts]
        return path(poly(pts), "url(#hex)", stroke="#3a2060", stroke_width=2) + path(poly(small), "#ffe9a8", opacity=.35)
    q = 17.2
    for u in range(-2, 3):
        for v in range(-2, 3):
            if abs(u + v) <= 2 and (u, v) != (0, 0):
                body += cell(320 + q * 1.732 * (u + v / 2), 84 + q * 1.5 * v, q - .8)
    # The star it was built for.
    body += circle(320, 84, 78, "url(#lit)") + group(path(star(4, 58, 6.5), "#ffffff") + path(star(4, 30, 6, -45), "#fff4d0"), 320, 84) + circle(320, 84, 7, "#ffffff")
    # Its light, all the way down to a tent in a back garden.
    body += path("M317 92L300 172H340L323 92Z", "url(#ray)", opacity=.85)
    body += path("M0 200V186Q90 160 190 172Q270 180 320 170Q380 160 460 174Q560 184 640 164V200Z", "url(#hill)")
    body += circle(320, 172, 46, "url(#warm)", opacity=.9) + path("M294 186L318 154L342 186Z", "url(#tent)", stroke="#5a3818", stroke_width=1.6) + path("M318 154L310 186H326Z", "#fff0b0") + line("M322 160L338 142", "#d8c0a0", 6) + line("M334 146L341 138", "#f4e4c8", 8)
    body += "".join(line(f"M{x} {y}v{-h}", "#140e24", 1.6) for x, y, h in [(r.uniform(0, 640), 190, r.uniform(6, 14)) for _ in range(70)] if abs(x - 320) > 44)
    save("hoo_ahn_deep_field", defs, body)


BANNERS = (sapper_issue_number_one, stoker_walking_volcano, gemini_binary_star, broadside_ship_of_the_line, airlock_every_door, retrograde_rewound,
           launchpad_olympus, compactor_star_press, flyby_ugly_duckling, torpor_queen_of_dreams, tardigrade_kaiju, matriarch_never_forgets,
           wingman_pegasus, maser_music_of_the_spheres, infall_event_horizon, knell_thousand_lanterns, wiretap_ghost_in_the_wires, hoo_ahn_deep_field)
