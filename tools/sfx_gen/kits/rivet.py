"""Rivet: a pneumatic rivet driver the size of a door, dock steam and hot rivets."""
from build import sound
from studio import *


def puff(r, d=0.12, f=2300):
    """The driver breathing out: one short push of dock air."""
    return gas(r, d, f, 0.8, [(0, 1), (d * 0.4, 0.5), (d, 0)], 0.2)


def driver(r, size=1.0, ring=1.0):
    """The driver's stroke: the slug hits the die, the die hits the deck."""
    return mix(smack(r, 0.05, 900, 8000, 0.007), strike(r, "iron", 176 / size, 0.6, 0.9, 0.3 * ring) * 0.8,
               strike(r, "steel", 640 / size, 0.4, 0.95, 0.10 * ring) * 0.5, thump(0.28, 165, 52, 0.075) * 1.1)


def rivets(r, d=0.6, amp=None):
    """Hot rivets bouncing over deck plate."""
    return scatter(r, d, [(0, 34), (d, 7)], lambda q: strike(q, "steel", q.uniform(1700, 3300), 0.14, 0.9, 0.12), amp or [(0, 0.8), (d, 0.3)], 0.5) * 0.4


@sound("attacks/rivet", "attack", 3)
def attack(r):
    # Cocked over the shoulder, then the die lands and the piston fires once.
    swing = whoosh(r, 0.17, 140, 640, 0.8, 1.0, 0.7) * 0.7
    return room(r, mix(swing, at(driver(r, r.uniform(0.95, 1.08), 0.7), 0.035), at(puff(r, 0.14), 0.07) * 0.5), "deck")


@sound("champions/rivet_q")
def rivet_slam(r):
    # The die comes down at 0.085 s and the piston cycles every 0.09 s while he leans on it.
    pump = mix(*[at(mix(driver(r, 1.25 + 0.03 * i, 0.4) * 0.55, at(puff(r, 0.08, 2600), 0.03) * 0.6), 0.085 + 0.09 * i) * (1.0 - 0.13 * i) for i in range(5)])
    return room(r, mix(whoosh(r, 0.1, 200, 900, 0.8) * 0.6, puff(r, 0.1) * 0.4, pump, at(gas(r, 0.5, 1900, 0.7, [(0, 0), (0.06, 1), (0.5, 0)]), 0.42) * 0.35), "deck")


@sound("champions/rivet_q_impact", "hit", 2)
def rivet_slam_hit(r):
    # The loaded blow: a white-hot rivet goes all the way in.
    return room(r, mix(driver(r, 0.9, 1.3) * 1.1, at(strike(r, "plate", 235, 0.6, 0.8, 0.7), 0.012) * 0.7, at(gas(r, 0.4, 3600, 0.9, [(0, 1), (0.4, 0)]), 0.03) * 0.4,
                       at(rivets(r, 0.45), 0.06) * 0.8), "deck")


@sound("champions/rivet_w")
def shoulder_check(r):
    # Shoulder down at 0.08 s, boots pounding the deck, steam trailing behind him.
    kick = mix(thump(0.25, 150, 60, 0.07), puff(r, 0.3, 1700) * 0.8, cloth(r, 0.2, 1.0) * 0.5)
    run = mix(*[at(mix(strike(r, "plate", 210 + 25 * i, 0.2, 0.6, 0.4) * 0.6, thump(0.12, 150, 65, 0.035) * 0.7), 0.07 + 0.075 * i) for i in range(3)])
    return room(r, mix(kick, run, whoosh(r, 0.36, 170, 900, 0.7, 0.9, 0.8) * 0.9, gas(r, 0.45, 2100, 0.7, [(0, 0.2), (0.2, 0.7), (0.45, 0)]) * 0.35), "deck")


@sound("champions/rivet_w_land", "land")
def shoulder_check_land(r):
    # A shoulder plate meets somebody: heavy, flat and close, then rivets skip away.
    hit = mix(thump(0.45, 150, 44, 0.12) * 1.2, strike(r, "plate", 150, 0.7, 0.6, 0.7), strike(r, "plate", 320, 0.4, 0.8, 0.4) * 0.5, smack(r, 0.07, 300, 4500, 0.015))
    return room(r, mix(hit, at(rubble(r, 0.5, 520, None, "plate"), 0.03) * 0.5, at(rivets(r, 0.55), 0.06), at(puff(r, 0.35, 1800), 0.05) * 0.5), "deck")


@sound("champions/rivet_e")
def overtime(r):
    # The shift whistle: three steam pipes, blown as he punches the driver skyward.
    d = 0.95
    env_ = line(d, (0, 0), (0.03, 0.7), (0.12, 1), (0.6, 0.85), (d, 0))
    bend = line(d, (0, 0.90), (0.09, 1.0), (0.62, 1.0), (d, 0.93))
    pipes = sum(tone(f * bend * slow(r, d, 9, 0.996, 1.004), ph=i) + 0.35 * tone(f * 2 * bend) for i, f in enumerate((523.3, 622.3, 784.0)))
    chiff = sweep_filter(white(r, d), 1500 * bend, 3.0) * 1.6 + hp(white(r, d), 4500) * 0.25
    vents = mix(*[at(puff(r, 0.16, 1500 + 90 * i), 0.10 + 0.13 * i) * (0.9 - 0.08 * i) for i in range(8)])
    return room(r, mix(driver(r, 1.3, 0.3) * 0.5, at((pipes * 0.26 + chiff * 0.4) * env_, 0.02), vents * 0.7), "deck", 0.24)


@sound("champions/rivet_r", "ult")
def pneumatic_driver(r):
    # Pressure climbs, he vaults, and the first stroke lands at 0.15 s with the rest hammering after it.
    d = 0.62
    charge = gas(r, 0.16, 1200, 0.9, [(0, 0.4), (0.14, 1), (0.16, 0)]) * 0.6
    strokes = mix(*[at(driver(r, 1.0 + 0.05 * i, 0.5) * (1.0 - 0.17 * i), 0.15 + 0.105 * i) for i in range(4)])
    whine = tone(glide(d, 190, 520, 0.8), shape="saw")
    whine = lp(whine, 1700) * line(d, (0, 0.2), (0.2, 0.8), (d, 0)) * 0.28
    return room(r, mix(charge, whoosh(r, 0.3, 130, 760, 0.45, 0.9, 0.8), strokes, whine, at(gas(r, 0.55, 2000, 0.7, [(0, 1), (0.55, 0)]), 0.18) * 0.5), "deck")


@sound("champions/rivet_r_land", "ult_land")
def pneumatic_driver_land(r):
    # The yard's pile driver falls twice, 0.06 s and 0.33 s in, and nails the deck shut.
    pile = lambda big: mix(boom(r, 0.9, 118, 32, 0.22) * big, strike(r, "iron", 94, 1.3, 0.9, 0.7), strike(r, "iron", 231, 0.8, 0.95, 0.5) * 0.6, smack(r, 0.09, 500, 8000, 0.014))
    ring = mix(*[at(strike(r, "steel", 880 * 1.07 ** i, 0.35, 0.9, 0.12), 0.09 + 0.022 * i) * 0.25 for i in range(10)])
    return room(r, mix(at(pile(1.2), 0.03), at(pile(1.0), 0.33) * 0.85, ring, at(gas(r, 0.9, 1700, 0.7, [(0, 1), (0.3, 0.6), (0.9, 0)]), 0.36) * 0.6,
                       at(rubble(r, 0.8, 300), 0.08) * 0.7, at(rivets(r, 0.9), 0.12)), "hangar", 0.2)


@sound("champions/rivet_passive", "soft", 2)
def work_hardened(r):
    # Every third blow: psht, and the rivet is home.
    return room(r, mix(puff(r, 0.07, 3000) * 0.6, at(driver(r, 0.72, 0.8), 0.03) * 0.8, at(strike(r, "steel", 1250, 0.4, 0.9, 0.3), 0.035) * 0.35), "tight")


@sound("champions/rivet_nail", "land")
def nailed_down(r):
    # Three rivets go all the way through, one after another, and the plate rings.
    three = mix(*[at(driver(r, 0.95 + 0.1 * i, 1.1) * (0.85 + 0.12 * i), 0.055 * i) for i in range(3)])
    return room(r, mix(three, at(strike(r, "plate", 142, 0.9, 0.8, 0.9), 0.12) * 0.8, at(gas(r, 0.5, 3000, 0.8, [(0, 1), (0.5, 0)]), 0.13) * 0.4), "deck")


@sound("champions/rivet_vent", "soft")
def still_going(r):
    # Both vents open again: he isn't done.
    return room(r, mix(puff(r, 0.2, 1700), at(puff(r, 0.16, 2000), 0.09) * 0.8, driver(r, 1.4, 0.2) * 0.25), "deck")


@sound("champions/rivet_break", "soft")
def break_time(r):
    # The pressure runs out of the driver, and the last rivet drops.
    return room(r, mix(gas(r, 0.8, glide(0.8, 2400, 600), 0.8, [(0, 1), (0.25, 0.6), (0.8, 0)]), at(strike(r, "steel", 1900, 0.16, 0.9, 0.14), 0.42) * 0.5, at(strike(r, "steel", 2100, 0.14, 0.9, 0.12), 0.55) * 0.3), "deck")


@sound("champions/rivet_fall", "land")
def fall(r):
    # His death: the driver slides out of his hand and lands at 1.0 s, he follows at 1.1 s, the air runs out.
    tool = mix(driver(r, 1.3, 1.0), thump(0.4, 115, 44, 0.11))
    body = mix(thump(0.4, 120, 46, 0.1), strike(r, "plate", 175, 0.5, 0.5, 0.5) * 0.6, cloth(r, 0.3, 1.0) * 0.6)
    return room(r, mix(at(cloth(r, 0.4, 1.0), 0.3) * 0.5, at(tool, 0.98), at(body, 1.12) * 0.9, at(driver(r, 1.5, 0.4), 1.22) * 0.3,
                       at(gas(r, 1.0, glide(1.0, 2600, 700), 0.8, [(0, 0.8), (0.3, 0.5), (1.0, 0)]), 1.02) * 0.4), "deck")
