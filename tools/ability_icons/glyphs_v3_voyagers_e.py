"""Kessler, Monolith, Ferrite, Quasar and Stowaway.

Monolith's passive keeps its earlier icon: the old slab reads better.
"""
import math

IVORY = "#e9e4d4"
NIGHT = "#0c0a18"
COPPER_HOT = "#e8843c"
RUST = "#a8502c"
RUST_LIGHT = "#d98154"
SLATE = "#6f6c8c"
PALE = "#b9b5d6"
GOLD = "#e0ac4c"
HOT = "#ffe07a"
RED = "#e2503f"
BLUE = "#3f8fe0"
WOOD = "#9a6a42"
WOOD_LIGHT = "#cf9a66"
CLOTH = "#5b4390"
CLOTH_LIGHT = "#8a6cc8"


def line(d, color="ACC", width=8):
    """A stroke with its own ink outline."""
    return edge(d, INK, width + 7) + edge(d, color, width)


def ring(x, y, rx, ry, color="ACC", width=6, tilt=0):
    """A hoop around (x, y)."""
    return (f'<g transform="rotate({tilt} {x} {y})">'
            + line(f"M{x - rx} {y}A{rx} {ry} 0 1 1 {x + rx} {y}A{rx} {ry} 0 1 1 {x - rx} {y}Z", color, width) + "</g>")


def gear(x, y, r, color=STEEL, teeth=8):
    """A cog with a hole."""
    p = []
    for i in range(teeth):
        a = 2 * math.pi * i / teeth
        for da, rr in ((-0.24, 0.74), (-0.15, 1), (0.15, 1), (0.24, 0.74)):
            p.append(f"{x + r * rr * math.cos(a + da):.1f} {y + r * rr * math.sin(a + da):.1f}")
    return plate("M" + "L".join(p) + "Z", color) + disc(x, y, r * 0.32, NIGHT, 3)


def nut(x, y, r, color=LIGHT):
    p = "L".join(f"{x + r * math.cos(math.pi / 3 * i):.1f} {y + r * math.sin(math.pi / 3 * i):.1f}" for i in range(6))
    return plate("M" + p + "Z", color) + disc(x, y, r * 0.42, NIGHT, 3)


def burst(x, y, r, n, color, inner=0.55, start=0):
    p = []
    for i in range(n * 2):
        a = math.pi * i / n + start
        rr = r if i % 2 == 0 else r * inner
        p.append(f"{x + rr * math.cos(a):.1f} {y + rr * math.sin(a):.1f}")
    return plate("M" + "L".join(p) + "Z", color)


def pool(x, y, rx, ry, color):
    return f'<ellipse cx="{x}" cy="{y}" rx="{rx}" ry="{ry}" fill="{color}" stroke="{INK}" stroke-width="4"/>'


# --- Kessler

CASCADE = (
    ring(64, 64, 42, 42, "ACC", 6)
    + gear(32, 34, 25) + nut(97, 32, 21)
    + turn(plate("M12 78H52L46 96L54 116H16L20 98Z", COPPER_HOT) + paint("M18 83H44L41 92H22Z", HOT), 0, 0, -2)
    + plate("M80 74L110 84L104 100L88 112L72 96Z", "ACC") + paint("M83 80L103 87L84 92L79 90Z", "#ffffff")
)

SHRAPNEL = (
    "".join(turn(plate("M64 2L76 30L68 46H58L52 26Z", c) + paint("M63 11L67 30L63 41H60L56 27Z", "#ffffff"), a) for a, c in
            ((0, LIGHT), (52, COPPER_HOT), (104, LIGHT), (154, STEEL), (206, LIGHT), (258, COPPER_HOT), (308, STEEL)))
    + burst(64, 64, 25, 8, "ACC") + dot(64, 64, 9, "#ffffff")
)

SCRAP_FIELD = (
    ring(64, 98, 52, 15, "ACC", 6)
    + plate("M12 96L24 66L48 58L60 34L84 40L92 62L110 70L118 96Q64 116 12 96Z", "#566080")
    + turn(plate("M8 40H70V54H8Z", COPPER_HOT) + paint("M12 43H66V47H12Z", HOT) + plate("M2 36H16V58H2Z", STEEL, 3), -34, 10, 22, 0.9)
    + gear(76, 48, 28) + nut(100, 80, 17) + plate("M26 72L60 68L64 98L34 102Z", STEEL) + paint("M31 76L55 73L56 80L33 83Z", LIGHT)
)

CLEAR_ORBIT = (
    ring(64, 64, 55, 22, "ACC", 7, -22)
    + disc(64, 64, 34, "#2d6fb0") + paint("M36 54Q42 34 62 32Q56 44 44 48Q42 56 36 60Z", "#8fd0ff")
    + cross(64, 64, 20)
    + f'<g transform="rotate(-22 64 64)">{line("M9 66Q28 86 64 86Q100 86 119 66", "ACC", 7)}</g>'
)

SYNDROME = (
    burst(66, 66, 38, 9, COPPER_HOT) + burst(66, 66, 24, 9, HOT)
    + turn(plate("M-8 48H34V80H-8Z", "#2d6fb0") + edge("M6 50V78M20 50V78M-6 64H32", LIGHT, 3) + plate("M32 58H44V70H32Z", STEEL, 3)
           + plate("M42 40H62L56 54L64 66L54 76L60 90H42Z", IVORY) + paint("M46 44H56L51 55L55 62H46Z", "#ffffff"), -30, -2, 6, 0.96)
    + turn(plate("M94 48H136V80H94Z", "#2d6fb0") + edge("M108 50V78M122 50V78M96 64H134", LIGHT, 3) + plate("M84 58H96V70H84Z", STEEL, 3)
           + plate("M72 40H86V90H70L76 78L66 66L74 54Z", GOLD) + paint("M78 44H82V86H78Z", HOT), -30, 2, -10, 0.96)
)

# --- Monolith

GRAV_WELL = (
    plate("M6 34Q64 -2 122 34Q104 52 84 70Q74 84 72 114H56Q54 84 44 70Q24 52 6 34Z", "#35206a")
    + edge("M14 34Q64 60 114 34M34 56Q64 74 94 56M50 78Q64 88 78 78", "ACC", 5) + edge("M64 24V108M38 26Q50 60 58 108M90 26Q78 60 70 108", CLOTH_LIGHT, 3)
    + ring(64, 30, 54, 17, "ACC", 6) + disc(64, 26, 17, IVORY) + dot(58, 20, 5, "#ffffff")
)

MASS_SHELL = (
    disc(64, 64, 26, "ACC") + dot(64, 64, 13, "#ffffff")
    + "".join(turn(plate("M64 4L98 14L90 38L64 32L38 38L30 14Z", SLATE) + paint("M64 9L90 17L88 23L64 16L40 23L38 17Z", PALE), a) for a in range(0, 360, 60))
)

GRAVITY_HOOK = (
    line("M4 24Q22 6 34 20T62 22", "ACC", 8)
    + edge("M70 34V66Q70 96 46 98Q22 98 20 74", INK, 25) + edge("M70 34V66Q70 96 46 98Q22 98 20 74", SLATE, 17) + edge("M65 38V66Q64 86 46 91", PALE, 5)
    + plate("M2 82L16 44L42 74Z", SLATE) + paint("M10 74L17 54L23 62Z", PALE)
    + plate("M52 12H90V42H52Z", PALE) + disc(71, 27, 9, "ACC", 3) + edge("M96 52L110 46M98 70H114", "ACC", 6)
)

SINGULARITY = (
    turn(plate("M2 64Q24 34 64 34Q104 34 126 64Q104 94 64 94Q24 94 2 64Z", "ACC") + paint("M14 63Q32 42 64 41Q96 42 114 63Q92 52 64 52Q36 52 14 63Z", "#ffffff"), -20)
    + edge("M64 24A40 40 0 0 1 104 64", IVORY, 7) + edge("M64 104A40 40 0 0 1 24 64", IVORY, 7)
    + disc(64, 64, 30, "#05040c", 5) + edge("M38 64A26 26 0 0 1 64 38", CLOTH_LIGHT, 4)
    + plate("M20 18L34 14L38 28L24 32Z", SLATE, 3) + plate("M96 96L108 90L114 104L102 110Z", SLATE, 3)
)

# --- Ferrite

FERROUS = (
    plate("M22 40L40 12H88L106 40L110 76L88 114H40L18 76Z", RUST) + paint("M28 42L43 18H64L52 40L30 60Z", RUST_LIGHT)
    + edge("M44 14L52 40H78L86 14M20 74L44 80M108 74L84 80", INK, 4)
    + plate("M26 46H102L94 66H72L64 58L56 66H34Z", NIGHT, 3) + plate("M36 50H56L50 60H40ZM72 50H92L88 60H78Z", HOT, 2)
    + plate("M44 82H84L78 114L70 100L64 120L58 100L50 114Z", DARK) + edge("M52 88H76", STEEL, 4)
)

ORE_THROW = (
    edge("M4 48H22M2 72H16M8 96H24", "ACC", 7)
    + plate("M44 20L84 10L114 34L118 72L92 106L52 108L26 82L26 46Z", RUST) + paint("M47 25L82 16L70 42L32 50Z", RUST_LIGHT)
    + edge("M70 42L28 50M70 42L84 12M70 42L86 74M86 74L116 72M86 74L54 106", INK, 4)
    + plate("M54 56L70 50L80 66L70 84L50 80Z", "ACC", 3) + paint("M57 60L68 55L72 63L58 70Z", "#ffffff")
)

POLARITY = (
    plate("M64 8A56 56 0 0 0 64 120Z", BLUE) + plate("M64 8A56 56 0 0 1 64 120Z", RED)
    + edge("M20 60A44 44 0 0 1 56 18", "#a9d6ff", 5) + edge("M44 64H22M84 64H106M95 53V75", "#ffffff", 8)
    + plate("M64 40L82 52V76L64 90L46 76V52Z", GOLD) + paint("M64 46L76 54L52 72V55Z", HOT)
)

RAIL_SLIDE = (
    "".join(plate(f"M{64 - w} {y}H{64 + w}V{y + h}H{64 - w}Z", WOOD, 3) for w, y, h in ((24, 14, 7), (33, 32, 9), (43, 54, 11), (56, 80, 14)))
    + plate("M48 4H56L38 116H18ZM72 4H80L110 116H90Z", STEEL) + paint("M50 8H53L30 112H23ZM75 8H78L104 112H98Z", LIGHT)
    + line("M46 94L64 76L82 94M50 66L64 52L78 66M54 42L64 32L74 42", "ACC", 7)
)

FERRITE_SLAM = (
    plate("M2 104L28 94L44 106L64 96L84 106L100 94L126 104L114 120H14Z", GOLD) + edge("M30 104L24 116M64 100V118M98 104L104 116", INK, 4)
    + plate("M38 4H90V26H38Z", STEEL) + paint("M42 8H86V13H42Z", LIGHT)
    + plate("M26 24H102L112 48L108 66H20L16 48Z", RUST) + paint("M30 29H66L54 46L22 48Z", RUST_LIGHT) + edge("M66 28L56 46L68 62M56 46L22 50", INK, 4)
    + "".join(plate(f"M{x} 60L{x + 5} 54H{x + 19}L{x + 24} 60V84L{x + 18} 94H{x + 6}L{x} 84Z", c) + paint(f"M{x + 4} 61L{x + 7} 58H{x + 17}L{x + 14} 72H{x + 4}Z", RUST_LIGHT) for x, c in ((14, RUST), (39, RUST), (64, RUST), (89, RUST)))
)

# --- Quasar

FEED = (
    disc(64, 64, 52, CLOTH) + paint("M18 52Q26 22 58 17Q36 32 28 56Z", CLOTH_LIGHT)
    + plate("M18 50Q64 30 110 50Q114 64 110 80Q64 104 18 80Q14 64 18 50Z", NIGHT)
    + "".join(plate(f"M{x} {y}H{x + 19}L{x + 9.5} {y + 23}Z", IVORY, 3.5) for x, y in ((22, 43), (43, 37), (66, 37), (87, 43)))
    + "".join(plate(f"M{x} {y}H{x + 19}L{x + 9.5} {y - 21}Z", IVORY, 3.5) for x, y in ((32, 92), (54, 97), (77, 92)))
    + disc(40, 28, 7, "ACC", 3) + disc(64, 22, 7, "ACC", 3) + disc(88, 28, 7, "ACC", 3)
)

PULSE = (
    "".join(ring(x, 64, 10, r, c, 7) for x, r, c in ((60, 38, "ACC"), (86, 29, IVORY), (108, 20, "ACC")))
    + line("M30 64H112", "ACC", 20) + edge("M30 64H112", "#ffffff", 9)
    + "".join(edge(f"M{x} {64 - r}A10 {r} 0 0 0 {x} {64 + r}", INK, 14) + edge(f"M{x} {64 - r}A10 {r} 0 0 0 {x} {64 + r}", c, 7) for x, r, c in ((60, 38, "ACC"), (86, 29, IVORY), (108, 20, "ACC")))
    + plate("M8 38H26L40 50V78L26 90H8Z", CLOTH) + paint("M12 43H24L34 52V58H12Z", CLOTH_LIGHT)
)

LENSING = (
    disc(68, 50, 38, GOLD) + disc(68, 50, 28, "#86a9ea", 3) + paint("M46 48Q48 32 64 28Q54 38 54 52Z", "#ffffff")
    + line("M14 50H68V112", "ACC", 14) + edge("M14 50H68V112", "#ffffff", 5) + burst(68, 50, 17, 4, "#ffffff", 0.35)
)

RECOIL = (
    burst(88, 40, 38, 9, "ACC", 0.55, 0.2) + burst(88, 40, 21, 9, "#ffffff", 0.55, 0.2)
    + plate("M8 118L14 62L30 76L66 40L88 62L52 98L66 112Z", CLOTH_LIGHT) + paint("M16 102L20 74L31 84L66 50L73 57L32 98Z", IVORY)
)

QUASAR_BEAM = (
    plate("M40 74L98 8H120V28L54 90Z", "ACC") + paint("M46 76L102 13H115V24L52 84Z", "#ffffff")
    + '<g transform="rotate(-24 52 82)">' + pool(52, 82, 46, 25, CLOTH) + pool(52, 82, 36, 17, "ACC") + pool(52, 82, 27, 12, HOT) + "</g>"
    + disc(52, 82, 14, "#05040c", 4) + edge("M43 80A9 9 0 0 1 52 73", "#ffffff", 3)
)

# --- Stowaway


def eyes(x, y, s=1):
    """Her two mismatched lenses."""
    return disc(x - 13 * s, y, 9 * s, "ACC", 3) + dot(x - 15 * s, y - 2 * s, 3 * s, "#ffffff") + disc(x + 13 * s, y, 6.5 * s, IVORY, 3)


FREE_RIDE = turn(
    plate("M8 32H120V50Q108 52 108 64Q108 76 120 78V96H8V78Q20 76 20 64Q20 52 8 50Z", IVORY) + paint("M13 37H115V44H13Z", "#ffffff")
    + "".join(edge(f"M88 {y}V{y + 7}", INK, 4) for y in (40, 54, 68, 82))
    + plate("M32 50H76V78H32Z", CLOTH, 3) + eyes(54, 64, 0.8) + edge("M98 56V72", "ACC", 6), -18)

GUT_HOOK = (
    turn(plate("M50 82V44Q50 18 74 4Q88 22 86 40Q74 34 74 46Q76 54 88 56L80 82Z", STEEL) + paint("M55 80V46Q55 26 72 12Q64 34 64 48V80Z", "#ffffff")
         + plate("M42 80H88V92H42Z", GOLD) + plate("M52 90H78L74 124H56Z", CLOTH) + edge("M56 100H75M57 111H74", CLOTH_LIGHT, 4), 38, 0, 2)
    + line("M12 62Q14 26 48 14", "ACC", 7)
)

STOW = (
    plate("M14 56H114V114H14Z", WOOD) + paint("M19 61H109V69H19Z", WOOD_LIGHT) + edge("M16 86H112", INK, 4)
    + plate("M20 56Q22 26 64 22Q106 26 108 56Z", NIGHT) + plate("M28 56Q32 28 64 24Q96 28 100 56Z", CLOTH) + plate("M38 56Q42 36 64 34Q86 36 90 56Z", NIGHT, 3) + eyes(64, 48)
    + turn(plate("M8 14H120V30H8Z", WOOD) + paint("M12 17H116V21H12Z", WOOD_LIGHT), -9, 0, -6)
    + plate("M12 56H28V114H12ZM100 56H116V114H100Z", STEEL, 3) + plate("M52 76H76V98H52Z", IVORY, 3) + edge("M58 87H70", "ACC", 5)
)

JUMP_SHIP = (
    edge("M8 26L26 38M4 54L20 60M30 6L42 20", "ACC", 7)
    + plate("M12 88Q20 60 44 46L90 36L104 68Q84 84 66 82L58 104L46 90L34 108L28 92Z", CLOTH) + paint("M22 84Q30 64 50 52L74 47Q48 62 34 86Z", CLOTH_LIGHT)
    + plate("M60 34Q78 12 104 26Q120 38 116 62Q104 80 82 76Q58 64 60 34Z", CLOTH) + plate("M76 40Q90 30 104 42Q110 54 104 64Q92 70 80 62Q72 52 76 40Z", NIGHT, 3)
    + turn(eyes(92, 52, 0.8), 0) + turn(plate("M78 82L92 74L122 104L118 116L104 112Z", STEEL) + paint("M84 82L91 79L115 104Z", "#ffffff"), 0, -4, 6)
)

BREAKOUT = (
    burst(64, 62, 58, 11, "ACC", 0.62) + burst(64, 62, 38, 11, "#ffffff", 0.7)
    + turn(plate("M2 78H40V116H2Z", WOOD) + paint("M6 82H36V88H6Z", WOOD_LIGHT) + plate("M2 78H14V116H2Z", STEEL, 3), -16, 0, 4)
    + turn(plate("M88 78H126V116H88Z", WOOD) + paint("M92 82H122V88H92Z", WOOD_LIGHT), 16, 0, 4)
    + turn(plate("M4 8H44V22H4Z", WOOD) + paint("M8 11H40V14H8Z", WOOD_LIGHT), -34, 2, 8) + turn(plate("M84 8H124V22H84Z", WOOD) + paint("M88 11H120V14H88Z", WOOD_LIGHT), 34, -2, 8)
    + plate("M36 88Q32 38 64 28Q96 38 92 88Q64 104 36 88Z", CLOTH) + plate("M46 74Q46 48 64 44Q82 48 82 74Q64 86 46 74Z", NIGHT, 3) + eyes(64, 64, 0.9)
)

V3 = {
    "kessler_passive": CASCADE, "kessler_q": SHRAPNEL, "kessler_w": SCRAP_FIELD, "kessler_e": CLEAR_ORBIT, "kessler_r": SYNDROME,
    "monolith_q": GRAV_WELL, "monolith_w": MASS_SHELL, "monolith_e": GRAVITY_HOOK, "monolith_r": SINGULARITY,
    "ferrite_passive": FERROUS, "ferrite_q": ORE_THROW, "ferrite_w": POLARITY, "ferrite_e": RAIL_SLIDE, "ferrite_r": FERRITE_SLAM,
    "quasar_passive": FEED, "quasar_q": PULSE, "quasar_w": LENSING, "quasar_e": RECOIL, "quasar_r": QUASAR_BEAM,
    "stowaway_passive": FREE_RIDE, "stowaway_q": GUT_HOOK, "stowaway_w": STOW, "stowaway_e": f'<g transform="translate(128 0) scale(-1 1)">{JUMP_SHIP}</g>', "stowaway_r": BREAKOUT,
}

# Size for drawings that would be cut off at the picture's edge.
FIT = {"kessler_r": (0, 0, 0.9), "monolith_e": (3, 0, 0.94), "stowaway_passive": (0, 0, 0.92), "stowaway_w": (0, 3, 0.9), "stowaway_r": (0, -3, 0.86)}
for _key, (_dx, _dy, _size) in FIT.items():
    V3[_key] = turn(V3[_key], 0, _dx, _dy, _size)
