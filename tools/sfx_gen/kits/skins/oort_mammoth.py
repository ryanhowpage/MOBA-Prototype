"""Mammoth (Oort): slow heavy feet in packed snow, tusks knocking, and a long low call."""
from build import sound
from kits.skins._hills import *
from studio import *


def foot(r, size=1.0, d=0.4):
    """Several tons put down with care."""
    return mix(thump(d, 120 / size, 44, 0.1) * 1.3, snow(r, 0.26, None, 260, 850) * 0.9, bp(pink(r, 0.12), 120, 600) * decay(0.12, 0.035) * 1.4)


def tusk(r, f=310, d=0.35):
    """Old ivory: between bone and wood, with a short hollow note."""
    return mix(strike(r, "wood", f, d, 0.75, 2.0), strike(r, "stone", f * 1.62, d * 0.6, 0.8, 1.0) * 0.6, tick(r, f * 4.2, 0.05) * 0.3)


def ball(r, f=1.0):
    """A packed snowball coming apart."""
    return mix(snow(r, 0.3, None, 300, 1000 * f) * 1.3, bp(white(r, 0.05), 400, 4200) * decay(0.05, 0.012, 0.001) * 1.4, thump(0.2, 170 * f, 70, 0.05) * 0.9)


def drums(r, times, f=110):
    """Skin drums a long way back in a cave."""
    return mix(*[at(mix(thump(0.35, f * k * 1.3, f * k * 0.8, 0.1), bp(pink(r, 0.08), 250, 1300) * decay(0.08, 0.02) * 0.8), t) * a for t, k, a in times])


@sound("skins/oort_mammoth_attack", "attack", 3)
def attack(r):
    return cut(room(r, mix(whoosh(r, 0.2, 180, 800, 0.45, 1.0, 0.8) * 0.8, tusk(r, r.uniform(280, 330), 0.2) * 0.6, snow(r, 0.16, None, 240) * 0.9, thump(0.16, 150, 72, 0.04) * 0.6), "deck"), 0.42, 0.1)


@sound("skins/oort_mammoth_hit", "hit", 2)
def hit(r):
    return room(r, ball(r, r.uniform(0.95, 1.1)), "tight")


@sound("skins/oort_mammoth_q")
def throw(r):
    # A puff down the trunk, and a snowball the size of a chair goes tumbling off.
    d = 0.6
    puff = call(r, 0.32, 150, 230, [(0, 0), (0.04, 1), (0.32, 0)])
    tumble = whoosh(r, d, 200, 950, 0.22, 1.2, 0.9) * (0.5 + 0.5 * tone(np.full(n_of(d), 9.0)))
    return room(r, mix(puff * 0.7, snow(r, 0.16, None, 280) * 1.0, at(thump(0.25, 150, 60, 0.06), 0.04) * 1.0, at(tumble, 0.03) * 1.2, at(snow(r, 0.45, [(0, 0.8), (0.45, 0)], 120), 0.08) * 0.6), "deck")


@sound("skins/oort_mammoth_q_impact", "hit", 2)
def throw_hit(r):
    return room(r, mix(ball(r, 0.8) * 1.3, thump(0.36, 135, 44, 0.1) * 1.1, at(snow(r, 0.35, None, 160, 700), 0.1) * 0.7), "deck")


@sound("skins/oort_mammoth_w")
def lend(r):
    # Three painted slabs swing off her and away, and a soft low call sends them.
    go = mix(*[at(mix(tusk(r, 250 * 1.13 ** i, 0.3), clack(r, 330 * 1.13 ** i, 0.3, 1.6) * 0.7, whoosh(r, 0.28, 200, 800, 0.4, 1.2, 0.8) * 0.6), 0.05 + 0.11 * i) * (1.0 - 0.13 * i) for i in range(3)])
    return cut(room(r, mix(call(r, 0.8, 98, 131) * 0.6, go, drums(r, [(0.05, 1.0, 0.7), (0.38, 1.33, 0.6)]) * 0.8, cloth(r, 0.25, 1.4) * 0.4), "cave", 0.16), 1.0, 0.25)


@sound("skins/oort_mammoth_e")
def slide(r):
    # Two steps to get going, and then nothing stops her.
    d = 0.7
    glide_ = bp(pink(r, d), 260, 2400) * slow(r, d, 24, 0.45, 1.0) * line(d, (0, 0), (0.15, 1), (d, 0)) * 1.6
    return cut(room(r, mix(foot(r, 0.9) * 0.9, at(foot(r), 0.13) * 0.8, at(glide_, 0.12) * 1.0, at(snow(r, 0.7, [(0, 0.4), (0.2, 1), (0.7, 0)], 260, 1000), 0.12) * 1.2, whoosh(r, 0.55, 150, 700, 0.4) * 0.7), "deck"), 0.9, 0.23)


@sound("skins/oort_mammoth_r", "ult")
def herd(r):
    # Her call, the whole herd's answer, and their feet all the way round the ring.
    d = 2.5
    mine = call(r, 1.2, 98, 156, [(0, 0), (0.08, 1), (0.7, 0.9), (1.2, 0)])
    rest = mix(call(r, 1.3, 82, 123), at(call(r, 1.2, 117, 175), 0.12) * 0.7, at(call(r, 1.1, 73, 110), 0.28) * 0.8)
    feet = mix(*[at(foot(r, 1.0 + 0.04 * (i % 3), 0.35), 0.22 + 0.09 * i) * (1.0 - 0.05 * i) for i in range(9)])
    wave = snow(r, 1.2, [(0, 0), (0.12, 1), (1.2, 0)], 280, 800)
    return cut(room(r, mix(mine * 1.0, at(rest, 0.85) * 0.55, feet * 0.9, at(wave, 0.1) * 0.9, at(boom(r, 0.9, 105, 36, 0.24), 0.08) * 0.8, drums(r, [(0.1, 1, 1), (0.42, 1, 0.8), (0.58, 1.33, 0.7), (0.9, 1, 0.8), (1.22, 1, 0.6), (1.38, 1.33, 0.5)]) * 0.8), "cave", 0.24), 2.2, 0.4)


@sound("skins/oort_mammoth_passive_belt_break", "soft", 2)
def slab_breaks(r):
    return cut(room(r, mix(rock_crack(r, 1.0, 0.35), snow(r, 0.25) * 0.7, at(stones_fall(r, 0.35, None, 700), 0.05) * 0.5), "deck"), 0.45, 0.11)


@sound("skins/oort_mammoth_passive_belt_grow", "soft")
def slabs_grow(r):
    return room(r, mix(*[at(mix(tusk(r, 260 * 1.09 ** i, 0.22), clack(r, 340 * 1.09 ** i, 0.22, 1.4) * 0.6), 0.05 * i) * (0.6 + 0.07 * i) for i in range(6)], drums(r, [(0, 1, 0.7), (0.25, 1.33, 0.8)])), "deck")


@sound("skins/oort_mammoth_passive_belt_lend", "soft")
def slabs_lend(r):
    return room(r, mix(*[at(mix(clack(r, f, 0.3, 1.6), tusk(r, f * 0.8, 0.2) * 0.5), 0.08 * i) for i, f in enumerate((370, 330, 294))], at(snow(r, 0.25), 0.16) * 0.5), "deck")


@sound("skins/oort_mammoth_fall", "land")
def fall(r):
    # Knees at 0.42 s, she sits at 0.78 s, the tusks touch the floor at 1.05 s, and the snow closes over her until 1.45 s.
    sit = mix(thump(0.55, 115, 40, 0.14) * 1.4, snow(r, 0.5, None, 280, 800) * 1.1, cloth(r, 0.35, 1.8) * 0.7)
    drift = mix(snow(r, 0.7, [(0, 0), (0.06, 1), (0.7, 0)], 320, 1000) * 1.2, thump(0.35, 125, 50, 0.1) * 0.8, bp(pink(r, 0.6), 140, 700) * decay(0.6, 0.12, 0.02) * 1.3)
    return cut(room(r, mix(at(foot(r, 1.1), 0.42) * 0.3, at(groan(r, 0.5, glide(0.5, 60, 38), 0.6, None, (180, 420, 900)), 0.2) * 0.4, at(sit, 0.78), at(tusk(r, 240, 0.3), 1.05) * 0.6, at(drift, 1.12)), "cave", 0.15), 1.75, 0.4)


@sound("skins/oort_mammoth_death")
def last_call(r):
    # The long low call, going down, with nobody left to answer it but the cave.
    d = 1.35
    return cut(room(r, mix(call(r, d, 139, 147, [(0, 0), (0.07, 1), (0.7, 0.7), (d, 0)]), at(lp(call(r, 0.9, 110, 117), 700), 0.55) * 0.4, bp(pink(r, d), 250, 900) * bell(d, 0.4, 0.8) * 0.4), "cave", 0.3), 1.45, 0.36)
