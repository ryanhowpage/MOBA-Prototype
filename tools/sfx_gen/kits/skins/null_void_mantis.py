"""Void Mantis, Null's Deep Space skin: a shell's dry clicks, one fast slice,
and a slit that opens on nothing."""
from build import sound
from studio import *
from kits.skins._night import *

NAME = "skins/null_void_mantis_"


def slit(r, d=0.22, lo=1400, hi=7000):
    """The dark cut open: clean, thin, no tearing."""
    f = glide(d, lo, hi)
    return (sweep_filter(white(r, d), f, 5.0) * 1.6 + tone(f * 0.25) * 0.12) * line(d, (0, 0), (d * 0.2, 1), (d * 0.8, 0.7), (d, 0))


def nothing(r, d, f=61.7, amp=None):
    """What is behind it: a low hollow with an edge laptops can hear."""
    x = tone(np.full(n_of(d), float(f))) + 0.6 * tone(np.full(n_of(d), f * 1.5)) + 0.4 * tone(np.full(n_of(d), f * 5.04)) * slow(r, d, 5, 0.2, 1.0)
    return drive(x * 0.5 + bp(pink(r, d), 220, 620) * slow(r, d, 8, 0.1, 1.0) * 0.7, 1.4) * (line(d, *amp) if amp else bell(d, 0.3, 1.0))


def shell(r, n=5, gap=0.028, f=700, step=1.09):
    """Plates shutting one after another."""
    return mix(*[at(mix(click(r, f * step ** i * 1.6) * 0.8, strike(r, "plate", f * step ** i, 0.08, 0.9, 0.12) * 0.6), gap * i) for i in range(n)])


@sound(NAME + "attack", "attack", 3)
def attack(r):
    return room(r, mix(click(r, r.uniform(1500, 1900)) * 0.7, at(slice_(r, 0.14, 800, 6200, 0.08), 0.015) * 1.1, at(mix(thud(0.14, 190, 76, 0.036), smack(r, 0.03, 800, 6500, 0.006)), 0.05)), "tight")


@sound(NAME + "q")
def q(r):
    # Folded, sideways into nothing, and out of it on the other side.
    return room(r, mix(clicks(r, [0.0, 0.03], 1700) * 0.8, slit(r, 0.14), at(slit(r, 0.16)[::-1], 0.13) * 0.9, at(shell(r, 5, 0.03, 760), 0.16) * 1.0, at(mix(thud(0.22, 155, 56, 0.06), nothing(r, 0.4, 73, [(0, 1), (0.4, 0)]) * 0.7), 0.14)), "deck")


@sound(NAME + "w")
def w(r):
    # Both blades unfold, joint by joint, and are drawn across each other.
    draw = mix(strike(r, "steel", 1180, 0.6, 0.9, 0.35, 0.01) * 0.5, sweep_filter(white(r, 0.24), glide(0.24, 1800, 6500), 6.0) * line(0.24, (0, 0), (0.18, 1), (0.24, 0)) * 1.2)
    return room(r, mix(clicks(r, [0.0, 0.035, 0.065, 0.09], 1200, 1.1), at(draw, 0.07), at(slice_(r, 0.2), 0.12) * 0.7, at(nothing(r, 0.5, 73, [(0, 0.5), (0.1, 1), (0.5, 0)]), 0.05) * 0.6), "deck")


@sound(NAME + "w_impact", "hit", 2)
def w_impact(r):
    # In, and out the other side.
    return room(r, mix(slice_(r, 0.13, 900, 7000) * 1.1, thud(0.28, 168, 54, 0.075), smack(r, 0.05, 600, 7000, 0.010), at(slice_(r, 0.13, 1100, 7800), 0.06) * 0.8, at(slit(r, 0.2)[::-1], 0.1) * 0.5), "deck")


@sound(NAME + "e")
def e(r):
    # Two scythes from the sides, one cut between them.
    return room(r, mix(click(r, 1300) * 0.8, slice_(r, 0.24, 500, 5200, 0.15) * 1.3, at(slice_(r, 0.22, 600, 6200, 0.15), 0.035) * 0.9, at(mix(thud(0.26, 152, 52, 0.07), clicks(r, [0.0], 900)), 0.11), at(slit(r, 0.2, 2200, 7500), 0.1) * 0.6, at(nothing(r, 0.4, 82, [(0, 1), (0.4, 0)]), 0.08) * 0.5), "deck")


@sound(NAME + "e_band", "hit")
def e_band(r):
    return room(r, mix(slice_(r, 0.1, 1200, 8500, 0.14) * 1.1, smack(r, 0.04, 900, 8000, 0.008), strike(r, "steel", 1860, 0.2, 0.95, 0.14) * 0.5, thud(0.18, 195, 66, 0.045)), "tight")


@sound(NAME + "r", "ult")
def r_(r):
    d = 0.8
    return room(r, mix(clicks(r, [0.0, 0.025, 0.045], 1500, 0.9) * 0.9, at(mix(slice_(r, 0.32, 450, 6500, 0.3) * 1.4, burst(r, 0.55, 142, 44, 0.14), slit(r, 0.35, 900, 7000) * 0.7), 0.05), nothing(r, d, 55, [(0, 0), (0.08, 1), (d, 0)]) * 0.9), "hangar", 0.12)


@sound(NAME + "r_land", "land")
def r_land(r):
    # The ring of blades shuts like a trap at 0.15 s.
    trap = mix(shell(r, 7, 0.011, 640, 1.05) * 1.2, strike(r, "steel", 1320, 0.4, 0.95, 0.25) * 0.5, thud(0.35, 140, 44, 0.1), smack(r, 0.06, 500, 6500, 0.012))
    return room(r, mix(smack(r, 0.06, 300, 4500, 0.014), burst(r, 0.6, 128, 40, 0.15) * 0.9, at(trap, 0.15), at(nothing(r, 0.55, 49, [(0, 1), (0.55, 0)]), 0.05) * 0.8), "deck")


@sound(NAME + "r_recast", "ult")
def r_recast(r):
    return room(r, mix(clicks(r, [0.0, 0.02], 1800) * 0.8, at(mix(slice_(r, 0.26, 550, 7200, 0.25) * 1.4, burst(r, 0.4, 156, 50, 0.11)), 0.03), at(slice_(r, 0.2, 700, 7800), 0.09) * 0.7, nothing(r, 0.45, 65, [(0, 1), (0.45, 0)]) * 0.6), "deck")


@sound(NAME + "r_quick", "ult")
def r_quick(r):
    return room(r, mix(slice_(r, 0.13, 1500, 9000, 0.3) * 1.3, strike(r, "steel", 2093, 0.35, 1.0, 0.25, 0.01) * 0.5, burst(r, 0.32, 176, 58, 0.08), at(shell(r, 4, 0.016, 1100), 0.05) * 0.6), "deck")


@sound(NAME + "r_final", "ult_land")
def r_final(r):
    # Every blade folds in, faster and faster, and it is shut.
    times = [0.0, 0.11, 0.20, 0.275, 0.335, 0.385, 0.425, 0.455, 0.48]
    shut = mix(burst(r, 1.1, 122, 32, 0.32) * 1.4, shell(r, 6, 0.008, 420, 1.06) * 1.3, slice_(r, 0.2, 500, 6500, 0.3), smack(r, 0.09, 250, 6500, 0.018), nothing(r, 1.1, 46, [(0, 1), (1.1, 0)]) * 0.8)
    return room(r, mix(clicks(r, times, 800, 1.09) * 0.4, suck(r, 0.5, 130, 4200, 2.0) * 0.7, at(shut, 0.51)), "deck", 0.2)


@sound(NAME + "passive", "soft")
def passive(r):
    # The whole shell opens, and shuts again.
    return room(r, mix(shell(r, 4, 0.03, 900, 0.92) * 0.7, at(shell(r, 6, 0.024, 620, 1.1), 0.2) * 1.0, at(thud(0.16, 170, 74, 0.04), 0.33) * 0.8, slit(r, 0.3, 900, 3200) * 0.25), "deck")


@sound(NAME + "fall", "land")
def fall(r):
    # It rears up clicking, the shell splits at 0.6 s, and the halves land empty at 1.26 and 1.35 s.
    crack = mix(strike(r, "wood", 520, 0.2, 1.0, 1.2), ice_crack(r, 0.3, 900, 1.2, 9) * 0.5, smack(r, 0.05, 600, 6500, 0.010))
    half = lambda f: mix(strike(r, "plate", f, 0.3, 0.7, 0.35), strike(r, "wood", f * 1.9, 0.12, 0.8, 0.7) * 0.6, thud(0.26, 128, 56, 0.07) * 0.9)
    rock = mix(*[at(strike(r, "plate", 430 + 20 * i, 0.12, 0.5, 0.2), t) * a for i, (t, a) in enumerate(((0.0, 0.5), (0.13, 0.36), (0.22, 0.26), (0.28, 0.18)))])
    return room(r, mix(clicks(r, [0.0, 0.07, 0.13, 0.18, 0.22, 0.25, 0.28], 1400, 1.06) * 0.7, at(crack, 0.6), at(slit(r, 0.4, 3200, 1200), 0.62) * 0.4, at(half(330), 1.26), at(half(280), 1.35) * 1.1, at(rock, 1.46) * 0.9, at(nothing(r, 0.9, 55, [(0, 0), (0.2, 1), (0.9, 0)]), 0.75) * 0.5), "deck", 0.16)
