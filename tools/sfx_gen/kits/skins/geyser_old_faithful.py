"""Old Faithful (Geyser's Flagship skin): a drip in a stone bowl, a running
stream, and one big whoosh. The water grows with him: a fountain, then a river,
then all of it, with a low glass chord under the last form."""
from kits.skins._deep_water import *
from studio import *

ID = "geyser_old_faithful"
RIVER = [293.7, 440.0, 587.3]


def gold(r, d, f):
    """The goddess's own note, in the last form only."""
    return swell(r, d, RIVER, [(0, 0), (d * 0.2, 1), (d, 0)], 1800) * (0.3 if f == 3 else 0.0)


@forms(ID, "attack", "attack", 2, d=0.42)
def attack(r, f):
    return room(r, mix(at(wet_stone(r, 330 / f ** 0.3, 0.9 + 0.1 * f), 0.03), at(drip(r, 1000 / f ** 0.4), 0.07) * 0.6, at(gush(r, 0.3, 0.6 + 0.2 * f), 0.03) * (0.25 + 0.2 * f)), "deck")


@forms(ID, "q", own=(1, 3), d=1.55)
def crackline(r, f):
    # Slams at 0.1 s; water runs down the crack; at 1 s it all goes up.
    slam = mix(wet_stone(r, 220, 1.3) * 1.2, rubble(r, 0.35) * 0.4)
    run = stream(r, 0.9, [(0, 0.2), (0.85, 1), (0.9, 0.4)], 760)
    return room(r, mix(at(slam, 0.1), at(run, 0.12) * 0.7, at(mix(gush(r, 0.55, 1.0 + 0.3 * f), wet_stone(r, 180, 1.6) * 0.6), 1.0) * 1.2, at(gold(r, 0.55, f), 1.0)), "deck", 0.2)


@forms(ID, "w", own=(1, 3), d=1.05)
def mantle(r, f):
    drops = mix(*[at(drip(r, x), t) for t, x in ((0.02, 700), (0.16, 930), (0.27, 1180))])
    return room(r, mix(drops * 0.8, stream(r, 1.0, [(0, 0.3), (0.3, 1), (1.0, 0)]) * 0.9, wash(r, 0.7, None, 320, 2300, 0.35) * 0.8, gold(r, 1.0, f)), "deck", 0.24)


@forms(ID, "e", own=(1,), d=1.1)
def blowhole(r, f):
    # Straight up on a column, then down hard at 0.85 s.
    return room(r, mix(gush(r, 0.8, 0.9 + 0.2 * f), at(mix(wet_stone(r, 190, 1.5) * 1.1, splash(r, 0.4, 1.3)), 0.85), gold(r, 1.0, f)), "deck", 0.2)


@forms(ID, "r", "ult", d=(2.1, 2.15, 2.3))
def eruption(r, f):
    # Stamps at 0.26 s; rings blow at 0.5, 1.0 and 1.5 s, the last and biggest.
    out = [at(wet_stone(r, 170, 1.7), 0.26), stream(r, 1.5, [(0, 0.1), (1.4, 1), (1.5, 0.3)], 620) * 0.5]
    for i, t in enumerate((0.5, 1.0, 1.5)):
        out.append(at(mix(gush(r, 0.45 + 0.13 * i, 1.1 + 0.25 * i + 0.15 * f), wet_stone(r, 200 - 20 * i, 1.4 + 0.2 * i) * 0.5), t) * (0.7 + 0.2 * i))
        if f > 1:
            out.append(at(strike(r, "glass", RIVER[i] * 2, 0.6, 0.4, 0.5, 0.004), t) * 0.25 * (f - 1))
    if f == 3:
        out.append(at(swell(r, 1.7, RIVER, [(0, 0), (1.1, 1), (1.7, 0)], 1800), 0.4) * 0.35)
        out.append(at(boom(r, 0.8, 110, 34, 0.25), 1.5) * 0.7)
    return room(r, mix(*out), "hangar", 0.2)


@forms(ID, "passive", "soft", own=(1,), d=0.55)
def erupts(r, f):
    return room(r, mix(gush(r, 0.45, 0.8), wet_stone(r, 320, 0.9) * 0.6), "deck")


@forms(ID, "passive_crack", "soft", own=(1,), d=0.5)
def warns(r, f):
    return room(r, mix(drip(r, 820), at(drip(r, 1050), 0.13), at(strike(r, "stone", 520, 0.1, 0.8), 0.04) * 0.6, stream(r, 0.4) * 0.4), "tight")


@forms(ID, "fall", "land", own=(1,), d=1.72)
def fall(r, f):
    # The basin slops over (to 0.59 s), six legs fold (to 1.04 s), four stone eyes shut
    # (0.53, 0.72, 0.92, 1.12 s), and the last drop falls from 1.23 and lands at 1.56 s.
    slop = mix(splash(r, 0.5, 1.1) * 0.7, at(splash(r, 0.4, 0.8), 0.3) * 0.5, stream(r, 0.62, [(0, 1), (0.4, 0.7), (0.62, 0)], 700) * 0.7)
    legs = mix(*[at(strike(r, "stone", 260 - 14 * i, 0.12, 0.6, 1.4), 0.36 + 0.106 * i) * 0.35 for i in range(6)], at(wet_stone(r, 170, 1.8), 1.0) * 0.9)
    eyes = mix(*[at(mix(strike(r, "stone", x, 0.09, 0.9, 1.2), smack(r, 0.02, 900, 5000, 0.003) * 0.3), t) for t, x in ((0.53, 760), (0.72, 690), (0.92, 620), (1.12, 540))])
    return room(r, mix(slop, legs, eyes * 0.6, at(drip(r, 700), 1.555) * 1.0), "hangar", 0.22)
