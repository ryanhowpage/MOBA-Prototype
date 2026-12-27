"""Olympus (Launchpad): a shepherd's flute on a dry hill, then bronze and
drums, then a low choir with one bright horn over it."""
from kits.skins._engines import *
from kits.skins._court import horn
from kits.skins._deep_water import drum
from kits.skins._myths import gong, lyre

_each = forms_of("skins/launchpad_olympus")


def each(slot, kind="cast", takes=1, forms=(1, 2, 3)):
    """forms_of, with tails cut a little sooner: twenty slots share 1.5 MB."""
    def add(fn):
        cut_ = lambda r, form: tail_off(fn(r, form), 0.09)
        cut_.__module__ = fn.__module__
        _each(slot, kind, takes, forms)(cut_)
        return fn
    return add


SIZE = {1: 0.8, 2: 1.05, 3: 1.35}
# One old mode for the whole mountain: D, E, F, A, B flat.
D, E_, F, A, B = 293.7, 329.6, 349.2, 440.0, 466.2


def flute(r, d, notes, amp=None):
    """A reed flute: a round breathy tone that slides from note to note."""
    n = n_of(d)
    f = np.interp(np.linspace(0, len(notes), n, endpoint=False), np.arange(len(notes)) + 0.2, notes)
    f = lp(f - f[0], 25, 1) + f[0]
    f = f * (1 + 0.006 * np.sin(2 * np.pi * 5.5 * tt(d)))
    air = bp(white(r, d), 500, 2600) * 0.22 * slow(r, d, 12, 0.6, 1.0)
    return (tone(f) + 0.28 * tone(f * 2) + 0.12 * tone(f * 3) + air) * line(d, *(amp or [(0, 0), (0.05, 1), (d * 0.75, 0.8), (d, 0)])) * 0.42


def choir(r, d, notes, amp=None):
    """Low voices on an open vowel."""
    x = np.zeros(n_of(d))
    for f in notes:
        for det in (0.994, 1.0, 1.007):
            x += tone(np.full(n_of(d), f * det) * slow(r, d, 5, 0.994, 1.006), shape="saw", ph=r.uniform(0, 6))
    x = x / len(notes)
    return (bp(x, 260, 620) * 1.0 + bp(x, 760, 1150) * 0.55 + lp(x, 260) * 0.35) * line(d, *(amp or [(0, 0), (d * 0.25, 1), (d * 0.7, 0.8), (d, 0)])) * 0.75


def voice(r, form, d, notes, amp=None):
    """The form's own instrument on `notes` (given in the flute's octave)."""
    if form == 1:
        return flute(r, d, [2 * f for f in notes], amp)
    if form == 2:
        return mix(*[at(gong(r, f * 0.5, d * 0.9, 0.6), d * 0.5 * i / max(1, len(notes))) * 0.6 for i, f in enumerate(notes[:2])])
    step = d / len(notes)
    lead = mix(*[at(horn(r, step * (1.6 if i == len(notes) - 1 else 1.05), f, 3000), step * i) * 0.5 for i, f in enumerate(notes)])
    return mix(choir(r, d, [notes[0] * 0.5, notes[-1] * 0.5], amp), lead * 0.7)


def ground(r, form):
    """What the floor says: a field stone, a bronze foot, a marble step."""
    s = SIZE[form]
    if form == 1:
        return mix(rock(r, 1.0, 180), at(rubble(r, 0.25, 520), 0.02) * 0.4)
    if form == 2:
        return mix(rock(r, 1.1, 165), strike(r, "bell", 196, 0.5, 0.8, 0.35, 0.002) * 0.5)
    return mix(rock(r, s, 160), strike(r, "bell", 294, 0.6, 0.6, 0.4, 0.002) * 0.4, strike(r, "glass", 1175, 0.4, 0.5, 0.4, 0.002) * 0.18)


def rise(r, form, d, size=1.0):
    """What lifts them: a gust of dust, bronze fire, or a column of light."""
    gust = whoosh(r, d, 170, 950, 0.3, 0.8, 1.0)
    if form == 1:
        return mix(gust, bp(pink(r, d), 250, 1700) * decay(d, d * 0.3, 0.01) * 0.9)
    if form == 2:
        return mix(gust * 0.6, ignite(r, min(d, 0.5), 1.1 * size), fire(r, d, 1.5 * size, [(0, 0), (0.05, 1), (d * 0.4, 0.6), (d, 0)], 1.1) * 0.7)
    return mix(gust * 0.5, star(r, d, 294, 0.6) * 0.8, choir(r, d, [147, 220, 294], [(0, 0), (0.06, 1), (d, 0)]) * 0.7)


@each("attack", "attack", 1, (1, 2))
def attack(r, form):
    return room(r, mix(whoosh(r, 0.12, 150, 620, 0.75, 1.0, 0.8) * 0.5, at(ground(r, form), 0.035)), "tight")


@each("q")
def first_light(r, form):
    # Out from under the front step and along the floor.
    return room(r, mix(rise(r, form, 0.65), at(voice(r, form, 0.45, [D, A]), 0.03) * 0.5, thud(0.35, 135, 44, 0.1) * 0.9), "deck")


@each("q_impact", "hit", 1, (1,))
def first_light_hit(r, form):
    return room(r, mix(rise(r, form, 0.24) * 0.8, thud(0.2, 160, 56, 0.05), smack(r, 0.04, 500, 4200, 0.01) * 0.5), "tight")


@each("w", "cast", 1, (1, 3))
def threshing_floor(r, form):
    # The floor is laid at 0.2 s and four stones, or columns, stand up round it.
    stands = mix(*[at(rock(r, 0.45 + 0.1 * form, 300 - 25 * form + 20 * i), 0.36 + 0.04 * i) * 0.55 for i in range(4)])
    return room(r, mix(whoosh(r, 0.2, 140, 560, 0.8) * 0.5, at(ground(r, form), 0.19) * 1.1, stands, at(voice(r, form, 0.5, [A, D]), 0.4) * 0.35), "deck")


@each("e")
def leap(r, form):
    return room(r, mix(rise(r, form, 0.5, 1.1) * 1.1, thud(0.3, 150, 48, 0.08), at(voice(r, form, 0.4, [D, F, A]), 0.02) * 0.45), "deck")


@each("r", "ult")
def summons(r, form):
    # The mountain is asked, and it answers. Kept under the count that runs with it.
    d = 1.15
    if form == 1:
        tune = flute(r, d, [2 * D, 2 * F, 2 * E_, 2 * A], [(0, 0), (0.06, 1), (0.9, 0.9), (d, 0)])
        under_ = bp(pink(r, d), 160, 700) * line(d, (0, 0), (0.8, 0.8), (d, 0)) * 0.7
        return room(r, mix(tune * 1.1, under_, ground(r, 1) * 0.8), "deck", 0.14)
    if form == 2:
        beats = mix(*[at(drum(r, 88 + 6 * i, 0.4, 0.8), t) * a for i, (t, a) in enumerate(((0, 1.0), (0.33, 0.7), (0.5, 0.6), (0.66, 0.9), (0.83, 0.7)))])
        return room(r, mix(beats * 1.1, gong(r, 147, d, 0.6) * 0.8, at(fire(r, 0.9, 1.4, [(0, 0), (0.6, 1), (0.9, 0)]), 0.2) * 0.5), "deck", 0.14)
    call = mix(horn(r, 0.34, D, 3000), at(horn(r, 0.34, A, 3200), 0.3), at(horn(r, 0.6, 2 * D, 3600), 0.58))
    return room(r, mix(choir(r, d + 0.1, [73.4, 110, 147, 220], [(0, 0), (0.25, 1), (0.95, 0.9), (d + 0.1, 0)]) * 1.1, call * 0.55, ground(r, 3) * 0.7), "deck", 0.14)


@each("passive", "soft", 1, (1,))
def received(r, form):
    return room(r, mix(*[at(rock(r, 0.4, 320 + 24 * i), 0.05 * i) * (0.7 - 0.08 * i) for i in range(4)], at(lyre(r, A, 0.4), 0.12) * 0.3), "tight")


@each("passive_pad_land", "soft", 1, (1,))
def pad_land(r, form):
    ring = lyre(r, A, 0.45) if form < 3 else strike(r, "glass", 880, 0.45, 0.5, 0.45, 0.002)
    return room(r, mix(*[at(rock(r, 0.35 + 0.05 * form, 330 - 20 * form + 24 * i), 0.05 * i) * (0.7 - 0.08 * i) for i in range(4)], at(ring, 0.12) * 0.32), "tight")


@each("passive_pad_launch", "land", 1, (1, 3))
def pad_launch(r, form):
    return room(r, mix(rise(r, form, 0.6), thud(0.3, 145, 48, 0.08) * 0.9, at(voice(r, form, 0.35, [A, 2 * D]), 0.03) * 0.35), "deck")


@each("passive_ignition_land", "land", 1, (1, 3))
def leap_down(r, form):
    return room(r, mix(ground(r, form) * 1.2, burst(r, 0.6, 100, 34, 0.16) * 0.8, at(rise(r, form, 0.4), 0.02) * 0.6, at(rubble(r, 0.35, 460), 0.05) * 0.4), "deck")


@each("passive_countdown", "land", 1, (1, 3))
def three_lamps(r, form):
    # Three lamps lit, one per third of the second, each a note higher.
    notes = [D, F, A]
    make = {1: lambda f: lyre(r, 2 * f, 0.35, 0.7), 2: lambda f: drum(r, f * 0.3, 0.3, 0.9) + strike(r, "bell", 2 * f, 0.3, 0.7, 0.3, 0.002)[:n_of(0.3)] * 0.4, 3: lambda f: strike(r, "bell", 2 * f, 0.5, 0.6, 0.5, 0.002) * 0.8}[form]
    lamps = mix(*[at(mix(make(f), ignite(r, 0.18, 0.5) * 0.35), i / 3.0) * 0.8 for i, f in enumerate(notes)])
    build = whoosh(r, 1.0, 140, 800, 0.95, 0.8, 1.0) * 0.6
    return room(r, mix(lamps, build), "deck")


@each("passive_liftoff", "land", 1)
def ascent(r, form):
    d = 0.95
    lead = voice(r, form, 0.7, [D, A, 2 * D])
    return room(r, mix(rise(r, form, d, 1.4) * 1.1, burst(r, 0.6, 105, 36, 0.16) * 0.7, at(lead, 0.05) * 0.5), "deck", 0.14)


@each("passive_touchdown", "ult_land", 1)
def arrival(r, form):
    # They are here.
    slam = mix(burst(r, 1.1, 84, 27, 0.3), ground(r, form) * 1.2, smack(r, 0.1, 280, 5500, 0.018) * 0.7)
    after = {1: lambda: at(flute(r, 0.6, [2 * A, 2 * D]), 0.25) * 0.35,
             2: lambda: gong(r, 110, 1.0, 0.7) * 0.8,
             3: lambda: mix(choir(r, 1.0, [147, 220, 294], [(0, 0), (0.06, 1), (1.0, 0)]) * 0.8, at(horn(r, 0.7, 2 * D, 3600), 0.08) * 0.35)}[form]()
    return room(r, mix(slam, after, at(rubble(r, 0.8, 420), 0.08) * 0.45, at(rise(r, form, 0.6), 0.03) * 0.5), "deck", 0.14)


@each("fall", "land", 1, (2,))
def fall(r, form):
    # The fire goes out, the columns settle one after another, and one lamp is left.
    out_ = gas(r, 0.4, 1500, 0.8, [(0, 1), (0.4, 0)]) * 0.5
    columns = mix(*[at(rock(r, 0.9 - 0.08 * i, 170 + 18 * i), t) * (0.9 - 0.1 * i) for i, t in enumerate((0.35, 0.62, 0.88, 1.12))])
    return room(r, mix(out_, columns, at(rubble(r, 0.5, 440), 0.4) * 0.35, at(lyre(r, D, 0.5, 0.5, 0.4), 1.2) * 0.35), "deck")


@sound("skin_cues/launchpad_olympus_kill", "soft")
def kill(r):
    # A column stands up, and the horn over it.
    return room(r, mix(rock(r, 1.1, 160), at(choir(r, 0.6, [147, 220]), 0.05) * 0.7, at(horn(r, 0.5, 2 * D, 3400), 0.1) * 0.35), "deck", 0.12)
