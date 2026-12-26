"""Venus Trap (Bloom's Deep Space skin): stems creaking, leaves brushing, and one
wet snap in everything Bloom does."""
from build import sound
from kits.skins._wild import *
from studio import *

ID = "skins/bloom_venus_trap_"


def sap(r, f, d=0.35):
    """A fat drop of glowing sap: a round note that slides up into place."""
    return ease_out(mix(tone(glide(d, f * 0.82, f, 0.3)) * decay(d, d * 0.35, 0.006), tone(np.full(n_of(d), f * 2)) * decay(d, d * 0.15, 0.004) * 0.25))


@sound(ID + "attack", "attack", 3)
def attack(r):
    f = r.uniform(0.93, 1.08)
    return room(r, mix(jaws(r, 0.75 / f) * 0.9, at(leaves(r, 0.12), 0.03) * 0.3), "tight")


@sound(ID + "q")
def graft(r):
    # A trap bites on softly, and three drops of sap climb through the ally.
    drops = mix(*[at(sap(r, f), 0.14 + 0.1 * i) for i, f in enumerate((330.0, 415.0, 554.0))])
    return room(r, mix(creep(r, 0.22, 60, 140) * 0.7, leaves(r, 0.35) * 0.6, at(jaws(r, 0.9), 0.08) * 0.6, drops * 0.8), "deck")


@sound(ID + "w")
def spore_cloud(r):
    # The big trap leans back creaking, and at 0.4 s it gapes and breathes the cloud out.
    d = 0.95
    breath = bp(pink(r, d), 300, 2000) * line(d, (0, 0), (0.06, 1), (0.4, 0.5), (d, 0)) * slow(r, d, 8, 0.5, 1.0) * 1.8
    pods = mix(*[at(squelch(r, 0.09, f), t) for f, t in ((520, 0.02), (700, 0.17), (460, 0.33), (820, 0.47))])
    return room(r, mix(creep(r, 0.42, 38, 110), leaves(r, 0.4) * 0.5, at(mix(squelch(r, 0.2, 300) * 1.2, thud(0.3, 130, 55, 0.08), breath, pods * 0.6), 0.39)), "deck")


@sound(ID + "e")
def bark_weave(r):
    # Three leaves fold over the ally one on the next, and the last one snaps.
    folds = mix(*[at(mix(creep(r, 0.14, 80 + 25 * i, 170 + 25 * i), leaves(r, 0.14) * 0.7, thud(0.12, 170 + 20 * i, 85, 0.03) * 0.6), 0.115 * i) for i in range(3)])
    return room(r, mix(folds, at(jaws(r, 1.15), 0.35) * 0.95), "deck")


@sound(ID + "r", "ult")
def verdant_ring(r):
    # The ground creaks open, traps come up one after another, and the great one gapes wide.
    up = mix(*[at(mix(squelch(r, 0.12, 340 + 60 * i), sap(r, f, 0.5) * 0.7), 0.24 + 0.1 * i) for i, f in enumerate((277.0, 330.0, 415.0, 494.0, 554.0, 659.0))])
    d = 1.3
    return room(r, mix(creep(r, 0.95, 30, 120) * 1.0, leaves(r, d, [(0, 0), (0.25, 1), (0.8, 0.6), (d, 0)], 130) * 0.9, at(mix(thud(0.5, 120, 42, 0.13), squelch(r, 0.24, 230)), 0.2), up * 0.8, at(swell(r, 1.2, [139, 208, 277], None, 1300), 0.25) * 0.55), "deck", 0.2)


@sound(ID + "passive_heal_near_target", "soft")
def pollinate(r):
    return room(r, mix(squelch(r, 0.07, 620) * 0.5, sap(r, 554.0, 0.22), at(sap(r, 740.0, 0.24), 0.07) * 0.7), "tight")


@sound(ID + "fall", "land")
def fall(r):
    # The leaves dry and curl from 0.1 s, Bloom sinks from 0.4 and is folded on the deck at 1.0; the shoot is up at 1.35 and its jaws pop open at 1.5.
    dry = scatter(r, 0.8, [(0, 25), (0.8, 45)], lambda q: strike(q, "wood", q.uniform(900, 2300), 0.04, 0.9, 0.5), [(0, 0.4), (0.7, 1), (0.8, 0.3)], 0.4) * 0.5
    return room(r, mix(creep(r, 1.0, 130, 36) * 0.8, leaves(r, 0.9, [(0, 0.8), (0.9, 0.4)]) * 0.5, dry,
                       at(mix(jaws(r, 1.9) * 0.9, thud(0.4, 118, 44, 0.11), leaves(r, 0.3)), 1.0), at(creep(r, 0.3, 90, 220), 1.08) * 0.25, at(mix(squelch(r, 0.06, 760), sap(r, 659.0, 0.22)), 1.5) * 0.35), "deck")
