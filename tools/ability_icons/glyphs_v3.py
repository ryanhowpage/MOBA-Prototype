"""Keel and Rivet. Lit Hull ability glyphs."""

OLIVE = "#72825c"
GOLD = "#ddc584"
YELLOW = "#f2b926"
IRON = "#736e61"
BRASS = "#d9d18d"
SHADE = "#877744"
HIGHLIGHT = "#fff5c2"
AMBER = "#ffbf26"
SLATE = "#36404d"


def bolt(x, y, r, color):
    return f'<circle cx="{x}" cy="{y}" r="{r}" fill="{color}" stroke="{INK}" stroke-width="3"/>'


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

# Two allies shelter behind a single shield that absorbs a hit from the right.
LAST = (
    "".join(
        f'<g transform="translate({x} {y})">'
        + plate("M-19 21Q-18 6 0 6Q18 6 19 21V27H-19Z", color)
        + f'<circle r="12" fill="{color}" stroke="{INK}" stroke-width="4"/>'
        + "</g>" for x, y, color in ((46, 36, STEEL), (37, 72, WHITE))
    )
    + plate("M57 21L83 32L88 60L82 89L59 108L50 94L57 64L51 33Z", GOLD)
    + plate("M59 30L76 37L81 58L75 85L60 99L65 63Z", OLIVE, 3)
    + light("M73 38L79 59L72 85L63 94")
    + paint("M80 61L94 54L92 36L101 49L114 44L105 60L115 72L99 68L91 86L92 68Z", WHITE)
    + edge("M96 58L109 53", "ACC", 4)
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

# Rivet leans in behind one huge shoulder, hard hat lamp lit.
CHECK = (
    edge("M20 42H44M15 59H31M19 78H29", AMBER, 4)
    + plate("M18 28L27 19L55 30L51 47L23 42Z", STEEL)
    + plate("M17 94L27 57L53 39L80 48L93 76L67 106L36 104Z", SLATE)
    + paint("M24 93L32 57L43 54L37 83L63 88L57 102H35Z", SHADE)
    + edge("M29 94L39 63", BRASS, 6)
    + plate("M41 40L75 31L76 51L65 62L53 64L43 55Z", "#cc8860")
    + paint("M45 43L78 37L75 45L55 52Z", INK)
    + plate("M31 40Q30 21 49 17Q66 13 73 29L81 34L35 47Z", BRASS)
    + edge("M38 38L67 30", SHADE, 4)
    + bolt(67, 29, 8, AMBER)
    + light("M65 29H69")
    + edge("M52 48L65 44", HIGHLIGHT, 3)
    + plate("M43 78L60 59L83 45L99 54L103 74L88 89L60 97Z", BRASS)
    + paint("M48 78L61 59L84 49L89 53L65 66L53 84Z", HIGHLIGHT)
    + paint("M56 87L77 80L96 59L100 73L85 86L61 94Z", SHADE)
    + plate("M49 84L70 102L51 111L31 99Z", STEEL, 3)
    + paint("M90 66L101 55L106 35L109 54L117 50L112 66L116 80L105 74L98 88L99 72Z", HIGHLIGHT)
    + light("M97 66L109 61")
)

# A dock punch clock with its hand past the end of the shift.
OVERTIME = (
    plate("M37 32V14H81V38Z", HIGHLIGHT, 3)
    + edge("M45 20H52M61 20H72", SHADE, 4)
    + plate("M18 40L27 27H88L99 38V96L90 106H27L18 95Z", BRASS)
    + paint("M22 88H94V95L86 102H30Z", SHADE)
    + edge("M32 34H84", INK, 5)
    + plate("M27 41H89V91H27Z", SLATE, 3)
    + paint("M58 66V43H87V65Z", AMBER)
    + edge("M35 65H40M57 81V86M37 49L41 53", HIGHLIGHT, 4)
    + edge("M44 65H58L76 50", INK, 9)
    + edge("M44 65H58L76 50", "#ffffff", 5)
    + bolt(57, 66, 5, HIGHLIGHT)
    + light("M63 45H81V55")
    + edge("M71 70L84 84L71 98M93 70L106 84L93 98", INK, 16)
    + edge("M71 70L84 84L71 98M93 70L106 84L93 98", AMBER, 9)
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
