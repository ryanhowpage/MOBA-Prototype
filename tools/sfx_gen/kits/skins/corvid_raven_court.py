"""Raven Court, Corvid's Deep Space skin: black wings, an iron lock turning
and one croak."""
from build import sound
from studio import *
from kits.skins._night import *

NAME = "skins/corvid_raven_court_"


def lock(r, f=620):
    """A key turning twice in an old lock, and the bolt going back."""
    turn = mix(*[at(mix(strike(r, "steel", f * 2.6, 0.05, 0.9, 0.08), click(r, 1100) * 0.6), 0.035 * i) for i in range(3)]) * 0.55
    bolt = mix(strike(r, "iron", f * 0.62, 0.3, 0.9, 0.35), strike(r, "steel", f * 1.7, 0.25, 0.9, 0.16) * 0.5, thud(0.12, 190, 85, 0.03) * 0.8)
    return mix(turn, at(bolt, 0.13))


def talon(r, f=1500):
    return mix(whoosh(r, 0.13, 700, 4200, 0.4, 1.6, 0.15), at(mix(strike(r, "steel", f, 0.16, 0.9, 0.10) * 0.6, smack(r, 0.04, 700, 5200, 0.009), thud(0.12, 200, 84, 0.032)), 0.035))


@sound(NAME + "attack", "attack", 3)
def attack(r):
    return room(r, mix(beat(r, 0.12, 0.8, 0.0) * 0.6, talon(r, r.uniform(1300, 1700))), "tight")


@sound(NAME + "q")
def q(r):
    # Three ravens off her arm, one after another.
    birds = mix(*[at(mix(beat(r, 0.16, 0.8, 0.0), whoosh(r, 0.3, 420, 2600, 0.25, 1.6, 0.3) * 0.7), 0.03 + 0.06 * i) for i in range(3)])
    return room(r, mix(birds * 1.1, croak(r, 0.2, 150) * 0.8, at(flock(r, 0.3, 26, [(0, 1), (0.3, 0)]), 0.12) * 0.7), "deck")


@sound(NAME + "q_impact", "hit", 2)
def q_impact(r):
    pecks = mix(*[at(mix(strike(r, "wood", r.uniform(1000, 1500), 0.06, 1.0, 0.5), smack(r, 0.03, 900, 6000, 0.006), thud(0.08, 240, 110, 0.02)), 0.04 * i) for i in range(3)])
    return room(r, mix(pecks, beat(r, 0.12, 0.6, 0.0) * 0.6), "tight")


@sound(NAME + "w")
def w(r):
    # The lock turns, the cage springs open and the whole court leaves.
    d = 0.95
    cage = mix(*[at(strike(r, "steel", f, 0.35, 0.8, 0.22), 0.02 * i) * 0.4 for i, f in enumerate((930, 1240, 1110, 1480))])
    return room(r, mix(lock(r) * 0.8, at(cage, 0.13), at(flock(r, d, [(0, 60), (0.35, 34), (d, 8)], [(0, 1), (0.4, 0.8), (d, 0.05)]), 0.08) * 1.5, at(croak(r, 0.24, 118), 0.2) * 0.8, at(croak(r, 0.17, 160), 0.42) * 0.35), "deck")


@sound(NAME + "e")
def e(r):
    # They pour back in, and the cage door shuts behind her at 0.2 s.
    return room(r, mix(flock(r, 0.26, 70, [(0, 0.3), (0.2, 1), (0.26, 0.2)]) * 1.3, suck(r, 0.2, 260, 2200, 1.6) * 0.7, at(mix(strike(r, "steel", 980, 0.4, 0.95, 0.28) * 0.6, strike(r, "iron", 340, 0.35, 0.9, 0.35) * 0.9, thud(0.25, 165, 58, 0.07), beat(r, 0.2, 1.3, 0.2) * 0.8), 0.2)), "deck")


@sound(NAME + "r", "ult")
def r_(r):
    # The crown goes up on one long croak, then four passes from 0.3 s.
    d = 1.6
    passes = mix(*[at(mix(talon(r, 1250 + 130 * i) * 1.15, beat(r, 0.2, 1.1, 0.0) * 0.9, at(thud(0.2, 170, 58, 0.055), 0.05)), 0.28 + 0.2 * i) for i in range(4)])
    return room(r, mix(croak(r, 0.5, 96, 0.88) * 1.15, lock(r, 480) * 0.45, flock(r, d, [(0, 20), (0.3, 48), (1.0, 40), (d, 6)], [(0, 0.5), (0.3, 1), (1.1, 0.8), (d, 0)]) * 1.0, passes, at(burst(r, 0.6, 120, 44, 0.14), 0.3) * 0.6), "hangar", 0.16)


@sound(NAME + "passive_flock_pop", "hit")
def flock_pop(r):
    return room(r, mix(thud(0.25, 180, 60, 0.06), smack(r, 0.05, 500, 5200, 0.012), beat(r, 0.16, 1.1, 0.0) * 1.1, flock(r, 0.4, 44, [(0, 1), (0.4, 0)]) * 0.9, at(croak(r, 0.16, 170), 0.06) * 0.6), "deck")


@sound(NAME + "reset", "soft")
def reset(r):
    return room(r, mix(lock(r, 700), at(flock(r, 0.4, 22, [(0, 0.4), (0.4, 0)]), 0.12) * 0.8, at(croak(r, 0.15, 165), 0.2) * 0.45), "deck")


@sound(NAME + "fall", "land")
def fall(r):
    # She bursts into feathers from 0.3 s. Her crown hits the deck at 0.98 s, rolls a full circle and tips flat at 1.5 s.
    d = 0.95
    crown = mix(*[at(strike(r, "steel", f, 0.35, 0.7, 0.35), t) * a for f, t, a in ((1480, 0.0, 1.0), (1390, 0.16, 0.5), (1520, 0.29, 0.42), (1440, 0.39, 0.4), (1500, 0.46, 0.42), (1460, 0.50, 0.36), (1490, 0.53, 0.3))])
    return room(r, mix(flock(r, d, [(0, 34), (d, 14)], [(0, 1), (d, 0.4)]) * 1.1, croak(r, 0.42, 92, 0.85) * 0.55, at(mix(cloth(r, 0.35, 0.8) * 1.2, beat(r, 0.3, 1.8, 0.4) * 1.2), 0.3), at(thud(0.2, 150, 70, 0.05) * 0.7, 0.98), at(crown, 0.98) * 0.6, at(flock(r, 0.45, 12, [(0, 0.7), (0.45, 0)]), 1.6) * 0.6), "cave", 0.16)
