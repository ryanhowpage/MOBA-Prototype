"""Voices and bodies shared by the camp, objective and minion kits (not a kit
itself: build.py skips files that start with an underscore)."""
from studio import *


def throat(r, d, f, vowels, rough=0.5, breath=0.4, amp=None, wide=1.5):
    """A big chest: a rough low buzz pushed through a few moving hollows.
    `f` is the pitch, `vowels` the hollows as (start Hz, end Hz, level)."""
    f = f if not np.isscalar(f) else np.full(n_of(d), float(f))
    f = f * slow(r, d, 14, 1 - 0.10 * rough, 1 + 0.10 * rough)
    buzz = tone(f, shape="saw") * (1 - 0.5 * rough * slow(r, d, 38, 0.0, 1.0))
    # Every other beat of the cords is weaker: that is what a growl is.
    buzz = buzz * (1 - 0.45 * rough * np.maximum(0, tone(f * 0.5)))
    air = pink(r, d) * (0.4 + 0.6 * np.maximum(0, tone(f)))
    src = buzz * 0.8 + air * breath * 2.0
    out = lp(src, 180) * 0.5
    for a, b, g in vowels:
        out = out + sweep_filter(src, glide(d, a, b), wide * 2.0) * g
    return drive(out, 1.6) * (line(d, *amp) if amp else bell(d, 0.3, 1.0))


def servo(r, d, a, b, amp=0.3):
    """A joint motor turning: a thin geared whine."""
    f = glide(d, a, b) * slow(r, d, 20, 0.985, 1.015)
    x = tone(f, shape="saw") * 0.6 + tone(f * 2.51) * 0.25
    return lp(x, 3200) * bell(d, 0.45, 0.8) * amp


def bubble(r, f, d=0.09):
    """One bubble: a small note that slides up as it closes."""
    return tone(glide(d, f, f * r.uniform(1.6, 2.4), 1.6)) * decay(d, d * 0.33, 0.004)


def bubbles(r, d, rate, lo=280, hi=1300, amp=None):
    return scatter(r, d, rate, lambda q: bubble(q, q.uniform(lo, hi), q.uniform(0.05, 0.12)), amp, 0.5) * 0.6


def splash(r, d=0.5, size=1.0):
    """A body breaking the water: a slap, spray, and drops coming back."""
    slap = mix(thump(0.18, 170 / size, 70 / size, 0.05, 1.2) * 0.8, bp(white(r, 0.12), 350, 3800) * decay(0.12, 0.03, 0.001) * 1.6)
    spray = sweep_filter(white(r, d), glide(d, 3600, 1300), 0.7) * line(d, (0, 0), (0.03, 1), (d * 0.5, 0.35), (d, 0)) * 1.3
    return mix(slap, spray, at(bubbles(r, d, 30, 500, 1900, [(0, 0.8), (d, 0.1)]), 0.05))


def rotor(r, d, blades, f, spread=0.03, n=2, chop=0.7, amp=None):
    """Ducted propellers: `n` of them near `f` turns a second with `blades`
    blades each, so they beat against each other as real ones do."""
    f = f if not np.isscalar(f) else np.full(n_of(d), float(f))
    x = np.zeros(n_of(d))
    for _ in range(n):
        g = f * (1 + spread * r.uniform(-1, 1)) * blades
        ph = r.uniform(0, 6)
        beat = (0.5 + 0.5 * tone(g, ph=ph)) ** 3
        x += bp(pink(r, d), 220, 2600) * (1 - chop + chop * beat) * 1.6
        x += lp(tone(g, shape="saw", ph=ph), 900) * 0.32 + tone(g * 6.03, ph=ph) * 0.03
    return x / n ** 0.5 * (line(d, *amp) if amp else 1.0)


def scrap_hit(r, f=420, d=0.22, ring=0.25):
    """Thin, loose plate being struck."""
    return mix(strike(r, "plate", f, d, 0.75, ring), smack(r, 0.03, 700, 6000, 0.006) * 0.5,
               at(strike(r, "plate", f * r.uniform(1.5, 2.1), d * 0.6, 0.6, ring * 0.7), r.uniform(0.01, 0.03)) * 0.4)


def fall_apart(r, d, rate=16, f=600, mat="plate"):
    """Parts hitting the deck one after the other, fewer and smaller."""
    return scatter(r, d, [(0, rate), (d, rate * 0.25)],
                   lambda q: mix(strike(q, mat, f * q.uniform(0.5, 2.0), 0.18, 0.7, 0.3), thump(0.06, 180, 90, 0.015, 1.0) * 0.5),
                   [(0, 1), (d, 0.3)], 0.5) * 0.7
