"""Desert Queen, Corona's Deep Space skin: bronze horns, wind over sand, and a
sun disc that rings when it turns."""
from build import sound
from kits.skins._desert import *
from studio import *

NAME = "skins/corona_desert_queen_"
# Her fanfare: root, fifth, octave and the flat second above it.
A = 146.8


def disc(r, f=587, d=0.6, ring=0.35):
    """The gold sun: a thin struck plate that hums."""
    return mix(strike(r, "plate", f, d, 0.7, ring * 2.2), strike(r, "bell", f * 1.5, d, 0.5, ring * 0.5, 0.004) * 0.45)


@sound(NAME + "attack", "attack", 3)
def attack(r):
    k = r.uniform(0.95, 1.06)
    spin = np.maximum(0, np.sin(2 * math.pi * 26 * tt(0.26)))
    return room(r, mix(horn(r, A * 2 * k, 0.17, [(0, 0), (0.012, 1), (0.17, 0)], 1.4, 0.9) * 0.8, disc(r, 880 * k, 0.24, 0.12) * 0.6, whoosh(r, 0.26, 700, 2600, 0.3, 1.6, 0.2) * spin * 0.9, thud(0.13, 180, 85, 0.03) * 0.7), "tight")


@sound(NAME + "q")
def q(r):
    # The sand is poured, and at 0.4 s the sun opens in the floor.
    return short(room(r, mix(pour(r, 0.55, [(0, 0.4), (0.3, 1), (0.55, 0)], 2600), at(mix(disc(r, 392, 0.9, 0.5), horn(r, A, 0.9, [(0, 0), (0.05, 0.8), (0.9, 0)]) * 0.8, horn(r, A * 1.5, 0.9, [(0, 0), (0.08, 0.6), (0.9, 0)]) * 0.5, thud(0.3, 130, 50, 0.09)), 0.4), at(gust(r, 0.9, 300, 900, 0.3), 0.35) * 0.6), "deck"), 1.25)


@sound(NAME + "w")
def w(r):
    # Two notes as the disc goes up, then it starts to fall, humming lower.
    up = mix(horn(r, A, 0.24, [(0, 0), (0.02, 1), (0.24, 0)]), at(horn(r, A * 2, 0.5, [(0, 0), (0.03, 1), (0.5, 0)], 1.2), 0.17))
    down = tone(line(0.6, (0, 880), (0.6, 330))) * line(0.6, (0, 0), (0.55, 0.45), (0.6, 0)) + whoosh(r, 0.6, 300, 1600, 0.95, 1.2, 0.6)
    return short(room(r, mix(up, disc(r, 659, 0.7, 0.3) * 0.4, pour(r, 0.8, [(0, 0.5), (0.8, 0.1)], 3600) * 0.35, at(down, 0.42) * 0.7), "hangar", 0.16), 1.4)


@sound(NAME + "w_land", "land")
def w_land(r):
    return short(room(r, mix(burst(r, 0.8, 130, 40, 0.19), disc(r, 294, 1.0, 0.5) * 0.9, smack(r, 0.07, 400, 5000, 0.014) * 0.8, pour(r, 0.95, [(0, 1), (0.2, 0.7), (0.95, 0)], 2300, 1.3) * 1.1, horn(r, A, 0.5, [(0, 0), (0.02, 1), (0.5, 0)]) * 0.6), "hangar", 0.15), 1.3)


@sound(NAME + "w_stun", "soft")
def w_stun(r):
    # Sand closes over their feet, and one low horn holds.
    return room(r, mix(pour(r, 0.7, [(0, 1), (0.7, 0)], 1500), horn(r, A * 0.75, 0.8, [(0, 0), (0.05, 1), (0.8, 0)]), strike(r, "stone", 210, 0.2, 0.7, 2.0) * 0.6), "deck")


@sound(NAME + "e")
def e(r):
    # Gold rays open round her one by one under a held chord.
    rays = mix(*[at(disc(r, f, 0.5, 0.22), 0.04 * i) * 0.5 for i, f in enumerate((587, 659, 784, 880, 988, 1175))])
    chord = mix(*[at(horn(r, A * m, 1.0, [(0, 0), (0.12, 0.8), (1.0, 0)], 0.8), 0.03 * i) * a for i, (m, a) in enumerate(((1, 0.8), (1.5, 0.6), (2, 0.6), (2.67, 0.3)))])
    return short(room(r, mix(rays, chord, gust(r, 1.0, 260, 800, 0.35) * 0.7, thud(0.2, 150, 70, 0.05) * 0.5), "deck"), 1.1)


@sound(NAME + "r", "ult")
def ultimate(r):
    # Sunrise in 1.2 s: the horns climb over a drum of wind, sand drawn in.
    d = 1.24
    climb = mix(*[at(horn(r, A * m, 1.24 - t, [(0, 0), (0.05, 0.6), (1.16 - t, 1), (1.24 - t, 0)], 1.1), t) * a for m, t, a in ((0.5, 0.0, 0.9), (1, 0.0, 0.8), (1.5, 0.35, 0.8), (2, 0.65, 0.8), (3, 0.90, 0.6))])
    drums = mix(*[at(thud(0.3, 118 + 8 * i, 46, 0.08), t) * (0.6 + 0.08 * i) for i, t in enumerate((0.0, 0.35, 0.65, 0.90, 1.06))])
    return short(room(r, mix(climb, drums, suck(r, d, 200, 3000, 1.6) * 1.0, pour(r, d, [(0, 0.1), (1.1, 1), (d, 0)], 3400) * 0.5), "hangar", 0.16), 1.7)


@sound(NAME + "r_land", "ult_land")
def ultimate_land(r):
    # Daybreak: the whole fanfare at once and a wall of sand rolling out.
    d = 2.2
    wall = sweep_filter(pink(r, d), glide(d, 3000, 220, 0.5), 0.7, "lp") * decay(d, 0.5, 0.01) * 2.4
    fan = mix(*[horn(r, A * m, 1.5, [(0, 0), (0.02, 1), (0.6, 0.7), (1.5, 0)], 1.4) * a for m, a in ((0.5, 0.9), (1, 1.0), (1.5, 0.7), (2, 0.8), (3, 0.4))])
    return short(room(r, mix(burst(r, 1.5, 125, 28, 0.42) * 1.4, fan * 0.8, wall, disc(r, 196, 1.8, 0.7) * 0.6, at(pour(r, 1.7, [(0, 0), (0.15, 1), (1.7, 0)], 2600, 1.3), 0.05) * 0.7), "hangar", 0.24), 2.1)


@sound(NAME + "passive", "soft")
def afterglow(r):
    return room(r, mix(disc(r, 784, 0.7, 0.3) * 0.7, horn(r, A * 3, 0.3, [(0, 0), (0.02, 0.8), (0.3, 0)], 0.9) * 0.5, pour(r, 0.35, [(0, 0.8), (0.35, 0)], 4200) * 0.4), "deck")


@sound(NAME + "fall", "land")
def fall(r):
    # She sinks into the sand from the start, the headdress lands at 0.99 s and rolls to 1.36 s, and the dune closes over it from 1.17 s.
    crown = lambda f: mix(strike(r, "plate", f, 0.5, 0.8, 0.5), strike(r, "bell", f * 2.5, 0.5, 0.6, 0.16) * 0.4, thud(0.15, 160, 80, 0.04) * 0.7)
    return short(room(r, mix(horn(r, A, 1.1, [(0, 0.7), (0.3, 0.6), (1.1, 0)], 0.7, 1.0) * np.linspace(1, 0.4, n_of(1.1)) * 0.6, at(mix(thud(0.35, 122, 48, 0.09) * 0.4, cloth(r, 0.4, 1.0) * 1.2), 0.4) * 0.5, at(pour(r, 1.1, [(0, 0), (0.4, 1), (1.1, 0)], 2200), 0.1) * 0.6, *[at(crown(330 - 12 * i), t) * (0.9 - 0.25 * i) for i, t in enumerate((0.99, 1.2, 1.34))],
                       at(gust(r, 1.3, 260, 850, 0.45), 1.1) * 0.7, at(pour(r, 1.2, [(0, 0), (0.4, 1), (1.2, 0)], 2800), 1.15) * 0.8), "cave", 0.18), 2.3)
