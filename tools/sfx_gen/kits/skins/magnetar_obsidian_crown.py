"""Obsidian Crown, Magnetar's Deep Space skin: glass scraping over glass, and
the low hum of a very strong magnet."""
from build import sound
from studio import *
from kits.skins._festival import *

NAME = "skins/magnetar_obsidian_crown_"


def blade(r, f=900, d=0.4):
    """A slab of black glass set down on its edge."""
    return mix(strike(r, "glass", f, d, 0.9, 0.12), strike(r, "stone", f * 0.55, 0.12, 0.9, 1.5) * 0.7, bp(white(r, 0.04), 900, 6500) * decay(0.04, 0.008, 0.0004) * 0.6)


def bristle(r, count, step, f=1000, up=1.06):
    """Blades coming up through the deck, one after another."""
    return mix(*[at(blade(r, f * up ** i * r.uniform(0.95, 1.05), 0.3), step * i) * 0.95 ** i for i in range(count)])


def shatter(r, d=0.5, f=1900):
    return mix(bp(white(r, 0.12), 1000, 8500) * decay(0.12, 0.02, 0.0004) * 1.1, splinter(r, d, [(0, 170), (d, 16)], f, [(0, 1), (d, 0.25)]) * 0.9, glass(r, f * 0.42, 0.4, 0.10) * 0.6)


def ring(r, d=1.0, f=311.0):
    """The crown, touched: a dark bell with a false note in it."""
    return mix(strike(r, "bell", f, d, 0.6, 0.22), strike(r, "glass", f * 2.12, d, 0.7, 0.22) * 0.6)


@sound(NAME + "attack", "attack", 3)
def attack(r):
    return room(r, mix(whoosh(r, 0.16, 1200, 4200, 0.3, 2.0, 0.2) * 0.8, glass(r, 1500, 0.2, 0.08) * 0.8, scrape(r, 0.10, 2400, 3600) * 0.5, hum(r, 0.18, 110) * 0.4), "tight", 0.18)


@sound(NAME + "hit", "hit", 2)
def hit(r):
    return room(r, mix(shatter(r, 0.16, 2300) * 0.8, thud(0.16, 190, 88, 0.04) * 0.9), "tight")


@sound(NAME + "q")
def q(r):
    # The spear goes, and the crack runs out behind it with glass coming up on both sides.
    return room(r, mix(scrape(r, 0.3, 1500, 3800, [(0, 0.3), (0.08, 1), (0.3, 0)]) * 0.9, hum(r, 0.55, 92, [(0, 1), (0.55, 0)]) * 0.7, whoosh(r, 0.35, 500, 2600, 0.3, 1.6, 0.4) * 0.8, at(bristle(r, 7, 0.045, 850), 0.05) * 0.55), "deck")


@sound(NAME + "q_impact", "hit", 2)
def q_impact(r):
    return room(r, mix(shatter(r, 0.32) * 0.9, thud(0.24, 170, 70, 0.06), blade(r, 700, 0.3) * 0.7), "tight")


@sound(NAME + "w")
def w(r):
    # Glass bursts out of the deck in three rows, away from her.
    rows = mix(*[at(mix(bristle(r, 4, 0.012, 640 + 170 * i, 1.09), shatter(r, 0.25, 1700 + 300 * i) * 0.4), 0.05 * i) * (1 - 0.15 * i) for i in range(3)])
    return room(r, mix(burst(r, 0.5, 150, 54, 0.1), rows * 0.8, hum(r, 0.6, glide(0.6, 120, 62), [(0, 1), (0.6, 0)]) * 0.6), "deck")


@sound(NAME + "e")
def e(r):
    # The blades lean in, scraping, until they shut at 0.6 s.
    d = 0.6
    return room(r, mix(scrape(r, d, 1100, 3600, [(0, 0.2), (d * 0.9, 1), (d, 0)]) * 0.8, hum(r, d, glide(d, 58, 128), [(0, 0.3), (d * 0.92, 1), (d, 0)]) * 0.8, bristle(r, 8, 0.065, 620, 1.05) * 0.35, suck(r, d, 200, 2200, 2.5) * 0.5), "tight")


@sound(NAME + "e_land", "land")
def e_land(r):
    return room(r, mix(thud(0.35, 160, 58, 0.09), *[at(blade(r, 720 + 130 * i, 0.3), 0.008 * i) * 0.6 for i in range(5)], shatter(r, 0.3, 2100) * 0.6), "deck")


@sound(NAME + "r", "ult")
def ultimate(r):
    # The crown hangs over them for three seconds, turning faster, and the hum climbs. At the very end it drops.
    d = 2.95
    f = glide(d, 52, 138, 1.6)
    turn = 0.55 + 0.45 * np.sin(2 * math.pi * np.cumsum(glide(d, 1.4, 9.0, 1.8)) / SR)
    edge = sweep_filter(white(r, d), glide(d, 1300, 3600), 8.0) * turn * line(d, (0, 0.15), (2.4, 1), (d, 0.6)) * 1.1
    grains = splinter(r, d - 0.5, [(0, 6), (d - 0.5, 60)], 2400, [(0, 0.4), (d - 0.5, 1)]) * 0.45
    return room(r, mix(ring(r, 1.3) * 0.7, hum(r, d, f, [(0, 0.5), (0.4, 0.7), (2.75, 1.2), (d, 0)]) * 1.1, edge * 0.8, grains, at(ring(r, 0.9, 330), 1.1) * 0.35, at(ring(r, 0.8, 370), 2.0) * 0.4, bristle(r, 5, 0.03, 700) * 0.4), "hangar", 0.16)


@sound(NAME + "r_land", "ult_land")
def r_land(r):
    # It comes down through the deck and a throne of black glass goes up.
    up = mix(*[at(bristle(r, 5, 0.013, 480 + 120 * i, 1.08), 0.05 * i) * (1 - 0.12 * i) for i in range(4)])
    rain = splinter(r, 1.0, [(0, 90), (1.0, 8)], 2500, [(0, 1), (1.0, 0.15)])
    return room(r, mix(burst(r, 1.1, 118, 40, 0.24), smack(r, 0.08, 500, 7000, 0.016), up * 0.8, at(shatter(r, 0.6, 1500), 0.04) * 0.7, at(rain, 0.25) * 0.4, ring(r, 1.5, 233) * 0.6, hum(r, 0.9, glide(0.9, 130, 48), [(0, 1), (0.9, 0)]) * 0.6), "hangar", 0.2)


@sound(NAME + "passive_charged_on", "soft")
def charged(r):
    return room(r, mix(hum(r, 0.5, glide(0.5, 80, 150)) * 0.8, bristle(r, 4, 0.06, 1100, 1.12) * 0.5, scrape(r, 0.4, 2200, 3400) * 0.4), "tight")


@sound(NAME + "passive_flux_pop", "soft")
def pop(r):
    return room(r, mix(shatter(r, 0.3, 2200) * 0.7, at(scrape(r, 0.3, 3200, 1500, [(0, 1), (0.3, 0)]), 0.02) * 0.6, hum(r, 0.4, glide(0.4, 150, 80), [(0, 1), (0.4, 0)]) * 0.7), "tight")


@sound(NAME + "fall", "land")
def fall(r):
    # She breaks from the feet up, the heap is down by 1.1 s, and at 1.47 s the crown drops into it, hops and rings out.
    break_ = scatter(r, 1.0, [(0, 9), (0.5, 34), (1.0, 14)], lambda q: mix(blade(q, q.uniform(500, 1300), 0.2) * 0.7, splinter(q, 0.06, 60, 2300) * 0.3), None, 0.5)
    spin = mix(*[at(strike(r, "glass", 930 * r.uniform(0.98, 1.02), 0.16, 0.85, 0.10), 1.58 + 0.3 * (1 - 0.85 ** i)) * 0.85 ** i for i in range(8)])
    return room(r, mix(shatter(r, 0.4, 1600) * 0.8, at(break_, 0.05) * 0.7, hum(r, 1.4, glide(1.4, 120, 44), [(0, 0.9), (1.4, 0)]) * 0.6, at(thud(0.35, 125, 54, 0.09), 0.95) * 0.7, at(ring(r, 0.8, 294), 1.47) * 0.8, spin * 0.5), "cave", 0.16)
