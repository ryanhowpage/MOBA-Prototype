"""Torchbearer (Cinder): running steps, a torch in the wind, and a stadium
that gets louder every time she grows."""
from kits.skins._myths import *

ID = "skins/cinder_torchbearer_"


def torch(r, d, size=0.6, amp=None):
    """A flame streaming in the wind: it flaps like cloth."""
    flap = 0.45 + 0.55 * np.maximum(0, tone(np.full(n_of(d), 13.0) * slow(r, d, 5, 0.7, 1.3)))
    return mix(fire(r, d, size, amp, 1.0) * 1.1, bp(pink(r, d), 300, 1500) * flap * line(d, *(amp or [(0, 0.4), (d * 0.3, 1), (d, 0)])) * 1.5)


def step(r, k=1.0):
    """A sandal on a running track."""
    return mix(thud(0.09, 200, 95, 0.022) * 0.9, bp(white(r, 0.05), 700, 4200) * decay(0.05, 0.011) * 1.1) * k


def steps(r, times, k=1.0):
    return mix(*[at(step(r, r.uniform(0.8, 1.0) * k), t) for t in times])


def bowl(r, f=440, d=0.8):
    """The gold cup, rung."""
    return strike(r, "bell", f, d, 0.6, 0.16)


def stadium(r, d, k, amp=None):
    return crowd(r, d, amp, 1.0) * (0.0, 0.22, 0.6, 1.1)[k]


@grows(ID + "attack", "attack", 3, (1, 3))
def attack(r, k):
    f = r.uniform(0.94, 1.07)
    return room(r, mix(whoosh(r, 0.13, 420, 2100, 0.5, 1.2, 0.4) * 0.8, torch(r, 0.32, 0.5, [(0, 0.4), (0.06, 1), (0.32, 0)]) * 0.7, at(mix(strike(r, "bell", 660 * f, 0.3, 0.9, 0.05), thud(0.16, 190, 84, 0.04), smack(r, 0.04, 1000, 7500, 0.007)), 0.035), at(ignite(r, 0.25, 0.7), 0.035) * (0, 0, 0, 0.7)[k]), "tight")


@grows(ID + "q")
def sweep(r, k):
    # The torch goes round in one flat sweep; the flame lags and catches up.
    return room(r, mix(whoosh(r, 0.24, 320, 1900, 0.35, 1.0, 0.5) * 1.1, at(ignite(r, 0.38, 0.6 + 0.2 * k), 0.03), torch(r, 0.55, 0.4 + 0.2 * k, [(0, 0.3), (0.09, 1), (0.55, 0)]), at(bowl(r, 523.3, 0.6), 0.035) * 0.5, at(stadium(r, 0.7, k), 0.05) * 0.5), "deck")


@grows(ID + "q_impact", "hit", 2, (1,))
def sweep_hit(r, k):
    return room(r, mix(strike(r, "bell", 494, 0.4, 0.9, 0.07), smack(r, 0.05, 1000, 7500, 0.009), thud(0.2, 180, 72, 0.05), at(ignite(r, 0.3, 0.7), 0.01) * 0.8), "tight")


@grows(ID + "w", "cast", 1, (1, 3))
def flare(r, k):
    # Every trail lights in turn, like a relay, and the bowl answers.
    relay = mix(*[at(ignite(r, 0.28, 0.6), 0.045 + 0.055 * i) * (0.9 - 0.08 * i) for i in range(6)])
    return room(r, mix(relay, at(mix(ignite(r, 0.6, 1.5), burst(r, 0.45, 140, 50, 0.11) * 0.7), 0.045), at(bowl(r, 392, 0.8), 0.05) * 0.6, at(torch(r, 0.75, 0.8, [(0, 1), (0.75, 0)]), 0.06) * 0.7, at(stadium(r, 0.85, k), 0.05) * 0.7), "deck")


@grows(ID + "e", "cast", 1, (1, 3))
def dash(r, k):
    # Six quick steps with the flame laid flat behind her.
    return room(r, mix(steps(r, (0.0, 0.05, 0.10, 0.155, 0.215, 0.285)), torch(r, 0.55, 0.6, [(0, 0.2), (0.07, 1), (0.25, 0.8), (0.55, 0)]), whoosh(r, 0.42, 420, 2300, 0.3, 1.0, 0.5) * 0.9, at(stadium(r, 0.6, k), 0.0) * 0.5), "deck")


@grows(ID + "r", "ult")
def final_lap(r, k):
    # A breath, the crowd comes up, and she crosses the ground by 0.45 s with the fire behind her.
    d = 1.5
    run = steps(r, [0.02, 0.09, 0.15, 0.205, 0.255, 0.30, 0.345, 0.39, 0.435], 1.1)
    return room(r, mix(ignite(r, 0.4, 1.3) * 1.1, run, torch(r, d, 1.1, [(0, 0), (0.1, 1), (0.6, 0.8), (d, 0)]), whoosh(r, 0.6, 260, 1900, 0.65, 0.9, 0.7), at(mix(bowl(r, 392, 1.0), bowl(r, 587.3, 0.9) * 0.7), 0.44) * 0.8, at(burst(r, 0.5, 140, 48, 0.12), 0.43) * 0.7, crowd(r, d, [(0, 0.15), (0.45, 1), (0.9, 0.8), (d, 0)]) * (0, 0.4, 0.75, 1.2)[k]), "hangar", 0.14)


@grows(ID + "r_impact", "hit", 2, (1,))
def final_lap_hit(r, k):
    return room(r, mix(bowl(r, 392, 0.45), smack(r, 0.07, 800, 8000, 0.012), burst(r, 0.4, 150, 50, 0.1) * 0.9, at(ignite(r, 0.4, 1.0), 0.01) * 0.9), "deck")


@sound(ID + "fall", "land")
def fall(r):
    # She stumbles at 0.34 s, takes three steps to 0.98 s, falls at 1.31 s and rocks once at 1.47 s.
    # The torch is held up to the end, and burns on.
    down = mix(thud(0.3, 145, 58, 0.09) * 1.2, cloth(r, 0.2, 0.4) * 0.6, step(r) * 0.8, strike(r, "bell", 440, 0.5, 0.7, 0.12) * 0.35)
    return room(r, mix(at(mix(step(r), bp(white(r, 0.12), 600, 2600) * bell(0.12, 0.4, 1.5)), 0.32) * 0.6, steps(r, (0.55, 0.77, 0.98)) * 0.5, crowd(r, 1.5, [(0, 0.8), (0.5, 0.5), (1.5, 0)]) * 0.35, at(down, 1.31) * 1.3, at(thud(0.16, 150, 70, 0.04), 1.47) * 0.45, at(torch(r, 0.8, 0.4, [(0, 0.5), (0.3, 1), (0.8, 0)]), 1.5) * 0.6), "deck")
