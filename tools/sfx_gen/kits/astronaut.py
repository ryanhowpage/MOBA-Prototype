"""Astronaut: a pressure suit, a spool of tether line and one charged glove."""
from build import sound
from studio import *


def reel(r, d, a=30, b=70, amp=None):
    """The hip spool's ratchet running."""
    return scatter(r, d, [(0, a), (d, b)], lambda q: strike(q, "steel", 1180 * q.uniform(0.97, 1.03), 0.05, 0.8, 0.06) + bp(white(q, 0.05), 1500, 6000) * decay(0.05, 0.004) * 0.5, amp, 0.15) * 0.6


def pluck(r, f=146, d=0.7):
    """A line snapping taut."""
    t = tt(d)
    x = sum(tone(f * k * (1 + 0.03 * np.exp(-t / 0.03))) * np.exp(-t * (5 + 4 * k)) / k ** 0.8 for k in range(1, 9))
    return mix(x * 0.7, bp(white(r, 0.03), 900, 6000) * decay(0.03, 0.005) * 1.2)


def glove(r, d=0.35, f=340):
    """The charged glove letting go: a round, warm pop."""
    return mix(thump(0.2, 210, 78, 0.05), tone(glide(d, f * 2.2, f)) * decay(d, 0.07, 0.002) * 0.7, bp(white(r, d), 900, 5200) * decay(d, 0.03, 0.001) * 0.7)


def thruster(r, d, amp=None):
    return gas(r, d, line(d, (0, 1500), (d, 900)), 0.7, amp or [(0, 0), (0.04, 1), (d * 0.6, 0.7), (d, 0)])


@sound("attacks/astronaut", "attack", 3)
def attack(r):
    return room(r, mix(glove(r, 0.3, r.uniform(320, 370)), at(whoosh(r, 0.22, 500, 2200, 0.25, 1.4, 0.3), 0.01) * 0.6), "tight")


@sound("champions/astronaut_q")
def tether(r):
    # Whirled once overhead, cast at 0.16 s, line paying out behind it.
    return room(r, mix(whoosh(r, 0.22, 240, 1200, 0.7, 1.4, 0.4), at(pluck(r, 196, 0.35), 0.16) * 0.5, at(whoosh(r, 0.4, 500, 1900, 0.25, 2.0, 0.3), 0.16) * 0.8,
                       at(reel(r, 0.5, 90, 40, [(0, 1), (0.5, 0.2)]), 0.16) * 1.3), "deck")


@sound("champions/astronaut_q_impact", "hit", 2)
def tether_hit(r):
    return room(r, mix(pluck(r, 131, 0.8), strike(r, "steel", 880, 0.4, 0.9, 0.35) * 0.6, thump(0.2, 160, 70, 0.05) * 0.8), "deck")


@sound("champions/astronaut_w")
def lifeline(r):
    # Hand over hand: three hauls as the spool winds in, and a soft catch at 0.4 s.
    hauls = mix(*[at(mix(cloth(r, 0.12) * 0.8, pluck(r, 110 + 18 * i, 0.3) * 0.5), 0.02 + 0.12 * i) for i in range(3)])
    return room(r, mix(hauls, reel(r, 0.45, 40, 120, [(0, 0.4), (0.45, 1)]) * 1.2, thruster(r, 0.5) * 0.35, at(swell(r, 0.8, [294, 440, 587], None, 1400), 0.3) * 0.5, at(thump(0.25, 150, 68, 0.07), 0.42) * 0.8), "deck")


@sound("champions/astronaut_e")
def momentum_shot(r):
    # A pitcher's throw: glove up while it charges, released at 0.17 s.
    up = tone(glide(0.2, 180, 760)) * line(0.2, (0, 0), (0.17, 1), (0.2, 0)) * 0.45
    return room(r, mix(up, cloth(r, 0.15) * 0.5, at(mix(glove(r, 0.5, 250) * 1.3, boom(r, 0.5, 130, 52, 0.12) * 0.8, whoosh(r, 0.45, 300, 1700, 0.2, 1.2, 0.5) * 0.9), 0.17)), "deck")


@sound("champions/astronaut_e_impact", "hit", 2)
def momentum_hit(r):
    return room(r, mix(glove(r, 0.4, 210), thump(0.35, 150, 48, 0.1) * 1.2, strike(r, "plate", 300, 0.35, 0.8, 0.4) * 0.5, smack(r, 0.08, 400, 3800, 0.02)), "deck")


@sound("champions/astronaut_r", "ult")
def corridor(r):
    # Boots locked and both arms flung wide: two gates open and the lane between them starts to pull.
    d = 2.2
    gate = mix(strike(r, "bell", 220, 1.4, 0.5, 0.9), strike(r, "steel", 660, 0.6, 0.6, 0.4) * 0.5, thump(0.4, 130, 46, 0.11))
    lane = sweep_filter(pink(r, d), line(d, (0, 260), (0.6, 1500), (d, 700)), 1.4) * line(d, (0, 0), (0.5, 1), (1.3, 0.7), (d, 0)) * 1.5
    notes = mix(*[at(tone(np.full(n_of(0.8), f)) * decay(0.8, 0.25, 0.01), 0.18 + 0.09 * i) for i, f in enumerate([294.0, 440.0, 587.0, 880.0])]) * 0.4
    return room(r, mix(thruster(r, 0.5) * 0.5, at(gate, 0.1), at(gate, 0.34) * 0.8, at(lane, 0.1), notes, pluck(r, 98, 1.0) * 0.6), "hangar", 0.18)


@sound("champions/astronaut_fall", "land")
def fall(r):
    # The suit spins off its last thrust, topples and hits at 0.97 s, helmet a beat after.
    leak = gas(r, 0.97, 2300, 0.8, [(0, 0.2), (0.1, 1), (0.6, 0.4), (0.97, 0)], 0.9)
    body = mix(thump(0.4, 118, 44, 0.1) * 1.2, cloth(r, 0.35, 1.5), strike(r, "plate", 260, 0.35, 0.6, 0.4) * 0.6)
    return room(r, mix(leak * 0.6, at(body, 0.96), at(mix(strike(r, "glass", 540, 0.4, 0.6, 0.25), thump(0.15, 170, 80, 0.04)), 1.08) * 0.7, at(reel(r, 0.7, 40, 5, [(0, 1), (0.7, 0.2)]), 1.03) * 0.6), "deck")
