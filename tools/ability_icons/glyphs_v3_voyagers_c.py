"""Cordon, Albedo, Photon, Lodestar, Meridian, Cadence, Vela, Coupler and Hawser."""
import math

IVORY = "#e9e4d4"
GOLD = "#ddb45a"
NAVY = "#1f3350"
GLASS = "#9cc3e4"
AMBER = "#e8a92e"
CORAL = "#e2553d"
ROPE = "#d9a869"
WOOD = "#a8623a"


def line(d, color="ACC", width=8):
    """A stroke with its own ink outline."""
    return edge(d, INK, width + 7) + edge(d, color, width)


def ring(x, y, r, color, width=10):
    return line(f"M{x - r} {y}A{r} {r} 0 1 1 {x + r} {y}A{r} {r} 0 1 1 {x - r} {y}", color, width)


def oval(x, y, rx, ry, color, width):
    return line(f"M{x - rx} {y}A{rx} {ry} 0 1 1 {x + rx} {y}A{rx} {ry} 0 1 1 {x - rx} {y}", color, width)


def flip(body):
    return body + f'<g transform="translate(128 0) scale(-1 1)">{body}</g>'


def flare(d, color=WHITE):
    return f'<g filter="url(#g1)">{paint(d, color)}</g>'


def star(x, y, r, waist=0.24, points=4, spin=0):
    out = []
    for i in range(points * 2):
        a = math.radians(spin - 90 + i * 180 / points)
        k = r if i % 2 == 0 else r * waist
        out.append(f"{x + k * math.cos(a):.1f} {y + k * math.sin(a):.1f}")
    return "M" + "L".join(out) + "Z"


def hexagon(x, y, r):
    return star(x, y, r, 1, 3)


def rope(d, width=9):
    """Laid cable: tan with a dark twist."""
    return (edge(d, INK, width + 7) + edge(d, ROPE, width)
            + f'<path d="{d}" fill="none" stroke="#8a5a30" stroke-width="{width}" stroke-linecap="butt" stroke-dasharray="3 8"/>')


def link(x, y, deg, color, flat=False):
    """One chain link lying along deg; every other link is seen edge-on."""
    body = line("M52 64H76", color, 7) if flat else line("M54 54H74Q84 54 84 64Q84 74 74 74H54Q44 74 44 64Q44 54 54 54Z", color, 7)
    return turn(body, deg, x - 64, y - 64)


def hex_mirror(x, y, r):
    """Photon's gold-rimmed pane."""
    return (plate(hexagon(x, y, r), GOLD) + plate(hexagon(x, y, r * 0.76), IVORY, 3)
            + paint(f"M{x - r * .5:.0f} {y + r * .1:.0f}L{x + r * .22:.0f} {y - r * .6:.0f}L{x + r * .46:.0f} {y - r * .46:.0f}L{x - r * .5:.0f} {y + r * .38:.0f}Z", "ACC"))


# --- Cordon

# The officer's crested helmet.
SWORN = (
    plate("M28 58Q28 22 64 20Q100 22 100 58V84L84 106H44L28 84Z", STEEL)
    + paint("M34 56Q36 30 58 26V46H34ZM34 74H46V96L34 82Z", LIGHT)
    + plate("M55 10H73V46H55Z", "ACC") + edge("M60 15V41", WHITE, 3)
    + plate("M22 46H106V72H22Z", NAVY) + light("M34 59H94")
    + edge("M52 84V96M64 84V98M76 84V96", INK, 6)
)

# A claw on a cable, thrown to hold someone back.
DRAG = turn(
    line("M64 126V70", STEEL, 7)
    + flip(plate("M58 74L24 62Q8 34 38 6Q48 2 54 14L44 16Q32 34 40 48L62 54Z", STEEL) + edge("M24 52Q18 32 38 13", LIGHT, 4))
    + disc(64, 64, 17, "ACC") + disc(64, 64, 8, NAVY, 3) + edge("M53 60Q55 54 60 52", WHITE, 4), 45, -5, 5, 0.9)

# His riot shield, cast in hard light.
BARRIER = (
    plate("M26 8H102Q112 8 112 18V92L94 120H34L16 92V18Q16 8 26 8Z", "ACC") + paint("M27 14H100Q106 14 106 20V90L91 114H37L22 90V20Q22 14 27 14Z", "#0f5d63")
    + paint("M47 17L62 26V42L47 51L32 42V26Z M81 17L96 26V42L81 51L66 42V26Z M64 47L79 56V72L64 81L49 72V56Z M47 77L62 86V102L47 111L32 102V86Z M81 77L96 86V102L81 111L66 102V86Z", "ACC") + paint("M47 26L54 30V38L47 42L40 38V30Z M81 26L88 30V38L81 42L74 38V30Z M64 56L71 60V68L64 72L57 68V60Z M47 86L54 90V98L47 102L40 98V90Z M81 86L88 90V98L81 102L74 98V90Z", "#ffffff")
    + paint("M30 54L39 59V69L30 74L21 69V59Z M98 54L107 59V69L98 74L89 69V59Z", "ACC")
    + edge("M27 80V22Q27 19 31 19H52", "#ffffff", 5)
)

# One armored boot, planted.
FIRM = (
    f'<ellipse cx="58" cy="100" rx="48" ry="14" fill="none" stroke="{INK}" stroke-width="14"/>'
    '<ellipse cx="58" cy="100" rx="48" ry="14" fill="none" stroke="ACC" stroke-width="7"/>'
    + plate("M30 10H72V54L98 68Q106 74 104 86H24V58Z", STEEL)
    + paint("M36 16H48V56L34 66V80H29V60Z", LIGHT)
    + plate("M24 28L50 20L78 28V44L50 36L24 44Z", "ACC") + plate("M26 58L50 50L76 58V66L50 60L26 66Z", NAVY, 3)
    + plate("M18 80H106V96H18Z", NAVY) + light("M26 88H78")
)

# A gate tower with its lights on.
BASTION = (
    plate("M10 62H36V112H10Z", DARK) + plate("M92 62H118V112H92Z", DARK)
    + plate("M8 52H18V60H26V52H38V70H8ZM90 52H102V60H110V52H120V70H90Z", STEEL)
    + plate("M26 38V12H44V24H55V12H73V24H84V12H102V38L92 50V114H36V50Z", STEEL)
    + paint("M32 34V18H39V30H52L43 46V108H41V48Z", LIGHT)
    + plate("M46 112V84Q46 66 64 66Q82 66 82 84V112Z", NAVY)
    + flare("M53 112V86Q53 74 64 74Q75 74 75 86V112Z", "ACC")
    + plate("M44 42L64 52L84 42V50L64 61L44 50Z", GOLD, 3)
)

# --- Albedo

# His shield turns a bolt aside.
ALBEDO = (
    line("M118 18L74 54L118 68", "ACC", 8)
    + edge("M116 20L74 54L114 67", WHITE, 4)
    + plate("M10 28L44 12L78 28Q82 78 44 116Q6 78 10 28Z", GOLD)
    + plate("M19 34L44 22L69 34Q71 74 44 103Q17 74 19 34Z", GLASS, 3)
    + paint("M21 62L56 29L68 35L23 77ZM32 88L68 54V66L40 96Z", WHITE)
    + flare(star(76, 54, 20, 0.3))
)

# A lamp goes off in your face.
FLASH = (
    plate("M46 46L112 10L118 24V80L46 84Z", "#fff6cf")
    + paint("M52 50L108 18V26L52 58ZM52 76L112 70V76L52 80Z", "ACC")
    + plate("M10 50H26L42 38V92L26 80H10Z", GOLD) + edge("M16 56H28", WHITE, 4)
    + plate("M38 28H54V102H38Z", STEEL) + edge("M43 34V94", LIGHT, 4)
    + plate(star(62, 65, 38, 0.2), WHITE, 4)
)

# One of his floating plates sends the shot home.
MIRROR = (
    plate("M78 12H104L116 26V102L104 116H78L66 102V26Z", GOLD)
    + plate("M82 21H100L107 30V98L100 107H82L75 98V30Z", GLASS, 3)
    + paint("M77 58L105 32V46L77 72ZM77 86L105 60V68L77 94Z", WHITE)
    + line("M12 40H40Q56 40 56 60Q56 82 38 82H34", "ACC", 9)
    + plate("M38 62V102L8 82Z", "ACC") + paint("M33 72V80H17Z", WHITE)
    + flare(star(63, 58, 18, 0.3))
)

# The knight's sabaton comes down beside you.
STEPIN = (
    edge("M8 40H28M6 60H22M10 80H26", "ACC", 6)
    + turn(plate("M42 8H80L76 54L98 66L122 88V96H36V62Z", STEEL)
           + paint("M48 14H59L55 56L44 68V88H40V64Z", LIGHT)
           + plate("M38 10H84L82 26H38Z", GOLD)
           + edge("M74 58L64 78M90 66L80 84M104 78L98 90", INK, 5)
           + plate("M36 88H124L116 104H36Z", GOLD) + edge("M42 93H106", WHITE, 3), -10, -2, 4, 0.94)
)

# The dome is up and nothing outside it exists.
WHITEOUT = (
    edge("M64 8V14M28 18L33 25M100 18L95 25M10 48L18 51M118 48L110 51", WHITE, 6)
    + plate("M20 84Q18 26 64 26Q110 26 108 84Z", WHITE)
    + paint("M78 32Q104 42 103 80H84Q90 52 78 32Z", GLASS)
    + edge("M64 30V80M44 34Q34 54 36 80M84 34Q94 54 92 80M24 58H104", "#9fb2c4", 3)
    + paint("M27 74Q28 44 46 35Q35 54 34 74Z", "#ffffff")
    + plate("M10 80H118L110 100H18Z", GOLD) + light("M20 88H80")
)

# --- Photon

# A long brass spyglass, open all the way: the farther off, the better.
FOCAL_LENGTH = turn(
    plate("M6 52H34V76H6Z", NAVY) + paint("M10 56H31V62H10Z", "#4a6a94")
    + plate("M30 46H66V82H30Z", GOLD) + paint("M34 50H62V59H34Z", "#f4dc94")
    + plate("M62 38H100V90H62Z", GOLD) + paint("M66 43H96V54H66Z", "#f4dc94")
    + plate("M96 28H112V100H96Z", NAVY)
    + plate("M112 28Q128 64 112 100Q102 64 112 28Z", "ACC") + flare("M112 42Q118 58 113 70Q107 58 112 42Z"),
    -40, -2, 4, 0.9)

# The pane itself, hung in its yoke.
PANE = (
    line("M18 50Q14 92 64 102Q114 92 110 50", GOLD, 8)
    + plate("M52 98H76L64 118Z", GOLD)
    + hex_mirror(64, 54, 46)
    + disc(18, 50, 8, GOLD, 3) + disc(110, 50, 8, GOLD, 3)
)

# A lighthouse lens pulls every ray to one point.
FOCUS = (
    line("M10 28H50L104 64", "ACC", 7) + line("M10 100H50L104 64", "ACC", 7) + line("M10 64H104", "ACC", 7)
    + plate("M50 10Q78 64 50 118Q22 64 50 10Z", GOLD)
    + plate("M50 24Q68 64 50 104Q32 64 50 24Z", IVORY, 3) + paint("M49 34Q38 64 48 92Q44 64 49 34Z", "ACC")
    + plate(star(100, 64, 24, 0.3), WHITE, 4)
)

# A foot made of light steps out of the glass.
LIGHTSTEP = (
    hex_mirror(50, 50, 42)
    + '<g transform="translate(6 6)">'
    + plate("M50 26H80V68L104 80Q114 86 112 104H48V70Z", "ACC")
    + paint("M56 32H65V72L55 82V97H53V72Z", WHITE)
    + plate("M44 94H114V108H44Z", WHITE, 3) + edge("M50 44H78M50 58H78", INK, 4) + "</g>"
    + edge("M10 104H34M20 116H38", "ACC", 6)
)

# The lighthouse gun, wide open.
LASER = turn(
    paint("M58 44H112V84H58Z", INK) + paint("M58 48H112V80H58Z", "ACC") + paint("M58 57H112V71H58Z", "#ffffff")
    + plate("M112 24L118 46L138 38L128 60L148 66L128 74L136 96L117 84L108 104L103 82L88 64L102 47Z", "ACC") + plate("M113 46L118 57L130 64L118 71L112 84L107 71L98 64L107 57Z", "#ffffff", 3)
    + plate("M-12 44H50V84H-12Z", IVORY) + paint("M-8 48H46V56H-8Z", "#ffffff") + plate("M2 84H18L12 108H-4Z", NAVY)
    + "".join(plate(f"M{x} 38H{x + 9}V90H{x}Z", GOLD, 3) for x in (12, 27)) + plate("M44 32H60V96H44Z", NAVY), -38, 0, 0, 0.8)

# --- Lodestar

# The needle knows.
TRUENORTH = (
    plate("M56 6H72V22H56Z", GOLD)
    + disc(64, 66, 50, GOLD) + edge("M23 56A42 42 0 0 1 52 26", WHITE, 4) + disc(64, 66, 38, NAVY, 3)
    + "".join(turn(edge("M64 34V40", IVORY, 5), a, 0, 2) for a in (90, 180, 270))
    + plate("M64 22L78 66H50Z", "ACC") + paint("M63 32V62H54Z", WHITE)
    + plate("M64 102L78 66H50Z", STEEL) + disc(64, 66, 7, GOLD, 3)
)

# A star, and the line it leaves.
STARLINE = (
    plate("M14 114L58 50L78 70Z", "ACC") + paint("M23 102L60 57L67 64Z", WHITE)
    + plate(star(76, 50, 37, 0.32, 4, 12), "ACC")
    + plate(star(76, 50, 23, 0.36, 4, 12), WHITE, 3)
)

# Two links that will not come apart.
GUIDING = turn(
    line("M50 12H78Q88 12 88 22V54Q88 64 78 64H50Q40 64 40 54V22Q40 12 50 12Z", GOLD, 12)
    + edge("M40 48V22Q40 13 50 12", "#ffe9a8", 4)
    + line("M50 48H78Q88 48 88 58V104Q88 114 78 114H50Q40 114 40 104V58Q40 48 50 48Z", IVORY, 12)
    + line("M88 34V54Q88 64 78 64H66", GOLD, 12)
    + plate(star(64, 84, 20, 0.34), "ACC", 3), 45, 0, 0, 0.96)

# Her star on a ward.
POLARIS = (
    plate("M64 10L110 26Q114 84 64 118Q14 84 18 26Z", GOLD)
    + edge("M25 60Q24 44 25 32L60 19", "#ffe9a8", 4)
    + plate("M64 22L100 34Q102 78 64 105Q26 78 28 34Z", NAVY, 3)
    + plate(star(64, 60, 36, 0.28), "ACC") + paint("M64 28L56 52L32 60L64 60Z", WHITE)
)

# The star is planted; everyone runs to it.
NORTHSTAR = (
    f'<ellipse cx="64" cy="104" rx="46" ry="11" fill="none" stroke="{INK}" stroke-width="13"/>'
    '<ellipse cx="64" cy="104" rx="46" ry="11" fill="none" stroke="ACC" stroke-width="6"/>'
    + oval(64, 48, 34, 34, GOLD, 6)
    + plate(star(64, 48, 30, 0.4, 4, 45), GOLD)
    + plate("M64 4L74 38L108 48L74 58L64 108L54 58L20 48L54 38Z", "ACC")
    + paint("M64 16L57 41L32 48L64 48Z", WHITE) + paint("M64 48V94L57 56Z", WHITE)
)

# --- Meridian

# His map, with the way marked in red.
MAPPED = (
    plate("M12 30L46 18V98L12 110Z", IVORY) + plate("M46 18L82 30V110L46 98Z", "#bdb8aa") + plate("M82 30L116 18V98L82 110Z", IVORY)
    + edge("M18 54L42 46M18 78L42 70M52 46L78 54M52 70L78 78M88 54L110 46M88 78L110 70", "ACC", 3)
    + line("M22 62Q34 44 44 62Q50 92 66 88Q80 84 90 68", CORAL, 7)
    + plate("M96 62L82 42A16 16 0 1 1 110 42Z", CORAL) + dot(96, 34, 6, WHITE)
)

# Pencil down, road made.
ROUTE = (
    line("M28 100Q50 124 72 100Q90 82 114 100", "ACC", 9)
    + turn(plate("M50 6H78V22H50Z", CORAL) + plate("M50 20H78V34H50Z", STEEL)
           + plate("M50 32H78V88H50Z", GOLD) + paint("M55 36H62V86H55Z", "#ffe9a8") + paint("M70 36H75V86H70Z", "#a87a2c")
           + plate("M50 86H78L64 120Z", IVORY) + paint("M59 106H69L64 118Z", INK), 42, 10, -8, 0.98)
)

# His checkered flag marks the spot.
WAYPOINT = (
    '<ellipse cx="40" cy="106" rx="28" ry="9" fill="ACC" stroke="' + INK + '" stroke-width="4"/>'
    + line("M36 104V22", STEEL, 7)
    + plate("M40 22Q60 12 78 22Q96 32 116 22V70Q96 80 78 70Q60 60 40 70Z", IVORY)
    + paint("M42 24Q50 19 59 18V41Q50 42 42 46ZM78 23Q88 28 97 28V52Q88 51 78 47ZM59 41Q69 42 78 46V69Q69 64 59 63ZM97 52Q106 51 114 46V69Q106 73 97 74Z", NAVY)
    + disc(36, 18, 9, "ACC") + dot(33, 15, 3, WHITE)
)

# Three posts and two rails.
FENCE = (
    line("M8 56H120M8 86H120", "ACC", 9) + edge("M10 54H118M10 84H118", WHITE, 3)
    + "".join(plate(f"M{x - 13} 34L{x} 14L{x + 13} 34V112H{x - 13}Z", STEEL) + paint(f"M{x - 8} 36L{x - 1} 25V107H{x - 8}Z", LIGHT)
              + plate(f"M{x - 13} 66H{x + 13}V76H{x - 13}Z", GOLD, 3) for x in (26, 64, 102))
)

# The globe, with one line lit.
PRIME = (
    plate("M40 106H88L96 118H32Z", GOLD) + line("M64 4V12M64 100V110", GOLD, 7)
    + line("M64 8A48 48 0 0 1 64 104", GOLD, 7)
    + disc(60, 56, 41, "ACC")
    + paint("M26 40Q34 24 48 21L52 34L42 46L46 58L34 68L24 60ZM74 30L90 36L94 54L82 70L74 60L80 46ZM40 78L52 74L56 90L46 90Z", NAVY)
    + edge("M60 17Q46 56 60 95", INK, 14) + light("M60 18Q46 56 60 94")
)

# --- Cadence

# Her lyre, every string sounding.
HARMONY = (
    flip(line("M46 96Q12 76 28 38Q32 26 22 14", IVORY, 11))
    + light("M50 44V88M64 44V88M78 44V88")
    + plate("M26 32H102V44H26Z", GOLD) + edge("M32 36H92", "#ffe9a8", 3)
    + plate("M36 86H92L82 114H46Z", GOLD) + edge("M44 92H80", "#ffe9a8", 3)
    + disc(22, 14, 7, "ACC", 3) + disc(106, 14, 7, "ACC", 3)
)

# One signal: an ally, an enemy, the next ally.
CARRIER = (
    line("M28 92L54 32L104 54", "ACC", 11) + edge("M28 92L54 32L104 54", WHITE, 4)
    + disc(30, 88, 21, "ACC") + cross(30, 88, 13)
    + disc(56, 32, 19, CORAL) + edge("M49 25L63 39M63 25L49 39", WHITE, 6)
    + disc(100, 54, 19, "ACC") + cross(100, 54, 12)
)

# The arm swings faster.
UPTEMPO = (
    light("M100 22Q114 32 118 48M28 22Q14 32 10 48")
    + plate("M46 14H82L106 100H22Z", "ACC") + edge("M50 20L30 92", WHITE, 4)
    + plate("M52 26H76L90 84H38Z", NAVY, 3)
    + line("M62 82L88 18", IVORY, 6)
    + plate("M71 32L92 40L86 56L65 48Z", GOLD)
    + plate("M16 90H112V114H16Z", STEEL) + edge("M22 96H92", LIGHT, 4)
)

# Nothing you say gets through.
STATIC = (
    plate("M22 14H106Q116 14 116 24V78Q116 88 106 88H64L36 116V88H22Q12 88 12 78V24Q12 14 22 14Z", "ACC")
    + edge("M20 72V26Q20 21 26 21H94", WHITE, 4)
    + plate("M24 26H104V76H24Z", NAVY, 3)
    + light("M29 52L38 38L46 66L55 34L64 70L73 36L82 64L90 42L99 52")
)

# The mic is live for the whole crew.
CHANNEL = (
    light("M26 28Q12 48 26 70M102 28Q116 48 102 70")
    + line("M36 52V58Q36 86 64 86Q92 86 92 58V52M64 86V104", STEEL, 8)
    + plate("M40 100H88L94 116H34Z", STEEL) + edge("M44 105H80", LIGHT, 3)
    + plate("M44 34Q44 12 64 12Q84 12 84 34V54Q84 76 64 76Q44 76 44 54Z", "ACC")
    + edge("M48 30H80M47 42H81M48 54H80", INK, 4) + edge("M51 24Q54 18 62 17", WHITE, 4)
    + plate("M42 58H86V66H42Z", GOLD, 3)
)

# --- Vela

# Three gusts at her back.
TRADEWIND = (
    line("M14 46H70Q90 46 90 30Q90 16 77 16Q66 16 66 27", "ACC", 10)
    + line("M24 90H52Q68 90 68 102Q68 112 58 112Q50 112 50 105", "ACC", 10)
    + line("M10 68H94Q112 68 112 84Q112 98 99 98Q89 98 89 88", WHITE, 10)
)

# A slug that flies on its own sails.
SAILSHOT = turn(
    edge("M40 100V118M88 100V118", "ACC", 6)
    + flip(plate("M74 22Q104 50 108 96L74 84Z", "ACC") + paint("M80 38Q93 56 97 74L80 68Z", WHITE) + edge("M78 74L102 84", GOLD, 5))
    + plate("M64 -2Q77 20 77 44V104H51V44Q51 20 64 -2Z", STEEL)
    + paint("M62 11Q56 28 56 46V98H62Z", LIGHT)
    + plate("M51 86H77V98H51Z", GOLD), 45, -2, 4, 0.94)

# The sail drops from its yard and fills.
UNFURL = (
    line("M64 10V116", GOLD, 8)
    + plate("M20 26H108Q98 60 116 100Q90 86 64 96Q38 86 12 100Q30 60 20 26Z", "ACC")
    + paint("M27 30H50Q42 58 48 84Q34 82 23 88Q36 58 27 30Z", WHITE)
    + paint("M96 30H101Q92 60 107 90Q98 86 88 86Q98 60 96 30Z", "#5f96c4")
    + plate(star(66, 60, 21, 0.62, 8), GOLD, 3) + dot(66, 60, 8, "#fff0b0")
    + line("M10 24H118", GOLD, 9) + edge("M14 22H112", "#ffe9a8", 3)
)

# Hard round onto the new course.
TACK = (
    line("M10 108Q24 96 38 108T66 108T94 108T118 104", "ACC", 7)
    + turn(plate("M64 8V76H106Q100 34 64 8Z", "ACC") + paint("M70 22Q82 34 88 50H70Z", WHITE) + edge("M68 56H98", GOLD, 5)
           + plate("M52 20V76H20Q42 56 52 20Z", IVORY)
           + line("M58 8V80", GOLD, 6)
           + plate("M12 78H112L94 102H32Z", NAVY) + plate("M10 76H114L110 86H14Z", GOLD, 3), -9, 0, -2, 0.94)
)

# A square of sail, all of it drinking sunlight.
SOLARSAIL = (
    plate("M64 6L118 60L64 114L10 60Z", "ACC")
    + paint("M62 14V58H18Z", WHITE) + paint("M66 62H110L66 106Z", "#5f96c4")
    + line("M64 8V112M12 60H116", GOLD, 5)
    + plate(star(64, 60, 30, 0.62, 8), GOLD) + disc(64, 60, 13, "#fff0b0", 3)
)

# --- Coupler

# A railway crossing sign: clear the track.
RIGHT_OF_WAY = (
    plate("M57 60H71V118H57Z", STEEL) + paint("M60 64H64V114H60Z", LIGHT)
    + "".join(turn(plate("M8 40H120V60H8Z", IVORY) + paint("M13 44H115V48H13Z", WHITE)
                   + plate("M8 40H24V60H8ZM104 40H120V60H104Z", CORAL, 3), a, 0, 0, 0.96) for a in (-32, 32))
    + disc(38, 92, 13, NAVY) + disc(90, 92, 13, NAVY)
    + light("M31 92A7 7 0 1 0 45 92A7 7 0 1 0 31 92") + light("M83 92A7 7 0 1 0 97 92A7 7 0 1 0 83 92")
)

# The hook goes out on its chain.
HITCH = (
    link(27, 101, -45, "ACC") + link(42, 86, -45, STEEL, True) + link(54, 74, -45, "ACC")
    + turn(line("M64 82V44A22 22 0 1 0 20 44V54", STEEL, 15)
           + edge("M60 78V44A18 18 0 0 0 28 34", LIGHT, 4)
           + plate("M8 48H32L20 74Z", STEEL) + disc(64, 84, 11, AMBER) + dot(64, 84, 4, INK), 45, 16, -3, 0.88)
)

# A rail buffer, sprung and ready to take it.
BUFFER = (
    plate("M10 14H36V100H10Z", AMBER)
    + paint("M12 32L34 16V32L12 48ZM12 64L34 48V64L12 80ZM12 96L34 80V96L30 98H12Z", INK)
    + plate("M34 46H88V70H34Z", DARK)
    + edge("M46 36V80M60 36V80M74 36V80", INK, 15) + edge("M46 37V79M60 37V79M74 37V79", STEEL, 8)
    + plate("M86 12Q112 12 112 56Q112 100 86 100Z", "ACC") + edge("M93 20Q104 30 104 54", WHITE, 5)
)

# The bar between two cars.
DRAWBAR = turn(
    ring(64, 14, 17, STEEL, 13) + ring(64, 114, 17, STEEL, 13) + edge("M50 6Q56 -2 66 -2M50 106Q56 98 62 97", LIGHT, 4)
    + plate("M48 32H80V96H48Z", "ACC") + edge("M54 38V90", WHITE, 4)
    + plate("M46 50H82V78H46Z", AMBER) + paint("M48 66L62 52H72L48 76ZM64 76L80 60V70L74 76Z", INK), 45, 0, 0, 0.88)

# Number 41, headlight on, not slowing down.
TRAIN = turn(
    plate("M50 4H78V20H50Z", DARK) + edge("M46 6H82", STEEL, 6)
    + plate("M24 36Q24 16 46 14H82Q104 16 104 36V88H24Z", "#6f8038") + paint("M30 38Q31 22 48 20H60V26Q40 28 38 48V82H30Z", "ACC")
    + plate("M34 28H58V46H34ZM70 28H94V46H70Z", NAVY, 3) + light("M39 37H52M76 37H89")
    + plate("M20 72H108V90H20Z", AMBER) + paint("M26 88L40 74H50L36 88ZM52 88L66 74H76L62 88ZM78 88L92 74H102L88 88Z", INK)
    + plate("M16 90H112L92 116H36Z", STEEL) + edge("M42 94L48 112M64 94V112M86 94L80 112", INK, 5)
    + disc(64, 58, 16, STEEL) + flare("M53 58A11 11 0 1 1 75 58A11 11 0 1 1 53 58Z"), 0, 0, 3, 0.94)

# --- Hawser

# The iron at the end of the cable.
TIPWEIGHT = (
    rope("M12 114Q14 66 46 72Q60 74 66 66", 10)
    + ring(64, 66, 8, STEEL, 6)
    + turn(plate("M50 6H78L96 26V52L78 70H50L32 52V26Z", STEEL) + paint("M54 12H64V64H53L38 50V29Z", LIGHT)
           + plate("M32 30H96V48H32Z", "ACC") + edge("M38 35H66", WHITE, 4), 38, 13, 1, 0.88)
)

# The end of the lash breaks the air.
WHIPCRACK = (
    rope("M28 98Q6 38 44 36Q70 36 66 62Q64 82 82 78Q100 72 92 40", 9)
    + turn(plate("M52 78H76V120H52Z", WOOD) + plate("M48 72H80V84H48Z", "ACC", 3) + edge("M56 96H72M56 106H72", INK, 4), -20, -32, 2, 0.94)
    + plate(star(90, 32, 28, 0.42, 7), WHITE, 4) + flare(star(90, 32, 15, 0.42, 7), "ACC")
)

# A barbed hook with the line still on it.
SNAG = (
    rope("M34 26Q60 2 114 22", 9)
    + line("M34 34V68A25 25 0 0 0 84 68V52", STEEL, 14)
    + edge("M30 40V68Q30 80 38 88", LIGHT, 4)
    + plate("M84 26L104 60L88 56L72 68L74 46Z", "ACC") + paint("M84 36L78 48V58L85 52Z", WHITE)
    + ring(34, 24, 9, STEEL, 7)
)

# Two turns round the bollard hold anything.
BELAY = (
    plate("M18 98H88L94 114H12Z", STEEL) + edge("M22 103H72", LIGHT, 3)
    + plate("M36 34H74V102H36Z", STEEL) + paint("M41 38H50V98H41Z", LIGHT)
    + plate("M20 38Q20 12 55 12Q90 12 90 38Z", "ACC") + edge("M29 30Q34 20 52 19", WHITE, 5)
    + rope("M8 88Q12 70 34 66Q58 66 78 56", 12)
    + rope("M32 82Q56 88 78 74Q98 60 120 64", 12)
)

# The wheel goes all the way over.
HARDOVER = (
    "".join(turn(line("M64 64V24", WOOD, 7) + plate("M57 6H71V22H57Z", WOOD, 3), a, -6, 5, 0.9) for a in range(22, 380, 60))
    + ring(58, 69, 30, WOOD, 8) + edge("M31 60A28 28 0 0 1 50 41", "#e0a070", 4)
    + disc(58, 69, 11, "ACC") + dot(55, 66, 4, WHITE)
    + line("M14 38Q36 8 84 18", "ACC", 8) + plate("M80 6L112 24L77 36Z", "ACC") + paint("M85 13L99 22L84 23Z", WHITE)
)

V3 = {
    "cordon_passive": SWORN, "cordon_q": DRAG, "cordon_w": BARRIER, "cordon_e": FIRM, "cordon_r": BASTION,
    "albedo_passive": ALBEDO, "albedo_q": FLASH, "albedo_w": MIRROR, "albedo_e": STEPIN, "albedo_r": WHITEOUT,
    "photon_passive": FOCAL_LENGTH, "photon_q": PANE, "photon_w": FOCUS, "photon_e": LIGHTSTEP, "photon_r": LASER,
    "lodestar_passive": TRUENORTH, "lodestar_q": STARLINE, "lodestar_w": GUIDING, "lodestar_e": POLARIS, "lodestar_r": NORTHSTAR,
    "meridian_passive": MAPPED, "meridian_q": ROUTE, "meridian_w": WAYPOINT, "meridian_e": FENCE, "meridian_r": PRIME,
    "cadence_passive": HARMONY, "cadence_q": CARRIER, "cadence_w": UPTEMPO, "cadence_e": STATIC, "cadence_r": CHANNEL,
    "vela_passive": TRADEWIND, "vela_q": SAILSHOT, "vela_w": UNFURL, "vela_e": TACK, "vela_r": SOLARSAIL,
    "coupler_passive": RIGHT_OF_WAY, "coupler_q": HITCH, "coupler_w": BUFFER, "coupler_e": DRAWBAR, "coupler_r": TRAIN,
    "hawser_passive": TIPWEIGHT, "hawser_q": WHIPCRACK, "hawser_w": SNAG, "hawser_e": BELAY, "hawser_r": HARDOVER,
}

# Shift and size for drawings that would touch the frame line.
FIT = {
    "cordon_e": (4, 0, 1), "albedo_passive": (-2, 0, 0.99), "albedo_w": (3, 0, 1), "albedo_e": (3, 0, 0.94),
    "albedo_r": (1, 3, 0.96), "photon_w": (4, 0, 1), "photon_e": (1, 0, 0.97),
    "lodestar_passive": (0, 2, 1), "meridian_q": (0, 2, 1), "meridian_e": (0, 0, 0.89),
    "meridian_r": (0, 3, 0.94), "cadence_passive": (0, 2, 1), "cadence_w": (1, 0, 0.96), "vela_passive": (3, 0, 0.97),
    "vela_q": (3, -4, 1), "vela_w": (1, 1, 0.94), "vela_e": (1, 0, 0.94), "vela_r": (0, 4, 1),
    "coupler_q": (2, -2, 0.96), "hawser_passive": (2, 0, 0.98), "hawser_w": (0, 2, 1), "hawser_e": (1, 0, 0.88),
    "hawser_r": (3, 0, 1),
}
for _key, (_dx, _dy, _size) in FIT.items():
    V3[_key] = turn(V3[_key], 0, _dx, _dy, _size)
