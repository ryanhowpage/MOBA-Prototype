"""Falling Star (Drogue): wind roaring past, a held breath, and then the hit.
Burnt pod plate at first, black wings from level 6, a meteor from level 12.
The slots and their timing are Drogue's own (kits/drogue.py)."""
from build import sound
from studio import *
from kits.skins._burning import *

ID = "skins/drogue_falling_star"


def wings(r, d=0.3, n=6, f=1150):
    """Long black plates sliding open one over another."""
    return mix(*[at(mix(strike(r, "steel", f * (0.8 + 0.13 * i), 0.16, 0.7, 0.09), strike(r, "plate", f * 0.4 * (1 + 0.1 * i), 0.1, 0.7, 0.2) * 0.6) * (0.6 + 0.4 * i / n), d * i / n) for i in range(n)], sweep_filter(white(r, d), glide(d, 1200, 3600), 2.4) * bell(d, 0.6, 1.4) * 0.7)


def meteor(r, d, f0=120, f1=30, tau=0.3):
    """Iron and stone into the ground."""
    return mix(burst(r, d, f0, f1, tau) * 1.3, strike(r, "iron", 92, d * 0.8, 0.95, 0.6), strike(r, "stone", 160, 0.4, 0.95, 3.0) * 0.9, smack(r, 0.1, 250, 7500, 0.018))


@sound(ID + "_attack", "attack", 3)
def attack(r):
    f = 250 * r.uniform(0.93, 1.08)
    return fit(room(r, mix(roar(r, 0.07, 500, 1800, [(0, 0.1), (0.055, 1), (0.07, 0)]) * 0.7, at(mix(plate(r, f), thud(0.18, 185, 70, 0.045), embers(r, 0.16, 80) * 0.5), 0.032)), "tight"), 0.27)


# Meteor Knight: the same fist, with a rock's weight and a trail of embers.
@sound(ID + "_attack_3", "attack", 2)
def attack_meteor(r):
    f = 190 * r.uniform(0.95, 1.06)
    return fit(room(r, mix(roar(r, 0.08, 400, 2200, [(0, 0.2), (0.06, 1), (0.08, 0)]), at(mix(plate(r, f), strike(r, "stone", f * 1.1, 0.24, 0.95, 2.4), thud(0.26, 165, 52, 0.065) * 1.2, embers(r, 0.26, 150) * 0.8), 0.032)), "tight"), 0.36)


def _spike(r, f, hot):
    # A punch at 0.02 s, one short breath, and the second one falls out of the sky at 0.19 s.
    first = mix(plate(r, 330), whoosh(r, 0.1, 500, 1900, 0.5, 1.3, 0.3) * 0.5)
    air = roar(r, 0.15, 350, 2400, [(0, 0), (0.12, 1), (0.15, 0)])
    second = mix(plate(r, f) * 1.2, strike(r, "iron", f * 0.55, 0.5, 0.95, 0.5) * 0.8, thud(0.36, 160, 48, 0.09) * 1.1)
    return mix(at(first, 0.015) * 0.4, at(air, 0.05) * 0.6, at(second, 0.19), at(embers(r, 0.45, 60 + 120 * hot), 0.2) * (0.5 + 0.4 * hot))


@sound(ID + "_q")
def pod_spike(r):
    return fit(room(r, _spike(r, 215, 0), "deck"), 0.72)


@sound(ID + "_q_3")
def pod_spike_meteor(r):
    return fit(room(r, mix(_spike(r, 165, 1), at(strike(r, "stone", 150, 0.35, 0.95, 3.0), 0.19) * 0.9), "deck"), 0.85)


@sound(ID + "_q_impact", "hit", 2)
def pod_spike_hit(r):
    return fit(room(r, mix(plate(r, 280), strike(r, "stone", 240, 0.2, 0.9, 1.8) * 0.8, thud(0.26, 180, 56, 0.07), embers(r, 0.25, 110) * 0.7), "tight"), 0.36)


@sound(ID + "_w")
def radar_blackout(r):
    # Black feathers thrown off him, and the wind takes everybody's hearing with it.
    d = 0.95
    leaves = scatter(r, 0.8, [(0, 100), (0.25, 60), (0.8, 6)], lambda q: strike(q, "steel", q.uniform(1700, 3900), 0.07, 0.7, 0.05), [(0, 0.5), (0.1, 1), (0.8, 0.15)], 0.5) * 0.6
    hush = roar(r, d, 2400, 180, [(0, 0), (0.06, 1), (0.4, 0.5), (d, 0)])
    return fit(room(r, mix(wings(r, 0.16, 5, 1000), thud(0.24, 180, 70, 0.06) * 0.8, at(leaves, 0.05), at(hush, 0.04) * 1.1), "deck"), 1.05)


@sound(ID + "_passive_blackout_hit", "soft")
def blackout_hit(r):
    return fit(room(r, mix(strike(r, "steel", 1500, 0.2, 0.8, 0.1), strike(r, "steel", 2300, 0.15, 0.8, 0.07) * 0.6, roar(r, 0.26, 1800, 260, [(0, 1), (0.26, 0)])), "tight"), 0.34)


@sound(ID + "_e")
def ripcord(r):
    # The wings snap open (0.02 to 0.08 s) and the air catches them.
    return fit(room(r, mix(wings(r, 0.09, 6, 1250) * 1.1, at(mix(thud(0.26, 150, 52, 0.08), cloth(r, 0.2, 1.0)), 0.075), at(roar(r, 0.5, 700, 1700, [(0, 0), (0.1, 1), (0.5, 0)]), 0.06)), "deck"), 0.72)


def _launch(r, d, hot):
    # He goes up in a column of roaring air, and at the top of it there is nothing at all.
    clamp = plate(r, 190)
    up = roar(r, d, 420, 2700, [(0, 0), (0.05, 1), (d * 0.55, 0.75), (d * 0.93, 0.35), (d * 0.94, 0), (d, 0)], 30)
    pitch = tone(glide(d, 95, 420, 0.8), shape="saw") * line(d, (0, 0.3), (d * 0.9, 0.12), (d * 0.93, 0), (d, 0))
    return mix(clamp * 0.8, at(mix(burst(r, 0.5, 150, 50, 0.1) * 0.9, smack(r, 0.08, 600, 8000, 0.015), up * 1.2, lp(pitch, 1500) * (0.4 + 0.3 * hot), embers(r, d * 0.6, 40 + 120 * hot) * (0.4 + 0.4 * hot)), 0.05))


@sound(ID + "_r", "ult")
def drop_launch(r):
    return fit(_launch(r, 1.05, 0), 1.1, 0.02)


@sound(ID + "_r_3", "ult")
def drop_launch_meteor(r):
    return fit(mix(_launch(r, 1.25, 1), at(drop(0.8, 120, 36, 0.25), 0.05) * 0.7), 1.3, 0.02)


@sound(ID + "_land", "ult_land")
def drop_land(r):
    # The hit, then black plates coming down all round it.
    return fit(room(r, mix(meteor(r, 1.1), at(wings(r, 0.3, 7, 900), 0.12) * 0.7, at(rubble(r, 0.8, 330), 0.03) * 0.8, at(embers(r, 0.9, 110), 0.05) * 0.7), "hangar", 0.18), 1.65)


@sound(ID + "_land_3", "ult_land")
def drop_land_meteor(r):
    return fit(room(r, mix(meteor(r, 1.5, 125, 27, 0.4) * 1.2, at(drop(1.2, 90, 28, 0.45), 0.02), at(rubble(r, 1.2, 260, [(0, 110), (0.5, 50), (1.2, 5)]), 0.03), at(roar(r, 1.2, 1500, 220, [(0, 0), (0.05, 1), (1.2, 0)]), 0.03) * 0.8, at(embers(r, 1.4, 190), 0.05)), "hangar", 0.2), 2.1)


@sound(ID + "_passive_ready", "soft")
def high_orbit(r):
    # The plates lock, one, two, and the air starts to stir.
    return fit(room(r, mix(plate(r, 520, 0.7), at(plate(r, 620, 0.8), 0.1), at(roar(r, 0.5, 500, 1900, [(0, 0), (0.3, 0.8), (0.5, 0)]), 0.06) * 0.8), "deck"), 0.62)


@sound(ID + "_fall", "land")
def fall(r):
    # The wings open, he burns down on his knees and is ash by 1.2 s. The plate comes down
    # at 1.31 s, sticks upright in the deck and hums to a stop.
    burn = mix(roar(r, 1.25, 1700, 240, [(0, 0.5), (0.25, 0.9), (0.8, 0.6), (1.25, 0)]) * 0.55, embers(r, 1.2, 90))
    hum = strike(r, "steel", 392, 0.7, 0.9, 0.5) * (0.65 + 0.35 * np.sin(2 * np.pi * 12 * tt(0.7)))
    knees = mix(thud(0.25, 130, 52, 0.07), plate(r, 210) * 0.4) * 0.6
    stick = mix(plate(r, 330), strike(r, "steel", 980, 0.3, 0.95, 0.2) * 0.5, thud(0.3, 140, 46, 0.08), rubble(r, 0.3, 420) * 0.4)
    return fit(room(r, mix(wings(r, 0.3, 6, 900) * 0.45, burn * 0.7, at(knees, 0.74), at(stick, 1.31), at(hum * 0.7, 1.33)), "deck"), 2.1)
