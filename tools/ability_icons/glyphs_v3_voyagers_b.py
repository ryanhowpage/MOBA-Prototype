"""Shear, Drydock, Regolith, Breach, Bulkhead, Ballast, Salvor, Truss, Klaxon and Torque."""

HOT = "#ffb02e"
ORANGE = "#e87325"
RUST = "#8a4b30"
BROWN = "#7a5533"
OLIVE = "#66713f"
COAL = "#2c323d"
IVORY = "#e9e4d4"
TEAL = "#3f8186"
STEAM = "#dcefff"
SKY = "#7cc4ff"
RED = "#ff4242"
YELLOW = "#f2c230"


def line(d, color="ACC", width=8):
    """A stroke with its own ink outline."""
    return edge(d, INK, width + 7) + edge(d, color, width)


def jet(x, y, length, h, color="ACC"):
    """A burn that points left from (x, y)."""
    def f(n, h):
        return f"M{x} {y - h}Q{x - n * .5} {y - h * .9} {x - n} {y}Q{x - n * .5} {y + h * .9} {x} {y + h}Z"
    return plate(f(length, h), color, 3) + paint(f(length * .55, h * .5), "#ffffff")


def hazard(x, y, w, h, n, color=YELLOW):
    """A striped warning band."""
    s = w / n
    return (plate(f"M{x} {y}H{x + w}V{y + h}H{x}Z", color, 3)
            + "".join(paint(f"M{x + s * k + s * .5:.1f} {y + 1}H{x + s * k + s:.1f}L{x + s * k + s * .5:.1f} {y + h - 1}H{x + s * k:.1f}Z", INK) for k in range(n)))


def bolts(*p):
    return "".join(disc(x, y, 4, LIGHT, 2.5) for x, y in p)

# --- Shear

# The cutter's edge runs molten and drips.
MOLTEN_EDGE = (
    plate("M14 40H40V60H14Z", RUST) + edge("M20 44V56M28 44V56", HOT, 4)
    + plate("M44 58V72Q48 78 52 72V88Q57 96 62 88V70Q66 64 70 70V94Q76 104 82 94V68Q86 62 90 68Q96 72 98 62L116 40Z", "ACC")
    + edge("M57 66V84M76 62V90M92 58V64", "#ffffff", 4)
    + plate("M44 32H92L116 40L98 58H44Z", STEEL) + paint("M48 36H91L106 41H48Z", WHITE) + edge("M46 58H96", "ACC", 5)
    + plate("M36 26H48V68H36Z", COAL)
)

# A round saw blade at speed.
SPIN_CUT = (
    turn("".join(turn(plate("M52 24L68 8L76 24Z", STEEL), a) for a in range(0, 360, 36)) + disc(64, 64, 43, STEEL), 0, -3, -3)
    + edge("M30 52A33 33 0 0 1 56 28", WHITE, 6)
    + disc(61, 61, 21, "ACC") + disc(61, 61, 9, COAL, 3)
    + edge("M12 92Q20 108 38 114M112 34Q106 18 92 12", "ACC", 6)
)

# The arm cutter comes down for the kill.
FINISHER = turn(
    "".join(plate(f"M82 {y}L97 {y + 8}L82 {y + 15}Z", "ACC", 3) for y in (44, 60, 76, 92))
    + plate("M48 36H82V104L64 124L48 110Z", STEEL) + paint("M52 38H62V112L52 106Z", WHITE)
    + edge("M76 42V102", "ACC", 6)
    + plate("M38 4H90V28L84 42H44L38 28Z", RUST) + plate("M34 22H94V34H34Z", STEEL, 3) + edge("M46 10H74", HOT, 5), 38, 2, -4, 0.92)

# A cutting torch at full flame.
TORCH = (
    edge("M10 30H30M6 46H22", "ACC", 6)
    + line("M22 112Q12 88 34 78", RUST, 7)
    + plate("M32 84L58 58L72 72L46 98Z", RUST) + edge("M44 82L58 68", HOT, 5)
    + plate("M56 58L74 40L90 56L72 74Z", STEEL) + plate("M74 40L82 32L98 48L90 56Z", COAL)
    + plate("M84 34L88 22L104 14L116 12L114 26L106 42L96 46Z", "ACC") + paint("M90 34L96 26L112 16L104 32L96 40Z", "#ffffff")
)

# The welding mask drives forward out of molten fire.
MOLTEN_RUSH = (
    plate("M54 20Q24 14 6 30Q22 32 26 42Q12 44 4 58Q20 58 26 68Q14 74 10 90Q28 82 38 92Q50 104 66 100Z", HOT)
    + paint("M52 32Q36 26 24 30Q36 36 38 48Q28 50 22 56Q36 60 38 70Q32 76 28 80Q46 78 58 88Z", WHITE)
    + plate("M44 40Q46 12 78 12Q108 14 110 44L104 84L86 104H64L48 88Z", COAL)
    + edge("M54 42Q56 22 76 20", STEEL, 5)
    + plate("M62 38H114V62H62Z", STEEL) + plate("M70 45H110V55H70Z", "ACC", 3)
    + edge("M68 76H94M70 88H88", STEEL, 5)
)

# --- Drydock

# The yard's toolbox.
REPAIRS = (
    line("M44 44V28Q44 22 50 22H78Q84 22 84 28V44", STEEL, 7)
    + plate("M24 42H104L110 60H18Z", OLIVE) + edge("M30 49H78", WHITE, 4)
    + plate("M20 58H108V104H20Z", "ACC")
    + hazard(24, 92, 80, 10, 6)
    + cross(64, 74, 17, "#ffffff") + plate("M28 54H42V68H28ZM86 54H100V68H86Z", STEEL, 3)
)

# A bolt gun with a hex bolt in flight.
BOLT_GUN = (
    plate("M28 60H56L48 104H22Z", COAL) + edge("M34 74H46M32 86H43", STEEL, 5)
    + edge("M56 64Q60 82 72 78V62", INK, 9) + edge("M56 64Q60 80 71 77V62", STEEL, 3)
    + plate("M14 34L26 24H74V64H22L14 54Z", "ACC") + edge("M24 32H66", WHITE, 5)
    + hazard(30, 44, 36, 13, 3)
    + plate("M72 30H86V58H72Z", STEEL)
    + plate("M90 38H104V50H90Z", STEEL, 3) + plate("M102 28H112L118 44L112 60H102Z", LIGHT)
)

# Two lifts of scaffold.
SCAFFOLD = (
    edge("M30 40L58 66M58 40L30 66M70 40L98 66M98 40L70 66M30 78L58 106M58 78L30 106M70 78L98 106M98 78L70 106", INK, 9)
    + edge("M30 40L58 66M58 40L30 66M70 40L98 66M98 40L70 66M30 78L58 106M58 78L30 106M70 78L98 106M98 78L70 106", STEEL, 4)
    + line("M24 16V112M64 16V112M104 16V112", "ACC", 7)
    + plate("M12 28H116V42H12Z", "#c08a4a") + plate("M12 66H116V80H12Z", "#c08a4a") + edge("M18 33H108M18 71H108", WHITE, 3)
)

# A tow claw about to close.
TOW_CLAMP = (
    edge("M14 34H26M14 90H26", "ACC", 6)
    + line("M16 62H34", STEEL, 9)
    + plate("M54 42Q66 14 98 18L118 34L104 46L92 38Q78 36 74 56ZM54 80Q66 108 86 108L106 92L96 78L86 84Q78 86 74 66Z", STEEL)
    + edge("M62 40Q74 22 96 25", WHITE, 5)
    + plate("M28 40H56L70 52V72L56 84H28Z", "ACC") + hazard(32, 54, 26, 16, 2) + disc(70, 62, 11, COAL)
)

# A hull held in the dock.
DRY_DOCK = (
    line("M20 24H108", "ACC", 9) + line("M64 26V40", STEEL, 4)
    + plate("M44 40H68V60H44Z", IVORY) + plate("M50 45H64V53H50Z", SKY, 2.5) + plate("M70 48H80V60H70Z", ORANGE, 3)
    + plate("M30 58H106L92 86H40Z", STEEL) + paint("M36 62H98L95 68H39Z", WHITE) + edge("M42 77H88", RED, 5)
    + plate("M14 18H30V96H14Z", "ACC") + plate("M100 18H114V54H100Z", "ACC") + edge("M19 24V90", WHITE, 3.5)
    + plate("M14 90H46L52 84H76L82 90V112H14Z", OLIVE) + hazard(20, 96, 56, 11, 5)
)

# --- Regolith

# A mine cart heaped with ore.
ORE = (
    plate("M26 56L34 34L50 40L60 18L78 24L82 40L98 36L104 58Z", "ACC")
    + paint("M33 54L38 40L48 46L44 56ZM56 52L62 26L70 30L68 54Z", WHITE) + paint("M86 56L90 44L98 42L100 56Z", RUST)
    + edge("M50 40L54 56M82 40L76 56", INK, 4)
    + plate("M18 54H110L98 92H30Z", RUST) + edge("M28 63H84", HOT, 5) + edge("M50 68L54 86M78 68L74 86", INK, 4)
    + disc(44, 98, 12, STEEL) + disc(84, 98, 12, STEEL) + dot(44, 98, 4, INK) + dot(84, 98, 4, INK)
)

# The drill goes under, and the ground humps up along its way.
BURROW = (
    plate("M8 58Q20 40 38 46Q52 30 68 44Q82 40 88 58Z", "ACC") + paint("M18 54Q28 46 38 51L34 57H18ZM56 50Q64 44 72 52L68 57H56Z", WHITE)
    + plate("M6 56H122V72H6Z", RUST) + edge("M12 62H56", HOT, 4)
    + plate("M20 72H122V114H20Z", COAL) + edge("M10 82H20M6 94H18M10 106H20", "ACC", 5)
    + plate("M26 76H48V110H26Z", RUST) + edge("M33 83V103", HOT, 5)
    + plate("M46 70L98 93L46 116Z", STEEL) + paint("M50 77L78 91L50 91Z", WHITE)
    + edge("M58 76L53 112M71 82L67 106M84 87L81 100", INK, 5)
    + edge("M100 48L108 30M112 52L124 42", HOT, 6)
)

# A charge planted in cracked ground.
SEISMIC = (
    plate("M8 82L40 76L64 82L88 74L120 82L112 96L78 100L70 114H54L48 100L12 98Z", BROWN)
    + edge("M52 88L38 104M64 92V110M34 86L18 92", HOT, 5)
    + plate("M40 34H88V82L64 94L40 82Z", RUST) + paint("M45 38H56V84L45 79Z", "ACC")
    + hazard(40, 48, 48, 14, 4)
    + plate("M34 24H94V38H34Z", STEEL) + plate("M54 14H74V26H54Z", RED, 3) + edge("M60 18H66", "#ffffff", 3)
    + edge("M22 40L12 34M22 58L10 60M106 40L116 34M106 58L118 60", HOT, 6)
)

# Slabs of ore standing shoulder to shoulder.
ORE_WALL = (
    plate("M10 96L14 48L28 32L42 46L46 98Z", RUST) + paint("M18 88L21 52L28 42L32 88Z", "ACC")
    + plate("M84 98L88 42L102 28L114 46L118 96Z", RUST) + paint("M92 88L95 48L102 38L106 88Z", "ACC")
    + plate("M38 104L40 34L62 12L84 30L92 104Z", "ACC")
    + paint("M46 94L48 38L61 23L58 60Z", WHITE) + paint("M66 56L80 36L85 96L70 98Z", BROWN)
    + edge("M62 14L58 60L68 76L64 102M58 60L42 72M68 76L88 66", INK, 4)
    + plate("M4 96L22 88L40 98L64 92L90 99L108 88L124 97L114 114H14Z", BROWN) + edge("M22 102H44M58 106H76M90 104H106", HOT, 4)
)

# The arm drill bites straight down.
CORE_DRILL = (
    plate("M36 10H92V34H36Z", RUST) + edge("M42 17H80", HOT, 5)
    + plate("M30 32H98L92 46H36Z", COAL)
    + plate("M36 44H92L64 114Z", STEEL) + paint("M42 47H58L62 100Z", WHITE)
    + edge("M38 52L86 60M44 68L80 75M51 84L74 90", INK, 6)
    + plate("M10 84L28 72L42 92L36 108H14ZM86 92L100 72L118 82V96L104 88L94 108H84Z", "ACC") + edge("M18 88L28 80", WHITE, 4)
)

# --- Breach

# The boarding helmet at a run.
MOMENTUM = (
    edge("M18 38H36M14 58H30M18 78H36", "ACC", 7)
    + plate("M38 58Q36 20 72 20Q106 22 108 56V80L94 102H60L42 86Z", COAL)
    + edge("M48 54Q50 32 70 29", STEEL, 6)
    + plate("M66 20Q74 18 82 21V40H66Z", YELLOW, 3)
    + plate("M60 46H110V60H92V88H78V60H60Z", WHITE) + edge("M46 78L58 90", "ACC", 6)
)

# The coil ram fires.
BREACH_RAM = (
    jet(30, 62, 18, 15, HOT)
    + plate("M26 38H36V86H26Z", COAL)
    + "".join(plate(f"M{x} 34H{x + 11}V90H{x}Z", c) for x, c in ((34, STEEL), (44, "ACC"), (54, STEEL)))
    + edge("M49 40V62", "#ffffff", 4)
    + plate("M64 26H84V96H64Z", YELLOW)
    + "".join(plate(f"M78 {y}H104Q113 {y} 113 {y + 9.5}T104 {y + 19}H78Z", STEEL, 3.5) + edge(f"M84 {y + 6}H102", LIGHT, 4.5) for y in (22, 41, 60, 79))
    + plate("M66 58H92Q100 58 100 67T92 76H66Z", COAL)
)

# The fist lands and the floor throws a wave.
SHOCKWAVE = (
    f'<ellipse cx="60" cy="92" rx="50" ry="18" fill="none" stroke="{INK}" stroke-width="17"/><ellipse cx="60" cy="92" rx="50" ry="18" fill="none" stroke="ACC" stroke-width="9"/>'
    f'<ellipse cx="60" cy="92" rx="27" ry="8" fill="#fff5d0"/>'
    + plate("M42 10H82V30H42Z", "ACC") + edge("M48 16H72", WHITE, 4) + plate("M36 28H88V42H36Z", YELLOW)
    + plate("M32 40H92V72H32Z", COAL) + edge("M38 47H72", STEEL, 5)
    + "".join(plate(f"M{x} 62H{x + 15}V84Q{x + 15} 92 {x + 7.5} 92T{x} 84Z", STEEL, 3) for x in (32, 47, 62, 77))
)

# A door braced against the fire coming at it.
ASSAULT = (
    edge("M118 34H92M118 64H96M118 94H92", INK, 15) + edge("M118 34H94M118 64H98M118 94H94", HOT, 7)
    + edge("M88 26L98 16M90 46L104 50M90 82L104 78M88 102L98 112", "#ffffff", 5)
    + plate("M10 50L40 58V70L10 78Z", COAL) + edge("M12 64H36", "ACC", 5)
    + plate("M36 22L52 10H78L88 22V106L78 118H52L36 106Z", STEEL) + paint("M42 26L54 16H62V112H54L42 102Z", WHITE)
    + "".join(plate(f"M48 {y}L64 {y + 11}L80 {y}V{y + 11}L64 {y + 22}L48 {y + 11}Z", "ACC", 3) for y in (30, 52, 74))
)

# A hole blown clean through the hull.
HULL_BREACH = (
    plate("M12 12H116V116H12Z", STEEL) + paint("M17 17H111V24H24V111H17Z", WHITE)
    + edge("M12 42H34M12 86H30M94 34H116M56 12V24M60 100V116", INK, 4)
    + bolts((26, 30), (102, 24), (26, 102), (44, 26))
    + plate("M62 20L74 34L96 28L92 48L110 58L94 70L98 84L78 86L68 104L54 90L34 98L38 76L20 64L38 52L32 32L52 38Z", INK)
    + plate("M63 32L72 44L88 38L85 53L98 60L84 68L88 78L73 78L66 92L56 80L42 86L46 71L32 63L46 56L42 42L56 47Z", "ACC", 3)
    + paint("M64 48L69 56L79 58L71 65L70 76L62 69L51 72L56 62L51 55L60 56Z", "#ffffff")
)

# --- Bulkhead

# A plate braced with crossed beams.
REINFORCED = (
    plate("M26 26H102V102H26Z", STEEL) + paint("M31 31H97V38H38V97H31Z", WHITE)
    + line("M36 36L92 92M92 36L36 92", "ACC", 14) + edge("M38 34L60 56M90 34L70 54", "#ffffff", 3.5)
    + disc(64, 64, 14, ORANGE) + disc(64, 64, 5, LIGHT, 2.5)
    + bolts((36, 36), (92, 36), (36, 92), (92, 92))
)

# Two leaves of a blast door slam shut.
BLAST_DOOR = (
    plate("M14 14H114V114H14Z", COAL)
    + paint("M50 20H78V108H50Z", "#ffffff")
    + plate("M18 22H56V48L66 58V76L56 86V110H18Z", STEEL) + plate("M110 22H72V44L82 54V80L72 90V110H110Z", STEEL)
    + edge("M25 104V29H48M90 29H79V42", WHITE, 4)
    + hazard(18, 58, 40, 18, 3, ORANGE) + hazard(84, 58, 26, 18, 2, ORANGE)
    + plate("M28 36H46V44H28ZM86 36H104V44H86Z", "ACC", 3)
    + edge("M20 18H108", ORANGE, 4)
)

# The hatch wheel, spun tight.
SEAL_OFF = (
    line("M64 24V104M24 64H104M36 36L92 92M92 36L36 92", STEEL, 7)
    + f'<circle cx="64" cy="64" r="42" fill="none" stroke="{INK}" stroke-width="21"/><circle cx="64" cy="64" r="42" fill="none" stroke="{ORANGE}" stroke-width="13"/>'
    + edge("M25 54A40 40 0 0 1 54 25", WHITE, 5)
    + disc(64, 64, 15, "ACC") + dot(59, 59, 5, "#ffffff")
)

# A split pipe venting.
PRESSURE_LEAK = (
    plate("M50 70L30 48Q14 44 20 28Q28 14 44 22Q54 8 70 16Q88 8 96 24Q112 30 104 46Q98 54 88 52L74 70Z", STEAM)
    + paint("M56 66L42 44Q28 40 28 32Q34 24 46 30Q54 18 66 24Q56 32 60 44Z", "#ffffff") + edge("M74 28Q86 26 88 38M64 62L70 46", "ACC", 5)
    + plate("M14 72H52L46 80L54 88L46 96H14ZM76 72H114V96H78L72 88L80 80Z", STEEL) + edge("M20 78H42M84 78H108", WHITE, 4)
    + plate("M20 66H34V102H20Z", ORANGE) + plate("M94 66H108V102H94Z", ORANGE)
)

# One wide blast door across the whole way, sliding forward and back.
DECOMPRESSION = (
    plate("M6 40L18 28H110L122 40V88L110 100H18L6 88Z", STEEL) + edge("M14 80V44L22 36H100", WHITE, 5)
    + edge("M64 28V100", INK, 6)
    + hazard(12, 72, 104, 16, 7, ORANGE)
    + plate("M22 46H54V62H22ZM74 46H106V62H74Z", "ACC", 3) + edge("M28 51H42M80 51H94", "#ffffff", 4)
    + plate("M64 2L82 20H72V26H56V20H46Z", "ACC", 3) + plate("M64 126L82 108H72V102H56V108H46Z", "ACC", 3)
    + bolts((14, 94), (114, 94), (114, 34))
)

# --- Ballast

# A hand truck with two loads on it.
SECOND_HAUL = (
    turn(line("M34 16H24M30 18V98H92", STEEL, 7)
         + plate("M38 60H90V96H38Z", BROWN) + edge("M44 67H80", "#c99a62", 5) + plate("M58 60H70V96H58Z", "ACC", 3)
         + plate("M38 24H82V58H38Z", IVORY) + edge("M44 31H72", "#ffffff", 5) + plate("M55 24H66V58H55Z", ORANGE, 3)
         + disc(36, 102, 13, COAL) + disc(36, 102, 5, STEEL, 2.5), 8, 3, -1, 0.95)
)

# A big glove shoves a crate forward.
# A strapped cargo crate, seen square on.
_CRATE = (
    plate("M26 34H112V94H26Z", BROWN) + paint("M32 40H106V48H32Z", "#c99a62")
    + edge("M44 50V88M58 50V88M72 50V88", INK, 4)
    + plate("M20 28H34V44H20ZM104 28H118V44H104ZM20 84H34V100H20ZM104 84H118V100H104Z", "ACC", 3)
    + plate("M84 40H98V88H84Z", ORANGE, 3) + plate("M36 60H78V72H36Z", IVORY, 3))
# Thrown high: the crate at the top of its arc, and the ring where it comes down.
HEAVE = (
    edge("M10 104Q16 46 52 30", INK, 17) + edge("M10 104Q16 46 52 30", "ACC", 9)
    + edge("M30 108Q34 76 46 62", INK, 13) + edge("M30 108Q34 76 46 62", HOT, 6)
    + edge("M44 104A24 9 0 1 0 92 104A24 9 0 1 0 44 104Z", INK, 13) + edge("M44 104A24 9 0 1 0 92 104A24 9 0 1 0 44 104Z", "ACC", 6)
    + turn(_CRATE, 22, 12, -14, 0.72)
)

# Heavy slabs bolted one over the next.
BALLAST_PLATING = (
    plate("M38 82H90L84 104L64 114L44 104Z", COAL) + edge("M48 98L64 106L80 98", "ACC", 5)
    + plate("M28 54H100L94 84L64 94L34 84Z", IVORY) + paint("M34 58H64V88L38 80Z", "#ffffff")
    + plate("M16 18H112L106 52L64 64L22 52Z", IVORY) + paint("M22 23H64V58L27 48Z", "#ffffff")
    + plate("M54 18H74V61L64 64L54 61Z", "ACC", 3) + plate("M56 63L64 66L72 63V90L64 94L56 90Z", "ACC", 3)
    + bolts((32, 32), (96, 32), (42, 72), (86, 72))
)

# An iron weight sinks into the floor.
DEAD_WEIGHT = (
    line("M50 42V28Q50 16 64 16T78 28V42", STEEL, 9)
    + plate("M40 38H88L106 96H22Z", COAL) + paint("M45 43H58L50 91H29Z", STEEL)
    + plate("M44 58H84L88 76H40Z", "ACC", 3) + edge("M50 64H70", "#ffffff", 4)
    + plate("M8 92L26 86L36 98L64 92L82 100L76 112H16Z", BROWN) + edge("M38 100L30 110M60 98L64 110", INK, 4)
    + edge("M20 34V58M13 51L20 60L27 51M108 34V58M101 51L108 60L115 51", "ACC", 6)
)

# The container is fired off its rack.
# The crate goes off: its walls fly apart around the blast.
JETTISON = (
    plate("M64 6L76 30L104 14L98 42L124 50L102 68L118 94L90 90L84 120L64 98L42 120L38 90L10 94L26 68L4 50L30 42L24 14L52 30Z", ORANGE)
    + plate("M64 32L72 48L90 42L84 58L98 68L82 74L82 92L66 82L50 92L48 74L32 66L46 58L42 42L58 48Z", HOT, 3) + paint("M64 48L69 58L80 60L71 67L73 78L64 71L55 78L57 67L48 60L59 58Z", "#ffffff")
    + '<g transform="translate(14 28) rotate(-20) scale(.85)">' + plate("M0 0H34V26H0Z", BROWN) + paint("M4 4H30V10H4Z", "#c99a62") + plate("M-4 -4H8V8H-4Z", "ACC", 3) + "</g>"
    + '<g transform="translate(82 18) rotate(18) scale(.85)">' + plate("M0 0H34V26H0Z", BROWN) + edge("M10 6V20M20 6V20", INK, 4) + plate("M28 -4H40V8H28Z", "ACC", 3) + "</g>"
    + '<g transform="translate(18 78) rotate(16) scale(.85)">' + plate("M0 0H34V26H0Z", BROWN) + edge("M10 6V20M20 6V20", INK, 4) + plate("M-4 18H8V30H-4Z", "ACC", 3) + "</g>"
    + '<g transform="translate(74 92) rotate(-16) scale(.85)">' + plate("M0 0H34V26H0Z", BROWN) + paint("M4 4H30V10H4Z", "#c99a62") + plate("M28 18H40V30H28Z", "ACC", 3) + "</g>"
)

# --- Salvor

# A chest plate bolted together from three odd bits of wreck.
SCRAP_PLATING = (
    plate("M30 12L50 20H78L98 12L114 34L104 58L102 98L64 118L26 98L24 58L14 34Z", COAL)
    + plate("M26 22L62 26L56 66L22 54L18 36Z", RUST, 4) + paint("M31 28L56 31L54 38L27 35Z", "#c07a50")
    + plate("M62 24L102 18L110 36L98 74L58 64Z", STEEL, 4) + paint("M68 30L98 25L101 32L67 38Z", "#ffffff")
    + plate("M28 60L100 70L96 98L64 112L32 96Z", "ACC", 4) + paint("M34 66L92 74L90 80L35 72Z", "#ffffff")
    + bolts((32, 46), (52, 34), (74, 54), (96, 40), (42, 86), (84, 92))
)

# The tow hook flies on its line.
TOW_LINE = (
    line("M10 114Q18 84 42 82Q54 82 60 66", "ACC", 7)
    + turn(plate("M52 78H76V98H52Z", TEAL) + disc(64, 72, 13, STEEL) + dot(64, 72, 5, INK)
           + plate("M56 62V48Q34 44 32 24Q34 -2 64 -2Q92 0 96 26L104 34L80 40L78 26Q76 14 64 14Q50 14 49 26Q50 36 72 40V62Z", YELLOW)
           + edge("M42 34Q36 8 62 5", WHITE, 5), 38, 6, 2, 0.86)
)

# A bolted patch over a split in the hull.
HULL_PATCH = (
    plate("M14 20L22 14H106L114 22V106L106 114H22L14 106Z", TEAL) + edge("M21 98V24L25 21H98", "#9fd6d2", 5)
    + edge("M34 14L30 30L42 38L36 50M78 88L74 98L86 104L80 114", INK, 7)
    + turn(plate("M34 34H94V94H34Z", "ACC") + paint("M39 39H89V48H48V89H39Z", WHITE)
           + bolts((43, 43), (85, 43), (43, 85), (85, 85))
           + plate("M56 34H72V94H56Z", STEEL, 3), 45, -2, 0, 0.92)
)

# A horseshoe magnet clamps down.
MAGCLAMP = (
    plate("M18 74V54Q20 14 62 14Q104 14 106 54V74H78V54Q78 42 62 42Q46 42 46 54V74Z", TEAL)
    + edge("M26 66V54Q28 24 58 22", "#9fd6d2", 6)
    + plate("M18 70H46V90H18ZM78 70H106V82Q90 78 82 90H78Z", LIGHT)
    + line("M62 54L52 70H70L60 88", "ACC", 6)
    + edge("M22 98L16 110M34 98V112M46 96L54 108", "ACC", 6)
)

# The back winch hauls the line home.
REEL_IN = (
    plate("M18 22H36V96H18ZM88 22H106V80Q96 78 88 84Z", TEAL) + edge("M24 30V84", "#9fd6d2", 5)
    + plate("M34 34H90V84H34Z", YELLOW) + edge("M46 38V80M58 38V80M70 38V80M82 38V80", INK, 4) + edge("M40 40V60M52 40V60M64 40V60", WHITE, 4)
    + line("M106 46H116V24", STEEL, 6) + disc(116, 20, 7, ORANGE, 3)
    + line("M62 82V112", YELLOW, 6)
    + edge("M40 114V98M32 104L40 94L48 104", "ACC", 6) + edge("M12 44V70", "ACC", 5)
)

# --- Truss

# A turret on three legs.
ARC_TURRET = turn(
    line("M46 70L22 112M50 72V112M54 70L70 92", STEEL, 7)
    + plate("M16 32Q20 20 36 20H66V70H26L16 60Z", IVORY) + paint("M22 37Q26 26 38 25H60V37Z", "#ffffff")
    + plate("M22 50H66V61H22Z", "ACC", 3)
    + plate("M64 30H75V60H64Z", COAL) + "".join(plate(f"M{x} 34H{x + 6}V56H{x}Z", ORANGE, 2.5) for x in (75, 83))
    + disc(94, 45, 7, "ACC", 3)
    + line("M96 38L92 26L104 24L100 14M102 48L112 54L104 62L112 72", "#ffffff", 4), 0, 0, -1, 0.98)

# Concrete blast slabs stand up in a row.
BLAST_WALL = (
    "".join(plate(f"M{x} {y}L{x + 6} {y - 8}H{x + 28}L{x + 34} {y}V96H{x}Z", IVORY)
            + paint(f"M{x + 5} {y + 2}H{x + 13}V90H{x + 5}Z", "#ffffff")
            + plate(f"M{x} {y + 16}H{x + 34}V{y + 28}H{x}Z", "ACC", 3) for x, y in ((12, 32), (47, 22), (82, 32)))
    + plate("M6 92H80Q76 102 82 112H6Z", COAL) + hazard(12, 96, 60, 10, 5)
)

# A mine and the wire that sets it off.
TRIPWIRE = (
    line("M100 22V78", STEEL, 7) + plate("M92 14H108V30H92Z", ORANGE, 3)
    + edge("M52 48L98 34", INK, 8) + edge("M52 48L98 34", RED, 4)
    + plate("M14 92L24 66H76L86 92Z", COAL) + edge("M29 74H60", STEEL, 5)
    + plate("M8 88H80Q78 98 82 106H8Z", IVORY) + hazard(14, 92, 60, 9, 5)
    + plate("M36 50H64V68H36Z", "ACC") + disc(50, 46, 10, RED) + dot(47, 43, 4, "#ffffff")
    + edge("M30 34L22 26M50 28V16M70 32L76 24", RED, 5)
)

# The keystone pylon lands and holds.
KEYSTONE = (
    plate("M10 116V70Q12 40 34 24L50 52Q38 60 38 76V116Z", "#8fa3a8") + plate("M118 116V70Q116 40 94 24L78 52Q90 60 90 76V116Z", "#8fa3a8")
    + paint("M16 110V71Q18 46 33 32L36 38Q23 52 23 72V110Z", IVORY) + edge("M12 88H36M20 48L42 62M116 88H92M108 48L86 62", INK, 4)
    + plate("M34 6H94L80 62H48Z", "ACC") + paint("M42 12H60L58 56H53Z", "#ffffff")
    + edge("M64 74V88M52 80L46 92M76 80L82 92", "ACC", 5)
)

# --- Klaxon

# A target board with the enemy's shots stuck in it.
DRAWN_FIRE = (
    disc(60, 68, 42, IVORY) + disc(60, 68, 31, "ACC", 3) + disc(60, 68, 20, IVORY, 3) + disc(60, 68, 10, "ACC", 3)
    + line("M62 66L92 36", STEEL, 5) + plate("M88 32L92 18L102 26L110 36L96 40Z", YELLOW, 3)
    + line("M44 58L26 34", STEEL, 5) + plate("M28 38L18 34L20 20L32 22L34 32Z", YELLOW, 3)
)

# The shoulder horn blows.
SIREN_PULSE = (
    plate("M14 48H34V78H14Z", COAL) + edge("M19 54V72", "ACC", 5)
    + plate("M32 48L74 18V108L32 78Z", "ACC") + paint("M37 51L68 29V46L37 60Z", "#ffffff")
    + f'<ellipse cx="74" cy="63" rx="13" ry="46" fill="{YELLOW}" stroke="{INK}" stroke-width="4"/><ellipse cx="74" cy="63" rx="6" ry="33" fill="{INK}"/>'
    + edge("M96 44Q104 62 96 78M108 32Q122 56 114 76", "ACC", 7)
)

# A stop light on red.
RED_LIGHT = (
    plate("M56 102H72V118H56Z", STEEL)
    + plate("M36 10H92V104H36Z", COAL) + edge("M42 96V16H84", STEEL, 4)
    + "".join(plate(f"M36 {y}H20L26 {y + 18}H36ZM92 {y}H108L102 {y + 18}H92Z", COAL) for y in (18, 48, 76))
    + '<g filter="url(#g1)">' + dot(64, 32, 16, RED) + "</g>" + disc(64, 32, 16, RED, 3) + dot(58, 26, 5, "#ffffff")
    + disc(64, 64, 11, "#5a4a22", 3) + disc(64, 89, 10, "#23482f", 3)
)

# One huge open hand, coming at you.
ALL_HANDS = (
    edge("M14 44H26M12 62H24M14 80H26", "ACC", 6)
    + "".join(plate(f"M{x} 62V{y}Q{x} {y - 8} {x + 8} {y - 8}T{x + 16} {y}V62Z", COAL) + edge(f"M{x + 5} {y + 2}V{y + 16}", STEEL, 4)
              for x, y in ((32, 30), (48, 20), (64, 22), (80, 34)))
    + plate("M88 66L104 50Q114 46 116 56L102 78L88 88Z", COAL)
    + plate("M32 54H96V80L84 86L80 98H44L32 84Z", COAL)
    + disc(62, 70, 14, "ACC") + dot(58, 66, 5, "#ffffff")
    + plate("M42 94H82V114H42Z", "ACC") + hazard(42, 100, 40, 9, 3)
)

# The alarm beacon at full turn.
RED_ALERT = (
    plate("M40 46L14 32V74L40 62ZM88 46L114 32V74L88 62Z", "ACC", 3) + paint("M36 50L19 42V64L36 58ZM92 50L109 42V64L92 58Z", "#ffffff")
    + plate("M32 86V52Q32 14 64 14Q96 14 96 52V86Z", RED) + paint("M39 80V52Q40 28 58 22Q50 40 50 80Z", "#ffc9c4")
    + plate("M54 46H74V84H54Z", COAL, 3) + edge("M60 52V74", "#ffffff", 5)
    + plate("M22 82H106V98H22Z", STEEL) + edge("M30 88H84", WHITE, 4)
    + hazard(16, 98, 96, 14, 7)
)

# --- Torque

# The wheel on its back, spinning.
FLYWHEEL = (
    line("M64 28V100M33 46L95 82M95 46L33 82", STEEL, 8)
    + f'<circle cx="64" cy="64" r="40" fill="none" stroke="{INK}" stroke-width="22"/><circle cx="64" cy="64" r="40" fill="none" stroke="ACC" stroke-width="14"/>'
    + "".join(turn(edge("M64 19V29", INK, 5), a) for a in range(30, 390, 60))
    + edge("M25 58A40 40 0 0 1 58 25", "#ffffff", 5)
    + disc(64, 64, 15, ORANGE) + disc(64, 64, 6, LIGHT, 3)
)

# A big spanner, mid swing.
SPANNER = (
    edge("M12 74Q16 34 50 16M26 88Q30 54 54 38", "ACC", 7)
    + turn(plate("M53 46H75V104Q75 118 64 118T53 104Z", STEEL) + edge("M58 52V98", WHITE, 5) + disc(64, 104, 5, INK, 1)
           + plate("M50 52Q32 42 36 20L48 4L52 26L64 34L76 26L80 4L92 20Q96 42 78 52Z", STEEL) + edge("M42 24Q42 38 54 44", WHITE, 5)
           + plate("M53 60H75V72H53Z", ORANGE, 3), 32, 6, 2, 0.98)
)

# The clutch lever thrown into gear.
CLUTCH = (
    line("M60 88L78 36", STEEL, 10) + edge("M60 80L72 44", WHITE, 3)
    + disc(82, 27, 17, "ACC") + dot(76, 21, 6, "#ffffff")
    + plate("M40 78H82L90 94H32Z", COAL) + edge("M44 86H78", STEEL, 4)
    + plate("M18 92H110V114H18Z", ORANGE) + hazard(24, 98, 80, 10, 6)
    + edge("M28 62Q26 38 46 24M32 24H48V40", "ACC", 7)
)

# A four-way lug wrench.
LUG_WRENCH = (
    turn(line("M64 14V114M14 64H114", STEEL, 11) + edge("M60 20V108M20 60H60", WHITE, 3)
         + "".join(turn(plate("M50 2H78V26L72 34H56L50 26Z", c) + plate("M56 0H72V12H56Z", INK, 2), a)
                   for a, c in ((0, STEEL), (90, ORANGE), (180, STEEL), (270, "ACC")))
         + disc(64, 64, 12, COAL), 45, -2, -2, 0.86)
)

# The needle buried in the red.
REDLINE = (
    disc(62, 66, 50, STEEL) + disc(62, 66, 41, "#121826", 3)
    + edge("M34 88A36 36 0 0 1 58 31", WHITE, 7)
    + f'<g filter="url(#g1)">{edge("M68 31A36 36 0 0 1 97 70", RED, 12)}</g>'
    + edge("M40 80L33 84M37 60L29 58M48 44L43 37M62 39V31", "#121826", 4)
    + plate("M57 72L52 62L98 38L66 74Z", "ACC") + disc(60, 68, 10, ORANGE)
)

V3 = {
    "shear_passive": MOLTEN_EDGE, "shear_q": SPIN_CUT, "shear_w": FINISHER, "shear_e": TORCH, "shear_r": MOLTEN_RUSH,
    "drydock_passive": REPAIRS, "drydock_q": BOLT_GUN, "drydock_w": SCAFFOLD, "drydock_e": TOW_CLAMP, "drydock_r": DRY_DOCK,
    "regolith_passive": ORE, "regolith_q": BURROW, "regolith_w": SEISMIC, "regolith_e": ORE_WALL, "regolith_r": CORE_DRILL,
    "breach_passive": MOMENTUM, "breach_q": BREACH_RAM, "breach_w": SHOCKWAVE, "breach_e": ASSAULT, "breach_r": HULL_BREACH,
    "bulkhead_passive": REINFORCED, "bulkhead_q": BLAST_DOOR, "bulkhead_w": SEAL_OFF, "bulkhead_e": PRESSURE_LEAK, "bulkhead_r": DECOMPRESSION,
    "ballast_passive": SECOND_HAUL, "ballast_q": HEAVE, "ballast_w": BALLAST_PLATING, "ballast_e": DEAD_WEIGHT, "ballast_r": JETTISON,
    "salvor_passive": SCRAP_PLATING, "salvor_q": TOW_LINE, "salvor_w": HULL_PATCH, "salvor_e": MAGCLAMP, "salvor_r": REEL_IN,
    "truss_q": ARC_TURRET, "truss_w": BLAST_WALL, "truss_e": TRIPWIRE, "truss_r": KEYSTONE,
    "klaxon_passive": DRAWN_FIRE, "klaxon_q": SIREN_PULSE, "klaxon_w": RED_LIGHT, "klaxon_e": ALL_HANDS, "klaxon_r": RED_ALERT,
    "torque_passive": FLYWHEEL, "torque_q": SPANNER, "torque_w": CLUTCH, "torque_e": LUG_WRENCH, "torque_r": REDLINE,
}
