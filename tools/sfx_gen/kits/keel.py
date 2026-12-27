"""Keel: a two-ton grav anchor, its chain, hull plates and a ship's bell."""
from build import sound
from studio import *

BELL = 392.0  # the Steadfast's bell, on every ability that protects somebody


def anchor(r, size=1.0, d=1.6, ring=1.0):
    return mix(strike(r, "iron", 88 / size, d, 0.75, ring), strike(r, "iron", 213 / size, d, 0.9, ring * 0.7) * 0.6,
               strike(r, "plate", 560 / size, d * 0.6, 0.9, 0.6) * 0.35, smack(r, 0.08, 700, 7000, 0.012) * 0.8)


def plate(r, f=150):
    """A hull plate locking home."""
    return mix(strike(r, "plate", f, 0.7, 0.7, 0.55), thump(0.25, 150, 62, 0.07) * 0.8, smack(r, 0.05, 500, 6000, 0.008) * 0.7)


def bell(r, f=BELL, d=1.8):
    return strike(r, "bell", f, d, 0.35, 0.8, 0.002)


@sound("attacks/keel", "attack", 3)
def attack(r):
    swing = whoosh(r, 0.2, 130, 620, 0.8, 1.0) * 0.8
    hit = mix(anchor(r, 0.72, 0.45, 0.3) * 0.9, thump(0.35, 145, 48, 0.1) * 1.1, chain(r, 0.24, 34, 2100, 1, [(0, 0.9), (0.24, 0.2)]) * 0.55)
    return room(r, mix(swing, at(hit, 0.035)), "deck")


@sound("champions/keel_q")
def tow_cable(r):
    # Thrown (0 to 0.4 s, the cable's delay), snaps taut, then hauled in two pulls.
    fly = mix(whoosh(r, 0.42, 300, 1500, 0.35) * 0.8, chain(r, 0.4, 48, 2500, 0.8, [(0, 0.5), (0.3, 1), (0.4, 0.4)]) * 0.7)
    taut = mix(strike(r, "steel", 196, 0.7, 0.9, 0.5) * 0.8, strike(r, "iron", 180, 0.6, 0.8, 0.6) * 0.8, smack(r, 0.05, 900, 8000, 0.01), thump(0.25, 120, 60, 0.07))
    haul = lambda: mix(groan(r, 0.26, glide(0.26, 48, 84), 0.4, [(0, 0), (0.05, 1), (0.26, 0)], (240, 520, 1150)) * 0.7,
                       scatter(r, 0.24, 38, lambda q: strike(q, "plate", 1150, 0.06, 0.8, 0.3)) * 0.4)
    return room(r, mix(anchor(r, 0.5, 0.3, 0.25) * 0.35, fly, at(taut, 0.39), at(haul(), 0.46), at(haul(), 0.74)), "deck")


@sound("champions/keel_w")
def brace(r):
    # He leaps to the ally and slams two plates and the shaft down as a wall.
    leap = mix(whoosh(r, 0.34, 150, 780, 0.6), cloth(r, 0.3, 0.9) * 0.6)
    wall = mix(plate(r, 188), at(plate(r, 251), 0.09) * 0.9)
    hum = swell(r, 0.8, [196, 294], [(0, 0), (0.1, 1), (0.8, 0)], 900) * 0.3
    return room(r, mix(leap, at(wall, 0.2), at(hum, 0.24), at(bell(r, BELL, 1.2), 0.27) * 0.45), "deck")


@sound("champions/keel_e")
def anchor_drop(r):
    # The big sweep, then chain runs out while the anchor hangs and falls.
    sweep = whoosh(r, 0.32, 110, 640, 0.5, 0.9, 0.8)
    run = chain(r, 0.62, [(0, 24), (0.62, 74)], 1700, 1.3, [(0, 0.3), (0.5, 1), (0.62, 0.7)])
    fall = whoosh(r, 0.6, 210, 760, 0.93, 1.6, 0.7) * line(0.6, (0, 0), (0.35, 0.2), (0.6, 1))
    return room(r, mix(sweep, at(run, 0.05) * 0.85, at(fall, 0.05) * 0.8), "deck")


@sound("champions/keel_e_land", "land")
def anchor_land(r):
    hit = mix(boom(r, 1.0, 105, 34, 0.24) * 1.15, anchor(r, 1.15, 2.0, 0.9) * 1.0)
    tear = groan(r, 0.5, glide(0.5, 95, 44), 0.9, [(0, 0.6), (0.06, 1), (0.5, 0)], (310, 690, 1500)) * 0.5
    slump = at(chain(r, 0.6, [(0, 40), (0.6, 8)], 1500, 1.4, [(0, 1), (0.6, 0.2)]), 0.12) * 0.55
    grit = mix(rubble(r, 0.8, 260), rubble(r, 0.6, 700, None, "plate") * 0.4)
    return room(r, mix(hit, at(tear, 0.02), slump, at(grit, 0.03) * 0.8), "hangar", 0.2)


@sound("champions/keel_r", "ult")
def last_line(r):
    # Lifted overhead (0.15 s), the bell, then seven plates rise around him.
    up = mix(chain(r, 0.35, 45, 1900, 1.2) * 0.6, whoosh(r, 0.34, 120, 560, 0.7))
    plates = mix(*[at(plate(r, 98 * 1.095 ** i) * (0.65 + 0.05 * i), 0.2 + 0.055 * i) for i in range(7)])
    horn = swell(r, 2.0, [73.4, 110, 146.8, 220], [(0, 0), (0.25, 1), (1.1, 0.7), (2.0, 0)], 780)
    ring = mix(bell(r, BELL / 2, 2.4), at(bell(r, BELL, 2.0), 0.02) * 0.6)
    return room(r, mix(up, at(ring, 0.17) * 0.75, plates * 0.8, at(horn, 0.2) * 0.8, at(boom(r, 0.8, 90, 38, 0.2), 0.58) * 0.6), "hangar")


@sound("champions/keel_passive_escort_aura", "soft")
def escort(r):
    return room(r, mix(bell(r, BELL, 1.2) * 0.8, at(bell(r, BELL * 1.5, 1.0), 0.09) * 0.55, plate(r, 260) * 0.3), "deck")


@sound("champions/keel_fall", "land")
def fall(r):
    # His death: the anchor slips off his shoulder and lands at 1.04 s, bounces, settles.
    slip = chain(r, 0.8, [(0, 6), (0.8, 40)], 1700, 1.2, [(0, 0.2), (0.8, 0.8)]) * 0.5
    down = mix(anchor(r, 1.0, 1.6, 0.8), thump(0.5, 120, 44, 0.13))
    return room(r, mix(at(cloth(r, 0.4, 1.0), 0.35) * 0.5, at(slip, 0.2), at(down, 1.04), at(anchor(r, 0.9, 1.0, 0.5), 1.23) * 0.35,
                       at(chain(r, 0.5, [(0, 40), (0.5, 5)], 1500, 1.4), 1.08) * 0.5), "deck")
