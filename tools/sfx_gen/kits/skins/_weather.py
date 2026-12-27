"""Weather small enough to keep: a shepherd's flute, a kite string in the wind,
rain out of one cloud, and thunder that is far off until it is here. Shared by
Eye Of The Storm (Gyre) and Storm Caller (Ion)."""
from studio import *
from kits.gyre import gale, cloud
from kits.gyre import thunder as roll
from kits.skins._wild import rain, wire


def done(r, x, d, place="deck", wet=None, fade=0.25):
    """In its room, and over at `d` seconds: a skin's whole set has to stay small."""
    return cut(room(r, x, place, wet), d, min(fade, d * 0.5))


def flute(r, d, f, amp=None, breath=0.35, bend=0.0):
    """One note on a wooden flute: the tongue, the air, then the note with a
    slow shake in it. `bend` slides it up into place (in semitones)."""
    t = tt(d)
    slide = 2 ** (-bend * np.exp(-t / 0.05) / 12)
    shake = 1 + 0.006 * np.sin(2 * math.pi * 5.2 * t + r.uniform(0, 6)) * np.clip((t - 0.12) / 0.15, 0, 1)
    fr = f * slide * shake * slow(r, d, 6, 0.998, 1.002)
    env = line(d, *(amp or [(0, 0), (0.03, 1), (d * 0.7, 0.8), (d, 0)]))
    x = sum(tone(fr * n, ph=r.uniform(0, 6)) * a for n, a in ((1, 1.0), (2, 0.34), (3, 0.16), (4, 0.05)))
    air = sweep_filter(white(r, d), fr * 2.0, 3.0) * breath + bp(white(r, d), 2200, 6500) * breath * 0.18
    chiff = bp(white(r, d), f * 1.8, f * 5) * np.exp(-t / 0.014) * 0.7
    return (x * 0.55 + air) * env + chiff * breath


def tune(r, notes, gap=0.12, d=0.3, last=0.6, **k):
    """Notes in a row, the last one held."""
    return mix(*[at(flute(r, last if i == len(notes) - 1 else d, f, **k), gap * i) for i, f in enumerate(notes)])


def hum(r, d, f=196.0, amp=None, gust=5.0):
    """A long string humming in the wind: it leans on one harmonic, then another."""
    x = np.zeros(n_of(d))
    fr = np.full(n_of(d), float(f)) if np.isscalar(f) else f
    fr = fr * slow(r, d, gust, 0.985, 1.02)
    for n, a in ((1, 0.5), (2, 0.8), (3, 0.7), (4, 0.45), (5, 0.35), (7, 0.18)):
        x += tone(fr * n, ph=r.uniform(0, 6)) * slow(r, d, gust * 1.6, 0.1, 1.0) * a
    return drive(x * 0.5, 1.3) * (line(d, *amp) if amp else bell(d, 0.35, 1.0))


def far(r, d=1.0):
    """Thunder a valley away, with enough body for a small speaker."""
    return mix(roll(r, d, 0.0), bp(pink(r, d), 160, 700) * slow(r, d, 8, 0.1, 1.0) * decay(d, d * 0.35, 0.03) * 1.4)


def near(r, d=0.9):
    """The same thunder, here."""
    crack = scatter(r, 0.16, [(0, 130), (0.16, 40)], lambda q: bp(white(q, 0.03), 700, 9000) * decay(0.03, 0.005, 0.0002) * 2.4, [(0, 1), (0.16, 0.2)], 0.5)
    return mix(crack, roll(r, d, 1.0) * 1.1, burst(r, min(d, 0.8), 120, 38, 0.16) * 0.7)
