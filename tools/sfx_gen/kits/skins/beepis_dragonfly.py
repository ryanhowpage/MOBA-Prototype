"""Dragonfly (Beepis's Deep Space skin): a fast wing hum and light clicks. Three
clicks running up are Beepis's call here, in place of the courier's beeps."""
from build import sound
from kits.skins._wild import *
from studio import *

ID = "skins/beepis_dragonfly_"
CALL = (1700.0, 2100.0, 2800.0)


def call(r, gap=0.055):
    return mix(*[at(click(r, f), gap * i) for i, f in enumerate(CALL)])


def sting(r, big=1.0):
    """The stinger let go: a spring release and a thin, bright zip."""
    zip_ = tone(glide(0.16 * big, 3400 / big, 620 / big)) * decay(0.16 * big, 0.045 * big, 0.001)
    return mix(click(r, 1500 / big) * 0.9, zip_ * 0.6, smack(r, 0.05, 900, 9000, 0.007), thud(0.18 * big, 210 / big, 78, 0.04 * big) * 0.9)


def ripple(r, d=0.5, f=660.0):
    """The ripple left in the air: a glassy note bending as it fades."""
    return ease_out(tone(f * (1 + 0.05 * np.sin(2 * math.pi * 11 * tt(d)))) * decay(d, d * 0.3, 0.01) + tone(glide(d, f * 2.02, f * 1.9)) * decay(d, d * 0.16, 0.01) * 0.4)


@sound(ID + "attack", "attack", 3)
def attack(r):
    f = r.uniform(0.94, 1.07)
    return room(r, mix(sting(r, 0.85 / f), at(wings(r, 0.2, 150 * f, [(0, 0.8), (0.2, 0)]), 0.01) * 0.6), "tight")


@sound(ID + "q")
def rail_spike(r):
    # The hum jumps an octave, and at 0.05 s the spike goes.
    return room(r, mix(wings(r, 0.08, line(0.08, (0, 140), (0.08, 290)), [(0, 0.5), (0.07, 1), (0.08, 0)]), at(sting(r, 1.3) * 1.2, 0.05), at(ripple(r, 0.45, 740.0), 0.07) * 0.5, at(whoosh(r, 0.3, 800, 4000, 0.12, 2.0, 0.2), 0.05) * 0.6), "deck")


@sound(ID + "q_impact", "hit", 2)
def rail_spike_hit(r):
    # Into plate with a hard little knock; it quivers there.
    quiver = tone(np.full(n_of(0.28), 520.0)) * (0.5 + 0.5 * tone(np.full(n_of(0.28), 38.0))) * decay(0.28, 0.08, 0.002)
    return room(r, mix(smack(r, 0.05, 600, 7500, 0.009), strike(r, "plate", 430, 0.2, 0.95, 0.25) * 0.8, thud(0.18, 190, 70, 0.045), quiver * 0.6, at(click(r, 2400), 0.06) * 0.4), "tight")


@sound(ID + "w")
def thruster_burst(r):
    # A dart: the wings scream up, slide past, and settle.
    d = 0.6
    f = line(d, (0, 130), (0.09, 330), (0.28, 260), (d, 130))
    return room(r, mix(wings(r, d, f, [(0, 0.3), (0.06, 1), (0.28, 0.8), (d, 0)], 1.4) * 1.2, thud(0.16, 170, 75, 0.04) * 0.8, whoosh(r, 0.42, 600, 3300, 0.3, 1.2, 0.3) * 0.8, at(click(r, 2100), 0.42) * 0.5), "tight")


@sound(ID + "e")
def charged_slug(r):
    # The wings wind up under three clicks, and the stinger cocks at 0.5 s.
    d = 0.52
    return room(r, mix(wings(r, d, glide(d, 95, 300), [(0, 0.3), (0.45, 1), (d, 0)]), at(call(r, 0.13), 0.08) * 0.9, at(mix(click(r, 1200), strike(r, "plate", 700, 0.15, 0.9, 0.25) * 0.6, ripple(r, 0.45, 988.0) * 0.6, thud(0.12, 200, 100, 0.03) * 0.6), 0.5)), "deck")


@sound(ID + "r", "ult")
def long_haul(r):
    # Wings lock with a click, the great spike goes at 0.1 s, and its rings open behind it.
    rings = mix(*[at(ripple(r, 0.7, f), 0.1 * i) * (0.9 - 0.18 * i) for i, f in enumerate((494.0, 740.0, 988.0, 1318.0))])
    return room(r, mix(click(r, 1300), wings(r, 0.12, glide(0.12, 160, 380), [(0, 0.5), (0.1, 1), (0.12, 0)]), at(mix(sting(r, 1.9) * 1.4, boom(r, 0.6, 130, 42, 0.15) * 0.8, whoosh(r, 0.7, 3200, 500, 0.06, 1.2, 0.3)), 0.1), at(rings, 0.16) * 0.55, at(wings(r, 0.8, 128, [(0, 0), (0.25, 0.8), (0.8, 0)]), 0.3) * 0.5), "deck", 0.2)


@sound(ID + "r_impact", "hit", 2)
def long_haul_hit(r):
    return room(r, mix(smack(r, 0.08, 350, 7500, 0.015), strike(r, "plate", 240, 0.4, 0.95, 0.4), boom(r, 0.45, 135, 44, 0.12) * 0.9, at(ripple(r, 0.45, 494.0), 0.02) * 0.6, at(call(r, 0.04), 0.07) * 0.35), "deck")


@sound(ID + "passive_double_shot", "soft")
def rhythm_ready(r):
    return room(r, mix(call(r), wings(r, 0.2, 170) * 0.4), "tight")


@sound(ID + "passive_double_shot_fire", "soft", 2)
def second_shot(r):
    return room(r, mix(sting(r, 0.62), at(click(r, CALL[2]), 0.05) * 0.4), "tight")


@sound(ID + "fall", "land")
def fall(r):
    # The hum stutters and sinks, the wings fold, and he touches down like a leaf at 1.2 s; the last wing folds at 1.5.
    d = 1.2
    f = line(d, (0, 140), (0.4, 105), (d, 44))
    limp = wings(r, d, f, [(0, 0.8), (0.3, 0.9), (0.36, 0.2), (0.5, 0.8), (0.58, 0.15), (0.72, 0.6), (d, 0)], 1.2)
    calls = mix(*[at(click(r, q), t) for q, t in ((2800, 0.2), (2100, 0.46), (1500, 0.78))])
    down = mix(thud(0.32, 128, 50, 0.085) * 1.1, strike(r, "plate", 300, 0.3, 0.6, 0.3) * 0.6, strike(r, "wood", 380, 0.1, 0.7, 0.8) * 0.5, leaves(r, 0.25) * 0.5)
    return room(r, mix(limp * 0.75, calls * 0.6, at(down, 1.18) * 1.2, at(mix(leaves(r, 0.16), click(r, 1500) * 0.6), 1.42) * 0.5, at(ripple(r, 0.45, 494.0), 1.24) * 0.25), "deck")
