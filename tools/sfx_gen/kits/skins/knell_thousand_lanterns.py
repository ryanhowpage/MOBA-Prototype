"""Thousand Lanterns (Knell): one hand bell in the first form, bells over
water in the second, a temple bell with soft voices in the third. Her candles
are candles still, so those keep Knell's own sounds."""
from kits.skins._bells import *
from kits.skins._midnight import by_form, sung
from build import sound

ID = "skins/knell_thousand_lanterns_"
HAND = 659.3
RIVER = [523.3, 659.3, 784.0, 987.8]
TEMPLE = 98.0
VOICES = [293.7, 392.0, 587.3]
SOFT = (520, 950, 2500)


def hand(r, f=HAND, d=0.9, ring=0.55):
    """A single hand bell: brass, a leather tongue."""
    return mix(strike(r, "bell", f, d, 0.4, ring, 0.002), strike(r, "wood", f * 0.6, 0.06, 0.6, 0.5) * 0.3)


def ring(r, form, k=1.0, d=1.0):
    """Her stroke in each form."""
    if form == 1:
        return hand(r, HAND * k, d)
    if form == 2:
        return mix(*[at(water_bell(r, f * k, d - 0.09 * i), 0.09 * i) * (1 - 0.18 * i) for i, f in enumerate(RIVER[:3])], ripple(r, 0.5, 0.5))
    return mix(temple(r, TEMPLE * k, d + 0.2), at(sung(r, d, [v * k for v in VOICES], [(0, 0), (0.18, 1), (d * 0.6, 0.7), (d, 0)], SOFT, 0.05), 0.06) * 0.7)


@by_form(ID + "attack", "attack", (1, 2, 3))
def attack(r, f):
    note = {1: hand(r, HAND * 2, 0.32, 0.25), 2: water_bell(r, RIVER[2] * 1.5, 0.34, 0.2), 3: mix(temple(r, TEMPLE * 2, 0.34, 0.9), hand(r, HAND * 1.5, 0.3, 0.2) * 0.4)}[f]
    return cut(room(r, mix(whoosh(r, 0.16, 260, 1100, 0.6, 1.0) * 0.5, at(note, 0.03), at(paper(r, 0.16, 40), 0.05) * 0.6), "tight"), 0.4, 0.12)


@by_form(ID + "q", "cast", (1, 2, 3))
def toll(r, f):
    # The bell rolls over and rings at 0.1 s, and paper lights go out with it.
    return cut(room(r, mix(whoosh(r, 0.22, 120, 560, 0.7) * 0.5, at(ring(r, f, 1.0, 0.95), 0.1), at(thud(0.4, 100, 46, 0.12), 0.1) * 0.5, at(paper(r, 0.5, 22), 0.16) * 0.55), "hangar", 0.18), 1.15, 0.35)


@sound(ID + "echo", "soft")
def second_toll(r):
    return cut(room(r, lp(mix(hand(r, HAND, 0.8, 0.4), hand(r, HAND * 1.5, 0.5, 0.3) * 0.3, paper(r, 0.4, 14) * 0.4), 2400, 2), "cave", 0.4), 0.85, 0.3)


@sound(ID + "e")
def carry(r):
    # Lanterns close round the ally: paper filling, and small bells going up.
    notes = [HAND * k for k in (1.0, 1.125, 1.5, 2.0)]
    return cut(room(r, mix(paper(r, 0.5, 34, 1.0), breath(r), *[at(hand(r, f, 0.5, 0.25) * (0.75 - 0.08 * i), 0.10 + 0.075 * i) for i, f in enumerate(notes)]), "deck", 0.16), 0.9, 0.25)


def breath(r, d=0.4):
    return bp(pink(r, d), 450, 2300) * bell(d, 0.45, 1.4) * 1.0


@sound(ID + "r", "ult")
def call_back(r):
    # The lanterns lift off the water together and the bell begins to move.
    low = swell(r, 1.1, [TEMPLE, TEMPLE * 2, TEMPLE * 3], [(0, 0), (0.4, 1), (1.1, 0)], 800)
    return cut(room(r, mix(whoosh(r, 0.5, 100, 470, 0.6, 1.0, 0.8), low * 1.0, paper(r, 0.9, [(0, 12), (0.5, 60), (0.9, 20)], 0.8), at(ripple(r, 0.6, 0.6), 0.05), at(hand(r, HAND / 2, 0.7, 0.4), 0.12) * 0.4), "hangar", 0.16), 1.2, 0.35)


def stroke(n, lufs):
    k = (1.0, 0.944, 0.891, 0.841, 0.75)[n - 1]

    def make(r):
        a = (n - 1) / 4.0
        return cut(room(r, mix(hand(r, HAND / 2 * k, 0.75 + 0.15 * a, 0.5 + 0.3 * a), hand(r, HAND * k, 0.6, 0.4) * 0.45, at(water_bell(r, RIVER[n - 1], 0.5, 0.25), 0.08) * (0.25 + 0.2 * a), at(paper(r, 0.3, 26), 0.05) * 0.4), "hangar", 0.18), 0.66 + 0.04 * n, 0.25)
    sound(ID + "stroke%d" % n, lufs)(make)


for _n, _lufs in enumerate((-17.0, -15.5, -14.0, -12.5), 1):
    stroke(_n, _lufs)


@by_form(ID + "stroke5", -9.5, (1, 3))
def last_stroke(r, f):
    # They stand up: the bell of her form rung full, and every lantern rises.
    chord = swell(r, 1.2, [HAND / 2 * 0.75 * q for q in (1, 1.5, 2, 2.5)], [(0, 0), (0.25, 1), (0.7, 0.6), (1.2, 0)], 1600)
    main = mix(hand(r, HAND / 2 * 0.75, 1.5, 1.0), hand(r, HAND * 0.75, 1.2, 0.7) * 0.5) if f == 1 else ring(r, 3, 0.75, 1.4)
    return cut(room(r, mix(main * 1.2, burst(r, 0.7, 95, 42, 0.18) * 0.6, at(chord, 0.05) * 0.7, at(paper(r, 0.8, 50), 0.1) * 0.5), "hangar", 0.24), 1.65, 0.5)


@sound(ID + "touch", "soft")
def touch(r):
    return cut(room(r, mix(hand(r, HAND * 2, 0.5, 0.35), paper(r, 0.2, 20, 0.4)), "deck", 0.18), 0.6, 0.25)


@sound(ID + "fall", "land")
def fall(r):
    # Her lanterns come loose every 0.14 s; she is on her knees at 1.1 s, bows by 1.45 s, and the first small bell rings once.
    loose = mix(*[at(paper(r, 0.26, 28, 0.9 - 0.08 * i), 0.06 + 0.14 * i) for i in range(8)])
    knees = mix(thud(0.34, 140, 56, 0.08), cloth(r, 0.3, 0.9) * 0.6)
    bow = mix(thud(0.34, 118, 48, 0.09) * 0.8, cloth(r, 0.35, 0.9) * 0.6)
    return cut(room(r, mix(loose * 0.8, at(knees, 1.08), at(bow, 1.42) * 0.7, at(hand(r, HAND, 0.5, 0.35), 1.46) * 0.6), "deck", 0.16), 1.9, 0.3)
