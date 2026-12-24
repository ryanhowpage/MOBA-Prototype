"""Starters, consumables, components and advanced items."""

RUST = "#8f4a1f"
GLASS = "#1a2536"


def coil(x0, x1, ys, slant=6):
    d = "".join(f"M{x0} {y + slant}L{x1} {y}" for y in ys)
    return edge(d, INK, 14) + edge(d, COPPER, 8) + edge("".join(f"M{x0 + 3} {y + slant - 2}L{(x0 + x1) // 2} {y + slant / 2 - 2}" for y in ys), "#ffd9a8", 2.5)


# ---- Knives and blades. Each has its own outline and lean.
IRON_EDGE = turn(
    plate("M52 80V32L62 8L80 26V80Z", "#b9c7d2")
    + paint("M55 77V34L63 16L67 21V77Z", LIGHT)
    + paint("M71 77V25L77 29V77Z", "ACC")
    + plate("M42 78H88V88H42Z", DARK)
    + plate("M56 88H76L74 116H58Z", "ACC")
    + edge("M59 96H74M60 105H73", INK, 3.5)
    + light("M38 62V30M94 62V38"), 38)

BREACH_KNIFE = turn(
    plate("M42 82V34L64 4L86 24V82Z", STEEL) + paint("M47 78V36L62 14V78Z", LIGHT)
    + plate("M86 34L78 40L86 47L78 54L86 61L78 68L86 74V82H92V30Z", DARK, 3)
    + plate("M36 80H92V92H36Z", "ACC") + plate("M52 92H76V122H52Z", DARK) + plate("M57 98H71V114H57Z", "ACC", 3), 40, 0, 0, 0.98)

TEMPO_KNIFE = (
    edge("M18 46L30 58L18 70M34 40L48 54L34 68", INK, 13) + edge("M18 46L30 58L18 70M34 40L48 54L34 68", "ACC", 7)
    + turn(plate("M52 82Q46 56 58 40Q66 26 86 16Q92 42 84 60Q80 72 80 82Z", STEEL)
           + paint("M57 78Q52 57 63 43Q70 32 82 24Q70 44 68 78Z", LIGHT)
           + plate("M44 80H88V90H44Z", "ACC")
           + plate("M57 90H76L80 112H62Z", DARK)
           + light("M50 85H82"), 24, 10, 0))

CHARGED_EDGE = turn(
    plate("M53 78V26L64 8L75 26V78Z", "#b9c7d2")
    + paint("M57 76V28L64 16V76Z", LIGHT)
    + light("M85 24L78 37L86 43L78 56L86 63")
    + plate("M38 70L48 78H80L90 70V84L82 90H46L38 84Z", DARK)
    + plate("M52 88H76V112H52Z", "ACC")
    + plate("M58 111H70V118H58Z", STEEL, 3)
    + paint("M57 93H71V98H57ZM57 102H71V107H57Z", WHITE), 45)

ARC_CUTTER = turn(
    plate("M46 84V32L64 2L82 32V84Z", STEEL) + paint("M51 80V34L62 14V80Z", LIGHT)
    + edge("M72 24L60 42L74 52L60 74", INK, 11) + edge("M72 24L60 42L74 52L60 74", "ACC", 6)
    + plate("M34 82H94V94H34Z", "ACC") + plate("M54 94H74V122H54Z", DARK), 40, 0, 0, 0.98)

SIPHON = (
    turn(plate("M58 10H70V22H58Z", STEEL, 3) + plate("M46 18H82V28H46Z", DARK)
         + plate("M48 28H80V72H48Z", GLASS)
         + paint("M52 42H76V68H52Z", "ACC") + paint("M52 42H59V68H52Z", WHITE)
         + edge("M68 36H76M68 48H76M68 60H76", INK, 3)
         + plate("M46 70H82L72 82H56Z", STEEL)
         + plate("M60 82H68L66 112L64 120L62 112Z", LIGHT, 3), 45, 4, -4)
    + drop(98, 88, 0.95) + drop(74, 105, 0.6))

SLUG = turn(
    plate("M36 58Q36 26 64 4Q92 26 92 58V80H36Z", STEEL) + paint("M41 58Q42 32 62 13V76H41Z", LIGHT)
    + plate("M32 76H96V92H32Z", "ACC") + plate("M36 90H92V116H36Z", COPPER) + paint("M41 95H54V111H41Z", "#ffd9a8")
    + edge("M36 103H92", INK, 4), 45, 0, 0, 0.98)

# ---- Repair and tempo.
CARE_MATRIX = (
    plate("M64 14L108 39V89L64 114L20 89V39Z", "ACC")
    + plate("M64 30L94 47V81L64 98L34 81V47Z", GLASS)
    + paint("M64 20L98 39L92 42L64 26L30 45V80L25 84V42Z", WHITE)
    + cross(64, 64, 25)
    + "".join(disc(x, y, 8, STEEL, 3) for x, y in ((64, 18), (103, 86), (25, 86))))

COOLANT = (
    '<path d="M84 29A41 41 0 1 1 44 29" fill="none" stroke="#080e17" stroke-width="25" stroke-linecap="round"/>'
    '<path d="M84 29A41 41 0 1 1 44 29" fill="none" stroke="#9eafbc" stroke-width="16"/>'
    '<path d="M32 38A41 41 0 0 0 29 86" fill="none" stroke="#e1edf0" stroke-width="5" stroke-linecap="round"/>'
    + plate("M35 18H53V40H35ZM75 18H93V40H75Z", DARK)
    + plate("M53 21H75V36H53Z", "ACC", 3)
    + drop(64, 68, 1.35))

TEMPO_CHIP = turn(
    edge("M42 14V28M64 14V28M86 14V28M42 100V114M64 100V114M86 100V114M14 42H28M14 64H28M14 86H28M100 42H114M100 64H114M100 86H114", INK, 13)
    + edge("M42 16V28M64 16V28M86 16V28M42 100V112M64 100V112M86 100V112M16 42H28M16 64H28M16 86H28M100 42H112M100 64H112M100 86H112", COPPER, 7)
    + plate("M26 26H102V102H26Z", "ACC")
    + plate("M36 36H92V92H36Z", DARK, 3)
    + edge("M47 48L63 64L47 80M66 48L82 64L66 80", WHITE, 8), 0, s=0.92)

PRISM = (
    edge("M14 88L48 74", WHITE, 7)
    + edge("M80 62L112 44M82 72L114 68M84 82L112 92", "ACC", 7)
    + plate("M64 16L104 104H24Z", "ACC")
    + paint("M64 26L68 98H32Z", WHITE)
    + paint("M66 30L97 99H72Z", "#8d3b63")
    + cross(64, 78, 17))

SATCHEL = (
    '<path d="M38 48Q38 18 64 18Q90 18 90 48" fill="none" stroke="#080e17" stroke-width="17"/>'
    '<path d="M38 48Q38 18 64 18Q90 18 90 48" fill="none" stroke="#9eafbc" stroke-width="9"/>'
    + plate("M18 46H110L104 108H24Z", "ACC")
    + plate("M18 42H110V66L86 76H42L18 66Z", DARK)
    + edge("M25 49H102", STEEL, 4)
    + plate("M44 58H84V98H44Z", WHITE)
    + cross(64, 78, 15, "ACC"))

# ---- Cells and power.
FLUX_CELL = (
    plate("M50 14H78V28H50Z", STEEL)
    + plate("M38 26H90L98 36V104L90 114H38L30 104V36Z", DARK)
    + plate("M40 42H88V98H40Z", "ACC", 3)
    + edge("M39 34H78", LIGHT, 4)
    + bolt(64, 70, 1.25))

CHARGE_CELL = (
    plate("M98 50H113V78H98Z", STEEL)
    + plate("M16 36H100V92H16Z", STEEL)
    + plate("M26 46H90V82H26Z", GLASS, 3)
    + paint("M31 51H45V77H31ZM51 51H65V77H51ZM71 51H85V77H71Z", "ACC")
    + paint("M31 51H45V57H31ZM51 51H65V57H51ZM71 51H85V57H71Z", WHITE)
    + edge("M21 41H94", LIGHT, 3))

VITAL_CELL = (
    plate("M46 8H82V24H46Z", DARK) + plate("M28 20H100V116H28Z", "ACC") + paint("M33 25H43V111H33Z", WHITE)
    + plate("M28 32H100V104H28Z", DARK, 3) + heart(64, 69, 0.78, WHITE))

GALVANIC = (
    plate("M60 12L84 34L78 60L92 78L66 116L42 88L48 62L36 42Z", "ACC")
    + paint("M60 20L62 52L52 64L58 100L47 86L54 62L42 43Z", WHITE)
    + paint("M66 24L78 36L72 60L86 78L68 104L64 66Z", "#1f7a71")
    + plate("M34 66L94 48L97 60L37 78Z", COPPER)
    + plate("M36 86L94 70L96 81L42 97Z", COPPER)
    + light("M24 38L16 50L26 52L18 64M102 92L112 82L104 80L112 68"))

FLUX_BATTERY = (
    plate("M28 18H50V32H28ZM78 18H100V32H78Z", STEEL)
    + plate("M16 30H112V106H16Z", DARK)
    + plate("M24 40H60V96H24Z", "ACC", 3) + plate("M68 40H104V96H68Z", GLASS, 3)
    + bolt(42, 68, 1.05)
    + paint("M74 46H98V56H74ZM74 63H98V73H74ZM74 80H98V90H74Z", "ACC")
    + edge("M21 35H104", LIGHT, 3))

FOCUS_MATRIX = (
    edge("M30 30L42 42M98 30L86 42M30 98L42 86M98 98L86 86", INK, 15)
    + edge("M30 30L42 42M98 30L86 42M30 98L42 86M98 98L86 86", COPPER, 8)
    + plate("M64 13L115 64L64 115L13 64Z", "ACC")
    + plate("M64 30L98 64L64 98L30 64Z", GLASS, 3)
    + paint("M64 20L68 24L28 64L20 64Z", WHITE)
    + bolt(64, 64, 1.35))

REACTOR_LOOP = (
    '<path d="M35 66A46 17 -18 0 1 97 44" fill="none" stroke="#080e17" stroke-width="16"/>'
    '<path d="M35 66A46 17 -18 0 1 97 44" fill="none" stroke="#394655" stroke-width="9"/>'
    + plate("M52 16H76V28H52Z", STEEL)
    + plate("M42 26H86V102L78 112H50L42 102Z", "ACC")
    + paint("M48 33H58V100H52L48 96Z", WHITE)
    + '<path d="M34 58C4 78 14 96 54 87C98 77 126 52 108 42" fill="none" stroke="#080e17" stroke-width="20" stroke-linecap="round"/>'
    '<path d="M34 58C4 78 14 96 54 87C98 77 126 52 108 42" fill="none" stroke="#9eafbc" stroke-width="12" stroke-linecap="round"/>'
    + light("M26 72C22 84 40 84 56 80C80 74 98 64 106 53"))

FILAMENT = (
    plate("M64 13C94 13 106 36 98 56C94 68 84 74 82 86H46C44 74 34 68 30 56C22 36 34 13 64 13Z", GLASS)
    + edge("M38 34Q44 22 58 20", WHITE, 4)
    + light("M54 84V58Q42 50 48 42Q56 36 60 48Q64 62 68 48Q72 36 80 42Q86 50 74 58V84")
    + plate("M44 84H84V94H44ZM48 94H80V104H48Z", STEEL, 3)
    + plate("M56 104H72V114H56Z", COPPER, 3))

IGNITER = (
    plate("M44 10H84V26H44Z", COPPER) + plate("M26 22H102V114H26Z", STEEL) + paint("M31 27H44V109H31Z", LIGHT)
    + plate("M46 34H92V104H46Z", GLASS, 3)
    + plate("M70 36Q72 52 84 62Q92 76 84 90Q78 100 68 100Q54 98 52 84Q52 72 60 66Q62 74 66 74Q64 54 70 36Z", COPPER, 3)
    + paint("M69 70Q71 78 77 82Q78 94 68 95Q58 93 60 82Q66 84 69 70Z", WHITE))

OVERLOAD = (
    plate("M34 16H72V30H34ZM34 98H72V112H34Z", STEEL)
    + plate("M42 30H64V98H42Z", DARK)
    + coil(32, 74, (36, 51, 66, 81))
    + plate("M94 16L74 58H90L78 108L114 48H98L110 16Z", "ACC")
    + paint("M96 22L82 53H97L88 84L106 53H91L103 22Z", WHITE))

LENS = (
    paint("M14 40L58 28V100L14 88Z", "#5b2a75") + edge("M16 40L58 28M16 88L58 100", "ACC", 4)
    + light("M74 64H112")
    + paint("M70 34L108 64L70 94Z", "ACC")
    + plate("M62 14Q88 36 88 64Q88 92 62 114Q38 92 38 64Q38 36 62 14Z", STEEL)
    + plate("M62 28Q78 44 78 64Q78 84 62 100Q48 84 48 64Q48 44 62 28Z", "ACC", 3)
    + paint("M60 36Q52 48 52 64Q52 74 56 82Q60 60 66 42Z", WHITE))

AMPOULE = (
    plate("M50 14H78V28H50Z", COPPER)
    + plate("M54 28H74V44Q102 54 102 80Q102 113 64 113Q26 113 26 80Q26 54 54 44Z", GLASS)
    + paint("M32 76Q48 66 64 76T96 76Q98 107 64 107Q30 107 32 76Z", "ACC")
    + edge("M34 75Q48 66 64 76T94 75", WHITE, 4)
    + edge("M59 34V47Q38 54 34 66", LIGHT, 4)
    + bolt(64, 90, 0.85))

DATAPAD = (
    turn(plate("M30 14H98V114H30Z", STEEL)
         + plate("M38 26H90V90H38Z", GLASS, 3)
         + edge("M35 19H90", LIGHT, 3)
         + light("M46 38H70M46 50H80")
         + plate("M50 60H78V82H50Z", "ACC", 3)
         + dot(64, 102, 5, INK), -9, -6, 0)
    + turn(plate("M58 30H72V92L65 108L58 92Z", "ACC", 3.5) + paint("M61 34H65V90H61Z", WHITE), 32, 32, 16, 0.85))

LEECH_COIL = (
    plate("M40 8H88V22H40ZM40 104H88V118H40Z", STEEL) + plate("M54 20H74V106H54Z", DARK)
    + "".join(edge(f"M36 {y + 8}L92 {y}", INK, 17) + edge(f"M36 {y + 8}L92 {y}", COPPER, 10) for y in (30, 48, 66, 84))
    + edge("M40 34L58 31M40 52L58 49M40 70L58 67M40 88L58 85", "#ffd9a8", 3)
    + drop(88, 82, 1.5))

# ---- Marksman gear.
AUTOLOADER = (
    turn("".join(plate(f"M32 {y}H78Q96 {y + 2} 102 {y + 9}Q96 {y + 16} 78 {y + 18}H32Z", COPPER, 3) + paint(f"M36 {y + 3}H76L84 {y + 7}H36Z", "#ffd9a8")
                 for y in (14, 36))
         + plate("M24 58H100L96 114H28Z", STEEL) + paint("M29 62H46L45 110H33Z", LIGHT)
         + plate("M56 68H90L88 104H57Z", DARK, 3)
         + edge("M62 88L73 76L84 88M63 100L73 90L83 100", "ACC", 6), 12))

ROUNDS = (
    "".join(plate(f"M{x} 54Q{x} 28 {x + 17} 14Q{x + 34} 28 {x + 34} 54Z", STEEL) + paint(f"M{x + 5} 51Q{x + 6} 32 {x + 16} 21V51Z", LIGHT)
            + plate(f"M{x} 52H{x + 34}V100H{x}Z", COPPER) + paint(f"M{x + 5} 56H{x + 12}V96H{x + 5}Z", "#ffd9a8")
            + plate(f"M{x - 3} 98H{x + 37}V112H{x - 3}Z", RUST, 3) for x in (21, 73))
    + plate("M74 30L42 72H60L50 104L88 60H69L82 30Z", "ACC") + paint("M73 35L52 67H66L59 88L79 64H63L76 35Z", WHITE))

GLOVES = (
    plate("M34 62V32Q34 24 42 24Q49 24 49 32V20Q49 13 57 13Q65 13 65 20V18Q65 12 73 12Q81 12 81 20V28Q81 22 89 22Q97 22 97 31V72L88 90H44L18 64Q14 56 21 52Q27 49 34 56Z", "ACC")
    + edge("M49 32V52M65 22V52M81 28V52", INK, 4)
    + paint("M38 34Q38 28 43 28V56H38ZM53 21Q53 17 58 17V46H53Z", WHITE)
    + plate("M46 58H88L84 82H50Z", DARK, 3)
    + disc(67, 69, 9, COPPER, 3) + dot(67, 69, 3.5, INK)
    + plate("M40 88H92V112H40Z", STEEL) + edge("M46 95H86", LIGHT, 4) + light("M50 104H82"))

TARGETING = (
    edge("M64 12V32M64 96V116M12 64H32M96 64H116", INK, 15) + edge("M64 14V32M64 96V114M14 64H32M96 64H114", STEEL, 8)
    + disc(64, 64, 41, STEEL) + disc(64, 64, 31, "#263a1c", 3)
    + paint("M39 64A25 25 0 0 1 64 39V48A16 16 0 0 0 48 64Z", WHITE)
    + edge("M64 38A26 26 0 0 1 90 64M64 90A26 26 0 0 1 38 66", "ACC", 6)
    + plate("M64 50L78 64L64 78L50 64Z", "#ff6a3d", 3))

SIDEARM = turn(
    plate("M46 66H74L66 108H38Z", DARK)
    + edge("M50 78H64M48 89H61M46 100H59", "ACC", 5)
    + edge("M74 68Q92 72 88 58", INK, 11) + edge("M74 68Q92 72 88 58", STEEL, 5)
    + plate("M22 36L30 28H104V34H114V52H104V62H34L22 58Z", STEEL)
    + paint("M27 38L32 33H100V41H27Z", LIGHT)
    + plate("M46 47H92V58H46Z", "ACC", 3)
    + plate("M88 20H100V29H88Z", DARK, 3), -12, 0, 2)

# ---- Fins, core and plating.
TRIM_FINS = (
    edge("M14 34H42M14 52H34M14 70H28", WHITE, 6)
    + plate("M36 90Q48 42 104 14Q90 48 94 90Z", "ACC")
    + paint("M44 86Q54 50 92 25Q66 52 62 86Z", WHITE)
    + edge("M76 84Q74 60 84 42", "#8b7f63", 5)
    + plate("M22 88H112V106H22Z", STEEL)
    + dot(36, 97, 4.5, INK) + dot(64, 97, 4.5, INK) + dot(98, 97, 4.5, INK))

FORGE = (
    plate("M16 72H98Q112 72 114 66V80Q98 90 82 90V98H94V112H34V98H46V90Q24 90 16 72Z", STEEL)
    + edge("M24 77H98", LIGHT, 4)
    + plate("M64 12L88 26V52L64 66L40 52V26Z", COPPER)
    + paint("M64 18L82 28L64 39L46 28Z", WHITE)
    + paint("M45 34L61 43V59L45 50Z", "#ffd27a")
    + light("M22 24L30 34M16 48H28M106 24L98 34M112 48H100"))

HULL_MESH = (
    plate("M40 14H102L114 26V88L102 100H40L28 88V26Z", STEEL)
    + edge("M42 20H99", LIGHT, 4)
    + plate("M26 28H88L100 40V102L88 114H26L14 102V40Z", "ACC")
    + paint("M28 33H85L88 37H31L20 47V99L18 97V43Z", WHITE)
    + "".join(dot(x, y, 4.5, INK) for x, y in ((28, 45), (86, 45), (28, 98), (86, 98)))
    + heart(57, 74, 0.86, WHITE))

FLAK_VEST = (
    plate("M34 16H50Q52 34 64 36Q76 34 78 16H94L100 48Q94 58 104 66V110H24V66Q34 58 28 48Z", "ACC")
    + paint("M39 21H46Q48 36 60 41V46H33Z", WHITE)
    + "".join(plate(f"M{x} {y}H{x + 30}V{y + 21}H{x}Z", DARK, 3) + edge(f"M{x + 5} {y + 6}H{x + 24}", STEEL, 3)
              for x in (31, 67) for y in (55, 82))
    + edge("M64 40V108", INK, 5))

INJECTOR = turn(
    plate("M52 12H76V26H52Z", COPPER)
    + plate("M42 24H86V38H42Z", STEEL)
    + plate("M44 38H84V92L74 102H54L44 92Z", "ACC")
    + paint("M48 42H55V94L48 89Z", WHITE)
    + cross(66, 64, 15)
    + plate("M57 102H71V110H57Z", STEEL, 3)
    + edge("M64 110V118", LIGHT, 4), 22)

LINER = (
    plate("M44 18H84L112 38L104 72L88 68V110H40V68L24 72L16 38Z", "ACC")
    + paint("M46 23L64 32V44L45 34L24 46L21 41Z", WHITE)
    + edge("M44 50L84 78M44 74L84 102M84 50L44 78M84 74L44 102", "#1c6a3c", 4)
    + plate("M48 14H80L72 32H56Z", DARK)
    + bolt(64, 70, 1.35))

DISC = (
    disc(58, 66, 44, "ACC") + disc(58, 66, 32, DARK, 3)
    + edge("M22 54A38 38 0 0 1 58 28", WHITE, 6)
    + edge("M58 38V50M58 82V94M30 66H42M74 66H86", STEEL, 7)
    + disc(58, 66, 14, WHITE) + dot(58, 66, 6, "#2f9b54")
    + plate("M88 40L98 12L101 28L115 24L105 38L116 48L100 47L94 58Z", WHITE, 3))

ION_MESH = (
    plate("M20 20H108V80L92 90L96 104L78 98L64 112L50 98L32 104L36 90L20 80Z", DARK)
    + edge("M38 24V92M90 24V92M24 38H104M24 82H104M55 24V100M73 24V100", STEEL, 6)
    + edge("M24 25H102", WHITE, 4)
    + heart(64, 60, 0.98, WHITE)
    + edge("M46 60H56L61 49L68 71L73 60H82", "#3b7bd1", 5))

WEAVE = (
    "".join(plate(f"M{x} 18H{x + 18}V110H{x}Z", STEEL, 3) for x in (22, 55, 88))
    + "".join(plate(f"M16 {y}H112V{y + 18}H16Z", "#dfe8f3", 3) for y in (24, 55, 86))
    + "".join(plate(f"M{x} {y}H{x + 18}V{y + 24}H{x}Z", STEEL, 3) + edge(f"M{x + 5} {y + 3}V{y + 20}", LIGHT, 3)
              for x, y in ((22, 21), (88, 21), (55, 52), (22, 83), (88, 83)))
    + bolt(64, 64, 1.7, "#7fc4ff"))


# ---- Vision and salvage.
def buoy(eye):
    return (plate("M56 14H72V30H56Z", STEEL, 3)
            + plate("M30 40L46 28H82L98 40V76L82 92H46L30 76Z", STEEL)
            + edge("M37 42L49 33H78", LIGHT, 4)
            + eye
            + plate("M22 88H106L94 104H76L64 114L52 104H34Z", DARK))


WARD = (edge("M22 30Q12 48 22 66M106 30Q116 48 106 66", INK, 12) + edge("M22 30Q12 48 22 66M106 30Q116 48 106 66", "ACC", 6)
        + buoy(plate("M36 60Q64 34 92 60Q64 86 36 60Z", WHITE, 3) + disc(64, 60, 11, "#3b7bd1", 3) + dot(61, 57, 3.5, WHITE)))

NULL_BUOY = (buoy(plate("M36 60Q64 34 92 60Q64 86 36 60Z", "#55606e", 3) + disc(64, 60, 11, DARK, 3))
             + edge("M22 22L106 98", INK, 19) + edge("M22 22L106 98", "#ff5a48", 11) + edge("M25 22L60 54", "#ffc1b5", 3))

FLARE = (
    plate("M84 12L90 30L108 22L101 40L118 47L100 54L106 72L89 63L78 78L73 60L55 62L67 47L55 32L74 34Z", "#ffd27a")
    + dot(85, 46, 10, WHITE)
    + turn(plate("M50 52H78V108H50Z", STEEL) + plate("M50 64H78V82H50Z", "#ff6a3d", 3) + paint("M54 56H60V104H54Z", LIGHT)
           + plate("M46 44H82V56H46Z", DARK) + plate("M46 104H82V114H46Z", DARK), 42, -15, 9, 0.86))

SALVAGE = (
    turn(plate("M56 60V38Q42 28 48 12L60 24H68L80 12Q86 28 72 38V60Z", STEEL) + edge("M61 38V58", LIGHT, 4), 24, 8, 2)
    + plate("M14 54H114V74H14Z", STEEL) + edge("M21 60H104", WHITE, 4)
    + plate("M20 74H108V110H20Z", DARK)
    + plate("M52 68H76V84H52Z", STEEL, 3)
    + disc(40, 42, 17, "#f2b926") + disc(40, 42, 9, "#ffe08a", 2.5))

SWEEPER = (
    edge("M80 80L106 106", INK, 25) + edge("M80 80L106 106", DARK, 16) + edge("M84 80L104 100", STEEL, 5)
    + disc(54, 54, 40, STEEL) + disc(54, 54, 29, "#23405f", 3)
    + edge("M31 46A25 25 0 0 1 48 30", WHITE, 5)
    + plate("M54 32L60 48L76 54L60 60L54 76L48 60L32 54L48 48Z", WHITE, 3))

V3 = {
    "iron_edge": IRON_EDGE, "breach_knife": BREACH_KNIFE, "tempo_knife": TEMPO_KNIFE, "charged_edge": CHARGED_EDGE,
    "duelists_blade": ARC_CUTTER, "leech_fang": SIPHON, "tungsten_slug": SLUG, "care_matrix": CARE_MATRIX,
    "coolant_loop": COOLANT, "focus_crystal": TEMPO_CHIP, "mending_prism": PRISM, "medic_satchel": SATCHEL,
    "amplifying_shard": FLUX_CELL, "sapphire_shard": CHARGE_CELL, "ruby_shard": VITAL_CELL, "galvanic_shard": GALVANIC,
    "flux_battery": FLUX_BATTERY, "focus_matrix": FOCUS_MATRIX, "reactor_loop": REACTOR_LOOP, "drain_filament": FILAMENT,
    "igniter_cell": IGNITER, "overload_coil": OVERLOAD, "phase_lens": LENS, "plasma_ampoule": AMPOULE,
    "apprentice_tome": DATAPAD, "leech_coil": LEECH_COIL,
    "autoloader": AUTOLOADER, "charged_rounds": ROUNDS,
    "quick_gloves": GLOVES, "targeting_lens": TARGETING, "recon_sidearm": SIDEARM, "trim_fins": TRIM_FINS,
    "forge_core": FORGE, "hull_mesh": HULL_MESH, "cloth_vest": FLAK_VEST, "nanogel_injector": INJECTOR,
    "insulated_liner": LINER, "iron_buckler": DISC, "ion_mesh": ION_MESH, "faraday_weave": WEAVE,
    "null_buoy": NULL_BUOY, "sweep_flare": FLARE, "pathfinders_pouch": SALVAGE,
    "scout_ward": WARD, "sweeper_lens": SWEEPER,
}
