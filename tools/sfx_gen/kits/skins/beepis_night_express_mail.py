"""Night Express Mail, Beepis's Flagship skin: paper folding, sleigh bells and a
stamp coming down. One bell and a bag of letters at first, a team in full
harness next, and at the end the bells ring like stars."""
from kits.skins._winter import *
from kits.skins._ice import carillon
from studio import *

each = forms_of("beepis_night_express_mail")


def bells(r, form, count=4, f=2350):
    """The strap on the sleigh; the comet's bells are glass."""
    if form == 3:
        return mix(jingle(r, count, 0.04, f * 1.12) * 0.7, carillon(r, [1568, 1976, 2349, 3136][:max(2, count - 1)], 0.05, 0.5, 0.3) * 0.7)
    return jingle(r, count if form == 2 else max(1, count // 2), 0.045, f)


def shot(r, form, k=1.0):
    """A letter leaves the gun: a hard soft-nosed thump, and paper in the air."""
    return mix(thud(0.3, 190 - 22 * form, 52, 0.07) * k, smack(r, 0.08, 420, 6200, 0.014) * k, at(paper(r, 0.12, 1.2), 0.012) * 0.8, whoosh(r, 0.28, 300, 1700, 0.2, 1.0, 0.4) * 0.6)


@each("attack", 0.30, "attack", 2)
def attack(r, form):
    return room(r, mix(shot(r, form, 0.9), at(bells(r, form, 2), 0.03) * 0.35), "deck")


@each("q", 0.62)
def rail_spike(r, form):
    # Folded in a blink, sent at 0.05 s.
    return room(r, mix(paper(r, 0.06, 1.3) * 0.8, at(shot(r, form, 1.2), 0.05), at(bells(r, form, 5), 0.09) * 0.7, at(whoosh(r, 0.4, 260, 1500, 0.3) * 0.7, 0.06)), "deck")


@each("q_impact", 0.42, "hit")
def rail_spike_hit(r, form):
    # The envelope bursts.
    return room(r, mix(smack(r, 0.09, 350, 7000, 0.016), thud(0.26, 170, 58, 0.06), at(letters(r, 3 + form, 0.035), 0.02) * 0.9, at(bells(r, form, 3, 2700), 0.03) * 0.5), "deck")


@each("w", 0.68)
def thruster_burst(r, form):
    # The sleigh jumps: burners, wings of paper and the whole harness.
    d = 0.6
    beats = mix(*[at(cloth(r, 0.12, 0.4), 0.09 * i) * (0.9 - 0.12 * i) for i in range(3 + form)])
    return room(r, mix(ignite(r, 0.25, 0.7) * 0.7, whoosh(r, d, 160, 1300, 0.35), beats, bells(r, form, 7) * 0.9, at(letters(r, 2 + form, 0.07), 0.12) * 0.5), "deck")


@each("e", 0.78)
def charged_slug(r, form):
    # The stamp comes down at 0.17 s, and the letter is ready.
    ready = mix(*[at(glass_note(r, f), 0.07 * i) for i, f in enumerate([784, 988, 1175, 1568][:1 + form])])
    return room(r, mix(paper(r, 0.13, 1.2), at(mix(stamp(r, 0.9 + 0.2 * form), bells(r, form, 3) * 0.35), 0.17) * 1.4, at(ready, 0.32) * 0.6), "deck")


def glass_note(r, f):
    return strike(r, "glass", f, 0.4, 0.5, 0.8)


@each("r", 1.15, "ult", 1, (2, 3))
def long_haul(r, form):
    # The big parcel goes at 0.1 s, and the bells follow it up into the dark.
    away = mix(*[at(bells(r, form, 5, 2100 * 1.1 ** i), 0.16 + 0.17 * i) * (0.85 - 0.18 * i) for i in range(4)])
    return room(r, mix(stamp(r, 1.3), at(mix(shot(r, form, 1.5), burst(r, 0.7, 110, 36, 0.18)), 0.1), at(whoosh(r, 0.9, 180, 1900, 0.3), 0.1), away * 0.8, at(letters(r, 6, 0.08), 0.2) * 0.5), "hangar", 0.17)


@each("r_impact", 0.55, "hit", 1, (2, 3))
def long_haul_hit(r, form):
    return room(r, mix(burst(r, 0.5, 128, 42, 0.13), smack(r, 0.1, 350, 7000, 0.018), at(letters(r, 8, 0.03), 0.03), at(bells(r, form, 5, 2700), 0.05) * 0.6), "deck")


@each("passive_double_shot", 0.24, "soft")
def bell_ready(r, form):
    return room(r, mix(bells(r, form, 2 + form, 2600), paper(r, 0.08) * 0.4), "tight")


@each("passive_double_shot_fire", 0.24, "soft")
def second_letter(r, form):
    return room(r, mix(shot(r, form, 0.6), at(bells(r, form, 1, 2900), 0.02) * 0.4), "tight")


@each("fall", 1.75, "land", 1, (1,))
def fall(r, form):
    # The engine coughs twice and quits at 0.38 s. Belly down at 0.69 s, a bounce at 0.93 s, a skid to
    # 1.14 s. Three letters go up at 0.72, 0.88 and 1.06 s and come down at 1.23, 1.39 and 1.57 s.
    cough = mix(*[at(mix(thud(0.12, 150 - 18 * i, 70, 0.03), cut(bp(pink(r, 0.12), 250, 1600), 0.1) * 0.8), t) * (1.0 - 0.15 * i) for i, t in enumerate((0.0, 0.07, 0.19, 0.27))])
    belly = mix(thud(0.4, 120, 46, 0.1), strike(r, "plate", 230, 0.4, 0.6, 0.4) * 0.6)
    skid = cut(bp(pink(r, 0.24), 300, 2200), 0.24) * line(0.24, (0, 0.9), (0.24, 0))
    up = mix(*[at(paper(r, 0.12, 1.2), t) for t in (0.72, 0.88, 1.06)])
    down = mix(*[at(mix(paper(r, 0.07, 0.8), thud(0.08, 260, 150, 0.02) * 0.25), t) for t in (1.23, 1.39, 1.57)])
    return room(r, mix(cough * 0.7, at(whoosh(r, 0.36, 900, 160, 0.7) * 0.8, 0.33), at(belly, 0.69), at(mix(thud(0.2, 140, 60, 0.05) * 0.6, skid, jingle(r, 5, 0.04) * 0.5), 0.93), up * 0.9, down * 0.8), "deck")


@each("death", 0.95, "land", 1, (1,))
def death(r, form):
    # The harness is shaken with each cough of the engine, and the last bell rings alone as he drops.
    return room(r, mix(*[at(jingle(r, 5 - i, 0.05, 2300 * 0.93 ** i), t) * (0.9 - 0.15 * i) for i, t in enumerate((0.0, 0.19, 0.38, 0.69))]), "hangar", 0.2)
