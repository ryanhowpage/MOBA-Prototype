"""Geyser: pressure under ice. A crust that cracks, a kettle coming to the boil, and then water."""
from build import sound
from studio import *


def bubbles(r, d, rate=40, amp=None, lo=260, hi=900):
    """Water boiling up under the floor."""
    def one(q):
        f, w = q.uniform(lo, hi), q.uniform(0.02, 0.06)
        return tone(glide(w, f, f * 1.7)) * decay(w, w * 0.3, 0.004) * 0.7
    return scatter(r, d, rate, one, amp, 0.5)


def crust(r, size=1.0, d=0.3):
    """Plates of frozen ground jumping apart."""
    return mix(ice_crack(r, d * 0.6, 820 / size, 1.3, 8) * 0.9, strike(r, "stone", 240 / size, 0.2, 0.8, 2.0) * 0.8, thump(0.24, 145 / size, 52, 0.065) * 0.8)


def press(r, d, amp=None):
    """Pressure building: a rumble climbing, a kettle's thin steam on top."""
    low = sweep_filter(pink(r, d), glide(d, 70, 260, 1.6), 1.6) * 2.4 * slow(r, d, 17, 0.4, 1.0)
    steam = gas(r, d, glide(d, 1800, 4200), 1.4, None, 0.3) * 0.35
    return mix(low, steam, bubbles(r, d, [(0, 12), (d, 80)])[:n_of(d)] * 0.6) * line(d, *(amp or [(0, 0.05), (d * 0.95, 1), (d, 0.6)]))


def jet(r, d, size=1.0, amp=None):
    """The column going up: a wall of water with steam torn off it."""
    a = amp or [(0, 0), (0.025, 1), (d * 0.45, 0.6), (d, 0)]
    water = sweep_filter(pink(r, d), 520 / size ** 0.5 * slow(r, d, 12, 0.7, 1.6), 0.7) * 2.6 + lp(pink(r, d), 200, 2) * slow(r, d, 20, 0.5, 1.0) * 2.0 * size ** 0.5
    spray = bp(white(r, d), 2400, 8000) * slow(r, d, 28, 0.3, 1.0) * 0.5
    drops = scatter(r, d, 60, lambda q: tone(glide(0.02, q.uniform(900, 2400), q.uniform(1800, 3600))) * decay(0.02, 0.005, 0.001), [(0, 0.2), (d, 1)], 0.5)[:n_of(d)] * 0.35
    return (water + spray + drops) * line(d, *a)


def erupt(r, size=1.0, d=1.0):
    return mix(crust(r, size, 0.3), thump(0.45 * size, 125 / size ** 0.5, 38, 0.13 * size, 2.0) * 1.1, jet(r, d, size) * 1.1)


@sound("attacks/geyser", "attack", 3)
def attack(r):
    # Two front legs stab down; a vent spits.
    legs = mix(crust(r, 0.7, 0.12), at(crust(r, 0.62, 0.1), 0.03) * 0.7)
    return room(r, mix(whoosh(r, 0.08, 300, 1200, 0.8) * 0.4, at(legs, 0.015), at(gas(r, 0.16, 3000, 0.8, [(0, 1), (0.16, 0)]), 0.03) * 0.5), "tight")


@sound("champions/geyser_q")
def crackline(r):
    # Both legs slam at 0.1 s, the crack runs out down the line, the ground boils, and at 1 s it all goes up.
    run = mix(*[at(mix(ice_crack(r, 0.05, 1300 * 0.93 ** i, 1.2, 4), strike(r, "ice", 640 * 0.94 ** i, 0.25, 0.8, 0.9) * 0.5) * (1.0 - 0.06 * i), 0.13 + 0.035 * i) for i in range(9)])
    return room(r, mix(whoosh(r, 0.1, 160, 600, 0.8) * 0.5, at(crust(r, 1.2) * 1.0, 0.09), run * 0.8, at(press(r, 0.78), 0.22) * 0.8, at(erupt(r, 1.25, 0.95) * 1.25, 0.99)), "deck")


@sound("champions/geyser_w")
def steam_mantle(r):
    # The vents bang open and white steam wraps the shell.
    d = 1.4
    flaps = mix(*[at(mix(strike(r, "iron", 280 + 40 * i, 0.3, 0.8, 0.25), strike(r, "ice", 520, 0.2, 0.7, 0.6) * 0.4), 0.02 + 0.035 * i) for i in range(3)])
    steam = mix(gas(r, d, line(d, (0, 3800), (0.2, 2600), (d, 1500)), 0.6, [(0, 0), (0.06, 1), (0.6, 0.55), (d, 0)], 0.25), bp(pink(r, d), 220, 1100) * line(d, (0, 0), (0.06, 1), (d, 0)) * slow(r, d, 7, 0.5, 1.0) * 1.2)
    return room(r, mix(flaps, at(steam, 0.04) * 1.2, at(bubbles(r, 0.8, 34, [(0, 1), (0.8, 0.1)]), 0.1) * 0.5, thump(0.26, 140, 58, 0.08) * 0.8), "deck")


@sound("champions/geyser_e")
def blowhole(r):
    # A crouch, a column straight up under him, three quarters of a second in the air, and a landing that breaks the crust.
    ride = jet(r, 0.74, 1.1, [(0, 0), (0.05, 1), (0.45, 0.65), (0.74, 0.1)])
    return room(r, mix(bubbles(r, 0.1, 80) * 0.5, crust(r, 0.9, 0.12) * 0.6, at(ride, 0.03) * 1.1, at(whoosh(r, 0.3, 700, 220, 0.8), 0.46) * 0.5, at(mix(crust(r, 1.5, 0.4) * 1.3, thump(0.4, 125, 42, 0.12), at(shards(r, 0.4, [(0, 50), (0.4, 5)], 1500), 0.04) * 0.5), 0.765)), "deck")


@sound("champions/geyser_r", "ult")
def cryovolcano(r):
    # He rears up and stamps at 0.26 s; the first ring blows at 0.5 s, the second at 1 s, the last and biggest at 1.5 s.
    load = press(r, 1.5, [(0, 0.1), (0.48, 0.8), (0.5, 0.35), (0.98, 0.9), (1.0, 0.4), (1.5, 1)]) * 0.6
    rings = mix(*[at(erupt(r, s, 0.8 + 0.3 * i) * a, t) for i, (t, s, a) in enumerate(((0.495, 0.9, 0.55), (0.995, 1.25, 0.8), (1.495, 1.8, 1.6)))])
    return room(r, mix(groan(r, 0.3, glide(0.3, 40, 80), 0.6, None, (160, 340, 760)) * 0.6, at(crust(r, 1.6, 0.4) * 1.0, 0.24), load, rings, at(shards(r, 0.8, [(0, 60), (0.8, 4)], 1500), 1.55) * 0.5), "hangar", 0.16)


@sound("champions/geyser_passive", "soft", 2)
def eruption(r):
    return room(r, mix(erupt(r, 0.85, 0.7), at(shards(r, 0.3, [(0, 40), (0.3, 5)], 2000), 0.05) * 0.4), "deck")


@sound("champions/geyser_passive_crack", "soft", 2)
def crack_opens(r):
    # The warning: thin ice giving, and something bubbling under it.
    d = 0.8
    return room(r, mix(ice_crack(r, 0.25, 1500, 1.0, 8) * 0.9, at(ice_chirp(r, 0.25, 4200, 320, 0.07), 0.01) * 0.4, at(bubbles(r, d, [(0, 14), (d, 40)], [(0, 0.3), (d, 1)]), 0.1)[:n_of(d)] * line(d, (0, 1), (d * 0.85, 1), (d, 0)) * 0.6), "tight")


@sound("bodies/geyser_loop", "loop", 1, True)
def simmer(r):
    # His vents breathing over water that never quite boils.
    d = 6.6
    breath = (0.5 - 0.5 * np.cos(2 * np.pi * tt(d) / 2.0)) ** 2
    return mix(bp(white(r, d), 900, 4200) * breath * 0.5, bubbles(r, d, 11, None, 200, 620)[:n_of(d)] * 0.5, lp(pink(r, d), 260) * slow(r, d, 1.5, 0.5, 1.0) * 0.8)


@sound("champions/geyser_fall", "land")
def fall(r):
    # A last burst of steam lifts the shell (0.25 s), the legs fold, it settles at 0.8 s and frost seals it over.
    seal = scatter(r, 0.75, [(0, 30), (0.4, 80), (0.75, 10)], lambda q: strike(q, "ice", q.uniform(700, 2600), 0.12, 0.9, 0.5), [(0, 0.4), (0.4, 1), (0.75, 0.3)], 0.5) * 0.45
    return room(r, mix(jet(r, 0.7, 0.8, [(0, 0.3), (0.12, 1), (0.7, 0)]) * 0.5, at(gas(r, 0.7, line(0.7, (0, 3000), (0.7, 900)), 0.8, [(0, 1), (0.7, 0)]), 0.2) * 0.5, *[at(crust(r, 0.7, 0.08), 0.42 + 0.06 * i) * 0.3 for i in range(5)],
                       at(mix(crust(r, 1.6, 0.3), thump(0.45, 120, 42, 0.13), strike(r, "plate", 150, 0.6, 0.5, 0.5) * 0.6), 0.8) * 1.5, at(seal, 0.75), at(groan(r, 0.7, glide(0.7, 66, 26), 0.7, None, (140, 310, 680)), 0.85) * 0.7), "cave", 0.15)
