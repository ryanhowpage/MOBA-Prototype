"""Keel and Rivet. Lit Hull ability glyphs."""

OLIVE = "#72825c"
GOLD = "#ddc584"
YELLOW = "#f2b926"
IRON = "#736e61"

# A rescue hook draws the harness ring left along a taut cable.
TOW = (
    edge("M18 50H62", INK, 16)
    + edge("M18 50H62", STEEL, 9)
    + edge("M24 46L28 54M35 46L39 54", DARK, 3)
    + plate("M44 36H64L76 49L64 64H44Z", OLIVE)
    + edge("M49 41V59", GOLD, 5)
    + plate("M78 83L98 66L111 86L96 106L72 99Z", OLIVE)
    + edge("M90 92L104 80", GOLD, 5)
    + edge("M82 60A15 15 0 1 1 81.9 60", INK, 17)
    + edge("M82 60A15 15 0 1 1 81.9 60", GOLD, 10)
    + plate("M61 42H79Q101 42 101 60Q100 81 80 81L66 69L82 65Q91 57 78 56H61Z", STEEL)
    + edge("M64 46H80Q95 46 96 58", LIGHT)
    + edge("M69 68Q64 77 72 85", GOLD, 8)
    + paint("M17 85L42 65V77H59V93H42V105Z", "ACC")
    + light("M26 85H52")
)

# Interlocked plates catch a frontal hit.
BRACE = (
    plate("M19 36L64 20L109 36L103 72Q97 94 64 109Q31 94 25 72Z", GOLD)
    + plate("M28 42L64 29L100 42L94 72Q88 88 64 100Q40 88 34 72Z", OLIVE, 3)
    + paint("M64 31L99 43L93 72Q87 87 64 98Z", "#354432")
    + edge("M24 38L64 24L92 34", WHITE)
    + plate("M33 50L55 58L64 47L73 58L95 50L92 65L71 74L64 91L57 74L36 65Z", STEEL, 3)
    + paint("M36 53L57 61L64 52L64 79L59 70L38 62Z", LIGHT)
    + light("M43 59L64 68L85 59")
)

# The downward stroke breaks the deck at the anchor's crown.
DROP = (
    edge("M39 20V39M89 20V39M29 31V48M99 31V48", GOLD, 4)
    + plate("M54 35L51 26L58 17H70L77 26L74 35L70 39V75L85 66L79 60L106 50L102 80L96 75L64 100L32 75L26 80L22 50L49 60L43 66L58 75V39Z", STEEL)
    + paint("M64 43H69V78L89 66L85 61L103 55L99 74L96 71L64 95Z", DARK)
    + edge("M28 57L34 68L60 86M61 39V73", LIGHT, 4)
    + plate("M42 38H86V50H42Z", OLIVE, 3)
    + light("M61 28H67M23 93L39 97L33 104L54 102M74 102L85 99")
)

# Two small hulls shelter under the same projecting barrier.
LAST = (
    paint("M18 56L66 31L110 56L99 94H29Z", "#293d3b")
    + "".join(
        f'<g transform="translate({x} 0)">'
        + plate("M0 54L9 76L19 83L18 98L0 90L-18 98L-19 83L-9 76Z", OLIVE)
        + paint("M0 60V87L-12 91L-13 83Z", STEEL)
        + edge("M-4 78L0 70L4 78", WHITE, 3)
        + "</g>" for x in (43, 85)
    )
    + plate("M15 70L21 43L54 23L64 29L74 23L107 43L113 70L92 54L64 44L36 54Z", GOLD)
    + paint("M24 46L52 29L57 35L41 45L22 54ZM104 46L76 29L71 35L87 45L106 54Z", OLIVE)
    + plate("M49 37L64 21L79 37L64 62Z", STEEL)
    + paint("M64 26V54L54 37Z", WHITE)
    + light("M22 61L38 50L50 46M78 46L90 50L106 61")
)

# A heavy diagonal hammer with a striped striking face.
SLAM = (
    plate("M24 93L69 48L81 60L36 106L24 105Z", IRON)
    + edge("M32 94L62 64", STEEL, 5)
    + plate("M25 41L47 19L65 23L98 56L75 81L39 55Z", YELLOW)
    + paint("M30 41L48 23L62 26L42 47Z", WHITE)
    + paint("M42 51L64 28L87 52L66 70Z", IRON)
    + edge("M51 50L66 35M60 58L75 43", YELLOW, 5)
    + plate("M65 77L94 48L105 59L76 88Z", STEEL)
    + edge("M70 76L94 53", LIGHT)
    + light("M76 96L85 88L89 91L94 82L108 74")
    + paint("M74 94L71 111L64 98ZM68 91L55 96L60 86Z", YELLOW)
)

# Forward-leaning pauldron and a visor tucked behind it.
CHECK = (
    edge("M22 53H49M18 69H37M24 85H44", YELLOW, 5)
    + plate("M36 46L39 31L55 21L75 25L84 40L77 59L52 65Z", STEEL)
    + paint("M41 42L81 35L77 53L51 57Z", INK)
    + light("M55 45L75 42")
    + plate("M32 95L49 64L78 51L97 53L110 77L97 96L61 103Z", YELLOW)
    + paint("M40 91L53 68L77 57L89 57L67 67L52 92Z", WHITE)
    + paint("M54 99L75 65L85 61L65 100ZM70 99L91 61L95 69L81 97Z", IRON)
    + plate("M86 96L100 63L108 77L98 94Z", DARK, 3)
    + edge("M96 54L107 43M103 58L114 54", WHITE, 4)
)

# A governor needle pinned past the yellow zone.
OVERTIME = (
    plate("M49 32V19H79V32L98 45L109 69L102 91L82 105H46L26 91L19 69L30 45Z", IRON)
    + edge("M55 23H73", STEEL, 4)
    + plate("M27 73A37 37 0 1 1 101 73L95 88H33Z", DARK)
    + edge("M35 73A29 29 0 0 1 75 43", YELLOW, 9)
    + edge("M88 53L94 64", "#f16d37", 8)
    + plate("M45 80L90 41L70 85L56 90Z", WHITE, 3)
    + light("M56 77L79 55")
    + edge("M46 96H82", YELLOW, 5)
)

# Telescoping pneumatic ram, punching through a spark burst.
DRIVER = (
    paint("M86 17L92 31L108 22L101 39L114 47L92 48L93 66L70 38L82 34Z", WHITE)
    + edge("M52 22L62 34M103 65L111 73M30 49L44 35M78 100L96 81", YELLOW, 4)
    + plate("M37 65L76 26L102 52L63 91Z", STEEL)
    + paint("M50 65L79 36L85 42L56 71Z", LIGHT)
    + paint("M60 75L89 46L96 53L67 82Z", DARK)
    + plate("M63 34L73 24L104 55L94 65Z", IRON)
    + light("M74 30L98 54")
    + plate("M17 74L44 47L81 84L54 111L29 105L22 98Z", YELLOW)
    + paint("M22 75L44 53L52 61L28 84Z", WHITE)
    + paint("M31 86L39 78L57 96L70 83L75 88L54 106Z", IRON)
    + edge("M41 60L68 87", INK, 6)
)

V3 = {
    "keel_q": TOW, "keel_w": BRACE, "keel_e": DROP, "keel_r": LAST,
    "rivet_q": SLAM, "rivet_w": CHECK, "rivet_e": OVERTIME, "rivet_r": DRIVER,
}
