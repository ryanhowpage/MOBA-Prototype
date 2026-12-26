"""Flagship banners: myths, forges and weather. The rules at the top of build.py and skins.py hold."""
import math
import random

from build import glow, grad, save, stars
from flag_tides import links
from flag_stars import runner
from scenery import *
from skins import ball, bolt, box, circle, cloud, group, line, oval, path, poly, ridge, spark, star

GOLD = [(0, "#fff0a8", 1), (0.5, "#e0a83c", 1), (1, "#8a5a1c", 1)]
STONE = [(0, "#d8d0c0", 1), (1, "#6a6468", 1)]


def crystal(x, y, h, w, turn, lit="#f0c8ff", mid="#b060e8", dark="#5a2a9a"):
    """One cut crystal standing on (x, y)."""
    return group(path(f"M{-w} 0L{-w} {-h * .72:.0f}L{-w * .2:.1f} {-h}L{w * .2:.1f} {-h * .66:.0f}V0Z", mid) + path(f"M{w * .2:.1f} 0V{-h * .66:.0f}L{-w * .2:.1f} {-h}L{w} {-h * .7:.0f}V0Z", dark) + path(f"M{-w} {-h * .72:.0f}L{-w * .2:.1f} {-h}L{w * .2:.1f} {-h * .66:.0f}L{-w * .3:.1f} {-h * .6:.0f}Z", lit), x, y, turn)


def breach_titan_unchained():
    """The Empty Cuffs: he took the mountain."""
    defs = (grad("sky", [(0, "#4a2a4a", 1), (0.6, "#c8604a", 1), (1, "#ffc880", 1)]) + grad("rock", [(0, "#a08a88", 1), (1, "#3a2a38", 1)]) + grad("bronze", [(0, "#ffd890", 1), (0.5, "#c8803c", 1), (1, "#5a3018", 1)], 0, 0, 1, 1) + glow("sun", "#fff0c0", 1.0) + grad("ground", [(0, "#6a4048", 1), (1, "#1c1220", 1)]))
    r = random.Random(44)
    body = circle(320, 100, 240, "url(#sun)") + "".join(peak(x, 180, w, h, "#8a5a6a", "#6a4258", "#ffe0c8") for x, w, h in [(70, 100, 100), (570, 100, 108)])
    # A pillar of the mountain he was chained to, and the gap where the rest was.
    body += path("M120 200L148 120L176 96L190 44L214 24L226 60L250 84L256 130L286 200Z M354 200L380 134L394 88L416 66L424 28L448 40L460 92L492 118L520 200Z", "url(#rock)") + "".join(line(d, "#3a2a38", 2.4) for d in ("M190 44L204 90L190 140L204 200", "M226 60L220 104L240 150", "M424 28L434 84L418 130L434 200", "M460 92L450 140L470 190"))
    body += "".join(path(poly([(x + math.cos(t) * s * r.uniform(.7, 1.1), y + math.sin(t) * s * r.uniform(.7, 1.1)) for t in (math.tau * i / 7 for i in range(7))]), "url(#rock)") for x, y, s in [(284, 40, 11), (318, 18, 8), (352, 44, 12), (300, 74, 6), (344, 78, 7), (262, 26, 7), (384, 24, 6)])
    body += path("M0 200V174Q160 160 320 170Q480 160 640 176V200Z", "url(#ground)")
    # Two cuffs, open.
    cuff = path("M-30 6A34 30 0 1 1 26 14", "none", stroke="#5a3018", stroke_width=21) + path("M-30 6A34 30 0 1 1 26 14", "none", stroke="#d89048", stroke_width=16) + path("M-34 0A38 34 0 0 1 10 -36", "none", stroke="#ffe8b0", stroke_width=3) + "".join(circle(math.cos(t) * 32, -4 + math.sin(t) * 29, 3, "#5a3018") for t in (-2.8, -2.1, -1.4, -.7)) + box(-42, 4, 18, 16, "#8a5228", 3) + path("M22 8L38 26L20 28Z", "#8a5228")
    body += links([(222, 82), (232, 112), (250, 136)], 8, "#e0a060", "#4a2818") + links([(420, 82), (408, 112), (392, 134)], 8, "#e0a060", "#4a2818") + group(cuff, 276, 146, -14, .95) + group(cuff, 366, 146, 14, "-0.95 0.95")
    body += links([(300, 188), (344, 184)], 8, "#e0a060", "#4a2818") + "".join(group(path("M-9 0Q-9 -7 0 -7Q9 -7 9 0", "none", stroke="#e0a060", stroke_width=4), x, y, t) for x, y, t in [(204, 186, 30), (440, 188, -40), (478, 180, 10), (164, 192, -20)])
    for x, k in [(64, 1), (590, 1.0)]:  # his footprints, one per lakebed
        body += group(oval(0, 4, 16, 8, "#2a1828") + "".join(oval(a, b, 4 - i * .4, 3.2 - i * .3, "#2a1828") for i, (a, b) in enumerate([(15, -5), (9, -9), (2, -10), (-5, -9), (-11, -6)])), x, 186, 0, k)
    save("breach_titan_unchained", defs, body + dots(24, 40, ["#ffe0a8", "#ffb070"]))


def bulkhead_dragon_gate():
    """The Red Gate: neither one likes visitors."""
    defs = (grad("sky", [(0, "#2a1024", 1), (0.7, "#6a1e30", 1), (1, "#c85a3a", 1)]) + grad("red", [(0, "#e84a3c", 1), (1, "#8a1420", 1)]) + grad("gold", GOLD) + grad("roof", [(0, "#3a7a78", 1), (1, "#123a44", 1)]) + grad("light", [(0, "#fffbe0", 1), (0.6, "#ffd870", 1), (1, "#f0a040", 1)]) + glow("lit", "#ffd870", 1.0) + glow("lamp", "#ff8a4a", 0.9) + grad("floor", [(0, "#ffd890", 0.8), (1, "#ffd890", 0)]) + grad("stone", [(0, "#a87a70", 1), (1, "#3a2028", 1)]))
    body = stars(102, 50, "#ffe0c0") + circle(320, 100, 270, "url(#lit)", opacity=0.75) + "".join(cloud(x, y, k, "#c85a4a", .5) for x, y, k in [(70, 60, .7), (570, 50, .8), (30, 130, .6), (612, 126, .6)])
    # The doors stand open on a gold sky.
    body += box(214, 52, 212, 124, "url(#light)") + "".join(group(path("M-34 6Q-40 -8 -24 -10Q-20 -24 -4 -20Q8 -30 18 -16Q36 -16 32 0Q38 10 24 10H-24Q-32 12 -34 6Z", "#fffbe8", opacity=0.9) + path("M-20 -2q8 -8 12 0t-8 4M6 -6q9 -8 13 1t-9 4", "none", stroke="#f0b050", stroke_width=2), x, y, 0, k) for x, y, k in [(290, 158, .9), (356, 164, 1.0), (320, 132, .7)])
    leaf_ = path("M0 0L-46 -10V138L0 124Z", "url(#red)", stroke="#4a0c18", stroke_width=2) + "".join(circle(-9 - i * 13, 14 + j * 21 - i * 1.6 + (j - 2.5) * i * .9, 3.2, "url(#gold)") for i in range(3) for j in range(6))
    head = path("M-24 6Q-30 -14 -14 -24L-18 -40L-6 -28Q0 -32 6 -28L18 -40L14 -24Q30 -14 24 6Q22 22 10 26Q0 30 -10 26Q-22 22 -24 6Z", "url(#gold)", stroke="#5a3010", stroke_width=1.8) + "".join(oval(s * 10, -6, 5.500, 4.4, "#fff6d0") + circle(s * 9, -5, 2.4, "#c8281c") + path(f"M{s * 3} -13L{s * 18} -16", "none", stroke="#5a3010", stroke_width=3.4) + path(f"M{s * 14} 12Q{s * 32} 8 {s * 34} -4", "none", stroke="#ffe08a", stroke_width=2.6) for s in (-1, 1)) + oval(-4, 7, 2, 1.6, "#5a3010") + oval(4, 7, 2, 1.6, "#5a3010") + path("M-14 14Q0 20 14 14Q12 24 0 24Q-12 24 -14 14Z", "#5a1010") + "".join(path(f"M{x} 15.500l2.4 6l2.4 -6z", "#ffffff") for x in (-10, -3, 5)) + circle(0, 31, 9, "none", stroke="url(#gold)", stroke_width=4)
    body += group(leaf_, 214, 52) + group(leaf_, 426, 52, 0, "-1 1") + group(head, 190, 104, 0, .86) + group(head, 450, 104, 0, .86)
    # Posts, beams, two roofs with their corners up.
    body += "".join(box(x, 40, 16, 138, "url(#red)") + box(x - 3, 168, 22, 12, "url(#stone)", 2) + box(x, 60, 16, 5, "url(#gold)") for x in (206, 418, 134, 490)) + box(128, 40, 384, 14, "url(#red)") + "".join(box(140 + i * 31, 43, 18, 8, "#2a8a80" if i % 2 else "#f0c050", 1) for i in range(12))
    def roof(w, y, h):
        return path(f"M{320 - w} {y - 7}Q{320 - w * .84:.0f} {y + 2} {320 - w * .6:.0f} {y - h * .55:.0f}L{320 - w * .4:.0f} {y - h}H{320 + w * .4:.0f}L{320 + w * .6:.0f} {y - h * .55:.0f}Q{320 + w * .84:.0f} {y + 2} {320 + w} {y - 7}L{320 + w * .92:.0f} {y + 6}H{320 - w * .92:.0f}Z", "url(#roof)") + box(320 - w * .92, y + 3, w * 1.84, 4, "url(#gold)", 1) + "".join(line(f"M{320 + (i - 8) * w * .046:.0f} {y - h + 2}L{320 + (i - 8) * w * .1:.0f} {y + 2}", "#0c2a34", 1.4, opacity=0.6) for i in range(17))
    body += roof(224, 38, 24) + box(250, 2, 140, 13, "url(#red)") + roof(118, 4, 22)
    body += "".join(line(f"M{x} 44V66", "#ffd870", 1.4) + circle(x, 82, 34, "url(#lamp)") + oval(x, 82, 13, 15, "#e83a34") + "".join(path(f"M{x} 67Q{x + s} 82 {x} 97", "none", stroke="#8a1420", stroke_width=1.2) for s in (-9, 9)) + box(x - 6, 65, 12, 4, "url(#gold)", 1) + box(x - 6, 95, 12, 4, "url(#gold)", 1) + line(f"M{x} 99V112", "#ffd870", 2.4) for x in (106, 534))
    body += path("M0 200V178H640V200Z", "url(#stone)") + path("M214 178H426L470 204H170Z", "url(#floor)") + "".join(box(214 - i * 14, 178 + i * 7, 212 + i * 28, 2, "#3a2028", opacity=0.6) for i in range(3))
    save("bulkhead_dragon_gate", defs, body + dots(25, 40, ["#ffe08a", "#ffb060"]))


def cinder_torchbearer():
    """The First Race: never dropped, not once."""
    defs = (grad("sky", [(0, "#3a1e3e", 1), (0.6, "#b84a3a", 1), (1, "#ffb868", 1)]) + glow("lit", "#ffd080", 1.0) + grad("clay", [(0, "#d8743c", 1), (1, "#7a2c1c", 1)]) + grad("gold", GOLD) + grad("bowl", [(0, "#ffe0a0", 1), (0.5, "#b8742c", 1), (1, "#4a2410", 1)]) + grad("fire", [(0, "#fffbd0", 0.9), (0.5, "#ffb040", 1), (1, "#f0502c", 1)]) + grad("stone", STONE))
    body = circle(320, 80, 250, "url(#lit)") + "".join(column(x, 162, 92, 20, "url(#stone)", "#7a6464", "#e8dcc8") for x in (30, 84, 556, 610)) + box(4, 56, 106, 10, "#e8dcc8", 1) + box(530, 56, 106, 10, "#e8dcc8", 1)
    # A frieze: the same torch, handed on.
    body += box(0, 150, 640, 52, "url(#clay)") + "".join(line(f"M{x} 156h12v8h-8v-4h4", "#2a100c", 2) for x in range(4, 640, 20)) + box(0, 168, 640, 2, "#2a100c") + box(0, 146, 640, 5, "#e8dcc8")
    dark = "#2a100c"
    for x, y, k in [(170, 118, .92), (240, 122, .74), (470, 118, .92), (402, 122, .74)]:
        body += runner(dark, k, x=x, y=y) + group(line("M0 0L4 -16", "#e0a83c", 4) + flame(5, -18, .7), x + 36 * k, y - 23 * k)
    # The first fire, on its stand, in laurel.
    body += path("M300 150L308 112H332L340 150Z", "url(#bowl)") + path("M268 82H372Q366 114 320 116Q274 114 268 82Z", "url(#bowl)") + oval(320, 82, 52, 8, "#ffe8b0") + "".join(path(f"M{320 + s * 44} 90Q{320 + s * 66} 88 {320 + s * 56} 106", "none", stroke="#c8843c", stroke_width=5) for s in (-1, 1)) + "".join(line(f"M{x} 98q5 -7 10 0t10 0", "#ffe0a0", 1.8) for x in (290, 310, 330))
    body += circle(320, 50, 100, "url(#lit)") + "".join(path(f"M{x} {y - h}Q{x + w * 1.5:.0f} {y - h * .5:.0f} {x + w} {y}H{x - w}Q{x - w * 1.4:.0f} {y - h * .4:.0f} {x} {y - h}Z", "url(#fire)") for x, y, h, w in [(294, 82, 44, 11), (346, 82, 44, 11), (308, 82, 62, 13), (334, 82, 58, 13), (320, 82, 76, 15)]) + path("M320 38Q332 60 327 82H313Q307 60 320 38Z", "#fffde8")
    for s in (-1, 1):
        for i in range(8):
            a = math.radians(188 - i * 17)
            x, y = 320 + s * -math.cos(a) * 88, 80 + math.sin(a) * -82 * -1
            body += group(leaf(0, 0, 21, -90 + s * (20 - i * 17), "url(#gold)", "#8a5a1c", .34) + leaf(0, 0, 19, -90 + s * (64 - i * 17), "#ffe08a", None, .3), 320 + s * (62 + math.sin(i * .36) * 26), 132 - i * 14)
    save("cinder_torchbearer", defs, body + dots(26, 60, ["#ffd070", "#ff8a40", "#fff4c0"], (200, 0, 440, 130)))


def perihelion_icarus():
    """Second Draft: the wax was the first one."""
    defs = (grad("sky", [(0, "#2a88d8", 1), (0.6, "#a8dcf4", 1), (1, "#fff0d0", 1)]) + glow("sun", "#fffbe0", 1.0) + grad("feather", [(0, "#ffffff", 1), (1, "#ffc870", 1)], 0, 0, 1, 0) + grad("flame", [(0, "#fff8c0", 1), (0.5, "#ffb040", 1), (1, "#f0582c", 1)], 0, 0, 1, 0) + grad("sea", [(0, "#3a9ad0", 1), (1, "#164a88", 1)]) + grad("gold", GOLD) + grad("rock", [(0, "#f0dcc0", 1), (1, "#a8846a", 1)]))
    r = random.Random(10)
    body = circle(320, 66, 250, "url(#sun)") + rays(320, 66, 22, 330, "#fff8d0", 0.22, .45) + circle(320, 66, 40, "#fffbe0") + "".join(cloud(*c) for c in [(80, 62, .6, "#ffffff", .85), (566, 58, .7, "#ffffff", .85)])
    # The new pair, made of the thing that melted the old ones.
    wing = ""
    for i in range(11):
        l, t = 150 - abs(i - 2) * 9, -34 + i * 11.500
        wing += group(path(f"M0 -5Q{l * .5:.0f} {-13 + i * .3:.0f} {l} 0Q{l * .5:.0f} 11 0 6Z", "url(#flame)", stroke="#e0602c", stroke_width=0.8) + line(f"M6 0H{l * .84:.0f}", "#fff4c0", 1.2), 14, 2 + i * 1.2, t)
    for i in range(8):
        wing += group(path(f"M0 -4Q30 -10 {66 - i * 3} 0Q30 9 0 5Z", "#fff0b0", stroke="#ffb040", stroke_width=0.8), 12, 4 + i * 1.6, -30 + i * 14)
    wing += path("M4 -2Q50 -44 128 -70L132 -62Q58 -34 18 12Z", "url(#gold)", stroke="#8a5a1c", stroke_width=1)
    body += group(both(wing) + box(-6, -10, 12, 54, "url(#gold)", 5, stroke="#8a5a1c", stroke_width=1) + path("M-6 8L-15 26M6 8L15 26", "none", stroke="#8a5a34", stroke_width=4) + group(path(star(12, 12, 7), "#fff4c0"), 0, 6) + circle(0, 6, 5, "#ff8a3a"), 320, 66, 0, 1.0)
    body += path("M0 200V166H640V200Z", "url(#sea)") + "".join(waves(y, "#e8f8ff", l, 4, 1.5, s, opacity=.6) for y, l, s in [(172, 40, 0), (184, 56, 12)])
    # The first pair, on the rocks, with notes.
    body += path("M0 200V168L36 160L96 162L150 170L196 180L214 200Z", "url(#rock)") + group("".join(group(path(f"M0 -3Q18 -8 {l} 0Q18 6 0 4Z", "url(#feather)", stroke="#d8a860", stroke_width=0.8), i * 4, 0, 60 + i * 13) for i, l in enumerate([34, 40, 44, 42, 36, 28])) + path("M-6 -6Q18 -14 30 -4L28 4Q14 -4 -4 2Z", "#ffe08a") + "".join(path(f"M{x} 2v{h}q2.500 5 5 0v-{h}z", "#ffe08a") for x, h in [(2, 9), (11, 14), (20, 7)]), 74, 146, -20) + "".join(oval(x, y, 7, 2.6, "#ffe08a") for x, y in [(96, 168), (112, 172), (60, 166)])
    body += path("M640 200V168L598 162L540 166L486 176L456 200Z", "url(#rock)") + group(box(-36, -24, 72, 46, "#fffaf0", 1.5, stroke="#c8a878", stroke_width=1.2) + path("M-24 6Q-10 -16 0 -4Q10 -16 24 6", "none", stroke="#3a6ab8", stroke_width=2) + line("M-26 12H26M-16 12v4M16 12v4M-24 -14H-8M-24 -9H-12", "#3a6ab8", 1.4) + line("M10 -18L26 -12M26 -18L10 -12", "#d83a3c", 2.4), 556, 158, 6) + "".join(group(path("M0 -3Q12 -7 26 0Q12 6 0 3Z", "url(#feather)", stroke="#d8a860", stroke_width=0.7), r.uniform(150, 490), r.uniform(120, 186), r.uniform(0, 360)) for _ in range(11))
    save("perihelion_icarus", defs, body)


def shear_severed_thread():
    """One Snip: that is the whole job."""
    defs = (grad("sky", [(0, "#0e0c2a", 1), (0.6, "#2c2260", 1), (1, "#5a3a7a", 1)]) + grad("steel", [(0, "#ffffff", 1), (0.5, "#b8c4e0", 1), (1, "#5a6490", 1)]) + grad("gold", GOLD) + glow("lit", "#ffe8a8", 1.0) + grad("wood", [(0, "#a8744a", 1), (1, "#4a2a24", 1)], 0, 0, 1, 0))
    r = random.Random(3)
    body = stars(104, 150) + "".join(box(x, 0, 16, 200, "url(#wood)") + circle(x + 8, 16, 11, "url(#wood)", stroke="#3a1e1c", stroke_width=1.6) + circle(x + 8, 184, 11, "url(#wood)", stroke="#3a1e1c", stroke_width=1.6) for x in (18, 606)) + box(10, 10, 620, 11, "url(#wood)", 4) + box(10, 179, 620, 11, "url(#wood)", 4)
    # The loom is strung with stars; one thread glows, and stops.
    for i, x in enumerate(range(46, 600, 14)):
        c = r.choice(["#a8b8ff", "#ffd8f0", "#c8fff0", "#ffe8b0"])
        body += line(f"M{x} 21V179", c, 1.1, opacity=0.35) + (spark(x, r.uniform(34, 168), r.uniform(3, 7), c, .9) if i % 2 else "")
    body += circle(320, 100, 150, "url(#lit)", opacity=0.75) + path("M34 100Q120 78 200 100T296 98", "none", stroke="#fff4c0", stroke_width=4) + path("M34 100Q120 78 200 100T296 98", "none", stroke="#ffb850", stroke_width=9, opacity=0.35) + path("M348 104Q372 118 366 142Q358 164 384 168", "none", stroke="#fff4c0", stroke_width=4, stroke_linecap="round") + path("M348 104Q372 118 366 142Q358 164 384 168", "none", stroke="#ffb850", stroke_width=9, opacity=0.35)
    blade = path("M-4 6L-9 -40Q-6 -86 6 -96Q12 -60 8 6Z", "url(#steel)", stroke="#3a3f68", stroke_width=1.2) + line("M1 0L4 -84", "#ffffff", 1.6)
    grip = path("M-4 4Q-8 26 -22 38Q-42 52 -34 72Q-24 90 -6 80Q10 68 4 44L6 4Z M-16 48Q-28 58 -23 68Q-16 77 -8 69Q0 60 -4 48Q-9 42 -16 48Z", "url(#gold)", stroke="#6a4010", stroke_width=1.2, fill_rule="evenodd")
    body += group(group(blade + grip, 0, 0, 22) + group(blade + grip, 0, 0, -22, "-1 1") + circle(0, 0, 6, "url(#gold)", stroke="#6a4010", stroke_width=1.4) + circle(0, 0, 2, "#6a4010"), 322, 122, 0, 1.0)
    body += spark(322, 92, 22) + "".join(spark(x, y, s, "#fff0b0") for x, y, s in [(300, 72, 7), (346, 78, 8), (334, 60, 5)])
    # Two sisters' tools: one spins, one measures.
    body += group(path("M-3 -44H3L8 0L0 34L-8 0Z", "url(#wood)") + path("M-14 -12Q0 -22 14 -12Q18 4 0 14Q-18 4 -14 -12Z", "#fff4c0") + line("M-13 -8Q0 -2 13 -8M-14 -2Q0 5 14 -2", "#e0b050", 1.4), 108, 126, 12) + group("".join(box(-52 + i * 13, -5, 13, 10, "#fff4d8" if i % 2 else "#e85a5a") for i in range(8)) + "".join(line(f"M{-52 + i * 6.500} -5V-1", "#4a3040", 1) for i in range(17)), 522, 140, -14)
    save("shear_severed_thread", defs, body)


def crucible_forge_god():
    """The First Forge: the hammer, then the mountain."""
    defs = (grad("sky", [(0, "#180c14", 1), (0.6, "#5a1c1c", 1), (1, "#d8542c", 1)]) + grad("iron", [(0, "#5a5462", 1), (1, "#120e16", 1)]) + grad("gold", [(0, "#fffbd0", 1), (0.4, "#ffd050", 1), (1, "#f0802c", 1)]) + glow("hot", "#ff9a3a", 1.0) + grad("steel", [(0, "#c8c0d0", 1), (0.5, "#6a6474", 1), (1, "#2a2430", 1)]) + grad("wood", [(0, "#b8784a", 1), (1, "#5a3020", 1)], 0, 0, 1, 0))
    r = random.Random(71)
    body = stars(105, 50, "#ffd0b0") + circle(320, 110, 270, "url(#hot)") + ridge(18, 136, 12, "#3a141c", 40)
    # The mountain is seated: shoulders, knees, and a river of gold down the lap.
    body += path("M60 200L104 130L160 112L190 66L236 52L262 20L300 14H342L378 20L404 52L450 66L480 112L536 130L580 200Z", "url(#iron)") + "".join(path(d, "none", stroke="#7a6a78", stroke_width=1.6, opacity=0.6) for d in ("M190 66L214 110L196 160L210 200", "M236 52L254 96", "M450 66L426 110L444 160L430 200", "M404 52L386 96", "M104 130L140 160L130 200", "M536 130L500 160L510 200", "M262 20L280 50M378 20L360 50"))
    body += path("M288 22Q320 34 352 22Q344 44 334 58Q326 84 342 104Q366 126 350 152Q342 176 384 204H258Q300 176 292 152Q276 126 300 104Q314 84 306 58Q296 44 288 22Z", "url(#gold)") + path("M312 34Q320 60 318 90Q316 116 326 140Q328 168 312 200", "none", stroke="#fffef0", stroke_width=4, stroke_linecap="round", opacity=0.8) + "".join(line(d, "#ff9a3a", 2.6) for d in ("M300 104L262 116L240 140", "M342 104L380 114L398 142", "M294 152L262 160", "M350 152L384 158"))
    # The first anvil and the hammer that came before everything.
    body += circle(320, 150, 120, "url(#hot)") + path("M254 128H396Q392 146 358 150L350 170H374V188H268V170H292L286 150Q240 146 224 130Z", "url(#steel)", stroke="#0c080e", stroke_width=2) + box(256, 126, 140, 5, "#e8e0f0", 1) + oval(330, 126, 34, 5, "url(#gold)")
    hammer = box(-7, -8, 14, 104, "url(#wood)", 4, stroke="#2a1410", stroke_width=1.4) + "".join(box(-8, y, 16, 5, "#e0a83c", 1) for y in (30, 74, 86)) + path("M-46 -34H46L52 -26V6L46 14H-46L-52 6V-26Z", "url(#steel)", stroke="#0c080e", stroke_width=2) + box(-16, -34, 32, 48, "#8a5a2c") + box(-11, -29, 22, 38, "url(#gold)") + path("M0 -24L6 -10L0 4L-6 -10Z", "#c8502c") + line("M-46 -30H-20M20 -30H46", "#ffffff", 2.4, opacity=0.6)
    body += group(hammer, 326, 70, 28, .96)
    for _ in range(70):
        a, d = r.uniform(-math.pi, 0), r.uniform(24, 170)
        x, y = 330 + math.cos(a) * d * 1.3, 122 + math.sin(a) * d * .7
        body += line(f"M{x:.0f} {y:.0f}l{math.cos(a) * r.uniform(3, 12):.1f} {math.sin(a) * r.uniform(3, 10):.1f}", r.choice(["#fff0a0", "#ffc050", "#ff8a3a"]), r.uniform(1.2, 2.4))
    body += "".join(group(path("M-16 0V-22H16V0Z", "url(#iron)") + path("M-20 -22H20L14 -30H-14Z", "#5a5462") + flame(0, -30, 1.0), x, 192) for x in (40, 88, 552, 600))
    save("crucible_forge_god", defs, body)


def rivet_hammer_of_stars():
    """Bigger Hammer: they ran out of planet."""
    defs = (grad("sky", [(0, "#0c0e2c", 1), (0.6, "#2c2c68", 1), (1, "#8a4a6a", 1)]) + ball("sun", "#ffffff", "#ffd860", "#f07a2c", 0.45, 0.4) + glow("lit", "#ffb850", 1.0) + grad("wood", [(0, "#c89060", 1), (1, "#5a3224", 1)], 0, 0, 1, 0) + grad("steel", [(0, "#f0f4ff", 1), (0.5, "#98a4c8", 1), (1, "#3e4670", 1)]) + ball("world", "#c8e8c8", "#4a9a8a", "#123440") + grad("rack", [(0, "#4a3a58", 1), (1, "#1c1428", 1)]))
    r = random.Random(91)
    body = stars(106, 150) + circle(320, 72, 230, "url(#lit)")
    # A tool rack, left to right: hammer, hammer, bigger hammer.
    for x, k in [(44, .42), (94, .58), (154, .8)]:
        body += group(box(-4, -20, 8, 78, "url(#wood)", 3) + path("M-24 -40H24L28 -34V-18L24 -12H-24L-28 -18V-34Z", "url(#steel)", stroke="#1c2040", stroke_width=1.6) + line("M-22 -36H22", "#ffffff", 2), x, 178 - 58 * k, 0, k)
    body += box(14, 178, 180, 7, "url(#rack)", 2)
    ham = box(-9, 34, 18, 132, "url(#wood)", 6, stroke="#3a1c14", stroke_width=1.6) + "".join(box(-10, y, 20, 6, "url(#steel)", 2) for y in (52, 96, 140)) + "".join(line(d, "#ffe8a0", 2.6) for d in ("M-3 68V84M-3 68L4 73M-3 76L4 81", "M0 108V128M-5 113L5 123"))
    ham += path("M-36 30L-24 44H24L36 30Z", "url(#steel)", stroke="#1c2040", stroke_width=1.6) + "".join(path(f"M{s * 40} 26Q{s * 60} 0 {s * 40} -34L{s * 32} -30Q{s * 48} 0 {s * 32} 24Z", "url(#steel)", stroke="#1c2040", stroke_width=1.4) for s in (-1, 1)) + circle(0, -4, 40, "url(#sun)") + path("M-26 -16q12 -8 22 0t22 -4M-22 8q14 7 24 -1t20 5", "none", stroke="#f08a30", stroke_width=3.4, opacity=0.7) + path("M-52 -4Q0 14 52 -4", "none", stroke="url(#steel)" , stroke_width=5) + "".join(path(f"M{math.cos(a) * 40:.0f} {-4 + math.sin(a) * 40:.0f}Q{math.cos(a + .2) * 58:.0f} {-4 + math.sin(a + .2) * 58:.0f} {math.cos(a + .45) * 41:.0f} {-4 + math.sin(a + .45) * 41:.0f}", "none", stroke="#ffd070", stroke_width=2.6) for a in (-2.4, -1.5, -.9))
    body += group(ham, 330, 62, 24, .98)
    # What is left of the planet: a dent, square runes and a careful sign.
    body += circle(520, 246, 116, "url(#world)") + "".join(line(d, "#0c2a34", 3) for d in ("M470 146L488 168L478 190", "M510 134L520 160L508 184L524 200", "M552 138L560 164L586 176", "M488 168L520 160L560 164")) + path("M452 152Q486 176 526 164Q566 158 580 144L572 134L546 142L522 130L500 142L474 132Z", "#0c2a34") + "".join(path(poly([(x - s, y), (x - s * .2, y - s), (x + s, y - s * .3), (x + s * .4, y + s * .8)]), c) for x, y, s, c in [(470, 108, 9, "#4a9a8a"), (500, 88, 6, "#6ab8a0"), (536, 104, 10, "#3a7a78"), (570, 92, 7, "#4a9a8a"), (596, 116, 8, "#3a7a78"), (548, 72, 5, "#6ab8a0"), (440, 124, 5, "#4a9a8a")])
    body += "".join(box(x - 11, y - 11, 22, 22, "none", 3, stroke="#ffe08a", stroke_width=2) + line(d.replace("X", str(x)).replace("Y", str(y)), "#ffe08a", 2.4) for x, y, d in [(222, 30, "MX Yv-6m0 6v6m-5 -6h10"), (222, 66, "MX Ym-5 -5l10 10m0 -10l-10 10"), (438, 26, "MX Ym-5 -5h10m-10 5h10m-10 5h10"), (438, 62, "MX Ym0 -6l6 6l-6 6l-6 -6z")])
    save("rivet_hammer_of_stars", defs, body + dots(27, 50, ["#ffe08a", "#ffb050"], (220, 10, 450, 190)))


def torque_center_of_the_world():
    """Four Thousand Miles Down: he dug until it got bright."""
    defs = (grad("sky", [(0, "#2a1a24", 1), (1, "#12080e", 1)]) + '<radialGradient id="core"><stop offset="0" stop-color="#ffffff"/><stop offset="0.35" stop-color="#fff0a0"/><stop offset="0.75" stop-color="#ffa030"/><stop offset="1" stop-color="#e0481c"/></radialGradient>' + glow("lit", "#ffb040", 1.0) + grad("steel", [(0, "#e8ecf4", 1), (0.5, "#98a0b4", 1), (1, "#40465a", 1)]) + grad("cab", [(0, "#ffc84a", 1), (1, "#a8601c", 1)]) + grad("shaftway", [(0, "#8ad0f0", 1), (0.12, "#4a3a3c", 1), (1, "#ffb050", 1)]))
    r = random.Random(63)
    # The whole planet in slices, seen from its middle.
    body = "".join(oval(320, 214, rx, ry, c) for rx, ry, c in [(470, 214, "#5ab068"), (462, 208, "#8a5a3c"), (420, 184, "#6e4030"), (370, 158, "#8a3c28"), (316, 130, "#b84a24"), (256, 104, "#e06a28")])
    for rx, ry, n, c in [(440, 196, 60, "#5a3828"), (394, 170, 54, "#8a5040"), (344, 144, 44, "#d8602c"), (286, 116, 36, "#ff9a40")]:
        for _ in range(n):
            a = r.uniform(-math.pi, 0)
            body += oval(320 + math.cos(a) * rx * r.uniform(.97, 1.03), 214 + math.sin(a) * ry * r.uniform(.97, 1.03), r.uniform(4, 12), r.uniform(2, 5), c, opacity=0.7)
    body += "".join(line(f"M{320 + math.cos(a) * 250:.0f} {214 + math.sin(a) * 100:.0f}L{320 + math.cos(a + .05) * 300:.0f} {214 + math.sin(a + .05) * 124:.0f}L{320 + math.cos(a - .03) * 350:.0f} {214 + math.sin(a - .03) * 148:.0f}", "#ffd060", 3) for a in (-.3, -.62, -2.52, -2.84, -1.0, -2.14))
    body += circle(320, 190, 190, "url(#lit)") + circle(320, 190, 74, "url(#core)") + "".join(path(f"M{320 + math.cos(a) * 73:.0f} {190 + math.sin(a) * 73:.0f}Q{320 + math.cos(a + .2) * 106:.0f} {190 + math.sin(a + .2) * 106:.0f} {320 + math.cos(a + .42) * 73:.0f} {190 + math.sin(a + .42) * 73:.0f}", "none", stroke="#ffe890", stroke_width=4) for a in (-2.9, -2.2, -1.1, -.6))
    # The shaft he came down, dead straight, and the rig at the end of it.
    body += box(303, 0, 34, 66, "url(#shaftway)") + "".join(box(303, y, 34, 2.4, "#3a2a2c") for y in range(12, 66, 11)) + line("M303 0V66M337 0V66", "#c89a50", 3) + line("M320 0V40", "#fff0d0", 1.4)
    rig = path("M-26 26H26L3 74H-3Z", "url(#steel)", stroke="#2a2c3a", stroke_width=1.4) + "".join(line(f"M{-22 + i * 5.500:.1f} {32 + i * 10}L{22 - i * 5:.1f} {28 + i * 10}", "#40465a", 3) for i in range(4)) + box(-30, 14, 60, 13, "#40465a", 3) + box(-24, -22, 48, 38, "url(#cab)", 6, stroke="#5a300c", stroke_width=1.6) + box(-16, -15, 32, 17, "#bfe8ff", 4, stroke="#5a300c", stroke_width=1.6) + "".join(circle(s * 18, 9, 3.4, "#fff8d0") for s in (-1, 1)) + "".join(path(f"M{s * 24} -8L{s * 42} 4L{s * 40} 26L{s * 32} 26L{s * 33} 8L{s * 24} 2Z", "url(#steel)", stroke="#2a2c3a", stroke_width=1) for s in (-1, 1))
    body += group(rig, 320, 62, 0, .98)
    body += "".join(box(x, y - 14, 2.6, 14, "#5a3a28") + path(f"M{x - 5} {y - 12}L{x + 1.3} {y - 26}L{x + 8} {y - 12}Z", "#2e8a4c") for x, y in [(230, 5), (252, 3), (380, 3), (402, 5)]) + "".join(path(f"M{x} {y}l6 -13l7 4l3 10z", c) for x, y, c in [(110, 112, "#ff8ae0"), (124, 100, "#8ae8ff"), (506, 104, "#ff8ae0"), (524, 118, "#8ae8ff"), (60, 150, "#8aff9a"), (574, 156, "#8aff9a")])
    body += group(path("M-16 -8Q-20 -26 0 -28Q22 -26 18 -8Q24 2 14 4H-14Q-24 2 -16 -8Z", "#f0e4d0") + circle(-7, -13, 4.6, "#3a2420") + circle(7, -13, 4.6, "#3a2420") + "".join(line(f"M{x} -2V4", "#3a2420", 1.4) for x in (-6, 0, 6)) + path("M-18 -20l-8 -8M18 -20l8 -8", "none", stroke="#f0e4d0", stroke_width=4), 156, 72, -20, .8)
    save("torque_center_of_the_world", defs, body + dots(28, 50, ["#ffe890", "#ffb050"], (170, 60, 470, 196)))


def spall_mother_lode():
    """Forty Years Of Digging: it was in him the whole time."""
    defs = (grad("sky", [(0, "#2a1e2c", 1), (1, "#0e0a14", 1)]) + grad("rock", [(0, "#8a8088", 1), (1, "#3a3440", 1)]) + grad("rock2", [(0, "#5a525c", 1), (1, "#1c1822", 1)]) + glow("lit", "#c878ff", 1.0) + glow("lamp", "#ffc860", 1.0) + grad("wood", [(0, "#a8744a", 1), (1, "#4a2c20", 1)]) + '<radialGradient id="deep"><stop offset="0" stop-color="#f8e0ff"/><stop offset="0.5" stop-color="#a04ae0"/><stop offset="1" stop-color="#2a1048"/></radialGradient>')
    r = random.Random(55)
    body = path("M0 0H640V30Q600 60 540 34Q470 14 400 26Q320 8 240 26Q160 12 100 36Q40 60 0 30Z", "url(#rock2)") + "".join(oval(r.uniform(0, 640), r.uniform(40, 160), r.uniform(8, 30), r.uniform(5, 14), "#3a3240", opacity=0.4) for _ in range(40))
    # A stone split down the middle, plain outside and not plain inside.
    body += circle(320, 104, 210, "url(#lit)")
    half = path("M-10 -86Q-64 -92 -96 -58Q-128 -20 -118 32Q-104 80 -56 92Q-26 96 -4 84L-14 50L-2 20L-16 -16L-4 -50Z", "url(#rock)", stroke="#1c1822", stroke_width=2) + path("M-14 -70Q-54 -74 -78 -48Q-104 -14 -96 28Q-84 66 -48 76Q-26 78 -14 70L-22 48L-10 20L-24 -16L-12 -48Z", "url(#deep)") + "".join(circle(x, y, s, "#5a525c", opacity=0.6) for x, y, s in [(-106, -10, 5), (-108, 30, 4), (-84, -60, 4), (-70, 84, 4), (-96, 56, 3)])
    inner = ""
    for i in range(17):
        a = math.radians(64 + i * 14.500)
        x, y = -52 + math.cos(a) * 42, 2 - math.sin(a) * 72
        inner += crystal(x, y, r.uniform(24, 40), r.uniform(4.5, 7), math.degrees(math.atan2(2 - y, -36 - x)) + 90, *r.choice([("#f8dcff", "#c070f0", "#6a30b0"), ("#e8c8ff", "#a050e0", "#4a2090"), ("#ffe8ff", "#e090ff", "#8a3ac8")]))
    body += group(half + inner, 312, 100, -6) + group(half + inner, 330, 100, 6, "-1 1")
    body += circle(320, 100, 70, "url(#lit)") + "".join(crystal(*c) for c in [(300, 188, 60, 9, -18), (342, 188, 64, 9, 16), (320, 192, 92, 12, 0)]) + spark(316, 96, 14) + spark(258, 74, 9) + spark(392, 84, 10)
    # Forty years, in fives, on the wall. His lamp, his cart, his pick.
    body += path("M0 200V178Q160 166 320 180Q480 166 640 180V200Z", "url(#rock2)") + "".join("".join(line(f"M{x + i * 6} {y}V{y + 17}", "#e8dcd0", 2.2) for i in range(4)) + line(f"M{x - 4} {y + 14}L{x + 22} {y + 3}", "#e8dcd0", 2.2) for x, y in [(34, 70), (72, 70), (110, 70), (34, 98), (72, 98), (110, 98), (148, 70), (148, 98)])
    body += path("M480 200V70Q480 52 498 52H610Q626 52 626 70V200H612V68H494V200Z", "url(#wood)") + box(470, 50, 166, 13, "url(#wood)", 2) + circle(552, 96, 60, "url(#lamp)") + line("M552 63V84", "#c8a878", 1.6) + box(544, 84, 16, 21, "#fff0b0", 3, stroke="#8a5a2c", stroke_width=2)
    body += group(path("M-34 -30H34L26 4H-26Z", "#6a6474", stroke="#2a2430", stroke_width=2) + box(-38, -34, 76, 6, "#8a8494", 2) + "".join(circle(x, 9, 8, "#2a2430") + circle(x, 9, 3, "#a8a0b0") for x in (-16, 16)) + "".join(path(f"M{x} -34l8 -12l10 3l5 9z", c) for x, c in [(-32, "#5a525c"), (-16, "#6a626c"), (2, "#5a525c")]) + crystal(24, -33, 15, 4, 16), 552, 178) + line("M470 188H640", "#8a7a70", 3) + group(line("M0 0L0 -58", "#a8744a", 5) + path("M-34 -48Q0 -72 34 -48Q0 -60 -34 -48Z", "#c8c4d0", stroke="#4a4454", stroke_width=1.4), 118, 186, -18)
    save("spall_mother_lode", defs, body)


def ion_storm_caller():
    """Kite Weather: the storm kept the kite."""
    defs = (grad("sky", [(0, "#141c3a", 1), (0.6, "#33486e", 1), (1, "#8a98a0", 1)]) + grad("dark", [(0, "#4a5a88", 1), (1, "#222c50", 1)]) + grad("face", [(0, "#8a9cc8", 1), (1, "#3a4a7a", 1)]) + glow("lit", "#c8e0ff", 1.0) + grad("grass", [(0, "#5a7a68", 1), (1, "#1c2e34", 1)]))
    r = random.Random(81)
    body = "".join(line(f"M{x} {y}l-7 20", "#a8c0e0", 1.2, opacity=0.5) for x, y in [(r.uniform(0, 650), r.uniform(20, 180)) for _ in range(90)])
    body += "".join(cloud(x, y, k, "url(#dark)", 1) for x, y, k in [(40, 26, 1.2), (150, 10, 1.1), (500, 10, 1.1), (610, 28, 1.2), (320, 0, 1.4)])
    # A face in the cloud, delighted with its new toy.
    body += "".join(circle(x, y, s, "url(#face)") for x, y, s in [(238, 50, 32), (402, 50, 32), (268, 28, 34), (372, 28, 34), (320, 22, 40), (320, 60, 58), (276, 74, 32), (364, 74, 32), (300, 98, 24), (340, 98, 24), (320, 106, 20)])
    body += "".join(circle(x, 50, 17, "url(#lit)") + path(f"M{x - 13} 52Q{x} 38 {x + 13} 52Q{x} 60 {x - 13} 52Z", "#f4fbff") + circle(x + 3, 50, 4, "#1c2850") + path(f"M{x - 16} {38 + s}Q{x} 24 {x + 16} {38 - s}", "none", stroke="#c8d4f0", stroke_width=6, stroke_linecap="round") for x, s in [(294, -4), (346, 4)]) + path("M320 54Q308 74 316 78Q324 82 330 76", "none", stroke="#26345e", stroke_width=3, stroke_linecap="round") + path("M288 86Q320 108 352 86Q340 104 320 104Q300 104 288 86Z", "#26345e") + path("M286 84Q320 98 354 84", "none", stroke="#c8d4f0", stroke_width=3, stroke_linecap="round")
    # Two cloud hands, and the string between them.
    def hand(f):
        return group("".join(circle(x, y, s, "url(#face)") for x, y, s in [(-34, 14, 19), (-16, 4, 18), (4, 0, 16)]) + "".join(line(d, "#6a7cb0", 11) for d in ("M6 -8L26 -16", "M10 0L32 -2", "M8 8L28 12", "M-4 -10L6 -26")), k=f"{f} 1")
    body += group(hand(1), 190, 120) + group(hand(-1), 466, 108)
    body += bolt([(222, 118), (250, 132), (244, 142), (286, 150), (278, 158), (308, 170)], 2.4) + bolt([(432, 104), (404, 126), (412, 134), (372, 148), (380, 156), (346, 170)], 2.4) + bolt([(286, 150), (262, 164), (268, 176)], 1.4)
    body += line("M424 96Q470 60 498 72", "#ffffff", 1.4) + group(path("M0 -34L24 -4L0 38L-24 -4Z", "#f0584a", stroke="#5a1c24", stroke_width=1.6) + path("M0 -34L24 -4H0Z M0 38L-24 -4H0Z", "#ffd04a") + line("M0 -34V38M-24 -4H24", "#5a1c24", 1.4) + line("M0 38Q14 50 4 62Q-6 74 8 86", "#f0584a", 2) + "".join(path(f"M{x - 7} {y - 3}l7 3l7 -3v7l-7 -3l-7 3z", "#ffd04a") for x, y in [(8, 52), (1, 70)]), 516, 76, 18, .9)
    body += path("M0 200V178Q160 160 320 172Q480 162 640 180V200Z", "url(#grass)") + circle(326, 166, 60, "url(#lit)") + group(circle(0, -16, 9, "none", stroke="#ffd860", stroke_width=5) + box(-2.500, -8, 5, 30, "#ffd860", 1) + box(2, 10, 9, 4, "#ffd860") + box(2, 17, 7, 4, "#ffd860"), 326, 162, 10, 1.0)
    body += group(box(-12, -16, 24, 6, "#c88a4a", 2) + box(-12, 8, 24, 6, "#c88a4a", 2) + box(-8, -11, 16, 20, "#fffaf0"), 130, 176, -14) + line("M138 178Q190 196 240 180", "#ffffff", 1.4) + group(line("M0 0V-40", "#4a3a34", 3) + path("M0 -40Q-28 -42 -30 -18Q-22 -26 -14 -19Q-8 -26 0 -19Q8 -26 14 -19Q22 -26 30 -18Q28 -42 0 -40Z", "#e8c04a"), 72, 186, -22)
    save("ion_storm_caller", defs, body)


def gyre_eye_of_the_storm():
    """Nine Small Clouds: one of them is not small."""
    defs = (grad("sky", [(0, "#5a7a98", 1), (0.7, "#a8c0c8", 1), (1, "#e8e4d0", 1)]) + '<radialGradient id="eye"><stop offset="0" stop-color="#ffffff"/><stop offset="0.6" stop-color="#d8f4ff"/><stop offset="1" stop-color="#8ac8e8"/></radialGradient>' + grad("grass", [(0, "#a8c880", 1), (1, "#4a7a58", 1)]) + grad("wool", [(0, "#ffffff", 1), (1, "#c8d4e4", 1)]) + grad("wood", [(0, "#a87a50", 1), (1, "#5a3a2c", 1)]))
    r = random.Random(64)
    # The ninth cloud: a storm seen end on, turning.
    body = ""
    for k, (c, w) in enumerate([("#3e4c68", 30), ("#5a6a8a", 24), ("#7a8cac", 17), ("#a8b8d0", 9)]):
        for arm in range(5):
            pts = []
            for i in range(26):
                t = i / 25
                a, d = math.tau * arm / 5 + t * 3.0 + k * .16, 50 + 190 * t ** 1.1
                pts.append((320 + math.cos(a) * d * 1.45, 78 + math.sin(a) * d * .74))
            body += path(curve(pts), "none", stroke=c, stroke_width=w, stroke_linecap="round", opacity=0.75)
    body += oval(320, 78, 84, 50, "#4a5a7a") + oval(320, 78, 74, 43, "url(#eye)") + circle(320, 78, 27, "#6aa8d0") + circle(320, 78, 27, "none", stroke="#3a6a98", stroke_width=3) + "".join(line(f"M{320 + math.cos(a) * 14:.0f} {78 + math.sin(a) * 14:.0f}L{320 + math.cos(a) * 25:.0f} {78 + math.sin(a) * 25:.0f}", "#3a6a98", 1.6) for a in (math.tau * i / 16 for i in range(16))) + circle(320, 78, 12, "#16243e") + circle(328, 69, 6, "#ffffff") + path("M240 74Q280 24 320 24Q360 24 400 74", "none", stroke="#c8d8ec", stroke_width=7, stroke_linecap="round")
    # The other eight are in the pasture, being good.
    body += path("M0 200V170Q160 146 320 158Q480 146 640 172V200Z", "url(#grass)") + "".join(line(f"M{x} {y}l-3 -7M{x} {y}l1 -8M{x} {y}l4 -6", "#4a7a50", 1.4) for x, y in [(r.uniform(0, 640), r.uniform(176, 198)) for _ in range(34)])
    sheep = "".join(circle(*c, "url(#wool)") for c in [(-13, 0, 9), (0, -6, 12), (13, 0, 9), (0, 4, 10)]) + oval(21, -3, 5, 6, "#4a5a7a") + circle(22, -4, 1.3, "#ffffff") + line("M-8 11V17M-2 12V18M6 12V18M12 10V16", "#4a5a7a", 2)
    body += "".join(group(sheep, x, y, 0, f"{k * f} {k}") for x, y, k, f in [(54, 158, .8, 1), (112, 172, 1.05, 1), (176, 154, .75, -1), (222, 176, 1.0, 1), (420, 176, 1.0, -1), (470, 156, .75, 1), (532, 172, 1.05, -1), (592, 158, .8, -1)])
    body += "".join(box(x, 176, 5, 26, "url(#wood)", 1) for x in range(258, 390, 32)) + box(252, 182, 140, 4, "url(#wood)", 1) + box(252, 191, 140, 4, "url(#wood)", 1) + group(path("M0 34V-26Q0 -44 -14 -44Q-26 -42 -22 -30", "none", stroke="#8a5a3c", stroke_width=4.4, stroke_linecap="round"), 322, 166, 6)
    save("gyre_eye_of_the_storm", defs, body)


def solstice_longest_day():
    """Sixteen Hours Of Light: she wrote both down."""
    defs = (grad("sky", [(0, "#6ac0f0", 1), (1, "#ffe8b0", 1)]) + grad("night", [(0, "#0c1240", 1), (1, "#4a3a88", 1)]) + glow("sun", "#fff4b0", 1.0) + glow("moonlit", "#c8d0ff", 0.7) + ball("moon", "#ffffff", "#e0e4fa", "#98a0d0") + grad("stone", STONE, 0, 0, 1, 0) + grad("stone2", [(0, "#7a80b0", 1), (1, "#2c2c5a", 1)], 0, 0, 1, 0) + grad("gold", GOLD) + grad("day", [(0, "#c8dc80", 1), (1, "#5a9a50", 1)]) + grad("dim", [(0, "#3a4a80", 1), (1, "#141a3a", 1)]))
    r = random.Random(16)
    # Day takes up two thirds of the picture, as it does of the day.
    body = path("M426 0H640V200H400Z", "url(#night)") + "".join(circle(r.uniform(430, 636), r.uniform(2, 150), r.choice([.8, 1.2, 1.7]), "#ffffff") for _ in range(70)) + circle(214, 62, 220, "url(#sun)") + rays(214, 66, 20, 180, "#fff8d0", 0.32, .4) + circle(530, 52, 70, "url(#moonlit)") + moon(530, 52, 20, "#b0b6dc")
    # The sun's whole path, one mark an hour, sixteen lit.
    n = 24
    for i in range(n):
        t = i / (n - 1)
        x, y = 30 + t * 580, 148 - math.sin(t * math.pi) * 122
        lit = i < 16
        body += circle(x, y, 9 if lit else 5, "url(#sun)" if lit else "url(#moonlit)") + circle(x, y, 4.4 if lit else 3, "#ffd850" if lit else "#c8d0ff")
    body += path("M0 200V158Q160 144 320 154L412 154L400 200Z", "url(#day)") + path("M412 154Q500 146 640 160V200H400Z", "url(#dim)")
    # The stones that keep count, with the sun standing in the middle gate.
    body += circle(214, 118, 30, "#fffbe0") + circle(214, 118, 90, "url(#sun)")
    def gate(x, y, w, h, f, moss):
        return path(f"M{x - w} {y}L{x - w + 3} {y - h}H{x - w * .45:.0f}L{x - w * .42:.0f} {y}Z M{x + w} {y}L{x + w - 3} {y - h}H{x + w * .45:.0f}L{x + w * .42:.0f} {y}Z", f) + path(f"M{x - w - 5} {y - h}L{x - w - 3} {y - h - w * .42:.0f}H{x + w + 4}L{x + w + 6} {y - h}Z", f) + line(f"M{x - w - 2} {y - h - w * .42 + 1:.0f}H{x + w + 3}", moss, 2.4)
    body += "".join(gate(*g) for g in [(60, 172, 24, 50, "url(#stone)", "#a8c060"), (138, 170, 26, 56, "url(#stone)", "#a8c060"), (214, 178, 40, 78, "url(#stone)", "#a8c060"), (294, 170, 26, 56, "url(#stone)", "#a8c060"), (370, 172, 24, 50, "url(#stone)", "#a8c060"), (460, 174, 25, 52, "url(#stone2)", "#c8d0ff"), (540, 172, 23, 46, "url(#stone2)", "#c8d0ff"), (610, 176, 22, 44, "url(#stone2)", "#c8d0ff")])
    # An open book, both pages full.
    body += group(path("M0 6Q-32 -10 -70 0V-24Q-32 -34 0 -18Z", "#fffaf0", stroke="#a87a50", stroke_width=1.4) + path("M0 6Q32 -10 70 0V-24Q32 -34 0 -18Z", "#e0dcf8", stroke="#a87a50", stroke_width=1.4) + "".join(line(f"M-60 {y}Q-34 {y - 7} -10 {y + 3}M60 {y}Q34 {y - 7} 10 {y + 3}", "#8a7a90", 1.4) for y in (-16, -11, -6)) + group(path(star(10, 6, 3.6), "#f0a83c"), -36, -20) + group(crescent(5, "#5a5aa0"), 36, -21), 400, 192)
    save("solstice_longest_day", defs, body)


def flashpoint_core_breach():
    """Please Evacuate: one warning light, and some tape."""
    defs = (grad("sky", [(0, "#0e1c2c", 1), (1, "#1c3c50", 1)]) + '<radialGradient id="core"><stop offset="0" stop-color="#ffffff"/><stop offset="0.5" stop-color="#8af0ff"/><stop offset="1" stop-color="#1c7ae0"/></radialGradient>' + glow("lit", "#5ae0ff", 1.0) + grad("steel", [(0, "#c8d4dc", 1), (1, "#4a5c6c", 1)]) + grad("dark", [(0, "#3a4c5c", 1), (1, "#14202c", 1)]) + glow("alarm", "#ff4a3a", 1.0) + grad("glass", [(0, "#d8f8ff", 0.55), (1, "#5ab8e0", 0.2)]))
    body = "".join(box(x, 20, 38, 128, "#1c3040", 2, opacity=0.8) for x in range(4, 640, 42)) + box(0, 0, 640, 20, "url(#dark)") + circle(320, 92, 250, "url(#lit)")
    # The core, out of its rings.
    body += path("M262 164L272 24H368L378 164Z", "url(#glass)", stroke="#bff0ff", stroke_width=2) + box(252, 14, 136, 15, "url(#steel)", 3) + box(244, 154, 152, 20, "url(#steel)", 3) + "".join(line(d, "#ffffff", 2) for d in ("M274 60L298 74L286 92L304 104", "M368 50L346 70L356 86L340 96", "M280 130L300 122", "M372 126L350 118L344 130"))
    body += circle(320, 92, 90, "url(#lit)") + circle(320, 92, 30, "url(#core)") + "".join(group(oval(0, 0, 62, 17, "none", stroke="#e8fcff", stroke_width=4.5, stroke_dasharray=d), 320, 92, t) for t, d in [(18, "70 9"), (-42, "44 12"), (78, "90 8")]) + spark(320, 92, 40, "#ffffff", .8)
    # Hazard stripes, two alarms, and arrows to the way out.
    body += box(0, 172, 640, 28, "#e8b83c") + "".join(path(f"M{x} 200L{x + 20} 172H{x + 40}L{x + 20} 200Z", "#1c1c24") for x in range(-20, 640, 40)) + box(0, 168, 640, 5, "url(#steel)")
    body += "".join(circle(x, 34, 60, "url(#alarm)") + path(f"M{x - 13} 40V28Q{x - 13} 18 {x} 18Q{x + 13} 18 {x + 13} 28V40Z", "#ff5a48") + path(f"M{x - 8} 38V28Q{x - 7} 22 {x - 2} 22", "none", stroke="#ffc8b8", stroke_width=2.6) + box(x - 18, 40, 36, 7, "url(#steel)", 2) for x in (150, 490))
    body += box(524, 78, 92, 92, "url(#dark)", 3, stroke="#8aa0b0", stroke_width=2) + box(532, 86, 76, 84, "#1c5a48") + path("M570 86V170", "none", stroke="#0c2c24", stroke_width=2) + box(538, 58, 64, 17, "#2aa868", 2) + group(runner("#ffffff", .2), 560, 68) + path("M574 64l8 3.500l-8 3.5zM584 64l8 3.5l-8 3.5z", "#ffffff") + "".join(path(f"M{x} 146l13 10l-13 10v-6l7 -4l-7 -4z", "#5affb0") for x in (428, 456, 484))
    # The panel: eleven good lights and one under tape.
    body += box(26, 76, 112, 78, "url(#steel)", 4, stroke="#2c3c4a", stroke_width=2) + "".join(circle(44 + (i % 4) * 25, 94 + (i // 4) * 20, 6.500, "#2c3c4a") + circle(44 + (i % 4) * 25, 94 + (i // 4) * 20, 5, "#5affa0") for i in range(12) if i != 6) + circle(94, 114, 26, "url(#alarm)") + circle(94, 114, 6, "#ff5a48") + group(box(-19, -5.500, 38, 11, "#d8dce0") + path("M-19 -5.5l-3 3l3 2.500l-3 3l3 2.5z M19 -5.5l3 3l-3 2.5l3 3l-3 2.5z", "#d8dce0") + line("M-14 -2H12", "#ffffff", 1.4), 94, 114, -14)
    body += group(path("M-9 -14H9L7 4H-7Z", "#f4f0e4") + path("M9 -11Q18 -10 15 -3Q12 1 8 -1", "none", stroke="#f4f0e4", stroke_width=2.6) + path("M4 6Q20 12 40 6Q46 10 28 12Q10 13 4 6Z", "#6a4a34"), 200, 164, -24)
    save("flashpoint_core_breach", defs, body + dots(29, 50, ["#ffffff", "#8af0ff"], (200, 30, 440, 160)))


def redshift_faster_than_light():
    """Already Gone: you saw her leave. That was yesterday."""
    defs = (grad("sky", [(0, "#0a0a24", 1), (1, "#2a1a44", 1)]) + grad("redtail", [(0, "#ff3a4a", 0), (1, "#ff5a5a", 0.9)], 0, 0, 1, 0) + grad("bluetail", [(0, "#4ab0ff", 0.9), (1, "#4a6aff", 0)], 0, 0, 1, 0) + glow("lit", "#ffffff", 0.9) + glow("r", "#ff4a5a", 0.8) + glow("b", "#4a9aff", 0.8) + grad("road", [(0, "#3a2a5a", 1), (1, "#100a20", 1)]))
    r = random.Random(47)
    body = ""
    for i in range(80):  # stars drawn out into lines, red behind and blue ahead
        a, d = r.uniform(0, math.tau), r.uniform(60, 380)
        x, y, l = 320 + math.cos(a) * d, 92 + math.sin(a) * d * .5, r.uniform(8, 60)
        t = (x) / 640
        body += line(f"M{x:.0f} {y:.0f}L{x + math.cos(a) * l:.0f} {y + math.sin(a) * l * .5:.0f}", "#ff6a7a" if t < .42 else "#6ab8ff" if t > .58 else "#ffffff", r.uniform(1, 2.6), opacity=round(r.uniform(.4, .9), 2))
    body += circle(180, 96, 200, "url(#r)", opacity=0.6) + circle(470, 96, 200, "url(#b)", opacity=0.6)
    body += path("M0 200V166H640V200Z", "url(#road)") + "".join(line(f"M320 166L{x} 200", "#8a6ab8", 1.4, opacity=0.6) for x in range(-300, 960, 90)) + line("M0 166H640", "#e0b0ff", 1.6)
    # After-images, and the place where the runner should be.
    body += "".join(path(f"M0 {y - h}L300 {y - h * .4:.0f}V{y + h * .4:.0f}L0 {y + h}Z", "url(#redtail)", opacity=o) for y, h, o in [(76, 5, .8), (98, 9, .6), (120, 5, .8), (142, 3, .7)]) + "".join(path(f"M640 {y - h}L350 {y - h * .4:.0f}V{y + h * .4:.0f}L640 {y + h}Z", "url(#bluetail)", opacity=o) for y, h, o in [(76, 5, .8), (98, 9, .6), (120, 5, .8)])
    for x, c, o in [(96, "#ff4a5a", .35), (146, "#ff4a5a", .55), (200, "#ff5a6a", .75), (256, "#ff8a90", .95)]:
        body += runner(c, 1.42, x=x, y=116, opacity=o)
    outline = circle(17, -34, 7, "none", stroke="#ffffff", stroke_width=1.6, stroke_dasharray="4 3") + "".join(line(d, "#ffffff", 1.6, stroke_dasharray="4 3") for d in ("M14 -26L25 -16L36 -26M6 -26L-12 -21L-20 -5M12 -20L2 2L17 10L13 33L21 34M-4 -4L-8 6L-18 19L-38 18L-42 11",))
    body += circle(336, 92, 70, "url(#lit)", opacity=0.7) + group(outline, 330, 116, 0, 1.42) + group(path(star(10, 22, 9), "#ffffff") + path(star(10, 12, 6), "#bfe0ff"), 402, 84)
    # A photo of it, and a clock that disagrees.
    body += "".join(oval(x, 176, 12, 3, c, opacity=.8) for x, c in [(150, "#ff6a7a"), (214, "#ff8a90"), (282, "#ffb8c0")]) + group(circle(0, 0, 21, "#ffffff", stroke="#5a8aff", stroke_width=4) + "".join(line(f"M0 -17V-13", "#2a2a4a", 1.6) if i == 0 else group(line("M0 -17V-13", "#2a2a4a", 1.6), turn=30 * i) for i in range(12)) + line("M0 0L-9 -5M0 0L4 -13", "#2a2a4a", 2.4) + path("M24 -14A28 28 0 0 0 -6 -27L-2 -33M-6 -27L1 -23", "none", stroke="#8ac0ff", stroke_width=2.6), 560, 134, 8)
    save("redshift_faster_than_light", defs, body)


BANNERS = (breach_titan_unchained, bulkhead_dragon_gate, cinder_torchbearer, perihelion_icarus, shear_severed_thread, crucible_forge_god,
           rivet_hammer_of_stars, torque_center_of_the_world, spall_mother_lode, ion_storm_caller, gyre_eye_of_the_storm, solstice_longest_day,
           flashpoint_core_breach, redshift_faster_than_light)
