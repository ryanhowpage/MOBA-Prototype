"""Compactor: a walking trash compactor."""

PAINT = "#c9bf2c"
SHADE = "#8c851a"
PALE = "#eee77a"
RUST = "#b0643c"
SLATE = "#6c8796"
BONE = "#d8d4c4"
IRON = "#3b3e36"
HOLE = "#12140f"


def spark(x, y, r, color=WHITE):
    k = r * 0.26
    return plate(f"M{x} {y - r}L{x + k:.1f} {y - k:.1f}L{x + r} {y}L{x + k:.1f} {y + k:.1f}L{x} {y + r}L{x - k:.1f} {y + k:.1f}L{x - r} {y}L{x - k:.1f} {y - k:.1f}Z", color, 3)


# A pressed cube with a toothed bite out of it, crumbs still falling.
WASTED = (
    plate("M14 30H62L68 42L80 40L82 54L95 56L92 70L104 76V114H14Z", RUST, 5)
    + paint("M17 33H44V58H17Z", SLATE) + paint("M17 61H34V88H17Z", BONE) + paint("M17 91H52V111H17Z", STEEL)
    + paint("M37 61H66V88H37Z", "#8a4a2c") + paint("M47 33H60L66 45L77 43V58H47Z", BONE)
    + paint("M69 61H80V74H69Z", SLATE) + paint("M55 91H80V111H55Z", SLATE) + paint("M83 80H101V111H83Z", RUST)
    + edge("M45 33V59M17 59.5H80M35.5 61V89M67.5 60V89M17 89.5H82M53.5 91V112M81.5 78V112", INK, 3.5)
    + edge("M20 36H40", WHITE, 3)
    + plate("M84 12L98 9L101 22L88 26Z", STEEL, 4) + plate("M104 32L115 30L116 42L106 44Z", BONE, 4) + plate("M72 20L80 17L83 26L75 29Z", RUST, 3.5)
)

# The cube itself, strapped and thrown.
CUBE = (
    edge("M10 98L30 84M8 74L24 65M26 116L42 102", INK, 13) + edge("M10 98L30 84M8 74L24 65M26 116L42 102", "ACC", 6)
    + plate("M70 10L116 32V80L72 106L28 82V34Z", IRON, 6)
    + paint("M70 14L90 23.5L48 45L31 36Z", BONE) + paint("M93 25L112 33.5L92 45L72 36Z", RUST) + paint("M69 38L89 47L72 57L51 46.5Z", SLATE)
    + paint("M31 40L50 50V72L31 62Z", RUST) + paint("M53 52L70 61V80L53 71Z", STEEL) + paint("M31 66L50 76V90L31 80Z", SLATE) + paint("M53 75L70 84V101L53 92Z", BONE)
    + paint("M74 61L92 51V70L74 80Z", SLATE) + paint("M95 49L113 38V58L95 68Z", BONE) + paint("M74 84L96 72V88L74 101Z", RUST) + paint("M99 70L113 62V78L99 86Z", STEEL)
    + edge("M49 21L93 45V93M93 21L50 45V94", INK, 9) + edge("M49 21L93 45V93M93 21L50 45V94", LIGHT, 4)
)

# Its doors stand open and somebody is going in.
CLIMB = (
    plate("M34 12H94V116H34Z", PAINT, 5)
    + plate("M42 24H86V106H42Z", HOLE, 4)
    + light("M47 32V98") + light("M81 32V98")
    + plate("M34 14L10 24V34L18 41L10 48V56L18 63L10 70V78L18 85L10 92V104L34 114Z", PAINT, 5) + paint("M29 24L22 27V101L29 104Z", SHADE)
    + plate("M94 14L118 24V34L110 41L118 48V56L110 63L118 70V78L110 85L118 92V104L94 114Z", PAINT, 5) + paint("M99 24L106 27V101L99 104Z", SHADE)
    + plate("M54 120V84H42L64 52L86 84H74V120Z", WHITE, 5)
)

# Two toothed doors meeting.
SNAP = (
    plate("M8 16H50L66 32L50 48L66 64L50 80L66 96L50 112H8Z", PAINT, 5)
    + paint("M13 21H48L59 32L46 45H13Z", PALE)
    + plate("M120 16H78L92 32L76 48L92 64L76 80L92 96L78 112H120Z", PAINT, 5) + paint("M115 107H90V21H115Z", SHADE)
    + edge("M52 19L64 32L49 48L64 64L49 80L64 96L52 109", INK, 13) + edge("M52 19L64 32L49 48L64 64L49 80L64 96L52 109", LIGHT, 7)
    + edge("M80 19L92 32L77 48L92 64L77 80L92 96L80 109", INK, 13) + edge("M80 19L92 32L77 48L92 64L77 80L92 96L80 109", LIGHT, 7)
    + plate("M14 54H36V74H14Z", IRON, 3) + edge("M19 70L27 58M27 70L34 59", "ACC", 4)
    + spark(71, 48, 17)
)

# Its own front, shut tight, eyes blazing and the warning lamp turning.
LOAD = (
    plate("M50 20Q50 4 64 4Q78 4 78 20V26H50Z", "#ff9a3c", 4) + edge("M57 18Q57 11 63 10", WHITE, 4)
    + edge("M40 16L28 8M88 16L100 8", INK, 11) + edge("M40 16L28 8M88 16L100 8", "#ffb45e", 5)
    + plate("M12 24H116V52H12Z", IRON, 5)
    + disc(30, 38, 9, LIGHT, 3) + disc(64, 38, 9, LIGHT, 3) + disc(98, 38, 9, LIGHT, 3)
    + f'<g filter="url(#g1)">{dot(30, 38, 6, "#fff6c8")}{dot(64, 38, 6, "#fff6c8")}{dot(98, 38, 6, "#fff6c8")}</g>'
    + plate("M18 52H110V118H18Z", PAINT, 5) + paint("M23 57H54V113H23Z", PALE)
    + paint("M76 57H105V113H76Z", SHADE)
    + edge("M64 54L74 64L56 77L74 91L56 104L64 117", INK, 17) + edge("M64 56L74 64L56 77L74 91L56 104L62 115", LIGHT, 8)
    + edge("M30 72H42M30 84H42M30 96H42", INK, 6)
)

V3 = {"compactor_passive": WASTED, "compactor_q": CUBE, "compactor_w": CLIMB, "compactor_e": SNAP, "compactor_r": LOAD}
