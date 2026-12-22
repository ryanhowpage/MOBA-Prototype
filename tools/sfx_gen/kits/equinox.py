"""Equinox: one blade of light and one of night, always as a pair. The bright
one rings high and the dark one answers a fifth below it."""
from build import sound
from studio import *

BRIGHT, DARK = 1318.5, 440.0


def light(r, d=0.6, ring=0.35):
    return mix(strike(r, "steel", BRIGHT, d, 0.95, ring, 0.006), strike(r, "steel", BRIGHT * 1.5, d * 0.6, 0.9, ring * 0.6, 0.006) * 0.35)


def dark(r, d=0.7, ring=0.35):
    return mix(strike(r, "iron", DARK, d, 0.6, ring, 0.008), strike(r, "steel", DARK * 1.498, d * 0.7, 0.4, ring * 0.7, 0.006) * 0.4)


def pair(r, gap=0.07, d=0.6, ring=0.35):
    """His signature: the bright blade, then the dark one."""
    return mix(light(r, d, ring) * 0.8, at(dark(r, d, ring), gap))


def swing(r, d, hi, lo=350, peak=0.5):
    return whoosh(r, d, lo, hi, peak, 1.7, 0.3)


def shade(r, d=0.4, amp=None):
    """The dark blade's smoke."""
    x = sweep_filter(pink(r, d), 420 * slow(r, d, 6, 0.6, 1.5), 1.0) * 1.7
    return x * (line(d, *amp) if amp else bell(d, 0.3, 1.0))


@sound("attacks/equinox", "attack", 3)
def attack(r):
    f = r.uniform(0.95, 1.06)
    return room(r, mix(swing(r, 0.13, 3600 * f, 700, 0.35) * 1.0, at(mix(light(r, 0.25, 0.16), dark(r, 0.25, 0.14) * 0.7, smack(r, 0.04, 900, 7000, 0.007) * 0.8, thud(0.15, 190, 85, 0.035) * 0.8), 0.03)), "tight")


@sound("champions/equinox_q")
def balance_cut(r):
    # A cut of light, and 0.1 s later one of night back across it.
    return room(r, mix(swing(r, 0.2, 4200, 700, 0.35) * 1.1, light(r, 0.5, 0.25) * 0.7, at(mix(swing(r, 0.26, 1700, 260, 0.35) * 1.3, dark(r, 0.6, 0.3), thud(0.25, 160, 60, 0.06) * 0.8, shade(r, 0.45)), 0.10)), "deck")


@sound("champions/equinox_q_impact", "hit", 2)
def balance_cut_hit(r):
    return room(r, mix(smack(r, 0.05, 700, 7000, 0.009), thud(0.2, 170, 65, 0.05), at(smack(r, 0.05, 400, 4000, 0.012), 0.09), at(dark(r, 0.3, 0.12), 0.09) * 0.5), "tight")


@sound("champions/equinox_q_heal", "soft")
def balance_cut_heal(r):
    return room(r, mix(swell(r, 0.6, [329.6, 494], None, 1100) * 0.8, at(pair(r, 0.1, 0.5, 0.2), 0.03) * 0.35), "deck")


@sound("champions/equinox_w")
def parry(r):
    # Both half moons snap shut around him, then keep turning.
    d = 0.9
    t = tt(d)
    turn = (0.5 + 0.5 * np.sin(2 * math.pi * 4.5 * t)) * line(d, (0, 0), (0.1, 1), (d, 0))
    guard = mix(sweep_filter(white(r, d), 2600 + 1500 * np.sin(2 * math.pi * 2.25 * t), 4.0) * turn * 0.8, tone(np.full(n_of(d), BRIGHT)) * turn * 0.06, tone(np.full(n_of(d), DARK)) * (1 - turn) * line(d, (0, 0), (0.1, 1), (d, 0)) * 0.09)
    return room(r, mix(swing(r, 0.1, 3000, 900, 0.7) * 0.6, at(mix(pair(r, 0.035, 0.8, 0.45), thud(0.2, 170, 80, 0.05) * 0.7), 0.04), at(guard, 0.1)), "deck")


@sound("champions/equinox_parry", "land")
def parried(r):
    # Both blades cross on the blow and throw it back.
    return room(r, mix(smack(r, 0.05, 1200, 11000, 0.007) * 1.2, light(r, 1.1, 0.8), dark(r, 1.1, 0.8), thud(0.3, 190, 60, 0.07), at(swing(r, 0.25, 3400, 800, 0.3), 0.05) * 0.7,
                       scatter(r, 0.3, [(0, 90), (0.3, 10)], lambda q: bp(white(q, 0.012), 3000, 10000) * decay(0.012, 0.0025), None, 0.5) * 0.5), "hangar", 0.18)


@sound("champions/equinox_e")
def step(r):
    # A long lunge with a ribbon of each light crossing behind him.
    return room(r, mix(thud(0.14, 170, 85, 0.035) * 0.8, swing(r, 0.36, 2800, 420, 0.3) * 1.1, at(swing(r, 0.34, 1200, 260, 0.35), 0.05) * 1.0, light(r, 0.35, 0.12) * 0.35, at(dark(r, 0.4, 0.14), 0.08) * 0.35), "deck")


@sound("champions/equinox_r", "ult")
def even_scales(r):
    # The beam goes up between them, the pans swing out on their chains and tip.
    creak = groan(r, 0.7, glide(0.7, 46, 70), 0.4, None, (330, 760, 1500))
    pans = mix(at(mix(light(r, 1.6, 0.9), chain(r, 0.3, 30, 3400, 0.5) * 0.5), 0.26), at(mix(dark(r, 1.8, 0.95), chain(r, 0.35, 26, 2300, 0.7) * 0.5), 0.46))
    return room(r, mix(thud(0.5, 130, 44, 0.13), swing(r, 0.35, 1900, 240, 0.6) * 0.8, creak * 0.7, pans, at(swell(r, 1.6, [220, 329.6, 659.3], [(0, 0), (0.4, 1), (1.6, 0)], 1300), 0.2) * 0.8, at(thud(0.35, 110, 48, 0.1), 0.46) * 0.7), "hangar", 0.2)


@sound("champions/equinox_fall", "land")
def fall(r):
    # Each blade slips from its hand, he goes over at 1.0 s and the yoke comes down on top.
    return room(r, mix(at(mix(light(r, 0.7, 0.4), chain(r, 0.12, 30, 3000, 0.6) * 0.4), 0.5) * 0.7, at(dark(r, 0.8, 0.45), 0.68) * 0.8, at(mix(thud(0.4, 125, 48, 0.1), strike(r, "plate", 360, 0.3, 0.6, 0.3) * 0.5, cloth(r, 0.3, 1.2)), 0.98),
                       at(mix(strike(r, "iron", 240, 0.8, 0.7, 0.6), chain(r, 0.5, [(0, 50), (0.5, 5)], 2600, 0.7)), 1.16) * 0.7), "cave", 0.18)
