"""Knell, the Bell Keeper: her bronze bell, a candle, and lights left for the fallen."""

BRONZE = "#c9803c"
BRONZE_DK = "#7d4a24"
BRONZE_LT = "#f0b468"
WAX = "#efe4c8"
SAGE = "#7f9763"
SAGE_DK = "#47583a"
CUFF = "#d2a748"


def flame(x, y, s, heart=True):
    """A candle flame standing on (x, y)."""
    p = lambda a, b: f"{x + a * s:.1f} {y + b * s:.1f}"
    out = plate(f"M{p(0, 0)}Q{p(-13, -2)} {p(-13, -15)}Q{p(-12, -26)} {p(2, -44)}Q{p(4, -32)} {p(10, -26)}Q{p(15, -20)} {p(13, -12)}Q{p(11, -1)} {p(0, 0)}Z", "ACC")
    if heart:
        out += f'<g filter="url(#g1)">{paint(f"M{p(0, -3)}Q{p(-7, -5)} {p(-6, -14)}Q{p(-4, -21)} {p(1, -28)}Q{p(3, -20)} {p(6, -16)}Q{p(8, -5)} {p(0, -3)}Z", WHITE)}</g>'
    return out


def bell(clapper=True):
    """Her bell, upright, filling 30..98 across and 14..104 down."""
    return ((plate("M56 92H72V104Q64 114 56 104Z", DARK) if clapper else "")
            + plate("M56 18Q56 8 64 8Q72 8 72 18V24H56Z", CUFF)
            + plate("M44 32Q46 20 64 20Q82 20 84 32L88 62Q91 78 104 88V98H24V88Q37 78 40 62Z", BRONZE)
            + paint("M50 34Q51 26 60 25L56 62Q53 80 42 90H31Q42 80 46 62Z", BRONZE_LT)
            + paint("M80 36L84 63Q87 80 98 90V94H82Q76 78 76 62Z", BRONZE_DK)
            + edge("M43 48H85", CUFF, 5) + edge("M39 68H89", CUFF, 5))


# One boot print on the deck, heel and sole, and a small flame standing over it.
LEFT_ON = (
    turn(plate("M50 100Q50 86 66 86Q84 84 98 88Q112 92 112 101Q112 110 98 113Q84 116 66 115Q50 114 50 100Z", SAGE)
         + plate("M16 101Q16 87 30 87Q42 87 42 101Q42 114 30 114Q16 114 16 101Z", SAGE)
         + edge("M66 92V109M78 92V110M90 93V109M30 94V107", SAGE_DK, 5), -7, 0, -2, 0.96)
    + flame(64, 84, 1.55)
)

# The bell thrown over to one side, one ring of sound spreading from it.
TOLL = (
    '<ellipse cx="64" cy="82" rx="47" ry="24" fill="none" stroke="' + INK + '" stroke-width="15"/>'
    '<g filter="url(#g1)"><ellipse cx="64" cy="82" rx="47" ry="24" fill="none" stroke="ACC" stroke-width="7"/></g>'
    + turn(bell(), -22, 2, -5, 0.84)
    + '<path d="M17.300 84A47 24 0 0 0 110.700 84" fill="none" stroke="' + INK + '" stroke-width="15"/>'
    '<path d="M17.300 84A47 24 0 0 0 110.700 84" fill="none" stroke="ACC" stroke-width="7"/>'
)

# A lit candle in a dish.
CANDLE = (
    plate("M16 100Q16 94 24 94H104Q112 94 112 100Q108 116 88 116H40Q20 116 16 100Z", BRONZE)
    + paint("M25 99H60V104H31Q26 104 25 99Z", BRONZE_LT)
    + plate("M42 58Q64 48 86 58V98H42Z", WAX)
    + paint("M72 57Q82 58 82 60V94H72Z", "#bfae86")
    + plate("M42 58Q46 50 52 58V76Q47 84 42 76Z", WHITE, 3)
    + edge("M64 58V48", INK, 5)
    + flame(64, 52, 1.02)
)


# Two open hands under a small figure.
CARRY = (
    turn(plate("M52 36Q64 26 76 36L84 64Q86 74 78 76L74 98H54L50 76Q42 74 44 64Z", "ACC") + disc(64, 22, 13, "ACC"), 0, 0, 0, 0.86)
    + paint("M57 44Q62 41 66 44L64 66H54Z", WHITE)
    + plate("M14 52Q20 48 22 58L30 78L58 88Q64 92 62 100L58 118H34Q18 100 15 78Z", SAGE)
    + plate("M114 52Q108 48 106 58L98 78L70 88Q64 92 66 100L70 118H94Q110 100 113 78Z", SAGE)
    + paint("M15 58Q19 58 20 64L28 82L54 92H40Q24 88 18 76Z", LIGHT)
    + edge("M30 114H60", CUFF, 8) + edge("M68 114H98", CUFF, 8)
)

# Someone getting up out of a column of light, the bell ringing over them.
CALL = (
    f'<g filter="url(#g1)">{paint("M40 60H88L98 112H30Z", "ACC")}</g>'
    + turn(plate("M50 84Q64 74 78 84L88 72Q94 67 99 72Q102 77 98 82L84 100V122H44V100L30 82Q26 77 29 72Q34 67 40 72Z", SAGE)
           + disc(64, 68, 13, SAGE), 0, 0, -1, 0.9)
    + turn(bell(), 0, 0, -23, 0.46)
    + edge("M31 24Q24 36 31 48M97 24Q104 36 97 48", WHITE, 6)
)

V3 = {
    "knell_passive": LEFT_ON,
    "knell_q": TOLL,
    "knell_w": CANDLE,
    "knell_e": CARRY,
    "knell_r": CALL,
}
