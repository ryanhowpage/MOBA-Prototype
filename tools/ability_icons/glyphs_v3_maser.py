"""Maser."""
import math

GREEN_DK = "#0f7a4b"


def line(d, color="ACC", width=8):
    """A stroke with its own ink outline."""
    return edge(d, INK, width + 7) + edge(d, color, width)


def glint(d, width=8):
    """A beam: ink edge, the accent, a white-hot middle."""
    return edge(d, INK, width + 7) + f'<g filter="url(#g1)">{edge(d, "ACC", width)}</g>' + edge(d, WHITE, width * 0.4)


def sine(x0, x1, y, amp, waves, flip=1):
    pts = []
    for i in range(41):
        t = i / 40
        pts.append(f"{x0 + (x1 - x0) * t:.1f} {y - flip * amp * math.sin(t * waves * 2 * math.pi):.1f}")
    return "M" + "L".join(pts)


def oval(x, y, rx, ry, color, width):
    return line(f"M{x - rx} {y}A{rx} {ry} 0 1 1 {x + rx} {y}A{rx} {ry} 0 1 1 {x - rx} {y}", color, width)


def fork(rod=True):
    """Their weapon standing up: two steel prongs, a copper-wound neck and the green rod between them."""
    return (
        plate("M57 84H71V118H57Z", STEEL) + plate("M54 88H74V104H54Z", COPPER, 3.5) + edge("M55 93H73M55 99H73", "#7d4320", 2.5)
        + line("M42 16V58Q42 82 64 82Q86 82 86 58V16", STEEL, 11) + edge("M39 18V58Q40 70 47 76", LIGHT, 3)
        + (f'<g filter="url(#g1)">{plate("M64 24L70 32V66H58V32Z", "ACC", 3.5)}</g>' + edge("M62 34V60", WHITE, 3) if rod else "")
    )


# Two waves, crest over crest: the longer they agree, the harder it hits.
INPHASE = (
    "".join(paint(f"M{x - 2} 20H{x + 2}V108H{x - 2}Z", "ACC").replace("/>", ' opacity="0.45"/>') for x in (31, 64, 97))
    + line(sine(14, 114, 44, 19, 1.5), STEEL, 9) + edge(sine(14, 114, 42, 19, 1.5), LIGHT, 2.5)
    + glint(sine(14, 114, 86, 19, 1.5), 10)
)

# One long bar of light off the prongs, corner to corner.
PULSE = (
    turn(
        f'<g filter="url(#g1)">{plate("M44 50H132V78H44Z", "ACC")}</g>' + paint("M46 59H132V69H46Z", WHITE)
        + line("M58 40H30Q12 40 12 64Q12 88 30 88H58", STEEL, 11) + edge("M56 37H30Q18 38 13 48", LIGHT, 3)
        + plate("M-10 56H16V72H-10Z", COPPER, 3.5), -38, 0, 0, 0.92)
)

# The fork struck and still sounding.
NOTE = (
    fork()
    + glint("M28 30Q18 46 28 62", 6) + glint("M14 20Q-2 46 14 72", 5)
    + glint("M100 30Q110 46 100 62", 6) + glint("M114 20Q130 46 114 72", 5)
)

# Straight down into the floor, and the floor answers in rings.
KICK = (
    oval(64, 94, 50, 17, "ACC", 6) + oval(64, 94, 29, 9, WHITE, 5)
    + plate("M50 12H78V52H98L64 92L30 52H50Z", "ACC") + paint("M55 17H63V56H44L52 65L38 55H55Z", WHITE).replace("/>", ' opacity="0.8"/>')
)

# A wave that cannot go anywhere: pinned at both ends, bright where it never moves.
STANDING = (
    glint(sine(18, 110, 64, 28, 1.5), 8) + line(sine(18, 110, 64, 28, 1.5, -1), STEEL, 6)
    + "".join(f'<g filter="url(#g1)">{disc(x, 64, 7, WHITE, 3)}</g>' for x in (48.7, 79.3))
    + disc(17, 64, 13, STEEL) + dot(14, 60, 4, LIGHT) + disc(111, 64, 13, STEEL) + dot(108, 60, 4, LIGHT)
)

V3 = {"maser_passive": INPHASE, "maser_q": PULSE, "maser_w": NOTE, "maser_e": KICK, "maser_r": STANDING}

FIT = {"maser_w": (0, 0, 0.86), "maser_r": (0, 0, 0.9), "maser_passive": (0, 0, 0.95), "maser_q": (-2, 2, 0.95), "maser_e": (0, 3, 0.95)}
for _key, (_dx, _dy, _size) in FIT.items():
    V3[_key] = turn(V3[_key], 0, _dx, _dy, _size)
