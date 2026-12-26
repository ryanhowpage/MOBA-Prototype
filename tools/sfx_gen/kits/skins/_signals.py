"""What the Signals Flagships' sound kits share: sounds registered once per
form, voices no radio makes, a flight controller's beeps and claps, paper and
ink, and a big clock."""
from build import sound
from studio import *


def forms(skin):
    """A decorator maker for `skin`: one sound per form. The first form listed
    gets the plain name, the others `_2` and `_3` (Audio.skin_sound). An
    ultimate comes at level 6, so its plain name is the second form's."""
    def each(slot, kind="cast", takes=1, which=(1, 2, 3)):
        def add(fn):
            for form in which:
                def one(r, form=form):
                    return fn(r, form)
                one.__module__ = fn.__module__
                sound("skins/%s_%s%s" % (skin, slot, "" if form == which[0] else "_%d" % form), kind, takes)(one)
            return fn
        return add
    return each


def fm(f, ratio=1.41, index=2.0, ph=0.0):
    """A tone bent by another tone: glassy and hollow, with no family of overtones."""
    f = np.asarray(f, float)
    w = 2 * math.pi * np.cumsum(f) / SR
    return np.sin(w + index * np.sin(w * ratio + ph))


def answer(r, d, f=440.0, voices=1, amp=None):
    """Something that is not a radio, talking: slow voices that slide between
    notes, swelling the way a sound played backwards does."""
    out = np.zeros(n_of(d))
    t = tt(d)
    for q in (1.0, 1.335, 0.5, 1.78, 0.749)[:voices]:
        bend = line(d, (0, 0.94), (d * 0.35, 1.06), (d * 0.7, 0.985), (d, 1.0)) * slow(r, d, 4, 0.992, 1.008)
        v = fm(f * q * bend, 1.414, line(d, (0, 0.3), (d * 0.6, 1.7), (d, 0.4)), r.uniform(0, 6))
        out += v * (0.72 + 0.28 * np.sin(2 * math.pi * r.uniform(9, 14) * t)) / (0.6 + 0.4 * q)
    out = out / voices ** 0.6
    return out * (line(d, *amp) if amp else bell(d, 0.6, 1.3)) * 0.6


def hiss(r, d, amp=None):
    """An empty channel."""
    x = bp(white(r, d), 900, 4200) * slow(r, d, 45, 0.35, 1.0)
    pops = scatter(r, d, 26, lambda q: smack(q, 0.012, 1200, 6000, 0.002), None, 0.5) * 0.25
    return mix(x, pops[:n_of(d)]) * line(d, *(amp or [(0, 0), (0.02, 1), (d, 0.2)]))


def quindar(r, last=False, d=0.11):
    """The beep that opened and closed every call to the Moon."""
    f = 2475.0 if last else 2525.0
    return (tone(np.full(n_of(d), f)) * 0.7 + bp(white(r, d), 1800, 3400) * 0.12) * line(d, (0, 0), (0.004, 1), (d - 0.01, 1), (d, 0)) * 0.55


def key(r, f=1250.0):
    """A console switch thrown."""
    return mix(strike(r, "plate", f * r.uniform(0.92, 1.08), 0.05, 0.9, 0.12), smack(r, 0.014, 1300, 7500, 0.003) * 0.6, thud(0.05, 260, 140, 0.012) * 0.4)


def keys(r, n, step=0.03, f=1250.0):
    """A row of them."""
    return mix(*[at(key(r, f * (1 + 0.05 * i)) * r.uniform(0.7, 1.0), step * i) for i in range(n)])


def clapping(r, d, rate, amp=None):
    """A room that starts to clap."""
    def clap(q):
        c = q.uniform(900, 1700)
        return mix(bp(white(q, 0.05), c * 0.7, c * 2.3) * decay(0.05, 0.009, 0.0008), at(bp(white(q, 0.03), c, c * 2) * decay(0.03, 0.006, 0.001), 0.006) * 0.5) * 1.6
    x = scatter(r, d, rate, clap, amp or [(0, 0.2), (d * 0.4, 1), (d, 0)], 0.6)
    return cut(x, d, d * 0.2)


def crackle(r, d, voice=230.0, amp=None):
    """A voice in a headset, too broken up to follow."""
    f = voice * slow(r, d, 7, 0.75, 1.35)
    x = drive(tone(f, shape="saw"), 3) * slow(r, d, 16, 0.0, 1.0)
    x = bp(x, 500, 1100) + bp(x, 1400, 2700) * 0.8 + bp(white(r, d), 900, 3200) * slow(r, d, 50, 0.0, 1.0) * 0.6
    return x * line(d, *(amp or [(0, 0), (0.02, 1), (d * 0.8, 0.8), (d, 0)]))


def sky_crack(r, size=1.0):
    """A crack from very high up: two shock fronts, then the sky rolling after them."""
    d = 0.95 * size
    fronts = mix(smack(r, 0.05, 900, 11000, 0.004) * 1.3, at(smack(r, 0.05, 700, 9000, 0.006), 0.022 * size) * 1.1)
    fall_ = tone(glide(0.24 * size, 2300 / size, 170, 0.6)) * decay(0.24 * size, 0.07 * size, 0.001) * 0.45
    roll = lp(pink(r, d), 640, 2) * slow(r, d, 13, 0.15, 1.1) * decay(d, 0.28 * size, 0.012) * 2.6
    return mix(fronts, fall_, roll, thud(0.4 * size, 150, 40, 0.1 * size) * 1.1)


def quill(r, d, strokes=5, amp=None):
    """A pen writing: short scratches, one for every stroke."""
    out = np.zeros(n_of(d))
    step = d / strokes
    for i in range(strokes):
        k = step * r.uniform(0.6, 0.95)
        up = i % 2
        s = sweep_filter(white(r, k), glide(k, 2100 + 700 * up, 3300 - 900 * up), 2.2) * bell(k, 0.35, 1.0) * slow(r, k, 90, 0.35, 1.0)
        out = mix(out, at(mix(s * 1.4, strike(r, "wood", 1500, 0.02, 0.8, 0.3) * 0.3), step * i))
    return cut(out, d, 0.02) * (np.interp(np.arange(min(len(out), n_of(d))) / SR, *zip(*amp)) if amp else 1.0)


def page(r, d=0.3, size=1.0):
    """A leaf turned over: it lifts, bends with a flutter, and lies down."""
    air = sweep_filter(pink(r, d), glide(d, 500 / size, 2400 / size, 0.8), 0.8) * bell(d, 0.55, 1.6) * 1.6
    folds = scatter(r, d * 0.9, [(0, 60), (d * 0.5, 150), (d, 40)], lambda q: bp(white(q, 0.012), 1300 / size, 6000) * decay(0.012, 0.003, 0.0005) * 1.6, [(0, 0.2), (d * 0.5, 1), (d, 0.3)], 0.5)[:n_of(d)]
    down = mix(bp(white(r, 0.05), 300 / size, 2200) * decay(0.05, 0.012, 0.001), thud(0.08, 170 / size, 90, 0.02) * 0.6)
    return mix(air, folds * 0.6, at(down, d * 0.88) * 0.8)


def monster(r, d, f=95.0, amp=None):
    """The beast in the margin: a long wet call that climbs and falls."""
    n = line(d, (0, f * 0.8), (d * 0.35, f * 1.7), (d * 0.6, f * 1.45), (d, f * 0.75)) * slow(r, d, 9, 0.97, 1.03)
    src = tone(n, shape="saw") * 0.7 + tone(n * 2.02) * 0.4 + pink(r, d) * 0.35
    x = sum(sweep_filter(src, c * line(d, (0, 0.8), (d * 0.4, 1.3), (d, 0.7)), 4.0) * a for c, a in ((420, 1.0), (980, 0.7), (1900, 0.25)))
    return drive(x, 1.5) * (line(d, *amp) if amp else line(d, (0, 0), (d * 0.12, 0.8), (d * 0.4, 1), (d, 0)))


def drip(r, f=700.0):
    """A drop of ink."""
    return tone(glide(0.08, f, f * 2.1, 1.5)) * decay(0.08, 0.022, 0.003) * 0.6


def winding(r, d, n=9, f=1700.0, rise=1.35):
    """A key turned in a spring: heavy, even clicks that tighten."""
    out = np.zeros(n_of(d + 0.1))
    for i in range(n):
        g = mix(strike(r, "steel", f * rise ** (i / n), 0.05, 0.9, 0.08), strike(r, "plate", f * 0.33 * rise ** (i / n), 0.05, 0.8, 0.25) * 0.8, smack(r, 0.012, 900, 6000, 0.002) * 0.4)
        k = n_of(d * i / n + 1e-4)
        out[k:k + len(g)] += g[:len(out) - k] * (0.7 + 0.3 * i / n)
    return out


def wheel(r, d, f=58.0, turn=3.0, amp=None):
    """The great wheel under the floor: a deep turning note and its teeth meeting."""
    swing = 0.6 + 0.4 * np.sin(2 * math.pi * turn * tt(d))
    x = sum(tone(np.full(n_of(d), f * q)) * a for q, a in ((1, 0.7), (2.0, 0.5), (3.01, 0.4), (5.03, 0.28), (8.1, 0.12)))
    return (x * swing + sweep_filter(pink(r, d), 260 + 420 * swing, 1.4) * 0.9) * (line(d, *amp) if amp else bell(d, 0.3, 1.0)) * 0.7
