"""Swamp Thing (Goobler): frogs, mud and a banjo two miles away. The bullfrog answers whenever he calls the Pickler."""
from build import sound
from kits.skins._dig import *
from kits.skins._sea import bubbles, splash, wash, under, bloop
from studio import *

NAME = "skins/goobler_swamp_thing_"
## The banjo's roll, in G.
G = [392.0, 493.9, 587.3, 392.0, 784.0]


def reeds(r, d, amp=None):
    """Dry stalks brushing past each other."""
    return hp(pink(r, d), 1800) * slow(r, d, 34, 0.1, 1.0) * (line(d, *amp) if amp else bell(d, 0.4, 1.0)) * 1.5


@sound(NAME + "attack", "attack", 3)
def attack(r):
    # A wet vine flung out, reeds shaking after it.
    flick = mix(whoosh(r, 0.2, 260, 1500 * r.uniform(0.9, 1.1), 0.4) * 0.8, mud(r, 0.16, 0.8) * 0.7, thud(0.14, 175, 72, 0.035) * 0.8, smack(r, 0.03, 400, 4000, 0.007) * 0.5)
    return room(r, mix(flick, at(reeds(r, 0.2), 0.03) * 0.5), "tight")


@sound(NAME + "hit", "hit", 2)
def attack_hit(r):
    return room(r, mix(smack(r, 0.06, 300, 3200, 0.014), splash(r, 0.25, 0.7) * 0.8, thud(0.12, 165, 74, 0.03) * 0.8), "tight")


@sound(NAME + "q")
def skip(r):
    # A croak, a crouch in the mud, and at 0.25 s it goes over the water like a flat stone.
    hops = mix(*[at(splash(r, 0.3, 0.8 - 0.12 * i), 0.13 * i) * (0.9 - 0.18 * i) for i in range(4)])
    return room(r, mix(croak(r, 104, 0.2) * 1.0, mud(r, 0.26) * 0.8, at(mix(whoosh(r, 0.42, 280, 1500, 0.45) * 0.8, thud(0.25, 140, 52, 0.07), hops), 0.25) * 1.1), "deck")


@sound(NAME + "w")
def fireflies(r):
    # Vines pull up out of the mud, the frogs start up all round, and far off someone has a banjo.
    vines = mix(*[at(mix(creak(r, 0.26, 70 + 8 * i, 120, None) * 0.5, mud(r, 0.2, 0.9) * 0.5), 0.02 + 0.09 * i) * (1 - 0.13 * i) for i in range(4)])
    frogs = mix(*[at(peep(r, float(r.choice([1950, 2300, 2600])), 0.05), 0.25 + 0.075 * i) for i in range(10)])
    far = lp(banjo(r, G, 0.1), 2600)
    return room(r, mix(croak(r, 98, 0.22), vines, reeds(r, 0.8) * 0.7, frogs * 0.8, at(far, 0.3) * 0.9), "deck", 0.2)


@sound(NAME + "e")
def pads(r):
    # It paddles home, and lily pads slap down one on the next.
    pad = lambda: mix(smack(r, 0.05, 250, 2200, 0.013), bloop(r, r.uniform(260, 420), 0.09, 0.7) * 0.6)
    return room(r, mix(croak(r, 122, 0.18, 0.8) * 0.7, wash(r, 0.6, None, 260, 1700, 0.35), *[at(pad(), 0.12 + 0.065 * i) * (0.5 + 0.06 * i) for i in range(7)], bubbles(r, 0.6, 20, 420) * 0.5), "deck")


@sound(NAME + "r", "ult")
def bog(r):
    # The water draws in for 0.4 s; then the bog stands up, roots groaning, with something very large croaking in it.
    pull = mix(under(suck(r, 0.4, 100, 900, 1.8), 1000), bubbles(r, 0.4, [(0, 12), (0.4, 60)], 340) * 0.8)
    big = mix(croak(r, 58, 0.75, 1.12) * 1.5, croak(r, 87, 0.7, 1.12) * 0.8)
    rise = mix(burst(r, 1.2, 95, 32, 0.32), splash(r, 1.0, 1.9) * 1.1, wash(r, 1.4, [(0, 0), (0.2, 1), (1.4, 0)], 150, 1300, 0.3) * 0.8)
    roots = mix(creak(r, 0.8, 44, 72) * 0.9, at(creak(r, 0.7, 60, 38), 0.4) * 0.6, reeds(r, 1.1) * 0.6)
    frogs = mix(*[at(peep(r, float(r.choice([1950, 2300, 2600])), 0.05), 0.9 + 0.08 * i) for i in range(9)])
    return cut(room(r, mix(pull, at(rise, 0.4), at(big, 0.5), at(roots, 0.45), frogs * 0.6), "hangar", 0.18), 2.4, 0.5)


@sound(NAME + "passive", "soft")
def agree(r):
    return room(r, mix(croak(r, 110, 0.16), at(croak(r, 132, 0.15), 0.18) * 0.9, bubbles(r, 0.3, 14, 480) * 0.3), "tight")


@sound(NAME + "passive_bonus_damage", "soft")
def snap(r):
    # A vine cinches, and the frog leaves.
    return room(r, mix(whoosh(r, 0.16, 300, 1300, 0.85) * 0.6, at(mix(mud(r, 0.16, 0.9), splash(r, 0.35, 0.9) * 0.8, thud(0.22, 165, 58, 0.06)), 0.12), at(peep(r, 1500, 0.09), 0.3) * 0.9), "deck")


@sound(NAME + "death")
def last_croak(r):
    d = 0.8
    return room(r, mix(croak(r, 96, 0.3, 0.75), at(croak(r, 74, 0.4, 0.6), 0.36) * 0.8, bubbles(r, d, [(0, 8), (d, 24)], 340) * 0.7), "deck", 0.2)


@sound(NAME + "fall", "land")
def melt(r):
    # He runs down into a puddle over a second, flat by 1.1 s; the lily opens at 1.3, then two notes from the banjo.
    run = mix(*[at(mud(r, 0.3, 1.1 + 0.1 * i), 0.05 + 0.2 * i) * (0.6 + 0.06 * i) for i in range(5)])
    flat = mix(splash(r, 0.7, 1.4), thud(0.35, 115, 48, 0.1), mud(r, 0.35, 1.5) * 0.6)
    return cut(room(r, mix(run, reeds(r, 0.9) * 0.6, bubbles(r, 1.3, 20, 380) * 0.6, at(flat, 1.02) * 1.8, at(bloop(r, 640, 0.12), 1.3) * 0.7, at(lp(banjo(r, [392.0, 293.7], 0.16), 2400), 1.52) * 0.6), "deck", 0.2), 2.1, 0.3)
