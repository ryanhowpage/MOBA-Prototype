"""Turtle Island (Launchpad): surf and waterspouts, driftwood that creaks, and
one deep, slow voice older than the harbor."""
from build import sound
from studio import *
from kits._creatures import bubbles, splash
from kits.skins._deep_water import gush, stream
from kits.skins._dig import creak
from kits.skins._engines import tail_off
from kits.skins._harbor import whale


def one(slot, kind="cast", takes=1):
    """A sound of this skin, its tail cut where only the room is left."""
    def add(fn):
        cut_ = lambda r: tail_off(fn(r), 0.05)
        cut_.__module__ = fn.__module__
        sound("skins/launchpad_turtle_island_" + slot, kind, takes)(cut_)
        return fn
    return add


def surf(r, d, amp=None, size=1.0):
    """A wave running up a beach: a low roll, then the hiss of its foam."""
    roll = bp(pink(r, d), 90 / size, 520) * slow(r, d, 9, 0.6, 1.0) * 1.3
    foam = sweep_filter(white(r, d), glide(d, 900, 3400), 0.6) * line(d, (0, 0), (d * 0.45, 1), (d, 0)) * 0.5
    return (roll + foam) * line(d, *(amp or [(0, 0), (d * 0.3, 1), (d, 0)]))


def spout(r, d=0.6, size=1.0):
    """A blowhole: a round pop of pressure and a column of water after it."""
    return mix(thud(0.3, 150 / size, 48, 0.08) * 0.9, gush(r, d, size), at(splash(r, d * 0.7, size), 0.03) * 0.6)


def shell(r, f=900):
    """A big shell set down on wet sand."""
    return mix(strike(r, "stone", f * r.uniform(0.94, 1.06), 0.12, 0.8, 0.8), thud(0.12, 170, 80, 0.03) * 0.5, lp(smack(r, 0.05, 300, 2500, 0.015), 2200) * 0.5)


@one("attack", "attack", 2)
def attack(r):
    # A flipper as broad as a door.
    return room(r, mix(whoosh(r, 0.13, 160, 620, 0.75, 1.0, 0.8) * 0.6, at(mix(splash(r, 0.26, 1.1) * 0.8, thud(0.28, 140, 46, 0.08) * 1.1, lp(smack(r, 0.05, 300, 2600, 0.014), 2600)), 0.035)), "tight")


@one("q")
def breakers(r):
    # Three waves go out from under the shell, one after another.
    waves = mix(*[at(surf(r, 0.5, [(0, 0), (0.08, 1), (0.5, 0)], 1.1), 0.07 * i) * (1.0 - 0.15 * i) for i in range(3)])
    return room(r, mix(spout(r, 0.35, 1.1) * 0.8, waves, at(splash(r, 0.5, 1.3), 0.3) * 0.6, at(bubbles(r, 0.5, 22, 300, 1300), 0.2) * 0.3), "deck")


@one("q_impact", "hit", 2)
def wave_hit(r):
    return room(r, mix(splash(r, 0.32, 1.0), thud(0.24, 150, 52, 0.06) * 0.9), "tight")


@one("w")
def sand_bar(r):
    # Wet sand slumps down at 0.2 s and four shells stand up round it.
    drop = mix(thud(0.4, 120, 42, 0.12) * 1.1, bp(pink(r, 0.4), 200, 1800) * decay(0.4, 0.09, 0.004) * 1.3)
    return room(r, mix(creak(r, 0.2, 70, 110) * 0.5, at(drop, 0.19), *[at(shell(r, 780 + 90 * i), 0.36 + 0.04 * i) * 0.6 for i in range(4)], at(stream(r, 0.6, [(0, 0), (0.1, 1), (0.6, 0)]), 0.35) * 0.5), "deck")


@one("e")
def blowhole(r):
    # All four fountains at once, and it is off the floor.
    return room(r, mix(spout(r, 0.55, 1.35) * 1.1, at(whoosh(r, 0.5, 240, 1100, 0.45, 0.8), 0.04) * 0.6, at(whale(r, 0.5, [147, 220], [(0, 0), (0.1, 1), (0.5, 0)]), 0.02) * 0.45), "deck")


@one("r", "ult")
def deep_breath(r):
    # The oldest harbor in the sea lifts its head and calls. Kept under the count that runs with it.
    call = whale(r, 1.5, [98, 110, 165, 147, 110], [(0, 0), (0.25, 0.8), (0.8, 1), (1.5, 0)], 1.2)
    return room(r, mix(call * 0.9, surf(r, 1.3, [(0, 0), (0.5, 0.6), (1.1, 1), (1.3, 0)]) * 0.6, creak(r, 0.7, 48, 72) * 0.5, at(bubbles(r, 0.9, 18, 200, 800), 0.3) * 0.35), "hangar", 0.12)


@one("passive", "soft")
def ashore(r):
    # Shells clack up in a ring round whoever landed.
    return room(r, mix(*[at(shell(r, 860 + 70 * i), 0.05 * i) * (1 - 0.1 * i) for i in range(5)], stream(r, 0.35) * 0.35), "tight")


@one("passive_pad_land", "soft", 2)
def pad_land(r):
    return ashore(r)


@one("passive_pad_launch", "land", 2)
def pad_launch(r):
    return room(r, mix(spout(r, 0.6, 1.0), at(whoosh(r, 0.5, 300, 1300, 0.35, 0.8), 0.05) * 0.5, at(splash(r, 0.4, 0.8), 0.32) * 0.35), "deck")


@one("passive_ignition_land", "land", 2)
def crown(r):
    # The sea takes it: a slap, a crown of water, and the drops coming back.
    return room(r, mix(thud(0.5, 115, 40, 0.14) * 1.2, splash(r, 0.6, 1.7) * 1.1, at(surf(r, 0.5, [(0, 1), (0.5, 0)]), 0.08) * 0.5), "deck")


@one("passive_countdown", "land")
def tide_in(r):
    # Three slow bubbles, one per third of the second, over water that keeps rising; the spouts catch on the last.
    glug = mix(*[at(tone(glide(0.16, 190 + 50 * i, 420 + 90 * i, 1.5)) * decay(0.16, 0.06, 0.01), i / 3.0) * 0.8 for i in range(3)])
    return room(r, mix(glug, stream(r, 1.0, [(0, 0.1), (0.33, 0.3), (0.66, 0.6), (0.96, 1), (1.0, 0.2)]) * 0.7, bubbles(r, 1.0, 26, 260, 1100, [(0, 0.2), (1.0, 1)]) * 0.5, at(gush(r, 0.3, 1.1), 0.72) * 0.5), "deck")


@one("passive_liftoff", "land")
def island_up(r):
    return room(r, mix(spout(r, 1.0, 1.7) * 1.1, at(whoosh(r, 0.9, 160, 850, 0.3, 0.7), 0.08) * 0.5, at(whale(r, 0.9, [131, 196, 262], [(0, 0), (0.2, 1), (0.9, 0)]), 0.06) * 0.45, at(splash(r, 0.6, 1.2), 0.5) * 0.4), "hangar", 0.1)


@one("passive_touchdown", "ult_land")
def island_down(r):
    # An island lands in a harbor that was not built for it.
    slam = mix(burst(r, 1.2, 82, 27, 0.32), thud(0.6, 110, 36, 0.18) * 1.2, splash(r, 0.9, 2.4) * 1.2)
    ring = at(surf(r, 1.1, [(0, 0.4), (0.12, 1), (1.1, 0)], 1.4), 0.08) * 1.0
    back = mix(*[at(splash(r, 0.3, 0.7), t) * 0.35 for t in (0.62, 0.78, 0.98)])
    return room(r, mix(slam, ring, back, at(creak(r, 0.5, 85, 45), 0.2) * 0.4), "hangar", 0.12)


@one("fall", "land")
def fall(r):
    # The palm creaks over, sand is pushed out until the island sits at 1.0 s, and one long breath goes out until 1.7.
    breath = sweep_filter(pink(r, 1.0), glide(1.0, 700, 260), 0.9) * line(1.0, (0, 0), (0.2, 1), (1.0, 0)) * 1.6
    sand = mix(thud(0.5, 112, 38, 0.15) * 1.2, bp(pink(r, 0.5), 180, 1500) * decay(0.5, 0.14, 0.004))
    slide = bp(pink(r, 0.8), 220, 1300) * line(0.8, (0, 0), (0.6, 1), (0.8, 0.3)) * 0.5
    return room(r, mix(creak(r, 0.7, 95, 50) * 0.6, whale(r, 1.0, [165, 131, 98], [(0, 0), (0.2, 0.8), (1.0, 0)]) * 0.45, at(slide, 0.25), at(sand, 0.95), at(splash(r, 0.4, 0.8), 0.98) * 0.35, at(breath, 0.85) * 0.7), "deck")
