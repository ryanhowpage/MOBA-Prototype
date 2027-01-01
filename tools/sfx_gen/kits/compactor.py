"""Compactor: a walking trash compactor. Hydraulics, toothed doors and scrap.

Its own sound is the two-beat clang of the toothed doors, "ka-chunk": it
closes the attack's big brothers, the bite, the swallow and the snap.
"""
from build import sound
from studio import *


def pump(r, d=0.25, up=True):
    """The hydraulic arms: an oily whine under a hiss."""
    whine = lp(tone(glide(d, 95, 185) if up else glide(d, 190, 85), shape="saw"), 820) * bell(d, 0.45, 1.0)
    return mix(whine * 0.5, gas(r, d, 1500 if up else 950, 0.9, [(0, 0.2), (d * 0.4, 1), (d, 0)]) * 0.55)


def chunk(r, size=1.0, d=0.7, gap=0.075):
    """The toothed doors: the left one lands, then the right one, a third higher."""
    a = mix(thump(0.35, 125 / size, 44, 0.09, 1.7), strike(r, "plate", 132 / size, d * 0.8, 0.75, 0.5), smack(r, 0.05, 420, 5200, 0.01) * 0.7)
    b = mix(thump(0.4, 150 / size, 48, 0.11, 1.8), strike(r, "plate", 166 / size, d, 0.85, 0.7), strike(r, "steel", 540 / size, d * 0.5, 0.9, 0.2) * 0.35, smack(r, 0.06, 500, 6000, 0.012) * 0.9)
    return mix(a * 0.8, at(b, gap))


def crumbs(r, d=0.4, rate=26, lo=500, hi=1700):
    """Bits of scrap knocking about."""
    return scatter(r, d, [(0, rate), (d, rate * 0.15)], lambda q: strike(q, "plate" if q.uniform() < 0.5 else "iron", q.uniform(lo, hi), 0.14, 0.7, 0.2), None, 0.25)


def crush(r, d=0.4):
    """Sheet metal folding under the press."""
    return mix(groan(r, d, glide(d, 120, 52), 0.85, [(0, 0.3), (d * 0.5, 1), (d, 0.3)], (260, 640, 1400)) * 0.7, crumbs(r, d, 60, 350, 1300) * 0.6)


def beep(d=0.11, f=1180):
    """The dock's old reversing alarm."""
    return lp(tone(f, d, "square"), 3200) * line(d, (0, 0), (0.006, 1), (d - 0.012, 1), (d, 0))


@sound("attacks/compactor", "attack", 3)
def attack(r):
    # One flat plate comes down.
    hit = mix(thump(0.32, 150, 50, 0.08, 1.8), strike(r, "plate", r.uniform(205, 232), 0.35, 0.8, 0.4), smack(r, 0.05, 500, 5500, 0.01) * 0.9)
    return room(r, mix(pump(r, 0.12, False) * 0.6, whoosh(r, 0.1, 200, 800, 0.8) * 0.4, at(hit, 0.04), at(crumbs(r, 0.16, 24), 0.07) * 0.3), "deck")


@sound("champions/compactor_attack", "soft")
def swing(r):
    # The arm's piston lets go as the plate comes round.
    return room(r, mix(gas(r, 0.16, 2100, 0.8, [(0, 1), (0.16, 0)]) * 0.7, pump(r, 0.2, False) * 0.9, at(strike(r, "iron", 172, 0.2, 0.7, 0.2), 0.03) * 0.5), "deck")


@sound("champions/compactor_death", "ult_land")
def death(r):
    # The reversing alarm loses its pitch while the diesel coughs and stalls.
    alarm = mix(*[at(lp(tone(glide(0.16, 1180 * f, 1060 * f), shape="square"), 2600) * line(0.16, (0, 0), (0.008, 1), (0.13, 0.9), (0.16, 0)), 0.24 * i) * (1.0 - 0.18 * i)
                  for i, f in enumerate((1.0, 0.8, 0.58, 0.4))])
    stall = lp(tone(glide(1.1, 74, 21), shape="saw"), 480) * line(1.1, (0, 1), (0.8, 0.6), (1.1, 0))
    return room(r, mix(alarm * 0.34, stall * 0.9, strike(r, "plate", 104, 0.8, 0.8, 0.5) * 0.7, thump(0.4, 120, 40, 0.12, 1.7), at(gas(r, 0.8, 1500, 0.8, [(0, 0.2), (0.1, 1), (0.8, 0)]), 0.7) * 0.5), "hangar", 0.14)


@sound("champions/compactor_passive", "soft", 2)
def chew(r):
    # Two quick bites and a puff of steam.
    return room(r, mix(chunk(r, 0.72, 0.28, 0.05) * 0.8, crush(r, 0.2) * 0.6, at(chunk(r, 0.66, 0.24, 0.05), 0.19) * 0.6, at(crumbs(r, 0.25, 30), 0.1) * 0.5,
                       at(gas(r, 0.35, 3000, 0.7, [(0, 1), (0.35, 0)]), 0.28) * 0.45), "deck")


@sound("champions/compactor_q")
def scrap_cube(r):
    # Doors pop, the ram thumps, the cube tumbles away.
    ram = mix(thump(0.4, 170, 46, 0.1, 2.0), gas(r, 0.3, 1900, 0.8, [(0, 1), (0.3, 0)]) * 0.8, strike(r, "iron", 210, 0.35, 0.8, 0.3) * 0.7)
    return room(r, mix(smack(r, 0.05, 400, 4000, 0.012) * 0.6, pump(r, 0.1) * 0.5, at(ram, 0.045) * 1.1, at(whoosh(r, 0.45, 260, 950, 0.25, 1.0, 0.7), 0.06) * 0.6,
                       at(crumbs(r, 0.4, 34), 0.08) * 0.6), "deck")


@sound("champions/compactor_q_impact", "hit", 2)
def cube_hit(r):
    # A quarter ton of pressed scrap, bouncing off somebody.
    return room(r, mix(thump(0.35, 135, 45, 0.1, 1.9), strike(r, "plate", r.uniform(180, 215), 0.4, 0.8, 0.4), smack(r, 0.06, 450, 5000, 0.014), at(crumbs(r, 0.35, 40), 0.02) * 0.7,
                       at(mix(thump(0.2, 110, 50, 0.05), strike(r, "iron", 260, 0.25, 0.7, 0.2) * 0.6), 0.24) * 0.5), "deck")


@sound("champions/compactor_q_eat")
def eat_cube(r):
    return room(r, mix(suck(r, 0.16, 200, 1100, 2.0) * 0.5, at(chunk(r, 0.85, 0.5), 0.13), at(crush(r, 0.36), 0.2) * 0.9, at(swell(r, 0.6, [165, 247], None, 800), 0.2) * 0.3), "deck")


@sound("champions/compactor_w")
def climb_in(r):
    # It kneels and opens, scoops, and shuts them in softly.
    rubber = mix(thump(0.3, 105, 48, 0.09, 1.3), lp(smack(r, 0.08, 200, 1500, 0.025), 1400) * 0.7, strike(r, "plate", 118, 0.4, 0.4, 0.3) * 0.5)
    return room(r, mix(pump(r, 0.26), at(cloth(r, 0.2, 0.7), 0.16) * 0.5, at(rubber, 0.33) * 1.1, at(rubber, 0.4) * 0.6, at(gas(r, 0.4, 2600, 0.8, [(0, 1), (0.4, 0)]), 0.4) * 0.5,
                       at(swell(r, 0.7, [147, 220], None, 700), 0.2) * 0.35), "deck")


@sound("champions/compactor_w_out")
def climb_out(r):
    # Doors bang open and the ram gives them a push.
    return room(r, mix(gas(r, 0.25, 2200, 0.8, [(0, 1), (0.25, 0)]) * 0.7, strike(r, "plate", 150, 0.4, 0.7, 0.4) * 0.8, thump(0.35, 160, 50, 0.09, 1.7), at(whoosh(r, 0.35, 260, 1200, 0.35), 0.04) * 0.6,
                       at(pump(r, 0.2, False), 0.2) * 0.4), "deck")


@sound("champions/compactor_e")
def snap_shut(r):
    # Flung wide with a gasp, then ka-chunk as they meet (0.45 s cast, slam at a third).
    return room(r, mix(pump(r, 0.13) * 0.8, suck(r, 0.15, 160, 1500, 2.2) * 0.6, at(chunk(r, 1.0, 1.0, 0.07), 0.12) * 1.3, at(crumbs(r, 0.35, 26), 0.22) * 0.4), "deck")


@sound("champions/compactor_e_impact", "hit", 2)
def snap_hit(r):
    return room(r, mix(thump(0.25, 160, 55, 0.07, 1.8), strike(r, "iron", r.uniform(300, 350), 0.25, 0.8, 0.2), smack(r, 0.05, 600, 5000, 0.012) * 0.8), "deck")


@sound("champions/compactor_r", "ult")
def full_load(r):
    # Three alarm beeps while the doors gape, and at half a second it drops over them.
    beeps = mix(*[at(beep(), 0.13 * i) for i in range(3)])
    gulp = mix(suck(r, 0.22, 90, 900, 2.0) * 0.8, at(chunk(r, 1.3, 1.2, 0.08), 0.2) * 1.2, at(boom(r, 0.9, 90, 32, 0.25), 0.24) * 0.6)
    return room(r, mix(beeps * 0.42, pump(r, 0.45) * 0.8, at(gulp, 0.3), at(crumbs(r, 0.6, 24), 0.62) * 0.4), "hangar", 0.14)


@sound("champions/compactor_r_press", "ult_land", 2)
def press(r):
    # The ram closes on whoever is inside.
    return room(r, mix(pump(r, 0.16, True) * 0.7, at(mix(thump(0.5, 118, 36, 0.14, 2.0), strike(r, "iron", 98, 0.6, 0.7, 0.4)), 0.08) * 1.2, at(crush(r, 0.42), 0.05) * 1.1), "deck")


@sound("champions/compactor_r_out", "ult")
def full_load_out(r):
    return room(r, mix(gas(r, 0.4, 1800, 0.8, [(0, 1), (0.4, 0)]) * 0.8, strike(r, "plate", 124, 0.7, 0.8, 0.6), thump(0.5, 150, 40, 0.13, 1.9), at(whoosh(r, 0.45, 180, 900, 0.3), 0.04) * 0.8,
                       at(crumbs(r, 0.5, 34), 0.05) * 0.6, at(chunk(r, 1.05, 0.7), 0.42) * 0.45), "deck")


@sound("champions/compactor_r_rescue", "ult_land")
def rescued(r):
    # It chokes: the doors are forced and it loses them.
    return room(r, mix(groan(r, 0.3, glide(0.3, 60, 170), 0.9, [(0, 0.4), (0.3, 1)], (240, 620, 1500)) * 0.8, at(mix(strike(r, "plate", 142, 0.9, 0.95, 0.8), strike(r, "steel", 610, 0.6, 0.9, 0.4) * 0.5,
                       smack(r, 0.09, 500, 6000, 0.02), thump(0.45, 140, 42, 0.12, 1.9)), 0.12), at(gas(r, 0.7, 2600, 0.8, [(0, 1), (0.7, 0)]), 0.18) * 0.6), "deck")


@sound("champions/compactor_fall", "land")
def fall(r):
    # Pressure goes at once, it sits down hard at 0.55 s, the doors swing out and a last lamp ticks off.
    sit = mix(strike(r, "plate", 88, 1.1, 0.7, 0.6), boom(r, 0.8, 95, 34, 0.2), smack(r, 0.08, 300, 4000, 0.02) * 0.6)
    doors = mix(at(strike(r, "plate", 134, 0.6, 0.6, 0.5), 0), at(strike(r, "plate", 168, 0.5, 0.6, 0.4), 0.16) * 0.8)
    return room(r, mix(gas(r, 0.6, 1300, 0.8, [(0, 1), (0.6, 0.1)]) * 0.5, lp(tone(glide(0.55, 170, 50), shape="saw"), 700) * line(0.55, (0, 0.5), (0.55, 0.1)) * 0.4, at(sit, 0.52) * 1.2,
                       at(groan(r, 0.35, 70, 0.7, None, (200, 480, 1000)), 0.66) * 0.45, at(doors, 0.93) * 0.5, at(crumbs(r, 0.7, 20), 0.58) * 0.5), "hangar", 0.16)


@sound("bodies/compactor_loop", "loop")
def idle(r):
    # A small diesel turning over, with a pump that comes and goes.
    d = 6.0
    return mix(motor(r, d, slow(r, d, 0.5, 10.5, 11.5), 3.0, 0.5) * 0.8, lp(pink(r, d), 420) * 0.3, lp(tone(slow(r, d, 0.3, 88, 100), shape="saw"), 420) * slow(r, d, 0.4, 0.05, 0.4) * 0.3)
