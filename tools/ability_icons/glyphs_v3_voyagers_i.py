"""Parsec, Sharkbite with Jarvis, and Strafe."""
import math

IVORY = "#e9e4d4"
NIGHT = "#141a26"
GOLD = "#e0ac4c"
HOT = "#ffd76a"
FIRE = "#ff8a2e"
RED = "#e8413c"
RED_LIGHT = "#ff8a7c"
MAGENTA = "#c24a9c"
PINK = "#ef8ccb"
HULL = "#5f7390"
HULL_LIGHT = "#b4c4d8"
WATER = "#1c7f94"
CYAN = "#4fd4f0"
ORANGE = "#f08a2c"
BROWN = "#7a5533"


def line(d, color="ACC", width=8):
    """A stroke with its own ink outline."""
    return edge(d, INK, width + 7) + edge(d, color, width)


def flame(x, y, s=1, color=FIRE, core=HOT):
    """A flame standing on (x, y)."""
    return (f'<g transform="translate({x} {y}) scale({s})">'
            + plate("M0 0Q-26 -4 -24 -28Q-23 -42 -12 -50Q-12 -38 -5 -36Q-8 -58 6 -72Q8 -52 18 -42Q28 -30 23 -14Q17 0 0 0Z", color, 4 / s)
            + paint("M0 -5Q-14 -8 -12 -22Q-11 -29 -6 -33Q-3 -26 3 -26Q2 -36 6 -43Q16 -30 13 -16Q10 -6 0 -5Z", core) + "</g>")


def burst(x, y, r, n, color, inner=0.55, start=0):
    p = []
    for i in range(n * 2):
        a = math.pi * i / n + start
        rr = r if i % 2 == 0 else r * inner
        p.append(f"{x + rr * math.cos(a):.1f} {y + rr * math.sin(a):.1f}")
    return plate("M" + "L".join(p) + "Z", color)


def flip(body):
    return f'<g transform="translate(128 0) scale(-1 1)">{body}</g>'


# --- Parsec

DISTANCE = (
    plate("M30 84H112V116H30Z", HOT) + paint("M34 88H108V92H34Z", "#ffffff") + edge("M46 101V115M60 107V115M74 101V115M88 107V115M100 101V115", INK, 3.5) + plate("M106 78H116V120H106Z", STEEL, 3)
    + plate("M10 34Q10 10 34 10H58Q86 10 86 38V88H20Q10 88 10 78Z", MAGENTA) + paint("M16 36Q16 16 36 16H56Q32 24 26 46L25 74H16Z", PINK)
    + disc(49, 48, 23, STEEL) + "".join(f'<g transform="rotate({a} 49 48)">{edge("M49 31V38", INK, 5)}</g>' for a in range(0, 360, 60)) + disc(49, 48, 8, NIGHT, 3)
)

RAM = (
    flip(edge("M54 34Q22 14 14 48Q12 80 38 78Q52 74 46 60Q42 52 34 56", INK, 27) + edge("M54 34Q22 14 14 48Q12 80 38 78Q52 74 46 60Q42 52 34 56", GOLD, 18) + edge("M46 26Q22 20 18 46", HOT, 5))
    + edge("M54 34Q22 14 14 48Q12 80 38 78Q52 74 46 60Q42 52 34 56", INK, 27) + edge("M54 34Q22 14 14 48Q12 80 38 78Q52 74 46 60Q42 52 34 56", GOLD, 18) + edge("M46 26Q22 20 18 46", HOT, 5)
    + plate("M44 24H84L90 58L78 108L64 118L50 108L38 58Z", MAGENTA) + paint("M48 29H62V112L54 105L43 58Z", PINK)
    + plate("M42 56L60 64L58 74L46 70ZM86 56L68 64L70 74L82 70Z", "#ffffff", 3) + plate("M52 98H76L70 110L64 114L58 110Z", NIGHT, 3)
)

PROVOKE = (
    plate("M10 26Q10 12 24 12H104Q118 12 118 26V74Q118 88 104 88H62L34 116V88H24Q10 88 10 74Z", IVORY) + paint("M16 28Q16 18 26 18H100Q48 26 22 60L16 66Z", "#ffffff")
    + plate("M54 22H76L72 60H58Z", RED) + paint("M58 25H64L63 57H60Z", RED_LIGHT) + disc(65, 73, 8.5, RED)
    + edge("M28 38L42 46M102 38L88 46", MAGENTA, 7)
)

HOP = (
    plate("M22 100H88V116H22Z", STEEL) + paint("M27 103H83V107H27Z", LIGHT)
    + "".join(line(f"M30 {y}L80 {y - 10}", c, 9) for y, c in ((98, MAGENTA), (84, PINK), (70, MAGENTA), (56, PINK)))
    + plate("M24 34H86V46H24Z", STEEL) + plate("M55 -2L84 24H68V36H42V24H26Z", "ACC", 4) + paint("M55 6L68 18H60V32H50V18H42Z", "#ffffff")
    + edge("M100 50V34M112 66V46", "ACC", 6)
)

WING = (plate("M48 30L4 12L10 50L48 62Z", IVORY) + "".join(paint(d, NIGHT) for d in ("M16 21L28 26L29 36L18 32Z", "M29 37L41 41V51L30 47Z", "M12 38L19 41L20 49L13 47Z")) + edge("M8 14L48 31", MAGENTA, 5))
PARSEC_JUMP = (
    WING + flip(WING)
    + "".join(plate(f"M{x} 82H{x + 22}L{x + 20} 100L{x + 11} 122L{x + 2} 100Z", FIRE) + paint(f"M{x + 6} 84H{x + 16}L{x + 11} 108Z", "#fff2b8") for x in (38, 68))
    + plate("M38 14Q38 4 48 4H80Q90 4 90 14V74H38Z", MAGENTA) + paint("M43 15Q43 9 49 9H60V70H43Z", PINK)
    + plate("M36 70H62V84H36ZM66 70H92V84H66Z", STEEL) + disc(64, 38, 15, NIGHT) + dot(64, 38, 9, HOT) + edge("M38 58H90", GOLD, 6)
)

# --- Sharkbite


def drop_red(x, y, s):
    """A drop of blood."""
    return (f'<g transform="translate({x} {y}) scale({s})">' + plate("M0 -30Q22 2 20 14Q18 32 0 32Q-18 32 -20 14Q-22 2 0 -30Z", RED, 4 / s)
            + paint("M-3 -14Q-14 4 -13 14Q-12 20 -7 23Q-9 8 -3 -14Z", RED_LIGHT) + "</g>")


FIN = plate("M24 96Q34 40 88 12Q78 52 102 96Z", HULL) + paint("M32 90Q42 48 78 24Q54 56 50 90Z", HULL_LIGHT) + edge("M78 60L90 56M80 72L94 68", INK, 4)


def waves(y, color=WATER, top="ACC"):
    return (plate(f"M9 {y}Q17 {y - 11} 27 {y}T46 {y}T65 {y}T84 {y}T103 {y}T119 {y}V106Q119 114 111 114H17Q9 114 9 106Z", color)
            + edge(f"M13 {y}Q19 {y - 7} 27 {y + 2}T46 {y + 2}T65 {y + 2}T84 {y + 2}T103 {y + 2}T115 {y}", top, 5))


BLOOD_WATER = turn(FIN, 0, -4, 0) + waves(92) + paint("M34 104Q52 96 72 104Q88 110 70 114H40Q24 110 34 104Z", RED) + drop_red(104, 36, 0.72)

JAVELIN = (
    turn(plate("M59 40H69V124H59Z", HULL) + paint("M61 44H64V120H61Z", HULL_LIGHT) + plate("M54 66H74V80H54ZM54 100H74V110H54Z", "ACC", 3)
         + plate("M64 -10L84 26L76 48L64 40L52 48L44 26Z", LIGHT) + paint("M62 0V37L54 42L49 26Z", "#ffffff") + paint("M66 12L78 27L73 42L66 37Z", STEEL)
         + disc(64, 26, 4.5, RED, 2.5), 45, 0, 2, 0.98)
    + edge("M14 74L4 84M50 112L40 122", "ACC", 6)
)

JAVELIN_RECAST = (
    line("M8 36L26 54L8 72M34 36L52 54L34 72", "ACC", 9)
    + turn(plate("M85 -4H95V76H85Z", HULL) + paint("M87 0H90V72H87Z", HULL_LIGHT) + plate("M80 10H100V22H80ZM80 48H100V58H80Z", "ACC", 3)
           + plate("M90 118L72 90L78 70L90 78L102 70L108 90Z", LIGHT) + paint("M88 110L77 90L81 77L88 82Z", "#ffffff"), 14, 0, 0)
    + plate("M44 112L60 98L72 106L86 98L102 108L118 100L122 118H40Z", "#6b7486", 3)
)

CIRCLING = (
    edge("M104 86A48 48 0 1 0 28 90", INK, 17) + edge("M104 86A48 48 0 1 0 28 90", "ACC", 9) + plate("M18 72L20 108L50 98Z", "ACC", 4)
    + f'<g transform="translate(26 24) scale(.62)">{FIN}</g>' + line("M36 86Q48 78 60 86T84 86", CYAN, 6)
)

SHARK = (  # Swims to the left; about 120 wide and 60 high around (64, 64).
    plate("M4 66Q24 40 60 40L72 18L82 42Q100 48 108 58L126 36L122 66L128 90L106 72Q92 84 70 86L62 104L50 86Q20 84 4 66Z", HULL)
    + paint("M12 64Q30 46 64 46Q92 48 104 60Q60 54 12 64Z", HULL_LIGHT) + paint("M12 70Q30 74 60 73Q50 82 40 80Q22 78 12 70Z", IVORY)
    + disc(30, 58, 4.5, RED, 2.5) + edge("M46 58V70M54 58V71", INK, 4)
)

FIN_HOP = turn(SHARK, 32, 0, -14, 0.88) + waves(100) + edge("M14 82L6 70M112 88L120 76M28 88L24 78", CYAN, 6)

BLOOD_TRAIL = (
    drop_red(24, 100, 0.5) + drop_red(46, 74, 0.72) + drop_red(84, 44, 1.16)
    + edge("M8 78L20 66M30 48L42 36", "ACC", 6)
)

HEAD = (  # Jarvis's head in profile, jaws open to the left.
    plate("M4 44Q34 14 78 14L94 -2L102 20Q122 34 122 64Q122 92 104 112H60Q36 110 20 96L30 88Q48 90 62 78Q48 62 8 58Z", HULL)
    + paint("M12 44Q38 21 78 20Q98 24 106 34Q58 30 12 50Z", HULL_LIGHT)
    + paint("M14 56Q50 60 66 78Q50 92 32 92Q30 80 14 56Z", "#7a1f2c")
    + "".join(plate(d, "#ffffff", 2.5) for d in ("M12 55L24 57L20 70Z", "M25 57L37 60L33 73Z", "M38 60L50 65L44 77Z", "M26 95L35 92L31 79Z", "M37 95L47 92L42 80Z"))
    + disc(74, 42, 8, RED, 3) + edge("M94 54V78M106 56V80", INK, 5)
)

CHOMP = turn(HEAD, 0, 0, 4, 0.94)

THRASH = (
    edge("M14 34Q8 64 22 92M112 24Q124 44 116 66", "ACC", 8)
    + plate("M52 120Q40 84 56 54Q42 32 24 24Q48 6 70 38Q86 10 112 12Q100 34 78 56Q94 84 78 120Z", HULL) + paint("M57 114Q48 84 63 54Q50 34 38 26Q56 22 70 48Q66 84 68 114Z", HULL_LIGHT)
    + edge("M62 76H78M62 92H78", INK, 5)
)

DEEP_DIVE = (
    waves(76, "#17516e")
    + turn(SHARK, -62, 0, -2, 0.92) + "".join(disc(x, y, r, CYAN, 3) for x, y, r in ((18, 96, 7), (30, 82, 4.5), (108, 104, 6)))
    + edge("M14 84H30M98 84H114", CYAN, 5)
)

TOOTH_UP = "".join(plate(f"M{x} {y}H{x + 17}L{x + 8.5} {y + 24}Z", "#ffffff", 3) for x, y in ((19, 40), (37, 33), (56, 31), (75, 33), (93, 40)))
TOOTH_DOWN = "".join(plate(f"M{x} {y}H{x + 17}L{x + 8.5} {y - 24}Z", "#ffffff", 3) for x, y in ((27, 92), (46, 98), (65, 98), (84, 92)))
LAST_BITE = (
    plate("M6 60Q8 10 64 8Q120 10 122 60Q120 118 64 120Q8 118 6 60Z", HULL) + paint("M12 56Q16 16 62 14Q34 24 24 58Z", HULL_LIGHT)
    + plate("M16 46Q38 26 64 26Q90 26 112 46Q118 66 110 84Q90 106 64 106Q38 106 18 84Q10 66 16 46Z", "#7a1f2c") + paint("M40 66Q64 54 88 66Q84 80 64 80Q44 80 40 66Z", RED)
    + TOOTH_UP + TOOTH_DOWN
)

# --- Strafe


def smg(color, shine):
    """Her light machine pistol, pointing right."""
    return (plate("M88 49H118V63H88Z", STEEL, 3) + plate("M10 46H92V68H10Z", LIGHT) + paint("M14 50H88V55H14Z", "#ffffff")
            + plate("M26 40H70V52H26Z", color) + paint("M29 43H67V46H29Z", shine) + plate("M14 66H34L28 98H8Z", color) + plate("M50 66H66L62 108H46Z", DARK) + paint("M53 70H57L54 104H50Z", STEEL))


TWIN = (
    turn(flip(smg(CYAN, "#c6f6ff")), 40, 1, 0, 0.9) + turn(smg(ORANGE, HOT), -40, -1, 0, 0.9)
)

SLIDE = (
    edge("M4 46H34M2 66H24M6 86H20", "ACC", 7)
    + turn(plate("M42 22H80V50L110 64Q120 70 118 86H40Q34 56 42 22Z", ORANGE) + paint("M47 27H56Q52 54 54 80H45Q42 54 47 27Z", HOT) + plate("M36 82H120V96H36Z", IVORY) + plate("M38 34H84V46H38Z", BROWN, 3)
           + edge("M70 58L82 52M80 64L92 58", INK, 5), -10, 2, -4, 0.94)
    + "".join(plate(d, HOT, 3) for d in ("M20 118L42 104L52 118Z", "M58 118L72 106L84 118Z"))
)

HOT_MAGS = (
    flame(40, 60, 0.72) + flame(86, 56, 0.8)
    + turn("".join(plate(f"M{x} 32V18Q{x} 6 {x + 9} 2Q{x + 18} 6 {x + 18} 18V32Z", GOLD, 3) for x in (42, 64))
           + plate("M36 28H88Q88 78 104 116H52Q36 76 36 28Z", DARK) + paint("M41 33H51Q52 76 66 111H56Q42 76 41 33Z", STEEL)
           + "".join(plate(d, "ACC", 3) for d in ("M58 42H78V52H58Z", "M60 62H81V72H60Z", "M65 82H88V92H67Z")), 6, -4, 2, 0.96)
)

PIN_DOWN = (
    plate("M10 100L34 92L48 104L62 92L80 104L98 94L118 102L108 120H18Z", "#6b7486") + edge("M48 104L42 118M80 104L88 118", INK, 4)
    + plate("M58 66H70L66 108H62Z", LIGHT) + plate("M34 4H94V20H82L86 48Q104 54 104 72H24Q24 54 42 48L46 20H34Z", RED)
    + paint("M39 8H62V16H52L49 52Q36 56 31 67H40Q50 58 56 54L60 16V8Z", RED_LIGHT)
    + edge("M22 86L12 78M106 86L116 78", "ACC", 6)
)

OVERCLOCK = (
    flame(30, 58, 0.8) + flame(64, 46, 0.72) + flame(98, 58, 0.8)
    + disc(64, 74, 45, DARK) + disc(64, 74, 34, IVORY, 3) + edge("M64 45V52M64 96V103M35 74H42M86 74H93", INK, 5)
    + plate("M64 40A34 34 0 0 1 98 74H64Z", RED, 3) + edge("M64 74L84 54", INK, 11) + edge("M64 74L84 54", "ACC", 5) + edge("M64 74V58", INK, 7) + disc(64, 74, 7, STEEL, 3)
)

V3 = {
    "parsec_passive": DISTANCE, "parsec_q": RAM, "parsec_w": PROVOKE, "parsec_e": turn(HOP, 0, 0, 2, 0.94), "parsec_r": PARSEC_JUMP,
    "sharkbite_passive": BLOOD_WATER, "sharkbite_q": JAVELIN, "sharkbite_q_recast": JAVELIN_RECAST, "sharkbite_w": CIRCLING, "sharkbite_e": FIN_HOP, "sharkbite_r": BLOOD_TRAIL,
    "sharkbite_cq": CHOMP, "sharkbite_cw": THRASH, "sharkbite_ce": DEEP_DIVE, "sharkbite_cr": LAST_BITE,
    "strafe_passive": TWIN, "strafe_q": SLIDE, "strafe_w": HOT_MAGS, "strafe_e": PIN_DOWN, "strafe_r": turn(OVERCLOCK, 0, 0, 2, 0.93),
}
