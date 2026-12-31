"""Monolith: a slab of cut stone with bent gravity inside it. Low, slow, huge."""
from build import sound
from studio import *


def slab(r, size=1.0, d=0.9):
    return mix(thump(0.6, 92 / size, 30, 0.17, 1.8) * 1.2, strike(r, "stone", 74 / size, d, 0.75, 2.2), strike(r, "stone", 187 / size, d * 0.6, 0.8, 1.5) * 0.6, smack(r, 0.06, 250, 2600, 0.014) * 0.7)


def grind(r, d, amp=None):
    """Two faces of cut stone sliding on each other."""
    return (bp(pink(r, d), 110, 900) * slow(r, d, 28, 0.25, 1.0) * 1.2 + groan(r, d, 55, 1.0, [(0, 1), (d, 1)], (130, 290, 640)) * 0.5) * line(d, *(amp or [(0, 0), (d * 0.2, 1), (d, 0)]))


def stones(r, d, amp=None):
    """The pieces that circle the slab, knocking together."""
    return scatter(r, d, 11, lambda q: strike(q, "stone", q.uniform(320, 900), 0.18, 0.7, 1.6), amp, 0.5) * 0.6


@sound("attacks/monolith", "attack", 3)
def attack(r):
    return room(r, mix(grind(r, 0.1) * 0.5, at(slab(r, 0.85, 0.5), 0.03), at(rubble(r, 0.25, 500), 0.05) * 0.35), "deck")


@sound("champions/monolith_q")
def well(r):
    # Everything loose starts to slide inward until it closes at 0.4 s.
    roll = scatter(r, 0.42, [(0, 9), (0.42, 60)], lambda q: strike(q, "stone", q.uniform(420, 1300), 0.09, 0.8, 1.2), [(0, 0.3), (0.42, 1)], 0.5)
    return room(r, mix(gravity(r, 0.55, 84, [(0, 0.3), (0.4, 1), (0.55, 0)]) * 0.45, suck(r, 0.42, 260, 2600, 1.8) * 1.6, roll * 1.1), "hangar", 0.12)


@sound("champions/monolith_q_land", "land")
def well_shut(r):
    return room(r, mix(slab(r, 1.15, 1.2), gravity(r, 1.2, 41, [(0, 1), (1.2, 0)]) * 0.8, at(rubble(r, 0.8, 360), 0.02) * 0.7), "hangar", 0.18)


@sound("champions/monolith_q_hum", "soft")
def well_hum(r):
    return room(r, mix(gravity(r, 1.5, 48, [(0, 0), (0.2, 1), (1.1, 0.8), (1.5, 0)]), stones(r, 1.3) * 0.35), "hangar", 0.12)


@sound("champions/monolith_w")
def shell(r):
    # The slab turns edge on, and blocks lock round it.
    locks = mix(*[at(slab(r, 0.6 + 0.09 * i, 0.4) * (0.4 + 0.05 * i), 0.1 + 0.11 * i) for i in range(4)])
    return room(r, mix(grind(r, 0.75) * 1.3, locks, at(tone(glide(1.1, 116, 232)) * bell(1.1, 0.6, 1), 0.2) * 0.9, at(tone(glide(1.1, 175, 349)) * bell(1.1, 0.7, 1), 0.25) * 0.4), "hangar", 0.14)


@sound("champions/monolith_w_burst", "land")
def shell_burst(r):
    return room(r, mix(slab(r, 0.9, 0.8), boom(r, 0.8, 100, 36, 0.2) * 0.9, rubble(r, 0.9, 340) * 1.0, rubble(r, 0.6, 1000) * 0.4), "hangar", 0.18)


@sound("champions/monolith_w_speed", "soft")
def shell_speed(r):
    d = 0.8
    return room(r, mix(whoosh(r, d, 90, 620, 0.35, 0.9, 0.9), stones(r, 0.6, [(0, 1), (0.6, 0.2)]), gravity(r, d, 66) * 0.4), "deck")


@sound("champions/monolith_e")
def hook(r):
    # The top half leans out and a line of gravity goes with it.
    d = 0.6
    line_out = tone(glide(d, 160, 62)) * line(d, (0, 0), (0.05, 1), (d, 0)) * 0.7
    return room(r, mix(grind(r, 0.25) * 0.8, slab(r, 0.7, 0.3) * 0.5, whoosh(r, 0.5, 90, 500, 0.3, 1.2, 0.8), line_out, stones(r, 0.45) * 1.6), "deck")


@sound("champions/monolith_e_hit", "hit")
def hook_hit(r):
    return room(r, mix(slab(r, 0.8, 0.5), suck(r, 0.2, 200, 900, 1.2)[::-1] * 0.8, at(gravity(r, 0.5, 60, [(0, 1), (0.5, 0)]), 0.02) * 0.6), "hangar", 0.12)


@sound("champions/monolith_e_lunge")
def hook_lunge(r):
    # The slab falls toward them, faster and faster, and arrives.
    return room(r, mix(grind(r, 0.5, [(0, 0.3), (0.45, 1), (0.5, 0)]), suck(r, 0.5, 90, 620, 1.5) * 1.1, at(slab(r, 1.0, 0.8), 0.5)), "hangar", 0.14)


@sound("champions/monolith_r", "ult")
def singularity(r):
    # One second of the whole deck leaning toward a point: from almost nothing to everything.
    d = 1.05
    lean = groan(r, 1.0, glide(1.0, 30, 95), 0.9, [(0, 0.1), (1.0, 1)], (120, 270, 600)) * 0.8
    return room(r, mix(slab(r, 0.8, 0.3) * 0.22, gravity(r, d, 46, [(0, 0.12), (0.5, 0.35), (1.0, 1), (d, 0)]) * 0.9, suck(r, 1.0, 80, 1900, 2.6) * 2.0,
                       stones(r, 1.0, [(0, 0.1), (0.5, 0.4), (1.0, 1.5)]), lean), "deck")


@sound("champions/monolith_r_land", "ult_land")
def singularity_land(r):
    return room(r, mix(boom(r, 1.8, 82, 24, 0.5) * 1.3, slab(r, 1.4, 1.6), at(rubble(r, 1.6, 300), 0.04) * 0.9, at(gravity(r, 1.6, 36, [(0, 1), (1.6, 0)]), 0.05) * 0.7), "hangar", 0.24)


def tick(i):
    @sound("champions/monolith_horizon_tick_%d" % i, -22.0 + i)
    def horizon(r):  # each pull a little deeper into the hole
        return room(r, mix(slab(r, 0.55 + 0.1 * i, 0.3) * 0.8, suck(r, 0.12, 200, 500 + 160 * i, 1.0) * 0.6, strike(r, "stone", 330 - 38 * i, 0.3, 0.6, 1.8) * 0.6), "deck")


for i in range(1, 5):
    tick(i)


@sound("champions/monolith_fall", "land")
def fall(r):
    # The core goes out, the slab tips like a felled tower and lands at 0.92 s; the loose stones drop.
    drop = mix(*[at(strike(r, "stone", r.uniform(300, 700), 0.25, 0.8, 1.4), 0.98 + 0.1 * i + r.uniform(0, 0.05)) * (0.5 - 0.06 * i) for i in range(5)])
    return room(r, mix(gravity(r, 0.8, 52, [(0, 1), (0.8, 0)]) * 0.5, at(grind(r, 0.75, [(0, 0.2), (0.7, 1), (0.75, 0)]), 0.18) * 0.9,
                       at(mix(slab(r, 1.5, 1.6), boom(r, 1.1, 84, 28, 0.3)), 0.92) * 1.2, at(rubble(r, 0.9, 340), 0.94) * 0.7, drop), "hangar", 0.2)
