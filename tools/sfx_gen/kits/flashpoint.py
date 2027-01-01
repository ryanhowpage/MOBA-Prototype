"""Flashpoint: a furnace on legs. Valves, pressure, open flame and held plasma."""
from build import sound
from studio import *


def valve(r, f=520):
    return mix(strike(r, "plate", f, 0.3, 0.8, 0.35), strike(r, "steel", f * 2.3, 0.25, 0.8, 0.12) * 0.5, thump(0.12, 170, 80, 0.03) * 0.6)


def sizzle(r, d=0.6, amp=None):
    """Something wet or painted touching something white hot."""
    fine = scatter(r, d, 260, lambda q: bp(white(q, 0.012), 2500, 9500) * decay(0.012, 0.003, 0.0002) * 2, None, 0.5)[:n_of(d)]
    return (fine * 0.5 + gas(r, d, 4200, 0.8) * 0.35) * line(d, *(amp or [(0, 1), (d * 0.4, 0.5), (d, 0)]))


@sound("attacks/flashpoint", "attack", 3)
def attack(r):
    # A spat ember: a soft whoomp, a short torn hum, a tail of flame.
    spit = mix(ignite(r, 0.24, 0.5) * 1.0, plasma(r, 0.22, glide(0.22, 240, 120), 0.7, [(0, 1), (0.22, 0)]) * 0.55)
    return room(r, mix(spit, fire(r, 0.32, 0.4, [(0, 0.9), (0.12, 0.6), (0.32, 0)]) * 0.9), "tight")


@sound("attacks/hit_flashpoint", "hit", 2)
def attack_hit(r):
    return room(r, mix(ignite(r, 0.2, 0.4) * 0.8, sizzle(r, 0.3), smack(r, 0.05, 900, 7000, 0.01) * 0.6), "tight")


@sound("champions/flashpoint_q")
def vent_flare(r):
    # Hunches over, valves open, and pilot lights catch until the flare (0.7 s).
    d = 0.74
    hiss = gas(r, d, 2400, 0.8, [(0, 0), (0.05, 1), (0.3, 0.55), (0.7, 1), (d, 0)]) * 0.55
    lights = scatter(r, 0.6, [(0, 8), (0.6, 26)], lambda q: ignite(q, 0.12, 0.3) + 0.0, [(0, 0.5), (0.6, 1)], 0.4) * 0.5
    low = fire(r, d, 0.8, [(0, 0.05), (0.7, 0.9), (d, 0.2)], 0.7) * 0.8
    return room(r, mix(valve(r) * 0.9, at(valve(r, 640), 0.06) * 0.6, hiss, at(lights, 0.08), low), "deck")


@sound("champions/flashpoint_q_land", "land")
def vent_flare_land(r):
    burst = mix(ignite(r, 0.7, 1.5) * 1.3, boom(r, 0.7, 115, 42, 0.16) * 0.8, smack(r, 0.08, 400, 5000, 0.015) * 0.5)
    return room(r, mix(burst, fire(r, 1.15, 1.3, [(0, 0), (0.05, 1), (0.35, 0.75), (1.15, 0)], 1.5) * 1.2), "deck")


@sound("champions/flashpoint_w")
def plasma_bolt(r):
    # A two-handed shove at 0.03 s, and the ball tears away from her.
    shove = mix(thump(0.3, 180, 58, 0.09), ignite(r, 0.3, 0.7), smack(r, 0.05, 600, 6000, 0.01) * 0.6)
    d = 0.62
    fly = plasma(r, d, glide(d, 176, 92, 0.7), 0.9, [(0, 1), (0.12, 0.8), (d, 0)], 13) * 0.8
    trail = fire(r, d, 0.6, [(0, 0.9), (0.2, 0.7), (d, 0)], 0.6) * 0.8
    return room(r, mix(at(shove, 0.025), at(fly, 0.03), at(trail, 0.03), whoosh(r, 0.35, 350, 1500, 0.25) * 0.5), "deck")


@sound("champions/flashpoint_w_impact", "hit", 2)
def plasma_bolt_hit(r):
    splash = mix(plasma(r, 0.28, glide(0.28, 300, 70), 1.1, [(0, 1), (0.28, 0)], 20), smack(r, 0.08, 700, 8000, 0.014), thump(0.3, 165, 50, 0.09))
    return room(r, mix(splash, at(sizzle(r, 0.65), 0.03) * 0.9, at(ignite(r, 0.35, 0.7), 0.01) * 0.8), "deck")


@sound("champions/flashpoint_e")
def heat_shield(r):
    # The ball goes overhead (0.04 s) and a wall of fire closes, then burns low.
    d = 1.9
    wall = mix(ignite(r, 0.5, 1.0), whoosh(r, 0.45, 170, 900, 0.5, 0.8, 0.8) * 0.8)
    burn = fire(r, d, 1.0, [(0, 0), (0.15, 1), (0.6, 0.7), (1.2, 0.35), (d, 0)], 1.0)
    halo = plasma(r, d, line(d, (0, 98), (0.3, 147), (d, 147)), 0.15, [(0, 0), (0.2, 1), (d, 0)], 5) * 0.45
    return room(r, mix(wall, at(burn, 0.03), halo), "deck")


@sound("champions/flashpoint_r", "ult")
def core_meltdown(r):
    # One second of a reactor running away: alarm ticks, a climbing whine, every vent open.
    d = 1.02
    whine = plasma(r, d, glide(d, 74, 330, 1.7), 0.5, [(0, 0.3), (0.9, 1), (d, 0.5)], 9) * 0.6
    high = tone(glide(d, 420, 1900, 1.5)) * line(d, (0, 0), (0.9, 0.22), (d, 0))
    vents = gas(r, d, 3000, 0.7, [(0, 0.3), (0.9, 1), (d, 0.2)], 0.6) * 0.45
    rumble = lp(pink(r, d), 150, 3) * line(d, (0, 0.5), (d, 2.4)) * slow(r, d, 16, 0.5, 1.2)
    ticks = scatter(r, d, [(0, 9), (d, 90)], lambda q: bp(white(q, 0.01), 1800, 6000) * decay(0.01, 0.0016, 0.0002) * 2.5, [(0, 0.8), (d, 1)], 0.3) * 0.5
    shake = scatter(r, d, [(0, 6), (d, 24)], lambda q: strike(q, "plate", q.uniform(260, 700), 0.12, 0.6, 0.3), [(0, 0.2), (d, 0.8)], 0.4) * 0.35
    return room(r, mix(valve(r, 380), whine, high, vents, rumble, ticks[:n_of(d)], shake[:n_of(d)], fire(r, d, 1.4, [(0, 0.2), (d, 1)], 0.8) * 0.7), "deck")


@sound("champions/flashpoint_r_land", "ult_land")
def core_meltdown_land(r):
    blast = mix(smack(r, 0.12, 200, 7000, 0.022), boom(r, 1.8, 120, 27, 0.42) * 1.35, at(ignite(r, 1.0, 2.2), 0.02) * 1.3)
    burn = fire(r, 2.1, 2.0, [(0, 0), (0.06, 1), (0.5, 0.8), (2.1, 0)], 1.6) * 1.3
    molten = rubble(r, 1.3, 330, [(0, 60), (0.5, 40), (1.3, 5)], "plate") * 0.5
    return room(r, mix(blast, at(burn, 0.03), at(molten, 0.12), at(sizzle(r, 1.2), 0.5) * 0.4), "hangar", 0.22)


@sound("champions/flashpoint_overheat", "soft")
def overheat(r):
    # Past the red line: a valve clacks open, fire bites back and the paint sizzles.
    return room(r, mix(valve(r, 700) * 0.6, at(ignite(r, 0.3, 0.7), 0.03), at(sizzle(r, 0.6), 0.05), at(gas(r, 0.35, 3200, 0.8, [(0, 1), (0.35, 0)]), 0.02) * 0.4), "tight")


@sound("champions/flashpoint_steam", "land")
def steam(r):
    # Every valve opens at once and the pressure rolls outward.
    d = 1.1
    roll = whoosh(r, 0.55, 160, 1300, 0.25, 0.8, 1.0)
    jet = gas(r, d, 2900, 0.7, [(0, 0), (0.02, 1), (0.25, 0.7), (d, 0)], 0.5)
    return room(r, mix(valve(r, 420), thump(0.4, 140, 46, 0.11) * 1.1, roll * 1.2, jet * 0.9, at(gas(r, 0.7, 1500, 0.7, [(0, 1), (0.7, 0)]), 0.06) * 0.6), "deck")


@sound("champions/flashpoint_ignite", "land")
def scorch_catches(r):
    # The bolt drags its heat over the scorch mark and the whole spot goes up.
    return room(r, mix(ignite(r, 0.6, 1.3) * 1.2, thump(0.3, 150, 52, 0.09) * 0.7, at(fire(r, 2.6, 1.1, [(0, 0), (0.08, 1), (1.6, 0.6), (2.6, 0)], 1.3), 0.03) * 0.9), "deck")


@sound("bodies/flashpoint_loop", "loop", 1, True)
def held_plasma(r):
    # The ball between her hands: a low torn hum with flame licking off it.
    d = 6.6
    return mix(plasma(r, d, 98, 0.18, None, 3.0) * slow(r, d, 1.5, 0.6, 1.0) * 0.8, fire(r, d, 0.45, None, 0.35) * 0.9)


@sound("champions/flashpoint_fall", "land")
def fall(r):
    # Her death: the ball drifts out of her hands and pops at 0.8 s; the suit comes down after.
    d = 0.8
    grow = plasma(r, d, glide(d, 98, 208), 0.4, [(0, 0.2), (d, 1)], 8) * 0.5
    pop = mix(ignite(r, 0.6, 1.2) * 1.2, smack(r, 0.08, 500, 6000, 0.014), thump(0.4, 150, 45, 0.12))
    suit = mix(valve(r, 240), thump(0.3, 110, 48, 0.08), cloth(r, 0.25, 1.0))
    out = gas(r, 1.0, 1900, 0.7, [(0, 0.8), (1.0, 0)]) * 0.3
    # The two rings that held the ball drop and wobble flat.
    rings = mix(*[at(strike(r, "steel", 540 * r.uniform(0.98, 1.02), 0.3, 0.7, 0.35), 1.0 + 0.45 * (1 - 0.78 ** i)) * 0.76 ** i for i in range(8)]) * 0.5
    return room(r, mix(grow, at(pop, d), at(suit, 0.98) * 0.7, at(out, 1.0), rings, at(fire(r, 0.8, 0.7, [(0, 1), (0.8, 0)]), d) * 0.8), "deck")
