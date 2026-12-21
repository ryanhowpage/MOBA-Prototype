"""Lit Hull completed items: enchanter, mage, marksman and shared."""

COPPER, HOT, RED = "#ff9843", "#ffb33f", "#ff4a5e"
ROSE = "url(#P)"  # class paint in shade
GLASS = "url(#Gl)"


def disc(cx, cy, rx, ry=None):
    ry = ry or rx
    return f"M{cx - rx} {cy}A{rx} {ry} 0 1 1 {cx + rx} {cy}A{rx} {ry} 0 1 1 {cx - rx} {cy}Z"


def bar(x, y, w, h):
    return f"M{x} {y}H{x + w}V{y + h}H{x}Z"


def plus(cx, cy, r, t):
    """A cross with arms of length r and half-width t."""
    return (f"M{cx - t} {cy - r}H{cx + t}V{cy - t}H{cx + r}V{cy + t}H{cx + t}V{cy + r}"
            f"H{cx - t}V{cy + t}H{cx - r}V{cy - t}H{cx - t}Z")


def tube(d, color, width=9):
    """An inked, constant-width band along a path."""
    return edge(d, INK, width + 8) + edge(d, color, width)


def flare(d, color="ACC"):
    """A filled shape that glows."""
    return f'<g filter="url(#g1)">{paint(d, color)}</g>'


def turn(body, angle, cx=64, cy=64):
    return f'<g transform="rotate({angle} {cx} {cy})">{body}</g>'


def mirror(body):
    return body + f'<g transform="translate(128 0) scale(-1 1)">{body}</g>'


def shrink(body, size, dx=0, dy=0):
    """Pull a drawing in from the frame line."""
    return f'<g transform="translate({64 + dx} {64 + dy}) scale({size}) translate(-64 -64)">{body}</g>'


# ---- Enchanter

# The matrix crystal sits at the dish's focus and broadcasts to a teammate.
AMPLIFIER = shrink((
    plate("M41 74L63 80L74 112H28Z", DARK)
    + edge("M45 82L37 107", STEEL, 3)
    + turn(
        plate("M20 58Q24 98 64 98Q104 98 108 58Z", "ACC")
        + paint("M27 68Q34 92 62 94Q44 84 40 68Z", WHITE)
        + plate(disc(64, 58, 44, 13), DARK)
        + paint(disc(64, 61, 34, 7), ROSE)
        + edge("M38 60L64 34L90 60", INK, 9) + edge("M38 60L64 34L90 60", STEEL, 4)
        + plate("M64 14L77 32L64 50L51 32Z", WHITE)
        + paint("M64 20L72 32L64 44Z", "ACC")
        + light("M40 24Q44 10 54 5M88 24Q84 10 74 5"), 40)
), 0.93, -2, 2)

# The recharge clock runs backward around the glass.
SPINDLE = (
    tube("M26 38A45 45 0 1 0 104 46", "ACC", 8)
    + plate("M87 50L101 24L116 48Z", "ACC")
    + edge("M22 48A45 45 0 0 0 26 86", WHITE, 3)
    + plate("M44 28H84Q84 44 70 56Q84 68 84 84H44Q44 68 58 56Q44 44 44 28Z", DARK)
    + paint("M50 38H78Q74 47 64 54Q54 47 50 38Z", "ACC")
    + flare("M64 62Q78 72 79 81H49Q50 72 64 62Z", WHITE)
    + plate(bar(37, 17, 54, 12), STEEL) + plate(bar(37, 82, 54, 12), STEEL)
    + edge("M42 21H84M42 86H84", LIGHT)
)

# A restraint cuff bursts open and its chain drops away.
CLARITY = (
    tube("M53 104A37 37 0 0 1 40 38", STEEL, 13)
    + tube("M75 104A37 37 0 0 0 88 38", "ACC", 13)
    + edge("M46 95A33 33 0 0 1 35 46", LIGHT, 3)
    + edge("M88 92A33 33 0 0 0 95 52", WHITE, 3)
    + plate("M29 42L38 25L53 37L45 48Z", DARK) + plate("M99 42L90 25L75 37L83 48Z", DARK)
    + turn(tube("M18 21H30Q34 26 30 31H18Q14 26 18 21Z", STEEL, 4), 30, 24, 26)
    + turn(tube("M98 21H110Q114 26 110 31H98Q94 26 98 21Z", STEEL, 4), -30, 104, 26)
    + flare("M64 40L71 62L92 70L71 78L64 100L57 78L36 70L57 62Z", WHITE)
    + edge("M64 28V17M54 30L49 20M74 30L79 20", WHITE, 4)
)

# Coolant freezes to the ring while the core inside stays hot.
COOLANT = (
    tube("M18 56A46 20 0 0 1 110 56", ROSE, 10)
    + plate(disc(64, 50, 23), COPPER)
    + flare(disc(60, 45, 13), "#ffd98a")
    + plate("M26 66L33 100L42 72ZM44 74L52 112L62 76ZM66 76L77 106L84 73ZM86 71L97 96L103 64Z", LIGHT, 3)
    + paint("M31 72L33 90L37 74ZM50 80L52 100L56 80ZM72 80L77 96L79 79Z", "#7fc4e8")
    + tube("M18 56A46 20 0 0 0 110 56", "ACC", 11)
    + edge("M22 61A44 18 0 0 0 78 74", WHITE, 3)
)

# Fins from the courier's hull sweep back from a healing halo.
COURIER = (
    mirror(
        plate("M82 66L114 22L110 56L90 80Z", STEEL)
        + paint("M88 66L110 34L107 54Z", LIGHT)
        + plate("M86 76L111 58L104 80L86 90Z", STEEL)
        + plate("M82 88L103 82L93 100L76 102Z", "ACC"))
    + tube(disc(64, 74, 23), "ACC", 11)
    + edge("M42 72A22 22 0 0 1 68 52", WHITE, 3)
    + flare(plus(64, 74, 12, 4.5), WHITE)
)

# A focus chip rides the ankle and steers two sole jets.
VECTOR = turn(
    flare("M36 96L44 116L56 96Z") + flare("M80 96L90 115L100 96Z")
    + paint("M41 96L45 107L51 96ZM85 96L90 106L95 96Z", WHITE)
    + plate("M38 26H78L77 48Q80 58 98 62Q113 68 111 84H32L30 70L38 56Z", DARK)
    + plate("M32 14L82 16L80 33L34 31Z", "ACC")
    + edge("M37 19L76 20", WHITE, 3)
    + plate("M77 55Q84 62 98 63Q112 68 110 81H72Z", STEEL, 3)
    + paint("M80 62Q98 64 104 73L84 72Z", LIGHT)
    + plate("M27 79H113L106 95H33Z", "ACC")
    + edge("M34 84H100", WHITE, 3)
    + edge("M31 46H40M31 58H40M72 46H81M72 58H81", COPPER, 5)
    + plate(bar(38, 37, 36, 32), LIGHT)
    + paint(bar(43, 42, 26, 22), INK)
    + light("M48 47L54 53L48 59M58 47L64 53L58 59"), -6)

# The fork rings and an ally's weapon answers.
CONDUIT = shrink(turn(
    light("M18 36Q10 52 18 68M110 36Q118 52 110 68")
    + plate("M57 74H71L69 113H59Z", "ACC")
    + edge("M62 88V108", WHITE, 3)
    + tube("M38 20V48Q38 74 64 74Q90 74 90 48V20", STEEL, 13)
    + edge("M35 18V48Q36 62 45 70", LIGHT, 4)
    + plate("M64 62L80 88H48Z", "ACC")
    + paint("M64 69V84H55Z", WHITE)
    + light("M50 24L64 31L78 24M50 44L64 51L78 44"), 10), 0.9, 0, 0)

# Harness straps keep a spare heart cell on your chest.
LIFELINE = (
    plate("M64 110L22 68Q10 48 23 31Q40 16 58 28L64 35L70 28Q88 16 105 31Q118 48 106 68Z", "ACC")
    + paint("M27 60Q18 46 28 36Q40 26 53 34Q36 38 34 62Z", WHITE)
    + paint("M64 104L102 66Q110 54 106 42Q98 74 64 90Z", ROSE)
    + tube("M34 22L64 60L94 22M64 60L43 88M64 60L85 88", DARK, 9)
    + plate("M44 48L64 38L84 48V74L64 86L44 74Z", STEEL)
    + paint("M49 51L64 43V80L49 71Z", LIGHT)
    + flare(plus(64, 62, 13, 5), "ACC") + paint(plus(64, 62, 11, 3), WHITE)
)

# A planted stake throws a healing ring around its foot.
PYLON = (
    light("M50 82Q18 85 18 95Q18 109 64 109Q110 109 110 95Q110 85 78 82")
    + plate("M55 48H73L79 92L64 104L49 92Z", STEEL)
    + paint("M58 52H64V98L54 90Z", LIGHT)
    + plate("M49 70H79L82 80H46Z", DARK)
    + plate(plus(64, 38, 24, 9), "ACC")
    + paint("M55 14H64V29H40V38H55Z", WHITE)
    + flare(disc(64, 38, 6), WHITE)
)

# The cup is full, so the spill hardens into a shield.
VESSEL = (
    plate("M56 80H72L75 98H90L96 112H32L38 98H53Z", STEEL)
    + edge("M42 104H76", LIGHT, 3)
    + plate("M24 38H104Q104 78 64 86Q24 78 24 38Z", STEEL)
    + paint("M30 44H48Q46 68 58 82Q30 74 30 44Z", LIGHT)
    + plate(disc(64, 38, 42, 12), "ACC")
    + flare(disc(64, 36, 32, 7), WHITE)
    + plate("M22 38Q14 50 19 72Q24 84 29 72Q30 56 40 48ZM106 38Q114 48 108 62Q103 70 99 62Q99 52 90 48Z", "ACC", 3)
    + plate("M64 48L81 54Q81 72 64 82Q47 72 47 54Z", "ACC")
    + paint("M64 53V76Q52 68 52 57Z", WHITE)
    + plate("M64 11L72 23A9 9 0 1 1 56 23Z", "ACC", 3)
)

# Locked under the dome, a med cross goes dead.
QUARANTINE = (
    plate("M20 86V66A44 48 0 0 1 108 66V86Z", ROSE)
    + plate(plus(64, 58, 27, 10), LIGHT)
    + paint("M64 31H74V48H91V68H74V85H64Z", STEEL)
    + tube("M38 82L90 34", "ACC", 9)
    + edge("M39 78L84 36", WHITE, 3)
    + light("M20 80V66A44 48 0 0 1 108 66V80")
    + plate("M14 86H114L108 109H20Z", DARK)
    + paint("M26 91H40L34 104H22ZM52 91H66L60 104H46ZM78 91H92L86 104H72ZM103 91H110L107 104H97Z", "ACC")
)

# A ringing bell pays you back.
CHIME = turn(
    light("M20 44Q12 58 18 72M108 44Q116 58 110 72")
    + tube(disc(64, 21, 8), STEEL, 5)
    + flare(disc(62, 98, 10), WHITE)
    + plate("M64 26Q88 28 90 56Q91 74 105 84V94H23V84Q37 74 38 56Q40 28 64 26Z", "ACC")
    + paint("M46 56Q47 36 60 33Q56 50 56 74H40Q46 66 46 56Z", WHITE)
    + paint("M80 38Q86 46 86 58Q88 74 97 82H78Q82 60 80 38Z", ROSE)
    + plate("M23 84H105V95H23Z", STEEL)
    + edge("M29 88H90", LIGHT, 3), 16)

# The care hexagon becomes a burning glass over the worst wound.
SANCTUM = (
    plate("M74 82L86 72L112 98Q113 111 100 112Z", "ACC")
    + edge("M88 82L104 98", WHITE, 4)
    + plate("M52 14L88 34V74L52 94L16 74V34Z", STEEL)
    + paint("M22 38L52 21V29L29 42V72L22 70Z", LIGHT)
    + plate("M52 28L76 41V67L52 80L28 67V41Z", ROSE, 3)
    + flare(plus(52, 54, 20, 7), "ACC") + paint(plus(52, 54, 17, 5), WHITE)
    + edge("M98 18V40M87 29H109", WHITE, 4)
)

# Starlight leaks from a hanging burner.
CENSER = (
    edge("M64 20L22 72M64 20L106 72M64 20V50", INK, 10)
    + f'<g stroke-dasharray="7 6">{edge("M64 20L22 72M64 20L106 72M64 20V50", STEEL, 5)}</g>'
    + tube(disc(64, 20, 6), STEEL, 4)
    + plate("M50 98H78L82 113H46Z", STEEL)
    + plate("M32 70Q38 48 64 46Q90 48 96 70Z", STEEL)
    + paint("M40 66Q44 53 58 51Q50 58 49 66Z", LIGHT)
    + plate("M18 67H110L104 78Q94 102 64 103Q34 102 24 78Z", "ACC")
    + paint("M29 73H40Q44 90 56 98Q36 94 29 73Z", WHITE)
    + flare("M64 57L70 72L86 74L74 84L78 99L64 91L50 99L54 84L42 74L58 72Z", WHITE)
)

# A teammate held safe inside a block of hard light.
STASIS = (
    flare("M50 100L36 78H92L78 100Z")
    + plate("M64 12L102 32V72L64 92L26 72V32Z", ROSE)
    + paint("M31 35L64 18L56 40L31 52Z", "ACC")
    + paint("M97 40V69L72 82Z", "ACC")
    + plate(disc(64, 38, 11), WHITE, 3)
    + plate("M43 78Q42 52 64 52Q86 52 85 78L64 88Z", WHITE, 3)
    + edge("M31 35V69L64 86L97 69V35L64 18Z", LIGHT, 3)
    + plate("M34 96H94L104 113H24Z", STEEL)
    + light("M46 105H82")
)

# ---- Mage

# Charge jumps off a heavy copper round.
CARTRIDGE = turn(
    light("M26 40L38 50L24 60L36 72M102 40L90 50L104 60L92 72")
    + plate("M64 11Q84 28 85 54H43Q44 28 64 11Z", STEEL)
    + paint("M62 19Q50 34 49 50H58Q57 34 62 19Z", LIGHT)
    + plate("M43 53H85V98H43Z", COPPER)
    + paint("M48 57H56V95H48Z", "#ffd29b") + paint("M76 57H82V95H76Z", "#a85524")
    + plate(bar(38, 97, 52, 14), COPPER)
    + plate("M74 38L48 74H61L53 103L82 66H69L80 38Z", "ACC")
    + paint("M72 45L55 70H67L61 88L74 70H63Z", WHITE), 12)

# A collapsed star held in its own disc by steel clamps.
SINGULARITY = turn(
    plate("M36 30L46 14H82L92 30L80 36L74 27H54L48 36ZM36 98L46 114H82L92 98L80 92L74 101H54L48 92Z", STEEL)
    + edge("M45 24L51 18H76M46 102L52 109H76", LIGHT)
    + flare(disc(64, 64, 33))
    + paint(disc(64, 64, 28), WHITE)
    + paint(disc(64, 64, 24), INK)
    + plate("M12 64Q14 52 38 52Q38 62 64 64Q90 62 90 52Q114 52 116 64Q112 80 64 81Q16 80 12 64Z", "ACC")
    + edge("M20 63Q34 73 64 73Q94 73 108 63", WHITE, 4), -16)

# The hem comes apart thread by thread, like the field it touches.
CODITO = (
    plate("M40 22L64 34L88 22L100 40L104 74L92 82V96L78 92V108L64 102L48 111L34 104L17 108Q24 64 28 40Z", "ACC")
    + paint("M36 36L46 34Q40 70 41 100L34 97L24 101Q32 66 36 36Z", WHITE)
    + paint("M62 48L74 40L72 100L64 95L54 99Q62 74 62 48Z", ROSE)
    + paint("M88 40L96 44L99 71L88 78Z", ROSE)
    + plate("M96 88H107V99H96ZM83 101H92V110H83ZM108 73H115V80H108Z", "ACC", 3)
    + plate("M36 24L52 14H76L92 24L82 44L64 36L46 44Z", STEEL)
    + edge("M43 25L54 19H72", LIGHT)
    + plate("M64 27L76 40L64 56L52 40Z", WHITE)
    + light("M64 37V44")
)

# A beam goes in thin and comes back thick.
PRISM = (
    plate("M76 14L114 96H38Z", "ACC")
    + paint("M75 26V88H48Z", WHITE)
    + paint("M80 30L106 90H80Z", ROSE)
    + light("M14 42L66 56")
    + tube("M88 58L70 62L34 90", "ACC", 11)
    + edge("M86 57L69 60L36 86", WHITE, 4)
    + plate("M15 105L24 72L49 101Z", "ACC")
    + paint("M22 98L28 82L38 96Z", WHITE)
)

# A focused crystal finds the fault line in a hull plate.
FRACTURE = (
    plate("M14 70H42L56 82L50 96L58 113H14Z", DARK)
    + plate("M114 70H86L72 82L80 96L70 113H114Z", DARK)
    + edge("M20 75H40M88 75H108", STEEL, 4)
    + light("M42 80L30 88L34 100L22 106M88 80L98 90L92 102L106 108M64 90V112")
    + plate("M46 16H82L94 40L64 100L34 40Z", "ACC")
    + paint("M50 21H62L58 40H40Z", WHITE)
    + paint("M41 45H57L62 86Z", WHITE)
    + paint("M72 45H87L66 90Z", ROSE)
    + edge("M36 40H92M58 40L64 94L71 40L66 18", INK, 3)
)

# Shell plates of hard light close around the bright shape inside.
COCOON = (
    flare("M64 18Q88 62 64 110Q40 62 64 18Z", WHITE)
    + plate("M60 12Q22 34 21 74Q24 104 58 115Q34 66 60 12Z", "ACC")
    + plate("M68 12Q106 34 107 74Q104 104 70 115Q94 66 68 12Z", "ACC")
    + paint("M51 24Q30 42 27 70L43 78Q42 50 51 24Z", WHITE)
    + paint("M88 32Q102 50 101 76Q98 96 80 107Q92 78 88 32Z", ROSE)
    + edge("M42 30L52 42M26 58L45 72M25 84L49 100M86 30L76 42M102 58L83 72M103 84L79 100", INK, 5)
)

# Capacitor cells dump their charge into a burning lance head.
LANCE = shrink(turn(
    plate("M4 57H26V71H4Z", DARK)
    + plate("M20 46H48V82H20Z", STEEL)
    + plate("M26 51H43V61H26ZM26 67H43V77H26Z", "ACC", 3)
    + plate("M44 36L58 42V86L44 92Z", STEEL)
    + paint("M48 43L53 45V64H48Z", LIGHT)
    + plate("M56 47L128 64L56 81Z", "ACC")
    + paint("M60 52L112 63H60Z", WHITE)
    + edge("M70 51L78 76M86 54L92 73", INK, 4)
    + light("M74 34L84 40L92 34L102 42M66 96L76 88L86 94L98 86"), 40), 0.96, 0, 0)

# Star dust covers a hidden face.
VEIL = (
    plate("M64 12Q104 16 105 62L113 110L92 104H36L15 110L23 62Q24 16 64 12Z", ROSE)
    + paint("M60 17Q32 22 30 56L26 74Q36 60 38 48Q44 28 60 17Z", "ACC")
    + plate("M64 28Q90 32 90 60Q78 72 64 72Q50 72 38 60Q38 32 64 28Z", INK, 3)
    + light("M47 50L57 54M81 50L71 54")
    + plate("M26 60Q64 76 102 60L107 100Q96 92 85 103Q74 113 64 102Q54 113 43 103Q32 92 21 100Z", "ACC")
    + paint("M31 66L46 70Q40 86 42 96Q34 90 27 91Z", WHITE)
    + flare("M64 76L67 83L74 86L67 89L64 96L61 89L54 86L61 83Z", WHITE)
    + paint(disc(86, 80, 3) + disc(92, 90, 2) + disc(80, 95, 2), WHITE)
)

# Copper windings push the heel burner past its rating.
OVERCHARGE = turn(
    flare("M34 66L10 62L20 74L8 84L22 88L14 102L42 90Z")
    + paint("M34 72L20 78L30 80L24 90L42 84Z", WHITE)
    + plate("M52 24H94L90 54L108 72L114 94H40L42 62Z", DARK)
    + plate("M50 12L100 18L96 34L48 28Z", "ACC")
    + edge("M55 17L92 22", WHITE, 3)
    + plate("M88 56L108 73L112 88H78Z", STEEL, 3)
    + plate("M26 62L50 56V94L26 90Z", STEEL)
    + edge("M31 66L44 63", LIGHT)
    + plate("M44 88H117L110 106H50Z", "ACC")
    + edge("M50 40H88M49 50H86", INK, 9) + edge("M50 40H88M49 50H86", COPPER, 6)
    + plate("M76 48L56 74H67L60 97L88 68H75L84 48Z", WHITE, 3), 0)

# Twin beams break through a shield ring.
PULSAR = turn(
    tube("M44 26A42 42 0 0 0 44 102", STEEL, 9)
    + tube("M84 26A42 42 0 0 1 84 102", STEEL, 9)
    + edge("M38 32A39 39 0 0 0 25 60", LIGHT)
    + plate("M64 4L74 52H54ZM64 124L74 76H54Z", "ACC")
    + flare("M64 14L69 52H59ZM64 114L69 76H59Z", WHITE)
    + plate(disc(64, 64, 22), "ACC")
    + flare(disc(61, 60, 12), WHITE), 32)

# Fire grown inside a matrix frame, too big to stay there.
PYRE = (
    plate("M64 18L113 66L64 114L15 66Z", STEEL)
    + paint("M64 26V34L32 66L64 98V106L24 66Z", LIGHT)
    + plate("M64 34L96 66L64 98L32 66Z", INK, 3)
    + plate("M66 12Q92 38 88 68Q86 92 64 94Q40 92 40 68Q40 54 50 44Q51 54 57 56Q54 32 66 12Z", "ACC")
    + flare("M66 48Q80 62 77 76Q74 88 64 88Q52 86 52 74Q52 66 58 62Q60 68 64 68Q62 58 66 48Z", WHITE)
)

# Shoulder plates that never stop burning.
SCORCH = (
    mirror(plate("M20 62Q12 44 24 28Q26 38 32 40Q30 22 44 12Q42 28 52 36Q56 42 54 56Z", "ACC")
           + flare("M28 60Q24 48 30 44Q34 48 37 46Q36 36 41 30Q41 40 46 46Q48 52 46 60Z", HOT))
    + plate("M46 56L64 70L82 56L90 84L64 114L38 84Z", DARK)
    + plate("M54 78L64 86L74 78V92L64 103L54 92Z", "ACC", 3)
    + mirror(plate("M14 70Q22 52 44 50L58 62L48 88L36 84L20 98Z", STEEL)
             + plate("M20 70Q28 58 43 57L49 63L42 77L34 74L23 84Z", "ACC", 3))
    + edge("M24 70Q30 61 42 60M85 60Q94 61 99 66", WHITE)
)

# Static splits the repair band in two.
JAMMER = (
    light("M42 16L34 23L42 30L34 37M86 16L94 23L86 30L94 37")
    + edge("M64 22V50", INK, 13) + edge("M64 22V50", STEEL, 6)
    + plate(disc(64, 20, 9), "ACC")
    + plate("M49 42H79V60H106V90H79V112H49V90H22V60H49Z", STEEL)
    + paint("M54 47H64V65H54V84H27V65H54Z", LIGHT)
    + edge("M14 86L38 66L48 84L66 62L78 86L94 62L114 72", INK, 18)
    + edge("M14 86L38 66L48 84L66 62L78 86L94 62L114 72", "ACC", 8)
    + light("M16 85L38 66L48 84L66 62L78 86L94 62L112 71")
)

# Its formulas burn slow, hot and straight through the page.
THERMITE = (
    plate("M66 11Q90 34 84 58L76 72H50Q38 62 42 46Q45 38 50 34Q51 44 57 46Q55 26 66 11Z", COPPER)
    + flare("M66 34Q78 46 74 62L64 74L54 62Q52 54 58 50Q61 54 63 52Q62 42 66 34Z", "#fff0b0")
    + plate("M12 58L20 52H108L116 58V108H70L64 113L58 108H12Z", "ACC")
    + plate("M18 52Q44 46 64 62V104Q44 92 18 98Z", WHITE, 3)
    + plate("M110 52Q84 46 64 62V104Q84 92 110 98Z", LIGHT, 3)
    + edge("M27 63Q42 61 54 69M27 74Q42 72 54 80M27 85Q42 83 54 91", ROSE, 4)
    + edge("M101 63Q86 61 74 69M101 74Q86 72 74 80M101 85Q86 83 74 91", COPPER, 4)
)

# Nebula glass, dark except for one sliver.
UMBRAL = (
    plate("M54 12H74L78 28H50ZM54 116H74L78 100H50ZM12 54V74L28 78V50ZM116 54V74L100 78V50Z", "ACC")
    + plate(disc(64, 64, 45), STEEL)
    + edge("M27 54A39 39 0 0 1 54 26", LIGHT, 4)
    + plate(disc(64, 64, 34), INK, 3)
    + flare("M76 33A34 34 0 1 0 90 86A29 29 0 1 1 76 33Z")
    + paint("M68 34A31 31 0 1 0 80 90A31 31 0 0 1 68 34Z", WHITE)
    + edge("M84 48V60M78 54H90", WHITE, 3)
)

# Everything near the mouth goes down the hole.
SIPHON = shrink((
    plate("M14 34Q20 66 50 82L56 94H72L78 82Q108 66 114 34Z", "ACC")
    + paint("M20 44Q28 64 50 76L46 56Z", WHITE)
    + paint("M106 48Q98 68 76 78L72 90H66L70 62Z", ROSE)
    + edge("M22 54Q56 72 106 48M40 74Q64 84 92 66", INK, 5)
    + plate(disc(64, 34, 50, 19), STEEL)
    + edge("M22 28Q38 19 62 19", LIGHT)
    + plate(disc(64, 35, 40, 13), INK, 3)
    + light("M32 36Q40 26 66 27Q90 29 88 37Q80 44 62 42")
    + flare("M64 92L74 106A10.5 10.5 0 1 1 54 106Z", WHITE)
), 0.92, 0, 0)

# The coil kicks, and you are already gone.
WAKE = shrink(turn(
    edge("M12 44H28M16 64H24M12 84H28", "ACC", 6)
    + plate("M44 40L62 12L74 38ZM44 88L62 116L74 90Z", STEEL)
    + paint("M52 36L61 21L66 36Z", LIGHT)
    + plate("M30 48H92V80H30Z", DARK)
    + edge("M43 40L38 88M59 40L54 88M75 40L70 88", INK, 17)
    + edge("M43 40L38 88M59 40L54 88M75 40L70 88", COPPER, 10)
    + edge("M41 41L40 52M57 41L56 52M73 41L72 52", "#ffe2bb", 4)
    + plate("M84 42Q108 48 118 64Q108 80 84 86Z", "ACC")
    + flare("M91 53Q102 57 107 63H91Z", WHITE), -24), 0.92, 0, 0)

# Six struts hold one small sun.
FUSION = (
    edge("M64 18L104 41V87L64 110L24 87V41ZM64 18V110M24 41L104 87M104 41L24 87", INK, 14)
    + edge("M64 18V110M24 41L104 87M104 41L24 87", ROSE, 6)
    + edge("M64 18L104 41V87L64 110L24 87V41Z", STEEL, 7)
    + edge("M24 82V41L62 19", LIGHT, 3)
    + plate(disc(64, 21, 9) + disc(102, 42, 9) + disc(102, 86, 9) + disc(64, 107, 9) + disc(26, 86, 9) + disc(26, 42, 9), "ACC")
    + plate(disc(64, 64, 22), "ACC")
    + flare(disc(64, 64, 14), WHITE)
)

# A spell caught at the top of its rise.
ZENITH = (
    plate("M38 98H90L98 114H30Z", STEEL)
    + edge("M41 103H78", LIGHT)
    + edge("M48 78H80M46 90H82", INK, 14) + edge("M48 78H80M46 90H82", COPPER, 8)
    + plate(disc(64, 46, 27), "ACC")
    + paint("M48 60A24 24 0 0 1 56 25Q42 42 48 60Z", WHITE)
    + plate("M24 40L36 46Q38 66 58 72V80H46Q22 68 24 40ZM104 40L92 46Q90 66 70 72V80H82Q106 68 104 40Z", STEEL)
    + edge("M29 47Q32 64 46 73", LIGHT)
    + flare("M64 14L70 40L96 46L70 52L64 74L58 52L32 46L58 40Z", WHITE)
)

# A blade forged from the bolt itself.
ZERUS = shrink(turn(
    light("M30 20L20 36L32 42L22 60M98 20L108 36L96 42L106 60")
    + plate("M64 2L83 26V88H45V26Z", "ACC")
    + paint("M62 11L50 28V84H60V12Z", WHITE)
    + paint("M68 12L79 28V84H70Z", ROSE)
    + plate("M71 20L52 52H63L54 84L78 46H66L76 20Z", WHITE, 4)
    + plate("M26 78L46 84H82L102 78L93 97H35Z", STEEL)
    + edge("M37 88H82", LIGHT)
    + plate("M56 96H72V112H56Z", DARK)
    + plate("M64 107L74 116L64 125L54 116Z", "ACC", 3), 30), 0.94, 0, 2)

# ---- Marksman

# One capacitor bank feeds both rails.
DRIVER = turn(
    plate("M8 60L34 50V80L14 92Z", "ACC")
    + edge("M16 63L29 58", WHITE, 3)
    + plate("M42 78H58L54 104H38Z", DARK)
    + plate("M54 38H120V50H54ZM54 74H120V86H54Z", STEEL)
    + edge("M60 42H114M60 78H114", LIGHT)
    + plate("M28 42H66V84H28Z", DARK)
    + plate("M35 49H45V77H35ZM50 49H60V77H50Z", COPPER, 3)
    + light("M68 62L78 55L86 69L96 55L104 68L118 61"), -24)

# The can is split and still climbing.
CAPACITOR = turn(
    edge("M52 92V113M76 92V108", INK, 13) + edge("M52 92V113M76 92V108", COPPER, 6)
    + plate("M36 44H92V88Q92 98 64 98Q36 98 36 88Z", "ACC")
    + paint("M42 50H53V91Q42 89 42 85Z", WHITE)
    + plate("M36 82Q64 92 92 82V90Q92 99 64 99Q36 99 36 90Z", DARK, 3)
    + flare("M64 8L71 24L88 14L85 32L104 36L88 46H40L24 36L43 32L40 14L57 24Z", HOT)
    + paint("M64 20L69 32L80 28L78 38L88 41H40L50 38L48 28L59 32Z", WHITE)
    + plate("M36 44L48 50L58 42L68 51L80 42L92 48V54L80 52L68 60L58 51L48 59L36 53Z", STEEL, 3)
    + edge("M56 72L64 64L72 72M56 82L64 74L72 82", INK, 5), 10)

# A nanite siphon hangs from the glass and it is full.
CRIMSON = shrink(turn(
    plate("M10 40H30V74H10Z", DARK)
    + edge("M17 46V68", STEEL, 4)
    + plate("M28 46H84V70H28Z", STEEL)
    + edge("M34 51H78", LIGHT, 4)
    + plate("M44 28H64V46H44Z", "ACC") + edge("M50 34V40M58 34V40", INK, 3)
    + plate("M78 36H104V80H78Z", "ACC")
    + paint("M82 41H90V75H82Z", WHITE)
    + plate(disc(105, 58, 9, 23), DARK)
    + flare(disc(106, 58, 5, 16), RED)
    + edge("M38 72Q36 86 48 90", INK, 12) + edge("M38 72Q36 86 48 90", STEEL, 5)
    + plate("M54 72L69 96A17 17 0 1 1 39 96Z", RED)
    + edge("M46 98Q46 107 53 109", "#ffc3c9", 4), -14), 0.91, 1, -1)

# Half health is a death sentence.
DEADEYE = (
    plate("M57 12H71V30H57ZM57 98H71V116H57ZM12 57H30V71H12ZM98 57H116V71H98Z", STEEL)
    + tube(disc(64, 64, 39), "ACC", 9)
    + edge("M27 56A38 38 0 0 1 54 27", WHITE, 3)
    + plate("M64 34Q91 35 91 60Q91 72 82 76V92H46V76Q37 72 37 60Q37 35 64 34Z", WHITE)
    + paint("M70 40Q86 44 86 60Q86 69 78 72V87H70Z", "#b9b48e")
    + paint(disc(52, 61, 9) + "M64 69L69 78H59Z", INK)
    + edge("M57 84V92M64 84V92M71 84V92", INK, 3)
    + paint(disc(77, 61, 9), INK)
    + light("M77 55V67M71 61H83")
)

# Ceramic rings bleed the stray charge to ground.
DIELECTRIC = (
    light("M38 80L28 88L38 94L30 101")
    + edge("M14 104H48M21 112H41", INK, 11) + edge("M14 104H48M21 112H41", STEEL, 5)
    + turn(
        plate("M10 46H28V80H10Z", DARK)
        + plate("M26 51H88V75H26Z", STEEL)
        + plate("M34 38H45V88H34ZM50 38H61V88H50ZM66 38H77V88H66Z", WHITE)
        + paint("M40 41H43V85H40ZM56 41H59V85H56ZM72 41H75V85H72Z", "#b4ab8a")
        + plate("M82 42L106 33V93L82 84Z", "ACC")
        + paint("M87 48L99 44V60L87 62Z", WHITE)
        + plate(disc(107, 63, 11, 30), DARK)
        + flare(disc(108, 63, 5, 21), "ACC"), -38)
)

# Side jets on both boots, for fighting on the move.
STRAFE = mirror(
    flare("M34 62L10 54L18 66L8 74L18 80L12 92L36 86Z")
    + paint("M34 67L20 65L26 73L20 80L34 80Z", WHITE)
    + plate("M35 30H58L59 74Q63 106 45 108Q26 108 31 76Z", DARK)
    + plate("M31 78Q45 68 59 78Q62 104 45 106Q28 106 31 78Z", STEEL)
    + paint("M36 81Q42 77 48 78Q46 90 47 99Q34 100 36 81Z", LIGHT)
    + plate("M30 18H61V36H30Z", "ACC")
    + edge("M36 24H54", WHITE, 3)
    + plate("M27 58H42V88H27Z", "ACC", 3)
    + edge("M47 46H54M47 56H54", "ACC", 4)
)

# The round keeps cutting after it lands.
GRINDER = shrink(turn(
    plate("M46 78H82V112H46Z", COPPER)
    + paint("M51 82H59V108H51Z", "#ffd29b")
    + plate("M42 104H86V115H42Z", COPPER)
    + plate("M64 4L90 62H38Z", STEEL)
    + paint("M62 16L58 60H45Z", LIGHT)
    + edge("M57 22L73 32M51 36L80 47M44 50L87 62", INK, 5)
    + plate("M28 58L42 60L48 54L56 60L64 54L72 60L80 54L86 60L100 58L92 70L100 82L86 80L80 86L72 80L64 86L56 80L48 86L42 80L28 82L36 70Z", "ACC")
    + edge("M42 68H78", WHITE, 4)
    + light("M22 30L32 38M18 46L28 48M106 30L96 38M110 46L100 48"), 38), 0.92, 0, 0)

# All sight ring and trigger.
HAIRTRIGGER = (
    plate("M12 60H40V72H12Z", STEEL)
    + plate("M88 58L114 54V88L98 90L88 76Z", "ACC")
    + plate("M74 74H92L104 112H84Z", "ACC")
    + edge("M80 80L89 106", WHITE, 3)
    + plate("M30 52H96V80H42L30 74Z", STEEL)
    + edge("M36 57H88", LIGHT, 4)
    + tube("M44 82Q42 104 60 104H80", DARK, 6)
    + light("M66 82Q58 88 62 97")
    + plate("M56 44H72V54H56Z", DARK)
    + tube(disc(64, 30, 15), "ACC", 6)
    + light("M64 24V36M58 30H70")
    + edge("M14 82H26M18 92H30", "ACC", 5)
)

# The point goes up and the plating comes apart.
HULLBREAKER = (
    turn(plate("M10 60H50L42 74L52 86L44 98H10Z", DARK) + edge("M16 65H40", STEEL, 4)
         + paint(bar(16, 74, 8, 16), "ACC"), 13, 30, 80)
    + turn(plate("M118 60H78L86 74L76 86L84 98H118Z", DARK) + edge("M88 65H112", STEEL, 4)
           + paint(bar(104, 74, 8, 16), "ACC"), -13, 98, 80)
    + plate("M55 56H73V114H55Z", STEEL)
    + edge("M55 84H73M55 95H73M55 106H73", INK, 11) + edge("M56 84H72M56 95H72M56 106H72", COPPER, 7)
    + plate("M64 9L90 54L74 72H54L38 54Z", "ACC")
    + paint("M62 20V66H56L44 54Z", WHITE)
    + light("M34 40L24 32M94 40L104 32M28 52L16 48M100 52L112 48")
)

# The tracer's tail is your own heartbeat.
TRACER = turn(
    edge("M8 74H28L37 48L50 98L61 66H72", INK, 17)
    + edge("M8 74H28L37 48L50 98L61 66H72", "ACC", 9)
    + light("M10 74H28L37 48L50 98L61 66H72")
    + plate("M66 50H88V84H66Z", COPPER)
    + paint("M69 54H85V62H69Z", "#ffd29b")
    + plate("M86 50Q112 53 122 67Q112 81 86 84Z", STEEL)
    + paint("M90 55Q106 57 113 65H90Z", LIGHT), -16)

# Heat sinks glow and the rails will not stop.
OVERCLOCK = shrink(turn(
    plate("M20 48H108V58H20ZM16 64H112V74H16ZM20 80H108V90H20Z", HOT)
    + paint("M24 51H44V55H24ZM20 67H44V71H20ZM24 83H44V87H24Z", WHITE)
    + plate("M40 30H56V96H40ZM72 30H88V96H72Z", STEEL)
    + edge("M45 36V90M77 36V90", LIGHT)
    + plate("M34 92H94L88 114H40Z", "ACC")
    + edge("M43 98H82", WHITE, 3)
    + plate("M56 34H72V92H56Z", INK, 0)
    + flare("M59 30H69V90H59Z", HOT) + paint("M62 30H66V88H62Z", WHITE)
    + flare("M64 4L70 18L86 14L76 26L84 38L64 32L44 38L52 26L42 14L58 18Z", WHITE), 16), 0.93, 0, 2)

# One slug, two targets.
RICOCHET = (
    plate("M22 82H42L36 112H16Z", "ACC")
    + edge("M28 88L23 107", WHITE, 3)
    + plate("M12 62H52V86H12Z", STEEL)
    + edge("M18 67H46", LIGHT)
    + plate("M48 66H88V82H48Z", DARK)
    + edge("M57 63V85M69 63V85M81 63V85", INK, 13) + edge("M57 64V84M69 64V84M81 64V84", COPPER, 7)
    + plate("M106 40H116V108H106Z", STEEL, 3)
    + tube("M92 74H98L58 36", "ACC", 8)
    + plate("M30 14L70 22L42 50Z", "ACC")
    + paint("M38 20L60 25L45 38Z", WHITE)
    + flare("M100 58L103 68L114 74L103 79L100 92L95 80L86 74L95 69Z", WHITE)
)

# Nebula crystal, cut to splinter, loaded in a dark clip.
SHARDGLASS = shrink(turn(
    plate("M22 76L18 44L32 18L46 42L42 76Z", "ACC")
    + plate("M86 76L82 42L96 18L110 44L106 76Z", "ACC")
    + plate("M50 76L46 34L64 6L82 34L78 76Z", "ACC")
    + paint("M27 72L24 45L32 28L33 72ZM56 72L52 36L63 17L62 72ZM91 72L88 44L95 28L96 72Z", WHITE)
    + paint("M36 72L36 30L41 44L38 72ZM68 72L68 20L76 36L73 72ZM100 72V32L104 45L101 72Z", ROSE)
    + edge("M52 48L64 42L60 56L74 52", INK, 4)
    + plate("M14 74H114V92L104 108H24L14 92Z", DARK)
    + edge("M20 80H106", STEEL, 4)
    + plate("M26 88H40V99H26ZM57 88H71V99H57ZM88 88H102V99H88Z", COPPER, 3), -10), 0.92, 0, 0)

# Six bores, and they are only getting faster.
SPINUP = (
    tube("M20 78A46 46 0 0 1 74 19", "ACC", 8) + plate("M70 10L93 26L68 36Z", "ACC")
    + tube("M108 50A46 46 0 0 1 54 109", "ACC", 8) + plate("M58 118L35 102L60 92Z", "ACC")
    + edge("M22 60A43 43 0 0 1 48 25", WHITE, 3)
    + plate(disc(64, 64, 34), STEEL)
    + edge("M37 52A30 30 0 0 1 56 36", LIGHT)
    + plate("".join(disc(x, y, 8) for x, y in ((64, 44), (81, 54), (81, 74), (64, 84), (47, 74), (47, 54))), INK, 0)
    + flare("".join(disc(x, y, 4) for x, y in ((64, 44), (81, 54), (81, 74), (64, 84), (47, 74), (47, 54))), HOT)
    + plate(disc(64, 64, 8), "ACC", 3)
)

# Every third pulse is the big one.
REPEATER = shrink(turn(
    plate("M8 58L28 50V74L12 86Z", "ACC")
    + plate("M36 72H52L47 98H30Z", "ACC")
    + plate("M66 55H86V71H66Z", COPPER)
    + edge("M72 52V74M80 52V74", INK, 4)
    + plate("M24 46H68V78H24Z", STEEL)
    + edge("M29 51H63", LIGHT, 4)
    + plate("M32 58H62V69H32Z", INK, 0) + flare("M34 60H60V67H34Z", WHITE)
    + plate("M34 34H60V46H34Z", DARK)
    + plate("M92 54L98 63L92 72H88V54Z", "ACC", 3)
    + plate("M102 51L108 63L102 75H98L103 63L98 51Z", "ACC", 3)
    + flare("M111 40L124 63L111 86H105L114 63L105 40Z", WHITE), -20), 0.92, -1, 0)

# Goggles that hold the target at a sprint.
STRIDER = shrink(turn(
    plate("M12 44L30 38V72L12 66Z", DARK) + plate("M116 44L98 38V72L116 66Z", DARK)
    + plate("M22 40L34 28H94L106 40V66L92 84H78L68 70H60L50 84H36L22 66Z", STEEL)
    + edge("M28 42L37 33H88", LIGHT, 4)
    + plate("M31 45L39 39H58V62L48 76H40L31 63Z", "ACC", 3)
    + plate("M97 45L89 39H70V62L80 76H88L97 63Z", "ACC", 3)
    + paint("M35 47L41 43H50L37 61Z", WHITE)
    + light("M84 46V66M74 56H93")
    + edge("M14 92H76M26 105H98", INK, 13) + edge("M14 92H76M26 105H98", "ACC", 6)
    + edge("M56 92H76M72 105H98", WHITE, 6), -9), 0.95, 0, 0)

# ---- Shared

# Everything but the wing has been cut away.
ULTRALIGHT = shrink(turn(
    edge("M10 92H26M14 104H34", "ACC", 5)
    + plate("M52 62L8 24L40 32L22 10L64 34Z", "ACC")
    + paint("M52 54L22 30L46 38L34 20L60 40Z", WHITE)
    + plate("M52 22H84L80 56L104 74L112 92H44L46 66Z", STEEL)
    + paint("M57 27H66L58 60L54 88H49L51 66Z", LIGHT)
    + paint("M67 40L77 34L74 54L64 58ZM61 68L74 62L86 72L62 84ZM76 84L92 77L100 84Z", INK)
    + plate("M40 90H114L108 101H46Z", "ACC")
    + flare("M44 101L30 116L60 104ZM86 101L76 116L102 104Z", WHITE), -8), 0.9, 4, 0)

V3 = {
    "amplifier_array": AMPLIFIER, "chrono_charm": SPINDLE, "clarity_relay": CLARITY,
    "coolant_halo": COOLANT, "couriers_halo": COURIER, "focus_greaves": VECTOR,
    "harmonic_conduit": CONDUIT, "lifeline_rig": LIFELINE, "mender_pylon": PYLON,
    "overflow_vessel": VESSEL, "quarantine_field": QUARANTINE, "resonant_chime": CHIME,
    "sanctum_lens": SANCTUM, "starlight_censer": CENSER, "stasis_projector": STASIS,
    "arc_cartridge": CARTRIDGE, "blazing_codex": SINGULARITY, "codito_cloak": CODITO,
    "drain_prism": PRISM, "fracture_emitter": FRACTURE, "hardlight_cocoon": COCOON,
    "ion_lance": LANCE, "nebula_veil": VEIL, "overcharge_greaves": OVERCHARGE,
    "pulsar_focus": PULSAR, "pyre_matrix": PYRE, "scorch_mantle": SCORCH,
    "signal_jammer": JAMMER, "thermite_codex": THERMITE, "umbral_lens": UMBRAL,
    "void_siphon": SIPHON, "wake_coil": WAKE, "wellspring_orb": FUSION,
    "zenith_orb": ZENITH, "zerus_blade": ZERUS,
    "arc_driver": DRIVER, "burst_capacitor": CAPACITOR, "crimson_scope": CRIMSON,
    "deadeye_scope": DEADEYE, "dielectric_scope": DIELECTRIC, "fleet_greaves": STRAFE,
    "grinder_rounds": GRINDER, "hairtrigger_carbine": HAIRTRIGGER, "hullbreaker_lance": HULLBREAKER,
    "lifeline_tracer": TRACER, "overclock_rail": OVERCLOCK, "ricochet_coilgun": RICOCHET,
    "shardglass_repeater": SHARDGLASS, "spin_up_barrel": SPINUP, "storm_bow": REPEATER,
    "strider_optics": STRIDER, "ultralight_thrusters": ULTRALIGHT,
}
