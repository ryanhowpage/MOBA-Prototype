"""Still Point (Lagrange's Flagship skin): a singing bowl, and then less and
less sound. Each form plays fewer notes and leaves more room round them. The
slots and their timing are Lagrange's own (kits/lagrange.py)."""
from build import sound
from studio import *
from kits.skins._orbits import room

ID = "skins/lagrange_still_point_"
NOTE = 293.7


def bowl(r, f=NOTE, d=1.2, ring=1.0, soft=0.3):
    """The signature: a bronze bowl struck with a felt stick. Two tones beat
    slowly against each other as it dies."""
    out = np.zeros(n_of(d))
    for q, a, tau in ((1, 1.0, 0.9), (2.71, 0.55, 0.5), (5.15, 0.28, 0.24), (8.2, 0.12, 0.12)):
        for off in (0.0, 1.7 * q ** 0.4):
            out += tone(np.full(n_of(d), f * q + off), ph=r.uniform(0, 6)) * decay(d, tau * ring, 0.004 + 0.01 * soft) * a * 0.5
    return ease_out(mix(out, bp(white(r, 0.05), 500, 3000) * decay(0.05, 0.01, 0.001) * (1.2 - soft)), 0.4)


def sung(r, f, d, amp):
    """The stick drawn round the rim: the bowl sings instead of ringing."""
    x = tone(np.full(n_of(d), f)) + 0.45 * tone(np.full(n_of(d), f * 2.71 + 1.1)) + 0.5 * tone(np.full(n_of(d), f + 2.2))
    return (x * slow(r, d, 5, 0.7, 1.0) * 0.6 + bp(pink(r, d), f * 2, f * 6) * 0.25) * line(d, *amp)


def bead(r, f=900.0):
    """A small planet clicking to a stop on its ring."""
    return mix(strike(r, "stone", f, 0.08, 0.8, 1.4), strike(r, "glass", f * 1.5, 0.14, 0.6, 0.08) * 0.5)


def hush(r, d, amp=None):
    """Air, almost nothing."""
    return bp(pink(r, d), 180, 1400) * (line(d, *amp) if amp else bell(d, 0.4, 1.2)) * 0.8


def _attack(form):
    def make(r):
        f = float(r.choice([1.0, 1.125, 1.5])) * NOTE * 2
        n = [bowl(r, f, 0.32, 0.2, 0.0), mix(bowl(r, f, 0.3, 0.16, 0.0) * 0.8, bead(r, 1100) * 0.4), bowl(r, f * 0.5, 0.3, 0.14, 0.1)][form - 1]
        return room(r, mix(whoosh(r, 0.12, 300, 1700, 0.4, 1.2, 0.5) * 0.7, at(mix(n, thud(0.18, 175, 64, 0.045) * 1.1, smack(r, 0.03, 500, 4000, 0.006) * (0.8, 0.5, 0.25)[form - 1]), 0.03)), "tight")
    return make


for _k, _tail, _n in ((1, "", 3), (2, "_2", 2), (3, "_3", 2)):
    sound(ID + "attack" + _tail, "attack", _n)(_attack(_k))


@sound(ID + "q")
def lock_point(r):
    # Planets go round, slower and slower, and stand still at 0.6 s.
    ticks = mix(*[at(bead(r, 760 + 60 * i) * 0.6, t) for i, t in enumerate((0.03, 0.10, 0.19, 0.31, 0.46))])
    return room(r, mix(sung(r, NOTE, 0.62, [(0, 0.2), (0.4, 1), (0.6, 0.7), (0.62, 0)]), hush(r, 0.6) * 0.8, ticks), "deck", 0.2)


def _q_land(form):
    def make(r):
        d = (0.8, 0.65, 0.5)[form - 1]
        return room(r, mix(bowl(r, NOTE * (1, 0.75, 0.5)[form - 1], d, (0.8, 0.5, 0.3)[form - 1]) * 1.1, burst(r, 0.5, 130, 44, 0.12) * 0.9, smack(r, 0.05, 400, 4000, 0.01) * (0.8, 0.6, 0.4)[form - 1], hush(r, 0.3) * 0.7), "deck")
    return make


for _k, _tail in ((1, ""), (2, "_2"), (3, "_3")):
    sound(ID + "q_land" + _tail, "land")(_q_land(_k))


@sound(ID + "w")
def co_orbit(r):
    # Three rings close round a friend, each a fifth over the last.
    return room(r, mix(*[at(bowl(r, NOTE * q, 0.65, 0.4) * 0.7, 0.11 * i) for i, q in enumerate((1, 1.5, 2.25))], hush(r, 0.6) * 0.8), "cave", 0.18)


@sound(ID + "e")
def mooring(r):
    # A line runs out, goes tight, and she is pulled along it.
    run = tone(glide(0.4, 147, 440, 0.7), shape="tri") * line(0.4, (0, 0.2), (0.25, 1), (0.4, 0)) * 0.4
    return room(r, mix(bead(r, 700), whoosh(r, 0.5, 260, 1700, 0.45, 1.2, 0.6), run, at(bowl(r, NOTE * 1.5, 0.5, 0.25) * 0.7, 0.2)), "deck")


@sound(ID + "e_impact", "hit", 2)
def mooring_hit(r):
    return room(r, mix(thud(0.3, 165, 54, 0.08) * 1.2, smack(r, 0.05, 400, 5000, 0.009), bowl(r, NOTE * 2, 0.35, 0.2, 0.0) * 0.8), "deck")


def _transfer(form):
    def make(r):
        # Two seconds in which everything slows down. The later the form, the emptier they are.
        d = 2.0
        amp = [(0, 0.3), (0.5, 1), (1.5, (0.8, 0.45, 0.2)[form - 1]), (1.95, 0.05), (d, 0)]
        rings = [(0.0, 1.0), (0.5, 1.5), (1.1, 2.0), (1.6, 2.25)][:5 - form]
        beads = [i * 0.09 + 0.035 * i ** 1.6 for i in range((9, 7, 5)[form - 1])]
        return room(r, mix(sung(r, NOTE * 0.5, d, amp) * 0.9, *[at(bowl(r, NOTE * q, min(1.1, d - t + 0.3), 0.6) * 0.6, t) for t, q in rings], *[at(bead(r, 1000 - 60 * i) * 0.6, t) for i, t in enumerate(beads) if t < 1.9], gravity(r, d, 49, amp) * 0.4), "cave", 0.16)
    return make


for _k, _tail in ((1, ""), (3, "_3")):
    sound(ID + "r" + _tail, "ult")(_transfer(_k))


@sound(ID + "r_land", "soft")
def aboard(r):
    return room(r, mix(bowl(r, NOTE, 0.7, 0.4), hush(r, 0.4)), "deck")


@sound(ID + "land", "ult_land")
def arrival(r):
    # One stroke on the biggest bowl there is.
    return room(r, mix(burst(r, 1.1, 115, 33, 0.28) * 1.3, smack(r, 0.08, 250, 4500, 0.016), bowl(r, NOTE * 0.5, 1.35, 0.9, 0.0) * 1.0, bowl(r, NOTE * 1.5, 1.0, 0.5, 0.0) * 0.8), "hangar", 0.14)


@sound(ID + "fall", "land")
def fall(r):
    # Knees at 0.96 s, forehead at 1.35 s. Her planets click loose from 0.25 s, and drift off until 1.5 s.
    loose = mix(*[at(bead(r, 1050 - 60 * i) * (0.5 - 0.035 * i), 0.25 + 0.14 * i) for i in range(9)])
    return room(r, mix(sung(r, NOTE, 1.35, [(0, 0.8), (0.5, 0.5), (1.35, 0)]) * 0.5, loose, at(mix(thud(0.3, 125, 45, 0.08) * 1.1, cloth(r, 0.25, 1.0)), 0.94), at(mix(thud(0.2, 150, 60, 0.05) * 0.6, bowl(r, NOTE * 0.5, 0.75, 0.5) * 0.8), 1.35)), "cave", 0.16)
