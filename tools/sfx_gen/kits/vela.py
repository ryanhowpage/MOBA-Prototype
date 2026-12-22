"""Vela: sails, rigging and a long rifle. Cloth that fills with a clap, and the wind in it."""
from build import sound
from studio import *


def sail(r, size=1.0, d=0.45):
    """A sail filling: the clap of the cloth, then its edge fluttering."""
    clap = mix(bp(pink(r, 0.14), 160 / size, 2600) * decay(0.14, 0.022 * size, 0.0015) * 3.0, thump(0.2 * size, 175 / size, 62, 0.05 * size) * 0.8)
    rate = glide(d, 38 / size, 15 / size)
    flap = np.maximum(0, np.sin(2 * np.pi * np.cumsum(rate) / SR)) ** 3
    return mix(clap, bp(pink(r, d), 350, 3400) * flap * line(d, (0, 0.2), (0.05, 1), (d, 0)) * 1.8)


def wind(r, d, lo=300, hi=1500, peak=0.35, q=1.8):
    """A steady solar wind going by: broad and soft."""
    k = n_of(d * peak)
    f = np.concatenate([np.geomspace(lo, hi, k), np.geomspace(hi, lo, n_of(d) - k)]) * slow(r, d, 5, 0.85, 1.15)
    return (sweep_filter(pink(r, d), f, q) + 0.5 * sweep_filter(pink(r, d), f * 2.1, q)) * bell(d, peak, 1.2) * 2.2


def halyard(r, f=1174.7, d=0.6):
    """A line slapping its mast."""
    return mix(strike(r, "steel", f, d, 0.7, 0.35), strike(r, "steel", f * 0.5, d * 0.6, 0.6, 0.2) * 0.5)


def rifle(r, size=1.0):
    """The shot: a dry crack, a long barrel behind it."""
    return mix(smack(r, 0.05, 900, 11000, 0.006) * 1.2, thump(0.24 * size, 200, 58, 0.055 * size, 2.2) * 1.1, bp(pink(r, 0.2), 260, 1600) * decay(0.2, 0.03 * size, 0.001) * 2.0,
               strike(r, "steel", 440 / size, 0.25, 0.8, 0.14) * 0.4)


@sound("attacks/vela", "attack", 3)
def attack(r):
    return room(r, mix(rifle(r, 0.85), at(sail(r, 0.7, 0.2), 0.03) * 0.35, at(wind(r, 0.3, 900, 2400, 0.15), 0.01) * 0.4), "deck", 0.2)


@sound("attacks/hit_vela", "hit", 2)
def hit(r):
    return room(r, mix(smack(r, 0.05, 600, 7000, 0.008), strike(r, "plate", 620, 0.18, 0.9, 0.3) * 1.3, strike(r, "steel", 1320, 0.14, 0.9, 0.15) * 0.4, thump(0.12, 210, 95, 0.03) * 0.6), "tight")


@sound("champions/vela_q")
def sail_shot(r):
    # The rifle kicks high at once, both sails clap forward at 0.03 s and the wind goes down the line with the shot.
    return room(r, mix(rifle(r, 1.35) * 1.2, at(sail(r, 1.0, 0.4), 0.03) * 0.8, at(wind(r, 0.7, 700, 3000, 0.12, 2.6), 0.01) * 0.9, halyard(r, 1568, 0.4) * 0.25), "hangar", 0.12)


@sound("champions/vela_q_impact", "hit", 2)
def sail_shot_hit(r):
    return room(r, mix(smack(r, 0.07, 500, 7500, 0.013), strike(r, "steel", 660, 0.35, 0.95, 0.25) * 0.6, thump(0.25, 170, 58, 0.065), cloth(r, 0.2, 0.2) * 1.0), "tight")


@sound("champions/vela_w")
def unfurl(r):
    # Two sails thrown open, one and then the other, and a gust from behind.
    return room(r, mix(chain(r, 0.12, 60, 2800, 0.6) * 0.4, at(sail(r, 1.3, 0.6), 0.03) * 1.1, at(sail(r, 1.15, 0.6), 0.11) * 0.9, at(wind(r, 1.1, 260, 1300, 0.25), 0.05) * 1.0, at(halyard(r, 880, 0.7), 0.16) * 0.35, at(halyard(r, 1318.5, 0.7), 0.23) * 0.3), "deck")


@sound("champions/vela_e")
def tack(r):
    # She leans into the turn; the boom swings across and the sail snaps over at 0.14 s.
    swing = mix(whoosh(r, 0.3, 220, 1250, 0.42, 1.2, 0.6), groan(r, 0.16, glide(0.16, 90, 180), 0.5, None, (380, 820, 1700)) * 0.5)
    block = mix(*[at(strike(r, "wood", 480 + 60 * i, 0.08, 0.8, 0.9), 0.02 * i) for i in range(4)])
    return room(r, mix(swing, at(block, 0.03) * 0.5, at(sail(r, 0.9, 0.35), 0.13) * 1.1, at(wind(r, 0.5, 500, 1900, 0.2), 0.14) * 0.6), "deck")


@sound("champions/vela_r", "ult")
def solar_sail(r):
    # One knee, the rifle raised like a mast by 0.1 s, and the sun fills everything she has up.
    d = 2.5
    sun = swell(r, d, [110.0, 164.8, 220.0, 277.2, 329.6, 440.0], [(0, 0), (0.25, 1), (1.0, 0.75), (d, 0)], 1900)
    foil = scatter(r, 1.6, [(0, 70), (0.4, 40), (1.6, 8)], lambda q: bp(white(q, 0.03), 2200, 8000) * decay(0.03, 0.008, 0.002) * 1.3, [(0, 1), (1.6, 0.2)], 0.5) * 0.5
    pull = groan(r, 0.5, glide(0.5, 50, 100), 0.6, [(0, 0), (0.1, 1), (0.5, 0)], (240, 560, 1200)) * 0.5
    return room(r, mix(whoosh(r, 0.2, 180, 900, 0.7) * 0.6, at(mix(sail(r, 1.9, 0.9) * 1.3, boom(r, 0.9, 100, 40, 0.2) * 0.8), 0.1), at(sail(r, 1.6, 0.8), 0.2) * 0.9, at(wind(r, 1.9, 220, 1500, 0.3), 0.1) * 1.0, at(pull, 0.18), at(sun, 0.1) * 1.1, at(foil, 0.15), at(halyard(r, 880, 1.0), 0.3) * 0.35, at(halyard(r, 1108.7, 1.0), 0.38) * 0.3), "hangar", 0.18)


@sound("champions/vela_passive_full_sail", "soft")
def full_sail(r):
    # Full Sail is ready: the cloth fills and two halyards ring.
    return room(r, mix(sail(r, 0.9, 0.3) * 0.8, at(halyard(r, 1108.7, 0.6), 0.05) * 0.7, at(halyard(r, 1661.2, 0.7), 0.13) * 0.6), "deck")


@sound("champions/vela_fall", "land")
def fall(r):
    # The wind goes out of the sails and they come down over her; the rifle at 0.7 s, her body at 1.3 s.
    d = 1.3
    luff = bp(pink(r, d), 260, 2600) * np.maximum(0, np.sin(2 * np.pi * np.cumsum(glide(d, 17, 5)) / SR)) ** 2 * line(d, (0, 1), (d, 0.15)) * 1.5
    gun = mix(strike(r, "plate", 350, 0.4, 0.8, 0.4), strike(r, "steel", 560, 0.4, 0.8, 0.25) * 0.6, strike(r, "wood", 230, 0.2, 0.8, 1.2) * 0.8, thump(0.2, 160, 65, 0.05))
    down = mix(thump(0.4, 125, 48, 0.11), strike(r, "plate", 220, 0.4, 0.5, 0.3) * 0.6, cloth(r, 0.45, 0.8) * 1.3)
    return room(r, mix(luff, at(gun, 0.68) * 0.8, at(gun[:n_of(0.3)], 0.84) * 0.3, at(down, 1.28), at(halyard(r, 880, 0.6), 1.36) * 0.25), "deck")
