"""Comet: fast, bright, hollow ice riding a cold wind, and a broken tow chain."""
from build import sound
from studio import *


def wind(r, d, lo=500, hi=2600, peak=0.5, q=2.2):
    """The coma streaming past: thin, whistling air."""
    k = n_of(d * peak)
    f = np.concatenate([np.geomspace(lo, hi, k), np.geomspace(hi, lo, n_of(d) - k)])
    return (sweep_filter(white(r, d), f, q) + 0.5 * sweep_filter(white(r, d), f * 1.51, q * 1.6)) * bell(d, peak, 1.3) * 2.2


def tink(r, f=2900, d=0.5):
    return strike(r, "ice", f, d, 0.9, 1.0)


@sound("attacks/comet", "attack", 3)
def attack(r):
    jab = whoosh(r, 0.13, 500, 2600, 0.75, 1.6, 0.2) * 0.7
    hit = mix(ice_crack(r, 0.09, 1500, 1.0, 6), thump(0.22, 190, 70, 0.06) * 0.9, shards(r, 0.25, [(0, 70), (0.25, 10)], 3000) * 0.7)
    return room(r, mix(jab, at(hit, 0.03)), "tight")


@sound("champions/comet_q")
def ice_shard(r):
    # Rears back for 0.03 s, then the shard is gone.
    snap = mix(ice_crack(r, 0.05, 2000, 0.9, 5), ice_chirp(r, 0.3, 8200, 620, 0.075) * 1.0, thump(0.2, 210, 80, 0.05) * 0.7)
    fly = wind(r, 0.5, 900, 3800, 0.16, 3.2) * 0.7
    return room(r, mix(whoosh(r, 0.06, 400, 1400, 0.8) * 0.4, at(snap, 0.03), at(fly, 0.035), at(shards(r, 0.35, [(0, 40), (0.35, 6)], 3600), 0.06) * 0.35), "deck")


@sound("champions/comet_q_impact", "hit", 2)
def ice_shard_hit(r):
    return room(r, mix(ice_crack(r, 0.12, 1300, 1.0, 10), thump(0.25, 170, 62, 0.07), shards(r, 0.5, [(0, 120), (0.5, 8)], 2800)), "tight")


@sound("champions/comet_w")
def coma_shell(r):
    # The tail curls over (0.08 s) and ice grows shut around him.
    grow = scatter(r, 0.55, [(0, 40), (0.4, 170), (0.55, 60)], lambda q: strike(q, "ice", q.uniform(1300, 4600), 0.08, 0.95, 0.35), [(0, 0.3), (0.45, 1), (0.55, 0.6)], 0.4) * 0.42
    shut = mix(strike(r, "ice", 640, 0.7, 0.7, 1.5), ice_crack(r, 0.06, 1100, 1.2, 5) * 0.7, thump(0.3, 150, 70, 0.09) * 0.8)
    glow = shimmer(r, 1.1, [1174.7, 1568, 1760, 2349], [(0, 0.2), (0.4, 1), (1.1, 0.1)], 26)
    return room(r, mix(wind(r, 0.5, 400, 1700, 0.6) * 0.7, grow, at(shut, 0.46), at(glow, 0.2) * 0.8), "cave", 0.18)


@sound("champions/comet_e")
def tail_spin(r):
    # One full turn in 0.38 s: loudest as the tail comes round to the front.
    turn = mix(whoosh(r, 0.42, 190, 980, 0.45, 1.0, 0.7) * 1.1, wind(r, 0.46, 700, 3200, 0.45, 2.4) * 0.9)
    grit = scatter(r, 0.42, [(0, 30), (0.2, 150), (0.42, 30)], lambda q: strike(q, "ice", q.uniform(1800, 5200), 0.07, 0.95, 0.3), [(0, 0.2), (0.2, 1), (0.42, 0.2)], 0.5) * 0.5
    push = mix(thump(0.4, 150, 50, 0.12), ice_crack(r, 0.12, 1000, 1.3, 7) * 0.6)
    links = chain(r, 0.4, 24, 2600, 0.7, [(0, 0.2), (0.22, 1), (0.4, 0.3)]) * 0.35
    return room(r, mix(turn, grit, at(push, 0.02) * 0.9, links), "deck")


@sound("champions/comet_r", "ult")
def long_burn(r):
    # Lights up in 0.12 s, then up to 1.2 s of flight, tearing past and away.
    lit = mix(boom(r, 0.9, 120, 38, 0.2), ice_crack(r, 0.18, 800, 1.5, 12) * 0.8, ice_chirp(r, 0.4, 6500, 260, 0.12) * 0.8)
    d = 1.75
    env_ = [(0, 0), (0.1, 1), (1.0, 0.8), (1.35, 0.35), (d, 0)]
    jet = sweep_filter(pink(r, d), line(d, (0, 300), (0.25, 1500), (1.2, 900), (d, 300)) * slow(r, d, 15, 0.8, 1.25), 0.8, "lp") * line(d, *env_) * 2.4
    howl = wind(r, d, 700, 3400, 0.3, 4.0) * line(d, *env_) * 1.0
    low = tone(line(d, (0, 62), (0.3, 88), (d, 46)), shape="saw")
    low = lp(low, 260) * line(d, *env_) * 0.8
    wake = scatter(r, d, [(0, 50), (0.4, 110), (d, 25)], lambda q: strike(q, "ice", q.uniform(900, 4200), 0.1, 0.95, 0.4), env_, 0.6) * 0.4
    return room(r, mix(lit, at(mix(jet, howl, low, wake), 0.05)), "hangar", 0.18)


@sound("champions/comet_r_stun", "ult_land")
def long_burn_crash(r):
    # The stun when he hits somebody: a mountain of ice stopping dead.
    return room(r, mix(boom(r, 1.0, 130, 36, 0.26) * 1.1, ice_crack(r, 0.3, 620, 1.8, 22), strike(r, "ice", 310, 0.9, 0.8, 1.8) * 0.7,
                       at(shards(r, 1.1, [(0, 130), (1.1, 6)], 2100), 0.05) * 0.9, at(ice_chirp(r, 0.5, 5200, 180, 0.16), 0.01) * 0.6), "hangar", 0.2)


@sound("champions/comet_passive_coma_ready", "soft")
def coma_ready(r):
    rise = scatter(r, 0.3, [(0, 20), (0.3, 90)], lambda q: strike(q, "ice", q.uniform(2600, 5200), 0.08, 0.8, 0.4), [(0, 0.2), (0.3, 1)], 0.4) * 0.4
    return room(r, mix(rise, at(strike(r, "glass", 1568, 0.9, 0.35, 0.3, 0.003), 0.28) * 0.6, at(strike(r, "glass", 2349, 0.8, 0.35, 0.3, 0.003), 0.36) * 0.45), "cave", 0.16)


@sound("bodies/comet_loop", "loop", 1, True)
def coma_loop(r):
    # What he sounds like up close: cold air streaming and ice ticking.
    d = 6.6
    air = sweep_filter(white(r, d), slow(r, d, 0.8, 700, 1700), 2.4) + 0.6 * sweep_filter(white(r, d), slow(r, d, 0.6, 1900, 3600), 4.0)
    return mix(air * slow(r, d, 0.7, 0.5, 1.0), lp(pink(r, d), 260) * 0.7,
               scatter(r, d, 5, lambda q: strike(q, "ice", q.uniform(1900, 4800), 0.1, 0.8, 0.4), None, 0.5)[:n_of(d)] * 0.10)


@sound("champions/comet_fall", "land")
def fall(r):
    # His death: the wind dies, he hits the ground at 0.7 s and the tail drops in pieces.
    die = wind(r, 0.75, 2200, 2400, 0.1, 2.0) * line(0.75, (0, 0.8), (0.75, 0.1)) * 0.6
    down = mix(boom(r, 0.7, 120, 44, 0.16), ice_crack(r, 0.2, 760, 1.4, 14), shards(r, 0.8, [(0, 100), (0.8, 6)], 2200) * 0.9)
    lumps = mix(*[at(mix(strike(r, "ice", 520 * r.uniform(0.8, 1.5), 0.3, 0.7, 1.0), thump(0.15, 150, 70, 0.04)) * (0.55 - 0.07 * i), 0.8 + 0.067 * i) for i in range(5)])
    return room(r, mix(die, at(down, 0.7), lumps, at(chain(r, 0.35, [(0, 40), (0.35, 6)], 2200), 0.74) * 0.45), "cave", 0.18)
