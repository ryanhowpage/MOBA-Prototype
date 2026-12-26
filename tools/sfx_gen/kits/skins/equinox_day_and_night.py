"""Day and Night (Equinox): a bright flute and a low flute that never overlap.
Day plays first; night starts as it stops. Only the scales let them near."""
from build import sound
from kits.skins._sky import *

ID = "skins/equinox_day_and_night_"
## Day's notes, and night's a twelfth below.
DAY = [880.0, 987.8, 1174.7, 1318.5, 1480.0]
DARK = [220.0, 247.0, 293.7, 329.6, 370.0]


def day(r, notes, step=0.07, last=0.16):
    """A quick run on the bright flute, with a glint of gold on the last note."""
    run = [at(flute(r, f, step if i < len(notes) - 1 else last, 0.3, None if i == len(notes) - 1 else [(0, 0), (0.012, 1), (step * 0.8, 0.8), (step, 0)]), step * i) for i, f in enumerate(notes)]
    return mix(*run, at(tinkle(r, notes[-1] * 2, 0.4, 0.6), step * (len(notes) - 1)) * 0.25)


def night(r, notes, step=0.11, last=0.4):
    """The low flute: slower, more breath than note."""
    return mix(*[at(flute(r, f, step if i < len(notes) - 1 else last, 0.9, [(0, 0), (0.025, 1), ((step if i < len(notes) - 1 else last) * 0.6, 0.8), (step if i < len(notes) - 1 else last, 0)]), step * i) for i, f in enumerate(notes)]) * 1.15


def stars(r, d=0.4, amp=0.3):
    return shimmer(r, d, [1760, 2349, 2637, 3520], [(0, 1), (d, 0)], 26, "glass") * amp


def stroke(r, d, lo, hi, peak=0.4):
    return whoosh(r, d, lo, hi, peak, 1.6, 0.25)


@sound(ID + "attack", "attack", 3)
def attack(r):
    k = int(r.integers(0, 4))
    return room(r, mix(stroke(r, 0.12, 900, 3800) * 0.9, strike(r, "steel", 1318, 0.2, 0.9, 0.15) * 0.4, flute(r, DAY[k], 0.09, 0.4) * 0.55, at(mix(flute(r, DARK[k], 0.2, 1.0), thump(0.14, 185, 80, 0.035) * 0.9, smack(r, 0.04, 700, 6000, 0.008) * 0.7), 0.09)), "tight")


@sound(ID + "q")
def cut_(r):
    # Gold across at once, silver back across it at 0.10 s, and its stars hang a moment longer.
    return room(r, mix(stroke(r, 0.16, 700, 4300) * 1.0, day(r, [1174.7, 1480.0], 0.05, 0.07) * 0.8, at(mix(stroke(r, 0.24, 260, 1900) * 1.2, night(r, [293.7, 220.0], 0.09, 0.4), thump(0.22, 160, 60, 0.055) * 0.8), 0.12), at(stars(r, 0.6), 0.2)), "deck", 0.18)


@sound(ID + "q_impact", "hit", 2)
def cut_hit(r):
    return room(r, mix(smack(r, 0.05, 800, 7000, 0.009), thump(0.18, 180, 70, 0.045), strike(r, "steel", 1480, 0.2, 0.9, 0.16) * 0.5, at(mix(smack(r, 0.05, 300, 3000, 0.012), flute(r, 293.7, 0.2, 1.2) * 0.6), 0.09)), "tight", longest=0.6)


@sound(ID + "q_heal", "soft")
def cut_heal(r):
    return room(r, mix(day(r, [880.0, 1174.7], 0.08, 0.14) * 0.6, at(night(r, [293.7], 0.1, 0.35), 0.22) * 0.8), "deck")


@sound(ID + "w")
def guard(r):
    # Sun and moon come round from either side: day, night, day, night, each time the other falls silent.
    turns = mix(at(day(r, [1318.5], 0.1, 0.2), 0.05), at(night(r, [329.6], 0.1, 0.22), 0.27), at(day(r, [1174.7], 0.1, 0.2), 0.51) * 0.75, at(night(r, [293.7], 0.1, 0.35), 0.73) * 0.75)
    rings = mix(*[at(stroke(r, 0.24, 400, 1800, 0.5), 0.2 * i) * (0.6 - 0.1 * i) for i in range(4)])
    return room(r, mix(stroke(r, 0.1, 900, 3000, 0.7) * 0.6, at(mix(strike(r, "steel", 1318, 0.5, 0.8, 0.3) * 0.4, thump(0.18, 170, 80, 0.045) * 0.7), 0.04), turns, rings * 0.7), "deck", 0.2)


@sound(ID + "parry", "land")
def caught(r):
    # The one time they sound together is on the blow itself.
    return room(r, mix(smack(r, 0.05, 1200, 9000, 0.007) * 1.2, strike(r, "steel", 1318.5, 0.9, 0.95, 0.6) * 0.8, strike(r, "iron", 440, 0.9, 0.8, 0.5) * 0.6, thump(0.3, 190, 60, 0.07), at(day(r, [1318.5, 1760.0], 0.05, 0.1), 0.05) * 0.7, at(night(r, [220.0], 0.1, 0.35), 0.21) * 0.7, stars(r, 0.5, 0.35)), "deck", 0.2)


@sound(ID + "e")
def step(r):
    # A run up the bright flute on the way, one long low breath as the feet land.
    return room(r, mix(thump(0.13, 170, 85, 0.035) * 0.8, stroke(r, 0.34, 420, 2900, 0.3) * 1.0, day(r, [880.0, 1174.7, 1318.5, 1760.0], 0.045, 0.09) * 0.7, at(night(r, [220.0], 0.1, 0.4), 0.24) * 0.9, at(stars(r, 0.35), 0.2)), "deck", 0.18)


@sound(ID + "r", "ult")
def scales(r):
    # The beam rises, day is set in one pan and night in the other; they answer line by line, and at the end come level on one chord.
    post = mix(thump(0.45, 130, 46, 0.12), whoosh(r, 0.35, 240, 1800, 0.6, 1.4, 0.4) * 0.7, bowl(r, 110, 1.6, 0.5) * 0.7)
    talk = mix(at(day(r, [880.0, 1174.7, 1480.0], 0.07, 0.18), 0.12), at(night(r, [370.0, 293.7], 0.14, 0.26), 0.46), at(day(r, [1480.0, 1318.5], 0.08, 0.18), 0.88) * 0.9)
    level = mix(flute(r, 1174.7, 0.95, 0.3) * 0.5, flute(r, 293.7, 0.95, 0.8) * 0.9, flute(r, 440.0, 0.95, 0.6) * 0.5, stars(r, 0.9, 0.35))
    pans = mix(at(tinkle(r, 1174.7, 0.7), 0.42) * 0.4, at(tinkle(r, 587.3, 0.8), 0.52) * 0.5)
    return cut(room(r, mix(post, talk, pans, at(level, 1.16)), "hangar", 0.2, longest=3), 2.3, 0.5)


@sound(ID + "fall", "land")
def fall(r):
    # The mask splits at 0.27 s, the swords land at 0.75, the body at 1.2 and the two halves of the mask at 1.3.
    split = mix(strike(r, "stone", 1100, 0.1, 1.0, 1.0), strike(r, "steel", 1760, 0.35, 0.9, 0.2) * 0.4)
    swords = mix(strike(r, "steel", 1318, 0.5, 0.9, 0.3), at(strike(r, "iron", 440, 0.5, 0.8, 0.3), 0.05) * 0.9)
    halves = mix(strike(r, "stone", 940, 0.12, 0.9, 1.0), at(strike(r, "stone", 760, 0.12, 0.8, 1.0), 0.05))
    return room(r, mix(at(split, 0.24) * 0.6, at(swords, 0.74) * 0.6, at(mix(thump(0.4, 125, 48, 0.1) * 1.6, cloth(r, 0.3, 1.0) * 0.7), 1.18), at(halves, 1.3) * 0.6), "deck", 0.2, longest=1.75)


@sound(ID + "death")
def split_(r):
    # Day stops as the mask splits. Night plays on alone until the fall, and then day's stars go up without it.
    return room(r, mix(day(r, [1318.5, 1174.7, 987.8], 0.09, 0.12) * 0.8, at(flute(r, line(0.8, (0, 293.7), (0.4, 293.7), (0.8, 208)), 0.8, 1.0), 0.33), at(mix(flute(r, 1174.7, 0.35, 0.5, [(0, 0), (0.05, 0.6), (0.35, 0)]), stars(r, 0.45, 0.4)), 1.56) * 0.7), "deck", 0.22, longest=2.05)
