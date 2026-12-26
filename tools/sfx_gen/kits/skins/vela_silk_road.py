"""Silk Road, Vela's Deep Space skin: camel bells, one plucked string, silk
that fills instead of canvas, and a tune that goes on from cast to cast."""
from build import sound
from kits.skins._desert import *
from studio import *

NAME = "skins/vela_silk_road_"
# D, E flat, F sharp, G, A, B flat, D: the scale all of it is played in.
S = (293.7, 311.1, 370.0, 392.0, 440.0, 466.2, 587.3)


def camel(r, f=740, d=0.5):
    """A clapper bell on a camel's neck: short and a little sour."""
    return mix(strike(r, "bell", f, d, 0.7, 0.16, 0.01), strike(r, "plate", f * 0.62, d * 0.7, 0.7, 0.35) * 0.5)


def silk(r, d=0.4, size=1.0):
    """Silk filling: a soft snap and a high whisper."""
    rate = glide(d, 30 / size, 12 / size)
    flap = np.maximum(0, np.sin(2 * np.pi * np.cumsum(rate) / SR)) ** 2
    return mix(bp(pink(r, 0.1), 260, 4200) * decay(0.1, 0.018, 0.0015) * 2.0, thump(0.18, 165 / size, 70, 0.04) * 0.7, bp(white(r, d), 1400, 7500) * flap * line(d, (0, 0.2), (0.05, 1), (d, 0)) * 0.55)


def tune(r, notes, gap, hard=0.7, a=0.8):
    return mix(*[at(pluck(r, S[n], 0.8, hard), gap * i) * a for i, n in enumerate(notes)])


@sound(NAME + "attack", "attack", 3)
def attack(r):
    # A crossbow: the string, the stock, the bolt.
    n = int(r.integers(0, 3))
    return room(r, mix(pluck(r, S[n] / 2, 0.3, 1.0, 0.09) * 1.1, strike(r, "wood", 240, 0.14, 0.95, 1.5) * 0.8, smack(r, 0.04, 800, 8000, 0.006) * 0.8, thud(0.16, 190, 70, 0.04), whoosh(r, 0.2, 900, 3600, 0.15, 2.0, 0.1) * 0.6), "deck", 0.18)


@sound(NAME + "hit", "hit", 2)
def attack_hit(r):
    return room(r, mix(strike(r, "wood", 330, 0.12, 0.95, 1.3), smack(r, 0.05, 600, 6500, 0.008), camel(r, 1050, 0.2) * 0.4, thud(0.13, 200, 92, 0.03) * 0.7), "tight")


@sound(NAME + "q")
def q(r):
    return room(r, mix(pluck(r, S[0] / 2, 0.7, 1.0, 0.2) * 1.0, tune(r, (0, 4, 6), 0.045, 0.9), strike(r, "wood", 190, 0.2, 0.95, 1.8) * 0.8, thud(0.26, 175, 55, 0.06), at(silk(r, 0.4), 0.03) * 0.9, at(whoosh(r, 0.6, 700, 3200, 0.14, 2.4, 0.15), 0.02) * 0.9, at(jingle(r, 0.4, 24, 1900, [(0, 1), (0.4, 0)]), 0.05) * 0.4), "hangar", 0.12)


@sound(NAME + "q_impact", "hit", 2)
def q_impact(r):
    # A glazed tile breaks and coins fly.
    return room(r, mix(strike(r, "stone", 620, 0.14, 0.95, 2.2) * 0.9, shards(r, 0.3, 50, 1900, [(0, 1), (0.3, 0.1)], 0.2, "glass") * 0.5, thud(0.22, 165, 62, 0.055), coins(r, 0.4, 26, [(0, 1), (0.4, 0.1)]) * 0.7), "tight")


@sound(NAME + "w")
def w(r):
    return room(r, mix(at(silk(r, 0.6, 1.3), 0.03) * 1.2, at(silk(r, 0.6, 1.1), 0.12) * 1.0, tune(r, (0, 2, 3, 4, 6), 0.075), at(gust(r, 1.0, 280, 1200, 0.25), 0.05) * 0.8, at(camel(r, 660), 0.1) * 0.5, at(camel(r, 740), 0.3) * 0.4), "deck")


@sound(NAME + "e")
def e(r):
    # The carpet is thrown down, takes her weight and is away.
    return room(r, mix(cloth(r, 0.2, 0.7) * 1.3, thud(0.2, 150, 62, 0.05) * 0.9, at(whoosh(r, 0.45, 240, 1700, 0.45, 1.1, 0.5), 0.03) * 1.1, at(silk(r, 0.4, 0.8), 0.12) * 0.9, tune(r, (6, 5, 4, 2), 0.055) * 0.8, jingle(r, 0.4, 26, 2000, [(0, 0.3), (0.2, 1), (0.4, 0)]) * 0.5), "deck")


@sound(NAME + "r", "ult")
def ultimate(r):
    # A star the size of a door opens; the whole caravan walks: strings, bells and a drum of a frame.
    d = 2.2
    walk = mix(*[at(mix(camel(r, (587, 740)[i % 2]) * 0.6, thud(0.2, 130, 58, 0.05) * 0.8), 0.24 * i) * (1 - 0.1 * i) for i in range(7)])
    song = mix(*[at(mix(pluck(r, S[n], 0.9, 0.8), pluck(r, S[n] / 2, 0.9, 0.5) * 0.5), 0.12 * i) for i, n in enumerate((0, 2, 3, 4, 5, 4, 6, 4, 6))]) * 0.9
    sun = swell(r, d, [146.8, 220.0, 293.7, 370.0, 440.0], [(0, 0), (0.25, 1), (1.0, 0.6), (d, 0)], 1500) * 0.7
    return room(r, mix(burst(r, 0.7, 120, 44, 0.16) * 0.7, silk(r, 0.7, 1.5) * 1.2, walk * 0.8, song, sun, coins(r, 0.9, 16, [(0, 1), (0.9, 0.1)]) * 0.4), "hangar", 0.2)


@sound(NAME + "passive_full_sail", "soft")
def full_sail(r):
    return room(r, mix(tune(r, (4, 6), 0.09, 0.8), silk(r, 0.45, 0.9) * 0.8, at(camel(r, 880, 0.6), 0.1) * 0.6, at(jingle(r, 0.4, 20, 2350, [(0, 1), (0.4, 0)]), 0.12) * 0.5), "deck")


@sound(NAME + "fall", "land")
def fall(r):
    # She sits down hard at 0.7 s, her back lands at 1.12 s as the sails fold over, and three coins roll out from 0.64 s: the last spins longest.
    def roll(d, f):
        rate = glide(d, 9, 34, 2.0)
        beat = np.maximum(0, np.sin(2 * np.pi * np.cumsum(rate) / SR)) ** 6
        return (strike(r, "steel", f, d, 0.8, 3.0) * 0.5 + bp(white(r, d), 2500, 8000) * 0.10) * beat * line(d, (0, 1), (d * 0.9, 0.5), (d, 0))
    return room(r, mix(pluck(r, S[0], 0.8, 0.5) * 0.6, at(pluck(r, S[1] / 2, 1.0, 0.4), 0.3) * 0.6, at(mix(thud(0.35, 125, 50, 0.09) * 1.2, strike(r, "wood", 170, 0.2, 0.8, 1.6) * 0.6, cloth(r, 0.4, 0.6) * 1.1), 0.7), at(mix(thud(0.3, 140, 60, 0.07), strike(r, "wood", 150, 0.2, 0.7, 1.6) * 0.5), 1.12) * 0.7, at(silk(r, 0.6, 1.4), 0.95) * 0.9, at(camel(r, 587), 0.72) * 0.4,
                       at(roll(0.53, 2900), 0.64) * 0.6, at(roll(0.61, 3300), 0.77) * 0.5, at(roll(0.9, 2600), 0.83) * 0.7), "deck")
