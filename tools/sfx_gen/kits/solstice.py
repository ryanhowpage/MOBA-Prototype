"""Solstice: the longest day and the longest night. The sun boils and roars,
the moon is cold glass and mist, and her calendar's bell rings for both: a
high note for day, a low one for night."""
from build import sound
from studio import *

DAY, NIGHT = 587.3, 293.7


def toll(r, f, d=1.3, ring=0.6):
    """Her signature: the calendar's bell."""
    return mix(strike(r, "bell", f, d, 0.5, ring, 0.004), strike(r, "steel", f * 2, d * 0.5, 0.4, 0.2, 0.004) * 0.25)


def sun(r, d, size=0.9, amp=None):
    """A small star boiling: deep fire with a bright, tight edge."""
    x = mix(fire(r, d, size, None, 0.5), sweep_filter(white(r, d), 2300 * slow(r, d, 9, 0.7, 1.4), 1.4) * 0.35, tone(np.full(n_of(d), 147.0) * slow(r, d, 6, 0.98, 1.02), shape="saw") * 0.10)
    return x * (line(d, *amp) if amp else bell(d, 0.3, 1.0))


def moon(r, d, amp=None, f=587.3):
    """Moonlight: bowed glass with cold air under it."""
    x = np.zeros(n_of(d))
    for q, a in ((1, 0.5), (1.498, 0.35), (2.52, 0.22), (4.03, 0.10)):
        x += tone(np.full(n_of(d), f * q) * slow(r, d, 3, 0.996, 1.004)) * slow(r, d, 5, 0.3, 1.0) * a
    air = sweep_filter(white(r, d), 3600 * slow(r, d, 3, 0.7, 1.3), 2.2) * 0.35
    return (x * 0.6 + air) * (line(d, *amp) if amp else bell(d, 0.35, 1.0))


def horns(r, d=0.6):
    """Moonstone standing up out of the deck."""
    return mix(scatter(r, d * 0.5, [(0, 70), (d * 0.5, 14)], lambda q: strike(q, "stone", q.uniform(480, 1500), 0.12, 0.9, 1.2), None, 0.5) * 0.7, ice_crack(r, 0.12, 900, 1.2, 8) * 0.6)


@sound("attacks/solstice", "attack", 3)
def attack(r):
    # One spark of each light, thrown together.
    return room(r, mix(ignite(r, 0.18, 0.35) * 0.8, whoosh(r, 0.2, 600, 2600, 0.3, 1.4, 0.2) * 0.7, thud(0.14, 190, 85, 0.035) * 0.6, at(strike(r, "glass", r.choice([1174.7, 1318.5]), 0.3, 0.4, 0.2), 0.01) * 0.45), "tight")


@sound("champions/solstice_q")
def sunbolt(r):
    # The gold hand snaps out and the sun is gone from her palm at once.
    return room(r, mix(ignite(r, 0.4, 0.9), smack(r, 0.06, 500, 6000, 0.012) * 0.8, at(sun(r, 0.75, 0.7, [(0, 1), (0.25, 0.7), (0.75, 0)]), 0.02) * 1.2, whoosh(r, 0.5, 350, 1900, 0.2, 1.0, 0.5) * 0.7, toll(r, DAY, 0.8, 0.35) * 0.35), "deck")


@sound("champions/solstice_q_night")
def moonbolt(r):
    return room(r, mix(strike(r, "glass", 880, 0.6, 0.7, 0.4) * 0.6, thud(0.25, 180, 75, 0.06) * 0.8, whoosh(r, 0.5, 700, 3300, 0.18, 2.0, 0.2) * 0.9, at(moon(r, 0.8, [(0, 1), (0.3, 0.6), (0.8, 0)], 739.99), 0.01) * 1.1, toll(r, NIGHT, 0.8, 0.35) * 0.4), "cave", 0.18)


@sound("champions/solstice_q_impact", "hit", 2)
def sunbolt_hit(r):
    return room(r, mix(ignite(r, 0.35, 1.0), thud(0.3, 170, 55, 0.08), smack(r, 0.05, 600, 6000, 0.01), sun(r, 0.45, 0.6, [(0, 1), (0.45, 0)]) * 0.8), "deck")


@sound("champions/solstice_q_night_impact", "hit", 2)
def moonbolt_hit(r):
    # The slow: moonstone closes round the feet.
    return room(r, mix(strike(r, "glass", 700, 0.4, 0.9, 0.35) * 0.7, thud(0.28, 160, 58, 0.07), horns(r, 0.5), moon(r, 0.45, [(0, 1), (0.45, 0)]) * 0.6), "deck")


@sound("champions/solstice_q_dual_impact", "hit", 2)
def eclipse_bolt_hit(r):
    return room(r, mix(ignite(r, 0.35, 1.0) * 0.8, thud(0.3, 170, 55, 0.08), horns(r, 0.4) * 0.8, strike(r, "glass", 700, 0.4, 0.9, 0.35) * 0.5), "deck")


@sound("champions/solstice_w")
def noon(r):
    # The sun climbs for half a second and then beats down.
    climb = sweep_filter(pink(r, 0.55), glide(0.55, 220, 2400), 1.2) * line(0.55, (0, 0.1), (0.5, 1), (0.55, 0)) * 1.4
    return room(r, mix(toll(r, DAY, 1.0, 0.5) * 0.55, ignite(r, 0.3, 0.7) * 0.6, climb, at(mix(ignite(r, 0.5, 1.4), sun(r, 0.9, 1.4, [(0, 1), (0.35, 0.7), (0.9, 0)]) * 1.2), 0.5)), "deck")


@sound("champions/solstice_w_night")
def moonrise(r):
    # The same bell an octave down, and light gathering over the spot.
    return room(r, mix(toll(r, NIGHT, 1.1, 0.6) * 0.7, whoosh(r, 0.3, 500, 1800, 0.4, 1.8, 0.2) * 0.5, moon(r, 0.75, [(0, 0.1), (0.55, 1), (0.75, 0)], 587.3) * 1.3), "deck", 0.2)


@sound("champions/solstice_w_night_land", "land")
def moonrise_land(r):
    return room(r, mix(thud(0.45, 150, 48, 0.12), horns(r, 0.8) * 1.2, strike(r, "glass", 587, 0.9, 0.8, 0.5) * 0.6, toll(r, NIGHT, 1.0, 0.5) * 0.4, moon(r, 0.9, [(0, 1), (0.9, 0)]) * 0.6), "cave", 0.18)


@sound("champions/solstice_e")
def twilight(r):
    # She folds behind the night sleeve and is somewhere else.
    return room(r, mix(cloth(r, 0.25, 0.7) * 0.7, suck(r, 0.12, 300, 3000, 1.2) * 0.9, at(whoosh(r, 0.35, 500, 2600, 0.15, 1.3, 0.4), 0.08) * 0.8, toll(r, NIGHT * 1.498, 0.7, 0.35) * 0.4), "deck")


@sound("champions/solstice_e_land", "land")
def twilight_land(r):
    # Day breaks on one side of the landing and night falls on the other.
    return room(r, mix(ignite(r, 0.45, 1.2), thud(0.4, 150, 50, 0.1), at(strike(r, "glass", 784, 0.6, 0.8, 0.4), 0.02) * 0.6, sun(r, 0.6, 0.9, [(0, 1), (0.6, 0)]) * 0.7, at(moon(r, 0.7, [(0, 1), (0.7, 0)]), 0.04) * 0.8), "deck")


@sound("champions/solstice_r", "ult")
def longest_day(r):
    # Both bodies rise beside her and both bells ring.
    d = 2.2
    up = sweep_filter(pink(r, 0.5), glide(0.5, 160, 1900), 1.1) * line(0.5, (0, 0.2), (0.45, 1), (0.5, 0)) * 1.2
    return room(r, mix(ignite(r, 0.5, 1.6), burst(r, 0.9, 110, 38, 0.2) * 0.8, up, toll(r, DAY, 2.0, 0.8) * 0.7, at(toll(r, NIGHT, 2.0, 0.8), 0.14) * 0.8, at(sun(r, d, 1.3, [(0, 0), (0.15, 1), (1.0, 0.6), (d, 0)]), 0.1), at(moon(r, d, [(0, 0), (0.3, 1), (1.2, 0.6), (d, 0)]), 0.15) * 0.9), "hangar", 0.2)


@sound("champions/solstice_passive_day", "soft")
def day(r):
    return room(r, mix(toll(r, DAY, 0.9, 0.5) * 0.8, ignite(r, 0.35, 0.6) * 0.6, sun(r, 0.6, 0.6) * 0.5), "deck")


@sound("champions/solstice_passive_night", "soft")
def night(r):
    return room(r, mix(toll(r, NIGHT, 0.9, 0.35) * 0.9, moon(r, 0.7) * 0.7), "deck")


@sound("champions/solstice_passive_dual", "soft")
def dual(r):
    return room(r, mix(toll(r, DAY, 0.9, 0.4) * 0.7, at(toll(r, NIGHT, 0.9, 0.4), 0.12) * 0.8, shimmer(r, 0.7, [1174.7, 1760, 2349.3]) * 0.4), "deck")


@sound("champions/solstice_fall", "land")
def fall(r):
    # The robes fold at 0.55 s; the sun gutters and the moon drops and cracks.
    gutter = sun(r, 1.0, 0.8, [(0, 0.8), (1.0, 0)]) * slow(r, 1.0, 12, 0.1, 1.0)
    down = mix(thud(0.35, 125, 52, 0.09), cloth(r, 0.4, 1.0) * 1.2)
    return room(r, mix(gutter * 0.6, at(down, 0.55), at(mix(strike(r, "glass", 660, 0.7, 0.9, 0.4), shards(r, 0.5, None, 2300, None, 0.6, "glass") * 0.6), 0.95) * 0.7, at(toll(r, NIGHT * 0.75, 1.3, 0.6), 1.0) * 0.6), "cave", 0.2)
