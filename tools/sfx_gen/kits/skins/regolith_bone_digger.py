"""Bone Digger (Regolith): bones rattling, a drill in old clay, and a roar from very long ago."""
from build import sound
from kits.skins._dig import *
from studio import *

NAME = "skins/regolith_bone_digger_"


def slab(r, size=1.0, d=0.5):
    """Tons of plates and bones coming down."""
    return mix(thump(0.45, 112 / size, 38, 0.12, 1.9) * 1.1, bone(r, 260 / size, d, 3.0) * 0.8, strike(r, "stone", 135 / size, d, 0.8, 1.3) * 0.7, smack(r, 0.06, 400, 4000, 0.013) * 0.7)


def tag(r, f=1250.0):
    """A paper label tied on with string and tapped once."""
    return mix(strike(r, "wood", f, 0.08, 0.6, 1.2), hp(cloth(r, 0.08, 0.2), 1200) * 0.5)


@sound(NAME + "attack", "attack", 3)
def attack(r):
    return cut(room(r, mix(drill(r, 0.28, glide(0.28, 24, 11), 0.9) * 0.8, at(slab(r, 0.75, 0.25), 0.02) * 0.9, at(rattle(r, 0.16, 60, 1000), 0.03) * 0.6), "deck"), 0.45, 0.11)


@sound(NAME + "q")
def charge(r):
    # Down he goes: a skeleton digging at a gallop, every plate on him rattling.
    d = 0.75
    feet = mix(*[at(slab(r, 0.7, 0.2), 0.02 + 0.13 * i) * 0.7 for i in range(4)])
    return room(r, mix(feet, rattle(r, d, 42, 850, [(0, 0.4), (0.15, 1), (d, 0.3)]), roar(r, 0.6, 78, None, 0.15) * 0.9, whoosh(r, 0.6, 110, 560, 0.45) * 0.8, dust(r, d) * 0.5), "deck")


@sound(NAME + "surface", "land")
def surface(r):
    return cut(room(r, mix(burst(r, 0.6, 100, 38, 0.16) * 0.8, slab(r, 0.95, 0.35), bone(r, 420, 0.25, 2.2) * 0.8, at(rattle(r, 0.25, 70, 1000), 0.02) * 0.6), "deck"), 0.5, 0.12)


@sound(NAME + "w")
def survey(r):
    # The site is tapped out with a peg and labels, and the drill leaves a charge under them.
    d = 0.42
    return room(r, mix(slab(r, 0.7, 0.2) * 0.4, *[at(tag(r, 1100 + 90 * i), 0.03 + 0.07 * i) * 0.8 for i in range(4)], drill(r, d, glide(d, 10, 28), 1.0, [(0, 0.3), (0.12, 0.9), (0.36, 1), (d, 0)]) * 0.9), "deck")


@sound(NAME + "blast", "land")
def rib_cage(r):
    # A rib cage opens out of the ground: a boom, then rib after rib.
    ribs = mix(*[at(bone(r, 420 * 1.07 ** i, 0.2, 2.4), 0.03 + 0.03 * i) * (0.9 - 0.05 * i) for i in range(10)])
    return cut(room(r, mix(burst(r, 0.95, 90, 32, 0.28) * 1.1, slab(r, 1.2, 0.6), ribs * 0.8, at(rubble(r, 0.6, 420), 0.05) * 0.6, dust(r, 0.8) * 0.5), "hangar", 0.17), 1.35, 0.3)


@sound(NAME + "e")
def armor(r):
    # Ribs close into a wall, two by two.
    pairs = mix(*[at(mix(bone(r, 520 * 0.93 ** i, 0.2, 2.0), at(bone(r, 560 * 0.93 ** i, 0.18, 2.0), 0.018) * 0.8, thud(0.12, 150, 70, 0.035) * 0.6), 0.04 + 0.085 * i) * (0.65 + 0.07 * i) for i in range(6)])
    return room(r, mix(dust(r, 0.5) * 0.5, pairs, at(slab(r, 1.0, 0.35), 0.53) * 0.7, at(roar(r, 0.4, 60, None, 0.6), 0.1) * 0.4), "deck")


@sound(NAME + "r", "ult")
def core_drill(r):
    # The drill goes in and the old roar rolls down the tunnel after it.
    d = 1.3
    turn = line(d, (0, 12), (0.25, 32), (0.85, 36), (d, 9))
    old = roar(r, 1.35, 60, [(0, 0), (0.15, 1), (0.7, 0.9), (1.35, 0)])
    return cut(room(r, mix(slab(r, 1.1, 0.4) * 0.7, drill(r, d, turn, 1.1, [(0, 0.3), (0.15, 0.9), (0.9, 0.9), (d, 0)]) * 0.7, at(old, 0.1) * 1.5,
                           at(rattle(r, 1.0, [(0, 70), (1.0, 12)], 800), 0.3) * 0.9, at(dust(r, 0.9), 0.3) * 0.5), "hangar", 0.18), 1.9, 0.3)


@sound(NAME + "breakout", "ult_land")
def breakout(r):
    return cut(room(r, mix(burst(r, 1.0, 92, 30, 0.3) * 1.2, slab(r, 1.15, 0.4), drill(r, 0.25, 30, 1.0) * 0.6, rattle(r, 0.7, [(0, 90), (0.7, 14)], 800) * 0.8), "hangar", 0.17), 1.2, 0.25)


@sound(NAME + "fall", "land")
def pile(r):
    # A creak, and the lot comes down at 0.82 s; the skull lands on top at 1.02 s, and the label beside it at 1.41 s.
    heap = mix(slab(r, 1.2, 0.6), rattle(r, 0.6, [(0, 120), (0.6, 10)], 760) * 1.1, dust(r, 0.7) * 0.6)
    skull = mix(bone(r, 300, 0.25, 2.8), thud(0.2, 135, 56, 0.06), at(clack(r, 1.1, 0.2), 0.09) * 0.5)
    return cut(room(r, mix(creak(r, 0.65, 56, 120, [(0, 0.2), (0.6, 1), (0.65, 0)]), rattle(r, 0.6, 16, 1000) * 0.5, at(heap, 0.82) * 1.3, at(skull, 1.02) * 1.1, at(tag(r), 1.41) * 0.9), "deck"), 1.95, 0.2)
