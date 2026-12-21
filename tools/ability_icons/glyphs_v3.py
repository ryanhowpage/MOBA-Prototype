"""Keel and Rivet. Lit Hull ability glyphs."""

OLIVE = "#72825c"
GOLD = "#ddc584"
YELLOW = "#f2b926"
IRON = "#736e61"

# A hooked towline, under tension toward the upper left.
TOW = (
    edge("M22 21L59 50", INK, 17)
    + edge("M22 21L59 50", STEEL, 10)
    + edge("M29 23L26 29M39 30L35 37M49 38L45 45", DARK, 4)
    + plate("M42 54L63 28L81 41L77 51L64 67Z", OLIVE)
    + paint("M46 53L64 32L70 36L52 58Z", GOLD)
    + plate("M63 62L77 45Q111 63 91 91Q76 111 48 98L30 84L31 60L51 77Q66 89 76 78Q82 70 63 62Z", STEEL)
    + paint("M34 81L50 91Q81 107 96 72Q90 105 53 98L33 84Z", DARK)
    + edge("M68 62L78 51Q93 59 93 69M31 62L30 79L48 89", LIGHT, 4)
    + light("M56 55L68 41")
)

V3 = {
    "keel_q": TOW,
}
