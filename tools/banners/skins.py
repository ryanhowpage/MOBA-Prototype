"""The banners that come with a Deep Space or Flagship skin, one function each,
named after the skin (build.py runs them all; the rules at its top hold here too).

Each shows a scene from the skin's story, never the Voyager in person, so it
works for whoever wears it.
"""
import math
import random
import re

from build import W, glow, grad, save, stars


# ------------------------------------------------------------ small tools

def solid(d):
    """`d` with its curves cut in half, if every point it stops at is on one level or
    upright line. Godot sizes a gradient by those points alone and would leave the
    shape out.
    """
    out, stops, at, flat = "", [], (0.0, 0.0), re.findall(r"([A-Za-z])([^A-Za-z]*)", d)
    if any(c not in "MLHVQCZ" for c, _ in flat) or not any(c in "QC" for c, _ in flat):
        return d
    for c, rest in flat:
        n = [float(v) for v in re.findall(r"-?\d*\.?\d+", rest)]
        if c in "HV":
            at = (n[-1], at[1]) if c == "H" else (at[0], n[-1])
            stops.append(at)
        size = {"M": 2, "L": 2, "Q": 4, "C": 6}.get(c)
        if not size:
            out += c + rest
            continue
        for i in range(0, len(n), size):
            p = [at] + [(n[j], n[j + 1]) for j in range(i, i + size, 2)]
            at = p[-1]
            stops.append(at)
            if c in "ML":
                out += f"{c}{at[0]:g} {at[1]:g}"
                continue
            left, right = [], [at]
            while len(p) > 1:
                p = [((a[0] + b[0]) / 2, (a[1] + b[1]) / 2) for a, b in zip(p, p[1:])]
                left.append(p[0])
                right.insert(0, p[-1])
            out += "".join(c + " ".join(f"{x:.2f} {y:.2f}" for x, y in half) for half in (left, right[1:]))
    return out if min(max(q[k] for q in stops) - min(q[k] for q in stops) for k in (0, 1)) < 0.01 else d


def path(d, fill="none", **kw):
    if "url(" in fill or "url(" in str(kw.get("stroke")):
        d = solid(d)
    more = "".join(f' {k.replace("_", "-")}="{v}"' for k, v in kw.items())
    return f'<path d="{d}" fill="{fill}"{more}/>'


def line(d, color, width, **kw):
    return path(d, stroke=color, stroke_width=width, stroke_linecap="round", stroke_linejoin="round", **kw)


def circle(x, y, r, fill, **kw):
    more = "".join(f' {k.replace("_", "-")}="{v}"' for k, v in kw.items())
    return f'<circle cx="{x:.1f}" cy="{y:.1f}" r="{r:.1f}" fill="{fill}"{more}/>'


def oval(x, y, rx, ry, fill, **kw):
    more = "".join(f' {k.replace("_", "-")}="{v}"' for k, v in kw.items())
    return f'<ellipse cx="{x:.1f}" cy="{y:.1f}" rx="{rx:.1f}" ry="{ry:.1f}" fill="{fill}"{more}/>'


def box(x, y, w, h, fill, r=0, **kw):
    more = "".join(f' {k.replace("_", "-")}="{v}"' for k, v in kw.items())
    return f'<rect x="{x:.1f}" y="{y:.1f}" width="{w:.1f}" height="{h:.1f}" rx="{r}" fill="{fill}"{more}/>'


def group(body, x=0, y=0, turn=0, k=1, **kw):
    more = "".join(f' {a.replace("_", "-")}="{v}"' for a, v in kw.items())
    size = k if isinstance(k, str) else f"{k}"
    return f'<g transform="translate({x:.1f} {y:.1f}) rotate({turn:.1f}) scale({size})"{more}>{body}</g>'


def ball(name, lit, mid, dark, x=0.35, y=0.3):
    """A round shaded surface, lit from the top left."""
    return (f'<radialGradient id="{name}" cx="{x}" cy="{y}" r="0.8"><stop offset="0" stop-color="{lit}"/>'
            f'<stop offset="0.5" stop-color="{mid}"/><stop offset="1" stop-color="{dark}"/></radialGradient>')


def poly(points):
    return "M" + "L".join(f"{x:.1f} {y:.1f}" for x, y in points) + "Z"


def star(n, out, inner, turn=-90.0):
    return poly([(math.cos(math.radians(turn + 180 * i / n)) * (inner if i % 2 else out),
                  math.sin(math.radians(turn + 180 * i / n)) * (inner if i % 2 else out)) for i in range(2 * n)])


def spark(x, y, r, color="#fff", opacity=1.0):
    q = r * 0.12
    return path(f"M{x} {y - r}Q{x + q} {y - q} {x + r} {y}Q{x + q} {y + q} {x} {y + r}Q{x - q} {y + q} {x - r} {y}Q{x - q} {y - q} {x} {y - r}Z", color, opacity=opacity)


def cloud(x, y, k, color, opacity=1.0):
    return group("".join(circle(*c, color) for c in [(-46, 6, 20), (-22, -6, 26), (8, -14, 30), (36, -2, 24), (58, 8, 16)])
                 + box(-62, 4, 134, 22, color, 11), x, y, k=k, opacity=opacity)


def ridge(seed, y, rough, color, step=20, **kw):
    r = random.Random(seed)
    pts = [(x, y + r.uniform(-rough, rough)) for x in range(-step, W + 2 * step, step)]
    return path(poly([(-step, 210)] + pts + [(W + step, 210)]), color, **kw)


def bolt(points, width, core="#ffffff", halo="#7fc4ff"):
    d = "M" + "L".join(f"{x} {y}" for x, y in points)
    return line(d, halo, width * 3.2, opacity=0.3) + line(d, halo, width * 1.8, opacity=0.6) + line(d, core, width)


# --------------------------------------------------------------- Flagship

def corona_sun_king():
    """Eclipse Season: one sun, five phases, totality in the middle."""
    defs = (grad("sky", [(0, "#12081f", 1), (0.62, "#4a1a3a", 1), (1, "#c2562c", 1)]) + glow("corona", "#ffcf6a", 1.0) + glow("small", "#ffb04a", 0.8)
            + ball("sun", "#fff8d8", "#ffd065", "#f08a30", 0.5, 0.5) + grad("ray", [(0, "#fff0b8", 0.95), (1, "#ffb04a", 0)], 0, 1, 0, 0)
            + grad("ground", [(0, "#2a1026", 1), (1, "#0c0612", 1)]))
    body = stars(51, 90, "#ffe6c8") + circle(320, 92, 210, "url(#corona)")
    for i in range(24):
        long = [104, 60, 78, 60][i % 4]
        body += group(path(f"M-7 0L0 {-long}L7 0Z", "url(#ray)", opacity=0.85), 320 + math.sin(math.tau * i / 24) * 58, 92 - math.cos(math.tau * i / 24) * 58, 15 * i)
    body += circle(320, 92, 64, "#fff3c4") + circle(320, 92, 59, "#0b0611") + path("M320 33A59 59 0 0 1 379 92A62 62 0 0 0 320 33Z", "#4a2038")
    body += circle(367, 53, 9, "url(#small)") + spark(367, 53, 17)
    # The phases on the way in and out.
    for x, y, bite in [(58, 122, 27), (136, 82, 13), (504, 82, -13), (582, 122, -27)]:
        body += circle(x, y, 46, "url(#small)") + circle(x, y, 23, "url(#sun)") + circle(x + bite, y - 3, 23, "#23102a")
    body += line("M20 160Q320 -60 620 160", "#ffd98a", 1.2, opacity=0.35, stroke_dasharray="2 7")
    # Domes and spires of the Star Court, looking up.
    body += ridge(5, 184, 3, "#5a2034") + oval(320, 214, 380, 38, "url(#ground)")
    for x, h, w in [(30, 30, 16), (96, 44, 20), (176, 28, 26), (244, 36, 14), (396, 36, 14), (464, 28, 26), (544, 44, 20), (610, 30, 16)]:
        body += path(f"M{x - w} 200V{190 - h * 0.3}Q{x - w} {182 - h * 0.7} {x} {180 - h}Q{x + w} {182 - h * 0.7} {x + w} {190 - h * 0.3}V200Z", "#170a1a")
        body += line(f"M{x} {180 - h}V{168 - h}", "#170a1a", 2.5) + circle(x, 166 - h, 2.6, "#ffd98a") + box(x - 2, 186 - h * 0.35, 4, 9, "#ffb04a", 2)
    save("corona_sun_king", defs, body)


def null_broken_idol():
    """Museum Of Nobody: the plinth is empty, the halo still hangs."""
    defs = (grad("sky", [(0, "#cfd4e2", 1), (0.7, "#8e97b2", 1), (1, "#5d6684", 1)]) + grad("floor", [(0, "#7b84a2", 1), (1, "#2c3350", 1)])
            + grad("beam", [(0, "#ffffff", 0.85), (1, "#ffffff", 0.05)]) + grad("gold", [(0, "#ffe9a6", 1), (0.5, "#d9a441", 1), (1, "#8a5a1e", 1)])
            + grad("stone", [(0, "#ffffff", 1), (1, "#aab2c8", 1)], 0, 0, 1, 1) + grad("night", [(0, "#060814", 1), (1, "#2a2f66", 1)]) + glow("lamp", "#ffffff"))
    body = "".join(box(x, 0, 2, 150, "#5d6684", opacity=0.25) for x in range(0, 640, 40))
    body += box(0, 0, 640, 12, "#eef1f8") + box(0, 12, 640, 4, "#79819c") + box(0, 136, 640, 10, "#eef1f8") + box(0, 146, 640, 60, "url(#floor)")
    body += "".join(line(f"M{320 + (x - 320) * 0.7:.0f} 146L{320 + (x - 320) * 2.2:.0f} 206", "#cfd4e2", 1, opacity=0.25) for x in range(-40, 700, 46))
    r = random.Random(7)
    for x, y, w, h in [(26, 40, 74, 78), (120, 32, 70, 92), (450, 32, 70, 92), (540, 40, 74, 78)]:
        body += box(x + 4, y + 6, w, h, "#3b4260", opacity=0.35) + box(x, y, w, h, "url(#gold)", 2) + box(x + 7, y + 7, w - 14, h - 14, "url(#night)")
        body += "".join(circle(r.uniform(x + 10, x + w - 10), r.uniform(y + 10, y + h - 10), r.choice([0.7, 1, 1.6]), "#fff") for _ in range(26))
        body += box(x + w / 2 - 9, y + h + 6, 18, 5, "url(#gold)", 1)
    # In each frame somebody is missing.
    def nobody(x, y, k):
        return group(path("M-20 40Q-22 6 -8 2Q-13 -2 -13 -12Q-13 -26 0 -26Q13 -26 13 -12Q13 -2 8 2Q22 6 20 40Z", "#c9d2f2", opacity=0.9), x, y, k=k)
    body += nobody(155, 84, 0.75) + nobody(485, 84, 0.75)
    body += path("M288 0H352L404 160H236Z", "url(#beam)")
    body += oval(320, 172, 92, 13, "#1d2340", opacity=0.45)
    body += path("M262 172L268 156H372L378 172Z", "url(#stone)") + box(276, 122, 88, 34, "url(#stone)") + path("M268 122L274 112H366L372 122Z", "#ffffff")
    body += box(300, 132, 40, 13, "url(#gold)", 2) + line("M282 122L292 134L288 144L298 156", "#4b5478", 1.6) + line("M356 112L350 122L357 131", "#4b5478", 1.4)
    # Two marble feet are all that stayed.
    body += path("M294 112V100Q294 95 300 95H306Q311 95 311 100V112Z", "#eef1f8") + path("M329 112V104L334 98L340 101L345 95V112Z", "#eef1f8") + line("M295 100H310M330 104H344", "#9aa3bd", 1.2)
    # The halo, and shards of night drifting up from where the statue was.
    halo = "".join(group(path("M-3.4 -32L0 -47L3.4 -32Z", "url(#gold)"), turn=20 * i) for i in range(18)) + circle(0, 0, 29, "none", stroke="url(#gold)", stroke_width=6) + circle(0, 0, 32, "none", stroke="#fff3c4", stroke_width=1)
    body += circle(320, 52, 66, "url(#lamp)", opacity=0.8) + group(halo, 320, 50, 6)
    for x, y, s, a in [(286, 88, 11, 20), (352, 84, 13, -25), (268, 62, 8, 60), (374, 58, 9, 10), (322, 80, 8, 45), (308, 58, 5, 5), (336, 50, 6, 70), (258, 98, 6, 15), (386, 98, 7, -40)]:
        body += group(path(f"M0 {-s * 1.5}L{s * .7} {-s * .2}L{s * .3} {s * 1.2}L{-s * .6} {s * .5}Z", "url(#night)", stroke="#ffffff", stroke_width=1.6) + circle(0, 0, 1, "#fff"), x, y, a)
    for s in (-1, 1):  # velvet ropes
        body += "".join(box(320 + s * x - 2.5, 146, 5, 36, "url(#gold)", 2) + circle(320 + s * x, 145, 5, "url(#gold)") + oval(320 + s * x, 183, 10, 3, "#8a5a1e") for x in (112, 196))
        body += line(f"M{320 + s * 112} 152Q{320 + s * 154} 182 {320 + s * 196} 152", "#8a2f52", 5)
    save("null_broken_idol", defs, body)


def regolith_dragonworks():
    """Do Not Feed: it already ate the sign."""
    defs = (grad("sky", [(0, "#1a0d12", 1), (0.6, "#45161a", 1), (1, "#a03a1c", 1)]) + glow("heat", "#ff8a3a", 0.95) + glow("eye", "#ffd65a", 1.0)
            + grad("scale", [(0, "#e2503a", 1), (0.6, "#a32430", 1), (1, "#4a1020", 1)]) + grad("horn", [(0, "#fff0c4", 1), (0.5, "#e0a840", 1), (1, "#8a5420", 1)], 0, 1, 0, 0)
            + grad("sign", [(0, "#ffd44a", 1), (1, "#f09a20", 1)]) + grad("rock", [(0, "#4a2a2c", 1), (1, "#120a10", 1)]))
    r = random.Random(12)
    body = circle(320, 120, 260, "url(#heat)")
    body += path("M0 0H640V200H560Q600 120 520 66Q430 14 320 14Q210 14 120 66Q40 120 80 200H0Z", "url(#rock)")
    body += line("M80 200Q40 120 120 66Q210 14 320 14Q430 14 520 66Q600 120 560 200", "#7a4034", 3)
    for x, h in [(150, 34), (198, 22), (246, 28), (400, 26), (446, 20), (496, 36)]:
        body += path(f"M{x - 10} 0L{x} {20 + h}L{x + 10} 0Z", "#241318")
    def side(s):
        out = path("M34 -44Q76 -58 92 -104Q98 -56 58 -22Z", "url(#horn)") + path("M58 -16Q96 -20 116 -48Q112 -8 66 8Z", "url(#horn)")
        out += path("M62 14L100 10L70 28Z M64 32L98 38L62 44Z", "#c23a34")
        return group(out, k=f"{s} 1")
    head = side(1) + side(-1)
    head += path("M-20 -52Q0 -62 20 -52L58 -26Q72 4 62 36L46 66H-46L-62 36Q-72 4 -58 -26Z", "url(#scale)")
    for x, y, h in [(0, -54, 26), (-15, -48, 18), (15, -48, 18)]:
        head += path(f"M{x - 7} {y + 6}L{x} {y - h}L{x + 7} {y + 6}Z", "url(#horn)")
    for row, n in [(-38, 3), (-27, 4), (-16, 3)]:  # brow scales
        head += "".join(path(f"M{(i - (n - 1) / 2) * 13 - 6.5:.1f} {row}h13q0 9 -6.5 12q-6.5 -3 -6.5 -12z", "#f2705a", opacity=0.5) for i in range(n))
    for s in (-1, 1):
        head += circle(35 * s, -8, 27, "url(#eye)", opacity=0.8) + path(f"M{14 * s} 2Q{30 * s} -26 {55 * s} -20Q{50 * s} 4 {14 * s} 2Z", "#ffe27a") + path(f"M{34 * s} -20Q{40 * s} -10 {35 * s} 1Q{29 * s} -9 {34 * s} -20Z", "#2a0c10")
        head += line(f"M{8 * s} 3Q{26 * s} -30 {60 * s} -25", "#5a1420", 5)
    # The snout over the sign it is chewing.
    snout = path("M-30 8Q0 -8 30 8L48 40Q46 58 0 58Q-46 58 -48 40Z", "#d2432f") + path("M-30 8Q0 -8 30 8L36 20Q0 8 -36 20Z", "#f2705a", opacity=0.7)
    snout += "".join(oval(14 * s, 30, 6, 4.5, "#2a0c10") for s in (-1, 1))
    plate = group(path("M0 -50Q6 -50 10 -44L54 32Q58 42 47 42H-47Q-58 42 -54 32L-10 -44Q-6 -50 0 -50Z", "#241318") + path("M0 -42L46 34H-46Z", "url(#sign)")
                  + line("M-6 14L14 -4", "#241318", 5) + circle(15, -7, 4.5, "#241318") + circle(18, -2, 4.5, "#241318") + oval(-9, 17, 13, 9.5, "#241318") + line("M-17 0L17 27", "#d8322a", 6), 0, 78, -8, 1.12)
    teeth = "".join(path(f"M{x - 5} 50L{x} {66 if abs(x) < 30 else 72}L{x + 5} 50Z", "#fff6dc") for x in (-38, -26, -13, 0, 13, 26, 38))
    body += group(head + plate + snout + teeth, 320, 92, 0, 0.84)
    body += "".join(path(f"M{x} {y}l{s} {-s * 0.6:.1f}l{s * 0.4:.1f} {s}z", "#f0a828") for x, y, s in [(262, 184, 7), (384, 178, 9), (398, 190, 6), (246, 172, 5)])
    # A hazard rail in front, with one bar bent out of the way.
    for a, c in [(0, 206), (434, 640)]:
        body += box(a, 150, c - a, 15, "#ffc93a") + "".join(path(f"M{x} 150h12l-9 15h-12z", "#1c1216") for x in range(a + 10, c - 4, 26))
        body += "".join(box(x, 140, 8, 60, "#6a5a58", 2) for x in range(a + 24, c, 74))
    body += line("M206 157Q232 158 240 178", "#ffc93a", 12) + line("M434 157Q412 152 404 134", "#ffc93a", 12)
    for _ in range(46):
        body += circle(r.uniform(90, 550), r.uniform(10, 195), r.choice([0.9, 1.3, 2.1]), r.choice(["#ffd27a", "#ff8a3a"]), opacity=round(r.uniform(0.4, 1), 2))
    save("regolith_dragonworks", defs, body)


def antlers(k=1.0):
    d = ""
    for s in (-1, 1):
        d += f"M{2 * s} 0Q{6 * s} -14 {18 * s} -20Q{32 * s} -26 {30 * s} -46M{12 * s} -17Q{12 * s} -30 {8 * s} -36M{24 * s} -24Q{25 * s} -34 {20 * s} -44M{29 * s} -32Q{38 * s} -36 {42 * s} -46"
    return line(d, "#0a1026", 3.4 * k)


def vesper_moon_hunter():
    """The Long Night Hunt: the stag, the moon and the shot not yet taken."""
    defs = (grad("sky", [(0, "#050a20", 1), (0.6, "#16285e", 1), (1, "#4a6fb0", 1)]) + glow("halo", "#cfe2ff", 0.9) + ball("moon", "#ffffff", "#dfe9ff", "#93aede")
            + grad("mist", [(0, "#a9c6f2", 0), (1, "#a9c6f2", 0.55)]))
    body = stars(61, 110) + circle(320, 88, 230, "url(#halo)") + circle(320, 88, 80, "url(#moon)")
    body += "".join(oval(x, y, a, b, "#8ea8d8", opacity=0.45) for x, y, a, b in [(290, 62, 15, 12), (356, 50, 9, 7), (366, 96, 17, 14), (276, 108, 9, 8), (330, 34, 6, 5), (306, 132, 12, 8)])
    # The hunter in the stars, its bow drawn at the moon.
    archer = [(94, 40), (112, 66), (104, 98), (86, 130), (124, 128), (112, 66), (150, 60), (176, 52)]
    bow = [(160, 18), (178, 32), (184, 54), (178, 78), (162, 94)]
    body += line("M" + "L".join(f"{x} {y}" for x, y in archer), "#9fc0ff", 1.1, opacity=0.6) + line("M" + "L".join(f"{x} {y}" for x, y in bow), "#dbe8ff", 1.6, opacity=0.8) + line("M160 18L146 60L162 94", "#9fc0ff", 0.8, opacity=0.7)
    body += line("M146 60L226 50", "#ffffff", 1.4) + path("M234 49L222 44L224 55Z", "#fff")
    body += "".join(spark(x, y, 5.5) for x, y in archer + bow)
    far = random.Random(3)
    def pine(x, y, h, c):
        return path(f"M{x} {y - h}L{x + h * .16} {y - h * .62}H{x + h * .08}L{x + h * .23} {y - h * .3}H{x + h * .1}L{x + h * .3} {y}H{x - h * .3}L{x - h * .1} {y - h * .3}H{x - h * .23}L{x - h * .08} {y - h * .62}H{x - h * .16}Z", c)
    body += ridge(8, 158, 5, "#2b4684") + "".join(pine(far.uniform(0, 640), 166, far.uniform(16, 32), "#2b4684") for _ in range(46))
    body += box(0, 140, 640, 60, "url(#mist)")
    body += path("M0 200V176Q120 160 214 170Q270 150 330 150Q392 150 430 170Q540 160 640 176V200Z", "#0a1026")
    body += "".join(pine(x, 184, h, "#0a1026") for x, h in [(12, 84), (44, 62), (76, 62), (118, 50), (152, 44), (196, 34), (450, 38), (492, 52), (528, 90), (566, 66), (600, 104), (632, 74)])
    stag = path("M-44 -2Q-46 -24 -26 -28Q0 -32 22 -30Q30 -36 34 -50L38 -62Q34 -66 36 -70L42 -68Q48 -74 54 -70L70 -60Q72 -54 64 -53L56 -52Q54 -36 46 -20Q42 -8 38 -2L40 40H34L28 4Q10 8 -16 4L-22 14L-20 40H-26L-32 14L-36 40H-42L-40 10Q-46 6 -44 -2Z", "#0a1026")
    stag += path("M24 0L18 40H12L16 2Z", "#0a1026") + path("M-43 -14Q-52 -16 -50 -6L-44 -4Z", "#0a1026") + group(antlers(), 45, -68, 8, 0.86) + circle(56, -63, 1.5, "#dff0ff")
    body += group(stag, 312, 113, 0, 1.0)
    save("vesper_moon_hunter", defs, body)


# ------------------------------------------------------------- Deep Space

def astronaut_last_knight():
    """For A Planet Nobody Remembers: a sword and shield left standing under it."""
    defs = (grad("sky", [(0, "#0a0a1c", 1), (0.7, "#2a1c3e", 1), (1, "#6a2a3c", 1)]) + ball("home", "#c8f0ff", "#3f8fd0", "#0e2450") + glow("air", "#7fc8ff", 0.8)
            + grad("steel", [(0, "#ffffff", 1), (0.5, "#b9c4d4", 1), (1, "#6b7890", 1)], 0, 0, 1, 0) + grad("gold", [(0, "#ffe39a", 1), (1, "#b8782a", 1)])
            + grad("red", [(0, "#d63a48", 1), (1, "#6a1424", 1)], 0, 0, 1, 1) + grad("moon", [(0, "#b7a9b4", 1), (1, "#4a3c50", 1)]))
    body = stars(71, 130) + circle(492, 62, 84, "url(#air)") + circle(492, 62, 40, "url(#home)")
    body += path("M462 46Q474 32 490 34Q496 42 486 48Q488 58 476 62Q464 58 462 46Z M500 62Q514 56 524 66Q522 82 508 88Q498 78 500 62Z M500 32Q510 30 518 38L508 42Z", "#5fbf7a", opacity=0.9) + line("M456 72Q480 82 506 70M470 30Q492 24 516 36", "#ffffff", 3, opacity=0.6)
    body += circle(492, 62, 40, "none", stroke="#dff6ff", stroke_width=1.4, opacity=0.8)
    body += path("M0 200V164Q90 146 190 154Q320 134 440 152Q560 144 640 162V200Z", "url(#moon)")
    body += "".join(oval(x, y, a, a * 0.24, "#3a2e42", opacity=0.6) + oval(x, y + a * 0.09, a * 0.86, a * 0.16, "#8a7c8c", opacity=0.7) for x, y, a in [(82, 176, 30), (196, 184, 20), (540, 178, 34), (440, 190, 17), (600, 164, 14), (132, 160, 10)])
    # A lander far off, and one line of boot prints.
    body += group(path("M-14 0L-20 16M14 0L20 16M0 2V14", "none", stroke="#d8dce8", stroke_width=2) + path("M-12 -14L-6 -22H6L12 -14V2H-12Z", "#d8dce8") + circle(0, -11, 4, "#2a3a5c") + box(-15, 0, 30, 5, "url(#gold)"), 90, 146, 0, 0.9)
    body += "".join(oval(118 + i * 17, 162 + (i % 2) * 5 + i * 0.6, 5, 2, "#3a2e42", opacity=0.8) for i in range(10))
    body += oval(328, 170, 90, 9, "#2a1f34", opacity=0.6)
    # The red cape on the hilt, in a wind that isn't there.
    body += path("M324 46Q372 34 408 56Q440 72 470 60Q452 92 456 120Q424 134 396 118Q366 104 330 122Z", "url(#red)") + path("M336 58Q376 56 404 76Q430 92 454 88M334 84Q368 82 398 102", "none", stroke="#f0707a", stroke_width=2, opacity=0.6)
    sword = path("M-7 0L-7 104L0 120L7 104V0Z", "url(#steel)") + path("M0 0V112", "none", stroke="#7a879e", stroke_width=1.6) + box(-32, -8, 64, 10, "url(#gold)", 4) + box(-4, -36, 8, 30, "#5a2a2a", 2) + circle(0, -40, 8, "url(#gold)")
    body += group(sword, 320, 56, 0, 1.0)
    shield = path("M0 -42Q18 -34 34 -34Q38 8 0 42Q-38 8 -34 -34Q-18 -34 0 -42Z", "url(#steel)") + path("M0 -34Q14 -28 27 -28Q30 5 0 33Q-30 5 -27 -28Q-14 -28 0 -34Z", "url(#red)") + group(path(star(8, 17, 7), "url(#gold)"), 0, -4)
    body += group(shield, 284, 134, -14, 1.0) + path("M236 174Q288 160 346 172L356 182H230Z", "#8a7c8c")
    body += spark(320, 74, 12) + spark(296, 108, 7)
    save("astronaut_last_knight", defs, body)


def feather(length, wide, color, vein):
    d = f"M0 0Q{wide} {-length * .35} {wide * .7} {-length * .75}Q{wide * .3} {-length} 0 {-length}Q{-wide * .8} {-length * .6} {-wide * .5} {-length * .25}Z"
    return path(d, color) + line(f"M0 {length * .12}Q{wide * .25} {-length * .5} 0 {-length * .95}", vein, 1.2) + "".join(line(f"M{wide * .1} {-length * t}l{wide * .5} {-length * .1}", vein, 0.7, opacity=0.7) for t in (.3, .45, .6, .75))


def glass_midnight_masquerade():
    """Unmasking At Midnight: the mask is off, the clock says twelve."""
    defs = (grad("sky", [(0, "#1a0612", 1), (0.6, "#5a0f2c", 1), (1, "#2a0818", 1)]) + grad("gold", [(0, "#fff0b4", 1), (0.45, "#e0aa3c", 1), (1, "#7a4a14", 1)]) + glow("candle", "#ffd98a", 0.9)
            + ball("dial", "#fff8e6", "#f0dcb4", "#b08a54", 0.5, 0.4) + grad("curtain", [(0, "#a01a3c", 1), (1, "#3a0818", 1)]))
    body = "".join(path(f"M{x} {y - 25}L{x + 16} {y}L{x} {y + 25}L{x - 16} {y}Z", "#7a1838" if (i + j) % 2 else "#12040c", opacity=0.55) for i, x in enumerate(range(0, 660, 32)) for j, y in enumerate((25, 75, 125, 175)))
    body += circle(320, 92, 240, "url(#candle)", opacity=0.75)
    ticks = "".join(group(box(-1.6 if i % 3 else -3, -76, 3.2 if i % 3 else 6, 9 if i % 3 else 14, "#3a1a10"), turn=30 * i) for i in range(12))
    clock = circle(0, 0, 94, "url(#gold)") + circle(0, 0, 86, "#3a1a10") + circle(0, 0, 82, "url(#dial)") + ticks + path("M-4 6L0 -72L4 6Z", "#1a0a0a") + path("M-6 6L-9 -34L0 -50L9 -34L6 6Z", "#1a0a0a")
    body += group(clock, 320, 88)
    for s in (-1, 1):  # curtains and chandeliers
        body += group("".join(path(f"M{x} 0Q{x + 12} 90 {x - 4 - x * 0.35:.0f} 200H{x + 24 - x * 0.3:.0f}Q{x + 34} 90 {x + 22} 0Z", "url(#curtain)", opacity=1 - 0.13 * (i % 2)) for i, x in enumerate(range(-10, 100, 20))), 0 if s > 0 else 640, 0, 0, f"{s} 1")
        x = 320 + s * 166
        body += line(f"M{x} 0V34", "#e0aa3c", 2) + line(f"M{x - 34} 44Q{x} 72 {x + 34} 44M{x - 18} 44Q{x} 58 {x + 18} 44", "#e0aa3c", 3)
        for d in (-34, -18, 0, 18, 34):
            body += circle(x + d, 32, 17, "url(#candle)") + box(x + d - 2, 34, 4, 11, "#fff3d8", 1) + path(f"M{x + d} 22Q{x + d + 4} 30 {x + d} 34Q{x + d - 4} 30 {x + d} 22Z", "#ffe27a")
    plumes = "".join(group(feather(l, w, c, v), x, y, a) for x, y, a, l, w, c, v in [
        (30, -14, 62, 92, 16, "#f4ece0", "#b0a088"), (34, -18, 40, 104, 17, "#c81e3c", "#6a0c1e"), (28, -20, 20, 88, 15, "#f4ece0", "#b0a088")])
    # A half mask: brow, eyes and a cheek line, with a ribbon.
    mask = line("M-70 4Q-104 0 -118 30Q-128 48 -112 62", "#c81e3c", 7) + line("M-70 6Q-94 18 -92 44Q-92 60 -104 72", "#8a1430", 6) + line("M70 4Q102 8 108 40Q112 58 126 62", "#c81e3c", 7) + plumes
    mask += path("M0 -14Q22 -36 60 -30Q84 -26 78 2Q72 34 40 36Q18 36 8 18Q4 12 0 12Q-4 12 -8 18Q-18 36 -40 36Q-72 34 -78 2Q-84 -26 -60 -30Q-22 -36 0 -14Z", "url(#gold)", stroke="#5a3210", stroke_width=2)
    for s in (-1, 1):
        mask += path(f"M{16 * s} 6Q{30 * s} -16 {60 * s} -8Q{54 * s} 16 {34 * s} 16Q{22 * s} 16 {16 * s} 6Z", "#14040c", stroke="#fff3c4", stroke_width=1.6)
        mask += line(f"M{10 * s} -8Q{30 * s} -28 {64 * s} -20", "#fff6d2", 1.6, opacity=0.9) + path(f"M{66 * s} -2l{4 * s} 6l{-4 * s} 6l{-4 * s} -6z", "#c81e3c")
    mask += path("M0 -26l7 10l-7 10l-7 -10z", "#e8304c", stroke="#fff3c4", stroke_width=1.4)
    body += group(mask, 320, 132, -7, 1.12) + spark(262, 116, 11) + spark(386, 108, 8)
    r = random.Random(2)
    body += "".join(group(box(-3, -1.5, 6, 3, r.choice(["#ffd76a", "#f4ece0", "#e8304c"])), r.uniform(110, 530), r.uniform(4, 196), r.uniform(0, 180), opacity=0.85) for _ in range(46))
    save("glass_midnight_masquerade", defs, body)


def rivet_thunderhead():
    """Heavy Weather: the forecast is one hammer, falling."""
    defs = (grad("sky", [(0, "#0a1230", 1), (0.55, "#24407c", 1), (1, "#6f93c4", 1)]) + glow("flash", "#d8efff", 1.0) + grad("steel", [(0, "#ffffff", 1), (0.45, "#a9bcd8", 1), (1, "#4a5f86", 1)])
            + grad("gold", [(0, "#ffe9a0", 1), (1, "#b87a24", 1)]) + grad("grip", [(0, "#8a5a34", 1), (1, "#3a2216", 1)], 0, 0, 1, 0))
    r = random.Random(17)
    body = "".join(group(cloud(0, 0, k, c), x, y, 180) for x, y, k, c in [(200, 4, 1.4, "#1f3468"), (440, 2, 1.5, "#1f3468"), (60, 12, 1.7, "#16264f"), (590, 14, 1.7, "#16264f"), (320, -14, 1.3, "#16264f")])
    body += circle(320, 112, 230, "url(#flash)", opacity=0.75)
    body += "".join(line(f"M{x:.0f} {y:.0f}l-9 26", "#cfe4ff", 1.1, opacity=0.4) for x, y in [(r.uniform(0, 650), r.uniform(40, 180)) for _ in range(90)])
    body += bolt([(150, 44), (166, 74), (146, 88), (172, 124), (158, 134), (178, 172)], 2.6) + bolt([(498, 42), (476, 78), (500, 92), (470, 130), (486, 140), (468, 176)], 2.6) + bolt([(560, 60), (574, 92), (560, 100), (580, 140)], 1.6) + bolt([(76, 60), (62, 96), (78, 106), (58, 148)], 1.6)
    head = path("M-66 -30L-56 -40H56L66 -30V26L56 36H-56L-66 26Z", "url(#steel)", stroke="#24365c", stroke_width=2.5)
    head += "".join(box(x, -44, 19, 84, "url(#gold)", 3, stroke="#5a3a14", stroke_width=1.6) for x in (-62, 43))
    head += line("M-30 -2L-14 -22L2 -2L18 -22M-30 18L-14 -2L2 18L18 -2", "#6fd0ff", 4) + line("M-54 -34H54", "#ffffff", 2, opacity=0.8)
    grip = box(-9, -124, 18, 86, "url(#grip)", 3) + "".join(line(f"M-9 {y}L9 {y + 8}", "#d8a860", 3) for y in range(-116, -44, 14)) + box(-13, -130, 26, 10, "url(#gold)", 3)
    trail = "".join(path(f"M{x} -40L{x + 5} {-40 - h}L{x + 10} -40Z", "#dff2ff", opacity=0.5) for x, h in [(-58, 80), (-40, 130), (-22, 70), (14, 74), (32, 136), (48, 84)])
    body += group(trail + grip + head, 326, 118, 12, 1.0)
    for pts in ([(262, 110), (238, 96), (244, 118), (214, 112)], [(396, 146), (420, 140), (414, 160), (442, 160)], [(300, 164), (294, 182), (308, 184), (302, 204)]):
        body += bolt(pts, 2.0)
    body += "".join(cloud(x, y, k, c, 0.97) for x, y, k, c in [(110, 196, 1.5, "#dfe9f6"), (250, 206, 1.2, "#f4f8fd"), (400, 208, 1.3, "#f4f8fd"), (540, 196, 1.6, "#dfe9f6"), (8, 188, 1.2, "#c4d5ec"), (640, 188, 1.2, "#c4d5ec")])
    save("rivet_thunderhead", defs, body)


def sable_jackal_of_the_dead():
    """The Weighing Of The Heart: a heart on one pan, a feather on the other."""
    defs = (grad("sky", [(0, "#0d1f2c", 1), (0.5, "#5a4426", 1), (1, "#e0a040", 1)]) + glow("sun", "#ffe08a", 1.0) + grad("gold", [(0, "#fff2ba", 1), (0.5, "#e0a838", 1), (1, "#7a4a14", 1)])
            + grad("sand", [(0, "#c98a3a", 1), (1, "#4a2a16", 1)]) + grad("pillar", [(0, "#a8763c", 1), (0.4, "#e0b068", 1), (1, "#5a3418", 1)], 0, 0, 1, 0) + ball("heart", "#ff9a8a", "#d8323c", "#6a0c1e"))
    body = stars(33, 50, "#ffe9b8") + circle(320, 84, 220, "url(#sun)") + circle(320, 84, 58, "#fff0b8", opacity=0.9)
    for x, h in [(196, 58), (444, 58), (240, 36), (400, 36)]:
        body += path(f"M{x - h} 168L{x} {168 - h}L{x + h} 168Z", "#b87830") + path(f"M{x} {168 - h}L{x + h} 168H{x + h * .15}Z", "#6a3e1c")
    body += ridge(9, 166, 2, "url(#sand)", 40)
    for x in (44, 116, 524, 596):  # temple columns
        body += box(x - 17, 34, 34, 150, "url(#pillar)") + path(f"M{x - 17} 40Q{x - 28} 26 {x - 27} 14H{x + 27}Q{x + 28} 26 {x + 17} 40Z", "url(#gold)") + box(x - 24, 180, 48, 20, "#5a3418")
        body += "".join(box(x - 17, y, 34, 5, c) for y, c in [(48, "#1f9a9a"), (56, "#c0402c"), (164, "#1f9a9a"), (172, "#e0a838")])
        body += path(f"M{x - 9} 100Q{x} 88 {x + 9} 100Q{x} 110 {x - 9} 100Z", "#3a2010") + circle(x, 100, 4, "#4fd0c8") + line(f"M{x - 2} 107Q{x - 4} 118 {x - 10} 120M{x + 4} 107V118", "#3a2010", 2.4) + line(f"M{x - 12} 92Q{x} 82 {x + 12} 92", "#3a2010", 2.4)
    body += box(0, 0, 640, 14, "#7a4a22") + "".join(box(x, 3, 12, 8, c) for x, c in zip(range(4, 640, 18), ["#1f9a9a", "#e0a838", "#c0402c"] * 12))
    # The scale: level, for now.
    body += path("M296 192L304 180H336L344 192Z", "url(#gold)") + box(315, 48, 10, 134, "url(#gold)") + circle(320, 116, 8, "#1f9a9a", stroke="#fff2ba", stroke_width=2)
    body += line("M218 56Q270 36 320 48Q370 36 422 56", "url(#gold)", 7) + line("M218 56Q270 36 320 48Q370 36 422 56", "#fff6d2", 1.4, opacity=0.8)
    jackal = path("M-12 14L-12 -4L-15 -34L-5 -14H5L15 -34L12 -4L12 2L34 10L32 17L12 18V26H-12Z", "#14100e") + path("M-10 -4L-12 -24L-6 -10Z M10 -4L12 -24L6 -10Z", "#e0a838") + path("M0 2L9 0L8 5Z", "#5fe8e0") + box(-13, 20, 26, 8, "url(#gold)", 2)
    body += group(jackal, 320, 34, 0, 0.95)
    for x in (222, 418):
        body += line(f"M{x} 56L{x - 28} 124M{x} 56L{x + 28} 124M{x} 56V120", "#ffe39a", 1.4) + path(f"M{x - 36} 122H{x + 36}Q{x + 26} 144 {x} 144Q{x - 26} 144 {x - 36} 122Z", "url(#gold)") + line(f"M{x - 36} 122H{x + 36}", "#fff6d2", 2)
    body += circle(222, 102, 40, "url(#sun)", opacity=0.5) + path("M222 121C192 104 196 80 212 82Q220 83 222 91Q224 83 232 82C248 80 252 104 222 121Z", "url(#heart)") + line("M208 90Q203 96 206 103", "#ffd8cc", 3)
    body += group(feather(58, 13, "#e8fbf8", "#1f9a9a"), 404, 121, 34)
    save("sable_jackal_of_the_dead", defs, body)


def bat(x, y, k, turn=0, c="#0c0410"):
    return group(path("M0 -4L3 -9L4 -4Q14 -16 34 -14Q28 -8 30 2Q22 -3 17 4Q10 0 4 8L0 12L-4 8Q-10 0 -17 4Q-22 -3 -30 2Q-28 -8 -34 -14Q-14 -16 -4 -4L-3 -9Z", c), x, y, turn, k)


def umbra_the_count():
    """Do Not Open Before Dark: somebody is a little early."""
    defs = (grad("sky", [(0, "#10040e", 1), (0.6, "#4a0c22", 1), (1, "#8a1c2c", 1)]) + ball("moon", "#ffe8d8", "#f0a08a", "#a83a3c") + glow("halo", "#ff7a6a", 0.75) + glow("inside", "#ff3a4a", 1.0)
            + grad("lid", [(0, "#5a3040", 1), (1, "#1c0a14", 1)], 0, 0, 1, 1) + grad("stone", [(0, "#5a4450", 1), (1, "#1a0e18", 1)]) + grad("gold", [(0, "#ffe39a", 1), (1, "#9a6420", 1)]))
    body = stars(19, 50, "#ffd8d0") + circle(320, 66, 200, "url(#halo)") + circle(320, 66, 62, "url(#moon)") + oval(300, 50, 13, 10, "#c86a5c", opacity=0.4) + oval(342, 84, 10, 8, "#c86a5c", opacity=0.4)
    # The castle on the hill, one window awake.
    castle = path("M-60 40V-6H-52V-14H-44V-6H-36V-34L-26 -62L-16 -34V-12H-6V-50L6 -84L18 -50V-12H28V-26L38 -50L48 -26V-6H60V40Z", "#1c0812") + "".join(box(x, y, 5, 9, "#ffb04a", 2) for x, y in [(-29, -26), (4, -40), (35, -16)])
    body += path("M420 200Q470 130 530 122Q590 128 640 160V200Z", "#1c0812") + group(castle, 530, 104, 0, 1.0)
    def tree(x, y, s, k):
        return group(line("M0 0Q-4 -40 4 -66Q8 -90 0 -116M2 -56Q-20 -70 -34 -96M-14 -72Q-30 -72 -42 -80M4 -70Q24 -84 32 -110M16 -80Q34 -84 46 -80M1 -92Q-10 -104 -12 -118", "#14060f", 6), x, y, 0, f"{s * k} {k}")
    body += tree(70, 196, 1, 1.15) + tree(168, 190, -1, 0.8)
    body += path("M0 200V176Q150 158 320 166Q480 160 640 180V200Z", "#14060f")
    for x, y, k in [(120, 178, 1.0), (214, 174, 0.8), (470, 176, 0.9), (30, 184, 0.9)]:
        body += group(path("M-14 0V-28Q-14 -42 0 -42Q14 -42 14 -28V0Z", "url(#stone)") + line("M-7 -29H7M-7 -22H7M-4 -15H4", "#c8a8ac", 2), x, y, (x % 7) - 3, k)
    # The coffin, propped up and ajar.
    box_d = "M-26 -74H26L44 -38L28 62H-28L-44 -38Z"
    body += circle(312, 124, 120, "url(#inside)") + group(path(box_d, "#12060c", stroke="#7a4a30", stroke_width=6) + path("M-22 -68H22L38 -36L24 56H-24L-38 -36Z", "url(#inside)") + path("M-22 -68H22L38 -36L24 56H-24L-38 -36Z", "#c01c34", opacity=0.45), 308, 122, 0, 1.0)
    body += group("".join(path(f"M{x} -4Q{x + 10} -13 {x + 20} -4Q{x + 10} 3 {x} -4Z", "#fff0a0") + circle(x + 10, -4.5, 2.2, "#3a0610") for x in (-24, 0)), 292, 92, 0, 1.0)
    body += group(path(box_d, "url(#lid)", stroke="#8a5a3a", stroke_width=3) + path("M-20 -66H20L36 -36L22 54H-22L-36 -36Z", "none", stroke="#c08a3c", stroke_width=1.6) + bat(0, -28, 0.8, 0, "url(#gold)") + path("M0 -6l9 11l-9 13l-9 -13z", "#e8304c", stroke="#ffe39a", stroke_width=2) + line("M0 -18V-8M0 20V38", "#c08a3c", 1.6), 346, 126, 13, 1.0)
    body += line("M296 106Q302 102 310 105M296 112Q303 109 311 112M296 118Q303 116 311 119M297 124Q303 123 310 126", "#e8d8d8", 4.6)
    body += "".join(bat(*b) for b in [(226, 44, 0.75, -10), (412, 34, 0.9, 12), (262, 20, 0.45, 8), (446, 78, 0.5, -8), (376, 58, 0.42, 14), (124, 34, 0.6, 6), (566, 24, 0.55, -6)])
    body += oval(320, 194, 330, 13, "#c86a7c", opacity=0.28) + oval(200, 188, 140, 6, "#f0a0a8", opacity=0.18) + oval(470, 190, 130, 6, "#f0a0a8", opacity=0.18)
    save("umbra_the_count", defs, body)


def zerus_plague_doctor():
    """House Calls: the lamp is lit and the doctor is on the step."""
    defs = (grad("sky", [(0, "#0a1a16", 1), (0.6, "#1f4a34", 1), (1, "#5a8a44", 1)]) + glow("lamp", "#eaff9a", 1.0) + glow("fume", "#a8ff6a", 0.7) + grad("coat", [(0, "#2a3230", 1), (1, "#0a0e0e", 1)])
            + grad("bone", [(0, "#fff6dc", 1), (1, "#b09468", 1)]) + grad("wall", [(0, "#16302a", 1), (1, "#0c1a18", 1)]))
    body = stars(27, 40, "#dcffd0") + circle(320, 90, 210, "url(#lamp)", opacity=0.6)
    r = random.Random(5)
    # A crooked street, windows shut but for a few.
    for x, w, h, lean in [(-10, 84, 132, 3), (72, 70, 104, -4), (140, 62, 128, 4), (438, 66, 122, -4), (502, 74, 98, 3), (574, 80, 138, -3)]:
        house = box(0, -h, w, h + 10, "url(#wall)") + path(f"M-8 {-h}L{w / 2} {-h - 34}L{w + 8} {-h}Z", "#0c1a18") + box(w * .68, -h - 40, 9, 26, "#0c1a18")
        for wx in (.18, .6):
            for wy in (.2, .52):
                on = r.random() < 0.3
                house += box(w * wx, -h + h * wy, w * .22, h * .17, "#f0ff9a" if on else "#234a3c", 1) + line(f"M{w * (wx + .11):.1f} {-h + h * wy:.1f}v{h * .17:.1f}", "#0c1a18", 1.6)
        house += line(f"M4 {-h}V0M{w - 4} {-h}V0M4 {-h * .42:.0f}H{w - 4}", "#2a5444", 2)
        body += group(house, x, 176, lean)
    body += path("M0 200V174H640V200Z", "#0f211c") + "".join(oval(x + (y % 2) * 14, y, 12, 3, "#1f3c32") for y in (180, 187, 195) for x in range(4, 650, 30))
    # The street lamp.
    body += circle(424, 52, 74, "url(#lamp)") + line("M424 178V74", "#081210", 6) + path("M412 74H436L442 44H406Z", "#f6ffc0") + path("M400 44H448L424 26Z", "#081210") + line("M424 74V44M412 74L407 44M436 74L441 44", "#081210", 2) + box(414, 172, 20, 10, "#081210", 2)
    # The doctor: hat, beak, waxed coat, cane and bag.
    doc = path("M-22 -44Q-40 -10 -50 78H46Q40 0 20 -44Z", "url(#coat)") + path("M-28 -42Q0 -60 28 -42L42 -14Q0 -28 -44 -12Z", "#101616") + line("M-4 -30Q-8 20 -12 78M12 -26Q18 20 22 78", "#3e4a46", 1.6)
    doc += path("M-18 -48Q-20 -78 2 -80Q24 -80 24 -58Q24 -44 14 -42Q-8 -38 -18 -48Z", "#1a2222")
    doc += path("M8 -72Q26 -74 40 -62Q66 -50 78 -22Q56 -36 34 -40Q18 -40 8 -48Z", "url(#bone)", stroke="#5a4628", stroke_width=1.5) + line("M34 -52Q54 -46 72 -28", "#8a7048", 1.4) + "".join(circle(x, y, 1.1, "#5a4628") for x, y in [(40, -57), (49, -52), (57, -46)])
    doc += circle(20, -60, 9.5, "#2a2418") + circle(20, -60, 7, "#c8ff5a") + circle(18, -62, 2.4, "#fff")
    doc += oval(2, -80, 46, 7.5, "#0a0e0e") + path("M-20 -82L-16 -112H20L24 -82Z", "#141a1a") + path("M-19 -90H22.5L24 -82H-20Z", "#6a8a3a") + line("M-42 -82Q0 -90 46 -82", "#4a5a54", 1.4)
    doc += line("M34 -16Q46 -6 52 4", "#141a1a", 13) + circle(54, 7, 6.5, "#3a2a1c") + line("M54 0V80", "#6a4426", 4.5) + circle(54, -3, 5.5, "url(#bone)")
    doc += line("M-34 -14Q-48 6 -46 24", "#141a1a", 13) + path("M-70 34Q-70 28 -64 28H-34Q-28 28 -28 34V56H-70Z", "#4a2e1c") + line("M-56 28Q-49 18 -42 28", "#2a180e", 3) + path("M-52 36h6v4h4v6h-4v4h-6v-4h-4v-6h4z", "#eaffb0")
    for x, c in [(-12, "#c8ff5a"), (0, "#ffd84a"), (12, "#7affc0")]:
        doc += box(x - 4, 0, 8, 12, c, 2.5) + box(x - 2, -4, 4, 5, "#d8c8a0", 1)
    body += oval(312, 182, 70, 6, "#050a09", opacity=0.6) + group(doc, 308, 112, 0, 0.94)
    body += "".join(oval(x, y, a, b, "url(#fume)", opacity=0.75) for x, y, a, b in [(250, 186, 150, 26), (400, 190, 160, 22), (90, 184, 130, 24), (560, 184, 130, 26)])
    save("zerus_plague_doctor", defs, body)


def cordon_castle_gate():
    """Closed For The Season: gate down, chain on, snow falling."""
    defs = (grad("sky", [(0, "#1c2740", 1), (0.6, "#54698c", 1), (1, "#b0bfd2", 1)]) + grad("stone", [(0, "#b8b2a6", 1), (1, "#5e5a56", 1)]) + grad("dark", [(0, "#0e0c12", 1), (1, "#2c2226", 1)])
            + glow("fire", "#ffb04a", 1.0) + grad("wood", [(0, "#9a6238", 1), (1, "#4a2a18", 1)]) + grad("iron", [(0, "#6c7486", 1), (1, "#262a36", 1)]) + grad("gold", [(0, "#ffe39a", 1), (1, "#a8702a", 1)]))
    r = random.Random(44)
    def bricks(x, y, w, h, step=22):
        out = ""
        for j in range(int(h // 12)):
            for i in range(int(w // step) + 1):
                bx = x + i * step + (j % 2) * step / 2
                if bx + step - 3 < x + w and r.random() < 0.6:
                    out += box(bx, y + j * 12, step - 3, 9, r.choice(["#cfc9bc", "#8c867c", "#a49e92"]), 1.5, opacity=0.55)
        return out
    body = "".join(cloud(x, y, k, "#8a9ab4", 0.45) for x, y, k in [(90, 30, 1.2), (560, 24, 1.3)])
    body += ridge(14, 128, 14, "#7c8ca8", 46)
    body += box(0, 92, 640, 108, "url(#stone)") + bricks(0, 98, 640, 96) + "".join(box(x, 78, 20, 16, "#a49e92") + box(x - 1, 74, 22, 6, "#f4f8ff", 3) for x in range(6, 640, 36))
    for x in (186, 396):  # gate towers
        body += box(x, 34, 58, 166, "url(#stone)") + bricks(x, 48, 58, 150, 19) + box(x - 6, 30, 70, 12, "#8c867c") + "".join(box(x - 6 + i * 26, 14, 18, 18, "#b0aa9e") + box(x - 7 + i * 26, 10, 20, 6, "#f4f8ff", 3) for i in range(3))
        body += path(f"M{x + 23} 84V66Q{x + 29} 56 {x + 35} 66V84Z", "#1a161c")
    for x, s in [(215, 1), (425, -1)]:  # flags
        body += line(f"M{x} 14V-14", "#3a3030", 3) + path(f"M{x} 0l{26 * s} 5l{-7 * s} 5l{7 * s} 6l{-26 * s} -2z", "#a8283c")
    body += box(244, 44, 152, 156, "url(#stone)") + bricks(244, 50, 152, 40, 20) + "".join(box(247 + i * 30, 28, 20, 18, "#b0aa9e") + box(246 + i * 30, 24, 22, 6, "#f4f8ff", 3) for i in range(5))
    body += path("M260 200V116Q260 66 320 66Q380 66 380 116V200Z", "#4c4846") + path("M268 200V116Q268 74 320 74Q372 74 372 116V200Z", "url(#dark)")
    body += "".join(box(x, 76 + abs(x - 317) * .42, 8, 124, "url(#wood)", 1) for x in range(273, 370, 15))
    body += "".join(box(268, y, 104, 7, "url(#iron)", 1) for y in (108, 134, 160)) + "".join(circle(x, y + 3.5, 2.4, "#c8d0de") for y in (108, 134, 160) for x in range(277, 370, 15))
    body += "".join(path(f"M{x} 190l4 12l4 -12z", "url(#iron)") for x in range(273, 370, 15))
    # Crossed chains and one big lock.
    for s in (-1, 1):
        body += "".join(group(oval(0, 0, 6.5, 3.6, "none", stroke="#e2e8f2", stroke_width=2.6), 320 + s * (i - 5) * 9.6, 134 + (i - 5) * 7.4, s * 38) for i in range(11))
    body += line("M308 130V118Q308 106 320 106Q332 106 332 118V130", "#dfe5ee", 6) + box(299, 128, 42, 34, "url(#gold)", 5, stroke="#5a3a14", stroke_width=2) + circle(320, 141, 5, "#3a2410") + path("M317.500 143h5l2 11h-9z", "#3a2410")
    for x in (250, 390):  # torches
        body += circle(x, 100, 46, "url(#fire)") + box(x - 3, 106, 6, 24, "#4a3020", 2) + path(f"M{x} 78Q{x + 11} 94 {x + 6} 106H{x - 6}Q{x - 11} 94 {x} 78Z", "#ff9a30") + path(f"M{x} 90Q{x + 5} 99 {x + 3} 106H{x - 3}Q{x - 5} 99 {x} 90Z", "#fff0a0")
    body += path("M0 200V182Q60 172 130 180Q190 170 250 184Q320 192 390 184Q450 170 510 180Q580 172 640 182V200Z", "#f4f8ff") + path("M0 200V192Q160 184 320 194Q480 184 640 192V200Z", "#cddaea")
    body += "".join(circle(r.uniform(0, 640), r.uniform(0, 196), r.choice([1, 1.5, 2.3, 3]), "#ffffff", opacity=round(r.uniform(0.5, 1), 2)) for _ in range(130))
    save("cordon_castle_gate", defs, body)


def quasar_spiral_arm():
    """Two Turns Since Breakfast: a galaxy, stirred clockwise."""
    defs = (grad("sky", [(0, "#0a0c30", 1), (1, "#2c2a7c", 1)], 0, 0, 1, 1) + ball("coffee", "#5a4ad0", "#241a6c", "#0a0828", 0.5, 0.5) + glow("core", "#ffffff", 1.0) + glow("haze", "#8a9cff", 0.6)
            + ball("cup", "#ffffff", "#dfe4fa", "#8e98cc") + ball("yolk", "#fff6b0", "#ffc83a", "#e88a1c") + grad("silver", [(0, "#ffffff", 1), (1, "#8a94c0", 1)], 0, 0, 1, 1) + ball("toast", "#f8d49a", "#d89a4c", "#8a4e20"))
    r = random.Random(90)
    # The table is the night sky, in a check.
    body = "".join(box(x, y, 40, 40, "#3a3a98", opacity=0.35) for i, x in enumerate(range(0, 640, 40)) for j, y in enumerate(range(0, 200, 40)) if (i + j) % 2) + stars(77, 120)
    body += circle(320, 106, 104, "#050418", opacity=0.4) + circle(320, 100, 98, "url(#cup)") + circle(320, 100, 90, "none", stroke="#6a78c8", stroke_width=2.5) + circle(320, 100, 82, "#b8c0e8")
    body += path("M388 58Q438 26 446 62Q450 90 402 90L398 78Q432 78 430 62Q426 46 394 70Z", "url(#cup)", stroke="#8e98cc", stroke_width=1.5) + circle(320, 100, 77, "#ffffff") + circle(320, 100, 71, "url(#coffee)")
    arms = ""
    for k in range(2):
        for band, (width, color, op) in enumerate([(17, "#7a6cf0", 0.35), (9, "#b8c4ff", 0.55), (3.4, "#ffffff", 0.9)]):
            pts = []
            for i in range(40):
                t = i / 39
                a, d = math.pi * k + t * 4.2, 9 + 57 * t ** 0.9
                pts.append(f"{math.cos(a) * d:.1f} {math.sin(a) * d:.1f}")
            arms += line("M" + "L".join(pts), color, width, opacity=op)
        for _ in range(60):
            t = r.uniform(0.08, 1)
            a, d = math.pi * k + t * 4.2 + r.gauss(0, 0.14), 9 + 57 * t ** 0.9 + r.gauss(0, 3.6)
            if d < 69:
                arms += circle(math.cos(a) * d, math.sin(a) * d, r.choice([0.8, 1.2, 1.9]), r.choice(["#fff", "#ffe6a0", "#a8f0ff", "#ffc0f0"]))
    body += group(arms + circle(0, 0, 34, "url(#core)") + circle(0, 0, 8, "#fff"), 320, 100)
    body += line("M262 60Q276 42 298 34", "#ffffff", 3, opacity=0.5)
    # Breakfast: an egg like a sun, toast, and the spoon that did it.
    body += oval(134, 108, 84, 80, "#050418", opacity=0.35) + circle(130, 100, 78, "url(#cup)") + circle(130, 100, 62, "none", stroke="#a8b2e0", stroke_width=2)
    body += path("M84 92Q82 58 116 62Q136 48 156 66Q184 72 174 100Q182 130 150 134Q124 150 106 132Q78 128 84 92Z", "#ffffff") + path("M98 126Q124 142 150 128", "none", stroke="#c8d0f0", stroke_width=3) + circle(129, 98, 44, "url(#core)", opacity=0.4) + circle(129, 98, 21, "url(#yolk)") + oval(122, 90, 6, 4, "#fffbe0")
    body += group(path("M-34 30V-10Q-46 -34 -18 -36H18Q46 -34 34 -10V30Q34 36 28 36H-28Q-34 36 -34 30Z", "#8a4e20") + path("M-28 28V-10Q-38 -28 -16 -30H16Q38 -28 28 -10V28Z", "url(#toast)") + path(star(5, 17, 7.5), "#fff0b0"), 548, 104, 16, 1.25)
    body += group(path("M-11 0Q-11 -24 0 -24Q11 -24 11 0Q11 14 4 18L3 86Q0 92 -3 86L-4 18Q-11 14 -11 0Z", "url(#silver)", stroke="#6a78c8", stroke_width=1.2) + oval(0, -4, 6.5, 12, "#b8c0e8"), 460, 122, 24, 0.95)
    save("quasar_spiral_arm", defs, body)


def chorus_main_stage():
    """Farewell Show, Night Nine: from the ninth row."""
    defs = (grad("sky", [(0, "#120618", 1), (0.6, "#4a0c44", 1), (1, "#a01a68", 1)]) + grad("pink", [(0, "#ff7ac0", 0.85), (1, "#ff7ac0", 0)]) + grad("cyan", [(0, "#7ae8ff", 0.8), (1, "#7ae8ff", 0)]) + grad("gold", [(0, "#ffe27a", 0.85), (1, "#ffe27a", 0)])
            + glow("spot", "#ffd6f0", 1.0) + ball("cone", "#5a4a68", "#2a2034", "#100a18", 0.5, 0.5) + grad("star", [(0, "#fff6c0", 1), (1, "#ffb42a", 1)]) + grad("deck", [(0, "#ff9ad4", 1), (1, "#6a1450", 1)]))
    r = random.Random(9)
    body = circle(320, 90, 240, "url(#spot)", opacity=0.65)
    for x, a, c in [(214, 34, "cyan"), (250, 14, "pink"), (286, -10, "gold"), (354, 10, "gold"), (390, -14, "pink"), (426, -34, "cyan"), (180, 56, "pink"), (460, -56, "pink")]:
        body += group(path("M-4 0H4L34 210H-34Z", f"url(#{c})"), x, 20, a)
    # The lighting arch.
    body += line("M176 178V66Q176 14 320 14Q464 14 464 66V178", "#1a1024", 13) + line("M176 178V66Q176 14 320 14Q464 14 464 66V178", "#8a7a9c", 2) + "".join(circle(x, y, 5, "#fff6e0") for x, y in [(182, 48), (200, 34), (228, 24), (260, 18), (380, 18), (412, 24), (440, 34), (458, 48)])
    def stack(x):
        out = ""
        for i, (y, h) in enumerate([(50, 34), (86, 40), (128, 50)]):
            out += box(x - 29, y, 58, h, "#17101f", 4, stroke="#4a3a58", stroke_width=1.6)
            d = h * 0.38
            c = ["#ffd23a", "#ff3a94", "#3ad0f0"][i]
            out += "".join(circle(x + q, y + h / 2, s, f, **kw) for q in ((-14, 14) if i == 0 else (0,)) for s, f, kw in [(d * (0.8 if i == 0 else 1), "url(#cone)", {"stroke": c, "stroke_width": 3}), (d * 0.34, c, {})])
        return out
    body += "".join(stack(x) for x in (112, 528)) + "".join(line(f"M{x + s * k} {128 - k * .6:.0f}Q{x + s * (k + 12)} 152 {x + s * k} {176 + k * .3:.0f}", "#ffc0e4", 2.4, opacity=0.6) for x, s in [(112, -1), (528, 1)] for k in (38, 54, 70))
    body += path("M196 178L224 148H416L444 178Z", "url(#deck)") + box(196, 178, 248, 8, "#ffe0f2") + "".join(circle(x, 182, 2.6, "#ff3a94") for x in range(206, 440, 14))
    # The star, its microphone, and nobody at it yet.
    body += circle(320, 66, 84, "url(#spot)") + group(path(star(5, 42, 18), "url(#star)", stroke="#fff", stroke_width=3, stroke_linejoin="round"), 320, 66) + "".join(spark(x, y, s) for x, y, s in [(290, 34, 9), (360, 46, 11), (344, 98, 7)])
    body += line("M320 168V112", "#241630", 4) + path("M306 170H334L328 164H312Z", "#241630") + line("M320 114L332 106", "#241630", 4) + group(box(-6, -13, 12, 18, "#e8e0f0", 6) + line("M-6 -4H6M-6 -8H6", "#8a7a9c", 1.2) + box(-4, 5, 8, 10, "#241630", 2), 337, 101, 52)
    body += "".join(group(box(-3, -1.5, 6, 3, r.choice(["#ffd23a", "#ff7ac0", "#7ae8ff", "#ffffff"])), r.uniform(60, 580), r.uniform(4, 150), r.uniform(0, 180)) for _ in range(90))
    # The crowd: heads, raised hands, nine of them holding up a light.
    crowd = "".join(circle(x + r.uniform(-4, 4), 196 + r.uniform(-4, 4), 13, "#0c0512") for x in range(0, 650, 21))
    for i, x in enumerate(range(16, 640, 34)):
        h = r.uniform(18, 34)
        crowd += line(f"M{x} 200Q{x + 3} {190 - h * .4:.0f} {x + r.uniform(-7, 7):.0f} {188 - h:.0f}", "#0c0512", 7)
        if i % 2 == 1:
            crowd += circle(x, 184 - h, 13, "url(#spot)", opacity=0.9) + circle(x, 184 - h, 3, "#fff")
    save("chorus_main_stage", defs, body + crowd)


def strafe_quick_draw():
    """Last Train At Noon: steam, mesas and a sun straight overhead."""
    defs = (grad("sky", [(0, "#3a7a94", 1), (0.45, "#f0b45a", 1), (1, "#e2743a", 1)]) + glow("sun", "#fff6c8", 1.0) + grad("mesa", [(0, "#c8542c", 1), (1, "#7a2a24", 1)]) + grad("far", [(0, "#e08a54", 1), (1, "#c86a48", 1)])
            + grad("sand", [(0, "#e8a454", 1), (1, "#8a4426", 1)]) + grad("iron", [(0, "#5a4a4c", 1), (0.35, "#2a2024", 1), (1, "#120c10", 1)]) + grad("brass", [(0, "#fff0a8", 1), (1, "#b07426", 1)]) + grad("red", [(0, "#d84a34", 1), (1, "#7a1c1c", 1)]))
    body = circle(320, 26, 200, "url(#sun)") + circle(320, 26, 20, "#fffdf0") + "".join(group(path("M-2 0L0 -34L2 0Z", "#fff6c8", opacity=0.7), 320 + math.sin(math.tau * i / 12) * 25, 26 - math.cos(math.tau * i / 12) * 25, 30 * i) for i in range(12))
    for x, w, h in [(60, 60, 60), (150, 34, 82), (560, 74, 66), (470, 30, 88)]:
        body += path(f"M{x - w} 150L{x - w * .8} {150 - h * .5}L{x - w * .66} {150 - h * .55}L{x - w * .6} {150 - h}H{x + w * .6}L{x + w * .68} {150 - h * .5}L{x + w * .8} {150 - h * .45}L{x + w} 150Z", "url(#far)")
    for x, w, h in [(6, 70, 84), (628, 64, 92)]:
        body += path(f"M{x - w} 160L{x - w * .75} {160 - h}H{x + w * .6}L{x + w * .7} {160 - h * .5}L{x + w} 160Z", "url(#mesa)") + "".join(line(f"M{x - w * .7:.0f} {160 - h + d}H{x + w * .62:.0f}", "#e8783c", 3, opacity=0.5) for d in (12, 26))
    body += path("M0 200V146Q320 134 640 146V200Z", "url(#sand)")
    def cactus(x, y, k):
        return group(line("M0 0V-52M0 -20H-15V-36M0 -28H15V-46", "#3a5a34", 9) + line("M-2 -2V-50", "#6a8a4a", 1.6), x, y, 0, k)
    body += cactus(96, 164, 0.75) + cactus(562, 168, 0.95)
    # Smoke blown back along the train.
    puffs = random.Random(31)
    for i in range(20):
        t = i / 19
        body += circle(404 - 330 * t, 46 + 18 * t + puffs.uniform(-4, 4), 10 + 9 * t, "#fff4e2" if i % 2 else "#e8cdb4", opacity=round(0.95 - 0.6 * t, 2))
    # The engine, heading right, with two cars.
    train = "".join(circle(x, 163, 8, "#1a1014") + circle(x, 163, 3, "url(#brass)") for x in (92, 116, 152, 176, 212, 236))
    for x, c in [(82, "url(#red)"), (142, "#c8883c")]:
        train += box(x, 112, 54, 42, c, 3) + box(x - 3, 107, 60, 7, "#3a2224", 3) + "".join(box(x + 6 + i * 15, 120, 11, 14, "#fff0b8", 1) for i in range(3)) + box(x - 6, 150, 66, 5, "#2a1a1c")
    train += box(202, 122, 46, 32, "#3a2224", 2) + path("M202 122Q212 110 224 116Q236 108 248 122Z", "#1a1014") + box(196, 150, 60, 5, "#2a1a1c")
    train += box(262, 86, 52, 68, "url(#red)", 2) + box(256, 78, 64, 9, "#3a2224", 4) + box(270, 95, 34, 24, "#fff0b8", 2) + line("M287 95V119", "#7a1c1c", 2.5)
    train += box(312, 100, 98, 44, "url(#iron)", 6) + "".join(box(x, 99, 5, 46, "url(#brass)", 1) for x in (328, 356, 384)) + path("M338 101V90Q338 82 346 82Q354 82 354 90V101Z", "url(#brass)") + path("M368 101V94Q374 86 380 94V101Z", "url(#brass)")
    train += box(396, 76, 16, 28, "#1a1014") + path("M384 58H424L414 78H394Z", "#2a2024") + box(382, 54, 44, 6, "url(#brass)", 2)
    train += circle(411, 122, 21, "#2a2024") + circle(411, 122, 16, "#5a4a4c") + group(path(star(5, 10, 4), "url(#brass)"), 411, 122) + box(404, 86, 18, 14, "url(#brass)", 3) + circle(423, 93, 6, "#fffbe0")
    train += path("M414 146L448 170H406V146Z", "url(#red)") + "".join(line(f"M{416 + i * 7} {148 + i * 4.5}L{412 + i * 8} 170", "#ffd27a", 1.8) for i in range(4)) + box(258, 146, 158, 7, "url(#red)")
    for x, d in [(286, 18), (326, 18), (366, 11), (394, 11)]:
        train += circle(x, 172 - d, d, "#1a1014") + circle(x, 172 - d, d - 3, "none", stroke="#c83a2c", stroke_width=3) + "".join(line(f"M{x} {172 - d}L{x + math.cos(math.tau * i / 8) * (d - 4):.1f} {172 - d + math.sin(math.tau * i / 8) * (d - 4):.1f}", "#c83a2c", 1.5) for i in range(8)) + circle(x, 172 - d, 3, "url(#brass)")
    train += line("M286 160L346 154", "#d8c8b8", 4)
    body += circle(442, 93, 34, "url(#sun)") + train
    body += "".join(box(x, 173, 9, 9, "#5a3220", 1) for x in range(2, 640, 17)) + box(0, 171, 640, 3.5, "#d8c0a8") + ridge(6, 190, 2, "#b0622e", 30)
    save("strafe_quick_draw", defs, body)


def lumen_lucky_goldfish():
    """Please Do Not Tap The Glass: a very short visit to the aquarium."""
    defs = (grad("sky", [(0, "#0a2a3c", 1), (0.7, "#12606c", 1), (1, "#0c3a48", 1)]) + ball("water", "#c8fff8", "#4ac8d0", "#0f5a78", 0.4, 0.25) + ball("fish", "#ffd88a", "#ff8a2c", "#c84a1a") + grad("fin", [(0, "#ffb85a", 0.95), (1, "#fff0d0", 0.85)], 1, 0, 0, 0)
            + grad("gold", [(0, "#fff0a8", 1), (1, "#d8902a", 1)]) + glow("lamp", "#c8fff0", 0.8) + grad("shelf", [(0, "#c88a54", 1), (1, "#5a3420", 1)]) + ball("glove", "#ffffff", "#dfe6ee", "#8a9ab0"))
    # Two portholes onto space, prizes on the shelf.
    body = "".join(line(f"M{x} 0V166", "#0a2a3c", 3, opacity=0.5) for x in range(20, 640, 60)) + circle(320, 96, 240, "url(#lamp)", opacity=0.75)
    for x in (80, 560):
        body += circle(x, 74, 52, "#8ab4b8") + circle(x, 74, 44, "#050c22") + "".join(circle(x + math.cos(i * 2.4) * 5.6 * math.sqrt(i), 74 + math.sin(i * 2.4) * 5.6 * math.sqrt(i), 0.8 + (i % 3) * 0.5, "#fff") for i in range(1, 50)) + "".join(circle(x + math.cos(math.tau * i / 8) * 48, 74 + math.sin(math.tau * i / 8) * 48, 2.4, "#3a6a70") for i in range(8))
    body += circle(562, 82, 19, "#e8a04a") + oval(562, 82, 32, 7, "none", stroke="#ffe0a0", stroke_width=3) + circle(66, 62, 12, "#8a7ae0")
    body += box(0, 168, 640, 8, "url(#shelf)") + box(0, 176, 640, 24, "#3a2016") + line("M0 169H640", "#f0c08a", 1.6)
    body += oval(320, 169, 78, 6, "#04141c", opacity=0.5)
    # The bowl.
    body += path("M272 24Q262 24 262 32Q214 54 214 104Q214 150 262 168H378Q426 150 426 104Q426 54 378 32Q378 24 368 24Z", "#d8fffa", opacity=0.3)
    body += path("M228 66Q218 84 218 104Q218 148 264 165H376Q422 148 422 104Q422 84 412 66Q366 74 320 66Q274 58 228 66Z", "url(#water)") + line("M228 66Q274 58 320 66Q366 74 412 66", "#f0fffc", 2.5)
    body += path("M250 158Q284 144 320 150Q360 142 392 158L376 165H264Z", "#f0d8a0") + "".join(circle(x, y, 2.5, c) for x, y, c in [(276, 156, "#ff9ab0"), (296, 152, "#7ae0d0"), (350, 151, "#ff9ab0"), (366, 156, "#fff"), (322, 156, "#7ae0d0")])
    body += "".join(line(f"M{x} 156Q{x - 9} 136 {x} 120Q{x + 9} 106 {x - 1} {y}", c, 4.5) for x, y, c in [(244, 88, "#2a8a6a"), (254, 104, "#3aae7a"), (396, 92, "#2a8a6a"), (386, 110, "#3aae7a")])
    fish = path("M-38 0Q-62 -40 -86 -34Q-76 -14 -80 0Q-76 16 -88 36Q-60 40 -38 4Z", "url(#fin)", stroke="#ff9a3c", stroke_width=1.5) + path("M-18 -24Q-20 -54 14 -52Q18 -40 24 -26Z", "url(#fin)", stroke="#ff9a3c", stroke_width=1.5) + path("M-10 24Q-24 44 -8 50Q4 42 8 26Z", "url(#fin)")
    fish += path("M-42 0Q-22 -34 14 -31Q46 -26 50 0Q46 28 14 32Q-22 34 -42 0Z", "url(#fish)") + path("M-14 30Q18 40 42 16Q20 24 -14 18Z", "#fff0d8", opacity=0.85)
    fish += "".join(path(f"M{x} {y}q7 6 0 13", "none", stroke="#d8601c", stroke_width=1.6, opacity=0.7) for x, y in [(-22, -12), (-22, 2), (-10, -20), (-10, -6), (-10, 8), (2, -14), (2, 0)])
    fish += path("M4 2Q-14 8 -10 24Q8 24 14 8Z", "url(#fin)", stroke="#ff9a3c", stroke_width=1.2) + circle(29, -8, 9.5, "#fff") + circle(31, -8, 5.6, "#1a1014") + circle(33, -10.5, 2, "#fff") + oval(51, 6, 5, 6.5, "#ff9ab0") + oval(52.5, 6, 2.5, 3.8, "#8a2a40")
    fish += group(path("M-15 4L-18 -13L-8 -5L0 -17L8 -5L18 -13L15 4Z", "url(#gold)", stroke="#8a5414", stroke_width=1.2) + "".join(circle(x, y, 2, "#ff5a6a") for x, y in [(-18, -14), (0, -18), (18, -14)]), 18, -33, 10)
    body += group(fish, 326, 108, -4, 0.98)
    body += "".join(circle(x, y, s, "none", stroke="#f0fffc", stroke_width=1.6) + circle(x - s * .3, y - s * .3, s * .22, "#fff") for x, y, s in [(392, 100, 5), (398, 84, 3.5), (388, 76, 2.5), (264, 80, 3), (270, 92, 2)])
    body += path("M236 74Q222 102 238 134", "none", stroke="#ffffff", stroke_width=6, stroke_linecap="round", opacity=0.6) + oval(320, 25, 52, 5, "none", stroke="#eafffc", stroke_width=3)
    # Somebody's glove, one tap from trouble.
    glove = path("M10 -12Q2 -12 2 -5Q2 2 10 2H44V-12Z", "url(#glove)") + path("M104 -34L260 -58V62L104 36Z", "#e2703a") + path("M104 14L260 34V62L104 36Z", "#a8441e", opacity=0.6) + "".join(path(f"M{x} {-34 - (x - 104) * .15:.0f}Q{x + 9} 0 {x} {36 + (x - 104) * .16:.0f}", "none", stroke="#a8441e", stroke_width=2) for x in (134, 164, 194, 224)) + path("M40 -20Q52 -30 76 -28L106 -31V33L76 30Q46 32 40 18Z", "url(#glove)") + line("M44 4H62M46 14H64", "#8a9ab0", 2) + box(98, -38, 13, 78, "#8a9ab0", 4) + box(98, -38, 5, 78, "#dfe6ee", 3) + line("M20 -12V2M32 -12V2", "#8a9ab0", 1.4)
    body += group(glove, 430, 112, 4, 0.9) + line("M432 92L438 82M424 88L424 77M440 100L450 94", "#ffffff", 2.5)
    save("lumen_lucky_goldfish", defs, body)


def tentacle(points, wide, color, cup, side=1):
    """A tapering arm through `points` with suckers along one side."""
    n = 26
    at = []
    for i in range(n + 1):
        t = i / n
        p = [list(q) for q in points]
        while len(p) > 1:
            p = [[a[0] + (b[0] - a[0]) * t, a[1] + (b[1] - a[1]) * t] for a, b in zip(p, p[1:])]
        at.append(p[0])
    left, right, cups = [], [], ""
    for i, (x, y) in enumerate(at):
        a, b = at[max(0, i - 1)], at[min(n, i + 1)]
        dx, dy = b[0] - a[0], b[1] - a[1]
        size = math.hypot(dx, dy) or 1
        w = wide * (1 - i / n) ** 0.8 + 0.8
        nx, ny = -dy / size, dx / size
        left.append((x + nx * w, y + ny * w))
        right.append((x - nx * w, y - ny * w))
        if i % 2 == 0 and w > 2:
            cups += circle(x + nx * w * .55 * side, y + ny * w * .55 * side, w * .3, cup)
    return path(poly(left + right[::-1]), color) + cups


def keel_drowned_admiral():
    """Lost With All Hands But One: the ship on the bottom, one lamp lit."""
    defs = (grad("sky", [(0, "#1c7a80", 1), (0.5, "#0c3f52", 1), (1, "#041620", 1)]) + grad("shaft", [(0, "#b8fff0", 0.5), (1, "#b8fff0", 0)]) + grad("hull", [(0, "#5a4a3c", 1), (1, "#1a1814", 1)]) + glow("lamp", "#ffd87a", 1.0)
            + grad("arm", [(0, "#2a9a8a", 1), (1, "#0c4a4c", 1)]) + grad("sand", [(0, "#4a7468", 1), (1, "#0c2228", 1)]))
    body = "".join(path(f"M{x} -10H{x + w}L{x + w + s} 200H{x - 30 + s}Z", "url(#shaft)", opacity=0.6) for x, w, s in [(90, 34, -40), (190, 22, -20), (292, 46, 0), (420, 26, 30), (520, 38, 60)])
    body += ridge(21, 160, 8, "#0f4452", 50, opacity=0.7) + "".join(path(f"M{x} {y}q9 -7 18 0q-9 7 -18 0l-6 -5v10z", "#0a3440") for x, y in [(118, 60), (138, 72), (108, 78), (152, 56), (500, 50), (520, 62), (486, 66)])
    # The wreck lies over to one side; masts down, sails in rags.
    ship = line("M-86 -20L-104 -132M0 -26L-14 -156M84 -24L78 -112", "#33291f", 8) + line("M-136 -98L-66 -112M-60 -124L36 -136M-46 -86L28 -96M44 -86L112 -92", "#33291f", 5)
    ship += path("M-130 -96L-72 -108Q-66 -78 -78 -54L-92 -66L-100 -46L-112 -62L-124 -56Q-134 -76 -130 -96Z", "#b8c8b0", opacity=0.55) + path("M-54 -122L30 -133Q42 -112 34 -98L10 -104L0 -94L-22 -102L-40 -92Q-54 -106 -54 -122Z", "#c8d8c0", opacity=0.6) + path("M48 -84L108 -89Q112 -66 104 -50L88 -60L76 -46L52 -58Z", "#b8c8b0", opacity=0.55)
    ship += line("M-14 -156L-104 -130M-14 -156L78 -112M-104 -132L-150 -40M78 -112L140 -46", "#33291f", 1.6)
    ship += path("M-158 -44L-120 -34Q0 -18 108 -36L112 -62H156L148 -20Q136 30 100 44H-90Q-130 24 -158 -44Z", "url(#hull)", stroke="#8a7458", stroke_width=1.6) + "".join(line(f"M{-140 + i * 12} {-24 + i * 17}Q0 {-2 + i * 17} {140 - i * 9} {-22 + i * 17}", "#8a7458", 1.6, opacity=0.6) for i in range(4))
    ship += "".join(box(x, -10 + abs(x) * -0.02, 13, 12, "#081014", 2, stroke="#8a7458", stroke_width=1.5) for x in (-96, -66, -36, 28, 58)) + path("M-20 6L-8 -4L4 8L18 2L22 26L6 40L-14 32L-26 20Z", "#060c10")
    ship += box(118, -54, 13, 13, "#ffe08a", 1, stroke="#33291f", stroke_width=2) + box(136, -54, 11, 13, "#ffe08a", 1, stroke="#33291f", stroke_width=2)
    body += group(ship, 312, 154, -7, 0.98)
    body += path("M0 200V178Q110 160 216 180Q330 192 420 178Q540 160 640 176V200Z", "url(#sand)")
    body += circle(446, 80, 60, "url(#lamp)") + line("M446 62V52Q446 46 452 48", "#1a1814", 3) + box(438, 64, 16, 22, "#fff0b0", 3) + path("M435 65H457L446 55Z M436 86H456V90H436Z", "#1a1814")
    # One arm keeps hold of her, another has the anchor.
    body += tentacle([(180, 206), (120, 130), (196, 60), (268, 96), (296, 130)], 15, "url(#arm)", "#a8f0d8") + tentacle([(470, 210), (560, 160), (530, 80), (440, 110), (404, 158)], 14, "url(#arm)", "#a8f0d8", -1) + tentacle([(560, 210), (620, 150), (590, 70), (546, 40), (580, 20)], 13, "url(#arm)", "#a8f0d8", -1)
    body += group(line("M0 -34V26M-15 -20H15M-26 8Q-22 28 0 30Q22 28 26 8", "#8aa0a0", 7) + path("M-34 12L-26 -4L-18 12Z M34 12L26 -4L18 12Z", "#8aa0a0") + circle(0, -40, 7, "none", stroke="#8aa0a0", stroke_width=4.5), 92, 148, 24, 1.0) + tentacle([(20, 210), (10, 140), (60, 90), (112, 112), (96, 150)], 12, "url(#arm)", "#a8f0d8")
    for x, y, k in [(220, 182, 1.0), (400, 184, 0.9), (150, 186, 0.7), (520, 180, 0.9)]:  # coral
        body += group(line("M0 0V-18M0 -8L-10 -20M0 -10L10 -24M-10 -20V-28M10 -24L16 -32M0 -18L-4 -30", "#f0806a", 4.5), x, y, 0, k)
    r = random.Random(6)
    body += "".join(circle(r.uniform(20, 620), r.uniform(4, 180), r.choice([1, 1.5, 2.5, 4]), "none", stroke="#c8fff0", stroke_width=1, opacity=0.6) for _ in range(46))
    save("keel_drowned_admiral", defs, body)


def cadence_siren_song():
    """Rocks Ahead: the harp is on the rock and the ship is on its way."""
    defs = (grad("sky", [(0, "#0c2a4a", 1), (0.5, "#2a8a90", 1), (1, "#ffb49a", 1)]) + ball("moon", "#ffffff", "#ffeede", "#f0bca0") + glow("halo", "#ffe8d8", 0.9) + grad("sea", [(0, "#2a9a9a", 1), (1, "#06303c", 1)]) + grad("rock", [(0, "#5a6a7c", 1), (1, "#141e2c", 1)])
            + grad("pearl", [(0, "#ffffff", 1), (0.5, "#ffc8bc", 1), (1, "#e88a8a", 1)]) + grad("gold", [(0, "#fff0b0", 1), (1, "#d09034", 1)]))
    body = stars(43, 60) + circle(320, 76, 200, "url(#halo)") + circle(320, 76, 56, "url(#moon)")
    # The song, going out over the water.
    for i in range(5):
        amp, y = 7 + i * 2, 44 + i * 17
        for s in (-1, 1):
            body += line(f"M{320 + s * 40} {y}" + "".join(f"q{s * 17} {amp if k % 2 else -amp} {s * 34} 0" for k in range(9)), ["#ffd2c4", "#8ff5e6", "#ffffff"][i % 3], 2.2 - i * 0.2, opacity=0.34)
    for x, y, k in [(196, 48, 1.0), (152, 82, 0.8), (452, 52, 1.0), (506, 34, 0.8), (246, 26, 0.7), (398, 24, 0.7)]:
        body += group(oval(-5, 10, 5.5, 4, "#fff4ea") + line("M0 9V-12Q8 -8 10 0", "#fff4ea", 2.4), x, y, 8, k)
    body += path("M0 200V136H640V200Z", "url(#sea)") + path("M268 136H372L410 200H230Z", "#ffe8d8", opacity=0.3)
    # A small ship, lamp up, steering the wrong way.
    ship = path("M-34 0H34L24 16H-26Z", "#4a2a24") + line("M0 0V-48M-20 0V-34", "#4a2a24", 3) + path("M2 -46Q28 -30 26 -6H2Z", "#fff4ea") + path("M-3 -44Q-20 -28 -18 -6H-3Z", "#f4d8cc") + path("M0 -48l14 4l-14 4z", "#e85a6a") + circle(30, -5, 3, "#ffe27a") + circle(30, -5, 14, "url(#halo)")
    body += group(ship, 122, 134, -5, 0.95) + line("M60 152Q90 146 118 152", "#d8fff8", 2, opacity=0.7)
    def crag(x, y, k, s=1):
        return group(path("M-46 40L-34 -4L-22 6L-8 -50L6 -22L14 -34L30 4L38 -4L50 40Z", "url(#rock)") + path("M-8 -50L6 -22L0 10L-6 -10L-16 14L-22 6Z", "#9ab0bc", opacity=0.5), x, y, 0, f"{s * k} {k}")
    body += crag(218, 138, 0.62) + crag(456, 138, 1.0, -1) + crag(560, 146, 1.35) + crag(622, 148, 1.0) + crag(404, 150, 0.55)
    body += path("M236 200L250 162L276 154L288 140H354L372 156L394 164L410 200Z", "url(#rock)") + path("M288 140H354L346 148H282Z M250 162L276 154L268 176Z", "#9ab0bc", opacity=0.5)
    # A shell-backed harp, played by nobody you can see.
    shell = "".join(path(f"M0 0L{math.sin(math.radians(a - 9)) * 52:.1f} {-math.cos(math.radians(a - 9)) * 52:.1f}Q{math.sin(math.radians(a)) * 62:.1f} {-math.cos(math.radians(a)) * 62:.1f} {math.sin(math.radians(a + 9)) * 52:.1f} {-math.cos(math.radians(a + 9)) * 52:.1f}Z", "url(#pearl)", stroke="#c86a74", stroke_width=1.2) for a in range(-72, 73, 18))
    harp = shell + line("M-24 0Q-46 -40 -28 -78Q-22 -90 -34 -96", "url(#gold)", 7) + line("M24 0Q46 -40 28 -78Q22 -90 34 -96", "url(#gold)", 7) + line("M-32 -68H32", "url(#gold)", 5) + "".join(line(f"M{x} -66V-4", "#ffffff", 1.5) for x in (-18, -11, -4, 4, 11, 18)) + path("M-28 -4H28Q24 12 0 12Q-24 12 -28 -4Z", "url(#gold)") + circle(0, 3, 4.5, "#ffffff")
    body += group(harp, 320, 130, 0, 0.98) + "".join(spark(x, y, s) for x, y, s in [(286, 40, 8), (356, 60, 10), (338, 22, 6)])
    for y, c, o in [(166, "#7fead8", 0.7), (180, "#b8fff0", 0.6), (193, "#7fead8", 0.8)]:
        body += line(f"M-10 {y}" + "".join("q14 -9 28 0" for _ in range(24)), c, 2.5, opacity=o)
    body += "".join(line(f"M{x - 26} {y}q8 -9 14 -2q8 -11 15 0q8 -8 18 2", "#ffffff", 3.5, opacity=0.9) for x, y in [(258, 178), (392, 180), (456, 176), (548, 192), (218, 164)])
    save("cadence_siren_song", defs, body)


def brick(x, y, studs, color, dark, light, u=14, h=17):
    w = studs * u
    out = "".join(box(x + i * u + 3, y - 4, u - 6, 5, color, 1) + box(x + i * u + 3, y - 4, u - 6, 1.8, light, 0.9) for i in range(studs))
    return out + box(x, y, w, h, color, 1.5) + box(x, y, w, 3, light, 1, opacity=0.8) + box(x, y + h - 3.5, w, 3.5, dark, 1) + box(x + w - 2, y + 1, 2, h - 2, dark)


BRICKS = {"r": ("#e23a34", "#9a1c20", "#ff8a7a"), "b": ("#2a72d8", "#16418a", "#7ab4ff"), "y": ("#ffcc22", "#c88a10", "#fff09a"), "g": ("#2aa84a", "#14682c", "#7ae08a"), "w": ("#f4f4f0", "#b0b4c0", "#ffffff"), "k": ("#3a3e4c", "#1a1c26", "#6a7088"), "o": ("#ff8a2a", "#b8500e", "#ffc48a")}


def truss_toy_blocks():
    """Ages Four And Up: a launch pad built without the instructions."""
    defs = grad("sky", [(0, "#2a5cc8", 1), (0.6, "#5ab0f0", 1), (1, "#c8ecff", 1)]) + glow("sun", "#fff4b0", 1.0) + grad("smoke", [(0, "#ffffff", 1), (1, "#d8e4f0", 1)])
    def wall(rows, x, y, u=14, h=17):
        """Rows from the bottom up; each is [(color, studs or gap)]."""
        out = ""
        for j, row in reversed(list(enumerate(rows))):
            at = x
            line_ = ""
            for c, n in row:
                if c != ".":
                    line_ += brick(at, y - (j + 1) * h, n, *BRICKS[c], u=u, h=h)
                at += n * u
            out += line_
        return out
    body = circle(320, 90, 230, "url(#sun)", opacity=0.8)
    # Clouds, a sun and a ringed planet, all in bricks.
    body += wall([[("w", 6)], [(".", 1), ("w", 4)]], 60, 74, 11, 13) + wall([[("w", 7)], [(".", 1), ("w", 3)]], 500, 52, 11, 13) + wall([[("w", 4)], [(".", 1), ("w", 2)]], 196, 36, 9, 11)
    body += wall([[(".", 2), ("o", 3)], [(".", 1), ("o", 2), ("y", 3)], [("w", 7)], [(".", 1), ("y", 3), ("o", 2)], [(".", 2), ("y", 3)]], 452, 126, 9, 11)
    # The rocket.
    body += "".join(circle(x, y, s, "url(#smoke)") for x, y, s in [(262, 184, 22), (290, 176, 20), (350, 176, 20), (378, 184, 22), (320, 184, 26), (240, 194, 16), (400, 194, 16)])
    body += wall([[("y", 1), ("o", 1), ("y", 1)], [("o", 1), ("r", 1), ("o", 1)]], 299, 182)
    body += wall([[("r", 2), ("k", 3), ("r", 2)], [("r", 1), ("w", 5), ("r", 1)], [(".", 1), ("w", 2), ("w", 3)], [(".", 1), ("w", 1), ("b", 3), ("w", 1)], [(".", 1), ("w", 3), ("w", 2)], [(".", 1), ("r", 2), ("r", 3)], [(".", 2), ("r", 3)], [(".", 3), ("r", 1)]], 271, 152)
    body += circle(320, 92, 10, "#ffcc22", stroke="#c88a10", stroke_width=2) + circle(320, 92, 6.5, "#bfeaff") + circle(318, 90, 2, "#fff")
    # The gantry, a tree or two, and loose pieces.
    body += wall([[("y", 2), ("y", 2)], [("y", 1), (".", 2), ("k", 1)], [("k", 1), (".", 2), ("y", 1)], [("y", 1), (".", 2), ("k", 1)], [("k", 1), (".", 2), ("y", 1)], [("y", 3), ("y", 3)]], 188, 184)
    body += wall([[(".", 2), ("k", 1)], [("g", 5)], [(".", 1), ("g", 3)], [(".", 2), ("g", 1)]], 92, 184) + wall([[(".", 2), ("k", 1)], [("g", 5)], [(".", 1), ("g", 3)]], 524, 184) + wall([[("b", 3), ("r", 2)], [("y", 2), ("b", 2)], [(".", 1), ("g", 2)]], 420, 184) + wall([[("r", 4)], [("b", 2)]], 12, 184) + wall([[("o", 2)]], 604, 184)
    body += "".join(box(x + 4, 181, 12, 5, "#38bc58", 1.5) for x in range(0, 640, 20)) + box(0, 185, 640, 15, "#2aa84a") + box(0, 185, 640, 2.5, "#7ae08a")
    for x, y, a, c in [(236, 60, -24, "y"), (408, 74, 28, "b"), (150, 112, 18, "r"), (412, 30, -14, "g")]:
        body += group(brick(-14, -8, 2, *BRICKS[c]), x, y, a)
    save("truss_toy_blocks", defs, body)


def orrery_music_box():
    """Please Wind Gently: the lid is up and the planets are dancing."""
    defs = (grad("sky", [(0, "#3a1a3c", 1), (0.6, "#a05a80", 1), (1, "#f0b8c0", 1)]) + glow("lamp", "#fff0e4", 1.0) + grad("lid", [(0, "#f8d8e4", 1), (1, "#c07a9c", 1)]) + grad("box", [(0, "#d888a8", 1), (1, "#6a2c50", 1)]) + grad("gold", [(0, "#fff2b8", 1), (0.5, "#e0aa48", 1), (1, "#94602a", 1)])
            + ball("p1", "#ffe8b0", "#e8a04a", "#8a4a24") + ball("p2", "#d8f4ff", "#6ab0e0", "#2a4a8a") + ball("p3", "#ffe0ec", "#e07aa0", "#7a2a54") + ball("p4", "#f0e4ff", "#a88ae0", "#4a3488") + grad("skirt", [(0, "#ffffff", 1), (1, "#ffb4cc", 1)]) + grad("mirror", [(0, "#e8f4ff", 1), (1, "#a890c8", 1)], 0, 0, 1, 1))
    body = stars(83, 70, "#ffe8f0") + circle(320, 90, 250, "url(#lamp)", opacity=0.75)
    # Open lid with a mirror, then the box and its velvet.
    body += path("M222 138V48Q222 10 320 10Q418 10 418 48V138Z", "url(#lid)", stroke="#94602a", stroke_width=2) + path("M236 138V52Q236 22 320 22Q404 22 404 52V138Z", "url(#mirror)", stroke="url(#gold)", stroke_width=3) + path("M250 130L300 26H322L272 130Z M286 130L334 28H342L296 130Z", "#ffffff", opacity=0.35)
    body += path("M200 142H440L428 156H212Z", "#8a2c54") + box(200, 154, 240, 46, "url(#box)", 4) + box(196, 150, 248, 8, "url(#gold)", 4)
    body += "".join(path(f"M{x} 188Q{x + 12} 166 {x + 24} 188Q{x + 12} 178 {x} 188Z", "url(#gold)") for x in range(212, 420, 32)) + circle(320, 176, 9, "url(#gold)") + path("M318 174h4l1.500 9h-7z", "#5a2c44")
    # The crank.
    body += line("M440 176H462V150", "url(#gold)", 6) + circle(462, 144, 8.5, "url(#p3)") + line("M478 132Q492 146 484 164", "#fff0f4", 3) + path("M478 162L484 174L492 162Z", "#fff0f4")
    def orbit(front):
        out = ""
        for a, b, p, size, name in [(96, 20, 0.6, 10, "p2"), (158, 33, 3.7, 15, "p1"), (222, 46, 5.6, 12, "p4"), (286, 58, 2.6, 17, "p3"), (222, 46, 2.1, 7, "p2")]:
            out += path(f"M{-a} 0A{a} {b} 0 0 {0 if front else 1} {a} 0", "none", stroke="#fff0d0", stroke_width=2, opacity=0.85)
            x, y = math.cos(p) * a, math.sin(p) * b
            if (y > 0) == front:
                out += circle(x, y, size, f"url(#{name})") + (oval(x, y, size * 1.7, size * .4, "none", stroke="#ffe8b8", stroke_width=2.5) if name == "p1" else "")
        return group(out, 320, 100, -5)
    body += orbit(False)
    # The dancer on her spindle.
    dancer = line("M0 34V60", "url(#gold)", 5) + line("M0 14L1 50", "#ffe4dc", 5) + line("M1 24Q16 28 12 38Q8 42 2 40", "#ffe4dc", 4.5) + path("M-2 50H4L2 60Z", "#e07aa0")
    dancer += "".join(oval(0, y, w, 7, "url(#skirt)", opacity=o, stroke="#e890b0", stroke_width=0.9) for y, w, o in [(17, 38, 0.95), (12, 32, 0.95), (8, 24, 1)])
    dancer += path("M-8 8Q-6 -8 -9 -20H9Q6 -8 8 8Z", "#e07aa0") + line("M-8 -17Q-28 -30 -14 -52Q-8 -60 -2 -62M8 -17Q28 -30 14 -52Q8 -60 2 -62", "#ffe4dc", 4.2) + line("M0 -20V-28", "#ffe4dc", 5) + circle(0, -35, 8.5, "#ffe8e0") + path("M-9 -36Q-8 -46 0 -46Q8 -46 9 -36Q0 -42 -9 -36Z", "#7a3a34") + circle(0, -47, 4.5, "#7a3a34") + path("M-7 -43L-8 -51L-3 -47L0 -54L3 -47L8 -51L7 -43Z", "url(#gold)")
    body += oval(320, 149, 40, 5, "url(#gold)") + group(dancer, 320, 91, 0, 0.95) + orbit(True)
    body += "".join(group(oval(-4, 8, 4.5, 3.4, "#fff4ea") + line("M0 7V-10Q7 -7 8 0", "#fff4ea", 2.2), x, y, 6, k) for x, y, k in [(150, 38, 1.1), (112, 62, 0.9), (508, 46, 1.1), (548, 28, 0.9)])
    save("orrery_music_box", defs, body)


def flashpoint_wood_fired():
    """No Pineapple Policy: the oven is hot and the rule is on the wall."""
    defs = (grad("sky", [(0, "#5a2418", 1), (1, "#a84a2a", 1)]) + glow("heat", "#ffb04a", 1.0) + ball("inside", "#fff0a0", "#ff8a2a", "#4a120c", 0.5, 0.7) + grad("wood", [(0, "#f0c48a", 1), (1, "#a86a34", 1)]) + ball("crust", "#ffdc98", "#e8a04a", "#a85a20", 0.5, 0.5)
            + grad("counter", [(0, "#f8ecd8", 1), (1, "#b89a78", 1)]) + grad("flame", [(0, "#ffe27a", 1), (1, "#ff6a1c", 1)]) + grad("sign", [(0, "#fffaf0", 1), (1, "#ead8bc", 1)]))
    r = random.Random(55)
    body = "".join(box(x + (j % 2) * 17 - 17, j * 17, 31, 14, r.choice(["#b8502e", "#a04226", "#c86240", "#8a3822"]), 2) for j in range(10) for x in range(0, 680, 34))
    body += circle(320, 110, 250, "url(#heat)", opacity=0.7)
    # The oven: a brick arch round the fire.
    body += path("M196 168V112Q196 12 320 12Q444 12 444 112V168Z", "#7a2c1c")
    for ring, (rad, n) in enumerate([(104, 17), (84, 14)]):
        for i in range(n):
            a = math.pi * (i + 0.5) / n
            body += group(box(-math.pi * rad / n / 2 + 1.2, -9, math.pi * rad / n - 2.4, 18, ["#e08a5c", "#cc6c44", "#f0a070"][(i + ring) % 3], 2.5), 320 - math.cos(a) * rad * 1.08, 120 - math.sin(a) * rad * .94, math.degrees(a) - 90)
    body += box(203, 120, 38, 48, "#cc6c44") + box(399, 120, 38, 48, "#cc6c44") + "".join(box(x, y, 36, 1.8, "#7a2c1c") for x in (204, 400) for y in (132, 146, 160))
    body += path("M244 168V120Q244 52 320 52Q396 52 396 120V168Z", "url(#inside)")
    for x, h, w in [(262, 52, 13), (284, 74, 16), (356, 74, 16), (378, 52, 13), (320, 84, 19)]:
        body += path(f"M{x} {150 - h}Q{x + w * 1.3} {150 - h * .5} {x + w} 156H{x - w}Q{x - w * 1.2} {150 - h * .4} {x} {150 - h}Z", "url(#flame)") + path(f"M{x} {150 - h * .5}Q{x + w * .6} {150 - h * .2} {x + w * .4} 156H{x - w * .4}Q{x - w * .6} {150 - h * .2} {x} {150 - h * .5}Z", "#fffbd0")
    body += "".join(line(f"M{x} 158L{x + 34} 152", "#5a2c18", 9) + circle(x, 158, 4.5, "#d89a5c") for x in (254, 350))
    body += box(0, 166, 640, 10, "url(#counter)") + box(0, 176, 640, 24, "#8a6a50") + line("M0 167H640", "#fffaf0", 2)
    # Pizza on its peel.
    pie = oval(0, 0, 74, 23, "url(#crust)") + oval(0, -3, 63, 17.5, "#d8402a") + oval(0, -4, 60, 16, "#ffd87a") + "".join(oval(x, y, 9, 4, "#c8301e") + oval(x - 2, y - 1, 4, 1.5, "#f07a5a") for x, y in [(-38, -5), (-14, -13), (-10, 2), (16, -5), (40, -8), (32, 4), (-34, 5)]) + "".join(group(path("M-7 0Q0 -5 7 0Q0 5 -7 0Z", "#3a9a3a"), x, y, a) for x, y, a in [(-24, -3, 20), (4, -10, -30), (26, -13, 40), (12, 5, 10), (50, 0, -20)])
    body += path("M232 172Q232 158 320 158Q408 158 408 172Q408 190 340 192L334 206H306L300 192Q232 190 232 172Z", "url(#wood)", stroke="#6a3c1c", stroke_width=1.6) + group(pie, 320, 168, 0, 0.98) + "".join(line(f"M{x} 146q6 -8 0 -16q-6 -8 0 -16", "#fff6e0", 3, opacity=0.55) for x in (296, 322, 346))
    # The policy, posted twice so nobody can say they missed it.
    fruit = "".join(group(path("M0 0Q-5 -16 0 -30Q5 -16 0 0Z", c), 0, -14, a) for a, c in [(-46, "#2a8a3a"), (46, "#2a8a3a"), (-24, "#3aae4a"), (24, "#3aae4a"), (0, "#5aca5a")]) + oval(0, 8, 17, 23, "#f4b428") + line("M-15 0L8 28M-12 -9L15 20M-4 -14L17 8M15 0L-8 28M12 -9L-15 20M4 -14L-17 8", "#b8741a", 1.5)
    for x, a in [(98, -4), (542, 4)]:
        body += group(box(-45, -52, 94, 110, "#3a140c", 4, opacity=0.4) + box(-48, -56, 94, 110, "url(#sign)", 4, stroke="#8a5a34", stroke_width=3) + group(fruit, 0, 2, 0, 0.98) + circle(0, 0, 40, "none", stroke="#d82a24", stroke_width=8) + line("M-28 -28L28 28", "#d82a24", 8), x, 86, a, 1.0)
    save("flashpoint_wood_fired", defs, body)


BANNERS = (corona_sun_king, null_broken_idol, regolith_dragonworks, vesper_moon_hunter,
           astronaut_last_knight, glass_midnight_masquerade, rivet_thunderhead, sable_jackal_of_the_dead, umbra_the_count,
           zerus_plague_doctor, cordon_castle_gate, quasar_spiral_arm, chorus_main_stage, strafe_quick_draw, lumen_lucky_goldfish,
           keel_drowned_admiral, cadence_siren_song, truss_toy_blocks, orrery_music_box, flashpoint_wood_fired)


def draw_all():
    import deep_desert, deep_sky, deep_water, deep_wild, deep_winter, deep_works  # the other Deep Space skins
    import flag_myths, flag_oaths, flag_stage, flag_stars, flag_tales, flag_tides  # the other Flagships
    import deep_newcomers, flag_newcomers  # both tiers of the seventeen newest Voyagers
    for page in (deep_water, deep_winter, deep_desert, deep_works, deep_sky, deep_wild,
                 flag_tales, flag_tides, flag_stars, flag_myths, flag_stage, flag_oaths,
                 deep_newcomers, flag_newcomers):
        for draw in page.BANNERS:
            draw()
    for draw in BANNERS:
        draw()
