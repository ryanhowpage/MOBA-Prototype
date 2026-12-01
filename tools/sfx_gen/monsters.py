"""Generate the Relay Prime jungle monsters' sounds into audio/sfx/monsters/.

Run from anywhere:  python3 tools/sfx_gen/monsters.py <repo root> [name ...]

Files: <model>_<slot>.wav for the models "sentinel" (Overclock Sentinel),
"raider" (Raider pack) and "scrap_scout" (Scrap scouts), slots attack, hit,
aggro, death and spawn, plus sentinel_pulse, raider_frenzy, scrap_scout_scatter and
overclock_granted.wav (the Sentinel's buff
landing on whoever killed it). core/audio.gd plays them by model id and
falls back to the generic creature sounds when a file is missing.

Each monster has its own voice so a fight in the fog still reads by ear:
the Sentinel is a heavy war machine (servo whine, capacitor charge, low
alarm), the Raiders are scrap scavengers (cleaver scrape, junk clatter,
distorted engine bark) and the Scrap scouts are small skittering drones
(chirps, tinny pings, a fizzing pop).
"""
import os
import sys
import numpy as np
from synth import *  # noqa: F401,F403

S = {}


def sfx(fn):
    S[fn.__name__] = fn
    return fn


def n_of(d):
    return int(SR * d)


def clank(f, d=0.25, idx=6.0, decay=0.06):
    """A metallic strike: inharmonic FM with a fast decay."""
    return fm(f, 2.76, idx * perc(n_of(d), decay=decay * 0.5), d) * perc(n_of(d), decay=decay)


def servo(f0, f1, d, amt=0.35):
    n = n_of(d)
    whine = osc(sweep(f0, f1, d), shape="square", pw=0.25) * env(n, 0.02, 0.1, 0.7, 0.08)
    return lp2(whine, 2200) * amt


def sparks(d, count=7, seed=3):
    r = np.random.default_rng(seed)
    out = []
    for _ in range(count):
        t = r.uniform(0.0, d * 0.8)
        f = r.uniform(2500, 6000)
        z = bandpass(noise(0.04), f * 0.7, f * 1.3) * perc(n_of(0.04), decay=0.008)
        out.append(at(z, t))
    return mix(*out)


# ------------------------------------------------------------- Sentinel
# Heavy overclocked war machine. Low pitch, servo whine, capacitor zaps.

@sfx
def sentinel_attack():
    d = 0.45
    n = n_of(d)
    charge = fm(sweep(180, 900, 0.16), 1.5, 2.0) * env(n_of(0.16), 0.12, 0.02, 0.0, 0.02) * 0.4
    thump = osc(sweep(120, 45, 0.3), shape="sine") * perc(n_of(0.3), decay=0.09)
    zap = bandpass(noise(0.18), 1800, 7000) * perc(n_of(0.18), decay=0.04) * 0.7
    metal = clank(140, 0.35, 5.0, 0.08) * 0.5
    return space(mix(charge, at(thump, 0.15), at(zap, 0.15), at(metal, 0.15)), 0.2)


@sfx
def sentinel_hit():
    d = 0.22
    body = clank(210, d, 4.0, 0.05)
    plate = bandpass(noise(d), 600, 2500) * perc(n_of(d), decay=0.03) * 0.5
    return mix(body, plate)


@sfx
def sentinel_aggro():
    # Lock-on alarm: two low alarm pulses over a rising servo.
    d = 0.9
    pulses = []
    for k, t in enumerate([0.0, 0.28]):
        tone = osc(sweep(220, 330, 0.22), shape="saw") * env(n_of(0.22), 0.01, 0.05, 0.8, 0.06)
        pulses.append(at(lp2(tone, 1600) * 0.55, t))
    rise = servo(160, 520, d, 0.45)
    hum = osc(55, d, "saw") * env(n_of(d), 0.1, 0.2, 0.6, 0.3) * 0.3
    return space(mix(rise, lp2(hum, 400), *pulses), 0.25)


@sfx
def sentinel_death():
    # Power-down: falling whine, sparks, a heavy collapse and a hiss.
    d = 1.6
    fall = osc(sweep(900, 40, 1.1), shape="saw") * env(n_of(1.1), 0.01, 0.2, 0.6, 0.4) * 0.45
    fall = lp2(fall, 2000)
    boom = osc(sweep(90, 30, 0.8), shape="sine") * perc(n_of(0.8), decay=0.25)
    crash = lp2(noise(0.9), 1400) * perc(n_of(0.9), decay=0.2) * 0.8
    metal = mix(clank(120, 0.5, 6.0, 0.15), at(clank(180, 0.4, 5.0, 0.1), 0.12))
    hiss = bandpass(noise(0.8), 3000, 8000) * env(n_of(0.8), 0.1, 0.1, 0.3, 0.5) * 0.25
    return space(mix(fall, sparks(0.7, 9, 11) * 0.6, at(boom, 0.55), at(crash, 0.55), at(metal * 0.6, 0.55), at(hiss, 0.8)), 0.3, 1.3)


@sfx
def sentinel_spawn():
    # Boot-up: a power chord swelling in, servo lock clicks.
    d = 1.3
    n = n_of(d)
    chord = mix(osc(sweep(55, 110, d), shape="saw"), osc(sweep(82.5, 165, d), shape="saw") * 0.7,
                osc(sweep(110, 220, d), shape="sine") * 0.6)
    chord = lp2(chord, sweep(200, 2400, d)) * env(n, 0.8, 0.1, 0.6, 0.4) * 0.6
    clicks = mix(*[at(clank(700 + 150 * k, 0.08, 3.0, 0.015) * 0.4, 0.3 + 0.18 * k) for k in range(4)])
    return space(mix(chord, clicks), 0.25, 1.2)


@sfx
def sentinel_pulse():
    # Overclock pulse: a 0.35 s capacitor wind-up, then a ground shockwave.
    d = 1.0
    wind = osc(sweep(200, 1600, 0.35), shape="square", pw=0.3) * env(n_of(0.35), 0.3, 0.02, 0.0, 0.03)
    wind = lp2(wind, sweep(600, 4000, 0.35)) * 0.4
    boom = osc(sweep(140, 38, 0.6), shape="sine") * perc(n_of(0.6), decay=0.18)
    wave = lp2(noise(0.7), sweep(3000, 300, 0.7)) * perc(n_of(0.7), decay=0.2) * 0.9
    crack = bandpass(noise(0.1), 2000, 8000) * perc(n_of(0.1), decay=0.02) * 0.6
    return space(mix(wind, at(boom, 0.35), at(wave, 0.35), at(crack, 0.35)), 0.3, 1.2)


@sfx
def overclock_granted():
    # The Overclock buff landing: a fast rising arpeggio over a bright whine.
    d = 0.8
    notes = [330, 440, 554, 660, 880]
    arp = []
    for k, f in enumerate(notes):
        tone = fm(f, 2.0, 1.2 * perc(n_of(0.18), decay=0.05), 0.18) * perc(n_of(0.18), decay=0.08)
        arp.append(at(tone * 0.6, 0.055 * k))
    whine = osc(sweep(600, 2400, 0.5), shape="square", pw=0.2) * env(n_of(0.5), 0.05, 0.2, 0.3, 0.2)
    whine = lp2(whine, 3000) * 0.25
    tick = mix(*[at(bandpass(noise(0.02), 4000, 9000) * 0.3, 0.04 * k) for k in range(10)])
    return space(mix(whine, tick, *arp), 0.25)


# --------------------------------------------------------------- Raider
# Scrap scavengers with cleaver arms: metal scrape, junk rattle, engine bark.

@sfx
def raider_attack():
    d = 0.32
    n = n_of(d)
    swish = lp2(noise(0.16), sweep(1200, 5000, 0.16)) * np.sin(np.linspace(0, np.pi, n_of(0.16))) ** 2 * 0.7
    chop = clank(330, 0.25, 7.0, 0.05)
    scrape = bandpass(noise(0.12), 2000, 5000) * perc(n_of(0.12), decay=0.04) * 0.4
    return space(mix(swish, at(chop, 0.11), at(scrape, 0.11)), 0.15)


@sfx
def raider_hit():
    d = 0.2
    tin = mix(clank(410, d, 5.0, 0.03), at(clank(560, 0.12, 4.0, 0.02) * 0.5, 0.03))
    rattle = bandpass(noise(d), 1500, 4500) * perc(n_of(d), decay=0.04) * 0.45
    return mix(tin, rattle)


@sfx
def raider_aggro():
    # A crushed, distorted engine bark: the pack's war cry.
    d = 0.6
    n = n_of(d)
    f = 95 * (1 + 0.6 * np.sin(np.linspace(0, np.pi, n)))
    bark = osc(f, shape="saw") * env(n, 0.02, 0.1, 0.7, 0.2)
    bark = crush(drive(lp2(bark, 1100) * 1.5, 3.0), 5, 3) * 0.6
    rev = osc(sweep(60, 140, 0.4), shape="square", pw=0.4) * env(n_of(0.4), 0.02, 0.1, 0.6, 0.1)
    rev = lp2(rev, 700) * 0.4
    rattle = bandpass(noise(0.3), 1200, 4000) * env(n_of(0.3), 0.01, 0.1, 0.3, 0.1) * 0.25
    return space(mix(bark, rev, rattle), 0.2)


@sfx
def raider_death():
    # The body falls apart: clattering junk, an engine cough, a last spark.
    d = 1.0
    r = np.random.default_rng(5)
    junk = []
    for k in range(9):
        t = 0.05 + k * 0.07 + r.uniform(0, 0.04)
        junk.append(at(clank(r.uniform(250, 700), 0.2, r.uniform(4, 8), 0.04) * (0.8 - k * 0.06), t))
    cough = crush(lp2(osc(sweep(120, 40, 0.4), shape="saw"), 800) * perc(n_of(0.4), decay=0.15), 5, 3) * 0.6
    thud = osc(sweep(80, 35, 0.4), shape="sine") * perc(n_of(0.4), decay=0.12) * 0.8
    return space(mix(cough, thud, sparks(0.5, 5, 21) * 0.5, *junk), 0.22)


@sfx
def raider_spawn():
    # An engine starting up and revving, then a cleaver drawn.
    d = 0.9
    n = n_of(d)
    f = 50 + 70 * np.clip(np.linspace(-0.2, 1.2, n), 0, 1) ** 2
    eng = osc(f, shape="square", pw=0.35) * env(n, 0.05, 0.1, 0.7, 0.25)
    eng = crush(lp2(eng, 900), 6, 2) * 0.55
    draw = bandpass(noise(0.3), 3000, 7000) * np.sin(np.linspace(0, np.pi, n_of(0.3))) * 0.35
    ring = clank(880, 0.4, 2.5, 0.12) * 0.35
    return space(mix(eng, at(draw, 0.55), at(ring, 0.75)), 0.2)


@sfx
def raider_frenzy():
    # Pack Frenzy: the engine redlines with a crushed snarl.
    d = 0.55
    n = n_of(d)
    rev = osc(sweep(80, 260, d), shape="saw") * env(n, 0.02, 0.1, 0.8, 0.12)
    rev = crush(drive(lp2(rev, 1500) * 1.6, 3.0), 5, 2) * 0.55
    snarl = bandpass(noise(d), 600, 2500) * (0.5 + 0.5 * np.sin(phase(np.full(n, 28.0)))) * env(n, 0.05, 0.1, 0.6, 0.15) * 0.4
    return space(mix(rev, snarl), 0.18)


# ----------------------------------------------------------- Scrap scout
# Small skittering drones: chirps, tinny pings, a fizzing pop.

@sfx
def scrap_scout_attack():
    d = 0.16
    peck = osc(sweep(2600, 900, 0.08), shape="square", pw=0.3) * perc(n_of(0.08), decay=0.025) * 0.5
    zap = bandpass(noise(d), 3000, 8000) * perc(n_of(d), decay=0.025) * 0.5
    tick = clank(1300, 0.1, 3.0, 0.02) * 0.5
    return mix(lp2(peck, 5000), zap, at(tick, 0.02))


@sfx
def scrap_scout_hit():
    d = 0.14
    ping = clank(1100, d, 3.5, 0.025)
    squeak = osc(sweep(1800, 2400, 0.06), shape="tri") * perc(n_of(0.06), decay=0.02) * 0.3
    return mix(ping, squeak)


@sfx
def scrap_scout_aggro():
    # Three quick alarm chirps.
    out = []
    for k, (f0, f1) in enumerate([(1400, 2600), (1600, 2900), (1300, 3200)]):
        c = osc(sweep(f0, f1, 0.07), shape="tri") * env(n_of(0.07), 0.003, 0.03, 0.5, 0.02)
        out.append(at(c * 0.7, 0.09 * k))
    buzz = osc(240, 0.3, "square") * env(n_of(0.3), 0.01, 0.1, 0.4, 0.1)
    return space(mix(lp2(buzz, 1500) * 0.2, *out), 0.15)


@sfx
def scrap_scout_death():
    # A small pop, a fizz of shorted circuits and a few bouncing bits.
    d = 0.7
    pop = lp2(noise(0.08), 3000) * perc(n_of(0.08), decay=0.02)
    thump = osc(sweep(300, 90, 0.12), shape="sine") * perc(n_of(0.12), decay=0.04) * 0.7
    fizz = crush(bandpass(noise(0.45), 2000, 8000), 5, 2) * env(n_of(0.45), 0.01, 0.1, 0.4, 0.3) * 0.35
    bits = mix(*[at(clank(1500 + 300 * k, 0.08, 3.0, 0.015) * (0.5 - 0.1 * k), 0.12 + 0.11 * k) for k in range(4)])
    fall = osc(sweep(2400, 300, 0.35), shape="tri") * env(n_of(0.35), 0.005, 0.1, 0.4, 0.1) * 0.25
    return space(mix(pop, thump, at(fizz, 0.04), bits, fall), 0.15)


@sfx
def scrap_scout_spawn():
    # Rotor whirr spinning up and a ready beep.
    d = 0.6
    n = n_of(d)
    f = sweep(30, 140, d)
    rotor = bandpass(noise(d), 800, 4000) * (0.5 + 0.5 * np.sin(phase(f))) * env(n, 0.2, 0.1, 0.6, 0.15) * 0.5
    beep = mix(osc(1760, 0.07, "sine") * env(n_of(0.07), 0.003, 0.02, 0.6, 0.02),
               at(osc(2349, 0.09, "sine") * env(n_of(0.09), 0.003, 0.02, 0.6, 0.03), 0.09)) * 0.5
    return space(mix(rotor, at(beep, 0.42)), 0.15)


@sfx
def scrap_scout_scatter():
    # The panicked escape dash: a squeal, a skitter of feet and a whoosh.
    d = 0.4
    squeal = osc(sweep(1800, 3400, 0.12), shape="tri") * env(n_of(0.12), 0.005, 0.04, 0.5, 0.03) * 0.5
    whoosh = lp2(noise(0.3), sweep(1500, 6000, 0.3)) * np.sin(np.linspace(0, np.pi, n_of(0.3))) ** 1.5 * 0.6
    steps = mix(*[at(clank(1000 + 120 * k, 0.05, 2.5, 0.01) * 0.35, 0.05 + 0.045 * k) for k in range(6)])
    return space(mix(squeal, at(whoosh, 0.04), steps), 0.12)


def main():
    root = sys.argv[1] if len(sys.argv) > 1 else os.path.join(os.path.dirname(__file__), "..", "..")
    only = set(sys.argv[2:])
    out = os.path.join(root, "audio", "sfx", "monsters")
    os.makedirs(out, exist_ok=True)
    for name, fn in S.items():
        if only and name not in only:
            continue
        write(os.path.join(out, name + ".wav"), fn())
        print("wrote", name)


if __name__ == "__main__":
    main()
