"""Drogue: a salvaged drop pod. Parachute canvas, shock pistons, a piton gun
and air screaming past a blunt heat shield."""
from build import sound
from studio import *


def canopy(r, big=1.0):
    """A chute filling: cloth cracks like a whip, then booms taut. His
    signature."""
    crack = mix(*[at(bp(white(r, 0.05), 500, 5200) * decay(0.05, 0.010, 0.0006) * 2.6, 0.016 * i) * (0.6 + 0.2 * i) for i in range(3)])
    d = 0.5 * big
    belly = bp(pink(r, d), 90, 520) * decay(d, 0.09 * big, 0.006) * 4.5
    flap = bp(pink(r, d), 350, 2200) * decay(d, 0.16 * big, 0.01) * np.maximum(0, tone(line(d, (0, 34), (d, 15)))) * 2.2
    return mix(crack, at(mix(belly, flap, thud(0.25, 125, 62, 0.06) * 0.6), 0.035))


def piston(r, f=250):
    """A shock piston slamming to its stop, and the air it lets go."""
    return mix(strike(r, "iron", f, 0.35, 0.9, 0.3), strike(r, "plate", f * 2.1, 0.2, 0.8, 0.3) * 0.6, thud(0.18, 180, 70, 0.045) * 0.9, at(gas(r, 0.16, 2700, 0.8, [(0, 1), (0.16, 0)]), 0.015) * 0.45)


def plunge(r, d, lo=260, hi=1500, amp=None):
    """Falling fast: a buffeting roar with a thin scream in it."""
    f = glide(d, lo, hi, 1.4)
    buffet = slow(r, d, 26, 0.45, 1.15)
    x = sweep_filter(pink(r, d), f, 0.8) * buffet * 2.2 + sweep_filter(white(r, d), f * 2.9, 7.0) * 1.0
    return x * line(d, *(amp or [(0, 0.1), (d * 0.95, 1), (d, 0.4)]))


@sound("attacks/drogue", "attack", 3)
def attack(r):
    f = 265 * r.uniform(0.94, 1.07)
    return room(r, mix(whoosh(r, 0.09, 400, 1500, 0.8, 1.2, 0.3) * 0.6, at(piston(r, f), 0.03), at(strike(r, "steel", f * 5.1, 0.2, 0.9, 0.12), 0.034) * 0.35, at(cloth(r, 0.12, 0.6), 0.06) * 0.4), "tight")


@sound("champions/drogue_q")
def pod_spike(r):
    # Punch at 0.02 s, the piton drawn back, then the hammer blow at 0.19 s.
    first = mix(piston(r, 290), whoosh(r, 0.1, 500, 1900, 0.5, 1.3, 0.3) * 0.5)
    back = scatter(r, 0.1, 90, lambda q: strike(q, "steel", 1900, 0.03, 0.8, 0.05), None, 0.2) * 0.3
    second = mix(piston(r, 196) * 1.25, strike(r, "steel", 880, 0.7, 0.95, 0.3) * 0.6, smack(r, 0.06, 700, 8000, 0.011))
    return room(r, mix(at(first, 0.015) * 0.45, at(back, 0.08), at(second, 0.19), at(rubble(r, 0.3, 800, None, "plate"), 0.21) * 0.3), "deck")


@sound("champions/drogue_q_impact", "hit", 2)
def pod_spike_hit(r):
    return room(r, mix(strike(r, "plate", 330, 0.35, 0.95, 0.5), strike(r, "steel", 1240, 0.3, 0.9, 0.14) * 0.5, thud(0.28, 190, 60, 0.07), smack(r, 0.05, 900, 9000, 0.008)), "tight")


@sound("champions/drogue_w")
def radar_blackout(r):
    # Canisters pop off the harness and foil flutters down; the radio picture turns to snow and cuts out.
    pops = mix(*[at(mix(smack(r, 0.05, 700, 6500, 0.009), thud(0.12, 220, 100, 0.03) * 0.8, gas(r, 0.15, 3400, 0.8, [(0, 1), (0.15, 0)]) * 0.4), t) * a for t, a in ((0.02, 1), (0.055, 0.8), (0.1, 0.9), (0.15, 0.6))])
    d = 1.1
    leaf = scatter(r, d, [(0, 200), (0.3, 120), (d, 14)], lambda q: strike(q, "glass", q.uniform(3000, 6500), 0.05, 0.9, 0.04) + 0.0, [(0, 0.4), (0.12, 1), (d, 0.1)], 0.5) * 0.5
    snow = bp(white(r, 0.5), 900, 4200) * (r.random(n_of(0.5)) ** 0.2) * line(0.5, (0, 0), (0.05, 0.9), (0.42, 0.7), (0.43, 0), (0.5, 0)) * np.sign(tone(line(0.5, (0, 90), (0.5, 30)))) * 0.8
    hush = sweep_filter(pink(r, 0.7), glide(0.7, 1400, 170), 0.9, "lp") * line(0.7, (0, 0), (0.08, 1), (0.7, 0)) * 1.4
    return room(r, mix(pops, at(leaf, 0.04), at(snow, 0.05) * 0.7, at(hush, 0.1)), "deck")


@sound("champions/drogue_passive_blackout_hit", "soft")
def blackout_hit(r):
    return room(r, mix(strike(r, "plate", 480, 0.25, 0.8, 0.3), scatter(r, 0.35, [(0, 90), (0.35, 10)], lambda q: strike(q, "glass", q.uniform(3000, 6000), 0.05, 0.9, 0.05)) * 0.5, bp(white(r, 0.14), 900, 4000) * line(0.14, (0, 1), (0.12, 0.6), (0.14, 0)) * 0.8), "tight")


@sound("champions/drogue_e")
def ripcord(r):
    # The blade goes across the cords (0.02 to 0.08 s), they part, and he kicks off.
    cords = mix(*[at(mix(strike(r, "wood", 620 * r.uniform(0.8, 1.3), 0.08, 0.9, 1.0), smack(r, 0.03, 1500, 9000, 0.005)), 0.022 + 0.014 * i) * 0.6 for i in range(5)])
    zip_ = sweep_filter(white(r, 0.22), glide(0.22, 1300, 5200), 2.6) * line(0.22, (0, 0.2), (0.17, 1), (0.22, 0)) * 1.0
    kick = mix(piston(r, 220), thud(0.25, 165, 60, 0.07) * 0.7)
    return room(r, mix(cords, zip_ * 0.7, at(canopy(r, 0.7), 0.07) * 0.9, at(kick, 0.075) * 0.8, at(whoosh(r, 0.4, 420, 1700, 0.3, 1.1), 0.08) * 0.9), "deck")


@sound("champions/drogue_r", "ult")
def drop_launch(r):
    # Compresses, fires at 0.05 s and is out of sight by 0.2 s; the sound climbs away after him.
    clamp = mix(piston(r, 170), at(strike(r, "plate", 420, 0.2, 0.8, 0.3), 0.03) * 0.5)
    blast = mix(burst(r, 0.4, 150, 55, 0.09) * 0.8, smack(r, 0.08, 700, 8500, 0.016) * 1.2)
    d = 1.35
    f = line(d, (0, 900), (0.12, 2600), (0.5, 1900), (d, 1100))
    rocket = (sweep_filter(pink(r, d), f * slow(r, d, 24, 0.75, 1.3), 1.3) * 2.2 + sweep_filter(white(r, d), f * 2.0, 1.6) * 1.0) * line(d, (0, 0), (0.05, 1), (0.3, 0.55), (0.8, 0.12), (d, 0))
    beeps = mix(*[at(tone(np.full(n_of(0.05), 988.0)) * bell(0.05, 0.3, 0.6) * 0.4, 0.45 + 0.2 * i) for i in range(4)])
    return room(r, mix(clamp * 0.8, at(blast, 0.05), at(rocket, 0.05), bp(beeps, 600, 3000) * 0.6), "hangar", 0.18)


@sound("champions/drogue_land", "ult_land")
def drop_land(r):
    # The pod hits, slag flies, and the chute cracks open over him.
    hit = mix(burst(r, 1.3, 128, 32, 0.3) * 1.3, strike(r, "iron", 104, 1.1, 0.9, 0.7), strike(r, "plate", 262, 0.7, 0.9, 0.7) * 0.7, smack(r, 0.1, 250, 7500, 0.018))
    steam = gas(r, 1.2, 1900, 0.7, [(0, 0), (0.1, 1), (1.2, 0)], 0.5) * 0.5
    return room(r, mix(hit, at(canopy(r, 1.5), 0.1) * 1.1, at(rubble(r, 1.0, 380, None, "plate"), 0.03) * 0.6, at(rubble(r, 0.9, 330), 0.03) * 0.8, at(steam, 0.12)), "hangar", 0.2)


@sound("champions/drogue_passive_ready", "soft")
def high_orbit(r):
    # The pack re-arms: two latches and a rising breath of thin air.
    latch = mix(strike(r, "plate", 700, 0.15, 0.8, 0.25), strike(r, "steel", 1870, 0.12, 0.8, 0.08) * 0.5)
    air = sweep_filter(white(r, 0.55), glide(0.55, 800, 3400), 3.0) * bell(0.55, 0.6, 1.2)
    return room(r, mix(latch, at(latch, 0.1) * 1.1, at(air, 0.06) * 0.8, at(cloth(r, 0.2, 0.3), 0.12) * 0.6), "deck")


@sound("bodies/drogue_loop", "loop", 1, True)
def smolder(r):
    # Boots still hot from the drop: smoke, a tick of cooling plate, a loose strap.
    d = 6.6
    tick = scatter(r, d, 2.2, lambda q: strike(q, "plate", q.uniform(900, 1700), 0.08, 0.7, 0.15), None, 0.5)[:n_of(d)] * 0.16
    air = bp(pink(r, d), 260, 900) * slow(r, d, 0.7, 0.4, 1.0) * 0.8
    return mix(air, gas(r, d, 1700, 0.9, None, 0.5) * slow(r, d, 1.1, 0.1, 0.5) * 0.35, fire(r, d, 0.3, None, 0.8) * 0.5, tick)


@sound("champions/drogue_fall", "land")
def fall(r):
    # The harness vents, he lands on his back at 1 s, and the chute spills over him and settles.
    vent = gas(r, 0.8, 2100, 0.7, [(0, 1), (0.4, 0.5), (0.8, 0)]) * 0.4
    down = mix(thud(0.45, 122, 44, 0.12) * 1.3, strike(r, "plate", 185, 0.6, 0.7, 0.5) * 0.9, strike(r, "iron", 160, 0.4, 0.6, 0.3) * 0.5)
    settle = mix(cloth(r, 0.5, 0.3), at(cloth(r, 0.5, 0.6), 0.2) * 0.8)
    return room(r, mix(vent * 0.8, at(canopy(r, 1.0), 0.56) * 0.28, at(down, 1.02), at(settle, 1.1) * 0.9, at(strike(r, "steel", 1500, 0.2, 0.6, 0.12), 1.12) * 0.3), "deck")
