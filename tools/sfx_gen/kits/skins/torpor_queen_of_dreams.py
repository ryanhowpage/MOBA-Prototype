"""Queen Of Dreams, Torpor's Flagship skin. Form 1 is a bedroom at night: a
clock on the table and feathers. Form 2 adds a music box. Form 3 adds a slow
choir and a train a long way off. All of it moves on the same lullaby."""
from kits.skins._midnight import *

ID = "skins/torpor_queen_of_dreams_"
# The lullaby, in A: rocking down, and home again.
SONG = (1318.5, 1108.7, 1318.5, 880.0, 987.8, 740.0)
LOW = (220.0, 277.2, 329.6)


def tick(r, f=900, tock=False):
    """The bedside clock: small, dry and close."""
    k = f * (0.8 if tock else 1.0)
    return mix(strike(r, "wood", k, 0.05, 0.9, 0.3) * 0.9, strike(r, "steel", k * 3.1, 0.05, 0.9, 0.05) * 0.35, bp(white(r, 0.008), 2000, 8000) * decay(0.008, 0.0016, 0.0002))


def ticking(r, times, f=900):
    return mix(*[at(tick(r, f, i % 2 == 1), t) for i, t in enumerate(times)])


def pillow(r, d=0.3, size=1.0):
    """A pillow hit with both hands: air, linen, and what is in it."""
    return mix(bp(pink(r, d), 140 / size, 1100) * decay(d, d * 0.24, 0.004) * 2.6, cloth(r, d * 0.8, 0.9) * 0.9, thud(d, 125 / size, 58, d * 0.22, 1.1) * 0.8)


def down(r, d, amp=None):
    """Feathers settling: hardly there."""
    return sweep_filter(white(r, d), slow(r, d, 5, 1500, 3000), 0.9) * slow(r, d, 24, 0.25, 1.0) * (line(d, *amp) if amp else bell(d, 0.25, 1.1)) * 0.6


def comb(r, f, d=0.7):
    """One tooth of a music box."""
    return mix(strike(r, "steel", f, d, 0.55, 0.16, 0.002) * 0.7, tone(np.full(n_of(d), float(f))) * decay(d, 0.17, 0.0015) * 0.6, tone(np.full(n_of(d), f * 3.0)) * decay(d, 0.05, 0.001) * 0.16)


def box(r, notes, gap=0.11, slowing=1.0):
    t, out = 0.0, []
    for i, f in enumerate(notes):
        out.append(at(comb(r, f), t))
        t += gap * slowing ** i
    return mix(*out)


def train(r, d=1.2, near=0.5):
    """Far off across the fields: two notes of a whistle, and the wheels under them."""
    blow = sum(tone(np.full(n_of(d), f) * slow(r, d, 2, 0.996, 1.004)) * a for f, a in ((370.0, 1), (440.0, 0.8), (554.4, 0.6)))
    air = sweep_filter(white(r, d), np.full(n_of(d), 900.0), 1.4) * 0.35
    wheels = mix(*[at(mix(thud(0.09, 150, 85, 0.02), bp(white(r, 0.04), 300, 1500) * decay(0.04, 0.01)) * (1.0 if i % 2 else 0.7), 0.12 * i + 0.045 * (i % 2)) for i in range(int(d / 0.12))])
    return mix(lp((blow * 0.35 + air) * bell(d, 0.45, 1.1), 1500) * near, cut(mix(wheels, np.zeros(n_of(d + 0.2))), d, 0.01) * 0.35 * near * line(d, (0, 0.3), (d * 0.5, 1), (d, 0)))


def dream(r, d, notes=LOW, amp=None):
    return sung(r, d, [n * 2 for n in notes], amp, late=0.06)


@by_form(ID + "attack", "attack", (1, 2, 3))
def attack(r, f):
    k = r.choice([1.0, 0.8409, 1.1225])
    x = [mix(whoosh(r, 0.16, 380, 1900, 0.4, 1.2, 0.5) * 0.9, pillow(r, 0.14, 0.8) * 0.5, down(r, 0.2) * 0.8, at(tick(r, 1000 * k), 0.01) * 0.8)]
    if f >= 2:
        x.append(at(comb(r, 1318.5 * k, 0.35), 0.015) * 0.8)
    if f == 3:
        x.append(dream(r, 0.35, (329.6 * k, 440.0 * k), [(0, 0), (0.05, 1), (0.35, 0)]) * 0.45)
    return cut(room(r, mix(*x), "tight"), 0.4, 0.1)


@sound(ID + "hit", "hit")
def attack_hit(r):
    return room(r, mix(pillow(r, 0.18, 0.9) * 1.1, tick(r, 760) * 0.6, down(r, 0.2, [(0, 1), (0.2, 0)]) * 0.7), "tight")


@by_form(ID + "q", "cast", (1, 2, 3))
def wingbeat(r, f):
    # Drawn back until 0.05 s, clapped by 0.12 s: the pillow bursts.
    x = [cloth(r, 0.1, 0.6) * 0.5, at(mix(pillow(r, 0.42, 1.2) * 1.4, whoosh(r, 0.5, 130, 1000, 0.18, 0.8, 1.0, 1.3)), 0.045), at(down(r, 0.6), 0.12), at(ticking(r, (0.0, 0.16, 0.32), 900), 0.02) * 0.7]
    if f >= 2:
        x.append(at(box(r, SONG[:3], 0.09), 0.08) * 0.7)
    if f == 3:
        x.append(at(dream(r, 0.8, LOW, [(0, 0), (0.12, 1), (0.8, 0)]), 0.05) * 0.8)
    return cut(room(r, mix(*x), "deck"), 0.8, 0.25)


@sound(ID + "q_impact", "hit")
def wingbeat_hit(r):
    return room(r, mix(pillow(r, 0.26) * 1.2, down(r, 0.3, [(0, 1), (0.3, 0)]) * 0.8, tick(r, 700) * 0.5), "tight")


@by_form(ID + "w", "cast", (1, 2))
def tucked_in(r, f):
    # The quilt goes over, under and round by 0.5 s; the clock carries on.
    wrap = mix(*[at(mix(cloth(r, 0.2, 0.9 + 0.1 * i), whoosh(r, 0.16, 260, 1100, 0.5, 1.2, 0.5) * 0.5), 0.02 + 0.13 * i) for i in range(3)])
    x = [wrap * 1.2, at(pillow(r, 0.22) * 0.8, 0.42), ticking(r, (0.0, 0.22, 0.44, 0.66), 860) * 0.8, at(hum(r, 0.6, 110.0), 0.3) * 0.5]
    if f >= 2:
        x.append(at(box(r, SONG[:4], 0.12), 0.18) * 0.7)
    return cut(room(r, mix(*x), "deck"), 0.85, 0.25)


@sound(ID + "w_mend", "soft")
def good_morning(r):
    return cut(room(r, mix(cloth(r, 0.25, 0.8), box(r, (880.0, 1108.7, 1318.5, 1760.0), 0.09) * 0.8, down(r, 0.5) * 0.7, hum(r, 0.7, 220.0) * 0.5), "deck"), 0.8, 0.25)


@sound(ID + "e")
def drift(r):
    # Up at 0.05 s, floating, and down on something soft at 0.5 s.
    beats = mix(*[at(mix(whoosh(r, 0.2, 140, 760, 0.4, 0.9, 0.8), cloth(r, 0.14, 0.7) * 0.6) * a, t) for t, a in ((0.02, 1.1), (0.19, 0.8), (0.35, 0.7))])
    return cut(room(r, mix(pillow(r, 0.2) * 0.8, beats, down(r, 0.7) * 1.0, ticking(r, (0.0, 0.17, 0.34, 0.51), 940) * 0.6, at(pillow(r, 0.24), 0.5) * 0.9), "deck"), 0.8, 0.2)


@by_form(ID + "r", "ult", (1, 3))
def lights_out(r, f):
    # The clock slows as the room goes dark round it.
    d = 0.88 + 0.07 * f
    x = [whoosh(r, 0.4, 100, 600, 0.45, 0.9, 1.0) * 1.1, breathe(r, 0.8, False) * 0.7, ticking(r, (0.0, 0.14, 0.31, 0.52, 0.78), 820) * 0.9, hum(r, d, 110.0, [(0, 0), (0.5, 1), (d, 0)]) * 1.0, down(r, d) * 0.8]
    if f >= 2:
        x.append(box(r, SONG[:5], 0.13, 1.12) * 0.8)
    if f == 3:
        x.append(dream(r, d, LOW, [(0, 0), (0.6, 1), (d, 0)]) * 1.1)
    return cut(room(r, mix(*x), "cave", 0.18), d + 0.02, 0.35)


@by_form(ID + "r_land", "ult_land", (1, 2, 3))
def snow_of_feathers(r, f):
    # The biggest pillow there is. What comes down with it changes as she does.
    d = (1.15, 1.4, 1.75)[f - 1]
    x = [mix(burst(r, 0.8, 95, 40, 0.2), pillow(r, 0.6, 1.6) * 1.6), down(r, d, [(0, 1), (0.5, 0.8), (d, 0)]) * 1.5, at(ticking(r, [0.24 * i for i in range(int(d / 0.24) - 1)], 780), 0.2) * 0.5, hum(r, d, 110.0, [(0, 0.5), (0.3, 1), (d, 0)]) * 0.8]
    if f >= 2:
        x.append(at(box(r, SONG, 0.17, 1.12), 0.12) * 0.8)
    if f == 3:
        x.append(at(dream(r, d - 0.1, LOW, [(0, 0), (0.4, 1), (d - 0.1, 0)]), 0.05) * 1.0)
        x.append(at(train(r, 1.35, 0.9), 0.4))
    return cut(room(r, mix(*x), "cave", 0.22), d, 0.5)


@by_form(ID + "passive", "soft", (1, 2))
def asleep(r, f):
    # Tick, tock, and a long breath out.
    x = [ticking(r, (0.0, 0.2), 800) * 0.9, at(breathe(r, 0.7), 0.16) * 0.9, pillow(r, 0.2) * 0.5]
    if f >= 2:
        x.append(at(box(r, (1318.5, 1108.7, 880.0), 0.15, 1.15), 0.04) * 0.8)
    return cut(room(r, mix(*x), "deck", 0.2), 0.8, 0.3)


@sound(ID + "wake", "hit")
def wake(r):
    # Up like a shot: the quilt, and the clock knocked over.
    return cut(room(r, mix(thud(0.26, 165, 60, 0.07), pillow(r, 0.25) * 1.2, strike(r, "bell", 1480, 0.3, 0.9, 0.08) * 0.5, at(ticking(r, (0.0, 0.05, 0.12), 1100), 0.02) * 0.9), "tight"), 0.5, 0.15)


# When a window goes dark, when she sinks and when the last dream bursts (s).
WINDOWS = (0.04, 0.23, 0.42, 0.62)
SINKS = 0.95
POPS = 1.53


@sound(ID + "fall", "land")
def fall(r):
    # The clock runs down as the windows go dark. She sinks into her own wings, and
    # one small dream goes up and bursts.
    slowing = ticking(r, (0.0, 0.16, 0.36, 0.62, 0.95), 800)
    dark = mix(*[at(comb(r, f_, 0.6), t) for f_, t in zip((880.0, 740.0, 659.3, 554.4), WINDOWS)])
    sinks = mix(pillow(r, 0.5, 1.3) * 1.3, cloth(r, 0.35, 1.1), at(breathe(r, 0.6), 0.05) * 0.7, at(down(r, 0.6), 0.1) * 0.9)
    pop = mix(tone(glide(0.07, 700, 1500)) * bell(0.07, 0.6, 1.5) * 0.4, at(bp(white(r, 0.03), 900, 5000) * decay(0.03, 0.006) * 0.8, 0.06), at(comb(r, 1760.0, 0.35), 0.06) * 0.4)
    return cut(room(r, mix(slowing * 0.7, dark * 0.45, at(sinks, SINKS), at(pop, POPS - 0.05)), "deck", 0.18), 1.75, 0.15)
