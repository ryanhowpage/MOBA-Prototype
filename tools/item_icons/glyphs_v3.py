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

V3 = {
    "arcguard_blade": BLADE,
}
