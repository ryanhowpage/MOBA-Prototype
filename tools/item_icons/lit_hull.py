"""Lit Hull icons. Coordinates are in the frame's 128-unit viewBox."""

INK = "#080e17"
WHITE = "#fff5d0"
STEEL = "#9eafbc"
LIGHT = "#e1edf0"
DARK = "#394655"
COPPER = "#f0994a"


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


def disc(x, y, r, color, width=4):
    return plate(f"M{x - r} {y}A{r} {r} 0 1 1 {x + r} {y}A{r} {r} 0 1 1 {x - r} {y}Z", color, width)


def dot(x, y, r, color):
    return paint(f"M{x - r} {y}A{r} {r} 0 1 1 {x + r} {y}A{r} {r} 0 1 1 {x - r} {y}Z", color)


def turn(body, deg, dx=0, dy=0, s=1):
    return f'<g transform="translate({dx} {dy}) rotate({deg} 64 64) translate(64 64) scale({s}) translate(-64 -64)">{body}</g>'


def bolt(x, y, s=1, color=WHITE):
    return f'<g transform="translate({x} {y}) scale({s})">{plate("M4 -20L-13 4H-2L-6 20L13 -5H2Z", color, 3)}</g>'


def cross(x, y, r, color=WHITE):
    t = r * 0.36
    return plate(f"M{x - t} {y - r}H{x + t}V{y - t}H{x + r}V{y + t}H{x + t}V{y + r}H{x - t}V{y + t}H{x - r}V{y - t}H{x - t}Z", color, 3)


def drop(x, y, s=1, color="ACC"):
    return (f'<g transform="translate({x} {y}) scale({s})">' + plate("M0 -18Q14 -1 14 7A14 14 0 0 1 -14 7Q-14 -1 0 -18Z", color, 3.5)
            + edge("M-7 7Q-6 13 0 14", WHITE, 3) + "</g>")


def heart(x, y, s=1, color="ACC"):
    return (f'<g transform="translate({x} {y}) scale({s})">'
            + plate("M0 34L-33 1Q-42 -14 -31 -26Q-14 -37 0 -18Q14 -37 31 -26Q42 -14 33 1Z", color)
            + paint("M-27 -3Q-34 -14 -26 -21Q-17 -27 -8 -17Q-19 -14 -20 3Z", WHITE) + "</g>")
