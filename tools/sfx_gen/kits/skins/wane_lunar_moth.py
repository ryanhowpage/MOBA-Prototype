"""Lunar Moth, Wane's Deep Space skin: soft wings, and a glass harp playing
five notes of the same quiet chord."""
from build import sound
from studio import *
from kits.skins._night import *

NAME = "skins/wane_lunar_moth_"
## A pentatonic on F sharp: whatever plays over whatever, it fits.
NOTES = [370.0, 415.3, 554.4, 622.3, 740.0, 830.6, 1108.7]


def ring(r, fs, d=1.0, late=0.05):
    return mix(*[at(harp(r, f, d - late * i), late * i) for i, f in enumerate(fs)]) / len(fs) ** 0.5


def glow(r, d, rate=12, amp=None):
    """Dust that glows: the smallest glass there is."""
    return scatter(r, d, rate, lambda q: strike(q, "glass", float(q.choice(NOTES)) * float(q.choice([2, 2, 4])), 0.35, 0.25, 0.2, 0.003), amp or [(0, 1), (d, 0.2)], 0.4) * 0.45


def wing(r, d=0.24, size=1.7):
    return mix(beat(r, d, size, 0.8), dust(r, d, None, 2600) * 0.35)


@sound(NAME + "attack", "attack", 3)
def attack(r):
    return room(r, mix(wing(r, 0.12, 1.0) * 0.8, harp(r, r.choice(NOTES[2:5]) * 1.0, 0.36, [(0, 0), (0.015, 1), (0.36, 0)]) * 0.7, whoosh(r, 0.16, 500, 2400, 0.3, 1.5, 0.3) * 0.5, thud(0.13, 180, 88, 0.034) * 0.6), "tight")


@sound(NAME + "q")
def q(r):
    return room(r, mix(wing(r, 0.2, 1.5) * 1.2, thud(0.28, 150, 56, 0.08) * 0.9, ring(r, [554.4, 830.6], 0.85, 0.04) * 0.9, whoosh(r, 0.45, 320, 1700, 0.25, 1.2, 0.5) * 0.7, at(glow(r, 0.5, 18), 0.06) * 0.6), "deck", 0.2)


@sound(NAME + "q_impact", "hit", 2)
def q_impact(r):
    return room(r, mix(thud(0.3, 168, 54, 0.08), smack(r, 0.05, 400, 3800, 0.011), strike(r, "glass", 740 * r.uniform(0.98, 1.02), 0.4, 0.7, 0.25) * 0.5, dust(r, 0.25, [(0, 1), (0.25, 0)], 2600) * 0.6, glow(r, 0.3, 26) * 0.7), "deck")


@sound(NAME + "w")
def w(r):
    # The moon lies down in the water at 0.25 s.
    d = 1.0
    ripple = sweep_filter(pink(r, d), 520 * (1 + 0.45 * np.sin(2 * math.pi * np.cumsum(line(d, (0, 7), (d, 3))) / SR)), 3.0) * line(d, (0, 0), (0.05, 1), (d, 0)) * 1.6
    return room(r, mix(wing(r, 0.24, 1.6), at(mix(thud(0.4, 118, 46, 0.12), ripple, ring(r, [370.0, 554.4, 740.0], 1.1, 0.07) * 1.2, glow(r, 0.8, 12) * 0.5), 0.24)), "deck", 0.2)


@sound(NAME + "e")
def e(r):
    # Two wings close on her. High up, one small moon lets go and comes down singing.
    falling = harp(r, 1108.7, 0.95, [(0, 0), (0.25, 0.25), (0.9, 0.8), (0.95, 0)]) * 0.5 + tone(glide(0.95, 1244.5, 554.4, 1.4)) * line(0.95, (0, 0), (0.2, 0.05), (0.9, 0.2), (0.95, 0))
    return room(r, mix(wing(r, 0.24, 1.8) * 1.4, dust(r, 0.35, [(0, 1), (0.35, 0)]) * 0.5, thud(0.16, 150, 74, 0.04) * 0.6, glow(r, 0.4, 22) * 0.6, at(falling, 0.05) * 0.8), "deck")


@sound(NAME + "e_land", "land")
def e_land(r):
    # It breaks like porcelain.
    return room(r, mix(burst(r, 0.6, 140, 46, 0.15), strike(r, "glass", 620, 0.35, 0.95, 0.2) * 0.7, shards(r, 0.55, [(0, 110), (0.55, 8)], 1600, None, 0.5, "glass") * 0.9, ring(r, [370.0, 554.4, 740.0], 1.0, 0.03) * 0.8, at(wing(r, 0.24, 1.5), 0.05) * 0.8), "deck", 0.2)


@sound(NAME + "r", "ult")
def r_(r):
    # A full moon comes up: the whole chord from the bottom, one glass at a time, over one great beat of the wings.
    d = 1.9
    chord = mix(*[at(harp(r, f, d - t, [(0, 0), (0.18, 1), ((d - t) * 0.6, 0.7), (d - t, 0)]), t) * a for f, t, a in ((185.0, 0.02, 1.2), (277.2, 0.12, 1.0), (370.0, 0.26, 1.0), (554.4, 0.40, 0.9), (740.0, 0.54, 0.8), (830.6, 0.68, 0.6), (1108.7, 0.82, 0.45))])
    return room(r, mix(beat(r, 0.4, 2.4, 0.7) * 1.7, burst(r, 0.7, 110, 40, 0.18) * 0.7, chord * 0.75, dust(r, 1.2, [(0, 1), (1.2, 0)], 1900) * 0.5, at(wing(r, 0.34, 2.2), 0.45) * 0.8, at(glow(r, 1.1, 14), 0.5) * 0.7), "hangar", 0.26)


@sound(NAME + "passive", "soft")
def passive(r):
    return room(r, mix(wing(r, 0.2, 1.6) * 0.9, at(ring(r, [622.3, 830.6], 0.6, 0.03), 0.03) * 0.9), "deck", 0.2)


@sound(NAME + "fall", "land")
def fall(r):
    # The chord comes apart from the top down while the dust runs out of her. Her knees touch at 0.62 s and her wings lie flat last, at 1.55 s.
    notes = mix(*[at(harp(r, f, 0.75), t) * 0.7 for f, t in ((740.0, 0.02), (622.3, 0.28), (554.4, 0.56), (415.3, 0.86), (370.0, 1.18))])
    return room(r, mix(notes, dust(r, 1.4, [(0, 0.4), (0.7, 1), (1.4, 0.2)], 2400) * 0.6, at(mix(thud(0.28, 130, 58, 0.08), cloth(r, 0.3, 0.8)), 0.62), at(mix(thud(0.32, 112, 48, 0.09) * 0.9, beat(r, 0.34, 2.2, 0.9) * 1.3), 1.52), at(glow(r, 0.5, 9), 1.58) * 0.5), "deck", 0.2)
