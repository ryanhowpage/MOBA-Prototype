"""Crucible: a foundry worker. Heavy ladles, poured metal and a ring of glass."""
from build import sound
from studio import *


def ladle(r, size=1.0, d=0.8):
    """A thick iron bowl: half bell, half anvil."""
    return mix(strike(r, "bell", 174 / size, d, 0.6, 0.35), strike(r, "iron", 147 / size, d, 0.75, 0.5), thump(0.34, 132 / size, 46, 0.09, 1.7), smack(r, 0.05, 500, 5000, 0.009) * 0.7)


def pour(r, d, amp=None):
    """Molten metal: a thick, bubbling hiss."""
    glug = scatter(r, d, 26, lambda q: tone(glide(0.07, q.uniform(170, 330), q.uniform(330, 620))) * decay(0.07, 0.02, 0.006), None, 0.5)[:n_of(d)] * 0.7
    return (glug + fire(r, d, 0.8, None, 0.8) * 0.6 + bp(pink(r, d), 120, 520) * slow(r, d, 9, 0.4, 1.0) * 0.8) * line(d, *(amp or [(0, 0), (0.06, 1), (d * 0.7, 0.8), (d, 0)]))


def quench(r, d, amp=None):
    """White-hot metal meeting something cold."""
    return mix(gas(r, d, line(d, (0, 4600), (d, 1700)), 0.7, amp or [(0, 1), (d * 0.3, 0.5), (d, 0)], 0.6), scatter(r, d, 60, lambda q: bp(white(q, 0.02), 1500, 8000) * decay(0.02, 0.003), [(0, 1), (d, 0)])[:n_of(d)] * 0.6)


GLASS = [622, 784, 932, 1245]


def ring(r, d, amp=None):
    """The violet glass that circles her waist."""
    return shimmer(r, d, GLASS, amp, 16)


@sound("attacks/crucible", "attack", 3)
def attack(r):
    return room(r, mix(whoosh(r, 0.14, 120, 520, 0.8) * 0.6, at(ladle(r, 0.6, 0.4), 0.035) * 0.7, at(quench(r, 0.36), 0.04) * 1.0, at(pour(r, 0.2, [(0, 1), (0.2, 0)]), 0.05) * 0.4), "deck")


@sound("champions/crucible_q")
def sweep(r):
    # Both ladles tip as one: a long pour that slaps down at 0.25 s and spits.
    return room(r, mix(whoosh(r, 0.3, 160, 760, 0.5, 0.9, 0.6) * 0.7, strike(r, "bell", 262, 0.7, 0.6, 0.4) * 0.45, pour(r, 1.3, [(0, 0), (0.12, 0.9), (0.6, 1), (1.3, 0)]) * 1.5, at(mix(thump(0.36, 140, 44, 0.1), quench(r, 0.9)), 0.25) * 0.7, at(ladle(r, 0.9, 0.5), 0.22) * 0.4), "deck")


@sound("champions/crucible_stopped", "land")
def dash_stopped(r):
    # They run into it: a wet slap of metal and a burst of steam.
    return room(r, mix(thump(0.3, 160, 50, 0.08) * 1.1, pour(r, 0.35, [(0, 1), (0.35, 0)]), quench(r, 0.6) * 0.8, strike(r, "plate", 233, 0.35, 0.7, 0.3) * 0.5), "deck")


@sound("champions/crucible_thrown", "land")
def ward_throws(r):
    # The ward goes off like a hammer on an anvil, and its glass breaks away.
    glass = mix(*[at(strike(r, "glass", float(f), 0.5, 0.7, 0.4), 0.03 + 0.02 * i) for i, f in enumerate(GLASS)])
    return room(r, mix(ladle(r, 0.8, 0.9), boom(r, 0.5, 130, 45, 0.12) * 0.8, glass * 0.7, at(whoosh(r, 0.3, 300, 1500, 0.2), 0.03) * 0.9), "deck")


@sound("champions/crucible_w")
def forge_ward(r):
    # The left ladle goes up and pours a ward down over the ally; it sets with a ring.
    return room(r, mix(ladle(r, 0.8, 0.4) * 0.45, at(pour(r, 0.7), 0.08) * 1.0, at(quench(r, 0.6), 0.5) * 0.5, at(mix(ladle(r, 0.9, 1.0), strike(r, "bell", 349, 1.2, 0.4, 0.6) * 0.6), 0.5) * 0.7, at(ring(r, 0.9), 0.2) * 0.7), "deck")


@sound("champions/crucible_e")
def quench_throw(r):
    # Hurled underhand at 0.1 s: a slosh, then a gob of metal roaring away.
    return room(r, mix(whoosh(r, 0.24, 130, 700, 0.5) * 0.9, at(ladle(r, 0.65, 0.3), 0.08) * 0.6, at(pour(r, 0.35, [(0, 1), (0.35, 0)]), 0.08) * 0.9, at(fire(r, 0.7, 0.9, [(0, 1), (0.7, 0)]) * 0.9, 0.1), at(whoosh(r, 0.55, 220, 1100, 0.2), 0.1) * 0.7), "deck")


@sound("champions/crucible_e_impact", "hit", 2)
def quench_hit(r):
    return room(r, mix(quench(r, 0.45) * 0.45, thump(0.3, 135, 48, 0.08) * 1.1, pour(r, 0.6, [(0, 1), (0.25, 0.8), (0.6, 0)]) * 1.3, ladle(r, 0.8, 0.5) * 0.6), "deck")


@sound("champions/crucible_r", "ult")
def crucible(r):
    # Down goes the ring and both ladles at 0.14 s, and the floor becomes a furnace for 4 s.
    d = 2.6
    glass = mix(*[at(strike(r, "glass", float(f), 0.9, 0.7, 0.5), 0.12 + 0.035 * i) for i, f in enumerate(GLASS[::-1])]) * 0.8
    return room(r, mix(ladle(r, 0.7, 0.3) * 0.3, at(mix(ladle(r, 1.4, 1.6), boom(r, 1.0, 95, 34, 0.25)), 0.14) * 1.1, glass, at(strike(r, "bell", 116, 2.2, 0.6, 1.2), 0.14) * 0.8,
                       at(pour(r, d, [(0, 0), (0.15, 1), (1.4, 0.7), (d, 0)]), 0.2) * 1.2), "hangar", 0.16)


@sound("champions/crucible_fall", "land")
def fall(r):
    # The grill dies, she goes down at 0.97 s, and the glass ring drops and wobbles flat.
    settle = mix(*[at(strike(r, "glass", GLASS[i % 4] * r.uniform(0.98, 1.02), 0.4, 0.6, 0.4), 1.12 + 0.42 * (1 - 0.8 ** i)) * 0.75 ** i for i in range(9)])
    return room(r, mix(fire(r, 0.97, 0.8, [(0, 1), (0.97, 0.1)]) * 0.5, at(mix(ladle(r, 1.2, 1.2), thump(0.5, 112, 42, 0.12)), 0.96) * 1.1, at(ladle(r, 0.85, 0.7), 1.15) * 0.5, settle * 0.7, at(quench(r, 0.9), 1.05) * 0.35), "deck")


@sound("bodies/crucible_loop", "loop", 1, True)
def furnace(r):
    d = 6.6
    return mix(fire(r, d, 0.6, None, 0.5), bp(pink(r, d), 90, 320) * slow(r, d, 1.5, 0.6, 1.0) * 0.8)
