"""Lit Hull shop equipment."""

# A long, single-edged blade above a copper-wound ricasso and flared guard.
BLADE = (
    plate("M17 100L39 78L50 89L28 111L17 110Z", DARK)
    + edge("M24 101L38 87", STEEL, 4)
    + plate("M32 74L88 21L112 15L103 45L53 94Z", STEEL)
    + paint("M37 74L90 24L107 19L48 82Z", LIGHT)
    + paint("M48 82L107 19L100 44L54 89Z", "ACC")
    + paint("M60 77L100 33L95 44L63 79Z", DARK)
    + edge("M46 65L64 83M53 59L71 76", INK, 10)
    + edge("M46 65L64 83M53 59L71 76", "#ff9843", 6)
    + edge("M47 64L54 71M54 58L61 65", WHITE, 2)
    + plate("M15 57L32 61L66 95L70 112L53 103L24 74Z", "ACC")
    + edge("M21 62L32 66L61 95", WHITE)
    + light("M26 46L41 41L43 30L66 24M84 93L98 86L103 68")
)

# A salvaged cuirass with a recessed collar and overlapping belly plates.
ARMOR = (
    plate("M31 39L42 23L64 29L86 23L97 39L90 92L64 108L38 92Z", DARK)
    + edge("M40 80L64 91L88 80M42 91L64 101L86 91", STEEL, 5)
    + plate("M19 56L22 34L43 20L50 38L39 59ZM109 56L106 34L85 20L78 38L89 59Z", "ACC")
    + edge("M24 45L27 36L41 27M90 27L102 36", LIGHT)
    + plate("M32 44L44 30L54 45H74L84 30L96 44L91 72L64 86L37 72Z", STEEL)
    + paint("M35 45L44 35L52 49H64V79L41 68Z", LIGHT)
    + paint("M64 49L78 48L85 36L93 46L87 68L64 80Z", DARK)
    + plate("M37 51L64 61L91 51L87 64L64 76L41 64Z", "ACC", 3)
    + light("M57 55H71")
)

# Outer crystal facets focus into one four-point burst.
NOVA = (
    plate("M64 15L86 44L64 64L42 44ZM64 113L42 84L64 64L86 84Z", "ACC")
    + plate("M15 64L39 45L59 64L39 83ZM113 64L89 45L69 64L89 83Z", DARK)
    + paint("M64 20V57L47 43ZM64 71L80 84L64 107ZM21 64L39 50L52 64Z", LIGHT)
    + paint("M75 64H107L89 78ZM21 64H53L39 78Z", "ACC")
    + edge("M30 30L40 40M98 30L88 40M30 98L40 88M98 98L88 88", STEEL, 4)
    + plate("M64 33L73 55L94 64L73 73L64 95L55 73L34 64L55 55Z", WHITE, 3)
    + light("M64 46V82M46 64H82")
)

# The raised heel exposes a bank of magnetic sole contacts.
BOOTS = (
    edge("M19 33H46M25 47H41M17 61H34", "ACC", 5)
    + plate("M46 22L82 28L68 66L82 77L102 81L110 95L104 106L52 100L22 84L26 69Z", DARK)
    + plate("M44 20L86 26L79 45L38 39Z", "ACC")
    + edge("M47 25L80 30", LIGHT, 4)
    + plate("M38 42L72 48L64 68L78 81L99 82L104 92L66 91L29 73Z", STEEL, 3)
    + paint("M40 45L54 48L44 68L63 84L33 71Z", LIGHT)
    + plate("M51 50L70 54L63 69L46 63Z", "ACC", 3)
    + edge("M35 79L58 91M74 98H99", "ACC", 6)
    + light("M33 80L40 84M48 88L55 92M79 98H86M94 98H100")
)

V3 = {
    "arcguard_blade": BLADE, "bulwark_plate": ARMOR,
    "nova_lattice": NOVA, "swift_boots": BOOTS,
}
