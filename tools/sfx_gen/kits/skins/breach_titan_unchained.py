"""Titan Unchained (Breach): chains dragging, chains snapping, and a bronze
gong inside him that only wakes as he gets free."""
from kits.skins._myths import *
from kits.skins._fire_rock import stone, tumble

ID = "skins/breach_titan_unchained_"


def fist(r, k):
    """A stone fist. In the last form the heart rings with every blow."""
    return mix(stone(r, 190, 1.2), thud(0.3, 165, 48, 0.075) * 1.2, smack(r, 0.05, 400, 4800, 0.01), gong(r, 196, 0.5, 0.5) * (0.0, 0.0, 0.25, 0.7)[k])


@grows(ID + "attack", "attack", 3, (1, 3))
def attack(r, k):
    f = r.uniform(0.94, 1.07)
    return room(r, mix(whoosh(r, 0.13, 120, 560, 0.8, 1.0, 0.8) * 0.7, link(r, 330 * f, 0.2) * (0.0, 0.7, 0.5, 0.35)[k], at(fist(r, k), 0.035)), "deck")


@grows(ID + "q")
def charge(r, k):
    # He throws himself forward and the chains come tight, then run out behind him.
    tight = mix(*[at(link(r, 250 * 1.12 ** i, 0.25), 0.03 + 0.028 * i) for i in range(2 + k)])
    return room(r, mix(tight, at(drag(r, 0.5, [(0, 1), (0.3, 0.8), (0.5, 0)], 300, 16 + 6 * k), 0.06) * 0.9, whoosh(r, 0.5, 130, 760, 0.4, 0.9, 0.9), at(snap(r, 0.7), 0.1) if k > 1 else thud(0.2, 160, 60, 0.05), at(gong(r, 147, 0.6, 0.5), 0.09) * (0.0, 0.0, 0.0, 0.6)[k]), "deck")


@grows(ID + "q_land", "land", 1, (1, 3))
def charge_land(r, k):
    return room(r, mix(fist(r, k) * 1.2, burst(r, 0.6, 122, 38, 0.17), at(tumble(r, 0.5, 10 + 3 * k, 250), 0.03) * 0.8, snap(r, 0.8), at(gong(r, 130.8, 0.9, 0.6), 0.01) * (0.0, 0.0, 0.0, 0.8)[k]), "deck", 0.16)


@grows(ID + "w", "cast", 1, (1, 2, 3))
def stomp(r, k):
    # Both fists down at 0.05 s; the floor cracks outward in rings.
    rings = mix(*[at(mix(*[at(stone(r, 230 * r.uniform(0.85, 1.4)), r.uniform(0, 0.03)) for _ in range(3 + k)]), 0.08 + 0.085 * i) * (0.7 - 0.17 * i) for i in range(3)])
    return room(r, mix(link(r, 280, 0.2) * 0.6, at(mix(burst(r, 0.65, 120, 36, 0.17) * 1.2, fist(r, k)), 0.05), rings, at(drag(r, 0.35, [(0, 1), (0.35, 0)], 330, 26), 0.12) * 0.5, at(gong(r, 98, 0.9, 0.6), 0.05) * (0.0, 0.0, 0.35, 0.8)[k]), "deck")


@grows(ID + "e", "cast", 1, (1, 3))
def wrap(r, k):
    # Chains whip round him, turn on turn, and pull tight at 0.22 s.
    turns = mix(*[at(link(r, 240 * 1.08 ** i, 0.24), 0.02 + 0.027 * i) * (0.55 + 0.06 * i) for i in range(8)])
    return room(r, mix(drag(r, 0.26, [(0, 0.5), (0.2, 1), (0.26, 0)], 340, 34) * 0.7, turns, whoosh(r, 0.22, 190, 800, 0.8) * 0.6, at(mix(link(r, 170, 0.6), thud(0.3, 140, 48, 0.08)), 0.23) * 1.1, at(gong(r, 146.8, 0.75, 0.4), 0.24) * (0.0, 0.3, 0.3, 0.8)[k]), "deck")


@grows(ID + "r", "ult", 1, (1, 3))
def unchained(r, k):
    # A pull, and every chain on him goes at once; then he runs.
    d = 0.85
    strain = mix(groan(r, 0.14, glide(0.14, 60, 150), 0.9, [(0, 0.4), (0.14, 1)], (260, 700, 1500)), drag(r, 0.12, [(0, 0.4), (0.12, 1)], 260, 40) * 0.6)
    breaks = mix(*[at(snap(r, 0.9 - 0.12 * i, 420 * r.uniform(0.8, 1.3)), 0.1 + 0.045 * i) for i in range(3 + k)])
    run = mix(*[at(mix(thud(0.2, 150, 52, 0.05), stone(r, 210)), 0.24 + 0.15 * i) * (0.9 - 0.1 * i) for i in range(4)])
    return room(r, mix(strain * 0.8, breaks, run, whoosh(r, d, 130, 860, 0.5, 0.8, 1.0), at(drag(r, 0.6, [(0, 1), (0.6, 0)], 300, 24), 0.2) * 0.6, at(gong(r, 110, 1.0, 0.7, 0.3 * (k > 2)), 0.1) * (0.0, 0.45, 0.45, 0.95)[k]), "hangar", 0.14)


@grows(ID + "r_land", "ult_land")
def unchained_land(r, k):
    # The blow, the floor coming up, and the gong.
    return room(r, mix(burst(r, 1.0, 118, 32, 0.28) * 1.4, smack(r, 0.09, 300, 7000, 0.017), fist(r, 1) * 1.2, at(tumble(r, 0.8, 16 + 6 * k, 215, 1.0, 0.4), 0.05), *[at(snap(r, 0.55, 380 * r.uniform(0.8, 1.4)), 0.03 + 0.06 * i) for i in range(k)], at(gong(r, 98 if k < 3 else 82.4, 1.2, 0.5 + 0.12 * k, 0.12 * k), 0.015) * (0.0, 0.6, 0.85, 1.15)[k]), "hangar", 0.16)


@grows(ID + "passive", "soft", 1, (1, 3))
def momentum(r, k):
    return room(r, mix(link(r, 260, 0.3), at(link(r, 330, 0.25), 0.055) * 0.7, at(gong(r, 220, 0.4, 0.4), 0.05) * (0.0, 0.0, 0.0, 0.6)[k]), "tight")


@sound(ID + "fall", "land")
def fall(r):
    # The light in him goes out. His knee cracks the floor at 0.70 s, the cuffs lock at 1.07 s,
    # his head goes down at 1.26 s and the chain ends drop last, from 1.55 s.
    dim = mix(gong(r, 98, 1.1, 0.4) * 0.45, drag(r, 0.6, [(0, 0.2), (0.6, 1)], 300, 14) * 0.35)
    knee = mix(burst(r, 0.5, 116, 38, 0.15), stone(r, 150, 1.4), tumble(r, 0.35, 10, 240) * 0.6)
    lock = mix(link(r, 230, 0.35), at(link(r, 270, 0.3), 0.02), strike(r, "steel", 640, 0.3, 0.9, 0.1) * 0.5)
    ends = mix(*[at(link(r, 280 + 40 * i, 0.22, 0.75 - 0.12 * i), 1.55 + t) for i, t in enumerate((0, 0.09, 0.16, 0.21))], at(tumble(r, 0.35, 12, 260), 1.6) * 0.6)
    return room(r, mix(dim, at(knee, 0.70) * 1.3, at(lock, 1.07) * 0.8, at(mix(stone(r, 210, 0.8), thud(0.2, 130, 52, 0.05) * 0.6), 1.26) * 0.8, ends), "deck")
