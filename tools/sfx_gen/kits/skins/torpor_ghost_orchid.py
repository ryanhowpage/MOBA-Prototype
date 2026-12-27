"""Ghost Orchid, Torpor's Deep Space skin: a breathy glass harp, dew that drops
off the roots, and petals that move like silk. No bell, no wind."""
from build import sound
from studio import *
from kits.skins._night import harp

NAME = "skins/torpor_ghost_orchid_"
# Her chord, open and a little sad.
CHORD = (587.3, 880.0, 987.8, 1318.5)


def dew(r, f=1500):
    """One drop off a root into still water: a tick, and the ring under it bends up."""
    d = 0.16
    drop = tone(glide(d, f * 0.72, f * 1.18, 0.6)) * decay(d, 0.032, 0.002)
    return mix(drop * 0.75, bp(white(r, 0.012), 2500, 9000) * decay(0.012, 0.002, 0.0003) * 0.6, at(tone(glide(0.12, f * 1.1, f * 1.45)) * decay(0.12, 0.02, 0.002) * 0.25, 0.05))


def drops(r, d, rate=9, amp=None):
    return scatter(r, d, rate, lambda q: dew(q, q.uniform(1100, 2300)), amp or [(0, 1), (d, 0.3)], 0.4)[:n_of(d + 0.1)] * 0.7


def petal(r, d=0.22, lo=900, hi=3400, amp=None):
    """A heavy petal turning over: silk against silk."""
    x = sweep_filter(white(r, d), line(d, (0, lo), (d * 0.45, hi), (d, lo * 0.9)), 1.1) * slow(r, d, 55, 0.25, 1.0)
    folds = scatter(r, d, 60, lambda q: bp(white(q, 0.014), 1500, 5200) * bell(0.014, 0.3, 1.4) * 1.6, None, 0.4)[:n_of(d)]
    return (x * 1.3 + folds * 0.5) * (line(d, *amp) if amp else bell(d, 0.4, 1.5))


def breath(r, d, lo=380, hi=1300, peak=0.35):
    return sweep_filter(pink(r, d), lo + (hi - lo) * bell(d, peak, 1.4), 1.2) * bell(d, peak, 1.3) * 1.6


def chord(r, d, notes=CHORD, gap=0.05, amp=None):
    return mix(*[at(harp(r, f, d - gap * i, amp) * (1.0 - 0.14 * i), gap * i) for i, f in enumerate(notes)]) * 0.6


@sound(NAME + "attack", "attack", 3)
def attack(r):
    k = r.uniform(0.96, 1.04)
    return room(r, mix(petal(r, 0.14, 900, 3800) * 1.1, breath(r, 0.18) * 0.7, thud(0.12, 175, 90, 0.03) * 0.5, at(harp(r, 1174.7 * k, 0.26) * 0.7, 0.01), at(dew(r, 1700 * k), 0.05) * 0.5), "tight")


@sound(NAME + "hit", "hit", 2)
def attack_hit(r):
    return room(r, mix(thud(0.16, 175, 82, 0.04, 1.2) * 0.9, petal(r, 0.16, 700, 3000, [(0, 1), (0.16, 0)]) * 1.1, dew(r, r.uniform(1300, 1600)) * 0.8), "tight")


@sound(NAME + "q")
def wingbeat(r):
    # Drawn back until 0.05 s, clapped by 0.12 s: four big petals at once.
    clap = mix(petal(r, 0.36, 420, 2600) * 1.7, thud(0.36, 130, 52, 0.10, 1.3) * 0.9, breath(r, 0.5, 260, 1300, 0.2) * 1.4)
    return room(r, mix(petal(r, 0.1) * 0.5, at(clap, 0.045), at(chord(r, 0.7, (587.3, 880.0), 0.03), 0.06) * 0.7, at(drops(r, 0.45, 14), 0.16) * 0.7), "deck")


@sound(NAME + "q_impact", "hit", 2)
def wingbeat_hit(r):
    return room(r, mix(thud(0.24, 150, 66, 0.06, 1.2), petal(r, 0.22, 600, 3000, [(0, 1), (0.22, 0)]) * 1.4, at(drops(r, 0.2, 18), 0.03) * 0.8), "tight")


@sound(NAME + "w")
def bud(r):
    # Five petals close one over the other by 0.5 s, and the glass holds its breath inside.
    shut = mix(*[at(petal(r, 0.2, 700 + 130 * i, 2600 + 260 * i) * (0.8 + 0.1 * i), 0.02 + 0.09 * i) for i in range(5)])
    return room(r, mix(shut * 1.2, at(thud(0.2, 150, 80, 0.05) * 0.5, 0.46), at(chord(r, 0.8, (440.0, 587.3, 880.0), 0.07), 0.14) * 1.0, at(dew(r, 1250), 0.52) * 0.6), "deck")


@sound(NAME + "w_mend", "soft")
def bud_opens(r):
    up = mix(*[at(petal(r, 0.2, 800, 3300) * (1 - 0.12 * i), 0.05 * i) for i in range(4)])
    return room(r, mix(up, chord(r, 0.95, (587.3, 740.0, 880.0, 1174.7), 0.06) * 1.2, at(drops(r, 0.4, 14), 0.12) * 0.8), "deck")


@sound(NAME + "e")
def drift(r):
    # Up at 0.05 s, three slow beats, down at 0.5 s with a drop.
    beats = mix(*[at(mix(petal(r, 0.2, 500, 2500), breath(r, 0.2, 200, 900) * 0.8) * a, t) for t, a in ((0.02, 1.1), (0.18, 0.8), (0.34, 0.7))])
    return room(r, mix(beats * 1.2, at(harp(r, 880.0, 0.6), 0.04) * 0.5, at(harp(r, 987.8, 0.5), 0.2) * 0.4, drops(r, 0.55, 11, [(0, 0.3), (0.3, 1), (0.55, 0.4)]) * 0.7, at(mix(thud(0.18, 130, 68, 0.05) * 0.6, petal(r, 0.2, 500, 1900) * 0.8), 0.5)), "deck")


@sound(NAME + "r", "ult")
def night_garden(r):
    # Everything opens: the petals, and one more glass for each.
    d = 1.0
    opens = mix(*[at(petal(r, 0.26, 450 + 90 * i, 2400 + 300 * i), 0.09 * i) for i in range(6)])
    return cut(room(r, mix(opens * 1.1, breath(r, 0.9, 220, 1500, 0.6) * 1.0, chord(r, d, (440.0, 587.3, 880.0, 1174.7), 0.13, None) * 1.5, thud(0.5, 95, 50, 0.13) * 0.7), "cave", 0.2), 1.3, 0.35)


@sound(NAME + "r_land", "ult_land")
def night_garden_land(r):
    # The flowers are open; dew comes off the hanging roots for as long as it lasts.
    d = 2.3
    first = mix(burst(r, 0.7, 105, 42, 0.18) * 0.9, petal(r, 0.5, 380, 2600, [(0, 1), (0.5, 0)]) * 1.6, breath(r, 0.8, 260, 1500, 0.12) * 1.2)
    glass_ = mix(chord(r, d, (587.3, 880.0, 1318.5), 0.10, None), at(chord(r, 1.4, (493.9, 740.0, 987.8), 0.12), 0.75) * 0.8)
    return cut(room(r, mix(first, glass_ * 1.1, at(drops(r, d - 0.3, [(0, 16), (d - 0.3, 5)], [(0, 1), (d - 0.3, 0.1)]), 0.15) * 1.0, breath(r, d, 240, 620, 0.3) * 0.6), "cave", 0.24), 2.1, 0.6)


@sound(NAME + "passive", "soft")
def closes(r):
    # A bud closes over somebody's head: two falling notes and a breath out.
    return cut(room(r, mix(harp(r, 880.0, 0.6) * 0.8, at(harp(r, 659.3, 0.8), 0.15) * 0.8, petal(r, 0.35, 700, 2400) * 0.7, at(breath(r, 0.7, 300, 900, 0.3), 0.18) * 0.9, at(dew(r, 1150), 0.42) * 0.5), "cave", 0.2), 1.1, 0.35)


@sound(NAME + "wake", "hit")
def wake(r):
    # The glass slips, and the petals fly.
    return room(r, mix(thud(0.26, 165, 60, 0.07), petal(r, 0.22, 700, 4200, [(0, 1), (0.22, 0)]) * 1.5, tone(glide(0.35, 1318.5, 1040)) * decay(0.35, 0.08, 0.002) * 0.6, shards(r, 0.3, [(0, 60), (0.3, 6)], 2300, None, 0.5, "glass") * 0.45), "tight")


@sound(NAME + "fall", "land")
def fall(r):
    # Her petals come off one after another; she kneels, lies down, and a drop falls by the new bud.
    lets_go = mix(*[at(mix(petal(r, 0.22, 600, 2600) * 0.9, dew(r, 1500 - 130 * i) * 0.45), t) for i, t in enumerate(PETALS)])
    knees = mix(thud(0.22, 130, 62, 0.05, 1.1) * 0.7, petal(r, 0.25, 400, 1700) * 0.8)
    body = mix(thud(0.34, 112, 46, 0.09, 1.3) * 1.1, petal(r, 0.4, 380, 1900) * 1.1)
    return cut(room(r, mix(lets_go, at(knees, KNEES), at(body, DOWN), at(harp(r, 659.3, 0.8), 0.25) * 0.35, at(harp(r, 440.0, 0.9), DOWN - 0.1) * 0.5, at(dew(r, 1700), 1.62) * 0.5), "deck", 0.18), 1.8, 0.2)


# When the petals let go, the knees touch and the body lies down (s into the death).
PETALS = (0.10, 0.27, 0.44, 0.61)
KNEES = 0.75
DOWN = 1.30
