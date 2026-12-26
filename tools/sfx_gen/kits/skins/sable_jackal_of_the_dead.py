"""Jackal Of The Dead, Sable's Deep Space skin: dry sand, a low temple drum
for every mark, gold scales, and one bell on Dead of Night."""
from build import sound
from studio import *

NAME = "skins/sable_jackal_of_the_dead_"


def sand(r, d, amp=None, f=3600, thick=1.0):
    """Dry sand running: a hiss made of grains, with a soft body under it."""
    amp = amp or [(0, 0), (d * 0.2, 1), (d, 0)]
    hiss = sweep_filter(white(r, d), f * slow(r, d, 7, 0.75, 1.25), 0.9) * slow(r, d, 26, 0.35, 1.0) * line(d, *amp)
    grains = scatter(r, d, 420, lambda q: bp(white(q, 0.004), 2600, 9000) * decay(0.004, 0.0009, 0.0001) * 2.2, amp, 0.6)[:n_of(d)]
    return hiss * 0.8 + grains * 0.5 + bp(pink(r, d), 380, 1300) * line(d, *amp) * 0.9 * thick


def drum(r, f=74, d=0.7, hard=0.5):
    """A big skin drum struck with a padded stick, in a stone room."""
    skin = sum(tone(np.full(n_of(d), f * q) * (1 + 0.10 * decay(d, 0.03))) * decay(d, tau, 0.002) * a for q, tau, a in ((1, 0.17, 1.0), (1.59, 0.10, 0.55), (2.14, 0.075, 0.45), (2.65, 0.055, 0.35), (3.6, 0.04, 0.25)))
    pad = bp(white(r, 0.05), 220, 900 + 2200 * hard) * decay(0.05, 0.009, 0.001) * 1.3
    out = mix(skin * 0.8, pad)
    k = len(out) // 4
    out[-k:] *= (1 + np.cos(np.linspace(0, math.pi, k))) / 2
    return out


def temple_bell(r, f=196, d=2.4, ring=1.0):
    return mix(strike(r, "bell", f, d, 0.55, ring, 0.006), strike(r, "bell", f * 2.003, d * 0.6, 0.5, ring * 0.4, 0.006) * 0.3)


def khopesh(r, f=1010, d=0.35, ring=0.13):
    """A bronze blade: lower and shorter than steel."""
    return mix(strike(r, "steel", f, d, 0.9, ring, 0.01), strike(r, "plate", f * 0.62, d * 0.6, 0.8, ring * 1.4, 0.02) * 0.45)


def slash(r, d=0.2, hi=3400):
    return mix(whoosh(r, d, 500, hi, 0.4, 1.8, 0.3), sand(r, d + 0.12, [(0, 0), (d * 0.4, 1), (d + 0.12, 0)]) * 0.55)


def scales(r, d=0.5):
    """Fine gold chains and two pans finding their level."""
    return mix(chain(r, d, [(0, 34), (d, 8)], 2600, 0.7, [(0, 1), (d, 0.2)], 0.5) * 0.8, *[at(strike(r, "bell", f, 0.5, 0.8, 0.10, 0.006), t) * a for f, t, a in ((1180, 0.02, 0.5), (1330, 0.12, 0.4))])


@sound(NAME + "attack", "attack", 3)
def attack(r):
    k = r.uniform(0.94, 1.07)
    return room(r, mix(slash(r, 0.11, 3600 * k) * 0.9, at(mix(khopesh(r, 980 * k, 0.2, 0.08), smack(r, 0.04, 600, 5500, 0.008), thud(0.17, 170, 70, 0.04)), 0.03), at(sand(r, 0.24, [(0, 1), (0.24, 0)]), 0.04) * 0.4), "tight")


@sound(NAME + "q")
def q(r):
    # The blade comes round, and the sand comes after it.
    return room(r, mix(whoosh(r, 0.3, 380, 3300, 0.3, 1.6, 0.4) * 1.1, at(sand(r, 0.62, [(0, 0), (0.12, 1), (0.62, 0)], 3200), 0.04) * 1.2, at(khopesh(r, 760, 0.6, 0.26), 0.05) * 0.5, thud(0.2, 150, 62, 0.05) * 0.8), "deck")


@sound(NAME + "q_impact", "hit", 2)
def q_impact(r):
    return room(r, mix(smack(r, 0.06, 500, 5500, 0.011), khopesh(r, 900, 0.25, 0.08) * 0.7, thud(0.2, 175, 70, 0.045) * 0.9, sand(r, 0.28, [(0, 1), (0.28, 0)]) * 0.6), "tight")


@sound(NAME + "w")
def w(r):
    # The knife goes, and five small gold signs ring where it has been.
    d = 0.5
    turn = np.maximum(0, np.sin(2 * math.pi * 15 * tt(d))) ** 2
    fly = sweep_filter(white(r, d), line(d, (0, 2900), (d, 1500)), 2.2) * turn * line(d, (0, 1), (0.15, 0.8), (d, 0)) * 1.4
    signs = mix(*[at(strike(r, "bell", f, 0.4, 0.75, 0.09, 0.004), 0.08 + 0.075 * i) * (0.9 - 0.1 * i) for i, f in enumerate((1175, 1397, 1319, 1568, 1760))])
    return room(r, mix(whoosh(r, 0.12, 600, 3000, 0.6, 1.7, 0.2) * 0.7, khopesh(r, 1320, 0.25, 0.08) * 0.45, thud(0.1, 185, 95, 0.025) * 0.7, at(fly, 0.02) * 1.2, signs * 0.34, at(sand(r, 0.45, [(0, 0.8), (0.45, 0)]), 0.03) * 0.4), "deck")


@sound(NAME + "w_impact", "hit", 2)
def w_impact(r):
    return room(r, mix(strike(r, "wood", 310, 0.12, 0.9, 1.5), smack(r, 0.04, 700, 7000, 0.007), thud(0.18, 180, 72, 0.045), at(khopesh(r, 1380, 0.3, 0.11), 0.01) * 0.5, at(sand(r, 0.3, [(0, 1), (0.3, 0)], 4200), 0.02) * 0.45), "tight")


@sound(NAME + "e")
def e(r):
    # The floor takes her: a long pour down, and up again beside them.
    pour = sand(r, 0.6, [(0, 0.4), (0.08, 1), (0.25, 0.45), (0.42, 0.95), (0.6, 0)], line(0.6, (0, 4200), (0.25, 1900), (0.6, 4400)), 1.3)
    return room(r, mix(pour * 1.5, thud(0.24, 125, 50, 0.07) * 0.9, sweep_filter(pink(r, 0.5), line(0.5, (0, 520), (0.25, 190), (0.5, 600)), 1.3) * bell(0.5, 0.4, 0.8) * 1.4), "deck")


@sound(NAME + "e_impact", "hit", 2)
def e_impact(r):
    return room(r, mix(khopesh(r, 1080, 0.3, 0.11) * 0.7, smack(r, 0.04, 700, 6000, 0.008) * 0.8, thud(0.2, 155, 64, 0.05), sand(r, 0.35, [(0, 1), (0.35, 0)], 3000, 1.4) * 0.8), "tight")


@sound(NAME + "r", "ult")
def ultimate(r):
    # One bell. Then sand running out over the deck, and the scales tipping.
    d = 1.7
    return room(r, mix(at(temple_bell(r, 196, 2.0, 0.9), 0.05) * 1.15, at(mix(drum(r, 62, 0.8, 0.7), burst(r, 0.8, 130, 38, 0.18)), 0.07) * 0.9, at(sand(r, d, [(0, 0), (0.25, 1), (0.9, 0.5), (d, 0)], 2800, 1.2), 0.08) * 0.75, at(scales(r, 0.45), 0.12) * 0.55,
                       *[at(mix(slash(r, 0.15, 3600), khopesh(r, 860 * 1.09 ** i, 0.35, 0.14) * 0.5), 0.34 + 0.09 * i) * 0.65 for i in range(3)]), "hangar", 0.26)


@sound(NAME + "passive_marks", "soft")
def mark(r):
    # One stroke on the temple drum for every mark.
    return room(r, mix(drum(r, 128, 0.5, 0.6), strike(r, "wood", 380, 0.14, 0.6, 1.4) * 0.45, at(sand(r, 0.2, [(0, 1), (0.2, 0)], 4600, 0.3), 0.01) * 0.2), "deck", 0.2)


@sound(NAME + "passive_detonate", "land")
def detonate(r):
    # The third stroke: all three drums together, and the chain of the scale parts.
    return room(r, mix(drum(r, 62, 0.9, 0.9) * 1.1, at(drum(r, 78, 0.6, 0.8), 0.028) * 0.8, at(drum(r, 98, 0.5, 0.8), 0.056) * 0.7, *[at(mix(smack(r, 0.05, 700, 7500, 0.008), khopesh(r, 930 * 1.16 ** i, 0.3, 0.12) * 0.7), 0.028 * i) * 0.9 for i in range(3)],
                       at(scales(r, 0.4), 0.06) * 0.5, at(sand(r, 0.6, [(0, 1), (0.6, 0)]), 0.05) * 0.5), "cave", 0.18)


@sound(NAME + "fall", "land")
def fall(r):
    # She turns to sand from the feet up, on her knees at 0.55 s; the mask is left, stands, and tips over at 1.34 s.
    pour = sand(r, 1.9, [(0, 0.1), (0.4, 0.8), (1.0, 1), (1.45, 0.5), (1.9, 0)], line(1.9, (0, 2600), (1.0, 3400), (1.9, 2200)), 1.2)
    mask = mix(strike(r, "wood", 210, 0.3, 0.85, 1.6), strike(r, "plate", 330, 0.4, 0.8, 0.35) * 0.7, thud(0.25, 130, 56, 0.06))
    return room(r, mix(pour * 1.0, at(mix(thud(0.3, 126, 54, 0.08), drum(r, 58, 0.7, 0.3) * 0.6), 0.55), at(mask, 1.34) * 1.0, at(mask, 1.47) * 0.35, at(khopesh(r, 690, 0.7, 0.32), 0.92) * 0.45), "hangar", 0.18)
