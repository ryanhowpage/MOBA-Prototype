"""Double Trouble (Strafe's Flagship skin): a steam whistle, a card shuffle and
six fast shots. Form 1 fires two of them, form 2 four, form 3 all six. The
slots and their timing are Strafe's own (kits/strafe.py)."""
from kits.skins._crowds import *

ID = "strafe_double_trouble"


@voiced(ID, "attack", "attack", (1, 2, 3), 2, 0.34)
def right_gun(r, k):
    return room(r, mix(shot(r, r.uniform(0.95, 1.05), 1.0), at(shells(r, 1, 0.1) * 0.5, 0.12), at(shot(r, 1.25, 0.6) * 0.3 * (k - 1), 0.028)), "tight")


@voiced(ID, "attack_left", "attack", (1, 2, 3), 2, 0.34)
def left_gun(r, k):
    return room(r, mix(shot(r, r.uniform(1.18, 1.32), 0.8), at(cylinder(r, 0.08, 3) * 0.5, 0.09), at(shot(r, 1.5, 0.6) * 0.3 * (k - 1), 0.028)), "tight")


@voiced(ID, "attack_both", "attack", (1, 3), 2, 0.42)
def both_guns(r, k):
    return room(r, mix(six(r, 2 if k == 1 else 4, 0.065 if k == 1 else 0.04), at(shells(r, 2, 0.14) * 0.5, 0.16)), "tight")


@voiced(ID, "q", "cast", (1, 2), 1, 0.65)
def slide_step(r, k):
    # Boots over the boards for 0.16 s, and cards slipping out of a sleeve.
    slide = sweep_filter(pink(r, 0.24), glide(0.24, 1900, 600), 1.2) * line(0.24, (0, 1), (0.16, 0.8), (0.24, 0)) * 1.6
    return room(r, mix(slide, thud(0.14, 170, 70, 0.035), shuffle(r, 0.22 + 0.08 * k, 9 + 6 * k) * 0.8, at(puff(r, 0.3) * 0.5, 0.12)), "deck")


@voiced(ID, "w", "cast", (1, 3), 1, 0.8)
def hot_mags(r, k):
    # The shuffle; both wheels are full and shut at 0.2 s, and spun.
    snap = at(mix(strike(r, "steel", 900, 0.16, 0.95, 0.2), thud(0.1, 230, 100, 0.025), smack(r, 0.02, 1200, 8000, 0.004)), 0.2)
    return room(r, mix(shuffle(r, 0.36, 22) * 1.0, snap, at(cylinder(r, 0.3, 10), 0.24), at(whistle(r, 0.3, 1050) * 0.35 * (k - 1) * 0.5, 0.3)), "deck")


@voiced(ID, "e", "cast", (1, 2, 3), 1, 0.7)
def pin_down(r, k):
    # From 0.05 s: two, four, six.
    return room(r, mix(flick(r), at(six(r, 2 * k, 0.05), 0.04), at(shells(r, 2 * k, 0.25), 0.26)), "deck")


@voiced(ID, "e_impact", "hit", (1,), 1, 0.42)
def pin_down_hit(r, k):
    return room(r, mix(thud(0.3, 180, 52, 0.07) * 1.2, smack(r, 0.05, 500, 7000, 0.010), flick(r) * 1.2, strike(r, "wood", 380, 0.15, 0.95, 1.0) * 0.8, rubble(r, 0.3, 600) * 0.4), "deck")


@voiced(ID, "r", "ult", (1, 2, 3), 1, 1.35)
def overclock(r, k):
    # The whistle blows, the deck goes up, and at 0.3 s every gun she has.
    return room(r, mix(whistle(r, 0.5, 880) * (0.8 + 0.1 * k), at(shuffle(r, 0.3, 20) * 0.8, 0.02), at(six(r, 2 * k, 0.075), 0.3), at(burst(r, 0.7, 130, 42, 0.18) * 0.9, 0.3), at(puff(r, 0.6), 0.36), at(shells(r, 3 * k, 0.5), 0.6)), "hangar", 0.12)


@voiced(ID, "passive_tally", "soft", (1,), 1, 0.35)
def tally(r, k):
    return room(r, mix(flick(r) * 1.2, at(flick(r), 0.07), at(strike(r, "bell", 2100, 0.22, 0.6, 0.15) * 0.5, 0.08)), "tight")


@voiced(ID, "passive_true_shot", "soft", (1,), 1, 0.55)
def true_shot(r, k):
    # The ace, turned over.
    return room(r, mix(shuffle(r, 0.16, 8) * 0.7, at(mix(flick(r) * 1.5, thud(0.12, 200, 90, 0.03)), 0.18), at(whistle(r, 0.28, 1170) * 0.5, 0.2)), "deck")


@voiced(ID, "fall", "land", (1,), 1, 1.75)
def fall(r, k):
    # Both guns go as she spins (0.3 s), cards everywhere; knees at 0.85 s, the ace lands at 1.06 s, she is on her back at 1.3 s and the hat settles on the ace at 1.52 s.
    guns = mix(at(strike(r, "steel", 620, 0.25, 0.8, 0.25), 0.32), at(strike(r, "steel", 760, 0.22, 0.8, 0.22), 0.44)) * 0.8
    return room(r, mix(guns, at(shuffle(r, 0.6, 24) * 0.6, 0.25), at(whistle(r, 0.55, 700) * 0.3, 0.45), at(thud(0.2, 150, 58, 0.06) * 0.7, 0.82), at(flick(r) * 1.2, 1.04),
        at(mix(thud(0.35, 135, 48, 0.09) * 1.3, cloth(r, 0.3, 1.2) * 1.2), 1.28), at(cloth(r, 0.14, 0.7) * 1.1, 1.5)), "cave", 0.14)