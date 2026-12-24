"""Meridian: a surveyor. A banded staff on the deck, a measuring tape's ratchet, and wires drawn tight across the map."""
from build import sound
from studio import *


def wire(r, f=220.0, d=0.9, bright=0.5):
    """A steel line plucked taut (a real string: noise going round a loop)."""
    n = max(2, int(SR / f))
    x = np.zeros(n_of(d))
    x[:n] = lp(r.uniform(-1, 1, n), 1200 + 7000 * bright, 1)
    a = np.zeros(n + 2)
    a[0], a[n], a[n + 1] = 1.0, -0.498, -0.498
    y = lfilter([1.0], a, x)
    y[-n_of(d * 0.2):] *= np.linspace(1, 0, n_of(d * 0.2))
    return y / (np.max(np.abs(y)) + 1e-9)


def tock(r, size=1.0):
    """The staff's steel foot on the deck."""
    return mix(strike(r, "wood", 210 / size, 0.35, 0.8, 1.8), strike(r, "steel", 690 / size, 0.4, 0.8, 0.18) * 0.5, thump(0.22, 160 / size, 62, 0.055), smack(r, 0.03, 700, 5000, 0.005) * 0.5)


def tape(r, d, rate=70, amp=None, f=2300):
    """The tape running out of its case."""
    clicks = scatter(r, d, rate, lambda q: mix(strike(q, "steel", f * q.uniform(0.97, 1.03), 0.025, 0.9, 0.05), strike(q, "wood", f * 0.35, 0.025, 0.8, 0.5) * 0.7), amp, 0.25) * 0.5
    return mix(clicks, bp(pink(r, d), 1500, 5000) * line(d, *(amp or [(0, 1), (d, 1)])) * 0.35)


def pin(r, f=1500):
    """A survey pin pushed in."""
    return mix(strike(r, "steel", f, 0.14, 0.9, 0.12), strike(r, "stone", f * 0.3, 0.06, 0.8, 1.0) * 0.6)


def scribe(r, d, amp=None):
    """A line scratched across the floor by the lamp."""
    x = bp(white(r, d), 1300, 5200) * slow(r, d, 38, 0.2, 1.0) + bp(pink(r, d), 300, 900) * slow(r, d, 14, 0.4, 1.0)
    return x * line(d, *(amp or [(0, 0.2), (d * 0.6, 1), (d, 0)])) * 1.2


@sound("attacks/meridian", "attack", 3)
def attack(r):
    return room(r, mix(whoosh(r, 0.13, 220, 1000, 0.75) * 0.7, at(mix(tock(r, 0.85) * 1.1, wire(r, 294, 0.3) * 0.35), 0.03)), "deck")


@sound("champions/meridian_q")
def draw_route(r):
    # The lamp is dragged across the deck (to 0.16 s) while the tape runs out and pins go in along both sides.
    pins = mix(*[at(pin(r, 1300 * 1.05 ** i) * 0.6, 0.05 + 0.043 * i) for i in range(7)])
    return room(r, mix(scribe(r, 0.36), tape(r, 0.34, [(0, 50), (0.34, 95)]) * 1.0, pins, at(mix(tock(r, 1.0) * 0.8, wire(r, 220, 1.0), wire(r, 330, 0.9) * 0.6), 0.34)), "deck")


@sound("champions/meridian_passive_route_toll", "soft", 2)
def toll(r):
    # A flag goes in at the feet of whoever stepped on the line.
    return room(r, mix(pin(r, 1150) * 1.0, tock(r, 0.7) * 0.5, wire(r, 146.8 * r.choice([1.0, 1.122]), 0.45, 0.8) * 0.8), "tight")


@sound("champions/meridian_w")
def waypoint(r):
    # The staff is planted at 0.03 s; contour lines rise round the mark, and the lamp blinks at the far one.
    hill = mix(*[at(wire(r, 220 * 2 ** (n / 12), 0.7, 0.4) * 0.6, 0.06 + 0.036 * i) for i, n in enumerate((0, 3, 5, 7, 10, 12))])
    blink = mix(*[at(mix(pin(r, 2100), strike(r, "steel", 1760, 0.35, 0.4, 0.2) * 0.6), 0.27 + 0.11 * i) * (0.6 - 0.12 * i) for i in range(3)])
    return room(r, mix(at(tock(r, 1.2) * 1.2, 0.025), hill, blink, tape(r, 0.2, 60) * 0.4), "deck")


@sound("champions/meridian_w_land", "land")
def waypoint_land(r):
    # The ground he lands on is mapped at once.
    lines = mix(*[at(wire(r, 110 * 2 ** (n / 12), 0.9, 0.7) * 0.6, 0.012 * i) for i, n in enumerate((0, 7, 12, 15, 19))])
    return room(r, mix(boom(r, 0.7, 115, 42, 0.17), tock(r, 1.5) * 1.1, lines, at(rubble(r, 0.4, 420), 0.02) * 0.5), "hangar", 0.15)


@sound("champions/meridian_e")
def fence(r):
    # The staff is shoved out like a gate bar; at 0.25 s four wires are drawn tight, post to post.
    posts = mix(*[at(mix(tock(r, 1.0 + 0.1 * i), strike(r, "iron", 260, 0.3, 0.8, 0.25) * 0.5) * 0.7, 0.24 + 0.03 * i) for i in range(4)])
    wires = mix(*[at(wire(r, f, 0.9, 0.9) * 0.7, 0.26 + 0.05 * i) for i, f in enumerate((147, 196, 262, 330))])
    strain = groan(r, 0.25, glide(0.25, 70, 190), 0.4, None, (330, 740, 1500)) * 0.5
    return room(r, mix(whoosh(r, 0.16, 180, 760, 0.6) * 0.8, at(tock(r, 1.1), 0.04) * 0.7, tape(r, 0.25, [(0, 60), (0.25, 130)]) * 0.8, posts, wires, at(strain, 0.27)), "deck")


@sound("champions/meridian_r", "ult")
def prime_meridian(r):
    # One knee, the staff planted at 0.06 s, globe lines closing round him; the great line runs out and strikes at 0.5 s.
    d = 2.4
    globe = mix(*[at(wire(r, 147 * 2 ** (n / 12), 1.0, 0.5) * 0.45, 0.08 + 0.05 * i) for i, n in enumerate((0, 5, 7, 12, 17, 19, 24, 29))])
    run = mix(tape(r, 0.45, [(0, 40), (0.45, 180)], [(0, 0.3), (0.42, 1), (0.45, 0.6)]) * 1.0, scribe(r, 0.45, [(0, 0.1), (0.42, 1), (0.45, 0)]) * 0.8)
    strike_ = mix(boom(r, 1.0, 115, 36, 0.24) * 1.1, tock(r, 1.7), wire(r, 73.4, 1.6, 1.0) * 0.8, wire(r, 147, 1.6, 0.9) * 0.6, wire(r, 220, 1.4, 0.8) * 0.4)
    aurora = swell(r, d - 0.55, [147, 220, 294, 440], [(0, 0), (0.12, 1), (0.8, 0.6), (d - 0.55, 0)], 1500) * slow(r, d - 0.55, 5, 0.6, 1.0)
    return room(r, mix(at(tock(r, 1.4) * 0.55, 0.05), globe * 0.8, at(run, 0.06) * 0.8, at(strike_, 0.5) * 1.5, at(aurora, 0.48) * 0.9), "hangar", 0.18)


@sound("champions/meridian_fall", "land")
def fall(r):
    # The staff topples (0.85 s), the globe's rings drop and roll, he lands on his back at 1.05 s and the needle ticks to a stop.
    ticks = mix(*[at(pin(r, 2500) * (0.3 - 0.02 * i), t) for i, t in enumerate(np.cumsum(0.05 * 1.16 ** np.arange(12)))])
    rings = mix(*[at(mix(strike(r, "steel", 392 * r.uniform(0.9, 1.4), 0.5, 0.7, 0.4), strike(r, "plate", 700, 0.2, 0.7, 0.3) * 0.5), 0.9 + 0.075 * i) * (0.55 - 0.07 * i) for i in range(6)])
    return room(r, mix(ticks, at(mix(tock(r, 1.2), strike(r, "wood", 150, 0.4, 0.7, 2.4)), 0.85) * 0.9, rings, at(mix(strike(r, "plate", 165, 0.6, 0.6, 0.5), thump(0.42, 125, 46, 0.12), cloth(r, 0.25, 1.0) * 0.5), 1.05) * 1.1), "deck")
