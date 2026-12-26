"""Solstice, Orrery, Umbra and Equinox."""

IVORY = "#e9e4d4"
BRASS = "#d9a441"
OCHRE = "#b5742a"
SUN = "#ffc13d"
RAY = "#ffe9a8"
MOON = "#cfe0ff"
NIGHT = "#2f4f9e"
DUSK = "#1b2550"
VOID = "#0d1020"
SLATE = "#5b5f70"
VIOLET = "#b9a4ff"
PLUM = "#6a4fc0"


def line(d, color="ACC", width=8):
    """A stroke with its own ink outline."""
    return edge(d, INK, width + 7) + edge(d, color, width)


def hoop(x, y, rx, ry, color, width=8, tilt=0):
    return (f'<g transform="rotate({tilt} {x} {y})">'
            + line(f"M{x - rx} {y}A{rx} {ry} 0 1 1 {x + rx} {y}A{rx} {ry} 0 1 1 {x - rx} {y}", color, width) + "</g>")


def near_side(x, y, rx, ry, color, width=8, tilt=0):
    """The front half of a hoop, drawn over what it circles."""
    return f'<g transform="rotate({tilt} {x} {y})">' + line(f"M{x - rx} {y}A{rx} {ry} 0 0 0 {x + rx} {y}", color, width) + "</g>"


def at(body, x, y, deg=0, s=1):
    """Place a shape that was drawn around 0,0."""
    return f'<g transform="translate({x} {y}) rotate({deg}) scale({s})">{body}</g>'


def spikes(x, y, r0, r1, n, color, start=0, sweep=360, half=9):
    """Sun rays standing on a circle, clockwise from straight up."""
    step = sweep / n if sweep == 360 else sweep / (n - 1)
    return "".join(at(plate(f"M{-half} {-r0}L0 {-r1}L{half} {-r0}Z", color), x, y, start + i * step) for i in range(n))


def sparkle(x, y, r, color=WHITE):
    k = r * 0.22
    return paint(f"M{x} {y - r}L{x + k} {y - k}L{x + r} {y}L{x + k} {y + k}L{x} {y + r}L{x - k} {y + k}L{x - r} {y}L{x - k} {y - k}Z", color)


def planet(x, y, r, color=PLUM, lit=VIOLET):
    return (disc(x, y, r, color)
            + paint(f"M{x - r * 0.82:.1f} {y + r * 0.1:.1f}A{r * 0.84:.1f} {r * 0.84:.1f} 0 0 1 {x + r * 0.2:.1f} {y - r * 0.8:.1f}"
                    f"Q{x - r * 0.3:.1f} {y - r * 0.3:.1f} {x - r * 0.82:.1f} {y + r * 0.1:.1f}Z", lit))


# --- Solstice

# Her medallion: half day, half night.
SEASON = (
    spikes(64, 64, 38, 58, 5, SUN, 198, 144, 10)
    + plate("M64 22A42 42 0 0 0 64 106Z", SUN) + paint("M60 27A37 37 0 0 0 28 66Q36 42 60 38Z", RAY)
    + plate("M64 22A42 42 0 0 1 64 106Z", NIGHT)
    + plate("M72 38A27 27 0 1 1 72 90A30 30 0 0 0 72 38Z", MOON, 3)
    + edge("M64 14V114", INK, 11) + edge("M64 14V114", "ACC", 5)
)

# A bolt of sunlight, straight off the sun.
SUNBOLT = turn(
    spikes(88, 38, 24, 40, 10, SUN, 0, 360, 8)
    + disc(88, 38, 25, SUN) + paint("M69 38A19 19 0 0 1 88 19Q80 28 80 40Z", RAY)
    + plate("M78 36L36 60L58 72L12 116L88 78L66 66L100 48Z", RAY) + paint("M76 44L48 60L68 70L40 92L58 72L36 60Z", WHITE), 0, 0, 1, 0.95)

# The sundial at noon.
NOON = turn(
    spikes(64, 24, 13, 25, 8, SUN, 0, 360, 6) + disc(64, 24, 14, SUN)
    + plate("M10 84V94A54 24 0 0 0 118 94V84Z", OCHRE)
    + f'<ellipse cx="64" cy="84" rx="54" ry="24" fill="{IVORY}" stroke="{INK}" stroke-width="4"/>'
    + edge("M20 84H30M98 84H108M64 102V106M34 98L40 94M94 98L88 94M34 70L40 74M94 70L88 74", OCHRE, 5)
    + plate("M58 92L64 40L88 84Z", BRASS) + paint("M66 52L81 82L62 88Z", RAY), 0, -2, -1, 0.94)

# The sun half under, the first star out.
TWILIGHT = (
    spikes(64, 76, 36, 60, 7, SUN, -78, 156, 9)
    + plate("M28 78A36 36 0 0 1 100 78Z", "#ff9a4a") + paint("M35 74A29 29 0 0 1 64 48Q50 58 48 74Z", RAY)
    + line("M8 80H120", VIOLET, 7) + line("M22 97H92", PLUM, 7) + line("M38 113H74", NIGHT, 6)
    + sparkle(104, 20, 16) + sparkle(20, 22, 9)
)

# Sun and moon in the same sky.
BOTH = (
    plate("M76 8A56 56 0 1 0 116 86A46 46 0 1 1 76 8Z", MOON)
    + paint("M62 13A50 50 0 0 0 20 84Q22 40 58 18Z", WHITE)
    + spikes(80, 56, 21, 37, 10, SUN, 0, 360, 7) + disc(80, 56, 22, SUN) + paint("M63 56A17 17 0 0 1 80 39Q73 47 73 58Z", RAY)
)

# --- Orrery

# The model on its stand.
MODEL = (
    plate("M34 104H94L104 118H24Z", OCHRE) + plate("M57 60H71V106H57Z", BRASS)
    + line("M64 50L22 66", BRASS, 6) + line("M64 50L106 28", BRASS, 6)
    + disc(64, 48, 20, SUN) + paint("M48 48A16 16 0 0 1 64 32Q56 40 56 52Z", RAY)
    + planet(20, 68, 14) + planet(107, 27, 17, NIGHT, MOON)
)

# One planet, ring and all, set around an ally.
SET_ORBIT = (
    hoop(64, 64, 54, 17, BRASS, 9, -20)
    + planet(64, 64, 35)
    + edge("M33 76Q62 90 96 74M44 92Q64 100 84 92", VIOLET, 5)
    + near_side(64, 64, 54, 17, BRASS, 9, -20)
    + disc(24, 28, 10, SUN)
)

# Three planets in one line, and the shot they fire.
ALIGN = turn(
    edge("M10 118L104 24", INK, 17) + edge("M10 118L104 24", "ACC", 10) + edge("M10 118L104 24", WHITE, 4)
    + plate("M120 8L112 48L80 16Z", WHITE)
    + planet(26, 102, 13, NIGHT, MOON) + planet(50, 78, 17, OCHRE, SUN) + planet(80, 48, 21), 0, 0, 0, 0.92)

# Planets whipping round with their tails out.
WHIRL = (
    "".join(turn(plate("M70 10Q110 16 114 60Q98 38 66 38Z", c) + paint("M76 17Q98 24 106 44Q92 32 74 30Z", l) + planet(62, 24, 17, p, l), a)
            for a, c, p, l in ((0, "ACC", PLUM, VIOLET), (120, OCHRE, OCHRE, SUN), (240, NIGHT, NIGHT, MOON)))
    + disc(64, 64, 11, SUN) + dot(60, 60, 4, RAY)
)

# The whole armillary.
GRAND = (
    hoop(64, 64, 50, 50, BRASS, 8) + hoop(64, 64, 50, 17, "ACC", 7, -32) + hoop(64, 64, 50, 17, BRASS, 7, 32)
    + spikes(64, 64, 15, 27, 8, SUN, 0, 360, 6) + disc(64, 64, 17, SUN) + dot(59, 59, 5, RAY)
    + near_side(64, 64, 50, 17, "ACC", 7, -32)
    + planet(22, 91, 13) + planet(106, 38, 13, NIGHT, MOON) + planet(24, 36, 10, OCHRE, SUN)
)

# --- Umbra

# Umbra's helmet, a night sky behind a rim of sun.
PENUMBRA = turn(
    spikes(58, 58, 44, 60, 7, OCHRE, -138, 180, 8)
    + disc(58, 58, 45, SUN) + paint("M18 60A40 40 0 0 1 56 18Q32 32 28 66Z", RAY)
    + disc(70, 66, 44, SLATE) + disc(70, 66, 36, BRASS, 3) + disc(70, 66, 30, VOID, 3)
    + sparkle(60, 60, 11, RAY) + sparkle(84, 52, 8, RAY) + sparkle(78, 80, 9, RAY), 0, 1, 1, 0.93)

# A crescent blade closing like a jaw.
CRESCENT = turn(
    plate("M50 8Q116 14 116 66Q112 112 44 120Q84 98 82 66Q82 32 50 8Z", SUN)
    + paint("M66 16Q108 26 109 64Q106 92 80 106Q98 88 96 64Q94 34 66 16Z", RAY)
    + plate("M82 60L60 66L82 74Z", SUN, 3) + plate("M78 40L56 42L82 54Z", SUN, 3) + plate("M80 80L58 92L74 94Z", SUN, 3)
    + edge("M10 42H36M6 66H42M10 90H36", RAY, 7), 0, 0, 0, 0.94)

# The moon covers the sun completely.
TOTALITY = (
    spikes(64, 64, 40, 62, 8, RAY, 0, 360, 9) + spikes(64, 64, 40, 53, 8, SUN, 22.5, 360, 9)
    + disc(64, 64, 42, WHITE) + disc(64, 64, 34, VOID)
    + sparkle(90, 40, 22)
)

# He slides through his own shadow.
ECLIPSE_STEP = turn(
    plate("M4 64A26 26 0 0 1 30 38A34 34 0 0 0 30 90A26 26 0 0 1 4 64Z", OCHRE)
    + plate("M26 64A34 34 0 0 1 60 30A44 44 0 0 0 60 98A34 34 0 0 1 26 64Z", SUN)
    + spikes(84, 62, 32, 44, 7, SUN, -36, 216, 7)
    + disc(84, 62, 33, RAY) + disc(84, 62, 25, VOID) + sparkle(76, 56, 8, RAY) + sparkle(92, 68, 6, RAY), 0, 0, 0, 0.95)

# The dome of night comes down.
FULL_ECLIPSE = (
    f'<ellipse cx="64" cy="96" rx="57" ry="19" fill="{OCHRE}" stroke="{INK}" stroke-width="4"/>'
    + plate("M12 94V72A52 58 0 0 1 116 72V94A52 16 0 0 1 12 94Z", SUN) + plate("M21 92V74A43 49 0 0 1 107 74V92A43 12 0 0 1 21 92Z", VOID)
    + paint("M28 90V76A36 42 0 0 1 52 38Q38 58 40 95Q32 93 28 90Z", NIGHT)
    + sparkle(66, 50, 13, RAY) + sparkle(50, 76, 8, RAY) + sparkle(84, 72, 10, RAY)
)

# --- Equinox

# A heart as a measure, filled to the half.
MEASURE = (
    plate("M64 116L18 66Q4 44 18 26Q42 8 64 34Q86 8 110 26Q124 44 110 66Z", NIGHT)
    + paint("M16 60H112L108 66L64 111L20 66Z", "ACC") + paint("M18 62H60V100L24 66Z", VIOLET)
    + edge("M14 60H114", INK, 9) + edge("M16 60H112", WHITE, 5)
    + edge("M52 46H64M52 76H64M52 90H64M64 40V98", IVORY, 5) + edge("M24 46Q22 36 32 31", MOON, 6)
)


def sword(blade, lit, glow=None):
    """Equinox's blade, point up, with the sun hilt."""
    return (plate("M0 -62L12 -44V26H-12V-44Z", blade) + paint("M-1 -54V22H-8V-42Z", lit)
            + (edge("M4 -40V20", glow, 4) if glow else "")
            + plate("M-26 26H26V36H-26Z", BRASS) + plate("M-6 36H6V54H-6Z", DUSK) + disc(0, 58, 8, BRASS, 3))


LIGHT_SWORD = sword("#d9d0ff", WHITE)
DARK_SWORD = sword(DUSK, NIGHT, MOON)

# The bright blade, and the wide arc it leaves.
BALANCE_CUT = turn(
    plate("M6 60Q22 6 86 8Q112 10 122 30Q92 20 62 34Q30 48 6 92Q0 78 6 60Z", "ACC") + paint("M12 62Q28 16 84 14Q100 14 108 19Q80 18 56 28Q28 42 10 76Q8 70 12 62Z", VIOLET)
    + at(LIGHT_SWORD, 66, 66, 48, 0.98), 0, 2, 2, 0.92)

# White blade catches black blade.
PARRY = (
    at(DARK_SWORD, 56, 72, 38, 1.02) + at(LIGHT_SWORD, 72, 72, -38, 1.02)
    + spikes(64, 61, 4, 17, 6, SUN, 30, 360, 6) + dot(64, 61, 7, WHITE)
)


def sole(top, heel):
    return (plate("M-15 -14Q-18 -44 0 -46Q19 -44 17 -16Q16 -2 12 8H-11Q-14 -2 -15 -14Z", top)
            + plate("M-11 16H12Q15 38 0 40Q-14 38 -11 16Z", heel) + edge("M-6 -32H8M-7 -19H9M-6 -6H7", INK, 5))


# Two quick footprints, one light and one dark.
STEP = (
    at(sole(IVORY, IVORY), 40, 74, 10, 0.94) + at(sole(NIGHT, NIGHT), 86, 56, 10, 0.94)
    + edge("M66 112L74 102M82 114L90 104", "ACC", 7)
)

# The scales on his back, dead level.
SCALES = (
    plate("M58 24H70V102H58Z", BRASS) + plate("M36 102H92L100 116H28Z", OCHRE)
    + edge("M24 36L8 76M24 36L42 76M104 36L86 76M104 36L120 76", INK, 7) + edge("M24 36L8 76M24 36L42 76M104 36L86 76M104 36L120 76", BRASS, 3)
    + line("M20 34H108", BRASS, 9) + disc(64, 24, 12, "ACC")
    + disc(25, 66, 13, WHITE) + disc(103, 66, 13, DUSK)
    + plate("M4 74H46Q42 94 25 94Q8 94 4 74Z", BRASS) + plate("M82 74H124Q120 94 103 94Q86 94 82 74Z", BRASS)
    + edge("M11 79H28M89 79H106", RAY, 4)
)

V3 = {
    "solstice_passive": SEASON, "solstice_q": SUNBOLT, "solstice_w": NOON, "solstice_e": TWILIGHT, "solstice_r": BOTH,
    "orrery_passive": MODEL, "orrery_q": SET_ORBIT, "orrery_w": ALIGN, "orrery_e": WHIRL, "orrery_r": GRAND,
    "umbra_passive": PENUMBRA, "umbra_q": CRESCENT, "umbra_w": TOTALITY, "umbra_e": ECLIPSE_STEP, "umbra_r": FULL_ECLIPSE,
    "equinox_passive": MEASURE, "equinox_q": BALANCE_CUT, "equinox_w": PARRY, "equinox_e": STEP, "equinox_r": SCALES,
}
