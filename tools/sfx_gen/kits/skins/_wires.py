"""What Wiretap's Pirate Radio and Ghost In The Wires share: old lines, old
speakers and the hands on them. Helpers only: it makes no files of its own."""
from kits.wiretap import key, reel, speaker
from studio import *

__all__ = ["key", "reel", "speaker", "wax", "old_record", "concertina", "tune", "squawk", "surf", "sounder", "dial_tone", "plug",
           "ringer", "wires", "far_lines", "wings", "rotary", "fit"]


def fit(x, d):
    """Exactly `d` seconds of `x`: cut with a short fade, or followed by silence."""
    return mix(cut(x, d, 0.02), np.zeros(n_of(d)))


def wax(r, d, amp=None):
    """The surface of an old record: a low hiss, small ticks, and one scratch that comes round."""
    ticks = scatter(r, d, 30, lambda q: smack(q, 0.01, 1300, 6000, 0.0015), None, 0.5) * 0.3
    x = mix(bp(white(r, d), 1200, 5200) * 0.16, ticks, *[at(smack(r, 0.02, 700, 4200, 0.004) * 0.35, t) for t in np.arange(0.11, d, 0.26)])
    return fit(x, d) * line(d, *(amp or [(0, 0), (0.02, 1), (d * 0.8, 0.9), (d, 0)]))


def old_record(r, x, speed=1.0):
    """`x` off a warped record and out of a horn: no bottom, no top, and it wavers. `speed` may be a curve."""
    n = len(x)
    rate = np.interp(np.linspace(0, 1, n), np.linspace(0, 1, np.size(speed)), np.atleast_1d(speed)) * (1 + 0.012 * np.sin(2 * math.pi * 3.1 * np.arange(n) / SR))
    y = np.interp(np.minimum(np.cumsum(rate), n - 1), np.arange(n), x)
    y = bp(drive(y * 1.3, 1.8), 380, 3100)
    return mix(y, bp(y, 850, 1250, 1) * 0.6)


def concertina(r, d, f, push=1.0):
    """One button of a squeezebox: two reeds a hair apart behind a bellows."""
    k = np.full(n_of(d), float(f))
    x = tone(k * 0.997, shape="saw") + 0.8 * tone(k * 1.004, shape="saw", ph=1.3) + 0.35 * tone(k * 2.003, shape="saw", ph=0.4)
    x = bp(x, 220, 3600, 1) + bp(pink(r, d), 500, 2400) * 0.12
    return x * line(d, (0, 0), (0.022, push), (d * 0.6, 0.75), (max(d - 0.03, d * 0.7), 0.6), (d, 0)) * 0.42


## The skin's own shanty, a bar of it, as steps in D minor.
SHANTY = [(0, 1), (0, 0.5), (3, 0.5), (7, 1), (5, 0.5), (3, 0.5), (2, 0.5), (0, 1)]


def tune(r, beat=0.12, notes=None, f=293.7, bass=True):
    """The shanty, `beat` seconds a step, with the left hand under it."""
    parts, t = [], 0.0
    for i, (step, long) in enumerate(notes or SHANTY):
        d = beat * long * 2
        parts.append(at(concertina(r, d * 1.05, f * 2 ** (step / 12)), t))
        if bass and i % 3 == 0:
            parts.append(at(concertina(r, d * 0.8, f * 0.5, 0.8) * 0.7, t))
        t += d
    return mix(*parts)


def squawk(r, d=0.24, f=620.0, bend=1.0):
    """A brass parrot: a reed forced through a small horn, up and over, with a rattle in the throat."""
    k = f * line(d, (0, 0.72), (d * 0.22, 1.25 * bend), (d * 0.55, 1.0), (d, 0.62)) * slow(r, d, 30, 0.96, 1.04)
    x = drive((tone(k, shape="saw") + 0.5 * tone(k * 1.51, shape="saw")) * (0.62 + 0.38 * tone(np.full(n_of(d), 74.0))), 2.6)
    x = sweep_filter(x, line(d, (0, 900), (d * 0.3, 2300), (d, 1050)), 2.2) + bp(x, 700, 1500, 1) * 0.5
    ring = strike(r, "plate", 1150 * r.uniform(0.96, 1.04), d, 0.7, 0.4) * 0.3
    return mix(x * line(d, (0, 0), (0.012, 1), (d * 0.6, 0.8), (d, 0)) * 0.8, ring)


def surf(r, d, peak=0.45, amp=1.0):
    """A sea made of static: a wave that rises, breaks and drags back."""
    x = sweep_filter(white(r, d), line(d, (0, 420), (d * peak, 2500), (d, 760)), 0.8)
    x = x * slow(r, d, 38, 0.45, 1.0) + lp(pink(r, d), 420) * 0.9
    return x * bell(d, peak, 1.5) * 1.3 * amp


def sounder(r, marks, unit=0.045, f=1450.0):
    """A telegraph sounder: the arm knocks down and knocks back up. `marks` is a list of 1 (short) and 3 (long)."""
    parts, t = [], 0.0
    for m in marks:
        parts.append(at(mix(strike(r, "steel", f * r.uniform(0.98, 1.02), 0.09, 0.9, 0.16), strike(r, "wood", 520, 0.06, 0.8, 1.4) * 0.8, smack(r, 0.012, 1400, 7000, 0.002) * 0.6), t))
        parts.append(at(mix(strike(r, "steel", f * 1.27, 0.06, 0.9, 0.1) * 0.6, strike(r, "wood", 700, 0.05, 0.8, 1.0) * 0.5), t + unit * m))
        t += unit * (m + 1.1)
    return mix(*parts)


def dial_tone(r, d, f=350.0, amp=None):
    """The hum of an open line: two notes that beat, through an earpiece."""
    k = np.full(n_of(d), float(f))
    x = tone(k) + tone(k * 1.257) + 0.2 * tone(k * 3)
    return bp(drive(x * 0.7, 1.3), 260, 2600) * line(d, *(amp or [(0, 0), (0.012, 1), (d - 0.02, 0.9), (d, 0)])) * 0.42


def plug(r, size=1.0):
    """A cord pushed home in a switchboard: brass sliding into brass, a click, and a spark's worth of line noise."""
    return mix(smack(r, 0.03, 900 / size, 5200, 0.006) * 0.7, at(strike(r, "steel", 980 / size * r.uniform(0.95, 1.05), 0.12, 0.85, 0.25), 0.03) * 0.7,
               at(thump(0.1, 210, 95, 0.025), 0.03) * 0.9, at(arc(r, 0.08, 0.3), 0.035) * 0.25)


def ringer(r, d, f=1050.0, rate=21.0, amp=None):
    """An old telephone's two bells with the hammer running between them."""
    out = np.zeros(n_of(d + 0.35))
    for i in range(int(d * rate)):
        s = strike(r, "bell", f * (1.0 if i % 2 else 1.19), 0.3, 0.7, 0.3) * r.uniform(0.8, 1.0)
        k = n_of(i / rate + 1e-4)
        out[k:k + len(s)] += s[:len(out) - k]
    n = len(out)
    return out * np.interp(np.arange(n) / SR, *zip(*(amp or [(0, 1), (d, 0.9), (d + 0.35, 0)]))) * 0.35


def wires(r, d, notes, amp=None):
    """Wind in a long run of wire: thin notes that come and go and never quite agree."""
    x = np.zeros(n_of(d))
    for f in notes:
        k = f * slow(r, d, 3, 0.994, 1.006)
        x += (tone(k) + 0.35 * tone(k * 2.003) + 0.16 * tone(k * 3.01)) * slow(r, d, 6, 0.25, 1.0)
        x += sweep_filter(pink(r, d), np.full(n_of(d), float(f)), 14.0) * 0.9
    return x / len(notes) ** 0.7 * (line(d, *amp) if amp else bell(d, 0.45, 1.2)) * 0.5


def far_lines(r, d, amp=None, n=5):
    """Every other line there is, a long way off: clicks, dial tones and small bells, one behind the other."""
    parts = []
    for i in range(n):
        t = d * 0.75 * i / n + r.uniform(0, 0.03)
        what = i % 3
        x = sounder(r, [1, 1, 3], 0.03, 1700) if what == 0 else dial_tone(r, 0.12, 350 * r.choice([1.0, 1.122, 1.335])) if what == 1 else ringer(r, 0.12, 1300, 26)
        parts.append(at(bp(x, 600, 2600) * 0.6, t))
    x = room(r, mix(*parts), "cave", 0.4)
    return cut(x, d, d * 0.25) * (np.interp(np.arange(min(len(x), n_of(d))) / SR, *zip(*amp)) if amp else 1.0)


def wings(r, d, beats=4):
    """Tin feathers: each beat a small rattle and a push of air."""
    return mix(*[at(mix(cloth(r, 0.08, 0.2) * 0.7, scatter(r, 0.05, 90, lambda q: strike(q, "plate", q.uniform(1900, 3300), 0.03, 0.8, 0.15), None, 0.4) * 0.35), d * i / beats) for i in range(beats)])


def rotary(r, d, n=8, f=900.0):
    """A dial let go: it ticks home at an even pace, and stops on a click."""
    return mix(*[at(mix(strike(r, "plate", f * r.uniform(0.97, 1.03), 0.04, 0.85, 0.12), smack(r, 0.01, 1200, 6000, 0.002) * 0.4) * 0.8, d * i / n) for i in range(n)], at(key(r, 0.7), d))
