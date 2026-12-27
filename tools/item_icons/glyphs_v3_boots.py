"""The upgraded boots: one boot shape, one bold mark each."""

FLAME = "#ffd27a"
AMBER = "#f08a2e"
ICE = "#58b8ff"

BOOT = "M38 14H78V48L102 60Q114 67 114 84H36Q32 66 38 14Z"
SOLE = "M30 82H116V96H30Z"


def boot(color, trim=STEEL):
    """A side-on boot, toe to the right."""
    return (plate(BOOT, color) + paint("M43 19H52Q46 48 47 79H41Q38 54 43 19Z", WHITE)
            + edge("M80 52L70 62", INK, 4) + plate(SOLE, trim) + edge("M36 87H108", LIGHT, 3))


def jet(x, y, s=1, color="ACC", core=WHITE):
    return (f'<g transform="translate({x} {y}) scale({s})">' + plate("M-11 0H11L7 10L0 24L-7 10Z", color, 3)
            + paint("M-5 2H5L0 14Z", core) + "</g>")


def tilt(body, deg=-10, dx=0, dy=0, s=0.94):
    return turn(body, deg, dx, dy, s)


# Side jets push the boot along the ground.
STRAFE = (
    edge("M6 24H22M4 74H18", "ACC", 6)
    + plate("M34 34L6 40L16 48L4 56L34 60Z", AMBER, 3) + paint("M34 41L18 47L34 54Z", FLAME)
    + boot("ACC") + plate("M30 28H62V66H30Z", DARK) + plate("M38 36H54V58H38Z", STEEL, 3)
    + jet(50, 97, 0.8, AMBER, FLAME) + jet(94, 97, 0.8, AMBER, FLAME)
)

# A steering arrow up the shaft.
VECTOR = (
    jet(48, 95) + jet(96, 95) + boot("ACC")
    + edge("M58 74V36M44 48L58 30L72 48", INK, 15) + edge("M58 74V36M44 48L58 30L72 48", WHITE, 8)
    + dot(98, 72, 5, INK)
)

# Thick rubber rings, and the storm glances off.
INSULATED = (
    boot(STEEL, DARK)
    + "".join(plate(f"M30 {y}Q30 {y - 7} 37 {y - 7}H79Q86 {y - 7} 86 {y}T79 {y + 7}H37Q30 {y + 7} 30 {y}Z", AMBER, 3.5) for y in (24, 42, 60))
    + edge("M38 21H60M38 39H60M38 57H60", FLAME, 3)
    + plate("M108 8L90 32H102L94 52L120 26H107L118 8Z", ICE, 3)
    + jet(50, 96, 0.8, ICE) + jet(94, 96, 0.8, ICE)
)

# Too much charge for one pair of boots.
OVERCHARGE = (
    jet(46, 94, 1.25) + jet(72, 94, 1.25) + jet(98, 94, 1.25)
    + boot("ACC", DARK)
    + plate("M64 20L42 50H56L48 74L76 42H62L70 20Z", WHITE)
    + edge("M90 20L100 14M92 36L106 32", "ACC", 5)
)

# Plate over plate, toe cap to knee.
ARMORED = (
    jet(50, 98, 0.9, AMBER, FLAME) + jet(96, 98, 0.9, AMBER, FLAME)
    + boot(DARK)
    + plate("M28 8H88L84 34H34Z", "ACC") + paint("M34 13H52L48 29H38Z", WHITE)
    + plate("M34 38H84V56L78 62H36Z", STEEL) + paint("M39 42H54V58H40Z", LIGHT)
    + plate("M74 66L96 54Q118 64 118 86H72Z", "ACC") + paint("M80 68L95 60Q106 65 109 74Q94 68 79 78Z", WHITE)
    + plate("M26 82H120V98H26Z", STEEL) + dot(40, 90, 4, INK) + dot(64, 90, 4, INK) + dot(88, 90, 4, INK) + dot(108, 90, 4, INK)
)

# The casing drops off and the boot is gone.
SABOT = (
    turn(plate("M22 10H40V90H22Q10 50 22 10Z", AMBER) + paint("M24 16H30V84H25Q18 50 24 16Z", FLAME), -16, -8, 6, 0.92)
    + turn(plate("M92 14H106Q118 30 112 52H92Z", AMBER) + paint("M96 18H102Q108 28 107 34H96Z", FLAME), 22, 4, -6, 0.95)
    + '<g transform="translate(6 10) scale(.92)">' + jet(50, 95, 1.1) + jet(94, 95, 1.1) + boot("ACC") + "</g>"
)

# Long blue wake behind a boot that never lands.
DRIFT = (
    plate("M44 40Q22 34 4 44Q20 48 22 56Q10 58 2 70Q20 68 28 76Q16 82 12 96Q32 84 50 88Z", ICE, 4)
    + paint("M46 50Q32 44 20 47Q32 54 32 62Q24 64 18 68Q32 68 38 78Q34 82 32 86Q42 80 50 82Z", WHITE)
    + tilt(boot(STEEL, DARK) + plate("M34 20H82V34H34Z", ICE, 3) + edge("M60 44V70", INK, 4), -14, 10, 0, 0.88)
    + edge("M52 116H112", ICE, 5)
)

# Nothing left but the frame and a wing.
ULTRALIGHT = (
    jet(52, 95, 0.9, AMBER, FLAME) + jet(96, 95, 0.9, AMBER, FLAME)
    + boot(STEEL)
    + dot(66, 28, 7, INK) + dot(66, 48, 7, INK) + dot(84, 70, 7, INK) + dot(64, 70, 7, INK)
    + plate("M58 62Q26 66 4 24Q22 32 30 30Q16 20 14 6Q34 22 46 24Q56 36 58 62Z", WHITE)
    + edge("M18 33Q32 50 50 54M28 24Q38 38 52 44", STEEL, 4)
)

def fit(body):
    """Clear of the frame on every side."""
    return turn(body, 0, 0, 1, 0.88)


V3 = {k: fit(v) for k, v in {
    "fleet_greaves": STRAFE, "focus_greaves": VECTOR, "insulated_greaves": INSULATED, "overcharge_greaves": OVERCHARGE,
    "plated_greaves": ARMORED, "sabot_greaves": SABOT, "roaming_greaves": DRIFT, "ultralight_thrusters": ULTRALIGHT,
}.items()}
