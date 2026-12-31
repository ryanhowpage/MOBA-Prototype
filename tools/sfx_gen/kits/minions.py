"""Lane minions. Dozens play at once, so every sound is short, light and dry:
the melee Bulwark is a plate shield, the caster Lancet a small arc gun, the
cannon a four-legged siege crawler, and the Siege Walker a machine the size of
a tower. Names are minions/<kind>_<event>; attack_melee, attack_ranged and
minion_death stay as the plain sounds for anything without its own."""
from build import sound
from studio import *
from kits._creatures import *


@sound("minions/melee_attack", "hit", 3)
def bulwark_attack(r):  # a shield edge on armor
    f = r.uniform(0.92, 1.08)
    return room(r, mix(strike(r, "plate", 520 * f, 0.13, 0.8, 0.12), strike(r, "steel", 980 * f, 0.1, 0.8, 0.05) * 0.5, thump(0.09, 210, 100, 0.02, 1.0) * 0.7), "tight", 0.1)


@sound("minions/caster_attack", "hit", 3)
def lancet_attack(r):  # a tiny arc gun
    f = r.uniform(0.93, 1.07)
    zip_ = tone(glide(0.11, 1500 * f, 420 * f, 0.6), shape="tri") * decay(0.11, 0.035, 0.001)
    return room(r, mix(zip_ * 0.7, arc(r, 0.07, 0.25, [(0, 1), (0.07, 0)]) * 0.5, thump(0.07, 260, 130, 0.016, 1.0) * 0.6), "tight", 0.1)


@sound("cannon_shot", "attack", 3)
def crawler_shot(r):  # a mortar kicks and the breech clacks open
    f = r.uniform(0.94, 1.06)
    kick = mix(thump(0.3, 170 * f, 58, 0.06) * 0.9, bp(white(r, 0.1), 300, 3200) * decay(0.1, 0.022, 0.0005) * 2.4, strike(r, "iron", 260 * f, 0.22, 0.8, 0.2) * 0.8)
    return room(r, mix(kick, at(strike(r, "steel", 720 * f, 0.1, 0.8, 0.08), 0.13) * 0.4), "deck", 0.16)


@sound("minions/walker_attack", "attack", 3)
def walker_shot(r):  # the Siege Walker: a heavy gun on a groaning frame
    f = r.uniform(0.95, 1.05)
    return room(r, mix(boom(r, 0.55, 135 * f, 44, 0.12) * 0.9, bp(white(r, 0.14), 260, 3000) * decay(0.14, 0.03, 0.0005) * 2.2, strike(r, "iron", 190 * f, 0.4, 0.85, 0.35) * 0.9,
                       at(strike(r, "plate", 420, 0.2, 0.7, 0.2), 0.16) * 0.4, at(gas(r, 0.25, 2600, 0.8, [(0, 0.8), (0.25, 0)]), 0.12) * 0.3), "deck")


@sound("minions/melee_death", "hit", 3)
def bulwark_death(r):  # the shield drops and rattles flat
    f = r.uniform(0.92, 1.08)
    return room(r, mix(thump(0.16, 170, 75, 0.04) * 0.8, scrap_hit(r, 330 * f, 0.22, 0.3), at(strike(r, "plate", 470 * f, 0.14, 0.6, 0.2), 0.11) * 0.6, at(strike(r, "plate", 500 * f, 0.1, 0.5, 0.2), 0.18) * 0.35), "tight")


@sound("minions/caster_death", "hit", 3)
def lancet_death(r):  # its cell shorts out and the shell tips over
    f = r.uniform(0.93, 1.07)
    out = tone(glide(0.2, 900 * f, 140 * f, 0.7), shape="tri") * decay(0.2, 0.08, 0.001)
    return room(r, mix(arc(r, 0.12, 0.4, [(0, 1), (0.12, 0)]) * 0.7, out * 0.5, at(scrap_hit(r, 520 * f, 0.16, 0.2), 0.1) * 0.8), "tight")


@sound("minions/cannon_death", "attack", 2)
def crawler_death(r):  # the front legs snap, the chassis slams down at 0.28 s and the barrel droops after it
    snap = mix(strike(r, "steel", 640, 0.12, 0.9, 0.2), smack(r, 0.04, 500, 5000, 0.008)) * 0.55
    slam = mix(thump(0.28, 145, 55, 0.07), strike(r, "iron", 210, 0.35, 0.75, 0.4), scrap_hit(r, 280, 0.3, 0.4) * 0.7)
    return room(r, mix(snap, at(gas(r, 0.3, 2400, 0.8, [(0, 1), (0.3, 0)]), 0.03) * 0.35, at(slam, 0.27), at(fall_apart(r, 0.35, 18, 480), 0.34) * 0.6), "deck")


@sound("minions/walker_death", "ult_land")
def walker_death(r):  # the joints scream, then tons of it come down
    lean = groan(r, 0.7, glide(0.7, 105, 48), 0.8, None, (280, 620, 1400))
    land = mix(boom(r, 1.1, 100, 32, 0.26), strike(r, "iron", 96, 1.1, 0.8, 0.8), at(fall_apart(r, 0.9, 20, 320), 0.05) * 0.8)
    return room(r, mix(lean * 0.8, arc(r, 0.25, 0.7) * 0.4, at(land, 0.55)), "hangar")


@sound("minion_death", "hit", 2)
def minion_death(r):  # anything else small: a dull clank and a puff
    return room(r, mix(thump(0.15, 180, 80, 0.04) * 0.8, scrap_hit(r, 400 * r.uniform(0.9, 1.1), 0.2, 0.25), gas(r, 0.15, 2600, 0.8, [(0, 1), (0.15, 0)]) * 0.3), "tight")


# What a minion sounds like when it is struck: the most repeated sound in a match.
@sound("minions/melee_hit", "soft", 3)
def bulwark_hit(r):  # a blow on the plate shield
    f = r.uniform(0.86, 1.14)
    return room(r, mix(thump(0.1, 200 * f, 95 * f, 0.022, 1.2), strike(r, "plate", 380 * f, 0.13, r.uniform(0.45, 0.8), 0.2) * 0.8,
                       smack(r, 0.03, 400, 3400, 0.007) * r.uniform(0.3, 0.8)), "tight", 0.08)


@sound("minions/caster_hit", "soft", 3)
def lancet_hit(r):  # a light shell with a cell inside: a knock, and it spits
    f = r.uniform(0.86, 1.14)
    return room(r, mix(thump(0.07, 290 * f, 150 * f, 0.015, 1.0) * 0.8, strike(r, "steel", 760 * f, 0.08, 0.5, 0.04) * 0.5,
                       at(arc(r, 0.06, 0.2, [(0, 1), (0.06, 0)]), r.uniform(0.004, 0.02)) * r.uniform(0.2, 0.5)), "tight", 0.08)


@sound("minions/cannon_hit", "soft", 4)
def crawler_hit(r):  # an iron barrel, hollow
    f = r.uniform(0.9, 1.1)
    return room(r, mix(thump(0.14, 160 * f, 70 * f, 0.03, 1.2), strike(r, "iron", 250 * f, 0.2, 0.6, 0.2) * 0.8, smack(r, 0.04, 300, 2600, 0.009) * 0.5), "tight", 0.1)


@sound("minions/walker_hit", "soft", 4)
def walker_hit(r):  # a building's worth of plate: it barely notices
    f = r.uniform(0.92, 1.08)
    return room(r, mix(thump(0.22, 125 * f, 48, 0.05, 1.2), strike(r, "plate", 145 * f, 0.3, 0.6, 0.3) * 0.7, strike(r, "iron", 330 * f, 0.15, 0.6, 0.15) * 0.4), "deck", 0.1)
