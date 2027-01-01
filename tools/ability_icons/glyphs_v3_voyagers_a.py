"""Home (Capcom, Summit, Bivouac, Q.U.I.N.N.), Fire (Flashpoint, Perihelion, Cinder, Drogue, Crucible) and Magnetar."""

CREAM = "#ece5d2"
RED = "#d9503c"
AMBER = "#ff9b2e"
HOT = "#ffd76a"
TAN = "#c9a877"
SHADE = "#7d6a4c"
NIGHT = "#1a2434"
ICE = "#7fd4ff"
VIOLET = "#a48cf0"
ROCK = "#7c8496"


def line(d, color="ACC", width=8):
    """A stroke with its own ink outline."""
    return edge(d, INK, width + 7) + edge(d, color, width)


def oval(x, y, rx, ry, color, ring=0):
    """A flat ellipse, or a ring of the given width."""
    if ring:
        shape = f'<ellipse cx="{x}" cy="{y}" rx="{rx}" ry="{ry}" fill="none" stroke='
        return f'{shape}"{INK}" stroke-width="{ring + 7}"/>{shape}"{color}" stroke-width="{ring}"/>'
    return f'<ellipse cx="{x}" cy="{y}" rx="{rx}" ry="{ry}" fill="{color}" stroke="{INK}" stroke-width="4"/>'


def flame(x, y, s=1, color=AMBER, core=HOT):
    """A flame standing on (x, y)."""
    return (f'<g transform="translate({x} {y}) scale({s})">'
            + plate("M0 0Q-26 -4 -24 -28Q-23 -42 -12 -50Q-12 -38 -5 -36Q-8 -58 6 -72Q8 -52 18 -42Q28 -30 23 -14Q17 0 0 0Z", color, 4 / s)
            + paint("M0 -5Q-14 -8 -12 -22Q-11 -29 -6 -33Q-3 -26 3 -26Q2 -36 6 -43Q16 -30 13 -16Q10 -6 0 -5Z", core) + "</g>")


def rays(x, y, r1, r2, n, color="ACC", width=6, start=0):
    """Short strokes standing around a point."""
    return "".join(f'<g transform="rotate({start + 360 / n * i} {x} {y})">{edge(f"M{x} {y - r1}V{y - r2}", color, width)}</g>' for i in range(n))


def crate(x, y, s, mark=""):
    """Capcom's supply crate, 60 units wide, around (x, y)."""
    return (f'<g transform="translate({x} {y}) scale({s})">' + plate("M-30 -26H30V28H-30Z", "ACC", 4 / s) + paint("M-25 -21H25V-13H-25Z", WHITE)
            + edge("M-20 -24V26M20 -24V26", INK, 3 / s) + mark + "</g>")


# --- Capcom

MANIFEST = (
    plate("M24 18H104V116H24Z", "ACC") + plate("M32 28H96V108H32Z", CREAM, 3) + plate("M46 8H82V28H46Z", STEEL)
    + cross(47, 46, 10, "#4fae5c") + plate("M38 62L47 59L56 62V70Q55 77 47 81Q39 77 38 70Z", "#4a8fd8", 3)
    + edge("M40 90L47 96L40 102M50 90L57 96L50 102", RED, 5) + edge("M66 46H88M66 70H88M66 96H76", DARK, 6)
)

DROP_CRATE = (
    edge("M22 42L42 72M106 42L86 72M64 40V66", INK, 8) + edge("M22 42L42 72M106 42L86 72M64 40V66", LIGHT, 3)
    + plate("M12 46Q14 10 64 10Q114 10 116 46Q102 36 90 46Q77 36 64 46Q51 36 38 46Q26 36 12 46Z", CREAM)
    + paint("M46 14Q30 24 38 42Q51 32 64 42Q77 32 90 42Q98 24 82 14Q90 30 77 34Q70 20 64 12Q58 20 51 34Q38 30 46 14Z", RED)
    + crate(64, 90, 0.92, cross(0, 4, 13))
)

COMMS = (
    line("M88 40Q100 58 88 76M102 28Q122 58 104 86", "ACC", 7)
    + plate("M34 74L46 108H62L54 74Z", DARK)
    + plate("M28 42H46L82 18V98L46 74H28Q16 74 16 58Q16 42 28 42Z", CREAM) + paint("M46 46L78 26V42L46 54Z", WHITE)
    + plate("M46 42V74H28Q16 74 16 58Q16 42 28 42Z", RED) + plate("M76 14H86V102H76Z", STEEL)
)

BEACON = (
    oval(64, 100, 50, 15, "ACC", 6)
    + plate("M44 66H84L96 100H32Z", STEEL) + paint("M48 70H58L50 96H38Z", LIGHT) + plate("M36 86H92V100H36Z", DARK, 3)
    + plate("M34 54Q34 20 64 20Q94 20 94 54Z", RED) + paint("M42 50Q42 30 58 26Q52 36 52 50Z", "#ff9a84")
    + plate("M28 52H100V68H28Z", CREAM)
    + edge("M64 4V13M24 16L33 25M104 16L95 25M8 44H20M108 44H120", "ACC", 7)
)

RESUPPLY = (
    edge("M40 8V20M64 4V16M88 8V20", "ACC", 6)
    + crate(64, 44, 0.76, heart(0, 6, 0.36, RED))
    + crate(37, 91, 0.8, plate("M-13 -9L0 -13L13 -9V6Q11 16 0 21Q-11 16 -13 6Z", "#4a8fd8", 4))
    + crate(91, 91, 0.8, edge("M-10 -6L-1 4L-10 14M2 -6L11 4L2 14", INK, 11) + edge("M-10 -6L-1 4L-10 14M2 -6L11 4L2 14", WHITE, 5))
)

# --- Summit

SECOND_WIND = (
    line("M84 12V34", STEEL, 5) + plate("M86 8H114L104 18L114 28H86Z", "ACC", 3)
    + plate("M34 30Q34 22 44 22H84Q94 22 94 30V44H34Z", RED) + plate("M28 40H100V100Q100 110 90 110H38Q28 110 28 100Z", CREAM)
    + paint("M33 45H46V104H40Q33 104 33 98Z", WHITE) + plate("M40 66H88V96H40Z", RED) + edge("M44 40V64M84 40V64", DARK, 7)
    + edge("M8 62Q18 54 26 62M6 80Q16 72 26 80M8 98Q18 90 26 98", "ACC", 6)
)

ROCKFALL = (
    edge("M30 8V24M58 4V14M98 8V22", "ACC", 6)
    + plate("M66 22L92 26L106 46L94 68L68 66L56 44Z", ROCK) + paint("M69 27L90 31L98 43L72 48L62 43Z", LIGHT)
    + plate("M22 34L46 30L58 50L46 72L22 68L12 50Z", ROCK) + paint("M25 39L44 35L50 46L28 53L18 50Z", LIGHT)
    + plate("M48 72L72 68L88 84L78 106L50 108L36 92Z", ROCK) + paint("M50 77L70 73L78 82L54 90L43 90Z", LIGHT)
    + line("M12 114H60M88 114H116", "ACC", 5)
)

AXE = (
    turn(plate("M57 34H71V120H57Z", TAN) + edge("M61 40V114", CREAM, 3) + plate("M55 96H73V110H55Z", RED, 3)
         + plate("M58 12H76Q104 14 118 44Q98 34 76 36H58L22 30L16 20L58 14Z", STEEL) + paint("M60 17H75Q94 18 106 32Q92 27 76 27H60L30 25Z", LIGHT)
         + plate("M53 10H76V40H53Z", "ACC", 3), 24, -4, 2, 0.94)
    + edge("M100 60L114 66M94 74L104 84", "ACC", 6)
)

BOUND = (
    line("M12 104Q10 52 38 32", "ACC", 7)
    + turn(plate("M42 10H82V52L108 66Q118 72 117 88H40Q36 60 42 10Z", RED) + paint("M47 15H56Q50 50 51 83H45Q42 52 47 15Z", "#ff9a84")
           + plate("M36 30H88V44H36Z", CREAM, 3) + plate("M34 84H120V96L112 112L104 97L96 112L88 97L78 112L70 97L60 112L52 97L42 112L34 97Z", STEEL), -14, 6, -4, 0.86)
)

PEAK = (
    plate("M8 112L46 40L60 60L78 24L120 112Z", ROCK) + paint("M14 108L46 48L54 62L36 108Z", LIGHT)
    + plate("M78 24L95 60L84 54L76 66L68 52L62 57Z", WHITE, 3) + plate("M46 40L56 56L48 66L38 56Z", WHITE, 3)
    + line("M78 26V6", STEEL, 4) + plate("M80 4L104 11L80 20Z", RED, 3)
    + line("M12 40Q20 12 44 14", "ACC", 7) + plate("M38 2L58 16L38 28Z", "ACC", 3)
)

# --- Bivouac

PRESSURE = (
    plate("M50 98H78V120H50Z", STEEL) + plate("M36 106H92V120H36Z", DARK)
    + disc(64, 56, 50, STEEL) + disc(64, 56, 39, CREAM, 3)
    + edge("M36 66A29 29 0 0 1 42 36", RED, 9) + edge("M48 31A29 29 0 0 1 92 66", "ACC", 9)
    + edge("M64 58L84 40", INK, 11) + edge("M64 58L84 40", RED, 5) + disc(64, 58, 8, DARK, 2)
    + paint("M46 76H82V84H46Z", SHADE)
)

BURST_SEAL = (
    plate("M58 52L88 14L92 36L118 30L104 50L122 62L102 70L112 92L90 84L80 104L74 82Z", "ACC") + paint("M66 54L85 28L88 43L105 40L95 52L106 61L92 65L97 78L84 72L79 84L76 72Z", WHITE)
    + turn(plate("M10 38H66V90H10Z", STEEL) + paint("M15 43H61V52H15Z", LIGHT) + plate("M58 32H74V96H58Z", RED) + plate("M18 58H50V72H18Z", CREAM, 3), 0, -4, 2)
)

PATCH = (
    plate("M18 26Q42 16 64 22Q88 16 110 26Q118 64 110 102Q86 112 64 106Q42 112 18 102Q10 64 18 26Z", TAN)
    + edge("M24 46Q64 38 104 46M22 82Q64 90 106 82", SHADE, 4)
    + "".join(turn(plate("M8 52H120V76H8Z", CREAM) + paint("M12 56H116V61H12Z", WHITE) + dot(24, 65, 3, SHADE) + dot(104, 65, 3, SHADE), a, 0, 0, 0.86) for a in (-40, 40))
    + disc(64, 64, 13, "ACC", 3)
)

BOUNCE = (
    line("M10 98Q18 42 40 34", "ACC", 7) + oval(76, 108, 34, 7, NIGHT)
    + disc(76, 56, 41, CREAM) + paint("M44 46Q52 24 74 20Q64 40 66 58Q52 58 44 46Z", WHITE)
    + edge("M76 16Q58 56 76 96M76 16Q96 56 76 96M36 52Q76 70 116 52", SHADE, 4)
    + plate("M66 46H86V66H66Z", RED, 3) + edge("M34 100L24 92M118 100L124 92", "ACC", 5)
)

INFLATE = (
    plate("M10 104Q8 22 64 18Q120 22 118 104Z", CREAM) + paint("M17 98Q18 40 50 26Q34 54 34 98Z", WHITE)
    + edge("M64 20V52M42 26Q28 58 30 102M86 26Q100 58 98 102", SHADE, 4)
    + plate("M44 104V78Q44 56 64 56Q84 56 84 78V104Z", NIGHT) + paint("M52 104V80Q52 64 64 64Q76 64 76 80V104Z", "ACC")
    + plate("M8 98H120V112H8Z", RED) + plate("M56 8H72V24H56Z", "ACC", 3)
)

# --- Q.U.I.N.N.

TREADS = (
    plate("M22 26H88L108 50V60H14V38Z", "ACC") + paint("M26 31H85L92 40H20Z", WHITE) + paint("M52 44H62L54 58H44ZM72 44H82L74 58H64Z", NIGHT)
    + "".join(plate(f"M{x} 102H{x + 12}V116H{x}Z", STEEL, 3) for x in (22, 46, 70, 94))
    + plate("M22 54H106Q124 58 122 76Q118 104 98 106H30Q10 104 6 76Q4 58 22 54Z", DARK)
    + plate("M26 63H102Q112 66 111 76Q108 95 94 96H34Q20 95 17 76Q16 66 26 63Z", NIGHT, 3)
    + "".join(disc(x, 79, 14, STEEL, 3) + dot(x, 79, 5, INK) for x in (34, 64, 94))
)

DOZER = (
    edge("M6 44H22M4 62H18M6 80H22", "ACC", 6)
    + plate("M20 52H72V66H20ZM20 78H72V92H20Z", STEEL)
    + plate("M66 18Q92 20 108 26Q88 62 114 106Q92 112 66 110Q50 64 66 18Z", "ACC")
    + "".join(paint(d, NIGHT) for d in ("M61 34L98 24L103 27L98 38L59 48Z", "M58 62L95 50L96 66L58 78Z", "M60 92L98 80L104 94L64 107Z"))
    + edge("M66 18Q50 64 66 110", WHITE, 4)
)

DUST = (
    plate("M18 86Q2 78 10 60Q16 48 30 50Q30 26 54 22Q76 18 84 36Q104 32 112 50Q116 62 108 70Q120 80 110 94Q100 104 84 98Q68 110 52 100Q30 106 18 86Z", TAN)
    + paint("M16 66Q20 54 35 57Q34 34 56 28Q72 26 78 38Q62 34 56 46Q50 60 36 62Q22 64 20 78Q14 74 16 66Z", CREAM)
    + edge("M56 76Q58 60 74 62Q86 64 86 76M28 86Q36 76 48 82", SHADE, 5) + line("M20 114H50M66 114H88", "ACC", 5)
)

WINCH = (
    line("M6 20L58 44", STEEL, 6) + plate("M50 30L74 40L68 58L44 48Z", "ACC")
    + edge("M60 50Q74 56 88 60Q110 70 100 92Q88 110 66 102Q52 96 50 80", INK, 21) + edge("M60 50Q74 56 88 60Q110 70 100 92Q88 110 66 102Q52 96 50 80", STEEL, 13)
    + edge("M66 50Q80 56 90 62", LIGHT, 4) + plate("M36 88L48 64L64 84Z", STEEL)
)

DRILL = (
    plate("M10 92H118L108 114H20Z", "#6d5a41") + line("M14 92H40M88 92H114", "ACC", 5)
    + plate("M26 12H102V28H26Z", "ACC") + plate("M50 26H78V44H50Z", STEEL)
    + plate("M48 42H80L64 112Z", STEEL) + "".join(plate(d, LIGHT, 3) for d in ("M42 48L86 56L84 66L44 58Z", "M47 66L80 73L78 82L50 76Z", "M54 84L75 89L72 97L57 93Z"))
    + plate("M20 6H34V34H20ZM94 6H108V34H94Z", DARK, 3)
)

# --- Flashpoint

RESIDUAL = (
    plate("M18 30L64 14L110 30V96L64 114L18 96Z", DARK) + paint("M23 34L62 20V108L23 93Z", "#56657a")
    + paint("M40 54L64 34L90 54L84 84L62 96L42 82Z", "#8a3a1c") + flame(64, 98, 1.02)
    + edge("M30 22L36 32M98 22L92 32", INK, 4)
)

VENT = (
    flame(64, 82, 1.0) + flame(34, 86, 0.6) + flame(92, 86, 0.6)
    + plate("M12 78H116L106 112H22Z", STEEL) + paint("M20 82H108L106 88H21Z", LIGHT)
    + "".join(plate(f"M{x} 92H{x + 12}L{x + 11} 106H{x + 1}Z", AMBER, 3) for x in (32, 50, 68, 84))
)

PLASMA = (
    plate("M4 30L58 28Q100 26 112 58Q112 98 74 100L30 96L46 82L8 78L36 64L4 54L32 46Z", AMBER)
    + paint("M30 36L62 36Q92 36 100 56L52 60L40 46Z", HOT)
    + disc(78, 64, 25, HOT) + dot(78, 64, 15, WHITE) + edge("M72 58A10 10 0 0 1 82 54", AMBER, 3)
)

HEAT_SHIELD = (
    plate("M64 8L112 26V66Q106 100 64 120Q22 100 16 66V26Z", CREAM)
    + paint("M22 30L64 14V113Q28 96 22 66Z", WHITE)
    + edge("M18 46H110M20 72H108M40 18V46M64 10V46M88 18V46M30 46V72M52 46V72M76 46V72M98 46V72M42 72V104M64 72V116M86 72V104", SHADE, 4)
    + plate("M52 46H76V72H52Z", AMBER, 3) + paint("M56 50H72V58H56Z", HOT)
)

MELTDOWN = (
    rays(64, 58, 48, 60, 8, "ACC", 6, 22.5)
    + plate("M36 10H92V26H36Z", STEEL) + plate("M32 24H96V88H32Z", DARK)
    + plate("M42 30H86V84H42Z", AMBER, 3) + paint("M50 34H64L58 52L70 56L54 80L58 62L46 58Z", WHITE)
    + plate("M20 88H108L100 98Q110 104 100 112Q88 118 78 110Q66 120 54 111Q40 120 28 112Q20 104 30 98Z", AMBER) + paint("M32 92H96L92 97H36Z", HOT)
)

# --- Perihelion

SUN_GRAZE = (
    rays(48, 72, 46, 58, 12, "ACC", 7)
    + disc(48, 72, 36, AMBER) + paint("M20 64Q26 44 48 42Q36 54 34 74Z", HOT)
    + line("M112 104Q120 40 72 14", CREAM, 5) + disc(94, 34, 17, STEEL) + dot(88, 28, 5, WHITE)
)

SWING_IN = (
    line("M12 44Q30 8 74 14", "ACC", 8) + line("M8 66Q14 50 22 42", HOT, 5)
    + turn(plate("M10 46H46V94H10Z", DARK) + plate("M18 40H34V100H18Z", "ACC", 3)
           + plate("M42 36H88Q112 36 112 62V76Q112 104 84 104H56L42 92Z", CREAM) + paint("M47 41H86Q100 42 106 54H47Z", WHITE)
           + edge("M80 56H110M80 72H111M78 88H106", INK, 4) + plate("M50 62H76Q86 62 86 73Q86 84 76 84H50Z", AMBER, 3), -14, 4, 6, 0.9)
)

HEAT_FLARE = (
    "".join(turn(flame(64, 40, 0.5), a) for a in range(0, 360, 45))
    + disc(64, 64, 27, HOT) + disc(64, 64, 17, WHITE, 3) + dot(64, 64, 9, AMBER)
)

APHELION = (
    '<g transform="rotate(-32 60 66)">' + oval(60, 66, 52, 28, "ACC", 7) + "</g>"
    + disc(38, 82, 18, AMBER) + dot(33, 77, 6, HOT)
    + plate("M78 10L118 14L112 54L99 42L82 60L68 46L88 28Z", CREAM) + paint("M88 19L111 21L108 33L100 28L80 48L75 45L96 27Z", WHITE)
)

ORBIT_LOCK = (
    '<g transform="rotate(-14 64 74)">' + oval(64, 74, 56, 18, HOT, 6) + "</g>"
    + edge("M42 56V38Q42 16 64 16Q86 16 86 38V56", INK, 20) + edge("M42 56V38Q42 16 64 16Q86 16 86 38V56", STEEL, 12)
    + plate("M28 52H100V108H28Z", "ACC") + paint("M33 57H95V66H33Z", HOT) + disc(64, 78, 9, INK, 2) + plate("M60 80H68L71 98H57Z", INK, 2)
    + line("M10 90Q36 102 72 94", HOT, 6)
)

# --- Cinder

AFTERBURN = (
    flame(20, 112, 0.8) + flame(42, 112, 1.12)
    + turn(plate("M50 12H88V50L112 64Q121 70 119 84H46Z", "#8b4527") + paint("M55 17H64V79H52Z", "#d98154") + plate("M44 82H121V96H44Z", DARK) + plate("M46 24H92V38H46Z", CREAM, 3), -12, 4, 2, 0.92)
)

EMBER_SLASH = (
    plate("M10 62Q22 12 78 10Q112 12 120 40Q92 26 66 38Q36 50 30 88Z", AMBER) + paint("M20 60Q32 22 76 18Q96 18 106 27Q82 22 58 32Q34 42 27 72Z", HOT)
    + turn(plate("M56 14L70 4L80 26V86H54Z", "ACC") + paint("M60 18L69 11V82H58Z", WHITE) + plate("M44 84H88V100H44Z", DARK) + plate("M56 100H76V122H56Z", "#8b4527"), 48, 10, 12, 0.88)
)

FLASHOVER = (
    flame(30, 98, 0.95, "#e2571f", AMBER) + flame(98, 98, 0.95, "#e2571f", AMBER) + flame(64, 100, 1.26)
    + line("M10 106H118", HOT, 6)
)

REENTRY = (
    edge("M14 14L36 36M36 6L52 26M6 40L24 52", "ACC", 6)
    + turn(plate("M14 78Q20 116 64 118Q108 116 114 78Z", AMBER) + paint("M26 86Q34 108 64 110Q94 108 102 86Z", HOT)
           + plate("M46 18H82L104 82H24Z", STEEL) + paint("M50 23H60L48 77H31Z", LIGHT) + plate("M18 76H110V90H18Z", DARK)
           + disc(66, 50, 11, NIGHT, 3) + dot(63, 47, 4, ICE), -45, 2, 2, 0.88)
)

BURNOUT = (
    plate("M116 60Q96 10 52 22Q26 26 4 10Q12 34 26 44Q10 46 2 40Q8 66 26 72Q14 80 6 78Q18 104 50 104Q92 108 116 60Z", AMBER)
    + paint("M96 40Q72 26 50 34Q34 36 20 26Q28 42 44 50Q32 56 18 54Q28 70 42 72Q34 82 24 86Q42 98 66 94Z", HOT)
    + plate("M62 34Q88 18 108 36Q122 50 116 74L104 92H76L56 70Q52 48 62 34Z", "#8b4527") + paint("M66 40Q84 27 100 36Q80 40 72 62L62 64Q59 50 66 40Z", "#d98154")
    + plate("M76 54L118 58L112 74L82 70Z", INK, 3) + edge("M86 61L108 65", WHITE, 6)
)

# --- Drogue

HIGH_ORBIT = (
    plate("M8 116Q26 78 64 78Q102 78 120 116Z", "#31517e") + edge("M22 100Q38 84 64 84Q90 84 106 100", ICE, 5)
    + line("M12 60Q30 32 40 34M116 60Q98 32 88 34", "ACC", 6)
    + plate("M64 4Q88 20 88 52V68H40V52Q40 20 64 4Z", STEEL) + paint("M61 12Q45 26 45 52V63H56V26Z", LIGHT)
    + disc(66, 38, 10, NIGHT, 3) + dot(63, 35, 4, ICE) + plate("M36 62H92V74H36Z", AMBER)
)

SPIKE = (
    edge("M22 18V40M106 18V40", "ACC", 6)
    + plate("M44 8H84V26H44Z", DARK) + plate("M36 22H92V40H36Z", AMBER) + plate("M46 38H82V66L64 108L46 66Z", STEEL) + paint("M51 42H61V94L51 65Z", LIGHT)
    + plate("M8 96L42 88L54 100L64 116L74 100L86 90L78 118H16Z", ROCK, 3) + edge("M36 76L24 66M92 76L104 66", "ACC", 6)
)

BLACKOUT = (
    disc(62, 62, 50, STEEL) + disc(62, 62, 39, "#12301f", 3)
    + edge("M62 26V98M26 62H98", "#2f7a4c", 3) + edge("M42 62A20 20 0 1 1 82 62A20 20 0 1 1 42 62", "#2f7a4c", 3) + paint("M62 62L62 25A37 37 0 0 1 94 44Z", "#54c07c")
    + edge("M20 104L104 20", INK, 21) + edge("M20 104L104 20", RED, 12)
)

RIPCORD = (
    line("M8 14Q40 10 44 34Q46 48 60 54", CREAM, 7)
    + turn(edge("M36 60H92Q104 60 104 74V88Q104 104 88 104H40Q24 104 24 88V74Q24 60 36 60Z", INK, 21) + edge("M36 60H92Q104 60 104 74V88Q104 104 88 104H40Q24 104 24 88V74Q24 60 36 60Z", RED, 13)
           + edge("M36 58H90", "#ff9a84", 4) + plate("M52 44H76V68H52Z", STEEL), -24, 2, 0, 0.98)
    + edge("M92 14L104 6M100 32L118 30", "ACC", 6)
)

DROP = (
    oval(64, 104, 48, 13, RED, 7) + edge("M28 10V34M100 10V34M14 30V48M114 30V48", "ACC", 6)
    + plate("M44 12H84V20L94 62Q88 98 64 104Q40 98 34 62L44 20Z", STEEL) + paint("M49 18H60V96Q44 88 40 62Z", LIGHT)
    + disc(66, 46, 11, NIGHT, 3) + dot(63, 43, 4, ICE) + plate("M34 62H94Q90 98 64 106Q38 98 34 62Z", AMBER) + paint("M44 68H84Q80 78 64 80Q48 78 44 68Z", HOT)
)

# --- Crucible

HEAT_SINK = (
    edge("M34 8Q26 18 34 28M64 4Q56 16 64 28M94 8Q86 18 94 28", AMBER, 6)
    + "".join(plate(f"M{x} 36H{x + 14}V88H{x}Z", STEEL) + paint(f"M{x + 3} 40H{x + 6}V84H{x + 3}Z", LIGHT) for x in (14, 36, 57, 78, 100))
    + plate("M8 82H120V112H8Z", "#8b4527") + plate("M18 90H110V104H18Z", AMBER, 3) + paint("M22 93H90V97H22Z", HOT)
)

LADLE = (
    # A strip of poured metal across the tile, the ladle over it, and the dash
    # that runs into it.
    plate("M4 88L112 62L124 84L16 112Z", "#8b4527") + paint("M12 90L108 67L115 81L20 104Z", AMBER) + paint("M24 92L100 74L102 78L28 97Z", HOT)
    + line("M122 8L92 24", DARK, 10)
    + plate("M44 14L98 22Q102 50 78 58Q52 60 44 38Z", "#8b4527") + paint("M50 22Q50 40 60 48Q56 34 58 23Z", "#d98154")
    + oval(71, 19, 27, 8, AMBER) + oval(71, 19, 18, 4, HOT)
    + plate("M44 16Q32 24 34 46L40 88H52L48 48Q46 34 54 24Z", AMBER) + paint("M44 26Q39 32 41 48L45 84L47 48Q44 36 49 28Z", HOT)
    + dot(24, 72, 5, AMBER) + dot(66, 74, 4, HOT)
)

FORGE_WARD = (
    plate("M10 76H118L104 92H84V104H98V116H34V104H48V92H34Q14 90 10 76Z", DARK) + edge("M20 81H108", STEEL, 4)
    + plate("M64 4L102 16V44Q98 68 64 80Q30 68 26 44V16Z", AMBER) + paint("M32 21L64 11V72Q36 62 32 44Z", HOT)
    + plate("M64 24L82 30V44Q80 55 64 61Q48 55 46 44V30Z", WHITE, 3)
)

QUENCH = (
    line("M34 10Q26 22 36 32M92 12Q84 22 92 34", CREAM, 5)
    + plate("M8 74Q20 64 34 74Q48 64 64 74Q80 64 94 74Q108 64 120 74V98Q120 114 104 114H24Q8 114 8 98Z", "#3f9fd8") + paint("M14 80Q22 72 34 81Q48 72 64 81Q80 72 94 81Q106 72 114 80V86Q104 80 94 88Q80 80 64 88Q48 80 34 88Q22 80 14 86Z", ICE)
    + plate("M52 4H76V66L64 88L52 66Z", AMBER) + paint("M56 8H63V76L56 64Z", WHITE) + plate("M44 2H84V18H44Z", DARK)
    + dot(28, 56, 5, ICE) + dot(100, 54, 5, ICE)
)

CRUCIBLE = (
    oval(64, 98, 54, 16, VIOLET, 7)
    + plate("M20 36H108L94 100Q64 110 34 100Z", "#8b4527") + paint("M27 46H40L48 100L38 98Z", "#d98154")
    + plate("M12 26H116V44H12Z", STEEL) + oval(64, 28, 46, 13, AMBER) + oval(60, 27, 28, 6, HOT)
    + plate("M84 38H98V66Q91 78 84 66Z", AMBER, 3) + plate("M50 38H60V54Q55 62 50 54Z", AMBER, 3)
    + line("M12 104Q34 118 66 114", VIOLET, 6)
)

# --- Magnetar

def star(x, y, r, color=HOT):
    k = r * 0.24
    return plate(f"M{x} {y - r}L{x + k} {y - k}L{x + r} {y}L{x + k} {y + k}L{x} {y + r}L{x - k} {y + k}L{x - r} {y}L{x - k} {y - k}Z", color, 3.5)


FLUX = (
    disc(62, 62, 46, NIGHT) + edge("M28 62A34 34 0 1 1 96 62A34 34 0 1 1 28 62", STEEL, 4)
    + "".join(disc(62 + dx, 62 + dy, 15, "ACC") + dot(62 + dx - 4, 62 + dy - 4, 5, WHITE) for dx, dy in ((0, -36), (36, 0), (0, 36), (-36, 0)))
    + star(62, 62, 22, WHITE)
)

FIELD_LINE = (
    line("M34 82Q6 40 48 22Q74 14 88 34M46 96Q92 124 108 80Q116 56 94 42", "ACC", 6)
    + turn(plate("M50 14H78V64H50Z", RED) + plate("M50 64H78V114H50Z", STEEL) + paint("M55 19H61V60H55Z", "#ff9a84") + paint("M55 68H61V109H55Z", LIGHT)
           + edge("M58 38H70M64 32V44M58 90H70", WHITE, 4), 45, 2, -2, 0.92)
)

REPULSE = (
    "".join(turn(plate("M64 2L84 24H72V38H56V24H44Z", "ACC") + paint("M64 9L70 18H62V34H60V18H55Z", WHITE), a) for a in (0, 90, 180, 270))
    + star(64, 64, 33) + disc(64, 64, 12, WHITE, 3)
)

ATTRACT = (
    turn(edge("M32 24V66Q32 98 64 98Q96 98 96 66V24", INK, 33) + edge("M32 24V66Q32 98 64 98Q96 98 96 66V24", RED, 25)
         + edge("M25 34V66Q26 88 42 98", "#ff9a84", 4) + plate("M18 10H46V34H18ZM82 10H110V34H82Z", STEEL), 45, -6, 6, 0.86)
    + edge("M74 14L84 24M112 52L102 42", "ACC", 6) + plate("M96 8L112 6L120 18L112 30L98 28L90 18Z", STEEL, 3) + dot(105, 18, 5, INK)
)

NEUTRON = (
    '<g transform="rotate(-24 64 64)">' + oval(64, 64, 56, 20, "ACC", 6) + "</g>"
    + plate("M64 4L74 40L64 48L54 40ZM64 124L74 88L64 80L54 88Z", WHITE, 3)
    + disc(64, 64, 28, "#3b5fc4") + paint("M42 58Q46 42 62 40Q52 52 50 70Z", ICE) + star(64, 64, 20, WHITE)
    + '<g transform="rotate(-24 64 64)">' + line("M9 68Q30 86 64 84Q98 86 119 68", "ACC", 6) + "</g>"
)

V3 = {
    "capcom_passive": MANIFEST, "capcom_q": DROP_CRATE, "capcom_w": COMMS, "capcom_e": BEACON, "capcom_r": RESUPPLY,
    "summit_passive": SECOND_WIND, "summit_q": ROCKFALL, "summit_w": AXE, "summit_e": BOUND, "summit_r": PEAK,
    "bivouac_passive": PRESSURE, "bivouac_q": BURST_SEAL, "bivouac_w": PATCH, "bivouac_e": BOUNCE, "bivouac_r": INFLATE,
    "rover_passive": TREADS, "rover_q": DOZER, "rover_w": DUST, "rover_e": WINCH, "rover_r": DRILL,
    "flashpoint_passive": RESIDUAL, "flashpoint_q": VENT, "flashpoint_w": PLASMA, "flashpoint_e": HEAT_SHIELD, "flashpoint_r": MELTDOWN,
    "perihelion_passive": SUN_GRAZE, "perihelion_q": SWING_IN, "perihelion_w": HEAT_FLARE, "perihelion_e": APHELION, "perihelion_r": ORBIT_LOCK,
    "cinder_passive": AFTERBURN, "cinder_q": EMBER_SLASH, "cinder_w": FLASHOVER, "cinder_e": REENTRY, "cinder_r": BURNOUT,
    "drogue_passive": HIGH_ORBIT, "drogue_q": SPIKE, "drogue_w": BLACKOUT, "drogue_e": RIPCORD, "drogue_r": DROP,
    "crucible_passive": HEAT_SINK, "crucible_q": LADLE, "crucible_w": FORGE_WARD, "crucible_e": QUENCH, "crucible_r": CRUCIBLE,
    "magnetar_passive": FLUX, "magnetar_q": FIELD_LINE, "magnetar_w": REPULSE, "magnetar_e": ATTRACT, "magnetar_r": NEUTRON,
}

# Size for drawings that would be cut off at the picture's edge.
FIT = {"crucible_e": (0, 4, 0.92), "perihelion_passive": (3, -2, 0.88), "cinder_passive": (4, -1, 0.92), "flashpoint_r": (0, 0, 0.92),
       "magnetar_w": (0, 0, 0.92), "rover_e": (3, 0, 0.96)}
for _key, (_dx, _dy, _size) in FIT.items():
    V3[_key] = turn(V3[_key], 0, _dx, _dy, _size)
