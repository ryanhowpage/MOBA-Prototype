"""Deep Space banners: sea, swamp and bone. The rules at the top of build.py and skins.py hold."""
import math
import random

from build import glow, grad, save, stars
from scenery import *
from skins import ball, box, circle, cloud, group, line, oval, path, ridge, spark, tentacle

SEA = [(0, "#1c7a80", 1), (0.5, "#0c3f52", 1), (1, "#041620", 1)]
SHAFT = [(0, "#b8fff0", 0.5), (1, "#b8fff0", 0)]


def accretor_sunken_temple():
    """The Drowned Steps: a stair that goes down, and a crab on duty."""
    defs = (grad("sky", [(0, "#2a9a94", 1), (0.5, "#0f4c58", 1), (1, "#051a22", 1)]) + grad("shaft", SHAFT) + grad("stone", [(0, "#c8d8c8", 1), (1, "#4a7070", 1)])
            + grad("cap", [(0, "#e8f0dc", 1), (1, "#7a9a90", 1)]) + ball("dome", "#ffc890", "#c8703c", "#5a2a1c") + glow("door", "#8affea", 1.0) + grad("far", [(0, "#3a7a7c", 1), (1, "#123c46", 1)]))
    body = shafts() + "".join(column(x, 160, h, 16, "url(#far)", "#0f4c58") for x, h in [(60, 96), (112, 70), (528, 70), (582, 100)]) + box(40, 52, 92, 9, "url(#far)", 1) + group(box(-40, -5, 80, 10, "url(#far)", 1), 556, 80, 24)
    # The temple: copper dome, pediment, six columns and a light still on inside.
    body += path("M262 46Q266 6 320 4Q374 6 378 46Z", "url(#dome)") + line("M284 44Q290 14 318 6M320 5V44M356 44Q350 14 322 6", "#6a3420", 1.6, opacity=0.6) + circle(320, 2, 5, "#ffd0a0")
    body += path("M204 68L320 38L436 68Z", "url(#cap)") + path("M240 63L320 43L400 63Z", "#6a8c88") + circle(320, 56, 6, "#c8703c") + box(204, 67, 232, 11, "url(#cap)", 1)
    body += box(228, 78, 184, 62, "#08262e") + circle(320, 116, 80, "url(#door)") + path("M300 140V104Q300 88 320 88Q340 88 340 104V140Z", "#d8fff4")
    body += "".join(column(x, 140, 58, 17, "url(#stone)", "#3a5a5c", "url(#cap)") for x in (222, 262, 378, 418)) + "".join(column(x, 140, 58, 15, "url(#stone)", "#3a5a5c", "url(#cap)") for x in (288, 352))
    for i in range(6):
        w = 236 + i * 40
        body += box(320 - w / 2, 140 + i * 10.500, w, 11, ["#a8c0b4", "#94b0a8", "#7e9c98", "#688886", "#527274", "#3e5c62"][i]) + box(320 - w / 2, 140 + i * 10.5, w, 2, "#e0f0e0", opacity=0.55)
    body += line("M246 140Q240 110 250 96Q258 82 250 72M396 78Q388 96 396 112Q402 124 396 140", "#3aa080", 3.4) + "".join(leaf(x, y, 11, t, "#5ac89a") for x, y, t in [(244, 122, 200), (250, 100, -20), (254, 84, 190), (392, 98, 160), (398, 116, 10), (398, 130, 170)])
    # The gong off its frame, and the crab.
    body += circle(486, 158, 25, "url(#dome)") + circle(486, 158, 17, "none", stroke="#6a3420", stroke_width=2) + circle(486, 158, 6, "#ffd0a0")
    crab = line("M-12 4L-22 10M-12 0L-24 2M12 4L22 10M12 0L24 2M-9 -5L-18 -13M9 -5L18 -13", "#e86a3c", 3) + oval(0, 0, 14, 9, "#ff8a50") + both(circle(20, -16, 6, "#ff8a50") + path("M20 -16l1 -8l6 3z", "#0f4c58") + line("M5 -7V-12", "#e86a3c", 2) + circle(5, -13, 2.4, "#fff") + circle(5, -13, 1.1, "#101010"))
    body += group(crab, 172, 178, 0, 1.1)
    body += "".join(fish(*f) for f in [(150, 40, 0.7, "#9af0dc"), (172, 50, 0.6, "#9af0dc"), (138, 58, 0.55, "#9af0dc"), (478, 34, 0.7, "#9af0dc", 0, -1), (502, 46, 0.55, "#9af0dc", 0, -1)]) + bubbles(3, 44)
    save("accretor_sunken_temple", defs, body)


def capcom_captains_table():
    """The Captain's Table: seven sharp, by the ship's clock."""
    defs = (grad("sky", [(0, "#4a2a1c", 1), (1, "#8a4e2c", 1)]) + grad("sea", [(0, "#7ad0f0", 1), (0.55, "#d8f4ff", 1), (0.56, "#1c7ab0", 1), (1, "#0c3a68", 1)]) + grad("brass", [(0, "#fff0a8", 1), (0.5, "#e0a83c", 1), (1, "#8a5a1c", 1)])
            + grad("cloth", [(0, "#ffffff", 1), (1, "#b8c8e0", 1)]) + glow("lamp", "#ffd890", 0.9) + ball("plate", "#ffffff", "#eef2fa", "#a8b4d0") + grad("wood", [(0, "#a8642e", 1), (1, "#5a2e18", 1)]) + grad("navy", [(0, "#2a4a94", 1), (1, "#12224e", 1)]))
    body = "".join(box(x, 0, 2, 200, "#2a140c", opacity=0.6) for x in range(0, 640, 32)) + box(0, 0, 640, 10, "url(#wood)") + circle(320, 60, 240, "url(#lamp)", opacity=0.7)
    for x in (92, 548):  # portholes, the horizon a little off level
        body += circle(x, 74, 48, "url(#brass)") + group(circle(0, 0, 38, "url(#sea)"), x, 74, 5) + circle(x, 74, 38, "none", stroke="#5a3a14", stroke_width=2) + "".join(circle(x + math.cos(math.tau * i / 8) * 43, 74 + math.sin(math.tau * i / 8) * 43, 2.4, "#6a4414") for i in range(8))
        body += path(f"M{x - 20} 68Q{x} 54 {x + 16} 70Z", "#fff", opacity=0.7)
    # The wheel on the wall is also the clock: seven.
    wheel = around(8, box(-3, -58, 6, 40, "url(#wood)", 2) + oval(0, -60, 5, 9, "url(#brass)")) + circle(0, 0, 41, "none", stroke="url(#wood)", stroke_width=9) + circle(0, 0, 41, "none", stroke="#e0a83c", stroke_width=1.5)
    wheel += circle(0, 0, 30, "#fff8e4") + circle(0, 0, 30, "none", stroke="url(#brass)", stroke_width=4) + around(12, box(-1, -26, 2, 5, "#2a1a10")) + line("M0 0L-9 15", "#2a1a10", 3.4) + line("M0 0V-21", "#2a1a10", 2.4) + circle(0, 0, 3, "#c83a2c")
    body += group(wheel, 320, 66)
    # Two chairs, a captain's cap on one and a parrot on the other.
    for x in (196, 444):
        body += path(f"M{x - 28} 200V92Q{x} 72 {x + 28} 92V200Z", "url(#navy)", stroke="#c89a3c", stroke_width=3) + "".join(circle(x + a, b, 2, "#e0a83c") for a, b in [(-12, 104), (12, 104), (0, 118)])
    cap = path("M-30 0Q-38 -20 0 -24Q38 -20 30 0Z", "#ffffff") + path("M-26 -3H26V8H-26Z", "#16285a") + path("M-26 7Q0 0 26 7Q12 19 0 19Q-12 19 -26 7Z", "#10141c") + box(-24, 2, 48, 3, "#e0a83c") + circle(0, -5, 6, "url(#brass)")
    parrot = path("M-6 14L-22 54L-10 50L4 18Z", "#2a6ad0") + path("M-2 -30Q18 -32 18 -8Q18 16 2 24Q-14 14 -12 -8Q-12 -26 -2 -30Z", "#e0382c") + path("M-10 -8Q4 -8 6 6Q4 22 -8 30Q-18 12 -10 -8Z", "#2a6ad0") + path("M-10 -4Q0 -4 2 4L-12 8Z", "#ffc83a")
    parrot += oval(12, -19, 8, 7, "#fff") + circle(12, -20, 2.6, "#101010") + path("M17 -26Q32 -24 26 -8Q22 -14 16 -13Z", "#ffe0a0") + line("M-2 24V32M5 24V32", "#8a8a8a", 2.5)
    body += group(cap, 196, 78, -8) + group(parrot, 444, 50, 0, "-1 1")
    # The table, laid for one.
    body += path("M130 156Q320 140 510 156L530 210H110Z", "url(#cloth)") + "".join(path(f"M{x} {158 - abs(320 - x) * -.02:.0f}l-6 50h14z", "#a8b8d4", opacity=0.45) for x in range(150, 510, 44)) + path("M130 156Q320 140 510 156Q320 176 130 156Z", "#ffffff")
    body += oval(320, 158, 54, 9.5, "url(#plate)", stroke="#8a9cc4", stroke_width=1) + oval(320, 157, 40, 6.5, "none", stroke="#2a4a94", stroke_width=2)
    body += path("M294 156Q292 128 320 126Q348 128 346 156Z", "url(#brass)") + circle(320, 123, 4.500, "url(#brass)") + path("M302 150Q302 134 314 131", "none", stroke="#fff8d8", stroke_width=3, stroke_linecap="round")
    for x in (238, 402):
        body += box(x - 3, 126, 6, 30, "url(#brass)", 2) + oval(x, 157, 15, 4, "url(#brass)") + line(f"M{x - 16} 118Q{x - 14} 132 {x} 132Q{x + 14} 132 {x + 16} 118", "#e0a83c", 3.5) + "".join(circle(x + a, 88 if a == 0 else 98, 20, "url(#lamp)") + candle(x + a, 122 if a == 0 else 118, 22 if a == 0 else 13, k=0.8) for a in (-16, 0, 16))
    body += line("M266 158L258 152M374 158L384 152", "#7a8ab0", 3) + group(line("M0 0L0 16M-3 -8V-1Q0 3 3 -1V-8M0 -8V0", "#7a8ab0", 1.8), 270, 160, 80)
    save("capcom_captains_table", defs, body)


def drydock_whale_fall():
    """The Quiet Floor: a whale fell once, and a city moved in."""
    defs = (grad("sky", [(0, "#0c3a5c", 1), (0.55, "#062036", 1), (1, "#020a14", 1)]) + grad("shaft", [(0, "#8ad8ff", 0.35), (1, "#8ad8ff", 0)]) + grad("bone", [(0, "#f8f4e4", 1), (1, "#8aa4a8", 1)]) + glow("blue", "#5ae0ff", 1.0) + glow("pink", "#ff8ac8", 0.9)
            + grad("sand", [(0, "#2a5a6c", 1), (1, "#081c2a", 1)]))
    body = shafts() + ridge(9, 142, 12, "#0a2c44", 60) + circle(320, 120, 190, "url(#blue)", opacity=0.35) + land([(100, 164), (220, 156), (330, 160), (460, 154), (560, 166)], "url(#sand)")
    # Far ribs, near ribs, spine and skull.
    spine = [(452, 112), (400, 84), (330, 72), (262, 82), (206, 108), (160, 134), (118, 148)]
    def rib(x, y, h, lean, w, c):
        return line(f"M{x} {y}Q{x + 30 + lean} {y + h * .3:.0f} {x + lean} {y + h}", c, w)
    body += "".join(rib(x, y, h, l, 5, "#4a7484") for x, y, h, l in [(392, 82, 78, 14), (360, 76, 84, 10), (328, 73, 86, 6), (296, 76, 80, 0), (266, 83, 70, -4)])
    body += line(curve(spine), "url(#bone)", 7) + "".join(group(box(-5, -8, 10, 14, "url(#bone)", 3) + path("M-3 -8L-5 -18L3 -8Z", "url(#bone)"), x, y, t, k) for x, y, t, k in [(426, 96, 24, 1), (402, 85, 20, 1.1), (378, 77, 14, 1.15), (354, 73, 6, 1.2), (330, 72, 0, 1.2), (306, 73, -4, 1.15), (282, 77, -14, 1.1), (258, 84, -20, 1), (236, 94, -26, .9), (214, 104, -28, .8), (192, 117, -30, .7), (170, 129, -28, .6), (146, 140, -24, .5)])
    body += "".join(rib(x, y, h, l, 7.5, "url(#bone)") for x, y, h, l in [(410, 90, 78, -20), (376, 80, 90, -22), (342, 74, 96, -24), (308, 75, 92, -26), (276, 82, 80, -26), (246, 92, 64, -24)])
    body += path("M448 100Q480 84 506 104Q548 128 600 160Q560 162 520 154Q500 164 474 156Q442 146 440 122Z", "url(#bone)") + path("M470 156Q520 178 590 168Q540 186 484 176Q460 170 462 156Z", "url(#bone)") + oval(480, 128, 13, 10, "#06182a") + circle(480, 128, 4, "#8af0ff") + line("M510 118Q550 140 590 158", "#6a8a94", 2)
    # Lamps, coral and the new tenants.
    def coral(x, y, k, c):
        return group(line("M0 0V-22M0 -8L-12 -22M0 -12L12 -28M-12 -22V-34M12 -28L20 -38M0 -22L-5 -38M12 -28L8 -40", c, 5) + "".join(circle(a, b, 3.4, "#fff", opacity=0.7) for a, b in [(-12, -34), (20, -38), (-5, -38), (8, -40)]), x, y, k=k)
    body += "".join(coral(*c) for c in [(226, 172, 1.0, "#ff7a9c"), (356, 178, 0.9, "#ffb05a"), (434, 176, 1.1, "#c87aff"), (130, 178, 0.8, "#c87aff"), (540, 188, 0.7, "#ff7a9c"), (62, 182, 0.8, "#ffb05a")])
    for x, y, s, g in [(320, 118, 26, "blue"), (290, 134, 16, "pink"), (366, 128, 18, "blue"), (250, 126, 14, "blue"), (392, 48, 16, "pink"), (210, 58, 18, "blue"), (120, 92, 16, "blue"), (560, 70, 18, "blue"), (470, 44, 13, "blue")]:
        c = "#bff6ff" if g == "blue" else "#ffd0ea"
        body += circle(x, y, s * 1.5, f"url(#{g})") + fish(x, y, s / 26, c, face=1 if x < 330 else -1)
    body += "".join(group(path("M-10 0Q-10 -12 0 -12Q10 -12 10 0Q5 -4 0 0Q-5 -4 -10 0Z", "#bff6ff", opacity=0.75) + line("M-6 0Q-9 10 -5 18M0 0Q3 10 -1 20M6 0Q9 10 5 17", "#bff6ff", 1.3, opacity=0.6), x, y, 0, k) for x, y, k in [(170, 40, 1), (520, 34, 1.1), (90, 50, .7), (606, 110, .8), (340, 34, .8)])
    save("drydock_whale_fall", defs, body + bubbles(8, 30, color="#bff6ff") + dots(5, 60, ["#8ae8ff"], sizes=(0.6, 1)))


def photon_anglers_light():
    """The Wrong Harbor: a friendly lamp, and what is holding it."""
    defs = (grad("sky", [(0, "#0c1a2c", 1), (0.36, "#24506a", 1), (0.37, "#0f5460", 1), (1, "#02141c", 1)]) + glow("lamp", "#d0fff0", 1.0) + ball("skin", "#5aa89a", "#24686a", "#0a2a32", 0.5, 0.1) + grad("tooth", [(0, "#ffffff", 1), (1, "#a8d0c0", 1)]) + ball("eye", "#ffffff", "#e8ffb0", "#7aa83a", 0.5, 0.5))
    body = stars(33, 40) + "".join(cloud(x, 22, k, "#4a7488", 0.4) for x, k in [(90, 1.1), (560, 1.2)])
    body += path("M0 74L30 60L54 66L84 46L120 68L150 74Z", "#0a1c28") + path("M640 74L600 54L570 64L548 58L516 74Z", "#0a1c28")
    # One small ship, sailing the wrong way.
    ship = path("M-26 0H26L18 12H-18Z", "#e8d0a0") + line("M0 0V-36", "#e8d0a0", 2.4) + path("M2 -34Q22 -22 18 -4H2Z", "#fff4d8") + path("M-2 -30Q-16 -18 -14 -4H-2Z", "#ffe0a8")
    body += group(ship, 196, 62, -3) + waves(74, "#8ae0d8", 36, 4, 2, opacity=0.7) + waves(80, "#4aa8a8", 48, 4, 1.6, 10, opacity=0.5)
    # Below: the whole of it.
    body += path("M196 210Q150 160 190 128Q240 96 330 98Q430 98 470 138Q492 170 456 210Z", "url(#skin)") + path("M462 150Q520 110 544 130Q524 150 540 176Q500 176 470 172Z", "#0f3c44") + "".join(line(f"M476 {152 + i * 6}L{532 - i * 3} {134 + i * 12}", "#2a6a68", 2) for i in range(4))
    body += path("M346 99L352 80L366 100L376 82L388 104L402 90L410 112Z", "#164a50") + "".join(circle(x, y, s, "#4a9a8c", opacity=0.6) for x, y, s in [(410, 126, 5), (430, 142, 7), (396, 144, 4), (444, 164, 5), (420, 170, 4)])
    body += line("M300 100Q286 26 320 34", "#2a6a68", 5) + circle(322, 44, 118, "url(#lamp)") + circle(322, 44, 13, "#f4fffa")
    body += path("M190 158Q236 130 322 136Q372 140 392 166Q340 196 282 198Q216 196 190 158Z", "#02080c")
    for i, (x, y, h) in enumerate([(206, 149, 16), (224, 143, 24), (244, 139, 18), (264, 136, 30), (286, 135, 20), (308, 135, 30), (330, 137, 20), (350, 142, 24), (370, 150, 14)]):
        body += path(f"M{x - 6} {y - 3}L{x + 1} {y + h}L{x + 7} {y - 2}Z", "url(#tooth)")
    for x, y, h in [(218, 178, 18), (236, 188, 26), (258, 194, 20), (282, 198, 32), (306, 197, 20), (330, 192, 28), (352, 184, 18), (372, 176, 14)]:
        body += path(f"M{x - 6} {y + 3}L{x} {y - h}L{x + 7} {y + 2}Z", "url(#tooth)")
    for x, y, s in [(238, 118, 11), (358, 118, 14)]:
        body += circle(x, y, s + 4, "#0a2a30") + circle(x, y, s, "url(#eye)") + circle(x - 1, y - 3, s * .42, "#0a1a14")
    save("photon_anglers_light", defs, body + bubbles(4, 40, (20, 90, 620, 196)))


def salvor_kraken_hook():
    """Below The Hook: the bait is down, and something looks back."""
    defs = (grad("sky", [(0, "#3a4a94", 1), (0.5, "#24185a", 1), (1, "#0a0620", 1)]) + grad("shaft", [(0, "#c8b8ff", 0.35), (1, "#c8b8ff", 0)]) + grad("arm", [(0, "#d05ac8", 1), (1, "#4a1a6c", 1)]) + grad("brass", [(0, "#fff0b0", 1), (0.5, "#e0a040", 1), (1, "#7a4a18", 1)], 0, 0, 1, 0)
            + ball("eye", "#fff6b0", "#ffc030", "#b05a10", 0.5, 0.5) + glow("look", "#ffc84a", 0.9) + ball("head", "#7a3a9c", "#3a1460", "#140628", 0.5, 0.4))
    body = shafts() + path("M150 210Q130 90 220 50Q320 6 420 50Q510 90 490 210Z", "url(#head)") + "".join(oval(x, y, a, b, "#a85ac8", opacity=0.3) for x, y, a, b in [(240, 62, 14, 8), (268, 44, 9, 5), (400, 58, 13, 8), (374, 40, 8, 5), (430, 84, 9, 7), (212, 88, 9, 7)])
    body += circle(320, 124, 150, "url(#look)", opacity=0.7) + path("M220 124Q320 40 420 124Q320 208 220 124Z", "#1a0830") + path("M228 124Q320 50 412 124Q320 198 228 124Z", "url(#eye)")
    body += "".join(line(f"M{320 + math.cos(a) * 30:.1f} {124 + math.sin(a) * 26:.1f}L{320 + math.cos(a) * 52:.1f} {124 + math.sin(a) * 33:.1f}", "#c86a18", 1.8, opacity=0.6) for a in [math.tau * i / 26 for i in range(26)])
    body += path("M268 124Q270 112 290 114H350Q370 112 372 124Q370 136 350 134H290Q270 136 268 124Z", "#12041c") + oval(292, 104, 12, 7, "#fff", opacity=0.7)
    # The hook on its chain, very small now.
    body += "".join(oval(320, y, 4 if i % 2 else 6, 7.5, "none", stroke="url(#brass)", stroke_width=3.2) for i, y in enumerate(range(-4, 74, 11)))
    body += circle(320, 82, 8, "none", stroke="#e0a040", stroke_width=5) + path("M314 90H326V122Q326 134 336 134Q347 134 347 122L340 124L350 104L360 124L354 122Q354 143 336 143Q314 143 314 122Z", "url(#brass)", stroke="#4a2a0c", stroke_width=1.5)
    c = "#ffc8f0"
    for pts, w, side in [([(70, 214), (10, 120), (110, 40), (190, 70), (170, 124)], 22, 1), ([(570, 214), (630, 120), (530, 40), (450, 70), (470, 124)], 22, -1), ([(180, 220), (110, 160), (200, 130), (268, 190), (286, 172)], 18, 1), ([(460, 220), (530, 160), (440, 130), (372, 190), (354, 172)], 18, -1), ([(20, 80), (40, 20), (110, 0), (130, 36)], 11, 1), ([(620, 80), (600, 20), (530, 0), (510, 36)], 11, -1)]:
        body += tentacle(pts, w, "url(#arm)", c, side)
    save("salvor_kraken_hook", defs, body + bubbles(12, 50, color="#e0c8ff"))


def klaxon_foghorn():
    """Harbor Mouth: one blast, and the whole bay is awake."""
    defs = (grad("sky", [(0, "#22384c", 1), (0.6, "#5a8a94", 1), (1, "#a8c8c0", 1)]) + grad("sea", [(0, "#2a6a74", 1), (1, "#0a2430", 1)]) + grad("beam", [(0, "#fff0a8", 0), (1, "#fff0a8", 0.85)], 0, 0, 1, 0) + glow("lamp", "#fff0a8", 1.0)
            + grad("tower", [(0, "#8a98a4", 1), (0.35, "#ffffff", 1), (1, "#8a98a8", 1)], 0, 0, 1, 0) + grad("red", [(0, "#8a2018", 1), (0.35, "#e8503c", 1), (1, "#7a1c18", 1)], 0, 0, 1, 0) + grad("horn", [(0, "#fff0a8", 1), (0.5, "#e09a34", 1), (1, "#8a4e18", 1)]) + grad("rock", [(0, "#5a6a70", 1), (1, "#1a262e", 1)]))
    body = "".join(cloud(x, y, k, "#c8d8d8", o) for x, y, k, o in [(80, 40, 1.4, .4), (560, 34, 1.5, .4), (210, 96, 1.2, .35), (470, 100, 1.3, .35)])
    body += path("M320 46L-10 -14V74Z", "url(#beam)") + group(path("M320 46L-10 -14V74Z", "url(#beam)"), 640, 0, k="-1 1") + circle(320, 46, 90, "url(#lamp)")
    body += box(0, 138, 640, 70, "url(#sea)")
    # The tower, with the horn where the door should be.
    body += path("M288 154L298 62H342L352 154Z", "url(#tower)") + path("M294.500 94L296.700 74H343.300L345.500 94Z", "url(#red)") + path("M290.200 134L292.500 113H347.500L349.800 134Z", "url(#red)")
    body += box(290, 58, 60, 7, "#2a3640", 2) + box(300, 34, 40, 25, "#fff6c8", 2) + "".join(box(x, 34, 2.4, 25, "#2a3640") for x in (300, 312, 325, 337)) + path("M294 35Q320 4 346 35Z", "url(#red)") + circle(320, 14, 4, "#e09a34")
    for s in (-1, 1):
        body += group(path("M0 -7L34 -8Q52 -12 66 -30V30Q52 12 34 8L0 7Z", "url(#horn)") + oval(66, 0, 9, 30, "#5a2e10") + oval(66, 0, 9, 30, "none", stroke="#fff0a8", stroke_width=2.6) + box(14, -9, 5, 18, "#8a4e18"), 320 + s * 16, 100, 0, f"{s} 1")
        for i, (d, o) in enumerate([(24, 1), (50, .8), (80, .6), (114, .42), (152, .28)]):
            x = 320 + s * (92 + d)
            body += line(f"M{x} {100 - 24 - d * .34:.0f}Q{x + s * (16 + d * .16):.0f} 100 {x} {124 + d * .34:.0f}", "#fff6d0", 5 - i * .5, opacity=o)
    # Two breakwaters leave one gap for the ships.
    for s in (-1, 1):
        r = random.Random(4)
        body += "".join(blob([(320 + s * (x + a * w), 162 + r.uniform(-3, 3) + b * w * .7) for a, b in [(-1, .4), (-.6, -.7), (.3, -.9), (1, -.1), (.7, .8)]], "url(#rock)") for x, w in [(40, 26), (76, 22), (110, 26), (148, 22), (182, 26), (222, 22), (258, 28), (300, 24)])
    body += path("M262 166Q274 148 298 150Q320 144 344 150Q368 150 380 166Z", "url(#rock)")
    body += waves(168, "#a8e0d8", 44, 5, 2.4, opacity=0.7) + waves(180, "#6ab0b0", 60, 6, 2.2, 14, opacity=0.6) + waves(192, "#a8e0d8", 50, 5, 2, 30, opacity=0.4)
    # Even the fish jumped.
    body += "".join(group(fish(0, 0, 1.0, "#ffc08a") + circle(5, -2, 1.6, "#101820"), x, y, t, f"{s} 1") for x, y, t, s in [(206, 156, -40, 1), (170, 172, -52, .9), (436, 154, 40, -1), (474, 172, 52, -.9)])
    save("klaxon_foghorn", defs, body)


def goobler_swamp_thing():
    """Low Water: two eyes, one frog and a jar left out for it."""
    defs = (grad("sky", [(0, "#0c1c14", 1), (0.6, "#2a5a34", 1), (1, "#8aa84a", 1)]) + glow("halo", "#e8ffb0", 0.8) + ball("moon", "#ffffe0", "#eaf4b0", "#a8b86a") + grad("water", [(0, "#3a6a3c", 1), (1, "#081a12", 1)]) + glow("eye", "#c8ff4a", 1.0) + grad("jar", [(0, "#f0ffe0", 0.9), (1, "#c8e8a8", 0.9)]) + grad("pickle", [(0, "#a8d84a", 1), (1, "#4a8a24", 1)]))
    body = stars(2, 40, "#f0ffd0") + circle(320, 62, 170, "url(#halo)") + moon(320, 60, 46, "#b8c878")
    def cypress(x, w, h, s):
        out = path(f"M{x - w} 150Q{x - w * .3:.0f} 120 {x - w * .3:.0f} {150 - h}H{x + w * .3:.0f}Q{x + w * .3:.0f} 120 {x + w} 150Z", "#0c1e16") + line(f"M{x} {168 - h}Q{x + s * 40} {150 - h} {x + s * 84} {162 - h}M{x} {150 - h}Q{x - s * 24} {130 - h} {x - s * 60} {140 - h}", "#0c1e16", 8)
        return out + "".join(line(f"M{x + s * d} {q - h}q{-s * 3} {l * .5:.0f} 0 {l}", "#3a6a44", 3, opacity=0.8) for d, q, l in [(28, 154, 34), (42, 154, 48), (58, 156, 30), (74, 160, 42), (-28, 138, 30), (-46, 138, 44)])
    body += cypress(70, 38, 150, 1) + cypress(572, 40, 156, -1) + ridge(12, 132, 5, "#16301e", 16)
    body += box(0, 140, 640, 70, "url(#water)") + "".join(oval(320, y, w, 2.6, "#eaf4b0", opacity=o) for y, w, o in [(146, 44, .8), (153, 34, .6), (160, 50, .4), (188, 60, .3)])
    # It has only got its eyes out.
    body += path("M250 176Q256 138 292 136Q320 126 348 136Q384 138 390 176Z", "#1c3c20") + "".join(line(f"M{x} {y}q{d} -14 {d * 2} -24", "#4a8a3c", 4) for x, y, d in [(266, 150, -4), (282, 140, -2), (300, 134, 1), (322, 131, 2), (344, 136, 3), (362, 142, 4), (376, 154, 5)])
    for x in (296, 344):
        body += circle(x, 156, 32, "url(#eye)") + oval(x, 156, 12, 10, "#eaff8a") + oval(x, 156, 3.4, 9, "#16240a")
    body += oval(320, 177, 92, 6, "#0c2416") + oval(320, 178, 116, 9, "none", stroke="#9ac86a", stroke_width=1.6, opacity=0.6) + oval(320, 180, 150, 14, "none", stroke="#9ac86a", stroke_width=1.2, opacity=0.35)
    def lily(x, y, k, flower=False):
        return group(path("M0 0L30 -6Q26 10 0 10Q-32 10 -32 0Q-32 -10 0 -10Q16 -10 24 -8Z", "#6ab04a") + (around(7, path("M0 0Q-5 -9 0 -17Q5 -9 0 0Z", "#ffb0d8")) + circle(0, 0, 4, "#ffe08a") if flower else ""), x, y, k=k)
    body += lily(452, 182, 1.3) + lily(176, 180, 1.45) + lily(236, 194, 0.8, True) + lily(520, 168, 0.8, True) + lily(104, 166, 0.7)
    # The jar, and the frog who will not say.
    body += box(158, 128, 36, 50, "url(#jar)", 6, stroke="#eaffd8", stroke_width=1.6) + "".join(group(box(-5, -16, 10, 32, "url(#pickle)", 5) + "".join(circle(a, b, 1.1, "#d8f08a") for a, b in [(-2, -8), (2, -1), (-1, 7)]), x, y, t) for x, y, t in [(168, 156, -8), (178, 158, 4), (187, 155, 12)]) + box(155, 120, 42, 10, "#d8a43c", 3)
    frog = path("M-22 10Q-26 -8 -8 -14Q0 -18 8 -14Q26 -8 22 10Q10 14 0 14Q-10 14 -22 10Z", "#8ad04a") + path("M-10 12Q-10 -2 0 -2Q10 -2 10 12Z", "#e8ffb0") + both(circle(9, -17, 6.5, "#8ad04a") + circle(9, -18, 4.4, "#fff6c0") + oval(9, -18, 3, 1.4, "#16240a") + oval(20, 12, 9, 4, "#6ab038")) + line("M-7 -8Q0 -4 7 -8", "#2a5a1c", 1.8)
    body += group(frog, 450, 168, k=1.15)
    body += "".join(reed(x, 204, h, l, "#2a5a2c", "#7a4a24") for x, h, l in [(20, 110, 6), (40, 84, -6), (58, 124, 10), (590, 118, -8), (610, 88, 6), (628, 128, -10), (556, 74, -4), (88, 70, 8)])
    save("goobler_swamp_thing", defs, body + dots(7, 26, ["#eaff8a"], (30, 30, 610, 160), (1, 1.6, 2.2)))


def geyser_hot_spring_monkey():
    """Shoulder Deep: the water is perfect, the towel is folded."""
    defs = (grad("sky", [(0, "#1c3a5c", 1), (0.6, "#6a94b4", 1), (1, "#d0e4ee", 1)]) + grad("spring", [(0, "#8af0e8", 1), (1, "#1c8a9c", 1)]) + grad("rock", [(0, "#8a94a4", 1), (1, "#38424e", 1)]) + grad("cedar", [(0, "#a8602c", 1), (0.4, "#f0b46a", 1), (1, "#a05a28", 1)], 0, 0, 1, 0)
            + ball("fruit", "#ffe0a0", "#ff9a2c", "#c85a10") + glow("lamp", "#ffd88a", 1.0) + grad("steam", [(0, "#ffffff", 0), (0.6, "#ffffff", 0.6), (1, "#ffffff", 0.15)]))
    body = peak(130, 130, 130, 104, "#7a98b4", "#5a7a9a", "#ffffff") + peak(520, 130, 150, 116, "#7a98b4", "#5a7a9a", "#ffffff") + peak(330, 130, 120, 76, "#8aa8c2", "#6a8aa8", "#ffffff")
    body += land([(80, 124), (200, 132), (320, 126), (460, 132), (570, 122)], "#e8f2f8") + "".join(pine(x, y, h, "#24505a", "#ffffff") for x, y, h in [(26, 146, 90), (74, 140, 66), (120, 142, 78), (520, 142, 74), (566, 140, 62), (612, 148, 94)])
    # Pool, ringed with snowy stones.
    body += land([(60, 150), (320, 142), (580, 150)], "#f8fcff") + oval(320, 172, 214, 34, "url(#rock)") + oval(320, 172, 196, 27, "url(#spring)") + "".join(oval(x, y, a, 2, "#e0fffa", opacity=0.8) for x, y, a in [(230, 164, 22), (400, 160, 26), (420, 184, 30), (210, 184, 24), (320, 192, 34)])
    r = random.Random(8)
    for i in range(24):
        a = math.tau * i / 24
        x, y, s = 320 + math.cos(a) * 208, 172 + math.sin(a) * 31, r.uniform(13, 20)
        body += oval(x, y, s, s * .66, "url(#rock)") + (path(f"M{x - s * .9:.0f} {y - 1:.0f}Q{x - s * .6:.0f} {y - s * .85:.0f} {x:.0f} {y - s * .8:.0f}Q{x + s * .6:.0f} {y - s * .85:.0f} {x + s * .9:.0f} {y - 1:.0f}Q{x:.0f} {y - s * .3:.0f} {x - s * .9:.0f} {y - 1:.0f}Z", "#ffffff") if math.sin(a) < 0.7 else "")
    # A stone lantern on each side.
    for x in (140, 500):
        body += circle(x, 104, 54, "url(#lamp)") + box(x - 5, 118, 10, 30, "url(#rock)") + box(x - 15, 112, 30, 7, "url(#rock)", 2) + box(x - 11, 95, 22, 18, "#ffe8a8") + box(x - 11, 95, 4, 18, "#4a5462") + box(x + 7, 95, 4, 18, "#4a5462") + path(f"M{x - 24} 96Q{x - 8} 88 {x - 6} 80H{x + 6}Q{x + 8} 88 {x + 24} 96Z", "url(#rock)") + path(f"M{x - 22} 93Q{x - 8} 82 {x - 6} 78H{x + 6}Q{x + 8} 82 {x + 22} 93Q{x} 86 {x - 22} 93Z", "#ffffff")
    # The tub, full of fruit, a towel on the rim.
    body += oval(320, 178, 62, 9, "#1c7a8a", opacity=0.6) + "".join(circle(x, y, 13, "url(#fruit)") + path(f"M{x} {y - 12}q6 -8 13 -5q-4 8 -13 5z", "#4a9a3c") for x, y in [(288, 122), (312, 114), (338, 116), (358, 124), (324, 126), (300, 128)])
    body += path("M264 126H376L366 178Q320 188 274 178Z", "url(#cedar)") + "".join(line(f"M{x} 126L{320 + (x - 320) * .84:.0f} 182", "#8a4e20", 1.5, opacity=0.7) for x in range(280, 372, 16)) + path("M265 136H375L373 143H267Z M270 164H370L368 171H272Z", "#d8a040") + oval(320, 126, 56, 5, "none", stroke="#ffd8a0", stroke_width=2.5)
    body += path("M334 122H368V152Q351 158 334 152Z", "#ffffff") + line("M334 144H368M334 148H368", "#e8503c", 2.4)
    body += "".join(circle(x, y, 9, "url(#fruit)") + oval(x, y + 9, 13, 2, "#e0fffa", opacity=0.8) for x, y in [(236, 172), (420, 170), (398, 186)])
    body += "".join(line(f"M{x} {y}q-14 -16 0 -32q14 -16 0 -34q-10 -14 2 -28", "url(#steam)", w) for x, y, w in [(262, 118, 9), (300, 96, 12), (342, 94, 12), (384, 116, 9), (212, 146, 8), (430, 146, 8)])
    save("geyser_hot_spring_monkey", defs, body + flakes(6, 90))


def sharkbite_bone_shark():
    """The Fossil Bed: extinct is such a strong word."""
    defs = (grad("sky", [(0, "#d8a868", 1), (1, "#5a3428", 1)]) + grad("bone", [(0, "#fffaf0", 1), (1, "#c8b494", 1)]) + glow("eye", "#ffb03a", 1.0) + ball("shell", "#f0dcc0", "#b89474", "#6a4a3a"))
    r = random.Random(3)
    body = ""
    for y, c, a in [(-4, "#7aa8b0", 3), (16, "#8a5a34", 5), (40, "#c08a50", 6), (70, "#a06a42", 6), (102, "#8a5438", 7), (136, "#6e4030", 6), (168, "#52302a", 5)]:
        body += land([(x, y + r.uniform(-a, a)) for x in range(40, 640, 70)], c) + "".join(oval(r.uniform(0, 640), y + r.uniform(12, 26), r.uniform(4, 12), r.uniform(1.5, 3.5), "#2a1814", opacity=0.22) for _ in range(12))
    # The cut where they are digging, chalked in a grid.
    body += blob([(100, 60), (200, 36), (330, 32), (470, 36), (560, 66), (566, 130), (500, 174), (330, 182), (160, 176), (92, 130)], "#3a2220") + blob([(108, 66), (200, 44), (330, 40), (468, 44), (550, 72), (556, 128), (494, 166), (330, 174), (164, 168), (100, 126)], "#946040")
    body += "".join(line(f"M{x} 42V172", "#fff0d0", 1, opacity=0.35, stroke_dasharray="5 5") for x in (200, 280, 360, 440)) + line("M104 86H554M100 130H552", "#fff0d0", 1, opacity=0.35, stroke_dasharray="5 5")
    # The shark: spine, ribs, tail and a grin.
    pts = [(196, 98), (250, 90), (310, 90), (370, 98), (430, 108), (484, 104)]
    sk = "".join(line(f"M{x} {y}Q{x - 16} {y + 22} {x - 4} {y + h}", "url(#bone)", 4.5) for x, y, h in [(262, 90, 52), (282, 89, 56), (302, 90, 54), (322, 91, 48), (342, 94, 40), (362, 97, 30), (382, 100, 20)])
    sk += line("M196 98C250 86 310 86 370 98S450 112 484 104", "#c8b494", 5) + "".join(group(box(-4.5, -s, 9, 2 * s, "url(#bone)", 3), x, y, t) for x, y, t, s in [(248, 91, -6, 8), (264, 89, -3, 8), (280, 88.500, 0, 8), (296, 88.5, 2, 8), (312, 89.5, 4, 8), (328, 91, 7, 7.5), (344, 93.5, 9, 7), (360, 96, 10, 6.5), (376, 99, 11, 6), (392, 102, 11, 5.5), (408, 105, 9, 5), (424, 107.5, 6, 4.5), (440, 108.5, 0, 4), (456, 108, -5, 4), (471, 106, -8, 3.5)])
    sk += "".join(line(d, "url(#bone)", 4) for d in ["M292 82Q306 60 326 48", "M302 82Q316 64 332 56", "M312 82Q324 70 338 64", "M484 104Q506 80 530 56", "M484 104Q508 90 528 74", "M484 106Q498 124 516 138", "M484 106Q502 116 520 122", "M262 140Q280 156 306 162", "M256 142Q268 160 288 170"])
    sk += path("M232 78Q196 60 150 84Q128 96 118 112Q150 112 170 118Q206 126 240 112Z", "url(#bone)", stroke="#8a6448", stroke_width=1.4) + path("M140 126Q170 134 204 130L238 120Q230 146 196 152Q160 154 140 126Z", "url(#bone)", stroke="#8a6448", stroke_width=1.4)
    sk += "".join(path(f"M{x} {y}l4.500 {h}l5 {-h}z", "#ffffff", stroke="#8a6448", stroke_width=0.6) for x, y, h in [(136, 111, 10), (147, 111, 12), (158, 113, 13), (169, 115, 13), (180, 116, 12), (191, 117, 11), (202, 116, 10)]) + "".join(path(f"M{x} {y}l4 -9l4.5 9z", "#ffffff", stroke="#8a6448", stroke_width=0.6) for x, y in [(152, 131), (163, 133), (174, 134), (185, 134), (196, 132)])
    sk += oval(194, 91, 14, 11, "#2a1410") + circle(194, 91, 28, "url(#eye)") + circle(194, 91, 5, "#ffe08a") + oval(150, 97, 4, 2.6, "#2a1410")
    body += group(sk, 16, 4)
    def ammonite(x, y, s, t):
        d = "M" + "L".join(f"{math.cos(a * .5) * s * (a / 32):.1f} {math.sin(a * .5) * s * (a / 32):.1f}" for a in range(2, 33))
        return group(circle(0, 0, s, "url(#shell)") + line(d, "#5a3a2c", s * .1) + "".join(line(f"M{math.cos(b) * s * .7:.1f} {math.sin(b) * s * .7:.1f}L{math.cos(b) * s * .96:.1f} {math.sin(b) * s * .96:.1f}", "#5a3a2c", 1) for b in [math.tau * i / 18 for i in range(18)]), x, y, t)
    body += ammonite(56, 150, 22, 20) + ammonite(598, 96, 19, 80) + ammonite(420, 152, 14, 140) + ammonite(38, 74, 12, 0) + ammonite(588, 176, 13, 60)
    # Brush, tag and one peg pulled out from below.
    body += group(box(-4, -40, 8, 42, "#d8a04a", 3) + box(-9, 0, 18, 9, "#b8c0c8", 1) + path("M-9 9H9L11 28Q0 24 -11 28Z", "#4a3028"), 468, 70, 62) + group(path("M-18 -10H12L22 0L12 10H-18Z", "#fff6dc", stroke="#8a6448", stroke_width=1) + circle(14, 0, 2, "#8a6448") + line("M-12 -3H6M-12 3H2", "#8a6448", 1.5), 372, 150, -8)
    save("sharkbite_bone_shark", defs, body)


def regolith_bone_digger():
    """Gallery Nine: the star exhibit steps down at night, by the prints."""
    defs = (grad("sky", [(0, "#2a2a24", 1), (0.7, "#6a5c40", 1), (1, "#a08850", 1)]) + grad("bone", [(0, "#fffaec", 1), (1, "#b8a07a", 1)]) + grad("beam", [(0, "#ffe8a8", 0.8), (1, "#ffe8a8", 0)]) + grad("floor", [(0, "#8a6a40", 1), (1, "#2a2018", 1)]) + grad("gold", [(0, "#ffe9a6", 1), (1, "#a8742a", 1)]) + grad("wall", [(0, "#4a4434", 1), (1, "#3a3428", 1)]) + glow("eye", "#ffb84a", 1.0) + grad("night", [(0, "#0c1428", 1), (1, "#3a4a78", 1)]))
    body = box(0, 0, 640, 146, "url(#wall)")
    for x in (70, 180, 460, 570):  # tall windows onto the night
        body += path(f"M{x - 28} 118V48Q{x - 28} 16 {x} 16Q{x + 28} 16 {x + 28} 48V118Z", "url(#night)", stroke="#8a7850", stroke_width=4) + line(f"M{x} 16V118M{x - 28} 56H{x + 28}M{x - 28} 88H{x + 28}", "#8a7850", 2) + dots(x, 9, ["#fff"], (x - 22, 30, x + 22, 112), (0.7, 1.2))
    body += box(0, 140, 640, 66, "url(#floor)") + box(0, 134, 640, 7, "#c8b080") + "".join(line(f"M{320 + (x - 320) * .8:.0f} 141L{320 + (x - 320) * 1.9:.0f} 200", "#2a2018", 1.4, opacity=0.35) for x in range(20, 640, 50))
    body += path("M280 0H360L470 176H170Z", "url(#beam)") + oval(320, 180, 160, 14, "#1a140c", opacity=0.5) + path("M176 176L186 156H454L464 176Z", "#e8dcc0") + box(172, 174, 296, 12, "#b8a888", 2) + box(290, 160, 60, 12, "url(#gold)", 2)
    # A great horned skeleton, all in profile.
    sk = line("M250 84Q300 58 356 70Q410 84 430 110Q452 134 500 128", "url(#bone)", 6)
    sk += "".join(group(box(-4, -8, 8, 13, "url(#bone)", 2.5) + path("M-3 -7L1 -19L4 -7Z", "url(#bone)"), x, y, t, k) for x, y, t, k in [(262, 79, -24, 1), (280, 71, -18, 1.1), (299, 66, -8, 1.2), (318, 64.5, 0, 1.25), (337, 66, 8, 1.25), (356, 70, 16, 1.2), (374, 76, 22, 1.1), (391, 83, 28, 1), (407, 92, 36, .9), (421, 102, 46, .8), (433, 113, 46, .7), (446, 123, 34, .6), (462, 129, 16, .5), (479, 130, 0, .45)])
    sk += "".join(line(f"M{x} {y}Q{x - 20} {y + 26} {x + 2} {y + h}", "url(#bone)", 4.6) for x, y, h in [(290, 74, 54), (306, 71, 58), (322, 70, 58), (338, 72, 52), (354, 76, 42)])
    for x, y in [(284, 82), (384, 84)]:
        sk += line(f"M{x} {y}L{x + 8} {y + 32}L{x - 2} {y + 66}", "url(#bone)", 8) + "".join(circle(a, b, 6, "url(#bone)") for a, b in [(x, y), (x + 8, y + 32), (x - 1, y + 64)]) + line(f"M{x - 14} 156H{x + 8}", "#d8c8a4", 6)
    sk += path("M264 66Q252 26 228 16Q234 40 228 52Q198 58 176 84Q164 92 150 90Q152 106 172 108L186 104Q210 112 246 104Q268 92 264 66Z", "url(#bone)", stroke="#7a6444", stroke_width=1.5) + path("M210 58Q196 34 172 26Q178 50 192 68Z M178 80Q170 66 158 62Q160 76 166 88Z", "#fffaec", stroke="#7a6444", stroke_width=1.2) + path("M180 112Q210 120 240 110L236 122Q204 130 180 112Z", "url(#bone)", stroke="#7a6444", stroke_width=1.2)
    sk += oval(212, 76, 10, 8, "#241a10") + circle(212, 76, 22, "url(#eye)") + circle(212, 76, 3.6, "#ffe08a") + oval(240, 50, 6, 10, "#241a10", opacity=0.5)
    body += sk
    body += line("M388 140Q400 148 402 156", "#c83a2c", 1.6) + group(path("M-9 -14H9V14H-9Z", "#fff6dc", stroke="#8a6448", stroke_width=1) + line("M-5 -6H5M-5 0H5M-5 6H2", "#8a6448", 1.4), 403, 166, -8)
    for x in (112, 528):
        body += box(x - 2.5, 150, 5, 36, "url(#gold)", 2) + circle(x, 149, 5, "url(#gold)") + oval(x, 187, 11, 3, "url(#gold)")
    body += line("M112 156Q60 184 10 158M528 156Q580 184 630 158", "#a8303c", 5) + line("M112 156Q124 178 148 186L176 192", "#a8303c", 5)
    # Big three-toed prints lead away from the plinth.
    body += "".join(group(both(path("M3 0Q12 -6 13 -15Q5 -12 0 -3Z", "#2a2018")) + path("M-4 4Q-4 -14 0 -20Q4 -14 4 4Z", "#2a2018"), x, y, t, k, opacity=0.6) for x, y, t, k in [(498, 190, 70, .8), (548, 180, 76, .7), (592, 190, 80, .7)])
    save("regolith_bone_digger", defs, body)


BANNERS = (accretor_sunken_temple, capcom_captains_table, drydock_whale_fall, photon_anglers_light, salvor_kraken_hook,
           klaxon_foghorn, goobler_swamp_thing, geyser_hot_spring_monkey, sharkbite_bone_shark, regolith_bone_digger)
