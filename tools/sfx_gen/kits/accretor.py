"""Accretor: a magnet core wearing a scrap yard. Hull plates, girders and rock, and the hollow tank in the middle of it."""
from build import sound
from studio import *


def tank(r, size=1.0, d=1.0):
    """His own drum: an empty freight tank struck through all the rubble round it."""
    return mix(strike(r, "plate", 118 / size, d, 0.6, 1.5), strike(r, "iron", 87 / size, d, 0.45, 0.9) * 0.7, thump(0.4, 120 / size, 40, 0.11, 1.8) * 0.9)


def hull(r, size=1.0, d=0.45):
    """A torn plate or a girder end banging home."""
    f = r.uniform(190, 420) / size
    return mix(strike(r, "plate", f, d, 0.9, 0.7), strike(r, "stone", f * 1.7, 0.12, 0.9, 1.2) * 0.6, smack(r, 0.05, 500, 5500, 0.009) * 0.6)


def scrap(r, d, rate=26, amp=None):
    """Wreckage tumbling: rock and metal by turns, big pieces among small."""
    def bit(q):
        if q.random() < 0.5:
            return strike(q, "stone", q.uniform(260, 1300), 0.12, 0.8, 1.2)
        return strike(q, "plate", q.uniform(300, 1500), 0.22, 0.85, 0.4)
    return scatter(r, d, rate, bit, amp, 0.7) * 0.65


def core(r, d, f=70, amp=None):
    """The magnet core: a slow electric drone, like a crane magnet switched on."""
    f = f if not np.isscalar(f) else np.full(n_of(d), float(f))
    x = lp(tone(f, shape="saw") + tone(f * 1.503, shape="saw") * 0.5, 620) * (0.7 + 0.3 * np.sin(2 * math.pi * 7 * tt(d)))
    return x * (line(d, *amp) if amp else bell(d, 0.35, 1.0))


@sound("attacks/accretor", "attack", 3)
def attack(r):
    # The big scoop comes over his head and down.
    return room(r, mix(whoosh(r, 0.16, 100, 520, 0.8, 1.0, 0.8) * 0.8, at(mix(hull(r, 1.25, 0.4), tank(r, 0.8, 0.35) * 0.6), 0.045), at(scrap(r, 0.25, 40, [(0, 1), (0.25, 0.1)]), 0.06) * 0.6), "deck")


@sound("champions/accretor_q")
def gather(r):
    # Scoops out wide, then everything loose leaves the deck and clatters into him.
    d = 0.62
    return room(r, mix(core(r, 0.8, glide(0.8, 60, 105), [(0, 0.3), (0.45, 1), (0.8, 0)]) * 0.9, suck(r, d, 140, 1500, 1.4) * 1.2, scrap(r, 0.75, [(0, 18), (0.6, 75), (0.75, 20)], [(0, 0.4), (0.55, 1.2), (0.75, 0.3)]) * 1.3, at(tank(r, 0.85, 0.6), 0.56) * 0.6), "deck")


@sound("champions/accretor_q_impact", "hit", 2)
def gather_hit(r):
    return room(r, mix(hull(r, 1.0, 0.35), thump(0.2, 170, 60, 0.05), scrap(r, 0.25, 50, [(0, 1), (0.25, 0)]) * 0.6), "deck")


@sound("champions/accretor_w")
def dense(r):
    # Three courses of plating slam shut round him, and the pile grinds tight.
    d = 1.0
    press = groan(r, 0.55, glide(0.55, 95, 40), 1.0, [(0, 0), (0.1, 1), (0.55, 0)], (170, 390, 820))
    courses = mix(*[at(mix(hull(r, 1.0 + 0.25 * i, 0.5), hull(r, 0.8, 0.3) * 0.5, tank(r, 1.0, 0.4) * 0.35), 0.03 + 0.12 * i) * (0.75 + 0.15 * i) for i in range(3)])
    return room(r, mix(courses, at(press, 0.3) * 1.1, core(r, d, 58, [(0, 0), (0.3, 1), (d, 0)]) * 0.6), "deck", 0.18)


@sound("champions/accretor_e")
def roll(r):
    # Tucked in, the rubble disk stands up into a wheel and tears down the path.
    d = 0.85
    t = tt(d)
    turn = 0.45 + 0.55 * np.maximum(0, np.sin(2 * math.pi * (6 * t + 5 * t * t))) ** 1.5
    grind = (bp(pink(r, d), 120, 900) * 1.6 + bp(white(r, d), 900, 3800) * 0.45) * turn * line(d, (0, 0), (0.06, 1), (0.5, 1), (d, 0))
    return room(r, mix(hull(r, 1.0, 0.3) * 0.7, grind * 1.3, scrap(r, 0.7, 42, [(0, 0.8), (0.7, 0.3)]) * 1.0, groan(r, 0.5, 60, 0.8, [(0, 0.6), (0.5, 0)], (150, 330, 700)) * 0.4, thump(0.4, 100, 44, 0.12) * 0.7), "deck")


@sound("champions/accretor_e_impact", "hit", 2)
def roll_hit(r):
    return room(r, mix(tank(r, 0.75, 0.5), hull(r, 0.9, 0.3) * 0.8, scrap(r, 0.35, 45, [(0, 1), (0.35, 0)]) * 0.6), "deck")


@sound("champions/accretor_r", "ult")
def core_collapse(r):
    # Arms up while the core opens, crushed down at 0.15 s: a wall of wreckage falls in and piles up on them.
    fall_in = scrap(r, 1.1, [(0, 80), (0.45, 60), (1.1, 6)], [(0, 1.2), (0.5, 0.9), (1.1, 0.15)])
    heavy = mix(*[at(hull(r, r.uniform(1.2, 1.9), 0.6), 0.02 + 0.07 * i + r.uniform(0, 0.03)) * (0.8 - 0.09 * i) for i in range(6)])
    crush = mix(boom(r, 1.6, 96, 28, 0.42) * 1.2, tank(r, 1.35, 1.9) * 1.1, heavy, fall_in * 0.9)
    return room(r, mix(suck(r, 0.16, 180, 1700, 1.0) * 1.5, core(r, 0.2, glide(0.2, 60, 180), [(0, 0.5), (0.16, 1), (0.2, 0)]), at(crush, 0.15), at(groan(r, 1.0, 38, 0.9, [(0, 1), (1.0, 0)], (110, 260, 560)), 0.45) * 0.5), "hangar", 0.2)


@sound("champions/accretor_crush", "hit", 2)
def crushed(r):
    # One piece of the debris the core dragged in caves in on everyone he holds.
    return room(r, mix(hull(r, 1.4, 0.4), tank(r, 1.0, 0.45) * 0.6, thump(0.3, 130, 42, 0.09) * 0.8, at(scrap(r, 0.35, 55, [(0, 1), (0.35, 0)]), 0.03) * 0.8), "deck")


@sound("champions/accretor_passive_accrete_drop", "soft")
def knocked_loose(r):
    # A piece falls off and bounces to a stop.
    x = mix(*[at(hull(r, 0.75, 0.3), t) * a for t, a in ((0.0, 0.5), (0.16, 1.0), (0.3, 0.5), (0.38, 0.25))])
    return room(r, mix(x, at(scrap(r, 0.3, 25), 0.15) * 0.4), "deck")


@sound("champions/accretor_passive_accrete", "soft")
def caught(r):
    # It swings up off the deck and clanks on.
    return room(r, mix(suck(r, 0.14, 300, 1700, 1.2) * 1.0, core(r, 0.4, 98) * 0.5, at(mix(hull(r, 0.85, 0.35), tank(r, 0.7, 0.4) * 0.4), 0.13)), "deck")


@sound("champions/accretor_pickup", "soft")
def picked_up(r):
    return room(r, mix(suck(r, 0.1, 400, 1500, 1.0) * 0.7, at(hull(r, 0.7, 0.25), 0.09), at(strike(r, "stone", 640, 0.1, 0.8, 1.0), 0.15) * 0.4), "tight")


@sound("champions/accretor_fall", "land")
def fall(r):
    # The core lets go: the disk drops flat at 0.7 s, wreckage rolls away, and he folds into the heap at 1.05 s.
    away = scrap(r, 1.1, [(0, 60), (0.4, 40), (1.1, 5)], [(0, 1), (1.1, 0.12)])
    return room(r, mix(core(r, 0.7, glide(0.7, 95, 26), [(0, 1), (0.7, 0)]) * 0.9, scrap(r, 0.6, 12, [(0, 0.3), (0.6, 0.8)]) * 0.6, at(mix(hull(r, 1.6, 0.8), tank(r, 1.1, 1.0), boom(r, 0.8, 90, 34, 0.18) * 0.7), 0.7) * 1.1, at(away, 0.72) * 0.9,
                       at(mix(hull(r, 1.3, 0.5), thump(0.4, 105, 40, 0.12)), 1.05) * 0.7), "deck", 0.2)


@sound("bodies/accretor_loop", "loop", 1, True)
def orbit(r):
    d = 6.6
    knocks = scatter(r, d, 5, lambda q: strike(q, "stone", q.uniform(280, 800), 0.14, 0.5, 1.2), None, 0.5)[:n_of(d)] * 0.5
    return mix(core(r, d, 64, [(0, 1), (d, 1)]) * 0.5, bp(pink(r, d), 130, 520) * slow(r, d, 1.1, 0.3, 1.0) * 0.8, knocks)
