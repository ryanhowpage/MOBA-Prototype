"""Oathkeeper (Vigil's Flagship skin): a sword leaving its sheath, a page
turning, and a choir that finds another voice with each form. The slots and
their timing are Vigil's own (kits/vigil.py)."""
from kits.skins._crowds import *

ID = "vigil_oathkeeper"
## The oath's chord, D without its third, and the note each form adds on top.
HYMN = [146.8, 220.0, 293.7, 440.0, 554.4]


def sung(r, k, d, amp=None):
    return choir(r, d, HYMN[:k + 2], "ah", amp) * (0.35 + 0.15 * k)


@voiced(ID, "attack", "attack", (1, 2, 3), 2, 0.4)
def chop(r, k):
    return room(r, mix(whoosh(r, 0.12, 300, 1700, 0.7) * 0.7, at(sword_hit(r, 520 * r.uniform(0.95, 1.06) * (1 + 0.06 * (k - 1))), 0.03), at(sung(r, k, 0.3) * 0.45 * (k - 1), 0.03)), "tight")


@voiced(ID, "q", "cast", (1, 2, 3), 1, 0.75)
def close_the_gap(r, k):
    return room(r, mix(sheath(r, 0.24, 1000) * 0.9, thud(0.2, 145, 60, 0.05), at(whoosh(r, 0.42, 200, 1400, 0.45, 0.9, 0.9) * 1.1, 0.03), at(sung(r, k, 0.5) * 0.7, 0.1)), "deck")


@voiced(ID, "q_land", "land", (1,), 1, 0.65)
def arrives(r, k):
    return room(r, mix(sword_hit(r, 330), burst(r, 0.5, 145, 46, 0.13), rubble(r, 0.4, 380) * 0.7), "deck")


@voiced(ID, "w", "cast", (1, 3), 1, 0.95)
def breakwater(r, k):
    # Two pages, then the line is written: the chord opens on it.
    return room(r, mix(page(r, 0.2) * 1.2, at(page(r, 0.18), 0.14), at(mix(strike(r, "bell", 587.3, 0.8, 0.6, 0.4) * 0.7, thud(0.2, 150, 60, 0.05)), 0.06), at(sung(r, k, 0.8), 0.1)), "deck")


@voiced(ID, "w_impact", "hit", (1,), 1, 0.45)
def breakwater_hit(r, k):
    return room(r, mix(thud(0.3, 165, 50, 0.08) * 1.1, smack(r, 0.05, 400, 6000, 0.011), strike(r, "bell", 880, 0.4, 0.8, 0.25) * 0.6, page(r, 0.18) * 0.6), "deck")


@voiced(ID, "e", "cast", (1, 2), 1, 0.7)
def shard_lash(r, k):
    # The sword is thrown.
    return room(r, mix(sheath(r, 0.12, 1300), at(whoosh(r, 0.36, 500, 3200, 0.3, 1.6, 0.4) * 1.1, 0.05), at(sung(r, k, 0.45) * 0.5, 0.08)), "deck")


@voiced(ID, "e_impact", "hit", (1,), 1, 0.5)
def shard_lash_hit(r, k):
    return room(r, mix(sword_hit(r, 640), at(page(r, 0.22) * 0.8, 0.07)), "deck")


@voiced(ID, "r", "ult", (1, 2, 3), 1, 1.45)
def let_it_take_me(r, k):
    # The whole oath at once. In form 3 the wings open under the last chord.
    turn = mix(*[at(page(r, 0.14) * 0.7, 0.07 * i) for i in range(2 + k)])
    beat = whoosh(r, 0.5, 90, 700, 0.4, 0.8, 1.0) * 1.3 * (1.0 if k == 3 else 0.0)
    return room(r, mix(sheath(r, 0.26, 900), turn, at(mix(burst(r, 0.9, 125, 38, 0.24), strike(r, "bell", 293.7, 1.2, 0.8, 0.7), strike(r, "bell", 440.0, 1.0, 0.7, 0.5) * 0.6), 0.24), at(beat, 0.28), at(sung(r, k, 1.15, [(0, 0), (0.12, 1), (0.7, 0.9), (1.15, 0)]) * 1.4, 0.2)), "hangar", 0.18)


@voiced(ID, "passive_spellblade", -17.0, (1,), 1, 0.4)
def fixation(r, k):
    return room(r, mix(sheath(r, 0.2, 1500) * 0.7, at(strike(r, "bell", 1174.7, 0.3, 0.4, 0.25) * 0.4, 0.15)), "tight")


@voiced(ID, "passive_spellblade_hit", "land", (1, 3), 1, 0.65)
def fixation_hit(r, k):
    return room(r, mix(sword_hit(r, 440), strike(r, "bell", 587.3, 0.6, 0.8, 0.35) * 0.6, at(sung(r, k, 0.5) * 0.6, 0.05)), "deck")


@voiced(ID, "fall", "land", (1,), 1, 1.8)
def fall(r, k):
    # One knee at 0.5 s; plate strains as she tries to stand (0.86 s) and gives by 1.22 s; her head sinks on the last voice.
    pages = mix(*[at(page(r, 0.2) * (0.5 - 0.1 * i), 0.15 + 0.36 * i) for i in range(4)])
    knee = mix(thud(0.35, 135, 48, 0.09) * 1.1, strike(r, "plate", 210, 0.35, 0.7, 0.4), strike(r, "steel", 520, 0.4, 0.7, 0.4) * 0.5)
    rise = mix(at(strike(r, "plate", 330, 0.2, 0.5, 0.3) * 0.45, 0.68), at(strike(r, "plate", 390, 0.2, 0.5, 0.3) * 0.5, 0.84))
    down = mix(thud(0.4, 130, 46, 0.1) * 1.3, strike(r, "plate", 190, 0.4, 0.7, 0.4) * 0.9)
    return room(r, mix(pages, at(knee, 0.48), rise, at(down, 1.18), at(choir(r, 0.75, [220.0], "oo", [(0, 0), (0.15, 1), (0.75, 0)], 1) * 0.5, 1.1)), "cave", 0.16)