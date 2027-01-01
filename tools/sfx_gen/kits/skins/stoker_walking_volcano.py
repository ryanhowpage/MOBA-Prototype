"""Walking Volcano (Stoker's Flagship): the first form is stone grinding on stone,
the second has a rumble under it, and the third is the whole mountain, roaring
with pebbles running down its sides."""
from kits.skins._engines import *

each = forms_of("skins/stoker_walking_volcano")

SIZE = {1: 0.8, 2: 1.15, 3: 1.7}


def grind(r, d, f=1.0, amp=None):
    """One heavy stone dragged over another: it catches, slips and catches."""
    x = bp(pink(r, d), 130 / f, 760 / f) * slow(r, d, 24, 0.25, 1.0) * 1.7 + bp(white(r, d), 1100, 4200) * slow(r, d, 38, 0.0, 1.0) ** 2 * 0.35
    x = x + groan(r, d, glide(d, 62 / f, 48 / f), 0.95, None, (150, 380, 820)) * 0.4
    return x * line(d, *(amp or [(0, 0), (0.05, 1), (d * 0.6, 0.7), (d, 0)]))


def rumble(r, d, size=1.0, amp=None):
    """The mountain's own voice: too low for a note, felt more than heard."""
    x = lp(pink(r, d), 150) * slow(r, d, 9, 0.45, 1.0) * 3.0 + bp(pink(r, d), 150, 420) * slow(r, d, 13, 0.2, 1.0) * 1.2
    return drive(x * size, 1.5) * line(d, *(amp or [(0, 0), (0.12, 1), (d * 0.5, 0.8), (d, 0)]))


def pebbles(r, d, rate=40):
    return cut(scatter(r, d, [(0, rate), (d, rate * 0.15)], lambda q: strike(q, "stone", q.uniform(560, 1700), 0.06, 0.9, 0.9), [(0, 1), (d, 0.3)], 0.5), d + 0.04) * 0.6


def erupt(r, d, form):
    """What comes out of the mouth: nothing yet, a breath, a roar."""
    if form == 1:
        return grind(r, d, 1.0) * 0.6
    return mix(fire(r, d, 0.6 * form, [(0, 0), (0.08, 1), (d * 0.5, 0.6), (d, 0)], 0.9), rumble(r, d, 0.35 * form))


@each("attack", "attack", 2, (1, 3))
def attack(r, form):
    return room(r, mix(whoosh(r, 0.2, 150, 700, 0.5) * 0.6, at(rock(r, SIZE[form], 230 * r.uniform(0.95, 1.05)), 0.05), at(pebbles(r, 0.18, 45), 0.08) * 0.5), "tight")


@each("q", "cast", 1, (1, 2))
def shovel_load(r, form):
    # Rock dragged up out of the pile; it is ready at 0.2 s.
    return room(r, mix(grind(r, 0.32, 1.0, [(0, 0.3), (0.18, 1), (0.32, 0)]), at(rock(r, 0.7 * SIZE[form], 210), 0.2) * 0.9, at(erupt(r, 0.55, form), 0.2), at(split(r, 0.2, 520), 0.05) * 0.35), "deck")


@each("swing", "land", 1)
def loaded_swing(r, form):
    # The arc comes round and columns shoot up behind it, one after another.
    cols = mix(*[at(rock(r, SIZE[form] * 0.8, r.uniform(150, 260)), 0.05 + 0.035 * i) * (0.9 - 0.1 * i) for i in range(4)])
    return room(r, mix(whoosh(r, 0.4, 110, 720, 0.35, 0.9, 0.9), cols, erupt(r, 0.6, form) * 0.9, at(pebbles(r, 0.4, 40 + 15 * form), 0.15) * 0.6), "deck")


@each("q_impact", "hit", 1, (1, 3))
def shovel_hit(r, form):
    return room(r, mix(rock(r, SIZE[form], 200), split(r, 0.12, 640) * 0.5, *([ignite(r, 0.25, 0.8) * 0.7] if form == 3 else [])), "tight")


@each("w", "cast", 1, (1, 2))
def scatter_coals(r, form):
    # A shovelful of columns thrown at 0.1 s; they stamp into the floor and it cracks.
    lands = mix(*[at(rock(r, 0.5 * SIZE[form], r.uniform(260, 420)), t) * a for t, a in ((0.24, 0.9), (0.30, 0.7), (0.37, 0.8), (0.46, 0.5))])
    return room(r, mix(at(whoosh(r, 0.3, 180, 950, 0.4), 0.04) * 0.8, grind(r, 0.14) * 0.6, lands, at(split(r, 0.3, 480), 0.28) * 0.6, at(erupt(r, 0.7, form), 0.26) * 0.7), "deck")


@each("w_impact", "soft", 1, (1,))
def coals_burn(r, form):
    return room(r, mix(rock(r, 0.5, 380) * 0.8, pebbles(r, 0.16, 50) * 0.7), "tight")


@each("e", "cast", 1, (1, 3))
def full_steam(r, form):
    # The mountain breathes out: a long vent, and stone letting go of stone.
    d = 0.7 + 0.1 * form
    vent = gas(r, d, glide(d, 900 + 300 * form, 2600), 0.7, [(0, 0), (0.06, 1), (0.35, 0.7), (d, 0)], 0.6)
    return room(r, mix(grind(r, 0.25, 1.2) * 0.7, at(vent, 0.06), rumble(r, d, 0.35 * SIZE[form]) * 0.7, at(pebbles(r, 0.35, 40), 0.3) * 0.5), "deck")


@each("r", "ult")
def burn_the_pile(r, form):
    # Columns grind up round him; at 0.45 s the ground gives: a crack, a rumble, then the full roar.
    d = 0.7 + 0.3 * form
    rise = mix(grind(r, 0.5, 1.5, [(0, 0.2), (0.42, 1), (0.5, 0)]), *[at(rock(r, 0.7 * SIZE[form], r.uniform(130, 200)), 0.09 * i) * 0.5 for i in range(4)])
    blow = mix(rock(r, SIZE[form] * 1.3, 120) * 1.2, split(r, 0.35, 400, 1.3) * 0.7, rumble(r, d, 0.8 * SIZE[form]), at(pebbles(r, 0.9, 25 + 20 * form), 0.35) * 0.7)
    more = [] if form == 1 else [burst(r, 0.9 + 0.2 * form, 100, 32, 0.2 + 0.04 * form), erupt(r, d, form) * (0.6 + 0.35 * form)]
    if form == 3:
        more.append(at(river(r, 0.9, None, 1.5), 0.2) * 0.7)
    return room(r, mix(rise, at(mix(blow, *more), 0.45)), "hangar", 0.15)


@each("coal", "soft", 2, (1,))
def coal_gain(r, form):
    return room(r, mix(rock(r, 0.4, 420 * r.uniform(0.92, 1.1)) * 0.8, at(pebbles(r, 0.15, 40), 0.05), at(rock(r, 0.3, 560), 0.12) * 0.6), "tight")


@each("fall", "land", 1, (1,))
def fall(r, form):
    # He stiffens in mid step (0.3 s), then breaks off in columns: 0.62, 0.95 and 1.2 s, and the last of it slides.
    s = SIZE[form]
    stiff = grind(r, 0.45, 1.3, [(0, 0.3), (0.35, 1), (0.45, 0)])
    down = mix(*[at(mix(rock(r, s * k, f0), split(r, 0.12, 560) * 0.4), t) * a for t, k, f0, a in ((0.62, 0.8, 210, 0.7), (0.95, 1.0, 170, 0.85), (1.2, 1.4, 130, 1.1))])
    out = rumble(r, 1.3, 0.8, [(0, 0.8), (0.5, 0.5), (1.3, 0)]) * 0.35
    return room(r, mix(stiff, down, at(pebbles(r, 0.5, 55), 1.22), out), "deck")


@sound("skin_cues/stoker_walking_volcano_kill", "soft")
def kill(r):
    # The crust closes: a crack, a low thump, a few pebbles.
    return room(r, mix(split(r, 0.18, 520) * 0.7, at(rock(r, 1.6, 130), 0.12), at(pebbles(r, 0.4, 35), 0.2) * 0.6), "deck", 0.12)
