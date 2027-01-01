"""Coil: copper electromagnets the size of oil drums, and the arc between them."""
from build import sound
from studio import *


def drum(r, size=1.0, d=0.5):
    """An iron-cored gauntlet landing: a dull clank with the windings buzzing after it."""
    buzz = lp(tone(np.full(n_of(d), 100.0), shape="saw"), 1200) * decay(d, 0.11) * 0.5
    return mix(strike(r, "iron", 156 / size, d, 0.75, 0.4), strike(r, "plate", 330 / size, d * 0.6, 0.8, 0.3) * 0.6, thump(0.34, 140 / size, 46, 0.09, 1.8) * 1.1, buzz, smack(r, 0.05, 500, 5000, 0.01) * 0.7)


def charge(r, d, a=60, b=240, amp=None):
    """The coils winding up."""
    f = glide(d, a, b, 1.6)
    return (lp(tone(f, shape="saw"), 1500) * 0.6 + tone(f * 6.02) * 0.12) * line(d, *(amp or [(0, 0.2), (d * 0.9, 1), (d, 0)]))


@sound("attacks/coil", "attack", 3)
def attack(r):
    return room(r, mix(whoosh(r, 0.12, 140, 620, 0.8) * 0.6, at(drum(r, 0.85, 0.35), 0.03), at(arc(r, 0.2, 0.8), 0.035) * 0.55), "deck")


@sound("champions/coil_q")
def spin(r):
    # One full whirl, arms out, arcs trailing off both fists.
    d = 0.45
    turn = mix(whoosh(r, d, 120, 780, 0.4, 0.9, 0.8, 1.2), whoosh(r, d, 260, 1300, 0.65, 1.2, 0.3, 1.2) * 0.5)
    return room(r, mix(turn * 1.2, arc(r, d, 1.0, [(0, 0.3), (0.2, 1), (d, 0)]) * 0.8, at(drum(r, 0.95, 0.5), 0.17) * 0.9, at(charge(r, 0.3, 210, 60, [(0, 1), (0.3, 0)]), 0.2) * 0.6), "deck")


@sound("champions/coil_w")
def slam_up(r):
    # Both gauntlets hoisted, humming louder until they come down at 0.25 s.
    return room(r, mix(drum(r, 0.5, 0.15) * 0.3, charge(r, 0.27, 150, 760) * 1.2, arc(r, 0.27, 0.7, [(0, 0.1), (0.25, 1), (0.27, 0)]) * 0.9, whoosh(r, 0.27, 260, 1300, 0.85) * 0.6), "deck")


@sound("champions/coil_w_land", "land")
def slam(r):
    return room(r, mix(drum(r, 1.2, 1.0) * 1.1, boom(r, 0.9, 96, 34, 0.22), arc(r, 0.9, 1.4) * 0.8, strike(r, "iron", 104, 1.2, 0.7, 0.9) * 0.5), "hangar", 0.16)


@sound("champions/coil_e")
def charged_fist(r):
    # Fist back at the hip, rings spinning up, and it stays hot.
    ring = scatter(r, 0.45, [(0, 14), (0.45, 60)], lambda q: strike(q, "steel", 640 * q.uniform(0.95, 1.05), 0.06, 0.7, 0.07), [(0, 0.4), (0.45, 1)], 0.3) * 0.5
    return room(r, mix(drum(r, 0.6, 0.25) * 0.5, charge(r, 0.5, 80, 420) * 0.9, ring, at(mix(strike(r, "iron", 196, 0.6, 0.7, 0.8), arc(r, 0.45, 0.8)), 0.45) * 0.9), "deck")


@sound("champions/coil_r", "ult")
def collapse(r):
    # Curled in tight for 0.12 s, then both coils let go at once.
    out = mix(boom(r, 1.3, 98, 30, 0.32) * 1.2, drum(r, 1.3, 1.2), arc(r, 1.3, 1.6, [(0, 1), (0.4, 0.7), (1.3, 0)]) * 1.0, strike(r, "iron", 92, 1.8, 0.8, 1.2) * 0.6)
    after = scatter(r, 0.9, [(0, 26), (0.9, 4)], lambda q: strike(q, "plate", q.uniform(500, 1700), 0.12, 0.8, 0.2), [(0, 1), (0.9, 0.3)]) * 0.4
    return room(r, mix(suck(r, 0.12, 200, 1500, 1.0) * 1.2, charge(r, 0.13, 90, 520) * 0.9, at(out, 0.12), at(after, 0.3)), "hangar", 0.18)


@sound("champions/coil_drag", "hit", 2)
def dragged_in(r):
    # Whoever he had magnetized leaves the deck and clanks home against the coils.
    return room(r, mix(charge(r, 0.22, 140, 900) * 0.8, arc(r, 0.35, 1.2) * 0.8, at(mix(drum(r, 0.9, 0.5), strike(r, "iron", 148, 0.7, 0.8, 0.8) * 0.6), 0.2)), "deck")


@sound("champions/coil_passive_chain_shock", "soft")
def shock(r):
    return room(r, mix(arc(r, 0.35, 0.8), strike(r, "steel", 520, 0.2, 0.8, 0.15) * 0.5, thump(0.12, 180, 80, 0.03) * 0.5), "deck")


@sound("champions/coil_fall", "land")
def fall(r):
    # The arc sputters, the knees go at 0.6 s, and the coil rings slide off and roll.
    rings = mix(*[at(mix(strike(r, "iron", 330 * r.uniform(0.9, 1.2), 0.5, 0.7, 0.7), strike(r, "steel", 720, 0.3, 0.7, 0.2) * 0.5), 0.86 + 0.09 * i + r.uniform(0, 0.03)) * (0.7 - 0.09 * i) for i in range(6)])
    d = 0.8
    return room(r, mix(arc(r, d, 1.0, [(0, 1), (0.4, 0.5), (d, 0)]) * slow(r, d, 12, 0, 1) * 0.8, charge(r, 0.7, 190, 34, [(0, 1), (0.7, 0)]) * 0.7, at(drum(r, 1.2, 0.8), 0.6) * 1.1, rings * 0.8), "deck")


@sound("bodies/coil_loop", "loop", 1, True)
def field(r):
    d = 6.6
    hum = lp(tone(np.full(n_of(d), 100.0), shape="saw"), 480) * slow(r, d, 1.2, 0.6, 1.0)
    return mix(hum, arc(r, d, 0.4, [(0, 1), (d, 1)]) * slow(r, d, 1.6, 0.0, 1.0) ** 3 * 0.45)
