"""What the five Small Heroes share: sounds that grow with the form, and the
instruments they are played on (a school piano, a brass band, a music box, a
small robot, a hound, a bear and a whale).

A plain name is the first form's sound, _2 the second's and _3 the third's
(Audio.skin_sound). A form with no sound of its own plays the one before it.
Ultimates come at level 6, so their plain name is the second form's."""
from build import sound
from kits._creatures import throat
from studio import *


def grows(prefix):
    """@each(slot, length, kind, takes, forms) for the skin whose files start
    with `prefix`. `takes` is one number, or one for each form listed. Every
    sound ends by `length` seconds, so a skin stays inside its 1.5 MB."""
    def each(slot, length, kind="cast", takes=1, forms=(1, 2, 3)):
        def add(fn):
            for i, form in enumerate(forms):
                name = prefix + slot + ("" if i == 0 else "_%d" % form)
                long = length if np.isscalar(length) else length[i]
                n = takes if np.isscalar(takes) else takes[i]
                make = lambda r, form=form, long=long: fit(fn(r, form), long)
                make.__module__ = fn.__module__  # build.py finds a kit by its file
                sound(name, kind, n)(make)
            return fn
        return add
    return each


def fit(x, d):
    """`x` faded out so that it is over at `d` seconds."""
    x = x[:n_of(d)].copy()
    n = int(len(x) * 0.3)
    x[-n:] *= (1 + np.cos(np.linspace(0, math.pi, n))) / 2
    return x


def tune(play, notes, gap):
    """play(f) for each note, `gap` seconds apart (a number or a list of times)."""
    times = [gap * i for i in range(len(notes))] if np.isscalar(gap) else gap
    return mix(*[at(play(f), t) for f, t in zip(notes, times)])


# The band

def piano(r, f, d=0.7, hard=0.6):
    """An upright piano that has stood in a school hall for thirty years: three
    strings a little out of tune with each other, and the knock of the key."""
    t = tt(d)
    x = np.zeros(n_of(d))
    for cents in (-7, 0.5, 6):
        for i in range(1, 11):
            if f * i > 9000:
                break
            p = f * i * 2 ** (cents / 1200) * math.sqrt(1 + 0.0005 * i * i)
            x += tone(np.full(n_of(d), p), ph=r.uniform(0, 1)) * np.exp(-t / (0.42 / i ** 0.6)) / i ** (1.7 - 0.8 * hard)
    knock = mix(strike(r, "wood", 240, 0.1, 0.5, 0.6) * 0.5, smack(r, 0.02, 700, 4200, 0.004) * 0.4)
    return ease_out(mix(x * 0.33 * np.minimum(1, t / 0.002), knock))


def horn(r, f, d=0.4, bright=2600, amp=None):
    """One brass player: the tone opens as the breath does, with a scoop up into the note."""
    env = line(d, *(amp or [(0, 0), (0.025, 1), (d * 0.7, 0.75), (d, 0)]))
    c = f * (1 - 0.05 * np.exp(-tt(d) / 0.018)) * (1 + 0.004 * tone(np.full(n_of(d), 5.4)) * np.clip(tt(d) * 3 - 0.6, 0, 1))
    x = sum(tone(c * k, shape="saw", ph=r.uniform(0, 1)) for k in (0.997, 1.0, 1.0035))
    x = sweep_filter(x, np.clip(f * 1.4 + bright * env ** 1.4, 60, 11000), 0.8, "lp")
    return (x * 0.33 + bp(white(r, d), 800, 3600) * line(d, (0, 0.5), (0.05, 0.12), (d, 0.05))) * env


def brass(r, notes, d=0.5, bright=2600):
    """The whole section on one chord, nobody quite together."""
    return mix(*[at(horn(r, f, d, bright * r.uniform(0.85, 1.15)), r.uniform(0, 0.012)) for f in notes]) * (1.3 / len(notes) ** 0.6)


def snare(r, size=1.0, d=0.16):
    rattle = bp(white(r, d), 1500, 7500) * decay(d, 0.045 * size, 0.0008) * 1.5
    return mix(rattle, thud(0.12, 260, 170, 0.035) * 0.7, smack(r, 0.02, 600, 5000, 0.004) * 0.6)


def roll(r, d, amp=None):
    """A snare roll."""
    return scatter(r, d, 30, lambda q: snare(q, 0.7, 0.1) * q.uniform(0.6, 1.0), amp or [(0, 0.3), (d, 1)], None)


def crash(r, d=0.9):
    """A pair of cymbals."""
    return mix(bp(white(r, d), 3000, 9500) * decay(d, d * 0.24, 0.002) * 0.9, strike(r, "plate", 620, d, 0.9, 0.5) * 0.35)


def bass_drum(r, size=1.0, d=0.45):
    return mix(thud(d, 150 / size, 58 / size, 0.11 * size) * 1.1, bp(pink(r, 0.1), 180, 900) * decay(0.1, 0.02, 0.001) * 1.4)


# Night by the fire

def pops(r, d, rate=16, amp=None):
    """Sap popping in the wood."""
    return scatter(r, d, rate, lambda q: mix(smack(q, 0.03, 700, 6500, 0.004) * q.uniform(0.3, 1.0), strike(q, "wood", q.uniform(400, 1100), 0.05, 0.9, 0.3) * 0.4), amp)


def crickets(r, d, f=4200, amp=None):
    """Three crickets, each on its own beat."""
    x = np.zeros(n_of(d))
    for k in (1.0, 1.07, 0.93):
        t = tt(d) + r.uniform(0, 0.5)
        chirp = np.clip(np.sin(2 * np.pi * 27 * t), 0, 1) ** 1.5 * (np.sin(2 * np.pi * 2.6 * k * t) > 0.1)
        x += tone(np.full(n_of(d), f * k)) * lp(chirp, 120) * 0.35
    return x * line(d, *(amp or [(0, 0.6), (d * 0.7, 1), (d, 0)]))


def breath(r, d=0.6, size=1.0, amp=None):
    """Something very large breathing out."""
    air = sweep_filter(pink(r, d), glide(d, 620 / size, 260 / size), 1.4) * 2.2 + sweep_filter(pink(r, d), glide(d, 1500 / size, 900 / size), 1.8) * 0.9
    return air * line(d, *(amp or [(0, 0), (d * 0.25, 1), (d, 0)]))


def bear(r, d=0.6, lift=1.0, rough=0.8, amp=None):
    """A bear's voice: more chest than teeth."""
    f = line(d, (0, 62), (d * 0.3, 88), (d * 0.65, 78), (d, 52)) * lift * r.uniform(0.96, 1.05)
    return throat(r, d, f, [(320, 560, 1.0), (820, 1050, 0.7), (1900, 2100, 0.25)], rough, 0.8, amp or [(0, 0), (0.05, 1), (d * 0.6, 0.8), (d, 0)])


# Sky

def paper(r, d=0.35, rate=26, amp=None):
    """Kite paper shaking on its frame, `rate` flaps a second (a number or a curve)."""
    f = np.full(n_of(d), float(rate)) if np.isscalar(rate) else rate
    flap = np.clip(np.sin(2 * math.pi * np.cumsum(f * slow(r, d, 9, 0.8, 1.2)) / SR), 0, 1) ** 3
    x = bp(white(r, d), 700, 5200) * (0.08 + flap) * 1.6 + bp(pink(r, d), 200, 800) * flap * 1.4
    return x * line(d, *(amp or [(0, 0.3), (0.03, 1), (d, 0)]))


def bird(r, f=3400, d=0.1, up=1.35):
    """One chirp."""
    c = line(d, (0, f), (d * 0.4, f * up), (d, f * 0.92))
    return (tone(c) + 0.25 * tone(c * 2)) * bell(d, 0.35, 1.4) * 0.5


def birds(r, d, rate=16, f=3300, amp=None):
    """A small flock talking all at once."""
    return scatter(r, d, rate, lambda q: bird(q, f * q.uniform(0.75, 1.3), q.uniform(0.05, 0.11), q.uniform(0.8, 1.5)), amp)


def wings(r, d, rate=30, amp=None):
    """Silk wings."""
    return scatter(r, d, rate, lambda q: bp(pink(q, 0.07), 300, 2600) * bell(0.07, 0.4, 1.6) * 2.4, amp)


def whale(r, d=1.2, f=190, bend=1.7, amp=None):
    """A whale far up: one long note that slides, a second voice under it, and
    the same note again as the sky gives it back."""
    c = line(d, (0, f), (d * 0.35, f * bend), (d * 0.7, f * bend * 0.86), (d, f * 0.8)) * slow(r, d, 3, 0.985, 1.015)
    x = (tone(c) + 0.55 * tone(c * 2.0) + 0.35 * tone(c * 3.01) + 0.18 * tone(c * 4.02) + 0.3 * tone(c * 0.5)) * line(d, *(amp or [(0, 0), (d * 0.2, 1), (d * 0.7, 0.8), (d, 0)]))
    x = drive(x * 0.5, 1.4) * 0.6
    return mix(x, at(lp(x, 900), 0.17) * 0.45, at(lp(x, 700), 0.36) * 0.25)


# The good dog

def beep(r, a, b, d=0.11, buzz=0.3):
    """A small speaker, pleased about something: a note that slides a to b."""
    c = line(d, (0, a), (d * 0.6, b), (d, b))
    x = tone(c) + buzz * np.sign(tone(c)) * 0.5 + 0.2 * tone(c * 3)
    return bp(x, 350, 6000) * line(d, (0, 0), (0.006, 1), (d * 0.75, 0.9), (d, 0)) * 0.6


def bark(r, f=250, d=0.2, size=1.0, steel=0.0):
    """One bark; `steel` puts it in a metal chest."""
    c = line(d, (0, f * 0.8), (d * 0.22, f * 1.45), (d, f * 0.7)) * r.uniform(0.95, 1.06)
    x = throat(r, d, c, [(650 / size, 1150 / size, 1.0), (1500 / size, 2000 / size, 0.7), (3000 / size, 2600 / size, 0.3)], 0.55, 0.6, [(0, 0), (0.012, 1), (d * 0.45, 0.7), (d, 0)])
    return mix(x * 1.4, smack(r, 0.02, 500, 4000, 0.005) * 0.3, strike(r, "iron", 420 / size, d + 0.15, 0.6, 0.25) * steel)


def howl(r, d=1.1, f=330, amp=None, echo=0.5):
    """A howl that climbs, holds and falls, with the hills answering."""
    c = line(d, (0, f * 0.72), (d * 0.22, f * 1.12), (d * 0.7, f), (d, f * 0.7)) * (1 + 0.012 * tone(np.full(n_of(d), 5.2)))
    x = (tone(c) + 0.6 * tone(c * 2) + 0.32 * tone(c * 3) + 0.12 * tone(c * 4) + bp(pink(r, d), 500, 2200) * 0.25) * line(d, *(amp or [(0, 0), (d * 0.18, 1), (d * 0.7, 0.8), (d, 0)])) * 0.4
    return mix(x, at(lp(x, 1500), 0.21) * echo, at(lp(x, 1100), 0.43) * echo * 0.6)


# The wish

def box(r, f, d=0.8):
    """One tooth of a music box comb."""
    t = tt(d)
    x = sum(tone(f * m, d) * g * np.exp(-t / tau) for m, g, tau in ((1, 1.0, 0.28), (2.0, 0.22, 0.12), (6.27, 0.28, 0.035), (11.2, 0.10, 0.015)))
    return ease_out(mix(x * np.minimum(1, t / 0.0015) * 0.4, smack(r, 0.012, 2500, 8000, 0.002) * 0.3))


def silver(r, f, d=1.0, soft=0.35):
    """A silver hand bell."""
    t = tt(d)
    x = sum(tone(f * m * k, d) * g * np.exp(-t / (d * tau)) for m, g, tau in ((0.5, 0.25, 0.32), (1, 1.0, 0.30), (1.19, 0.35, 0.22), (2.0, 0.5, 0.18), (3.01, 0.3, 0.1), (5.4, 0.16, 0.05)) for k in (1.0, 1.003))
    return ease_out(mix(x * np.minimum(1, t / (0.001 + 0.005 * soft)) * 0.26, strike(r, "glass", f * 2.5, 0.1, 1 - soft, 0.12) * 0.25))


def hoof(r, size=1.0, ring=0.35):
    """One hoof on hard ground, with a little starlight in the shoe."""
    return mix(thud(0.14, 230 / size, 95 / size, 0.03) * 0.8, strike(r, "wood", 520 / size * r.uniform(0.92, 1.08), 0.12, 0.9, 0.7) * 0.8, strike(r, "glass", 1900 * r.uniform(0.95, 1.05), 0.25, 0.7, 0.2) * ring * 0.5)


def gallop(r, d, bound=0.36, amp=None, size=1.0):
    """Three beats and a breath."""
    out = [np.zeros(n_of(d))]
    t = 0.0
    while t < d - 0.12:
        for step, g in ((0.0, 0.8), (0.09, 0.7), (0.18, 1.0)):
            loud = np.interp(t + step, *zip(*amp)) if amp else 1.0
            out.append(at(hoof(r, size) * g * loud * r.uniform(0.85, 1.05), t + step))
        t += bound
    return mix(*out)


def neigh(r, d=0.7, f=620):
    """A horse a long way off: a high note shaking itself apart on the way down."""
    c = line(d, (0, f * 0.9), (d * 0.18, f * 1.5), (d, f * 0.62)) * (1 + line(d, (0, 0.01), (d, 0.09)) * tone(np.full(n_of(d), 13.0)))
    return throat(r, d, c, [(1300, 1100, 1.0), (2500, 2100, 0.6), (700, 600, 0.5)], 0.35, 0.5, [(0, 0), (0.05, 1), (d * 0.6, 0.7), (d, 0)])
