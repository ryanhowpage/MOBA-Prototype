"""Midnight Masquerade, Glass's Deep Space skin: a music box, a deck of cards
and heels on marble. Every basic attack plays one beat of the waltz, so the
faster she fights, the faster it goes."""
from build import sound
from studio import *

NAME = "skins/glass_midnight_masquerade_"
A = 880.0
## The waltz's notes: A minor, with its raised seventh.
NOTES = {"A": A, "B": A * 1.1225, "C": A * 1.1892, "D": A * 1.3348, "E": A * 1.4983, "F": A * 1.5874, "Gs": A * 1.8877, "A2": A * 2, "C2": A * 2.3784, "E2": A * 2.9966}


def tine(r, f, d=0.7, ring=0.3):
    """One steel tooth of the music box, plucked: a click, then the note."""
    f = float(f) * r.uniform(0.998, 1.002)
    note = tone(np.full(n_of(d), f)) * decay(d, ring * (900 / f) ** 0.4, 0.001) + tone(np.full(n_of(d), f * 5.4)) * decay(d, 0.03, 0.0006) * 0.25 + tone(np.full(n_of(d), f * 2.003)) * decay(d, ring * 0.35, 0.001) * 0.22
    f = max(1, len(note) // 4)
    note[-f:] *= (1 + np.cos(np.linspace(0, math.pi, f))) / 2
    return mix(note * 0.8, strike(r, "wood", 900, 0.03, 0.9, 0.5) * 0.18)


def tune(r, notes, step, d=0.6, fall=0.94):
    """Notes one after the other, `step` seconds apart; a list is a chord."""
    out = []
    for i, n in enumerate(notes):
        for m in (n if isinstance(n, (list, tuple)) else [n]):
            out.append(at(tine(r, NOTES[m], d), i * step) * fall ** i)
    return mix(*out)


def snap(r, big=1.0):
    """The edge of one card."""
    return mix(bp(white(r, 0.03), 1300 / big, 6800) * decay(0.03, 0.0045, 0.0002) * 1.8, bp(white(r, 0.05), 500 / big, 1500) * decay(0.05, 0.010, 0.0006) * 1.0)


def riffle(r, d, a=45, b=120):
    """A deck let go under two thumbs, faster to the end."""
    t, i, out = 0.0, 0, []
    while t < d:
        out.append(at(snap(r) * r.uniform(0.5, 1.0), t))
        t += 1.0 / (a + (b - a) * t / d)
    return mix(*out)


def flick(r, d=0.24, hi=4600):
    """One card thrown: the snap, then the edge humming as it turns."""
    hum = whoosh(r, d, 900, hi, 0.2, 2.4, 0.15) * (0.5 + 0.5 * np.sin(2 * math.pi * 34 * tt(d)) ** 2)
    return mix(snap(r, 1.2) * 1.1, at(hum, 0.01) * 1.1)


def razor(r, f=2600, d=0.3):
    return strike(r, "steel", f, d, 0.95, 0.12, 0.01)


def heel(r):
    """A heel on marble."""
    return mix(strike(r, "stone", 760, 0.08, 0.95, 1.6), strike(r, "glass", 1500, 0.10, 0.9, 0.05) * 0.4, thud(0.07, 210, 120, 0.018) * 0.6)


def silk(r, d=0.35):
    return bp(pink(r, d), 500, 3600) * bell(d, 0.4, 1.3) * 1.8


_BEAT = {}


@sound(NAME + "attack", "attack", 3)
def attack(r):
    # One beat of the waltz in each take: the game never plays the same one twice running.
    n = _BEAT.setdefault("n", 0)
    _BEAT["n"] = n + 1
    chord = (["A", "E"], ["C", "E", "A2"], ["B", "E", "Gs"])[n % 3]
    return room(r, mix(flick(r, 0.1) * 0.8, at(mix(razor(r, 2300 * r.uniform(0.95, 1.05), 0.16) * 0.5, thud(0.15, 190, 80, 0.035) * 0.9, smack(r, 0.03, 900, 7500, 0.006) * 0.8, snap(r) * 0.5), 0.03), at(tune(r, [chord], 0.1, 0.45), 0.035) * 0.55), "tight", 0.18)


@sound(NAME + "q")
def q(r):
    return room(r, mix(riffle(r, 0.09, 90, 140) * 0.5, at(flick(r, 0.4, 5200), 0.06) * 1.3, at(razor(r, 2900, 0.35), 0.06) * 0.35, at(tune(r, ["E", "A2"], 0.07), 0.06) * 0.35), "deck")


@sound(NAME + "q_impact", "hit", 2)
def q_impact(r):
    return room(r, mix(snap(r, 1.5) * 1.2, thud(0.18, 180, 68, 0.045), smack(r, 0.04, 900, 8000, 0.007) * 0.8, razor(r, 1900, 0.3) * 0.7, at(tine(r, NOTES["E2"], 0.4), 0.015) * 0.3), "tight")


@sound(NAME + "w")
def w(r):
    # Three quick steps on marble inside one turn of the cape: one, two, three.
    steps = mix(*[at(heel(r), 0.09 * i) * a for i, a in enumerate((1.0, 0.65, 0.75))])
    return room(r, mix(silk(r, 0.42) * 1.2, whoosh(r, 0.4, 350, 2300, 0.35, 1.2, 0.5) * 0.9, steps * 0.8, tune(r, ["A", "C", "E"], 0.09, 0.5) * 0.5, at(cloth(r, 0.25, 0.7), 0.34) * 0.7), "deck")


@sound(NAME + "e")
def e(r):
    # The mask rings under its own tension.
    d = 0.21
    return room(r, mix(suck(r, d, 500, 4400, 1.5) * 0.7, scatter(r, d, [(0, 30), (d, 170)], lambda q: strike(q, "glass", q.uniform(1800, 4200), 0.05, 0.9, 0.10), [(0, 0.3), (d, 1)], 0.4) * 0.5, heel(r) * 0.8, tine(r, NOTES["Gs"], 0.3) * 0.4), "tight")


@sound(NAME + "e_land", "land")
def e_land(r):
    # It bursts into gold, hangs, and runs back together up the scale.
    back = tune(r, ["A", "C", "D", "E", "Gs", "A2"], 0.055, 0.6, 1.0)
    gold = scatter(r, 0.5, [(0, 150), (0.5, 14)], lambda q: strike(q, "steel", q.uniform(1700, 4600), 0.14, 0.9, 0.08), None, 0.6) * 0.8
    return room(r, mix(burst(r, 0.45, 160, 52, 0.1), smack(r, 0.05, 1000, 9000, 0.008), gold, strike(r, "glass", 700, 0.6, 1.0, 0.3) * 0.5, at(back, 0.46) * 0.5), "deck")


@sound(NAME + "r", "ult")
def ultimate(r):
    # The whole deck: a long riffle, the throw at 0.1 s, and the waltz at a gallop.
    d = 1.2
    storm = scatter(r, d, [(0, 190), (0.5, 110), (d, 10)], lambda q: mix(snap(q), whoosh(q, 0.06, 1500, 4800, 0.5, 2.2, 0.1) * 0.6), [(0, 1), (0.5, 0.7), (d, 0.1)], 0.5) * 0.9
    waltz = tune(r, [["A", "E"], ["C", "E"], ["C", "E"], ["B", "Gs"], ["D", "Gs"], ["D", "Gs"], ["A", "C2", "E2"]], 0.115, 0.8, 1.0)
    return room(r, mix(riffle(r, 0.13, 110, 220) * 0.9, at(mix(smack(r, 0.06, 700, 8000, 0.012), burst(r, 0.7, 145, 44, 0.15), storm, whoosh(r, 0.95, 320, 2600, 0.22, 1.0, 0.6) * 1.1), 0.09), at(waltz, 0.12) * 0.55), "hangar", 0.2)


@sound(NAME + "r_impact", "hit", 2)
def r_impact(r):
    cuts = mix(*[at(mix(snap(r, 1.3), smack(r, 0.03, 900, 8000, 0.006) * 0.7, razor(r, r.uniform(1700, 2700), 0.18) * 0.5), 0.038 * i) * (1.0 - 0.13 * i) for i in range(5)])
    return room(r, mix(thud(0.28, 170, 56, 0.07), cuts, at(tune(r, [["A", "C", "E"]], 0.1, 0.5), 0.05) * 0.35), "tight")


@sound(NAME + "passive", "soft")
def passive(r):
    # Three cards turned over: a winning hand.
    return room(r, mix(*[at(snap(r) * 0.7, 0.05 * i) for i in range(3)], tune(r, ["C", "E", "A2"], 0.05, 0.6, 1.0) * 0.8), "tight", 0.16)


@sound(NAME + "fall", "land")
def fall(r):
    # The music box runs down, she folds at 0.55 s, and the mask lands at 0.98 s and spins like a coin.
    t, notes = 0.0, []
    for n, gap in zip(("A2", "Gs", "E", "D", "C", "B", "A"), (0.11, 0.13, 0.17, 0.22, 0.30, 0.42, 0)):
        notes.append(at(tine(r, NOTES[n], 0.8), t))
        t += gap
    coin = mix(*[at(strike(r, "steel", 1900 * r.uniform(0.98, 1.02), 0.2, 0.8, 0.14), 0.98 + 0.75 * (1 - 0.86 ** i)) * 0.87 ** i for i in range(15)])
    return room(r, mix(mix(*notes) * 0.55, at(mix(thud(0.3, 132, 56, 0.08), cloth(r, 0.35, 0.9)), 0.55), at(mix(thud(0.2, 140, 70, 0.05), strike(r, "steel", 1250, 0.4, 0.9, 0.3) * 0.6), 0.98) * 0.9, coin * 0.5, at(scatter(r, 0.5, 12, lambda q: snap(q)), 1.0) * 0.4), "cave", 0.18)
