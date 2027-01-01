"""Cordon: a riot shield, a tether reel, and hard light that locks together tile by tile."""
from build import sound
from studio import *

HOLD = [146.8, 220.0, 293.7]  # the low, steady chord of a wall that is standing


def tile(r, f=620, d=0.3):
    """One hard-light tile clicking into its place: solid, with a small clear ring."""
    return mix(strike(r, "glass", f, d, 0.8, 0.22), strike(r, "stone", f * 0.52, 0.1, 0.9, 1.4) * 0.8, thump(0.07, 260, 130, 0.018) * 0.4)


def lock(r, n, gap, f=520, step=1.05, first=0.0):
    """A row of tiles closing, one after the other."""
    return mix(*[at(tile(r, f * step ** i) * (0.6 + 0.4 * i / n), first + gap * i + r.uniform(0, 0.004)) for i in range(n)])


def hold(r, d, amp=None):
    """The wall humming under load."""
    return mix(swell(r, d, HOLD, amp, 1100), swell(r, d, [f * 4 for f in HOLD[:2]], amp, 3200) * 0.18)


def shield(r, f=165, d=0.6):
    """The riot shield itself: a thick, damped slab."""
    return mix(strike(r, "plate", f, d, 0.7, 0.5), strike(r, "wood", f * 1.7, 0.2, 0.6, 1.6) * 0.5, thump(0.28, 145, 55, 0.08), smack(r, 0.05, 400, 4500, 0.009) * 0.6)


def reel(r, d, rate=60, amp=None):
    """The tether reel's pawl running."""
    return scatter(r, d, rate, lambda q: strike(q, "steel", 1350 * q.uniform(0.96, 1.04), 0.03, 0.8, 0.06), amp, 0.3) * 0.5


@sound("attacks/cordon", "attack", 3)
def attack(r):
    # The shield bashes forward.
    return room(r, mix(whoosh(r, 0.12, 130, 520, 0.8) * 0.6, at(mix(shield(r, 178, 0.35) * 1.1, tile(r, 740, 0.2) * 0.4), 0.03)), "deck")


@sound("champions/cordon_q")
def drag_line(r):
    # The cuff is forged at the fist, whipped out at 0.05 s, and the reel hauls back from 0.16 s.
    out = mix(whoosh(r, 0.2, 380, 1900, 0.4, 1.4, 0.3), reel(r, 0.16, 110) * 0.8)
    haul = mix(groan(r, 0.32, glide(0.32, 60, 120), 0.4, [(0, 0), (0.04, 1), (0.32, 0)], (260, 560, 1250)) * 0.8, reel(r, 0.34, [(0, 30), (0.34, 60)]) * 0.9)
    return room(r, mix(lock(r, 5, 0.011, 700, 1.07) * 0.8, at(out, 0.045), at(strike(r, "steel", 262, 0.5, 0.8, 0.35), 0.16) * 0.6, at(haul, 0.17), hold(r, 0.6) * 0.3), "deck")


@sound("champions/cordon_q_impact", "hit", 2)
def cuff_shut(r):
    return room(r, mix(lock(r, 6, 0.012, 560, 1.06) * 0.8, at(mix(strike(r, "iron", 240, 0.4, 0.8, 0.3), thump(0.24, 160, 60, 0.06)), 0.07), at(hold(r, 0.35), 0.06) * 0.35), "tight")


@sound("champions/cordon_yank")
def yanked_back(r):
    # The line goes taut with a crack, and the reel hauls them the whole way.
    haul = mix(groan(r, 0.3, glide(0.3, 70, 150), 0.4, [(0, 0), (0.03, 1), (0.3, 0)], (260, 560, 1250)), reel(r, 0.32, [(0, 60), (0.32, 95)]))
    return room(r, mix(strike(r, "steel", 330, 0.4, 0.9, 0.3), smack(r, 0.05, 700, 7000, 0.01), at(haul, 0.03) * 0.9, at(thump(0.22, 170, 60, 0.06), 0.3)), "deck")


@sound("champions/cordon_snap", "soft")
def line_snaps(r):
    # It parts under load: one high ping, and the loose end whips back.
    return room(r, mix(strike(r, "steel", 880, 0.5, 0.95, 0.4), at(whoosh(r, 0.22, 900, 3200, 0.3, 1.0, 0.3), 0.03) * 0.8, at(lock(r, 4, 0.05, 700, 0.9), 0.08) * 0.4), "deck")


@sound("champions/cordon_crossed", "land")
def edge_crossed(r):
    # Five panels slam up in their face.
    return room(r, mix(lock(r, 5, 0.018, 392, 1.1), strike(r, "iron", 196, 0.45, 0.85, 0.3), thump(0.3, 180, 52, 0.08) * 1.1, at(shield(r, 220, 0.4), 0.04) * 0.6), "deck")


@sound("champions/cordon_w")
def barrier(r):
    # The shield swings out wide and nine panels slide in from every side.
    slide = mix(*[at(whoosh(r, 0.09, 500, 2200, 0.8, 1.6, 0.2) * 0.35, 0.03 + 0.015 * i) for i in range(6)])
    return room(r, mix(whoosh(r, 0.2, 140, 640, 0.6) * 0.6, slide, lock(r, 9, 0.021, 392, 1.065, 0.05) * 0.9, at(shield(r, 147, 0.7), 0.24) * 0.9, at(hold(r, 1.0, [(0, 0), (0.05, 1), (0.5, 0.6), (1.0, 0)]), 0.22) * 0.75), "deck")


@sound("champions/cordon_e")
def stand_firm(r):
    # The shield is stamped down at 0.1 s; the rim is closed by 0.3 s, the soonest the wall can come up
    # (0.6 s without Quick Response), and then only a low hold is left.
    load = groan(r, 0.4, glide(0.4, 34, 70), 0.5, [(0, 0), (0.18, 1), (0.4, 0)], (150, 330, 720)) * 0.7
    return room(r, mix(whoosh(r, 0.11, 150, 560, 0.8) * 0.5, at(mix(shield(r, 118, 0.8) * 1.2, rubble(r, 0.25, 380) * 0.4), 0.09), lock(r, 11, 0.018, 415, 1.05, 0.11) * 0.75, at(load, 0.08), at(hold(r, 0.6, [(0, 0), (0.15, 1), (0.6, 0)]), 0.1) * 0.5), "deck")


@sound("champions/cordon_e_land", "land")
def stand_firm_land(r):
    # The whole wall slams up at once, posts driven through the deck.
    posts = mix(*[at(mix(strike(r, "stone", 260 * r.uniform(0.8, 1.3), 0.12, 0.9, 1.5), tile(r, 300 * r.uniform(0.9, 1.3))), 0.004 * i + r.uniform(0, 0.03)) for i in range(9)])
    return room(r, mix(boom(r, 0.8, 110, 40, 0.18), shield(r, 98, 0.9) * 1.1, posts * 0.45, at(hold(r, 1.1, [(0, 1), (0.4, 0.6), (1.1, 0)]), 0.01) * 0.8), "hangar", 0.17)


@sound("champions/cordon_r", "ult")
def bastion(r):
    # Heaved overhead by 0.24 s; a dome closes over everyone and stays.
    d = 2.2
    heave = mix(whoosh(r, 0.3, 110, 540, 0.75) * 0.9, groan(r, 0.25, glide(0.25, 50, 90), 0.4, None, (170, 360, 800)) * 0.5)
    dome = mix(lock(r, 11, 0.026, 294, 1.075, 0.05), lock(r, 11, 0.026, 392, 1.07, 0.065) * 0.6)
    order = swell(r, d, [73.4, 146.8, 220.0, 293.7, 440.0], [(0, 0), (0.12, 1), (0.9, 0.7), (d, 0)], 1500)
    return room(r, mix(heave, dome * 1.5, at(mix(shield(r, 110, 1.1), boom(r, 0.9, 95, 38, 0.2) * 0.8, strike(r, "bell", 293.7, 1.8, 0.5, 0.6) * 0.45), 0.3), at(order, 0.24) * 0.55, at(lock(r, 8, 0.075, 587, 1.06), 0.55) * 0.5), "hangar", 0.18)


@sound("champions/cordon_passive", "soft")
def sworn_guard(r):
    return room(r, mix(lock(r, 7, 0.024, 440, 1.08) * 0.8, at(hold(r, 0.6), 0.08) * 0.6), "deck")


@sound("champions/cordon_fall", "land")
def fall(r):
    # The knees go at 0.55 s, the shield lands flat on its face at 1.0 s, he slumps after it at 1.3 s, and the light goes out tile by tile.
    out = mix(*[at(tile(r, 900 * 0.92 ** i, 0.2) * (0.5 - 0.04 * i), 0.12 + 0.085 * i + r.uniform(0, 0.03)) for i in range(9)])
    slab = mix(shield(r, 118, 1.0), thump(0.45, 120, 42, 0.12) * 0.5, strike(r, "plate", 390, 0.6, 0.8, 0.45) * 0.8, strike(r, "iron", 250, 0.7, 0.7, 0.35) * 0.5)
    return room(r, mix(hold(r, 0.8, [(0, 0.8), (0.8, 0)]) * 0.45, out * 0.55, at(mix(shield(r, 210, 0.3), cloth(r, 0.2, 1.0) * 0.5), 0.55) * 0.5, at(slab, 1.0) * 1.5, at(shield(r, 100, 0.5), 1.17) * 0.3, at(mix(thump(0.35, 115, 45, 0.09), cloth(r, 0.3, 1.2)), 1.3) * 0.9), "deck")
