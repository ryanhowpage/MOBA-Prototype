"""Sable: the night watch. A crescent blade that sings one thin cold note, a
ragged cloak, and lamps going out."""
from build import sound
from studio import *

MOON = 1244.5


def moon(r, d=0.7, amp=None, f=MOON):
    """Her signature: moonlight along the edge, a wet finger on a cold rim."""
    x = tone(np.full(n_of(d), float(f)) * slow(r, d, 3, 0.998, 1.002)) * 0.5 + tone(np.full(n_of(d), f * 1.4142)) * 0.16 * slow(r, d, 6, 0.2, 1.0) + sweep_filter(white(r, d), np.full(n_of(d), f * 2.0), 9.0) * 0.5
    return x * 0.8 * (line(d, *amp) if amp else line(d, (0, 0), (d * 0.12, 1), (d, 0)))


def edge(r, f=930, d=0.4, ring=0.16):
    return mix(strike(r, "steel", f, d, 0.95, ring, 0.01), strike(r, "steel", f * 1.68, d * 0.6, 0.95, ring * 0.6, 0.01) * 0.4)


def dark(r, d=0.4, f=260, amp=None):
    """The dark folding over: heavy felt."""
    x = lp(pink(r, d), f * 3, 2) * slow(r, d, 9, 0.4, 1.0) * 1.6 + sweep_filter(pink(r, d), f * slow(r, d, 6, 0.7, 1.5), 1.4) * 1.4
    return x * (line(d, *amp) if amp else bell(d, 0.3, 1.0))


def lamp(r, f=700):
    """A dock lamp cut off: the relay's clack and the bulb pinging as it cools."""
    return mix(strike(r, "plate", f, 0.1, 0.9, 0.16), strike(r, "wood", 420, 0.05, 0.9, 0.8) * 0.8, thud(0.08, 180, 95, 0.02) * 0.7, at(strike(r, "glass", 2900, 0.2, 0.6, 0.06), 0.06) * 0.25)


def slash(r, d=0.2, hi=4200, lo=600, peak=0.4):
    return mix(whoosh(r, d, lo, hi, peak, 2.0, 0.25), moon(r, d + 0.15, [(0, 0), (d * peak, 0.9), (d + 0.15, 0)]) * 0.5)


@sound("attacks/sable", "attack", 3)
def attack(r):
    f = r.uniform(0.94, 1.07)
    return room(r, mix(slash(r, 0.11, 4300 * f, 800, 0.4) * 0.9, at(mix(edge(r, 960 * f, 0.2, 0.08), smack(r, 0.04, 700, 6500, 0.008), thud(0.17, 180, 74, 0.04)), 0.03), cloth(r, 0.12, 0.6) * 0.4), "tight")


@sound("champions/sable_q")
def cut(r):
    # One rising stroke from the hip, and the dark closing behind it.
    return room(r, mix(slash(r, 0.32, 4600, 420, 0.3) * 1.3, cloth(r, 0.2, 0.7) * 0.6, at(edge(r, 830, 0.6, 0.28), 0.05) * 0.5, thud(0.2, 160, 66, 0.05) * 0.7, at(dark(r, 0.4), 0.12) * 0.7), "deck")


@sound("champions/sable_q_impact", "hit", 2)
def cut_hit(r):
    return room(r, mix(smack(r, 0.06, 500, 7000, 0.011) * 1.1, edge(r, 830, 0.25, 0.09) * 0.8, thud(0.2, 185, 72, 0.045) * 0.8, cloth(r, 0.1, 1.0) * 0.4), "tight")


@sound("champions/sable_w")
def throw(r):
    # Loosed low from the hip: the knife turns over and over as it goes.
    d = 0.5
    turn = np.maximum(0, np.sin(2 * math.pi * 11 * tt(d))) ** 2
    spin = mix(sweep_filter(white(r, d), line(d, (0, 3200), (d, 1700)), 2.6) * turn * 0.8, moon(r, d, [(0, 1), (d, 0)], MOON * 1.12) * (0.2 + 0.8 * turn) * 1.6) * line(d, (0, 1), (0.15, 0.8), (d, 0))
    return room(r, mix(cloth(r, 0.14, 0.6) * 0.7, whoosh(r, 0.12, 700, 3400, 0.6, 1.7, 0.2) * 0.6, edge(r, 1400, 0.25, 0.08) * 0.45, thud(0.1, 190, 100, 0.025) * 0.6, at(spin, 0.02) * 1.2), "deck")


@sound("champions/sable_w_impact", "hit", 2)
def throw_hit(r):
    return room(r, mix(strike(r, "wood", 330, 0.12, 0.9, 1.5), smack(r, 0.04, 800, 8000, 0.007), thud(0.18, 185, 74, 0.045), at(edge(r, 1480, 0.35, 0.14) * (1 + 0.6 * np.sin(2 * math.pi * 26 * tt(0.35))), 0.01) * 0.5), "tight")


@sound("champions/sable_e")
def night_step(r):
    # The dark folds over her, she isn't there, and then she is beside them.
    return room(r, mix(lamp(r, 760) * 0.6, dark(r, 0.5, 340, [(0, 0.6), (0.1, 1), (0.5, 0)]) * 1.4, whoosh(r, 0.4, 300, 1700, 0.3, 1.3, 0.6) * 0.9, cloth(r, 0.3, 0.8) * 0.8, at(moon(r, 0.4, None, MOON * 0.75), 0.1) * 0.4), "deck")


@sound("champions/sable_e_impact", "hit", 2)
def night_step_hit(r):
    return room(r, mix(edge(r, 1100, 0.3, 0.12) * 0.7, smack(r, 0.04, 800, 7000, 0.008) * 0.7, thud(0.2, 160, 66, 0.05), cloth(r, 0.15, 0.9) * 0.8), "tight")


@sound("champions/sable_r", "ult")
def dead_of_night(r):
    # The crescent driven into the deck: lamps go out all around, then three cuts out of the dark.
    d = 1.9
    out = mix(*[at(lamp(r, f), t) * a for f, t, a in ((900, 0.13, 0.7), (780, 0.21, 0.65), (670, 0.28, 0.6), (570, 0.34, 0.5), (490, 0.39, 0.4))])
    cuts = mix(*[at(mix(slash(r, 0.16, 4800, 800, 0.35), edge(r, 880 * 1.1 ** i, 0.4, 0.16) * 0.5), 0.09 * i + 0.02) for i in range(3)])
    return room(r, mix(at(mix(edge(r, 620, 1.2, 0.6) * 0.8, strike(r, "stone", 300, 0.2, 0.95, 1.4) * 0.8, burst(r, 0.9, 135, 40, 0.2)), 0.07), out * 0.7, cuts * 0.8, dark(r, d, 240, [(0, 0.3), (0.3, 1), (d, 0)]) * 1.1, at(moon(r, 1.7, [(0, 0), (0.4, 1), (1.7, 0)], MOON / 2), 0.15) * 0.9, at(moon(r, 1.5, [(0, 0), (0.5, 0.6), (1.5, 0)]), 0.25) * 0.5), "hangar", 0.22)


@sound("champions/sable_passive_marks", "soft")
def mark(r):
    # One small cut: a promise.
    return room(r, mix(slash(r, 0.07, 5200, 1800, 0.5) * 0.8, strike(r, "steel", 2489, 0.3, 0.7, 0.12, 0.004) * 0.5), "tight", 0.1)


@sound("champions/sable_passive_detonate", "land")
def detonate(r):
    # The third promise kept: all three cuts open at once.
    cuts = mix(*[at(mix(smack(r, 0.05, 700, 9000, 0.008), edge(r, 1000 * 1.18 ** i, 0.3, 0.14)), 0.028 * i) for i in range(3)])
    return room(r, mix(cuts, burst(r, 0.55, 160, 46, 0.12) * 1.1, at(moon(r, 0.7, [(0, 1), (0.7, 0)]), 0.04) * 0.7, dark(r, 0.5, 300, [(0, 1), (0.5, 0)]) * 0.6), "deck")


@sound("champions/sable_fall", "land")
def fall(r):
    # On her knees at 0.55 s, the crescent slips from her hand, and the last lamp goes out as she folds at 1.35 s.
    return room(r, mix(at(mix(thud(0.28, 130, 58, 0.075), cloth(r, 0.3, 0.8)), 0.55), at(mix(edge(r, 700, 0.9, 0.45), at(edge(r, 760, 0.4, 0.2), 0.13) * 0.5, at(edge(r, 730, 0.3, 0.12), 0.2) * 0.3), 0.92) * 0.8, at(mix(thud(0.34, 114, 48, 0.09), cloth(r, 0.4, 1.2) * 1.2, dark(r, 0.7, 220, [(0, 1), (0.7, 0)])), 1.34), at(lamp(r, 520), 1.62) * 0.8,
                       at(moon(r, 1.0, [(0, 0), (0.3, 0.7), (1.0, 0)], MOON / 2), 0.9) * 0.5), "deck", 0.2)
