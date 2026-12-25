"""Thunderhead (Rivet): an anvil, a hammer, and the storm that follows it."""
from build import sound
from studio import *


def crack(r, k=1.0, d=0.5):
    """Lightning close by: a ripping tear, then the snap."""
    tear = scatter(r, 0.07, 420, lambda q: bp(white(q, 0.012), 1500, 9500) * decay(0.012, 0.003) * 2.0)
    snap = mix(smack(r, 0.10, 500, 9000, 0.016) * 1.5, bp(white(r, d), 350, 3200) * decay(d, 0.07, 0.001) * 1.5)
    return mix(tear * 0.6, at(snap, 0.03)) * k


def roll(r, d=1.4, k=1.0, f=230):
    """Thunder going away over the hills: a low, uneven tumble you can still
    hear on a small speaker."""
    body = lp(pink(r, d), 420, 2) * slow(r, d, 9, 0.12, 1.0) ** 1.5 * 3.2
    mid = bp(pink(r, d), f, f * 4) * slow(r, d, 13, 0.0, 1.0) ** 2 * 1.5
    return mix(body, mid) * line(d, (0, 0.3), (0.06, 1), (d * 0.45, 0.6), (d, 0)) * k


def anvil(r, f=620, d=0.9, k=1.0):
    """The hammer on the anvil: his own bell."""
    return mix(strike(r, "iron", f, d, 0.95, 0.45), strike(r, "steel", f * 1.98, d * 0.8, 0.95, 0.35) * 0.45, strike(r, "iron", f * 0.35, 0.3, 0.8, 0.2) * 0.6, thump(0.2, 180, 62, 0.05) * 0.9, smack(r, 0.04, 900, 7000, 0.006) * 0.8) * k


def rain(r, d, rate, amp=None):
    """Rain on plate armor."""
    return mix(scatter(r, d, rate, lambda q: mix(strike(q, "plate", q.uniform(900, 3400), 0.05, 0.7, 0.10), bp(white(q, 0.02), 1800, 7000) * decay(0.02, 0.004) * 0.6), amp, 0.45) * 0.35)


@sound("skins/rivet_thunderhead_attack", "attack", 3)
def attack(r):
    return room(r, mix(whoosh(r, 0.17, 120, 560, 0.8, 1.0, 0.7) * 0.7, at(anvil(r, r.uniform(560, 660), 0.4), 0.035), at(arc(r, 0.14, 0.4), 0.05) * 0.3), "tight")


@sound("skins/rivet_thunderhead_q")
def hammer_slam(r):
    # The hammer comes down at 0.085 s and the charge keeps snapping round it.
    snaps = mix(*[at(crack(r, 0.5 - 0.08 * i, 0.14), 0.18 + 0.1 * i + r.uniform(0, 0.03)) for i in range(4)])
    return room(r, mix(whoosh(r, 0.1, 160, 800, 0.8) * 0.7, at(anvil(r, 470, 0.8), 0.085), at(arc(r, 0.5, 0.8, [(0, 1), (0.5, 0.2)]), 0.1) * 0.6, snaps, at(roll(r, 0.7), 0.12) * 0.5), "deck")


@sound("skins/rivet_thunderhead_q_impact", "hit", 2)
def hammer_slam_hit(r):
    return room(r, mix(crack(r, 1.1, 0.4), at(anvil(r, 540, 0.7), 0.02) * 0.9, at(roll(r, 0.7, 0.8), 0.05)), "deck")


@sound("skins/rivet_thunderhead_w")
def storm_front(r):
    # Shoulder down at 0.08 s; the wind and the cloud come with him.
    d = 0.5
    wind = sweep_filter(pink(r, d), line(d, (0, 240), (0.25, 900), (d, 380)), 1.2) * line(d, (0, 0.2), (0.22, 1), (d, 0)) * 2.0
    run = mix(*[at(mix(thump(0.14, 150, 60, 0.04), strike(r, "plate", 190 + 20 * i, 0.15, 0.5, 0.35) * 0.5), 0.07 + 0.08 * i) for i in range(3)])
    return room(r, mix(wind, run * 0.9, roll(r, 0.7, 1.0, 260), rain(r, 0.45, 60) * 0.7), "deck")


@sound("skins/rivet_thunderhead_w_land", "land")
def storm_front_land(r):
    hit = mix(thump(0.45, 145, 42, 0.12) * 1.2, strike(r, "plate", 160, 0.6, 0.7, 0.6) * 0.8, smack(r, 0.07, 300, 4500, 0.015))
    return room(r, mix(hit, at(crack(r, 0.8, 0.35), 0.02), at(roll(r, 1.1), 0.06), at(rain(r, 0.8, [(0, 130), (0.8, 15)]), 0.1)), "deck")


@sound("skins/rivet_thunderhead_e")
def overtime(r):
    # Two bolts into the raised hammer at 0.03 s and 0.11 s, then it hums up his arms.
    d = 0.9
    hum = mix(plasma(r, d, 98, 0.5, [(0, 0), (0.12, 1), (d, 0)]) * 0.5, arc(r, d, 0.9, [(0, 1), (0.4, 0.7), (d, 0)]) * 0.7)
    return room(r, mix(crack(r, 0.9, 0.25), at(crack(r, 1.0, 0.3), 0.09), at(anvil(r, 784, 1.0), 0.12) * 0.6, at(hum, 0.1), at(roll(r, 0.9), 0.15) * 0.5), "deck")


@sound("skins/rivet_thunderhead_r", "ult")
def thunderfall(r):
    # The hammer is struck once, the air pulls up under him, he leaps at 0.15 s, and the sky starts to answer.
    lift = mix(anvil(r, 700, 0.3, 0.35), suck(r, 0.2, 160, 1300) * 1.0, at(mix(thump(0.3, 140, 48, 0.08), anvil(r, 400, 0.5) * 0.4), 0.14))
    return room(r, mix(lift, at(whoosh(r, 0.45, 130, 900, 0.5, 0.9, 0.8), 0.13), at(crack(r, 0.5, 0.2), 0.26), at(crack(r, 0.6, 0.2), 0.44), at(roll(r, 1.2, 1.1), 0.18), at(arc(r, 0.5, 0.7, [(0, 0.2), (0.5, 1)]), 0.15) * 0.4), "deck")


@sound("skins/rivet_thunderhead_r_land", "ult_land")
def thunderfall_land(r):
    # Hammer and column arrive together; the strokes go round the rim and the thunder rolls off.
    rim = mix(*[at(crack(r, 0.55, 0.2), 0.08 + 0.05 * i + r.uniform(0, 0.02)) for i in range(6)])
    return room(r, mix(crack(r, 1.6, 0.6), at(mix(boom(r, 1.0, 120, 32, 0.24) * 1.2, anvil(r, 392, 1.4), strike(r, "iron", 131, 1.2, 0.95, 0.5) * 0.7), 0.03), rim, at(roll(r, 2.0, 1.3), 0.1), at(rubble(r, 0.8, 300), 0.08) * 0.5, at(rain(r, 1.2, [(0, 90), (1.2, 10)]), 0.5) * 0.6), "hangar", 0.2)


@sound("skins/rivet_thunderhead_passive", "soft", 2)
def work_hardened(r):
    return room(r, mix(anvil(r, 830 * r.uniform(0.97, 1.03), 0.7), at(crack(r, 0.4, 0.14), 0.02)), "tight")


@sound("skins/rivet_thunderhead_fall", "land")
def fall(r):
    # The hammer lands at 1.0 s and he follows at 1.1 s; the storm rains itself out on them.
    body = mix(thump(0.4, 120, 46, 0.1), strike(r, "plate", 175, 0.5, 0.5, 0.5) * 0.6, cloth(r, 0.3, 1.0) * 0.6)
    return room(r, mix(roll(r, 1.0, 0.5), at(cloth(r, 0.4, 1.0), 0.3) * 0.5, at(anvil(r, 330, 1.2), 0.98) * 1.2, at(body, 1.12) * 0.9, at(rain(r, 1.3, [(0, 40), (0.4, 110), (1.3, 10)]), 0.7) * 1.1, at(roll(r, 1.2, 0.6), 1.2)), "deck")


@sound("bodies/rivet_thunderhead_loop", "loop", loop=True)
def rain_on_plate(r):
    # Heard only while he stands still: rain on the armor and a storm a long way off.
    d = 7.0
    return mix(rain(r, d, 46)[:n_of(d)], bp(pink(r, d), 900, 5200) * slow(r, d, 2, 0.6, 1.0) * 0.16, roll(r, d, 0.0)[:n_of(d)] + lp(pink(r, d), 260, 2) * slow(r, d, 1.2, 0.0, 1.0) ** 3 * 0.9)
