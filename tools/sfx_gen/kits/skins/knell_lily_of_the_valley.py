"""Lily Of The Valley (Knell): tiny glass bells, one soft deep flower bell,
and rain on leaves."""
from kits.skins._bells import *
from build import sound

ID = "skins/knell_lily_of_the_valley_"
## The row of white bells on her stem, low to high.
ROW = [1046.5, 1174.7, 1318.5, 1568.0, 1760.0, 2093.0]
DEEP = 261.6


@sound(ID + "attack", "attack", 2)
def attack(r):
    # The stem dips and its last bell lets a drop go.
    return cut(room(r, mix(whoosh(r, 0.18, 300, 1300, 0.5, 1.0) * 0.5, leaf(r, 0.16, 0.6), at(glass_bell(r, float(r.choice([1568.0, 1760.0, 2093.0])), 0.35, 0.1), 0.03) * 1.1, at(thud(0.14, 190, 90, 0.035), 0.03) * 0.6), "tight"), 0.42, 0.12)


@sound(ID + "hit", "hit")
def hit(r):
    return cut(room(r, mix(thud(0.18, 190, 82, 0.05), rain(r, 0.12, 120, [(0, 1), (0.12, 0)]), glass_bell(r, 1318.5, 0.25, 0.07) * 0.5), "tight"), 0.3, 0.08)


@sound(ID + "q")
def toll(r):
    # The great blossom swings over and rings at 0.1 s; its small bells answer as the ring runs out.
    return cut(room(r, mix(leaf(r, 0.2, 0.7), at(deep_flower(r, DEEP, 1.1, 0.6), 0.1) * 1.2, at(tinkle(r, ROW[1:5], 0.075, 0.4), 0.2) * 0.45, at(rain(r, 0.7, 40, [(0, 0), (0.1, 1), (0.7, 0)]), 0.15) * 0.5), "hangar", 0.18), 1.2, 0.35)


@sound(ID + "echo", "soft")
def second_toll(r):
    return cut(room(r, lp(mix(deep_flower(r, DEEP, 0.8, 0.4), glass_bell(r, ROW[2], 0.5) * 0.35, rain(r, 0.5, 26) * 0.4), 2600, 2), "cave", 0.4), 0.85, 0.3)


@sound(ID + "w")
def set_down(r):
    # A shoot comes up through wet leaves and opens one lit bell.
    return cut(room(r, mix(leaf(r, 0.34, 1.0), at(rain(r, 0.4, 46), 0.04) * 0.6, thud(0.16, 200, 92, 0.04) * 0.6, at(tinkle(r, [ROW[2], ROW[5]], 0.09, 0.5), 0.24) * 0.9), "tight"), 0.8, 0.25)


@sound(ID + "snuffed", "soft")
def snuffed(r):
    # Trodden on: the stem snaps and the bell chips.
    return cut(room(r, mix(strike(r, "wood", 420, 0.1, 0.8, 0.5) * 0.7, strike(r, "glass", 1500, 0.16, 0.95, 0.04, 0.02) * 0.8, leaf(r, 0.25, 0.9)), "tight"), 0.36, 0.12)


@sound(ID + "burnt_out", "soft")
def closed(r):
    # Its time is up: the bell shuts and one drop falls off it.
    return cut(room(r, mix(leaf(r, 0.28, 0.8), at(glass_bell(r, ROW[0], 0.3, 0.08), 0.06) * 0.5, at(bloop(r, 900, 0.07), 0.24) * 0.7), "tight"), 0.45, 0.12)


@sound(ID + "e")
def carry(r):
    # Leaves close round the ally, and the row of bells rings upward.
    return cut(room(r, mix(leaf(r, 0.4, 1.0), at(tinkle(r, ROW, 0.06, 0.45, 0.05), 0.08) * 0.8, at(deep_flower(r, DEEP * 1.5, 0.6, 0.2), 0.06) * 0.5, rain(r, 0.5, 30) * 0.35), "deck", 0.16), 0.9, 0.25)


@sound(ID + "r", "ult")
def call_back(r):
    # A shower comes over, the stem bends down, and the blossom begins to swing.
    low = swell(r, 1.05, [DEEP / 2, DEEP * 0.75, DEEP], [(0, 0), (0.4, 1), (1.05, 0)], 900)
    return cut(room(r, mix(whoosh(r, 0.5, 110, 520, 0.6, 1.0, 0.8), groan(r, 0.4, glide(0.4, 90, 130), 0.3, None, (330, 700, 1400)) * 0.35, rain(r, 1.05, [(0, 20), (0.5, 110), (1.05, 20)], [(0, 0.2), (0.45, 1), (1.05, 0)]) * 1.0, low * 0.9, at(leaf(r, 0.4), 0.1)), "hangar", 0.16), 1.2, 0.35)


def stroke(n, lufs):
    f = DEEP * (1.0, 0.944, 0.891, 0.841, 0.75)[n - 1]

    def make(r):
        k = (n - 1) / 4.0
        if n < 5:
            # One more of the small bells answers each time.
            return cut(room(r, mix(deep_flower(r, f, 0.7 + 0.15 * k, 0.4 + 0.4 * k), at(tinkle(r, ROW[n - 1:n + 1 + n // 2], 0.05, 0.4), 0.07) * (0.3 + 0.25 * k), rain(r, 0.35, 40) * 0.25), "hangar", 0.18), 0.68 + 0.05 * n, 0.25)
        # They stand up: the whole stem rings together, and the rain stops.
        chord = swell(r, 1.4, [f, f * 1.5, f * 2, f * 2.5], [(0, 0), (0.25, 1), (0.8, 0.6), (1.4, 0)], 1700)
        return cut(room(r, mix(deep_flower(r, f, 1.6, 1.1) * 1.2, burst(r, 0.7, 95, 44, 0.18) * 0.5, at(tinkle(r, ROW, 0.035, 0.7, 0.03), 0.05) * 0.8, at(tinkle(r, [2 * x for x in ROW[:4]], 0.06, 0.4), 0.42) * 0.3, at(chord, 0.05) * 0.8, rain(r, 0.8, 60, [(0, 1), (0.8, 0)]) * 0.3), "hangar", 0.24), 1.75, 0.55)
    sound(ID + "stroke%d" % n, lufs)(make)


for _n, _lufs in enumerate((-17.0, -15.5, -14.0, -12.5, -9.5), 1):
    stroke(_n, _lufs)


@sound(ID + "touch", "soft")
def touch(r):
    return cut(room(r, mix(tinkle(r, [ROW[3], 2 * ROW[2]], 0.05, 0.5), leaf(r, 0.2, 0.4)), "deck", 0.18), 0.6, 0.25)


@sound(ID + "fall", "land")
def fall(r):
    # The leaves fold round her from 0.2 s, the great blossom rings once on the floor (1.15 s), and one small bell is left.
    folds = mix(*[at(leaf(r, 0.36, 0.9 - 0.08 * i), 0.18 + 0.27 * i) for i in range(4)])
    knees = mix(thud(0.3, 125, 52, 0.08), cloth(r, 0.3, 0.9) * 0.6)
    blossom = mix(deep_flower(r, DEEP * 0.75, 0.75, 0.6), thud(0.36, 130, 52, 0.09))
    return cut(room(r, mix(folds, at(knees, 0.95) * 0.5, at(blossom, 1.15) * 1.2, at(glass_bell(r, ROW[1], 0.35), 1.55) * 0.45, rain(r, 1.5, 18) * 0.4), "deck", 0.16), 1.95, 0.35)
