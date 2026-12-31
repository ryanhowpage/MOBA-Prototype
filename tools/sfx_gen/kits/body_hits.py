"""A Voyager's body taking a blow, by what it is made of (Audio.BODY_HITS says
who is what; the rest wear a suit and play hit_champion). All of them share
the weight and the slap of hit_champion, so a hit on a Voyager is always
recognized; only what the body answers with changes."""
from build import sound
from studio import *


def blow(r, f, weight=1.0):
    weight *= r.uniform(0.7, 1.25)
    return mix(thump(0.18, 185 * f, 70 * f, 0.045) * weight, smack(r, 0.05, 500, 5200, 0.01) * r.uniform(0.35, 0.7)) * 0.75


@sound("hits/hull", "hit", 5)
def hull(r):  # thick plate with a hollow behind it
    f = r.uniform(0.84, 1.17)
    return vary(r, room(r, mix(blow(r, f * 0.85, 1.1), strike(r, "plate", 175 * f, 0.32, 0.7, 0.6) * 1.2, strike(r, "iron", 410 * f, 0.14, 0.7, 0.15) * 0.4), "tight", 0.12), r.integers(2))


@sound("hits/frame", "hit", 5)
def frame(r):  # thin tin and small parts that rattle
    f = r.uniform(0.84, 1.17)
    loose = scatter(r, 0.1, 60, lambda q: strike(q, "steel", q.uniform(1100, 2100), 0.05, 0.6, 0.05), [(0, 1), (0.1, 0.2)])
    return vary(r, room(r, mix(blow(r, f * 1.15, 0.85), strike(r, "plate", 520 * f, 0.16, 0.8, 0.25) * 0.9, at(loose, 0.015) * 1.1), "tight", 0.1), r.integers(2))


@sound("hits/ice", "hit", 5)
def ice(r):  # a crack runs through it and chips come off
    f = r.uniform(0.84, 1.17)
    return vary(r, room(r, mix(blow(r, f), ice_crack(r, 0.14, 1250 * f, 0.9, 7) * 1.1, strike(r, "ice", 520 * f, 0.2, 0.7, 0.4) * 0.8), "tight", 0.12), r.integers(2))


@sound("hits/stone", "hit", 5)
def stone(r):  # a dull knock, and grit
    f = r.uniform(0.84, 1.17)
    return vary(r, room(r, mix(blow(r, f * 0.8, 1.2), strike(r, "stone", 260 * f, 0.18, 0.8, 1.6) * 0.9, at(rubble(r, 0.15, 620 * f), 0.02) * 1.0), "tight", 0.1), r.integers(2))


@sound("hits/glass", "hit", 5)
def glass(r):  # thick crystal: a short clink that is stopped by the body
    f = r.uniform(0.84, 1.17)
    return vary(r, room(r, mix(blow(r, f), strike(r, "glass", 640 * f, 0.18, 0.7, 0.14) * 1.0, at(shards(r, 0.14, 50, 2300 * f, None, 0.4, "glass"), 0.015) * 0.7), "tight", 0.12), r.integers(2))


@sound("hits/energy", "hit", 5)
def energy(r):  # nothing solid: the blow sinks in and the field buzzes back
    f = r.uniform(0.84, 1.17)
    return vary(r, room(r, mix(blow(r, f, 1.0), plasma(r, 0.17, 125 * f, 0.8, [(0, 0.3), (0.03, 1), (0.17, 0)], 16) * 1.3, at(arc(r, 0.08, 0.3, [(0, 1), (0.08, 0)]), 0.02) * 0.8), "tight", 0.12), r.integers(2))


@sound("hits/cloth", "hit", 5)
def soft(r):  # canvas, rope and leaves: a thud with no ring in it
    f = r.uniform(0.84, 1.17)
    return vary(r, room(r, mix(blow(r, f, 1.15), cloth(r, 0.18, 1.0) * 1.8, lp(smack(r, 0.07, 180, 1500, 0.02), 1400) * 0.7), "tight", 0.08), r.integers(2))
