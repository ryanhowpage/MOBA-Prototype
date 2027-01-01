"""Bloom: a greenhouse on a gardener's back. Leaves, bark, glass and spores."""
from build import sound
from studio import *

PLUM = [262.0, 294.0, 349.0, 392.0, 466.0, 523.0, 587.0]


def leaves(r, d, amp=None, rate=90):
    """Foliage pushing and brushing past itself."""
    return (scatter(r, d, rate, lambda q: bp(white(q, 0.05), q.uniform(900, 2500), q.uniform(3500, 7500)) * bell(0.05, 0.3, 1.5) * 1.3, None, 0.7)[:n_of(d)] + bp(pink(r, d), 700, 3000) * slow(r, d, 14, 0.1, 0.7) * 0.6) * line(d, *(amp or [(0, 0), (d * 0.4, 1), (d, 0)]))


def pip(r, f, d=0.5):
    """A seed-pod note: a wooden bar with breath in it."""
    return mix(strike(r, "wood", f, d, 0.5, 1.6), tone(np.full(n_of(d), f)) * decay(d, 0.16, 0.004) * 0.6, bp(white(r, 0.05), f * 2, f * 6) * decay(0.05, 0.012) * 0.4)


def vine(r, d, amp=None):
    """Bark and stems creaking as they grow."""
    return groan(r, d, glide(d, 34, 80), 1.0, amp or [(0, 0.3), (d * 0.7, 1), (d, 0)], (310, 720, 1500)) * 0.8


def spores(r, d=0.5, f=800):
    """A dry puff that hangs in the air."""
    return gas(r, d, line(d, (0, f * 1.8), (d, f)), 0.6, [(0, 0), (0.03, 1), (d * 0.4, 0.4), (d, 0)], 0.3)


@sound("attacks/bloom", "attack", 3)
def attack(r):
    return room(r, mix(spores(r, 0.22, 1000) * 0.9, pip(r, r.choice([349.0, 392.0]), 0.3) * 0.8, thump(0.14, 190, 90, 0.04) * 0.7), "tight")


@sound("champions/bloom_q")
def graft(r):
    # A cutting set in the ally: it takes, and three notes climb.
    notes = mix(*[at(pip(r, f, 0.7), 0.1 + 0.085 * i) for i, f in enumerate([349.0, 466.0, 587.0])])
    return room(r, mix(leaves(r, 0.45) * 0.8, vine(r, 0.3) * 0.5, notes, at(swell(r, 0.9, [349, 523], None, 1500), 0.12) * 0.5), "cave", 0.13)


@sound("champions/bloom_w")
def spore_cloud(r):
    # A deep bow, the dome tips and puffs; at 0.4 s the cloud opens and hangs for 3 s.
    d = 2.4
    cloud = (bp(pink(r, d), 260, 1500) * slow(r, d, 5, 0.4, 1.0) + bp(white(r, d), 2500, 6000) * slow(r, d, 9, 0.0, 0.35)) * line(d, (0, 0), (0.1, 1), (1.0, 0.6), (d, 0)) * 1.4
    pops = scatter(r, d, 13, lambda q: tone(glide(0.05, q.uniform(200, 420), q.uniform(420, 800))) * decay(0.05, 0.014, 0.004), [(0, 1), (d, 0.2)]) * 0.5
    return room(r, mix(leaves(r, 0.4) * 0.7, strike(r, "glass", 700, 0.3, 0.4, 0.2) * 0.35, spores(r, 0.35, 700) * 0.7, at(mix(spores(r, 0.7, 500) * 1.2, thump(0.35, 120, 50, 0.1), cloud, pops), 0.38)), "deck")


@sound("champions/bloom_open")
def graft_opens(r):
    # The bud lets go: a soft pop, petals brushing apart, and a warm chord over it.
    notes = mix(*[at(pip(r, f, 0.9), 0.04 + 0.05 * i) for i, f in enumerate([466.0, 587.0, 698.0, 932.0])])
    return room(r, mix(spores(r, 0.3, 900) * 0.8, tone(glide(0.12, 240, 520)) * decay(0.12, 0.03, 0.004) * 0.7, leaves(r, 0.4) * 0.6, notes, swell(r, 0.8, [233, 349, 466], None, 1600) * 0.5), "cave", 0.14)


@sound("champions/bloom_e")
def bark_weave(r):
    # The hedge breaks the deck from the middle out: stems first, then a wall of leaves.
    stems = mix(*[at(mix(vine(r, 0.24) * 1.0, strike(r, "wood", 150 + 26 * i, 0.22, 0.7, 0.8)), 0.02 + 0.06 * i) for i in range(5)])
    return room(r, mix(thump(0.3, 120, 50, 0.09) * 0.9, stems, at(leaves(r, 0.8, [(0, 0), (0.2, 1), (0.8, 0)], 170), 0.12) * 1.1, at(pip(r, 262.0, 0.7), 0.34) * 0.5), "deck")


@sound("champions/bloom_hedge_break")
def hedge_break(r):
    # Shot through: stems snap one after the other and the leaves come down.
    snaps = mix(*[at(strike(r, "wood", r.uniform(240, 520), 0.18, 0.9, 1.4), 0.05 * i + r.uniform(0, 0.03)) * (1.0 - 0.12 * i) for i in range(6)])
    return room(r, mix(snaps, thump(0.25, 140, 60, 0.07) * 0.8, at(leaves(r, 0.8, [(0, 1), (0.8, 0)], 140), 0.05) * 0.9), "deck")


@sound("champions/bloom_trampled")
def trampled(r):
    # A boot goes through the heart of the bed: a dull stamp, crushed stems, and the notes fall.
    fall = mix(*[at(pip(r, f, 0.5), 0.12 + 0.09 * i) for i, f in enumerate([523.0, 392.0, 262.0])])
    return room(r, mix(thump(0.4, 110, 42, 0.12) * 1.2, scatter(r, 0.4, 40, lambda q: strike(q, "wood", q.uniform(300, 700), 0.08, 0.6, 1.0)) * 0.5, leaves(r, 0.7, [(0, 1), (0.7, 0)]) * 0.9, fall * 0.7), "deck")


@sound("champions/bloom_r", "ult")
def verdant_ring(r):
    # The dome tips right down at 0.2 s and a garden comes up round everyone.
    d = 1.6
    grow = mix(*[at(pip(r, f, 0.9), 0.25 + 0.075 * i) * (0.5 + 0.05 * i) for i, f in enumerate(PLUM + [698.0, 784.0])])
    return room(r, mix(vine(r, 0.9) * 0.8, leaves(r, d, [(0, 0), (0.3, 1), (1.0, 0.7), (d, 0)], 170) * 1.1, at(mix(boom(r, 0.8, 105, 40, 0.2), spores(r, 0.6, 500)), 0.2) * 0.8, grow, at(swell(r, 1.8, [175, 262, 349, 523], None, 1700), 0.2) * 0.7), "cave", 0.2)


@sound("champions/bloom_passive_heal_near_target", "soft")
def pollinate(r):
    return room(r, mix(pip(r, 466.0, 0.4) * 0.7, at(pip(r, 698.0, 0.45), 0.07) * 0.6, leaves(r, 0.25) * 0.4), "tight")


@sound("champions/bloom_fall", "land")
def fall(r):
    # Knees at 0.6 s, then Bloom folds forward under the dome, which lands at 1.27 s and cracks.
    return room(r, mix(leaves(r, 0.9, [(0, 1), (0.9, 0.2)]) * 0.6, vine(r, 0.9) * 0.4, at(mix(thump(0.25, 130, 56, 0.07), cloth(r, 0.25)), 0.6) * 0.8,
                       at(mix(thump(0.4, 115, 44, 0.1) * 1.1, strike(r, "glass", 420, 0.8, 0.7, 0.4), cloth(r, 0.3, 1.4)), 1.27), at(shards(r, 0.5, [(0, 50), (0.5, 4)], 2400, None, 0.6, "glass"), 1.31) * 0.6, at(leaves(r, 0.8, [(0, 1), (0.8, 0)]), 1.29) * 0.6), "deck")
