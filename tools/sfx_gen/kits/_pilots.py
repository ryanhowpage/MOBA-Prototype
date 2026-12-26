"""Pieces the Pilots group shares: rounds, brass, water, planks, radio beeps."""
from studio import *


def ease_out(x, share=0.5):
    """Fades the last part of `x` to nothing, so it can't stop with a click."""
    f = max(1, int(len(x) * share))
    x = x.copy()
    x[-f:] *= (1 + np.cos(np.linspace(0, math.pi, f))) / 2
    return x


def thud(d=0.3, f0=130, f1=42, tau=0.1, push=1.6):
    return ease_out(thump(d, f0, f1, tau, push))


def blast(r, d=1.2, f0=95, f1=30, tau=0.4):
    return ease_out(boom(r, d, f0, f1, tau))


def beep(f, d=0.09, warm=2600):
    """One note from a small ship's speaker."""
    x = tone(np.full(n_of(d), float(f)), shape="square") * 0.6 + tone(np.full(n_of(d), f * 2.0)) * 0.2
    n = tt(d)
    return bp(x, 400, warm) * np.minimum(1, n / 0.004) * np.minimum(1, (d - n) / 0.02)


def notes(fs, gap=0.1, d=0.09, warm=2600):
    return mix(*[at(beep(f, d, warm), gap * i) for i, f in enumerate(fs)])


def casing(r, size=1.0):
    """A brass case hitting the deck: a bright tick and two small bounces."""
    f = 3300 / size * r.uniform(0.85, 1.2)
    out, t = [], 0.0
    for i in range(3):
        out.append(at(strike(r, "steel", f * r.uniform(0.99, 1.01), 0.13, 0.9, 0.16), t) * 0.55 ** i)
        t += r.uniform(0.05, 0.09) * 0.7 ** i
    return mix(*out)


def brass(r, n, start, spread):
    return mix(*[at(casing(r), start + spread * i / max(n - 1, 1) + r.uniform(0, 0.03)) * r.uniform(0.5, 1.0) for i in range(n)])


def bubble(q, f, d=0.07):
    """A drop falling in: its bubble rings, and rises as it closes."""
    t = tt(d)
    return tone(f * (1 + 5.0 * t)) * np.exp(-t / (d * 0.28)) * np.minimum(1, t / 0.002)


def drops(r, d, rate, lo=420, hi=2300, amp=None):
    return scatter(r, d, rate, lambda q: bubble(q, q.uniform(lo, hi), q.uniform(0.04, 0.1)), amp or [(0, 1), (d, 0.3)], 0.5)


def splash(r, d=0.7, size=1.0):
    """A body hitting water: the slap, the sheet of spray, drops coming back."""
    slap = mix(thud(0.24, 190 / size, 62 / size, 0.06), bp(white(r, 0.12), 250, 2600 / size ** 0.4) * decay(0.12, 0.028, 0.001) * 2.4)
    fc = glide(d, 1700 / size ** 0.4, 3600 / size ** 0.3, 0.5)
    spray = sweep_filter(white(r, d), fc, 0.6) * decay(d, d * 0.2, 0.012) * slow(r, d, 26, 0.45, 1.0) * 2.2
    gulp = tone(glide(0.16, 170 / size, 460 / size, 1.4)) * bell(0.16, 0.45, 1.2) * 0.7
    return mix(slap, spray, at(gulp, 0.05), at(drops(r, d * 0.9, [(0, 55), (d * 0.9, 12)]), 0.08) * 0.42)


def wake(r, d, lo=500, hi=1900, peak=0.45):
    """Something cutting through water at speed."""
    x = whoosh(r, d, lo, hi, peak, 0.8, 0.4, 1.4) * slow(r, d, 32, 0.4, 1.0)
    return mix(x, drops(r, d, 60, 600, 2600, [(0, 0.2), (d * peak, 1), (d, 0.3)]) * 0.3)


def servo(r, d, a, b, amt=0.2):
    f = glide(d, a, b)
    return (lp(tone(f, shape="saw"), 2200) + 0.4 * tone(f * 2.98)) * bell(d, 0.6, 0.8) * amt


def crate(r, f=230, d=0.32, hollow=1.0):
    """Knuckles on a freight crate: planks over an empty box."""
    box = bp(white(r, d), f * 0.8, f * 1.5, 1) * decay(d, 0.035 * hollow, 0.001) * 1.6
    return mix(strike(r, "wood", f * r.uniform(0.95, 1.05), d, 0.55, 1.5), strike(r, "wood", f * 2.15, d * 0.7, 0.7, 0.9) * 0.6, box)


def planks(r, d, rate, f=420):
    """Boards coming down on a steel deck."""
    return scatter(r, d, rate, lambda q: mix(strike(q, "wood", f * q.uniform(0.6, 2.1), 0.14, 0.75, 1.3), strike(q, "plate", 340 * q.uniform(0.8, 1.3), 0.12, 0.4, 0.15) * 0.25), [(0, 1), (d, 0.35)], 0.5)


def splinter(r, d=0.22):
    """Wood tearing."""
    return scatter(r, d, [(0, 190), (d, 30)], lambda q: strike(q, "wood", q.uniform(700, 3400), 0.05, 0.95, 0.8), [(0, 1), (d, 0.2)], 0.5) * 0.6


def slice_(r, d=0.13, lo=1700, hi=6200, ring=2700):
    """A knife's edge through the air, and its ring."""
    air = sweep_filter(white(r, d), np.concatenate([np.geomspace(lo, hi, n_of(d * 0.5)), np.geomspace(hi, lo * 1.4, n_of(d) - n_of(d * 0.5))]), 1.5) * bell(d, 0.45, 1.6) * 2.4
    return mix(air, at(strike(r, "steel", ring * r.uniform(0.97, 1.03), 0.24, 0.9, 0.35), d * 0.4) * 0.35)
