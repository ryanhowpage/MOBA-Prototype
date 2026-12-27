"""Towers, lane gates, the Core, the fountain turret, ruins and the Jammer.
All of them are the same station hardware: cast iron and hull plate around a
column of plasma. A tower's three shots are one gun run harder each time, so
the ramp can be heard."""
from build import sound
from studio import *
from kits._creatures import *


def coil_gun(r, power=1.0, f=1.0):
    """The orb on a tower letting go: a hard plasma crack and the column
    kicking in its socket. `power` 1, 2, 3 is the ramp."""
    d = 0.24 + 0.07 * power
    bolt = tone(glide(d, (1250 - 170 * power) * f, (300 - 45 * power) * f, 0.5), shape="tri") * decay(d, 0.06 + 0.015 * power, 0.001)
    crack = bp(white(r, 0.09), 700, 8500) * decay(0.09, 0.012 + 0.003 * power, 0.0004) * 2.0
    body = mix(thump(0.25 + 0.1 * power, 175 - 18 * power, 62 - 7 * power, 0.05 + 0.02 * power) * (0.5 + 0.2 * power), strike(r, "iron", (330 - 50 * power) * f, 0.3, 0.7, 0.25) * (0.35 + 0.12 * power))
    return mix(bolt * 0.8, crack, body, plasma(r, d, 150 - 18 * power, 0.5, [(0, 1), (d, 0)]) * (0.3 + 0.12 * power))


@sound("tower_shot", "attack", 3)
def tower_shot(r):
    return room(r, coil_gun(r, 1.0, r.uniform(0.97, 1.03)), "deck")


@sound("tower_shot_ramp", -11.5, 2)
def tower_shot_ramp(r):  # the coil is already hot: it whines first
    return room(r, mix(coil_gun(r, 2.0, r.uniform(0.97, 1.03)), arc(r, 0.2, 0.7, [(0, 1), (0.2, 0)]) * 0.5), "deck")


@sound("tower_shot_max", -10.5, 2)
def tower_shot_max(r):  # everything it has: the whole column rings
    return room(r, mix(coil_gun(r, 3.0, r.uniform(0.97, 1.03)), arc(r, 0.35, 1.2, [(0, 1), (0.35, 0)]) * 0.6, strike(r, "iron", 118, 0.7, 0.8, 0.6) * 0.7, at(fire(r, 0.3, 0.7, [(0, 1), (0.3, 0)]), 0.02) * 0.4), "hangar")


@sound("tower_splash", "land", 2)
def tower_splash(r):  # the bolt bursts on the deck
    return room(r, mix(boom(r, 0.5, 130, 46, 0.11) * 0.8, bp(white(r, 0.12), 400, 4500) * decay(0.12, 0.03, 0.0005) * 2.4, plasma(r, 0.35, 95, 0.7, [(0, 1), (0.35, 0)]) * 0.6, rubble(r, 0.25, 650) * 0.5), "deck")


@sound("tower_warning", "cast")
def tower_warning(r):  # it is aiming at you: two hard relay clacks and a rising coil
    clack = lambda f: mix(strike(r, "steel", f, 0.12, 0.95, 0.12), strike(r, "plate", f * 0.5, 0.12, 0.9, 0.2) * 0.6)
    rise = lp(tone(line(0.4, (0, 440), (0.3, 880), (0.4, 880)), shape="saw"), 3200) * line(0.4, (0, 0), (0.05, 0.6), (0.33, 1), (0.4, 0)) * 0.5
    return room(r, mix(clack(880), at(clack(1174), 0.11), at(rise, 0.1)), "tight")


@sound("hit_structure", "hit", 3)
def hit_structure(r):  # hull plate over iron
    f = r.uniform(0.92, 1.08)
    return room(r, mix(strike(r, "iron", 240 * f, 0.22, 0.8, 0.22), strike(r, "plate", 480 * f, 0.13, 0.85, 0.2) * 0.6, thump(0.1, 165, 80, 0.025) * 0.6, at(strike(r, "stone", 900 * f, 0.05, 0.9, 0.8), 0.02) * 0.4), "tight")


@sound("structures/fountain_shot", "ult")
def fountain_shot(r):  # the home turret: a beam that does not argue
    beam = mix(plasma(r, 0.45, 88, 0.9, [(0, 1), (0.2, 0.7), (0.45, 0)]), tone(glide(0.45, 1700, 520, 0.4), shape="saw") * decay(0.45, 0.1) * 0.25)
    return room(r, mix(beam, coil_gun(r, 2.6) * 0.9), "deck")


def collapse(r, d, f, big=1.0):
    """A tall iron frame giving way: bolts, a scream of metal, the landing."""
    bolts = mix(*[at(strike(r, "steel", r.uniform(420, 760), 0.25, 0.95, 0.12), t) for t in (0.0, 0.09, 0.15, 0.27)])
    bend = groan(r, d * 0.45, glide(d * 0.45, f, f * 0.45), 0.9, None, (290, 650, 1500))
    land = mix(boom(r, 1.0 + 0.5 * big, 105, 31, 0.22 + 0.08 * big), strike(r, "iron", 92 / big ** 0.4, 1.2, 0.8, 0.8) * 0.8, strike(r, "plate", 230, 0.8, 0.9, 0.7) * 0.7,
               at(fall_apart(r, 0.9 * big, 20, 330), 0.06) * 0.8)
    return mix(bolts * 0.3, at(bend, 0.05) * 0.45, at(land, d * 0.4))


@sound("structure_destroyed", "ult_land")
def tower_destroyed(r):  # everyone hears it: the orb blows, the column falls
    orb = mix(arc(r, 0.35, 0.6) * 0.5, ignite(r, 0.5, 1.2) * 0.8, thump(0.4, 120, 45, 0.11))
    return room(r, mix(orb * 0.6, at(collapse(r, 1.3, 105, 1.0), 0.18)), "hangar")


@sound("structures/gate_destroyed", "ult_land")
def gate_destroyed(r):  # the light bar snaps, then one pylon after the other
    snap = mix(shards(r, 0.5, [(0, 60), (0.5, 6)], 2200, mat="glass") * 0.7, arc(r, 0.4, 1.4), thump(0.3, 140, 55, 0.08))
    pylon = lambda f: mix(strike(r, "iron", f, 1.1, 0.8, 0.8), boom(r, 0.9, 112, 36, 0.18), at(fall_apart(r, 0.5, 18, 360), 0.05) * 0.7)
    off = lp(tone(glide(0.8, 233, 58), shape="saw"), 900) * decay(0.8, 0.3, 0.01) * 0.5
    return room(r, mix(snap, off, at(pylon(110), 0.38), at(pylon(98), 0.72)), "hangar")


@sound("structures/core_destroyed", "ult_land")
def core_destroyed(r):  # the end of a match: the light runs away, holds its breath, and goes
    d = 0.95
    away = mix(plasma(r, d, line(d, (0, 60), (d, 240)), 0.9, [(0, 0.4), (0.9, 1), (d, 0)]), suck(r, d, 120, 3200, 2.2), motor(r, d, glide(d, 26, 110), 3.0, 0.7, [(0, 0.3), (0.9, 1), (d, 0)]) * 0.5)
    blast = mix(boom(r, 2.2, 120, 26, 0.5) * 1.3, fire(r, 1.8, 2.4, [(0, 1), (0.3, 0.7), (1.8, 0)], 1.2) * 0.7, strike(r, "iron", 65, 2.0, 0.9, 1.0) * 0.7, smack(r, 0.12, 300, 7000, 0.022))
    return room(r, mix(away * 0.32, at(blast * 1.3, 1.05), at(collapse(r, 1.8, 90, 1.6), 1.2) * 0.8, at(shards(r, 1.4, [(0, 46), (1.4, 4)], 1500, mat="glass"), 1.08) * 0.5), "cave")


@sound("structures/core_open", "ult")
def core_open(r):  # the shield dome fails in half a second and leaves the column bare
    fail = mix(shards(r, 0.7, [(0, 70), (0.7, 5)], 1800, mat="glass") * 0.6, arc(r, 0.5, 1.2, [(0, 1), (0.5, 0)]) * 0.8, tone(glide(0.9, 330, 62)) * decay(0.9, 0.35, 0.004) * 0.7)
    bare = plasma(r, 1.0, 64, 0.8, [(0, 0), (0.2, 0.7), (1.0, 0)])
    return room(r, mix(thump(0.4, 130, 45, 0.11), fail, at(bare, 0.4) * 0.7), "hangar")


@sound("world/rubble_crumble", "land")
def rubble_crumble(r):  # the mesh breaks into chunks and sinks (structure_debris.gd)
    d = 2.6
    fall = rubble(r, d, 330, [(0, 60), (0.6, 46), (d, 6)])
    plates = scatter(r, d, [(0, 9), (d, 2)], lambda q: strike(q, "plate", q.uniform(170, 460), 0.4, 0.8, 0.45), [(0, 1), (d, 0.3)], 0.6)
    dust = lp(pink(r, d), 900) * line(d, (0, 0), (0.15, 1), (1.0, 0.6), (d, 0)) * 1.4
    return room(r, mix(boom(r, 0.9, 100, 34, 0.2) * 0.8, fall, plates * 0.7, dust, groan(r, 0.9, glide(0.9, 95, 42), 0.9, None, (260, 590, 1300)) * 0.5), "deck")


@sound("world/rubble_settle", "soft")
def rubble_settle(r):  # the last chunks land and rock to rest
    d = 1.7
    bits = mix(rubble(r, d, 520, [(0, 30), (d, 3)]), scatter(r, d, [(0, 8), (d, 1.5)], lambda q: strike(q, "plate", q.uniform(320, 900), 0.25, 0.7, 0.3), [(0, 1), (d, 0.2)], 0.5) * 0.7)
    return room(r, mix(bits, gas(r, d, 1800, 0.6, [(0, 0.5), (d, 0)]) * 0.3), "deck")


@sound("ruin_recapture", "ult")
def ruin_recapture(r):  # a dead tower stands up again: chunks drawn in, bolted, lit
    pull = mix(suck(r, 0.7, 140, 1500, 1.8), rubble(r, 0.7, 480, [(0, 12), (0.7, 60)]) * 0.7)
    bolt = mix(*[at(mix(strike(r, "iron", 175 + 22 * i, 0.4, 0.85, 0.35), strike(r, "steel", 620, 0.12, 0.9, 0.1) * 0.5), 0.66 + 0.12 * i) for i in range(3)])
    lit = mix(ignite(r, 0.4, 0.9), plasma(r, 0.8, line(0.8, (0, 70), (0.8, 105)), 0.5, [(0, 0), (0.1, 1), (0.8, 0)]) * 0.7)
    return room(r, mix(pull * 0.8, bolt, at(lit, 1.02), at(strike(r, "bell", 392.0, 1.2, 0.4, 0.6, 0.002), 1.04) * 0.5), "hangar")


@sound("bodies/npc_core_loop", "loop", loop=True)
def core_loop(r):  # a column of plasma in a cage, beating slowly
    d = 8.6
    beat = 0.7 + 0.3 * np.sin(2 * math.pi * 0.5 * tt(d))
    return mix(plasma(r, d, 62, 0.5, [(0, 1), (d, 1)], 3.0) * beat, lp(pink(r, d), 500) * 0.4 * beat, motor(r, d, 14, 3.0, 0.2, [(0, 1), (d, 1)]) * 0.25)


@sound("bodies/npc_lane_gate_loop", "loop", loop=True)
def gate_loop(r):  # the light bar buzzing between its pylons
    d = 5.6
    bar = lp(tone(117 * slow(r, d, 2, 0.995, 1.005), shape="saw"), 1300) * 0.3 * slow(r, d, 5, 0.75, 1.0)
    return mix(bar, plasma(r, d, 117, 0.3, [(0, 1), (d, 1)], 4.0) * 0.6, scatter(r, d, 2.0, lambda q: arc(q, 0.05, 0.3), None, 0.5)[:n_of(d)] * 0.25)


# --------------------------------------------------------------------- Jammer

def static(r, d, rate=20.0, lo=900, hi=6000):
    """A radio that finds nothing: noise cut into uneven words."""
    on = np.clip((slow(r, d, rate, 0.0, 1.0) - 0.45) * 9, 0, 1)
    return bp(white(r, d), lo, hi) * lp(on, 900, 1)


@sound("jammer/jammer_online", "ult")
def jammer_online(r):  # the mast unfolds, locks, and floods every channel
    mast = mix(servo(r, 0.6, 120, 340, 1.0), at(strike(r, "iron", 180, 0.5, 0.85, 0.4), 0.55), at(strike(r, "steel", 460, 0.3, 0.9, 0.15), 0.62) * 0.7)
    flood = mix(static(r, 0.9) * line(0.9, (0, 0), (0.08, 1), (0.9, 0)) * 1.3, plasma(r, 0.9, line(0.9, (0, 150), (0.9, 84)), 0.7, [(0, 1), (0.9, 0)]) * 0.7, thump(0.4, 125, 46, 0.11))
    return room(r, mix(mast, at(flood, 0.68)), "hangar")


@sound("jammer/jammer_hum", "loop", loop=True)
def jammer_hum(r):  # a dish turning in its own static
    d = 6.6
    turn = 0.65 + 0.35 * np.sin(2 * math.pi * 0.5 * tt(d))
    return mix(static(r, d, 9.0, 700, 3600) * 0.5 * turn, plasma(r, d, 82, 0.5, [(0, 1), (d, 1)], 5.0) * 0.6, motor(r, d, 11, 3.0, 0.4, [(0, 1), (d, 1)]) * 0.35)


@sound("jammer/jammer_capture", "hit")
def jammer_capture(r):  # once a second while a team holds it: one ratchet tooth
    return room(r, mix(strike(r, "steel", 700, 0.14, 0.85, 0.12), strike(r, "iron", 350, 0.18, 0.7, 0.2) * 0.6, at(static(r, 0.09), 0.03) * 0.5), "tight")


@sound("jammer/jammer_contested", "cast")
def jammer_contested(r):  # the ratchet jams: gears bind, the radio shouts
    bind = mix(groan(r, 0.5, line(0.5, (0, 120), (0.1, 165), (0.5, 95)), 1.0, None, (420, 980, 2100)), chain(r, 0.4, 26, 1500, 1.2) * 0.4)
    return room(r, mix(strike(r, "iron", 290, 0.25, 0.95, 0.2), bind * 0.9, at(static(r, 0.45, 26), 0.08) * 0.8), "deck")


@sound("jammer/jammer_captured", "ult")
def jammer_captured(r):  # the mast snaps, and for the first time the channel is clean
    snap = mix(strike(r, "iron", 130, 0.9, 0.9, 0.6), boom(r, 0.8, 110, 38, 0.18), arc(r, 0.4, 1.3) * 0.8, static(r, 0.5, 30) * decay(0.5, 0.16) * 1.2)
    clean = mix(*[at(strike(r, "bell", f, 1.5, 0.4, 0.6, 0.002), 0.75 + 0.15 * i) * 0.6 for i, f in enumerate((440.0, 587.3, 880.0))])
    return room(r, mix(snap, at(motor(r, 0.6, glide(0.6, 40, 7), 3.0, 0.6), 0.1) * 0.5, clean), "hangar")
