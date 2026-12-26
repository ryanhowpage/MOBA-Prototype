"""Orbital Strike, Payload's Flagship skin: a radio click, a countdown, and a
crack from very high up. One gun overhead, then three, then the whole ring.

A plain name is the first form's, _2 and _3 the later ones; Danger Close
comes at level 6, so its plain name is the second form's."""
from kits.payload import radio, squelch
from kits.skins._signals import *

each = forms("payload_orbital_strike")


def count(r, n, step, f=880.0, last=None):
    """A flat voice counting down, all numbers and no words."""
    def beat(g):
        return radio(r, mix(tone(np.full(n_of(0.07), g), shape="saw") * bell(0.07, 0.3, 0.6), tone(np.full(n_of(0.07), g * 1.5)) * bell(0.07, 0.3, 0.6) * 0.5)) * 0.4
    return mix(*[at(beat(last if last and i == n - 1 else f), step * i) for i in range(n)])


def charge(r, d, form, amp=None):
    """The gun above filling up."""
    f = glide(d, 90, 200 + 90 * form, 1.5)
    x = lp(tone(f, shape="saw"), 1800) * 0.4 + tone(f * 3.02) * 0.25 + sweep_filter(pink(r, d), f * 5, 2.0) * 0.8
    return x * line(d, *(amp or [(0, 0), (d * 0.9, 1), (d, 0)]))


def lance(r, d, form, amp=None):
    """The beam itself, air tearing all the way down."""
    x = sweep_filter(white(r, d), glide(d, 4600, 700, 0.7), 0.9) * 1.1 + bp(tone(glide(d, 170 - 25 * form, 75), shape="saw"), 90, 1600) * 0.7
    return x * slow(r, d, 40, 0.5, 1.0) * line(d, *(amp or [(0, 1), (d * 0.3, 0.6), (d, 0)]))


@each("attack", "attack", 2)
def attack(r, form):
    # A click, and a thin line of light from straight overhead.
    d = 0.13 + 0.03 * form
    return room(r, mix(key(r, 1500) * 0.6, lance(r, d, form) * 0.9, smack(r, 0.05, 1200, 9000, 0.007), thud(0.2, 200, 74 - 6 * form, 0.05), at(lp(pink(r, 0.25), 700) * decay(0.25, 0.07, 0.01) * 1.4 * (form - 0.4), 0.02)), "tight", 0.18)


@each("q", "cast", 1, (1, 3))
def paint(r, form):
    # Click, the spot goes down, and three counts come back.
    flick = lp(tone(glide(0.16, 600, 1400), shape="saw"), 4500) * bell(0.16, 0.25, 1.0) * 0.5
    return cut(room(r, mix(squelch(r, 0.07), at(flick, 0.05), at(thud(0.14, 200, 95, 0.035), 0.05) * 0.8, at(count(r, 3, 0.13, 784, 1175), 0.2) * 1.1, at(charge(r, 0.42, form), 0.12) * (0.2 + 0.15 * form)), "tight", 0.16), 0.75, 0.15)


@each("q_land", "land", 1, (1, 3))
def paint_land(r, form):
    return cut(room(r, mix(sky_crack(r, 0.75 + 0.12 * form), lance(r, 0.35, form) * 0.6, strike(r, "iron", 300 - 30 * form, 0.5, 1.0, 0.45) * 0.4, at(rubble(r, 0.5, 540), 0.02) * 0.6), "deck", 0.22), 0.85 + 0.07 * form, 0.35)


@each("w", "cast", 1, (1, 3))
def overwatch(r, form):
    # The dish unfolds, locks, and the platform's note opens overhead.
    d = 0.32
    dish = mix(*[at(mix(strike(r, "plate", 620 * 1.08 ** i, 0.09, 0.8, 0.25), key(r) * 0.4), d * i / (3 + form)) * 0.6 for i in range(3 + form)])
    stop = mix(strike(r, "iron", 330, 0.35, 0.8, 0.4), thud(0.15, 165, 80, 0.04) * 0.8)
    sky = swell(r, 0.8, [196, 293.7, 440, 587.3][:2 + form // 2 + form % 2], [(0, 0), (0.15, 1), (0.8, 0)], 1500 + 300 * form) * 0.8
    return cut(room(r, mix(squelch(r, 0.05) * 0.7, dish, at(stop, d), at(sky, d), at(count(r, 2, 0.1, 1175), d + 0.14) * 0.6), "hangar", 0.16), 0.95, 0.3)


@each("e", "cast", 1, (1,))
def evac(r, form):
    # A dive roll; the canisters pop and pour while her ride's engines pass overhead.
    roll = mix(cloth(r, 0.2, 0.7), at(thud(0.18, 160, 72, 0.05), 0.1), whoosh(r, 0.28, 330, 1300, 0.4) * 0.8)
    cans = mix(*[at(mix(strike(r, "iron", 760 * r.uniform(0.85, 1.2), 0.15, 0.8, 0.2) * 0.6, at(mix(smack(r, 0.05, 500, 5000, 0.012), thud(0.12, 190, 90, 0.03)), 0.07)), t) for t in (0.05, 0.13, 0.2)])
    d = 0.85
    smoke = gas(r, d, 1700, 0.6, [(0, 0), (0.12, 1), (0.5, 0.6), (d, 0)], 0.25) * 0.6
    ride = whoosh(r, d, 90 + 20 * form, 700, 0.45, 1.0, 1.0, 1.4) * (0.35 + 0.25 * form)
    return cut(room(r, mix(squelch(r, 0.05) * 0.6, roll, cans, at(smoke, 0.18), ride), "deck"), 0.92, 0.25)


@each("r", "ult", 1, (2, 3))
def danger_close(r, form):
    # Down on one knee, and the count runs faster and faster until the ring fires (1.5 s).
    kneel = mix(thud(0.2, 150, 70, 0.05), cloth(r, 0.15, 0.8) * 0.6, strike(r, "iron", 420, 0.2, 0.7, 0.3) * 0.5)
    t, step, beats = 0.28, 0.25, []
    while t < 1.42:
        beats.append(at(count(r, 1, 0, 784.0 if t < 1.05 else 1175.0), t) * (0.7 + 0.4 * t))
        t += step
        step = max(0.07, step * 0.85)
    d = 1.5
    return cut(room(r, mix(squelch(r, 0.08) * 0.6, kneel * 0.6, *beats, charge(r, d, form, [(0, 0), (1.45, 1), (1.5, 0)]) * (0.8 + 0.3 * (form - 2)), wheel(r, d, 62, 2.0 + form, [(0, 0), (1.4, 1), (d, 0)]) * 0.35), "hangar", 0.12), 1.6, 0.12)


@each("r_land", "ult_land", 1, (2, 3))
def danger_close_land(r, form):
    d = 1.35
    fire_ = lance(r, d, form, [(0, 1), (0.35, 0.7), (d, 0)])
    more = mix(*[at(sky_crack(r, 0.7), 0.09 * i) * 0.5 for i in range(1, form)])
    return cut(room(r, mix(sky_crack(r, 1.35 + 0.2 * (form - 2)) * 1.2, burst(r, 1.0, 120, 32, 0.25), more, fire_ * 0.7, at(rubble(r, 1.1, 340), 0.05) * 0.7, strike(r, "iron", 190, 1.0, 1.0, 0.6) * 0.4), "hangar", 0.24), 1.45, 0.5)


@each("passive_paint", "soft", 1, (1,))
def designate(r, form):
    return room(r, mix(squelch(r, 0.04) * 0.7, at(count(r, 2, 0.08, 1175), 0.05)), "tight")


@each("passive_strike", "hit", 1, (1, 3))
def designator_strike(r, form):
    return cut(room(r, mix(sky_crack(r, 0.42 + 0.06 * form), lance(r, 0.18, form) * 0.5, at(rubble(r, 0.2, 900, None, "plate"), 0.01) * 0.3), "deck"), 0.42, 0.18)


@each("fall", "land", 1, (1,))
def fall(r, form):
    # She points up (0.25 s) and the gun above powers down; knees at 0.98 s, on her back at 1.28 s,
    # and the flag, or the cannon, comes down across her at 1.5 s. The lamps go out round the ring.
    d = 1.4
    f = line(d, (0, 210), (0.3, 200), (0.98, 85), (d, 42))
    down = (lp(tone(f, shape="saw"), 1500) * 0.45 + tone(f * 3.02) * 0.3 + sweep_filter(pink(r, d), f * 5, 2.0) * 0.6) * line(d, (0, 0.5), (0.25, 1), (0.98, 0.5), (d, 0))
    out = mix(*[at(key(r, 1300 * 0.94 ** i), 0.5 + 0.125 * i) * 0.4 for i in range(8)])
    knees = mix(thud(0.25, 135, 60, 0.06), cloth(r, 0.2, 0.9) * 0.7)
    body = mix(thud(0.4, 126, 48, 0.1) * 1.4, cloth(r, 0.3, 0.9), strike(r, "plate", 240, 0.3, 0.6, 0.35) * 0.7)
    drop = mix(strike(r, "iron", 340, 0.3, 0.8, 0.4), thud(0.2, 150, 70, 0.05))
    return cut(room(r, mix(squelch(r, 0.1) * 0.6, down * 0.6, out, at(knees, 0.96) * 0.9, at(body, 1.27) * 1.8, at(drop, 1.49)), "deck", 0.2), 1.78, 0.18)
