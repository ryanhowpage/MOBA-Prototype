"""Sunken Temple (Accretor): cut stone grinding under water, and a bronze gong far below on the big moments."""
from build import sound
from kits.skins._sea import *
from studio import *

GONG = 98.0  # The temple's one gong.


def block(r, size=1.0, d=0.4):
    """A cut block set down on another."""
    f = r.uniform(150, 260) / size
    return mix(strike(r, "stone", f, d, 0.85, 3.4), strike(r, "stone", f * 2.6, 0.12, 0.9, 1.4) * 0.5, thump(0.32, 135 / size, 46, 0.09) * 0.9, smack(r, 0.04, 400, 3200, 0.009) * 0.5)


def grind(r, d, a=34, b=60, amp=None):
    """Stone dragged over stone."""
    slip = groan(r, d, glide(d, a, b), 1.0, amp or [(0, 0), (d * 0.3, 1), (d, 0)], (140, 330, 720))
    grit = bp(pink(r, d), 220, 1900) * slow(r, d, 26, 0.1, 1.0) * (line(d, *amp) if amp else bell(d, 0.4, 1.0))
    return mix(slip * 0.8, grit * 1.5)


def tumble(r, d, rate=20, amp=None):
    """Blocks rolling over each other, some big, most small."""
    return scatter(r, d, rate, lambda q: strike(q, "stone", q.uniform(190, 950), 0.16, 0.8, 2.2), amp, 0.7) * 0.8


def gong(r, f=GONG, d=2.2, hard=0.3):
    """Bronze heard through water: the shimmer comes up after the stroke."""
    t = tt(d)
    hum = sum(tone(np.full(n_of(d), f * k)) * g for k, g in ((1, 1.0), (1.007, 0.6), (1.52, 0.6), (2.03, 0.55), (2.74, 0.45), (3.41, 0.3)))
    edge = sum(tone(np.full(n_of(d), f * k)) * g for k, g in ((4.3, 0.3), (5.17, 0.26), (6.6, 0.18))) * (1 - np.exp(-t / 0.09))
    return ease_out(lp(hum * decay(d, d * 0.36, 0.006) + edge * decay(d, d * 0.2, 0.05), 1500) * 0.4 + strike(r, "bell", f * 2, d, hard, 0.35, 0.002) * 0.25, 0.4)


@sound("skins/accretor_sunken_temple_attack", "attack", 2)
def attack(r):
    return cut(room(r, mix(whoosh(r, 0.17, 110, 520, 0.8, 1.0, 0.8) * 0.7, at(mix(block(r, 0.9), splash(r, 0.3, 0.8) * 0.4), 0.045), at(tumble(r, 0.22, 34, [(0, 1), (0.22, 0.1)]), 0.07) * 0.5), "deck"), 0.58, 0.14)


@sound("skins/accretor_sunken_temple_q")
def gather(r):
    # The water turns, the stones come in with it and stack against him at 0.56 s.
    pull = under(wash(r, 0.75, [(0, 0.2), (0.5, 1), (0.75, 0)], 180, 1300, 0.7), 1500)
    return cut(room(r, mix(pull * 1.0, grind(r, 0.62, 30, 78, [(0, 0.3), (0.5, 1), (0.62, 0)]) * 0.7, tumble(r, 0.7, [(0, 12), (0.55, 60), (0.7, 14)], [(0, 0.4), (0.55, 1.2), (0.7, 0.3)]), bubbles(r, 0.6, 18, 520) * 0.5, at(block(r, 1.1), 0.56) * 0.8), "deck"), 0.95, 0.24)


@sound("skins/accretor_sunken_temple_q_impact", "hit", 2)
def gather_hit(r):
    return cut(room(r, mix(block(r, 0.8, 0.3), splash(r, 0.3, 0.6) * 0.5, tumble(r, 0.25, 40, [(0, 1), (0.25, 0)]) * 0.5), "deck"), 0.55, 0.14)


@sound("skins/accretor_sunken_temple_w")
def dense(r):
    # Three courses of wall set down one on the other, then the whole house settles.
    courses = mix(*[at(mix(block(r, 1.0 + 0.2 * i, 0.5), block(r, 0.75, 0.3) * 0.4), 0.04 + 0.12 * i) * (0.75 + 0.15 * i) for i in range(3)])
    return cut(room(r, mix(courses, at(grind(r, 0.6, 62, 26, [(0, 0), (0.1, 1), (0.6, 0)]), 0.3) * 0.9, splash(r, 0.4, 0.9) * 0.4, at(bubbles(r, 0.5, 14, 440, [(0, 1), (0.5, 0.2)]), 0.4) * 0.6), "cave", 0.18), 1.15, 0.29)


@sound("skins/accretor_sunken_temple_e")
def roll(r):
    # The temple goes over like a millwheel: a knock for every block that comes round.
    d = 0.85
    turns = mix(*[at(block(r, r.uniform(0.7, 1.0), 0.2), t) * a for t, a in ((0.0, 0.8), (0.17, 0.5), (0.31, 0.6), (0.43, 0.55), (0.54, 0.6), (0.65, 0.4))])
    return cut(room(r, mix(turns, grind(r, d, 40, 90, [(0, 0), (0.08, 1), (0.55, 1), (d, 0)]) * 1.0, wash(r, d, [(0, 0), (0.1, 1), (0.6, 0.8), (d, 0)], 300, 1900, 0.4) * 0.8), "deck"), 1.0, 0.25)


@sound("skins/accretor_sunken_temple_e_impact", "hit", 2)
def roll_hit(r):
    return cut(room(r, mix(block(r, 1.15, 0.45), splash(r, 0.4, 1.0) * 0.6, tumble(r, 0.35, 36, [(0, 1), (0.35, 0)]) * 0.6), "deck"), 0.6, 0.15)


@sound("skins/accretor_sunken_temple_r", "ult")
def core_collapse(r):
    # The columns lean at once, the water rushes in, everything comes down at 0.3 s, and the gong is struck by it.
    fall_ = mix(*[at(block(r, r.uniform(1.1, 1.8), 0.6), 0.26 + 0.035 * i + r.uniform(0, 0.02)) * (0.85 - 0.06 * i) for i in range(8)])
    heap = at(tumble(r, 1.0, [(0, 60), (0.4, 30), (1.0, 5)], [(0, 1.1), (1.0, 0.15)]), 0.3)
    return cut(room(r, mix(grind(r, 0.35, 40, 110, [(0, 0.5), (0.28, 1), (0.35, 0)]) * 0.9, wash(r, 0.6, [(0, 0.3), (0.3, 1), (0.6, 0)], 200, 1900, 0.55) * 0.9, fall_, heap * 0.8,
                           at(boom(r, 1.3, 96, 30, 0.34), 0.29) * 1.0, at(gong(r, GONG, 2.3), 0.31) * 1.3, at(bubbles(r, 1.2, [(0, 26), (1.2, 4)], 460), 0.5) * 0.6), "cave", 0.24), 2.1, 0.35)


@sound("skins/accretor_sunken_temple_passive_accrete_drop", "soft")
def knocked_loose(r):
    x = mix(*[at(block(r, 0.65, 0.22), t) * a for t, a in ((0.0, 0.5), (0.18, 1.0), (0.34, 0.45), (0.43, 0.22))])
    return cut(room(r, mix(x, at(bubbles(r, 0.4, 14, 700, [(0, 1), (0.4, 0.1)]), 0.1) * 0.5), "deck"), 0.75, 0.19)


@sound("skins/accretor_sunken_temple_passive_accrete", "soft")
def caught(r):
    return cut(room(r, mix(bloop(r, 240, 0.16, 1.1) * 0.7, grind(r, 0.16, 60, 120) * 0.5, at(block(r, 0.75, 0.3), 0.13), at(gong(r, GONG * 2, 0.6), 0.14) * 0.35), "deck"), 0.6, 0.15)


@sound("skins/accretor_sunken_temple_pickup", "soft")
def picked_up(r):
    return room(r, mix(bloop(r, 380, 0.1, 1.0) * 0.6, at(block(r, 0.6, 0.22), 0.08), at(bloop(r, 620, 0.08, 1.0), 0.16) * 0.5), "tight")


@sound("skins/accretor_sunken_temple_fall", "land")
def fall(r):
    # The dome drops, the shoulders slide off, and he sits down into the heap at 0.87 s.
    down = mix(block(r, 1.6, 0.7), boom(r, 0.8, 92, 34, 0.18) * 0.7, splash(r, 0.7, 1.3) * 0.5)
    return cut(room(r, mix(grind(r, 0.87, 70, 24, [(0, 0.3), (0.5, 1), (0.87, 0.3)]) * 0.8, at(block(r, 1.0), 0.3) * 0.6, at(mix(block(r, 1.3), block(r, 1.1)), 0.55) * 0.7, at(down, 0.87) * 1.1, at(tumble(r, 0.9, [(0, 40), (0.9, 4)], [(0, 1), (0.9, 0.1)]), 0.89) * 0.7), "cave", 0.2), 1.75, 0.35)


@sound("skins/accretor_sunken_temple_death")
def ends(r):
    # The gong once more, from far down; then a crab on the stones.
    feet = mix(*[at(strike(r, "stone", r.uniform(1300, 1900), 0.04, 0.8, 0.8), 1.15 + 0.06 * i) * (0.5 - 0.04 * i) for i in range(8)])
    return cut(room(r, mix(under(gong(r, GONG * 0.75, 1.7), 900) * 1.0, bubbles(r, 1.1, [(0, 22), (1.1, 4)], 400) * 0.6, feet * 0.6), "cave", 0.22), 1.7, 0.35)
