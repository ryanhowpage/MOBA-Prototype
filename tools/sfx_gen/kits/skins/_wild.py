"""Leaves, birds, wet traps, hooves, wing hum and taut wire for the Wild skins.
Helpers only: it makes no files of its own."""
from kits.bloom import leaves
from studio import *

__all__ = ["leaves", "creep", "squelch", "jaws", "bird", "rain", "door", "hoof", "chimes", "wings", "click", "wire", "feet", "boulder", "ringing"]


def creep(r, d, lo=48, hi=120, amp=None):
    """A thick green stem bending: slow creaks, hollow and close."""
    return groan(r, d, glide(d, lo, hi), 0.9, amp or [(0, 0.3), (d * 0.7, 1), (d, 0)], (360, 820, 1650))


def squelch(r, d=0.12, f=420.0):
    """Something wet closing: a sucking slide down and a few drops."""
    t = np.linspace(0, 1, n_of(d))
    body = sweep_filter(white(r, d), f * (3.4 - 2.2 * t), 2.2) * bell(d, 0.25, 1.4) * 1.4
    gulp = tone(f * (1.1 - 0.6 * t)) * bell(d, 0.3, 1.5) * 0.8
    drops = [at(ease_out(tone(glide(0.05, f * q, f * q * 1.8)) * decay(0.05, 0.014, 0.003)), d * 0.7 + 0.035 * i) * 0.35 for i, q in enumerate((1.9, 2.6))]
    return mix(body, gulp, *drops)


def jaws(r, size=1.0):
    """A leaf mouth snapping shut: the clap, the teeth meshing, the wet inside."""
    teeth = mix(*[at(strike(r, "wood", 1150 / size ** 0.5 * r.uniform(0.85, 1.25), 0.05, 0.9, 0.6), 0.004 + 0.007 * i) for i in range(5)])
    return mix(smack(r, 0.07, 420 / size ** 0.5, 5200, 0.012) * 0.9, strike(r, "wood", 290 / size, 0.2, 0.8, 1.0), thud(0.2, 210 / size, 80 / size ** 0.5, 0.045) * 0.9, teeth * 0.45, at(squelch(r, 0.13, 430 / size ** 0.4), 0.012) * 0.8)


def bird(r, song, d=0.09, gap=0.10):
    """A small bird. `song` is a row of (from, to) pitches in Hz, one chirp each."""
    out = []
    for i, (a, b) in enumerate(song):
        k = n_of(d)
        f = glide(d, a, b) * (1 + 0.025 * tone(np.full(k, 34.0)))
        out.append(at((tone(f) + 0.18 * tone(f * 2)) * bell(d, 0.4, 1.3), i * gap + r.uniform(0, 0.008)))
    return mix(*out)


def rain(r, d, amp=None, rate=70):
    """Drops on broad leaves: soft taps, some low, over a thin hush."""
    def drop(q):
        f = q.uniform(520, 1900)
        return mix(tone(glide(0.04, f * 1.2, f)) * decay(0.04, 0.009, 0.001) * 0.6, bp(white(q, 0.02), 1200, 6000) * decay(0.02, 0.004) * 0.7)
    x = cut(scatter(r, d, rate, drop, None, 0.5), d) + bp(white(r, d), 2200, 7000) * 0.06
    return x * line(d, *(amp or [(0, 0), (d * 0.2, 1), (d, 0)]))


def door(r, d=0.5, size=1.0):
    """A stone door run along its sill and shut at the end of `d`."""
    run = (bp(pink(r, d), 150 / size, 1300) * slow(r, d, 24, 0.3, 1.0) * 1.5 + groan(r, d, 62 / size, 1.0, [(0, 1), (d, 1)], (170, 380, 820)) * 0.6) * line(d, (0, 0), (d * 0.2, 0.7), (d * 0.92, 1), (d, 0))
    shut = mix(strike(r, "stone", 118 / size, 0.4, 0.8, 2.0), strike(r, "stone", 330 / size, 0.2, 0.9, 1.3) * 0.6, thud(0.35, 130 / size, 46, 0.09) * 1.1, smack(r, 0.05, 300, 3000, 0.012) * 0.6)
    return mix(run, at(shut, d * 0.95))


def hoof(r, size=1.0):
    """One hoof on moss over stone."""
    return mix(thud(0.18, 170 / size, 70 / size, 0.04), strike(r, "wood", 410 / size, 0.08, 0.6, 1.0) * 0.55, bp(pink(r, 0.09), 500, 3200) * decay(0.09, 0.022, 0.003) * 0.9)


def chimes(r, notes, gap=0.05, d=0.7, ring=0.3):
    """Hanging glass, struck one after another."""
    return mix(*[at(strike(r, "glass", f, d, 0.55, ring, 0.003) * (1 - 0.05 * i), gap * i) for i, f in enumerate(notes)])


def wings(r, d, f=120, amp=None, blur=1.0):
    """Four thin wings beating: a fluttering hum with a dry papery edge."""
    f = f if not np.isscalar(f) else np.full(n_of(d), float(f))
    x = np.zeros(n_of(d))
    for det in (1.0, 1.013, 0.988, 1.031):
        x += tone(f * det * slow(r, d, 7, 0.985, 1.015), shape="saw", ph=r.uniform(0, 6))
    beat = 0.45 + 0.55 * np.maximum(0, tone(f / 3.0))
    paper = bp(white(r, d), 2400, 7500) * np.maximum(0, tone(f)) ** 2 * 0.55 * blur
    return (bp(x, 200, 2300) * 0.42 * beat + paper) * line(d, *(amp or [(0, 0), (d * 0.3, 1), (d, 0)]))


def click(r, f=2600.0):
    """A dragonfly's shell clicking: one hard, tiny tick."""
    return mix(strike(r, "wood", f, 0.03, 1.0, 0.5), strike(r, "steel", f * 1.7, 0.04, 1.0, 0.05) * 0.35, smack(r, 0.012, 1800, 9000, 0.002) * 0.6)


def wire(r, f=220.0, d=0.6, slide=1.0, hard=0.8):
    """Taut web wire plucked: a bright string whose pitch runs to f * slide."""
    k = n_of(d)
    fr = f * np.geomspace(1.0, slide, k) * (1 + 0.02 * np.exp(-tt(d) / 0.02))
    x = np.zeros(k)
    for n in range(1, 9):
        x += tone(fr * n * (1 + 0.0006 * n * n), ph=r.uniform(0, 6)) * decay(d, 0.42 * d / n ** 0.75, 0.001) / n ** (1.35 - 0.6 * hard)
    return ease_out(mix(x * 0.5, bp(white(r, 0.02), 1500, 8000) * decay(0.02, 0.004) * hard * 0.8))[:k]


def feet(r, d=0.3, rate=26, f=1700, amp=None):
    """Eight light feet running: quick pin-point taps in uneven pairs."""
    out, t, i = [], 0.0, 0
    while t < d:
        a = float(np.interp(t, [p[0] for p in amp], [p[1] for p in amp])) if amp else 1.0
        out.append(at(mix(strike(r, "wood", f * r.uniform(0.85, 1.2), 0.035, 0.95, 0.5), strike(r, "steel", f * 2.1, 0.03, 0.9, 0.04) * 0.25) * a * (1.0 if i % 2 else 0.65), t))
        t += (0.6 if i % 2 else 1.4) / rate
        i += 1
    return mix(*out)


def boulder(r, size=1.0, d=0.4):
    """Black meteor rock on rock: dense, dry and heavy."""
    return mix(strike(r, "stone", 205 / size, d, 0.95, 2.0), strike(r, "stone", 520 / size ** 0.7, d * 0.5, 0.95, 1.2) * 0.7, strike(r, "iron", 260 / size, d * 0.7, 0.9, 0.12) * 0.35, thud(0.28, 150 / size ** 0.6, 50, 0.07) * 0.9, smack(r, 0.05, 350, 4500, 0.010) * 0.7)


def ringing(r, f=1568.0, d=1.0, amp=1.0):
    """A crystal singing: one high pure note, its fifth, and a slow shiver."""
    t = tt(d)
    shiver = 1 + 0.18 * np.sin(2 * math.pi * 6.5 * t)
    x = sum(tone(np.full(n_of(d), f * q)) * decay(d, d * k, 0.004) * a for q, k, a in ((1, 0.34, 1.0), (1.003, 0.30, 0.6), (1.498, 0.22, 0.45), (2.76, 0.09, 0.3)))
    return ease_out(mix(x * shiver * 0.45, strike(r, "glass", f, min(d, 0.3), 0.9, 0.12, 0.004) * 0.5))[:n_of(d)] * amp
