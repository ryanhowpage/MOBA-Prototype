"""Ouroboros (Retrograde): a dry rattle, scales sliding over the deck, and a
bronze gong played backward. Slots and timing are Retrograde's own
(kits/retrograde.py)."""
from build import sound
from studio import *
from kits.skins._burning import fit
from kits.skins._myths import gong
from kits.retrograde import back

ID = "skins/retrograde_ouroboros_"


def rattle(r, d, rate=48, amp=None, f=2600):
    """The tail: hollow horn rings knocked together, dry and very even."""
    out = np.zeros(n_of(d + 0.05))
    t = 0.0
    curve = amp or [(0, 0.2), (d * 0.3, 1), (d, 0)]
    fast = rate if not np.isscalar(rate) else np.full(n_of(d), float(rate))
    while t < d:
        k = 0.012
        g = np.interp(t, [p[0] for p in curve], [p[1] for p in curve]) * r.uniform(0.7, 1.0)
        c = (bp(white(r, k), f * 0.7, f * 1.7) * decay(k, 0.0028, 0.0003) * 2.2 + bp(white(r, k), f * 0.25, f * 0.4) * decay(k, 0.004, 0.0003) * 1.2) * g
        i = n_of(t) if t > 0 else 0
        out[i:i + len(c)] += c[:len(out) - i]
        t += r.uniform(0.92, 1.08) / fast[min(i, len(fast) - 1)]
    return out


def slither(r, d, lo=900, hi=2600, waves=7, amp=None):
    """Belly scales drawn over steel: a long soft scrape that comes in waves."""
    t = tt(d)
    wave_ = 0.45 + 0.55 * np.sin(np.pi * waves * t / d) ** 2
    x = sweep_filter(white(r, d), lo + (hi - lo) * wave_, 1.5) * 1.5 + bp(pink(r, d), 260, 900) * 0.5
    grain = 0.55 + 0.45 * np.sign(np.sin(2 * np.pi * np.cumsum(np.full(n_of(d), 85.0) * slow(r, d, 8, 0.7, 1.3)) / SR))
    return x * grain * wave_ * (line(d, *amp) if amp else bell(d, 0.45, 1.0))


def hiss(r, d, amp=None):
    return (bp(white(r, d), 3000, 8500) * 1.3 + bp(white(r, d), 1400, 3000) * 0.4) * (line(d, *amp) if amp else bell(d, 0.3, 1.2))


def fangs(r, a=1.0):
    """Jaws shut on something hard."""
    return mix(strike(r, "wood", 1050 * r.uniform(0.96, 1.05), 0.07, 0.95, 0.5), at(strike(r, "wood", 780, 0.07, 0.95, 0.5), 0.016), smack(r, 0.05, 700, 6500, 0.009) * 0.8, thud(0.14, 220, 92, 0.034) * 0.9) * a


def drawn(r, f, d, a=1.0):
    """The gong backward: it swells out of nothing and stops dead."""
    return back(gong(r, f, d, 0.7, 0.15)) * a


@sound(ID + "attack", "attack", 2)
def attack(r):
    # The head flicks out, bites at 0.05 s.
    return fit(room(r, mix(hiss(r, 0.09) * 0.7, whoosh(r, 0.16, 500, 2600, 0.35, 1.5, 0.3) * 0.7, at(fangs(r), 0.05), at(rattle(r, 0.12, 60, [(0, 0.6), (0.12, 0)]), 0.08) * 0.4), "tight"), 0.3)


@sound(ID + "q")
def return_path(r):
    # It uncoils off his back, lets go at 0.12 s and slides away through the air.
    go = mix(slither(r, 0.6, 1100, 3400, 6, [(0, 0.5), (0.05, 1), (0.6, 0)]) * 1.3, gong(r, 294, 0.6, 0.5, 0.1) * 0.5, thud(0.14, 220, 100, 0.035), rattle(r, 0.5, 38, [(0, 0.8), (0.5, 0)]) * 0.5)
    return fit(room(r, mix(drawn(r, 294, 0.14, 0.6), at(go, 0.11)), "deck"), 0.76)


@sound(ID + "turn")
def turns_back(r):
    # It lets go of its tail, turns, and comes home faster and faster.
    d = 0.6
    return fit(room(r, mix(hiss(r, 0.22) * 0.9, at(slither(r, d, 1000, 3000, 9, [(0, 0.2), (0.45, 1), (d, 0)]), 0.04) * 1.2, at(rattle(r, d, glide(d, 26, 64), [(0, 0.3), (0.5, 1), (d, 0)]), 0.03) * 0.6, drawn(r, 220, d, 0.5)), "deck"), 0.7)


@sound(ID + "q_impact", "hit", 2)
def ring_bites(r):
    return fit(room(r, mix(fangs(r, 1.1), at(hiss(r, 0.14), 0.02) * 0.5, strike(r, "bell", 587 * r.uniform(0.97, 1.03), 0.24, 0.7, 0.2) * 0.35), "tight"), 0.3)


@sound(ID + "w")
def take_it_back(r):
    # One long backward gong with him inside it, shut at 0.42 s by its own jaws.
    d = 0.42
    return fit(room(r, mix(drawn(r, 196, d, 1.1), slither(r, d, 900, 3200, 5, [(0, 0.2), (0.38, 1), (d, 0)]) * 0.9, back(rattle(r, d, 44, [(0, 1), (d, 0.1)])) * 0.5, at(mix(fangs(r, 1.1), gong(r, 392, 0.5, 0.4, 0.1) * 0.45), d)), "deck"), 0.92)


@sound(ID + "undo", -16.0)
def undo(r):
    return fit(room(r, mix(back(hiss(r, 0.18)) * 0.9, at(rattle(r, 0.3, 52, [(0, 1), (0.3, 0)]), 0.15) * 0.8, at(strike(r, "wood", 820, 0.06, 0.7, 0.5), 0.15)), "tight"), 0.48)


@sound(ID + "e")
def cut_ahead(r):
    # A strike: a hiss, the length of it going by, and the jaws at 0.17 s.
    return fit(room(r, mix(hiss(r, 0.2, [(0, 0.2), (0.03, 1), (0.2, 0.2)]), whoosh(r, 0.24, 500, 3000, 0.35, 1.7, 0.4), slither(r, 0.26, 1500, 4200, 3) * 0.8, at(fangs(r, 1.2), 0.17)), "tight"), 0.46)


@sound(ID + "e_impact", "hit", 2)
def bitten(r):
    # Two fangs, one hair apart.
    f = r.uniform(0.96, 1.04)
    return fit(room(r, mix(fangs(r, 1.1), at(fangs(r, 0.8), 0.045), smack(r, 0.07, 900, 7000, 0.012) * 0.7, strike(r, "steel", 1480 * f, 0.18, 0.9, 0.2) * 0.35), "tight"), 0.32)


@sound(ID + "r", "ult")
def walk_it_back(r):
    # The rattle builds round them, the gong is drawn backward, and it closes at 0.36 s.
    d = 0.36
    shut = mix(gong(r, 98, 1.3, 0.8, 0.3) * 1.3, gong(r, 196, 0.8, 0.5, 0.15) * 0.4, fangs(r, 1.2), thud(0.35, 165, 54, 0.09))
    return fit(room(r, mix(rattle(r, d, glide(d, 24, 78), [(0, 0.4), (d, 1)]) * 0.9, drawn(r, 98, d, 1.1), slither(r, d, 700, 2200, 3, [(0, 0.3), (d, 1)]) * 0.7, at(shut * 1.3, d), at(rattle(r, 0.6, 60, [(0, 0.7), (0.6, 0)]), d + 0.08) * 0.45), "deck"), 1.5)


@sound(ID + "walk", "land")
def dragged_back(r):
    # A second of scales going round them the wrong way, then it lies still.
    d = 0.94
    run = mix(slither(r, d, 900, 3000, 11, [(0, 0), (0.06, 1), (0.8, 0.8), (d, 0)]) * 1.3, rattle(r, d, line(d, (0, 30), (0.4, 66), (d, 18)), [(0, 0.3), (0.3, 0.8), (d, 0.3)]) * 0.55, drawn(r, 147, d, 0.6))
    stop = mix(gong(r, 147, 0.5, 0.7, 0.1) * 0.8, fangs(r), thud(0.28, 160, 58, 0.075))
    return fit(room(r, mix(run * 0.8, at(stop * 1.3, 0.97)), "deck"), 1.42)


@sound(ID + "passive", "soft", 2)
def retraced(r):
    # Out of their own prints: a slide, a rattle, a bite.
    return fit(room(r, mix(slither(r, 0.24, 1100, 3000, 3), at(rattle(r, 0.2, 58), 0.05) * 0.6, at(fangs(r, 0.9), 0.2)), "tight"), 0.44)


@sound(ID + "fall", "land")
def fall(r):
    # The snake lets go and hangs, his knees give, it winds once round him
    # and lays its head down; the rattle stops last.
    let_go = mix(gong(r, 220, 0.7, 0.5, 0.15) * 0.6, hiss(r, 0.3) * 0.5)
    knees = mix(thud(0.22, 160, 66, 0.055), strike(r, "plate", 340, 0.2, 0.7, 0.3) * 0.5, cloth(r, 0.3, 0.7) * 0.6)
    wind = slither(r, 0.85, 700, 2000, 8, [(0, 0.2), (0.3, 1), (0.85, 0)])
    body = mix(thud(0.4, 120, 46, 0.1) * 1.2, strike(r, "plate", 300, 0.3, 0.7, 0.4) * 0.5, cloth(r, 0.25, 0.8) * 0.5)
    return fit(room(r, mix(let_go * 0.7, at(knees, 0.72) * 0.8, at(wind, 0.66) * 0.8, at(body, 1.16) * 1.2, at(rattle(r, 0.5, glide(0.5, 50, 9), [(0, 0.9), (0.5, 0.25)]), 1.2) * 0.6, at(strike(r, "wood", 640, 0.08, 0.6, 0.6), 1.55) * 0.5), "deck"), 1.8, 0.12)
