"""Twin Oracles (Ansible): two voices humming the same note, and bronze bowls
that ring each other. The first bowl asks, the second one answers."""
from build import sound
from kits.skins._sky import *

ID = "skins/ansible_twin_oracles_"
## The note both of them hum, its fifth and its octave.
HUM, FIFTH, HIGH = 220.0, 329.6, 440.0


def hum(r, d, f=HUM, amp=None, open_="oo"):
    """Two people on one note, never quite together."""
    a = amp or [(0, 0), (0.06, 1), (d * 0.6, 0.75), (d, 0)]
    return mix(voice(r, d, (f, f * 2), "oo", open_, a) * 0.8, at(voice(r, d - 0.03, (f * 1.007, f * 1.5), "oo", open_, None), 0.03) * 0.7)


def leap(r, d=0.16, up=True):
    """Light going from one bowl to the other."""
    lo, hi = (700, 2300) if up else (2300, 700)
    return mix(tone(line(d, (0, lo), (d * 0.5, 2600), (d, hi))) * bell(d, 0.5, 1.4) * 0.16, whoosh(r, d, 1200, 4500, 0.5, 2.0, 0.1) * 0.35)


@sound(ID + "attack", "attack", 3)
def attack(r):
    f = r.choice([HIGH, 493.9, 587.3])
    return room(r, mix(bowl(r, f, 0.42, 0.6), at(bowl(r, f * 1.5, 0.34, 0.5), 0.06) * 0.6, leap(r, 0.12) * 0.8, thump(0.11, 220, 110, 0.03) * 0.6), "tight")


@sound(ID + "hit", "hit", 2)
def attack_hit(r):
    return room(r, mix(bowl(r, HIGH, 0.25, 0.8), thump(0.14, 200, 80, 0.04), smack(r, 0.04, 700, 5000, 0.008) * 0.6), "tight")


@sound(ID + "q")
def word(r):
    # The second mask says it out loud, and the word skips away over the deck.
    said = voice(r, 0.42, (HIGH, HIGH * 1.007, FIFTH * 2), "oo", "ah", [(0, 0), (0.025, 1), (0.2, 0.6), (0.42, 0)])
    skips = mix(*[at(mix(leap(r, 0.12), bowl(r, 880 * 1.122 ** i, 0.28, 0.5) * 0.5), 0.10 + 0.10 * i) * (0.9 - 0.16 * i) for i in range(4)])
    return room(r, mix(said * 1.1, bowl(r, HUM, 0.9, 0.7) * 0.8, skips * 0.8, thump(0.14, 220, 100, 0.035) * 0.6), "cave", 0.24, longest=1.1)


@sound(ID + "q_impact", "hit", 2)
def seen(r):
    # The first mask opens its eyes: two bowls, one over the other, and a breath in.
    return room(r, mix(thump(0.15, 190, 80, 0.04) * 0.9, bowl(r, 659.3, 0.45, 0.8), at(bowl(r, 987.8, 0.45, 0.8), 0.08), at(voice(r, 0.3, (987.8,), "ah", "oo", None), 0.05) * 0.35), "cave", 0.18, longest=0.6)


@sound(ID + "w")
def shield(r):
    # The light goes over them again and again until there is no gap left: six leaps, then one held hum.
    arcs = mix(*[at(leap(r, 0.17, i % 2 == 0), 0.05 * i) * (0.6 + 0.07 * i) for i in range(6)])
    return room(r, mix(bowl(r, HUM, 1.1, 0.5), at(bowl(r, FIFTH, 1.0, 0.5), 0.09) * 0.9, arcs, at(hum(r, 1.0), 0.12) * 0.7), "cave", 0.2, longest=1.15)


@sound(ID + "e")
def trade(r):
    # The bowls pass each other: one note slides up while the other slides down, and they arrive together at 0.42 s.
    d = 0.46
    a = bell(d, 0.7, 0.8)
    pass_ = (tone(glide(d, HUM, HIGH)) + tone(glide(d, HIGH, HUM)) + 0.3 * tone(glide(d, HUM * 2.7, HIGH * 2.7))) * a * 0.32
    land = mix(bowl(r, HUM, 0.8, 0.7), bowl(r, HIGH, 0.8, 0.7) * 0.8, thump(0.16, 180, 80, 0.045) * 0.7)
    return room(r, mix(leap(r, 0.2), pass_, whoosh(r, 0.42, 300, 2200, 0.7, 1.3, 0.4) * 0.6, at(land, 0.40)), "deck", 0.22)


@sound(ID + "r", "ult")
def both(r):
    # Both bowls together, then they answer each other faster and faster under one long note from the two of them.
    calls = mix(*[at(bowl(r, HIGH if i % 2 == 0 else 659.3, 0.6, 0.7), t) * (0.85 - 0.05 * i) for i, t in enumerate((0.0, 0.18, 0.34, 0.48, 0.60, 0.70, 0.79))])
    leaps = mix(*[at(leap(r, 0.14, i % 2 == 0), 0.09 * i) for i in range(9)])
    return cut(room(r, mix(bowl(r, 110, 2.2, 0.8) * 1.1, calls, leaps * 0.6, at(hum(r, 1.9, HUM, [(0, 0), (0.25, 1), (1.2, 0.8), (1.9, 0)], "ah"), 0.1) * 1.1, thump(0.35, 120, 50, 0.09) * 0.7), "cave", 0.25, longest=3), 2.5, 0.6)


@sound(ID + "passive_paired", "soft")
def paired(r):
    return room(r, mix(bowl(r, HIGH, 0.5, 0.4), at(bowl(r, 659.3, 0.5, 0.4), 0.10) * 0.8, leap(r, 0.16) * 0.6), "deck", 0.18)


def face(r, size=1.0):
    """A porcelain mask on the deck."""
    return mix(strike(r, "stone", 820 / size, 0.14, 0.9, 1.2), strike(r, "bell", 1240 / size, 0.22, 0.6, 0.12) * 0.35, thump(0.12, 200, 90, 0.03) * 0.6)


@sound(ID + "fall", "land")
def fall(r):
    # The first mask lands at 0.45 s, the bowls tip out by 0.7, she kneels at 0.77 and goes down after the second at 1.3.
    bowls = mix(*[at(mix(bowl(r, f, 0.4, 0.9), smack(r, 0.03, 500, 4000, 0.006) * 0.4), t) * a for f, t, a in ((520, 0.54, 0.6), (466, 0.66, 0.6), (540, 0.80, 0.3))])
    down = mix(thump(0.36, 130, 50, 0.09) * 1.7, cloth(r, 0.28, 0.9) * 0.6, face(r, 1.1) * 0.8)
    return room(r, mix(at(face(r), 0.45) * 0.9, bowls, at(mix(cloth(r, 0.25, 0.7), thump(0.2, 140, 62, 0.05)), 0.75) * 0.7, at(down, 1.28)), "deck", 0.2, longest=1.75)


@sound(ID + "death")
def knew(r):
    # One voice slides away with its mask, the other holds on; after the body goes it says one more word.
    slide = voice(r, 0.5, (glide(0.5, HIGH, 262), glide(0.5, HIGH, 247)), "ah", "oo", [(0, 0), (0.04, 1), (0.5, 0)])
    return room(r, mix(slide, at(hum(r, 0.8, HUM, [(0, 0), (0.15, 0.8), (0.8, 0)]), 0.42) * 0.7, at(mix(voice(r, 0.4, (FIFTH, FIFTH * 2), "oo", "ah", [(0, 0), (0.03, 1), (0.4, 0)]), bowl(r, FIFTH, 0.45, 0.4) * 0.7), 1.52) * 0.9), "cave", 0.2, longest=1.95)
