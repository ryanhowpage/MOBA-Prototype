"""Redshift, Null, Glass and Hush."""
import math

GHOST = "#c8304a"
SLATE = "#4b4f63"
COAL = "#262b38"
PALE = "#d5d3de"
ORANGE = "#d9712c"
IVORY = "#e9e4d4"
VOID = "#0a0714"
BONE = "#c9cedd"
LILAC = "#c9a4e6"
JADE = "#3f9c94"
AMBER = "#f2c25a"
CLOTH = "#8d8578"
RED = "#ff4a5a"


def line(d, color="ACC", width=8):
    """A stroke with its own ink outline."""
    return edge(d, INK, width + 7) + edge(d, color, width)


def arc(x, y, r, a, b):
    """Clockwise arc between two angles in degrees, 0 at the right."""
    p = [(x + r * math.cos(math.radians(t)), y + r * math.sin(math.radians(t))) for t in (a, b)]
    return f"M{p[0][0]:.1f} {p[0][1]:.1f}A{r} {r} 0 {int(b - a > 180)} 1 {p[1][0]:.1f} {p[1][1]:.1f}"


def flare(d, color="ACC"):
    return f'<g filter="url(#g1)">{paint(d, color)}</g>'


def at(x, y, s, body):
    return f'<g transform="translate({x} {y}) scale({s})">{body}</g>'


# --- Redshift

HELM = "M30 78Q20 34 58 24Q96 18 104 50L100 74L84 94H46Z"

# Her helmet, and the red image of it she leaves behind.
LAG = (
    at(-8, 2, 0.84, plate("M52 30L14 12L32 48Z", GHOST) + plate(HELM, "#ff5a78") + edge("M36 74Q30 42 58 32", "#ffd0da", 6))
    + at(30, 28, 0.84, plate("M52 30L14 12L32 48Z", ORANGE) + plate(HELM, "#7d839c") + paint("M37 74Q32 40 60 30Q48 48 50 86Z", "#f2f0fa")
         + flare("M58 46L106 48L102 64L66 66Z") + edge("M68 55L98 56", "#ffffff", 5) + edge("M66 80H84", PALE, 4))
)

# Her light blade, straight through.
SLIP = (
    edge("M14 62L44 32M40 112L66 86", "ACC", 6)
    + turn(flare("M55 82V14L64 -4L73 14V82Z") + paint("M60 80V16L64 6L68 16V80Z", "#ffffff")
           + plate("M44 80H84L78 92H50Z", ORANGE) + plate("M56 90H72V120H56Z", SLATE) + edge("M58 100H70M58 110H70", PALE, 4), 45)
)


def runner(color, trim):
    limbs = "".join(line(d, color, 11) for d in ("M58 70L42 88L20 84", "M72 46L52 52L44 68"))
    return (limbs + line("M74 46L60 70", color, 19) + line("M59 71L82 82L78 106", color, 12) + line("M75 48L94 58L107 45", color, 10)
            + disc(86, 26, 13, color) + trim)


# Running faster than her own outline.
BLUR = (
    at(-8, 0, 1, f'<g opacity=".7">{runner(GHOST, "")}</g>')
    + at(8, 0, 1, runner(SLATE, edge("M84 25H98", "ACC", 6) + edge("M74 44L62 64", PALE, 4)
                      + plate("M76 34Q56 28 38 38Q24 44 12 36Q22 54 42 50Q60 44 76 44Z", "ACC", 3.5)))
)

# A picture of where she was, and the way back into it.
RECALL_IMAGE = (
    turn(plate("M32 14H104V108H32Z", IVORY) + plate("M40 22H96V84H40Z", COAL, 3)
         + paint("M46 84Q46 64 60 60Q52 52 54 42Q58 30 70 30Q82 32 83 44Q82 54 76 60Q90 64 91 84Z", GHOST) + edge("M66 44H81", "ACC", 6)
         + edge("M66 44H81", "#ffffff", 2), 9)
    + line("M54 110Q26 110 26 84V76", "ACC", 8) + plate("M13 80L26 58L41 80Z", "ACC", 3.5)
)

# The delay runs out in light.
LIGHT_DELAY = (
    plate("M34 26H94Q94 50 72 64Q94 78 94 102H34Q34 78 56 64Q34 50 34 26Z", COAL) + edge("M41 32Q43 46 56 56", PALE, 4)
    + flare("M46 44H82Q76 54 64 62Q52 54 46 44Z") + flare("M61 60H67V84H61Z") + flare("M40 100Q46 82 64 78Q82 82 88 100Z")
    + paint("M54 47H70L62 56ZM50 97Q56 87 64 84Q66 90 62 97Z", "#ffffff")
    + plate("M24 12H104V28H24Z", ORANGE) + plate("M24 100H104V116H24Z", ORANGE) + edge("M32 18H84M32 106H70", WHITE, 4)
)

# --- Null

MASK = (
    plate("M66 4Q92 16 104 48L100 84L82 112H46L28 84L24 48Q38 20 66 4Z", BONE)
    + paint("M62 14Q42 26 32 50L35 80L46 96L40 60Q44 36 62 14Z", "#ffffff")
    + plate("M64 32Q90 38 90 66Q86 92 64 100Q42 92 38 66Q38 38 64 32Z", VOID) + edge("M48 72L82 58", "ACC", 9) + edge("M54 69L78 60", "#ffffff", 3)
)

# Every takedown winds him back up.
RESET = (
    line(arc(64, 64, 41, -40, 262), "ACC", 11) + edge(arc(64, 64, 41, 150, 230), "#ffffff", 4)
    + plate("M52 6L86 24L54 42Z", "ACC", 4)
    + at(33, 33, 0.48, MASK)
)

# He steps out of the hole in space.
BLINK = (
    f'<ellipse cx="38" cy="64" rx="21" ry="44" fill="{VOID}" stroke="{INK}" stroke-width="18"/><ellipse cx="38" cy="64" rx="21" ry="44" fill="none" stroke="ACC" stroke-width="10"/>'
    + edge("M20 48Q23 28 33 22", "#ffffff", 4)
    + at(14, 4, 0.92, runner(SLATE, plate("M78 36Q58 30 44 44Q34 54 20 50Q30 72 52 62Q66 52 76 48Z", "ACC", 3.5)
                             + plate("M72 28Q74 8 92 10L102 22L100 36L88 42L76 38Z", BONE, 3.5) + plate("M84 20L101 20V33L86 36Z", VOID, 2) + edge("M88 29L98 26", "ACC", 4)))
)

# The curved sword with a void along its edge.
VOID_EDGE = (
    plate("M38 82Q80 68 112 12Q118 62 84 90Q66 104 48 98Z", BONE) + paint("M42 83Q80 72 106 28Q92 66 46 88Z", "#ffffff")
    + flare("M50 97Q68 100 83 87Q112 62 111 24Q100 64 74 82Q60 92 46 92Z")
    + edge("M52 95Q92 88 110 34", "#ffffff", 2.5)
    + plate("M26 74L38 70L58 100L48 108Z", "ACC") + plate("M34 86L46 100L26 116L14 104Z", SLATE) + edge("M24 98L33 109", BONE, 4)
)

# One wide cut, worst down the middle.
VOID_CUT = (
    plate("M36 12Q112 22 114 64Q112 98 36 116Q82 90 82 64Q82 38 36 12Z", "ACC") + paint("M52 20Q104 32 107 62Q92 38 52 20Z", "#ffffff")
    + edge("M74 98Q96 82 96 64Q96 48 80 34", VOID, 6)
    + plate("M10 64L86 54L102 64L86 74Z", "#ffffff") + edge("M14 40L52 44M14 88L52 84", "ACC", 6)
)

# The hole he lands in.
EVENT_VOID = (
    "".join(turn(plate("M40 60Q34 22 70 14Q104 10 114 40Q92 26 76 34Q62 42 66 58Z", "ACC") + edge("M48 48Q50 26 72 21Q86 18 96 24", "#ffffff", 4), a, 0, 0, 0.98)
            for a in (-40, 80, 200))
    + disc(64, 64, 26, VOID) + f'<g filter="url(#g1)"><circle cx="64" cy="64" r="22" fill="none" stroke="ACC" stroke-width="4"/></g>'
)

# --- Glass


def knife(a, b):
    """A crystal throwing knife, point up."""
    return (plate("M64 4L82 34L74 84H54L46 34Z", a) + paint("M63 13V80H57L50 35Z", "#ffffff") + paint("M65 40L78 35L71 80H65Z", b)
            + plate("M48 82H80V91H48Z", JADE, 3.5) + plate("M56 90H72V118H56Z", COAL) + edge("M58 99H70M58 108H70", LILAC, 4))


# Light goes in white and comes out in colors.
REFRACTION = (
    edge("M12 70L46 54", INK, 15) + edge("M12 70L46 54", "#ffffff", 8)
    + "".join(edge(f"M72 {58 + k}L114 {y}", INK, 14) for k, y in ((0, 36), (4, 56), (8, 76)))
    + "".join(edge(f"M72 {58 + k}L114 {y}", c, 8) for k, y, c in ((0, 36, RED), (4, 56, AMBER), (8, 76, JADE)))
    + plate("M60 14L100 100H20Z", "ACC") + paint("M59 26L56 94H28Z", "#ffffff") + paint("M62 26L93 95H60Z", LILAC)
    + edge("M60 16L57 98", INK, 3)
)

# A crystal knife, half out of phase.
PHASE_KNIFE = (
    edge("M14 78L30 62M46 114L62 98", "ACC", 6)
    + turn('<g opacity=".4" transform="translate(-20 14)">' + paint("M64 4L82 34L74 84H54L46 34Z", "ACC") + "</g>"
           + knife("ACC", LILAC), 45, 3, -3, 0.98)
)

# The air wraps around a glass dart.
SLIPSTREAM = (
    plate("M116 64L44 26L60 64L44 102Z", "ACC") + paint("M106 62L52 34L65 62Z", "#ffffff") + paint("M106 67L52 95L65 67Z", LILAC) + edge("M62 64H112", INK, 3)
    + line("M108 36Q70 6 32 14Q14 20 20 32Q28 40 34 30", JADE, 6) + line("M108 92Q70 122 32 114Q14 108 20 96Q28 88 34 98", JADE, 6)
    + edge("M14 64H42", "ACC", 6)
)

# A pane with a hole punched through it.
SHATTER = (
    turn(plate("M14 14H114V114H14Z", LILAC) + paint("M19 19H62L19 62Z", "#efe0ff") + paint("M109 60V109H64Z", "ACC")
         + edge("M64 64L22 14M64 64L70 14M64 64L114 32M64 64L114 74M64 64L88 114M64 64L46 114M64 64L14 84M64 64L14 46", INK, 5)
         + edge("M36 32L68 30L92 46L100 70L80 94L52 98L30 78L34 54Z", INK, 4)
         + plate("M64 34L72 50L92 48L82 64L92 82L73 80L60 96L54 78L34 76L47 62L38 46L56 50Z", VOID, 4), 0, 0, 0, 0.96)
)

# A whole hand of blades.
EDGES = at(15, 14, 0.76,
    "".join(f'<g transform="rotate({a} 64 112)">' + plate("M64 8L76 36L69 92H59L52 36Z", c) + paint("M63 18V88H60L55 36Z", "#ffffff") + "</g>"
            for a, c in ((-40, JADE), (40, JADE), (-20, LILAC), (20, LILAC), (0, "ACC")))
    + plate("M44 92Q64 80 84 92L78 114H50Z", COAL) + edge("M52 98Q64 91 76 98", JADE, 5))

# --- Hush

# The listener hears nothing back.
DEAD_SIGNAL = (
    plate("M32 60Q30 24 64 22Q98 24 96 60V92L82 106H46L32 92Z", CLOTH) + edge("M44 34L82 30M42 42L70 38", PALE, 4)
    + line("M22 60Q20 16 64 14Q108 16 106 60", PALE, 8)
    + plate("M38 50H90V88H38Z", COAL) + f'<g filter="url(#g1)">{edge("M43 70H54L59 58L66 80L70 70H85", "ACC", 5)}</g>'
    + "".join(disc(x, 68, 16, PALE) + disc(x, 68, 8, "ACC", 3) for x in (26, 102))
)

# The squeal sharpens into a spike.
FEEDBACK = (
    line("M12 84H24L32 58L44 108L56 52L66 84", "ACC", 7)
    + plate("M116 12L98 72L86 64L68 90L54 76L78 54L62 42Z", PALE) + paint("M108 19L70 42L82 53L64 74Z", "#ffffff") + paint("M112 20L96 65L86 58Z", JADE)
)

# A studio microphone, cut off.
DEAD_AIR = (
    line("M28 56V66Q28 88 64 88Q100 88 100 66V56", SLATE, 7) + line("M64 90V106", SLATE, 8) + plate("M38 102H90V114H38Z", SLATE)
    + plate("M42 34Q42 12 64 12T86 34V58Q86 78 64 78T42 58Z", "ACC") + paint("M48 34Q48 20 60 18V72Q48 70 48 58Z", "#ffffff")
    + edge("M46 34H82M46 46H82M46 58H82", INK, 5)
    + line("M106 20L22 104", RED, 9)
)

# Straight to the strongest bar.
SIGNAL_JUMP = (
    "".join(plate(f"M{x} {y}H{x + 17}V112H{x}Z", c) + edge(f"M{x + 5} {y + 7}V104", "#ffffff", 3)
            for x, y, c in ((14, 88, SLATE), (37, 74, SLATE), (60, 58, SLATE), (83, 44, "ACC")))
    + line("M24 74Q28 28 74 28", "ACC", 8) + plate("M70 14L96 30L68 44Z", "ACC", 4)
)

# The picture tears and goes dark.
DROPOUT = (
    line("M56 34L38 12M68 34L88 12", PALE, 5)
    + plate("M14 32H114V106H14Z", CLOTH) + edge("M20 98V38H106", PALE, 4)
    + plate("M24 42H88V98H24Z", VOID)
    + paint("M28 46H66V54H28ZM40 70H84V76H40ZM28 88H58V94H28Z", "ACC") + paint("M46 56H84V62H46ZM28 78H50V84H28Z", "#ffffff") + paint("M72 46H84V52H72ZM28 64H38V72H28Z", RED)
    + disc(101, 52, 6, "ACC", 3) + disc(101, 70, 6, PALE, 3)
)

V3 = {
    "redshift_passive": LAG, "redshift_q": SLIP, "redshift_w": BLUR, "redshift_e": RECALL_IMAGE, "redshift_r": LIGHT_DELAY,
    "null_passive": RESET, "null_q": BLINK, "null_w": VOID_EDGE, "null_e": VOID_CUT, "null_r": EVENT_VOID,
    "glass_passive": REFRACTION, "glass_q": PHASE_KNIFE, "glass_w": SLIPSTREAM, "glass_e": SHATTER, "glass_r": EDGES,
    "hush_passive": DEAD_SIGNAL, "hush_q": FEEDBACK, "hush_w": DEAD_AIR, "hush_e": SIGNAL_JUMP, "hush_r": DROPOUT,
}
