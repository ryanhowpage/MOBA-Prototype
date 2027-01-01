"""Kaiju, Tardigrade's Flagship skin. Rubber Suit: a bad roar on worn tape and
cardboard falling over. The Real One: the true roar, and a street breaking.
King Of Monsters: the roar with sirens going, far below him."""
from build import sound
from kits._creatures import throat
from kits.skins._desert import short
from kits.tardigrade import claws, flesh, glug, heartbeat
from studio import *

NAME = "skins/tardigrade_kaiju_"


def own(slot, kind="cast", takes=1, forms=(1, 2, 3)):
    def add(fn):
        for f in forms:
            def make(r, f=f):
                return fn(r, f)
            make.__module__ = fn.__module__
            sound(NAME + slot + ("" if f == 1 else "_%d" % f), kind, takes)(make)
        return fn
    return add


def cry(r, d, f, amp):
    """A resined glove down a slack bass string, and a chest behind it."""
    f = f * slow(r, d, 11, 0.97, 1.03)
    slip = np.maximum(0, tone(f, shape="saw")) ** 2 + tone(f * 1.505, shape="saw", ph=1.0) * 0.45 + tone(f * 2.02, shape="saw") * 0.3
    slip = slip * (1 - 0.55 * slow(r, d, 55, 0, 1) ** 2) + pink(r, d) * 0.35
    t = np.linspace(0, 1, n_of(d))
    mouth = np.interp(t, (0, 0.2, 0.6, 1), (620, 1250, 1050, 480))
    x = sweep_filter(slip, mouth, 2.2) + sweep_filter(slip, mouth * 2.3, 2.4) * 0.6 + bp(slip, 160, 420) * 0.5
    return drive(x, 2.2) * line(d, *amp)


def roar(r, form, d=1.0, k=1.0):
    """The same roar three times over: a man in a suit, the animal, the king."""
    amp = [(0, 0), (0.05, 1), (d * 0.55, 0.85), (d, 0)]
    pts = line(d, (0, 170), (d * 0.18, 330), (d * 0.5, 290), (d, 120))
    if form == 1:
        # Too high, too short of breath, wobbling with the tape it was cut from.
        wow = 1 + 0.035 * np.sin(2 * np.pi * 5.1 * tt(d)) + 0.02 * slow(r, d, 23, -1, 1)
        x = bp(drive(cry(r, d, pts * 1.55 * wow, amp), 3.0), 420, 2900, 2)
        squeak = tone(line(d, (0, 700), (d * 0.3, 980), (d, 620)) * wow, shape="saw")
        x = mix(x * 1.0, bp(squeak * (0.5 + 0.5 * tone(np.full(n_of(d), 31.0))), 900, 2600) * line(d, *amp) * 0.25)
        crackle = scatter(r, d, 34, lambda q: smack(q, 0.004, 1500, 7000, 0.0007), None, 0.5) * 0.35
        return mix(x, bp(white(r, d), 2600, 7500) * line(d, (0, 0.09), (d * 0.8, 0.09), (d, 0)), crackle) * k
    low = throat(r, d, line(d, (0, 62), (d * 0.2, 92), (d, 48)), [(500, 330, 1.0), (1200, 620, 0.7), (2300, 1500, 0.3)], 0.95, 0.7, amp)
    x = mix(cry(r, d, pts * (1.0 if form == 2 else 0.86), amp), low * 1.1)
    if form == 3:
        x = mix(x, cry(r, d, pts * 0.58, amp) * 0.7)
    return x * k


def sirens(r, d, amp=None):
    """Hand-cranked sirens, streets away and far down: two of them, out of step."""
    x = np.zeros(n_of(d))
    for ph, f, rate in ((0.0, 1.0, 0.75), (1.9, 1.12, 0.62)):
        turn = 0.5 - 0.5 * np.cos(2 * np.pi * rate * tt(d) + ph)
        g = (330 + 330 * turn) * f
        x += bp(tone(g, shape="saw"), 340, 1500, 1)
    return x * 0.30 * line(d, *(amp or [(0, 0), (0.15, 1), (d * 0.7, 0.8), (d, 0)]))


def card(r, k=1.0):
    """A cardboard house folding flat."""
    return mix(bp(white(r, 0.10), 380, 2600) * decay(0.10, 0.02, 0.001) * 1.8, strike(r, "wood", r.uniform(230, 360), 0.10, 0.5, 0.5), at(cloth(r, 0.14, 0.6), 0.02) * 0.6) * k


def cards(r, n=4, gap=0.07):
    return mix(*[at(card(r, 1 - 0.13 * i), gap * i * r.uniform(0.85, 1.15)) for i in range(n)])


def street(r, d=0.6, size=1.0):
    """Asphalt giving way: slabs, grit, and glass out of the windows."""
    slabs = mix(*[at(strike(r, "stone", r.uniform(110, 210) / size, 0.35, 0.9, 1.4), 0.05 * i) * (1 - 0.18 * i) for i in range(4)])
    return mix(slabs, rubble(r, d, 340, [(0, 34), (d, 4)]) * 0.7, at(shards(r, d * 0.8, [(0, 26), (d * 0.8, 3)], 1900, [(0, 1), (d * 0.8, 0.1)], 0.3, "glass"), 0.05) * 0.4)


def town(r, form, d=0.6):
    """What stands in his way in this form."""
    if form == 1:
        return cards(r, 4) * 0.9
    if form == 2:
        return street(r, d)
    # Lit windows going out and the lines coming down with them.
    return mix(street(r, d, 1.15), at(arc(r, 0.25, 0.6), 0.06) * 0.25, strike(r, "bell", 98, d, 0.4, 0.4) * 0.4)


@own("attack", "attack", 2, (1, 2))
def attack(r, form):
    paw = mix(flesh(r, 0.9, 0.2), claws(r, 3, 0.018, 1250) * (0.4 if form == 1 else 0.9))
    out = card(r, 0.9) if form == 1 else street(r, 0.25) * 0.6
    return short(room(r, mix(whoosh(r, 0.17, 170, 900, 0.6, 1.0, 0.7) * 0.8, at(mix(paw, out), 0.06)), "tight"), 0.40)


@own("q", "cast", 1, (1, 2))
def q(r, form):
    # He comes on, roaring: short and thin, then the real thing.
    return short(room(r, mix(roar(r, form, 0.55), whoosh(r, 0.36, 150, 800, 0.45, 1.0, 0.8) * 0.8, flesh(r, 1.0, 0.25) * 0.6, at(town(r, form, 0.35), 0.06) * 0.45), "deck"), 0.72)


@sound(NAME + "grab", "land")
def grab(r):
    clamp = mix(*[at(mix(claws(r, 2, 0.012, 1000 + 180 * i), thud(0.12, 175, 72, 0.03)), 0.055 * i) for i in range(4)])
    growl = throat(r, 0.5, glide(0.5, 74, 52), [(440, 300, 1.0), (980, 640, 0.6)], 0.95, 0.5, [(0, 0), (0.05, 1), (0.5, 0)])
    return short(room(r, mix(clamp, at(growl, 0.16), at(claws(r, 3, 0.018, 1200), 0.45) * 0.5), "deck"), 0.75)


@sound(NAME + "w")
def w(r):
    # Three gulps that make the neighborhood hop.
    gulps = mix(*[at(mix(glug(r, 235 - 22 * i) * 1.4, thud(0.2, 105, 48, 0.05) * 0.6, at(strike(r, "glass", 1500 + 160 * i, 0.14, 0.6, 0.12), 0.05) * 0.2, at(card(r, 0.3), 0.06)), 0.1 + 0.3 * i) for i in range(3)])
    sip = bp(pink(r, 1.0), 420, 1500) * slow(r, 1.0, 9, 0.2, 1.0) * line(1.0, (0, 0.6), (0.06, 1), (1.0, 0)) * 0.6
    return short(room(r, mix(gulps, sip), "deck"), 1.0)


@sound(NAME + "e")
def e(r):
    lift = throat(r, 0.24, glide(0.24, 96, 70), [(520, 340, 1.0), (1150, 700, 0.5)], 0.8, 0.6, [(0, 0), (0.03, 1), (0.24, 0)])
    return short(room(r, mix(lift, whoosh(r, 0.42, 120, 620, 0.6, 1.0, 0.9), cloth(r, 0.24, 1.0) * 0.6), "deck"), 0.52)


@own("e_land", "land", 1, (1, 2))
def e_land(r, form):
    # Belly down on the block.
    return short(room(r, mix(flesh(r, 1.5, 0.5) * 1.1, burst(r, 0.6, 102, 36, 0.16) * (0.5 if form == 1 else 1.0), at(town(r, form, 0.5), 0.02)), "deck"), 0.75)


@own("r", "ult")
def r_(r, form):
    # The roar, whole. Then he curls and goes.
    d = 0.95
    turn = lp(pink(r, 0.5), 220, 2) * (0.5 + 0.5 * np.maximum(0, tone(glide(0.5, 6, 14)))) * line(0.5, (0, 0), (0.35, 1), (0.5, 0)) * 2.0
    below = at(sirens(r, 1.15), 0.02) * 0.85 if form == 3 else np.zeros(8)
    return short(room(r, mix(roar(r, form, d), at(turn, 0.62) * 0.8, below), "hangar" if form > 1 else "tight", 0.2 if form > 1 else None), 1.05 if form == 1 else 1.25)


@sound(NAME + "roll", "soft")
def roll(r):
    d = 0.4
    turn = mix(lp(pink(r, d), 210, 2) * 2.4, bp(pink(r, d), 420, 1900) * 0.5) * bell(d, 0.4, 1.0)
    return short(room(r, mix(turn, at(rubble(r, 0.3, 380, 30), 0.03) * 0.5, at(card(r, 0.4), 0.1)), "deck"), 0.42)


@own("r_land", "ult_land")
def r_land(r, form):
    # He stands up in the middle of town.
    size = (0.75, 1.1, 1.3)[form - 1]
    hit = mix(burst(r, 1.0, 104, 30, 0.26 * size) * size, flesh(r, 1.5, 0.4), smack(r, 0.08, 250, 4000, 0.018) * 0.7)
    over = at(sirens(r, 1.0, [(0, 0), (0.25, 1), (1.0, 0)]), 0.2) * 0.7 if form == 3 else np.zeros(8)
    town_ = mix(town(r, form, 0.8), at(cards(r, 4, 0.09), 0.2) * 0.8) if form == 1 else town(r, form, 0.9)
    return short(room(r, mix(hit, town_ * 0.9, at(roar(r, form, 0.7), 0.12) * 0.55, over), "hangar", 0.12), 1.0 if form == 1 else 1.25)


@sound(NAME + "passive", "land")
def passive(r):
    # He folds into a gray hill; the street settles, and a slow heart goes on under it.
    out = throat(r, 0.6, glide(0.6, 66, 40), [(420, 240, 1.0), (900, 480, 0.4)], 0.9, 0.9, [(0, 0), (0.06, 1), (0.6, 0)])
    return short(room(r, mix(out, at(mix(flesh(r, 1.4, 0.4), strike(r, "stone", 130, 0.4, 0.7, 1.4)), 0.58), at(rubble(r, 0.4, 380, 20), 0.62) * 0.4, at(heartbeat(r, 1.4), 1.0)), "deck"), 1.4)


@sound(NAME + "fall", "land")
def fall(r):
    # A last roar that runs down, all of him at DOWN, and the city keeps standing.
    d = 1.05
    amp = [(0, 0), (0.05, 0.9), (0.5, 0.6), (d, 0)]
    last = mix(cry(r, d, line(d, (0, 260), (0.2, 230), (d, 70)), amp), throat(r, d, glide(d, 78, 38), [(480, 240, 1.0), (1100, 500, 0.5)], 0.95, 0.8, amp))
    down = mix(burst(r, 0.8, 100, 30, 0.22) * 1.2, flesh(r, 1.7, 0.6), rubble(r, 0.5, 340, [(0, 30), (0.5, 4)]) * 0.6, strike(r, "stone", 120, 0.4, 0.8, 1.4) * 0.5)
    return short(room(r, mix(last * 0.5, at(down, DOWN) * 2.0), "deck"), 1.78)


DOWN = 0.97
