"""Tides Of Time (Roche's Flagship skin): a slow tide, a cello, and stone that
cracks under water. The moon on a string is one plucked line; the ocean gown is
the whole swell."""
from kits.skins._deep_water import *
from studio import *

ID = "roche_tides_of_time"
A, C, D, E, G = 110.0, 130.8, 146.8, 164.8, 196.0


def crack(r, size=1.0):
    """Moonstone splitting under the surface."""
    x = mix(strike(r, "stone", 520 / size, 0.2, 0.95, 1.6), at(strike(r, "stone", 830 / size, 0.15, 0.9, 1.3), 0.03) * 0.6, smack(r, 0.04, 700, 6000, 0.006) * 0.5)
    return mix(x * 0.6, under(x, 1300) * 0.7, thud(0.25, 150 / size, 52, 0.06) * 0.6)


@forms(ID, "attack", "attack", 2, d=0.42)
def attack(r, f):
    return room(r, mix(bloop(r, 420 / f ** 0.3, 0.12, 1.2) * 0.7, crack(r, 0.7 + 0.1 * f) * 0.8, wash(r, 0.35, None, 420, 2400, 0.3) * (0.3 + 0.25 * f)), "deck")


@forms(ID, "q", own=(1, 3), d=(0.95, 0.95, 1.05))
def fracture(r, f):
    # The hand comes down at 0.12 s and the crack runs off along the floor.
    run = scatter(r, 0.6, [(0, 36), (0.6, 10)], lambda q: crack(q, q.uniform(0.6, 1.0)), [(0, 1), (0.6, 0.2)], 0.5)
    return room(r, mix(cello(r, [(0, E), (0.12, A)], 0.9, [(0, 0), (0.08, 1), (0.9, 0)]) * 0.7, at(crack(r, 1.3), 0.12) * 1.1, at(run, 0.14) * 0.5, at(wash(r, 0.7, None, 300, 2100, 0.3), 0.08) * (0.5 + 0.2 * f)), "deck", 0.22)


@forms(ID, "q_impact", "hit", 1, own=(1,), d=0.5)
def fracture_hit(r, f):
    return room(r, mix(crack(r, 1.1), splash(r, 0.4, 0.8) * 0.8), "deck")


@forms(ID, "w", own=(1, 3), d=(1.35, 1.35, 1.5))
def turn(r, f):
    air = cello(r, [(0, A), (0.32, E), (0.7, G)], 1.4, [(0, 0), (0.15, 0.9), (0.8, 0.8), (1.4, 0)])
    low = cello(r, [(0, A / 2)], 1.4, [(0, 0), (0.3, 0.7), (1.4, 0)]) * (0.6 if f == 3 else 0.0)
    return room(r, mix(air * 0.8, low, wash(r, 1.1, None, 240, 1900, 0.4) * 0.9, at(bubbles(r, 0.6, 18, 800), 0.5) * 0.4), "cave", 0.3)


@forms(ID, "e", own=(1, 3), d=(1.0, 1.0, 1.1))
def tidebind(r, f):
    # The wave runs backward to them.
    back = wash(r, 0.7, None, 240, 1900, 0.3)[::-1]
    return room(r, mix(back * 1.0, cello(r, [(0, D), (0.45, A)], 0.95, [(0, 0.2), (0.5, 1), (0.95, 0)]) * 0.75, at(crack(r, 1.0), 0.55) * 0.6, at(splash(r, 0.35, 0.8), 0.55) * (0.3 + 0.15 * f)), "deck", 0.22)


@forms(ID, "r", "ult", own=(1, 2, 3), d=(2.0, 2.1, 2.25))
def limit(r, f):
    # Down at 0.2 s; the ring tears open and the sea comes in under it.
    out = [at(crack(r, 1.9), 0.2) * 1.2, at(mix(*[at(crack(r, r.uniform(0.7, 1.2)), 0.07 * i) for i in range(4)]), 0.3) * 0.5,
           cello(r, [(0, A), (0.2, A / 2), (1.1, C / 2)], 2.2, [(0, 0.3), (0.3, 1), (1.6, 0.7), (2.2, 0)]) * 0.9,
           at(wash(r, 1.8, None, 170, 1700, 0.35), 0.15) * (0.7 + 0.2 * f)]
    if f > 1:
        out.append(at(cello(r, [(0, E), (0.8, G)], 1.7, [(0, 0), (0.5, 0.8), (1.7, 0)]), 0.35) * 0.45)
    if f == 3:
        out.append(at(cello(r, [(0, A * 2), (0.8, C * 2)], 1.6, [(0, 0), (0.7, 0.8), (1.6, 0)]), 0.5) * 0.35)
        out.append(at(boom(r, 1.2, 100, 32, 0.35), 0.2) * 0.8)
    return room(r, mix(*out), "cave", 0.3)


@forms(ID, "passive", -16.0, own=(1,), d=0.35)
def tithe(r, f):
    return room(r, mix(bloop(r, 520, 0.12, 0.9), wash(r, 0.3, None, 500, 2000, 0.3) * 0.5), "tight")


@forms(ID, "fall", "land", own=(1,), d=1.65)
def fall(r, f):
    # Stones drop from 0.35 to 0.74 s, the gown lands as water at 0.5 s and runs out
    # to 1.18 s, and one stone goes on rocking, slower and slower, until 1.55 s.
    stones = mix(*[at(crack(r, x), 0.35 + 0.097 * i) * (0.8 - 0.06 * i) for i, x in enumerate((1.0, 0.8, 1.2, 0.7, 0.9))])
    rock = mix(*[at(strike(r, "stone", 610 if i % 2 else 540, 0.08, 0.7, 1.2), t) * (0.6 - 0.07 * i) for i, t in enumerate((0.84, 0.95, 1.08, 1.22, 1.38, 1.54))])
    water = mix(at(splash(r, 0.7, 1.7), 0.5) * 1.0, at(pour(r, 0.9, [(0, 0.4), (0.25, 1), (0.9, 0)]), 0.29) * 0.5, at(thud(0.35, 130, 48, 0.1), 0.5) * 0.7)
    return room(r, mix(water, stones * 0.6, rock * 0.7, cello(r, [(0, D), (0.5, A), (1.1, A / 2)], 1.6, [(0, 0.2), (0.5, 0.9), (1.6, 0)]) * 0.55), "cave", 0.3)
