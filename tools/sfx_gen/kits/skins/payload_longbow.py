"""Longbow (Payload's Deep Space skin): a great yew bow. The string is deep
enough to feel, and every strike is an arrow you hear pass before it lands."""
from build import sound
from studio import *
from studio import cut as trim

ID = "skins/payload_longbow_"


def string(r, d=0.5, f=98.0, hard=0.7):
    """The string let go: a plucked bass note, a slap on the wood, a shiver."""
    pluck = np.zeros(n_of(d))
    for k in range(1, 9):
        pluck += tone(np.full(n_of(d), f * k * (1 + 0.0006 * k * k)) * (1 + 0.03 * np.exp(-tt(d) / 0.02))) * decay(d, 0.16 / k ** 0.6, 0.001) * (0.9 / k ** 0.8)
    slap = mix(strike(r, "wood", 330, 0.12, hard, 0.7) * 0.7, smack(r, 0.03, 500, 4500, 0.005) * 0.6)
    return ease_out(mix(pluck * 0.8, slap, thud(0.16, 190, 85, 0.035) * 0.8))


def pull(r, d=0.35):
    """The bow bending: yew creaking under a hand that knows how far."""
    return mix(groan(r, d, glide(d, 38, 74), 0.6, [(0, 0.3), (d * 0.85, 1), (d, 0)], (340, 820, 1500)) * 0.5, cloth(r, min(d, 0.2), 0.3) * 0.4)


def fly(r, d=0.35, f=1900, near=1.0):
    """An arrow passing close: fletching fluttering in the air, bending down as it goes."""
    x = sweep_filter(white(r, d), glide(d, f * 1.7, f * 0.6), 3.2) * bell(d, 0.45, 2.2) * 1.8
    hum = tone(glide(d, f * 0.20, f * 0.12), shape="saw") * bell(d, 0.45, 2.4) * 0.22
    return mix(x, lp(hum, 2200)) * (0.75 + 0.25 * np.sin(2 * math.pi * 62 * tt(d))) * near


def bite(r, size=1.0, d=0.5):
    """It goes in and stands there, shivering."""
    q = tt(d)
    shiver = tone(np.full(n_of(d), 165 / size)) * (0.5 + 0.5 * np.sin(2 * math.pi * 23 * q)) * decay(d, 0.10, 0.004) * 0.5
    return mix(strike(r, "wood", 290 / size, 0.25, 0.95, 0.9), smack(r, 0.05, 500, 6000, 0.008), thud(0.3, 170 / size, 56, 0.07), shiver)


def hawk(r, d=0.55, f=2700):
    """The hawk: one hoarse falling scream."""
    f_ = f * line(d, (0, 0.8), (0.05, 1.08), (d * 0.4, 1.0), (d, 0.62)) * (1 + 0.02 * np.sin(2 * math.pi * 42 * tt(d)))
    return mix(tone(f_, shape="saw")[:n_of(d)] * 0.35, sweep_filter(white(r, d), f_, 6.0) * 0.8) * line(d, (0, 0), (0.03, 1), (d * 0.5, 0.7), (d, 0))


def wings(r, n=3, gap=0.13, f=300):
    return mix(*[at(bp(pink(r, 0.12), f, f * 5) * bell(0.12, 0.35, 1.4) * 1.6, gap * i) * (1 - 0.12 * i) for i in range(n)])


@sound(ID + "attack", "attack", 3)
def attack(r):
    f = r.uniform(0.95, 1.06)
    return trim(room(r, mix(string(r, 0.42, 110.0 * f, 0.8), at(fly(r, 0.22, 2300 * f), 0.02) * 0.6), "tight", 0.18), 0.38, 0.15)


@sound(ID + "hit", "hit", 2)
def attack_hit(r):
    return room(r, mix(bite(r, 0.75, 0.3), fly(r, 0.06, 2600) * 0.3), "tight")


@sound(ID + "q")
def paint(r):
    # Up at the sky: pull, loose at 0.16 s, and it climbs out of hearing.
    return trim(room(r, mix(pull(r, 0.17) * 0.9, at(string(r, 0.7, 98.0, 0.9), 0.16) * 1.1, at(fly(r, 0.8, 1700), 0.18) * 0.7), "deck", 0.2), 0.9, 0.25)


@sound(ID + "q_land", "land", 2)
def paint_land(r):
    # The one great arrow comes down.
    return trim(room(r, mix(fly(r, 0.07, 2400) * 0.7, at(mix(bite(r, 1.6, 0.8) * 1.2, burst(r, 0.7, 120, 38, 0.13) * 0.8, rubble(r, 0.5, 560) * 0.6), 0.015)), "deck", 0.22), 0.66, 0.2)


@sound(ID + "w")
def overwatch(r):
    # Two notes whistled through the teeth, wings, and the hawk answers.
    whistle = lambda a, b, d: mix(tone(glide(d, a, b)) * bell(d, 0.4, 0.8), sweep_filter(white(r, d), glide(d, a, b), 7) * bell(d, 0.4, 0.8) * 0.35) * 0.7
    return trim(room(r, mix(whistle(1480, 1976, 0.12), at(whistle(1976, 1568, 0.17), 0.13), at(wings(r, 4, 0.12), 0.26) * 1.1, at(hawk(r, 0.6), 0.42) * 0.7), "hangar", 0.2), 1.2, 0.25)


@sound(ID + "e")
def evac(r):
    # A roll through dry leaves, three arrows planted behind, and mist coming up.
    roll = mix(cloth(r, 0.2, 0.7), at(thud(0.18, 160, 72, 0.05), 0.1), scatter(r, 0.35, 70, lambda q: bp(white(q, 0.05), q.uniform(1300, 2800), 7000) * bell(0.05, 0.3, 1.5), [(0, 0.5), (0.15, 1), (0.35, 0)], 0.5) * 0.5, whoosh(r, 0.28, 330, 1300, 0.4) * 0.7)
    planted = mix(*[at(bite(r, 0.8 + 0.1 * i, 0.3), t) for i, t in enumerate((0.07, 0.13, 0.2))])
    d = 1.3
    mist = sweep_filter(pink(r, d), 500 + 500 * slow(r, d, 1.6), 0.9) * line(d, (0, 0), (0.25, 1), (d, 0)) * 1.1
    return trim(room(r, mix(roll, planted * 0.7, at(mist, 0.12)), "deck"), 1.1, 0.25)


@sound(ID + "r", "ult")
def danger_close(r):
    # Down on one knee, five loosed at the sky, a hush, and then the whole flight is on its way (1.5 s).
    shots = mix(*[at(mix(string(r, 0.45, 98.0 * r.uniform(0.96, 1.05), 0.8), at(fly(r, 0.5, 1800), 0.02) * 0.45), 0.08 + 0.085 * i) * (0.8 + 0.05 * i) for i in range(5)])
    d = 0.95
    coming = mix(*[at(fly(r, 0.4, r.uniform(1500, 2700)), 0.05 + 0.055 * i) * (0.15 + 0.055 * i) for i in range(10)], whoosh(r, d, 240, 1900, 0.97, 0.9, 0.6) * 0.9)
    return trim(room(r, mix(thud(0.2, 150, 70, 0.05) * 0.8, pull(r, 0.12) * 0.7, shots, at(coming, 0.55)), "deck", 0.2), 1.6, 0.25)


@sound(ID + "r_land", "ult_land")
def danger_close_land(r):
    hits = mix(*[at(bite(r, r.uniform(0.8, 1.4), 0.4), max(0.0, float(r.exponential(0.045))) if i else 0.0) * r.uniform(0.5, 1.0) for i in range(16)])
    return trim(room(r, mix(hits * 0.9, burst(r, 1.2, 110, 32, 0.26) * 1.2, thud(0.5, 120, 40, 0.14), at(rubble(r, 1.0, 380), 0.05) * 0.8, whoosh(r, 0.6, 300, 2400, 0.1) * 0.5), "hangar", 0.22), 1.3, 0.25)


@sound(ID + "passive_paint", "soft")
def designate(r):
    # Bow bent at someone.
    return room(r, mix(pull(r, 0.24), at(string(r, 0.3, 146.8, 0.4), 0.22) * 0.5), "tight")


@sound(ID + "passive_strike", "hit", 2)
def designator_strike(r):
    return trim(room(r, mix(fly(r, 0.09, 2500) * 0.6, at(bite(r, 1.1, 0.45) * 1.1, 0.02), at(burst(r, 0.3, 140, 55, 0.06), 0.02) * 0.5), "deck"), 0.5, 0.25)


@sound(ID + "fall", "land")
def fall(r):
    # To one knee at 0.45 s; the bow breaks across it at 0.8 s; she lies down beside the halves.
    knee = mix(thud(0.3, 135, 52, 0.08), cloth(r, 0.25, 0.8) * 0.7)
    snap = mix(strike(r, "wood", 210, 0.35, 1.0, 1.2), smack(r, 0.06, 500, 8000, 0.01) * 1.2, scatter(r, 0.2, [(0, 150), (0.2, 20)], lambda q: strike(q, "wood", q.uniform(700, 3000), 0.05, 0.95, 0.7), [(0, 1), (0.2, 0.2)], 0.5) * 0.6, string(r, 0.7, 73.4, 0.3) * 0.7)
    lay = mix(*[at(strike(r, "wood", f, 0.2, 0.6, 0.9), t) for f, t in ((350, 1.18), (390, 1.29))])
    return trim(room(r, mix(at(knee, 0.45), at(pull(r, 0.26), 0.54) * 0.8, at(snap, 0.8) * 1.1, lay * 0.4, at(mix(thud(0.35, 120, 48, 0.09), cloth(r, 0.35, 0.9)), 1.42) * 0.7), "deck", 0.2), 1.75, 0.25)


@sound(ID + "death")
def ends(r):
    # Three arrows stand up for her, and the hawk goes over once.
    return trim(room(r, mix(*[at(mix(at(bite(r, 1.0, 0.35), 0.05), fly(r, 0.07, 2200) * 0.5), t) * 0.7 for t in (0.14, 0.30, 0.46)], at(hawk(r, 0.7, 2300), 0.6) * 0.45), "hangar", 0.28), 1.3, 0.25)
