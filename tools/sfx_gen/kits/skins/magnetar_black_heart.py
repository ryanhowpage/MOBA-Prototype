"""Black Heart (Magnetar's Flagship skin): iron bending slowly, a low pulse,
and dead silence where a sound should be. The iron gets thicker and the pulse
lower with each form. The slots and their timing are Magnetar's own
(kits/magnetar.py)."""
from build import sound
from studio import *
from kits.skins._orbits import room

ID = "skins/magnetar_black_heart_"


def bend(r, d, f=74.0, amp=None):
    """The signature: a cage bar being bent. It sticks, slips and groans."""
    slip = scatter(r, d, 26, lambda q: strike(q, "iron", f * q.uniform(2.4, 5.0), 0.16, 0.6, 0.18), None, 0.4)[:n_of(d)]
    return mix(groan(r, d, f, 0.75, body=(230, 610, 1350)) * 1.0, slip * 0.45, bp(pink(r, d), 700, 3200) * slow(r, d, 46, 0.0, 1.0) * 0.5) * (line(d, *amp) if amp else bell(d, 0.55, 1.0))


def beat(r, f=52.0, d=0.4, size=1.0):
    """The star in the cage, once."""
    return mix(thump(d, 118 * size ** -0.3, f, 0.11 * size), tone(np.full(n_of(d), f * 3.0)) * decay(d, 0.09, 0.006) * 0.5, bp(pink(r, d), 180, 620) * decay(d, 0.05, 0.004) * 0.9)


def bar(r, f=230.0, d=0.5, ring=0.35):
    """One bar let go: a heavy iron clang."""
    return mix(strike(r, "iron", f, d, 0.75, ring), strike(r, "steel", f * 4.1, d * 0.5, 0.85, ring * 0.3) * 0.3, smack(r, 0.03, 700, 6000, 0.005) * 0.6)


def cold(r, d=0.4, f=2093.0, amp=None):
    """White light with no warmth in it: one very thin line of sound."""
    return mix(tone(np.full(n_of(d), f)) * 0.3, tone(np.full(n_of(d), f * 1.007)) * 0.25, hp(white(r, d), 6000) * 0.12) * (line(d, *amp) if amp else decay(d, 0.1, 0.003))


def _attack(form):
    def make(r):
        f = r.uniform(0.94, 1.07)
        return room(r, mix(whoosh(r, 0.13, 350 * f, 2100 * f, 0.3, 1.4, 0.5) * 0.8, bar(r, (330, 270, 210)[form - 1] * f, 0.24, 0.12), beat(r, (74, 64, 54)[form - 1], 0.22, 0.7) * 0.8, cold(r, 0.12) * (0.2, 0.3, 0.6)[form - 1]), "tight")
    return make


for _k, _tail, _n in ((1, "", 3), (2, "_2", 2), (3, "_3", 2)):
    sound(ID + "attack" + _tail, "attack", _n)(_attack(_k))


@sound(ID + "hit", "hit", 2)
def hit(r):
    return room(r, mix(bar(r, 290 * r.uniform(0.93, 1.07), 0.26, 0.14), thud(0.16, 180, 66, 0.04), smack(r, 0.03, 600, 5000, 0.006)), "tight")


@sound(ID + "q")
def field_line(r):
    # The bolt goes, and iron stands up along the way it went.
    row = mix(*[at(bar(r, 260 * 1.09 ** i, 0.22, 0.1) * (0.65 - 0.06 * i), 0.10 + 0.06 * i) for i in range(6)])
    return room(r, mix(beat(r, 60, 0.35), smack(r, 0.04, 700, 7000, 0.007) * 0.8, whoosh(r, 0.4, 300, 2600, 0.2, 1.3, 0.5), row, cold(r, 0.3, 2093, [(0, 1), (0.3, 0)]) * 0.5), "deck")


@sound(ID + "q_impact", "hit", 2)
def field_line_hit(r):
    return room(r, mix(bar(r, 210, 0.35, 0.2) * 1.1, thud(0.28, 160, 52, 0.08), bend(r, 0.25, 110, [(0, 1), (0.25, 0)]) * 0.5), "deck")


def _repulse(form):
    def make(r):
        # The bars go straight all at once.
        d = (0.55, 0.65, 0.75)[form - 1]
        return room(r, mix(burst(r, d, 150, (52, 46, 38)[form - 1], 0.13), smack(r, 0.05, 500, 6500, 0.01), *[at(bar(r, 170 * 1.17 ** i, 0.4, 0.22) * 0.5, 0.012 * i) for i in range(2 + form)], whoosh(r, 0.35, 250, 1900, 0.12, 1.1, 0.6)), "deck")
    return make


sound(ID + "w")(_repulse(2))


@sound(ID + "e")
def attract(r):
    # Bars drag in over the deck and bend, and it stops dead at 0.6 s.
    return room(r, mix(beat(r, 56, 0.3) * 0.7, bend(r, 0.6, 82, [(0, 0.25), (0.55, 1), (0.6, 0)]), suck(r, 0.6, 130, 1500, 2.0) * 0.9), "deck", 0.1)


def _snap(form):
    def make(r):
        return room(r, mix(smack(r, 0.05, 400, 6000, 0.01), beat(r, (56, 50, 42)[form - 1], 0.5, 1.0 + 0.2 * form) * 1.2, *[at(bar(r, 200 * 1.13 ** i, 0.35, 0.18) * 0.6, 0.018 * i) for i in range(1 + form)]), "deck")
    return make


sound(ID + "e_land", "land")(_snap(2))


def _core(form):
    def make(r):
        # The heart over them beats faster while the cage bends in, for 2.85 s.
        # The last 0.15 s are dead silence.
        d = 2.6
        f = (62, 54, 44)[form - 1]
        beats, t, gap = [], 0.0, 0.62
        while t < d - 0.2:
            beats.append(at(beat(r, f, 0.35, 1.0 + 0.15 * form) * (0.22 + 0.55 * t / d), t))
            t += gap
            gap = max(0.13, gap * 0.8)
        iron = bend(r, d, (92, 78, 64)[form - 1], [(0, 0.15), (1.2, 0.5), (d - 0.04, 1), (d, 0)])
        return cut(room(r, mix(*beats, iron * 0.9, suck(r, d, 90, 1100, 2.2) * 0.7, cold(r, d, 2093, [(0, 0), (1.0, 0.2), (d - 0.03, 1), (d, 0)]) * (0.3, 0.5, 0.9)[form - 1]), "deck", 0.06), 2.8, 0.1)
    return make


for _k, _tail in ((1, ""), (3, "_3")):
    sound(ID + "r" + _tail, "ult")(_core(_k))


def _detonate(form):
    def make(r):
        d = (1.0, 1.1, 1.2)[form - 1]
        ring = mix(*[at(bar(r, (120, 105, 88)[form - 1] * 1.31 ** i, d * 0.8, 0.5) * 0.5, 0.02 * i) for i in range(3 + form)])
        return room(r, mix(smack(r, 0.08, 250, 7000, 0.016), burst(r, d, 115, (36, 33, 29)[form - 1], 0.32) * 1.4, ring, cold(r, 0.6, 2093, [(0, 1), (0.6, 0)]) * 0.4 * form / 2), "hangar", 0.12)
    return make


for _k, _tail in ((1, ""), (3, "_3")):
    sound(ID + "r_land" + _tail, "ult_land")(_detonate(_k))


@sound(ID + "passive_charged_on", "soft")
def charged(r):
    return room(r, mix(beat(r, 66, 0.25), at(beat(r, 66, 0.25) * 0.7, 0.15), at(bar(r, 440, 0.25, 0.12) * 0.7, 0.15), bend(r, 0.3, 140, [(0, 0.3), (0.2, 1), (0.3, 0)]) * 1.1), "tight")


@sound(ID + "passive_flux_pop", "soft")
def flux_pop(r):
    return room(r, mix(bar(r, 390, 0.35, 0.2), beat(r, 70, 0.25), cold(r, 0.2) * 0.4), "tight")


@sound(ID + "fall", "land")
def fall(r):
    # The pulse stutters (0.05 s, 0.24 s), pushes once more at 0.37 s and is out. The body drops by 0.86 s; the cage lands at 1.06 s and knocks on its rim until 1.55 s.
    knocks = mix(*[at(bar(r, 165 * q, 0.5, 0.4) * a, t) for t, q, a in ((1.06, 1.0, 1.0), (1.09, 1.34, 0.5), (1.17, 1.12, 0.45), (1.29, 1.2, 0.33), (1.41, 1.12, 0.24), (1.53, 1.2, 0.16))])
    push = mix(beat(r, 46, 0.4, 1.2) * 0.8, bend(r, 0.22, 110, [(0, 0.5), (0.15, 1), (0.22, 0)]) * 0.7, cold(r, 0.2, 2093, [(0, 0.8), (0.17, 1), (0.2, 0)]) * 0.5)
    return room(r, mix(at(beat(r, 62, 0.2) * 0.5, 0.04), at(beat(r, 62, 0.2) * 0.4, 0.22), at(push * 0.55, 0.37), at(mix(thud(0.25, 130, 48, 0.07) * 0.8, cloth(r, 0.2, 1.2) * 0.7), 0.82), at(thud(0.3, 125, 44, 0.09) * 1.1, 1.06), knocks), "cave", 0.14)
