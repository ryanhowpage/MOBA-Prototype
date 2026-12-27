"""Moon Landing, Astronaut's Flagship skin: a school piano, then the piano with
a drum and a trumpet, then the whole brass band."""
from kits.skins._small_heroes import *

each = grows("skins/astronaut_moon_landing_")
C, D, E, F, G, A, C2, E2, G2 = 261.6, 293.7, 329.6, 349.2, 392.0, 440.0, 523.3, 659.3, 784.0


def stab(r, form, notes, d=0.4):
    """One chord, on whatever the show has got so far."""
    keys = mix(*[piano(r, f, max(d, 0.5), 0.75) for f in notes]) * 0.7
    if form == 1:
        return keys
    if form == 2:
        return mix(keys * 0.7, horn(r, notes[-1], d, 3000) * 0.7, snare(r) * 0.4)
    return mix(brass(r, [notes[0] / 2] + list(notes), d, 3400), snare(r) * 0.6, bass_drum(r, 1.0, 0.3) * 0.6)


def march(r, form, notes, times, d=0.3):
    """A line of the tune."""
    keys = tune(lambda f: piano(r, f, 0.6, 0.7), notes, times) * 0.8
    if form == 1:
        return keys
    if form == 2:
        return mix(keys * 0.7, tune(lambda f: horn(r, f, d, 2800), notes, times) * 0.6, tune(lambda f: snare(r, 0.7), notes, times) * 0.35)
    band = tune(lambda f: brass(r, (f / 2, f, f * 1.26), d, 3200), notes, times)
    return mix(band, tune(lambda f: snare(r), notes, times) * 0.5, bass_drum(r) * 0.6)


@each("attack", (0.34, 0.36, 0.40), "attack", (3, 2, 2))
def attack(r, form):
    # A boot, and one note of the tune.
    root = float(r.choice([C, E, G]))
    return room(r, mix(bass_drum(r, 0.8, 0.2) * 0.8, smack(r, 0.05, 400, 4000, 0.010) * 0.5, at(stab(r, form, (root, root * 1.5), 0.22), 0.01) * 0.8), "tight")


@each("q", (0.62, 0.70, 0.78))
def grapple(r, form):
    # The line flies out up the scale.
    line_out = whoosh(r, 0.45, 300, 2200, 0.35, 1.3, 0.4) * 0.6
    return room(r, mix(march(r, form, (G, C2, E2), (0.0, 0.07, 0.14), 0.24), line_out, cloth(r, 0.3, 0.6) * 0.5), "deck")


@each("q_impact", (0.36, 0.42), "hit", (2, 1), (1, 3))
def grapple_hit(r, form):
    return room(r, mix(stab(r, form, (C, G, C2), 0.25), thud(0.2, 170, 75, 0.05), chain(r, 0.2, 30, 1700) * 0.4), "tight")


@each("w", (0.75, 0.9), "cast", 1, (1, 3))
def tether(r, form):
    # The line pulls in, and two notes shake hands.
    return room(r, mix(chain(r, 0.3, 34, 1500) * 0.4, march(r, form, (E, G, E2), (0.0, 0.16, 0.32), 0.3), whoosh(r, 0.4, 260, 1300, 0.6) * 0.5), "deck")


@each("e", (0.6, 0.72), "cast", 1, (1, 3))
def throw(r, form):
    # Wound up, thrown at 0.17 s.
    up = piano(r, D, 0.3, 0.6) if form == 1 else mix(roll(r, 0.17), snare(r)) * 0.9
    return room(r, mix(up * 0.7, at(stab(r, form, (F, A, C2), 0.3), 0.17), at(whoosh(r, 0.35, 300, 1900, 0.25) * 0.7, 0.14)), "deck")


@each("e_impact", (0.36, 0.42), "hit", 1, (1, 3))
def throw_hit(r, form):
    return room(r, mix(stab(r, form, (D, A), 0.25), strike(r, "plate", 520, 0.35, 0.8, 0.4) * 0.6, thud(0.22, 160, 62, 0.06)), "tight")


@each("r", (1.75, 2.1), "ult", 1, (2, 3))
def one_giant_leap(r, form):
    # A roll, the tune, and the big chord with the cymbals on it.
    tune_ = march(r, form, (G, G, C2, E2), (0.12, 0.27, 0.42, 0.60), 0.24)
    last = mix(stab(r, form, (C2, E2, G2), 1.0), crash(r, 1.1) * (0.35 + 0.15 * (form - 2)), bass_drum(r, 1.2) * 0.9)
    rocket = burst(r, 0.9, 100, 34, 0.25) * 0.5
    return room(r, mix(roll(r, 0.75) * 0.45, rocket, tune_, at(last, 0.80)), "hangar", 0.16)


@each("fall", (1.85, 1.95), "land", 1, (1, 3))
def fall(r, form):
    # Down slowly, note by note. He touches at 0.98 s, bounces at 1.31 and 1.50, and the dust hisses down.
    notes, times = (G, E, C), (0.42, 0.68, 0.98)
    down = tune(lambda f: piano(r, f, 0.8, 0.3), notes, times) if form == 1 else tune(lambda f: horn(r, f, 0.5, 900), notes, times)
    dust = bp(white(r, 0.65), 1400, 6000) * line(0.65, (0, 0), (0.05, 1), (0.65, 0)) * 0.30
    air = whoosh(r, 0.9, 160, 620, 0.6) * 0.35
    hits = [at(thud(0.3, 130, 60, 0.08) * g, t) for t, g in ((0.98, 1.0), (1.31, 0.6), (1.50, 0.35))]
    return room(r, mix(air, down * 0.8, *hits, at(mix(cloth(r, 0.3, 0.8), dust), 0.98)), "cave" if form == 3 else "deck", 0.18)


@each("death", 0.7, "land", 1, (1,))
def oh(r, form):
    # The wrong key, held down.
    return room(r, mix(piano(r, 233.1, 0.7, 0.8), piano(r, 246.9, 0.7, 0.8), piano(r, 174.6, 0.7, 0.6) * 0.7), "deck")
