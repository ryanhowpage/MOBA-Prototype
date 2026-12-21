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

# A frosted coolant ring sheds one cold drop.
COOLANT = (
    tube(disc(64, 48, 40, 23), "ACC", 17)
    + edge("M27 40Q38 21 64 20Q82 20 93 28", WHITE, 4)
    + edge("M30 61Q44 76 70 75", ROSE, 5)
    + plate("M16 46Q17 32 30 26L37 34L44 27L48 40L38 42L36 54L28 50L24 62Z", LIGHT, 3)
    + plate("M112 48Q112 64 96 70L92 62L84 72L80 60L92 56L94 46L102 50Z", LIGHT, 3)
    + plate("M62 66L78 91A18 18 0 1 1 46 91Z", LIGHT)
    + paint("M62 76L73 94A12 12 0 0 1 60 110Q70 98 62 76Z", "#7fc4e8")
    + edge("M52 97Q52 104 57 107", WHITE, 4)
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
    light("M20 32Q10 50 20 68M108 32Q118 50 108 68")
    + plate("M56 72H72L70 113H58Z", "ACC")
    + edge("M62 88V107", WHITE, 4)
    + tube("M44 21V48Q44 70 64 70Q84 70 84 48V21", STEEL, 15)
    + edge("M40 20V48Q41 60 49 67", LIGHT, 4)
    + plate("M50 70H78V83H50Z", "ACC"), 8), 0.93)

# Crossed chest straps, a waist belt and a medic buckle.
LIFELINE = (
    tube("M27 24L99 98M101 24L29 98", "ACC", 15)
    + edge("M27 20L52 46M97 24L78 43", WHITE, 4)
    + edge("M80 74L98 92M46 80L32 94", ROSE, 5)
    + plate("M16 92H112V109H16Z", DARK)
    + edge("M22 97H106", STEEL, 3)
    + plate("M54 88H74V113H54Z", STEEL)
    + plate("M17 26L30 13L42 25L29 38ZM111 26L98 13L86 25L99 38Z", STEEL)
    + plate("M53 43H75L81 49V71L75 77H53L47 71V49Z", STEEL)
    + paint("M55 48H64V72H55L52 69V51Z", LIGHT)
    + flare(plus(64, 60, 12, 5), "ACC") + paint(plus(64, 60, 10, 3), WHITE)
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

# One drop of what it took runs out of the glass.
PRISM = (
    plate("M64 11L114 94H14Z", "ACC")
    + paint("M62 20V38L36 80L24 88Z", WHITE)
    + paint("M66 20V38L92 80L104 88Z", ROSE)
    + plate("M64 38L90 80H38Z", LIGHT, 3)
    + paint("M64 42L87 79H64Z", "ACC")
    + plate("M64 72L77 93A15 15 0 1 1 51 93Z", WHITE)
    + paint("M66 81L74 95A11 11 0 0 1 63 109Q71 97 66 81Z", "ACC")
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

# A long shaft that ends in a blade of charge.
LANCE = turn(
    plate("M57 92H71V122H57Z", DARK)
    + edge("M59 103H69M59 112H69", "ACC", 4)
    + plate("M53 118H75L70 130H58Z", STEEL)
    + plate("M64 -8L75 84H53Z", STEEL)
    + paint("M63 8L62 80H56Z", LIGHT)
    + plate("M64 -8L70 44L64 52L58 44Z", "ACC", 3)
    + flare("M64 2L67 42L64 46L61 42Z", WHITE)
    + plate("M40 98Q42 78 64 74Q86 78 88 98L64 91Z", "ACC")
    + edge("M47 90Q50 82 61 80", WHITE, 4), 42)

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

# A short shoulder mantle, clasped with a live flame.
SCORCH = (
    plate("M42 22Q64 12 86 22L80 48H48Z", DARK)
    + plate("M44 20L64 58L84 20Q112 30 115 68L101 94L85 84L64 113L43 84L27 94L13 68Q16 30 44 20Z", "ACC")
    + paint("M40 27L45 37Q31 46 28 66L21 68Q22 38 40 27Z", WHITE)
    + paint("M89 29Q104 38 109 66L100 85L87 77Q86 62 75 54Z", ROSE)
    + edge("M17 68L29 83L42 73L64 100L86 73L99 83L111 68", INK, 12)
    + edge("M17 68L29 83L42 73L64 100L86 73L99 83L111 68", STEEL, 5)
    + plate("M66 22Q90 46 84 66Q80 82 64 83Q46 81 44 65Q43 53 53 44Q54 52 59 53Q56 36 66 22Z", COPPER)
    + flare("M66 48Q77 58 74 68Q71 76 64 76Q54 74 54 65Q55 58 59 56Q61 60 64 60Q63 54 66 48Z", "#fff0b0")
)

# The repair signal goes in whole and comes out in pieces.
JAMMER = (
    plate("M18 15L36 13L44 50H30ZM110 15L92 13L84 50H98Z", STEEL)
    + paint("M24 19L31 18L38 46H33ZM97 18L103 19L95 46H91Z", LIGHT)
    + plate("M14 42H114V110H14Z", "ACC")
    + edge("M20 47H106", WHITE, 3)
    + plate("M22 52H106V98H22Z", INK, 0)
    + edge("M28 76H36L44 60L52 90L58 74", WHITE, 7)
    + light("M28 76H36L44 60L52 90L58 74")
    + edge("M68 63L73 86M82 88L87 67M95 62L100 79", ROSE, 8)
    + edge("M24 104H40M88 104H104", INK, 4)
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

# A fat coil kicks up a wave to ride.
WAKE = (
    plate("M54 112Q56 66 82 52Q108 42 115 66Q116 78 107 82Q107 68 96 70Q84 76 92 92Q100 102 115 106V113H54Z", "ACC")
    + edge("M70 92Q74 66 92 58Q104 56 108 66", WHITE, 5)
    + edge("M80 106Q74 92 78 82", ROSE, 5)
    + plate("M28 14H60V110H28Z", DARK)
    + "".join(edge(f"M23 {y + 5}L65 {y - 5}", INK, 18) + edge(f"M23 {y + 5}L65 {y - 5}", COPPER, 11)
              + edge(f"M22 {y + 2}L36 {y - 1}", "#ffe2bb", 4) for y in (33, 52, 71, 90))
    + plate("M22 12H66V24H22ZM18 101H70V114H18Z", STEEL)
    + edge("M27 16H56M24 106H58", LIGHT)
)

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

# A whole sword of charge, with the bolt still in it.
ZERUS = shrink(turn(
    plate("M64 -6L82 18V84H46V18Z", "ACC")
    + paint("M62 5L51 20V80H60V60Z", WHITE)
    + paint("M69 7L77 20V80H70Z", ROSE)
    + plate("M71 14L53 46H63L56 76L77 38H67L75 14Z", WHITE, 4)
    + plate("M24 78L46 82H82L104 78L98 96H30Z", STEEL)
    + edge("M34 87H88", LIGHT, 3)
    + plate("M56 96H72V116H56Z", DARK)
    + edge("M60 102H68M60 109H68", "ACC", 3)
    + plate("M64 112L74 121L64 131L54 121Z", "ACC", 3), -40), 0.95)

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

# Ceramic rings keep stray charge off a long rifle scope.
DIELECTRIC = shrink(turn(
    plate("M44 78H56V98H44ZM66 78H78V98H66Z", DARK)
    + plate("M54 28H74V48H54Z", "ACC") + edge("M61 34V42M68 34V42", INK, 3)
    + plate("M6 42H24L32 50V76L24 84H6Z", "ACC")
    + edge("M12 48V78", WHITE, 4)
    + plate("M30 48H92V78H30Z", STEEL)
    + edge("M34 54H88", LIGHT, 5)
    + plate("M88 48L100 38H122V88H100L88 78Z", STEEL)
    + edge("M101 44H116", LIGHT, 4)
    + plate("M112 38H122V88H112Z", "ACC", 3)
    + plate("M36 42H45V84H36ZM54 42H63V84H54ZM72 42H81V84H72Z", WHITE)
    + paint("M41 60H43V82H41ZM59 60H61V82H59ZM77 60H79V82H77Z", "#b4ab8a"), -20), 0.88)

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

# Two rounds with teeth that keep cutting.
GRINDER = mirror(
    plate("M22 72H56V106H22Z", COPPER)
    + paint("M27 76H35V103H27Z", "#ffd29b") + paint("M48 76H53V103H48Z", "#a85524")
    + plate("M18 103H60V115H18Z", COPPER)
    + plate("M39 10L49 28L45 30L55 45L50 47L60 64H18L28 47L23 45L33 30L29 28Z", STEEL)
    + paint("M38 20L34 28L38 30L29 45L34 47L26 60H37Z", LIGHT)
    + plate("M20 62H58V75H20Z", "ACC")
    + edge("M26 67H42", WHITE, 3)
)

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

# A long lance with a head made for splitting plate.
HULLBREAKER = turn(
    plate("M57 40H71V126H57Z", STEEL)
    + edge("M61 60V122", LIGHT, 3)
    + edge("M57 98H71M57 109H71", INK, 12) + edge("M58 98H70M58 109H70", COPPER, 7)
    + plate("M53 120H75L71 131H57Z", DARK)
    + plate("M64 -6L87 30L75 33L84 49L64 59L44 49L53 33L41 30Z", "ACC")
    + paint("M62 6L49 26L59 29L51 46L62 52Z", WHITE)
    + paint("M67 7L79 26L69 29L77 46L67 51Z", ROSE)
    + plate("M54 56H74V67H54Z", DARK), 42)

# The tracer's tail is your own heartbeat.
TRACER = turn(
    edge("M8 74H28L37 48L50 98L61 66H72", INK, 17)
    + edge("M8 74H28L37 48L50 98L61 66H72", "ACC", 9)
    + light("M10 74H28L37 48L50 98L61 66H72")
    + plate("M66 50H88V84H66Z", COPPER)
    + paint("M69 54H85V62H69Z", "#ffd29b")
    + plate("M86 50Q112 53 122 67Q112 81 86 84Z", STEEL)
    + paint("M90 55Q106 57 113 65H90Z", LIGHT), -16)

# Both rails run white hot along the whole gun.
OVERCLOCK = shrink(turn(
    plate("M126 50L106 46V74L122 86Z", "ACC")
    + edge("M119 54L111 52", WHITE, 3)
    + plate("M88 74H105L113 104H94Z", "ACC")
    + edge("M95 80L101 99", WHITE, 3)
    + plate("M4 41H78V54H4ZM4 66H78V79H4Z", HOT)
    + flare("M8 45H74V50H8ZM8 70H74V75H8Z", WHITE)
    + plate("M66 36H110V84H66Z", STEEL)
    + edge("M72 42H104", LIGHT, 4)
    + plate("M78 51H100V69H78Z", INK, 0) + flare("M81 55H97V65H81Z", HOT), 26), 0.94)

# A whole coilgun, and the shot that did not stop at one target.
RICOCHET = (
    turn(
        plate("M20 84H40L32 113H12Z", "ACC")
        + edge("M26 90L20 107", WHITE, 3)
        + tube("M42 88Q42 99 52 99Q60 98 60 88", DARK, 4)
        + plate("M10 60H50V88H10Z", STEEL)
        + edge("M16 66H44", LIGHT, 4)
        + plate("M46 66H98V82H46Z", DARK)
        + edge("M57 62V86M70 62V86M83 62V86", INK, 16) + edge("M57 63V85M70 63V85M83 63V85", COPPER, 9)
        + edge("M55 64V71M68 64V71M81 64V71", "#ffe2bb", 3), -8, 56, 76)
    + tube("M100 60L110 50L82 32", "ACC", 6)
    + plate("M60 18L88 21L77 43Z", "ACC")
    + paint("M67 22L82 24L76 34Z", WHITE)
)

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
    "spin_up_barrel": SPINUP, "storm_bow": REPEATER,
    "strider_optics": STRIDER, "ultralight_thrusters": ULTRALIGHT,
}
