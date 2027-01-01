"""Siren Song (Cadence): a harp and a wordless voice, over water."""
from build import sound
from kits.skins._sea import *
from studio import *

# D major with the sixth and ninth: open, and always a little sad.
SEA = [146.8, 220.0, 293.7, 370.0, 440.0, 493.9, 587.3, 659.3, 740.0, 880.0]


@sound("skins/cadence_siren_song_attack", "attack", 3)
def attack(r):
    k = int(r.integers(4, 8))
    return room(r, mix(harp(r, SEA[k], 0.45, 0.9), at(harp(r, SEA[k + 2], 0.4, 0.8), 0.03) * 0.6, bloop(r, SEA[k] * 1.5, 0.08) * 0.35, thump(0.1, 210, 110, 0.03) * 0.6), "tight")


@sound("skins/cadence_siren_song_q")
def note(r):
    # Three strings, one sung note, and the note swims away with small beats of its tail.
    swim = mix(*[at(whoosh(r, 0.11, 700, 1900, 0.5, 1.6, 0.2), 0.08 + 0.085 * i) * (0.6 - 0.09 * i) for i in range(5)])
    sung = voice(r, 0.6, (587.3, 1174.7), "oo", "ah", [(0, 0), (0.04, 1), (0.25, 0.6), (0.6, 0)])
    return room(r, mix(gliss(r, [293.7, 440.0, 587.3], 0.016, 0.9, 0.8), at(sung, 0.03) * 0.9, swim * 0.7, at(bubbles(r, 0.4, 22, 1000, [(0, 1), (0.4, 0.2)]), 0.06) * 0.5, at(thump(0.16, 190, 90, 0.05), 0.03) * 0.6), "deck", 0.22)


@sound("skins/cadence_siren_song_q_impact", "hit", 2)
def note_hit(r):
    return room(r, mix(harp(r, 880.0, 0.5, 1.0), at(harp(r, 1174.7, 0.4, 0.8), 0.045) * 0.6, splash(r, 0.35, 0.6) * 0.8), "tight", 0.16)


@sound("skins/cadence_siren_song_w")
def current(r):
    # A run up the strings, and the water starts to turn: it comes round three times, quicker each time.
    turns = mix(*[at(wash(r, w, None, 320, 1700, 0.5), t) * a for t, w, a in ((0.0, 0.42, 1.0), (0.3, 0.36, 0.85), (0.55, 0.5, 0.75))])
    return room(r, mix(gliss(r, SEA[2:9], 0.045, 0.9, 0.7), at(voice(r, 0.9, (440.0, 659.3), "oo", "ah"), 0.1) * 0.5, turns * 0.7, bubbles(r, 0.95, 20, 850, [(0, 0.5), (0.4, 1), (0.95, 0.1)]) * 0.5, thump(0.18, 170, 70, 0.05) * 0.6), "deck", 0.2)


@sound("skins/cadence_siren_song_e")
def breaker(r):
    # The wave rears at once, curls with a low roar and rolls off down the lane; the voice bends flat under it.
    d = 1.15
    wave = wash(r, d, [(0, 0), (0.09, 1), (0.45, 0.75), (d, 0)], 240, 2300, 0.2)
    curl = boom(r, 0.7, 120, 48, 0.2) * 0.8
    bend = voice(r, 0.7, (line(0.7, (0, 587.3), (0.25, 554.4), (0.7, 415.3)), line(0.7, (0, 880), (0.25, 830.6), (0.7, 622.3))), "ah", "oo", [(0, 0), (0.04, 1), (0.4, 0.5), (0.7, 0)])
    return room(r, mix(gliss(r, [440.0, 370.0, 293.7], 0.012, 0.35, 0.9) * 0.6, wave * 1.1, at(curl, 0.03), bend * 0.6), "deck", 0.18)


@sound("skins/cadence_siren_song_e_impact", "hit", 2)
def under_it(r):
    # The water closes over them: a splash, and then everything is dull.
    d = 0.34
    drowned = under(sing_out(r, d), 700) * line(d, (0, 1), (d, 0))
    return room(r, mix(splash(r, 0.4, 1.0), at(drowned, 0.03) * 0.8), "tight", 0.1)


def sing_out(r, d):
    return voice(r, d, (glide(d, 440, 260), glide(d, 466, 280)), "eh", "oo", [(0, 1), (d, 0.2)])


@sound("skins/cadence_siren_song_r", "ult")
def tide_pools(r):
    # The harp from bottom to top, then she sings: two long notes everyone in reach hears, with fish leaping under them.
    d = 2.5
    first = voice(r, 1.2, (440.0, 587.3, 880.0), "oo", "ah", [(0, 0), (0.12, 1), (0.8, 0.8), (1.2, 0)])
    second = voice(r, 1.5, (493.9, 740.0, 987.8), "ah", "oo", [(0, 0), (0.15, 1), (0.8, 0.6), (1.5, 0)])
    low = swell(r, d, [73.4, 146.8, 220.0], [(0, 0), (0.3, 1), (1.4, 0.6), (d, 0)], 700)
    leaps = mix(*[at(splash(r, 0.35, 0.55), 0.62 + 0.2 * i) * (0.42 - 0.05 * i) for i in range(4)])
    return cut(room(r, mix(gliss(r, SEA, 0.032, 1.8, 0.7), at(first, 0.16) * 1.0, at(second, 0.95) * 0.95, low * 0.7, at(wash(r, 1.3, None, 260, 1900, 0.3), 0.1) * 0.6, leaps,
                           at(gliss(r, [587.3, 740.0, 880.0, 1174.7], 0.05, 1.3, 0.6), 1.0) * 0.6), "cave", 0.26), 2.95, 0.7)


@sound("skins/cadence_siren_song_fall", "land")
def fall(r):
    # The song slides down, she lands at 1.05 s in shallow water, the harp knocks down beside her.
    slide = voice(r, 0.95, (glide(0.95, 587.3, 220), glide(0.95, 440, 185)), "ah", "oo", [(0, 0), (0.05, 1), (0.6, 0.6), (0.95, 0)])
    down = mix(splash(r, 0.7, 1.4), thump(0.38, 135, 52, 0.1) * 1.1, cloth(r, 0.25, 0.7) * 0.5)
    lyre = mix(strike(r, "wood", 190, 0.4, 0.8, 2.2), gliss(r, [146.8, 208, 277, 311], 0.006, 0.8, 0.9) * 0.5)
    return room(r, mix(slide * 0.8, at(down, 1.02) * 1.1, at(lyre, 1.17) * 0.8), "deck", 0.2)


@sound("skins/cadence_siren_song_death")
def ends(r):
    # Foam running out, and one last harp string.
    foam = hp(wash(r, 1.2, [(0, 0), (0.15, 0.8), (1.2, 0)], 500, 2600, 0.2), 500)
    return room(r, mix(voice(r, 0.7, (440.0, 523.3), "ah", "oo", [(0, 0), (0.03, 1), (0.7, 0)]) * 0.8, foam * 0.5, at(harp(r, 587.3, 0.95, 0.6), 0.55)), "deck", 0.24)
