"""Wiretap: a tape reel, two pulses, a phone off the hook in its own noise, fast forward and a cassette."""
import math

STEEL_LT = "#d9dee4"
TAPE = "#5a3323"
TAPE_LT = "#8a5a40"
WINE = "#9c3145"
TAN = "#d8bf94"
BOX = "#2b3038"
RED = "#ff4a35"


def line(d, color="ACC", width=8):
    """A stroke with its own ink outline."""
    return edge(d, INK, width + 7) + edge(d, color, width)


def arc(x, y, r, a0, a1):
    p = [(x + r * math.sin(math.radians(a)), y - r * math.cos(math.radians(a))) for a in (a0, a1)]
    return f"{p[0][0]:.1f} {p[0][1]:.1f}A{r} {r} 0 {int(a1 - a0 > 180)} 1 {p[1][0]:.1f} {p[1][1]:.1f}"


def window(x, y, r0, r1, a, w0, w1):
    """One opening of a reel, between radii r0 and r1, round angle a."""
    b = [(x + r * math.sin(math.radians(q)), y - r * math.cos(math.radians(q))) for r, q in ((r1, a + w1), (r0, a + w0))]
    return (f"M{arc(x, y, r1, a - w1, a + w1)}L{b[1][0]:.1f} {b[1][1]:.1f}"
            f"A{r0} {r0} 0 0 0 {x + r0 * math.sin(math.radians(a - w0)):.1f} {y - r0 * math.cos(math.radians(a - w0)):.1f}Z")


# The head reel with its green lens, and the red light on.
RECORDING = (
    disc(58, 68, 50, STEEL_LT, 5)
    + "".join(plate(window(58, 68, 23, 40, a, 26, 38), TAPE, 3) for a in (60, 180, 300))
    + "".join(edge("M" + arc(58, 68, 32, a - 28, a + 28), TAPE_LT, 3) for a in (60, 180, 300))
    + edge("M" + arc(58, 68, 45.5, 292, 350), WHITE, 5)
    + disc(58, 68, 17, BOX) + disc(58, 68, 9, "ACC", 0) + dot(55, 65, 3.5, WHITE)
    + f'<g filter="url(#g1)">{dot(102, 24, 15, RED)}</g>' + disc(102, 24, 14, RED, 5) + dot(98, 20, 4, "#ffd0c8")
)

# The same pulse, twice.
WAVE = "M8 {0}H26L38 {1}L56 {2}L72 {3}L84 {0}H{4}"
SAY_AGAIN = (
    line(WAVE.format(92, 68, 118, 74, 98), STEEL, 8)
    + edge(WAVE.format(44, 8, 82, 18, 120), INK, 21) + edge(WAVE.format(44, 8, 82, 18, 120), "ACC", 13)
    + edge("M10 42H25L37 9", WHITE, 4)
)

# A receiver left off the hook, and the noise it stands in.
BUSY = (
    "".join(plate(f"M{x} {y}H{x + 20}V120H{x}Z", "ACC", 4) + paint(f"M{x + 3} {y + 3}H{x + 17}V{y + 10}H{x + 3}Z", WHITE)
            for x, y in ((4, 84), (28, 62), (52, 92), (76, 56), (100, 78)))
    + '<g transform="rotate(-24 64 44)">'
    + plate("M10 34C10 14 118 14 118 34V56H88V42C78 36 50 36 40 42V56H10Z", TAN, 6) + paint("M18 30C30 20 98 20 110 30L106 33C92 27 36 27 22 33Z", "#fff0d2")
    + plate("M6 52H44V64H6ZM84 52H122V64H84Z", WINE, 5) + "</g>"
)

# Two arrows running away from the tape.
FAST = (
    edge("M4 26C18 18 20 34 34 28M4 102C18 110 20 94 34 100", INK, 14) + edge("M4 26C18 18 20 34 34 28M4 102C18 110 20 94 34 100", TAPE_LT, 7)
    + plate("M16 28L66 64L16 100Z", STEEL_LT) + paint("M22 40L55 64L22 60Z", WHITE)
    + plate("M58 18L120 64L58 110Z", "ACC", 5) + paint("M65 32L108 63L65 58Z", WHITE)
)

# A cassette, and the button that starts it.
PLAYBACK = (
    plate("M8 26H120V94H8Z", BOX, 5) + plate("M16 34H112V70H16Z", TAN, 3) + paint("M18 36H110V43H18Z", WINE)
    + "".join(disc(x, 57, 9, STEEL_LT, 3) + dot(x, 57, 3.5, INK) for x in (28, 100))
    + plate("M30 94L36 80H92L98 94Z", STEEL, 3)
    + f'<g filter="url(#g1)">{paint("M44 20L98 60L44 100Z", "ACC")}</g>' + plate("M42 16L102 60L42 104Z", "ACC", 5) + paint("M49 29L88 58L49 54Z", WHITE)
)

V3 = {
    "wiretap_passive": RECORDING, "wiretap_q": SAY_AGAIN, "wiretap_w": BUSY, "wiretap_e": FAST, "wiretap_r": PLAYBACK,
}
