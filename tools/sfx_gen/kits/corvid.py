"""Corvid: a swarm of small drones and two long forearm blades. Quick, dry, feathery."""
from build import sound
from studio import *


def flutter(r, d, f=230, n=9, amp=None):
    """The shells taking off: wings and the clatter of plates."""
    clap = scatter(r, d, 55, lambda q: strike(q, "plate", q.uniform(1300, 3200), 0.03, 0.9, 0.08) + bp(white(q, 0.03), 1200, 6000) * bell(0.03, 0.3, 1.5), None, 0.6)[:n_of(d)] * 0.45
    return mix(swarm(r, d, f, n, [(0, 1), (d, 1)], 0.2, 4200), clap) * line(d, *(amp or [(0, 0), (d * 0.3, 1), (d, 0)]))


def caw(r, d=0.16, f=900):
    """A drone's call: a hoarse, falling square."""
    x = np.tanh(tone(glide(d, f * 1.25, f * 0.7), shape="saw") * 2.5) * (0.6 + 0.4 * tone(np.full(n_of(d), 95.0)))
    return bp(x, 700, 3600) * bell(d, 0.25, 1.4) * 0.6


def blade(r, f=1700, d=0.4):
    return mix(strike(r, "steel", f, d, 0.8, 0.45) * 0.7, whoosh(r, 0.16, 900, 5200, 0.4, 1.6, 0.1), bp(white(r, 0.05), 2500, 11000) * decay(0.05, 0.008) * 0.7)


@sound("attacks/corvid", "attack", 3)
def attack(r):
    return room(r, mix(blade(r, r.uniform(1500, 1900), 0.25), at(thump(0.14, 210, 86, 0.04), 0.03) * 0.9, at(smack(r, 0.05, 700, 5000, 0.012), 0.03) * 0.7), "tight")


@sound("champions/corvid_q")
def peck_swarm(r):
    # Arm whipped down and three drones go, one after another.
    birds = mix(*[at(mix(caw(r, 0.13, 820 + 130 * i), whoosh(r, 0.3, 500, 3200, 0.2, 1.8, 0.2), flutter(r, 0.3, 260 + 40 * i, 4, [(0, 1), (0.3, 0)])), 0.05 + 0.055 * i) for i in range(3)])
    return room(r, mix(whoosh(r, 0.12, 300, 1700, 0.7) * 0.7, birds, thump(0.15, 180, 90, 0.04) * 0.6), "deck")


@sound("champions/corvid_q_impact", "hit", 2)
def peck(r):
    pecks = mix(*[at(mix(strike(r, "steel", r.uniform(1400, 2600), 0.08, 1.0, 0.15), thump(0.08, 260, 110, 0.02)), 0.035 * i) for i in range(2)])
    return room(r, pecks, "tight")


@sound("champions/corvid_w")
def scatter_cast(r):
    # Every shell blown off at once: she's gone, wings going everywhere.
    return room(r, mix(smack(r, 0.08, 500, 6000, 0.02), thump(0.25, 170, 60, 0.06) * 0.9, flutter(r, 0.9, 250, 14, [(0, 1), (0.3, 0.8), (0.9, 0)]) * 1.4, at(caw(r, 0.14, 1050), 0.06) * 0.6, at(caw(r, 0.12, 780), 0.2) * 0.4, whoosh(r, 0.45, 260, 1500, 0.2) * 0.6), "deck")


@sound("champions/corvid_e")
def reform(r):
    # The swarm folds in, plates snap shut on her, and she is already there.
    snaps = mix(*[at(strike(r, "plate", 900 + 170 * i, 0.12, 0.9, 0.18), 0.17 + 0.022 * i) for i in range(7)]) * 0.6
    return room(r, mix(flutter(r, 0.24, 300, 10, [(0, 0.2), (0.2, 1), (0.24, 0)]) * 1.3, suck(r, 0.2, 400, 3200, 1.6) * 0.9, snaps, at(mix(blade(r, 1250, 0.5), thump(0.3, 160, 52, 0.08)), 0.2)), "deck")


@sound("champions/corvid_r", "ult")
def flock_strike(r):
    # A low lunge, then four cutting passes from 0.3 s.
    passes = mix(*[at(mix(blade(r, 1300 + 140 * i, 0.45) * 1.1, whoosh(r, 0.24, 300, 2400, 0.4, 1.2, 0.4), flutter(r, 0.22, 280, 8) * 0.7, at(thump(0.2, 180, 60, 0.05), 0.07)), 0.28 + 0.2 * i) for i in range(4)])
    return room(r, mix(blade(r, 900, 0.6) * 0.6, flutter(r, 1.5, 240, 14, [(0, 0.3), (0.3, 1), (1.1, 0.8), (1.5, 0)]) * 0.9, caw(r, 0.24, 640) * 0.8, passes, at(boom(r, 0.6, 120, 44, 0.14), 0.3) * 0.7), "hangar", 0.12)


@sound("champions/corvid_passive_flock_pop", "hit")
def flock_pop(r):
    pops = mix(*[at(mix(thump(0.12, 300, 90, 0.03), smack(r, 0.05, 900, 8000, 0.01), strike(r, "steel", 1900 + 400 * i, 0.15, 0.9, 0.25) * 0.6), 0.055 * i) for i in range(3)])
    return room(r, mix(pops, at(boom(r, 0.35, 150, 60, 0.08), 0.11) * 0.7, at(caw(r, 0.18, 1100), 0.12) * 0.5), "deck")


@sound("champions/corvid_reset", "soft")
def reset(r):
    return room(r, mix(caw(r, 0.12, 900), at(caw(r, 0.16, 1200), 0.11), flutter(r, 0.55, 290, 8) * 0.9, at(strike(r, "steel", 1760, 0.4, 0.6, 0.6), 0.2) * 0.4), "deck")


@sound("champions/corvid_fall", "land")
def fall(r):
    # Wings fail one by one as she goes over backward; down at 0.98 s, drones raining after.
    rain = mix(*[at(strike(r, "plate", r.uniform(900, 2200), 0.15, 0.8, 0.2), 1.03 + 0.06 * i + r.uniform(0, 0.04)) * (0.6 - 0.05 * i) for i in range(8)])
    return room(r, mix(flutter(r, 0.98, 200, 10, [(0, 1), (0.98, 0.1)]) * slow(r, 0.98, 16, 0.1, 1.0) * 1.2, caw(r, 0.4, 520) * 0.6, at(mix(thump(0.35, 125, 48, 0.09) * 1.1, strike(r, "plate", 420, 0.3, 0.8, 0.3), cloth(r, 0.25)), 0.97), rain), "deck")
