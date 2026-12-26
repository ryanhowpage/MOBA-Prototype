"""Jungle Idol (Monolith's Deep Space skin): stone doors, birds and rain on leaves.
Its two-note bird answers from somewhere above whenever the idol moves."""
from build import sound
from kits.skins._wild import *
from studio import *

ID = "skins/monolith_jungle_idol_"
CALL = [(2100, 2700), (1750, 1550)]
FLOCK = [(1900, 2600), (2300, 1700), (2050, 2900), (2500, 1800)]


def slab(r, size=1.0, d=0.45):
    """A carved block set down."""
    return mix(strike(r, "stone", 96 / size, d, 0.8, 2.2), strike(r, "stone", 268 / size, d * 0.6, 0.85, 1.5) * 0.7, thud(0.4, 112 / size, 38, 0.11) * 1.2, smack(r, 0.05, 280, 3000, 0.012) * 0.7)


def jade(r, d=0.7, f=196.0, amp=None):
    """Light behind the carved eye: a hollow, breathy hum."""
    x = tone(np.full(n_of(d), f)) + 0.5 * tone(np.full(n_of(d), f * 1.5)) + 0.25 * tone(np.full(n_of(d), f * 3.01))
    return (x * slow(r, d, 5, 0.6, 1.0) * 0.4 + bp(pink(r, d), f * 2, f * 7) * 0.4) * (line(d, *amp) if amp else bell(d, 0.4, 1.1))


@sound(ID + "attack", "attack", 2)
def attack(r):
    return room(r, mix(door(r, 0.07, 0.8) * 0.5, at(slab(r, 0.7, 0.25), 0.04), at(rubble(r, 0.16, 640), 0.05) * 0.3), "tight")


@sound(ID + "q")
def grav_well(r):
    # The door in the ground grinds open; leaves and pebbles rush in until it shuts at 0.4 s.
    peb = scatter(r, 0.4, [(0, 12), (0.4, 65)], lambda q: strike(q, "stone", q.uniform(480, 1500), 0.07, 0.8, 1.0), [(0, 0.3), (0.4, 1)], 0.5)
    return room(r, mix(door(r, 0.4, 1.0) * 0.9, leaves(r, 0.4, [(0, 0.2), (0.38, 1), (0.4, 0)]) * 0.6, suck(r, 0.4, 260, 2400, 1.7) * 1.1, cut(peb, 0.42) * 0.8), "tight")


@sound(ID + "q_land", "land")
def grav_well_shut(r):
    return room(r, mix(slab(r, 1.2, 0.6), at(slab(r, 0.7, 0.3), 0.06) * 0.4, rubble(r, 0.35, 420) * 0.7, at(leaves(r, 0.4, [(0, 1), (0.4, 0)]), 0.03) * 0.5), "deck")


@sound(ID + "q_hum", "soft")
def grav_well_hum(r):
    return room(r, mix(jade(r, 0.8, 165.0), rain(r, 0.8) * 0.8), "tight")


@sound(ID + "w")
def mass_shell(r):
    # Four carved tablets lock round the idol, and the bird above remarks on it.
    locks = mix(*[at(slab(r, 0.62 + 0.08 * i, 0.25) * (0.6 + 0.12 * i), 0.09 * i) for i in range(4)])
    return room(r, mix(door(r, 0.33, 0.8) * 0.6, locks, at(jade(r, 0.6, 196.0), 0.2) * 0.6, at(bird(r, CALL), 0.46) * 0.2), "deck")


@sound(ID + "w_burst", "land")
def mass_shell_burst(r):
    # The tablets blow outward, and the birds leave.
    return room(r, mix(slab(r, 0.95, 0.4), boom(r, 0.45, 120, 44, 0.12) * 0.8, rubble(r, 0.45, 430) * 0.9, at(bird(r, FLOCK, 0.05, 0.055), 0.12) * 0.16), "deck")


@sound(ID + "w_speed", "soft")
def mass_shell_speed(r):
    return room(r, mix(whoosh(r, 0.45, 180, 1100, 0.35, 0.9, 0.8), leaves(r, 0.4) * 0.8, bird(r, [(1700, 2500)], 0.09) * 0.2), "tight")


@sound(ID + "e")
def gravity_hook(r):
    # The eye opens with a scrape and a vine runs out from it.
    return room(r, mix(door(r, 0.14, 0.7) * 0.7, at(creep(r, 0.4, 90, 210, [(0, 0.5), (0.1, 1), (0.4, 0)]), 0.06) * 1.0, at(mix(leaves(r, 0.4), whoosh(r, 0.4, 200, 1300, 0.3, 1.2, 0.6)), 0.08) * 0.8, jade(r, 0.35, 262.0) * 0.4), "tight")


@sound(ID + "e_hit", "hit")
def gravity_hook_hit(r):
    return room(r, mix(slab(r, 0.75, 0.3), smack(r, 0.05, 700, 5500, 0.009) * 0.7, at(creep(r, 0.22, 190, 90, [(0, 1), (0.22, 0)]), 0.02) * 0.8), "tight")


@sound(ID + "e_lunge")
def gravity_hook_lunge(r):
    # The vines haul the whole idol across, and it stops at 0.5 s like a door slammed.
    return room(r, mix(door(r, 0.52, 1.15), creep(r, 0.48, 70, 180) * 0.5, whoosh(r, 0.5, 120, 800, 0.85, 1.0, 0.9) * 0.7, at(slab(r, 1.05, 0.4), 0.5) * 0.8), "deck")


@sound(ID + "r", "ult")
def singularity(r):
    # Birds scatter, the rain stops being rain, and stone rises until the one second is up.
    d = 1.0
    peb = scatter(r, d, [(0, 8), (d, 70)], lambda q: strike(q, "stone", q.uniform(380, 1300), 0.08, 0.8, 1.2), [(0, 0.1), (d, 1.1)], 0.5)
    lean = groan(r, d, glide(d, 34, 110), 0.9, [(0, 0.25), (0.95, 1), (d, 0)], (170, 390, 860))
    return room(r, mix(slab(r, 0.8, 0.3) * 0.2, bird(r, FLOCK, 0.06, 0.07) * 0.22, rain(r, d, [(0, 0.3), (0.9, 1), (d, 0)], [(0, 30), (d, 160)]) * 0.5, suck(r, d, 110, 2000, 2.2) * 1.5, lean * 0.9, cut(peb, d + 0.02) * 0.7), "tight")


@sound(ID + "r_land", "ult_land")
def singularity_land(r):
    # The temple lands. Afterward, one bird.
    return room(r, mix(boom(r, 0.9, 92, 30, 0.26) * 1.2, slab(r, 1.5, 0.9), at(door(r, 0.25, 1.4), 0.03) * 0.5, at(rubble(r, 0.8, 340), 0.03) * 0.9, at(leaves(r, 0.7, [(0, 1), (0.7, 0)]), 0.08) * 0.5, at(bird(r, CALL), 0.88) * 0.10), "deck", 0.2)


def tick(i):
    @sound(ID + "horizon_tick_%d" % i, -22.0 + i)
    def horizon(r):  # one more ring of the lock turned, each lower than the last
        return room(r, mix(slab(r, 0.45 + 0.1 * i, 0.16) * 0.8, strike(r, "stone", 520 - 62 * i, 0.12, 0.8, 1.6) * 0.8, door(r, 0.06, 0.6) * 0.5), "tight")


for i in range(1, 5):
    tick(i)


@sound(ID + "fall", "land")
def fall(r):
    # It cracks at 0.05 s, the halves grind apart from 0.3 and come to rest at 0.83, and a tree pushes out of the gap from 0.9 to 1.5.
    crack = mix(ice_crack(r, 0.24, 420, 1.6, 12), slab(r, 0.7, 0.3) * 0.6)
    return room(r, mix(jade(r, 0.4, 147.0, [(0, 1), (0.4, 0)]) * 0.5, at(crack, 0.05) * 0.4, at(door(r, 0.55, 1.2), 0.3) * 0.7, at(mix(slab(r, 1.5, 0.8), boom(r, 0.7, 96, 34, 0.2) * 0.8, rubble(r, 0.5, 380) * 0.8), 0.83), at(mix(creep(r, 0.6, 60, 170), leaves(r, 0.6) * 0.8), 0.92) * 0.5), "deck")
