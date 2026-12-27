"""Ship Of The Line, Broadside's Flagship skin: a cork gun in a bathtub, then a
frigate's nine-pounder, then a first rate that fires her whole side with the
bell ringing and the oak creaking."""
from kits.broadside import powder
from kits.skins._harbor import *
from studio import *

NAME = "skins/broadside_ship_of_the_line_"
each = forms_of(NAME)
BELL = {1: 1318.5, 2: 392.0, 3: 261.6}


def cork(r, f=1.0):
    """A cork out of a toy gun: a tongue-click with a round hollow after it."""
    d = 0.14
    return mix(tone(glide(d, 340 * f, 760 * f, 0.5)) * decay(d, 0.032, 0.001) * 1.1, smack(r, 0.02, 700, 5200, 0.004) * 0.9, thud(0.12, 230 * f, 110 * f, 0.03) * 0.8)


def gun(r, form, size=1.0):
    """One of her guns, whatever they are by now."""
    if form == 1:
        return mix(cork(r, 1 / size), at(splash(r, 0.25, 0.5), 0.03) * 0.35)
    shot = mix(powder(r, size * (0.95 if form == 2 else 1.1)) * 0.8, bp(white(r, 0.2), 700, 3200) * decay(0.2, 0.045, 0.001) * 1.1)
    return shot if form == 2 else mix(shot, thud(0.6, 105, 34, 0.16) * 0.45, at(strike(r, "bell", 196, 0.6, 0.6, 0.35, 0.01), 0.01) * 0.12)


def side(r, form, count, gap):
    """The whole side, bow to stern."""
    return mix(*[at(gun(r, form, r.uniform(0.9, 1.15)), gap * i + r.uniform(0, 0.01)) * r.uniform(0.6, 0.85) for i in range(count)])


def oak(r, d, amp=None):
    """Her timbers under it all; a paper hat has none."""
    return rope(r, d, 62, 96, amp)


def splinters(r, n, d=0.4):
    return mix(np.zeros(n_of(d)), *[at(strike(r, "wood", r.uniform(320, 980), 0.09, 0.9, 1.0), r.uniform(0.02, d - 0.05)) * r.uniform(0.2, 0.5) for _ in range(n)])


@each("attack", "attack")
def attack(r, form):
    tail = (0, 0.0, 0.35, 0.5)[form]
    return cut(room(r, mix(gun(r, form, 0.75), at(oak(r, 0.2), 0.12) * tail), "deck", 0.12), 0.42, 0.12)


@each("shell", "hit", 1, (1, 2))
def shell(r, form):
    wet = splash(r, 0.4, 0.8) * (0.9 if form == 1 else 0.45)
    if form == 1:
        return cut(room(r, mix(wet, bloop(r, 520, 0.12) * 0.4), "deck"), 0.42, 0.12)
    return cut(room(r, mix(wet, smack(r, 0.08, 320, 6000, 0.016), burst(r, 0.35, 145, 60, 0.07) * 0.8, splinters(r, 6, 0.3)), "deck"), 0.45, 0.12)


@each("last_shell", "land")
def last_shell(r, form):
    wet = splash(r, 0.7, 1.1 + 0.1 * form)
    if form == 1:
        return cut(room(r, mix(cork(r, 0.7), at(wet, 0.02) * 1.1, at(bubbles(r, 0.4, 20, 620), 0.25) * 0.5, at(ship_bell(r, BELL[1], 0.4, 0.4), 0.08) * 0.2), "deck"), 0.70, 0.22)
    strike_ = mix(gun(r, form, 1.3), at(splinters(r, 7 + 3 * form, 0.5), 0.04), wet * 0.6)
    return cut(room(r, mix(strike_, at(ship_bell(r, BELL[form], 0.8, 0.5), 0.05) * (0.2 if form == 2 else 0.35)), "hangar", 0.18), 0.76, 0.32)


@each("q")
def both_sides(r, form):
    # Two corks; two guns; or both sides of the ship, bow to stern, and the bell knocked by it.
    if form == 1:
        return cut(room(r, mix(at(cork(r, 0.85), 0.03), at(cork(r, 1.05), 0.075), at(splash(r, 0.5, 0.9), 0.07) * 0.8, at(cloth(r, 0.2, 0.3), 0.02) * 0.4), "deck"), 0.65, 0.2)
    shots = mix(at(gun(r, 2, 1.15), 0.045), at(gun(r, 2, 1.05), 0.085) * 0.95) if form == 2 else at(side(r, 3, 7, 0.035), 0.03)
    return cut(room(r, mix(shots, at(oak(r, 0.5, [(0, 1), (0.5, 0)]), 0.28) * 0.5, at(ship_bell(r, BELL[form], 0.6, 0.35), 0.2) * (0.0 if form == 2 else 0.25)), "hangar", 0.2), 0.7, 0.28)


@each("q_impact", "hit", 1, (1, 2))
def both_sides_hit(r, form):
    if form == 1:
        return cut(room(r, mix(splash(r, 0.4, 0.9), cloth(r, 0.15, 0.3) * 0.6), "deck"), 0.42, 0.12)
    return cut(room(r, mix(strike(r, "iron", 205, 0.4, 1.0, 0.5) * 0.7, smack(r, 0.06, 500, 6500, 0.011), thud(0.28, 165, 52, 0.07), splinters(r, 9, 0.35)), "deck"), 0.5, 0.15)


@each("w", "cast", 1, (1, 2))
def fresh_rack(r, form):
    if form == 1:
        # Five paper boats folded, and a small bell.
        folds = mix(*[at(cloth(r, 0.08, 0.15), 0.06 * i) * (0.6 + 0.08 * i) for i in range(5)])
        return cut(room(r, mix(folds * 1.2, at(splash(r, 0.3, 0.6), 0.28) * 0.5, at(ship_bell(r, BELL[1], 0.45, 0.4), 0.32) * 0.4), "deck"), 0.75, 0.25)
    # Run in, loaded and run out: the truck wheels, five round shot and the bell.
    run = sweep_filter(pink(r, 0.24), glide(0.24, 200, 520), 1.4) * bell(0.24, 0.7, 1.2) * slow(r, 0.24, 34, 0.4, 1.0) * 2.0
    shot = mix(*[at(mix(strike(r, "iron", 420 * 1.06 ** i, 0.12, 0.8, 0.25), thud(0.1, 170, 90, 0.03) * 0.4), 0.05 + 0.045 * i) for i in range(5)])
    return cut(room(r, mix(run, shot * 0.6, at(mix(strike(r, "wood", 130, 0.3, 0.85, 2.6), thud(0.25, 140, 55, 0.06)), 0.30), at(ship_bell(r, BELL[2], 0.5, 0.4), 0.33) * 0.35), "deck"), 0.85, 0.25)


@each("e", "cast", 1, (1,))
def hard_to_port(r, form):
    # She goes about: a sheet of water off the bow, a sail filling, and two rounds in.
    return cut(room(r, mix(wash(r, 0.45, peak=0.3), whoosh(r, 0.3, 160, 700, 0.5) * 0.5, at(cloth(r, 0.22, 0.9), 0.06) * 0.8, *[at(strike(r, "wood", 520 + 70 * i, 0.09, 0.8, 1.2), 0.30 + 0.08 * i) * 0.4 for i in range(2)]), "deck"), 0.6, 0.15)


@each("r", "ult")
def rolling_barrage(r, form):
    # The bell, the pipe, and the ship comes up out of the water firing. With one hundred guns, all of them.
    ring = mix(ship_bell(r, BELL[form], 0.9, 0.5), at(ship_bell(r, BELL[form], 0.8, 0.5), 0.2) * 0.8) * (0.35, 0.35, 0.5, 0.6)[form]
    call = pipe(r, 0.45, [1480, 1865, 1480]) * 0.45
    if form == 1:
        # Blown through a paper tube, in the bath.
        return cut(room(r, mix(ring, wash(r, 0.9) * 0.9, at(call, 0.1), *[at(cork(r, r.uniform(0.8, 1.2)), 0.42 + 0.09 * i) * 0.7 for i in range(4)], at(bubbles(r, 0.5, 18, 560), 0.55) * 0.4), "deck"), 1.05, 0.3)
    guns = lp(side(r, form, 4 if form == 2 else 10, 0.09 if form == 2 else 0.055), 2600 if form == 2 else 3400)
    return cut(room(r, mix(ring, at(call, 0.1) * 0.8, wash(r, 1.0, lo=150, hi=1500) * 0.8, at(oak(r, 1.0), 0.15) * (0.6 if form == 2 else 0.8), at(guns, 0.40) * 1.05), "hangar", 0.24), 1.28, 0.4)


@each("row", "land")
def row(r, form):
    # A wave as wide as the lane, and what comes with it.
    wave = mix(wash(r, 0.7, peak=0.2), splash(r, 0.6, 1.1) * 0.8)
    if form == 1:
        return cut(room(r, mix(wave, *[at(cork(r, r.uniform(0.8, 1.25)), 0.03 * i) * 0.4 for i in range(5)], at(bubbles(r, 0.3, 22, 600), 0.25) * 0.4), "deck"), 0.75, 0.25)
    hits = side(r, form, 4 if form == 2 else 7, 0.02 if form == 2 else 0.026)
    return cut(room(r, mix(wave * 0.7, hits, at(splinters(r, 10, 0.45), 0.04)), "hangar", 0.2), 0.72, 0.28)


@each("ceasefire", "soft", 1, (1,))
def ceasefire(r, form):
    # One stroke of the bell: cease firing.
    return cut(room(r, ship_bell(r, 392.0, 0.7, 0.4) * 0.7, "deck"), 0.6, 0.3)


@each("fall", "land", 1, (1,))
def fall(r, form):
    # Her timbers groan as she lists, twice; on her knees at 0.88 s with the gun laid down; under by 1.5 s, and the hat bobs.
    groan = mix(oak(r, 0.5, [(0, 0.2), (0.3, 1), (0.5, 0)]), at(oak(r, 0.5, [(0, 0.2), (0.3, 1), (0.5, 0)]), 0.44) * 0.9)
    knees = mix(thud(0.3, 125, 46, 0.08), strike(r, "wood", 210, 0.2, 0.8, 1.6) * 0.8, splash(r, 0.45, 0.9) * 0.6)
    under = mix(splash(r, 0.5, 1.1) * 0.6, bubbles(r, 0.55, 26, 520) * 0.7)
    return cut(room(r, mix(groan * 0.8, at(knees, 0.86), at(under, 1.05) * 0.8, at(bloop(r, 420, 0.12), 1.4) * 0.35), "deck"), 1.52, 0.12)
