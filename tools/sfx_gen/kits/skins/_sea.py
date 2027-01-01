"""Water, bubbles and harp strings for the ocean skins (Siren Song, Drowned
Admiral) and Lucky Goldfish. Helpers only: it makes no files of its own."""
from kits.cadence import string
from kits.chorus import sing
from studio import *

__all__ = ["bloop", "bubbles", "splash", "wash", "pour", "harp", "gliss", "voice", "chime", "under"]


def bloop(r, f=600.0, d=0.12, rise=0.7):
    """One bubble: a small round note that slides up as it closes."""
    t = np.linspace(0, 1, n_of(d))
    x = tone(f * (1 + rise * t ** 1.5)) + 0.22 * tone(f * 2.01 * (1 + rise * t ** 1.5))
    return ease_out(x * decay(d, d * 0.32, 0.004), 0.3)


def bubbles(r, d, rate=16, f=700.0, amp=None):
    """A string of bubbles of many sizes: the big ones low and slow."""
    def one(q):
        g = f * float(q.choice([0.45, 0.6, 0.8, 1.0, 1.3, 1.7, 2.2])) * q.uniform(0.9, 1.1)
        return bloop(q, g, float(np.clip(70.0 / g, 0.035, 0.2)), q.uniform(0.3, 0.9))
    return scatter(r, d, rate, one, amp, 0.45) * 0.6


def splash(r, d=0.7, size=1.0):
    """Something lands in water: a slap, the hole closing over, drops falling back."""
    slap = mix(smack(r, 0.09, 350 / size, 4200, 0.02) * 0.8, thump(0.26, 190 / size, 65 / size ** 0.5, 0.06) * 0.8)
    crown = sweep_filter(white(r, d), glide(d, 2600 / size ** 0.4, 700, 0.5), 0.7) * decay(d, 0.16 * size, 0.012) * slow(r, d, 30, 0.5, 1.0) * 2.2
    close = bloop(r, 230 / size, 0.2, 0.9) * 0.9
    drops = bubbles(r, d, [(0, 8), (d * 0.3, 34), (d, 6)], 1150 / size ** 0.5, [(0, 0), (d * 0.25, 1), (d, 0.15)])
    return mix(slap, crown, at(close, 0.055), drops * 0.75)


def wash(r, d, amp=None, lo=260, hi=2100, peak=0.45):
    """A wave: a broad roll of water that brightens to foam as it breaks."""
    n = n_of(d)
    k = max(2, int(n * peak))
    f = np.concatenate([np.geomspace(lo, hi, k), np.geomspace(hi, lo * 2.2, n - k)])
    roll = sweep_filter(pink(r, d), f, 0.7) * 2.2 + lp(pink(r, d), 260) * 1.4
    foam = hp(white(r, d), 2600) * line(d, (0, 0), (d * peak, 0.7), (d, 0.35)) * slow(r, d, 40, 0.3, 1.0)
    return mix(roll * slow(r, d, 9, 0.7, 1.1), foam * 0.7) * (line(d, *amp) if amp else bell(d, peak, 1.2))


def pour(r, d, amp=None, f=520.0):
    """Water running out of something: a steady gurgle."""
    x = bubbles(r, d, 55, f, [(0, 1), (d, 1)])[:n_of(d)] * 0.9 + bp(pink(r, d), 400, 2600) * slow(r, d, 16, 0.25, 1.0) * 1.1
    return x * (line(d, *amp) if amp else bell(d, 0.3, 1.0))


def harp(r, f, d=1.4, bright=0.45):
    """A concert harp's string: rounder and longer than Cadence's own lyre."""
    return mix(string(r, f, d, bright), ease_out(tone(np.full(n_of(d), f)) * decay(d, d * 0.28, 0.003), 0.3) * 0.35)


def gliss(r, notes, gap=0.03, d=1.4, bright=0.5, lift=0.04):
    """A hand drawn across the strings."""
    return mix(*[at(harp(r, f, d, bright) * (0.7 + lift * i), gap * i) for i, f in enumerate(notes)])


def voice(r, d, notes, a="oo", b=None, amp=None):
    """The wordless singer."""
    return sing(r, d, notes, a, amp or [(0, 0), (d * 0.25, 1), (d * 0.6, 0.8), (d, 0)], b, 3, 0.05)


def chime(r, f, d=0.7):
    """A wooden chime: a hollow bar tapped by its neighbor."""
    bar = mix(strike(r, "wood", f, d, 0.55, 3.2, 0.004), ease_out(tone(np.full(n_of(d), f)) * decay(d, 0.13, 0.002), 0.3) * 0.7)
    return mix(bar, at(strike(r, "wood", f * 1.335, d * 0.7, 0.4, 2.2, 0.004) * 0.28, 0.045))


def under(x, f=900):
    """Heard from under the surface."""
    return lp(x, f, 2) * 1.5
