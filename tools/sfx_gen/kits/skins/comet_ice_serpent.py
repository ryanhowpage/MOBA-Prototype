"""Ice Serpent: a long cold call and ice sliding."""
from build import sound
from kits.skins._ice import *
from studio import *


def call(r, d=1.0, a=240, b=360, c=170, amp=None):
    """The serpent's voice: a whale's note, hollow and cold, that climbs, bends and falls."""
    f = line(d, (0, a), (d * 0.35, b), (d * 0.6, b * 0.94), (d, c)) * (1 + 0.012 * tone(np.full(n_of(d), 5.2)))
    x = tone(f) + 0.45 * tone(f * 2.0) + 0.22 * tone(f * 3.01) + 0.12 * tone(f * 4.98)
    breath = sweep_filter(white(r, d), f * 3.0, 7.0) * 0.8 + sweep_filter(pink(r, d), f * 2, 4.0) * 0.6
    return (x * 0.5 + breath) * line(d, *(amp or [(0, 0), (d * 0.25, 1), (d * 0.7, 0.7), (d, 0)]))


def coil(r, d, lo=600, hi=2100):
    """Scales of ice running over each other, one ring of the body after another."""
    plates = scatter(r, d, [(0, 34), (d * 0.5, 70), (d, 26)], lambda q: strike(q, "ice", q.uniform(900, 2300), 0.06, 0.9, 0.4), [(0, 0.4), (d * 0.5, 1), (d, 0.2)], 0.2)
    return mix(ice_slide(r, d, lo, hi), plates * 0.4)[:n_of(d)]


@sound("skins/comet_ice_serpent_attack", "attack", 3)
def attack(r):
    # A bite: air, then two rows of ice teeth shutting.
    teeth = mix(ice_crack(r, 0.06, 1700, 1.0, 5), at(strike(r, "ice", 980, 0.2, 0.95, 0.9), 0.012) * 0.8, thump(0.2, 180, 70, 0.05) * 0.9)
    return room(r, mix(coil(r, 0.14, 900, 2600) * 0.7, at(teeth, 0.035)), "tight")


@sound("skins/comet_ice_serpent_q")
def spit(r):
    # Its throat snaps at 0.03 s and a small serpent of ice is off, singing as it goes.
    snap = mix(ice_chirp(r, 0.28, 6200, 420, 0.08), ice_crack(r, 0.04, 1500, 1.0, 5) * 0.8, thump(0.2, 200, 80, 0.05) * 0.7)
    song = call(r, 0.6, 620, 980, 430, [(0, 0.2), (0.06, 1), (0.6, 0)]) * 0.75
    return room(r, mix(at(snap, 0.03), at(song, 0.04), at(ice_slide(r, 0.5, 900, 3200, [(0, 1), (0.5, 0)]), 0.04) * 0.6), "deck", 0.2)


@sound("skins/comet_ice_serpent_q_impact", "hit", 2)
def spit_hit(r):
    return room(r, mix(ice_crack(r, 0.12, 1000, 1.1, 9), slab(r, 430, 0.7) * 0.7, at(ice_slide(r, 0.35, 700, 1800, [(0, 1), (0.35, 0)]), 0.03) * 0.5), "tight")


@sound("skins/comet_ice_serpent_w")
@lasts(1.45)
def coma_shell(r):
    # It winds itself up (0 to 0.46 s) and the last ring locks shut.
    wind_ = coil(r, 0.5, 500, 1700)
    rings = mix(*[at(strike(r, "ice", 520 * 0.86 ** i, 0.3, 0.7, 1.2), 0.08 + 0.1 * i) * 0.6 for i in range(4)])
    lock = mix(slab(r, 300, 1.2), at(call(r, 0.9, 150, 196, 131), 0.02) * 0.8)
    return room(r, mix(wind_, rings, at(lock, 0.46)), "cave", 0.2)


@sound("skins/comet_ice_serpent_e")
def tail_lash(r):
    # One full lash of the tail, loudest at 0.2 s, plates flying off the tip.
    lash = mix(whoosh(r, 0.42, 160, 900, 0.48, 1.0, 0.8) * 1.2, coil(r, 0.42, 800, 2900) * 0.9)
    tip = mix(ice_crack(r, 0.08, 1500, 1.2, 7), thump(0.35, 155, 50, 0.1), shards(r, 0.4, [(0, 90), (0.4, 6)], 2400) * 0.6)
    return room(r, mix(lash, at(tip, 0.2)), "deck", 0.18)


@sound("skins/comet_ice_serpent_r", "ult")
@lasts(2.15)
def long_burn(r):
    # The long cold call, and the whole body sliding past for as long as it swims (1.2 s).
    d = 1.8
    env_ = [(0, 0), (0.12, 1), (1.0, 0.85), (1.35, 0.35), (d, 0)]
    voice = mix(call(r, d, 165, 330, 110, env_), at(call(r, 1.5, 247, 494, 165, [(0, 0), (0.3, 0.7), (1.5, 0)]), 0.12) * 0.5)
    body = coil(r, d, 420, 1500) * line(d, *env_)
    wake = north_wind(r, d, 350, 900, 2.5, env_) * 0.9
    start = mix(boom(r, 0.9, 115, 36, 0.22), ice_crack(r, 0.16, 700, 1.4, 11) * 0.8)
    return room(r, mix(start, at(mix(voice * 1.1, body * 0.8, wake), 0.04)), "hangar", 0.24)


@sound("skins/comet_ice_serpent_r_stun", "ult_land")
@lasts(1.40)
def crash(r):
    # A frozen river stopping against a wall.
    pile = mix(*[at(slab(r, 330 * 0.9 ** i, 1.0 + 0.1 * i), 0.055 * i) * (0.9 - 0.12 * i) for i in range(5)])
    return room(r, mix(boom(r, 1.1, 125, 34, 0.28) * 1.1, ice_crack(r, 0.25, 600, 1.8, 18), pile, at(call(r, 0.8, 300, 260, 90, [(0, 1), (0.8, 0)]), 0.05) * 0.6, at(shards(r, 0.9, [(0, 100), (0.9, 5)], 1900), 0.1) * 0.7), "hangar", 0.2)


@sound("skins/comet_ice_serpent_passive_coma_ready", "soft")
@lasts(1.20)
def coma_ready(r):
    # A question from far under the ice.
    return room(r, mix(call(r, 0.9, 330, 523, 494), at(ice_slide(r, 0.3, 1400, 2600), 0.3) * 0.25), "cave", 0.3)


@sound("skins/comet_ice_serpent_fall", "land")
@lasts(1.90)
def fall(r):
    # It freezes from the tail up (done by 0.58 s), hangs, drops at 1.17 s and comes apart: the pieces lie still by 1.55 s.
    freeze = scatter(r, 0.6, [(0, 20), (0.58, 130), (0.6, 10)], lambda q: strike(q, "ice", q.uniform(900, 3400), 0.08, 0.95, 0.4), [(0, 0.3), (0.6, 1)], 0.4) * 0.45
    hang = creak(r, 0.42, 70, 130) * 0.4
    land = mix(slab(r, 230, 1.5), boom(r, 0.7, 115, 42, 0.17) * 0.9, ice_crack(r, 0.2, 700, 1.5, 14), snow_fall(r, 0.8, 1.0) * 0.6)
    rings = mix(*[at(slab(r, 480 * r.uniform(0.8, 1.3), 0.6), 1.27 + 0.07 * i) * (0.5 - 0.08 * i) for i in range(4)])
    return room(r, mix(coil(r, 0.5, 500, 1300) * 0.5, freeze, at(hang, 0.72), at(land, 1.17), rings), "cave", 0.2)


@sound("skins/comet_ice_serpent_death", "land")
@lasts(1.70)
def death(r):
    # The call once more, going down and not coming back up.
    d = 1.7
    return room(r, mix(call(r, d, 330, 294, 82, [(0, 0), (0.15, 1), (0.9, 0.6), (d, 0)]), creak(r, 1.0, 90, 40) * 0.4), "cave", 0.3)
