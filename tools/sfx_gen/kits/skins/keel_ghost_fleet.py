"""Ghost Fleet, Keel's Flagship skin: a deckhand under creaking rope, then an
admiral piped aboard, then the figurehead of a fleet whose guns still answer
him from a long way out."""
from kits.keel import anchor
from kits.skins._harbor import *
from studio import *

NAME = "skins/keel_ghost_fleet_"
each = forms_of(NAME)
BELL = {1: 349.2, 2: 293.7, 3: 233.1}


def aboard(r, form, d=0.35, up=1.0):
    """Nothing, then the bosun's pipe, softly."""
    if form == 1:
        return np.zeros(10)
    return lp(pipe(r, d, [1760 * up, 2217 * up, 1975 * up]), 3200)


def guns(r, form, count=3, gap=0.08):
    """The fleet's answer: only the figurehead has one."""
    return broadside(r, count, gap, 1.1, 700) if form == 3 else np.zeros(10)


def ghost(r, form, d, amp=None):
    """Cold wind through sails that are not there."""
    x = sweep_filter(pink(r, d), glide(d, 420, 880), 3.0) * 1.6 + lp(pink(r, d), 260)
    return x * (line(d, *amp) if amp else bell(d, 0.4, 1.1)) * (0, 0.3, 0.6, 0.9)[form]


@each("attack", "attack", 3)
def attack(r, form):
    size = (0, 0.62, 0.75, 0.92)[form]
    return cut(room(r, mix(whoosh(r, 0.2, 125, 600, 0.8) * 0.7, rope(r, 0.12) * 0.4, at(mix(under(anchor(r, size, 0.32, 0.22), 2600), thump(0.32, 140 / size ** 0.5, 46, 0.09)), 0.035), at(ghost(r, form, 0.35), 0.03) * 0.7), "deck"), 0.45, 0.1)


@each("q")
def heave_line(r, form):
    # The line flies (0 to 0.4 s), comes taut, and is hauled in two pulls to the pipe.
    fly = mix(whoosh(r, 0.42, 240, 1200, 0.35) * 0.7, rope(r, 0.4, 120, 170) * 0.4, ghost(r, form, 0.42))
    taut = mix(strike(r, "wood", 190, 0.3, 0.8, 2.5), thump(0.25, 125, 58, 0.07), smack(r, 0.05, 700, 5500, 0.01) * 0.7)
    pull = lambda: mix(rope(r, 0.26, 58, 100, [(0, 0), (0.05, 1), (0.26, 0)]), cloth(r, 0.2, 0.8) * 0.5)
    return cut(room(r, mix(fly, at(taut, 0.39), at(pull(), 0.46), at(pull(), 0.74), at(aboard(r, form, 0.4), 0.42) * 0.5), "deck"), 1.15, 0.2)


@each("w")
def hulls_close(r, form):
    # A leap, and a ship's side stands up in front of them at 0.2 s.
    side = mix(*[at(mix(strike(r, "wood", 150 + 32 * i, 0.3, 0.75, 3.0), thump(0.2, 135, 58, 0.06) * 0.5), 0.045 * i) for i in range(4)])
    return cut(room(r, mix(whoosh(r, 0.32, 140, 720, 0.6) * 0.8, cloth(r, 0.3, 0.9) * 0.5, at(side, 0.2) * 1.1, at(rope(r, 0.5, 50, 85), 0.3) * 0.5, at(ghost(r, form, 0.7), 0.2), at(ship_bell(r, BELL[form], 0.8, 0.4), 0.27) * 0.4), "deck"), 1.05, 0.25)


@each("e")
def casts_it(r, form):
    # Swung out, and the cable runs while it hangs and falls.
    drop = whoosh(r, 0.6, 200, 720, 0.93, 1.6, 0.7) * line(0.6, (0, 0), (0.35, 0.2), (0.6, 1))
    return cut(room(r, mix(whoosh(r, 0.32, 110, 600, 0.5, 0.9, 0.8), at(chain(r, 0.55, [(0, 20), (0.55, 60)], 1500, 1.4, [(0, 0.3), (0.55, 1)]), 0.04) * (0.8, 0.8, 0.6, 0.4)[form], rope(r, 0.5, 60, 140) * 0.5, at(drop, 0.05) * 0.8, ghost(r, form, 0.62, [(0, 0.2), (0.5, 1), (0.62, 0)])), "deck"), 0.72, 0.12)


@each("e_land", "land")
def fathoms(r, form):
    # Into deck, then into water, then a ship goes down with it.
    hit = mix(burst(r, 0.9, 104, 34, 0.22), anchor(r, 1.0 + 0.12 * form, 1.2, 0.6) * (1.0, 1.0, 0.7, 0.6)[form], splash(r, 0.8, 1.0 + 0.2 * form) * (0.2, 0.2, 0.8, 1.0)[form])
    timbers = mix(*[at(strike(r, "wood", r.uniform(140, 420), 0.2, 0.85, 1.6), r.uniform(0.02, 0.3)) * 0.4 for _ in range(4 * form)])
    return cut(room(r, mix(hit, timbers, at(rope(r, 0.5, 90, 45), 0.05) * 0.5, at(ghost(r, form, 0.8, [(0, 1), (0.8, 0)]), 0.05), at(bubbles(r, 0.5, 18, 420), 0.35) * (0, 0, 0.4, 0.5)[form]), "hangar", 0.2), 1.3, 0.35)


@each("r", "ult", 1, (2, 3))
def the_fleet(r, form):
    # The bell, the pipe, masts coming up out of the water round him; the figurehead's fleet fires.
    masts = mix(*[at(mix(strike(r, "wood", 115 * 1.09 ** i, 0.35, 0.7, 3.0), splash(r, 0.35, 1.0) * 0.4), 0.2 + 0.08 * i) * (0.6 + 0.06 * i) for i in range(5)])
    sails = mix(*[at(cloth(r, 0.3, 1.0), 0.45 + 0.12 * i) * 0.8 for i in range(3)])
    ring = mix(ship_bell(r, BELL[form], 1.5), at(ship_bell(r, BELL[form], 1.3), 0.28) * 0.7)
    choir = swell(r, 1.6, [73.4, 110, 146.8] if form == 2 else [58.3, 87.3, 116.5, 174.6], [(0, 0), (0.3, 1), (1.0, 0.7), (1.6, 0)], 620)
    return cut(room(r, mix(whoosh(r, 0.34, 110, 520, 0.7), at(ring, 0.15) * 0.6, masts, sails, at(choir, 0.2) * 0.7, at(ghost(r, form, 1.4), 0.2) * 0.8, at(aboard(r, form, 0.5), 0.35) * 0.4, at(guns(r, form, 5, 0.1), 0.62) * 1.1), "hangar"), 2.05, 0.45)


@each("passive_escort_aura", "soft")
def watch(r, form):
    # One stroke of the watch bell with rope behind it.
    return cut(room(r, mix(ship_bell(r, BELL[form] * 1.5, 0.8, 0.35) * 0.8, rope(r, 0.3) * 0.4, ghost(r, form, 0.6) * 0.6), "deck"), 0.75, 0.25)


@each("fall", "land")
def goes_under(r, form):
    # A salute at 0.29 s, down on his knees at 0.93 s, a mast under at 0.86, 1.06 and 1.26 s,
    # and the flag comes down over him by 1.57 s as the bell is struck once.
    knees = mix(anchor(r, 0.9 + 0.1 * form, 0.8, 0.4) * 0.6, thump(0.5, 125, 44, 0.12))
    wet = (0.35, 0.35, 0.6, 0.8)[form]
    masts = mix(*[at(mix(strike(r, "wood", 210 - 34 * i, 0.25, 0.7, 2.6), splash(r, 0.45, 0.8 + 0.15 * i) * wet), 0.86 + 0.2 * i) * (0.6 + 0.15 * i) for i in range(3)])
    flag = mix(cloth(r, 0.3, 1.0), at(cloth(r, 0.2, 0.7), 0.14) * 0.6)
    return cut(room(r, mix(at(cloth(r, 0.25, 0.8), 0.12) * 0.6, at(rope(r, 0.9, 110, 48), 0.1) * 0.7, at(ghost(r, form, 1.3), 0.2), at(knees, 0.93), masts, at(flag, 1.3) * 0.8, at(ship_bell(r, BELL[form], 0.65, 0.3), 1.55) * 0.4), "deck"), 2.15, 0.4)
