"""Rewound (Retrograde): clock ticks and glass played backward, and a chord
that ends on its first note. A wreck has one note of it left (form 1), the
mended man two or three (form 2), the new one the whole chord (form 3). Slots
and timing are Retrograde's own (kits/retrograde.py)."""
from build import sound
from studio import *
from kits.skins._burning import fit
from kits.skins._myths import grows
from kits.retrograde import back, tock, step

ID = "skins/retrograde_rewound_"

## The chord from its top note to its first.
CHORD = {1: [262.0], 2: [392.0, 329.6, 262.0], 3: [784.0, 523.3, 392.0, 329.6, 262.0]}


def tick(r, k, f=1500, a=1.0):
    """A tick backward: the ring first, then the knock. Form 1's movement is loose."""
    x = back(mix(tock(r, f, 1.0), strike(r, "steel", f * 1.8, 0.09, 0.9, 0.12) * 0.4), 0.003) * a
    return x if k > 1 else mix(x, at(strike(r, "plate", 700 * r.uniform(0.9, 1.1), 0.06, 0.8, 0.15) * 0.35 * a, 0.03))


def mend(r, d, k, f=2300):
    """Glass that was in pieces and isn't any more: the tinkle comes first and
    gathers, and the crack is last."""
    fall_ = shards(r, d, [(0, 80), (d, 8 + 5 * k)], f, [(0, 1), (d, 0.15)], 0.5 + 0.12 * k, "glass")
    return back(mix(smack(r, 0.06, 1400, 8500, 0.01) * 0.7, strike(r, "glass", f * 0.55, min(d, 0.4), 0.9, 0.25) * 0.6, fall_ * 1.1))[:n_of(d)]


def chord(r, k, gap=0.07, d=0.9, a=1.0):
    """The chord run from its last note to its first. The first note stays."""
    notes = CHORD[k]
    out = []
    for i, f in enumerate(notes):
        last = i == len(notes) - 1
        mat = "plate" if k == 1 else "bell"
        out.append(at(strike(r, mat, f * (1 if k > 1 else 0.985), d if last else gap * 2.5, 0.6, 0.55 if last else 0.18) * (1.0 if last else 0.6), gap * i))
    return mix(*out) * a


def reach(k, gap):
    """When the chord's first note sounds."""
    return gap * (len(CHORD[k]) - 1)


@grows(ID + "attack", "attack", 2, (1, 3))
def attack(r, k):
    # Swung from its end to its start: the hit's own echo comes ahead of it.
    f = r.uniform(0.96, 1.05)
    return fit(room(r, mix(back(strike(r, "steel", 1180 * f, 0.09, 0.9, 0.25)) * 0.6, whoosh(r, 0.16, 600, 3000, 0.7, 1.6, 0.3) * 0.8, at(mix(tock(r, 1500 * f, 0.9), thud(0.13, 225, 100, 0.032), strike(r, "plate" if k == 1 else "bell", 523 * f, 0.2, 0.8, 0.12) * 0.4), 0.06)), "tight"), 0.29)


@grows(ID + "q")
def return_path(r, k):
    # Its pieces jump back into a ring by 0.12 s, and it goes.
    d = 0.55
    f = glide(d, 780, 520) * (1 if k > 1 else 0.96)
    turn = 0.62 + 0.38 * np.sin(2 * math.pi * np.cumsum(glide(d, 16, 26)) / SR)
    hum = (tone(f) + tone(f * (1.5 if k == 3 else 1.47)) * 0.5 + tone(f * 2.01) * 0.3) * 0.3 + sweep_filter(pink(r, d), f * 3.2, 1.6) * 1.4
    go = mix(hum * turn * line(d, (0, 0.4), (0.05, 1), (d, 0)) * 1.2, strike(r, "plate" if k == 1 else "bell", CHORD[k][0], 0.4, 0.8, 0.25) * 0.4, thud(0.14, 230, 105, 0.035), whoosh(r, 0.3, 600, 3400, 0.15, 1.8, 0.2) * 0.7)
    return fit(room(r, mix(mend(r, 0.13, k), at(go, 0.11), at(tick(r, k, 1500, 0.6), 0.3) * (1 if k == 1 else 0.6)), "deck"), 0.68)


@sound(ID + "turn")
def ring_turns(r):
    d = 0.58
    f = glide(d, 470, 1040)
    turn = 0.62 + 0.38 * np.sin(2 * math.pi * np.cumsum(glide(d, 20, 44)) / SR)
    hum = ((tone(f) + tone(f * 1.5) * 0.5) * 0.32 + sweep_filter(pink(r, d), f * 3.2, 1.6) * 1.4) * turn * line(d, (0, 0.1), (0.1, 0.8), (0.48, 1), (d, 0))
    return fit(room(r, mix(tick(r, 2, 1250, 0.8), mend(r, 0.5, 2) * 0.6, at(hum, 0.03) * 1.2), "deck"), 0.66)


@sound(ID + "q_impact", "hit", 2)
def ring_cuts(r):
    f = r.uniform(840, 940)
    fins = mix(*[at(strike(r, "steel", f * (1.2 - 0.07 * i), 0.14, 0.95, 0.22) * (0.4 + 0.17 * i), 0.022 * i) for i in range(4)])
    return fit(room(r, mix(back(strike(r, "glass", 1900, 0.06, 0.9, 0.2)) * 0.5, at(mix(fins, smack(r, 0.09, 500, 5200, 0.016) * 0.8), 0.02), at(thud(0.15, 215, 92, 0.038), 0.02)), "tight"), 0.3)


@grows(ID + "w")
def take_it_back(r, k):
    # Three seconds run past the wrong way, the break un-breaks at 0.42 s, and
    # the chord comes home.
    d = 0.42
    gasp = back(sweep_filter(white(r, d), glide(d, 900, 3400), 1.4) * decay(d, 0.13, 0.004)) * 1.2
    ticks = mix(*[at(tick(r, k, 1700 - 90 * i, 0.5 + 0.1 * i), t) for i, t in enumerate([0.0, 0.12, 0.215, 0.29, 0.345])])
    gap = 0.05
    start = d - reach(k, gap)
    return fit(room(r, mix(gasp * 0.8, mend(r, d, k) * 1.1, ticks * 0.8, at(chord(r, k, gap, 0.7), start) * 0.8, at(mix(tock(r, 1700, 1.0), thud(0.18, 200, 84, 0.045)), d)), "deck"), 0.95)


@sound(ID + "undo", -16.0)
def undo(r):
    return fit(room(r, mix(suck(r, 0.16, 500, 4200, 1.4), mend(r, 0.3, 1) * 0.8, at(tick(r, 1, 1300, 0.6), 0.2)), "tight"), 0.42)


@sound(ID + "e")
def cut_ahead(r):
    # The cut closes behind him: thin line, and the glass is whole at 0.17 s.
    cut_ = sweep_filter(white(r, 0.24), glide(0.24, 6800, 2600), 3.0) * line(0.24, (0, 0), (0.17, 1), (0.24, 0)) * 1.4
    return fit(room(r, mix(tick(r, 2, 2300, 0.9), at(mix(cut_, whoosh(r, 0.24, 500, 2600, 0.6, 1.6, 0.3) * 0.7), 0.02), mend(r, 0.18, 2) * 0.7, at(mix(tock(r, 2300, 1.1), strike(r, "steel", 1568, 0.26, 0.9, 0.3) * 0.4, thud(0.12, 210, 100, 0.03)), 0.17)), "tight"), 0.44)


@sound(ID + "e_impact", "hit", 2)
def cut_through(r):
    return fit(room(r, mix(back(strike(r, "steel", 1720 * r.uniform(0.96, 1.04), 0.07, 1.0, 0.25)) * 0.6, at(mix(smack(r, 0.08, 1200, 8000, 0.012), strike(r, "glass", 1300, 0.2, 1.0, 0.2) * 0.5, thud(0.13, 220, 100, 0.032)), 0.03)), "tight"), 0.3)


@grows(ID + "r", "ult")
def walk_it_back(r, k):
    # The dial puts itself together tooth by tooth; its hand is pulled back; it stops at 0.36 s.
    d = 0.36
    teeth = scatter(r, d, [(0, 20), (d, 70)], lambda q: tick(q, k, 1250 * q.uniform(0.96, 1.04), 0.8), [(0, 0.5), (d, 1)], 0.1)
    pull = groan(r, d, glide(d, 170, 62), 0.45, [(0, 0.3), (d, 1)], (480, 1040, 2200)) * (0.7 if k == 1 else 0.4)
    low = "plate" if k == 1 else "bell"
    stop = mix(strike(r, low, 131, 1.0, 0.8, 0.8), strike(r, "plate", 330, 0.3, 0.9, 0.3) * 0.5, thud(0.35, 170, 56, 0.09) * 1.1, tock(r, 1100, 1.1))
    return fit(room(r, mix(teeth * 0.8, pull, mend(r, d, k) * 0.9, at(stop * 1.3, d), at(chord(r, k, 0.09, 0.8), d + 0.05) * (0.5 + 0.2 * k)), "deck"), (1.0, 1.2, 1.45)[k - 1])


@sound(ID + "walk", "land")
def rewind(r):
    # A second of ticks and steps running back over themselves, slowing to a stop.
    d = 0.94
    times, t, gap = [], 0.0, 0.16
    while t < d:
        times.append(t)
        gap = max(0.045, gap * 0.8) if t < 0.5 else gap * 1.3
        t += gap
    ticks = mix(*[at(tick(r, 2, 1700 if i % 2 else 1350, 0.7), x) for i, x in enumerate(times)])
    air = sweep_filter(pink(r, d), 1900 * line(d, (0, 0.4), (0.15, 1.4), (0.7, 1.2), (d, 0.3)), 2.2) * 1.4 * line(d, (0, 0), (0.05, 1), (0.8, 0.8), (d, 0))
    steps = mix(*[at(back(step(r, 0.9)), x) for x in (0.05, 0.27, 0.49, 0.71)])
    stop = mix(tock(r, 1000, 1.4), strike(r, "plate", 300, 0.3, 0.9, 0.4) * 0.5, thud(0.28, 160, 58, 0.075), strike(r, "bell", 262, 0.4, 0.6, 0.2) * 0.5)
    return fit(room(r, mix(ticks * 0.9, air * 0.6, steps * 0.6, at(stop * 1.4, 0.97)), "deck"), 1.36)


@grows(ID + "passive", "soft", 1, (1, 3))
def retraced(r, k):
    return fit(room(r, mix(back(step(r, 0.8)), at(back(step(r, 1.1)), 0.13), mend(r, 0.25, k) * 0.7, at(mix(tick(r, k, 1500, 0.7), strike(r, "plate" if k == 1 else "bell", 523.3, 0.25, 0.7, 0.12) * 0.5), 0.24)), "tight"), 0.45)


@sound(ID + "fall", "land")
def fall(r):
    # He falls (0.55), the fall runs backward halfway (0.7 to 1.0), he stays there
    # a moment, and then he lies down: glass, and one last tick the right way round.
    def down(a):
        return mix(thud(0.35, 125, 48, 0.09) * 1.2, strike(r, "plate", 310, 0.25, 0.7, 0.35) * 0.6, cloth(r, 0.2, 0.8) * 0.5, shards(r, 0.3, [(0, 50), (0.3, 6)], 2100, None, 0.5, "glass") * 0.5) * a
    return fit(room(r, mix(tick(r, 1, 1500, 0.8), at(tick(r, 1, 1400, 0.6), 0.2), at(down(0.9), 0.45), at(back(down(0.9)), 0.68) * 0.8, at(down(1.1), 1.28), at(tock(r, 1250, 0.9), 1.68)), "deck"), 1.85, 0.1)
