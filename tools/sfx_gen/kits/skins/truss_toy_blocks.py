"""Toy Blocks (Truss's Deep Space skin): bricks clicking and snapping together,
a toy motor, and a whole bucket poured out on the ultimate."""
from build import sound
from studio import *

ID = "skins/truss_toy_blocks_"


def plastic(r, f=1500, d=0.09, hard=0.85):
    """Hard hollow plastic knocked: a dry clack with no ring to speak of."""
    x = np.zeros(n_of(d))
    for q, a, tau in ((1, 1.0, 0.0085), (1.73, 0.7, 0.006), (2.61, 0.5, 0.0045), (3.9, 0.35, 0.003)):
        x += tone(np.full(n_of(d), f * q * r.uniform(0.97, 1.03)), ph=r.uniform(0, 1)) * decay(d, tau * (1500 / f) ** 0.5, 0.0003) * a
    return x * 0.8 + bp(white(r, d), 1800, 9000) * decay(d, 0.0025, 0.0002) * 2.2 * hard


def snap(r, f=1200):
    """Two bricks pressed home: the studs touch, then the walls grip."""
    return mix(plastic(r, f * 1.5, 0.05, 0.6) * 0.5, at(mix(plastic(r, f, 0.1, 1.0), thud(0.07, 330, 170, 0.014) * 0.8), 0.016))


def bricks(r, d, rate, f=1300, amp=None):
    """Loose bricks knocking on one another and on the floor."""
    def one(q):
        g = f * q.uniform(0.6, 1.9)
        return mix(plastic(q, g, 0.07, q.uniform(0.4, 1.0)), thud(0.05, 300, 160, 0.012) * 0.35)
    return scatter(r, d, rate, one, amp, 0.6) * 0.75


def bounce(r, f, first=0.16, n=5):
    """One brick dropped: tap, tap, tap-tap-tap."""
    out, t, a = [], 0.0, 1.0
    for i in range(n):
        out.append(at(plastic(r, f * r.uniform(0.9, 1.15), 0.08) * a, t))
        t += first * 0.62 ** i
        a *= 0.66
    return mix(*out)


def pop(r, f=520, d=0.09):
    """A spring launcher letting go."""
    return mix(tone(glide(d, f * 0.6, f * 1.9, 0.6)) * decay(d, 0.022, 0.001) * 1.2, plastic(r, 1000, 0.05) * 0.8, smack(r, 0.03, 400, 3500, 0.006) * 0.6)


def key(r, f, d=0.3):
    """A bar of a toy xylophone: his voice, now that he is a toy."""
    return mix(ease_out(tone(np.full(n_of(d), f)) * decay(d, 0.07, 0.001), 0.5), tone(np.full(n_of(d), f * 3.93)) * decay(d, 0.016, 0.0005) * 0.4, plastic(r, 1900, 0.03, 0.4) * 0.25)


def toy_motor(r, d, a=60, b=110):
    """A tiny electric motor in a plastic shell."""
    f = line(d, (0, a), (d * 0.6, b), (d, b * 0.9))
    x = bp(tone(f, shape="saw") + 0.6 * tone(f * 5.03, shape="saw"), 350, 4200) * 0.5
    return (x + bp(pink(r, d), 600, 2500) * np.maximum(0, tone(f)) * 0.5) * bell(d, 0.5, 0.8)


@sound(ID + "attack", "attack", 3)
def attack(r):
    f = r.uniform(0.94, 1.08)
    return room(r, mix(pop(r, 560 * f), at(snap(r, 1250 * f), 0.03) * 0.6, whoosh(r, 0.14, 700, 2600, 0.3, 1.5, 0.2) * 0.4), "tight")


@sound(ID + "hit", "hit", 2)
def attack_hit(r):
    return room(r, mix(plastic(r, 850 * r.uniform(0.95, 1.06), 0.1, 1.0), thud(0.12, 210, 90, 0.03) * 0.9, at(bounce(r, 1500, 0.09, 4), 0.05) * 0.5), "tight")


@sound(ID + "q")
def arc_turret(r):
    # Bricks snap together faster and faster for half a second, a cap goes on at 0.5 s, and the stud blinks twice.
    t, out, k = 0.0, [], 0
    while t < 0.47:
        out.append(at(snap(r, 900 * 1.07 ** k), t) * (0.55 + 0.04 * k))
        t += 0.085 * 0.9 ** k
        k += 1
    cap = mix(snap(r, 700) * 1.3, thud(0.16, 200, 85, 0.04))
    return room(r, mix(mix(*out), at(cap, 0.5), at(key(r, 1174.7), 0.62) * 0.5, at(key(r, 1568.0), 0.72) * 0.5, toy_motor(r, 0.5) * 0.25), "deck")


@sound(ID + "bolt", "attack", 3)
def turret_bolt(r):
    f = r.uniform(0.94, 1.07)
    return room(r, mix(pop(r, 760 * f, 0.07), at(plastic(r, 1900 * f, 0.05), 0.02) * 0.5), "tight", 0.08)


@sound(ID + "w")
def blast_wall(r):
    # One long run of clicks from one end of the wall to the other, done at 0.4 s.
    n = 15
    run = mix(*[at(snap(r, 760 * 1.045 ** i), 0.02 + 0.37 * i / (n - 1)) * (0.6 + 0.02 * i) for i in range(n)])
    set_ = mix(snap(r, 520) * 1.5, plastic(r, 420, 0.16, 1.0) * 0.9, thud(0.28, 165, 58, 0.075) * 1.2, smack(r, 0.05, 500, 4500, 0.01) * 0.7)
    return room(r, mix(run, bricks(r, 0.4, 40, 1500, [(0, 0.2), (0.4, 0.6)]) * 0.4, at(set_, 0.4) * 1.2, at(bounce(r, 1400, 0.13, 5), 0.5) * 0.35), "deck", 0.18)


@sound(ID + "e")
def tripwire(r):
    # One small brick, tossed, and left where someone will find it.
    return room(r, mix(whoosh(r, 0.2, 600, 2100, 0.35, 1.5, 0.2) * 0.6, plastic(r, 1700, 0.05) * 0.4, at(bounce(r, 1350, 0.15, 6), 0.2), at(key(r, 880.0, 0.2), 0.60) * 0.35), "tight")


@sound(ID + "mine", "land")
def tripwire_blast(r):
    return room(r, mix(pop(r, 330, 0.16) * 1.2, smack(r, 0.07, 500, 7500, 0.012), burst(r, 0.45, 150, 52, 0.11), at(bricks(r, 0.7, [(0, 120), (0.7, 8)], 1250, [(0, 1), (0.7, 0.3)]), 0.02) * 1.2), "deck")


@sound(ID + "r", "ult")
def keystone(r):
    # The bucket tips and pours for a second; the castle tower lands on the heap at 1.0 s and pieces skitter off.
    pour = bricks(r, 1.0, [(0, 45), (0.25, 130), (0.85, 170), (1.0, 60)], 1150, [(0, 0.35), (0.4, 0.8), (1.0, 1)])
    wash = bp(pink(r, 1.0), 900, 5200) * slow(r, 1.0, 26, 0.4, 1.0) * line(1.0, (0, 0), (0.3, 0.6), (0.9, 0.9), (1.0, 0.1)) * 0.6
    bucket = mix(plastic(r, 300, 0.2, 0.8), strike(r, "wood", 210, 0.2, 0.6, 1.5) * 0.6)
    down = whoosh(r, 0.45, 1000, 300, 0.92, 1.8, 0.7) * line(0.45, (0, 0.1), (0.45, 1)) * 0.8
    land_ = mix(burst(r, 0.9, 130, 38, 0.24) * 1.2, plastic(r, 330, 0.25, 1.0) * 1.3, snap(r, 480) * 1.4, smack(r, 0.08, 400, 5500, 0.015))
    after = bricks(r, 1.1, [(0, 90), (0.4, 30), (1.1, 4)], 1350, [(0, 1), (1.1, 0.35)])
    fanfare = mix(*[at(key(r, f, 0.45), 0.10 * i) for i, f in enumerate((784.0, 1046.5, 1318.5, 1568.0))])
    return room(r, mix(bucket * 0.8, pour * 0.55, wash * 0.6, at(down, 0.55), at(land_, 1.0) * 1.5, at(after, 1.04) * 0.8, at(fanfare, 1.22) * 0.45), "hangar", 0.15)


@sound(ID + "passive", "soft")
def dug_in(r):
    return room(r, mix(snap(r, 950), at(snap(r, 1250), 0.08) * 0.8, at(key(r, 1046.5), 0.15) * 0.5, at(key(r, 1568.0), 0.23) * 0.5), "tight")


@sound(ID + "loop", "loop", 1, True)
def toy_thrusters(r):
    # A battery motor and a small plastic fan, with a loose brick buzzing somewhere inside.
    d = 6.6
    f = np.full(n_of(d), 95.0) * slow(r, d, 0.7, 0.985, 1.015)
    hum = bp(tone(f, shape="saw") + 0.5 * tone(f * 4.02, shape="saw"), 250, 2600) * 0.30
    fan = bp(pink(r, d), 500, 2600) * (0.55 + 0.45 * tone(np.full(n_of(d), 19.0))) * 0.8
    buzz = bp(np.sign(tone(f * 2)) * white(r, d), 1500, 5000) * slow(r, d, 3, 0.0, 1.0) ** 4 * 0.35
    return mix(hum, fan, buzz, lp(pink(r, d), 220) * 0.5)


@sound(ID + "fall", "land")
def fall(r):
    # The motor runs down, he drops at 0.5 s and comes apart into forty pieces; the last brick rocks to a stop.
    motor_ = toy_motor(r, 0.55, 120, 45) * line(0.55, (0, 1), (0.55, 0.3))
    hit = mix(plastic(r, 380, 0.25, 1.0) * 1.2, thud(0.35, 150, 52, 0.09) * 1.2, smack(r, 0.06, 500, 5000, 0.012), snap(r, 620))
    apart = bricks(r, 1.0, [(0, 110), (0.35, 50), (1.0, 5)], 1150, [(0, 1.1), (1.0, 0.4)])
    second = mix(plastic(r, 520, 0.15), thud(0.2, 170, 75, 0.05), bricks(r, 0.4, 50, 1300, [(0, 0.8), (0.4, 0.2)]) * 0.7)
    return room(r, mix(motor_ * 0.6, at(key(r, 1568.0), 0.05) * 0.4, at(key(r, 1174.7), 0.2) * 0.35, at(key(r, 784.0), 0.38) * 0.3, at(hit, 0.5) * 1.2, at(apart, 0.52), at(second, 0.95) * 0.7, at(bounce(r, 1500, 0.14, 6), 1.35) * 0.6), "deck")
