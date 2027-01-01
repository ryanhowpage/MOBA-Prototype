"""Never Forgets, Matriarch's Flagship skin. Old Stone: stone grinding on stone.
Gold In The Cracks: bronze bells ring where it breaks. Every Name: a low herd
answers her, from far away."""
from build import sound
from kits.matriarch import call as brass_call
from kits.skins._desert import gong, short
from studio import *

NAME = "skins/matriarch_never_forgets_"
## Her bells, low to high: one chord, so any two agree.
BELLS = (146.8, 220.0, 293.7, 370.0, 440.0)


def own(slot, kind="cast", takes=1, forms=(1, 2, 3)):
    def add(fn):
        for f in forms:
            def make(r, f=f):
                return fn(r, f)
            make.__module__ = fn.__module__
            sound(NAME + slot + ("" if f == 1 else "_%d" % f), kind, takes)(make)
        return fn
    return add


def grind(r, d, amp=None, size=1.0):
    """One great block drawn over another."""
    amp = amp or [(0, 0), (d * 0.25, 1), (d * 0.8, 0.8), (d, 0)]
    slip = slow(r, d, 30, 0.15, 1.0) ** 1.5
    return mix(bp(pink(r, d), 130 / size, 900 / size) * slip * 2.2, groan(r, d, 54 / size, 1.0, None, (190, 460, 980)) * 0.7, bp(white(r, d), 1500, 4800) * slip * 0.18) * line(d, *amp)


def foot(r, size=1.0):
    """A stone foot on a stone floor."""
    return mix(thud(0.4, 118 / size, 38, 0.10) * 1.1, strike(r, "stone", 165 / size, 0.35, 0.85, 1.5), strike(r, "stone", 390 / size, 0.16, 0.9, 1.0) * 0.5, smack(r, 0.05, 300, 2800, 0.012) * 0.6)


def ring(r, notes, gap=0.05, d=0.9, k=1.0):
    return mix(*[at(gong(r, f, d, 0.32, 0.5), gap * i) * (1 - 0.1 * i) for i, f in enumerate(notes)]) * k


def answer(r, d=0.8, k=1.0):
    """The rest of them, over the hill: three low calls that lean on each other."""
    x = [at(lp(brass_call(r, d * 0.8, line(d * 0.8, (0, 150 * m), (d * 0.2, 215 * m), (d * 0.8, 140 * m)), [(0, 0), (d * 0.15, 1), (d * 0.5, 0.8), (d * 0.8, 0)], 0.3, 0.2), 1500, 1), t) for m, t in ((1.0, 0.0), (1.26, 0.07), (1.5, 0.15))]
    return mix(*x) * 0.7 * k


def nothing():
    return np.zeros(8)


@own("attack", "attack", 2, (1, 2))
def attack(r, form):
    # A swing of a stone head.
    bell_ = at(gong(r, float(r.choice(BELLS[2:])), 0.32, 0.12, 0.6), 0.105) * 0.7 if form == 2 else nothing()
    return short(room(r, mix(whoosh(r, 0.28, 120, 680, 0.45) * 0.7, at(mix(foot(r, 0.8) * 0.9, rubble(r, 0.18, 480, 40) * 0.5), 0.1), bell_), "deck"), 0.44)


@sound(NAME + "passive", "soft")
def passive(r):
    return short(room(r, mix(grind(r, 0.4, [(0, 0), (0.08, 1), (0.4, 0)], 0.8), at(rubble(r, 0.35, 620, 26), 0.06) * 0.6), "deck"), 0.52)


@own("q", "cast", 1, (1, 2))
def q(r, form):
    # Both back feet at 0.1 s; blocks go flying, or gold runs into the break.
    gold = at(ring(r, BELLS[:3], 0.045, 0.8), 0.12) * 0.75 if form == 2 else nothing()
    return short(room(r, mix(grind(r, 0.14, [(0, 0.4), (0.1, 1), (0.14, 0)]) * 0.7, at(foot(r, 1.05), 0.1) * 1.1, at(foot(r, 0.95), 0.125) * 0.8, at(rubble(r, 0.6, 380, [(0, 34), (0.6, 5)]), 0.13) * 0.8, gold), "hangar", 0.14), 0.92)


@sound(NAME + "q_impact", "hit")
def q_impact(r):
    return short(room(r, mix(foot(r, 0.85), rubble(r, 0.2, 520, 40) * 0.6), "deck"), 0.4)


@sound(NAME + "w")
def w(r):
    # A statue stands up on its back feet.
    d = 0.52
    return short(room(r, mix(grind(r, d, [(0, 0.2), (0.4, 1), (d, 0)]), at(rubble(r, 0.4, 560, 18), 0.08) * 0.5), "deck"), 0.55)


@own("call", "land")
def call(r, form):
    # The stamp and the call. Bells under it, and at the end somebody answers.
    d = 0.95
    f = line(d, (0, 300), (0.07, 470), (0.3, 540), (0.65, 480), (d, 270)) * (0.92 if form == 1 else 1.0)
    voice = brass_call(r, d, f, [(0, 0), (0.03, 1), (0.6, 0.9), (d, 0)], (0.75, 0.5, 0.4)[form - 1])
    under = grind(r, 0.6, [(0, 1), (0.6, 0)]) * 0.9 if form == 1 else ring(r, BELLS[:4], 0.06, 1.1) * 0.8
    herd = at(answer(r, 0.95), 0.62) * 0.9 if form == 3 else nothing()
    return short(room(r, mix(foot(r, 1.15), voice * 1.1, under, herd), "hangar", 0.2), 1.12 if form < 3 else 1.5)


@sound(NAME + "e")
def e(r):
    roll = mix(*[at(foot(r, 0.95 + 0.05 * (i % 2)), t) * (0.55 + 0.07 * i) for i, t in enumerate((0.0, 0.13, 0.25, 0.36, 0.46, 0.55))])
    return short(room(r, mix(roll * 0.9, grind(r, 0.7, [(0, 0.6), (0.3, 1), (0.7, 0)]) * 0.6, whoosh(r, 0.7, 110, 560, 0.55) * 0.5), "deck"), 0.76)


@sound(NAME + "lift", "soft")
def lift(r):
    # Someone sits down on the stone seat, and the two bronze lamps swing.
    return short(room(r, mix(strike(r, "stone", 210, 0.25, 0.7, 1.4), grind(r, 0.18) * 0.4, at(gong(r, 587, 0.35, 0.12), 0.08) * 0.5, at(gong(r, 698, 0.3, 0.12), 0.15) * 0.35), "tight"), 0.42)


@own("r", "ult")
def ultimate(r, form):
    # A stamp at 0.22 s and the call; the herd comes through from 0.55 s. In the
    # last form it is everyone she ever knew, and they call back as they pass.
    voice = brass_call(r, 0.85, line(0.85, (0, 280), (0.08, 430), (0.35, 510), (0.85, 290)), [(0, 0), (0.04, 1), (0.55, 0.85), (0.85, 0)], (0.75, 0.55, 0.45)[form - 1])
    feet = scatter(r, 1.3, [(0, 9), (0.4, 24), (0.9, 22), (1.3, 5)], lambda q: foot(q, q.uniform(0.85, 1.25)) * q.uniform(0.5, 1.0), [(0, 0.25), (0.4, 1), (0.85, 0.9), (1.3, 0.15)], 0.5)
    parts = [grind(r, 0.3, [(0, 0.4), (0.2, 1), (0.3, 0)]) * 0.7, at(foot(r, 1.25), 0.22), at(voice, 0.27), at(feet, 0.55) * 0.75, at(rubble(r, 1.1, 360), 0.62) * 0.5]
    if form == 1:
        parts.append(at(grind(r, 1.2, None, 1.2), 0.55) * 0.8)
    else:
        parts.append(at(ring(r, BELLS, 0.13, 1.0), 0.5) * (0.8 if form == 2 else 0.5))
    if form == 3:
        parts.append(at(answer(r, 1.0), 0.8) * 1.2)
    return short(room(r, mix(*parts), "hangar", 0.18), 1.8 if form < 3 else 1.92)


KNEES, DOWN, LAMP = 0.70, 1.12, 1.32


@sound(NAME + "fall", "land")
def fall(r):
    # Her front knees, then all of her; she turns to stone until 1.45 s, and one lamp rings as it lights.
    down = mix(thud(0.6, 98, 34, 0.18) * 1.2, strike(r, "stone", 112, 0.6, 0.8, 1.8) * 1.1, rubble(r, 0.5, 420, [(0, 30), (0.5, 4)]) * 0.6)
    return short(room(r, mix(grind(r, 1.45, [(0, 0.5), (0.1, 0.7), (0.5, 0.6), (0.9, 1), (1.45, 0)]) * 0.5, at(foot(r, 1.0), KNEES) * 0.35, at(foot(r, 1.05), KNEES + 0.05) * 0.25, at(down, DOWN) * 2.0, at(gong(r, 293.7, 0.6, 0.25, 0.3), LAMP) * 0.6), "deck"), 1.85)
