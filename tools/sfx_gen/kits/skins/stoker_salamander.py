"""Salamander (Stoker's Deep Space skin): wet stones, a low croak from deep in the
throat, and the furnace answering with one big soft whoosh. The croak comes back
in every ability."""
from build import sound
from kits.stoker import coal
from studio import *

ID = "skins/stoker_salamander_"


def croak(r, d=0.4, f=34, size=1.0, bend=0.75):
    """A throat that rattles: soft knocks close together, through a big wet mouth."""
    x = np.zeros(n_of(d + 0.12))
    t, i = 0.0, 0
    while t < d:
        k = n_of(0.09)
        s = int(t * SR)
        puff = sum(tone(np.full(k, p * r.uniform(0.96, 1.04) / size ** 0.4)) * decay(0.09, 0.022 * w, 0.0015) * a for p, a, w in ((215, 1.0, 1.4), (470, 0.75, 1.0), (930, 0.4, 0.7), (1750, 0.16, 0.5)))
        x[s:s + k] += (puff * r.uniform(0.8, 1.0))[: len(x) - s] * np.sin(math.pi * min(1.0, (t + 0.03) / d)) ** 0.6
        t += 1.0 / (f * (1.0 + (bend - 1.0) * t / d)) * r.uniform(0.94, 1.06)
        i += 1
    return drive(x * 1.1, 1.5)


def wet(r, f=300, d=0.25, size=1.0):
    """A wet stone set down: a dull knock with water squeezed out from under it."""
    drip = scatter(r, d, [(0, 50), (d, 6)], lambda q: tone(glide(0.04, q.uniform(500, 900), q.uniform(1000, 1700))) * decay(0.04, 0.009, 0.002), [(0, 1), (d, 0.3)], 0.4) * 0.35
    slap = bp(white(r, 0.09), 500, 3600) * decay(0.09, 0.018, 0.002) * 1.3
    return mix(strike(r, "stone", f / size ** 0.5, 0.2, 0.6, 1.0), thud(0.22, 150 / size ** 0.3, 60, 0.05 * size) * 0.8, slap, at(drip, 0.02))


def breath(r, d=0.7, size=1.0, peak=0.3):
    """The furnace drawing itself up: deep, round, with flame in it."""
    low = sweep_filter(pink(r, d), 120 + 420 * bell(d, peak, 1.4), 1.1) * bell(d, peak, 1.2) * 3.2
    return mix(low, fire(r, d, 0.8 * size, [(0, 0), (d * peak, 1), (d, 0)], 0.9), thud(0.35, 105, 42, 0.12 * size) * 0.5)


def crack(r, f=1500):
    """An eggshell: a few thin dry ticks."""
    return scatter(r, 0.12, [(0, 90), (0.12, 15)], lambda q: strike(q, "stone", f * q.uniform(0.8, 1.9), 0.03, 0.95, 0.4), [(0, 1), (0.12, 0.4)], 0.4)


@sound(ID + "attack", "attack", 3)
def attack(r):
    f = r.uniform(0.92, 1.08)
    return room(r, mix(whoosh(r, 0.24, 200, 950, 0.35) * 0.7, at(wet(r, 340 * f), 0.05), at(strike(r, "plate", 380 * f, 0.25, 0.6, 0.35), 0.05) * 0.4), "tight")


@sound(ID + "q")
def shovel_load(r):
    # The blade goes under the nest's stones, he croaks once, and it catches at 0.2 s.
    d = 0.75
    return room(r, mix(wet(r, 420) * 0.9, at(coal(r, 0.2, [(0, 70), (0.2, 15)], 700), 0.02) * 0.6, at(croak(r, 0.32, 36), 0.06) * 0.9, at(breath(r, d, 0.8, 0.2), 0.18)), "deck")


@sound(ID + "swing", "land", 2)
def loaded_swing(r):
    f = r.uniform(0.96, 1.04)
    return room(r, mix(whoosh(r, 0.42, 130, 800, 0.35, 0.9, 0.9), breath(r, 0.65, 1.3, 0.18) * 1.2, at(wet(r, 230 * f, 0.4, 1.8), 0.05) * 1.1, at(croak(r, 0.22, 42), 0.08) * 0.5), "deck")


@sound(ID + "q_impact", "hit", 2)
def shovel_hit(r):
    return room(r, mix(wet(r, 260 * r.uniform(0.95, 1.05), 0.25, 1.4), smack(r, 0.08, 350, 3800, 0.014), at(ignite(r, 0.22, 0.5), 0.01) * 0.7), "tight")


@sound(ID + "w")
def scatter_eggs(r):
    # Eggs leave the blade at 0.1 s, bounce like wet stones, and the first one cracks.
    lands = mix(*[at(wet(r, r.uniform(380, 620), 0.12, 0.7), t) * a for t, a in ((0.26, 0.9), (0.33, 0.7), (0.39, 0.85), (0.47, 0.5), (0.56, 0.4))])
    return room(r, mix(at(whoosh(r, 0.3, 240, 1200, 0.4), 0.04) * 0.8, croak(r, 0.16, 40) * 0.6, lands, at(crack(r), 0.72) * 0.9, at(breath(r, 0.7, 0.6, 0.35), 0.3) * 0.6), "deck")


@sound(ID + "w_impact", "soft", 2)
def eggs_burn(r):
    return room(r, mix(crack(r, 1300), at(ignite(r, 0.22, 0.4), 0.05) * 0.7, wet(r, 520, 0.12, 0.6) * 0.5), "tight")


@sound(ID + "e")
def full_steam(r):
    # Water on hot stones: one long hiss, a rising double croak and quick wet feet.
    d = 0.95
    hiss = gas(r, d, glide(d, 2200, 3800), 0.8, [(0, 0), (0.04, 1), (0.35, 0.7), (d, 0)], 0.5)
    feet = mix(*[at(wet(r, 560 + 40 * i, 0.1, 0.6), 0.4 + 0.075 * i) * (0.6 - 0.07 * i) for i in range(6)])
    return room(r, mix(hiss, croak(r, 0.2, 34, 1.0, 1.4), at(croak(r, 0.26, 42, 0.9, 1.5), 0.22), feet), "deck")


@sound(ID + "r", "ult")
def burn_the_pile(r):
    # The longest, lowest croak he has; the nest's stones drop into place and it all goes up at 0.45 s.
    stones = mix(*[at(wet(r, r.uniform(170, 260), 0.3, 1.9), 0.07 * i) * 0.7 for i in range(6)])
    up = mix(breath(r, 1.7, 2.4, 0.16) * 1.3, ignite(r, 0.9, 1.8), boom(r, 1.1, 95, 34, 0.3))
    return room(r, mix(croak(r, 0.6, 26, 1.7, 1.3) * 1.2, stones, suck(r, 0.42, 80, 700, 2.0) * 0.6, at(up, 0.45), at(croak(r, 0.5, 24, 2.0), 0.75) * 0.6), "hangar", 0.16)


@sound(ID + "coal", "soft", 2)
def coal_gain(r):
    # A small one comes home: quick feet, a tick of a croak, and in.
    feet = mix(*[at(wet(r, 700 * r.uniform(0.9, 1.1), 0.05, 0.45), 0.05 * i) * 0.6 for i in range(4)])
    return room(r, mix(feet, at(croak(r, 0.09, 62, 0.5), 0.2) * 0.8, at(ignite(r, 0.22, 0.3), 0.22) * 0.6), "tight")


@sound(ID + "fall", "land")
def fall(r):
    # A croak that runs down, the belly on wet stone at 1.0 s, the chin after it, and an egg that rolls.
    down = croak(r, 0.8, 32, 1.4, 0.35)
    roll = mix(*[at(strike(r, "stone", 620 * r.uniform(0.95, 1.05), 0.06, 0.5, 0.8), t) * a for t, a in ((1.12, 0.5), (1.22, 0.42), (1.33, 0.34), (1.45, 0.24), (1.58, 0.15))])
    return room(r, mix(down * 0.8, breath(r, 0.9, 0.7, 0.2) * 0.3, at(mix(wet(r, 170, 0.4, 2.4), thud(0.4, 110, 40, 0.14)), 1.0) * 1.1, at(wet(r, 320, 0.2, 1.0), 1.12) * 0.5, roll), "deck")
