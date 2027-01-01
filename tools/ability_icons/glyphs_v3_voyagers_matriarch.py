"""Matriarch: an old elephant with the night sky in her ears."""

HIDE = "#918d9c"
SHADE = "#5b5768"
PALE = "#c4c0cf"
EAR = "#4d36a6"
NEBULA = "#a184f4"
ROSE = "#d478d8"
TUSK = "#efe6ff"
RED = "#a8432f"
GOLD = "#e3bd72"
WOOD = "#9a663c"
UMBER = "#4e3222"


def line(d, color="ACC", width=8):
    """A stroke with its own ink outline."""
    return edge(d, INK, width + 7) + edge(d, color, width)


def at(body, x, y, deg=0, s=1.0):
    """Place a shape that was drawn around 0,0."""
    return f'<g transform="translate({x} {y}) rotate({deg}) scale({s})">{body}</g>'


def flip(body):
    return f'<g transform="scale(-1 1)">{body}</g>'


def star(x, y, r, color=WHITE):
    k = r * 0.24
    return paint(f"M{x} {y - r}L{x + k} {y - k}L{x + r} {y}L{x + k} {y + k}L{x} {y + r}L{x - k} {y + k}L{x - r} {y}L{x - k} {y - k}Z", color)


# Running flat out, ears streaming.
RUN_DOWN = (
    edge("M6 34H26M4 48H18M12 20H34", "ACC", 6)
    + plate("M28 60L46 70L36 90L18 104L8 95L22 80Z", SHADE) + plate("M58 66L76 66L70 88L56 104L43 97L55 84Z", SHADE)
    + plate("M16 58Q14 32 46 29Q72 27 86 40L86 64Q70 76 42 74Q18 76 16 58Z", HIDE) + paint("M23 52Q24 36 48 34Q62 32 70 36Q42 40 23 52Z", PALE)
    + plate("M20 62L40 70L37 86L42 106H22L18 84Z", HIDE) + plate("M66 62L82 58L90 78L102 94L92 106L76 90Z", HIDE)
    + paint("M25 100H40V104H25ZM89 101L98 92L100 95L93 104Z", TUSK)
    + line("M102 44Q118 52 113 70Q108 82 119 86", INK, 13) + edge("M102 44Q118 52 113 70Q108 82 119 86", HIDE, 13) + edge("M109 62L119 65M107 74L116 78", SHADE, 4)
    + plate("M76 24Q96 14 108 30Q116 46 104 58Q90 62 78 52Z", HIDE) + paint("M84 25Q98 20 105 32Q94 28 82 32Z", PALE)
    + plate("M84 54Q98 72 118 58Q104 84 80 66Z", TUSK, 3.5) + dot(98, 38, 4.5, WHITE)
    + plate("M84 24L68 10L62 19L50 12L51 25L38 28L46 38L39 48L52 51L54 64L70 60Q86 54 88 38Z", EAR)
    + paint("M78 26L66 17L61 26L53 23L56 35L49 41L60 46L64 54Q74 44 78 26Z", NEBULA) + dot(62, 34, 3.5, WHITE) + dot(70, 45, 2.5, WHITE)
)

# One round foot, stamped deep enough to split the deck in two.
KICK = (
    plate("M10 26L104 10L118 98L22 116Z", STEEL) + paint("M16 31L99 16L100 23L18 38Z", WHITE)
    + edge("M88 13L80 30L92 40M30 86L14 92L20 104M104 66L118 60", INK, 10) + edge("M88 13L80 30L92 40M30 86L14 92L20 104M104 66L118 60", "ACC", 4)
    + at(disc(0, 0, 40, INK, 3) + disc(0, 2, 35, EAR, 3) + paint("M0 -33A35 35 0 0 0 -35 2Q-35 10 -32 17Q-26 -14 12 -30Q6 -33 0 -33Z", "#2c1d68")
         + "".join(at(plate("M-9 -11Q0 -20 9 -11Q12 1 0 3Q-12 1 -9 -11Z", TUSK, 3.5), x, y, d) for x, y, d in ((-33, -21, -58), (-13, -37, -20), (13, -37, 20), (33, -21, 58)))
         + edge("M-20 12Q-14 22 -4 25M8 24Q18 20 22 10", NEBULA, 4), 62, 66, 38)
    + edge("M100 28L78 44L84 58L58 66L62 82L40 90L38 112", INK, 13) + edge("M100 28L78 44L84 58L58 66L62 82L40 90L38 112", WHITE, 5)
)

# Trunk up, calling.
TRUMPET = (
    "".join(edge(d, INK, 12) + edge(d, "ACC", 6) for d in ("M66 32A20 20 0 0 1 82 14", "M52 30A34 34 0 0 1 80 2", "M110 22A20 20 0 0 1 114 44"))
    + plate("M6 118Q0 74 26 60Q52 48 72 66Q82 74 80 92L66 118Z", HIDE) + paint("M30 64Q48 56 64 68Q42 66 30 78Z", PALE)
    + line("M70 80Q92 82 96 62Q98 48 90 34", INK, 17) + edge("M70 80Q92 82 96 62Q98 48 90 34", HIDE, 17) + edge("M84 72L98 82M89 60L104 62M86 46L102 44", SHADE, 5)
    + plate("M78 34L98 22L106 34L86 46Z", HIDE) + paint("M83 34L97 26L101 33L88 41Z", INK)
    + plate("M58 92Q84 108 104 84Q104 118 54 110Z", TUSK, 4) + dot(66, 76, 6, WHITE)
    + plate("M52 70L38 56L32 66L18 58L18 72L4 76L14 88L4 100L20 102L22 118H44Q58 100 52 70Z", EAR) + paint("M46 72L38 66L32 76L24 70L26 82L16 88L28 94L30 110H40Q50 94 46 72Z", NEBULA)
    + dot(32, 88, 4, WHITE) + dot(41, 79, 2.8, WHITE)
)

# The seat on her back, and which way it is going.
RIDE = (
    plate("M42 14H82V2L120 25L82 48V36H42Z", "ACC", 5) + edge("M48 21H88", WHITE, 4)
    + plate("M8 88Q50 74 102 88L96 118Q50 104 12 118Z", RED) + "".join(paint(f"M{x} 90L{x + 7} 98L{x} 106L{x - 7} 98Z", GOLD) for x in (28, 54, 80))
    + line("M18 82V28M88 82V56", WOOD, 9) + line("M18 32H40", WOOD, 8) + line("M52 58H88", WOOD, 8)
    + plate("M24 52Q38 44 50 52V74H24Z", "#6d8f56") + edge("M32 52V72M42 52V72", GOLD, 4)
    + plate("M6 72H100V90H6Z", WOOD) + paint("M11 76H95V81H11Z", "#cf9a62")
)


def head(eye):
    """A head from the front, ears wide, around 0,0."""
    ear = plate("M12 -22L30 -40L34 -28L48 -30L44 -16L54 -6L42 0L44 14L30 12L22 22L10 8Z", EAR) + paint("M16 -18L28 -30L32 -22L42 -24L38 -12L45 -6L36 -3L34 7L26 4L18 10Z", NEBULA)
    return (ear + flip(ear)
            + plate("M-20 -20Q-16 -38 0 -38Q16 -38 20 -20Q22 -4 12 8L9 34Q0 42 -9 34L-12 8Q-22 -4 -20 -20Z", HIDE) + paint("M-14 -22Q-10 -34 4 -34Q-6 -26 -8 -6Q-16 -10 -14 -22Z", PALE)
            + edge("M-8 14H8M-7 23H7", SHADE, 4) + plate("M10 6Q26 12 22 30Q12 26 8 16Z", TUSK, 3) + flip(plate("M10 6Q26 12 22 30Q12 26 8 16Z", TUSK, 3))
            + star(-10, -10, eye) + star(10, -10, eye))


# The herd that died behind her, still behind her.
STAMPEDE = (
    paint("M6 118Q4 98 24 100Q34 88 50 98Q64 88 80 98Q96 88 106 100Q124 100 122 118Z", EAR)
    + at(head(10), 32, 38, -8, 0.74) + at(head(10), 96, 38, 8, 0.74)
    + at(head(9), 64, 80, 0, 0.94)
)

V3 = {
    "matriarch_passive": RUN_DOWN,
    "matriarch_q": KICK,
    "matriarch_w": TRUMPET,
    "matriarch_e": RIDE,
    "matriarch_r": STAMPEDE,
}
