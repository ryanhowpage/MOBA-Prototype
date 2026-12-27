"""Storm Caller (Ion): a kite string humming, thunder far off, then thunder
here. The string is plucked for every ability and the brass key rings on it."""
from build import sound
from kits.ion import bolt, static
from kits.skins._weather import *

ID = "skins/ion_storm_caller_"
E3, G3, B3, D4 = 164.8, 196.0, 246.9, 293.7


def key(r, f=1.0, d=0.35):
    """The old brass key swinging against its ring."""
    return mix(strike(r, "steel", 1720 * f, d, 0.8, 0.22, 0.002), strike(r, "bell", 2350 * f, d, 0.7, 0.08, 0.003) * 0.5)


def pluck(r, f=G3, d=0.5, slide=1.0):
    """The string caught by the wind and let go."""
    return mix(wire(r, f, d, slide, 0.7), wire(r, f * 1.5, d * 0.8, slide, 0.5) * 0.3)


@sound(ID + "attack", "attack", 2)
def attack(r):
    # A flick of the string, and a spark runs off the key.
    f = float(r.choice([G3, B3, D4]))
    return done(r, mix(pluck(r, f * 1.5, 0.25, 0.94) * 0.8, bolt(r, 0.07, 0.7, 4) * 0.8, key(r, r.uniform(0.96, 1.04), 0.2) * 0.45, thud(0.12, 220, 95, 0.03) * 0.7), 0.34, "tight")


@sound(ID + "attack_3", "attack", 2)
def attack_giant(r):
    f = float(r.choice([E3, G3, B3]))
    return done(r, mix(pluck(r, f * 1.5, 0.25, 0.9) * 0.7, bolt(r, 0.09, 1.2, 5), roll(r, 0.35, 0.8) * 0.8, key(r, 0.9, 0.2) * 0.35), 0.42, "tight")


def _pulse(r, form):
    d = 0.75
    fly = hum(r, d, glide(d, D4 * 1.5, D4), [(0, 0), (0.05, 1), (0.4, 0.5), (d, 0)], 9)
    forks = mix(*[at(bolt(r, 0.05, 0.7 + 0.15 * form, 3), 0.1 + 0.12 * i) * (0.55 - 0.1 * i) for i in range(3 + (form > 1))])
    return mix(pluck(r, G3, 0.5, 1.12), key(r) * 0.5, bolt(r, 0.1, 0.9 + 0.1 * form, 5), thud(0.2, 190, 66, 0.05) * 0.8, fly * 0.6, forks, whoosh(r, 0.45, 400, 2000, 0.2) * 0.5)


@sound(ID + "q")
def arc_pulse(r):
    # The key goes out on its string, and the lightning goes with it.
    return done(r, _pulse(r, 1), 0.85)


@sound(ID + "q_3")
def arc_pulse_giant(r):
    return done(r, mix(_pulse(r, 3), at(near(r, 0.7), 0.02) * 0.7), 0.95)


@sound(ID + "q_impact", "hit")
def pulse_hit(r):
    return done(r, mix(bolt(r, 0.12, 1.2, 6), thud(0.3, 160, 54, 0.08), key(r, 0.94) * 0.5, static(r, 0.3, None, 100) * 0.6), 0.45)


def _field(r, form):
    # The string sings while it climbs; at 0.3 s the cloud opens over there.
    d = 0.85
    climb = hum(r, 0.32, glide(0.32, G3, G3 * 2), [(0, 0.3), (0.3, 1), (0.32, 0)], 12)
    storm = mix(rain(r, d, [(0, 0.4), (0.15, 1), (d, 0)], 50 + 30 * form) * 0.7, *[at(bolt(r, 0.07, 0.8 + 0.15 * form, 4), 0.02 + 0.22 * i) * (0.8 - 0.15 * i) for i in range(3)])
    return mix(pluck(r, G3, 0.35) * 0.7, climb * 0.9, at(storm, 0.3), at(cloud(r, 0.35, 420), 0.28) * 0.8, at(far(r, 0.8) if form == 1 else near(r, 0.8), 0.32) * 0.75)


@sound(ID + "w")
def static_field(r):
    return done(r, _field(r, 1), 1.15)


@sound(ID + "w_2")
def static_field_coat(r):
    return done(r, _field(r, 2), 1.2)


@sound(ID + "e")
def static_fan(r):
    # Every string on the kite at once, and a bolt down each.
    fan = mix(*[at(mix(bolt(r, 0.12, r.uniform(0.8, 1.2), 5) * 0.7, wire(r, f * 2, 0.4, 0.97, 0.9) * 0.45), 0.018 * i) for i, f in enumerate((E3, G3, B3, D4, E3 * 2))])
    return done(r, mix(fan, thud(0.28, 175, 56, 0.08), at(roll(r, 0.6, 0.5), 0.05) * 0.8, at(static(r, 0.35, [(0, 0.8), (0.35, 0)], 70), 0.2) * 0.6), 0.85)


def _storm(r, form):
    # The kite goes up; it is far off, it mutters, and at 0.5 s it is here.
    d = 1.7
    up = hum(r, 0.55, glide(0.55, E3, E3 * 2.6), [(0, 0.4), (0.5, 1), (0.55, 0)], 12)
    inside = mix(*[at(bolt(r, 0.1, 1.0 + 0.1 * form, 5), t) * a for t, a in ((0.0, 1.0), (0.3, 0.6), (0.62, 0.7), (1.0, 0.45))][:2 + form])
    front = gale(r, d, 220, 1000, [(0, 0.2), (0.12, 1), (0.8, 0.6), (d, 0)]) * 1.1
    return mix(pluck(r, E3, 0.5) * 0.5, up * 0.6, far(r, 0.55) * 0.45, at(mix(near(r, 1.5) * (1.1 + 0.12 * form), inside, front, rain(r, d, [(0, 0), (0.2, 1), (d, 0)], 60 + 20 * form) * 0.6, key(r, 0.8, 0.6) * 0.4), 0.5))


@sound(ID + "r", "ult")
def ion_storm(r):
    return done(r, _storm(r, 1), 2.1, "hangar", 0.14, 0.45)


@sound(ID + "r_3", "ult")
def ion_storm_giant(r):
    # The giant in the cloud breathes in first, and claps.
    breath_ = suck(r, 0.5, 120, 1100, 1.8) * 0.7
    voice_ = groan(r, 1.2, glide(1.2, 78, 52), 0.35, [(0, 0), (0.15, 1), (1.2, 0)], (170, 380, 760)) * 0.6
    return done(r, mix(_storm(r, 3), breath_, at(voice_, 0.55), at(mix(smack(r, 0.1, 200, 3000, 0.02), burst(r, 0.9, 105, 34, 0.2)), 0.5) * 0.9), 2.4, "hangar", 0.18, 0.5)


@sound(ID + "r_impact", "hit")
def storm_hit(r):
    return done(r, mix(bolt(r, 0.1, 1.4, 5), at(roll(r, 0.45, 0.9), 0.02) * 0.9, thud(0.28, 140, 48, 0.08)), 0.55)


@sound(ID + "passive", "soft")
def static_charge(r):
    # The string goes tight round them.
    return done(r, mix(pluck(r, D4, 0.4, 1.3), bolt(r, 0.05, 0.8, 3) * 0.7, key(r, 1.05) * 0.5, static(r, 0.35, [(0, 1), (0.35, 0)], 60) * 0.6), 0.5)


@sound(ID + "fall", "land")
def fall(r):
    # Stiff with the charge from 0.14 to 0.40 s, limp, down on their back at
    # 1.06, a bump at 1.22; the key lands at 1.25, bounces, and lies at 1.50.
    snap = mix(wire(r, G3 * 2, 0.35, 0.5, 1.0), smack(r, 0.03, 900, 7000, 0.006) * 0.7)
    held = mix(arc(r, 0.28, 0.9, [(0, 0.5), (0.2, 1), (0.28, 0)]), hum(r, 0.28, G3 * 2, [(0, 0.6), (0.25, 1), (0.28, 0)], 14))
    slack = hum(r, 0.6, glide(0.6, G3, G3 * 0.5), [(0, 0.7), (0.6, 0)])
    down = mix(thud(0.4, 125, 46, 0.11) * 1.9, cloth(r, 0.3, 0.8), smack(r, 0.05, 300, 4000, 0.012) * 0.6, at(thud(0.2, 150, 66, 0.05), 0.16) * 0.6)
    drop = mix(*[at(key(r, 1.0 + 0.04 * i, 0.3), t) * (0.9 * 0.6 ** i) for i, t in enumerate((0.0, 0.25, 0.32))])
    return done(r, mix(snap * 0.35, at(held, 0.13) * 0.4, at(slack, 0.4) * 0.4, at(rain(r, 1.55, [(0, 0), (0.4, 0.8), (1.1, 1), (1.55, 0)], 60), 0.4) * 0.55, at(down, 1.06), at(drop, 1.25)), 2.0)
