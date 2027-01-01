"""Pangolin, Tardigrade's Deep Space skin: scales that ripple like coins, sand
hissing off them, and a hollow bronze boom when he shuts."""
from build import sound
from kits.skins._desert import gong, pour, short
from kits.tardigrade import claws, flesh, glug, grunt, heartbeat, leather
from studio import *

NAME = "skins/tardigrade_pangolin_"


def scale(r, f=1500.0, k=1.0):
    """One bronze scale tapping its neighbor."""
    return mix(strike(r, "bell", f, 0.16, 0.8, 0.07, 0.01), strike(r, "plate", f * 0.62, 0.08, 0.9, 0.12) * 0.7, smack(r, 0.012, 1500, 8000, 0.002) * 0.5) * k


def ripple(r, d=0.35, n=16, a=1100.0, b=2100.0, amp=None):
    """A row of scales opening or shutting one after another, like coins run
    down a thumb. The pitch goes from `a` to `b`."""
    out = []
    for i in range(n):
        u = i / max(1, n - 1)
        k = float(np.interp(u, *zip(*amp))) if amp else 0.7 + 0.3 * u
        out.append(at(scale(r, a * (b / a) ** u * r.uniform(0.96, 1.04), k), d * u + r.uniform(0, 0.004)))
    return mix(*out) * 0.8


def shut(r, f=92.0, d=1.0):
    """The bronze boom: he is hollow, and it goes on inside him."""
    x = mix(gong(r, f, d, 0.42, 0.45), strike(r, "iron", f * 1.52, d * 0.7, 0.5, 0.45) * 0.4, thud(0.35, 150, 52, 0.09))
    # The hollow: the same note, shut in.
    return mix(x, bp(pink(r, d), f * 2, f * 6) * decay(d, 0.13, 0.004) * 1.4)


def furrow(r, d=0.2):
    """Three long claws through packed sand."""
    return mix(claws(r, 3, 0.018, 1150) * 0.7, sweep_filter(pink(r, d), glide(d, 2200, 620), 1.1) * decay(d, 0.06, 0.006) * 2.0)


@sound(NAME + "attack", "attack", 2)
def attack(r):
    return short(room(r, mix(whoosh(r, 0.16, 230, 1200, 0.55, 1.0, 0.6) * 0.7, at(mix(furrow(r), flesh(r, 0.8, 0.18) * 0.7), 0.06), at(ripple(r, 0.10, 5, 1500, 1900), 0.08) * 0.5), "tight"), 0.42)


@sound(NAME + "q")
def q(r):
    # He digs in and throws himself forward, sand off his back.
    return short(room(r, mix(grunt(r, 0.24, 78, 0.7), whoosh(r, 0.36, 190, 980, 0.45, 1.0, 0.8), ripple(r, 0.24, 12, 1000, 1900) * 0.75, pour(r, 0.6, [(0, 0.3), (0.1, 1), (0.6, 0)]) * 0.45), "deck"), 0.72)


@sound(NAME + "grab", "land")
def grab(r):
    # Four feet clamp on in bronze, then he rakes.
    clamp = mix(*[at(mix(scale(r, 820 + 190 * i, 1.2), thud(0.1, 190, 85, 0.025) * 0.8), 0.055 * i) for i in range(4)])
    rake = mix(*[at(furrow(r, 0.14), 0.40 + 0.2 * i) * 0.55 for i in range(3)])
    return short(room(r, mix(clamp, at(shut(r, 131, 0.5), 0.17) * 0.5, at(grunt(r, 0.2, 70, 0.7), 0.2), rake), "deck"), 1.05)


@sound(NAME + "w")
def w(r):
    # He drinks, and with every gulp one ring of scales runs round him.
    gulps = mix(*[at(mix(glug(r, 290 - 25 * i) * 1.2, at(ripple(r, 0.2, 9, 1000 + 130 * i, 1700 + 130 * i, [(0, 0.4), (0.5, 1), (1, 0.3)]), 0.03) * 0.6), 0.1 + 0.3 * i) for i in range(3)])
    return short(room(r, mix(gulps, pour(r, 1.0, [(0, 0), (0.3, 0.5), (1.0, 0)]) * 0.3), "tight"), 1.12)


@sound(NAME + "e")
def e(r):
    return short(room(r, mix(grunt(r, 0.18, 86, 0.7), whoosh(r, 0.42, 160, 720, 0.6, 1.0, 0.9) * 0.9, ripple(r, 0.3, 11, 1900, 1000) * 0.6, pour(r, 0.4, [(0, 0.8), (0.4, 0)]) * 0.35), "deck"), 0.6)


@sound(NAME + "e_land", "land")
def e_land(r):
    # Bronze belly first; every scale jumps and settles again.
    return short(room(r, mix(shut(r, 104, 0.9) * 1.0, flesh(r, 1.3, 0.4) * 0.9, at(ripple(r, 0.3, 15, 2000, 1050, [(0, 1), (1, 0.4)]), 0.04) * 0.7, at(pour(r, 0.7, [(0, 1), (0.7, 0)]), 0.03) * 0.5), "deck"), 0.95)


@sound(NAME + "r", "ult")
def r_(r):
    # Row after row shuts over him; the last one booms at 0.3 s and he rolls.
    rows = mix(*[at(ripple(r, 0.09, 7, 1000 + 160 * i, 1500 + 160 * i), 0.075 * i) for i in range(4)])
    d = 0.8
    beat = 0.4 + 0.6 * np.maximum(0.0, tone(line(d, (0, 3), (d, 13)))) ** 2
    turn = mix(lp(pink(r, d), 240, 2) * 2.4, bp(pink(r, d), 900, 3600) * 0.5) * beat * line(d, (0, 0.2), (0.55, 1), (d, 0))
    return short(room(r, mix(rows, at(shut(r, 87, 1.0), 0.30) * 1.0, at(turn, 0.34) * 1.1, at(pour(r, 0.7, [(0, 0.2), (0.4, 1), (0.7, 0)]), 0.36) * 0.5), "deck"), 1.25)


@sound(NAME + "roll", "soft", 2)
def roll(r):
    # Once round: the seam knocks, coins run past, sand under it.
    d = 0.42
    turn = mix(lp(pink(r, d), 260, 2) * 2.2, tone(np.full(n_of(d), 87.0)) * 0.3) * bell(d, 0.35, 1.0)
    return short(room(r, mix(turn, at(ripple(r, 0.22, 8, 1100, 1700, [(0, 0.3), (0.4, 1), (1, 0.2)]), 0.03) * 0.5, pour(r, d, [(0, 0.2), (0.2, 1), (d, 0)]) * 0.45), "deck"), 0.45)


@sound(NAME + "r_land", "ult_land")
def r_land(r):
    # Every scale springs open at once and the ground jumps.
    spring = mix(ripple(r, 0.16, 20, 900, 2300, [(0, 1), (1, 0.6)]), at(ripple(r, 0.3, 14, 2300, 1300, [(0, 0.7), (1, 0.2)]), 0.16))
    return short(room(r, mix(burst(r, 1.0, 108, 32, 0.28) * 1.2, shut(r, 73.4, 1.4) * 1.1, spring * 0.9, at(pour(r, 1.0, [(0, 1), (1.0, 0)], 2600), 0.04) * 0.7, at(rubble(r, 0.6, 360, [(0, 28), (0.6, 4)]), 0.05) * 0.5), "hangar", 0.14), 1.45)


@sound(NAME + "passive", "land")
def passive(r):
    # The husk: rows close slowly over 0.6 s, one bronze boom, and a heart inside it.
    close = mix(*[at(ripple(r, 0.13, 7, 1500 - 170 * i, 1100 - 130 * i), 0.14 * i) * (0.6 + 0.1 * i) for i in range(4)])
    return short(room(r, mix(close, leather(r, 0.55, 200, 110) * 0.3, at(shut(r, 82, 1.0), 0.58), at(heartbeat(r, 1.2), 1.1)), "deck"), 1.6)


@sound(NAME + "uncurl", "land")
def uncurl(r):
    # Coins the other way, sand running off, and he stands up.
    return short(room(r, mix(ripple(r, 0.5, 24, 900, 2200, [(0, 0.4), (0.7, 1), (1, 0.6)]), pour(r, 0.9, [(0, 0.3), (0.3, 1), (0.9, 0)]) * 0.6, at(grunt(r, 0.3, 80, 0.8), 0.55), strike(r, "bell", 185, 0.8, 0.4, 0.3) * 0.4), "deck"), 1.05)


@sound(NAME + "fall", "land")
def fall(r):
    # The rows let go at 0.38, 0.57 and 0.75 s, he rolls over until 1.3 s, and the tail comes to rest over his nose.
    rows = mix(*[at(ripple(r, 0.24, 10, 1700 - 200 * i, 1150 - 130 * i, [(0, 1), (1, 0.3)]), t) * (0.9 - 0.15 * i) for i, t in enumerate((0.38, 0.57, 0.75))])
    down = mix(shut(r, 98, 0.8) * 0.9, flesh(r, 1.5, 0.5))
    tail = mix(*[at(scale(r, 1300 - 110 * i, 0.5 - 0.06 * i), 1.34 + 0.045 * i) for i in range(6)])
    return short(room(r, mix(leather(r, 0.35, 190, 120) * 0.35, rows * 0.6, at(down, 1.16) * 1.9, tail, at(pour(r, 0.8, [(0, 0.2), (0.2, 1), (0.8, 0)]), 1.1) * 0.5), "deck"), 1.95)
