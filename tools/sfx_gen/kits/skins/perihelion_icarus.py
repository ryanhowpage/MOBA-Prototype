"""Icarus (Perihelion): wings beating, wax hissing, and a roar like the sun
that is louder each time she flies closer to it."""
from kits.skins._myths import *

ID = "skins/perihelion_icarus_"


def beats(r, times, size=1.0, wax=0.0):
    return mix(*[at(wing(r, 0.2, size * r.uniform(0.95, 1.05), wax), t) for t in times])


def fist(r, k=1.0):
    return mix(thud(0.26, 180, 54, 0.075) * 1.3, smack(r, 0.05, 400, 3900, 0.012), strike(r, "bell", 349, 0.35, 0.8, 0.06) * 0.6, strike(r, "stone", 190, 0.1, 0.7, 1.4) * 0.4) * k


@grows(ID + "attack", "attack", 3, (1, 3))
def attack(r, k):
    f = r.uniform(0.95, 1.06)
    return room(r, mix(wing(r, 0.16, 0.8 * f) * 0.9, at(fist(r), 0.035), at(hiss(r, 0.24, [(0, 1), (0.24, 0)]), 0.04) * 0.45, at(ignite(r, 0.25, 0.8), 0.035) * (0, 0, 0, 0.8)[k]), "tight", 0.16)


@grows(ID + "q")
def swoop(r, k):
    # One hard beat, a glide in, and the wings snap open at 0.2 s.
    return room(r, mix(wing(r, 0.24, 1.3) * 1.2, whoosh(r, 0.5, 240, 1500, 0.4, 1.0, 0.7), at(beats(r, (0.0, 0.11), 0.9), 0.17) * 0.9, at(hiss(r, 0.45), 0.08) * (0, 0.4, 0.55, 0.6)[k], at(sun(r, 0.6, 110), 0.03) * (0, 0.0, 0.4, 0.85)[k]), "deck")


@grows(ID + "q_impact", "hit", 2, (1,))
def swoop_hit(r, k):
    return room(r, mix(fist(r, 1.1), at(ignite(r, 0.3, 0.8), 0.01) * 0.7, at(hiss(r, 0.3), 0.02) * 0.5), "deck")


@grows(ID + "w", "cast", 1, (1, 3))
def flare(r, k):
    # The wings open feather by feather, and the sun comes through them.
    fan = mix(*[at(bp(white(r, 0.05), 900 + 260 * i, 4200 + 400 * i) * bell(0.05, 0.4, 1.5) * 1.6, 0.012 + 0.018 * i) for i in range(6)])
    return room(r, mix(fan, wing(r, 0.26, 1.4), at(ignite(r, 0.5, 1.3), 0.04), at(sun(r, 1.0, 98, [(0, 0), (0.14, 1), (0.5, 0.6), (1.0, 0)]), 0.03) * (0, 0.7, 0.8, 1.2)[k], at(hiss(r, 0.8), 0.1) * 0.6), "deck")


@grows(ID + "e", "cast", 1, (1, 3))
def climb(r, k):
    # Three beats, up and away into cooler air.
    d = 0.7
    cool = sweep_filter(white(r, d), glide(d, 3600, 1100), 1.6) * line(d, (0, 0), (0.12, 0.9), (d, 0))
    lift = mix(*[at(lyre(r, f, 0.55, 0.5), 0.09 + 0.07 * i) for i, f in enumerate((587.3, 740, 880, 1174.7)[:2 + k])])
    return room(r, mix(thud(0.18, 200, 84, 0.045) * 0.8, beats(r, (0.0, 0.15, 0.31), 1.1), at(cool, 0.04) * 0.8, lift * 0.5, at(hiss(r, 0.4), 0.05) * 0.35), "deck")


@grows(ID + "r", "ult")
def sun_ring(r, k):
    # She catches the target (0.07 s) and beats once round it; the ring of fire shuts at 0.43 s.
    d = 1.35
    round_ = 0.62 + 0.38 * np.sin(2 * np.pi * np.cumsum(line(d, (0, 2.8), (0.45, 2.4), (d, 1.2))) / SR - 1.2)
    roar = sun(r, d, 73.4, [(0, 0), (0.1, 0.8), (0.45, 1), (0.8, 0.7), (d, 0)])
    roar = roar[:n_of(d)] * round_[:len(roar)]
    return room(r, mix(at(mix(fist(r), strike(r, "bell", 220, 0.8, 0.8, 0.2) * 0.5), 0.065), beats(r, (0.05, 0.18, 0.31), 1.3), at(roar, 0.04) * (0, 0.7, 0.95, 1.3)[k], at(mix(ignite(r, 0.5, 1.5), burst(r, 0.5, 125, 46, 0.12)), 0.42) * (0, 0.6, 0.8, 1.0)[k], at(hiss(r, 0.7), 0.5) * 0.5), "hangar", 0.14)


@sound(ID + "fall", "land")
def fall(r):
    # The wings fold wrong at 0.26 s, she hits the floor at 0.79 s and bounces at 0.92 s; one wing
    # sinks down by 1.22 s, and feathers land from 1.30 s to 1.56 s.
    fold = mix(wing(r, 0.24, 1.3) * 0.8, strike(r, "wood", 520, 0.12, 0.95, 1.2), at(strike(r, "wood", 610, 0.1, 0.95, 1.0), 0.05) * 0.7)
    body = mix(thud(0.4, 115, 43, 0.12) * 1.4, wing(r, 0.24, 1.4) * 0.8, strike(r, "bell", 220, 0.45, 0.6, 0.1) * 0.35)
    late = mix(*[at(bp(white(r, 0.1), 1400, 5200) * bell(0.1, 0.4, 2.0), 1.26 + 0.087 * i) * (0.4 - 0.06 * i) for i in range(4)])
    return room(r, mix(at(fold, 0.17) * 0.55, whoosh(r, 0.75, 200, 1100, 0.8, 1.0, 0.6) * 0.5, hiss(r, 1.2, [(0, 1), (0.6, 0.5), (1.2, 0)]) * 0.25, sun(r, 0.8, 82, [(0, 0.8), (0.8, 0)]) * 0.3, at(body, 0.79) * 1.3, at(thud(0.2, 135, 60, 0.05), 0.92) * 0.6, at(wing(r, 0.34, 1.5), 0.98) * 0.45, late), "deck")
