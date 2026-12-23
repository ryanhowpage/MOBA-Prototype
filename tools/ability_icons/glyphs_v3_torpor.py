"""Torpor, the Winter Moth."""
CREAM = "#efe8d6"
SAND = "#c9bfa6"
SLATE = "#3e4a52"
MINT = "#bff5e2"
SILK = "#f6f1e4"


def flip(body):
    return body + f'<g transform="translate(128 0) scale(-1 1)">{body}</g>'


def spot(x, y, rx, ry, tilt=0):
    """The eye on her wing: dark ring, mint iris, dark pupil."""
    return (f'<g transform="rotate({tilt} {x} {y})">'
            f'<ellipse cx="{x}" cy="{y}" rx="{rx}" ry="{ry}" fill="{SLATE}" stroke="{INK}" stroke-width="3"/>'
            f'<ellipse cx="{x}" cy="{y}" rx="{rx * .64:.1f}" ry="{ry * .64:.1f}" fill="{MINT}"/>'
            f'<ellipse cx="{x}" cy="{y}" rx="{rx * .28:.1f}" ry="{ry * .28:.1f}" fill="{INK}"/></g>')


def glint(d, color=MINT):
    return f'<g filter="url(#g1)">{paint(d, color)}</g>'


def mote(x, y, r):
    """One grain of dust: a small four-pointed spark."""
    k = r * 0.3
    return plate(f"M{x} {y - r}L{x + k} {y - k}L{x + r} {y}L{x + k} {y + k}L{x} {y + r}L{x - k} {y + k}L{x - r} {y}L{x - k} {y - k}Z", MINT, 2.5)


# One wing held up, scalloped at the edge, shedding its dust.
DUST = (
    plate("M24 88Q24 44 52 24Q76 10 112 16Q104 26 108 34Q97 38 99 48Q88 50 88 61Q76 60 73 71Q62 68 56 78Q42 76 24 88Z", CREAM)
    + paint("M110 17Q103 26 106 33Q96 38 97 47Q87 49 87 59Q76 59 72 69L64 62Q76 48 84 38Q94 26 110 17Z", "ACC")
    + edge("M27 84Q44 52 100 20M31 80Q46 66 82 52M30 76Q38 46 66 22", SLATE, 3.5)
    + spot(58, 42, 11, 11)
    + mote(38, 104, 11) + mote(66, 94, 10) + mote(62, 116, 7) + mote(90, 78, 8) + mote(88, 102, 6)
)

# Both wings thrown open, and the gust they push out.
BEAT = flip(
    plate("M61 62Q44 66 30 76Q28 92 40 98Q56 96 61 80Z", SAND)
    + plate("M61 54Q46 16 6 12Q6 24 11 32Q8 44 16 52Q18 64 30 67Q46 74 61 68Z", CREAM)
    + paint("M8 14Q8 24 13 32Q10 44 18 51Q20 62 31 65L36 55Q28 50 26 42Q20 36 21 27Q20 20 21 16Z", "ACC")
    + edge("M59 58Q46 34 22 18M58 62Q44 58 28 54", SLATE, 3.5)
    + spot(41, 45, 9, 9)
    + edge("M52 120L58 98M26 118L36 104", INK, 13) + edge("M52 120L58 98M26 118L36 104", MINT, 6)
) + plate("M58 50Q64 42 70 50V82L64 92L58 82Z", SLATE) + edge("M61 66H67M61 76H67", CREAM, 4)

# Wrapped tight, hanging from its thread.
COCOON = turn(
    edge("M64 4V24", INK, 9) + edge("M64 4V24", SILK, 4)
    + plate("M64 16Q100 32 100 70Q98 104 64 120Q30 104 28 70Q28 32 64 16Z", SILK)
    + paint("M66 20Q97 34 96 70Q94 100 66 115Q84 94 84 68Q84 40 66 20Z", SAND)
    + glint("M58 48Q70 66 60 92Q50 70 58 48Z", MINT) + edge("M58 48Q70 66 60 92Q50 70 58 48Z", INK, 3)
    + "".join(edge(d, INK, 9) + edge(d, "ACC", 4.5) for d in ("M36 42Q66 58 92 40", "M29 66Q46 78 54 77M66 77Q86 75 99 60", "M34 90Q62 106 94 82"))
    + edge("M42 36Q50 26 58 24", "#ffffff", 4), 0, 0, 2, 0.9)

# The moth from above, crossing.
DRIFT = (
    edge("M8 120L30 98M30 122L44 108M6 98L20 84", INK, 12) + edge("M8 120L30 98M30 122L44 108M6 98L20 84", MINT, 5.5)
    + turn(
        flip(
            edge("M60 30Q52 12 38 10M50 20L42 22", INK, 8) + edge("M60 30Q52 12 38 10M50 20L42 22", SILK, 3.5)
            + plate("M58 68Q30 72 22 96Q30 112 44 106Q58 96 62 78Z", SAND)
            + plate("M60 42Q34 18 2 30Q2 56 22 68Q42 76 60 70Z", CREAM)
            + paint("M5 32Q6 54 23 65Q32 69 42 70L44 62Q30 60 23 52Q15 43 15 31Z", "ACC") + edge("M15 31Q15 43 23 52Q30 60 44 62", INK, 3)
            + spot(36, 46, 9, 8)
        )
        + plate("M55 48Q64 40 73 48L70 98L64 110L58 98Z", SLATE) + edge("M60 66H68M60 78H68M61 90H67", CREAM, 4)
        + plate("M50 46Q50 28 64 26Q78 28 78 46Q64 58 50 46Z", SILK), 45, 3, -3, 0.78)
)


def _flake():
    """A snowflake cut from one plate, the eye asleep in the middle."""
    arm = "M64 62V9M64 23L53 12M64 23L75 12"
    spin = lambda w, c: "".join(f'<g transform="rotate({a} 64 64)">{edge(arm, c, w)}</g>' for a in range(0, 360, 60))
    lid = edge("M36 58Q64 86 92 58M44 70L37 79M57 77L54 88M71 77L74 88M84 70L91 79", INK, 7)
    return spin(17, INK) + spin(9, MINT) + plate("M64 24L98 44V84L64 104L30 84V44Z", SILK) + paint("M64 28L94 46V56Q64 82 34 56V46Z", SAND) + lid


WINTER = _flake()

V3 = {"torpor_passive": DUST, "torpor_q": BEAT, "torpor_w": COCOON, "torpor_e": DRIFT, "torpor_r": WINTER}
