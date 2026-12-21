"""Lit Hull shop equipment."""

# A flared blade insulated by three copper windings.
BLADE = (
    plate("M18 97L44 71L57 84L31 110L19 108Z", DARK)
    + edge("M25 99L41 83", STEEL, 4)
    + plate("M38 71L66 36L109 17L96 58L59 89Z", STEEL)
    + paint("M43 70L69 39L104 22L58 74Z", LIGHT)
    + paint("M54 78L105 22L92 56L60 83Z", "ACC")
    + paint("M59 79L95 38L88 53Z", DARK)
    + plate("M22 57L44 62L66 84L71 106L57 98L30 71Z", "ACC")
    + edge("M29 62L42 66L61 85", WHITE)
    + edge("M49 60L68 77M55 52L76 71M62 44L84 65", INK, 8)
    + edge("M49 60L68 77M55 52L76 71M62 44L84 65", "#f99e46", 4)
    + light("M28 45L44 40L46 27L70 24M83 89L97 84L104 69")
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

V3 = {
    "arcguard_blade": BLADE,
    "bulwark_plate": ARMOR,
}
