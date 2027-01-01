"""Wingman: a gun behind a shield, a marked target, foil strips, two fighters
in formation, and a V of five."""

CREAM = "#f2dfb4"
PALE = "#fff8e6"
ORANGE = "#e0662a"
ORANGE_LIGHT = "#ffa45c"
NIGHT = "#1b1f29"
SMOKE = "#8f8674"
FIRE = "#ff9a1f"
HOT = "#ffe97a"
FOIL = "#cfd6e2"
FOIL_DARK = "#7f8aa0"


def at(body, x, y, s=1.0, deg=0):
    """`body`, drawn around (64, 64), moved to (x, y)."""
    return f'<g transform="translate({x} {y}) rotate({deg}) scale({s}) translate(-64 -64)">{body}</g>'


# His fighter from above, nose up, about 104 wide and 112 high.
FIGHTER = (
    plate("M44 108L50 126L56 108ZM72 108L78 126L84 108Z", FIRE, 3)
    + plate("M52 58L12 82V102L50 96ZM76 58L116 82V102L78 96Z", CREAM) + paint("M49 66L17 85V91L49 78Z", PALE)
    + plate("M8 68H18V108H8ZM110 68H120V108H110Z", ORANGE, 4)
    + plate("M40 74H58V112H40ZM70 74H88V112H70Z", ORANGE) + paint("M44 78H49V108H44ZM74 78H79V108H74Z", ORANGE_LIGHT)
    + plate("M64 6Q82 26 82 60L76 104H52L46 60Q46 26 64 6Z", CREAM) + paint("M61 16Q51 34 51 60L56 98H61Z", PALE)
    + plate("M64 6Q74 17 78 34H50Q54 17 64 6Z", ORANGE, 4)
    + plate("M64 46Q74 50 73 66L70 78H58L55 66Q54 50 64 46Z", NIGHT, 3) + paint("M61 52Q58 58 60 70H62Z", "#7fb4d8")
)

# The same ship small: no fine lines, so five of them still read.
SMALL = (
    plate("M54 52L6 84V104L54 96ZM74 52L122 84V104L74 96Z", CREAM, 7)
    + plate("M4 74H18V112H4ZM110 74H124V112H110Z", ORANGE, 6)
    + plate("M64 2Q86 28 86 62L80 112H48L42 62Q42 28 64 2Z", CREAM, 7) + plate("M64 2Q78 18 82 42H46Q50 18 64 2Z", ORANGE, 6)
    + plate("M54 56H74V80H54Z", NIGHT, 3)
)


def barrel(x, y, deg):
    """A wing gun's muzzle pointing along its own +x."""
    return (f'<g transform="translate({x} {y}) rotate({deg})">'
            + plate("M-34 -11H-4V11H-34Z", ORANGE) + paint("M-31 -8H-7V-3H-31Z", ORANGE_LIGHT)
            + plate("M-4 -7H26V7H-4Z", STEEL) + edge("M4 -5V5M12 -5V5", INK, 3.5) + plate("M24 -10H36V10H24Z", DARK) + "</g>")


SIGHT = (edge("M66 40A24 24 0 1 0 114 40A24 24 0 1 0 66 40", INK, 16) + edge("M66 40A24 24 0 1 0 114 40A24 24 0 1 0 66 40", "ACC", 8)
         + edge("M90 6V24M90 56V74M56 40H74M106 40H124", INK, 13) + edge("M90 8V24M90 56V72M58 40H74M106 40H122", PALE, 6) + disc(90, 40, 5.5, HOT, 3))

MARKER_BURST = (
    barrel(28, 84, -36) + barrel(50, 108, -36)
    + "".join(edge(d, INK, 13) + edge(d, HOT, 6.5) for d in ("M60 62L66 57", "M83 84L89 79", "M99 72L104 68"))
    + SIGHT
)
MARKER_BURST = turn(MARKER_BURST, 0, 1, 0, 0.88)


def strip(x, y, deg, s, light_=FOIL):
    """One foil strip with a single sharp crease, half lit and half in shade."""
    return (f'<g transform="translate({x} {y}) rotate({deg}) scale({s})">'
            + plate("M-15 -24L9 -30L15 0L-9 6Z", light_, 4 / s) + plate("M-9 6L15 0L5 28L-19 34Z", FOIL_DARK, 4 / s)
            + paint("M-10 -21L-1 -23L5 -1L-5 2Z", "#ffffff") + "</g>")


def spark(x, y, r):
    """A glint: light catching the foil."""
    k = r * 0.22
    return plate(f"M{x} {y - r}L{x + k} {y - k}L{x + r} {y}L{x + k} {y + k}L{x} {y + r}L{x - k} {y + k}L{x - r} {y}L{x - k} {y - k}Z", HOT, 3)


# Loose strips, each its own size and turn, tumbling down.
FOIL_CLOUD = (
    strip(28, 36, 16, 0.72) + strip(66, 32, -24, 0.64, "#eef2f8") + strip(101, 40, 12, 0.72) + strip(50, 76, 8, 0.98, "#eef2f8")
    + strip(90, 74, -30, 0.6, "#eef2f8") + strip(20, 88, -22, 0.6) + strip(72, 107, 30, 0.42) + spark(46, 18, 8) + spark(110, 66, 7)
)

FORM_UP = at(FIGHTER, 76, 54, 0.78) + at(FIGHTER, 36, 86, 0.48)

SCRAMBLE = "".join(at(SMALL, x, y, s) for x, y, s in ((27, 84, 0.3), (101, 84, 0.3), (42, 60, 0.35), (86, 60, 0.35), (64, 34, 0.42)))

COVER_FIRE = (
    # The wing gun in profile, firing to the right, and the shield it fires from.
    plate("M10 30H62V66H10Z", ORANGE) + paint("M15 35H58V43H15Z", ORANGE_LIGHT)
    + plate("M58 36H100V60H58Z", STEEL) + paint("M62 40H97V45H62Z", LIGHT) + edge("M69 38V58M79 38V58M89 38V58", INK, 4)
    + plate("M96 32H106V64H96Z", DARK) + plate("M108 48L114 30L117 40L122 48L117 56L114 66Z", HOT, 3.5)
    + plate("M44 48L74 57V82Q71 104 44 118Q17 104 14 82V57Z", CREAM) + paint("M42 54L20 61V81Q23 98 42 110Z", PALE)
    + plate("M44 66L56 92L44 86L32 92Z", ORANGE, 4)
)

V3 = {
    "wingman_q": MARKER_BURST,
    "wingman_w": FOIL_CLOUD,
    "wingman_e": FORM_UP,
    "wingman_r": SCRAMBLE,
    "wingman_passive": COVER_FIRE,
}
