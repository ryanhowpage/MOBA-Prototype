"""Moon Rabbit, Parsec's Deep Space skin: a wooden mallet, twice, always in
time, with a plucked tune and soft bells over it."""
from build import sound
from studio import *
from kits.skins._festival import *

NAME = "skins/parsec_moon_rabbit_"
G = 784.0
P = [G * x for x in (1.0, 1.1225, 1.2599, 1.4983, 1.6818, 2.0)]


def bar_of(r, f, d=0.5):
    """A wooden bar of a little xylophone, with a round tail."""
    return fade(mix(tone(np.full(n_of(d), f)) * decay(d, 0.13, 0.001), tone(np.full(n_of(d), f * 3.98)) * decay(d, 0.02, 0.0006) * 0.35, strike(r, "wood", f * 0.7, 0.05, 0.9, 0.7) * 0.3))


def tune(r, notes, step, f=1.0, d=0.45):
    return mix(*[at(bar_of(r, P[n] * f, d), step * i) * 0.96 ** i for i, n in enumerate(notes)])


def spring(r, d=0.3, a=240, b=560):
    f = glide(d, a, b) * (1 + 0.10 * np.sin(2 * math.pi * glide(d, 34, 16) * tt(d)))
    return fade((tone(f, shape="saw") * 0.5 + tone(f * 2.02) * 0.4) * decay(d, 0.09, 0.002)) * 0.8


def boing(r, d=0.3):
    return mix(spring(r, d), strike(r, "steel", 620, d, 0.6, 0.12) * 0.3)


def dough(r, d=0.12):
    """Rice dough letting go of the wood."""
    return bp(white(r, d), 300, 2200) * decay(d, 0.03, 0.006) * (0.6 + 0.4 * np.sin(2 * math.pi * 60 * tt(d))) * 1.2


@sound(NAME + "attack", "attack", 3)
def attack(r):
    return room(r, mix(whoosh(r, 0.12, 500, 2000, 0.6, 1.4, 0.4) * 0.6, at(mallet(r, 330 * r.uniform(0.94, 1.06), 0.9), 0.05), at(dough(r), 0.07) * 0.4), "tight", 0.18)


@sound(NAME + "q")
def q(r):
    return room(r, mix(boing(r, 0.28), whoosh(r, 0.45, 420, 2600, 0.4, 1.2, 0.5) * 1.2, at(tune(r, (0, 2, 3, 5), 0.05), 0.02) * 0.45, thud(0.2, 170, 80, 0.05) * 0.6), "deck")


@sound(NAME + "q_impact", "hit", 2)
def q_impact(r):
    return room(r, mix(mallet(r, 250, 1.4) * 1.1, thud(0.3, 170, 62, 0.08), at(mallet(r, 330, 0.8), 0.12) * 0.45, at(dough(r), 0.03) * 0.6), "tight")


@sound(NAME + "w")
def w(r):
    # Twice, always in time: 0.03 s and 0.16 s. Then everyone in reach looks.
    pounds = mix(at(mallet(r, 270, 1.2), 0.03), at(mallet(r, 300, 1.3), 0.16) * 1.1)
    bell_ = mix(strike(r, "bell", 392, 1.1, 0.5, 0.20) * 0.6, strike(r, "bell", 784, 0.9, 0.5, 0.12) * 0.35)
    return room(r, mix(pounds, at(bell_, 0.17) * 0.7, at(tune(r, (5, 3, 5), 0.13), 0.29) * 0.4, at(burst(r, 0.4, 140, 56, 0.09), 0.16) * 0.5), "deck")


@sound(NAME + "e")
def e(r):
    return room(r, mix(boing(r, 0.4) * 1.1, silk(r, 0.35, 500, 3400, 0.35) * 0.8, tune(r, (0, 3, 5), 0.055) * 0.5), "tight")


@sound(NAME + "r", "ult")
def ultimate(r):
    # He crouches, hops at 0.2 s, and the moon turns over him until he comes down at 1.5 s.
    d = 1.5
    moon = swell(r, d, [P[0] * 0.5, P[3] * 0.5, P[2]], [(0, 0), (0.35, 0.8), (1.2, 1.0), (d, 0)], 2200)
    song = tune(r, (0, 2, 3, 5, 3, 4, 5), 0.16, 1.0, 0.6)
    fall_ = whoosh(r, 0.55, 700, 2600, 0.9, 1.5, 0.3)
    return room(r, mix(at(boing(r, 0.5), 0.14) * 1.2, burst(r, 0.5, 140, 58, 0.10) * 0.5, moon * 0.9, at(song, 0.22) * 0.55, shimmer(r, d, [P[5], P[3] * 2, P[2] * 2], [(0, 0), (0.6, 1), (d, 0.2)], 16) * 0.6, at(fall_, 0.95) * 0.8), "hangar", 0.18)


@sound(NAME + "land", "ult_land")
def land(r):
    # The biggest mallet there is, and the three after it.
    rest = mix(*[at(mallet(r, 290 + 30 * i, 1.0), 0.2 + 0.1 * i) * (0.6 - 0.08 * i) for i in range(3)])
    cakes = scatter(r, 0.6, [(0, 26), (0.6, 8)], lambda q: mix(thud(0.07, 300, 170, 0.018) * 0.6, dough(q, 0.05) * 0.5), None, 0.5)
    return room(r, mix(burst(r, 0.9, 120, 42, 0.2), mallet(r, 190, 2.0) * 1.2, rest, at(cakes, 0.25) * 0.4, at(strike(r, "bell", 294, 1.4, 0.5, 0.25), 0.01) * 0.45, at(tune(r, (5, 3, 0), 0.10, 1.0, 0.6), 0.5) * 0.3), "hangar", 0.2)


@sound(NAME + "passive_dash_guard", "soft")
def guard(r):
    return room(r, mix(mallet(r, 420, 0.7) * 0.7, at(tune(r, (3, 5), 0.07), 0.03) * 0.8, shimmer(r, 0.35, [P[5], P[3] * 2], None, 24) * 0.5), "tight")


@sound(NAME + "loop", "loop", 1, True)
def loop(r):
    # A quiet night: moonlight, and one small bell now and then.
    d = 4.0
    k = np.round(np.array([P[0] * 0.25, P[3] * 0.25, P[0] * 0.5]) * d) / d
    pad = sum(tone(np.full(n_of(d), f)) * slow(r, d, 0.5, 0.35, 1.0) * a for f, a in zip(k, (0.7, 0.5, 0.35)))
    bells = mix(np.zeros(n_of(d)), *[at(bar_of(r, P[n], 0.7), t) * a for t, n, a in ((0.6, 3, 0.35), (2.2, 5, 0.22), (3.1, 2, 0.28))])[:n_of(d)]
    return mix(pad * 0.5, bells * 0.7, bp(pink(r, d), 400, 1600) * slow(r, d, 0.6, 0.2, 0.5) * 0.35)


@sound(NAME + "fall", "land")
def fall(r):
    # The mallet slips and lands at 0.7 s, he sits down at 0.85, the mallet bounces once, and the tune goes down with the moon.
    t, notes = 0.0, []
    for n, gap in zip((5, 4, 3, 2, 0), (0.2, 0.27, 0.38, 0.5, 0)):
        notes.append(at(bar_of(r, P[n], 0.6), t))
        t += gap
    down = mix(thud(0.35, 125, 56, 0.09), cloth(r, 0.3, 0.7) * 0.8)
    return room(r, mix(mix(*notes) * 0.7, at(down, 0.85), at(mallet(r, 260, 0.9), 0.7) * 0.6, at(mallet(r, 310, 0.6), 0.97) * 0.3, at(swell(r, 0.9, [P[0] * 0.5, P[2] * 0.5], [(0, 0.6), (0.9, 0)], 1500), 0.9) * 0.5), "cave", 0.16)
