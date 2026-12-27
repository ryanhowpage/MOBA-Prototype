"""Siege Engineer (Sapper's Deep Space skin): oak that creaks, iron that clanks,
a rope fuse that hisses, and kegs of black powder that go off with one deep thump."""
from kits.skins._engines import rock, tail_off
from build import sound
from studio import *

NAME = "skins/sapper_siege_engineer_"
BODY_DOWN = 1.14  # his shield tips over backward with him on it


def siege(slot, kind="cast", takes=1):
    def add(fn):
        one = lambda r: tail_off(fn(r))
        one.__module__ = fn.__module__  # build.py names the kit after it
        sound(NAME + slot, kind, takes)(one)
        return fn
    return add


def oak(r, f=150, d=0.35, size=1.0):
    """A heavy beam struck: wood with weight behind it."""
    return mix(strike(r, "wood", f / size ** 0.5, d, 0.7, 1.1), strike(r, "wood", f * 2.3, d * 0.4, 0.8, 0.8) * 0.45,
               thump(0.25 * size ** 0.4, 140 / size ** 0.3, 50, 0.07 * size) * 0.9, smack(r, 0.04, 400, 3600, 0.009) * 0.6)


def creak(r, d, f=150, amp=None):
    """Timber taking a load: it sticks, slips and sticks."""
    n = max(3, int(d * 26))
    ts = np.sort(r.random(n)) * d
    ticks = mix(*[at(strike(r, "wood", f * q, 0.07, 0.8, 0.9) * r.uniform(0.3, 1.0), float(t)) for t, q in zip(ts, r.uniform(2.6, 4.4, n))])
    return mix(groan(r, d, glide(d, f * 0.6, f * 0.86), 0.95, amp or [(0, 0), (d * 0.3, 1), (d, 0)], (330, 760, 1500)) * 0.8, cut(ticks, d) * 0.6)


def iron(r, f=210, d=0.4):
    return mix(strike(r, "iron", f, d, 0.9, 0.45), strike(r, "plate", f * 2.6, d * 0.45, 0.9, 0.3) * 0.45, thump(0.18, 150, 60, 0.05) * 0.6)


def rope_fuse(r, d, amp=None):
    """Black match in hemp: a dry hiss that spits."""
    spit = scatter(r, d, 75, lambda q: bp(white(q, 0.018), 1500, 7000) * decay(0.018, 0.004, 0.0003) * 2.2, None, 0.5)[:n_of(d)]
    return (gas(r, d, 3000, 0.6) * 0.55 + spit * 0.55 + bp(white(r, d), 900, 2600) * slow(r, d, 16, 0.1, 0.8) * 0.25) * line(d, *(amp or [(0, 0), (0.04, 1), (d * 0.7, 0.8), (d, 0)]))


def keg(r, size=1.0, d=0.9):
    """One deep thump of loose powder, then staves and nails coming down."""
    body = boom(r, d, 84 / size ** 0.35, 27 / size ** 0.3, 0.22 * size)
    burst_ = mix(oak(r, 130, 0.25, size) * 0.7, smack(r, 0.09, 220, 3600, 0.02) * 0.9)
    staves = scatter(r, 0.55, 14 * size, lambda q: strike(q, "wood", q.uniform(330, 820), 0.1, 0.8, 0.9), [(0, 1), (0.55, 0.2)], 0.35)
    nails = scatter(r, 0.6, 22 * size, lambda q: strike(q, "steel", q.uniform(1700, 3600), 0.09, 0.8, 0.5), [(0, 0.8), (0.6, 0.1)], 0.35)
    return mix(body * 1.4, burst_, lp(white(r, d), 900) * decay(d, 0.13 * size, 0.004) * 0.9, at(staves, 0.12) * 0.4, at(nails, 0.16) * 0.22)


@siege("attack", "attack", 2)
def attack(r):
    # The ram's iron cap on the end of an oak beam.
    return room(r, mix(whoosh(r, 0.17, 120, 560, 0.8, 0.9) * 0.8, at(mix(oak(r, 128 * r.uniform(0.95, 1.05), 0.3), iron(r, 190 * r.uniform(0.96, 1.05), 0.3) * 0.7), 0.035)), "tight")


@siege("q")
def shaped_charge(r):
    # A keg is rammed home at 0.18 s and its fuse catches.
    return room(r, mix(whoosh(r, 0.2, 110, 520, 0.85) * 0.6, at(mix(oak(r, 112, 0.4, 1.3), iron(r, 240, 0.25) * 0.4), 0.17), at(creak(r, 0.22, 170), 0.24) * 0.5, at(rope_fuse(r, 0.5), 0.32) * 0.6), "deck")


@siege("passive_cone_blow", "land")
def cone_blow(r):
    return room(r, mix(keg(r, 1.15, 1.0), whoosh(r, 0.45, 150, 1100, 0.2, 0.6, 0.9) * 0.7), "deck")


@siege("w")
def blast_jump(r):
    # A small keg under his boots; the timber groans as he goes up.
    return room(r, mix(keg(r, 0.7, 0.6), at(whoosh(r, 0.36, 180, 800, 0.4), 0.04) * 0.7, at(creak(r, 0.28, 190), 0.08) * 0.5), "deck")


@siege("passive_blast_jump_land", "land")
def blast_jump_land(r):
    return room(r, mix(rock(r, 1.2, 150), iron(r, 160, 0.35) * 0.6, at(keg(r, 0.8, 0.8), 0.015) * 0.95), "deck")


@siege("e")
def portcullis(r):
    # The grate runs down its chain and its spikes bite the floor at 0.12 s.
    fall = mix(chain(r, 0.16, 60, 1200, 1.4) * 0.6, whoosh(r, 0.15, 160, 700, 0.9) * 0.5)
    bite = mix(iron(r, 132, 0.6) * 1.1, *[at(strike(r, "iron", 250 + 36 * i, 0.3, 0.9, 0.4), 0.012 * i) * 0.4 for i in range(4)], rock(r, 1.0, 190) * 0.6)
    return room(r, mix(fall, at(bite, 0.12), at(rope_fuse(r, 0.35), 0.38) * 0.4), "deck")


@siege("passive_mat_blow", "land")
def mat_blow(r):
    # The keg bursts behind the grate: iron bars ring and fly.
    bars = mix(*[at(iron(r, 200 + 55 * i, 0.4), 0.05 + 0.07 * i) * 0.6 ** i for i in range(4)])
    return room(r, mix(keg(r, 1.0, 0.9), bars * 0.7, at(chain(r, 0.3, 34, 1300, 1.2), 0.18) * 0.35), "deck")


@siege("r", "ult")
def controlled_demolition(r):
    # The keg is slapped on at 0.14 s, wedged tight, then the ram drives it home at 0.47 s.
    wedge = mix(*[at(oak(r, 200 + 22 * i, 0.12, 0.6), 0.06 * i) * (0.4 + 0.12 * i) for i in range(4)])
    return room(r, mix(whoosh(r, 0.2, 130, 600, 0.6) * 0.6, at(oak(r, 118, 0.3, 1.3), 0.13), at(wedge, 0.23), at(mix(iron(r, 118, 0.6), oak(r, 90, 0.5, 1.7)), 0.47), at(creak(r, 0.35, 120), 0.5) * 0.6, at(rope_fuse(r, 0.8), 0.52) * 0.7), "hangar", 0.16)


@siege("passive_demo_plant", "soft")
def demo_plant(r):
    return room(r, mix(oak(r, 210, 0.15, 0.7) * 0.5, creak(r, 0.2, 180) * 0.5, at(rope_fuse(r, 0.6), 0.05)), "tight")


@siege("passive_demo_tick", "soft", 2)
def demo_tick(r):
    # A length of rope goes at once, with a knock from the keg.
    return room(r, mix(rope_fuse(r, 0.3, [(0, 1), (0.1, 0.8), (0.3, 0)]) * 1.2, ignite(r, 0.15, 0.4) * 0.5, oak(r, 260, 0.1, 0.6) * 0.5), "tight")


@siege("passive_demo_drop", "soft")
def demo_drop(r):
    # The keg comes loose and rolls.
    roll = mix(*[at(oak(r, 175 + 22 * i, 0.2, 0.9 - 0.12 * i), t) * g for i, (t, g) in enumerate([(0, 1), (0.15, 0.6), (0.25, 0.4), (0.32, 0.25)])])
    return room(r, mix(roll, at(rope_fuse(r, 0.25, [(0, 0.7), (0.25, 0)]), 0.02) * 0.4), "tight")


@siege("passive_demo_blow", "ult_land")
def demo_blow(r):
    # One deep powder thump that shakes the wall down.
    wall = mix(*[at(rock(r, 1.4 - 0.12 * i, r.uniform(110, 190)), 0.3 + 0.13 * i + r.uniform(0, 0.04)) * (0.75 - 0.1 * i) for i in range(4)])
    return room(r, mix(keg(r, 2.0, 1.3) * 1.2, at(boom(r, 1.3, 62, 23, 0.4), 0.03), at(creak(r, 0.5, 95), 0.1) * 0.5, wall, at(rubble(r, 0.7, 330), 0.45) * 0.45), "hangar", 0.2)


@siege("passive_hammer_ready", "soft")
def hammer_ready(r):
    # Pitch on the ram's head takes the flame.
    return room(r, mix(ignite(r, 0.24, 0.55) * 0.9, fire(r, 0.45, 0.4, [(0, 0.8), (0.45, 0)]) * 0.7, creak(r, 0.16, 210) * 0.35), "tight")


@siege("passive_hammer", "hit")
def hammer(r):
    return room(r, mix(oak(r, 104, 0.4, 1.5), iron(r, 150, 0.5) * 0.8, at(boom(r, 0.4, 95, 40, 0.09), 0.012) * 0.8, at(fire(r, 0.3, 0.6, [(0, 1), (0.3, 0)]), 0.02) * 0.4), "deck")


@siege("passive_charge_stuck", "soft")
def charge_stuck(r):
    # The keg's spike goes in, then the fuse burns down louder to a spit.
    return room(r, mix(oak(r, 230, 0.16, 0.7), iron(r, 420, 0.15) * 0.4, at(rope_fuse(r, 1.15, [(0, 0.35), (0.6, 0.55), (1.05, 1.0), (1.15, 0.2)]), 0.12) * 0.7), "tight")


@siege("passive_charge_blow", "hit")
def charge_blow(r):
    return room(r, keg(r, 0.7, 0.6), "deck")


@siege("fall", "land")
def fall(r):
    # The ram slips (0.29 s), he leans on his shield, it tips and lands (1.14 s) with him; a keg drops and rolls off (1.0 to 1.57 s).
    slip = mix(oak(r, 190, 0.25, 0.9) * 0.6, at(iron(r, 260, 0.3), 0.04) * 0.4)
    tip = creak(r, 0.7, 110, [(0, 0.2), (0.45, 1), (0.7, 0.4)])
    down = mix(oak(r, 92, 0.5, 2.0) * 1.2, iron(r, 140, 0.6) * 0.7, cloth(r, 0.3, 1.3) * 0.7, rock(r, 0.8, 160) * 0.4)
    roll = mix(*[at(oak(r, 230 + 18 * i, 0.15, 0.7), t) * g for i, (t, g) in enumerate([(0, 0.7), (0.09, 0.5), (0.24, 0.35), (0.38, 0.25), (0.54, 0.18)])])
    return room(r, mix(at(slip, 0.27), at(tip, 0.4) * 0.7, at(down, BODY_DOWN), at(roll, 1.02) * 0.7), "deck")
