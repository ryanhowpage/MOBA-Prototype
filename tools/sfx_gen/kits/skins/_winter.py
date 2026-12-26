"""Sounds shared by the winter Flagships (Night Express Mail, Guardian Angel,
Long Winter, Last Winter, Four Seasons). Helpers only: it makes no files of
its own."""
from build import sound
from kits.skins._ice import glass_bell, lasts
from studio import *

__all__ = ["forms_of", "pick", "paper", "letters", "jingle", "stamp", "music_box", "choir", "church_bell", "wings_beat", "feather", "snowshoe", "wind_voice", "heartbeat", "cold_breath", "bees", "cicadas", "dry_leaves", "petal", "knock"]


def forms_of(skin):
    """each() for one Flagship: registers a sound once per form. The first form
    listed gets the plain name, _2 and _3 are the later forms' (Audio.skin_sound)."""
    def each(slot, d, kind="cast", takes=1, forms=(1, 2, 3)):
        def add(fn):
            for form in forms:
                name = "skins/%s_%s%s" % (skin, slot, "" if form == forms[0] else "_%d" % form)
                long = d[form - 1] if isinstance(d, tuple) else d
                sound(name, kind, takes)(lasts(long)(_of(fn, form)))
            return fn
        return add
    return each


def _of(fn, form):
    def made(r):
        return fn(r, form)
    made.__module__ = fn.__module__  # build.py finds a kit's sounds by it
    return made


def pick(form, *three):
    return three[form - 1]


# ------------------------------------------------------------------- the mail

def paper(r, d=0.16, crisp=1.0):
    """A sheet folded or shaken: a run of tiny creases over a dry rustle."""
    creases = scatter(r, d, [(0, 260), (d * 0.5, 420), (d, 90)], lambda q: bp(white(q, 0.008), 1800, 9000) * decay(0.008, 0.0016, 0.0003) * 2.4, [(0, 0.5), (d * 0.3, 1), (d, 0)], 0.5)
    return mix(creases * crisp, bp(white(r, d), 1100, 4800) * slow(r, d, 60, 0.1, 1.0) * bell(d, 0.4, 1.4) * 0.9)


def letters(r, count, gap=0.05):
    """Letters let go one after another, each a flick of paper."""
    return mix(*[at(paper(r, 0.07 + 0.03 * r.random(), 1.2), gap * i * r.uniform(0.85, 1.15)) * r.uniform(0.6, 1.0) for i in range(count)])


def jingle(r, count=6, gap=0.045, f=2350, d=0.32):
    """A strap of sleigh bells shaken once: small round brass bells."""
    return mix(*[at(mix(strike(r, "steel", f * r.uniform(0.86, 1.2), d, 0.75, 0.7), strike(r, "glass", f * r.uniform(1.5, 1.8), d * 0.6, 0.6, 0.3) * 0.4), gap * i + 0.012 * r.random()) * r.uniform(0.5, 1.0) for i in range(count)]) * 0.6


def stamp(r, heavy=1.0):
    """A rubber stamp brought down on a stack of paper on a wooden desk."""
    return mix(thud(0.24, 175, 66, 0.045) * heavy, strike(r, "wood", 240, 0.16, 0.6, 0.5) * 0.9, smack(r, 0.05, 500, 4200, 0.01) * 0.8, at(paper(r, 0.07, 0.7), 0.03) * 0.4)


# ------------------------------------------------------------------ the angel

def music_box(r, notes, gap=0.08, d=0.9):
    """A comb of steel teeth plucked by a turning drum."""
    def tooth(f):
        t = tt(d)
        x = sum(tone(f * m, d) * g * np.exp(-t / (d * k)) for m, g, k in ((1, 1.0, 0.26), (2.0, 0.25, 0.14), (6.27, 0.16, 0.03), (17.5, 0.05, 0.01)))
        return mix(x * 0.4, smack(r, 0.012, 2500, 9000, 0.002) * 0.12)
    return mix(*[at(tooth(f), gap * i + 0.006 * r.random()) * (0.96 ** i) for i, f in enumerate(notes)])


def choir(r, d, notes, amp=None, vowel=0.0, men=0.0):
    """A small choir holding a chord. `vowel` goes from ah (0) to oo (1)."""
    amp = amp or [(0, 0), (d * 0.3, 1), (d * 0.7, 0.8), (d, 0)]
    out = np.zeros(n_of(d))
    for f in notes:
        for k in range(4):
            wob = 1 + 0.006 * np.sin(2 * np.pi * r.uniform(4.6, 5.8) * tt(d) + r.uniform(0, 6)) + r.uniform(-0.005, 0.005)
            out += tone(f * wob, d, "saw", r.uniform(0, 6)) * 0.12
        if men:
            out += tone(f * 0.5 * (1 + 0.004 * np.sin(2 * np.pi * 5.0 * tt(d))), d, "saw") * 0.2 * men
    out = out + white(r, d) * 0.05
    a, b, c = 720 - 360 * vowel, 1180 - 380 * vowel, 2700
    x = sweep_filter(out, np.full(n_of(d), a), 3.0) + 0.7 * sweep_filter(out, np.full(n_of(d), b), 4.0) + 0.25 * sweep_filter(out, np.full(n_of(d), float(c)), 5.0)
    return x * line(d, *amp) * 1.3


def church_bell(r, f=262, d=1.6, hard=0.5):
    """A cast bell: its hum, its strike note and the slow beat between them."""
    t = tt(d)
    parts = ((0.5, 0.5, 0.42), (1.0, 0.8, 0.34), (1.19, 0.55, 0.26), (1.5, 0.35, 0.2), (2.0, 0.6, 0.18), (2.52, 0.25, 0.1), (3.01, 0.22, 0.08), (4.1, 0.12, 0.05))
    x = sum(tone(f * m * k, d) * g * np.exp(-t / (d * tau)) for m, g, tau in parts for k in (0.9985, 1.0015))
    return mix(x * 0.15 * np.minimum(1.0, t / 0.002), smack(r, 0.03, 900, 6000, 0.006) * 0.4 * hard)


def feather(r, d=0.14):
    """One soft feather through the air."""
    return whoosh(r, d, 500, 2100, 0.45, 0.8, 0.15) * 0.8


def wings_beat(r, d=0.34, big=1.0):
    """One beat of feathered wings: soft weight, then a brush of plumes."""
    return mix(whoosh(r, d, 90 / big, 620 / big, 0.4, 0.8, 1.0), at(cut(cloth(r, d * 0.7, 0.6), d * 0.7), d * 0.2) * 0.9, bp(white(r, d), 1500, 5200) * bell(d, 0.45, 2.0) * 0.18)


# ----------------------------------------------------------------- the winter

def snowshoe(r, heavy=1.0):
    """A broad shoe set down on deep snow: a soft push, a creak of lashings."""
    d = 0.2
    grains = scatter(r, d, [(0, 420), (d, 120)], lambda q: bp(white(q, 0.014), 900, 4600) * decay(0.014, 0.004, 0.0006) * 2.0, [(0, 0.3), (0.06, 1), (d, 0)], 0.5)
    return mix(grains * 0.7, thud(0.18, 105, 54, 0.05, 1.0) * 0.8 * heavy, strike(r, "wood", 320, 0.1, 0.3, 0.3) * 0.25, sweep_filter(pink(r, d), glide(d, 600, 1500), 1.8) * bell(d, 0.4, 1.3))


def wind_voice(r, d, f=220, amp=None, voice=0.6):
    """A winter wind with a voice in it: air that sings a vowel and lets it go."""
    amp = amp or [(0, 0), (d * 0.4, 1), (d, 0)]
    air = white(r, d) * 0.8 + pink(r, d) * 0.6
    path = line(d, (0, 0.9), (d * 0.45, 1.25), (d, 0.8)) * f * slow(r, d, 2.0, 0.97, 1.03)
    hum = tone(path, d, "saw") * 0.35 + tone(path * 1.006, d, "saw") * 0.3
    body = air + hum * 1.4 * voice
    x = sweep_filter(body, line(d, (0, 420), (d * 0.45, 760), (d, 380)), 5.0) + 0.7 * sweep_filter(body, line(d, (0, 900), (d * 0.45, 1250), (d, 820)), 6.0) + lp(pink(r, d), 380) * 0.7
    return x * line(d, *amp) * 1.3


def heartbeat(r, beats=1, gap=0.62, f=62):
    """A slow heart heard through ice: two soft low knocks a beat."""
    one = mix(thud(0.22, f * 1.7, f * 0.8, 0.07, 1.0), at(thud(0.2, f * 1.4, f * 0.7, 0.06, 1.0), 0.17) * 0.7, lp(smack(r, 0.05, 200, 900, 0.012), 700) * 0.5)
    return mix(*[at(one, gap * i) for i in range(beats)])


def cold_breath(r, d=0.7, deep=1.0, amp=None):
    """A long breath out of something large: air over a wet hollow throat."""
    amp = amp or [(0, 0), (d * 0.3, 1), (d, 0)]
    x = white(r, d) + pink(r, d) * 0.8
    hollow = sum(sweep_filter(x, line(d, (0, c * 0.8 / deep), (d * 0.35, c * 1.15 / deep), (d, c * 0.6 / deep)), 2.6) * g for c, g in ((340.0, 1.2), (920.0, 0.8), (2300.0, 0.45)))
    rattle = groan(r, d, glide(d, 52 / deep, 34 / deep), 0.8, amp, (150 / deep, 360 / deep, 760 / deep))
    return hollow * line(d, *amp) * 0.9 + rattle * 0.45 * deep


# ---------------------------------------------------------------- the seasons

def bees(r, d, amp=None, n=5):
    """A few bees going over a blossom."""
    return swarm(r, d, 215, n, amp or [(0, 0), (d * 0.4, 1), (d, 0)], 0.16, 1900)


def cicadas(r, d, amp=None, f=4300):
    """Cicadas in high summer: a rasp that pulses and swells."""
    t = tt(d)
    pulse = (0.5 + 0.5 * np.sin(2 * np.pi * 43 * t)) ** 2 * (0.55 + 0.45 * np.sin(2 * np.pi * 7.5 * t + r.uniform(0, 6)))
    x = bp(white(r, d), f * 0.86, f * 1.12) * 2.2 + tone(f * 0.97, d) * 0.12
    return x * pulse * line(d, *(amp or [(0, 0), (d * 0.45, 1), (d, 0)]))


def dry_leaves(r, d, amp=None, big=1.0):
    """Dry leaves stirred or coming down."""
    amp = amp or [(0, 0.4), (d * 0.25, 1), (d, 0)]
    bits = scatter(r, d, [(0, 150 * big), (d * 0.3, 260 * big), (d, 40)], lambda q: bp(white(q, 0.02), 1400 * q.uniform(0.7, 1.3), 6800) * decay(0.02, 0.004, 0.0005) * 2.0, amp, 0.5)
    return mix(bits * 0.9, cut(bp(pink(r, d), 700, 3200) * slow(r, d, 24, 0.1, 1.0) * line(d, *amp), d) * 0.8)


def petal(r, f=740.0, d=0.3):
    """A bud popping open: a soft drop of a note going up."""
    t = tt(d)
    return tone(f * (1 - 0.28 * np.exp(-t / 0.018)), d) * decay(d, d * 0.22, 0.004) * 0.5


def knock(r, f=300, d=0.18):
    """A ripe fruit landing in a basket."""
    return mix(strike(r, "wood", f, d, 0.4, 0.5), thud(0.12, f * 0.6, f * 0.3, 0.03, 1.0) * 0.7)
