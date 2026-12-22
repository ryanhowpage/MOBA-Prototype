"""Sable, Vigil and Wane."""

BONE = "#efe9f6"
GLOW = "#d9c8ff"
LILAC = "#b18cf0"
CRYSTAL = "#8a6cf0"
AMETHYST = "#4d35a8"
LEATHER = "#8a5a3c"
UMBER = "#4e3222"
BRASS = "#d9a441"
TEAL = "#2b7f8c"
FOAM = "#8fe0e6"
NAVY = "#262a55"
VOID = "#0d0b1c"
ROSE = "#ff5f8f"


def line(d, color="ACC", width=8):
    """A stroke with its own ink outline."""
    return edge(d, INK, width + 7) + edge(d, color, width)


def at(body, x, y, deg=0, s=1):
    """Place a shape that was drawn around 0,0."""
    return f'<g transform="translate({x} {y}) rotate({deg}) scale({s})">{body}</g>'


def sparkle(x, y, r, color=WHITE):
    k = r * 0.22
    return paint(f"M{x} {y - r}L{x + k} {y - k}L{x + r} {y}L{x + k} {y + k}L{x} {y + r}L{x - k} {y + k}L{x - r} {y}L{x - k} {y - k}Z", color)


def crystal(x, y, deg=0, s=1):
    """One of Vigil's crystals, growing up from x,y."""
    return at(plate("M-11 0L-14 -34L0 -62L14 -34L11 0Z", CRYSTAL) + paint("M-8 -2L-10 -33L-1 -52V-2Z", GLOW)
              + paint("M3 -2V-50L10 -33L8 -2Z", AMETHYST), x, y, deg, s)


def rays(x, y, r0, r1, n, color, start=0, half=9):
    return "".join(at(plate(f"M{-half} {-r0}L0 {-r1}L{half} {-r0}Z", color), x, y, start + i * 360 / n) for i in range(n))


# --- Sable


def moon(x, y, s, color, lit, deg=0):
    """One of her crescent charms."""
    return at(plate("M10 -30A31 31 0 1 0 30 12A25 25 0 0 1 10 -30Z", color, 4.5) + paint("M-2 -25A26 26 0 0 0 -22 12Q-20 -12 -2 -25Z", lit), x, y, deg, s)


# Two marks set, the third one going off.
MARK = (
    moon(34, 36, 0.82, LILAC, GLOW) + moon(94, 36, 0.82, LILAC, GLOW)
    + rays(62, 86, 24, 42, 9, ROSE, 0, 9) + disc(62, 86, 27, VOID) + moon(63, 87, 0.66, WHITE, WHITE)
)

# Her long curved blade and the line it leaves.
CUT = (
    edge("M12 74Q16 26 72 10", INK, 14) + edge("M12 74Q16 26 72 10", "ACC", 7)
    + plate("M44 84Q92 64 116 8Q122 70 58 100Z", BONE) + paint("M50 85Q92 66 113 24Q108 60 60 88Z", WHITE) + edge("M57 95Q104 72 115 34", LILAC, 4)
    + plate("M34 76L60 104L52 112L26 84Z", BRASS)
    + line("M36 98L18 116", UMBER, 10) + edge("M32 98L36 102M24 106L28 110", BRASS, 4)
)

# A thrown knife, still spinning out.
THROW = (
    edge("M6 44H30M2 66H22M8 88H32", "ACC", 7)
    + at(plate("M4 -19L66 0L4 19L-6 0Z", BONE) + paint("M8 -14L56 0H0Z", WHITE) + paint("M0 1H56L8 14Z", LILAC)
         + plate("M-30 -7H2V7H-30Z", LEATHER) + edge("M-22 -6L-18 6M-12 -6L-8 6", UMBER, 4)
         + line("M-32 0A9 9 0 1 0 -50 0A9 9 0 1 0 -32 0", STEEL, 5), 60, 64, -12)
)

# The hood arrives first.
NIGHT_STEP = (
    plate("M60 30L2 26L30 44L0 54L28 68L2 84L32 92L14 112H74Z", NAVY) + paint("M58 38L22 34L42 46L18 55L40 68Z", CRYSTAL)
    + plate("M52 6Q104 20 112 66Q112 92 100 114H38Q30 60 52 6Z", LEATHER) + paint("M54 16Q40 58 46 108H56Q48 56 66 22Z", "#c98a5e")
    + plate("M68 48Q98 42 102 70Q100 98 80 102Q58 94 58 72Q58 54 68 48Z", VOID)
    + edge("M66 68L78 74M96 70L88 74", GLOW, 7)
)

# The moon shows its skull.
DEAD_NIGHT = (
    plate("M64 8A50 50 0 0 1 114 58Q114 82 96 94V112H32V94Q14 82 14 58A50 50 0 0 1 64 8Z", GLOW)
    + paint("M64 14A44 44 0 0 1 72 15Q34 24 34 62Q34 78 42 90L38 106V90Q20 78 20 58A44 44 0 0 1 64 14Z", WHITE)
    + paint("M30 62Q30 46 46 48Q58 50 56 64Q52 78 40 76Q30 74 30 62ZM98 62Q98 46 82 48Q70 50 72 64Q76 78 88 76Q98 74 98 62ZM64 74L72 88H56Z", VOID)
    + edge("M50 98V112M64 98V112M78 98V112", INK, 5) + dot(80, 28, 6, LILAC) + dot(96, 38, 4, LILAC) + dot(60, 32, 4, LILAC)
    + dot(45, 63, 5, "ACC") + dot(83, 63, 5, "ACC")
)

# --- Vigil

# Vigil's helmet, one eye fixed on you.
FIXATION = turn(
    crystal(34, 46, -40, 0.72) + crystal(50, 30, -16, 0.5) + crystal(24, 66, -72, 0.6)
    + plate("M22 70Q22 20 68 18Q112 20 112 70V92L96 112H42L22 92Z", TEAL) + paint("M29 70Q30 36 56 27Q42 44 42 104L29 90Z", FOAM)
    + plate("M24 46Q68 34 112 46V74H78V92H64V74H24Z", BONE)
    + plate("M32 54H62V68H32Z", VOID, 3) + plate("M80 54H106V68H80Z", VOID, 3)
    + edge("M39 61H55", LILAC, 6) + f'<g filter="url(#g1)">{edge("M87 61H99", GLOW, 9)}</g>' + edge("M88 61H98", WHITE, 4)
    + edge("M46 98H58M84 98H94", INK, 5),
    0, 3, 2, 0.94
)

# The crystal arm, thrown in ahead of the rest.
CLOSE_GAP = (
    edge("M8 60L32 84M22 98L38 114M60 8L84 32M98 22L114 38", "ACC", 8)
    + at(plate("M-52 -20H-14V20H-52Z", TEAL) + paint("M-48 -15H-18V-6H-48Z", FOAM) + edge("M-38 -18V18", INK, 5)
         + plate("M-14 -26L6 -46L10 -28L34 -36L28 -18L66 0L28 18L34 36L10 28L6 46L-14 26Z", CRYSTAL)
         + paint("M-9 -22L3 -34L8 -20L26 -27L20 -12L52 0H-9Z", GLOW) + paint("M-9 5L48 4L20 14L25 27L8 21L3 34L-9 22Z", AMETHYST)
         + plate("M-24 -28H-8V28H-24Z", BONE), 62, 62, 40)
)

# The wave breaks on a wall of crystal.
BREAKWATER = (
    plate("M4 116Q0 46 42 22Q76 6 90 34Q78 28 68 36Q80 42 76 58Q66 50 56 58Q48 72 58 88Q66 104 84 116Z", TEAL)
    + paint("M12 110Q10 54 46 30Q62 21 76 27Q54 32 44 54Q34 78 44 110Z", FOAM) + edge("M25 108Q22 70 42 48", WHITE, 5)
    + plate("M66 118L62 84L74 66L88 84L86 118Z", CRYSTAL) + paint("M70 112L68 85L74 75V112Z", GLOW)
    + plate("M80 118L78 44L98 10L118 44L114 118Z", CRYSTAL) + paint("M86 112L84 46L96 24V112Z", GLOW) + paint("M101 24L112 46L109 112H101Z", AMETHYST)
    + disc(58, 14, 5, WHITE, 3) + disc(78, 10, 4, WHITE, 3)
)

# A whip made of shards.
SHARD_LASH = (
    edge("M24 104Q6 62 42 56Q86 54 72 28Q66 14 96 16", INK, 11) + edge("M24 104Q6 62 42 56Q86 54 72 28Q66 14 96 16", GLOW, 4)
    + "".join(at(plate("M-15 0L0 -12L17 0L0 12Z", CRYSTAL) + paint("M-10 -1L0 -8L11 -1Z", GLOW), x, y, d, s)
              for x, y, d, s in ((17, 74, -72, 1.0), (36, 57, -12, 1.05), (62, 51, -22, 1.1), (75, 32, -104, 1.0)))
    + at(plate("M-16 -14L34 0L-16 14L-6 0Z", CRYSTAL) + paint("M-9 -9L25 -1H-2Z", WHITE), 92, 17, 8)
    + line("M24 92L34 118", LEATHER, 11) + edge("M22 98L32 94M26 107L36 103", BRASS, 4)
)

# The crystal takes the heart.
TAKE_ME = (
    "".join(crystal(x, y, d, s) for x, y, d, s in ((40, 44, -34, 0.66), (88, 44, 34, 0.66), (30, 66, -78, 0.52), (98, 66, 78, 0.52), (64, 48, 0, 0.72), (44, 88, -128, 0.52), (84, 88, 128, 0.52)))
    + plate("M64 114L24 74Q10 56 22 40Q42 24 64 46Q86 24 106 40Q118 56 104 74Z", ROSE)
    + plate("M64 46Q86 24 106 40Q118 56 104 74L64 114L74 92L58 78L72 62Z", CRYSTAL, 3) + paint("M72 48Q88 34 101 44L82 62Z", GLOW) + paint("M108 58L99 74L74 100L80 88L74 80Z", AMETHYST)
    + edge("M28 58Q26 48 36 44", WHITE, 6)
)

# --- Wane

# Two eyes under the navigator's cap.
DARK_EYES = (
    plate("M22 120Q24 98 40 94H88Q104 98 106 120Z", BONE) + plate("M30 60H98V84Q92 108 64 112Q36 108 30 84Z", AMETHYST) + paint("M38 64H90V84Q86 101 64 104Q42 101 38 84Z", VOID)
    + f'<g filter="url(#g1)">{paint("M41 77Q54 76 60 89Q46 95 41 77ZM87 77Q74 76 68 89Q82 95 87 77Z", WHITE)}</g>'
    + plate("M8 30Q36 8 64 8Q92 8 120 30L104 50H24Z", BONE) + paint("M17 31Q40 15 62 14Q40 28 34 46H27Z", WHITE)
    + plate("M24 46H104V60H24Z", NAVY) + plate("M20 58Q64 74 108 58L102 72Q64 84 26 72Z", VOID)
    + edge("M30 53H98", BRASS, 4) + sparkle(64, 34, 15, "ACC") + sparkle(64, 34, 9, WHITE)
)

# A bolt with no light in it.
LIGHTLESS = (
    edge("M82 14L30 66L56 70L22 112L98 58L70 52L112 16Z", INK, 22) + edge("M82 14L30 66L56 70L22 112L98 58L70 52L112 16Z", GLOW, 13)
    + paint("M82 14L30 66L56 70L22 112L98 58L70 52L112 16Z", VOID) + edge("M82 24L48 58M60 74L50 86", CRYSTAL, 5)
)

# Four fingers and a thumb.
REACH = ("M46 54L38 24", "M58 50L55 14", "M71 50L73 14", "M83 54L91 24", "M46 68L22 52")

# The pool reaches up and holds on.
SHADE = (
    plate("M8 94Q6 78 34 78Q64 70 94 76Q124 78 120 94Q124 108 98 110Q86 120 64 116Q40 122 30 112Q6 110 8 94Z", LILAC)
    + paint("M18 94Q18 86 38 86Q64 78 92 84Q112 86 110 94Q108 102 92 102Q80 110 64 107Q44 112 34 104Q18 102 18 94Z", VOID)
    + "".join(edge(d, INK, 24) for d in REACH) + paint("M42 50H88L86 72Q80 82 84 94Q64 102 44 94Q50 82 44 72Z", INK)
    + "".join(edge(d, LILAC, 15) for d in REACH) + paint("M42 50H88L84 70Q78 80 80 92Q64 97 48 92Q54 80 46 70Z", LILAC)
    + edge("M52 60Q50 72 58 84", AMETHYST, 5)
)

# A star coming down where Wane stood.
STARFALL = turn(
    plate("M112 4L78 74L46 46Z", "ACC") + plate("M118 38L80 82L68 66Z", CRYSTAL, 3) + plate("M80 4L46 46L60 60Z", CRYSTAL, 3) + paint("M106 14L70 62L56 48Z", GLOW)
    + at(plate("M0 -42L12 -14L42 -11L19 9L26 39L0 23L-26 39L-19 9L-42 -11L-12 -14Z", WHITE) + paint("M2 -30L10 -10L32 -8L14 7L19 29L2 18Z", GLOW), 50, 74, -14),
    0, -1, 3, 0.94
)

# Night comes down like an eyelid.
NIGHTFALL = (
    plate("M4 66Q64 -2 124 66Q64 134 4 66Z", BONE)
    + disc(64, 74, 27, "ACC") + dot(64, 78, 14, VOID) + dot(54, 90, 5, WHITE)
    + plate("M4 66Q64 -10 124 66Q64 92 4 66Z", NAVY) + paint("M16 64Q38 38 60 34Q40 48 36 71Q24 68 16 64Z", CRYSTAL)
    + sparkle(68, 53, 15) + sparkle(94, 60, 8) + sparkle(46, 60, 8)
    + plate("M10 26A17 17 0 1 0 32 8A21 21 0 0 1 10 26Z", WHITE, 4)
)

V3 = {
    "sable_passive": MARK, "sable_q": CUT, "sable_w": THROW, "sable_e": NIGHT_STEP, "sable_r": DEAD_NIGHT,
    "vigil_passive": FIXATION, "vigil_q": CLOSE_GAP, "vigil_w": BREAKWATER, "vigil_e": SHARD_LASH, "vigil_r": TAKE_ME,
    "wane_passive": DARK_EYES, "wane_q": LIGHTLESS, "wane_w": SHADE, "wane_e": STARFALL, "wane_r": NIGHTFALL,
}
