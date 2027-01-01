"""Electric Eel, Maser's Deep Space skin: a watery hum that climbs, small
crackles, and a deep bloop when they push off. Timing is Maser's own."""
from kits.skins._deep_water import *
from studio import *

NOTE = 196.0
CLIMB = [1.0, 1.189, 1.335, 1.498, 1.782]


def own(slot, d, kind="cast", takes=1):
    return forms("maser_electric_eel", slot, kind, takes, (1,), d)


def eel(r, d, f=NOTE, amp=None, wet=1.0):
    """Its hum: a round low note with a slow wobble, heard through water, and a buzz of twitching muscle on it."""
    f = np.full(n_of(d), float(f)) if np.isscalar(f) else f
    f = f * slow(r, d, 6, 0.985, 1.015)
    body = tone(f) + 0.6 * tone(f * 2.01) + 0.3 * tone(f * 3.02) + lp(tone(f * 1.006, shape="saw"), 1500) * 0.35
    ripple = 0.72 + 0.28 * np.sin(2 * np.pi * np.cumsum(9 + f * 0.02) / SR)
    gurgle = bubbles(r, d, 18, 700)[:n_of(d)] * 0.4 * wet
    x = body * ripple * 0.4
    x[:len(gurgle)] += gurgle
    return x * line(d, *(amp or [(0, 0), (d * 0.15, 1), (d, 0)]))


def crackles(r, d, rate=60, amp=None, f=1.0):
    """Small sparks: dry ticks, each with a tiny wet zip after it."""
    def one(q):
        g = f * q.uniform(1500, 4200)
        return mix(bp(white(q, 0.012), 1500, 8000) * decay(0.012, 0.0025, 0.0002) * 2.4, tone(glide(0.03, g, g * 0.4)) * decay(0.03, 0.007) * 0.5)
    return scatter(r, d, rate, one, amp, 0.6)


def zap(r, d=0.2, size=1.0):
    """The charge let go: a snap, and a buzz that tears and is gone."""
    f = glide(d, 900 / size, 170 / size, 0.6)
    buzz = drive(tone(f, shape="saw") * (0.6 + 0.4 * np.sign(np.sin(2 * np.pi * 87 * tt(d)))), 2.0)
    return mix(smack(r, 0.05, 700, 9000, 0.006) * 1.4, bp(buzz, 300, 5200) * decay(d, d * 0.35) * 0.7, crackles(r, d, 120, [(0, 1), (d, 0.1)]) * 0.7)


@own("attack", 0.3, "attack", 2)
def shot(r, _f):
    k = r.uniform(0.94, 1.07)
    return room(r, mix(zap(r, 0.17, k), at(bloop(r, 520 * k, 0.12, 0.9), 0.02) * 0.7, thud(0.13, 210, 95, 0.03) * 0.7), "tight")


def _climb(i):
    @own("passive_phase_%d" % (i + 1), (0.26, 0.28, 0.31, 0.35, 0.5)[i], "soft")
    def note(r, _f):
        # The hum steps up with every hit in a row, and more sparks sit on it.
        f = NOTE * 2 * CLIMB[i]
        d = 0.24 + 0.05 * i
        top = mix(eel(r, 0.4, f * 1.5, [(0, 0), (0.02, 0.7), (0.4, 0)], 0) * 0.6, bloop(r, f * 1.2, 0.18, 1.0)) if i == 4 else np.zeros(1)
        return room(r, mix(eel(r, d, f, [(0, 0), (0.012, 1), (d, 0)], 0), crackles(r, d * 0.7, 25 + 22 * i, [(0, 1), (d * 0.7, 0.2)]) * 0.5, top), "tight")


for _i in range(5):
    _climb(_i)


@own("q_charge", 1.6, -17.0)
def gather(r, _f):
    # 1.25 s: the hum climbs as the light runs up its side, then hangs there.
    d = 1.6
    f = np.concatenate([glide(1.25, NOTE * 0.75, NOTE * 2.5, 1.2), np.full(n_of(d) - n_of(1.25), NOTE * 2.5)])
    return room(r, mix(eel(r, d, f, [(0, 0.15), (1.25, 1), (1.5, 0.9), (d, 0)]), crackles(r, d, [(0, 5), (1.25, 70), (d, 70)], [(0, 0.2), (1.3, 1), (d, 0.4)]) * 0.55), "deck")


@own("q", 0.8)
def long_pulse(r, _f):
    # All of it at once, and the water boils behind it.
    return room(r, mix(zap(r, 0.42, 1.5) * 1.3, thud(0.35, 170, 52, 0.09) * 1.2, eel(r, 0.6, glide(0.6, NOTE * 2.5, NOTE, 0.6), [(0, 1), (0.6, 0)]) * 0.8, at(bubbles(r, 0.6, [(0, 70), (0.6, 10)], 800), 0.05) * 0.9), "deck")


@own("q_impact", 0.4, "hit")
def struck(r, _f):
    return room(r, mix(zap(r, 0.2, 1.2), splash(r, 0.35, 0.7) * 0.7, thud(0.2, 180, 72, 0.05), crackles(r, 0.32, [(0, 90), (0.32, 10)], [(0, 1), (0.32, 0.2)]) * 0.6), "tight")


@own("w", 1.05)
def hold_the_note(r, _f):
    # The hum opens into three, round and steady, and rolls.
    env = [(0, 0), (0.12, 1), (0.6, 0.8), (1.0, 0)]
    three = mix(*[at(eel(r, 1.0, NOTE * k, env, 0.4), 0.06 * i) * (0.9 - 0.15 * i) for i, k in enumerate((1.0, 1.498, 2.0))])
    return room(r, mix(three, wash(r, 0.7, None, 220, 1500, 0.35) * 0.4, crackles(r, 0.5, [(0, 50), (0.5, 8)]) * 0.4), "deck")


@own("e", 0.8)
def kick_off(r, _f):
    # The ring goes into the floor, and one deep bloop where they were.
    return room(r, mix(zap(r, 0.25, 1.4), thud(0.4, 165, 46, 0.11) * 1.3, at(mix(bloop(r, 120, 0.34, 1.2) * 1.5, bloop(r, 243, 0.3, 1.1) * 0.8), 0.05), at(crackles(r, 0.5, [(0, 90), (0.5, 8)], [(0, 1), (0.5, 0.1)]), 0.03) * 0.7, at(bubbles(r, 0.45, [(0, 50), (0.45, 8)], 700), 0.12) * 0.8), "deck")


@own("r", 1.5, "ult")
def standing_wave(r, _f):
    # Two hums slide toward each other and lock at 0.5 s.
    hunt = mix(eel(r, 0.55, glide(0.55, NOTE * 0.6, NOTE), [(0, 0), (0.4, 0.9), (0.55, 0.6)]), eel(r, 0.55, glide(0.55, NOTE * 2.8, NOTE * 2), [(0, 0), (0.4, 0.8), (0.55, 0.6)]) * 0.7)
    lock = mix(zap(r, 0.35, 1.3) * 1.1, eel(r, 0.95, NOTE, [(0, 1), (0.95, 0)]), eel(r, 0.95, NOTE * 1.498, [(0, 0.8), (0.95, 0)]) * 0.7, thud(0.45, 130, 45, 0.14) * 1.2, bubbles(r, 0.7, [(0, 60), (0.7, 6)], 600) * 0.8)
    return room(r, mix(hunt, crackles(r, 0.5, [(0, 10), (0.5, 90)], [(0, 0.2), (0.5, 1)]) * 0.5, at(lock, 0.5)), "hangar", 0.14)


@own("r_hum", 4.2, -18.0)
def held(r, _f):
    # Four seconds round the same body: the hum climbs a third and thickens.
    d = 4.2
    f = line(d, (0, NOTE), (4.0, NOTE * 1.26), (d, NOTE * 1.26))
    return mix(eel(r, d, f, [(0, 0), (0.15, 0.4), (2, 0.65), (4.0, 1), (d, 0)], 1.2), eel(r, d, f * 1.498, [(0, 0), (1.0, 0.1), (4.0, 0.6), (d, 0)], 0), crackles(r, d, [(0, 8), (4.0, 55), (d, 30)], [(0, 0.3), (4.0, 1), (d, 0)]) * 0.35)


@own("r_break", 0.36, "soft")
def lets_go(r, _f):
    return room(r, mix(eel(r, 0.33, glide(0.33, NOTE * 1.5, NOTE * 0.6), [(0, 1), (0.33, 0)]), bloop(r, 420, 0.16, 0.8) * 0.7, crackles(r, 0.2, 60) * 0.5), "deck")


@own("fall", 1.65, "land")
def fall(r, _f):
    # Two discharges (0.15 and 0.5 s, the second weaker), they fold and land at 1.17 s, and one last spark at 1.38 s.
    run = lambda k: mix(crackles(r, 0.27, [(0, 60), (0.12, 150), (0.27, 20)], [(0, 0.3), (0.12, 1), (0.27, 0.1)]) * 0.9, eel(r, 0.3, line(0.3, (0, NOTE), (0.12, NOTE * 2), (0.3, NOTE * 0.8)), None, 0.3)) * k
    out = eel(r, 1.1, glide(1.1, NOTE * 0.9, NOTE * 0.35, 1.3), [(0, 0), (0.6, 0.6), (1.1, 0)])
    land = mix(thud(0.35, 120, 48, 0.1) * 1.3, smack(r, 0.08, 200, 2200, 0.02) * 0.8, cloth(r, 0.25, 0.8), strike(r, "steel", 440, 0.35, 0.6, 0.2) * 0.35)
    last = mix(smack(r, 0.03, 1500, 9000, 0.004) * 1.2, strike(r, "steel", 1320, 0.2, 0.6, 0.12) * 0.35, bloop(r, 900, 0.1, 0.8) * 0.4)
    return room(r, mix(at(run(1.0), 0.15), at(run(0.55), 0.5), out * 0.7, at(land, 1.17) * 1.3, at(last, 1.38) * 0.8, bubbles(r, 1.5, [(0, 12), (1.5, 4)], 700) * 0.5), "cave", 0.1)
