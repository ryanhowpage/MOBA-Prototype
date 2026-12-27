"""Deep Space banners: storm, blade and sky. The rules at the top of build.py and skins.py hold."""
import math
import random

from build import glow, grad, save, stars
from scenery import *
from skins import ball, bolt, box, circle, cloud, group, line, oval, path, poly, ridge, spark, star

GOLD = [(0, "#fff0a8", 1), (0.5, "#e0a83c", 1), (1, "#8a5a1c", 1)]


def swirl(x, y, k, light, dark, s=1):
    """A carved cloud: three curls on a flat foot."""
    out = path("M-70 22Q-86 -2 -58 -10Q-58 -36 -28 -34Q-10 -58 18 -42Q46 -48 50 -20Q80 -20 74 6Q86 22 66 24Z", light, stroke=dark, stroke_width=3)
    out += line("M-46 6Q-56 -8 -42 -14Q-28 -16 -28 -4Q-30 6 -38 0M0 -6Q-14 -26 8 -32Q28 -32 26 -14Q20 -2 10 -10M44 10Q34 -4 48 -10Q62 -10 60 4Q54 10 50 4M-20 14H28", dark, 2.6)
    return group(out, x, y, 0, f"{k * s} {k}")


def coil_storm_drummer():
    """The Thunder Seat: the storm has a rhythm section."""
    defs = (grad("sky", [(0, "#0c1440", 1), (0.6, "#2c4494", 1), (1, "#6a94d8", 1)]) + glow("flash", "#a8d8ff", 1.0) + ball("skin", "#fffaf0", "#f4e4c4", "#c8a878", 0.5, 0.4) + grad("red", [(0, "#7a1420", 1), (0.5, "#e0402c", 1), (1, "#6a1020", 1)], 0, 0, 1, 0) + grad("gold", GOLD) + grad("wood", [(0, "#a8643c", 1), (1, "#4a2418", 1)]))
    r = random.Random(40)
    body = "".join(line(f"M{x:.0f} {y:.0f}l-7 24", "#a8c8ff", 1.2, opacity=0.4) for x, y in [(r.uniform(0, 650), r.uniform(-10, 190)) for _ in range(90)]) + circle(320, 90, 230, "url(#flash)", opacity=0.55)
    body += "".join(swirl(x, y, k, "#4a5ca8", "#1c2860", s) for x, y, k, s in [(70, 26, .9, 1), (570, 26, .9, -1), (196, 10, .7, -1), (446, 10, .7, 1)])
    body += bolt([(120, 40), (104, 78), (126, 84), (96, 140)], 2.6) + bolt([(522, 40), (540, 80), (518, 88), (548, 144)], 2.6) + bolt([(208, 20), (196, 52), (212, 58), (194, 96)], 1.8) + bolt([(440, 20), (450, 50), (436, 58), (452, 98)], 1.8)
    def mark(k):  # three commas chasing each other
        return group(around(3, path("M0 -4Q14 -8 13 -22Q10 -36 -4 -34Q-18 -30 -14 -18Q-8 -12 2 -16Q4 -8 0 -4Z", "#1c4ac8")), k=k)
    def small(x, y, s, t):
        return group(circle(0, 0, s * 1.22, "url(#red)", stroke="#4a0c18", stroke_width=1.5) + "".join(circle(math.cos(a) * s * 1.1, math.sin(a) * s * 1.1, s * .07, "#ffe08a") for a in [math.tau * i / 14 for i in range(14)]) + circle(0, 0, s, "url(#skin)") + mark(s / 46), x, y, t)
    # Drums on a wheel, and the big one in its stand.
    body += path("M196 150A126 126 0 0 1 444 150", "none", stroke="url(#gold)", stroke_width=6) + "".join(small(320 + math.cos(a) * 126, 126 + math.sin(a) * 108, 18, math.degrees(a) + 90) for a in [math.pi * (1.02 + i * .16) for i in range(7)])
    body += path("M244 196L262 150H378L396 196H372L362 172H278L268 196Z", "url(#wood)", stroke="#2a120c", stroke_width=2)
    body += circle(320, 112, 65, "url(#red)", stroke="#4a0c18", stroke_width=2) + "".join(circle(320 + math.cos(a) * 60, 112 + math.sin(a) * 60, 3, "#ffe08a") for a in [math.tau * i / 28 for i in range(28)]) + circle(320, 112, 54, "url(#skin)", stroke="#a8804c", stroke_width=1.5) + group(mark(1.05), 320, 112)
    body += "".join(path(curve([(320 + s * d, 112 - d * .55), (320 + s * (d + 9), 112), (320 + s * d, 112 + d * .55)]), stroke="#e8f4ff", stroke_width=3, stroke_linecap="round", opacity=o) for s in (-1, 1) for d, o in [(74, .9), (88, .6), (102, .35)])
    body += group(box(-5, -44, 10, 66, "url(#wood)", 5) + box(-6, 6, 12, 5, "url(#gold)", 1), 272, 66, 128) + group(box(-5, -44, 10, 66, "url(#wood)", 5) + box(-6, 6, 12, 5, "url(#gold)", 1), 392, 44, 218)
    body += spark(300, 92, 18, "#ffffff") + spark(352, 80, 14, "#ffffff")
    body += "".join(swirl(x, y, k, c, "#2a4488", s) for x, y, k, s, c in [(30, 178, 1.2, 1, "#c8dcff"), (170, 188, 1.1, -1, "#e4eeff"), (320, 200, .9, 1, "#ffffff"), (470, 188, 1.1, 1, "#e4eeff"), (612, 178, 1.2, -1, "#c8dcff")])
    save("coil_storm_drummer", defs, body)


def ion_plasma_peacock():
    """The Full Display: this is the modest version."""
    defs = (grad("sky", [(0, "#160a3c", 1), (0.6, "#4a1c8a", 1), (1, "#c84ab0", 1)]) + glow("halo", "#e8a0ff", 0.9) + ball("eye", "#ffffff", "#7af0ff", "#2a5ae0", 0.5, 0.4) + grad("plume", [(0, "#4af0d8", 1), (0.5, "#2a8ad8", 1), (1, "#5a2ab8", 1)]) + grad("body", [(0, "#4ad8ff", 1), (0.5, "#3a4ae0", 1), (1, "#7a2ac0", 1)]) + grad("gold", GOLD) + grad("stone", [(0, "#e8d8ff", 1), (1, "#7a5ab0", 1)]))
    body = stars(48, 80, "#f4e0ff") + circle(320, 130, 260, "url(#halo)")
    def plume(a, long, s, op=1.0):
        out = path(f"M-2 0Q{-s * .5:.0f} {-long * .6:.0f} 0 {-long}Q{s * .5:.0f} {-long * .6:.0f} 2 0Z", "url(#plume)") + "".join(line(f"M0 {-long * t:.0f}L{q * s * .7 * t:.1f} {-long * (t + .07):.0f}", "#7af0e0", 1.2, opacity=0.8) for t in (.35, .45, .55, .65, .75) for q in (-1, 1))
        out += group(path("M0 -20Q16 -12 14 4Q8 16 0 18Q-8 16 -14 4Q-16 -12 0 -20Z", "#2ac8a8") + oval(0, 1, 9.500, 11, "#ffd84a") + oval(0, 2, 7, 8.500, "url(#eye)") + path("M0 -3Q6 -3 5 3Q3 8 0 9Q-3 8 -5 3Q-6 -3 0 -3Z", "#1c0c5c"), 0, -long, 0, s / 22)
        return group(out, 320, 164, a, opacity=op)
    body += "".join(plume(a, 186, 24, .75) for a in range(-81, 82, 18)) + "".join(plume(a, 152, 24) for a in range(-90, 91, 15)) + "".join(plume(a, 112, 21) for a in range(-82, 84, 18)) + "".join(plume(a, 76, 17) for a in range(-75, 76, 25))
    # Balustrade below, lamps at the ends, the owner of it all in front.
    body += box(0, 172, 640, 9, "url(#stone)") + box(0, 196, 640, 10, "url(#stone)") + "".join(path(f"M{x - 5} 181H{x + 5}Q{x + 9} 189 {x + 4} 197H{x - 4}Q{x - 9} 189 {x - 5} 181Z", "url(#stone)") for x in range(8, 640, 24))
    b = path("M-24 6Q-30 -26 -10 -40Q-14 -70 -4 -84Q6 -94 16 -84Q22 -74 14 -64Q8 -50 14 -38Q32 -20 24 6Q14 24 0 24Q-14 24 -24 6Z", "url(#body)", stroke="#1c0c5c", stroke_width=1.4) + "".join(path(f"M{x - 6} {y}q6 7 12 0", "none", stroke="#8af0ff", stroke_width=1.4, opacity=0.8) for x, y in [(-8, -20), (6, -20), (-14, -8), (0, -8), (14, -8), (-8, 4), (7, 4), (0, -32)])
    b += path("M13 -84L30 -79L14 -74Z", "url(#gold)") + oval(6, -81, 5, 4, "#ffffff") + circle(7, -81, 2.3, "#12082c") + "".join(line(f"M4 -90L{a} -108", "#4af0d8", 1.5) + circle(a, -110, 3.4, "#ffd84a") for a in (-10, -3, 4, 11, 18)) + line("M-7 24V36M8 24V36", "#e0a83c", 3)
    body += group(b, 318, 138, 0, 1.0)
    save("ion_plasma_peacock", defs, body + dots(5, 50, ["#ffffff", "#8af0ff"], (60, 0, 580, 170), (0.8, 1.3, 1.9)))


def redshift_neon_ronin():
    """Rain District: no master, no umbrella."""
    defs = (grad("sky", [(0, "#0c0820", 1), (0.6, "#2c1048", 1), (1, "#7a1c6c", 1)]) + glow("pink", "#ff4aa0", 0.9) + glow("teal", "#4af0e0", 0.8) + grad("street", [(0, "#2a1244", 1), (1, "#0a0618", 1)]) + grad("blade", [(0, "#ffffff", 1), (1, "#ff6ab0", 1)]) + grad("hat", [(0, "#4a3a5c", 1), (1, "#140c20", 1)]))
    r = random.Random(77)
    body = circle(320, 80, 230, "url(#pink)", opacity=0.55) + circle(320, 70, 54, "#ff5aa8", opacity=0.9) + "".join(box(260, y, 120, h, "#3a1250") for y, h in [(74, 3), (84, 4), (95, 5), (107, 7)])
    # Two rows of towers close in on the street.
    for s in (-1, 1):
        for x, w, h, c in [(300, 90, 190, "#120a26"), (226, 74, 150, "#1a0e34"), (166, 58, 176, "#221242"), (116, 46, 120, "#2c1850")]:
            left = 320 + s * x - w / 2
            body += box(left, 170 - h, w, h, c) + "".join(box(left + 7 + i * 11, 180 - h + j * 13, 6, 5, r.choice(["#4af0e0", "#ff8ac8", "#ffd87a"]), opacity=0.7) for i in range(int((w - 10) // 11)) for j in range(int((h - 24) // 13)) if r.random() < .28)
    def sign(x, y, w, h, c, g, art):
        return circle(x, y + h / 2, h, f"url(#{g})", opacity=0.7) + box(x - w / 2, y, w, h, "#0c0618", 3, stroke=c, stroke_width=2.6) + group(art, x, y + h / 2)
    p, t = "#ff5aa8", "#4af0e0"
    body += sign(112, 30, 30, 84, p, "pink", line("M0 -31L8 -21L0 -11L-8 -21ZM-8 -1H8M-8 6H8M-8 13H8M-8 31Q-8 20 0 20Q8 20 8 31Z", "#ffd0e8", 2.6)) + sign(196, 60, 24, 58, t, "teal", line("M-6 -18L0 -12L6 -18M-6 -7L0 -1L6 -7M-6 4L0 10L6 4M-6 15L0 21L6 15", "#d8fffa", 2.4)) + sign(528, 26, 30, 88, t, "teal", line("M-9 -26q4.500 -7 9 0t9 0M-9 -14q4.500 -7 9 0t9 0", "#d8fffa", 2.6) + group(line(star(5, 10, 4.200), "#d8fffa", 2.2), 0, 4) + circle(0, 27, 6, "none", stroke="#d8fffa", stroke_width=2.6)) + sign(446, 58, 24, 60, p, "pink", line("M3 -20L-6 2H5L-3 20", "#ffd0e8", 3))
    body += sign(46, 72, 44, 28, t, "teal", line("M-12 2H12Q10 10 0 10Q-10 10 -12 2M-5 -3Q-8 -7 -4 -9M4 -3Q1 -7 5 -9", "#d8fffa", 2.2)) + sign(596, 72, 44, 28, p, "pink", line("M-13 0Q0 -12 10 0Q0 10 -13 0M10 0L16 -6V6Z", "#ffd0e8", 2.2))
    body += line("M0 26Q160 60 320 40Q480 60 640 26M0 40Q180 74 320 52", "#0a0618", 1.6) + "".join(circle(x, y + 7, 13, "url(#pink)") + oval(x, y + 7, 6, 7.500, "#ff5aa8") + box(x - 3, y - 1, 6, 2.500, "#0a0618") for x, y in [(90, 43), (150, 49), (490, 49), (550, 43)])
    # Wet street, long reflections.
    body += box(0, 168, 640, 40, "url(#street)") + "".join(box(x, 170 + r.uniform(0, 5), w, r.uniform(14, 30), c, 2, opacity=0.4) for x, w, c in [(100, 24, p), (186, 18, t), (516, 24, t), (438, 18, p), (30, 30, t), (580, 30, p), (300, 40, p)]) + "".join(oval(x, y, w, 2, "#ffd0f0", opacity=0.4) for x, y, w in [(200, 182, 30), (440, 188, 36), (320, 176, 40), (90, 190, 24), (560, 180, 26)])
    # What the rain found: a straw hat on a sheathed blade, driven into the road.
    body += circle(320, 120, 110, "url(#pink)", opacity=0.6) + path("M317 60H324L323 188H319Z", "url(#blade)") + line("M320.500 62V186", "#ff2a8a", 1) + oval(320.5, 61, 13, 4, "#e0a83c") + box(316.500, 14, 8, 46, "#1c1030", 2) + "".join(path(f"M316.5 {y}l4 3l4 -3l-4 -3z", p) for y in (22, 31, 40, 49)) + box(315.500, 10, 10, 5, "#e0a83c", 2)
    body += group(path("M-62 16Q-30 -4 0 -26Q30 -4 62 16Q0 32 -62 16Z", "url(#hat)", stroke=p, stroke_width=2.4) + "".join(line(f"M0 -26L{a} {19 - abs(a) * .06:.0f}", "#6a4a80", 1.2) for a in (-44, -28, -12, 12, 28, 44)) + path("M-62 16Q0 32 62 16", "none", stroke=t, stroke_width=2) + line("M-26 22Q-30 40 -44 48M26 22Q34 40 30 52", p, 2.4), 334, 74, 11, 1.0)
    body += path("M320 96Q370 92 410 108Q440 118 470 104Q446 132 408 124Q360 110 324 108Z", p, opacity=0.95)
    body += "".join(line(f"M{x:.0f} {y:.0f}l-5 {h:.0f}", "#c8d8ff", 1.1, opacity=0.5) for x, y, h in [(r.uniform(0, 650), r.uniform(-10, 180), r.uniform(12, 26)) for _ in range(120)]) + "".join(oval(x, y, 7, 2, "none", stroke="#ffd0f0", stroke_width=1, opacity=0.6) for x, y in [(130, 186), (250, 190), (380, 192), (490, 180), (60, 178), (600, 192)])
    save("redshift_neon_ronin", defs, body)


def maple(k, color, vein="#7a1420"):
    pts = [(0, -20), (4, -11), (11, -15), (10, -6), (20, -6), (13, 1), (16, 8), (7, 6), (2, 9), (0, 9)]
    d = "M" + "L".join(f"{x} {y}" for x, y in pts + [(-x, y) for x, y in reversed(pts[1:-1])]) + "Z"
    return group(path(d, color) + line("M0 16V-12M0 4L9 -3M0 4L-9 -3", vein, 1), k=k)


def shear_samurai():
    """The Red Leaves: drawn once. Look at the leaf."""
    defs = (grad("sky", [(0, "#3a0c1c", 1), (0.55, "#b83a2c", 1), (1, "#ffb870", 1)]) + glow("halo", "#ffe8b0", 1.0) + ball("sun", "#fffdf0", "#ffecc0", "#ffb860", 0.5, 0.5) + grad("steel", [(0, "#ffffff", 1), (0.5, "#c8d0e0", 1), (1, "#7a84a0", 1)]) + grad("gold", GOLD) + grad("wood", [(0, "#8a3a28", 1), (1, "#34101a", 1)]))
    r = random.Random(50)
    body = circle(320, 88, 220, "url(#halo)") + circle(320, 86, 74, "url(#sun)")
    body += peak(120, 158, 180, 84, "#a03430", "#8a2830", "#ffd8b8", .3) + ridge(24, 150, 7, "#7a2028", 40) + land([(80, 172), (220, 166), (420, 166), (560, 172)], "#4a1420")
    # A gate on the left hill, small and far.
    body += group(line("M-22 40V-14M22 40V-14", "#d8402c", 5) + path("M-38 -22Q0 -14 38 -22L35 -14Q0 -7 -35 -14Z", "#1c0c14") + box(-28, -4, 56, 5, "#d8402c"), 142, 128, 0, .95) + group(line("M-22 40V-14M22 40V-14", "#d8402c", 5) + path("M-38 -22Q0 -14 38 -22L35 -14Q0 -7 -35 -14Z", "#1c0c14") + box(-28, -4, 56, 5, "#d8402c"), 500, 134, 0, .7)
    # The branch, red to the tips.
    body += line("M660 -10Q590 26 520 24Q450 22 404 6M560 24Q540 50 500 60M600 14Q610 50 590 80M-20 -8Q40 24 104 20Q160 16 200 2M60 18Q70 46 50 74", "#1c0a10", 8) + line("M500 60L476 62M590 80L574 96M50 74L64 92", "#1c0a10", 4)
    for area, n in [((440, 0, 650, 34), 44), ((474, 40, 540, 78), 14), ((560, 50, 630, 104), 16), ((-10, 0, 196, 34), 40), ((30, 40, 90, 104), 16)]:
        body += "".join(group(maple(r.uniform(.7, 1.15), r.choice(["#e8402c", "#ff7a3a", "#c8202c", "#ffa84a"])), r.uniform(area[0], area[2]), r.uniform(area[1], area[3]), r.uniform(0, 360)) for _ in range(n))
    # The blade on its stand, still ringing.
    body += path("M238 196L250 168H390L402 196Z", "url(#wood)") + "".join(path(f"M{x - 5} 170V142Q{x - 14} 138 {x - 12} 128L{x - 4} 134H{x + 4}L{x + 12} 128Q{x + 14} 138 {x + 5} 142V170Z", "url(#wood)") for x in (268, 372)) + box(232, 192, 176, 10, "#34101a", 2)
    body += path("M196 134Q330 146 446 104Q440 118 420 124Q330 152 196 143Z", "url(#steel)", stroke="#5a6480", stroke_width=1) + path("M206 139Q330 148 432 112", "none", stroke="#ffffff", stroke_width=1.6) + group(box(-62, -5.5, 62, 11, "#1c1020", 3) + "".join(path(f"M{x} -5.500l6 5.5l-6 5.5l-6 -5.5z", "#f4e8d0") for x in range(-54, -4, 12)) + oval(1, 0, 4, 13, "url(#gold)") + box(-66, -6, 6, 12, "url(#gold)", 2), 196, 138.500, 3)
    # One leaf came down on it. Two went on.
    cut = [(0, -20), (4, -11), (11, -15), (10, -6), (20, -6), (13, 1), (16, 8), (7, 6), (2, 9), (0, 9)]
    half = path("M" + "L".join(f"{x} {y}" for x, y in cut) + "Z", "#ff5a3a") + line("M1 6L9 -3", "#7a1420", 1)
    body += line("M320 6V120", "#fff8e0", 1.8, opacity=0.8) + group(half, 330, 58, 16, 1.7) + group(half, 310, 60, -16, "-1.7 1.7") + spark(320, 128, 15)
    body += "".join(group(maple(r.uniform(.5, .9), r.choice(["#ff7a3a", "#e8402c", "#ffb85a"])), x, y, r.uniform(0, 360)) for x, y in [(236, 60), (412, 72), (260, 104), (396, 40), (214, 176), (430, 182), (172, 96), (470, 112), (286, 186), (356, 184), (60, 184), (580, 186), (110, 178)])
    save("shear_samurai", defs, body)


def payload_longbow():
    """Two Hundred Paces: she called the button."""
    defs = (grad("sky", [(0, "#1c2c44", 1), (0.6, "#5a7a84", 1), (1, "#c8c890", 1)]) + grad("straw", [(0, "#ffe8a0", 1), (1, "#b8843c", 1)]) + glow("torch", "#ffb84a", 1.0) + grad("grass", [(0, "#5a7a3c", 1), (1, "#1c2c1c", 1)]) + ball("moon", "#ffffff", "#f0f0e0", "#b0b8b0") + grad("shaft", [(0, "#e8c890", 1), (1, "#8a5a30", 1)]))
    body = stars(31, 50) + moon(500, 34, 20, "#b8c0b8")
    body += path("M0 130L40 112L90 122L150 104L230 126H420L500 108L560 120L640 106V210H0Z", "#2c4448")
    # The castle she shot from, a very long way back.
    body += path("M96 116V86H100V80H106V86H110V80H116V86H120V62L130 48L140 62V86H146V80H152V86H158V116Z", "#1c2c34") + box(127, 66, 5, 8, "#ffc860", 1) + line("M130 48V36", "#1c2c34", 2) + path("M130 36l14 4l-14 4z", "#c83a2c")
    body += land([(80, 142), (220, 132), (420, 132), (560, 142)], "url(#grass)") + "".join(line(f"M{x} {y}h{w}", "#8aa05a", 1.6, opacity=0.5) for x, y, w in [(60, 154, 40), (150, 146, 30), (460, 148, 40), (540, 158, 50), (200, 174, 40), (420, 180, 40)])
    # Pace flags shrink toward the castle.
    body += "".join(line(f"M{x} {y}v{-h}", "#e8dcc0", h * .06) + path(f"M{x} {y - h}l{h * .55:.0f} {h * .16:.0f}l{-h * .55:.0f} {h * .16:.0f}z", c) for x, y, h, c in [(160, 134, 13, "#c83a2c"), (176, 140, 19, "#f4e8d0"), (194, 150, 28, "#c83a2c"), (214, 166, 42, "#f4e8d0")])
    # The butt, the button, and the arrows that marked the way in.
    body += line("M276 196L296 120M400 196L380 120M338 190V120", "#4a2c1c", 8) + oval(338, 194, 90, 7, "#101c14", opacity=0.6)
    body += circle(338, 96, 80, "url(#straw)", stroke="#7a5024", stroke_width=2) + "".join(circle(338, 96, d, "none", stroke="#a8783c", stroke_width=1.6, opacity=0.7) for d in (76, 71)) + "".join(circle(338, 96, d, c) for d, c in [(65, "#f8f4e8"), (52, "#2c3440"), (39, "#3a7ac8"), (26, "#e0402c"), (13, "#ffd84a")])
    body += circle(338, 96, 5, "#8a5a30", stroke="#3a2010", stroke_width=1) + "".join(circle(338 + a, 96 + b, .9, "#3a2010") for a, b in [(-1.6, -1.6), (1.6, -1.6), (-1.6, 1.6), (1.6, 1.6)])
    def arrow(x, y, t, k=1.0, split=False):
        out = path("M0 0L-14 -2.200H-96V2.2H-14Z", "url(#shaft)") + (path("M-96 -2.2L-76 -1L-100 -12ZM-96 2.2L-76 1L-100 12Z", "#e8c890") if split else "")
        out += path("M-74 -2L-86 -12H-104L-94 -2Z M-74 2L-86 12H-104L-94 2Z", "#d8342c") + line("M-80 0H-100", "#f4e8d0", 1.6)
        return group(out, x, y, t, k)
    body += arrow(337, 95, 14, 1.15) + arrow(376, 58, 22, .8) + arrow(300, 132, 6, .8)
    body += line("M14 14Q120 22 222 66", "#ffffff", 2, opacity=0.6) + line("M30 30Q120 34 214 74", "#ffffff", 1.2, opacity=0.4) + line("M350 82L362 70M354 94L370 92M346 108L354 122", "#fff6c0", 2.6)
    for x, h in [(468, 60), (600, 80), (40, 76)]:
        body += circle(x, 186 - h, 52, "url(#torch)") + line(f"M{x} 200V{190 - h}", "#3a2418", 5) + box(x - 6, 184 - h, 12, 10, "#5a3a24", 2) + flame(x, 184 - h, 1.0)
    body += "".join(path(f"M{x} 204q{a} -14 {a * 2} -20q-2 10 {a} 20z", "#1c2c1c") for x, a in [(20, 3), (64, -3), (110, 4), (180, -3), (250, 3), (430, -4), (510, 3), (560, -3), (624, 3)])
    save("payload_longbow", defs, body)


def ansible_twin_oracles():
    """Two Bowls: what one hears, the other says."""
    defs = (grad("sky", [(0, "#1c0c3c", 1), (0.6, "#5a2c8a", 1), (1, "#b87ac0", 1)]) + glow("spark", "#8affea", 1.0) + ball("maskA", "#ffffff", "#f4ecdc", "#b8a088", 0.4, 0.3) + ball("maskB", "#fff0c0", "#e8b84c", "#8a5a1c", 0.4, 0.3) + ball("bowl", "#f0b080", "#a8643c", "#3a1c1c", 0.4, 0.1) + grad("stone", [(0, "#d8c8e8", 1), (1, "#5a4880", 1)]) + grad("smoke", [(0, "#d8c0ff", 0), (1, "#d8c0ff", 0.6)]))
    body = stars(70, 70, "#f0e0ff") + "".join(column(x, 172, 190, 26, "url(#stone)", "#4a3870") for x in (40, 120, 520, 600)) + circle(320, 80, 230, "url(#spark)", opacity=0.3) + rays(320, 26, 14, 300, "#d8fff4", .12, .5)
    body += land([(80, 178), (320, 172), (560, 178)], "#2c1850")
    # The masks: one has its eyes open, one has its mouth open.
    def face(fill, seer):
        out = around(13, path("M-6 -44L0 -60L6 -44Z", fill), 0) if seer else around(13, path("M-6 -43Q0 -54 6 -43Z", fill), 14)
        out += path("M-34 -20Q-32 -46 0 -46Q32 -46 34 -20Q34 16 16 34Q8 42 0 42Q-8 42 -16 34Q-34 16 -34 -20Z", fill, stroke="#4a2c4c", stroke_width=1.6)
        out += line("M-3 -16Q-6 4 -7 10Q0 15 7 10", "#7a5a5c", 2)
        if seer:
            out += both(path("M6 -14Q16 -24 28 -14Q16 -4 6 -14Z", "#fff") + circle(17, -14, 5, "#2ac0b0") + circle(17, -14, 2.2, "#101020") + path("M6 -24Q17 -34 29 -25", "none", stroke="#7a5a5c", stroke_width=2.6)) + line("M-9 25H9", "#7a5a5c", 3) + path("M0 -42l4 6l-4 6l-4 -6z", "#2ac0b0")
        else:
            out += both(path("M6 -14Q17 -6 28 -14", "none", stroke="#5a3418", stroke_width=3) + line("M10 -10V-5M17 -8V-3M24 -10V-5", "#5a3418", 1.6)) + oval(0, 26, 9, 7.500, "#3a1420") + path("M0 -42l4 6l-4 6l-4 -6z", "#a83ac0")
        return out
    body += group(face("url(#maskA)", True), 216, 66, -8, 1.05) + group(face("url(#maskB)", False), 424, 66, 8, 1.05)
    # Light jumps from her bowl to the other one, then out as sound.
    def dish(x):
        return circle(x, 132, 66, "url(#spark)") + path(f"M{x - 44} 132Q{x - 40} 164 {x - 12} 168H{x + 12}Q{x + 40} 164 {x + 44} 132Z", "url(#bowl)") + oval(x, 132, 44, 9, "#5a2c24") + oval(x, 132.500, 38, 6.500, "#c8fff4") + line(f"M{x - 38} 146Q{x} 158 {x + 38} 146", "#ffd87a", 2) + path(f"M{x - 16} 168H{x + 16}L{x + 24} 192H{x - 24}Z", "url(#stone)") + box(x - 30, 190, 60, 8, "url(#stone)", 2)
    body += dish(240) + dish(400)
    arc = "M240 128Q256 26 320 24Q384 26 400 128"
    body += line(arc, "#4af0d8", 15, opacity=0.25) + line(arc, "#8affea", 7, opacity=0.6) + line(arc, "#ffffff", 2.8)
    body += "".join(circle(x, y, s * 3, "url(#spark)") + spark(x, y, s) for x, y, s in [(320, 24, 15), (262, 62, 9), (378, 62, 9), (244, 104, 8), (396, 104, 8)])
    body += "".join(line(f"M{438 + d} {88 - d * .32:.0f}Q{446 + d * 1.1:.0f} {96} {438 + d} {104 + d * .32:.0f}", "#ffe8a8", 3, opacity=o) for d, o in [(38, .9), (52, .6), (66, .35)])
    body += "".join(line(f"M{x} 172q-10 -12 0 -24q10 -12 0 -24", "url(#smoke)", 5) for x in (300, 340))
    save("ansible_twin_oracles", defs, body + dots(3, 50, ["#c8fff4"], (200, 10, 440, 180), (0.8, 1.3, 1.9)))


def equinox_day_and_night():
    """The Even Hour: twelve of one, twelve of the other."""
    def halo(name, color, strong):  # a glow round the face that stops at the middle line
        return glow(name, color, strong).replace(f'id="{name}"', f'id="{name}" gradientUnits="userSpaceOnUse" cx="320" cy="94" r="190"')
    defs = (grad("sky", [(0, "#4ab0f0", 1), (0.65, "#bfe8ff", 1), (1, "#fff0b8", 1)]) + grad("night", [(0, "#0c0c3c", 1), (0.65, "#2c2c84", 1), (1, "#7a5ab8", 1)]) + glow("moon", "#c8d8ff", 0.9) + halo("day", "#fff0a0", 1.0) + halo("late", "#c8d8ff", 0.6) + grad("gold", [(0, "#fff6b8", 1), (0.6, "#ffc83a", 1), (1, "#e8861c", 1)]) + grad("silver", [(0, "#ffffff", 1), (0.6, "#c8d4f4", 1), (1, "#6a7ac0", 1)]) + grad("field", [(0, "#a8d850", 1), (1, "#4a8a2c", 1)]) + grad("dark", [(0, "#2c4a80", 1), (1, "#0c1438", 1)]))
    r = random.Random(12)
    half = "M320 -2H650V210H320Z"
    body = path(half, "url(#night)") + "".join(circle(r.uniform(330, 640), r.uniform(0, 140), r.choice([.8, 1.2, 1.8]), "#fff", opacity=round(r.uniform(.4, 1), 2)) for _ in range(80)) + "".join(cloud(x, y, k, "#ffffff", .9) for x, y, k in [(80, 40, .8), (190, 26, .55), (150, 84, .5)]) + "".join(cloud(x, y, k, "#5a5ab0", .6) for x, y, k in [(560, 44, .8), (460, 26, .5), (500, 88, .5)])
    # The same hill, the same tree, the same house, twice.
    body += path("M-10 210V150Q80 130 180 146Q260 156 320 144V210Z", "url(#field)") + path("M650 210V150Q560 130 460 146Q380 156 320 144V210Z", "url(#dark)")
    def tree(c, fruit):
        return box(-4, -26, 8, 30, "#7a4a2c" if fruit else "#1a1c3c") + "".join(circle(a, b, s, c) for a, b, s in [(-14, -36, 15), (12, -38, 16), (0, -52, 16)]) + ("".join(circle(a, b, 2.8, "#ff5a3a") for a, b in [(-16, -36), (6, -48), (14, -34), (-4, -58)]) if fruit else "".join(circle(a, b, 1.8, "#ffffa0") for a, b in [(-18, -30), (8, -46), (18, -40), (-6, -60)]))
    def house(wall, roof, lit):
        return box(-20, -22, 40, 24, wall) + path("M-26 -22L0 -42L26 -22Z", roof) + box(-5, -12, 10, 14, roof) + "".join(box(x, -17, 7, 7, lit) for x in (-16, 9))
    body += group(tree("#4aa03c", True), 74, 146) + group(tree("#24346c", False), 566, 146) + group(house("#fff4e0", "#e8603c", "#8ac8e8"), 160, 146) + group(house("#4a4c8c", "#1c1c4c", "#ffe08a"), 480, 146)
    body += "".join(circle(x, y, 2.6, c) for x, y, c in [(30, 172, "#fff"), (100, 178, "#ffd84a"), (140, 170, "#fff"), (210, 180, "#ff8ac0"), (250, 168, "#ffd84a"), (60, 190, "#ff8ac0"), (180, 194, "#fff")]) + "".join(circle(x, y, 5, "url(#moon)") + circle(x, y, 1.6, "#ffffa0") for x, y in [(400, 172), (440, 184), (520, 176), (600, 184), (560, 170), (380, 190)])
    # One face, shared.
    body += box(120, 0, 200, 200, "url(#day)") + box(320, 0, 200, 200, "url(#late)")
    body += "".join(group(path("M-9 -68Q-3 -84 0 -102Q3 -84 9 -68Z" if i % 2 else "M-7 -68L0 -88L7 -68Z", "url(#gold)", stroke="#c8781c", stroke_width=0.8), 320, 94, -(i * 180 / 11 + 8)) for i in range(11)) + "".join(group(spark(0, -86 if i % 2 else -80, 9 if i % 2 else 6), 320, 94, i * 180 / 9 + 10) for i in range(9))
    body += path("M320 28A66 66 0 0 0 320 160Z", "url(#gold)", stroke="#c8781c", stroke_width=1.6) + path("M320 28A66 66 0 0 1 320 160Z", "url(#silver)", stroke="#5a6ab0", stroke_width=1.6)
    body += "".join(circle(x, y, s, "#8a9ad4", opacity=0.45) for x, y, s in [(364, 66, 8), (372, 112, 6), (338, 48, 5), (344, 142, 7)])
    body += path("M280 86Q292 72 306 84Q293 94 280 86Z", "#ffffff") + circle(294, 84, 5.400, "#8a3c0c") + circle(296, 82, 1.7, "#fff") + line("M278 74Q292 64 308 72", "#b8641c", 3) + line("M334 86Q347 95 360 86M338 90L335 96M347 92V98M356 90L359 96", "#4a5aa0", 2.6) + line("M334 74Q348 68 362 76", "#5a6ab0", 2.4)
    body += path("M320 72Q310 98 308 104Q313 111 320 110Z", "#e08a1c") + path("M320 72Q330 98 332 104Q327 111 320 110Z", "#7a8ad0") + path("M292 122Q306 138 320 137V128Q304 128 292 122Z", "#b0401c") + line("M320 131Q334 134 344 127", "#4a5aa0", 3) + oval(284, 108, 8, 5, "#ff8a4a", opacity=0.6) + line("M320 28V160", "#ffffff", 2)
    body += "".join(line(f"M{x} {y}h{s}l{-s} {s * 1.2:.0f}h{s}", "#c8d4ff", 2.2, opacity=0.9) for x, y, s in [(398, 66, 9), (414, 46, 12), (434, 22, 15)]) + "".join(bird(*b) for b in [(236, 60, .4, "#3a6a9c", -6), (222, 48, .32, "#3a6a9c", 6)])
    save("equinox_day_and_night", defs, body)


def lodestar_aurora():
    """The Northern Night: worth staying up for."""
    defs = (grad("sky", [(0, "#060a28", 1), (0.6, "#142058", 1), (1, "#3a4a94", 1)]) + grad("violet", [(0, "#c86aff", 0), (0.55, "#c88aff", 0.75), (1, "#7ae8ff", 0)]) + grad("blue", [(0, "#4a7aff", 0), (0.6, "#6ac8ff", 0.75), (1, "#a8ffff", 0)]) + grad("pink", [(0, "#ff7ae0", 0), (0.6, "#ff9ae8", 0.6), (1, "#a88aff", 0)]) + glow("star", "#ffffff", 1.0) + glow("lamp", "#ffc870", 1.0) + grad("snow", [(0, "#e4e8ff", 1), (1, "#7a8ad0", 1)]) + grad("lake", [(0, "#4a5ac0", 1), (1, "#141c50", 1)]))
    body = stars(82, 150)
    # Three curtains, each drawn as thin hanging strips.
    for name, base, amp, long, phase, w in [("blue", 96, 18, 96, 0.4, 7), ("violet", 104, 24, 110, 2.0, 7), ("pink", 74, 14, 70, 4.0, 7)]:
        for x in range(-10, 650, 5):
            y = base + math.sin(x / 74 + phase) * amp + math.sin(x / 31 + phase * 2) * amp * .35
            h = long * (.8 + .3 * math.sin(x / 19 + phase))
            body += box(x, y - h, w, h + 14, f"url(#{name})", opacity=0.36)
    body += circle(320, 40, 80, "url(#star)", opacity=0.8) + spark(320, 40, 34) + group(spark(0, 0, 15), 320, 40, 45) + circle(320, 40, 4, "#fff")
    body += peak(120, 156, 130, 64, "#4a5ca8", "#34448a", "#dce4ff") + peak(530, 156, 140, 72, "#4a5ca8", "#34448a", "#dce4ff") + peak(300, 156, 120, 40, "#5a6cb8", "#42529a", "#dce4ff")
    body += box(0, 148, 640, 40, "url(#lake)") + "".join(oval(x, y, w, 2, c, opacity=0.6) for x, y, w, c in [(320, 154, 30, "#ffffff"), (320, 162, 20, "#ffffff"), (180, 156, 60, "#c88aff"), (460, 158, 70, "#7ad8ff"), (260, 166, 40, "#7ad8ff"), (400, 168, 50, "#c88aff")])
    body += path("M-10 210V160Q70 150 160 168Q240 184 320 184Q400 184 480 168Q570 150 650 160V210Z", "url(#snow)")
    body += "".join(pine(x, y, h, "#101c48", "#c8d4ff") for x, y, h in [(26, 176, 92), (62, 170, 66), (96, 176, 78), (548, 172, 70), (584, 178, 88), (620, 174, 74)])
    # A tent lit from inside, and the one who stayed up: a dog, looking.
    body += circle(208, 164, 64, "url(#lamp)") + path("M172 188L208 134L244 188Z", "#ffb85a") + path("M208 134L244 188H232L206 140Z", "#c8743c") + path("M208 150L196 188H220Z", "#fff0b8") + line("M203 128L212 142M213 128L204 142", "#3a2c4c", 2.4)
    dog = path("M-16 0Q-20 -24 -4 -36L-6 -50L2 -44L12 -50L12 -40L22 -34L12 -28Q12 -14 14 0Z", "#1c2450") + path("M4 -28Q10 -14 9 0H0Q-2 -16 4 -28Z", "#c8d4ff") + path("M-14 -2Q-32 -2 -30 -18Q-26 -24 -22 -18Q-20 -10 -12 -10Z", "#1c2450") + circle(9, -40, 1.4, "#fff")
    body += group(dog, 392, 190, 0, .95) + "".join(oval(x, y, 3, 1.6, "#5a6ab8") for x, y in [(250, 192), (270, 195), (290, 193), (310, 196), (330, 193), (350, 195), (370, 192)])
    save("lodestar_aurora", defs, body)


def meridian_star_atlas():
    """The Night Page: every star on it has been visited twice."""
    defs = (grad("sky", [(0, "#080e34", 1), (0.6, "#1c2c74", 1), (1, "#4a4a9c", 1)]) + glow("page", "#ffe8a8", 0.9) + grad("left", [(0, "#f8ecc8", 1), (1, "#c8a870", 1)], 0, 0, 1, 0.3) + grad("right", [(0, "#c8a870", 1), (0.25, "#fff4d8", 1), (1, "#e8d0a0", 1)], 0, 0, 1, 0) + grad("gold", GOLD) + ball("globe", "#a8e8ff", "#2a7ac8", "#0c2a6c") + grad("desk", [(0, "#8a5430", 1), (1, "#3a2018", 1)]) + grad("cover", [(0, "#3a4cb8", 1), (1, "#141c5c", 1)]))
    body = stars(90, 100) + circle(320, 120, 260, "url(#page)", opacity=0.6)
    # Drawings that have come off the paper.
    def sky_map(pts, links, c="#ffe08a"):
        return "".join(line(f"M{pts[a][0]} {pts[a][1]}L{pts[b][0]} {pts[b][1]}", c, 1.4, opacity=0.75) for a, b in links) + "".join(spark(x, y, s, "#fff8d8") for x, y, s in pts)
    lion = [(60, 40, 7), (84, 26, 6), (110, 34, 9), (106, 58, 6), (140, 70, 7), (190, 64, 9), (204, 88, 6), (150, 96, 6), (118, 90, 5)]
    body += sky_map(lion, [(0, 1), (1, 2), (2, 3), (3, 0), (3, 4), (4, 5), (5, 6), (4, 7), (3, 8)])
    ship = [(440, 82, 7), (470, 98, 6), (530, 98, 6), (566, 78, 8), (500, 96, 5), (500, 30, 9), (462, 68, 6), (544, 62, 6)]
    body += sky_map(ship, [(0, 1), (1, 4), (4, 2), (2, 3), (4, 5), (5, 6), (5, 7), (6, 7)])
    crown = [(268, 44, 6), (280, 18, 7), (300, 36, 6), (320, 10, 11), (340, 36, 6), (360, 18, 7), (372, 44, 6)]
    body += sky_map(crown, [(0, 1), (1, 2), (2, 3), (3, 4), (4, 5), (5, 6), (6, 0)])
    # The atlas, open on the desk.
    body += box(0, 180, 640, 26, "url(#desk)") + line("M0 181H640", "#d89a60", 1.6)
    body += path("M178 176L206 108Q270 90 320 112Q370 90 434 108L462 176Q380 160 320 182Q260 160 178 176Z", "url(#cover)", stroke="#e0a83c", stroke_width=2) + path("M190 168L212 104Q272 84 320 108V174Q260 152 190 168Z", "url(#left)") + path("M450 168L428 104Q368 84 320 108V174Q380 152 450 168Z", "url(#right)") + path("M320 108Q360 84 404 84Q418 90 428 104Q368 86 320 108Z", "#ffffff", opacity=0.8)
    ink = "#8a5a2c"
    body += group(circle(0, 0, 24, "none", stroke=ink, stroke_width=1.4) + circle(0, 0, 15, "none", stroke=ink, stroke_width=1) + line("M-24 0H24M0 -24V24M-17 -17L17 17M17 -17L-17 17", ink, 0.8) + circle(0, 0, 4, "#e0a83c"), 264, 128, -4, "1.25 .85") + group(circle(0, 0, 25, "#1c2c74") + "".join(circle(a, b, c, "#ffe08a") for a, b, c in [(-10, -8, 1.8), (4, -14, 2.4), (12, 0, 1.6), (2, 8, 2.2), (-12, 9, 1.5)]) + line("M-10 -8L4 -14L12 0L2 8L-12 9", "#ffe08a", 1), 378, 128, 4, "1.25 .85")
    body += line("M206 156Q260 144 306 160M334 160Q380 144 434 156M212 162Q260 150 306 166M334 166Q380 150 430 162", ink, 1.1, opacity=0.6) + path("M316 108V190L320 184L324 190V108Z", "#c83a4c")
    body += "".join(line(f"M{a} 116L{b} {c}", "#ffe8a8", 1.2, opacity=0.5, stroke_dasharray="2 5") for a, b, c in [(264, 150, 100), (300, 300, 44), (340, 340, 44), (378, 500, 104)])
    # Brass globe on the left, dividers on the right.
    body += group(circle(0, 0, 26, "url(#globe)") + path("M-18 -10Q-10 -20 2 -16Q8 -8 -2 -2Q-14 0 -18 -10ZM4 4Q16 0 20 8Q14 20 6 16Z", "#6ac86a") + circle(0, 0, 32, "none", stroke="url(#gold)", stroke_width=4) + oval(0, 0, 32, 9, "none", stroke="#ffe08a", stroke_width=2) + circle(0, -35, 4, "url(#gold)") + path("M-5 32H5L8 46H18V52H-18V46H-8Z", "url(#gold)"), 104, 134, 12)
    body += group(path("M-3 0L-24 62L-20 63L3 4Z", "url(#gold)") + path("M3 0L22 62L18 63L-3 4Z", "url(#gold)") + circle(0, 0, 6, "url(#gold)") + box(-2, -15, 4, 10, "url(#gold)", 1) + path("M-13 32Q0 24 13 32", "none", stroke="#e0a83c", stroke_width=2.4), 528, 122, -10, 1.0)
    save("meridian_star_atlas", defs, body)


def roche_moon_goddess():
    """High Moon: the tides asked first."""
    defs = (grad("sky", [(0, "#0c1440", 1), (0.6, "#3a4a9c", 1), (1, "#a8b4ec", 1)]) + glow("halo", "#eef0ff", 1.0) + ball("moon", "#ffffff", "#eceefe", "#aab0e0") + ball("m2", "#e8f8ff", "#a0c8f0", "#4a6cb0") + ball("m3", "#fff0f8", "#e0b8e0", "#8a5aa0") + grad("wave", [(0, "#f0f4ff", 1), (0.3, "#8a9ce8", 1), (1, "#1c2874", 1)]) + grad("sea", [(0, "#5a6cc8", 1), (1, "#101a50", 1)]) + grad("silver", [(0, "#ffffff", 1), (0.5, "#c0c8ec", 1), (1, "#6a74b8", 1)], 0, 0, 1, 0))
    body = stars(55, 120) + circle(320, 78, 240, "url(#halo)")
    # The far half of the orbit, the moon, then the near half with her two.
    def ring(sweep, o):
        return group(path(f"M-190 0A190 40 0 0 {sweep} 190 0", "none", stroke="#dfe4ff", stroke_width=2, opacity=o) + path(f"M-132 0A132 26 0 0 {sweep} 132 0", "none", stroke="#dfe4ff", stroke_width=1.6, opacity=o), 320, 78, -10)
    body += ring(1, .45) + moon(320, 78, 66, "#b8bee8") + ring(0, .9)
    body += circle(494, 62, 34, "url(#halo)", opacity=0.6) + moon(494, 62, 17, "#6a94d0", "url(#m2)") + circle(204, 116, 26, "url(#halo)", opacity=0.6) + moon(204, 116, 12, "#a878b8", "url(#m3)")
    # The sea stands up on both sides to be nearer.
    body += box(0, 158, 640, 50, "url(#sea)")
    def surge(s):
        out = path("M-330 210V74Q-300 60 -270 74Q-240 92 -214 90Q-190 88 -186 72Q-166 94 -186 114Q-206 128 -170 146Q-130 162 -70 168V210Z", "url(#wave)") + path("M-330 210V112Q-290 104 -262 124Q-236 144 -206 142Q-180 140 -176 128Q-162 146 -176 158Q-140 172 -90 176V210Z", "#3a4cb0", opacity=0.8)
        out += line("M-322 72Q-300 58 -270 74Q-240 92 -214 90Q-190 88 -186 72Q-166 94 -186 114", "#ffffff", 4) + line("M-318 92Q-290 86 -262 100Q-236 114 -212 110M-318 130Q-290 124 -262 142Q-236 160 -200 158", "#dfe6ff", 1.8, opacity=0.7)
        return group(out + dots(4, 18, ["#ffffff"], (-300, 40, -150, 90), (1, 1.6, 2.4)), 320, 0, 0, f"{s} 1")
    body += surge(1) + surge(-1)
    # A path of light, and a harp on the one dry stone.
    body += "".join(oval(320, y, w, 2.4, "#ffffff", opacity=o) for y, w, o in [(162, 16, .9), (168, 28, .8), (175, 22, .7), (183, 46, .7), (192, 36, .6)])
    body += path("M262 196Q272 174 320 172Q368 174 378 196Z", "#2c3680") + oval(320, 177, 44, 6, "#5a68b8")
    harp = path("M-18 20Q-26 -34 -14 -60Q-6 -72 2 -60Q14 -44 34 -52Q46 -56 44 -42Q30 -28 14 -38Q0 -48 -6 -40Q-14 -20 -8 18Z", "url(#silver)", stroke="#4a549c", stroke_width=1.4) + path("M-18 20L40 -46L45 -42L-8 26Z", "url(#silver)", stroke="#4a549c", stroke_width=1.4) + "".join(line(f"M{-9 + i * 7} {-42 + (i * 3 if i < 4 else 12 - (i - 4) * 2)}V{8 - i * 8}", "#ffffff", 1.2) for i in range(6)) + box(-24, 20, 34, 7, "url(#silver)", 3) + group(crescent(7, "#ffffff", turn=20), -10, -72)
    body += group(harp, 312, 150, 0, .92) + "".join(line(d, "#c8d2ff", 1.8, opacity=0.6) for d in ["M200 184q12 -7 24 0t24 0", "M390 186q12 -7 24 0t24 0", "M150 196q12 -7 24 0t24 0", "M450 197q12 -7 24 0t24 0"])
    save("roche_moon_goddess", defs, body)


BANNERS = (coil_storm_drummer, ion_plasma_peacock, redshift_neon_ronin, shear_samurai, payload_longbow,
           ansible_twin_oracles, equinox_day_and_night, lodestar_aurora, meridian_star_atlas, roche_moon_goddess)
