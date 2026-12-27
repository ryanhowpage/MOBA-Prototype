"""A basic attack's head landing on a body, by the shape of the shot
(Audio.play_attack_hit), for Voyagers without a hit sound of their own. The
game shifts the pitch a little for each Voyager."""
from build import sound
from studio import *


def body(r, w=1.0):
    """What every hit has under it: a suit taking a knock."""
    return mix(thump(0.12, 175, 80, 0.035) * 0.8 * w, cloth(r, 0.08, 0.7) * 0.3)


@sound("attacks/hit_bolt", "hit", 3)
def bolt(r):  # a slug flattens on plate
    return room(r, mix(body(r), smack(r, 0.04, 600, 6000, 0.008), strike(r, "plate", 480 * r.uniform(0.92, 1.08), 0.14, 0.95, 0.22) * 0.7), "tight")


@sound("attacks/hit_knife", "hit", 3)
def knife(r):  # an edge bites and sticks
    return room(r, mix(body(r, 0.7), strike(r, "steel", 1350 * r.uniform(0.93, 1.07), 0.16, 0.95, 0.06) * 0.7, smack(r, 0.03, 1200, 7000, 0.006) * 0.8), "tight")


@sound("attacks/hit_claw", "hit", 3)
def claw(r):  # three talons rake down armor
    return room(r, mix(body(r, 0.8), *[at(mix(strike(r, "plate", 700 + 120 * k, 0.09, 0.9, 0.14) * 0.6, bp(white(r, 0.05), 1500, 5000) * decay(0.05, 0.02) * 0.5), 0.022 * k) for k in range(3)]), "tight")


@sound("attacks/hit_orb", "hit", 3)
def orb(r):  # a ball of plasma breaks over them
    return room(r, mix(body(r), plasma(r, 0.2, glide(0.2, 210, 95), 0.4, [(0, 1), (0.2, 0)]) * 0.6, bp(white(r, 0.18), 500, 3000) * decay(0.18, 0.045) * 0.9), "tight")


@sound("attacks/hit_star", "hit", 3)
def star(r):  # a small hard light shatters
    return room(r, mix(body(r, 0.7), strike(r, "glass", 980 * r.uniform(0.94, 1.06), 0.2, 0.9, 0.12) * 0.7, shards(r, 0.1, [(0, 90), (0.1, 20)], 2400, None, 0.4, "glass") * 0.6, smack(r, 0.03, 1200, 8000, 0.005) * 0.6), "tight")


@sound("attacks/hit_disc", "hit", 3)
def disc(r):  # a spinning plate grinds in and stops
    return room(r, mix(body(r, 0.8), motor(r, 0.13, glide(0.13, 95, 40), 5, 0.9, [(0, 1), (0.13, 0)]) * 0.45, strike(r, "steel", 820 * r.uniform(0.94, 1.06), 0.14, 0.9, 0.06) * 0.6), "tight")


@sound("attacks/hit_swarm", "hit", 3)
def swarm_hit(r):  # a handful of small stingers, not quite together
    return room(r, mix(body(r, 0.6), scatter(r, 0.09, [(0, 90), (0.09, 40)], lambda q: mix(smack(q, 0.02, 900, 6000, 0.004), strike(q, "stone", q.uniform(900, 1700), 0.04, 0.9, 1.0) * 0.5)), swarm(r, 0.16, 230, 5, [(0, 1), (0.16, 0)]) * 0.4), "tight")
