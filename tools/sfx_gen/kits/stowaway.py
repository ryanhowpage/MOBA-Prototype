"""Stowaway: freight nobody checked. Hollow crates, tarp, and two hooked
knives. What gives her away is always the same: a knock on wood from inside."""
from build import sound
from studio import *
from kits._pilots import *


def knock(r, n=2, f=250, gap=0.09):
    return mix(*[at(crate(r, f * (1 + 0.04 * i), 0.22), gap * i) for i in range(n)])


def crash(r, d=0.6, size=1.0):
    """A crate bursting."""
    return mix(splinter(r, 0.25) * 1.2, crate(r, 170 / size, 0.4, 1.6) * 1.2, thud(0.3, 150 / size, 52, 0.07), smack(r, 0.06, 400, 5000, 0.011), at(planks(r, d, [(0, 34), (d, 6)]), 0.08) * 0.8)


def tarp(r, d=0.3):
    return mix(cloth(r, d, 1.0) * 1.3, whoosh(r, d, 160, 700, 0.35, 0.8, 0.4) * 0.5)


def stab(r, f=2600):
    return mix(slice_(r, 0.1, 1700, 6000, f), at(mix(smack(r, 0.04, 500, 5500, 0.007), thud(0.12, 175, 80, 0.03) * 0.8, cloth(r, 0.08, 0.8) * 0.6), 0.03))


@sound("attacks/stowaway", "attack", 3)
def attack(r):
    return room(r, mix(stab(r, 2500 * r.uniform(0.9, 1.12)) * 0.8, cloth(r, 0.14, 0.7) * 0.4, at(knock(r, 1, 330 * r.uniform(0.9, 1.12)), 0.03) * 0.9), "tight")


@sound("champions/stowaway_q")
def gut_hook(r):
    # The right knife goes in now; the left one follows with the second stab's own sound.
    return room(r, mix(stab(r, 2350) * 1.1, sweep_filter(white(r, 0.2), glide(0.2, 3600, 1300), 2.0) * bell(0.2, 0.3) * 1.2, knock(r, 1, 300) * 0.5, tarp(r, 0.25) * 0.5), "deck")


@sound("champions/stowaway_q_impact", "hit", 2)
def gut_hook_hit(r):
    # A hook catching under plate and pulling.
    return room(r, mix(smack(r, 0.05, 500, 6500, 0.009), strike(r, "plate", 560, 0.18, 0.9, 0.25) * 0.7, thud(0.18, 180, 68, 0.04), at(sweep_filter(white(r, 0.12), glide(0.12, 1500, 4200), 2.4) * bell(0.12, 0.7), 0.02) * 1.0), "tight")


@sound("champions/stowaway_passive_second_stab", "hit", 2)
def second_stab(r):
    # Higher and longer than the first: this one rips on the way out.
    rip = scatter(r, 0.16, [(0, 90), (0.16, 160)], lambda q: bp(white(q, 0.012), 1100, 6500) * decay(0.012, 0.003, 0.0002) * 2, [(0, 0.5), (0.16, 1)], 0.4)[:n_of(0.16)]
    return room(r, mix(stab(r, 3300) * 1.1, at(rip, 0.04) * 0.9, at(strike(r, "steel", 3300, 0.35, 0.9, 0.4), 0.12) * 0.4), "tight")


@sound("champions/stowaway_w")
def stow(r):
    # A dive, a tarp, and a lid pulled shut at 0.25 s. Then one knock.
    lid = mix(crate(r, 190, 0.4, 1.5) * 1.2, strike(r, "steel", 1300, 0.12, 0.8, 0.12) * 0.5, thud(0.2, 140, 64, 0.05) * 0.8)
    return room(r, mix(tarp(r, 0.32) * 1.1, whoosh(r, 0.26, 300, 1400, 0.4) * 0.8, at(lid, 0.23), at(crate(r, 265, 0.18), 0.5) * 0.35), "deck")


@sound("champions/stowaway_e")
def jump_ship(r):
    # The lid goes and she is in the air by 0.07 s, both knives out.
    return room(r, mix(crash(r, 0.45, 0.85) * 0.9, at(whoosh(r, 0.36, 420, 2300, 0.4), 0.02) * 1.0, at(slice_(r, 0.12, 2000, 6500, 2700), 0.07) * 0.7, at(slice_(r, 0.12, 2300, 7200, 3050), 0.11) * 0.6, tarp(r, 0.3) * 0.7), "deck")


@sound("champions/stowaway_e_impact", "hit", 2)
def jump_ship_hit(r):
    # Both knives at once, and a hand over the mouth.
    gag = lp(cloth(r, 0.2, 1.0), 900) * 1.6
    return room(r, mix(stab(r, 2300), at(stab(r, 2900), 0.025) * 0.8, thud(0.28, 160, 52, 0.07) * 1.1, crate(r, 210, 0.25) * 0.5, at(gag, 0.06)), "deck")


@sound("champions/stowaway_r", "ult")
def breakout(r):
    # Her name goes on the paperwork: two crates set down, a stamp at 0.1 s, then something knocks from inside, closer each time.
    down = mix(crate(r, 150, 0.45, 1.7) * 1.2, at(crate(r, 185, 0.4, 1.5), 0.07), thud(0.35, 130, 46, 0.09))
    stamp = mix(strike(r, "iron", 230, 0.6, 0.8, 0.5), smack(r, 0.06, 400, 5000, 0.011), slice_(r, 0.16, 1500, 5600, 1900))
    inside = mix(*[at(crate(r, 215 + 14 * i, 0.3, 1.4), t) * (0.55 + 0.14 * i) for i, t in enumerate((0.5, 0.66, 0.92, 1.08, 1.2))])
    return room(r, mix(down, at(stamp, 0.09) * 1.1, tarp(r, 0.4) * 0.6, inside, groan(r, 1.2, 58, 0.7, [(0, 0), (0.5, 0.5), (1.1, 1), (1.2, 0)], (170, 350, 700)) * 0.35), "hangar", 0.16)


@sound("champions/stowaway_r_impact", "hit", 2)
def breakout_hit(r):
    return room(r, mix(stab(r, 2100) * 1.2, at(stab(r, 2700), 0.03), blast(r, 0.6, 140, 44, 0.13), strike(r, "plate", 360, 0.3, 0.9, 0.35) * 0.6, at(crash(r, 0.45, 1.1), 0.02) * 0.6), "deck")


@sound("champions/stowaway_passive", "soft")
def free_ride(r):
    # Under the tarp, holding still.
    return room(r, mix(tarp(r, 0.35), at(crate(r, 240, 0.2), 0.16) * 0.5), "tight")


@sound("champions/stowaway_passive_exit", "soft")
def climb_out(r):
    return room(r, mix(crash(r, 0.45, 0.8), tarp(r, 0.3) * 0.6), "tight")


@sound("champions/stowaway_passive_hop", "soft")
def hop(r):
    # From one lid to the next.
    feet = mix(*[at(crate(r, 300 + 40 * i, 0.12, 0.6), 0.055 * i) * 0.6 for i in range(3)])
    return room(r, mix(tarp(r, 0.22) * 0.6, feet, at(crate(r, 200, 0.3, 1.4), 0.2)), "tight")


@sound("champions/stowaway_passive_crit", "soft")
def first_cut(r):
    return room(r, mix(slice_(r, 0.14, 2300, 7400, 3600) * 1.1, at(strike(r, "steel", 3600, 0.45, 0.95, 0.55), 0.05) * 0.6, smack(r, 0.04, 700, 7000, 0.007) * 0.7), "tight")


@sound("champions/stowaway_passive_mark", "soft")
def mark(r):
    # Slats nailed shut around the one she wants.
    nails = mix(*[at(mix(crate(r, 330 + 30 * i, 0.12, 0.6), strike(r, "steel", 2100, 0.07, 0.95, 0.07) * 0.5), 0.07 * i) for i in range(4)])
    return room(r, mix(nails, at(crate(r, 180, 0.3, 1.4), 0.29) * 0.9), "tight")


@sound("champions/stowaway_passive_burst", "land")
def breakout_burst(r):
    # The minion was never just a minion.
    return room(r, mix(crash(r, 0.9, 1.35) * 1.3, blast(r, 0.8, 125, 40, 0.18), at(whoosh(r, 0.4, 380, 2100, 0.35), 0.03) * 0.8, at(slice_(r, 0.14, 1900, 6400, 2600), 0.08) * 0.7), "deck")


@sound("champions/stowaway_fall", "land")
def fall(r):
    # She curls up by 0.9 s and the suit goes out light by light. One last knock.
    knives = mix(at(strike(r, "steel", 2300, 0.4, 0.8, 0.35), 0.5), at(strike(r, "steel", 2700, 0.35, 0.8, 0.3), 0.62) * 0.8, at(strike(r, "steel", 2350, 0.2, 0.7, 0.2), 0.74) * 0.5) * 0.6
    lights = mix(*[at(mix(strike(r, "plate", 1500, 0.05, 0.8, 0.08), tone(glide(0.12, 900 - 160 * i, 380 - 60 * i)) * decay(0.12, 0.04) * 0.3), t) for i, t in enumerate((0.35, 0.85, 1.35))]) * 0.6
    body = mix(thud(0.35, 120, 50, 0.08), crate(r, 160, 0.4, 1.6) * 0.8, tarp(r, 0.35))
    return room(r, mix(tarp(r, 0.4) * 0.8, knives, at(body, 0.72) * 1.3, lights, at(knock(r, 1, 230), 1.5) * 0.5), "deck")
