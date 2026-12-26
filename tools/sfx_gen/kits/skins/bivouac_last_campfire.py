"""Last Campfire, Bivouac's Flagship skin: a small fire, then the fire and the
crickets round it, then the bear that was breathing behind them all along."""
from kits.skins._small_heroes import *

each = grows("skins/bivouac_last_campfire_")


def night(r, form, d, amp=None):
    """What else is out there: nothing, crickets, or the bear."""
    if form == 1:
        return np.zeros(n_of(d))
    bugs = crickets(r, d, 4100, amp) * 0.35
    return bugs if form == 2 else mix(bugs * 0.6, breath(r, d, 1.0, amp) * 0.9)


def flare(r, form, d, amp=None):
    return mix(fire(r, d, 0.35 + 0.2 * form, amp or [(0, 1), (d * 0.4, 0.6), (d, 0)], 1.3), pops(r, d, 18 + 6 * form, [(0, 1), (d, 0.2)]) * 0.7)


def log(r, f=260, d=0.25):
    return mix(strike(r, "wood", f * r.uniform(0.94, 1.06), d, 0.7, 1.0), smack(r, 0.04, 400, 3500, 0.008) * 0.5)


@each("attack", (0.34, 0.36, 0.42), "attack", (3, 1, 2))
def attack(r, form):
    # A burning stick swung.
    paw = mix(thud(0.22, 140, 60, 0.06), bear(r, 0.26, r.uniform(1.0, 1.25)) * 0.8) if form == 3 else log(r)
    return room(r, mix(whoosh(r, 0.2, 260, 1300, 0.35) * 0.7, at(paw, 0.05), at(flare(r, form, 0.25), 0.03) * 0.7), "tight")


@each("q", (0.7, 0.75, 0.82))
def embers(r, form):
    # A pot tipped over the coals: they spit.
    spit = gas(r, 0.45, 2300, 0.7, [(0, 0.8), (0.1, 1), (0.45, 0)]) * 0.5
    return room(r, mix(ignite(r, 0.3, 0.6) * 0.7, flare(r, form, 0.65), at(spit, 0.05), night(r, form, 0.75), log(r, 320) * 0.5), "deck")


@each("q_impact", (0.4, 0.45), "hit", (2, 1), (1, 3))
def embers_hit(r, form):
    return room(r, mix(pops(r, 0.3, 60, [(0, 1), (0.3, 0.1)]), thud(0.2, 170, 80, 0.045) * 0.8, gas(r, 0.25, 2600, 0.7) * 0.4, night(r, form, 0.3) * 0.5), "tight")


@each("w", (0.8, 0.95), "cast", 1, (1, 3))
def blanket(r, form):
    # A blanket round the shoulders, and the fire leans closer.
    return room(r, mix(cloth(r, 0.4, 1.0) * 1.4, cloth(r, 0.14, 0.8) * 1.6, at(flare(r, form, 0.55, [(0, 0), (0.15, 1), (0.55, 0)]), 0.1) * 0.8, at(swell(r, 0.6, [196.0, 293.7, 392.0], None, 1100), 0.08) * 0.5, night(r, form, 0.8)), "deck")


@each("e", (0.75, 0.85), "cast", 1, (1, 3))
def leap(r, form):
    voice = bear(r, 0.55, 1.05) * 1.4 if form == 3 else np.zeros(1)
    return room(r, mix(log(r, 200), thud(0.18, 150, 80, 0.04) * 0.7, at(whoosh(r, 0.55, 180, 1100, 0.45) * 0.9, 0.03), at(cloth(r, 0.35, 0.8), 0.1), pops(r, 0.4, 14) * 0.5, voice), "deck")


@each("e_impact", 0.42, "hit", 1, (1,))
def leap_hit(r, form):
    return room(r, mix(thud(0.3, 140, 55, 0.07), cloth(r, 0.2, 1.0), log(r, 230) * 0.6, pops(r, 0.2, 40) * 0.5), "tight")


@each("r", (1.5, 1.75), "ult", 1, (2, 3))
def camp(r, form):
    # The fire goes up tall at 0.25 s and the dark sits down round it.
    tall = mix(ignite(r, 0.5, 1.3), at(flare(r, form, 1.3, [(0, 1), (0.5, 0.7), (1.3, 0)]), 0.08))
    who = bear(r, 1.2, 0.95, 0.9, [(0, 0), (0.12, 1), (0.7, 0.8), (1.2, 0)]) * 2.0 if form == 3 else swell(r, 1.2, [146.8, 220.0, 293.7], None, 1000) * 0.8
    return room(r, mix(log(r, 180) * 0.7, at(log(r, 210), 0.09) * 0.6, at(tall, 0.22), at(who, 0.30), at(thud(0.5, 110, 45, 0.12), 0.25) * 0.8, at(night(r, 2, 1.0), 0.7) * 0.9), "hangar", 0.16)


@each("r_pop", 0.85, "land", 1, (2,))
def camp_breaks(r, form):
    # The logs come down.
    return room(r, mix(log(r, 170, 0.4), at(log(r, 230), 0.07), at(log(r, 200), 0.17) * 0.8, burst(r, 0.6, 110, 42, 0.13) * 0.7, pops(r, 0.8, [(0, 70), (0.8, 6)], [(0, 1), (0.8, 0.3)]), gas(r, 0.6, 1800, 0.6) * 0.4), "deck")


@each("r_deflate", 0.72, "soft", 1, (2,))
def camp_out(r, form):
    # Water on the coals, and the crickets carry on.
    return room(r, mix(gas(r, 0.6, 2000, 0.6, [(0, 1), (0.6, 0)]) * 0.8, bp(pink(r, 0.3), 300, 1400) * bell(0.3, 0.2) * 1.6, at(crickets(r, 0.7), 0.12) * 0.6), "deck")


@each("passive_off", 0.45, "soft", 1, (1,))
def cold(r, form):
    # One coal goes out.
    return room(r, mix(gas(r, 0.35, 2400, 0.7, [(0, 1), (0.35, 0)]) * 0.7, log(r, 380, 0.12) * 0.5, pops(r, 0.2, 14) * 0.6), "tight")


@each("fall", (1.75, 1.85), "land", 1, (1, 3))
def fall(r, form):
    # The fire burns down. Bivouac sits down hard at 0.46 s, bounces, and has tipped over by 1.42;
    # the lantern goes at 1.57. At the end the bear lies down round them.
    low = flare(r, 1, 1.2, [(0, 0.6), (0.6, 0.4), (1.2, 0)]) * 0.6
    body = mix(thud(0.35, 130, 56, 0.09), cloth(r, 0.35, 1.0) * 1.2)
    who = mix(at(breath(r, 0.7, 1.1), 1.0) * 1.2, at(thud(0.45, 95, 48, 0.13), 1.36), at(bear(r, 0.6, 0.8, 0.5) * 0.5, 1.0)) if form == 3 else at(crickets(r, 0.75), 0.95) * 0.5
    return room(r, mix(low, at(body, 0.46) * 1.2, at(thud(0.2, 150, 75, 0.045), 0.67) * 0.5, at(cloth(r, 0.45, 1.0), 0.9), at(mix(thud(0.3, 135, 60, 0.08), cloth(r, 0.2, 0.8)), 1.38), at(gas(r, 0.2, 2600, 0.7, [(0, 1), (0.2, 0)]) * 0.35, 1.54), who), "deck")


@each("death", 0.75, "land", 1, (1,))
def asleep(r, form):
    # A long breath, out.
    return room(r, mix(breath(r, 0.7, 0.75) * 1.0, throat(r, 0.6, glide(0.6, 170, 105), [(500, 380, 1.0), (1100, 900, 0.5)], 0.3, 0.6, [(0, 0), (0.08, 0.7), (0.6, 0)]) * 0.5), "deck")
