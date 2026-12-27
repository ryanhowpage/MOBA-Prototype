"""Grand Design, Orrery's Flagship skin: a wound spring, ticking gears and a
deep turning wheel. A clock, then a clock tower, then the works of the sky.

A plain name is the first form's, _2 and _3 the later ones; Grand Orrery
comes at level 6, so its plain name is the second form's."""
from kits.orrery import gears
from kits.skins._signals import *

each = forms("orrery_grand_design")
TOLL = {1: 330.0, 2: 220.0, 3: 147.0}
TEETH = {1: 1500.0, 2: 1050.0, 3: 760.0}


def toll(r, f, d=0.9, soft=0.5):
    """An hour struck on a heavy bell."""
    return mix(strike(r, "bell", f, d, soft, 0.22, 0.003), strike(r, "iron", f * 1.5, 0.2, 0.8, 0.2) * 0.35, thud(0.16, 170, 80, 0.04) * 0.5)


def catch(r, form):
    """The escapement dropping into its tooth."""
    return mix(strike(r, "iron", TEETH[form] * 0.5, 0.12, 0.9, 0.3), strike(r, "steel", TEETH[form] * 1.4, 0.08, 0.9, 0.1) * 0.6, thud(0.12, 210 - 25 * form, 85, 0.03))


@each("attack", "attack", 2)
def attack(r, form):
    # Tick, and a small planet is thrown on the tock.
    return room(r, mix(catch(r, form) * 0.7, whoosh(r, 0.18, 400, 1900 - 250 * form, 0.3, 1.4, 0.3) * 0.8, at(mix(catch(r, form) * r.uniform(0.7, 0.9), strike(r, "bell", TOLL[form] * r.choice([2.0, 2.25, 2.5]), 0.3, 0.5, 0.08, 0.003) * 0.5), 0.07), thud(0.18, 185 - 15 * form, 72, 0.04) * 0.8), "tight")


@each("q")
def set_orbit(r, form):
    # A few turns of the key; the new orbit drops into gear at 0.22 s.
    turn = winding(r, 0.24, 5 + form, TEETH[form] * 1.2)
    return cut(room(r, mix(turn * 0.9, at(catch(r, form), 0.22), at(toll(r, TOLL[form] * 1.5, 0.7), 0.22) * 0.8, at(gears(r, 0.6, line(0.6, (0, 26), (0.6, 9)), TEETH[form]), 0.26) * 0.7, wheel(r, 0.85, 98 - 15 * form, 3.5) * (0.35 + 0.2 * form)), "deck"), 0.95, 0.3)


@each("w")
def align(r, form):
    # The spring lets go on one beat, and everything lines up.
    d = 0.4
    spring = fm(glide(d, 300, 900 - 120 * form, 0.5), 2.76, line(d, (0, 2.2), (d, 0.2))) * decay(d, 0.1, 0.002) * 0.5
    return cut(room(r, mix(catch(r, form) * 0.7, at(mix(catch(r, form), spring, toll(r, TOLL[form] * 2, 0.6, 0.7) * 0.7, thud(0.25, 175, 60, 0.06), whoosh(r, 0.45, 350, 2600, 0.16, 1.3, 0.4) * 1.2, wheel(r, 0.5, 90 - 12 * form, 5, [(0, 1), (0.5, 0)]) * 0.25 * form), 0.06)), "deck"), 0.75, 0.25)


@each("w_impact", "hit", 1, (1, 3))
def align_hit(r, form):
    return cut(room(r, mix(strike(r, "stone", 480 - 60 * form, 0.2, 0.9, 1.3), smack(r, 0.05, 600, 6500, 0.01), thud(0.2, 175, 62, 0.05), strike(r, "bell", TOLL[form] * 2, 0.3, 0.6, 0.06) * 0.5, rubble(r, 0.25, 620) * 0.6), "tight"), 0.36, 0.12)


@each("e", "cast", 1, (1, 3))
def spin(r, form):
    # Wound hard, let go: the train races and the wheel under it runs away.
    d = 0.9
    race = gears(r, d, line(d, (0, 14), (0.3, 58 - 7 * form), (d, 20)), TEETH[form], [(0, 0.6), (0.3, 1), (d, 0)])
    return cut(room(r, mix(winding(r, 0.16, 4, TEETH[form]) * 0.8, race * 1.1, wheel(r, d, 104 - 16 * form, 7.0, [(0, 0), (0.25, 1), (d, 0)]) * (0.5 + 0.2 * form), whoosh(r, 0.45, 260, 1800, 0.5, 1.2, 0.5) * 0.9), "deck"), 1.0, 0.3)


@each("e_impact", "hit", 2, (1,))
def spin_hit(r, form):
    return room(r, drive(mix(catch(r, 1), strike(r, "stone", 560, 0.12, 0.9, 1.0) * 0.8, smack(r, 0.04, 800, 6500, 0.008), thud(0.15, 185, 76, 0.035)), 1.8), "tight")


@each("r", "ult", 1, (2, 3))
def grand_orrery(r, form):
    # Wound to the stop, four great locks, then the hour is struck and the heavens turn.
    d = 1.9 if form == 2 else 2.15
    locks = mix(*[at(mix(catch(r, form), thud(0.3, 135, 50, 0.08) * 0.6), 0.10 + 0.13 * i) * (0.35 + 0.1 * i) for i in range(4)])
    hours = mix(*[at(toll(r, TOLL[form] * q, 1.3, 0.55), 0.52 + 0.2 * i) * a for i, (q, a) in enumerate(((1.0, 1.0), (1.5, 0.7), (2.0, 0.6), (1.19, 0.7))[:form + 1])])
    return cut(room(r, mix(winding(r, 0.5, 14, TEETH[form]) * 0.7, locks, hours * 1.1, at(boom(r, 0.9, 108, 36, 0.22), 0.5) * 1.4, wheel(r, d, 66 if form == 2 else 49, 2.4, [(0, 0), (0.5, 1), (1.2, 0.7), (d, 0)]) * 1.3, at(gears(r, 1.2, line(1.2, (0, 24), (1.2, 7)), TEETH[form], [(0, 0.8), (1.2, 0)]), 0.55) * 0.7), "hangar", 0.18), d, 0.6)


@each("passive_planet_model", "soft", 1, (1,))
def model(r, form):
    return cut(room(r, mix(winding(r, 0.14, 4) * 0.7, at(catch(r, 1), 0.15) * 0.8, at(strike(r, "bell", 660, 0.4, 0.5, 0.1), 0.16) * 0.6), "tight"), 0.5, 0.15)


@each("fall", "land", 1, (1,))
def fall(r, form):
    # The spring runs down in four steps, each weaker (0.27, 0.56, 0.82 and 1.04 s), and one last tick.
    # Her sun drops at 1.33 s and rolls to a stop at 1.58 s.
    ends, parts = (0.27, 0.56, 0.82, 1.04), []
    for i, end in enumerate(ends):
        d = (0.26, 0.2, 0.15, 0.12)[i]
        run = gears(r, d, line(d, (0, 34 - 6 * i), (d, 12)), TEETH[form] * 0.93 ** i, [(0, 1), (d, 0.6)])
        parts += [at(run, end - d) * (0.6 - 0.1 * i), at(mix(catch(r, form), thud(0.22, 140 - 8 * i, 58, 0.055) * 1.1, cloth(r, 0.12, 0.8) * 0.4), end) * (0.75 + 0.1 * i)]
    sun = mix(strike(r, "bell", TOLL[form] * 1.5, 0.45, 0.6, 0.12, 0.003), thud(0.25, 150, 62, 0.06) * 1.2, strike(r, "stone", 420, 0.15, 0.8, 1.2) * 0.7)
    roll = lp(pink(r, 0.25), 900) * slow(r, 0.25, 30, 0.3, 1.0) * line(0.25, (0, 1), (0.25, 0)) * 1.2
    slack = fm(glide(1.05, 620, 90, 0.7), 2.76, line(1.05, (0, 1.8), (1.05, 0.3))) * line(1.05, (0, 0.6), (1.05, 0)) * 0.22
    return cut(room(r, mix(*parts, slack, wheel(r, 1.1, 72, 2.0, [(0, 1), (0.7, 0.6), (1.1, 0)]) * 0.45, at(catch(r, form), 1.1) * 0.5, at(sun, 1.33) * 2.2, at(roll, 1.35)), "cave", 0.12), 1.75, 0.15)
