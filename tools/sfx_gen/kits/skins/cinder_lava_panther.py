"""Lava Panther (Cinder): a low growl, claws of volcanic glass, and lava skin
ticking as it cools."""
from build import sound
from studio import *
from kits.skins._fire_rock import *

ID = "skins/cinder_lava_panther_"


def growl(r, d, a=58, b=44, amp=None, rasp=0.7):
    return throat(r, d, glide(d, a, b), (330, 760, 1900), rasp, amp)


def molten(r, d, amp=None):
    """Lava showing through: a thick low bubble under a soft roar."""
    pops = scatter(r, d, 26, lambda q: tone(glide(0.05, q.uniform(150, 260), q.uniform(330, 560))) * decay(0.05, 0.014, 0.002), amp, 0.4) * 0.6
    return mix(fire(r, d, 0.9, amp, 0.6) * 0.8, pops)


@sound(ID + "attack", "attack", 3)
def attack(r):
    k = r.uniform(0.92, 1.1)
    return room(r, mix(whoosh(r, 0.12, 300, 1500, 0.45, 1.2, 0.4) * 0.8, at(claw(r, 0.1, k), 0.03), at(glass(r, 820 * k, 0.2), 0.055) * 0.8, at(growl(r, 0.22, 78 * k, 60, [(0, 0.8), (0.22, 0)]), 0.0) * 0.45), "tight")


@sound(ID + "q")
def claws(r):
    # Both paws rake flat from 0.03 to 0.09 s; the marks burn behind them.
    return room(r, mix(growl(r, 0.42, 92, 56, [(0, 0.7), (0.06, 1), (0.42, 0)]) * 0.8, whoosh(r, 0.2, 260, 1700, 0.4, 1.1, 0.7), at(claw(r, 0.17, 0.85) * 1.2, 0.03), at(claw(r, 0.15, 1.1), 0.075), at(molten(r, 0.5, [(0, 1), (0.5, 0)]), 0.08) * 0.7, at(tick(r, 0.5, 22), 0.2) * 0.5), "deck")


@sound(ID + "q_impact", "hit", 2)
def claws_hit(r):
    return room(r, mix(thud(0.22, 190, 65, 0.05), claw(r, 0.1, 1.15), glass(r, 700 * r.uniform(0.94, 1.07), 0.25) * 0.8, at(molten(r, 0.28, [(0, 0.9), (0.28, 0)]), 0.02) * 0.6), "tight")


@sound(ID + "w")
def spikes(r):
    # The cracks draw breath, then glass stands up out of every one of them at 0.1 s.
    up = mix(*[at(glass(r, 420 * 1.13 ** i, 0.3) * (1.0 - 0.05 * i), 0.1 + 0.024 * i) for i in range(9)])
    return room(r, mix(suck(r, 0.1, 150, 1300) * 0.8, at(burst(r, 0.55, 125, 44, 0.13), 0.1), at(up, 0) * 0.9, at(molten(r, 0.7, [(0, 1), (0.7, 0)]), 0.1), at(tick(r, 0.6, 26, 1500), 0.4) * 0.7), "deck")


@sound(ID + "e")
def pounce(r):
    # One spring and a rush of hot air, gone in 0.25 s; the floor cracks open behind her.
    return room(r, mix(thud(0.14, 170, 70, 0.035) * 0.8, growl(r, 0.3, 105, 74, [(0, 1), (0.3, 0)], 0.6) * 0.6, whoosh(r, 0.3, 260, 1900, 0.45, 1.1, 0.9) * 1.1, at(rubble(r, 0.3, 700), 0.04) * 0.5, at(molten(r, 0.45, [(0, 0.8), (0.45, 0)]), 0.07) * 0.7, at(tick(r, 0.4, 20), 0.25) * 0.5), "deck")


@sound(ID + "r", "ult")
def hunt(r):
    # The roar opens at once, she leaves the ground at 0.09 s and is across by 0.45 s with the floor splitting behind her.
    d = 1.25
    f = line(d, (0, 62), (0.12, 118), (0.45, 104), (d, 48))
    roar = throat(r, d, f, (460, 1050, 2300), 0.9, [(0, 0.3), (0.08, 1), (0.5, 0.9), (d, 0)])
    split = mix(*[at(mix(glass(r, 520 * r.uniform(0.8, 1.3), 0.25), rubble(r, 0.2, 480) * 0.6), 0.1 + 0.05 * i) for i in range(8)])
    return room(r, mix(roar * 1.2, at(thud(0.3, 150, 48, 0.08), 0.08), at(whoosh(r, 0.5, 220, 1600, 0.5, 1.0, 1.0), 0.06) * 0.9, split * 0.6, at(molten(r, 1.1, [(0, 0.3), (0.3, 1), (1.1, 0)]), 0.12) * 0.8, at(tick(r, 0.9, 24, 1400), 0.8) * 0.6), "hangar", 0.15)


@sound(ID + "r_impact", "hit", 2)
def hunt_hit(r):
    k = r.uniform(0.94, 1.07)
    return room(r, mix(thud(0.3, 170, 52, 0.08) * 1.1, claw(r, 0.13, 0.9), at(claw(r, 0.12, 1.2), 0.05), glass(r, 560 * k, 0.35), at(growl(r, 0.25, 96 * k, 66, [(0, 1), (0.25, 0)]), 0.01) * 0.5), "deck")


@sound(ID + "fall", "land")
def fall(r):
    # The growl runs out of breath as she cools; the last paw is set down at 1.03 s, she locks at 1.27 s, and one clink at 1.42 s.
    last = growl(r, 1.0, 66, 30, [(0, 0.8), (0.35, 0.6), (1.0, 0)], 0.8)
    set_ = mix(*[at(ice_crack(r, 0.25, 900 * r.uniform(0.8, 1.2), 1.0, 9), 0.18 + 0.2 * i) * (0.35 + 0.15 * i) for i in range(5)])
    paw = mix(thud(0.18, 150, 62, 0.045), glass(r, 520, 0.2) * 0.6)
    lock = mix(thud(0.3, 140, 50, 0.08), glass(r, 380, 0.4), at(glass(r, 610, 0.3), 0.04) * 0.7, ice_crack(r, 0.2, 700, 1.0, 8) * 0.5)
    clink = mix(glass(r, 1250, 0.35), at(glass(r, 1480, 0.3), 0.1) * 0.5)
    return room(r, mix(last * 0.7, set_ * 0.4, at(paw, 1.03) * 0.6, at(lock, 1.27) * 1.3, at(tick(r, 0.5, 24), 1.3) * 0.8, at(clink, 1.42) * 0.8), "deck")
