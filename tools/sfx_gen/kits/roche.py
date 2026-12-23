"""Roche: moon rubble on a tide. Water you never see, dry rock, and a cold clear note."""
from build import sound
from studio import *


def tide(r, d, amp=None, lo=160, hi=1400, peak=0.45):
    """A wave drawing up and running out."""
    k = max(2, n_of(d * peak))
    f = np.concatenate([np.geomspace(lo, hi, k), np.geomspace(hi, lo * 1.4, max(1, n_of(d) - k))])[:n_of(d)]
    foam = bp(white(r, d), 2200, 7000) * slow(r, d, 40, 0.0, 1.0) * 0.35
    return (sweep_filter(pink(r, d), f, 0.8, "lp") * 2.2 + foam) * (line(d, *amp) if amp else bell(d, peak, 1.2))


def moon(r, d, rate=16, amp=None, f0=700):
    """The broken ring turning: chips of moon tapping one another."""
    return scatter(r, d, rate, lambda q: strike(q, "stone", f0 * q.uniform(0.6, 2.2), 0.14, 0.75, 1.1), amp, 0.5) * 0.7


def silver(r, f, d=1.0):
    """Tidal Mass: a rubbed-glass note with a slow beat in it."""
    t = tt(d)
    return (tone(np.full(n_of(d), float(f))) + 0.5 * tone(np.full(n_of(d), f * 1.004)) + 0.25 * tone(np.full(n_of(d), f * 2.99)) * np.exp(-t / 0.2)) * bell(d, 0.2, 1.3) * 0.4


@sound("attacks/roche", "attack", 3)
def attack(r):
    return room(r, mix(strike(r, "stone", r.uniform(560, 700), 0.2, 0.9, 1.2), thump(0.15, 180, 82, 0.04), at(whoosh(r, 0.24, 400, 1900, 0.2, 1.4, 0.3), 0.01) * 0.7, silver(r, 784, 0.25) * 0.5), "tight")


@sound("champions/roche_q")
def fracture_line(r):
    # A hand raised and chopped straight down at 0.12 s: the crack runs away along the floor.
    run = mix(*[at(mix(strike(r, "stone", 420 + 60 * i, 0.12, 1.0, 0.9), bp(white(r, 0.025), 900, 9000) * decay(0.025, 0.004) * 1.6) * (1 - 0.07 * i), 0.032 * i) for i in range(10)])
    return room(r, mix(whoosh(r, 0.14, 350, 2400, 0.7, 1.4, 0.2) * 0.8, at(mix(thump(0.25, 170, 54, 0.07), run, rubble(r, 0.45, 800) * 0.5), 0.12), at(tide(r, 0.5, None, 200, 1100, 0.25), 0.14) * 0.5), "deck")


@sound("champions/roche_q_impact", "hit", 2)
def fracture_hit(r):
    return room(r, mix(strike(r, "stone", 480, 0.3, 1.0, 1.3), thump(0.2, 170, 64, 0.055), rubble(r, 0.3, 900) * 0.6, silver(r, 622, 0.4) * 0.5), "deck")


@sound("champions/roche_w")
def turn_the_tide(r):
    # Half a pirouette; the wave comes round with her and settles over the ally.
    d = 1.1
    return room(r, mix(hp(tide(r, d, None, 420, 3400, 0.3), 260) * 1.1, moon(r, 0.6, 26, [(0, 0.3), (0.25, 1), (0.6, 0.2)], 1100) * 0.6, at(silver(r, 523, 1.1), 0.16) * 1.2, at(silver(r, 784, 1.0), 0.26)), "cave", 0.2)


@sound("champions/roche_e")
def tidebind(r):
    # Palm out, clenched, and dragged back: the wave runs backward to her.
    d = 0.6
    back = tide(r, d, None, 200, 2000, 0.3)[::-1]
    return room(r, mix(thump(0.16, 170, 80, 0.045) * 0.8, back * 1.2, tone(line(d, (0, 220), (0.1, 330), (d, 147))) * bell(d, 0.3, 1.2) * 0.4, at(moon(r, 0.4, 40, [(0, 0.2), (0.35, 1), (0.4, 0)]), 0.15) * 0.8, at(strike(r, "stone", 300, 0.3, 0.8, 1.4), 0.52) * 0.7), "deck")


@sound("champions/roche_r", "ult")
def roche_limit(r):
    # Down to one knee at 0.2 s and up again with the ring torn wide open; the pull keeps turning.
    d = 2.6
    swirl = tide(r, d, [(0, 0), (0.15, 1), (1.2, 0.7), (d, 0)], 180, 1200, 0.3) * (0.7 + 0.3 * np.sin(2 * math.pi * 1.9 * tt(d)))
    tear = mix(strike(r, "stone", 130, 1.0, 0.9, 1.8), boom(r, 1.1, 92, 32, 0.28), rubble(r, 1.0, 480) * 0.9)
    return room(r, mix(suck(r, 0.2, 160, 1400, 1.5) * 0.9, at(tear, 0.2) * 1.1, at(swirl, 0.2) * 1.0, at(moon(r, d, 20, [(0, 1), (d, 0.1)], 520), 0.25) * 0.9, at(silver(r, 196, 2.2), 0.25) * 0.9, at(silver(r, 294, 1.8), 0.4) * 0.6), "cave", 0.2)


@sound("champions/roche_passive", -16.0)
def tidal_tithe(r):
    # About twice a second in a fight, so it stays small.
    return room(r, mix(tide(r, 0.4, None, 260, 1300, 0.6) * 0.8, silver(r, 659, 0.4) * 0.6, strike(r, "stone", 900, 0.1, 0.6, 0.8) * 0.3), "tight")


@sound("champions/roche_fall", "land")
def fall(r):
    # The tide goes out, she sits down at 0.6 s, and the ring of moon falls out of the air around her.
    rocks = mix(*[at(mix(strike(r, "stone", r.uniform(340, 900), 0.25, 0.8, 1.3), thump(0.1, 170, 90, 0.03) * 0.5), 0.72 + 0.075 * i + r.uniform(0, 0.04)) * (0.8 - 0.07 * i) for i in range(9)])
    return room(r, mix(tide(r, 1.4, [(0, 0.8), (0.3, 1), (1.4, 0)], 140, 900, 0.2) * 0.7, silver(r, 294, 0.9) * line(0.9, (0, 1), (0.9, 0)) * 0.6, at(mix(thump(0.35, 118, 46, 0.09) * 1.1, cloth(r, 0.3, 1.2)), 0.6), rocks), "deck")
