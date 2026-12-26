"""Desert Fox, Mirage's Deep Space skin: small bells, a string of beads and
quick paws on sand that stop when you listen."""
from build import sound
from kits.skins._desert import *
from studio import *

NAME = "skins/mirage_desert_fox_"
NOTES = (1174.7, 1318.5, 1480.0, 1760.0, 1975.5)


def ting(r, f, d=0.5, ring=0.16):
    """One of the bells on the ears."""
    return strike(r, "bell", f, d, 0.7, ring, 0.004)


def beads(r, d, amp=None, rate=46):
    """A string of glazed beads running through a hand."""
    return scatter(r, d, rate, lambda q: strike(q, "glass", q.uniform(1700, 2700), 0.06, 0.9, 0.05), amp, 0.5) * 0.5


def swish(r, d=0.4, hi=2400):
    """The big tail through the sand."""
    return mix(whoosh(r, d, 300, hi, 0.4, 1.0, 0.4), pour(r, d + 0.15, [(0, 0), (d * 0.45, 1), (d + 0.15, 0)], 3400) * 0.7)


@sound(NAME + "attack", "attack", 3)
def attack(r):
    f = float(r.choice(NOTES[:3]))
    return room(r, mix(ting(r, f, 0.28, 0.08) * 0.7, whoosh(r, 0.17, 600, 2700, 0.3, 1.5, 0.3) * 0.9, beads(r, 0.12, [(0, 1), (0.12, 0)], 70) * 0.8, thud(0.12, 200, 100, 0.03) * 0.7), "tight", 0.18)


@sound(NAME + "hit", "hit", 2)
def attack_hit(r):
    return room(r, mix(strike(r, "glass", 1500, 0.12, 0.9, 0.08) * 0.8, smack(r, 0.05, 700, 5000, 0.010), pour(r, 0.2, [(0, 1), (0.2, 0)], 3600) * 0.7, thud(0.13, 190, 90, 0.03) * 0.7), "tight")


@sound(NAME + "q")
def q(r):
    # The beads go round the ally twice, climbing, and the sand closes.
    climb = mix(*[at(ting(r, f, 0.6, 0.18), 0.05 + 0.09 * i) * 0.6 for i, f in enumerate(NOTES)])
    return room(r, mix(climb, beads(r, 0.8, [(0, 0.4), (0.2, 1), (0.8, 0)]) * 0.9, swish(r, 0.5, 1500) * 0.8, at(gust(r, 0.8, 300, 1000, 0.3), 0.1) * 0.6), "deck", 0.2)


@sound(NAME + "w")
def w(r):
    # The same four paws, and then eight, running two ways.
    one = paws(r, 6, 0.065)
    two = at(paws(r, 6, 0.075, 0.3), 0.12)
    pair = mix(ting(r, NOTES[1], 0.6, 0.2), at(ting(r, NOTES[1] * 1.335, 0.6, 0.2), 0.14) * 0.9, at(ting(r, NOTES[1] * 0.749, 0.6, 0.2), 0.14) * 0.9)
    return room(r, mix(one * 1.4, two * 1.2, pair * 0.6, swish(r, 0.35) * 1.0, at(pour(r, 0.5, [(0, 1), (0.5, 0)], 2800), 0.08) * 0.5), "deck")


@sound(NAME + "e")
def e(r):
    # One swish. Paws leave quickly, softer and softer, and the last bell is held still.
    run = paws(r, 12, 0.055) * 1.3
    run = run * np.linspace(1, 0.1, len(run))
    return room(r, mix(swish(r, 0.32, 3600) * 1.3, at(run, 0.14), jingle(r, 0.2, 40, 2350, [(0, 1), (0.2, 0.2)], 0.05) * 0.8), "deck")


@sound(NAME + "r", "ult")
def ultimate(r):
    # The wind drops, water lies there, and bells answer each other round its edge.
    d = 2.1
    def drip(q):
        k, f = q.uniform(0.05, 0.1), q.uniform(600, 1700)
        return tone(f * (1 + 0.5 * tt(k) / k)) * decay(k, k * 0.3, 0.002) * 0.7
    ring = mix(*[at(ting(r, NOTES[i % 5] * (0.5 if i % 3 == 0 else 1), 0.7, 0.24), 0.18 + 0.12 * i) * (0.8 - 0.07 * i) for i in range(9)])
    pool = swell(r, d, [146.8, 220.0, 293.7, 440.0], [(0, 0), (0.25, 1), (1.2, 0.5), (d, 0)], 1000) * 0.7
    return room(r, mix(thud(0.4, 118, 52, 0.1) * 0.9, gust(r, 1.1, 230, 1200, 0.16) * 1.2, swish(r, 0.6, 2200) * 0.7, ring * 0.7, pool, at(scatter(r, 1.6, [(0, 6), (0.5, 15), (1.6, 6)], drip, [(0, 0.5), (0.5, 1), (1.6, 0.3)], 0.4), 0.3) * 0.6, beads(r, 0.7, [(0, 1), (0.7, 0)]) * 0.5), "cave", 0.2)


@sound(NAME + "passive_lethal_decoy", "soft")
def shimmer_saves(r):
    # The blow finds a string of beads and a heap of sand.
    return room(r, mix(whoosh(r, 0.18, 600, 2600, 0.4, 1.4) * 0.8, beads(r, 0.7, [(0, 1), (0.7, 0.1)], [(0, 90), (0.7, 14)]) * 1.0, pour(r, 0.6, [(0, 1), (0.6, 0)], 2400) * 0.9, at(ting(r, NOTES[4], 0.8, 0.3), 0.05) * 0.6, at(paws(r, 5, 0.06), 0.2) * 0.9), "deck")


@sound(NAME + "passive_decoy_feedback", "soft", 2)
def feedback(r):
    return room(r, mix(pour(r, 0.2, [(0, 1), (0.2, 0)], 4400, 1.4), ting(r, NOTES[4] * 1.19, 0.25, 0.07) * 0.6, smack(r, 0.04, 900, 6000, 0.008) * 0.7), "tight")


@sound(NAME + "fall", "land")
def fall(r):
    # Turns round twice on quick paws, is down in a curl at 1.05 s, one sigh, and the sand comes over from 1.15 s; a last bell.
    return room(r, mix(paws(r, 11, 0.085) * 1.1, jingle(r, 0.9, 32, 2100, [(0, 0.8), (0.9, 0.3)], 0.08) * 0.5, at(mix(thud(0.32, 128, 56, 0.08) * 1.1, cloth(r, 0.4, 0.5) * 1.1, beads(r, 0.3, [(0, 1), (0.3, 0)]) * 0.7), 1.05), at(gust(r, 0.6, 330, 700, 0.25, 1.4), 1.12) * 0.5,
                       at(pour(r, 1.1, [(0, 0), (0.35, 1), (1.1, 0)], glide(1.1, 3400, 1700)), 1.15) * 0.9, at(ting(r, NOTES[0] * 0.75, 0.9, 0.4), 1.7) * 0.4), "deck")
