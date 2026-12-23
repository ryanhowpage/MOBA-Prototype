"""Lodestar: a navigation star. Small clear bells, always finding the same two notes: home."""
from build import sound
from studio import *

HOME = (659.3, 987.8)  # her call: the two notes every ability comes back to
SKY = [659.3, 740.0, 830.6, 987.8, 1108.7, 1318.5, 1480.0, 1661.2]


def star(r, f=987.8, d=1.0, soft=0.45):
    """A star lighting: a music-box tine with air round it."""
    tine = sum(tone(np.full(n_of(d), f * k)) * g * decay(d, d * t, 0.0015) for k, g, t in ((1, 1.0, 0.28), (2.0, 0.3, 0.2), (3.98, 0.22, 0.07), (6.3, 0.1, 0.03)))
    return mix(tine * 0.6, strike(r, "bell", f, d, soft, 0.25) * 0.35, strike(r, "wood", f * 0.5, 0.05, 0.5, 0.8) * 0.2)


def dust(r, d, amp=None, rate=34):
    """Starlight sifting down."""
    return scatter(r, d, rate, lambda q: strike(q, "steel", float(q.choice(SKY)) * 2, 0.22, 0.3, 0.12), amp or [(0, 0.3), (d * 0.4, 1), (d, 0.1)], 0.4) * 0.35


def call(r, d=1.0):
    return mix(star(r, HOME[0], d), at(star(r, HOME[1], d), 0.09) * 0.9)


def beam(r, d, amp=None):
    """The light itself: a breathy, held fifth."""
    a = amp or [(0, 0), (d * 0.3, 1), (d, 0)]
    return mix(swell(r, d, [329.6, 493.9, 659.3], a, 1900), bp(pink(r, d), 1200, 5000) * line(d, *a) * 0.25)


@sound("attacks/lodestar", "attack", 3)
def attack(r):
    return room(r, mix(whoosh(r, 0.14, 420, 1900, 0.35, 1.4, 0.3) * 0.7, star(r, r.choice([987.8, 1108.7, 1318.5]), 0.45) * 0.8, thump(0.12, 200, 100, 0.035) * 0.6), "deck")


@sound("attacks/hit_lodestar", "hit", 2)
def hit(r):
    return room(r, mix(star(r, r.choice([1318.5, 1480.0]), 0.35, 0.7), smack(r, 0.04, 600, 5000, 0.007) * 0.6, thump(0.11, 200, 95, 0.03) * 0.7), "tight")


@sound("champions/lodestar_q")
def starline(r):
    # Drawn like a bow and loosed at 0.045 s; it leaves a star behind every 0.05 s.
    draw_ = groan(r, 0.05, 160, 0.3, [(0, 0.3), (0.05, 1)], (420, 900, 1900)) * 0.6
    loose = mix(strike(r, "wood", 330, 0.12, 0.9, 1.0), whoosh(r, 0.4, 800, 3000, 0.12, 2.0, 0.3), thump(0.16, 200, 85, 0.05) * 0.8)
    path = mix(*[at(star(r, SKY[i], 0.5, 0.6) * (0.75 - 0.07 * i), 0.052 * i) for i in range(8)])
    return room(r, mix(draw_, at(loose, 0.042), at(path, 0.045)), "deck", 0.2)


@sound("champions/lodestar_q_impact", "hit", 2)
def starline_hit(r):
    return room(r, mix(star(r, 1318.5, 0.6, 0.9), star(r, 659.3, 0.7, 0.8) * 0.7, smack(r, 0.05, 500, 6000, 0.01), thump(0.2, 170, 68, 0.055), at(dust(r, 0.3, [(0, 1), (0.3, 0.1)], 60), 0.02) * 0.7), "tight")


@sound("champions/lodestar_w")
def guiding_link(r):
    # Her hand reaches out: her two notes, and the same two back from the ally; beads run down the line.
    d = 1.0
    line_ = tone(np.full(n_of(d), 164.8), shape="saw") + tone(np.full(n_of(d), 165.6), shape="saw")
    line_ = sweep_filter(line_, 700 + 400 * tone(np.full(n_of(d), 7.0)), 3.0) * line(d, (0, 0), (0.12, 1), (d, 0)) * 0.5
    return room(r, mix(call(r, 0.8), at(call(r, 1.0), 0.3) * 0.55, line_, at(dust(r, 0.6), 0.1) * 0.6, whoosh(r, 0.3, 380, 1500, 0.5, 1.2, 0.4) * 0.5), "cave", 0.2)


@sound("champions/lodestar_e")
def polaris_ward(r):
    # A star comes down and lands at 0.22 s; seven more light round the ally and are joined up.
    down = sweep_filter(white(r, 0.22), glide(0.22, 5200, 1100), 3.0) * np.linspace(0.1, 1, n_of(0.22)) ** 1.5 * 0.9
    ring = mix(*[at(star(r, f, 0.7) * 0.45, 0.14 + 0.03 * i) for i, f in enumerate(SKY[:7])])
    return room(r, mix(down, star(r, 1975.5, 0.3) * 0.5, at(mix(star(r, HOME[0], 1.2), star(r, HOME[1], 1.2) * 0.8, thump(0.25, 160, 70, 0.08), strike(r, "plate", 330, 0.3, 0.5, 0.3) * 0.4), 0.21), ring, at(beam(r, 0.9), 0.2) * 0.7), "cave", 0.18)


@sound("champions/lodestar_r", "ult")
def north_star(r):
    # She lifts the star off her shoulders and pushes it up and out at 0.13 s; it climbs, and hangs there.
    d = 2.6
    climb = mix(*[at(star(r, f, 0.9) * (0.45 + 0.05 * i), 0.1 + 0.055 * i) for i, f in enumerate(SKY)])
    hang = mix(star(r, HOME[0] / 2, 2.0, 0.7), star(r, HOME[0], 2.0) * 0.9, star(r, HOME[1], 2.0) * 0.8, star(r, 1318.5, 1.8) * 0.5, boom(r, 0.9, 98, 42, 0.2) * 0.7)
    chord = swell(r, d, [82.4, 164.8, 246.9, 329.6, 493.9], [(0, 0), (0.55, 1), (1.3, 0.6), (d, 0)], 1500)
    return room(r, mix(whoosh(r, 0.5, 200, 1500, 0.75, 1.1, 0.6) * 0.9, climb, at(hang, 0.55), at(chord, 0.05) * 1.0, at(dust(r, 1.6), 0.5) * 0.8), "hangar", 0.22)


@sound("champions/lodestar_r_stun", "land")
def north_star_out(r):
    # The star goes out over whoever is still under it.
    return room(r, mix(boom(r, 1.0, 120, 38, 0.24) * 1.1, smack(r, 0.08, 400, 6000, 0.018), star(r, HOME[0], 1.4, 1.0), star(r, HOME[1], 1.4, 1.0) * 0.8, star(r, 1318.5, 1.0, 1.0) * 0.6, at(dust(r, 0.8, [(0, 1), (0.8, 0.1)], 70), 0.03) * 0.8), "hangar", 0.2)


@sound("champions/lodestar_fall", "land")
def fall(r):
    # Her star slows down, she kneels at 0.6 s and lies down at 1.25 s; the plumb bob knocks once.
    slow_ = mix(*[at(star(r, f, 0.8) * 0.45, t) for f, t in ((1318.5, 0.02), (987.8, 0.2), (830.6, 0.45), (659.3, 0.8))])
    down = mix(strike(r, "plate", 175, 0.6, 0.6, 0.5), thump(0.4, 125, 48, 0.11), cloth(r, 0.35, 0.9) * 0.7)
    return room(r, mix(slow_, at(mix(strike(r, "plate", 260, 0.25, 0.6, 0.3), cloth(r, 0.3, 0.8)), 0.58) * 0.45, at(down, 1.22), at(star(r, HOME[0] / 2, 1.2, 0.8), 1.3) * 0.5, at(strike(r, "steel", 880, 0.4, 0.8, 0.3), 1.42) * 0.3), "cave", 0.18)
