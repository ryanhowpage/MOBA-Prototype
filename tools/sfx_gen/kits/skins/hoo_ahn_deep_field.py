"""Deep Field (Hoo-Ahn). In the back garden it is a zipper and a cardboard
thump, in the observatory a turning dome and a brass click, and at the end a
deep hum and one glass note."""
from kits.skins._engines import *

_forms = forms_of("skins/hoo_ahn_deep_field")


def each(*slot):
    """Hoo-Ahn has two kits, so twice the sounds of most Voyagers: every one
    ends as soon as its room has gone quiet."""
    def add(fn):
        one = lambda r, form: tail_off(fn(r, form), 0.12)
        one.__module__ = fn.__module__
        _forms(*slot)(one)
        return fn
    return add


# The one glass note, and what stands around it.
NOTE = 659.3
AROUND = [329.6, 493.9, NOTE, 987.8]


def zipper(r, d=0.22, up=True, k=1.0):
    """A tent's door."""
    f = glide(d, 1500, 3400) if up else glide(d, 3400, 1500)
    rate = glide(d, 70, 150) if up else glide(d, 150, 70)
    teeth = 0.5 + 0.5 * np.sign(np.sin(2 * np.pi * np.cumsum(rate) / SR))
    return sweep_filter(white(r, d), f, 1.8) * teeth * line(d, (0, 0), (0.02, 1), (d * 0.85, 0.9), (d, 0)) * 1.1 * k


def card(r, k=1.0, f=150):
    """A cardboard tube thumped with a flat hand."""
    return mix(thud(0.22, f * 1.3, f * 0.6, 0.05) * 1.2, strike(r, "wood", f * 1.55, 0.14, 0.35, 0.35) * 0.7, bp(white(r, 0.08), 250, 1400) * decay(0.08, 0.018, 0.001) * 0.9, at(cloth(r, 0.12, 0.6), 0.01) * 0.3) * k


def brass(r, f=980, k=1.0):
    """A telescope's catch: a click with a small clean ring."""
    return mix(strike(r, "bell", f, 0.22, 0.85, 0.18, 0.01), strike(r, "steel", f * 0.6, 0.08, 0.9, 0.15) * 0.6, smack(r, 0.015, 1200, 6000, 0.003) * 0.5) * k


def dome(r, d=0.5, k=1.0):
    """Four tons of copper going round on rollers."""
    roll = lp(pink(r, d), 330) * slow(r, d, 12, 0.5, 1.0) * 1.3
    hum = tone(np.full(n_of(d), 98.0)) * 0.3 + tone(np.full(n_of(d), 147.3)) * 0.2
    ticks = mix(*[at(strike(r, "iron", 420, 0.06, 0.6, 0.2) * 0.3, d * i / 6) for i in range(6)])[:n_of(d)]
    out = (roll + hum) * line(d, (0, 0), (d * 0.2, 1), (d * 0.8, 0.9), (d, 0))
    return mix(out, ticks) * k


def deep(r, d=0.7, k=1.0, amp=None):
    """The hum of a very large mirror listening."""
    x = sum(tone(np.full(n_of(d), f)) * a for f, a in ((61.7, 1.0), (82.4, 0.8), (123.7, 0.6), (164.4, 0.4), (247.6, 0.2)))
    return x * slow(r, d, 4, 0.65, 1.0) * 0.45 * line(d, *(amp or [(0, 0), (d * 0.25, 1), (d * 0.6, 0.7), (d, 0)])) * k


def note(r, f=NOTE, d=0.7, k=1.0):
    return mix(strike(r, "glass", f, d, 0.55, 0.7, 0.001), tone(np.full(n_of(d), f)) * decay(d, d * 0.3, 0.006) * 0.3) * k


def push(r, form, big=1.0):
    """What its barrel does."""
    if form == 1:
        return mix(card(r, 1.1, 150 / big ** 0.5), thud(0.3 * big, 150, 54, 0.06 * big) * 0.8, at(cloth(r, 0.12, 0.7), 0.02) * 0.4)
    if form == 2:
        return mix(thud(0.36 * big, 160, 48, 0.08 * big) * 1.2, strike(r, "bell", 233 / big ** 0.4, 0.4 * big, 0.7, 0.2, 0.012) * 0.6, brass(r, 780, 0.5), smack(r, 0.04, 400, 5000, 0.009) * 0.9)
    return mix(thud(0.42 * big, 150, 38, 0.10 * big) * 1.3, burst(r, 0.5 * big, 92, 30, 0.12 * big) * 0.6, note(r, NOTE, 0.4 * big, 0.45), suck(r, 0.05, 400, 2400, 1.5) * 0.4, smack(r, 0.04, 500, 6000, 0.008) * 0.8)


def spark_(r, form, k=1.0):
    """What lands with it: chalk, a small chime, the glass note."""
    if form == 1:
        return bp(white(r, 0.14), 900, 4200) * decay(0.14, 0.03, 0.002) * 0.7 * k
    return chime(r, [784, 1175] if form == 2 else [NOTE, NOTE * 1.5], 0.04, 0.35, "bell" if form == 2 else "glass") * 0.4 * k


@each("attack", "attack", 1)
def attack(r, form):
    return room(r, mix(push(r, form, 0.62), at(spark_(r, form, 0.6), 0.02)), "tight")


@each("attack_second", "attack", 1)
def attack_cannon(r, form):
    return room(r, mix(push(r, form, 0.9), at(whoosh(r, 0.3, 500, 2400, 0.15, 1.5, 0.2, 1.3), 0.02) * 0.5, at(spark_(r, form, 0.7), 0.05)), "deck", 0.1)


@each("reload", "soft", 1, (1,))
def reload(r, form):
    return room(r, mix(*[at(mix(card(r, 0.3, 190 + 24 * i), brass(r, 784 * [1, 1.125, 1.335][i], 0.7)), 0.14 + 0.24 * i) for i in range(3)]), "tight")


@each("loaded", "soft", 1, (1, 3))
def loaded(r, form):
    return room(r, [lambda: mix(zipper(r, 0.1, True, 0.5), at(card(r, 0.6, 210), 0.08)), lambda: mix(brass(r, 880), at(brass(r, 1175, 0.6), 0.06)), lambda: mix(note(r, NOTE, 0.4, 0.8), brass(r, 1319, 0.3))][form - 1](), "tight")


@each("q", "cast", 1, (1, 3))
def scattershot(r, form):
    grains = scatter(r, 0.35, 50, lambda q: strike(q, ["wood", "bell", "glass"][form - 1], q.uniform(1000, 2400), 0.09, 0.7, 0.2), [(0, 1), (0.35, 0)])
    extra = deep(r, 0.45, 0.8) if form == 3 else np.zeros(1)
    return room(r, mix(push(r, form, 1.0), at(grains, 0.03) * (0.4 if form < 3 else 0.5), at(spark_(r, form), 0.04), extra), "deck", 0.1)


@each("q_impact", "hit", 1, (1,))
def scattershot_hit(r, form):
    return room(r, mix(thud(0.18, 165, 74, 0.04), strike(r, "wood" if form == 1 else "stone", 330, 0.12, 0.8, 0.5) * 0.8, spark_(r, form, 0.9), smack(r, 0.03, 500, 5000, 0.007) * 0.8), "tight")


@each("e", "cast", 1, (3,))
def keep_walking(r, form):
    # The sky's machinery starts up around it.
    start = [lambda: mix(zipper(r, 0.2, True, 0.7), at(card(r, 0.8), 0.17)), lambda: mix(dome(r, 0.4), at(brass(r, 740), 0.05), at(brass(r, 880), 0.18)), lambda: mix(deep(r, 0.6), at(note(r, NOTE / 2, 0.5, 0.7), 0.05), at(note(r, NOTE * 0.75, 0.5, 0.5), 0.2))][form - 1]()
    feet = [at(thud(0.2, 130 - 8 * i, 56, 0.045) * 0.9, t) for i, t in enumerate((0.16, 0.3, 0.44))]
    return room(r, mix(start, *feet), "deck", 0.1)


@each("walk_shot", "hit", 1, (1,))
def walk_shot(r, form):
    return room(r, mix(push(r, form, 0.42), spark_(r, form, 0.4)), "tight")


@each("r", "ult", 1, (3,))
def leap(r, form):
    lift = suck(r, 0.42, 120, 1500, 1.4) * 0.6
    over = [lambda: zipper(r, 0.3, True, 0.4), lambda: dome(r, 0.5, 0.8), lambda: deep(r, 0.7, 1.1)][form - 1]()
    return room(r, mix(push(r, form, 1.25), at(lift, 0.05), at(over, 0.06), at(chime(r, AROUND[:2 + form], 0.09, 0.4, "glass" if form == 3 else "bell"), 0.12) * (0.14 + 0.07 * form)), "hangar", 0.1)


@each("slam", "ult_land", 1, (1, 3))
def slam(r, form):
    # The floor opens on the night three times, each ring a step up the chord.
    rings = [at(mix(burst(r, 0.45, 96 - 10 * i, 32, 0.12) * (0.8 - 0.18 * i), note(r, AROUND[i + (1 if form == 3 else 0)], 0.6, 0.16 + 0.07 * form)), 0.075 * i) for i in range(3)]
    return room(r, mix(push(r, form, 1.3), boom(r, 0.7 + 0.1 * form, 88, 28, 0.2 + 0.04 * form), rubble(r, 0.35, 460) * 0.4, *rings, deep(r, 0.8, 0.9) if form == 3 else np.zeros(1)), "hangar", 0.12)


@each("w", "cast", 1, (1,))
def undo(r, form):
    return room(r, mix(zipper(r, 0.12, True, 0.6), cloth(r, 0.15, 0.6) * 0.5) if form == 1 else mix(brass(r, 660), at(brass(r, 880, 0.6), 0.07)), "tight")


@each("unfold", "cast", 1)
def unfold(r, form):
    # 0.75 s in every form: open at 0.1, out at 0.4, home at 0.7.
    way = [lambda: mix(zipper(r, 0.42, True), at(cloth(r, 0.25, 1.0), 0.3) * 0.7, at(card(r, 0.6, 190), 0.5), at(card(r, 1.0, 140), 0.7)),
           lambda: mix(dome(r, 0.7, 1.2), at(brass(r, 700, 0.6), 0.36), at(mix(brass(r, 523), thud(0.25, 130, 52, 0.06)), 0.7)),
           lambda: mix(deep(r, 1.0, 1.1, [(0, 0), (0.7, 1), (1.0, 0)]), *[at(strike(r, "glass", 1319 * 1.06 ** i, 0.12, 0.5, 0.25) * 0.25, 0.08 * i) for i in range(6)], at(mix(note(r, NOTE, 0.6), thud(0.3, 110, 42, 0.08)), 0.68))][form - 1]()
    return room(r, way, "deck", 0.1)


@each("fold", "cast", 1, (1, 2))
def fold(r, form):
    way = [lambda: mix(zipper(r, 0.4, False), at(cloth(r, 0.2, 0.9), 0.2) * 0.6, at(card(r, 0.9, 170), 0.66)),
           lambda: mix(dome(r, 0.62, 1.1), at(mix(brass(r, 587), strike(r, "iron", 180, 0.3, 0.8, 0.3) * 0.7, thud(0.22, 120, 54, 0.05)), 0.66)),
           lambda: mix(deep(r, 0.8, 1.0, [(0, 1), (0.6, 0.5), (0.8, 0)]), *[at(strike(r, "glass", 1870 / 1.06 ** i, 0.12, 0.5, 0.25) * 0.22, 0.08 * i) for i in range(6)], at(mix(note(r, NOTE / 2, 0.4, 0.7), thud(0.24, 116, 46, 0.06)), 0.66))][form - 1]()
    return room(r, way, "deck", 0.1)


@each("cq", "cast", 1, (1,))
def aim(r, form):
    # One thin note that finds its pitch, and stops.
    d = 0.5
    f = glide(d, NOTE * 0.75, NOTE * 1.5, 1.8)
    env = line(d, (0, 0), (0.1, 0.4), (0.46, 1), (d, 0))
    x = mix((tone(f, d) * 0.45 + tone(f * 1.5, d) * 0.12) * env, sweep_filter(white(r, d), glide(d, 700, 3800), 3.0) * env * 0.35)
    return room(r, mix(x, deep(r, d, 0.9, [(0, 0), (0.45, 1), (d, 0)]) if form == 3 else mix(brass(r, 740, 0.4), at(brass(r, 880, 0.4), 0.2))), "tight", 0.08)


@each("fire", "ult", 1, (3,))
def starlight(r, form):
    # All the light it left on the way here, at once.
    line_ = whoosh(r, 0.55, 500, 3200, 0.08, 1.6, 0.3, 1.1)
    return room(r, mix(smack(r, 0.05, 900, 7500, 0.008) * 1.4, push(r, form, 1.45), at(line_, 0.01) * 0.9, at(note(r, NOTE, 0.8, 0.25 + 0.15 * form), 0.02), at(note(r, NOTE * 1.5, 0.6, 0.10 * form), 0.05), deep(r, 0.7, 0.9) if form == 3 else np.zeros(1)), "hangar", 0.12)


@each("cq_impact", "hit", 1, (1,))
def reached(r, form):
    return room(r, mix(thud(0.32, 165, 48, 0.08) * 1.2, smack(r, 0.06, 500, 6500, 0.011), note(r, NOTE, 0.5, 0.3 + 0.1 * form), shards(r, 0.25, 40, 1700, [(0, 1), (0.25, 0)], 0.4, "glass") * 0.4), "deck", 0.1)


@each("execute", "land", 1, (1,))
def one_more(r, form):
    # One more star: a breath up, and it is lit.
    return room(r, mix(suck(r, 0.24, 200, 2000, 1.6) * 0.5, at(note(r, NOTE, 0.6, 0.9), 0.2), at(note(r, NOTE * 1.5, 0.5, 0.5), 0.3), at(swell(r, 0.6, AROUND[:3], None, 1400), 0.15) * 0.5), "hangar", 0.12)


@each("ce", "cast", 1, (1,))
def sights(r, form):
    slide = mix(*[at(brass(r, 700 * 1.1 ** i, 0.5), 0.07 * i) for i in range(4)])
    return room(r, mix(slide, bp(white(r, 0.3), 900, 2600) * bell(0.3, 0.6, 1.5) * 0.2, at(note(r, NOTE * (1 if form == 1 else 1.5), 0.6, 0.7), 0.32)), "deck", 0.1)


@each("cr", "ult", 1, (1,))
def no_retreat(r, form):
    feet = [at(mix(thud(0.26, 132 - 6 * i, 48, 0.06), strike(r, "stone", 210 - 10 * i, 0.16, 0.8, 0.8) * 0.6), t) for i, t in enumerate((0.07, 0.15, 0.24, 0.34))]
    sky = swell(r, 1.0, AROUND[:3], [(0, 0), (0.35, 1), (1.0, 0)], 1300) * (0.4 + 0.08 * form)
    return room(r, mix(*feet, at(boom(r, 0.6, 84, 30, 0.2), 0.34) * 0.8, at(sky, 0.2), at(note(r, NOTE, 0.7, 0.45), 0.44), deep(r, 1.1, 0.8) if form == 3 else np.zeros(1)), "hangar", 0.1)


@each("pull_up", "soft", 1, (1,))
def pull_up(r, form):
    return room(r, mix(brass(r, 660, 0.6), at(brass(r, 523, 0.6), 0.08), rubble(r, 0.25, 440) * 0.4, at(thud(0.2, 130, 58, 0.045), 0.26)), "tight")


@each("death", "land", 1, (1,))
def out(r, form):
    # Stars going out, one by one.
    return room(r, mix(thud(0.24, 140, 56, 0.05) * 0.9, *[at(note(r, NOTE * 1.5 / 1.122 ** (2 * i), 0.3, 0.6 - 0.06 * i), 0.06 + 0.17 * i) for i in range(4)]), "deck", 0.1)


@each("fall", "land", 1, (1,))
def fall(r, form):
    # The barrel is down at 0.7 s. At 1.5 it is morning.
    down = mix(card(r, 0.9, 120), thud(0.35, 116, 40, 0.09) * 1.2, brass(r, 392, 0.4))
    return room(r, mix(at(groan(r, 0.5, glide(0.5, 90, 50), 0.6, [(0, 0), (0.2, 1), (0.5, 0)], (260, 600, 1200)) * 0.5, 0.12), at(down, 0.68), at(swell(r, 0.45, AROUND[:3], [(0, 0), (0.25, 1), (0.45, 0)], 1500), 1.0) * 0.45), "deck", 0.1)


@sound("skin_cues/hoo_ahn_deep_field_kill", "soft")
def kill(r):
    # A new star is lit.
    return room(r, tail_off(mix(deep(r, 0.5, 0.8), at(note(r, NOTE, 0.8), 0.08), at(note(r, NOTE * 1.5, 0.7, 0.5), 0.17))), "deck", 0.12)
