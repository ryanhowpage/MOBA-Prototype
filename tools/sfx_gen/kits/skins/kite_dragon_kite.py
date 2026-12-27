"""Dragon Kite, Kite's Deep Space skin: festival drums, paper wings, small
bells and firecrackers."""
from build import sound
from studio import *
from kits.skins._festival import *

NAME = "skins/kite_dragon_kite_"


def gong(r, f=196, d=1.0, up=True):
    """A small parade gong whose note bends as it rings."""
    c = glide(d, f * (0.94 if up else 1.06), f * (1.05 if up else 0.94), 0.5)
    x = sum(tone(c * k, ph=r.uniform(0, 6)) * a * decay(d, 0.3 / k ** 0.35, 0.004) for k, a in ((1, 0.7), (1.52, 0.6), (2.03, 0.8), (2.74, 0.6), (3.62, 0.5), (4.9, 0.35), (6.3, 0.25)))
    return fade(mix(x * 0.5, strike(r, "plate", f * 1.9, d, 0.6, 0.25) * 0.4))


def clash(r, d=0.35):
    """Parade cymbals, choked."""
    return bp(white(r, d), 2600, 9500) * decay(d, 0.06, 0.001) * 1.1 + strike(r, "plate", 900, d, 0.9, 0.12) * 0.4


def wing(r, d=0.4, a=26, b=44):
    f = glide(d, a, b)
    beat = np.clip(np.sin(2 * math.pi * np.cumsum(f) / SR), 0, 1) ** 2
    return bp(white(r, d), 600, 5000) * (0.12 + beat) * bell(d, 0.4, 1.0) * 1.5


@sound(NAME + "attack", "attack", 3)
def attack(r):
    # A rocket off the pole.
    return room(r, mix(cracker(r, 0.8) * 0.8, at(whoosh(r, 0.24, 1300, 4600, 0.25, 2.2, 0.15), 0.01) * 1.1, wing(r, 0.2, 40, 60) * 0.6, at(jingle(r, 2900, 0.2, 0.07), 0.03) * 0.4), "tight", 0.18)


@sound(NAME + "hit", "hit", 2)
def hit(r):
    return room(r, mix(cracker(r, 1.0), thud(0.16, 210, 96, 0.035) * 0.7, at(cracker(r, 0.7), 0.05) * 0.4), "tight")


@sound(NAME + "q")
def q(r):
    return room(r, mix(big_drum(r, 86, 0.4) * 0.8, wing(r, 0.5, 30, 52) * 1.1, at(whoosh(r, 0.45, 600, 3200, 0.3, 1.6, 0.3), 0.04) * 1.0, clash(r, 0.25) * 0.5, jingles(r, 0.35, 22, 2800, [(0, 1), (0.35, 0.1)]) * 0.5), "deck")


@sound(NAME + "q_impact", "hit", 2)
def q_impact(r):
    pops = mix(cracker(r, 1.4) * 1.1, at(cracker(r, 0.9), 0.08) * 0.7, at(cracker(r, 0.8), 0.14) * 0.6)
    return room(r, mix(pops, thud(0.22, 180, 74, 0.055), at(paper(r, 0.25, 40), 0.03) * 0.5), "tight")


@sound(NAME + "w")
def w(r):
    # Drum, drum, cymbal: the dragon winds up round her and they are off.
    return room(r, mix(big_drum(r, 80, 0.5), at(big_drum(r, 92, 0.35), 0.13) * 0.7, at(clash(r), 0.26) * 0.7, wing(r, 0.85, 22, 48) * 0.9, string_of(r, 0.3, 34, [(0, 1), (0.3, 0.3)]) * 0.4, at(gong(r, 233, 0.7), 0.26) * 0.4, whoosh(r, 0.7, 400, 2400, 0.4, 1.1, 0.4) * 0.6), "deck")


@sound(NAME + "e")
def e(r):
    # The whole string goes off at once.
    return room(r, mix(burst(r, 0.45, 165, 62, 0.09) * 0.9, string_of(r, 0.4, [(0, 90), (0.4, 14)], [(0, 1), (0.4, 0.35)]) * 0.9, clash(r, 0.3) * 0.7, at(wing(r, 0.3, 48, 28), 0.08) * 0.5), "deck")


@sound(NAME + "r", "ult")
def ultimate(r):
    # The parade: the gong, the big drum's gallop, and from 0.3 s the little dragons dive, one bang each.
    d = 2.2
    beat = [(0, 1.0), (0.3, 0.8), (0.45, 0.5), (0.6, 0.9), (0.9, 0.8), (1.05, 0.5), (1.2, 0.9), (1.35, 0.5), (1.5, 0.7), (1.8, 0.6)]
    drums = mix(*[at(big_drum(r, 76 if a > 0.6 else 98, 0.45), t) * a for t, a in beat])
    cymb = mix(*[at(clash(r, 0.2), t) * 0.35 for t in (0.15, 0.75, 1.35, 1.65)])
    dives = mix(*[at(mix(whoosh(r, 0.24, 900, 3400, 0.7, 2.0, 0.15) * 0.7, at(cracker(r, r.uniform(0.9, 1.4)), 0.21)), 0.3 + 0.155 * i) * r.uniform(0.6, 0.9) for i in range(11)])
    return room(r, mix(gong(r, 165, 1.4) * 0.8, drums * 0.75, cymb, dives * 0.8, wing(r, d, 20, 34) * 0.5, jingles(r, 1.9, 9, 2700, [(0, 0.8), (1.9, 0.1)]) * 0.35), "hangar", 0.2)


@sound(NAME + "loop", "loop", 1, True)
def loop(r):
    # Paper and lanterns on a light wind, in place of the rotors.
    d = 4.0
    flaps = bp(white(r, d), 500, 3600) * (0.10 + np.clip(np.sin(2 * math.pi * 7.0 * tt(d) + 3 * slow(r, d, 1.0)), 0, 1) ** 3) * slow(r, d, 0.9, 0.3, 1.0)
    bells = mix(np.zeros(n_of(d)), *[at(jingle(r, r.uniform(2200, 3000), 0.5, 0.16), t) * a for t, a in ((0.5, 0.35), (1.35, 0.2), (2.6, 0.3), (3.1, 0.22))])[:n_of(d)]
    return mix(flaps * 1.0, bells * 0.8, bp(pink(r, d), 260, 900) * slow(r, d, 0.5, 0.3, 0.7) * 0.6)


@sound(NAME + "fall", "land")
def fall(r):
    # The string goes, she is on her back at 0.78 s, three lanterns drop, the paper folds over her and its head lands at 1.45.
    snap = mix(strike(r, "wood", 1300, 0.08, 1.0, 0.8), tone(glide(0.25, 900, 300)) * decay(0.25, 0.05, 0.001) * 0.5)
    down = mix(thud(0.35, 125, 56, 0.09), cloth(r, 0.3, 0.7), big_drum(r, 66, 0.5) * 0.4)
    drops = mix(*[at(strike(r, "wood", 620 - 60 * i, 0.08, 1.0, 0.6), t) for i, t in enumerate((0.74, 0.89, 1.03))])
    nose = mix(thud(0.2, 170, 80, 0.05) * 0.6, strike(r, "wood", 380, 0.12, 1.0, 0.7) * 0.6)
    return room(r, mix(snap, at(wing(r, 0.95, 30, 9), 0.05) * 0.9, at(down, 0.78), drops * 0.35, at(paper(r, 0.6, 15, [(0, 0.4), (0.3, 1), (0.6, 0)]), 0.95) * 0.8, at(nose, 1.45) * 0.8, at(gong(r, 147, 0.9, False), 0.10) * 0.45, at(jingles(r, 0.5, 12, 2300, [(0, 1), (0.5, 0.1)]), 1.45) * 0.5), "cave", 0.16)
