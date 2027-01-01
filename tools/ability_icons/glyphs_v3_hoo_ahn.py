"""Hoo-Ahn: a siege gun in white enamel plates, brass shells and a lighthouse
lamp. The _c icons are Cannon form's."""

import math

HULL = "#ece7da"
SHADE = "#a9a596"
IRON = "#3c434f"
SOOT = "#20252e"
BRASS = "#d9992f"
GOLD = "#ffd277"
UMBER = "#7a4d16"
FIRE = "#ff8a2a"
CREAM = "#fff3cf"
SMOKE = "#cfc9bd"
CLAY = "#8d5540"


def at(body, x, y, deg=0, s=1, sy=None):
    """Place a shape that was drawn around 0,0."""
    return f'<g transform="translate({x} {y}) rotate({deg}) scale({s} {s if sy is None else sy})">{body}</g>'


def shell(x, y, h, w):
    """A long siege shell standing on x,y."""
    return (plate(f"M{x - w} {y}V{y - h * 0.52}Q{x - w * 0.9} {y - h * 0.84} {x} {y - h}Q{x + w * 0.9} {y - h * 0.84} {x + w} {y - h * 0.52}V{y}Z", BRASS, 4)
            + paint(f"M{x - w + 3} {y - 3}V{y - h * 0.52}Q{x - w + 3} {y - h * 0.78} {x - 1} {y - h * 0.9}V{y - 3}Z", GOLD)
            + plate(f"M{x - w - 2} {y - h * 0.24}H{x + w + 2}V{y - h * 0.13}H{x - w - 2}Z", UMBER, 3))


def star(r, points=9, inner=0.58):
    out = []
    for i in range(points * 2):
        a = math.pi * i / points
        k = r if i % 2 == 0 else r * inner
        out.append(f"{math.sin(a) * k:.1f} {-math.cos(a) * k:.1f}")
    return "M" + "L".join(out) + "Z"


def blast(x, y, r, points=9, squash=1.0, deg=0):
    return at(plate(star(r, points), FIRE, 4) + paint(star(r * 0.72, points), GOLD) + paint(star(r * 0.42, points, 0.66), CREAM), x, y, deg, 1, squash)


def barrel(length, r=11):
    """A gun barrel along +x from 0,0, muzzle at `length`."""
    return (plate(f"M0 {-r}L{length} {-r * 0.72}V{r * 0.72}L0 {r}Z", IRON, 4) + paint(f"M3 {-r + 3}L{length - 2} {-r * 0.72 + 3}V{-r * 0.2}L3 {-r * 0.25}Z", "#6d7787")
            + plate(f"M{length - 13} {-r * 1.05}H{length + 3}V{r * 1.05}H{length - 13}Z", BRASS, 4) + paint(f"M{length - 10} {-r * 0.8}H{length}V{-r * 0.2}H{length - 10}Z", GOLD))


def chevron(x, y, s=1, color="ACC"):
    return at(plate("M-20 -14L0 2L20 -14V-1L0 16L-20 -1Z", color, 4), x, y, 0, s)


def body(s=1):
    """Its folded hull from the side, nose to the right, round 0,0."""
    return (f'<g transform="scale({s})">' + plate("M20 -9H46V6H20Z", IRON) + plate("M42 -12H50V9H42Z", BRASS)
            + plate("M-34 12L-29 -20L6 -29L27 -16L24 14L8 21H-26Z", HULL) + paint("M8 21L24 14L27 -16L16 -22L12 -2L4 21Z", SHADE)
            + edge("M-9 -25L-13 20", INK, 2.5) + edge("M-27 2L12 0", BRASS, 5)
            + disc(20, -3, 8, BRASS, 3) + dot(20, -3, 4.5, CREAM) + "</g>")


def figure(x, y, s, color):
    """Somebody standing in the way."""
    return at(plate("M-13 34L-15 2Q-15 -11 0 -11Q15 -11 15 2L13 34Z", color, 4) + disc(0, -22, 10, color, 4), x, y, 0, s)


# A shell between the two plates that guard it.
SHIELD_AND_SHELL = (
    shell(64, 104, 88, 17)
    + plate("M12 30L43 16L50 40L46 88L50 104L30 112Q12 92 12 62Z", HULL) + paint("M18 34L38 25L42 42L39 84L30 90Q19 76 18 58Z", CREAM)
    + plate("M116 30L85 16L78 40L82 88L78 104L98 112Q116 92 116 62Z", SHADE) + paint("M110 36L90 26L86 42L88 70Q102 66 110 52Z", HULL)
    + edge("M17 66L43 62M111 66L85 62", BRASS, 6) + dot(26, 96, 3, INK) + dot(102, 96, 3, INK)
)

# One bark, a wide spread, and the mark it leaves.
SCATTERSHOT = (
    paint("M34 88L74 8Q112 24 122 66Z", UMBER)
    + edge("M42 80L78 18M48 82L100 36M50 87L116 66", GOLD, 5) + edge("M42 80L78 18M48 82L100 36M50 87L116 66", CREAM, 2)
    + "".join(disc(x, y, r, STEEL, 3.5) for x, y, r in ((80, 16, 7), (104, 34, 8), (117, 66, 7), (86, 44, 6), (98, 62, 6), (68, 44, 5)))
    + at(barrel(40, 15), 8, 114, -45) + blast(48, 80, 21, 8)
    + chevron(30, 26, 0.85) + chevron(30, 44, 0.85)
)

# The barrel from the front, and the whole gun turning over round it.
UNFOLD = (
    edge("M27 47A44 44 0 0 1 95 33", INK, 21) + edge("M101 81A44 44 0 0 1 33 95", INK, 21)
    + edge("M27 47A44 44 0 0 1 95 33", "ACC", 12) + edge("M101 81A44 44 0 0 1 33 95", HULL, 12)
    + plate("M84 13L116 40L78 53Z", "ACC") + plate("M44 115L12 88L50 75Z", HULL)
    + disc(64, 64, 25, IRON, 5) + disc(64, 64, 18, BRASS, 4) + dot(64, 64, 11, SOOT) + edge("M52 52A17 17 0 0 1 72 49", CREAM, 3.5)
)

# It does not stop, and it does not stop firing.
KEEP_WALKING = (
    edge("M8 34H36M4 54H28M10 74H32", INK, 11) + edge("M8 34H36M4 54H28M10 74H32", "ACC", 5)
    + edge("M52 70L36 88L42 108M90 68L104 84L96 108M66 74L76 90L64 108", INK, 17)
    + edge("M52 70L36 88L42 108M90 68L104 84L96 108M66 74L76 90L64 108", STEEL, 8)
    + plate("M32 104H52V114H32Z", IRON, 3) + plate("M86 104H108V114H86Z", IRON, 3) + plate("M56 104H76V114H56Z", IRON, 3)
    + at(body(1.06), 66, 54) + blast(119, 52, 13, 7)
)

# Three rings of deck, broken from the inside out.
GROUNDBREAKER = (
    "".join(at(edge(f"M{-r} 0A{r} {r} 0 1 1 {r} 0A{r} {r} 0 1 1 {-r} 0Z", INK, 15) + edge(f"M{-r} 0A{r} {r} 0 1 1 {r} 0A{r} {r} 0 1 1 {-r} 0Z", c, 7), 64, 88, 0, 1, 0.46)
            for r, c in ((54, UMBER), (38, BRASS), (21, GOLD)))
    + "".join(at(plate("M-9 8L-4 -14L8 -8L10 8Z", CLAY, 3.5) + paint("M-3 -10L5 -6L2 4L-5 5Z", FIRE), x, y, d, s) for x, y, d, s in ((16, 78, -24, 1), (112, 78, 22, 1), (28, 106, -10, 1.05), (100, 106, 12, 1.05), (64, 114, 0, 0.9)))
    + blast(64, 84, 25, 9, 0.62) + plate("M34 58L22 74H40L48 62Z", IRON) + plate("M94 58L106 74H88L80 62Z", IRON)
    + plate("M28 34L40 12H88L100 34L92 64H36Z", HULL) + paint("M34 35L43 17H64V60H40Z", CREAM) + edge("M64 14V62", INK, 3) + edge("M33 46H95", BRASS, 6)
    + disc(64, 36, 13, BRASS) + dot(64, 36, 8, CREAM)
)

# One shot, straight through everybody.
LAST_CALL = (
    figure(44, 70, 1.12, CLAY) + figure(84, 70, 1.12, "#b56a48")
    + edge("M4 68H104", INK, 17) + edge("M4 68H100", "ACC", 10) + edge("M4 68H96", CREAM, 4)
    + blast(44, 68, 15, 8) + blast(84, 68, 15, 8)
    + at(shell(0, 0, 40, 10), 84, 68, 90) + edge("M30 44L22 34M58 44L64 32M72 94L66 104M98 92L104 102", GOLD, 4)
)

# The barrel climbs its own scale.
SIGHTS_UP = (
    edge("M22 14A92 92 0 0 1 114 106", INK, 19) + edge("M22 14A92 92 0 0 1 114 106", BRASS, 11)
    + "".join(at(edge("M0 -84V-98", INK, 4), 22, 106, d) for d in (6, 20, 34, 48, 62, 76))
    + at(barrel(66, 13), 28, 98, -42) + at(edge("M74 0H92", "#ffffff", 4) + disc(83, 0, 8, FIRE, 3) + dot(83, 0, 4, CREAM), 28, 98, -42)
    + disc(28, 98, 20, HULL, 5) + disc(28, 98, 9, BRASS, 3)
    + plate("M62 120L104 120V108L84 98L62 108Z", IRON, 4) + plate("M83 74L98 92H89V104H77V92H68Z", "ACC", 4)
)

# Four feet in the deck and the lamp on.
NO_RETREAT = (
    paint("M62 40L126 8V84Z", UMBER) + paint("M62 40L126 26V68Z", BRASS) + paint("M62 40L126 38V56Z", CREAM)
    + edge("M42 64L16 82L20 110M66 64L94 82L90 110M50 68L40 88L46 112", INK, 18) + edge("M42 64L16 82L20 110M66 64L94 82L90 110M50 68L40 88L46 112", STEEL, 9)
    + plate("M2 118L8 102L17 108L22 98L32 107L42 100L52 108L62 104L74 110L84 98L94 108L104 101L112 118Z", CLAY, 4) + edge("M20 112L14 119M46 112V120M90 112L98 119", INK, 3)
    + plate("M20 62L26 26L52 14L78 28V60L62 72H32Z", HULL) + paint("M26 58L31 30L51 21L50 67H34Z", CREAM) + edge("M24 50L76 48", BRASS, 6)
    + disc(66, 40, 16, BRASS) + dot(66, 40, 10.5, CREAM) + dot(66, 40, 5, "#ffffff")
)

V3 = {
    "hoo_ahn_passive": SHIELD_AND_SHELL, "hoo_ahn_q": SCATTERSHOT, "hoo_ahn_w": UNFOLD, "hoo_ahn_e": KEEP_WALKING, "hoo_ahn_r": GROUNDBREAKER,
    "hoo_ahn_cq": LAST_CALL, "hoo_ahn_ce": SIGHTS_UP, "hoo_ahn_cr": NO_RETREAT,
}
