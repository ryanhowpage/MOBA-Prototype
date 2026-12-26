"""Sand, wind, bronze horns, bells and plucked strings for the desert skins
(Desert Queen, Sand King, Desert Fox, Silk Road, Elephant Caravan). Helpers
only: it makes no files of its own."""
from studio import *

__all__ = ["pour", "gust", "horn", "jingle", "gong", "pluck", "tock", "paws", "coins", "trumpet", "step", "thud", "burst", "short"]


def thud(d=0.3, f0=130, f1=42, tau=0.1):
    return thump(d, f0, f1, tau)


def burst(r, d=1.0, f0=110, f1=32, tau=0.25):
    return boom(r, d, f0, f1, tau)


def short(x, d):
    """Ends `x` at `d` seconds, its last third fading: a room's tail is not worth
    the bytes."""
    return cut(x, d, d * 0.33)


def pour(r, d, amp=None, f=3000, coarse=1.0):
    """Sand running: many small dry grains over a soft body."""
    amp = amp or [(0, 0), (d * 0.2, 1), (d, 0)]
    k = n_of(d)
    hiss = sweep_filter(white(r, d), f * slow(r, d, 6, 0.7, 1.3), 0.8) * slow(r, d, 22, 0.4, 1.0) * line(d, *amp)
    grains = scatter(r, d, 330, lambda q: bp(white(q, 0.005), 1800, 8000) * decay(0.005, 0.0012, 0.0001) * 2.2, amp, 0.6)[:k]
    body = bp(pink(r, d), 260, 1000) * line(d, *amp)
    return hiss * 0.7 + grains * 0.6 * coarse + body * 1.0


def gust(r, d, lo=240, hi=900, peak=0.4, hollow=2.2):
    """Desert wind round a corner: broad, with a hollow note in it."""
    k = max(2, n_of(d * peak))
    f = np.concatenate([np.geomspace(lo, hi, k), np.geomspace(hi, lo, max(1, n_of(d) - k))])[:n_of(d)] * slow(r, d, 3, 0.86, 1.16)
    return (sweep_filter(pink(r, d), f, hollow) * 1.5 + sweep_filter(pink(r, d), f * 2.02, hollow * 1.6) * 0.6) * bell(d, peak, 1.2) * 2.0


def horn(r, f, d, amp=None, bright=1.0, scoop=0.94):
    """A long bronze horn: the note is lipped up into, brightens as it is blown
    harder, and carries the player's breath."""
    a = line(d, *(amp or [(0, 0), (0.05, 0.9), (d * 0.55, 1), (d, 0)]))
    t = tt(d)
    pitch = f * (scoop + (1 - scoop) * np.minimum(1, t / 0.07)) * (1 + 0.004 * np.sin(2 * math.pi * 5.2 * t) * np.minimum(1, t / 0.4))
    x = np.zeros(n_of(d))
    for k in range(1, 13):
        if f * k > 9000:
            break
        x += tone(pitch * k * (1 + 0.0004 * k), ph=r.uniform(0, 6)) * np.clip(a, 0, 1) ** (1 + 0.28 * k / bright) * k ** -0.75
    lip = bp(white(r, d), f * 1.5, min(f * 9, 9000)) * a * 0.10
    return (x * 0.34 + lip) * a


def jingle(r, d, rate=16, f=2100, amp=None, ring=0.10):
    """Small round bells on a strap."""
    return scatter(r, d, rate, lambda q: strike(q, "bell", f * float(q.choice([1, 1.125, 1.26, 1.5])) * q.uniform(0.985, 1.015), 0.28, 0.75, ring, 0.004), amp, 0.5) * 0.5


def gong(r, f=98, d=2.2, ring=0.9, hard=0.5):
    """A big cast bell, struck with wood."""
    return mix(strike(r, "bell", f, d, hard, ring, 0.006), strike(r, "bell", f * 2.004, d * 0.6, hard, ring * 0.45, 0.006) * 0.35, thump(0.16, 160, f * 0.7, 0.04) * 0.5)


def pluck(r, f, d=0.9, hard=0.6, tau=0.32):
    """An oud's gut string: a short wooden knock and a warm note."""
    x = sum(tone(np.full(n_of(d), f * k * (1 + 0.00025 * k * k)), ph=r.uniform(0, 6)) * decay(d, tau / (1 + 0.45 * k), 0.0015) * abs(math.sin(k * 0.62)) / k ** (1.5 - 0.6 * hard) for k in range(1, 11) if f * k < 9000)
    return ease_out(mix(x * 0.8, strike(r, "wood", 260, 0.09, 0.6, 1.2) * 0.22, bp(white(r, 0.012), 1500, 6500) * decay(0.012, 0.002) * 0.6), 0.2)


def tock(r, f=430, a=1.0, low=False):
    """A stone clock's tick: two small blocks meeting."""
    f = f * (0.74 if low else 1.0)
    return mix(strike(r, "stone", f, 0.12, 0.85, 1.6), strike(r, "wood", f * 1.9, 0.07, 0.8, 0.7) * 0.4, thump(0.06, 260, 130, 0.014) * 0.6, bp(white(r, 0.01), 2000, 8000) * decay(0.01, 0.0016) * 0.7) * a


def paws(r, count, every, soft=0.0):
    """A fox running on sand: pairs of light quick touches."""
    one = lambda: mix(thump(0.05, 260, 140, 0.012) * 0.7, bp(white(r, 0.05), 900, 5200) * decay(0.05, 0.010, 0.002) * (1.1 - soft))
    return mix(*[at(one(), every * i + (0.026 if i % 2 else 0) + r.uniform(0, 0.006)) * r.uniform(0.75, 1.0) for i in range(count)])


def coins(r, d, rate=18, amp=None, f=3100):
    """Gold coins spinning down on a hard floor."""
    return scatter(r, d, rate, lambda q: strike(q, "steel", f * q.uniform(0.8, 1.3), 0.22, 0.95, 0.20), amp, 0.5) * 0.45


def trumpet(r, d, pts, rough=0.6, amp=None):
    """An elephant: a brassy cry along the pitch curve `pts`, torn at the edges."""
    f = line(d, *pts) * slow(r, d, 14, 0.985, 1.015)
    a = line(d, *(amp or [(0, 0), (0.05, 1), (d * 0.8, 0.8), (d, 0)]))
    tear = 1 + rough * 0.9 * tone(f * 0.25) * slow(r, d, 9, 0.2, 1.0)
    x = drive(sum(tone(f * k, ph=r.uniform(0, 6)) * w for k, w in ((1, 0.5), (2, 0.7), (3, 0.6), (4, 0.4), (5, 0.28), (6, 0.18), (8, 0.1))) * tear, 1.8)
    air = sweep_filter(white(r, d), f * 3.2, 1.2) * 0.35
    return (bp(x, 260, 5200) + air) * a


def step(r, size=1.0):
    """A very heavy, soft foot."""
    return mix(thump(0.4, 105 / size ** 0.3, 36, 0.10 * size) * 1.2, bp(pink(r, 0.25), 140, 1100) * decay(0.25, 0.05, 0.004) * 1.4)
