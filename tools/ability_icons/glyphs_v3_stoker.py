"""Stoker: a lump of coal, his shovel, coals on the floor, the whistle and the open furnace."""

FIRE = "#ff8a2a"
RED = "#d9480f"
HOT = "#ffe08a"
SOOT = "#2b2523"
CRUST = "#4a403c"
COPPER_ = "#b4602f"
BRASS = "#ddb45a"
STEAM = "#eef3f5"


def line(d, color="ACC", width=8):
    """A stroke with its own ink outline."""
    return edge(d, INK, width + 7) + edge(d, color, width)


def flame(x, y, s=1, color=FIRE, core=HOT):
    """A flame standing on (x, y)."""
    return (f'<g transform="translate({x} {y}) scale({s})">'
            + plate("M0 0Q-26 -4 -24 -28Q-23 -42 -12 -50Q-12 -38 -5 -36Q-8 -58 6 -72Q8 -52 18 -42Q28 -30 23 -14Q17 0 0 0Z", color, 4 / s)
            + paint("M0 -5Q-14 -8 -12 -22Q-11 -29 -6 -33Q-3 -26 3 -26Q2 -36 6 -43Q16 -30 13 -16Q10 -6 0 -5Z", core) + "</g>")


def lump(x, y, s=1, spin=0):
    """A small coal with one hot face."""
    return (f'<g transform="translate({x} {y}) rotate({spin}) scale({s})">'
            + plate("M-18 -8L-4 -18L14 -13L20 4L8 17L-13 14Z", SOOT, 4 / s) + paint("M-13 -6L-3 -13L10 -9L2 0Z", FIRE)
            + paint("M4 2L13 -6L15 4L7 12Z", RED) + "</g>")


# One big lump, black outside and white hot in its cracks.
COAL = (
    plate("M18 58L38 24L74 14L104 34L114 70L92 104L52 112L22 92Z", SOOT, 5)
    + paint("M24 58L41 29L62 44L50 66Z", CRUST) + paint("M76 20L100 38L88 56L66 42Z", CRUST) + paint("M30 90L52 72L66 90L54 106Z", CRUST)
    + edge("M46 34L64 43L74 25M64 43L52 68L31 63M52 68L68 90L58 102M68 90L85 97M88 57L68 90M64 43L88 57L103 65", RED, 9)
    + edge("M46 34L64 43L74 25M64 43L52 68L31 63M52 68L68 90L58 102M68 90L85 97M88 57L68 90M64 43L88 57L103 65", HOT, 4)
)

# The shovel, blade up, its edge white hot.
SHOVEL = turn(
    line("M64 72V122", "#a8623a", 9)
    + plate("M54 66H74V84H54Z", COPPER_)
    + plate("M36 26Q38 10 64 2Q90 10 92 26V62Q90 72 78 72H50Q38 72 36 62Z", STEEL)
    + paint("M46 30Q48 20 64 14V66H52Q46 66 46 60Z", LIGHT)
    + edge("M38 40V27Q40 12 64 4Q88 12 90 27V40", RED, 9) + edge("M38 34V27Q40 12 64 4Q88 12 90 27V34", HOT, 4), 45, -2, 2, 1.0)

# Coals strewn on the deck, three of them burning.
SCATTER = (
    plate("M8 96Q30 70 64 70Q98 70 120 96Q98 116 64 116Q30 116 8 96Z", "#5a1f0c", 4)
    + flame(30, 82, 0.72) + flame(66, 72, 0.95) + flame(100, 80, 0.66)
    + lump(30, 88, 0.95, 10) + lump(64, 82, 1.1, -20) + lump(98, 84, 0.8, 30) + lump(48, 104, 0.8, 40) + lump(76, 106, 0.72, 0)
)

# A brass steam whistle, leaning into the blast that leaves its slot.
_PLUME = "M72 50L98 30Q100 16 112 20Q124 18 122 32Q132 44 122 54Q124 68 110 68Q102 76 94 66Z"
WHISTLE = turn(
    plate(_PLUME, STEAM, 4) + edge("M88 52L104 42M100 56Q108 60 114 52", "#a9b8c2", 4)
    + plate("M34 44V24Q34 6 56 4Q78 6 78 24V44Z", BRASS) + paint("M41 40V24Q42 12 52 10V40Z", "#fff1c0")
    + plate("M50 -8H62V6H50Z", COPPER_)
    + plate("M42 44H70V56H42Z", SOOT) + plate("M30 56H82V70H30Z", COPPER_)
    + plate("M40 70H72V112H40Z", BRASS) + paint("M46 75H53V108H46Z", "#fff1c0")
    + line("M40 92H16", STEEL, 6) + disc(12, 92, 8, RED, 3), -12, 4, 8, 0.86)

# The furnace with its barred door thrown wide, the fire standing in it.
FURNACE = (
    disc(74, 60, 48, SOOT, 5) + edge("M36 42A42 42 0 0 1 110 40", COPPER_, 7)
    + disc(74, 60, 35, RED, 4) + f'<g transform="translate(74 92)">' + flame(0, 0, 1.0, FIRE, HOT) + flame(-19, -1, 0.55) + flame(19, -1, 0.6) + "</g>"
    + plate("M34 24L10 14Q4 62 10 108L34 96Z", COPPER_) + edge("M17 30V92M26 32V88", INK, 5)
    + plate("M28 34H42V46H28ZM28 74H42V86H28Z", BRASS, 3)
)

V3 = {"stoker_passive": COAL, "stoker_q": SHOVEL, "stoker_w": turn(SCATTER, 0, 0, 4, 0.9),
      "stoker_e": WHISTLE, "stoker_r": turn(FURNACE, 0, -2, 0, 0.88)}
