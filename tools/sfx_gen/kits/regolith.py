"""Regolith: a diesel mining mech caked in asteroid rock, and its drill."""
from build import sound
from studio import *


def slab(r, size=1.0, d=0.6):
    """Tons of mech meeting rock."""
    return mix(thump(0.5, 112 / size, 38, 0.12, 1.9) * 1.1, strike(r, "stone", 128 / size, d, 0.8, 1.3), strike(r, "iron", 172 / size, d, 0.7, 0.35) * 0.6,
               smack(r, 0.07, 400, 4200, 0.014) * 0.8)


@sound("attacks/regolith", "attack", 3)
def attack(r):
    # The bit is already spinning when it goes in.
    return room(r, mix(drill(r, 0.34, glide(0.34, 26, 12), 1.1), at(slab(r, 0.75, 0.3), 0.02) * 0.9), "deck")


@sound("champions/regolith_q")
def ram(r):
    # Treads and engine open up, shoulder first.
    d = 0.85
    rev = motor(r, d, line(d, (0, 26), (0.12, 58), (d, 74)), 3, 0.95, [(0, 0.3), (0.06, 1), (0.6, 0.8), (d, 0)])
    return room(r, mix(slab(r, 0.9, 0.3) * 0.5, rev * 1.1, whoosh(r, 0.6, 100, 520, 0.4) * 0.8, rubble(r, 0.7, 520) * 0.4), "deck")


@sound("champions/regolith_q_impact", "hit", 2)
def ram_hit(r):
    return room(r, mix(slab(r, 1.0, 0.45), strike(r, "plate", 240, 0.4, 0.9, 0.5) * 0.6, at(rubble(r, 0.35, 620), 0.02) * 0.5), "deck")


@sound("champions/regolith_w")
def charge(r):
    # Drill up, then straight down into the deck until it blows at 0.35 s.
    d = 0.42
    return room(r, mix(slab(r, 0.7, 0.2) * 0.35, drill(r, d, glide(d, 10, 30), 1.2, [(0, 0.4), (0.12, 1), (0.36, 1), (d, 0)]) * 1.2,
                       groan(r, d, glide(d, 40, 90), 0.8, [(0, 0), (d, 1)], (150, 360, 800)) * 0.5), "deck")


@sound("champions/regolith_w_land", "land")
def quake(r):
    return room(r, mix(boom(r, 1.1, 88, 31, 0.3) * 1.2, slab(r, 1.2, 0.8), at(rubble(r, 1.0, 380), 0.03), at(rubble(r, 0.7, 900), 0.12) * 0.4), "hangar", 0.2)


@sound("champions/regolith_e")
def plating(r):
    # Boulders jump up and lock onto the hull, one after another.
    rocks = mix(*[at(mix(strike(r, "stone", r.uniform(180, 330), 0.35, 0.8, 1.4), strike(r, "plate", 220, 0.25, 0.6, 0.3) * 0.5, thump(0.16, 150, 66, 0.045) * 0.8) * (0.65 + 0.07 * i),
                     0.04 + 0.075 * i) for i in range(6)])
    return room(r, mix(rubble(r, 0.5, 600) * 0.5, rocks, at(strike(r, "plate", 185, 0.6, 0.8, 0.6), 0.5) * 0.9, at(rubble(r, 0.4, 1100), 0.5) * 0.4), "deck")


@sound("champions/regolith_r", "ult")
def core_drill(r):
    # A full turn of the whole mech with the bit screaming.
    d = 1.5
    turn = line(d, (0, 12), (0.25, 34), (0.9, 40), (d, 10))
    return room(r, mix(slab(r, 1.1, 0.5) * 0.7, drill(r, d, turn, 1.3, [(0, 0.3), (0.15, 1), (1.0, 1), (d, 0)]) * 1.1, whoosh(r, 0.6, 90, 460, 0.45, 0.9, 0.9),
                       at(boom(r, 0.9, 84, 32, 0.24), 0.28) * 0.9, at(rubble(r, 1.0, 420), 0.3) * 0.7), "hangar", 0.16)


@sound("champions/regolith_r_impact", "hit", 2)
def core_hit(r):
    return room(r, mix(slab(r, 1.15, 0.5), drill(r, 0.3, 32, 1.2) * 0.8, rubble(r, 0.45, 520) * 0.5), "deck")


@sound("champions/regolith_fall", "land")
def fall(r):
    # The engine chokes, the legs give at 0.65 s and the mech sits down in a heap; the bit ticks to a stop.
    d = 0.75
    choke = motor(r, d, line(d, (0, 34), (0.2, 22), (0.3, 30), (d, 7)), 3, 0.9, [(0, 1), (0.6, 0.7), (d, 0)]) * slow(r, d, 14, 0.2, 1.0)
    ticks = mix(*[at(strike(r, "iron", 420, 0.12, 0.7, 0.15), 1.0 + 0.09 * i + 0.022 * i * i) * (0.5 - 0.07 * i) for i in range(6)])
    return room(r, mix(choke, at(slab(r, 1.2, 0.9), 0.65) * 1.2, at(rubble(r, 0.9, 420), 0.68) * 0.7, ticks, at(gas(r, 0.9, 1500, 0.7, [(0, 1), (0.9, 0)]), 0.8) * 0.25), "deck")


@sound("bodies/regolith_loop", "loop", 1, True)
def idle(r):
    d = 6.6
    return mix(motor(r, d, 13, 3, 0.35, [(0, 1), (d, 1)]), lp(pink(r, d), 300) * 0.4)
