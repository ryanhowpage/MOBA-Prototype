"""Center Of The World (Torque): cart wheels, a drill biting and a deep slow
boom. The miner has a cart and a small bit, the digger a big one, and the last
form has the middle of the planet turning in its chest."""
from kits.skins._engines import *

each = forms_of("skins/torque_center_of_the_world")

SIZE = {1: 0.75, 2: 1.05, 3: 1.6}
TOP = {1: 40, 2: 32, 3: 25}


def bit(r, form, d, amp, spin=1.0):
    """The drill biting: slower and heavier with each form."""
    x = drill(r, d, glide(d, TOP[form] * 0.55 * spin, TOP[form] * spin, 0.6), 1.0)[:n_of(d)]
    whine = bp(tone(np.full(n_of(d), TOP[form] * 13.0 * spin) * slow(r, d, 8, 0.97, 1.03), shape="saw"), 300, 2600) * 0.22
    return (x + whine) * line(d, *amp)


def wheels(r, d, rate, amp=None):
    """A mine cart on its rails: a rumble, a squeak, and a clack at every joint."""
    clacks = scatter(r, d, rate, lambda q: mix(strike(q, "iron", q.uniform(330, 420), 0.08, 0.9, 0.12), strike(q, "wood", 210, 0.06, 0.7, 0.8) * 0.6), None, 0.2)[:n_of(d)] * 0.8
    squeak = tone(1350 * slow(r, d, 7, 0.9, 1.1)) * slow(r, d, 9, 0.0, 1.0) ** 3 * 0.12
    return (clacks + squeak + bp(pink(r, d), 120, 620) * slow(r, d, 15, 0.4, 1.0) * 1.1) * line(d, *(amp or [(0, 1), (d * 0.7, 0.8), (d, 0)]))


def deep(r, form, d=0.9):
    """The deep slow boom, with enough stone in it for small speakers."""
    s = SIZE[form]
    knell = sum(tone(np.full(n_of(d), f)) * decay(d, t * d, 0.006) * a for f, t, a in ((78 / s ** 0.3, 0.3, 0.6), (156 / s ** 0.3, 0.24, 0.6), (249 / s ** 0.3, 0.17, 0.4), (391 / s ** 0.3, 0.1, 0.25)))
    return mix(burst(r, d, 100 / s ** 0.2, 33, 0.17 * s ** 0.4), ease_out(knell) * 0.8, rock(r, s, 160) * 0.7)


@each("attack", "attack", 2)
def attack(r, form):
    return room(r, mix(whoosh(r, 0.16, 130, 640, 0.75, 1.0, 0.8) * 0.6, at(rock(r, SIZE[form], 200), 0.035), at(bit(r, form, 0.26, [(0, 1), (0.26, 0)]), 0.03) * 0.9), "deck")


@each("q")
def drill_swing(r, form):
    # The drill comes round from 0.02 to 0.18 s and takes the floor with it.
    return room(r, mix(bit(r, form, 0.55, [(0, 0.6), (0.12, 1), (0.3, 0.7), (0.55, 0)]) * 1.1, whoosh(r, 0.28, 130, 860, 0.5, 0.9, 1.0) * 0.9, at(split(r, 0.25, 480, SIZE[form]), 0.08) * 0.6, at(rubble(r, 0.4, 460), 0.14) * 0.5), "deck")


@each("q_impact", "hit", 1, (1, 3))
def drill_swing_hit(r, form):
    return room(r, mix(rock(r, SIZE[form], 210), bit(r, form, 0.26, [(0, 1), (0.26, 0)], 1.2), at(rubble(r, 0.26, 480), 0.03) * 0.5), "deck")


@each("w")
def crust(r, form):
    # Plates of the crust slide in from all sides and lock at 0.36 s.
    n = 4 + form
    run = mix(*[at(rock(r, 0.4 + 0.1 * form, 300 - 30 * form + 18 * i), 0.03 + 0.3 * i / n) * (0.4 + 0.05 * i) for i in range(n)])
    return room(r, mix(run, wheels(r, 0.36, 24) * 0.4, at(mix(rock(r, SIZE[form], 150), strike(r, "iron", 175, 0.35, 0.8, 0.25) * 0.5), 0.36) * 1.1), "deck")


@each("e")
def cart(r, form):
    # The bit grabs at 0.09 s, over the shoulder on a run of cart wheels, down at 0.5 s.
    return room(r, mix(whoosh(r, 0.16, 130, 560, 0.6, 1.0, 0.8) * 0.6, at(mix(rock(r, 0.7, 280), bit(r, form, 0.2, [(0, 1), (0.2, 0)])), 0.09), at(wheels(r, 0.38, [(0, 18), (0.38, 44)], [(0, 0.5), (0.36, 1), (0.38, 0)]), 0.12) * 0.8, at(whoosh(r, 0.36, 120, 620, 0.6, 0.9, 1.0), 0.14) * 0.7, at(mix(rock(r, SIZE[form], 150), thud(0.4, 120, 42, 0.11)), 0.5) * 1.15), "deck")


@each("r", "ult", 1, (2, 3))
def center(r, form):
    # The drill winds up, the stamp lands at 0.34 s, and the middle of the world answers, slow and deep.
    d = 1.65
    turn = bit(r, form, d, [(0, 0.3), (0.34, 0.8), (0.7, 0.9), (1.2, 0.5), (d, 0)], 1.2)
    beats = [at(deep(r, form, 0.9), 0.34) * 1.3, at(deep(r, form, 0.8), 0.92) * (0.6 if form == 2 else 0.9)]
    hot = at(river(r, 1.2, [(0, 0), (0.1, 1), (0.8, 0.6), (1.2, 0)], 1.6), 0.36) * 0.5 if form == 3 else np.zeros(1)
    return room(r, mix(turn * 0.8, *beats, at(split(r, 0.5, 380, 1.5), 0.36) * 0.7, hot), "hangar", 0.15)


@each("r_impact", "hit", 1, (2, 3))
def center_hit(r, form):
    return room(r, mix(rock(r, SIZE[form], 230), bit(r, form, 0.28, [(0, 1), (0.28, 0)], 1.4), at(ignite(r, 0.25, 0.7), 0.01) * 0.5), "tight")


@each("passive", "soft", 1, (1,))
def wound_up(r, form):
    # The stored turns go out through the bit.
    return room(r, mix(wheels(r, 0.4, [(0, 40), (0.4, 10)]) * 0.6, drill(r, 0.45, glide(0.45, 44, 10), 0.8, [(0, 1), (0.45, 0)]), rock(r, 0.5, 320) * 0.6), "deck")


@each("fall", "land", 1, (1, 3))
def fall(r, form):
    # The drill stutters at 0.07 and 0.23 s, runs backward from 0.29 to 0.59 s, he sags by 0.77 s, and six
    # plates of the crust shut round him, a knock each from 0.93 to 1.54 s.
    cough = lambda: mix(bit(r, form, 0.11, [(0, 0.3), (0.04, 1), (0.11, 0)], 1.3), rock(r, 0.4, 330) * 0.4)
    back = bit(r, form, 0.34, [(0, 0), (0.05, 0.8), (0.34, 0)])[::-1] * line(0.34, (0, 1), (0.34, 0.3))
    sag = groan(r, 0.3, glide(0.3, 110, 60), 0.7, [(0, 0), (0.08, 1), (0.3, 0)], (200, 470, 990))
    shut = mix(*[at(rock(r, (0.55 + 0.09 * i) * SIZE[form] ** 0.5, 290 - 20 * i), t) * (0.6 + 0.08 * i) for i, t in enumerate((0.93, 1.05, 1.17, 1.30, 1.42, 1.54))])
    return room(r, mix(at(cough(), 0.05) * 0.6, at(cough(), 0.21) * 0.5, at(back, 0.29) * 0.45, at(sag, 0.52) * 0.6, shut, at(deep(r, form, 0.5), 1.54) * 0.5), "deck")


@sound("skin_cues/torque_center_of_the_world_kill", "soft")
def kill(r):
    # One bite of the drill and the deep boom.
    return room(r, mix(drill(r, 0.22, glide(0.22, 24, 44), 1.0, [(0, 0.4), (0.18, 1), (0.22, 0)]) * 0.8, at(deep(r, 2, 0.6), 0.19)), "deck", 0.12)
