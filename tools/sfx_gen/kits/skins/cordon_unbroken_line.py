"""Unbroken Line (Cordon's Flagship skin): marching boots, shields locking and
one shouted order. More of the line answers with each form. The slots and their
timing are Cordon's own (kits/cordon.py)."""
from kits.skins._crowds import *

ID = "cordon_unbroken_line"


@voiced(ID, "attack", "attack", (1, 2, 3), 2, 0.38)
def bash(r, k):
    return room(r, mix(whoosh(r, 0.12, 130, 560, 0.8) * 0.6, at(shield_lock(r, k, 0.022, 210 * r.uniform(0.95, 1.05)), 0.03)), "tight")


@voiced(ID, "q", "cast", (1, 2, 3), 1, 0.75)
def drag_line(r, k):
    return room(r, mix(whoosh(r, 0.22, 350, 1800, 0.4, 1.4, 0.3), at(chain(r, 0.32, 55, 1300, 1.5) * 0.9, 0.05), shield_lock(r, k, 0.04, 330) * 0.8, order(r, 2 * k, 0.2, 165) * 0.35 * (k - 1)), "deck")


@voiced(ID, "q_impact", "hit", (1,), 1, 0.45)
def cuff(r, k):
    return room(r, mix(shield_lock(r, 3, 0.03, 390), at(strike(r, "iron", 240, 0.4, 0.8, 0.3), 0.06)), "deck")


@voiced(ID, "w", "cast", (1, 3), 1, 0.85)
def barrier(r, k):
    # The row closes shield by shield, and in form 3 a second one over it.
    n = 4 + k
    return room(r, mix(*[at(whoosh(r, 0.1, 400, 1900, 0.8, 1.5, 0.2) * 0.35, 0.03 * i) for i in range(4)], at(shield_lock(r, n, 0.045, 240), 0.06), at(swell(r, 0.6, [196.0, 293.7], None, 900) * 0.35, 0.2)), "deck")


@voiced(ID, "e", "cast", (1,), 1, 0.7)
def stand_firm(r, k):
    # Two boots, then the shield's foot on the deck at 0.1 s.
    return room(r, mix(march(r, 2, 0.1, 3), at(mix(shield_lock(r, 1, 0.1, 170), thud(0.35, 140, 46, 0.09) * 1.2, strike(r, "stone", 250, 0.2, 0.9, 1.6)), 0.1), at(shield_lock(r, 5, 0.05, 300) * 0.45, 0.2)), "deck")


@voiced(ID, "e_land", "land", (1, 3), 1, 0.75)
def wall_up(r, k):
    return room(r, mix(shield_lock(r, 4 + k, 0.011, 190) * 1.0, burst(r, 0.6, 135, 44, 0.13), order(r, 2 + 2 * k, 0.28, 140) * 0.7, rubble(r, 0.35, 420) * 0.4), "deck")


@voiced(ID, "r", "ult", (1, 2, 3), 1, 1.35)
def bastion(r, k):
    # The order first. The whole line steps up and locks at 0.3 s.
    return room(r, mix(order(r, 2 + 3 * k, 0.32, 145) * 1.1, at(march(r, 2 + k, 0.13, 3 + 2 * k), 0.06), at(mix(shield_lock(r, 5 + 2 * k, 0.03, 200), burst(r, 0.8, 125, 38, 0.2) * 1.1), 0.3),
        at(choir(r, 0.8, [98.0, 146.8, 196.0][:k], "oh") * 0.5 * (k - 1), 0.4), at(swell(r, 0.8, [146.8, 220.0], None, 900) * 0.4, 0.35)), "hangar", 0.12)


@voiced(ID, "passive", "soft", (1,), 1, 0.45)
def sworn(r, k):
    return room(r, shield_lock(r, 3, 0.05, 350), "deck")


@voiced(ID, "fall", "land", (1,), 1, 1.75)
def fall(r, k):
    # One knee at 0.38 s, both at 0.77 s, the shoulder on the shield at 1.09 s; the ghosts' shields close as a roof by 1.5 s.
    knees = mix(at(mix(boot(r), strike(r, "plate", 230, 0.2, 0.6, 0.3)) * 0.6, 0.34), at(mix(boot(r), strike(r, "plate", 210, 0.25, 0.6, 0.3)) * 0.85, 0.72))
    return room(r, mix(knees, at(mix(shield_lock(r, 1, 0.1, 150), thud(0.4, 130, 44, 0.1) * 1.3, strike(r, "stone", 230, 0.2, 0.9, 1.4)), 1.05),
        at(shield_lock(r, 2, 0.12, 260) * 0.7, 1.36)), "cave", 0.14)