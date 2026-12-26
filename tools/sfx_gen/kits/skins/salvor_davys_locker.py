"""Davy's Locker (Salvor's Flagship skin): a diving bell, coins that slide, and
a hull giving way. Ghosts hum in it from the second form, and the ship speaks
in the third."""
from kits.skins._deep_water import *
from studio import *

ID = "salvor_davys_locker"


def ghosts(r, d, f, amp=None):
    """The lights: cold open voices a long way down."""
    if f == 1:
        return np.zeros(n_of(d))
    return under(voice(r, d, [220.0, 329.6] if f == 2 else [164.8, 246.9, 329.6], "oo", None, amp), 1600) * 0.5


def knock(r, size=1.0):
    """Brass and plank coming together."""
    return mix(strike(r, "bell", 300 / size, 0.4, 0.8, 0.12, 0.002) * 0.6, strike(r, "wood", 210 / size, 0.25, 0.9, 1.4) * 0.9, thud(0.25, 150 / size, 52, 0.07) * 0.8)


@forms(ID, "attack", "attack", 2, d=0.45)
def attack(r, f):
    return room(r, mix(whoosh(r, 0.15, 200, 900, 0.8, 1.2, 0.6) * 0.5, at(knock(r, 0.8 + 0.15 * f), 0.035), at(coins(r, 0.25, 26 + 8 * f, [(0, 1), (0.25, 0.1)]), 0.06) * 0.5), "deck")


@forms(ID, "q", own=(1,), d=1.0)
def tow_line(r, f):
    # Leaves at 0.05 s, two hauls from 0.45 s.
    haul = lambda: mix(chain(r, 0.2, 30, 1500, 1.2) * 0.5, hull(r, 0.24, 90) * 0.5)
    return room(r, mix(splash(r, 0.3, 0.7) * 0.4, whoosh(r, 0.4, 220, 1250, 0.35, 1.2) * 0.8, at(chain(r, 0.38, [(0, 70), (0.38, 30)], 1700, 1.0), 0.05) * 0.6, at(diving_bell(r, 262, 0.6), 0.05) * 0.5, at(haul(), 0.45), at(haul(), 0.68) * 0.8, ghosts(r, 0.9, f)), "deck")


@forms(ID, "q_impact", "hit", 1, own=(1,), d=0.55)
def tow_line_hit(r, f):
    return room(r, mix(knock(r, 1.0), at(coins(r, 0.4, [(0, 70), (0.4, 10)], [(0, 1), (0.4, 0.2)]), 0.02) * 0.8, splash(r, 0.3, 0.7) * 0.4), "deck")


@forms(ID, "w", own=(1,), d=0.9)
def hull_patch(r, f):
    # Plank after plank nailed on from 0.07 s.
    planks = mix(*[at(mix(strike(r, "wood", x, 0.2, 0.95, 1.4), smack(r, 0.03, 700, 5000, 0.004) * 0.5, thud(0.15, 170, 70, 0.04) * 0.6), t) * a for t, x, a in ((0.07, 230, 1), (0.19, 280, 0.8), (0.30, 250, 0.8), (0.42, 330, 0.7))])
    return room(r, mix(planks, at(hull(r, 0.5, 80), 0.35) * 0.4, bubbles(r, 0.8, 16, 620) * 0.4, ghosts(r, 0.95, f)), "deck")


@forms(ID, "e", own=(1, 3), d=0.55)
def magclamp(r, f):
    rise = hull(r, 0.27, 70, [(0, 0.2), (0.25, 1), (0.27, 0.2)])
    return room(r, mix(at(knock(r, 1.3), 0.06), rise * 0.9, bubbles(r, 0.27, [(0, 30), (0.27, 90)], 420, [(0, 0.3), (0.27, 1)]) * 0.7, ghosts(r, 0.45, f)), "deck")


@forms(ID, "e_land", "land", own=(1, 3), d=(0.8, 0.8, 0.95))
def lid(r, f):
    shut = mix(*[at(knock(r, r.uniform(0.9, 1.4)), 0.012 * i) * 0.5 for i in range(5 + f)])
    lock = at(mix(strike(r, "iron", 420, 0.25, 0.9, 0.3), strike(r, "plate", 900, 0.12, 0.9, 0.3)), 0.24) * 0.5
    out = [shut, lock, splash(r, 0.6, 1.3) * 0.6, at(coins(r, 0.5, [(0, 60 + 25 * f), (0.5, 8)], [(0, 1), (0.5, 0.2)]), 0.05) * 0.7]
    if f == 3:
        out += [diving_bell(r, 131, 0.95) * 0.9, boom(r, 0.7, 110, 36, 0.2) * 0.6]
    return room(r, mix(*out), "deck", 0.2)


@forms(ID, "r_charge", own=(1, 3), d=1.5)
def charge(r, f):
    # The full 1.5 s: the hull loads up while the lights go out over the floor.
    d = 1.5
    return room(r, mix(hull(r, d, 46, [(0, 0.2), (1.35, 1), (d, 0.5)]) * 1.0, chain(r, d, [(0, 10), (d, 34)], 1500, 1.3, [(0, 0.4), (d, 0.9)]) * 0.45, coins(r, d, [(0, 6), (d, 36)], [(0, 0.3), (d, 1)]) * 0.35, ghosts(r, d, f, [(0, 0), (1.3, 1), (d, 0.4)])), "deck")


@forms(ID, "r", "ult", own=(1, 2, 3), d=(1.6, 1.7, 2.0))
def reel_in(r, f):
    # All of it comes home and arrives together at 0.38 s.
    pull = mix(wash(r, 0.5, [(0, 0.3), (0.38, 1), (0.5, 0)], 200, 1700, 0.75), chain(r, 0.42, 70, 1500, 1.3, [(0, 0.5), (0.42, 1)]) * 0.6, coins(r, 0.42, [(0, 20), (0.4, 80)], [(0, 0.3), (0.42, 1)]) * 0.4)
    here = mix(boom(r, 1.0, 118, 34, 0.24), splash(r, 0.8, 1.6) * 0.8, *[at(knock(r, r.uniform(0.9, 1.5)), 0.014 * i) * 0.35 for i in range(6)], at(coins(r, 0.8, [(0, 110), (0.8, 8)], [(0, 1), (0.8, 0.1)]), 0.03) * 0.7)
    out = [pull, at(here, 0.38), at(diving_bell(r, 165, 1.1), 0.38) * 0.7, at(ghosts(r, 1.3, f), 0.3)]
    if f == 3:
        out.append(at(hull(r, 1.4, 38, [(0, 0.4), (0.4, 1), (1.4, 0)]), 0.42) * 1.0)
    return room(r, mix(*out), "hangar", 0.2)


@forms(ID, "passive_slow_target", "soft", 1, own=(1,), d=0.45)
def weigh(r, f):
    return room(r, mix(coins(r, 0.3, 50, [(0, 1), (0.3, 0.2)]) * 0.9, thud(0.2, 150, 60, 0.05) * 0.7, chain(r, 0.25, 24, 1500, 1.2) * 0.4), "tight")


@forms(ID, "fall", "land", own=(1,), d=1.7)
def fall(r, f):
    # On his back at 0.70 s, the helmet clanks to 0.90 s; coins shower out at 0.61, 0.80
    # and 0.99 s; one rolls off on its own from 0.86 s, wobbles, and lies down at 1.56 s.
    down = mix(at(mix(knock(r, 1.5), boom(r, 0.5, 120, 40, 0.14) * 0.7), 0.70), at(diving_bell(r, 196, 0.8), 0.72) * 0.6, at(strike(r, "iron", 330, 0.2, 0.8, 0.3), 0.87) * 0.35)
    showers = mix(*[at(coins(r, 0.3, [(0, 90), (0.3, 20)], [(0, 1), (0.3, 0.2)]), t) for t in (0.61, 0.80, 0.99)])
    roll = bp(white(r, 0.6), 1800, 4200) * (0.55 + 0.45 * tone(glide(0.6, 9, 22))) * line(0.6, (0, 0.2), (0.3, 1), (0.6, 0.5)) * 0.35
    wobble = mix(*[at(coin(r, 1900, 0.12), 1.44 + 0.03 * i) * (0.5 - 0.06 * i) for i in range(4)], at(coin(r, 1700, 0.15), 1.56) * 0.6)
    return room(r, mix(hull(r, 0.65, 60) * 0.45, down, showers * 0.8, at(roll, 0.86), wobble), "hangar", 0.2)
