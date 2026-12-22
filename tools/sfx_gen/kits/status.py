"""What happens to a body, whoever did it: stuns, roots, knock-ups, broken
shields, critical hits, cleanses, and coming home. A Voyager's own sound plays
instead where it has one."""
from build import sound
from studio import *


@sound("stun_hit", -12.5, 2)
def stun_hit(r):  # a bell-hard blow to the helmet, and the visor's display tearing
    f = r.uniform(0.95, 1.05)
    ring = strike(r, "bell", 415 * f, 0.6, 0.7, 0.16)
    return room(r, mix(thump(0.2, 190, 75, 0.05), strike(r, "plate", 340 * f, 0.25, 0.8, 0.35) * 0.8, ring * 0.6 * (0.75 + 0.25 * tone(9, 0.6)),
                       at(arc(r, 0.3, 0.6, [(0, 0.8), (0.3, 0)]), 0.03) * 0.5), "deck")


@sound("root_hit", -12.5, 2)
def root_hit(r):  # straps cinch around the boots: a clank and a ratchet
    teeth = [at(strike(r, "steel", 900 + 60 * k, 0.05, 0.9, 0.04) * (0.9 - 0.07 * k), 0.06 + 0.026 * k) for k in range(7)]
    return room(r, mix(thump(0.25, 130, 52, 0.07), strike(r, "iron", 210, 0.3, 0.8, 0.14) * 0.9, *teeth, at(strike(r, "plate", 260, 0.2, 0.7, 0.3), 0.26) * 0.6, cloth(r, 0.22, 1.0) * 0.5), "deck")


@sound("knockup_hit", -12.0, 2)
def knockup_hit(r):  # the deck kicks, and a body leaves it
    return room(r, mix(thump(0.4, 125, 40, 0.13, 2.0), strike(r, "plate", 150, 0.4, 0.8, 0.5) * 0.6, at(whoosh(r, 0.5, 240, 1300, 0.4, 1.0, 0.7), 0.03) * 0.6, at(cloth(r, 0.3, 0.6), 0.1) * 0.6, rubble(r, 0.3, 500) * 0.4), "deck")


@sound("hook_hit", -12.5, 2)
def hook_hit(r):  # a hook bites into plate and the line snaps tight
    return room(r, mix(strike(r, "iron", 290 * r.uniform(0.95, 1.05), 0.35, 0.95, 0.16), smack(r, 0.05, 500, 6000, 0.009) * 0.8, thump(0.18, 160, 70, 0.045) * 0.8,
                       at(chain(r, 0.24, 38, 2100, 0.9, [(0, 1), (0.24, 0.1)]), 0.05) * 0.9), "tight")


@sound("shield_break", -12.5, 2)
def shield_break(r):  # a pane as tall as a person gives way
    f = r.uniform(0.92, 1.08)
    return room(r, mix(smack(r, 0.05, 900, 9000, 0.008) * 0.8, strike(r, "glass", 640 * f, 0.4, 0.95, 0.25), strike(r, "glass", 1010 * f, 0.3, 0.9, 0.2) * 0.7,
                       at(shards(r, 0.4, [(0, 90), (0.4, 8)], 1800, None, 0.6, "glass"), 0.02) * 1.1, thump(0.14, 150, 80, 0.035) * 0.5), "deck")


@sound("silence_hit", -13.0, 2)
def silence_hit(r):  # the suit's radio squeals, and is cut off
    f = r.uniform(0.96, 1.04)
    squeal = tone(glide(0.16, 1500 * f, 620 * f), 0.16) * line(0.16, (0, 0), (0.015, 1), (0.13, 0.8), (0.16, 0))
    return room(r, mix(arc(r, 0.17, 1.0, [(0, 1), (0.14, 0.8), (0.17, 0)]) * 0.6, squeal * 0.3, at(mix(strike(r, "plate", 300 * f, 0.2, 0.75, 0.25), thump(0.16, 150, 62, 0.05)), 0.16)), "tight")


@sound("taunt_hit", -12.5, 2)
def taunt_hit(r):  # two flat warning knocks on a hull: look here
    f = r.uniform(0.97, 1.03)
    knock = lambda k: mix(strike(r, "iron", 330 * k * f, 0.3, 0.85, 0.2), strike(r, "bell", 262 * k * f, 0.35, 0.5, 0.14) * 0.6, thump(0.12, 180, 85, 0.035) * 0.7)
    return room(r, mix(knock(1.0) * 0.8, at(knock(1.33), 0.11)), "deck")


@sound("blind_hit", -13.0, 2)
def blind_hit(r):  # the visor floods white, then its display winds down
    f = r.uniform(0.96, 1.04)
    down = motor(r, 0.45, glide(0.45, 95 * f, 22 * f, 0.8), 3, 0.3, [(0, 0), (0.05, 1), (0.45, 0)])
    return room(r, mix(smack(r, 0.05, 1200, 9000, 0.012) * 0.7, strike(r, "glass", 1180 * f, 0.3, 0.6, 0.2) * 0.5, at(down, 0.04) * 0.6), "tight")


@sound("grounded_hit", -12.5, 2)
def grounded_hit(r):  # boot magnets seize the deck
    f = r.uniform(0.96, 1.04)
    pull = plasma(r, 0.3, glide(0.3, 120 * f, 60 * f), 0.3, [(0, 0), (0.05, 1), (0.3, 0)])
    return room(r, mix(pull * 0.5, at(mix(thump(0.25, 115, 45, 0.08), strike(r, "plate", 185 * f, 0.3, 0.85, 0.4) * 0.8), 0.05), at(strike(r, "plate", 230 * f, 0.2, 0.8, 0.3), 0.12) * 0.6), "deck")


@sound("cleanse", -13.5)
def cleanse(r):  # a purge valve blows everything off, clean air after
    return room(r, mix(gas(r, 0.4, glide(0.4, 1500, 4200), 0.7, [(0, 1), (0.1, 0.7), (0.4, 0)]) * 0.6, whoosh(r, 0.4, 350, 1700, 0.3, 1.1, 0.4) * 0.6,
                       at(strike(r, "glass", 1175, 0.4, 0.3, 0.25), 0.05) * 0.45, at(strike(r, "glass", 1568, 0.4, 0.3, 0.25), 0.11) * 0.4), "deck")


@sound("cooldown_reset", -13.5)
def cooldown_reset(r):  # a breech snaps shut, ready
    return room(r, mix(strike(r, "steel", 980, 0.12, 0.8, 0.08) * 0.7, at(mix(strike(r, "plate", 520, 0.18, 0.8, 0.25), thump(0.08, 200, 110, 0.02) * 0.6), 0.07), at(strike(r, "glass", 1760, 0.35, 0.35, 0.2), 0.08) * 0.35), "tight")


@sound("crit_attack", -12.5, 3)
def crit_attack(r):  # the blow goes through: a deep crunch of plate
    f = r.uniform(0.93, 1.07)
    return room(r, mix(thump(0.28, 180 * f, 50, 0.08, 2.2), smack(r, 0.06, 450, 7000, 0.012), strike(r, "iron", 235 * f, 0.4, 0.95, 0.22) * 0.8,
                       at(scatter(r, 0.14, 70, lambda q: strike(q, "plate", q.uniform(500, 1500), 0.1, 0.9, 0.2)), 0.01) * 0.6), "deck")


@sound("crit_spell", -12.5, 3)
def crit_spell(r):  # energy overloads on the target
    f = r.uniform(0.93, 1.07)
    return room(r, mix(suck(r, 0.05, 500, 3200, 1.0) * 0.5, at(mix(thump(0.22, 210 * f, 70, 0.06), arc(r, 0.32, 1.1, [(0, 1), (0.08, 0.7), (0.32, 0)]) * 0.8,
                       strike(r, "glass", 520 * f, 0.4, 0.8, 0.22) * 0.6, smack(r, 0.05, 900, 9000, 0.01) * 0.7), 0.04)), "deck")


@sound("passive_proc", -15.0, 2)
def passive_proc(r):  # a small latch and a small glass note: something is ready
    f = r.uniform(0.98, 1.02)
    return room(r, mix(strike(r, "steel", 1250 * f, 0.07, 0.6, 0.05) * 0.5, at(strike(r, "glass", 880 * f, 0.35, 0.35, 0.25), 0.02) * 0.8, at(strike(r, "glass", 1320 * f, 0.3, 0.3, 0.2), 0.07) * 0.5), "tight")


@sound("area_land", -11.0, 3)
def area_land(r):  # something heavy strikes the deck
    return room(r, mix(smack(r, 0.06, 300, 5000, 0.013) * 0.8, thump(0.6, 120, 38, 0.18, 2.0), strike(r, "plate", 130 * r.uniform(0.92, 1.08), 0.6, 0.8, 0.5) * 0.6, at(rubble(r, 0.45, 430), 0.02) * 0.6), "deck")


# ------------------------------------------------------------------ coming home

@sound("recall_done", -12.0)
def recall_done(r):  # set down on the home pad: clamps, then steam
    return room(r, mix(thump(0.35, 125, 48, 0.1), strike(r, "plate", 215, 0.4, 0.7, 0.4) * 0.7, at(gas(r, 0.5, 1900, 0.7, [(0, 0.9), (0.5, 0)]), 0.06) * 0.35,
                       at(strike(r, "bell", 523, 0.8, 0.3, 0.25), 0.05) * 0.4), "hangar")


@sound("teleport_lock", -12.0)
def teleport_lock(r):  # the landing locks on: two clamps and a rising coil
    lock = lambda f: mix(strike(r, "plate", f, 0.2, 0.8, 0.3), strike(r, "steel", f * 4.2, 0.08, 0.8, 0.06) * 0.5, thump(0.1, 160, 85, 0.025) * 0.6)
    return room(r, mix(lock(300), at(lock(400), 0.16), at(plasma(r, 0.6, glide(0.6, 90, 190), 0.25, [(0, 0), (0.45, 1), (0.6, 0)]), 0.18) * 0.5), "deck")


@sound("respawn", -12.0)
def respawn(r):  # a pod door opens and the suit powers up
    up = motor(r, 0.9, glide(0.9, 10, 58, 0.8), 3, 0.3, [(0, 0), (0.3, 0.8), (0.75, 1), (0.9, 0)])
    return room(r, mix(strike(r, "iron", 140, 0.5, 0.7, 0.2) * 0.8, thump(0.3, 115, 50, 0.08), gas(r, 0.7, 1700, 0.7, [(0, 1), (0.2, 0.6), (0.7, 0)]) * 0.35, at(up, 0.1) * 0.45,
                       at(mix(strike(r, "bell", 392, 0.9, 0.3, 0.3), strike(r, "bell", 587, 0.9, 0.3, 0.25)), 0.55) * 0.4), "hangar")
