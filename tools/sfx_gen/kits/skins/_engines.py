"""What the Engines set of Flagship skins shares: one sound per form, anvils,
bellows, liquid metal, stars and big stone. Weight and brightness grow with the
form; length hardly does, so three forms fit one skin's share of the download."""
from build import sound
from studio import *


def tail_off(x, floor=0.035):
    """Ends `x` where only the last of the room is left (`floor` of its loudest
    20 ms), with a soft fade: nobody hears it in a match, and three forms of
    every sound have to fit in 1.5 MB."""
    k = n_of(0.02)
    level = np.sqrt(np.convolve(x * x, np.ones(k) / k, "same"))
    end = min(len(x), int(np.nonzero(level > floor * level.max())[0][-1]) + k)
    x = x[:end].copy()
    f = min(end, n_of(0.12))
    x[-f:] *= np.linspace(1, 0, f) ** 1.5
    return x


def forms_of(name):
    """The decorator for `name`'s sounds: one file per form in `forms`. The
    first form listed gets the plain name, which the later forms fall back to
    (Audio.skin_sound), so a form left out plays the one before it."""
    def each(slot, kind="cast", takes=1, forms=(1, 2, 3)):
        def add(fn):
            for form in forms:
                one = lambda r, form=form: tail_off(fn(r, form))
                one.__module__ = fn.__module__  # build.py names the kit after it
                sound("%s_%s%s" % (name, slot, "" if form == forms[0] else "_%d" % form), kind, takes)(one)
            return fn
        return add
    return each


def anvil(r, f=392, d=0.6, size=1.0):
    """A hammer on an anvil: a hard crack, a clear note, weight under it."""
    return mix(strike(r, "steel", f / size ** 0.5, d, 0.95, 0.35), strike(r, "iron", f * 0.52 / size ** 0.5, d * 0.7, 0.9, 0.35) * 0.7,
               thud(0.22 * size ** 0.5, 170, 58, 0.055 * size) * 0.9 * size ** 0.5, smack(r, 0.04, 900, 7500, 0.006) * 0.7)


def bellows(r, d=0.4, size=1.0):
    """Leather lungs pushed shut: a round breath with a flap at the end."""
    air = sweep_filter(pink(r, d), glide(d, 260, 980 / size ** 0.4, 0.7), 1.2) * bell(d, 0.45, 1.4) * 2.6
    return mix(air, at(cloth(r, 0.12, 1.0), d * 0.75) * 0.6)


def river(r, d, amp=None, size=1.0):
    """A river of metal: thick, slow bubbles over a low burning flow."""
    glug = scatter(r, d, 20, lambda q: tone(glide(0.09, q.uniform(130, 260) / size ** 0.3, q.uniform(260, 480))) * decay(0.09, 0.028, 0.008), None, 0.5)[:n_of(d)]
    flow = bp(pink(r, d), 140, 620) * slow(r, d, 7, 0.45, 1.0) * 1.2
    return (glug * 0.8 + flow + fire(r, d, 0.7 * size, None, 0.6) * 0.6) * line(d, *(amp or [(0, 0), (0.06, 1), (d * 0.6, 0.8), (d, 0)]))


def chime(r, notes, gap=0.05, d=0.55, mat="glass", ring=0.35):
    """`notes` struck one after the other."""
    return mix(*[at(strike(r, mat, float(f) * r.uniform(0.997, 1.003), d, 0.75, ring, 0.004), gap * i) * (0.75 + 0.25 * i / max(1, len(notes) - 1)) for i, f in enumerate(notes)])


def star(r, d=0.9, f=523, hot=1.0):
    """A small sun struck: a bright gong over a breath of fire."""
    ring = sum(tone(np.full(n_of(d), f * q * r.uniform(0.997, 1.003)), ph=r.uniform(0, 6)) * decay(d, d * t, 0.004) * a
               for q, a, t in ((0.5, 0.5, 0.4), (1.0, 1.0, 0.34), (1.5, 0.55, 0.26), (2.02, 0.5, 0.2), (2.76, 0.3, 0.13), (4.1, 0.16, 0.08)))
    return mix(ease_out(ring) * 0.38, ignite(r, d * 0.6, 0.9 * hot) * 0.7, hp(white(r, d), 4500) * decay(d, 0.12, 0.01) * 0.25)


def rock(r, size=1.0, f=170):
    """A block of the floor hit or dropped."""
    return mix(strike(r, "stone", f / size ** 0.5, 0.3, 0.85, 1.4), strike(r, "stone", f * 1.8 / size ** 0.5, 0.16, 0.9, 1.1) * 0.5, thud(0.3 * size ** 0.4, 130 / size ** 0.3, 44, 0.08 * size) * 1.1, smack(r, 0.05, 350, 4200, 0.011) * 0.7)


def split(r, d=0.3, f=520, size=1.0):
    """Rock splitting: a run of snaps, then the two sides letting go."""
    n = int(9 * size) + 4
    ts = np.sort(r.random(n) ** 1.6) * d
    snaps = mix(*[at(mix(strike(r, "stone", f * r.uniform(0.7, 2.0), 0.08, 0.95, 0.9), smack(r, 0.02, 900, 7000, 0.004) * 0.7) * r.uniform(0.5, 1.0), float(t)) for t in ts])
    return mix(snaps, groan(r, d, glide(d, 95, 48), 0.8, [(0, 0.3), (d * 0.3, 1), (d, 0)], (190, 460, 980)) * 0.6)
