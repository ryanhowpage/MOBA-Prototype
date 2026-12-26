"""Hammer Of Stars (Rivet): a hammer on steel, a rune that hums and a sun being
struck. The runes come in with the second form, the sun with the third."""
from kits.skins._engines import *

each = forms_of("skins/rivet_hammer_of_stars")

SIZE = {1: 0.75, 2: 1.05, 3: 1.45}
NOTE = {1: 587, 2: 494, 3: 392}


def rune(r, d, f=196.0, amp=None):
    """A cut sign humming: two close low voices and the glassy edge of them."""
    x = tone(np.full(n_of(d), f)) + tone(np.full(n_of(d), f * 1.012)) + 0.6 * tone(np.full(n_of(d), f * 1.5)) + 0.4 * tone(np.full(n_of(d), f * 3.01)) * slow(r, d, 12, 0.2, 1.0) + 0.2 * tone(np.full(n_of(d), f * 5.02)) * slow(r, d, 17, 0.0, 1.0)
    return x * line(d, *(amp or [(0, 0), (d * 0.25, 1), (d * 0.6, 0.7), (d, 0)])) * 0.3


def blow(r, form, d=0.5):
    """The hammer: steel in every form, a hum on it in the second, a sun in the third."""
    parts = [anvil(r, NOTE[form], d, SIZE[form])]
    if form >= 2:
        parts.append(rune(r, d, 196, [(0, 1), (d, 0)]) * 0.7)
    if form == 3:
        parts.append(star(r, d, 523) * 0.6)
    return mix(*parts)


@each("attack", "attack", 2)
def attack(r, form):
    return room(r, mix(whoosh(r, 0.17, 140, 640, 0.8, 1.0, 0.7) * 0.65, at(blow(r, form, 0.32), 0.035)), "deck")


@each("q")
def slam(r, form):
    # The hammer lands at 0.085 s and bounces, blow after blow, each a little lighter.
    pump = mix(*[at(blow(r, form if i == 0 else min(form, 2), 0.4 if i == 0 else 0.22), 0.085 + 0.09 * i) * (1.0 - 0.17 * i) for i in range(4)])
    return room(r, mix(whoosh(r, 0.1, 200, 900, 0.8) * 0.6, pump), "deck")


@each("q_impact", "hit", 1, (1, 3))
def slam_hit(r, form):
    return room(r, mix(blow(r, form, 0.42), strike(r, "plate", 235, 0.4, 0.8, 0.5) * 0.6, at(shards(r, 0.25, None, 3000, None, 0.5, "steel"), 0.04) * 0.4), "deck")


@each("w")
def charge(r, form):
    # The hammer goes ahead and pulls him after it from 0.08 s.
    run = mix(*[at(mix(strike(r, "plate", 215 + 25 * i, 0.16, 0.6, 0.4) * 0.6, thud(0.12, 150, 62, 0.035)), 0.07 + 0.075 * i) for i in range(3)])
    hum = at(rune(r, 0.45, 147, [(0, 0), (0.1, 1), (0.45, 0)]) * tone(9.0, 0.45) ** 2, 0.02) if form >= 2 else np.zeros(1)
    return room(r, mix(whoosh(r, 0.45, 120, 720, 0.4, 0.9, 1.0 + 0.1 * form) * 1.0, run, hum * 1.2, at(fire(r, 0.4, 0.7, [(0, 0), (0.08, 1), (0.4, 0)]), 0.05) * (0.7 if form == 3 else 0.0)), "deck")


@each("w_land", "land", 1, (1, 3))
def charge_land(r, form):
    return room(r, mix(blow(r, form, 0.45), thud(0.4, 145, 44, 0.12), strike(r, "plate", 160 / SIZE[form] ** 0.3, 0.45, 0.6, 0.6) * 0.8, at(rubble(r, 0.35, 520), 0.03) * 0.4), "deck")


@each("e")
def overtime(r, form):
    # The hammer goes up, and the signs on it wake one after the other, each a step higher.
    d = 0.75
    notes = (196.0, 247.0, 294.0, 392.0)[:1 + form]
    wake = mix(*[at(mix(rune(r, d - 0.1 * i, f, [(0, 0), (0.05, 1), (0.4, 0.7), (d - 0.1 * i, 0)]), strike(r, "steel", f * 4, 0.25, 0.7, 0.2) * 0.35), 0.03 + 0.09 * i) for i, f in enumerate(notes)])
    return room(r, mix(anvil(r, NOTE[form], 0.35, SIZE[form]) * 0.8, wake * 1.3, at(star(r, 0.6, 523), 0.3) * (0.8 if form == 3 else 0.0)), "deck")


@each("r", "ult", 1, (2, 3))
def leap(r, form):
    # The hammer swings round its handle, faster, and he is off after the first stroke at 0.15 s.
    d = 0.75
    turns = mix(*[at(whoosh(r, 0.2, 140, 700 + 180 * i, 0.5, 1.0, 0.9), 0.0 + 0.14 * i) * (0.8 + 0.12 * i) for i in range(4)])
    return room(r, mix(turns, at(blow(r, form, 0.4), 0.15) * 0.9, at(rune(r, d - 0.1, 220, [(0, 0), (d - 0.2, 1), (d - 0.1, 0)]), 0.1) * 1.2, at(suck(r, 0.45, 160, 1500), 0.2) * 0.6), "hangar", 0.14)


@each("r_land", "ult_land", 1, (2, 3))
def star_struck(r, form):
    # He strikes the sun twice, 0.06 s and 0.33 s in, and the second blow rings on.
    hit = lambda d: mix(anvil(r, NOTE[form], d, 1.5), star(r, d, 440 if form == 2 else 349, 1.0 + 0.3 * (form - 2)) * (0.6 if form == 2 else 1.1), rock(r, 1.3) * 0.5)
    return room(r, mix(at(mix(burst(r, 0.7, 118, 34, 0.18), hit(0.5)), 0.06) * 0.8, at(mix(burst(r, 0.95, 112, 32, 0.24), hit(1.1)), 0.33) * 1.05, at(rune(r, 0.9, 147, [(0, 1), (0.9, 0)]), 0.34) * 0.7, at(rubble(r, 0.6, 480), 0.36) * 0.4), "hangar", 0.16)


@each("passive", "soft", 1, (1, 3))
def third_blow(r, form):
    # Every third blow the sign answers.
    return room(r, mix(anvil(r, NOTE[form] * 1.5, 0.3, 0.6) * 0.8, rune(r, 0.4, 294, [(0, 0), (0.04, 1), (0.4, 0)]) * (0.5 + 0.3 * form)), "tight")


@each("fall", "land", 1, (2,))
def fall(r, form):
    # The hammer lands on its head at 0.37 s, his knees at 0.82 s; he pulls at the handle at 0.97 s, it
    # doesn't move, and he slides down along it from 1.12 to 1.54 s while the hum runs out.
    hum = rune(r, 1.15, 247, [(0, 1), (0.5, 0.6), (1.15, 0)])
    knees = mix(strike(r, "plate", 230, 0.25, 0.6, 0.4), thud(0.22, 140, 56, 0.055) * 0.8, cloth(r, 0.2, 1.0) * 0.5)
    pull = groan(r, 0.26, glide(0.26, 120, 185), 0.5, [(0, 0), (0.12, 1), (0.26, 0)], (260, 620, 1300))
    slide = sweep_filter(white(r, 0.42), glide(0.42, 2100, 900), 2.0) * bell(0.42, 0.4) * 0.5
    return room(r, mix(whoosh(r, 0.36, 120, 520, 0.85) * 0.5, at(mix(blow(r, form, 0.7), rock(r, 0.7, 230) * 0.4), 0.36) * 1.1, at(hum, 0.37) * 0.9, at(knees, 0.8) * 0.8, at(pull, 0.88) * 0.6,
                       at(slide, 1.12), at(mix(cloth(r, 0.2, 1.0), thud(0.2, 130, 60, 0.05) * 0.6, strike(r, "plate", 190, 0.2, 0.5, 0.3) * 0.4), 1.5) * 0.8), "deck")


@sound("skin_cues/rivet_hammer_of_stars_kill", "soft")
def kill(r):
    # The sun, struck once.
    return room(r, mix(anvil(r, 587, 0.4, 0.8) * 0.7, star(r, 0.75, 523) * 1.0), "deck", 0.12)
