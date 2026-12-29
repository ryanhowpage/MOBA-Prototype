"""Galaxy Eater (Quasar's Flagship skin): a small hum, a rising whirl and a
huge swallow. The hum sits lower and the swallow gets bigger with each form.
The slots and their timing are Quasar's own (kits/quasar.py)."""
from build import sound
from studio import *
from kits.skins._orbits import room

ID = "skins/quasar_galaxy_eater_"


def hum(r, d, f=98.0, amp=None, bend=None):
    """The small hum of someone who is a little hungry."""
    g = np.full(n_of(d), float(f)) if bend is None else f * bend
    g = g * (1 + 0.006 * np.sin(2 * math.pi * 5.1 * tt(d)))
    x = tone(g, shape="tri") + 0.55 * tone(g * 2.0) + 0.4 * tone(g * 3.01) + 0.22 * tone(g * 5.0)
    return drive(x * 0.5, 1.3) * (line(d, *amp) if amp else bell(d, 0.4, 1.0))


def whirl(r, d, turns=(3, 14), lo=260, hi=2400, amp=None):
    """Something going round faster and faster: each pass is a breath of air."""
    hz = glide(d, turns[0], turns[1], 1.4)
    ph = 2 * math.pi * np.cumsum(hz) / SR
    x = sweep_filter(pink(r, d), glide(d, lo, hi, 1.4) * (1 + 0.35 * np.sin(ph)), 1.7)
    return x * (0.45 + 0.55 * np.sin(ph)) * (line(d, *amp) if amp else line(d, (0, 0.2), (d * 0.9, 1), (d, 0))) * 2.6


def gulp(r, size=1.0, d=0.45):
    """The signature: a swallow. A throat shuts and a round weight goes down."""
    f = 300 / size ** 0.7
    down = tone(f * (0.32 + 0.68 * np.exp(-tt(d) / (0.05 * size)))) * decay(d, 0.11 * size, 0.004)
    lip = tone(glide(0.05, f * 1.2, f * 2.6, 1.0)) * bell(0.05, 0.6, 1.0)
    wet = sweep_filter(pink(r, d), glide(d, 1500 / size, 240 / size, 0.5), 2.4) * decay(d, 0.07 * size, 0.003) * 2.2
    return ease_out(mix(lip * 0.7, at(mix(drive(down, 1.8), wet, thump(d, 140 / size ** 0.3, 40, 0.12 * size) * 0.8), 0.035)))


def crumbs(r, d, rate=36, amp=None):
    """The stars that go in."""
    return cut(scatter(r, d, rate, lambda q: strike(q, "glass", float(q.choice([1318.5, 1568.0, 1975.5, 2637.0])), 0.18, 0.6, 0.09), amp or [(0, 1), (d, 0.2)], 0.5), d + 0.15, 0.1) * 0.5


def _attack(form):
    def make(r):
        f = r.uniform(0.95, 1.06)
        s = (0.6, 0.78, 1.0)[form - 1]
        return room(r, mix(hum(r, 0.2, (196, 147, 110)[form - 1] * f, [(0, 0.6), (0.03, 1), (0.2, 0)]), whoosh(r, 0.15, 400 * f, 2500 * f, 0.25, 1.4, 0.4) * 0.8, at(gulp(r, s, 0.22) * 0.8, 0.02), crumbs(r, 0.12, 40) * 0.6), "tight")
    return make


for _k, _tail, _n in ((1, "", 3), (2, "_2", 2), (3, "_3", 2)):
    sound(ID + "attack" + _tail, "attack", _n)(_attack(_k))


def _pulse(form):
    def make(r):
        # The whirl winds up for 0.3 s, and what it caught is spat out as light.
        out = mix(burst(r, 0.5, 155, 48, 0.12), smack(r, 0.05, 900, 8000, 0.009) * 0.8, hum(r, 0.5, (147, 123, 98)[form - 1] * 2, [(0, 1), (0.1, 0.7), (0.5, 0)]) * 0.9, crumbs(r, 0.4, 30 + 20 * form) * 0.9, whoosh(r, 0.4, 500, 3200, 0.12, 1.2, 0.4))
        return room(r, mix(whirl(r, 0.31, (6, 20)), at(out, 0.29)), "deck")
    return make


for _k, _tail in ((1, ""), (3, "_3")):
    sound(ID + "q" + _tail)(_pulse(_k))


@sound(ID + "q_impact", "hit", 2)
def pulse_hit(r):
    return room(r, mix(smack(r, 0.05, 700, 7500, 0.009), gulp(r, 0.7, 0.28), crumbs(r, 0.2, 60) * 0.8), "deck")


@sound(ID + "w")
def lensing(r):
    # The hum bends round something that is not there.
    d = 0.95
    t = tt(d)
    bend = 2 ** (0.4 * np.sin(2 * math.pi * 1.6 * t) * np.exp(-t / 0.6))
    amp = [(0, 0), (0.05, 1), (0.6, 0.6), (d, 0)]
    return room(r, mix(hum(r, d, 196, amp, bend) * 1.1, whirl(r, 0.8, (12, 3), 1500, 420, [(0, 0.2), (0.08, 1), (0.8, 0)]) * 0.9, crumbs(r, 0.7, 18) * 0.7), "cave", 0.18)


@sound(ID + "e")
def recoil(r):
    # She goes down her own middle and comes out behind it.
    return room(r, mix(whirl(r, 0.17, (12, 24), 400, 3800), suck(r, 0.16, 300, 4000, 1.4) * 0.8, at(mix(gulp(r, 0.75, 0.3), whoosh(r, 0.3, 350, 2000, 0.2, 1.1, 0.5) * 0.7), 0.15)), "deck")


def _burst(form):
    def make(r):
        s = (0.9, 1.15, 1.45)[form - 1]
        return room(r, mix(smack(r, 0.06, 500, 7000, 0.011), burst(r, 0.6, 145, 42, 0.12 * s), gulp(r, s, 0.5) * 0.9, at(crumbs(r, 0.35, 70), 0.02)), "deck")
    return make


for _k, _tail in ((1, ""), (3, "_3")):
    sound(ID + "e_land" + _tail, "land")(_burst(_k))


def _eat(form):
    def make(r):
        # 0.4 s of whirl; then she eats for as long as there is anything left, and swallows.
        d = (1.75, 1.9, 2.05)[form - 1]
        f = (98, 82.4, 65.4)[form - 1]
        amp = [(0, 0), (0.05, 1), (d - 0.45, 0.85), (d - 0.05, 0.1), (d, 0)]
        beam = mix(hum(r, d, f, amp) * 0.8, hum(r, d, f * 3, amp) * 0.4, bp(pink(r, d), 500, 5000) * slow(r, d, 30, 0.4, 1.0) * line(d, *amp) * 0.8, whirl(r, d, (5, 9 + 3 * form), 500, 2600, amp) * 0.8, crumbs(r, d - 0.3, 14 + 14 * form, [(0, 0.6), (d, 1)]) * 0.8)
        lit = mix(burst(r, 0.8, 125, 36, 0.22) * 1.2, smack(r, 0.06, 500, 8000, 0.012))
        return room(r, mix(whirl(r, 0.4, (4, 18), 200, 2800), suck(r, 0.38, 150, 2600, 2.0) * 0.7, at(mix(lit, beam), 0.38), at(gulp(r, (1.0, 1.35, 1.8)[form - 1], 0.6) * 1.5, 0.38 + d - 0.12)), "hangar", 0.12)
    return make


for _k, _tail in ((1, ""), (3, "_3")):
    sound(ID + "r" + _tail, "ult")(_eat(_k))


@sound(ID + "passive_feed_core", "soft")
def feed(r):
    # One bite.
    return room(r, mix(crumbs(r, 0.08, 40), at(gulp(r, 0.55, 0.25), 0.05), hum(r, 0.3, 220, [(0, 0), (0.1, 0.7), (0.3, 0)]) * 0.6), "tight")


@sound(ID + "passive_core_full", "soft")
def core_full(r):
    # Full, for now.
    d = 0.75
    return room(r, mix(whirl(r, 0.35, (6, 20)) * 0.9, hum(r, d, 196, [(0, 0.2), (0.3, 1), (d, 0)], glide(d, 0.75, 1.0, 0.4)) * 0.9, at(strike(r, "glass", 1568.0, 0.4, 0.7, 0.25) * 0.5, 0.32)), "deck")


@sound(ID + "fall", "land")
def fall(r):
    # She swells at 0.19 s, and more at 0.58 s; at 0.66 s she bursts and the arms fly off until 1.15 s. One spark lands at 1.26 s and settles at 1.5 s.
    full = mix(hum(r, 0.38, 130, [(0, 0.2), (0.19, 0.8), (0.38, 0.2)], glide(0.38, 0.9, 1.15)), at(hum(r, 0.36, 130, [(0, 0.2), (0.28, 1), (0.36, 0)], glide(0.36, 1.0, 1.7)), 0.32))
    pop = mix(smack(r, 0.05, 500, 7000, 0.01), burst(r, 0.6, 145, 42, 0.14) * 1.2, whirl(r, 0.5, (14, 3), 2000, 320, [(0, 1), (0.5, 0)]) * 0.9, crumbs(r, 0.4, 60) * 0.8)
    spark = mix(strike(r, "glass", 1975.5, 0.5, 0.7, 0.3), thud(0.1, 220, 110, 0.025) * 0.5)
    return room(r, mix(full * 0.8, at(suck(r, 0.3, 200, 2400, 2.0) * 0.6, 0.36), at(pop, 0.66), at(spark * 0.6, 1.26), at(strike(r, "glass", 1975.5, 0.35, 0.5, 0.2) * 0.25, 1.5)), "cave", 0.14)
