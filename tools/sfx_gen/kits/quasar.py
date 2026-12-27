"""Quasar: a galactic core wearing a robe. White-hot jets, slow rings, and light that bends."""
from build import sound
from studio import *


def jet(r, d, f=220, amp=None, hot=1.0):
    """The beam: a hard, bright roar with a pitched core. Cleaner than fire, harder than wind."""
    f = f if not np.isscalar(f) else np.full(n_of(d), float(f))
    core = tone(f, shape="saw") + tone(f * 1.498, shape="saw", ph=1.0) * 0.6 + tone(f * 2.007, shape="saw", ph=2.0) * 0.5
    core = sweep_filter(core, np.clip(f * 9, 300, 9000), 0.9, "lp") * 0.35
    rush = bp(white(r, d), 1300, 7500) * slow(r, d, 30, 0.55, 1.0) * 0.6 * hot
    return drive(mix(core, rush, lp(pink(r, d), 240) * 1.2), 1.6) * line(d, *(amp or [(0, 1), (d, 0)]))


def rings(r, d, f=73, amp=None):
    """The accretion rings turning against each other."""
    x = tone(np.full(n_of(d), f * 1.0)) + 0.7 * tone(np.full(n_of(d), f * 1.017)) + 0.5 * tone(np.full(n_of(d), f * 3.02)) * slow(r, d, 4, 0, 1)
    return (x + bp(pink(r, d), 200, 700) * (0.5 + 0.5 * np.sin(2 * math.pi * 4 * tt(d))) * 0.6) * 0.6 * (line(d, *amp) if amp else bell(d, 0.4, 1.0))


def glint(r, f, d=0.7):
    return mix(tone(np.full(n_of(d), float(f))) * decay(d, 0.18, 0.004), tone(np.full(n_of(d), f * 1.5)) * decay(d, 0.1, 0.004) * 0.4) * 0.5


@sound("attacks/quasar", "attack", 3)
def attack(r):
    return room(r, mix(jet(r, 0.2, glide(0.2, 620, 280), [(0, 1), (0.08, 0.5), (0.2, 0)]) * 0.9, thump(0.15, 190, 80, 0.04), at(glint(r, r.choice([932, 1047]), 0.25), 0.01) * 0.5), "tight")


@sound("champions/quasar_q")
def pulse(r):
    # The core draws in for 0.3 s with her fist on the trigger, then one clean shot.
    d = 0.6
    shot = mix(jet(r, d, glide(d, 392, 147, 0.6), [(0, 1), (0.12, 0.8), (d, 0)]) * 1.2, smack(r, 0.06, 900, 9000, 0.01), boom(r, 0.6, 150, 46, 0.13) * 0.9)
    return room(r, mix(suck(r, 0.3, 300, 4200, 2.0) * 0.9, tone(glide(0.3, 196, 784)) * line(0.3, (0, 0), (0.28, 0.5), (0.3, 0)), at(shot, 0.29)), "deck")


@sound("champions/quasar_q_impact", "hit", 2)
def pulse_hit(r):
    return room(r, mix(jet(r, 0.18, glide(0.18, 520, 160), [(0, 1), (0.18, 0)]), thump(0.25, 170, 56, 0.07), scatter(r, 0.35, [(0, 90), (0.35, 8)], lambda q: bp(white(q, 0.015), 2000, 9000) * decay(0.015, 0.003), None, 0.5) * 0.8), "deck")


@sound("champions/quasar_w")
def lensing(r):
    # The rings swing round in front of her; everything heard through them bends.
    d = 1.3
    t = tt(d)
    bend = tone(330 * 2 ** (0.35 * np.sin(2 * math.pi * 1.6 * t) * np.exp(-t / 0.7))) * line(d, (0, 0), (0.15, 0.6), (d, 0))
    glass = mix(strike(r, "glass", 659, 1.2, 0.35, 0.6, 0.004), at(strike(r, "glass", 988, 1.0, 0.35, 0.5, 0.004), 0.09), at(strike(r, "glass", 1319, 0.9, 0.3, 0.4, 0.004), 0.17))
    return room(r, mix(rings(r, d, 92, [(0, 0), (0.12, 1), (0.6, 0.5), (d, 0)]) * 0.9, bend * 0.8, glass * 0.8, whoosh(r, 0.35, 250, 1700, 0.45, 1.4, 0.4) * 0.8), "cave", 0.2)


@sound("champions/quasar_e")
def recoil(r):
    # Both hands down and the jet kicks her away; the burst goes off where she stood at 0.15 s.
    return room(r, mix(jet(r, 0.45, glide(0.45, 170, 420, 0.6), [(0, 0), (0.03, 1), (0.2, 0.6), (0.45, 0)]) * 1.0, whoosh(r, 0.45, 300, 2200, 0.25, 1.0, 0.6), at(glint(r, 784, 0.4), 0.05) * 0.4), "deck")


@sound("champions/quasar_e_land", "land")
def recoil_burst(r):
    return room(r, mix(smack(r, 0.08, 500, 8000, 0.014), boom(r, 0.8, 140, 44, 0.18), jet(r, 0.5, glide(0.5, 260, 90), [(0, 1), (0.5, 0)]) * 0.8), "deck")


@sound("champions/quasar_r", "ult")
def quasar(r):
    # 0.4 s of rings spinning up, then three seconds of beam.
    d = 3.2
    f = line(d, (0, 98), (0.2, 123), (2.8, 131), (d, 62))
    beam = jet(r, d, f, [(0, 0), (0.05, 1), (2.6, 0.8), (3.0, 0.6), (d, 0)], 1.1)
    over = jet(r, d, f * 3.0, [(0, 0), (0.05, 0.5), (2.9, 0.4), (d, 0)], 0.5) * 0.4
    lit = mix(boom(r, 1.1, 120, 32, 0.28) * 1.3, smack(r, 0.08, 500, 9000, 0.014))
    return room(r, mix(rings(r, 0.55, 60, [(0, 0.3), (0.45, 1), (0.55, 0)]), suck(r, 0.4, 150, 3600, 2.0) * 1.4, at(mix(lit, beam * 0.8, over), 0.38)), "hangar", 0.14)


@sound("champions/quasar_passive_core_full", "soft")
def core_full(r):
    return room(r, mix(rings(r, 0.8, 110) * 0.6, *[at(glint(r, f, 0.6), 0.07 * i) for i, f in enumerate([587, 880, 1175])]), "cave", 0.16)


@sound("champions/quasar_passive_core_spent", "soft")
def core_spent(r):
    return room(r, mix(jet(r, 0.25, glide(0.25, 700, 240), [(0, 1), (0.25, 0)]) * 0.7, thump(0.2, 180, 70, 0.05), glint(r, 1175, 0.4) * 0.5), "deck")


@sound("champions/quasar_fall", "land")
def fall(r):
    # The jets gutter, she kneels at 0.5 s, folds at 1.1 s, and the core collapses to a point.
    d = 1.0
    gutter = jet(r, d, line(d, (0, 220), (d, 55)), [(0, 1), (d, 0.05)]) * slow(r, d, 14, 0.0, 1.0)
    return room(r, mix(gutter * 0.8, rings(r, 1.1, 60, [(0, 1), (1.1, 0)]) * 0.6, at(mix(thump(0.25, 125, 55, 0.07), cloth(r, 0.3)), 0.5) * 0.8, at(suck(r, 0.32, 200, 5000, 2.0), 0.78) * 0.9,
                       at(mix(thump(0.4, 120, 42, 0.1) * 1.2, cloth(r, 0.35, 1.4), glint(r, 440, 0.8) * 0.6), 1.1)), "cave", 0.16)
