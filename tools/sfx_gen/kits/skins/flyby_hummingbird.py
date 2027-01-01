"""Hummingbird, Flyby's Deep Space skin: a soft buzz of wings in place of any
engine, quick bright chirps, and one small string plucked for each pass."""
from build import sound
from studio import *
from kits.skins._desert import pluck
from kits.skins._wild import bird, wings

NAME = "skins/flyby_hummingbird_"
# Her strings, in D: every pass plucks the next one up.
STRINGS = (587.3, 740.0, 880.0, 1174.7, 1480.0)
BUZZ = 96.0


def buzz(r, d, f=BUZZ, amp=None):
    """Her wings: a round, furry hum, softer than any insect's."""
    f = f if not np.isscalar(f) else np.full(n_of(d), float(f))
    low = sum(tone(f * k * slow(r, d, 9, 0.985, 1.015), ph=r.uniform(0, 6)) * a for k, a in ((1, 0.5), (2, 1.0), (3, 0.75), (4, 0.4), (6, 0.2)))
    air = bp(pink(r, d), 350, 2400) * (0.35 + 0.65 * np.maximum(0, tone(f))) * 1.5
    env = line(d, *(amp or [(0, 0), (d * 0.25, 1), (d, 0)]))
    return mix(low * 0.34 * env, air * env, wings(r, d, f * 1.5, amp, 0.5) * 0.25)


def tsip(r, up=1.0, notes=2):
    """Quick bright chirps, one after another."""
    song = [(4100 * up, 5600 * up), (5300 * up, 4300 * up), (4600 * up, 6100 * up)][:notes]
    return bird(r, song, 0.055, 0.07) * 0.55


def string(r, i, d=0.45, hard=0.65):
    f = STRINGS[i % len(STRINGS)]
    return mix(pluck(r, f, d, hard, 0.2), pluck(r, f / 2, d, hard, 0.16) * 0.45)


def drops(r, d, rate=16, amp=None):
    """Nectar: heavy little drops that ring as they part."""
    def one(q):
        f = q.uniform(900, 2100)
        return tone(glide(0.08, f * 0.8, f * 1.25, 0.6)) * decay(0.08, 0.02, 0.002) * 0.7
    return scatter(r, d, rate, one, amp or [(0, 1), (d, 0.2)], 0.4)


def bloom(r, d=0.35, size=1.0):
    """A blossom thrown open: petals slapping back, and a puff of air."""
    leaves = scatter(r, d * 0.6, [(0, 70), (d * 0.6, 12)], lambda q: bp(white(q, 0.02), 900, 4200) * bell(0.02, 0.25, 1.4) * 1.5, None, 0.5)
    return mix(whoosh(r, d, 240 / size, 1500, 0.3, 1.0, 0.9) * 1.1, leaves * 0.8, thud(0.2, 180 / size, 82, 0.05) * 0.8)


def peck(r, size=1.0):
    """The bill, in and out: a small hard tap with a body behind it."""
    return mix(strike(r, "wood", 520 / size, 0.12, 0.9, 1.0), smack(r, 0.05, 420, 5200, 0.008) * 0.8, thud(0.2, 210 / size, 88, 0.045) * 0.95)


@sound(NAME + "attack", "attack", 2)
def attack(r):
    k = r.uniform(0.96, 1.05)
    return cut(room(r, mix(buzz(r, 0.2, BUZZ * 1.2 * k, [(0, 0.3), (0.03, 1), (0.2, 0)]) * 0.9, whoosh(r, 0.12, 700, 2800, 0.5, 1.4, 0.3) * 0.7, at(peck(r), 0.035) * 0.8, at(tsip(r, k, 1), 0.02) * 0.4), "tight"), 0.3, 0.08)


@sound(NAME + "hit", "hit")
def attack_hit(r):
    return cut(room(r, mix(peck(r, 1.1), drops(r, 0.12, 26) * 0.6), "tight"), 0.26, 0.08)


@sound(NAME + "q", "cast")
def close_pass(r):
    # Gone at once, through them at about 0.2 s, past at 0.33 s.
    hum = buzz(r, 0.55, line(0.55, (0, 90), (0.2, 150), (0.33, 108), (0.55, 84)), [(0, 0.4), (0.03, 1), (0.22, 1), (0.55, 0)])
    return cut(room(r, mix(bloom(r, 0.25) * 0.8, hum * 1.2, whoosh(r, 0.45, 500, 2900, 0.42, 1.5, 0.4) * 0.7, at(string(r, 0), 0.19) * 0.9, at(tsip(r, 1.0, 2), 0.05) * 0.7), "deck"), 0.68, 0.2)


@sound(NAME + "q_impact", "hit")
def close_pass_hit(r):
    return cut(room(r, mix(peck(r, 1.0), at(string(r, 2, 0.35), 0.01) * 0.6, drops(r, 0.25, 26) * 0.7), "tight"), 0.4, 0.12)


@sound(NAME + "w")
def swing(r):
    # Round the flower for 0.6 s: one long hum that climbs, a string at each quarter.
    d = 0.64
    hum = buzz(r, d, line(d, (0, 95), (0.15, 80), (0.6, 150), (d, 156)), [(0, 0.4), (0.12, 1), (0.56, 1), (d, 0)])
    return cut(room(r, mix(hum * 1.3, *[at(string(r, i, 0.35), 0.15 * i) * (0.5 + 0.1 * i) for i in range(4)], whoosh(r, 0.55, 420, 2300, 0.8, 1.5, 0.4) * 0.7), "deck", 0.1), 0.72, 0.12)


@sound(NAME + "fling")
def delta_v(r):
    # Three beats at 0, 0.24 and 0.48 s, each a string higher, and then a blur.
    out = []
    for i in range(3):
        out.append(at(mix(bloom(r, 0.26, 0.9 + 0.15 * i) * (0.6 + 0.2 * i), string(r, i + 1, 0.5) * (0.7 + 0.12 * i), tsip(r, 0.85 + 0.12 * i, 1) * 0.5), 0.24 * i))
    d = 1.1
    hum = buzz(r, d, line(d, (0, 70), (0.24, 90), (0.48, 118), (0.6, 150), (d, 158)), [(0, 0.3), (0.5, 0.8), (0.62, 1), (d, 0)])
    return cut(room(r, mix(*out, hum * 1.1), "deck"), 1.1, 0.35)


@sound(NAME + "e")
def retroburn(r):
    # The blossom bursts in front of her; petals close round her at 0.26 to 0.4 s.
    back = buzz(r, 0.45, line(0.45, (0, 165), (0.45, 92)), [(0, 0.6), (0.03, 1), (0.45, 0)])
    close = mix(*[at(mix(cloth(r, 0.12, 0.4) * 0.8, string(r, i * 2, 0.4, 0.4) * 0.5), 0.26 + 0.07 * i) for i in range(3)])
    return cut(room(r, mix(bloom(r, 0.5, 1.5) * 1.5, at(drops(r, 0.45, [(0, 50), (0.45, 6)]), 0.03) * 0.9, back * 0.8, close), "deck"), 0.85, 0.25)


@sound(NAME + "r", "ult")
def escape_velocity(r):
    # The way in, 0.3 s of flight. The figure eight has a sound of its own.
    d = 0.8
    hum = buzz(r, d, line(d, (0, 80), (0.35, 175), (d, 150)), [(0, 0.5), (0.03, 1), (0.4, 0.9), (d, 0)])
    return cut(room(r, mix(bloom(r, 0.45, 1.6) * 1.2, hum * 1.4, *[at(string(r, i, 0.5), 0.05 + 0.055 * i) * 0.6 for i in range(5)], at(tsip(r, 0.9, 3), 0.04) * 0.6), "deck"), 0.85, 0.25)


@sound(NAME + "r_impact", "hit")
def escape_velocity_hit(r):
    return cut(room(r, mix(peck(r, 1.4) * 1.1, bloom(r, 0.2, 1.3) * 0.7, string(r, 1, 0.3) * 0.5), "tight"), 0.36, 0.1)


@sound(NAME + "passive_assist", "soft")
def assist(r):
    # A sip: the hum dips to the flower and comes away with a drop.
    d = 0.5
    hum = buzz(r, d, line(d, (0, 120), (0.14, 84), (0.3, 140), (d, 150)), [(0, 0.5), (0.14, 1), (0.3, 0.7), (d, 0)])
    return cut(room(r, mix(hum * 1.0, at(tone(glide(0.1, 700, 1500, 1.6)) * bell(0.1, 0.7, 1.4) * 0.35, 0.1), at(string(r, 3, 0.4), 0.2) * 0.8, at(tsip(r, 1.1, 1), 0.28) * 0.5), "deck"), 0.55, 0.18)


@sound(NAME + "passive", "soft")
def passive(r):
    return assist(r)


@sound(NAME + "passive_assist_hit", "hit")
def assist_hit(r):
    return cut(room(r, mix(peck(r, 1.4) * 1.1, bloom(r, 0.25, 1.3), at(string(r, 4, 0.4), 0.01) * 0.6, at(drops(r, 0.3, 34), 0.02) * 0.8), "deck"), 0.5, 0.15)


@sound(NAME + "passive_orbit_loop", "land")
def figure_eight(r):
    # 0.4 s: two loops of the eight, a string plucked where she crosses.
    d = 0.42
    hum = buzz(r, d, 120 + 45 * np.sin(2 * np.pi * tt(d) / 0.2), [(0, 0.5), (0.1, 1), (0.38, 1), (d, 0)])
    return cut(room(r, mix(hum * 1.4, *[at(string(r, i, 0.3), 0.1 * i) * (0.6 + 0.1 * i) for i in range(4)], whoosh(r, 0.4, 420, 2300, 0.8, 1.5, 0.4) * 0.7), "deck", 0.1), 0.5, 0.1)


@sound(NAME + "passive_kick", "ult_land")
def kick(r):
    # The eight comes undone: every string at once, and they are gone.
    strum = mix(*[at(string(r, i, 0.7, 0.9), 0.012 * i) for i in range(5)]) * 0.6
    away = mix(whoosh(r, 0.6, 2400, 420, 0.1, 1.3, 0.6), buzz(r, 0.6, glide(0.6, 180, 90), [(0, 1), (0.6, 0)]) * 0.7)
    return cut(room(r, mix(peck(r, 1.8) * 1.2, thud(0.4, 165, 56, 0.1) * 1.1, bloom(r, 0.4, 1.7) * 1.1, strum, at(away, 0.02) * 0.9), "deck", 0.18), 0.9, 0.3)


@sound(NAME + "passive_kick_land", "ult_land")
def kick_land(r):
    # A great blossom flattened open under them, and everything it held.
    d = 1.05
    return cut(room(r, mix(burst(r, 0.7, 120, 44, 0.16), bloom(r, 0.6, 2.0) * 1.5, at(drops(r, d - 0.1, [(0, 60), (0.4, 22), (d - 0.1, 4)]), 0.04), string(r, 0, 0.8) * 0.6, at(string(r, 2, 0.7), 0.05) * 0.4), "deck", 0.2), d, 0.35)


@sound(NAME + "passive_kick_hit", "hit")
def kick_hit(r):
    return cut(room(r, mix(thud(0.28, 160, 58, 0.07) * 1.1, bloom(r, 0.25, 1.4), drops(r, 0.18, 30) * 0.6), "tight"), 0.4, 0.12)


# When she reaches out, when her wings stop, when she touches down and when one
# wing folds over her (s), from the finished death move.
REACH, STOP, DOWN, FOLD = 0.10, 0.85, 1.02, 1.12


@sound(NAME + "fall", "land")
def fall(r):
    # The hum breaks up into single beats that lengthen and stop. One last small
    # chirp, a soft landing on her side, and a wing drawn over.
    hum = buzz(r, 0.4, glide(0.4, 100, 46), [(0, 1), (0.4, 0)])
    t, gap, beats = 0.22, 0.062, []
    while t < STOP:
        beats.append(at(mix(bp(pink(r, 0.08), 160, 1300) * bell(0.08, 0.4, 1.6) * 2.4, thud(0.07, 150, 90, 0.02) * 0.4) * (1 - 0.45 * t / STOP), t))
        t += gap
        gap *= 1.28
    last = bird(r, [(4300, 3600), (3500, 2700)], 0.09, 0.17) * 0.5
    lands = mix(thud(0.3, 135, 55, 0.07), cloth(r, 0.3, 0.7), bloom(r, 0.25, 1.2) * 0.5)
    over = mix(cloth(r, 0.35, 0.35), bp(white(r, 0.35), 1300, 4200) * bell(0.35, 0.5, 1.5) * 0.5)
    note = mix(string(r, 2, 0.6, 0.4), at(string(r, 0, 0.8, 0.35), 0.3))
    return cut(room(r, mix(hum, *beats, at(last, REACH + 0.2), at(lands, DOWN), at(over, FOLD) * 0.8, at(note, 0.42) * 0.55), "deck", 0.16), 1.6, 0.2)
