"""Draws the player banners in art/banners/ (python3 tools/banners/build.py).

Each is 640 x 200. Loading cards crop to the middle and the Profile shows the
whole width, so the subject sits in the middle third and nothing important
touches the edges. Plain shapes and gradients only: Godot's SVG reader has no
filters. Names and ids: data/cosmetics.json.
"""
import math
import pathlib
import random

W, H = 640, 200
OUT = pathlib.Path(__file__).resolve().parents[2] / "art" / "banners"


def grad(name, stops, x1=0, y1=0, x2=0, y2=1):
    body = "".join(f'<stop offset="{o}" stop-color="{c}" stop-opacity="{a}"/>' for o, c, a in stops)
    return f'<linearGradient id="{name}" x1="{x1}" y1="{y1}" x2="{x2}" y2="{y2}">{body}</linearGradient>'


def glow(name, color, strong=0.9):
    return (f'<radialGradient id="{name}"><stop offset="0" stop-color="{color}" stop-opacity="{strong}"/>'
            f'<stop offset="0.35" stop-color="{color}" stop-opacity="{strong * 0.35:.2f}"/>'
            f'<stop offset="1" stop-color="{color}" stop-opacity="0"/></radialGradient>')


def stars(seed, n, color="#dfe8ff"):
    r = random.Random(seed)
    return "".join(f'<circle cx="{r.uniform(0, W):.0f}" cy="{r.uniform(0, H):.0f}" r="{r.choice([0.6, 0.8, 1.1, 1.6])}" fill="{color}" opacity="{r.uniform(0.3, 0.95):.2f}"/>' for _ in range(n))


def save(name, defs, body):
    OUT.mkdir(parents=True, exist_ok=True)
    (OUT / f"{name}.svg").write_text(
        f'<svg xmlns="http://www.w3.org/2000/svg" width="{W}" height="{H}" viewBox="0 0 {W} {H}">'
        f'<defs>{defs}</defs><rect width="{W}" height="{H}" fill="url(#sky)"/>{body}</svg>\n')


def hauler(x, y, k, lamp):
    """A cargo hauler seen from the side, `k` its scale."""
    pods = "".join(f'<rect x="{-62 + i * 26}" y="-13" width="23" height="24" rx="2" fill="{c}"/><rect x="{-62 + i * 26}" y="-13" width="23" height="5" fill="#fff" opacity="0.16"/>'
                   for i, c in enumerate(["#c9762f", "#8d4a2b", "#d79a45", "#7a4030"]))
    return (f'<g transform="translate({x} {y}) scale({k})"><path d="M-96 -3 L-250 0 L-96 3Z" fill="url(#burn)"/>'
            f'<path d="M-100 -9h34v18h-34l-6-5v-8z" fill="#2a2230"/><rect x="-66" y="-3" width="112" height="7" fill="#2a2230"/>{pods}'
            f'<path d="M42 -15h20l22 12v9l-10 6H42z" fill="#e9dcc6"/><path d="M42 4h40l-8 8H42z" fill="#a08c78"/><path d="M62 -11l14 8H62z" fill="#1d2536"/>'
            f'<circle cx="46" cy="-19" r="2.6" fill="{lamp}"/></g>')


def long_haul():
    defs = (grad("sky", [(0, "#170f24", 1), (0.6, "#4a2233", 1), (1, "#a4502f", 1)])
            + grad("burn", [(0, "#ffdf9a", 0), (1, "#ffdf9a", 0.95)], 0, 0, 1, 0)
            + grad("world", [(0, "#ffb463", 1), (0.5, "#8c3a2e", 1), (1, "#3a1824", 1)]) + glow("sun", "#ffc27a"))
    body = (stars(3, 70, "#ffe9cf") + '<ellipse cx="320" cy="205" rx="430" ry="90" fill="url(#sun)"/>'
            '<ellipse cx="320" cy="330" rx="620" ry="170" fill="url(#world)"/>'
            '<path d="M20 190 Q320 142 620 190" fill="none" stroke="#ffe0ac" stroke-width="2" opacity="0.7"/>'
            + hauler(170, 50, 0.42, "#7fe0ff") + hauler(510, 66, 0.55, "#7fe0ff") + hauler(338, 104, 1.05, "#7fe0ff"))
    save("long_haul", defs, body)


def comet_run():
    defs = (grad("sky", [(0, "#081225", 1), (0.55, "#143a55", 1), (1, "#1d6b74", 1)], 0, 0, 1, 1)
            + grad("tail", [(0, "#7ff5e6", 0), (0.7, "#7ff5e6", 0.5), (1, "#f4fffb", 1)], 0, 0, 1, 0)
            + grad("tail2", [(0, "#b99bff", 0), (1, "#b99bff", 0.85)], 0, 0, 1, 0) + glow("head", "#c9fff4"))
    def comet(x, y, length, w, fill):
        return (f'<g transform="translate({x} {y}) rotate(24)"><path d="M0 {-w} Q{-length * 0.5} {-w * 0.7} {-length} 0 Q{-length * 0.5} {w * 0.7} 0 {w} A{w} {w} 0 0 0 0 {-w}Z" fill="url(#{fill})"/>'
                f'<circle r="{w * 3.2}" fill="url(#head)"/><circle r="{w}" fill="#f7fffd"/></g>')
    body = stars(8, 90) + "".join(comet(*c) for c in [
        (120, 60, 170, 3, "tail2"), (560, 74, 240, 4, "tail2"), (610, 172, 200, 3, "tail"), (210, 168, 190, 4, "tail"), (366, 122, 420, 11, "tail")])
    save("comet_run", defs, body)


def ice_ring():
    defs = (grad("sky", [(0, "#0a1230", 1), (1, "#29507f", 1)]) + grad("ball", [(0, "#f2fbff", 1), (0.5, "#8cc4e6", 1), (1, "#23507e", 1)], 0.2, 0, 0.8, 1)
            + grad("shade", [(0, "#0a1230", 0), (1, "#0a1230", 0.7)], 0, 0, 1, 0.6) + glow("halo", "#a9dcff", 0.55))
    rings = [(196, 30, 9, "#d8f1ff", 0.9), (222, 35, 5, "#8fc3e8", 0.8), (244, 39, 11, "#bfe4fb", 0.75), (270, 44, 3, "#ffffff", 0.7)]
    def half(sweep):
        return "".join(f'<path d="M{-a} 0 A{a} {b} 0 0 {sweep} {a} 0" fill="none" stroke="{c}" stroke-width="{w}" opacity="{o}"/>' for a, b, w, c, o in rings)
    r = random.Random(4)
    chips = ""
    for _ in range(46):
        a, d = r.uniform(0, math.tau), r.uniform(1.0, 1.42)
        x, y, s = math.cos(a) * 200 * d, math.sin(a) * 31 * d, r.uniform(1, 3.2)
        chips += f'<path d="M{x:.1f} {y - s:.1f}l{s:.1f} {s:.1f} {-s:.1f} {s:.1f} {-s:.1f} {-s:.1f}z" fill="#fff" opacity="{r.uniform(0.5, 1):.2f}"/>'
    body = (stars(5, 80) + '<g transform="translate(320 100) rotate(-12)"><circle r="150" fill="url(#halo)"/>' + half(1)
            + '<circle r="74" fill="url(#ball)"/><path d="M-70 -22 Q0 -6 71 -20 M-73 8 Q0 26 73 10 M-62 40 Q0 54 62 40" stroke="#fff" stroke-width="4" opacity="0.28" fill="none"/><circle r="74" fill="url(#shade)"/>'
            + half(0) + chips + "</g>")
    save("ice_ring", defs, body)


def first_light():
    defs = (grad("sky", [(0, "#0b0f1a", 1), (0.6, "#2b2350", 1), (1, "#7a4a63", 1)]) + glow("sun", "#ffe08a", 1.0) + glow("core", "#7fe0ff")
            + grad("ray", [(0, "#ffd54f", 0), (1, "#ffe9a8", 0.55)], 0, 1, 0, 0) + grad("metal", [(0, "#e8ecf4", 1), (1, "#5b688a", 1)]))
    rays = "".join(f'<path d="M320 100 L{320 + math.cos(a - 0.035) * 420:.0f} {100 + math.sin(a - 0.035) * 420:.0f} L{320 + math.cos(a + 0.035) * 420:.0f} {100 + math.sin(a + 0.035) * 420:.0f}Z" fill="#ffd54f" opacity="{0.2 if i % 2 else 0.1}"/>'
                   for i, a in enumerate(math.tau * k / 18 for k in range(18)))
    teeth = "".join(f'<rect x="-9" y="-88" width="18" height="16" rx="3" fill="url(#metal)" transform="rotate({k * 45})"/>' for k in range(8))
    pylons = "".join(f'<path d="M{s * 112} 100 l{s * 12} -150 h{s * 20} l{s * 24} 150z" fill="url(#metal)"/><rect x="{s * 134 - 5}" y="-30" width="10" height="90" rx="4" fill="#7fe0ff"/>' for s in (-1, 1))
    body = (stars(11, 80) + rays + '<circle cx="320" cy="100" r="190" fill="url(#sun)"/><g transform="translate(320 100)">' + pylons + teeth
            + '<circle r="70" fill="none" stroke="url(#metal)" stroke-width="16"/><circle r="60" fill="#1a2550"/><circle r="60" fill="none" stroke="#7fe0ff" stroke-width="3"/>'
            '<circle r="58" fill="url(#core)"/><circle r="22" fill="#fff6d6"/></g>')
    save("first_light", defs, body)


for draw in (long_haul, comet_run, ice_ring, first_light):
    draw()
