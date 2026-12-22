"""Tachyon: rounds that land before she fires. Her shots are heard backward
first, and a clock ticks the wrong way behind everything."""
from build import sound
from studio import *


def tick(r, f=2400, a=1.0):
    return mix(strike(r, "steel", f, 0.06, 0.95, 0.06), strike(r, "wood", f * 0.4, 0.03, 0.9, 0.4) * 0.5) * a


def crack(r, big=1.0):
    """A light, fast round."""
    return mix(smack(r, 0.05, 1300, 11000, 0.006) * 1.2, smack(r, 0.1 * big, 300, 3600, 0.018 * big), thud(0.22 * big, 225 / big, 72 / big, 0.045 * big) * 0.85)


def early(r, d=0.16, big=1.0):
    """Her signature: the shot played backward into itself."""
    x = mix(crack(r, big), bp(white(r, 0.3), 700, 5000) * decay(0.3, 0.06) * 1.2, strike(r, "steel", 1175, 0.3, 0.6, 0.12) * 0.4)
    x = np.pad(x, (0, max(0, n_of(d) - len(x))))[:n_of(d)]
    return x[::-1] * line(d, (0, 0), (d * 0.3, 0.4), (d, 1)) * 0.8


def ticks(r, d, times, f=2400, rise=1.0):
    return mix(np.zeros(n_of(d)), *[at(tick(r, f * rise ** i * (1.0 if i % 2 else 0.8)), t) for i, t in enumerate(times)])


def loop_back(r, d, f=330, amp=None):
    """Time folding: a tone that keeps falling backward and catching up."""
    t = tt(d)
    saw = 1 - (t * 5.0) % 1.0
    x = tone(f * (0.7 + 0.6 * saw)) * saw ** 2 + sweep_filter(white(r, d), 900 + 2600 * saw, 3.0) * saw * 0.9
    return x * 0.6 * (line(d, *amp) if amp else bell(d, 0.4, 1.0))


@sound("attacks/tachyon", "attack", 3)
def attack(r):
    return room(r, mix(early(r, 0.045) * 0.7, at(mix(crack(r, 0.8 * r.uniform(0.95, 1.08)), bp(white(r, 0.2), 900, 3000) * decay(0.2, 0.05) * 0.5), 0.04), at(tick(r, 2600), 0.13) * 0.3), "deck", 0.18)


@sound("champions/tachyon_passive_prefire", "soft")
def prefire(r):
    # They were already hit: the clock face on them cracks.
    return room(r, mix(crack(r, 0.8) * 0.7, strike(r, "glass", 1480, 0.35, 0.95, 0.2) * 0.7, shards(r, 0.25, None, 3200, None, 0.4, "glass") * 0.6, at(early(r, 0.16, 0.8), 0.06) * 0.6), "deck")


@sound("champions/tachyon_q")
def echo_round(r):
    # The slide snaps back beside her visor, and the round's echo is already waiting.
    rack = mix(tick(r, 1500) * 1.2, strike(r, "iron", 620, 0.14, 0.9, 0.12), at(mix(tick(r, 1900), strike(r, "iron", 800, 0.14, 0.9, 0.12)), 0.08), thud(0.1, 200, 110, 0.025) * 0.6)
    return room(r, mix(rack, at(loop_back(r, 0.75, 440, [(0, 0), (0.1, 1), (0.75, 0)]), 0.06), at(strike(r, "steel", 1175, 0.7, 0.4, 0.3, 0.004), 0.10) * 0.4, ticks(r, 0.7, (0.16, 0.26, 0.34, 0.41, 0.47)) * 0.4), "deck")


@sound("champions/tachyon_w")
def lead_shot(r):
    # Fired up into the sky; the clocks count it down for the rest of the second.
    count = ticks(r, 1.0, (0.28, 0.46, 0.61, 0.73, 0.82, 0.89, 0.945), 1900, 1.06)
    come = early(r, 0.34, 1.1) * 0.5
    return room(r, mix(at(mix(crack(r, 1.2), strike(r, "steel", 880, 0.5, 0.7, 0.2) * 0.3), 0.01), whoosh(r, 0.4, 500, 3000, 0.12, 1.6, 0.4) * 0.6, count * 0.55, at(come, 0.66)), "hangar", 0.14)


@sound("champions/tachyon_w_land", "land")
def lead_shot_land(r):
    return room(r, mix(crack(r, 1.4) * 1.1, burst(r, 0.6, 145, 46, 0.13), strike(r, "glass", 1175, 0.6, 0.9, 0.35) * 0.6, shards(r, 0.5, None, 2700, None, 0.6, "glass") * 0.7, strike(r, "steel", 587, 0.8, 0.6, 0.4) * 0.35), "deck")


@sound("champions/tachyon_e")
def step_back(r):
    # She goes backward, so the air does too: a gate shuts at each step.
    rev = whoosh(r, 0.34, 420, 2700, 0.18, 1.4, 0.5)[::-1]
    return room(r, mix(thud(0.12, 180, 90, 0.03) * 0.8, tick(r, 1700) * 0.7, rev * 1.2, *[at(tick(r, 2600 - 350 * i), 0.09 + 0.08 * i) * 0.5 for i in range(4)], at(mix(cloth(r, 0.2, 0.5), thud(0.12, 160, 80, 0.03)), 0.31) * 0.6), "deck")


@sound("champions/tachyon_r", "ult")
def causality_loop(r):
    # The clock swells and runs backward faster and faster, then everything snaps onto the beat.
    d = 2.1
    t, times = 0.05, []
    while t < 0.85:
        times.append(t)
        t += 0.17 - 0.14 * t
    swell_ = loop_back(r, d, 294, [(0, 0.3), (0.7, 1), (1.3, 0.5), (d, 0)])
    snap = mix(crack(r, 1.3), burst(r, 0.9, 120, 40, 0.2) * 0.8, strike(r, "bell", 294, 1.2, 0.6, 0.5, 0.004) * 0.6, strike(r, "steel", 1175, 1.0, 0.6, 0.4, 0.004) * 0.4)
    return room(r, mix(crack(r, 1.0) * 0.6, thud(0.4, 130, 46, 0.1) * 0.8, swell_ * 1.1, ticks(r, 0.95, times, 1700, 1.03) * 0.7, at(early(r, 0.4, 1.3), 0.48) * 1.0, at(snap, 0.87)), "hangar", 0.18)


@sound("champions/tachyon_fall", "land")
def fall(r):
    # Both pistols clatter, the clock flies apart at 0.85 s, she lands flat at 1.0 s; the last tick comes late.
    gun = lambda f: mix(strike(r, "iron", f, 0.35, 0.9, 0.25), strike(r, "steel", f * 2.7, 0.25, 0.9, 0.12) * 0.5, thud(0.08, 200, 110, 0.02) * 0.5)
    return room(r, mix(loop_back(r, 0.8, 262, [(0, 1), (0.8, 0.1)]) * 0.4, at(gun(520), 0.66) * 0.7, at(gun(600), 0.80) * 0.6, at(gun(560), 0.92) * 0.3, at(mix(strike(r, "glass", 1050, 0.4, 0.9, 0.3), shards(r, 0.6, None, 2800, None, 0.6, "glass")), 0.86) * 0.6,
                       at(mix(thud(0.4, 125, 48, 0.1) * 1.1, cloth(r, 0.35, 1.0)), 1.0), at(tick(r, 1500), 1.45) * 0.4, at(tick(r, 1200), 1.85) * 0.35), "cave", 0.18)
