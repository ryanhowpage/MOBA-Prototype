"""Solar Clipper (Vela's Flagship skin): oars, wind filling canvas, and a harbor
full of bells. The rowboat has one small bell, the clipper a ship's own, and the
ship of light has all of them."""
from kits.skins._deep_water import *
from kits.vela import halyard, rifle, sail, wind
from studio import *

ID = "vela_solar_clipper"


def oar(r, f=150):
    """An oar in its lock, and the blade in the water."""
    return mix(groan(r, 0.16, f, 0.5, None, (260, 640, 1300)) * 0.6, strike(r, "wood", 260, 0.12, 0.7, 1.4) * 0.6, at(splash(r, 0.28, 0.6), 0.08) * 0.8)


def canvas(r, size=1.0, d=0.5):
    """Heavier than Vela's own solar sail: old cloth filling with a boom."""
    return mix(sail(r, size, d), thump(0.25, 140 / size, 62, 0.06) * 0.7, bp(pink(r, d), 180, 900) * bell(d, 0.15, 1.5) * 1.2)


def light(r, d, f):
    return swell(r, d, [261.6, 392.0, 523.3], [(0, 0), (d * 0.3, 1), (d, 0)], 2200) * (0.32 if f == 3 else 0.0)


@forms(ID, "attack", "attack", 2, d=0.42)
def attack(r, f):
    ring = strike(r, "bell", 784 if f == 1 else 588, 0.35, 0.5, 0.25, 0.003) * (0.12 + 0.08 * f)
    return room(r, mix(rifle(r, 0.7 + 0.12 * f), at(ring, 0.01), cloth(r, 0.12, 0.6) * 0.4), "deck", 0.2)


@forms(ID, "q", own=(1, 3), d=(1.0, 1.0, 1.1))
def sail_shot(r, f):
    out = [rifle(r, 1.2), at(canvas(r, 1.0 + 0.12 * f), 0.03) * 0.8, at(wind(r, 0.8, 400, 2100, 0.3), 0.05) * 0.8]
    out.append(at(oar(r), 0.12) * 0.5 if f == 1 else at(harbor(r, 0.8, f, 523.3, 0.09), 0.05) * 0.4)
    return room(r, mix(*out, light(r, 0.9, f)), "hangar", 0.2)


@forms(ID, "q_impact", "hit", 1, own=(1,), d=0.36)
def sail_shot_hit(r, f):
    return room(r, mix(smack(r, 0.06, 600, 7000, 0.01), strike(r, "bell", 659.3, 0.33, 0.7, 0.25, 0.003) * 0.4, thud(0.2, 160, 60, 0.05), splash(r, 0.25, 0.5) * 0.4), "deck")


@forms(ID, "w", own=(1, 2, 3), d=(1.0, 1.05, 1.15))
def unfurl(r, f):
    # One sail, then the other, and a gust from behind.
    out = [at(canvas(r, 0.9 + 0.15 * f), 0.04), at(canvas(r, 1.0 + 0.15 * f), 0.2) * 0.9, at(wind(r, 0.9, 260, 1600, 0.4), 0.1) * 0.9, halyard(r, 1174.7, 0.4) * 0.3]
    if f == 1:
        out += [oar(r) * 0.5, at(oar(r, 170), 0.42) * 0.5]
    else:
        out.append(at(harbor(r, 0.9, f + 1, 392.0, 0.12), 0.22) * 0.4)
    return room(r, mix(*out, light(r, 1.05, f)), "deck", 0.22)


@forms(ID, "e", own=(1, 3), d=0.8)
def tack(r, f):
    # The boom swings across and the sail snaps over at 0.14 s.
    return room(r, mix(groan(r, 0.16, 120, 0.5, None, (240, 600, 1200)) * 0.7, at(canvas(r, 1.1), 0.14), wash(r, 0.6, None, 400, 2600, 0.35) * 0.8, at(halyard(r, 988, 0.4), 0.16) * 0.3, light(r, 0.7, f)), "deck")


@forms(ID, "r", "ult", own=(1, 2, 3), d=(1.65, 1.8, 2.1))
def solar_sail(r, f):
    # The sun fills everything she has up from 0.1 s.
    out = [at(canvas(r, 1.3 + 0.15 * f, 0.7), 0.1) * 1.1, at(canvas(r, 1.1, 0.5), 0.3) * 0.7, wind(r, 1.7, 220, 1900, 0.4) * 0.9, at(wash(r, 1.4, None, 260, 2300, 0.3), 0.12) * 0.7]
    out.append(at(harbor(r, 1.8, (2, 4, 8)[f - 1], 392.0, 0.19), 0.12) * (0.35 + 0.1 * f))
    if f == 1:
        out += [at(oar(r), 0.55) * 0.6, at(oar(r, 170), 0.95) * 0.5]
    if f == 3:
        out += [at(swell(r, 2.0, [196.0, 392.0, 523.3, 659.3], [(0, 0), (0.5, 1), (2.0, 0)], 2400), 0.1) * 0.45, at(boom(r, 0.8, 110, 36, 0.22), 0.1) * 0.5]
    return room(r, mix(*out), "hangar", 0.24)


@forms(ID, "passive_full_sail", "soft", own=(1, 3), d=0.6)
def full_sail(r, f):
    return room(r, mix(canvas(r, 0.8, 0.35) * 0.8, at(harbor(r, 0.55, f, 784.0, 0.08), 0.05) * 0.6), "deck")


@forms(ID, "fall", "land", own=(1,), d=1.65)
def fall(r, f):
    # The sails go slack to 0.42 s, she sinks from 0.38 to 1.01 s, the gray sail comes down
    # over her at 1.23 s, and its corner flutters twice, at 1.38 and 1.55 s.
    slack = mix(wind(r, 0.5, 1200, 260, 0.2) * 0.8, at(sail(r, 0.7, 0.35), 0.08) * 0.5)
    sink = mix(at(cloth(r, 0.5, 0.9), 0.4) * 0.6, at(mix(strike(r, "wood", 240, 0.25, 0.8, 1.5), strike(r, "iron", 420, 0.3, 0.6, 0.3) * 0.4), 0.78) * 0.7, at(thud(0.3, 120, 48, 0.09), 1.0) * 0.8)
    shroud = mix(at(whoosh(r, 0.65, 180, 700, 0.8, 0.9, 0.5), 0.55) * 0.7, at(mix(cloth(r, 0.3, 1.0), bp(pink(r, 0.3), 160, 900) * decay(0.3, 0.07) * 1.6), 1.2))
    flap = mix(at(cloth(r, 0.12, 0.6), 1.36) * 0.6, at(cloth(r, 0.1, 0.5), 1.53) * 0.4)
    return room(r, mix(slack, sink, shroud * 1.1, flap, at(lp(strike(r, "bell", 293.7, 1.1, 0.4, 0.5, 0.004), 2200), 0.42) * 0.3), "hangar", 0.24)
