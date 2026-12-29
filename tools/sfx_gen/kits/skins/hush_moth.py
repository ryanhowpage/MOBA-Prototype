"""Moth, Hush's Deep Space skin: wings on a lamp's glass, gray dust, and a
light that goes out. Almost nothing else."""
from build import sound
from studio import *
from kits.skins._night import *

NAME = "skins/hush_moth_"


def out_(r, f=1318.5):
    """The light going out: a filament's ping, and the air closing over it."""
    return mix(strike(r, "glass", f, 0.5, 0.5, 0.25) * 0.8, strike(r, "steel", f * 2.4, 0.1, 0.9, 0.06) * 0.3, thud(0.12, 180, 80, 0.03) * 0.8, bp(white(r, 0.03), 1200, 6000) * decay(0.03, 0.006) * 0.8)


def lamp(r, d, f=523.3, amp=None):
    """A bulb humming, thin and warm."""
    x = tone(np.full(n_of(d), f)) * 0.6 + tone(np.full(n_of(d), f * 2.01)) * 0.25 + tone(np.full(n_of(d), f * 3.0)) * 0.1
    return x * slow(r, d, 14, 0.55, 1.0) * (line(d, *amp) if amp else bell(d, 0.4, 1.0)) * 0.5


@sound(NAME + "attack", "attack", 3)
def attack(r):
    two = lambda: mix(whoosh(r, 0.09, 700, 3200, 0.5, 1.6, 0.2) * 0.8, at(mix(thud(0.12, 195, 90, 0.03), smack(r, 0.03, 600, 4200, 0.007) * 0.8, strike(r, "glass", 1700 * r.uniform(0.94, 1.06), 0.1, 0.6, 0.06) * 0.35), 0.02))
    return room(r, mix(two(), at(two(), 0.055) * 0.7, dust(r, 0.2, [(0, 1), (0.2, 0)]) * 0.5), "tight")


@sound(NAME + "q")
def q(r):
    # One clap of the wings, and a cloud of small ones goes with the dust.
    return room(r, mix(beat(r, 0.16, 1.1, 0.5) * 1.2, thud(0.2, 170, 72, 0.05) * 0.8, dust(r, 0.45, [(0, 1), (0.45, 0)]) * 0.8, at(flit(r, 0.4, 60, [(0, 1), (0.4, 0)]), 0.03) * 1.2), "deck")


@sound(NAME + "q_impact", "hit", 2)
def q_impact(r):
    return room(r, mix(thud(0.22, 180, 66, 0.055), smack(r, 0.05, 400, 3600, 0.012), dust(r, 0.25, [(0, 1), (0.25, 0)], 2400) * 0.9, flit(r, 0.2, 70, [(0, 1), (0.2, 0)]) * 0.9), "tight")


@sound(NAME + "w")
def w(r):
    # A lamp is lit, and they all come to it.
    d = 0.3
    return room(r, mix(strike(r, "glass", 1046.5, 0.3, 0.6, 0.12) * 0.5, lamp(r, d, 523.3, [(0, 0.3), (0.25, 1), (d, 0)]) * 1.2, flit(r, d, [(0, 50), (d, 150)], [(0, 0.4), (0.27, 1), (d, 0.2)]) * 1.5), "tight", 0.1)


@sound(NAME + "w_land", "land")
def w_land(r):
    # It goes out, and very large wings open in the dark.
    return mix(room(r, mix(out_(r), burst(r, 0.4, 150, 50, 0.1) * 1.0, at(beat(r, 0.28, 2.0, 0.8), 0.02) * 1.5), "tight"), at(lp(dust(r, 0.6, [(0, 1), (0.6, 0)], 1600), 3000), 0.08) * 0.9, at(harp(r, 311.1, 0.7), 0.1) * 0.25)


@sound(NAME + "e")
def e(r):
    # She is dust here and herself there.
    return room(r, mix(beat(r, 0.12, 0.9, 0.6), dust(r, 0.4, [(0, 1), (0.18, 0.5), (0.4, 0)], 2800) * 1.0, flit(r, 0.35, 70, [(0, 0.8), (0.35, 0.1)]) * 1.0, at(mix(beat(r, 0.18, 1.3, 0.7) * 1.1, thud(0.16, 160, 74, 0.04) * 0.8), 0.16)), "deck")


@sound(NAME + "e_hit", "hit")
def e_hit(r):
    return room(r, mix(smack(r, 0.05, 500, 5200, 0.010), thud(0.2, 180, 70, 0.045), beat(r, 0.12, 0.8, 0.4) * 0.9, strike(r, "glass", 1568, 0.15, 0.8, 0.08) * 0.4, dust(r, 0.18, [(0, 1), (0.18, 0)]) * 0.6), "tight")


@sound(NAME + "r", "ult")
def r_(r):
    # Both wings, wide, and all of them following her down to one light.
    d = 0.8
    return room(r, mix(beat(r, 0.26, 1.9, 0.5) * 1.5, burst(r, 0.4, 145, 52, 0.1) * 0.7, whoosh(r, 0.5, 300, 1900, 0.4, 1.0, 0.6) * 0.8, flit(r, d, 80, [(0, 0.5), (0.3, 1), (d, 0)]) * 1.4, dust(r, d, [(0, 1), (d, 0)], 2200) * 0.6, lamp(r, 0.6, 392, [(0, 0), (0.5, 1), (0.6, 0)]) * 0.8), "deck")


@sound(NAME + "r_land", "ult_land")
def r_land(r):
    # The light holds for a moment, and is out.
    first = mix(burst(r, 0.7, 135, 38, 0.18) * 1.2, smack(r, 0.07, 300, 5000, 0.015), beat(r, 0.3, 2.2, 0.5) * 1.3, lamp(r, 0.32, 659.3, [(0, 1), (0.3, 0.8), (0.32, 0)]) * 0.8, flit(r, 0.32, 110, [(0, 0.6), (0.3, 1), (0.32, 0)]) * 1.0)
    return room(r, mix(first, at(mix(out_(r, 987.8) * 1.2, thud(0.35, 105, 44, 0.1)), 0.31), at(dust(r, 0.8, [(0, 1), (0.8, 0)], 1700), 0.33) * 0.8), "deck")


@sound(NAME + "passive", "soft")
def passive(r):
    # It flickers once and is out.
    return room(r, mix(lamp(r, 0.16, 784, [(0, 1), (0.05, 0.2), (0.08, 1), (0.16, 0)]) * 0.9, at(out_(r, 1174.7), 0.15) * 0.8, flit(r, 0.4, 30, [(0, 1), (0.4, 0)]) * 0.7), "tight", 0.1)


@sound(NAME + "fall", "land")
def fall(r):
    # She drops at 0.46 s, catches herself, is on her knees at 0.99 s and folded flat by 1.46 s.
    return room(r, mix(flit(r, 1.35, [(0, 40), (1.35, 12)], [(0, 1), (0.6, 0.6), (1.35, 0.1)]) * 1.1, at(mix(thud(0.26, 135, 62, 0.07) * 0.9, beat(r, 0.2, 1.4, 0.8)), 0.46), at(mix(thud(0.35, 112, 46, 0.1) * 1.1, cloth(r, 0.35, 0.9), beat(r, 0.3, 1.9, 0.9) * 1.1), 0.99), at(mix(cloth(r, 0.3, 0.7), thud(0.2, 105, 50, 0.07) * 0.5), 1.28), at(dust(r, 0.6, [(0, 1), (0.6, 0)], 1500), 1.3) * 0.7, at(out_(r, 880), 1.62) * 0.35), "deck", 0.16)
