"""Ballast: a cargo container on a walking frame. Everything he does has that hollow box behind it."""
from build import sound
from studio import *


def box(r, f=64, d=1.2, full=0.5, ring=1.0):
    """The container struck: long corrugated walls booming, with loose cargo inside."""
    walls = mix(strike(r, "plate", f, d, 0.45, 1.1 * ring), strike(r, "plate", f * 1.52, d * 0.8, 0.55, 0.9 * ring) * 0.8, strike(r, "plate", f * 3.9, d * 0.5, 0.7, 0.5 * ring) * 0.5)
    # The air in it is one deep note of its own.
    air = bp(pink(r, d), 105, 190) * decay(d, 0.16 * ring, 0.004) * 2.6
    load = scatter(r, d * 0.6, [(0, 30), (d * 0.6, 5)], lambda q: strike(q, q.choice(["wood", "plate"]), q.uniform(260, 760), 0.09, 0.5, 0.6), [(0, 1), (d * 0.6, 0.2)], 0.5) * 0.5 * full
    return mix(walls, air, at(load, 0.03), smack(r, 0.05, 250, 3500, 0.01) * 0.6)


def strap(r, d=0.25, f=95):
    """Cargo webbing and a ratchet taking the strain."""
    return groan(r, d, glide(d, f * 0.7, f * 1.3), 0.7, None, (340, 760, 1500)) * 0.7


def weight(r, f=300):
    """A cast-iron test weight set down hard."""
    return mix(strike(r, "iron", f, 0.5, 0.7, 0.35), thump(0.2, 135, 55, 0.055))


@sound("attacks/ballast", "attack", 3)
def attack(r):
    # The frame's fist lands dull, and the freight in the hollow box slides and knocks after it.
    fist = mix(thump(0.3, 120, 40, 0.09) * 1.0, lp(smack(r, 0.05, 250, 2200, 0.014), 1800) * 0.8)
    freight = mix(*[at(strike(r, "wood", r.uniform(230, 480), 0.1, 0.6, 1.4), t) for t in (0.0, r.uniform(0.06, 0.08), r.uniform(0.12, 0.16))])
    return room(r, mix(whoosh(r, 0.17, 110, 520, 0.8, 0.9, 0.8) * 0.7, at(fist, 0.035), at(box(r, 84 * r.uniform(0.93, 1.08), 0.42, 0.8, 0.5), 0.05) * 0.7, at(freight, 0.09) * 0.8), "deck")


@sound("champions/ballast_q")
def heave(r):
    # Heaved overhead by 0.075 s, thrown by 0.13 s: a crate turns over twice in the air with its load knocking inside.
    lift = mix(strap(r, 0.16, 120), hoist(r, 0.12, 70) * 0.6)
    throw = mix(thump(0.35, 145, 44, 0.1) * 1.1, strike(r, "plate", 165, 0.4, 0.6, 0.45) * 0.6, gas(r, 0.2, 1500, 0.8, [(0, 1), (0.2, 0)]) * 0.3)
    turn = mix(*[at(whoosh(r, 0.16, 260, 1500, 0.5, 1.2, 0.4), 0.14 + 0.13 * i) * (1.1 - 0.25 * i) for i in range(2)])
    inside = scatter(r, 0.3, 34, lambda q: strike(q, "wood", q.uniform(220, 640), 0.09, 0.5, 0.8), [(0, 0.6), (0.3, 0.9)], 0.6) * 0.5
    return room(r, mix(lift, at(throw, 0.1), turn, at(inside, 0.14), at(box(r, 96, 0.4, 0.4, 0.4), 0.1) * 0.35), "deck")


@sound("champions/ballast_haul")
def haul(r):
    # Hauls himself over to the crate: shoves off at 0.05 s, straps creaking, the load sliding forward behind his head.
    shove = mix(thump(0.35, 130, 45, 0.1), strike(r, "plate", 150, 0.4, 0.6, 0.4) * 0.6, gas(r, 0.25, 1500, 0.8, [(0, 1), (0.25, 0)]) * 0.35)
    slide = scatter(r, 0.35, 45, lambda q: strike(q, "wood", q.uniform(240, 600), 0.08, 0.5, 0.8), [(0, 0.3), (0.3, 1), (0.35, 0.4)], 0.5) * 0.45
    return room(r, mix(strap(r, 0.3, 70), at(shove, 0.05), at(slide, 0.08), at(box(r, 78, 0.6, 0.6, 0.5), 0.12) * 0.55, whoosh(r, 0.46, 100, 520, 0.75, 0.8, 0.9)), "deck")


@sound("champions/ballast_q_land", "land")
def heave_land(r):
    # Frame and freight arrive together; the box catches up 0.06 s later.
    return room(r, mix(boom(r, 0.8, 115, 34, 0.2) * 1.1, strike(r, "iron", 120, 0.7, 0.7, 0.4) * 0.7, at(box(r, 66, 1.1, 1.0), 0.06) * 1.0, at(rubble(r, 0.6, 360), 0.04) * 0.6), "deck", 0.2)


@sound("champions/ballast_w")
def ballast_plating(r):
    # Hauls the container up behind his head by 0.09 s and thumps his chest plate.
    haul = mix(strap(r, 0.22, 110), hoist(r, 0.30, 60) * 1.8)
    chest = mix(strike(r, "plate", 175, 0.6, 0.5, 0.7), thump(0.3, 140, 60, 0.09))
    lights = swell(r, 1.0, [98, 146.8, 196], [(0, 0), (0.12, 1), (1.0, 0)], 700) * 0.55
    return room(r, mix(haul, at(chest, 0.09), at(box(r, 104, 0.5, 0.4, 0.4), 0.12) * 0.35, at(lights, 0.1) * 1.3, at(strike(r, "plate", 340, 0.4, 0.6, 0.6), 0.2) * 0.8, at(strike(r, "plate", 415, 0.4, 0.6, 0.6), 0.3) * 0.7, at(clamp_rim(r), 0.05) * 0.8), "deck")


def hoist(r, d=0.3, rate=44):
    """A chain hoist's pawl."""
    return scatter(r, d, rate, lambda q: strike(q, "steel", q.uniform(820, 960), 0.07, 0.8, 0.08), None, 0.3) * 0.55


def clamp_rim(r):
    # Clamping plates slam up along the rim, one after the next, and pin everyone in reach.
    clamps = mix(*[at(mix(strike(r, "plate", 190 * r.uniform(0.85, 1.2), 0.5, 0.8, 0.5), smack(r, 0.03, 600, 6000, 0.006) * 0.5), 0.025 + 0.012 * i) * 0.45 for i in range(9)])
    return room(r, mix(clamps, at(thump(0.45, 130, 42, 0.12), 0.03) * 1.1, at(strike(r, "iron", 148, 0.8, 0.8, 0.5), 0.13) * 0.8, at(hoist(r, 0.2, 60), 0.14) * 0.7), "deck")


@sound("champions/ballast_e")
def dead_weight(r):
    # The container thuds to the deck at 0.09 s, eight iron weights drop on the rim from 0.2 s, and the air presses down.
    iron = mix(*[at(weight(r, 330 * r.uniform(0.85, 1.2)), 0.2 + 0.017 * i) * (0.6 - 0.03 * i) for i in range(8)])
    press = mix(*[at(mix(tone(glide(0.4, 150, 58)), 0.4 * tone(glide(0.4, 301, 118))) * bell(0.4, 0.3, 1.2), 0.3 + 0.42 * i) * (0.65 - 0.12 * i) for i in range(5)])
    creak = groan(r, 1.6, glide(1.6, 40, 22), 0.7, [(0, 0), (0.2, 0.8), (1.6, 0)], (210, 480, 990)) * 0.45
    return room(r, mix(hoist(r, 0.09, 70) * 0.7, strap(r, 0.12, 90) * 0.6, at(box(r, 60, 1.2, 0.8), 0.085), iron, press, at(creak, 0.35)), "deck")


@sound("champions/ballast_pickup", "soft")
def pickup(r):
    # The crate swings back up onto his back and the ratchet takes it.
    return room(r, mix(hoist(r, 0.2, 60) * 0.9, at(box(r, 118, 0.4, 0.5, 0.4), 0.14) * 0.8, at(strap(r, 0.18, 120), 0.12), at(strike(r, "steel", 900, 0.15, 0.7, 0.2), 0.26) * 0.4), "deck")


@sound("champions/ballast_r", "ult")
def jettison(r):
    # A fist on the release at 0.05 s, then every load lamp blinks three times, each quicker than the last, until 0.6 s.
    lever = mix(strike(r, "iron", 150, 0.5, 0.7, 0.4), thump(0.35, 135, 45, 0.1), smack(r, 0.04, 500, 5000, 0.008) * 0.5)
    lamp = lambda f: mix(tone(glide(0.09, f, f * 0.97)), 0.5 * tone(glide(0.09, f * 1.5, f * 1.46))) * bell(0.09, 0.2, 1.0)
    blinks = mix(*[at(mix(lamp(420 + 60 * i), strike(r, "steel", 700, 0.06, 0.6, 0.1) * 0.3), t) * (0.6 + 0.15 * i) for i, t in enumerate([0.12, 0.33, 0.48])])
    seams = groan(r, 0.5, glide(0.5, 48, 105), 0.9, [(0, 0.2), (0.5, 1)], (240, 560, 1200)) * 0.8
    return room(r, mix(at(lever, 0.04), at(gas(r, 0.45, 1300, 0.8, [(0, 0.3), (0.45, 1)]), 0.12) * 0.35, blinks, at(seams, 0.1)), "hangar", 0.18)


@sound("champions/ballast_r_land", "ult_land")
def jettison_land(r):
    # The crates burst: walls, doors, and what was in them bouncing out for a second.
    burst = mix(boom(r, 1.4, 112, 27, 0.36) * 1.25, box(r, 48, 2.0, 1.0, 1.4) * 1.2, smack(r, 0.12, 250, 5000, 0.024), at(groan(r, 0.5, glide(0.5, 130, 55), 1.0, [(0, 1), (0.5, 0)], (420, 930, 1800)), 0.03) * 0.6)
    crate = lambda: mix(strike(r, "wood", r.uniform(150, 270), 0.2, 0.7, 2.0), thump(0.15, 140, 70, 0.04) * 0.8, scatter(r, 0.1, 80, lambda q: strike(q, "wood", q.uniform(500, 1300), 0.04, 0.8, 0.7), None, 0.5) * 0.5)
    crates = mix(*[at(crate(), 0.28 + 0.13 * i + r.uniform(0, 0.06)) * (0.8 - 0.08 * i) for i in range(7)])
    doors = mix(at(strike(r, "plate", 118, 1.0, 0.7, 0.9), 0.17), at(strike(r, "plate", 124, 0.8, 0.6, 0.7), 0.52) * 0.6)
    return room(r, mix(burst, doors * 0.8, crates, at(rubble(r, 1.2, 420, [(0, 60), (1.2, 5)], "plate"), 0.06) * 0.5), "hangar", 0.22)


@sound("champions/ballast_passive_cleave_heal", "soft")
def second_haul(r):
    # The swing carries on through everyone near, and the load lamps glow warm.
    swing = whoosh(r, 0.3, 140, 760, 0.35, 0.9, 0.9)
    hit = mix(strike(r, "iron", 172, 0.5, 0.7, 0.35), thump(0.3, 135, 48, 0.09))
    warm = swell(r, 0.8, [196, 246.9, 293.7], [(0, 0), (0.15, 1), (0.8, 0)], 1100) * 0.5
    return room(r, mix(swing, at(hit, 0.07) * 0.9, at(box(r, 88, 0.5, 0.4, 0.5), 0.1) * 0.5, at(warm, 0.14)), "deck")


@sound("champions/ballast_fall", "land")
def fall(r):
    # His death: straps let go one by one, the container slides off and lands at 0.98 s, rocks, and the frame drops.
    snap = lambda: mix(smack(r, 0.05, 700, 6000, 0.008), strap(r, 0.16, 130) * 0.6)
    slide = groan(r, 0.7, glide(0.7, 55, 95), 0.8, [(0, 0.2), (0.6, 1), (0.7, 0)], (230, 520, 1100)) * 0.7
    return room(r, mix(at(snap(), 0.18) * 0.7, at(snap(), 0.34) * 0.8, at(slide, 0.28), at(mix(box(r, 54, 1.6, 1.0, 1.2), boom(r, 0.8, 105, 34, 0.2)), 0.98), at(mix(thump(0.4, 125, 48, 0.1), strike(r, "plate", 180, 0.5, 0.6, 0.4) * 0.7), 1.12) * 0.7,
                       at(box(r, 60, 0.7, 0.6, 0.6), 1.27) * 0.4), "deck", 0.2)
