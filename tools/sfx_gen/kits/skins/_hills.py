"""Stone, snow, horns and far bells for the Stone And Snow skins (Mountain Yak,
Mammoth, Balancing Stones, Shattered Moon, Grave Guard). Helpers only: it makes
no files of its own."""
from kits.oort import snow
from studio import *

__all__ = ["snow", "horn", "call", "kettle", "tick", "clack", "stones_fall", "grind", "stream", "bell_far", "rock_crack", "deep"]


def horn(r, d, f=65.4, amp=None, rise=1.0):
    """A long mountain horn: a buzzing lip at the bottom of a wooden tube."""
    n = n_of(d)
    lip = np.full(n, f) * slow(r, d, 5, 0.992, 1.008) * np.concatenate([np.linspace(0.93, 1.0, n // 6), np.linspace(1.0, rise, n - n // 6)])
    buzz = sum(tone(lip * k) * (1.0 / k ** 0.75) for k in range(1, 9))
    air = bp(pink(r, d), 180, 900) * 0.35
    x = drive(buzz * 0.4, 1.8) + air
    return (bp(x, 60, 1500) + bp(x, 190, 420) * 0.8) * (line(d, *amp) if amp else bell(d, 0.35, 0.8))


def call(r, d, a=110, b=150, amp=None):
    """A mammoth's call: a throat as long as a door, breath first and then the note."""
    f = np.concatenate([glide(d * 0.45, a, b), glide(d - d * 0.45, b, a * 0.8)])
    f = np.resize(f, n_of(d)) * slow(r, d, 9, 0.985, 1.015)
    saw = tone(f, shape="saw") * 0.6 + tone(f * 2.01, shape="saw") * 0.25
    throat = bp(saw, 260, 640) * 1.4 + bp(saw, 900, 1500) * 0.8 + lp(saw, 260) * 0.8
    return drive(throat * slow(r, d, 32, 0.55, 1.0), 1.6) * (line(d, *amp) if amp else line(d, (0, 0), (d * 0.18, 0.8), (d * 0.45, 1), (d, 0)))


def kettle(r, d, amp=None, sing=0.5):
    """A kettle on the boil: fat bubbles under the lid, steam, and a small whistle."""
    fat = scatter(r, d, 34, lambda q: tone(glide(0.06, q.uniform(180, 420), q.uniform(420, 900))) * decay(0.06, 0.018, 0.004), None, 0.5)[:n_of(d)]
    lid = scatter(r, d, 13, lambda q: strike(q, "iron", q.uniform(900, 1250), 0.09, 0.7, 0.25), None, 0.4)[:n_of(d)] * 0.5
    note = tone(slow(r, d, 7, 1180, 1260)) * 0.12 * sing + tone(slow(r, d, 7, 1770, 1860)) * 0.05 * sing
    return (fat + lid + gas(r, d, 2300, 0.6, None, 0.3) * 0.5 + note) * (line(d, *amp) if amp else bell(d, 0.35, 0.8))


def tick(r, f=900, d=0.12):
    """One pebble against another."""
    return mix(strike(r, "stone", f, d, 0.85, 1.3), bp(white(r, 0.012), 1800, 7000) * decay(0.012, 0.002, 0.0003) * 0.5)


def clack(r, f=300, d=0.4, ring=2.2):
    """One river stone set down on another: round, dense, and exactly in place."""
    return mix(strike(r, "stone", f, d, 0.7, ring), strike(r, "wood", f * 0.75, d * 0.8, 0.6, 1.8) * 0.6, tick(r, f * 3.1, 0.06) * 0.4, thump(0.18, 165, 75, 0.045) * 0.7)


def stones_fall(r, d, rate=None, f=420, amp=None):
    """Loose rock coming down and rolling to rest."""
    return scatter(r, d, rate or [(0, 55), (d, 6)], lambda q: strike(q, "stone", f * float(q.choice([0.5, 0.7, 1.0, 1.4, 2.1, 3.0])) * q.uniform(0.9, 1.1), 0.12, 0.8, 1.3), amp or [(0, 1), (d, 0.25)], 0.5)[:n_of(d) + n_of(0.12)]


def grind(r, d, amp=None, lo=120, hi=800):
    """A slab dragged across another."""
    x = bp(pink(r, d), lo, hi) * slow(r, d, 42, 0.05, 1.0) * 2.4 + bp(white(r, d), 900, 3200) * slow(r, d, 60, 0.0, 0.7) * 0.4
    return x * (line(d, *amp) if amp else bell(d, 0.5, 0.8))


def stream(r, d, amp=None, f=900):
    """Shallow water running over stones: many small round notes, never the same twice."""
    drops = scatter(r, d, 60, lambda q: tone(glide(0.05, f * q.uniform(0.6, 1.6), f * q.uniform(1.0, 2.4))) * decay(0.05, 0.014, 0.004), None, 0.6)[:n_of(d)]
    return (drops * 0.8 + bp(pink(r, d), 500, 2600) * slow(r, d, 14, 0.35, 1.0) * 0.9) * (line(d, *amp) if amp else bell(d, 0.35, 0.8))


def bell_far(r, f=233.1, d=2.0):
    """A church bell a valley away: the hum gets here, most of the strike does not."""
    return mix(lp(strike(r, "bell", f, d, 0.4, 1.0, 0.002), 1900), lp(strike(r, "bell", f / 2, d, 0.3, 1.0, 0.002), 900) * 0.7)


def rock_crack(r, size=1.0, d=0.4):
    """Rock splitting: a dry snap, then the crack running on through it."""
    snap = mix(smack(r, 0.05, 500 / size, 7000, 0.007) * 1.1, strike(r, "stone", 260 / size, d, 0.9, 1.4), thump(0.25, 150 / size, 50, 0.06))
    run = scatter(r, d, [(0, 130), (d, 12)], lambda q: strike(q, "stone", q.uniform(700, 2600) / size, 0.03, 0.95, 0.6), [(0, 1), (d, 0.1)], 0.5) * 0.6
    return mix(snap, at(run, 0.02))


def deep(r, d, f=49.0, amp=None):
    """A hum too big to come from anywhere in particular, with enough above it for a small speaker."""
    w = slow(r, d, 2.5, 0.6, 1.0)
    x = tone(np.full(n_of(d), f)) + tone(np.full(n_of(d), f * 2.005)) * 0.8 + tone(np.full(n_of(d), f * 4.01)) * 0.5 * w + tone(np.full(n_of(d), f * 6.03)) * 0.3 * w + tone(np.full(n_of(d), f * 9.0)) * 0.12 * w
    return x * 0.6 * (line(d, *amp) if amp else bell(d, 0.4, 0.8))
