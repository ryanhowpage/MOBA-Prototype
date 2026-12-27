"""Winter sounds for the ice skins (Ice Palace, Ice Serpent, Frozen Knight,
Snow Leopard, Winter Sniper). Helpers only: it makes no files of its own."""
from functools import wraps

from studio import *

__all__ = ["lasts", "glass_bell", "carillon", "slab", "ice_slide", "creak", "north_wind", "snow_step", "snow_fall", "sword", "armor_plate", "air_out"]


def lasts(d):
    """Ends a sound within `d` seconds: ice rings on for longer than a fight
    can hear, and a whole skin has to stay under 1.2 MB."""
    def wrap(fn):
        @wraps(fn)
        def made(r):
            return cut(fn(r), d, 0.3 * d)
        return made
    return wrap


def glass_bell(r, f=1046.5, d=1.4, soft=0.4):
    """A bell cast in glass: a pure note, its hollow partials, a thin tap."""
    t = tt(d)
    x = sum(tone(f * m * k, d) * g * np.exp(-t / (d * tau)) for m, g, tau in ((1, 1.0, 0.30), (2.76, 0.42, 0.16), (5.40, 0.20, 0.08), (8.93, 0.08, 0.04)) for k in (1.0, 1.0025))
    tap = strike(r, "glass", f * 2.0, 0.12, 1.0 - soft, 0.15) * 0.4
    return mix(x * np.minimum(1.0, t / (0.001 + 0.006 * soft)) * 0.32, tap)


def carillon(r, notes, gap=0.07, d=1.2, soft=0.4):
    """Several glass bells one after another."""
    return mix(*[at(glass_bell(r, f, d, soft), gap * i) * (0.95 ** i) for i, f in enumerate(notes)])


def slab(r, f=300, big=1.0):
    """A block of clear ice set down or split off: weight, ring, crumbs."""
    return mix(strike(r, "ice", f, 0.5 * big, 0.8, 1.6), thump(0.3 * big, 150 / big, 52 / big, 0.08 * big) * 0.9, ice_crack(r, 0.05, f * 2.4, 1.2 * big, 5) * 0.7)


def ice_slide(r, d, lo=700, hi=2400, amp=None):
    """Ice dragged over ice: a hiss that sings and chatters."""
    f = glide(d, hi, lo)
    x = sweep_filter(white(r, d), f, 3.0) * slow(r, d, 42, 0.35, 1.0) + 0.7 * sweep_filter(white(r, d), f * 1.83, 7.0)
    return x * line(d, *(amp or [(0, 0), (d * 0.25, 1), (d, 0)])) * 1.6


def creak(r, d, a=60, b=110, amp=None):
    """Lake ice bending under a weight."""
    return groan(r, d, glide(d, a, b), 0.9, amp or [(0, 0), (d * 0.7, 1), (d, 0.2)], (310, 820, 1900))


def north_wind(r, d, lo=420, hi=1100, q=5.0, amp=None):
    """Wind over a ridge: low air with one thin whistle in it."""
    f = slow(r, d, 1.6, lo, hi)
    x = sweep_filter(white(r, d), f, q) * 1.5 + sweep_filter(white(r, d), f * 2.02, q * 2) * 0.5 + lp(pink(r, d), 420) * 0.8
    return x * line(d, *(amp or [(0, 0), (d * 0.4, 1), (d, 0)]))


def snow_step(r, heavy=1.0):
    """A foot pressing into dry snow: a soft push, then the squeak of grains."""
    d = 0.16
    grains = scatter(r, d, [(0, 520), (d, 160)], lambda q: bp(white(q, 0.012), 1300, 5600) * decay(0.012, 0.003, 0.0005) * 2.0, [(0, 0.4), (0.05, 1), (d, 0)], 0.5)
    return mix(grains * 0.6, thump(0.14, 120, 62, 0.035, 1.0) * 0.6 * heavy, sweep_filter(pink(r, d), glide(d, 900, 2100), 1.6) * bell(d, 0.35, 1.2) * 0.9)


def snow_fall(r, d, size=1.0, amp=None):
    """A load of snow coming down: no edges, only weight and hiss."""
    env = line(d, *(amp or [(0, 0.2), (d * 0.12, 1), (d, 0)]))
    return (lp(pink(r, d), 520 / size) * 2.6 + bp(white(r, d), 1200, 5200) * slow(r, d, 34, 0.3, 1.0) * 0.55) * env


def sword(r, f=620, d=1.1, bite=0.8):
    """A long blade: steel with ice grown on it."""
    return mix(strike(r, "steel", f, d, bite, 0.7), strike(r, "steel", f * 1.51, d * 0.8, bite, 0.4) * 0.5, strike(r, "ice", f * 1.9, 0.25, 0.9, 0.8) * 0.5, smack(r, 0.04, 900, 9000, 0.006) * 0.6)


def armor_plate(r, f=190, d=0.35):
    """An empty steel harness knocking on itself."""
    return mix(strike(r, "plate", f, d, 0.7, 0.5), at(strike(r, "plate", f * 1.62, d * 0.7, 0.6, 0.3), 0.02) * 0.5, thump(0.2, 145, 60, 0.05) * 0.6)


def air_out(r, d=0.7, f=1500):
    """One breath in cold air."""
    x = sweep_filter(white(r, d), line(d, (0, f * 0.5), (d * 0.3, f), (d, f * 0.35)), 1.3)
    return (x + 0.6 * sweep_filter(pink(r, d), line(d, (0, f * 0.3), (d * 0.3, f * 0.55), (d, f * 0.2)), 1.0)) * bell(d, 0.3, 1.3) * 1.8
