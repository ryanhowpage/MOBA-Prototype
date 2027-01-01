"""Ugly Duckling, Flyby's Flagship skin. Form 1 is a duckling: squeaky honks,
wet feet and splashes. Form 2 has the wings: big slow beats over still water.
Form 3 is the swan, and a solo cello plays her."""
from kits.skins._deep_water import cello
from kits.skins._midnight import *
from kits.skins._night import beat
from kits.skins._sea import bubbles, splash

ID = "skins/flyby_ugly_duckling_"
# The cello's line, in G: it climbs all through the kit and comes home when she dies.
G, A, B, D_, E_, G2, B2, D2 = 196.0, 220.0, 246.9, 293.7, 329.6, 392.0, 493.9, 587.3


def honk(r, f=560, d=0.13, crack=1.35):
    """A duckling trying to be loud: reedy, and it breaks upward."""
    n = line(d, (0, f), (d * 0.45, f * 1.06), (d * 0.55, f * crack), (d, f * crack * 0.86)) * slow(r, d, 45, 0.97, 1.03)
    reed = np.tanh(tone(n, shape="saw") * 2.2)
    x = bp(reed, 850, 1700) * 1.1 + bp(reed, 2100, 3300) * 0.7 + bp(reed, 400, 800) * 0.6
    return (x + bp(white(r, d), 1200, 4500) * 0.12) * line(d, (0, 0), (0.012, 1), (d * 0.75, 0.8), (d, 0)) * 0.7


def feet(r, size=1.0):
    """One webbed foot slapped down wet."""
    return mix(smack(r, 0.05, 500 / size, 4800, 0.009), thud(0.12, 230 / size, 110, 0.03) * 0.8, bubbles(r, 0.1, 30, 1200) * 0.5)


def ripple(r, d=0.5, f=520.0):
    """Still water touched once: one round note and the rings after it."""
    return mix(*[at(tone(glide(0.2, f * k, f * k * 1.16, 0.7)) * decay(0.2, 0.05, 0.004) * a, t) for k, a, t in ((1, 0.7, 0), (1.5, 0.35, 0.1), (2.0, 0.2, 0.2)) if t < d])


def wing(r, size=1.5, d=0.3):
    """One beat of a great white wing. You hear the quills whistle."""
    whistle = sweep_filter(white(r, d), line(d, (0, 1500), (d * 0.5, 2300), (d, 1300)) / size ** 0.4, 6.0) * bell(d, 0.45, 1.8) * 0.5
    return mix(beat(r, d, size, 0.6) * 1.1, whistle, thud(d * 0.7, 150 / size ** 0.5, 75, 0.05) * 0.5)


def water(r, f, d=0.5, size=1.0):
    """What the deck says when she lands on it, by form."""
    if f == 1:
        return splash(r, d, size)
    return mix(ripple(r, d) * (0.9 if f == 2 else 0.7), splash(r, d * 0.8, size * 0.8) * (0.45 if f == 2 else 0.3))


@by_form(ID + "attack", "attack", (1, 2, 3))
def attack(r, f):
    k = r.choice([1.0, 1.1225, 0.8909])
    x = [whoosh(r, 0.14, 380, 2000, 0.7, 1.3, 0.4) * 0.8, at(mix(thud(0.2, 190, 80, 0.045), smack(r, 0.04, 450, 5000, 0.008) * 0.8), 0.035)]
    if f == 1:
        x += [at(honk(r, 620 * k, 0.09), 0.01) * 0.6, at(feet(r), 0.03) * 0.7]
    else:
        x.append(wing(r, 1.1, 0.2) * 0.8)
    if f == 3:
        x.append(cello(r, [(0, G2 * k)], 0.28, [(0, 0), (0.03, 1), (0.28, 0)]) * 0.5)
    return cut(room(r, mix(*x), "tight"), 0.32, 0.09)


@sound(ID + "hit", "hit")
def attack_hit(r):
    return cut(room(r, mix(thud(0.2, 185, 80, 0.045) * 0.6, feet(r, 1.0) * 1.2, strike(r, "wood", 480, 0.1, 0.8, 0.8) * 0.6), "tight"), 0.25, 0.08)


@by_form(ID + "q", "cast", (1, 2, 3))
def close_pass(r, f):
    # Gone at once, through them at about 0.2 s, past at 0.33 s.
    d = 0.65
    if f == 1:
        run = mix(*[at(feet(r, 1.0 - 0.03 * i), 0.055 * i) * (0.7 + 0.05 * i) for i in range(6)])
        return cut(room(r, mix(splash(r, 0.4, 0.9) * 0.8, run, at(honk(r, 520, 0.16), 0.1) * 0.8, whoosh(r, 0.4, 420, 2300, 0.45, 1.3, 0.5) * 0.6), "deck"), d, 0.2)
    x = [wing(r, 1.6, 0.32) * 1.2, at(wing(r, 1.3, 0.26), 0.2) * 0.9, whoosh(r, 0.5, 380, 2400, 0.42, 1.4, 0.5) * 0.9, water(r, f, 0.4) * 0.7, at(ripple(r, 0.3, 700), 0.24) * 0.5]
    if f == 3:
        x.append(cello(r, [(0, D_), (0.17, G2)], d, [(0, 0), (0.06, 0.8), (0.25, 1), (d, 0)]) * 0.9)
    return cut(room(r, mix(*x), "deck"), d, 0.2)


@sound(ID + "q_impact", "hit")
def close_pass_hit(r):
    return cut(room(r, mix(thud(0.25, 180, 68, 0.055), smack(r, 0.05, 420, 5200, 0.009) * 0.8, splash(r, 0.3, 0.6) * 0.6), "tight"), 0.36, 0.1)


@by_form(ID + "w", "cast", (1, 2))
def swing(r, f):
    # Round them for 0.6 s, the water turning with her.
    d = 0.64
    swirl = sweep_filter(pink(r, d), 600 + 600 * tt(d) / d + 300 * np.sin(2 * np.pi * tt(d) / 0.3), 1.2) * line(d, (0, 0.3), (0.5, 1), (d, 0)) * 2.0
    x = [swirl, suck(r, 0.55, 200, 1500, 1.8) * 0.5]
    if f == 1:
        x += [at(feet(r), 0.11 * i) * 0.6 for i in range(5)] + [at(honk(r, 540, 0.14), 0.02) * 0.7]
    else:
        x += [at(wing(r, 1.3 + 0.15 * i, 0.24), 0.17 * i) * 0.9 for i in range(3)] + [at(ripple(r, 0.3, 560), 0.3) * 0.5]
    return cut(room(r, mix(*x), "deck", 0.1), 0.72, 0.1)


@by_form(ID + "fling", "cast", (1, 2))
def delta_v(r, f):
    # Three stages at 0, 0.24 and 0.48 s, each surer than the last.
    out = []
    for i in range(3):
        if f == 1:
            one = mix(honk(r, 470 + 90 * i, 0.12 + 0.02 * i) * 0.8, splash(r, 0.3, 0.7 + 0.15 * i) * 0.8, feet(r) * 0.6)
        else:
            one = mix(wing(r, 1.3 + 0.25 * i, 0.3) * 1.2, ripple(r, 0.3, 520 + 130 * i) * 0.6)
        out.append(at(one * (0.65 + 0.18 * i), 0.24 * i))
    d = 0.86
    if f == 2:
        out.append(at(mix(wing(r, 1.4, 0.24) * 0.8, ripple(r, 0.25, 910) * 0.4), 0.64))
    else:
        out.append(at(mix(*[at(feet(r), 0.07 * i) * (1 - 0.13 * i) for i in range(5)]), 0.58) * 0.7)
    return cut(room(r, mix(*out), "deck"), d, 0.25)


@by_form(ID + "e", "cast", (1, 2))
def retroburn(r, f):
    # The pond is thrown at them; feathers close round her by 0.35 s.
    d = 0.74
    x = [splash(r, 0.7, 1.5) * 1.3, whoosh(r, 0.4, 1300, 300, 0.25, 1.0, 0.7) * 0.8, at(cloth(r, 0.25, 0.4), 0.28) * 0.7]
    if f == 1:
        x.append(at(honk(r, 640, 0.18, 0.72), 0.05) * 0.9)
    else:
        x += [wing(r, 1.9, 0.36) * 1.2, at(wing(r, 1.3, 0.3), 0.27) * 0.8, at(ripple(r, 0.3, 440), 0.1) * 0.6]
    return cut(room(r, mix(*x), "deck"), d, 0.25)


@by_form(ID + "r", "ult", (1, 2, 3))
def escape_velocity(r, f):
    # The way in: a run-up over the water, and off.
    d = 0.75
    if f == 1:
        run = mix(*[at(feet(r, 1.2 - 0.05 * i), 0.3 * (1 - (1 - i / 7) ** 1.5)) for i in range(7)])
        return cut(room(r, mix(splash(r, 0.6, 1.3) * 1.1, run * 0.9, at(honk(r, 480, 0.2), 0.03), at(honk(r, 600, 0.16), 0.27) * 0.8), "deck"), d, 0.2)
    x = [water(r, f, 0.6, 1.4), *[at(wing(r, 2.0 - 0.2 * i, 0.32), 0.15 * i) * (1.2 - 0.12 * i) for i in range(3)], whoosh(r, 0.6, 260, 1900, 0.5, 1.2, 0.7) * 0.9]
    if f == 3:
        x.append(cello(r, [(0, G), (0.12, D_), (0.3, B2)], d, [(0, 0), (0.05, 0.9), (0.35, 1), (d, 0)]) * 1.0)
    return cut(room(r, mix(*x), "deck", 0.16), d, 0.25)


@sound(ID + "r_impact", "hit")
def escape_velocity_hit(r):
    return cut(room(r, mix(thud(0.3, 170, 58, 0.07) * 1.1, smack(r, 0.07, 350, 5200, 0.012), splash(r, 0.3, 0.9) * 0.6), "tight"), 0.36, 0.1)


@sound(ID + "passive_assist", "soft")
def assist(r):
    # A sling round them on the water, and one feather comes away.
    return cut(room(r, mix(whoosh(r, 0.4, 360, 2400, 0.5, 1.5, 0.4) * 0.8, wing(r, 1.0, 0.24) * 0.8, at(ripple(r, 0.3, 620), 0.05), at(ripple(r, 0.3, 930), 0.24) * 0.8, splash(r, 0.3, 0.5) * 0.35), "deck"), 0.5, 0.15)


@sound(ID + "passive", "soft")
def passive(r):
    return assist(r)


@sound(ID + "passive_assist_hit", "hit")
def assist_hit(r):
    return cut(room(r, mix(thud(0.32, 165, 56, 0.08) * 1.1, smack(r, 0.07, 380, 5500, 0.012), splash(r, 0.4, 1.0) * 0.9), "deck"), 0.45, 0.14)


@sound(ID + "passive_orbit_loop", "land")
def orbit_loop(r):
    # 0.4 s round them, and the water goes round with her.
    d = 0.42
    turn = mix(*[at(wing(r, 1.2, 0.2), 0.13 * i) * (0.8 + 0.15 * i) for i in range(3)])
    swirl = sweep_filter(pink(r, d), 700 + 500 * np.sin(2 * np.pi * tt(d) / 0.2), 1.2) * line(d, (0, 0.2), (0.36, 1), (d, 0)) * 2.2
    return cut(room(r, mix(turn, swirl, bubbles(r, d, 30, 800) * 0.6, suck(r, 0.4, 200, 1700, 2.0) * 0.6), "deck", 0.1), 0.48, 0.08)


@by_form(ID + "passive_kick", "ult_land", (1, 2, 3))
def kick(r, f):
    d = (0.65, 0.7, 0.95)[f - 1]
    x = [mix(thud(0.45, 160, 52, 0.11) * 1.2, smack(r, 0.08, 350, 7000, 0.014)), splash(r, 0.55, 1.3) * (1.1 if f == 1 else 0.6), at(whoosh(r, 0.55, 2200, 380, 0.1, 1.2, 0.7), 0.02) * 0.9]
    if f == 1:
        x.append(at(honk(r, 700, 0.24, 1.25), 0.02) * 1.1)
    else:
        x += [wing(r, 2.4, 0.42) * 1.4, at(ripple(r, 0.4, 440), 0.05) * 0.6]
    if f == 3:
        # The top of the phrase: two strings at once.
        bow = [(0, 0), (0.02, 1), (0.35, 0.8), (d, 0)]
        x.append(cello(r, [(0, G2), (0.1, D2)], d, bow) * 1.0 + cello(r, [(0, G)], d, bow) * 0.6)
    return cut(room(r, mix(*x), "hangar" if f == 3 else "deck", 0.16), d, 0.28)


@by_form(ID + "passive_kick_land", "ult_land", (1, 3))
def kick_land(r, f):
    d = (0.95, 1.12)[f == 3]
    x = [burst(r, 0.7, 110, 40, 0.17), splash(r, d - 0.1, 2.0) * 1.4, smack(r, 0.09, 280, 5000, 0.017) * 0.8]
    if f == 3:
        x += [at(wing(r, 1.6, 0.4), 0.12) * 0.6, at(ripple(r, 0.6, 440), 0.2) * 0.8, cello(r, [(0, G)], d, [(0, 0), (0.05, 1), (0.5, 0.6), (d, 0)]) * 0.8, at(shimmer(r, 0.7, [G2 * 4, D2 * 4, B2 * 4], [(0, 0.8), (0.7, 0)], 16), 0.1) * 0.35]
    else:
        x += [at(feet(r), 0.3) * 0.4]
    return cut(room(r, mix(*x), "deck", 0.2), d, 0.4)


@sound(ID + "passive_kick_hit", "hit")
def kick_hit(r):
    return cut(room(r, mix(thud(0.3, 150, 54, 0.08) * 1.1, splash(r, 0.35, 1.1) * 0.9, cloth(r, 0.2, 0.8) * 0.6), "tight"), 0.4, 0.12)


# When she has sunk down, when the wings are folded and when her head is under
# one of them (s).
SINKS = 0.55
FOLDS = 0.82
TUCKED = 1.42


@sound(ID + "fall", "land")
def fall(r):
    # Down onto the water, the wings folded in one after the other, and the pond
    # goes still. The cello comes home.
    down_ = mix(splash(r, 0.6, 1.1) * 0.7, thud(0.3, 130, 55, 0.08))
    wings = mix(wing(r, 1.8, 0.4) * 0.8, at(cloth(r, 0.3, 0.6), 0.12), at(wing(r, 1.5, 0.35), 0.2) * 0.6)
    still = mix(ripple(r, 0.5, 440), at(ripple(r, 0.4, 370), 0.14) * 0.6)
    home = cello(r, [(0, D_), (0.4, B), (0.8, A), (1.15, G)], 1.7, [(0, 0), (0.12, 0.9), (0.9, 0.8), (1.2, 1), (1.7, 0)])
    return cut(room(r, mix(wing(r, 2.0, 0.4) * 0.8, at(down_, SINKS), at(wings, FOLDS), at(still, TUCKED - 0.05) * 0.7, home * 0.8), "deck", 0.18), 1.72, 0.2)
