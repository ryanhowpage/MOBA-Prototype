"""Captain's Table (Capcom): a brass ship's bell, a bosun's pipe, spray, and one loud parrot."""
from build import sound
from kits.skins._sea import *
from studio import *

BELL = 659.3  # The watch bell. Pairs of strokes, as on a ship.


def bell_(r, f=BELL, d=1.1, a=1.0):
    return strike(r, "bell", f, d, 0.7, 0.45, 0.002) * a


def pipe(r, d, pts, amp=None):
    """A bosun's pipe: a thin tin whistle with air in it."""
    f = line(d, *pts) * (1 + 0.012 * tone(np.full(n_of(d), 26.0)))
    air = bp(white(r, d), 1800, 5200) * 0.10
    return (tone(f) + 0.22 * tone(f * 2.0) + 0.08 * tone(f * 3.0) + air) * (line(d, *amp) if amp else bell(d, 0.3, 0.6)) * 0.6


def squawk(r, f=780, d=0.24, up=1.3):
    """The parrot: a harsh throat that breaks upward and falls."""
    g = line(d, (0, f * 0.8), (d * 0.25, f * up), (d * 0.6, f * 1.05), (d, f * 0.6)) * (1 + 0.10 * tone(np.full(n_of(d), 74.0)))
    x = drive(tone(g, shape="saw") * (0.65 + 0.35 * slow(r, d, 60, 0, 1)), 2.5)
    x = bp(x, 900, 1900) * 1.0 + bp(x, 2300, 4200) * 0.8 + bp(white(r, d), 1500, 5000) * 0.16
    return x * line(d, (0, 0), (0.012, 1), (d * 0.6, 0.8), (d, 0))


def barrel(r, size=1.0, d=0.4):
    """A crate of stores landing on planks."""
    return mix(strike(r, "wood", 150 / size, d, 0.7, 3.2), strike(r, "wood", 236 / size, d * 0.7, 0.8, 2.0) * 0.6, thump(0.28, 135 / size, 52, 0.07), smack(r, 0.04, 500, 4200, 0.008) * 0.6)


def timber(r, d, a=40, b=66):
    return groan(r, d, glide(d, a, b), 0.8, [(0, 0), (d * 0.3, 1), (d, 0)], (210, 470, 980))


@sound("skins/capcom_captains_table_attack", "attack", 3)
def attack(r):
    # A coin flicked off the chart.
    return room(r, mix(strike(r, "bell", r.choice([2093.0, 2349.3]), 0.35, 0.9, 0.12, 0.002) * 0.7, at(whoosh(r, 0.2, 600, 2400, 0.25, 1.6, 0.2), 0.015) * 0.8, thump(0.14, 200, 90, 0.04) * 0.9, bloop(r, 520, 0.09, 1.0) * 0.4), "tight")


@sound("skins/capcom_captains_table_hit", "hit", 2)
def hit(r):
    return room(r, mix(splash(r, 0.25, 0.5) * 0.7, strike(r, "bell", 1760, 0.3, 0.9, 0.12, 0.002) * 0.5, thump(0.12, 200, 90, 0.03) * 0.7), "tight")


@sound("skins/capcom_captains_table_q")
def drop_crate(r):
    # The pipe calls it down, wings beat, and the crate is on deck at 0.75 s with a splash.
    call = pipe(r, 0.4, [(0, 1900), (0.1, 2500), (0.3, 2500), (0.4, 2050)])
    wings = scatter(r, 0.65, 15, lambda q: bp(pink(q, 0.07), 200, 1400) * bell(0.07, 0.4, 1.4), [(0, 0.3), (0.5, 1), (0.65, 0.5)], 0.9) * 1.5
    return room(r, mix(call * 0.8, at(wings, 0.1) * 0.7, whoosh(r, 0.75, 300, 1100, 0.9, 1.3) * 0.5, at(barrel(r), 0.75) * 1.0, at(splash(r, 0.5, 0.8), 0.75) * 0.6), "deck")


@sound("skins/capcom_captains_table_w")
def comms_burst(r):
    # A hard blast on the pipe at 0.1 s and the wheel goes off spinning, spoke after spoke.
    blast = pipe(r, 0.5, [(0, 1500), (0.05, 2950), (0.3, 2850), (0.5, 1700)], [(0, 0), (0.02, 1), (0.32, 0.9), (0.5, 0)])
    spokes = mix(*[at(strike(r, "wood", 520 + 14 * i, 0.07, 0.8, 1.3), 0.032 * i) * (0.6 - 0.035 * i) for i in range(14)])
    return room(r, mix(strike(r, "wood", 210, 0.2, 0.7, 2.0) * 0.5, at(mix(blast * 1.2, spokes * 0.9, whoosh(r, 0.45, 350, 1700, 0.25) * 0.8, thump(0.3, 160, 60, 0.08), wash(r, 0.5, None, 300, 1900, 0.3) * 0.4), 0.09)), "deck")


@sound("skins/capcom_captains_table_w_impact", "hit", 2)
def comms_hit(r):
    # A face full of sea; their own whistle drowns.
    return room(r, mix(splash(r, 0.45, 0.9), pipe(r, 0.35, [(0, 2400), (0.35, 700)], [(0, 1), (0.35, 0)]) * slow(r, 0.35, 34, 0.1, 1.0) * 0.8), "tight")


@sound("skins/capcom_captains_table_e")
def homing_beacon(r):
    # Two pairs on the bell: that one, over there.
    d = 1.3
    pairs = mix(*[at(bell_(r, BELL, 1.0, a), t) for t, a in ((0.06, 0.8), (0.22, 0.6), (0.5, 0.95), (0.66, 0.75))])
    return cut(room(r, mix(pairs, pipe(r, 0.3, [(0, 1700), (0.3, 2400)]) * 0.45, at(splash(r, 0.4, 0.6), 0.1) * 0.4, timber(r, 0.6, 50, 74) * 0.3), "hangar", 0.16), d + 0.2, 0.3)


@sound("skins/capcom_captains_table_r", "ult")
def resupply(r):
    # All hands: the bell rung hard, the long pipe, the parrot shouting it over, and stores down for everyone from 0.4 s.
    ring = mix(*[at(bell_(r, BELL, 1.2, a), t) for t, a in ((0.0, 1.0), (0.13, 0.7), (0.26, 0.9), (0.39, 0.7))])
    call = pipe(r, 0.9, [(0, 1700), (0.15, 2500), (0.55, 2500), (0.7, 3000), (0.9, 2200)], [(0, 0), (0.08, 1), (0.75, 0.9), (0.9, 0)])
    down = mix(*[at(mix(barrel(r, r.uniform(0.85, 1.15)), splash(r, 0.4, 0.8) * 0.5), t) * a for t, a in ((0.4, 1.1), (0.52, 0.8), (0.65, 0.75), (0.78, 0.6))])
    bird = mix(squawk(r, 760, 0.22), at(squawk(r, 880, 0.3, 1.45), 0.27))
    return cut(room(r, mix(ring * 0.9, at(call, 0.12) * 0.7, wash(r, 1.1, None, 180, 1800, 0.4) * 0.8, down * 0.85, at(bird, 0.62) * 0.75, at(timber(r, 0.9, 32, 58), 0.3) * 0.6), "hangar", 0.18), 2.2, 0.5)


@sound("skins/capcom_captains_table_pickup", "soft")
def crate_open(r):
    return room(r, mix(strike(r, "wood", 420, 0.12, 0.9, 1.6) * 0.7, at(barrel(r, 0.75, 0.22), 0.04) * 0.6, at(strike(r, "bell", 1318.5, 0.4, 0.8, 0.2, 0.002), 0.1) * 0.7), "tight")


@sound("skins/capcom_captains_table_fall", "land")
def fall(r):
    # The deck tilts and groans, he slides, and is down on his back at 1.2 s; the parrot lands on him at 1.47 s.
    slide = bp(pink(r, 0.5), 250, 1600) * bell(0.5, 0.7, 1.0) * 1.2
    return room(r, mix(timber(r, 1.18, 64, 26) * 1.0, at(slide, 0.7), at(barrel(r, 1.0), 0.92) * 0.7, at(mix(thump(0.35, 118, 48, 0.09), cloth(r, 0.3, 1.3), splash(r, 0.6, 1.1) * 0.7) * 1.2, 1.19), at(pour(r, 0.7, [(0, 0.6), (0.7, 0)], 480), 1.23) * 0.4, at(cloth(r, 0.16, 1.6), 1.47) * 0.6), "deck", 0.18)


@sound("skins/capcom_captains_table_death")
def ends(r):
    # One slow bell going under, and the parrot, who isn't.
    toll = under(bell_(r, BELL / 2, 1.5), 1000)
    bird = mix(squawk(r, 700, 0.2, 1.15), at(squawk(r, 820, 0.34, 1.5), 0.24))
    return room(r, mix(toll * 1.0, bubbles(r, 0.9, [(0, 24), (0.9, 5)], 420) * 0.7, at(bird, 1.15) * 0.8), "deck", 0.2)
