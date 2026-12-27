"""Vigil: hull plate on one arm and violet glass where the other used to be.
Plate rings dull and square; the glass creaks as it grows and is thick as a
porthole when it breaks."""
from build import sound
from studio import *


def plate(r, f=210, d=0.6, ring=0.5):
    """Her shield: a square of hull."""
    return mix(strike(r, "plate", f, d, 0.8, ring), strike(r, "iron", f * 1.7, d * 0.7, 0.7, ring * 0.3) * 0.4, thud(0.2, 150, 65, 0.05) * 0.6)


def porthole(r, f=520, d=0.6, ring=0.35):
    """Her signature: thick glass, struck."""
    return mix(strike(r, "glass", f, d, 0.75, ring, 0.02), strike(r, "stone", f * 0.62, d * 0.4, 0.8, 1.2) * 0.6, strike(r, "glass", f * 1.89, d * 0.6, 0.8, ring * 0.4, 0.02) * 0.4)


def creep(r, d, amp=None, f=60):
    """The glass growing: it groans and ticks like a window in deep cold."""
    a = amp or [(0, 0.2), (d * 0.7, 1), (d, 0)]
    return mix(groan(r, d, f, 0.6, a, (430, 980, 2100)) * 0.9, scatter(r, d, 45, lambda q: strike(q, "glass", q.uniform(900, 2600), 0.08, 0.95, 0.2), a, 0.6) * 0.5)


def smash(r, d=0.6, f=1100, big=1.0):
    return mix(ice_crack(r, 0.1, 900 / big, 1.2, 8) * 0.7, shards(r, d, [(0, 120), (d * 0.3, 45), (d, 5)], f, None, 0.6, "glass") * 1.1, scatter(r, d * 0.6, [(0, 40), (d * 0.6, 6)], lambda q: strike(q, "stone", q.uniform(400, 1000), 0.08, 0.9, 1.0)) * 0.6)


def nebula(r, d, amp=None):
    """What comes in through the breach."""
    x = gas(r, d, 1300, 0.8, None, 0.5) * 0.4 + sweep_filter(pink(r, d), 420 * slow(r, d, 5, 0.6, 1.8), 1.6) * 1.5
    return x * (line(d, *amp) if amp else bell(d, 0.3, 1.0))


@sound("attacks/vigil", "attack", 3)
def attack(r):
    f = r.uniform(0.93, 1.08)
    return room(r, mix(whoosh(r, 0.12, 260, 1200, 0.7) * 0.6, at(mix(porthole(r, 480 * f, 0.28, 0.14), thud(0.22, 165, 58, 0.055) * 1.1, smack(r, 0.04, 400, 4500, 0.01), shards(r, 0.18, None, 1800, None, 0.4, "glass") * 0.5), 0.025)), "deck")


@sound("champions/vigil_q")
def close_the_gap(r):
    # In behind the plate: boots, a wall of air, and the shield humming.
    return room(r, mix(thud(0.2, 145, 60, 0.05), strike(r, "plate", 260, 0.35, 0.6, 0.35) * 0.5, whoosh(r, 0.42, 180, 1150, 0.45, 0.9, 0.9) * 1.3, groan(r, 0.35, 85, 0.5, None, (210, 520, 1100)) * 0.5, *[at(thud(0.12, 150, 75, 0.03), 0.07 + 0.07 * i) * 0.5 for i in range(2)]), "deck")


@sound("champions/vigil_q_land", "land")
def close_the_gap_land(r):
    return room(r, mix(plate(r, 190, 0.8, 0.6), burst(r, 0.6, 145, 46, 0.13), smack(r, 0.06, 350, 5000, 0.013), rubble(r, 0.5, 380) * 0.8, porthole(r, 440, 0.4, 0.2) * 0.4), "deck")


@sound("champions/vigil_w")
def breakwater(r):
    # The crystal fist clangs into the face of the shield and swells.
    return room(r, mix(whoosh(r, 0.06, 300, 1300, 0.8) * 0.5, at(mix(plate(r, 220, 1.1, 0.9), porthole(r, 560, 0.8, 0.4) * 0.8, smack(r, 0.05, 600, 7000, 0.009)), 0.045), at(creep(r, 0.75), 0.12) * 0.7), "deck")


@sound("champions/vigil_w_impact", "hit", 2)
def breakwater_hit(r):
    # The wave breaks over them.
    return room(r, mix(thud(0.35, 160, 48, 0.09) * 1.1, smack(r, 0.06, 350, 5500, 0.013), porthole(r, 420, 0.4, 0.2), smash(r, 0.55, 1300), at(nebula(r, 0.4, [(0, 1), (0.4, 0)]), 0.03) * 0.4), "deck")


@sound("champions/vigil_e")
def shard_lash(r):
    # The arm lets go of a spear of itself on a chain of glass.
    links = scatter(r, 0.35, [(0, 90), (0.35, 40)], lambda q: strike(q, "glass", q.uniform(900, 2000), 0.07, 0.9, 0.16), None, 0.4) * 0.7
    return room(r, mix(ice_crack(r, 0.06, 1000, 1.2, 5) * 0.9, porthole(r, 620, 0.3, 0.14) * 0.6, thud(0.16, 170, 80, 0.04) * 0.8, at(whoosh(r, 0.32, 350, 2700, 0.25, 1.5, 0.5), 0.02) * 1.2, at(links, 0.04)), "deck")


@sound("champions/vigil_e_impact", "hit", 2)
def shard_lash_hit(r):
    # The spear goes in, and the glass takes hold of the feet.
    return room(r, mix(thud(0.24, 170, 60, 0.06), smack(r, 0.05, 700, 7000, 0.009), porthole(r, 700, 0.3, 0.14), at(scatter(r, 0.35, [(0, 40), (0.35, 160)], lambda q: strike(q, "glass", q.uniform(1000, 2700), 0.06, 0.9, 0.14), [(0, 0.3), (0.3, 1), (0.35, 0.6)], 0.4) * 0.6, 0.05), at(porthole(r, 480, 0.35, 0.16), 0.38) * 0.4), "deck")


@sound("champions/vigil_r", "ult")
def let_it_take_me(r):
    # She stops holding it back: glass breaks out of the deck all round and the nebula pours in.
    d = 2.4
    up = mix(*[at(mix(porthole(r, f, 0.7, 0.35), ice_crack(r, 0.07, 800, 1.4, 5) * 0.6, thud(0.2, 140, 55, 0.05) * 0.7), t) for f, t in ((330, 0.09), (392, 0.2), (466, 0.3), (554, 0.38), (740, 0.45))])
    return room(r, mix(burst(r, 1.0, 120, 36, 0.24), creep(r, 0.6, [(0, 0.8), (0.5, 1), (0.6, 0)], 75) * 0.9, up * 0.75, at(nebula(r, d, [(0, 0), (0.3, 1), (1.0, 0.7), (d, 0)]), 0.1) * 1.0, at(swell(r, 1.8, [82.4, 123.5, 311.1], [(0, 0), (0.4, 1), (1.8, 0)], 900), 0.3) * 0.8, at(smash(r, 0.8, 1200, 1.3), 0.46) * 0.6), "hangar", 0.2)


@sound("champions/vigil_passive_spellblade", -17.0)
def fixation(r):
    # The glass creeps another inch.
    return room(r, mix(creep(r, 0.45, None, 70), at(porthole(r, 830, 0.4, 0.2), 0.32) * 0.4), "tight")


@sound("champions/vigil_passive_spellblade_hit", "land")
def fixation_hit(r):
    # The arm goes in and breaks off, and what it took flows back to her.
    back = mix(nebula(r, 0.5)[::-1] * 0.5, swell(r, 0.5, [207.7, 311.1], None, 1200) * 0.5)
    return room(r, mix(thud(0.36, 165, 46, 0.09) * 1.1, smack(r, 0.06, 400, 6000, 0.012), porthole(r, 370, 0.5, 0.25), smash(r, 0.5, 1500), at(back, 0.14)), "deck")


@sound("champions/vigil_fall", "land")
def fall(r):
    # The fist cracks off, she goes down at 1.0 s and the shield spins flat on the deck.
    wob = mix(*[at(strike(r, "plate", 330 * 1.03 ** i, 0.16, 0.7, 0.25), 1.12 + sum(0.13 * 0.8 ** k for k in range(i))) * (0.5 * 0.86 ** i) for i in range(8)])
    return room(r, mix(creep(r, 0.5, None, 80) * 0.6, at(mix(ice_crack(r, 0.1, 800, 1.3, 8), porthole(r, 440, 0.4, 0.2)), 0.42) * 0.7, at(porthole(r, 380, 0.3, 0.15), 0.8) * 0.5, at(mix(burst(r, 0.5, 120, 44, 0.12), plate(r, 180, 0.6, 0.4) * 0.8, smash(r, 0.6, 1100) * 0.6), 0.99), wob), "cave", 0.18)
