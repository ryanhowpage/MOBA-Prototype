"""Team Ordnance (core/team_systems.gd): Recon Satellite, Supply Pod, Rail
Strike and Siege Walker. The warnings keep their length: the pod falls for
2 s, the rail charges for 2.5 s, and the Walker touches down 1.9 s in."""
from build import sound
from studio import *


@sound("calldown_recon_ping", -14.0)
def recon(r):  # a satellite dish swings round and rakes the ground
    beam = bp(white(r, 1.1), 700, 2600) * (0.4 + 0.6 * np.maximum(0, tone(glide(1.1, 9, 26))) ** 2) * bell(1.1, 0.45)
    return room(r, mix(motor(r, 0.35, glide(0.35, 20, 44), 5, 0.3, [(0, 0.3), (0.2, 1), (0.35, 0)]) * 0.4, at(strike(r, "plate", 340, 0.15, 0.8, 0.25), 0.3) * 0.6, at(strike(r, "bell", 740, 1.0, 0.4, 0.16), 0.33) * 0.7, at(beam, 0.33) * 0.6), "hangar")


@sound("calldown_pod_whistle", -14.0)
def pod_fall(r):  # a steel crate the size of a truck comes down through thin air
    d = 2.0
    grow = line(d, (0, 0.05), (1.2, 0.35), (1.92, 1), (d, 0))
    air = sweep_filter(pink(r, d), glide(d, 500, 1500, 1.6), 1.2) * 1.6 + bp(white(r, d), 2200, 6000) * 0.12
    howl = tone(glide(d, 620, 300) * slow(r, d, 7, 0.97, 1.03)) * slow(r, d, 12, 0.3, 1) * 0.18
    rattle = scatter(r, d - 0.1, [(0, 8), (d, 40)], lambda q: strike(q, "plate", q.uniform(260, 620), 0.1, 0.7, 0.25)) * 0.25
    return room(r, mix(air, howl, rattle[:n_of(d)]) * grow, "hangar")


@sound("calldown_pod_land", -10.5)
def pod_land(r):  # it digs in, then the lid blows off its bolts
    bolts = [at(mix(smack(r, 0.03, 700, 6000, 0.006), strike(r, "steel", 900 + 110 * k, 0.08, 0.9, 0.07)) * 0.6, 0.5 + 0.05 * k) for k in range(4)]
    return room(r, mix(boom(r, 0.9, 110, 34, 0.22), strike(r, "plate", 120, 0.8, 0.9, 0.6) * 0.8, strike(r, "iron", 205, 0.5, 0.8, 0.18) * 0.5, at(rubble(r, 0.5, 420), 0.05) * 0.7, *bolts,
                       at(gas(r, 0.6, 1800, 0.7, [(0, 1), (0.6, 0)]), 0.66) * 0.4, at(strike(r, "plate", 230, 0.4, 0.7, 0.5), 0.72) * 0.6), "hangar")


@sound("calldown_rail_charge", -13.5)
def rail_charge(r):  # capacitors fill, contact after contact, until the air itself hums
    d = 2.5
    coil = plasma(r, d, glide(d, 58, 260, 1.4), 0.5, [(0, 0.1), (2.0, 0.7), (2.46, 1), (d, 0)])
    whine = motor(r, d, glide(d, 25, 160, 1.3), 5, 0.2, [(0, 0), (2.4, 1), (d, 0)])
    relays, t = [], 0.3
    for k in range(9):
        relays.append(at(mix(strike(r, "plate", 300 + 32 * k, 0.12, 0.9, 0.25), arc(r, 0.06, 0.7, [(0, 1), (0.06, 0)]) * 0.5) * (0.45 + 0.05 * k), t))
        t += 0.42 * 0.86 ** k
    return room(r, mix(coil * 0.6, whine * 0.35, *relays, arc(r, d, 0.6, [(0, 0), (1.4, 0.05), (2.45, 0.6), (d, 0)]) * 0.5), "hangar")


@sound("calldown_rail_hit", -9.5)
def rail_hit(r):  # a rod from orbit: the crack first, then the ground
    return room(r, mix(smack(r, 0.09, 900, 11000, 0.013) * 1.3, arc(r, 0.3, 1.4, [(0, 1), (0.3, 0)]) * 0.7, at(mix(boom(r, 1.8, 105, 26, 0.5), strike(r, "iron", 88, 1.2, 0.9, 0.25) * 0.6), 0.02), at(rubble(r, 1.0, 340, [(0, 110), (0.4, 50), (1.0, 6)]), 0.12) * 0.9,
                       at(fire(r, 1.0, 1.8, [(0, 0), (0.1, 0.7), (1.0, 0)]), 0.1) * 0.4), "hangar")


@sound("calldown_walker_drop", -10.5)
def walker_drop(r):  # a dropship leans in, the winch screams, its feet hit the lane
    ship = motor(r, 2.4, glide(2.4, 22, 34), 2, 0.9, [(0, 0), (1.0, 0.8), (1.9, 0.6), (2.4, 0)]) * 0.5 + fire(r, 2.4, 2.0, [(0, 0), (1.0, 0.8), (1.9, 0.5), (2.4, 0)]) * 0.5
    winch = at(mix(motor(r, 1.05, glide(1.05, 55, 90), 5, 0.6, [(0, 0), (0.2, 1), (1.05, 0.6)]) * 0.25, chain(r, 1.05, 34, 1400, 1.5, [(0, 0.4), (1.05, 1)]) * 0.35), 0.8)
    land = mix(boom(r, 0.9, 105, 32, 0.24), strike(r, "iron", 112, 0.8, 0.9, 0.22) * 0.8, strike(r, "plate", 160, 0.6, 0.9, 0.5) * 0.6)
    return room(r, mix(ship * 0.45, winch * 0.7, at(land * 1.6, 1.9), at(strike(r, "plate", 190, 0.4, 0.8, 0.5) * 0.7, 2.02), at(gas(r, 0.6, 1600, 0.7, [(0, 1), (0.6, 0)]), 2.1) * 0.35, at(rubble(r, 0.5, 380), 1.95) * 0.6), "hangar")


@sound("calldown_walker_step", -14.0, 3)
def walker_step(r):  # a foot the size of a car door comes down, then the leg lets its air out
    f = r.uniform(0.93, 1.07)
    return room(r, mix(at(gas(r, 0.16, 2300 * f, 0.8, [(0, 0.2), (0.04, 1), (0.16, 0)]) * 0.4, 0.13), at(mix(thump(0.35, 95 * f, 38, 0.1, 2.0), strike(r, "plate", 145 * f, 0.35, 0.8, 0.45) * 0.7, rubble(r, 0.2, 420) * 0.4), 0.04)), "deck")


@sound("calldowns_unlocked", -13.0)
def unlocked(r):  # launch keys turn, the silo doors part, a horn
    horn = lambda f: bp(tone(np.full(n_of(0.7), f), shape="saw") + tone(np.full(n_of(0.7), f * 1.5), shape="saw") * 0.6, 160, 1700) * line(0.7, (0, 0), (0.06, 1), (0.5, 0.8), (0.7, 0))
    return room(r, mix(strike(r, "steel", 1100, 0.08, 0.9, 0.07) * 0.7, at(strike(r, "steel", 1300, 0.08, 0.9, 0.07), 0.12) * 0.7, at(strike(r, "iron", 130, 0.8, 0.8, 0.2), 0.26), at(thump(0.4, 110, 42, 0.13), 0.26), at(horn(147.0), 0.4) * 0.45, at(horn(196.0), 0.66) * 0.45), "hangar")
