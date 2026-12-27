"""Nightmare (Sable): slow breathing, a creaking bed and hooves on wood. The
nearer the last form, the more hooves there are in the room."""
from kits.skins._midnight import *

ID = "skins/sable_nightmare_"


def edge(r, f=1150, d=0.25):
    """The crescent: thin steel, no brightness in it."""
    return mix(strike(r, "steel", f, d, 0.9, 0.10), whoosh(r, 0.14, 700, 3400, 0.3, 1.7, 0.2) * 0.8)


@by_form(ID + "attack", "attack", (1, 3), 2)
def attack(r, f):
    k = r.uniform(0.94, 1.07)
    hoof = at(clop(r, 1.0), 0.035) * 0.9 if f == 3 else np.zeros(1)
    return room(r, mix(edge(r, 1150 * k, 0.18), at(mix(thud(0.17, 175, 70, 0.042), smack(r, 0.04, 500, 4600, 0.008)), 0.03), breathe(r, 0.24, True, 0.8) * 0.8, hoof), "tight")


@sound(ID + "q")
def reap(r):
    return room(r, mix(whoosh(r, 0.32, 300, 2600, 0.3, 1.5, 0.5) * 1.1, edge(r, 880, 0.5) * 0.6, at(breathe(r, 0.6, True, 1.1), 0.04) * 1.3, thud(0.2, 150, 62, 0.05) * 0.8), "deck")


@sound(ID + "q_impact", "hit", 2)
def reap_hit(r):
    return room(r, mix(smack(r, 0.06, 450, 5000, 0.011), thud(0.2, 175, 68, 0.047), edge(r, 1000, 0.2) * 0.6, bed(r, 0.18, 190) * 0.7), "tight")


@sound(ID + "w")
def head_goes(r):
    # The horse's head is thrown: a snort, and hooves going away with it.
    snort = mix(bp(white(r, 0.22), 500, 2600) * slow(r, 0.22, 45, 0.15, 1.0) * bell(0.22, 0.25, 1.2) * 2.0, breathe(r, 0.3, True, 0.9))
    return room(r, mix(whoosh(r, 0.2, 400, 2300, 0.4, 1.5, 0.4) * 0.8, snort, gallop(r, (0.06, 0.13, 0.2, 0.33, 0.4)) * 0.7), "deck")


@sound(ID + "w_impact", "hit", 2)
def head_hits(r):
    return room(r, mix(clop(r, 0.9) * 1.1, smack(r, 0.05, 450, 5200, 0.01), thud(0.22, 175, 66, 0.05), at(breathe(r, 0.25, False, 0.8), 0.02) * 0.6), "tight")


@sound(ID + "e")
def under_the_bed(r):
    # Down under one bed and out from under another, with a breath held between.
    return room(r, mix(bed(r, 0.28, 170, 0.7) * 1.1, breathe(r, 0.3, False) * 1.0, at(whoosh(r, 0.3, 260, 1700, 0.5, 1.2, 0.5), 0.08) * 0.8, at(mix(bed(r, 0.3, 130, 1.5), clop(r, 1.1) * 0.7), 0.27) * 1.0), "deck")


@sound(ID + "e_impact", "hit", 2)
def grabbed(r):
    return room(r, mix(thud(0.2, 165, 64, 0.05), smack(r, 0.04, 600, 5200, 0.009), edge(r, 1250, 0.18) * 0.7, at(breathe(r, 0.24, True, 0.8), 0.02) * 0.9), "tight")


@by_form(ID + "r", "ult", (1, 2, 3))
def lights_out(r, f):
    # A breath in, the whole bed drops at 0.07 s, and then hooves: one horse, two, a herd of them.
    d = 1.5 + 0.15 * f
    runs = [t + 0.045 * k * (1 + 0.3 * k) for k in range(f) for t in (0.42, 0.52, 0.60, 0.80, 0.90, 0.98, 1.18)]
    drop = mix(burst(r, 0.8, 120, 40, 0.18), bed(r, 0.5, 105, 0.7) * 1.2, clop(r, 1.4))
    return cut(room(r, mix(breathe(r, 0.12, False), at(drop, 0.07), at(breathe(r, 1.0, True, 1.6), 0.2) * 1.6, gallop(r, runs, 1.05) * (0.8 / f ** 0.4), at(edge(r, 620, 0.8), 0.1) * 0.6), "hangar", 0.24), d, 0.4)


@sound(ID + "passive_marks", "soft")
def one_eye_opens(r):
    return room(r, mix(clop(r, 0.85) * 0.9, bed(r, 0.2, 210, 1.2) * 0.5), "tight")


@sound(ID + "passive_detonate", "land")
def three_knocks(r):
    # All at once, and it wakes up.
    return room(r, mix(gallop(r, (0.0, 0.03, 0.062), 1.15) * 1.1, burst(r, 0.6, 130, 44, 0.13), edge(r, 900, 0.4) * 0.8, at(breathe(r, 0.5, False, 1.0), 0.05) * 1.0, smack(r, 0.06, 500, 6000, 0.012)), "cave", 0.16)


@sound(ID + "fall", "land")
def fall(r):
    # The eyes start open at 0.18 s; she melts down from 0.46 to 1.12 s in one long breath;
    # the eyes shut from 0.62 s, a soft tick for each, and the bed creaks once with nobody in it.
    lids = mix(*[at(strike(r, "wood", 700 - 45 * i, 0.05, 0.5, 0.8), 0.72 + 0.123 * i) * (0.45 - 0.03 * i) for i in range(7)])
    melt = mix(cloth(r, 0.45, 1.3), sweep_filter(pink(r, 0.6), glide(0.6, 900, 220), 1.0) * bell(0.6, 0.6, 1.2) * 1.2)
    return room(r, mix(breathe(r, 0.18, False) * 0.8, at(breathe(r, 1.1, True, 1.4), 0.2) * 0.5, at(melt, 0.5) * 0.5, at(mix(thud(0.36, 118, 46, 0.1) * 1.5, clop(r, 1.5) * 0.6, cloth(r, 0.3, 1.1)), 1.1) * 1.4, lids, at(bed(r, 0.42, 140, 1.25), 1.6) * 0.6), "deck", 0.2)
