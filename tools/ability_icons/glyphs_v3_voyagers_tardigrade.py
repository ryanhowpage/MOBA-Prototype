"""Tardigrade."""

MOSS = "#8aa63f"
PALE = "#d9e3a4"
FOLD = "#4c5f22"
HUSK = "#b39a66"
HUSK_LIT = "#e2cf9d"
HUSK_DK = "#6d5733"
CLAW = "#f1e6c4"
CLAW_DK = "#b89f6c"
STRAP = "#d2601f"
WATER = "#7fd8cb"
MOUTH = "#7a3044"


def at(body, x, y, deg=0, s=1):
    """Place a shape that was drawn around 0,0."""
    return f'<g transform="translate({x} {y}) rotate({deg}) scale({s})">{body}</g>'


def claw(x, y, deg=0, s=1):
    """One hooked claw, its root at 0,0 and its point curling down."""
    return at(plate("M-11 -4Q-9 -15 3 -15Q26 -11 30 26Q15 9 2 10Q-9 9 -11 -4Z", CLAW, 4)
              + paint("M-6 -5Q-3 -11 4 -11Q19 -7 26 14Q13 -1 -5 -1Z", WHITE) + edge("M2 6Q14 6 23 17", CLAW_DK, 3), x, y, deg, s)


# The husk, wrinkled from pole to pole, inside a clock ring that is running out.
DRY = (
    f'<circle cx="64" cy="64" r="50" fill="none" stroke="{INK}" stroke-width="15"/>'
    + f'<circle cx="64" cy="64" r="50" fill="none" stroke="{FOLD}" stroke-width="8"/>'
    + '<g filter="url(#g1)">' + edge("M64 14A50 50 0 1 1 20.7 89", "ACC", 8) + "</g>"
    + "".join(at(paint("M-2.5 -47H2.5V-37H-2.5Z", INK), 64, 64, i * 30) for i in range(12))
    + plate("M64 31Q74 28 82 36Q95 40 95 54Q101 65 94 76Q91 90 78 93Q65 101 51 94Q37 91 34 77Q27 65 33 54Q33 41 46 36Q54 28 64 31Z", HUSK)
    + paint("M62 35Q50 36 42 44Q35 55 36 68Q44 45 62 35Z", HUSK_LIT)
    + paint("M94 62Q95 86 72 93Q86 80 87 58Z", HUSK_DK)
    + edge("M64 34Q44 62 52 92M64 34Q34 50 38 78M64 34Q64 62 67 94M64 34Q84 58 81 90M64 34Q94 48 93 72", HUSK_DK, 4)
    + dot(64, 36, 5, INK)
)

# Three hooked claws come down over an armored edge and dig in.
HANG = turn(
    plate("M8 92L26 78L116 86L120 104L98 118H22Z", DARK) + edge("M26 84L112 92", LIGHT, 3)
    + plate("M6 6H78Q100 14 100 34Q88 50 60 47Q26 50 8 38Z", MOSS) + paint("M10 9H74Q88 15 92 26Q60 16 10 24Z", PALE)
    + edge("M30 14Q24 28 32 44M54 12Q48 28 56 46", FOLD, 5)
    + claw(28, 48, 8, 1.42) + claw(56, 50, 0, 1.52) + claw(86, 42, -8, 1.42)
    + light("M44 98L36 114M78 100L74 116"),
    0, -6, 2, 0.88
)

# A drop of water with claws of its own.
SOAK = (
    plate("M64 6Q104 52 104 78A40 40 0 0 1 24 78Q24 52 64 6Z", WATER, 5)
    + paint("M62 20Q36 54 34 76Q34 90 42 99Q38 62 62 20Z", WHITE)
    + paint("M97 74A34 34 0 0 1 58 111Q86 104 87 56Q95 66 97 74Z", "#3f9f98")
    + claw(20, 66, -8, 0.8) + claw(16, 88, 0, 0.8)
    + f'<g transform="translate(128 0) scale(-1 1)">{claw(20, 66, -8, 0.8)}{claw(16, 88, 0, 0.8)}</g>'
    + cross(64, 80, 19, "ACC")
)

# Belly down, all eight legs out, seen from above, and the deck cracked round him.
_LIMB = "".join(plate(f"M64 {y - 3}L{x + 4} {yy - 11}Q{x - 11} {yy} {x + 4} {yy + 11}L64 {y + 25}Z", MOSS, 4)
                + "".join(edge(f"M{x - 1} {yy + d}L{x - 9} {yy + d * 1.7}", CLAW, 4.5) for d in (-6, 0, 6))
                for y, x, yy in ((30, 27, 20), (44, 21, 47), (58, 21, 76), (72, 30, 102)))
FLOP = turn(
    light("M8 8L20 14M4 34H12M4 62H11M8 92L16 88M24 118L32 110M120 8L108 14M124 34H116M124 62H117M120 92L112 88M104 118L96 110")
    + _LIMB + f'<g transform="translate(128 0) scale(-1 1)">{_LIMB}</g>'
    + plate("M64 10Q84 12 84 32Q94 52 92 74Q88 104 64 112Q40 104 36 74Q34 52 44 32Q44 12 64 10Z", MOSS, 4.5)
    + paint("M61 15Q49 18 49 34Q40 54 42 74Q44 88 52 98Q44 56 61 15Z", PALE)
    + edge("M45 42Q64 50 83 42M41 62Q64 71 87 62M44 83Q64 92 84 83", FOLD, 5)
    + edge("M42 53Q64 61 86 53", INK, 11) + edge("M42 53Q64 61 86 53", STRAP, 6)
    + disc(64, 19, 9, MOUTH, 3) + dot(64, 19, 3.5, INK) + dot(51, 27, 3, INK) + dot(77, 27, 3, INK),
    0, 0, 0, 0.92
)

# The ball at full speed.
ROLL = turn(
    edge("M4 38H34M2 64H26M6 92H36", INK, 12) + '<g filter="url(#g1)">' + edge("M4 38H34M2 64H26M6 92H36", "ACC", 6) + "</g>"
    + disc(77, 64, 43, MOSS, 5)
    + paint("M72 26Q42 32 40 62Q42 78 48 86Q42 48 72 26Z", PALE)
    + paint("M116 66A39 39 0 0 1 72 103Q104 96 107 48Q115 56 116 66Z", FOLD)
    + edge("M77 24Q54 44 58 98M77 24Q88 60 78 104M77 24Q112 44 104 90", FOLD, 5)
    + edge("M42 46Q78 76 116 54", INK, 15) + edge("M42 46Q78 76 116 54", STRAP, 9) + edge("M46 45Q78 71 112 52", COPPER, 2.5)
    + plate("M70 56L88 58L86 74L70 71Z", STEEL, 3)
    + claw(58, 88, 30, 0.66) + claw(76, 93, 14, 0.66)
    + plate("M22 104L34 112L28 122L14 116Z", DARK, 3) + plate("M44 110L52 120L42 124Z", DARK, 3),
    0, -1, 0, 0.94
)

V3 = {"tardigrade_passive": DRY, "tardigrade_q": HANG, "tardigrade_w": SOAK, "tardigrade_e": FLOP, "tardigrade_r": ROLL}
