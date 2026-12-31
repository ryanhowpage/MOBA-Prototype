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
def burrow(r):
    # The bit bites and the whole mech sinks after it; the last of it is muffled by the rock.
    d = 0.7
    down = drill(r, d, line(d, (0, 14), (0.15, 34), (d, 24)), 1.2, [(0, 0.5), (0.1, 1), (0.4, 0.8), (d, 0)])
    under = lp(motor(r, d, line(d, (0, 40), (d, 26)), 3, 0.9, [(0, 0.2), (0.3, 1), (d, 0)]), 420) * 1.4
    return room(r, mix(slab(r, 0.9, 0.3) * 0.5, down, under, rubble(r, 0.6, 560, [(0, 60), (0.6, 12)]) * 0.7), "deck")


@sound("champions/regolith_surface", "land")
def surface(r):
    # The ground heaves and bursts with the mech under it.
    return room(r, mix(boom(r, 0.8, 100, 36, 0.2) * 0.9, slab(r, 1.1, 0.6), at(rubble(r, 0.8, 480), 0.02), at(drill(r, 0.3, glide(0.3, 30, 14), 0.8), 0.02) * 0.45), "deck")


@sound("champions/regolith_w")
def plant(r):
    # A short bite of the drill, the charge drops in the hole and arms: two clicks.
    d = 0.24
    clicks = mix(at(strike(r, "steel", 1150, 0.12, 0.8, 0.3), 0.27), at(strike(r, "steel", 1550, 0.14, 0.8, 0.35), 0.36))
    return room(r, mix(drill(r, d, glide(d, 16, 30), 1.0, [(0, 0.5), (0.08, 1), (d, 0)]), at(slab(r, 0.65, 0.2), 0.19) * 0.8, clicks * 0.8), "deck")


@sound("champions/regolith_blast", "land")
def blast(r):
    return room(r, mix(boom(r, 1.1, 88, 31, 0.3) * 1.2, slab(r, 1.2, 0.8), at(rubble(r, 1.0, 380), 0.03), at(rubble(r, 0.7, 900), 0.12) * 0.4), "hangar", 0.2)


@sound("champions/regolith_e")
def ore_wall(r):
    # Slabs of ore shove up out of the deck side by side, then lock shoulder to shoulder.
    grind = groan(r, 0.5, glide(0.5, 48, 92), 0.9, [(0, 0), (0.06, 1), (0.4, 0.8), (0.5, 0)], (150, 340, 760))
    slabs = mix(*[at(mix(strike(r, "stone", r.uniform(130, 210), 0.4, 0.85, 1.4), thump(0.22, 135, 52, 0.06) * 0.9) * (0.7 + 0.06 * i), 0.03 + 0.055 * i) for i in range(5)])
    lock = mix(strike(r, "stone", 120, 0.6, 0.9, 1.2), strike(r, "iron", 190, 0.4, 0.7, 0.3) * 0.4)
    return room(r, mix(grind * 0.8, rubble(r, 0.6, 520) * 0.6, slabs, at(lock, 0.36) * 0.9, at(rubble(r, 0.4, 1100), 0.38) * 0.35), "deck")


@sound("champions/regolith_r", "ult")
def core_drill(r):
    # The mouth of the shaft opens, and the bit runs away through the rock for a second.
    d = 1.1
    turn = line(d, (0, 14), (0.2, 38), (0.9, 42), (d, 30))
    deep = lp(motor(r, d, line(d, (0, 34), (0.3, 62), (d, 58)), 3, 1.0, [(0, 0.3), (0.3, 1), (0.95, 0.9), (d, 0)]), 520) * 1.3
    return room(r, mix(slab(r, 1.15, 0.5) * 0.9, drill(r, d, turn, 1.3, [(0, 0.5), (0.12, 1), (0.45, 0.6), (0.95, 0.55), (d, 0)]) * 1.05, deep, rubble(r, d, 420, [(0, 60), (d, 24)]) * 0.6,
                       whoosh(r, 0.5, 80, 420, 0.4, 0.9, 0.9) * 0.6), "hangar", 0.16)


@sound("champions/regolith_breakout", "ult_land")
def breakout(r):
    # Tons of deck go up at once, with the bit still screaming in the middle.
    return room(r, mix(boom(r, 1.4, 96, 28, 0.38) * 1.3, slab(r, 1.3, 0.9), at(drill(r, 0.45, glide(0.45, 40, 12), 1.2), 0.01) * 0.7, at(rubble(r, 1.3, 400), 0.04), at(rubble(r, 0.9, 950), 0.15) * 0.4), "hangar", 0.2)


@sound("champions/regolith_ore", "soft")
def pick_up(r):
    # A lump of ore clunks into the rack.
    return room(r, mix(strike(r, "stone", 340, 0.2, 0.7, 1.2), at(strike(r, "iron", 420, 0.22, 0.7, 0.35), 0.05) * 0.7, rubble(r, 0.16, 900) * 0.35), "tight")


@sound("champions/regolith_shaft", "soft")
def shaft(r):
    # Someone drops into the shaft: a whoosh down a stone throat.
    d = 0.55
    return room(r, mix(whoosh(r, d, 160, 760, 0.3, 1.4, 0.9), at(rubble(r, 0.35, 700), 0.05) * 0.4, thump(0.2, 130, 60, 0.05) * 0.7), "deck")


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
