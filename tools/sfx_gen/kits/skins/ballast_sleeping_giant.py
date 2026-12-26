"""Sleeping Giant (Ballast): creaking roots, turf and stone. The second form
shakes a whole wood, the third carries a village's sheep bells. One very long
yawn is his signature. The slots and their timing are Ballast's own
(kits/ballast.py)."""
from build import sound
from kits.skins._worlds import *
from studio import *

ID = "skins/ballast_sleeping_giant"


def life(r, form, d, start=0.0, loud=1.0):
    if form == 1:
        return np.zeros(8)
    wood = mix(leaves(r, d) * 0.7, flutter(r, d * 0.7) * 0.4)
    if form == 2:
        return at(wood * loud, start)
    bells = mix(*[at(sheep_bell(r, r.choice([523.3, 587.3, 698.5]) * r.uniform(0.99, 1.01), 0.4), d * (i + 0.5 * r.random()) / 4) * r.uniform(0.4, 0.8) for i in range(max(2, int(d * 5)))])
    return at(mix(wood * 0.45, bells * 0.75) * loud, start)


def swings(form):
    @sound(ID + "_attack" + ("" if form == 1 else "_%d" % form), "attack", 2)
    @lasts(0.46)
    def attack(r):
        return room(r, mix(whoosh(r, 0.13, 150, 700, 0.8) * 0.6, at(mix(turf(r, 1.1), stone(r, 200 * r.uniform(0.9, 1.1), 0.7)), 0.04), life(r, form, 0.34, 0.06, 0.8)), "tight")


def lands(form):
    @sound(ID + "_q_land" + ("" if form == 1 else "_%d" % form), "land")
    @lasts(0.86)
    def heave_land(r):
        # Giant and hill arrive together; what stands on the hill arrives a moment later.
        return room(r, mix(turf(r, 1.6) * 1.2, burst(r, 0.8, 104, 36, 0.2), stone(r, 150, 0.8), at(tumble(r, 0.4, 6, 300, 0.7, 0.2), 0.06), life(r, form, 0.7, 0.07)), "hangar", 0.16)


def drops(form):
    @sound(ID + "_r_land" + ("" if form == 1 else "_%d" % form), "ult_land")
    @lasts(1.64)
    def jettison_land(r):
        # A whole hill stops dead, and everything on it comes down after.
        return room(r, mix(burst(r, 1.7, 96, 28, 0.42) * 1.3, turf(r, 2.4) * 1.1, tumble(r, 0.9, 14, 230, 1.0, 0.2), at(rubble(r, 1.0, 300), 0.05) * 0.7, life(r, form, 1.5, 0.12, 1.3)), "hangar", 0.2)


for form in (1, 2, 3):
    swings(form)
    drops(form)
for form in (1, 3):
    lands(form)


@sound(ID + "_q")
@lasts(0.8)
def heave(r):
    # Roots tear loose at 0.08 s and the hill slides forward.
    return room(r, mix(creak(r, 0.5, 58, 120) * 0.8, at(turf(r, 1.0), 0.07), at(whoosh(r, 0.6, 110, 620, 0.5, 1.0, 0.8), 0.08), throat(r, 0.35, glide(0.35, 92, 70), (380, 760, 2000), 0.5) * 0.5), "deck")


@sound(ID + "_w")
@lasts(0.78)
def ballast_plating(r):
    # He pulls the hill over his shoulders like a blanket and thumps it.
    return room(r, mix(leaves(r, 0.3) * 0.5, creak(r, 0.6, 70, 46) * 0.7, at(turf(r, 1.3), 0.09), at(turf(r, 1.0), 0.34) * 0.8, at(stone(r, 170, 0.7), 0.35)), "deck")


@sound(ID + "_e")
@lasts(1.31)
def dead_weight(r):
    # He sits down at 0.09 s, a ring of standing stones drops from 0.2 s, and he yawns.
    ring = mix(*[at(stone(r, 230 + 14 * (i % 3), 0.55), 0.2 + 0.05 * i) for i in range(8)])
    return room(r, mix(at(mix(turf(r, 1.7), burst(r, 0.7, 90, 34, 0.18) * 0.8), 0.08), ring, at(yawn(r, 1.25, 72), 0.3) * 0.8), "deck")


@sound(ID + "_r", "ult")
@lasts(1.31)
def jettison(r):
    # Heaved up by 0.075 s and thrown by 0.15 s: roots snap, and a hill flies.
    snaps = scatter(r, 0.3, [(0, 50), (0.3, 12)], lambda q: strike(q, "wood", q.uniform(260, 620), 0.10, 1.0, 1.6), [(0, 1), (0.3, 0.4)], 0.4)
    fly = bp(pink(r, 1.2), 120, 700) * (0.5 + 0.5 * np.maximum(0, tone(glide(1.2, 5, 7)))) * line(1.2, (0, 0.3), (0.3, 1), (1.2, 0)) * 1.8
    return room(r, mix(creak(r, 0.35, 50, 130) * 0.9, snaps, throat(r, 0.6, line(0.6, (0, 70), (0.15, 118), (0.6, 66)), (400, 800, 2100), 0.6), at(fly, 0.15), at(flutter(r, 0.6), 0.2) * 0.5), "hangar", 0.16)


@sound(ID + "_passive_cleave_heal", "soft")
@lasts(0.8)
def second_haul(r):
    # The turf grows back: shoots push up, and one bell.
    grow = scatter(r, 0.5, [(0, 20), (0.5, 70)], lambda q: tone(glide(0.03, q.uniform(300, 500), q.uniform(600, 1000))) * decay(0.03, 0.008) * 0.6, [(0, 0.3), (0.4, 1), (0.5, 0.3)], 0.4)
    return room(r, mix(leaves(r, 0.5) * 0.6, grow, at(sheep_bell(r, 587.3, 0.4), 0.3) * 0.5), "deck")


@sound(ID + "_fall", "land")
@lasts(1.72)
def fall(r):
    # He sits down with a thud at 0.58 s and lies down at 1.25 s, and the leaves settle on him.
    return room(r, mix(creak(r, 0.6, 58, 96) * 0.6, at(mix(turf(r, 1.6), thud(0.4, 112, 40, 0.12) * 0.9), 0.58), at(creak(r, 0.55, 74, 44), 0.68) * 0.6, at(mix(turf(r, 1.9), burst(r, 0.45, 92, 36, 0.14) * 0.9, tumble(r, 0.25, 4, 340, 0.5, 0.2)), 1.25), at(leaves(r, 0.42), 1.28) * 0.6), "hangar", 0.12)


@sound(ID + "_death", "hit")  # under the fall, which plays with it
@lasts(1.5)
def death(r):
    # The last yawn, out by 1.42 s, while the shutters close one by one.
    shutters = mix(*[at(strike(r, "wood", 420 + 60 * i, 0.09, 0.8, 1.4), 0.3 + 0.24 * i) * (0.45 - 0.06 * i) for i in range(5)])
    return room(r, mix(at(yawn(r, 1.3, 74), 0.12) * 1.1, shutters), "deck", 0.16)


@sound("skin_cues/ballast_sleeping_giant_kill", "soft")
@lasts(0.92)
def kill(r):
    # Evening in the village: bells coming home and one low hum.
    return room(r, mix(swell(r, 1.2, [146.8, 220.0, 293.7], [(0, 0), (0.4, 1), (1.2, 0)]) * 0.7, *[at(sheep_bell(r, f, 0.5), t) * 0.55 for f, t in ((587.3, 0.02), (698.5, 0.2), (523.3, 0.44))], leaves(r, 0.9) * 0.4), "hangar", 0.16)
