"""Grave Guard (Vigil): iron on stone, ivy, candles, and one far bell on the ultimate and at the end."""
from build import sound
from kits.skins._hills import *
from studio import *

TOLL = 207.7


def iron(r, f=230, d=0.6, ring=0.45):
    """Old armor: heavy, a little loose, no shine left in it."""
    return mix(strike(r, "iron", f, d, 0.8, ring), strike(r, "plate", f * 1.62, d * 0.6, 0.7, 0.2) * 0.4, thump(0.2, 150, 62, 0.05) * 0.7)


def slab(r, size=1.0):
    """A headstone set on end."""
    return mix(thump(0.45, 125 / size, 44, 0.12) * 1.2, strike(r, "stone", 195 / size, 0.6, 0.75, 1.9), grind(r, 0.2, [(0, 1), (0.2, 0)]) * 0.6)


def sword(r, f=520, d=0.7):
    """A broad blade that has not been polished for a century."""
    return mix(strike(r, "steel", f, d, 0.8, 0.35), strike(r, "iron", f * 0.52, d * 0.7, 0.7, 0.3) * 0.7)


def ivy(r, d, amp=None):
    """Ivy running over stone: leaves and small dry stems."""
    stems = scatter(r, d, [(0, 70), (d, 130)], lambda q: bp(white(q, 0.018), 700, 4200) * decay(0.018, 0.004, 0.0005) * 1.6, None, 0.5)[:n_of(d)]
    return (stems + bp(pink(r, d), 600, 3000) * slow(r, d, 24, 0.1, 0.9) * 0.6) * (line(d, *amp) if amp else line(d, (0, 0.3), (d * 0.7, 1), (d, 0)))


def candle(r, d=0.35):
    """One catching."""
    return mix(bp(pink(r, d), 300, 1600) * bell(d, 0.2, 1.0) * 1.2, scatter(r, d, 26, lambda q: bp(white(q, 0.008), 1500, 7000) * decay(0.008, 0.0015) * 1.2)[:n_of(d)] * 0.5)


@sound("skins/vigil_grave_guard_attack", "attack", 3)
def attack(r):
    f = r.uniform(0.93, 1.08)
    return cut(room(r, mix(whoosh(r, 0.14, 220, 1050, 0.7) * 0.7, at(mix(sword(r, 470 * f, 0.4), thump(0.25, 155, 56, 0.06) * 1.1, strike(r, "stone", 260 * f, 0.2, 0.8, 1.2) * 0.7), 0.025)), "deck"), 0.48, 0.12)


@sound("skins/vigil_grave_guard_q")
def advance(r):
    # Iron boots that have not moved in a hundred years, all moving at once.
    boots = mix(*[at(mix(iron(r, 260 - 15 * i, 0.2, 0.2), thump(0.14, 150, 70, 0.035)), 0.02 + 0.085 * i) * (0.6 + 0.1 * i) for i in range(4)])
    return room(r, mix(grind(r, 0.2, [(0, 1), (0.2, 0)]) * 0.6, boots, whoosh(r, 0.42, 150, 900, 0.5, 0.9, 0.9) * 1.1, cloth(r, 0.3, 1.4) * 0.5), "deck")


@sound("skins/vigil_grave_guard_q_land", "land")
def advance_land(r):
    return cut(room(r, mix(iron(r, 185, 0.8, 0.6), slab(r, 1.1) * 1.0, boom(r, 0.6, 135, 45, 0.13) * 0.8, smack(r, 0.05, 350, 4500, 0.012) * 0.8, at(stones_fall(r, 0.5, None, 420), 0.04) * 0.7), "deck"), 0.75, 0.19)


@sound("skins/vigil_grave_guard_w")
def headstones(r):
    # The sword goes point down; one stone after another stands up round her, and the candles catch.
    rise = mix(*[at(slab(r, 1.15 - 0.07 * i), 0.09 + 0.07 * i) * (0.65 + 0.04 * i) for i in range(5)])
    lit = mix(*[at(candle(r), 0.42 + 0.08 * i) for i in range(5)])
    return cut(room(r, mix(at(sword(r, 440, 0.9), 0.03) * 1.0, rise, lit * 0.6, at(swell(r, 0.8, [103.8, 155.6, 207.7], None, 800), 0.3) * 0.4), "deck", 0.18), 1.0, 0.25)


@sound("skins/vigil_grave_guard_w_impact", "hit", 2)
def headstones_hit(r):
    return room(r, mix(slab(r, 0.95), iron(r, 250, 0.3, 0.25) * 0.7, smack(r, 0.05, 400, 4500, 0.012) * 0.8, stones_fall(r, 0.35, None, 500) * 0.7), "deck")


@sound("skins/vigil_grave_guard_e")
def vine(r):
    # Ivy off her arm and over the ground, faster than ivy goes.
    return room(r, mix(sword(r, 600, 0.3) * 0.5, thump(0.16, 165, 80, 0.04) * 0.7, whoosh(r, 0.34, 300, 1900, 0.3, 1.3, 0.6) * 1.0, ivy(r, 0.5) * 1.3, at(grind(r, 0.3, None, 220, 1300), 0.05) * 0.4), "deck")


@sound("skins/vigil_grave_guard_e_impact", "hit", 2)
def vine_hit(r):
    # It takes hold, and pulls tight at 0.38 s.
    tight = mix(groan(r, 0.25, glide(0.25, 70, 120), 0.8, None, (260, 640, 1400)) * 0.7, strike(r, "wood", 320, 0.15, 0.8, 0.8) * 0.6)
    return cut(room(r, mix(thump(0.24, 165, 60, 0.06), strike(r, "stone", 280, 0.25, 0.8, 1.2) * 0.8, smack(r, 0.04, 500, 5000, 0.009) * 0.7, at(ivy(r, 0.38), 0.04) * 1.0, at(tight, 0.32) * 0.6), "deck"), 0.6, 0.15)


@sound("skins/vigil_grave_guard_r", "ult")
def last_post(r):
    # The far bell tolls, the ground gives, and every candle in the yard lights at once. It tolls again.
    d = 2.6
    stones = mix(*[at(slab(r, s), t) for s, t in ((1.3, 0.09), (1.1, 0.2), (1.0, 0.3), (0.92, 0.38), (0.85, 0.45))])
    lit = mix(*[at(candle(r, 0.5), 0.3 + 0.045 * i) for i in range(10)])
    return cut(room(r, mix(at(bell_far(r, TOLL, d), 0.02) * 1.1, boom(r, 1.0, 118, 36, 0.24) * 0.9, stones * 0.75, lit * 0.6, at(ivy(r, 1.0, [(0, 0), (0.3, 1), (1.0, 0)]), 0.3) * 0.5, at(deep(r, 1.8, 51.9), 0.2) * 0.6, at(bell_far(r, TOLL, 1.6), 1.15) * 0.55), "cave", 0.24), 2.1, 0.4)


@sound("skins/vigil_grave_guard_passive_spellblade", "soft")
def lights_one(r):
    return room(r, mix(candle(r, 0.4), at(strike(r, "iron", 830, 0.3, 0.5, 0.3), 0.2) * 0.3), "tight")


@sound("skins/vigil_grave_guard_passive_spellblade_hit", "land")
def on_duty(r):
    # The full weight of the sword, and the candles answer.
    back = mix(candle(r, 0.5), swell(r, 0.5, [207.7, 311.1], None, 1000) * 0.5)
    return cut(room(r, mix(sword(r, 390, 0.8) * 1.0, thump(0.38, 150, 44, 0.1) * 1.2, strike(r, "stone", 200, 0.4, 0.8, 1.5) * 0.9, smack(r, 0.05, 400, 5500, 0.012), at(back, 0.14) * 0.7), "deck"), 0.75, 0.19)


@sound("skins/vigil_grave_guard_fall", "land")
def fall(r):
    # She goes down on one knee, set at 0.81 s, and stiffens to stone there. The candles go out one by one, the last at 1.45 s.
    stiff = mix(grind(r, 1.2, [(0, 0.15), (0.6, 0.8), (0.9, 0.7), (1.2, 0)], 140, 900) * 0.7, scatter(r, 0.75, [(0, 20), (0.75, 70)], lambda q: tick(q, q.uniform(700, 1900), 0.05)) * 0.4)
    out = mix(*[at(bp(white(r, 0.12), 900, 4200) * decay(0.12, 0.03, 0.004), t) for t in (0.3, 0.48, 0.66, 0.84, 1.02, 1.45)]) * 0.4
    return cut(room(r, mix(stiff, at(mix(slab(r, 1.2) * 0.9, iron(r, 190, 0.6, 0.45) * 1.0, at(stones_fall(r, 0.5, None, 400), 0.03) * 0.5), 0.81), out), "cave", 0.18), 1.7, 0.4)


@sound("skins/vigil_grave_guard_death")
def relieved(r):
    # The bell, once, and a breath let out inside a helmet.
    breath = bp(pink(r, 0.9), 350, 1500) * line(0.9, (0, 0), (0.12, 1), (0.9, 0)) * slow(r, 0.9, 10, 0.7, 1.0)
    return cut(room(r, mix(bell_far(r, TOLL * 0.75, 1.5), breath * 1.5, groan(r, 0.6, glide(0.6, 80, 50), 0.4, None, (300, 720, 1500)) * 0.3), "cave", 0.26), 1.4, 0.35)
