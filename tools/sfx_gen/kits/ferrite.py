"""Ferrite: rusted ore boulders, iron filings and a horseshoe magnet."""
from build import sound
from studio import *


def ore(r, size=1.0, d=0.5):
    """A lump of raw iron: stone's crack with metal's dull ring in it."""
    return mix(strike(r, "stone", 210 / size, d, 0.85, 1.2), strike(r, "iron", 247 / size, d, 0.75, 0.45) * 0.8, thump(0.3, 135 / size, 48, 0.08, 1.7), smack(r, 0.04, 500, 4500, 0.008) * 0.6)


def filings(r, d, amp=None, rate=130):
    """Iron dust standing up and rushing: hundreds of tiny needles."""
    return scatter(r, d, rate, lambda q: strike(q, "steel", q.uniform(2600, 7000), 0.03, 0.9, 0.05), amp or [(0, 0), (d * 0.4, 1), (d, 0)], 0.5) * 0.55


def magnet(r, d, f=100, amp=None):
    """The magnet pulling: a thick mains hum."""
    x = lp(tone(np.full(n_of(d), float(f)), shape="saw"), 520) + 0.4 * tone(np.full(n_of(d), f * 2.01))
    return x * slow(r, d, 8, 0.7, 1.0) * 0.5 * (line(d, *amp) if amp else bell(d, 0.4, 1.0))


@sound("attacks/ferrite", "attack", 3)
def attack(r):
    return room(r, mix(whoosh(r, 0.14, 110, 500, 0.8) * 0.6, at(ore(r, 0.95, 0.4), 0.035), at(filings(r, 0.2, [(0, 1), (0.2, 0)]), 0.05) * 0.5), "deck")


@sound("champions/ferrite_q")
def ore_throw(r):
    # A plate torn off his own chest, over his head and gone at 0.1 s.
    tear = mix(groan(r, 0.12, 160, 1.0, [(0, 1), (0.12, 0.4)], (380, 860, 1900)), smack(r, 0.05, 700, 6000, 0.012), ore(r, 0.6, 0.2) * 0.7)
    spin = whoosh(r, 0.5, 170, 900, 0.25, 1.2, 0.7) * (0.6 + 0.4 * np.sin(2 * math.pi * 13 * tt(0.5)))
    return room(r, mix(tear, at(spin, 0.09) * 1.2, at(rubble(r, 0.3, 800), 0.06) * 0.35), "deck")


@sound("champions/ferrite_q_impact", "hit", 2)
def ore_hit(r):
    return room(r, mix(ore(r, 0.85, 0.5), rubble(r, 0.45, 640) * 0.6, strike(r, "plate", 520, 0.25, 0.9, 0.3) * 0.35), "deck")


@sound("champions/ferrite_w")
def polarity(r):
    # The magnet swings up and his plates lift off his skin and hang there.
    lift = mix(*[at(ore(r, r.uniform(0.55, 0.8), 0.25), 0.05 + 0.05 * i) * 0.45 for i in range(4)])
    return room(r, mix(strike(r, "iron", 130, 0.9, 0.6, 1.0) * 0.6, magnet(r, 1.2, 100, [(0, 0), (0.15, 1), (0.8, 0.8), (1.2, 0)]) * 1.3, filings(r, 0.9), lift), "deck")


@sound("champions/ferrite_e")
def rail_slide(r):
    # Surfing on a rail of filings, ore feet grinding all the way.
    d = 0.8
    skid = (bp(white(r, d), 900, 5200) * 0.5 + bp(pink(r, d), 160, 700) * 1.2) * slow(r, d, 30, 0.3, 1.0) * line(d, (0, 0), (0.05, 1), (0.6, 0.7), (d, 0))
    return room(r, mix(ore(r, 0.8, 0.3) * 0.7, skid, magnet(r, d, 130) * 0.9, filings(r, d) * 1.0, strike(r, "steel", 294, d, 0.6, 0.6) * 0.3), "deck")


@sound("champions/ferrite_r", "ult")
def slam_wind(r):
    # Drawn in tight while iron rushes to him, stamped down at 0.5 s.
    d = 0.6
    return room(r, mix(magnet(r, d, 78, [(0, 0.4), (0.5, 1), (d, 0)]) * 1.4, filings(r, d, [(0, 0.2), (0.5, 1.2), (d, 0)], 240) * 1.2, suck(r, 0.5, 120, 1100, 1.6), ore(r, 0.8, 0.3) * 0.4), "deck")


@sound("champions/ferrite_r_land", "ult_land")
def slam(r):
    return room(r, mix(boom(r, 1.5, 90, 28, 0.38) * 1.2, ore(r, 1.4, 1.4) * 1.1, strike(r, "iron", 98, 1.8, 0.8, 1.2) * 0.7, at(rubble(r, 1.2, 400), 0.03) * 0.8, at(filings(r, 1.0, [(0, 1), (1.0, 0)], 220), 0.04) * 0.8), "hangar", 0.2)


@sound("champions/ferrite_passive_repel", "soft")
def repel(r):
    return room(r, mix(magnet(r, 0.35, 200, [(0, 1), (0.35, 0)]), ore(r, 0.55, 0.2) * 0.5, filings(r, 0.25, [(0, 1), (0.25, 0)]) * 0.8), "deck")


@sound("champions/ferrite_fall", "land")
def fall(r):
    # He comes apart from the knees up from 0.4 s; the magnet drops off his back at 1.0 s.
    lumps = mix(*[at(ore(r, r.uniform(0.8, 1.25), 0.5), 0.42 + 0.1 * i + r.uniform(0, 0.03)) * (0.7 + 0.08 * i) for i in range(5)])
    horseshoe = mix(strike(r, "iron", 196, 1.4, 0.8, 1.3), strike(r, "iron", 311, 1.0, 0.8, 1.0) * 0.5)
    return room(r, mix(magnet(r, 0.5, 90, [(0, 1), (0.5, 0)]) * 0.7, lumps, at(rubble(r, 1.0, 430), 0.5) * 0.7, at(horseshoe, 1.0) * 0.8, at(horseshoe, 1.17) * 0.3, at(filings(r, 0.6, [(0, 1), (0.6, 0)]), 0.8) * 0.5), "deck")
