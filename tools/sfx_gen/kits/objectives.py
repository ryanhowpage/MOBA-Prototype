"""The big neutrals: the Relay Leviathan, the Salvage Hauler and the Salvage
drones. A move has two files: <model>_<move>_wind starts with its warning on
the ground and is as long as the warning (numbers in data/team_rules.tres and
entities/salvage_hauler.gd), and <model>_<move> plays as it lands.

The Leviathan's own sound is its call: a deep double voice, heard on the
wind-up of every move. The Hauler's is its propellers."""
from build import sound
from studio import *
from kits._creatures import *

VOICE = ((150, 120, 1.0), (380, 300, 0.8), (900, 640, 0.45))


def call(r, d, *pitch, amp=None, rough=0.7):
    """The Leviathan: one voice under another, a fifth apart and drifting."""
    f = line(d, *pitch)
    low = throat(r, d, f, VOICE, rough, 0.5, amp, 2.2)
    high = throat(r, d, f * 1.51 * slow(r, d, 3, 0.985, 1.015), ((520, 700, 1.0), (1250, 1500, 0.5)), rough * 0.5, 0.25, amp, 3.0)
    return mix(low, high * 0.45)


def wingbeat(r, d=0.4, size=1.0, peak=0.4):
    """A wing as big as a hull plate pushing air."""
    return mix(whoosh(r, d, 90 / size, 620 / size, peak, 0.9, 1.0) * 1.1, lp(pink(r, d), 170) * bell(d, peak) * 1.6)


# ------------------------------------------------------------ Relay Leviathan

@sound("monsters/relay_beast_attack", "attack", 3)
def tail_lash(r):  # the tail cracks like a whip the size of a crane
    f = r.uniform(0.94, 1.06)
    crack = mix(bp(white(r, 0.05), 900, 9000) * decay(0.05, 0.007, 0.0003) * 3.0, thump(0.35, 150 * f, 44, 0.1), strike(r, "stone", 300 * f, 0.2, 0.9, 1.4) * 0.6)
    return room(r, mix(whoosh(r, 0.16, 200, 1300, 0.85) * 0.8, at(crack, 0.045), at(whoosh(r, 0.25, 900, 260, 0.1) * 0.5, 0.06)), "hangar")


@sound("monsters/relay_beast_hit", "soft", 2)
def beast_hit(r):  # hide over plate: deep and short
    f = r.uniform(0.9, 1.1)
    return room(r, mix(thump(0.16, 190 * f, 85, 0.035, 1.3) * 0.7, strike(r, "stone", 330 * f, 0.16, 0.8, 1.6), bp(pink(r, 0.09), 350, 2200) * decay(0.09, 0.022) * 2.4), "tight")


@sound("monsters/relay_beast_death", "ult_land")
def beast_death(r):  # one last call that falls, the wings fold, the body lands
    last = call(r, 1.25, (0, 120), (0.2, 150), (1.25, 42), amp=[(0, 0), (0.06, 1), (0.8, 0.7), (1.25, 0)], rough=1.0)
    land = mix(boom(r, 1.3, 95, 28, 0.32) * 1.1, strike(r, "iron", 74, 1.2, 0.6, 0.6) * 0.5, rubble(r, 0.9, 360) * 0.6)
    return room(r, mix(last, at(wingbeat(r, 0.5, 1.3), 0.5) * 0.7, at(land, 1.0)), "cave")


@sound("monsters/relay_beast_slam_wind", "ult")
def slam_wind(r):  # 1.4 s: it climbs, wings up, and the void is drawn in
    d = 1.4
    climb = mix(wingbeat(r, 0.42) * 0.9, at(wingbeat(r, 0.42), 0.42), at(wingbeat(r, 0.42, 0.9), 0.82))
    return room(r, mix(climb * 0.8, call(r, 1.2, (0, 62), (0.9, 118), (1.2, 128), amp=[(0, 0), (0.05, 0.8), (1.0, 1), (1.2, 0)]) * 0.9,
                       suck(r, d, 90, 900, 2.5) * 0.9)[:n_of(d + 0.02)], "hangar", 0.12)


@sound("monsters/relay_beast_slam", "ult_land")
def slam(r):  # the whole body comes down and the void goes off under it
    return room(r, mix(boom(r, 1.4, 115, 28, 0.34) * 1.2, strike(r, "iron", 96, 1.0, 0.8, 0.5) * 0.6, smack(r, 0.08, 400, 6000, 0.014),
                       gravity(r, 0.9, 44, [(0, 1), (0.9, 0)]) * 0.6, at(rubble(r, 0.9, 420), 0.03) * 0.7), "cave")


@sound("monsters/relay_beast_gust_wind", "ult")
def gust_wind(r):  # 1.0 s: a breath in as the wings sweep back
    d = 1.0
    breath = sweep_filter(pink(r, d), glide(d, 260, 1500), 0.9) * line(d, (0, 0.1), (0.04, 0.4), (0.9, 1), (d, 0)) * 1.8
    return room(r, mix(breath, call(r, 0.9, (0, 95), (0.5, 80), (0.9, 135), amp=[(0, 0), (0.04, 0.7), (0.85, 1), (0.9, 0)]) * 0.7,
                       groan(r, d, glide(d, 40, 85), 0.6, None, (210, 480, 990)) * 0.4), "hangar", 0.12)


@sound("monsters/relay_beast_gust", "ult_land")
def gust(r):  # one beat of both wings: a wall of wind that rolls away
    d = 1.3
    wall = sweep_filter(pink(r, d), line(d, (0, 500), (0.08, 1900), (d, 260)), 0.7, "lp") * line(d, (0, 0), (0.03, 1), (0.3, 0.7), (d, 0)) * 3.0
    return room(r, mix(wall, thump(0.6, 120, 36, 0.17) * 1.1, bp(white(r, d), 900, 3800) * line(d, (0, 0), (0.05, 0.6), (0.5, 0.25), (d, 0)) * slow(r, d, 13, 0.3, 1.0)), "hangar")


@sound("monsters/relay_beast_dive_sink_wind", "ult")
def dive_sink(r):  # 0.3 s to vanish: the floor swallows it like deep water
    gulp = mix(tone(glide(0.55, 260, 38)) * decay(0.55, 0.2, 0.004) * 0.9, sweep_filter(pink(r, 0.7), glide(0.7, 2600, 120), 0.8, "lp") * decay(0.7, 0.2, 0.01) * 2.6)
    return room(r, mix(gulp, call(r, 0.35, (0, 130), (0.35, 60), amp=[(0, 0), (0.03, 1), (0.35, 0)]) * 0.6, at(bubbles(r, 0.6, 24, 150, 600), 0.15) * 0.5), "cave")


@sound("monsters/relay_beast_dive_wind", "ult")
def dive_wind(r):  # 1.2 s: something huge comes up under you
    d = 1.2
    rise = lp(pink(r, d), 260, 3) * (tt(d) / d) ** 1.6 * 3.6
    pulse = mix(*[at(thump(0.3, 92, 46, 0.08) * (0.45 + 0.11 * i), t) for i, t in enumerate((0.0, 0.34, 0.62, 0.84, 1.0))])
    return room(r, mix(rise, pulse, rubble(r, d, 520, [(0, 10), (d, 80)]) * line(d + 0.6, (0, 0.4), (d, 1), (d + 0.05, 0), (d + 0.6, 0)) * 0.6,
                       call(r, d, (0, 48), (d, 104), amp=[(0, 0.2), (1.1, 1), (d, 0)]) * 0.6), "cave", 0.12)


@sound("monsters/relay_beast_dive", "ult_land")
def dive(r):  # it bursts through the deck, screaming
    burst = mix(boom(r, 1.3, 135, 30, 0.3) * 1.1, strike(r, "plate", 130, 0.9, 0.9, 0.9) * 0.8, smack(r, 0.1, 400, 7000, 0.018))
    return room(r, mix(burst, at(call(r, 0.9, (0, 130), (0.15, 185), (0.9, 90), amp=[(0, 0), (0.04, 1), (0.9, 0)], rough=0.9), 0.02) * 0.8,
                       at(rubble(r, 1.0, 460), 0.02) * 0.8, at(wingbeat(r, 0.5), 0.12) * 0.6), "cave")


@sound("monsters/relay_beast_enrage", "ult_land")
def enrage(r):  # the last 20 seconds: its core burns through and it screams
    scream = call(r, 1.4, (0, 100), (0.25, 190), (0.9, 172), (1.4, 88), amp=[(0, 0), (0.05, 1), (1.0, 0.9), (1.4, 0)], rough=1.0)
    return room(r, mix(scream, ignite(r, 0.6, 1.8) * 0.8, fire(r, 1.2, 1.6, [(0, 0), (0.15, 1), (1.2, 0)], 1.0) * 0.5, at(thump(0.4, 110, 42, 0.12), 0.02)), "cave")


# -------------------------------------------------------------- Salvage Hauler

def clamp(r, f=1.0, d=0.7):
    """A cargo clamp of cast iron."""
    return mix(strike(r, "iron", 112 * f, d, 0.8, 0.6), strike(r, "plate", 265 * f, d * 0.7, 0.85, 0.5) * 0.7, smack(r, 0.06, 500, 6000, 0.012))


@sound("bodies/npc_salvage_hauler_loop", "loop", loop=True)
def hauler_props(r):  # four ducts, each turning at its own speed
    d = 6.6
    return mix(rotor(r, d, 4, 15.5, 0.05, 4, 0.75), lp(motor(r, d, 31, 3.0, 0.3, [(0, 1), (d, 1)]), 700) * 0.35, lp(pink(r, d), 420) * 0.7)


@sound("bodies/npc_salvage_drone_loop", "loop", loop=True)
def drone_props(r):  # the small ones: one fast rotor
    d = 4.6
    return mix(rotor(r, d, 3, 34, 0.02, 2, 0.6), tone(204 * slow(r, d, 3, 0.99, 1.01), shape="saw") * 0.05)


@sound("monsters/salvage_hauler_hit", "soft", 2)
def hauler_hit(r):
    f = r.uniform(0.9, 1.1)
    return room(r, mix(strike(r, "iron", 175 * f, 0.3, 0.75, 0.35), strike(r, "plate", 420 * f, 0.18, 0.8, 0.25) * 0.5, thump(0.12, 150, 70, 0.03)), "tight")


@sound("monsters/salvage_hauler_slam_wind", "cast")
def hauler_wind(r):  # 0.75 s: the props bite, the clamp arms swing open and lock
    d = 0.75
    climb = rotor(r, d, 4, glide(d, 15, 27), 0.03, 4, 0.75, [(0, 0.5), (0.6, 1), (d, 0)])
    return room(r, mix(climb * 0.9, servo(r, 0.42, 130, 300, 0.8), at(strike(r, "steel", 330, 0.25, 0.9, 0.2), 0.4) * 0.7, at(strike(r, "steel", 350, 0.25, 0.9, 0.2), 0.45) * 0.6,
                       gas(r, 0.4, 2500, 0.8, [(0, 0.8), (0.4, 0)]) * 0.4), "deck", 0.12)


@sound("monsters/salvage_hauler_slam", "ult_land", 2)
def hauler_slam(r):  # both clamps bite the deck
    return room(r, mix(boom(r, 0.9, 112, 34, 0.2) * 1.1, clamp(r, 1.0), at(clamp(r, 1.17), 0.028) * 0.8, at(rubble(r, 0.5, 520), 0.03) * 0.6, at(chain(r, 0.4, [(0, 40), (0.4, 6)], 1700, 1.3), 0.05) * 0.4), "hangar")


@sound("monsters/salvage_hauler_death", "ult_land")
def hauler_death(r):  # the props choke one by one, it lists, drops, and the cargo goes
    d = 1.0
    choke = rotor(r, d, 4, glide(d, 17, 3.5, 0.8), 0.12, 4, 0.9, [(0, 1), (0.8, 0.8), (d, 0)])
    land = mix(boom(r, 1.2, 100, 30, 0.28) * 1.1, clamp(r, 0.8, 1.1), at(fall_apart(r, 0.9, 20, 300), 0.05) * 0.8)
    return room(r, mix(choke, arc(r, 0.3, 0.8) * 0.5, at(groan(r, 0.6, glide(0.6, 90, 40), 0.9, None, (290, 640, 1400)), 0.25) * 0.5, at(land, 0.82)), "hangar")


@sound("monsters/salvage_drone_attack", "attack", 3)
def drone_attack(r):  # a rivet gun on a flying frame
    f = r.uniform(0.94, 1.06)
    return room(r, mix(gas(r, 0.12, 2800, 0.8, [(0, 1), (0.12, 0)]) * 0.6, strike(r, "steel", 620 * f, 0.2, 0.9, 0.1), thump(0.14, 210, 85, 0.035) * 0.9, smack(r, 0.03, 700, 7000, 0.006) * 0.8,
                       at(tone(glide(0.12, 900, 380)) * decay(0.12, 0.04), 0.01) * 0.25), "tight")


@sound("monsters/salvage_drone_hit", "soft", 2)
def drone_hit(r):
    return room(r, scrap_hit(r, 380 * r.uniform(0.9, 1.1), 0.2, 0.3), "tight")


@sound("drone_death", "ult", 2)
def drone_death(r):  # the rotor lets go and the crate it carried breaks open
    spin = rotor(r, 0.5, 3, glide(0.5, 36, 9), 0.05, 2, 0.8, [(0, 1), (0.5, 0.2)])
    crate = mix(thump(0.35, 135, 46, 0.1), scrap_hit(r, 240, 0.5, 0.5), strike(r, "wood", 210, 0.2, 0.8, 1.4) * 0.6)
    return room(r, mix(spin * 0.9, arc(r, 0.2, 0.5) * 0.5, at(crate, 0.4), at(fall_apart(r, 0.6, 18, 520), 0.43) * 0.7), "deck")


@sound("drones_spawn", "cast")
def drones_spawn(r):  # everyone hears it: rotors arriving over the pit, and a cargo horn
    d = 1.5
    fly = rotor(r, d, 3, line(d, (0, 27), (0.8, 38), (d, 33)), 0.05, 4, 0.7, [(0, 0), (0.7, 1), (d, 0)])
    horn = lp(tone(np.full(n_of(0.8), 220.0), shape="saw") + tone(np.full(n_of(0.8), 277.0), shape="saw"), 1300) * line(0.8, (0, 0), (0.04, 1), (0.6, 0.9), (0.8, 0)) * 0.6
    return room(r, mix(fly * 0.9, at(horn, 0.25)), "hangar")


@sound("salvage_pickup", "cast")
def salvage_pickup(r):  # a crate thrown open on something worth having
    lid = mix(strike(r, "steel", 420, 0.2, 0.9, 0.12), strike(r, "wood", 260, 0.18, 0.8, 1.2), gas(r, 0.25, 3000, 0.8, [(0, 1), (0.25, 0)]) * 0.4)
    loot = mix(*[at(strike(r, "bell", f, 0.9, 0.45, 0.5, 0.002), 0.13 + 0.09 * i) * 0.6 for i, f in enumerate((523.3, 659.3, 784.0))])
    return room(r, mix(lid, at(scatter(r, 0.3, 34, lambda q: strike(q, "steel", q.uniform(1600, 3200), 0.12, 0.6, 0.12)), 0.1) * 0.5, loot), "deck")


# ------------------------------------------------------- the gate and beacon

@sound("relay_gate_spawn", "ult")
def gate_spawn(r):  # the gate tears open and the Leviathan answers from far inside
    d = 2.4
    tear = mix(suck(r, 0.6, 80, 700, 2.0), at(thump(0.7, 95, 34, 0.2), 0.58), at(plasma(r, 1.6, line(1.6, (0, 70), (1.6, 55)), 0.4, [(0, 1), (0.4, 0.5), (1.6, 0)]), 0.58) * 0.5)
    far = lp(call(r, 1.3, (0, 84), (0.4, 132), (1.3, 66), amp=[(0, 0), (0.15, 1), (1.3, 0)]), 1900)
    return room(r, cut(mix(tear, at(far, 0.85) * 0.9), d, 0.3), "cave", 0.34)


@sound("relay_gate_taken", "ult")
def gate_taken(r):  # it slams shut, and the win rings on the frame
    shut = mix(whoosh(r, 0.3, 200, 1200, 0.9), at(mix(boom(r, 1.0, 105, 34, 0.24), strike(r, "iron", 98, 1.4, 0.8, 0.9)), 0.26))
    ring = mix(*[at(strike(r, "bell", f, 2.0, 0.4, 0.7, 0.002), 0.45 + 0.14 * i) * 0.65 for i, f in enumerate((293.7, 440.0, 587.3))])
    return room(r, mix(shut, ring), "hangar")


@sound("beacon_open", "cast")
def beacon_open(r):  # the Spire's frozen dish breaks its ice, turns and finds a signal
    ice = mix(ice_crack(r, 0.35, 1100, 1.2, 10), at(shards(r, 0.5, [(0, 40), (0.5, 5)]), 0.05) * 0.6)
    turn = mix(motor(r, 0.9, line(0.9, (0, 8), (0.5, 26), (0.9, 12)), 3.0, 0.5) * 0.6, groan(r, 0.7, glide(0.7, 50, 80), 0.5, None, (340, 720, 1500)) * 0.4)
    found = mix(*[at(strike(r, "glass", 880.0, 0.7, 0.4, 0.5, 0.002), 1.0 + 0.2 * i) * (0.7 - 0.2 * i) for i in range(3)])
    return room(r, mix(ice, at(turn, 0.2), found), "cave")


@sound("beacon_captured", "ult")
def beacon_captured(r):  # it locks on: the dish stops hard and the whole mast sings
    lock = mix(motor(r, 0.35, glide(0.35, 30, 8), 3.0, 0.6) * 0.6, at(mix(strike(r, "iron", 147, 1.2, 0.8, 0.8), thump(0.4, 130, 48, 0.11), smack(r, 0.05, 500, 6000, 0.01)), 0.3))
    sing = mix(*[at(strike(r, "glass", f, 1.6, 0.4, 0.8, 0.002), 0.42 + 0.11 * i) * 0.55 for i, f in enumerate((587.3, 740.0, 880.0, 1174.7))])
    return room(r, mix(lock, sing, at(shards(r, 0.5, [(0, 24), (0.5, 4)], 3000), 0.34) * 0.4), "cave")
