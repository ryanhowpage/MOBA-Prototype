"""Owl Strike, Drogue's Deep Space skin: an owl makes no noise at all, until
it does."""
from build import sound
from studio import *
from kits.skins._night import *

NAME = "skins/drogue_owl_strike_"


def grip(r, f=1150):
    """Four talons closing in one place."""
    return mix(*[at(mix(strike(r, "wood", f * r.uniform(0.8, 1.25), 0.07, 0.95, 0.5), smack(r, 0.025, 1200, 7500, 0.005) * 0.7), 0.009 * i) for i in range(4)], thud(0.18, 175, 68, 0.045) * 0.9)


def moon(r, d=0.8, f=659.3):
    """Cold light with almost no sound in it."""
    return mix(harp(r, f, d) * 0.6, harp(r, f * 1.5, d) * 0.35)


@sound(NAME + "attack", "attack", 3)
def attack(r):
    return room(r, mix(beat(r, 0.13, 1.1, 1.0) * 0.8, at(grip(r, r.uniform(1050, 1300)), 0.035)), "tight")


@sound(NAME + "q")
def q(r):
    # The foot comes down and the talons come up, one after another along the line to 0.19 s.
    row = mix(*[at(mix(strike(r, "stone", 420 + 36 * i, 0.12, 0.9, 0.5), smack(r, 0.03, 700, 6000, 0.007) * 0.8), 0.015 + 0.025 * i) * (0.5 + 0.07 * i) for i in range(7)])
    return room(r, mix(beat(r, 0.16, 1.4, 0.9), row * 0.9, at(mix(grip(r, 950) * 1.2, burst(r, 0.3, 150, 54, 0.08) * 0.6, rubble(r, 0.3, 600) * 0.5), 0.19)), "deck")


@sound(NAME + "q_impact", "hit", 2)
def q_impact(r):
    return room(r, mix(grip(r, 1250), thud(0.24, 185, 62, 0.06), at(beat(r, 0.12, 0.8, 0.7), 0.02) * 0.5), "tight")


@sound(NAME + "w")
def w(r):
    # One soft burst of feathers, and then every other sound goes out of the air.
    d = 0.85
    out = sweep_filter(pink(r, d), glide(d, 2600, 140, 0.7), 0.8, "lp") * line(d, (0, 0), (0.05, 1), (0.5, 0.45), (d, 0)) * 1.7
    return room(r, mix(beat(r, 0.2, 1.5, 0.6) * 1.3, dust(r, 0.5, [(0, 1), (0.5, 0)], 2400) * 0.7, out, at(moon(r, 0.9), 0.08) * 0.5), "deck", 0.1)


@sound(NAME + "passive_blackout_hit", "soft")
def blackout_hit(r):
    return room(r, mix(beat(r, 0.14, 1.0, 0.8), at(harp(r, 880, 0.35), 0.02) * 0.35, grip(r, 1400) * 0.35), "tight")


@sound(NAME + "e")
def e(r):
    # The wings open once and are gone. Nothing follows them.
    return room(r, mix(beat(r, 0.24, 1.9, 0.7) * 1.4, thud(0.2, 130, 58, 0.06) * 0.6, at(whoosh(r, 0.4, 260, 1100, 0.3, 1.0, 0.7), 0.06) * 0.8, at(dust(r, 0.35, [(0, 0.8), (0.35, 0)], 2200), 0.08) * 0.4), "deck")


@sound(NAME + "r", "ult")
def r_(r):
    # Two beats and he is up. Then the screech, the only warning anyone gets.
    return room(r, mix(beat(r, 0.28, 2.0, 0.6) * 1.4, thud(0.3, 125, 48, 0.09) * 0.8, at(beat(r, 0.24, 1.8, 0.8), 0.24) * 0.8, at(whoosh(r, 0.7, 500, 220, 0.2, 1.0, 0.8), 0.1) * 0.6, at(screech(r, 0.62, 1500), 0.52) * 1.0), "hangar", 0.26)


@sound(NAME + "land", "ult_land")
def land(r):
    # Talons first, and then the wings settle.
    return room(r, mix(burst(r, 0.95, 130, 34, 0.22) * 1.3, grip(r, 820) * 1.3, strike(r, "stone", 190, 0.5, 0.95, 1.4) * 0.8, smack(r, 0.08, 300, 6500, 0.016), at(rubble(r, 0.7, 380), 0.03) * 0.8, at(beat(r, 0.3, 2.0, 0.6), 0.12) * 1.1, at(screech(r, 0.22, 1750), 0.0) * 0.35, at(dust(r, 0.6, [(0, 1), (0.6, 0)], 1800), 0.15) * 0.4), "hangar", 0.18)


@sound(NAME + "passive_ready", "soft")
def passive_ready(r):
    return room(r, mix(beat(r, 0.18, 1.2, 1.0) * 0.6, at(moon(r, 0.7, 784), 0.05) * 0.8), "deck", 0.2)


@sound(NAME + "fall", "land")
def fall(r):
    # He tucks, drops like a stone and hits the deck at 0.86 s. One feather lands late, and it is quiet enough to hear.
    return room(r, mix(screech(r, 0.24, 1250) * 0.5, at(whoosh(r, 0.52, 900, 260, 0.7, 1.0, 0.8), 0.34) * 0.7, at(mix(thud(0.42, 118, 42, 0.12) * 1.4, smack(r, 0.06, 250, 2600, 0.014), beat(r, 0.3, 1.8, 0.7) * 1.1, cloth(r, 0.3, 0.9) * 0.7), 0.86), at(moon(r, 0.9, 587.3), 1.15) * 0.45, at(mix(bp(white(r, 0.05), 900, 4200) * bell(0.05, 0.3, 1.5), strike(r, "glass", 1760, 0.3, 0.2, 0.2) * 0.12), 1.57) * 0.5), "cave", 0.2)
