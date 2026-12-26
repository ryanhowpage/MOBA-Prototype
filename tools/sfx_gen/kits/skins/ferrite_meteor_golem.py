"""Meteor Golem (Ferrite's Deep Space skin): rock on rock under a high crystal
ring. The crystal in his chest sings the same note, G, through every ability."""
from build import sound
from kits.skins._wild import *
from studio import *

ID = "skins/ferrite_meteor_golem_"
G, D, LOW = 1568.0, 1174.7, 784.0


def pebbles(r, d, rate=30, amp=None):
    """The small rocks that circle him, clicking together."""
    return cut(scatter(r, d, rate, lambda q: strike(q, "stone", q.uniform(620, 1900), 0.07, 0.95, 1.1), amp, 0.5), d + 0.05) * 0.7


@sound(ID + "attack", "attack", 3)
def attack(r):
    f = r.uniform(0.92, 1.08)
    return room(r, mix(boulder(r, 0.85 * f, 0.25), at(ringing(r, G, 0.28), 0.01) * 0.3, at(pebbles(r, 0.12, 40), 0.04) * 0.4), "tight")


@sound(ID + "q")
def ore_throw(r):
    # A rock breaks off with a crack and tumbles away, the crystal in it ringing round.
    tumble = whoosh(r, 0.5, 200, 1100, 0.25, 1.1, 0.7) * (0.55 + 0.45 * np.sin(2 * math.pi * 12 * tt(0.5)))
    sing = ringing(r, D, 0.5) * (0.5 + 0.5 * np.sin(2 * math.pi * 12 * tt(0.5)))
    return room(r, mix(ice_crack(r, 0.12, 700, 1.3, 7) * 0.8, boulder(r, 0.7, 0.2) * 0.8, at(tumble, 0.07) * 1.2, at(sing, 0.07) * 0.6), "tight")


@sound(ID + "q_impact", "hit", 2)
def ore_hit(r):
    return room(r, mix(boulder(r, 0.95, 0.35), rubble(r, 0.28, 560) * 0.6, cut(shards(r, 0.2, [(0, 60), (0.2, 8)], 2300, None, 0.4, "glass"), 0.3) * 0.5, at(ringing(r, G, 0.35), 0.01) * 0.3), "tight")


@sound(ID + "w")
def polarity(r):
    # His pebbles lift, speed up and lock into a shell round the ringing crystal.
    lift = pebbles(r, 0.6, [(0, 14), (0.55, 75)], [(0, 0.4), (0.55, 1), (0.6, 0)])
    lock = mix(*[at(boulder(r, 0.6 + 0.1 * i, 0.2), 0.05 * i) for i in range(3)])
    return room(r, mix(gravity(r, 0.6, 88, [(0, 0), (0.45, 1), (0.6, 0)]) * 0.5, lift, at(lock, 0.5) * 0.7, ringing(r, LOW, 0.9) * 0.5, at(ringing(r, G, 0.7), 0.5) * 0.6), "deck")


@sound(ID + "e")
def rail_slide(r):
    # He skates on a track of crystal: stone grinding, glass singing under it.
    d = 0.75
    skid = (bp(pink(r, d), 170, 900) * 1.5 + bp(white(r, d), 1200, 5200) * 0.35) * slow(r, d, 28, 0.35, 1.0) * line(d, (0, 0), (0.05, 1), (0.55, 0.7), (d, 0))
    song = tone(line(d, (0, D), (0.25, G), (d, G * 0.94)) * slow(r, d, 8, 0.99, 1.01)) * line(d, (0, 0), (0.08, 1), (0.5, 0.7), (d, 0)) * 0.3
    return room(r, mix(boulder(r, 0.8, 0.2) * 0.8, skid, song, pebbles(r, 0.6, 45, [(0, 1), (0.6, 0.2)]) * 0.7), "tight")


@sound(ID + "r", "ult")
def slam_wind(r):
    # Every rock he has flies up and in, the crystal climbing with them, until 0.5 s.
    d = 0.5
    climb = tone(glide(d, LOW, G * 1.5)) * line(d, (0, 0.1), (0.47, 1), (d, 0)) * 0.4
    return room(r, mix(boulder(r, 0.8, 0.2) * 0.5, suck(r, d, 140, 1500, 1.5) * 1.4, climb, pebbles(r, d, [(0, 20), (d, 100)], [(0, 0.3), (d, 1.2)]), groan(r, d, glide(d, 45, 120), 0.9, [(0, 0.4), (0.46, 1), (d, 0)], (170, 390, 850)) * 0.8), "tight")


@sound(ID + "r_land", "ult_land")
def slam(r):
    # The meteor comes down: rock first, then one clear note over the dust.
    return room(r, mix(boom(r, 1.0, 100, 30, 0.28) * 1.2, boulder(r, 1.5, 0.8) * 1.1, ice_crack(r, 0.2, 520, 1.6, 12) * 0.7, at(rubble(r, 0.9, 370), 0.03) * 0.9, at(mix(ringing(r, LOW, 1.3), ringing(r, G, 1.3) * 0.6), 0.02) * 0.5), "deck", 0.2)


@sound(ID + "passive_repel", "soft")
def repel(r):
    return room(r, mix(boulder(r, 0.6, 0.15) * 0.7, ringing(r, G, 0.4) * 0.6, pebbles(r, 0.18, 60, [(0, 1), (0.18, 0)]) * 0.6), "tight")


@sound(ID + "fall", "land")
def fall(r):
    # The note sags and goes out while he comes apart from 0.4 s; the heart stone lands last, at 1.0 s.
    d = 0.95
    dim = tone(line(d, (0, G), (0.35, G * 0.97), (d, G * 0.55))) * line(d, (0, 0.8), (0.4, 0.6), (d, 0)) * slow(r, d, 14, 0.4, 1.0) * 0.35
    lumps = mix(*[at(boulder(r, r.uniform(0.75, 1.1), 0.3), 0.42 + 0.11 * i + r.uniform(0, 0.02)) * (0.6 + 0.06 * i) for i in range(5)])
    return room(r, mix(dim, lumps, at(rubble(r, 0.7, 450), 0.5) * 0.6, at(mix(boulder(r, 1.45, 0.5), strike(r, "glass", LOW, 0.5, 0.6, 0.08) * 0.4), 1.0) * 1.1, at(pebbles(r, 0.5, [(0, 28), (0.5, 5)], [(0, 1), (0.5, 0.2)]), 1.08) * 0.7), "deck")
