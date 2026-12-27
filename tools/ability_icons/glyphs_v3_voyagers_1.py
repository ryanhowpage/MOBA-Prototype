"""Keel and Rivet's passives, then Astronaut, Epoch, Comet and Zerus."""

GOLD = "#ddb45a"
IVORY = "#e9e4d4"
VISOR = "#ffb62e"
TRIM = "#e0703a"
ICE = "#c9f2ff"
DEEP = "#27506e"
VIOLET = "#c49cf2"
OBSIDIAN = "#2a2140"
RAY = "#ffe9a8"


def line(d, color="ACC", width=8):
    """A stroke with its own ink outline."""
    return edge(d, INK, width + 7) + edge(d, color, width)


def ring(x, y, r, color, width=10):
    return line(f"M{x - r} {y}A{r} {r} 0 1 1 {x + r} {y}A{r} {r} 0 1 1 {x - r} {y}", color, width)


def puddle(x, y, rx, ry, color="ACC"):
    return (f'<ellipse cx="{x}" cy="{y}" rx="{rx}" ry="{ry}" fill="{color}" stroke="{INK}" stroke-width="4"/>'
            f'<ellipse cx="{x}" cy="{y - 1}" rx="{rx * 0.6}" ry="{ry * 0.5}" fill="{VIOLET}"/>')


# --- Keel and Rivet

# The escort's bow, head on, throwing water to both sides.
ESCORT = (
    plate("M50 14H78V34H50Z", STEEL) + paint("M54 21H74V28H54Z", "ACC")
    + plate("M34 32H94L88 50H40Z", "#72825c")
    + plate("M20 46H108L96 84L64 108L32 84Z", STEEL)
    + paint("M25 50H64V102L36 81Z", LIGHT) + edge("M64 48V104", INK, 4)
    + plate("M22 46H106L103 57H25Z", "#ddc584", 3)
    + line("M12 82Q26 76 34 92Q46 108 64 108Q82 108 94 92Q102 76 116 82", "ACC", 7)
)

# Two rivets in, the third one hot.
THIRD_RIVET = (
    turn(plate("M8 46H120V98H8Z", "#736e61") + paint("M12 50H116V56H12Z", STEEL)
         + disc(28, 74, 14, STEEL) + dot(24, 70, 5, WHITE) + disc(58, 74, 14, STEEL) + dot(54, 70, 5, WHITE)
         + disc(94, 66, 25, "#e2651d") + disc(94, 64, 17, "#ffbf26", 3) + dot(89, 59, 6, WHITE), -16, 0, 6)
    + paint("M66 14L80 30L70 34ZM92 4L98 22L88 22ZM120 14L112 30L104 24Z", "#ffbf26")
)

# --- Astronaut

# A sealed jar holding one glowing sample.
SAMPLES = (
    plate("M32 34H96V104Q96 112 88 112H40Q32 112 32 104Z", "#31485c")
    + plate("M64 48L84 64L80 92L60 100L42 86L46 60Z", "ACC", 3) + paint("M64 53L68 72L50 82L50 63Z", RAY)
    + edge("M41 44V94", WHITE, 5)
    + plate("M26 16H102V38H26Z", IVORY) + edge("M42 20V34M58 20V34M74 20V34M90 20V34", TRIM, 5)
)

# A carabiner snapped onto the safety line.
TETHER = (
    line("M12 112Q14 84 46 82", TRIM, 9)
    + turn(line("M46 30H82Q100 30 100 48V66Q100 88 78 88H50Q28 88 28 66V48Q28 30 46 30Z", STEEL, 12)
           + edge("M48 28H80", WHITE, 4) + line("M44 88H80", "ACC", 11), -45, 0, 0, 1.0)
)

# A life ring on its rope.
LIFELINE = (
    line("M12 26Q34 8 54 22", RAY, 6)
    + disc(66, 68, 46, IVORY)
    + "".join(turn(plate("M52 20H80L76 48H56Z", TRIM, 3), a, 2, 4) for a in (45, 135, 225, 315))
    + disc(66, 68, 20, "#142030") + edge("M31 53A38 38 0 0 1 51 33", WHITE, 5)
    + line("M12 26Q16 52 28 62", RAY, 6)
)

# A pressure glove punches through on a jet.
MOMENTUM = (
    edge("M8 40H24M6 62H20M8 84H24", VISOR, 7)
    + plate("M22 38H44V90H22Z", TRIM)
    + plate("M40 34L58 26H92Q104 26 104 38V84Q104 96 92 96H56L40 90Z", IVORY)
    + "".join(plate(f"M74 {y}H100Q110 {y} 110 {y + 9}Q110 {y + 18} 100 {y + 18}H74Z", IVORY, 3) for y in (24, 42, 60, 78))
    + paint("M44 40L59 30H72V38L58 44L44 50Z", WHITE)
    + plate("M48 70L62 50H82Q92 50 92 60Q92 69 82 69H74L66 84H50Z", "ACC", 3)
    + paint("M112 20L124 10L120 28ZM114 50L126 52L116 60Z", RAY)
)

# The helmet shoots through the launch rings.
CORRIDOR = (
    "".join(
        f'<g transform="rotate(-45 {x} {y})"><ellipse cx="{x}" cy="{y}" rx="{r * 0.36}" ry="{r}" fill="none" stroke="{INK}" stroke-width="14"/>'
        f'<ellipse cx="{x}" cy="{y}" rx="{r * 0.36}" ry="{r}" fill="none" stroke="ACC" stroke-width="7"/></g>'
        for x, y, r in ((28, 100, 20), (48, 80, 32)))
    + plate("M20 108L56 52L76 72Z", RAY, 3)
    + disc(80, 46, 32, IVORY) + edge("M56 34Q64 20 78 19", WHITE, 5)
    + plate("M66 38Q84 22 106 36Q110 54 94 66Q72 68 66 54Z", VISOR) + paint("M73 39Q86 30 98 36Q86 40 75 52Z", WHITE)
)

# --- Epoch

# An alarm clock mid ring.
STRIKE = (
    line("M36 100L26 112M88 100L98 112", GOLD, 7)
    + plate("M18 46Q18 20 46 20L50 28L26 52Z", GOLD) + plate("M110 46Q110 20 82 20L78 28L102 52Z", GOLD)
    + line("M64 14V26", STEEL, 7)
    + disc(63, 68, 38, GOLD) + disc(63, 68, 28, "#11242c", 3)
    + line("M63 68V48M63 68L78 76", "ACC", 6) + dot(63, 68, 5, WHITE)
    + edge("M8 62V80M120 58V76", "ACC", 6)
)

# A clock hand thrown like a spear.
HAND = turn(
    line("M64 122V68", GOLD, 8)
    + disc(64, 100, 11, GOLD) + dot(64, 100, 4, INK)
    + plate("M64 2L88 48L64 74L40 48Z", "ACC") + paint("M64 11V66L46 47Z", WHITE)
    + edge("M34 84V112M94 74V100", "ACC", 5), 45, 2, -2, 0.98)

# The winding key.
KEY = (
    line("M14 86A52 34 0 0 0 58 112", "ACC", 7) + plate("M6 92L12 72L28 86Z", "ACC", 3)
    + plate("M56 54H72V102H56Z", GOLD) + edge("M61 58V98", RAY, 4)
    + plate("M64 40Q50 12 30 14Q10 18 12 38Q14 60 36 60Q52 60 64 48Q76 60 92 60Q114 60 116 38Q118 18 98 14Q78 12 64 40Z", GOLD)
    + disc(35, 37, 11, "#11242c", 3) + disc(93, 37, 11, "#11242c", 3)
    + edge("M20 30Q24 20 34 20M84 24Q90 19 98 20", RAY, 4)
)

# One slice of the dial jumps ahead.
LEAP = (
    disc(54, 72, 42, GOLD) + disc(54, 72, 32, "#11242c", 3)
    + edge("M54 46V52M28 72H34M54 98V92", IVORY, 5)
    + paint("M54 72L50 24L104 20L104 76Z", "#141e2c")
    + edge("M54 72L51 34M54 72L92 76", INK, 6)
    + plate("M70 56L72 12Q112 16 114 56Z", "ACC") + paint("M76 50L77 19Q94 22 102 32Z", WHITE)
    + dot(54, 72, 6, "ACC")
)

# Both hands on twelve under the moon.
MIDNIGHT = (
    disc(64, 66, 50, GOLD) + disc(64, 66, 40, "#12303a", 3)
    + "".join(turn(edge("M64 28V35", RAY, 5), a, 0, 2) for a in (60, 90, 120, 150, 180, 210, 240, 270, 300))
    + plate("M44 50Q32 90 64 96Q88 96 92 74Q78 86 62 76Q48 66 52 46Z", IVORY, 3)
    + plate("M64 8L78 38L70 72H58L50 38Z", "ACC") + paint("M64 16V68H60L54 38Z", WHITE)
    + disc(64, 74, 8, GOLD, 3)
)

# --- Comet

# One big frost flake, moving.
COMA = (
    edge("M8 40H26M6 64H20M8 88H26", "ACC", 6)
    + '<g transform="translate(6 0)">'
    + "".join(turn(edge("M64 64V18M51 24L64 37L77 24", INK, 16), a) for a in range(0, 360, 60))
    + "".join(turn(edge("M64 64V18M51 24L64 37L77 24", ICE, 8), a) for a in range(0, 360, 60))
    + disc(64, 64, 11, "ACC", 3) + "</g>"
)

# A single long shard.
SHARD = (
    edge("M10 78L30 58M22 98L42 78M40 112L56 96", "ACC", 6)
    + plate("M114 14L104 62L62 104L40 88L36 64L74 26Z", "ACC")
    + paint("M108 20L76 31L42 65L46 82Z", WHITE) + paint("M108 22L99 60L62 97L48 86Z", DEEP)
    + edge("M108 20L47 84", INK, 4) + edge("M66 40L58 48", WHITE, 4)
)

# A shell of ice plates.
SHELL = (
    plate("M64 12L104 28L108 66L92 98L64 114L36 98L20 66L24 28Z", "ACC")
    + paint("M64 18L64 50L42 60L26 64L29 32Z", WHITE) + paint("M64 50L86 60L102 65L88 94L64 107V82Z", DEEP)
    + edge("M64 16V46M25 32L42 56M103 32L86 56M40 96L48 80M88 96L80 80", INK, 4)
    + plate("M64 44L86 56V74L64 88L42 74V56Z", ICE, 4) + paint("M64 49L64 82L47 72V58Z", WHITE)
)

# The tail whips around the body.
SPIN = (
    "".join(plate(d, ICE, 3) for d in ("M84 22L100 6L104 32Z", "M100 48L122 46L110 68Z", "M46 24L42 6L62 18Z"))
    + plate("M64 14Q106 14 112 56Q112 72 104 80Q98 44 66 38Q40 36 36 62Q36 82 58 88L54 74L88 96L52 116L54 104Q18 98 18 62Q20 18 64 14Z", "ACC")
    + paint("M64 20Q96 20 105 52Q92 32 66 31Q34 30 29 60Q27 80 40 91Q24 82 24 62Q26 24 64 20Z", WHITE)
    + disc(69, 62, 17, DEEP) + dot(63, 56, 6, ICE)
)

# The comet itself, face first, dragging its frozen path.
BURN = (
    plate("M8 114L16 66L28 80L32 38L48 56L62 24L104 66L78 90L82 104L54 98L52 110Z", "ACC")
    + paint("M13 108L20 76L30 88L35 49L50 66L63 34L76 48Z", WHITE)
    + plate("M58 32L74 14L96 12L114 28L116 52L102 70L78 72L60 56Z", DEEP)
    + plate("M58 32L74 14L96 12L114 28L108 36L98 30L90 42L80 32L70 44Z", ICE, 3)
    + edge("M72 56L84 50L92 60L108 50M92 60L90 68", "ACC", 5)
)

# --- Zerus

# Six shards of Residue closing on the core.
RESIDUE = (
    "".join(turn(plate("M64 6L77 26L64 50L51 26Z", c) + paint("M64 13V42L56 26Z", WHITE if c == VIOLET else VIOLET), a)
            for a, c in ((0, VIOLET), (60, VIOLET), (120, VIOLET), (180, VIOLET), (240, "ACC"), (300, "ACC")))
    + disc(64, 64, 12, "ACC") + dot(61, 61, 5, WHITE)
)

# A bank of violet dust.
DUST = (
    plate("M22 92Q4 88 8 68Q12 54 28 56Q26 32 48 26Q66 22 76 36Q96 28 106 46Q112 58 104 66Q122 72 116 90Q110 100 94 96Q84 110 68 100Q50 112 40 98Q30 100 22 92Z", "ACC")
    + paint("M16 70Q20 60 34 63Q32 40 50 33Q64 30 72 42Q58 40 52 52Q46 66 34 70Q22 74 18 84Q12 78 16 70Z", VIOLET)
    + edge("M58 78Q58 62 74 62Q88 62 88 74", INK, 5) + edge("M32 86Q38 78 48 82", INK, 5)
    + dot(60, 44, 5, WHITE)
)

# A standing ring of shroud.
VEIL = (
    f'<ellipse cx="64" cy="44" rx="42" ry="17" fill="{OBSIDIAN}" stroke="{INK}" stroke-width="22"/>'
    f'<ellipse cx="64" cy="44" rx="42" ry="17" fill="none" stroke="{VIOLET}" stroke-width="13"/>'
    + plate("M14 48Q26 70 64 70Q102 70 114 48L108 100L96 88L86 110L74 94L62 114L50 94L38 108L30 88L18 98Z", "ACC")
    + paint("M20 58Q30 70 46 74L40 96L32 80L23 86Z", VIOLET) + edge("M64 74V98M86 72L84 96", INK, 4)
    + edge("M16 48Q28 68 64 68Q100 68 112 48", WHITE, 4)
)

# Everything is dragged to the middle.
INVERT = (
    "".join(turn(plate("M54 6H74V26H88L64 50L40 26H54Z", VIOLET if a in (0, 270) else "ACC")
                 + paint("M58 10H63V30H52L63 42V44L48 30H58Z", WHITE), a) for a in (0, 90, 180, 270))
    + disc(64, 64, 14, WHITE) + dot(64, 64, 7, "ACC")
)

# Half shroud, half obsidian.
PHASE = (
    plate("M64 10Q26 16 24 58L14 104L30 96L38 112L50 100L64 110Z", VIOLET)
    + paint("M60 16Q34 22 31 58L26 88L38 84V60Q40 38 60 34Z", WHITE)
    + plate("M64 10L82 22L98 8L98 32L114 40L104 58L112 84L92 92L88 108L64 110Z", OBSIDIAN)
    + edge("M72 28L92 44L88 62M70 92L84 80", "ACC", 5)
    + plate("M42 48H64V72H50Q42 66 42 58Z", INK, 2) + plate("M64 48H86L82 66L64 72Z", "ACC", 3)
    + dot(53, 58, 6, "ACC") + edge("M70 56L79 58", WHITE, 4)
    + disc(64, 86, 11, STEEL, 3) + dot(64, 86, 5, INK)
)

# A lit fuse runs from the blade.
WICK = (
    line("M42 88Q74 96 66 66Q58 40 86 38", VIOLET, 7)
    + turn(plate("M52 40L64 10L76 40L72 84H56Z", OBSIDIAN) + paint("M64 18V80H60L56 41Z", VIOLET)
           + plate("M46 82H82V92H46Z", "ACC", 3) + plate("M57 92H71V112H57Z", STEEL, 3), 225, -28, 20, 0.92)
    + plate("M92 6Q94 18 108 28Q122 44 108 58Q94 68 80 58Q68 46 78 32Q82 38 86 38Q82 20 92 6Z", "ACC")
    + paint("M94 28Q104 38 102 50Q94 58 86 50Q88 44 92 42Z", WHITE)
)

# A stream leaps from one field to the next.
SEEP = (
    puddle(32, 98, 26, 12) + puddle(88, 92, 26, 11)
    + plate("M20 94Q14 16 62 14Q100 14 100 48H116L89 84L62 48H78Q76 36 62 36Q42 36 44 94Z", "ACC")
    + paint("M25 88Q22 22 62 20Q82 20 90 32Q78 26 62 27Q32 30 35 88Z", VIOLET)
    + dot(56, 74, 6, VIOLET) + dot(112, 28, 5, VIOLET)
)

# The crystal breaks from inside.
CRYSTAL = (
    plate("M58 8L86 30L80 58L94 74L62 116L36 92L30 38Z", OBSIDIAN)
    + paint("M58 15L62 44L46 60L40 88L35 40Z", VIOLET) + paint("M64 18L80 32L75 54L66 44Z", "ACC")
    + line("M58 34L68 54L52 68L66 82L60 102M52 68L38 62M68 54L78 58", WHITE, 4)
    + plate("M94 20L110 14L106 34Z", "ACC", 3) + plate("M98 46L118 48L104 62Z", VIOLET, 3)
    + plate("M10 56L24 60L16 74Z", VIOLET, 3) + plate("M12 88L28 94L16 106Z", "ACC", 3)
)

V3 = {
    "keel_passive": ESCORT, "rivet_passive": THIRD_RIVET,
    "astronaut_passive": SAMPLES, "astronaut_q": TETHER, "astronaut_w": LIFELINE, "astronaut_e": MOMENTUM, "astronaut_r": CORRIDOR,
    "epoch_passive": STRIKE, "epoch_q": HAND, "epoch_w": KEY, "epoch_e": LEAP, "epoch_r": MIDNIGHT,
    "comet_passive": COMA, "comet_q": SHARD, "comet_w": SHELL, "comet_e": SPIN, "comet_r": BURN,
    "zerus_passive": RESIDUE, "zerus_q": DUST, "zerus_w": VEIL, "zerus_e": INVERT, "zerus_r": PHASE,
    "zerus_cq": WICK, "zerus_cw": SEEP, "zerus_ce": CRYSTAL,
}
