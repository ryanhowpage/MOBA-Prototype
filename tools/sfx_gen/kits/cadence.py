"""Cadence: a real lyre wired to a transmitter. Plucked strings, carrier tones and torn static."""
from build import sound
from studio import *

LYRE = [293.7, 349.2, 440.0, 523.3, 587.3, 698.5, 880.0]


def string(r, f=440.0, d=0.9, bright=0.35):
    """One lyre string: warm, round, close to the wood."""
    n = max(2, int(SR / f))
    x = np.zeros(n_of(d))
    x[:n] = lp(r.uniform(-1, 1, n), 900 + 6000 * bright, 2)
    a = np.zeros(n + 2)
    a[0], a[n], a[n + 1] = 1.0, -0.4975, -0.4975
    y = lfilter([1.0], a, x)
    y[-n_of(d * 0.25):] *= np.linspace(1, 0, n_of(d * 0.25))
    y = y / (np.max(np.abs(y)) + 1e-9)
    return mix(y, bp(y, 200, 420) * 0.5, strike(r, "wood", 240, 0.05, 0.5, 1.0) * 0.15)


def strum(r, notes, gap=0.02, d=1.0, bright=0.4):
    return mix(*[at(string(r, f, d, bright) * (0.8 + 0.05 * i), gap * i) for i, f in enumerate(notes)])


def carrier(r, f=880.0, d=0.12):
    """A keyed radio tone through a small horn: clean start, clean stop, a little noise in it."""
    x = tone(np.full(n_of(d), f)) + 0.3 * tone(np.full(n_of(d), f * 2.0)) + 0.12 * tone(np.full(n_of(d), f * 3.0))
    e = np.minimum(1, np.minimum(tt(d), d - tt(d)) / 0.005)
    return bp(x + white(r, d) * 0.25, 500, 4200) * np.clip(e, 0, 1) * 0.45


def static(r, d, amp=None, chop=30.0):
    """A signal torn to pieces: bursts of hiss cut on and off, with a buzz under it."""
    gate = (slow(r, d, chop, 0, 1) > 0.42).astype(float)
    gate = lp(gate, 900, 1)
    x = bp(white(r, d), 1000, 7500) * gate * 1.5 + bp(np.sign(tone(slow(r, d, 18, 90, 170))), 200, 2600) * (1 - gate * 0.5) * 0.35
    return x * line(d, *(amp or [(0, 1), (d * 0.5, 0.6), (d, 0)]))


@sound("attacks/cadence", "attack", 3)
def attack(r):
    k = int(r.integers(2, 5))
    return room(r, mix(string(r, LYRE[k], 0.45, 0.8), at(string(r, LYRE[k + 2], 0.4, 0.8), 0.035) * 0.7, carrier(r, 1175, 0.05) * 0.5, thump(0.1, 210, 110, 0.03) * 0.6), "tight")


@sound("attacks/hit_cadence", "hit", 2)
def hit(r):
    return room(r, mix(string(r, 587.3, 0.25, 1.0), static(r, 0.06) * 0.6, thump(0.12, 200, 90, 0.03) * 0.8), "tight")


@sound("champions/cadence_q")
def carrier_wave(r):
    # Wound up across her chest and flicked out at 0.05 s: a tuned pulse, shedding smaller ones as it goes.
    pulses = mix(*[at(carrier(r, 880, 0.07) * a, t) for a, t in ((1.0, 0.0), (0.6, 0.12), (0.38, 0.24), (0.22, 0.36))])
    return room(r, mix(strum(r, [293.7, 440.0, 587.3, 880.0], 0.014, 1.0, 0.8), at(pulses, 0.045) * 0.9, whoosh(r, 0.3, 500, 1900, 0.2, 1.5, 0.3) * 0.7, at(thump(0.16, 190, 90, 0.05), 0.045) * 0.7), "deck")


@sound("champions/cadence_q_impact", "hit", 2)
def carrier_hit(r):
    # It reaches somebody and hops on.
    return room(r, mix(carrier(r, 1175, 0.06), string(r, 587.3, 0.5, 0.9), at(string(r, 880.0, 0.5, 0.7), 0.05) * 0.6, thump(0.16, 180, 80, 0.045)), "tight")


@sound("champions/cadence_w")
def uptempo(r):
    # A dancing strum over four quick beats; the level bars jump up on the first.
    beat = mix(*[at(mix(thump(0.16, 170, 68, 0.045), strike(r, "wood", 520, 0.06, 0.8, 0.8) * 0.5) * a, t) for a, t in ((1.0, 0.01), (0.6, 0.14), (0.8, 0.27), (0.95, 0.40))])
    return room(r, mix(beat, strum(r, LYRE[:5], 0.018, 0.5, 0.6), at(strum(r, LYRE[2:7], 0.016, 0.5, 0.7), 0.135) * 0.7, at(strum(r, LYRE[1:7], 0.012, 1.0, 0.8), 0.27) * 0.9, at(string(r, 1174.7, 0.8, 0.6), 0.40) * 0.6), "deck")


@sound("champions/cadence_e")
def static_wall(r):
    # The lyre is thrust out like a jammer: its strings are choked and a wall of static tears down the line.
    d = 0.95
    choke = mix(*[strike(r, "wood", f, 0.08, 0.7, 0.7) for f in (294, 349, 440)]) * 0.5
    wall = static(r, d, [(0, 0.6), (0.06, 1), (0.4, 0.7), (d, 0)], 34)
    push = sweep_filter(pink(r, d), line(d, (0, 500), (0.12, 1600), (d, 300)), 1.2) * line(d, (0, 0), (0.08, 1), (d, 0)) * 1.8
    return room(r, mix(choke, at(mix(wall, push, thump(0.3, 160, 60, 0.09)), 0.03)), "deck")


@sound("champions/cadence_e_impact", "hit", 2)
def silenced(r):
    # Their signal tears, stutters and is cut off.
    f = line(0.26, (0, 1320), (0.26, 520))
    voice = bp(tone(f, shape="square"), 500, 3200) * (np.sin(2 * np.pi * 26 * tt(0.26)) > -0.2) * 0.35
    return room(r, mix(static(r, 0.28, [(0, 1), (0.24, 0.8), (0.28, 0)], 60), voice, thump(0.16, 170, 75, 0.045)), "tight", 0.08)


@sound("champions/cadence_r", "ult")
def open_channel(r):
    # The lyre goes up by 0.13 s, a mast of light over it, and she calls everyone: long, short, long, short.
    d = 2.4
    key = mix(*[at(mix(carrier(r, 880, n), carrier(r, 1318.5, n) * 0.5) * a, t) for t, n, a in ((0.2, 0.2, 1.0), (0.46, 0.08, 0.9), (0.6, 0.2, 0.8), (0.86, 0.08, 0.7), (1.02, 0.3, 0.45))])
    chord = swell(r, d, [146.8, 220.0, 293.7, 440.0], [(0, 0), (0.25, 1), (1.1, 0.7), (d, 0)], 1500)
    return room(r, mix(strum(r, [146.8, 220.0] + LYRE, 0.02, 1.8, 0.7) * 1.0, at(strum(r, [293.7, 440.0, 587.3, 880.0, 1174.7], 0.03, 1.5, 0.6), 0.5) * 0.6, key * 0.8, at(chord, 0.1) * 0.9, whoosh(r, 0.4, 200, 1300, 0.5) * 0.6, at(boom(r, 0.8, 100, 44, 0.18), 0.13) * 0.7), "hangar", 0.2)


@sound("champions/cadence_fall", "land")
def fall(r):
    # The strings let go one by one, she lands on her back at 1.05 s and the lyre knocks down beside her; dead air after.
    snaps = mix(*[at(mix(string(r, f * r.uniform(0.9, 1.0), 0.35, 1.0), bp(white(r, 0.03), 1500, 9000) * decay(0.03, 0.004) * 1.4) * 0.5, 0.05 + 0.15 * i) for i, f in enumerate((880.0, 698.5, 523.3, 349.2, 293.7))])
    down = mix(strike(r, "plate", 230, 0.5, 0.6, 0.4), thump(0.38, 130, 50, 0.1), cloth(r, 0.25, 0.7) * 0.6)
    lyre = mix(strike(r, "wood", 190, 0.4, 0.8, 2.2), strum(r, [146.8, 208, 277, 311], 0.006, 0.9, 0.9) * 0.6, strike(r, "steel", 620, 0.3, 0.8, 0.2) * 0.4)
    return room(r, mix(snaps, at(down, 1.02), at(lyre, 1.16) * 0.9, at(static(r, 0.5, [(0, 0.3), (0.5, 0)], 12), 1.2) * 0.35), "deck")
