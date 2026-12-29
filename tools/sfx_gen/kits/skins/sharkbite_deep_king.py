"""Deep King (Sharkbite's Flagship skin): drums under water, a surge, and a huge
jaw closing. The reef crew has one drum, the war sharks a line of them, and the
crowned king a wreck that groans when he moves."""
from kits.sharkbite import growl, shaft
from kits.skins._deep_water import *
from studio import *

ID = "sharkbite_deep_king"


def surge(r, d, size=1.0, peak=0.4):
    return mix(wash(r, d, None, 260 / size, 2200, peak), splash(r, d, size) * 0.5)


def spear(r, d=0.3):
    return whoosh(r, d, 420, 2100, 0.4, 1.4, 0.3)


@forms(ID, "attack", "attack", own=(1, 2, 3), d=0.34)
def jab(r, f):
    return room(r, mix(spear(r, 0.15) * 0.6, at(mix(strike(r, "stone", 560 / f ** 0.4, 0.14, 0.9, 1.4), smack(r, 0.04, 500, 4500, 0.007) * 0.7), 0.04), at(drum(r, 105 / f ** 0.3, 0.3, 0.7), 0.04) * 0.8), "deck")


@forms(ID, "attack_jarvis", "attack", 1, own=(1,), d=0.4)
def bite(r, f):
    return room(r, mix(growl(r, 0.2, 70) * 0.4, at(big_jaw(r, 0.8 + 0.15 * f, 0.3), 0.05), at(splash(r, 0.25, 0.7), 0.05) * 0.4), "deck")


@forms(ID, "q", own=(1,), d=0.6)
def javelin(r, f):
    # Out of the hand at 0.14 s.
    return room(r, mix(drum(r, 92, 0.3) * 0.7, at(mix(spear(r, 0.45), wash(r, 0.45, None, 500, 2600, 0.3) * 0.7), 0.12)), "deck")


@forms(ID, "q_impact", "hit", 1, own=(1,), d=0.4)
def javelin_hit(r, f):
    return room(r, mix(strike(r, "stone", 430, 0.16, 0.95, 1.5), smack(r, 0.05, 400, 5000, 0.01), splash(r, 0.35, 0.8) * 0.7, shaft(r, 0.35, 190) * 0.5), "deck")


@forms(ID, "w", own=(1, 3), d=(0.65, 0.65, 0.8))
def circling(r, f):
    beats = [(0.05, 1.0, 1.0), (0.32, 0.7, 1.2), (0.45, 0.9, 1.0)] if f == 1 else [(0.05, 1.0, 1.0), (0.18, 0.6, 1.25), (0.31, 0.7, 1.25), (0.44, 1.0, 1.0), (0.57, 0.8, 0.84)]
    out = [drums(r, beats, 92 / f ** 0.25) * 1.1, surge(r, 0.75, 1.0) * 0.7]
    if f == 3:
        out.append(hull(r, 0.85, 52) * 0.5)
    return room(r, mix(*out), "deck", 0.2)


@forms(ID, "e", own=(1,), d=0.5)
def hop(r, f):
    return room(r, mix(splash(r, 0.35, 0.8), whoosh(r, 0.3, 260, 1300, 0.5) * 0.6, at(splash(r, 0.4, 1.1), 0.28)), "deck")


@forms(ID, "r", "ult", own=(1, 3), d=(1.0, 1.0, 1.1))
def blood_trail(r, f):
    # Drums up to the throw at 0.38 s.
    beats = [(0.0, 0.6, 1.0), (0.13, 0.7, 1.0), (0.25, 0.9, 1.0), (0.38, 1.3, 0.8)]
    if f > 1:
        beats += [(0.065, 0.4, 1.3), (0.19, 0.5, 1.3), (0.315, 0.6, 1.3), (0.62, 0.8, 0.8), (0.86, 0.7, 0.8)]
    out = [drums(r, beats, 86 / f ** 0.2), at(mix(spear(r, 0.6) * 0.8, surge(r, 0.8, 1.2, 0.25)), 0.36), at(growl(r, 0.7, 54), 0.3) * 0.6]
    if f == 3:
        out += [hull(r, 1.4, 44, [(0, 0.3), (0.4, 1), (1.4, 0)]) * 0.6, at(boom(r, 0.8, 105, 34, 0.25), 0.38) * 0.6]
    return room(r, mix(*out), "hangar", 0.2)


@forms(ID, "r_impact", "hit", 1, own=(1,), d=0.5)
def blood_trail_hit(r, f):
    return room(r, mix(strike(r, "stone", 330, 0.2, 0.95, 1.6), smack(r, 0.06, 300, 5000, 0.014), drum(r, 80, 0.4, 0.9), at(splash(r, 0.4, 1.0), 0.03) * 0.8), "deck")


@forms(ID, "cq", own=(1,), d=0.55)
def chomp(r, f):
    # The jaws shut at 0.19 s.
    return room(r, mix(growl(r, 0.2, glide(0.2, 60, 110)) * 0.6, whoosh(r, 0.25, 200, 1100, 0.7) * 0.7, at(big_jaw(r, 1.1, 0.35), 0.19), at(splash(r, 0.35, 0.9), 0.19) * 0.4), "deck")


@forms(ID, "cq_impact", "hit", 1, own=(1,), d=0.3)
def chomp_hit(r, f):
    return room(r, big_jaw(r, 0.9, 0.25), "deck")


@forms(ID, "cw", own=(1,), d=0.6)
def thrash(r, f):
    return room(r, mix(whoosh(r, 0.5, 160, 900, 0.45, 0.9, 0.9, 1.2), surge(r, 0.7, 1.4, 0.3), at(drum(r, 84, 0.35, 0.9), 0.2) * 0.9), "deck")


@forms(ID, "ce", own=(1,), d=0.8)
def deep_dive(r, f):
    # Under at once, up through the deck at 0.5 s.
    sink = mix(splash(r, 0.4, 1.1) * 0.7, bubbles(r, 0.42, 34, 420) * 0.8)
    return room(r, mix(sink, at(drums(r, [(0, 0.5, 1), (0.13, 0.7, 1), (0.26, 0.9, 1)]), 0.1) * 0.7, at(mix(splash(r, 0.7, 1.7) * 1.2, boom(r, 0.6, 115, 38, 0.2), big_jaw(r, 1.3) * 0.5), 0.5)), "deck")


@forms(ID, "cr", "ult", own=(1,), d=0.9)
def last_bite(r, f):
    # Clamps on at 0.25 s and shakes until 0.75 s.
    shake = mix(*[at(big_jaw(r, r.uniform(0.7, 1.0), 0.15), 0.36 + 0.09 * i) * 0.35 for i in range(4)])
    out = [growl(r, 0.8, line(0.8, (0, 50), (0.75, 120), (0.8, 90)), [(0, 0.4), (0.7, 1), (0.8, 0)]) * 0.8, at(big_jaw(r, 1.2), 0.24), shake, surge(r, 0.8, 1.1, 0.8) * 0.5]
    if f == 3:
        out.append(hull(r, 0.95, 50) * 0.7)
    return room(r, mix(*out), "deck")


@forms(ID, "cr_impact", "ult_land", own=(1,), d=0.75)
def last_bite_shut(r, f):
    return room(r, mix(big_jaw(r, 1.7 + 0.25 * f, 0.8) * 1.3, boom(r, 0.8, 120, 34, 0.24), at(splash(r, 0.6, 1.5), 0.02) * 0.6, (hull(r, 0.9, 44) * 0.7 if f == 3 else thud(0.1))), "hangar", 0.18)


@forms(ID, "execute", "ult_land", own=(1,), d=0.8)
def execute(r, f):
    return room(r, mix(big_jaw(r, 2.2, 0.9) * 1.3, at(big_jaw(r, 1.8, 0.5), 0.09) * 0.7, boom(r, 0.9, 100, 30, 0.28), at(bubbles(r, 0.7, 26, 380), 0.3) * 0.7, at(drums(r, [(0, 0.8, 0.9), (0.26, 0.6, 0.8)]), 0.45)), "hangar", 0.2)


@forms(ID, "surface", "ult", own=(1, 2, 3), d=(1.0, 1.0, 1.1))
def surface(r, f):
    # The whole shark comes up under him at 0.14 s, and the crew drums him in.
    beats = [(0.45, 0.9, 1.0), (0.62, 0.6, 1.25), (0.79, 1.0, 0.9)] if f == 1 else [(0.42, 0.9, 1.0), (0.53, 0.5, 1.3), (0.64, 0.7, 1.3), (0.75, 0.6, 1.3), (0.86, 1.1, 0.85), (1.02, 0.9, 0.7)]
    out = [growl(r, 0.2, glide(0.2, 40, 90)) * 0.7, at(mix(splash(r, 1.0, 2.0) * 1.3, boom(r, 0.9, 110, 32, 0.28)), 0.14), drums(r, beats, 84 / f ** 0.2) * 1.0]
    if f == 3:
        out.append(at(hull(r, 1.2, 42, [(0, 0.6), (0.3, 1), (1.2, 0)]), 0.2) * 0.8)
    return room(r, mix(*out), "hangar", 0.18)


@forms(ID, "passive", "soft", 1, own=(1,), d=0.25)
def bite_mark(r, f):
    return room(r, mix(strike(r, "stone", 900, 0.1, 0.9, 1.2), at(bloop(r, 520, 0.09), 0.04) * 0.6), "tight")


@forms(ID, "fall", "land", own=(1,), d=1.55)
def fall(r, f):
    # Knees at 0.77 s, four pieces of the crown from 0.75 to 0.94 s, forward at 1.17 s, and
    # the crew is under him with a surge by 1.33 s. The drums stop one by one.
    crown = mix(*[at(mix(strike(r, "wood", x, 0.14, 0.9, 1.3), strike(r, "plate", x * 3.1, 0.12, 0.8, 0.25) * 0.4), 0.75 + 0.064 * i) * 0.6 for i, x in enumerate((420, 510, 360, 460))])
    knees = at(mix(thud(0.3, 125, 46, 0.1), strike(r, "stone", 380, 0.2, 0.8, 1.4) * 0.6, splash(r, 0.3, 0.7) * 0.4), 0.77)
    down = at(mix(splash(r, 0.38, 1.3), thud(0.3, 130, 44, 0.1)), 1.17)
    return room(r, mix(drums(r, [(0.02, 1, 1), (0.28, 0.8, 0.95), (0.54, 0.7, 0.9)], 84) * 0.7, crown, knees, down, at(wash(r, 0.45, None, 300, 1700, 0.5), 1.08) * 0.7), "hangar", 0.22)


@forms(ID, "fall_jarvis", "land", own=(1,), d=0.8)
def fall_riding(r, f):
    return room(r, mix(growl(r, 0.6, glide(0.6, 90, 36), [(0, 1), (0.6, 0)]) * 0.7, splash(r, 0.6, 1.7) * 0.8, at(thud(0.3, 125, 45, 0.1), 0.6), at(bubbles(r, 0.6, 30, 380, [(0, 1), (0.6, 0.1)]), 0.65) * 0.7), "hangar", 0.2)
