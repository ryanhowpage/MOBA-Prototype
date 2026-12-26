"""Drill Dragon (Torque): a drill in rock with a roar inside it, and plates of
stone clacking on the hide."""
from build import sound
from studio import *
from kits.skins._fire_rock import *

ID = "skins/torque_drill_dragon_"


def bore(r, d, turns, amp=None, bite=1.0):
    """The horns turning in rock: grit, and the whine of the spiral."""
    turns = turns if not np.isscalar(turns) else np.full(n_of(d), float(turns))
    whine = bp(tone(turns * 19, shape="saw") + 0.5 * tone(turns * 28.5, shape="saw"), 280, 3000) * (0.5 + 0.5 * tone(turns)) * 0.45
    x = drill(r, d, turns, bite)
    env = line(d, *amp) if amp else bell(d, 0.4)
    return mix(x[:n_of(d)] * env, whine * env)


def bellow(r, d, a, b, amp=None, rasp=0.9):
    return throat(r, d, glide(d, a, b), (300, 640, 1500), rasp, amp)


def scale(r, f=520):
    """One stone plate clapping onto the next."""
    return mix(stone(r, f, 0.8), strike(r, "plate", f * 1.4, 0.1, 0.8, 0.2) * 0.35)


@sound(ID + "attack", "attack", 3)
def attack(r):
    k = r.uniform(0.93, 1.08)
    return room(r, mix(whoosh(r, 0.16, 130, 640, 0.75, 1.0, 0.8) * 0.7, at(mix(stone(r, 190 * k), thud(0.22, 160, 55, 0.055)), 0.035), at(bore(r, 0.26, glide(0.26, 34 * k, 16), [(0, 1), (0.26, 0)]), 0.03) * 0.9), "deck")


@sound(ID + "q")
def tail_drill(r):
    # The tail comes round from 0.02 to 0.18 s with the drill at full turn, chewing the floor up.
    turns = line(0.6, (0, 20), (0.15, 46), (0.6, 12))
    return room(r, mix(bore(r, 0.6, turns, [(0, 0.6), (0.12, 1), (0.6, 0)]) * 1.2, whoosh(r, 0.28, 130, 860, 0.5, 0.9, 1.0), bellow(r, 0.4, 84, 56, [(0, 0.5), (0.12, 1), (0.4, 0)]) * 0.6, at(tumble(r, 0.45, 12, 420), 0.12) * 0.5), "deck")


@sound(ID + "q_impact", "hit", 2)
def tail_drill_hit(r):
    k = r.uniform(0.94, 1.06)
    return room(r, mix(stone(r, 210 * k), thud(0.26, 170, 55, 0.07) * 1.1, bore(r, 0.3, glide(0.3, 52 * k, 22), [(0, 1), (0.3, 0)]) * 1.1, at(rubble(r, 0.3, 480), 0.03) * 0.6), "deck")


@sound(ID + "w")
def stone_scales(r):
    # Plates of stone close over the hide from tail to head, and the last one locks at 0.36 s.
    n = 11
    run = mix(*[at(scale(r, 380 * 1.06 ** i), 0.03 + 0.03 * i) * (0.55 + 0.04 * i) for i in range(n)])
    lock = mix(stone(r, 150, 1.3), thud(0.32, 140, 48, 0.085), strike(r, "iron", 180, 0.4, 0.8, 0.25) * 0.5)
    return room(r, mix(run, bellow(r, 0.6, 52, 40, [(0, 0.3), (0.3, 1), (0.6, 0)]) * 0.6, at(lock, 0.36) * 1.2, at(groan(r, 0.6, glide(0.6, 80, 52), 0.7, [(0, 0.8), (0.6, 0)], (190, 420, 880)), 0.38) * 0.5), "deck")


@sound(ID + "e")
def jaws(r):
    # The jaws shut on them at 0.09 s, it swings them over its back, and they come down at 0.5 s.
    snap_ = mix(stone(r, 300, 1.1), strike(r, "wood", 260, 0.12, 0.9, 1.2) * 0.8, smack(r, 0.04, 700, 5200, 0.008))
    land_ = mix(burst(r, 0.5, 125, 45, 0.11), stone(r, 170), at(tumble(r, 0.4, 9, 380), 0.03) * 0.6)
    return room(r, mix(bellow(r, 0.55, 96, 58, [(0, 0.6), (0.1, 1), (0.3, 0.8), (0.55, 0)]) * 0.7, at(snap_, 0.09) * 1.1, at(whoosh(r, 0.4, 120, 620, 0.6, 0.9, 1.0), 0.12), at(land_, 0.5) * 1.1), "deck")


@sound(ID + "r", "ult")
def wake(r):
    # The horns spin up, it stamps at 0.34 s, and the roar comes up through the drill and stays.
    d = 2.0
    turns = line(d, (0, 9), (0.34, 30), (0.7, 54), (1.5, 50), (d, 34))
    up = bore(r, d, turns, [(0, 0.35), (0.34, 0.8), (0.8, 1), (1.5, 0.7), (d, 0)], 1.1)
    roar = throat(r, 1.45, line(1.45, (0, 58), (0.2, 92), (0.8, 84), (1.45, 44)), (340, 760, 1800), 1.0, [(0, 0.2), (0.12, 1), (0.8, 0.9), (1.45, 0)])
    stamp = mix(burst(r, 0.7, 115, 38, 0.17), stone(r, 140, 1.2), at(tumble(r, 0.7, 14, 330), 0.04) * 0.6)
    return room(r, mix(up * 0.9, at(roar, 0.32) * 1.3, at(stamp, 0.34) * 1.1), "hangar", 0.16)


@sound(ID + "r_impact", "hit", 2)
def wake_hit(r):
    k = r.uniform(0.94, 1.07)
    return room(r, mix(thud(0.22, 180, 60, 0.055), stone(r, 260 * k, 0.8), bore(r, 0.34, glide(0.34, 60 * k, 30), [(0, 1), (0.34, 0)]) * 1.2, bellow(r, 0.25, 110 * k, 80, [(0, 1), (0.25, 0)]) * 0.4), "tight")


@sound(ID + "passive", "soft")
def spun_up(r):
    # The stored turns go out through the horns.
    return room(r, mix(bore(r, 0.6, glide(0.6, 44, 9), [(0, 0.8), (0.1, 1), (0.6, 0)]), stone(r, 330, 0.6), at(scale(r, 480), 0.1) * 0.4), "deck")


@sound(ID + "fall", "land")
def fall(r):
    # The drill winds down, it lies down at 1.0 s and goes to stone, and one scale drops off.
    down = mix(burst(r, 0.6, 120, 40, 0.14), stone(r, 135, 1.3), at(tumble(r, 0.5, 12, 260), 0.04) * 0.8)
    close = mix(*[at(scale(r, 300 + 25 * i), 1.16 + 0.05 * i) * 0.4 for i in range(5)])
    last = mix(scale(r, 640), at(scale(r, 700), 0.13) * 0.5, at(scale(r, 720), 0.21) * 0.3)
    return room(r, mix(bore(r, 1.0, glide(1.0, 34, 5), [(0, 0.8), (0.6, 0.5), (1.0, 0)]) * 0.7, bellow(r, 0.95, 70, 34, [(0, 0.7), (0.4, 0.8), (0.95, 0)]) * 0.7, at(down, 1.0) * 1.4, close, at(last, 1.55) * 0.7), "deck")
