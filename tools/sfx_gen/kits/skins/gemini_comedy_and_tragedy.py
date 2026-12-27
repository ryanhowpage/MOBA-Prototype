"""Comedy And Tragedy, Gemini's Deep Space skin: a plucked stage harpsichord,
bright for the laughing mask and minor for the weeping one, a stage sword, a
curled brass horn, and applause when the two of them part."""
from build import sound
from kits._pilots import slice_
from kits.skins._duo import chord, key
from studio import *

NAME = "skins/gemini_comedy_and_tragedy_"
C, D, EF, E, F, G, AF, A, B = 523.25, 587.33, 622.25, 659.26, 698.46, 783.99, 830.61, 880.0, 987.77
BRIGHT = (C, E, G)
MINOR = (C, EF, G)


def horn(r, f, d=0.26):
    """The curled horn: one rude, round note."""
    t = tt(d)
    lip = f * (1 - 0.06 * np.exp(-t / 0.02))
    x = sum(tone(lip * k) / k ** 0.8 for k in range(1, 9)) * 0.35
    open_ = sweep_filter(x, line(d, (0, 500), (0.05, 2400), (d, 900)), 1.0)
    return ease_out(open_ * line(d, (0, 0), (0.015, 1), (d * 0.6, 0.8), (d, 0)))


def applause(r, d, amp):
    """A full small house, close enough to hear hands."""
    hand = lambda q: smack(q, 0.03, q.uniform(600, 1100), q.uniform(2600, 4800), q.uniform(0.004, 0.008)) * q.uniform(0.4, 1.0)
    return mix(scatter(r, d, 130, hand, amp), lp(pink(r, d), 1800) * line(d, *amp) * 0.35)


def curtain(r, d=0.4):
    """Velvet on brass rings."""
    rings = scatter(r, d, 40, lambda q: strike(q, "bell", q.uniform(1700, 2600), 0.05, 0.5, 0.1) * 0.25)
    return mix(cloth(r, d, 1.2), whoosh(r, d, 180, 620, 0.5) * 0.6, rings)


@sound(NAME + "attack", "attack", 3)
def attack(r):
    # Sword and horn share it: a blade through the air and one plucked fifth.
    f = (C, D, G)[int(r.integers(0, 3))]
    return cut(room(r, mix(slice_(r, 0.12, 1100, 4800, f * 2) * 0.8, thud(0.16, 170, 75, 0.04) * 0.6, at(chord(r, (f, f * 1.5), 0.34), 0.015) * 0.75), "tight"), 0.42, 0.12)


@sound(NAME + "hit", "hit", 2)
def hit(r):
    # The stage sword bends: a flat slap and a wobble.
    return cut(room(r, mix(smack(r, 0.05, 420, 5200, 0.01), thud(0.18, 180, 78, 0.045) * 0.5, strike(r, "plate", 700, 0.18, 0.7, 0.3) * 0.7), "tight"), 0.32, 0.1)


@sound(NAME + "q")
def splitter(r):
    # A flourish that starts laughing and ends in tears, over the thrust and the horn.
    run = mix(*[at(key(r, f, 0.4), 0.032 * i) for i, f in enumerate((C, E, G, C * 2, EF * 2))])
    return cut(room(r, mix(slice_(r, 0.2, 900, 5200, C * 3), whoosh(r, 0.32, 240, 1400, 0.35) * 0.8, horn(r, 196.0, 0.22) * 0.6, thud(0.25, 150, 60, 0.06) * 0.7, run * 0.6), "deck"), 0.75, 0.25)


@sound(NAME + "q_impact", "hit", 2)
def splitter_impact(r):
    return cut(room(r, mix(smack(r, 0.08, 400, 6800, 0.013), thud(0.3, 150, 52, 0.08), at(chord(r, [f * r.choice((1, 1)) for f in MINOR], 0.4, 0.006), 0.012) * 0.6), "deck"), 0.5, 0.15)


@sound(NAME + "w")
def rendezvous(r):
    # The two bow to each other: a bright chord answered by its minor, and the curtain drawn round them.
    return cut(room(r, mix(curtain(r, 0.42), chord(r, BRIGHT, 0.6, 0.02), at(chord(r, MINOR, 0.7, 0.02), 0.2) * 0.9, thud(0.2, 140, 62, 0.05) * 0.5), "deck"), 0.95, 0.3)


@sound(NAME + "e")
def crossover(r):
    # One hand runs up as the other comes down, they cross, and the masks have changed places.
    up = mix(*[at(key(r, f, 0.35), 0.045 * i) for i, f in enumerate((G / 2, C, E, G, C * 2))])
    down = mix(*[at(key(r, f, 0.35), 0.045 * i) for i, f in enumerate((C * 2, AF, G, EF, C))])
    return cut(room(r, mix(up * 0.55, at(down, 0.022) * 0.5, whoosh(r, 0.32, 400, 1700, 0.5) * 0.7, cloth(r, 0.25, 0.8) * 0.5, at(chord(r, (C / 2, G / 2, C), 0.5), 0.27) * 0.6), "tight", 0.16), 0.85, 0.28)


@sound(NAME + "r", "ult")
def undock(r):
    # Three knocks of the stage staff, the curtain goes, and the house is on its feet.
    staff = lambda: mix(strike(r, "wood", 170, 0.3, 0.9, 2.2), thud(0.25, 130, 52, 0.06))
    knocks = mix(staff() * 0.7, at(staff(), 0.12) * 0.8, at(staff(), 0.24))
    grand = mix(chord(r, (C / 2, G / 2, C, E, G, C * 2), 1.0, 0.016), at(chord(r, (AF / 2, C, EF, AF), 0.8, 0.016), 0.36) * 0.8)
    clap = applause(r, 1.35, [(0, 0), (0.2, 0.8), (0.6, 1), (1.35, 0)])
    return cut(room(r, mix(knocks, at(curtain(r, 0.5), 0.2) * 0.8, at(grand, 0.26) * 0.9, at(clap, 0.32) * 0.85), "hangar", 0.18), 1.7, 0.45)


@sound(NAME + "passive_undock", "land")
def part(r):
    # They are pulled out of each other's arms: a push, cloth, and one low string.
    return cut(room(r, mix(smack(r, 0.09, 320, 5200, 0.016), thud(0.5, 125, 42, 0.13), cloth(r, 0.4, 1.1), at(whoosh(r, 0.35, 900, 260, 0.2) * 0.6, 0.05), at(key(r, C / 4, 0.8), 0.06) * 0.8), "deck"), 0.8, 0.3)


@sound(NAME + "passive_rejoin", "land")
def rejoin(r):
    # Back in each other's arms, on the last chord of the evening.
    return cut(room(r, mix(smack(r, 0.08, 380, 5600, 0.014), thud(0.45, 128, 44, 0.12), cloth(r, 0.3, 1.1) * 0.8, at(chord(r, (C / 2, G / 2, C, E, G), 0.9, 0.014), 0.04), at(applause(r, 0.6, [(0, 0), (0.12, 0.6), (0.6, 0)]), 0.12) * 0.5), "hangar", 0.14), 1.0, 0.35)


@sound(NAME + "passive_copilot", "soft", 2)
def copilot(r):
    # An aside: two quick notes from the other mask and a short cut.
    a, b = ((C * 2, E * 2), (C * 2, EF * 2))[int(r.integers(0, 2))]
    return cut(room(r, mix(key(r, a, 0.25) * 0.7, at(key(r, b, 0.3), 0.06) * 0.8, at(slice_(r, 0.12, 1400, 5600, C * 3), 0.03) * 0.6, at(thud(0.14, 185, 85, 0.035), 0.06) * 0.6), "tight"), 0.42, 0.12)


@sound(NAME + "passive_handoff", "hit", 2)
def handoff(r):
    return cut(room(r, mix(slice_(r, 0.2, 1000, 5800, C * 3), thud(0.35, 140, 48, 0.09), horn(r, 261.6, 0.2) * 0.45, at(chord(r, (C, G, C * 2), 0.6), 0.025) * 0.8), "deck"), 0.7, 0.22)


@sound(NAME + "passive_twin_shot", "soft", 2)
def twin_shot(r):
    # The weeping half plays his small horn alone.
    return cut(room(r, mix(horn(r, 311.1 * r.uniform(0.98, 1.02), 0.16) * 0.8, thud(0.14, 180, 80, 0.035) * 0.6, at(key(r, EF * 2, 0.25), 0.03) * 0.35), "tight"), 0.32, 0.1)


@sound(NAME + "fall", "land")
def fall(r):
    # A knee at 0.5 s with a sob on the strings, both down on the boards at 1.4 s; the mask hops at 1.34 s and the last note is wrong.
    swoon = mix(*[at(key(r, f, 0.4), 0.08 * i) for i, f in enumerate((G, EF, D, C, G / 2))])
    knee = mix(strike(r, "wood", 210, 0.2, 0.7, 1.6), thud(0.2, 140, 60, 0.05))
    boards = mix(strike(r, "wood", 150, 0.3, 0.9, 2.2), thud(0.35, 120, 46, 0.09), cloth(r, 0.3, 1.0) * 0.7)
    mask = mix(strike(r, "bell", 1350, 0.16, 0.5, 0.4) * 0.35, strike(r, "wood", 760, 0.08, 0.8, 1.0) * 0.6)
    return cut(room(r, mix(swoon * 0.6, at(knee, 0.48) * 0.7, at(cloth(r, 0.5, 1.0), 0.5) * 0.5, at(mask, 1.26) * 0.7, at(mask, 1.34) * 0.45, at(boards, 1.38) * 0.9, at(key(r, EF / 2, 0.4), 1.44) * 0.5), "deck"), 1.8, 0.25)
