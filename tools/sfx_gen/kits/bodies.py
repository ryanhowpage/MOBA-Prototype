"""Footsteps and body sounds, shared by what a Voyager is made of.

core/body_sounds.gd says which Voyager uses which and plays one step each
time a foot lands. The deck under everyone is metal, so every step has a
little deck in it."""
from build import sound
from studio import *


def deck(r, f=170, amt=0.3):
    return strike(r, "plate", f, 0.22, 0.35, 0.3) * amt


@sound("bodies/step_boot", "step", 4)
def boot(r):  # a suit's rubber-soled boot: heel, then toe
    heel = mix(thump(0.12, 150, 80, 0.025, 1.2), bp(pink(r, 0.05), 200, 1800) * decay(0.05, 0.012) * 2)
    toe = bp(pink(r, 0.06), 400, 2600) * decay(0.06, 0.012) * 1.1
    return room(r, mix(heel, at(toe, 0.045), deck(r, 210, 0.2), cloth(r, 0.14, 0.4) * 0.35), "tight")


@sound("bodies/step_heavy", "step", 4)
def heavy(r):  # plated boots with a body's weight in armor behind them
    return room(r, mix(thump(0.2, 130, 55, 0.05), strike(r, "plate", 240 * r.uniform(0.9, 1.1), 0.25, 0.6, 0.35) * 0.55, smack(r, 0.03, 500, 4000, 0.006) * 0.4,
                       deck(r, 120, 0.4), at(strike(r, "plate", 620, 0.12, 0.5, 0.2), 0.05) * 0.25), "tight")


@sound("bodies/step_robot", "step", 4)
def robot(r):  # a machine's foot: servo, then steel on steel
    servo = tone(glide(0.11, 330, 520) * r.uniform(0.92, 1.08), shape="saw")
    servo = lp(servo, 1800) * bell(0.11, 0.6, 1.0) * 0.16
    return room(r, mix(servo, at(mix(strike(r, "plate", 330 * r.uniform(0.9, 1.1), 0.22, 0.75, 0.4) * 0.7, thump(0.14, 150, 70, 0.035), deck(r, 160, 0.35)), 0.06)), "tight")


@sound("bodies/step_cloth", "step", 4)
def soft(r):  # a robe over soft shoes
    return room(r, mix(cloth(r, 0.24, 0.5) * 0.9, at(mix(thump(0.09, 130, 85, 0.02, 1.0) * 0.6, bp(pink(r, 0.05), 250, 1500) * decay(0.05, 0.014) * 1.0), 0.04)), "tight")


@sound("bodies/step_ice", "step", 4)
def ice(r):  # boots that freeze the deck and break loose again
    crunch = scatter(r, 0.11, 170, lambda q: strike(q, "ice", q.uniform(900, 3400), 0.05, 0.9, 0.3), [(0, 1), (0.11, 0.3)], 0.5) * 0.5
    return room(r, mix(thump(0.18, 135, 58, 0.045), crunch, strike(r, "stone", 260, 0.12, 0.6, 1.2) * 0.5, deck(r, 140, 0.25)), "tight")


@sound("bodies/move_chain", "step", 4)
def links(r):  # a chain slung on the body, one swing
    return room(r, chain(r, 0.22, 26, 2300, 0.9, [(0, 0.5), (0.08, 1), (0.22, 0.2)]), "tight")


@sound("bodies/move_coat", "step", 4)
def coat(r):  # a long coat or cape
    return cloth(r, 0.28, 0.8)


@sound("bodies/move_hose", "step", 4)
def hose(r):  # rubber hoses and buckles on a pressure suit
    return room(r, mix(cloth(r, 0.18, 0.9) * 0.8, at(strike(r, "steel", 1500 * r.uniform(0.8, 1.2), 0.1, 0.5, 0.08), r.uniform(0, 0.08)) * 0.3, gas(r, 0.12, 3000, 0.8, [(0, 0.6), (0.12, 0)]) * 0.12), "tight")


@sound("bodies/step_light", "step", 4)
def light(r):  # a small, quick foot in a thin sole
    toe = mix(bp(pink(r, 0.05), 500, 3200) * decay(0.05, 0.009) * 1.6, thump(0.08, 190, 110, 0.016, 1.0) * 0.7)
    return room(r, mix(toe, deck(r, 330, 0.16), cloth(r, 0.1, 0.2) * 0.2), "tight")


@sound("bodies/step_mech", "step", 4)
def mech(r):  # tons of machine: a piston lets go, then the whole foot lands
    hiss = gas(r, 0.13, 2100, 0.8, [(0, 0.2), (0.05, 1), (0.13, 0)]) * 0.3
    foot = mix(thump(0.3, 105, 40, 0.075, 1.8) * 1.2, strike(r, "iron", 118 * r.uniform(0.92, 1.08), 0.35, 0.6, 0.3) * 0.7,
               strike(r, "plate", 205 * r.uniform(0.92, 1.08), 0.3, 0.6, 0.35) * 0.5, smack(r, 0.05, 300, 2600, 0.012) * 0.5)
    settle = strike(r, "plate", 480 * r.uniform(0.9, 1.1), 0.12, 0.5, 0.2) * 0.22
    return room(r, mix(hiss, at(foot, 0.04), at(settle, 0.15)), "deck")


@sound("bodies/step_stone", "step", 4)
def stone(r):  # a foot of rock, and the grit it leaves
    return room(r, mix(thump(0.24, 120, 46, 0.06, 1.6), strike(r, "stone", 165 * r.uniform(0.9, 1.1), 0.24, 0.8, 1.2) * 0.8,
                       at(rubble(r, 0.22, 700), 0.03) * 0.35, deck(r, 130, 0.25)), "tight")


@sound("bodies/step_claw", "step", 4)
def claw(r):  # six legs: three hard points, one after the other
    tip = lambda: mix(strike(r, "stone", r.uniform(420, 700), 0.1, 0.9, 0.7), thump(0.09, 170, 80, 0.02, 1.0) * 0.8, smack(r, 0.02, 900, 6000, 0.004) * 0.4)
    return room(r, mix(tip(), at(tip(), r.uniform(0.045, 0.06)) * 0.8, at(tip(), r.uniform(0.1, 0.125)) * 0.65, deck(r, 190, 0.2)), "tight")


@sound("bodies/move_gear", "step", 4)
def gear(r):  # pouches, buckles and tools on a harness
    tick = lambda: strike(r, "steel", r.uniform(1300, 2600), 0.08, 0.5, 0.06) * r.uniform(0.3, 0.7)
    return room(r, mix(cloth(r, 0.16, 0.6) * 0.8, at(tick(), r.uniform(0.0, 0.04)) * 0.4, at(tick(), r.uniform(0.06, 0.13)) * 0.35), "tight")


@sound("bodies/move_brass", "step", 4)
def brass(r):  # small clockwork: a ratchet tick and a hoop that sings a little
    tick = lambda f: strike(r, "steel", f * r.uniform(0.96, 1.04), 0.06, 0.8, 0.05)
    return room(r, mix(tick(2200) * 0.7, at(tick(1650), 0.07) * 0.6, strike(r, "bell", 880 * r.uniform(0.98, 1.02), 0.3, 0.3, 0.12, 0.002) * 0.22), "tight")


@sound("bodies/move_scrap", "step", 4)
def scrap(r):  # loose metal held on by a magnetic field
    bit = lambda q: strike(q, "plate", q.uniform(500, 1900), 0.12, 0.7, 0.2)
    return room(r, scatter(r, 0.2, 34, bit, [(0, 1), (0.2, 0.3)]), "tight")
