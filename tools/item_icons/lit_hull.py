"""Lit Hull icons. Coordinates are in the frame's 128-unit viewBox."""

INK = "#080e17"
WHITE = "#fff5d0"
STEEL = "#9eafbc"
LIGHT = "#e1edf0"
DARK = "#394655"


def plate(d, color, width=4):
    color = {STEEL: "url(#M)", DARK: "url(#Md)", "ACC": "url(#L)"}.get(color, color)
    return (f'<path d="{d}" fill="{color}" stroke="{INK}" stroke-width="{width}" '
            'stroke-linejoin="round"/>')


def paint(d, color):
    return f'<path d="{d}" fill="{color}"/>'


def edge(d, color=LIGHT, width=3):
    return (f'<path d="{d}" fill="none" stroke="{color}" stroke-width="{width}" '
            'stroke-linejoin="round" stroke-linecap="round"/>')


def light(d):
    return f'<g filter="url(#g1)">{edge(d, "ACC", 6)}{edge(d, "#ffffff", 2)}</g>'
