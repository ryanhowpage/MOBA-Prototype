"""Sand King, Epoch's Deep Space skin: a slow stone tick, sand pouring, and a
low bronze gong for every hour that ends."""
from build import sound
from kits.skins._desert import *
from studio import *

NAME = "skins/epoch_sand_king_"


def turn_over(r, d=0.4):
    """An hourglass swung over on its frame."""
    return mix(groan(r, d, glide(d, 70, 130), 0.5, [(0, 0.3), (d * 0.7, 1), (d, 0)], (310, 700, 1500)) * 0.6, whoosh(r, d, 220, 900, 0.5, 1.1, 0.6) * 0.7, at(strike(r, "wood", 260, 0.15, 0.8, 1.5), d * 0.85) * 0.7)


def glass_breaks(r, d=0.7):
    return mix(smack(r, 0.05, 900, 8000, 0.009) * 0.7, shards(r, d, [(0, 60), (d, 5)], 2300, [(0, 1), (d, 0.1)], 0.35, "glass") * 0.8, pour(r, d, [(0, 1), (d, 0)], 2500, 1.4))


@sound(NAME + "attack", "attack", 3)
def attack(r):
    k = r.uniform(0.92, 1.08)
    return room(r, mix(tock(r, 480 * k, 1.2), at(whoosh(r, 0.18, 700, 2800, 0.25, 2.0, 0.2), 0.012) * 0.7, at(pour(r, 0.2, [(0, 1), (0.2, 0)], 4200), 0.01) * 0.5, thud(0.14, 190, 85, 0.035) * 0.8), "tight")


@sound(NAME + "q")
def q(r):
    # The gold hand is drawn off the dial and darts away, shedding sand.
    beat = 0.6 + 0.4 * np.sign(np.sin(2 * math.pi * 12 * tt(0.5)))
    return short(room(r, mix(tock(r, 520), strike(r, "steel", 980, 0.4, 0.8, 0.3) * 0.45, at(mix(whoosh(r, 0.5, 500, 3000, 0.18, 2.2, 0.3) * beat * 1.2, thud(0.16, 190, 85, 0.04)), 0.12), at(pour(r, 0.55, [(0, 0.9), (0.55, 0)], 3600), 0.12) * 0.7, at(tock(r, 520, 0.6, True), 0.34)), "deck"), 0.7)


@sound(NAME + "q_impact", "hit", 2)
def q_impact(r):
    return room(r, mix(tock(r, 400, 1.2, True), strike(r, "steel", 830, 0.3, 0.9, 0.22) * 0.5, thud(0.2, 170, 68, 0.05), pour(r, 0.32, [(0, 1), (0.32, 0)], 3000, 1.4) * 0.8), "tight")


@sound(NAME + "w")
def w(r):
    # It turns over in 0.2 s, and the sand runs out until 0.6 s.
    return short(room(r, mix(turn_over(r, 0.24) * 1.1, at(pour(r, 0.42, [(0, 0.6), (0.38, 1), (0.42, 0)], line(0.42, (0, 2200), (0.42, 4200))), 0.2) * 1.0, *[at(tock(r, 420 + 25 * i, 0.7, i % 2 == 1), 0.2 + 0.13 * i) for i in range(4)]), "deck"), 0.85)


@sound(NAME + "w_land", -13.0)
def w_land(r):
    return short(room(r, mix(burst(r, 0.6, 125, 46, 0.14), glass_breaks(r, 0.75) * 0.9, gong(r, 262, 1.0, 0.4) * 0.45), "deck"), 0.8)


@sound(NAME + "e")
def e(r):
    # Tock. A body of sand falls down here, and the next tock is over there.
    return short(room(r, mix(tock(r, 470, 1.2), at(suck(r, 0.11, 400, 3600, 1.2) * 1.2, 0.01), at(pour(r, 0.7, [(0, 1), (0.25, 0.7), (0.7, 0)], glide(0.7, 3600, 1300), 1.3), 0.05) * 1.0, at(mix(tock(r, 470, 1.4, True), thud(0.24, 150, 58, 0.06), whoosh(r, 0.2, 400, 2200, 0.1, 1.4, 0.3)), 0.15)), "deck"), 0.72)


@sound(NAME + "r", "ult")
def ultimate(r):
    # One second: stone beats closing in under a rising pour. Then the gong, three times.
    d = 1.0
    beats = mix(*[at(mix(tock(r, 330 + 14 * i, 0.6 + 0.05 * i, i % 2 == 1), thud(0.18, 110, 50, 0.05) * 0.5), t) for i, t in enumerate([0, 0.2, 0.37, 0.51, 0.63, 0.73, 0.81, 0.875, 0.93])])
    rush = pour(r, d, [(0, 0.1), (0.95, 1), (d, 0)], line(d, (0, 1500), (d, 4600)), 1.2)
    bells = mix(*[at(gong(r, (73.4, 98, 98)[i], 1.7, 0.6), 1.0 + 0.36 * i) * (1.0 - 0.3 * i) for i in range(3)])
    return short(room(r, mix(beats, rush * 0.9, turn_over(r, 0.6) * 0.6, bells * 1.1, at(burst(r, 1.0, 95, 34, 0.28), 1.0) * 0.8, at(pour(r, 1.1, [(0, 1), (1.1, 0)], 2200), 1.02) * 0.6), "cave", 0.2), 2.0)


@sound(NAME + "r_strike", "land")
def r_strike(r):
    return short(room(r, mix(gong(r, 87.3, 1.7, 0.65, 0.8) * 1.0, burst(r, 0.9, 108, 36, 0.22), glass_breaks(r, 0.8) * 0.7, tock(r, 330, 0.9, True)), "cave", 0.2), 1.12)


def hour_ends(name, n):
    @sound(name, "hit")
    def hour(r):  # a tock for each chime, then the glass goes on the last
        last = 0.085 * (n - 1)
        return short(room(r, mix(*[at(mix(tock(r, 520 - 45 * i, 1.0), gong(r, 392 - 48 * i, 0.5, 0.18) * 0.35), 0.085 * i) for i in range(n)],
                           at(mix(glass_breaks(r, 0.38 + 0.07 * n) * 0.8, gong(r, 196 - 18 * n, 0.7 + 0.12 * n, 0.4) * (0.35 + 0.12 * n), thud(0.28, 140, 52, 0.07)), last)), "deck"), 0.42 + 0.12 * n)


for _n in range(1, 5):
    hour_ends(NAME + "passive_strike_%d" % _n, _n)


@sound(NAME + "passive_clock", -20.0)
def clock_set(r):
    return short(room(r, mix(tock(r, 560), at(pour(r, 0.25, [(0, 0.8), (0.25, 0)], 4400), 0.03) * 0.5), "tight"), 0.22)


@sound(NAME + "tick", -25.0)
def tick(r):
    return room(r, mix(tock(r, 500), at(tock(r, 500, 0.8, True), 0.25)), "tight")


@sound(NAME + "tick_fast", -23.5)
def tick_fast(r):
    return room(r, mix(*[at(tock(r, 500, 0.8 + 0.05 * i, i % 2 == 1), 0.125 * i) for i in range(5)]), "tight")


@sound(NAME + "fall", "land")
def fall(r):
    # The robe empties from the start, lies flat at 0.95 s, and the mask lands on the heap at 1.15 s and again at 1.41 s.
    d = 1.5
    mask = mix(strike(r, "stone", 240, 0.3, 0.9, 3.0), strike(r, "plate", 392, 0.6, 0.7, 0.5) * 0.7, thud(0.3, 125, 52, 0.08))
    return short(room(r, mix(pour(r, d, [(0, 0.3), (0.5, 1), (1.1, 0.8), (d, 0)], glide(d, 3400, 1500), 1.3), at(mix(thud(0.3, 118, 48, 0.08), cloth(r, 0.4, 0.8) * 1.2), 0.9) * 0.8, *[at(tock(r, 460 - 40 * i, 0.4 - 0.06 * i, i % 2 == 1), t) for i, t in enumerate((0.0, 0.3, 0.72))], at(mask, 1.15) * 1.1, at(mask, 1.41) * 0.4,
                       at(gong(r, 98, 1.0, 0.4) * 0.35, 1.17)), "deck", 0.2), 1.7)
