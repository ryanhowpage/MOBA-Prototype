"""Murder Of Crows (Corvid's Flagship skin): one caw, then forty, then wings.
The slots and their timing are Corvid's own (kits/corvid.py)."""
from kits.skins._crowds import *

ID = "corvid_murder_of_crows"
## How many call at each form.
MANY = [1, 1, 5, 14]


@voiced(ID, "attack", "attack", (1, 2, 3), 2, 0.36)
def attack(r, k):
    return room(r, mix(whoosh(r, 0.16, 500, 2800, 0.4, 1.6, 0.3) * 0.8, wings(r, 0.2, 0.4 * k) * 0.7, *[at(caw(r, 330 * r.uniform(0.85, 1.2), 0.13) * 0.8, 0.02 + 0.035 * i) for i in range(k)], at(thud(0.12, 210, 90, 0.03), 0.03) * 0.8), "tight")


@voiced(ID, "q", "cast", (1, 2, 3), 1, 0.7)
def peck_swarm(r, k):
    three = mix(*[at(caw(r, 300 + 50 * i, 0.15), 0.05 + 0.055 * i) for i in range(3)])
    return room(r, mix(three, wings(r, 0.45, 0.5 * k), whoosh(r, 0.35, 400, 2600, 0.3, 1.5, 0.3) * 0.8, at(caws(r, 3 * k, 0.45) * 0.5 * (k - 1), 0.12)), "deck")


@voiced(ID, "q_impact", "hit", (1,), 2, 0.28)
def peck(r, k):
    return room(r, mix(*[at(mix(strike(r, "wood", r.uniform(700, 1200), 0.07, 1.0, 0.5), strike(r, "stone", r.uniform(1400, 2200), 0.05, 1.0, 0.3) * 0.6, thud(0.09, 240, 100, 0.02)), 0.04 * i) for i in range(3)]), "tight")


@voiced(ID, "w", "cast", (1, 2, 3), 1, 1.0)
def scatter_cast(r, k):
    # One caw. Then all of them.
    return room(r, mix(caw(r, 300, 0.14) * 1.1, at(mix(wings(r, 0.85, 0.8 + 0.5 * k) * 1.2, thud(0.25, 165, 58, 0.06), smack(r, 0.06, 400, 5000, 0.014) * 0.7), 0.06), at(caws(r, [0, 4, 12, 28][k], 0.75) * 0.9, 0.12)), "deck")


@voiced(ID, "e", "cast", (1,), 1, 0.7)
def reform(r, k):
    # They pour in, and the cloak shuts.
    return room(r, mix(wings(r, 0.4, 1.2, [(0, 0.3), (0.3, 1), (0.4, 0)]), suck(r, 0.2, 200, 2200, 2.0) * 0.4, at(mix(cloth(r, 0.25, 1.2) * 1.4, thud(0.2, 160, 62, 0.05)), 0.18), at(caw(r, 270, 0.2), 0.24)), "deck")


@voiced(ID, "r", "ult", (1, 2, 3), 1, 1.35)
def flock_strike(r, k):
    # They gather under one long call; four passes from 0.3 s.
    passes = mix(*[at(mix(whoosh(r, 0.24, 280, 2600, 0.4, 1.3, 0.5), wings(r, 0.2, 0.8) * 0.7, thud(0.2, 185, 60, 0.05), caw(r, 280 + 45 * i, 0.14) * 0.8), 0.3 + 0.17 * i) for i in range(4)])
    return room(r, mix(caw(r, 235, 0.3) * 1.1, wings(r, 0.5, 0.7 * k), passes, at(caws(r, [0, 5, 16, 36][k], 1.0) * 0.9, 0.18)), "hangar", 0.12)


@voiced(ID, "passive_flock_pop", "hit", (1, 3), 1, 0.5)
def flock_pop(r, k):
    return room(r, mix(thud(0.22, 220, 66, 0.05) * 1.1, smack(r, 0.05, 600, 7000, 0.010), wings(r, 0.4, 0.6 * k), at(caws(r, 1 + 3 * k, 0.35), 0.03)), "deck")


@voiced(ID, "reset", "soft", (1,), 1, 0.5)
def reset(r, k):
    return room(r, mix(caw(r, 290, 0.13), at(caw(r, 380, 0.17), 0.12), wings(r, 0.4, 0.6) * 0.8), "deck")


@voiced(ID, "fall", "land", (1,), 1, 1.8)
def fall(r, k):
    # The crows burst out from 0.21 s to 0.99 s, the crown rolls off at 1.0 s, the empty hood lands at 1.14 s; one crow lands at 1.38 s and calls.
    return room(r, mix(at(wings(r, 0.8, 1.4, [(0, 0.4), (0.2, 1), (0.8, 0)]), 0.18), at(caws(r, 9, 0.7), 0.23), at(strike(r, "steel", 900, 0.2, 0.5, 0.3) * 0.25, 0.98),
        at(mix(cloth(r, 0.35, 1.4) * 1.8, thud(0.35, 135, 48, 0.09) * 1.2), 1.12), at(wings(r, 0.26, 0.2) * 0.5, 1.12), at(caw(r, 250, 0.24) * 0.7, 1.5)), "cave", 0.16)