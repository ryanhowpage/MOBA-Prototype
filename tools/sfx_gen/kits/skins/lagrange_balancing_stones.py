"""Balancing Stones (Lagrange): stone set on stone, running water, and one wooden garden chime. Nothing in a hurry, everything in its place."""
from build import sound
from kits.skins._hills import *
from kits.skins._sea import chime, splash
from studio import *

NOTES = [196.0, 220.0, 293.7, 329.6, 392.0, 440.0]  # Her stones, small to large, are a garden scale.


def stack(r, n=4, gap=0.09, lift=1.0, d=0.35):
    """One stone set on another, each a size smaller."""
    return mix(*[at(clack(r, NOTES[min(i, 5)] * lift, d), sum(gap * 0.93 ** k for k in range(i))) * (0.95 - 0.07 * i) for i in range(n)])


def great(r, size=1.0):
    """A boulder put down where it will stay."""
    return mix(thump(0.6, 130 / size, 42, 0.14) * 1.2, strike(r, "stone", 170 / size, 0.8, 0.7, 2.4) * 1.1, strike(r, "stone", 255 / size, 0.5, 0.8, 1.8) * 0.6, grind(r, 0.25, [(0, 1), (0.25, 0)]) * 0.5)


@sound("skins/lagrange_balancing_stones_attack", "attack", 3)
def attack(r):
    f = float(r.choice([196.0, 220.0, 246.9])) * r.uniform(0.98, 1.02)
    return cut(room(r, mix(whoosh(r, 0.13, 130, 560, 0.78) * 0.5, at(mix(clack(r, f, 0.4) * 1.2, thump(0.25, 150, 56, 0.07)), 0.03), at(clack(r, f * 2, 0.15), 0.13) * 0.3), "deck"), 0.42, 0.1)


@sound("skins/lagrange_balancing_stones_q")
def garden(r):
    # Stones roll in toward the middle, faster and faster, and stop dead at 0.6 s.
    t, x = 0.07, []
    for i in range(9):
        x.append(at(clack(r, 220 * 1.09 ** i, 0.16), t) * (0.45 + 0.06 * i))
        t += 0.1 * 0.88 ** i
    return cut(room(r, mix(*x, at(grind(r, 0.52, [(0, 0.2), (0.48, 1), (0.52, 0)], 160, 1000), 0.08) * 0.9, at(stream(r, 0.6, [(0, 0), (0.3, 1), (0.6, 0.4)]), 0.05) * 0.8), "deck"), 0.85, 0.21)


@sound("skins/lagrange_balancing_stones_q_land", "land")
def garden_land(r):
    return cut(room(r, mix(great(r, 1.2) * 1.1, boom(r, 0.7, 105, 40, 0.17) * 0.7, splash(r, 0.6, 1.2) * 0.6, at(stack(r, 3, 0.08, 1.5, 0.25), 0.12) * 0.5), "hangar", 0.16), 1.1, 0.28)


@sound("skins/lagrange_balancing_stones_w")
def cairn(r):
    # Four stones for somebody far off; the last one is the chime.
    return cut(room(r, mix(stack(r, 4, 0.085, 1.5, 0.3) * 0.9, at(chime(r, 587.3, 1.0), 0.34) * 0.9, at(chime(r, 880.0, 0.9), 0.5) * 0.5, stream(r, 1.1, [(0, 0), (0.3, 0.8), (1.1, 0)]) * 0.6, at(swell(r, 0.9, [293.7, 440.0, 587.3], None, 1500), 0.25) * 0.4), "cave", 0.2), 1.1, 0.28)


@sound("skins/lagrange_balancing_stones_e")
def skip(r):
    # A flat stone skips over the water, once, twice, three times, and she goes after it.
    skips = mix(*[at(mix(splash(r, 0.22, 0.5) * 0.7, clack(r, 392 * 1.12 ** i, 0.14) * 0.7), t) for i, t in enumerate((0.08, 0.2, 0.29))])
    return room(r, mix(whoosh(r, 0.3, 240, 1300, 0.25, 1.3, 0.5) * 1.0, skips, at(grind(r, 0.45, [(0, 0), (0.12, 1), (0.45, 0)], 140, 900), 0.22) * 0.9, at(whoosh(r, 0.4, 130, 620, 0.5, 0.9, 0.9), 0.24) * 0.7), "deck")


@sound("skins/lagrange_balancing_stones_e_impact", "hit", 2)
def skip_hit(r):
    return cut(room(r, mix(great(r, 0.9), clack(r, 330, 0.3) * 0.6, smack(r, 0.05, 400, 4000, 0.012) * 0.6), "deck"), 0.5, 0.12)


@sound("skins/lagrange_balancing_stones_r", "ult")
def balance_all(r):
    # Two seconds of building the tallest stack she can, over rising water; then it is not on the ground any more.
    d = 2.0
    times = [0.1, 0.45, 0.76, 1.03, 1.26, 1.45, 1.61, 1.74, 1.85, 1.93]
    notes = [146.8, 196.0, 220.0, 293.7, 329.6, 392.0, 440.0, 587.3, 659.3, 784.0]
    build_ = mix(*[at(mix(clack(r, f, 0.4), chime(r, f * 2, 0.5) * 0.25), t) * (0.55 + 0.05 * i) for i, (t, f) in enumerate(zip(times, notes))])
    away = mix(boom(r, 0.9, 125, 38, 0.24), whoosh(r, 0.8, 260, 1400, 0.15, 0.9, 0.9), at(chime(r, 1174.7, 0.8), 0.02) * 0.6)
    return cut(room(r, mix(build_, stream(r, d, [(0, 0.1), (1.0, 0.4), (1.9, 1), (d, 0.2)]) * 0.9, deep(r, d, 73.4, [(0, 0), (1.9, 0.8), (d, 0)]) * 0.5, at(away, 1.97) * 0.9), "hangar", 0.18), 2.4, 0.4)


@sound("skins/lagrange_balancing_stones_r_land", "soft")
def balance_ring(r):
    return cut(room(r, mix(boom(r, 1.0, 84, 34, 0.3), at(stones_fall(r, 0.6, None, 380), 0.04) * 0.5, splash(r, 0.7, 1.5) * 0.4), "hangar", 0.16), 0.8, 0.2)


@sound("skins/lagrange_balancing_stones_land", "ult_land")
def balance_land(r):
    # Five great stones, set down almost at once, and the river closing in behind them.
    five = mix(*[at(great(r, s), t) for s, t in ((1.5, 0.0), (1.2, 0.05), (1.05, 0.1), (0.95, 0.15), (0.85, 0.2))])
    return cut(room(r, mix(five, smack(r, 0.09, 260, 5000, 0.02) * 0.9, boom(r, 1.2, 110, 36, 0.28), splash(r, 1.0, 1.9) * 0.9, at(stream(r, 1.1, [(0, 0), (0.2, 1), (1.1, 0)]), 0.3) * 0.6, at(chime(r, 293.7, 1.4), 0.32) * 0.6), "hangar", 0.2), 1.45, 0.36)


@sound("skins/lagrange_balancing_stones_fall", "land")
def fall(r):
    # One stone slips at 0.28 s. She holds. Then all of them, flat at 1.09 s; they hop, roll apart, and the little tree lands at 1.42 s.
    slip = mix(grind(r, 0.18, None, 300, 1600) * 0.6, at(clack(r, 440, 0.2), 0.16) * 0.8)
    rest = mix(*[at(clack(r, f, 0.3), t) * a for f, t, a in ((392, 0.62, 0.6), (330, 0.74, 0.7), (294, 0.86, 0.75), (247, 0.97, 0.85), (220, 1.04, 0.9), (330, 1.33, 0.5))])
    pebble = mix(*[at(tick(r, 1150 * r.uniform(0.96, 1.04), 0.07), 1.3 + 0.6 * (1 - 0.8 ** i)) * 0.8 ** i for i in range(9)]) * 0.5
    return cut(room(r, mix(at(slip, 0.12), rest, at(mix(great(r, 1.4), boom(r, 0.6, 115, 42, 0.14) * 0.7, stones_fall(r, 0.6, None, 360) * 0.7), 1.09) * 1.2, at(mix(chime(r, 440, 0.4), tick(r, 700)) * 0.5, 1.42), pebble), "deck"), 1.7, 0.4)


@sound("skins/lagrange_balancing_stones_death")
def out_of_balance(r):
    # A stone wobbling, slower and wider, over the water running out.
    x, t = [], 0.0
    for i in range(9):
        x.append(at(clack(r, 262 * (1.0 if i % 2 else 1.12), 0.16), t) * (0.6 + 0.04 * i))
        t += 0.07 + 0.018 * i
    return cut(room(r, mix(*x, stream(r, 1.3, [(0, 1), (1.3, 0)], 700) * 0.8, tone(glide(1.2, 294, 147)) * bell(1.2, 0.2, 0.9) * 0.25), "deck", 0.2), 1.2, 0.3)
