"""Frozen Knight: ice creaking around steel."""
from build import sound
from kits.skins._ice import *
from studio import *


def bound_steel(r, f=440, d=0.9):
    """A blade that rings and is choked at once by the ice on it."""
    return mix(sword(r, f, d) * line(d, (0, 1), (0.1, 0.55), (d, 0.1)), creak(r, 0.3, 90, 150) * 0.4)


@sound("skins/rime_frozen_knight_attack", "attack", 3)
@lasts(0.36)
def attack(r):
    # A gauntlet cased in ice.
    hit = mix(armor_plate(r, 175, 0.4) * 1.0, slab(r, 300, 1.0) * 0.8, sword(r, 700, 0.3) * 0.3)
    return room(r, mix(whoosh(r, 0.16, 140, 640, 0.8) * 0.7, at(hit, 0.035)), "deck")


@sound("skins/rime_frozen_knight_q")
@lasts(0.85)
def ice_lance(r):
    # A row of swords shoving up through the ice, one every 0.047 s, each a little higher.
    blades = mix(*[at(mix(bound_steel(r, 392 * 1.07 ** i, 0.4), ice_crack(r, 0.03, 1100, 0.9, 3) * 0.6), 0.07 + 0.047 * i) * (0.8 - 0.05 * i) for i in range(9)])
    arm = mix(thump(0.35, 145, 48, 0.1), armor_plate(r, 150, 0.3) * 0.7)
    return room(r, mix(at(arm, 0.025), blades * 0.8, whoosh(r, 0.4, 240, 1100, 0.3) * 0.4), "deck", 0.22)


@sound("skins/rime_frozen_knight_q_impact", "hit", 2)
@lasts(0.50)
def ice_lance_hit(r):
    return room(r, mix(sword(r, 330, 0.6), slab(r, 260, 1.0) * 0.8, ice_crack(r, 0.1, 800, 1.3, 8) * 0.8), "deck", 0.2)


@sound("skins/rime_frozen_knight_w")
@lasts(2.00)
def cryo_field(r):
    # A visor breathes out; at 0.5 s the ground freezes and then groans round his feet for 3 s.
    d = 2.6
    snap = mix(slab(r, 210, 1.4), ice_crack(r, 0.16, 620, 1.5, 11), armor_plate(r, 140, 0.5) * 0.5)
    strain = mix(*[at(creak(r, 0.55, 48 + 9 * i, 100 + 14 * i), t) * a for i, (t, a) in enumerate(((0.1, 0.9), (0.75, 0.7), (1.35, 0.55), (1.9, 0.4)))])
    grow = scatter(r, d, [(0, 120), (0.5, 40), (d, 5)], lambda q: strike(q, "ice", q.uniform(700, 2800), 0.1, 0.95, 0.4), [(0, 1), (d, 0.15)], 0.5) * 0.35
    breath = sweep_filter(air_out(r, 0.7, 1200), np.full(n_of(0.7), 700.0), 1.2) * 1.4
    return room(r, mix(breath, at(mix(snap, strain, grow), 0.5)), "cave", 0.2)


@sound("skins/rime_frozen_knight_e")
@lasts(1.30)
def frost_shell(r):
    # The ice block closes on him: four faces of ice, the last at 0.55 s, and steel ringing inside it.
    faces = mix(*[at(slab(r, 340 * 0.88 ** i, 1.0 + 0.12 * i), 0.05 + 0.165 * i) * (0.6 + 0.12 * i) for i in range(4)])
    inside = lp(sword(r, 294, 1.3), 1500) * 0.8
    return room(r, mix(armor_plate(r, 165, 0.3) * 0.7, faces, creak(r, 0.55, 60, 140) * 0.6, at(inside, 0.56)), "cave", 0.2)


@sound("skins/rime_frozen_knight_r", "ult")
@lasts(1.15)
def deep_freeze(r):
    # The great sword goes up, and comes down at 0.29 s; ice runs along the rim after it (to 0.6 s).
    d = 0.62
    up = mix(armor_plate(r, 185, 0.25) * 0.6, whoosh(r, 0.22, 180, 900, 0.6) * 0.8)
    down = mix(sword(r, 233, 1.0) * 1.1, thump(0.4, 130, 44, 0.12), ice_crack(r, 0.06, 560, 1.5, 6))
    rim = ice_slide(r, d, 2600, 700, [(0, 0.1), (0.55, 1), (d, 0.4)]) * 0.7
    return room(r, mix(up, at(whoosh(r, 0.12, 1200, 300, 0.6) * 0.8, 0.18), at(down, 0.29), rim, creak(r, d, 45, 150) * 0.9), "cave", 0.2)


@sound("skins/rime_frozen_knight_r_land", "ult_land")
@lasts(1.60)
def deep_freeze_land(r):
    # Everything locks at once: a glacier shuts round a hundred swords.
    lock = mix(boom(r, 1.4, 108, 29, 0.35) * 1.2, slab(r, 150, 2.0), ice_crack(r, 0.3, 500, 1.9, 22), at(ice_crack(r, 0.3, 950, 1.4, 16), 0.09) * 0.7)
    steel = mix(*[at(sword(r, f, 1.3), t) * a for f, t, a in ((196, 0.02, 0.8), (311, 0.05, 0.5), (466, 0.09, 0.35))])
    after = mix(*[at(creak(r, 0.7, 70 - 12 * i, 42 - 6 * i, [(0, 0), (0.2, 1), (0.7, 0)]), 0.3 + 0.5 * i) * (0.8 - 0.25 * i) for i in range(3)])
    return room(r, mix(lock, steel, after), "hangar", 0.24)


@sound("skins/rime_frozen_knight_passive", "soft", 2)
@lasts(0.36)
def frostbite(r):
    return room(r, mix(creak(r, 0.32, 110, 190) * 0.9, sword(r, 880, 0.5, 0.4) * 0.35, ice_crack(r, 0.06, 1500, 0.9, 5) * 0.6), "tight")


@sound("skins/rime_frozen_knight_fall", "land")
@lasts(2.20)
def fall(r):
    # The ice bursts off his shoulders at once and lands (0.35 s). The visor drops (0.85 s), the
    # greaves fold (1.17 s), the empty cuirass comes down over them (1.33 s) and rocks once (1.55 s).
    burst_ = mix(ice_crack(r, 0.2, 700, 1.5, 14), slab(r, 280, 1.1), at(shards(r, 0.7, [(0, 80), (0.7, 5)], 1700), 0.03) * 0.7, at(slab(r, 340, 0.7), 0.33) * 0.6)
    visor = mix(armor_plate(r, 420, 0.2) * 0.4, creak(r, 0.2, 140, 90) * 0.3)
    empty = mix(armor_plate(r, 130, 0.9) * 1.1, thump(0.35, 118, 44, 0.1), sword(r, 262, 1.2, 0.5) * 0.35, at(armor_plate(r, 170, 0.5), 0.22) * 0.5, at(armor_plate(r, 210, 0.4), 0.3) * 0.3)
    return room(r, mix(burst_ * 0.8, at(visor, 0.85), at(armor_plate(r, 185, 0.4), 1.17) * 0.6, at(empty, 1.33)), "cave", 0.2)


@sound("skins/rime_frozen_knight_death", "land")
@lasts(1.40)
def death(r):
    # The last breath in a helmet, and the ice letting go of it.
    d = 1.4
    x = air_out(r, d, 900)
    hollow = sum(sweep_filter(x, np.full(n_of(d), f), 7.0) * g for f, g in ((230.0, 1.2), (520.0, 1.0), (1180.0, 0.6)))
    return room(r, mix(hollow, groan(r, d, glide(d, 74, 33), 0.8, [(0, 0), (0.3, 1), (d, 0)], (230, 520, 1180)) * 0.8, at(sword(r, 196, 1.0, 0.3), 0.25) * 0.25), "cave", 0.26)
