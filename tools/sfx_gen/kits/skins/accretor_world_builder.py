"""World Builder (Accretor): a low planet rumble under everything he does. The
second form's seas put surf on it, the third's gardens put birds on that. The
slots and their timing are Accretor's own (kits/accretor.py)."""
from build import sound
from kits.skins._worlds import *
from studio import *

ID = "skins/accretor_world_builder"


def life(r, form, d, start=0.0, loud=1.0):
    """What the form adds on top of bare rock."""
    if form == 1:
        return np.zeros(8)
    sea = at(surf(r, d, 1.0) * 0.75 * loud, start)
    return sea if form == 2 else mix(sea * 0.7, at(birdsong(r, d * 0.9, 4), start + 0.08) * 0.42 * loud)


def swings(form):
    @sound(ID + "_attack" + ("" if form == 1 else "_%d" % form), "attack", 2)
    @lasts(0.46)
    def attack(r):
        # The moon in his hand comes round and lands.
        f = r.uniform(0.92, 1.08)
        hit = mix(stone(r, 210 * f, 1.1), thud(0.3, 150, 50, 0.07) * 1.1, rubble(r, 0.25, 520) * 0.4)
        return room(r, mix(whoosh(r, 0.14, 180, 800, 0.8) * 0.6, planet(r, 0.4, 62) * 0.35, at(hit, 0.05), life(r, form, 0.36, 0.06, 0.8)), "tight")


def gathers(form):
    @sound(ID + "_q" + ("" if form == 1 else "_%d" % form))
    @lasts(1.01)
    def gather(r):
        # The world leans, and loose moons come in and knock together.
        moons = mix(*[at(stone(r, 260 - 24 * i), 0.30 + 0.12 * i) * (0.5 + 0.13 * i) for i in range(5)])
        return room(r, mix(planet(r, 1.1, 54, [(0, 0.1), (0.7, 1), (1.1, 0)]) * 0.9, suck(r, 0.5, 120, 900, 1.8) * 0.8, moons, life(r, form, 0.8, 0.3)), "hangar", 0.14)


def collapses(form):
    @sound(ID + "_r" + ("" if form == 1 else "_%d" % form), "ult")
    @lasts(1.72)
    def core_collapse(r):
        # Crushed down at 0.15 s: moons fall out of the sky and the ground answers.
        fall = mix(*[at(mix(stone(r, 150 + 20 * (i % 3)), thud(0.4, 120, 38, 0.12) * 0.8), 0.15 + t) * a for i, (t, a) in enumerate(((0, 1.2), (0.13, 0.7), (0.22, 0.85), (0.36, 0.6), (0.52, 0.5)))])
        ground = mix(burst(r, 1.5, 100, 30, 0.4) * 1.2, planet(r, 1.8, 46, [(0, 0.6), (0.2, 1), (1.8, 0)]), at(rubble(r, 1.2, 340), 0.08) * 0.8)
        return room(r, mix(suck(r, 0.15, 150, 1500, 1.5) * 0.9, fall, at(ground, 0.15), life(r, form, 1.5, 0.35, 1.2)), "hangar", 0.2)


for form in (1, 2, 3):
    swings(form)
    collapses(form)
for form in (1, 3):
    gathers(form)


@sound(ID + "_q_impact", "hit", 2)
@lasts(0.42)
def gather_hit(r):
    return room(r, mix(stone(r, 280 * r.uniform(0.9, 1.1)), thud(0.25, 160, 58, 0.06), rubble(r, 0.25, 700) * 0.4), "deck")


@sound(ID + "_w")
@lasts(0.84)
def dense(r):
    # Three plates of crust slide shut over him.
    plates = mix(*[at(mix(stone(r, 190 - 22 * i, 1.0), thud(0.25, 140, 52, 0.07) * 0.8), 0.08 + 0.13 * i) * (0.7 + 0.15 * i) for i in range(3)])
    return room(r, mix(plates, groan(r, 0.7, glide(0.7, 70, 46), 0.9, [(0, 0), (0.25, 1), (0.7, 0)]) * 0.5, planet(r, 0.9, 58) * 0.7), "deck")


@sound(ID + "_e")
@lasts(0.84)
def roll(r):
    # He tucks in and the whole world rolls.
    d = 0.95
    turn = bp(pink(r, d), 110, 800) * (0.45 + 0.55 * np.maximum(0, tone(glide(d, 7, 13)))) * line(d, (0, 0), (0.15, 1), (d, 0)) * 2.0
    return room(r, mix(turn, planet(r, d, 50) * 0.9, scatter(r, d, 22, lambda q: stone(q, q.uniform(240, 460), 0.5), [(0, 0.3), (0.3, 1), (d, 0)], 0.4)), "deck")


@sound(ID + "_e_impact", "hit", 2)
@lasts(0.45)
def roll_hit(r):
    return room(r, mix(stone(r, 170 * r.uniform(0.93, 1.07), 1.2), thud(0.35, 140, 44, 0.10) * 1.2, rubble(r, 0.3, 420) * 0.5), "deck")


@sound(ID + "_passive_accrete", "soft")
@lasts(0.5)
def caught(r):
    # A new moon swings into its orbit.
    return room(r, mix(whoosh(r, 0.3, 160, 700, 0.6) * 0.8, at(stone(r, 330, 0.7), 0.24), planet(r, 0.45, 74) * 0.5), "deck")


@sound(ID + "_passive_accrete_drop", "soft")
@lasts(0.55)
def knocked_loose(r):
    return room(r, mix(*[at(stone(r, 300 + 30 * i), t) * a for i, (t, a) in enumerate(((0, 1.0), (0.17, 0.55), (0.29, 0.3), (0.37, 0.18)))]), "deck")


@sound(ID + "_pickup", "soft")
@lasts(0.32)
def picked_up(r):
    return room(r, mix(stone(r, 420, 0.8), at(stone(r, 560, 0.5), 0.07)), "tight")


@sound(ID + "_fall", "land")
@lasts(1.72)
def fall(r):
    # Two moons drop at 0.37 and 0.46 s, he sits at 0.9 s, is one bare rock at 1.18 s, and rocks to a stop by 1.57 s.
    moons = mix(at(mix(stone(r, 260), thud(0.25, 150, 58, 0.06) * 0.7), 0.37), at(stone(r, 310, 0.8), 0.46), at(stone(r, 330, 0.35), 0.6))
    rocks = mix(*[at(stone(r, 170 + 12 * i, 0.5 - 0.14 * i), t) for i, t in enumerate((1.33, 1.46, 1.57))])
    return room(r, mix(planet(r, 1.1, 50, [(0, 0.8), (1.1, 0)]) * 0.7, moons * 0.55, at(mix(thud(0.5, 112, 38, 0.14) * 1.2, rubble(r, 0.4, 380) * 0.5), 0.9), at(mix(stone(r, 140, 1.2), thud(0.4, 120, 42, 0.1)), 1.18), rocks), "hangar", 0.14)


@sound(ID + "_death", "hit")  # under the fall, which plays with it
@lasts(1.01)
def death(r):
    # The seas drain: water runs down a very large plughole.
    d = 1.15
    drain = sweep_filter(pink(r, d), glide(d, 1500, 260), 1.6) * slow(r, d, 16, 0.35, 1.0) * line(d, (0, 0), (0.08, 1), (d, 0)) * 1.8
    return room(r, mix(drain, planet(r, d, 60, [(0, 0.8), (d, 0)]) * 0.9), "hangar", 0.18)


@sound("skin_cues/accretor_world_builder_kill", "soft")
@lasts(0.88)
def kill(r):
    # Sunrise over a sea.
    return room(r, mix(swell(r, 1.2, [196.0, 293.7, 392.0], [(0, 0), (0.5, 1), (1.2, 0)]) * 0.8, surf(r, 1.1) * 0.8, at(birdsong(r, 0.6, 3), 0.4) * 0.35), "hangar", 0.16)
