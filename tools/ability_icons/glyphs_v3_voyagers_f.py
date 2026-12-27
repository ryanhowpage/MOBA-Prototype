"""Accretor, Roche, Corvid and Kite."""

STONE = "#8f7d62"
STONE_LIT = "#cdb68c"
STONE_DARK = "#54483c"
NAVY = "#3a4a68"
MOON = "#d9dfe8"
MOON_DARK = "#8995ab"
WATER = "#1f7f8c"
PLUM = "#40376a"
FEATHER = "#c9b8ff"
RED = "#ff4a5a"
IVORY = "#e9e4d4"
ORANGE = "#ee7a2e"
GOLD = "#ddb45a"
TEAL = "#2f7a68"
HOT = "#ffc44a"
COAL = "#2c323d"


def line(d, color="ACC", width=8):
    """A stroke with its own ink outline."""
    return edge(d, INK, width + 7) + edge(d, color, width)


def flip(body):
    return f'<g transform="translate(128 0) scale(-1 1)">{body}</g>'


def spin(deg, x, y, body):
    return f'<g transform="rotate({deg} {x} {y})">{body}</g>'


def flare(d, color="ACC"):
    return f'<g filter="url(#g1)">{paint(d, color)}</g>'


def rock(x, y, s, deg=0, width=4):
    """A faceted lump of debris."""
    return (f'<g transform="translate({x} {y}) rotate({deg}) scale({s})">'
            + plate("M-18 -8L-6 -20L12 -17L21 -2L14 16L-6 20L-20 8Z", STONE, width / s)
            + paint("M-15 -6L-5 -17L10 -14L2 -2Z", STONE_LIT) + paint("M18 -1L12 14L-4 17L3 0Z", STONE_DARK) + "</g>")

# --- Accretor

# The body with its ring of debris.
ACCRETE = spin(-16, 64, 64,
    edge("M17 66A47 19 0 0 1 111 66", INK, 16) + edge("M17 66A47 19 0 0 1 111 66", "ACC", 9)
    + disc(64, 60, 32, STONE) + paint("M36 60A28 28 0 0 1 68 32L54 44L52 60L38 66Z", STONE_LIT) + paint("M92 56A28 28 0 0 1 72 87L70 66Z", STONE_DARK)
    + edge("M54 44L52 60L70 66L92 54M54 44L70 38M70 66L72 88", INK, 3.5)
    + edge("M17 66A47 19 0 0 0 111 66", INK, 16) + edge("M17 66A47 19 0 0 0 111 66", "ACC", 9)
    + edge("M30 77Q46 82 62 82", "#ffffff", 3)
    + rock(18, 62, 0.42) + rock(109, 60, 0.5, 40) + rock(88, 83, 0.5, 80))

# A grab closes on loose debris.
GATHER = (
    line("M60 14V34", STEEL, 8)
    + rock(46, 84, 0.66, 20) + rock(70, 78, 0.72, 70) + rock(58, 100, 0.7, 130)
    + plate("M54 36Q18 40 16 78L30 104L38 92L32 78Q34 60 56 58ZM66 36Q102 40 104 78L90 104L82 92L88 78Q86 60 64 58Z", STEEL)
    + edge("M50 43Q26 48 23 76", WHITE, 5)
    + plate("M40 28H80V54H40Z", "ACC") + edge("M46 35H70", "#ffffff", 4) + disc(60, 44, 6, NAVY, 3)
)

# A boulder at full roll.
ROLL = (
    edge("M14 44H26M14 64H22", "ACC", 6)
    + plate("M66 16L90 22L106 42L108 66L94 90L70 98L44 90L30 68L32 42L46 24Z", STONE)
    + paint("M65 21L48 28L37 44L36 64L56 58L74 40Z", STONE_LIT) + paint("M103 64L90 86L70 93L48 86L66 76L84 58Z", STONE_DARK)
    + edge("M65 20L74 40L56 58L36 66M74 40L103 44M56 58L66 76L50 88M66 76L92 86", INK, 4)
    + line("M22 84Q30 108 58 113", "ACC", 7) + plate("M52 100L74 114L52 120Z", "ACC", 3)
)

# The shell breaks inward on a white core.
COLLAPSE = (
    plate("M40 18L70 12L98 24L112 52L108 84L84 108L52 112L24 96L14 66L20 38Z", STONE) + paint("M42 23L69 17L92 27L70 40L46 44L26 62L19 64L25 41Z", STONE_LIT)
    + edge("M64 62L70 14M64 62L110 54M64 62L84 106M64 62L26 94M64 62L22 38", INK, 6)
    + plate("M64 34L74 48L92 46L84 62L94 78L76 78L66 94L56 80L36 82L44 66L34 50L54 48Z", "ACC") + disc(64, 64, 15, "#05040c", 4) + edge("M55 63A9 9 0 0 1 63 55", "#ffffff", 3)
    + "".join(turn(plate("M50 -4H78V8H88L64 28L40 8H50Z", IVORY), a) for a in (0, 90, 270))
)

# --- Roche

# A tithe bowl catches the healing it takes.
TITHE = (
    plate("M64 8Q82 30 82 42A18 18 0 0 1 46 42Q46 30 64 8Z", "ACC") + cross(64, 42, 11, "#ffffff")
    + plate("M24 62H104Q104 88 72 92V102L88 106V114H40V106L56 102V92Q24 88 24 62Z", GOLD) + paint("M30 68H48Q48 80 58 87Q32 84 30 68Z", WHITE)
    + f'<ellipse cx="64" cy="63" rx="40" ry="9" fill="{WATER}" stroke="{INK}" stroke-width="4"/>' + edge("M40 63Q52 58 64 63T88 62", "ACC", 4)
)

# A slab splits along one bright line.
FRACTURE = (
    plate("M14 34L56 16L68 34L52 50L62 66L42 82L44 100L26 108L14 94Z", MOON) + paint("M19 38L54 22L61 34L40 52L20 60Z", "#ffffff")
    + plate("M78 18L112 28L114 74L88 84L66 108L56 104L56 88L76 70L66 52L82 36Z", MOON_DARK) + paint("M80 24L107 32V50L76 52L88 38Z", MOON)
    + flare("M72 14L76 36L58 51L70 68L48 85L50 114L43 112L42 82L60 67L49 50L66 35Z")
    + edge("M72 18L73 36L54 51L66 68L45 84L47 110", "#ffffff", 4)
)

# One great wave turns over.
TIDE = (
    plate("M14 104Q10 40 58 22Q96 12 112 46Q114 62 102 68Q98 50 82 50Q66 52 68 70Q72 90 114 90V112H14Z", WATER)
    + paint("M20 96Q20 48 60 29Q88 20 102 40Q78 30 60 48Q46 64 54 88Q34 78 20 96Z", "ACC")
    + edge("M112 46Q96 12 58 22Q32 32 22 56", "#ffffff", 6)
    + edge("M28 104Q34 84 46 92M60 104Q74 98 88 103", "#ffffff", 4)
    + disc(94, 78, 5, "#ffffff", 3) + disc(82, 64, 4, "#ffffff", 3)
)

# A cuff on a rope of water.
TIDEBIND = (
    line("M14 104Q22 78 36 90T56 78", "ACC", 11) + edge("M18 98Q26 82 36 90T52 80", "#ffffff", 3)
    + spin(35, 76, 48,
           f'<circle cx="76" cy="46" r="26" fill="none" stroke="{INK}" stroke-width="22"/><circle cx="76" cy="46" r="26" fill="none" stroke="{MOON}" stroke-width="14"/>'
           + edge("M52 40A26 26 0 0 1 72 21", "#ffffff", 5)
           + plate("M66 12H86V28H66Z", WATER) + edge("M76 17V23", "ACC", 5)
           + plate("M64 64H88V84H64Z", MOON_DARK) + disc(76, 75, 5, INK, 1))
)

# A moon pulled apart at the limit.
ROCHE_LIMIT = (
    plate("M68 16Q28 14 18 52Q12 92 48 110Q62 114 70 110L60 92L74 78L60 60L78 44Z", MOON)
    + paint("M62 21Q32 22 24 54Q20 78 34 96Q34 58 62 21Z", "#ffffff")
    + disc(40, 58, 8, MOON_DARK, 3) + disc(48, 86, 6, MOON_DARK, 3) + disc(56, 36, 5, MOON_DARK, 3)
    + flare("M78 40L64 60L79 78L66 92L72 106L82 96L88 78L78 62L90 44Z") + edge("M78 46L70 60L82 78L73 92", "#ffffff", 4)
    + plate("M82 20L100 26L104 42L90 46L80 36Z", MOON) + plate("M94 54L112 52L114 68L100 74L90 66Z", MOON) + plate("M108 24L116 32L110 40Z", MOON, 3)
    + plate("M82 82L92 78L94 84L82 92Z", MOON, 3)
)

# --- Corvid


def quill(tip):
    return (plate("M64 10Q86 36 78 78L66 94V112H62V94L50 78Q42 36 64 10Z", PLUM)
            + paint("M64 16V88L54 75Q47 40 64 16Z", FEATHER) + paint("M64 16Q82 38 75 64L64 52Z", tip)
            + edge("M64 24V104", INK, 3) + edge("M78 58L69 66M51 70L58 76", INK, 3.5))


def raven(color=PLUM):
    """Seen from above, flying up."""
    wing = (plate("M58 34Q34 18 10 44L22 48L12 64L28 62L24 80L42 68L58 66Z", color)
            + paint("M55 38Q36 26 20 42L34 46L54 50Z", "ACC"))
    return (wing + flip(wing) + plate("M56 74L44 104L58 98L64 110L70 98L84 104L72 74Z", color)
            + plate("M52 34Q54 24 64 24T76 34L74 78L64 88L54 78Z", color) + paint("M57 40Q58 32 64 31V80L58 75Z", FEATHER)
            + plate("M57 28L64 8L71 28Z", STEEL, 3) + edge("M57 34H71", RED, 5))

# Three feathers left as a mark.
FLOCK_MARK = (
    "".join(spin(a, 64, 106, quill(c)) for a, c in ((-34, "ACC"), (34, "ACC"), (0, RED)))
    + disc(64, 102, 11, STEEL) + dot(64, 102, 5, RED)
)

# The raven's head snaps forward.
PECK = (
    plate("M20 112L14 78L22 82L16 54L28 58L30 34Q46 14 70 20Q92 26 92 50Q90 70 78 76L70 90L76 112Z", PLUM)
    + paint("M34 40Q46 24 64 26Q48 40 46 62L38 84L28 78L36 66Z", "ACC")
    + plate("M80 28Q106 28 116 60Q100 52 82 54Z", STEEL) + paint("M84 33Q100 34 108 48Q96 44 84 46Z", "#ffffff")
    + plate("M80 60L108 74Q92 82 74 78Z", STEEL)
    + plate("M52 38L88 34V46L60 50Z", INK, 2) + edge("M62 43L84 40", RED, 6)
)

# The body breaks into birds.
SCATTER = "".join(f'<g transform="translate({x} {y}) rotate({a}) scale(.6) translate(-64 -62)">{raven("#5b4d95")}</g>'
                  for x, y, a in ((66, 40, 10), (38, 84, -122), (91, 87, 126)))

# A raven pulls itself back together.
REFORM = (
    raven()
    + plate("M10 18L24 24L18 34ZM34 12L44 16L36 24Z", "ACC", 3) + plate("M118 18L104 24L110 34ZM94 12L84 16L92 24Z", "ACC", 3)
    + edge("M20 92L32 84M16 106L30 96", "ACC", 5)
)

# The stoop.
FLOCK_STRIKE = (
    turn(
         edge("M46 4V-6M64 8V-8M82 4V-6", RED, 7)
         + "".join(f(plate("M56 90Q24 66 20 8L36 28L42 10L58 44Z", PLUM) + paint("M52 78Q32 58 27 26L38 40L44 26L54 48Z", "ACC")) for f in (str, flip))
         + plate("M64 16L76 44L78 90L64 104L50 90L52 44Z", PLUM) + paint("M63 24V96L55 88L57 46Z", FEATHER)
         + plate("M52 92L64 126L76 92L64 98Z", STEEL) + edge("M54 86L63 91M74 86L65 91", RED, 5), 38, -2, 3, 0.82)
)

# --- Kite


def drone():
    """A kite drone from above, nose up."""
    return (plate("M64 10L114 90L76 80L64 96L52 80L14 90Z", IVORY)
            + paint("M64 18L22 85L52 75L64 88Z", "#ffffff") + paint("M46 47L36 63L60 58V46ZM82 47L92 63L68 58V46Z", ORANGE)
            + paint("M30 72L22 85L46 77L50 68ZM98 72L106 85L82 77L78 68Z", TEAL)
            + plate("M64 22L72 46V72L64 84L56 72V46Z", TEAL, 3) + disc(64, 44, 6, "ACC", 3))


def small(x, y, deg, s):
    return f'<g transform="translate({x} {y}) rotate({deg}) scale({s}) translate(-64 -56)">{drone()}</g>'

# The wake curls off both wingtips.
WINGWASH = turn(
    line("M20 78V94Q22 112 38 108Q46 102 38 96M108 78V94Q106 112 90 108Q82 102 90 96", "ACC", 7)
    + edge("M64 100V114", "ACC", 7)
    + small(64, 46, 0, 0.92), 45, 0, 0, 0.88)

# A flight of drones on its way.
VOLLEY = (
    edge("M14 30H26M14 62H36M14 92H22", "ACC", 6)
    + small(48, 32, 90, 0.42) + small(44, 92, 90, 0.42) + small(82, 62, 90, 0.68)
)

# The twin-tank pack, lit.
BOOST = (
    flare("M26 84H50Q50 102 38 114Q26 102 26 84ZM78 84H102Q102 102 90 114Q78 102 78 84Z")
    + paint("M32 84H44Q44 96 38 104Q32 96 32 84ZM84 84H96Q96 96 90 104Q84 96 84 84Z", "#ffffff")
    + plate("M48 28H80V74H48Z", IVORY) + plate("M55 34H73V46H55Z", "ACC", 3) + edge("M56 62L64 54L72 62", ORANGE, 6)
    + "".join(f(plate("M22 34Q22 14 38 14T54 34V72H22Z", TEAL) + edge("M29 62V34Q30 22 38 21", "#a9e0cf", 5)
                + plate("M20 46H56V56H20Z", ORANGE, 3) + plate("M26 72H50L54 86H22Z", STEEL)) for f in (str, flip))
)

# A wide-mouthed gun kicks back.
RECOIL = (
    plate("M80 44L92 28L96 40L112 26L108 44L120 50L108 58L114 74L98 66L90 80L80 62Z", HOT) + paint("M82 48L94 42L102 50L94 58L82 58Z", "#ffffff")
    + plate("M26 58H48L42 92H18Z", COAL) + edge("M29 68H40M26 80H37", STEEL, 5)
    + plate("M14 38L24 30H58V64H20L14 56Z", TEAL) + edge("M24 37H50", "#a9e0cf", 5) + plate("M30 46H48V56H30Z", "ACC", 3)
    + plate("M54 34H66L84 22V80L66 62H54Z", STEEL) + paint("M59 39H68L79 32V46H59Z", "#ffffff")
    + line("M80 102H52", "ACC", 7) + plate("M56 88L36 102L56 116Z", "ACC", 3)
)

# Drones stoop on one patch of ground.
BARRAGE = (
    f'<ellipse cx="60" cy="98" rx="44" ry="13" fill="none" stroke="{INK}" stroke-width="14"/><ellipse cx="60" cy="98" rx="44" ry="13" fill="none" stroke="ACC" stroke-width="7"/>'
    + plate("M60 70L67 84L82 80L74 94L84 104L66 102L58 112L51 102L34 104L44 93L36 80L52 84Z", HOT, 3) + dot(59, 93, 8, "#ffffff")
    + small(28, 44, 180, 0.42) + small(96, 44, 180, 0.42) + small(62, 38, 180, 0.52)
)

V3 = {
    "accretor_passive": ACCRETE, "accretor_q": GATHER, "accretor_e": ROLL, "accretor_r": COLLAPSE,
    "roche_passive": TITHE, "roche_q": FRACTURE, "roche_w": TIDE, "roche_e": TIDEBIND, "roche_r": ROCHE_LIMIT,
    "corvid_passive": FLOCK_MARK, "corvid_q": PECK, "corvid_w": SCATTER, "corvid_e": REFORM, "corvid_r": FLOCK_STRIKE,
    "kite_passive": WINGWASH, "kite_q": VOLLEY, "kite_w": BOOST, "kite_e": RECOIL, "kite_r": BARRAGE,
}

# Its arrows would be cut off at the edge at full size.
V3["accretor_r"] = turn(V3["accretor_r"], 0, 0, 0, 0.84)
