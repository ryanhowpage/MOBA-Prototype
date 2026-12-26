"""Sun Lion, Perihelion's Deep Space skin: a roar with brass under it, claws
and great paws."""
from build import sound
from studio import *
from kits.skins._festival import *

NAME = "skins/perihelion_sun_lion_"
C = 130.8
## Her horns: an open chord, and the bright one over it.
OPEN = [C, C * 1.4983, C * 2]
NOON = [C * 1.3348, C * 2, C * 2.5198]


def paw(r, big=1.0):
    """A great soft foot with claws at the end of it."""
    return mix(thud(0.24 * big, 190 / big, 78 / big, 0.055 * big), bp(white(r, 0.05), 300, 2400) * decay(0.05, 0.012, 0.001) * 0.7, scatter(r, 0.05, 90, lambda q: strike(q, "stone", q.uniform(1500, 2600), 0.03, 0.9, 0.7)) * 0.3)


def claws(r, d=0.16):
    return mix(*[at(bp(white(r, d), 1500 + 350 * i, 6800) * decay(d, 0.028, 0.003), 0.013 * i) * 0.6 for i in range(4)], strike(r, "steel", 2100, d, 0.95, 0.06) * 0.3)


def growl(r, d, f=74):
    return roar(r, d, f, 1.15) * (0.65 + 0.35 * np.sin(2 * math.pi * 24 * tt(d)))


def gold(r, d=0.6, f=1500):
    """Gold struck once: the rings she wears."""
    return mix(strike(r, "bell", f * 0.5, d, 0.7, 0.13), strike(r, "steel", f, d, 0.8, 0.16) * 0.5)


@sound(NAME + "attack", "attack", 3)
def attack(r):
    return room(r, mix(whoosh(r, 0.12, 600, 2600, 0.6, 1.5, 0.4) * 0.6, at(mix(paw(r) * 0.7, claws(r) * 1.4, growl(r, 0.18, 130) * 0.4), 0.05)), "tight", 0.18)


@sound(NAME + "q")
def q(r):
    # She springs: a snarl that opens on the way.
    return room(r, mix(paw(r, 1.1) * 0.8, roar(r, 0.55, 105) * 1.0, whoosh(r, 0.5, 380, 2400, 0.4, 1.1, 0.6) * 1.0, brass(r, 0.5, OPEN, 1300) * 0.35), "deck")


@sound(NAME + "q_impact", "hit", 2)
def q_impact(r):
    return room(r, mix(paw(r, 1.4) * 1.1, claws(r, 0.2) * 1.1, growl(r, 0.24, 110) * 0.5, gold(r, 0.3) * 0.2), "tight")


@sound(NAME + "w")
def w(r):
    # The roar everyone knows, and the mane comes up with it.
    d = 1.15
    return room(r, mix(roar(r, d, 92) * 1.1, brass(r, d, OPEN, 1500, [(0, 0), (0.08, 1), (0.6, 0.7), (d, 0)]) * 0.5, thud(0.4, 140, 58, 0.1) * 0.7, at(gold(r, 0.7), 0.06) * 0.35, fire(r, 0.8, 0.5) * 0.25), "deck")


@sound(NAME + "e")
def e(r):
    return room(r, mix(paw(r, 1.2), claws(r, 0.22) * 0.7, whoosh(r, 0.55, 420, 2600, 0.25, 1.2, 0.5) * 1.2, growl(r, 0.35, 96) * 0.6, at(gold(r, 0.45, 1700), 0.05) * 0.3), "deck")


@sound(NAME + "r", "ult")
def ultimate(r):
    # Horns, the roar over them, and the ring of gold shuts at 0.43 s. A second roar answers from the far side.
    d = 2.0
    horns = mix(brass(r, 0.55, OPEN, 1500), at(brass(r, 1.35, NOON, 1900, [(0, 0), (0.05, 1), (0.8, 0.7), (1.35, 0)]), 0.43))
    return room(r, mix(big_drum(r, 72, 0.6) * 0.9, horns * 0.6, roar(r, 1.1, 88) * 1.0, at(roar(r, 0.8, 104, 0.9), 0.95) * 0.5, at(mix(gold(r, 1.0, 1300), paw(r, 1.3) * 0.8, big_drum(r, 80, 0.5) * 0.7), 0.43) * 0.8, at(big_drum(r, 72, 0.5), 0.86) * 0.5), "hangar", 0.2)


@sound(NAME + "fall", "land")
def fall(r):
    # One roar with nothing behind it; her knees at 0.75 s, down flat at 1.1 s, and the mane burns out.
    d = 0.85
    sigh = roar(r, d, 78, 1.1, [(0, 0), (0.08, 0.9), (0.35, 0.5), (d, 0)])
    return room(r, mix(sigh, at(paw(r, 1.2), 0.75) * 0.8, at(mix(thud(0.4, 120, 54, 0.1), cloth(r, 0.35, 0.9), gold(r, 0.6, 1200) * 0.3), 1.1), at(brass(r, 1.3, [C, C * 1.1892, C * 1.4983], 900, [(0, 0), (0.3, 0.7), (1.3, 0)]), 0.35) * 0.45, at(gas(r, 0.6, 1200, 0.7, [(0, 0), (0.25, 0.6), (0.6, 0)]), 1.1) * 0.25), "cave", 0.16)
