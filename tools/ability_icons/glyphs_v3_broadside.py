"""Broadside: brass shells, ship's guns and a navy officer's coat."""

import math

BRASS = "#e0a13a"
GOLD = "#ffd277"
UMBER = "#8a5a1e"
NAVY = "#2c4a86"
MIDNIGHT = "#182a52"
FIRE = "#ff7a2e"
CREAM = "#fff0c4"
SMOKE = "#d8cdb4"


def at(body, x, y, deg=0, s=1, sy=None):
    """Place a shape that was drawn around 0,0."""
    return f'<g transform="translate({x} {y}) rotate({deg}) scale({s} {s if sy is None else sy})">{body}</g>'


def shell(x, y, h=52, tip=BRASS, case=UMBER, w=9):
    """A stubby round standing on x,y."""
    return (plate(f"M{x - w} {y}V{y - h * 0.55}Q{x - w} {y - h * 0.86} {x} {y - h}Q{x + w} {y - h * 0.86} {x + w} {y - h * 0.55}V{y}Z", tip, 4)
            + paint(f"M{x - w + 2} {y - 2}V{y - h * 0.5}H{x + w - 2}V{y - 2}Z", case)
            + paint(f"M{x - w + 3} {y - 4}V{y - h * 0.55}Q{x - w + 3} {y - h * 0.8} {x - 1} {y - h * 0.9}V{y - 4}Z", GOLD))


def blast(x, y, r, points=9, squash=1.0, deg=0):
    """A powder blast seen from the side: a ragged star with a pale heart."""
    def star(big, small):
        out = []
        for i in range(points * 2):
            a = math.pi * i / points
            k = big if i % 2 == 0 else small
            out.append(f"{math.sin(a) * k:.1f} {-math.cos(a) * k:.1f}")
        return "M" + "L".join(out) + "Z"
    return at(plate(star(r, r * 0.6), FIRE, 4.5) + paint(star(r * 0.72, r * 0.44), BRASS) + paint(star(r * 0.42, r * 0.28), CREAM), x, y, deg, 1, squash)


def gun(x, y, s=1, flip=1):
    """A ship's gun on its truck, muzzle to the right."""
    return (f'<g transform="translate({x} {y}) scale({s * flip} {s})">'
            + plate("M-6 8H26L30 24H-10Z", NAVY) + disc(0, 25, 8, DARK) + disc(21, 25, 8, DARK) + dot(0, 25, 3, GOLD) + dot(21, 25, 3, GOLD)
            + plate("M-8 -11Q-14 0 -8 11L38 8V-8Z", BRASS) + paint("M-6 -7L36 -5V-1L-9 -1Z", GOLD)
            + plate("M36 -11H45V11H36Z", BRASS) + plate("M8 -12H14V12H8Z", UMBER, 3) + "</g>")


# Five shells in a row. The last one has already lit.
RACK = (
    "".join(shell(x, 88, 54) for x in (22, 41, 60, 79))
    + blast(101, 44, 27, 9) + shell(101, 88, 56, CREAM, FIRE, 10)
    + plate("M8 76H120L114 100H14Z", NAVY) + paint("M15 81H113L112 85H16Z", GOLD)
    + "".join(dot(x, 92, 3, GOLD) for x in (30, 50, 70))
)

# Two guns back to back, and nothing aimed forward.
VOLLEY = (
    gun(75, 42, 0.8, 1) + gun(53, 42, 0.8, -1)
    + blast(17, 42, 19, 9) + blast(111, 42, 19, 9)
    + plate("M10 92L30 78V86H98V78L118 92L98 106V98H30V106Z", "ACC") + paint("M20 90L27 85V89H101V85L108 90Z", CREAM)
)

# A whole rack slammed home.
RELOAD = (
    edge("M70 19A46 46 0 1 1 26 41", INK, 19) + edge("M70 19A46 46 0 1 1 26 41", "ACC", 10)
    + plate("M74 3L46 19L74 36Z", "ACC") + edge("M29 88A44 44 0 0 0 54 107", CREAM, 4)
    + "".join(shell(x, 80, 38, w=6.5) for x in (39, 52, 65, 78, 91))
    + plate("M29 72H101V92H29Z", NAVY) + paint("M34 76H96V80H34Z", GOLD) + plate("M57 80H73V96H57Z", BRASS, 3) + dot(65, 88, 3, INK)
)

# Her hat, already gone to one side.
SIDESTEP = (
    edge("M12 92H50M22 106H64", INK, 13) + edge("M12 92H50M22 106H64", SMOKE, 6)
    + plate("M12 66Q18 36 44 34Q52 12 72 34Q96 38 104 66Q56 50 12 66Z", MIDNIGHT) + paint("M22 58Q28 42 46 40Q52 24 60 28Q52 46 22 58Z", NAVY)
    + edge("M14 64Q56 47 102 64", GOLD, 5) + disc(58, 44, 9, FIRE, 3) + dot(58, 44, 4, CREAM)
    + plate("M58 78H90V64L122 87L90 110V96H58Z", "ACC") + paint("M63 82H95V75L108 86H63Z", CREAM)
)

# Row after row, each one farther off.
BARRAGE = (
    plate("M6 118L38 10H90L122 118Z", MIDNIGHT) + edge("M27 60L101 60M18 90H110", GOLD, 3)
    + blast(46, 22, 11, 7) + blast(64, 20, 12, 7) + blast(82, 22, 11, 7)
    + blast(38, 52, 17, 8, 1, 12) + blast(64, 50, 18, 8) + blast(90, 52, 17, 8, 1, -12)
    + blast(27, 92, 23, 9, 1, 8) + blast(64, 91, 25, 9) + blast(101, 92, 23, 9, 1, -8)
)

BARRAGE = turn(BARRAGE, 0, 0, -1, 0.93)

V3 = {
    "broadside_passive": RACK, "broadside_q": VOLLEY, "broadside_w": RELOAD, "broadside_e": SIDESTEP, "broadside_r": BARRAGE,
}
