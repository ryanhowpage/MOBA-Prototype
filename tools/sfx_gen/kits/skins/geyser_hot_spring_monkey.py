"""Hot Spring Monkey (Geyser): splashes, a happy hoot, and the wooden knock of a bath house."""
from build import sound
from kits._creatures import throat
from kits.geyser import jet
from kits.skins._sea import bubbles, splash, wash, pour, bloop
from studio import *

NAME = "skins/geyser_hot_spring_monkey_"
KNOCK = 520.0


def knock(r, f=KNOCK, d=0.3):
    """A bamboo spout tipping over onto its stone: tok."""
    tube = ease_out(tone(np.full(n_of(d), f)) * decay(d, 0.05, 0.001), 0.3)
    return mix(strike(r, "wood", f * 1.01, d, 0.6, 3.0, 0.01), tube * 0.8, smack(r, 0.02, 900, 5000, 0.003) * 0.3)


def cedar(r, size=1.0, d=0.25):
    """Planks jumping out of a floor."""
    return mix(*[at(mix(strike(r, "wood", 330 / size * r.uniform(0.8, 1.5), d, 0.8, 1.8), smack(r, 0.03, 500, 4500, 0.006) * 0.5), 0.022 * i) * (1 - 0.18 * i) for i in range(4)], thud(0.2, 145 / size, 58, 0.055) * 0.8)


def hoot(r, f=430.0, d=0.2, up=1.5, happy=1.0):
    """A small warm monkey: "oo"."""
    g = line(d, (0, f), (d * 0.45, f * up), (d, f * (1.05 + 0.2 * happy)))
    amp = [(0, 0), (d * 0.25, 1), (d * 0.65, 0.8), (d, 0)]
    return mix(throat(r, d, g, [(430, 620, 1.0), (850, 1050, 0.4)], 0.10, 0.18, amp), tone(g) * line(d, *amp) * 0.35)


def blow(r, size=1.0, d=0.8):
    """The bath goes up through the floor."""
    return mix(cedar(r, size), thump(0.4 * size ** 0.5, 128 / size ** 0.5, 40, 0.11 * size, 1.9), jet(r, d, size) * 0.95, at(splash(r, d * 0.8, size), 0.03) * 0.6)


@sound(NAME + "attack", "attack", 3)
def attack(r):
    # A ladle of water, and the ladle.
    return cut(room(r, mix(whoosh(r, 0.1, 350, 1500, 0.8) * 0.5, at(splash(r, 0.3, 0.7), 0.03), at(knock(r, KNOCK * r.uniform(1.1, 1.3), 0.15), 0.03) * 0.7), "tight"), 0.32, 0.08)


@sound(NAME + "q")
def crackline(r):
    # The tub stamps at 0.1 s, planks start up one after another down the line, it simmers, and at 1 s it all goes up.
    run = mix(*[at(strike(r, "wood", 760 * 0.95 ** i, 0.12, 0.75, 1.6), 0.13 + 0.04 * i) * (0.9 - 0.06 * i) for i in range(9)])
    simmer = bubbles(r, 0.76, [(0, 12), (0.76, 60)], 520, [(0, 0.2), (0.7, 1), (0.76, 0.5)])[:n_of(0.76)]
    return cut(room(r, mix(at(cedar(r, 1.2), 0.09), run * 0.8, at(simmer, 0.22) * 0.9, at(gas(r, 0.75, 2800, 1.0, [(0, 0), (0.7, 1), (0.75, 0.4)]), 0.22) * 0.25, at(blow(r, 1.2, 0.8) * 1.3, 0.99), at(hoot(r, 460, 0.18), 1.2) * 0.35), "deck"), 1.95, 0.25)


@sound(NAME + "w")
def steam(r):
    # Water over hot stones, and a very contented noise.
    d = 1.15
    hiss = gas(r, d, line(d, (0, 4200), (0.15, 2600), (d, 1400)), 0.6, [(0, 0), (0.05, 1), (0.5, 0.5), (d, 0)], 0.25)
    return room(r, mix(pour(r, 0.35, None, 600) * 0.6, knock(r) * 0.8, at(hiss, 0.05) * 1.2, at(bubbles(r, 0.8, 26, 480), 0.1) * 0.5, at(hoot(r, 330, 0.5, 1.12, -0.6), 0.32) * 0.6), "deck")


@sound(NAME + "e")
def cannonball(r):
    # Whoop: a column under the tub, three quarters of a second in the air, and a cannonball.
    ride = jet(r, 0.72, 1.0, [(0, 0), (0.05, 1), (0.45, 0.6), (0.72, 0.1)])
    whoop = hoot(r, 420, 0.42, 1.9, 1.0)
    land = mix(splash(r, 0.7, 1.7) * 1.2, cedar(r, 1.4), thump(0.4, 122, 42, 0.12))
    return cut(room(r, mix(cedar(r, 0.9, 0.15) * 0.6, at(ride, 0.03), at(whoop, 0.12) * 0.7, at(whoosh(r, 0.28, 800, 240, 0.8), 0.48) * 0.5, at(land, 0.765) * 1.2, at(knock(r, KNOCK, 0.2), 1.12) * 0.35), "deck"), 1.35, 0.3)


@sound(NAME + "r", "ult")
def bath_house(r):
    # It knocks once; the rings go up at 0.5 s, 1 s and 1.5 s, each bigger, with the monkey enjoying every one.
    boil = bubbles(r, 1.45, [(0, 14), (1.45, 60)], 430, [(0, 0.2), (0.48, 0.8), (0.55, 0.3), (0.98, 0.9), (1.05, 0.4), (1.45, 1)])[:n_of(1.45)]
    rings = mix(*[at(blow(r, s, 0.65 + 0.2 * i) * a, t) for i, (t, s, a) in enumerate(((0.495, 0.9, 0.55), (0.995, 1.25, 0.8), (1.495, 1.75, 1.5)))])
    hoots = mix(*[at(hoot(r, f, 0.17), t) for t, f in ((0.66, 400), (1.16, 450), (1.74, 505), (1.93, 540))])
    return cut(room(r, mix(knock(r, KNOCK * 0.8, 0.4), at(cedar(r, 1.5), 0.24) * 0.8, boil * 0.8, rings, hoots * 0.5), "hangar", 0.16), 2.15, 0.3)


@sound(NAME + "passive", "soft", 2)
def eruption(r):
    return cut(room(r, mix(blow(r, 0.85, 0.5), at(knock(r, KNOCK * 1.2, 0.15), 0.2) * 0.4), "deck"), 0.75, 0.15)


@sound(NAME + "passive_crack", "soft", 2)
def crack_opens(r):
    # The warning: a board lifts, and something bubbles under it.
    d = 0.7
    return cut(room(r, mix(knock(r, KNOCK * r.uniform(0.95, 1.05), 0.2) * 0.9, at(groan(r, 0.4, glide(0.4, 60, 110), 0.7, None, (340, 720, 1300)), 0.04) * 0.5, at(bubbles(r, d, [(0, 14), (d, 44)], 520, [(0, 0.3), (d, 1)])[:n_of(d)] * line(d, (0, 1), (d * 0.85, 1), (d, 0)), 0.05) * 0.8), "tight"), 0.75, 0.19)


@sound(NAME + "death")
def cold(r):
    # A hoot that turns into a shiver.
    d = 0.6
    shiver = throat(r, d, np.full(n_of(d), 470.0) * (1 + 0.07 * tone(np.full(n_of(d), 15.0))), [(600, 900, 1.0), (1300, 1800, 0.4)], 0.15, 0.35, [(0, 0), (0.06, 0.9), (0.4, 0.6), (d, 0)]) * (0.45 + 0.55 * tone(np.full(n_of(d), 15.0)))
    return room(r, mix(hoot(r, 620, 0.22, 0.7, -1.2), at(shiver, 0.78) * 0.8), "deck")


@sound(NAME + "fall", "land")
def tips(r):
    # The tub is on its side at 0.6 s and the bath runs out, the monkey sits down in it at 0.75, the fruit rolls;
    # at 1.47 it falls over, frozen stiff.
    over = mix(cedar(r, 1.7, 0.35), thump(0.45, 118, 42, 0.13), splash(r, 0.9, 1.8) * 1.0)
    fruit = mix(*[at(mix(thump(0.08, 210, 110, 0.02, 1.0), strike(r, "wood", 210, 0.06, 0.3, 0.8) * 0.4), 0.68 + 0.08 * i + 0.01 * i * i) * (0.45 - 0.07 * i) for i in range(5)])
    return cut(room(r, mix(at(groan(r, 0.45, glide(0.45, 50, 100), 0.7, None, (300, 650, 1200)), 0.1) * 0.5, at(over, 0.6) * 1.4, at(pour(r, 0.9, [(0, 1), (0.9, 0)], 430), 0.65) * 0.7, fruit, at(splash(r, 0.25, 0.7), 0.75) * 0.4, at(mix(thump(0.2, 150, 62, 0.05), strike(r, "ice", 620, 0.25, 0.8, 0.6), knock(r, KNOCK * 0.8, 0.2) * 0.6), 1.47) * 0.8), "deck", 0.18), 1.8, 0.3)
