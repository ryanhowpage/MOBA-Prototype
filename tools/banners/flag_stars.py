"""Flagship banners: orbits, stars and the hours. The rules at the top of build.py and skins.py hold."""
import math
import random

from build import glow, grad, save, stars
from scenery import *
from skins import ball, box, circle, cloud, group, line, oval, path, poly, ridge, spark, star

GOLD = [(0, "#fff0a8", 1), (0.5, "#e0a83c", 1), (1, "#8a5a1c", 1)]


def at(r, turn, squash=1.0, x=320, y=100):
    a = math.radians(turn)
    return x + math.sin(a) * r, y - math.cos(a) * r * squash


def satellite(k=1.0, body="#e8c060", wing="#2a5aa8"):
    out = box(-9, -11, 18, 22, body, 2) + box(-9, -4, 18, 3, "#fff4d0")
    for s in (-1, 1):
        out += line(f"M{s * 9} 0H{s * 15}", "#c8d0e0", 2) + box(15 if s > 0 else -43, -8, 28, 16, wing, 1, stroke="#a8c8f0", stroke_width=1) + "".join(line(f"M{s * x} -8V8", "#a8c8f0", 0.8) for x in (22, 29, 36))
    return group(out + path("M-8 11Q0 20 8 11Z", "#e8ecf4") + line("M0 14V21", "#c8d0e0", 1.6) + circle(0, 22, 1.8, "#ff7a5a"), k=k)


def runner(color, k=1.0, **kw):
    """Somebody in full stride, heading right."""
    return group(circle(17, -34, 7, color) + line("M10 -24L-4 2", color, 12) + line("M9 -23L25 -14L36 -24M7 -22L-12 -20L-19 -5", color, 5) + line("M-3 3L16 11L12 32L21 34M-5 3L-17 19L-38 18L-42 11", color, 6.500), k=k, **kw)


def kessler_chain_reaction():
    """One Loose Bolt: she still has the bolt."""
    defs = (grad("sky", [(0, "#0a0c22", 1), (0.7, "#2a2448", 1), (1, "#5a3a5a", 1)]) + ball("earth", "#a8e8ff", "#2a78c8", "#0a1e4a", 0.5, 0.05) + grad("steel", [(0, "#ffffff", 1), (0.5, "#b8c0d0", 1), (1, "#5a6078", 1)], 0, 0, 1, 1) + glow("hit", "#ffb050", 1.0) + glow("lit", "#b8c8ff", 0.7) + grad("trail", [(0, "#ffd890", 0), (1, "#ffd890", 0.9)], 0, 0, 1, 0))
    r = random.Random(33)
    body = stars(81, 130) + circle(320, 560, 420, "url(#earth)") + path("M40 200Q320 100 600 200", "none", stroke="#bff0ff", stroke_width=3, opacity=0.5)
    for i in range(110):
        t = r.uniform(-66, 66)
        x, y = at(r.uniform(236, 292), t, .62, 320, 236)
        s = r.uniform(2, 7)
        body += group(path(poly([(-s, -s * .5), (s * .3, -s), (s, s * .2), (-s * .2, s * .8)]), r.choice(["#e8ecf4", "#a8b0c8", "#ffc060", "#6a7090", "#5a8ad0"])), x, y, r.uniform(0, 360))
    for x, y, a in [(96, 92, -24), (548, 86, 28), (212, 48, 14), (452, 40, -10)]:
        torn = path("M-20 -11H8L14 -4L4 2L12 11H-20Z", "#e8c060", stroke="#5a4020", stroke_width=1) + path("M-24 -7L-52 -12L-46 -2L-56 6L-24 8Z", "#2a5aa8", stroke="#a8c8f0", stroke_width=1) + path("M16 -14L40 -22L34 -10L46 -4L18 -2Z", "#2a5aa8", stroke="#a8c8f0", stroke_width=1)
        body += circle(x, y, 44, "url(#hit)") + group(path(star(9, 20, 8), "#ffd070") + path(star(7, 11, 5), "#ffffff"), x + 12, y) + group(torn, x - 8, y + 4, a, .8)
    # And the bolt.
    body += circle(320, 100, 130, "url(#lit)") + path("M150 176Q220 150 292 118L300 128Q230 164 150 176Z", "url(#trail)")
    bolt_ = path(poly([(math.cos(math.tau * i / 6) * 34, math.sin(math.tau * i / 6) * 17 - 40) for i in range(6)]), "#ffffff", stroke="#5a6078", stroke_width=1.6) + path("M-34 -40L-17 -25.300V-6L-34 -20Z", "#b8c0d0") + path("M-17 -25.300H17V-6H-17Z", "url(#steel)") + path("M34 -40L17 -25.300V-6L34 -20Z", "#7a8298") + oval(0, -40, 15, 7, "none", stroke="#a8b0c8", stroke_width=2) + box(-13, -8, 26, 64, "url(#steel)") + "".join(path(f"M-15 {y}Q0 {y + 9} 15 {y - 4}V{y}Q0 {y + 13} -15 {y + 4}Z", "#5a6078") for y in range(4, 54, 8)) + path("M-13 56Q0 64 13 56L9 62H-9Z", "#8a90a8")
    body += group(bolt_, 324, 92, 32, 1.08) + spark(306, 52, 14) + spark(352, 126, 8)
    save("kessler_chain_reaction", defs, body)


def lagrange_still_point():
    """Five Beads: everything has somewhere to be, except this."""
    defs = (grad("sky", [(0, "#16203e", 1), (0.6, "#3a5a7a", 1), (1, "#a8c8b8", 1)]) + glow("lit", "#f4fff0", 0.9) + ball("p0", "#fff0c8", "#e8a860", "#7a4028") + ball("p1", "#d8f4ff", "#5aa8d8", "#1c3a6a") + ball("p2", "#ffe0d8", "#d87a6a", "#6a2838") + ball("p3", "#e8ffd8", "#7ac08a", "#24563e") + ball("p4", "#f0e4ff", "#a88ad8", "#463070") + grad("water", [(0, "#5a8a98", 1), (1, "#14283e", 1)]) + grad("stone", [(0, "#c8d0cc", 1), (1, "#5a6a70", 1)]) + ball("still", "#ffffff", "#fff8d8", "#e8d8a0"))
    body = stars(82, 90) + circle(320, 92, 220, "url(#lit)")
    for q in (62, 104, 150, 200, 254):
        body += oval(320, 90, q, q * .36, "none", stroke="#f4fff0", stroke_width=1.6, opacity=0.8)
    body += "".join(circle(x, y, s * 1.7, "url(#lit)", opacity=.6) + circle(x, y, s, f"url(#p{i})") for i, (x, y, s) in enumerate([(at(62, -90, .36, 320, 90) + (9,)), (at(104, 118, .36, 320, 90) + (13,)), (at(150, -60, .36, 320, 90) + (12,)), (at(200, 74, .36, 320, 90) + (18,)), (at(254, -104, .36, 320, 90) + (20,))]))
    body += oval(66 + 6, 112, 32, 7, "none", stroke="#f0e4ff", stroke_width=2.6, opacity=0.9)
    body += circle(320, 90, 24, "url(#still)") + circle(320, 90, 31, "none", stroke="#fffbe0", stroke_width=1.4)
    # Water with nothing moving on it, and the beads, put down for now.
    body += path("M0 200V156H640V200Z", "url(#water)") + "".join(oval(320, 178, q, q * .12, "none", stroke="#e8fff8", stroke_width=1.4, opacity=o) for q, o in [(110, .7), (170, .45), (240, .3), (320, .2)])
    body += path("M258 184Q262 168 292 166H350Q380 168 384 184Q320 196 258 184Z", "url(#stone)") + path("M268 176Q320 166 374 176", "none", stroke="#f0f4f0", stroke_width=1.6, opacity=0.6)
    beads = [(286, 168, 0), (303, 163, 1), (321, 161, 2), (339, 163, 3), (356, 168, 4)]
    body += path("M278 174Q286 160 321 158Q356 160 364 174", "none", stroke="#6a4a3a", stroke_width=1.6) + "".join(circle(x, y, 8, f"url(#p{i})") for x, y, i in beads) + "".join(reed(x, 186, h, l, "#2a4a44", "#6a4a3a") for x, h, l in [(40, 60, 6), (58, 44, -4), (74, 54, 5), (572, 50, -5), (592, 62, 5), (610, 42, 4)]) + "".join(oval(x, y, w, 4, "#4a8a6a") for x, y, w in [(130, 184, 22), (160, 192, 16), (500, 186, 24)]) + group("".join(leaf(0, 0, 15, t, c, fat=.36) for t, c in [(-160, "#ffd8e8"), (-125, "#ffb8d4"), (-90, "#ffe8f0"), (-55, "#ffb8d4"), (-20, "#ffd8e8")]), 500, 184)
    save("lagrange_still_point", defs, body)


def quasar_galaxy_eater():
    """Second Helping: she ate one star to be polite."""
    defs = (grad("sky", [(0, "#120a2c", 1), (0.7, "#3a1a56", 1), (1, "#7a2a5a", 1)]) + glow("lit", "#ff9ad0", 0.8) + grad("china", [(0, "#ffffff", 1), (1, "#b8b8e0", 1)]) + '<radialGradient id="hole"><stop offset="0" stop-color="#000000"/><stop offset="0.72" stop-color="#0a0418"/><stop offset="1" stop-color="#ffb0e0"/></radialGradient>' + grad("cloth", [(0, "#fff4f8", 1), (1, "#b8a0c8", 1)]) + grad("steel", [(0, "#ffffff", 1), (1, "#8a90b8", 1)], 0, 0, 1, 0))
    r = random.Random(51)
    body = stars(83, 140) + circle(320, 90, 260, "url(#lit)")
    # A galaxy, served on a plate.
    body += path("M0 200V166Q160 150 320 154Q480 150 640 166V200Z", "url(#cloth)") + "".join(path(f"M{x} {168 + (x % 3)}Q{x + (x - 320) * .06:.0f} 184 {x + (x - 320) * .12:.0f} 200", "none", stroke="#8a70a8", stroke_width=2, opacity=0.5) for x in range(30, 640, 58))
    body += oval(320, 132, 190, 46, "#4a2a5a", opacity=0.45) + oval(320, 122, 186, 45, "url(#china)") + oval(320, 120, 178, 41, "none", stroke="#e8a0c8", stroke_width=2.4) + oval(320, 121, 146, 32, "#1a0a34")
    for k in range(4):
        for i in range(60):
            t = i / 59
            a, d = math.tau * k / 4 + t * 4.4, 26 + 116 * t
            for _ in range(2):
                body += circle(320 + math.cos(a) * d + r.uniform(-5, 5), 116 + math.sin(a) * d * .22 + r.uniform(-1.5, 1.5) - 6 * (1 - t), r.uniform(.8, 2.8), r.choice(["#ffffff", "#ffc8e8", "#ff8ac8", "#a8c8ff", "#ffe8a0"]), opacity=round(r.uniform(.6, 1), 2))
    body += oval(320, 108, 42, 15, "url(#hole)") + oval(320, 108, 46, 17, "none", stroke="#fff0c8", stroke_width=2.4)
    # Stars going in, stretched on the way.
    for x, y, s in [(224, 24, 13), (292, 8, 9), (396, 18, 12), (454, 46, 10), (180, 62, 9)]:
        a = math.atan2(106 - y, 320 - x)
        body += path(f"M{x - math.sin(a) * s * .7:.0f} {y + math.cos(a) * s * .7:.0f}L{x + (320 - x) * .72:.0f} {y + (106 - y) * .72:.0f}L{x + math.sin(a) * s * .7:.0f} {y - math.cos(a) * s * .7:.0f}Z", "#fff0b0", opacity=0.55) + group(path(star(5, s, s * .45), "#ffe890"), x, y, x % 40)
    fork = path("M-12 -58V-34Q-12 -24 -3 -22V52Q0 58 3 52V-22Q12 -24 12 -34V-58H8V-36H4V-58H-1V-36H-4V-58Z", "url(#steel)")
    knife = path("M-5 -58Q12 -50 9 -8H-4V52Q-1 58 2 52V-8", "url(#steel)") + box(-4, -10, 7, 66, "url(#steel)", 3)
    body += group(fork, 96, 138, -8, 1.0) + group(knife, 548, 138, 8, 1.0) + group(path("M-16 -14L0 10L16 -14Q0 -22 -16 -14Z", "#fff4f8", stroke="#c8a0c8", stroke_width=1.4) + circle(0, -8, 3, "#e8a0c8"), 598, 170, 10, 1.1)
    save("quasar_galaxy_eater", defs, body)


def magnetar_black_heart():
    """One Teaspoon, Nine Billion Tons: do not lift with your back."""
    defs = (grad("sky", [(0, "#0c0a1c", 1), (1, "#2c2444", 1)]) + '<radialGradient id="core"><stop offset="0" stop-color="#ffffff"/><stop offset="0.6" stop-color="#e8f0ff"/><stop offset="1" stop-color="#8aa8ff"/></radialGradient>' + glow("lit", "#c8d8ff", 1.0) + grad("steel", [(0, "#ffffff", 1), (0.5, "#a8b0c8", 1), (1, "#4a5070", 1)]) + grad("table", [(0, "#6a4a5a", 1), (1, "#1c1020", 1)]) + grad("iron", [(0, "#6a6a80", 1), (1, "#1a1a28", 1)]))
    body = "".join(line(f"M{x} -6Q{x + (320 - x) * .42 * (1 if abs(x - 320) < 220 else .3):.0f} 92 {x} 170", "#6a7ac0", 1.4, opacity=0.6) for x in range(20, 640, 30)) + "".join(line(f"M-6 {y}Q320 {y + (92 - y) * 1.1:.0f} 646 {y}", "#6a7ac0", 1.4, opacity=0.6) for y in range(6, 170, 24)) + stars(84, 60) + circle(320, 88, 200, "url(#lit)")
    # A cage that has lost the argument.
    for s in (-1, 1):
        body += "".join(path(f"M{320 + s * a} 10Q{320 + s * b} 88 {320 + s * a} 162", "none", stroke="#4a4a60", stroke_width=6, stroke_linecap="round") + path(f"M{320 + s * a - 1.5} 12Q{320 + s * b - 1.500} 88 {320 + s * a - 1.5} 160", "none", stroke="#9a9ac0", stroke_width=1.4) for a, b in [(122, 34), (92, 26), (58, 20)])
    body += path("M188 16Q320 42 452 16L448 4Q320 28 192 4Z", "url(#iron)") + "".join(circle(x, y, 3, "#9a9ac0") for x, y in [(206, 13), (250, 21), (390, 21), (434, 13)])
    # The table under it, badly bent, and the spoon.
    body += path("M0 200V160H176Q250 162 284 180Q320 194 356 180Q390 162 464 160H640V200Z", "url(#table)") + line("M0 160H176Q250 162 284 180Q320 194 356 180Q390 162 464 160H640", "#c89aa0", 2.4) + "".join(line(d, "#0c0610", 2) for d in ("M286 182L270 200", "M352 182L372 200", "M320 188L314 200", "M300 186L296 200"))
    body += path("M352 144Q420 128 520 136Q560 140 574 146Q560 156 520 152Q420 150 356 160Z", "url(#steel)", stroke="#2a2c48", stroke_width=1.2) + path("M264 140Q266 178 320 180Q372 178 376 140Q320 128 264 140Z", "url(#steel)", stroke="#2a2c48", stroke_width=1.2) + oval(320, 141, 55, 9, "#5a6288")
    body += circle(320, 108, 74, "url(#lit)") + circle(320, 110, 32, "url(#core)") + oval(320, 110, 62, 12, "none", stroke="#ffffff", stroke_width=3) + path("M289 104A32 32 0 0 1 351 104", "none", stroke="#ffffff", stroke_width=4)
    # Small things that came too close.
    body += "".join(group(b, x, y, t) for b, x, y, t in [(path("M-9 -4H9V4H-9Z", "#c8d0e8", stroke="#4a5070", stroke_width=1), 214, 86, 30), (circle(0, 0, 7, "#e0a83c") + circle(0, 0, 3, "#8a5a1c"), 432, 72, 0), (path("M-3 -11L3 -11L1 11H-1Z", "#c8d0e8"), 402, 112, 70), (path("M-3 -11L3 -11L1 11H-1Z", "#c8d0e8"), 236, 122, -70), (path(star(8, 9, 6), "#a8b0c8") + circle(0, 0, 3, "#1a1a28"), 462, 108, 0)])
    # A set of scales, giving up.
    body += group(box(-26, -12, 52, 14, "#d84a4c", 4) + circle(0, -26, 17, "#fffaf0", stroke="#d84a4c", stroke_width=4) + "".join(line(f"M{math.sin(a) * 13:.1f} {-26 - math.cos(a) * 13:.1f}L{math.sin(a) * 10:.1f} {-26 - math.cos(a) * 10:.1f}", "#4a4a60", 1.4) for a in (math.radians(t) for t in range(-120, 121, 30))) + line("M0 -26L9 -17", "#d84a4c", 2.4) + path("M18 -40l8 -6l-3 -2l9 -6", "none", stroke="#ffd060", stroke_width=2), 92, 158) + group(path("M-18 -14H18L22 2H-22Z", "#4a5070") + path("M-8 -14Q-9 -26 0 -26Q9 -26 8 -14", "none", stroke="#6a7090", stroke_width=5) + "".join(circle(x, -6, 1.8, "#c8d0e8") for x in (-12, 12)), 548, 158) + group(path("M-18 -14H18L22 2H-22Z", "#3a3f5a") + path("M-8 -14Q-9 -26 0 -26Q9 -26 8 -14", "none", stroke="#5a6080", stroke_width=5), 594, 158, 0, .8)
    save("magnetar_black_heart", defs, body)


def parsec_one_giant_leap():
    """Personal Best: the bar is on another planet. Cleared it."""
    defs = (grad("sky", [(0, "#0e1040", 1), (0.6, "#2c3a8a", 1), (1, "#6a5ab8", 1)]) + ball("red", "#ffd0a8", "#d8643c", "#5a1c2c") + grad("track", [(0, "#e8704a", 1), (1, "#8a2c30", 1)]) + grad("arc", [(0, "#fff4c0", 0.1), (0.6, "#fff4c0", 1), (1, "#fff4c0", 0.4)], 0, 0, 1, 0) + glow("lit", "#c8d0ff", 0.8) + glow("pad", "#ffe8a0", 0.8))
    r = random.Random(9)
    body = stars(85, 150) + circle(320, 60, 210, "url(#lit)", opacity=0.6)
    # Lanes, running out of planet.
    body += path("M-10 200V120Q70 126 130 150Q176 170 196 200Z", "url(#track)") + "".join(path(f"M-10 {120 + d}Q{70 - d * .3:.0f} {126 + d} {130 - d * .5:.0f} {150 + d * .8:.0f}Q{172 - d * .7:.0f} {172 + d * .6:.0f} {190 - d} {204 + d}", "none", stroke="#fff4e8", stroke_width=2) for d in (6, 24, 44, 66)) + group(box(-13, -4, 26, 5, "#ffffff", 1) + path("M-13 -4L-5 -13L-2 -4Z M3 -4L11 -13L14 -4Z", "#ffd04a"), 104, 140, 22)
    # The far planet with its bar and its mat.
    body += circle(560, 244, 128, "url(#red)") + "".join(oval(x, y, a, a * .5, "#8a3028", opacity=0.6) for x, y, a in [(520, 156, 12), (600, 166, 15), (560, 186, 20), (490, 186, 12)])
    body += circle(556, 100, 60, "url(#pad)", opacity=.7) + line("M496 132V46M616 134V46", "#f4f8ff", 4) + "".join(box(494, y, 4, 6, "#e8483c") + box(614, y, 4, 6, "#e8483c") for y in range(52, 130, 14)) + line("M492 58H620", "#ffd04a", 4.5) + "".join(line(f"M{x} 58H{x + 14}", "#e8483c", 4.5) for x in range(504, 612, 32)) + box(508, 110, 100, 19, "#3a6ad8", 6) + box(508, 110, 100, 6, "#8ab0ff", 3)
    # Steps between: each footprint is a small galaxy.
    for i, (x, y) in enumerate([(162, 112), (214, 72), (274, 42), (340, 24), (408, 20), (472, 26)]):
        s, g = 1.0 - abs(i - 2.5) * .06, ""
        for k in (0, 1):
            g += "".join(circle(math.cos(math.pi * k + t * .32) * (3 + t * 1.6), math.sin(math.pi * k + t * .32) * (3 + t * 1.6) * .55, 2.6 - t * .11, r.choice(["#ffffff", "#ffd8f8", "#a8d8ff", "#fff0b0"])) for t in range(15))
        body += group(circle(0, 0, 32, "url(#lit)") + g + circle(0, 0, 5, "#ffffff"), x, y, -34 + i * 14, s)
    body += path("M122 142Q240 -40 430 16Q530 34 556 100", "none", stroke="url(#arc)", stroke_width=2, stroke_dasharray="3 6")
    body += path("M250 200V170H282V158H318V182H352V200Z", "#f0f0ff") + group(path(star(5, 7, 3), "#ffb030"), 300, 170) + group(circle(0, 0, 10, "#ffd860", stroke="#c88a2c", stroke_width=2) + path("M-6 -8L-11 -26H-3L0 -10L3 -26H11L6 -8Z", "#e8483c"), 300, 142)
    save("parsec_one_giant_leap", defs, body)


def lodestar_north_star():
    """Follow Me Home: she steers by the bakery."""
    defs = (grad("sky", [(0, "#0a1440", 1), (0.6, "#23408a", 1), (1, "#6a7ac0", 1)]) + glow("lit", "#fff4c8", 1.0) + grad("ray", [(0, "#fffbe0", 0.95), (1, "#fffbe0", 0)], 0, 1, 0, 0) + glow("lamp", "#ffc860", 1.0) + grad("snow", [(0, "#e8f0ff", 1), (1, "#7a90c8", 1)]) + grad("shop", [(0, "#c87a58", 1), (1, "#7a3a3c", 1)]))
    body = stars(86, 160) + circle(320, 56, 220, "url(#lit)")
    for i in range(8):
        body += group(path(f"M-6 0L0 {-(150 if i % 4 == 0 else 104 if i % 2 == 0 else 62)}L6 0Z", "url(#ray)"), 320, 56, 45 * i)
    body += group(path("M-6 0L0 -120L6 0Z", "url(#ray)"), 320, 56, 90) + group(path("M-6 0L0 -120L6 0Z", "url(#ray)"), 320, 56, 270) + group(path(star(8, 24, 10), "#fffbe0"), 320, 56) + circle(320, 56, 10, "#ffffff")
    # A small town at the end of the road, the bakery awake before anyone.
    body += ridge(3, 156, 7, "#1c2c60", 40) + path("M0 200V170Q160 158 320 166Q480 158 640 172V200Z", "url(#snow)")
    def home(x, y, w, h, wall, lit):
        return box(x - w / 2, y - h, w, h, wall) + path(f"M{x - w * .62:.0f} {y - h + 2}L{x} {y - h - w * .5:.0f}L{x + w * .62:.0f} {y - h + 2}Z", "#ffffff") + path(f"M{x - w * .5:.0f} {y - h + 2}L{x} {y - h - w * .38:.0f}L{x + w * .5:.0f} {y - h + 2}Z", wall) + "".join(box(x + s * w * .24 - 4, y - h * .7, 8, 10, "#ffd070" if lit else "#1a2450", 1) for s in (-1, 1))
    body += "".join(home(*h) for h in [(40, 172, 40, 26, "#34407a", 0), (92, 174, 36, 30, "#3e3a70", 0), (144, 172, 40, 24, "#34407a", 0), (196, 172, 34, 28, "#3e3a70", 0), (450, 172, 36, 28, "#34407a", 0), (500, 174, 40, 24, "#3e3a70", 0), (552, 172, 36, 30, "#34407a", 0), (604, 172, 42, 26, "#3e3a70", 0)])
    body += circle(320, 150, 90, "url(#lamp)") + box(276, 118, 88, 58, "url(#shop)") + path("M264 120L320 92L376 120Z", "#ffffff") + path("M278 119L320 98L362 119Z", "#8a4444") + box(346, 86, 11, 24, "#8a4444") + box(344, 83, 15, 5, "#ffffff", 2) + path("M351 82q-8 -10 2 -18q-6 -10 4 -16", "none", stroke="#f0f4ff", stroke_width=5, stroke_linecap="round", opacity=0.7)
    body += "".join(path(f"M{276 + i * 11} 126H{287 + i * 11}V136Q{281.5 + i * 11} 142 {276 + i * 11} 136Z", "#ffffff" if i % 2 else "#e8584c") for i in range(8)) + box(282, 144, 46, 24, "#ffe8a0", 1) + "".join(path(f"M{x} 166q0 -9 8 -9t8 9z", "#c8803c") + line(f"M{x + 5} 160l2 4M{x + 9} 159l2 4", "#ffe0a0", 1.2) for x in (285, 302)) + line("M282 154H328", "#8a4a3c", 1.6) + "".join(circle(x, 150, 3.4, "none", stroke="#c8803c", stroke_width=2.4) for x in (290, 302, 314)) + box(336, 144, 20, 32, "#5a2c30", 1) + box(339, 147, 14, 13, "#ffe8a0", 1) + circle(352, 164, 1.4, "#ffd070")
    body += path("M346 176Q340 186 380 190Q440 194 420 204H300Q320 190 334 176Z", "#fff0c8", opacity=0.7) + "".join(line(f"M{x} 188V152", "#1c2450", 3) + circle(x, 148, 24, "url(#lamp)") + box(x - 5, 141, 10, 13, "#ffe8a0", 2) + path(f"M{x - 7} 141L{x} 133L{x + 7} 141Z", "#1c2450") for x in (232, 414))
    save("lodestar_north_star", defs, body + flakes(21, 46))


def wane_thirteenth_moon():
    """Not On The Calendar: twelve squares, and one more moon."""
    defs = (grad("sky", [(0, "#100e30", 1), (0.7, "#2c2c66", 1), (1, "#5a5a98", 1)]) + ball("moon", "#ffffff", "#dce0f8", "#8a90c0") + glow("halo", "#d8dcff", 0.9) + grad("page", [(0, "#fffaf0", 1), (1, "#d8d0e0", 1)]) + grad("silver", [(0, "#ffffff", 1), (0.5, "#b8bce0", 1), (1, "#5a5e90", 1)]) + grad("wall", [(0, "#1c1c4a", 1), (1, "#38386c", 1)]))
    r = random.Random(13)
    body = stars(87, 130)
    # The calendar takes up the left; its thirteenth moon got out.
    def phase(x, y, q, t):
        dark, lit = "#2a2c5c", "#f0f2ff"
        out = circle(x, y, q, dark)
        if t in (0, 6):
            return circle(x, y, q, dark if t == 0 else lit)
        f = abs(6 - t) / 6
        rx = q * abs(1 - 2 * f)
        s = 1 if t < 6 else 0
        return out + path(f"M{x} {y - q}A{q} {q} 0 0 {s} {x} {y + q}A{rx:.2f} {q} 0 0 {(1 - s) if f > .5 else s} {x} {y - q}Z", lit)
    cal = box(-122, -76, 244, 160, "#0a0a24", 6, opacity=0.5) + box(-126, -80, 244, 160, "url(#page)", 6) + path("M-126 -74Q-126 -80 -120 -80H112Q118 -80 118 -74V-54H-126Z", "#5a4a98") + "".join(circle(-106 + i * 34.5, -80, 4, "#d8dcf0", stroke="#4a4c80", stroke_width=1.6) for i in range(7)) + "".join(circle(-60 + i * 28, -67, 3, "#d8d0ff") for i in range(5))
    for i in range(12):
        x, y = -98 + (i % 4) * 63, -30 + (i // 4) * 42
        cal += box(x - 27, y - 18, 54, 36, "none", 3, stroke="#b0a8c8", stroke_width=1.2) + phase(x, y, 13, (i + 1) % 12)
    body += group(cal, 154, 98, -3)
    body += path("M284 128Q330 170 384 126", "none", stroke="#e8ecff", stroke_width=1.8, stroke_dasharray="2 5")
    # The other one: silver, awake, with somebody's desk under it.
    body += circle(438, 82, 190, "url(#halo)") + circle(438, 82, 66, "url(#moon)") + "".join(oval(x, y, s, s * .8, "#b0b6dc", opacity=0.55) for x, y, s in [(396, 58, 9), (468, 40, 8), (484, 100, 10), (408, 116, 8)])
    body += path("M412 76q10 -9 20 0M446 76q10 -9 20 0", "none", stroke="#5a5e90", stroke_width=2.6, stroke_linecap="round") + path("M414 80q8 6 16 0M448 80q8 6 16 0", "none", stroke="#5a5e90", stroke_width=1.6) + path("M439 80L434 98Q439 102 444 98", "none", stroke="#8a90c0", stroke_width=2.4, stroke_linecap="round") + path("M422 110Q439 122 456 110", "none", stroke="#5a5e90", stroke_width=2.6, stroke_linecap="round")
    body += "".join(spark(438 + math.cos(a) * 92, 82 + math.sin(a) * 84, 6 if i % 2 else 10, "#ffffff") for i, a in enumerate(math.tau * k / 13 for k in range(13)))
    body += path("M300 200V180H640V200Z", "#1a1840") + line("M300 180H640", "#8a8ac8", 2) + group(path("M-16 0L0 -30L16 0", "none", stroke="#c8ccec", stroke_width=3) + path("M-12 -8Q0 -2 12 -8", "none", stroke="#c8ccec", stroke_width=2) + line("M-26 -22L18 -38", "#c8ccec", 5) + circle(0, -30, 4, "#5a5e90"), 566, 180) + group(oval(0, 0, 14, 4, "#5a4a98") + path("M-10 -2L-8 -14H8L10 -2Z", "#7a6ac0") + line("M2 -12Q12 -34 24 -38", "#ffffff", 2.4), 354, 178) + "".join(group(box(-20, -3, 40, 6, c, 1), x, y, t) for x, y, t, c in [(440, 176, 0, "#c85a7a"), (443, 170, 2, "#5a8ac8"), (438, 164, -2, "#e0c070")])
    save("wane_thirteenth_moon", defs, body)


def umbra_total_eclipse():
    """Bring The Glasses: eleven times, and everyone looked up."""
    defs = (grad("sky", [(0, "#0c1030", 1), (0.6, "#2e3a6a", 1), (1, "#f09a5a", 1)]) + glow("crown", "#ffffff", 1.0) + grad("ray", [(0, "#ffffff", 0.9), (1, "#c8d8ff", 0)], 0, 1, 0, 0) + grad("hill", [(0, "#1a1a34", 1), (1, "#06060e", 1)]) + grad("film", [(0, "#ffb040", 1), (1, "#5a2a10", 1)]))
    r = random.Random(31)
    body = stars(88, 170) + circle(320, 74, 230, "url(#crown)", opacity=0.75)
    for i in range(26):
        body += group(path(f"M-9 0Q-2 {-r.uniform(20, 40):.0f} 0 {-r.uniform(46, 116):.0f}Q2 -30 9 0Z", "url(#ray)", opacity=0.75), 320 + math.sin(math.tau * i / 26) * 46, 74 - math.cos(math.tau * i / 26) * 46, 360 * i / 26)
    body += circle(320, 74, 53, "#ffffff") + circle(320, 74, 50, "#05050c") + circle(357, 39, 14, "url(#crown)") + spark(357, 39, 20)
    body += "".join(spark(x, y, s) for x, y, s in [(196, 58, 7), (438, 92, 8), (470, 40, 5), (160, 100, 5)])
    # The crowd on the hill, all in the glasses.
    body += path("M0 200V168Q160 148 320 156Q480 148 640 170V200Z", "url(#hill)")
    people = [(40, 178, 1.0), (84, 182, 1.15), (134, 176, .95), (176, 184, 1.2), (226, 178, 1.0), (270, 186, 1.2), (320, 180, 1.05), (368, 186, 1.2), (414, 178, 1.0), (460, 184, 1.15), (508, 176, .95), (552, 184, 1.2), (602, 178, 1.05)]
    for i, (x, y, k) in enumerate(people):
        hair = ["#2a2440", "#3a2030", "#1e2a44", "#40303a"][i % 4]
        p = path("M-24 34Q-24 8 0 8Q24 8 24 34Z", hair) + circle(0, -5, 14, "#4a4468") + path("M-14 -4Q-15 -21 0 -21Q15 -21 14 -4Q8 -14 0 -13Q-8 -14 -14 -4Z", hair) + box(-14, -9, 28, 10, "#ffffff", 1) + box(-11.500, -7, 10, 6, "url(#film)", 1) + box(1.5, -7, 10, 6, "url(#film)", 1) + path("M-14 -14Q0 -22 14 -14", "none", stroke="#e8f0ff", stroke_width=1.6, opacity=0.8)
        body += group(p, x, y, (320 - x) * .03, k) + (group(line("M20 26L30 2", hair, 7) + circle(30, 0, 4, "#4a4468"), x, y, 0, k) if i in (3, 9) else "")
    save("umbra_total_eclipse", defs, body)


def orrery_grand_design():
    """To Scale: the first model had a small error."""
    defs = (grad("sky", [(0, "#241a3a", 1), (1, "#4a2c40", 1)]) + grad("gold", GOLD) + glow("sun", "#fff0b0", 1.0) + ball("star", "#ffffff", "#ffe890", "#ffb040", 0.5, 0.5) + ball("a", "#ffe0b8", "#c88a5a", "#5a3020") + ball("b", "#c8f0ff", "#3a88d0", "#12305e") + ball("c", "#ffd0b8", "#d0583c", "#5a1c1c") + ball("d", "#fff0d0", "#d8a86a", "#6a4428") + ball("e", "#fff8d8", "#e0c888", "#7a6238") + ball("f", "#d8fff8", "#5ac0c0", "#1c5060") + grad("wood", [(0, "#a86a40", 1), (1, "#4a2a20", 1)]))
    r = random.Random(27)
    body = "".join(group(gear(q, n, "#5a3a4a", .26, "#2c1c30"), x, y, t, opacity=0.65) for x, y, q, n, t in [(60, 46, 54, 14, 5), (134, 104, 38, 10, 12), (582, 50, 58, 15, 3), (500, 116, 40, 11, 8), (24, 152, 44, 12, 0), (620, 150, 44, 12, 7)]) + circle(320, 80, 250, "url(#sun)")
    orbits = [(54, 14, 20, 5, "a"), (92, 24, 210, 9, "b"), (132, 34, 330, 7, "c"), (182, 46, 130, 17, "d"), (236, 58, 246, 14, "e"), (288, 68, 40, 10, "f")]
    for a, b, *_ in orbits:
        body += oval(320, 82, a, b, "none", stroke="url(#gold)", stroke_width=2.6)
    # Back half first, then the sun and its post, then the front half.
    def planet(a, b, t, s, c):
        x, y = 320 + math.cos(math.radians(t)) * a, 82 + math.sin(math.radians(t)) * b
        out = line(f"M320 118Q{(320 + x) / 2:.0f} {(118 + y) / 2 + 10:.0f} {x:.0f} {y + s + 7:.0f}V{y:.0f}", "#e0a83c", 2) + circle(x, y, s, f"url(#{c})")
        if c == "e":
            out += oval(x, y, s * 1.9, s * .5, "none", stroke="#fff0c0", stroke_width=2.6)
        if c == "d":
            out += "".join(path(f"M{x - s * w:.1f} {y + h}Q{x} {y + h + 3} {x + s * w:.1f} {y + h}", "none", stroke="#8a5a3c", stroke_width=2) for h, w in [(-7, .85), (0, .98), (7, .85)])
        return out
    back = [o for o in orbits if o[2] > 180]
    body += "".join(planet(*o) for o in back) + path("M314 90H326L330 160H310Z", "url(#gold)") + circle(320, 80, 62, "url(#sun)") + circle(320, 80, 21, "url(#star)") + "".join(group(path("M-2.500 -25L0 -34L2.5 -25Z", "#ffe890"), 320, 80, 30 * i) for i in range(12)) + "".join(planet(*o) for o in orbits if o[2] <= 180)
    body += group(gear(30, 14, "url(#gold)", .2, "#5a3a14"), 320, 150, 0, "1 0.42") + group(gear(17, 9, "url(#gold)", .2, "#5a3a14"), 364, 156, 10, "1 0.42") + group(gear(17, 9, "url(#gold)", .2, "#5a3a14"), 276, 156, 0, "1 0.42")
    body += path("M0 200V176H640V200Z", "url(#wood)") + path("M258 176Q262 162 320 162Q378 162 382 176Z", "url(#gold)") + line("M0 176H640", "#e0a870", 2)
    # Us, corrected in red pencil.
    body += group(box(-50, -17, 100, 34, "#fff8e4", 2, stroke="#c8a878", stroke_width=1.2) + "".join(oval(-20, 0, q, q * .4, "none", stroke="#5a6a90", stroke_width=1.2) for q in (10, 18, 26)) + circle(-20, 0, 3, "#e0a83c") + circle(-2, 1, 2.6, "#3a88d0") + oval(-2, 1, 8, 7, "none", stroke="#d83a3c", stroke_width=2) + line("M10 -6L28 -10M16 -11L10 -6L17 -3", "#d83a3c", 2) + line("M30 -10H42M30 -4H40M30 6H44", "#5a6a90", 1.4), 132, 184, -5) + group(line("M-26 0H22", "#d83a3c", 5) + path("M22 -2.500L32 0L22 2.5Z", "#f0d8a8") + box(-31, -2.5, 6, 5, "#ffb0b0", 1), 216, 188, 8) + group(line("M0 -26L-9 6M0 -26L11 4", "#e0a83c", 3) + circle(0, -27, 4, "#e0a83c"), 476, 184)
    save("orrery_grand_design", defs, body)


def payload_orbital_strike():
    """Look Up: she points. Something in orbit points too."""
    defs = (grad("sky", [(0, "#080c24", 1), (0.5, "#1c3a5c", 1), (1, "#d88a5a", 1)]) + grad("beam", [(0, "#ffffff", 1), (1, "#ffd880", 0.75)]) + grad("wide", [(0, "#ffd880", 0.5), (1, "#ffd880", 0.12)]) + glow("hit", "#fff0c0", 1.0) + grad("hull", [(0, "#e8ecf4", 1), (1, "#5a6480", 1)]) + grad("land", [(0, "#7a4a3c", 1), (1, "#2a1a24", 1)]) + glow("eye", "#ff6a4a", 1.0))
    body = stars(90, 120)
    # The gun, up where the air runs out.
    gun = "".join(box(s * 64 - 30 if s > 0 else -94, -10, 60, 20, "#2a5aa8", 1, stroke="#a8c8f0", stroke_width=1.2) + "".join(line(f"M{s * x} -10V10", "#a8c8f0", 0.9) for x in (44, 54, 64, 74, 84)) + line(f"M{s * 22} 0H{s * 36}", "#c8d0e0", 4) for s in (-1, 1))
    gun += path("M-26 -20H26L30 6L18 18H-18L-30 6Z", "url(#hull)", stroke="#2a3048", stroke_width=1.4) + box(-20, -12, 40, 6, "#e8583c", 1) + path("M-13 18H13L10 40H-10Z", "#5a6480") + path("M-15 40H15L18 48H-18Z", "url(#hull)") + "".join(circle(x, 2, 2.4, "#ffd880") for x in (-12, 0, 12))
    body += group(gun, 320, 20, 0, 0.95) + "".join(group(satellite(.55), x, y, t) for x, y, t in [(104, 34, -16), (536, 34, 16), (190, 66, 12), (452, 66, -12)])
    body += "".join(line(f"M{x} {y}L320 172", "#ff8a5a", 1.2, stroke_dasharray="4 5", opacity=0.8) for x, y in [(104, 44), (536, 44), (190, 76), (452, 76)])
    body += ridge(12, 150, 12, "#4a3448", 36) + path("M0 200V170Q160 160 320 166Q480 160 640 172V200Z", "url(#land)")
    body += path("M300 66H340L366 172H274Z", "url(#wide)") + path("M311 66H329L334 172H306Z", "url(#beam)") + circle(320, 168, 110, "url(#hit)") + oval(320, 172, 60, 11, "#fff8e0")
    # A gunsight on the ground, and one small flag, far enough back.
    body += "".join(oval(320, 174, q, q * .2, "none", stroke="#ff6a4a", stroke_width=2.4, stroke_dasharray=d) for q, d in [(84, "30 8"), (112, "60 14")]) + "".join(line(d, "#ff6a4a", 2.4) for d in ("M186 174H216", "M424 174H454"))
    body += "".join(group(path(poly([(-a, 0), (-a * .3, -a), (a * .8, -a * .5), (a, a * .4)]), c), x, y, t) for x, y, a, t, c in [(262, 140, 7, 20, "#a86a50"), (384, 136, 8, -30, "#a86a50"), (240, 158, 5, 60, "#7a4a3c"), (402, 156, 5, 10, "#7a4a3c"), (286, 118, 4, 0, "#c88a60"), (358, 112, 4, 40, "#c88a60")])
    body += group(line("M0 0V-46", "#d8d0c8", 3) + path("M1 -46H34L26 -36L34 -26H1Z", "#ff6a3c") + path("M1 -46H34L26 -36H1Z", "#ffd04a") + path("M-20 0Q-10 -12 0 -10Q12 -12 22 0Z", "#4a3438"), 96, 178) + group(line("M0 -22L-12 6M0 -22L12 6M0 -22V6", "#2a2030", 3) + box(-14, -32, 28, 11, "#3a4a5a", 3) + circle(15, -26, 4, "url(#eye)") + circle(15, -26, 2.6, "#ffb8a0"), 140, 182)
    body += group(box(-18, -14, 36, 16, "#5a6a4a", 2) + line("M-18 -7H18", "#3a4632", 1.6) + line("M10 -14L22 -44", "#c8d0c0", 2) + circle(22, -45, 2, "#ff6a4a"), 556, 180) + group(box(-18, -14, 36, 16, "#5a6a4a", 2) + line("M-18 -7H18", "#3a4632", 1.6), 590, 186, 6)
    save("payload_orbital_strike", defs, body)


def capcom_mission_zero():
    """All Stations Go: forty crews. Yours is next."""
    defs = (grad("sky", [(0, "#12202c", 1), (1, "#24404a", 1)]) + grad("screen", [(0, "#0c3a44", 1), (1, "#04161e", 1)]) + glow("lit", "#7affc8", 0.6) + grad("desk", [(0, "#8a9aa0", 1), (1, "#34464e", 1)]) + grad("crt", [(0, "#1c6a50", 1), (1, "#062a24", 1)]) + grad("sea", [(0, "#0e4a58", 1), (1, "#0a3444", 1)]))
    body = box(0, 0, 640, 18, "#1c2e38") + "".join(box(x, 4, 52, 6, "#dff4f0", 3, opacity=0.8) for x in (60, 294, 528)) + circle(320, 70, 270, "url(#lit)", opacity=0.7)
    # The big board: a world, three passes, one crew.
    body += box(140, 16, 360, 108, "#3a525c", 5) + box(147, 22, 346, 96, "url(#sea)", 2) + "".join(line(f"M147 {y}H493", "#3a8a8a", 0.8, opacity=0.6) for y in (46, 70, 94)) + "".join(line(f"M{x} 22V118", "#3a8a8a", 0.8, opacity=0.6) for x in range(176, 490, 29))
    for pts in ([(168, 44), (196, 34), (222, 38), (228, 52), (212, 62), (204, 74), (192, 66), (176, 58)], [(212, 78), (230, 80), (236, 92), (224, 110), (214, 100)], [(290, 38), (318, 30), (330, 42), (316, 52), (296, 52)], [(296, 58), (326, 58), (338, 74), (324, 100), (310, 92), (302, 76)], [(338, 34), (390, 26), (440, 34), (452, 48), (424, 62), (398, 74), (372, 60), (348, 54)], [(428, 86), (452, 82), (462, 96), (444, 104), (428, 98)]):
        body += blob(pts, "#2a9a80", opacity=0.75)
    body += "".join(path(f"M147 {70 + math.sin(p) * a:.0f}" + "".join(f"L{147 + i * 346 / 48:.0f} {70 + math.sin(p + i * math.tau / 48 * 1.15) * a:.0f}" for i in range(1, 49)), "none", stroke=c, stroke_width=w) for p, a, c, w in [(0, 34, "#ffd060", 2.4), (.9, 34, "#ffd060", 1.2), (1.8, 34, "#ffd060", 0.9)])
    x, y = 147 + 27 * 346 / 48, 70 + math.sin(27 * math.tau / 48 * 1.15) * 34
    body += circle(x, y, 9, "none", stroke="#ffffff", stroke_width=1.8) + circle(x, y, 3.4, "#ff6a4a") + line(f"M{x + 8:.0f} {y - 6:.0f}L{x + 26:.0f} {y - 18:.0f}H{x + 52:.0f}", "#ffffff", 1.4)
    for sx in (18, 512):
        body += box(sx, 28, 110, 84, "#3a525c", 4) + box(sx + 6, 34, 98, 72, "url(#screen)", 2)
    body += "".join(circle(40 + (i % 6) * 13.500, 50 + (i // 6) * 14, 4, "#5affa8") for i in range(24)) + "".join(line("M526 " + f"{y}" + "".join(f"L{526 + i * 7} {y + d}" for i, d in enumerate([0, 0, -2, 0, 9, -14, 8, 0, 0, -3, 0, 0, 0])), c, 1.8) for y, c in [(50, "#5affa8"), (72, "#ffd060"), (94, "#7ad8ff")])
    # Rows of desks, all green; the chair in front is his.
    for row, (y, k, xs) in enumerate([(148, .72, range(60, 620, 74)), (180, 1.05, (70, 178, 462, 570))]):
        for x in xs:
            d = box(-42, 0, 84, 30, "url(#desk)", 2) + box(-32, -26, 30, 25, "#c8d4d0", 4) + box(-28, -22, 22, 16, "url(#crt)", 3) + box(2, -26, 30, 25, "#c8d4d0", 4) + box(6, -22, 22, 16, "url(#crt)", 3) + line("M-25 -14h5l2 -4l3 7l2 -3h4M9 -17H24M9 -13H20M9 -9H23", "#7affc0", 1.3) + "".join(circle(-34 + i * 10, 8, 2.6, "#5affa8") for i in range(8))
            body += group(d, x, y, 0, k)
    body += box(272, 170, 96, 34, "url(#desk)", 3) + "".join(circle(282 + i * 11, 178, 3.4, "#5affa8") for i in range(8)) + group(path("M-20 4Q-22 -22 0 -22Q22 -22 20 4", "none", stroke="#f0f4f0", stroke_width=5) + box(-26, -2, 12, 18, "#2a3a44", 5) + box(14, -2, 12, 18, "#2a3a44", 5) + path("M-20 14Q-20 26 -4 26", "none", stroke="#f0f4f0", stroke_width=3) + oval(-1, 26, 6, 4, "#2a3a44"), 320, 146) + group(path("M-9 -14H9L7 4H-7Z", "#f4f0e4") + path("M9 -11Q18 -10 15 -3Q12 1 8 -1", "none", stroke="#f4f0e4", stroke_width=2.6) + "".join(path(f"M{x} -18q4 -5 0 -10", "none", stroke="#d8e8e4", stroke_width=1.8, opacity=0.7) for x in (-3, 4)), 388, 166)
    save("capcom_mission_zero", defs, body)


def ansible_first_contact():
    """We Heard You: nine years of hello, and one answer."""
    defs = (grad("sky", [(0, "#0a1034", 1), (0.6, "#263a78", 1), (1, "#a85a8a", 1)]) + glow("lit", "#8affea", 0.8) + grad("dish", [(0, "#ffffff", 1), (1, "#8a98c0", 1)], 0, 0, 1, 1) + grad("land", [(0, "#3a2a50", 1), (1, "#100c20", 1)]) + grad("ring", [(0, "#c8fff4", 1), (1, "#4ad8d0", 1)]) + glow("lamp", "#ffd070"))
    r = random.Random(17)
    body = stars(92, 160) + circle(392, 60, 190, "url(#lit)")
    # A circle of round letters no one here invented.
    def glyph(i):
        q = random.Random(i * 7 + 1)
        out = circle(0, 0, 8.500, "none", stroke="#c8fff4", stroke_width=2.4, stroke_dasharray=f"{q.randint(26, 44)} {q.randint(6, 12)}")
        for _ in range(q.randint(1, 3)):
            a, d = q.uniform(0, math.tau), q.choice([3, 5.500, 12])
            out += circle(math.cos(a) * d, math.sin(a) * d, q.choice([1.8, 2.6]), "#ffffff")
        return out + (circle(0, 0, 3.6, "none", stroke="#8affea", stroke_width=1.6) if q.random() < .5 else "")
    for n, q, s in [(12, 62, 1.0), (7, 30, .8)]:
        for i in range(n):
            a = math.tau * i / n + .2
            body += group(glyph(i + n), 392 + math.cos(a) * q * 1.05, 62 + math.sin(a) * q * .9, i * 40, s)
    body += oval(392, 62, 82, 71, "none", stroke="#8affea", stroke_width=1.4, opacity=0.8) + oval(392, 62, 47, 41, "none", stroke="#8affea", stroke_width=1.2, opacity=0.6) + spark(392, 62, 13)
    body += ridge(6, 148, 14, "#4a3a70", 44) + path("M0 200V172Q160 156 320 168Q480 158 640 174V200Z", "url(#land)")
    # The dish, and a row of smaller ones, all turned the same way.
    def dish(k):
        return group(path("M-24 62L-6 14H6L24 62Z", "#5a688c") + line("M-20 52L12 26M20 52L-12 26M-16 40H16", "#2a3450", 2) + box(-30, 60, 60, 7, "#2a3450", 2) + group(path("M-52 -8Q-44 32 0 34Q44 32 52 -8Z", "url(#dish)") + oval(0, -8, 52, 12, "#dfe6f8") + oval(0, -7, 45, 9, "#a8b4d8") + line("M-30 -6L0 -44L30 -6M0 0V-44", "#5a688c", 2.2) + circle(0, -46, 5, "#ffd070"), 0, 2, 34), k=k)
    body += "".join(group(dish(k), x, y) for x, y, k in [(38, 144, .36), (92, 140, .42), (150, 134, .5)]) + group(dish(1.12), 238, 112)
    body += "".join(path(f"M{276 + i * 12} {74 - i * 6}Q{294 + i * 13} {62 - i * 3} {292 + i * 13} {44 - i * 5}", "none", stroke="#ffe0a0", stroke_width=2.4, stroke_linecap="round", opacity=.9 - i * .2) for i in range(3))
    body += group(box(-30, -26, 60, 28, "#c8d0e0", 1) + path("M-36 -26H36L30 -34H-30Z", "#5a688c") + box(-22, -19, 14, 11, "#ffe08a", 1) + box(-2, -19, 14, 11, "#ffe08a", 1) + box(18, -18, 9, 20, "#5a3a4a", 1), 520, 176) + circle(506, 160, 34, "url(#lamp)") + line("M560 176V120M552 130H568M554 140H566", "#c8d0e0", 2) + circle(560, 118, 2.6, "#ff6a5a") + "".join(group(path("M0 0l-3 -8M0 0l1 -10M0 0l5 -7", "none", stroke="#7a5a98", stroke_width=1.6), x, 184) for x in (70, 130, 330, 420, 470, 600))
    save("ansible_first_contact", defs, body)


def drogue_falling_star():
    """Impact Site: one passenger went in. Two sets of tracks came out."""
    defs = (grad("sky", [(0, "#160c1e", 1), (0.6, "#4a1e30", 1), (1, "#c85a3a", 1)]) + grad("trail", [(0, "#ffd890", 0), (0.6, "#ff9a4a", 0.6), (1, "#fff4c8", 1)], 0, 0, 1, 1) + glow("hot", "#ff8a3a", 1.0) + grad("ground", [(0, "#5a3038", 1), (1, "#180c14", 1)]) + grad("pod", [(0, "#a8a0a8", 1), (0.6, "#4a444e", 1), (1, "#1c181e", 1)]) + grad("pit", [(0, "#ffb050", 1), (1, "#5a1c1c", 1)]) + grad("wing", [(0, "#2a2434", 1), (1, "#08060c", 1)]))
    r = random.Random(29)
    body = stars(93, 80, "#ffe0d0") + path("M-20 -40L30 -50L330 128L304 142Z", "url(#trail)", opacity=0.8) + path("M60 -40L84 -46L322 130L312 136Z", "#fff4c8", opacity=0.6) + circle(320, 140, 230, "url(#hot)")
    body += ridge(14, 146, 8, "#3a1c28", 30) + path("M0 200V162Q160 150 230 158L410 158Q520 152 640 164V200Z", "url(#ground)")
    body += oval(320, 172, 128, 25, "#2a1218") + oval(320, 170, 116, 20, "url(#pit)")
    for i in range(22):
        a = math.tau * i / 22
        x, y, s = 320 + math.cos(a) * 126, 172 + math.sin(a) * 24, r.uniform(8, 15)
        body += path(poly([(x - s, y + s * .4), (x - s * .5, y - s * .7), (x + s * .4, y - s * .9), (x + s, y + s * .2), (x, y + s * .6)]), r.choice(["#4a2830", "#6a3a3c", "#381c26"])) if math.sin(a) < 0 else ""
    # Feathers the size of doors, folded round the open pod.
    fan = "".join(group(path(f"M0 0Q{l * .3:.0f} {-l * .16:.0f} {l} -4Q{l * .6:.0f} {l * .14:.0f} 0 10Z", "url(#wing)", stroke="#ff9a5a", stroke_width=1.2) + line(f"M4 3L{l * .86:.0f} -2", "#7a4a4a", 1), 20, i * 3, -(74 - i * 17)) for i, l in enumerate([98, 116, 122, 112, 92]))
    body += group(both(fan), 320, 126)
    pod = path("M-32 34Q-40 -8 -20 -34Q0 -52 20 -34Q40 -8 32 34Q0 46 -32 34Z", "url(#pod)", stroke="#120c10", stroke_width=2) + path("M-19 26Q-24 -6 -10 -22Q0 -30 10 -22Q24 -6 19 26Q0 32 -19 26Z", "#1a0c10") + path("M-13 22Q-16 -4 -6 -14Q0 -18 6 -14Q16 -4 13 22Z", "#ffb060", opacity=0.9) + line("M-30 8H-22M22 8H30M-26 -14L-19 -10M26 -14L19 -10", "#ff9a4a", 2.4) + "".join(circle(x, y, 2, "#d8d0d8") for x, y in [(-31, 22), (31, 22), (-24, -24), (24, -24)])
    body += group(pod, 320, 138, 8, 1.05) + path("M352 128L386 118L394 152L360 164Z", "url(#pod)", stroke="#120c10", stroke_width=1.6)
    # Boots going left. Something with claws going right.
    body += "".join(oval(x, y, 7, 3, "#1c0c12") + oval(x + 8, y, 2.6, 2.2, "#1c0c12") for x, y in [(182, 178), (156, 186), (128, 180), (100, 188), (70, 182)]) + "".join(line(f"M{x} {y}l13 -4M{x} {y}l14 1M{x} {y}l11 5M{x} {y}l-7 0", "#1c0c12", 2.6) for x, y in [(452, 178), (486, 188), (520, 178), (556, 188), (594, 178)])
    body += "".join(group(path("M0 0Q6 -10 24 -12Q18 0 0 2Z", "#1a1420", stroke="#ff9a5a", stroke_width=0.8), x, y, t) for x, y, t in [(200, 70, 20), (438, 60, -40), (480, 96, 60), (166, 116, -20), (404, 26, 100)])
    save("drogue_falling_star", defs, body + dots(19, 80, ["#ffb050", "#ffe0a0", "#ff7a3a"], (180, 10, 470, 160), (1, 1.6, 2.2)))


def epoch_end_of_days():
    """One Minute Left: dawn is polite, midnight is not."""
    defs = (grad("sky", [(0, "#0a0c28", 1), (0.6, "#2a2a60", 1), (1, "#7a4a7a", 1)]) + grad("gold", GOLD) + '<radialGradient id="dial"><stop offset="0" stop-color="#3a3a78"/><stop offset="1" stop-color="#0e0e2c"/></radialGradient>' + glow("lit", "#ffd890", 0.9) + grad("stone", [(0, "#5a4a78", 1), (1, "#1a1430", 1)]) + grad("dawn", [(0, "#ffb088", 1), (1, "#ffe8c0", 1)]) + grad("noon", [(0, "#4aa8f0", 1), (1, "#c8ecff", 1)]))
    body = stars(94, 110) + circle(320, 92, 230, "url(#lit)")
    # The tower fills the sky; its face is nearly there.
    body += path("M196 200V60Q196 -30 320 -40Q444 -30 444 60V200Z", "url(#stone)") + "".join(line(f"M{x} 200V{y}", "#0e0a20", 2, opacity=.5) for x, y in [(210, 40), (430, 40)]) + "".join(box(x, y, 24, 9, "#7a6a9a", 1, opacity=0.35) for x, y in [(204, 170), (412, 170), (202, 150), (414, 146), (206, 188), (408, 188)])
    face = circle(0, 0, 94, "url(#gold)") + circle(0, 0, 86, "url(#dial)") + circle(0, 0, 58, "none", stroke="#e0a83c", stroke_width=1.6)
    for i in range(60):
        a = math.tau * i / 60
        face += line(f"M{math.sin(a) * 84:.1f} {-math.cos(a) * 84:.1f}L{math.sin(a) * (78 if i % 5 else 74):.1f} {-math.cos(a) * (78 if i % 5 else 74):.1f}", "#ffe8a8", 1 if i % 5 else 2.4)
    marks = {0: "XII", 1: "I", 2: "II", 3: "III", 4: "IV", 5: "V", 6: "VI", 7: "VII", 8: "VIII", 9: "IX", 10: "X", 11: "XI"}
    for i, m in marks.items():
        wide = {"I": 3.6, "V": 8, "X": 8}
        x = -sum(wide[c] for c in m) / 2
        g = ""
        for c in m:
            w = wide[c]
            g += {"I": line(f"M{x + w / 2:.1f} -6V6", "#ffe8a8", 2.2), "V": line(f"M{x + 1:.1f} -6L{x + w / 2:.1f} 6L{x + w - 1:.1f} -6", "#ffe8a8", 2), "X": line(f"M{x + 1:.1f} -6L{x + w - 1:.1f} 6M{x + w - 1:.1f} -6L{x + 1:.1f} 6", "#ffe8a8", 2)}[c]
            x += w
        a = math.tau * i / 12
        face += group(g, math.sin(a) * 66, -math.cos(a) * 66, 30 * i)
    face += group(path("M-4 12L-5 -30L0 -46L5 -30L4 12Z", "url(#gold)"), turn=-0.5) + group(path("M-2.500 18L-3 -62L0 -78L3 -62L2.5 18Z", "#fff4d0"), turn=-6) + circle(0, 0, 7, "url(#gold)") + circle(0, 0, 3, "#5a2a14")
    body += circle(320, 98, 118, "url(#lit)", opacity=0.7) + group(face, 320, 98)
    # The rest of the day, one window each: dawn, noon.
    for x, f, sun, c in [(96, "url(#dawn)", 112, "#fff4d0"), (544, "url(#noon)", 70, "#fff8c8")]:
        arch = lambda w, h: f"M{x - w} 156V{156 - h}Q{x - w} {156 - h - w} {x} {156 - h - w}Q{x + w} {156 - h - w} {x + w} {156 - h}V156Z"
        body += path(arch(48, 74), "url(#stone)") + path(arch(40, 72), f) + circle(x, sun, 14, c) + (path(f"M{x - 40} 156V122Q{x - 20} 112 {x} 118Q{x + 20} 112 {x + 40} 122V156Z", "#c86a6a") if x < 320 else path(f"M{x - 40} 156V130Q{x - 10} 118 {x + 40} 128V156Z", "#5ab870")) + line(f"M{x} 156V42M{x - 40} 96H{x + 40}", "#3a2c58", 3)
    body += path("M0 200V176H640V200Z", "#120e28") + line("M0 176H196M444 176H640", "#8a6ab0", 2) + "".join(candle(x, 178, h, "#f0e4ff") for x, h in [(30, 24), (44, 16), (158, 22), (170, 30), (470, 30), (482, 20), (596, 16), (610, 26)])
    save("epoch_end_of_days", defs, body)


BANNERS = (kessler_chain_reaction, lagrange_still_point, quasar_galaxy_eater, magnetar_black_heart, parsec_one_giant_leap, lodestar_north_star,
           wane_thirteenth_moon, umbra_total_eclipse, orrery_grand_design, payload_orbital_strike, capcom_mission_zero, ansible_first_contact,
           drogue_falling_star, epoch_end_of_days)
