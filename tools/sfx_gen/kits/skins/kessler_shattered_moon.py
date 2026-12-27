"""Shattered Moon (Kessler): rock cracking slowly, a deep hum with no source, and thin cold light on top."""
from build import sound
from kits.skins._hills import *
from studio import *

HUM = 49.0  # G; the cold light is the same note and its fifth, far above.


def light(r, d=0.7, f=1568.0, amp=None):
    """Moonlight in a crack: glass so thin it hardly sounds."""
    return shimmer(r, d, [f, f * 1.5, f * 2.0], amp or [(0, 0), (d * 0.2, 1), (d, 0)], 16) * 0.8


def slab(r, f=300, d=0.35):
    """A flake of the moon: dry, brittle, nothing like metal."""
    return mix(strike(r, "stone", f, d, 0.9, 1.5), strike(r, "glass", f * 3.7, d * 0.5, 0.8, 0.12) * 0.25, tick(r, f * 3, 0.05) * 0.5)


def orbiting(r, d, turns=1.9, rate=30, f=600):
    """Rocks coming round and round."""
    belt = scatter(r, d, rate, lambda q: slab(q, f * q.uniform(0.5, 1.8), 0.12), [(0, 0.5), (d * 0.3, 1), (d, 0.2)], 0.5)[:n_of(d)]
    return belt * (0.3 + 0.7 * np.sin(2 * math.pi * turns * tt(d)) ** 2)


@sound("skins/kessler_shattered_moon_attack", "attack", 3)
def attack(r):
    return room(r, mix(slab(r, r.uniform(420, 520), 0.2), whoosh(r, 0.24, 420, 1900, 0.25, 1.5, 0.5) * 1.0, thump(0.14, 190, 90, 0.035) * 0.8, light(r, 0.25) * 0.25), "tight")


@sound("skins/kessler_shattered_moon_hit", "hit", 2)
def hit(r):
    return room(r, mix(slab(r, 330, 0.25), stones_fall(r, 0.18, [(0, 110), (0.18, 20)], 800) * 0.6, thump(0.16, 170, 72, 0.04)), "tight")


@sound("skins/kessler_shattered_moon_q")
def moonfall(r):
    # The hum bends down as a piece of the moon comes in; it hits at 0.4 s.
    d = 0.42
    fall_ = sweep_filter(pink(r, d), glide(d, 2100, 380), 0.8) * line(d, (0, 0.1), (0.38, 1.2), (d, 0)) * 2.2
    note = (tone(glide(d, 392, 98)) + tone(glide(d, 589, 147)) * 0.5) * line(d, (0, 0.3), (0.36, 1), (d, 0)) * 0.45
    return room(r, mix(slab(r, 380, 0.25) * 0.8, stones_fall(r, 0.2, [(0, 80), (0.2, 20)], 700) * 0.5, fall_, note, light(r, 0.4) * 0.3), "deck")


@sound("skins/kessler_shattered_moon_q_land", "land")
def moonfall_land(r):
    return cut(room(r, mix(rock_crack(r, 1.4, 0.6) * 1.1, boom(r, 0.9, 125, 38, 0.2) * 1.0, strike(r, "stone", 150, 0.6, 0.8, 1.8) * 0.8, at(stones_fall(r, 0.8, [(0, 75), (0.8, 6)], 520), 0.04) * 0.9, at(light(r, 0.8), 0.05) * 0.35), "hangar", 0.18), 1.0, 0.25)


@sound("skins/kessler_shattered_moon_w")
def tide(r):
    # Cold ground, and pieces of it going round.
    d = 1.6
    return cut(room(r, mix(rock_crack(r, 1.1, 0.35) * 0.8, orbiting(r, d) * 1.3, deep(r, d, HUM * 1.5, [(0, 0), (0.3, 1), (d, 0)]) * 0.9, at(grind(r, 1.1, [(0, 0), (0.3, 0.8), (1.1, 0)], 150, 700), 0.1) * 0.6, at(light(r, 1.0), 0.15) * 0.4), "hangar", 0.16), 1.4, 0.35)


@sound("skins/kessler_shattered_moon_e")
def whole(r):
    # Six pieces close in and fit.
    fits = mix(*[at(mix(slab(r, 270 * 1.1 ** i, 0.22), thump(0.12, 170, 85, 0.03) * 0.5), 0.16 + 0.05 * i) * (0.6 + 0.06 * i) for i in range(6)])
    seal = mix(strike(r, "stone", 196, 0.5, 0.6, 2.4), light(r, 0.9, 1568.0) * 0.7, deep(r, 0.8, 98.0) * 0.5)
    return cut(room(r, mix(whoosh(r, 0.45, 260, 1400, 0.4, 1.3, 0.6) * 0.9, grind(r, 0.42, [(0, 0), (0.35, 1), (0.42, 0)], 180, 1100) * 0.7, fits, at(seal, 0.45) * 0.9), "deck", 0.2), 1.1, 0.28)


@sound("skins/kessler_shattered_moon_r", "ult")
def syndrome(r):
    # The moon overhead cracks slowly, all the way through, and lets go.
    slow_crack = mix(*[at(rock_crack(r, s, 0.3), t) * a for t, s, a in ((0.0, 0.7, 0.5), (0.1, 1.5, 1.0), (0.32, 0.8, 0.45), (0.46, 0.9, 0.5), (0.72, 1.0, 0.4))])
    d = 2.3
    off = sweep_filter(pink(r, 1.1), glide(1.1, 1300, 240), 0.8) * line(1.1, (0, 0), (0.1, 1), (1.1, 0)) * (0.55 + 0.45 * np.sin(2 * math.pi * 4 * tt(1.1))) * 2.0
    return cut(room(r, mix(slow_crack * 1.1, at(boom(r, 1.3, 118, 33, 0.3), 0.1) * 1.1, deep(r, d, HUM, [(0, 0), (0.15, 1), (1.2, 0.8), (d, 0)]) * 1.1, at(off, 0.2) * 0.8, at(stones_fall(r, 1.4, [(0, 60), (1.4, 5)], 460), 0.14) * 0.9, at(light(r, 1.5, 1174.7), 0.2) * 0.45), "hangar", 0.22), 2.05, 0.4)


@sound("skins/kessler_shattered_moon_r_impact", "hit", 2)
def syndrome_hit(r):
    return room(r, mix(rock_crack(r, 1.15, 0.45), thump(0.32, 150, 46, 0.09, 1.9), at(stones_fall(r, 0.4, None, 600), 0.03) * 0.7, light(r, 0.4) * 0.3), "deck", 0.18)


@sound("skins/kessler_shattered_moon_passive", "soft")
def caught(r):
    # One stone swings in and stays.
    return cut(room(r, mix(whoosh(r, 0.24, 400, 1500, 0.5, 1.6, 0.4) * 0.8, at(slab(r, 620, 0.2), 0.1), at(light(r, 0.4), 0.1) * 0.5), "tight"), 0.45, 0.11)


@sound("skins/kessler_shattered_moon_passive_cascade_spend", "soft")
def spent(r):
    return cut(room(r, mix(*[at(mix(slab(r, 520 - 55 * i, 0.2), whoosh(r, 0.1, 600, 2200, 0.3, 1.5, 0.3) * 0.5), 0.035 * i) for i in range(4)], at(light(r, 0.35, 2093.0), 0.1) * 0.4), "deck"), 0.45, 0.11)


@sound("skins/kessler_shattered_moon_fall", "land")
def fall(r):
    # The crescent snaps at 0.14 s; knees at 0.72 s; its halves land at 1.06 and 1.18 s with her under them; the stones do not fall, they drift, and tick against each other going.
    drift = mix(*[at(slab(r, r.uniform(500, 1100), 0.15), 1.32 + 0.11 * i * (1 + 0.06 * i)) * 0.42 * 0.84 ** i for i in range(7)])
    down = mix(thump(0.45, 125, 44, 0.12) * 1.4, strike(r, "stone", 175, 0.6, 0.7, 1.8) * 1.0, stones_fall(r, 0.4, None, 420) * 0.6)
    return cut(room(r, mix(at(rock_crack(r, 1.2, 0.5), 0.14) * 0.5, at(thump(0.25, 150, 60, 0.06), 0.72) * 0.6, deep(r, 1.2, HUM * 2, [(0, 0.8), (1.2, 0)]) * 0.5, at(down, 1.06) * 1.5, at(slab(r, 230, 0.4), 1.18) * 0.7, drift), "cave", 0.18), 1.75, 0.4)


@sound("skins/kessler_shattered_moon_death")
def goes_dark(r):
    # The hum that was always there stops being there.
    d = 1.3
    hum = tone(glide(d, 196, 61)) + tone(glide(d, 294, 92)) * 0.6 + tone(glide(d, 588, 184)) * 0.3
    return cut(room(r, mix(hum * line(d, (0, 0), (0.04, 1), (0.6, 0.6), (d, 0)) * 0.8, light(r, 1.0, 1174.7, [(0, 1), (1.0, 0)]) * 0.7, bp(pink(r, d), 260, 1100) * bell(d, 0.2, 0.9) * 0.4), "cave", 0.28), 1.4, 0.35)
