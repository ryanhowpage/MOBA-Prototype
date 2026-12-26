"""What the loud Flagships share (Last Aria, Cathedral, Last Trumpet,
Heavyweight, Before The Bell): organ pipes, brass, a crowd, a ringside bell and
a starting gun. Helpers only: it makes no files of its own."""
from build import sound
from kits.chorus import sing
from studio import *

# How loud the voice of a death is: like a cast, but as long as it needs.
DYING = -12.0

__all__ = ["DYING", "staged", "pipe", "organ", "sigh", "solo", "choir", "brass", "bugle", "ring_bell", "crowd", "claps", "glove", "gun", "tape", "tick", "tight_roll", "sing"]


def staged(skin):
    """`own(slot, kind, takes, forms)` registers one sound for each form in
    `forms`; the function gets the form (1, 2, 3) after its generator. A cast is
    over in 1.5 seconds, however big the room. A death is two layers that start
    together: "death" is its voice, "fall" its body, both on the beats of the
    model's _death_extra (which runs 1.6 seconds)."""
    def own(slot, kind="cast", takes=1, forms=(1, 2, 3)):
        def add(fn):
            for f in forms:
                def make(r, f=f):
                    x = fn(r, f)
                    return cut(x, 1.5, 0.5) if kind == "cast" and len(x) > n_of(1.5) else x
                make.__module__ = fn.__module__
                sound("skins/%s_%s%s" % (skin, slot, "" if f == 1 else "_%d" % f), kind, takes)(make)
            return fn
        return add
    return own


# ------------------------------------------------------------------ organ
def pipe(r, f, d, amp=None, air=0.10, bright=1.0):
    """One organ pipe: a cough of wind at the lip, then a round steady tone.
    `f` may be a curve: a pipe that runs out of air sags."""
    f = f if not np.isscalar(f) else np.full(n_of(d), float(f))
    top = float(np.max(f))
    x = np.zeros(n_of(d))
    for k, g in enumerate((1.0, 0.62 * bright, 0.34 * bright, 0.24 * bright, 0.12 * bright, 0.09 * bright), 1):
        if top * k < 9000:
            x += tone(f * k * (1 + 0.0007 * k * r.uniform(-1, 1)), ph=r.uniform(0, 6)) * g
    chiff = bp(white(r, d), min(top * 2, 5000), min(top * 6 + 900, 12000)) * decay(d, 0.03, 0.004) * 1.4
    wind = bp(pink(r, d), min(top * 0.9, 3000), min(top * 3 + 500, 9000)) * air
    return (x * 0.5 + wind) * line(d, *(amp or [(0, 0), (0.035, 1), (max(0.04, d - 0.14), 0.92), (d, 0)])) + chiff * 0.35


def organ(r, notes, d, ranks=(1, 2), amp=None, bright=1.0):
    """The same keys on several ranks of pipes: 0.5 is the great pedal pipe,
    3 and 4 the small bright ones."""
    parts = [pipe(r, n * k, d, amp, 0.08, bright) * (1.0 if k <= 1 else 0.75 / k ** 0.4) for n in notes for k in ranks]
    return mix(*parts) / len(parts) ** 0.5


def sigh(r, f, d, to=0.6):
    """A pipe letting out the last of its air: the note sags and turns to breath."""
    n = pipe(r, f * line(d, (0, 1), (d * 0.45, 0.97), (d, to)), d, [(0, 0.9), (d * 0.4, 0.7), (d, 0)], 0.3)
    return mix(n, bp(pink(r, d), f * 0.8, min(f * 5, 8000)) * line(d, (0, 0.1), (d * 0.5, 0.7), (d, 0)))


# ------------------------------------------------------------------ voices
def solo(r, notes, d, vowel="ah", to=None, amp=None):
    """One trained soprano. `notes` is a list of (seconds, Hz): she slides
    between them, and her vibrato opens as she holds."""
    t = tt(d)
    f = np.exp(np.interp(t, *zip(*[(a, math.log(b)) for a, b in notes])))
    f = f * (1 + 0.017 * np.minimum(1, t / 0.35) * np.sin(2 * math.pi * 5.7 * t + r.uniform(0, 6)))
    x = sing(r, d, (f,), vowel, amp or [(0, 0), (0.05, 1), (d * 0.7, 0.85), (d, 0)], to, 1, 0.04)
    ring = tone(f) * 0.16 + bp(tone(f, shape="saw"), 2600, 3500, 1) * 0.5
    return mix(x, ring * line(d, *(amp or [(0, 0), (0.05, 1), (d * 0.7, 0.85), (d, 0)])))


def choir(r, notes, d, vowel="ah", to=None, amp=None):
    return sing(r, d, notes, vowel, amp or [(0, 0), (0.09, 1), (d * 0.7, 0.8), (d, 0)], to, 4, 0.10)


# ------------------------------------------------------------------ brass
def brass(r, notes, d, bright=2600, amp=None, players=2):
    """A section: every note opens up as it is blown, lips a hair apart."""
    env = line(d, *(amp or [(0, 0), (0.035, 1), (0.12, 0.8), (d * 0.8, 0.85), (d, 0)]))
    x = np.zeros(n_of(d))
    for f in notes:
        f = f if not np.isscalar(f) else np.full(n_of(d), float(f))
        for _ in range(players):
            scoop = 1 - r.uniform(0.02, 0.05) * np.exp(-tt(d) / 0.03)
            x += tone(f * scoop * r.uniform(0.996, 1.004) * slow(r, d, 5, 0.997, 1.003), shape="saw", ph=r.uniform(0, 6))
    x = sweep_filter(x / (len(notes) * players) ** 0.5, 260 + bright * np.clip(env, 0, 1.2) ** 1.5, 0.85, "lp")
    lip = bp(white(r, d), 700, 3800) * env * line(d, (0, 0.5), (min(0.08, d * 0.5), 0.08), (d, 0.05))
    return (x * 0.5 + lip) * env


def bugle(r, f, d, amp=None, crack=0.5):
    """One dented bugle that somebody blows too hard: the note splits up to
    the next one, falls back, and rasps all the way."""
    base = f if not np.isscalar(f) else np.full(n_of(d), float(f))
    split = 1 + 0.33 * (slow(r, d, 17) > 1 - 0.45 * crack) * line(d, (0, 1), (min(0.12, d * 0.5), 0.5), (d, 0.9))
    x = brass(r, (base * lp(split, 90, 1),), d, 2100, amp, 1)
    rasp = np.maximum(0, tone(base * 0.5)) ** 3 * bp(white(r, d), 900, 4200) * crack * line(d, *(amp or [(0, 0), (0.03, 1), (d, 0)]))
    return mix(drive(bp(x, 280, 4600, 1), 1.0 + 2.2 * crack), rasp * 0.8)


# ------------------------------------------------------------------ ringside
def ring_bell(r, f=880.0, d=1.0, hard=0.95):
    """The bell at the ring: a flat steel gong hit by a sprung hammer."""
    return mix(strike(r, "bell", f, d, hard, 0.55, 0.004), strike(r, "steel", f * 1.51, d * 0.8, hard, 0.35) * 0.5, smack(r, 0.02, 1200, 8000, 0.003) * 0.5)


def crowd(r, d, amp=None, shout=1.0):
    """A full arena, a long way up: a roar with voices sticking out of it."""
    x = sum(bp(pink(r, d), lo, hi, 1) * slow(r, d, 6, 0.55, 1.0) * g for lo, hi, g in ((380, 820, 1.3), (820, 1600, 1.2), (1600, 3200, 0.6)))
    def cry(q):
        w = q.uniform(0.18, 0.4)
        a = q.uniform(380, 720)
        return bp(tone(line(w, (0, a), (w * 0.4, a * 1.35), (w, a * 0.8)), shape="saw"), 500, 2600) * bell(w, 0.35, 1.0) * 0.2
    cries = scatter(r, d, 20 * shout, cry, None, 0.4)[:n_of(d)]
    return (x + cries) * line(d, *(amp or [(0, 0), (d * 0.2, 1), (d * 0.6, 0.8), (d, 0)]))


def claps(r, times, a=1.0):
    """The whole house claps on the beat."""
    return mix(*[at(mix(*[at(bp(white(r, 0.09), 700, 4200) * decay(0.09, 0.014, 0.0008), q) for q in r.uniform(0, 0.03, 6)]) * 0.7, t) for t in times]) * a


def glove(r, size=1.0, f=1.0):
    """Ten ounces of leather arriving: a flat slap over a deep padded thud."""
    slap = bp(white(r, 0.12), 420 * f / size ** 0.5, 3400 * f) * decay(0.12, 0.016 * size, 0.0006) * 4.2
    pad = mix(thump(0.3 * size ** 0.3, 185 * f / size ** 0.4, 62 / size ** 0.4, 0.05 * size, 1.9) * 0.8, bp(pink(r, 0.16), 180, 720) * decay(0.16, 0.035, 0.001) * 2.4)
    return mix(slap, pad)


# ------------------------------------------------------------------ the race
def gun(r, size=1.0):
    """A starting pistol: one dry crack, and the stadium slaps it back."""
    crack = mix(smack(r, 0.05, 700, 11000, 0.006) * 1.7, bp(white(r, 0.2), 320, 2600) * decay(0.2, 0.026 * size, 0.0004) * 2.8, thump(0.22, 260, 80, 0.035 * size, 2.2) * 0.7)
    return mix(crack, *[at(lp(crack, 2600 / i, 1) * 0.26 / i, 0.085 * i + 0.01) for i in (1, 2)])


def tape(r, d=0.3, f=1.0):
    """A finish tape: it stretches for a moment, snaps, and its ends flutter off."""
    snap = mix(bp(white(r, 0.04), 1500 * f, 9500) * decay(0.04, 0.004, 0.0002) * 3.2, strike(r, "wood", 900 * f, 0.08, 1.0, 1.2) * 0.7)
    flap = bp(white(r, d), 900, 5200) * np.maximum(0, tone(glide(d, 62, 24))) ** 2 * line(d, (0, 0.9), (d, 0)) * 1.2
    return mix(snap, at(flap, 0.012))


def tick(r, f=2300.0, a=1.0):
    """One tick of a steel stopwatch."""
    return mix(strike(r, "steel", f * r.uniform(0.99, 1.01), 0.06, 0.95, 0.05), strike(r, "plate", f * 0.4, 0.05, 0.9, 0.12) * 0.6, smack(r, 0.012, 1600, 8000, 0.002) * 0.4) * a


def tight_roll(start, end, first, last):
    """Moments from `start` to `end`, the gaps closing from `first` to `last` seconds."""
    out, t = [], start
    while t < end:
        out.append(t)
        t += first + (last - first) * (t - start) / (end - start)
    return out
