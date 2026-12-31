"""Chorus, Lumen, Ansible, Ion and Goobler."""
import math

IVORY = "#e9e4d4"
GOLD = "#ddb45a"
NAVY = "#1f2747"
COPPER = "#d9813f"
RUST = "#c8602a"
CORAL = "#e2553d"
AMBER = "#f2b134"
VIOLET = "#8a6fe0"


def line(d, color="ACC", width=8):
    """A stroke with its own ink outline."""
    return edge(d, INK, width + 7) + edge(d, color, width)


def ring(x, y, r, color, width=10):
    return line(f"M{x - r} {y}A{r} {r} 0 1 1 {x + r} {y}A{r} {r} 0 1 1 {x - r} {y}", color, width)


def flip(body):
    return body + f'<g transform="translate(128 0) scale(-1 1)">{body}</g>'


def flare(d, color=WHITE):
    return f'<g filter="url(#g1)">{paint(d, color)}</g>'


def star(x, y, r, waist=0.24, points=4, spin=0):
    out = []
    for i in range(points * 2):
        a = math.radians(spin - 90 + i * 180 / points)
        k = r if i % 2 == 0 else r * waist
        out.append(f"{x + k * math.cos(a):.1f} {y + k * math.sin(a):.1f}")
    return "M" + "L".join(out) + "Z"


def hexagon(x, y, r):
    return star(x, y, r, 1, 3)


def bust(x, y, color, s=1):
    """Head and shoulders of a teammate."""
    return turn(plate("M34 104Q34 70 64 70Q94 70 94 104Z", color) + disc(64, 50, 20, color)
                + edge("M43 96Q45 80 58 78M52 46Q54 38 61 37", WHITE, 5), 0, x - 64, y - 72, s)


def pickler(x, y, s=1, lens=AMBER):
    """The Pickler's head, looking at you through its toothed ring."""
    return turn(plate(star(64, 64, 46, 0.87, 16), GOLD) + disc(64, 64, 34, NAVY, 3)
                + disc(64, 64, 31, IVORY, 3) + paint("M40 52A27 27 0 0 1 88 52L78 58A16 16 0 0 0 50 58Z", RUST)
                + disc(64, 66, 18, STEEL, 3) + disc(64, 66, 12, lens, 3) + dot(64, 66, 5, INK) + dot(59, 61, 4, WHITE), 0, x - 64, y - 64, s)


# --- Chorus

# One fork, two chords: a smooth one and a harsh one.
HARMONICS = (
    plate("M56 70H72L70 116H58Z", GOLD) + edge("M62 78V110", "#ffe9a8", 4)
    + line("M42 14V46Q42 70 64 70Q86 70 86 46V14", STEEL, 14) + edge("M38 14V46Q39 58 47 65", LIGHT, 4)
    + line("M20 24Q6 46 20 68", "ACC", 7)
    + line("M108 22L116 34L104 44L116 56L108 68", CORAL, 7)
)

# Her dish sends power straight up the line.
UPLINK = (
    plate("M34 78L62 88L74 118H22Z", DARK) + edge("M36 112H62", STEEL, 4)
    + turn(f'<ellipse cx="64" cy="62" rx="50" ry="17" fill="{NAVY}" stroke="{INK}" stroke-width="4"/>'
           + edge("M28 60L64 30L100 60", INK, 9) + edge("M28 60L64 30L100 60", STEEL, 4)
           + plate("M64 -8L94 26H77V72H51V26H34Z", "ACC") + paint("M62 2V68H56V21H46Z", WHITE)
           + plate("M12 60Q20 78 64 78Q108 78 116 60Q110 100 64 100Q18 100 12 60Z", IVORY)
           + paint("M66 82Q94 82 109 71Q102 94 66 95Z", "#aaa598") + edge("M40 80Q44 90 50 96M88 80Q84 90 78 96", INK, 3), 38, -4, -2, 0.9)
)

# A note with a bandage on it.
PATCHNOTE = (
    plate("M54 8H70Q74 26 94 34Q120 46 108 82Q100 60 70 54V92Q70 116 42 116Q14 114 16 92Q20 72 54 76Z", "ACC")
    + paint("M59 13H64V82H59ZM22 92Q26 79 46 80Q30 86 28 104Q22 100 22 92Z", WHITE)
    + turn(plate("M40 50H88Q100 50 100 64Q100 78 88 78H40Q28 78 28 64Q28 50 40 50Z", "#f0c49a")
           + plate("M50 50H78V78H50Z", WHITE, 3) + cross(64, 64, 11, CORAL), -28, 0, 0, 0.74)
)

# The same note on Dissonance: cracked, and it stings whoever touches it.
HARSHNOTE = (
    plate("M54 8H70Q74 26 94 34Q120 46 108 82Q100 60 70 54V92Q70 116 42 116Q14 114 16 92Q20 72 54 76Z", CORAL)
    + paint("M59 13H64V44H59ZM22 92Q26 79 46 80Q30 86 28 104Q22 100 22 92Z", WHITE)
    + edge("M50 52L66 60L54 70L72 80", INK, 6)
    + line("M20 18L34 30L22 42L36 54", AMBER, 7) + line("M88 92L102 100L94 110L110 118", AMBER, 7)
)

# A speaker that has started to squeal.
FEEDBACK = (
    plate("M12 12H70V114H12Z", VIOLET) + edge("M18 106V18H62", WHITE, 4)
    + disc(41, 36, 14, GOLD, 3) + disc(41, 36, 7, NAVY, 3)
    + disc(41, 80, 25, GOLD) + disc(41, 80, 17, NAVY, 3) + disc(41, 80, 8, IVORY, 3)
    + line("M80 24L92 38L80 52L92 66L80 80", CORAL, 7) + line("M100 14L114 32L100 50L114 68", CORAL, 7)
)

# The mast reaches everyone.
BROADCAST = (
    line("M40 14Q22 32 40 50M88 14Q106 32 88 50", "ACC", 7) + line("M24 4Q-2 32 24 62M104 4Q130 32 104 62", "ACC", 7)
    + line("M64 38L36 112M64 38L92 112", STEEL, 8) + line("M54 66L82 86M74 66L46 86M44 90H84", STEEL, 5)
    + plate("M24 108H104V118H24Z", GOLD)
    + disc(64, 32, 13, WHITE) + dot(64, 32, 6, "ACC")
)

# --- Lumen

# A triage tag, filled in.
TRIAGE = turn(
    line("M64 22Q70 2 92 4", STEEL, 4)
    + plate("M44 10H84L100 26V118H28V26Z", IVORY) + disc(64, 23, 6, NAVY, 3)
    + cross(64, 52, 19, "ACC")
    + plate("M28 78H100V92H28Z", CORAL, 3) + plate("M28 92H100V105H28Z", AMBER, 3) + plate("M28 105H100V118H28Z", "ACC", 3), 10, 0, 0, 0.94)

# Light catches in the drone's eye.
GLINT = (
    disc(54, 68, 44, IVORY) + paint("M18 84A38 38 0 0 0 54 106V96A30 30 0 0 1 26 80Z", "ACC") + edge("M17 60A38 38 0 0 1 38 34", WHITE, 4)
    + disc(54, 68, 31, NAVY) + disc(54, 68, 21, "ACC", 3) + dot(54, 68, 10, INK) + dot(47, 61, 5, WHITE)
    + plate(star(88, 36, 34, 0.2), WHITE, 4)
)

# The beam held on a teammate, with the mending running down it.
MENDBEAM = (
    bust(86, 84, IVORY, 0.86)
    + edge("M26 34L74 74", INK, 30) + edge("M26 34L74 74", "ACC", 21) + edge("M28 32L76 72", WHITE, 7)
    + disc(28, 34, 21, IVORY) + disc(28, 34, 13, NAVY, 3) + disc(28, 34, 7, "ACC", 3)
    + cross(86, 88, 19, "ACC")
)

# A halo settles over a teammate, and the field closes.
HALO = (
    disc(64, 68, 48, "#15463f") + ring(64, 68, 48, "ACC", 5)
    + bust(64, 82, IVORY, 0.8)
    + f'<ellipse cx="64" cy="30" rx="36" ry="12" fill="none" stroke="{INK}" stroke-width="17"/>'
    + f'<ellipse cx="64" cy="30" rx="36" ry="12" fill="none" stroke="{AMBER}" stroke-width="9"/>'
    + edge("M32 26Q42 19 60 18", WHITE, 4)
)

# The power button for the whole crew.
REBOOT = (
    plate("M40 10H88L118 40V88L88 118H40L10 88V40Z", IVORY) + edge("M17 84V43L43 17H84", WHITE, 4)
    + disc(64, 64, 43, "#12443c")
    + line("M43 47A28 28 0 1 0 85 47", "ACC", 11) + line("M64 28V60", WHITE, 11)
)

# --- Ansible

# Two handsets on one channel.
PAIRED = (
    "".join(turn(line(f"M{76} 44V14", STEEL, 6) + disc(76, 12, 5, WHITE, 3)
                 + plate("M44 40H84V112H44Z", c) + edge("M50 46V104", WHITE, 4)
                 + plate("M54 50H76V68H54Z", NAVY, 3) + edge("M57 80H75M57 90H75M57 100H75", INK, 5), a, dx, 6, 0.86)
            for c, a, dx in ((GOLD, 12, 26), ("ACC", -12, -28)))
    + light("M64 26V34M54 30L58 38M74 30L70 38")
)

# A blip on her scope.
PING = (
    disc(58, 60, 49, IVORY) + edge("M17 52A42 42 0 0 1 46 20", WHITE, 4) + disc(58, 60, 38, "#261a4d", 3)
    + paint("M58 60L58 24A36 36 0 0 1 92 48Z", "ACC")
    + edge("M58 26V94M24 60H92", VIOLET, 3) + edge("M40 60A18 18 0 1 1 76 60A18 18 0 1 1 40 60Z", VIOLET, 3)
    + plate(star(78, 38, 18, 0.45), WHITE, 3) + dot(58, 60, 5, WHITE)
)

# One shield, torn so two can carry it.
SPLIT = (
    turn(plate("M60 12L18 26Q12 84 56 116L48 92L62 76L46 56L60 38Z", "ACC") + paint("M52 22L26 31Q24 58 32 78Q32 52 44 40Z", WHITE), 0, -5, 2)
    + turn(plate("M72 10L110 26Q116 84 68 118L60 94L74 78L58 58L72 40Z", GOLD) + paint("M80 22L103 32Q105 72 80 100L84 78L72 58L80 42Z", "#a87a2c"), 0, 5, -2)
)

# You stand there, I stand here.
SWAP = (
    bust(32, 66, "ACC", 0.72) + bust(96, 66, GOLD, 0.72)
    + line("M24 34Q54 4 88 22", "ACC", 8) + plate("M82 4L112 34L74 38Z", "ACC")
    + line("M104 96Q74 126 40 108", GOLD, 8) + plate("M46 126L16 96L54 92Z", GOLD)
)

# Two particles on one endless loop.
QUANTUM = (
    line("M64 64C50 14 8 20 8 64C8 108 50 114 64 64", "ACC", 11) + line("M64 64C78 14 120 20 120 64C120 108 78 114 64 64", GOLD, 11)
    + line("M55 86Q60 78 64 64Q67 52 72 44", "ACC", 11)
    + edge("M14 56Q16 34 32 32", WHITE, 4) + edge("M114 56Q112 34 96 32", WHITE, 4)
    + disc(35, 64, 14, WHITE) + dot(35, 64, 7, "ACC") + disc(93, 64, 14, WHITE) + dot(93, 64, 7, AMBER)
)

# --- Ion

# Touch the glass and find out.
CHARGE = (
    plate("M42 88H86L98 116H30Z", COPPER) + edge("M44 95H78", "#ffd29b", 4) + edge("M38 106H90", INK, 4)
    + disc(64, 52, 43, "#1b1446")
    + light("M64 52L48 42L42 26L28 24M64 52L82 44L84 28L98 26M64 52L44 60L36 74M64 52L80 62L94 64M64 52L62 30L70 16")
    + disc(64, 52, 10, WHITE, 3) + edge("M28 44A37 37 0 0 1 46 20", WHITE, 5)
)

# The gap between two electrodes, bridged.
ARCPULSE = turn(
    plate("M52 -14H76V6H52Z", COPPER) + plate("M52 122H76V142H52Z", COPPER)
    + plate("M42 2H86V16H42Z", STEEL) + plate("M42 112H86V126H42Z", STEEL) + edge("M48 7H76M48 117H76", LIGHT, 4)
    + plate("M72 16L28 66H52L38 112H60L102 54H76L92 16Z", "ACC") + paint("M75 24L42 60H64L51 104L88 60H64L82 24Z", WHITE), 45, -3, 1, 0.84)

# The floor itself is live.
FIELD = (
    f'<ellipse cx="62" cy="92" rx="52" ry="20" fill="#1b1446" stroke="{INK}" stroke-width="16"/>'
    '<ellipse cx="62" cy="92" rx="52" ry="20" fill="#241a5c" stroke="ACC" stroke-width="8"/>'
    + bolt(30, 64, 1.5, "ACC") + bolt(94, 58, 1.5, "ACC") + bolt(62, 54, 2.3)
)


def sector(x, y, r0, r1, a0, a1):
    def p(r, a):
        a = math.radians(a - 90)
        return f"{x + r * math.cos(a):.1f} {y + r * math.sin(a):.1f}"
    return f"M{p(r0, a0)}L{p(r1, a0)}L{p(r1 * 0.93, (a0 + a1) / 2)}L{p(r1, a1)}L{p(r0, a1)}Z"


# A folding fan with a bolt for every rib.
FAN = (
    "".join(plate(sector(60, 106, 12, 90, a, a + 20), "ACC" if i % 2 else "#4a3aa8", 3) for i, a in enumerate(range(-50, 50, 20)))
    + "".join(f'<g transform="rotate({a} 60 106)">{edge("M60 106V20", INK, 10)}{edge("M60 106V20", IVORY, 5)}</g>' for a in (-50, -30, 30, 50))
    + bolt(62, 50, 1.7)
    + disc(60, 106, 10, COPPER)
)

# The front rolls in.
STORM = (
    plate("M54 60H84L70 82H84L44 120L54 92H40Z", WHITE) + paint("M58 65H75L62 86H72L54 103L61 87H48Z", AMBER)
    + plate("M20 66H38L30 80H38L14 104L20 86H12Z", "ACC") + plate("M92 62H110L102 74H110L92 88L96 78H86Z", "ACC", 3)
    + plate("M26 74Q6 72 8 52Q12 36 28 38Q30 12 56 12Q74 12 82 26Q104 20 112 40Q124 46 118 60Q114 74 98 74Z", "#5546b8")
    + paint("M16 54Q18 44 34 45Q36 19 56 18Q70 18 77 30Q62 26 54 38Q50 52 34 52Q22 54 19 64Q15 60 16 54Z", "ACC")
    + edge("M66 58Q68 46 82 48Q92 50 92 60", INK, 5)
)

# --- Goobler

# A lock that opens in ones and zeroes.
BINARY = (
    line("M34 50V36A22 22 0 0 1 78 36V50", STEEL, 12) + edge("M31 48V36A25 25 0 0 1 48 13", LIGHT, 4)
    + plate("M10 46H102V108H10Z", RUST) + edge("M16 98V52H94", "#f0985a", 4)
    + plate("M20 58H92V96H20Z", NAVY)
    + light("M34 68L41 64V90M34 90H48") + light("M62 77Q62 64 71 64Q80 64 80 77Q80 90 71 90Q62 90 62 77Z")
)

# The Pickler, already in the air.
INTERCEPT = (
    edge("M10 40L34 26M8 60L26 50", "ACC", 6)
    + line("M44 74L22 80L10 102M58 86L42 100L36 120", STEEL, 8) + disc(10, 104, 7, RUST, 3) + disc(36, 118, 7, RUST, 3)
    + plate("M30 62L56 40L72 76L46 92Z", RUST)
    + plate("M20 44L46 30L52 44L28 58Z", "#4a86d8") + edge("M33 38L40 51", INK, 3)
    + pickler(78, 48, 0.86)
)

# The core throws out one long tongue of fire.
SOLARFLARE = (
    plate("M56 42Q58 6 104 10Q82 20 86 36Q104 26 120 40Q100 44 94 58Q110 60 114 80Q92 70 78 88Z", COPPER)
    + paint("M64 46Q66 20 88 15Q74 28 78 44Q90 40 104 40Q88 46 84 64Q94 64 102 68Q88 68 78 78Z", AMBER)
    + disc(48, 76, 36, "ACC") + dot(48, 76, 24, "#fff0b0") + edge("M20 70A29 29 0 0 1 38 49", WHITE, 5)
)

# Burning hard for the port.
DOCKING = (
    plate("M88 38Q112 44 122 64Q112 84 88 90Z", COPPER) + flare("M88 50Q102 54 110 64Q102 74 88 78Z", "#fff0b0")
    + plate("M72 50L90 34V94L72 78Z", STEEL) + edge("M79 52L85 46", LIGHT, 4)
    + plate("M40 38H74V90H40Z", IVORY) + plate("M40 56H74V72H40Z", RUST, 3) + disc(57, 64, 10, "#4a86d8", 3) + dot(54, 61, 3, WHITE)
    + plate("M8 12H24V116H8Z", STEEL) + edge("M13 18V108", LIGHT, 4)
    + plate("M24 26L44 40V54H24ZM24 102L44 88V74H24Z", "ACC")
)

# The Pickler, swollen and red hot.
GIANT = (
    plate(star(64, 58, 56, 0.84, 14), CORAL) + dot(64, 58, 42, COPPER)
    + flip(line("M42 80L22 90L18 110", STEEL, 9) + plate("M6 108H32V118H6Z", IVORY))
    + pickler(64, 58, 1.0, CORAL)
)

V3 = {
    "chorus_passive": HARMONICS, "chorus_q": UPLINK, "chorus_w": PATCHNOTE, "chorus_w_harsh": HARSHNOTE, "chorus_e": FEEDBACK, "chorus_r": BROADCAST,
    "lumen_passive": TRIAGE, "lumen_q": GLINT, "lumen_w": MENDBEAM, "lumen_e": HALO, "lumen_r": REBOOT,
    "ansible_passive": PAIRED, "ansible_q": PING, "ansible_w": SPLIT, "ansible_e": SWAP, "ansible_r": QUANTUM,
    "ion_passive": CHARGE, "ion_q": ARCPULSE, "ion_w": FIELD, "ion_e": FAN, "ion_r": STORM,
    "goobler_passive": BINARY, "goobler_q": INTERCEPT, "goobler_w": SOLARFLARE, "goobler_e": DOCKING, "goobler_r": GIANT,
}

# Shift and size for drawings that would touch the frame line.
FIT = {
    "chorus_passive": (0, 2, 0.98), "chorus_r": (0, 6, 0.94), "ansible_e": (0, -1, 0.96),
    "ansible_r": (1, 0, 0.89), "ion_w": (2, 0, 0.97), "ion_e": (4, -1, 0.81), "goobler_passive": (0, 2, 1),
    "goobler_q": (3, -2, 0.97), "goobler_r": (0, 3, 0.97),
}
for _key, (_dx, _dy, _size) in FIT.items():
    V3[_key] = turn(V3[_key], 0, _dx, _dy, _size)
