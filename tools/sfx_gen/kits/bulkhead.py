"""Bulkhead: a walking blast door. Hydraulics, a hatch wheel and pressure."""
from build import sound
from studio import *


def door(r, size=1.0, d=0.9):
    """A blast door meeting its frame."""
    return mix(thump(0.45, 118 / size, 40, 0.11, 1.8), strike(r, "plate", 96 / size, d, 0.75, 0.7), strike(r, "iron", 141 / size, d, 0.7, 0.4) * 0.8,
               strike(r, "steel", 610 / size, d * 0.4, 0.9, 0.12) * 0.35, smack(r, 0.05, 400, 5000, 0.009) * 0.8)


def piston(r, d=0.22, up=True):
    return mix(gas(r, d, 1700 if up else 1100, 0.9, [(0, 0.3), (d * 0.3, 1), (d, 0)]) * 0.7, lp(tone(glide(d, 90, 170) if up else glide(d, 170, 80), shape="saw"), 700) * bell(d, 0.5, 1) * 0.5)


def bolts(r, n=4, gap=0.05):
    return mix(*[at(mix(strike(r, "steel", 330 * r.uniform(0.95, 1.05), 0.16, 0.9, 0.15), thump(0.1, 170, 90, 0.025) * 0.7), gap * i) for i in range(n)])


@sound("attacks/bulkhead", "attack", 3)
def attack(r):
    return room(r, mix(piston(r, 0.12) * 1.2, at(door(r, 0.72, 0.4), 0.035) * 0.8, at(gas(r, 0.3, line(0.3, (0, 3400), (0.3, 1500)), 0.8, [(0, 0), (0.02, 1), (0.12, 0.5), (0.3, 0)]), 0.07) * 0.9), "deck")


@sound("champions/bulkhead_q")
def blast_door(r):
    # The whole frame tips forward and slams.
    return room(r, mix(piston(r, 0.2) * 0.8, whoosh(r, 0.24, 110, 520, 0.7, 0.9, 0.9), at(door(r, 1.0, 1.1), 0.13) * 1.2, at(strike(r, "steel", 415, 0.9, 0.8, 0.5), 0.13) * 0.5, at(gas(r, 0.6, 3200, 0.7, [(0, 1), (0.6, 0)]), 0.16) * 0.5, at(bolts(r, 2, 0.06), 0.3) * 0.4), "deck")


@sound("champions/bulkhead_w")
def seal(r):
    # The slats swing open, close round the ally, and the wheel locks them.
    wheel = scatter(r, 0.42, [(0, 26), (0.42, 12)], lambda q: strike(q, "steel", 880 * q.uniform(0.97, 1.03), 0.07, 0.8, 0.08), None, 0.3) * 0.5
    return room(r, mix(piston(r, 0.22), at(door(r, 0.82, 0.6), 0.2) * 0.9, at(wheel, 0.26), at(bolts(r, 4), 0.62) * 0.9, at(swell(r, 0.7, [131, 196], None, 700), 0.2) * 0.35), "deck")


@sound("champions/bulkhead_e")
def leak(r):
    # A seam lets go: groaning metal, then at 0.5 s the pressure finds its way out for 3 s.
    strain = groan(r, 0.5, glide(0.5, 50, 120), 0.7, [(0, 0.2), (0.5, 1)], (220, 510, 1200)) * 0.7
    d = 2.7
    jet = gas(r, d, line(d, (0, 2600), (0.3, 1900), (d, 1300)), 0.8, [(0, 1), (0.25, 0.75), (1.8, 0.45), (d, 0)], 0.5)
    return room(r, mix(door(r, 0.7, 0.3) * 0.4, strain, at(mix(smack(r, 0.09, 500, 6000, 0.02), strike(r, "plate", 260, 0.5, 0.9, 0.5) * 0.7, thump(0.3, 130, 55, 0.08)), 0.48), at(jet, 0.48)), "deck")


@sound("champions/bulkhead_sealed", "land")
def sealed(r):
    # Something runs into the seal: the hatch takes it and the wheel jumps a tooth.
    return room(r, mix(door(r, 0.78, 0.6) * 1.1, smack(r, 0.06, 500, 7000, 0.012), at(strike(r, "steel", 720, 0.4, 0.8, 0.3), 0.05) * 0.5, at(gas(r, 0.3, 2600, 0.8, [(0, 1), (0.3, 0)]), 0.04) * 0.4), "deck")


@sound("champions/bulkhead_r", "ult")
def decompression(r):
    # Three warning clanks, then the panels run out to both sides, one after the other, and lock.
    panels = mix(*[at(mix(piston(r, 0.18) * 0.7, at(door(r, 0.95 + 0.12 * i, 0.8), 0.1)), 0.16 + 0.11 * i) * (0.8 + 0.1 * i) for i in range(4)])
    hum = swell(r, 1.4, [65.4, 98, 131], [(0, 0), (0.2, 1), (1.4, 0)], 480) * 0.5
    return room(r, mix(bolts(r, 3, 0.06) * 0.8, panels, at(boom(r, 0.9, 90, 32, 0.24), 0.5) * 0.9, at(bolts(r, 4, 0.04), 0.66) * 0.9, at(hum, 0.5)), "hangar", 0.16)


@sound("champions/bulkhead_open", "ult_land")
def opened(r):
    # The door is thrown open and the whole room's air goes out over it.
    d = 1.5
    wind = mix(sweep_filter(pink(r, d), glide(d, 1600, 320, 0.7), 1.1) * 1.8, sweep_filter(white(r, d), slow(r, d, 3, 1500, 3200), 5.0) * 0.3, bp(pink(r, d), 60, 200) * 1.1)
    return room(r, mix(smack(r, 0.1, 400, 7000, 0.016), door(r, 1.25, 1.2) * 1.1, boom(r, 1.0, 105, 32, 0.24), at(wind * line(d, (0, 0), (0.06, 1), (0.5, 0.55), (d, 0)), 0.02) * 0.9), "hangar", 0.18)


@sound("champions/bulkhead_fall", "land")
def fall(r):
    # Pressure drops, the frame tips, and the door lands flat at 1.0 s.
    tip = groan(r, 0.97, glide(0.97, 36, 95), 0.8, [(0, 0.2), (0.97, 1)], (170, 400, 950)) * 0.7
    return room(r, mix(gas(r, 0.8, 1300, 0.8, [(0, 1), (0.8, 0.1)]) * 0.35, tip, at(mix(door(r, 1.35, 1.6), boom(r, 0.8, 95, 34, 0.2)), 1.01) * 1.2,
                       at(door(r, 0.9, 0.6), 1.19) * 0.35, at(scatter(r, 0.6, [(0, 22), (0.6, 3)], lambda q: strike(q, "plate", q.uniform(400, 1300), 0.2, 0.7, 0.3)), 1.06) * 0.4), "hangar", 0.18)
