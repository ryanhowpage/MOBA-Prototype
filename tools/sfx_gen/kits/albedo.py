"""Albedo: polished mirror plate. Everything he does rings like a blade drawn across glass."""
from build import sound
from studio import *

SILVER = 1046.5


def shing(r, f=SILVER, d=0.9, rise=0.05):
    """A mirror catching the light: a quick bright scrape that ends in a thin, clean ring."""
    drawn = sweep_filter(white(r, rise), glide(rise, 2200, 7500), 2.5) * np.linspace(0, 1, n_of(rise)) ** 1.5 * 1.4
    ring = mix(strike(r, "steel", f, d, 0.7, 0.5), strike(r, "glass", f * 1.5, d, 0.6, 0.35) * 0.6, strike(r, "steel", f * 2.01, d * 0.7, 0.8, 0.3) * 0.35)
    return mix(drawn, at(ring, rise))


def armor(r, f=210, d=0.5):
    """White plate over a heavy body."""
    return mix(strike(r, "plate", f, d, 0.7, 0.5), strike(r, "plate", f * 2.3, d * 0.6, 0.9, 0.35) * 0.45, thump(0.26, 150, 58, 0.075), smack(r, 0.05, 500, 6000, 0.008) * 0.6)


def bulb(r, size=1.0):
    """A flash bulb: the pop, the burnt air, and the glass tinkling as it cools."""
    pop = mix(bp(white(r, 0.12), 900, 12000) * decay(0.12, 0.018 * size, 0.0003) * 3.2, thump(0.2 * size, 260, 80, 0.045 * size) * 0.9)
    air = gas(r, 0.5 * size, line(0.5 * size, (0, 5200), (0.5 * size, 1500)), 0.6, [(0, 1), (0.12, 0.4), (0.5 * size, 0)], 0.2) * 0.8
    return mix(pop, air)


def splinters(r, d=0.5, rate=90):
    return shards(r, d, [(0, rate), (d, 5)], 2600, None, 0.8, "glass")


@sound("attacks/albedo", "attack", 3)
def attack(r):
    # The gauntlet hammers down.
    return room(r, mix(whoosh(r, 0.13, 130, 560, 0.8) * 0.7, at(mix(armor(r, 190, 0.35) * 1.1, shing(r, 1318, 0.3, 0.01) * 0.3), 0.035)), "deck")


@sound("champions/albedo_q")
def flash(r):
    # The shield face comes out at 0.03 s and the whole cone goes white.
    return room(r, mix(armor(r, 250, 0.35) * 0.7, at(bulb(r, 1.2), 0.028) * 1.2, at(shing(r, 1568, 1.0, 0.02), 0.03) * 0.8, at(splinters(r, 0.45, 40), 0.1) * 0.5), "deck")


@sound("champions/albedo_w")
def mirror_plate(r):
    # The shield's edge is driven into the deck at 0.045 s; three plates lock and start to turn round him.
    d = 1.25
    turn = mix(*[at(shing(r, f, 0.6, 0.07) * a, t) for f, a, t in ((784, 0.8, 0.09), (988, 0.7, 0.17), (1175, 0.7, 0.25))])
    orbit = sweep_filter(white(r, d), 2600 + 900 * tone(np.full(n_of(d), 2.6)), 5.0) * (0.5 + 0.5 * tone(np.full(n_of(d), 2.6 * 3))) * line(d, (0, 0), (0.3, 1), (d, 0)) * 0.7
    return room(r, mix(at(mix(armor(r, 128, 0.8) * 1.1, strike(r, "stone", 300, 0.15, 0.9, 1.6) * 0.6), 0.04), turn, at(orbit, 0.15)), "deck")


@sound("champions/albedo_e")
def step_in(r):
    # A long stride into a shoulder charge, his own image left ringing behind him, then the mirrors fold round them both.
    run = mix(whoosh(r, 0.3, 150, 900, 0.45, 1.0, 0.8), *[at(armor(r, 260 + 30 * i, 0.2) * 0.4, 0.02 + 0.085 * i) for i in range(3)])
    images = mix(*[at(shing(r, 1760 * 0.84 ** i, 0.25, 0.02) * (0.45 - 0.1 * i), 0.05 + 0.055 * i) for i in range(4)])
    shut = mix(armor(r, 170, 0.6), shing(r, 880, 1.0, 0.06) * 0.8, at(shing(r, 1318, 0.8, 0.04), 0.06) * 0.5)
    return room(r, mix(run, images, at(shut, 0.27)), "deck")


@sound("champions/albedo_r", "ult")
def white_out(r):
    # The shield goes overhead by 0.08 s; tiles unfold up the dome until it closes with a flash, and the sky keeps ringing.
    d = 2.3
    tiles = scatter(r, 0.36, [(0, 60), (0.3, 170), (0.36, 40)], lambda q: strike(q, "glass", q.uniform(900, 2600), 0.16, 0.8, 0.2), [(0, 0.3), (0.3, 1), (0.36, 1)], 0.4) * 0.5
    f = np.full(n_of(d), 392.0)
    bowl = sum(tone(f * m * k) * g for m, g in ((1, 1.0), (2.71, 0.5), (5.1, 0.2)) for k in (1.0, 1.004)) * line(d, (0, 0), (0.2, 1), (0.8, 0.35), (d, 0)) * slow(r, d, 4, 0.4, 1.0) * 0.2
    haze = bp(pink(r, d), 900, 5200) * slow(r, d, 3, 0.4, 1.0) * line(d, (0, 0), (0.1, 1), (0.8, 0.5), (d, 0)) * 0.5
    return room(r, mix(whoosh(r, 0.22, 150, 900, 0.8) * 0.7, armor(r, 150, 0.4) * 0.6, tiles, at(mix(bulb(r, 1.8) * 1.3, boom(r, 1.0, 105, 36, 0.24) * 0.9, shing(r, 784, 1.8, 0.03) * 0.7), 0.3), at(bowl, 0.22), at(haze, 0.32)), "hangar", 0.2)


@sound("champions/albedo_passive_reflect_damage", "soft", 2)
def reflect(r):
    # Light thrown back off the plate.
    f = r.choice([1318.5, 1568.0])
    return room(r, mix(shing(r, f, 0.5, 0.012), at(splinters(r, 0.2, 60), 0.02) * 0.5, thump(0.1, 220, 110, 0.03) * 0.5), "tight")


@sound("champions/albedo_fall", "land")
def fall(r):
    # The panels fold shut one after another, the shield slips and lands at 0.85 s, and he slumps over it at 1.3 s.
    panels = mix(*[at(armor(r, 330 + 40 * i, 0.2) * 0.35, 0.02 + 0.2 * i) for i in range(4)])
    drop = mix(armor(r, 105, 1.0) * 1.2, strike(r, "steel", 523, 1.2, 0.6, 0.8) * 0.5, splinters(r, 0.7, 60) * 0.5)
    return room(r, mix(panels, at(cloth(r, 0.3, 1.0), 0.45) * 0.5, at(drop, 0.86), at(armor(r, 138, 0.7), 1.3) * 0.75), "deck")
