"""Sky Whale, Kite's Flagship skin: a paper kite flapping, then a flock of silk
birds, then the slow call of a whale over all of it."""
from kits.skins._small_heroes import *

each = grows("skins/kite_sky_whale_")


def string(r, f=392.0, d=0.35):
    """The kite's string plucked by the wind."""
    x = sum(tone(np.full(n_of(d), f * i)) * decay(d, 0.12 / i ** 0.5, 0.002) / i for i in range(1, 7))
    return ease_out(x * 0.5)


def air(r, form, d, rate=26, amp=None):
    """What is flying: paper, birds, or paper and birds and wide fins."""
    x = paper(r, d, rate, amp)
    if form == 1:
        return x
    x = mix(x * 0.5, wings(r, d, 34, amp) * 0.8, birds(r, d, 15, 3300, amp) * 0.55)
    return x if form == 2 else mix(x * 0.8, whoosh(r, d, 90, 520, 0.45, 0.9, 0.9) * 0.9)


@each("attack", (0.34, 0.36, 0.42), "attack", (3, 2, 2))
def attack(r, form):
    # A snap of the string.
    call = [np.zeros(1), at(bird(r, 3000 * r.uniform(0.9, 1.15)), 0.04) * 0.8, whale(r, 0.32, 260 * r.uniform(0.9, 1.15), 1.5) * 0.9][form - 1]
    return room(r, mix(string(r, 392 * r.uniform(0.94, 1.12), 0.25) * 0.6, smack(r, 0.04, 700, 5000, 0.007) * 0.8, at(whoosh(r, 0.22, 700, 2800, 0.25, 1.6, 0.3), 0.01), at(paper(r, 0.2, 44), 0.02) * 0.6, call), "tight")


@each("q", (0.65, 0.7, 0.85))
def gust(r, form):
    call = whale(r, 0.6, 210, 1.6) * 0.9 if form == 3 else np.zeros(1)
    return room(r, mix(whoosh(r, 0.5, 350, 2400, 0.3, 1.3, 0.5) * 1.1, air(r, form, 0.55, glide(0.55, 46, 20)), string(r, 330) * 0.5, call), "deck")


@each("q_impact", (0.38, 0.44), "hit", (2, 1), (1, 3))
def gust_hit(r, form):
    return room(r, mix(thud(0.22, 180, 74, 0.055), cloth(r, 0.18, 0.7) * 1.2, at(air(r, form, 0.24, 40), 0.02) * 0.9), "tight")


@each("w", (0.95, 1.1), "cast", 1, (1, 3))
def updraft(r, form):
    # The wind gets under it and it climbs.
    lift = whoosh(r, 0.85, 260, 1800, 0.55, 1.1, 0.6) * 0.9
    up = tune(lambda f: string(r, f, 0.4), (293.7, 392.0, 587.3), 0.12) * 0.7
    call = whale(r, 0.9, 175, 1.9) * 1.0 if form == 3 else np.zeros(1)
    return room(r, mix(lift, air(r, form, 0.85, glide(0.85, 18, 44), [(0, 0.3), (0.3, 1), (0.85, 0)]), up, call), "deck")


@each("e", (0.65, 0.8), "cast", 1, (1, 3))
def flare(r, form):
    # The kite spread wide and snapped shut on the air.
    slam = mix(burst(r, 0.4, 150, 58, 0.08) * 0.8, cloth(r, 0.25, 1.0) * 1.5)
    call = at(whale(r, 0.55, 300, 0.7), 0.04) * 0.9 if form == 3 else np.zeros(1)
    return room(r, mix(slam, at(air(r, form, 0.45, glide(0.45, 50, 24)), 0.04), whoosh(r, 0.4, 500, 1800, 0.25) * 0.7, call), "deck")


@each("r", (1.8, 2.2), "ult", 1, (2, 3))
def flight(r, form):
    # A gust, everything takes off at 0.25 s, and it goes over like weather.
    d = 1.6
    all_up = air(r, form, d, glide(d, 40, 20), [(0, 0.2), (0.25, 1), (0.9, 0.8), (d, 0)])
    wind = whoosh(r, d, 160, 1500, 0.4, 0.9, 0.8) * 1.2
    call = whale(r, 1.7, 165, 1.9) * 2.0 if form == 3 else tune(lambda f: string(r, f, 0.6), (293.7, 440.0, 587.3, 880.0), 0.1) * 0.6
    return room(r, mix(wind, all_up, at(call, 0.06), at(burst(r, 0.7, 110, 40, 0.2), 0.22) * 0.7, cloth(r, 0.3, 1.2) * 1.2), "hangar", 0.17)


@each("fall", (1.75, 1.95), "land", 1, (1, 3))
def fall(r, form):
    # The strings let go at once, her legs give way by 0.69 s, she is on her
    # back at 1.10, and the paper kite glides down until 1.58.
    snap = mix(string(r, 523, 0.3), at(string(r, 415, 0.3), 0.05), smack(r, 0.03, 900, 6000, 0.005) * 0.7)
    drop = paper(r, 1.5, glide(1.5, 30, 9), [(0, 0.2), (0.2, 0.7), (1.3, 0.5), (1.5, 0.2)]) * 0.7
    wait = at(whale(r, 1.1, 150, 1.35), 0.7) * 1.0 if form == 3 else np.zeros(1)
    return room(r, mix(snap, at(drop, 0.08), at(mix(thud(0.2, 170, 80, 0.045), cloth(r, 0.2, 0.7)), 0.67) * 0.7, at(mix(thud(0.4, 125, 55, 0.1), cloth(r, 0.3, 0.9) * 1.2), 1.08) * 1.2, at(smack(r, 0.05, 900, 4500, 0.012), 1.58) * 0.4, wait), "deck")


@each("death", 0.7, "land", 1, (1,))
def gone(r, form):
    # One low bird, twice, the second time lower.
    return room(r, mix(bird(r, 1700, 0.2, 1.15), at(bird(r, 1350, 0.3, 0.85), 0.24), whoosh(r, 0.5, 300, 1000, 0.3) * 0.5), "deck")
