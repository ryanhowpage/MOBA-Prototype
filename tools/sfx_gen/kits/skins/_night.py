"""What the Night Wings skins share: feathered and dusty wings, a raven's
croak, a barn owl's screech, a glass harp and the clicks of a shell."""
from studio import *


def beat(r, d=0.2, size=1.0, soft=0.5):
    """One beat of a feathered wing: air pushed down, feathers brushing.
    `soft` 1 is an owl's, 0 a raven's."""
    push = bp(pink(r, d), 130 / size, 900 / size) * bell(d, 0.42, 1.7) * 3.0
    brush = bp(white(r, d), 1100, 5200 - 2600 * soft) * bell(d, 0.55, 2.2) * slow(r, d, 60, 0.2, 1.0) * (1.2 - 0.9 * soft)
    return mix(push, brush)


def flock(r, d, rate=14, amp=None, size=0.45, soft=0.1):
    """Many wings at once."""
    return scatter(r, d, rate, lambda q: beat(q, q.uniform(0.07, 0.12), size * q.uniform(0.8, 1.25), soft), amp, 0.4)


def croak(r, d=0.26, f=128, low=1.0):
    """A raven: a hoarse throat rattling about thirty times a second."""
    n = glide(d, f * 1.12, f * 0.86)
    throat = np.tanh(tone(n * slow(r, d, 40, 0.92, 1.08), shape="saw") * 2.0) + bp(white(r, d), 500, 3500) * 0.9
    rattle = 0.35 + 0.65 * np.maximum(0, tone(line(d, (0, 36), (d, 27)))) ** 0.7
    x = sum(sweep_filter(throat, c * low * line(d, (0, 0.92), (d * 0.3, 1.06), (d, 0.9)), 5.5) * a for c, a in ((820, 1.0), (1480, 0.9), (2650, 0.45)))
    return x * rattle * line(d, (0, 0), (0.02, 1), (d * 0.65, 0.85), (d, 0)) * 0.7


def screech(r, d=0.5, f=1500):
    """A barn owl: a torn scream that is more air than voice."""
    n = line(d, (0, f * 0.8), (d * 0.25, f * 1.12), (d * 0.8, f), (d, f * 0.7)) * slow(r, d, 55, 0.94, 1.06)
    voice = np.tanh(tone(n, shape="saw") * 1.6) * slow(r, d, 90, 0.2, 1.0)
    air = sweep_filter(white(r, d), n * 2.1, 2.2) * 2.4 + sweep_filter(white(r, d), n * 1.1, 3.0) * 1.2
    return bp(voice * 0.55 + air, 900, 7500) * line(d, (0, 0), (d * 0.12, 0.8), (d * 0.5, 1), (d * 0.85, 0.7), (d, 0)) * 0.75


def dust(r, d, amp=None, f=3000):
    """Powder off a wing: a fine, grainy breath."""
    x = sweep_filter(white(r, d), f * slow(r, d, 6, 0.75, 1.25), 1.0) * slow(r, d, 80, 0.15, 1.0)
    return x * (line(d, *amp) if amp else bell(d, 0.3, 1.2)) * 1.1


def flit(r, d, rate=34, amp=None, pane=0.35):
    """A moth's wings against a lamp's glass: quick, papery, with a tick of glass."""
    def tap(q):
        w = q.uniform(0.018, 0.03)
        paper = bp(white(q, w), 500, 3000) * bell(w, 0.35, 1.5) * 2.0
        return mix(paper, strike(q, "glass", q.uniform(1500, 2600), 0.08, 0.3, 0.10) * pane * (q.random() < 0.5))
    return scatter(r, d, rate, tap, amp, 0.4)


def harp(r, f, d=1.2, amp=None, wet=5.0):
    """A wet finger around the rim of a wine glass."""
    f = float(f)
    x = sum(tone(np.full(n_of(d), f * q) * slow(r, d, 3, 0.9985, 1.0015), ph=r.uniform(0, 6)) * a for q, a in ((1, 1.0), (2.0, 0.22), (2.76, 0.10), (4.1, 0.05)) if f * q < 9500)
    x = x * (0.78 + 0.22 * np.sin(2 * math.pi * wet * tt(d) + r.uniform(0, 6)))
    rub = sweep_filter(white(r, d), np.full(n_of(d), min(f * 2, 6000)), 9.0) * 0.16
    return (x * 0.5 + rub) * (line(d, *amp) if amp else line(d, (0, 0), (min(0.12, d * 0.25), 1), (d * 0.55, 0.7), (d, 0)))


def click(r, f=1500, hard=0.95):
    """One joint of a shell: dry, with nothing ringing after it."""
    return mix(strike(r, "wood", f * r.uniform(0.94, 1.06), 0.06, hard, 0.35), bp(white(r, 0.012), 1800, 9000) * decay(0.012, 0.0022, 0.0002) * 1.8, thud(0.05, 300, 170, 0.012) * 0.5)


def clicks(r, times, f=1500, step=1.0):
    return mix(*[at(click(r, f * step ** i), t) * (0.75 + 0.25 * (i == len(times) - 1)) for i, t in enumerate(times)])


def slice_(r, d=0.2, lo=900, hi=7000, ring=0.12):
    """One thin blade, very fast."""
    return mix(whoosh(r, d, lo, hi, 0.32, 1.9, 0.12, 3.0), strike(r, "steel", 2300 * r.uniform(0.96, 1.05), d + 0.1, 0.95, ring) * 0.35, at(bp(white(r, 0.03), 3000, 11000) * decay(0.03, 0.006, 0.0004) * 0.9, d * 0.3))
