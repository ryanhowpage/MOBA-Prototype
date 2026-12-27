"""Deep Space banners: ice, stone and snow. The rules at the top of build.py and skins.py hold."""
import math
import random

from build import glow, grad, save, stars
from scenery import *
from skins import ball, bolt, box, circle, cloud, group, line, oval, path, poly, ridge, spark

NIGHT_SNOW = [(0, "#0c1c44", 1), (0.6, "#2c5c9c", 1), (1, "#a8d4f0", 1)]


def albedo_ice_palace():
    """The Frozen Hall: a whole palace, kept under glass."""
    defs = (grad("sky", NIGHT_SNOW) + glow("halo", "#c8ecff", 0.9) + ball("glass", "#e8f8ff", "#6ab0e0", "#1c4a8c", 0.35, 0.25) + grad("ice", [(0, "#ffffff", 1), (0.5, "#a8dcf8", 1), (1, "#3a80c0", 1)]) + grad("side", [(0, "#a8d8f4", 1), (1, "#2a64a8", 1)])
            + grad("base", [(0, "#e8f0f8", 1), (0.5, "#8aa4c4", 1), (1, "#38507a", 1)]))
    body = stars(14, 70) + circle(320, 96, 230, "url(#halo)", opacity=0.7)
    for x, h, w in [(40, 96, 16), (74, 130, 18), (112, 84, 14), (146, 60, 11), (600, 100, 16), (566, 134, 18), (528, 88, 14), (494, 62, 11)]:
        t = (x - 320) * 0.03
        body += group(path(f"M0 {-h}L{w} {-h * .7:.0f}L{w * .8:.0f} 0H0Z", "url(#side)") + path(f"M0 {-h}L{-w} {-h * .66:.0f}L{-w * .8:.0f} 0H0Z", "url(#ice)"), x, 184, t)
    body += land([(90, 176), (230, 182), (320, 178), (420, 182), (550, 176)], "#f0f8ff")
    # The globe and what it keeps.
    body += circle(320, 90, 86, "url(#glass)") + path("M242 126Q320 104 398 126Q376 172 320 176Q264 172 242 126Z", "#f4faff")
    def tower(x, base, w, h, roof):
        return box(x - w / 2, base - h, w / 2, h, "url(#ice)") + box(x, base - h, w / 2, h, "url(#side)") + path(f"M{x - w * .7} {base - h}L{x} {base - h - roof}V{base - h}Z", "#ffffff") + path(f"M{x + w * .7} {base - h}L{x} {base - h - roof}V{base - h}Z", "#7ab8e4") + box(x - 1.5, base - h * .7, 3, 8, "#fff0b8", 1.5)
    body += tower(272, 124, 15, 30, 24) + tower(368, 124, 15, 30, 24) + tower(294, 122, 17, 46, 32) + tower(346, 122, 17, 46, 32) + tower(320, 124, 26, 56, 46) + box(262, 104, 116, 24, "url(#ice)") + "".join(path(f"M{x} 104v-7h6v7z", "#fff") for x in range(264, 376, 12))
    body += path("M308 128V112Q308 100 320 100Q332 100 332 112V128Z", "#1c4a8c") + path("M312 128V113Q312 104 320 104Q328 104 328 113V128Z", "#fff0b8") + spark(320, 18, 9)
    body += dots(3, 60, ["#ffffff"], (262, 24, 378, 150), (0.9, 1.4, 2.1), 0.7) + circle(320, 90, 86, "none", stroke="#ffffff", stroke_width=3, opacity=0.8) + path("M254 74Q262 38 296 22", "none", stroke="#ffffff", stroke_width=7, stroke_linecap="round", opacity=0.75) + circle(250, 92, 3.5, "#fff", opacity=0.8)
    body += path("M256 160H384L400 186H240Z", "url(#base)") + box(232, 184, 176, 12, "url(#base)", 4) + box(256, 158, 128, 4, "#ffffff", 2) + group(around(6, line("M0 0V-10M-3 -7L0 -4L3 -7", "#ffffff", 1.6)), 320, 173)
    save("albedo_ice_palace", defs, body + flakes(21, 70))


def comet_ice_serpent():
    """Here Be Serpents: the corner of the map nobody filled in."""
    defs = (grad("sky", [(0, "#f0dcae", 1), (0.6, "#e0c48c", 1), (1, "#b8905a", 1)]) + grad("scale", [(0, "#8ae4ff", 1), (0.5, "#2a8ad0", 1), (1, "#0c3a7c", 1)]) + grad("frost", [(0, "#ffffff", 0.9), (1, "#8ad8ff", 0)]) + glow("edge", "#7a4a20", 0.5))
    ink = "#6a4422"
    body = circle(0, 0, 150, "url(#edge)") + circle(640, 200, 170, "url(#edge)") + circle(640, 0, 110, "url(#edge)") + circle(0, 200, 120, "url(#edge)")
    body += "".join(line(f"M{x} 0V200", ink, 0.8, opacity=0.3) for x in range(40, 640, 80)) + "".join(line(f"M0 {y}H640", ink, 0.8, opacity=0.3) for y in (20, 100, 180))
    coast = [(-20, 40), (40, 34), (78, 52), (70, 82), (104, 100), (90, 134), (50, 146), (58, 178), (20, 215), (-30, 200)]
    body += blob(coast, "#c8a468", stroke=ink, stroke_width=2.2) + "".join(path(curve([(x + d, y) for x, y in coast[1:-1]]), stroke=ink, stroke_width=1, opacity=o) for d, o in [(8, .5), (15, .3)])
    body += "".join(path(f"M{x - 9} {y}L{x} {y - 15}L{x + 9} {y}M{x} {y - 15}L{x + 3} {y - 6}", "none", stroke=ink, stroke_width=1.8, stroke_linejoin="round") for x, y in [(24, 78), (40, 84), (30, 116), (48, 122), (18, 160)])
    # Compass rose.
    rose = circle(0, 0, 36, "none", stroke=ink, stroke_width=1.6) + circle(0, 0, 31, "none", stroke=ink, stroke_width=0.8) + around(4, path("M0 0L-6 -10L0 -26Z", "#a8783c") + path("M0 0L6 -10L0 -26Z", ink), 45) + around(4, path("M0 0L-8 -10L0 -46Z", "#f8ecc8", stroke=ink, stroke_width=1) + path("M0 0L8 -10L0 -46Z", "#a8342a", stroke=ink, stroke_width=1))
    body += group(rose, 562, 66, 0, 1.05)
    # The serpent goes in and out of the paper.
    def hump(x, y, w, h, thick):
        out = path(f"M{x - w} {y}C{x - w} {y - h * 1.35:.0f} {x + w} {y - h * 1.35:.0f} {x + w} {y}H{x + w - thick}C{x + w - thick} {y - h * .85:.0f} {x - w + thick} {y - h * .85:.0f} {x - w + thick} {y}Z", "url(#scale)", stroke="#0c3a7c", stroke_width=1.5)
        for i in range(1, 8):
            a = math.pi * i / 8
            px, py = x - math.cos(a) * w * .93, y - math.sin(a) * h * .98
            out += group(path("M-6 3L0 -16L6 3Z", "#d8f8ff", stroke="#0c3a7c", stroke_width=0.8), px, py, (i - 4) * 19)
        return out
    body += hump(410, 156, 34, 62, 18) + hump(324, 160, 44, 90, 25)
    body += path("M462 160Q470 120 500 118Q522 110 528 90Q540 118 516 134Q490 140 482 160Z", "url(#scale)", stroke="#0c3a7c", stroke_width=1.5) + path("M528 96Q552 88 556 72Q560 98 536 112Q520 116 528 96Z", "#d8f8ff", stroke="#0c3a7c", stroke_width=1)
    body += path("M264 164Q276 100 232 84L214 66Q190 58 168 74Q150 82 140 98Q154 104 176 102L160 114Q186 122 208 110Q236 120 232 164Z", "url(#scale)", stroke="#0c3a7c", stroke_width=1.5)
    body += path("M210 66Q214 40 238 26Q232 46 238 58Q252 46 268 48Q250 60 246 76Q262 74 274 84Q254 86 244 96Z", "#d8f8ff", stroke="#0c3a7c", stroke_width=1.2) + circle(190, 80, 6.5, "#fff6c0") + circle(188, 80, 3, "#0c1c3a") + line("M182 71L199 75", "#0c3a7c", 3) + oval(150, 92, 2.4, 1.6, "#0c1c3a") + "".join(path(f"M{x} 102l3 8l4 -8z", "#fff") for x in (152, 162, 171))
    body += line("M146 100Q124 104 116 92M150 104Q130 118 118 112", "#2a8ad0", 2) + "".join(leaf(x, y, 15, t, "#a8e8ff", "#2a8ad0") for x, y, t in [(250, 122, 160), (254, 140, 170), (246, 106, 150)])
    body += "".join(line(f"M{x} {y}q10 -9 20 0t20 0t20 0", "#2a6ab0", 2.6) for x, y in [(222, 166), (350, 164), (432, 164), (270, 178), (400, 180), (480, 172), (180, 184), (330, 192)])
    # A ship that has read the map.
    ship = path("M-20 0Q0 6 22 -2L16 12H-14Z", "#8a5a30", stroke=ink, stroke_width=1.4) + line("M-6 2V-28M8 1V-22", ink, 1.8) + path("M-14 -24Q-2 -20 0 -8H-14Q-10 -16 -14 -24ZM2 -19Q14 -16 15 -5H3Q6 -12 2 -19Z", "#f8ecc8", stroke=ink, stroke_width=1.2)
    body += group(ship, 122, 172, 5, 1.05) + line("M146 168Q190 150 210 136", "#a8342a", 1.8, stroke_dasharray="4 5")
    save("comet_ice_serpent", defs, body + dots(9, 40, [ink], sizes=(0.6, 1), low=0.1))


def rime_frozen_knight():
    """The Winter Gate: the guard is still at his post, in a way."""
    defs = (grad("sky", [(0, "#0c1a3c", 1), (0.6, "#26548c", 1), (1, "#8ac4e8", 1)]) + grad("ice", [(0, "#e8faff", 0.4), (0.5, "#7ac8f0", 0.2), (1, "#2a78c0", 0.45)], 0, 0, 1, 1) + grad("steel", [(0, "#f4f8ff", 1), (0.5, "#9aacc8", 1), (1, "#3c4c70", 1)], 0, 0, 1, 1)
            + grad("stone", [(0, "#7a90b4", 1), (1, "#2a3a60", 1)]) + glow("visor", "#9af0ff", 1.0) + grad("icicle", [(0, "#ffffff", 1), (1, "#8ad4f8", 0.5)]) + grad("dark", [(0, "#060c20", 1), (1, "#1a3464", 1)]))
    r = random.Random(17)
    body = stars(41, 60) + ridge(8, 130, 18, "#1c3c6c", 50)
    # A gatehouse arch with the winter hanging from it.
    body += box(150, 0, 340, 200, "url(#stone)") + "".join(box(150 + i * 34 + (j % 2) * 17, j * 17, 31, 14, r.choice(["#8aa0c4", "#5a7098", "#6a82aa"]), 1.5, opacity=0.5) for j in range(12) for i in range(10) if i * 34 + (j % 2) * 17 + 31 < 340)
    body += path("M206 200V96Q206 14 320 14Q434 14 434 96V200Z", "#4a6088") + path("M220 200V98Q220 28 320 28Q420 28 420 98V200Z", "url(#dark)") + circle(320, 104, 120, "url(#visor)", opacity=0.4)
    body += "".join(path(f"M{x - w} {y}H{x + w}L{x} {y + h}Z", "url(#icicle)") for x, y, w, h in [(236, 66, 6, 44), (250, 50, 5, 26), (264, 42, 7, 50), (280, 35, 5, 22), (360, 35, 5, 24), (376, 42, 7, 46), (390, 50, 5, 30), (404, 66, 6, 48), (168, 0, 7, 40), (186, 0, 5, 24), (470, 0, 7, 44), (452, 0, 5, 26)])
    for x in (150, 490):
        body += box(x - 26, 40, 52, 160, "url(#stone)") + "".join(box(x - 26, y, 52, 1.6, "#2a3a60", opacity=0.7) for y in range(56, 200, 17)) + box(x - 32, 30, 64, 12, "#8aa0c4", 2) + path(f"M{x - 34} 31Q{x} 14 {x + 34} 31Z", "#ffffff") + "".join(path(f"M{x + a - 4} 41h8l-4 {h}z", "url(#icicle)") for a, h in [(-24, 22), (-12, 13), (4, 26), (18, 16)])
    # Helm, shield and sword, inside one clear block.
    kn = box(-3.5, -34, 7, 96, "url(#steel)") + path("M-3.5 62H3.5L0 74Z", "#dfe8f8") + box(-20, -40, 40, 7, "url(#steel)", 3) + box(-3, -60, 6, 20, "#3a5a94", 2) + circle(0, -64, 6, "url(#steel)")
    helm = path("M-32 34V-6Q-32 -42 0 -46Q32 -42 32 -6V34Q16 46 0 50Q-16 46 -32 34Z", "url(#steel)", stroke="#2c3c60", stroke_width=1.6) + path("M-28 -4H28L24 8H-24Z", "#0a1430") + line("M0 -45V50", "#2c3c60", 2.4) + line("M0 -45V-6", "#ffffff", 1.2) + "".join(circle(s * x, y, 1.9, "#0a1430") for s in (-1, 1) for x in (9, 17) for y in (18, 26, 34))
    helm += circle(-13, 2, 15, "url(#visor)") + circle(13, 2, 15, "url(#visor)") + box(-20, 0, 14, 4, "#d8fbff", 2) + box(6, 0, 14, 4, "#d8fbff", 2) + path("M0 -46Q-6 -70 -34 -72Q-20 -58 -26 -44Q-14 -52 0 -46Z", "#5ab8f0")
    body += group(kn, 366, 112, 14, 1.0) + group(helm, 308, 108, 0, 1.05)
    body += path("M250 194L242 62L282 26L372 32L404 76L396 194Z", "url(#ice)", stroke="#d8f4ff", stroke_width=2) + path("M242 62L282 26L372 32L404 76L356 66L288 70Z", "#ffffff", opacity=0.3) + line("M288 70L250 194M356 66L396 194M242 62L288 70L356 66L404 76", "#ffffff", 1.8, opacity=0.7) + line("M262 92L270 150M268 86L272 110M380 92L384 130", "#ffffff", 3.4, opacity=0.6)
    body += land([(60, 176), (170, 184), (260, 190), (390, 190), (480, 184), (580, 174)], "#f4faff") + "".join(path(f"M{x} 196L{x + d} {196 - h}L{x + 15} 196Z", "url(#icicle)") for x, d, h in [(232, 2, 34), (222, -4, 20), (398, 14, 38), (412, 20, 20)])
    save("rime_frozen_knight", defs, body + flakes(13, 100))


def summit_snow_leopard():
    """Above The Clouds: ten years of climbing, and it was here first."""
    defs = (grad("sky", [(0, "#1c3a7c", 1), (0.5, "#7aa8dc", 1), (1, "#ffe0d0", 1)]) + grad("cloud", [(0, "#ffffff", 1), (1, "#b8cce8", 1)]) + glow("sun", "#fff4d0", 0.9) + grad("rock", [(0, "#8a9ab8", 1), (1, "#4a5a80", 1)]) + grad("fur", [(0, "#ffffff", 1), (1, "#c0cce0", 1)]))
    body = circle(500, 110, 200, "url(#sun)") + stars(19, 24)
    body += peak(90, 190, 110, 100, "#a8bcdc", "#8098c0", "#ffffff") + peak(560, 190, 130, 118, "#a8bcdc", "#8098c0", "#ffffff") + peak(210, 200, 90, 78, "#94aace", "#7088b4", "#ffffff")
    body += "".join(cloud(x, y, k, "#d0e0f4", .9) for x, y, k in [(30, 158, 1.2), (160, 160, 1.0), (500, 160, 1.3), (620, 156, 1.2)])
    # The summit, a ledge, and a rope that stops short.
    top = path("M196 210L252 128L276 116L300 66L322 24L344 58L352 82L386 100L410 142L452 210Z", "url(#rock)") + path("M322 24L344 58L352 82L386 100L410 142L452 210H360L340 150L350 116L326 84Z", "#3a4a70") + path("M322 24L344 58L350 78L336 72L328 88L316 70L304 84L296 74Z", "#ffffff") + path("M252 128L276 116L290 90L346 96L386 100L394 114Q360 108 330 116Q290 124 252 128Z", "#ffffff") + path("M410 142L418 156L398 150L380 166L372 150Z M236 152L252 142L262 160L246 170L226 168Z", "#ffffff", opacity=0.85)
    top += line("M322 24V-6", "#3a3030", 2.6) + path("M322 -8L352 -1L322 7Z", "#e8503c")
    top += line("M210 196Q232 170 246 146Q252 134 258 128", "#ffb03a", 2.6) + "".join(circle(x, y, 2.6, "#d8e0f0", stroke="#3a4a70", stroke_width=1) for x, y in [(222, 180), (242, 152), (258, 128)])
    # All you get to see: a tail, an ear, two eyes.
    top += path("M286 104Q290 84 318 82Q352 80 366 98Q360 106 330 107Q300 110 286 104Z", "url(#fur)") + "".join(oval(x, y, 3.4, 2.4, "none", stroke="#5a6480", stroke_width=1.6) for x, y in [(330, 90), (341, 94), (352, 97), (334, 100), (322, 97)])
    top += path("M284 98Q282 82 288 72L296 79Q302 77 308 79L317 72Q322 84 318 98Q302 110 284 98Z", "url(#fur)", stroke="#8a98b4", stroke_width=1) + "".join(oval(x, 90, 3.4, 2.8, "#7af0e0") + oval(x, 90, 1, 2.4, "#10182c") for x in (294, 308)) + path("M298 97h6l-3 3.500z", "#d88a94") + "".join(circle(x, y, 1.1, "#5a6480") for x, y in [(297, 82), (301, 80), (305, 82)])
    top += line("M360 98Q384 98 388 122Q390 148 374 152Q360 152 364 140", "#8a98b4", 12) + line("M360 98Q384 98 388 122Q390 148 374 152Q360 152 364 140", "#f0f4fc", 9.5) + "".join(line(f"M{x - a} {y - b}L{x + a} {y + b}", "#5a6480", 2.8) for x, y, a, b in [(380, 106, 4, -3), (387, 118, 5, -1), (388, 131, 5, 1), (384, 143, 4, 4), (372, 151, 0, 4)])
    body += group(top, 0, 16)
    body += "".join(cloud(x, y, k, "url(#cloud)") for x, y, k in [(-6, 190, 1.5), (120, 194, 1.4), (240, 202, 1.1), (330, 208, 1.0), (424, 200, 1.2), (530, 194, 1.5), (640, 190, 1.4)])
    body += "".join(bird(*b) for b in [(150, 60, .5, "#24407c", -8), (178, 50, .4, "#24407c", 6), (470, 46, .45, "#24407c", 8)])
    save("summit_snow_leopard", defs, body + flakes(2, 40))


def vesper_winter_sniper():
    """White Birches: hold it, let half out, wait."""
    defs = (grad("sky", [(0, "#8ab0d0", 1), (0.6, "#c8dcec", 1), (1, "#f4f8fc", 1)]) + grad("bark", [(0, "#c0ccd8", 1), (0.3, "#ffffff", 1), (1, "#a0b0c4", 1)], 0, 0, 1, 0) + ball("scope", "#ffffff", "#d0ecff", "#88bce4", 0.5, 0.5) + grad("ring", [(0, "#5a6a84", 1), (1, "#141c2c", 1)]) + glow("breath", "#ffffff", 0.9))
    r = random.Random(20)
    def birch(x, w, k=1.0, lean=0, o=1.0):
        out = box(-w / 2, -14, w, 230, "url(#bark)")
        for _ in range(int(9 * k) + 3):
            y, side = r.uniform(0, 190), r.choice([-1, 1])
            out += path(f"M{side * w / 2:.1f} {y:.0f}L{side * w * r.uniform(-.1, .25):.1f} {y + 1.5:.1f}L{side * w / 2:.1f} {y + r.uniform(3, 6):.1f}Z", "#2a3444")
        return group(out, x, 0, lean, opacity=o)
    body = "".join(birch(x, 7, .4, 0, .45) for x in range(14, 640, 29)) + land([(100, 142), (260, 148), (420, 142), (560, 148)], "#e4eef8") + "".join(birch(x, 14, .8, l, .85) for x, l in [(62, 1), (128, -2), (196, 1), (452, -1), (520, 2), (584, -1)])
    body += land([(80, 166), (220, 160), (330, 168), (450, 160), (570, 168)], "#ffffff")
    # What the scope sees: a stump, three hundred paces off, and one apple.
    body += circle(320, 98, 88, "#101828", opacity=0.3) + circle(320, 96, 84, "url(#ring)") + circle(320, 96, 74, "url(#scope)")
    body += "".join(box(x, y, w, h, "url(#bark)") + "".join(box(x, y + d, w * .4, 2.4, "#2a3444") for d in range(8, int(h), 17)) for x, y, w, h in [(268, 45, 9, 82), (286, 30, 6, 90), (356, 32, 7, 90), (374, 48, 9, 80)])
    body += path("M250 122Q290 114 324 120Q360 114 390 122Q376 166 320 170Q266 166 250 122Z", "#ffffff") + path("M304 124V106Q320 100 336 106V124Q342 130 346 132H294Q300 130 304 124Z", "#8a6a50") + oval(320, 106, 16, 5, "#e8c89c") + oval(320, 106, 9, 2.6, "none", stroke="#a87a54", stroke_width=1.2) + path("M300 108Q310 100 322 103Q314 107 300 108Z", "#fff")
    body += path("M320 88Q328 82 332 90Q333 102 324 105Q320 103 316 105Q307 102 308 90Q312 82 320 88Z", "#e02c30") + line("M320 88Q320 82 324 79", "#5a3a24", 1.8) + path("M322 82Q328 76 334 80Q330 85 322 82Z", "#4a9a3c") + oval(313, 92, 1.8, 3, "#ffb0a8")
    c = "#1c6ae0"
    body += line("M248 96H304M336 96H392M320 24V80M320 112V168", c, 1.8) + circle(320, 96, 1.8, c) + "".join(line(f"M{320 + s * d} 92V100M316 {96 + s * d}H324", c, 1.3) for s in (-1, 1) for d in (28, 40, 52, 64)) + circle(320, 96, 74, "none", stroke="#0c1424", stroke_width=5) + path("M262 70Q272 44 298 34", "none", stroke="#fff", stroke_width=5, stroke_linecap="round", opacity=0.8)
    # Hare prints lead behind a tree; the breath has not moved.
    body += "".join(oval(x, y, 3, 1.6, "#a8bcd4") + oval(x + 7, y - 2.5, 3, 1.6, "#a8bcd4") + oval(x + 13, y + 2, 4.4, 1.7, "#a8bcd4") for x, y in [(424, 186), (456, 180), (490, 176), (524, 176)])
    body += birch(26, 30, 1.6, 2) + birch(612, 32, 1.6, -2) + birch(166, 21, 1.2, -1) + birch(482, 20, 1.2, 1)
    body += "".join(oval(x, y, a, b, "url(#breath)", opacity=0.9) for x, y, a, b in [(222, 184, 64, 24), (200, 168, 40, 18), (250, 192, 50, 16)])
    save("vesper_winter_sniper", defs, body + flakes(27, 90))


def bivouac_mountain_yak():
    """The High Pass: tea first, then the mountain."""
    defs = (grad("sky", [(0, "#243a74", 1), (0.6, "#e08a7a", 1), (1, "#ffd8a0", 1)]) + glow("fire", "#ffb04a", 1.0) + ball("kettle", "#ffd0a0", "#c8743c", "#5a2814") + grad("tent", [(0, "#e8a03c", 1), (1, "#a8482a", 1)]) + grad("steam", [(0, "#ffffff", 0), (1, "#ffffff", 0.8)]) + grad("snow", [(0, "#ffffff", 1), (1, "#a8b8dc", 1)]))
    body = stars(6, 30) + peak(320, 150, 190, 138, "#7a84b4", "#4c5488", "#fff4ec", 0.42) + peak(110, 150, 150, 100, "#6a74a8", "#444c80", "#ffe8dc") + peak(540, 150, 150, 106, "#6a74a8", "#444c80", "#ffe8dc")
    body += land([(60, 142), (200, 152), (320, 146), (450, 152), (590, 140)], "url(#snow)")
    # Woven flags on one long line, with a cairn at each end.
    for x0, y0, x1, y1, sag in [(64, 30, 576, 24, 32)]:
        body += line(f"M{x0} {y0}Q320 {(y0 + y1) / 2 + sag * 2:.0f} {x1} {y1}", "#f8ecd0", 1.6)
        n = 21
        for i in range(1, n):
            t = i / n
            my = (y0 + y1) / 2 + sag * 2
            x, y = (1 - t) ** 2 * x0 + 2 * t * (1 - t) * 320 + t * t * x1, (1 - t) ** 2 * y0 + 2 * t * (1 - t) * my + t * t * y1
            c = ["#3a7ad8", "#ffffff", "#e0443a", "#3aa06a", "#ffc83a"][i % 5]
            body += group(path("M-9 0H9L10 18Q4 15 0 18Q-4 21 -8 18Z", c) + line("M-5 6H5M-5 10H5", "#4a3a4a", 1, opacity=0.4), x, y, (t - .5) * -26)
    for x in (64, 576):
        body += line(f"M{x} 150V18", "#5a3a2c", 5) + "".join(oval(x + d, y, w, 7, c) for d, y, w, c in [(0, 156, 28, "#5a6080"), (3, 146, 22, "#7a80a0"), (-2, 137, 17, "#646a8c"), (1, 129, 11, "#8a90b0")]) + circle(x, 17, 4, "#ffc83a")
    # The tent on one side, a yak bell on the other.
    body += path("M130 176L182 96L234 176Z", "url(#tent)") + path("M182 96L234 176H256L190 98Z", "#7a3020") + path("M182 106L166 176H198Z", "#3a1814") + path("M182 106L166 176H172L183 112Z", "#ffc890") + line("M182 96L122 180M190 98L264 178", "#f8ecd0", 1.2) + line("M140 162H168M197 162H226M150 146H170M196 146H215", "#ffe0a0", 2.4)
    body += group(path("M-14 -38Q0 -62 14 -38", "none", stroke="#a8342a", stroke_width=5) + path("M-9 -38H9Q12 -20 20 -4H-20Q-12 -20 -9 -38Z", "url(#kettle)") + box(-22, -6, 44, 6, "#8a4a24", 3) + circle(0, 4, 5, "#3a1a10") + line("M-12 -20Q0 -16 12 -20", "#ffe0b0", 2), 474, 172, 12, 1.05)
    # The kettle on its fire, dead center.
    body += circle(320, 160, 130, "url(#fire)") + line("M282 188L358 178M284 178L356 190", "#4a2818", 9) + flame(320, 184, 1.7) + flame(301, 184, 1.1) + flame(340, 185, 1.2)
    body += line("M274 190L320 72L366 190", "#3a2420", 4.5) + line("M320 74V96", "#2a2430", 2.4) + path("M296 118Q296 94 320 92Q344 94 344 118", "none", stroke="#3a2420", stroke_width=4)
    body += path("M288 146Q284 114 306 110H334Q356 114 352 146Q344 156 320 156Q296 156 288 146Z", "url(#kettle)") + path("M350 134Q366 132 374 112L382 116Q376 142 352 148Z", "url(#kettle)") + path("M302 111Q320 100 338 111Z", "#e0945a") + circle(320, 102, 4, "#ffd8a8") + path("M296 138Q292 122 304 117", "none", stroke="#fff0d8", stroke_width=3.4, stroke_linecap="round") + line("M292 140Q320 148 350 140", "#7a3a1c", 2)
    body += "".join(line(f"M{x} {y}q-12 -12 0 -26q12 -12 0 -26", "url(#steam)", w) for x, y, w in [(384, 106, 7), (398, 98, 5)])
    body += "".join(path(f"M{x - 9} {y}H{x + 9}L{x + 6} {y + 11}H{x - 6}Z", c) + oval(x, y, 9, 2.6, "#c8843c") for x, y, c in [(404, 176, "#3a7ad8"), (424, 182, "#e0443a"), (262, 184, "#ffffff")])
    save("bivouac_mountain_yak", defs, body + flakes(31, 60))


def oort_mammoth():
    """The Painted Cave: she is the big one."""
    defs = (grad("sky", [(0, "#4a2c20", 1), (0.6, "#a8683c", 1), (1, "#5a3020", 1)]) + glow("fire", "#ffc070", 1.0) + grad("ocher", [(0, "#a83a1c", 1), (1, "#6a2014", 1)]) + grad("dark", [(0, "#0c0808", 1), (1, "#1c100c", 1)]) + grad("snow", [(0, "#ffffff", 1), (1, "#a8bcd8", 1)]))
    r = random.Random(11)
    body = circle(320, 130, 300, "url(#fire)", opacity=0.85) + "".join(blob([(x + math.cos(a) * s * r.uniform(.8, 1.2), y + math.sin(a) * s * .4 * r.uniform(.8, 1.2)) for a in [math.tau * i / 7 for i in range(7)]], c, opacity=0.18) for x, y, s, c in [(r.uniform(60, 580), r.uniform(20, 170), r.uniform(20, 60), r.choice(["#fff0c8", "#3a1c10"])) for _ in range(26)])
    body += line("M70 60L130 84L150 130M560 40L520 80L540 128L520 160M330 10L346 30", "#4a2414", 1.8, opacity=0.6)
    # The big one, in ocher, with tusks in chalk.
    m = path("M-96 20Q-100 -24 -66 -42Q-40 -54 -14 -44Q0 -48 12 -64Q30 -84 52 -72Q72 -62 74 -36Q80 -6 78 24Q78 48 92 52Q96 60 84 62Q66 60 64 34Q62 14 56 2Q50 14 38 16L36 62H16L12 30Q-20 38 -46 28L-48 62H-70L-72 34Q-82 44 -82 62H-96Q-102 40 -96 20Z", "url(#ocher)")
    m += "".join(line(f"M{x} {y}q-3 12 -7 20", "#5a1a10", 2.2, opacity=0.8) for x, y in [(-84, 0), (-72, -22), (-60, 4), (-50, -28), (-40, 6), (-28, -30), (-18, 4), (-6, -28), (4, 2), (18, -40), (24, -10), (34, -56)]) + circle(56, -42, 3.4, "#ffe8c0")
    m += path("M60 -10Q74 34 112 28Q134 18 128 -10Q118 12 100 12Q80 8 72 -16Z", "#fff0d4") + path("M46 -4Q52 44 92 48Q80 40 74 28Q60 14 58 -8Z", "#e8d0a4")
    body += group(m, 316, 98, 0, 1.12)
    # Two smaller ones behind her, hunters who thought better of it.
    calf = path("M-40 12Q-42 -14 -20 -20Q0 -24 8 -32Q22 -38 28 -20Q32 0 36 16Q38 22 32 22Q24 18 22 4Q18 8 14 8V26H4V12Q-10 14 -20 10V26H-30V14Q-34 20 -34 26H-42Z", "#8a3018") + path("M24 -2Q32 12 44 6Q36 4 32 -6Z", "#fff0d4")
    body += group(calf, 146, 126, 0, 1.0) + group(calf, 98, 142, 0, .66)
    def man(x, y, k, turn=0):
        return group(circle(0, -26, 4.5, "#3a1410") + line("M0 -21V-6L-8 8M0 -6L8 8M-10 -22L0 -16L12 -20", "#3a1410", 3.2) + line("M12 -36V8", "#3a1410", 1.8), x, y, turn, k)
    body += man(486, 128, 1.0) + man(516, 134, .9) + man(546, 124, .95, 8) + "".join(circle(x, y, 2.8, "#fff0d4") for x, y in [(470, 44), (482, 36), (496, 34), (510, 38), (520, 48), (524, 62)])
    def hand(x, y, k, t, c):
        return group(circle(0, 0, 21, c, opacity=0.35) + oval(0, 3, 8, 9, c) + "".join(line(f"M0 0L{a} {b}", c, 4) for a, b in [(-10, -11), (-4, -17), (3, -17), (9, -12), (12, 1)]), x, y, t, k)
    body += hand(92, 62, 1, -14, "#7a2414") + hand(140, 46, .85, 10, "#fff0d4") + hand(576, 84, 1, 16, "#fff0d4") + hand(214, 36, .8, 0, "#7a2414")
    # The mouth of the cave frames it all, snow blowing in.
    body += path("M-10 -10H650V210H600Q640 120 604 56Q570 20 500 14Q430 -4 330 8Q210 -6 120 16Q50 26 30 72Q8 130 44 210H-10Z", "url(#dark)") + "".join(path(f"M{x - 9} {y}L{x} {y + h}L{x + 9} {y - 2}Z", "#0c0808") for x, y, h in [(166, 6, 22), (262, 0, 24), (404, 0, 22), (470, 6, 26)])
    body += land([(40, 184), (150, 192), (320, 188), (480, 193), (600, 182)], "url(#snow)") + circle(434, 176, 60, "url(#fire)") + line("M416 190L452 182M418 182L450 190", "#2a1410", 6) + flame(434, 184, 1.1) + flame(423, 186, .7) + flame(445, 186, .75)
    body += "".join(oval(x, y, 8, 3.4, "#8a9cc0") for x, y in [(208, 193), (236, 187), (264, 194), (292, 189)])
    save("oort_mammoth", defs, body + dots(15, 40, ["#ffd890"], (330, 20, 540, 180), (0.8, 1.2, 1.8)))


def lagrange_balancing_stones():
    """The Quiet Garden: do not breathe near it."""
    defs = (grad("sky", [(0, "#5a8a7c", 1), (0.6, "#b0d0b8", 1), (1, "#e8f0dc", 1)]) + ball("stone", "#f0f0e8", "#9aa4a0", "#4a5658") + ball("stone2", "#d0dcd8", "#748480", "#364446") + grad("sand", [(0, "#f0ead4", 1), (1, "#c8bc98", 1)]) + glow("sun", "#fffbe0", 1.0) + ball("moss", "#c0e078", "#6aa04a", "#38642c") + grad("cane", [(0, "#4a8a4a", 1), (0.4, "#a0d070", 1), (1, "#3a7440", 1)], 0, 0, 1, 0))
    body = circle(320, 70, 200, "url(#sun)") + circle(320, 66, 52, "#fffdf0", opacity=0.8) + peak(150, 140, 160, 70, "#8ab4a4", "#7aa496") + peak(500, 140, 180, 82, "#8ab4a4", "#7aa496") + ridge(4, 132, 5, "#6a9a80", 26)
    body += box(0, 142, 640, 60, "url(#sand)")
    body += "".join(oval(320, 178, 96 + i * 26, 11 + i * 5.500, "none", stroke="#a89c74", stroke_width=1.8, opacity=0.75) for i in range(9)) + "".join(line(f"M0 {y}H640", "#b8ac84", 1.2, opacity=0.5) for y in (146, 150, 155))
    # Seven stones, none of them in the middle.
    body += oval(328, 186, 92, 8, "#8a8060", opacity=0.6)
    for x, y, a, b, t, f in [(320, 172, 66, 16, 0, "stone2"), (306, 148, 42, 11, -4, "stone"), (330, 127, 48, 11, 5, "stone2"), (316, 107, 24, 11, -6, "stone"), (326, 88, 36, 9, 4, "stone2"), (314, 71, 17, 9, -8, "stone"), (320, 55, 24, 7.5, 3, "stone2"), (317, 40, 9, 8, 0, "stone")]:
        body += group(oval(0, 0, a, b, f"url(#{f})") + oval(-a * .35, -b * .4, a * .3, b * .22, "#ffffff", opacity=0.4), x, y, t)
    body += path("M262 164Q270 154 292 158Q286 166 270 170Z", "url(#moss)") + path("M350 120Q366 116 376 128Q364 130 354 128Z", "url(#moss)")
    # A butterfly thinks about it.
    wing = path("M0 0Q-4 -22 -18 -22Q-26 -12 -14 -2Q-24 2 -18 12Q-8 14 0 2Z", "#ff9a4a", stroke="#5a2c1c", stroke_width=1.2) + circle(-15, -14, 2.4, "#fff0c8")
    body += group(both(wing) + line("M0 -4V8", "#3a1c14", 3) + line("M0 -5L-5 -13M0 -5L5 -13", "#3a1c14", 1), 338, 20, 24, .85)
    # Mossy rocks and bamboo on both sides.
    for x, y, a, b in [(128, 160, 46, 24), (176, 170, 22, 12), (506, 162, 50, 26), (456, 172, 20, 11)]:
        body += oval(x, y + b * .8, a * 1.1, 5, "#8a8060", opacity=0.5) + oval(x, y, a, b, "url(#stone2)") + path(f"M{x - a * .9:.0f} {y - b * .3:.0f}Q{x - a * .5:.0f} {y - b * 1.2:.0f} {x} {y - b * 1.05:.0f}Q{x + a * .6:.0f} {y - b * 1.1:.0f} {x + a * .9:.0f} {y - b * .3:.0f}Q{x + a * .4:.0f} {y - b * .1:.0f} {x + a * .1:.0f} {y - b * .5:.0f}Q{x - a * .4:.0f} {y + b * .1:.0f} {x - a * .9:.0f} {y - b * .3:.0f}Z", "url(#moss)")
    for x, w, t in [(18, 13, 2), (48, 10, -1), (74, 8, 3), (624, 13, -2), (592, 10, 1), (566, 8, -3)]:
        body += group(box(-w / 2, -10, w, 220, "url(#cane)") + "".join(box(-w / 2 - 1, y, w + 2, 3, "#2a5a34", 1) for y in range(14 + x % 20, 200, 38)) + "".join(leaf(0, y, 34, a, "#5aa04c", "#3a7440", .22) for y, a in [(16 + x % 20, 24), (16 + x % 20, 150), (54 + x % 20, 34), (92 + x % 20, 146)]), x, 0, t)
    save("lagrange_balancing_stones", defs, body)


def kessler_shattered_moon():
    """The Missing Quarter: they only wanted a small piece."""
    defs = (grad("sky", [(0, "#060a1e", 1), (0.6, "#142450", 1), (1, "#2c4a80", 1)]) + glow("halo", "#a8d0ff", 0.8) + ball("moon", "#ffffff", "#d4dcec", "#7484a8") + glow("crack", "#6ae0ff", 1.0) + grad("core", [(0, "#d8fbff", 1), (1, "#3aa0e8", 1)]) + grad("hull", [(0, "#ffffff", 1), (1, "#8a9ab8", 1)]))
    body = stars(71, 130) + circle(306, 104, 210, "url(#halo)")
    # Three quarters of a moon, open on the upper right.
    body += path("M320 19A86 86 0 1 0 391 112L366 118L352 104L328 116L306 104L322 84L312 62L330 44Z", "url(#moon)")
    body += "".join(oval(x, y, a, b, "#8a9abc", opacity=0.5) for x, y, a, b in [(262, 74, 16, 13), (246, 118, 11, 10), (286, 150, 18, 13), (334, 158, 12, 9), (284, 44, 9, 7), (232, 92, 6, 6), (352, 138, 7, 6), (286, 100, 8, 7)]) + "".join(line(f"M{x - a} {y}A{a} {b} 0 0 1 {x + a} {y}", "#6a7a9c", 1.4, opacity=0.6) for x, y, a, b in [(262, 74, 16, 13), (246, 118, 11, 10), (286, 150, 18, 13), (334, 158, 12, 9)])
    body += circle(330, 90, 70, "url(#crack)", opacity=0.7) + line("M320 19L330 44L312 62L322 84L306 104L328 116L352 104L366 118L391 112", "url(#core)", 5)
    body += line("M306 104L284 116L276 138L256 146M312 62L294 68L282 60M328 116L324 136L336 148M306 104L290 88", "#6ae0ff", 2.2)
    # The quarter, in more pieces than planned, one of them on a tow line.
    r = random.Random(5)
    def chunk(x, y, s, t):
        pts = [(math.cos(math.tau * i / 7) * s * r.uniform(.75, 1.1), math.sin(math.tau * i / 7) * s * r.uniform(.7, 1.0)) for i in range(7)]
        return group(path(poly(pts), "url(#moon)") + path(poly([pts[0], pts[1], (0, 0), pts[6]]), "#5a6a90", opacity=0.6) + line(f"M{pts[1][0]:.1f} {pts[1][1]:.1f}L0 0L{pts[6][0]:.1f} {pts[6][1]:.1f}", "#6ae0ff", max(1, s * .07)), x, y, t)
    body += "".join(chunk(*c) for c in [(372, 62, 25, 10), (352, 30, 13, 40), (404, 84, 11, 80), (396, 32, 9, 0), (420, 58, 7, 30), (436, 100, 8, 70), (376, 94, 6, 0), (446, 36, 5, 20), (478, 72, 6, 0), (420, 132, 6, 50), (506, 112, 5, 0), (532, 60, 4, 0)])
    body += line("M388 60Q440 20 494 44", "#ffd87a", 2, stroke_dasharray="6 3") + line("M352 50L392 74M392 48L352 76", "#ffd87a", 2)
    ship = path("M-26 -11H14Q30 -9 36 0Q30 9 14 11H-26Z", "url(#hull)") + path("M-24 -11L-36 -22H-14L-4 -11ZM-24 11L-36 22H-14L-4 11Z", "#ff8a3a") + circle(16, -1, 5, "#2a5a9c") + box(-31, -7, 6, 14, "#4a5874", 1) + line("M-31 0H-42", "#ffd87a", 3)
    body += group(ship, 536, 56, 14, 1.05) + group(path("M0 -6L-46 0L0 6Z", "#ffc060", opacity=0.9) + path("M0 -3L-26 0L0 3Z", "#fff6d0"), 494, 39, 26, .7) + group(path("M0 -6L-46 0L0 6Z", "#ffc060", opacity=0.9) + path("M0 -3L-26 0L0 3Z", "#fff6d0"), 488, 53, 10, .7)
    body += line("M566 28L572 20M578 34L588 28M582 46L594 46", "#ffffff", 2.2)
    body += oval(110, 220, 210, 60, "#2c5aa0") + oval(110, 224, 204, 58, "#4a8ad0", opacity=0.7) + dots(6, 40, ["#e8f0ff"], (330, 10, 600, 150), (0.8, 1.3, 1.9))
    save("kessler_shattered_moon", defs, body)


def vigil_grave_guard():
    """The Last Post: nobody has told her."""
    defs = (grad("sky", [(0, "#141e30", 1), (0.6, "#3a5468", 1), (1, "#8aa49c", 1)]) + glow("moonlight", "#dff0e8", 0.7) + grad("stone", [(0, "#c0ccc8", 1), (1, "#4c5c60", 1)]) + grad("shade", [(0, "#7a8a8c", 1), (1, "#2a383e", 1)]) + glow("wick", "#ffc060", 1.0) + grad("steel", [(0, "#8a9cac", 1), (0.5, "#f4f8fc", 1), (1, "#6a7c90", 1)], 0, 0, 1, 0) + grad("bronze", [(0, "#d8b46a", 1), (1, "#5a4424", 1)]) + grad("mist", [(0, "#d8ece4", 0), (1, "#d8ece4", 0.7)]))
    body = stars(16, 50) + circle(320, 70, 200, "url(#moonlight)") + ridge(12, 134, 9, "#24343e", 30)
    def stonehead(x, y, k, t, kind):
        shape = {0: "M-15 0V-32Q-15 -48 0 -48Q15 -48 15 -32V0Z", 1: "M-5 0V-28H-17V-38H-5V-52H5V-38H17V-28H5V0Z", 2: "M-14 0V-40L0 -50L14 -40V0Z"}[kind]
        return group(path(shape, "url(#shade)") + (line("M-7 -30H7M-7 -23H7M-4 -16H4", "#24343e", 1.8) if kind != 1 else ""), x, y, t, k)
    body += "".join(stonehead(*s) for s in [(44, 168, 1.0, -5, 0), (96, 162, .85, 4, 1), (146, 168, .95, -3, 2), (190, 160, .7, 5, 0), (598, 168, 1.05, 5, 0), (546, 162, .85, -4, 2), (494, 168, .95, 3, 1), (452, 160, .7, -5, 0)])
    # The arch, its bell and the ivy.
    body += land([(80, 162), (220, 168), (420, 168), (560, 162)], "#2a4038")
    body += path("M222 178V70Q222 -4 320 -4Q418 -4 418 70V178H382V74Q382 30 320 30Q258 30 258 74V178Z", "url(#stone)") + "".join(line(d, "#4c5c60", 1.6, opacity=0.8) for d in ["M222 150H258M222 122H258M222 94H258M382 150H418M382 122H418M382 94H418", "M228 48L262 60M250 16L276 42M282 0L294 32M412 48L378 60M390 16L364 42M358 0L346 32"]) + box(214, 172, 52, 12, "url(#stone)", 2) + box(374, 172, 52, 12, "url(#stone)", 2)
    body += line("M320 28V34", "#24343e", 3) + path("M314 32H326Q328 42 334 50H306Q312 42 314 32Z", "url(#bronze)") + circle(320, 52, 3, "#3a2c18")
    r = random.Random(22)
    for pts in ([(226, 176), (232, 130), (226, 90), (238, 40), (272, 10), (310, 6)], [(414, 176), (406, 146), (412, 116), (402, 86)]):
        body += line(curve(pts), "#2a5a34", 3)
        for (ax, ay), (bx, by) in zip(pts, pts[1:]):
            for i in range(6):
                t = i / 6
                body += group(path("M0 3L-7 0L-5 -6L0 -9L5 -6L7 0Z", r.choice(["#3a8a48", "#5aae5a", "#2a6a3c"])), ax + (bx - ax) * t + r.uniform(-7, 7), ay + (by - ay) * t + r.uniform(-5, 5), r.uniform(0, 360), r.uniform(.8, 1.25))
    # Her place under it: a tomb, a sword standing in it, candles still lit.
    body += circle(320, 130, 130, "url(#wick)", opacity=0.6) + path("M262 188L270 160H370L378 188Z", "url(#stone)") + box(260, 150, 120, 12, "url(#stone)", 2) + box(286, 168, 68, 13, "#5a6a6c", 2) + line("M294 172H346M300 177H340", "#a8b8b4", 1.4) + box(254, 186, 132, 10, "url(#shade)", 2)
    body += box(315.500, 96, 9, 56, "url(#steel)") + line("M320 98V150", "#6a7c90", 1.2) + box(300, 90, 40, 7, "url(#bronze)", 3) + box(317, 72, 6, 19, "#3a2c2c", 2) + circle(320, 69, 5.5, "url(#bronze)") + group(around(8, path("M0 0Q-4 -8 0 -13Q4 -8 0 0Z", "#f4f0ff")) + circle(0, 0, 3, "#ffd87a"), 320, 146, 0, .9)
    for x, h in [(272, 22), (284, 13), (356, 15), (368, 25)]:
        body += circle(x, 146 - h, 22, "url(#wick)") + candle(x, 150, h)
    for x, y, h in [(236, 190, 15), (222, 193, 9), (404, 190, 18), (420, 193, 10), (246, 194, 7)]:
        body += circle(x, y - h - 4, 20, "url(#wick)") + candle(x, y, h)
    body += "".join(oval(x, y, a, 9, "#d8ece4", opacity=o) for x, y, a, o in [(90, 180, 130, .25), (550, 178, 130, .25), (180, 192, 120, .18), (480, 193, 130, .18)]) + "".join(bird(*b) for b in [(150, 40, .6, "#141e30", -6), (176, 30, .45, "#141e30", 8), (500, 36, .55, "#141e30", 6)])
    save("vigil_grave_guard", defs, body)


BANNERS = (albedo_ice_palace, comet_ice_serpent, rime_frozen_knight, summit_snow_leopard, vesper_winter_sniper,
           bivouac_mountain_yak, oort_mammoth, lagrange_balancing_stones, kessler_shattered_moon, vigil_grave_guard)
