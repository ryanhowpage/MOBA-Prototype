"""Oasis, Mirage's Flagship: a dry wind at first, then water, then a palace
full of music. Every sound is the same move heard in a richer place."""
from kits.skins._desert import gust, jingle, pluck
from kits.skins._desert import pour as sand
from kits.skins._festival import cymbals, dum, flute, tek
from kits.skins._glass_and_mirrors import *
from kits.skins._sea import bloop, bubbles, splash, wash
from studio import *

ID = "skins/mirage_oasis"
SCALE = (293.7, 311.1, 370.0, 392.0, 440.0, 466.2, 554.4, 587.3)  # D hijaz


def lamp(r, f=587.3, d=0.5):
    """The lamp, touched."""
    return strike(r, "bell", f, d, 0.6, 0.16, 0.003)


def place(r, form, d, gap=0.09, notes=(4, 5, 6, 7)):
    """Where the move happens: open sand, a pool, or the palace band."""
    amp = [(0, 0), (d * 0.15, 1), (d, 0)]
    if form == 1:
        return mix(gust(r, d, 300, 1100, 0.3) * 0.8, sand(r, d, amp) * 0.8)
    if form == 2:
        return mix(wash(r, d, amp, 300, 1900, 0.3) * 0.6, bubbles(r, d, 18, 800, amp) * 0.9, at(bloop(r, 420, 0.16), 0.06) * 0.5)
    run = [at(pluck(r, SCALE[n], 0.5, 0.6, 0.2), gap * i) * 0.8 for i, n in enumerate(notes)]
    return mix(*run, dum(r, 98, 0.35) * 0.7, at(tek(r), gap * 1.5) * 0.35, at(jingle(r, d * 0.6, 18, 2300, amp), gap) * 0.35, wash(r, d, amp, 300, 1500, 0.3) * 0.25)


@forms(ID + "_attack", "attack", 0.33, 3, (1, 2, 3))
def attack(r, form):
    puff = mix(whoosh(r, 0.16, 400, 1700, 0.35, 1.1) * 0.7, lamp(r, 587.3 * r.uniform(0.98, 1.02), 0.25) * 0.35)
    if form == 1:
        own = mix(sand(r, 0.28, [(0, 1), (0.28, 0)]), thud(0.12, 180, 90, 0.03) * 0.6)
    elif form == 2:
        own = mix(splash(r, 0.3, 0.45) * 0.8, bloop(r, 520 * r.uniform(0.9, 1.15), 0.12) * 0.6)
    else:
        own = mix(pluck(r, float(r.choice(SCALE[3:])), 0.4, 0.8, 0.14), tek(r, 640) * 0.5, splash(r, 0.25, 0.35) * 0.35)
    return room(r, mix(puff, at(own, 0.02)), "tight", 0.18)


@forms(ID + "_hit", "hit", 0.26, 2)
def attack_hit(r, form):
    wet = sand(r, 0.22, [(0, 1), (0.22, 0)]) if form == 1 else mix(splash(r, 0.25, 0.4), cymbals(r, 2500, 0.2) * 0.3)
    return room(r, mix(smack(r, 0.05, 700, 5000, 0.012) * 0.8, wet, thud(0.12, 190, 95, 0.03) * 0.7), "tight")


@forms(ID + "_q", "cast", 0.7, 1, (1, 2, 3))
def heat_haze(r, form):
    # The lamp comes up and the air of the place closes round a friend.
    return room(r, mix(whoosh(r, 0.18, 350, 1300, 0.5) * 0.5, at(lamp(r, 587.3, 0.8), 0.03) * 0.6, at(place(r, form, 0.85), 0.03), at(rim(r, 293.7, 0.85, 3.0), 0.04) * 0.4), "deck", 0.2)


@forms(ID + "_w", "cast", 0.7, 1, (1, 2, 3))
def double(r, form):
    # One of them becomes two: a note that slides apart into two notes.
    d = 0.8
    up = tone(293.7 * line(d, (0, 1), (0.08, 1), (0.4, 1.335), (d, 1.335))) * line(d, (0, 0), (0.03, 1), (d, 0))
    dn = tone(293.7 * line(d, (0, 1), (0.08, 1), (0.4, 0.749), (d, 0.749))) * line(d, (0, 0), (0.03, 1), (d, 0))
    return room(r, mix(up * 0.3, dn * 0.35, cloth(r, 0.18, 0.4) * 0.8, at(place(r, form, 0.7, 0.07, (7, 5, 4, 2)), 0.05) * 0.9, at(lamp(r, 440, 0.4), 0.02) * 0.4), "deck")


@forms(ID + "_e", "cast", 0.7, 1, (1, 2, 3))
def heat_fade(r, form):
    # They go up into the air of the place, and the place goes thin.
    thin = sweep_filter(white(r, 0.55), glide(0.55, 1100, 6200, 0.7), 1.2) * line(0.55, (0, 0), (0.05, 1), (0.55, 0))
    last = flute(r, 0.55, [(0, 440.0), (0.2, 587.3), (0.55, 622.3)], 0.6) * 0.5 if form == 3 else (bubbles(r, 0.5, 26, 1100) if form == 2 else gust(r, 0.55, 400, 1500, 0.4) * 0.7)
    return room(r, mix(cloth(r, 0.16, 0.3), thin * 0.7, at(whoosh(r, 0.42, 280, 1600, 0.3), 0.02), at(last, 0.05)), "deck", 0.2)


@forms(ID + "_r", "ult", 1.55, 1, (1, 2, 3))
def oasis(r, form):
    # Hands sweep out by 0.15 s and it is there: far wind, then the pool filling, then the gates open on the band.
    sweep = mix(thud(0.4, 120, 55, 0.1) * 0.8, whoosh(r, 0.4, 240, 1500, 0.35))
    held = mix(rim(r, 146.8, 1.7, 2.0), rim(r, 220, 1.7, 2.5) * 0.6, rim(r, 293.7, 1.6, 3.0) * 0.4)
    if form == 1:
        own = mix(gust(r, 1.7, 240, 1200, 0.25) * 1.1, sand(r, 1.2) * 0.7, at(mix(*[at(bloop(r, f, 0.1), 0.28 * i) for i, f in enumerate((900, 1150, 800))]), 0.6) * 0.5)
    elif form == 2:
        own = mix(splash(r, 0.8, 1.3), at(wash(r, 1.5, None, 260, 1900, 0.3), 0.1), at(bubbles(r, 1.3, 14, 850), 0.3))
    else:
        beat = mix(*[at(dum(r, 92, 0.4), t) for t in (0, 0.45, 0.9)], *[at(tek(r), t) * 0.5 for t in (0.225, 0.3375, 0.675, 0.7875)])
        tune = mix(*[at(pluck(r, SCALE[n], 0.6, 0.7, 0.22), 0.1125 * i) for i, n in enumerate((0, 2, 3, 4, 5, 4, 6, 7, 7))])
        own = mix(beat * 0.9, tune * 0.8, flute(r, 1.5, [(0, 587.3), (0.45, 622.3), (0.9, 554.4), (1.5, 587.3)], 0.4) * 0.35, at(cymbals(r, 2300, 0.6), 0.9) * 0.4, splash(r, 0.6, 1.0) * 0.5)
    return room(r, mix(sweep, at(own, 0.12), at(held, 0.1) * 0.6, at(lamp(r, 587.3, 1.0), 0.1) * 0.4), "cave", 0.2)


@forms(ID + "_passive_lethal_decoy", "soft", 0.8, 1, (1,))
def shimmer_saves(r, form):
    # The blow lands on nothing.
    return room(r, mix(whoosh(r, 0.2, 600, 2600, 0.4, 1.4) * 0.8, place(r, form, 0.7, 0.06, (7, 6, 4, 2)) * 0.8, at(lamp(r, 880, 0.7), 0.04) * 0.6), "deck")


@forms(ID + "_passive_decoy_feedback", "soft", 0.26, 2, (1,))
def feedback(r, _form):
    return room(r, mix(sand(r, 0.2, [(0, 1), (0.2, 0)]), bloop(r, 700, 0.1) * 0.6, lamp(r, 1174.7, 0.2) * 0.4), "tight")


@forms(ID + "_fall", "land", 2.05, 1, (1,))
def fall(r, form):
    # The pool shrinks away from their hand (0.26 to 0.85 s), one sleeve falls and then the lamp with the other, the robe
    # is empty by 1.26 s, and a leaf comes down to 1.58 s.
    dries = mix(bubbles(r, 0.6, [(0, 34), (0.6, 5)], 900, [(0, 1), (0.6, 0.2)]) * 0.8, wash(r, 0.6, [(0, 0.8), (0.6, 0)], 260, 1300, 0.2) * 0.5, sweep_filter(white(r, 0.6), glide(0.6, 900, 4200), 1.4) * bell(0.6, 0.8) * 0.4)
    set_down = mix(lamp(r, 554.4, 0.5), strike(r, "plate", 820, 0.2, 0.9, 0.2) * 0.5, cloth(r, 0.2, 0.6))
    robe = mix(thud(0.35, 125, 54, 0.09), cloth(r, 0.35, 0.8), sand(r, 0.5, [(0, 0.6), (0.1, 1), (0.5, 0)]) * 0.8)
    leaf = mix(*[at(bp(white(r, 0.1), 1400, 4200) * bell(0.1, 0.4), 0.14 * i) * 0.3 for i in range(3)])
    return room(r, mix(cloth(r, 0.3, 0.4) * 0.4, at(dries, 0.26), at(cloth(r, 0.25, 0.6), 0.9) * 0.8, at(set_down, 1.13) * 0.8, at(robe, 1.22), at(leaf, 1.28), at(pluck(r, SCALE[0], 0.4, 0.4, 0.2), 1.3) * 0.4), "deck")


@forms("skin_cues/mirage_oasis_kill", "soft", 1.2, 1, (1,))
def kill(r, _form):
    # Someone drinks from a pool that was never there.
    down = mix(*[at(pluck(r, SCALE[n], 0.6, 0.6, 0.24), 0.10 * i) for i, n in enumerate((7, 6, 5, 2, 0))])
    return room(r, mix(down, at(splash(r, 0.5, 0.8), 0.4) * 0.7, at(sand(r, 0.8, [(0, 0), (0.2, 1), (0.8, 0)]), 0.5) * 0.6, dum(r, 92, 0.4) * 0.6), "cave", 0.18)
