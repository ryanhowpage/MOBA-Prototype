"""Pegasus, Wingman's Flagship skin: a fairground organ, then hooves of air and
a neigh, then a neigh with a choir of stars behind it."""
from build import sound
from kits.skins._loud import pipe
from kits.skins._midnight import sung
from kits.skins._myths import wing
from studio import *

G = [392.0, 440.0, 493.9, 587.3, 659.3, 784.0, 880.0, 987.8, 1174.7]


def own(slot, d, kind="cast", takes=1, which=(1, 2, 3)):
    """One sound for each form in `which`; the first has the plain name."""
    def add(fn):
        for i, form in enumerate(which):
            most = d[i] if isinstance(d, tuple) else d
            def make(r, form=form, most=most):
                return cut(fn(r, form), most, min(most * 0.3, 0.3))
            make.__module__ = fn.__module__
            sound("skins/wingman_pegasus_%s%s" % (slot, "" if i == 0 else "_%d" % form), kind, takes if i == 0 else 1)(make)
        return fn
    return add


def organ(r, f, d=0.18, bright=1.2):
    """One key of the carousel's organ: a small stopped pipe with a quick shake, and a wheezy one a hair off beside it."""
    c = f * (1 + 0.008 * np.sin(2 * np.pi * 7 * tt(d)))
    amp = [(0, 0), (0.012, 1), (max(0.02, d * 0.75), 0.9), (d, 0)]
    return mix(pipe(r, c, d, amp, 0.12, bright), pipe(r, c * 1.011, d, amp, 0.1, bright) * 0.5) * 0.7


def tune(r, notes, gap, d=0.18):
    return mix(*[at(organ(r, f, d), gap * i) for i, f in enumerate(notes)])


def clop(r, k=1.0):
    """A wooden hoof on a wooden floor."""
    return mix(strike(r, "wood", 420 * r.uniform(0.95, 1.05), 0.1, 0.8, 0.8), thud(0.12, 190, 90, 0.03) * 0.8) * k


def hoof(r, k=1.0):
    """A hoof that lands on air: a round soft beat with a puff round it."""
    return mix(thud(0.2, 165 * r.uniform(0.93, 1.07), 66, 0.045) * 1.1, bp(pink(r, 0.16), 350, 1900) * bell(0.16, 0.2, 1.4) * 2.2, strike(r, "wood", 300, 0.08, 0.3, 0.6) * 0.35) * k


def gallop(r, times, fn=hoof, k=1.0):
    """Three beats and a rest."""
    return mix(*[at(fn(r, k * (1.0, 0.8, 1.1)[i % 3]), t) for i, t in enumerate(times)])


def neigh(r, d=0.8, f=900.0, amp=None):
    """A horse calling: it leaps up, shakes, and runs down in laughs of breath."""
    c = f * line(d, (0, 0.62), (d * 0.14, 1.3), (d * 0.4, 1.12), (d * 0.75, 0.8), (d, 0.5))
    shake = np.sin(2 * np.pi * np.cumsum(line(d, (0, 17), (d, 11))) / SR)
    c = c * (1 + 0.055 * shake * line(d, (0, 0.2), (d * 0.3, 1), (d, 1)))
    x = lp(tone(c, shape="saw"), 5200) * 0.5 + tone(c) * 0.35 + tone(c * 2) * 0.2
    x = bp(x, 700, 1500) * 1.1 + bp(x, 2100, 3400) * 0.8 + x * 0.25
    throat = 1 - 0.55 * line(d, (0, 0), (d * 0.3, 1), (d, 1)) * (0.5 - 0.5 * shake)
    air = bp(white(r, d), 1200, 5200) * 0.35 * line(d, (0, 0.4), (d, 1.0))
    return (x + air) * throat * line(d, *(amp or [(0, 0), (0.04, 1), (d * 0.6, 0.75), (d, 0)]))


def snort(r, k=1.0):
    d = 0.24
    return bp(white(r, d), 400, 2600) * bell(d, 0.25, 1.1) * (0.55 + 0.45 * np.sin(2 * np.pi * 34 * tt(d))) * 1.8 * k


def stars(r, d, notes, amp=None):
    """The choir of stars: a high soft chord with small glass on it."""
    return mix(sung(r, d, notes, amp or [(0, 0), (d * 0.25, 1), (d * 0.6, 0.7), (d, 0)]) * 1.1, shimmer(r, d, [f * 2 for f in notes], [(0, 0.8), (d, 0)], 16) * 0.4)


def chips(r, d=0.2):
    return scatter(r, d, [(0, 90), (d, 15)], lambda q: strike(q, "wood", q.uniform(900, 2200), 0.05, 0.9, 0.6), [(0, 1), (d, 0.2)], 0.5) * 0.6


@own("attack", (0.28, 0.28, 0.32), "attack")
def attack(r, f):
    # Two rounds: two short pipes, two hooves, two stars.
    k = r.uniform(0.97, 1.03)
    pair = lambda one: mix(one(0), at(one(1), 0.055) * 0.8)
    if f == 1:
        x = mix(pair(lambda i: organ(r, G[5 + i] * k, 0.09)), pair(lambda i: clop(r)) * 0.8)
    else:
        x = mix(pair(lambda i: hoof(r)), whoosh(r, 0.2, 700, 2800, 0.25, 1.5, 0.3))
        if f == 3:
            x = mix(x * 0.85, at(strike(r, "glass", 1568 * k, 0.25, 0.6, 0.3), 0.02) * 0.6)
    return room(r, mix(x, smack(r, 0.05, 700, 6000, 0.007)), "tight")


@own("passive", (0.32, 0.36), "soft", 1, (1, 3))
def cover(r, f):
    if f == 1:
        return room(r, mix(organ(r, G[7], 0.1), at(organ(r, G[8], 0.14), 0.07), clop(r, 0.6)), "tight")
    return room(r, mix(hoof(r, 0.7), at(strike(r, "glass", 1976, 0.28, 0.5, 0.3), 0.03) * 0.6, at(strike(r, "glass", 2349, 0.24, 0.5, 0.3), 0.09) * 0.5), "tight")


@own("q", (0.65, 0.65, 0.8))
def marker_burst(r, f):
    # Eight rounds, 0.04 to 0.36 s: a run up the keys, a charge, a charge with a star at the end of it.
    at_ = [0.04 + 0.04 * i for i in range(8)]
    zip_ = sweep_filter(white(r, 0.45), glide(0.45, 700, 4800, 1.2), 1.8) * bell(0.45, 0.7, 1.0) * 1.1
    if f == 1:
        x = mix(*[at(organ(r, G[i], 0.09), t) for i, t in enumerate(at_)], *[at(clop(r, 0.45), t) for t in at_[::2]])
    else:
        x = mix(gallop(r, at_, hoof, 0.75), snort(r, 0.6))
        if f == 3:
            x = mix(x, at(stars(r, 0.42, (1174.7, 1760.0)), 0.3) * 0.9)
    return room(r, mix(x, zip_), "deck")


@own("q_impact", (0.38, 0.45), "hit", 1, (1, 3))
def marked(r, f):
    base = mix(smack(r, 0.06, 500, 6500, 0.01) * 1.1, thud(0.2, 185, 70, 0.05))
    if f == 1:
        return room(r, mix(base, at(mix(strike(r, "bell", 1175, 0.3, 0.8, 0.12), at(strike(r, "bell", 1568, 0.28, 0.8, 0.12), 0.06)), 0.02) * 0.5, chips(r)), "tight")
    draw = mix(*[at(strike(r, "glass", g, 0.24, 0.6, 0.3), 0.035 * i) for i, g in enumerate((1175, 1319, 1568, 1760, 2349))])
    return room(r, mix(base, at(draw, 0.02) * 0.55), "tight")


@own("w", (0.95, 0.95, 1.1))
def cloud(r, f):
    # He rolls; the cloud opens at 0.08 s.
    d = 0.85
    roll = whoosh(r, 0.5, 300, 1900, 0.4) * 0.9
    if f == 1:
        x = mix(tune(r, (G[4], G[2], G[4], G[5]), 0.09, 0.12), at(chips(r, 0.6), 0.08) * 1.4)
    elif f == 2:
        x = mix(wing(r, 0.3, 1.2) * 1.2, at(wing(r, 0.3, 1.1), 0.22), at(bp(white(r, d), 1800, 6500) * slow(r, d, 24, 0.1, 1.0) * line(d, (0, 0.8), (d, 0)), 0.08) * 0.8, at(snort(r, 0.6), 0.1))
    else:
        x = mix(wing(r, 0.35, 1.2), at(stars(r, 0.95, (587.3, 880.0, 1318.5)), 0.08) * 1.1)
    return room(r, mix(roll, x, at(thud(0.2, 160, 75, 0.05), 0.07) * 0.6), "deck")


@own("e", (0.85, 0.85), "cast", 1, (1, 2))
def form_up(r, f):
    if f == 1:
        # The carousel starts to turn: um-pa, um-pa, quicker each time.
        return room(r, mix(tune(r, (G[0], G[4], G[1], G[5], G[2], G[6]), 0.105, 0.12), whoosh(r, 0.55, 300, 1900, 0.45) * 0.7, gallop(r, (0.0, 0.1, 0.21, 0.42, 0.52, 0.63), clop, 0.5)), "deck")
    return room(r, mix(gallop(r, (0.0, 0.09, 0.18, 0.33, 0.42, 0.51), hoof), whoosh(r, 0.6, 300, 2100, 0.45), at(wing(r, 0.3, 1.2), 0.45)), "deck")


@own("e_land", (0.45, 0.5), "land", 1, (1, 3))
def at_the_shoulder(r, f):
    if f == 1:
        return room(r, mix(mix(*[organ(r, g, 0.3) for g in (G[0], G[2], G[3])]) * 0.7, thud(0.22, 150, 70, 0.06) * 0.8), "deck")
    return room(r, mix(hoof(r), stars(r, 0.45, (784.0, 1174.7), [(0, 0), (0.05, 1), (0.45, 0)])), "deck")


@own("e_break", 0.4, "soft", 1, (1,))
def breaks_off(r, f):
    return room(r, mix(wing(r, 0.3, 1.0), at(hoof(r, 0.6), 0.02), at(hoof(r, 0.6), 0.12)), "tight")


@own("r", (1.65, 1.95), "ult", 1, (2, 3))
def scramble(r, f):
    # He rears and calls, goes over the top (0.75 s), and five more come down at a gallop.
    herd = mix(*[at(gallop(r, (0.0, 0.08, 0.16, 0.29, 0.37), hoof, 0.55), 0.6 + 0.13 * i) for i in range(5)])
    x = mix(neigh(r, 0.85, 860) * 1.1, wing(r, 0.4, 1.5) * 0.9, at(wing(r, 0.4, 1.5), 0.35), whoosh(r, 0.9, 260, 1700, 0.7) * 0.8, herd, at(boom(r, 0.7, 105, 40, 0.18), 0.7) * 0.7)
    if f == 3:
        x = mix(x * 0.85, at(stars(r, 1.3, (587.3, 880.0, 1174.7, 1480.0), [(0, 0), (0.25, 1), (0.8, 0.8), (1.3, 0)]), 0.5) * 1.5)
    return room(r, x, "hangar", 0.15)


@own("paid", 0.32, "soft", 1, (1,))
def paid(r, f):
    return room(r, mix(strike(r, "bell", 1568, 0.25, 0.8, 0.12) * 0.6, at(strike(r, "bell", 1175, 0.25, 0.8, 0.14), 0.06) * 0.6, thud(0.16, 175, 75, 0.04), smack(r, 0.05, 500, 6000, 0.01)), "tight")


@own("miss", 0.28, "soft", 1, (1,))
def astray(r, f):
    return room(r, mix(whoosh(r, 0.25, 900, 3800, 0.3), chips(r, 0.12) * 0.5), "tight")


@own("block", 0.42, "hit", 1, (1,))
def takes_the_hit(r, f):
    return room(r, mix(strike(r, "wood", 260, 0.25, 0.9, 1.0) * 1.1, smack(r, 0.08, 250, 4000, 0.018), thud(0.24, 150, 60, 0.06), at(snort(r, 0.7), 0.08)), "deck")


@own("fall", 1.6, "land", 1, (1,))
def lies_down(r, f):
    # A tired breath as the forelegs fold (0.1 to 0.67 s); the side is down at 0.85 s, the rider
    # slides off by 1.14 s, and the wing closes over both from 1.06 to 1.58 s.
    down = mix(thud(0.35, 125, 50, 0.1) * 1.2, strike(r, "wood", 200, 0.25, 0.5, 0.8) * 0.6, cloth(r, 0.25, 0.9))
    rider = mix(thud(0.2, 170, 72, 0.05), cloth(r, 0.22, 0.8), strike(r, "steel", 520, 0.12, 0.4, 0.08) * 0.25)
    return room(r, mix(neigh(r, 0.75, 560, [(0, 0), (0.08, 0.7), (0.75, 0)]) * 0.7, at(hoof(r, 0.6), 0.3), at(hoof(r, 0.6), 0.55), at(down, 0.84) * 1.2, at(rider, 1.12) * 0.7, at(snort(r, 0.5), 0.92), at(wing(r, 0.5, 1.4), 1.06) * 0.9), "cave", 0.1)


@sound("skin_cues/wingman_pegasus_kill", "soft")
def kill(r):
    # He goes once round the edge of the screen in under a second, and the stars light behind him.
    lit = mix(*[at(strike(r, "glass", g, 0.35, 0.5, 0.35), 0.08 * i) * 0.45 for i, g in enumerate((880, 1174.7, 1318.5, 1568, 1760, 2093, 2349, 2637))])
    return cut(room(r, mix(gallop(r, (0.0, 0.08, 0.16, 0.28, 0.36, 0.44, 0.56, 0.64, 0.72), hoof, 0.8), lit, at(stars(r, 0.8, (587.3, 880.0, 1174.7)), 0.2)), "deck"), 1.05, 0.3)
