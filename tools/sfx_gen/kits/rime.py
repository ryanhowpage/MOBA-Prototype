"""Rime: deep, slow glacier ice. It groans before it breaks."""
from build import sound
from studio import *

HOLLOW = (120, 290, 640)


def spike(r, f=900, big=1.0):
    """One crystal shoving up through the deck."""
    return mix(ice_crack(r, 0.03, f, 1.0, 4), strike(r, "ice", f * 0.55, 0.35, 0.8, 1.2) * 0.7, thump(0.16, 170, 75, 0.04) * 0.7 * big)


def breath(r, d=0.7):
    f = line(d, (0, 900), (d * 0.3, 1700), (d, 600))
    return (sweep_filter(white(r, d), f, 1.0) + 0.5 * sweep_filter(pink(r, d), f * 0.4, 0.8)) * bell(d, 0.3, 1.2) * 1.8


@sound("attacks/rime", "attack", 3)
def attack(r):
    # A fist of ice the size of a door.
    hit = mix(strike(r, "ice", 380, 0.4, 0.8, 1.3), strike(r, "stone", 210, 0.2, 0.7, 2.0) * 0.8, thump(0.35, 140, 46, 0.1) * 1.2, ice_crack(r, 0.08, 900, 1.3, 5) * 0.6)
    return room(r, mix(whoosh(r, 0.16, 150, 700, 0.8) * 0.7, at(hit, 0.035), at(shards(r, 0.3, [(0, 50), (0.3, 8)], 1700), 0.05) * 0.4), "deck")


@sound("champions/rime_q")
def ice_lance(r):
    # The arm drives out at 0.03 s; spikes shoot up every 0.047 s behind the lance.
    drive_ = mix(thump(0.35, 150, 48, 0.1), ice_crack(r, 0.06, 700, 1.4, 7), ice_chirp(r, 0.32, 3600, 210, 0.1) * 0.8)
    row = mix(*[at(spike(r, 760 * 1.06 ** i, 0.7) * (0.85 - 0.07 * i), 0.07 + 0.047 * i) for i in range(9)])
    return room(r, mix(at(drive_, 0.025), row * 0.8, whoosh(r, 0.4, 260, 1300, 0.3) * 0.5), "deck", 0.2)


@sound("champions/rime_q_impact", "hit", 2)
def ice_lance_hit(r):
    return room(r, mix(ice_crack(r, 0.16, 720, 1.5, 12), strike(r, "ice", 330, 0.5, 0.8, 1.5) * 0.8, thump(0.35, 150, 46, 0.1) * 1.1, shards(r, 0.5, [(0, 70), (0.5, 6)], 1500) * 0.7), "deck", 0.2)


@sound("champions/rime_w")
def cryo_field(r):
    # One long breath, then at 0.5 s the ground freezes and keeps working for 3 s.
    d = 2.9
    freeze = scatter(r, d, [(0, 190), (0.4, 80), (1.2, 26), (d, 8)], lambda q: strike(q, "ice", q.uniform(700, 3600), 0.1, 0.95, 0.4), [(0, 1), (0.6, 0.6), (d, 0.15)], 0.6) * 0.42
    under = groan(r, d, slow(r, d, 1.2, 26, 48), 0.7, [(0, 0), (0.3, 0.9), (1.4, 0.45), (d, 0)], HOLLOW) * 0.55
    cold = sweep_filter(white(r, d), slow(r, d, 1.0, 500, 1100), 2.0) * line(d, (0, 0.8), (d, 0)) * 0.6
    snap = mix(ice_crack(r, 0.16, 620, 1.5, 11), thump(0.35, 130, 45, 0.1))
    return room(r, mix(breath(r, 0.75) * 0.9, at(snap, 0.5), at(mix(freeze, under, cold), 0.5)), "cave", 0.18)


@sound("champions/rime_e")
def frost_shell(r):
    # The cold rushes in and the block slams shut (0.12 s), then it creaks until it breaks at 1.25 s.
    rush = breath(r, 0.3) * 0.7
    shut = mix(strike(r, "ice", 260, 1.0, 0.6, 2.0), thump(0.4, 120, 46, 0.12) * 1.2, ice_crack(r, 0.08, 620, 1.4, 8))
    creak = mix(*[at(ice_crack(r, 0.02 + 0.01 * i, 900 + 160 * i, 1.0, 3) * (0.25 + 0.09 * i), 0.4 + 0.15 * i) for i in range(6)])
    hum = swell(r, 1.2, [87.3, 130.8, 174.6], [(0, 0), (0.25, 1), (1.2, 0)], 520) * 0.35
    return room(r, mix(rush, at(shut, 0.12), creak, at(hum, 0.1)), "cave", 0.18)


@sound("champions/rime_shatter", "hit")
def frost_shell_breaks(r):
    burst = mix(ice_crack(r, 0.2, 560, 1.6, 16), strike(r, "ice", 300, 0.6, 0.8, 1.6), thump(0.45, 150, 42, 0.13) * 1.3)
    return room(r, mix(burst, at(shards(r, 0.9, [(0, 110), (0.4, 30), (0.9, 5)], 1500), 0.03) * 0.8, whoosh(r, 0.3, 300, 1600, 0.1) * 0.5), "cave", 0.2)


@sound("champions/rime_freeze", "hit")
def frozen(r):
    # The third step: it closes on them with one hard clack and a ring.
    clack = mix(strike(r, "ice", 520, 0.5, 0.9, 1.2), ice_crack(r, 0.05, 1100, 1.4, 6), thump(0.22, 170, 70, 0.06))
    return room(r, mix(clack, at(ice_chirp(r, 0.3, 3200, 420, 0.08), 0.04) * 0.5, at(strike(r, "ice", 1240, 0.6, 0.7, 0.6), 0.05) * 0.35), "deck", 0.18)


@sound("champions/rime_r", "ult")
def deep_freeze(r):
    # The arm rises for 0.2 s and chops down at 0.3 s; needles race round the rim until it lands (0.6 s).
    d = 0.62
    lift = mix(ice_crack(r, 0.05, 900, 1.2, 5) * 0.6, whoosh(r, 0.24, 160, 700, 0.6) * 0.8)
    chop = mix(lift, at(whoosh(r, 0.12, 1000, 260, 0.6) * 0.7, 0.2), at(mix(ice_crack(r, 0.05, 560, 1.6, 6), thump(0.35, 135, 48, 0.1)), 0.29))
    needles = mix(*[at(spike(r, 1000 + 70 * i, 0.4) * (0.3 + 0.035 * i), 0.08 + 0.0315 * i) for i in range(16)])
    load = groan(r, d, glide(d, 30, 78, 1.5), 0.6, [(0, 0.2), (0.55, 1), (d, 0.6)], HOLLOW) * 0.9
    pull = sweep_filter(white(r, d), glide(d, 500, 2600), 2.4) * line(d, (0, 0.1), (0.58, 0.9), (d, 0)) * 0.7
    return room(r, mix(chop, needles, load, pull), "cave", 0.18)


@sound("champions/rime_r_land", "ult_land")
def deep_freeze_land(r):
    # Glaciers come up from the middle out: three waves in 0.12 s, then a long groan.
    up = mix(boom(r, 1.5, 110, 29, 0.36) * 1.25, ice_crack(r, 0.3, 480, 2.0, 24), at(ice_crack(r, 0.3, 760, 1.5, 20), 0.06) * 0.8,
             at(ice_crack(r, 0.35, 1200, 1.2, 18), 0.12) * 0.6, strike(r, "ice", 170, 1.4, 0.7, 2.4) * 0.8, at(ice_chirp(r, 0.6, 4200, 120, 0.2), 0.01) * 0.7)
    after = groan(r, 1.7, glide(1.7, 46, 24), 0.8, [(0, 0), (0.25, 1), (1.7, 0)], HOLLOW) * 0.7
    return room(r, mix(up, at(after, 0.15), at(shards(r, 1.5, [(0, 80), (1.5, 5)], 1900), 0.1) * 0.7), "hangar", 0.24)


@sound("champions/rime_passive", "soft", 2)
def frostbite(r):
    return room(r, mix(ice_crack(r, 0.1, 1300, 1.2, 8) * 0.8, breath(r, 0.4) * 0.6, strike(r, "ice", 560, 0.4, 0.6, 1.1) * 0.6), "tight")


@sound("champions/rime_fall", "land")
def fall(r):
    # His death: down on his knees at 0.6 s, the pod lid slips off and lands at 1.04 s, and he slumps over it at 1.3 s.
    crack = scatter(r, 1.2, [(0, 5), (0.4, 28), (1.2, 12)], lambda q: ice_crack(q, 0.04, q.uniform(600, 1600), 1.2, 4), [(0, 0.5), (1.2, 1)], 0.5) * 0.6
    knees = mix(thump(0.25, 130, 55, 0.07), strike(r, "plate", 210, 0.25, 0.7, 0.4) * 0.5) * 0.6
    lid = mix(strike(r, "plate", 158, 0.7, 0.7, 0.6), strike(r, "iron", 142, 0.5, 0.6, 0.5) * 0.6) * 0.6
    body = mix(thump(0.4, 120, 43, 0.11) * 1.2, strike(r, "ice", 240, 0.6, 0.7, 1.6) * 0.7, strike(r, "plate", 150, 0.6, 0.7, 0.6) * 0.6)
    return room(r, mix(groan(r, 1.2, glide(1.2, 60, 28), 0.7, None, HOLLOW) * 0.6, at(crack, 0.1), at(knees, 0.6), at(lid, 1.04), at(body, 1.3),
                       at(shards(r, 0.9, [(0, 70), (0.9, 5)], 1700), 1.3) * 0.7), "cave", 0.18)
