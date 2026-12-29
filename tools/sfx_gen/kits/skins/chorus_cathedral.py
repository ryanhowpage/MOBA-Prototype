"""Cathedral (Chorus): one organ pipe, then four, then the full organ with a
great bell in the tower. Nothing electric is left in it: wind, wood and lead."""
from build import sound
from kits.skins._loud import *
from studio import *

own = staged("chorus_cathedral")
C, E, G, C2, D2, E2, G2, C3 = 261.6, 329.6, 392.0, 523.3, 587.3, 659.3, 784.0, 1046.5
RANKS = {1: (1,), 2: (1, 2), 3: (0.5, 1, 2, 3, 4)}


def key(r):
    """A wooden key goes down and the valve behind it opens."""
    return mix(strike(r, "wood", 310, 0.08, 0.7, 1.4), bp(white(r, 0.06), 700, 4000) * decay(0.06, 0.012, 0.002) * 0.8)


def play(r, f, notes, d, amp=None):
    """A chord on what she has: the first form can only play its top note."""
    if f == 1:
        return pipe(r, notes[-1], d, amp, 0.16)
    return organ(r, notes, d, RANKS[f], amp)


def glass(r, f0=1500, d=0.5, n=26):
    """Leaded glass giving way."""
    return mix(smack(r, 0.04, 1500, 9000, 0.004), scatter(r, d, [(0, n * 3), (d, 4)], lambda q: strike(q, "glass", f0 * q.uniform(0.6, 2.4), 0.2, 0.95, 0.18), [(0, 1), (d, 0.2)], 0.4) * 0.6)


@own("attack", "attack", 3)
def attack(r, f):
    n = float(r.choice([C2, E2, G2]))
    return room(r, mix(key(r) * 0.7, play(r, f, (n / 2, n), 0.26, [(0, 0), (0.012, 1), (0.12, 0.7), (0.26, 0)]), strike(r, "glass", n * 2, 0.25, 0.9, 0.16, 0.003) * 0.3), "deck", 0.2)


@own("q")
def procession(r, f):
    # Four steps up, quick, as the window slides off along the floor with them.
    steps = mix(*[at(mix(key(r) * 0.4, play(r, f, (n / 1.5, n), d, [(0, 0), (0.014, 1), (d * 0.7, 0.8), (d, 0)])), t) for n, t, d in ((C2, 0.0, 0.15), (E2, 0.1, 0.15), (G2, 0.2, 0.15), (C3, 0.3, 0.45))])
    return room(r, mix(steps, whoosh(r, 0.5, 400, 1800, 0.5) * 0.3), "hangar", 0.18)


@own("w")
def blessing(r, f):
    # Amen: two soft chords, and light through glass on the second.
    a = play(r, f, (C, G * 0.889, C2, 698.5), 0.45, [(0, 0), (0.05, 1), (0.4, 0.8), (0.45, 0)])
    b = play(r, f, (C, G, C2, E2), 0.8, [(0, 0), (0.05, 1), (0.45, 0.8), (0.8, 0)])
    return room(r, mix(a, at(b, 0.38), at(shimmer(r, 0.7, [C3, C3 * 1.25, C3 * 1.5], [(0, 1), (0.7, 0)], 20), 0.4) * (0.5 + 0.15 * f)), "hangar", 0.26)


@own("e")
def broken_window(r, f):
    # A chord with one key wrong, hit with both forearms, and the window goes with it.
    d = 0.6
    clash = play(r, f, (C, C * 1.06, G * 0.944, C2 * 1.06), d, [(0, 0), (0.015, 1), (0.3, 0.8), (d, 0)])
    howl = pipe(r, glide(d, G2, G2 * 1.26), d, [(0, 0), (0.05, 0.6), (d, 0)], 0.3)
    return room(r, mix(drive(clash, 2.4), howl * 0.6, at(glass(r, 1300, 0.4), 0.05) * 0.8, thump(0.3, 160, 52, 0.07)), "hangar", 0.14)


@own("e_impact", "hit", 2, (1,))
def window_hit(r, f):
    return room(r, mix(glass(r, 1500, 0.35, 34) * 1.2, thump(0.2, 180, 62, 0.05), pipe(r, glide(0.2, G2, E2 * 0.94), 0.2, [(0, 1), (0.2, 0)], 0.3) * 0.5), "deck")


@own("r", "ult")
def full_service(r, f):
    # The bellows fill; then every pipe she has, the chord opening to the top one.
    d = 2.0
    bellows = bp(pink(r, 0.3), 200, 1400) * line(0.3, (0, 0.1), (0.24, 1), (0.3, 0)) * 1.1
    first = play(r, f, (C, E, G, C2), 0.62, [(0, 0), (0.03, 1), (0.55, 0.9), (0.62, 0)])
    hold = [(0, 0), (0.04, 1), (1.0, 0.85), (1.7, 0)]
    last = play(r, f, (C, G, C2, E2, G2), 1.7, hold)
    parts = [bellows * 0.7, at(first, 0.2), at(last, 0.76) * 1.15]
    if f == 1:
        parts.append(at(pipe(r, C2, 1.7, hold), 0.76) * 0.5)
    else:
        parts.append(at(choir(r, (C2, E2, G2), 1.7, "ah", None, hold), 0.76) * 0.45 * (f - 1))
    if f == 3:
        parts.append(at(mix(strike(r, "bell", C, 2.0, 0.6, 0.8, 0.003), thump(0.5, 110, 50, 0.14)), 0.76) * 1.0)
    return cut(room(r, mix(*parts), "hangar", 0.3), 0.76 + d, 0.6)


@own("passive_shield_allies", "soft")
def clean(r, f):
    return room(r, mix(play(r, f, (C2, E2, G2), 0.5, [(0, 0), (0.03, 1), (0.25, 0.7), (0.5, 0)]), strike(r, "glass", C3, 0.5, 0.4, 0.3, 0.002) * 0.35), "deck", 0.24)


@own("passive_damage_enemies", "soft")
def wrong(r, f):
    n = (C, C * 1.06, 370.0)
    x = organ(r, n if f > 1 else n[:2], 0.42, RANKS[f], [(0, 0), (0.012, 1), (0.2, 0.7), (0.42, 0)])
    return room(r, mix(drive(x, 3.0), key(r) * 0.6, thump(0.16, 150, 60, 0.04) * 0.6), "deck", 0.18)


@own("death", DYING)
def out_of_air(r, f):
    # Four pipes let their air out one after another, and the biggest shudders before it goes, from 1.02 to 1.42 s.
    air = mix(*[at(sigh(r, n, 0.6, 0.74), t) * a for n, t, a in ((C3, 0.04, 0.7), (G2, 0.27, 0.75), (E2, 0.5, 0.8), (C2, 0.73, 0.9))])
    d = 0.75
    low = {1: C, 2: C, 3: C / 2}[f]
    curve = low * line(d, (0, 1), (0.4, 0.95), (d, 0.66)) * (1 + 0.035 * np.sin(2 * math.pi * 11 * tt(d)))
    bass = pipe(r, curve, d, [(0, 0), (0.06, 1), (0.42, 0.75), (d, 0)], 0.3) * (0.65 + 0.35 * (np.sin(2 * math.pi * 11 * tt(d)) > -0.2))
    parts = [air * 0.75, at(bass, 0.98) * 1.2]
    if f > 1:
        parts += [at(sigh(r, n / 2, 0.6, 0.74), t) * 0.5 for n, t in ((C3, 0.04), (G2, 0.27), (E2, 0.5), (C2, 0.73))]
    if f > 2:
        parts += [at(pipe(r, curve * 2, d, [(0, 0), (0.06, 0.6), (d, 0)], 0.2), 0.98) * 0.6, at(strike(r, "bell", G / 2, 1.4, 0.5, 0.6, 0.003), 1.02) * 0.4]
    return cut(room(r, mix(*parts), "hangar", 0.26), 2.4, 0.6)


@own("fall", "land", 1, (1,))
def bow(r, f):
    # A pipe drops in its slot for each note, the case settles on the deck at 0.99 s and bows till its crown knocks at 1.42 s.
    slots = mix(*[at(mix(strike(r, "wood", 250 - 25 * i, 0.14, 0.75, 2.0), strike(r, "plate", 620 - 70 * i, 0.2, 0.7, 0.25) * 0.4), t) for i, t in enumerate((0.13, 0.36, 0.6, 0.83))])
    case = mix(strike(r, "wood", 105, 0.45, 0.8, 2.6), thump(0.35, 125, 46, 0.09) * 1.2)
    crown = mix(strike(r, "plate", 230, 0.6, 0.8, 0.5), strike(r, "wood", 90, 0.4, 0.7, 2.6) * 0.8, thump(0.35, 120, 44, 0.09))
    return room(r, mix(slots * 0.5, at(case, 0.97), at(crown, 1.41) * 0.8), "deck", 0.2)


@sound("skins/chorus_cathedral_loop", "loop", 1, True)
def quiet_pipe(r):
    # One low pipe left open, and the wind in the chest behind it.
    d = 4.6
    x = pipe(r, np.full(n_of(d), 130.75), d, [(0, 1), (d, 1)], 0.2) + pipe(r, np.full(n_of(d), 196.0), d, [(0, 1), (d, 1)], 0.1) * 0.4
    return x * slow(r, d, 0.6, 0.75, 1.0) + bp(pink(r, d), 250, 900) * slow(r, d, 1.5, 0.15, 0.4)


@sound("skin_cues/chorus_cathedral_kill", "soft")
def passing_bell(r):
    # One stroke of the tower bell.
    return room(r, mix(strike(r, "bell", G, 1.1, 0.7, 0.5, 0.003), organ(r, (C2, G2), 0.6, (1, 2), [(0, 0), (0.05, 0.4), (0.6, 0)]) * 0.5), "hangar", 0.24)
