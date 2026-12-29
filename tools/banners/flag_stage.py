"""Flagship banners: stages, rings, mirrors and crows. The rules at the top of build.py and skins.py hold."""
import math
import random

from build import glow, grad, save, stars
from flag_stars import runner
from scenery import *
from skins import ball, box, circle, cloud, group, line, oval, path, poly, ridge, spark, star

GOLD = [(0, "#fff0a8", 1), (0.5, "#e0a83c", 1), (1, "#8a5a1c", 1)]
VELVET = [(0, "#d8303c", 1), (1, "#6a0c1c", 1)]


def drapes(fill="url(#velvet)", fold="#4a0814", tie="#ffd060"):
    """A stage curtain drawn back to both sides, with its valance."""
    side = path("M0 0H140Q132 62 92 98Q64 120 70 184H0Z", fill) + "".join(path(f"M{x} 0Q{x - 4} 84 {x * .5:.0f} 184", "none", stroke=fold, stroke_width=4, opacity=0.55) for x in (22, 48, 74, 100, 124)) + path("M0 104Q50 116 90 98L92 107Q52 126 0 114Z", tie) + line("M70 112v16", tie, 3) + path("M64 126h12l3 15h-18z", tie)
    top = box(0, 0, 640, 12, fill) + "".join(path(f"M{x} 10H{x + 64}Q{x + 56} 34 {x + 32} 34Q{x + 8} 34 {x} 10Z", fill) + path(f"M{x + 3} 20Q{x + 14} 34 {x + 32} 34Q{x + 50} 34 {x + 61} 20", "none", stroke=tie, stroke_width=2.6) for x in range(0, 640, 64))
    return side + group(side, 640, 0, 0, "-1 1") + top


def rose(x, y, k=1.0, turn=0, c="#e8344a"):
    return group(line("M0 0Q4 16 -2 34", "#2e7a48", 2.4) + leaf(1, 14, 12, 20, "#3a9a58") + circle(0, -2, 8, c) + path("M-5 -4Q0 -10 5 -4Q6 3 0 4Q-6 3 -5 -4M-2 -3Q1 -6 3 -2", "none", stroke="#8a1024", stroke_width=1.6), x, y, turn, k)


def albedo_mirror_queen():
    """The Hall Of Faces: he asked the mirror to show its work."""
    defs = (grad("sky", [(0, "#1c1a40", 1), (1, "#4a3a70", 1)]) + grad("gold", GOLD) + grad("floor", [(0, "#6a5a98", 1), (1, "#1a1434", 1)]) + grad("m0", [(0, "#ff9a70", 1), (1, "#ffe0a0", 1)]) + grad("m1", [(0, "#3a9ae8", 1), (1, "#d8f4ff", 1)]) + grad("m2", [(0, "#e8f4ff", 1), (1, "#a8c0f0", 1)]) + grad("m3", [(0, "#0e1444", 1), (1, "#5a4aa8", 1)]) + grad("m4", [(0, "#0e4a4a", 1), (1, "#8af0b8", 1)]) + glow("lit", "#d8d0ff", 0.8) + grad("thorn", [(0, "#4a3a60", 1), (1, "#120c20", 1)]))
    r = random.Random(20)
    body = "".join(box(x, 0, 30, 160, "#3a305e", opacity=0.5) for x in range(8, 640, 52)) + path("M0 200V158H640V200Z", "url(#floor)") + "".join(line(f"M{320 + (x - 320) * .8:.0f} 158L{320 + (x - 320) * 2:.0f} 200", "#a898d8", 1, opacity=0.35) for x in range(0, 660, 40)) + circle(320, 86, 210, "url(#lit)")
    def frame(w, h, f, inside):
        out = oval(0, 0, w + 9, h + 9, "url(#gold)", stroke="#5a3a10", stroke_width=1.2) + oval(0, 0, w, h, f) + inside + path(f"M{-w * .6:.0f} {h * .3:.0f}Q{-w * .7:.0f} {-h * .4:.0f} {-w * .1:.0f} {-h * .82:.0f}", "none", stroke="#ffffff", stroke_width=3, stroke_linecap="round", opacity=0.7)
        return out + "".join(circle(math.cos(a) * (w + 8), math.sin(a) * (h + 8), 4, "url(#gold)", stroke="#5a3a10", stroke_width=0.8) for a in (math.tau * i / 12 for i in range(12)))
    # Each mirror has a different sky in it.
    body += group(frame(30, 44, "url(#m0)", circle(0, 6, 11, "#fff8d0") + path("M-26 22Q0 10 26 22Q18 42 0 44Q-18 42 -26 22Z", "#a83a4a")), 70, 88, -6)
    body += group(frame(35, 52, "url(#m1)", cloud(-4, -14, .3, "#ffffff") + cloud(8, 12, .26, "#ffffff") + bird(8, -28, .3, "#1c3a6a")), 176, 82, -3)
    body += group(frame(35, 52, "url(#m3)", group(crescent(13, "#fff4c8"), 0, -6) + "".join(circle(r.uniform(-24, 24), r.uniform(-38, 38), r.choice([1, 1.6]), "#ffffff") for _ in range(20))), 464, 82, 3)
    body += group(frame(30, 44, "url(#m4)", "".join(path(f"M{x} 26Q{x + 6} 0 {x - 4} -30", "none", stroke="#c8ffd8", stroke_width=5, opacity=0.6) for x in (-14, 0, 14)) + path("M-26 22Q0 14 26 22Q18 42 0 44Q-18 42 -26 22Z", "#0a2a30")), 570, 88, 6)
    # The middle one is cracked, crowned and answering back.
    shards = [(0, -74), (40, -58), (54, -16), (50, 34), (24, 68), (-20, 70), (-50, 36), (-55, -14), (-38, -58)]
    c = (6, -10)
    glass = "".join(path(poly([c, a, b]), f"url(#m{i % 5})", stroke="#1c1434", stroke_width=2) for i, (a, b) in enumerate(zip(shards, shards[1:] + shards[:1])))
    face = "".join(path(f"M{s * 8} -18q{s * 9} -8 {s * 18} 0", "none", stroke="#ffffff", stroke_width=3, stroke_linecap="round") + path(f"M{s * 10} -8q{s * 8} 6 {s * 15} 0", "none", stroke="#ffffff", stroke_width=2.4, stroke_linecap="round") for s in (-1, 1)) + path("M0 -8L-4 12H4", "none", stroke="#ffffff", stroke_width=2) + path("M-13 26Q0 34 15 22", "none", stroke="#ffffff", stroke_width=3, stroke_linecap="round")
    main = oval(0, -2, 68, 88, "url(#gold)", stroke="#5a3a10", stroke_width=1.6) + oval(0, -2, 58, 78, "#1c1434") + glass + face + "".join(group(path("M-7 0L0 -20L7 0Z", "url(#gold)", stroke="#5a3a10", stroke_width=1), math.sin(a) * 66, -2 - math.cos(a) * 86, math.degrees(a)) for a in (-.6, -.3, .3, .6)) + path("M-20 -84L-24 -108L-9 -96L0 -114L9 -96L24 -108L20 -84Z", "url(#gold)", stroke="#5a3a10", stroke_width=1.2)
    body += group(main, 320, 106, 0, .92)
    for s in (-1, 1):
        t = path("M50 200Q96 176 74 132Q58 100 84 74Q94 56 74 36", "none", stroke="url(#thorn)", stroke_width=6, stroke_linecap="round") + "".join(path(f"M{x} {y}l{a} {b}l{c_} {d}z", "#2a1e3c") for x, y, a, b, c_, d in [(80, 170, 14, -4, -10, 10), (82, 150, -14, -4, 12, -6), (70, 116, -13, -2, 14, -8), (78, 86, 13, 0, -8, -9), (88, 62, 11, -5, -11, -4), (64, 190, 8, 10, 4, -12)])
        body += group(t, 320, 0, 0, f"{s} 1")
    body += group(oval(0, 0, 15, 18, "url(#gold)") + oval(0, 0, 11, 14, "url(#m2)") + box(-3, 17, 6, 24, "url(#gold)", 3), 238, 176, 62)
    save("albedo_mirror_queen", defs, body)


def glass_thousand_cuts():
    """Before Midnight: one slipper short, and then a thousand over."""
    defs = (grad("sky", [(0, "#0c1a44", 1), (0.7, "#2c4a8a", 1), (1, "#7a8ac8", 1)]) + grad("glass", [(0, "#ffffff", 0.95), (0.5, "#a8e0ff", 0.75), (1, "#5a8ae0", 0.85)], 0, 0, 1, 1) + glow("lit", "#c8ecff", 1.0) + grad("step", [(0, "#c8d4f4", 1), (1, "#5a6aa8", 1)]) + grad("gold", GOLD) + glow("lamp", "#ffd880", 0.9) + grad("tower", [(0, "#6a78c0", 1), (1, "#2a3270", 1)]))
    r = random.Random(1000)
    body = stars(112, 120)
    # The palace clock says two minutes to.
    body += "".join(box(x - w / 2, 150 - h, w, h, "url(#tower)") + path(f"M{x - w * .6:.0f} {150 - h}L{x} {150 - h - w * 1.3:.0f}L{x + w * .6:.0f} {150 - h}Z", "#8a5aa8") + "".join(box(x - 3, 150 - h + 10 + j * 18, 6, 9, "#ffe08a", 3) for j in range(int(h // 22))) for x, w, h in [(30, 26, 60), (70, 34, 90), (570, 34, 90), (612, 26, 60), (118, 24, 54), (524, 24, 54)])
    body += group(circle(0, 0, 25, "url(#gold)") + circle(0, 0, 20, "#fffaf0") + "".join(group(line("M0 -18V-14.500", "#4a3a5a", 1.8), turn=30 * i) for i in range(12)) + line("M0 0L-1.500 -10", "#4a3a5a", 3) + line("M0 0L-3.5 -16", "#4a3a5a", 2) + circle(0, 0, 2, "#4a3a5a"), 70, 88)
    body += "".join(path(f"M{320 - 90 - i * 46} {150 + i * 13}H{320 + 90 + i * 46}V{163 + i * 13}H{320 - 90 - i * 46}Z", "url(#step)") + line(f"M{320 - 90 - i * 46} {150 + i * 13}H{320 + 90 + i * 46}", "#ffffff", 1.4, opacity=0.8) for i in range(4)) + path("M282 150H358L420 202H220Z", "#a83a6a", opacity=0.75)
    # The slipper, coming apart from the heel, on purpose.
    body += circle(320, 96, 170, "url(#lit)")
    for i in range(130):
        a = r.uniform(-2.0, .55)
        d = 34 + 190 * r.random() ** 1.3
        x, y, s = 356 + math.cos(a) * d, 90 + math.sin(a) * d * .72, r.uniform(3, 10) * (1.2 - d / 300)
        if y < 168:
            body += group(path(f"M0 {-s:.1f}L{s * .46:.1f} 0L0 {s:.1f}L{-s * .5:.1f} {s * .1:.1f}Z", r.choice(["#ffffff", "#c8f0ff", "#8ac8ff", "#e8d8ff"]), opacity=round(r.uniform(.65, 1), 2)), x, y, r.uniform(0, 360))
    shoe = path("M-92 40Q-96 26 -74 22Q-40 14 -14 -12Q10 -38 40 -44L48 -38Q50 -16 42 -2L50 46H42L30 8Q12 14 -8 30Q-30 46 -60 46Q-88 48 -92 40Z", "url(#glass)", stroke="#ffffff", stroke_width=2) + path("M-14 -12Q10 -38 40 -44Q22 -20 6 -2Q-10 16 -40 22Q-58 24 -74 22Q-40 14 -14 -12Z", "#ffffff", opacity=0.4) + line("M-84 38Q-52 38 -24 26M-14 -12L4 8L-8 30M18 -30L24 -8L42 -2M-56 20L-50 44M24 -8L4 8", "#ffffff", 1.4) + group(path(star(6, 9, 4), "#ffffff"), -58, 24) + circle(-58, 24, 3, "#ff9ad0")
    body += group(shoe, 318, 102, -4, 1.12) + spark(236, 118, 13) + spark(366, 48, 16) + spark(414, 80, 9) + spark(470, 48, 7)
    save("glass_thousand_cuts", defs, body)


def equinox_twin_blades():
    """The Same Sword: they fought to a draw, then stopped fighting each other."""
    defs = (grad("sky", [(0, "#f4efe4", 1), (1, "#d8cfbe", 1)]) + grad("ink", [(0, "#2a2a34", 1), (1, "#0a0a10", 1)]) + grad("blade", [(0, "#ffffff", 1), (0.5, "#c8d4e4", 1), (0.51, "#3a3c4c", 1), (1, "#14141c", 1)], 0, 0, 1, 0) + glow("fire", "#ffffff", 1.0) + grad("sun", [(0, "#f06a4c", 1), (1, "#c83a34", 1)]))
    r = random.Random(12)
    # Paper on the left, night on the right, and a brush edge where they meet.
    edge = [(330, -6), (318, 14), (334, 32), (314, 54), (330, 76), (310, 100), (328, 122), (312, 144), (330, 166), (314, 186), (322, 206)]
    body = path("M" + "L".join(f"{x} {y}" for x, y in edge) + "L646 206V-6Z", "url(#ink)") + "".join(line(f"M{x + 4} {y}h{r.uniform(-34, -12):.0f}", "#1c1c26", r.uniform(1.4, 5), opacity=0.8) for x, y in [(322 + r.uniform(-6, 6), r.uniform(0, 200)) for _ in range(46)])
    body += circle(176, 66, 40, "url(#sun)") + circle(470, 66, 40, "none", stroke="#f4efe4", stroke_width=5) + "".join(circle(r.uniform(350, 636), r.uniform(4, 150), r.choice([.8, 1.2, 1.8]), "#f4efe4") for _ in range(60))
    def hills(c, o):
        return path("M0 200V168Q50 128 96 150Q140 112 188 152Q240 134 320 176V200Z", c, opacity=o) + path("M0 200V184Q80 160 160 180Q240 166 320 190V200Z", c)
    body += hills("#8a8a92", .55) + group(hills("#e8e4dc", .4), 640, 0, 0, "-1 1")
    # Bamboo in ink, and the same bamboo in light.
    def bamboo(c):
        out = ""
        for x, h, w in [(34, 196, 8), (58, 170, 6), (84, 186, 7)]:
            out += "".join(box(x - w / 2, 200 - h + i * 36, w, 33, c, 2) for i in range(6)) + "".join(leaf(x, 200 - h + i * 36, 28, t, c, fat=.16) for i, t in [(1, -24), (1, 18), (2, 150), (3, 28), (3, -8), (4, 164)])
        return out
    body += bamboo("#2a2a34") + group(bamboo("#e8e4dc"), 640, 0, 0, "-1 1")
    # One stroke each, crossed, and one sword.
    body += path("M120 178Q250 160 420 26Q300 170 132 190Z", "#14141c") + path("M520 178Q390 160 220 26Q340 170 508 190Z", "#ffffff", stroke="#b8b0a0", stroke_width=0.8) + circle(320, 100, 80, "url(#fire)", opacity=0.8)
    sword = path("M-9 -84L0 -104L9 -84L8 40H-8Z", "url(#blade)", stroke="#4a4a5a", stroke_width=1.2) + oval(0, 44, 24, 7, "#c8a050", stroke="#4a3010", stroke_width=1.2) + box(-6, 48, 12, 40, "#8a2c34", 3) + "".join(path(f"M-6 {y}L0 {y + 5}L6 {y}L0 {y - 5}Z", "#f4e8d0") for y in (56, 67, 78)) + box(-7, 86, 14, 7, "#c8a050", 2)
    body += group(sword, 320, 102, 0, 1.0) + "".join(path(f"M{x} {y}q{w} -20 0 -34q{-w} -14 {w * .4:.0f} -28q-{abs(w) + 8} 26 -{abs(w) * .4:.0f} 40q-6 12 {abs(w) * .4:.0f} 22z", "#ffffff", opacity=0.9) for x, y, w in [(290, 120, 9), (282, 90, 7), (296, 72, 6)]) + "".join(circle(r.uniform(332, 392), r.uniform(20, 170), r.uniform(1.4, 5), "#000000") + circle(r.uniform(250, 304), r.uniform(20, 170), r.uniform(1.2, 4), "#14141c") for _ in range(16))
    body += "".join(group("".join(leaf(0, 0, 8, 72 * i, c, fat=.5) for i in range(5)), x, y, t) for x, y, t, c in [(228, 122, 10, "#f0a0b0"), (206, 150, 40, "#f0a0b0"), (244, 166, 70, "#f0a0b0"), (412, 122, 10, "#f4efe4"), (434, 150, 30, "#f4efe4"), (398, 164, 60, "#f4efe4")])
    save("equinox_twin_blades", defs, body)


def hush_silent_film():
    """The End: eleven films, and not one word."""
    defs = (grad("sky", [(0, "#24242a", 1), (1, "#0c0c10", 1)]) + grad("beam", [(0, "#ffffff", 0.75), (1, "#ffffff", 0.08)], 0, 0, 1, 0) + glow("lit", "#f4f0e4", 0.8) + grad("screen", [(0, "#f8f4e8", 1), (1, "#c8c4b8", 1)]) + grad("seat", [(0, "#4a4a54", 1), (1, "#16161c", 1)]) + grad("metal", [(0, "#a8a8b0", 1), (1, "#3a3a44", 1)]))
    r = random.Random(11)
    body = "".join(path(f"M{x} 0Q{x + 6} 90 {x} 160H{x + 22}Q{x + 28} 90 {x + 22} 0Z", "#34343e") for x in list(range(150, 210, 24)) + list(range(438, 500, 24)))
    body += box(200, 10, 240, 130, "#0c0c10", 3) + circle(320, 76, 200, "url(#lit)", opacity=0.6) + box(208, 16, 224, 118, "url(#screen)", 2)
    # The last frame: a street, a lamp, somebody's hat left on it, and the iris closing.
    body += "".join(box(x, 126 - h, w, h, c) + "".join(box(x + 5 + i * 11, 126 - h + 8 + j * 14, 5, 7, "#f4f0e4") for i in range(int(w // 13)) for j in range(int(h // 18))) for x, w, h, c in [(214, 34, 60, "#8a8a90"), (250, 28, 44, "#a0a0a4"), (362, 30, 48, "#a0a0a4"), (394, 34, 64, "#8a8a90")]) + box(208, 124, 224, 10, "#5a5a62")
    body += circle(320, 74, 48, "#fffef4") + line("M320 126V54", "#2a2a32", 4) + path("M312 54L309 38H331L328 54Z", "#fffbe8", stroke="#2a2a32", stroke_width=2) + path("M306 38L320 27L334 38Z", "#2a2a32") + box(312, 122, 16, 4, "#2a2a32") + group(path("M-17 2Q-16 -12 0 -13Q15 -12 16 1L25 4Q10 8 -17 4Z", "#4a4a54") + line("M-14 -2Q0 -6 15 -1", "#1a1a22", 1.4) + circle(0, -13, 2, "#2a2a32"), 326, 25, -10, .86)
    body += path("M208 16H432V134H208ZM320 4A72 72 0 1 0 320.1 4Z", "#0c0c10", fill_rule="evenodd", opacity=0.94) + "".join(line(f"M{x} {a}V{b}", "#fffbe8", .8, opacity=0.6) for x, a, b in [(280, 40, 120), (352, 30, 96), (300, 60, 132)]) + "".join(circle(r.uniform(262, 378), r.uniform(20, 130), r.uniform(.8, 2), "#2a2a32", opacity=0.7) for _ in range(16))
    # Film, a projector and one seat with flowers on it.
    body += path("M96 96L214 24V128Z", "url(#beam)")
    proj = box(-34, -14, 62, 36, "url(#metal)", 4, stroke="#0c0c10", stroke_width=1.6) + "".join(circle(x, y, 19, "#5a5a64", stroke="#0c0c10", stroke_width=1.6) + "".join(circle(x + math.cos(a) * 11, y + math.sin(a) * 11, 3.6, "#16161c") for a in (math.tau * i / 5 for i in range(5))) + circle(x, y, 3, "#d8d4c8") for x, y in [(-22, -32), (16, -34)]) + path("M28 -8H44V14H28Z", "#3a3a44") + oval(45, 3, 4, 10, "#fffef4") + line("M-22 22L-32 74M18 22L28 74M-3 22V74", "#5a5a64", 4)
    body += group(proj, 60, 96)
    def film(d, pts):
        return line(d, "#0c0c10", 20) + line(d, "#8a8a94", 1, opacity=.8) + "".join(group(box(-6, -5, 12, 10, "#d8d4c8", 1) + "".join(box(x, y, 3, 2, "#d8d4c8") for x in (-5, 2) for y in (-9, 7)), x, y, t) for x, y, t in pts)
    body += film("M520 -10Q470 40 540 70T590 150T640 196", [(505, 8, -48), (497, 30, 80), (516, 57, 36), (548, 74, 22), (576, 92, 50), (586, 116, 82), (588, 140, 80), (602, 164, 42), (622, 183, 40)])
    for row, (y, k) in enumerate([(166, .8), (188, 1.05)]):
        body += "".join(path(f"M{x - 20 * k:.0f} {y + 30}V{y}Q{x - 20 * k:.0f} {y - 13} {x - 9 * k:.0f} {y - 13}H{x + 9 * k:.0f}Q{x + 20 * k:.0f} {y - 13} {x + 20 * k:.0f} {y}V{y + 30}Z", "url(#seat)", stroke="#0c0c10", stroke_width=1.4) for x in range(130 + row * 20, 540, 46 if row else 38))
    body += "".join(rose(x, y, .8, t, c) for x, y, t, c in [(312, 156, -24, "#f8f4e8"), (322, 152, 0, "#d8d4c8"), (332, 156, 22, "#f8f4e8")])
    save("hush_silent_film", defs, body)


def cadence_last_aria():
    """Closing Night: nine minutes, and nobody has left early."""
    defs = (grad("sky", [(0, "#1c0c1c", 1), (1, "#4a1a30", 1)]) + grad("velvet", VELVET) + glow("spot", "#fff4d8", 1.0) + grad("beam", [(0, "#fff4d8", 0.55), (1, "#fff4d8", 0)]) + grad("gold", GOLD) + grad("gown", [(0, "#ffffff", 1), (1, "#c0c0e8", 1)]) + grad("dark", [(0, "#4a3a5a", 1), (1, "#0c0814", 1)]) + grad("wood", [(0, "#c88a50", 1), (1, "#5a3020", 1)]))
    r = random.Random(9)
    body = "".join(box(x, 176 - h, 13, h, "url(#gold)", 2) + path(f"M{x + 2} {176 - 26}h9l-3 -9h-3z", "#4a2410") + path(f"M{x} {176 - h}Q{x + 6.5} {168 - h} {x + 13} {176 - h}Z", "#fff0b8") for x, h in [(320 + s * (24 + i * 16) - 6.5, 150 - i * 13) for s in (-1, 1) for i in range(8)]) + box(313, 14, 14, 162, "url(#gold)", 2)
    body += path("M280 -4H360L440 180H200Z", "url(#beam)") + circle(320, 92, 150, "url(#spot)", opacity=0.75)
    # The gown on its stand, half white, half swan. The mask is cracked and the last page is out.
    body += "".join(path(d, "none", stroke="#fffaf0", stroke_width=9, stroke_linecap="round") + "".join(path(d, "none", stroke="#8a6a8a", stroke_width=.9, transform=f"translate(0 {o})") for o in (-2.6, 0, 2.6)) for d in ("M316 60Q220 20 190 70Q172 108 130 88", "M324 60Q420 20 450 70Q468 108 510 88"))
    body += "".join(oval(x, y, 3.6, 2.6, "#2a1a2c") + line(f"M{x + 3} {y}v-11", "#2a1a2c", 1.4) for x, y in [(284, 46), (258, 40), (232, 42), (204, 58), (186, 82), (160, 92), (356, 46), (382, 40), (408, 42), (436, 58), (454, 82), (480, 92)])
    body += path("M320 66Q306 66 304 76L306 98Q296 140 236 176H320Z", "url(#gown)") + path("M320 66Q334 66 336 76L334 98Q344 140 404 176H320Z", "url(#dark)") + "".join(path(f"M{306 - i * 4} {104 + i * 6}Q{290 - i * 9} {144 + i * 3} {262 - i * 9 + i * 14} 176", "none", stroke="#a8a8d8", stroke_width=1.4) for i in range(4)) + "".join(leaf(334 + i * 6 + j * 8, 112 + i * 15 - j * 3, 26, 62 - j * 14, "#1c1426", "#6a5a80", .26) for i in range(4) for j in range(3)) + path("M302 78Q320 88 338 78", "none", stroke="url(#gold)", stroke_width=3)
    mask = path("M-24 -10Q-12 -18 0 -10Q12 -18 24 -10Q26 6 14 12Q4 14 0 4Q-4 14 -14 12Q-26 6 -24 -10Z", "#fffaf0", stroke="#a8842c", stroke_width=1.8) + path("M-17 -4Q-10 -9 -4 -2Q-10 4 -17 -4Z M17 -4Q10 -9 4 -2Q10 4 17 -4Z", "#2a1428") + line("M10 -13L6 -6L12 0L8 12", "#2a1428", 1.4) + "".join(leaf(-4 + i * 4, -11, 24, -120 + i * 22, "#1c1426", "#6a5a80", .24) for i in range(4))
    body += group(mask, 320, 46, 0, 1.0)
    body += box(0, 174, 640, 28, "url(#wood)") + "".join(line(f"M{320 + (x - 320) * .9:.0f} 174L{320 + (x - 320) * 1.2:.0f} 200", "#4a2418", 1.2, opacity=0.5) for x in range(0, 660, 36)) + "".join(path(f"M{x - 9} 200Q{x - 9} 189 {x} 189Q{x + 9} 189 {x + 9} 200Z", "url(#gold)") + circle(x, 189, 20, "url(#spot)", opacity=0.6) for x in range(96, 560, 58)) + drapes()
    body += "".join(rose(x, y, k, t) for x, y, k, t in [(176, 178, .8, 74), (212, 184, .9, 100), (250, 180, .8, 60), (386, 182, .8, -70), (424, 178, .9, -100), (462, 184, .8, -60), (300, 186, .8, 84), (344, 186, .8, -80)]) + "".join(oval(r.uniform(150, 490), r.uniform(20, 176), 4, 2, "#e8344a") for _ in range(16))
    save("cadence_last_aria", defs, body)


def chorus_cathedral():
    """Sunday Service: ninety-six pipes and one very good left foot."""
    defs = (grad("sky", [(0, "#1a1838", 1), (1, "#3c3460", 1)]) + grad("pipe", [(0, "#fff0b0", 1), (0.4, "#e0a83c", 1), (1, "#7a4a18", 1)], 0, 0, 1, 0) + grad("stone", [(0, "#8a80a8", 1), (1, "#3a3258", 1)]) + glow("lit", "#ffe8c0", 0.9) + grad("wood", [(0, "#8a4a34", 1), (1, "#3a1a18", 1)]) + "".join(grad(f"ray{i}", [(0, c, 0.6), (1, c, 0)]) for i, c in enumerate(["#ff6a7a", "#ffd860", "#5ae0a8", "#5ab0ff", "#c07aff"])))
    hues = ["#e8485a", "#ffc840", "#3ac088", "#3a8ae8", "#a05ae0", "#ff8a3a"]
    # Tall windows either side.
    body = "".join(box(x, 0, 14, 178, "url(#stone)") for x in (2, 96, 190, 436, 530, 624))
    for x in (56, 150, 490, 584):
        arch = f"M{x - 26} 150V46Q{x - 26} 14 {x} 2Q{x + 26} 14 {x + 26} 46V150Z"
        body += path(arch, "#14122c")
        for j in range(8):
            for i in range(3):
                body += path(poly([(x - 23 + i * 15.6, 30 + j * 15), (x - 9 + i * 15.6, 28 + j * 15), (x - 9 + i * 15.6, 41 + j * 15), (x - 23 + i * 15.6, 43 + j * 15)]), hues[(i * 2 + j * 5 + x) % 6], opacity=0.9)
        body += path(f"M{x - 21} 27Q{x - 15} 14 {x} 7Q{x + 15} 14 {x + 21} 25Z", hues[x % 5]) + circle(x, 90, 11, "#fff0c0") + circle(x, 90, 7.500, hues[(x + 2) % 5])
    # The rose, and pipes that fold round it like hands.
    body += circle(320, 72, 190, "url(#lit)", opacity=0.8)
    for s in (-1, 1):
        for i in range(8):
            h, x = [96, 104, 114, 126, 138, 148, 154, 158][i], 320 + s * (118 - i * 7.5)
            if i < 6:
                body += box(x - 5, 168 - h, 10, h, "url(#pipe)", 1) + path(f"M{x - 5} {168 - h}Q{x} {161 - h} {x + 5} {168 - h}Z", "#fff4c8") + path(f"M{x - 3} 146h6l-1.500 -8h-3z", "#3a1a10")
    body += circle(320, 72, 71, "url(#stone)") + circle(320, 72, 65, "#14122c")
    for ring, (n, a0, a1) in enumerate([(12, 40, 61), (12, 21, 38)]):
        for i in range(n):
            t0, t1 = math.tau * (i + .06) / n + ring * .26, math.tau * (i + .94) / n + ring * .26
            m = (t0 + t1) / 2
            p = lambda t, q: f"{320 + math.cos(t) * q:.1f} {72 + math.sin(t) * q:.1f}"
            body += path(f"M{p(t0, a0 + 2)}L{p(t0, a1 - 5)}Q{p(m, a1 + 6)} {p(t1, a1 - 5)}L{p(t1, a0 + 2)}Q{p(m, a0 - 1)} {p(t0, a0 + 2)}Z", hues[(i + ring * 3) % 6]) + circle(320 + math.cos(m) * (a1 - 7), 72 + math.sin(m) * (a1 - 7), 3.4 - ring, "#fff4d0", opacity=0.8)
    body += circle(320, 72, 18, "#fff0c0") + "".join(group(leaf(0, 0, 15, 45 * i, hues[i % 6], fat=.5), 320, 72) for i in range(8)) + circle(320, 72, 5, "#fff8e0")
    # Colored light on the floor, the console, and pedals for that left foot.
    body += box(0, 168, 640, 34, "#2a2448") + "".join(path(f"M{x} 168H{x + 46}L{x + 46 + d} 200H{x - 6 + d}Z", f"url(#ray{i % 5})") for i, (x, d) in enumerate([(34, 40), (84, 34), (128, 26), (176, 18), (228, 8), (368, -8), (418, -18), (466, -26), (512, -34), (560, -40)]))
    body += path("M246 200V160L262 146H378L394 160V200Z", "url(#wood)", stroke="#1c0c10", stroke_width=1.4) + "".join(box(258 + j * 4, 150 + j * 9, 124 - j * 8, 7, "#fffaf0", 1) + "".join(box(262 + j * 4 + i * 8.6, 150 + j * 9, 3.4, 4.4, "#1c1420") for i in range(14 - j)) for j in range(3)) + "".join(box(262 + i * 11, 184, 7, 18, "#c88a50" if i != 3 else "#ffe08a", 1) for i in range(11)) + "".join(circle(251, 166 + i * 8, 2.4, "#fff0c0") + circle(389, 166 + i * 8, 2.4, "#fff0c0") for i in range(3))
    save("chorus_cathedral", defs, body + dots(31, 40, ["#fff0c0", "#ffd8f0"], (200, 10, 440, 160)))


def klaxon_last_trumpet():
    """Lunch Is Over: the bugle was for lunch. The trumpet is not."""
    defs = (grad("sky", [(0, "#3a5ab0", 1), (0.5, "#c8a8c8", 1), (1, "#ffe8b0", 1)]) + grad("gold", [(0, "#fffbd0", 1), (0.45, "#ffc850", 1), (1, "#a8641c", 1)]) + glow("lit", "#fff8d8", 1.0) + grad("wing", [(0, "#ffffff", 1), (1, "#ffd890", 1)], 0, 0, 1, 0) + grad("grass", [(0, "#8ac070", 1), (1, "#3a7a4c", 1)]) + grad("wool", [(0, "#ffffff", 1), (1, "#ffd8c0", 1)]))
    body = circle(320, 70, 250, "url(#lit)") + rays(320, 70, 24, 360, "#fff8d0", 0.28, .42) + "".join(cloud(x, y, k, "url(#wool)", o) for x, y, k, o in [(60, 36, .9, .9), (580, 36, .9, .9), (150, 10, .7, .8), (494, 8, .7, .8)])
    body += "".join(path(f"M{320 + s * (110 + i * 34)} {18 - i * 5}Q{320 + s * (146 + i * 40)} 76 {320 + s * (110 + i * 34)} {134 + i * 5}", "none", stroke="#ffd860", stroke_width=7 - i, stroke_linecap="round", opacity=round(.95 - i * .16, 2)) for s in (-1, 1) for i in range(5))
    # One trumpet, two wings, pointed at everybody.
    feather = "".join(group(path(f"M0 -4Q{l * .5:.0f} -10 {l} 0Q{l * .5:.0f} 9 0 5Z", "url(#wing)", stroke="#d8a050", stroke_width=0.8), 8, 10 + i * 4, -46 + i * 15) for i, l in enumerate([92, 100, 98, 86, 70, 54]))
    body += group(both(feather), 320, 26, 0, 1.0)
    horn_ = path("M-7 -40H7L10 40Q18 78 52 96Q30 106 0 106Q-30 106 -52 96Q-18 78 -10 40Z", "url(#gold)", stroke="#7a4410", stroke_width=1.6) + oval(0, 97, 52, 11, "#8a4c14") + oval(0, 98, 40, 7, "#3a1c08") + box(-9, -44, 18, 7, "url(#gold)", 2) + path("M-12 -58H12L6 -44H-6Z", "url(#gold)", stroke="#7a4410", stroke_width=1.2) + "".join(box(-13, y, 26, 6, "url(#gold)", 2, stroke="#7a4410", stroke_width=1) for y in (-14, 18, 42)) + path("M-3 -36L-4 40Q-8 70 -24 88", "none", stroke="#fffde8", stroke_width=3, stroke_linecap="round", opacity=0.8) + path("M10 -10H52L44 6L52 22H10Z M-10 -10H-52L-44 6L-52 22H-10Z", "#c8344a") + "".join(group(path(star(8, 8, 4), "#ffe08a"), s * 28, 6) for s in (-1, 1))
    body += group(horn_, 320, 58, 0, .92)
    # A school yard at five past twelve. The bugle is on the bench.
    body += path("M0 200V176Q160 164 320 172Q480 164 640 178V200Z", "url(#grass)") + box(498, 128, 116, 50, "#c8705a") + path("M490 130L556 104L622 130Z", "#6a3a4a") + "".join(box(506 + i * 21, 138, 13, 16, "#ffe8a8", 1) for i in range(5)) + box(548, 156, 16, 22, "#4a2a34", 1) + circle(556, 118, 7, "#fffaf0", stroke="#4a2a34", stroke_width=1.6) + line("M556 118V113M556 118L558 114", "#4a2a34", 1.4)
    def table(x, y):
        return group(box(-34, -18, 68, 5, "#c88a50", 1) + line("M-24 -14L-30 4M24 -14L30 4", "#7a4a2c", 3.4) + box(-42, -6, 84, 4, "#a86a3c", 1), x, y)
    bugle = path("M-24 0H10Q22 0 22 8Q22 15 10 15H-6Q-16 15 -16 8Q-16 3 -8 3", "none", stroke="#e0a83c", stroke_width=4) + path("M-22 -3L-40 -9V9L-22 3Z", "#ffc850") + box(22, 4, 7, 4, "#e0a83c", 1)
    body += table(92, 186) + table(188, 192) + group(bugle, 98, 156, 0, .72) + group(path("M0 0H16L14 10H2Z", "#e8485a") + path("M2 0L8 -8L14 0Z", "#fff0d0"), 62, 158) + group(circle(0, -5, 5, "#e8485a") + line("M0 -10l2 -4", "#4a8a3c", 1.6), 172, 173) + group(box(-9, -13, 18, 13, "#4a8ad8", 2) + path("M-4 -13Q0 -19 4 -13", "none", stroke="#2a4a88", stroke_width=2), 202, 174) + group(path("M-7 0L-6 -9H6L7 0Z", "#fffaf0") + line("M2 -9L5 -16", "#e8485a", 1.6), 146, 170)
    body += "".join(bird(x, y, k, "#ffffff", t) for x, y, k, t in [(250, 150, .5, -20), (392, 154, .5, 20), (432, 136, .45, 10), (220, 128, .4, -10)])
    save("klaxon_last_trumpet", defs, body)


def coil_heavyweight():
    """Round Twelve: he has watched this tape every morning."""
    defs = (grad("sky", [(0, "#0e1026", 1), (1, "#2a1e40", 1)]) + grad("beam", [(0, "#dff0ff", 0.5), (1, "#dff0ff", 0)]) + glow("spark", "#7ad8ff", 1.0) + grad("red", [(0, "#ff8a5a", 1), (0.5, "#d8502c", 1), (1, "#6a1c14", 1)], 0, 0, 1, 1) + grad("copper", [(0, "#ffe0b0", 1), (0.5, "#e08a4a", 1), (1, "#7a3818", 1)], 0, 0, 1, 1) + grad("mat", [(0, "#b8c8e8", 1), (1, "#5a6a98", 1)]) + grad("gold", GOLD) + glow("lit", "#a8d8ff", 0.7))
    r = random.Random(2119)
    body = "".join(circle(r.uniform(0, 640), r.uniform(72, 140), r.uniform(4, 7), r.choice(["#1c1a38", "#26203e", "#181630"])) for _ in range(190)) + "".join(circle(r.uniform(0, 640), r.uniform(70, 140), 1.6, "#ffffff", opacity=0.9) for _ in range(24))
    body += "".join(path(f"M{x - 10} 0H{x + 10}L{x + 60 + d} 176H{x - 60 + d}Z", "url(#beam)") for x, d in [(200, 60), (320, 0), (440, -60)]) + "".join(box(x - 20, 0, 40, 9, "#c8d8f4", 2) for x in (200, 320, 440)) + circle(320, 90, 190, "url(#lit)")
    body += path("M60 200L124 152H516L580 200Z", "url(#mat)") + path("M208 176Q320 156 432 176Q320 196 208 176Z", "#7a8ab8", opacity=0.6)
    # Ropes made of current, on copper posts.
    for y, w in [(72, 3.4), (98, 3.4), (124, 3.4)]:
        for a, b in [(124, 516)]:
            d = f"M{a} {y}" + "".join(f"L{a + (b - a) * i / 28:.0f} {y + r.uniform(-3, 3):.1f}" for i in range(1, 28)) + f"L{b} {y}"
            body += line(d, "#3a9ae8", w * 3.4, opacity=0.35) + line(d, "#8ae0ff", w * 1.5) + line(d, "#ffffff", w * .5)
        for s in (-1, 1):
            d = f"M{320 + s * 196} {y}L{320 + s * 262} {y + 26}L{320 + s * 330} {y + 54}"
            body += line(d, "#3a9ae8", w * 3.4, opacity=0.35) + line(d, "#8ae0ff", w * 1.5) + line(d, "#ffffff", w * .5)
    body += "".join(box(x - 7, 56, 14, 100, "url(#copper)", 3) + "".join(line(f"M{x - 7} {y}H{x + 7}", "#6a3014", 1.6) for y in range(62, 152, 6)) + circle(x, 54, 10, "url(#copper)") + circle(x, 54, 24, "url(#spark)") for x in (124, 516))
    # Two gloves, meeting in the middle, and the belt they are arguing about.
    glove = path("M-70 -22H-46L-44 26H-70Z", "#fffaf0", stroke="#3a1410", stroke_width=1.6) + line("M-66 -14H-50M-66 -4H-50M-66 6H-50M-66 16H-50", "#c8b8a8", 2) + path("M-48 -24Q-34 -44 -2 -42Q34 -40 38 -8Q40 24 8 32Q-26 38 -46 28Z", "url(#red)", stroke="#3a1410", stroke_width=2) + path("M-24 -4Q-14 -26 8 -20Q22 -14 16 0Q4 12 -14 8Q-26 6 -24 -4Z", "url(#red)", stroke="#3a1410", stroke_width=1.8) + path("M-30 -28Q-14 -38 4 -34", "none", stroke="#ffd8c0", stroke_width=4, stroke_linecap="round", opacity=0.8)
    body += circle(320, 86, 110, "url(#spark)") + group(path(star(12, 60, 24), "#ffffff", opacity=.95) + path(star(12, 44, 20, -75), "#8ae0ff"), 320, 86) + group(glove, 270, 88, -4, 1.0) + group(group(glove.replace("url(#red)", "url(#copper)"), 0, 0, -4), 370, 88, 0, "-1 1")
    body += "".join(line("M" + "L".join(f"{320 + math.cos(a) * q + r.uniform(-7, 7):.0f} {86 + math.sin(a) * q * .8 + r.uniform(-7, 7):.0f}" for q in (40, 56, 72, 88)), "#dff6ff", 2.2) for a in (-2.0, -1.57, -1.1, 1.2, 1.9))
    belt = path("M-92 -9Q0 7 92 -9V9Q0 25 -92 9Z", "#2a1a24", stroke="#0c0610", stroke_width=1.2) + "".join(circle(x, 5 - abs(x) * .06, 8, "url(#gold)") for x in (-68, -46, 46, 68)) + path("M-30 -14Q0 -28 30 -14Q38 8 24 24Q0 36 -24 24Q-38 8 -30 -14Z", "url(#gold)", stroke="#6a4010", stroke_width=1.4) + circle(0, 5, 14, "#d8502c") + path("M3 -7L-7 7H0L-4 18L8 2H1Z", "#fff4c0")
    body += group(belt, 320, 172, 0, .9) + group(path("M-3 0V-13H3V0Z", "#5a5a68") + path("M-17 0Q-17 -20 0 -20Q17 -20 17 0Z", "url(#gold)", stroke="#6a4010", stroke_width=1.2) + box(-20, 0, 40, 4, "#5a5a68", 1), 66, 172)
    save("coil_heavyweight", defs, body)


def tachyon_before_the_bell():
    """Photo Finish: first, and also first."""
    defs = (grad("sky", [(0, "#2a8ad0", 1), (0.6, "#a8e0f4", 1), (1, "#fff0c8", 1)]) + grad("track", [(0, "#e8704a", 1), (1, "#a83a30", 1)]) + grad("gold", GOLD) + glow("lit", "#ffffff", 0.9) + grad("ghost", [(0, "#ffffff", 0.0), (1, "#ffffff", 0.75)], 0, 0, 1, 0) + grad("stand", [(0, "#8a9ac0", 1), (1, "#3a4a78", 1)]))
    r = random.Random(7)
    body = circle(330, 90, 230, "url(#lit)") + "".join(cloud(*c) for c in [(90, 26, .6, "#ffffff", .9), (560, 24, .6, "#ffffff", .9)])
    # Stands full of people who are looking the wrong way.
    body += path("M0 140V62L640 62V140Z", "url(#stand)") + "".join(circle(12 + i * 15.6 + (j % 2) * 8, 76 + j * 15, 5, r.choice(["#ffd8b8", "#c89070", "#8a5a48", "#ffe8d0"])) + path(f"M{4 + i * 15.6 + (j % 2) * 8:.1f} {90 + j * 15}q8 -10 16 0z", r.choice(["#e8485a", "#ffc840", "#3ac088", "#fffaf0", "#8a5ae0"])) for j in range(4) for i in range(41)) + box(0, 56, 640, 8, "#fffaf0") + box(0, 134, 640, 12, "#fffaf0") + "".join(box(x, 137, 18, 6, c, 1) for x, c in zip(range(10, 640, 30), ["#e8485a", "#ffc840", "#3a8ae8"] * 9))
    body += box(0, 146, 640, 56, "url(#track)") + "".join(line(f"M0 {y}H640", "#fff4e8", 2) for y in (158, 172, 188))
    # The line, the ribbon, and a ghost who is through it already.
    body += "".join(box(340 + (j % 2) * 9 + i * 18, 146 + j * 9, 9, 9, "#16161e") for j in range(6) for i in range(2)) + "".join(box(340 + ((j + 1) % 2) * 9 + i * 18, 146 + j * 9, 9, 9, "#ffffff") for j in range(6) for i in range(2))
    body += "".join(box(x - 5, 12, 10, 150, "#fffaf0", 2) + "".join(box(x - 5, y, 10, 11, "#e8485a") for y in range(24, 156, 26)) for x in (322, 398)) + box(300, 4, 120, 30, "#16161e", 4) + "".join(box(304 + i * 8, 8 + j * 7.5, 8, 7.5, "#ffffff" if (i + j) % 2 else "#16161e") for i in range(14) for j in range(3))
    body += "".join(path(f"M0 {y - 2}H{e}V{y + 2}H0Z", "url(#ghost)") for y, e in [(82, 200), (98, 214), (118, 190), (134, 180)]) + runner("#3a3a6a", 1.12, x=226, y=132) + "".join(runner("#ffffff", 1.12, x=x, y=132, opacity=o) for x, o in [(330, .35), (390, .55), (452, .92)])
    tape = lambda pts: "".join(group(box(-5, -5, 5, 5, "#16161e") + box(0, -5, 5, 5, "#ffffff") + box(-5, 0, 5, 5, "#ffffff") + box(0, 0, 5, 5, "#16161e"), x, y, t) for x, y, t in pts)
    body += tape([(476 + math.cos(i * .42) * 4 - i * 9.4, 112 + math.sin(i * .55) * 9 + i * .4, math.degrees(math.cos(i * .55) * .5)) for i in range(9)]) + tape([(486 - i * 9.6 + 2, 122 + math.sin(i * .5 + 1) * 8 + i * 1.8, math.degrees(math.cos(i * .5 + 1) * .5)) for i in range(9)])
    # The photo, and the bell nobody has rung.
    photo = box(-46, -32, 92, 68, "#fffaf0", 2, stroke="#b8a890", stroke_width=1) + box(-40, -26, 80, 48, "#8ac8e8") + box(-40, 10, 80, 12, "#d8603c") + box(14, -26, 3, 48, "#ffffff") + runner("#16161e", .56, x=26, y=6) + runner("#5a5a7a", .56, x=-18, y=6) + line("M-28 29H28", "#8a8098", 2)
    body += group(photo, 572, 126, 7, .98) + group(path("M-3 -34H3V-24H-3Z", "#6a4a2c") + path("M-24 6Q-18 2 -17 -8Q-16 -26 0 -26Q16 -26 17 -8Q18 2 24 6Z", "url(#gold)", stroke="#6a4010", stroke_width=1.4) + circle(0, 10, 5, "#8a5a1c") + path("M-10 -14Q-8 -20 -2 -21", "none", stroke="#fffbe0", stroke_width=2.6) + line("M0 14V34", "#e8485a", 3), 76, 134, 0, 1.0) + line("M46 100H106M50 100V180M102 100V180", "#6a4a2c", 5)
    save("tachyon_before_the_bell", defs, body)


def corvid_murder_of_crows():
    """Forty Crows: she has a name for each one."""
    defs = (grad("sky", [(0, "#c8ccd8", 1), (0.6, "#8a90a8", 1), (1, "#4a4c66", 1)]) + ball("moon", "#ffffff", "#f4f4fa", "#c0c4d8") + glow("lit", "#ffffff", 0.9) + grad("coat", [(0, "#2c2c3e", 1), (1, "#08080e", 1)]) + grad("gold", GOLD))
    r = random.Random(40)
    ink = "#0e0e16"
    body = circle(320, 78, 230, "url(#lit)") + circle(320, 78, 76, "url(#moon)") + ridge(23, 162, 8, "#5a5c76", 36)
    def crow(x, y, k, f, eye="#ffffff", tilt=0):
        return group(path("M-26 14L-12 4Q-12 -12 2 -18Q4 -28 14 -28Q22 -28 24 -20L36 -16L23 -13Q24 2 10 10Q0 16 -10 12Z", ink) + circle(16, -21, 2, eye) + path("M-8 2Q2 -6 12 -6Q8 6 -6 10Z", "#2c2c42") + line("M2 12V20M8 11V19", ink, 2), x, y, tilt, f"{k * f} {k}")
    def flying(x, y, k, t):
        return group(path("M0 4Q-10 -4 -14 -18Q-26 -22 -38 -14Q-30 -14 -28 -10Q-22 -10 -21 -5Q-15 -4 -10 6L-20 16L-6 12Q2 14 8 9L20 8L10 3Q20 -8 34 -10Q28 -20 14 -20Q4 -10 0 4Z", ink), x, y, t, k)
    # A coat on a scarecrow's cross. Thirty-nine of them are the coat.
    body += box(316, 56, 8, 148, "#4a3a34", 2) + box(222, 74, 196, 8, "#4a3a34", 2) + path("M320 60Q352 62 402 76Q414 92 398 98L366 100Q372 150 392 196L372 184L362 200L346 186L332 202L318 186L302 202L288 186L272 198L250 196Q268 150 274 100L242 98Q226 92 238 76Q288 62 320 60Z", "url(#coat)")
    edges = [(250, 92, -1), (268, 104, -1), (392, 92, 1), (372, 104, 1), (284, 122, -1), (356, 124, 1), (276, 144, -1), (366, 146, 1), (302, 108, 1), (338, 110, -1), (312, 136, -1), (336, 146, 1), (290, 166, 1), (350, 168, -1), (320, 172, 1), (266, 178, -1), (378, 180, 1)]
    body += "".join(group(path("M-26 14L-12 4Q-12 -12 2 -18Q4 -28 14 -28Q22 -28 24 -20L36 -16L23 -13Q24 2 10 10Q0 16 -10 12Z", ink, stroke="#5a5c7a", stroke_width=1.2) + circle(16, -21, 2.6, "#ffffff"), x, y, 0, f"{.72 * f} .72") for x, y, f in edges)
    body += circle(320, 42, 16, "#a89078") + path("M304 38Q308 24 320 24Q332 24 336 38Z", "#8a7460") + "".join(line(d, "#3a2c28", 2) for d in ("M310 40l6 6m0 -6l-6 6", "M324 40l6 6m0 -6l-6 6", "M312 51q8 5 16 0m-12 0v4m4 -3v4m4 -5v4")) + path("M300 28L298 8L309 17L320 2L331 17L342 8L340 28Q320 20 300 28Z", "url(#gold)", stroke="#5a3a10", stroke_width=1.2) + crow(402, 58, .82, 1) + crow(238, 58, .82, -1)
    # The rest are coming back.
    body += "".join(flying(*c) for c in [(80, 44, .9, -8), (150, 26, .7, 10), (190, 74, .6, -14), (46, 100, .6, 6), (116, 92, .5, -4), (470, 30, .7, -12), (530, 60, .95, 8), (596, 28, .6, -4), (584, 108, .6, 12), (486, 94, .5, 6)])
    body += "".join(line(f"M{x} 200V{y}", "#2a2a3a", 5) for x, y in [(30, 148), (110, 148), (190, 150), (450, 150), (530, 148), (612, 148)]) + line("M0 162H200M440 162H640M0 178H200M440 178H640", "#2a2a3a", 3.4) + crow(66, 144, .7, 1) + crow(152, 144, .7, 1) + crow(488, 144, .7, -1) + crow(574, 144, .7, -1) + path("M0 200V190Q160 182 320 190Q480 182 640 192V200Z", "#1a1a28") + "".join(line(f"M{x} 194q{d} -12 {d * 2} -{h}", "#1a1a28", 1.8) for x, d, h in [(r.uniform(0, 640), r.uniform(-3, 3), r.uniform(12, 24)) for _ in range(50)])
    body += "".join(leaf(x, y, 17, t, "#16161f", "#4a4c66", .2) for x, y, t in [(210, 40, 40), (430, 120, 100), (206, 126, -30), (446, 12, 60), (252, 24, 130)])
    save("corvid_murder_of_crows", defs, body)


BANNERS = (albedo_mirror_queen, glass_thousand_cuts, equinox_twin_blades, hush_silent_film, cadence_last_aria, chorus_cathedral,
           klaxon_last_trumpet, coil_heavyweight, tachyon_before_the_bell, corvid_murder_of_crows)
