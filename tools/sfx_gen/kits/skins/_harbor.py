"""Hulls, bells, horns, chain and deep water for the five Harbor Flagships
(Leviathan Works, Iron Tide, World Anchor, Ghost Fleet, Last Light). Helpers
only: it makes no files of its own."""
from build import sound
from kits.skins._sea import bloop, bubbles, pour, splash, under, wash
from studio import *

__all__ = ["forms_of", "bloop", "bubbles", "pour", "splash", "under", "wash", "hull", "ship_bell", "whale", "foghorn", "winch",
           "broadside", "pipe", "rope", "lamp", "stars", "filings", "clang"]


def forms_of(name):
    """`each` for one skin: registers a sound once per form. The first form listed gets the plain name."""
    def each(slot, kind="cast", takes=1, forms=(1, 2, 3)):
        def add(fn):
            for form in forms:
                make = lambda r, form=form: fn(r, form)
                make.__module__ = fn.__module__
                sound(name + slot + ("" if form == forms[0] else "_%d" % form), kind, takes)(make)
            return fn
        return add
    return each


def hull(r, d, a=46, b=70, amp=None, size=1.0):
    """Ship's plates taking a load: a slow groan that rings the hold."""
    x = groan(r, d, glide(d, a, b), 0.8, amp or [(0, 0), (d * 0.3, 1), (d, 0)], (150 / size, 390 / size, 840 / size))
    return mix(x, bp(x, 90 / size, 260 / size) * 0.8)


def clang(r, f=160.0, d=0.6, ring=0.6):
    """Iron on hull plate."""
    return mix(strike(r, "iron", f, d, 0.85, ring), strike(r, "plate", f * 2.2, d * 0.7, 0.8, 0.5) * 0.5, thump(0.28, 145, 50, 0.08), smack(r, 0.05, 500, 5500, 0.009) * 0.7)


def ship_bell(r, f=311.0, d=1.4, hard=0.5):
    """A ship's bell, struck once."""
    return mix(strike(r, "bell", f, d, hard, 0.45, 0.002), strike(r, "steel", f * 3.0, 0.06, 0.9, 0.05) * 0.25)


def whale(r, d, notes, amp=None, chest=1.0):
    """Whale song: one long voice bending from note to note, with its own echo off the deep."""
    n = n_of(d)
    f = np.exp(np.interp(np.linspace(0, len(notes) - 1, n), np.arange(len(notes)), np.log(notes)))
    f = f * (1 + 0.012 * np.sin(2 * math.pi * 5.2 * tt(d)))
    x = tone(f) + 0.55 * tone(f * 2.0) + 0.30 * tone(f * 3.01) + 0.14 * tone(f * 4.02) + 0.4 * chest * tone(f * 0.5)
    x = x * slow(r, d, 7, 0.75, 1.0) * line(d, *(amp or [(0, 0), (d * 0.2, 1), (d * 0.7, 0.8), (d, 0)])) * 0.5
    return mix(x, at(lp(x, 700) * 0.35, 0.13))


def foghorn(r, d, f=98.0, amp=None):
    """A lighthouse's horn heard over water: two reeds, a little apart, that swell and never bark."""
    k = np.full(n_of(d), float(f)) * slow(r, d, 4, 0.994, 1.006)
    raw = drive(tone(k, shape="saw") + 0.8 * tone(k * 1.262, shape="saw", ph=1.0), 1.4)
    x = lp(raw, 360) + bp(raw, 380, 820, 1) * 0.6 + bp(pink(r, d), 200, 900) * 0.15
    return x * line(d, *(amp or [(0, 0), (d * 0.25, 1), (d * 0.7, 0.85), (d, 0)])) * 0.7


def winch(r, d, rate=30, f=1500.0, weight=1.6, amp=None):
    """Heavy chain coming in over a winch: links, and the pawl that drops behind each one."""
    pawls = scatter(r, d, rate, lambda q: strike(q, "iron", f * 0.42 * q.uniform(0.95, 1.05), 0.07, 0.9, 0.12), amp, 0.3)
    return mix(chain(r, d, rate, f, weight, amp), pawls * 0.4)


def broadside(r, guns=3, gap=0.08, size=1.0, far=900):
    """Ship's guns going off one after another, a long way out over the water."""
    shots = mix(*[at(mix(burst(r, 0.8, 92 / size, 32, 0.2), smack(r, 0.12, 200, 2600, 0.03) * 0.8), gap * i + r.uniform(0, 0.015)) * r.uniform(0.75, 1.0) for i in range(guns)])
    return mix(lp(shots, far), lp(pink(r, 0.9), 320) * decay(0.9, 0.25, 0.06) * 0.8)


def pipe(r, d, notes, amp=None):
    """A bosun's pipe: thin, breathy, and it warbles as it changes note. Kept soft: it is high."""
    n = n_of(d)
    f = np.interp(np.linspace(0, len(notes), n, endpoint=False), np.arange(len(notes)) + 0.35, notes)
    f = f * (1 + 0.012 * np.sin(2 * math.pi * 19 * tt(d)))
    x = tone(f) + 0.12 * tone(f * 2) + bp(white(r, d), 1500, 3600) * 0.12
    return x * line(d, *(amp or [(0, 0), (0.03, 1), (d * 0.8, 0.8), (d, 0)])) * 0.35


def rope(r, d, a=80, b=125, amp=None):
    """Rigging creaking as the wind leans on it."""
    return groan(r, d, glide(d, a, b), 1.1, amp or [(0, 0), (d * 0.35, 1), (d, 0)], (360, 820, 1650))


def lamp(r, d, rate=16, f=1300.0, amp=None):
    """A lighthouse lamp's clockwork being wound: brass teeth, evenly spaced."""
    out = [np.zeros(n_of(d))]
    for i in range(int(d * rate)):
        t = i / rate
        k = float(np.interp(t, [p[0] for p in amp], [p[1] for p in amp])) if amp else 1.0
        out.append(at(mix(strike(r, "steel", f * (1.0 if i % 2 else 0.84) * r.uniform(0.98, 1.02), 0.06, 0.8, 0.05), strike(r, "wood", f * 0.35, 0.04, 0.8, 0.6) * 0.6) * k, t))
    return mix(*out) * 0.7


def stars(r, notes, gap=0.05, d=0.7):
    """Stars caught in a chain: cold little glass notes, the last one ringing."""
    return mix(*[at(mix(strike(r, "glass", f, d, 0.4, 0.4, 0.004), tone(np.full(n_of(d), f)) * decay(d, d * 0.22, 0.008) * 0.35), gap * i) * (0.6 + 0.4 * (i + 1) / len(notes)) for i, f in enumerate(notes)]) * 0.6


def filings(r, d, amp=None, rate=150, top=5200):
    """Black iron sand on the move: a hiss made of thousands of needles."""
    grains = scatter(r, d, rate, lambda q: strike(q, "steel", q.uniform(1800, top), 0.03, 0.9, 0.05), amp, 0.5)[:n_of(d)] * 0.45
    rush = bp(pink(r, d), 900, top) * slow(r, d, 26, 0.35, 1.0) * 0.9
    return grains + rush * (line(d, *amp) if amp else 1.0)
