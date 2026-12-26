"""Whirling Dancer, Gyre's Deep Space skin: a reed flute, a hand drum and the
sound of cloth that never stops turning."""
from build import sound
from studio import *
from kits.skins._festival import *

NAME = "skins/gyre_whirling_dancer_"
D = 440.0
## Her mode, from D: a flat second and a raised third.
N = {"A": D * 0.7492, "D": D, "Eb": D * 1.0595, "Fs": D * 1.2599, "G": D * 1.3348, "A2": D * 1.4983, "Bb": D * 1.5874, "D2": D * 2}


def line_of(*steps):
    return [(t, N[n]) for t, n in steps]


@sound(NAME + "attack", "attack", 3)
def attack(r):
    return room(r, mix(silk(r, 0.16, 700, 5200) * 0.8, tek(r) * 0.55, at(cymbals(r, 2300 * r.uniform(0.94, 1.06), 0.3), 0.02) * 0.6), "tight", 0.18)


@sound(NAME + "q")
def q(r):
    # The skirt thrown open: three hems of silk, a drum stroke under the first.
    hems = mix(*[at(silk(r, 0.36, 380 + 130 * i, 3600 + 500 * i, 0.3), 0.07 * i) * (1.0 - 0.12 * i) for i in range(3)])
    return room(r, mix(dum(r) * 0.9, hems * 1.1, at(tek(r), 0.14) * 0.5, flute(r, 0.55, line_of((0, "D"), (0.12, "A2"), (0.3, "G"))) * 0.5), "deck")


@sound(NAME + "w")
def w(r):
    # She turns and it stands up round the ally.
    d = 0.95
    beat = mix(dum(r), at(tek(r), 0.22) * 0.6, at(dum(r, 100), 0.44) * 0.7, at(tek(r), 0.60) * 0.5)
    return room(r, mix(twirl(r, d, 3, 8) * 1.1, beat * 0.8, flute(r, d, line_of((0, "A"), (0.16, "D"), (0.40, "Fs"), (0.55, "G"))) * 0.55), "deck")


@sound(NAME + "e")
def e(r):
    # She turns across the deck, the silk is wound round them both, and it is still.
    d = 0.75
    return room(r, mix(twirl(r, d, 9, 2.5, amp=[(0, 1), (0.35, 0.8), (d, 0)]) * 1.1, dum(r, 98) * 0.6, at(cymbals(r, 1900, 0.6), 0.34) * 0.45, flute(r, d, line_of((0, "A2"), (0.12, "G"), (0.24, "Fs"), (0.40, "D"))) * 0.55), "deck")


@sound(NAME + "r", "ult")
def ultimate(r):
    # The drum gives the time and she turns faster and faster over the whole room.
    d = 2.0
    t, k, hits = 0.0, 0, []
    while t < 1.5:
        hits.append(at(dum(r, 88) if k % 3 == 0 else tek(r), t) * (1.0 if k % 3 == 0 else 0.55) * (1 - 0.3 * t))
        t += 0.17 * 0.955 ** k
        k += 1
    tune = line_of((0, "D"), (0.15, "A2"), (0.42, "Bb"), (0.56, "A2"), (0.74, "G"), (0.90, "Fs"), (1.06, "Eb"), (1.22, "D"))
    return room(r, mix(twirl(r, d, 2.5, 11, 360, 2600, [(0, 0.3), (0.25, 1), (1.2, 0.9), (d, 0)]) * 1.2, burst(r, 0.7, 150, 52, 0.12) * 0.8, *hits, flute(r, 1.7, tune, 0.45) * 0.7, at(cymbals(r, 1700, 1.0), 0.06) * 0.35), "hangar", 0.2)


@sound(NAME + "r_impact", "hit", 2)
def r_impact(r):
    return room(r, mix(silk(r, 0.22, 700, 5600, 0.2) * 1.2, dum(r, 110, 0.25) * 0.9, at(cymbals(r, 2500, 0.35), 0.01) * 0.4), "tight")


@sound(NAME + "passive_slow_target", "soft", 2)
def passive(r):
    return room(r, mix(twirl(r, 0.5, 10, 4, 600, 3000, [(0, 1), (0.5, 0)]) * 1.1, tek(r) * 0.5, flute(r, 0.4, line_of((0, "G"), (0.08, "Fs"))) * 0.4), "tight")


@sound(NAME + "fall", "land")
def fall(r):
    # Two turns run down and stop at 1.09 s; she sinks, the skirt is on the floor at 1.3 s, and the flute lets its last note go as her hat bows.
    d = 1.25
    steps = mix(at(dum(r, 92), 0.0), at(tek(r), 0.32) * 0.6, at(dum(r, 88), 1.09) * 0.8)
    down = mix(thud(0.35, 125, 58, 0.09), silk(r, 0.6, 300, 2600, 0.25) * 1.2)
    return room(r, mix(twirl(r, d, 6, 1.2, amp=[(0, 1), (0.7, 0.6), (1.09, 0.1), (d, 0)]) * 0.9, steps * 0.7, at(down, 1.28), flute(r, 1.8, line_of((0, "A2"), (0.32, "G"), (0.68, "Fs"), (1.09, "Eb"), (1.4, "D")), 0.6) * 0.55, at(cymbals(r, 1700, 0.7), 1.34) * 0.3), "cave", 0.16)
