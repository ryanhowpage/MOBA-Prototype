"""Lit Hull completed items: assassin, engage, fighter, tank and warden."""

import math

COPPER = "#ff9843"
RED = "#ff5468"
ICE = "#9fe9ff"
BLUE = "#58b8ff"
RUST = "#e8702c"


def turn(angle, body, scale=1, dx=0, dy=0):
    """Pose a glyph that was drawn upright."""
    return f'<g transform="translate({64 + dx} {64 + dy}) rotate({angle}) scale({scale}) translate(-64 -64)">{body}</g>'


def flip(body):
    return f'<g transform="translate(128 0) scale(-1 1)">{body}</g>'


def disc(x, y, r, ry=None):
    ry = ry or r
    return f"M{x - r} {y}A{r} {ry} 0 1 0 {x + r} {y}A{r} {ry} 0 1 0 {x - r} {y}Z"


def ring(x, y, r, color, width, ry=None):
    """An inked band."""
    return edge(disc(x, y, r, ry), INK, width + 7) + edge(disc(x, y, r, ry), color, width)


def strap(d, color, width):
    """An inked cable, pipe or belt."""
    return edge(d, INK, width + 7) + edge(d, color, width)


def arc(x, y, r, a, b):
    """Clockwise arc between two angles in degrees, 0 at the right."""
    p = [(x + r * math.cos(math.radians(t)), y + r * math.sin(math.radians(t))) for t in (a, b)]
    return f"M{p[0][0]:.1f} {p[0][1]:.1f}A{r} {r} 0 {int(b - a > 180)} 1 {p[1][0]:.1f} {p[1][1]:.1f}"


def around(n, body, x=64, y=64):
    """Repeat a shape around a center."""
    return "".join(f'<g transform="rotate({360 * k / n:g} {x} {y})">{body}</g>' for k in range(n))


def glow(d, color, width=4):
    """An energy line in a color of its own."""
    return f'<g filter="url(#g1)">{edge(d, color, width)}</g>' + edge(d, "#ffffff", width * .35)


def shine(d, color="ACC"):
    """A filled glow."""
    return f'<g filter="url(#g1)">{paint(d, color)}</g>'


def flame(x, y, w, h):
    """A burn that points down from (x, y)."""
    def f(w, h):
        return f"M{x - w} {y}H{x + w}Q{x + w * .9} {y + h * .5} {x} {y + h}Q{x - w * .9} {y + h * .5} {x - w} {y}Z"
    return shine(f(w, h)) + paint(f(w * .5, h * .62), "#ffffff")


def drop(x, y, r, color):
    d = f"M{x} {y - r * 2}C{x + r * .5} {y - r} {x + r} {y - r * .6} {x + r} {y}A{r} {r} 0 0 1 {x - r} {y}C{x - r} {y - r * .6} {x - r * .5} {y - r} {x} {y - r * 2}Z"
    return shine(d, color) + plate(d, color, 3) + edge(f"M{x - r * .45} {y - r * .1}Q{x - r * .4} {y + r * .4} {x} {y + r * .5}", "#ffffff", 2.5)


# ---- Assassin

# A tungsten spike driven straight through a hull plate.
PIERCER = (
    plate("M56 14H90V44L80 54L70 46L56 52ZM56 78L68 84L78 74L90 86V114H56Z", "ACC")
    + paint("M60 18H70V42L60 46ZM60 85L68 88L70 87V110H60Z", LIGHT)
    + plate("M14 53H52V75H14Z", DARK)
    + plate("M26 50H38V78H26Z", COPPER, 3)
    + plate("M46 44L70 50L114 64L70 78L46 84Z", STEEL)
    + paint("M49 49L70 54L106 64H49Z", LIGHT)
    + light("M96 42L108 30M98 86L108 98")
)

# Shoulder straps on a pack with one big emergency burn.
HARNESS = (
    strap("M44 24Q16 26 18 48Q20 64 42 62M84 24Q112 26 110 48Q108 64 86 62", "ACC", 8)
    + flame(64, 80, 24, 34)
    + plate("M46 66H82L90 82H38Z", DARK)
    + plate("M42 26L50 14H78L86 26V70H42Z", STEEL)
    + paint("M46 28L52 18H64V66H46Z", LIGHT)
    + plate("M36 38H92V52H36Z", "ACC", 3)
    + plate("M54 34H74V56H54Z", DARK, 3)
    + edge("M61 45H67", COPPER, 6)
)

# A curved glass blade, part filled with what it drank.
BLOODGLASS = (
    plate("M38 82L48 94L26 114L15 103Z", DARK)
    + edge("M27 95L35 103", "ACC", 4)
    + plate("M38 74Q70 68 84 42Q92 26 108 14Q116 52 92 78Q74 96 52 90Z", "ACC")
    + paint("M52 87Q72 92 89 75Q108 54 107 26Q98 58 78 72Q66 80 46 80Z", RED)
    + edge("M46 75Q74 68 88 44Q95 31 103 23", WHITE, 3.5)
    + plate("M27 68L36 64L64 94L58 102Z", STEEL)
    + drop(98, 101, 11, RED)
)

# A falling guillotine blade.
GUILLOTINE = (
    plate("M16 24H30V108H16ZM98 24H112V108H98Z", "ACC")
    + edge("M64 26V40", COPPER, 6)
    + plate("M30 38H98V52H30Z", DARK)
    + plate("M30 50H98V60L30 98Z", LIGHT)
    + paint("M34 80L94 48V58L34 91Z", STEEL)
    + light("M33 96L97 60")
    + plate("M14 14H114V28H14Z", STEEL)
    + plate("M14 102H114V114H14Z", STEEL)
)

# An open straight razor.
RAZOR = (
    turn(-47,
         plate("M4 60L22 52H100Q110 52 110 62V84H30L4 74Z", STEEL)
         + paint("M8 63L23 56H99Q105 56 106 62L22 66Z", LIGHT)
         + paint("M31 74H106V81H31Z", "ACC"), 1, 1, -3)
    + plate("M17 92Q22 80 36 84Q70 98 107 80Q116 86 112 98Q70 124 26 109Q16 104 17 92Z", "ACC")
    + edge("M42 92Q74 101 104 87", WHITE, 3)
    + plate(disc(30, 96, 6), LIGHT, 3)
    + light("M20 58L52 22")
)

# A weather vane that swings with the wind.
VANE = (
    plate("M59 50H69V108H59Z", STEEL)
    + plate("M44 102H84L90 114H38Z", DARK)
    + turn(-10,
           plate("M38 40H92V50H38Z", STEEL)
           + plate("M82 20L116 45L82 70L90 45Z", LIGHT)
           + paint("M90 45H110L87 62Z", STEEL)
           + plate("M12 16H34L58 40V50L34 74H12L26 45Z", "ACC")
           + edge("M24 22L34 40M24 68L34 50", WHITE, 3), .92, 0, 2)
    + plate(disc(64, 47, 7), COPPER, 3)
    + light("M16 90H40Q50 90 48 82M80 84H102Q112 84 110 94")
)

# A dagger with an empty ring where its signal should be.
HOLLOW = (
    plate("M56 90H72V114H56Z", DARK)
    + edge("M58 99H70M58 107H70", "ACC", 4)
    + plate("M64 10L88 42L82 80H46L40 42Z", STEEL)
    + paint("M64 16V77H49L44 43Z", LIGHT)
    + plate(disc(64, 50, 15), INK)
    + light(disc(64, 50, 13))
    + plate("M34 77H94L88 91H40Z", "ACC")
    + light("M30 30Q18 50 30 70M98 30Q110 50 98 70")
)

# A crescent moon cut from dark crystal, with a shard in its hollow.
NIGHTFALL = (
    plate("M74 14A51 51 0 1 0 113 82A40 40 0 0 1 74 14Z", "ACC")
    + paint("M69 19A46 46 0 0 0 20 56L44 58Q46 34 69 19Z", LIGHT)
    + paint("M20 60L43 62Q46 84 62 94L48 106Q22 92 20 60Z", "#6845c9")
    + paint("M52 107L65 96Q84 104 104 88Q84 116 52 107Z", DARK)
    + edge("M44 60L18 58M64 95L49 108", INK, 2.5)
    + plate("M88 24L104 48L88 76L73 48Z", WHITE)
    + paint("M88 30V68L77 48Z", "ACC")
    + light("M88 38V58")
)

# A wrist ring opens on the far side of a jump.
BLINKER = (
    paint("M14 54H22V74H14ZM28 54H36V74H28Z", "ACC")
    + shine(disc(62, 64, 18, 38))
    + ring(62, 64, 20, STEEL, 9, 40)
    + edge("M44 48Q48 28 60 24", WHITE, 3)
    + plate("M60 50H82V32L114 64L82 96V78H60Z", "ACC")
    + edge("M64 55H87V44L105 62", WHITE, 3.5)
    + plate("M48 14H76V28H48Z", DARK)
    + edge("M56 21H68", COPPER, 4)
)

# Half of the blade is here. The other half is out of phase.
SHIV = turn(38,
    plate("M56 88H76V122H56Z", DARK)
    + edge("M57 98H75M57 108H75", "ACC", 4)
    + plate("M62 4V84H42V36Z", STEEL)
    + paint("M58 20V80H46V38Z", LIGHT)
    + '<g opacity=".35">' + paint("M72 -2L94 32V80H72Z", "ACC") + "</g>"
    + light("M72 -2V80M72 -2L94 32V44M94 56V66M94 78V80H84")
    + plate("M34 82H98V93H34Z", "ACC"), 1, 0, 2)

# A scythe with a charging coil on its shaft.
SCYTHE = (
    strap("M44 110L90 26", DARK, 8)
    + edge("M45 104L84 34", STEEL, 2.5)
    + strap("M53 73L73 84M58 63L78 74M63 53L83 64", COPPER, 5)
    + plate("M102 17Q40 4 14 74Q48 40 94 46Z", STEEL)
    + paint("M96 20Q46 12 24 56Q52 32 94 32Z", LIGHT)
    + edge("M20 65Q50 38 90 43", "ACC", 5)
    + light("M100 62Q112 84 92 102L88 92M92 102L103 104")
)

# A jagged blade splits a repair cross.
SCRAMBLER = (
    plate("M14 44H38V20H62V34L34 72H14ZM114 60V88H92V112H66V98L96 60Z", WHITE)
    + paint("M18 48H42V24H54L36 50L30 68H18Z", "#ffffff")
    + turn(38,
           plate("M55 86H73V120H55Z", DARK)
           + edge("M57 98H71M57 108H71", "ACC", 4)
           + plate("M52 86V26L66 2L74 22L88 30L75 40L88 48L75 58L88 66L75 76V86Z", STEEL)
           + paint("M56 82V27L64 12L65 82Z", LIGHT)
           + edge("M66 14L72 25L82 30L70 40L82 48L70 58L82 66L70 76", "ACC", 4)
           + plate("M40 82H88V94H40Z", "ACC"), 1.04)
)

# A dart-toed boot sheds its casing.
SABOT = (
    plate("M17 28L28 20L32 58L24 64ZM16 74L28 70L36 92L26 100Z", COPPER)
    + flame(52, 96, 10, 18) + flame(82, 96, 8, 16)
    + plate("M38 18L76 14L74 50L86 62L114 92L108 98H42L36 78L44 58Z", DARK)
    + plate("M36 17L78 13L76 32L38 36Z", "ACC")
    + edge("M42 22L72 19", WHITE, 3)
    + plate("M66 50L82 56L114 92L108 98H72Z", STEEL)
    + paint("M71 56L81 61L104 88L75 84Z", LIGHT)
    + edge("M47 82L62 84M46 46L68 44", "ACC", 5)
)

# A tanto behind a wide deflector fin.
SLIPGUARD = (
    turn(24,
         plate("M56 86H76V120H56Z", DARK)
         + edge("M57 97H75M57 107H75", "ACC", 4)
         + plate("M58 84V6L82 24V84Z", STEEL)
         + paint("M62 80V14L69 19V80Z", LIGHT)
         + paint("M73 80V23L78 27V80Z", DARK)
         + plate("M58 88Q18 70 28 12Q38 42 58 54Z", "ACC")
         + light("M50 80Q22 62 28 20")
         + plate("M46 82H92V93H46Z", STEEL), .88, 4, 2)
)

# ---- Engage

# A rally flag under a beacon lamp.
RALLY = (
    plate("M25 26H37V112H25Z", STEEL)
    + plate("M16 102H46V114H16Z", DARK)
    + plate("M37 30Q56 22 74 30T112 30L98 56L112 82Q92 88 74 82T37 82Z", "ACC")
    + paint("M41 34Q56 27 72 33V40Q56 34 41 41Z", WHITE)
    + edge("M50 44L63 57L50 70M70 44L83 57L70 70", INK, 8)
    + shine(disc(31, 21, 7))
    + paint(disc(31, 21, 4), "#ffffff")
)

# Two fanged jaws closed on a reactor core.
LAMPREY = (
    shine(disc(64, 64, 25))
    + paint(disc(64, 64, 14), "#ffffff")
    + "".join(f(plate("M30 38L46 34L42 66ZM82 34L98 38L86 66ZM56 30H72L64 52Z", WHITE, 3)
                + plate("M16 60L20 32L42 14H86L108 32L112 60L98 42Q64 30 30 42Z", c)
                + edge("M27 36L45 21H78", LIGHT, 4))
              for f, c in ((lambda b: f'<g transform="translate(0 128) scale(1 -1)">{b}</g>', DARK), (str, "ACC")))
)

# A heavy boot under overlapping plates.
ARMORED = (
    flame(44, 98, 11, 17) + flame(92, 98, 11, 17)
    + plate("M32 18H78V54L108 70L114 100H24V72L32 60Z", DARK)
    + plate("M22 74L62 60L112 76V98H22Z", STEEL)
    + paint("M27 77L62 65L82 71L46 92H27Z", LIGHT)
    + plate("M66 98V80Q90 64 114 80V98Z", "ACC")
    + plate("M28 42H82L86 60L56 70L26 60Z", "ACC")
    + plate("M24 16H84L82 38L55 48L28 38Z", STEEL)
    + paint("M29 20H56V43L32 35Z", LIGHT)
    + edge("M34 49L56 57L78 49", WHITE, 3)
)

# A chrome static globe on a copper column.
STATIC = (
    plate("M53 62H75V104H53Z", COPPER)
    + edge("M54 74H74M54 84H74M54 94H74", INK, 3)
    + plate("M36 100H92L98 114H30Z", DARK)
    + plate(disc(64, 44, 29), STEEL)
    + paint("M42 48A24 24 0 0 1 72 21Q54 30 50 52Z", LIGHT)
    + light("M31 34L20 40L26 50L14 60M97 34L108 40L102 50L114 60M36 70L24 78L32 86L22 94M92 70L104 78L96 86L106 94")
)

# ---- Fighter

# A broad axe that drinks through its red edge, trailed by nanites.
REAVER = (
    turn(14,
         strap("M42 14V116", DARK, 8)
         + edge("M41 72V112", "ACC", 4)
         + plate("M32 22L66 28Q78 12 100 8Q118 46 100 86Q78 80 66 60L32 62Z", STEEL)
         + paint("M36 27L67 33Q80 18 96 13Q92 30 74 42L36 44Z", LIGHT)
         + edge("M101 14Q114 47 101 80", RED, 6), .96, -2, 1)
    + "".join(shine(f"M{x} {y - r}L{x + r * .87} {y - r / 2}V{y + r / 2}L{x} {y + r}L{x - r * .87} {y + r / 2}V{y - r / 2}Z")
              for x, y, r in ((92, 98, 9), (70, 92, 6), (74, 108, 5)))
)

# A vibro blade inside a recharge loop.
CYCLE = (
    strap(arc(64, 64, 41, 196, 318) + arc(64, 64, 41, 16, 138), "ACC", 9)
    + plate("M108 50L82 40L104 22ZM20 78L46 88L24 106Z", "ACC")
    + turn(28,
           plate("M56 88H72V120H56Z", DARK)
           + edge("M57 98H71M57 108H71", COPPER, 4)
           + plate("M50 86V28L64 6L78 28V86Z", STEEL)
           + paint("M54 82V29L64 14V82Z", LIGHT)
           + light("M66 30V74")
           + plate("M40 82H88V93H40Z", DARK), .98)
)

# A branding iron with a hot eye.
BRAND = (
    turn(45,
         plate("M57 64H71V126H57Z", STEEL)
         + plate("M54 92H74V130H54Z", "ACC")
         + edge("M56 102H72M56 112H72", INK, 3)
         + plate("M32 -2H96V62H32Z", DARK)
         + edge("M39 5H89V55H39Z", STEEL, 5), .82, -4, 5)
    + shine("M54 47Q76 25 98 47Q76 69 54 47Z", COPPER)
    + paint("M76 36L82 47L76 58L70 47Z", INK)
)

# A three-clawed hook leaves its launcher.
GRAPNEL = turn(45,
    strap("M64 48V96", COPPER, 6)
    + plate("M44 88H84L80 130H48Z", "ACC")
    + edge("M52 96V122", WHITE, 3)
    + plate("M40 84H88V95H40Z", DARK)
    + plate("M58 12Q18 14 14 62L32 48Q40 36 58 38ZM70 12Q110 14 114 62L96 48Q88 36 70 38Z", STEEL)
    + paint("M56 17Q26 20 20 50Q34 28 56 27Z", LIGHT)
    + plate("M64 -6L78 18V54H50V18Z", STEEL)
    + paint("M64 1V50H54V20Z", LIGHT), .84, -2, 2)

# A blade held between the poles of a magnet.
POLARITY = (
    plate("M55 92H73V114H55Z", DARK)
    + plate("M18 44V62A46 42 0 0 0 110 62V44H88V62A24 22 0 0 1 40 62V44Z", "ACC")
    + edge("M25 50V62A39 35 0 0 0 48 93", WHITE, 3)
    + plate("M18 28H40V46H18ZM88 28H110V46H88Z", LIGHT)
    + plate("M49 94V34L64 11L79 34V94Z", STEEL)
    + paint("M53 90V35L64 18V90Z", LIGHT)
    + light("M41 24L46 32L44 40L50 46M87 24L82 32L84 40L78 46")
)

# A charged fist mid-punch.
PRIMER = (
    plate("M14 40L44 34V96L14 90Z", "ACC")
    + edge("M20 46L38 42", WHITE, 4)
    + plate("M42 36L56 28H90V98H56L42 92Z", STEEL)
    + paint("M47 40L58 32H76V46H47Z", LIGHT)
    + "".join(plate(f"M72 {y}H92Q100 {y} 100 {y + 9}T92 {y + 18}H72Z", STEEL, 3) + edge(f"M77 {y + 5}H90", LIGHT, 4) for y in (27, 45, 63, 81))
    + plate("M46 66H72Q84 66 84 76T72 86H46Z", DARK)
    + light("M104 32L112 22M107 54H114M107 74H114M104 96L112 106M60 50L52 58H62L54 66")
)

# A running leg on two servo joints.
SERVO = (
    edge("M14 34H30M14 52H38M14 70H26", "ACC", 5)
    + strap("M52 28L88 50", STEEL, 17)
    + edge("M54 24L82 41", LIGHT, 5)
    + strap("M88 50L50 84", DARK, 13)
    + edge("M78 54L54 76", "ACC", 4)
    + plate("M40 80L56 74L70 92L102 96L108 110H58Z", STEEL)
    + plate(disc(88, 50, 17), "ACC") + plate(disc(88, 50, 8), DARK, 3)
    + plate(disc(48, 28, 14), "ACC") + plate(disc(48, 28, 6), DARK, 3)
    + light("M88 50H89")
)

# A hand of long claws raking down.
CLAWS = turn(24,
    plate("M44 4H86V26H44Z", "ACC")
    + edge("M50 10H78", WHITE, 4)
    + plate("M98 40Q118 48 112 82Q104 62 90 60Z", STEEL)
    + "".join(plate(f"M{x} 52H{x + 17}Q{x + 19} {y - 24} {x + 3} {y}Q{x + 5} {y - 28} {x} 52Z", LIGHT)
              + edge(f"M{x + 15} 60Q{x + 15} {y - 26} {x + 7} {y - 12}", RED, 4) for x, y in ((28, 108), (46, 120), (64, 118), (82, 106)))
    + plate("M36 24H92L100 40V58H28V40Z", DARK)
    + plate("M34 42H94V56H34Z", "ACC", 3), .84, 0, 2)

# An armored fist raised in front of a riot shield.
RIOT = (
    plate("M46 14H98L112 24V94L98 108H46L34 94V24Z", "ACC")
    + edge("M42 90V28L50 21H94", WHITE, 3)
    + plate("M54 28H98V42H54Z", INK, 3)
    + edge("M60 35H84", ICE, 4)
    + turn(-14,
           plate("M46 80H82V116H46Z", DARK)
           + edge("M50 100H78", COPPER, 6)
           + plate("M32 42H96V78L84 90H44L32 78Z", STEEL)
           + "".join(plate(f"M{x} 36Q{x} 27 {x + 8} 27T{x + 16} 36V58H{x}Z", LIGHT, 4) for x in (32, 48, 64, 80))
           + plate("M40 62H78Q88 62 88 70T78 79H40Z", DARK), .78, -14, 8)
)

# Toothed jaws around a live copper dynamo.
SNARE = (
    "".join(f(plate("M60 96Q12 92 16 26L30 14Q28 70 62 80Z", STEEL)
              + edge("M22 32Q22 80 52 90", LIGHT, 4)
              + plate("M27 24L50 33L28 45ZM29 47L53 54L38 68Z", WHITE, 3)) for f in (str, flip))
    + plate("M44 76H84V104H44Z", COPPER)
    + edge("M54 78V102M64 78V102M74 78V102", INK, 3.5)
    + plate("M30 98H98L104 112H24Z", DARK)
    + light("M68 18L58 40H70L60 66")
)

# A forearm guard, its fist closed and its plate charged.
BRACER = turn(30,
    plate("M38 14Q38 4 47 4H82Q91 4 91 14V36L82 46H48L38 36Z", STEEL)
    + "".join(plate(f"M{x} 10Q{x} 1 {x + 7} 1T{x + 14} 10V24H{x}Z", LIGHT, 3) for x in (37, 51, 65, 79))
    + plate("M42 26H70Q79 26 79 32T70 39H42Z", DARK)
    + plate("M46 50H82L98 114H30Z", "ACC")
    + edge("M49 58L38 102", WHITE, 4)
    + plate("M42 44H86V55H42Z", COPPER)
    + plate("M30 106H98L101 119H27Z", STEEL)
    + plate("M70 58L48 82H61L56 102L80 75H66Z", "#ffffff"), .82, -1, 1)

# An ice blade driven into the snow.
SNOW = (
    plate("M57 18H71V42H57Z", DARK)
    + edge("M59 27H69M59 34H69", "ACC", 3)
    + plate(disc(64, 18, 6), STEEL, 3)
    + plate("M49 46H79V90L64 111L49 90Z", ICE)
    + paint("M53 48H64V104L53 89Z", "#ffffff")
    + plate("M34 38L64 42L94 38L98 48L84 54H44L30 48Z", "ACC")
    + edge("M37 44L62 47", WHITE, 3)
    + plate("M14 80L34 96L36 110H18ZM30 58L46 90L44 108H32ZM114 80L94 96L92 110H110ZM98 58L82 90L84 108H96Z", ICE)
    + plate("M14 114Q22 100 40 106Q52 98 64 108Q76 98 88 106Q106 100 114 114Z", "#ffffff", 3)
)

# A heavy cutter with a hot edge and a coolant line.
CUTTER = turn(-24,
    strap("M30 46Q30 24 52 24H82Q94 24 94 40", ICE, 6)
    + plate("M4 48H36V70H4Z", "ACC")
    + edge("M12 50V68M20 50V68", INK, 3)
    + shine("M42 74H122V84L112 92H42Z", COPPER)
    + plate("M40 38H108L122 54V78H40Z", STEEL)
    + paint("M44 42H106L112 49L44 62Z", LIGHT)
    + edge("M44 80H118", "#fff0b0", 5)
    + plate("M32 34H44V90H32Z", DARK), .84, 0, 4)

# ---- Tank

# A giant walker, all shoulders and fists.
COLOSSUS = (
    plate("M42 80H62V114H34ZM66 80H86L94 114H66Z", DARK)
    + "".join(f(strap("M26 52V76", DARK, 11)
              + plate("M14 72H40V98L34 108H18L14 98Z", STEEL)
              + edge("M20 78V94", LIGHT, 4)
              + plate("M14 42L26 20L50 26V56L30 64L14 58Z", "ACC")) for f in (str, flip))
    + edge("M20 43L29 27L42 29", WHITE, 4)
    + plate("M42 32H86L92 58L80 88H48L36 58Z", STEEL)
    + paint("M46 36H64V60H42Z", LIGHT)
    + plate("M53 14H75V34H53Z", DARK)
    + light("M59 24H69")
    + shine(disc(64, 60, 9)) + paint(disc(64, 60, 5), "#ffffff")
)

# An empty hooded cloak woven from grounded mesh.
SHROUD = (
    plate("M64 14Q94 18 91 48Q110 72 113 110L96 104L80 114L64 104L48 114L32 104L15 110Q18 72 37 48Q34 18 64 14Z", "ACC")
    + edge("M24 98Q28 72 44 52Q40 26 62 20", WHITE, 4)
    + edge("M64 70V98M50 66L42 100M78 66L86 100M36 74Q64 86 92 74M30 90Q64 102 98 90", COPPER, 3)
    + plate("M64 28Q82 32 79 52Q74 64 64 68Q54 64 49 52Q46 32 64 28Z", INK)
    + light("M20 28L30 38L22 44L32 54M108 28L98 38L106 44L96 54")
)

# A hull plate hung with ice.
FROST = (
    plate("M16 56Q64 32 112 56L106 86L96 66L88 102L78 62L64 114L50 62L40 98L31 66L22 82Z", ICE)
    + paint("M22 58L30 54L27 72ZM36 54L48 52L40 84ZM56 50H66L63 98Z", "#ffffff")
    + plate("M14 38Q64 6 114 38V64Q64 36 14 64Z", "ACC")
    + edge("M20 41Q64 14 108 41", WHITE, 4)
    + plate(disc(28, 47, 4), DARK, 2) + plate(disc(64, 35, 4), DARK, 2) + plate(disc(100, 47, 4), DARK, 2)
)

# A padlock the size of a bulwark, with a gravity well for a keyhole.
GRAVLOCK = (
    strap("M40 56V40A24 22 0 0 1 88 40V56", STEEL, 11)
    + edge("M38 50V40A26 24 0 0 1 58 18", WHITE, 3)
    + plate("M20 50H108V96L92 114H36L20 96Z", "ACC")
    + edge("M27 92V57H98", WHITE, 4)
    + plate(disc(64, 82, 23), DARK)
    + shine(disc(64, 82, 17))
    + paint(disc(64, 77, 7) + "M61 80H67L71 95H57Z", INK)
)

# A plated ram at full speed.
RAM = (
    edge("M14 40H34M14 64H40M14 88H34", "ACC", 6)
    + plate("M34 20L56 16L70 64L56 112L34 108L48 64Z", DARK)
    + plate("M48 18L70 20L84 64L70 108L48 110L62 64Z", "ACC")
    + edge("M56 23L68 25L79 58", WHITE, 3)
    + plate("M66 18L86 26L114 64L86 102L66 110L80 64Z", STEEL)
    + paint("M72 24L84 29L108 62H84Z", LIGHT)
    + light("M98 28L108 40M98 100L108 88")
)

# A furnace with a mouth full of teeth.
FURNACE = (
    plate("M30 14H50V46H30ZM78 14H98V46H78Z", STEEL)
    + plate("M34 34H94Q112 42 112 72L104 106H24L16 72Q16 42 34 34Z", "ACC")
    + edge("M23 70Q24 46 40 41H84", WHITE, 4)
    + plate("M26 56H102V96H26Z", INK)
    + shine("M32 94Q30 76 42 66Q44 78 50 80Q52 64 66 58Q64 74 76 80Q80 74 80 66Q98 78 96 94Z")
    + paint("M48 94Q48 86 58 80Q64 72 66 72Q66 84 78 94Z", "#ffffff")
    + plate("M26 54H46L36 72ZM46 54H64L55 70ZM64 54H82L73 70ZM82 54H102L92 72ZM30 98L40 82L50 98ZM54 98L64 84L74 98ZM78 98L88 82L98 98Z", LIGHT, 3)
    + plate("M20 98H108V113H20Z", DARK)
)

# A blank mask with armor layers stacked behind it.
MASK = (
    plate("M64 14Q116 10 114 50Q110 90 64 114Q18 90 14 50Q12 10 64 14Z", DARK)
    + plate("M64 16Q106 13 104 50Q100 88 64 112Q28 88 24 50Q22 13 64 16Z", "ACC")
    + plate("M64 19Q94 18 93 50Q90 86 64 108Q38 86 35 50Q34 18 64 19Z", WHITE)
    + paint("M66 21Q92 20 91 50Q88 84 66 104V66L72 62L66 34Z", STEEL)
    + plate("M42 46H58V54H44ZM70 46H86L84 54H70Z", INK, 3)
    + edge("M54 84H74", INK, 5)
)

# An anchor with a crescent moon for arms.
QUENCH = turn(-16,
    ring(64, 20, 9, STEEL, 6)
    + plate("M10 54Q14 116 64 118Q114 116 118 54Q100 88 64 88Q28 88 10 54Z", "ACC")
    + edge("M17 72Q28 108 64 111", WHITE, 4)
    + plate("M57 32H71V102L64 112L57 102Z", STEEL)
    + plate("M34 38H94V51H34Z", LIGHT)
    + light("M40 62V74M88 62V74"), .92, 0, 0)

# A hull plate bound in razorwire.
RAZORWIRE = (
    plate("M34 14H94L108 60L92 114H36L20 60Z", "ACC")
    + edge("M41 21L28 60L36 90", WHITE, 4)
    + strap("M16 50Q64 62 112 36M18 88Q64 98 110 78", STEEL, 4)
    + "".join(plate(f"M{x} {y - 15}L{x + 5} {y - 5}L{x + 15} {y}L{x + 5} {y + 5}L{x} {y + 15}L{x - 5} {y + 5}L{x - 15} {y}L{x - 5} {y - 5}Z", LIGHT, 3)
              + paint(disc(x, y, 3), RED) for x, y in ((40, 54), (86, 47), (44, 92), (88, 86)))
)

# Armor bricks, with one going off.
ABLATIVE = (
    turn(-10,
         plate("M20 20H108V108H20Z", DARK)
         + "".join(plate(f"M{x} {y}H{x + 26}V{y + 26}H{x}Z", "ACC", 3) + edge(f"M{x + 5} {y + 20}V{y + 5}H{x + 20}", WHITE, 3)
                   for y in (23, 51, 79) for x in (23, 51, 79) if (x, y) not in ((79, 23), (51, 23), (79, 51))), .92, -4, 6)
    + shine("M80 14L87 32L108 20L99 40L114 48L98 56L104 76L86 66L74 80L70 60L50 58L64 46L54 28L74 34Z", COPPER)
    + paint("M81 28L85 39L95 35L90 44L98 48L88 52L88 62L80 55L72 60L73 50L64 46L74 43L73 34L79 38Z", "#ffffff")
)

# A heart grown back from crystal cells.
HEART = (
    plate("M64 112L20 68Q6 44 24 26Q46 12 64 34Q82 12 104 26Q122 44 108 68Z", "ACC")
    + paint("M22 62Q14 44 28 31Q44 22 58 38L42 60Z", LIGHT)
    + edge("M42 60L22 66M42 60L62 38L64 34M42 60V88M86 60L106 66M86 60L66 38M86 60V88", INK, 3)
    + plate("M53 44H75V58H89V80H75V94H53V80H39V58H53Z", INK, 3)
    + shine("M57 48H71V62H85V76H71V90H57V76H43V62H57Z")
    + paint("M60 52H68V65H81V73H68V86H60V73H47V65H60Z", "#ffffff")
)

# Mana cells clamped between two hull plates.
RESERVOIR = (
    plate("M40 18H88V110H40Z", INK)
    + "".join(shine(f"M42 {y}H86V{y + 19}H42Z", BLUE) + edge(f"M48 {y + 6}H78", "#ffffff", 4) for y in (24, 54, 84))
    + "".join(f(plate("M44 14L22 26L14 46V82L22 102L44 114V96L36 86V42L44 32Z", "ACC") + plate("M34 44H48V52H34ZM34 76H48V84H34Z", STEEL, 3)) for f in (str, flip))
    + edge("M37 24L27 31L20 47V74", WHITE, 4)
)

# A plate being eaten by rust.
RUSTBLOOM = (
    plate("M22 14H100L112 28V54L96 58L100 72L84 70L80 84L66 80L62 98L48 94L44 112H22L14 100V26Z", "ACC")
    + edge("M21 92V29L27 21H92", WHITE, 4)
    + strap("M109 52L96 56L99 70L83 68L79 82L65 78L61 96L48 92L43 109", RUST, 9)
    + paint("M44 34L56 30L64 40L58 52L46 54L36 44ZM80 34L90 32L92 44L82 46ZM30 68L42 66L44 78L32 82Z", RUST)
    + paint(disc(49, 42, 5), INK)
    + shine("M108 78L114 86L106 92L100 84ZM84 90L94 94L90 104L80 100ZM104 102L112 104L108 112L102 110ZM64 106L72 108L69 114L62 113Z", RUST)
)

# One open bloom with static at its heart.
STATICBLOOM = (
    f'<g transform="rotate(30 64 64)">{around(6, plate("M64 56Q42 34 64 14Q86 34 64 56Z", STEEL))}</g>'
    + around(6, plate("M64 60Q32 38 64 13Q96 38 64 60Z", "ACC") + edge("M58 26Q50 36 55 45", WHITE, 3))
    + plate(disc(64, 64, 22), DARK)
    + shine("M70 44L50 67H62L57 85L79 60H66Z")
    + paint("M68 50L55 65H66L61 78L74 62H63Z", "#ffffff")
)

# A core that breaks the chain around it.
UNYIELDING = (
    "".join(turn(a, strap("M64 100V122", STEEL, 7) + strap("M50 96V92A14 14 0 0 1 60 79M78 96V92A14 14 0 0 0 74 82M50 94A14 16 0 0 0 78 94", STEEL, 7))
            for a in (45, 225))
    + turn(0, plate("M64 18L104 41V87L64 110L24 87V41Z", "ACC")
           + edge("M32 82V46L64 28L90 43", WHITE, 4)
           + plate(disc(64, 64, 25), DARK)
           + shine(disc(64, 64, 15)) + paint(disc(64, 64, 9), "#ffffff"), .8)
    + light("M24 24L34 34M42 14L46 24M14 42L24 46M104 104L94 94M86 114L82 104M114 86L104 82")
)

# ---- Warden

# Two links that hold, one of them carrying the ally.
BOND = turn(45,
    ring(64, 95, 21, STEEL, 11, 29)
    + ring(64, 35, 21, COPPER, 11, 29)
    + edge("M66 66A21 29 0 0 1 85 95", INK, 18) + edge("M64 66A21 29 0 0 1 85 95", STEEL, 11)
    + edge("M43 95A21 29 0 0 1 50 73M43 35A21 29 0 0 1 56 9", WHITE, 3.5)
    + shine(disc(64, 34, 7), BLUE) + paint(disc(64, 34, 4), "#ffffff"), .92)

# A boot sealed in ceramic insulator rings.
INSULATED = (
    flame(44, 100, 9, 14) + flame(92, 100, 9, 14)
    + plate("M34 16H70V66L100 74Q114 82 113 102H26V74L34 64Z", DARK)
    + plate("M28 74L70 62L100 74Q114 82 113 102H26Z", STEEL)
    + paint("M32 78L68 67L84 74L54 96H31Z", LIGHT)
    + "".join(plate(f"M28 {y}H76Q84 {y + 6} 76 {y + 12}H28Q20 {y + 6} 28 {y}Z", WHITE)
              + edge(f"M31 {y + 4}H56", "#ffffff", 3) for y in (22, 40, 58))
    + plate("M32 14H72V23H32Z", COPPER, 3)
    + glow("M112 16L98 30L110 36L94 54", BLUE, 6)
)

# A harnessed shield that flies to an ally on two boosters.
INTERCEPTOR = (
    "".join(f(shine("M16 82H38Q38 98 27 114Q16 98 16 82Z", BLUE) + paint("M22 82H32Q32 92 27 102Q22 92 22 82Z", "#ffffff")
              + plate("M27 18L40 34V76H14V34Z", STEEL) + edge("M20 38V68", LIGHT, 4)
              + plate("M16 74H38L42 84H12Z", DARK)) for f in (lambda b: f'<g transform="translate(2 0)">{b}</g>', lambda b: flip(f'<g transform="translate(2 0)">{b}</g>')))
    + plate("M64 16L98 28V68Q92 96 64 112Q36 96 30 68V28Z", "ACC")
    + paint("M67 21L94 31V68Q88 90 67 106Z", STEEL)
    + strap("M36 34L88 88M92 34L40 88", COPPER, 7)
    + plate(disc(64, 62, 14), DARK)
    + shine(disc(64, 62, 7), BLUE) + paint(disc(64, 62, 4), "#ffffff")
)

# A nearly empty health cell inside its emergency field.
FAILSAFE = (
    f'<g opacity=".3">{paint("M64 14L108 38V90L64 114L20 90V38Z", BLUE)}</g>'
    + glow("M64 15L107 39V89L64 113L21 89V39Z", BLUE, 7)
    + plate("M55 28H73V38H55Z", DARK)
    + plate("M44 36H84V98H44Z", STEEL)
    + edge("M49 92V41H78", WHITE, 3)
    + plate("M53 46H75V89H53Z", INK, 3)
    + shine("M55 74H73V87H55Z", RED)
    + edge("M64 53V60", RED, 6)
)

# A fortress tower with a field lattice across it.
BASTION = (
    plate("M34 46H94V92H34Z", STEEL)
    + paint("M38 50H56V90H38Z", LIGHT)
    + plate("M24 14H44V25H54V14H74V25H84V14H104V44L94 54H34L24 44Z", "ACC")
    + edge("M30 40V20H38", "#ffffff", 4)
    + glow("M38 60L52 73L38 86M52 60L38 73L52 86L64 73L52 60M64 73L76 60L90 73L76 86ZM90 60L76 73L90 86", BLUE, 4)
    + plate("M30 90H98L108 114H20Z", DARK)
    + edge("M35 97H88", STEEL, 4)
)

# A long-range boot on a wide-open burn.
DRIFT = (
    shine("M54 66L54 100Q28 104 14 92Q26 90 30 84Q18 82 14 72Q34 72 54 66Z", BLUE)
    + paint("M54 76V94Q40 96 30 90Q38 86 38 80Q46 80 54 76Z", "#ffffff")
    + plate("M44 60L60 56V104L44 100Z", COPPER)
    + plate("M54 16L90 20L84 60L106 74Q114 82 113 100H56L52 64Z", STEEL)
    + paint("M59 22L74 23L69 62L80 78H58V62Z", LIGHT)
    + plate("M52 14L94 18L91 34L51 30Z", DARK)
    + plate("M80 62L50 58L16 24L46 32L42 18L66 40L82 44Z", "ACC")
    + edge("M30 32L54 52L72 54", INK, 2.5)
    + plate("M54 90H114V104H54Z", DARK)
    + glow("M66 113H106", BLUE, 4)
)

# A relay lantern that lights the dark.
LANTERN = (
    edge("M46 28Q44 14 64 14T82 28", INK, 12) + edge("M46 28Q44 17 64 17T82 28", STEEL, 6)
    + shine("M42 42H86L92 92H36Z", "#ffc452")
    + paint("M54 50H74L78 86H50Z", "#fff6d8")
    + strap("M42 42L37 92M86 42L91 92M64 42V92", DARK, 4)
    + plate("M48 25H80L96 43H32Z", "ACC")
    + plate("M30 90H98L104 112H24Z", STEEL)
    + edge("M35 97H80", LIGHT, 4)
    + glow("M24 46Q14 64 22 82M104 46Q114 64 106 82", BLUE, 5)
)

# A collared cape clasped at the neck, streaming to one side.
SLIPSTREAM = (
    plate("M32 44H98Q104 66 92 88Q84 84 76 98Q64 92 52 106Q40 98 14 112Q34 90 32 66Z", "ACC")
    + paint("M84 46H95Q100 66 90 82Q84 80 77 90Q88 68 84 46Z", STEEL)
    + edge("M52 54Q54 80 34 100M68 56Q70 78 54 98M82 54Q84 72 76 90", INK, 3.5)
    + edge("M40 58Q42 76 32 90", "#ffffff", 4)
    + plate("M52 26Q30 26 20 48Q34 56 50 50L60 40ZM76 26Q98 26 108 48Q94 56 78 50L68 40Z", STEEL)
    + edge("M28 42Q36 32 48 32M80 32Q92 32 99 41", WHITE, 4)
    + plate("M46 17Q64 9 82 17L78 36Q64 50 50 36Z", DARK)
    + plate("M52 19Q64 14 76 19Q72 28 64 28T52 19Z", INK, 2)
    + plate(disc(64, 42, 9), COPPER)
    + glow("M96 100H114M84 111H106", BLUE, 5)
)

# A drone lights up what is hidden below it.
SURVEY = (
    f'<g opacity=".45">{paint("M54 50L18 98A46 14 0 0 0 110 98L74 50Z", BLUE)}</g>'
    + glow("M50 56L18 98A46 14 0 0 0 110 98L78 56", BLUE, 4)
    + plate("M57 78H71L75 100H53Z", COPPER, 3)
    + shine(disc(64, 76, 6), RED)
    + strap("M30 34H98", DARK, 7)
    + plate("M14 18H48V27H14ZM80 18H114V27H80ZM26 26H36V44H26ZM92 26H102V44H92Z", STEEL)
    + plate("M44 24L54 16H74L84 24V46L72 58H56L44 46Z", "ACC")
    + plate(disc(64, 38, 12), INK)
    + shine(disc(64, 38, 6), BLUE) + paint(disc(64, 38, 3), "#ffffff")
)

V3 = {
    "armor_breaker": PIERCER, "bailout_harness": HARNESS, "bloodglass_edge": BLOODGLASS,
    "coup_blade": GUILLOTINE, "cutthroat_edge": RAZOR, "ghost_vane": VANE,
    "hollow_signal": HOLLOW, "nightfall_shard": NIGHTFALL, "phase_blinker": BLINKER,
    "quantum_shiv": SHIV, "reaper_coil": SCYTHE, "rending_edge": SCRAMBLER,
    "sabot_greaves": SABOT, "slipguard_blade": SLIPGUARD,
    "charge_beacon": RALLY, "leech_core": LAMPREY, "plated_greaves": ARMORED, "static_primer": STATIC,
    "crimson_reaver": REAVER, "cycle_edge": CYCLE, "fixation_brand": BRAND,
    "grapnel_launcher": GRAPNEL, "polarity_edge": POLARITY, "primer_gauntlet": PRIMER,
    "pursuit_servos": SERVO, "ravager_gauntlet": CLAWS, "riot_gauntlet": RIOT,
    "snare_dynamo": SNARE, "surge_bracer": BRACER, "sword_of_snow": SNOW, "thermal_cutter": CUTTER,
    "colossus_frame": COLOSSUS, "faraday_shroud": SHROUD, "frostbound_hull": FROST,
    "gravlock_bulwark": GRAVLOCK, "inertia_plating": RAM, "leech_furnace": FURNACE,
    "mask_of_marples": MASK, "quench_anchor": QUENCH, "razorwire_plating": RAZORWIRE,
    "reactive_ablative": ABLATIVE, "recovery_matrix": HEART, "reservoir_plating": RESERVOIR,
    "rustbloom_plating": RUSTBLOOM, "staticbloom_mantle": STATICBLOOM, "unyielding_core": UNYIELDING,
    "anchor_bond": BOND, "insulated_greaves": INSULATED, "interceptor_harness": INTERCEPTOR,
    "last_stand_aegis": FAILSAFE, "lattice_bastion": BASTION, "roaming_greaves": DRIFT,
    "scouts_lantern": LANTERN, "slipstream_mantle": SLIPSTREAM, "survey_drone": SURVEY,
}
