"""Last Winter, Rime's Flagship skin: ice cracking, a slow heartbeat and a
dragon's breath. The heart is alone at first, armored next, and at the end what
breathes over him is much larger than he is."""
from kits.skins._winter import *
from kits.skins._ice import armor_plate, creak, slab
from kits._creatures import throat
from studio import *

each = forms_of("rime_last_winter")


def growl(r, d, amp=None, lift=1.0):
    """The winter dragon: a throat of ice, its roar split and full of cold air."""
    amp = amp or [(0, 0), (min(0.08, d * 0.2), 1), (d * 0.6, 0.8), (d, 0)]
    f = line(d, (0, 70), (d * 0.3, 112), (d * 0.65, 90), (d, 52)) * lift * r.uniform(0.97, 1.04)
    big = [(320, 700, 1.0), (900, 1300, 0.8), (2300, 2600, 0.5)]
    return mix(throat(r, d, f, big, 0.9, 0.9, amp), throat(r, d, f * 1.51, big, 0.85, 0.6, amp) * 0.45, cold_breath(r, d, 1.2, amp) * 0.7)


def body(r, form, d=0.4):
    """Who is moving: a sleeper in a suit, a knight in ice, or the dragon."""
    if form == 1:
        return mix(cold_breath(r, d, 0.75) * 0.7, heartbeat(r, 1, 0.5, 66) * 0.8)
    if form == 2:
        return mix(armor_plate(r, 170, 0.35) * 0.7, creak(r, d, 70, 140) * 0.7, heartbeat(r, 1, 0.5, 60) * 0.7)
    return mix(growl(r, d) * 1.5, heartbeat(r, 1, 0.5, 52) * 0.6)


@each("attack", 0.34, "attack", 2)
def attack(r, form):
    hit = mix(slab(r, 360 - 50 * form, 0.6 + 0.15 * form), body(r, form, 0.28) * 0.6)
    return room(r, mix(whoosh(r, 0.16, 160, 800, 0.8) * 0.7, at(hit, 0.03)), "deck")


@each("q", 0.64)
def ice_lance(r, form):
    # The breath goes out and freezes on the way.
    row = mix(*[at(ice_crack(r, 0.05, 900 * 1.08 ** i, 0.8 + 0.15 * form, 4), 0.06 + 0.05 * i) * (0.9 - 0.07 * i) for i in range(7)])
    return room(r, mix(body(r, form, 0.55), row, whoosh(r, 0.45, 220, 1200, 0.3) * 0.7, thud(0.3, 140, 48, 0.08) * 0.8), "deck", 0.18)


@each("q_impact", 0.45, "hit")
def ice_lance_hit(r, form):
    return room(r, mix(slab(r, 290 - 40 * form, 0.9 + 0.15 * form), ice_crack(r, 0.1, 900, 1.2, 8) * 0.8, shards(r, 0.35, None, 2400) * 0.5), "deck")


@each("w", 0.98)
def cryo_field(r, form):
    # He breathes on the deck; at 0.5 s it freezes in the shape of wings.
    lock = mix(slab(r, 200, 1.2 + 0.15 * form), ice_crack(r, 0.2, 650, 1.4, 12), at(creak(r, 0.5, 52, 100), 0.1) * 0.8)
    opens = wings_beat(r, 0.35, 1.0 + 0.3 * form) * pick(form, 0.0, 0.7, 1.1)
    return room(r, mix(cold_breath(r, 0.6, pick(form, 0.8, 1.0, 1.35)), at(opens, 0.3), at(lock, 0.5)), "cave", 0.2)


@each("e", 0.80)
def frost_shell(r, form):
    # Scales close over him in rows, and the heart goes on inside.
    rows = mix(*[at(mix(slab(r, 480 * 0.86 ** i, 0.7), strike(r, "ice", 900 * 0.9 ** i, 0.14, 0.9, 0.5) * 0.5), 0.04 + 0.1 * i) * (0.6 + 0.1 * i) for i in range(2 + form)])
    return room(r, mix(rows, creak(r, 0.5, 70, 150) * 0.5, at(heartbeat(r, 1, 0.5, 56) * 1.1, 0.5), body(r, form, 0.4) * 0.3), "cave", 0.18)


@each("r", 0.85, "ult", 1, (2, 3))
def deep_freeze(r, form):
    # Wings open over him, and something draws breath.
    d = 0.8
    draw = suck(r, 0.5, 150, 1400, 2.0) * 0.5
    voice = growl(r, d, [(0, 0), (0.3, 0.6), (0.6, 1), (d, 0)], 1.0 if form == 3 else 0.8) * pick(form, 0, 0.7, 1.7)
    return room(r, mix(wings_beat(r, 0.5, 1.6) * 1.1, voice, draw, creak(r, d, 48, 130) * 0.8, slab(r, 220, 1.0) * 0.5), "cave", 0.2)


@each("r_land", 1.15, "ult_land", 1, (2, 3))
def deep_freeze_land(r, form):
    # The jaws shut: everything locks at once.
    lock = mix(boom(r, 1.3, 106, 30, 0.33) * 1.2, slab(r, 150, 1.9), ice_crack(r, 0.3, 520, 1.9, 20), at(ice_crack(r, 0.25, 980, 1.3, 14), 0.08) * 0.7)
    after = mix(at(creak(r, 0.8, 66, 40), 0.3) * 0.7, at(cold_breath(r, 0.8, 1.3), 0.4) * pick(form, 0, 0.5, 1.0), at(heartbeat(r, 1, 0.5, 50), 0.75) * 0.8)
    bite = growl(r, 0.5, None, 1.15) * 1.5 if form == 3 else np.zeros(1)
    return room(r, mix(lock, bite, after), "hangar", 0.22)


@each("passive", 0.30, "soft")
def frostbite(r, form):
    return room(r, mix(ice_crack(r, 0.08, 1700 - 250 * form, 0.8, 5), creak(r, 0.25, 110, 180) * 0.6, cold_breath(r, 0.28, 0.7 + 0.2 * form) * 0.5), "tight")


@each("fall", 1.60, "land", 1, (1,))
def fall(r, form):
    # The ice bursts off him in plates (0 to 0.29 s), his knees hit at 0.77 s, his mask lands at 1.01 s
    # and he is down at 1.18 s. The pod calls twice, at 1.24 and 1.46 s.
    plates = mix(*[at(slab(r, 330 * 0.9 ** i, 0.8), t) * 0.8 for i, t in enumerate((0.0, 0.09, 0.18, 0.29))])
    knees = mix(thud(0.3, 125, 48, 0.08) * 0.8, armor_plate(r, 170, 0.3) * 0.6)
    down = mix(thud(0.36, 108, 38, 0.11), armor_plate(r, 130, 0.35) * 0.6)
    call = mix(*[at(tone(740.0, 0.12) * bell(0.12, 0.3, 1.0) * 0.26, t) for t in (1.24, 1.46)])
    return room(r, mix(plates, at(knees, 0.77), at(strike(r, "ice", 620, 0.15, 0.7, 0.5) * 0.5, 1.01), at(down, 1.18), call), "cave", 0.2)


@each("death", 0.80, "land", 1, (1,))
def death(r, form):
    # Two beats, and the breath lets go before his knees hit.
    return room(r, mix(heartbeat(r, 2, 0.36, 58) * 1.2, at(cold_breath(r, 0.72, 1.0, [(0, 0), (0.15, 1), (0.72, 0)]), 0.06)), "cave", 0.24)
