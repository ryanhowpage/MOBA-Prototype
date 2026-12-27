"""Moon Gate (Airlock): a plucked zither, paper folded sharp, one low temple
drum, and water in a bamboo pipe. Slots and timing are Airlock's own
(kits/airlock.py)."""
from build import sound
from studio import *
from kits.skins._burning import fit

ID = "skins/airlock_moon_gate_"

## Five notes, low to high.
FIVE = [146.8, 164.8, 220.0, 246.9, 293.7, 329.6, 440.0, 493.9, 587.3, 659.3, 880.0]


def pluck(r, f, d=0.9, hard=0.7, bend=0.0):
    """A silk string over a wooden bridge: plucked, and pressed `bend` up."""
    n = n_of(d)
    size = SR / f
    whole = int(size)
    exc = np.zeros(n)
    k = min(whole, n)
    exc[:k] = lp(r.standard_normal(k), 1800 + 5200 * hard, 1) * 0.8
    exc[:k] -= np.mean(exc[:k])
    # Plucked near the bridge: every fifth part of the string is still.
    comb = int(size * 0.18)
    exc[comb:k + comb] -= exc[:k].copy()[:max(0, min(k, n - comb))] * 0.8 if k + comb <= n else 0
    a = np.zeros(whole + 2)
    a[0] = 1.0
    keep = 0.5 * 10 ** (-3.0 / (f * 1.9))
    frac = size - whole
    a[whole] = -keep * (2 * (1 - frac))
    a[whole + 1] = -keep * (2 * frac)
    x = lp(lfilter([1.0], a, exc), 5200, 1)
    if bend:
        t = tt(d)
        warp = np.cumsum(1 + bend * np.clip((t - 0.09) / 0.12, 0, 1))
        x = np.interp(np.clip(warp, 0, n - 1), np.arange(n), x)
    body = strike(r, "wood", 210, 0.12, 0.8, 1.2) * 0.25 + 0
    return ease_out(mix(x * decay(d, d * 0.42, 0.0006) * 0.9, body, smack(r, 0.02, 1500, 6000, 0.003) * 0.25), 0.25)


def run(r, notes, gap=0.03, d=0.7, hard=0.8):
    """A fingernail drawn over the strings."""
    return mix(*[at(pluck(r, f, d, hard) * (0.6 + 0.4 * i / max(len(notes) - 1, 1)), gap * i) for i, f in enumerate(notes)])


def fold(r, d=0.12, f=2300, open_=False):
    """Stiff paper folded, or a fan snapped open: a row of small dry creases."""
    n = 9
    times = np.linspace(0, d, n) ** 1.0
    ticks = mix(*[at(bp(white(r, 0.012), f * 0.6, f * 2.6) * decay(0.012, 0.0025, 0.0003) * 2.0 * (0.5 + 0.5 * (i / n if open_ else 1 - i / n)), t) for i, t in enumerate(times)])
    sheet = bp(white(r, d + 0.05), 900, 5200) * bell(d + 0.05, 0.7 if open_ else 0.3, 1.2) * 0.8
    return mix(ticks, sheet, at(smack(r, 0.03, 900, 6500, 0.005) * 0.8, d))


def drum(r, f=82.0, d=1.0, a=1.0):
    """The temple drum: one big skin on a hollow tree."""
    skin = tone(f * (1 + 0.35 * np.exp(-tt(d) / 0.03))) * decay(d, d * 0.22, 0.002) + tone(np.full(n_of(d), f * 1.59)) * decay(d, d * 0.12, 0.002) * 0.45 + tone(np.full(n_of(d), f * 2.14)) * decay(d, d * 0.09, 0.002) * 0.4
    return ease_out(mix(drive(skin, 1.3), smack(r, 0.05, 250, 2600, 0.01) * 0.6, strike(r, "wood", 260, 0.12, 0.6, 1.4) * 0.4), 0.3) * a


def drops(r, d, rate=16, amp=None):
    """Water running thin through bamboo."""
    def one(q):
        k = 0.06
        f = q.uniform(700, 1700)
        return tone(glide(k, f, f * q.uniform(1.25, 1.7))) * decay(k, 0.014, 0.002) * 0.7
    return mix(scatter(r, d, rate, one, amp or [(0, 0.6), (d, 0.2)], 0.4), bp(pink(r, d), 900, 3200) * line(d, (0, 0.3), (d, 0)) * 0.35)


def knock(r, f=420, a=1.0):
    """The bamboo pipe tips over and knocks its stone."""
    return mix(strike(r, "wood", f, 0.2, 0.85, 1.5), strike(r, "wood", f * 2.6, 0.08, 0.95, 0.8) * 0.5, tone(np.full(n_of(0.1), f * 0.62)) * decay(0.1, 0.03, 0.001) * 0.5) * a


@sound(ID + "attack", "attack", 2)
def attack(r):
    f = float(r.choice([440.0, 493.9]))
    return fit(room(r, mix(whoosh(r, 0.15, 480, 2300, 0.6, 1.3, 0.4) * 0.8, at(fold(r, 0.05, 2600), 0.02), at(pluck(r, f, 0.3, 0.9), 0.05) * 0.7, at(thud(0.14, 190, 85, 0.035), 0.05) * 0.7), "tight"), 0.32)


@sound(ID + "q")
def pressure_cut(r):
    # Two brush strokes cross at 0.05 s; the ink flies.
    brush = sweep_filter(white(r, 0.3), glide(0.3, 3200, 1300), 1.4) * line(0.3, (0, 0), (0.05, 1), (0.3, 0)) * 1.3
    return fit(room(r, mix(brush, at(fold(r, 0.05, 2800), 0.0), at(mix(pluck(r, 587.3, 0.6, 1.0), at(pluck(r, 440.0, 0.6, 1.0), 0.03), smack(r, 0.05, 900, 7000, 0.008), thud(0.22, 210, 74, 0.05)), 0.05), at(drops(r, 0.3, 26), 0.16) * 0.5), "deck"), 0.68)


@sound(ID + "q_impact", "hit", 2)
def cut_hit(r):
    return fit(room(r, mix(fold(r, 0.03, 2400), smack(r, 0.06, 500, 6500, 0.012), thud(0.17, 165, 68, 0.045), pluck(r, float(r.choice([659.3, 587.3])), 0.25, 1.0) * 0.4), "tight"), 0.3)


@sound(ID + "w")
def overpressure(r):
    # The moon comes up behind them on a run of strings. It goes off at 0.25 s.
    return fit(room(r, mix(run(r, FIVE[2:9], 0.032, 0.5), suck(r, 0.26, 220, 2000, 2.0) * 0.8, fold(r, 0.1, 2000, True) * 0.5), "deck"), 0.62)


@sound(ID + "passive_vent_blast", "land", 2)
def vent_blast(r):
    # The drum, and every blossom blown off the branch.
    petals = sweep_filter(white(r, 0.7), glide(0.7, 3600, 1300), 1.2) * slow(r, 0.7, 24, 0.2, 1.0) * line(0.7, (0, 0), (0.03, 1), (0.7, 0))
    return fit(room(r, mix(drum(r, 74, 0.9, 1.4), smack(r, 0.07, 300, 5500, 0.014) * 0.8, petals * 0.9, at(pluck(r, 220, 0.6, 0.9), 0.01) * 0.5), "hangar", 0.12), 0.95)


@sound(ID + "w_impact", "hit", 2)
def thrown(r):
    return fit(room(r, mix(whoosh(r, 0.28, 220, 1000, 0.3, 0.8, 0.9) * 0.9, thud(0.22, 140, 56, 0.06), fold(r, 0.09, 1700) * 0.6), "tight"), 0.32)


@sound(ID + "e")
def vent_drag(r):
    # It folds itself flat and is through the gate; water after it.
    return fit(room(r, mix(fold(r, 0.12, 2200), whoosh(r, 0.3, 260, 1500, 0.55, 1.1, 0.6), suck(r, 0.32, 180, 1700, 1.3) * 0.9, at(pluck(r, 329.6, 0.5, 0.8, 0.12), 0.04) * 0.7, at(drops(r, 0.3, 24), 0.2) * 0.5), "deck"), 0.58)


@sound(ID + "passive_vent_drag", "land")
def dragged(r):
    # Hauled over gravel, stopped at 0.13 s by the pipe's knock.
    return fit(room(r, mix(rubble(r, 0.2, 700) * 0.5, whoosh(r, 0.2, 300, 1200, 0.6, 1.0, 0.7) * 0.6, at(mix(knock(r, 380, 1.1), thud(0.3, 135, 48, 0.08)), 0.13), at(drops(r, 0.35, 22), 0.2) * 0.6), "deck"), 0.62)


@sound(ID + "r", "ult")
def outer_door(r):
    # Both fans go up, and the drum is struck at 0.22 s, once.
    return fit(room(r, mix(fold(r, 0.16, 2000, True) * 0.7, whoosh(r, 0.23, 130, 620, 0.85, 1.0, 0.8) * 0.7, at(mix(drum(r, 62, 1.3, 1.6), thud(0.4, 110, 40, 0.12)), 0.215), at(run(r, [440.0, 329.6, 293.7, 220.0, 146.8], 0.05, 0.9, 0.7), 0.24) * 0.6), "hangar", 0.16), 1.55)


@sound(ID + "passive_door_close", "land")
def door_close(r):
    # The garden wall goes up tile by tile and the round gate shuts at 0.27 s.
    tiles = mix(*[at(mix(strike(r, "stone", 520 - 22 * i, 0.12, 0.8, 1.0), thud(0.1, 200, 90, 0.025) * 0.5), 0.06 + 0.024 * i) for i in range(8)])
    shut = mix(strike(r, "stone", 170, 0.4, 0.8, 1.6), drum(r, 82, 0.6, 0.9), knock(r, 330, 0.7))
    return fit(room(r, mix(groan(r, 0.24, glide(0.24, 60, 120), 0.4, None, (260, 600, 1300)) * 0.4, tiles * 0.8, at(shut, 0.27), at(pluck(r, 293.7, 0.6, 0.7), 0.45) * 0.6), "hangar", 0.12), 1.05)


@sound(ID + "r_alarm", "soft")
def alarm(r):
    # The last second: the bamboo pipe knocks four times, one to a flash.
    return fit(room(r, mix(*[at(mix(knock(r, 470), pluck(r, 587.3 if i % 2 == 0 else 440.0, 0.2, 0.9) * 0.6), 0.25 * i) for i in range(4)]), "deck"), 1.0, 0.1)


@sound(ID + "passive_door_open", "land")
def door_open(r):
    # The wall sinks, the pipe pours itself out.
    sink = mix(*[at(strike(r, "stone", 300 - 22 * i, 0.2, 0.7, 1.2), 0.18 + 0.03 * i) * 0.6 for i in range(5)])
    return fit(room(r, mix(knock(r, 360), groan(r, 0.3, glide(0.3, 120, 55), 0.4, None, (260, 600, 1300)) * 0.4, sink, at(drops(r, 0.8, [(0, 40), (0.8, 6)], [(0, 1), (0.8, 0.1)]), 0.12) * 1.0, at(run(r, FIVE[3:8], 0.06, 0.6, 0.6), 0.1) * 0.6), "hangar", 0.12), 1.15)


@sound(ID + "passive", "soft")
def cut_off(r):
    return fit(room(r, mix(pluck(r, 293.7, 0.5, 0.6, 0.06), at(fold(r, 0.05, 2200), 0.02) * 0.4, at(drops(r, 0.2, 20), 0.12) * 0.5), "deck"), 0.5)


@sound(ID + "fall", "land")
def fall(r):
    # Fans open (0.1) and fold (0.29 to 0.61), it kneels (0.78), sits (1.06), bows its head to
    # the deck (1.46), and three blossoms land, one string each.
    kneel = mix(thud(0.2, 160, 66, 0.05), strike(r, "plate", 330, 0.2, 0.6, 0.3) * 0.4, cloth(r, 0.25, 0.8) * 0.5)
    bow = mix(drum(r, 66, 0.55, 1.1), strike(r, "wood", 280, 0.15, 0.7, 1.2) * 0.5, cloth(r, 0.2, 0.8) * 0.4)
    ends = mix(*[at(pluck(r, f, 0.4, 0.4), 0.08 * i) for i, f in enumerate([440.0, 329.6, 293.7])])
    return fit(room(r, mix(at(fold(r, 0.16, 2100, True), 0.08) * 0.7, at(fold(r, 0.28, 1900), 0.3) * 0.7, at(kneel, 0.72) * 0.8, at(cloth(r, 0.3, 0.6), 0.95) * 0.4, at(bow, 1.42) * 1.2, at(ends, 1.44) * 0.6), "hangar", 0.12), 1.95, 0.15)
