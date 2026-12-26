"""Wish, Comet's Flagship skin: a music box, then silver bells, then the hooves
of a horse made of starlight. All three play the same few notes."""
from kits.skins._small_heroes import *

each = grows("skins/comet_wish_")
## The wish: a rising line in E flat.
WISH = (622.3, 784.0, 932.3, 1244.5)


def ring(r, form, notes, gap=0.06, d=0.7):
    """The notes on the box or the bells; the horse's bells are farther off."""
    if form == 1:
        return tune(lambda f: box(r, f, d), notes, gap)
    return tune(lambda f: silver(r, f, d + 0.2), notes, gap) * (0.9 if form == 2 else 0.6)


def dustfall(r, d, amp=None):
    """Star dust coming off it."""
    return shimmer(r, d, [2489.0, 3136.0, 3729.3], amp or [(0, 0.8), (d, 0.2)], 26) * 0.35


@each("attack", (0.34, 0.38, 0.42), "attack", (3, 1, 1))
def attack(r, form):
    note = float(r.choice(WISH[:3]))
    kick = at(hoof(r, 1.0, 0.5), 0.02) * 1.2 if form == 3 else thud(0.12, 210, 110, 0.03) * 0.5
    return room(r, mix(ring(r, form, (note, note * 1.5), 0.045, 0.35), whoosh(r, 0.2, 600, 3000, 0.25, 1.6, 0.3) * 0.7, kick), "tight")


@each("q", (0.55, 0.65, 0.7))
def star(r, form):
    run = gallop(r, 0.4, 0.3) * 0.9 if form == 3 else np.zeros(1)
    return room(r, mix(ring(r, form, WISH[1:], 0.045, 0.5), whoosh(r, 0.45, 500, 3000, 0.25, 1.5, 0.4) * 0.8, at(dustfall(r, 0.4), 0.08), run), "deck")


@each("q_impact", (0.38, 0.46), "hit", (2, 1), (1, 3))
def star_hit(r, form):
    return room(r, mix(ring(r, form, (WISH[3], WISH[1]), 0.02, 0.35), thud(0.2, 190, 80, 0.045) * 0.8, shards(r, 0.25, None, 3000, None, 0.4, "glass") * 0.4, hoof(r, 1.1) * (0.8 if form == 3 else 0.0)), "tight")


@each("w", (0.88, 1.0), "cast", 1, (1, 3))
def coma(r, form):
    # The lid opens and light goes round him.
    turn = whoosh(r, 0.8, 300, 1700, 0.45, 1.2, 0.4) * 0.6
    chord = swell(r, 0.9, [311.1, 466.2, 622.3], None, 1400) * 0.5
    trot = at(gallop(r, 0.6, 0.42, [(0, 0.8), (0.6, 0.3)]), 0.05) * 0.8 if form == 3 else np.zeros(1)
    return room(r, mix(ring(r, form, WISH + (1568.0,), 0.085, 0.6), turn, chord, dustfall(r, 0.8), trot), "deck")


@each("e", (0.65, 0.8), "cast", 1, (1, 3))
def tail(r, form):
    # One lash, loudest at 0.18 s, notes tumbling off the end.
    kick = at(mix(hoof(r, 1.2), at(hoof(r, 1.1), 0.06)), 0.14) * 1.1 if form == 3 else np.zeros(1)
    return room(r, mix(whoosh(r, 0.4, 300, 2400, 0.45, 1.3, 0.6) * 1.2, at(ring(r, form, WISH[::-1], 0.04, 0.4), 0.1), at(dustfall(r, 0.4), 0.15), kick), "deck")


@each("r", (1.6, 1.7), "ult", 1, (2, 3))
def long_burn(r, form):
    # The wish goes up the scale and off across the sky.
    d = 1.6
    up = ring(r, form, WISH + (1568.0, 1864.7), 0.1, 0.8)
    rush = whoosh(r, d, 160, 2200, 0.5, 1.0, 0.7) * 1.0
    run = mix(gallop(r, d, 0.30, [(0, 0.8), (0.6, 1.1), (d, 0.4)]) * 1.4, at(neigh(r, 0.65), 0.08) * 0.8) if form == 3 else swell(r, d, [311.1, 466.2, 622.3], None, 1500) * 0.7
    return room(r, mix(up, rush, run, at(burst(r, 0.7, 110, 40, 0.18), 0.1) * 0.6, at(dustfall(r, 1.2), 0.3)), "hangar", 0.17)


@each("r_stun", (0.92, 1.1), "ult_land", 1, (2, 3))
def crash_down(r, form):
    down = mix(burst(r, 0.9, 110, 38, 0.24), strike(r, "glass", 466.2, 0.8, 0.9, 0.6) * 0.6, shards(r, 0.7, None, 2600, None, 0.6, "glass") * 0.5)
    stamp = mix(hoof(r, 1.6), at(hoof(r, 1.5), 0.05)) * 1.2 if form == 3 else np.zeros(1)
    return room(r, mix(down, stamp, at(ring(r, form, (WISH[3], WISH[2], WISH[0]), 0.05, 0.6), 0.03)), "hangar", 0.17)


@each("passive_coma_ready", 0.65, "soft", 1, (1,))
def ready(r, form):
    # The box plays its four notes, softly.
    return room(r, mix(ring(r, 1, WISH, 0.09, 0.5), dustfall(r, 0.6) * 0.6), "deck")


@each("fall", (1.8, 1.85), "land", 1, (1, 3))
def fall(r, form):
    # He folds up like paper by 0.72 s. The tune winds down as the star flutters, and it lies flat at 1.57.
    slow_down = ring(r, form, (932.3, 784.0, 622.3, 466.2), [0.63, 0.84, 1.12, 1.5], 0.6)
    fold = scatter(r, 0.8, 16, lambda q: bp(white(q, 0.07), 1200, 6000) * bell(0.07, 0.35, 1.8) * 1.4, [(0, 0.5), (0.3, 1), (0.8, 0.4)]) * 0.9
    trot = gallop(r, 0.6, 0.45, [(0, 0.7), (0.6, 0.0)]) * 0.8 if form == 3 else np.zeros(1)
    return room(r, mix(slow_down, at(fold, 0.05), at(whoosh(r, 0.5, 700, 2200, 0.4), 0.7) * 0.25, at(whoosh(r, 0.45, 700, 2000, 0.4), 1.08) * 0.2, trot, at(mix(thud(0.25, 170, 85, 0.05) * 0.8, bp(white(r, 0.12), 800, 5000) * bell(0.12, 0.2, 1.5)), 1.55)), "deck")


@each("death", 0.7, "land", 1, (1,))
def stops(r, form):
    # The comb catches on one tooth.
    return room(r, mix(box(r, 622.3, 0.5), at(box(r, 587.3, 0.55), 0.13), strike(r, "wood", 420, 0.12, 0.6, 0.6) * 0.5), "deck")
