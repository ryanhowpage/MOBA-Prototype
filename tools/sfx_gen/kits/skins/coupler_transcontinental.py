"""Transcontinental (Coupler): an engine crossing a whole continent. Pistons
that speed up and a whistle in three notes. The first form is a small switcher,
the second the express, the third the golden engine with the full whistle."""
from kits.coupler import chuff, knuckle, spring
from kits.skins._engines import *

each = forms_of("skins/coupler_transcontinental")

## The three notes, low to high; the first form's whistle has only the first of them, the second two.
NOTES = (392.0, 493.9, 587.3)
SIZE = {1: 0.85, 2: 1.05, 3: 1.3}


def whistle(r, d, notes, amp=None):
    """Steam over brass pipes: the notes come in one on top of the other."""
    x = np.zeros(n_of(d))
    for i, f in enumerate(notes):
        t0 = min(0.09 * i, d * 0.4)
        k = line(d, (0, 0), (t0, 0), (t0 + 0.04, 1), (d, 1))
        g = f * line(d, (0, 0.93), (t0 + 0.06, 1.0), (d * 0.8, 1.0), (d, 0.96)) * slow(r, d, 6, 0.996, 1.004)
        x += (tone(g, ph=r.uniform(0, 6)) + 0.45 * tone(g * 2.0) + 0.22 * tone(g * 3.01) + bp(white(r, d), f * 0.9, f * 3.2) * 0.5) * k
    return (x / len(notes) ** 0.6 + hp(white(r, d), 3000) * 0.14) * line(d, *(amp or [(0, 0), (0.03, 1), (d * 0.7, 0.85), (d, 0)])) * 0.5


def pistons(r, d, first, last, size=1.0, amp=None):
    """Beats of the exhaust, `first` seconds apart at the start and `last` at the end, the rods clanking between."""
    t, i, out = 0.0, 0, [np.zeros(n_of(d))]
    while t < d - 0.08:
        out.append(at(mix(chuff(r, size) * (1.0 if i % 2 == 0 else 0.75), at(strike(r, "iron", 420 / size, 0.07, 0.8, 0.12), 0.03) * 0.35), t))
        t += first + (last - first) * t / d
        i += 1
    return mix(*out)[:n_of(d)] * line(d, *(amp or [(0, 1), (d * 0.8, 1), (d, 0)]))


@each("attack", "attack", 2)
def attack(r, form):
    # One stroke of the piston drives the claw home.
    s = SIZE[form]
    return room(r, mix(whoosh(r, 0.13, 110, 480, 0.8, 1.0, 0.8) * 0.6, chuff(r, 1.1 * s) * 0.9, at(knuckle(r, 0.8 * s, 0.32), 0.01), *([at(strike(r, "bell", 784, 0.35, 0.6, 0.2), 0.055) * 0.3] if form == 3 else [])), "deck")


@each("q")
def hitch_chain(r, form):
    # The claw goes out on three quick strokes at 0.04 s, the chain running after it.
    pay = chain(r, 0.5, [(0, 40), (0.2, 85), (0.5, 20)], 1900 - 200 * form, 1.2, [(0, 0.4), (0.12, 1), (0.5, 0.1)])
    toot = whistle(r, 0.3, NOTES[:form], [(0, 0), (0.02, 1), (0.18, 0.7), (0.3, 0)])
    return room(r, mix(pistons(r, 0.34, 0.11, 0.07, SIZE[form]), at(whoosh(r, 0.42, 170, 900, 0.3, 1.0, 0.7), 0.03), at(pay, 0.05) * 0.8, at(toot, 0.03) * (0.25 + 0.12 * form)), "deck")


@each("q_impact", "hit", 1, (1, 3))
def hitched(r, form):
    return room(r, mix(knuckle(r, SIZE[form], 0.5), at(chain(r, 0.26, [(0, 70), (0.26, 8)], 1700, 1.2), 0.05) * 0.6, at(chuff(r), 0.05) * 0.5), "deck")


@each("w")
def buffer(r, form):
    # Steam out of both sides, then the buffers slam out one after the other.
    stops = mix(*[at(mix(strike(r, "iron", (190 + 24 * i) / SIZE[form], 0.4, 0.8, 0.35), thud(0.22, 145, 52, 0.06), smack(r, 0.04, 500, 4000, 0.008) * 0.6), 0.05 + 0.034 * i) * (0.7 + 0.1 * i) for i in range(2 + form)])
    return room(r, mix(gas(r, 0.5, 1900, 0.7, [(0, 0.2), (0.03, 1), (0.25, 0.4), (0.5, 0)], 0.2) * 0.9, stops, at(spring(r, 96 / SIZE[form], 0.5), 0.07) * 0.9), "deck")


@each("e")
def drawbar(r, form):
    # Two hard beats forward, then the haul at 0.12 s with the wheels slipping under it.
    s = SIZE[form]
    slip = pistons(r, 0.4, 0.05, 0.1, 0.75 * s, [(0, 1), (0.4, 0)])
    haul = mix(chain(r, 0.36, [(0, 90), (0.36, 15)], 1500, 1.5, [(0, 1), (0.36, 0.1)]), groan(r, 0.35, glide(0.35, 44, 88), 0.6, None, (170, 390, 860)) * 0.7)
    return room(r, mix(chuff(r, 1.3 * s) * 1.1, at(chuff(r, 1.2 * s), 0.07) * 0.9, at(slip, 0.13) * 0.7, at(mix(haul, knuckle(r, 1.05 * s, 0.6)), 0.12) * 0.9), "deck")


@each("e_impact", "hit", 1, (1,))
def drawbar_hit(r, form):
    return room(r, mix(knuckle(r, 1.1 * SIZE[form], 0.5), spring(r, 104, 0.32) * 0.5, thud(0.3, 140, 46, 0.085)), "deck")


@each("r", "ult", 1, (2, 3))
def last_train(r, form):
    # The whistle in three notes, and the pistons get faster and faster. The stop is the next sound's.
    d = 1.5
    blow = whistle(r, 0.95 + 0.1 * (form - 2), NOTES if form == 3 else NOTES[:2])
    run = pistons(r, d, 0.17, 0.062, 1.2 if form == 2 else 1.4, [(0, 0.7), (0.9, 1), (1.2, 0.8), (d, 0)])
    roll = bp(pink(r, d), 90, 700) * slow(r, d, 16, 0.5, 1.0) * line(d, (0, 0.5), (1.0, 1.4), (d, 0))
    return room(r, mix(blow * 1.5, run, roll), "hangar", 0.15)


@each("r_stun", "land", 1, (2, 3))
def end_of_the_line(r, form):
    # The wheels lock and shriek, and everyone he hauled runs up against the buffers.
    b = 0.5
    brake = sum(tone(np.full(n_of(b), f) * slow(r, b, 9, 0.99, 1.01), shape="saw") for f in (1180, 1760, 2330)) * slow(r, b, 40, 0.3, 1.0) * line(b, (0, 0), (0.05, 1), (b, 0)) * 0.09
    return room(r, mix(brake, burst(r, 0.8, 112, 36, 0.2), knuckle(r, 1.2 if form == 2 else 1.4, 0.8) * 1.1, at(gas(r, 0.5, 1800, 0.7, [(0, 1), (0.5, 0)]), 0.08) * 0.5, at(spring(r, 78, 0.5), 0.05) * 0.7), "hangar", 0.15)


@each("passive_slack", "soft", 1, (1,))
def slack(r, form):
    return room(r, mix(chain(r, 0.18, [(0, 80), (0.18, 30)], 1800, 1.0) * 0.8, at(knuckle(r, 0.7, 0.3), 0.06) * 0.9, at(chuff(r, 0.7), 0.07) * 0.5), "tight")


@each("passive_ram", "hit", 1, (1,))
def ram(r, form):
    return room(r, mix(pistons(r, 0.3, 0.09, 0.07, 1.1) * 0.7, knuckle(r, 1.25, 0.6) * 1.1, at(spring(r, 104, 0.4), 0.05) * 0.6), "deck")


@each("fall", "land", 1, (2,))
def fall(r, form):
    # The wheels lock and shriek, he slides to 0.66 s and jerks to a stop by 0.77 s, sinks with a sigh
    # until 1.36 s, and the lantern squeaks to a rest at 1.55 s.
    b = 0.7
    shriek = sum(tone(np.full(n_of(b), f) * slow(r, b, 9, 0.985, 1.015), shape="saw") for f in (920, 1390, 1840)) * slow(r, b, 40, 0.3, 1.0) * line(b, (0, 0), (0.05, 1), (0.5, 0.6), (b, 0)) * 0.08
    slide = scatter(r, 0.66, 70, lambda q: strike(q, "plate", q.uniform(420, 1300), 0.05, 0.9, 0.25), [(0, 1), (0.66, 0.4)], 0.5) * 0.5
    sigh = gas(r, 0.62, line(0.62, (0, 2300), (0.62, 800)), 0.7, [(0, 0.3), (0.06, 1), (0.62, 0)])
    lamp = lambda f: tone(glide(0.09, f, f * 1.25)) * bell(0.09, 0.5) * 0.16
    return room(r, mix(knuckle(r, 0.8, 0.4) * 0.5, shriek, slide, at(mix(knuckle(r, 1.0, 0.5), chuff(r, 1.2) * 0.7), 0.7) * 1.1, at(sigh, 0.78) * 0.6,
                       at(mix(strike(r, "plate", 260, 0.3, 0.7, 0.4), thud(0.35, 115, 48, 0.09) * 0.6), 1.32) * 0.9, at(lamp(1450), 1.17), at(lamp(1380), 1.38) * 0.8, at(lamp(1320), 1.53) * 0.6), "deck")


@sound("skin_cues/coupler_transcontinental_kill", "soft")
def kill(r):
    # The whistle, once, in three notes.
    return room(r, whistle(r, 0.6, NOTES, [(0, 0), (0.03, 1), (0.42, 0.8), (0.6, 0)]), "deck", 0.12)
