"""Utility spells."""

GLASS = "#1a2536"


def arrows(d, color="ACC", width=8):
    return edge(d, INK, width + 7) + edge(d, color, width)


BARRIER = (
    '<path d="M16 100Q16 22 64 22Q112 22 112 100Z" fill="#dce9ff" opacity="0.3"/>'
    + arrows("M16 98Q16 22 64 22Q112 22 112 98", LIGHT, 7)
    + "".join(disc(x, 66, 10, c) + plate(f"M{x - 16} 102Q{x - 16} 80 {x} 80Q{x + 16} 80 {x + 16} 102Z", c)
              for x, c in ((40, STEEL), (88, STEEL), (64, WHITE)))
    + arrows("M16 104H112", "#7fc4ff", 6))

MEDKIT = (
    '<path d="M46 40V24H82V40" fill="none" stroke="#080e17" stroke-width="17" stroke-linejoin="round"/>'
    '<path d="M46 40V24H82V40" fill="none" stroke="#9eafbc" stroke-width="9" stroke-linejoin="round"/>'
    + plate("M16 38H112V106H16Z", "ACC") + paint("M21 43H107V52H21Z", WHITE)
    + plate("M28 38H38V106H28ZM90 38H100V106H90Z", DARK, 3)
    + cross(64, 75, 25))

JAMMER = (
    arrows("M36 22Q20 44 36 66M92 22Q108 44 92 66", "ACC", 7)
    + plate("M56 54H72L88 110H40Z", STEEL) + paint("M59 58H64L58 106H46Z", LIGHT)
    + disc(64, 44, 17, "ACC") + dot(58, 38, 5, WHITE)
    + edge("M30 100L98 88", INK, 17) + edge("M30 100L98 88", "#ff5a48", 9))

JUMP = (
    '<g opacity="0.45">' + plate("M14 84L34 104L52 86L32 66Z", "ACC", 3) + '</g><g opacity="0.7">'
    + plate("M30 68L50 88L70 68L50 48Z", "ACC", 3) + "</g>"
    + plate("M52 16H112V76L94 58L66 86L42 62L70 34Z", "ACC")
    + paint("M62 21H106L102 26H72ZM50 62L74 38L78 42L54 66Z", WHITE))

TRANSIT = (
    plate("M14 112V42Q14 14 38 14Q62 14 62 42V112Z", STEEL) + plate("M24 112V44Q24 26 38 26Q52 26 52 44V112Z", "ACC", 3)
    + plate("M66 112V62Q66 40 88 40Q112 40 112 62V112Z", STEEL) + plate("M76 112V64Q76 52 88 52Q102 52 102 64V112Z", "ACC", 3)
    + arrows("M32 84H88M74 70L90 84L74 98", WHITE, 8))

REVIVE = (
    plate("M54 58Q30 50 16 24Q12 62 34 80Q24 80 20 76Q30 102 58 98Z", WHITE) + plate("M74 58Q98 50 112 24Q116 62 94 80Q104 80 108 76Q98 102 70 98Z", WHITE)
    + plate("M64 12L92 46H76V108H52V46H36Z", "ACC") + paint("M64 20L58 42V104H56V42H45Z", WHITE)
    + arrows("M34 112H94", "ACC", 5))

CLAW = (
    plate("M54 12H74V34H54Z", DARK) + edge("M58 18H70M58 26H70", STEEL, 3)
    + plate("M40 34H88L96 46L80 56H48L32 46Z", STEEL)
    + plate("M34 44L48 54L36 74L48 96L44 112L18 78Z", STEEL) + plate("M94 44L80 54L92 74L80 96L84 112L110 78Z", STEEL)
    + edge("M38 53L26 78L40 101", LIGHT, 4)
    + plate("M64 60L82 70V90L64 102L46 90V70Z", "ACC") + paint("M64 65L77 72L64 80L51 72Z", WHITE))

SPRINT = (
    edge("M14 34H40M12 50H34M14 66H28", "ACC", 6)
    + plate("M44 16H84V48L108 62Q116 68 114 82H40Z", "ACC") + paint("M49 21H61V77H45Z", WHITE)
    + plate("M36 78H116V92H36Z", STEEL)
    + plate("M42 90H62L56 116L50 104L44 112ZM84 90H106L100 116L94 104L86 112Z", COPPER, 3)
    + paint("M48 93H57L53 103ZM90 93H100L96 103Z", WHITE))

PURGE = (
    arrows("M24 56A42 42 0 0 1 96 36M104 72A42 42 0 0 1 32 92", "ACC", 10)
    + plate("M88 16L112 44L78 46ZM40 112L16 84L50 82Z", "ACC", 4)
    + plate("M42 42H86V86H42Z", STEEL) + paint("M46 46H82V53H46Z", LIGHT)
    + edge("M52 68L61 77L77 58", INK, 13) + edge("M52 68L61 77L77 58", WHITE, 7))

THERMITE = (
    plate("M64 12Q68 32 90 46Q106 62 98 84Q90 112 62 112Q30 110 28 80Q28 62 42 50Q44 62 52 64Q50 32 64 12Z", "ACC")
    + paint("M62 58Q68 70 80 78Q86 100 64 104Q42 102 44 82Q52 84 56 78Q60 70 62 58Z", WHITE)
    + disc(64, 86, 13, DARK, 3) + edge("M64 76V96M54 86H74", "#ff5a48", 4))

V3 = {
    "spell_barrier_pulse": BARRIER, "spell_field_medkit": MEDKIT, "spell_jammer": JAMMER, "spell_jump_drive": JUMP,
    "spell_relay_transit": TRANSIT, "spell_revive": REVIVE, "spell_salvage_claw": CLAW, "spell_sprint_jets": SPRINT,
    "spell_system_purge": PURGE, "spell_thermite_tag": THERMITE,
}
