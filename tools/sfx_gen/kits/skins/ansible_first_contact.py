"""First Contact, Ansible's Flagship skin: a radio hisses, and something
answers in a tone no radio makes. One voice, then two, then all of them.

A plain name is the first form's, _2 and _3 the later ones; Quantum Pair
comes at level 6, so its plain name is the second form's."""
from kits.skins._signals import *

each = forms("ansible_first_contact")
NOTE = {1: 494.0, 2: 440.0, 3: 392.0}
VOICES = {1: 1, 2: 2, 3: 4}


def sign(r, form, f, d=0.4):
    """One letter lit: a dull glass ring with an odd tone inside it."""
    return mix(strike(r, "glass", f * 1.12, d, 0.3, 0.25, 0.01) * 0.5, fm(np.full(n_of(d), f), 1.414, 1.4) * decay(d, d * 0.25, 0.006) * 0.5, strike(r, "stone", f * 0.45, 0.12, 0.6, 1.2) * 0.35 * (form - 0.5))


@each("attack", "attack", 2)
def attack(r, form):
    # A breath of static and one syllable back.
    d = 0.24 + 0.03 * form
    return room(r, mix(hiss(r, 0.07) * 0.7, at(answer(r, d, NOTE[form] * r.choice([1.0, 1.189, 1.335]), min(form, 2), [(0, 0), (0.02, 1), (d, 0)]), 0.015) * 1.2, thump(0.13, 220, 95, 0.032) * 0.7, smack(r, 0.03, 800, 5000, 0.005) * 0.5), "tight")


@each("q")
def ping(r, form):
    # The hiss opens, then the call goes out and slides as it leaves.
    d = 0.75 + 0.08 * form
    call = answer(r, d, NOTE[form] * 1.5, VOICES[form], [(0, 0), (0.02, 1), (0.2, 0.55), (d, 0)])
    return cut(room(r, mix(hiss(r, 0.22) * 0.8, call * 1.3, sign(r, form, NOTE[form], 0.5), whoosh(r, 0.3, 400, 2400, 0.25, 1.6, 0.3) * 0.6, thump(0.16, 230, 100, 0.04) * 0.7), "cave", 0.22 + 0.04 * form), 0.95 + 0.08 * form, 0.4)


@each("q_impact", "hit", 2, (1,))
def ping_found(r, form):
    # Someone is there: the answer, from very close.
    return cut(room(r, mix(thump(0.16, 190, 78, 0.04), sign(r, form, NOTE[form] * r.choice([1.335, 1.5]), 0.3), at(answer(r, 0.28, NOTE[form] * 2, min(form, 2), [(0, 0), (0.02, 1), (0.28, 0)]), 0.05), smack(r, 0.03, 900, 6000, 0.006) * 0.5), "tight"), 0.42, 0.15)


@each("w", "cast", 1, (1, 3))
def shields(r, form):
    # Letters slide together and close into two shells at 0.2 s.
    slide = whoosh(r, 0.24, 350, 1700, 0.85, 1.8, 0.2)
    row = mix(*[at(sign(r, form, NOTE[form] * q, 0.45), 0.03 * i) * 0.6 for i, q in enumerate((0.75, 1.0, 1.335, 1.5, 2.0)[:2 + form])])
    lock = mix(strike(r, "glass", NOTE[form] * 0.9, 0.7, 0.45, 0.4, 0.01), thud(0.2, 170, 80, 0.05) * 0.8, strike(r, "stone", 240 - 30 * form, 0.2, 0.8, 1.3) * 0.7)
    return cut(room(r, mix(hiss(r, 0.2, [(0, 0.3), (0.18, 0.9), (0.2, 0)]) * 0.6, slide, row * 0.7, at(lock, 0.2), at(lock, 0.29) * 0.6, at(answer(r, 0.7, NOTE[form] * 0.75, VOICES[form]), 0.2) * 0.8), "cave", 0.18), 1.05 + 0.06 * form, 0.4)


@each("e", "cast", 1, (1, 3))
def swap(r, form):
    # She is said backwards here and forwards over there.
    d = 0.29
    here = mix(answer(r, d, NOTE[form] * 1.335, VOICES[form], [(0, 0.05), (d - 0.01, 1), (d, 0)]) * 1.1, whoosh(r, d, 300, 2800, 0.92, 1.4, 0.4), hiss(r, d, [(0, 0.1), (d - 0.01, 0.7), (d, 0)]) * 0.5)
    pop = mix(smack(r, 0.05, 900, 8000, 0.008), thump(0.25, 180, 60, 0.06), sign(r, form, NOTE[form] * 1.335, 0.35) * 0.8)
    return cut(room(r, mix(here, at(pop, 0.28), at(here[::-1], 0.31) * 0.85), "deck", 0.2), 0.82, 0.25)


@each("r", "ult", 1, (2, 3))
def pair(r, form):
    # The channel hisses, every letter is read in turn, and at 0.42 s the sky says it back.
    read = mix(*[at(sign(r, form, NOTE[form] * q, 0.35), 0.05 * i) * (0.4 + 0.08 * i) for i, q in enumerate((0.75, 0.89, 1.0, 1.189, 1.335, 1.5, 1.78, 2.0))])
    d = 1.55 if form == 2 else 1.75
    back = mix(answer(r, d, NOTE[form], 2 + form, [(0, 0), (0.03, 1), (0.6, 0.8), (d, 0)]) * 1.5, answer(r, d, NOTE[form] * 0.5, 2, [(0, 0), (0.1, 1), (d, 0)]) * (0.4 + 0.25 * (form - 2)))
    hit = mix(boom(r, 0.9, 125, 44, 0.2), smack(r, 0.05, 700, 6000, 0.008), back)
    return cut(room(r, mix(hiss(r, 0.42, [(0, 0.4), (0.4, 1), (0.42, 0)]) * 0.6, read, at(hit, 0.42)), "cave", 0.22), 2.05 + 0.2 * (form - 2), 0.7)


@each("passive_paired", "soft", 1, (1,))
def paired(r, form):
    # A click of static, and it repeats her.
    return cut(room(r, mix(hiss(r, 0.08) * 0.6, at(answer(r, 0.2, 494, 1), 0.04), at(answer(r, 0.26, 740, 2), 0.24)), "tight"), 0.6, 0.2)


@each("fall", "land", 1, (1,))
def fall(r, form):
    # The ring of letters comes at 0.27 s and is read down with her; she is down at 0.95 s.
    # The letters go dark behind it, two last ticks, and one blinks twice (1.62 and 2.02 s).
    come = mix(*[at(sign(r, form, NOTE[form] * 1.5 * 0.89 ** i, 0.3), 0.2 + 0.1 * i) * (0.7 - 0.05 * i) for i in range(7)])
    going = answer(r, 0.95, NOTE[form] * 0.75, 2, [(0, 0.2), (0.27, 1), (0.95, 0)])
    dark = mix(*[at(sign(r, form, 330 * 0.9 ** i, 0.16), 1.1 + 0.075 * i) * 0.35 for i in range(5)])
    ticks = mix(at(key(r, 900), 1.16), at(key(r, 800), 1.5)) * 0.5
    blink = mix(at(sign(r, 1, 988, 0.12), 1.62), at(sign(r, 1, 988, 0.12), 2.0)) * 0.6
    body = mix(thump(0.4, 122, 46, 0.11) * 1.8, strike(r, "plate", 250, 0.4, 0.8, 0.5) * 0.8, smack(r, 0.04, 500, 4000, 0.008) * 0.5)
    return cut(room(r, mix(come * 0.6, going * 0.6, hiss(r, 1.0, [(0, 0.1), (0.9, 0.5), (1.0, 0)]) * 0.35, dark, ticks, at(body, 0.94) * 1.25, blink), "deck", 0.2), 2.12, 0.1)
