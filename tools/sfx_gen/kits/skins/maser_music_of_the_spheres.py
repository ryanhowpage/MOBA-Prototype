"""Music Of The Spheres, Maser's Flagship skin: one plain wooden tone, then
strings, then a small orchestra. In Phase climbs the scale one note a hit."""
from build import sound
from kits.skins._deep_water import cello
from kits.skins._loud import brass
from studio import *

D = 293.7
SCALE = [D, D * 9 / 8, D * 5 / 4, D * 3 / 2, D * 2]


def own(slot, d, kind="cast", takes=1, which=(1, 2, 3)):
    """One sound for each form in `which`; the first has the plain name."""
    def add(fn):
        for i, form in enumerate(which):
            most = d[i] if isinstance(d, tuple) else d
            def make(r, form=form, most=most):
                return cut(fn(r, form), most, min(most * 0.35, 0.3))
            make.__module__ = fn.__module__
            sound("skins/maser_music_of_the_spheres_%s%s" % (slot, "" if i == 0 else "_%d" % form), kind, takes if i == 0 else 1)(make)
        return fn
    return add


def wood(r, f, d=0.4):
    """The workshop's wooden fork: a round knock and one plain note."""
    return mix(ease_out(tone(np.full(n_of(d), float(f))) * decay(d, d * 0.3, 0.002), 0.3) * 0.7, tone(np.full(n_of(d), f * 3.9)) * decay(d, 0.03) * 0.2, strike(r, "wood", f * 1.5, 0.08, 0.7, 0.8) * 0.5)


def pluck(r, f, d=0.5):
    """A string plucked with a finger."""
    x = sum(tone(np.full(n_of(d), f * q * (1 + 0.0003 * q * q))) * decay(d, d * 0.34 / q ** 0.7, 0.0015) / q ** 0.9 * (0.72 ** (q - 1)) for q in range(1, 9) if f * q < 9000)
    return mix(ease_out(x * 0.6, 0.3), strike(r, "wood", 240, 0.05, 0.4, 0.4) * 0.2)


def bows(r, notes, d, amp=None):
    """Bowed strings, one player on each note."""
    return mix(*[cello(r, [(0, f)], d, amp or [(0, 0), (min(0.05, d * 0.2), 1), (d * 0.6, 0.8), (d, 0)]) for f in notes]) / len(notes) ** 0.5


def celesta(r, f, d=0.4):
    return mix(ease_out(tone(np.full(n_of(d), float(f))) * decay(d, d * 0.28, 0.0015), 0.3) * 0.5, strike(r, "glass", f * 2, d * 0.7, 0.5, 0.25) * 0.35)


def orchestra(r, notes, d, amp=None):
    """Strings, two soft horns and a celesta."""
    e = amp or [(0, 0), (min(0.05, d * 0.2), 1), (d * 0.6, 0.8), (d, 0)]
    return mix(bows(r, notes, d, e) * 0.9, brass(r, [notes[0] * 0.5, notes[0]], d, 1700, e) * 0.45, *[at(celesta(r, f * 2, min(d, 0.5)), 0.04 * i) * 0.45 for i, f in enumerate(notes)])


def play(r, form, notes, d, amp=None):
    """`notes` in the voice of a form: knocked, bowed, or by everybody."""
    if form == 1:
        return mix(*[at(wood(r, f * 2, min(d, 0.6)), 0.05 * i) for i, f in enumerate(notes)])
    return bows(r, notes, d, amp) if form == 2 else orchestra(r, notes, d, amp)


def timpani(r, f=98.0, d=0.5):
    return mix(tone(line(d, (0, f * 1.12), (0.05, f), (d, f * 0.99))) * decay(d, d * 0.3, 0.003), tone(np.full(n_of(d), f * 1.5)) * decay(d, d * 0.2) * 0.5, tone(np.full(n_of(d), f * 1.98)) * decay(d, d * 0.15) * 0.35, smack(r, 0.05, 150, 1800, 0.012) * 0.6)


@own("attack", (0.24, 0.26), "attack", 1, (1, 3))
def shot(r, f):
    snap = mix(smack(r, 0.05, 700, 7000, 0.006), thud(0.12, 215, 95, 0.03) * 0.8)
    if f == 1:
        return room(r, mix(snap, wood(r, D * 2, 0.22)), "tight")
    return room(r, mix(snap, pluck(r, D, 0.24), pluck(r, D * 2, 0.2) * 0.5, at(celesta(r, D * 4, 0.22), 0.015) * 0.8), "tight")


def _climb(i):
    @own("passive_phase_%d" % (i + 1), (0.19, 0.20, 0.22, 0.24, 0.36)[i], "soft")
    def note(r, f):
        # One note of the scale a hit; the fifth is home again, an octave up, with its chord.
        n = SCALE[i] * 2
        d = 0.24 if i < 4 else 0.4
        if f == 1:
            return room(r, mix(wood(r, n, d), wood(r, n * 1.5, d) * 0.4 if i == 4 else np.zeros(1)), "tight")
        chord = [n, n * 0.75, n * 0.625] if i == 4 else [n]
        x = mix(*[pluck(r, g, d) for g in chord], bows(r, chord, d, [(0, 0), (0.03, 1), (d, 0)]) * 0.7)
        if f == 3:
            x = mix(x, *[at(celesta(r, g * 2, d), 0.02 * k) * 0.8 for k, g in enumerate(chord)])
        return room(r, x, "tight")


for _i in range(5):
    _climb(_i)


@own("q_charge", 1.32, -17.0, 1, (1,))
def tuning(r, f):
    # 1.25 s of a string drawn tight: it climbs an octave and stays there, straining.
    d = 1.4
    c = np.concatenate([glide(1.25, D, D * 2, 1.1), np.full(n_of(d) - n_of(1.25), D * 2)]) * slow(r, d, 8, 0.997, 1.003)
    x = sum(tone(c * q, ph=0.3 * q) / q ** 1.3 for q in range(1, 9))
    peg = mix(*[at(strike(r, "wood", 700 + 40 * i, 0.05, 0.8, 0.5), 0.16 * i) * 0.3 for i in range(8)])
    return room(r, mix(bp(x, 220, 3200) * line(d, (0, 0.15), (1.25, 1), (d, 0)) * 0.5, tone(c * 0.5) * line(d, (0, 0.2), (1.25, 0.5), (d, 0)) * 0.5, peg), "tight")


@own("q", (0.7, 0.8), "cast", 1, (1, 3))
def long_pulse(r, f):
    # The string is let go: the whole chord at once.
    base = mix(smack(r, 0.06, 500, 8000, 0.008) * 1.2, thud(0.35, 175, 55, 0.09) * 1.2, whoosh(r, 0.4, 500, 3000, 0.15) * 0.8)
    if f == 1:
        return room(r, mix(base, wood(r, D, 0.6) * 1.2, wood(r, D * 2, 0.6), pluck(r, D * 0.5, 0.6) * 0.8), "deck")
    return room(r, mix(base, orchestra(r, [D, D * 1.5, D * 2], 0.7, [(0, 0), (0.01, 1), (0.7, 0)]) * 1.3, timpani(r, D / 3, 0.5)), "deck")


@own("q_impact", (0.34, 0.36), "hit", 1, (1, 2))
def struck(r, f):
    x = mix(smack(r, 0.06, 400, 6000, 0.011) * 1.1, thud(0.2, 180, 70, 0.05))
    return room(r, mix(x, wood(r, D * 1.5, 0.3)) if f == 1 else mix(x, pluck(r, D * 0.75, 0.32), pluck(r, D * 1.5, 0.3), pluck(r, D * 1.8, 0.3) * 0.7), "tight")


@own("w", (0.8, 0.85), "cast", 1, (1, 2))
def hold_the_note(r, f):
    return room(r, play(r, f, [D, D * 1.25, D * 1.5, D * 2], 0.9, [(0, 0), (0.12, 1), (0.55, 0.8), (0.9, 0)]), "deck")


@own("e", 0.6, "cast", 1, (1,))
def kick_pulse(r, f):
    # Fork to the floor: a drum, and the note jumps with them.
    base = mix(timpani(r, D / 3, 0.5) * 1.3, smack(r, 0.06, 300, 4500, 0.01), at(whoosh(r, 0.3, 280, 1500, 0.35), 0.04) * 0.7)
    return room(r, mix(base, at(wood(r, D, 0.3), 0.02), at(wood(r, D * 2, 0.3), 0.1), at(pluck(r, D * 0.5, 0.4), 0.02) * 0.7), "deck")


@own("r", (1.25, 1.5), "ult", 1, (2, 3))
def standing_wave(r, f):
    # Two strings slide toward each other; at 0.5 s they meet, and the chord stands.
    hunt = mix(cello(r, [(0, D * 0.7), (0.38, D)], 0.55, [(0, 0), (0.4, 1), (0.55, 0.7)]), cello(r, [(0, D * 1.4), (0.38, D)], 0.55, [(0, 0), (0.4, 0.9), (0.55, 0.7)]))
    d = 0.8 if f == 2 else 1.05
    stand = play(r, f, [D, D * 1.5, D * 2, D * 2.5], d, [(0, 0), (0.015, 1), (d * 0.6, 0.75), (d, 0)])
    return room(r, mix(hunt * 0.8, at(mix(stand * 1.3, timpani(r, D / 4, 0.7) * 1.2, thud(0.4, 130, 46, 0.13), smack(r, 0.06, 400, 7000, 0.01) * 0.7), 0.5)), "hangar", 0.15)


@own("r_hum", 4.02, -18.0, 1, (2,))
def held(r, f):
    # Four seconds on one chord: a new voice comes in every second.
    d = 4.1
    parts = [cello(r, [(0, D * k)], d, [(0, 0), (s, 0), (min(s + 0.35, 3.9), v), (3.95, v * 1.3), (d, 0)] if s > 0 else [(0, 0), (0.15, v), (3.95, v * 1.3), (d, 0)]) for s, k, v in ((0, 0.5, 0.8), (0.9, 0.75, 0.6), (1.9, 1.0, 0.6), (2.9, 1.25, 0.6))]
    return mix(*parts)


@own("r_break", 0.25, "soft", 1, (2,))
def snaps(r, f):
    return room(r, mix(smack(r, 0.03, 900, 8000, 0.004), cello(r, [(0, D), (0.03, D * 0.6)], 0.3, [(0, 1), (0.3, 0)]) * 0.7, pluck(r, D * 0.5, 0.3) * 0.6), "tight")


@own("fall", 1.55, "land", 1, (1,))
def fades(r, f):
    # A string snaps at once; they sink to their knees by 0.9 s, the fork touches the helmet at
    # 0.96 s, and its one note fades until 1.55 s.
    snap = mix(smack(r, 0.04, 700, 9000, 0.005) * 1.2, tone(glide(0.4, D * 4, D * 1.3, 0.5), shape="tri") * decay(0.4, 0.1) * 0.6)
    knees = mix(thud(0.3, 130, 52, 0.08) * 1.1, cloth(r, 0.22, 0.8), strike(r, "wood", 210, 0.15, 0.5, 0.6) * 0.5)
    touch = mix(strike(r, "glass", 900, 0.1, 0.4, 0.1) * 0.4, strike(r, "wood", 520, 0.06, 0.6, 0.4) * 0.4)
    last = tone(np.full(n_of(0.75), D * 1.5)) * line(0.75, (0, 0), (0.12, 0.8), (0.2, 1), (0.75, 0)) * 0.7
    return room(r, mix(snap, at(cloth(r, 0.4, 0.6), 0.25) * 0.6, at(knees, 0.86) * 1.2, at(touch, 0.96), at(last, 0.80), at(wood(r, D * 1.5, 0.5), 0.96) * 0.35), "cave", 0.1)


@sound("skin_cues/maser_music_of_the_spheres_kill", "soft")
def kill(r):
    # Nine planets light up one after another round the screen, and the chord they make stays a moment.
    run = [D * 2 * k for k in (1, 9 / 8, 5 / 4, 3 / 2, 5 / 3, 2, 9 / 4, 5 / 2, 3)]
    x = mix(*[at(celesta(r, f, 0.45), 0.055 + 0.055 * i) * 0.8 for i, f in enumerate(run)])
    return cut(room(r, mix(x, at(bows(r, [D, D * 1.5, D * 2.5], 0.8, [(0, 0), (0.35, 1), (0.8, 0)]), 0.15) * 0.8), "deck"), 1.05, 0.3)
