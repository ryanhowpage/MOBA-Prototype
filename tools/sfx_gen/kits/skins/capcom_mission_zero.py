"""Mission Zero, Capcom's Flagship skin: Quindar beeps, a crackling headset,
and a room that starts to clap. First one console, then a full room, then the
whole launch behind him.

A plain name is the first form's, _2 and _3 the later ones; Resupply comes at
level 6, so its plain name is the second form's."""
from kits.capcom import crate, rotors
from kits.skins._signals import *

each = forms("capcom_mission_zero")
CROWD = {1: 9, 2: 38, 3: 95}


def rocket(r, d, size=1.0, amp=None):
    """An engine a few miles off: rumble that crackles."""
    x = lp(pink(r, d), 700, 2) * slow(r, d, 24, 0.15, 1.2) * 2.4 + bp(white(r, d), 500, 2600) * slow(r, d, 70, 0.0, 1.0) ** 3 * 1.6
    return x * line(d, *(amp or [(0, 0), (d * 0.3, 1), (d, 0)])) * size


@each("attack", "attack", 2)
def attack(r, form):
    # Key down, a word sent, key up.
    d = 0.16 + 0.02 * form
    return room(r, mix(key(r), quindar(r, False, 0.05) * 0.8, at(crackle(r, d, r.uniform(210, 290)), 0.03) * 0.5, thump(0.15, 200, 88, 0.04) * (0.8 + 0.1 * form), whoosh(r, 0.2, 600, 2400, 0.25, 1.6, 0.2) * 0.8, at(keys(r, form, 0.025, 1600), 0.05) * 0.4), "tight")


@each("q")
def drop_crate(r, form):
    # The beep, the drone dives, the capsule is down at 0.75 s, and someone claps.
    fly = rotors(r, 0.95, [(0, 0), (0.25, 1), (0.62, 0.9), (0.95, 0)], 118, [(0, 100), (0.45, 160), (0.65, 90), (0.95, 140)])
    return cut(room(r, mix(quindar(r), at(keys(r, 2 + form, 0.035), 0.1) * 0.5, at(fly, 0.08) * 0.7, at(rocket(r, 0.6, 0.12 * form, [(0, 0), (0.5, 1), (0.6, 0)]), 0.15), at(mix(crate(r, 1.0 + 0.1 * form), gas(r, 0.25, 2200, 0.8) * 0.4), 0.75) * 1.6, at(clapping(r, 0.4, CROWD[form]), 0.82) * 0.4), "deck"), 1.2, 0.3)


@each("w", "cast", 1, (1, 3))
def comms_burst(r, form):
    # The headset at full volume at 0.09 s; every form has more of the room shouting with him.
    d = 0.45
    shout = mix(*[at(crackle(r, d, 190 * q, [(0, 0), (0.03, 1), (0.25, 0.8), (d, 0)]), 0.012 * i) for i, q in enumerate((1.0, 1.5, 0.75, 1.26, 2.0)[:form + 1])])
    return cut(room(r, mix(quindar(r, False, 0.08), at(mix(drive(shout, 1.8) * 1.2, thump(0.3, 155, 58, 0.08), whoosh(r, 0.4, 400, 2000, 0.2) * 0.6, hiss(r, 0.4) * 0.5), 0.09), at(quindar(r, True, 0.07), 0.56) * 0.5), "deck"), 0.8, 0.2)


@each("w_impact", "hit", 2, (1,))
def comms_hit(r, form):
    # Loss of signal.
    d = 0.3
    return room(r, mix(quindar(r, True, 0.06) * 0.6, hiss(r, d, [(0, 1), (d, 0)]) * 0.9, thump(0.2, 150, 70, 0.05), at(key(r), 0.07)), "tight")


@each("e")
def homing_beacon(r, form):
    # A row of consoles lights up, and three marks close on the target.
    sweep = tone(glide(0.32, 420, 1350)) * bell(0.32, 0.6, 1.2) * 0.3
    mark = lambda f, a: mix(tone(np.full(n_of(0.35), f)) * decay(0.35, 0.09, 0.002), tone(np.full(n_of(0.35), f * 0.5)) * decay(0.35, 0.12, 0.002) * 0.6) * a
    return cut(room(r, mix(keys(r, 4 + 3 * form, 0.3 / (4 + 3 * form)) * 0.6, sweep, at(mark(1047, 0.6), 0.3), at(mark(1047, 0.75), 0.52), at(mark(1397, 0.95), 0.7), at(mix(thump(0.2, 150, 80, 0.05), key(r)), 0.7) * 0.7, at(crackle(r, 0.3, 240), 0.12) * 0.25 * form), "deck", 0.2), 1.1, 0.3)


@each("r", "ult", 1, (2, 3))
def resupply(r, form):
    # Go for launch: the beep, ignition, capsules down from 0.4 s, and the room is on its feet.
    down = mix(*[at(crate(r, r.uniform(0.9, 1.2), 0.35), t) * a for t, a in ((0.4, 1.1), (0.5, 0.8), (0.63, 0.75), (0.74, 0.6))])
    d = 1.7 if form == 2 else 1.95
    burn = rocket(r, d, 0.7 if form == 2 else 1.1, [(0, 0.05), (0.38, 0.6), (0.45, 1), (0.8, 0.7), (d, 0)])
    return cut(room(r, mix(quindar(r) * 1.2, at(keys(r, 8, 0.028), 0.08) * 0.6, burn, down * 1.3, at(thump(0.5, 110, 40, 0.14), 0.4), at(clapping(r, d - 0.55, CROWD[form] * 1.3), 0.55) * 1.2, at(quindar(r, True), 0.98) * 0.5), "hangar", 0.16), d + 0.15, 0.6)


@each("pickup", "soft", 1, (1,))
def crate_open(r, form):
    return cut(room(r, mix(keys(r, 2, 0.05) * 0.8, at(crate(r, 0.8, 0.22), 0.06) * 0.7, at(gas(r, 0.22, 1900, 0.8), 0.07) * 0.5, at(quindar(r, True, 0.08), 0.16) * 0.7), "tight"), 0.45, 0.15)


@each("fall", "land", 1, (1,))
def fall(r, form):
    # A hand to the headset (0.22 s) and no answer; his desk slides in (to 0.77 s), the headset is set
    # down on it (0.86 s), knees at 1.09 s, folded over it at 1.34 s, the lamp off at 1.57 s. Quiet.
    alarm = mix(*[at(tone(np.full(n_of(0.1), 740.0 if i % 2 else 620.0)) * bell(0.1, 0.3, 0.5) * 0.4, 0.16 * i) for i in range(8)])
    off = mix(*[at(key(r, 900 - 60 * i), 0.78 + 0.14 * i) * 0.45 for i in range(5)])
    slide = mix(whoosh(r, 0.35, 160, 700, 0.7, 1.0, 0.8) * 0.8, at(strike(r, "plate", 210, 0.3, 0.6, 0.35), 0.33) * 0.7)
    knees = mix(thump(0.25, 130, 58, 0.06), cloth(r, 0.2, 1.0) * 0.7)
    body = mix(thump(0.35, 118, 48, 0.09) * 1.3, cloth(r, 0.3, 1.2), strike(r, "plate", 300, 0.25, 0.7, 0.35) * 0.7)
    return cut(room(r, mix(alarm * 0.5, off, at(key(r), 0.2) * 0.7, crackle(r, 0.62, 200, [(0, 0.3), (0.22, 1), (0.62, 0)]) * 0.6, at(slide, 0.42), at(keys(r, 2, 0.03, 1100), 0.85) * 0.45, at(knees, 1.08) * 0.9, at(body, 1.33) * 1.9, at(key(r, 700), 1.56) * 0.9, at(quindar(r, True, 0.14), 1.62) * 0.4), "deck"), 1.88, 0.12)
