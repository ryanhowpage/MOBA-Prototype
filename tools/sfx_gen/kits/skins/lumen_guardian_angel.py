"""Guardian Angel, Lumen's Flagship skin: a music box in its first form, a small
choir in its second, bells over both in its third. All of it in D."""
from kits.skins._winter import *
from studio import *

each = forms_of("lumen_guardian_angel")

LOW = (293.7, 370.0, 440.0)
HIGH = (587.3, 740.0, 880.0, 1174.7, 1480.0)


def sings(r, form, notes, d, gap=0.07):
    """The same few notes in the voice of each form."""
    box = music_box(r, notes, gap, 0.8)
    if form == 1:
        return box
    sung = choir(r, d, [f * 0.5 for f in notes[:3]], [(0, 0), (min(0.12, d * 0.3), 1), (d * 0.6, 0.8), (d, 0)], 0.2)
    if form == 2:
        return mix(sung * 0.9, box * 0.45)
    ring = mix(*[at(church_bell(r, f, 1.2, 0.3), gap * i) for i, f in enumerate(notes[:3])])
    return mix(sung * 0.8, ring * 0.8, box * 0.25)


@each("attack", 0.32, "attack", 2)
def attack(r, form):
    f = r.choice([880.0, 987.8, 1174.7])
    return room(r, mix(feather(r, 0.16), sings(r, form, [f], 0.3) * 0.7, smack(r, 0.03, 900, 5000, 0.006) * 0.3), "deck")


@each("q", 0.62)
def glint(r, form):
    # A feather thrown like a dart at 0.05 s.
    return room(r, mix(at(mix(feather(r, 0.3) * 1.3, whoosh(r, 0.35, 300, 1500, 0.3, 1.0, 0.4) * 0.6), 0.05), sings(r, form, HIGH[1:4], 0.55, 0.045)), "deck", 0.16)


@each("q_impact", 0.42, "hit")
def glint_hit(r, form):
    return room(r, mix(smack(r, 0.06, 600, 6500, 0.011) * 0.8, thud(0.2, 190, 80, 0.05) * 0.7, sings(r, form, (1480.0, 1174.7), 0.4, 0.03), feather(r, 0.2) * 0.5), "deck")


@each("w", 0.80)
def mend(r, form):
    # Up the chord, and home.
    return room(r, mix(sings(r, form, HIGH[:4], 0.75, 0.085), wings_beat(r, 0.4, 0.8) * 0.4), "deck", 0.2)


@each("e", 0.90)
def halo(r, form):
    # The halo comes down (0.3 s) and the wings close round it.
    down = tone(glide(0.3, 1174.7, 587.3)) * bell(0.3, 0.6, 1.5) * 0.12
    shut = mix(wings_beat(r, 0.4, 1.0 + 0.2 * form) * 0.8, sings(r, form, LOW, 0.6, 0.02))
    return room(r, mix(down, at(shut, 0.26), at(thud(0.3, 130, 60, 0.08) * 0.5, 0.3)), "deck", 0.2)


@each("r", 1.55, "ult", 1, (2, 3))
def reboot(r, form):
    # Every wing opens at once (0.1 s), and the whole choir comes in under it.
    d = 1.5
    chord = [146.8, 220.0, 293.7, 370.0, 440.0] + ([587.3] if form == 3 else [])
    sung = choir(r, d, chord, [(0, 0), (0.18, 1), (0.8, 0.9), (d, 0)], 0.0, 0.6)
    tops = music_box(r, (587.3, 740.0, 880.0, 1174.7, 1480.0, 1760.0), 0.09, 0.8)
    toll = mix(church_bell(r, 146.8, 1.5, 0.6), at(church_bell(r, 220.0, 1.2, 0.4), 0.35) * 0.7, at(church_bell(r, 293.7, 1.0, 0.4), 0.7) * 0.6) if form == 3 else church_bell(r, 293.7, 1.0, 0.3) * 0.4
    return room(r, mix(wings_beat(r, 0.5, 1.5) * 1.1, at(mix(sung, toll, tops * 0.6), 0.08), at(burst(r, 0.7, 90, 38, 0.2) * 0.5, 0.1)), "hangar", 0.24)


@each("fall", 1.75, "land", 1, (1,))
def fall(r, form):
    # The wings fold one by one to 0.86 s, the body folds flat from 0.64 to 1.14 s, the paper angel is
    # set down at 1.17 s, and one wing lifts and drops again (1.22 to 1.55 s).
    folds = mix(*[at(mix(paper(r, 0.16), feather(r, 0.2) * 0.6), 0.02 + 0.2 * i) * (0.6 + 0.08 * i) for i in range(4)])
    flat = mix(paper(r, 0.5, 0.8), cloth(r, 0.4, 0.6) * 0.5) * 0.8
    down = mix(thud(0.22, 130, 62, 0.05) * 0.7, paper(r, 0.08, 1.3))
    wing = mix(feather(r, 0.18) * 0.7, at(paper(r, 0.1, 0.7), 0.21) * 0.7, music_box(r, (587.3,), 0.1, 0.5) * 0.55)
    return room(r, mix(folds, at(flat, 0.64), at(down, 1.17), at(wing, 1.26)), "deck", 0.2)


@each("death", 1.20, "land", 1, (1,))
def death(r, form):
    # The drum of the music box runs down, and the last note falls as the paper angel is set down.
    notes = mix(*[at(music_box(r, (f,), 0.1, 0.6), t) * (0.95 - 0.1 * i) for i, (f, t) in enumerate(((880.0, 0.0), (740.0, 0.14), (659.3, 0.33), (587.3, 0.58), (440.0, 0.88)))])
    return room(r, mix(notes, choir(r, 1.1, (293.7, 440.0), [(0, 0), (0.15, 0.6), (1.1, 0)], 0.8) * 0.6), "hangar", 0.24)
