"""Tachyon, Beepis, Corona and Spall."""
import math

IVORY = "#e9e4d4"
GOLD = "#ddb45a"
INDIGO = "#5a54c8"
NAVY = "#1f2747"
COPPER = "#d9813f"
AMBER = "#f2b134"
CORAL = "#e2553d"
LEATHER = "#a85a2c"
CRYSTAL = "#a892f0"
ROCK = "#6a5f70"


def line(d, color="ACC", width=8):
    """A stroke with its own ink outline."""
    return edge(d, INK, width + 7) + edge(d, color, width)


def ring(x, y, r, color, width=10):
    return line(f"M{x - r} {y}A{r} {r} 0 1 1 {x + r} {y}A{r} {r} 0 1 1 {x - r} {y}", color, width)


def flare(d, color=WHITE):
    return f'<g filter="url(#g1)">{paint(d, color)}</g>'


def star(x, y, r, waist=0.24, points=4, spin=0):
    out = []
    for i in range(points * 2):
        a = math.radians(spin - 90 + i * 180 / points)
        k = r if i % 2 == 0 else r * waist
        out.append(f"{x + k * math.cos(a):.1f} {y + k * math.sin(a):.1f}")
    return "M" + "L".join(out) + "Z"


def cartridge(x, y, deg, s=1, tip=STEEL, case=COPPER, shine=True):
    """A round, nose up before it is turned."""
    return turn(plate("M64 8Q84 30 84 54H44Q44 30 64 8Z", tip) + (paint("M61 17Q51 34 50 50H60Z", LIGHT) if shine else "")
                + plate("M44 52H84V106H44Z", case) + (paint("M50 57H58V102H50Z", "#ffd29b") if shine else "")
                + plate("M39 104H89V116H39Z", case), deg, x - 64, y - 64, s)


def visor(x, y, s=1):
    """Tachyon's helmet with its twin goggles."""
    return turn(plate("M22 64Q22 16 64 16Q106 16 106 64V84L90 108H38L22 84Z", IVORY) + plate("M54 16H74V48H54Z", INDIGO, 3)
                + edge("M29 58Q30 32 46 24", WHITE, 4) + plate("M18 50H110V76H18Z", INDIGO)
                + disc(43, 63, 17, GOLD) + dot(43, 63, 10, WHITE) + disc(85, 63, 17, GOLD) + dot(85, 63, 10, WHITE)
                + plate("M42 84H86L80 108H48Z", INDIGO, 3) + edge("M56 90V101M72 90V101", INK, 4), 0, x - 64, y - 64, s)


SHELL = "M22 64Q22 16 64 16Q106 16 106 64V84L90 108H38L22 84Z"


# --- Tachyon

# The gun has already gone off.
PREFIRE = (
    turn(plate(star(98, 50, 36, 0.42, 8), "ACC") + plate(star(98, 50, 21, 0.42, 8), WHITE, 3)
         + plate("M6 60L40 60L30 104H0Z", INDIGO) + edge("M14 68L8 96", "#a9a4ff", 4)
         + line("M42 66Q44 82 56 80L58 66", STEEL, 5)
         + plate("M-2 32H64V66H-2Z", IVORY) + edge("M4 38H58", WHITE, 4) + plate("M-2 50H64V58H-2Z", GOLD, 3)
         + plate("M62 36H76V64H62Z", INDIGO), -14, 6, 2, 0.95)
    + "".join(disc(x, 106, 7, DARK, 3) for x in (56, 72, 88)) + disc(106, 103, 9, "ACC", 3)
)

# The round, and the two that follow it.
ECHO = (
    cartridge(38, 72, 45, 0.86, "#4a4470", "#4a4470", False) + cartridge(56, 66, 45, 0.86, "#7a74d8", "#7a74d8", False)
    + cartridge(74, 58, 45, 0.92, STEEL, GOLD)
)

# A ball of lead on its way down to where you will be.
LEADSHOT = (
    f'<ellipse cx="46" cy="102" rx="34" ry="11" fill="none" stroke="{INK}" stroke-width="14"/>'
    '<ellipse cx="46" cy="102" rx="34" ry="11" fill="none" stroke="ACC" stroke-width="7"/>'
    + line("M116 74Q108 12 66 26", "ACC", 9) + edge("M114 66Q106 20 72 25", WHITE, 3)
    + disc(46, 54, 32, "#7d8796") + paint("M20 58Q18 34 40 28Q30 40 32 56Q24 66 20 58Z", LIGHT)
    + edge("M60 70Q68 62 67 50", "#4b5462", 5)
)

# He is gone before his afterimage is.
STEPBACK = (
    turn(plate(SHELL, "#5b4f2b"), 0, 26, -14, 0.68) + turn(plate(SHELL, "#a48c43"), 0, 8, -14, 0.7)
    + visor(50, 50, 0.76)
    + line("M116 106H44", "ACC", 11) + plate("M48 88V124L14 106Z", "ACC") + paint("M43 97V104H29Z", WHITE)
)

# The shot chases its own tail around the clock.
LOOP = (
    line("M96 32A45 45 0 1 1 50 21", "ACC", 11)
    + "".join(turn(edge("M64 106V112", INK, 5), a, 0, 0) for a in (-90, -45, 0, 45, 90, 135))
    + plate("M42 4L78 16L52 42Z", "ACC") + paint("M49 11L66 17L55 26Z", WHITE)
    + cartridge(64, 66, 45, 0.5, STEEL, GOLD)
)

# --- Beepis

# Two rounds in the courier's bag.
RHYTHM = (
    line("M20 56Q22 12 64 12Q106 12 108 56", LEATHER, 8)
    + cartridge(46, 50, -8, 0.5, "ACC", COPPER) + cartridge(82, 50, 8, 0.5, "ACC", COPPER)
    + plate("M16 54H112V104Q112 114 102 114H26Q16 114 16 104Z", LEATHER)
    + plate("M12 50H116V72Q92 92 64 92Q36 92 12 72Z", COPPER) + edge("M20 57H100", "#ffc890", 4)
    + plate("M52 80H76V104H52Z", GOLD) + plate("M59 88H69V97H59Z", INK, 0)
)

# A railroad spike, driven at speed.
SPIKE = (
    edge("M12 66L30 50M56 114L72 98", "ACC", 7)
    + turn(plate("M48 18H80V84L72 126H56L48 84Z", STEEL) + paint("M66 22H75V84L69 118H66Z", LIGHT)
           + plate("M34 0H88Q98 4 96 18Q94 28 80 28H46Q32 26 32 12Z", STEEL) + edge("M68 7H86", LIGHT, 5), 225, 3, -3, 0.88)
)

# One hard kick from the thruster.
BURST = turn(
    plate("M34 76H94L88 104L78 94L64 134L50 94L40 104Z", "ACC") + flare("M48 78H80L72 92L64 114L56 92Z")
    + plate("M44 -4H84V34H44Z", IVORY) + paint("M50 1H58V30H50Z", WHITE) + plate("M44 12H84V22H44Z", "#2f9ea0", 3)
    + plate("M52 34H76V48H52Z", DARK)
    + plate("M52 46H76Q80 62 98 80H30Q48 62 52 46Z", STEEL) + paint("M55 51H61Q58 66 48 75H40Q52 64 55 51Z", LIGHT), 45, 0, -2, 0.9)

# A fat slug with the coils still humming.
SLUG = turn(
    plate("M64 -10Q90 12 90 42V112H38V42Q38 12 64 -10Z", STEEL) + paint("M62 0Q46 18 45 44V106H55V44Q55 20 62 0Z", LIGHT)
    + "".join(plate(f"M28 {y}H100V{y + 13}H28Z", COPPER) + edge(f"M34 {y + 4}H62", "#ffc890", 3) for y in (42, 98))
    + turn(bolt(64, 76, 1.15, "ACC"), -42), 42, -3, 3, 0.86)

# His rail gun, full length.
LONGHAUL = turn(
    plate("M-10 48L10 44V78L-6 92Z", "#2f9ea0") + plate("M20 76H40L34 106H14Z", DARK)
    + plate("M40 46H110V74H40Z", STEEL) + edge("M46 51H106", LIGHT, 3) + plate("M44 56H110V66H44Z", INK, 0) + light("M48 61H106")
    + plate("M4 38H50V80H4Z", IVORY) + edge("M10 44H44", WHITE, 4) + plate("M14 54H38V68H14Z", "#2f9ea0", 3)
    + plate("M12 26H42V36H12Z", DARK, 3)
    + "".join(plate(f"M{x} 40H{x + 8}V80H{x}Z", COPPER, 3) for x in (60, 80, 100))
    + plate(star(120, 60, 16, 0.4, 4), WHITE, 3), -34, -1, 2, 0.9)

# --- Corona

# The lantern still shines after he has passed.
AFTERGLOW = (
    line("M44 24Q60 -2 76 24", GOLD, 6)
    + plate("M36 38L48 20H72L84 38Z", GOLD) + edge("M50 26H66", "#ffe9a8", 3)
    + plate("M32 38H88V88H32Z", "#6b3f12") + flare("M38 42H82V84H38Z", AMBER) + flare(star(60, 63, 24, 0.5, 8))
    + edge("M46 40V86M74 40V86", INK, 5)
    + plate("M28 86H92L84 106H36Z", GOLD)
    + edge("M10 60H20M100 60H110M14 32L23 38M106 32L97 38M14 90L22 85", "ACC", 6)
)

# A sun with its dark spots showing.
SUNSPOT = (
    plate(star(61, 61, 53, 0.76, 12), "ACC") + disc(61, 61, 37, AMBER) + edge("M32 52A31 31 0 0 1 50 33", WHITE, 5)
    + disc(54, 62, 15, "#b04a18", 3) + dot(54, 62, 9, "#2b120a") + disc(78, 48, 9, "#b04a18", 3) + dot(78, 48, 5, "#2b120a")
    + disc(74, 80, 8, "#b04a18", 3) + dot(74, 80, 4, "#2b120a")
)

# One slow, heavy drop of the sun.
CORONALDROP = (
    edge("M22 14V38M100 10V34", "ACC", 7)
    + plate("M62 4Q74 22 84 36L98 28Q92 44 98 56Q106 70 98 88Q88 114 60 114Q32 114 22 90Q16 70 26 54Q32 44 28 30L42 38Q54 22 62 4Z", COPPER)
    + paint("M62 24Q88 54 88 76A27 27 0 0 1 34 76Q34 54 62 24Z", AMBER)
    + flare("M61 52Q76 68 75 82A15 15 0 0 1 46 82Q46 68 61 52Z") + edge("M42 80Q42 66 50 55", WHITE, 4)
)

# Field lines close over the front of a shield.
FLUX = (
    plate("M64 8L112 24Q116 86 64 120Q12 86 16 24Z", GOLD) + edge("M23 58Q21 42 23 30L58 17", "#ffe9a8", 4)
    + plate("M64 21L101 33Q103 78 64 106Q25 78 27 33Z", "#3b1f52", 3)
    + edge("M60 38C26 24 26 88 60 78M68 38C102 24 102 88 68 78", "ACC", 6)
    + edge("M60 48C44 42 44 74 60 68M68 48C84 42 84 74 68 68", COPPER, 5)
    + plate("M55 32H73V58H55Z", CORAL) + plate("M55 58H73V84H55Z", IVORY)
)

# The whole star goes at once.
SUPERNOVA = (
    ring(64, 64, 42, CORAL, 7)
    + plate(star(64, 64, 58, 0.36, 8), "ACC") + plate(star(64, 64, 38, 0.5, 8, 22.5), COPPER, 3)
    + plate(star(64, 64, 30, 0.6, 8), WHITE, 3) + flare("M53 64A11 11 0 1 1 75 64A11 11 0 1 1 53 64Z", AMBER)
)

# --- Spall

# A crystal splinter has cracked the armor plate.
FRACTURE = (
    plate("M38 14H90L114 40V88L90 114H38L14 88V40Z", STEEL) + paint("M41 21H62L52 44L58 58L42 72L50 90L44 107H41L21 85V43Z", LIGHT)
    + disc(34, 42, 6, DARK, 3) + disc(34, 86, 6, DARK, 3) + disc(94, 86, 6, DARK, 3)
    + edge("M70 42L54 62L68 76L52 114M54 62L26 64M68 76L98 68", INK, 8)
    + plate("M112 6L104 40L70 50L82 18Z", CRYSTAL) + paint("M106 13L86 22L77 44Z", WHITE)
)

# A crystal seated in a brass case.
CRYSTALSHOT = (
    edge("M8 72L22 58M54 118L68 104", "ACC", 7)
    + turn(plate("M64 -4L92 26V58H36V26Z", CRYSTAL) + paint("M62 5V28H42V27ZM42 32H52V54H42Z", WHITE) + paint("M66 5L86 27H66ZM74 32H87V54H74Z", "#6d56c4")
           + edge("M38 29H90", INK, 3)
           + plate("M36 56H92V106H36Z", GOLD) + paint("M43 61H54V101H43Z", "#ffe9a8")
           + plate("M32 104H96V118H32Z", GOLD), 45, 0, 0, 0.88)
)

# The gun kicks and he rides it backward.
KICKBACK = (
    line("M14 54L40 32", "ACC", 11) + plate("M28 14L74 6L56 48Z", "ACC") + paint("M39 19L62 14L50 28Z", WHITE)
    + turn(plate(star(0, 64, 30, 0.44, 7), WHITE, 4) + plate(star(0, 64, 17, 0.44, 7), CRYSTAL, 3)
           + plate("M96 50L128 44V86L100 78Z", "#8a6428") + plate("M76 80H96L104 108H84Z", DARK)
           + plate("M22 52H62V76H22Z", DARK) + edge("M32 57V71M42 57V71M52 57V71", STEEL, 5)
           + plate("M56 44H104V82H56Z", IVORY) + edge("M62 50H98", WHITE, 4) + plate("M66 58H92V72H66Z", CRYSTAL, 3)
           + plate("M16 48H28V80H16Z", GOLD), -40, 7, 17, 0.94)
)

# A vein of ore still glowing in the rock.
HOTSEAM = (
    plate("M34 16L80 10L112 38L118 84L88 112L36 114L10 82L14 42Z", ROCK)
    + paint("M37 21L76 16L62 38L34 46L20 44Z", "#a89cae") + paint("M108 42L112 82L87 106L80 84L94 60Z", "#41394a")
    + edge("M34 46L22 80M62 38L80 16M80 84L58 110", INK, 4)
    + edge("M12 74L36 60L50 78L72 46L88 62L114 48", INK, 20)
    + edge("M14 73L36 60L50 78L72 46L88 62L112 49", CORAL, 13) + f'<g filter="url(#g1)">{edge("M16 72L36 60L50 78L72 46L88 62L110 50", "#ffd45a", 6)}</g>'
)

# A geode the size of a room.
LODE = (
    plate("M36 24L92 22L116 50L114 88L90 116L38 118L12 90L14 50Z", "#7a5b3a") + paint("M38 30L90 28L76 36L34 44L24 70L20 53Z", "#b98d5c")
    + plate("M42 38L86 36L104 56L102 84L82 104L46 106L26 86L26 56Z", GOLD) + plate("M46 46L82 44L95 60L94 80L78 95L50 97L35 82L35 60Z", "#2c1f55", 3)
    + plate("M40 96L22 52L38 36L54 58L58 96Z", CRYSTAL) + paint("M42 86L30 54L38 45L44 62Z", WHITE)
    + plate("M72 96L76 56L92 36L106 52L90 94Z", CRYSTAL) + paint("M92 46L98 54L84 90L80 88Z", "#6d56c4")
    + plate("M48 100L42 40L64 8L86 40L80 100Z", CRYSTAL) + paint("M62 20V94H54L49 42Z", WHITE) + paint("M70 24L80 42L75 94H70Z", "#6d56c4")
)

V3 = {
    "tachyon_passive": PREFIRE, "tachyon_q": ECHO, "tachyon_w": LEADSHOT, "tachyon_e": STEPBACK, "tachyon_r": LOOP,
    "beepis_passive": RHYTHM, "beepis_q": SPIKE, "beepis_w": BURST, "beepis_e": SLUG, "beepis_r": LONGHAUL,
    "corona_passive": AFTERGLOW, "corona_q": SUNSPOT, "corona_w": CORONALDROP, "corona_e": FLUX, "corona_r": SUPERNOVA,
    "spall_passive": FRACTURE, "spall_q": CRYSTALSHOT, "spall_w": KICKBACK, "spall_e": HOTSEAM, "spall_r": LODE,
}

# Shift and size for drawings that would touch the frame line.
FIT = {
    "tachyon_passive": (1, 0, 0.92), "tachyon_q": (10, 0, 1), "tachyon_w": (0, 0, 0.97), "tachyon_e": (-2, -1, 1),
    "tachyon_r": (0, 3, 1), "beepis_passive": (0, 2, 1), "beepis_q": (2, 0, 1), "beepis_r": (8, 0, 1),
    "corona_passive": (3, 2, 1), "corona_w": (0, 4, 1), "spall_q": (6, -3, 1), "spall_w": (-1, -8, 0.84),
    "spall_e": (1, 0, 0.99),
}
for _key, (_dx, _dy, _size) in FIT.items():
    V3[_key] = turn(V3[_key], 0, _dx, _dy, _size)
