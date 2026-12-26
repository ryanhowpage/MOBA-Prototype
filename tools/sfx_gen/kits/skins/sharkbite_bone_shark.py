"""Bone Shark (Sharkbite): bones clacking in deep water, and a rusty chain it still drags."""
from build import sound
from kits.skins._dig import *
from kits.skins._sea import bubbles, under, wash
from studio import *

NAME = "skins/sharkbite_bone_shark_"


def deep(r, d, amp=None, f=520):
    """Water with a lot of water on top of it."""
    return under(wash(r, d, amp, 90, f, 0.4), f * 1.4) * 1.1


def links(r, d=0.3, amp=None):
    return lp(chain(r, d, 30, 1250, 1.6, amp or [(0, 1), (d, 0.2)], 0.25), 3600) * 0.8


def heave(r, d, f=52, amp=None):
    """Jarvis breathing with no lungs."""
    return roar(r, d, f, amp, 0.45)


def silt(r, d=0.4, size=1.0):
    return mix(dust(r, d, [(0, 1), (d, 0)], 1100 / size), thud(0.22, 150 / size, 52, 0.06) * 0.7, bubbles(r, d, 14, 340 / size) * 0.4)


@sound(NAME + "attack", "attack", 2)
def jab(r):
    return room(r, mix(rattle(r, 0.1, 50, 1100) * 0.6, whoosh(r, 0.1, 700, 2400, 0.7) * 0.5, at(mix(bone(r, 620, 0.16, 1.6), bone(r, 1500, 0.08) * 0.6, thud(0.14, 170, 72, 0.035) * 0.8, smack(r, 0.03, 600, 5500, 0.006) * 0.6), 0.035)), "tight")


@sound(NAME + "attack_jarvis", "attack", 2)
def bite(r):
    return room(r, mix(heave(r, 0.22, 66, [(0, 0.8), (0.22, 0)]) * 0.5, at(clack(r, 0.95 * r.uniform(0.94, 1.06), 0.25), 0.03)), "tight")


@sound(NAME + "q")
def javelin(r):
    # Joints wind back; it leaves the hand at 0.14 s with its chain running out behind.
    return cut(room(r, mix(creak(r, 0.16, 70, 120) * 0.8, rattle(r, 0.14, 40) * 0.5, at(mix(whoosh(r, 0.42, 420, 1900, 0.4), links(r, 0.32) * 0.6, bone(r, 520, 0.2, 2.0) * 0.8, thud(0.16, 165, 70, 0.04) * 0.7), 0.13), deep(r, 0.5) * 0.5), "deck"), 0.65, 0.16)


@sound(NAME + "q_impact", "hit")
def javelin_hit(r):
    return cut(room(r, mix(smack(r, 0.05, 500, 6000, 0.009), bone(r, 480, 0.2, 2.2), strike(r, "plate", 380, 0.2, 0.85, 0.25) * 0.5, thud(0.22, 165, 58, 0.05), silt(r, 0.25) * 0.5), "deck"), 0.42, 0.1)


@sound(NAME + "w")
def circling(r):
    # It folds up and sinks; bare fins tick past, round and round.
    ticks = mix(*[at(mix(rattle(r, 0.12, 60, 1500, [(0, 0.3), (0.06, 1), (0.12, 0.2)]) * 0.7, whoosh(r, 0.24, 260, 900, 0.5) * 0.6), 0.14 + 0.21 * i) * (1.0 - 0.13 * i) for i in range(4)])
    return cut(room(r, mix(rattle(r, 0.18, 60, 800), silt(r, 0.4, 1.1), deep(r, 1.0), ticks), "deck"), 1.0, 0.25)


@sound(NAME + "e")
def fin_hop(r):
    return cut(room(r, mix(rattle(r, 0.1, 60) * 0.4, whoosh(r, 0.32, 380, 1300, 0.45) * 0.8, silt(r, 0.25, 0.8) * 0.6, at(mix(silt(r, 0.35), rattle(r, 0.16, 60, 850) * 0.9, bone(r, 460, 0.15, 1.6)), 0.27)), "deck"), 0.7, 0.17)


@sound(NAME + "r", "ult")
def blood_trail(r):
    # The whole skeleton winds up; at 0.38 s it lets go, and something under the floor answers.
    wind = mix(creak(r, 0.38, 50, 120, [(0, 0.2), (0.35, 1), (0.38, 0)]), rattle(r, 0.36, [(0, 14), (0.36, 80)], 900, [(0, 0.3), (0.36, 1)]) * 0.7, links(r, 0.34, [(0, 0.2), (0.34, 1)]) * 0.5)
    go = mix(whoosh(r, 0.6, 300, 1700, 0.35) * 1.2, burst(r, 0.7, 125, 44, 0.15) * 0.8, bone(r, 400, 0.3, 2.6), links(r, 0.5) * 0.7)
    return cut(room(r, mix(wind, at(go * 1.5, 0.37), at(heave(r, 1.0, 50), 0.45) * 1.0, at(deep(r, 0.9), 0.4) * 0.6), "hangar", 0.17), 1.55, 0.3)


@sound(NAME + "r_impact", "hit", 1)
def blood_trail_hit(r):
    return cut(room(r, mix(smack(r, 0.06, 400, 6500, 0.011), bone(r, 360, 0.3, 2.6) * 1.1, at(rattle(r, 0.2, 80, 1100), 0.02) * 0.8, thud(0.28, 165, 50, 0.07), silt(r, 0.35, 1.2) * 0.5), "deck"), 0.45, 0.11)


@sound(NAME + "cq")
def chomp(r):
    # The lunge; the jaw shuts where it ends, at 0.19 s.
    return cut(room(r, mix(heave(r, 0.24, 78, [(0, 0.5), (0.2, 1), (0.24, 0)]), whoosh(r, 0.32, 200, 1000, 0.5) * 0.8, at(clack(r, 1.25, 0.45), 0.18) * 1.4, at(silt(r, 0.35, 1.2), 0.19) * 0.7), "deck"), 0.65, 0.16)


@sound(NAME + "cq_impact", "hit", 1)
def chomp_hit(r):
    return room(r, mix(thud(0.24, 165, 52, 0.06), smack(r, 0.05, 400, 4500, 0.01), rattle(r, 0.18, 130, 800), bone(r, 340, 0.2, 2.0)), "tight")


@sound(NAME + "cw")
def thrash(r):
    # One full turn, every joint of the backbone ticking past, the chain last.
    spine = mix(*[at(bone(r, 1200 * 0.93 ** i, 0.09, 1.2), 0.03 + 0.024 * i) * 0.7 for i in range(12)])
    return cut(room(r, mix(heave(r, 0.4, 66) * 0.7, whoosh(r, 0.48, 150, 820, 0.45, 0.9, 0.9, 1.2) * 1.2, spine, at(mix(links(r, 0.35), thud(0.28, 135, 46, 0.09), bone(r, 300, 0.25, 2.4)), 0.22) * 0.9, silt(r, 0.55, 1.4) * 0.6), "deck"), 0.68, 0.17)


@sound(NAME + "ce")
def deep_dive(r):
    # Down through the floor; half a second of deep water; then the ribs come up first.
    up = mix(burst(r, 0.8, 112, 38, 0.22), rattle(r, 0.45, [(0, 110), (0.45, 14)], 760) * 1.0, silt(r, 0.7, 1.7) * 1.1, clack(r, 1.3) * 0.6, bone(r, 260, 0.3, 3.0) * 0.8)
    return cut(room(r, mix(rattle(r, 0.2, 60, 900), silt(r, 0.35, 1.2) * 0.7, at(deep(r, 0.42, [(0, 0.3), (0.38, 1), (0.42, 0.4)]), 0.1), at(up, 0.5) * 1.4), "deck"), 1.15, 0.29)


@sound(NAME + "cr", "ult")
def last_bite(r):
    # The jaw closes on them at 0.25 s and does not open; the end at 0.75 s has a sound of its own.
    shake = mix(*[at(bone(r, r.uniform(420, 900), 0.09, 1.3), 0.33 + 0.05 * i) * (0.45 + 0.06 * i) for i in range(8)])
    return cut(room(r, mix(creak(r, 0.24, 60, 130) * 0.9, at(clack(r, 1.15), 0.24), shake, roar(r, 0.8, 74, [(0, 0.2), (0.3, 0.7), (0.72, 1), (0.8, 0)], 0.3), links(r, 0.7, [(0, 0.2), (0.7, 1)]) * 0.5), "deck"), 0.95, 0.24)


@sound(NAME + "cr_impact", "ult_land")
def last_bite_shut(r):
    return cut(room(r, mix(clack(r, 1.8, 0.7) * 1.4, burst(r, 0.8, 120, 36, 0.24), rattle(r, 0.4, [(0, 140), (0.4, 14)], 700), silt(r, 0.5, 1.5) * 0.6), "hangar", 0.16), 0.95, 0.24)


@sound(NAME + "execute", "ult_land")
def execute(r):
    return cut(room(r, mix(clack(r, 2.1, 0.8) * 1.4, at(clack(r, 1.8, 0.5), 0.09) * 0.7, burst(r, 0.9, 100, 30, 0.3), at(rattle(r, 0.5, [(0, 90), (0.5, 8)], 620), 0.1), at(deep(r, 0.8), 0.2) * 0.8), "hangar", 0.18), 1.15, 0.29)


@sound(NAME + "surface", "ult")
def surface(r):
    # A shadow, a rumble, and at 0.14 s forty feet of bones come up through the deck and roar.
    rise = mix(deep(r, 0.2, [(0, 0.4), (0.2, 1)]), rattle(r, 0.16, [(0, 20), (0.16, 90)], 700) * 0.7)
    out = mix(burst(r, 1.0, 106, 32, 0.3) * 1.1, rattle(r, 0.6, [(0, 120), (0.6, 12)], 720) * 1.0, silt(r, 0.8, 1.9), links(r, 0.6) * 0.5)
    return cut(room(r, mix(rise, at(out, 0.14), at(roar(r, 0.95, 68), 0.24) * 1.3, at(clack(r, 1.2), 1.12) * 0.7), "hangar", 0.17), 1.4, 0.3)


@sound(NAME + "dive")
def dive(r):
    return cut(room(r, mix(rattle(r, 0.35, [(0, 80), (0.35, 10)], 780), silt(r, 0.5, 1.4), heave(r, 0.55, 60, [(0, 0.7), (0.55, 0)]) * 0.7, at(deep(r, 0.6), 0.12)), "deck"), 0.7, 0.17)


@sound(NAME + "passive", "soft")
def bite_mark(r):
    return room(r, mix(sweep_filter(white(r, 0.08), glide(0.08, 1100, 2400), 2.0) * bell(0.08, 0.6) * 1.6, at(bone(r, 1250), 0.05), at(bone(r, 900), 0.11) * 0.7), "tight")


@sound(NAME + "passive_cash", "soft", 1)
def cash(r):
    return room(r, clack(r, 0.7, 0.18), "tight")


@sound(NAME + "passive_javelin_stick", "soft", 1)
def stick(r):
    hum = tone(np.full(n_of(0.3), 330.0)) * (0.5 + 0.5 * tone(np.full(n_of(0.3), 25.0))) * decay(0.3, 0.08) * 0.5
    return room(r, mix(bone(r, 540, 0.15, 1.6), smack(r, 0.03, 500, 4500, 0.006) * 0.5, hum), "tight")


@sound(NAME + "passive_javelin_pull", "soft")
def pull(r):
    return cut(room(r, mix(links(r, 0.35, [(0, 0.6), (0.3, 1), (0.35, 0)]), whoosh(r, 0.4, 300, 1500, 0.5), rattle(r, 0.2, 40) * 0.5), "deck"), 0.5, 0.12)


def row(r, f=980.0, hollow=1.6):
    """The skull is down at 0.55 s, the rest lie in line by 0.9 s, the jaw claps
    at 0.86 s and the chain drops last, at 1.4 s."""
    skull = mix(bone(r, 330, 0.25, 2.6), thud(0.28, 125, 48, 0.08)) * 0.9
    line_ = mix(*[at(mix(bone(r, f * 0.93 ** i, 0.14, hollow), thud(0.08, 180, 90, 0.02) * 0.4), 0.3 + 0.055 * i) * (0.6 + 0.03 * i) for i in range(11)])
    last = mix(clack(r, 1.0), bone(r, 300, 0.25, 2.8), thud(0.3, 125, 46, 0.09)) * 1.3
    spear = at(strike(r, "wood", 620, 0.12, 0.7, 1.8), 1.02) * 0.6
    drop = mix(links(r, 0.3), thud(0.12, 170, 80, 0.03) * 0.5)
    return mix(line_, at(skull, 0.53), at(last, 0.87), spear, at(drop, 1.38) * 1.1)


@sound(NAME + "fall", "land")
def fall(r):
    return cut(room(r, mix(creak(r, 0.4, 100, 44), rattle(r, 0.35, 30, 900) * 0.5, row(r)), "deck"), 1.8, 0.2)


@sound(NAME + "fall_jarvis", "land")
def fall_riding(r):
    # Jarvis goes nose down through the floor by 0.65 s and the rider drops into the same row.
    return cut(room(r, mix(heave(r, 0.6, 62, [(0, 1), (0.6, 0)]) * 0.5, at(silt(r, 0.5, 1.5), 0.2) * 0.6, row(r, 860, 1.9)), "deck"), 1.8, 0.2)
