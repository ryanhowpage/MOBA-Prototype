"""Goobler and the Pickler: a salvage line with a winch on it, and an old
survey probe with a scrap of star inside. The probe's radio chirp comes back
whenever Goobler calls it."""
from build import sound
from studio import *
from kits._pilots import *


def ratchet(r, d=0.25, rate=46, f=1500):
    """The winch pawl running over its teeth."""
    k = max(2, int(d * rate))
    return mix(*[at(strike(r, "steel", f * r.uniform(0.96, 1.04), 0.05, 0.9, 0.07), i / rate) * (0.7 + 0.3 * (i % 2)) for i in range(k)]) * 0.6


def line_out(r, d=0.25):
    """Braided line running off a drum."""
    return mix(ratchet(r, d, 60, 1300) * 0.6, sweep_filter(white(r, d), glide(d, 900, 2600), 1.4) * bell(d, 0.3, 1.2) * 1.1)


def chirp(r, up=True, k=1.0):
    """The Pickler answering over an old radio: two warbled notes."""
    a, b = (620, 1040) if up else (1040, 560)
    d = 0.11
    out = []
    for i, f in enumerate((a, b)):
        w = tone(f * (1 + 0.07 * tone(np.full(n_of(d), 38.0))))
        out.append(at(bp(drive(w, 2.5), 500, 2400) * np.minimum(1, tt(d) / 0.005) * np.minimum(1, (d - tt(d)) / 0.02), 0.115 * i))
    return mix(*out, bp(white(r, 0.24), 700, 2600) * 0.06) * k


def star(r, d, size=1.0, amp=None):
    """Sunfire: a deep boiling roar under loops of flame."""
    boil = lp(pink(r, d), 260, 2) * slow(r, d, 9, 0.4, 1.2) * 2.0
    low = tone(np.full(n_of(d), 73.0) * slow(r, d, 3, 0.95, 1.05)) * 0.4
    return mix(fire(r, d, size, None, 0.6), boil, low) * line(d, *(amp or [(0, 0), (0.05, 1), (d, 0)]))


def hull(r, size=1.0, d=0.4):
    """The probe's old frame taking a knock: thin plates over a hollow tank."""
    return mix(strike(r, "plate", 265 / size, d, 0.75, 0.45), strike(r, "iron", 420 / size, d * 0.8, 0.7, 0.3) * 0.6, thud(0.2, 165 / size, 58, 0.05))


@sound("attacks/goobler", "attack", 3)
def attack(r):
    # The claw jumps off the launcher and its line runs out after it.
    pop = mix(gas(r, 0.12, 1500, 0.8, [(0, 1), (0.12, 0)]) * 0.7, thud(0.16, 190, 74, 0.04), strike(r, "plate", 480 * r.uniform(0.95, 1.05), 0.14, 0.8, 0.25) * 0.8, smack(r, 0.04, 500, 4500, 0.007) * 0.7)
    return room(r, mix(pop, at(line_out(r, 0.24), 0.02) * 0.8), "tight")


@sound("attacks/hit_goobler", "hit", 2)
def attack_hit(r):
    # Three fingers closing on plate.
    grab = mix(*[at(strike(r, "plate", 700 * r.uniform(0.85, 1.2), 0.12, 0.85, 0.2), 0.014 * i) for i in range(3)])
    return room(r, mix(grab, smack(r, 0.05, 500, 5000, 0.009) * 0.8, thud(0.12, 170, 78, 0.03) * 0.7, at(ratchet(r, 0.12), 0.05) * 0.4), "tight")


@sound("champions/goobler_attack", "attack", 3)
def pickler_ram(r):
    # The probe's own hits play this file (its data lives in goobler.tres).
    return room(r, mix(hull(r, 0.9 * r.uniform(0.93, 1.07), 0.3), smack(r, 0.05, 400, 4500, 0.009) * 0.8, star(r, 0.28, 0.5, [(0, 0.8), (0.28, 0)]) * 0.6, servo(r, 0.12, 260, 420, 0.12)), "tight")


@sound("champions/goobler_q")
def intercept(r):
    # He points, it answers, crouches for a quarter second and goes off like a comet.
    d = 0.6
    launch = mix(ignite(r, 0.4, 0.9) * 1.2, star(r, d, 0.9, [(0, 0.3), (0.05, 1), (0.3, 0.7), (d, 0)]), whoosh(r, 0.45, 320, 1700, 0.45) * 0.9, thud(0.25, 140, 50, 0.07))
    return room(r, mix(line_out(r, 0.2) * 0.8, strike(r, "plate", 500, 0.1, 0.8, 0.2) * 0.6, at(chirp(r), 0.03) * 0.5, at(servo(r, 0.2, 180, 520, 0.25), 0.05), at(launch, 0.25) * 1.1), "deck")


@sound("champions/goobler_w")
def solar_flare(r):
    # The star in the probe flares: loops of fire leap up and fall back, one over another.
    loops = mix(*[at(mix(ignite(r, 0.3, 0.7), whoosh(r, 0.32, 260, 1300, 0.35) * 0.5), 0.02 + 0.1 * i) * (1 - 0.13 * i) for i in range(5)])
    return room(r, mix(chirp(r) * 0.45, loops, star(r, 1.15, 1.0, [(0, 0.2), (0.12, 1), (0.6, 0.6), (1.15, 0)]) * 1.1), "deck")


@sound("champions/goobler_e")
def docking_burn(r):
    # Blue jets bring it home, the line reels in, and three docking rings lock.
    d = 0.6
    jet = gas(r, d, 2700, 0.8, [(0, 0.8), (0.1, 1), (0.3, 0.6), (d, 0)], 0.2) * 0.8
    rings = mix(*[at(mix(strike(r, "plate", 380 + 60 * i, 0.3, 0.75, 0.45), strike(r, "steel", 900 + 130 * i, 0.3, 0.7, 0.25) * 0.4, thud(0.12, 150, 74, 0.03) * 0.6), 0.2 + 0.09 * i) for i in range(3)])
    return room(r, mix(chirp(r, False) * 0.45, ignite(r, 0.25, 0.5), jet, ratchet(r, 0.2, 52) * 0.7, rings), "deck")


@sound("champions/goobler_r", "ult")
def red_giant(r):
    # The star falls in on itself for 0.4 s, then swells half as big again, frame groaning.
    pull = mix(suck(r, 0.4, 110, 1200, 2.0) * 1.2, chirp(r) * 0.4, fold_down(r, 0.4))
    swell_ = mix(blast(r, 1.4, 100, 30, 0.38) * 1.2, ignite(r, 0.8, 2.0) * 1.2, star(r, 2.1, 2.0, [(0, 0), (0.06, 1), (0.7, 0.75), (2.1, 0)]) * 1.3)
    frame = mix(groan(r, 0.9, glide(0.9, 95, 48), 0.6, [(0, 0.3), (0.3, 1), (0.9, 0)], (150, 330, 720)) * 0.7, rubble(r, 0.8, 420, [(0, 30), (0.8, 6)], "plate") * 0.35)
    return room(r, mix(pull, at(swell_, 0.4), at(frame, 0.45)), "hangar", 0.18)


def fold_down(r, d):
    return tone(glide(d, 420, 60, 0.8)) * line(d, (0, 0.1), (d * 0.9, 0.5), (d, 0))


@sound("champions/goobler_passive", "soft")
def binary_lock(r):
    # Both have hit it: the two of them agree on a target.
    return room(r, mix(chirp(r), at(strike(r, "steel", 1200, 0.2, 0.7, 0.2), 0.22) * 0.6), "tight")


@sound("champions/goobler_passive_bonus_damage", "soft")
def binary_hit(r):
    # Two small suns swing in and meet at 0.18 s.
    swing = mix(whoosh(r, 0.2, 400, 1700, 0.9) * 0.6, star(r, 0.2, 0.5, [(0, 0.3), (0.18, 1), (0.2, 0)]) * 0.6)
    return room(r, mix(smack(r, 0.03, 500, 5000, 0.006) * 0.5, swing, at(mix(ignite(r, 0.4, 0.9) * 1.2, hull(r, 0.8, 0.3) * 0.6, thud(0.25, 170, 55, 0.06)), 0.12)), "deck")


@sound("champions/goobler_fall", "land")
def fall(r):
    # The launcher misfires, the claw jerks out and is reeled back, the jets give up, he spins down at 1.1 s.
    jet = gas(r, 0.9, 1900, 0.8, [(0, 1), (0.9, 0)]) * (0.35 + 0.65 * (tone(np.full(n_of(0.9), 5.6)) > 0)) * 0.5
    claw = mix(strike(r, "plate", 480, 0.2, 0.8, 0.3), line_out(r, 0.3) * 0.8, at(strike(r, "plate", 640, 0.2, 0.8, 0.3), 0.36), at(ratchet(r, 0.35, 34, 1200), 0.45) * 0.8)
    body = mix(thud(0.4, 120, 46, 0.1), strike(r, "plate", 240, 0.3, 0.6, 0.35) * 0.8, cloth(r, 0.3, 0.9), smack(r, 0.05, 300, 4000, 0.01) * 0.6)
    return room(r, mix(claw, jet, at(body, 1.08) * 1.2, at(strike(r, "plate", 560, 0.25, 0.7, 0.3), 1.27) * 0.5, at(chirp(r, False), 1.35) * 0.3), "deck")
