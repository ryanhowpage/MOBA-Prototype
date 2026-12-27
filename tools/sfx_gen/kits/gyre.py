"""Gyre: weather off a gas giant. Wind that howls in circles, and thunder rolling somewhere inside it."""
from build import sound
from studio import *


def gale(r, d, lo=260, hi=1100, amp=None, spin=0.0, q=3.2):
    """Wind with a voice: two howls that wander, over a broad rush of air. `spin` turns it round the listener."""
    a, b = slow(r, d, 2.6, lo, hi), slow(r, d, 2.0, lo * 1.7, hi * 1.9)
    x = sweep_filter(pink(r, d), a, q) * 2.0 + sweep_filter(pink(r, d), b, q * 1.4) * 1.1 + bp(pink(r, d), 120, 900) * 0.7
    if not np.isscalar(spin) or spin > 0:
        s = spin if not np.isscalar(spin) else np.full(n_of(d), float(spin))
        x = x * (0.55 + 0.45 * tone(s))
    return x * (line(d, *amp) if amp else bell(d, 0.35, 1.0)) * 1.3


def thunder(r, d=1.2, near=0.5):
    """near 1: a crack overhead; near 0: a long roll far away."""
    roll = lp(pink(r, d), 210 + 160 * near, 3) * slow(r, d, 9, 0.2, 1.0) * decay(d, d * 0.32, 0.01) * 4.5
    split = scatter(r, 0.12, 90, lambda q: bp(white(q, 0.03), 500, 5000) * decay(0.03, 0.006, 0.0003) * 2.2, [(0, 1), (0.12, 0.3)], 0.6) * near
    return drive(mix(roll, thump(min(d, 0.6), 100, 36, 0.16) * (0.4 + 0.6 * near), split), 1.5)


def cloud(r, d=0.35, f=500):
    """A soft wall of vapor hitting something."""
    return bp(pink(r, d), f * 0.35, f * 3.2) * decay(d, d * 0.28, 0.012) * 3.0


@sound("attacks/gyre", "attack", 3)
def attack(r):
    # A vortex flicked off the hand.
    d = 0.34
    return room(r, mix(gale(r, d, 500, 1700, [(0, 0.4), (0.04, 1), (d, 0)], glide(d, 26, 12)) * 1.1, cloud(r, 0.18, 600) * 0.7, thump(0.14, 170, 80, 0.045) * 0.8), "deck")


@sound("attacks/hit_gyre", "hit", 2)
def hit(r):
    return room(r, mix(cloud(r, 0.2, 800) * 1.1, thump(0.16, 180, 72, 0.045), gale(r, 0.2, 700, 1600, [(0, 1), (0.2, 0)], 22.0) * 0.5), "tight")


@sound("champions/gyre_q")
def squall(r):
    # Both hands sweep and three fronts of cloud tear out, each harder than the last.
    d = 1.1
    fronts = mix(*[at(cloud(r, 0.45, 420 + 160 * i), 0.012 + 0.035 * i) * (0.7 + 0.2 * i) for i in range(3)])
    return room(r, mix(gale(r, d, 420, 1900, [(0, 0.2), (0.07, 1), (0.35, 0.6), (d, 0)]) * 1.3, fronts, at(thunder(r, 0.8, 0.7), 0.03) * 0.7), "deck")


@sound("champions/gyre_w")
def storm_wall(r):
    # A flat arc drawn across the front, and the storm stands up and starts to turn round the ally.
    d = 1.5
    return room(r, mix(whoosh(r, 0.22, 180, 900, 0.6, 1.0, 0.8) * 0.9, gale(r, d, 300, 1050, [(0, 0), (0.18, 1), (0.8, 0.7), (d, 0)], glide(d, 3.0, 6.5)) * 1.3, at(cloud(r, 0.4, 380), 0.08) * 0.9, at(thunder(r, 1.0, 0.25), 0.12) * 0.7), "deck")


@sound("champions/gyre_e")
def eye_of_the_storm(r):
    # She rides the wind across; it folds round them both and suddenly it is quiet inside.
    d = 0.42
    ride = gale(r, d, 600, 2400, [(0, 0.3), (0.12, 1), (0.34, 0.9), (d, 0)], q=5.0) * 2.0
    calm = swell(r, 1.0, [98.0, 146.8], [(0, 0), (0.12, 1), (0.4, 0.7), (1.0, 0)], 800)
    hush_ = bp(pink(r, 0.9), 200, 700) * line(0.9, (0, 0.8), (0.9, 0)) * slow(r, 0.9, 3, 0.5, 1.0) * 0.6
    return room(r, mix(ride, cloud(r, 0.2, 500) * 0.6, at(mix(cloud(r, 0.3, 300) * 1.0, thump(0.3, 130, 55, 0.09), calm, hush_), 0.3)), "cave", 0.16)


@sound("champions/gyre_r", "ult")
def great_red_spot(r):
    # Hands hoisted, then driven into the floor at 0.1 s; a storm the size of a planet opens round her and keeps turning.
    d = 2.8
    spin = gale(r, d, 260, 1250, [(0, 0), (0.25, 1), (1.4, 0.8), (d, 0)], glide(d, 5.0, 2.0), 5.0) * 2.4
    low = lp(tone(slow(r, d, 1.5, 47, 56), shape="saw"), 340) * line(d, (0, 0), (0.3, 1), (1.5, 0.6), (d, 0)) * 0.8
    return room(r, mix(whoosh(r, 0.11, 160, 800, 0.8) * 0.7, at(mix(thunder(r, 1.7, 1.0) * 1.3, boom(r, 1.1, 95, 30, 0.28)), 0.09), at(spin, 0.06), at(low, 0.08), at(thunder(r, 1.3, 0.2), 1.15) * 0.8), "hangar", 0.18)


@sound("champions/gyre_r_impact", "hit", 2)
def spot_hit(r):
    # The storm's edge lashing whoever is held in it.
    return room(r, mix(gale(r, 0.4, 450, 1500, [(0, 0.5), (0.05, 1), (0.4, 0)], 14.0) * 0.9, thunder(r, 0.5, 0.6) * 0.8, cloud(r, 0.25, 600) * 0.7), "deck")


@sound("champions/gyre_passive_slow_target", "soft", 2)
def pressure_front(r):
    # A tight whirl drags at a dasher's feet.
    d = 0.55
    return room(r, mix(gale(r, d, 340, 900, [(0, 0.3), (0.08, 1), (d, 0)], glide(d, 18, 6)) * 1.2, cloud(r, 0.25, 350) * 0.7, thump(0.2, 140, 62, 0.06) * 0.7), "deck")


@sound("bodies/gyre_loop", "loop", 1, True)
def storm(r):
    # The storm that is her head: far wind going round, with a mutter of thunder in it.
    d = 6.6
    x = gale(r, d, 230, 720, [(0, 1), (d, 1)], np.full(n_of(d), 0.5)) * 0.8
    far = mix(np.zeros(n_of(d)), at(thunder(r, 1.8, 0.0), 1.3) * 0.5, at(thunder(r, 1.6, 0.0), 4.1) * 0.4)[:n_of(d)]
    return mix(x, far)


@sound("champions/gyre_fall", "land")
def fall(r):
    # Spun round by the blow, the storm unwinds; the burst helmet and rings come down at 1.05 s, and the air goes out of it.
    d = 1.15
    unwind = gale(r, d, 300, 1000, [(0, 1), (0.6, 0.7), (d, 0)], glide(d, 9, 1.5)) * 1.1
    down = mix(thump(0.45, 120, 42, 0.13), strike(r, "plate", 190, 0.6, 0.6, 0.5), strike(r, "iron", 270, 0.5, 0.7, 0.3) * 0.5, cloud(r, 0.5, 300) * 0.9)
    rings = mix(*[at(strike(r, "steel", 440 * r.uniform(0.85, 1.3), 0.4, 0.7, 0.35), 1.12 + 0.08 * i) * (0.4 - 0.08 * i) for i in range(4)])
    return room(r, mix(unwind, at(thunder(r, 1.0, 0.2), 0.1) * 0.6, at(down, 1.04), rings), "deck")
