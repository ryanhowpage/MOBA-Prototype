"""Vesper, Lagrange, Payload, Bloom, Thrum, Mirage, Oort, Rime, Gyre, Geyser and Coil.

Gyre's passive keeps its earlier icon: the old weather front reads better.
"""

IVORY = "#e9e4d4"
GUN = "#4a4f5e"
NIGHT = "#141c2a"
BRASS = "#e0ac4c"
RAY = "#ffe9a8"
OLIVE = "#6d7a48"
MOSS = "#3c4a30"
RED = "#ff4a3c"
RUST = "#c0532f"
BARK = "#9a5f34"
WOOD = "#6b3f24"
PETAL = "#f59ac0"
LEAF = "#5fb83a"
FOREST = "#2e6b2c"
SMOKE = "#cfd6de"
AMBER = "#f2a52c"
SHELL = "#d9662c"
CLOAK = "#8a5f3c"
HAZE = "#c9a2ff"
SAND = "#f0b04a"
ICE = "#d6f1ff"
FROST = "#8fcdf2"
DEEP = "#2c5a86"
SPOT = "#e5472e"
STORM = "#7a6a5a"
CREAM = "#f3dfae"
PINK = "#ff9cf0"


def line(d, color="ACC", width=8):
    """A stroke with its own ink outline."""
    return edge(d, INK, width + 7) + edge(d, color, width)


def ring(x, y, rx, ry, color, width=9, tilt=0):
    """A hoop, seen flat (rx = ry) or at an angle."""
    return (f'<g transform="rotate({tilt} {x} {y})"><ellipse cx="{x}" cy="{y}" rx="{rx}" ry="{ry}" fill="none" stroke="{INK}" stroke-width="{width + 7}"/>'
            f'<ellipse cx="{x}" cy="{y}" rx="{rx}" ry="{ry}" fill="none" stroke="{color}" stroke-width="{width}"/></g>')


def pool(x, y, rx, ry, color, inner=None):
    out = f'<ellipse cx="{x}" cy="{y}" rx="{rx}" ry="{ry}" fill="{color}" stroke="{INK}" stroke-width="4"/>'
    return out + (f'<ellipse cx="{x}" cy="{y}" rx="{rx * 0.66}" ry="{ry * 0.6}" fill="{inner}"/>' if inner else "")


def at(body, x, y, deg=0, s=1):
    """Place a shape that was drawn around 0,0."""
    return f'<g transform="translate({x} {y}) rotate({deg}) scale({s})">{body}</g>'


def leaf(x, y, deg=0, s=1, color=LEAF, dark=FOREST):
    """A leaf growing up from x,y."""
    return at(plate("M0 0Q-22 -14 -17 -36Q-12 -50 0 -62Q12 -50 17 -36Q22 -14 0 0Z", color)
              + paint("M2 -4Q18 -16 14 -36Q10 -47 2 -56Z", dark) + edge("M0 -4V-46", INK, 3), x, y, deg, s)


def shard(x, y, deg=0, s=1):
    """An ice shard, point up."""
    return at(plate("M0 -34L13 -12L9 24L0 34L-9 24L-13 -12Z", FROST) + paint("M-1 -28V30L-7 22L-10 -11Z", WHITE)
              + paint("M2 -27L10 -11L7 21L2 28Z", DEEP), x, y, deg, s)


def burst(x, y, r, color, n=8, inner=0.48, width=4):
    import math
    pts = []
    for i in range(2 * n):
        a, q = math.radians(-90 + i * 180 / n), r if i % 2 == 0 else r * inner
        pts.append(f"{x + q * math.cos(a):.1f} {y + q * math.sin(a):.1f}")
    return plate("M" + "L".join(pts) + "Z", color, width)


def puff(x, y, s=1, color=SMOKE, lit=WHITE):
    return at(plate("M-34 18Q-46 14 -44 0Q-40 -13 -26 -12Q-22 -32 -2 -32Q16 -32 20 -15Q40 -16 43 2Q44 18 30 20Z", color)
              + paint("M-38 3Q-35 -7 -22 -6Q-18 -26 -2 -26Q8 -26 13 -17Q-2 -18 -6 -6Q-12 6 -24 5Q-32 5 -36 11Z", lit), x, y, 0, s)


# --- Vesper

# Her scope, steady on the mark.
STEADY = (
    "".join(plate(f"M{x} 104V60Q{x} 40 {x + 13} 26Q{x + 26} 40 {x + 26} 60V104Z", GUN) + plate(f"M{x} 60Q{x} 40 {x + 13} 26Q{x + 26} 40 {x + 26} 60Z", BRASS, 3) + paint(f"M{x + 5} 66H{x + 10}V98H{x + 5}Z", SMOKE) for x in (8, 40))
    + plate("M74 104V48Q74 24 91 8Q108 24 108 48V104Z", "ACC") + paint("M80 98V50Q80 32 90 20V98Z", "#ffffff")
    + plate("M4 98H116V114H4Z", GUN) + edge("M66 26L58 18M114 24L122 16", "ACC", 6)
)

# The long rifle itself.
LONGSHOT = turn(
    plate("M-6 58L26 52V76L14 78L-4 90Z", GUN)
    + plate("M22 48H66V78H22Z", IVORY) + paint("M26 66H66V75H26Z", STEEL)
    + plate("M34 76H48L44 98H30Z", GUN)
    + plate("M24 28H60V42H24Z", GUN) + disc(62, 35, 10, "ACC", 3) + edge("M34 42V50M50 42V50", INK, 6)
    + plate("M66 54H128V72H66Z", STEEL)
    + edge("M76 53V73M90 53V73M104 53V73", INK, 11) + edge("M76 53V73M90 53V73M104 53V73", "ACC", 6)
    + plate("M118 48H134V78H118Z", IVORY), -45, -4, 2, 0.94)

# A horned mine, armed.
MINE = turn(
    line("M12 76Q12 104 62 106M112 76Q113 84 108 90", "ACC", 5)
    + "".join(turn(plate("M54 28L64 4L74 28Z", STEEL), a, 0, 6) for a in (-62, -31, 0, 31, 62))
    + disc(64, 70, 38, GUN) + paint("M32 62Q36 38 62 36Q44 48 42 72Q34 76 32 62Z", STEEL)
    + plate("M22 66H106V80H22Z", IVORY)
    + disc(64, 56, 14, "ACC") + dot(60, 52, 5, WHITE), 0, 0, 0, 0.93)

# Trigger and guard, one touch from firing.
TRIGGER = turn(
    plate("M12 18H116V46H12Z", IVORY) + paint("M16 34H112V42H16Z", STEEL) + edge("M80 24V36M90 24V36M100 24V36", INK, 4)
    + plate("M16 44H50L42 114H10Z", GUN) + edge("M22 66H40M20 80H38M18 94H36", INK, 4)
    + line("M48 84H78Q100 82 100 58V48", STEEL, 7)
    + plate("M60 44H80Q80 60 70 68Q62 74 60 84L50 80Q50 66 57 60Q61 54 60 44Z", "ACC") + edge("M70 48Q69 58 62 64", WHITE, 4), 0, 0, 0, 0.92)

# A lance of light thrown from orbit.
LANCE = turn(
    plate("M57 -20H71V60H57Z", IVORY) + edge("M64 -12V56", "ACC", 5)
    + ring(64, 14, 30, 10, STEEL, 7) + plate("M57 0H71V14H57Z", IVORY, 0) + edge("M57 0V14M71 0V14", INK, 4) + edge("M64 2V14", "ACC", 5)
    + plate("M64 142L38 72L50 50H78L90 72Z", "ACC") + paint("M62 132L44 72L54 56H62Z", WHITE)
    + edge("M30 86L40 116M98 86L88 116", "ACC", 6), 45, 6, -6, 0.86)

# --- Lagrange

# Lagrange's helmet, fixed inside his ring.
STATION = (
    ring(64, 82, 48, 17, "ACC", 8)
    + plate("M28 84V52Q28 14 64 14Q100 14 100 52V84L86 96H42Z", MOSS) + paint("M34 80V54Q35 24 60 20Q44 32 44 54V88Z", OLIVE)
    + plate("M56 8H72V34H56Z", "ACC", 3)
    + plate("M34 44H94V62H34Z", WHITE) + paint("M38 54H90V59H38Z", "ACC")
    + edge("M52 72H76M54 81H74", BRASS, 5)
    + edge("M16 82A48 17 0 0 0 112 82", INK, 15) + edge("M16 82A48 17 0 0 0 112 82", "ACC", 8)
)


def buoy(x, y, s=1):
    """Lagrange's brass gravity buoy."""
    return at(plate("M-14 -40H14L20 -24H-20Z", BRASS) + plate("M-20 40L-8 54H8L20 40Z", MOSS)
              + disc(0, 6, 33, BRASS) + paint("M-28 2Q-24 -20 -2 -22Q-14 -10 -16 12Z", RAY)
              + plate("M-35 -2H35V15H-35Z", MOSS) + disc(0, 6, 15, "ACC") + dot(-4, 2, 5, WHITE), x, y, 0, s)


# The gravity buoy drags everything in.
LOCK = (
    "".join(turn(plate("M50 2H78L64 20Z", "ACC"), a) for a in (45, 135, 225, 315))
    + "".join(turn(plate("M52 16H76L64 32Z", WHITE, 3), a) for a in (45, 225, 315))
    + buoy(64, 60, 0.98)
)

# One shield, circled by its partner.
CO_ORBIT = (
    ring(64, 64, 52, 19, BRASS, 7, -24)
    + plate("M64 14L100 28V62Q98 92 64 112Q30 92 28 62V28Z", "ACC") + paint("M34 32L64 20V104Q36 88 34 62Z", WHITE)
    + paint("M64 36L82 43V64Q80 80 64 90Z", MOSS) + paint("M64 36L46 43V64Q48 80 64 90Z", STEEL)
    + turn(edge("M12 64A52 19 0 0 0 116 64", INK, 14) + edge("M12 64A52 19 0 0 0 116 64", BRASS, 7), -24)
    + disc(109, 48, 13, BRASS) + dot(105, 44, 4, WHITE)
)

# The mooring bollard with its line pulled tight.
MOORING = (
    line("M62 62L122 12", IVORY, 9) + edge("M78 44L84 52M92 33L98 41M106 21L112 29", INK, 3)
    + plate("M14 98H92L100 114H6Z", MOSS)
    + plate("M34 48H72V100H34Z", BRASS) + paint("M38 50H48V98H38Z", RAY)
    + line("M30 66Q52 78 76 62M30 80Q52 92 76 78", IVORY, 9)
    + plate("M20 28Q20 20 30 20H76Q86 20 86 28V40Q86 50 76 50H30Q20 50 20 40Z", BRASS) + paint("M26 28Q26 25 32 25H72Q56 30 50 36H26Z", RAY)
)

# From the low orbit out to the far one.
TRANSFER = (
    ring(54, 68, 44, 44, STEEL, 4)
    + line("M54 94A30 30 0 0 1 24 64Q24 20 76 20Q86 21 92 26", "ACC", 12) + edge("M28 60Q32 25 74 22", WHITE, 4)
    + disc(54, 68, 21, BRASS) + paint("M39 64Q42 52 54 52Q46 60 48 76Q40 74 39 64Z", RAY)
    + at(plate("M-20 -17H4Q24 -14 28 0Q24 14 4 17H-20Z", IVORY) + plate("M-28 -12H-18V12H-28Z", MOSS) + disc(5, 0, 8, "ACC", 3), 94, 30, 32)
)

# --- Payload

# The designator on its tripod, beam on.
DESIGNATOR = (
    line("M50 72L28 110M58 72V114M66 72L84 108", GUN, 7)
    + edge("M88 46H118", RED, 9) + edge("M88 46H118", WHITE, 3)
    + plate("M14 26H74V72H14Z", OLIVE) + paint("M18 30H70V40H18Z", BRASS) + edge("M24 52H48M24 62H40", INK, 5)
    + plate("M26 12H58V26H26Z", GUN)
    + plate("M72 28H94V66H72Z", GUN) + disc(88, 47, 12, RED) + dot(85, 43, 4, WHITE)
)

# A strike mark, painted on the ground.
PAINT = (
    plate("M62 10Q86 8 98 26Q120 34 114 60Q122 76 104 86L104 100Q100 110 94 100L92 94Q78 108 62 104L60 116Q54 124 48 114L48 102Q26 100 24 82Q4 72 14 50Q12 26 36 24Q46 10 62 10Z", "ACC")
    + ring(63, 58, 29, 29, NIGHT, 9) + dot(63, 58, 29, "ACC") + edge("M63 29A29 29 0 1 1 62.9 29", NIGHT, 9)
    + edge("M63 14V38M63 78V100M18 58H42M84 58H108", NIGHT, 7)
    + dot(63, 58, 9, RED) + edge("M26 42Q30 32 40 31", WHITE, 5)
)

# Field glasses, both lenses lit.
OVERWATCH = turn(
    plate("M46 36H82V66H46Z", MOSS)
    + plate("M22 14H54V38L60 62V92H8V62L20 38Z", OLIVE) + plate("M74 14H106L108 38L120 62V92H68V62L74 38Z", OLIVE)
    + plate("M20 8H56V22H20Z", GUN) + plate("M72 8H108V22H72Z", GUN)
    + edge("M27 28V38L17 62M80 28V38L77 60", BRASS, 5)
    + disc(34, 86, 27, GUN) + disc(94, 86, 27, GUN) + disc(34, 86, 18, "ACC") + disc(94, 86, 18, "ACC")
    + edge("M23 84Q25 74 34 74M83 84Q85 74 94 74", WHITE, 5), 0, 0, 1, 0.93)

# She dives clear, smoke left behind.
EVAC = turn(
    puff(38, 88, 0.95)
    + line("M62 66L44 84L26 80M66 70L62 96L40 108", MOSS, 11)
    + plate("M52 42L82 36L92 52L70 80L52 70Z", OLIVE) + plate("M36 38L56 34L60 60L42 62Z", GUN)
    + line("M84 50L104 62L120 52M78 44L98 30", OLIVE, 10)
    + disc(94, 34, 18, MOSS) + paint("M80 30Q84 20 94 20Q88 26 87 34Z", OLIVE)
    + plate("M94 28L112 30V41L95 42Z", "ACC", 3), 0, 3, 0, 0.92)

# The beam comes down right here.
DANGER = turn(
    plate("M6 10H40V34H6ZM88 10H122V34H88Z", GUN) + edge("M18 11V33M29 11V33M99 11V33M110 11V33", "ACC", 4)
    + burst(64, 92, 46, RED, 10, 0.62) + burst(64, 92, 34, RAY, 10, 0.6, 0)
    + plate("M50 40H78L82 90Q64 100 46 90Z", "ACC") + paint("M58 42H70L72 90Q64 94 56 90Z", WHITE)
    + plate("M40 4H88V30L78 44H50L40 30Z", OLIVE) + paint("M45 8H64V38H52L45 28Z", BRASS), 0, 0, 3, 0.9)

# --- Bloom

# One open flower giving off pollen.
POLLINATE = (
    leaf(56, 92, -108, 0.8) + leaf(72, 92, 108, 0.8)
    + "".join(turn(plate("M64 58Q40 44 46 22Q52 8 64 14Q76 8 82 22Q88 44 64 58Z", PETAL) + paint("M61 48Q46 38 51 24Q54 16 61 19Z", WHITE), a, 0, -2)
              for a in (0, 72, 144, 216, 288))
    + disc(64, 62, 16, AMBER) + dot(59, 57, 5, RAY)
    + "".join(dot(x, y, 5, "ACC") for x, y in ((14, 30), (24, 12), (112, 26), (104, 10)))
)

# A green shoot taped to an old branch.
GRAFT = (
    leaf(62, 56, -52, 0.88) + leaf(68, 54, 36, 0.84)
    + line("M64 80Q62 62 66 44", LEAF, 9)
    + plate("M46 70L82 66L88 118H40Z", BARK) + paint("M50 74L62 73L60 118H45Z", "#c98a52")
    + plate("M40 72L88 66L89 78L41 84ZM41 88L90 82L91 93L42 100Z", IVORY, 3)
    + cross(24, 90, 15)
)

# A cap throwing off its spores.
SPORES = (
    at(puff(0, 0, 1.0, "ACC", RAY), 64, 40, 0, 1.22)
    + "".join(dot(x, y, 5, FOREST) for x, y in ((38, 32), (60, 22), (84, 34)))
    + plate("M52 78H76L80 116H48Z", IVORY) + paint("M56 82H64V112H53Z", WHITE)
    + plate("M20 84Q22 48 64 46Q106 48 108 84Q64 96 20 84Z", RUST) + paint("M27 80Q32 56 58 52Q42 62 41 83Z", "#ee8a5c")
    + dot(58, 66, 8, IVORY) + dot(82, 74, 7, IVORY)
)

# Bark strips woven into a shield.
WEAVE = turn(
    plate("M64 6L112 18V62Q108 98 64 122Q20 98 16 62V18Z", WOOD)
    + "".join(plate(d, c, 3) for d, c in (
        ("M22 22L50 15V42H22Z", BARK), ("M54 14L64 11L74 14V42H54Z", "#c98a52"), ("M78 15L106 22V42H78Z", BARK),
        ("M22 46H50V70H24Q22 64 22 58Z", "#c98a52"), ("M54 46H74V70H54Z", BARK), ("M78 46H106V58Q106 64 104 70H78Z", "#c98a52"),
        ("M25 74H50V103Q32 92 25 74Z", BARK), ("M54 74H74V108L64 115L54 108Z", "#c98a52"), ("M78 74H103Q96 92 78 103Z", BARK)))
    + edge("M27 26L44 22M58 20V38M28 51V62M59 80V100", RAY, 4)
    + leaf(90, 44, 40, 0.7, "ACC"), 0, 0, 0, 0.92)

# A full wreath around the cure.
VERDANT = (
    ring(64, 64, 38, 38, WOOD, 6)
    + "".join(turn(leaf(64, 30, 78, 0.6, "ACC" if a % 80 == 0 else LEAF), a) for a in range(0, 360, 40))
    + cross(64, 64, 25)
)

# --- Thrum


def hexa(x, y, r, color):
    h = r * 0.866
    return plate(f"M{x} {y - r}L{x + h:.1f} {y - r / 2}V{y + r / 2}L{x} {y + r}L{x - h:.1f} {y + r / 2}V{y - r / 2}Z", color)


# Honeycomb from the hive he keeps, running over.
HIVE = turn(
    plate("M76 88H92V108Q84 120 76 108Z", AMBER)
    + hexa(42, 36, 25, BARK) + hexa(86, 36, 25, BARK) + hexa(20, 74, 25, BARK) + hexa(64, 74, 25, BARK) + hexa(108, 74, 25, BARK)
    + "".join(hexa(x, y, 16, c) for x, y, c in ((42, 36, AMBER), (86, 36, "ACC"), (20, 74, AMBER), (64, 74, AMBER), (108, 74, AMBER)))
    + edge("M34 34L42 29M78 34L86 29M56 72L64 67", WHITE, 5), 0, 0, 2, 0.84)

# Three broods on one wheel: leaf, wasp and shell.
BROOD = (
    "".join(turn(plate("M64 64L21 39A50 50 0 0 1 107 39Z", c), a) for a, c in ((0, LEAF), (120, AMBER), (240, SHELL)))
    + leaf(64, 54, 0, 0.62, FOREST, "#1d4a1d")
    + at(plate("M-17 -9Q0 -20 17 -9Q15 10 0 24Q-15 10 -17 -9Z", NIGHT, 0) + edge("M-10 -2H10M-6 8H6", RAY, 5), 90, 79, -30)
    + at(plate("M-20 10Q-18 -14 0 -14Q18 -14 20 10Z", "#5a1f0c", 0) + edge("M-7 -10V8M7 -10V8", RAY, 4), 38, 78, 0)
    + disc(64, 64, 10, WHITE)
)

# A seedling breaking out of its pod.
SPROUT = (
    leaf(62, 68, -52, 1.0, "ACC", LEAF) + leaf(66, 68, 52, 1.0, "ACC", LEAF) + leaf(64, 62, 0, 0.74, LEAF)
    + line("M64 92V58", LEAF, 9)
    + plate("M20 88L36 80L46 90L56 78L66 90L78 78L88 90L104 80L108 90Q104 118 64 118Q24 118 20 88Z", BARK)
    + paint("M27 90L36 86L46 97L52 90L50 112Q30 106 27 90Z", "#c98a52")
)

# The paper nest and its first hornet.
NEST = turn(
    plate("M14 4H104V15H14Z", WOOD) + plate("M46 13H68V26H46Z", BARK)
    + plate("M57 20Q98 26 102 64Q102 96 57 118Q12 96 12 64Q16 26 57 20Z", IVORY)
    + paint("M16 58Q22 30 53 25Q36 40 34 98Q16 82 16 58Z", WHITE)
    + edge("M17 46Q56 60 97 46M13 68Q56 84 101 68M24 92Q56 106 90 92", BARK, 5)
    + disc(44, 74, 15, NIGHT)
    + plate("M88 66Q76 40 90 34Q104 36 98 64Z", WHITE, 3) + plate("M96 66Q100 40 114 42Q124 50 106 70Z", WHITE, 3)
    + at(plate("M-26 -4Q-22 -18 0 -17Q26 -15 32 6Q20 17 0 16Q-24 14 -26 -4Z", "ACC") + edge("M4 -14V13M17 -10V11", INK, 6)
         + plate("M30 -2L46 10L26 12Z", STEEL, 3) + disc(-24, 0, 12, NIGHT, 3) + dot(-28, -2, 4, WHITE), 88, 84, 24), 0, 2, 2, 0.94)

# A cannon beetle pushes out of its egg.
HATCH = turn(
    plate("M62 26L112 6L120 24L72 46Z", GUN) + plate("M104 4L118 0L126 24L114 30Z", STEEL)
    + plate("M22 84Q20 28 62 24Q104 30 106 84Z", SHELL) + paint("M29 76Q32 38 56 31Q44 46 44 80Z", "#ffb07a")
    + edge("M64 26V80M27 62Q64 48 101 62", INK, 5)
    + disc(48, 68, 6, WHITE, 3) + disc(80, 68, 6, WHITE, 3)
    + plate("M12 76L28 86L40 74L54 88L66 74L78 88L92 74L102 86L116 76Q118 122 64 122Q10 122 12 76Z", IVORY)
    + paint("M18 86L28 92L39 82L46 90L42 114Q20 108 18 86Z", WHITE), 0, -3, 2, 0.9)

# A hide grown over with thorns.
THORN = turn(
    "".join(turn(plate("M52 26Q66 18 74 0Q80 18 76 28Z", "ACC"), a) for a in range(0, 360, 40))
    + disc(64, 64, 40, FOREST) + paint("M29 58Q34 32 62 28Q44 42 42 66Q42 80 50 94Q30 84 29 58Z", LEAF)
    + ring(64, 64, 23, 23, BARK, 7) + disc(64, 64, 12, "ACC") + dot(60, 60, 4, WHITE), 0, 0, 0, 0.92)

# A hornet's sting, stabbing again and again.
STINGER = (
    edge("M10 58L26 42M8 84L20 72M54 118L66 106", "ACC", 7)
    + plate("M12 116L36 74L54 92Z", WHITE) + paint("M16 112L48 86L54 92Z", STEEL)
    + plate("M30 78Q28 46 58 22Q84 4 104 24Q124 44 106 70Q82 100 50 98Z", AMBER)
    + plate("M44 40L58 24Q86 34 104 72L88 87Q74 56 44 40Z", NIGHT, 0) + paint("M31 62L36 52Q60 66 74 95L60 99Q50 78 31 62ZM74 12L88 11Q108 24 118 44L114 58Q100 28 74 12Z", NIGHT)
    + plate("M30 78Q28 46 58 22Q84 4 104 24Q124 44 106 70Q82 100 50 98Z", "none")
    + edge("M42 56Q50 40 62 30", RAY, 5)
)

# The cannon flies his flag now.
COMMANDEER = turn(
    line("M34 62V10", BARK, 6) + plate("M38 8L82 20L38 38Z", "ACC") + paint("M42 14L64 20L42 24Z", WHITE)
    + plate("M20 60L96 36L106 64L38 92Q14 90 20 60Z", GUN) + paint("M28 62L94 41L97 50L30 73Z", STEEL)
    + plate("M92 30L108 26L120 62L104 68Z", STEEL)
    + disc(48, 90, 25, SHELL)
    + edge("M48 70V110M28 90H68M34 76L62 104M62 76L34 104", INK, 4) + disc(48, 90, 8, BRASS, 3), 0, 0, 0, 0.94)


def bramble(x, y, s, color):
    """A bramble minion, head down and charging right."""
    return at("".join(at(plate("M-9 0L0 -20L9 0Z", LEAF, 4), px, py, d) for px, py, d in ((-24, -20, -52), (-6, -30, -18), (14, -28, 16), (-32, 0, -86)))
              + plate("M-30 6Q-30 -30 4 -32Q34 -30 36 2Q36 30 6 32Q-28 32 -30 6Z", color)
              + paint("M-25 2Q-24 -24 2 -27Q-12 -14 -14 14Q-25 14 -25 2Z", RAY)
              + plate("M4 -10H37V8H8Z", NIGHT, 3) + edge("M14 -1H30", WHITE, 6), x, y, 0, s)


# The brambles charge together.
OVERRUN = turn(
    edge("M4 104H34M10 116H50", RAY, 6)
    + bramble(40, 36, 0.8, LEAF) + bramble(92, 42, 0.74, LEAF) + bramble(60, 78, 1.18, "ACC"), 0, 0, 2, 0.88)

# Two shots cross on one target.
CROSSFIRE = (
    "".join(turn(edge("M64 126V70", "ACC", 8) + plate("M50 48H78L74 72H54Z", BARK) + plate("M50 50Q50 18 64 2Q78 18 78 50Z", AMBER) + paint("M55 46Q55 24 63 12V46Z", WHITE), a, 0, 4)
            for a in (-45, 45))
    + burst(64, 62, 26, RAY, 8, 0.5) + dot(64, 62, 8, RED)
)

# A burning cannonball on the way down.
BOMBARD = turn(
    plate("M4 6L46 22L40 2L74 26L84 4L100 44L60 100L22 74L26 54L8 50L24 40Z", "ACC")
    + paint("M18 14L56 32L54 20L78 42L62 86L36 70L38 50L26 48L40 38Z", RAY)
    + disc(76, 76, 38, GUN) + paint("M43 70Q48 46 72 43Q56 56 54 82Q46 82 43 70Z", STEEL)
    + edge("M88 60L100 70L92 84", INK, 4) + dot(62, 60, 6, WHITE), 0, 0, 0, 0.92)

# --- Mirage


def keeper(x, y, robe, lit, face, s=1):
    """Mirage in the pointed hood, or a copy."""
    return at(plate("M-36 52L-24 0Q-28 -14 -18 -26L2 -52Q22 -36 22 -18Q24 -6 20 0L34 52Z", robe)
              + paint("M-29 48L-18 2Q-22 -14 -13 -24L1 -42Q-8 -24 -10 0L-14 48Z", lit)
              + plate("M-10 -18Q-8 -34 4 -34Q17 -32 17 -16Q16 0 4 2Q-9 0 -10 -18Z", NIGHT, 3)
              + plate("M-7 -20Q4 -28 14 -20V-9Q4 -4 -7 -9Z", face, 0), x, y, 0, s)


# The keeper, already fading into the glare.
SHIMMER = (
    '<g clip-path="inset(0 0 56px 0)">' + keeper(64, 62, CLOAK, "#b98a5e", SAND, 1.08) + "</g>"
    + line("M28 78Q40 70 52 78Q64 86 76 78Q88 70 100 78", "ACC", 9)
    + line("M34 95Q46 87 58 95Q70 103 82 95", HAZE, 7)
    + line("M46 110Q54 104 62 110Q68 114 74 110", WHITE, 4)
    + "".join(at(paint("M0 -13L3 -3L13 0L3 3L0 13L-3 3L-13 0L-3 -3Z", WHITE), x, y) for x, y in ((106, 28), (22, 42)))
)

# Heat ripples over a shield, the sun behind it.
HEAT_HAZE = (
    burst(42, 40, 36, SAND, 10, 0.7) + dot(42, 40, 19, RAY)
    + plate("M70 18L110 32V66Q106 96 70 116Q34 96 30 66V32Z", "ACC") + paint("M37 37L70 25V106Q39 90 37 66Z", HAZE)
    + edge("M42 50Q52 40 62 50Q72 60 82 50Q92 40 100 48M42 72Q52 62 62 72Q72 82 82 72Q92 62 98 70", INK, 13)
    + edge("M42 50Q52 40 62 50Q72 60 82 50Q92 40 100 48M42 72Q52 62 62 72Q72 82 82 72Q92 62 98 70", WHITE, 6)
)

# One ally, and one copy made of light.
DOUBLE = keeper(84, 60, "ACC", HAZE, WHITE, 0.98) + keeper(46, 68, CLOAK, "#b98a5e", SAND, 0.98)

# A round passes through her without touching.
HEAT_FADE = (
    edge("M4 78H96", INK, 15) + edge("M4 78H96", RAY, 7)
    + '<g opacity="0.8">' + keeper(60, 64, "ACC", HAZE, WHITE, 1.1) + "</g>"
    + edge("M34 78H82", WHITE, 4)
    + plate("M88 65H100Q116 67 122 78Q116 89 100 91H88Z", SAND) + paint("M92 69H100Q110 71 114 76H92Z", RAY)
)

# Palm, pool and dome.
OASIS = (
    '<path d="M10 100V72A54 58 0 0 1 118 72V100Z" fill="ACC" opacity="0.28"/>'
    + line("M12 100V70A52 56 0 0 1 116 70V100", HAZE, 5)
    + pool(64, 100, 52, 15, SAND) + pool(76, 101, 32, 9, "#3cb9e6", WHITE)
    + line("M48 98Q48 74 62 52", BARK, 9) + edge("M46 86L54 87M49 73L57 76", INK, 3)
    + "".join(leaf(62, 52, a, s) for a, s in ((-112, 0.62), (112, 0.62), (-66, 0.68), (66, 0.68), (-18, 0.56), (24, 0.56)))
    + disc(62, 53, 6, WOOD, 3)
)

# --- Oort

# Three shards on the belt.
BELT = (
    ring(64, 65, 40, 40, "ACC", 6)
    + "".join(turn(shard(64, 24, 90, 0.92), a, 0, 1) for a in (0, 120, 240))
    + disc(64, 65, 21, IVORY) + plate("M48 57H80Q80 71 64 73Q48 71 48 57Z", DEEP, 3) + edge("M55 63H73", WHITE, 5)
)


def cuff(d):
    return plate(d, IVORY)


# A shard leaves the glove.
FLING = (
    turn(cuff("M4 96L14 88L12 78L26 80L32 70L44 82L52 94L46 102L48 112L36 112L30 122L20 114L8 114Z")
           + plate("M34 82Q28 66 40 58L58 48Q70 44 76 54L82 70Q84 82 72 90L56 98Q46 98 40 90Z", DEEP)
           + paint("M39 78Q36 68 44 63L60 54Q54 64 58 76L48 86Z", FROST)
           + edge("M62 58L70 78M72 56L78 72", INK, 4), 0, -14, 14, 0.8)
    + edge("M42 26L54 38M88 78L98 88", "ACC", 6)
    + at(plate("M0 -42L20 -16L14 24L0 36L-14 24L-20 -16Z", FROST) + paint("M-1 -35V31L-11 22L-16 -15Z", WHITE) + paint("M3 -33L16 -15L11 21L3 28Z", DEEP), 86, 40, 45)
)

# The belt, offered on an open palm.
LEND = (
    shard(34, 38, -16, 0.84) + shard(98, 38, 16, 0.84) + shard(66, 32, 0, 0.94)
    + plate("M20 78H48Q56 86 70 84L96 72Q106 68 110 76Q122 74 120 84Q118 94 100 104Q84 114 62 114H20Z", DEEP)
    + paint("M24 82H46Q56 91 72 89L98 77Q104 75 106 79L78 95H24Z", FROST)
    + edge("M84 98L112 82M76 106L104 94", INK, 4)
    + plate("M36 88Q36 68 50 64Q60 62 60 72L56 92Q48 98 36 88Z", DEEP) + edge("M44 82Q45 73 52 70", FROST, 5)
    + cuff("M6 72L18 68L28 76L26 86L30 96L26 106L28 116L16 122L6 114Z")
)

# A skate, cutting frost.
GLIDE = (
    edge("M6 58H24M4 74H20", "ACC", 6)
    + line("M34 104H102Q116 104 118 92", STEEL, 6) + plate("M44 86H56V104H44ZM82 86H94V104H82Z", GUN, 3)
    + plate("M36 26H76V52L102 62Q114 68 112 88H36Z", DEEP) + paint("M41 34H54V82H41Z", FROST)
    + edge("M62 44L76 40M64 56L80 50", IVORY, 5)
    + cuff("M28 16L36 8L46 14L56 8L66 14L76 8L84 16L82 32L72 30L64 36L54 30L44 36L36 30L28 32Z")
    + edge("M10 117H40M52 117H104", WHITE, 5)
)

# Eight shards around everyone.
HELIOPAUSE = (
    "".join(turn(shard(64, 24, 0, 0.72), a) for a in range(0, 360, 45))
    + ring(64, 64, 25, 25, "ACC", 6) + disc(64, 64, 14, WHITE) + dot(64, 64, 8, "ACC")
)

# --- Rime


def hand(x, y, s, color):
    """The palm print from Rime's shield."""
    return at(edge("M-19 0L-24 -26M-6 -6L-8 -36M8 -6L10 -35M20 2L27 -22M-20 22L-38 6", INK, 21)
              + plate("M-28 -6Q0 -18 28 -4Q32 26 14 40H-12Q-28 28 -28 -6Z", color)
              + edge("M-19 0L-24 -26M-6 -6L-8 -36M8 -6L10 -35M20 2L27 -22M-20 22L-38 6", color, 13), x, y, 0, s)


# A hand frozen at the fingertips.
FROSTBITE = (
    hand(66, 70, 1.12, DEEP)
    + edge("M39 41L40 48M57 30V40M77 31V40M96 45L94 52M24 77L30 82", WHITE, 14)
    + paint("M42 88Q50 94 58 88L56 104L52 94L48 106ZM62 88H84L82 100L77 92L72 110L68 94L64 100Z", FROST)
    + edge("M40 72Q44 64 54 62", FROST, 5)
)

# A jousting lance cut from ice.
ICE_LANCE = turn(
    plate("M64 -22L80 66H48Z", FROST) + paint("M63 -8V62H52Z", WHITE) + paint("M66 -6L76 62H66Z", DEEP)
    + edge("M57 40L73 32M55 56L75 47", INK, 3)
    + plate("M34 66H94Q92 86 74 90H54Q36 86 34 66Z", IVORY) + paint("M40 70H60V86Q44 84 40 70Z", WHITE) + edge("M70 74H86", "#e8842c", 6)
    + plate("M57 90H71V126H57Z", GUN) + plate("M53 122H75V134H53Z", "#e8842c"), 45, 2, -2, 0.92)

# Ice rising out of a frozen patch.
CRYO = (
    pool(64, 96, 54, 19, DEEP, "ACC")
    + shard(30, 70, -18, 0.8) + shard(100, 70, 18, 0.8) + shard(46, 62, -8, 1.05) + shard(82, 60, 9, 1.05) + shard(64, 56, 0, 1.4)
)

# The cryo-pod door he hides behind, iced at the rim.
FROST_SHELL = turn(
    "".join(turn(shard(64, 16, 0, 0.62), a) for a in (-58, -30, 0, 30, 58, 122, 180, 238))
    + '<g transform="rotate(10 64 64)">'
    + plate("M64 12Q104 14 104 64Q104 114 64 118Q24 114 24 64Q24 14 64 12Z", GUN)
    + plate("M64 21Q95 23 95 64Q95 106 64 109Q33 106 33 64Q33 23 64 21Z", IVORY, 3)
    + disc(64, 52, 23, "ACC") + hand(65, 53, 0.4, NIGHT)
    + edge("M46 86H82M52 97H76", "#e8842c", 7) + "</g>", 0, 0, 0, 0.93)

# Somebody frozen solid.
FREEZE = (
    plate("M12 32L40 10H116L90 32Z", WHITE) + plate("M90 32L116 10V88L90 118Z", DEEP) + plate("M12 32H90V118H12Z", FROST)
    + line("M34 78L22 58M68 78L80 60", "#1d3f63", 7)
    + plate("M30 76Q50 66 72 76L66 106Q51 112 36 106Z", "#1d3f63", 3) + disc(51, 56, 15, "#1d3f63", 3) + edge("M44 55H58", WHITE, 5)
    + edge("M20 40H34M20 40V50M74 110L84 100M62 112L84 88M98 40L108 30M98 56L108 46", WHITE, 5)
)

# --- Gyre

# A cloud blowing hard.
SQUALL = turn(
    line("M46 52H96Q114 50 112 34Q108 22 96 26", "ACC", 8) + line("M50 72H120", CREAM, 8) + line("M46 92H80Q92 94 88 108Q82 116 74 110", "ACC", 8)
    + at(puff(0, 0, 1.0, STORM, CREAM), 40, 46, 0, 0.86) + at(puff(0, 0, 1.0, STORM, CREAM), 36, 86, 0, 0.78), 0, 3, 0, 0.92)


def band(y, w, h, dx, color):
    return plate(f"M{64 + dx - w} {y}Q{64 + dx} {y + h} {64 + dx + w} {y}L{64 + dx + w * 0.84:.0f} {y + h}Q{64 + dx} {y + 2 * h} {64 + dx - w * 0.84:.0f} {y + h}Z", color)


# The whole twister.
TWISTER = (
    pool(64, 24, 50, 13, "ACC", NIGHT)
    + band(100, 13, 13, -6, CREAM) + band(82, 23, 15, 6, "ACC") + band(64, 32, 16, 4, SPOT) + band(45, 41, 17, -3, CREAM) + band(26, 50, 17, 0, "ACC")
    + edge("M20 34Q36 42 56 43M30 54Q42 61 58 62M42 74Q50 79 60 79", WHITE, 4)
)

# A hurricane looking back.
EYE = (
    "".join(turn(plate("M64 12Q104 12 114 46Q92 30 70 34Q36 38 30 72Q16 60 20 44Q30 14 64 12Z", "ACC") + paint("M64 18Q36 20 26 48Q26 56 28 60Q38 30 72 28Q86 26 98 30Q86 18 64 18Z", CREAM), a) for a in (0, 180))
    + plate("M26 64Q64 24 102 64Q64 104 26 64Z", WHITE) + disc(64, 64, 17, SPOT) + dot(64, 64, 8, INK) + dot(58, 57, 5, WHITE)
)


def stripe(y0, y1, color, x=64, y=64, r=48):
    a, b = (r * r - (y0 - y) ** 2) ** 0.5, (r * r - (y1 - y) ** 2) ** 0.5
    return paint(f"M{x - a:.1f} {y0}H{x + a:.1f}A{r} {r} 0 0 1 {x + b:.1f} {y1}H{x - b:.1f}A{r} {r} 0 0 1 {x - a:.1f} {y0}Z", color)


# The banded planet and its red storm.
RED_SPOT = (
    disc(64, 64, 51, CREAM)
    + stripe(22, 34, "#d08a4a") + stripe(44, 54, "#e8b05e") + stripe(62, 88, "#d08a4a") + stripe(97, 106, "#a8683c")
    + pool(56, 72, 32, 19, CREAM) + pool(56, 72, 25, 13, SPOT) + edge("M40 72Q46 62 58 64Q70 66 66 74Q60 80 52 75", RAY, 4)
    + edge("M27 42Q34 26 50 21", WHITE, 5)
)

# --- Geyser

# A sheet of ice giving way.
CRUST = (
    line("M40 30Q32 20 42 10M64 34Q54 22 66 6M88 30Q80 20 90 10", SMOKE, 7)
    + plate("M6 70L24 48L52 52L70 40L106 46L122 70L114 96L80 104L62 120L30 108L10 96Z", DEEP)
    + plate("M6 68L24 46L52 50L70 38L106 44L122 68L108 84L80 88L62 104L30 92L12 82Z", FROST) + paint("M13 68L27 51L54 55L58 62L36 74L28 85Z", WHITE)
    + edge("M64 68L46 60L36 68L10 66M64 68L84 58L88 46L106 44M64 68L82 77L108 74M64 68L54 82L62 102", INK, 12)
    + edge("M64 68L46 60L36 68L14 67M64 68L84 58L88 47L102 45M64 68L82 77L104 75M64 68L54 82L61 98", "ACC", 6)
    + plate("M46 66L56 56L72 56L84 66L74 78L56 80Z", NIGHT) + dot(65, 67, 8, WHITE)
)

# The ground tears open in one long line.
CRACKLINE = turn(
    plate("M-6 86L24 58L30 40L60 26L70 4H122L128 44L112 66L98 76L96 92L66 102L60 124H2Z", "#4f88b8") + edge("M2 84L28 60L34 43L63 29L73 8", ICE, 5)
    + plate("M2 98L36 78L34 66L64 58L62 42L92 36L90 22L126 4L118 26L112 48L84 56L86 72L56 80L58 96L30 104L16 124Z", DEEP)
    + plate("M10 106L44 86L42 74L72 65L70 50L99 42L98 28L118 14L108 40L78 50L80 66L50 74L52 90L26 98Z", "ACC", 0)
    + edge("M18 104L48 88L46 76L76 66L74 52L104 42L112 24", WHITE, 4)
    + "".join(at(plate("M-9 30Q-14 -4 0 -30Q14 -4 9 30Z", "ACC", 4) + paint("M-4 24Q-7 -2 0 -18V24Z", WHITE), x, y, 0, s) for x, y, s in ((34, 58, 0.95), (66, 32, 0.95))), 0, 0, 0, 0.9)

# A crab inside its own steam.
MANTLE = turn(
    puff(30, 38, 0.66) + puff(98, 38, 0.66) + puff(64, 28, 0.84)
    + line("M34 74L14 82L10 108M44 82L30 96L32 118M94 74L114 82L118 108M84 82L98 96L96 118", DEEP, 8)
    + plate("M20 78Q22 44 64 40Q106 44 108 78Q64 104 20 78Z", FROST) + paint("M27 74Q32 50 62 46L48 66L52 86Q36 82 27 74Z", WHITE)
    + paint("M80 68L100 60Q102 68 101 75Q90 84 76 87Z", DEEP)
    + edge("M64 42L48 66L52 88M48 66L26 70M64 42L80 68L76 88M80 68L102 70", INK, 4)
    + edge("M56 80L60 82M68 82L72 80", "ACC", 7), 0, 0, 0, 0.9)

# A spout standing on its hole.
BLOWHOLE = (
    pool(64, 106, 48, 13, FROST) + pool(64, 105, 32, 7, NIGHT)
    + plate("M53 104Q58 74 54 56Q46 44 34 52Q26 62 30 74Q18 74 14 58Q12 34 34 28Q54 24 64 42Q74 24 94 28Q116 34 114 58Q110 74 98 74Q102 62 94 52Q82 44 74 56Q70 74 75 104Z", "ACC")
    + paint("M58 100Q63 72 60 54Q50 34 32 42Q22 48 21 60Q14 40 34 34Q54 32 65 54Q67 74 65 100Z", WHITE)
    + drop(64, 20, 0.62) + drop(40, 90, 0.42) + drop(90, 90, 0.42)
)

# An ice volcano going off.
CRYOVOLCANO = turn(
    plate("M64 2L74 22L92 8L88 30L110 28L86 54H42L18 28L40 30L36 8L54 22Z", "ACC") + paint("M64 14L70 32L82 22L78 50H50L46 22L58 32Z", WHITE)
    + plate("M44 50Q64 60 84 50L118 116H10Z", DEEP) + paint("M44 53Q50 57 56 58L44 112H17Z", FROST)
    + plate("M42 50Q64 62 86 50L98 74L86 70L78 84L66 72L54 88L46 72L30 76Z", WHITE, 3)
    + edge("M64 86L58 98L66 112", "ACC", 6), 0, 0, 1, 0.95)

# --- Coil

IRON = "#76606c"
COPPER = "#b5652f"

# A charged magnet, plus and minus.
POLARITY = (
    edge("M50 14L58 26L68 12L78 26", INK, 13) + edge("M50 14L58 26L68 12L78 26", WHITE, 5)
    + plate("M14 34H48V66Q48 80 64 80Q80 80 80 66V34H114V68Q112 112 64 114Q16 112 14 68Z", "ACC")
    + paint("M19 54H28V68Q30 100 58 108Q22 104 19 68Z", PINK)
    + plate("M14 24H48V52H14Z", IVORY) + plate("M80 24H114V52H80Z", IVORY)
    + edge("M23 38H39M31 30V46M89 38H105", NIGHT, 6)
)


def arm():
    """Coil's gauntlet, reaching right from 0,0: forearm, glowing coils, copper fist."""
    return (plate("M-8 -22H50V22H-8Z", IRON)
            + "".join(edge(f"M{x} -23V23", INK, 12) + edge(f"M{x} -22V22", PINK, 7) for x in (7, 30))
            + plate("M46 -30H60V30H46Z", GUN)
            + plate("M56 -30H80Q98 -30 100 -14V16Q98 30 80 30H56Z", COPPER)
            + "".join(plate(f"M80 {y}H98Q106 {y} 106 {y + 7}Q106 {y + 15} 98 {y + 15}H80Z", "#e09455", 3) for y in (-30, -15, 0, 15))
            + plate("M60 -14H84Q90 -6 84 2H60Z", "ACC", 3))


# A bar magnet, spinning.
SPIN = (
    turn(plate("M10 44H64V84H10Z", "ACC") + paint("M14 48H60V58H14Z", PINK) + plate("M64 44H118V84H64Z", IVORY) 
         + edge("M28 75V55L45 75V55", WHITE, 6) + edge("M101 56Q84 50 83 59Q84 65 92 65Q102 66 100 73Q96 80 82 74", NIGHT, 6), -38, 0, 0, 0.84)
    + "".join(turn(line("M22 52Q24 22 56 14", PINK, 7) + plate("M52 0L76 12L56 28Z", PINK), a) for a in (0, 180))
)

# Both poles come down through one fist.
SLAM = turn(
    burst(64, 92, 58, "ACC", 11, 0.6) + pool(64, 112, 54, 11, GUN)
    + at(arm(), 64, 16, 90, 0.84), 0, 0, -1, 0.9)

# A coil-charged punch.
FIST = (
    edge("M4 30H26M4 98H24", "ACC", 6)
    + at(arm(), 14, 64, 0, 0.94)
    + bolt(98, 20, 0.86)
)

# Everything iron is dragged into the field.
COLLAPSE = (
    "".join(turn(plate("M50 2H78V18H90L64 42L38 18H50Z", IVORY if a % 180 == 45 else "ACC") + paint("M55 7H61V24H52L64 35V7Z", "#ffffff"), a) for a in (45, 135, 225, 315))
    + disc(64, 64, 25, GUN) + disc(64, 64, 17, "ACC", 3) + bolt(64, 64, 0.62, "#ffffff")
)

V3 = {
    "vesper_passive": STEADY, "vesper_q": LONGSHOT, "vesper_w": MINE, "vesper_e": TRIGGER, "vesper_r": LANCE,
    "lagrange_passive": STATION, "lagrange_q": LOCK, "lagrange_w": CO_ORBIT, "lagrange_e": MOORING, "lagrange_r": TRANSFER,
    "payload_passive": DESIGNATOR, "payload_q": PAINT, "payload_w": OVERWATCH, "payload_e": EVAC, "payload_r": DANGER,
    "bloom_passive": POLLINATE, "bloom_q": GRAFT, "bloom_w": SPORES, "bloom_e": WEAVE, "bloom_r": VERDANT,
    "drone_druid_passive": HIVE, "drone_druid_q": BROOD,
    "drone_druid_w1": THORN, "drone_druid_w2": STINGER, "drone_druid_w3": COMMANDEER,
    "drone_druid_e1": OVERRUN, "drone_druid_e2": CROSSFIRE, "drone_druid_e3": BOMBARD,
    "drone_druid_r1": SPROUT, "drone_druid_r2": NEST, "drone_druid_r3": HATCH,
    "mirage_passive": SHIMMER, "mirage_q": HEAT_HAZE, "mirage_w": DOUBLE, "mirage_e": HEAT_FADE, "mirage_r": OASIS,
    "oort_passive": BELT, "oort_q": FLING, "oort_w": LEND, "oort_e": GLIDE, "oort_r": HELIOPAUSE,
    "rime_passive": FROSTBITE, "rime_q": ICE_LANCE, "rime_w": CRYO, "rime_e": FROST_SHELL, "rime_r": FREEZE,
    "gyre_q": SQUALL, "gyre_w": TWISTER, "gyre_e": EYE, "gyre_r": RED_SPOT,
    "geyser_passive": CRUST, "geyser_q": CRACKLINE, "geyser_w": MANTLE, "geyser_e": BLOWHOLE, "geyser_r": CRYOVOLCANO,
    "coil_passive": POLARITY, "coil_q": SPIN, "coil_w": SLAM, "coil_e": FIST, "coil_r": COLLAPSE,
}

# Size for drawings that would be cut off at the picture's edge.
FIT = {"coil_w": (0, -1, 0.88), "bloom_w": (0, 2, 0.92), "oort_r": (0, 0, 0.92), "coil_q": (0, 0, 0.92), "mirage_e": (0, 0, 0.92),
       "lagrange_e": (0, 0, 0.92), "payload_r": (0, 2, 0.94), "geyser_passive": (0, 1, 0.94), "geyser_q": (0, 0, 0.94), "vesper_q": (0, 0, 0.94)}
for _key, (_dx, _dy, _size) in FIT.items():
    V3[_key] = turn(V3[_key], 0, _dx, _dy, _size)
