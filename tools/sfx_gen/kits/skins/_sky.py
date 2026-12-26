"""What the sky skins share: singing bowls, flutes, soft bells, a rubbed-glass note, snow and paper."""
from kits.skins._sea import harp, gliss, voice, wash
from studio import *
import studio


def room(r, x, kind="deck", wet=None, longest=1.35):
    """studio.room(), with its echo let go in time: a skin's sounds are small files."""
    x = studio.room(r, x, kind, wet)
    return cut(x, longest, 0.35) if len(x) > n_of(longest) else x


def bowl(r, f, d=1.4, hard=0.35, beat=2.2):
    """A bronze bowl struck with felt: a deep note that beats slowly against itself."""
    t = tt(d)
    x = 0
    for k, a, ring in ((1.0, 1.0, 0.42), (2.71, 0.42 + 0.3 * hard, 0.24), (5.15, 0.14 + 0.3 * hard, 0.12)):
        x = x + a * (np.sin(2 * np.pi * f * k * t) + 0.8 * np.sin(2 * np.pi * (f * k + beat * k ** 0.5) * t + r.uniform(0, 6))) * np.exp(-t / (d * ring))
    x = x * np.minimum(1, t / 0.004) * 0.4
    return ease_out(mix(x, strike(r, "wood", f * 1.5, 0.05, 0.4, 0.6) * 0.18 * (0.5 + hard)), 0.35)


def flute(r, f, d=0.5, breath=0.35, amp=None):
    """One blown note. `f` may be a line to slide along."""
    f = np.asarray(f, float) * np.ones(n_of(d))
    t = tt(d)
    f = f * (1 + 0.006 * np.sin(2 * np.pi * 5.3 * t) * np.minimum(1, t / 0.25))
    a = line(d, *(amp or [(0, 0), (0.035, 1), (d * 0.6, 0.8), (d, 0)]))
    x = tone(f) + 0.32 * tone(f * 2, ph=0.4) + 0.10 * tone(f * 3)
    air = bp(pink(r, d), float(np.mean(f)) * 0.9, min(float(np.mean(f)) * 3.2, 9000)) * breath
    chiff = bp(white(r, d), 1500, 6000) * np.exp(-t / 0.018) * 0.25 * breath
    return (x * 0.45 + air) * a + chiff


def tinkle(r, f, d=0.9, soft=0.4):
    """A soft little bell."""
    return ease_out(mix(strike(r, "bell", f, d, soft, 0.3) * 0.6, tone(np.full(n_of(d), float(f))) * decay(d, d * 0.22, 0.002) * 0.4), 0.3)


def glassy(r, f, d=1.0, peak=0.25):
    """A wet finger round the rim of a glass."""
    t = tt(d)
    return (tone(np.full(n_of(d), float(f))) + 0.45 * tone(np.full(n_of(d), f * 1.0035)) + 0.12 * tone(np.full(n_of(d), f * 2.0))) * (1 + 0.12 * np.sin(2 * np.pi * 6 * t)) * bell(d, peak, 1.2) * 0.4


def snow(r, size=1.0):
    """A boot going into dry snow: a squeak made of many small breaks."""
    d = 0.17 * size ** 0.5
    n = n_of(d)
    grit = np.clip(r.random(n) - 0.93, 0, 1) * 14 * np.sign(r.standard_normal(n))
    creak = sweep_filter(grit + white(r, d) * 0.25, line(d, (0, 900 / size), (d, 2100 / size)), 2.2)
    return mix(creak * bell(d, 0.35, 1.0) * 1.3, thump(0.12, 150 / size, 70, 0.03) * 0.5)


def drift(r, d, amp=None):
    """Loose snow blown along the ground."""
    return bp(white(r, d), 2200, 8000) * slow(r, d, 9, 0.2, 1.0) * line(d, *(amp or [(0, 0), (d * 0.3, 1), (d, 0)])) * 0.5


def page(r, d=0.26, heavy=1.0):
    """A big stiff page turned over: it lifts, bends and slaps flat."""
    n = n_of(d)
    lift = bp(white(r, d), 900 / heavy, 6500) * slow(r, d, 55, 0.0, 1.0) * line(d, (0, 0.1), (d * 0.45, 1), (d * 0.8, 0.35), (d, 0))
    snap = np.clip(r.random(n) - 0.985, 0, 1) * 60 * np.sign(r.standard_normal(n)) * bell(d, 0.45, 1.0)
    return mix(lift * 0.9, bp(snap, 800, 7000) * 0.7, at(smack(r, 0.04, 350 / heavy, 3800, 0.008) * 0.5, d * 0.85))


def click(r, f=2300.0):
    """A brass catch."""
    return mix(strike(r, "steel", f, 0.07, 0.9, 0.12), strike(r, "steel", f * 0.62, 0.09, 0.8, 0.14) * 0.6, smack(r, 0.012, 1500, 9000, 0.002) * 0.6)


def silk(r, d=0.4, peak=0.45):
    return whoosh(r, d, 900, 3600, peak, 1.3, 0.15) * 0.6
