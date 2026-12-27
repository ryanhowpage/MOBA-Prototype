"""Wood-Fired, Flashpoint's Deep Space skin: a pizza oven on legs. Dough,
brick, hot iron and a wood fire, and the counter bell when an order is up."""
from build import sound
from kits._creatures import bubbles
from studio import *

NAME = "skins/flashpoint_wood_fired_"


def dough(r, size=1.0, d=0.24):
    """A ball of dough slapped down: a dull flat thump with skin on it."""
    slap = bp(white(r, d), 260 / size, 1900) * decay(d, 0.017, 0.0006) * 2.2
    back = bp(white(r, d), 900, 4200) * decay(d, 0.008, 0.0004) * 0.9
    return mix(slap, back, thump(d, 190 / size, 74 / size, 0.045, 1.2) * 1.0)


def flour(r, d=0.25):
    return bp(white(r, d), 1800, 6500) * line(d, (0, 0), (0.02, 1), (d, 0)) * 0.35


def counter_bell(r, f=2349, d=1.2, ring=0.7):
    """The bell on the counter, hit once with a palm."""
    return mix(strike(r, "steel", f, d, 0.9, ring * 2.4, 0.003), strike(r, "steel", f * 1.006, d, 0.7, ring * 2.0, 0.003) * 0.6, strike(r, "plate", f * 0.31, 0.05, 0.8, 0.3) * 0.3)


def bricks(r, d, rate, amp=None):
    """Oven bricks knocking together as they heat."""
    return scatter(r, d, rate, lambda q: mix(strike(q, "stone", q.uniform(330, 780), 0.12, 0.8, 1.6), thump(0.06, 200, 110, 0.015, 1.0) * 0.4), amp, 0.5)


def crust(r, d, rate=90, amp=None):
    """Baked crust breaking: dry, small, close together."""
    return scatter(r, d, rate, lambda q: bp(white(q, 0.012), 900, 5200) * decay(0.012, 0.0028, 0.0002) * 2.4, amp or [(0, 1), (d, 0.1)], 0.7)


def cheese(r, d=0.5, amp=None):
    """Hot fat spitting."""
    return mix(gas(r, d, 5200, 0.8, amp or [(0, 0.8), (d, 0)], 0.5) * 0.4, scatter(r, d, 70, lambda q: bp(white(q, 0.01), 2600, 8500) * decay(0.01, 0.002, 0.0002) * 2, amp or [(0, 1), (d, 0.1)], 0.6) * 0.5, bubbles(r, d, 14, 320, 900, amp or [(0, 0.8), (d, 0)]) * 0.4)


def oven(r, d, amp, size=1.4):
    """The oven's mouth: a wood fire heard down a brick throat."""
    x = fire(r, d, size, amp, 1.3)
    return mix(x, sweep_filter(x, np.full(n_of(d), 210.0), 3.0) * 0.9)


def peel(r, d=0.2):
    """The long wooden peel sliding over brick."""
    return mix(sweep_filter(pink(r, d), glide(d, 700, 1500), 2.2) * bell(d, 0.45, 1.2) * 2.4, at(strike(r, "wood", 260, 0.12, 0.8, 1.2), d * 0.8) * 0.7)


def spin(r, d, turns, amp):
    """A pizza turning in the air, one soft flap each time round."""
    round_ = 0.5 + 0.5 * np.sin(2 * math.pi * turns * tt(d))
    return bp(pink(r, d), 220, 2100) * (0.25 + round_ ** 3) * line(d, *amp) * 2.0


@sound(NAME + "attack", "attack", 3)
def attack(r):
    return room(r, mix(whoosh(r, 0.08, 350, 1500, 0.5) * 0.45, at(dough(r, r.uniform(0.85, 1.15)), 0.025), at(flour(r), 0.03), at(ignite(r, 0.2, 0.3), 0.04) * 0.45), "tight")


@sound(NAME + "q")
def q(r):
    # The bricks heat for 0.7 s, knocking faster and faster over a rising fire.
    d = 0.74
    return room(r, mix(strike(r, "iron", 210, 0.35, 0.85, 0.3) * 0.7, thump(0.12, 170, 80, 0.03) * 0.6, bricks(r, d, [(0, 8), (d, 34)], [(0, 0.5), (d, 1)])[:n_of(d)] * 0.8,
                       oven(r, d, [(0, 0.08), (0.65, 1), (d, 0.3)], 0.9) * 0.9), "deck")


@sound(NAME + "q_land", "land")
def q_land(r):
    return room(r, mix(ignite(r, 0.7, 1.6) * 1.2, thump(0.4, 135, 48, 0.12) * 0.9, bricks(r, 0.35, [(0, 60), (0.35, 8)]) * 0.7, oven(r, 1.1, [(0, 0), (0.05, 1), (0.4, 0.6), (1.1, 0)], 1.4)), "deck")


@sound(NAME + "w")
def w(r):
    # Off the peel and away, turning five times a second.
    d = 0.7
    return room(r, mix(peel(r, 0.12) * 0.9, at(dough(r, 1.3), 0.02) * 0.7, at(spin(r, d, 9, [(0, 0.6), (0.08, 1), (d, 0)]), 0.04) * 1.3, at(fire(r, d, 0.7, [(0, 0.9), (0.3, 0.5), (d, 0)], 1.2), 0.03) * 0.8), "deck")


@sound(NAME + "w_impact", "hit", 2)
def w_impact(r):
    return room(r, mix(dough(r, 1.35, 0.3) * 1.1, crust(r, 0.16, 160) * 0.8, at(cheese(r, 0.55), 0.03) * 0.9), "tight")


@sound(NAME + "e")
def e(r):
    # The crust folds up over her and bakes hard; the oven door shuts behind it.
    d = 1.6
    return room(r, mix(dough(r, 1.7, 0.35) * 0.8, whoosh(r, 0.35, 200, 900, 0.5, 0.9, 0.8) * 0.7, at(crust(r, 0.55, [(0, 40), (0.2, 150), (0.55, 20)], [(0, 0.4), (0.2, 1), (0.55, 0.1)]), 0.1) * 0.9,
                       at(mix(strike(r, "iron", 165, 0.7, 0.8, 0.45), thump(0.2, 140, 60, 0.05)), 0.24) * 0.8, at(oven(r, d, [(0, 0), (0.2, 0.7), (0.8, 0.35), (d, 0)], 0.8), 0.05) * 0.8), "deck")


@sound(NAME + "r", "ult")
def ultimate(r):
    # One second in the oven: dough stretched out, a rising roar, and the wind-up timer ticking down.
    d = 1.02
    tick = lambda q: mix(strike(q, "wood", 1250, 0.04, 0.95, 0.6), strike(q, "steel", 3300, 0.05, 0.9, 0.05) * 0.4)
    ticks = mix(*[at(tick(r), t) * (0.45 + 0.055 * i) for i, t in enumerate(1.0 - 0.98 * 0.82 ** np.arange(0, 13))])
    stretch = groan(r, 0.4, glide(0.4, 90, 190), 0.3, [(0, 0), (0.1, 1), (0.4, 0)], (260, 620, 1300)) * 0.6
    return room(r, mix(dough(r, 1.8, 0.35) * 0.9, at(stretch, 0.06), peel(r, 0.3) * 0.6, ticks * 0.8, oven(r, d, [(0, 0.12), (0.9, 1), (d, 0.5)], 1.7) * 1.1, lp(pink(r, d), 130, 3) * line(d, (0, 0.3), (d, 2.0))), "deck")


@sound(NAME + "r_land", "ult_land")
def ultimate_land(r):
    # The oven opens: one great breath of fire, slices everywhere, and the bell. Order up.
    return room(r, mix(boom(r, 1.5, 118, 30, 0.36) * 1.2, dough(r, 2.0, 0.4), at(ignite(r, 1.0, 2.2), 0.02) * 1.2, at(oven(r, 1.9, [(0, 0), (0.06, 1), (0.5, 0.7), (1.9, 0)], 2.0), 0.03) * 1.1,
                       at(crust(r, 0.5, [(0, 200), (0.5, 20)]), 0.03) * 0.8, at(cheese(r, 1.3), 0.35) * 0.5, at(counter_bell(r, 2349, 1.3), 0.16) * 0.42), "hangar", 0.2)


@sound(NAME + "passive", "soft", 2)
def passive(r):
    return room(r, mix(ignite(r, 0.18, 0.3) * 0.5, cheese(r, 0.42)), "tight")


@sound(NAME + "fall", "land")
def fall(r):
    # The ball of dough drops and flops at 0.8 s, she comes down after it, and a tray rolls to a stop.
    tray = mix(*[at(strike(r, "plate", 470 * r.uniform(0.97, 1.03), 0.26, 0.7, 0.5), 1.05 + 0.5 * (1 - 0.78 ** i)) * 0.78 ** i for i in range(9)])
    return room(r, mix(oven(r, 0.9, [(0, 0.8), (0.9, 0.1)], 0.9) * 0.7, at(mix(dough(r, 1.8, 0.35), flour(r, 0.4)), 0.8), at(mix(thump(0.3, 112, 48, 0.08), strike(r, "iron", 150, 0.4, 0.7, 0.3) * 0.6, cloth(r, 0.25, 1.0)), 0.98) * 0.9, tray * 0.55, at(gas(r, 0.9, 1900, 0.7, [(0, 0.7), (0.9, 0)]), 1.0) * 0.3), "deck")


@sound("skin_cues/flashpoint_wood_fired_kill", "soft")
def kill(r):
    # Order up: two quick hits on the counter bell.
    return room(r, mix(counter_bell(r, 2349, 0.9), at(counter_bell(r, 2349, 1.2), 0.17)), "deck", 0.12)
