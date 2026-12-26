"""Heavyweight (Coil): a speed bag in an empty gym, then the ringside bell and
the first rows, then a full arena that counts to ten. His current is only the
hum in the ropes."""
from build import sound
from kits.skins._loud import *
from studio import *

own = staged("coil_heavyweight")
BELL = 830.6
# The bell of his death, after he has sat down (dies() in his effects rings with it).
RINGS = (1.12, 1.44, 1.76)


def bag(r, times, f=1.0):
    """A speed bag: leather on a wooden board, one slap and its two bounces."""
    def slap():
        return mix(bp(white(r, 0.05), 500 * f, 3600) * decay(0.05, 0.007, 0.0004) * 2.4, strike(r, "wood", 230 * f * r.uniform(0.96, 1.05), 0.09, 0.8, 1.6) * 0.9)
    return mix(*[at(slap() * (1.0 if i % 3 == 0 else 0.6), t) for i, t in enumerate(times)])


def rope(r, f=98.0, d=0.5):
    """A ring rope pulled and let go: a slack low twang."""
    t = tt(d)
    return mix(lp(tone(f * (1 + 0.05 * np.exp(-t / 0.06)), shape="saw") * decay(d, d * 0.28, 0.003), 1300), strike(r, "steel", f * 9, 0.12, 0.8, 0.08) * 0.25)


def shoes(r, times):
    """Boxing boots on canvas."""
    return mix(*[at(mix(bp(white(r, 0.07), 1400, 5200) * decay(0.07, 0.014, 0.004) * 1.2, thump(0.12, 150, 74, 0.03) * 0.8), t) for t in times])


def house(r, f, d, amp=None):
    """Nobody, the first rows, then all of them."""
    return np.zeros(n_of(d)) if f == 1 else crowd(r, d, amp, 0.5 * f) * (0.35 if f == 2 else 0.7)


def shout(r, f0, d=0.22):
    """A thousand people on one word."""
    n = [f0 * k * r.uniform(0.97, 1.03) for k in (0.5, 0.75, 1.0, 1.26)]
    return mix(choir(r, n, d, "ah", "oo", [(0, 0), (0.025, 1), (d * 0.6, 0.7), (d, 0)]), bp(pink(r, d), 500, 2400) * bell(d, 0.25, 1.0) * 0.9)


@own("attack", "attack", 3)
def attack(r, f):
    # Two quick jabs' worth of glove; from the lights on, the rope hums with it.
    v = r.uniform(0.92, 1.1)
    x = mix(whoosh(r, 0.09, 400, 2000, 0.7) * 0.5, at(glove(r, 0.8 + 0.2 * f, v), 0.03))
    if f > 1:
        x = mix(x, at(rope(r, 98 * v, 0.3), 0.04) * 0.35)
    if f > 2:
        x = mix(x, at(arc(r, 0.12, 0.5), 0.035) * 0.35)
    return room(r, x, "tight" if f == 1 else "deck")


@own("q")
def round_house(r, f):
    # A hook that goes all the way round, dragging the ropes after it.
    x = mix(whoosh(r, 0.42, 260, 1700, 0.5, 1.2, 0.7), bag(r, tight_roll(0.0, 0.34, 0.075, 0.045), 1.0) * 0.8, at(glove(r, 1.1), 0.33), at(rope(r, 87, 0.6), 0.3) * 0.7)
    if f > 1:
        x = mix(x, at(ring_bell(r, BELL, 0.6), 0.33) * 0.45)
    return room(r, mix(x, at(house(r, f, 0.8), 0.25)), "deck", 0.18)


@own("w")
def hoist(r, f):
    # Up on his toes with both gloves over his head: they come down at 0.25 s.
    x = mix(shoes(r, (0.0, 0.08)), whoosh(r, 0.27, 200, 1300, 0.9) * 0.9, bag(r, tight_roll(0.02, 0.24, 0.06, 0.03), 1.25) * 0.55)
    if f > 1:
        x = mix(x, at(plasma(r, 0.25, 98, 0.4, [(0, 0), (0.24, 1), (0.25, 0)]), 0.0) * 0.4)
    return room(r, mix(x, house(r, f, 0.4, [(0, 0.2), (0.25, 1), (0.4, 0)])), "deck")


@own("w_land", "land")
def canvas(r, f):
    # Both gloves on the canvas: the whole ring jumps, and its ropes with it.
    x = mix(glove(r, 1.9, 0.8) * 1.2, strike(r, "wood", 78, 0.5, 0.7, 3.0) * 0.9, burst(r, 0.6, 120, 42, 0.12) * 0.8, at(mix(rope(r, 73, 0.6), rope(r, 110, 0.5) * 0.7), 0.02) * 0.8)
    if f > 1:
        x = mix(x, at(ring_bell(r, BELL, 0.9), 0.03) * 0.5)
    if f > 2:
        x = mix(x, arc(r, 0.35, 0.8) * 0.4)
    return room(r, mix(x, at(house(r, f, 0.9), 0.05)), "deck" if f < 3 else "hangar")


@own("e")
def the_right(r, f):
    # Footwork, the gloves knocked together twice, and he is winding up the right.
    x = mix(shoes(r, (0.0, 0.11, 0.22)), at(glove(r, 0.7, 1.25), 0.1) * 0.8, at(glove(r, 0.8, 1.2), 0.24), at(bag(r, tight_roll(0.0, 0.4, 0.07, 0.035), 1.1), 0.26) * (0.8 if f == 1 else 0.45))
    if f > 1:
        x = mix(x, at(plasma(r, 0.5, 110, 0.45, [(0, 0), (0.35, 1), (0.5, 0)]), 0.2) * 0.5, at(ring_bell(r, BELL * 1.12, 0.4), 0.24) * 0.3)
    if f > 2:
        x = mix(x, claps(r, (0.1, 0.24, 0.38), 0.7))
    return room(r, x, "deck", 0.18)


@own("r", "ult")
def last_round(r, f):
    # The bell; then the ropes snap in on everybody and it all meets in the middle.
    x = mix(ring_bell(r, BELL, 1.0), at(whoosh(r, 0.3, 300, 1900, 0.8), 0.0) * 0.8, at(mix(glove(r, 2.1, 0.75) * 1.3, burst(r, 0.8, 125, 40, 0.18)), 0.24), at(rope(r, 65, 0.9), 0.24) * 0.9)
    if f == 1:
        x = mix(x, at(bag(r, tight_roll(0, 0.9, 0.05, 0.12)), 0.34) * 0.7)
    else:
        x = mix(x, at(ring_bell(r, BELL, 0.9), 0.24) * 0.6, at(ring_bell(r, BELL, 0.9), 0.5) * 0.6)
    if f == 2:
        x = mix(x, at(house(r, 2, 1.7, [(0, 0), (0.15, 1), (0.8, 0.8), (1.7, 0)]), 0.25) * 1.3)
    if f == 3:
        # Eight, nine, ten.
        x = mix(x, at(arc(r, 0.5, 1.0), 0.24) * 0.5, at(house(r, 3, 2.2, [(0, 0), (0.15, 0.7), (1.3, 0.7), (1.5, 1), (2.2, 0)]), 0.25),
                *[at(mix(shout(r, n, w), claps(r, (0.0,), 0.6), glove(r, 1.2, 0.8) * 0.4), t) * 1.1 for n, t, w in ((330, 0.72, 0.25), (330, 1.09, 0.25), (440, 1.46, 0.7))])
    return cut(room(r, x, "deck" if f == 1 else "hangar", 0.18), 2.9, 0.6)


@own("passive_chain_shock", "soft")
def bell_shock(r, f):
    # Five in a row: ding, and the current jumps along the row.
    x = mix(ring_bell(r, BELL * 1.26, 0.55), at(arc(r, 0.22, 0.5), 0.02) * (0.3 + 0.1 * f), glove(r, 0.8) * 0.6)
    if f > 1:
        x = mix(x, at(ring_bell(r, BELL * 1.26, 0.45), 0.12) * 0.7)
    return room(r, x, "deck")


@own("death", DYING)
def counted_out(r, f):
    # The punch he never saw lands at 0.17 s. He is in his corner when the bell rings three times.
    punch = mix(glove(r, 1.7, 0.85), smack(r, 0.05, 500, 5000, 0.008) * 0.6)
    bells = mix(*[at(ring_bell(r, BELL, 0.9), t) for t in RINGS])
    return cut(room(r, mix(at(punch, 0.14) * 1.1, at(rope(r, 82, 0.6), 0.22) * 0.6, bells * 0.8, at(house(r, f, 1.9, [(0, 1), (0.35, 0.5), (0.9, 0.35), (1.1, 0.8), (1.9, 0)]), 0.16)), "deck" if f == 1 else "hangar", 0.2), 2.7, 0.6)


@own("fall", "land", 1, (1,))
def corner(r, f):
    # Boots all over the canvas till 0.9 s, the stool shoved under him at 0.7 s, and down he sits at 1.04 s.
    stool = mix(bp(pink(r, 0.2), 500, 2600) * bell(0.2, 0.6, 1.0), at(strike(r, "wood", 300, 0.15, 0.7, 1.8), 0.17) * 0.8)
    sit = mix(strike(r, "wood", 125, 0.35, 0.75, 2.6), thump(0.4, 125, 46, 0.1) * 1.4, cloth(r, 0.25, 0.9) * 0.6)
    return room(r, mix(shoes(r, (0.24, 0.45, 0.62, 0.84)) * 0.6, at(stool, 0.52) * 0.7, at(sit, 1.02) * 1.3, at(cloth(r, 0.35, 1.0), 1.25) * 0.6), "deck", 0.18)


@sound("skins/coil_heavyweight_loop", "loop", 1, True)
def ropes(r):
    # The current in the ropes: a low hum that comes and goes.
    d = 4.6
    x = lp(tone(np.full(n_of(d), 98.0), shape="saw") + tone(np.full(n_of(d), 98.6), shape="saw", ph=1.0), 700) * slow(r, d, 1.0, 0.3, 1.0)
    return x * 0.35 + bp(tone(np.full(n_of(d), 98.0), shape="saw"), 380, 1500) * slow(r, d, 1.0, 0.4, 1.0) * 0.5 + bp(white(r, d), 1500, 5000) * np.maximum(0, tone(np.full(n_of(d), 98.0))) ** 4 * slow(r, d, 3, 0.0, 0.3)


@sound("skin_cues/coil_heavyweight_kill", "soft")
def knockout(r):
    # Ding ding: that's the fight.
    return room(r, mix(ring_bell(r, BELL, 0.5), at(ring_bell(r, BELL, 0.9), 0.17)), "deck", 0.2)
