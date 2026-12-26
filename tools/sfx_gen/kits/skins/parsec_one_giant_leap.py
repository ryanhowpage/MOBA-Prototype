"""One Giant Leap (Parsec's Flagship skin): a starting pistol, a held breath,
and a landing a long way off. The leap gets longer and the landing farther
away with each form. The slots and their timing are Parsec's own
(kits/parsec.py)."""
from build import sound
from studio import *
from kits.skins._orbits import room

ID = "skins/parsec_one_giant_leap_"


def pistol(r, d=0.4, big=1.0):
    """The signature: a cap pistol in an empty stadium."""
    crack = mix(smack(r, 0.03, 1200, 11000, 0.0035) * 1.3, bp(white(r, 0.12), 500, 3200) * decay(0.12, 0.022, 0.0003) * 2.0, thud(0.12, 260, 110, 0.025) * 0.6 * big)
    slap = lp(bp(white(r, 0.14), 500, 2600), 2400) * decay(0.14, 0.035, 0.004)
    return cut(mix(crack, at(slap * 0.55, 0.11), at(slap * 0.28, 0.23)), d, 0.08)


def step(r, f=1.0, hard=1.0):
    """A moon boot: rubber, dust and a spring."""
    boing = tone(glide(0.12, 210 * f, 380 * f, 0.6)) * decay(0.12, 0.035, 0.003)
    return mix(thud(0.16, 170 * f, 66, 0.04), bp(pink(r, 0.12), 250, 2400) * decay(0.12, 0.03, 0.002) * 1.5 * hard, boing * 0.35)


def breath(r, d=0.35, up=True):
    """Air in, or out, inside a helmet."""
    f = glide(d, 700, 1900, 0.8) if up else glide(d, 1700, 600, 0.8)
    return mix(sweep_filter(white(r, d), f, 1.5), sweep_filter(white(r, d), f * 2.3, 2.0) * 0.4) * bell(d, 0.65 if up else 0.25, 1.1) * 1.1


def fold(r, d=0.22, f=523.3):
    """A sheet of space creased and let go: stiff paper with a note in it."""
    snap = bp(white(r, d), 1400, 8000) * (slow(r, d, 90, 0.0, 1.0) > 0.5) * decay(d, d * 0.3, 0.004)
    return mix(snap * 0.9, strike(r, "glass", f * 2, d + 0.2, 0.6, 0.14, 0.004) * 0.5, tone(glide(d, f * 0.5, f, 0.6)) * decay(d, d * 0.35, 0.006) * 0.4)


def galaxy(r, d=0.6, f=523.3, amp=None):
    """The little galaxy a step leaves behind."""
    return shimmer(r, d, [f, f * 1.25, f * 1.5, f * 1.875], amp or [(0, 1), (d, 0.1)], 24)


def _attack(form):
    def make(r):
        f = r.uniform(0.94, 1.07)
        on = [thud(0.12, 230, 100, 0.03) * 0.4, fold(r, 0.14, 587.3 * f) * 0.8, mix(fold(r, 0.12, 698.5 * f) * 0.5, galaxy(r, 0.16, 1046.5, [(0, 1), (0.16, 0.3)]) * 1.2)][form - 1]
        return room(r, mix(whoosh(r, 0.11, 420 * f, 2500 * f, 0.5, 1.4, 0.4) * 0.8, at(mix(step(r, 1.15 * f), strike(r, "plate", 420 * f, 0.16, 0.8, 0.25) * 0.6, smack(r, 0.03, 800, 6000, 0.006) * 0.8, cut(on, 0.3, 0.1)), 0.035)), "tight")
    return make


for _k, _tail, _n in ((1, "", 3), (2, "_2", 2), (3, "_3", 2)):
    sound(ID + "attack" + _tail, "attack", _n)(_attack(_k))


def _ram(form):
    def make(r):
        # Bang, and he is off: every stride twice as long as the last.
        n = 3 + form
        run = mix(*[at(mix(step(r, 0.9 + 0.1 * i) * 0.7, fold(r, 0.12, 440 * 1.12 ** i) * (0.25, 0.45, 0.5)[form - 1]), 0.07 + 0.075 * i) for i in range(n)])
        return room(r, mix(pistol(r, 0.4), run, at(whoosh(r, 0.4, 300, 2200, 0.35, 1.2, 0.6), 0.05), at(galaxy(r, 0.4) * 0.8, 0.1) if form == 3 else np.zeros(1)), "deck")
    return make


for _k, _tail in ((1, ""), (3, "_3")):
    sound(ID + "q" + _tail)(_ram(_k))


@sound(ID + "q_impact", "hit", 2)
def ram_hit(r):
    # Shoulder through the hurdle.
    return room(r, mix(thud(0.3, 170, 52, 0.08) * 1.2, smack(r, 0.05, 400, 5500, 0.01), strike(r, "wood", 260 * r.uniform(0.93, 1.07), 0.2, 0.9, 1.3), at(fold(r, 0.16, 440) * 0.5, 0.02)), "deck")


@sound(ID + "w")
def provoke(r):
    # On your marks: two slaps on the chest plate and one shot in the air.
    slap = mix(strike(r, "plate", 310, 0.18, 0.7, 0.3), thud(0.14, 185, 78, 0.035))
    return room(r, mix(slap * 0.8, at(slap * 0.9, 0.13), at(pistol(r, 0.45, 1.6) * 1.1, 0.27), at(fold(r, 0.3, 392) * 0.7, 0.27)), "deck", 0.2)


@sound(ID + "e")
def hop(r):
    return room(r, mix(step(r, 0.95) * 1.1, breath(r, 0.22) * 0.5, whoosh(r, 0.4, 320, 1900, 0.4, 1.2, 0.5), fold(r, 0.2, 587.3) * 0.8), "deck")


def _leap(form):
    def make(r):
        # The pistol, one step, and then 1.2 s of nothing but a held breath and
        # whatever is up there. It ends just before he lands at 1.5 s.
        d = 1.45
        up = tone(glide(0.5, 110, 440 + 110 * form, 0.6)) * decay(0.5, 0.15, 0.01) * 0.5
        far = [mix(breath(r, 0.45) * 0.9), mix(breath(r, 0.4) * 0.7, at(mix(*[at(fold(r, 0.2, 392 * 1.26 ** i) * 0.7, 0.16 * i) for i in range(4)]), 0.25)), mix(breath(r, 0.4) * 0.5, galaxy(r, 0.95, 523.3, [(0, 0.1), (0.3, 1), (0.95, 0.4)]) * 1.4, swell(r, 0.95, [130.8, 196.0, 329.6], [(0, 0), (0.5, 1), (0.95, 0)]) * 0.7)][form - 1]
        return cut(room(r, mix(pistol(r, 0.4, 1.5), at(step(r, 0.7) * 1.2, 0.1), at(burst(r, 0.4, 140, 48, 0.1) * 0.8, 0.12), at(up, 0.12), at(whoosh(r, 0.6, 200, 2100, 0.3, 1.1, 0.7), 0.1), at(far, 0.45), at(suck(r, 0.35, 300, 2400, 2.0) * 0.6, 1.1)), "hangar", 0.12), d, 0.06)
    return make


for _k, _tail in ((1, ""), (2, "_2"), (3, "_3")):
    sound(ID + "r" + _tail, "ult")(_leap(_k))


def _landing(form):
    def make(r):
        # Two boots on a far-off world; the crowd is a very long way away.
        d = (1.0, 1.2, 1.4)[form - 1]
        after = [breath(r, 0.4, False) * 0.5, mix(*[at(fold(r, 0.2, 440 * 0.84 ** i) * 0.5, 0.05 * i) for i in range(4)]), galaxy(r, 0.9, 392.0) * 1.3][form - 1]
        return room(r, mix(burst(r, d, 120, (38, 34, 30)[form - 1], 0.28) * 1.4, smack(r, 0.08, 280, 5500, 0.016), step(r, 0.6, 3.2) * 1.3, strike(r, "plate", 240, 0.35, 0.7, 0.4) * 0.5, at(step(r, 0.66, 2.6) * 0.8, 0.07), at(after, 0.12), at(rubble(r, 0.45, 520) * 0.6, 0.08)), "hangar", 0.12 + 0.04 * form)
    return make


for _k, _tail in ((1, ""), (3, "_3")):
    sound(ID + "land" + _tail, "ult_land")(_landing(_k))


@sound(ID + "passive_dash_guard", "soft")
def guard(r):
    return room(r, mix(fold(r, 0.2, 523.3), at(fold(r, 0.2, 659.3) * 0.8, 0.07), breath(r, 0.25) * 0.4), "tight")


@sound(ID + "fall", "land")
def fall(r):
    # Three steps to 0.42 s, chest down at 0.83 s, a slide to 1.2 s. His footprints go on: 0.95, 1.14, 1.33, and round once more, a long way off.
    run = mix(*[at(step(r, 1.0 + 0.08 * i) * 0.4, 0.12 + 0.14 * i) for i in range(3)])
    slide = bp(pink(r, 0.36), 300, 2600) * line(0.36, (0, 1), (0.36, 0)) * slow(r, 0.36, 40, 0.4, 1.0) * 0.8
    on = [(0.95, 0.5), (1.14, 0.48), (1.33, 0.46)] + [(1.6 + 0.075 * i, 0.24 - 0.025 * i) for i in range(7)]
    prints = mix(*[at(mix(step(r, 1.25 + 0.03 * i), galaxy(r, 0.12, 784.0, [(0, 1), (0.12, 0.2)]) * 0.7) * a, t) for i, (t, a) in enumerate(on)])
    return room(r, mix(run, at(whoosh(r, 0.4, 250, 1100, 0.7, 1.1, 0.6) * 0.5, 0.42), at(mix(thud(0.35, 130, 46, 0.09) * 1.3, strike(r, "plate", 190, 0.3, 0.6, 0.4), cloth(r, 0.3, 1.0), slide), 0.83), prints), "cave", 0.14)
