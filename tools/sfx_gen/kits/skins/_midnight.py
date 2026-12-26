"""What the Night And Smoke skins share: a match, a ship's clock, slow breath,
a bed that creaks, hooves on boards, a crayon, a closet door, a snare drum and
an audience. Helpers only: it makes no files of its own."""
from build import sound
from studio import *


def by_form(name, kind="cast", which=(1,), takes=1):
    """Registers fn(r, form) once for each form in `which`: <name>, <name>_2, <name>_3."""
    def add(fn):
        for f in which:
            def take(r, f=f):
                return fn(r, f)
            take.__module__ = fn.__module__
            sound(name if f == 1 else "%s_%d" % (name, f), kind, takes)(take)
        return fn
    return add


def match(r, d=0.45, size=1.0):
    """A match dragged on its box, catching, and settling to a small flame."""
    drag = bp(white(r, 0.07), 1800, 7500) * line(0.07, (0, 0.3), (0.06, 1), (0.07, 0)) * slow(r, 0.07, 170, 0.2, 1.0) * 1.3
    flare = sweep_filter(white(r, d), glide(d, 4200, 900, 0.6), 0.8) * decay(d, 0.10 * size, 0.006) * 1.8
    spit = scatter(r, d, [(0, 90), (d, 8)], lambda q: bp(white(q, 0.008), 1500, 8000) * decay(0.008, 0.0015, 0.0002) * 1.6, None, 0.6)
    return mix(drag, at(mix(flare, spit * 0.5, thud(0.1, 190, 95, 0.03) * 0.5), 0.05))


def snuff(r, d=0.35):
    """A candle blown out: a small breath, and the wick's thread of smoke."""
    return mix(bp(pink(r, 0.12), 350, 1900) * bell(0.12, 0.35, 1.2) * 1.8, at(gas(r, d, 3600, 0.9, [(0, 0.5), (d, 0)]) * 0.4, 0.06))


def sung(r, d, notes, amp=None, vowel=(760, 1150, 2800), late=0.03):
    """A high, clear choir, coming in one voice after the other."""
    out = []
    for i, f in enumerate(notes):
        k = d - late * i
        x = np.zeros(n_of(k))
        for det in (0.996, 1.0, 1.005):
            v = f * det * (1 + 0.005 * np.sin(2 * math.pi * 5.2 * tt(k) + r.uniform(0, 6)) * np.minimum(1, tt(k) / 0.25))
            x += tone(v, shape="saw", ph=r.uniform(0, 6)) * 0.3 + tone(v, ph=r.uniform(0, 6)) * 0.4
        x = lp(sum(bp(x, c * 0.8, c * 1.25, 1) * a for c, a in zip(vowel, (1.0, 0.7, 0.35))) + x * 0.25, 5200)
        env = line(k, *[(min(t, k), v) for t, v in amp]) if amp else bell(k, 0.3, 1.1)
        out.append(at(x * env, late * i) * (1 - 0.1 * i))
    return mix(*out) / len(notes) ** 0.5


def clock(r, f=620.0, tock=False):
    """One beat of a brass ship's clock."""
    f = f * (0.8 if tock else 1.0)
    return mix(strike(r, "steel", f * 2.1, 0.12, 1.0, 0.07) * 0.6, strike(r, "wood", f, 0.07, 0.95, 0.9), at(strike(r, "steel", f * 3.3, 0.05, 1.0, 0.04) * 0.35, 0.018))


def clocks(r, times, f=620.0):
    return mix(*[at(clock(r, f, i % 2 == 1), t) for i, t in enumerate(times)])


def tide(r, d, amp=None, lo=260, hi=1500, peak=0.4):
    """One wave drawing up a beach and back."""
    x = sweep_filter(pink(r, d), lo + (hi - lo) * bell(d, peak, 1.3), 0.7) * 1.4 + bp(white(r, d), 2600, 7000) * bell(d, min(0.9, peak + 0.15), 2.0) * 0.35
    return x * (line(d, *amp) if amp else bell(d, peak, 1.0))


def hum(r, d, f=110.0, amp=None):
    """A soft low hum, with enough above it for a small speaker."""
    x = sum(tone(np.full(n_of(d), f * q) * slow(r, d, 2, 0.997, 1.003), ph=r.uniform(0, 6)) * a for q, a in ((1, 0.8), (2, 0.8), (3, 0.5), (5, 0.16)))
    return x * (0.85 + 0.15 * np.sin(2 * math.pi * 3.0 * tt(d))) * (line(d, *amp) if amp else bell(d, 0.35, 1.0)) * 0.5


def breathe(r, d, out=True, big=1.0):
    """Something large, asleep or nearly: slow air, a throat behind it."""
    f = glide(d, 780, 380) / big ** 0.5 if out else glide(d, 420, 880) / big ** 0.5
    air = sweep_filter(pink(r, d), f, 1.7) * 1.7 + sweep_filter(pink(r, d), f * 2.9, 3.0) * 0.7
    throat = groan(r, d, (74 if out else 92) / big ** 0.5, 0.9, None, (290, 640, 1300)) * (0.45 if out else 0.2)
    return (air + throat[:n_of(d)]) * bell(d, 0.35 if out else 0.62, 1.1)


def bed(r, d=0.4, f=150.0, up=1.35):
    """Old bed springs and a wooden frame taking a weight."""
    creak = groan(r, d, glide(d, f, f * up), 0.7, None, (520, 1150, 2350))
    spring = scatter(r, d, 16, lambda q: strike(q, "steel", q.uniform(620, 1100), 0.16, 0.5, 0.06), None, 0.4)
    return mix(creak * 0.9, spring * 0.35, strike(r, "wood", 240, 0.12, 0.6, 1.2) * 0.4)


def clop(r, size=1.0):
    """One hoof on floor boards."""
    return mix(strike(r, "wood", 245 / size * r.uniform(0.95, 1.05), 0.2, 0.85, 1.7), strike(r, "wood", 830 / size, 0.05, 1.0, 0.8) * 0.45, thud(0.16, 175 / size, 72, 0.04) * 0.9)


def gallop(r, times, size=1.0):
    return mix(*[at(clop(r, size), t) for t in times])


def crayon(r, d=0.3, strokes=5, f=1500):
    """Wax pushed hard back and forth on paper."""
    t = tt(d)
    push = np.abs(np.sin(math.pi * strokes * t / d)) ** 0.6
    wax = sweep_filter(white(r, d), f * (0.75 + 0.55 * push), 1.3) * slow(r, d, 130, 0.25, 1.0) * 1.7
    paper = bp(pink(r, d), 350, 1100) * 0.7
    turns = [at(bp(white(r, 0.014), 900, 5200) * decay(0.014, 0.004) * 0.9, d * i / strokes) for i in range(1, strokes)]
    return mix((wax + paper) * push * line(d, (0, 1), (d * 0.9, 1), (d, 0)), *turns)


def hinge(r, d=0.3, f=310.0, up=1.5):
    """A closet door's dry hinge."""
    return groan(r, d, glide(d, f, f * up, 0.8), 0.45, None, (900, 1900, 3300)) * 0.9


def slam(r, size=1.0):
    """A closet door shut hard: the panel, the latch, and the frame behind it."""
    return mix(strike(r, "wood", 165 / size, 0.28, 0.85, 1.8), strike(r, "wood", 390 / size, 0.14, 0.95, 1.3) * 0.7, thud(0.24, 165 / size, 58, 0.06) * 1.1, smack(r, 0.05, 350, 4200, 0.011) * 0.9, at(strike(r, "steel", 1900, 0.06, 1.0, 0.04) * 0.4, 0.012))


def latch(r):
    return mix(strike(r, "steel", 1700, 0.05, 1.0, 0.04), at(strike(r, "wood", 760, 0.05, 0.9, 0.9), 0.022)) * 0.7


def giggle(r, n=4, k=1.0, gap=0.095):
    """Quiet laughing behind a door: mostly breath."""
    out = []
    for i in range(n):
        d = 0.075
        f = 470 * k * (1.14 - 0.07 * i)
        v = tone(glide(d, f * 1.12, f * 0.88), shape="saw")
        x = (bp(v, 700 * k, 1500 * k) * 0.6 + bp(v, 2100 * k, 3300 * k) * 0.35 + bp(white(r, d), 900, 4800) * 0.7) * bell(d, 0.25, 1.3)
        out.append(at(x * (1 - 0.13 * i), gap * i + r.uniform(0, 0.008)))
    return mix(*out)


def snare(r, a=1.0):
    d = 0.09
    return mix(bp(white(r, d), 1400, 7500) * decay(d, 0.022, 0.0005) * 1.3, tone(glide(d, 240, 185)) * decay(d, 0.02) * 0.7) * a


def roll(r, d, amp=None, rate=27):
    """A snare drum roll."""
    amp = amp or [(0, 0.35), (d, 1)]
    k = max(2, int(d * rate))
    return mix(*[at(snare(r, r.uniform(0.75, 1.0) * float(np.interp(d * i / k, [p[0] for p in amp], [p[1] for p in amp]))), d * i / k + r.uniform(0, 0.004)) for i in range(k)])


def cymbal(r, d=0.7, a=1.0):
    return (hp(white(r, d), 3800) * 0.8 + bp(white(r, d), 1500, 4200) * 0.35) * decay(d, d * 0.28, 0.0008) * a


def puff(r, d=0.4, k=1.0):
    """A puff of stage smoke: soft, round, and gone."""
    return mix(sweep_filter(pink(r, d), glide(d, 1500 * k, 320 * k), 0.9) * decay(d, 0.09, 0.008) * 2.4, thud(0.15, 165 * k, 72, 0.04) * 0.8)


def clapping(r, d, rate=26, amp=None):
    """A small, polite audience in gloves."""
    def one(q):
        k = 0.045
        return bp(white(q, k), q.uniform(650, 950), q.uniform(1900, 3000)) * decay(k, 0.009, 0.0008) * 1.6
    return scatter(r, d, rate, one, amp or [(0, 0.5), (d * 0.25, 1), (d, 0.1)], 0.6)


def cards(r, n=7, gap=0.02, f=2400):
    """A deck riffled: one dry flick per card."""
    return mix(*[at(bp(white(r, 0.018), f * 0.6 * (1 + 0.05 * i), f * 2.4) * decay(0.018, 0.004, 0.0004) * 1.8, gap * i) for i in range(n)], *[at(strike(r, "wood", 900 + 60 * i, 0.03, 0.7, 0.5) * 0.25, gap * i) for i in range(n)])


def dove(r, d=0.4, rate=15):
    """White wings going up."""
    def beat(q):
        k = 0.07
        return bp(pink(q, k), 380, 2600) * bell(k, 0.35, 1.6) * 2.2
    return mix(*[at(beat(r) * (1 - 0.5 * i / (d * rate)), i / rate) for i in range(int(d * rate))])
