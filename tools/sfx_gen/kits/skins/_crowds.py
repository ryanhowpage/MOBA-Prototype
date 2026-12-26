"""What the five Oaths And Crowds skins share (Unbroken Line, Oathkeeper,
Murder Of Crows, Wild Hunt, Double Trouble): a marching line and its shields,
a sword and its sheath, a page, a choir, crows by the dozen, a hunt, and a
night at the card table. Helpers only: it makes no files of its own."""
from functools import wraps

from build import sound
from kits.skins._court import horn
from kits.skins._night import croak, flock
from studio import *

## Formants (Hz) of the vowels the voices sing or shout.
VOWEL = {"ah": (740, 1180, 2600), "oh": (520, 880, 2450), "oo": (330, 760, 2300)}


def voiced(skin, slot, kind="cast", forms=(1,), takes=1, d=1.0):
    """Registers fn(r, form) as `slot` of `skin`: one file for each form in
    `forms`, each over within `d` seconds (form 3's may run a little longer)."""
    def add(fn):
        for k in forms:
            def one(r, k=k):
                long = d * (1.0 + 0.10 * (k - 1))
                return cut(fn(r, k), long, 0.35 * long)
            sound("skins/%s_%s%s" % (skin, slot, "" if k == 1 else "_%d" % k), kind, takes if k == 1 else 1)(wraps(fn)(one))
        return fn
    return add


# ------------------------------------------------------------------ the line

def boot(r, heavy=1.0):
    """One iron-shod boot on stone."""
    return mix(thud(0.14, 150, 62, 0.035) * heavy, strike(r, "stone", 330 * r.uniform(0.85, 1.2), 0.08, 0.8, 0.8) * 0.5, strike(r, "iron", 900 * r.uniform(0.9, 1.1), 0.06, 0.8, 0.08) * 0.3)


def march(r, steps, gap=0.2, men=5):
    """`men` stepping together, never quite exactly."""
    out = []
    for i in range(steps):
        for _ in range(men):
            out.append(at(boot(r, r.uniform(0.7, 1.0)) * (1.1 / men ** 0.6), gap * i + abs(r.normal(0, 0.009))))
    return mix(*out)


def shield_lock(r, n=3, gap=0.045, f=230):
    """Big shields slid edge to edge: scrape, knock, scrape, knock."""
    out = []
    for i in range(n):
        g = f * r.uniform(0.92, 1.08) * (1 + 0.04 * i)
        out.append(at(mix(strike(r, "plate", g, 0.28, 0.75, 0.5), strike(r, "wood", g * 0.8, 0.12, 0.8, 1.0) * 0.8, thud(0.16, 165, 62, 0.04) * 0.8, smack(r, 0.03, 900, 6000, 0.006) * 0.5), gap * i))
    return mix(*out)


def _throat(r, d, f, vowel, breath=0.25, amp=None):
    """One voice on one vowel. `f` in Hz, a number or a curve."""
    f = f if not np.isscalar(f) else np.full(n_of(d), float(f))
    env = line(d, *(amp or [(0, 0), (0.03, 1), (d * 0.7, 0.8), (d, 0)]))
    src = tone(f * slow(r, d, 9, 0.988, 1.012), shape="saw", ph=r.uniform(0, 6)) + white(r, d) * breath
    size = r.uniform(0.94, 1.07)
    return sum(sweep_filter(src, np.full(n_of(d), c * size), q) * a for c, q, a in zip(VOWEL[vowel], (6, 8, 9), (1.0, 0.65, 0.35))) * env


def order(r, men=4, d=0.34, f=150):
    """One shouted word from a whole rank: the breath before it, then the
    vowel, bent down and stopped short."""
    out = [bp(white(r, 0.05), 700, 3800) * bell(0.05, 0.7) * 0.8]
    for _ in range(men):
        g = f * r.uniform(0.82, 1.25)
        out.append(at(_throat(r, d, line(d, (0, g * 1.05), (0.06, g * 1.25), (d, g * 0.8)), "oh", 0.35, [(0, 0), (0.02, 1), (d * 0.6, 0.8), (d, 0)]) * (1.3 / men ** 0.5), 0.03 + abs(r.normal(0, 0.008))))
    return drive(mix(*out), 1.6)


# ------------------------------------------------------------------ the oath

def sheath(r, d=0.34, f=1150):
    """A long blade drawn: steel along the throat of the sheath, then free."""
    slide = sweep_filter(white(r, d), glide(d, f * 1.6, f * 4.2), 3.5) * line(d, (0, 0.2), (d * 0.9, 1), (d, 0)) * 1.3
    sing = strike(r, "steel", f, 0.6, 0.6, 0.45) * 0.5 + strike(r, "steel", f * 1.5, 0.6, 0.6, 0.35) * 0.3
    return mix(slide, at(sing, d * 0.82))


def page(r, d=0.24):
    """One stiff page turned: a lift, the sweep of it, a soft slap down."""
    sweep = bp(white(r, d), 900, 7000) * slow(r, d, 70, 0.1, 1.0) * bell(d, 0.45, 1.4) * 1.5
    return mix(sweep, at(mix(bp(white(r, 0.04), 500, 5000) * decay(0.04, 0.008) * 1.2, thud(0.08, 240, 120, 0.018) * 0.4), d * 0.8))


def choir(r, d, notes, vowel="ah", amp=None, each=2):
    """A small choir holding `notes`."""
    amp = amp or [(0, 0), (d * 0.25, 1), (d * 0.6, 0.8), (d, 0)]
    voices = [_throat(r, d, f * r.uniform(0.996, 1.004) * (1 + 0.006 * np.sin(2 * np.pi * r.uniform(4.6, 5.6) * tt(d) + r.uniform(0, 6))), vowel, 0.10, amp) for f in notes for _ in range(each)]
    return sum(voices) / len(voices) ** 0.6


def sword_hit(r, f=560):
    """That blade going home."""
    return mix(strike(r, "steel", f, 0.5, 0.9, 0.32), strike(r, "steel", f * 1.51, 0.4, 0.9, 0.2) * 0.5, thud(0.24, 170, 56, 0.06) * 1.1, smack(r, 0.05, 500, 7500, 0.009) * 0.9)


# ------------------------------------------------------------------ the crows

def caw(r, f=330, d=0.22):
    """One crow, higher and harder than a raven."""
    return croak(r, d, f, 1.35)


def caws(r, n, d, amp=None):
    """`n` crows calling over each other within `d` seconds."""
    out = []
    for i in range(n):
        t = (d - 0.2) * r.uniform(0, 1) ** 0.8
        out.append(at(caw(r, r.uniform(250, 430), r.uniform(0.13, 0.24)) * r.uniform(0.35, 1.0), t))
    x = mix(*out)
    return x * line(len(x) / SR, *(amp or [(0, 1), (d * 0.6, 0.9), (len(x) / SR, 0.2)])) * (1.6 / n ** 0.5)


def wings(r, d, many=1.0, amp=None):
    """A flock getting up."""
    return flock(r, d, 16 + 26 * many, amp or [(0, 1), (d * 0.5, 0.8), (d, 0)], 0.5, 0.05) * 1.1


# ------------------------------------------------------------------ the hunt

def hunt_horn(r, notes, d, bright=1900):
    """A hunting horn: (seconds, Hz) notes slurred one to the next."""
    f = np.full(n_of(d), float(notes[0][1]))
    for t, hz in notes[1:]:
        x = np.clip((tt(d) - t) / 0.05, 0, 1)
        f = f * (hz / f[-1]) ** (x * x * (3 - 2 * x))
    return horn(r, d, f, bright, [(0, 0), (0.04, 0.9), (d * 0.6, 1), (d, 0)], 0.2)


def howl(r, d=0.9, f=430, amp=None):
    """A wolf far off: up fast, held, and down at the end."""
    g = line(d, (0, f * 0.62), (d * 0.22, f), (d * 0.65, f * 1.03), (d, f * 0.72)) * slow(r, d, 6, 0.99, 1.01)
    env = line(d, *(amp or [(0, 0), (d * 0.2, 0.9), (d * 0.6, 1), (d, 0)]))
    x = tone(g) + 0.45 * tone(g * 2.0, ph=0.4) + 0.16 * tone(g * 3.0) + bp(white(r, d), 350, 1400) * 0.22
    return x * env * 0.6


def paws(r, d, pack=2, gap=0.30):
    """`pack` wolves running over leaves."""
    out = [np.zeros(n_of(d))]
    for w in range(pack):
        t = gap * w / pack + r.uniform(0, 0.02)
        while t < d - 0.08:
            for step in (0.0, 0.05, 0.13, 0.18):
                pad = mix(thud(0.09, 170, 82, 0.022) * 0.8, rustle(r, 0.07) * 0.9)
                out.append(at(pad * r.uniform(0.5, 1.0) / pack ** 0.4, t + step))
            t += gap
    return mix(*out)


def rustle(r, d=0.3, amp=None):
    """Dry leaves pushed aside."""
    crisp = scatter(r, d, 130, lambda q: bp(white(q, 0.018), q.uniform(1200, 2400), 7500) * decay(0.018, 0.004, 0.0005) * 1.6, amp or [(0, 0.6), (d * 0.3, 1), (d, 0)], 0.5)
    return mix(crisp * 0.8, bp(pink(r, d), 700, 3500) * bell(d, 0.35, 1.3) * 0.7)


def bite(r, size=1.0):
    """Jaws shut."""
    return mix(strike(r, "wood", 620 / size, 0.1, 0.95, 0.7), strike(r, "stone", 1100 / size, 0.07, 0.95, 0.5) * 0.7, thud(0.2, 190, 62, 0.05) * size, smack(r, 0.04, 500, 6500, 0.008))


def growl(r, d=0.35, f=82):
    """Low in a wolf's chest."""
    return groan(r, d, glide(d, f, f * 0.85), 0.8, [(0, 0), (d * 0.3, 1), (d, 0)], (280, 720, 1700)) * 1.1


# ------------------------------------------------------------------ the table

def whistle(r, d=0.5, f=930):
    """A steam whistle: three pipes, each a little sour, on a lot of steam."""
    env = line(d, (0, 0), (0.03, 1), (d * 0.75, 0.9), (d, 0))
    bend = line(d, (0, 0.93), (0.07, 1.0), (d * 0.8, 1.0), (d, 0.94)) * slow(r, d, 13, 0.994, 1.006)
    pipes = sum(tone(f * m * bend) * a + 0.3 * a * tone(f * m * 2 * bend) for m, a in ((1.0, 1.0), (1.26, 0.8), (1.5, 0.7)))
    return mix(pipes * env * 0.3, bp(white(r, d), 1500, 7500) * env * 0.55)


def flick(r, hard=1.0):
    """One card snapped off a thumb."""
    return mix(bp(white(r, 0.03), 1800, 8000) * decay(0.03, 0.005, 0.0005) * 1.6 * hard, strike(r, "wood", 1500 * r.uniform(0.85, 1.2), 0.04, 0.9, 0.3) * 0.35, thud(0.05, 320, 170, 0.010) * 0.4)


def shuffle(r, d=0.4, n=26):
    """A riffle: cards falling faster and faster, then the square-up."""
    ts = np.linspace(0, 1, n) ** 0.75 * (d - 0.05)
    out = [at(flick(r, r.uniform(0.5, 1.0)) * (0.45 + 0.5 * i / n), t) for i, t in enumerate(ts)]
    return mix(*out, at(mix(thud(0.07, 260, 130, 0.016), bp(white(r, 0.05), 700, 5000) * decay(0.05, 0.010)) * 0.8, d - 0.02))


def shot(r, f=1.0, big=1.0):
    """Her revolver: a crack, a short bark under it, and the air closing."""
    return mix(smack(r, 0.05, 900 * f, 9500, 0.007) * 1.5, smack(r, 0.13, 220, 2600 * f, 0.026) * 1.2, thud(0.22 * big, 215 * f, 62, 0.045 * big) * 0.95, at(bp(pink(r, 0.2), 300, 2200) * decay(0.2, 0.05, 0.004) * 0.9, 0.012))


def six(r, n=6, gap=0.062, f=1.0):
    """`n` of them as fast as a wheel turns."""
    return mix(*[at(shot(r, f * r.uniform(0.94, 1.08), 0.8) * (0.85 + 0.03 * i), gap * i) for i in range(n)])


def shells(r, n=4, d=0.4, start=0.0):
    """Gold shells on the deck."""
    return mix(*[at(mix(strike(r, "steel", 2300 * r.uniform(0.85, 1.25), 0.18, 0.7, 0.22), strike(r, "bell", 3100 * r.uniform(0.9, 1.1), 0.12, 0.6, 0.10) * 0.4) * r.uniform(0.3, 0.6), start + d * (i + r.uniform(0, 0.7)) / n) for i in range(n)])


def cylinder(r, d=0.3, n=9):
    """The gun's wheel spun: ratchet clicks that slow and stop."""
    return mix(*[at(mix(strike(r, "steel", 1900, 0.04, 0.95, 0.06), smack(r, 0.012, 1500, 8000, 0.002) * 0.5) * 0.7, d * (i / n) ** 1.5) for i in range(n)])


def puff(r, d=0.35):
    """Steam let go."""
    return gas(r, d, 2300, 0.7, [(0, 0), (0.03, 1), (d, 0)], 0.2) * 0.8
