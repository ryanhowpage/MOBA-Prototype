"""Voices for the Flagship skins Old Faithful, Tides Of Time, Davy's Locker,
Deep King and Solar Clipper: a cello, coins, a diving bell, a hull, drums under
water, a harbor of bells. Helpers only: it makes no files of its own."""
from build import sound
from kits.skins._sea import *
from kits.skins._sea import __all__ as _sea
from studio import *

__all__ = list(_sea) + ["forms", "cello", "coin", "coins", "diving_bell", "hull", "drum", "drums", "harbor", "drip", "stream", "gush", "wet_stone", "big_jaw"]


def forms(skin, slot, kind="cast", takes=1, own=(1, 2, 3), d=1.0):
    """Registers fn(r, form) as `slot` for each form in `own`: a form that has
    none plays the one before it. Cut to `d` seconds (one number, or one a
    form), so that the whole skin stays small."""
    def add(fn):
        for f in own:
            most = d[f - 1] if isinstance(d, tuple) else d
            def make(r, f=f, most=most):
                return cut(fn(r, f), most, min(most * 0.3, 0.3))
            make.__module__ = fn.__module__
            sound("skins/%s_%s%s" % (skin, slot, "" if f == 1 else "_%d" % f), kind, takes if f == 1 else 1)(make)
        return fn
    return add


def cello(r, notes, d, amp=None, bright=1.0):
    """A bowed string: `notes` are (seconds, Hz), sliding from one to the next."""
    f = np.full(n_of(d), float(notes[0][1]))
    for t, hz in notes[1:]:
        x = np.clip((tt(d) - t) / 0.09, 0, 1)
        f = f * (hz / f[-1]) ** (x * x * (3 - 2 * x))
    f = f * (1 + 0.006 * np.sin(2 * np.pi * 5.4 * tt(d)) * np.clip(tt(d) * 3 - 0.4, 0, 1)) * slow(r, d, 14, 0.998, 1.002)
    saw = np.zeros(n_of(d))
    for i in range(1, 16):
        saw += tone(f * i, ph=0.17 * i * i) / i ** 1.15 * bright ** (i - 1)
    # The body's own notes, and the bow's hair on the string.
    x = saw * 0.35 + bp(saw, 200, 330) * 0.7 + bp(saw, 420, 620) * 0.6 + bp(saw, 1000, 2200) * 0.35
    hair = bp(white(r, d), 1200, 4200) * 0.06
    return (x + hair) * (line(d, *amp) if amp else bell(d, 0.3, 1.0))


def coin(r, f=2400.0, d=0.22):
    """One old coin against another: two close high rings and a tick."""
    f = f * r.uniform(0.82, 1.22)
    ring = mix(tone(f, d) * decay(d, 0.055, 0.001), tone(f * 1.53, d) * decay(d, 0.04, 0.001) * 0.7, tone(f * 2.37, d) * decay(d, 0.022, 0.001) * 0.5)
    return ease_out(mix(ring, smack(r, 0.012, 2500, 8000, 0.002) * 0.5), 0.3)


def coins(r, d, rate=30, amp=None, f=2400.0):
    """A heap of coins sliding or falling."""
    return scatter(r, d, rate, lambda q: coin(q, f), amp, 0.6) * 0.7


def diving_bell(r, f=196.0, d=1.0):
    """A bronze bell struck under water: the top is gone and the note wavers."""
    x = strike(r, "bell", f, d, 0.5, 0.45, 0.002)
    return under(x, 1500) * (1 + 0.18 * np.sin(2 * np.pi * 4.2 * np.arange(len(x)) / SR))


def hull(r, d, f=64, amp=None):
    """A wooden hull giving way: a groan with timbers snapping in it."""
    g = groan(r, d, glide(d, f, f * 1.5) * slow(r, d, 5, 0.9, 1.1), 0.6, amp or [(0, 0.4), (d * 0.6, 1), (d, 0)], (190, 520, 1050))
    snaps = scatter(r, d, [(0, 4), (d * 0.6, 22), (d, 3)], lambda q: mix(strike(q, "wood", q.uniform(180, 520), 0.12, 0.9, 0.7), smack(q, 0.03, 600, 5000, 0.004)), None, 0.7)
    return mix(g, snaps[:n_of(d)] * 0.6)


def drum(r, f=88.0, d=0.5, hard=0.6):
    """A skin drum heard through water."""
    skin = mix(thud(d, f * 1.9, f, 0.13) * 1.1, strike(r, "wood", f * 4.2, 0.2, hard, 1.6) * 1.1)
    return mix(under(skin, 1300), smack(r, 0.04, 300, 2200, 0.008) * hard * 0.7)


def drums(r, beats, f=88.0):
    """`beats` are (seconds, loudness, pitch against f)."""
    return mix(*[at(drum(r, f * p, 0.45, 0.4 + 0.4 * a) * a, t) for t, a, p in beats])


def harbor(r, d, count=5, f=392.0, spread=0.35, start=0.0):
    """Ships' bells all over a harbor, near ones and far ones."""
    notes = [1.0, 1.25, 1.5, 0.75, 2.0, 1.125, 1.667, 0.5, 2.5]
    out = [np.zeros(n_of(d))]
    for i in range(count):
        near = 1.0 if i == 0 else r.uniform(0.35, 0.75)
        b = strike(r, "bell", f * notes[i % 9], min(d, 1.3), 0.5, 0.35 + 0.2 * near, 0.004)
        out.append(at(b if near > 0.6 else lp(b, 2400), start + spread * i * r.uniform(0.7, 1.2)) * near * 0.6)
    return mix(*out)


def drip(r, f=900.0):
    """A drop into a stone bowl."""
    return mix(bloop(r, f * r.uniform(0.9, 1.1), 0.09, 1.3), strike(r, "stone", f * 1.7, 0.08, 0.4) * 0.15)


def stream(r, d, amp=None, f=900.0):
    """A clear stream over stones."""
    x = bubbles(r, d, 60, f, [(0, 1), (d, 1)])[:n_of(d)] * 0.8 + bp(pink(r, d), 900, 5200) * slow(r, d, 22, 0.35, 1.0) * 0.9
    return x * (line(d, *amp) if amp else bell(d, 0.4, 0.9))


def gush(r, d, size=1.0):
    """The fountain let go: a column of water, no steam in it."""
    fc = glide(d, 420 / size ** 0.4, 2600, 0.45)
    col = sweep_filter(white(r, d), fc, 0.6) * slow(r, d, 26, 0.55, 1.0) * 2.0 + lp(pink(r, d), 320 / size ** 0.3) * 1.6
    fall = at(stream(r, d * 0.7, [(0, 0), (d * 0.25, 1), (d * 0.7, 0)], 1100), d * 0.3)
    return mix(col * line(d, (0, 0), (0.03, 1), (d * 0.45, 0.75), (d, 0)), thump(0.35, 150 / size, 48, 0.1) * 0.8, fall * 0.8)


def wet_stone(r, f=300.0, size=1.0):
    """A block of the fountain set down hard, water jumping off it."""
    return mix(strike(r, "stone", f / size, 0.25, 0.9, 1.6) * 1.2, thud(0.25, 170 / size, 60, 0.06) * 0.7, smack(r, 0.05, 500, 5000, 0.008) * 0.5, splash(r, 0.3, 0.5) * 0.4)


def big_jaw(r, size=1.0, d=0.45):
    """A jaw of old bone shutting: rows of teeth meeting, and what is behind them."""
    teeth = mix(*[at(strike(r, "stone", r.uniform(420, 980) / size, 0.12, 0.95, 1.4), 0.006 * i) * (0.9 - 0.07 * i) for i in range(7)])
    clap = mix(smack(r, 0.06, 260 / size, 4200, 0.012) * 1.1, strike(r, "wood", 170 / size, 0.3, 0.9, 1.6) * 0.9, thud(d, 150 / size, 44, 0.10) * 1.1)
    return mix(teeth * 0.8, clap)
