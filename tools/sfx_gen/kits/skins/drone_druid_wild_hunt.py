"""Wild Hunt (the Drone Druid's Flagship skin): a hunting horn, paws on leaves
and a distant howl. The pack grows with the form. The slots and their timing
are his own (kits/drone_druid.py): 1 is the Bramble's wolves, 2 the Hornet's
and 3 the Carapace's."""
from kits.skins._crowds import *

ID = "drone_druid_wild_hunt"
## G and D, the horn's two notes, and each pack's own howl.
G, D = 196.0, 293.7
VOICE = [0, 430, 520, 340]


@voiced(ID, "attack", "attack", (1, 2, 3), 2, 0.36)
def attack(r, k):
    return room(r, mix(whoosh(r, 0.18, 260, 1500, 0.5) * 0.7, strike(r, "wood", 420 * r.uniform(0.94, 1.08), 0.14, 0.8, 0.8) * 0.7, at(paws(r, 0.3, k, 0.24), 0.02), at(bite(r, 0.8) * 0.5, 0.05)), "tight")


@voiced(ID, "q", "cast", (1, 2, 3), 1, 0.85)
def brood_shift(r, k):
    # Two notes on the horn, and one pack takes the other's place.
    return room(r, mix(hunt_horn(r, [(0, G), (0.16, D)], 0.6), at(paws(r, 0.6, k + 1), 0.05) * 0.9, rustle(r, 0.5) * 0.7), "deck")


def _wake(brood):
    @voiced(ID, "w%d" % brood, "cast", (1,), 1, 0.7)
    def wake(r, k):
        # The pack closes up round his own.
        own = {1: rustle(r, 0.5) * 1.1, 2: growl(r, 0.4, 105) * 1.1, 3: strike(r, "stone", 240, 0.3, 0.8, 2.0) * 0.9}[brood]
        return room(r, mix(own, paws(r, 0.5, 2, 0.26), howl(r, 0.55, VOICE[brood]) * 0.6), "deck")
    return wake


def _loose(brood):
    @voiced(ID, "e%d" % brood, "cast", (1,), 1, 0.8)
    def loose(r, k):
        # One short blast. They are there at 0.45 s.
        return room(r, mix(hunt_horn(r, [(0, {1: D, 2: D * 1.335, 3: G}[brood])], 0.26, 2300), at(paws(r, 0.45, 3, 0.22), 0.04) * 1.1, at(bite(r, {1: 1.0, 2: 0.85, 3: 1.25}[brood]) * 1.1, 0.45), at(growl(r, 0.3, {1: 85, 2: 100, 3: 68}[brood]) * 0.6, 0.2)), "deck")
    return loose


def _raise(brood):
    @voiced(ID, "r%d" % brood, "ult", (1, 3), 1, 0.93)
    def raised(r, k):
        # The full call, and a wolf comes up out of the leaves to answer it.
        call = hunt_horn(r, [(0, G), (0.14, D), (0.30, {1: G * 2, 2: G * 2.25, 3: D * 1.335}[brood])], 0.7, 2400)
        return room(r, mix(call, rustle(r, 0.6) * 0.9, at(mix(burst(r, 0.6, 130, 42, 0.16), paws(r, 0.5, k) * 0.7), 0.16), at(howl(r, 0.7, VOICE[brood]) * (0.6 + 0.12 * k), 0.28), at(howl(r, 0.6, VOICE[brood] * 1.26) * 0.25 * (k - 1), 0.36)), "hangar", 0.18)
    return raised


for n in (1, 2, 3):
    _wake(n)
    _loose(n)
    _raise(n)


@voiced(ID, "passive", -17.0, (1,), 1, 0.45)
def tending(r, k):
    return room(r, mix(howl(r, 0.4, 480) * 0.6, rustle(r, 0.3) * 0.5), "deck")


@voiced(ID, "fall", "land", (1,), 1, 1.9)
def fall(r, k):
    # He kneels at 0.55 s, the mask knocks on the deck at 0.99 s and he bows over it by 1.06 s; two wolves run in (0.54 to 1.3 s), sit, and one howls.
    return room(r, mix(rustle(r, 0.6) * 0.6, at(thud(0.25, 145, 56, 0.07) * 0.9, 0.52), at(paws(r, 0.75, 2) * 0.45, 0.54), at(strike(r, "wood", 520, 0.2, 0.8, 1.2) * 0.75, 0.98),
        at(mix(thud(0.35, 130, 46, 0.09) * 1.2, rustle(r, 0.35) * 0.9), 1.03), at(howl(r, 0.85, 390) * 0.7, 1.24)), "cave", 0.2)