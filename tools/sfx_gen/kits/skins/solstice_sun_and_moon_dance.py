"""Sun And Moon Dance, Solstice's Deep Space skin: bells on the wrists, hand
drums, and two fans. Day rings high and night an octave lower."""
from build import sound
from studio import *
from kits.skins._festival import *

NAME = "skins/solstice_sun_and_moon_dance_"
E5 = 659.3
SCALE = [E5 * x for x in (1.0, 1.0595, 1.3348, 1.4983, 1.7818, 2.0)]


def pluck(r, f, d=0.55):
    """One string of a long zither."""
    x = mix(tone(np.full(n_of(d), f)) * decay(d, 0.16, 0.001), tone(np.full(n_of(d), f * 2.003)) * decay(d, 0.10, 0.001) * 0.6, tone(np.full(n_of(d), f * 3.01)) * decay(d, 0.05, 0.001) * 0.4, strike(r, "wood", f * 1.4, 0.05, 0.9, 0.6) * 0.35)
    return fade(x)


def run(r, notes, step, f=1.0, d=0.5):
    return mix(*[at(pluck(r, SCALE[n] * f, d), step * i) * 0.95 ** i for i, n in enumerate(notes)])


def day(r, big=1.0):
    return mix(fan(r) * big, jingle(r, 3000, 0.4, 0.16) * 0.7)


def night(r, big=1.0):
    return mix(fan(r, True, 11, 0.12) * big * 0.9, jingle(r, 1550, 0.55, 0.24) * 0.8)


@sound(NAME + "attack", "attack", 3)
def attack(r):
    return room(r, mix(fan(r, True, 7, 0.045) * 0.8, silk(r, 0.15, 900, 5600) * 0.7, at(jingle(r, 2700, 0.25, 0.09), 0.03) * 0.6), "tight", 0.18)


@sound(NAME + "q")
def q(r):
    return room(r, mix(day(r), at(whoosh(r, 0.35, 700, 3600, 0.25, 1.8, 0.2), 0.05) * 1.2, at(run(r, (3, 5), 0.06), 0.06) * 0.6, tek(r, 520) * 0.5), "deck")


@sound(NAME + "q_night")
def q_night(r):
    return room(r, mix(night(r), at(whoosh(r, 0.45, 420, 2300, 0.3, 1.8, 0.3), 0.05) * 1.2, at(run(r, (3, 1, 0), 0.07, 0.5), 0.06) * 0.7, dum(r, 105, 0.3) * 0.5), "deck")


@sound(NAME + "q_impact", "hit", 2)
def q_impact(r):
    return room(r, mix(fan(r, True, 6, 0.03), tek(r, 480), thud(0.2, 200, 88, 0.045) * 0.9, jingle(r, 3100, 0.3, 0.10) * 0.6), "tight")


@sound(NAME + "q_night_impact", "hit", 2)
def q_night_impact(r):
    return room(r, mix(fan(r, False, 8, 0.06) * 0.9, dum(r, 100, 0.28), jingle(r, 1600, 0.4, 0.16) * 0.7), "tight")


@sound(NAME + "q_dual_impact", "hit", 2)
def q_dual_impact(r):
    return room(r, mix(fan(r, True, 6, 0.03), dum(r, 104, 0.28) * 0.9, jingle(r, 3100, 0.3, 0.10) * 0.5, at(jingle(r, 1600, 0.4, 0.14), 0.05) * 0.6), "tight")


@sound(NAME + "w")
def w(r):
    # The gold fan opens over the spot, leaf by leaf, and at 0.5 s the light comes down.
    return room(r, mix(run(r, (0, 1, 2, 3, 5), 0.09, 1.0, 0.5) * 0.6, fan(r, True, 13, 0.42) * 0.7, at(mix(fire(r, 0.55, 0.6) * 0.5, tek(r, 480) * 0.8, dum(r, 110, 0.35) * 0.7, jingles(r, 0.45, 26, 3000, [(0, 1), (0.45, 0)]) * 0.6), 0.5)), "deck")


@sound(NAME + "w_night")
def w_night(r):
    return room(r, mix(run(r, (5, 3, 2, 1, 0), 0.10, 0.5, 0.6) * 0.75, fan(r, True, 13, 0.5) * 0.6, swell(r, 0.95, [SCALE[0] * 0.5, SCALE[3] * 0.5], [(0, 0), (0.7, 1), (0.95, 0)], 1500) * 0.5), "deck")


@sound(NAME + "w_night_land", "land")
def w_night_land(r):
    # Silver fans snap up all round and hold.
    snaps = mix(*[at(fan(r, True, 6, 0.04), 0.022 * i) * (1 - 0.09 * i) for i in range(6)])
    return room(r, mix(snaps * 0.8, dum(r, 86, 0.5), thud(0.3, 150, 62, 0.08) * 0.7, jingle(r, 1250, 0.9, 0.35) * 0.7, at(run(r, (0, 3), 0.06, 0.5, 0.7), 0.05) * 0.5), "deck")


@sound(NAME + "e")
def e(r):
    # Both fans shut and she is not behind them.
    return room(r, mix(fan(r, False, 11, 0.09), silk(r, 0.4, 600, 4600, 0.3) * 1.1, at(jingles(r, 0.25, 22, 2600, [(0, 1), (0.25, 0)]), 0.05) * 0.6, run(r, (5, 2), 0.05, 1.0, 0.35) * 0.4), "tight")


@sound(NAME + "e_land", "land")
def e_land(r):
    return room(r, mix(dum(r, 98, 0.4), day(r) * 0.8, at(night(r), 0.06) * 0.8, silk(r, 0.4, 400, 3400, 0.2) * 0.9, at(run(r, (0, 3, 5), 0.05), 0.02) * 0.4), "deck")


@sound(NAME + "r", "ult")
def ultimate(r):
    # Both fans go up, both bells ring, and the drums take the dance to its end.
    d = 1.9
    beats = [(0.0, 1.0, 0), (0.24, 0.6, 1), (0.36, 0.6, 1), (0.48, 0.9, 0), (0.72, 0.6, 1), (0.84, 0.6, 1), (0.96, 0.9, 0), (1.08, 0.6, 1), (1.14, 0.6, 1), (1.2, 0.7, 1), (1.32, 1.0, 0)]
    drums = mix(*[at(tek(r, 520) if k else dum(r, 90), t) * a for t, a, k in beats])
    song = mix(run(r, (5, 4, 3, 2, 1, 2, 3, 4, 5), 0.12, 1.0, 0.6), run(r, (0, 0, 3, 0, 1, 3), 0.24, 0.5, 0.8) * 0.8)
    return room(r, mix(day(r), at(night(r), 0.05), drums * 0.8, at(song, 0.06) * 0.55, twirl(r, d, 2, 6, amp=[(0, 0.4), (0.4, 1), (d, 0)]) * 0.6, burst(r, 0.6, 145, 54, 0.11) * 0.6, jingles(r, d - 0.3, 14, 2700, [(0, 1), (d - 0.3, 0.1)]) * 0.4, at(jingle(r, 1550, 0.6, 0.35), 1.32) * 0.5), "hangar", 0.2)


@sound(NAME + "passive_day", "soft")
def passive_day(r):
    return room(r, mix(day(r, 0.8), at(run(r, (2, 3, 5), 0.07), 0.04) * 0.7), "deck")


@sound(NAME + "passive_night", "soft")
def passive_night(r):
    return room(r, mix(night(r, 0.8), at(run(r, (3, 1, 0), 0.08, 0.5, 0.6), 0.04) * 0.9), "deck")


@sound(NAME + "passive_dual", "soft")
def passive_dual(r):
    return room(r, mix(day(r, 0.7), at(night(r, 0.7), 0.06), at(mix(run(r, (2, 3, 5), 0.07), run(r, (3, 1, 0), 0.07, 0.5, 0.6)), 0.04) * 0.6), "deck")


@sound(NAME + "fall", "land")
def fall(r):
    # She turns once and trips at 0.56 s; the bell drops at 1.17, the sun's fan at 1.2, she is down at 1.3 with the moon's fan, and the bell rolls to a stop.
    rolls = mix(*[at(jingle(r, 2500 - 25 * i, 0.22, 0.10), 1.17 + 0.5 * (1 - 0.86 ** i)) * 0.88 ** i for i in range(13)])
    return room(r, mix(run(r, (5, 3, 2, 1), 0.15, 1.0, 0.7) * 0.55, at(cloth(r, 0.3, 0.6), 0.56) * 0.6, at(mix(dum(r, 84, 0.4), cloth(r, 0.4, 0.8)), 1.3), at(fan(r, True, 8, 0.07), 1.2) * 0.7, at(fan(r, True, 8, 0.08), 1.33) * 0.6, rolls * 0.7, at(pluck(r, SCALE[0] * 0.5, 0.9), 1.32) * 0.5), "cave", 0.16)
