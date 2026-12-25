"""Lucky Goldfish (Lumen): bubbles, small splashes and a wooden chime for every heal."""
from build import sound
from kits.skins._sea import *
from studio import *

# The chimes over the fairground pool.
WOOD = [523.3, 587.3, 698.5, 784.0, 880.0, 1046.5]


@sound("skins/lumen_lucky_goldfish_attack", "attack", 3)
def attack(r):
    # Blows one bubble across.
    f = float(r.choice([620, 740, 880]))
    return room(r, mix(bloop(r, f, 0.16, 1.0), at(bloop(r, f * 1.5, 0.09, 0.8), 0.05) * 0.5, gas(r, 0.1, 1800, 0.8, [(0, 1), (0.1, 0)]) * 0.35, thump(0.1, 230, 120, 0.025) * 0.5), "tight")


@sound("skins/lumen_lucky_goldfish_q")
def glint(r):
    # A big bubble is blown at 0.05 s and wobbles away.
    d = 0.5
    wob = tone(glide(d, 330, 620, 0.7) * (1 + 0.05 * np.sin(2 * math.pi * 17 * tt(d)))) * line(d, (0, 0), (0.03, 1), (0.2, 0.55), (d, 0))
    return room(r, mix(gas(r, 0.16, 1500, 0.9, [(0, 0.4), (0.04, 1), (0.16, 0)]) * 0.6, at(mix(wob * 0.9, bloop(r, 300, 0.18, 1.1), thump(0.16, 220, 95, 0.04) * 0.6), 0.03), at(bubbles(r, 0.45, 24, 1100, [(0, 1), (0.45, 0.2)]), 0.08) * 0.8), "deck", 0.2)


@sound("skins/lumen_lucky_goldfish_q_impact", "hit", 2)
def pop(r):
    # The film snaps, and the light inside it rings.
    snap = mix(smack(r, 0.03, 1600, 9000, 0.004) * 1.2, bloop(r, 900, 0.07, 1.6), thump(0.14, 210, 90, 0.04))
    return room(r, mix(snap, at(strike(r, "glass", 1318.5, 0.4, 0.5, 0.3), 0.012) * 0.4, at(splash(r, 0.32, 0.55), 0.01) * 0.7), "tight", 0.14)


@sound("skins/lumen_lucky_goldfish_w")
def mend(r):
    # The fish go round, and the chime sounds twice.
    swish = mix(*[at(whoosh(r, 0.18, 500, 1700, 0.5, 1.2, 0.2), 0.03 + 0.15 * i) * (0.5 - 0.08 * i) for i in range(4)])
    wood = mix(at(chime(r, WOOD[1]), 0.05), at(chime(r, WOOD[4]), 0.26) * 0.9)
    return cut(room(r, mix(wood * 1.1, swish * 0.5, bubbles(r, 0.8, 18, 900, [(0, 0.8), (0.8, 0.1)]) * 0.8), "deck", 0.2), 1.3, 0.35)


@sound("skins/lumen_lucky_goldfish_e")
def bowl(r):
    # Glass comes up round both of them, rings at 0.28 s, and water settles in it.
    rim = ease_out((tone(line(0.9, (0, 660), (0.3, 784), (0.9, 784))) + 0.3 * tone(np.full(n_of(0.9), 784 * 2.32))) * bell(0.9, 0.35, 1.2), 0.4) * 0.35
    ring = mix(strike(r, "glass", 784, 1.0, 0.45, 0.6), strike(r, "glass", 1174.7, 0.8, 0.35, 0.4) * 0.5, thump(0.2, 180, 85, 0.05) * 0.5)
    return cut(room(r, mix(rim, at(ring, 0.26), pour(r, 0.7, [(0, 0.2), (0.25, 1), (0.7, 0)], 620) * 0.6, at(bloop(r, 420, 0.16), 0.55) * 0.5, at(bloop(r, 560, 0.12), 0.72) * 0.35), "cave", 0.16), 1.45, 0.5)


@sound("skins/lumen_lucky_goldfish_r", "ult")
def shallow(r):
    # It dives at 0.1 s; the water runs out over the whole deck, fish leap, and every chime over the pool rings.
    dive = splash(r, 1.1, 1.35)
    spread = wash(r, 1.7, [(0, 0), (0.25, 1), (0.8, 0.55), (1.7, 0)], 300, 2300, 0.3)
    leaps = mix(*[at(splash(r, 0.35, 0.5), 0.55 + 0.17 * i) * (0.5 - 0.05 * i) for i in range(5)])
    wood = mix(*[at(chime(r, f, 0.9), 0.3 + 0.105 * i) * (0.75 + 0.04 * i) for i, f in enumerate(WOOD)])
    end = at(mix(chime(r, WOOD[0], 1.0), chime(r, WOOD[3], 1.0), chime(r, WOOD[5], 1.0)) * 0.6, 1.05)
    return cut(room(r, mix(at(dive, 0.08), at(spread, 0.12) * 0.7, leaps, wood * 1.2, end, bubbles(r, 1.8, [(0, 20), (1.8, 6)], 800) * 0.5), "cave", 0.2), 2.8, 0.7)


@sound("skins/lumen_lucky_goldfish_fall", "land")
def fall(r):
    # It flops on the deck at 0.82 s, twice more, smaller each time, and a last bubble gets away.
    flop = lambda s: mix(smack(r, 0.08, 260, 2600, 0.022), thump(0.3, 170, 62, 0.08) * 1.2, bp(white(r, 0.12), 500, 2800) * decay(0.12, 0.03) * 0.8) * s
    return room(r, mix(bubbles(r, 0.75, [(0, 22), (0.75, 4)], 650, [(0, 1), (0.75, 0.3)]) * 0.7, at(flop(1.0), 0.82), at(flop(0.45), 1.08), at(flop(0.25), 1.24),
                       at(chime(r, WOOD[0], 0.5), 0.86) * 0.35, at(bloop(r, 420, 0.2, 1.3), 1.42) * 0.5), "deck", 0.18)


@sound("skins/lumen_lucky_goldfish_death")
def ends(r):
    # Its voice: a glug that runs out of air, going down, then up into nothing.
    glug = mix(*[at(bloop(r, f, 0.17, 0.5), 0.13 * i) * (1 - 0.09 * i) for i, f in enumerate((520, 470, 420, 370, 330))])
    up = mix(*[at(bloop(r, f, 0.1, 0.9), 0.8 + 0.09 * i) * (0.5 - 0.09 * i) for i, f in enumerate((700, 900, 1150, 1500))])
    return room(r, mix(glug, up, at(chime(r, WOOD[0], 0.6), 0.62) * 0.5), "deck", 0.22)


@sound("skins/lumen_lucky_goldfish_loop", "loop", 1, True)
def hover(r):
    # Hanging in water nobody else can see.
    d = 6.6
    return bubbles(r, d, 14, 520)[:n_of(d)] * 0.3 + bp(pink(r, d), 140, 520) * slow(r, d, 1.2, 0.5, 0.9) * 1.2
