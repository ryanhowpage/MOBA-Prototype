"""Orrery: a wound brass model of the home system. Gears tick, rings swing
round, and each of her worlds has its own music-box note."""
from build import sound
from studio import *

NOTES = [523.3, 659.3, 784.0, 987.8, 1174.7]


def tine(r, f, d=0.7, ring=0.3):
    """Her signature: a music-box tine."""
    return mix(strike(r, "steel", f, d, 0.55, ring, 0.003), strike(r, "bell", f * 2, d * 0.5, 0.3, ring * 0.3, 0.003) * 0.25, strike(r, "wood", 900, 0.03, 0.8, 0.3) * 0.25)


def gears(r, d, rate=16, f=1500, amp=None):
    """A clock train running: even teeth, not random ones. `rate` teeth a second."""
    rate = rate if not np.isscalar(rate) else np.full(n_of(d), float(rate))
    ph = np.cumsum(rate) / SR
    out = np.zeros(n_of(d + 0.1))
    for i, k in enumerate(np.nonzero(np.diff(np.floor(ph)) > 0)[0]):
        g = mix(strike(r, "steel", f * (1.0 if i % 2 else 0.78), 0.05, 0.9, 0.06), strike(r, "plate", f * 0.4, 0.04, 0.7, 0.12) * 0.6)
        out[k:k + len(g)] += g[:len(out) - k]
    out = out[:n_of(d)] * (line(d, *amp) if amp else line(d, (0, 1), (d, 0.2)))
    return out * 0.7


def ring(r, d, f=196, turn=3.0, amp=None):
    """A brass ring swinging round on its axle."""
    t = tt(d)
    swing = 0.55 + 0.45 * np.sin(2 * math.pi * turn * t)
    hum = sum(tone(np.full(n_of(d), f * q)) * a for q, a in ((1, 0.5), (2.41, 0.3), (4.1, 0.16), (6.8, 0.07)))
    air = sweep_filter(pink(r, d), 500 + 700 * swing, 1.6) * 1.1
    return (hum * 0.6 + air) * swing * (line(d, *amp) if amp else bell(d, 0.35, 1.0))


def lock(r, f=330):
    """A ring clicking home."""
    return mix(strike(r, "steel", f * 3, 0.12, 0.9, 0.1), strike(r, "bell", f, 0.6, 0.7, 0.35), thud(0.14, 190, 90, 0.035) * 0.7)


@sound("attacks/orrery", "attack", 3)
def attack(r):
    return room(r, mix(strike(r, "steel", 1900, 0.05, 0.9, 0.08) * 0.6, whoosh(r, 0.2, 500, 2400, 0.25, 1.5, 0.3) * 0.8, tine(r, r.choice(NOTES[1:4]), 0.35, 0.18), thud(0.12, 190, 95, 0.03) * 0.6), "tight")


@sound("champions/orrery_q")
def set_orbit(r):
    # A bow, a lift, and three rings close around the ally with a world on them.
    return room(r, mix(lock(r, 440) * 0.5, gears(r, 0.35, line(0.35, (0, 14), (0.35, 46)), 1500, [(0, 0.5), (0.35, 1)]) * 0.8, ring(r, 0.8, 220, 3.5, [(0, 0), (0.15, 1), (0.8, 0)]) * 0.8, at(lock(r, 392), 0.22) * 0.8, at(lock(r, 523), 0.31) * 0.6, *[at(tine(r, f, 0.8), 0.10 + 0.09 * i) * 0.7 for i, f in enumerate(NOTES[:4])]), "deck")


@sound("champions/orrery_w")
def align(r):
    # The train runs up and stops dead; every world is let go on the same beat.
    d = 0.16
    return room(r, mix(gears(r, d, line(d, (0, 30), (d, 90)), 1700, [(0, 0.7), (d, 1)]), at(mix(lock(r, 262) * 0.9, thud(0.25, 180, 65, 0.06), *[tine(r, f, 0.7, 0.25) * 0.5 for f in (NOTES[0], NOTES[2], NOTES[4])], whoosh(r, 0.45, 400, 3000, 0.16, 1.3, 0.4) * 1.1), 0.06)), "deck")


@sound("champions/orrery_w_impact", "hit", 2)
def align_hit(r):
    # A little world breaks on them.
    return room(r, mix(strike(r, "stone", 520, 0.2, 0.9, 1.3), smack(r, 0.05, 600, 6500, 0.01), thud(0.2, 175, 66, 0.05), tine(r, r.choice(NOTES[1:4]), 0.35, 0.15) * 0.5, rubble(r, 0.35, 620) * 0.8), "tight")


@sound("champions/orrery_e")
def spin(r):
    # Wound hard: the gears race and the rings blur.
    d = 1.0
    return room(r, mix(gears(r, d, line(d, (0, 16), (0.35, 62), (d, 34)), 1700, [(0, 0.6), (0.3, 1), (d, 0)]), ring(r, d, 247, 8.0, [(0, 0), (0.25, 1), (d, 0)]) * 1.0, whoosh(r, 0.4, 300, 2200, 0.5, 1.2, 0.4) * 0.8, *[at(tine(r, f, 0.4, 0.15), 0.04 + 0.055 * i) * 0.45 for i, f in enumerate(NOTES + NOTES[2:])]), "deck")


@sound("champions/orrery_e_impact", "hit", 2)
def spin_hit(r):
    return room(r, mix(strike(r, "stone", 640, 0.15, 0.9, 1.0), smack(r, 0.04, 800, 6500, 0.008), thud(0.15, 185, 80, 0.035), tine(r, r.choice(NOTES[2:]), 0.3, 0.14) * 0.9), "tight")


@sound("champions/orrery_r", "ult")
def grand_orrery(r):
    # The whole machine unfolds: four rings, one lock after another, then her tune.
    d = 2.1
    open_ = mix(*[at(mix(lock(r, f) * 0.8, thud(0.3, 140, 52, 0.08) * 0.5), 0.10 + 0.13 * i) for i, f in enumerate((196, 262, 330, 392))])
    tune = mix(*[at(tine(r, f, 1.3, 0.5), 0.52 + 0.10 * i) * 0.95 for i, f in enumerate((523.3, 784.0, 659.3, 987.8, 1174.7, 1568))])
    return room(r, mix(lock(r, 262) * 0.7, gears(r, 0.6, line(0.6, (0, 20), (0.6, 44)), 1300, [(0, 1), (0.6, 0.6)]) * 1.4, groan(r, 0.5, 52, 0.4, None, (260, 610, 1240)) * 0.3, ring(r, d, 196, 2.6, [(0, 0), (0.3, 1), (1.2, 0.6), (d, 0)]), open_, tune, at(gears(r, 1.3, line(1.3, (0, 38), (1.3, 9)), 1500, [(0, 1), (1.3, 0.3)]), 0.6) * 0.9,
                       at(swell(r, 1.7, [130.8, 196, 392], [(0, 0), (0.3, 1), (1.7, 0)], 1100), 0.45) * 0.8), "hangar", 0.2)


@sound("champions/orrery_passive_planet_model", "soft")
def model(r):
    # One more world on its arm.
    return room(r, mix(gears(r, 0.14, 40, 1900) * 0.6, at(tine(r, 784, 0.5, 0.25), 0.08), at(tine(r, 1174.7, 0.5, 0.2), 0.16) * 0.6), "tight")


@sound("bodies/orrery_loop", "loop", 1, True)
def clockwork(r):
    # Always ticking over: an even train, a slow ring and her sun's hum. Whole
    # beats in the loop, so the ticks never stumble at the join.
    d, rate = 6.6, 4.0
    out = gears(r, d, rate, 1250, [(0, 1), (d, 1)]) * 0.45
    t = tt(d)
    hum = sum(tone(np.full(n_of(d), 98.0 * q)) * a for q, a in ((1, 0.4), (2, 0.3), (3, 0.16), (5, 0.06)))
    return mix(out, hum * 0.22 * (0.8 + 0.2 * np.sin(2 * math.pi * t / 1.5)), sweep_filter(pink(r, d), 620 + 260 * np.sin(2 * math.pi * t / 3.0), 1.5) * 0.35)


@sound("champions/orrery_fall", "land")
def fall(r):
    # The spring lets go: the train runs down, she folds at 0.55 s and three worlds drop off their arms.
    d = 1.4
    down = gears(r, d, line(d, (0, 34), (0.4, 16), (d, 2.5)), 1300, [(0, 1), (d, 0.7)])
    worlds = mix(*[at(mix(strike(r, "stone", f, 0.2, 0.8, 1.4), tine(r, n, 0.6, 0.25) * 0.6), t) for f, n, t in ((520, 784, 0.82), (430, 659.3, 1.0), (350, 523.3, 1.22))])
    return room(r, mix(down * 0.7, at(mix(thud(0.35, 130, 54, 0.09), strike(r, "plate", 300, 0.4, 0.7, 0.35), chain(r, 0.2, 40, 2200, 0.8) * 0.5), 0.55), worlds * 0.8, at(ring(r, 0.8, 98, 2.0, [(0, 1), (0.8, 0)]), 0.6) * 0.5), "cave", 0.18)
