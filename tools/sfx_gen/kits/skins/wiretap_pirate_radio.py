"""Pirate Radio, Wiretap's Deep Space skin: a shanty on an old wax record,
broadcast from a mast, with a brass parrot that says it all again and a sea of
static under it."""
from build import sound
from kits.skins._harbor import rope, ship_bell
from kits.skins._sea import splash
from kits.skins._wires import *
from studio import *

NAME = "skins/wiretap_pirate_radio_"
## The three notes he sends, and the parrot sends back.
CALL = [(7, 0.5), (5, 0.5), (0, 1)]


def call(r, beat=0.085, f=440.0):
    return tune(r, beat, CALL, f, False)


@sound(NAME + "attack", "attack", 3)
def attack(r):
    # A swing of the handset, and one button of the squeezebox off the record.
    f = 440 * r.choice([1.0, 1.189, 0.891])
    return cut(room(r, mix(whoosh(r, 0.14, 500, 2100, 0.4) * 0.6, strike(r, "plate", 760 * r.uniform(0.96, 1.04), 0.12, 0.85, 0.2) * 0.7, smack(r, 0.02, 1100, 6500, 0.004) * 0.7,
                           at(old_record(r, concertina(r, 0.17, f)), 0.015) * 1.2, thump(0.08, 200, 95, 0.02) * 0.7), "tight"), 0.32, 0.08)


@sound(NAME + "hit", "hit")
def attack_hit(r):
    return cut(room(r, mix(thump(0.13, 200, 85, 0.035), splash(r, 0.16, 0.4) * 0.5, surf(r, 0.16, 0.15) * 0.6, strike(r, "plate", 620, 0.1, 0.8, 0.2) * 0.5), "tight"), 0.26, 0.08)


@sound(NAME + "q")
def on_the_air(r):
    # The needle drops and three notes of the shanty go out on the carrier.
    sent = old_record(r, call(r))
    return cut(room(r, mix(key(r, 0.6), wax(r, 0.55) * 0.7, at(sent, 0.02) * 1.5, whoosh(r, 0.4, 450, 2600, 0.3) * 0.6, thump(0.16, 210, 85, 0.045) * 0.9), "deck", 0.16), 0.78, 0.25)


@sound(NAME + "q_repeat")
def the_parrot_repeats(r):
    # The same three notes, squawked in brass.
    said = mix(*[at(squawk(r, 0.15 if i < 2 else 0.24, 620 * 2 ** ((s - 5) / 12)), 0.1 * i) for i, (s, _) in enumerate(CALL)])
    return cut(room(r, mix(wings(r, 0.12, 2) * 0.5, wax(r, 0.4) * 0.4, at(said, 0.02), thump(0.12, 200, 90, 0.035) * 0.6), "deck", 0.2), 0.82, 0.3)


@sound(NAME + "q_impact", "hit")
def call_lands(r):
    return cut(room(r, mix(thump(0.18, 185, 65, 0.05), old_record(r, concertina(r, 0.2, 220)) * 1.2, splash(r, 0.25, 0.6) * 0.6, smack(r, 0.05, 800, 6500, 0.01) * 0.8), "tight"), 0.34, 0.12)


@sound(NAME + "w")
def off_course(r):
    # The dial slapped round past two stations, and the swell of static coming. The ship drops at half a second.
    bits = mix(at(old_record(r, concertina(r, 0.08, 587)), 0.07), at(old_record(r, concertina(r, 0.08, 392)), 0.2), at(squawk(r, 0.1, 700) * 0.4, 0.33))
    return cut(room(r, mix(key(r), bits * 1.1, surf(r, 0.55, 0.9) * 0.9, rope(r, 0.45, 90, 140) * 0.4), "tight"), 0.58, 0.05)


@sound(NAME + "w_land", "land")
def static_ship(r):
    # Her bow comes down on the deck: timber, a breaking wave of static, and the bell cut short.
    bow = mix(strike(r, "wood", 170, 0.3, 0.8, 3.0), thump(0.32, 160, 50, 0.09) * 1.3, smack(r, 0.05, 600, 6000, 0.01))
    return cut(room(r, mix(bow, surf(r, 0.6, 0.12) * 1.3, at(ship_bell(r, 392, 0.4, 0.5), 0.04) * 0.5, at(rope(r, 0.4, 100, 60), 0.1) * 0.6, splash(r, 0.5, 0.9) * 0.6), "deck", 0.14), 0.88, 0.28)


@sound(NAME + "w_impact", "hit")
def washed_over(r):
    return cut(room(r, mix(thump(0.13, 180, 75, 0.035), surf(r, 0.28, 0.2), old_record(r, concertina(r, 0.22, 330), np.linspace(1.0, 0.4, 20)), at(key(r, 0.5), 0.2)), "tight"), 0.34, 0.08)


@sound(NAME + "e")
def full_sail(r):
    # The shanty takes off, each bar faster than the last, with the wind in the canvas.
    d = 0.95
    run = old_record(r, fit(tune(r, 0.1), d), np.linspace(0.9, 2.3, 40))
    run = run[:n_of(0.62)] * line(0.62, (0, 1), (0.56, 0.9), (0.62, 0))
    return cut(room(r, mix(key(r, 0.8), at(run, 0.04) * 1.4, whoosh(r, 0.6, 320, 3000, 0.5, 1.2, 0.6) * 0.8, cloth(r, 0.3, 0.8) * 0.7, at(thump(0.15, 165, 80, 0.045), 0.03)), "tight"), 0.85, 0.25)


@sound(NAME + "r", "ult")
def all_hands(r):
    # The horn's clamp shuts, the record is dragged backward, the parrot shouts, and it plays. What was caught follows at once.
    back = old_record(r, fit(tune(r, 0.05), 0.34), np.linspace(2.6, 0.9, 20))[::-1]
    shut = mix(strike(r, "steel", 930, 0.3, 0.9, 0.4) * 0.6, key(r))
    return cut(room(r, mix(shut, at(back, 0.03) * 1.2, at(squawk(r, 0.16, 720, 1.1), 0.17) * 0.7, at(key(r, 1.2), 0.36), at(thump(0.3, 150, 55, 0.08), 0.36) * 1.2, at(ship_bell(r, 392, 0.5, 0.5), 0.36) * 0.5, at(wax(r, 0.5), 0.34)), "deck", 0.14), 0.95, 0.3)


@sound(NAME + "r_static", "ult")
def dead_air(r):
    # Nothing on the record: a whole sea of static breaks, with a mast groaning in it.
    return cut(room(r, mix(surf(r, 1.05, 0.12) * 1.5, drive(surf(r, 0.6, 0.1), 2.5) * 0.6, boom(r, 0.8, 130, 42, 0.22), rope(r, 0.8, 120, 55) * 0.7, at(squawk(r, 0.3, 480, 0.8), 0.1) * 0.5), "deck", 0.18), 1.2, 0.45)


@sound(NAME + "passive", "soft")
def got_it(r):
    # Caught on wax: a needle drop, a turn of crackle, and the parrot clears its throat.
    return cut(room(r, mix(key(r, 0.8), at(wax(r, 0.4), 0.04), at(squawk(r, 0.09, 700), 0.16) * 0.6, at(squawk(r, 0.12, 840), 0.28) * 0.6), "tight"), 0.52, 0.12)


@sound(NAME + "switched", "soft")
def other_side(r):
    # The record turned over.
    return cut(room(r, mix(key(r, 0.6), whoosh(r, 0.12, 600, 1800, 0.5) * 0.5, at(strike(r, "wood", 420, 0.08, 0.7, 1.6), 0.13), at(wax(r, 0.14), 0.14)), "tight"), 0.3, 0.08)


@sound(NAME + "bite", "soft")
def a_scrap(r):
    return cut(room(r, mix(key(r, 0.4), at(squawk(r, 0.09, 900, 1.15), 0.03) * 0.7), "tight"), 0.2, 0.06)


@sound(NAME + "bite_hit", "hit")
def scrap_back(r):
    return cut(room(r, mix(squawk(r, 0.16, 760, 1.2) * 0.9, thump(0.12, 225, 95, 0.03), smack(r, 0.04, 1200, 7000, 0.006) * 0.6), "tight"), 0.28, 0.08)


@sound(NAME + "fall", "land")
def signs_off(r):
    # The horn runs down for a second. Knees at 0.6 s, over on the floor at 1.2 s, the parrot flying to the hat from 0.46 to 1.3 s;
    # it bows its head and gives one last quiet squawk at 1.45 s.
    d = 1.1
    down = old_record(r, fit(tune(r, 0.13), d), np.linspace(1.0, 0.18, 40)) * line(d, (0, 1), (0.8, 0.7), (d, 0))
    knees = mix(thump(0.26, 140, 55, 0.07) * 1.1, strike(r, "plate", 310, 0.25, 0.7, 0.3) * 0.5, cloth(r, 0.2, 0.9) * 0.7)
    floor = mix(thump(0.32, 120, 48, 0.09) * 1.5, strike(r, "plate", 230, 0.4, 0.7, 0.5) * 0.6, strike(r, "wood", 240, 0.2, 0.7, 2.0) * 0.7, smack(r, 0.05, 400, 3500, 0.012) * 0.6)
    return cut(room(r, mix(down * 0.75, wax(r, 1.75, [(0, 0.6), (1.4, 0.6), (1.75, 0)]) * 0.5, at(knees, 0.6), at(wings(r, 0.8, 7), 0.46) * 0.6, at(floor, 1.18), at(thump(0.12, 150, 70, 0.03), 1.38) * 0.4, at(squawk(r, 0.26, 420, 0.8), 1.45) * 0.4), "deck", 0.16), 1.95, 0.3)
