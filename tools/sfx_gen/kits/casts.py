"""Shared cast sounds, one per kind of ability. A Voyager's own sound comes
first, so these are what utility spells, items and anything new sound like."""
from build import sound
from studio import *


def pack(r, f=300):
    """The gadget on the belt that did it: a latch and a relay."""
    return mix(strike(r, "plate", f, 0.15, 0.7, 0.2) * 0.6, at(strike(r, "steel", f * 4.1, 0.06, 0.8, 0.05), 0.025) * 0.4)


@sound("cast_skillshot")
def skillshot(r):  # a shot leaves a launcher
    return room(r, mix(smack(r, 0.05, 400, 6000, 0.01), thump(0.2, 170, 62, 0.05), whoosh(r, 0.4, 320, 1700, 0.2, 1.1, 0.5) * 0.8, pack(r)), "deck")


@sound("cast_dash")
def dash(r):  # suit jets, and the body thrown forward
    return room(r, mix(ignite(r, 0.3, 0.4) * 0.7, whoosh(r, 0.45, 280, 1500, 0.35, 1.0, 0.7), gas(r, 0.35, glide(0.35, 2600, 1200), 0.7, [(0, 1), (0.35, 0)]) * 0.35, cloth(r, 0.25, 0.7) * 0.5), "deck")


@sound("cast_engage_dash")
def engage_dash(r):  # the same with a body's whole weight behind it
    return room(r, mix(ignite(r, 0.35, 0.8), thump(0.3, 125, 48, 0.09), whoosh(r, 0.55, 220, 1200, 0.4, 0.9, 0.9) * 1.1, strike(r, "plate", 190, 0.3, 0.6, 0.35) * 0.5), "deck")


@sound("cast_ally_dash")
def ally_dash(r):  # a line goes out and pulls you to a friend
    return room(r, mix(pack(r, 340), at(chain(r, 0.22, 40, 2600, 0.7, [(0, 0.5), (0.22, 1)]), 0.02) * 0.6, at(whoosh(r, 0.42, 300, 1400, 0.45, 1.0, 0.6), 0.05), at(strike(r, "glass", 784, 0.4, 0.3, 0.2), 0.06) * 0.3), "deck")


@sound("cast_area")
def area(r):  # something heavy is armed and thrown up
    return room(r, mix(pack(r, 240), thump(0.35, 120, 45, 0.11), at(motor(r, 0.5, glide(0.5, 22, 70), 3, 0.6, [(0, 0.2), (0.3, 1), (0.5, 0)]), 0.03) * 0.6, whoosh(r, 0.5, 230, 900, 0.5, 1.0, 0.8) * 0.6), "deck")


@sound("cast_field")
def field(r):  # emitters spread out and hold
    d = 0.9
    return room(r, mix(*[at(strike(r, "plate", f, 0.16, 0.7, 0.25) * 0.6, 0.06 * i) for i, f in enumerate((280, 330, 390))],
                       plasma(r, d, glide(d, 82, 110), 0.2, [(0, 0), (0.25, 1), (d, 0)]) * 0.7, bp(pink(r, d), 250, 1400) * bell(d, 0.3) * 0.9), "deck")


@sound("cast_empower")
def empower(r):  # a magazine goes in, a coil winds up
    return room(r, mix(strike(r, "plate", 410, 0.15, 0.8, 0.25) * 0.8, at(strike(r, "steel", 1300, 0.08, 0.9, 0.06), 0.09) * 0.7, at(motor(r, 0.45, glide(0.45, 26, 88), 4, 0.4, [(0, 0.2), (0.4, 1), (0.45, 0)]), 0.08) * 0.6), "deck")


@sound("cast_ally_amplify")
def ally_amplify(r):  # power handed over: a cable seats, a warm hum
    return room(r, mix(pack(r, 360), at(plasma(r, 0.6, 130, 0.12, [(0, 0), (0.12, 1), (0.6, 0)]), 0.05) * 0.5, at(swell(r, 0.7, (294, 440, 587), [(0, 0), (0.15, 1), (0.7, 0)], 1500), 0.06) * 0.7), "deck")


def pane(r, f, d=0.7):
    """A shield closing: heavy glass sliding into a steel frame."""
    return mix(strike(r, "plate", f * 0.5, 0.3, 0.7, 0.35) * 0.7, strike(r, "glass", f, d, 0.4, 0.3) * 0.7, strike(r, "glass", f * 1.5, d, 0.35, 0.25) * 0.4, whoosh(r, 0.3, 300, 1300, 0.6, 1.1, 0.5) * 0.6)


@sound("cast_shield")
def shield(r):
    return room(r, mix(pane(r, 520), at(plasma(r, 0.5, 98, 0.1, [(0, 0), (0.1, 1), (0.5, 0)]), 0.08) * 0.35), "deck")


@sound("cast_ally_shield")
def ally_shield(r):  # thrown to a friend: it closes a moment later
    return room(r, mix(whoosh(r, 0.3, 320, 1500, 0.4, 1.1, 0.4) * 0.7, at(pane(r, 587), 0.14)), "deck")


@sound("cast_ally_heal")
def ally_heal(r):  # a medkit: a seal pops, gel and warm air
    return room(r, mix(smack(r, 0.03, 700, 4000, 0.006) * 0.5, gas(r, 0.45, 1400, 0.6, [(0, 0.8), (0.45, 0)]) * 0.35, swell(r, 0.9, (262, 392, 523), [(0, 0), (0.2, 1), (0.9, 0)], 1300) * 0.9,
                       at(scatter(r, 0.35, 28, lambda q: strike(q, "wood", q.uniform(500, 1200), 0.06, 0.3, 0.5)), 0.04) * 0.35), "deck")


@sound("cast_haste")
def haste(r):  # boosters spool up and stay on
    d = 0.8
    return room(r, mix(motor(r, d, glide(d, 24, 96, 0.7), 4, 0.5, [(0, 0.3), (0.25, 1), (d, 0)]) * 0.7, gas(r, d, glide(d, 1200, 3400), 0.7, [(0, 0), (0.15, 1), (d, 0)]) * 0.35, whoosh(r, 0.5, 300, 1500, 0.3) * 0.6), "deck")


@sound("cast_repulse")
def repulse(r):  # a wall of air pushed out in every direction
    return room(r, mix(suck(r, 0.08, 200, 1200, 1.2) * 0.6, at(mix(thump(0.45, 130, 38, 0.14, 2.0), smack(r, 0.07, 250, 3500, 0.016), whoosh(r, 0.55, 700, 240, 0.12, 0.9, 0.9) * 1.1), 0.07)), "deck")


@sound("cast_blink")
def blink(r):  # air slams shut where you were
    return room(r, mix(suck(r, 0.06, 400, 2800, 1.0) * 0.8, at(mix(smack(r, 0.04, 600, 8000, 0.008), thump(0.14, 200, 85, 0.035) * 0.9, strike(r, "glass", 990, 0.45, 0.5, 0.2) * 0.45), 0.055)), "deck")


@sound("cast_hook")
def hook(r):  # a spring gun, and line running off the drum
    return room(r, mix(strike(r, "iron", 260, 0.25, 0.9, 0.12), smack(r, 0.04, 500, 6000, 0.008) * 0.8, thump(0.12, 170, 80, 0.03) * 0.7, at(chain(r, 0.4, [(0, 46), (0.4, 18)], 2000, 0.9, [(0, 1), (0.4, 0.2)]), 0.03)), "deck")


@sound("cast_grapple")
def grapple(r):  # the same line, but it is your own weight on it
    return room(r, mix(strike(r, "iron", 300, 0.2, 0.9, 0.1) * 0.8, smack(r, 0.04, 500, 6000, 0.008) * 0.6, at(motor(r, 0.5, glide(0.5, 30, 92), 5, 0.6, [(0, 0.4), (0.3, 1), (0.5, 0)]), 0.05) * 0.8, at(whoosh(r, 0.45, 260, 1200, 0.6), 0.08) * 0.6), "deck")


def freeze(r, f):
    """Time or a body stopped: everything runs down and locks."""
    d = 0.45
    stop = motor(r, d, glide(d, 74, 6, 0.6), 3, 0.4, [(0, 1), (0.3, 0.7), (d, 0)])
    return mix(stop * 0.6, at(mix(strike(r, "iron", f, 0.5, 0.8, 0.18), thump(0.25, 120, 50, 0.08), strike(r, "glass", f * 3.4, 0.8, 0.4, 0.4) * 0.5), 0.3))


@sound("cast_stasis")
def stasis(r):
    return room(r, freeze(r, 165), "hangar")


@sound("cast_ally_stasis")
def ally_stasis(r):  # softer, for someone you are saving
    return room(r, mix(freeze(r, 220) * 0.7, at(swell(r, 0.8, (330, 494), [(0, 0), (0.25, 1), (0.8, 0)], 1400), 0.2) * 0.7), "hangar")


@sound("cast_reveal")
def reveal(r):  # one sonar ping: a struck hull and its echo
    p = strike(r, "bell", 587, 0.9, 0.4, 0.25)
    return room(r, mix(pack(r, 380) * 0.6, at(p, 0.05) * 0.8, at(lp(p, 1500), 0.32) * 0.35, at(thump(0.14, 130, 70, 0.04), 0.05) * 0.5), "hangar", 0.2)


@sound("cast_global_sight_cap", "ult")
def nightfall(r):  # the lights go out across the map
    d = 1.6
    down = motor(r, d, glide(d, 66, 4, 0.7), 3, 0.3, [(0, 1), (0.8, 0.6), (d, 0)])
    return room(r, mix(down * 0.6, *[at(strike(r, "plate", f, 0.3, 0.8, 0.3) * a, t) for t, f, a in ((0.0, 260, 0.8), (0.28, 215, 0.6), (0.52, 180, 0.5))],
                       at(strike(r, "bell", 147, 1.8, 0.5, 0.35), 0.7) * 0.8, gravity(r, d, 40, [(0, 0), (0.8, 1), (d, 0)]) * 0.35), "hangar")


@sound("cast_ult", "ult")
def ult(r):  # everything on the suit spools up at once
    d = 1.0
    return room(r, mix(thump(0.5, 115, 38, 0.16), strike(r, "iron", 125, 0.8, 0.8, 0.3) * 0.7, motor(r, d, glide(d, 18, 84, 0.8), 3, 0.8, [(0, 0.3), (0.5, 1), (d, 0)]) * 0.7,
                       whoosh(r, d, 220, 1300, 0.6, 0.9, 0.8, 1.4) * 0.7, plasma(r, d, glide(d, 55, 110), 0.25, [(0, 0), (0.6, 1), (d, 0)]) * 0.45), "hangar")
