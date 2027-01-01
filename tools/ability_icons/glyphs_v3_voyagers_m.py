"""Retrograde."""
import math

IVORY = "#efe6d2"
BRASS = "#c9a04e"
COAT = "#231b45"
VIOLET = "#6a379e"
LILAC = "#b58cff"  # his energy: brighter than the frame, so it reads at 32 pixels


def line(d, color=LILAC, width=8):
    """A stroke with its own ink outline."""
    return edge(d, INK, width + 7) + edge(d, color, width)


def at(x, y, r, deg):
    """The point at deg on a circle, 0 = twelve o'clock, clockwise."""
    a = math.radians(deg - 90)
    return f"{x + r * math.cos(a):.1f} {y + r * math.sin(a):.1f}"


def ticks(x, y, r0, r1, count, color, width):
    return edge("".join(f"M{at(x, y, r0, i * 360 / count)}L{at(x, y, r1, i * 360 / count)}" for i in range(count)), color, width)


def hand(x, y, r, deg, width, color):
    """A tapered clock hand with a short tail."""
    return plate(f"M{at(x, y, r * 0.2, deg + 180)}L{at(x, y, width, deg - 80)}L{at(x, y, r, deg)}L{at(x, y, width, deg + 80)}Z", color, 4)


# --- Passive: Retraced Steps. Two glowing boot prints, and an arrow turning back along them.

SOLE = "M64 14Q82 14 82 38Q82 56 74 70H53Q46 56 46 38Q46 14 64 14Z"
HEEL = "M53 78H74Q80 96 72 106Q64 112 55 106Q48 96 53 78Z"


def boot_print(x, y, deg, s, color, tread):
    return turn(plate(SOLE, color, 6) + plate(HEEL, color, 6) + edge("M54 32H74M53 46H75M57 60H71M57 92H71", tread, 5), deg, x - 64, y - 64, s)


STEPS = (
    boot_print(38, 80, 12, 0.66, LILAC, COAT)
    + boot_print(76, 44, 12, 0.66, IVORY, VIOLET)
    + line("M100 74Q104 104 74 106", LILAC, 8)
    + plate("M80 90V120L56 106Z", LILAC, 4)
)


# --- Q: Return Path. The hooked ring off his back, with an arrow looping home inside it.

def fin(deg):
    return turn(plate("M48 32Q50 8 82 7Q71 16 76 34Z", LILAC, 5) + edge("M57 22Q61 14 69 12", WHITE, 3), deg)


RETURN_PATH = (
    "".join(fin(i * 60) for i in range(6))
    + edge("M27 64A37 37 0 1 1 101 64A37 37 0 1 1 27 64", INK, 20)
    + edge("M27 64A37 37 0 1 1 101 64A37 37 0 1 1 27 64", IVORY, 13)
    + edge("M32 64A32 32 0 1 1 96 64A32 32 0 1 1 32 64", VIOLET, 3)
    + line("M50 55H70Q80 55 80 65Q80 75 70 75H62", WHITE, 6)
    + plate("M65 62V88L44 75Z", WHITE, 4)
)


# --- W: Take It Back. His chest dial, the hand swinging back to the left.

TAKE_BACK = (
    disc(66, 68, 42, BRASS, 5) + disc(66, 68, 33, IVORY, 4)
    + ticks(66, 68, 24, 29, 12, COAT, 4)
    + paint(f"M66 68L{at(66, 68, 29, 300)}A29 29 0 0 1 {at(66, 68, 29, 0)}Z", LILAC)
    + hand(66, 68, 28, 0, 5, "#8d84ad") + hand(66, 68, 32, 300, 7, COAT) + disc(66, 68, 6, BRASS, 3)
    + line(f"M{at(66, 68, 53, 32)}A53 53 0 0 0 {at(66, 68, 53, 318)}", LILAC, 8)
    + turn(plate("M64 46V82L38 64Z", LILAC, 4), -48, -40, -38)
)


# --- E: Cut Ahead. A dial cut clean in two.

def half(sign):
    arc = 1 if sign > 0 else 0
    ends = f"M{at(64, 64, 42, 45)}A42 42 0 0 {arc} {at(64, 64, 42, 225)}Z"
    face = f"M{at(64, 64, 31, 45)}A31 31 0 0 {arc} {at(64, 64, 31, 225)}Z"
    marks = "".join(f"M{at(64, 64, 22, d)}L{at(64, 64, 27, d)}" for d in ((75, 105, 135, 165, 195) if sign > 0 else (255, 285, 315, 345, 15)))
    return f'<g transform="translate({7 * sign} {7 * sign})">{plate(ends, BRASS, 5)}{plate(face, VIOLET, 3)}{edge(marks, IVORY, 5)}</g>'


CUT_AHEAD = (
    half(-1) + half(1)
    + plate("M14 114Q54 60 115 13Q76 72 14 114Z", INK, 9)
    + f'<g filter="url(#g1)">{paint("M14 114Q54 60 115 13Q76 72 14 114Z", LILAC)}{paint("M28 100Q58 62 104 24Q72 68 28 100Z", "#ffffff")}</g>'
)


# --- R: Walk It Back. A figure striding backward, its after-image already there.

WALKER = "M52 34Q64 28 74 36L78 50L94 60Q99 66 93 71Q88 74 82 70L70 62L68 74L86 90L92 112Q92 119 84 119Q79 119 77 114L72 97L56 84L46 98L30 112Q24 115 20 109Q17 103 22 99L35 88L46 66L48 54L38 62L36 76Q33 82 27 80Q22 77 24 71L27 55Z"


def walker(dx, color, width, head):
    return f'<g transform="translate({dx} 0)">{plate(WALKER, color, width)}{disc(66, 18, 12, head, width)}</g>'


WALK_BACK = (
    turn(f'<g opacity="0.6">{walker(-18, LILAC, 4, LILAC)}</g>' + walker(16, IVORY, 6, IVORY), 0, 3, -2, 0.9)
    + line("M66 104H34", LILAC, 9) + plate("M40 86V122L10 104Z", LILAC, 5)
)


V3 = {
    "retrograde_passive": STEPS,
    "retrograde_q": RETURN_PATH,
    "retrograde_w": TAKE_BACK,
    "retrograde_e": CUT_AHEAD,
    "retrograde_r": WALK_BACK,
}
