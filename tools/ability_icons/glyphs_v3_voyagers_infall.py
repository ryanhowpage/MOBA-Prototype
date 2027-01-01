"""Infall. The gas is her orange, the hole is black, and brass comes from the diving suit."""
import math

NIGHT = "#0b0b12"
RUBBER = "#2c2f3a"
GAS = "#ff9a3c"
HOT = "#ffe2a6"
EMBER = "#b8420f"
BRASS = "#d3a257"
ROCK = "#6b5448"
IVORY = "#f3ead6"


def line(d, color="ACC", width=8):
    """A stroke with its own ink outline."""
    return edge(d, INK, width + 7) + edge(d, color, width)


def half(x, y, rx, ry, top):
    """Half an ellipse, left to right, over the top or under the bottom."""
    return f"M{x - rx} {y}A{rx} {ry} 0 0 {1 if top else 0} {x + rx} {y}"


def band(x, y, rx, ry, w, h, top):
    """Half a flat ring lying in space: outer rim, then back along the inner one."""
    s = 1 if top else 0
    return (f"M{x - rx} {y}A{rx} {ry} 0 0 {s} {x + rx} {y}H{x + rx - w}"
            f"A{rx - w} {ry - h} 0 0 {1 - s} {x - rx + w} {y}Z")


def rock(x, y, r, spin=0):
    p = []
    for i, k in enumerate((1, 0.8, 1.05, 0.85, 1, 0.75)):
        a = math.radians(spin + i * 60)
        p.append(f"{x + r * k * math.cos(a):.1f} {y + r * k * math.sin(a):.1f}")
    return plate("M" + "L".join(p) + "Z", ROCK, 3)


# Her disc of gas round a black hole, tilted, brighter where it turns toward you.
HOT_DISC = turn(
    plate(band(64, 62, 59, 31, 26, 18, True), EMBER, 5)
    + edge(half(64, 61, 46, 21, True), GAS, 6)
    + disc(64, 60, 27, HOT, 5) + disc(64, 60, 21, NIGHT, 0)
    + plate(band(64, 66, 59, 31, 26, 18, False), GAS, 5)
    + paint("M8 69Q14 90 48 94L50 80Q34 78 28 68Z", HOT)
    + edge(half(64, 67, 46, 20, False), "#ffffff", 4)
    + rock(108, 38, 10, 15) + rock(20, 42, 7, 40), -20, 0, -1)

# A strip ripped off the disc: smooth outside, long uneven rags where it tore.
TEAR_OFF = (
    plate("M14 78Q14 42 46 24Q78 8 116 22Q98 26 92 36L104 40Q86 40 78 50L84 62Q70 54 62 62L66 80Q54 66 47 72L48 98Q38 80 34 84L28 112Q14 100 14 78Z", GAS, 5)
    + paint("M19 78Q20 46 49 29Q76 15 100 21Q74 24 56 38Q32 56 28 92Q19 88 19 78Z", HOT)
    + edge("M24 70Q28 48 50 35", "#ffffff", 5)
    + edge("M98 54L112 62M82 76L92 88M62 94L66 106", GAS, 6))

# A brass clock gone soft, hung over an edge and running down it.
SLOW_CLOCK = (
    plate("M10 58H70V70H10Z", DARK) + paint("M14 60H66V63H14Z", LIGHT)
    + plate("M20 56Q14 22 52 16Q92 10 100 44Q106 64 102 82Q100 104 90 112Q80 118 76 104Q72 88 60 84Q24 82 20 56Z", BRASS)
    + plate("M30 54Q26 30 54 25Q84 22 90 48Q94 66 92 82Q91 98 86 100Q83 98 82 90Q78 78 64 74Q34 72 30 54Z", IVORY, 3)
    + edge("M57 32V38M37 50H43M80 40L75 43M84 62L78 62M46 66L49 62", INK, 4)
    + edge("M59 52L46 42M59 52Q76 58 85 84", INK, 6) + dot(59, 52, 5, "ACC"))

# She tips over and falls sideways: up, over and straight down.
DROP_IN = (
    f'<g transform="translate(0 0)">' + plate("M14 96Q8 98 10 86Q14 30 62 22Q92 20 94 60H112L80 98L48 60H66Q66 46 56 48Q34 52 14 96Z", GAS)
    + paint("M18 80Q24 38 62 29Q82 28 86 52Q78 36 60 38Q34 42 18 80Z", HOT) + "</g>"
    + line("M44 108Q80 122 116 108", BRASS, 6)
    + edge("M30 100L20 108M42 88L36 96", GAS, 5))

# The ring nobody walks out of: black floor, thin edge, one piece broken away.
NO_RETURN = (
    disc(62, 66, 44, NIGHT, 3) + edge("M36 66A27 27 0 0 0 62 93", EMBER, 6)
    + line("M84 25A46 46 0 1 0 106 53", GAS, 9)
    + edge("M80 28A43 43 0 0 0 22 50", HOT, 4)
    + plate("M92 20L106 12L112 26L100 32Z", GAS, 3.5) + plate("M110 36L121 34L118 46Z", EMBER, 3)
    + plate("M58 78L74 56L62 48L100 34L98 74L86 65L70 86Z", IVORY))

V3 = {"infall_passive": HOT_DISC, "infall_q": TEAR_OFF, "infall_w": SLOW_CLOCK, "infall_e": DROP_IN, "infall_r": NO_RETURN}
